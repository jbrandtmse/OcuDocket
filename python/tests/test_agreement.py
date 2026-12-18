"""Tier 1: the agreement check of the two readers (AD-21) on the supplied dataset through the CSV reader and a fake query made by
inverting tables.COLUMNS. The check on a real instance is OcuDocket.Test.Rules.ReadersTest."""
import json
import os
import shutil
import tempfile
import unittest
from decimal import Decimal
from unittest import mock

from ocudocket_io import agreement, csv_files, tables
from tests import dataset_cache
from tests.fake_instance import inverted_query

SUPPLIED = dataset_cache.SUPPLIED
EXPECTED = dataset_cache.ROOT + "/expected"
DATES = ["2026-12-11", "2026-12-14"]


def differences(change=None):
    csv_read = csv_files.read(SUPPLIED, dataset_cache.load_folder())
    return agreement.differences(SUPPLIED, dataset_cache.load_folder(), EXPECTED, "supplied", inverted_query(csv_read, None, change))


class AgreementTest(unittest.TestCase):
    def test_the_inverted_tables_reader_agrees_over_both_dates(self):
        found = differences()
        self.assertEqual(found["differences"], [])
        self.assertEqual(found["dates"], DATES)
        self.assertEqual(found["engines"], {"step-1-engine": DATES, "step-2a-engine": DATES, "step-3-engine": DATES})
        self.assertGreater(found["compared"], 1000)

    def test_a_mapped_header_the_csv_lacks_agrees_with_an_empty_cell_and_differs_from_a_filled_one(self):
        self.assertNotIn("RequestedDeliveryDate", csv_files.read(SUPPLIED, dataset_cache.load_folder())["SC_Data.PurchaseOrderLine"][0])
        self.assertEqual(differences()["differences"], [])

        def fill(table, rows):
            if table == "SC_Data.PurchaseOrderLine":
                rows[0]["requestedDeliveryDate"] = "2027-02-01"

        found = differences(fill)["differences"]
        self.assertTrue(found[0].startswith("SC_Data.PurchaseOrderLine RequestedDeliveryDate of ID="), found[0])
        self.assertIn("the CSV reader gives '' and the tables reader '2027-02-01'", found[0])

    def test_a_chased_time_the_csv_cannot_hold_differs_from_the_instance_only_when_it_is_filled(self):
        self.assertNotIn("ChasedTime", csv_files.read(SUPPLIED, dataset_cache.load_folder())["SC_Data.SupplyShipment"][0])
        self.assertEqual(differences()["differences"], [])

        def fill(table, rows):
            if table == "SC_Data.SupplyShipment":
                rows[0]["ocuChasedTime"] = "2026-12-11T14:05:00Z"

        found = differences(fill)["differences"]
        self.assertTrue(found[0].startswith("SC_Data.SupplyShipment ChasedTime of ID="), found[0])
        self.assertIn("the CSV reader gives '' and the tables reader '2026-12-11T14:05:00Z'", found[0])
        with mock.patch.dict(tables.OPTIONAL, {"SC_Data.SupplyShipment": ()}):
            with self.assertRaises(KeyError):
                differences()

    def test_only_the_optional_headers_may_be_missing_from_the_csv_rows(self):
        self.assertEqual(
            tables.OPTIONAL,
            {"SC_Data.PurchaseOrderLine": ("RequestShipDate", "RequestedDeliveryDate"), "SC_Data.SupplyShipment": ("ChasedTime",)},
        )
        with mock.patch.dict(tables.OPTIONAL, {"SC_Data.PurchaseOrderLine": ()}):
            with self.assertRaises(KeyError):
                differences()

    def test_the_agreement_reads_only_an_optional_header_the_csv_row_lacks_as_an_empty_cell(self):
        table = "SC_Data.PurchaseOrderLine"
        optional = tables.OPTIONAL[table]
        instance = {header: ("" if header in optional else "1") for header in tables.COLUMNS[table].values()}
        found = {"compared": 0, "differences": []}
        agreement._cells(table, [{header: cell for header, cell in instance.items() if header not in optional}], [instance], found)
        self.assertEqual((found["compared"], found["differences"]), (len(instance), []))
        for missing in instance:
            if missing in optional or missing == tables.COLUMNS[table]["uid"]:
                continue
            with self.subTest(missing):
                with self.assertRaises(KeyError):
                    agreement._cells(table, [{header: cell for header, cell in instance.items() if header != missing}], [instance], {"compared": 0, "differences": []})

    def test_a_number_the_instance_writes_with_a_fraction_is_the_same_number(self):
        def fraction(table, rows):
            if table == "SC_Data.SupplyShipmentLine":
                for row in rows:
                    row["quantityShipped"] = row["quantityShipped"] + ".0"

        self.assertEqual(differences(fraction)["differences"], [])

    def test_a_date_the_instance_writes_at_midnight_is_the_same_date_and_another_time_is_not(self):
        def midnight(table, rows):
            if table == "SC_Data.SalesOrder":
                for row in rows:
                    row["requestedShipDate"] = row["requestedShipDate"] + " 00:00:00"

        self.assertEqual(differences(midnight)["differences"], [])

        def noon(table, rows):
            if table == "SC_Data.SalesOrder":
                rows[0]["requestedShipDate"] = rows[0]["requestedShipDate"] + " 12:00:00"

        found = differences(noon)["differences"]
        self.assertTrue(found[0].startswith("SC_Data.SalesOrder RequestShipDate of ID="), found[0])

    def test_the_order_of_the_rows_does_not_matter(self):
        def reverse(table, rows):
            if table in tables.COLUMNS:
                rows.reverse()

        self.assertEqual(differences(reverse)["differences"], [])

    def test_one_changed_cell_names_the_table_the_header_and_the_key(self):
        changed = {}

        def change(table, rows):
            if table == "SC_Data.Supplier":
                changed["key"] = rows[0]["uid"]
                rows[0]["name"] = "Somebody Else"

        found = differences(change)
        self.assertEqual(
            found["differences"],
            ["SC_Data.Supplier Name of ID=%s: the CSV reader gives %r and the tables reader %r" % (changed["key"], found_name(changed["key"]), "Somebody Else")],
        )

    def test_one_changed_quantity_also_names_a_figure_and_a_date(self):
        def change(table, rows):
            if table == "SC_Data.ProductInventory":
                rows[0]["quantity"] = str(int(rows[0]["quantity"]) + 1)

        found = differences(change)
        self.assertTrue(found["differences"][0].startswith("SC_Data.ProductInventory Quantity of id="), found["differences"][0])
        figures = [text for text in found["differences"] if text.startswith("2026-12-11 stock.on-hand.units: the CSV reader gives ")]
        self.assertEqual(len(figures), 1)
        self.assertTrue(any(text.startswith("2026-12-14 stock.on-hand.units: ") for text in found["differences"]))

    def test_a_changed_forecast_quantity_names_the_cell_and_a_need_figure_with_its_date(self):
        def change(table, rows):
            if table == "SC_Data.DemandPlan":
                row = next(row for row in rows if row["startDate"].startswith("2026-12-14"))
                row["quantity"] = str(int(row["quantity"]) + 700)

        found = differences(change)["differences"]
        self.assertTrue(found[0].startswith("SC_Data.DemandPlan Quantity of ID="), found[0])
        for as_of in DATES:
            self.assertTrue(any(text.startswith("%s need.forecast.baskets: the CSV reader gives " % as_of) for text in found), (as_of, found[:3]))

    def test_a_changed_bill_of_materials_quantity_names_the_cell_and_a_need_figure_with_its_date(self):
        def change(table, rows):
            if table == "SC_Data.BOM":
                for row in rows:
                    row["quantity"] = str(int(row["quantity"]) + 1)

        found = differences(change)["differences"]
        self.assertTrue(found[0].startswith("SC_Data.BOM Quantity of bomid="), found[0])
        self.assertTrue(any(text.startswith("2026-12-11 need.part008.units: the CSV reader gives ") for text in found), found[:3])

    def test_a_changed_sales_line_quantity_names_the_cell(self):
        def change(table, rows):
            if table == "SC_Data.SalesOrderLine":
                rows[0]["quantity"] = str(int(rows[0]["quantity"]) + 1)

        found = differences(change)["differences"]
        self.assertTrue(found[0].startswith("SC_Data.SalesOrderLine Quantity of ID="), found[0])

    def test_a_changed_purchase_order_requested_delivery_date_names_the_cell_and_a_supply_figure_with_its_date(self):
        def change(table, rows):
            if table == "SC_Data.PurchaseOrder":
                for row in rows:
                    row["requestedDeliveryDate"] = "2030-01-01"

        found = differences(change)["differences"]
        self.assertTrue(found[0].startswith("SC_Data.PurchaseOrder RequestedDeliveryDate of ID="), found[0])
        for as_of in DATES:
            self.assertTrue(any(text.startswith("%s supply.part008.on-order: the CSV reader gives " % as_of) for text in found), (as_of, found[:3]))

    def test_a_changed_supply_shipment_line_purchase_order_line_names_the_cell_and_a_supply_figure_with_its_date(self):
        def change(table, rows):
            if table == "SC_Data.SupplyShipmentLine":
                for row in rows:
                    row["purchaseOrderLineId"] = "no-such-line"

        found = differences(change)["differences"]
        self.assertTrue(found[0].startswith("SC_Data.SupplyShipmentLine OrderLineId of ID="), found[0])
        for as_of in DATES:
            self.assertTrue(any(text.startswith("%s supply.covered.on-order.units: the CSV reader gives " % as_of) for text in found), (as_of, found[:3]))

    def test_a_changed_sales_shipment_delivery_date_names_the_cell_and_a_supply_figure_with_its_date(self):
        def change(table, rows):
            if table == "SC_Data.SalesShipment":
                next(row for row in rows if row["actualTimeOfArrival"] is not None)["actualTimeOfArrival"] = "2030-01-01"

        found = differences(change)["differences"]
        self.assertTrue(found[0].startswith("SC_Data.SalesShipment DeliveryDate of ID="), found[0])
        self.assertTrue(any(text.startswith("2026-12-11 supply.store-delivery.longest-days: the CSV reader gives ") for text in found), found[:3])

    def test_a_rounded_figure_one_unit_apart_between_the_readers_is_still_a_difference(self):
        """The one-unit allowance is for a file against the worked figure (expected.check) and never between the two readers."""
        def change(table, rows):
            if table == "SC_Data.ProductInventory":
                lots = sorted((row for row in rows if row["productId"] == "PART008" and row["expirationDate"] > "2026-12-15"), key=lambda row: row["expirationDate"])
                lots[0]["quantity"] = str(Decimal(lots[0]["quantity"]) + 1)

        found = differences(change)["differences"]
        for as_of in DATES:
            texts = [text for text in found if text.startswith("%s supply.expires-unused.21.units: the CSV reader gives " % as_of)]
            self.assertEqual(len(texts), 1, (as_of, found[:3]))
            csv_side, tables_side = texts[0].split("the CSV reader gives ")[1].split(" and the tables reader ")
            self.assertEqual(Decimal(tables_side) - Decimal(csv_side), 1)

    def test_a_changed_purchase_order_status_names_the_cell_and_the_on_order_figures(self):
        def change(table, rows):
            if table == "SC_Data.PurchaseOrder":
                for row in rows:
                    row["orderStatus"] = "Closed"

        found = differences(change)["differences"]
        self.assertTrue(found[0].startswith("SC_Data.PurchaseOrder Status of ID="), found[0])
        self.assertTrue(any(text.startswith("2026-12-14 supply.covered.on-order.lines: the CSV reader gives ") for text in found), found[:3])

    def test_a_cancelled_purchase_order_line_names_the_cell_and_the_covered_on_order_figures(self):
        def change(table, rows):
            if table == "SC_Data.PurchaseOrderLine":
                for row in rows:
                    row["status"] = "Cancelled"

        found = differences(change)["differences"]
        self.assertTrue(found[0].startswith("SC_Data.PurchaseOrderLine Status of ID="), found[0])
        for as_of in DATES:
            self.assertTrue(any(text.startswith("%s supply.covered.on-order.lines: the CSV reader gives " % as_of) for text in found), (as_of, found[:3]))

    def test_a_row_only_one_reader_has_is_a_difference(self):
        def drop(table, rows):
            if table == "SC_Data.SupplyShipment":
                rows.pop()

        found = differences(drop)["differences"]
        self.assertTrue(found[0].startswith("SC_Data.SupplyShipment: the CSV reader gives "), found[0])
        self.assertTrue(any("the tables reader has no such row" in text for text in found))

    def test_a_figure_that_cannot_be_worked_over_the_tables_is_a_difference(self):
        def break_it(table, rows):
            if table == "SC_Data.SupplyShipment":
                for row in rows:
                    row["actualShipDate"] = None

        found = differences(break_it)["differences"]
        self.assertTrue(any(text.startswith("2026-12-11: the figures cannot be worked over the tables reader (") for text in found), found[:3])

    def test_a_null_quantity_on_the_instance_is_a_cell_and_figure_difference_not_an_error(self):
        def blank(table, rows):
            if table == "SC_Data.PurchaseOrderLine":
                rows[0]["quantity"] = None

        found = differences(blank)["differences"]
        self.assertTrue(found[0].startswith("SC_Data.PurchaseOrderLine Quantity of ID="), found[0])
        self.assertTrue(any(text.startswith("2026-12-11: the figures cannot be worked over the tables reader (") for text in found), found[:3])

    def test_a_column_the_tables_reader_does_not_map_is_a_difference_not_an_error(self):
        columns = {column: header for column, header in tables.COLUMNS["SC_Data.DemandPlan"].items() if column != "quantity"}
        with mock.patch.dict(tables.COLUMNS, {"SC_Data.DemandPlan": columns}):
            found = differences()
        for as_of in DATES:
            self.assertIn("%s: the figures cannot be worked over the tables reader ('Quantity')" % as_of, found["differences"])
        self.assertEqual(found["engines"]["step-2a-engine"], [], "a date whose figures the tables reader cannot work is not compared")

    def test_a_date_whose_figures_neither_reader_works_is_not_listed_as_compared(self):
        folder = tempfile.mkdtemp(prefix="ocd-agreement-")
        try:
            with open(os.path.join(SUPPLIED, "manifest.json"), encoding="utf-8") as handle:
                data = json.load(handle)
            data["horizon"] = ""
            with open(os.path.join(folder, "manifest.json"), "w", encoding="utf-8") as handle:
                json.dump(data, handle)
            csv_read = csv_files.read(folder, dataset_cache.load_folder())
            found = agreement.differences(folder, dataset_cache.load_folder(), EXPECTED, "supplied", inverted_query(csv_read))
        finally:
            shutil.rmtree(folder)
        self.assertEqual(found["differences"], [])
        self.assertEqual(found["engines"], {"step-1-engine": DATES, "step-2a-engine": DATES[:1], "step-3-engine": DATES}, "December 14's step 2a file holds need and supply figures only; step 3 works its lead time and short today without a horizon")


def found_name(key):
    return [row["Name"] for row in csv_files.read(SUPPLIED, dataset_cache.load_folder())["SC_Data.Supplier"] if row["ID"] == key][0]


if __name__ == "__main__":
    unittest.main()
