"""Tier 1: the two dataset readers, on data/supplied/'s manifest with the CSV files of the host cache (python3 -I ci/dataset.py fetch),
and on a fake query."""
import json
import os
import re
import shutil
import tempfile
import unittest

from ocudocket_io import csv_files, manifest, tables
from tests import dataset_cache
from tests.fake_instance import inverted_query

SUPPLIED = dataset_cache.SUPPLIED


class CsvReaderTest(unittest.TestCase):
    def test_17_tables_in_manifest_order_at_the_manifests_counts(self):
        listed = manifest.load(SUPPLIED)["files"]
        read = csv_files.read(SUPPLIED, dataset_cache.load_folder())
        self.assertEqual(len(listed), 17)
        self.assertEqual(list(read), [entry["table"] for entry in listed])
        for entry in listed:
            rows = read[entry["table"]]
            self.assertEqual(len(rows), entry["rows"], entry["table"])
            self.assertTrue(all(isinstance(row, dict) for row in rows))
        self.assertEqual(sum(len(rows) for rows in read.values()), 30938)

    def test_values_are_text_and_line_endings_do_not_leak(self):
        carriers = csv_files.read(SUPPLIED, dataset_cache.load_folder())["SC_Data.Carrier"]
        for row in carriers:
            for key, value in row.items():
                self.assertIsInstance(value, str)
                self.assertNotIn("\r", key + value)

    def test_the_files_folder_defaults_to_the_manifests_folder_and_is_used_when_given(self):
        folder = tempfile.mkdtemp(prefix="ocd-readers-")
        other = tempfile.mkdtemp(prefix="ocd-readers-")
        try:
            entry = {"file": "a.csv", "table": "SC_Data.A", "rows": 1, "loader": "LoadData"}
            with open(os.path.join(folder, "manifest.json"), "w", encoding="utf-8") as handle:
                json.dump({"files": [entry]}, handle)
            with open(os.path.join(folder, "a.csv"), "w", encoding="utf-8", newline="") as handle:
                handle.write("h\r\nbeside\r\n")
            with open(os.path.join(other, "a.csv"), "w", encoding="utf-8", newline="") as handle:
                handle.write("h\r\nelsewhere\r\n")
            self.assertEqual(csv_files.read(folder), {"SC_Data.A": [{"h": "beside"}]})
            self.assertEqual(csv_files.read(folder, other), {"SC_Data.A": [{"h": "elsewhere"}]})
        finally:
            shutil.rmtree(folder)
            shutil.rmtree(other)

    def test_a_missing_manifest_names_the_folder(self):
        folder = tempfile.mkdtemp(prefix="ocd-readers-")
        try:
            with self.assertRaises(manifest.ManifestError) as caught:
                csv_files.read(folder)
            self.assertIn(folder, str(caught.exception))
        finally:
            shutil.rmtree(folder)

    def test_a_manifest_with_a_table_outside_the_product_schema_is_refused(self):
        folder = tempfile.mkdtemp(prefix="ocd-readers-")
        try:
            entry = {"file": "a.csv", "table": "Other.Table", "rows": 0, "loader": "LoadData"}
            with open(os.path.join(folder, "manifest.json"), "w", encoding="utf-8") as handle:
                json.dump({"files": [entry]}, handle)
            with self.assertRaises(manifest.ManifestError):
                manifest.load(folder)
        finally:
            shutil.rmtree(folder)

    def test_every_manifest_entry_case_gives_its_usable_value(self):
        """The one table of cases that OcuDocket.Test.Product.DatasetTest runs through Dataset.IsEntry, read from the class source."""
        path = os.path.join(dataset_cache.ROOT, "src", "OcuDocket", "Test", "Product", "DatasetTest.cls")
        with open(path, encoding="utf-8") as handle:
            source = handle.read()
        block = re.search(r"^XData ManifestEntryCases \[ MimeType = application/json \]\n\{\n(.*?)\n\}$", source, re.DOTALL | re.MULTILINE)
        self.assertIsNotNone(block, "the class holds the XData block ManifestEntryCases")
        cases = json.loads(block.group(1))
        self.assertGreater(len(cases), 20)
        self.assertEqual({case["usable"] for case in cases}, {True, False}, "the table has usable and unusable cases")
        for case in cases:
            self.assertIs(manifest.is_entry(case["entry"]), case["usable"], case["case"])


