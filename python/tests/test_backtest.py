"""Tier 1: the back-test tool (python/ocudocket_tools/backtest.py). It pins the measure over the supplied dataset against the
figures of expected/supplied/<snapshot date>/backtest.json (read through ocudocket_io.expected), the measure's edge cases on small
tables, the tool's contract (STEP, the arguments of main, a plain result, standard library and ocudocket_io imports only) and that
no figure value is written in the story's own files. Needs the host cache of the supplied dataset (ci/dataset.py fetch)."""
import ast
import json
import os
import tempfile
import unittest

from ocudocket.plain import to_plain
from ocudocket_io import expected, manifest
from ocudocket_tools import backtest
from tests import dataset_cache

ROOT = dataset_cache.ROOT
TOOL_FILE = os.path.join(ROOT, "python", "ocudocket_tools", "backtest.py")
TABLE = "SC_Data.SupplyShipment"
STORY_FILES = (
    "python/ocudocket_tools/backtest.py",
    "src/OcuDocket/Ops/Backtest.cls",
    "src/OcuDocket/Test/Ops/BacktestTest.cls",
    "src/OcuDocket/Test/Ops/FigureGateTest.cls",
    "ci/tier2/backtest.test.sh",
    "ci/readme.py",
    "python/tests/test_backtest.py",
    "python/tests/test_readme_backtest.py",
)


def figures():
    """The figures of the back-test's expected file for the supplied dataset's snapshot date."""
    as_of = manifest.load(dataset_cache.SUPPLIED)["snapshotDate"]
    found = expected.read(os.path.join(ROOT, "expected"), "supplied", as_of, ["backtest"])
    assert len(found) == 1, "expected/supplied/%s/backtest.json does not exist" % as_of
    return found[0]["figures"]


def row(uid, ship, eta, delivered, requested):
    return {"ID": uid, "ShipDate": ship, "ETA": eta, "DeliveryDate": delivered, "RequestedDeliveryDate": requested}


def errors(result):
    return [estimate["error"] for estimate in result["estimates"]]


class Supplied(unittest.TestCase):
    def test_the_supplied_dataset_gives_the_count_and_the_three_errors_of_the_expected_file(self):
        wanted = figures()
        result = backtest.main([dataset_cache.SUPPLIED, dataset_cache.load_folder()])
        self.assertEqual(result["shipments"], wanted["backtest.delivered"])
        self.assertEqual([estimate["figure"] for estimate in result["estimates"]], [name for name in wanted if name != "backtest.delivered"])
        for estimate in result["estimates"]:
            self.assertEqual(estimate["error"], wanted[estimate["figure"]], estimate["figure"])
        self.assertEqual([estimate["label"] for estimate in result["estimates"]], ["Ship date plus 3 days", "ETA field", "Requested delivery date"])

    def test_the_result_is_plain_data_with_no_float(self):
        result = backtest.main([dataset_cache.SUPPLIED, dataset_cache.load_folder()])
        self.assertEqual(to_plain(result, "x"), result)
        self.assertIsInstance(result["shipments"], int)
        for estimate in result["estimates"]:
            self.assertIsInstance(estimate["error"], str)


class Measure(unittest.TestCase):
    def test_a_shipment_with_no_delivery_date_is_left_out_of_the_count_and_the_means(self):
        rows = [
            row("a", "2026-01-01 09:00:00", "2026-01-05 09:00:00", "2026-01-05 09:00:00", "2026-01-05 09:00:00"),
            row("b", "2026-01-01 09:00:00", "", "", ""),
            row("c", "not-a-date", "", "", "x"),
        ]
        result = backtest.measure({TABLE: rows})
        self.assertEqual(result["shipments"], 1)
        self.assertEqual(errors(result), ["1.00", "0.00", "0.00"])

    def test_the_comparison_is_by_date_part_whatever_the_time_of_day(self):
        late = row("a", "2026-01-04T01:00:00", "2026-01-06T23:30:00", "2026-01-07T23:00:00", "2026-01-08T00:30")
        self.assertEqual(errors(backtest.measure({TABLE: [late]})), ["0.00", "1.00", "1.00"])

    def test_the_ship_date_estimate_has_no_as_of_clamp(self):
        old = row("a", "2001-02-03 09:00:00", "2001-02-06 09:00:00", "2001-02-06 09:00:00", "2001-02-06 09:00:00")
        self.assertEqual(errors(backtest.measure({TABLE: [old]})), ["0.00", "0.00", "0.00"])

    def test_the_ship_date_estimate_crosses_a_month_and_a_year(self):
        edge = row("a", "2026-12-30 09:00:00", "2027-01-02 09:00:00", "2027-01-02 09:00:00", "2027-01-02 09:00:00")
        self.assertEqual(errors(backtest.measure({TABLE: [edge]})), ["0.00", "0.00", "0.00"])

    def test_a_mean_that_ends_on_a_half_of_a_hundredth_rounds_up(self):
        same = row("x", "2026-01-01", "2026-01-04", "2026-01-04", "2026-01-04")
        off = row("y", "2026-01-01", "2026-01-04", "2026-01-05", "2026-01-04")
        result = backtest.measure({TABLE: [off] + [same] * 7})
        self.assertEqual(result["shipments"], 8)
        self.assertEqual(errors(result)[0], "0.13")
        self.assertEqual(errors(result)[1], "0.13")

    def test_the_error_is_the_absolute_difference(self):
        early = row("a", "2026-01-10", "2026-01-12", "2026-01-11", "2026-01-20")
        self.assertEqual(errors(backtest.measure({TABLE: [early]})), ["2.00", "1.00", "9.00"])

    def test_a_delivered_shipment_with_a_date_missing_names_the_shipment_and_the_column(self):
        complete = ["2026-01-01", "2026-01-04", "2026-01-04", "2026-01-04"]
        for index, column in ((0, "ShipDate"), (1, "ETA"), (3, "RequestedDeliveryDate")):
            dates = list(complete)
            dates[index] = ""
            ship, eta, delivered, requested = dates
            with self.subTest(column=column):
                self.assertRaisesRegex(ValueError, "shipment s-1 has no %s" % column, backtest.measure, {TABLE: [row("s-1", ship, eta, delivered, requested)]})

    def test_a_date_that_is_not_a_date_names_the_shipment_and_the_column(self):
        for text in ("not-a-date", "2026-13-45", "20260101"):
            with self.subTest(text=text):
                self.assertRaisesRegex(
                    ValueError, "shipment s-2 has an unreadable DeliveryDate", backtest.measure, {TABLE: [row("s-2", "2026-01-01", "2026-01-04", text, "2026-01-04")]}
                )
        self.assertRaisesRegex(ValueError, "shipment s-3 has an unreadable ETA", backtest.measure, {TABLE: [row("s-3", "2026-01-01", "soon", "2026-01-04", "2026-01-04")]})

    def test_no_delivered_shipment_is_an_error(self):
        self.assertRaisesRegex(ValueError, "no delivered shipment", backtest.measure, {TABLE: [row("a", "2026-01-01", "2026-01-04", "", "2026-01-04")]})
        self.assertRaisesRegex(ValueError, "no delivered shipment", backtest.measure, {TABLE: []})

    def test_a_dataset_without_the_shipment_table_is_an_error(self):
        self.assertRaisesRegex(ValueError, "no table " + TABLE, backtest.measure, {})


