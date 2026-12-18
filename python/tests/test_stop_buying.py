"""Tier 1: the stop buying decision (ocudocket.kinds.stop_buying) over the supplied dataset through the CSV reader (the host cache that
`python3 -I ci/dataset.py fetch` fills), for both as-of dates, and over small changes of those tables for the edges of the stop rule.
Every stated figure is read from expected/ (stop-buying and step-2a-engine); no expected figure is copied into this file."""
import copy
import json
import os
import unittest
from datetime import date, timedelta
from decimal import Decimal
from fractions import Fraction

from ocudocket import items, plugins
from ocudocket.engine import figures_2a
from ocudocket.kinds import stop_buying
from ocudocket_io import csv_files, expected, manifest
from tests import dataset_cache
from tests import test_unpriced_part as unpriced

ROOT = dataset_cache.ROOT
EXPECTED = os.path.join(ROOT, "expected")
DATASET = "supplied"
DATES = ("2026-12-11", "2026-12-14")
OWNER = stop_buying.KIND
STEP_2A = figures_2a.OWNER
ORDERS = "SC_Data.PurchaseOrder"
LINES = "SC_Data.PurchaseOrderLine"
SHIPMENTS = "SC_Data.SupplyShipment"
SHIPMENT_LINES = "SC_Data.SupplyShipmentLine"
DATA = {}


def tables():
    """The supplied dataset's tables, read once."""
    if not DATA:
        DATA.update(csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder()))
    return DATA


def context(as_of, minimum="21"):
    return {"dataset": DATASET, "asOf": as_of, "horizon": manifest.load(dataset_cache.SUPPLIED)["horizon"], "settings": {"minimum-days": minimum}}


def figures_of(as_of, owner):
    found = expected.read(EXPECTED, DATASET, as_of, [owner])
    assert len(found) == 1, "no %s file for %s" % (owner, as_of)
    return found[0]["figures"]


def candidate(as_of, data=None, minimum="21"):
    found = stop_buying.detect(data or tables(), context(as_of, minimum), None)
    assert len(found) == 1
    return found[0]


def option(item, option_id):
    return [one for one in item["options"] if one["id"] == option_id][0]


def changed(table, change):
    """The tables with the rows of one table replaced by copies that change(row) has changed (it returns the new row, or None to drop it)."""
    data = dict(tables())
    rows = []
    for row in tables()[table]:
        new = change(dict(row))
        if new is not None:
            rows.append(new)
    data[table] = rows
    return data


def stoppable(as_of, data=None):
    return stop_buying._worked(data or tables(), context(as_of))["stoppable"]


