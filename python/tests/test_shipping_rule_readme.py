"""Tier 1: the README part of the shipping rule decision (docs/details/55-shipping-rule.md). With steps 0, 1 and 2a on, ci/readme.py
reads every figure marker of the part and finds each equal to expected/, and the part says that the savings are whole dollars
(DW-281)."""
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
PART_FILE = os.path.join(ROOT, "docs", "details", "55-shipping-rule.md")


def readme():
    with open(PART_FILE, encoding="utf-8") as handle:
        return handle.read()


class ReadmeShippingRuleTest(unittest.TestCase):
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

    def test_the_part_says_the_savings_are_whole_dollars_as_the_screen_shows_them(self):
        text = " ".join(readme().split())
        self.assertIn("rounded to the nearest dollar", text)
        self.assertIn("as the screen shows them", text)
        self.assertNotIn("one dollar", text)

    def test_the_deadline_days_the_part_states_are_the_deadlines_of_the_kinds_files(self):
        text = " ".join(readme().split())
        for as_of in ("2026-12-11", "2026-12-14"):
            with open(os.path.join(ROOT, "expected", "supplied", as_of, "shipping-rule.json"), encoding="utf-8") as handle:
                deadline = json.load(handle)["figures"]["shipping-rule.deadline"]
            day = date.fromisoformat(deadline)
            self.assertIn("%s, %s %d, %d" % (day.strftime("%A"), day.strftime("%B"), day.day, day.year), text, as_of)

    def test_every_marker_names_a_step_1_or_step_2a_engine_figure_or_a_figure_of_the_kind(self):
        owners = set(re.findall(r"<!-- expected: [^/\s]+/[^/\s]+/([^/\s]+)/", readme()))
        self.assertTrue(owners <= {"step-1-engine", "step-2a-engine", "shipping-rule"}, owners)


if __name__ == "__main__":
    unittest.main()
