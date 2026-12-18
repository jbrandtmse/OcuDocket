"""Tier 1: step 1's delivery functions on synthetic shipments only. The reference figures are checked in test_reference_figures."""
import ast
import os
import sys
import unittest
from decimal import Decimal

from ocudocket.engine import deliveries, figures, stock, supply
from tests import dataset_cache
from tests.test_engine_stock import DAY, plain, table_rows


def shipment_row(uid, supplier, shipped, delivered, requested, committed="", eta=""):
    return {
        "ID": uid, "SupplierId": supplier, "Status": "x", "ShipDate": shipped, "ETA": eta, "DeliveryDate": delivered,
        "RequestedDeliveryDate": requested, "CommittedDeliveryDate": committed,
    }


def line_row(shipment, part, quantity, order_line="ol"):
    return {"ID": "%s-%s" % (shipment, part), "ShipmentId": shipment, "OrderLineId": order_line, "ProductId": part, "Quantity": quantity}


def delivery_tables(shipments, lines=(), suppliers=("S1",), stock_tables=None):
    tables = dict(stock_tables if stock_tables is not None else table_rows([], []))
    tables[deliveries.SHIPMENTS] = list(shipments)
    tables[deliveries.LINES] = list(lines)
    tables[deliveries.SUPPLIERS] = [{"ID": uid, "Name": "n"} for uid in suppliers]
    return tables


# Four delivered shipments of S1 (early; on the requested date; a day late; on the requested date but after its committed date and
# its ETA) and one on the way.
SHIPMENTS = [
    shipment_row("early", "S1", "2026-12-01 09:00:00", "2026-12-03 09:00:00", "2026-12-05 09:00:00", "2026-12-04 09:00:00", "2026-12-04 09:00:00"),
    shipment_row("exact", "S1", "2026-12-01 09:00:00", "2026-12-05 09:00:00", "2026-12-05 09:00:00"),
    shipment_row("late", "S1", "2026-12-01 09:00:00", "2026-12-06 09:00:00", "2026-12-05 09:00:00", "2026-12-07 09:00:00", "2026-12-07 09:00:00"),
    shipment_row("after-commitment", "S1", "2026-12-01 09:00:00", "2026-12-05 09:00:00", "2026-12-05 09:00:00", "2026-12-02 09:00:00", "2026-12-02 09:00:00"),
    shipment_row("away", "S1", "2026-12-04 09:00:00", "", "2026-12-06 09:00:00"),
]


def read(rows, lines=()):
    return deliveries.supply_shipments(delivery_tables(rows, lines))


class SupplyShipmentsTest(unittest.TestCase):
    def test_dates_are_their_date_part_and_a_missing_delivery_is_none(self):
        found = read(SHIPMENTS[:1] + SHIPMENTS[4:])
        self.assertEqual(
            [(s["uid"], s["supplier"], s["shipped"], s["delivered"], s["requested"]) for s in found],
            [("early", "S1", "2026-12-01", "2026-12-03", "2026-12-05"), ("away", "S1", "2026-12-04", None, "2026-12-06")],
        )

    def test_the_lines_of_each_shipment_are_decimal_units_in_table_order(self):
        found = read(SHIPMENTS[:2], [line_row("exact", "P1", "5.0"), line_row("early", "P2", "7"), line_row("exact", "P3", "2")])
        self.assertEqual([s["lines"] for s in found], [[{"part": "P2", "units": Decimal(7), "orderLine": "ol"}], [{"part": "P1", "units": Decimal(5), "orderLine": "ol"}, {"part": "P3", "units": Decimal(2), "orderLine": "ol"}]])
        plain(self, found)

    def test_a_shipment_with_no_ship_date_or_a_bad_quantity_raises_naming_it(self):
        with self.assertRaisesRegex(ValueError, "no-ship"):
            read([shipment_row("no-ship", "S1", "", "", "2026-12-05")])
        with self.assertRaisesRegex(ValueError, "bad-date"):
            read([shipment_row("bad-date", "S1", "soon", "", "2026-12-05")])
        with self.assertRaisesRegex(ValueError, "bad-line"):
            read(SHIPMENTS[:1], [line_row("bad-line", "P1", "many")])
        with self.assertRaisesRegex(ValueError, "bad-line"):
            read(SHIPMENTS[:1], [line_row("bad-line", "P1", "NaN")])

    def test_the_suppliers_are_their_uids_in_table_order(self):
        self.assertEqual(deliveries.suppliers(delivery_tables([], suppliers=("S2", "S1"))), ["S2", "S1"])


