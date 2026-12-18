"""Tier 1: the storm warning's catalog (OcuDocket.Text.StormWarning) over `ci/catalogs.py dump`: the issue's name and title fit a
product field and the title holds humidity, no text of the kind says today, tomorrow or now, every key the shape and the
analysis render for the kind exists, and the catalog check passes."""
import json
import os
import re
import subprocess
import sys
import unittest

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CATALOGS = os.path.join(REPO, "ci", "catalogs.py")
PREFIX = "storm-warning."
FACTS = ("start", "length", "highest")


def run(*args):
    return subprocess.run([sys.executable, "-I", CATALOGS, *args, REPO], capture_output=True, text=True, check=False)


class StormWarningCatalogTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        dumped = run("dump")
        assert dumped.returncode == 0, dumped.stderr
        cls.entries = {key: text for key, text in json.loads(dumped.stdout).items() if key.startswith(PREFIX)}

    def test_the_issue_name_and_title_fit_a_product_field_and_the_title_holds_humidity(self):
        for key in ("storm-warning.issue.name", "storm-warning.issue.counted"):
            with self.subTest(key):
                self.assertIn(key, self.entries)
                self.assertLessEqual(len(self.entries[key]), 128)
        self.assertIn("humidity", self.entries["storm-warning.issue.counted"])
        self.assertNotRegex(self.entries["storm-warning.issue.counted"], r"[{}]")

    def test_no_text_of_the_kind_says_today_tomorrow_or_now(self):
        self.assertTrue(self.entries)
        for key, text in self.entries.items():
            with self.subTest(key):
                self.assertIsNone(re.search(r"\b(today|tomorrow|now)\b", text, re.I), text)

    def test_every_key_the_shape_and_the_analysis_render_exists(self):
        wanted = ["storm-warning.warning.title", "storm-warning.warning.assumption", "storm-warning.warning.failed",
                  "storm-warning.issue.text", "storm-warning.source.recorded-sample", "storm-warning.source.weather-source",
                  "storm-warning.length.one", "storm-warning.length.many"]
        wanted += ["%s%s.name" % (PREFIX, fact) for fact in FACTS]
        for key in wanted:
            with self.subTest(key):
                self.assertIn(key, self.entries)

    def test_the_replaces_sentence_exists_and_names_the_replaced_start(self):
        self.assertIn("storm-warning.issue.replaces", self.entries)
        self.assertIn("{replaced}", self.entries["storm-warning.issue.replaces"])

    def test_the_issue_text_holds_the_assumption_sentence_and_only_the_records_attributes(self):
        text = self.entries["storm-warning.issue.text"]
        self.assertIn(self.entries["storm-warning.warning.assumption"], text)
        self.assertLessEqual(set(re.findall(r"\{(\w+)\}", text)), {"start", "hours", "highest", "dataTime", "source"})

    def test_the_catalog_check_passes(self):
        checked = run("check")
        self.assertEqual(checked.returncode, 0, checked.stdout + checked.stderr)


if __name__ == "__main__":
    unittest.main()
