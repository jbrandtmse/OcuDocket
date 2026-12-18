"""Tier 1: the order of the decision list (engine.deadlines) and its step 2a engine case: the five decisions of PRD section 4 are read
from expected/supplied/2026-12-11/step-2a-engine.json through expected.read, never restated here."""
import os
import unittest

from ocudocket.engine import deadlines, figures_2a
from ocudocket_io import expected
from tests import dataset_cache

EXPECTED = os.path.join(dataset_cache.ROOT, "expected")
AS_OF = "2026-12-11"
KINDS = ("short-today", "stop-buying", "order-short-parts", "move-suppliers", "shipping-rule")


def case():
    found = expected.read(EXPECTED, "supplied", AS_OF, [figures_2a.OWNER])
    assert len(found) == 1
    return found[0]["figures"]


def decision_order(figures):
    """The figures of the file that belong to the decision-order case: this module pins the case, not need."""
    return {name: value for name, value in figures.items() if name.startswith("decision-order.")}


def decisions(figures, kinds=KINDS):
    return [{"uid": kind, "deadline": figures["decision-order.%s.deadline" % kind], "moneyAtRisk": figures["decision-order.%s.money-at-risk" % kind]} for kind in kinds]


def order(result):
    return [(one["id"], [decision["uid"] for decision in one["decisions"]]) for one in result]


class GroupTest(unittest.TestCase):
    def test_a_deadline_on_or_before_the_as_of_date_is_today_one_to_seven_days_after_is_this_week_and_later_is_later(self):
        cases = (("2026-12-10", "today"), ("2026-12-11", "today"), ("2026-12-12", "this-week"), ("2026-12-18", "this-week"), ("2026-12-19", "later"), ("2027-03-01", "later"))
        for deadline, expected_group in cases:
            with self.subTest(deadline=deadline):
                self.assertEqual(deadlines.group(deadline, AS_OF), expected_group)

    def test_the_boundaries_follow_the_as_of_date(self):
        self.assertEqual(deadlines.group("2026-12-14", "2026-12-14"), "today")
        self.assertEqual(deadlines.group("2026-12-21", "2026-12-14"), "this-week")
        self.assertEqual(deadlines.group("2026-12-22", "2026-12-14"), "later")

    def test_a_value_that_is_not_a_date_is_refused(self):
        for bad in ("2026-12-32", "11 Dec", None, 20261211):
            with self.subTest(bad=bad):
                with self.assertRaises(ValueError):
                    deadlines.group(bad, AS_OF)
        with self.assertRaises(ValueError):
            deadlines.group("2026-12-11", "tomorrow")


class OrderTest(unittest.TestCase):
    def test_the_five_decisions_of_section_4_come_in_the_stated_order(self):
        figures = case()
        result = deadlines.groups(decisions(figures), figures["decision-order.as-of"])
        self.assertEqual(order(result), [("today", ["short-today"]), ("this-week", ["stop-buying", "order-short-parts", "move-suppliers", "shipping-rule"])])

    def test_the_order_the_file_states_is_the_order_the_engine_works(self):
        figures = case()
        result = deadlines.groups(decisions(figures), figures["decision-order.as-of"])
        flat = [decision["uid"] for one in result for decision in one["decisions"]]
        self.assertEqual(flat, [figures["decision-order.%d" % place] for place in range(1, 6)])
        for one in result:
            for decision in one["decisions"]:
                self.assertEqual(figures["decision-order.%s.group" % decision["uid"]], one["id"])

    def test_at_step_2a_alone_today_is_empty_and_comes_first(self):
        figures = case()
        listed = figures["decision-order.step-2a.kinds"].split()
        result = deadlines.groups(decisions(figures, listed), figures["decision-order.as-of"])
        self.assertEqual(order(result), [("today", []), ("this-week", ["stop-buying", "shipping-rule"])])
        self.assertEqual([figures["decision-order.step-2a.%d" % place] for place in (1, 2)], ["stop-buying", "shipping-rule"])

    def test_today_is_always_first_and_the_other_groups_only_when_they_hold_a_decision(self):
        self.assertEqual(order(deadlines.groups([], AS_OF)), [("today", [])])
        later = [{"uid": "a", "deadline": "2027-01-15", "moneyAtRisk": "1.00"}]
        self.assertEqual(order(deadlines.groups(later, AS_OF)), [("today", []), ("later", ["a"])])
        week = [{"uid": "a", "deadline": "2026-12-18", "moneyAtRisk": "1.00"}]
        self.assertEqual(order(deadlines.groups(week, AS_OF)), [("today", []), ("this-week", ["a"])])

    def test_inside_a_group_money_comes_first_then_the_earlier_deadline_then_the_uid(self):
        same = [
            {"uid": "c", "deadline": "2026-12-14", "moneyAtRisk": "10.00"},
            {"uid": "b", "deadline": "2026-12-13", "moneyAtRisk": "10.00"},
            {"uid": "a", "deadline": "2026-12-13", "moneyAtRisk": "10.00"},
            {"uid": "z", "deadline": "2026-12-17", "moneyAtRisk": "9.99"},
            {"uid": "y", "deadline": "2026-12-12", "moneyAtRisk": "1000.00"},
        ]
        self.assertEqual(order(deadlines.groups(same, AS_OF))[1], ("this-week", ["y", "a", "b", "c", "z"]))

    def test_money_is_compared_as_a_number_not_as_text(self):
        pair = [{"uid": "small", "deadline": "2026-12-12", "moneyAtRisk": "99.00"}, {"uid": "large", "deadline": "2026-12-12", "moneyAtRisk": "1000.00"}]
        self.assertEqual(order(deadlines.groups(pair, AS_OF))[1], ("this-week", ["large", "small"]))

    def test_money_that_is_not_a_two_place_decimal_string_is_refused(self):
        for bad in (10.5, "10", "10.5", None):
            with self.subTest(bad=bad):
                with self.assertRaises(ValueError):
                    deadlines.groups([{"uid": "a", "deadline": "2026-12-12", "moneyAtRisk": bad}], AS_OF)

    def test_money_written_with_digits_other_than_ascii_is_refused(self):
        for bad in ("\u0661\u0662.\u0663\u0664", "12.\u0663\u0664", "\uff11\uff12.00"):
            with self.subTest(bad=bad):
                with self.assertRaises(ValueError):
                    deadlines.groups([{"uid": "a", "deadline": "2026-12-12", "moneyAtRisk": bad}], AS_OF)


