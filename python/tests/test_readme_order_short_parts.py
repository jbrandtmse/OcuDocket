"""Tier 1: the README part of the order short parts decision (docs/details/39-order-short-parts.md). With steps 0, 1, 2a and 3 on,
ci/readme.py reads every figure and definition marker of the part and finds each equal to expected/ and the catalog, with none
skipped; the part states the order-by rule, the three options with their effect, the forecast note, the supplier and what Approve
creates, and holds no BI text. The paragraph on what Approve creates names each ordered part (part008, part004) by its dataset name,
at least twice, right after that part's full-cost figure, and in no shorter form; the names are read from the supplied dataset (the
host cache that `python3 -I ci/dataset.py fetch` fills) through test_order_short_parts_catalog.name_of."""
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest

from tests import dataset_cache
from tests.test_order_short_parts_catalog import name_of

ROOT = dataset_cache.ROOT
PART_FILE = os.path.join(ROOT, "docs", "details", "39-order-short-parts.md")
DATES = ("2026-12-11", "2026-12-14")


def readme():
    with open(PART_FILE, encoding="utf-8") as handle:
        return handle.read()


def words():
    return " ".join(readme().split())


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


class ReadmeOrderShortPartsTest(unittest.TestCase):
    def test_with_step_3_on_readme_py_reads_every_marker_of_the_part_and_each_matches_with_none_skipped(self):
        done = check("0\n1\n2a\n3\n")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        markers = len(re.findall(r"<!-- expected: ", readme()))
        definitions = len(re.findall(r"<!-- definition: ", readme()))
        self.assertGreater(markers, 0)
        self.assertGreater(definitions, 0)
        self.assertRegex(done.stdout, r"(?m)^PASS readme: %d figures and %d definitions match .*\(0 skipped" % (markers, definitions))

    def test_a_changed_figure_of_the_part_fails_the_check_naming_the_figure(self):
        marker = "<!-- expected: supplied/2026-12-11/order-short-parts/order-short-parts.full.cost -->"
        changed = re.sub(re.escape(marker) + r"\$([\d,]+)\.(\d)(\d)", lambda match: marker + "$" + match.group(1) + "." + match.group(2) + str((int(match.group(3)) + 1) % 10), readme(), count=1)
        self.assertNotEqual(changed, readme())
        done = check("0\n1\n2a\n3\n", changed)
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("order-short-parts.full.cost", done.stdout)

    def test_with_step_3_off_every_marker_of_the_part_is_skipped(self):
        done = check("0\n1\n2a\n")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        step_3 = len(re.findall(r"<!-- expected: [^/\s]+/[^/\s]+/(?:order-short-parts|step-3-engine)/", readme())) + len(re.findall(r"<!-- definition: ", readme()))
        markers = step_3
        self.assertRegex(done.stdout, r"(?m)^PASS readme: \d+ figures and 0 definitions match .*\(%d skipped" % markers)

    def test_the_part_has_no_ci_run_block_and_no_bi_text(self):
        self.assertNotIn("ci-run", readme())
        self.assertNotRegex(readme(), r"\bBI\b|business intelligence|DeepSee|analytics|Tableau|Superset")

    def test_every_marker_names_the_kinds_file_or_an_engine_file(self):
        owners = set(re.findall(r"<!-- expected: [^/\s]+/[^/\s]+/([^/\s]+)/", readme()))
        self.assertEqual(owners, {"order-short-parts", "step-3-engine", "step-2a-engine", "step-1-engine"})

    def test_both_dates_figures_are_stated(self):
        for as_of in DATES:
            with self.subTest(as_of):
                for name in ("full.units", "full.cost", "cautious.units", "cautious.cost", "cautious.remaining"):
                    self.assertIn("<!-- expected: supplied/%s/order-short-parts/order-short-parts.%s -->" % (as_of, name), readme())

    def test_the_part_states_the_rule_the_options_the_forecast_and_what_approve_creates(self):
        text = words()
        for phrase in (
            "too soon for any order",
            "(recommended when it costs less than the revenue it protects)",
            "(cautious)",
            "(leave as is)",
            "The cautious order is offered only when it orders something and less than the full order; otherwise \"Order nothing\" is the cautious choice.",
            "no part is short on a day through December 31 that an order placed that day can cover, so the decision offers the full order and \"Order nothing\", which says so with the first short day an order can cover.",
            "Forecast revenue not built",
            "If nothing is ordered, about <!-- expected: supplied/2026-12-11/order-short-parts/order-short-parts.not-built -->",
            "It asks first, because it is at or above the large amount.",
            "The shortfall rests on the demand forecast",
            "one purchase order for each part it orders",
            "reads back every order and line it creates",
            "deletes every created order and line in reverse order",
            "A part that has no single unit price in the data is not ordered",
        ):
            with self.subTest(phrase):
                self.assertIn(phrase, text)

    def test_what_approve_creates_names_the_ordered_parts_by_their_dataset_names(self):
        paragraph = next(block for block in readme().split("\n") if block.startswith("Approving the full or the cautious order"))
        for code in ("part008", "part004"):
            name = name_of(code)
            noun = re.sub(r"\s*\([^)]*\)$", "", name).split()[-1]
            with self.subTest(name):
                self.assertGreaterEqual(paragraph.count(name), 2, name)
                mentions = len(re.findall(r"(?i)\b%s\b" % re.escape(noun), paragraph))
                self.assertEqual(mentions, paragraph.count(name), "every mention of %s is the dataset name %s" % (noun, name))
                self.assertRegex(paragraph, r"order-short-parts\.%s\.full-cost -->\$[\d,.]+ for %s" % (code, re.escape(name)))
        self.assertNotRegex(paragraph, r"\bthe Santas\b")


if __name__ == "__main__":
    unittest.main()
