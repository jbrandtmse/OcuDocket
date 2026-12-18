"""Tier 1: an empty lot, a lot of quantity 0, is never the answer, whatever its expiry, and is listed as skipped with the reason
empty. These tests add empty lots of their own to a copy of the supplied tables, one that would be the earliest shippable lot and
one that is the part's only lot, so the rule is pinned where the data alone would not show it. No expected figure is copied
here: the found part and its lot are read from expected/ through the helpers of test_next_expiring_answer."""
import unittest
from copy import deepcopy
from datetime import date, timedelta

from ocudocket.engine import stock
from tests import test_next_expiring_answer as base

ADDED = "qa-empty-lot"


def found_figures():
    return base.figures_of(base.DATES[0])


def copy_of_tables():
    copy = dict(base.dataset())
    copy[stock.INVENTORY] = [dict(row) for row in base.dataset()[stock.INVENTORY]]
    return copy


def with_empty_lot(part, quantity, expiry):
    """The tables with one more lot of the part, of this quantity and expiry, built from one of the part's own rows."""
    copy = copy_of_tables()
    model = deepcopy([row for row in copy[stock.INVENTORY] if row["ProductId"] == part][0])
    model.update({"id": ADDED, "Quantity": quantity, "ExpirationDate": expiry})
    copy[stock.INVENTORY].append(model)
    return copy


class EmptyLots(unittest.TestCase):
    PART = None
    FOUND = None

    @classmethod
    def setUpClass(cls):
        figures = found_figures()
        cls.PART = figures["next-expiring.found.part"]
        cls.FOUND = base.expected_data(figures, "found")

    def earliest_shippable_day(self):
        """A day after the cutoff and before the found lot's expiry: an empty lot there would win if it were not skipped."""
        cutoff, expiry = self.FOUND["cutoff"], self.FOUND["lot"]["expiry"]
        text = (date.fromisoformat(cutoff) + timedelta(days=1)).isoformat()
        self.assertLess(text, expiry, "the data leaves room before the found lot's expiry")
        return text

    def test_an_empty_lot_that_would_expire_first_is_skipped_and_never_returned(self):
        for quantity in ("0", "0.0", "0.00"):
            with self.subTest(quantity=quantity):
                tables = with_empty_lot(self.PART, quantity, self.earliest_shippable_day())
                data = base.run(self.PART, tables_of=tables)["data"]
                self.assertEqual(data["lot"], self.FOUND["lot"], "the answer is the lot of quantity above 0")
                self.assertEqual(data["skipped"]["empty"], self.FOUND["skipped"]["empty"] + 1)
                added = [lot for lot in data["skippedLots"] if lot["uid"] == ADDED]
                self.assertEqual(added, [{"uid": ADDED, "units": 0, "expiry": self.earliest_shippable_day(), "reason": "empty"}])
                self.assertIs(type(added[0]["units"]), int)
                self.assertEqual(base.validation_of(data), [])

    def test_an_empty_lot_is_empty_whether_it_is_expired_or_not(self):
        for expiry in ("1999-01-01", self.FOUND["asOf"], self.FOUND["cutoff"], "2099-01-01"):
            with self.subTest(expiry=expiry):
                data = base.run(self.PART, tables_of=with_empty_lot(self.PART, "0", expiry))["data"]
                added = [lot for lot in data["skippedLots"] if lot["uid"] == ADDED]
                self.assertEqual([lot["reason"] for lot in added], ["empty"])
                self.assertEqual(data["skipped"]["expired"], self.FOUND["skipped"]["expired"])
                self.assertEqual(data["skipped"]["tooSoon"], self.FOUND["skipped"]["tooSoon"])

    def test_a_part_whose_only_lots_are_empty_answers_no_lot(self):
        tables = copy_of_tables()
        tables[stock.INVENTORY] = [dict(row, Quantity="0") for row in tables[stock.INVENTORY] if row["ProductId"] == self.PART]
        self.assertTrue(tables[stock.INVENTORY])
        data = base.run(self.PART, tables_of=tables)["data"]
        self.assertIsNone(data["lot"])
        self.assertEqual(data["skipped"], {"expired": 0, "tooSoon": 0, "empty": len(tables[stock.INVENTORY])})
        self.assertEqual({lot["reason"] for lot in data["skippedLots"]}, {"empty"})
        self.assertEqual(base.validation_of(data), [])


if __name__ == "__main__":
    unittest.main()
