"""Tier 1: the marks of a task check's rows."""
import unittest

from ocudocket.marks import mark_rows, same


def row(now, expected):
    return {"now": now, "expected": expected}


class MarkRowsTest(unittest.TestCase):
    def test_a_row_that_equals_the_expected_value_matches(self):
        result = mark_rows([row("54", "54"), row("Late", "Late")], True, False)
        self.assertEqual(result["marks"], ["matches", "matches"])
        self.assertTrue(result["task_matches"])

    def test_a_row_that_differs_after_an_action_is_changed(self):
        result = mark_rows([row("54", "55")], True, True)
        self.assertEqual(result["marks"], ["changed"])
        self.assertTrue(result["task_matches"])

    def test_a_row_that_differs_with_no_action_differs(self):
        result = mark_rows([row("54", "55")], True, False)
        self.assertEqual(result["marks"], ["differs"])
        self.assertFalse(result["task_matches"])

    def test_a_check_on_other_data_marks_nothing(self):
        for applied in (False, True):
            result = mark_rows([row("54", "55"), row("1", None)], False, applied)
            self.assertEqual(result["marks"], [None, None])
            self.assertTrue(result["task_matches"])

    def test_a_missing_expected_value_differs_whatever_the_action(self):
        self.assertEqual(mark_rows([row("54", None)], True, False)["marks"], ["differs"])
        self.assertEqual(mark_rows([row("54", None)], True, True)["marks"], ["changed"])

    def test_a_task_matches_when_no_row_differs(self):
        self.assertTrue(mark_rows([row("1", "1"), row("2", "3")], True, True)["task_matches"])
        self.assertFalse(mark_rows([row("1", "1"), row("2", "3")], True, False)["task_matches"])
        self.assertEqual(mark_rows([], True, False)["marks"], [])

    def test_a_compared_check_with_no_rows_has_no_data(self):
        for applied in (False, True):
            self.assertIsNone(mark_rows([], True, applied)["task_matches"])
        self.assertTrue(mark_rows([], False, False)["task_matches"])

    def test_plain_numbers_are_compared_as_numbers(self):
        self.assertTrue(same("7.5", "7.50"))
        self.assertTrue(same("94", "94.0"))
        self.assertTrue(same("-0.5", "-0.50"))
        self.assertFalse(same("7.5", "7.6"))

    def test_text_is_compared_exactly(self):
        self.assertFalse(same("ABC", "abc"))
        self.assertFalse(same("7.5%", "7.50%"))
        self.assertFalse(same("1e3", "1000"))
        self.assertFalse(same("12", "12 "))

    def test_a_number_never_equals_text(self):
        self.assertFalse(same("94", "ninety-four"))

    def test_an_integer_is_a_number_and_a_boolean_is_not(self):
        self.assertTrue(same(21, "21.0"))
        self.assertFalse(same(True, 1))

    def test_the_install_compares_its_reference_figures_with_this_same(self):
        from unittest import mock

        from ocudocket_io import expected

        self.assertIs(expected._same, same)
        with mock.patch.object(expected, "_same", return_value="delegated") as delegate:
            self.assertEqual(expected.same("1", 1), "delegated")
        delegate.assert_called_once_with("1", 1)

    def test_marks_follow_the_rows_in_order(self):
        rows = [row("1", "1"), row("2", "9"), row("3", "3"), row("4", None)]
        self.assertEqual(mark_rows(rows, True, False)["marks"], ["matches", "differs", "matches", "differs"])


if __name__ == "__main__":
    unittest.main()
