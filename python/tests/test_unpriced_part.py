"""Tier 1: a part that breaks the one-price rule is set aside and named, and the step 2a recompute goes on (plugins.unpriced,
plugins.detect, plugins.candidate, plugins.plan and recompute.run) over the supplied dataset through the CSV reader (the host
cache that `python3 -I ci/dataset.py fetch` fills), for both as-of dates, and over the supplied tables with one row added. The
oracle for the other parts is detect over the tables with the part's rows taken out by this file itself."""
import json
import unittest
from decimal import Decimal
from fractions import Fraction
from unittest import mock

from ocudocket import plugins
from ocudocket.engine import stock
from ocudocket_io import csv_files, manifest, recompute
from tests import dataset_cache
from tests.test_recompute import Rewritable, detecting

DATES = ("2026-12-11", "2026-12-14")
STEPS = ["0", "1", "2a"]
SHIPMENT_LINES = "SC_Data.SupplyShipmentLine"
BASKET = "PROD001"
SHIPPING_RULE = "shipping-rule"
STOP_BUYING = "stop-buying"
DATA = {}


def tables():
    """The supplied dataset's tables, read once."""
    if not DATA:
        DATA.update(csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder()))
    return DATA


def context(as_of):
    return {"dataset": "supplied", "asOf": as_of, "horizon": manifest.load(dataset_cache.SUPPLIED)["horizon"], "settings": {"minimum-days": "21"}}


def target():
    """The part of the first purchase order line of the supplied tables: the part that the tests give a second price."""
    return tables()[stock.ORDER_LINES][0]["ProductId"]


def other():
    """A part with a lot that is not the part given a second price."""
    return [row["ProductId"] for row in tables()[stock.INVENTORY] if row["ProductId"] != target()][0]


def price_of(part):
    """The part's one price, as the engine reads it."""
    return stock.unit_prices(tables())[part]


def decimal_of(value):
    """A Fraction of a terminating decimal, or a Decimal, as a Decimal."""
    return Decimal(value.numerator) / Decimal(value.denominator) if isinstance(value, Fraction) else Decimal(value)


def line(quantity, value, named=None):
    """One purchase order line of the part; its columns are those of the first line of the table."""
    value = decimal_of(value)
    row = dict(tables()[stock.ORDER_LINES][0])
    row.update({"ID": "ocd-extra-line-%s-%s" % (named or target(), quantity), "ProductId": named or target(), "Quantity": str(quantity), "Value": format(value, "f")})
    return row


def lot(part, quantity):
    row = dict(tables()[stock.INVENTORY][0])
    row.update({"id": "ocd-extra-lot-%s" % part, "ProductId": part, "Quantity": str(quantity)})
    return row


def plus(table, row, data=None):
    """The tables with one row added to a table; the supplied tables themselves are never changed."""
    data = dict(data if data is not None else tables())
    data[table] = list(data[table]) + [row]
    return data


def second_price():
    """The supplied tables plus one line of the target part, quantity 1, at the part's price plus 1."""
    return plus(stock.ORDER_LINES, line(1, price_of(target()) + 1))


def unpriced_lot():
    """The supplied tables plus a lot of PROD001, quantity 5: a basket has no purchase order line."""
    return plus(stock.INVENTORY, lot(BASKET, 5))


def taken_out(data, part):
    """The tables with the part's lots, purchase order lines and the supply shipment lines of those lines taken out."""
    gone = {row["ID"] for row in data[stock.ORDER_LINES] if row["ProductId"] == part}
    left = dict(data)
    left[stock.INVENTORY] = [row for row in data[stock.INVENTORY] if row["ProductId"] != part]
    left[stock.ORDER_LINES] = [row for row in data[stock.ORDER_LINES] if row["ProductId"] != part]
    left[SHIPMENT_LINES] = [row for row in data[SHIPMENT_LINES] if row["ProductId"] != part and row["OrderLineId"] not in gone]
    return left


def canon(value):
    return json.dumps(value, sort_keys=True)


