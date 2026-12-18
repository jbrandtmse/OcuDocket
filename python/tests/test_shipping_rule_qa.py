"""Tier 1 (QA): what the implement stage's tests leave open for the shipping rule decision. The main number of the rows (the granted
rule of ocudocket.items: a decision's count passes, and a text cell that holds the word count, a number, a date or a differing money
does not), the decision with step 2a off (nothing of the kind is listed, worked or checked), and plain data in every field of the
item. Every figure is read from expected/ through tests.test_shipping_rule; none is written here."""
import copy
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest

from ocudocket import items, plugins
from ocudocket_io import expected
from ocudocket.kinds import shipping_rule
from tests import dataset_cache
from tests import test_shipping_rule as support

ROOT = dataset_cache.ROOT
PART_FILE = os.path.join(ROOT, "docs", "details", "55-shipping-rule.md")
TOTAL_UNITS = ("rows", "rows", 0, "cells", 1)


def with_main_cell(item, cell):
    """A copy of the item whose total row holds the cell at the main number (the units column)."""
    changed = copy.deepcopy(item)
    changed["rows"]["rows"][0]["cells"][changed["rows"]["main"]] = cell
    return changed


class MainNumberTest(unittest.TestCase):
    def test_a_count_in_the_main_cell_passes_and_is_not_compared_with_the_money_at_risk(self):
        for as_of in support.DATES:
            with self.subTest(as_of=as_of):
                item = support.candidate(as_of)
                self.assertIn("count", item["rows"]["rows"][0]["cells"][item["rows"]["main"]])
                items.fields(shipping_rule.KIND, "kinds", item)
                other = with_main_cell(item, items.count(1, shipping_rule.UNIT))
                items.fields(shipping_rule.KIND, "kinds", other)

    def test_a_text_cell_that_holds_the_word_count_is_refused_like_any_other_text_cell(self):
        item = support.candidate(support.DATES[0])
        for word in ("count", "a count", "{\"count\": 1}", "many"):
            with self.subTest(word=word):
                with self.assertRaises(ValueError) as caught:
                    items.fields(shipping_rule.KIND, "kinds", with_main_cell(item, items.text(word)))
                self.assertIn("rows.rows[0].cells[1]", str(caught.exception))

    def test_a_number_a_date_and_a_money_other_than_the_money_at_risk_are_refused(self):
        item = support.candidate(support.DATES[0])
        for cell in (items.number(7), items.date(support.DATES[0]), items.money("1.00")):
            with self.subTest(cell=cell):
                with self.assertRaises(ValueError) as caught:
                    items.fields(shipping_rule.KIND, "kinds", with_main_cell(item, cell))
                self.assertIn("rows.rows[0].cells[1]", str(caught.exception))

    def test_the_money_at_risk_in_the_main_cell_is_still_accepted(self):
        item = support.candidate(support.DATES[0])
        items.fields(shipping_rule.KIND, "kinds", with_main_cell(item, items.money(item["moneyAtRisk"])))


class PlainDataTest(unittest.TestCase):
    def walk(self, value, path):
        self.assertNotIsInstance(value, float, path)
        if isinstance(value, dict):
            for key, inner in value.items():
                self.assertIsInstance(key, str, path)
                self.walk(inner, "%s.%s" % (path, key))
        elif isinstance(value, (list, tuple)):
            for place, inner in enumerate(value):
                self.walk(inner, "%s[%d]" % (path, place))
        else:
            self.assertIn(type(value), (str, int, bool, type(None)), path)

    def test_the_item_of_each_date_holds_no_float_and_no_decimal_object(self):
        for as_of in support.DATES:
            with self.subTest(as_of=as_of):
                self.walk(support.candidate(as_of), "item")

    def test_a_money_value_is_a_two_place_decimal_string(self):
        for as_of in support.DATES:
            item = support.candidate(as_of)
            amounts = [item["moneyAtRisk"]] + [one["amount"] for one in item["options"] if one["amount"] is not None]
            amounts += [value["money"] for one in item["options"] for value in one["params"].values() if "money" in value]
            amounts += [row["cells"][2]["money"] for row in item["rows"]["rows"]]
            self.assertGreater(len(amounts), len(item["options"]))
            for amount in amounts:
                with self.subTest(as_of=as_of, amount=amount):
                    self.assertIsInstance(amount, str)
                    self.assertRegex(amount, r"^[0-9]+\.[0-9]{2}$")


class StepTwoAOffTest(unittest.TestCase):
    OFF = ["0", "1"]
    ON = ["0", "1", "2a"]

    def test_the_kind_is_listed_with_step_2a_and_only_then(self):
        self.assertIn(shipping_rule.KIND, [one["id"] for one in plugins.scan(self.ON)])
        self.assertNotIn(shipping_rule.KIND, [one["id"] for one in plugins.scan(self.OFF)])
        self.assertNotIn(shipping_rule.KIND, [one["id"] for one in plugins.scan(["0"])])
        self.assertEqual(shipping_rule.STEP, "2a")

    def test_with_step_2a_off_no_candidate_no_figure_and_no_expected_file_is_loaded(self):
        listed = plugins.scan(self.OFF)
        context = support.context(support.DATES[0])
        self.assertNotIn("shipping-rule__all", [one["uid"] for one in plugins.detect(listed, support.tables(), context, None)])
        self.assertNotIn(shipping_rule.KIND, plugins.figures(listed, support.tables(), context))
        self.assertNotIn(shipping_rule.KIND, expected.owners(listed, self.OFF))
        self.assertIn(shipping_rule.KIND, expected.owners(plugins.scan(self.ON), self.ON))
        self.assertIn(support.STEP_2A, expected.owners(plugins.scan(self.ON), self.ON))
        self.assertNotIn(support.STEP_2A, expected.owners(listed, self.OFF))

    def readme_check(self, steps):
        with tempfile.TemporaryDirectory() as copy_root:
            for folder in ("expected", os.path.join("python", "ocudocket"), os.path.join("python", "ocudocket_io"), os.path.join("src", "OcuDocket", "Text")):
                shutil.copytree(os.path.join(ROOT, folder), os.path.join(copy_root, folder), ignore=shutil.ignore_patterns("__pycache__"))
            os.makedirs(os.path.join(copy_root, "docs", "details"))
            os.makedirs(os.path.join(copy_root, "release"))
            shutil.copy(PART_FILE, os.path.join(copy_root, "docs", "details"))
            with open(os.path.join(copy_root, "release", "steps"), "w", encoding="utf-8") as handle:
                handle.write("".join(step + "\n" for step in steps))
            return subprocess.run([sys.executable, "-I", os.path.join(ROOT, "ci", "readme.py"), "check", copy_root], capture_output=True, text=True, check=False)

    def test_with_step_2a_off_the_readme_part_checks_its_step_1_figures_and_skips_every_other_marker(self):
        with open(PART_FILE, encoding="utf-8") as handle:
            text = handle.read()
        owners = re.findall(r"<!-- expected: [^/\s]+/[^/\s]+/([^/\s]+)/", text)
        definitions = len(re.findall(r"<!-- definition: ", text))
        later = len([owner for owner in owners if owner != support.STEP_ONE]) + definitions
        first = len([owner for owner in owners if owner == support.STEP_ONE])
        self.assertGreater(later, 0)
        self.assertGreater(first, 0)
        done = self.readme_check(self.OFF)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertRegex(done.stdout, r"(?m)^PASS readme: %d figures and 0 definitions match .*\(%d skipped" % (first, later))


if __name__ == "__main__":
    unittest.main()
