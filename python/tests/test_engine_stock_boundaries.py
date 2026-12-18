"""Tier 1 (QA, Story 2.1): the boundary rows of the engine, on synthetic lots and on the supplied dataset's own rows. No test here
states a reference figure: counts are worked again from the rows by a plain loop, and the file's cases come from expected/."""
import os
import re
import unittest
from datetime import date, timedelta
from decimal import Decimal

from ocudocket.engine import figures, stock
from ocudocket_io import csv_files, expected
from tests import dataset_cache
from tests.test_engine_stock import DAY, PRICES, lot, table_rows

EXPECTED = os.path.join(dataset_cache.ROOT, "expected")
DATES = ("2026-12-11", "2026-12-14")


def plus(day, days):
    return (date.fromisoformat(day) + timedelta(days=days)).isoformat()


def dataset_lots():
    return stock.inventory_lots(csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder()))


class SyntheticBoundaryTest(unittest.TestCase):
    def test_a_zero_lot_that_is_expired_or_too_soon_is_counted_as_empty_and_nothing_else(self):
        lots = [
            lot("zero-old", "PART-A", "0.0", "2026-01-01"),
            lot("zero-today", "PART-A", "0.00", DAY),
            lot("zero-soon", "PART-A", 0, plus(DAY, 3)),
            lot("good", "PART-A", 2, plus(DAY, 40)),
        ]
        found = stock.next_expiring_lot(lots, "PART-A", DAY)
        self.assertEqual(found["skipped"], {"expired": 0, "tooSoon": 0, "empty": 3})
        self.assertEqual(found["lot"]["uid"], "good")
        only_zero = stock.next_expiring_lot(lots[:3], "PART-A", DAY, 0)
        self.assertIsNone(only_zero["lot"])
        self.assertEqual(only_zero["skipped"], {"expired": 0, "tooSoon": 0, "empty": 3})

    def test_a_zero_quantity_row_written_as_text_is_not_stock(self):
        tables = table_rows([("z1", "PART-A", "0.0", "2027-06-01 00:00:00"), ("z2", "PART-A", "0", "2027-06-01 00:00:00")], [("PART-A", "10", "20")])
        lots = stock.inventory_lots(tables)
        self.assertEqual(stock.stock_on_hand(lots, stock.unit_prices(tables))["lots"], 0)
        self.assertIsNone(stock.next_expiring_lot(lots, "PART-A", DAY)["lot"])

    def test_the_figures_hold_both_sides_of_the_can_ship_boundary_at_0_and_21(self):
        tables = table_rows(
            [
                ("on-day", "PART-A", "1", DAY + " 08:00:00"),
                ("day-plus-1", "PART-A", "2", plus(DAY, 1) + " 08:00:00"),
                ("m21", "PART-A", "4", plus(DAY, 21) + " 08:00:00"),
                ("m22", "PART-A", "8", plus(DAY, 22) + " 08:00:00"),
            ],
            [("PART-A", "10", "20")],
        )
        worked = figures.figures(tables, {"asOf": DAY})
        self.assertEqual((worked["stock.shippable.0.lots"], worked["stock.shippable.0.units"]), (3, 14))
        self.assertEqual((worked["stock.shippable.21.lots"], worked["stock.shippable.21.units"]), (1, 8))
        self.assertEqual((worked["stock.expired.lots"], worked["stock.expiring.21.lots"]), (0, 3))

    def test_money_rounds_half_up_to_two_places(self):
        tables = table_rows([("a", "PART-A", "1", "2027-06-01 00:00:00")], [("PART-A", "8", "1")])
        self.assertEqual(figures.figures(tables, {"asOf": DAY})["stock.on-hand.value"], "0.13")
        tables = table_rows([("a", "PART-A", "3", "2027-06-01 00:00:00")], [("PART-A", "8", "1")])
        self.assertEqual(figures.figures(tables, {"asOf": DAY})["stock.on-hand.value"], "0.38")

    def test_every_zero_day_shippable_lot_is_one_that_cannot_be_expired_or_empty(self):
        lots = [lot("a", "PART-A", 1, DAY), lot("b", "PART-A", 1, plus(DAY, -1)), lot("c", "PART-A", 0, plus(DAY, 9)), lot("d", "PART-A", 5, plus(DAY, 9))]
        shippable = stock.shippable_stock(lots, PRICES, DAY, 0)
        self.assertEqual((shippable["lots"], shippable["units"]), (1, Decimal(5)))


