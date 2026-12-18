"""Tier 1: an order line the engine cannot read (no quantity, no value) and a line at a negative unit price set their part aside for the
plug-ins' detect, candidate and plan, as a part with two prices or none already is (plugins.unpriced, stock.unpriced_parts), while
unit_prices and the step 1 figures still refuse the line naming it (and the remove-expired-stock job's figures a negative one). Run
over the supplied dataset through the CSV reader (the host cache that `python3 -I ci/dataset.py fetch` fills) for both as-of dates,
with steps 0, 1 and 2a. The oracle is detect over the tables with the part's rows taken out (test_unpriced_part.taken_out), whose
helpers are reused, not copied."""
import unittest

from ocudocket import plugins
from ocudocket.engine import figures, stock
from ocudocket.jobs import remove_expired_stock
from tests.test_unpriced_part import (
    BASKET,
    DATES,
    STEPS,
    Base,
    canon,
    context,
    line,
    lot,
    other,
    plus,
    price_of,
    second_price,
    tables,
    taken_out,
    target,
)


def unreadable(named, **cells):
    """One order line of the part with the given cells blanked, e.g. Value="" ."""
    row = line(1, 0, named=named)
    row.update(cells, ID="ocd-extra-unreadable-%s" % "-".join(sorted(cells)))
    return row


def negative(named, value="-5"):
    row = line(1, 0, named=named)
    row.update({"ID": "ocd-extra-negative-line", "Value": value})
    return row