class TablesReaderTest(unittest.TestCase):
    def test_the_same_structure_as_the_csv_reader(self):
        listed = manifest.load(SUPPLIED)
        csv_read = csv_files.read(SUPPLIED, dataset_cache.load_folder())
        statements = []
        read = tables.read(listed, inverted_query(csv_read, statements))
        self.assertEqual(list(read), list(csv_read))
        self.assertEqual({t: len(rows) for t, rows in read.items()}, {t: len(rows) for t, rows in csv_read.items()})
        self.assertEqual(
            statements,
            [
                "SELECT %s FROM %s" % (", ".join(tables.COLUMNS[entry["table"]]), entry["table"])
                if entry["table"] in tables.COLUMNS
                else "SELECT * FROM " + entry["table"]
                for entry in listed["files"]
            ],
        )

    def test_a_mapped_table_comes_back_under_the_csv_headers_with_null_as_empty(self):
        seen = []

        def query(sql):
            seen.append(sql)
            return [{"uid": "a", "supplierId": "SUP-1", "status": None, "actualShipDate": "2026-12-01 09:00:00", "actualTimeOfArrival": None,
                     "requestedTimeOfArrival": "2026-12-02 09:00:00", "ocuChasedTime": None}]

        read = tables.read({"files": [{"table": "SC_Data.SupplyShipment"}]}, query)
        self.assertEqual(seen, ["SELECT uid, supplierId, status, actualShipDate, actualTimeOfArrival, requestedTimeOfArrival, ocuChasedTime FROM SC_Data.SupplyShipment"])
        self.assertEqual(
            read,
            {"SC_Data.SupplyShipment": [{"ID": "a", "SupplierId": "SUP-1", "Status": "", "ShipDate": "2026-12-01 09:00:00",
                                         "DeliveryDate": "", "RequestedDeliveryDate": "2026-12-02 09:00:00", "ChasedTime": ""}]},
        )

    def test_an_unmapped_table_is_read_whole_as_it_was(self):
        seen = []

        def query(sql):
            seen.append(sql)
            return [{"uid": "c", "name": None}]

        self.assertEqual(tables.read({"files": [{"table": "SC_Data.Carrier"}]}, query), {"SC_Data.Carrier": [{"uid": "c", "name": None}]})
        self.assertEqual(seen, ["SELECT * FROM SC_Data.Carrier"])

    def test_the_map_names_only_tables_of_the_manifest_and_one_uid_each(self):
        listed = {entry["table"] for entry in manifest.load(SUPPLIED)["files"]}
        for table, columns in tables.COLUMNS.items():
            self.assertIn(table, listed)
            self.assertEqual(list(columns.values()).count(columns["uid"]), 1, table)
            self.assertEqual(len(set(columns.values())), len(columns), table)

    def test_the_map_is_the_one_measured_on_an_instance(self):
        self.assertEqual(
            tables.COLUMNS,
            {
                "SC_Data.ProductInventory": {"uid": "id", "productId": "ProductId", "quantity": "Quantity", "expirationDate": "ExpirationDate"},
                "SC_Data.PurchaseOrder": {
                    "uid": "ID",
                    "orderStatus": "Status",
                    "orderPlacedDate": "PlacedDate",
                    "requestedDeliveryDate": "RequestedDeliveryDate",
                    "supplierId": "SupplierId",
                    "requestedShipDate": "RequestShipDate",
                },
                "SC_Data.PurchaseOrderLine": {
                    "uid": "ID",
                    "purchaseOrderId": "OrderId",
                    "productId": "ProductId",
                    "quantity": "Quantity",
                    "value": "Value",
                    "status": "Status",
                    "requestedShipDate": "RequestShipDate",
                    "requestedDeliveryDate": "RequestedDeliveryDate",
                },
                "SC_Data.Supplier": {"uid": "ID", "name": "Name"},
                "SC_Data.Product": {"uid": "ID", "name": "Name", "productCategory": "Category"},
                "SC_Data.SupplyShipment": {
                    "uid": "ID",
                    "supplierId": "SupplierId",
                    "status": "Status",
                    "actualShipDate": "ShipDate",
                    "actualTimeOfArrival": "DeliveryDate",
                    "requestedTimeOfArrival": "RequestedDeliveryDate",
                    "ocuChasedTime": "ChasedTime",
                },
                "SC_Data.SalesOrder": {"uid": "ID", "orderStatus": "Status", "requestedShipDate": "RequestShipDate", "customerId": "CustomerId"},
                "SC_Data.Customer": {"uid": "ID", "name": "Name"},
                "SC_Data.SalesOrderLine": {"uid": "ID", "salesOrderId": "OrderId", "productId": "ProductId", "quantity": "Quantity", "value": "Value"},
                "SC_Data.SalesShipmentLine": {"uid": "ID", "salesOrderLineId": "OrderLineId", "quantityShipped": "Quantity"},
                "SC_Data.SupplyShipmentLine": {
                    "uid": "ID",
                    "supplyShipmentId": "ShipmentId",
                    "purchaseOrderLineId": "OrderLineId",
                    "productId": "ProductId",
                    "quantityShipped": "Quantity",
                },
                "SC_Data.SalesShipment": {"uid": "ID", "actualShipDate": "ShipDate", "actualTimeOfArrival": "DeliveryDate"},
                "SC_Data.DemandPlan": {"uid": "ID", "productId": "Product", "startDate": "StartDate", "timeFrameDays": "PeriodLength", "quantity": "Quantity"},
                "SC_Data.BOM": {"uid": "bomid", "productId": "ProductId", "itemId": "ItemId", "quantity": "Quantity", "isAlternate": "IsAlternate"},
            },
        )

    def test_a_table_name_outside_the_pattern_is_refused_before_any_statement_runs(self):
        ran = []
        for bad in ("SC_Data.Carrier; DROP TABLE x", "SC_Data.", "Other.Carrier", "SC_Data.1Car", "SC_Data.Car_1", "SC_Data.Carrier\n"):
            with self.assertRaises(ValueError):
                tables.read({"files": [{"table": "SC_Data.Carrier"}, {"table": bad}]}, lambda sql: ran.append(sql) or [])
        self.assertEqual(ran, [])


if __name__ == "__main__":
    unittest.main()
