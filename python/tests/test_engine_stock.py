"""Tier 1: step 1's stock functions on synthetic lots only. The reference figures are checked in test_reference_figures."""
import os
import re
import unittest
from decimal import Decimal
from fractions import Fraction

from ocudocket.engine import deliveries, figures, sales, stock
from tests import dataset_cache

DAY = "2026-12-11"


def lot(uid, part, units, expiry, text=None):
    found = {"uid": uid, "part": part, "units": Decimal(units), "expiry": expiry}
    if text is not None:
        found["expiryText"] = text
    return found


PRICES = {"PART-A": Decimal("2"), "PART-B": Decimal("0.5")}


def table_rows(lots, lines):
    inventory = [
        {"id": u, "LocationId": "L", "ProductId": p, "Quantity": q, "UoM": "Each", "ExpirationDate": e}
        for u, p, q, e in lots
    ]
    orders = [
        {"ID": "%s-%d" % (p, i), "OrderId": "o", "lineNumber": str(i), "ProductId": p, "Quantity": q, "Value": v}
        for i, (p, q, v) in enumerate(lines)
    ]
    return {stock.INVENTORY: inventory, stock.ORDER_LINES: orders, deliveries.SHIPMENTS: [], deliveries.LINES: [], deliveries.SUPPLIERS: [], sales.ORDERS: [], sales.LINES: [], sales.SHIPPED: []}


def plain(test, value, where="result"):
    """Fails unless value is made only of numbers, dates and ids as text, None, and dicts and lists of them."""
    if isinstance(value, dict):
        for key, item in value.items():
            test.assertIsInstance(key, str, where)
            plain(test, item, where + "." + key)
    elif isinstance(value, (list, tuple)):
        for item in value:
            plain(test, item, where)
    else:
        test.assertIsInstance(value, (Decimal, int, str, type(None)), where)
        test.assertNotIsInstance(value, float, where)


