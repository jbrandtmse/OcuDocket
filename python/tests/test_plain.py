"""Tier 1: the boundary conversion."""
import json
import unittest
from decimal import Decimal

from ocudocket.plain import PlainError, to_plain


class ToPlainTest(unittest.TestCase):
    def test_the_boundary_row(self):
        row = {"money": Decimal("12.50"), "n": 3, "key": "common.x.y", "rows": (1, 2)}
        self.assertEqual(json.dumps(to_plain(row, "f")), '{"money": "12.50", "n": 3, "key": "common.x.y", "rows": [1, 2]}')

    def test_a_decimal_becomes_a_decimal_string_without_an_exponent(self):
        self.assertEqual(to_plain(Decimal("1E+3"), "f"), "1000")
        self.assertEqual(to_plain(Decimal("0.10"), "f"), "0.10")
        self.assertEqual(to_plain(Decimal("-7"), "f"), "-7")

    def test_plain_values_pass_unchanged(self):
        for value in (3, True, False, "text", None):
            self.assertIs(to_plain(value, "f"), value)

    def test_lists_tuples_and_dicts_convert_inside(self):
        self.assertEqual(to_plain([(Decimal("1.5"), None), {"a": [Decimal("2")]}], "f"), [["1.5", None], {"a": ["2"]}])

    def test_a_float_is_refused_naming_the_function(self):
        for value in (1.5, [1.5], {"x": 1.5}, float("nan")):
            with self.assertRaises(PlainError) as caught:
                to_plain(value, "ocudocket.engine.zz_probe:bad")
            self.assertIn("ocudocket.engine.zz_probe:bad", str(caught.exception))
            self.assertIn("float", str(caught.exception))

    def test_other_types_are_refused(self):
        for value in (object(), {1, 2}, b"x", {1: "a"}, Decimal("NaN")):
            with self.assertRaises(PlainError):
                to_plain(value, "f")


if __name__ == "__main__":
    unittest.main()
