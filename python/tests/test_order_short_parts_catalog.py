"""Tier 1: the order short parts catalog (OcuDocket.Text.OrderShortParts) over `ci/catalogs.py dump`: it holds every key the Friday item
names, the words of every part, basket and supplier of the supplied dataset and the fallbacks, and no other. Each placeholder is a
parameter of the item and each parameter is used, the title and the short forms are the quoted words, the reasons hold their figures,
every sentence fits the product field it is written to, a part, a basket or a supplier with no words renders the fallback, and the
catalog check passes. A key parameter is rendered by the rule of OcuDocket.Flow.Shape KeyText and a week table heading by the rule of
its HeadingOf. The figures come from expected/ through the kind's own item."""
import datetime
import json
import os
import re
import subprocess
import sys
import unittest
from decimal import Decimal

from ocudocket.engine import deliveries, need
from ocudocket.kinds import order_short_parts, stop_buying
from tests import test_order_short_parts as support

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CATALOGS = os.path.join(REPO, "ci", "catalogs.py")
CLASS = os.path.join(REPO, "src", "OcuDocket", "Text", "OrderShortParts.cls")
PREFIX = "order-short-parts."
FALLBACK = PREFIX + "subject.fallback"
HOLE = re.compile(r"\{(\w+)\}")
MOST_AGREE = 34
MOST_NAME = 64
MOST_TITLE = 128
ISSUE_KEYS = ("issue.name", "issue.counted", "issue.text")
LATE = "2026-12-21"


def run(*args):
    return subprocess.run([sys.executable, "-I", CATALOGS, *args, REPO], capture_output=True, text=True, check=False)


def parts_of_the_dataset():
    """Every part of the supplied dataset's bill of materials that is not an alternate, read from the dataset."""
    return sorted({row["part"] for row in need.bill_of_materials(support.tables()) if not row["alternate"]})


def baskets_of_the_dataset():
    return sorted({row["basket"] for row in need.bill_of_materials(support.tables())})


def product_names():
    """The supplied dataset's own name of every product (part or basket), by uid."""
    return stop_buying._names(support.tables(), stop_buying.PRODUCT)


def name_of(code):
    """The dataset's name of the product whose catalog key code (such as part004) is given."""
    return product_names()[code.upper()]


def plural(name):
    """The name with the plural ending on its last word (es after s, x, z, ch or sh, else s), or the name itself when its last word is
    not made of letters only (a pack size such as "(12 ct)")."""
    head, _, last = name.rpartition(" ")
    if not re.fullmatch(r"[A-Za-z]+", last):
        return name
    ending = "es" if last.endswith(("s", "x", "z", "ch", "sh")) else "s"
    return (head + " " if head else "") + last + ending


def part_keys(part):
    return ["%s%s.%s" % (PREFIX, part.lower(), name) for name in ("one", "many", "need", "delivered", "short")]


def basket_keys(basket):
    return ["%s%s.%s" % (PREFIX, basket.lower(), name) for name in ("one", "many")]


def costly_item():
    """The item for a dataset whose unit prices are ten times higher, which recommends the cautious option."""
    data = support.changed("SC_Data.PurchaseOrderLine", lambda row: dict(row, Value=str(Decimal(row["Value"]) * 10)))
    return support.candidate(support.DATES[0], data)


def keys_of(item):
    """Every catalog key the served item names, as the shape and the analysis read them (the key parameters through their own word)."""
    found = {PREFIX + name for name in ("decision.title", "rows.label", "rows.hide", "weeks.label", "weeks.hide", *ISSUE_KEYS)}
    values = list(item["params"].values())
    for one in item["facts"]:
        found.add(one["key"])
        found.update(one.get("notes", []))
        values.extend(one.get("params", {}).values())
    for one in item["options"]:
        prefix = PREFIX + "option." + one["id"] + "."
        found.update(prefix + part for part in ("name", "agree", "progress", "record", "result"))
        found.update(one.get("notes", []))
        found.update(line["key"] for line in one["effect"])
        if "recommended" in one["labels"]:
            found.update(prefix + part for part in ("short", "reason"))
        values.extend(one["params"].values())
    found.update(item["rows"]["columns"])
    for row in item["rows"]["rows"]:
        values.extend(row["cells"])
    for column in item["weeks"]["columns"]:
        found.update(column.values() if isinstance(column, dict) else [column])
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


