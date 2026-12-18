"""Tier 1: the plan of the short today decision (ocudocket.kinds.short_today.plan) over the supplied dataset through the CSV reader, for both
as-of dates and both options, and over small changes of those tables. The pack list holds every due line once in packing order, its
groups equal the option's figures of expected/ (short-today), and the operations are the chase of the listed shipments the engine's overdue
rule marks (none is chased yet in these tables) and nothing else. Every stated figure is read from expected/; no expected figure is
copied into this file."""
import unittest
from decimal import ROUND_HALF_UP, Decimal
from fractions import Fraction
from unittest import mock

from ocudocket import plugins
from ocudocket.engine import deliveries
from ocudocket.kinds import short_today, stop_buying
from tests.test_short_today import (
    DATES,
    ENGINE,
    OWNER,
    candidate,
    changed,
    context,
    figures_of,
    named,
    tables,
    the_part,
)

OPTIONS = (short_today.BY_REVENUE, short_today.OLDEST_FIRST)
CUSTOMER = "SC_Data.Customer"
PRODUCT = "SC_Data.Product"
SHIPMENT = "SC_Data.SupplyShipment"


def planned(as_of, option_id, data=None):
    data = data or tables()
    return short_today.plan(data, context(as_of), candidate_of(as_of, data), option_id)


def candidate_of(as_of, data=None):
    """The candidate as the plug-in layer hands it to plan: {kind, group, subject, uid, fields}, from detect."""
    listed = [one for one in plugins.scan(["0", "1", "2a", "3"]) if one["id"] == OWNER]
    return plugins.detect(listed, data or tables(), context(as_of), None)[0]


def the_pack(as_of, option_id, data=None):
    return planned(as_of, option_id, data)["logRecord"]["packList"]


def needing_lines(pack):
    return [line for line in pack["lines"] if line["units"] > 0]


