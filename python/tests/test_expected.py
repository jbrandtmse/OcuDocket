"""Tier 1: the reference figures. Reading the files of the loaded plug-ins only, the comparison through the plug-ins' figures
functions on a fake query, and the plain texts of the failures. Every test builds its folders in a temporary folder."""
import json
import os
import shutil
import tempfile
import unittest

from ocudocket import plugins
from ocudocket.engine import figures as engine_figures
from ocudocket.engine import stock
from ocudocket_io import csv_files, expected, manifest
from tests import dataset_cache
from tests.fake_instance import inverted_query
from tests.test_plugins import GOOD, ProbePackages

MANIFEST = {
    "name": "probe",
    "snapshotDate": "2026-12-11",
    "files": [
        {"file": "a.csv", "table": "SC_Data.Carrier", "rows": 3, "loader": "LoadData"},
        {"file": "b.csv", "table": "SC_Data.Other", "rows": 1, "loader": "LoadData"},
    ],
}
FIGURES = (
    GOOD % ("0", "zz-figures")
    + "\n\ndef figures(tables, context):\n"
    + "    return {'carrier-rows': len(tables['SC_Data.Carrier']), 'minimum-days': context['settings']['minimum-days'], 'as-of': context['asOf']}\n"
)
CONTEXT = {"dataset": "probe", "asOf": "2026-12-11", "horizon": "", "settings": {"minimum-days": "21"}}


def fake_query(statements=None):
    def query(sql):
        if statements is not None:
            statements.append(sql)
        return [{"id": str(i)} for i in range(3 if sql.endswith("Carrier") else 1)]

    return query


class ExpectedFolder(ProbePackages):
    def setUp(self):
        super().setUp()
        self.expected = tempfile.mkdtemp(prefix="ocd-expected-")
        self.dataset = tempfile.mkdtemp(prefix="ocd-dataset-")
        with open(os.path.join(self.dataset, "manifest.json"), "w", encoding="utf-8") as handle:
            json.dump(MANIFEST, handle)

    def tearDown(self):
        shutil.rmtree(self.expected)
        shutil.rmtree(self.dataset)
        super().tearDown()

    def put(self, owner, text, as_of="2026-12-11", dataset="probe"):
        folder = os.path.join(self.expected, dataset, as_of)
        os.makedirs(folder, exist_ok=True)
        with open(os.path.join(folder, owner + ".json"), "w", encoding="utf-8") as handle:
            handle.write(text if isinstance(text, str) else json.dumps(text))

    def read(self, owners):
        return expected.read(self.expected, "probe", "2026-12-11", owners)

    def compare(self, listed, query=None):
        return expected.compare(self.expected, self.dataset, "probe", "2026-12-11", listed, CONTEXT, query or fake_query(), self.groups)

    def item(self, name="zz_figures", group="kinds", step="0"):
        return {"group": group, "id": name.replace("_", "-"), "step": step}