class StockTest(unittest.TestCase):
    def test_a_lot_of_quantity_zero_is_in_no_stock_function(self):
        lots = [lot("zero", "PART-A", 0, "2027-06-01"), lot("one", "PART-A", 5, "2027-06-01")]
        for name, total in (
            ("on hand", stock.stock_on_hand(lots, PRICES)),
            ("expiring", stock.expiring_within(lots, PRICES, DAY, 400)),
            ("shippable", stock.shippable_stock(lots, PRICES, DAY)),
        ):
            self.assertEqual(total["lots"], 1, name)
            self.assertEqual(total["units"], 5, name)
        expired = [lot("zero", "PART-A", 0, "2026-01-01")]
        self.assertEqual(stock.expired_stock(expired, PRICES, DAY), {"lots": 0, "units": Decimal(0), "value": Decimal(0)})

    def test_the_zero_lot_is_never_the_next_lot_even_when_it_expires_first(self):
        lots = [lot("zero", "PART-A", 0, "2027-01-01"), lot("later", "PART-A", 4, "2027-03-01")]
        found = stock.next_expiring_lot(lots, "PART-A", DAY)
        self.assertEqual(found["lot"]["uid"], "later")
        self.assertEqual(found["skipped"], {"expired": 0, "tooSoon": 0, "empty": 1})

    def test_a_lot_expiring_on_the_as_of_date_is_not_expired_and_never_ships(self):
        lots = [lot("today", "PART-A", 7, DAY)]
        self.assertEqual(stock.expired_stock(lots, PRICES, DAY)["lots"], 0)
        for days in (0, 1, 7, 30):
            self.assertEqual(stock.expiring_within(lots, PRICES, DAY, days)["lots"], 1, days)
        for minimum in (0, 21):
            self.assertEqual(stock.shippable_stock(lots, PRICES, DAY, minimum)["lots"], 0, minimum)
            found = stock.next_expiring_lot(lots, "PART-A", DAY, minimum)
            self.assertIsNone(found["lot"])
            self.assertEqual(found["skipped"], {"expired": 0, "tooSoon": 1, "empty": 0})

    def test_a_lot_expiring_the_day_before_is_expired(self):
        lots = [lot("old", "PART-A", 3, "2026-12-10")]
        self.assertEqual(stock.expired_stock(lots, PRICES, DAY)["lots"], 1)
        self.assertEqual(stock.expiring_within(lots, PRICES, DAY, 30)["lots"], 0)
        self.assertEqual(stock.next_expiring_lot(lots, "PART-A", DAY)["skipped"]["expired"], 1)

    def test_can_ship_on_both_sides_of_the_boundary_at_0_and_21(self):
        for minimum, last_no, first_yes in ((0, "2026-12-11", "2026-12-12"), (21, "2027-01-01", "2027-01-02")):
            self.assertFalse(stock.can_ship(last_no, DAY, minimum), minimum)
            self.assertTrue(stock.can_ship(first_yes, DAY, minimum), minimum)
            lots = [lot("a", "PART-A", 1, last_no), lot("b", "PART-A", 2, first_yes)]
            self.assertEqual(stock.shippable_stock(lots, PRICES, DAY, minimum)["units"], 2)
            self.assertEqual(stock.next_expiring_lot(lots, "PART-A", DAY, minimum)["lot"]["uid"], "b")

    def test_the_default_minimum_days_is_21_and_is_reported(self):
        lots = [lot("a", "PART-A", 1, "2027-01-01"), lot("b", "PART-A", 2, "2027-01-02")]
        self.assertEqual(stock.shippable_stock(lots, PRICES, DAY)["lots"], 1)
        found = stock.next_expiring_lot(lots, "PART-A", DAY)
        self.assertEqual((found["minimumDays"], found["asOf"], found["lot"]["uid"]), (stock.DEFAULT_MINIMUM_DAYS, DAY, "b"))
        self.assertEqual(stock.next_expiring_lot(lots, "PART-A", DAY, 0)["lot"]["uid"], "a")

    def test_the_default_equals_the_setting_declarations_default(self):
        path = os.path.join(dataset_cache.ROOT, "src", "OcuDocket", "Ops", "MinimumDaysSetting.cls")
        with open(path, encoding="utf-8") as handle:
            declared = re.search(r"^Parameter Default = (\d+);", handle.read(), re.M)
        self.assertIsNotNone(declared)
        self.assertEqual(stock.DEFAULT_MINIMUM_DAYS, int(declared.group(1)))

    def test_skipped_counts_cover_expired_too_soon_and_empty_of_that_part_only(self):
        lots = [
            lot("e1", "PART-A", 1, "2026-01-01"),
            lot("e2", "PART-A", 1, "2026-12-10"),
            lot("s1", "PART-A", 1, "2026-12-11"),
            lot("s2", "PART-A", 1, "2027-01-01"),
            lot("z1", "PART-A", 0, "2027-06-01"),
            lot("ok", "PART-A", 3, "2027-02-01"),
            lot("other", "PART-B", 9, "2026-12-20"),
        ]
        found = stock.next_expiring_lot(lots, "PART-A", DAY)
        self.assertEqual(found["lot"], {"uid": "ok", "part": "PART-A", "units": Decimal(3), "expiry": "2027-02-01"})
        self.assertEqual(found["skipped"], {"expired": 2, "tooSoon": 2, "empty": 1})
        self.assertIsNone(stock.next_expiring_lot(lots, "PART-C", DAY)["lot"])

    def test_the_earliest_lot_wins_and_ties_go_by_the_whole_expiry_text_then_uid(self):
        lots = [
            lot("c", "PART-A", 1, "2027-03-01", "2027-03-01 08:00:00"),
            lot("b", "PART-A", 1, "2027-03-01", "2027-03-01 08:00:00"),
            lot("a", "PART-A", 1, "2027-03-01", "2027-03-01 09:00:00"),
            lot("late", "PART-A", 1, "2027-04-01", "2027-04-01 00:00:00"),
        ]
        self.assertEqual(stock.next_expiring_lot(lots, "PART-A", DAY)["lot"]["uid"], "b")
        self.assertEqual(stock.next_expiring_lot(list(reversed(lots)), "PART-A", DAY)["lot"]["uid"], "b")

    def test_the_cutoff_is_the_day_plus_the_minimum_days_and_a_lot_on_it_is_too_soon(self):
        for minimum, last_no, first_yes in ((0, "2026-12-11", "2026-12-12"), (21, "2027-01-01", "2027-01-02")):
            self.assertEqual(stock.cutoff(DAY, minimum), last_no)
            lots = [lot("on", "PART-A", 1, last_no), lot("next", "PART-A", 2, first_yes)]
            found = stock.next_expiring_lot(lots, "PART-A", DAY, minimum)
            self.assertEqual(found["cutoff"], last_no, minimum)
            self.assertEqual(found["lot"]["uid"], "next", minimum)
            self.assertEqual(found["skippedLots"], [{"uid": "on", "units": Decimal(1), "expiry": last_no, "reason": "tooSoon"}], minimum)
            self.assertEqual(found["skipped"], {"expired": 0, "tooSoon": 1, "empty": 0})

    def test_the_cutoff_is_returned_when_no_lot_qualifies_and_with_the_default_minimum_days(self):
        lots = [lot("a", "PART-A", 1, "2027-01-01")]
        found = stock.next_expiring_lot(lots, "PART-A", DAY)
        self.assertIsNone(found["lot"])
        self.assertEqual(found["cutoff"], stock.cutoff(DAY, stock.DEFAULT_MINIMUM_DAYS))
        self.assertEqual([item["uid"] for item in found["skippedLots"]], ["a"])
        absent = stock.next_expiring_lot(lots, "PART-C", DAY, 5)
        self.assertEqual((absent["cutoff"], absent["skippedLots"]), (stock.cutoff(DAY, 5), []))

    def test_can_ship_is_an_expiry_later_than_the_cutoff_on_both_sides(self):
        for minimum in (0, 1, 21, 400):
            limit = stock.cutoff(DAY, minimum)
            for expiry in (stock.cutoff("2026-12-10", minimum), limit, stock.cutoff(limit, 1), stock.cutoff(limit, 30)):
                self.assertEqual(stock.can_ship(expiry, DAY, minimum), expiry > limit, (minimum, expiry))
        for bad in (-1, 1.5, "21", True):
            with self.assertRaises(ValueError, msg=repr(bad)):
                stock.cutoff(DAY, bad)
        for day, minimum in (("9999-12-31", 1), (DAY, 10**9)):
            with self.assertRaises(ValueError, msg=(day, minimum)):
                stock.cutoff(day, minimum)
        with self.assertRaises(ValueError):
            stock.next_expiring_lot([], "PART-A", DAY, 10**9)

    def test_the_skipped_lots_are_the_parts_own_in_expiry_order_whatever_the_input_order(self):
        lots = [
            lot("z1", "PART-A", 0, "2026-01-01"),
            lot("e1", "PART-A", 4, "2026-12-10"),
            lot("s2", "PART-A", 2, "2027-01-01", "2027-01-01 08:00:00"),
            lot("s1", "PART-A", 3, "2027-01-01", "2027-01-01 09:00:00"),
            lot("s0", "PART-A", 5, "2026-12-11"),
            lot("z2", "PART-A", 0, "2027-06-01"),
            lot("ok", "PART-A", 6, "2027-02-01"),
            lot("later", "PART-A", 7, "2027-03-01"),
            lot("other", "PART-B", 9, "2026-12-20"),
        ]
        first = stock.next_expiring_lot(lots, "PART-A", DAY)
        again = stock.next_expiring_lot(list(reversed(lots)), "PART-A", DAY)
        self.assertEqual(first, again)
        listed = first["skippedLots"]
        self.assertEqual([item["uid"] for item in listed], ["z1", "e1", "s0", "s2", "s1", "z2"])
        self.assertEqual([item["reason"] for item in listed], ["empty", "expired", "tooSoon", "tooSoon", "tooSoon", "empty"])
        self.assertEqual(first["lot"]["uid"], "ok")
        self.assertNotIn("later", [item["uid"] for item in listed])
        self.assertNotIn("other", [item["uid"] for item in listed])
        self.assertEqual(listed[0], {"uid": "z1", "units": Decimal(0), "expiry": "2026-01-01", "reason": "empty"})
        for reason, count in first["skipped"].items():
            self.assertEqual(len([item for item in listed if item["reason"] == reason]), count, reason)

    def test_skipped_lots_of_one_expiry_and_text_are_ordered_by_uid_whatever_the_input_order(self):
        lots = [lot("t2", "PART-A", 2, "2027-01-01"), lot("t1", "PART-A", 3, "2027-01-01"), lot("ok", "PART-A", 6, "2027-02-01")]
        for given in (lots, list(reversed(lots))):
            listed = stock.next_expiring_lot(given, "PART-A", DAY)["skippedLots"]
            self.assertEqual([item["uid"] for item in listed], ["t1", "t2"])

    def test_the_answer_with_its_cutoff_and_skipped_lots_is_plain_data(self):
        lots = [lot("a", "PART-A", 1, "2026-12-01"), lot("b", "PART-A", 0, "2027-01-01"), lot("c", "PART-A", 3, "2027-06-01")]
        plain(self, stock.next_expiring_lot(lots, "PART-A", DAY))
        self.assertEqual(
            set(stock.next_expiring_lot(lots, "PART-A", DAY)), {"lot", "asOf", "minimumDays", "cutoff", "skipped", "skippedLots"}
        )
        self.assertEqual({reason for reason, _ in figures.REASON_NAMES}, set(stock.next_expiring_lot(lots, "PART-A", DAY)["skipped"]))

    def test_a_minimum_days_that_is_not_a_whole_number_of_0_or_more_is_refused(self):
        lots = [lot("a", "PART-A", 1, "2027-03-01")]
        for bad in (-1, 1.5, "21", True, 21.0):
            with self.assertRaises(ValueError, msg=repr(bad)):
                stock.next_expiring_lot(lots, "PART-A", DAY, bad)
            with self.assertRaises(ValueError, msg=repr(bad)):
                stock.shippable_stock(lots, PRICES, DAY, bad)
            with self.assertRaises(ValueError, msg=repr(bad)):
                stock.can_ship("2027-03-01", DAY, bad)

    def test_units_and_values_are_decimals_and_never_floats(self):
        lots = [lot("a", "PART-A", "3.5", "2027-03-01"), lot("b", "PART-B", 3, "2027-03-02")]
        total = stock.stock_on_hand(lots, PRICES)
        self.assertEqual((total["units"], total["value"]), (Decimal("6.5"), Decimal("8.5")))
        self.assertIsInstance(total["units"], Decimal)
        self.assertIsInstance(total["value"], Decimal)
        found = stock.next_expiring_lot(lots, "PART-A", DAY)
        self.assertIsInstance(found["lot"]["units"], Decimal)
        for result in (
            total,
            stock.expired_stock(lots, PRICES, DAY),
            stock.expiring_within(lots, PRICES, DAY, 90),
            stock.shippable_stock(lots, PRICES, DAY, 0),
            found,
            stock.next_expiring_lot(lots, "PART-C", DAY),
        ):
            plain(self, result)

    def test_a_share_is_one_place_half_up_and_none_for_a_whole_of_zero(self):
        self.assertEqual(stock.share(1, 16), Decimal("6.3"))
        self.assertEqual(stock.share(Decimal(1), Decimal(8)), Decimal("12.5"))
        self.assertEqual(stock.share(1, 3), Decimal("33.3"))
        self.assertEqual(stock.share(0, 5), Decimal("0.0"))
        self.assertIsNone(stock.share(0, 0))

    def test_inventory_lots_reads_the_date_part_and_keeps_the_whole_text(self):
        tables = table_rows([("u1", "PART-A", "100.0", "2027-03-01 14:42:00")], [])
        self.assertEqual(
            stock.inventory_lots(tables),
            [{"uid": "u1", "part": "PART-A", "units": Decimal("100.0"), "expiry": "2027-03-01", "expiryText": "2027-03-01 14:42:00"}],
        )
        for bad in ("", "not a date", "2027-13-45 00:00:00"):
            with self.assertRaises(ValueError, msg=bad):
                stock.inventory_lots(table_rows([("u2", "PART-A", "1", bad)], []))
        with self.assertRaises(ValueError):
            stock.inventory_lots(table_rows([("u3", "PART-A", "many", "2027-03-01 00:00:00")], []))
        with self.assertRaises(ValueError) as caught:
            stock.inventory_lots(table_rows([("u4", "PART-A", None, "2027-03-01 00:00:00")], []))
        self.assertIn("u4", str(caught.exception))

    def test_unit_prices_are_value_over_quantity_and_a_second_price_or_a_missing_one_names_the_part(self):
        tables = table_rows(
            [("u1", "PART-A", "5", "2027-03-01 00:00:00"), ("u0", "PART-B", "0", "2027-03-01 00:00:00")],
            [("PART-A", "10", "20"), ("PART-A", "4", "8"), ("PART-B", "0", "9")],
        )
        self.assertEqual(stock.unit_prices(tables), {"PART-A": Decimal(2)})
        two = table_rows([("u1", "PART-A", "5", "2027-03-01 00:00:00")], [("PART-A", "10", "20"), ("PART-A", "10", "30")])
        with self.assertRaises(ValueError) as caught:
            stock.unit_prices(two)
        self.assertIn("PART-A", str(caught.exception))
        none = table_rows([("u1", "PART-Z", "5", "2027-03-01 00:00:00")], [("PART-A", "10", "20")])
        with self.assertRaises(ValueError) as caught:
            stock.unit_prices(none)
        self.assertIn("PART-Z", str(caught.exception))
        with self.assertRaises(ValueError) as caught:
            stock.stock_on_hand([lot("x", "PART-Z", 1, "2027-03-01")], PRICES)
        self.assertIn("PART-Z", str(caught.exception))

    def test_two_lines_of_one_part_must_have_the_same_exact_price(self):
        lot_rows = [("u1", "PART-A", "5", "2027-03-01 00:00:00")]
        same = table_rows(lot_rows, [("PART-A", "6", "0.11"), ("PART-A", "12", "0.22")])
        self.assertEqual(stock.unit_prices(same), {"PART-A": Fraction(11, 600)})
        near = table_rows(lot_rows, [("PART-A", "3", "1"), ("PART-A", "1", "0.3333333333333333333333333333")])
        with self.assertRaises(ValueError) as caught:
            stock.unit_prices(near)
        self.assertIn("PART-A", str(caught.exception))
        self.assertIn("two prices", str(caught.exception))

    HALF_CENT = [("PART-A", "6", "0.11")]

    def stock_value(self, lots):
        tables = table_rows(lots, self.HALF_CENT)
        return figures.figures(tables, {"asOf": DAY})["stock.on-hand.value"]

    def test_a_value_that_does_not_divide_evenly_rounds_once_at_the_end_so_a_half_cent_rounds_up(self):
        self.assertEqual(self.stock_value([("u1", "PART-A", "3", "2027-03-01 00:00:00")]), "0.06")
        two = [("u1", "PART-A", "1", "2027-03-01 00:00:00"), ("u2", "PART-A", "2", "2027-03-01 00:00:00")]
        self.assertEqual(self.stock_value(two), "0.06")

    def test_a_price_is_kept_exact_and_a_clean_price_is_unchanged(self):
        clean = table_rows([("u1", "PART-A", "5", "2027-03-01 00:00:00")], [("PART-A", "10", "20")])
        self.assertEqual(stock.unit_prices(clean), {"PART-A": Decimal(2)})
        lots = stock.inventory_lots(clean)
        total = stock.stock_on_hand(lots, stock.unit_prices(clean))
        self.assertEqual(total["value"], Decimal(10))
        self.assertIsInstance(total["value"], Decimal)
        plain(self, total)

    def test_an_order_line_with_no_quantity_or_value_raises_naming_its_id(self):
        for quantity, value in (("", "9"), (None, "9"), ("many", "9"), ("4", ""), ("4", None), ("4", "lots"), ("NaN", "9"), ("4", "Infinity")):
            with self.subTest(quantity=quantity, value=value):
                tables = table_rows([("u1", "PART-A", "5", "2027-03-01 00:00:00")], [("PART-A", quantity, value)])
                with self.assertRaises(ValueError) as caught:
                    stock.unit_prices(tables)
                self.assertIn("PART-A-0", str(caught.exception))

    def test_an_order_line_with_no_value_column_raises_naming_its_id(self):
        tables = table_rows([("u1", "PART-A", "5", "2027-03-01 00:00:00")], [("PART-A", "4", "9")])
        del tables[stock.ORDER_LINES][0]["Value"]
        with self.assertRaises(ValueError) as caught:
            stock.unit_prices(tables)
        self.assertIn("PART-A-0", str(caught.exception))

    def test_an_order_line_of_quantity_zero_is_skipped_whatever_its_value(self):
        tables = table_rows([("u1", "PART-A", "5", "2027-03-01 00:00:00")], [("PART-A", "10", "20"), ("PART-A", "0", ""), ("PART-A", "-1", "x")])
        self.assertEqual(stock.unit_prices(tables), {"PART-A": Decimal(2)})

    def test_one_function_for_the_next_lot_and_one_for_the_can_ship_rule(self):
        root = os.path.join(dataset_cache.ROOT, "python", "ocudocket")
        found = {"def next_expiring_lot": [], "def can_ship": []}
        for folder, _, names in os.walk(root):
            for name in names:
                if name.endswith(".py"):
                    path = os.path.join(folder, name)
                    with open(path, encoding="utf-8") as handle:
                        source = handle.read()
                    for key in found:
                        found[key] += [path] * len(re.findall(r"^\s*" + re.escape(key) + r"\(", source, re.M))
        self.assertEqual({key: len(paths) for key, paths in found.items()}, {"def next_expiring_lot": 1, "def can_ship": 1})


