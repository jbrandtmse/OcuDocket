"""Tier 1: step 1's sales functions on synthetic orders, and over the supplied dataset against the reference files. The late sales
orders and the revenue figures are not stated here: the dataset's figures are read from expected/ (AD-21)."""
import os
import unittest
from datetime import date, timedelta
from decimal import Decimal

from ocudocket.engine import deliveries, figures, figures_2a, sales
from ocudocket_io import csv_files, expected
from tests import dataset_cache
from tests.test_engine_stock import DAY, plain, table_rows

DATES = ("2026-12-11", "2026-12-14")
EXPECTED = os.path.join(dataset_cache.ROOT, "expected")


def order_row(uid, status, requested):
    return {"ID": uid, "Status": status, "RequestShipDate": requested}


def line_row(uid, order, product="P1", value="10.00", quantity="1"):
    return {"ID": uid, "OrderId": order, "ProductId": product, "Quantity": quantity, "Value": value}


def shipped_row(line, quantity):
    return {"ID": "ship-" + line, "OrderLineId": line, "Quantity": quantity}


def sales_tables(orders, lines, shipped=()):
    tables = dict(table_rows([], []))
    tables[sales.ORDERS] = list(orders)
    tables[sales.LINES] = list(lines)
    tables[sales.SHIPPED] = list(shipped)
    return tables


def late(tables, as_of=DAY):
    orders = sales.sales_orders(tables)
    unshipped = sales.unshipped_lines(orders, sales.sales_lines(tables), sales.shipped_line_uids(tables))
    return [order["uid"] for order in sales.late_sales_orders(orders, unshipped, as_of)]


def day_before(as_of, days):
    return (date.fromisoformat(as_of) - timedelta(days=days)).isoformat()


class SalesRowsTest(unittest.TestCase):
    def test_orders_are_open_or_part_shipped_and_their_dates_are_the_date_part(self):
        found = sales.sales_orders(
            sales_tables(
                [order_row("a", "Open", "2026-12-10"), order_row("b", "PartialShip", "2026-12-10 09:00:00"), order_row("c", "Closed", ""), order_row("d", "FullShip", "2026-12-10")],
                [],
            )
        )
        self.assertEqual(
            [(order["uid"], order["open"], order["requested"]) for order in found],
            [("a", True, "2026-12-10"), ("b", True, "2026-12-10"), ("c", False, None), ("d", False, "2026-12-10")],
        )
        plain(self, found)

    def test_an_order_carries_its_customer_or_none(self):
        found = sales.sales_orders(
            sales_tables([dict(order_row("a", "Open", "2026-12-10"), CustomerId="CUST007"), dict(order_row("b", "Open", "2026-12-10"), CustomerId=""), order_row("c", "Open", "2026-12-10")], [])
        )
        self.assertEqual([order["customer"] for order in found], ["CUST007", None, None])
        plain(self, found)

    def test_a_bad_date_value_or_quantity_raises_naming_the_row(self):
        with self.assertRaisesRegex(ValueError, "bad-date"):
            sales.sales_orders(sales_tables([order_row("bad-date", "Open", "soon")], []))
        with self.assertRaisesRegex(ValueError, "bad-value"):
            sales.sales_lines(sales_tables([], [line_row("bad-value", "a", value="lots")]))
        with self.assertRaisesRegex(ValueError, "bad-value"):
            sales.sales_lines(sales_tables([], [line_row("bad-value", "a", value="NaN")]))
        for quantity in ("many", "NaN", ""):
            with self.assertRaisesRegex(ValueError, "bad-quantity"):
                sales.sales_lines(sales_tables([], [line_row("bad-quantity", "a", quantity=quantity)]))
        with self.assertRaisesRegex(ValueError, "ship-bad-line"):
            sales.shipped_line_uids(sales_tables([], [], [shipped_row("bad-line", "many")]))

    def test_a_line_carries_its_quantity_as_a_decimal(self):
        found = sales.sales_lines(sales_tables([], [line_row("a", "o", quantity="2.5")]))
        self.assertEqual(found[0]["quantity"], Decimal("2.5"))

    def test_a_line_of_an_unknown_order_raises_naming_the_line(self):
        orders = sales.sales_orders(sales_tables([order_row("a", "Open", "2026-12-10")], []))
        with self.assertRaisesRegex(ValueError, "orphan"):
            sales.unshipped_lines(orders, [{"uid": "orphan", "order": "nowhere", "basket": "P1", "value": Decimal(1)}], set())