class ReadTest(ExpectedFolder):
    def test_only_the_files_of_the_owners_asked_for_are_read_in_owner_then_file_order(self):
        self.put("b-two", '{"figures": {"z": 1, "a": "x"}}')
        self.put("a-one", '{"figures": {"m": 2}}')
        self.put("nobody", "not json at all")
        self.put("a-one", "not json at all", as_of="2026-12-14")
        self.assertEqual(
            self.read(["b-two", "a-one", "absent"]),
            [
                {"owner": "a-one", "file": "expected/probe/2026-12-11/a-one.json", "figures": {"m": 2}},
                {"owner": "b-two", "file": "expected/probe/2026-12-11/b-two.json", "figures": {"z": 1, "a": "x"}},
            ],
        )
        self.assertEqual(list(self.read(["b-two"])[0]["figures"]), ["z", "a"])

    def test_every_id_the_scan_lists_is_an_owner_that_read_accepts(self):
        for module in ("a", "a_b", "a2_b3", "zz_probe", "n9"):
            self.write("kinds", module, GOOD % ("0", module.replace("_", "-")))
        listed = plugins.scan(["0"], self.groups)
        self.assertEqual(len(listed), 5)
        self.assertEqual(self.read([item["id"] for item in listed]), [])

    def test_a_module_name_that_the_scan_lists_is_an_owner_and_one_it_refuses_is_never_listed(self):
        """A name that gives no plug-in id (a doubled or trailing underscore, a capital) is refused by the scan, so no id the scan
        lists is one that read refuses."""
        for module in ("zz__x", "zz_", "Zz"):
            with self.subTest(module=module):
                self.write("kinds", module, GOOD % ("0", module.replace("_", "-")))
                try:
                    listed = plugins.scan(["0"], self.groups)
                except plugins.PluginError as error:
                    self.assertIn(module, str(error))
                    listed = []
                finally:
                    os.remove(os.path.join(self.folder, self.package, "kinds", module + ".py"))
                self.assertEqual(self.read([item["id"] for item in listed]), [])

    def test_an_owner_that_is_not_a_plug_in_id_is_refused(self):
        for owner in ("zz--x", "zz-", "Zz", "a.b", "-a"):
            with self.subTest(owner=owner):
                with self.assertRaises(expected.ExpectedError):
                    self.read([owner])

    def test_an_owner_with_no_file_and_no_owner_give_nothing(self):
        self.assertEqual(self.read(["a-one"]), [])
        self.assertEqual(self.read([]), [])

    def assertUnreadable(self, text, *phrases):
        self.put("zz-figures", text)
        with self.assertRaises(expected.ExpectedError) as caught:
            self.read(["zz-figures"])
        self.assertIn("expected/probe/2026-12-11/zz-figures.json", str(caught.exception))
        for phrase in phrases:
            self.assertIn(phrase, str(caught.exception))

    def test_bad_json_is_unreadable_and_names_the_file(self):
        self.assertUnreadable("{", "not valid JSON")

    def test_a_float_is_unreadable(self):
        self.assertUnreadable('{"figures": {"x": 1.5}}', "not valid JSON")
        self.assertUnreadable('{"figures": {"x": 1e3}}', "not valid JSON")

    def test_an_unknown_top_level_key_is_unreadable(self):
        self.assertUnreadable('{"figures": {"x": 1}, "notes": "a"}', '"figures"')
        self.assertUnreadable('{"other": {"x": 1}}', '"figures"')

    def test_a_number_that_is_not_a_figure_is_unreadable(self):
        self.assertUnreadable('{"figures": {"x": NaN}}', "not valid JSON", "NaN")
        self.assertUnreadable('{"figures": {"x": Infinity}}', "not valid JSON", "Infinity")
        self.assertUnreadable('{"figures": {"x": -Infinity}}', "not valid JSON")

    def test_bytes_that_are_not_text_are_unreadable_and_name_the_file(self):
        folder = os.path.join(self.expected, "probe", "2026-12-11")
        os.makedirs(folder)
        with open(os.path.join(folder, "zz-figures.json"), "wb") as handle:
            handle.write(b'{"figures": {"x": "\xff\xfe"}}')
        with self.assertRaises(expected.ExpectedError) as caught:
            self.read(["zz-figures"])
        self.assertIn("expected/probe/2026-12-11/zz-figures.json", str(caught.exception))

    def test_a_file_that_cannot_be_opened_is_unreadable_and_names_the_file(self):
        os.makedirs(os.path.join(self.expected, "probe", "2026-12-11", "zz-figures.json"))
        with self.assertRaises(expected.ExpectedError) as caught:
            self.read(["zz-figures"])
        self.assertIn("expected/probe/2026-12-11/zz-figures.json cannot be opened", str(caught.exception))

    def test_an_owner_named_twice_is_read_once(self):
        self.put("a-one", '{"figures": {"m": 2}}')
        self.assertEqual([entry["owner"] for entry in self.read(["a-one", "a-one"])], ["a-one"])

    def test_an_empty_or_malformed_figures_is_unreadable(self):
        self.assertUnreadable('{"figures": {}}', "empty")
        self.assertUnreadable('{"figures": [1]}', "empty or malformed")
        self.assertUnreadable("[]", '"figures"')

    def test_a_bad_name_a_bad_value_and_a_repeated_name_are_unreadable(self):
        self.assertUnreadable('{"figures": {"Bad": 1}}', "Bad")
        self.assertUnreadable('{"figures": {"x": true}}', "the figure x a value")
        self.assertUnreadable('{"figures": {"x": null}}', "the figure x a value")
        self.assertUnreadable('{"figures": {"x": {"y": 1}}}', "the figure x a value")
        self.assertUnreadable('{"figures": {"x": 1, "x": 2}}', "repeated")

    def test_a_dataset_or_date_that_is_a_path_is_refused_before_a_file_is_opened(self):
        with self.assertRaises(expected.ExpectedError):
            expected.read(self.expected, "../x", "2026-12-11", ["a"])
        with self.assertRaises(expected.ExpectedError):
            expected.read(self.expected, "probe", "2026-12-11/..", ["a"])
        with self.assertRaises(expected.ExpectedError):
            expected.read(self.expected, "probe", "2026-12-11", ["../a"])