class Base(unittest.TestCase):
    def listed(self, kind=None):
        found = plugins.scan(STEPS)
        return [one for one in found if kind is None or one["id"] == kind]

    def detect(self, data, as_of):
        return plugins.detect(self.listed(), data, context(as_of), None)

    def recompute(self, data, as_of):
        with mock.patch("ocudocket_io.recompute.tables_module.read", return_value=data):
            return recompute.run(dataset_cache.SUPPLIED, STEPS, context(as_of), None)


class SuppliedTest(Base):
    def test_nothing_is_named_and_the_candidates_are_the_four_kinds_and_jobs(self):
        self.assertEqual(stock.unpriced_parts(tables()), [])
        self.assertEqual(plugins.unpriced(tables()), [])
        for as_of in DATES:
            with self.subTest(as_of):
                result = self.recompute(tables(), as_of)
                self.assertEqual(result["skipped"], [])
                self.assertEqual(sorted(one["kind"] for one in result["candidates"]), ["pack-first-list", "remove-expired-stock", "shipping-rule", "stop-buying"])
                with mock.patch("ocudocket.plugins._set_aside", side_effect=lambda given: given):
                    today = self.detect(tables(), as_of)
                self.assertEqual(canon(result["candidates"]), canon(today))

    def test_the_tables_reach_every_plug_in_as_the_very_same_object(self):
        self.assertIs(plugins._set_aside(tables()), tables())

    def test_the_figure_compare_stays_strict(self):
        for label, data, words in (("two prices", second_price(), "two prices"), ("no price", unpriced_lot(), "no price")):
            with self.subTest(label):
                with self.assertRaises(plugins.PluginError) as raised:
                    plugins.figures(self.listed(), data, context(DATES[0]))
                self.assertIn(words, str(raised.exception))


