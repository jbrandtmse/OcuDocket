"""Tier 1: the README part of the chase overdue shipments job (docs/details/56-chase-overdue-shipments.md) against expected/. The part
names the job, the overdue rule, the estimated arrival and the chased mark, holds no command block, and states the figures of both
dates behind their markers (the job's shipments, units and value, the longest delivery on record and the shipments on the way of
December 11) and the words of an overdue arrival cell by a definition marker. With steps 0, 1, 2a and 3 on, ci/readme.py reads every
marker of the part and finds each equal to expected/ and the catalog; a changed figure fails the check naming it."""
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
PART_FILE = os.path.join(ROOT, "docs", "details", "56-chase-overdue-shipments.md")
OWNER = "chase-overdue-shipments"
ENGINE = "step-1-engine"
DATES = ("2026-12-11", "2026-12-14")
STATED = ("listed.shipments", "listed.units", "listed.value")
ENGINE_STATED = ("delivery.longest-days", "shipments.on-the-way.shipments")
FIGURE = re.compile(r"<!--\s*expected:\s*(\S+)\s*-->")
DEFINITION = re.compile(r"<!--\s*definition:\s*(\S+)\s+(\S+)\s*-->")


def readme():
    with open(PART_FILE, encoding="utf-8") as handle:
        return handle.read()


def check(steps, part_text=None):
    """ci/readme.py check over a temporary root that holds the part (or the text given in its place), the expected files, the plug-ins
    and the catalogs, with the steps on."""
    with tempfile.TemporaryDirectory() as copy:
        for folder in ("expected", os.path.join("python", "ocudocket"), os.path.join("python", "ocudocket_io"), os.path.join("src", "OcuDocket", "Text")):
            shutil.copytree(os.path.join(ROOT, folder), os.path.join(copy, folder), ignore=shutil.ignore_patterns("__pycache__"))
        os.makedirs(os.path.join(copy, "docs", "details"))
        os.makedirs(os.path.join(copy, "release"))
        if part_text is None:
            shutil.copy(PART_FILE, os.path.join(copy, "docs", "details"))
        else:
            with open(os.path.join(copy, "docs", "details", os.path.basename(PART_FILE)), "w", encoding="utf-8") as handle:
                handle.write(part_text)
        with open(os.path.join(copy, "release", "steps"), "w", encoding="utf-8") as handle:
            handle.write(steps)
        return subprocess.run([sys.executable, "-I", os.path.join(ROOT, "ci", "readme.py"), "check", copy], capture_output=True, text=True, check=False)


class ReadmeChaseOverdueShipmentsTest(unittest.TestCase):
    def test_the_part_names_the_job_the_estimated_arrival_and_the_chased_mark(self):
        text = " ".join(readme().split())
        self.assertIn('the job "Chase overdue shipments"', text)
        self.assertIn("estimated arrival", text)
        self.assertIn("chased", text)
        self.assertIn("asks for no amount and no agreement", text)
        self.assertIn("A reset removes every chased mark", text)

    def test_confirm_states_its_one_limit_after_the_all_together_sentence(self):
        """DW-526: as Approve's limit is stated in the No Undo part, Confirm's is stated right after the sentence that says the marks are
        written all together or not at all, once, in the same paragraph."""
        text = " ".join(readme().split())
        limit = "Confirm has one limit: a write that times out and that the product commits late can leave one shipment marked."
        self.assertEqual(text.count(limit), 1)
        self.assertIn("if one fails, none stays, and the log entry says it failed. " + limit + " The log entry reads", text)
        self.assertEqual(text.count("all together or not at all"), 1)

    def test_the_one_shipment_fewer_after_short_today_is_stated_for_december_11_only_and_no_short_today_figure_of_december_14_is_stated(self):
        """U-232 (2): short today chases one shipment on December 11 and more than one on December 14, so the sentence holds for
        December 11 alone, and the part states no December 14 short today figure."""
        text = " ".join(readme().split())
        self.assertIn("With the as-of date December 11, approving short today first has the same effect on one shipment", text)
        self.assertEqual(text.count("approving short today first"), 1)
        self.assertNotRegex(text, r"(?i)short today[^.]*(December 14|Monday)|(December 14|Monday)[^.]*short today")
        self.assertNotIn("short-today", " ".join(FIGURE.findall(readme())))

    def test_the_part_has_no_code_block_and_no_command_marker(self):
        text = readme()
        self.assertNotIn("```", text)
        self.assertNotIn("ci-run", text)

    def test_the_marker_set_is_exactly_the_figures_of_both_dates_and_the_engines_two_figures_of_the_first(self):
        found = sorted(FIGURE.findall(readme()))
        want = ["supplied/%s/%s/%s" % (as_of, OWNER, name) for as_of in DATES for name in STATED]
        want += ["supplied/%s/%s/%s" % (DATES[0], ENGINE, name) for name in ENGINE_STATED]
        self.assertEqual(found, sorted(want))
        for marker in found:
            _, as_of, owner, name = marker.split("/")
            self.assertIn(name, expected.read(os.path.join(ROOT, "expected"), "supplied", as_of, [owner])[0]["figures"])
        self.assertEqual(DEFINITION.findall(readme()), [(OWNER, OWNER + ".row.overdue")])

    def test_with_steps_0_1_2a_and_3_on_readme_py_reads_every_marker_of_the_part_and_each_matches_with_none_skipped(self):
        done = check("0\n1\n2a\n3\n")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        markers = len(FIGURE.findall(readme()))
        definitions = len(DEFINITION.findall(readme()))
        self.assertEqual((markers, definitions), (len(DATES) * len(STATED) + len(ENGINE_STATED), 1))
        self.assertRegex(done.stdout, r"(?m)^PASS readme: %d figures and %d definitions match .*\(0 skipped" % (markers, definitions))

    def test_with_step_3_off_the_jobs_markers_and_its_definition_are_skipped_and_the_step_1_figures_still_match(self):
        done = check("0\n1\n2a\n")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        skipped = len(DATES) * len(STATED) + len(DEFINITION.findall(readme()))
        self.assertRegex(done.stdout, r"(?m)^PASS readme: %d figures and 0 definitions match .*\(%d skipped" % (len(ENGINE_STATED), skipped))

    def test_a_changed_figure_of_the_part_fails_the_check_naming_the_figure(self):
        value = expected.read(os.path.join(ROOT, "expected"), "supplied", DATES[0], [OWNER])[0]["figures"]["listed.value"]
        whole, cents = value.split(".")
        shown = "${:,}.{}".format(int(whole), cents)
        marker = "<!-- expected: supplied/%s/%s/listed.value -->" % (DATES[0], OWNER)
        self.assertIn(marker + shown, readme())
        wrong = "${:,}.{}".format(int(whole), "%02d" % ((int(cents) + 1) % 100))
        done = check("0\n1\n2a\n3\n", readme().replace(marker + shown, marker + wrong, 1))
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("chase-overdue-shipments/listed.value", done.stdout)

    def test_the_part_names_the_part_by_its_dataset_name_never_as_a_candy_cane(self):
        named = re.findall(r"(?i)\bcandy[\s-]*canes?\b(?:\s*\([^)]*\))?", readme())
        self.assertTrue(named)
        self.assertEqual(set(named), {"Candy Canes (12 ct)"}, named)


if __name__ == "__main__":
    unittest.main()