class PlanTest(unittest.TestCase):
    AS_OF = DATES[0]

    def test_each_option_returns_the_pack_list_as_the_log_record_and_nothing_else(self):
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                found = planned(self.AS_OF, option_id)
                self.assertEqual(sorted(found), ["logRecord", "operations"])
                self.assertEqual(list(found["logRecord"]), ["packList"])
                self.assertEqual(sorted(found["logRecord"]["packList"]), ["columns", "groups", "lines"])

    def test_the_groups_equal_the_options_expected_figures(self):
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                groups = the_pack(self.AS_OF, option_id)["groups"]
                self.assertEqual(
                    groups,
                    {
                        "ship": {"count": named(self.AS_OF, option_id + ".ship"), "revenue": named(self.AS_OF, option_id + ".ship-value")},
                        "wait": {"count": named(self.AS_OF, option_id + ".wait"), "revenue": named(self.AS_OF, option_id + ".wait-value")},
                    },
                )

    def test_every_due_line_appears_once_and_the_lines_name_the_groups_the_counts_say(self):
        engine = figures_of(self.AS_OF, ENGINE)
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                pack = the_pack(self.AS_OF, option_id)
                self.assertEqual(len(pack["lines"]), engine["short-today.lines"])
                for group in ("ship", "wait"):
                    held = [line for line in pack["lines"] if line["group"] == group]
                    self.assertEqual(len(held), pack["groups"][group]["count"])
                    self.assertEqual(sum((Decimal(line["revenue"]) for line in held), Decimal(0)), Decimal(pack["groups"][group]["revenue"]))
                self.assertEqual(sorted(line["group"] for line in pack["lines"]), sorted(["ship"] * named(self.AS_OF, option_id + ".ship") + ["wait"] * named(self.AS_OF, option_id + ".wait")))

    def test_the_lines_that_need_the_part_come_first_in_the_walk_order_then_the_rest_oldest_first(self):
        part = the_part(self.AS_OF).lower()
        shippable = figures_of(self.AS_OF, ENGINE)["short-today.%s.shippable" % part]
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                lines = the_pack(self.AS_OF, option_id)["lines"]
                first = len(needing_lines({"lines": lines}))
                self.assertGreater(first, 0)
                self.assertTrue(all(line["units"] > 0 for line in lines[:first]))
                self.assertTrue(all(line["units"] == 0 for line in lines[first:]))
                self.assertGreater(len(lines) - first, 0)
                rest = [line["requestedShipDate"] for line in lines[first:]]
                self.assertEqual(rest, sorted(rest))
                walk = lines[:first]
                if option_id == short_today.BY_REVENUE:
                    prices = [Fraction(line["revenue"]) / line["units"] for line in walk]
                    self.assertEqual(prices, sorted(prices, reverse=True))
                else:
                    dates = [line["requestedShipDate"] for line in walk]
                    self.assertEqual(dates, sorted(dates))
                left = shippable
                for line in walk:
                    fits = line["units"] <= left
                    self.assertEqual(line["group"], "ship" if fits else "wait", line)
                    if fits:
                        left -= line["units"]
                self.assertTrue(all(line["group"] == "ship" for line in lines[first:]))

    def test_the_walk_differs_between_the_options(self):
        revenue = the_pack(self.AS_OF, short_today.BY_REVENUE)["lines"]
        oldest = the_pack(self.AS_OF, short_today.OLDEST_FIRST)["lines"]
        self.assertNotEqual(revenue, oldest)

    def test_stores_and_baskets_are_the_names_of_the_tables(self):
        customers = set(stop_buying._names(tables(), CUSTOMER).values())
        products = set(stop_buying._names(tables(), PRODUCT).values())
        self.assertTrue(customers and products)
        for line in the_pack(self.AS_OF, short_today.BY_REVENUE)["lines"]:
            self.assertIn(line["store"], customers)
            self.assertIn(line["basket"], products)

    def test_a_line_that_needs_none_of_the_part_has_no_units_and_a_zero_price_for_each_unit(self):
        pack = the_pack(self.AS_OF, short_today.BY_REVENUE)
        rest = [line for line in pack["lines"] if line["units"] == 0]
        self.assertTrue(rest)
        for line in rest:
            self.assertEqual(line["revenuePerUnit"], "0.00")
            self.assertEqual(line["group"], "ship")

    def test_a_line_that_needs_the_part_has_its_revenue_over_its_units_rounded_half_up(self):
        for option_id in OPTIONS:
            for line in needing_lines(the_pack(self.AS_OF, option_id)):
                wanted = (Decimal(line["revenue"]) / line["units"]).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)
                self.assertEqual(Decimal(line["revenuePerUnit"]), wanted, line)
                self.assertRegex(line["revenuePerUnit"], r"^\d+\.\d{2}$")

    def test_each_line_is_the_eight_fields_with_whole_numbers_and_money_strings(self):
        for line in the_pack(self.AS_OF, short_today.BY_REVENUE)["lines"]:
            self.assertEqual(sorted(line), sorted(["group", "store", "basket", "quantity", "requestedShipDate", "units", "revenue", "revenuePerUnit"]))
            self.assertIs(type(line["quantity"]), int)
            self.assertIs(type(line["units"]), int)
            self.assertRegex(line["revenue"], r"^\d+\.\d{2}$")
            self.assertRegex(line["requestedShipDate"], r"^\d{4}-\d{2}-\d{2}$")
            self.assertTrue(line["store"] and line["basket"])

    def test_the_columns_name_the_parts_own_headings_with_the_kinds_fallbacks(self):
        part = the_part(self.AS_OF).lower()
        self.assertEqual(
            the_pack(self.AS_OF, short_today.BY_REVENUE)["columns"],
            {
                "units": {"key": "short-today.%s.needed" % part, "fallback": "short-today.col.needed"},
                "revenuePerUnit": {"key": "short-today.%s.per-unit" % part, "fallback": "short-today.col.per-unit"},
            },
        )

    def test_a_part_that_is_no_key_segment_gets_the_fallback_headings_alone(self):
        worked = [dict(one, part="PART_9") for one in short_today._worked(tables(), context(self.AS_OF))]
        with mock.patch.object(short_today, "_worked", return_value=worked):
            found = short_today.plan(tables(), context(self.AS_OF), {"subject": "PART_9"}, short_today.BY_REVENUE)
        self.assertEqual(found["logRecord"]["packList"]["columns"], {"units": "short-today.col.needed", "revenuePerUnit": "short-today.col.per-unit"})

    def test_the_operations_are_exactly_the_chase_of_the_listed_shipments_the_overdue_rule_marks(self):
        part = the_part(self.AS_OF)
        shipments = deliveries.supply_shipments(tables())
        longest = deliveries.longest_delivery_days(shipments)
        wanted = sorted(
            (
                shipment
                for shipment in deliveries.on_the_way(shipments)
                if any(line["part"] == part and line["units"] > 0 for line in shipment["lines"])
                and deliveries.is_overdue(shipment, self.AS_OF, longest)
            ),
            key=lambda one: (one["shipped"], one["uid"]),
        )
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                operations = planned(self.AS_OF, option_id)["operations"]
                self.assertEqual(len(operations), named(self.AS_OF, "chased.shipments"))
                self.assertEqual(
                    operations,
                    [{"op": "set", "object": "SupplyShipment", "uid": one["uid"], "values": {"ocuChasedTime": "@now"}} for one in wanted],
                )
                units = sum((line["units"] for one in wanted for line in one["lines"] if line["part"] == part), Decimal(0))
                self.assertEqual(int(units), named(self.AS_OF, "chased.units"))
                self.assertEqual({operation["object"] for operation in operations}, {"SupplyShipment"})

    def test_plugins_plan_accepts_the_plan_of_both_options(self):
        listed = [one for one in plugins.scan(["0", "1", "2a", "3"]) if one["id"] == OWNER]
        found = candidate_of(self.AS_OF)
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                checked = plugins.plan(listed[0], tables(), context(self.AS_OF), found, option_id)
                self.assertEqual(checked, planned(self.AS_OF, option_id))

    def test_an_unknown_option_or_a_part_no_longer_short_raises_naming_it(self):
        found = candidate_of(self.AS_OF)
        with self.assertRaisesRegex(ValueError, "keep"):
            short_today.plan(tables(), context(self.AS_OF), found, "keep")
        with self.assertRaisesRegex(ValueError, "PART999"):
            short_today.plan(tables(), context(self.AS_OF), dict(found, subject="PART999"), short_today.BY_REVENUE)
        listed = [one for one in plugins.scan(["0", "1", "2a", "3"]) if one["id"] == OWNER]
        with self.assertRaises(plugins.PluginError):
            plugins.plan(listed[0], tables(), context(self.AS_OF), found, "keep")

    def test_a_pack_list_is_a_plan_and_names_no_object_but_the_shipments(self):
        for option_id in OPTIONS:
            for operation in planned(self.AS_OF, option_id)["operations"]:
                self.assertEqual(operation["object"], "SupplyShipment")
                self.assertEqual(operation["op"], "set")
                self.assertEqual(list(operation["values"]), ["ocuChasedTime"])


