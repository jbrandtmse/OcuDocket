"""Tier 1: the short today decision (ocudocket.kinds.short_today) over the supplied dataset through the CSV reader (the host cache that
`python3 -I ci/dataset.py fetch` fills), for both as-of dates, over small changes of those tables, and over probe lines for the
packing rules. Every stated figure is read from expected/ (short-today and step-3-engine); no expected figure is copied into this file."""
import json
import os
import unittest
from unittest import mock
from decimal import Decimal

from ocudocket import candidates, items, plugins
from ocudocket.engine import deliveries, figures_2a, figures_3, stock, today
from ocudocket.kinds import short_today, stop_buying
from ocudocket_io import csv_files, expected, manifest
from tests import dataset_cache

ROOT = dataset_cache.ROOT
EXPECTED = os.path.join(ROOT, "expected")
DATASET = "supplied"
DATES = ("2026-12-11", "2026-12-14")
OWNER = short_today.KIND
ENGINE = figures_3.OWNER
INVENTORY = "SC_Data.ProductInventory"
DATA = {}
ATTRIBUTES = [*candidates.HEAD, "detail"]


def tables():
    """The supplied dataset's tables, read once."""
    if not DATA:
        DATA.update(csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder()))
    return DATA


def context(as_of):
    return {"dataset": DATASET, "asOf": as_of, "horizon": manifest.load(dataset_cache.SUPPLIED)["horizon"], "settings": {}}


def figures_of(as_of, owner):
    found = expected.read(EXPECTED, DATASET, as_of, [owner])
    assert len(found) == 1, "no %s file for %s" % (owner, as_of)
    return found[0]["figures"]


def the_part(as_of):
    """The one part the step 3 engine file says is short today, as its uid."""
    return figures_of(as_of, ENGINE)["short-today.parts"]


def named(as_of, name):
    """The figure of the kind's file for the short part: short-today.<part lowercase>.<name>."""
    return figures_of(as_of, OWNER)["%s.%s.%s" % (OWNER, the_part(as_of).lower(), name)]


def candidate(as_of, data=None):
    found = short_today.detect(data or tables(), context(as_of), None)
    assert len(found) == 1
    return found[0]


def option(item, option_id):
    return [one for one in item["options"] if one["id"] == option_id][0]


def changed(table, change):
    """The tables with the rows of one table replaced by copies that change(row) has changed."""
    data = dict(tables())
    data[table] = [change(dict(row)) for row in tables()[table]]
    return data


def emptied(*parts):
    """The tables with every lot of the parts at quantity 0, so each is short today when a due line needs it."""
    return changed(INVENTORY, lambda row: dict(row, Quantity="0") if row["ProductId"] in parts else row)


def second_part():
    """The part other than the short one with the fewest lots, the cheapest to empty (every part of the supplied dataset is one that
    a due line needs, so emptying it makes it short)."""
    lots = {}
    for lot in stock.inventory_lots(tables()):
        lots[lot["part"]] = lots.get(lot["part"], 0) + 1
    return sorted((count, part) for part, count in lots.items() if part != the_part(DATES[0]))[0][1]


def probe(uid, order, value, requested, units):
    """A probe due line and the units it needs of the part."""
    return {"uid": uid, "order": order, "value": Decimal(value), "requested": requested}, Decimal(units)


def packed(rule, *probes, left):
    """(uids that ship, uids that wait) of the probe lines under the rule, with left units of stock."""
    lines = [line for line, _ in probes]
    units = {line["uid"]: need for line, need in probes}
    key = short_today._by_revenue(units) if rule == short_today.BY_REVENUE else short_today._oldest_first
    ships, waits = short_today._pack(lines, units, Decimal(left), key)
    return [line["uid"] for line in ships], [line["uid"] for line in waits]


