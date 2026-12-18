"""Tier 1: the README part of the move suppliers decision (docs/details/39-move-suppliers.md). With steps 0, 1, 2a and 3 on, ci/readme.py
reads every figure and definition marker of the part and finds each equal to expected/ and the catalog, with none skipped; the part
states the decision, its rule and setting, its three options, its three notes and what Approve changes, for both as-of dates, and
holds no BI text."""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest

from ocudocket.kinds import move_suppliers, stop_buying
from tests import dataset_cache
from tests import test_move_suppliers as support
from tests import test_move_suppliers_plan as plan_support
from tests.test_readme_humidity import catalog

ROOT = dataset_cache.ROOT
PART_FILE = os.path.join(ROOT, "docs", "details", "39-move-suppliers.md")
DATES = ("2026-12-11", "2026-12-14")
OWNER = "move-suppliers"
SHIPPED = "An order whose supplier changes may also hold lines that the earlier supplier has already shipped or delivered, and those shipments and deliveries stay recorded against that supplier."


def readme():
    """The part as it was before it moved to docs/details: without its link-back line and the blank line after it (Story 30.19)."""
    with open(PART_FILE, encoding="utf-8") as handle:
        lines = handle.read().split("\n")
    assert lines[2].startswith("[Back to the README]") and lines[3] == "", lines[:4]
    del lines[2:4]
    return "\n".join(lines)


def figure(as_of, owner, name):
    """A figure of expected/supplied/<as of>/<owner>.json."""
    with open(os.path.join(ROOT, "expected", "supplied", as_of, owner + ".json"), encoding="utf-8") as handle:
        return json.load(handle)["figures"][name]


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


def stop_buying_cancel_sentence():
    """The sentence of the part that says what approving the stop buying decision's Cancel option does to this decision's money at
    risk (U-278, option A): its two quoted names are the catalog's, and it states no figure."""
    texts = catalog()
    option = texts["stop-buying.option.cancel.name"].replace("{linesShort}", "lines")
    return 'Approving "%s" in "%s" cancels some of these lines, so this decision\'s money at risk is lower after it.' % (option, texts["stop-buying.decision.title"])