class TwoPricesTest(Base):
    def test_the_part_is_named_and_every_candidate_is_the_set_aside_tables(self):
        data = second_price()
        self.assertEqual(plugins.unpriced(data), [{"part": target(), "reason": "two-prices"}])
        for as_of in DATES:
            with self.subTest(as_of):
                result = self.recompute(data, as_of)
                self.assertEqual(result["skipped"], [{"part": target(), "reason": "two-prices"}])
                self.assertEqual([one["uid"] for one in result["candidates"]], [one["uid"] for one in self.detect(tables(), as_of)])
                self.assertEqual(canon(result["candidates"]), canon(self.detect(taken_out(data, target()), as_of)))

    def test_the_set_aside_takes_the_lots_the_lines_and_their_shipment_lines_and_nothing_else(self):
        data = second_price()
        stray = dict(tables()[SHIPMENT_LINES][0])
        stray.update({"ID": "ocd-extra-shipment-line", "ProductId": other(), "OrderLineId": data[stock.ORDER_LINES][-1]["ID"]})
        data = plus(SHIPMENT_LINES, stray, data)
        orphan = dict(stray)
        orphan.update({"ID": "ocd-extra-orphan-shipment-line", "ProductId": target(), "OrderLineId": "ocd-no-such-line"})
        data = plus(SHIPMENT_LINES, orphan, data)
        left = plugins._set_aside(data)
        self.assertEqual(canon(left[stock.INVENTORY]), canon(taken_out(data, target())[stock.INVENTORY]))
        self.assertEqual(canon(left[stock.ORDER_LINES]), canon(taken_out(data, target())[stock.ORDER_LINES]))
        self.assertEqual(canon(left[SHIPMENT_LINES]), canon(taken_out(data, target())[SHIPMENT_LINES]))
        self.assertLess(len(left[SHIPMENT_LINES]), len(data[SHIPMENT_LINES]))
        for name in data:
            if name not in (stock.INVENTORY, stock.ORDER_LINES, SHIPMENT_LINES):
                self.assertIs(left[name], data[name], name)
        self.assertEqual(len(data[stock.ORDER_LINES]), len(tables()[stock.ORDER_LINES]) + 1)

    def test_the_rows_of_a_decision_and_the_plan_of_an_approve_come_from_the_set_aside_tables(self):
        data = second_price()
        item = self.listed(SHIPPING_RULE)[0]
        for as_of in DATES:
            with self.subTest(as_of):
                found = plugins.candidate(item, data, context(as_of), None, "all")
                self.assertIsNotNone(found)
                self.assertEqual(canon(found), canon(plugins.candidate(item, taken_out(data, target()), context(as_of), None, "all")))
                head = [one for one in plugins.detect([item], data, context(as_of), None) if one["subject"] == "all"][0]
                plan = plugins.plan(item, data, context(as_of), head, "relax-14")
                self.assertEqual(canon(plan), canon(plugins.plan(item, taken_out(data, target()), context(as_of), head, "relax-14")))

    def test_the_recompute_plan_over_the_two_price_tables_equals_the_one_over_the_set_aside_tables(self):
        data = second_price()
        for as_of in DATES:
            with self.subTest(as_of):
                with mock.patch("ocudocket_io.recompute.tables_module.read", return_value=data):
                    answer = recompute.plan(dataset_cache.SUPPLIED, STEPS, context(as_of), None, SHIPPING_RULE, "all", "relax-14")
                with mock.patch("ocudocket_io.recompute.tables_module.read", return_value=taken_out(data, target())):
                    oracle = recompute.plan(dataset_cache.SUPPLIED, STEPS, context(as_of), None, SHIPPING_RULE, "all", "relax-14")
                self.assertTrue(answer["found"])
                self.assertEqual(canon(answer), canon(oracle))

    def test_the_rows_a_decision_shows_come_from_the_set_aside_tables(self):
        data = second_price()
        for as_of in DATES:
            with self.subTest(as_of):
                with mock.patch("ocudocket_io.recompute.tables_module.read", return_value=data):
                    answer = recompute.rows(dataset_cache.SUPPLIED, STEPS, context(as_of), None, STOP_BUYING, "all")
                with mock.patch("ocudocket_io.recompute.tables_module.read", return_value=taken_out(data, target())):
                    oracle = recompute.rows(dataset_cache.SUPPLIED, STEPS, context(as_of), None, STOP_BUYING, "all")
                self.assertTrue(answer["found"])
                self.assertEqual(canon(answer), canon(oracle))

    def test_the_same_price_twice_names_nothing_and_the_tables_reach_the_plug_ins_unchanged(self):
        """The added line is a real line on order, so only stop buying's on-order figures move; the other candidates are the supplied ones."""
        data = plus(stock.ORDER_LINES, line(1, price_of(target())))
        self.assertEqual(plugins.unpriced(data), [])
        self.assertIs(plugins._set_aside(data), data)
        for as_of in DATES:
            with self.subTest(as_of):
                result = self.recompute(data, as_of)
                self.assertEqual(result["skipped"], [])
                supplied = {one["uid"]: canon(one) for one in self.detect(tables(), as_of)}
                self.assertEqual([one["uid"] for one in result["candidates"]], list(supplied))
                for one in result["candidates"]:
                    if one["kind"] != STOP_BUYING:
                        self.assertEqual(canon(one), supplied[one["uid"]], one["uid"])

    def test_a_line_of_quantity_0_is_not_a_price_and_changes_nothing(self):
        data = plus(stock.ORDER_LINES, line(0, price_of(target()) + 5))
        self.assertEqual(plugins.unpriced(data), [])
        self.assertIs(plugins._set_aside(data), data)
        for as_of in DATES:
            with self.subTest(as_of):
                result = self.recompute(data, as_of)
                self.assertEqual(result["skipped"], [])
                self.assertEqual(canon(result["candidates"]), canon(self.detect(tables(), as_of)))

    def test_a_price_is_compared_exactly(self):
        exact = decimal_of(price_of(target())) * 3
        self.assertEqual(plugins.unpriced(plus(stock.ORDER_LINES, line(3, exact))), [])
        self.assertEqual(plugins.unpriced(plus(stock.ORDER_LINES, line(3, exact + Decimal("0.0000000001")))), [{"part": target(), "reason": "two-prices"}])