def heading(column, entries):
    """The text of a week table column as HeadingOf serves it: the key's text when the catalog holds it, else the fallback's."""
    if isinstance(column, str):
        return entries[column]
    return entries[column["key"]] if column["key"] in entries else entries[column["fallback"]]


class OrderShortPartsCatalogTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        dumped = run("dump")
        assert dumped.returncode == 0, dumped.stderr
        cls.entries = {key: text for key, text in json.loads(dumped.stdout).items() if key.startswith(PREFIX)}
        cls.item = support.candidate(support.DATES[0])
        cls.costly = costly_item()
        cls.late = support.candidate(LATE)
        cls.costly_late = support.candidate(LATE, support.costly_data())
        cls.unpriced = support.candidate(support.DATES[0], support.without(support.tables(), "PART008"))
        cls.parts = parts_of_the_dataset()
        cls.baskets = baskets_of_the_dataset()
        cls.suppliers = deliveries.suppliers(support.tables())

    def scopes(self):
        """[(key, parameters in scope)]: for each key every item (Friday, Monday, the costly one) that names it gives the parameters its
        sentence is rendered with: the item's, with a fact's or an option's own laid over them (a note takes its fact's)."""
        found = []
        for item in (self.item, support.candidate(support.DATES[1]), self.costly, self.unpriced, self.late, self.costly_late):
            for one in item["facts"]:
                params = dict(item["params"], **one.get("params", {}))
                found.append((one["key"], params))
                found.extend((note, params) for note in one.get("notes", []))
            for one in item["options"]:
                params = dict(item["params"], **one["params"])
                for part in ("name", "agree", "progress", "record", "short", "reason", "result"):
                    found.append((PREFIX + "option." + one["id"] + "." + part, params))
                found.extend((note, params) for note in one.get("notes", []))
        return found

    def sentence(self, key, item=None):
        item = item or self.item
        params = dict(item["params"])
        for one in item["facts"]:
            if one["key"] == key or key in one.get("notes", []):
                params.update(one.get("params", {}))
        for one in item["options"]:
            if key.startswith(PREFIX + "option." + one["id"] + ".") or key in one.get("notes", []):
                params.update(one["params"])
        return rendered(self.entries[key], params, self.entries)

    def test_the_catalog_holds_exactly_the_keys_of_the_friday_item_every_word_and_the_fallbacks(self):
        wanted = keys_of(self.item) | keys_of(self.costly) | keys_of(support.candidate(support.DATES[1]))
        wanted |= {key for part in self.parts for key in part_keys(part)}
        wanted |= {key for basket in self.baskets for key in basket_keys(basket)}
        wanted.add(PREFIX + "note.cannot-order-open")  # the note of a too-soon run that no later day closes (EdgeTest)
        wanted |= keys_of(self.unpriced) | keys_of(self.late) | keys_of(self.costly_late)
        wanted |= {"%s%s.name" % (PREFIX, uid.lower()) for uid in self.suppliers}
        wanted |= {PREFIX + name for name in ("subject.fallback", "col.need", "col.delivered", "col.short", "unit.one", "unit.many", "basket.one", "basket.many")}
        self.assertGreater(len(wanted), 100)
        for key in sorted(wanted):
            with self.subTest(key):
                self.assertIn(key, self.entries)
        self.assertEqual(sorted(set(self.entries) - wanted), [])

    def test_every_placeholder_is_a_parameter_in_scope_and_each_parameter_is_used_somewhere(self):
        used = set()
        by_key = {}
        for key, params in self.scopes():
            by_key.setdefault(key, set()).update(params)
        for key, text in self.entries.items():
            holes = set(HOLE.findall(text))
            used |= holes
            if key in by_key:
                with self.subTest(key):
                    self.assertLessEqual(holes, by_key[key])
            else:
                self.assertEqual(holes, set(), key)
        every = set()
        for _, params in self.scopes():
            every |= set(params)
        self.assertEqual(used, every)

    def test_the_title_and_the_recommended_short_form_are_the_quoted_words(self):
        self.assertEqual(self.entries[PREFIX + "decision.title"], "Order the parts that will run short")
        cost = support.named(support.DATES[0], "full.cost")
        self.assertEqual(self.sentence(PREFIX + "option.full-order.short"), "Order the full shortfall: ${:,.2f}".format(Decimal(cost)))
        self.assertEqual(self.sentence(PREFIX + "option.full-order.agree"), "Agree to order ${:,.2f}".format(Decimal(cost)))
        self.assertEqual(self.entries[PREFIX + "weeks.label"], "See supply against need by week")
        self.assertEqual(self.entries[PREFIX + "rows.label"], "See the baskets not built")

    def test_the_cautious_option_and_the_order_nothing_option_state_their_figures(self):
        date = support.DATES[0]
        through = shown({"date": support.named(date, "cautious.through")}, self.entries)
        self.assertEqual(self.sentence(PREFIX + "option.cautious.name"), "Order what is needed through " + through)
        self.assertEqual(
            self.sentence(PREFIX + "option.cautious.record"),
            "Order {:,} units needed through {} for ${:,.2f}.".format(support.named(date, "cautious.units"), through, Decimal(support.named(date, "cautious.cost"))),
        )
        nothing = self.sentence(PREFIX + "option.order-nothing.record")
        self.assertEqual(
            nothing,
            "Order nothing: about {:,} Office Party Sharing Trays not built, ${:,.2f} of forecast revenue.".format(support.named(date, "not-built"), Decimal(support.named(date, "money-at-risk"))),
        )
        self.assertEqual(self.entries[PREFIX + "option.order-nothing.agree"], "Approve")

    def test_the_not_built_count_is_said_to_be_rounded_where_it_stands_beside_money_worked_from_the_exact_count(self):
        # The count is the exact units made a whole number, half up; the revenue is worked from the exact count.
        columns = self.item["rows"]["columns"]
        self.assertEqual(columns[1], PREFIX + "col.not-built")
        self.assertEqual(self.entries[columns[1]], "Not built (rounded)")
        self.assertTrue(self.entries[PREFIX + "option.order-nothing.record"].startswith("Order nothing: about {notBuilt} "))

    def test_the_reasons_hold_their_figures(self):
        date = support.DATES[0]
        full = self.sentence(PREFIX + "option.full-order.reason")
        self.assertIn("${:,.2f}".format(Decimal(support.named(date, "full.cost"))), full)
        self.assertIn("${:,.2f}".format(Decimal(support.named(date, "money-at-risk"))), full)
        cautious = self.sentence(PREFIX + "option.cautious.reason", self.costly)
        self.assertIn("${:,.2f}".format(Decimal(self.costly["params"]["fullCost"]["money"])), cautious)
        self.assertIn("${:,.2f}".format(Decimal(self.costly["moneyAtRisk"])), cautious)
        self.assertIn("${:,.2f}".format(Decimal(self.costly["options"][1]["params"]["cost"]["money"])), cautious)

    def test_the_late_decision_says_why_it_leaves_out_the_cautious_option_and_order_nothing_states_its_reason(self):
        self.assertEqual([one["id"] for one in self.late["options"]], ["full-order", "order-nothing"])
        self.assertEqual(
            self.sentence(PREFIX + "note.no-cautious", self.late),
            "An order placed today covers no short day through Thursday, December 31, 2026; the first short day it can cover is Monday, January 4, 2027.",
        )
        self.assertEqual(self.entries[PREFIX + "option.order-nothing.short"], "Order nothing")
        reason = self.sentence(PREFIX + "option.order-nothing.reason", self.costly_late)
        self.assertEqual(
            reason,
            "The full order costs ${:,.2f}, not less than the ${:,.2f} of forecast revenue it protects.".format(
                Decimal(self.costly_late["params"]["fullCost"]["money"]), Decimal(self.costly_late["moneyAtRisk"])
            ),
        )
        self.assertGreaterEqual(Decimal(self.costly_late["params"]["fullCost"]["money"]), Decimal(self.costly_late["moneyAtRisk"]))
        self.assertLessEqual(len(self.entries[PREFIX + "note.no-cautious"]), 512)
        self.assertLessEqual(len(reason), 512)

    def test_the_facts_and_notes_state_the_figures_of_the_files(self):
        date = support.DATES[0]
        plan = support.figures_of(date, support.PLAN)
        cookies = [one for one in self.item["facts"] if one["key"] == PREFIX + "fact.part" and one["params"]["parts"]["key"].endswith("part004.many")][0]
        text = rendered(self.entries[PREFIX + "fact.part"], dict(self.item["params"], **cookies["params"]), self.entries)
        self.assertTrue(text.startswith("{:,} {} short by".format(plan["supply.part004.short"], name_of("part004"))), text)
        santas = [one for one in self.item["facts"] if one["key"] == PREFIX + "fact.part" and one["params"]["parts"]["key"].endswith("part008.many")][0]
        text = rendered(self.entries[PREFIX + "fact.part"], dict(self.item["params"], **santas["params"]), self.entries)
        self.assertTrue(text.startswith("{:,} {} short by".format(plan["supply.part008.short"], name_of("part008"))), text)
        self.assertIn("{:,} of them by {}".format(support.named(date, "part008.cautious"), shown({"date": support.named(date, "cautious.through")}, self.entries)), text)
        engine = support.figures_of(date, support.ENGINE)
        self.assertEqual(
            text,
            "{:,} {} short by {}, {:,} of them by {}. Order by {} for the short day of {}.".format(
                plan["supply.part008.short"],
                name_of("part008"),
                shown({"date": support.context(date)["horizon"]}, self.entries),
                support.named(date, "part008.cautious"),
                shown({"date": support.named(date, "cautious.through")}, self.entries),
                shown({"date": engine["order-by.part008.date"]}, self.entries),
                shown({"date": engine["order-by.part008.worked-from"]}, self.entries),
            ),
        )
        soon = [one for one in self.item["facts"] if one["key"] == PREFIX + "fact.too-soon"][0]
        day = shown({"date": support.figures_of(date, support.ENGINE)["order-by.part008.too-soon"]}, self.entries)
        days = shown({"count": support.named(date, "part008.too-soon.days"), "unit": PREFIX + "day"}, self.entries)
        self.assertEqual(
            rendered(self.entries[PREFIX + "fact.too-soon"], dict(self.item["params"], **soon["params"]), self.entries),
            "Short by {:,} {} on {}, for {}.".format(support.named(date, "part008.too-soon.short"), name_of("part008"), day, days),
        )
        self.assertEqual(
            rendered(self.entries[PREFIX + "note.cannot-order"], soon["params"], self.entries),
            "Assumption: no order placed today can arrive by then, so ordering cannot help. The deliveries due on {} close it.".format(
                shown({"date": support.named(date, "part008.too-soon.closed-by")}, self.entries)
            ),
        )
        self.assertNotIn("{", self.entries[PREFIX + "note.cannot-order-open"])
        self.assertTrue(self.entries[PREFIX + "note.cannot-order-open"].endswith("so ordering cannot help."))
        need_fact = [one for one in self.item["facts"] if one["key"] == PREFIX + "fact.need"][0]
        self.assertIn("{:,} baskets forecast and {:,} baskets on open sales orders".format(plan["need.forecast.baskets"], plan["need.open-orders.baskets"]), rendered(self.entries[PREFIX + "fact.need"], dict(self.item["params"], **need_fact["params"]), self.entries))
        self.assertEqual(
            rendered(self.entries[PREFIX + "note.forecast"], need_fact["params"], self.entries),
            "Assumption: the shortfall exists only against the demand forecast, {:,} baskets forecast against {:,} baskets on open sales orders.".format(plan["need.forecast.baskets"], plan["need.open-orders.baskets"]),
        )
        supplier = [one for one in self.item["facts"] if one["key"] == PREFIX + "fact.supplier"][0]
        chosen = support.figures_of(date, support.ENGINE)["supplier-choice.supplier"].lower()
        record = support.figures_of(date, support.figures.OWNER)
        self.assertEqual(
            rendered(self.entries[PREFIX + "fact.supplier"], supplier["params"], self.entries),
            "Orders go to Ribbon & Box Packaging, on time for {:,} of {:,} deliveries.".format(record["on-time.%s.on-time" % chosen], record["on-time.%s.delivered" % chosen]),
        )
        self.assertIn("same price", self.entries[PREFIX + "note.same-price"])

    def test_the_three_result_sentences_and_the_effect_name_are_the_words_of_the_files_figures(self):
        for date in support.DATES:
            item = support.candidate(date)
            through = shown({"date": support.named(date, "cautious.through")}, self.entries)
            with self.subTest(date=date):
                self.assertEqual(
                    self.sentence(PREFIX + "option.full-order.result", item),
                    "You ordered the full shortfall: {:,} units for ${:,.2f}.".format(support.named(date, "full.units"), Decimal(support.named(date, "full.cost"))),
                )
                self.assertEqual(
                    self.sentence(PREFIX + "option.cautious.result", item),
                    "You ordered what is needed through {}. The remaining shortfall is {:,} units.".format(through, support.named(date, "cautious.remaining")),
                )
                self.assertEqual(self.sentence(PREFIX + "option.order-nothing.result", item), "You ordered nothing.")
                for one in item["options"]:
                    self.assertLessEqual(len(self.sentence(PREFIX + "option." + one["id"] + ".result", item)), 512)
        self.assertEqual(self.entries[PREFIX + "effect.not-built"], "Forecast revenue not built")
        self.assertEqual([line["key"] for one in self.item["options"] for line in one["effect"]], [PREFIX + "effect.not-built"] * 2)

    def test_the_no_price_fact_names_the_parts_own_words_and_a_part_with_none_renders_the_fallback(self):
        fact = [one for one in self.unpriced["facts"] if one["key"] == PREFIX + "fact.no-price"]
        self.assertEqual(len(fact), 1)
        self.assertEqual(
            rendered(self.entries[PREFIX + "fact.no-price"], fact[0]["params"], self.entries),
            "The data holds no single unit price for {}, so they are not ordered.".format(name_of("part008")),
        )
        odd = {"parts": {"key": order_short_parts._part_words("PART_9", 0)}}
        self.assertEqual(rendered(self.entries[PREFIX + "fact.no-price"], odd, self.entries), "The data holds no single unit price for units, so they are not ordered.")
        self.assertLessEqual(len(self.entries[PREFIX + "fact.no-price"]), 512)

    def test_every_part_basket_and_supplier_of_the_dataset_has_words_that_name_it(self):
        names = stop_buying._names(support.tables(), stop_buying.PRODUCT)
        suppliers = stop_buying._names(support.tables(), stop_buying.SUPPLIER)
        self.assertTrue(self.parts and self.baskets and self.suppliers)
        singular = ("part005", "part006", "part013", "part016")
        self.assertLessEqual({code.upper() for code in singular}, set(self.parts), "every singular count noun is a part of the dataset")
        for part in self.parts:
            with self.subTest(part=part):
                one, many, wanted, delivered, short = (self.entries[key] for key in part_keys(part))
                self.assertEqual(one, names[part], "%s.one is the dataset's name, exactly" % part)
                inflected = part.lower() in singular
                self.assertEqual(many, plural(names[part]) if inflected else names[part], "%s.many is the dataset's name, with the plural ending only for a singular count noun" % part)
                self.assertEqual((wanted, delivered, short), (many + " needed", many + " delivered", many + " short"))
                self.assertNotRegex(many, r"[{}]")
        for basket in self.baskets:
            with self.subTest(basket=basket):
                one, many = (self.entries[key] for key in basket_keys(basket))
                self.assertEqual(one, names[basket], "%s.one is the dataset's name, exactly" % basket)
                self.assertEqual(many, plural(names[basket]), "%s.many is the name with the plural ending" % basket)
        for uid in self.suppliers:
            with self.subTest(supplier=uid):
                self.assertEqual(self.entries["%s%s.name" % (PREFIX, uid.lower())], suppliers[uid], "%s.name is the dataset's name, exactly" % uid)

    def test_an_unknown_part_basket_or_supplier_renders_the_fallback_words(self):
        entries = self.entries
        self.assertEqual(shown({"key": order_short_parts._part_words("PART999", 2)}, entries), entries[PREFIX + "unit.many"])
        self.assertEqual(shown({"key": PREFIX + "prod999.many"}, entries), entries[PREFIX + "unit.many"])
        self.assertEqual(shown({"key": PREFIX + "prod999.one"}, entries), entries[PREFIX + "unit.one"])
        self.assertEqual(shown({"key": order_short_parts._basket_words("PROD_9", True)}, entries), entries[PREFIX + "basket.many"])
        self.assertEqual(shown({"key": order_short_parts._supplier_name("sup-9999")}, entries), entries[FALLBACK])
        self.assertEqual(shown({"key": order_short_parts._supplier_name("SUP_9")}, entries), entries[FALLBACK])
        self.assertEqual(entries[FALLBACK], "the supplier most often on time")
        self.assertEqual((entries[PREFIX + "unit.one"], entries[PREFIX + "unit.many"]), ("unit", "units"))

    def test_the_week_table_headings_are_each_parts_own_words_and_a_part_with_none_gets_the_col_heading(self):
        self.assertEqual(
            [self.entries[PREFIX + "col." + name] for name in ("need", "delivered", "short")],
            ["Units needed", "Units delivered", "Units short"],
        )
        columns = self.item["weeks"]["columns"]
        self.assertEqual(len(columns), 6)
        self.assertEqual([heading(column, self.entries) for column in columns[:3]], ["%s %s" % (name_of("part004"), word) for word in ("needed", "delivered", "short")])
        for name in ("need", "delivered", "short"):
            unknown = order_short_parts._heading("PART999", name)
            self.assertEqual(heading(unknown, self.entries), self.entries[PREFIX + "col." + name])
            self.assertEqual(heading(order_short_parts._heading("PART_9", name), self.entries), self.entries[PREFIX + "col." + name])

    def test_the_issue_name_and_counted_text_fit_a_product_field_and_the_analysis_text_fits_the_analysis(self):
        for key in ("issue.name", "issue.counted"):
            with self.subTest(key):
                self.assertLessEqual(len(self.entries[PREFIX + key]), 128)
                self.assertNotRegex(self.entries[PREFIX + key], r"[{}]")
        self.assertLessEqual(len(self.entries[PREFIX + "issue.text"]), 512)
        self.assertNotRegex(self.entries[PREFIX + "issue.text"], r"[{}]")
        self.assertEqual(self.entries[PREFIX + "issue.counted"], "Decision: parts will run short.")

    def test_each_name_fits_the_products_option_name_each_record_text_its_description_and_each_agree_its_button(self):
        for item in (self.item, support.candidate(support.DATES[1]), self.costly):
            for one in item["options"]:
                prefix = PREFIX + "option." + one["id"] + "."
                params = dict(item["params"], **one["params"])
                with self.subTest(option=one["id"]):
                    self.assertLessEqual(len(rendered(self.entries[prefix + "name"], params, self.entries)), MOST_NAME)
                    self.assertLessEqual(len(rendered(self.entries[prefix + "record"], params, self.entries)), 512)
                    self.assertLessEqual(len(rendered(self.entries[prefix + "agree"], params, self.entries)), MOST_AGREE)
        title = self.entries[PREFIX + "decision.title"]
        self.assertLessEqual(len(title), MOST_TITLE)

    def test_the_fallback_is_plain_text_that_the_catalog_check_covers(self):
        fallback = self.entries[FALLBACK]
        self.assertNotRegex(fallback, r"[{}!]")
        self.assertTrue(fallback.isascii())
        checked = run("check")
        self.assertEqual(checked.returncode, 0, checked.stdout + checked.stderr)

    def test_the_ellipsis_is_written_as_an_escape_and_the_source_is_ascii(self):
        with open(CLASS, "rb") as handle:
            raw = handle.read()
        self.assertTrue(all(byte < 128 for byte in raw))
        for option_id in ("full-order", "cautious", "order-nothing"):
            self.assertTrue(self.entries[PREFIX + "option." + option_id + ".progress"].endswith("\u2026"))


if __name__ == "__main__":
    unittest.main()