class FridayTest(unittest.TestCase):
    AS_OF = DATES[0]

    def test_the_scan_lists_the_kind_at_step_2a_only_and_one_candidate_comes_through_it(self):
        self.assertIn({"group": "kinds", "id": OWNER, "step": "2a"}, plugins.scan(["0", "1", "2a"]))
        self.assertNotIn(OWNER, [one["id"] for one in plugins.scan(["0", "1"])])
        self.assertEqual((stop_buying.STEP, stop_buying.KIND), ("2a", "stop-buying"))
        self.assertTrue(callable(stop_buying.plan))
        listed = [one for one in plugins.scan(["0", "1", "2a"]) if one["id"] == OWNER]
        found = plugins.detect(listed, tables(), context(self.AS_OF), None)
        self.assertEqual([one["uid"] for one in found], ["stop-buying__all"])
        self.assertEqual((found[0]["subject"], found[0]["kind"], found[0]["group"]), ("all", OWNER, "kinds"))
        self.assertLessEqual(len(found[0]["fields"]["detail"]), items.DETAIL_LENGTH)
        self.assertTrue(json.loads(found[0]["fields"]["detail"])["acts"])
        self.assertLessEqual(len(found[0]["uid"]), 50)

    def test_every_figure_of_the_kind_equals_the_expected_file(self):
        own = figures_of(self.AS_OF, OWNER)
        worked = stop_buying.figures(tables(), context(self.AS_OF))
        self.assertEqual(sorted(worked), sorted(own))
        found = [{"owner": OWNER, "file": "expected/%s/%s/%s.json" % (DATASET, self.AS_OF, OWNER), "figures": own}]
        self.assertIsNone(expected.check(found, {OWNER: worked})["difference"])

    def test_the_item_states_the_figures_of_the_file_and_of_the_engine_file(self):
        item = candidate(self.AS_OF)
        own = figures_of(self.AS_OF, OWNER)
        engine = figures_of(self.AS_OF, STEP_2A)
        self.assertEqual(item["params"]["parts"], items.count(own["stop-buying.covered.parts"], stop_buying.PART))
        self.assertEqual(item["params"]["lines"], items.count(own["stop-buying.stoppable.lines"], stop_buying.LINE))
        self.assertEqual(item["params"]["units"], items.count(own["stop-buying.stoppable.units"], stop_buying.UNIT))
        self.assertEqual(item["params"]["value"], items.money(own["stop-buying.stoppable.value"]))
        self.assertEqual(item["moneyAtRisk"], own["stop-buying.stoppable.value"])
        self.assertEqual(item["deadline"], own["stop-buying.deadline"])
        self.assertEqual(item["params"]["horizon"], items.date(context(self.AS_OF)["horizon"]))
        self.assertEqual(item["params"]["onOrderLines"], items.count(engine["supply.covered.on-order.lines"], stop_buying.LINE))
        self.assertEqual(item["params"]["onOrderUnits"], items.count(engine["supply.covered.on-order.units"], stop_buying.UNIT))
        self.assertEqual(item["params"]["onOrder"], items.money(engine["supply.covered.on-order.value"]))
        if "supply.covered.parts" in engine:
            self.assertEqual(sorted(stop_buying._worked(tables(), context(self.AS_OF))["covered"]), engine["supply.covered.parts"].split())

    def test_the_lines_on_order_are_the_engines_covered_lines_on_order(self):
        worked = stop_buying._worked(tables(), context(self.AS_OF))
        self.assertEqual(len(worked["on_order"]), worked["coveredOnOrder"]["lines"])
        self.assertEqual(sum((Fraction(line["units"]) for line in worked["on_order"]), Fraction(0)), worked["coveredOnOrder"]["units"])
        self.assertEqual(stop_buying._value(worked["on_order"], worked["prices"]), worked["coveredOnOrder"]["value"])

    def test_the_engine_files_decision_order_inputs_agree_with_the_item(self):
        engine = figures_of(self.AS_OF, STEP_2A)
        item = candidate(self.AS_OF)
        if self.AS_OF != DATES[0]:
            self.assertNotIn("decision-order.stop-buying.deadline", engine)
            return
        self.assertEqual(item["deadline"], engine["decision-order.stop-buying.deadline"])
        self.assertEqual(item["moneyAtRisk"], engine["decision-order.stop-buying.money-at-risk"])

    def test_the_facts_state_the_covered_parts_on_order_with_the_forecast_and_expiry_notes_beside_the_first(self):
        item = candidate(self.AS_OF)
        engine = figures_of(self.AS_OF, STEP_2A)
        first, second = item["facts"]
        self.assertEqual(first["key"], "stop-buying.fact.on-order")
        self.assertEqual(first["figure"], items.money(engine["supply.covered.on-order.value"]))
        self.assertEqual(first["notes"], ["stop-buying.note.forecast", "stop-buying.note.expiry"])
        self.assertEqual(second["key"], "stop-buying.fact.stoppable")
        self.assertNotIn("notes", second)
        self.assertNotIn("figure", second)

    def test_the_options_labels_amounts_numbers_and_effect(self):
        item = candidate(self.AS_OF)
        own = figures_of(self.AS_OF, OWNER)
        engine = figures_of(self.AS_OF, STEP_2A)
        self.assertEqual([one["id"] for one in item["options"]], ["cancel", "defer", "keep"])
        self.assertEqual([one["productNumber"] for one in item["options"]], [1, 2, 3])
        self.assertEqual([one["labels"] for one in item["options"]], [["recommended"], ["cautious"], ["leave-as-is"]])
        self.assertEqual(sum("recommended" in one["labels"] for one in item["options"]), 1)
        self.assertEqual(option(item, "cancel")["amount"], own["stop-buying.stoppable.value"])
        self.assertEqual(option(item, "defer")["amount"], own["stop-buying.stoppable.value"])
        self.assertIsNone(option(item, "keep")["amount"])
        line = {"key": "stop-buying.effect.on-order", "before": items.money(engine["supply.covered.on-order.value"]), "after": items.money(own["stop-buying.after.value"])}
        self.assertEqual(option(item, "cancel")["effect"], [line])
        self.assertEqual(option(item, "defer")["effect"], [line])
        self.assertEqual(option(item, "keep")["effect"], [])
        self.assertEqual(Decimal(engine["supply.covered.on-order.value"]) - Decimal(own["stop-buying.stoppable.value"]), Decimal(own["stop-buying.after.value"]))

    def test_the_notes_sit_on_cancel_defer_and_keep(self):
        item = candidate(self.AS_OF)
        self.assertEqual(option(item, "cancel")["notes"], ["stop-buying.note.cancel"])
        self.assertEqual(option(item, "defer")["notes"], ["stop-buying.note.defer"])
        self.assertEqual(option(item, "keep")["notes"], ["stop-buying.note.keep"])

    def test_the_rows_start_with_the_total_add_up_and_name_parts_and_suppliers(self):
        item = candidate(self.AS_OF)
        own = figures_of(self.AS_OF, OWNER)
        rows = items.rows(OWNER, "kinds", item)
        self.assertEqual(rows["main"], 5)
        self.assertEqual(len(rows["rows"]), 1 + own["stop-buying.stoppable.lines"])
        total, lines = rows["rows"][0], rows["rows"][1:]
        self.assertEqual(total["kind"], "total")
        self.assertEqual(total["cells"][rows["main"]], {"money": own["stop-buying.stoppable.value"]})
        self.assertEqual(total["cells"][0], items.count(own["stop-buying.stoppable.lines"], stop_buying.LINE))
        self.assertEqual(total["cells"][4], items.count(own["stop-buying.stoppable.units"], stop_buying.UNIT))
        self.assertEqual(sum(Decimal(row["cells"][5]["money"]) for row in lines), Decimal(own["stop-buying.stoppable.value"]))
        self.assertEqual(sum(row["cells"][4]["count"] for row in lines), own["stop-buying.stoppable.units"])
        names = {row["Name"] for row in tables()["SC_Data.Product"]} | {row["Name"] for row in tables()["SC_Data.Supplier"]}
        for row in lines:
            self.assertEqual(row["kind"], "row")
            self.assertEqual(row["changedBy"], ["cancel", "defer"])
            self.assertIn(row["cells"][0]["text"], names)
            self.assertIn(row["cells"][1]["text"], names)
            self.assertNotRegex(row["cells"][0]["text"], r"^PART[0-9]+$")
            self.assertNotRegex(row["cells"][1]["text"], r"^SUP-[0-9]+$")
        self.assertEqual(lines[0]["cells"][2], items.date(own["stop-buying.deadline"]))
        names = {row["ID"]: row["Name"] for row in tables()["SC_Data.Product"]}
        suppliers = {row["ID"]: row["Name"] for row in tables()["SC_Data.Supplier"]}
        orders = {row["ID"]: row for row in tables()[ORDERS]}
        wanted = sorted(stoppable(self.AS_OF), key=lambda one: (one["ship"], one["part"], one["uid"]))
        self.assertEqual(
            [(row["cells"][2]["date"], row["cells"][0]["text"], row["cells"][1]["text"], row["cells"][3], row["cells"][4]["count"]) for row in lines],
            [
                (
                    one["ship"],
                    names[one["part"]],
                    suppliers[orders[one["order"]]["SupplierId"]],
                    items.date(orders[one["order"]]["RequestedDeliveryDate"][:10]),
                    stop_buying._whole(one["units"]),
                )
                for one in wanted
            ],
        )
        self.assertGreater(len({one["part"] for one in wanted if one["ship"] == wanted[0]["ship"]}), 1)

    def test_no_text_of_a_stored_part_holds_a_name_and_the_item_is_accepted_by_the_interface(self):
        item = candidate(self.AS_OF)
        stored = items.fields(OWNER, "kinds", item)
        detail = json.loads(stored["detail"])
        self.assertLessEqual(len(stored["detail"]), items.DETAIL_LENGTH)
        self.assertNotIn('"text"', stored["detail"])
        self.assertEqual([one["id"] for one in detail["options"]], ["cancel", "defer", "keep"])
        self.assertEqual(item["subject"], "all")

    def test_the_stop_rule_holds_for_every_line(self):
        data = tables()
        lines = {row["ID"]: row for row in data[LINES]}
        shipped = {row["OrderLineId"] for row in data[SHIPMENT_LINES]}
        shipped_orders = {lines[line]["OrderId"] for line in shipped if line in lines}
        orders = {row["ID"]: row for row in data[ORDERS]}
        found = stoppable(self.AS_OF)
        self.assertTrue(found)
        for line in found:
            self.assertNotIn(line["order"], shipped_orders)
            self.assertGreater(orders[line["order"]]["RequestShipDate"][:10], self.AS_OF)


