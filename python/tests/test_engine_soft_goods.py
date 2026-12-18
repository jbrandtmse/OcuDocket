"""Tier 1: the soft goods engine module on synthetic tables only. The reference figures are checked in test_soft_goods_figures."""
import unittest
from decimal import Decimal

from ocudocket import plugins
from ocudocket.engine import soft_goods, stock

DAY = "2026-12-11"
SHIPS = "2027-01-10"


def inventory(rows):
    return [
        {"id": uid, "LocationId": "L", "ProductId": part, "Quantity": units, "UoM": "Each", "ExpirationDate": expiry}
        for uid, part, units, expiry in rows
    ]


def tables(lots, products, prices=None):
    """The three tables of the module: lots (uid, part, units, expiry), products (part, category) and prices (part, quantity, value)."""
    lines = prices if prices is not None else [(part, "10", "20") for part, _category in products]
    return {
        stock.INVENTORY: inventory(lots),
        stock.ORDER_LINES: [{"ID": "L%d" % index, "ProductId": part, "Quantity": quantity, "Value": value} for index, (part, quantity, value) in enumerate(lines)],
        soft_goods.PRODUCT: [{"ID": part, "Name": part, "Category": category} for part, category in products],
    }


def context(categories="Cookies,Candy", minimum=None, as_of=DAY):
    settings = {} if categories is None else {soft_goods.SETTING: categories}
    if minimum is not None:
        settings[soft_goods.MINIMUM] = minimum
    return {"asOf": as_of, "settings": settings}


WORLD = tables(
    [("a1", "COOK", "10", SHIPS), ("a2", "COOK", "5", "2027-03-01"), ("b1", "CAND", "7", SHIPS), ("c1", "SOAP", "100", SHIPS)],
    [("COOK", "Cookies"), ("CAND", "Candy"), ("SOAP", "Soap")],
    [("COOK", "10", "20"), ("CAND", "4", "6"), ("SOAP", "1", "1")],
)


class ShapeTest(unittest.TestCase):
    def test_the_result_has_exactly_units_value_and_groups_and_each_group_name_units_value(self):
        found = soft_goods.soft_goods(WORLD, context())
        self.assertEqual(list(found), ["units", "value", "groups"])
        for group in found["groups"]:
            self.assertEqual(list(group), ["name", "units", "value"])

    def test_units_are_integers_and_values_are_two_place_decimals(self):
        found = soft_goods.soft_goods(WORLD, context())
        for each in [found] + found["groups"]:
            self.assertIs(type(each["units"]), int)
            self.assertIsInstance(each["value"], Decimal)
            self.assertEqual(each["value"].as_tuple().exponent, -2)

    def test_the_groups_follow_the_settings_order(self):
        self.assertEqual([g["name"] for g in soft_goods.soft_goods(WORLD, context("Cookies,Candy"))["groups"]], ["Cookies", "Candy"])
        self.assertEqual([g["name"] for g in soft_goods.soft_goods(WORLD, context("Candy, Cookies"))["groups"]], ["Candy", "Cookies"])

    def test_the_step_is_a_literal_the_scan_reads_without_importing(self):
        self.assertEqual(plugins._step_of("ocudocket.engine.soft_goods"), "soft-goods")
        self.assertEqual(soft_goods.STEP, "soft-goods")
        self.assertEqual(soft_goods.TABLES, (stock.INVENTORY, stock.ORDER_LINES, soft_goods.PRODUCT))


class CategoriesTest(unittest.TestCase):
    def test_the_figure_is_each_categorys_shippable_stock_and_their_total(self):
        found = soft_goods.soft_goods(WORLD, context())
        self.assertEqual(found["groups"], [{"name": "Cookies", "units": 15, "value": Decimal("30.00")}, {"name": "Candy", "units": 7, "value": Decimal("10.50")}])
        self.assertEqual((found["units"], found["value"]), (22, Decimal("40.50")))

    def test_the_categories_come_from_the_context(self):
        found = soft_goods.soft_goods(WORLD, context("Cookies"))
        self.assertEqual([g["name"] for g in found["groups"]], ["Cookies"])
        self.assertEqual((found["units"], found["value"]), (found["groups"][0]["units"], found["groups"][0]["value"]))
        self.assertNotEqual(found["units"], soft_goods.soft_goods(WORLD, context())["units"])

    def test_the_total_is_worked_over_the_union_not_summed_from_rounded_groups(self):
        world = tables([("a", "P1", "1", SHIPS), ("b", "P2", "1", SHIPS)], [("P1", "Cookies"), ("P2", "Candy")], [("P1", "3", "1"), ("P2", "3", "1")])
        found = soft_goods.soft_goods(world, context())
        self.assertEqual([g["value"] for g in found["groups"]], [Decimal("0.33"), Decimal("0.33")])
        self.assertEqual(found["value"], Decimal("0.67"))

    def test_a_value_that_is_a_tie_rounds_half_up(self):
        world = tables([("a", "P1", "1", SHIPS), ("b", "P2", "1", SHIPS)], [("P1", "Cookies"), ("P2", "Candy")], [("P1", "8", "1"), ("P2", "8", "3")])
        found = soft_goods.soft_goods(world, context())
        self.assertEqual([g["value"] for g in found["groups"]], [Decimal("0.13"), Decimal("0.38")])
        self.assertEqual(found["value"], Decimal("0.50"))

    def test_a_category_no_product_has_is_a_group_of_zero(self):
        found = soft_goods.soft_goods(WORLD, context("Cookies,Pastry"))
        self.assertEqual(found["groups"][1], {"name": "Pastry", "units": 0, "value": Decimal("0.00")})
        self.assertEqual(found["units"], found["groups"][0]["units"])

    def test_a_category_name_is_matched_exactly_and_may_hold_spaces(self):
        world = tables([("a", "P1", "4", SHIPS)], [("P1", "Hard Candy")], [("P1", "1", "2")])
        self.assertEqual(soft_goods.soft_goods(world, context("Hard Candy"))["units"], 4)
        self.assertEqual(soft_goods.soft_goods(world, context("hard candy"))["units"], 0)

    def test_expired_empty_and_unknown_part_lots_count_nowhere(self):
        world = tables(
            [("e", "P1", "9", "2026-12-10"), ("z", "P1", "0", SHIPS), ("u", "P9", "5", SHIPS), ("ok", "P1", "3", SHIPS)],
            [("P1", "Cookies")],
            [("P1", "1", "2"), ("P9", "1", "1")],
        )
        self.assertEqual(soft_goods.soft_goods(world, context("Cookies"))["units"], 3)