class SameTest(unittest.TestCase):
    def test_numbers_compare_by_decimal_and_the_rest_exactly(self):
        self.assertTrue(expected.same(21, "21"))
        self.assertTrue(expected.same("21.50", "21.5"))
        self.assertTrue(expected.same("2026-12-11", "2026-12-11"))
        self.assertFalse(expected.same("22", 21))
        self.assertFalse(expected.same("2026-12-11", "2026-12-12"))
        self.assertFalse(expected.same("21", None))
        self.assertFalse(expected.same("21", "twenty-one"))
        self.assertFalse(expected.same("+5", 5), "only a plain number is compared as a decimal")
        self.assertFalse(expected.same("1e1", 10), "and an exponent is not a plain number")
        self.assertFalse(expected.same("21", "21 "), "a string that is not a plain number is exact, spaces included")
        self.assertFalse(expected.same(3, "three"))
        self.assertFalse(expected.same(None, None), "nothing worked out is never a match")


class CompareTest(ExpectedFolder):
    def test_every_figure_matches_and_is_reported_in_file_order(self):
        self.write("kinds", "zz_figures", FIGURES)
        self.put("zz-figures", '{"figures": {"carrier-rows": 3, "minimum-days": "21", "as-of": "2026-12-11"}}')
        result = self.compare([self.item()])
        self.assertIsNone(result["difference"])
        self.assertEqual(
            [(entry["figure"], entry["value"]) for entry in result["compared"]],
            [("zz-figures/carrier-rows", 3), ("zz-figures/minimum-days", "21"), ("zz-figures/as-of", "2026-12-11")],
        )
        self.assertEqual({entry["file"] for entry in result["compared"]}, {"expected/probe/2026-12-11/zz-figures.json"})

    def test_owners_are_compared_in_owner_order_whatever_the_order_listed(self):
        body = GOOD + "\n\ndef figures(tables, context):\n    return %s\n"
        self.write("kinds", "zz_b", body % ("0", "zz-b", "{'one': 1, 'two': 2}"))
        self.write("jobs", "zz_a", body % ("0", "zz-a", "{'one': 1}"))
        self.put("zz-a", '{"figures": {"one": 1}}')
        self.put("zz-b", '{"figures": {"one": 1, "two": 3}}')
        result = self.compare([self.item("zz_b"), self.item("zz_a", "jobs")])
        self.assertEqual([entry["figure"] for entry in result["compared"]], ["zz-a/one", "zz-b/one"])
        self.assertEqual(result["difference"]["figure"], "zz-b/two")
        self.assertEqual((result["difference"]["expected"], result["difference"]["worked"]), (3, 2))
        self.assertEqual(result["difference"]["file"], "expected/probe/2026-12-11/zz-b.json")

    def test_the_first_owner_to_differ_hides_the_figures_of_the_next(self):
        body = GOOD + "\n\ndef figures(tables, context):\n    return {'one': 1}\n"
        self.write("kinds", "zz_a", body % ("0", "zz-a"))
        self.write("kinds", "zz_b", body % ("0", "zz-b"))
        self.put("zz-a", '{"figures": {"one": 9}}')
        self.put("zz-b", '{"figures": {"one": 8}}')
        result = self.compare([self.item("zz_b"), self.item("zz_a")])
        self.assertEqual(result["compared"], [])
        self.assertEqual(result["difference"]["figure"], "zz-a/one")

    def test_a_decimal_string_matches_the_same_number_written_another_way(self):
        self.write("kinds", "zz_figures", GOOD % ("0", "zz-figures") + "\n\ndef figures(tables, context):\n    return {'price': '12.50', 'count': 7}\n")
        self.put("zz-figures", '{"figures": {"price": "12.5", "count": "7"}}')
        result = self.compare([self.item()])
        self.assertIsNone(result["difference"])
        self.assertEqual(len(result["compared"]), 2)

    def test_the_first_difference_stops_the_comparison(self):
        self.write("kinds", "zz_figures", FIGURES)
        self.put("zz-figures", '{"figures": {"carrier-rows": 3, "minimum-days": "22", "as-of": "2026-12-12"}}')
        result = self.compare([self.item()])
        self.assertEqual([entry["figure"] for entry in result["compared"]], ["zz-figures/carrier-rows"])
        self.assertEqual(
            result["difference"],
            {"figure": "zz-figures/minimum-days", "file": "expected/probe/2026-12-11/zz-figures.json", "expected": "22", "worked": "21"},
        )

    def test_a_figure_the_plug_in_does_not_work_out_is_a_difference_with_no_worked_value(self):
        self.write("kinds", "zz_figures", FIGURES)
        self.put("zz-figures", '{"figures": {"unknown-figure": 1}}')
        self.assertEqual(self.compare([self.item()])["difference"]["worked"], None)

    def test_a_plug_in_with_a_file_and_no_figures_function_is_a_difference(self):
        self.write("kinds", "zz_figures", GOOD % ("0", "zz-figures"))
        self.put("zz-figures", '{"figures": {"x": 1}}')
        result = self.compare([self.item()])
        self.assertEqual(result["difference"]["figure"], "zz-figures/x")
        self.assertIsNone(result["difference"]["worked"])

    def test_no_file_means_no_table_is_read_and_no_plug_in_is_called(self):
        self.write("kinds", "zz_figures", GOOD % ("0", "zz-figures") + "\n\ndef figures(tables, context):\n    raise RuntimeError('called')\n")
        statements = []
        self.assertEqual(self.compare([self.item()], fake_query(statements)), {"compared": [], "difference": None})
        self.assertEqual(statements, [])

    def test_the_files_of_a_plug_in_that_is_not_listed_are_never_read(self):
        self.write("kinds", "zz_figures", FIGURES)
        self.put("zz-figures", '{"figures": {"carrier-rows": 3}}')
        self.put("zz-later", "not json at all")
        self.put("zz-nobody", "not json at all")
        self.put("zz-figures", "not json at all", as_of="2026-12-14")
        result = self.compare([self.item()])
        self.assertIsNone(result["difference"])
        self.assertEqual(len(result["compared"]), 1)

    def test_the_tables_are_read_once_through_the_manifest_in_its_order(self):
        self.write("kinds", "zz_figures", FIGURES)
        self.put("zz-figures", '{"figures": {"carrier-rows": 3}}')
        statements = []
        self.compare([self.item()], fake_query(statements))
        self.assertEqual(statements, ["SELECT * FROM SC_Data.Carrier", "SELECT * FROM SC_Data.Other"])

    def test_a_plug_in_that_breaks_the_figures_contract_is_a_plug_in_error(self):
        self.write("kinds", "zz_figures", GOOD % ("0", "zz-figures") + "\n\ndef figures(tables, context):\n    return {'x': 0.5}\n")
        self.put("zz-figures", '{"figures": {"x": 1}}')
        with self.assertRaises(plugins.PluginError):
            self.compare([self.item()])