class MondayTest(FridayTest):
    AS_OF = DATES[1]

    def test_the_monday_deadline_is_the_file_of_the_day(self):
        self.assertEqual(candidate(self.AS_OF)["deadline"], figures_of(self.AS_OF, OWNER)["stop-buying.deadline"])
        self.assertNotEqual(figures_of(DATES[0], OWNER)["stop-buying.deadline"], figures_of(self.AS_OF, OWNER)["stop-buying.deadline"])


class EdgeTest(unittest.TestCase):
    AS_OF = DATES[0]

    def first_order(self):
        """The uid of a stoppable order and the number of its stoppable lines."""
        order = stoppable(self.AS_OF)[0]["order"]
        return order, len([line for line in stoppable(self.AS_OF) if line["order"] == order])

    def lines_of(self, data):
        return len(stoppable(self.AS_OF, data))

    def test_an_order_with_a_shipment_line_is_not_stoppable_but_still_counts_on_order(self):
        order, count = self.first_order()
        before = stop_buying._worked(tables(), context(self.AS_OF))
        lines = [row for row in tables()[LINES] if row["OrderId"] == order]
        covered_line = [line for line in stoppable(self.AS_OF) if line["order"] == order][0]
        delivered = [row["ID"] for row in tables()[SHIPMENTS] if row["DeliveryDate"]][0]
        data = dict(tables())
        data[SHIPMENT_LINES] = tables()[SHIPMENT_LINES] + [
            {"ID": delivered + "-99", "ShipmentId": delivered, "OrderLineId": covered_line["uid"], "ProductId": covered_line["part"], "Quantity": "1"}
        ]
        self.assertGreater(len(lines), 0)
        after = stop_buying._worked(data, context(self.AS_OF))
        self.assertEqual(len(after["stoppable"]), len(before["stoppable"]) - count)
        self.assertNotIn(order, [line["order"] for line in after["stoppable"]])
        self.assertEqual(after["coveredOnOrder"]["lines"], before["coveredOnOrder"]["lines"])
        self.assertEqual(len(after["on_order"]), len(before["on_order"]))
        self.assertLess(after["coveredOnOrder"]["value"], before["coveredOnOrder"]["value"])

    def test_a_shipment_line_of_another_line_of_the_order_also_stops_the_order_from_being_stoppable(self):
        order, count = self.first_order()
        covered = {line["uid"] for line in stoppable(self.AS_OF)}
        other = [row for row in tables()[LINES] if row["OrderId"] == order and row["ID"] not in covered]
        if not other:
            other = [dict(tables()[LINES][0], ID="zz-other-line", OrderId=order, ProductId="NOT-COVERED")]
        data = dict(tables())
        data[LINES] = tables()[LINES] + [row for row in other if row["ID"] == "zz-other-line"]
        delivered = [row["ID"] for row in tables()[SHIPMENTS] if row["DeliveryDate"]][0]
        data[SHIPMENT_LINES] = tables()[SHIPMENT_LINES] + [
            {"ID": delivered + "-98", "ShipmentId": delivered, "OrderLineId": other[0]["ID"], "ProductId": other[0]["ProductId"], "Quantity": "1"}
        ]
        self.assertEqual(self.lines_of(data), self.lines_of(tables()) - count)

    def test_a_part_shipped_order_with_no_shipment_line_is_not_stoppable_and_still_on_order(self):
        order, count = self.first_order()
        before = stop_buying._worked(tables(), context(self.AS_OF))
        data = changed(ORDERS, lambda row: dict(row, Status="PartialShip") if row["ID"] == order else row)
        self.assertFalse([row for row in data[SHIPMENT_LINES] if row["OrderLineId"] in {line["uid"] for line in before["on_order"] if line["order"] == order}])
        after = stop_buying._worked(data, context(self.AS_OF))
        self.assertEqual(len(after["stoppable"]), len(before["stoppable"]) - count)
        self.assertNotIn(order, [line["order"] for line in after["stoppable"]])
        self.assertEqual(after["coveredOnOrder"]["lines"], before["coveredOnOrder"]["lines"])
        self.assertEqual(len(after["on_order"]), len(before["on_order"]))

    def test_a_part_at_a_second_price_adds_no_line_of_another_part_to_the_stoppable_lines(self):
        listed = [one for one in plugins.scan(["0", "1", "2a"]) if one["id"] == OWNER]
        for as_of in DATES:
            base = {line["uid"]: line["part"] for line in stoppable(as_of)}
            for part in ("PART005", "PART008"):
                with self.subTest(as_of=as_of, part=part):
                    data = unpriced.plus(LINES, unpriced.line(1, unpriced.price_of(part) + 1, named=part))
                    self.assertEqual(plugins.unpriced(data), [{"part": part, "reason": "two-prices"}])
                    found = stop_buying._worked(plugins._set_aside(data), context(as_of))["stoppable"]
                    self.assertEqual(sorted(line["uid"] for line in found), sorted(uid for uid, own in base.items() if own != part))
                    head = plugins.detect(listed, data, context(as_of), None)[0]["fields"]["detail"]
                    self.assertEqual(json.loads(head)["params"]["lines"]["count"], len(found))

    def test_a_malformed_ship_date_blocks_only_an_order_with_a_covered_line_on_order(self):
        order, count = self.first_order()
        on_order = {line["order"] for line in stop_buying._worked(tables(), context(self.AS_OF))["on_order"]}
        other = [row["ID"] for row in tables()[ORDERS] if row["ID"] not in on_order][0]
        quiet = changed(ORDERS, lambda row: dict(row, RequestShipDate="soon") if row["ID"] == other else row)
        self.assertEqual(self.lines_of(quiet), self.lines_of(tables()))
        loud = changed(ORDERS, lambda row: dict(row, RequestShipDate="soon") if row["ID"] == order else row)
        with self.assertRaises(ValueError) as caught:
            stoppable(self.AS_OF, loud)
        self.assertIn(order, str(caught.exception))

    def test_an_order_with_a_requested_ship_date_on_the_as_of_date_is_not_stoppable_and_one_day_later_it_is(self):
        order, count = self.first_order()

        def on(day):
            return changed(ORDERS, lambda row: dict(row, RequestShipDate=day) if row["ID"] == order else row)

        self.assertEqual(self.lines_of(on(self.AS_OF)), self.lines_of(tables()) - count)
        self.assertEqual(self.lines_of(on("2026-12-10")), self.lines_of(tables()) - count)
        later = (date.fromisoformat(self.AS_OF) + timedelta(days=1)).isoformat()
        self.assertEqual(self.lines_of(on(later)), self.lines_of(tables()))
        self.assertEqual(self.lines_of(on(later + " 00:00:00")), self.lines_of(tables()))

    def test_a_purchase_order_table_without_the_ship_date_column_fails_and_withdraws_nothing(self):
        data = changed(ORDERS, lambda row: {key: value for key, value in row.items() if key != "RequestShipDate"})
        with self.assertRaises(KeyError):
            stop_buying.detect(data, context(self.AS_OF), None)

    def test_an_order_with_no_requested_ship_date_is_not_stoppable(self):
        order, count = self.first_order()
        data = changed(ORDERS, lambda row: dict(row, RequestShipDate="") if row["ID"] == order else row)
        self.assertEqual(self.lines_of(data), self.lines_of(tables()) - count)

    def test_nothing_stoppable_gives_no_candidate_and_no_figures(self):
        data = changed(ORDERS, lambda row: dict(row, RequestShipDate=self.AS_OF))
        self.assertEqual(stop_buying.detect(data, context(self.AS_OF), None), [])
        self.assertEqual(stop_buying.figures(data, context(self.AS_OF)), {})
        listed = [one for one in plugins.scan(["0", "1", "2a"]) if one["id"] == OWNER]
        self.assertEqual(plugins.detect(listed, data, context(self.AS_OF), None), [])

    def test_a_line_requested_after_the_horizon_is_not_on_order_and_not_stoppable(self):
        order, count = self.first_order()
        before = stop_buying._worked(tables(), context(self.AS_OF))
        data = changed(ORDERS, lambda row: dict(row, RequestedDeliveryDate="2027-02-15") if row["ID"] == order else row)
        after = stop_buying._worked(data, context(self.AS_OF))
        self.assertEqual(len(after["stoppable"]), len(before["stoppable"]) - count)
        self.assertEqual(after["coveredOnOrder"]["lines"], before["coveredOnOrder"]["lines"] - count)

    def test_a_cancelled_line_is_not_on_order_and_not_stoppable(self):
        line = stoppable(self.AS_OF)[0]
        before = stop_buying._worked(tables(), context(self.AS_OF))
        data = changed(LINES, lambda row: dict(row, Status="Cancelled") if row["ID"] == line["uid"] else row)
        after = stop_buying._worked(data, context(self.AS_OF))
        self.assertEqual(len(after["stoppable"]), len(before["stoppable"]) - 1)
        self.assertEqual(after["coveredOnOrder"]["lines"], before["coveredOnOrder"]["lines"] - 1)

    def test_the_deadline_is_the_earliest_requested_ship_date_of_the_stoppable_lines(self):
        order, count = self.first_order()
        item = candidate(self.AS_OF)
        data = changed(ORDERS, lambda row: dict(row, RequestShipDate="2026-12-12") if row["ID"] == order else row)
        self.assertEqual(candidate(self.AS_OF, data)["deadline"], "2026-12-12")
        self.assertNotEqual(item["deadline"], "2026-12-12")

    def test_the_minimum_days_is_the_settings_and_a_missing_one_is_the_default(self):
        context_without = dict(context(self.AS_OF), settings={})
        self.assertEqual(stop_buying.figures(tables(), context_without), stop_buying.figures(tables(), context(self.AS_OF)))
        horizon = context(self.AS_OF)["horizon"]
        at_21 = stop_buying._worked(tables(), context(self.AS_OF, "21"))
        at_60 = stop_buying._worked(tables(), context(self.AS_OF, "60"))
        covered_60 = set(stop_buying.supply.supply(tables(), self.AS_OF, horizon, 60)["covered"])
        self.assertNotEqual(covered_60, set(stop_buying.supply.supply(tables(), self.AS_OF, horizon, 21)["covered"]))
        self.assertEqual(at_60["covered"], covered_60)
        self.assertTrue(at_60["stoppable"])
        self.assertLess(len(at_60["stoppable"]), len(at_21["stoppable"]))
        self.assertTrue({line["part"] for line in at_60["stoppable"]} <= covered_60)
        with self.assertRaises(ValueError) as caught:
            stop_buying.detect(tables(), context(self.AS_OF, "12.5"), None)
        self.assertIn("minimum-days", str(caught.exception))
        with self.assertRaises(plugins.PluginError):
            plugins.detect([{"group": "kinds", "id": OWNER, "step": "2a"}], tables(), context(self.AS_OF, "x"), None)

    def test_the_tables_are_not_changed(self):
        before = copy.deepcopy(tables()[ORDERS])
        candidate(self.AS_OF)
        self.assertEqual(tables()[ORDERS], before)


if __name__ == "__main__":
    unittest.main()