class Main(unittest.TestCase):
    def test_main_takes_exactly_two_strings(self):
        for args in ([], ["a"], ["a", "b", "c"], "ab", None, [1, 2], ["a", None], ("a", 1)):
            with self.subTest(args=args):
                self.assertRaisesRegex(ValueError, "exactly two arguments", backtest.main, args)

    def test_main_reads_the_files_folder_through_the_manifest_of_the_dataset_folder(self):
        with tempfile.TemporaryDirectory() as dataset, tempfile.TemporaryDirectory() as files:
            entry = {"file": "supplyShipments.csv", "table": TABLE, "rows": 1, "loader": "LoadData"}
            with open(os.path.join(dataset, "manifest.json"), "w", encoding="utf-8") as handle:
                json.dump({"name": "t", "snapshotDate": "2026-12-11", "horizon": 1, "source": {}, "files": [entry]}, handle)
            with open(os.path.join(files, "supplyShipments.csv"), "w", encoding="utf-8", newline="") as handle:
                handle.write("ID,ShipDate,ETA,DeliveryDate,RequestedDeliveryDate\r\ns-1,2026-01-01 09:00:00,2026-01-05 09:00:00,2026-01-06 09:00:00,2026-01-04 09:00:00\r\n")
            result = backtest.main([dataset, files])
        self.assertEqual(result["shipments"], 1)
        self.assertEqual(errors(result), ["2.00", "1.00", "2.00"])

    def test_the_module_names_its_step_as_a_string_literal(self):
        self.assertEqual(backtest.STEP, "back-test")
        with open(TOOL_FILE, encoding="utf-8") as handle:
            tree = ast.parse(handle.read())
        steps = [node.value for node in tree.body if isinstance(node, ast.Assign) and [t.id for t in node.targets if isinstance(t, ast.Name)] == ["STEP"]]
        self.assertEqual(len(steps), 1)
        self.assertIsInstance(steps[0], ast.Constant)


class Source(unittest.TestCase):
    def test_the_tool_imports_only_the_standard_library_and_ocudocket_io(self):
        with open(TOOL_FILE, encoding="utf-8") as handle:
            tree = ast.parse(handle.read())
        names = set()
        for node in ast.walk(tree):
            if isinstance(node, ast.Import):
                names |= {alias.name.split(".")[0] for alias in node.names}
            elif isinstance(node, ast.ImportFrom):
                self.assertEqual(node.level, 0)
                names.add(node.module.split(".")[0])
        self.assertEqual(sorted(names), ["datetime", "decimal", "ocudocket_io", "re"])

    def test_the_tool_reads_no_clock(self):
        """AD-3: the ship date plus 3 days uses dataset dates only; no call reads the time of day or the current date."""
        with open(TOOL_FILE, encoding="utf-8") as handle:
            tree = ast.parse(handle.read())
        clocks = {"today", "now", "utcnow", "time", "monotonic", "perf_counter", "fromtimestamp", "utcfromtimestamp", "ctime", "localtime", "gmtime"}
        called = sorted({node.func.attr if isinstance(node.func, ast.Attribute) else node.func.id for node in ast.walk(tree) if isinstance(node, ast.Call) and isinstance(node.func, (ast.Attribute, ast.Name))} & clocks)
        self.assertEqual(called, [])

    def test_no_file_of_the_story_states_a_figure_value(self):
        wanted = figures()
        values = set()
        for value in wanted.values():
            values.add(str(value))
            if isinstance(value, int):
                values.add("{:,}".format(value))
        self.assertGreaterEqual(len(values), 4)
        for relative in STORY_FILES:
            path = os.path.join(ROOT, relative)
            self.assertTrue(os.path.isfile(path), relative)
            with open(path, encoding="utf-8") as handle:
                text = handle.read()
            for value in sorted(values):
                self.assertNotIn(value, text, "%s states the figure %s" % (relative, value))


if __name__ == "__main__":
    unittest.main()