class FridayTest(unittest.TestCase):
    AS_OF = DATES[0]

    def test_the_scan_lists_the_kind_at_step_3_only_and_the_candidate_comes_through_it(self):
        self.assertIn({"group": "kinds", "id": OWNER, "step": "3"}, plugins.scan(["0", "1", "2a", "3"]))
        self.assertNotIn(OWNER, [one["id"] for one in plugins.scan(["0", "1", "2a"])])
        self.assertEqual((short_today.STEP, short_today.KIND), ("3", "short-today"))
        listed = [one for one in plugins.scan(["0", "1", "2a", "3"]) if one["id"] == OWNER]
        found = plugins.detect(listed, tables(), context(self.AS_OF), None)
        part = the_part(self.AS_OF)
        self.assertEqual([one["uid"] for one in found], ["short-today__%s" % part])
        self.assertEqual((found[0]["subject"], found[0]["kind"], found[0]["group"]), (part, OWNER, "kinds"))
        self.assertLessEqual(len(found[0]["fields"]["detail"]), items.DETAIL_LENGTH)
        self.assertTrue(json.loads(found[0]["fields"]["detail"])["acts"])
        self.assertLessEqual(len(found[0]["uid"]), 50)

    def test_every_figure_of_the_kind_equals_the_expected_file(self):
        own = figures_of(self.AS_OF, OWNER)
        worked = short_today.figures(tables(), context(self.AS_OF))
        self.assertEqual(sorted(worked), sorted(own))
        found = [{"owner": OWNER, "file": "expected/%s/%s/%s.json" % (DATASET, self.AS_OF, OWNER), "figures": own}]
        self.assertIsNone(expected.check(found, {OWNER: worked})["difference"])

    def test_no_figure_name_of_the_kind_is_one_the_step_3_engine_file_owns(self):
        self.assertEqual(set(figures_of(self.AS_OF, OWNER)) & set(figures_of(self.AS_OF, ENGINE)), set())

    def test_the_stock_the_need_and_the_lines_are_the_step_3_engine_files(self):
        engine = figures_of(self.AS_OF, ENGINE)
        part = the_part(self.AS_OF)
        item = candidate(self.AS_OF)
        self.assertEqual(item["subject"], part)
        self.assertEqual(item["params"]["shippable"], items.number(engine["short-today.%s.shippable" % part.lower()]))
        self.assertEqual(item["params"]["needed"], items.number(engine["short-today.%s.needed" % part.lower()]))
        self.assertEqual(item["params"]["lines"], items.count(engine["short-today.lines"], short_today.LINE))
        self.assertEqual(item["params"]["onHand"], items.number(named(self.AS_OF, "on-hand")))
        self.assertEqual(item["deadline"], named(self.AS_OF, "deadline"))
        self.assertEqual(item["deadline"], self.AS_OF)
        self.assertEqual(item["moneyAtRisk"], named(self.AS_OF, "money-at-risk"))

    def test_the_options_ships_waits_revenue_and_labels(self):
        item = candidate(self.AS_OF)
        revenue, oldest = option(item, "by-revenue"), option(item, "oldest-first")
        self.assertEqual([one["id"] for one in item["options"]], ["by-revenue", "oldest-first"])
        self.assertEqual([one["productNumber"] for one in item["options"]], [1, 2])
        self.assertEqual(revenue["labels"], ["recommended"])
        self.assertEqual(oldest["labels"], ["leave-as-is"])
        self.assertIsNone(revenue["amount"])
        self.assertIsNone(oldest["amount"])
        self.assertEqual(named(self.AS_OF, "recommended"), revenue["productNumber"])
        for one, name in ((revenue, "by-revenue"), (oldest, "oldest-first")):
            self.assertEqual(one["params"]["ship"], items.count(named(self.AS_OF, name + ".ship"), short_today.LINE), name)
            self.assertEqual(one["params"]["wait"], items.number(named(self.AS_OF, name + ".wait")), name)
            self.assertEqual(one["params"]["shipValue"], items.money(named(self.AS_OF, name + ".ship-value")), name)
            self.assertEqual(one["params"]["waitValue"], items.money(named(self.AS_OF, name + ".wait-value")), name)
        self.assertEqual(oldest["params"]["waitOrders"], items.count(named(self.AS_OF, "oldest-first.wait-orders"), short_today.ORDER))
        self.assertEqual(revenue["params"]["more"], items.money(named(self.AS_OF, "more-revenue")))
        self.assertGreater(Decimal(named(self.AS_OF, "by-revenue.ship-value")), Decimal(named(self.AS_OF, "oldest-first.ship-value")))
        total = Decimal(named(self.AS_OF, "by-revenue.ship-value")) + Decimal(named(self.AS_OF, "by-revenue.wait-value"))
        self.assertEqual(total, Decimal(named(self.AS_OF, "oldest-first.ship-value")) + Decimal(named(self.AS_OF, "oldest-first.wait-value")))
        self.assertEqual(
            Decimal(named(self.AS_OF, "by-revenue.ship-value")) - Decimal(named(self.AS_OF, "oldest-first.ship-value")),
            Decimal(named(self.AS_OF, "more-revenue")),
        )
        self.assertEqual(
            named(self.AS_OF, "by-revenue.ship") + named(self.AS_OF, "by-revenue.wait"),
            figures_of(self.AS_OF, ENGINE)["short-today.lines"],
        )

    def test_the_engine_files_decision_order_inputs_agree_with_the_item(self):
        engine = figures_of(self.AS_OF, figures_2a.OWNER)
        item = candidate(self.AS_OF)
        if self.AS_OF != DATES[0]:
            self.assertNotIn("decision-order.short-today.deadline", engine)
            return
        self.assertEqual(item["deadline"], engine["decision-order.short-today.deadline"])
        self.assertEqual(item["moneyAtRisk"], engine["decision-order.short-today.money-at-risk"])

    def test_the_money_at_risk_is_the_value_of_the_lines_that_wait_under_oldest_first(self):
        item = candidate(self.AS_OF)
        self.assertEqual(item["moneyAtRisk"], option(item, "oldest-first")["params"]["waitValue"]["money"])
        self.assertEqual(item["moneyAtRisk"], named(self.AS_OF, "oldest-first.wait-value"))

    def test_the_facts_state_the_stock_the_shipments_and_that_ordering_more_cannot_help(self):
        item = candidate(self.AS_OF)
        self.assertEqual([one["key"] for one in item["facts"]], ["short-today.fact.stock", "short-today.fact.on-the-way", "short-today.fact.cannot-order"])
        self.assertEqual(item["params"]["onTheWay"], items.count(named(self.AS_OF, "on-the-way.shipments"), short_today.SHIPMENT))
        self.assertEqual(item["params"]["onTheWayUnits"], items.count(named(self.AS_OF, "on-the-way.units"), short_today.UNIT))

    def test_the_rows_are_the_shipments_on_the_way_with_the_total_first_and_the_overdue_key_cell(self):
        item = candidate(self.AS_OF)
        rows = items.rows(OWNER, "kinds", item)
        self.assertEqual(rows["main"], 2)
        self.assertEqual(len(rows["columns"]), 4)
        total, lines = rows["rows"][0], rows["rows"][1:]
        self.assertEqual(total["kind"], "total")
        self.assertEqual(total["cells"][rows["main"]], items.count(named(self.AS_OF, "on-the-way.units"), short_today.UNIT))
        self.assertEqual(len(lines), named(self.AS_OF, "on-the-way.shipments"))
        self.assertEqual(sum(row["cells"][2]["count"] for row in lines), named(self.AS_OF, "on-the-way.units"))
        keyed = [row for row in lines if row["cells"][3] == {"key": "short-today.row.overdue"}]
        self.assertEqual(len(keyed), named(self.AS_OF, "overdue.shipments"))
        self.assertEqual(sum(row["cells"][2]["count"] for row in keyed), named(self.AS_OF, "overdue.units"))
        for row in lines:
            self.assertEqual(row["kind"], "row")
            if row not in keyed:
                self.assertEqual(list(row["cells"][3]), ["date"])
        shipped = [row["cells"][1]["date"] for row in lines]
        self.assertEqual(shipped, sorted(shipped))

    def test_each_row_holds_the_supplier_name_the_ship_date_the_units_and_the_engines_estimated_arrival(self):
        part = the_part(self.AS_OF)
        names = stop_buying._names(tables(), short_today.SUPPLIER)
        shipments = deliveries.supply_shipments(tables())
        longest = deliveries.longest_delivery_days(shipments)
        wanted = []
        for shipment in sorted(deliveries.on_the_way(shipments), key=lambda one: (one["shipped"], one["uid"])):
            units = sum((line["units"] for line in shipment["lines"] if line["part"] == part), Decimal(0))
            if not any(line["part"] == part for line in shipment["lines"]):
                continue
            arrival = deliveries.estimated_arrival(shipment, self.AS_OF, longest)
            wanted.append(
                [
                    items.text(names[shipment["supplier"]]),
                    items.date(shipment["shipped"]),
                    items.count(int(units), short_today.UNIT),
                    items.date(arrival) if arrival is not None else items.keyed("short-today.row.overdue"),
                ]
            )
        rows = items.rows(OWNER, "kinds", candidate(self.AS_OF))["rows"][1:]
        self.assertEqual([row["cells"] for row in rows], wanted)

    def test_the_three_words_of_the_part_are_its_three_keys(self):
        item = candidate(self.AS_OF)
        segment = the_part(self.AS_OF).lower()
        for name, last in (("title", "title"), ("part", "one"), ("parts", "many")):
            self.assertEqual(item["params"][name], items.keyed("short-today.%s.%s" % (segment, last)))

    def test_the_stored_detail_holds_keys_and_numbers_never_a_text(self):
        stored = items.fields(OWNER, "kinds", candidate(self.AS_OF))["detail"]
        self.assertNotIn('"text"', stored)
        self.assertEqual([one["id"] for one in json.loads(stored)["options"]], ["by-revenue", "oldest-first"])