class ProbeTest(Rewritable):
    """What a plug-in's own detect and plan get: the tables without the named part, through detect, candidate and plan."""

    ITEM = {"group": "jobs", "id": "zz-job", "step": "0"}
    TABLES = (stock.INVENTORY, stock.ORDER_LINES, SHIPMENT_LINES)

    def setUp(self):
        super().setUp()
        count = "'+'.join(str(len(tables[name])) for name in %r)" % (self.TABLES,)
        self.write("jobs", "zz_job", (
            'STEP = "0"\nKIND = "zz-job"\n\n\ndef detect(tables, context, readings):\n'
            "    from ocudocket import items\n"
            "    return [{'subject': %s, 'rows': {'columns': ['zz-job.part'], 'main': 0, 'rows': [{'kind': 'total', 'cells': [items.text('')]}]}, 'amount': None}]\n\n\n"
            "def plan(tables, context, candidate, option):\n"
            "    return {'operations': [{'op': 'set', 'object': 'OcuSetting', 'uid': 'minimum-days', 'values': {'settingValue': %s}}], 'logRecord': None}\n"
        ) % (count, count))

    def counts(self, data):
        return "+".join(str(len(data[name])) for name in self.TABLES)

    def test_detect_candidate_and_plan_each_get_the_tables_without_the_part(self):
        data = second_price()
        seen = self.counts(taken_out(data, target()))
        self.assertNotEqual(seen, self.counts(data))
        found = plugins.detect([self.ITEM], data, context(DATES[0]), None, self.groups)
        self.assertEqual([one["subject"] for one in found], [seen])
        own = plugins.candidate(self.ITEM, data, context(DATES[0]), None, seen, self.groups)
        self.assertEqual(own["subject"], seen)
        answer = plugins.plan(self.ITEM, data, context(DATES[0]), found[0], None, self.groups)
        self.assertEqual(answer["operations"][0]["values"]["settingValue"], seen)

    def test_with_nothing_to_set_aside_they_get_the_tables_as_given(self):
        found = plugins.detect([self.ITEM], tables(), context(DATES[0]), None, self.groups)
        self.assertEqual([one["subject"] for one in found], [self.counts(tables())])


class NoPriceTest(Base):
    def test_a_lot_with_no_price_is_named_and_every_candidate_is_the_supplied_one(self):
        data = unpriced_lot()
        self.assertEqual(plugins.unpriced(data), [{"part": BASKET, "reason": "no-price"}])
        for as_of in DATES:
            with self.subTest(as_of):
                result = self.recompute(data, as_of)
                self.assertEqual(result["skipped"], [{"part": BASKET, "reason": "no-price"}])
                self.assertEqual(canon(result["candidates"]), canon(self.detect(tables(), as_of)))

    def test_a_lot_of_quantity_0_is_not_stock_and_names_nothing(self):
        self.assertEqual(plugins.unpriced(plus(stock.INVENTORY, lot(BASKET, 0))), [])


class BothTest(Base):
    def test_both_are_named_sorted_by_part(self):
        data = plus(stock.INVENTORY, lot(BASKET, 5), second_price())
        self.assertEqual(plugins.unpriced(data), [{"part": target(), "reason": "two-prices"}, {"part": BASKET, "reason": "no-price"}])
        for as_of in DATES:
            with self.subTest(as_of):
                result = self.recompute(data, as_of)
                self.assertEqual(result["skipped"], [{"part": target(), "reason": "two-prices"}, {"part": BASKET, "reason": "no-price"}])
                self.assertEqual(canon(result["candidates"]), canon(self.detect(taken_out(taken_out(data, target()), BASKET), as_of)))


    def test_the_order_is_by_part_whatever_the_reason(self):
        early = "ACME-UNPRICED"
        data = plus(stock.INVENTORY, lot(early, 5), plus(stock.INVENTORY, lot(BASKET, 5), second_price()))
        expected = [{"part": early, "reason": "no-price"}, {"part": target(), "reason": "two-prices"}, {"part": BASKET, "reason": "no-price"}]
        self.assertEqual(plugins.unpriced(data), expected)
        self.assertEqual(self.recompute(data, DATES[0])["skipped"], expected)