def order_row(uid, status, requested):
    return {"ID": uid, "Status": status, "RequestedDeliveryDate": requested}


def order_line_row(uid, order, part, quantity, status="Active", **dates):
    return {"ID": uid, "OrderId": order, "ProductId": part, "Quantity": quantity, "Value": "1", "Status": status, **dates}


def on_order_of(orders, lines, shipments=()):
    tables = {deliveries.ORDERS: list(orders), deliveries.ORDER_LINES: list(lines)}
    return deliveries.on_order(deliveries.purchase_orders(tables), deliveries.purchase_order_lines(tables), list(shipments))


class PurchaseOrdersTest(unittest.TestCase):
    def test_an_order_is_open_when_open_or_part_shipped_and_its_requested_date_is_the_date_part(self):
        tables = {
            deliveries.ORDERS: [
                order_row("a", "Open", "2026-12-10"), order_row("b", "PartialShip", "2026-12-11 09:00:00"),
                order_row("c", "Closed", ""), order_row("d", "Cancelled", "2026-12-12"),
            ]
        }
        found = deliveries.purchase_orders(tables)
        self.assertEqual(
            [(order["uid"], order["open"], order["requested"]) for order in found],
            [("a", True, "2026-12-10"), ("b", True, "2026-12-11"), ("c", False, None), ("d", False, "2026-12-12")],
        )
        plain(self, found)

    def test_a_requested_date_that_is_not_a_date_raises_naming_the_order(self):
        with self.assertRaisesRegex(ValueError, "bad-date"):
            deliveries.purchase_orders({deliveries.ORDERS: [order_row("bad-date", "Open", "soon")]})

    def test_the_lines_are_read_with_their_order_part_and_decimal_units_and_a_bad_quantity_raises_naming_the_line(self):
        found = deliveries.purchase_order_lines(
            {deliveries.ORDER_LINES: [order_line_row("l1", "o", "P1", "12.5"), order_line_row("l2", "o", "P1", "1", "Cancelled")]}
        )
        self.assertEqual(
            found,
            [
                {"uid": "l1", "order": "o", "part": "P1", "units": Decimal("12.5"), "cancelled": False, "requested": None},
                {"uid": "l2", "order": "o", "part": "P1", "units": Decimal(1), "cancelled": True, "requested": None},
            ],
        )
        dated = deliveries.purchase_order_lines({deliveries.ORDER_LINES: [order_line_row("d", "o", "P1", "1", RequestedDeliveryDate="2027-02-01 00:00:00")]})
        self.assertEqual(dated[0]["requested"], "2027-02-01")
        for bad in ("many", "NaN", ""):
            with self.assertRaisesRegex(ValueError, "bad-line"):
                deliveries.purchase_order_lines({deliveries.ORDER_LINES: [order_line_row("bad-line", "o", "P1", bad)]})


