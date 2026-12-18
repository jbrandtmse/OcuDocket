"""Tier 1 (QA, Story 21.3): the two calendar ends the README part docs/details/52-lots.md names for the next-expiring call's asOf
(DW-137, DW-138) are the ends the adapter enforces. The part says an asOf takes a real date from the adapter's first day on, an
earlier date gets invalid-date, and a date so late that the minimum days run past the last date (9999-12-31) gets
invalid-minimum-days; the error bullet says the same bound again. The test reads the lower bound from the adapter
(next_expiring.FIRST_DAY) and asks the adapter about both ends, so a change to either side without the other is red. It reads no
dataset: the adapter is asked with an empty inventory."""
import os
import unittest
from datetime import date, timedelta

from ocudocket.engine import stock
from ocudocket_io import next_expiring
from tests import dataset_cache

PART_FILE = os.path.join(dataset_cache.ROOT, "docs", "details", "52-lots.md")
PART = "p-1"


def readme():
    with open(PART_FILE, encoding="utf-8") as handle:
        return handle.read()


def ask(as_of, minimum_days=""):
    return next_expiring.answer({stock.INVENTORY: []}, PART, as_of, minimum_days, {"asOf": "2026-12-11", "settings": {}})


class CalendarEnds(unittest.TestCase):
    def bullet(self):
        """The one bullet of the part that tells what an asOf takes."""
        found = [line for line in readme().splitlines() if line.startswith("- With no `asOf`")]
        self.assertEqual(len(found), 1, "the part has one bullet about asOf")
        return found[0]

    def test_the_bullet_names_the_lower_end_the_adapter_enforces(self):
        first = next_expiring.FIRST_DAY
        self.assertIn("from %s on" % first, self.bullet())
        before = (date.fromisoformat(first) - timedelta(days=1)).isoformat()
        self.assertEqual(ask(before), {"code": "invalid-date"}, "the day before the named end is refused")
        self.assertNotEqual(ask(first), {"code": "invalid-date"}, "the named end itself is taken")

    def test_the_bullet_names_the_upper_end_the_adapter_enforces(self):
        last = "9999-12-31"
        text = self.bullet()
        self.assertIn("past %s gets `invalid-minimum-days`" % last, text)
        self.assertEqual(ask(last), {"code": "invalid-minimum-days"}, "the last date with the default days runs past it")
        self.assertNotEqual(ask(last, "0"), {"code": "invalid-minimum-days"}, "the last date itself is a date the call takes")

    def test_the_bullet_says_an_earlier_date_gets_invalid_date(self):
        self.assertRegex(self.bullet(), r"an earlier date gets `invalid-date`")

    def test_the_error_bullet_names_the_same_lower_end(self):
        found = [line for line in readme().splitlines() if line.startswith("- An unknown part")]
        self.assertEqual(len(found), 1)
        self.assertIn("is before %s" % next_expiring.FIRST_DAY, found[0])


if __name__ == "__main__":
    unittest.main()