def store_shipment_row(uid, shipped, delivered=""):
    return {"ID": uid, "ShipDate": shipped, "DeliveryDate": delivered}


class SalesShipmentsTest(unittest.TestCase):
    def read(self, rows):
        return sales.sales_shipments({sales.SHIPMENTS: list(rows)})

    def test_a_shipment_reads_its_date_parts_and_a_missing_delivery_is_none(self):
        found = self.read(
            [store_shipment_row("a", "2026-12-07 09:00:00", "2026-12-09 17:00:00"), store_shipment_row("b", "2026-12-08 09:00:00")]
        )
        self.assertEqual(found, [{"uid": "a", "shipped": "2026-12-07", "delivered": "2026-12-09"}, {"uid": "b", "shipped": "2026-12-08", "delivered": None}])
        plain(self, found)

    def test_a_shipment_with_no_ship_date_or_a_bad_date_raises_naming_it(self):
        for row in (store_shipment_row("no-ship", ""), store_shipment_row("bad-ship", "soon"), store_shipment_row("bad-arrival", "2026-12-07", "later")):
            with self.assertRaisesRegex(ValueError, row["ID"]):
                self.read([row])

    def test_the_longest_store_delivery_is_the_most_days_from_ship_to_delivery_of_the_delivered_shipments(self):
        found = self.read(
            [
                store_shipment_row("a", "2026-12-07 09:00:00", "2026-12-09 09:00:00"),
                store_shipment_row("b", "2026-12-01 09:00:00", "2026-12-05 09:00:00"),
                store_shipment_row("c", "2026-11-01 09:00:00"),
            ]
        )
        self.assertEqual(deliveries.longest_delivery_days(found), 4)
        self.assertIsNone(deliveries.longest_delivery_days(found[2:]))


class LateSalesOrdersTest(unittest.TestCase):
    def test_an_open_order_with_an_unshipped_line_and_a_past_date_is_late(self):
        tables = sales_tables([order_row("o", "Open", day_before(DAY, 1))], [line_row("l", "o")])
        self.assertEqual(late(tables), ["o"])

    def test_an_order_due_on_the_as_of_date_is_not_late_and_the_day_before_is(self):
        tables = sales_tables([order_row("due", "Open", DAY), order_row("past", "Open", day_before(DAY, 1)), order_row("next", "Open", day_before(DAY, -1))], [line_row("l1", "due"), line_row("l2", "past"), line_row("l3", "next")])
        self.assertEqual(late(tables), ["past"])

    def test_a_shipment_line_of_quantity_zero_ships_nothing(self):
        tables = sales_tables([order_row("o", "PartialShip", day_before(DAY, 3))], [line_row("l", "o")], [shipped_row("l", "0")])
        self.assertEqual(late(tables), ["o"])
        self.assertEqual(sales.shipped_line_uids(tables), set())

    def test_a_shipment_line_above_zero_ships_the_line_and_an_order_with_one_unshipped_line_is_still_late(self):
        orders = [order_row("o", "PartialShip", day_before(DAY, 3))]
        self.assertEqual(late(sales_tables(orders, [line_row("l", "o")], [shipped_row("l", "1")])), [])
        self.assertEqual(late(sales_tables(orders, [line_row("l1", "o"), line_row("l2", "o")], [shipped_row("l1", "5")])), ["o"])
        self.assertEqual(late(sales_tables(orders, [line_row("l1", "o"), line_row("l2", "o")], [shipped_row("l1", "5"), shipped_row("l2", "0.5")])), [])

    def test_a_negative_quantity_ships_nothing_and_a_zero_beside_a_positive_quantity_does_not_unship_the_line(self):
        orders = [order_row("o", "Open", day_before(DAY, 3))]
        self.assertEqual(late(sales_tables(orders, [line_row("l", "o")], [shipped_row("l", "-1")])), ["o"])
        for rows in ([shipped_row("l", "0"), {"ID": "second", "OrderLineId": "l", "Quantity": "2"}], [{"ID": "second", "OrderLineId": "l", "Quantity": "2"}, shipped_row("l", "0")]):
            with self.subTest(first=rows[0]["Quantity"]):
                self.assertEqual(late(sales_tables(orders, [line_row("l", "o")], rows)), [])

    def test_an_order_that_is_neither_open_nor_part_shipped_is_never_late(self):
        orders = [order_row(status, status, day_before(DAY, 5)) for status in ("Closed", "FullShip", "Cancelled", "")]
        self.assertEqual(late(sales_tables(orders, [line_row("l-" + order["ID"], order["ID"]) for order in orders])), [])

    def test_an_order_with_no_lines_or_no_requested_date_is_not_late(self):
        tables = sales_tables([order_row("bare", "Open", day_before(DAY, 2)), order_row("undated", "Open", "")], [line_row("l", "undated")])
        self.assertEqual(late(tables), [])

    def test_an_order_counts_once_however_many_lines_it_has(self):
        tables = sales_tables([order_row("o", "Open", day_before(DAY, 2))], [line_row("a", "o"), line_row("b", "o"), line_row("c", "o")])
        self.assertEqual(late(tables), ["o"])
        self.assertEqual(len(sales.unshipped_lines(sales.sales_orders(tables), sales.sales_lines(tables), set())), 3)


