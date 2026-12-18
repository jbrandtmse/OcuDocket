"""Tier 1: the item interface of a decision kind and of a job (ocudocket.items), through the plug-in scan, detect and plan on probe
packages: a stub kind and a stub job (with and without a plan) are found with no shared list edited, each candidate's fields are
one canonical detail, each plan passes check_plan, and each breach of the interface is a PluginError that names the module."""
import copy
import importlib.util
import json
import os
import re
import unittest
from decimal import Decimal

from ocudocket import candidates, items, plugins
from tests.test_recompute import Rewritable

CONTEXT = {"dataset": "probe", "asOf": "2026-12-11", "horizon": "", "settings": {}}
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CANDIDATE_OBJECT = os.path.join(ROOT, "src", "OcuDocket", "Ops", "OcuCandidateObject.cls")
SHAPE_CATALOGS = (
    os.path.join(ROOT, "src", "OcuDocket", "Test", "Product", "CandidateKpiFixture.cls"),
    os.path.join(ROOT, "src", "OcuDocket", "Test", "Flow", "ShapeTest.cls"),
)


INSTANT = "2026-12-12T09:30:00Z"


def catalog_lint():
    """The catalog lint ci/catalogs.py, loaded from its file."""
    spec = importlib.util.spec_from_file_location("ci_catalogs", os.path.join(ROOT, "ci", "catalogs.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module
KIND = "zz-decide"
JOB = "zz-sweep"


def kind_length_declared():
    with open(CANDIDATE_OBJECT, encoding="utf-8") as handle:
        return re.search(r'\{"name": "kind"[^}]*"maxLength": (\d+)', handle.read())


def decision():
    """A decision item of the stub kind: three options, a fact with its two counts, and rows with a left-out row last."""
    return {
        "subject": "all",
        "params": {"lines": items.count(172, KIND + ".line"), "when": items.at("2026-12-11T14:05:00Z")},
        "facts": [
            {"key": KIND + ".fact.cover", "figure": items.money("343457.50"), "counts": {"count": 7, "total": 8}, "notes": [KIND + ".note.cover"]},
            {"key": KIND + ".fact.parts", "params": {"part": items.number(3)}, "figure": items.number(48640)},
        ],
        "rows": {
            "columns": [KIND + ".col.part", KIND + ".col.value"],
            "main": 1,
            "rows": [
                {"kind": "total", "cells": [items.text(""), items.money("343457.50")]},
                {"kind": "row", "cells": [items.text("Gingerbread"), items.money("300000.00")], "changedBy": ["cancel"]},
                {"kind": "left-out", "cells": [items.text("Packaging"), items.money("43457.50")], "note": KIND + ".note.left-out"},
            ],
        },
        "deadline": "2026-12-13",
        "moneyAtRisk": "343457.50",
        "options": [
            {"id": "cancel", "productNumber": 1, "labels": ["recommended"], "amount": "343457.50",
             "effect": [{"key": KIND + ".effect.order", "before": items.money("415894.50"), "after": items.money("72437.00")}]},
            {"id": "cancel-half", "productNumber": 2, "labels": ["cautious"], "amount": "171728.75", "notes": [KIND + ".note.half"]},
            {"id": "keep", "productNumber": 3, "labels": ["leave-as-is"], "amount": None},
        ],
        "weeks": {"columns": [KIND + ".col.need"], "weeks": [{"week": "2026-12-14", "cells": [items.number(12)]}]},
    }


def job(kind=JOB):
    """A job item of the stub job: a total row and a left-out row, and an amount."""
    return {
        "subject": "all",
        "facts": [{"key": kind + ".fact.lots", "figure": items.count(7, kind + ".lot")}],
        "rows": {
            "columns": [kind + ".col.value"],
            "main": 0,
            "rows": [
                {"kind": "total", "cells": [items.money("19302.50")]},
                {"kind": "left-out", "cells": [items.money("5298.00")], "note": kind + ".note.left-out"},
            ],
        },
        "amount": "19302.50",
    }


PLAN = '''

def plan(tables, context, candidate, option):
    from ocudocket import items
    uid = candidate["uid"]
    return {
        "operations": [
            {"op": "create", "object": "Order", "uid": items.created_uid(uid, 1), "values": {"state": "new"}},
            {"op": "create", "object": "Line", "uid": items.created_uid(uid, 2), "values": {"order": items.created_uid(uid, 1), "quantity": 3}},
            {"op": "create", "object": "Line", "uid": items.created_uid(uid, 3), "values": {"order": items.created_uid(uid, 1), "quantity": 4}},
            {"op": "set", "object": "Part", "uid": "part-1", "values": {"stoppedAt": "@now"}},
            {"op": "delete", "object": "Part", "uid": "part-2"},
        ],
        "logRecord": {"option": option},
    }
'''


def source(kind, item, step="0", plan=True):
    return 'STEP = "%s"\nKIND = "%s"\n\n\ndef detect(tables, context, readings):\n    return [%r]\n%s' % (step, kind, item, PLAN if plan else "")


class ItemProbe(Rewritable):
    def write_kind(self, item=None, **options):
        self.write("kinds", KIND.replace("-", "_"), source(KIND, item if item is not None else decision(), **options))

    def write_job(self, item=None, **options):
        self.write("jobs", JOB.replace("-", "_"), source(JOB, item if item is not None else job(), **options))

    def listed(self):
        return self.scan(["0"])

    def detect(self):
        return plugins.detect(self.listed(), {}, CONTEXT, None, self.groups)

    def drop(self, group, module):
        path = os.path.join(self.folder, self.package, group, module + ".py")
        if os.path.exists(path):
            os.remove(path)

    def breach(self, edit, *phrases, kind=True):
        self.drop("jobs" if kind else "kinds", (JOB if kind else KIND).replace("-", "_"))
        item = decision() if kind else job()
        edit(item)
        (self.write_kind if kind else self.write_job)(item)
        with self.assertRaises(plugins.PluginError) as caught:
            self.detect()
        message = str(caught.exception)
        self.assertIn("%s.%s.%s" % (self.package, "kinds" if kind else "jobs", (KIND if kind else JOB).replace("-", "_")), message)
        for phrase in phrases:
            self.assertIn(phrase, message)
        return message


class InterfaceTest(ItemProbe):
    def test_every_key_of_the_shapes_test_catalogs_is_a_form_the_catalog_lint_takes(self):
        """The test catalogs hold every key OcuDocket.Flow.Shape renders for an item (ShapeTest serves the test items through them),
        and ci/catalogs.py never reads them (their Class line is indented), so their keys are checked against its key forms here."""
        lint = catalog_lint()
        keys = []
        for path in SHAPE_CATALOGS:
            with open(path, encoding="utf-8") as handle:
                keys += re.findall(r'^\s*"(zz-test-[a-z0-9-]+\.[^"]+)"\s*:', handle.read(), re.M)
        self.assertGreater(len(keys), 40)
        self.assertIn("zz-test-decision.decision.title", keys)
        self.assertIn("zz-test-job.job.figures", keys)
        self.assertEqual([key for key in keys if not lint.KEY.match(key) and not lint.OPTION_KEY.match(key)], [])

    def test_a_stub_kind_and_two_stub_jobs_are_found_with_no_list_edited(self):
        self.write_kind()
        self.write_job()
        self.write("jobs", "zz_plain", source("zz-plain", job("zz-plain"), plan=False))
        self.assertEqual(
            [(one["group"], one["id"]) for one in self.listed()],
            [("jobs", "zz-plain"), ("jobs", "zz-sweep"), ("kinds", "zz-decide")],
        )

    def test_a_decision_candidate_has_one_canonical_detail_with_its_group_and_acts_and_no_rows(self):
        self.write_kind()
        found = self.detect()
        self.assertEqual(len(found), 1)
        self.assertEqual(found[0]["uid"], "zz-decide__all")
        self.assertEqual(list(found[0]["fields"]), ["detail"])
        detail = json.loads(found[0]["fields"]["detail"])
        self.assertEqual(sorted(detail), ["acts", "deadline", "facts", "group", "moneyAtRisk", "options", "params", "weeks"])
        self.assertEqual((detail["group"], detail["acts"]), ("kinds", True))
        self.assertNotIn("rows", detail)
        self.assertNotIn("subject", detail)
        self.assertEqual([option["id"] for option in detail["options"]], ["cancel", "cancel-half", "keep"])
        self.assertEqual(detail["options"][2], {"amount": None, "effect": [], "id": "keep", "labels": ["leave-as-is"], "notes": [], "params": {}, "productNumber": 3})
        self.assertEqual(detail["params"]["lines"], {"count": 172, "unit": "zz-decide.line"})

    def test_a_job_with_a_plan_acts_and_one_without_does_not(self):
        self.write_job()
        self.write("jobs", "zz_plain", source("zz-plain", job("zz-plain"), plan=False))
        found = {one["kind"]: json.loads(one["fields"]["detail"]) for one in self.detect()}
        self.assertEqual((found["zz-sweep"]["group"], found["zz-sweep"]["acts"], found["zz-sweep"]["amount"]), ("jobs", True, "19302.50"))
        self.assertEqual((found["zz-plain"]["group"], found["zz-plain"]["acts"]), ("jobs", False))
        self.assertNotIn("options", found["zz-sweep"])

    def test_a_job_may_state_effect_lines_as_an_option_does_and_the_default_is_written_out(self):
        stated = job()
        stated["effect"] = [{"key": JOB + ".effect.lots", "before": items.count(8, JOB + ".lot"), "after": items.count(1, JOB + ".lot")}]
        detail = json.loads(items.fields(JOB, "jobs", stated, True)["detail"])
        self.assertEqual(detail["effect"], [{"key": "zz-sweep.effect.lots", "before": {"count": 8, "unit": "zz-sweep.lot"}, "after": {"count": 1, "unit": "zz-sweep.lot"}}])
        self.assertEqual(json.loads(items.fields(JOB, "jobs", job(), True)["detail"])["effect"], [])
        self.assertEqual(sorted(detail), ["acts", "amount", "effect", "facts", "group", "params"])

    def test_a_job_effect_line_is_checked_as_an_options_is(self):
        for field, edit in (
            ("effect[0].key", lambda line: line.update(key="other-kind.effect.lots")),
            ("effect[0].before", lambda line: line.update(before=items.text("eight"))),
            ("effect[0].after", lambda line: line.update(after={"money": 1.5})),
            ("effect[0].after", lambda line: line.update(after=items.at("2026-12-11T14:05:00Z"))),
            ("effect[0]", lambda line: line.pop("after")),
            ("effect[0]", lambda line: line.update(extra=1)),
        ):
            with self.subTest(field=field):
                stated = job()
                line = {"key": JOB + ".effect.lots", "before": items.count(8, JOB + ".lot"), "after": items.count(1, JOB + ".lot")}
                edit(line)
                stated["effect"] = [line]
                with self.assertRaises(ValueError) as caught:
                    items.fields(JOB, "jobs", stated)
                self.assertIn("zz-sweep__all", str(caught.exception))
                self.assertIn(field, str(caught.exception))
        stated = job()
        stated["effect"] = "none"
        with self.assertRaises(ValueError):
            items.fields(JOB, "jobs", stated)

    def effect_lines(self, kind, count):
        return [{"key": "%s.effect.line%d" % (kind, place), "before": items.money("1.00"), "after": items.money("2.00")} for place in range(count)]

    def test_an_option_and_a_job_take_effect_lines_up_to_the_cap_and_refuse_one_over(self):
        self.assertEqual(items.EFFECT_LINES, 4)
        at_cap = decision()
        at_cap["options"][0]["effect"] = self.effect_lines(KIND, items.EFFECT_LINES)
        self.assertEqual(len(json.loads(items.fields(KIND, "kinds", at_cap, True)["detail"])["options"][0]["effect"]), 4)
        job_at_cap = job()
        job_at_cap["effect"] = self.effect_lines(JOB, items.EFFECT_LINES)
        self.assertEqual(len(json.loads(items.fields(JOB, "jobs", job_at_cap, True)["detail"])["effect"]), 4)
        over = decision()
        over["options"][0]["effect"] = self.effect_lines(KIND, items.EFFECT_LINES + 1)
        job_over = job()
        job_over["effect"] = self.effect_lines(JOB, items.EFFECT_LINES + 1)
        for kind, group, item, uid, field in ((KIND, "kinds", over, "zz-decide__all", "options[0].effect"), (JOB, "jobs", job_over, "zz-sweep__all", "effect")):
            with self.subTest(group=group):
                with self.assertRaises(ValueError) as caught:
                    items.fields(kind, group, item, True)
                for part in (uid, field, "has 5 effect lines, and the most is 4"):
                    self.assertIn(part, str(caught.exception))
                with self.assertRaises(ValueError):
                    items.rows(kind, group, item)

    WRITTEN = (
        ("money", "1234567890123.45", True),
        ("money", "12345678901234.56", False),
        ("number", "1234567890123456", True),
        ("number", "12345678901234567", False),
        ("count", "1234567890123456", True),
        ("count", "12345678901234567", False),
    )

    @staticmethod
    def typed_as(form, written, kind):
        if form == "money":
            return items.money(written)
        if form == "number":
            return items.number(int(written))
        return items.count(int(written), kind + ".line")

    def test_an_effect_figure_written_in_sixteen_characters_passes_and_one_in_seventeen_is_refused_naming_the_uid_and_the_field(self):
        self.assertEqual(items.EFFECT_VALUE, 16)
        for kind, group, build, uid, prefix in (
            (KIND, "kinds", decision, "zz-decide__all", "options[0].effect[0]"),
            (JOB, "jobs", job, "zz-sweep__all", "effect[0]"),
        ):
            for side in ("before", "after"):
                for form, written, passes in self.WRITTEN:
                    with self.subTest(group=group, side=side, form=form, written=len(written)):
                        stated = build()
                        line = {"key": "%s.effect.line0" % kind, "before": items.money("1.00"), "after": items.money("2.00")}
                        line[side] = self.typed_as(form, written, kind)
                        if group == "kinds":
                            stated["options"][0]["effect"] = [line]
                        else:
                            stated["effect"] = [line]
                        self.assertEqual(len(written), 16 if passes else 17)
                        if passes:
                            items.fields(kind, group, stated, True)
                            continue
                        with self.assertRaises(ValueError) as caught:
                            items.fields(kind, group, stated, True)
                        for part in (uid, "%s.%s" % (prefix, side), "17 characters"):
                            self.assertIn(part, str(caught.exception))

    def test_a_negative_option_or_job_amount_is_refused_and_zero_and_none_are_kept(self):
        for amount in ("-1.00", "-0.00", Decimal("-5")):
            with self.subTest(option=amount):
                negative = decision()
                negative["options"][1]["amount"] = amount
                with self.assertRaises(ValueError) as caught:
                    items.fields(KIND, "kinds", negative, True)
                for part in ("zz-decide__all", "options[1].amount", "an amount is never negative"):
                    self.assertIn(part, str(caught.exception))
            with self.subTest(job=amount):
                negative = job()
                negative["amount"] = amount
                negative["rows"]["rows"][0]["cells"][0] = items.money(amount)
                with self.assertRaises(ValueError) as caught:
                    items.fields(JOB, "jobs", negative, True)
                for part in ("zz-sweep__all", "amount", "an amount is never negative"):
                    self.assertIn(part, str(caught.exception))
        zero = decision()
        zero["options"][1]["amount"] = "0.00"
        self.assertEqual(json.loads(items.fields(KIND, "kinds", zero, True)["detail"])["options"][1]["amount"], "0.00")
        free = job()
        free["amount"] = "0.00"
        free["rows"]["rows"][0]["cells"][0] = items.money("0.00")
        self.assertEqual(json.loads(items.fields(JOB, "jobs", free, True)["detail"])["amount"], "0.00")
        self.assertIsNone(json.loads(items.fields(KIND, "kinds", decision(), True)["detail"])["options"][2]["amount"])

    def test_a_negative_fact_figure_and_a_negative_effect_figure_are_still_accepted(self):
        item = decision()
        item["facts"][0]["figure"] = items.money("-12.50")
        item["options"][0]["effect"] = [{"key": KIND + ".effect.order", "before": items.money("-3.00"), "after": items.number(-2)}]
        detail = json.loads(items.fields(KIND, "kinds", item, True)["detail"])
        self.assertEqual(detail["facts"][0]["figure"], {"money": "-12.50"})
        self.assertEqual(detail["options"][0]["effect"][0]["before"], {"money": "-3.00"})

    def test_the_detail_is_canonical_two_runs_equal_and_the_order_of_the_keys_is_irrelevant(self):
        first = items.fields(KIND, "kinds", decision(), True)
        second = items.fields(KIND, "kinds", decision(), True)
        self.assertEqual(first, second)
        shuffled = {name: value for name, value in reversed(list(decision().items()))}
        shuffled["options"] = [{name: value for name, value in reversed(list(option.items()))} for option in shuffled["options"]]
        self.assertEqual(items.fields(KIND, "kinds", shuffled, True), first)
        text = first["detail"]
        self.assertEqual(text, json.dumps(json.loads(text), sort_keys=True, separators=(",", ":")))
        self.assertTrue(text.isascii())

    def test_the_defaults_are_written_out_so_leaving_them_out_is_the_same_item(self):
        bare = {"subject": "all", "rows": decision()["rows"], "deadline": "2026-12-13", "moneyAtRisk": "343457.50",
                "options": [{"id": "cancel", "productNumber": 1, "labels": ["recommended"], "amount": None}]}
        explicit = copy.deepcopy(bare)
        explicit.update(params={}, facts=[])
        explicit["options"][0].update(params={}, effect=[], notes=[])
        self.assertEqual(items.fields(KIND, "kinds", bare), items.fields(KIND, "kinds", explicit))
        self.assertEqual(json.loads(items.fields(KIND, "kinds", bare)["detail"])["params"], {})

    def test_the_rows_are_not_stored_and_are_given_by_rows(self):
        shown = items.rows(KIND, "kinds", decision())
        self.assertEqual(shown["main"], 1)
        self.assertEqual([row["kind"] for row in shown["rows"]], ["total", "row", "left-out"])
        self.assertEqual(shown["rows"][1]["changedBy"], ["cancel"])
        self.assertEqual(shown["rows"][2]["note"], "zz-decide.note.left-out")
        self.assertEqual(shown["rows"][0]["cells"][1], {"money": "343457.50"})
        self.assertEqual(items.rows(JOB, "jobs", job())["rows"][1]["kind"], "left-out")

    def test_a_row_may_carry_the_instant_it_was_chased_and_it_is_served_but_never_stored(self):
        item = decision()
        item["rows"]["rows"][1]["chasedAt"] = INSTANT
        item["rows"]["rows"][2]["chasedAt"] = INSTANT
        shown = items.rows(KIND, "kinds", item)
        self.assertEqual([row.get("chasedAt") for row in shown["rows"]], [None, INSTANT, INSTANT])
        self.assertEqual(items.rows(KIND, "kinds", decision())["rows"][1].get("chasedAt"), None)
        self.assertNotIn("chasedAt", items.rows(KIND, "kinds", decision())["rows"][1])
        self.assertNotIn("chasedAt", items.fields(KIND, "kinds", item)["detail"])
        self.assertEqual(items.fields(KIND, "kinds", item), items.fields(KIND, "kinds", decision()))

    def test_detail_length_is_the_declared_max_length_of_the_detail_attribute(self):
        with open(CANDIDATE_OBJECT, encoding="utf-8") as handle:
            declared = re.search(r'\{"name": "detail"[^}]*"maxLength": (\d+)', handle.read())
        self.assertIsNotNone(declared, "the detail attribute is declared in the XData")
        self.assertEqual(items.DETAIL_LENGTH, int(declared.group(1)))

    def test_the_kind_length_is_the_declared_max_length_of_the_kind_attribute(self):
        declared = kind_length_declared()
        self.assertIsNotNone(declared, "the kind attribute is declared in the XData")
        self.assertEqual(candidates.KIND_LENGTH, int(declared.group(1)))

    def test_a_decimal_money_and_an_integer_money_are_two_places(self):
        self.assertEqual(items.money(Decimal("12.345")), {"money": "12.35"})
        self.assertEqual(items.money(7), {"money": "7.00"})
        self.assertEqual(items.money("96134.00"), {"money": "96134.00"})
        for bad in (1.5, "96134", "96134.0", True, None):
            with self.assertRaises(ValueError, msg=repr(bad)):
                items.money(bad)

    def test_a_money_too_large_to_round_is_a_value_error_not_an_arithmetic_one(self):
        for big in (10 ** 30, Decimal(10) ** 30, -(10 ** 30), Decimal("1E+40")):
            with self.assertRaises(ValueError, msg=repr(big)) as caught:
                items.money(big)
            self.assertNotIsInstance(caught.exception, ArithmeticError)
        for bad in (Decimal("NaN"), Decimal("Infinity")):
            with self.assertRaises(ValueError, msg=repr(bad)):
                items.money(bad)
        item = decision()
        item["moneyAtRisk"] = 10 ** 30
        with self.assertRaises(ValueError) as caught:
            items.fields(KIND, "kinds", item)
        self.assertIn("zz-decide__all", str(caught.exception))
        self.assertIn("moneyAtRisk", str(caught.exception))

    def test_money_date_and_instant_take_ascii_digits_only(self):
        arabic = "".join(chr(0x0660 + int(digit)) for digit in "20261211")
        year, month, day = arabic[:4], arabic[4:6], arabic[6:]
        for call in (
            lambda: items.money("%s.00" % arabic),
            lambda: items.money("12.%s" % arabic[:2]),
            lambda: items.date("%s-%s-%s" % (year, month, day)),
            lambda: items.at("%s-%s-%sT10:00:00Z" % (year, month, day)),
            lambda: items.at("2026-12-11T%s:00:00Z" % arabic[:2]),
        ):
            with self.assertRaises(ValueError):
                call()
        self.assertEqual(items.money("12.34"), {"money": "12.34"})
        self.assertEqual(items.at("2026-12-11T10:00:00Z"), {"at": "2026-12-11T10:00:00Z"})
        self.assertNotRegex("\u0661\u0662.\u0663\u0664", items.MONEY)
        self.assertNotRegex("\u0662\u0660\u0662\u0666-\u0661\u0662-\u0661\u0661", items.DATE)
        self.assertNotRegex("2026-12-11T\u0661\u0660:00:00Z", items.INSTANT)

    def test_the_other_helpers_refuse_what_is_not_theirs(self):
        self.assertEqual(items.number(12), {"number": 12})
        self.assertEqual(items.count(3, "k.unit"), {"count": 3, "unit": "k.unit"})
        self.assertEqual(items.date("2026-12-11"), {"date": "2026-12-11"})
        self.assertEqual(items.text("x"), {"text": "x"})
        self.assertEqual(items.at("2026-12-11T14:05:00Z"), {"at": "2026-12-11T14:05:00Z"})
        for call in (lambda: items.number(1.0), lambda: items.number(True), lambda: items.count(-1, "k.unit"), lambda: items.count(1, "unit"), lambda: items.date("2026-02-30"), lambda: items.date("12/11/2026"), lambda: items.text(3), lambda: items.at("2026-12-11 14:05:00"), lambda: items.at("2026-12-11T25:00:00Z")):
            with self.assertRaises(ValueError):
                call()


class BreachTest(ItemProbe):
    def test_a_chased_at_that_is_not_an_instant_is_a_breach(self):
        for value in ("2026-12-12", "2026-12-12 09:30:00", "2026-13-12T09:30:00Z", "2026-12-12T09:30:00", "", None, 5):
            with self.subTest(value=value):
                self.breach(lambda item: item["rows"]["rows"][1].update(chasedAt=value), "rows.rows[1].chasedAt")

    def test_a_chased_at_on_the_total_row_is_a_breach(self):
        self.breach(lambda item: item["rows"]["rows"][0].update(chasedAt=INSTANT), "rows.rows[0].chasedAt", "total row")

    def test_two_recommended_options_are_a_breach(self):
        message = self.breach(lambda item: item["options"][1].update(labels=["recommended"]), "zz-decide__all", "options", "exactly one")
        self.assertIn("2 options", message)

    def test_no_recommended_option_is_a_breach(self):
        self.breach(lambda item: item["options"][0].update(labels=[]), "options", "0 options labeled recommended")

    def test_an_option_id_that_is_not_kebab_case_is_a_breach(self):
        self.breach(lambda item: item["options"][0].update(id="Best"), "zz-decide__all", "options[0].id", "'Best'")

    def test_two_options_with_one_id_or_one_number_are_a_breach(self):
        self.breach(lambda item: item["options"][1].update(id="cancel"), "options[1].id")
        self.breach(lambda item: item["options"][1].update(productNumber=1), "options[1].productNumber")
        self.breach(lambda item: item["options"][1].update(productNumber=0), "options[1].productNumber")

    def test_a_label_the_interface_does_not_know_is_a_breach(self):
        self.breach(lambda item: item["options"][1].update(labels=["cautious", "best"]), "options[1].labels", "'best'")

    def test_a_key_of_another_kind_is_a_breach(self):
        self.breach(lambda item: item["facts"][0].update(key="other-kind.fact.cover"), "facts[0].key", "zz-decide.")
        self.breach(lambda item: item["options"][0]["effect"][0].update(key="other.effect.order"), "options[0].effect[0].key")
        self.breach(lambda item: item["rows"]["columns"].__setitem__(0, "other.col.part"), "rows.columns[0]")
        self.breach(lambda item: item["rows"]["rows"][2].update(note="other.note.left-out"), "rows.rows[2].note")

    def test_a_float_is_a_breach_in_every_place_money_goes(self):
        for name, edit in (
            ("moneyAtRisk", lambda item: item.update(moneyAtRisk=343457.5)),
            ("options[0].amount", lambda item: item["options"][0].update(amount=343457.5)),
            ("facts[1].figure", lambda item: item["facts"][1].update(figure={"number": 1.5})),
            ("params.share", lambda item: item["params"].update(share={"money": 1.5})),
            ("effect", lambda item: item["options"][0]["effect"][0].update(after={"money": 1.5})),
        ):
            item = decision()
            edit(item)
            with self.assertRaises(ValueError, msg=name) as caught:
                items.fields(KIND, "kinds", item)
            self.assertIn("zz-decide__all", str(caught.exception))
            self.assertIn(name.split(".")[0].split("[")[0], str(caught.exception))

    def refused(self, edit, *phrases):
        """The ValueError items.fields raises for a decision that edit breaks: it names the candidate uid and every phrase."""
        item = decision()
        edit(item)
        with self.assertRaises(ValueError) as caught:
            items.fields(KIND, "kinds", item)
        message = str(caught.exception)
        self.assertIn("zz-decide__all", message)
        for phrase in phrases:
            self.assertIn(phrase, message)
        return message

    def test_a_week_column_is_a_key_or_a_key_with_a_fallback_both_of_the_kind(self):
        item = decision()
        item["weeks"]["columns"] = [{"key": KIND + ".part008.need", "fallback": KIND + ".col.need"}]
        stored = json.loads(items.fields(KIND, "kinds", item)["detail"])["weeks"]["columns"]
        self.assertEqual(stored, [{"fallback": KIND + ".col.need", "key": KIND + ".part008.need"}])
        for name, column, phrase in (
            ("no fallback", {"key": KIND + ".part008.need"}, "weeks.columns[0]"),
            ("a key of another kind", {"key": "other-kind.part008.need", "fallback": KIND + ".col.need"}, "weeks.columns[0].key"),
            ("a fallback of another kind", {"key": KIND + ".part008.need", "fallback": "other-kind.col.need"}, "weeks.columns[0].fallback"),
            ("an extra name", {"key": KIND + ".part008.need", "fallback": KIND + ".col.need", "params": {}}, "weeks.columns[0]"),
            ("a number", 7, "weeks.columns[0]"),
        ):
            with self.subTest(name):
                self.refused(lambda one: one["weeks"].update(columns=[column]), phrase)

    def test_an_instant_is_a_parameter_only_never_a_figure_an_effect_a_cell_or_a_week_cell(self):
        when = items.at("2026-12-11T14:05:00Z")
        self.refused(lambda item: item["facts"][1].update(figure=when), "facts[1].figure", "at")
        self.refused(lambda item: item["options"][0]["effect"][0].update(before=when), "options[0].effect[0].before")
        self.refused(lambda item: item["options"][0]["effect"][0].update(after=when), "options[0].effect[0].after")
        self.refused(lambda item: item["rows"]["rows"][1]["cells"].__setitem__(0, when), "rows.rows[1].cells[0]")
        self.refused(lambda item: item["weeks"]["weeks"][0]["cells"].__setitem__(0, when), "weeks.weeks[0].cells[0]")
        item = decision()
        item["params"]["when"] = when
        items.fields(KIND, "kinds", item)

    def test_a_text_is_no_fact_figure(self):
        self.refused(lambda item: item["facts"][1].update(figure=items.text("many")), "facts[1].figure", "text")

    def test_a_text_is_a_breach_in_every_stored_part_naming_the_field(self):
        free = items.text("free words")
        edits = (
            ("params.note", lambda item: item["params"].update(note=free)),
            ("facts[1].params.part", lambda item: item["facts"][1]["params"].update(part=free)),
            ("options[1].params.note", lambda item: item["options"][1].update(params={"note": free})),
            ("options[0].effect[0].before", lambda item: item["options"][0]["effect"][0].update(before=free)),
            ("options[0].effect[0].after", lambda item: item["options"][0]["effect"][0].update(after=free)),
            ("weeks.weeks[0].cells[0]", lambda item: item["weeks"]["weeks"][0]["cells"].__setitem__(0, free)),
        )
        for field, edit in edits:
            with self.subTest(field=field):
                self.refused(edit, field, "text")
                self.breach(edit, "zz-decide__all", field, "text")

    def test_a_text_is_still_a_row_cell_which_is_never_stored(self):
        item = decision()
        item["rows"]["rows"][1]["cells"][0] = items.text("free words")
        stored = items.fields(KIND, "kinds", item)["detail"]
        self.assertNotIn("free words", stored)
        self.assertEqual(items.rows(KIND, "kinds", item)["rows"][1]["cells"][0], {"text": "free words"})

    def test_a_key_is_a_row_cell_of_the_kind_and_is_kept_by_rows(self):
        key = items.keyed("zz-decide.row.overdue")
        self.assertEqual(key, {"key": "zz-decide.row.overdue"})
        item = decision()
        item["rows"]["rows"][1]["cells"][0] = key
        stored = items.fields(KIND, "kinds", item)["detail"]
        self.assertNotIn("zz-decide.row.overdue", stored)
        self.assertEqual(items.rows(KIND, "kinds", item)["rows"][1]["cells"][0], key)

    def test_a_key_cell_of_another_kind_a_malformed_key_or_a_non_string_is_refused(self):
        for name, cell in (
            ("another kind", {"key": "other-kind.row.overdue"}),
            ("two segments", {"key": "zz-decide.overdue"}),
            ("four segments", {"key": "zz-decide.row.overdue.more"}),
            ("upper case", {"key": "zz-decide.Row.overdue"}),
            ("a number", {"key": 3}),
            ("an empty key", {"key": ""}),
            ("a key with a unit", {"key": "zz-decide.row.overdue", "unit": "zz-decide.line"}),
        ):
            with self.subTest(name=name):
                item = decision()
                item["rows"]["rows"][1]["cells"][0] = cell
                with self.assertRaises(ValueError) as caught:
                    items.rows(KIND, "kinds", item)
                self.assertIn("zz-decide__all", str(caught.exception))
                self.assertIn("rows.rows[1].cells[0]", str(caught.exception))

    def test_a_key_is_no_value_in_a_fact_figure_an_effect_or_a_week_cell(self):
        key = items.keyed("zz-decide.row.overdue")
        self.refused(lambda item: item["facts"][1].update(figure=key), "facts[1].figure", "key")
        self.refused(lambda item: item["options"][0]["effect"][0].update(after=key), "options[0].effect[0].after", "key")
        self.refused(lambda item: item["weeks"]["weeks"][0]["cells"].__setitem__(0, key), "weeks.weeks[0].cells[0]", "key")

    def test_a_key_of_the_kind_is_a_stored_parameter_in_every_place_a_parameter_goes(self):
        key = items.keyed("zz-decide.part.title")
        item = decision()
        item["params"]["title"] = key
        item["facts"][1]["params"]["part"] = key
        item["options"][1]["params"] = {"part": key}
        detail = json.loads(items.fields(KIND, "kinds", item)["detail"])
        self.assertEqual(detail["params"]["title"], key)
        self.assertEqual(detail["facts"][1]["params"]["part"], key)
        self.assertEqual(detail["options"][1]["params"]["part"], key)

    def test_a_key_parameter_of_another_kind_of_two_segments_or_a_text_is_refused(self):
        for name, value in (
            ("another kind", {"key": "other-kind.part.title"}),
            ("two segments", {"key": "zz-decide.title"}),
            ("four segments", {"key": "zz-decide.part.title.more"}),
            ("a text", items.text("Candy canes")),
            ("a key with a unit", {"key": "zz-decide.part.title", "unit": "zz-decide.line"}),
        ):
            with self.subTest(name=name):
                self.refused(lambda item: item["params"].__setitem__("title", value), "params.title")

    def test_keyed_makes_the_value_of_a_catalog_key_of_three_segments(self):
        self.assertEqual(items.keyed("a.b.c"), {"key": "a.b.c"})
        for bad in (3, None, "", "a.b", "a.b.c.d", "A.b.c", "a..c"):
            with self.subTest(bad=bad):
                with self.assertRaises(ValueError):
                    items.keyed(bad)

    def test_a_count_unit_must_be_a_key_of_the_kind_wherever_a_count_appears(self):
        other = items.count(3, "other-kind.line")
        for field, edit in (
            ("params.lines", lambda item: item["params"].__setitem__("lines", other)),
            ("facts[1].figure", lambda item: item["facts"][1].update(figure=other)),
            ("options[0].params.n", lambda item: item["options"][0].update(params={"n": other})),
            ("options[0].effect[0].before", lambda item: item["options"][0]["effect"][0].update(before=other)),
            ("options[0].effect[0].after", lambda item: item["options"][0]["effect"][0].update(after=other)),
            ("rows.rows[1].cells[0]", lambda item: item["rows"]["rows"][1]["cells"].__setitem__(0, other)),
            ("weeks.weeks[0].cells[0]", lambda item: item["weeks"]["weeks"][0]["cells"].__setitem__(0, other)),
        ):
            with self.subTest(field=field):
                self.refused(edit, field, "other-kind.line", "zz-decide.")
        self.refused(lambda item: item["params"].__setitem__("lines", items.count(3, "zz-decidex.line")), "params.lines")
        job_item = job()
        job_item["facts"][0]["figure"] = items.count(7, "other-kind.lot")
        with self.assertRaises(ValueError) as caught:
            items.fields(JOB, "jobs", job_item)
        self.assertIn("zz-sweep__all", str(caught.exception))
        self.assertIn("facts[0].figure", str(caught.exception))

    def test_a_float_that_reaches_detect_is_refused_before_the_interface_sees_it(self):
        self.write_kind(item=dict(decision(), moneyAtRisk=343457.5))
        with self.assertRaises(plugins.PluginError) as caught:
            self.detect()
        self.assertIn("detect returned a float", str(caught.exception))

    def test_a_decimal_that_reaches_detect_is_given_as_its_string(self):
        item = decision()
        item["moneyAtRisk"] = "343457.50"
        self.write("kinds", "zz_decide", 'STEP = "0"\nKIND = "zz-decide"\n\n\ndef detect(tables, context, readings):\n    import decimal\n    item = %r\n    item["options"][0]["amount"] = decimal.Decimal("343457.50")\n    return [item]\n' % item)
        self.assertEqual(json.loads(self.detect()[0]["fields"]["detail"])["options"][0]["amount"], "343457.50")

    def test_a_left_out_row_that_is_not_last_is_a_breach(self):
        def edit(item):
            rows = item["rows"]["rows"]
            rows[1], rows[2] = rows[2], rows[1]
        self.breach(edit, "rows.rows[2].kind", "left-out rows come last")

    def test_a_left_out_row_with_no_note_and_a_note_on_another_row_are_breaches(self):
        self.breach(lambda item: item["rows"]["rows"][2].pop("note"), "rows.rows[2]", "no note")
        self.breach(lambda item: item["rows"]["rows"][1].update(note=KIND + ".note.x"), "rows.rows[1].note")

    def test_a_total_row_that_is_not_first_or_not_alone_is_a_breach(self):
        self.breach(lambda item: item["rows"]["rows"][1].update(kind="total"), "rows.rows[1].kind")
        self.breach(lambda item: item["rows"]["rows"][0].update(kind="row"), "rows.rows[0].kind")

    def test_a_total_row_main_cell_that_differs_from_the_main_value_is_a_breach(self):
        message = self.breach(lambda item: item["rows"]["rows"][0]["cells"].__setitem__(1, items.money("1.00")), "rows.rows[0].cells[1]")
        self.assertIn("343457.50", message)
        self.breach(lambda item: item["rows"].update(main=0), "rows.rows[0].cells[0]")
        self.breach(lambda item: item["rows"].update(main=2), "rows.main")

    def test_a_decision_total_row_main_cell_may_be_a_count_and_a_differing_money_or_a_job_count_is_still_a_breach(self):
        counted = decision()
        counted["rows"]["rows"][0]["cells"][1] = items.count(48640, KIND + ".unit")
        self.write_kind(counted)
        self.assertEqual(json.loads(self.detect()[0]["fields"]["detail"])["moneyAtRisk"], "343457.50")
        self.breach(lambda item: item["rows"]["rows"][0]["cells"].__setitem__(1, items.money("1.00")), "rows.rows[0].cells[1]")
        self.breach(lambda item: item["rows"]["rows"][0]["cells"].__setitem__(0, items.count(7, JOB + ".lot")), "rows.rows[0].cells[0]", kind=False)

    def test_a_job_total_row_must_equal_its_amount_and_a_job_with_no_amount_has_no_main_check(self):
        self.breach(lambda item: item["rows"]["rows"][0]["cells"].__setitem__(0, items.money("1.00")), "rows.rows[0].cells[0]", kind=False)
        free = job()
        free["amount"] = None
        free["rows"]["rows"][0]["cells"][0] = items.number(7)
        self.write_job(free)
        self.assertEqual(json.loads(self.detect()[0]["fields"]["detail"])["amount"], None)

    def test_a_changed_by_entry_that_is_not_a_string_is_a_breach_naming_the_row_and_never_a_type_error(self):
        for bad in (["cancel"], {"id": "cancel"}, 1, None, True):
            with self.subTest(bad=bad):
                self.breach(lambda item, bad=bad: item["rows"]["rows"][1].update(changedBy=[bad]), "zz-decide__all", "rows.rows[1].changedBy", "string")
                self.refused(lambda item, bad=bad: item["rows"]["rows"][1].update(changedBy=[bad]), "rows.rows[1].changedBy")

    def test_a_row_changed_by_an_option_the_item_lacks_and_a_job_row_changed_by_any_are_breaches(self):
        self.breach(lambda item: item["rows"]["rows"][1].update(changedBy=["nope"]), "rows.rows[1].changedBy", "'nope'")
        self.breach(lambda item: item["rows"]["rows"].insert(1, {"kind": "row", "cells": [items.money("1.00")], "changedBy": ["cancel"]}), "rows.rows[1].changedBy", kind=False)

    def padded(self, length):
        """A decision whose detail, with its plan acting as the probe module's does, is exactly length characters: padded with the
        letters of one note key."""
        item = decision()
        item["facts"][0]["notes"].append(KIND + ".pad.x")
        base = len(items.fields(KIND, "kinds", item, True)["detail"])
        item["facts"][0]["notes"][-1] = KIND + ".pad." + "x" * (length - base + 1)
        return item

    def test_a_detail_over_the_length_is_a_breach_that_names_the_candidate_and_both_lengths(self):
        item = self.padded(items.DETAIL_LENGTH + 1)
        with self.assertRaises(ValueError) as caught:
            items.fields(KIND, "kinds", item, True)
        message = str(caught.exception)
        self.assertIn("the candidate zz-decide__all: its detail is %d characters, and the most is %d" % (items.DETAIL_LENGTH + 1, items.DETAIL_LENGTH), message)
        self.breach(lambda one: one.update(self.padded(items.DETAIL_LENGTH + 1)), "zz-decide__all", "its detail is %d" % (items.DETAIL_LENGTH + 1), "the most is %d" % items.DETAIL_LENGTH)

    def test_a_detail_of_exactly_the_length_is_kept(self):
        self.assertEqual(len(items.fields(KIND, "kinds", self.padded(items.DETAIL_LENGTH), True)["detail"]), items.DETAIL_LENGTH)
        self.assertEqual(len(items.fields(KIND, "kinds", self.padded(items.DETAIL_LENGTH - 1), True)["detail"]), items.DETAIL_LENGTH - 1)

    def test_an_unknown_top_level_key_is_a_breach(self):
        self.breach(lambda item: item.update(title="x"), "the candidate", "title", "does not know")

    def test_a_decision_with_no_option_is_a_breach(self):
        self.breach(lambda item: item.update(options=[]), "options", "at least one option")

    def test_a_job_with_options_is_a_breach(self):
        self.breach(lambda item: item.update(options=decision()["options"]), "options", "does not know", kind=False)

    def test_a_decision_with_an_amount_is_a_breach(self):
        self.breach(lambda item: item.update(amount="1.00"), "amount", "does not know")

    def test_a_missing_required_key_is_a_breach(self):
        for name in ("rows", "deadline", "moneyAtRisk", "options"):
            self.breach(lambda item, name=name: item.pop(name), "lacks the key " + name)
        self.breach(lambda item: item.pop("amount"), "lacks the key amount", kind=False)

    def test_a_deadline_that_is_not_a_date_and_a_count_with_no_unit_are_breaches(self):
        self.breach(lambda item: item.update(deadline="2026-13-01"), "deadline")
        self.breach(lambda item: item["params"].update(lines={"count": 3}), "params.lines")
        self.breach(lambda item: item["params"].update(lines={"count": 3, "unit": "zz-decide.line", "extra": 1}), "params.lines")
        self.breach(lambda item: item["params"].update(Bad=items.number(1)), "params")

    def test_counts_beyond_their_total_are_a_breach(self):
        self.breach(lambda item: item["facts"][0].update(counts={"count": 9, "total": 8}), "facts[0].counts")
        self.breach(lambda item: item["facts"][0].update(counts={"count": 0, "total": 0}), "facts[0].counts")

    def test_a_week_with_the_wrong_number_of_cells_is_a_breach(self):
        self.breach(lambda item: item["weeks"]["weeks"][0]["cells"].append(items.number(1)), "weeks.weeks[0].cells")

    def test_a_week_that_is_no_calendar_date_and_a_label_named_twice_are_breaches(self):
        self.breach(lambda item: item["weeks"]["weeks"][0].update(week="2026-13-45"), "zz-decide__all", "weeks.weeks[0].week", "2026-13-45")
        self.breach(lambda item: item["options"][1].update(labels=["cautious", "cautious"]), "zz-decide__all", "options[1].labels", "names a label twice")

    def test_a_job_candidate_is_given_to_fields_with_the_wrong_group_and_a_not_object_candidate_is_refused(self):
        with self.assertRaises(ValueError) as caught:
            items.fields(KIND, "warnings", decision())
        self.assertIn("the candidate zz-decide__all: the group 'warnings' is none of kinds, jobs", str(caught.exception))
        with self.assertRaises(ValueError):
            items.fields(KIND, "kinds", [decision()])
        with self.assertRaises(ValueError) as caught:
            items.fields(KIND, "kinds", dict(decision(), subject=""))
        self.assertIn("subject", str(caught.exception))


class PlanTest(ItemProbe):
    def item(self, group, name):
        return {"group": group, "id": name, "step": "0"}

    def test_a_plan_is_checked_and_its_created_uids_are_the_candidates_uid_and_the_place(self):
        self.write_kind()
        found = self.detect()[0]
        answer = plugins.plan(self.item("kinds", KIND), {}, CONTEXT, found, "cancel", self.groups)
        self.assertEqual(sorted(answer), ["logRecord", "operations"])
        self.assertEqual([one["op"] for one in answer["operations"]], ["create", "create", "create", "set", "delete"])
        self.assertEqual([one["uid"] for one in answer["operations"][:3]], ["zz-decide__all__1", "zz-decide__all__2", "zz-decide__all__3"])
        self.assertEqual(answer["operations"][1]["values"], {"order": "zz-decide__all__1", "quantity": 3})
        self.assertEqual(answer["operations"][3]["values"], {"stoppedAt": "@now"})
        self.assertNotIn("values", answer["operations"][4])
        self.assertEqual(answer["logRecord"], {"option": "cancel"})

    def test_a_job_plan_takes_no_option(self):
        self.write_job()
        found = self.detect()[0]
        answer = plugins.plan(self.item("jobs", JOB), {}, CONTEXT, found, None, self.groups)
        self.assertEqual(answer["logRecord"], {"option": None})
        self.assertEqual(answer["operations"][0]["uid"], "zz-sweep__all__1")

    def test_a_candidate_with_no_string_uid_is_a_breach_naming_the_module(self):
        self.write("jobs", "zz_sweep", source(JOB, job(), plan=False) + "\n\ndef plan(tables, context, candidate, option):\n    return {'operations': [{'op': 'delete', 'object': 'Part', 'uid': 'part-1'}], 'logRecord': None}\n")
        found = self.detect()[0]
        self.assertEqual(plugins.plan(self.item("jobs", JOB), {}, CONTEXT, found, None, self.groups)["operations"][0]["uid"], "part-1")
        for bad in (None, 7, ["zz-sweep__all"], ""):
            with self.subTest(uid=bad):
                with self.assertRaises(plugins.PluginError) as caught:
                    plugins.plan(self.item("jobs", JOB), {}, CONTEXT, dict(found, uid=bad), None, self.groups)
                self.assertIn("%s.jobs.zz_sweep" % self.package, str(caught.exception))
                self.assertIn("uid", str(caught.exception))
        without = {name: value for name, value in found.items() if name != "uid"}
        with self.assertRaises(plugins.PluginError) as caught:
            plugins.plan(self.item("jobs", JOB), {}, CONTEXT, without, None, self.groups)
        self.assertIn("%s.jobs.zz_sweep" % self.package, str(caught.exception))
        with self.assertRaises(plugins.PluginError):
            plugins.plan(self.item("jobs", JOB), {}, CONTEXT, "zz-sweep__all", None, self.groups)

    def test_an_item_whose_group_is_neither_kinds_nor_jobs_is_a_breach_naming_the_module(self):
        self.write("warnings", "zz_warn", source("zz-warn", {"subject": "all"}))
        with self.assertRaises(plugins.PluginError) as caught:
            plugins.plan(self.item("warnings", "zz-warn"), {}, CONTEXT, {"uid": "zz-warn__all"}, None, self.groups)
        self.assertIn("%s.warnings.zz_warn" % self.package, str(caught.exception))
        self.assertIn("kinds, jobs", str(caught.exception))

    def test_a_job_given_an_option_is_a_breach_naming_the_module(self):
        self.write_job()
        found = self.detect()[0]
        with self.assertRaises(plugins.PluginError) as caught:
            plugins.plan(self.item("jobs", JOB), {}, CONTEXT, found, "cancel", self.groups)
        self.assertIn("%s.jobs.zz_sweep" % self.package, str(caught.exception))
        self.assertIn("takes no option", str(caught.exception))
        self.assertIn("zz-sweep__all", str(caught.exception))

    def test_a_decision_given_an_option_it_does_not_list_is_a_breach_naming_the_module(self):
        self.write_kind()
        found = self.detect()[0]
        for bad in ("nope", None, "", ["cancel"]):
            with self.subTest(option=bad):
                with self.assertRaises(plugins.PluginError) as caught:
                    plugins.plan(self.item("kinds", KIND), {}, CONTEXT, found, bad, self.groups)
                self.assertIn("%s.kinds.zz_decide" % self.package, str(caught.exception))
                self.assertIn("zz-decide__all", str(caught.exception))
        for good in ("cancel", "cancel-half", "keep"):
            self.assertEqual(plugins.plan(self.item("kinds", KIND), {}, CONTEXT, found, good, self.groups)["logRecord"], {"option": good})

    def test_a_decision_candidate_with_no_detail_that_lists_options_is_a_breach_naming_the_module(self):
        self.write_kind()
        found = self.detect()[0]
        for bad in ({}, {"detail": "not json"}, {"detail": "{}"}, {"detail": 5}):
            with self.subTest(fields=bad):
                with self.assertRaises(plugins.PluginError) as caught:
                    plugins.plan(self.item("kinds", KIND), {}, CONTEXT, dict(found, fields=bad), "cancel", self.groups)
                self.assertIn("%s.kinds.zz_decide" % self.package, str(caught.exception))

    def test_a_module_with_no_plan_is_a_breach(self):
        self.write("jobs", "zz_plain", source("zz-plain", job("zz-plain"), plan=False))
        found = plugins.detect([self.item("jobs", "zz-plain")], {}, CONTEXT, None, self.groups)[0]
        with self.assertRaises(plugins.PluginError) as caught:
            plugins.plan(self.item("jobs", "zz-plain"), {}, CONTEXT, found, None, self.groups)
        self.assertIn("%s.jobs.zz_plain" % self.package, str(caught.exception))
        self.assertIn("no plan", str(caught.exception))

    def planning(self, operations, log="None"):
        body = "\n\ndef plan(tables, context, candidate, option):\n    return {'operations': %s, 'logRecord': %s}\n" % (operations, log)
        self.write("kinds", "zz_decide", source(KIND, decision(), plan=False) + body)
        found = self.detect()[0]
        with self.assertRaises(plugins.PluginError) as caught:
            plugins.plan(self.item("kinds", KIND), {}, CONTEXT, found, "cancel", self.groups)
        self.assertIn("%s.kinds.zz_decide" % self.package, str(caught.exception))
        return str(caught.exception)

    def test_a_line_before_its_order_is_a_breach(self):
        message = self.planning("[{'op': 'create', 'object': 'Line', 'uid': 'zz-decide__all__1', 'values': {'order': 'zz-decide__all__2'}}, {'op': 'create', 'object': 'Order', 'uid': 'zz-decide__all__2', 'values': {'state': 'new'}}]")
        self.assertIn("a later operation creates", message)

    def test_an_operation_on_the_uid_a_later_create_makes_is_a_breach(self):
        message = self.planning("[{'op': 'set', 'object': 'Order', 'uid': 'zz-decide__all__2', 'values': {'state': 'new'}}, {'op': 'create', 'object': 'Order', 'uid': 'zz-decide__all__2', 'values': {'state': 'new'}}]")
        self.assertIn("operations[0].uid names zz-decide__all__2, which a later operation creates", message)

    def test_a_create_or_a_set_with_no_values_is_a_breach(self):
        self.assertIn("operations[0].values is not a non-empty object", self.planning("[{'op': 'create', 'object': 'Order', 'uid': 'zz-decide__all__1'}]"))
        self.assertIn("operations[0].values is not a non-empty object", self.planning("[{'op': 'set', 'object': 'Part', 'uid': 'p', 'values': {}}]"))

    def test_a_log_record_holds_plain_data_such_as_a_list_of_orders(self):
        pack = {"orders": [{"order": "o1", "ship": True, "lines": 131}, {"order": "o2", "ship": False, "note": None}], "summary": {"ship": 131, "wait": 8}}
        body = "\n\ndef plan(tables, context, candidate, option):\n    return {'operations': [], 'logRecord': %r}\n" % (pack,)
        self.write("kinds", "zz_decide", source(KIND, decision(), plan=False) + body)
        found = self.detect()[0]
        self.assertEqual(plugins.plan(self.item("kinds", KIND), {}, CONTEXT, found, "cancel", self.groups)["logRecord"], pack)
        with self.assertRaises(ValueError) as caught:
            items.check_plan("k__a", {"operations": [], "logRecord": {"orders": [{"weight": 1.5}]}})
        self.assertIn("logRecord.orders[0].weight", str(caught.exception))
        self.assertIn("float", str(caught.exception))

    def test_a_wrong_created_uid_is_a_breach(self):
        message = self.planning("[{'op': 'create', 'object': 'Order', 'uid': 'zz-decide__all__2', 'values': {'state': 'new'}}]")
        self.assertIn("makes zz-decide__all__1", message)

    def test_an_operation_that_is_not_set_create_or_delete_is_a_breach(self):
        self.assertIn("set, create, delete", self.planning("[{'op': 'update', 'object': 'Part', 'uid': 'p', 'values': {'a': 1}}]"))

    def test_a_float_in_a_plan_is_a_breach(self):
        self.assertIn("float", self.planning("[{'op': 'set', 'object': 'Part', 'uid': 'p', 'values': {'cost': 1.5}}]"))
        self.assertIn("float", self.planning("[]", "{'cost': 1.5}"))

    def test_a_plan_that_is_not_plain_or_has_an_unknown_part_is_a_breach(self):
        self.assertIn("cross the bridge", self.planning("[{'op': 'set', 'object': 'Part', 'uid': 'p', 'values': {'a': object()}}]"))
        self.assertIn("does not know", self.planning("[{'op': 'set', 'object': 'Part', 'uid': 'p', 'values': {'a': 1}, 'when': 1}]"))
        self.assertIn("a delete and has values", self.planning("[{'op': 'delete', 'object': 'Part', 'uid': 'p', 'values': {'a': 1}}]"))

    def test_a_plan_that_raises_names_the_module(self):
        self.write("kinds", "zz_decide", source(KIND, decision(), plan=False) + "\n\ndef plan(tables, context, candidate, option):\n    raise KeyError('boom')\n")
        found = self.detect()[0]
        with self.assertRaises(plugins.PluginError) as caught:
            plugins.plan(self.item("kinds", KIND), {}, CONTEXT, found, "cancel", self.groups)
        self.assertIn("plan failed", str(caught.exception))
        self.assertIn("KeyError", str(caught.exception))

    def test_check_plan_answers_a_plan_with_no_log_record_and_refuses_a_log_that_is_empty(self):
        self.assertEqual(items.check_plan("k__a", {"operations": []}), {"operations": [], "logRecord": None})
        with self.assertRaises(ValueError):
            items.check_plan("k__a", {"operations": [], "logRecord": {}})
        with self.assertRaises(ValueError):
            items.check_plan("k__a", {"operations": {}})
        self.assertEqual(items.created_uid("k__a", 2), "k__a__2")
        with self.assertRaises(ValueError):
            items.created_uid("k__a", 0)


if __name__ == "__main__":
    unittest.main()
