"""Tier 1: the soft goods adapter (ocudocket_io.soft_goods.block) on probe engine packages and a table reader that records the tables
it is asked for."""
import json
import os
import sys
import unittest

from ocudocket import plugins
from ocudocket_io import soft_goods as adapter
from tests.test_plugins import ProbePackages

TABLES = ("SC_Data.ProductInventory", "SC_Data.PurchaseOrderLine", "SC_Data.Product")
MANIFEST_TABLES = TABLES + ("SC_Data.Supplier", "SC_Data.SalesOrder")
STEPS = ["0", "1", "soft-goods"]
CONTEXT = {"asOf": "2026-12-11", "settings": {"soft-goods-categories": "Cookies,Candy"}}
PROBE = 'STEP = "soft-goods"\nTABLES = %r\n\n\ndef soft_goods(tables, context):\n%s\n'
ANSWER = '    return {"asOf": context["asOf"], "tables": sorted(tables), "rows": {t: len(r) for t, r in tables.items()}}'


class Reader:
    """A table reader that records each table it is asked for."""

    def __init__(self):
        self.asked = []

    def __call__(self, table):
        self.asked.append(table)
        return []


class BlockTest(ProbePackages):
    def setUp(self):
        super().setUp()
        self.reader = Reader()
        manifest = {
            "name": "probe",
            "snapshotDate": "2026-12-11",
            "horizon": 30,
            "source": {},
            "files": [{"file": "%d.csv" % index, "table": table, "rows": 0, "loader": "LoadData"} for index, table in enumerate(MANIFEST_TABLES)],
        }
        self.dataset = os.path.join(self.folder, "dataset")
        os.makedirs(self.dataset)
        with open(os.path.join(self.dataset, "manifest.json"), "w", encoding="utf-8") as handle:
            json.dump(manifest, handle)

    def module(self, name, body=ANSWER, tables=TABLES, step="soft-goods"):
        text = PROBE % (tables, body)
        self.write(None, name, text.replace('STEP = "soft-goods"', 'STEP = "%s"' % step))

    def block(self, steps=STEPS, context=CONTEXT):
        return adapter.block(self.dataset, steps, context, self.reader, self.package)

    def test_step_off_reads_no_table_and_imports_no_module(self):
        marker = os.path.join(self.folder, "imported.txt")
        self.write(None, "goods", 'STEP = "soft-goods"\nopen(%r, "w").close()\nTABLES = ()\n\n\ndef soft_goods(tables, context):\n    return {}\n' % marker)
        for steps in (["0", "1"], []):
            self.assertIsNone(self.block(steps))
        self.assertEqual(self.reader.asked, [])
        self.assertFalse(os.path.exists(marker), "the module was imported with its step off")
        self.assertNotIn("%s.goods" % self.package, sys.modules)

    def test_the_real_adapter_with_the_step_off_never_imports_the_real_module(self):
        sys.modules.pop("ocudocket.engine.soft_goods", None)
        self.assertIsNone(adapter.block(self.dataset, ["0", "1"], CONTEXT, self.reader))
        self.assertEqual(self.reader.asked, [])
        self.assertNotIn("ocudocket.engine.soft_goods", sys.modules)

    def test_no_module_of_the_step_gives_none_and_reads_no_table(self):
        self.module("other", step="1")
        self.write(None, "plain", "X = 1\n")
        self.assertIsNone(self.block())
        self.assertEqual(self.reader.asked, [])

    def test_one_module_reads_only_its_tables_and_answers_the_hooks_result(self):
        self.module("goods")
        self.module("other", step="1", body='    raise RuntimeError("not asked")')
        found = self.block()
        self.assertEqual(sorted(self.reader.asked), sorted(TABLES))
        self.assertEqual(found, {"asOf": "2026-12-11", "tables": sorted(TABLES), "rows": {table: 0 for table in TABLES}})
        from ocudocket.warnings import storm_warning

        self.assertEqual(found, storm_warning.soft_goods({table: [] for table in TABLES}, CONTEXT, STEPS, self.package))

    def test_a_table_the_manifest_lacks_is_refused_naming_it(self):
        self.module("goods", tables=TABLES + ("SC_Data.Nothing",))
        with self.assertRaises(ValueError) as caught:
            self.block()
        self.assertIn("SC_Data.Nothing", str(caught.exception))
        self.assertEqual(self.reader.asked, [])

    def test_two_modules_raise_a_plug_in_error_naming_both_before_any_table_is_read(self):
        self.module("one")
        self.module("two")
        with self.assertRaises(plugins.PluginError) as caught:
            self.block()
        self.assertIn("%s.one" % self.package, str(caught.exception))
        self.assertIn("%s.two" % self.package, str(caught.exception))
        self.assertEqual(self.reader.asked, [])

    def test_two_modules_with_the_step_off_raise_nothing(self):
        self.module("one")
        self.module("two")
        self.assertIsNone(self.block(["0", "1"]))

    def test_an_engine_that_refuses_the_data_gives_none(self):
        self.module("goods", body='    raise ValueError("the part P has two prices")')
        self.assertIsNone(self.block())
        self.assertEqual(sorted(self.reader.asked), sorted(TABLES))

    def test_the_real_module_refusing_a_part_with_two_prices_gives_none_and_a_good_dataset_gives_the_figure(self):
        rows = {
            "SC_Data.ProductInventory": [{"uid": "l1", "productId": "P1", "quantity": "4", "expirationDate": "2027-03-01"}],
            "SC_Data.PurchaseOrderLine": [
                {"uid": "o1", "purchaseOrderId": "x", "productId": "P1", "quantity": "1", "value": "2", "status": None, "requestedShipDate": None, "requestedDeliveryDate": None},
                {"uid": "o2", "purchaseOrderId": "x", "productId": "P1", "quantity": "1", "value": "3", "status": None, "requestedShipDate": None, "requestedDeliveryDate": None},
            ],
            "SC_Data.Product": [{"uid": "P1", "name": "n", "productCategory": "Cookies"}],
        }
        answer = adapter.block(self.dataset, STEPS, CONTEXT, rows.__getitem__)
        self.assertIsNone(answer)
        rows["SC_Data.PurchaseOrderLine"].pop()
        answer = adapter.block(self.dataset, STEPS, CONTEXT, rows.__getitem__)
        self.assertEqual(answer["units"], 4)
        self.assertEqual([g["name"] for g in answer["groups"]], ["Cookies", "Candy"])


if __name__ == "__main__":
    unittest.main()