class OnOrderTest(unittest.TestCase):
    ORDERS = [order_row("open", "Open", "2026-12-20"), order_row("part", "PartialShip", "2026-12-21"), order_row("closed", "Closed", "2026-12-22")]

    def shipped(self, line, quantity):
        return {"uid": "s", "lines": [{"part": "P1", "units": Decimal(quantity), "orderLine": line}]}

    def test_a_line_is_on_order_for_its_quantity_less_what_the_shipment_lines_that_ship_it_carry(self):
        found = on_order_of(self.ORDERS, [order_line_row("l", "open", "P1", "100")], [self.shipped("l", "30")])
        self.assertEqual(found, [{"uid": "l", "order": "open", "part": "P1", "units": Decimal(70), "requested": "2026-12-20"}])
        plain(self, found)

    def test_a_fully_shipped_line_and_a_line_of_a_closed_order_are_not_on_order(self):
        lines = [order_line_row("full", "open", "P1", "100"), order_line_row("shut", "closed", "P1", "50")]
        self.assertEqual(on_order_of(self.ORDERS, lines, [self.shipped("full", "100")]), [])
        self.assertEqual(on_order_of(self.ORDERS, lines[1:]), [])

    def test_a_cancelled_line_of_an_open_order_is_not_on_order_and_its_active_sibling_is(self):
        lines = [order_line_row("gone", "open", "P1", "100", "Cancelled"), order_line_row("kept", "open", "P1", "40")]
        self.assertEqual([line["uid"] for line in on_order_of(self.ORDERS, lines)], ["kept"])

    def test_a_line_over_shipped_is_not_on_order(self):
        self.assertEqual(on_order_of(self.ORDERS, [order_line_row("l", "open", "P1", "10")], [self.shipped("l", "12")]), [])

    def test_a_part_shipped_order_with_nothing_shipped_is_on_order_for_the_whole_line(self):
        found = on_order_of(self.ORDERS, [order_line_row("l", "part", "P1", "40")])
        self.assertEqual([(line["uid"], line["units"]) for line in found], [("l", Decimal(40))])

    def test_the_shipment_lines_of_several_shipments_add_and_a_delivered_shipment_still_ships_its_line(self):
        shipments = [self.shipped("l", "30"), dict(self.shipped("l", "20"), delivered="2026-12-05")]
        found = on_order_of(self.ORDERS, [order_line_row("l", "open", "P1", "100")], shipments)
        self.assertEqual(found[0]["units"], 50)

    def test_the_lines_come_back_in_the_order_given(self):
        lines = [order_line_row("b", "open", "P1", "1"), order_line_row("a", "part", "P2", "1")]
        self.assertEqual([line["uid"] for line in on_order_of(self.ORDERS, lines)], ["b", "a"])

    def test_a_line_with_its_own_requested_date_is_due_on_it_and_the_order_date_no_longer_holds(self):
        lines = [order_line_row("own", "open", "P1", "5", RequestedDeliveryDate="2027-02-01"), order_line_row("order", "open", "P1", "5")]
        found = on_order_of(self.ORDERS, lines)
        self.assertEqual([(line["uid"], line["requested"]) for line in found], [("own", "2027-02-01"), ("order", "2026-12-20")])
        window = supply._on_order_in_window(found, "2026-12-11", "2027-01-31")
        self.assertEqual([line["uid"] for line in window], ["order"])

    def test_a_line_date_that_is_empty_or_absent_is_the_orders(self):
        lines = [order_line_row("empty", "open", "P1", "5", RequestedDeliveryDate=""), order_line_row("absent", "open", "P1", "5")]
        self.assertEqual([line["requested"] for line in on_order_of(self.ORDERS, lines)], ["2026-12-20", "2026-12-20"])

    def test_a_line_date_that_is_no_date_raises_naming_the_line(self):
        with self.assertRaisesRegex(ValueError, "purchase order line soon-line"):
            on_order_of(self.ORDERS, [order_line_row("soon-line", "open", "P1", "5", RequestedDeliveryDate="soon")])

    def test_a_line_whose_purchase_order_is_missing_raises_naming_the_line(self):
        with self.assertRaisesRegex(ValueError, "orphan"):
            on_order_of(self.ORDERS, [order_line_row("orphan", "nowhere", "P1", "1")])