class UnreadableRowTest(Base):
    """An order line the engine cannot read names its part (reason unreadable-line); the full cases are in test_unreadable_order_line."""

    def test_a_row_the_engine_cannot_read_names_its_part_while_unit_prices_still_refuses(self):
        broken = line(1, 0)
        broken["Value"] = ""
        data = plus(stock.ORDER_LINES, broken)
        self.assertEqual(stock.unpriced_parts(data), [{"part": target(), "reason": "unreadable-line"}])
        with self.assertRaises(ValueError):
            stock.unit_prices(data)

    def test_a_part_with_a_lot_and_only_an_unreadable_line_is_named_once_under_the_unreadable_line(self):
        broken = line(1, 0, named=BASKET)
        broken["Value"] = ""
        data = plus(stock.ORDER_LINES, broken, unpriced_lot())
        self.assertEqual(stock.unpriced_parts(data), [{"part": BASKET, "reason": "unreadable-line"}])
        with self.assertRaises(ValueError):
            stock.unit_prices(data)

    def test_a_part_with_two_prices_and_an_unreadable_line_is_named_once_and_the_recompute_goes_on(self):
        broken = line(1, 0)
        broken.update({"ID": "ocd-extra-unreadable-line", "Value": ""})
        data = plus(stock.ORDER_LINES, broken, second_price())
        self.assertEqual(stock.unpriced_parts(data), [{"part": target(), "reason": "unreadable-line"}])
        self.assertEqual(self.recompute(data, DATES[0])["skipped"], [{"part": target(), "reason": "unreadable-line"}])

    def test_an_unreadable_lot_is_not_judged_and_its_part_is_never_named(self):
        """A lot the engine cannot read names no part: remove-expired-stock still skips it itself, and a part with two prices and
        such a lot is not set aside, so the lot's refusal stays."""
        bad = lot(other(), 5)
        bad.update({"id": "ocd-extra-unreadable-lot", "ExpirationDate": ""})
        data = plus(stock.INVENTORY, bad)
        self.assertEqual(stock.unpriced_parts(data), [])
        self.assertIsNotNone(plugins.candidate(self.listed("remove-expired-stock")[0], data, context(DATES[0]), None, "all"))
        data = plus(stock.INVENTORY, dict(bad, id="ocd-extra-unreadable-lot-of-the-part", ProductId=target()), second_price())
        self.assertEqual(stock.unpriced_parts(data), [])
        self.assertIs(plugins._set_aside(data), data)
        with self.assertRaises(plugins.PluginError):
            self.recompute(data, DATES[0])


    def test_the_figure_compare_still_refuses_naming_the_line(self):
        """figures stays strict: an unreadable line is refused where the plug-ins read prices, never hidden."""
        broken = line(1, 0, named=BASKET)
        broken["Value"] = ""
        with self.assertRaises(plugins.PluginError) as raised:
            plugins.figures(self.listed(), plus(stock.ORDER_LINES, broken), context(DATES[0]))
        self.assertIn(broken["ID"], str(raised.exception))


class NoTablesTest(Rewritable):
    def test_a_plug_in_gets_no_tables_as_it_does_today(self):
        self.write("warnings", "zz_det", detecting("    return [{'subject': 'n%d' % len(tables)}]"))
        found = plugins.detect([{"group": "warnings", "id": "zz-det", "step": "0"}], {}, context(DATES[0]), None, self.groups)
        self.assertEqual([one["subject"] for one in found], ["n0"])
        self.assertEqual(stock.unpriced_parts({}), [])
        self.assertEqual(plugins.unpriced({}), [])
        empty = {}
        self.assertIs(plugins._set_aside(empty), empty)


if __name__ == "__main__":
    unittest.main()
