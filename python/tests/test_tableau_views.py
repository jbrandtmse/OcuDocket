"""Tier 1: the oracle of the three Tableau views (OcuDocket_BI_Tableau.Suppliers, LateShipments, OrdersAtStake) and its figures in
expected/supplied/2026-12-11/tableau-views.json (the file is written by write() from this oracle and never by hand).

The oracle uses only the engine's own readers and rules: deliveries.supply_shipments (the dates as their date parts), sales.sales_orders,
sales.sales_lines, sales.shipped_line_uids and sales.unshipped_lines (AR-31), and need.bill_of_materials. A shipment is late when an
arrival is recorded and either no requested arrival is recorded or the arrival's date is after the requested arrival's date (the
on-time KPI's lateness), and its days late are the whole days between the two dates. An order is at stake for a supplier when a late
shipment of the supplier has a line for a part that a basket holds through a bill of materials row that is not alternate, the order
has an unshipped line of that basket, and the order's requested ship date is on or after the shipment's requested arrival date and
before its actual arrival date."""
import json
import os
import unittest
from datetime import date

from ocudocket.engine import deliveries, need, sales
from ocudocket_io import csv_files, expected
from tests import dataset_cache
from tests.test_engine_deliveries import line_row, shipment_row

EXPECTED = os.path.join(dataset_cache.ROOT, "expected")
DATASET = "supplied"
AS_OF = "2026-12-11"
OWNER = "tableau-views"
FILE = os.path.join(EXPECTED, DATASET, AS_OF, OWNER + ".json")


def late_shipments(shipments):
    """[{shipment, supplier, expected, actual, days, parts}] of the late shipments in the order given. expected and days are None
    when the shipment has no requested arrival."""
    found = []
    for shipment in shipments:
        if shipment["delivered"] is None:
            continue
        days = None
        if shipment["requested"] is not None:
            days = (date.fromisoformat(shipment["delivered"]) - date.fromisoformat(shipment["requested"])).days
            if days <= 0:
                continue
        found.append(
            {
                "shipment": shipment["uid"],
                "supplier": shipment["supplier"],
                "expected": shipment["requested"],
                "actual": shipment["delivered"],
                "days": days,
                "parts": sorted({line["part"] for line in shipment["lines"]}),
            }
        )
    return found


def stake_links(tables, late):
    """The (supplier, sales order uid, shipment, part) links of the late shipments to the orders they hold up, one for each way an
    order is linked (several shipments and parts can link the same order)."""
    baskets = {}
    for row in need.bill_of_materials(tables):
        if not row["alternate"]:
            baskets.setdefault(row["part"], set()).add(row["basket"])
    orders = sales.sales_orders(tables)
    due = {order["uid"]: order["requested"] for order in orders}
    unshipped = sales.unshipped_lines(orders, sales.sales_lines(tables), sales.shipped_line_uids(tables))
    waiting = {}
    for line in unshipped:
        waiting.setdefault(line["basket"], set()).add(line["order"])
    found = []
    for row in late:
        if row["expected"] is None:
            continue
        for part in row["parts"]:
            for basket in sorted(baskets.get(part, ())):
                for order in sorted(waiting.get(basket, ())):
                    if due[order] is not None and row["expected"] <= due[order] < row["actual"]:
                        found.append((row["supplier"], order, row["shipment"], part))
    return found


def orders_at_stake(tables, late):
    """The set of (supplier, sales order uid) pairs that the late shipments hold up."""
    return {(supplier, order) for supplier, order, _, _ in stake_links(tables, late)}


def figures_of(tables):
    """The figures of the file, {name: value} in file order, worked over the tables."""
    suppliers = deliveries.suppliers(tables)
    late = late_shipments(deliveries.supply_shipments(tables))
    stake = orders_at_stake(tables, late)
    found = {}
    for uid in suppliers:
        key = uid.lower()
        mine = [row for row in late if row["supplier"] == uid]
        ids = sorted(order for supplier, order in stake if supplier == uid)
        found["late.%s.shipments" % key] = len(mine)
        found["late.%s.days" % key] = sum(row["days"] for row in mine if row["days"] is not None)
        found["at-stake.%s.orders" % key] = len(ids)
        found["at-stake.%s.ids" % key] = " ".join(ids)
    return found


def write(path=FILE):
    """Writes the figures over the supplied dataset's cached tables to path."""
    tables = csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        json.dump({"figures": figures_of(tables)}, handle, indent=2)
        handle.write("\n")


def synthetic(shipments=(), lines=(), orders=(), order_lines=(), shipped=(), bill=(), suppliers=("S1",)):
    return {
        deliveries.SHIPMENTS: list(shipments),
        deliveries.LINES: list(lines),
        deliveries.SUPPLIERS: [{"ID": uid, "Name": "n"} for uid in suppliers],
        sales.ORDERS: list(orders),
        sales.LINES: list(order_lines),
        sales.SHIPPED: list(shipped),
        need.BILL: list(bill),
    }