class MondayTest(FridayTest):
    AS_OF = DATES[1]

    def test_the_monday_figures_differ_from_the_friday_figures(self):
        self.assertNotEqual(named(DATES[0], "by-revenue.wait-value"), named(self.AS_OF, "by-revenue.wait-value"))
        self.assertEqual(named(self.AS_OF, "deadline"), self.AS_OF)


class EdgeTest(unittest.TestCase):
    AS_OF = DATES[0]

    def test_no_part_short_gives_no_candidate_and_no_figure(self):
        part = the_part(self.AS_OF)
        data = changed(INVENTORY, lambda row: dict(row, Quantity="1000000") if row["ProductId"] == part else row)
        self.assertEqual(short_today.detect(data, context(self.AS_OF), None), [])
        self.assertEqual(short_today.figures(data, context(self.AS_OF)), {})

    def test_two_parts_short_give_two_candidates_sorted_by_part_each_with_its_own_uid(self):
        second = second_part()
        data = emptied(second)
        listed = [one for one in plugins.scan(["0", "1", "2a", "3"]) if one["id"] == OWNER]
        found = plugins.detect(listed, data, context(self.AS_OF), None)
        parts = sorted([the_part(self.AS_OF), second])
        self.assertEqual([one["uid"] for one in found], ["short-today__%s" % part for part in parts])
        self.assertEqual([one["subject"] for one in found], parts)
        self.assertEqual(len({one["fields"]["detail"] for one in found}), 2)
        self.assertEqual(len(short_today.figures(data, context(self.AS_OF))), 2 * len(figures_of(self.AS_OF, OWNER)))

    def test_a_settled_candidate_is_not_raised_again_and_a_second_part_is_a_new_record(self):
        second = second_part()
        listed = [one for one in plugins.scan(["0", "1", "2a", "3"]) if one["id"] == OWNER]
        returned = plugins.detect(listed, emptied(second), context(self.AS_OF), None)
        settled = "short-today__%s" % the_part(self.AS_OF)
        held = [{"uid": settled, "kind": OWNER, "subject": the_part(self.AS_OF), "state": "settled"}]
        plan = candidates.match(returned, held, ATTRIBUTES)["plan"]
        self.assertEqual([(step["op"], step["uid"]) for step in plan], [("create", "short-today__%s" % second)])
        self.assertEqual(plan[0]["values"]["state"], "open")

    def test_the_same_part_short_again_while_settled_creates_nothing(self):
        listed = [one for one in plugins.scan(["0", "1", "2a", "3"]) if one["id"] == OWNER]
        returned = plugins.detect(listed, tables(), context(self.AS_OF), None)
        held = [{"uid": returned[0]["uid"], "kind": OWNER, "subject": returned[0]["subject"], "state": "settled"}]
        self.assertEqual(candidates.match(returned, held, ATTRIBUTES)["plan"], [])

    def test_a_part_whose_uid_is_no_key_segment_passes_the_fallback_and_unit_words(self):
        self.assertEqual(short_today._words("PART_9"), {"title": "short-today.subject.fallback", "part": "short-today.unit.one", "parts": "short-today.unit.many"})
        self.assertEqual(short_today._words("PART9")["title"], "short-today.part9.title")

    def test_equal_revenue_in_both_packs_recommends_oldest_first_with_leave_as_is(self):
        data = emptied(the_part(self.AS_OF))
        item = candidate(self.AS_OF, data)
        revenue, oldest = option(item, "by-revenue"), option(item, "oldest-first")
        self.assertEqual(revenue["params"]["shipValue"], oldest["params"]["shipValue"])
        self.assertEqual(oldest["labels"], ["recommended", "leave-as-is"])
        self.assertEqual(revenue["labels"], [])
        self.assertEqual(revenue["params"]["more"], items.money("0.00"))
        self.assertEqual(short_today.figures(data, context(self.AS_OF))["short-today.%s.recommended" % the_part(self.AS_OF).lower()], 2)
        self.assertEqual(items.fields(OWNER, "kinds", item)["detail"].count('"recommended"'), 1)

    def test_an_order_with_no_requested_ship_date_sorts_as_the_as_of_date_in_both_packs(self):
        here = context(self.AS_OF)
        needing = {one["line"] for one in today.parts_short_today(tables(), self.AS_OF)["parts"][0]["lines"]}
        due = short_today._worked(tables(), here)[0]["due"]
        orders = sorted({line["order"] for line in due if line["uid"] in needing and line["requested"] < self.AS_OF})

        def dated(order, text):
            return changed("SC_Data.SalesOrder", lambda row: dict(row, RequestShipDate=text) if row["ID"] == order else row)

        base = short_today.figures(tables(), here)
        order = next((one for one in orders if short_today.figures(dated(one, self.AS_OF), here) != base), None)
        self.assertIsNotNone(order, "no order of a line that needs the part moves a pack when its date becomes the as-of date")
        self.assertEqual(short_today.figures(dated(order, ""), here), short_today.figures(dated(order, self.AS_OF), here))
        worked = short_today._worked(dated(order, ""), here)[0]
        self.assertEqual({line["requested"] for line in worked["due"] if line["order"] == order}, {self.AS_OF})

    def test_a_part_whose_uid_makes_no_figure_name_is_served_but_has_no_figure(self):
        worked = [dict(one, part="PART_9") for one in short_today._worked(tables(), context(self.AS_OF))]
        with mock.patch.object(short_today, "_worked", return_value=worked):
            found = short_today.detect(tables(), context(self.AS_OF), None)
            self.assertEqual([one["subject"] for one in found], ["PART_9"])
            self.assertEqual(found[0]["params"]["title"], items.keyed("short-today.subject.fallback"))
            self.assertEqual(short_today.figures(tables(), context(self.AS_OF)), {})

    def test_the_extra_revenue_is_never_below_zero_and_an_equal_or_smaller_by_revenue_ship_recommends_oldest_first(self):
        less = {"by_revenue": {"ship_value": Decimal("90.00")}, "oldest_first": {"ship_value": Decimal("100.00")}}
        self.assertEqual(short_today._more(less), "0.00")
        self.assertEqual(short_today._recommended(less), short_today.OLDEST_FIRST)
        more = {"by_revenue": {"ship_value": Decimal("100.01")}, "oldest_first": {"ship_value": Decimal("100.00")}}
        self.assertEqual(short_today._more(more), "0.01")
        self.assertEqual(short_today._recommended(more), short_today.BY_REVENUE)

    def test_the_minimum_days_of_the_settings_decide_the_parts_and_on_hand_and_shippable_are_each_the_engines(self):
        here = dict(context(self.AS_OF), settings={"minimum-days": "45"})
        found = short_today.detect(tables(), here, None)
        engine = today.parts_short_today(tables(), self.AS_OF, 45)["parts"]
        self.assertEqual([one["subject"] for one in found], [each["part"] for each in engine])
        self.assertNotEqual(len(found), len(short_today.detect(tables(), context(self.AS_OF), None)))
        lots, prices = stock.inventory_lots(tables()), stock.unit_prices(tables())
        for item, each in zip(found, engine):
            with self.subTest(part=each["part"]):
                held = stock.stock_on_hand([lot for lot in lots if lot["part"] == each["part"]], prices)["units"]
                self.assertEqual(item["params"]["onHand"], items.number(stop_buying._whole(held)))
                self.assertEqual(item["params"]["shippable"], items.number(stop_buying._whole(each["shippable"])))
        self.assertTrue(any(item["params"]["onHand"] != item["params"]["shippable"] for item in found))

    def test_a_shipment_whose_lines_of_the_part_hold_no_units_is_not_on_the_way_with_it(self):
        part = the_part(self.AS_OF)
        first = short_today._worked(tables(), context(self.AS_OF))[0]["shipments"][0]["uid"]
        data = changed(deliveries.LINES, lambda row: dict(row, Quantity="0") if (row["ShipmentId"], row["ProductId"]) == (first, part) else row)
        shipments = short_today._worked(data, context(self.AS_OF))[0]["shipments"]
        self.assertNotIn(first, [one["uid"] for one in shipments])
        self.assertEqual(len(shipments), named(self.AS_OF, "on-the-way.shipments") - 1)