class RevenueByBasketTest(unittest.TestCase):
    def test_a_basket_is_the_sum_of_every_line_of_its_product_shipped_or_not(self):
        tables = sales_tables(
            [order_row("o", "Closed", DAY)],
            [line_row("a", "o", "P1", "10.10"), line_row("b", "o", "P2", "0.05"), line_row("c", "o", "P1", "0.20")],
            [shipped_row("a", "3")],
        )
        found = sales.ordered_revenue_by_basket(sales.sales_lines(tables))
        self.assertEqual(found, {"P1": Decimal("10.30"), "P2": Decimal("0.05")})
        plain(self, {basket: str(value) for basket, value in found.items()})

    def test_the_figures_hold_the_total_and_each_basket_by_its_lowercase_uid(self):
        tables = sales_tables([order_row("o", "Open", DAY)], [line_row("a", "o", "PROD001", "1.005"), line_row("b", "o", "PROD002", "2")])
        found = figures.figures(tables, {"asOf": DAY})
        self.assertEqual(found["sales.revenue.ordered.prod001"], "1.01")
        self.assertEqual(found["sales.revenue.ordered.prod002"], "2.00")
        self.assertEqual(found["sales.revenue.ordered"], "3.01")
        self.assertEqual(found["sales.late-orders"], 0)

    def test_a_basket_that_does_not_make_a_figure_name_raises(self):
        tables = sales_tables([order_row("o", "Open", DAY)], [line_row("a", "o", "PROD 1", "1")])
        with self.assertRaisesRegex(ValueError, "PROD 1"):
            figures.figures(tables, {"asOf": DAY})


class SuppliedDatasetTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tables = csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())

    def given(self, as_of):
        return expected.read(EXPECTED, "supplied", as_of, [figures.OWNER])[0]["figures"]

    def worked(self, as_of):
        return figures.worked(self.tables, {"asOf": as_of}, self.given(as_of))

    def late_on(self, as_of, before=True):
        orders = sales.sales_orders(self.tables)
        unshipped = sales.unshipped_lines(orders, sales.sales_lines(self.tables), sales.shipped_line_uids(self.tables))
        found = sales.late_sales_orders(orders, unshipped, as_of if before else day_before(as_of, -1))
        return len(found)

    def test_the_longest_store_delivery_of_the_dataset_is_the_one_the_file_states(self):
        for as_of in DATES:
            stated = expected.read(EXPECTED, "supplied", as_of, [figures_2a.OWNER])[0]["figures"]
            if "supply.store-delivery.longest-days" in stated:
                self.assertEqual(deliveries.longest_delivery_days(sales.sales_shipments(self.tables)), stated["supply.store-delivery.longest-days"])
                break
        else:
            self.fail("no step 2a file states the longest store delivery")

    def test_the_late_sales_orders_equal_the_file_of_each_date(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                self.assertEqual(self.worked(as_of)["sales.late-orders"], self.given(as_of)["sales.late-orders"])
                self.assertEqual(self.late_on(as_of), self.given(as_of)["sales.late-orders"])

    def test_the_other_reading_of_a_date_on_or_before_the_as_of_date_is_the_figure_of_each_file(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                other = self.given(as_of)["sales.late-orders.on-or-before"]
                self.assertEqual(self.late_on(as_of, before=False), other)
                self.assertEqual(self.worked(as_of)["sales.late-orders.on-or-before"], other)
                self.assertNotEqual(other, self.given(as_of)["sales.late-orders"])

    def test_the_shipment_lines_of_quantity_zero_are_left_out_of_every_count(self):
        zero = [row for row in self.tables[sales.SHIPPED] if Decimal(row["Quantity"]) == 0]
        self.assertGreater(len(zero), 0)
        shipped = sales.shipped_line_uids(self.tables)
        self.assertEqual(shipped, {row["OrderLineId"] for row in self.tables[sales.SHIPPED] if Decimal(row["Quantity"]) > 0})
        counted_if_shipped = {row["OrderLineId"] for row in self.tables[sales.SHIPPED]}
        self.assertGreater(len(counted_if_shipped - shipped), 0)

    def test_the_dataset_holds_380_shipment_lines_of_quantity_0_and_counting_them_as_shipped_would_change_the_late_count(self):
        zero = [row for row in self.tables[sales.SHIPPED] if Decimal(row["Quantity"]) == 0]
        self.assertEqual(len(zero), 380)
        shipped = sales.shipped_line_uids(self.tables)
        every_shipment_line = {row["OrderLineId"] for row in self.tables[sales.SHIPPED]}
        only_zero = {row["OrderLineId"] for row in zero} - shipped
        self.assertGreater(len(only_zero), 0, "some line is shipped by nothing but a shipment line of quantity 0")
        orders = sales.sales_orders(self.tables)
        lines = sales.sales_lines(self.tables)
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                right = sales.late_sales_orders(orders, sales.unshipped_lines(orders, lines, shipped), as_of)
                wrong = sales.late_sales_orders(orders, sales.unshipped_lines(orders, lines, every_shipment_line), as_of)
                self.assertLess(len(wrong), len(right))
                self.assertEqual(len(right), self.given(as_of)["sales.late-orders"])

    def test_the_ordered_revenue_equals_the_file_and_is_the_same_on_both_dates(self):
        totals = {self.worked(as_of)["sales.revenue.ordered"] for as_of in DATES}
        self.assertEqual(len(totals), 1)
        for as_of in DATES:
            self.assertEqual(self.given(as_of)["sales.revenue.ordered"], totals.copy().pop())

    def test_the_baskets_add_up_to_the_total_to_the_cent_in_the_file_and_in_the_engine(self):
        for as_of in DATES:
            for found in (self.given(as_of), self.worked(as_of)):
                baskets = {name: value for name, value in found.items() if name.startswith("sales.revenue.ordered.")}
                self.assertEqual(len(baskets), len({line["basket"] for line in sales.sales_lines(self.tables)}))
                self.assertEqual(sum((Decimal(value) for value in baskets.values()), Decimal(0)), Decimal(found["sales.revenue.ordered"]), as_of)

    def test_the_revenue_total_is_the_sum_of_every_line(self):
        lines = sales.sales_lines(self.tables)
        self.assertEqual(sum((line["value"] for line in lines), Decimal(0)), Decimal(self.given(DATES[0])["sales.revenue.ordered"]))


if __name__ == "__main__":
    unittest.main()
