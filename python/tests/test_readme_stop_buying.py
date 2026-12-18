"""Tier 1: the README part of the stop buying decision (docs/details/37-stop-buying.md). With steps 0, 1 and 2a on, ci/readme.py reads
every figure marker of the part and finds each equal to expected/, with none skipped; the part names the deadline day of each of the
kind's files in words; it states the rule and the three assumptions; and it holds no BI text and no word that suggests another part."""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from datetime import date

from tests import dataset_cache

ROOT = dataset_cache.ROOT
PART_FILE = os.path.join(ROOT, "docs", "details", "37-stop-buying.md")
DATES = ("2026-12-11", "2026-12-14")


def readme():
    with open(PART_FILE, encoding="utf-8") as handle:
        return handle.read()


def words():
    return " ".join(readme().split())


class ReadmeStopBuyingTest(unittest.TestCase):
    def test_with_step_2a_on_readme_py_reads_every_figure_marker_of_the_part_and_each_matches(self):
        with tempfile.TemporaryDirectory() as copy:
            for folder in ("expected", os.path.join("python", "ocudocket"), os.path.join("python", "ocudocket_io"), os.path.join("src", "OcuDocket", "Text")):
                shutil.copytree(os.path.join(ROOT, folder), os.path.join(copy, folder), ignore=shutil.ignore_patterns("__pycache__"))
            os.makedirs(os.path.join(copy, "docs", "details"))
            os.makedirs(os.path.join(copy, "release"))
            shutil.copy(PART_FILE, os.path.join(copy, "docs", "details"))
            with open(os.path.join(copy, "release", "steps"), "w", encoding="utf-8") as handle:
                handle.write("0\n1\n2a\n")
            done = subprocess.run([sys.executable, "-I", os.path.join(ROOT, "ci", "readme.py"), "check", copy], capture_output=True, text=True, check=False)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        markers = len(re.findall(r"<!-- expected: ", readme()))
        definitions = len(re.findall(r"<!-- definition: ", readme()))
        self.assertGreater(markers, 0)
        self.assertRegex(done.stdout, r"(?m)^PASS readme: %d figures and %d definitions match .*\(0 skipped" % (markers, definitions))

    def test_the_part_has_no_ci_run_block_and_no_bi_text(self):
        self.assertNotIn("ci-run", readme())
        self.assertNotRegex(readme(), r"\bBI\b|business intelligence|DeepSee|analytics")

    def test_every_marker_names_the_kinds_file_or_the_step_2a_engine_file(self):
        owners = set(re.findall(r"<!-- expected: [^/\s]+/[^/\s]+/([^/\s]+)/", readme()))
        self.assertEqual(owners, {"stop-buying", "step-2a-engine"})

    def test_both_dates_figures_are_stated(self):
        for as_of in DATES:
            with self.subTest(as_of):
                for name in ("stop-buying.stoppable.lines", "stop-buying.stoppable.units", "stop-buying.stoppable.value", "stop-buying.after.value"):
                    self.assertIn("<!-- expected: supplied/%s/stop-buying/%s -->" % (as_of, name), readme())

    def test_the_deadline_days_the_part_states_are_the_deadlines_of_the_kinds_files(self):
        for as_of in DATES:
            with open(os.path.join(ROOT, "expected", "supplied", as_of, "stop-buying.json"), encoding="utf-8") as handle:
                deadline = json.load(handle)["figures"]["stop-buying.deadline"]
            day = date.fromisoformat(deadline)
            self.assertIn("%s, %s %d, %d" % (day.strftime("%A"), day.strftime("%B"), day.day, day.year), words(), as_of)

    def test_the_part_states_the_rule_the_options_and_the_three_assumptions(self):
        text = words()
        for phrase in (
            "nothing on its purchase order has shipped",
            "requested ship date is after the as-of date",
            "earliest requested ship date",
            "Cancel the lines (recommended)",
            "(cautious)",
            "(leave as is)",
            "the cover rests on the demand forecast",
            "received goods carry no expiry date in the data",
            "canceled or deferred, or at what cost",
        ):
            with self.subTest(phrase):
                self.assertIn(phrase, text)
        self.assertNotRegex(text, r"(?i)substitut|alternat")


if __name__ == "__main__":
    unittest.main()