class ReadmeMoveSuppliersTest(unittest.TestCase):
    def test_with_step_3_on_readme_py_reads_every_marker_of_the_part_and_each_matches_with_none_skipped(self):
        done = check("0\n1\n2a\n3\n")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        markers = len(re.findall(r"<!-- expected: ", readme()))
        definitions = len(re.findall(r"<!-- definition: ", readme()))
        self.assertGreater(markers, 0)
        self.assertGreater(definitions, 0)
        self.assertRegex(done.stdout, r"(?m)^PASS readme: %d figures and %d definitions match .*\(0 skipped" % (markers, definitions))

    def test_a_changed_figure_of_the_part_fails_the_check_naming_the_figure(self):
        marker = "<!-- expected: supplied/2026-12-11/move-suppliers/move-suppliers.move-short.after -->"
        changed = re.sub(re.escape(marker) + r"\$([\d,]+)\.(\d)(\d)", lambda match: marker + "$" + match.group(1) + "." + match.group(2) + str((int(match.group(3)) + 1) % 10), readme(), count=1)
        self.assertNotEqual(changed, readme())
        done = check("0\n1\n2a\n3\n", changed)
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("move-suppliers.move-short.after", done.stdout)

    def test_a_changed_word_of_a_definition_fails_the_check(self):
        changed = readme().replace("Nothing in the data says an order can be moved.", "Nothing in the data says an order can move.", 1)
        self.assertNotEqual(changed, readme())
        done = check("0\n1\n2a\n3\n", changed)
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("move-suppliers.note.can-move", done.stdout)

    def test_with_step_3_off_every_marker_of_the_part_is_skipped(self):
        done = check("0\n1\n2a\n")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        markers = len(re.findall(r"<!-- expected: ", readme())) + len(re.findall(r"<!-- definition: ", readme()))
        self.assertRegex(done.stdout, r"(?m)^PASS readme: 0 figures and 0 definitions match .*\(%d skipped" % markers)

    def test_the_part_has_no_ci_run_block_and_no_bi_text(self):
        self.assertNotIn("ci-run", readme())
        self.assertNotRegex(readme(), r"\bBI\b|business intelligence|DeepSee|analytics|Tableau|Superset")

    def test_every_marker_names_the_kinds_file(self):
        owners = set(re.findall(r"<!-- expected: [^/\s]+/[^/\s]+/([^/\s]+)/", readme()))
        self.assertEqual(owners, {OWNER})

    def test_both_dates_figures_are_stated(self):
        for as_of in DATES:
            with self.subTest(as_of):
                for name in ("move-short.lines", "move-short.value", "move-short.after", "move-all.lines", "move-all.value", "move-all.after"):
                    self.assertIn("<!-- expected: supplied/%s/move-suppliers/move-suppliers.%s -->" % (as_of, name), readme())

    def test_the_part_names_the_decision_its_three_options_and_its_three_notes(self):
        keys = set(re.findall(r"<!-- definition: move-suppliers (\S+) -->", readme()))
        self.assertEqual(
            keys,
            {
                "move-suppliers.decision.title",
                "move-suppliers.setting.name",
                "move-suppliers.option.move-short.name",
                "move-suppliers.option.move-all.name",
                "move-suppliers.option.keep.name",
                "move-suppliers.note.price",
                "move-suppliers.note.can-move",
                "move-suppliers.note.risk",
                "move-suppliers.sup-0002.name",
                "move-suppliers.sup-0005.name",
                "move-suppliers.sup-0006.name",
            },
        )

    def test_the_suppliers_named_are_the_unreliable_ones_and_the_supplier_choice_of_the_expected_files(self):
        named = re.findall(r"<!-- definition: move-suppliers move-suppliers\.(sup-[0-9]+)\.name -->", readme())
        for as_of in DATES:
            with self.subTest(as_of):
                unreliable = figure(as_of, OWNER, "move-suppliers.unreliable").split()
                self.assertEqual(len(unreliable), 2)
                self.assertEqual([one.upper() for one in named], unreliable + [figure(as_of, "step-3-engine", "supplier-choice.supplier")])
        self.assertIn("two suppliers are below the line", readme())

    def test_the_part_states_the_rule_the_options_and_what_approve_changes(self):
        text = words()
        for phrase in (
            "The setting is a whole number of percent, from none to all of a supplier's deliveries, and %d until it is changed" % move_suppliers.DEFAULT_SHARE,
            "never unreliable",
            "(recommended)",
            "It asks first, because it is at or above the large amount",
            "An order whose lines on order all move changes its supplier",
            "A line whose order also holds a line that stays moves to an order that the chosen supplier already has",
            "keeps its requested ship and delivery dates",
            SHIPPED,
            "the executor puts back the orders and lines it changed, in reverse order, and the action is logged as failed",
            "a write that times out and that the product commits late can leave one order or line changed",
            "Approving \"Leave as is\" changes nothing",
        ):
            with self.subTest(phrase):
                self.assertIn(phrase, text)

    def test_the_part_says_once_in_the_first_paragraph_that_approving_the_stop_buying_cancel_option_lowers_the_money_at_risk(self):
        sentence = stop_buying_cancel_sentence()
        self.assertEqual(sentence, 'Approving "Cancel the lines" in "Stop buying parts that are already covered" cancels some of these lines, so this decision\'s money at risk is lower after it.')
        self.assertEqual(words().count(sentence), 1)
        paragraph = " ".join(readme().split("\n\n")[1].split())
        self.assertTrue(paragraph.startswith("Step 3 lists one decision"), paragraph)
        self.assertTrue(paragraph.endswith(sentence), "the sentence closes the paragraph that states the money at risk")

    def test_the_sentence_is_true_the_money_at_risk_falls_after_the_stop_buying_cancel_plan_and_stays_after_defer_and_keep_on_both_dates(self):
        data = support.tables()
        for as_of in support.DATES:
            with self.subTest(as_of):
                before = plan_support.at_risk(data, as_of)
                self.assertGreater(float(before), 0)

                def after(option):
                    plan = stop_buying.plan(data, plan_support.context(as_of), None, option)
                    return plan_support.at_risk(plan_support.applied(data, plan), as_of)

                self.assertLess(float(after("cancel")), float(before))
                self.assertEqual(after("defer"), before)
                self.assertEqual(after("keep"), before)

    def test_the_part_holds_no_dollar_figure_outside_an_expected_marker(self):
        text = readme()
        for found in re.finditer(r"\$\d", text):
            before = text[: found.start()]
            self.assertTrue(before.endswith("-->") and before.rsplit("<!--", 1)[1].startswith(" expected: "), text[max(0, found.start() - 60) : found.start() + 20])

    def test_the_part_says_once_that_shipped_and_delivered_lines_stay_with_the_earlier_supplier(self):
        text = words()
        self.assertEqual(text.count(SHIPPED), 1)
        self.assertNotIn("Shipments already sent keep their supplier", text)


if __name__ == "__main__":
    unittest.main()
