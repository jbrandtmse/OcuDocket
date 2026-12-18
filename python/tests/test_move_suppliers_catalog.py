"""Tier 1: the move suppliers catalog (OcuDocket.Text.MoveSuppliers) over `ci/catalogs.py dump`: it holds every key the Friday item
names, the name key of every supplier of the supplied dataset, the one fallback key, the three keys of the setting and the four keys
of the cases the Friday item does not show (the keep option as the recommended one, the shorter risk note and the empty part of a
reason), and no other. Each placeholder is a parameter of the item that shows the sentence and each parameter is used, the title,
the short form, the notes, both forms of each reason and the setting's words are the quoted words, every sentence fits
the product field it is written to, every supplier renders its own name (and a supplier with no words renders the fallback), the word
"unreliable" is in no catalog entry outside move-suppliers.*, and the catalog check passes. A key parameter is rendered by the rule of
OcuDocket.Flow.Shape KeyText. The figures come from expected/ through the kind's own item."""
import datetime
import json
import os
import re
import subprocess
import sys
import unittest
from decimal import Decimal

from ocudocket.engine import stock
from ocudocket.kinds import move_suppliers, stop_buying
from tests import test_move_suppliers as support
from tests import test_move_suppliers_plan as plans

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CATALOGS = os.path.join(REPO, "ci", "catalogs.py")
CLASS = os.path.join(REPO, "src", "OcuDocket", "Text", "MoveSuppliers.cls")
ON_TIME = os.path.join(REPO, "src", "OcuDocket", "Text", "OnTime.cls")
PREFIX = "move-suppliers."
FALLBACK = PREFIX + "subject.fallback"
NEWLY = PREFIX + "reason.newly-short"
SETTING = ("name", "affects", "value")
HOLE = re.compile(r"\{(\w+)\}")
MOST_AGREE = 34
MOST_NAME = 64
MOST_TITLE = 128
MOST_EFFECT_NAME = 80
MOST_FIGURE = 32


def run(*args):
    return subprocess.run([sys.executable, "-I", CATALOGS, *args, REPO], capture_output=True, text=True, check=False)


def suppliers_of_the_dataset():
    """{uid: name} of the supplied dataset's supplier table, read from the data."""
    return stop_buying._names(support.tables(), stop_buying.SUPPLIER)


def name_key(uid):
    return "%s%s.name" % (PREFIX, uid.lower())


def keys_of(item):
    """Every catalog key the served item names, as the shape and the analysis read them (the key parameters through their own key)."""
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
        if one["id"] != "keep":
            found.add(prefix + "result")
        found.update(one["notes"])
        found.update(line["key"] for line in one["effect"])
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


def shown(value, entries, scope=None):
    """A typed value as the screen writes it: money with a dollar sign and cents, a count with its noun, a date as weekday, month, day
    and year, a number with its thousands separators, and a key as KeyText serves it: its own text when the catalog holds it, the unit
    word of a .one or .many key the catalog does not hold, otherwise the fallback. A key whose entry holds placeholders is filled from
    the scope, the sentence's parameters, one level (Shape fills it from the option's own; the reason test checks they hold them)."""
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
            if scope is not None and HOLE.search(entries[key]):
                return HOLE.sub(lambda match: shown(scope[match.group(1)], entries), entries[key])
            return entries[key]
        last = key.rsplit(".", 1)[-1]
        if last in ("one", "many") and PREFIX + "unit." + last in entries:
            return entries[PREFIX + "unit." + last]
        return entries[FALLBACK]
    return "{:,}".format(value["number"])


def rendered(text, params, entries):
    return HOLE.sub(lambda match: shown(params[match.group(1)], entries, params), text)


def parts_of_the_dataset():
    """{uid: name} of the supplied dataset's parts (the products that have a price), read from the data."""
    names = stop_buying._names(support.tables(), stop_buying.PRODUCT)
    return {uid: names[uid] for uid in sorted(stock.unit_prices(support.tables()))}


def part_key(uid, word):
    return "%s%s.%s" % (PREFIX, uid.lower(), word)


