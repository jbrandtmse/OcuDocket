"""Tier 1: the plan of the stop buying decision (ocudocket.kinds.stop_buying.plan) over the supplied dataset through the CSV reader, for
both as-of dates: cancel and defer give one set row for each stoppable line on PurchaseOrderLine in the order of the decision's rows,
keep gives no rows and an unknown option is refused. The plan is applied to the tables in memory and the engine works the value on
order for the covered parts again: cancel and defer both leave the figure of expected/ (stop-buying.after.value), and every other
line of the orders stays on order. The plan's line count and value are the figures of expected/."""
import unittest
from decimal import Decimal

from ocudocket import plugins
from ocudocket.engine import deliveries, stock, supply
from ocudocket.kinds import stop_buying
from ocudocket_io import tables as tables_module
from tests import test_stop_buying as support

OWNER = stop_buying.KIND
LINES = deliveries.ORDER_LINES
CANCEL = {"status": "Cancelled"}
DEFERRED = {"requestedShipDate": "2027-02-01T00:00:00Z", "requestedDeliveryDate": "2027-02-01T00:00:00Z"}


def applied(data, plan):
    """The tables with the plan's set rows applied, as the executor would apply them (the tables themselves are never changed)."""
    headers = tables_module.COLUMNS[LINES]
    changes = {row["uid"]: row["values"] for row in plan["operations"]}
    rows = []
    for row in data[LINES]:
        row = dict(row)
        for name, value in changes.get(row["ID"], {}).items():
            row[headers[name]] = value
        rows.append(row)
    return dict(data, **{LINES: rows})