class DatasetBoundaryTest(unittest.TestCase):
    """The supplied dataset's own rows reach each boundary; the counts are worked again by a plain loop, not typed."""

    def test_the_dataset_holds_a_zero_lot_and_it_is_in_no_count(self):
        lots = dataset_lots()
        zero = [item for item in lots if item["units"] == 0]
        self.assertTrue(zero, "the dataset has no lot of quantity 0")
        prices = stock.unit_prices(csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder()))
        self.assertEqual(stock.stock_on_hand(lots, prices)["lots"], len(lots) - len(zero))
        found = stock.next_expiring_lot(lots, zero[0]["part"], "2026-12-11")
        self.assertEqual(found["skipped"]["empty"], len([item for item in zero if item["part"] == zero[0]["part"]]))
        self.assertNotEqual(found["lot"]["uid"], zero[0]["uid"])

    def test_lots_that_expire_on_the_as_of_date_are_not_expired_and_never_ship_at_0_or_21(self):
        lots = dataset_lots()
        prices = stock.unit_prices(csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder()))
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                today = [item for item in lots if item["expiry"] == as_of and item["units"] > 0]
                if as_of == DATES[1]:
                    self.assertTrue(today, "the dataset has no lot expiring on " + as_of)
                before = [item for item in lots if item["expiry"] < as_of and item["units"] > 0]
                self.assertEqual(stock.expired_stock(lots, prices, as_of)["lots"], len(before))
                inside = [item for item in lots if as_of <= item["expiry"] <= as_of and item["units"] > 0]
                self.assertEqual(stock.expiring_within(lots, prices, as_of, 0)["lots"], len(inside))
                for minimum in (0, 21):
                    shipping = [item for item in lots if item["units"] > 0 and item["expiry"] > plus(as_of, minimum)]
                    self.assertEqual(stock.shippable_stock(lots, prices, as_of, minimum)["lots"], len(shipping))
                    self.assertEqual(stock.shippable_stock(today, prices, as_of, minimum)["lots"], 0)
                    for item in today:
                        self.assertFalse(stock.can_ship(item["expiry"], as_of, minimum))

    def test_the_none_case_of_the_file_ends_exactly_on_the_can_ship_boundary(self):
        for as_of in DATES:
            figures_of_file = expected.read(EXPECTED, "supplied", as_of, ["step-1-engine"])[0]["figures"]
            if "next-expiring.none.part" not in figures_of_file:
                continue
            part = figures_of_file["next-expiring.none.part"]
            minimum = figures_of_file["next-expiring.none.minimum-days"]
            lots = dataset_lots()
            self.assertIsNone(stock.next_expiring_lot(lots, part, as_of, minimum)["lot"])
            last = max(item["expiry"] for item in lots if item["part"] == part and item["units"] > 0)
            self.assertEqual(last, plus(as_of, minimum), "the last lot of the part no longer sits on the boundary")
            one_less = stock.next_expiring_lot(lots, part, as_of, minimum - 1)
            self.assertEqual(one_less["lot"]["expiry"], last)
            return
        self.fail("no file holds a next-expiring.none case")

    def test_the_cutoff_cases_of_the_file_are_exactly_the_parts_with_a_stock_lot_on_the_cutoff(self):
        figures_of_file = expected.read(EXPECTED, "supplied", DATES[0], ["step-1-engine"])[0]["figures"]
        lots = dataset_lots()
        names = sorted(name for name in figures_of_file if re.fullmatch(r"next-expiring\.cutoff-\d+\.part", name))
        self.assertTrue(names)
        limit = plus(DATES[0], figures_of_file[names[0].replace(".part", ".minimum-days")])
        self.assertEqual(limit, stock.cutoff(DATES[0], stock.DEFAULT_MINIMUM_DAYS))
        parts = {item["part"] for item in lots if item["units"] > 0 and item["expiry"] == limit}
        self.assertEqual([figures_of_file[name] for name in names], sorted(parts))
        for name in names:
            part = figures_of_file[name]
            with self.subTest(part=part):
                found = stock.next_expiring_lot(lots, part, DATES[0], figures_of_file[name.replace(".part", ".minimum-days")])
                self.assertEqual(found["cutoff"], limit)
                on_cutoff = [item for item in lots if item["part"] == part and item["units"] > 0 and item["expiry"] == limit]
                self.assertTrue(on_cutoff)
                for item in on_cutoff:
                    self.assertIn({"uid": item["uid"], "units": item["units"], "expiry": limit, "reason": "tooSoon"}, found["skippedLots"])
                self.assertIsNotNone(found["lot"])
                self.assertGreater(found["lot"]["expiry"], limit)

    def test_the_share_with_expired_stock_is_the_expired_and_expiring_units_over_the_units_on_hand(self):
        for as_of in DATES:
            figures_of_file = expected.read(EXPECTED, "supplied", as_of, ["step-1-engine"])[0]["figures"]
            share = stock.share(
                figures_of_file["stock.expired.units"] + figures_of_file["stock.expiring.21.units"], figures_of_file["stock.on-hand.units"]
            )
            self.assertEqual(figures_of_file["stock.expiring.21.share-with-expired"], format(share, "f"), as_of)


if __name__ == "__main__":
    unittest.main()