class OnTimeShareTest(unittest.TestCase):
    def test_delivered_by_the_requested_date_is_on_time_and_nothing_else_changes_it(self):
        found = deliveries.on_time_share(read(SHIPMENTS), ["S1"])
        self.assertEqual(found, {"S1": {"delivered": 4, "onTime": 3, "share": Decimal("75.0")}})
        plain(self, found)

    def test_the_committed_date_and_the_eta_change_nothing(self):
        moved = [dict(row, CommittedDeliveryDate="2020-01-01 09:00:00", ETA="2020-01-01 09:00:00") for row in SHIPMENTS]
        self.assertEqual(deliveries.on_time_share(read(moved), ["S1"]), deliveries.on_time_share(read(SHIPMENTS), ["S1"]))

    def test_the_delivery_and_the_requested_dates_are_compared_by_their_date_part_whatever_the_time_of_day(self):
        rows = [
            shipment_row("late-in-the-day", "S1", "2026-12-01 09:00:00", "2026-12-05 23:59:00", "2026-12-05 00:01:00"),
            shipment_row("early-in-the-day", "S1", "2026-12-01 09:00:00", "2026-12-04 00:01:00", "2026-12-04 23:59:00"),
            shipment_row("just-after-midnight", "S1", "2026-12-01 09:00:00", "2026-12-07 00:01:00", "2026-12-05 23:59:00"),
        ]
        found = deliveries.on_time_share(read(rows), ["S1"])
        self.assertEqual(found["S1"], {"delivered": 3, "onTime": 2, "share": Decimal("66.7")})

    def test_a_shipment_on_the_way_is_not_counted_even_when_its_requested_date_has_passed(self):
        past = [shipment_row("away", "S1", "2026-11-01 09:00:00", "", "2026-11-05 09:00:00")]
        self.assertEqual(deliveries.on_time_share(read(past), ["S1"]), {"S1": {"delivered": 0, "onTime": 0, "share": None}})

    def test_a_supplier_with_nothing_delivered_has_no_share_and_the_figures_leave_its_name_out(self):
        tables = delivery_tables(SHIPMENTS, suppliers=("S1", "S2"))
        found = deliveries.on_time_share(deliveries.supply_shipments(tables), deliveries.suppliers(tables))
        self.assertEqual(found["S2"], {"delivered": 0, "onTime": 0, "share": None})
        worked = figures.figures(tables, {"asOf": DAY})
        self.assertEqual((worked["on-time.s2.delivered"], worked["on-time.s2.on-time"]), (0, 0))
        self.assertNotIn("on-time.s2.share", worked)
        self.assertEqual(worked["on-time.s1.share"], "75.0")

    def test_the_suppliers_come_back_in_the_order_given_and_another_suppliers_shipment_is_ignored(self):
        rows = SHIPMENTS[:2] + [shipment_row("other", "S9", "2026-12-01 09:00:00", "2026-12-02 09:00:00", "2026-12-03 09:00:00")]
        found = deliveries.on_time_share(read(rows), ["S2", "S1"])
        self.assertEqual(list(found), ["S2", "S1"])
        self.assertEqual(found["S1"]["delivered"], 2)

    def test_a_delivered_shipment_with_no_requested_date_raises_naming_it(self):
        with self.assertRaisesRegex(ValueError, "unrequested"):
            deliveries.on_time_share(read([shipment_row("unrequested", "S1", "2026-12-01 09:00:00", "2026-12-02 09:00:00", "")]), ["S1"])

    def test_the_share_is_half_up_to_one_place(self):
        rows = [shipment_row("d%d" % i, "S1", "2026-12-01 09:00:00", "2026-12-02 09:00:00", "2026-12-02 09:00:00" if i < 1 else "2026-12-01 09:00:00") for i in range(8)]
        self.assertEqual(deliveries.on_time_share(read(rows), ["S1"])["S1"]["share"], Decimal("12.5"))
        sixteen = [dict(rows[0], ID="x%d" % i, RequestedDeliveryDate="2026-12-02 09:00:00" if i < 1 else "2026-12-01 09:00:00") for i in range(16)]
        self.assertEqual(deliveries.on_time_share(read(sixteen), ["S1"])["S1"]["share"], Decimal("6.3"))