class SetAsideTest(Base):
    def check(self, data, part, reason, ids):
        self.assertEqual(plugins.unpriced(data), [{"part": part, "reason": reason}])
        left = plugins._set_aside(data)
        self.assertLess(len(left[stock.ORDER_LINES]), len(data[stock.ORDER_LINES]))
        self.assertTrue(all(row["ProductId"] != part for row in left[stock.ORDER_LINES] + left[stock.INVENTORY]))
        for as_of in DATES:
            with self.subTest(as_of):
                oracle = self.detect(taken_out(data, part), as_of)
                self.assertTrue(oracle)
                self.assertEqual(canon(self.detect(data, as_of)), canon(oracle))
                result = self.recompute(data, as_of)
                self.assertEqual(result["skipped"], [{"part": part, "reason": reason}])
                self.assertEqual(canon(result["candidates"]), canon(oracle))
        for step_one in (data, plus(stock.INVENTORY, lot(part, 5), data)):
            for row_id in ids:
                with self.assertRaises(ValueError) as raised:
                    stock.unit_prices(step_one)
                self.assertIn(row_id, str(raised.exception))
                with self.assertRaises(ValueError) as raised:
                    figures.worked(step_one, {"asOf": DATES[0]}, {})
                self.assertIn(row_id, str(raised.exception))
        with self.assertRaises(plugins.PluginError) as raised:
            plugins.figures(self.listed(), data, context(DATES[0]))
        self.assertIn(ids[0], str(raised.exception))

    def test_a_line_with_no_value_names_its_part_and_the_plug_ins_run_without_it(self):
        row = unreadable(other(), Value="")
        self.check(plus(stock.ORDER_LINES, row), other(), "unreadable-line", [row["ID"]])

    def test_a_line_with_no_quantity_names_its_part_and_the_plug_ins_run_without_it(self):
        row = unreadable(other(), Quantity="")
        self.check(plus(stock.ORDER_LINES, row), other(), "unreadable-line", [row["ID"]])

    def test_a_line_whose_value_is_not_a_number_is_unreadable(self):
        row = unreadable(other(), Value="plenty")
        self.check(plus(stock.ORDER_LINES, row), other(), "unreadable-line", [row["ID"]])

    def test_a_line_at_a_negative_unit_price_names_its_part_and_the_plug_ins_run_without_it(self):
        row = negative(other())
        self.check(plus(stock.ORDER_LINES, row), other(), "negative-price", [row["ID"]])

    def test_a_line_of_quantity_0_or_less_is_not_a_price_whatever_its_value(self):
        for quantity in ("0", "-3"):
            row = line(quantity, -5, named=other())
            row["Quantity"] = quantity
            data = plus(stock.ORDER_LINES, row)
            self.assertEqual(plugins.unpriced(data), [])
            self.assertIs(plugins._set_aside(data), data)

    def test_a_line_with_no_part_names_no_part_and_is_still_refused_naming_it(self):
        rows = [unreadable(other(), Value=""), negative(other())]
        for row in rows:
            row["ProductId"] = ""
        rows.append({**rows[0], "ID": "ocd-extra-unreadable-none", "ProductId": None})
        for row in rows:
            with self.subTest(row["ID"], part=row["ProductId"]):
                data = plus(stock.ORDER_LINES, row)
                self.assertEqual(plugins.unpriced(data), [])
                self.assertIs(plugins._set_aside(data), data)
                with self.assertRaisesRegex(ValueError, row["ID"]):
                    stock.unit_prices(data)

    def test_a_value_of_0_is_a_price(self):
        data = plus(stock.ORDER_LINES, line(1, 0, named=other()))
        self.assertEqual(plugins.unpriced(data), [{"part": other(), "reason": "two-prices"}])

    def test_a_part_is_named_once_under_the_first_reason_that_holds(self):
        part = target()
        bad = unreadable(part, Value="")
        down = negative(part)
        both = plus(stock.ORDER_LINES, down, plus(stock.ORDER_LINES, bad, second_price()))
        self.assertEqual(plugins.unpriced(both), [{"part": part, "reason": "unreadable-line"}])
        self.assertEqual(plugins.unpriced(plus(stock.ORDER_LINES, down, second_price())), [{"part": part, "reason": "negative-price"}])
        self.assertEqual(plugins.unpriced(plus(stock.INVENTORY, lot(part, 5), plus(stock.ORDER_LINES, bad))), [{"part": part, "reason": "unreadable-line"}])
        alone = plus(stock.ORDER_LINES, negative(BASKET), plus(stock.INVENTORY, lot(BASKET, 5)))
        self.assertEqual(plugins.unpriced(alone), [{"part": BASKET, "reason": "negative-price"}], "a stocked part whose only line is negative")

    def test_two_parts_are_named_sorted_by_part_and_both_are_set_aside(self):
        first, second = sorted((target(), other()))
        data = plus(stock.ORDER_LINES, negative(second), plus(stock.ORDER_LINES, unreadable(first, Value="")))
        self.assertEqual(plugins.unpriced(data), [{"part": first, "reason": "unreadable-line"}, {"part": second, "reason": "negative-price"}])
        for as_of in DATES:
            with self.subTest(as_of):
                self.assertEqual(canon(self.detect(data, as_of)), canon(self.detect(taken_out(taken_out(data, first), second), as_of)))

    def test_an_unreadable_lot_alone_is_still_a_refusal_and_names_no_part(self):
        bad = lot(other(), 5)
        bad.update({"id": "ocd-extra-unreadable-lot", "ExpirationDate": ""})
        data = plus(stock.INVENTORY, bad)
        self.assertEqual(plugins.unpriced(data), [])
        self.assertIs(plugins._set_aside(data), data)

    def test_the_unit_price_of_a_negative_line_is_refused_naming_it_and_a_zero_quantity_line_is_not(self):
        row = negative(other())
        with self.assertRaisesRegex(ValueError, row["ID"]):
            stock.unit_prices(plus(stock.ORDER_LINES, row))
        self.assertEqual(stock.unit_prices(plus(stock.ORDER_LINES, line(0, -5, named=other())))[other()], price_of(other()))

    def test_the_remove_expired_stock_figures_still_refuse_a_negative_line_naming_it(self):
        row = negative(other())
        with self.assertRaisesRegex(ValueError, row["ID"]):
            remove_expired_stock.figures(plus(stock.ORDER_LINES, row), context(DATES[0]))

    def test_the_supplied_tables_name_nothing(self):
        self.assertEqual(plugins.unpriced(tables()), [])


if __name__ == "__main__":
    unittest.main()