def order_row(uid, status="Open", requested="2026-12-10"):
    return {"ID": uid, "Status": status, "RequestShipDate": requested}


def order_line_row(uid, order, basket="B1"):
    return {"ID": uid, "OrderId": order, "ProductId": basket, "Quantity": "1", "Value": "1"}


def bom_row(uid, basket, part, alternate="0"):
    return {"bomid": uid, "ProductId": basket, "ItemId": part, "Quantity": "1", "IsAlternate": alternate}


def stake(tables):
    return sorted(order for _, order in orders_at_stake(tables, late_shipments(deliveries.supply_shipments(tables))))


def one_late_world(requested="2026-12-05 09:00:00", delivered="2026-12-08 09:00:00", order_requested="2026-12-06", status="Open", alternate="0", shipped=()):
    """A late shipment of part P1 (due 12-05, arrived 12-08), the basket B1 that holds P1, and one order with one line of B1."""
    return synthetic(
        shipments=[shipment_row("s", "S1", "2026-12-01 09:00:00", delivered, requested)],
        lines=[line_row("s", "P1", "5")],
        orders=[order_row("o1", status, order_requested)],
        order_lines=[order_line_row("l1", "o1")],
        shipped=list(shipped),
        bill=[bom_row("bom1", "B1", "P1", alternate)],
    )


class LateRowsTest(unittest.TestCase):
    def late(self, delivered, requested):
        return late_shipments(deliveries.supply_shipments(synthetic(shipments=[shipment_row("s", "S1", "2026-12-01 09:00:00", delivered, requested)])))

    def test_an_arrival_on_the_requested_date_is_not_late_whatever_the_time(self):
        self.assertEqual(self.late("2026-12-05 23:59:59", "2026-12-05 00:00:00"), [])
        self.assertEqual(self.late("2026-12-05 00:00:00", "2026-12-05 23:59:59"), [])

    def test_an_arrival_the_day_after_is_late_by_one_day_whatever_the_time(self):
        found = self.late("2026-12-06 00:00:01", "2026-12-05 23:59:59")
        self.assertEqual([(row["days"], row["expected"], row["actual"]) for row in found], [(1, "2026-12-05", "2026-12-06")])

    def test_a_shipment_with_no_arrival_is_not_late_however_overdue(self):
        self.assertEqual(self.late("", "2026-11-01 09:00:00"), [])

    def test_an_arrival_with_no_requested_date_is_late_with_no_days(self):
        found = self.late("2026-12-06 09:00:00", "")
        self.assertEqual([(row["days"], row["expected"], row["actual"]) for row in found], [(None, None, "2026-12-06")])

    def test_the_late_count_is_the_delivered_less_the_on_time_count_of_the_kpi(self):
        shipments = [
            shipment_row("a", "S1", "2026-12-01 09:00:00", "2026-12-04 09:00:00", "2026-12-05 09:00:00"),
            shipment_row("b", "S1", "2026-12-01 09:00:00", "2026-12-05 09:00:00", "2026-12-05 09:00:00"),
            shipment_row("c", "S1", "2026-12-01 09:00:00", "2026-12-07 09:00:00", "2026-12-05 09:00:00"),
            shipment_row("d", "S1", "2026-12-01 09:00:00", "2026-12-09 09:00:00", "2026-12-05 09:00:00"),
            shipment_row("e", "S1", "2026-12-01 09:00:00", "", "2026-12-01 09:00:00"),
        ]
        read = deliveries.supply_shipments(synthetic(shipments=shipments))
        share = deliveries.on_time_share(read, ["S1"])["S1"]
        self.assertEqual(share["delivered"] - share["onTime"], len(late_shipments(read)))
        self.assertEqual([row["days"] for row in late_shipments(read)], [2, 4])


