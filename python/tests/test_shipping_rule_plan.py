"""Tier 1: the plan of the shipping rule decision (ocudocket.kinds.shipping_rule.plan) over the supplied dataset, as of the Friday. A
relax option is one set row on the OcuSetting record minimum-days with the value as text, keep is no row, and an option that the
detail does not list is refused before the module is called. The shippable stock under the plan's value is worked by the engine and
compared with expected/ (step-1-engine); no expected figure is copied into this file."""
import unittest

from ocudocket import items, plugins
from ocudocket.engine import stock
from ocudocket.kinds import shipping_rule
from ocudocket_io import expected
from tests import test_shipping_rule as support

AS_OF = support.DATES[0]


class ShippingRulePlanTest(support.ShippingRuleBase):
    def candidate(self):
        found = plugins.detect(self.listed(), support.tables(), support.context(AS_OF), None)
        self.assertEqual(len(found), 1)
        return found[0]

    def plan(self, option):
        return plugins.plan(self.listed()[0], support.tables(), support.context(AS_OF), self.candidate(), option)

    def test_a_relax_option_is_one_set_row_on_the_minimum_days_setting_with_its_value_as_text(self):
        for lower in support.LOWER:
            with self.subTest(lower):
                answer = self.plan("relax-%d" % lower)
                self.assertEqual(answer, {"operations": [{"op": "set", "object": "OcuSetting", "uid": "minimum-days", "values": {"settingValue": str(lower)}}], "logRecord": None})
                value = answer["operations"][0]["values"]["settingValue"]
                self.assertIs(type(value), str)
                self.assertEqual(items.check_plan("shipping-rule__all", answer), answer)

    def test_the_row_names_the_setting_the_context_is_read_from(self):
        row = self.plan("relax-14")["operations"][0]
        self.assertEqual(row["uid"], shipping_rule.SETTING)
        self.assertEqual(row["object"], "OcuSetting")
        self.assertEqual(support.context(AS_OF, row["values"]["settingValue"])["settings"], {shipping_rule.SETTING: "14"})

    def test_keep_is_no_row_and_no_log_record(self):
        self.assertEqual(self.plan("keep-21"), {"operations": [], "logRecord": None})

    def test_an_option_that_the_detail_does_not_list_is_refused_before_the_module(self):
        with self.assertRaises(plugins.PluginError) as raised:
            self.plan("relax-3")
        self.assertIn("'relax-3' is not an option of the decision shipping-rule__all", str(raised.exception))
        self.assertNotIn("plan failed", str(raised.exception))
        with self.assertRaises(ValueError) as direct:
            shipping_rule.plan(support.tables(), support.context(AS_OF), self.candidate(), "relax-3")
        self.assertIn("relax-3", str(direct.exception))

    def test_the_shippable_stock_under_the_plans_value_is_the_engines_figure_of_expected(self):
        figures = support.figures_of(AS_OF, support.STEP_ONE)
        lots, prices = stock.inventory_lots(support.tables()), stock.unit_prices(support.tables())
        value = int(self.plan("relax-14")["operations"][0]["values"]["settingValue"])
        shipped = lambda days: stock.shippable_stock(lots, prices, AS_OF, days)["units"]
        self.assertTrue(expected.same(figures["stock.shippable.14.units"], str(shipped(value))))
        self.assertTrue(expected.same(figures["stock.shippable.21.units"], str(shipped(stock.DEFAULT_MINIMUM_DAYS))))
        self.assertGreater(figures["stock.shippable.14.units"], figures["stock.shippable.21.units"])


if __name__ == "__main__":
    unittest.main()
