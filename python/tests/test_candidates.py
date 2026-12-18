"""Tier 1: the uid rule and the candidate match table (AD-27), on plain data."""
import unittest

from ocudocket import candidates

ATTRIBUTES = ["kind", "subject", "state", "issueUid", "listedAt", "cause", "source", "hours", "highest"]


def candidate(subject="s1", kind="zz-test", **fields):
    return {"uid": "%s__%s" % (kind, subject), "kind": kind, "subject": subject, "fields": fields}


def row(state, subject="s1", kind="zz-test", **values):
    held = {"uid": "%s__%s" % (kind, subject), "kind": kind, "subject": subject, "state": state}
    held.update(values)
    return held


def plan(returned, held, numbers=None):
    return candidates.match(returned, held, ATTRIBUTES, numbers)["plan"]


NUMBERS = {"highest": 2, "hours": 0}


class UidTest(unittest.TestCase):
    def test_the_uid_is_the_kind_two_underscores_and_the_subject(self):
        self.assertEqual(candidates.uid("storm-warning", "weather-source_20261211T0900Z"), "storm-warning__weather-source_20261211T0900Z")

    def test_fifty_characters_pass_and_fifty_one_fail(self):
        kind = "k" * 10
        self.assertEqual(len(candidates.uid(kind, "s" * 38)), 50)
        with self.assertRaises(ValueError):
            candidates.uid(kind, "s" * 39)

    def test_an_empty_or_non_string_subject_fails(self):
        for subject in ("", None, 5, ["a"]):
            with self.subTest(subject=subject), self.assertRaises(ValueError):
                candidates.uid("zz-test", subject)


class MatchTest(unittest.TestCase):
    def test_a_returned_candidate_with_no_row_is_created_open_with_its_declared_attributes(self):
        self.assertEqual(
            plan([candidate(source="zz-test", hours=12, highest="93.00", extra="dropped")], []),
            [{"op": "create", "uid": "zz-test__s1", "values": {"uid": "zz-test__s1", "kind": "zz-test", "subject": "s1", "state": "open", "source": "zz-test", "hours": 12, "highest": "93.00"}}],
        )

    def test_head_names_in_the_fields_are_not_copied(self):
        steps = plan([candidate(state="settled", issueUid="x", highest="1")], [])
        self.assertEqual(steps[0]["values"]["state"], "open")
        self.assertNotIn("issueUid", steps[0]["values"])

    def test_a_live_row_with_equal_values_writes_nothing(self):
        for state in ("open", "confirmed"):
            with self.subTest(state=state):
                self.assertEqual(plan([candidate(highest="93", hours=12)], [row(state, highest="93.00", hours="12")]), [])

    def test_a_decimal_without_its_leading_zero_equals_the_same_decimal_with_it(self):
        for held, given in ((".5", "0.5"), ("-.5", "-0.50"), ("93.", "93"), ("+5", "5")):
            with self.subTest(held=held, given=given):
                self.assertEqual(plan([candidate(highest=given)], [row("open", highest=held)]), [])
        self.assertEqual(len(plan([candidate(highest="0.6")], [row("open", highest=".5")])), 1)

    def test_null_and_empty_text_are_equal(self):
        self.assertEqual(plan([candidate(source=None)], [row("open", source="")]), [])

    def test_a_live_row_updates_only_the_attributes_that_differ_and_keeps_state_and_issue(self):
        for state in ("open", "confirmed"):
            with self.subTest(state=state):
                held = row(state, issueUid="X", source="zz-test", highest="90.00", hours="12")
                self.assertEqual(
                    plan([candidate(source="zz-test", highest="93.50", hours=12)], [held]),
                    [{"op": "update", "uid": "zz-test__s1", "values": {"highest": "93.50"}}],
                )

    def test_text_that_is_not_a_number_compares_exactly(self):
        self.assertEqual(len(plan([candidate(source="abc")], [row("open", source="ABC")])), 1)
        self.assertEqual(plan([candidate(source="abc")], [row("open", source="abc")]), [])

    def test_a_live_row_not_returned_is_withdrawn_and_the_other_fields_are_untouched(self):
        for state in ("open", "confirmed"):
            with self.subTest(state=state):
                self.assertEqual(plan([], [row(state, issueUid="X")]), [{"op": "withdraw", "uid": "zz-test__s1", "values": {"state": "withdrawn"}}])

    def test_a_settled_withdrawn_or_failed_row_gets_nothing_returned_or_not(self):
        for state in ("settled", "withdrawn", "failed"):
            with self.subTest(state=state):
                self.assertEqual(plan([], [row(state)]), [])
                self.assertEqual(plan([candidate(highest="99")], [row(state, highest="1")]), [])

    def test_the_plan_is_sorted_by_uid(self):
        steps = plan([candidate("b"), candidate("a")], [row("open", subject="c")])
        self.assertEqual([(step["op"], step["uid"]) for step in steps], [("create", "zz-test__a"), ("create", "zz-test__b"), ("withdraw", "zz-test__c")])

    def test_a_uid_returned_twice_is_refused(self):
        with self.assertRaises(ValueError):
            plan([candidate(), candidate()], [])

    def test_head_names_among_the_attributes_are_not_compared(self):
        held = [row("open", issueUid="X", listedAt="2026-12-11T09:00:00Z", cause="")]
        self.assertEqual(plan([candidate(subject="s1")], held), [])
        self.assertEqual(plan([candidate(subject="s1", state="failed", issueUid="Y", listedAt="2026", cause="product")], held), [])

    def test_a_number_is_compared_and_written_as_the_product_keeps_it(self):
        self.assertEqual(plan([candidate(highest="93.456", hours="12")], [row("open", highest=93.46, hours=12)], NUMBERS), [])
        self.assertEqual(plan([candidate(highest="93.004")], [row("open", highest=93)], NUMBERS), [])
        created = plan([candidate(highest="93.455", hours=12)], [], NUMBERS)[0]["values"]
        self.assertEqual((created["highest"], created["hours"]), ("93.46", "12"))
        self.assertEqual(plan([candidate(highest="-1.005", hours="12.5")], [], NUMBERS)[0]["values"]["highest"], "-1.01")
        self.assertEqual(plan([candidate(hours="12.5")], [], NUMBERS)[0]["values"]["hours"], "13")
        self.assertEqual(plan([candidate(highest="93.47")], [row("open", highest=93.46)], NUMBERS), [{"op": "update", "uid": "zz-test__s1", "values": {"highest": "93.47"}}])
        self.assertEqual(plan([candidate(highest=None, source="")], [row("open", highest="", source="")], NUMBERS), [])

    def test_a_value_that_is_not_a_number_for_a_number_attribute_is_refused(self):
        for value in ("abc", "93%", "1e2", True, [1]):
            with self.subTest(value=value), self.assertRaises(ValueError) as caught:
                plan([candidate(highest=value)], [], NUMBERS)
            self.assertIn("highest", str(caught.exception))
        self.assertEqual(len(plan([candidate(source="abc")], [], NUMBERS)), 1)

    def test_an_attribute_the_object_does_not_declare_is_not_stored_or_compared(self):
        self.assertEqual(plan([candidate(unknown="1")], [row("open")]), [])
        self.assertNotIn("unknown", plan([candidate(unknown="1")], [])[0]["values"])


if __name__ == "__main__":
    unittest.main()
