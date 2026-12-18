"""Tier 1: the move suppliers decision (ocudocket.kinds.move_suppliers) over the supplied dataset through the CSV reader (the host
cache that `python3 -I ci/dataset.py fetch` fills), for both as-of dates, over small changes of those tables, and over probe
suppliers for the share edge. Every stated figure is read from expected/ (move-suppliers, step-1-engine, step-2a-engine and
step-3-engine); no expected figure is copied into this file."""
import datetime
import json
import math
import os
import re
import unittest
from decimal import Decimal
from fractions import Fraction
from unittest import mock

from ocudocket import candidates, items, plugins
from ocudocket.engine import deliveries, figures, figures_2a, figures_3, ordering, stock, supply, today
from ocudocket.kinds import move_suppliers, stop_buying
from ocudocket_io import csv_files, expected, manifest
from tests import dataset_cache

ROOT = dataset_cache.ROOT
EXPECTED = os.path.join(ROOT, "expected")
DECLARATION = os.path.join(ROOT, "src", "OcuDocket", "Ops", "UnreliableShareSetting.cls")
DATASET = "supplied"
DATES = ("2026-12-11", "2026-12-14")
OWNER = move_suppliers.KIND
ONE, TWO, THREE = figures.OWNER, figures_2a.OWNER, figures_3.OWNER
SHIPMENTS = deliveries.SHIPMENTS
ORDERS = deliveries.ORDERS
ORDER_LINES = deliveries.ORDER_LINES
DATA = {}
ATTRIBUTES = [*candidates.HEAD, "detail"]


def tables():
    """The supplied dataset's tables, read once."""
    if not DATA:
        DATA.update(csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder()))
    return DATA


def context(as_of, **settings):
    return {"dataset": DATASET, "asOf": as_of, "horizon": manifest.load(dataset_cache.SUPPLIED)["horizon"], "settings": dict(settings)}


def figures_of(as_of, owner):
    found = expected.read(EXPECTED, DATASET, as_of, [owner])
    assert len(found) == 1, "no %s file for %s" % (owner, as_of)
    return found[0]["figures"]


def named(as_of, name):
    """The figure of the kind's file: move-suppliers.<name>."""
    return figures_of(as_of, OWNER)["%s.%s" % (OWNER, name)]


def candidate(as_of, data=None, **settings):
    found = move_suppliers.detect(data or tables(), context(as_of, **settings), None)
    assert len(found) == 1
    return found[0]


def option(item, option_id):
    return [one for one in item["options"] if one["id"] == option_id][0]


def changed(table, change, data=None):
    """The tables (the supplied ones when data is None) with the rows of one table replaced by copies that change(row) has changed."""
    base = data or tables()
    data = dict(base)
    data[table] = [change(dict(row)) for row in base[table]]
    return data


def nothing_short(as_of, data=None, part="PART002"):
    """The tables where every line of the named suppliers is for the part (neither short nor short today) at its price, so that no
    line of an unreliable supplier is for a short part or a part short today."""
    base = data or tables()
    owners = {row["ID"]: row["SupplierId"] for row in base[ORDERS]}
    named_ones = set(unreliable_uids(as_of))
    price = stock.unit_prices(base)[part]

    def other_part(row):
        if owners[row["OrderId"]] not in named_ones:
            return row
        return dict(row, ProductId=part, Value=str(Decimal(row["Quantity"]) * Decimal(price.numerator) / Decimal(price.denominator)))

    return changed(ORDER_LINES, other_part, base)


def late_delivery(days, data=None):
    """The tables where the first delivered shipment of SUP-0001 arrived days after its requested delivery date."""
    base = data or tables()
    first = next(row for row in base[SHIPMENTS] if row["DeliveryDate"] and row["SupplierId"] == "SUP-0001")
    late = (datetime.date.fromisoformat(first["RequestedDeliveryDate"][:10]) + datetime.timedelta(days=days)).isoformat()
    return changed(SHIPMENTS, lambda row: dict(row, DeliveryDate=late + " 09:00:00") if row["ID"] == first["ID"] else row, base)


def new_short_parts(as_of, data, suppliers, days):
    """The parts that are short once the requested delivery dates of the suppliers' orders are days later and were not short
    before, worked here from the engine's supply and the kind's delay of the tables."""
    horizon = context(as_of)["horizon"]
    before = set(supply.supply(data, as_of, horizon, stock.DEFAULT_MINIMUM_DAYS)["short"])
    after = set(supply.supply(move_suppliers._delayed(data, set(suppliers), days), as_of, horizon, stock.DEFAULT_MINIMUM_DAYS)["short"])
    return after - before


def new_short_figures(as_of, data, suppliers, days):
    """[(part, first short day, whole units short that day)] of the parts that new_short_parts finds, earliest first day then lower
    uid, worked here from the engine's delayed supply (the unmet need that day, rounded half up)."""
    horizon = context(as_of)["horizon"]
    after = supply.supply(move_suppliers._delayed(data, set(suppliers), days), as_of, horizon, stock.DEFAULT_MINIMUM_DAYS)
    found = []
    for part in new_short_parts(as_of, data, suppliers, days):
        day = after["parts"][part]["shortDays"][0]
        found.append((part, day, math.floor(Fraction(after["parts"][part]["days"][day]["short"]) + Fraction(1, 2))))
    return sorted(found, key=lambda one: (one[1], one[0]))


def unreliable_uids(as_of):
    """The suppliers the expected file names, as a list of uids."""
    return named(as_of, "unreliable").split()


def named_suppliers(item):
    """The uids of the suppliers an item's supplier facts name, from the keys of the facts."""
    return [one["params"]["supplier"]["key"].split(".")[1].upper() for one in item["facts"] if one["key"] == OWNER + ".fact.supplier"]


