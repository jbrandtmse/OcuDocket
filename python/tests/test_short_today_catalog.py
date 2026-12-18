"""Tier 1: the short today catalog (OcuDocket.Text.ShortToday) over `ci/catalogs.py dump`: it holds every key the Friday item names, the
five keys of every part of the supplied dataset's bill of materials and the one fallback key, and no other. Each placeholder is a
parameter of the item and each parameter is used, the title and the short form are the quoted words, every sentence fits the product
field it is written to, every part renders its own title (and a part with no words renders the fallback), each part's .one is the
dataset's name of it, its title is its .many and " are short today" (" is" for a mass noun), its two pack list headings are built
from .one and .many, and the catalog check passes. A key parameter is rendered by the rule of OcuDocket.Flow.Shape KeyText. The figures come from expected/ through the kind's
own item."""
import datetime
import os
import re
import subprocess
import sys
import json
import unittest
from decimal import Decimal

from ocudocket.engine import need
from ocudocket.kinds import short_today
from tests import test_short_today as support
from tests.test_order_short_parts_catalog import name_of

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CATALOGS = os.path.join(REPO, "ci", "catalogs.py")
CLASS = os.path.join(REPO, "src", "OcuDocket", "Text", "ShortToday.cls")
PREFIX = "short-today."
FALLBACK = PREFIX + "subject.fallback"
HOLE = re.compile(r"\{(\w+)\}")
MOST_AGREE = 34
MOST_NAME = 64
MOST_TITLE = 128
MASS_NOUNS = ("PART002", "PART009")


def run(*args):
    return subprocess.run([sys.executable, "-I", CATALOGS, *args, REPO], capture_output=True, text=True, check=False)


def parts_of_the_dataset():
    """Every part of the supplied dataset's bill of materials that is not an alternate, read from the dataset."""
    return sorted({row["part"] for row in need.bill_of_materials(support.tables()) if not row["alternate"]})


def part_keys(part):
    return ["%s%s.%s" % (PREFIX, part.lower(), name) for name in ("title", "one", "many", "needed", "per-unit")]


def keys_of(item):
    """Every catalog key the served item names, as the shape and the analysis read them (the key parameters through their own part)."""
    found = {PREFIX + "decision.title", PREFIX + "rows.label", PREFIX + "rows.hide", PREFIX + "issue.name", PREFIX + "issue.counted", PREFIX + "issue.text"}
    values = list(item["params"].values())
    for one in item["facts"]:
        found.add(one["key"])
        values.extend(one.get("params", {}).values())
    for one in item["options"]:
        prefix = PREFIX + "option." + one["id"] + "."
        found.update(prefix + part for part in ("name", "agree", "progress", "record", "short", "reason", "result"))
        values.extend(one["params"].values())
    found.update(item["rows"]["columns"])
    for row in item["rows"]["rows"]:
        values.extend(row["cells"])
    for value in values:
        if "unit" in value:
            found.update((value["unit"] + ".one", value["unit"] + ".many"))
        if "key" in value:
            found.add(value["key"])
    return found


def shown(value, entries):
    """A typed value as the screen writes it: money with a dollar sign and cents, a count with its noun, a date as weekday, month, day
    and year, a number with its thousands separators, and a key as KeyText serves it: its own text when the catalog holds it, the unit
    word of a .one or .many key the catalog does not hold, otherwise the fallback."""
    if "money" in value:
        return "${:,.2f}".format(Decimal(value["money"]))
    if "count" in value:
        noun = entries[value["unit"] + (".one" if value["count"] == 1 else ".many")]
        return "{:,} {}".format(value["count"], noun)
    if "date" in value:
        day = datetime.date.fromisoformat(value["date"])
        return "%s, %s %d, %d" % (day.strftime("%A"), day.strftime("%B"), day.day, day.year)
    if "key" in value:
        key = value["key"]
        if key.startswith(PREFIX) and key in entries:
            return entries[key]
        last = key.rsplit(".", 1)[-1]
        if last in ("one", "many") and PREFIX + "unit." + last in entries:
            return entries[PREFIX + "unit." + last]
        return entries[FALLBACK]
    return "{:,}".format(value["number"])


def rendered(text, params, entries):
    return HOLE.sub(lambda match: shown(params[match.group(1)], entries), text)


class ShortTodayCatalogTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        dumped = run("dump")
        assert dumped.returncode == 0, dumped.stderr
        cls.entries = {key: text for key, text in json.loads(dumped.stdout).items() if key.startswith(PREFIX)}
        cls.item = support.candidate(support.DATES[0])
        cls.parts = parts_of_the_dataset()

    def options(self):
        return {one["id"]: one for one in self.item["options"]}

    def scope(self, key):
        """The parameters a sentence of the key may use: the item's, and an option's own for a key of that option."""
        params = dict(self.item["params"])
        for option_id, one in self.options().items():
            if key.startswith(PREFIX + "option." + option_id + "."):
                params.update(one["params"])
        return params

    def sentence(self, key):
        return rendered(self.entries[key], self.scope(key), self.entries)

    def test_the_catalog_holds_exactly_the_keys_of_the_friday_item_every_part_and_the_fallback(self):
        wanted = keys_of(self.item) | {key for part in self.parts for key in part_keys(part)} | {FALLBACK, PREFIX + "col.needed", PREFIX + "col.per-unit"}
        self.assertGreater(len(wanted), 40)
        for key in sorted(wanted):
            with self.subTest(key):
                self.assertIn(key, self.entries)
        self.assertEqual(sorted(set(self.entries) - wanted), [])

    def test_every_placeholder_is_a_parameter_in_scope_and_each_parameter_is_used_somewhere(self):
        used = set()
        for key, text in self.entries.items():
            holes = set(HOLE.findall(text))
            used |= holes
            with self.subTest(key):
                self.assertLessEqual(holes, set(self.scope(key)))
        every = set(self.item["params"])
        for one in self.item["options"]:
            every |= set(one["params"])
        self.assertEqual(used, every)

    def test_the_title_and_the_short_forms_are_the_quoted_words(self):
        title = rendered(self.entries[PREFIX + "decision.title"], self.item["params"], self.entries)
        self.assertEqual(title, "Candy Canes (12 ct) are short today")
        revenue = support.option(self.item, "by-revenue")
        self.assertEqual(
            self.sentence(PREFIX + "option.by-revenue.short"),
            "Pack first the orders that earn the most per unit of Candy Canes (12 ct): %d lines ship, %d wait"
            % (support.named(support.DATES[0], "by-revenue.ship"), support.named(support.DATES[0], "by-revenue.wait")),
        )
        self.assertEqual(
            self.sentence(PREFIX + "option.oldest-first.short"),
            "Pack the oldest orders first: %d lines ship, %d wait"
            % (support.named(support.DATES[0], "oldest-first.ship"), support.named(support.DATES[0], "oldest-first.wait")),
        )
        self.assertEqual(self.sentence(PREFIX + "option.by-revenue.name"), "Pack by revenue per unit of Candy Canes (12 ct)")
        self.assertTrue(
            self.sentence(PREFIX + "option.by-revenue.record").startswith("Pack first the orders that earn the most per unit of Candy Canes (12 ct): "),
            self.sentence(PREFIX + "option.by-revenue.record"),
        )
        self.assertEqual(self.entries[PREFIX + "rows.label"], "See the shipments on the way")
        self.assertEqual(revenue["params"]["more"], {"money": support.named(support.DATES[0], "more-revenue")})

    def test_the_reason_holds_the_extra_revenue_of_the_item(self):
        reason = self.sentence(PREFIX + "option.by-revenue.reason")
        self.assertIn("${:,.2f} more revenue".format(Decimal(support.named(support.DATES[0], "more-revenue"))), reason)
        self.assertIn("per unit of Candy Canes (12 ct)", reason)
        oldest = self.sentence(PREFIX + "option.oldest-first.reason")
        self.assertIn("${:,.2f}".format(Decimal(support.named(support.DATES[0], "oldest-first.wait-value"))), oldest)
        self.assertIn("%d orders" % support.named(support.DATES[0], "oldest-first.wait-orders"), oldest)

    def test_the_result_sentences_state_the_pack_list_and_the_chased_shipments_word_for_word(self):
        date = support.DATES[0]
        self.assertEqual(
            self.sentence(PREFIX + "option.by-revenue.result"),
            "You chose to pack first the orders that earn the most per unit of Candy Canes (12 ct). The pack list is recorded: %d lines ship, %d wait. %d overdue shipment is marked as chased."
            % (support.named(date, "by-revenue.ship"), support.named(date, "by-revenue.wait"), support.named(date, "chased.shipments")),
        )
        self.assertEqual(
            self.sentence(PREFIX + "option.by-revenue.result"),
            "You chose to pack first the orders that earn the most per unit of Candy Canes (12 ct). The pack list is recorded: 131 lines ship, 8 wait. 1 overdue shipment is marked as chased.",
        )
        self.assertEqual(
            self.sentence(PREFIX + "option.oldest-first.result"),
            "You chose to pack the oldest orders first. The pack list is recorded: %d lines ship, %d wait. 1 overdue shipment is marked as chased."
            % (support.named(date, "oldest-first.ship"), support.named(date, "oldest-first.wait")),
        )
        monday = support.DATES[1]
        item = support.candidate(monday)
        params = dict(item["params"], **support.option(item, "by-revenue")["params"])
        self.assertEqual(params["chased"], {"count": support.named(monday, "chased.shipments"), "unit": PREFIX + "chased"})
        self.assertIn("4 overdue shipments are marked as chased.", rendered(self.entries[PREFIX + "option.by-revenue.result"], params, self.entries))

    def test_every_part_of_the_dataset_renders_its_own_two_pack_list_headings_and_a_part_with_no_words_gets_the_fallbacks(self):
        self.assertEqual((self.entries[PREFIX + "col.needed"], self.entries[PREFIX + "col.per-unit"]), ("Units needed", "Revenue per unit"))
        for part in self.parts:
            with self.subTest(part=part):
                headings = short_today._headings(part)
                needed, per_unit = headings["units"], headings["revenuePerUnit"]
                self.assertEqual((needed["key"], per_unit["key"]), (part_keys(part)[3], part_keys(part)[4]))
                self.assertEqual((needed["fallback"], per_unit["fallback"]), (PREFIX + "col.needed", PREFIX + "col.per-unit"))
                words = [self.entries[part_keys(part)[1]], self.entries[part_keys(part)[2]]]
                self.assertEqual(self.entries[needed["key"]], words[1] + " needed")
                self.assertEqual(self.entries[per_unit["key"]], "Revenue per unit of " + words[0])
        self.assertEqual(short_today._headings("PART 999"), {"units": PREFIX + "col.needed", "revenuePerUnit": PREFIX + "col.per-unit"})
        self.assertEqual(self.entries[PREFIX + "part001.needed"], "Candy Canes (12 ct) needed")
        self.assertEqual(self.entries[PREFIX + "part001.per-unit"], "Revenue per unit of Candy Canes (12 ct)")

    def test_the_facts_state_the_figures_of_the_files(self):
        stock_fact = self.sentence(PREFIX + "fact.stock")
        engine = support.figures_of(support.DATES[0], support.ENGINE)
        part = support.the_part(support.DATES[0]).lower()
        self.assertIn("%d on hand" % support.named(support.DATES[0], "on-hand"), stock_fact)
        self.assertIn("%d can ship" % engine["short-today.%s.shippable" % part], stock_fact)
        self.assertIn("%d lines" % engine["short-today.lines"], stock_fact)
        self.assertIn("need %d" % engine["short-today.%s.needed" % part], stock_fact)
        way = self.sentence(PREFIX + "fact.on-the-way")
        self.assertIn("%d shipments" % support.named(support.DATES[0], "on-the-way.shipments"), way)
        self.assertIn("{:,} units".format(support.named(support.DATES[0], "on-the-way.units")), way)
        self.assertEqual(self.entries[PREFIX + "fact.cannot-order"], "Ordering more cannot help today.")
        self.assertEqual(self.entries[PREFIX + "row.overdue"], "At least as long as the longest delivery on record")

    def test_the_facts_name_the_part_by_its_dataset_name(self):
        self.assertTrue(self.sentence(PREFIX + "fact.stock").startswith("Stock of Candy Canes (12 ct): "), self.sentence(PREFIX + "fact.stock"))
        self.assertTrue(self.sentence(PREFIX + "fact.on-the-way").startswith("On the way with Candy Canes (12 ct): "), self.sentence(PREFIX + "fact.on-the-way"))

    def test_the_stock_fact_names_on_hand_and_shippable_each_in_its_place(self):
        here = dict(support.context(support.DATES[0]), settings={"minimum-days": "45"})
        item = [one for one in short_today.detect(support.tables(), here, None) if one["params"]["onHand"] != one["params"]["shippable"]][0]
        fact = rendered(self.entries[PREFIX + "fact.stock"], item["params"], self.entries)
        self.assertIn("%s on hand" % shown(item["params"]["onHand"], self.entries), fact)
        self.assertIn("%s can ship" % shown(item["params"]["shippable"], self.entries), fact)

    def test_the_issue_name_and_counted_text_fit_a_product_field_and_the_analysis_text_fits_the_analysis(self):
        for key in ("issue.name", "issue.counted"):
            with self.subTest(key):
                self.assertLessEqual(len(self.entries[PREFIX + key]), 128)
                self.assertNotRegex(self.entries[PREFIX + key], r"[{}]")
        self.assertLessEqual(len(self.entries[PREFIX + "issue.text"]), 512)
        self.assertNotRegex(self.entries[PREFIX + "issue.text"], r"[{}]")

    def test_each_name_fits_the_products_option_name_each_record_text_its_description_and_each_title_a_product_field(self):
        for as_of in support.DATES:
            item = support.candidate(as_of)
            for one in item["options"]:
                prefix = PREFIX + "option." + one["id"] + "."
                params = dict(item["params"], **one["params"])
                with self.subTest(as_of=as_of, option=one["id"]):
                    self.assertLessEqual(len(rendered(self.entries[prefix + "name"], params, self.entries)), MOST_NAME)
                    self.assertLessEqual(len(rendered(self.entries[prefix + "record"], params, self.entries)), 512)
                    self.assertLessEqual(len(rendered(self.entries[prefix + "agree"], params, self.entries)), MOST_AGREE)
        for part in self.parts:
            with self.subTest(part=part):
                self.assertLessEqual(len(self.entries[part_keys(part)[0]]), MOST_TITLE)
                for name in ("name", "record", "short", "reason"):
                    words = {"part": {"key": part_keys(part)[1]}, "parts": {"key": part_keys(part)[2]}}
                    params = dict(self.item["params"], **self.options()["by-revenue"]["params"], **words)
                    self.assertLessEqual(len(rendered(self.entries[PREFIX + "option.by-revenue." + name], params, self.entries)), 512 if name != "name" else MOST_NAME)

    def test_every_part_of_the_dataset_renders_its_own_title_and_words_and_a_part_with_no_words_renders_the_fallback(self):
        self.assertTrue(self.parts)
        fallback = self.entries[FALLBACK]
        for part in self.parts:
            with self.subTest(part=part):
                words = short_today._words(part)
                title = shown({"key": words["title"]}, self.entries)
                self.assertIn(words["title"], self.entries, "the catalog has no title key for %s" % part)
                self.assertNotEqual(title, fallback, "%s renders the fallback title" % part)
                self.assertTrue(title.endswith(" short today"), title)
                self.assertEqual(self.entries[words["part"]], name_of(part), "%s: .one is not the dataset name" % part)
                mass = part in MASS_NOUNS
                self.assertEqual(title, self.entries[words["parts"]] + (" is" if mass else " are") + " short today", part)
                for name in ("part", "parts"):
                    self.assertIn(words[name], self.entries, "the catalog has no %s key for %s" % (name, part))
                    self.assertNotIn(shown({"key": words[name]}, self.entries), (self.entries[PREFIX + "unit.one"], self.entries[PREFIX + "unit.many"]))
        none = short_today._words("PART999")
        self.assertNotIn(none["title"], self.entries)
        self.assertEqual(shown({"key": none["title"]}, self.entries), fallback)
        self.assertEqual(shown({"key": none["part"]}, self.entries), self.entries[PREFIX + "unit.one"])
        self.assertEqual(shown({"key": none["parts"]}, self.entries), self.entries[PREFIX + "unit.many"])
        self.assertEqual(fallback, "A part is short today")

    def test_the_fallback_is_plain_text_that_the_catalog_check_covers(self):
        fallback = self.entries[FALLBACK]
        self.assertNotRegex(fallback, r"[{}!]")
        self.assertTrue(fallback.isascii())
        self.assertLessEqual(len(fallback), MOST_TITLE)
        checked = run("check")
        self.assertEqual(checked.returncode, 0, checked.stdout + checked.stderr)

    def test_the_ellipsis_is_written_as_an_escape_and_the_source_is_ascii(self):
        with open(CLASS, "rb") as handle:
            raw = handle.read()
        self.assertTrue(all(byte < 128 for byte in raw))
        for option_id in ("by-revenue", "oldest-first"):
            self.assertTrue(self.entries[PREFIX + "option." + option_id + ".progress"].endswith("…"))


if __name__ == "__main__":
    unittest.main()