class OwnersTest(unittest.TestCase):
    def test_the_engine_owner_of_a_step_is_named_after_it(self):
        self.assertEqual(expected.engine_owner("1"), "step-1-engine")
        self.assertEqual(expected.engine_owner("2a"), "step-2a-engine")
        self.assertEqual(expected.engine_owner("1"), engine_figures.OWNER)

    def test_the_owners_are_the_listed_plug_ins_and_the_engine_owner_of_each_step_sorted(self):
        listed = [{"group": "kinds", "id": "zz-b", "step": "0"}, {"group": "jobs", "id": "aa-a", "step": "0"}]
        self.assertEqual(expected.owners(listed, ["0", "1"]), ["aa-a", "step-0-engine", "step-1-engine", "zz-b"])
        self.assertEqual(expected.owners([], []), [])
        self.assertEqual(expected.owners(listed, ["0", "0"]), ["aa-a", "step-0-engine", "zz-b"])


REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


class RepositoryFilesGateTest(unittest.TestCase):
    """The install's figure gate over the repository's own expected/ folder with step 0 and step 1 on: the storm warning is an
    owner and the Humidity area's file is not, so only the engine owner's file is compared (a humidity.json renamed to the owner
    storm-warning would be opened, and the plug-in has no figures function)."""

    def test_the_owners_hold_the_storm_warning_and_not_humidity(self):
        owners = expected.owners(plugins.scan(["0", "1"]), ["0", "1"])
        self.assertIn("storm-warning", owners)
        self.assertNotIn("humidity", owners)

    def test_the_gate_over_the_repositorys_files_compares_the_engine_figures_only_and_finds_no_difference(self):
        csv_read = csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())
        result = expected.compare_steps(
            os.path.join(REPO, "expected"), dataset_cache.SUPPLIED, "supplied", "2026-12-11", plugins.scan(["0", "1"]), ["0", "1"],
            {"asOf": "2026-12-11"}, inverted_query(csv_read, []),
        )
        self.assertIsNone(result["difference"])
        self.assertTrue(result["compared"])
        for item in result["compared"]:
            self.assertTrue(item["figure"].startswith("step-1-engine/"), item["figure"])