class MondayPlanTest(PlanTest):
    AS_OF = DATES[1]

    def test_the_chase_is_the_overdue_rule(self):
        self.assertEqual(named(self.AS_OF, "chased.shipments"), named(self.AS_OF, "overdue.shipments"))
        self.assertEqual(named(self.AS_OF, "chased.units"), named(self.AS_OF, "overdue.units"))
        operations = planned(self.AS_OF, short_today.BY_REVENUE)["operations"]
        self.assertEqual(len(operations), named(self.AS_OF, "chased.shipments"))
        one = short_today._worked(tables(), context(self.AS_OF))[0]
        rows = short_today._rows(one, tables())["rows"][1:]
        flagged = [shipment["uid"] for shipment, row in zip(one["shipments"], rows, strict=True) if row["cells"][3] == {"key": short_today.OVERDUE}]
        self.assertEqual([operation["uid"] for operation in operations], flagged)


class EdgePlanTest(unittest.TestCase):
    AS_OF = DATES[0]

    def test_nothing_overdue_gives_no_operation_and_the_pack_list_still(self):
        data = changed(SHIPMENT, lambda row: row if (row["DeliveryDate"] or "").strip() else dict(row, ShipDate=self.AS_OF))
        found = planned(self.AS_OF, short_today.BY_REVENUE, data)
        self.assertEqual(found["operations"], [])
        self.assertEqual(found["logRecord"]["packList"], the_pack(self.AS_OF, short_today.BY_REVENUE))

    def test_the_requested_delivery_date_is_not_read_by_the_chase(self):
        data = changed(SHIPMENT, lambda row: dict(row, RequestedDeliveryDate=""))
        for option_id in OPTIONS:
            with self.subTest(option=option_id):
                self.assertEqual(planned(self.AS_OF, option_id, data)["operations"], planned(self.AS_OF, option_id)["operations"])
                self.assertEqual(len(planned(self.AS_OF, option_id, data)["operations"]), named(self.AS_OF, "chased.shipments"))

    def test_the_store_falls_back_to_the_customer_id_and_then_to_the_order_uid(self):
        data = dict(tables())
        data[CUSTOMER] = []
        ids = {row["CustomerId"] for row in tables()["SC_Data.SalesOrder"]}
        stores = {line["store"] for line in the_pack(self.AS_OF, short_today.BY_REVENUE, data)["lines"]}
        self.assertTrue(stores <= ids, stores - ids)
        blank = changed("SC_Data.SalesOrder", lambda row: dict(row, CustomerId=""))
        orders = {row["ID"] for row in tables()["SC_Data.SalesOrder"]}
        stores = {line["store"] for line in the_pack(self.AS_OF, short_today.BY_REVENUE, blank)["lines"]}
        self.assertTrue(stores <= orders, stores - orders)

    def test_the_basket_falls_back_to_the_product_id(self):
        data = dict(tables())
        data[PRODUCT] = []
        ids = {row["ProductId"] for row in tables()["SC_Data.SalesOrderLine"]}
        baskets = {line["basket"] for line in the_pack(self.AS_OF, short_today.BY_REVENUE, data)["lines"]}
        self.assertTrue(baskets <= ids, baskets - ids)


class MondayEdgePlanTest(EdgePlanTest):
    AS_OF = DATES[1]


if __name__ == "__main__":
    unittest.main()