class CaseTest(unittest.TestCase):
    def test_the_file_holds_the_five_decisions_and_the_step_2a_kinds(self):
        figures = case()
        for kind in KINDS:
            self.assertIn("decision-order.%s.deadline" % kind, figures)
            self.assertIn("decision-order.%s.money-at-risk" % kind, figures)
        self.assertEqual(figures["decision-order.step-2a.kinds"], "stop-buying shipping-rule")

    def test_the_engine_works_every_figure_of_the_case(self):
        found = expected.read(EXPECTED, "supplied", AS_OF, [figures_2a.OWNER])
        found[0]["figures"] = decision_order(found[0]["figures"])
        worked = figures_2a.worked(None, None, found[0]["figures"])
        result = expected.check(found, {figures_2a.OWNER: worked})
        self.assertIsNone(result["difference"])
        self.assertEqual(len(result["compared"]), len(found[0]["figures"]))

    def test_a_changed_group_is_a_difference_that_names_the_figure(self):
        found = expected.read(EXPECTED, "supplied", AS_OF, [figures_2a.OWNER])
        found[0]["figures"] = decision_order(found[0]["figures"])
        found[0]["figures"]["decision-order.shipping-rule.group"] = "later"
        difference = expected.check(found, {figures_2a.OWNER: figures_2a.worked(None, None, found[0]["figures"])})["difference"]
        self.assertEqual(difference["figure"], "step-2a-engine/decision-order.shipping-rule.group")
        self.assertEqual((difference["expected"], difference["worked"]), ("later", "this-week"))

    def test_a_changed_place_is_a_difference_that_names_the_figure(self):
        found = expected.read(EXPECTED, "supplied", AS_OF, [figures_2a.OWNER])
        found[0]["figures"] = decision_order(found[0]["figures"])
        found[0]["figures"]["decision-order.2"] = "shipping-rule"
        difference = expected.check(found, {figures_2a.OWNER: figures_2a.worked(None, None, found[0]["figures"])})["difference"]
        self.assertEqual(difference["figure"], "step-2a-engine/decision-order.2")

    def test_a_name_the_engine_does_not_know_is_not_worked(self):
        self.assertEqual(figures_2a.worked(None, None, {"decision-order.as-of": AS_OF, "x": 1}), {"decision-order.as-of": AS_OF})
        self.assertEqual(figures_2a.worked(None, None, {"x": 1}), {})
        partial = {"decision-order.as-of": AS_OF, "decision-order.a.deadline": "2026-12-12"}
        self.assertNotIn("decision-order.a.deadline", figures_2a.worked(None, None, partial))

    def test_the_owner_and_the_step_are_the_ones_the_install_compares(self):
        self.assertEqual((figures_2a.OWNER, figures_2a.STEP), (expected.engine_owner("2a"), "2a"))


if __name__ == "__main__":
    unittest.main()
