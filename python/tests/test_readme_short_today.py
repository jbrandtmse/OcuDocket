"""Tier 1: the README part of the short today decision (docs/details/38-short-today.md). With steps 0, 1, 2a and 3 on, ci/readme.py reads
every figure and definition marker of the part and finds each equal to expected/ and the catalog, with none skipped; the part states
the rule (with the due-date sentence), both options, the pack list as a plan that changes no stock and the chased shipment (line 22:
the approval marks the shipments not chased yet and a shipment already chased keeps its first time, with the line's four expected
markers), states the shippable figure in units ("<n> units can ship"), and holds no BI text."""
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest

from tests import dataset_cache

ROOT = dataset_cache.ROOT
PART_FILE = os.path.join(ROOT, "docs", "details", "38-short-today.md")
DATES = ("2026-12-11", "2026-12-14")


def readme():
    """The part as it was before it moved to docs/details: without its link-back line and the blank line after it (Story 30.19)."""
    with open(PART_FILE, encoding="utf-8") as handle:
        lines = handle.read().split("\n")
    assert lines[2].startswith("[Back to the README]") and lines[3] == "", lines[:4]
    del lines[2:4]
    return "\n".join(lines)


def words():
    return " ".join(readme().split())


def plain():
    """The part's words with every comment marker taken out, as a reader sees them."""
    return " ".join(re.sub(r"<!--.*?-->", "", readme()).split())


def check(steps, part_text=None):
    """ci/readme.py check over a temporary root that holds the part (or the text given in its place), the expected files, the plug-ins and the
    catalogs, with the steps on."""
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


class ReadmeShortTodayTest(unittest.TestCase):
    def test_with_step_3_on_readme_py_reads_every_marker_of_the_part_and_each_matches_with_none_skipped(self):
        done = check("0\n1\n2a\n3\n")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        markers = len(re.findall(r"<!-- expected: ", readme()))
        definitions = len(re.findall(r"<!-- definition: ", readme()))
        self.assertGreater(markers, 0)
        self.assertGreater(definitions, 0)
        self.assertRegex(done.stdout, r"(?m)^PASS readme: %d figures and %d definitions match .*\(0 skipped" % (markers, definitions))

    def test_a_changed_figure_of_the_part_fails_the_check_naming_the_figure(self):
        marker = "<!-- expected: supplied/2026-12-11/short-today/short-today.part001.by-revenue.ship-value -->"
        changed = re.sub(re.escape(marker) + r"\$([\d,]+)\.(\d)(\d)", lambda match: marker + "$" + match.group(1) + "." + match.group(2) + str((int(match.group(3)) + 1) % 10), readme(), count=1)
        self.assertNotEqual(changed, readme())
        done = check("0\n1\n2a\n3\n", changed)
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("short-today.part001.by-revenue.ship-value", done.stdout)

    def test_with_step_3_off_every_marker_of_the_part_is_skipped(self):
        done = check("0\n1\n2a\n")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        markers = len(re.findall(r"<!-- expected: ", readme())) + len(re.findall(r"<!-- definition: ", readme()))
        self.assertRegex(done.stdout, r"(?m)^PASS readme: 0 figures and 0 definitions match .*\(%d skipped" % markers)

    def test_the_part_has_no_ci_run_block_and_no_bi_text(self):
        self.assertNotIn("ci-run", readme())
        self.assertNotRegex(readme(), r"\bBI\b|business intelligence|DeepSee|analytics|Tableau|Superset")

    def test_every_marker_names_the_kinds_file_or_the_step_3_engine_file(self):
        owners = set(re.findall(r"<!-- expected: [^/\s]+/[^/\s]+/([^/\s]+)/", readme()))
        self.assertEqual(owners, {"short-today", "step-3-engine"})

    def test_both_dates_figures_and_the_chased_figures_are_stated(self):
        for as_of in DATES:
            with self.subTest(as_of):
                for name in ("by-revenue.ship", "by-revenue.ship-value", "by-revenue.wait", "by-revenue.wait-value", "oldest-first.ship", "oldest-first.wait", "chased.shipments", "chased.units"):
                    self.assertIn("<!-- expected: supplied/%s/short-today/short-today.part001.%s -->" % (as_of, name), readme())

    def test_the_part_states_the_rule_both_options_the_plan_and_the_chase(self):
        text = words()
        for phrase in (
            "The pack list is a plan; stock on hand does not change.",
            "(leave as is)",
            "(recommended)",
            "the walk goes on to the next line",
            "A due line that needs none of the part always ships",
            "See the pack list",
            "marks as chased each shipment on the way",
            "the same shipments its rows mark as overdue",
            "carries the part, is overdue and is not chased yet.",
            "Overdue means on the way at least as long as the longest delivery on record",
            "A shipment already chased, for example by the job \"Chase overdue shipments\",",
            "An order counts as due on the date the store requested, because OcuDocket takes the requested dates as the promise to the store",
            "It asks for no amount",
            "when the units of Candy Canes (12 ct) it needs fit",
            "the units of Candy Canes (12 ct) it needs, its revenue and its revenue per unit",
        ):
            with self.subTest(phrase):
                self.assertIn(phrase, text)
        for phrase in (
            "per unit of Candy Canes (12 ct)",
            "one part is short today: Candy Canes (12 ct).",
            "440 units of Candy Canes (12 ct)",
        ):
            with self.subTest(phrase):
                self.assertIn(phrase, plain())
        self.assertNotIn("requested delivery date", text)

    def test_line_22_starts_with_the_chase_sentence_and_keeps_the_first_chased_time(self):
        lines = readme().splitlines()
        self.assertEqual(len(lines), 22)
        self.assertTrue(lines[21].startswith("Approving either option also marks as chased each shipment on the way that carries the part, is overdue and is not chased yet."), lines[21])
        self.assertIn("keeps the time it was first chased, and the approval does not count it", lines[21])
        self.assertEqual(lines[21].count("<!-- expected: "), 4, lines[21])

    def test_line_22_says_what_the_approval_marks_for_each_date(self):
        line = readme().splitlines()[21]
        self.assertIn("As of Friday, December 11, 2026, the approval marks <!-- expected:", line)
        self.assertIn("As of Monday, December 14, 2026, it marks <!-- expected:", line)
        self.assertNotIn("that is", line)
        self.assertNotIn("it is ", line)

    def test_the_part_names_of_the_short_part_come_from_the_catalog_behind_two_definition_markers(self):
        marker = "<!-- definition: short-today short-today.part001.one -->Candy Canes (12 ct)<!-- /definition -->"
        self.assertEqual(readme().count(marker), 2)
        lines = readme().splitlines()
        self.assertIn("one part is short today: " + marker + ".", lines[2])
        self.assertIn('"Pack by revenue per unit of ' + marker + '" (recommended)', lines[11])

    def test_the_shippable_figure_is_stated_in_units(self):
        self.assertRegex(words(), r"short-today\.part001\.shippable -->[\d,]+ units can ship")

    def test_the_part_names_the_part_by_its_dataset_name_never_as_a_candy_cane(self):
        named = re.findall(r"(?i)\bcandy\s+canes?\b(?:\s*\([^)]*\))?", readme())
        self.assertTrue(named)
        self.assertEqual(set(named), {"Candy Canes (12 ct)"}, named)


if __name__ == "__main__":
    unittest.main()
