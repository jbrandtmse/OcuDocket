"""Tier 1: the stop buying catalog (OcuDocket.Text.StopBuying) over `ci/catalogs.py dump`: it holds every key the Friday item names (the
decision, its facts, notes, options, effect, columns and units, and the issue's three keys) and no other, the placeholders of each
sentence are parameters of the item, the issue's name and title fit a product field and its analysis text fits the analysis, the title
and the short form are the quoted words, and no text suggests another part. The figures come from expected/ through the kind's own
item. Cancel's result sentence is the one key the item does not name, and the effect line fits the press record's budget."""
import datetime
import json
import os
import re
import subprocess
import sys
import unittest
from decimal import Decimal

from tests import test_stop_buying as support

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CATALOGS = os.path.join(REPO, "ci", "catalogs.py")
PREFIX = "stop-buying."
HOLE = re.compile(r"\{(\w+)\}")
# The longest agree label this kind serves on the supplied dates: the cancel label, 43 characters on December 11 and on December 14.
MOST_AGREE = 43
MOST_NAME = 64
RESULT = PREFIX + "option.cancel.result"
MOST_EFFECT_NAME = 80
MOST_EFFECT_TEXT = 32
MOST_EFFECT_LINE = 250


def run(*args):
    return subprocess.run([sys.executable, "-I", CATALOGS, *args, REPO], capture_output=True, text=True, check=False)


def contract_example(state="open"):
    """The served stop buying decision of contract/decisions.json's example in the state."""
    found = []

    def walk(value):
        if isinstance(value, dict):
            if value.get("uid") == "stop-buying__all" and value.get("state") == state and "options" in value:
                found.append(value)
            for inner in value.values():
                walk(inner)
        elif isinstance(value, list):
            for inner in value:
                walk(inner)

    with open(os.path.join(REPO, "contract", "decisions.json"), encoding="utf-8") as handle:
        walk(json.load(handle))
    assert len(found) == 1, "the contract holds %d %s served stop buying decisions" % (len(found), state)
    return found[0]


def keys_of(item):
    """Every catalog key the served item names, as the shape and the analysis read them."""
    found = {PREFIX + "decision.title", PREFIX + "rows.label", PREFIX + "rows.hide", PREFIX + "issue.name", PREFIX + "issue.counted", PREFIX + "issue.text"}
    values = list(item["params"].values())
    for one in item["facts"]:
        found.add(one["key"])
        found.update(one.get("notes", []))
        values.extend(one.get("params", {}).values())
    for one in item["options"]:
        prefix = PREFIX + "option." + one["id"] + "."
        found.update(prefix + part for part in ("name", "agree", "progress", "record"))
        if "recommended" in one["labels"]:
            found.update(prefix + part for part in ("short", "reason"))
        found.update(one.get("notes", []))
        found.update(line["key"] for line in one.get("effect", []))
        for line in one.get("effect", []):
            values.extend((line["before"], line["after"]))
    found.update(item["rows"]["columns"])
    for row in item["rows"]["rows"]:
        values.extend(row["cells"])
    for value in values:
        if "unit" in value:
            found.update((value["unit"] + ".one", value["unit"] + ".many"))
    return found


def shown(value, entries):
    """A typed value as the screen writes it: money with a dollar sign and cents, a count with its noun, a date as weekday, month, day and year."""
    if "money" in value:
        return "${:,.2f}".format(Decimal(value["money"]))
    if "count" in value:
        noun = entries[value["unit"] + (".one" if value["count"] == 1 else ".many")]
        return "{:,} {}".format(value["count"], noun)
    if "date" in value:
        day = datetime.date.fromisoformat(value["date"])
        return "%s, %s %d, %d" % (day.strftime("%A"), day.strftime("%B"), day.day, day.year)
    return str(value["number"])


def rendered(text, params, entries):
    return HOLE.sub(lambda match: shown(params[match.group(1)], entries), text)


class StopBuyingCatalogTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        dumped = run("dump")
        assert dumped.returncode == 0, dumped.stderr
        cls.entries = {key: text for key, text in json.loads(dumped.stdout).items() if key.startswith(PREFIX)}
        cls.item = support.candidate(support.DATES[0])
        cls.own = support.figures_of(support.DATES[0], support.OWNER)
        cls.engine = support.figures_of(support.DATES[0], support.STEP_2A)

    def sentence(self, key, extra=None):
        return rendered(self.entries[key], dict(self.item["params"], **(extra or {})), self.entries)

    def test_the_catalog_holds_every_key_the_friday_item_names_and_no_other(self):
        wanted = keys_of(self.item)
        self.assertGreater(len(wanted), 35)
        for key in sorted(wanted):
            with self.subTest(key):
                self.assertIn(key, self.entries)
        self.assertEqual(sorted(set(self.entries) - wanted), [RESULT])

    def test_only_cancel_holds_a_result_sentence_and_it_renders_word_for_word(self):
        self.assertEqual([key for key in self.entries if key.endswith(".result")], [RESULT])
        self.assertEqual(self.entries[RESULT], "You canceled {lines}.")
        self.assertEqual(self.sentence(RESULT), "You canceled %d purchase order lines." % self.own["stop-buying.stoppable.lines"])

    def test_the_effect_line_fits_the_press_records_budget_on_both_dates(self):
        for as_of in support.DATES:
            item = support.candidate(as_of)
            for option in item["options"]:
                for line in option["effect"]:
                    name = self.entries[line["key"]]
                    served = {"name": name}
                    for side in ("before", "after"):
                        written = shown(line[side], self.entries)
                        self.assertLessEqual(len(written), MOST_EFFECT_TEXT, as_of)
                        served[side] = {"text": written, "value": line[side]["money"]}
                    self.assertLessEqual(len(name), MOST_EFFECT_NAME, as_of)
                    self.assertLessEqual(len(json.dumps(served, separators=(",", ":"))), MOST_EFFECT_LINE, as_of)

    def test_every_placeholder_is_a_parameter_of_the_item_and_each_is_used_somewhere(self):
        used = set()
        for key, text in self.entries.items():
            holes = set(HOLE.findall(text))
            used |= holes
            with self.subTest(key):
                self.assertLessEqual(holes, set(self.item["params"]))
        self.assertEqual(used, set(self.item["params"]))

    def test_the_issue_name_and_counted_text_fit_a_product_field_and_the_analysis_text_fits_the_analysis(self):
        for key in ("issue.name", "issue.counted"):
            with self.subTest(key):
                self.assertLessEqual(len(self.entries[PREFIX + key]), 128)
                self.assertNotRegex(self.entries[PREFIX + key], r"[{}]")
        self.assertLessEqual(len(self.entries[PREFIX + "issue.text"]), 512)
        self.assertNotRegex(self.entries[PREFIX + "issue.text"], r"[{}]")

    def test_the_title_and_the_short_form_are_the_quoted_words(self):
        self.assertEqual(self.entries[PREFIX + "decision.title"], "Stop buying parts that are already covered")
        lines = self.own["stop-buying.stoppable.lines"]
        self.assertEqual(self.sentence(PREFIX + "option.cancel.short"), "Cancel %d purchase order lines" % lines)
        self.assertEqual(self.entries[PREFIX + "rows.label"], "See the lines")

    def test_the_facts_state_the_figures_of_the_files(self):
        covered = self.engine["supply.covered.on-order.lines"]
        first = self.sentence(PREFIX + "fact.on-order")
        self.assertEqual(
            first,
            "Value on order for %d parts that are already covered through Sunday, January 31, 2027: %d purchase order lines for {:,} units.".format(
                self.engine["supply.covered.on-order.units"]
            )
            % (self.own["stop-buying.covered.parts"], covered),
        )
        second = self.sentence(PREFIX + "fact.stoppable")
        self.assertIn("%d purchase order lines" % self.own["stop-buying.stoppable.lines"], second)
        self.assertIn("{:,} units".format(self.own["stop-buying.stoppable.units"]), second)
        self.assertIn("${:,.2f}".format(Decimal(self.own["stop-buying.stoppable.value"])), second)

    def test_the_reason_is_computed_from_the_numbers_of_the_item(self):
        reason = self.sentence(PREFIX + "option.cancel.reason")
        self.assertIn("%d parts" % self.own["stop-buying.covered.parts"], reason)
        self.assertIn("%d purchase order lines" % self.own["stop-buying.stoppable.lines"], reason)
        self.assertIn("${:,.2f}".format(Decimal(self.own["stop-buying.stoppable.value"])), reason)
        self.assertIn("Sunday, January 31, 2027", reason)

    def test_no_text_suggests_another_part(self):
        for key, text in self.entries.items():
            with self.subTest(key):
                self.assertNotRegex(text, r"(?i)substitut|alternat|instead of|replacement")

    def test_each_name_fits_the_products_option_name_and_each_record_text_its_description(self):
        for as_of in support.DATES:
            item = support.candidate(as_of)
            for one in item["options"]:
                prefix = PREFIX + "option." + one["id"] + "."
                with self.subTest(as_of=as_of, option=one["id"]):
                    self.assertLessEqual(len(rendered(self.entries[prefix + "name"], item["params"], self.entries)), MOST_NAME)
                    self.assertLessEqual(len(rendered(self.entries[prefix + "record"], item["params"], self.entries)), 512)
                    self.assertLessEqual(len(rendered(self.entries[prefix + "agree"], item["params"], self.entries)), MOST_AGREE)

    def test_the_sentences_the_contract_serves_as_an_example_render_the_same(self):
        example = contract_example()
        served = {one["id"]: one for one in example["options"]}
        self.assertEqual(sorted(served), [one["id"] for one in self.item["options"]])
        for one in ("cancel", "defer", "keep"):
            prefix = PREFIX + "option." + one + "."
            with self.subTest(one):
                self.assertEqual(self.sentence(prefix + "agree"), served[one]["agreeLabel"])
                self.assertEqual(self.sentence(prefix + "progress"), served[one]["progressText"])
        self.assertEqual(self.sentence(PREFIX + "fact.on-order"), example["facts"][0]["sentence"])
        self.assertEqual(self.sentence(PREFIX + "option.keep.name"), served["keep"]["name"])
        self.assertEqual(self.sentence(PREFIX + "note.keep"), served["keep"]["notes"][0])
        self.assertEqual(self.entries[PREFIX + "effect.on-order"], served["cancel"]["effect"][0]["name"])
        self.assertEqual(self.entries[PREFIX + "rows.hide"], example["rows"]["hideLabel"])

    def test_the_failed_example_carries_the_same_fact_sentence_and_agree_labels(self):
        example = contract_example("failed")
        served = {one["id"]: one for one in example["options"]}
        self.assertEqual(self.sentence(PREFIX + "fact.on-order"), example["facts"][0]["sentence"])
        for one in ("cancel", "defer"):
            with self.subTest(one):
                self.assertEqual(self.sentence(PREFIX + "option." + one + ".agree"), served[one]["agreeLabel"])

    def test_the_notes_are_the_three_assumptions(self):
        self.assertIn("demand forecast", self.entries[PREFIX + "note.forecast"])
        self.assertIn("no expiry date", self.entries[PREFIX + "note.expiry"])
        self.assertIn("canceled", self.entries[PREFIX + "note.cancel"])
        self.assertEqual(
            self.sentence(PREFIX + "note.defer"),
            "Nothing in the data says an order can be deferred, or at what cost. The deferred lines still arrive after Sunday, January 31, 2027.",
        )

    def test_cancel_and_defer_name_the_lines_and_defer_names_the_horizon_it_moves_them_past(self):
        lines = "%d lines" % self.own["stop-buying.stoppable.lines"]
        horizon = shown(self.item["params"]["horizon"], self.entries)
        cancel, defer = self.sentence(PREFIX + "option.cancel.name"), self.sentence(PREFIX + "option.defer.name")
        self.assertIn(lines, cancel)
        self.assertIn(lines, defer)
        self.assertIn("after " + horizon, defer)
        self.assertNotIn(horizon, cancel)

    def test_the_ellipsis_is_written_as_an_escape_and_the_source_is_ascii(self):
        with open(os.path.join(REPO, "src", "OcuDocket", "Text", "StopBuying.cls"), "rb") as handle:
            raw = handle.read()
        self.assertTrue(all(byte < 128 for byte in raw))
        self.assertTrue(self.entries[PREFIX + "option.cancel.progress"].endswith("\u2026"))

    def test_the_catalog_check_passes(self):
        checked = run("check")
        self.assertEqual(checked.returncode, 0, checked.stdout + checked.stderr)


if __name__ == "__main__":
    unittest.main()