class LongestAndOverdueTest(unittest.TestCase):
    LONGEST = 5

    def rows(self):
        return [
            shipment_row("long", "S1", "2026-12-01 09:00:00", "2026-12-06 09:00:00", "2026-12-06 09:00:00"),
            shipment_row("short", "S1", "2026-12-01 09:00:00", "2026-12-03 09:00:00", "2026-12-06 09:00:00"),
        ]

    def test_the_longest_delivery_is_the_most_days_from_ship_to_delivery(self):
        self.assertEqual(deliveries.longest_delivery_days(read(self.rows())), self.LONGEST)
        self.assertEqual(deliveries.longest_delivery_days(read(self.rows()[1:])), 2)

    def test_days_are_whole_days_between_the_date_parts_whatever_the_time_of_day(self):
        overnight = [shipment_row("overnight", "S1", "2026-12-01 17:00:00", "2026-12-02 08:00:00", "2026-12-05 09:00:00")]
        self.assertEqual(deliveries.longest_delivery_days(read(overnight)), 1)
        same_day = [shipment_row("same-day", "S1", "2026-12-01 08:00:00", "2026-12-01 17:00:00", "2026-12-05 09:00:00")]
        self.assertEqual(deliveries.longest_delivery_days(read(same_day)), 0)

    def test_a_shipment_on_the_way_is_never_a_delivery_on_record(self):
        self.assertIsNone(deliveries.longest_delivery_days(read(SHIPMENTS[4:])))
        self.assertIsNone(deliveries.longest_delivery_days([]))

    def test_the_shipments_on_the_way_are_those_with_no_delivery_date_whatever_the_as_of_date(self):
        found = deliveries.on_the_way(read(SHIPMENTS))
        self.assertEqual([s["uid"] for s in found], ["away"])

    def test_overdue_is_on_the_way_for_the_longest_delivery_or_more(self):
        away = [
            shipment_row("exactly", "S1", "2026-12-06 09:00:00", "", "2026-12-20 09:00:00"),
            shipment_row("one-less", "S1", "2026-12-07 09:00:00", "", "2026-12-20 09:00:00"),
            shipment_row("longer", "S1", "2026-12-01 09:00:00", "", "2026-12-20 09:00:00"),
        ]
        shipments = read(self.rows() + away)
        longest = deliveries.longest_delivery_days(shipments)
        found = deliveries.overdue_shipments(shipments, "2026-12-11", longest)
        self.assertEqual([(s["uid"], s["daysOnTheWay"]) for s in found], [("exactly", self.LONGEST), ("longer", 10)])
        plain(self, found)

    def test_the_as_of_date_alone_moves_a_shipment_over_the_boundary_by_its_date_part(self):
        shipments = read(self.rows() + [shipment_row("away", "S1", "2026-12-06 17:00:00", "", "2026-12-20 09:00:00")])
        longest = deliveries.longest_delivery_days(shipments)
        self.assertEqual(longest, self.LONGEST)
        self.assertEqual(deliveries.overdue_shipments(shipments, "2026-12-10", longest), [])
        self.assertEqual([s["uid"] for s in deliveries.overdue_shipments(shipments, "2026-12-11", longest)], ["away"])
        self.assertEqual([s["uid"] for s in deliveries.overdue_shipments(shipments, "2026-12-12", longest)], ["away"])

    def test_with_no_delivery_on_record_nothing_is_overdue_and_the_shipments_are_not_changed(self):
        shipments = read(SHIPMENTS[4:])
        self.assertEqual(deliveries.overdue_shipments(shipments, "2030-01-01", None), [])
        deliveries.overdue_shipments(shipments, "2030-01-01", 1)
        self.assertNotIn("daysOnTheWay", shipments[0])


class ShipmentTotalsTest(unittest.TestCase):
    PRICES = {"P1": Decimal("2.5"), "P2": Decimal("10")}

    def test_totals_are_the_count_the_units_and_the_units_at_the_parts_price(self):
        shipments = read(SHIPMENTS[:2], [line_row("exact", "P1", "4"), line_row("exact", "P2", "1"), line_row("early", "P1", "2")])
        total = deliveries.shipment_totals(shipments, self.PRICES)
        self.assertEqual(total, {"shipments": 2, "units": Decimal(7), "value": Decimal("25")})
        plain(self, total)

    def test_a_value_that_does_not_divide_evenly_rounds_once_at_the_end_so_a_half_cent_rounds_up(self):
        stock_tables = table_rows([("u1", "P1", "3", "2028-01-14 00:00:00")], [("P1", "6", "0.11")])
        tables = delivery_tables([SHIPMENTS[4]], [line_row("away", "P1", "3")], stock_tables=stock_tables)
        worked = figures.figures(tables, {"asOf": "2026-12-11"})
        self.assertEqual(worked["shipments.on-the-way.value"], "0.06")
        total = deliveries.shipment_totals(deliveries.supply_shipments(tables), stock.unit_prices(tables))
        self.assertEqual(total["value"], Decimal("0.055"))

    def test_no_shipment_totals_nothing(self):
        self.assertEqual(deliveries.shipment_totals([], self.PRICES), {"shipments": 0, "units": Decimal(0), "value": Decimal(0)})

    def test_a_line_whose_part_has_no_price_raises_naming_it(self):
        with self.assertRaisesRegex(ValueError, "P9"):
            deliveries.shipment_totals(read(SHIPMENTS[:1], [line_row("early", "P9", "1")]), self.PRICES)