def worked_lines(as_of, data=None):
    """The lines on order of the unreliable suppliers, worked here from the engine's functions and the order table: the engine's
    lines on order whose purchase order's supplier is a named supplier. {uid, part, supplier}."""
    data = data or tables()
    shipments = deliveries.supply_shipments(data)
    lines = deliveries.on_order(deliveries.purchase_orders(data), deliveries.purchase_order_lines(data), shipments)
    owners = {row["ID"]: row["SupplierId"] for row in data[ORDERS]}
    named_ones = set(unreliable_uids(as_of))
    return [{**line, "supplier": owners[line["order"]]} for line in lines if owners[line["order"]] in named_ones]


def expected_late(as_of, lines, moved):
    """The lines expected late, worked line by line from the engine's on-time counts and supplier choice: one minus onTime over
    delivered of the supplier a line ends up with, summed exactly and rounded half up."""
    shares = deliveries.on_time_share(deliveries.supply_shipments(tables()), deliveries.suppliers(tables()))
    chosen = ordering.supplier_choice(shares)
    total = Fraction(0)
    for line in lines:
        found = shares[chosen if line["uid"] in moved else line["supplier"]]
        total += 1 - Fraction(found["onTime"], found["delivered"])
    return math.floor(total + Fraction(1, 2))


def delivered_row(uid, supplier, on_time):
    """A delivered supplier shipment row that is on time or one day late."""
    template = next(row for row in tables()[SHIPMENTS] if row["DeliveryDate"])
    return dict(
        template,
        ID=uid,
        SupplierId=supplier,
        ShipDate="2026-11-01 09:00:00",
        DeliveryDate="2026-11-05 09:00:00" if on_time else "2026-11-06 09:00:00",
        RequestedDeliveryDate="2026-11-05 09:00:00",
    )


def with_counts(**counts):
    """The tables where each named supplier has only delivered shipments, onTime of delivered of them on time ({supplier: (onTime,
    delivered)}), and every other row of the shipment table stays."""
    kept = [row for row in tables()[SHIPMENTS] if row["SupplierId"] not in counts]
    added = []
    for supplier, (on_time, delivered) in counts.items():
        added.extend(delivered_row("%s-%d" % (supplier, place), supplier, place < on_time) for place in range(delivered))
    data = dict(tables())
    data[SHIPMENTS] = kept + added
    return data


