"""Tier 1: the README part of the pack-first list (docs/details/54-pack-first.md) against expected/. The part describes the list and
its rule in prose, says it uses the same can-ship rule as the next-expiring-lot API, holds no command block, and states each
figure of both dates (lots, units, value and used) behind its marker. With step 2a on, ci/readme.py reads every marker of the part
and finds each equal to expected/ (the shipped check skips them, because step 2a is off in release/steps)."""
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest

from ocudocket_io import expected
from tests import dataset_cache

ROOT = dataset_cache.ROOT
PART_FILE = os.path.join(ROOT, "docs", "details", "54-pack-first.md")
OWNER = "pack-first-list"
DATES = ("2026-12-11", "2026-12-14")
STATED = ("lots", "units", "value", "used")
MARKER = re.compile(r"<!--\s*expected:\s*(\S+)\s*-->")


def readme():
    with open(PART_FILE, encoding="utf-8") as handle:
        return handle.read()


class ReadmePackFirst(unittest.TestCase):
    def test_the_part_describes_the_list_and_names_the_rule_of_the_next_expiring_lot_api(self):
        text = readme()
        self.assertIn("pack-first list", text)
        self.assertRegex(text, r"same can-ship rule as the next-expiring-lot API")
        self.assertIn("no Confirm", text)
        self.assertIn("changes no stock", text)

    def test_the_part_has_no_code_block_and_no_command_marker(self):
        text = readme()
        self.assertNotIn("```", text)
        self.assertNotIn("ci-run", text)

    def test_the_part_states_each_figure_of_both_dates_once_behind_its_marker(self):
        found = MARKER.findall(readme())
        self.assertEqual(
            sorted(found),
            sorted("supplied/%s/%s/%s.%s" % (as_of, OWNER, OWNER, name) for as_of in DATES for name in STATED),
        )
        for marker in found:
            _, as_of, owner, name = marker.split("/")
            self.assertIn(name, expected.read(os.path.join(ROOT, "expected"), "supplied", as_of, [owner])[0]["figures"])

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
        self.assertEqual(markers, len(DATES) * len(STATED))
        self.assertRegex(done.stdout, r"(?m)^PASS readme: %d figures and 0 definitions match .*\(0 skipped" % markers)


if __name__ == "__main__":
    unittest.main()