class DeliveryFiguresTest(unittest.TestCase):
    def tables(self):
        stock_tables = table_rows([], [("P1", "10", "25")])
        rows = SHIPMENTS + [
            shipment_row("away-old", "S1", "2026-12-01 09:00:00", "", "2026-12-06 09:00:00"),
            shipment_row("away-new", "S1", "2026-12-09 09:00:00", "", "2026-12-12 09:00:00"),
        ]
        lines = [line_row("away", "P1", "3"), line_row("away-old", "P1", "4"), line_row("away-new", "P1", "2")]
        return delivery_tables(rows, lines, stock_tables=stock_tables)

    def test_the_names_and_values_of_the_delivery_figures(self):
        worked = figures.figures(self.tables(), {"asOf": "2026-12-11"})
        for name, value in (
            ("on-time.s1.delivered", 4),
            ("on-time.s1.on-time", 3),
            ("on-time.s1.share", "75.0"),
            ("delivery.longest-days", 5),
            ("shipments.on-the-way.shipments", 3),
            ("shipments.on-the-way.units", 9),
            ("shipments.on-the-way.value", "22.50"),
            ("shipments.overdue.shipments", 2),
            ("shipments.overdue.units", 7),
            ("shipments.overdue.value", "17.50"),
        ):
            self.assertEqual(worked[name], value, name)
        plain(self, worked)

    def test_the_as_of_date_moves_only_the_overdue_figures(self):
        early = figures.figures(self.tables(), {"asOf": "2026-12-08"})
        late = figures.figures(self.tables(), {"asOf": "2026-12-09"})
        for name in early:
            if name.startswith("shipments.overdue."):
                continue
            self.assertEqual(early[name], late[name], name)
        self.assertEqual(early["shipments.overdue.shipments"], 1)
        self.assertEqual(late["shipments.overdue.shipments"], 2)

    def test_with_no_delivery_on_record_the_longest_is_left_out_and_nothing_is_overdue(self):
        tables = delivery_tables(SHIPMENTS[4:], [line_row("away", "P1", "3")], stock_tables=table_rows([], [("P1", "10", "25")]))
        worked = figures.figures(tables, {"asOf": "2026-12-11"})
        self.assertNotIn("delivery.longest-days", worked)
        self.assertEqual((worked["shipments.overdue.shipments"], worked["shipments.overdue.units"], worked["shipments.overdue.value"]), (0, 0, "0.00"))

    def test_a_supplier_uid_that_does_not_fit_the_figure_grammar_raises_naming_it(self):
        with self.assertRaisesRegex(ValueError, "SUP_1"):
            figures.figures(delivery_tables([], suppliers=("SUP_1",)), {"asOf": DAY})

    def test_the_figure_grammar_is_the_plug_in_scans(self):
        from ocudocket import plugins

        self.assertEqual(figures.FIGURE_NAME.pattern, plugins.FIGURE_NAME.pattern)

    def test_worked_adds_only_the_cases_the_file_names(self):
        tables = self.tables()
        self.assertEqual(figures.worked(tables, {"asOf": DAY}, {}), figures.figures(tables, {"asOf": DAY}))
        case = figures.worked(tables, {"asOf": DAY}, {"next-expiring.none.part": "P1", "next-expiring.none.minimum-days": 3})
        self.assertEqual(case["next-expiring.none.part"], "P1")
        self.assertEqual(case["next-expiring.none.minimum-days"], 3)
        self.assertNotIn("next-expiring.found.part", case)

    def test_worked_runs_every_named_case_with_its_own_minimum_days_and_lists_its_skipped_lots(self):
        tables = table_rows(
            [
                ("old", "P1", "4", "2026-12-01 00:00:00"),
                ("zero", "P1", "0", "2027-05-01 00:00:00"),
                ("edge", "P1", "7", "2026-12-14 00:00:00"),
                ("good", "P1", "9", "2026-12-15 00:00:00"),
            ],
            [("P1", "10", "25")],
        )
        given = {"next-expiring.found.part": "P1", "next-expiring.cutoff-1.part": "P1", "next-expiring.cutoff-1.minimum-days": 3}
        case = figures.worked(tables, {"asOf": DAY}, given)
        prefix = "next-expiring.cutoff-1."
        self.assertEqual(case[prefix + "minimum-days"], 3)
        self.assertEqual(case[prefix + "cutoff"], "2026-12-14")
        self.assertEqual(case[prefix + "uid"], "good")
        self.assertEqual(case[prefix + "skipped-too-soon"], 1)
        self.assertEqual(case[prefix + "skipped-too-soon.1.uid"], "edge")
        self.assertEqual(case[prefix + "skipped-too-soon.1.units"], 7)
        self.assertEqual(case[prefix + "skipped-too-soon.1.expiry"], "2026-12-14")
        self.assertEqual(case[prefix + "skipped-expired.1.uid"], "old")
        self.assertEqual((case[prefix + "skipped-empty.1.uid"], case[prefix + "skipped-empty.1.units"]), ("zero", 0))
        self.assertNotIn(prefix + "skipped-too-soon.2.uid", case)
        self.assertEqual(case["next-expiring.found.minimum-days"], stock.DEFAULT_MINIMUM_DAYS)
        self.assertEqual(case["next-expiring.found.cutoff"], stock.cutoff(DAY, stock.DEFAULT_MINIMUM_DAYS))
        self.assertTrue(all(figures.FIGURE_NAME.fullmatch(name) for name in case))
        self.assertEqual(
            figures.worked(tables, {"asOf": DAY}, {"next-expiring.cutoff-1.minimum-days": 3}), figures.figures(tables, {"asOf": DAY})
        )
        asked = figures.worked(tables, {"asOf": DAY}, {"next-expiring.found.part": "P1", "next-expiring.found.minimum-days": 3})
        self.assertEqual(asked["next-expiring.found.minimum-days"], 3)
        self.assertEqual(asked["next-expiring.found.cutoff"], stock.cutoff(DAY, 3))
        self.assertEqual(asked["next-expiring.found.uid"], "good")
        with self.assertRaises(ValueError):
            figures.worked(tables, {"asOf": DAY}, {"next-expiring.cutoff-1.part": "P1", "next-expiring.cutoff-1.minimum-days": -1})

    def test_worked_refuses_a_next_expiring_lot_whose_units_are_not_whole(self):
        tables = table_rows([("u1", "P1", "10.5", "2028-01-14 00:00:00"), ("u2", "P1", "0.5", "2028-02-14 00:00:00")], [("P1", "10", "25")])
        with self.assertRaisesRegex(ValueError, "10.5"):
            figures.worked(tables, {"asOf": DAY}, {"next-expiring.found.part": "P1"})


class EngineImportsTest(unittest.TestCase):
    def test_every_engine_module_imports_only_the_standard_library_and_the_engine(self):
        folder = os.path.join(dataset_cache.ROOT, "python", "ocudocket", "engine")
        for name in sorted(n for n in os.listdir(folder) if n.endswith(".py")):
            with open(os.path.join(folder, name), encoding="utf-8") as handle:
                tree = ast.parse(handle.read(), name)
            for node in ast.walk(tree):
                if isinstance(node, ast.Import):
                    modules = [alias.name for alias in node.names]
                elif isinstance(node, ast.ImportFrom) and not node.level:
                    modules = [node.module]
                else:
                    continue
                for module in modules:
                    allowed = module.split(".")[0] in sys.stdlib_module_names or module == "ocudocket.engine" or module.startswith("ocudocket.engine.")
                    self.assertTrue(allowed, "%s imports %s" % (name, module))


if __name__ == "__main__":
    unittest.main()