class OrdersAtStakeTest(unittest.TestCase):
    def test_an_order_due_inside_the_window_is_at_stake(self):
        self.assertEqual(stake(one_late_world()), ["o1"])

    def test_an_order_due_on_the_requested_arrival_date_is_at_stake(self):
        self.assertEqual(stake(one_late_world(order_requested="2026-12-05")), ["o1"])

    def test_an_order_due_on_the_actual_arrival_date_is_not_at_stake(self):
        self.assertEqual(stake(one_late_world(order_requested="2026-12-08")), [])

    def test_an_order_due_before_the_requested_arrival_date_is_not_at_stake(self):
        self.assertEqual(stake(one_late_world(order_requested="2026-12-04")), [])

    def test_a_shipment_that_arrives_on_its_requested_date_later_in_the_day_is_not_late(self):
        world = one_late_world(delivered="2026-12-05 18:00:00", order_requested="2026-12-05")
        self.assertEqual(late_shipments(deliveries.supply_shipments(world)), [])

    def test_a_late_shipment_with_no_requested_date_holds_up_no_order(self):
        self.assertEqual(stake(one_late_world(requested="")), [])

    def test_open_and_part_shipped_orders_count_and_the_status_is_exact(self):
        self.assertEqual(stake(one_late_world(status="PartialShip")), ["o1"])
        self.assertEqual(stake(one_late_world(status="Closed")), [])
        self.assertEqual(stake(one_late_world(status="open")), [])

    def test_a_line_shipped_only_by_lines_of_quantity_0_is_unshipped(self):
        zero = [{"ID": "z", "OrderLineId": "l1", "Quantity": "0"}]
        self.assertEqual(stake(one_late_world(shipped=zero)), ["o1"])

    def test_a_line_shipped_by_a_line_above_0_is_not_unshipped(self):
        some = [{"ID": "z", "OrderLineId": "l1", "Quantity": "3"}]
        self.assertEqual(stake(one_late_world(shipped=some)), [])

    def test_an_alternate_row_of_the_bill_of_materials_links_nothing(self):
        self.assertEqual(stake(one_late_world(alternate="1")), [])
        self.assertEqual(stake(one_late_world(alternate="")), ["o1"])

    def test_an_order_is_counted_once_however_many_shipments_and_parts_hold_it_up(self):
        tables = one_late_world()
        tables[deliveries.SHIPMENTS].append(shipment_row("t", "S1", "2026-12-01 09:00:00", "2026-12-09 09:00:00", "2026-12-04 09:00:00"))
        tables[deliveries.LINES].extend([line_row("t", "P1", "1"), line_row("t", "P2", "1")])
        tables[need.BILL].append(bom_row("bom2", "B1", "P2"))
        late = late_shipments(deliveries.supply_shipments(tables))
        self.assertEqual(len(stake_links(tables, late)), 3)
        self.assertEqual(stake(tables), ["o1"])

    def test_an_order_with_no_requested_ship_date_is_not_at_stake(self):
        self.assertEqual(stake(one_late_world(order_requested="")), [])


class SuppliedDatasetTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tables = csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())
        cls.shipments = deliveries.supply_shipments(cls.tables)
        cls.late = late_shipments(cls.shipments)
        cls.engine = expected.read(EXPECTED, DATASET, AS_OF, ["step-1-engine"])[0]["figures"]
        cls.file = expected.read(EXPECTED, DATASET, AS_OF, [OWNER])[0]["figures"]

    def test_each_suppliers_late_count_is_the_delivered_less_the_on_time_count_in_the_engine_and_in_step_1_engine_json(self):
        share = deliveries.on_time_share(self.shipments, deliveries.suppliers(self.tables))
        self.assertEqual(len(share), 6)
        for uid, count in share.items():
            key = uid.lower()
            mine = len([row for row in self.late if row["supplier"] == uid])
            self.assertEqual(mine, count["delivered"] - count["onTime"], uid)
            self.assertEqual(mine, self.engine["on-time.%s.delivered" % key] - self.engine["on-time.%s.on-time" % key], uid)
            self.assertEqual(mine, self.file["late.%s.shipments" % key], uid)

    def test_the_figures_of_the_file_are_the_oracles(self):
        self.assertEqual(figures_of(self.tables), self.file)

    def test_the_file_holds_four_figures_for_each_of_six_suppliers_and_is_what_write_makes(self):
        self.assertEqual(len(self.file), 24)
        with open(FILE, encoding="utf-8") as handle:
            text = handle.read()
        self.assertEqual(text, json.dumps({"figures": figures_of(self.tables)}, indent=2) + "\n")

    def test_every_late_shipment_has_a_requested_date_in_the_supplied_data_and_no_arrival_follows_the_as_of_date(self):
        self.assertTrue(self.late)
        for row in self.late:
            self.assertGreater(row["days"], 0, row["shipment"])
            self.assertLessEqual(row["actual"], AS_OF, row["shipment"])

    def test_each_suppliers_count_of_orders_at_stake_is_the_number_of_its_ids_and_the_ids_are_sorted_and_distinct(self):
        for name, value in self.file.items():
            if name.endswith(".ids"):
                ids = value.split()
                self.assertEqual(ids, sorted(set(ids)), name)
                self.assertEqual(len(ids), self.file[name[: -len(".ids")] + ".orders"], name)

    def test_the_orders_at_stake_of_all_suppliers_are_the_engines_late_sales_orders(self):
        orders = sales.sales_orders(self.tables)
        unshipped = sales.unshipped_lines(orders, sales.sales_lines(self.tables), sales.shipped_line_uids(self.tables))
        engine = {order["uid"] for order in sales.late_sales_orders(orders, unshipped, AS_OF)}
        union = set()
        for name, value in self.file.items():
            if name.endswith(".ids"):
                union |= set(value.split())
        self.assertEqual(union, engine)