class FridayTest(unittest.TestCase):
    AS_OF = DATES[0]

    def test_the_scan_lists_the_kind_at_step_3_only_and_the_candidate_comes_through_it(self):
        self.assertIn({"group": "kinds", "id": OWNER, "step": "3"}, plugins.scan(["0", "1", "2a", "3"]))
        self.assertNotIn(OWNER, [one["id"] for one in plugins.scan(["0", "1", "2a"])])
        self.assertEqual((move_suppliers.STEP, move_suppliers.KIND), ("3", "move-suppliers"))
        listed = [one for one in plugins.scan(["0", "1", "2a", "3"]) if one["id"] == OWNER]
        found = plugins.detect(listed, tables(), context(self.AS_OF), None)
        self.assertEqual([one["uid"] for one in found], ["move-suppliers__all"])
        self.assertEqual((found[0]["subject"], found[0]["kind"], found[0]["group"]), ("all", OWNER, "kinds"))
        self.assertLessEqual(len(found[0]["fields"]["detail"]), items.DETAIL_LENGTH)
        self.assertEqual([one["id"] for one in json.loads(found[0]["fields"]["detail"])["options"]], ["move-short", "move-all", "keep"])

    def test_every_figure_of_the_kind_equals_the_expected_file(self):
        own = figures_of(self.AS_OF, OWNER)
        worked = move_suppliers.figures(tables(), context(self.AS_OF))
        self.assertEqual(sorted(worked), sorted(own))
        found = [{"owner": OWNER, "file": "expected/%s/%s/%s.json" % (DATASET, self.AS_OF, OWNER), "figures": own}]
        self.assertIsNone(expected.check(found, {OWNER: worked})["difference"])

    def test_no_figure_of_the_kind_is_a_figure_another_file_owns(self):
        own = re.compile(
            r"move-suppliers\.(unreliable|deadline|money-at-risk|past\.lines|recommended|keep\.late|lateness\.(days|new-short)"
            r"|move-(short|all)\.(lines|units|value|late|after)|move-short\.part[0-9]+\.(lines|units|value))"
        )
        for name in figures_of(self.AS_OF, OWNER):
            self.assertIsNotNone(own.fullmatch(name), name)
        for owner in (ONE, TWO, THREE):
            self.assertEqual(set(figures_of(self.AS_OF, OWNER)) & set(figures_of(self.AS_OF, owner)), set(), owner)

    def test_the_named_suppliers_and_their_counts_are_the_step_1_engine_files_and_every_other_supplier_is_at_or_above_the_share(self):
        engine = figures_of(self.AS_OF, ONE)
        item = candidate(self.AS_OF)
        self.assertEqual(named_suppliers(item), unreliable_uids(self.AS_OF))
        facts =[one for one in item["facts"] if one["key"] == OWNER + ".fact.supplier"]
        for fact, uid in zip(facts, unreliable_uids(self.AS_OF)):
            self.assertEqual(fact["params"]["onTime"], items.number(engine["on-time.%s.on-time" % uid.lower()]), uid)
            self.assertEqual(fact["params"]["delivered"], items.number(engine["on-time.%s.delivered" % uid.lower()]), uid)
            self.assertEqual(fact["params"]["supplier"], items.keyed("move-suppliers.%s.name" % uid.lower()), uid)
            self.assertLess(Fraction(engine["on-time.%s.on-time" % uid.lower()], engine["on-time.%s.delivered" % uid.lower()]), Fraction(75, 100))
        every = {name.split(".")[1] for name in engine if name.startswith("on-time.") and name.endswith(".delivered")}
        others = every - {uid.lower() for uid in unreliable_uids(self.AS_OF)}
        self.assertTrue(others)
        for uid in others:
            self.assertGreaterEqual(Fraction(engine["on-time.%s.on-time" % uid], engine["on-time.%s.delivered" % uid]), Fraction(75, 100), uid)

    def test_the_supplier_the_lines_go_to_is_the_step_3_engine_files_supplier_choice(self):
        item = candidate(self.AS_OF)
        chosen = figures_of(self.AS_OF, THREE)["supplier-choice.supplier"]
        self.assertEqual(option(item, "move-all")["params"]["to"], items.keyed("move-suppliers.%s.name" % chosen.lower()))
        fact = [one for one in item["facts"] if one["key"] == OWNER + ".fact.to"][0]
        engine = figures_of(self.AS_OF, ONE)
        self.assertEqual(fact["params"]["to"], items.keyed("move-suppliers.%s.name" % chosen.lower()))
        self.assertEqual(fact["params"]["toOnTime"], items.number(engine["on-time.%s.on-time" % chosen.lower()]))
        self.assertEqual(fact["params"]["toDelivered"], items.number(engine["on-time.%s.delivered" % chosen.lower()]))

    def test_the_deadline_and_the_money_at_risk_are_the_kinds_file_and_the_step_2a_engine_files_decision_order_inputs(self):
        item = candidate(self.AS_OF)
        self.assertEqual(item["deadline"], named(self.AS_OF, "deadline"))
        self.assertEqual(item["moneyAtRisk"], named(self.AS_OF, "money-at-risk"))
        engine = figures_of(self.AS_OF, TWO)
        if self.AS_OF != DATES[0]:
            self.assertNotIn("decision-order.move-suppliers.deadline", engine)
            return
        self.assertEqual(item["deadline"], engine["decision-order.move-suppliers.deadline"])
        self.assertEqual(item["moneyAtRisk"], engine["decision-order.move-suppliers.money-at-risk"])

    def test_the_deadline_is_the_earliest_requested_ship_date_after_the_as_of_date_and_not_the_earliest_overall(self):
        lines = move_suppliers._worked(tables(), context(self.AS_OF))["lines"]
        ships = sorted(line["ship"] for line in lines)
        self.assertLess(ships[0], self.AS_OF)
        self.assertNotEqual(ships[0], named(self.AS_OF, "deadline"))
        self.assertEqual(min(day for day in ships if day > self.AS_OF), named(self.AS_OF, "deadline"))
        self.assertEqual(sum(1 for day in ships if day < self.AS_OF), named(self.AS_OF, "past.lines"))
        item = candidate(self.AS_OF)
        self.assertEqual(item["params"]["past"], items.count(named(self.AS_OF, "past.lines"), move_suppliers.LINE))

    def test_the_options_lines_units_value_late_amount_labels_and_effect(self):
        item = candidate(self.AS_OF)
        self.assertEqual([one["id"] for one in item["options"]], ["move-short", "move-all", "keep"])
        self.assertEqual([one["productNumber"] for one in item["options"]], [1, 2, 3])
        self.assertEqual([one["labels"] for one in item["options"]], [["recommended"], [], ["leave-as-is"]])
        self.assertEqual(named(self.AS_OF, "recommended"), option(item, "move-short")["productNumber"])
        for name in ("move-short", "move-all"):
            one = option(item, name)
            self.assertEqual(one["params"]["lines"], items.count(named(self.AS_OF, name + ".lines"), move_suppliers.LINE), name)
            self.assertEqual(one["params"]["units"], items.count(named(self.AS_OF, name + ".units"), move_suppliers.UNIT), name)
            self.assertEqual(one["params"]["value"], items.money(named(self.AS_OF, name + ".value")), name)
            self.assertEqual(one["params"]["late"], items.number(named(self.AS_OF, name + ".late")), name)
            self.assertEqual(one["params"]["allLines"], items.count(named(self.AS_OF, "move-all.lines"), move_suppliers.LINE), name)
            self.assertEqual(one["amount"], named(self.AS_OF, name + ".value"), name)
            self.assertEqual(
                one["effect"],
                [{"key": "move-suppliers.effect.on-order", "before": items.money(named(self.AS_OF, "money-at-risk")), "after": items.money(
                    str(Decimal(named(self.AS_OF, "money-at-risk")) - Decimal(named(self.AS_OF, name + ".value"))))}],
                name,
            )
            self.assertEqual(one["effect"][0]["after"], items.money(named(self.AS_OF, name + ".after")), name)
        keep = option(item, "keep")
        self.assertIsNone(keep["amount"])
        self.assertEqual(keep["effect"], [])
        self.assertEqual(keep["params"]["late"], items.number(named(self.AS_OF, "keep.late")))
        self.assertEqual(keep["params"]["allLines"], items.count(named(self.AS_OF, "move-all.lines"), move_suppliers.LINE))
        self.assertEqual(option(item, "move-all")["amount"], named(self.AS_OF, "money-at-risk"))
        self.assertEqual(option(item, "move-all")["effect"][0]["after"], items.money("0.00"))
        self.assertEqual(named(self.AS_OF, "move-all.after"), "0.00")
        self.assertEqual([one["notes"] for one in item["options"]], [["move-suppliers.note.move-short"], ["move-suppliers.note.move-all"], ["move-suppliers.note.keep"]])

    def test_the_move_short_lines_by_part_are_the_files_and_add_up(self):
        parts = sorted({name.split(".")[2] for name in figures_of(self.AS_OF, OWNER) if name.startswith("move-suppliers.move-short.part")})
        self.assertTrue(parts)
        for field in ("lines", "units"):
            self.assertEqual(sum(named(self.AS_OF, "move-short.%s.%s" % (part, field)) for part in parts), named(self.AS_OF, "move-short." + field))
        self.assertEqual(sum(Decimal(named(self.AS_OF, "move-short.%s.value" % part)) for part in parts), Decimal(named(self.AS_OF, "move-short.value")))

    def test_each_options_late_equals_the_line_by_line_sum_worked_here(self):
        lines = worked_lines(self.AS_OF)
        every = {line["uid"] for line in lines}
        moves = move_suppliers._worked(tables(), context(self.AS_OF))["moves"]
        self.assertEqual(len(lines), named(self.AS_OF, "move-all.lines"))
        self.assertEqual(expected_late(self.AS_OF, lines, moves["move-short"]), named(self.AS_OF, "move-short.late"))
        self.assertEqual(expected_late(self.AS_OF, lines, every), named(self.AS_OF, "move-all.late"))
        self.assertEqual(expected_late(self.AS_OF, lines, set()), named(self.AS_OF, "keep.late"))
        self.assertGreater(named(self.AS_OF, "keep.late"), named(self.AS_OF, "move-short.late"))
        self.assertGreater(named(self.AS_OF, "move-short.late"), named(self.AS_OF, "move-all.late"))

    def test_a_moved_line_goes_to_the_supplier_choice_and_not_to_its_own_supplier(self):
        lines = worked_lines(self.AS_OF)
        late = option(candidate(self.AS_OF), "move-all")["params"]["late"]
        self.assertNotEqual(late, items.number(expected_late(self.AS_OF, lines, set())))
        self.assertEqual(late, items.number(expected_late(self.AS_OF, lines, {line["uid"] for line in lines})))

    def test_the_move_short_lines_are_exactly_the_lines_of_a_short_part_or_a_part_short_today(self):
        here = context(self.AS_OF)
        short = set(supply.supply(tables(), self.AS_OF, here["horizon"], stock.DEFAULT_MINIMUM_DAYS)["short"])
        short_today = {one["part"] for one in today.parts_short_today(tables(), self.AS_OF, stock.DEFAULT_MINIMUM_DAYS)["parts"]}
        self.assertTrue(short and short_today)
        wanted = {line["uid"] for line in worked_lines(self.AS_OF) if line["part"] in short | short_today}
        self.assertEqual(move_suppliers._worked(tables(), here)["moves"]["move-short"], wanted)
        self.assertEqual(len(wanted), named(self.AS_OF, "move-short.lines"))
        moved = {line["part"].lower() for line in worked_lines(self.AS_OF) if line["uid"] in wanted}
        self.assertEqual(moved, {name.split(".")[2] for name in figures_of(self.AS_OF, OWNER) if name.startswith("move-suppliers.move-short.part")})
        self.assertLess(moved, {part.lower() for part in short | short_today})

    def test_the_recommended_reason_params_are_the_files_figures(self):
        item = candidate(self.AS_OF)
        params = option(item, "move-short")["params"]
        self.assertEqual(params["allLate"], items.number(named(self.AS_OF, "move-all.late")))
        self.assertEqual(params["late"], items.number(named(self.AS_OF, "move-short.late")))
        self.assertEqual(params["otherLines"], items.number(named(self.AS_OF, "move-all.lines") - named(self.AS_OF, "move-short.lines")))
        self.assertEqual(params["value"], items.money(named(self.AS_OF, "move-short.value")))
        self.assertEqual(params["allValue"], items.money(named(self.AS_OF, "move-all.value")))
        self.assertEqual(params["allValue"], items.money(named(self.AS_OF, "money-at-risk")))
        self.assertEqual(named(self.AS_OF, "lateness.new-short"), 0)
        self.assertEqual(params["premise"], items.keyed(move_suppliers.SHORT_ONLY))
        self.assertEqual(params["lateness"], items.keyed(move_suppliers.NO_NEW_SHORT))
        for other in ("move-all", "keep"):
            for name in ("allLate", "premise", "lateness"):
                self.assertNotIn(name, option(item, other)["params"], other)

    def test_the_worst_lateness_on_record_is_worked_from_the_delivered_shipments_and_makes_no_new_short_part(self):
        worst = max(
            (datetime.date.fromisoformat(one["delivered"]) - datetime.date.fromisoformat(one["requested"])).days
            for one in deliveries.supply_shipments(tables())
            if one["delivered"] is not None
        )
        self.assertEqual(worst, named(self.AS_OF, "lateness.days"))
        self.assertEqual(named(self.AS_OF, "lateness.new-short"), 0)
        item = candidate(self.AS_OF)
        notes = [one for one in item["facts"] if one["key"] == OWNER + ".fact.on-order"][0]["notes"]
        self.assertEqual(notes, ["move-suppliers.note.price", "move-suppliers.note.can-move", "move-suppliers.note.risk"])

    def test_a_delivery_made_48_days_late_adds_a_short_part_whose_lines_move_too_and_the_reason_names_it(self):
        data = late_delivery(48)
        found = move_suppliers.figures(data, context(self.AS_OF))
        self.assertEqual(found[OWNER + ".lateness.days"], 48)
        item = candidate(self.AS_OF, data)
        added = new_short_parts(self.AS_OF, data, named_suppliers(item), 48)
        self.assertTrue(added)
        self.assertEqual(found[OWNER + ".lateness.new-short"], len(added))
        notes = [one for one in item["facts"] if one["key"] == OWNER + ".fact.on-order"][0]["notes"]
        self.assertEqual(notes, ["move-suppliers.note.price", "move-suppliers.note.can-move", "move-suppliers.note.risk-only"])
        params = option(item, "move-short")["params"]
        part, day, units = new_short_figures(self.AS_OF, data, named_suppliers(item), 48)[0]
        self.assertEqual(params["premise"], items.keyed(move_suppliers.NEWLY_SHORT))
        self.assertEqual(params["newUnits"], items.number(units))
        self.assertEqual(params["newPart"], items.keyed(move_suppliers._part_words(part, units)))
        self.assertEqual(params["newDay"], items.date(day))
        self.assertEqual(params["lateness"], items.keyed(move_suppliers.NONE))
        extra = [line for line in worked_lines(self.AS_OF, data) if line["part"] in added]
        self.assertTrue(extra)
        self.assertEqual(params["lines"], items.count(named(self.AS_OF, "move-short.lines") + len(extra), move_suppliers.LINE))
        wanted = {line["uid"] for line in worked_lines(self.AS_OF, data) if line["part"] in set(added) | self.parts_short(data)}
        self.assertEqual(move_suppliers._worked(data, context(self.AS_OF))["moves"]["move-short"], wanted)
        self.assertEqual(found[OWNER + ".move-short.lines"], len(wanted))

    def parts_short(self, data):
        """The short parts and the parts short today of the tables, from the engine."""
        short = set(supply.supply(data, self.AS_OF, context(self.AS_OF)["horizon"], stock.DEFAULT_MINIMUM_DAYS)["short"])
        return short | {one["part"] for one in today.parts_short_today(data, self.AS_OF, stock.DEFAULT_MINIMUM_DAYS)["parts"]}

    def test_the_fresh_item_holds_no_new_short_parameter_on_any_option(self):
        item = candidate(self.AS_OF)
        for one in item["options"]:
            self.assertFalse([name for name in one["params"] if name.startswith("new")], one["id"])

    def test_two_new_short_parts_both_move_and_the_reason_names_the_one_with_the_earliest_first_short_day_then_the_lower_uid(self):
        data = tables()
        here = context(self.AS_OF)
        real = supply.supply
        held = self.parts_short(data)
        first, second = sorted({line["part"] for line in worked_lines(self.AS_OF)} - held)[:2]
        window = real(data, self.AS_OF, here["horizon"], stock.DEFAULT_MINIMUM_DAYS)["days"]
        early, late = window[3], window[5]
        cases = (
            ({first: (late, 7), second: (early, 9)}, second),
            ({first: (early, 7), second: (late, 9)}, first),
            ({first: (early, 7), second: (early, 9)}, first),
        )
        for standing, named_part in cases:

            def stand_in(given, as_of, horizon, minimum=None):
                found = real(given, as_of, horizon, minimum)
                if given is data:
                    return found
                shown = {part: {"shortDays": [day], "days": {day: {"short": Fraction(units)}}} for part, (day, units) in standing.items()}
                return {**found, "short": sorted(set(found["short"]) | set(shown)), "parts": {**found["parts"], **shown}}

            with mock.patch.object(supply, "supply", side_effect=stand_in):
                worked = move_suppliers._worked(data, here)
                item = candidate(self.AS_OF, data)
            self.assertEqual({found["part"] for found in worked["lateness"]["new"]}, {first, second})
            moved = {line["uid"] for line in worked_lines(self.AS_OF, data) if line["part"] in held | {first, second}}
            self.assertEqual(worked["moves"]["move-short"], moved)
            day, units = standing[named_part]
            params = option(item, "move-short")["params"]
            self.assertEqual(worked["lateness"]["new"][0], {"part": named_part, "day": day, "units": units})
            self.assertEqual(params["newUnits"], items.number(units))
            self.assertEqual(params["newPart"], items.keyed(move_suppliers._part_words(named_part, units)))
            self.assertEqual(params["newDay"], items.date(day))

    def test_a_new_short_part_with_no_words_gets_the_unit_words(self):
        part = sorted(stock.unit_prices(tables()))[0]
        self.assertEqual(move_suppliers._part_words(part, 90), "%s.%s.many" % (OWNER, part.lower()))
        self.assertEqual(move_suppliers._part_words(part, 1), "%s.%s.one" % (OWNER, part.lower()))
        for uid in ("PART_4", "PART 4", "a.b", ""):
            self.assertEqual(move_suppliers._part_words(uid, 90), "move-suppliers.unit.many", uid)
            self.assertEqual(move_suppliers._part_words(uid, 1), "move-suppliers.unit.one", uid)

    def test_the_delay_moves_the_orders_of_the_unreliable_suppliers_only_and_by_the_worst_lateness(self):
        data = move_suppliers._delayed(tables(), {"SUP-0002"}, 6)
        before = {row["ID"]: row for row in tables()[ORDERS]}
        after = {row["ID"]: row for row in data[ORDERS]}
        moved = [uid for uid in before if before[uid]["RequestedDeliveryDate"] != after[uid]["RequestedDeliveryDate"]]
        self.assertTrue(moved)
        self.assertEqual({before[uid]["SupplierId"] for uid in moved}, {"SUP-0002"})
        for uid in moved:
            wanted = datetime.date.fromisoformat(before[uid]["RequestedDeliveryDate"][:10]) + datetime.timedelta(days=6)
            self.assertEqual(after[uid]["RequestedDeliveryDate"][:10], wanted.isoformat())
        own = changed(ORDER_LINES, lambda row: dict(row, RequestedDeliveryDate="2027-01-10") if row["OrderId"] == moved[0] else row)
        later = move_suppliers._delayed(own, {"SUP-0002"}, 6)
        self.assertEqual({row["RequestedDeliveryDate"] for row in later[ORDER_LINES] if row["OrderId"] == moved[0]}, {"2027-01-16"})

    def test_the_rows_are_the_lines_with_the_total_first_each_changed_by_the_options_that_move_it(self):
        item = candidate(self.AS_OF)
        rows = items.rows(OWNER, "kinds", item)
        self.assertEqual(rows["main"], 4)
        self.assertEqual(len(rows["columns"]), 5)
        total, lines = rows["rows"][0], rows["rows"][1:]
        self.assertEqual(total["kind"], "total")
        self.assertEqual(total["cells"][rows["main"]], items.money(named(self.AS_OF, "money-at-risk")))
        self.assertEqual(len(lines), named(self.AS_OF, "move-all.lines"))
        self.assertEqual(sum(row["cells"][3]["count"] for row in lines), named(self.AS_OF, "move-all.units"))
        self.assertEqual(sum(Decimal(row["cells"][4]["money"]) for row in lines), Decimal(named(self.AS_OF, "money-at-risk")))
        short = [row for row in lines if row["changedBy"] == ["move-short", "move-all"]]
        self.assertEqual(len(short), named(self.AS_OF, "move-short.lines"))
        self.assertEqual(sum(row["cells"][3]["count"] for row in short), named(self.AS_OF, "move-short.units"))
        self.assertEqual(sum(Decimal(row["cells"][4]["money"]) for row in short), Decimal(named(self.AS_OF, "move-short.value")))
        self.assertEqual([row["changedBy"] for row in lines if row not in short], [["move-all"]] * (len(lines) - len(short)))
        for row in lines:
            self.assertEqual(row["kind"], "row")
            self.assertEqual([list(cell) for cell in row["cells"]], [["text"], ["text"], ["date"], ["count", "unit"], ["money"]])
        parts = stop_buying._names(tables(), stop_buying.PRODUCT)
        ships = {row["ID"]: row["RequestShipDate"][:10] for row in tables()[ORDERS] if row["RequestShipDate"]}
        wanted = sorted(worked_lines(self.AS_OF), key=lambda one: (ships.get(one["order"], ""), one["part"], one["uid"]))
        self.assertEqual(
            [(row["cells"][2].get("date", ""), row["cells"][0]["text"], row["cells"][3]["count"]) for row in lines],
            [(ships.get(one["order"], ""), parts.get(one["part"], one["part"]), int(one["units"])) for one in wanted],
        )
        suppliers =stop_buying._names(tables(), stop_buying.SUPPLIER)
        self.assertEqual({row["cells"][1]["text"] for row in lines}, {suppliers[uid] for uid in unreliable_uids(self.AS_OF)})

    def test_the_rows_are_sorted_by_ship_date_then_part_then_line_uid(self):
        worked = move_suppliers._worked(tables(), context(self.AS_OF))
        ordered = move_suppliers._in_row_order(worked["lines"])
        keys = [(line["ship"] or "", line["part"], line["uid"]) for line in ordered]
        self.assertEqual(keys, sorted(keys))

    def test_the_stored_detail_holds_keys_and_numbers_never_a_text(self):
        stored = items.fields(OWNER, "kinds", candidate(self.AS_OF))["detail"]
        self.assertNotIn('"text"', stored)

    def test_the_stored_detail_of_a_move_option_names_no_supplier_but_by_key(self):
        stored = json.loads(items.fields(OWNER, "kinds", candidate(self.AS_OF))["detail"])
        chosen = figures_of(self.AS_OF, THREE)["supplier-choice.supplier"]
        self.assertEqual(stored["options"][0]["params"]["to"], {"key": "move-suppliers.%s.name" % chosen.lower()})


