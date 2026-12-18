"""Tier 1: the reference figures of step soft-goods (AD-21). The module's figures, worked over the supplied dataset through the CSV
reader (the host cache that `python3 -I ci/dataset.py fetch` fills) with the categories of the setting declaration's Default, must
equal expected/supplied/<as-of>/soft-goods.json through the reference harness (expected.read and expected.check), for both dates;
the storm warning's hook gives the same figures; and no source file states a figure of those files."""
import os
import re
import sys
import unittest

from ocudocket import plugins
from ocudocket.engine import soft_goods
from ocudocket.warnings import storm_warning
from ocudocket_io import csv_files, expected
from tests import dataset_cache

ROOT = dataset_cache.ROOT
EXPECTED = os.path.join(ROOT, "expected")
DATASET = "supplied"
DATES = ("2026-12-11", "2026-12-14")
OWNER = "soft-goods"
DECLARATION = os.path.join(ROOT, "src", "OcuDocket", "Ops", "SoftGoodsCategoriesSetting.cls")
ALL_STEPS = ["0", "1", "2a", "soft-goods"]
SOURCE_FOLDERS = ("src", "python", "contract", os.path.join("web", "src"))
SKIPPED = ("__pycache__", "node_modules", ".next", "dist")
# The one scanned source that states figures of the files, and the figures it states: the strip's browser spec holds the storm
# warning's two soft goods sentences of the snapshot date as its own fixture. Any other figure it states fails the test.
STATES_THEM = {
    "web/src/app/strip/strip-reading.spec.ts": tuple(
        "2026-12-11/soft-goods.%s" % name
        for name in ("units", "value", "cookies.units", "cookies.value", "candy.units", "candy.value")
    ),
}


def default_categories():
    """The Default of the setting declaration, as the install stores it."""
    with open(DECLARATION, encoding="utf-8") as handle:
        found = re.search(r'^Parameter Default = "([^"]*)";', handle.read(), re.MULTILINE)
    assert found is not None, "the declaration states no Default"
    return found.group(1)


def context(as_of):
    return {"asOf": as_of, "settings": {soft_goods.SETTING: default_categories()}}


def forms(figures):
    """The patterns of the texts of the files' figures that no source may state: a money value in its plain form and in its dollar
    form with thousands separators, and a unit count of one thousand or more with its comma."""
    found = {}
    for name, value in figures.items():
        if name.endswith(".value"):
            whole, cents = value.split(".")
            found[name] = [r"(?<![\d.])%s\.%s(?!\d)" % (whole, cents), r"(?<![\d,.])\$%s\.%s(?!\d)" % (format(int(whole), ","), cents)]
        elif isinstance(value, int) and value >= 1000:
            found[name] = [r"(?<![\d,.])%s(?![\d,]|\.\d)" % format(value, ",")]
    return found


def source_files():
    for folder in SOURCE_FOLDERS:
        for base, names, files in os.walk(os.path.join(ROOT, folder)):
            names[:] = [name for name in names if name not in SKIPPED]
            for name in files:
                yield os.path.join(base, name)


class SuppliedDatasetTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tables = csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())
        cls.files = {day: expected.read(EXPECTED, DATASET, day, [OWNER]) for day in DATES}

    def test_each_date_has_its_file(self):
        for day in DATES:
            self.assertEqual([entry["file"] for entry in self.files[day]], ["expected/supplied/%s/soft-goods.json" % day])

    def test_the_default_categories_are_cookies_and_candy(self):
        self.assertEqual(default_categories(), "Cookies,Candy")

    def test_the_figures_equal_the_expected_file_of_each_date_through_the_reference_harness(self):
        for day in DATES:
            worked = soft_goods.figures(self.tables, context(day))
            found = self.files[day]
            checked = expected.check(found, {OWNER: worked})
            self.assertIsNone(checked["difference"], day)
            self.assertEqual(len(checked["compared"]), len(found[0]["figures"]), "every figure of the file is compared")
            self.assertEqual(sorted(worked), sorted(found[0]["figures"]), "the file holds every figure worked and no other")

    def test_the_file_names_the_total_then_each_category_in_the_settings_order(self):
        for day in DATES:
            names = list(self.files[day][0]["figures"])
            self.assertEqual(names[:2], ["soft-goods.units", "soft-goods.value"])
            self.assertEqual(names[2:], ["soft-goods.cookies.units", "soft-goods.cookies.value", "soft-goods.candy.units", "soft-goods.candy.value"])

    def test_the_total_is_the_two_groups_in_units(self):
        for day in DATES:
            figures = self.files[day][0]["figures"]
            self.assertEqual(figures["soft-goods.units"], figures["soft-goods.cookies.units"] + figures["soft-goods.candy.units"])

    def test_the_storm_warning_hook_gives_the_modules_result_and_the_files_totals(self):
        for day in DATES:
            via_hook = storm_warning.soft_goods(self.tables, context(day), ALL_STEPS)
            self.assertEqual(via_hook, soft_goods.soft_goods(self.tables, context(day)))
            figures = self.files[day][0]["figures"]
            self.assertEqual(via_hook["units"], figures["soft-goods.units"])
            self.assertEqual(format(via_hook["value"], "f"), figures["soft-goods.value"])

    def test_with_the_step_off_the_hook_gives_nothing_and_the_module_is_never_imported(self):
        sys.modules.pop("ocudocket.engine.soft_goods", None)
        self.assertNotIn("soft-goods", [item["step"] for item in plugins.scan(["0", "1", "2a"])])
        self.assertIsNone(storm_warning.soft_goods(self.tables, context(DATES[0]), ["0", "1", "2a"]))
        self.assertNotIn("ocudocket.engine.soft_goods", sys.modules)

    def test_other_categories_change_the_figure(self):
        other = dict(context(DATES[0]), settings={soft_goods.SETTING: "Cookies"})
        worked = soft_goods.figures(self.tables, other)
        self.assertNotEqual(worked["soft-goods.units"], self.files[DATES[0]][0]["figures"]["soft-goods.units"])
        self.assertEqual(worked["soft-goods.units"], worked["soft-goods.cookies.units"])


class NoSourceStatesAFigureTest(unittest.TestCase):
    def test_no_source_file_states_a_money_value_or_a_unit_count_of_the_files(self):
        patterns = {}
        for day in DATES:
            for name, texts in forms(expected.read(EXPECTED, DATASET, day, [OWNER])[0]["figures"]).items():
                for text in texts:
                    patterns["%s/%s" % (day, name)] = patterns.get("%s/%s" % (day, name), []) + [re.compile(text)]
        self.assertTrue(patterns, "the files give figures to look for")
        hits = []
        for path in source_files():
            try:
                with open(path, encoding="utf-8") as handle:
                    text = handle.read()
            except (OSError, UnicodeDecodeError):
                continue
            for figure, compiled in patterns.items():
                if any(each.search(text) for each in compiled):
                    hits.append("%s states %s" % (os.path.relpath(path, ROOT).replace(os.sep, "/"), figure))
        unexpected = [hit for hit in sorted(hits) if hit.split(" states ")[1] not in STATES_THEM.get(hit.split(" states ")[0], ())]
        self.assertEqual(unexpected, [], "the sources that state a figure of the files")


if __name__ == "__main__":
    unittest.main()