class MoveSuppliersCatalogTest(unittest.TestCase):
    AS_OF = support.DATES[0]

    @classmethod
    def setUpClass(cls):
        dumped = run("dump")
        assert dumped.returncode == 0, dumped.stderr
        everything = json.loads(dumped.stdout)
        cls.everything = everything
        cls.entries = {key: text for key, text in everything.items() if key.startswith(PREFIX)}
        cls.item = support.candidate(cls.AS_OF)
        cls.keep_item = support.candidate(cls.AS_OF, support.nothing_short(cls.AS_OF))
        cls.suppliers = suppliers_of_the_dataset()
        cls.parts = parts_of_the_dataset()
        cls.newly = {as_of: support.candidate(as_of, plans.after_full_order(as_of, support.tables())) for as_of in support.DATES}
        cls.chosen = support.figures_of(cls.AS_OF, support.THREE)["supplier-choice.supplier"]
        cls.engine = support.figures_of(cls.AS_OF, support.ONE)

    def options(self, item=None):
        return {one["id"]: one for one in (item or self.item)["options"]}

    def scope(self, key, item=None):
        """The parameters a sentence of the key may use in the item (the Friday item when None): the item's, an option's own for a key
        of that option (its entries and its note), and a fact's own for the key of that fact."""
        item = item or self.item
        params = dict(item["params"])
        for option_id, one in self.options(item).items():
            if key.startswith(PREFIX + "option." + option_id + ".") or key == PREFIX + "note." + option_id or (option_id == "move-short" and key == NEWLY):
                params.update(one["params"])
        for fact in item["facts"]:
            if key == fact["key"]:
                params.update(fact.get("params", {}))
        return params

    def sentence(self, key, item=None, **changes):
        """The entry rendered with the scope of the key in the item, the changes laid over it."""
        return rendered(self.entries[key], dict(self.scope(key, item), **changes), self.entries)

    def count(self, name):
        """The count figure of the kind's file with its noun, as the screen writes it."""
        figure = support.named(self.AS_OF, name)
        return "%s %s" % ("{:,}".format(figure), self.entries[PREFIX + ("line.one" if figure == 1 else "line.many")])

    def chosen_name(self):
        """The name of the supplier choice of the step 3 engine file, as the catalog holds it."""
        return self.entries[name_key(self.chosen)]

    def money(self, name):
        """The money figure of the kind's file as the screen writes it."""
        return "${:,.2f}".format(Decimal(support.named(self.AS_OF, name)))

    def whole(self, name):
        """The whole-number figure of the kind's file with its thousands separators."""
        return "{:,}".format(support.named(self.AS_OF, name))

    def test_the_catalog_holds_exactly_the_keys_of_the_friday_item_every_supplier_the_fallback_and_the_setting(self):
        other = {PREFIX + "option.keep." + part for part in ("short", "reason")} | {PREFIX + "note.risk-only", PREFIX + "reason.none", NEWLY}
        words = {part_key(uid, word) for uid in self.parts for word in ("one", "many")}
        wanted = keys_of(self.item) | {name_key(uid) for uid in self.suppliers} | {FALLBACK} | {PREFIX + "setting." + part for part in SETTING} | other | words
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
            if key == PREFIX + "setting.value":
                self.assertEqual(holes, {"value"})
                continue
            shown_in = self.keep_item if key.startswith(PREFIX + "option.keep.") else self.newly[self.AS_OF] if key == NEWLY else self.item
            with self.subTest(key):
                self.assertLessEqual(holes, set(self.scope(key, shown_in)))
        every = set(self.item["params"])
        for one in self.item["options"] + self.newly[self.AS_OF]["options"]:
            every |= set(one["params"])
        for one in self.item["facts"]:
            every |= set(one.get("params", {}))
        self.assertEqual(used, every)

    def test_the_title_and_the_short_form_are_the_quoted_words(self):
        self.assertEqual(rendered(self.entries[PREFIX + "decision.title"], self.item["params"], self.entries), "Move orders away from unreliable suppliers")
        self.assertEqual(
            self.sentence(PREFIX + "option.move-short.short"), "Move %d lines: %s" % (support.named(self.AS_OF, "move-short.lines"), self.money("move-short.value"))
        )
        self.assertEqual(self.sentence(PREFIX + "option.move-short.name"), "Move the lines for short parts and parts short today")
        self.assertEqual(self.sentence(PREFIX + "option.move-all.name"), "Move all lines")
        self.assertEqual(self.sentence(PREFIX + "option.keep.name"), "Leave as is")
        self.assertEqual(self.sentence(PREFIX + "option.move-short.agree"), "Agree to move %s" % self.money("move-short.value"))
        self.assertEqual(self.sentence(PREFIX + "option.move-all.agree"), "Agree to move %s" % self.money("move-all.value"))
        self.assertEqual(self.sentence(PREFIX + "option.keep.agree"), "Approve")
        self.assertEqual(self.entries[PREFIX + "rows.label"], "See the lines on order")

    def test_the_three_notes_of_the_item_are_the_quoted_words_and_the_risk_note_has_a_shorter_form(self):
        on_order = [one for one in self.item["facts"] if one["key"] == PREFIX + "fact.on-order"][0]
        self.assertEqual(
            [self.sentence(key) for key in on_order["notes"]],
            [
                "Price and parts are identical across suppliers in the data.",
                "Nothing in the data says an order can be moved.",
                "The move only reduces a risk and closes no shortfall: even without the move, the worst lateness on record creates no new short part.",
            ],
        )
        self.assertEqual(self.sentence(PREFIX + "note.risk-only"), "The move only reduces a risk and closes no shortfall.")
        for option_id in ("move-short", "move-all"):
            self.assertEqual(
                self.sentence(PREFIX + "note." + option_id),
                "%s gets %s (%s units, %s). About %s of all %s expected late."
                % (
                    self.chosen_name(),
                    self.count(option_id + ".lines"),
                    self.whole(option_id + ".units"),
                    self.money(option_id + ".value"),
                    self.whole(option_id + ".late"),
                    self.count("move-all.lines"),
                ),
            )
        self.assertEqual(
            self.sentence(PREFIX + "note.keep"), "Nothing moves. About %s of all %s expected late." % (self.whole("keep.late"), self.count("move-all.lines"))
        )

    def test_each_note_states_the_expected_late_count_out_of_all_the_lines_on_order(self):
        for option_id, late in (("move-short", 26), ("move-all", 2), ("keep", 30)):
            with self.subTest(option=option_id):
                self.assertEqual(support.named(self.AS_OF, option_id + ".late"), late)
                self.assertIn("About %d of all 80 lines expected late." % late, self.sentence(PREFIX + "note." + option_id))

    def test_the_facts_state_the_counts_the_lines_on_order_and_the_supplier_the_lines_go_to(self):
        engine = support.figures_of(self.AS_OF, support.ONE)
        facts = self.item["facts"]
        self.assertEqual(
            [rendered(self.entries[one["key"]], dict(self.item["params"], **one["params"]), self.entries) for one in facts[:2]],
            [
                "Golden Oven Bakery: on time for %d of %d deliveries." % (engine["on-time.sup-0002.on-time"], engine["on-time.sup-0002.delivered"]),
                "Prairie Crunch Snacks: on time for %d of %d deliveries." % (engine["on-time.sup-0005.on-time"], engine["on-time.sup-0005.delivered"]),
            ],
        )
        self.assertEqual(
            self.sentence(PREFIX + "fact.on-order"),
            "On order with these suppliers: %s, %s units, %s. %s past the requested ship date."
            % (self.count("move-all.lines"), self.whole("move-all.units"), self.money("money-at-risk"), self.count("past.lines")),
        )
        chosen = self.chosen.lower()
        self.assertEqual(
            self.sentence(PREFIX + "fact.to"),
            "%s is most often on time, for %s of %s deliveries. The moved lines go there."
            % (self.chosen_name(), "{:,}".format(engine["on-time.%s.on-time" % chosen]), "{:,}".format(engine["on-time.%s.delivered" % chosen])),
        )

    def test_the_reason_of_the_recommended_option_states_the_three_points_of_the_ruling_word_for_word(self):
        other = support.named(self.AS_OF, "move-all.lines") - support.named(self.AS_OF, "move-short.lines")
        comparison = (
            "Moving all lines leaves fewer lines late (about %s against about %s), but the other %s lines are for parts that are not short"
            % (self.whole("move-all.late"), self.whole("move-short.late"), "{:,}".format(other))
        )
        values = "This option moves %s of orders, against %s for all lines." % (self.money("move-short.value"), self.money("move-all.value"))
        self.assertEqual(
            self.sentence(PREFIX + "option.move-short.reason"),
            "Only the lines for short parts and parts short today can add to a shortfall. %s, so their lateness creates no short part. %s"
            % (comparison, values),
        )
        params = self.scope(PREFIX + "option.move-short.reason")
        self.assertEqual(params["allLate"], {"number": support.named(self.AS_OF, "move-all.late")})
        self.assertEqual(params["late"], {"number": support.named(self.AS_OF, "move-short.late")})
        none = {"key": PREFIX + "reason.none"}
        self.assertEqual(self.entries[PREFIX + "reason.none"], "")
        self.assertEqual(self.sentence(PREFIX + "option.move-short.reason", premise=none, lateness=none), "%s. %s" % (comparison, values))

    def test_the_reason_of_the_recommended_option_names_the_newly_short_part_with_its_units_and_day_from_the_engine(self):
        for as_of in support.DATES:
            with self.subTest(as_of=as_of):
                data = plans.after_full_order(as_of, support.tables())
                item = self.newly[as_of]
                suppliers = support.named_suppliers(item)
                found = support.new_short_figures(as_of, data, suppliers, support.named(as_of, "lateness.days"))
                self.assertTrue(found)
                part, day, units = found[0]
                self.assertEqual(self.entries[part_key(part, "many")], self.parts[part])
                days = datetime.date.fromisoformat(day)
                words = "%s, %s %d, %d" % (days.strftime("%A"), days.strftime("%B"), days.day, days.year)
                other = support.named(as_of, "move-all.lines") - support.named(as_of, "move-short.lines")
                money = lambda name: "${:,.2f}".format(Decimal(support.named(as_of, name)))
                reason = (
                    "If these suppliers deliver as late as the worst lateness on record, the need runs short by %s %s on %s, though that part is not "
                    "short now, so its lines move too. Moving all lines leaves fewer lines late (about %s against about %s), but the other %s lines are "
                    "for parts that are not short. This option moves %s of orders, against %s for all lines."
                    % (
                        "{:,}".format(units),
                        self.parts[part],
                        words,
                        support.named(as_of, "move-all.late"),
                        support.named(as_of, "move-short.late"),
                        "{:,}".format(other),
                        money("move-short.value"),
                        money("move-all.value"),
                    )
                )
                params = self.scope(PREFIX + "option.move-short.reason", item)
                self.assertEqual(rendered(self.entries[PREFIX + "option.move-short.reason"], params, self.entries), reason)
                self.assertEqual(params["premise"], {"key": NEWLY})
                self.assertEqual(params["lateness"], {"key": PREFIX + "reason.none"})
                self.assertEqual(params["newUnits"], {"number": units})
                self.assertEqual(params["newDay"], {"date": day})
                self.assertEqual(params["newPart"], {"key": part_key(part, "many")})
                self.assertLessEqual(set(HOLE.findall(self.entries[NEWLY])), set(self.options(item)["move-short"]["params"]))
                self.assertLessEqual(len(reason), 512)

    def test_every_part_of_the_dataset_renders_its_own_name_and_a_part_with_no_words_renders_the_unit_words(self):
        self.assertEqual(len(self.parts), 16)
        for uid, name in self.parts.items():
            with self.subTest(part=uid):
                for units, word in ((1, "one"), (2, "many")):
                    key = move_suppliers._part_words(uid, units)
                    self.assertEqual(key, part_key(uid, word))
                    self.assertEqual(shown({"key": key}, self.entries), name)
        self.assertEqual(shown({"key": move_suppliers._part_words("PART999", 2)}, self.entries), self.entries[PREFIX + "unit.many"])
        self.assertEqual(shown({"key": move_suppliers._part_words("PART999", 1)}, self.entries), self.entries[PREFIX + "unit.one"])
        self.assertEqual(shown({"key": move_suppliers._part_words("PART_9", 2)}, self.entries), self.entries[PREFIX + "unit.many"])
        self.assertEqual(rendered("{n} {part}", {"n": {"number": 3}, "part": {"key": move_suppliers._part_words("PART999", 3)}}, self.entries), "3 units")

    def test_the_result_sentence_of_each_move_option_says_what_was_moved_and_who_is_now_the_supplier(self):
        for option_id in ("move-short", "move-all"):
            with self.subTest(option=option_id):
                self.assertEqual(
                    self.sentence(PREFIX + "option." + option_id + ".result"),
                    "You moved %s: %s units, %s. %s is now the supplier."
                    % (self.count(option_id + ".lines"), self.whole(option_id + ".units"), self.money(option_id + ".value"), self.chosen_name()),
                )
        self.assertNotIn(PREFIX + "option.keep.result", self.entries)
        text = self.entries[PREFIX + "option.move-all.result"]
        self.assertEqual(rendered(text, dict(self.scope(PREFIX + "option.move-all.result"), to={"key": FALLBACK}), self.entries).split(". ")[1], "A supplier is now the supplier.")

    def test_the_effect_line_and_the_column_headings_are_the_quoted_words(self):
        self.assertEqual(self.entries[PREFIX + "effect.on-order"], "Value on order with unreliable suppliers")
        headings = [self.entries[key] for key in self.item["rows"]["columns"]]
        self.assertEqual(headings, ["Part", "Supplier", "Requested ship date", "Units", "Value"])

    def test_the_record_texts_and_the_keep_option_say_what_the_option_does(self):
        for option_id in ("move-short", "move-all"):
            self.assertEqual(
                self.sentence(PREFIX + "option." + option_id + ".record"),
                "Move %s (%s units, %s) to %s." % (self.count(option_id + ".lines"), self.whole(option_id + ".units"), self.money(option_id + ".value"), self.chosen_name()),
            )
        self.assertEqual(self.sentence(PREFIX + "option.keep.record"), "Leave the lines with their suppliers.")
        self.assertEqual(self.entries[PREFIX + "option.keep.short"], "Leave the lines with their suppliers")
        self.assertEqual(
            self.sentence(PREFIX + "option.keep.reason", self.keep_item),
            "Only the lines for short parts and parts short today can add to a shortfall. None of these lines is for a short part or a part short today.",
        )
        self.assertEqual(
            self.sentence(PREFIX + "option.keep.reason", self.keep_item, premise={"key": PREFIX + "reason.none"}),
            "None of these lines is for a short part or a part short today.",
        )

    def test_the_setting_has_its_name_its_affects_line_and_its_value_template(self):
        self.assertEqual(self.entries[PREFIX + "setting.name"], "On-time share below which a supplier is unreliable")
        self.assertEqual(self.entries[PREFIX + "setting.affects"], "The suppliers that count as unreliable")
        self.assertEqual(rendered(self.entries[PREFIX + "setting.value"], {"value": {"number": 75}}, self.entries), "75%")

    def test_every_supplier_of_the_dataset_renders_its_own_name_and_a_supplier_with_no_words_renders_the_fallback(self):
        counted = {name.split(".")[1].upper() for name in self.engine if name.startswith("on-time.") and name.endswith(".delivered")}
        self.assertEqual(set(self.suppliers), counted)
        for uid, name in self.suppliers.items():
            with self.subTest(supplier=uid):
                key = move_suppliers._supplier_key(uid)
                self.assertEqual(key, name_key(uid))
                self.assertEqual(shown({"key": key}, self.entries), name)
        self.assertEqual(self.entries[FALLBACK], "A supplier")
        self.assertEqual(shown({"key": move_suppliers._supplier_key("SUP-9999")}, self.entries), "A supplier")
        self.assertEqual(shown({"key": move_suppliers._supplier_key("SUP_9")}, self.entries), "A supplier")

    def test_every_sentence_that_holds_a_supplier_starts_with_it_so_the_fallback_reads_correctly(self):
        for key in (PREFIX + "fact.supplier", PREFIX + "fact.to", PREFIX + "note.move-short", PREFIX + "note.move-all"):
            first = HOLE.match(self.entries[key])
            self.assertIsNotNone(first, key)
            self.assertIn(first.group(1), ("supplier", "to"), key)
        self.assertEqual(rendered(self.entries[PREFIX + "fact.supplier"], {"supplier": {"key": FALLBACK}, "onTime": {"number": 1}, "delivered": {"number": 2}}, self.entries),
                         "A supplier: on time for 1 of 2 deliveries.")

    def test_the_issue_name_and_counted_text_fit_a_product_field_and_the_analysis_text_fits_the_analysis(self):
        for key in ("issue.name", "issue.counted"):
            with self.subTest(key):
                self.assertLessEqual(len(self.entries[PREFIX + key]), 128)
                self.assertNotRegex(self.entries[PREFIX + key], r"[{}]")
        self.assertLessEqual(len(self.entries[PREFIX + "issue.text"]), 512)
        self.assertNotRegex(self.entries[PREFIX + "issue.text"], r"[{}]")

    def test_each_name_fits_the_products_option_name_each_record_text_its_description_and_each_effect_a_press_record(self):
        shown_items = [(as_of, support.candidate(as_of)) for as_of in support.DATES] + [("keep recommended", self.keep_item)] + [("newly short " + as_of, self.newly[as_of]) for as_of in support.DATES]
        for as_of, item in shown_items:
            for one in item["options"]:
                prefix = PREFIX + "option." + one["id"] + "."
                params = dict(item["params"], **one["params"])
                with self.subTest(as_of=as_of, option=one["id"]):
                    self.assertLessEqual(len(rendered(self.entries[prefix + "name"], params, self.entries)), MOST_NAME)
                    self.assertLessEqual(len(rendered(self.entries[prefix + "record"], params, self.entries)), 512)
                    self.assertLessEqual(len(rendered(self.entries[prefix + "agree"], params, self.entries)), MOST_AGREE)
                    if "recommended" in one["labels"]:
                        self.assertLessEqual(len(rendered(self.entries[prefix + "short"], params, self.entries)), MOST_TITLE)
                        self.assertLessEqual(len(rendered(self.entries[prefix + "reason"], params, self.entries)), 512)
                    for line in one["effect"]:
                        self.assertLessEqual(len(rendered(self.entries[line["key"]], params, self.entries)), MOST_EFFECT_NAME)
                        for side in ("before", "after"):
                            self.assertLessEqual(len(shown(line[side], self.entries)), MOST_FIGURE)
        self.assertLessEqual(len(rendered(self.entries[PREFIX + "decision.title"], self.item["params"], self.entries)), MOST_TITLE)

    def test_the_fallback_is_plain_text_that_the_catalog_check_covers(self):
        fallback = self.entries[FALLBACK]
        self.assertNotRegex(fallback, r"[{}!]")
        self.assertTrue(fallback.isascii())
        self.assertLessEqual(len(fallback), MOST_TITLE)
        checked = run("check")
        self.assertEqual(checked.returncode, 0, checked.stdout + checked.stderr)
        self.assertNotIn("move-suppliers", checked.stdout)

    def test_the_word_unreliable_is_in_no_entry_outside_move_suppliers_and_the_on_time_tile_holds_none(self):
        found = sorted(key for key, text in self.everything.items() if re.search("unreliable", text, re.I) and not key.startswith(PREFIX))
        self.assertEqual(found, [])
        self.assertTrue([key for key, text in self.everything.items() if key.startswith("ontime.")])
        self.assertEqual([key for key, text in self.everything.items() if key.startswith("ontime.") and re.search("unreliable", text, re.I)], [])
        self.assertTrue([key for key in self.entries if re.search("unreliable", self.entries[key], re.I)])
        with open(ON_TIME, encoding="utf-8") as handle:
            self.assertNotIn("unreliable", handle.read().lower())

    def test_the_ellipsis_is_written_as_an_escape_and_the_source_is_ascii(self):
        with open(CLASS, "rb") as handle:
            raw = handle.read()
        self.assertTrue(all(byte < 128 for byte in raw))
        for option_id in ("move-short", "move-all", "keep"):
            self.assertTrue(self.entries[PREFIX + "option." + option_id + ".progress"].endswith("\u2026"))


if __name__ == "__main__":
    unittest.main()