class PackTest(unittest.TestCase):
    def test_the_line_that_earns_more_per_unit_ships_first_by_revenue(self):
        small = probe("a-1", "o-1", "10.00", "2026-12-01", 5)
        rich = probe("b-1", "o-2", "30.00", "2026-12-05", 5)
        self.assertEqual(packed(short_today.BY_REVENUE, small, rich, left=5), (["b-1"], ["a-1"]))
        self.assertEqual(packed(short_today.OLDEST_FIRST, small, rich, left=5), (["a-1"], ["b-1"]))

    def test_the_same_revenue_per_unit_ships_the_older_requested_date_first(self):
        newer = probe("a-1", "o-1", "10.00", "2026-12-09", 5)
        older = probe("b-1", "o-2", "20.00", "2026-12-02", 10)
        self.assertEqual(packed(short_today.BY_REVENUE, newer, older, left=10), (["b-1"], ["a-1"]))

    def test_the_same_requested_date_ships_the_lower_order_uid_then_the_lower_line_uid_under_oldest_first(self):
        high = probe("a-1", "o-2", "10.00", "2026-12-09", 5)
        low = probe("z-1", "o-1", "10.00", "2026-12-09", 5)
        self.assertEqual(packed(short_today.OLDEST_FIRST, high, low, left=5), (["z-1"], ["a-1"]))
        first = probe("o-1-2", "o-1", "10.00", "2026-12-09", 5)
        second = probe("o-1-1", "o-1", "10.00", "2026-12-09", 5)
        self.assertEqual(packed(short_today.OLDEST_FIRST, first, second, left=5), (["o-1-1"], ["o-1-2"]))

    def test_a_line_too_big_waits_and_a_later_smaller_line_ships(self):
        big = probe("a-1", "o-1", "90.00", "2026-12-01", 8)
        small = probe("b-1", "o-2", "10.00", "2026-12-02", 3)
        self.assertEqual(packed(short_today.OLDEST_FIRST, big, small, left=5), (["b-1"], ["a-1"]))
        self.assertEqual(packed(short_today.BY_REVENUE, big, small, left=5), (["b-1"], ["a-1"]))
        after = probe("c-1", "o-3", "10.00", "2026-12-03", 2)
        self.assertEqual(packed(short_today.OLDEST_FIRST, big, small, after, left=5), (["b-1", "c-1"], ["a-1"]))

    def test_a_line_that_fits_exactly_ships(self):
        line = probe("a-1", "o-1", "10.00", "2026-12-01", 5)
        self.assertEqual(packed(short_today.OLDEST_FIRST, line, left=5), (["a-1"], []))
        self.assertEqual(packed(short_today.OLDEST_FIRST, line, left=Decimal("4.9")), ([], ["a-1"]))


if __name__ == "__main__":
    unittest.main()