class MondayTest(FridayTest):
    AS_OF = DATES[1]

    def test_the_monday_figures_differ_from_the_friday_figures_in_the_deadline_and_the_past_lines_only(self):
        first, second = figures_of(DATES[0], OWNER), figures_of(DATES[1], OWNER)
        self.assertEqual(sorted(first), sorted(second))
        self.assertEqual(sorted(name for name in first if first[name] != second[name]), ["move-suppliers.deadline", "move-suppliers.past.lines"])


class SettingTest(unittest.TestCase):
    AS_OF = DATES[0]

    def test_a_missing_or_blank_setting_is_the_declarations_default(self):
        with open(DECLARATION, encoding="utf-8") as handle:
            declared = re.search(r'^Parameter Default = "?([^";]*)"?;', handle.read(), re.M).group(1)
        self.assertEqual(move_suppliers.DEFAULT_SHARE, int(declared))
        for settings in ({}, {"unreliable-share": ""}, {"unreliable-share": "  "}):
            self.assertEqual(move_suppliers._share({"settings": settings}), 75, settings)
        self.assertEqual(move_suppliers._share({}), 75)
        self.assertEqual(move_suppliers._share(None), 75)

    def test_a_whole_number_of_percent_from_0_to_100_is_the_share(self):
        for text, value in (("60", 60), ("0", 0), ("100", 100), (" 55 ", 55)):
            self.assertEqual(move_suppliers._share({"settings": {"unreliable-share": text}}), value)

    def test_a_bad_setting_raises_naming_the_key(self):
        for text in ("abc", "-1", "101", "7.5", 60):
            with self.subTest(text=text):
                with self.assertRaisesRegex(ValueError, "unreliable-share"):
                    move_suppliers.detect(tables(), context(self.AS_OF, **{"unreliable-share": text}), None)
                with self.assertRaisesRegex(ValueError, "unreliable-share"):
                    move_suppliers.figures(tables(), context(self.AS_OF, **{"unreliable-share": text}))

    def test_a_share_of_60_names_only_the_supplier_below_it_and_its_lines(self):
        engine = figures_of(self.AS_OF, ONE)
        below = sorted(
            name.split(".")[1].upper()
            for name in engine
            if name.startswith("on-time.") and name.endswith(".delivered") and engine[name]
            and Fraction(engine[name[: -len("delivered")] + "on-time"], engine[name]) < Fraction(60, 100)
        )
        self.assertTrue(below)
        self.assertLess(set(below), set(unreliable_uids(self.AS_OF)))
        item = candidate(self.AS_OF, None, **{"unreliable-share": "60"})
        self.assertEqual(named_suppliers(item), below)
        lines = [line for line in worked_lines(self.AS_OF) if line["supplier"] in below]
        self.assertEqual(item["params"]["lines"], items.count(len(lines), move_suppliers.LINE))
        self.assertEqual(move_suppliers.figures(tables(), context(self.AS_OF, **{"unreliable-share": "60"}))["move-suppliers.unreliable"], " ".join(below))

    def test_a_share_of_55_names_no_supplier_so_there_is_no_candidate_and_no_figure(self):
        here = context(self.AS_OF, **{"unreliable-share": "55"})
        self.assertEqual(move_suppliers.detect(tables(), here, None), [])
        self.assertEqual(move_suppliers.figures(tables(), here), {})

    def test_a_share_of_100_makes_the_supplier_choice_itself_unreliable_so_there_is_no_candidate(self):
        self.assertEqual(move_suppliers.detect(tables(), context(self.AS_OF, **{"unreliable-share": "100"}), None), [])

    def test_a_supplier_at_exactly_the_share_is_not_unreliable_and_one_just_below_it_is_though_its_rounded_share_reads_75(self):
        data = with_counts(**{"SUP-0002": (3, 4), "SUP-0005": (2999, 4000)})
        shares = deliveries.on_time_share(deliveries.supply_shipments(data), deliveries.suppliers(data))
        self.assertEqual((shares["SUP-0002"]["onTime"], shares["SUP-0002"]["delivered"], shares["SUP-0002"]["share"]), (3, 4, Decimal("75.0")))
        self.assertEqual((shares["SUP-0005"]["onTime"], shares["SUP-0005"]["delivered"], shares["SUP-0005"]["share"]), (2999, 4000, Decimal("75.0")))
        self.assertEqual(ordering.supplier_choice(shares), figures_of(self.AS_OF, THREE)["supplier-choice.supplier"])
        item = candidate(self.AS_OF, data)
        self.assertEqual(named_suppliers(item), ["SUP-0005"])
        facts = [one for one in item["facts"] if one["key"] == OWNER + ".fact.supplier"]
        self.assertEqual(facts[0]["params"]["onTime"], items.number(2999))
        self.assertEqual(facts[0]["params"]["delivered"], items.number(4000))

    def test_a_supplier_with_nothing_delivered_is_never_unreliable(self):
        data = with_counts(**{"SUP-0002": (0, 0), "SUP-0005": (0, 0)})
        self.assertEqual(move_suppliers.detect(data, context(self.AS_OF), None), [])