class FiguresTest(unittest.TestCase):
    TABLES = table_rows(
        [
            ("a", "PART-A", "10", "2026-12-10 08:00:00"),
            ("b", "PART-A", "20", "2026-12-11 08:00:00"),
            ("c", "PART-B", "40", "2026-12-25 08:00:00"),
            ("d", "PART-B", "80", "2027-05-01 08:00:00"),
            ("e", "PART-B", "0", "2027-05-01 08:00:00"),
        ],
        [("PART-A", "10", "20"), ("PART-B", "10", "5")],
    )

    def test_every_name_holds_an_integer_or_a_string_and_matches_the_figure_grammar(self):
        worked = figures.figures(self.TABLES, {"asOf": DAY})
        grammar = re.compile(r"[a-z0-9]+([.-][a-z0-9]+)*")
        for name, value in worked.items():
            self.assertIsNotNone(re.fullmatch(grammar, name), name)
            self.assertIsInstance(value, (int, str), name)
            self.assertNotIsInstance(value, bool, name)
        self.assertEqual(figures.OWNER, "step-1-engine")

    def test_the_figures_of_a_small_stock(self):
        worked = figures.figures(self.TABLES, {"asOf": DAY})
        self.assertEqual(
            (worked["stock.on-hand.lots"], worked["stock.on-hand.units"], worked["stock.on-hand.value"]), (4, 150, "120.00")
        )
        self.assertEqual((worked["stock.expired.lots"], worked["stock.expired.units"], worked["stock.expired.value"]), (1, 10, "20.00"))
        self.assertEqual((worked["stock.expiring.7.lots"], worked["stock.expiring.7.units"]), (1, 20))
        self.assertEqual((worked["stock.expiring.14.lots"], worked["stock.expiring.14.share"]), (2, "40.0"))
        self.assertEqual(worked["stock.expiring.14.value"], "60.00")
        self.assertEqual((worked["stock.shippable.0.lots"], worked["stock.shippable.0.units"]), (2, 120))
        self.assertEqual((worked["stock.shippable.21.lots"], worked["stock.shippable.21.value"]), (1, "40.00"))
        self.assertEqual((worked["stock.expiring.14.share-with-expired"], worked["stock.expiring.7.share-with-expired"]), ("46.7", "20.0"))
        self.assertEqual({int(name.split(".")[2]) for name in worked if name.startswith("stock.expiring.")}, set(figures.EXPIRING_DAYS))
        self.assertEqual({int(name.split(".")[2]) for name in worked if name.startswith("stock.shippable.")}, set(figures.SHIPPABLE_MINIMUM_DAYS))

    def test_no_stock_leaves_the_shares_out_and_a_fraction_of_a_unit_is_refused(self):
        empty = table_rows([("z", "PART-A", "0", "2027-01-01 00:00:00")], [("PART-A", "10", "20")])
        worked = figures.figures(empty, {"asOf": DAY})
        self.assertEqual(worked["stock.on-hand.lots"], 0)
        self.assertFalse([name for name in worked if name.endswith(".share") or name.endswith(".share-with-expired")])
        half = table_rows([("h", "PART-A", "2.5", "2027-01-01 00:00:00")], [("PART-A", "10", "20")])
        with self.assertRaises(ValueError):
            figures.figures(half, {"asOf": DAY})


if __name__ == "__main__":
    unittest.main()