class CompareStepsTest(unittest.TestCase):
    """The engine owner's file compared over the inverted tables reader, with the supplied dataset's manifest and the host cache's files."""

    def setUp(self):
        self.csv_read = csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())
        self.expected = tempfile.mkdtemp(prefix="ocd-expected-")
        self.worked = engine_figures.worked(self.csv_read, {"asOf": "2026-12-11"}, {})
        self.names = ["stock.on-hand.units", "stock.expiring.7.share", "delivery.longest-days", "shipments.overdue.value"]

    def tearDown(self):
        shutil.rmtree(self.expected)

    def put(self, figures, owner="step-1-engine"):
        folder = os.path.join(self.expected, "supplied", "2026-12-11")
        os.makedirs(folder, exist_ok=True)
        with open(os.path.join(folder, owner + ".json"), "w", encoding="utf-8") as handle:
            json.dump({"figures": figures}, handle)

    def compare(self, steps, statements=None, query=None, context=None):
        return expected.compare_steps(
            self.expected, dataset_cache.SUPPLIED, "supplied", "2026-12-11", [], steps,
            context or {"asOf": "2026-12-11"}, query or inverted_query(self.csv_read, statements),
        )

    def test_the_engine_file_of_a_step_that_is_on_is_compared_over_the_tables(self):
        self.put({name: self.worked[name] for name in self.names})
        statements = []
        result = self.compare(["0", "1"], statements)
        self.assertIsNone(result["difference"])
        self.assertEqual([item["figure"] for item in result["compared"]], ["step-1-engine/" + name for name in self.names])
        self.assertEqual(len(statements), 17)

    def test_the_next_expiring_cases_are_worked_from_the_files_figures(self):
        part = stock.inventory_lots(self.csv_read)[0]["part"]
        given = {"next-expiring.found.part": part}
        case = engine_figures.worked(self.csv_read, {"asOf": "2026-12-11"}, given)
        self.put({"next-expiring.found.part": part, "next-expiring.found.uid": case["next-expiring.found.uid"]})
        self.assertIsNone(self.compare(["1"])["difference"])
        self.put({"next-expiring.found.part": part, "next-expiring.found.uid": "not-the-lot"})
        self.assertEqual(self.compare(["1"])["difference"]["figure"], "step-1-engine/next-expiring.found.uid")

    def test_a_changed_figure_names_the_engine_owner_and_its_file(self):
        self.put({"stock.on-hand.units": self.worked["stock.on-hand.units"] + 1})
        difference = self.compare(["0", "1"])["difference"]
        self.assertEqual(difference["figure"], "step-1-engine/stock.on-hand.units")
        self.assertEqual(difference["file"], "expected/supplied/2026-12-11/step-1-engine.json")
        self.assertEqual(difference["worked"], self.worked["stock.on-hand.units"])

    def test_with_step_1_off_the_engine_file_is_not_read_and_no_table_is_read(self):
        folder = os.path.join(self.expected, "supplied", "2026-12-11")
        os.makedirs(folder)
        with open(os.path.join(folder, "step-1-engine.json"), "w", encoding="utf-8") as handle:
            handle.write("not json at all")
        statements = []
        self.assertEqual(self.compare(["0"], statements), {"compared": [], "difference": None})
        self.assertEqual(statements, [])

    def test_an_engine_owner_with_a_file_and_no_worker_is_a_difference_with_no_worked_value(self):
        self.put({"x": 1}, owner="step-2a-engine")
        difference = self.compare(["0", "2a"])["difference"]
        self.assertEqual(difference["figure"], "step-2a-engine/x")
        self.assertIsNone(difference["worked"])

    CASE = {
        "decision-order.as-of": "2026-12-11",
        "decision-order.a.deadline": "2026-12-11",
        "decision-order.a.money-at-risk": "10.00",
        "decision-order.b.deadline": "2026-12-13",
        "decision-order.b.money-at-risk": "20.00",
        "decision-order.1": "a",
        "decision-order.2": "b",
        "decision-order.a.group": "today",
        "decision-order.b.group": "this-week",
    }

    def test_the_step_2a_engine_file_is_worked_by_the_step_2a_engine_when_2a_is_on(self):
        self.put(self.CASE, owner="step-2a-engine")
        statements = []
        result = self.compare(["0", "2a"], statements)
        self.assertIsNone(result["difference"])
        self.assertEqual([item["figure"] for item in result["compared"]], ["step-2a-engine/" + name for name in self.CASE])
        self.assertEqual(self.compare(["0"], []), {"compared": [], "difference": None})

    def test_the_shipped_step_2a_engine_file_reports_no_difference_when_2a_is_on(self):
        shipped = os.path.join(dataset_cache.ROOT, "expected")
        horizon = manifest.load(dataset_cache.SUPPLIED)["horizon"]
        for as_of in ("2026-12-11", "2026-12-14"):
            with self.subTest(as_of=as_of):
                context = {"asOf": as_of, "horizon": horizon}
                result = expected.compare_steps(shipped, dataset_cache.SUPPLIED, "supplied", as_of, [], ["0", "2a"], context, inverted_query(self.csv_read))
                self.assertIsNone(result["difference"])
                self.assertTrue(any(item["figure"].startswith("step-2a-engine/supply.") for item in result["compared"]))
                self.assertEqual({item["figure"].split("/")[0] for item in result["compared"]}, {"step-2a-engine"})

    def test_a_step_2a_file_naming_a_need_figure_with_no_horizon_is_a_difference_with_no_worked_value(self):
        self.put({"need.forecast.baskets": 1}, owner="step-2a-engine")
        difference = self.compare(["2a"])["difference"]
        self.assertEqual(difference["figure"], "step-2a-engine/need.forecast.baskets")
        self.assertEqual(difference["file"], "expected/supplied/2026-12-11/step-2a-engine.json")
        self.assertIsNone(difference["worked"])
        horizon = manifest.load(dataset_cache.SUPPLIED)["horizon"]
        with_horizon = self.compare(["2a"], context={"asOf": "2026-12-11", "horizon": horizon})["difference"]
        self.assertEqual(with_horizon["figure"], "step-2a-engine/need.forecast.baskets")
        self.assertIsNotNone(with_horizon["worked"], "with a horizon the figure is worked, so the difference is a value")

    def test_a_step_2a_file_naming_a_supply_figure_with_no_horizon_is_a_difference_with_no_worked_value(self):
        self.put({"supply.part008.short": 1}, owner="step-2a-engine")
        difference = self.compare(["2a"])["difference"]
        self.assertEqual(difference["figure"], "step-2a-engine/supply.part008.short")
        self.assertEqual(difference["file"], "expected/supplied/2026-12-11/step-2a-engine.json")
        self.assertIsNone(difference["worked"])
        horizon = manifest.load(dataset_cache.SUPPLIED)["horizon"]
        with_horizon = self.compare(["2a"], context={"asOf": "2026-12-11", "horizon": horizon})["difference"]
        self.assertEqual(with_horizon["figure"], "step-2a-engine/supply.part008.short")
        self.assertIsNotNone(with_horizon["worked"], "with a horizon the figure is worked, so the difference is a value")

    def test_a_changed_group_of_the_step_2a_engine_file_is_a_difference_that_names_the_figure(self):
        self.put(dict(self.CASE, **{"decision-order.b.group": "later"}), owner="step-2a-engine")
        difference = self.compare(["2a"])["difference"]
        self.assertEqual(difference["figure"], "step-2a-engine/decision-order.b.group")
        self.assertEqual(difference["file"], "expected/supplied/2026-12-11/step-2a-engine.json")
        self.assertEqual((difference["expected"], difference["worked"]), ("later", "this-week"))

    def test_both_engine_owners_are_worked_each_by_its_own_engine(self):
        self.put({"stock.on-hand.units": self.worked["stock.on-hand.units"]})
        self.put(self.CASE, owner="step-2a-engine")
        result = self.compare(["1", "2a"])
        self.assertIsNone(result["difference"])
        self.assertEqual(result["compared"][0]["figure"], "step-1-engine/stock.on-hand.units")
        self.assertEqual(len(result["compared"]), 1 + len(self.CASE))

    def test_compare_is_compare_steps_without_a_step(self):
        self.put({"stock.on-hand.units": 1})
        self.assertEqual(
            expected.compare(self.expected, dataset_cache.SUPPLIED, "supplied", "2026-12-11", [], {"asOf": "2026-12-11"}, inverted_query(self.csv_read)),
            {"compared": [], "difference": None},
        )


