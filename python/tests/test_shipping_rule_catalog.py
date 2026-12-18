"""Tier 1: the shipping rule's catalog (OcuDocket.Text.ShippingRule) over `ci/catalogs.py dump`: it holds every key the Friday item
names (the decision, its facts, notes, options, effect, columns and units, and the issue's three keys), the placeholders of each
sentence are the parameters the item gives it, the issue's name and title fit a product field and its analysis text fits the
analysis, the longest agree label fits its button, and the catalog check passes. The figures come from expected/ through the
kind's own item."""
import json
import os
import re
import subprocess
import sys
import unittest
from decimal import Decimal

from tests import test_shipping_rule as support

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CATALOGS = os.path.join(REPO, "ci", "catalogs.py")
PREFIX = "shipping-rule."
HOLE = re.compile(r"\{(\w+)\}")
MOST_AGREE = 34
MOST_RESULT = 46


def run(*args):
    return subprocess.run([sys.executable, "-I", CATALOGS, *args, REPO], capture_output=True, text=True, check=False)


def contract_example():
    """The served shipping rule decision of contract/decisions.json's examples: the one object with the uid and its options."""
    found = []

    def walk(value):
        if isinstance(value, dict):
            if value.get("uid") == "shipping-rule__all" and "options" in value:
                found.append(value)
            for inner in value.values():
                walk(inner)
        elif isinstance(value, list):
            for inner in value:
                walk(inner)

    with open(os.path.join(REPO, "contract", "decisions.json"), encoding="utf-8") as handle:
        walk(json.load(handle))
    assert len(found) == 1, "the contract holds %d served shipping rule decisions" % len(found)
    return found[0]


def keys_of(item):
    """Every catalog key the served item names, as the shape and the analysis read them."""
    found = {PREFIX + "decision.title", PREFIX + "rows.label", PREFIX + "rows.hide", PREFIX + "issue.name", PREFIX + "issue.counted", PREFIX + "issue.text"}
    values = []
    for one in item["facts"]:
        found.add(one["key"])
        found.update(one.get("notes", []))
        values.extend(one["params"].values())
    for one in item["options"]:
        prefix = PREFIX + "option." + one["id"] + "."
        found.update(prefix + part for part in ("name", "agree", "progress", "record"))
        if "recommended" in one["labels"]:
            found.update(prefix + part for part in ("short", "reason"))
        if "leave-as-is" in one["labels"]:
            found.add(prefix + "result")
        found.update(one.get("notes", []))
        found.update(line["key"] for line in one.get("effect", []))
        values.extend(one["params"].values())
        for line in one.get("effect", []):
            values.extend((line["before"], line["after"]))
    found.update(item["rows"]["columns"])
    for row in item["rows"]["rows"]:
        values.extend(row["cells"])
    for value in values:
        if "unit" in value:
            found.update((value["unit"] + ".one", value["unit"] + ".many"))
    return found


def rendered(text, params, entries):
    """The text with its placeholders filled the way the screen writes them: money with a dollar sign and cents, a count with its noun."""
    def one(match):
        value = params[match.group(1)]
        if "money" in value:
            return "${:,.2f}".format(Decimal(value["money"]))
        if "count" in value:
            noun = entries[value["unit"] + (".one" if value["count"] == 1 else ".many")]
            return "{:,} {}".format(value["count"], noun)
        return str(value.get("number", value.get("date")))
    return HOLE.sub(one, text)


class ShippingRuleCatalogTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        dumped = run("dump")
        assert dumped.returncode == 0, dumped.stderr
        cls.entries = {key: text for key, text in json.loads(dumped.stdout).items() if key.startswith(PREFIX)}
        cls.item = support.candidate(support.DATES[0])

    def test_the_catalog_holds_every_key_the_friday_item_names(self):
        wanted = keys_of(self.item)
        self.assertGreater(len(wanted), 40)
        for key in sorted(wanted):
            with self.subTest(key):
                self.assertIn(key, self.entries)

    def test_the_catalog_holds_no_key_the_item_never_names_but_the_issue_and_rows_words(self):
        self.assertEqual(sorted(set(self.entries) - keys_of(self.item)), [])

    def test_the_placeholders_of_each_fact_equal_the_facts_params_and_those_of_each_option_the_options(self):
        for fact in self.item["facts"]:
            with self.subTest(fact["key"]):
                self.assertEqual(set(HOLE.findall(self.entries[fact["key"]])), set(fact["params"]))
        for one in self.item["options"]:
            with self.subTest(one["id"]):
                prefix = PREFIX + "option." + one["id"] + "."
                keys = [prefix + part for part in ("name", "agree", "progress", "record", "short", "reason", "result") if prefix + part in self.entries] + list(one["notes"])
                holes = set()
                for key in keys:
                    holes |= set(HOLE.findall(self.entries[key]))
                self.assertEqual(holes, set(one["params"]))

    def test_the_issue_name_and_counted_text_fit_a_product_field_and_the_analysis_text_fits_the_analysis(self):
        for key in ("issue.name", "issue.counted"):
            with self.subTest(key):
                self.assertLessEqual(len(self.entries[PREFIX + key]), 128)
                self.assertNotRegex(self.entries[PREFIX + key], r"[{}]")
        self.assertLessEqual(len(self.entries[PREFIX + "issue.text"]), 512)

    def test_each_record_text_fits_the_products_option_and_the_title_is_the_quoted_one(self):
        for one in self.item["options"]:
            self.assertLessEqual(len(self.entries[PREFIX + "option." + one["id"] + ".record"]), 512)
        self.assertEqual(self.entries[PREFIX + "decision.title"], "Keep or relax the 3-week shipping rule")

    def test_the_longest_agree_label_and_effect_line_are_the_measured_ones(self):
        agree = [rendered(self.entries[PREFIX + "option." + one["id"] + ".agree"], one["params"], self.entries) for one in self.item["options"]]
        self.assertEqual(agree[0], "Approve")
        self.assertEqual(max(len(label) for label in agree), len(agree[1]))
        self.assertLessEqual(max(len(label) for label in agree), MOST_AGREE)
        lines = [line for one in self.item["options"] for line in one.get("effect", [])]
        self.assertEqual({self.entries[line["key"]] for line in lines}, {"Minimum days"})
        self.assertEqual(rendered("{a}", {"a": lines[0]["before"]}, self.entries), "21 days")
        self.assertEqual(rendered("{a}", {"a": lines[0]["after"]}, self.entries), "14 days")

    def test_the_sentences_that_state_no_money_render_as_the_contracts_example(self):
        example = contract_example()
        served = {one["id"]: one for one in example["options"]}
        self.assertEqual(sorted(served), sorted(one["id"] for one in self.item["options"]))
        for one in self.item["options"]:
            prefix = PREFIX + "option." + one["id"] + "."
            with self.subTest(one["id"]):
                self.assertEqual(rendered(self.entries[prefix + "name"], one["params"], self.entries), served[one["id"]]["name"])
                self.assertEqual(rendered(self.entries[prefix + "progress"], one["params"], self.entries), served[one["id"]]["progressText"])
        keep = self.item["options"][0]
        self.assertEqual(rendered(self.entries[PREFIX + "option.keep-21.reason"], keep["params"], self.entries), served["keep-21"]["reason"])
        self.assertEqual(rendered(self.entries[keep["notes"][0]], keep["params"], self.entries), served["keep-21"]["notes"][0])
        shelf = [one for one in self.item["facts"] if one["key"] == PREFIX + "fact.shelf-life"][0]
        self.assertIn(rendered(self.entries[shelf["key"]], shelf["params"], self.entries), [fact["sentence"] for fact in example["facts"]])

    def test_the_keep_result_is_the_quoted_sentence_with_no_placeholder_and_fits_the_measured_length(self):
        keep = [one for one in self.item["options"] if one["id"] == "keep-21"][0]
        result = self.entries[PREFIX + "option.keep-21.result"]
        self.assertEqual(rendered(result, keep["params"], self.entries), "You kept the 3-week rule. Nothing was changed.")
        self.assertEqual(HOLE.findall(result), [])
        self.assertLessEqual(len(result), MOST_RESULT)
        for one in self.item["options"][1:]:
            self.assertNotIn(PREFIX + "option." + one["id"] + ".result", self.entries)

    def test_the_ellipsis_is_written_as_an_escape_and_the_source_is_ascii(self):
        with open(os.path.join(REPO, "src", "OcuDocket", "Text", "ShippingRule.cls"), "rb") as handle:
            raw = handle.read()
        self.assertTrue(all(byte < 128 for byte in raw))
        self.assertTrue(self.entries[PREFIX + "option.keep-21.progress"].endswith("…"))

    def test_the_catalog_check_passes(self):
        checked = run("check")
        self.assertEqual(checked.returncode, 0, checked.stdout + checked.stderr)


if __name__ == "__main__":
    unittest.main()