class CanShipRuleTest(unittest.TestCase):
    """The rule is stock's: a lot ships only if it expires after the as-of date plus the minimum days."""

    def units(self, expiry, **kwargs):
        world = tables([("a", "P1", "6", expiry)], [("P1", "Cookies")], [("P1", "1", "1")])
        return soft_goods.soft_goods(world, context("Cookies", **kwargs))["units"]

    def test_a_lot_expiring_on_the_cutoff_is_left_out_and_the_next_day_counted(self):
        cutoff = stock.cutoff(DAY, stock.DEFAULT_MINIMUM_DAYS)
        self.assertEqual(self.units(cutoff), 0)
        self.assertEqual(self.units(stock.cutoff(cutoff, 1)), 6)

    def test_the_minimum_days_default_to_the_stock_default_and_the_setting_changes_the_units(self):
        expiry = stock.cutoff(DAY, 20)
        self.assertEqual(self.units(expiry), 0)
        self.assertEqual(self.units(expiry, minimum="14"), 6)
        self.assertEqual(self.units(expiry, minimum="21"), 0)

    def test_the_units_equal_stocks_shippable_stock(self):
        lots = stock.inventory_lots(WORLD)
        prices = stock.unit_prices(WORLD)
        own = [lot for lot in lots if lot["part"] in ("COOK", "CAND")]
        for minimum in (0, 14, 21, 90):
            expected = stock.shippable_stock(own, prices, DAY, minimum)
            found = soft_goods.soft_goods(WORLD, context(minimum=str(minimum)))
            self.assertEqual(found["units"], int(expected["units"]))
            self.assertEqual(found["value"], expected["value"].quantize(Decimal("0.01")))

    def test_a_non_whole_minimum_is_refused_naming_the_setting(self):
        for text in ("2.5", "abc", "-1", ""):
            with self.assertRaises(ValueError) as caught:
                soft_goods.soft_goods(WORLD, context(minimum=text))
            self.assertIn("minimum-days", str(caught.exception))


class BadDataTest(unittest.TestCase):
    def test_a_bad_categories_setting_is_refused_naming_the_setting(self):
        for text in (None, "", "  ", "Cookies,", ",Cookies", "Cookies,,Candy", "Cookies, Candy ,Cookies"):
            with self.assertRaises(ValueError, msg=repr(text)) as caught:
                soft_goods.soft_goods(WORLD, context(text))
            self.assertIn("soft-goods-categories", str(caught.exception))

    def test_a_fractional_unit_total_is_refused(self):
        world = tables([("a", "P1", "2.5", SHIPS)], [("P1", "Cookies")], [("P1", "1", "1")])
        with self.assertRaises(ValueError) as caught:
            soft_goods.soft_goods(world, context("Cookies"))
        self.assertIn("whole number of units", str(caught.exception))

    def test_a_part_with_two_prices_is_refused_by_stock(self):
        world = tables([("a", "P1", "2", SHIPS)], [("P1", "Cookies")], [("P1", "1", "1"), ("P1", "1", "2")])
        with self.assertRaises(ValueError) as caught:
            soft_goods.soft_goods(world, context("Cookies"))
        self.assertIn("P1", str(caught.exception))


class FiguresTest(unittest.TestCase):
    def test_the_figures_are_the_total_then_each_category_in_order(self):
        found = soft_goods.figures(WORLD, context())
        self.assertEqual(
            list(found.items()),
            [
                ("soft-goods.units", 22),
                ("soft-goods.value", "40.50"),
                ("soft-goods.cookies.units", 15),
                ("soft-goods.cookies.value", "30.00"),
                ("soft-goods.candy.units", 7),
                ("soft-goods.candy.value", "10.50"),
            ],
        )

    def test_every_figure_name_matches_the_figure_name_rule_and_a_category_name_is_made_lowercase_with_hyphens(self):
        world = tables([("a", "P1", "4", SHIPS)], [("P1", "Hard Candy & Gum")], [("P1", "1", "2")])
        found = soft_goods.figures(world, context("Hard Candy & Gum"))
        self.assertIn("soft-goods.hard-candy-gum.units", found)
        for name in found:
            self.assertIsNotNone(plugins.FIGURE_NAME.fullmatch(name), name)

    def test_two_categories_that_make_one_name_are_refused(self):
        with self.assertRaises(ValueError) as caught:
            soft_goods.figures(WORLD, context("Hard Candy,hard-candy"))
        self.assertIn("hard-candy", str(caught.exception))

    def test_a_category_that_makes_no_name_is_refused(self):
        with self.assertRaises(ValueError):
            soft_goods.figures(WORLD, context("***"))


if __name__ == "__main__":
    unittest.main()