class CheckTest(unittest.TestCase):
    ENGINE = "step-2a-engine"
    FILE = "expected/d/2026-12-11/step-2a-engine.json"

    def check(self, name, expected_value, worked_value, owner=ENGINE):
        return expected.check(
            [{"owner": owner, "file": "expected/d/2026-12-11/%s.json" % owner, "figures": {name: expected_value}}], {owner: {name: worked_value}}
        )["difference"]

    def test_a_rounded_name_of_an_engine_owner_matches_a_number_one_away_and_not_two(self):
        for name in ("supply.expires-unused.14.units", "supply.saves.7.value", "supply.part008.short", "supply.part008.2026-12-14.stock", "supply.part008.2026-12-14.short"):
            with self.subTest(name=name):
                for worked in (10, 11, 9):
                    self.assertIsNone(self.check(name, 10, worked))
                for worked in (12, 8, None):
                    self.assertEqual(self.check(name, 10, worked)["figure"], "step-2a-engine/" + name)

    def test_the_allowance_reads_a_two_place_decimal_as_a_number(self):
        name = "supply.expires-unused.14.value"
        self.assertIsNone(self.check(name, "720.00", "719.00"))
        self.assertIsNone(self.check(name, "720.00", 721))
        self.assertEqual(self.check(name, "720.00", "718.00")["worked"], "718.00")

    def test_a_name_that_is_not_rounded_matches_exactly(self):
        for name in (
            "supply.covered.on-order.lines", "supply.covered.on-order.value", "supply.part008.stock", "supply.part008.2026-12-14.delivered",
            "supply.shelf-life-left.14", "need.forecast.baskets", "need.part008.2026-12-14", "decision-order.1",
        ):
            with self.subTest(name=name):
                self.assertEqual(self.check(name, 10, 11)["figure"], "step-2a-engine/" + name)
                self.assertEqual(self.check(name, 10, 9)["figure"], "step-2a-engine/" + name)

    def test_a_date_or_a_list_is_never_within_one(self):
        self.assertIsNotNone(self.check("supply.part008.first-short-day", "2026-12-14", "2026-12-15"))
        self.assertIsNotNone(self.check("supply.short.parts", "P1 P2", "P1"))

    def test_the_allowance_is_only_for_the_engine_owner_that_lists_the_name(self):
        name = "supply.saves.14.units"
        self.assertIsNotNone(self.check(name, 10, 11, owner="step-1-engine"), "step 1 lists no rounded name")
        self.assertIsNotNone(self.check(name, 10, 11, owner="a-plugin"), "a plug-in owner has no rounded names")
        self.assertIsNone(self.check(name, 10, 11, owner=self.ENGINE))

    def test_the_same_comparison_of_the_two_readers_stays_exact(self):
        self.assertFalse(expected.same(10, 11))
        self.assertFalse(expected.same("10.00", "11.00"))

    FOUND = [
        {"owner": "a-owner", "file": "expected/d/2026-12-11/a-owner.json", "figures": {"x": 1, "y": "2.50"}},
        {"owner": "b-owner", "file": "expected/d/2026-12-11/b-owner.json", "figures": {"z": "p"}},
    ]

    def test_figures_that_match_are_listed_in_owner_then_file_order(self):
        result = expected.check(self.FOUND, {"a-owner": {"x": 1, "y": "2.5"}, "b-owner": {"z": "p"}})
        self.assertIsNone(result["difference"])
        self.assertEqual([item["figure"] for item in result["compared"]], ["a-owner/x", "a-owner/y", "b-owner/z"])

    def test_the_first_difference_names_the_figure_and_the_file_and_stops(self):
        result = expected.check(self.FOUND, {"a-owner": {"x": 1, "y": "2.6"}, "b-owner": {"z": "q"}})
        self.assertEqual(
            result["difference"],
            {"figure": "a-owner/y", "file": "expected/d/2026-12-11/a-owner.json", "expected": "2.50", "worked": "2.6"},
        )
        self.assertEqual([item["figure"] for item in result["compared"]], ["a-owner/x"])

    def test_a_figure_that_was_not_worked_out_is_a_difference_with_no_worked_value(self):
        result = expected.check(self.FOUND, {})
        self.assertEqual(result["difference"]["figure"], "a-owner/x")
        self.assertIsNone(result["difference"]["worked"])


if __name__ == "__main__":
    unittest.main()