class EdgeTest(unittest.TestCase):
    AS_OF = DATES[0]

    def test_no_line_of_an_unreliable_supplier_for_a_short_part_leaves_move_short_out_and_keep_recommended(self):
        data = nothing_short(self.AS_OF)
        item = candidate(self.AS_OF, data)
        self.assertEqual([one["id"] for one in item["options"]], ["move-all", "keep"])
        self.assertEqual([one["productNumber"] for one in item["options"]], [2, 3])
        self.assertEqual(option(item, "keep")["labels"], ["recommended", "leave-as-is"])
        self.assertEqual(option(item, "move-all")["labels"], [])
        self.assertEqual(items.fields(OWNER, "kinds", item)["detail"].count('"recommended"'), 1)
        self.assertNotIn("allLate", option(item, "move-all")["params"])
        found = move_suppliers.figures(data, context(self.AS_OF))
        self.assertEqual(found[OWNER + ".recommended"], 3)
        self.assertFalse([name for name in found if name.startswith(OWNER + ".move-short")])
        rows = items.rows(OWNER, "kinds", item)["rows"][1:]
        self.assertEqual({tuple(row["changedBy"]) for row in rows}, {("move-all",)})
        self.assertEqual(option(item, "keep")["params"]["premise"], items.keyed(move_suppliers.SHORT_ONLY))
        self.assertNotIn("premise", option(item, "move-all")["params"])

    def test_with_nothing_short_and_a_delivery_made_60_days_late_the_new_short_part_makes_move_short_the_recommended_option(self):
        data = late_delivery(60, nothing_short(self.AS_OF, part="PART003"))
        item = candidate(self.AS_OF, data)
        added = new_short_parts(self.AS_OF, data, named_suppliers(item), 60)
        self.assertTrue(added)
        self.assertEqual(move_suppliers.figures(data, context(self.AS_OF))[OWNER + ".lateness.new-short"], len(added))
        self.assertEqual([one["id"] for one in item["options"]], ["move-short", "move-all", "keep"])
        self.assertEqual(option(item, "move-short")["labels"], ["recommended"])
        self.assertEqual(option(item, "keep")["labels"], ["leave-as-is"])
        self.assertEqual(items.fields(OWNER, "kinds", item)["detail"].count('"recommended"'), 1)
        every = {line["uid"] for line in worked_lines(self.AS_OF, data)}
        self.assertTrue(every)
        self.assertEqual({line["uid"] for line in worked_lines(self.AS_OF, data) if line["part"] in added}, every)
        self.assertEqual(move_suppliers._worked(data, context(self.AS_OF))["moves"]["move-short"], every)
        self.assertEqual(option(item, "move-short")["params"]["premise"], items.keyed(move_suppliers.NEWLY_SHORT))
        self.assertEqual(move_suppliers.figures(data, context(self.AS_OF))[OWNER + ".recommended"], 1)
        self.assertNotIn("premise", option(item, "keep")["params"])

    def test_no_better_supplier_gives_no_candidate(self):
        with mock.patch.object(ordering, "supplier_choice", return_value=None):
            self.assertEqual(move_suppliers.detect(tables(), context(self.AS_OF), None), [])
            self.assertEqual(move_suppliers.figures(tables(), context(self.AS_OF)), {})
        with mock.patch.object(ordering, "supplier_choice", return_value="SUP-0002"):
            self.assertEqual(move_suppliers.detect(tables(), context(self.AS_OF), None), [])

    def test_no_line_on_order_with_an_unreliable_supplier_gives_no_candidate(self):
        named_ones = set(unreliable_uids(self.AS_OF))
        data = changed(ORDERS, lambda row: dict(row, Status="Closed") if row["SupplierId"] in named_ones else row)
        self.assertTrue(deliveries.on_order(deliveries.purchase_orders(data), deliveries.purchase_order_lines(data), deliveries.supply_shipments(data)))
        self.assertEqual(move_suppliers.detect(data, context(self.AS_OF), None), [])

    def test_no_ship_date_after_the_as_of_date_makes_the_as_of_date_the_deadline(self):
        data = changed(ORDERS, lambda row: dict(row, RequestShipDate="2026-12-01") if row["SupplierId"] in unreliable_uids(self.AS_OF) else row)
        item = candidate(self.AS_OF, data)
        self.assertEqual(item["deadline"], self.AS_OF)
        self.assertEqual(move_suppliers.figures(data, context(self.AS_OF))[OWNER + ".deadline"], self.AS_OF)
        self.assertEqual(item["params"]["past"], items.count(named(self.AS_OF, "move-all.lines"), move_suppliers.LINE))

    def test_a_line_with_no_requested_ship_date_has_an_empty_ship_cell_and_is_not_past(self):
        data = changed(ORDERS, lambda row: dict(row, RequestShipDate="") if row["SupplierId"] == "SUP-0002" else row)
        item = candidate(self.AS_OF, data)
        rows = items.rows(OWNER, "kinds", item)["rows"][1:]
        self.assertEqual(rows[0]["cells"][2], items.text(""))
        self.assertEqual(len(rows), named(self.AS_OF, "move-all.lines"))
        ships = {row["ID"]: row["RequestShipDate"][:10] for row in data[ORDERS] if row["RequestShipDate"]}
        dated = [ships[line["order"]] for line in worked_lines(self.AS_OF, data) if line["order"] in ships]
        self.assertLess(len(dated), len(rows))
        past = sum(1 for day in dated if day < self.AS_OF)
        self.assertEqual(item["params"]["past"], items.count(past, move_suppliers.LINE))
        self.assertEqual(move_suppliers.figures(data, context(self.AS_OF))[OWNER + ".past.lines"], past)
        self.assertEqual(item["deadline"], min(day for day in dated if day > self.AS_OF))

    def test_a_settled_candidate_is_not_raised_again(self):
        listed = [one for one in plugins.scan(["0", "1", "2a", "3"]) if one["id"] == OWNER]
        returned = plugins.detect(listed, tables(), context(self.AS_OF), None)
        held = [{"uid": returned[0]["uid"], "kind": OWNER, "subject": "all", "state": "settled"}]
        self.assertEqual(candidates.match(returned, held, ATTRIBUTES)["plan"], [])

    def test_a_supplier_uid_that_is_no_key_segment_passes_the_fallback_key(self):
        self.assertEqual(move_suppliers._supplier_key("SUP-0002"), "move-suppliers.sup-0002.name")
        self.assertEqual(move_suppliers._supplier_key("SUP_9"), "move-suppliers.subject.fallback")
        self.assertEqual(move_suppliers._supplier_key("SUP 9"), "move-suppliers.subject.fallback")
        self.assertEqual(move_suppliers._supplier_key("a.b"), "move-suppliers.subject.fallback")

    def test_the_minimum_days_of_the_settings_reach_the_short_parts(self):
        with mock.patch.object(supply, "supply", wraps=supply.supply) as called, mock.patch.object(
            today, "parts_short_today", wraps=today.parts_short_today
        ) as parts:
            move_suppliers.detect(tables(), context(self.AS_OF, **{"minimum-days": "45"}), None)
        self.assertEqual({call.args[3] for call in called.call_args_list}, {45})
        self.assertEqual({call.args[2] for call in parts.call_args_list}, {45})

    def test_the_comparison_uses_the_counts_and_not_the_rounded_share(self):
        shares = {
            "A": {"delivered": 4, "onTime": 3, "share": Decimal("75.0")},
            "B": {"delivered": 4000, "onTime": 2999, "share": Decimal("75.0")},
            "C": {"delivered": 0, "onTime": 0, "share": None},
        }
        self.assertEqual(move_suppliers._unreliable(shares, 75), ["B"])
        self.assertEqual(move_suppliers._unreliable(shares, 76), ["A", "B"])
        self.assertEqual(move_suppliers._unreliable(shares, 0), [])


class SettingMondayTest(SettingTest):
    AS_OF = DATES[1]


class EdgeMondayTest(EdgeTest):
    AS_OF = DATES[1]


if __name__ == "__main__":
    unittest.main()