class PlanTest(unittest.TestCase):
    AS_OF = support.DATES[0]

    def setUp(self):
        self.data = support.tables()
        self.context = support.context(self.AS_OF)
        self.own = support.figures_of(self.AS_OF, OWNER)
        self.item = [one for one in plugins.scan(["0", "1", "2a"]) if one["id"] == OWNER][0]
        self.head = plugins.detect([self.item], self.data, self.context, None)[0]

    def lines(self):
        """The stoppable lines in the order of the decision's rows: requested ship date, part, line uid."""
        found = support.stoppable(self.AS_OF)
        return sorted(found, key=lambda line: (line["ship"], line["part"], line["uid"]))

    def plan(self, option, data=None):
        return plugins.plan(self.item, data or self.data, self.context, self.head, option)

    def on_order(self, data):
        return deliveries.on_order(deliveries.purchase_orders(data), deliveries.purchase_order_lines(data), deliveries.supply_shipments(data))

    def test_cancel_sets_every_stoppable_line_to_cancelled_in_the_order_of_the_rows(self):
        lines = self.lines()
        wanted = [{"op": "set", "object": "PurchaseOrderLine", "uid": line["uid"], "values": CANCEL} for line in lines]
        direct = stop_buying.plan(self.data, self.context, self.head, "cancel")
        self.assertEqual(direct, {"operations": wanted, "logRecord": None})
        self.assertEqual(self.plan("cancel"), {"operations": wanted, "logRecord": None})
        self.assertEqual(len(wanted), self.own["stop-buying.stoppable.lines"])

    def test_defer_moves_the_line_dates_to_the_first_day_after_the_horizon_and_never_an_order(self):
        lines = self.lines()
        wanted = [{"op": "set", "object": "PurchaseOrderLine", "uid": line["uid"], "values": DEFERRED} for line in lines]
        self.assertEqual(self.context["horizon"], "2027-01-31")
        self.assertEqual(stop_buying.plan(self.data, self.context, self.head, "defer"), {"operations": wanted, "logRecord": None})
        self.assertEqual(self.plan("defer"), {"operations": wanted, "logRecord": None})
        self.assertEqual({row["object"] for row in self.plan("defer")["operations"]}, {"PurchaseOrderLine"})

    def test_the_rows_name_the_lines_of_the_decisions_rows_in_the_same_order(self):
        served = plugins.candidate(self.item, self.data, self.context, None, "all")
        rows = [row for row in served["rows"]["rows"] if row["kind"] == "row"]
        lines = self.lines()
        self.assertEqual(len(rows), len(lines))
        for row, line in zip(rows, lines):
            self.assertEqual(row["cells"][2], {"date": line["ship"]})
        self.assertEqual([row["uid"] for row in self.plan("cancel")["operations"]], [line["uid"] for line in lines])
        self.assertEqual(len({row["uid"] for row in self.plan("cancel")["operations"]}), len(lines))

    def test_the_plans_line_count_and_value_are_the_figures_of_the_expected_files(self):
        uids = [row["uid"] for row in self.plan("cancel")["operations"]]
        self.assertEqual(len(uids), self.own["stop-buying.stoppable.lines"])
        on_order = [line for line in self.on_order(self.data) if line["uid"] in set(uids)]
        self.assertEqual(len(on_order), len(uids))
        value = stock.value_of([(line["part"], line["units"]) for line in on_order], stock.unit_prices(self.data))
        self.assertEqual(Decimal(stop_buying._money(value)), Decimal(self.own["stop-buying.stoppable.value"]))

    def test_cancel_applied_in_memory_leaves_the_covered_value_on_order_of_the_expected_file(self):
        plan = self.plan("cancel")
        after = applied(self.data, plan)
        found = supply.supply(after, self.AS_OF, self.context["horizon"], 21)
        self.assertEqual(stop_buying._money(found["coveredOnOrder"]["value"]), self.own["stop-buying.after.value"])
        gone = {row["uid"] for row in plan["operations"]}
        self.assertEqual(sorted(line["uid"] for line in self.on_order(after)), sorted(line["uid"] for line in self.on_order(self.data) if line["uid"] not in gone))

    def test_defer_applied_in_memory_leaves_the_same_value_and_every_other_line_of_the_orders_on_order(self):
        plan = self.plan("defer")
        after = applied(self.data, plan)
        found = supply.supply(after, self.AS_OF, self.context["horizon"], 21)
        self.assertEqual(stop_buying._money(found["coveredOnOrder"]["value"]), self.own["stop-buying.after.value"])
        moved = {row["uid"] for row in plan["operations"]}
        before_lines = {line["uid"]: line for line in self.on_order(self.data)}
        after_lines = {line["uid"]: line for line in self.on_order(after)}
        self.assertEqual(sorted(after_lines), sorted(before_lines))
        for uid, line in after_lines.items():
            self.assertEqual(line["requested"], "2027-02-01" if uid in moved else before_lines[uid]["requested"], uid)
        orders = {line["order"] for line in support.stoppable(self.AS_OF)}
        for line in found_window(after, self.AS_OF, self.context["horizon"]):
            self.assertNotIn(line["uid"], moved)
        others = [uid for uid, line in before_lines.items() if line["order"] in orders and uid not in moved]
        self.assertTrue(others)
        for uid in others:
            self.assertIn(uid, after_lines)
            self.assertEqual(after_lines[uid]["requested"], before_lines[uid]["requested"])

    def test_keep_gives_no_rows_and_an_unknown_option_is_refused(self):
        self.assertEqual(stop_buying.plan(self.data, self.context, self.head, "keep"), {"operations": [], "logRecord": None})
        self.assertEqual(self.plan("keep"), {"operations": [], "logRecord": None})
        with self.assertRaisesRegex(ValueError, "relax-14"):
            stop_buying.plan(self.data, self.context, self.head, "relax-14")
        with self.assertRaises(plugins.PluginError) as caught:
            self.plan("relax-14")
        self.assertIn("relax-14", str(caught.exception))

    def test_the_tables_are_not_changed(self):
        before = {name: [dict(row) for row in rows] for name, rows in self.data.items() if name == LINES}
        self.plan("cancel")
        self.plan("defer")
        self.assertEqual(before[LINES], self.data[LINES])


def found_window(data, as_of, horizon):
    """The lines on order that count in the window, as the engine keeps them."""
    return supply._on_order_in_window(
        deliveries.on_order(deliveries.purchase_orders(data), deliveries.purchase_order_lines(data), deliveries.supply_shipments(data)), as_of, horizon
    )


class MondayPlanTest(PlanTest):
    AS_OF = support.DATES[1]


if __name__ == "__main__":
    unittest.main()
