"""Tier 1: the pack-first list (ocudocket.jobs.pack_first_list) over the supplied dataset (the host cache that
`python3 -I ci/dataset.py fetch` fills). Every figure is read from expected/ at run time and none is stated here. The tests cover the
scan (step 2a, no plan), the candidate of each date and of 14 days (lots, units, value, used and order), the figures through the
install's comparison, the agreement of every part's first lot with stock.next_expiring_lot, the empty list, the absence of a float,
and the refusal of a bad setting or a fractional quantity."""
import importlib
import json
import os
import unittest
from datetime import date, timedelta
from decimal import Decimal
from functools import lru_cache

from ocudocket import plugins
from ocudocket.engine import stock
from ocudocket.jobs import pack_first_list as job
from ocudocket_io import csv_files, expected, manifest
from tests import dataset_cache
from tests.fake_instance import inverted_query

EXPECTED = os.path.join(dataset_cache.ROOT, "expected")
DATES = ("2026-12-11", "2026-12-14")
ITEM = {"group": "jobs", "id": "pack-first-list", "step": "2a"}
UID = "pack-first-list__all"


@lru_cache(maxsize=None)
def tables():
    return csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())


def horizon():
    return manifest.load(dataset_cache.SUPPLIED)["horizon"]


def context(as_of, minimum="21"):
    settings = {} if minimum is None else {"minimum-days": minimum}
    return {"dataset": "supplied", "asOf": as_of, "horizon": horizon(), "settings": settings}


def figures(as_of):
    return expected.read(EXPECTED, "supplied", as_of, [job.KIND])[0]["figures"]


def candidate(as_of, minimum="21", found=None):
    """The one candidate of the plug-in, as plugins.candidate checks it, over the tables given (default: the supplied dataset)."""
    return plugins.candidate(ITEM, found or tables(), context(as_of, minimum), None, job.SUBJECT)


def plain_money(text):
    return Decimal(text)


def walk(value):
    """Every value of plain data, nested."""
    yield value
    if isinstance(value, dict):
        for each in value.values():
            yield from walk(each)
    elif isinstance(value, list):
        for each in value:
            yield from walk(each)


class ScanTest(unittest.TestCase):
    def test_the_scan_lists_the_job_at_step_2a_and_the_module_has_no_plan(self):
        self.assertIn(ITEM, plugins.scan(["2a"]))
        self.assertNotIn(ITEM, plugins.scan(["0", "1"]))
        module = importlib.import_module("ocudocket.jobs.pack_first_list")
        self.assertFalse(hasattr(module, "plan"))
        self.assertEqual((module.KIND, module.STEP), ("pack-first-list", "2a"))
        self.assertTrue(callable(module.figures))


class ListTest(unittest.TestCase):
    def check(self, as_of, prefix, minimum):
        want = figures(as_of)
        found = plugins.detect([ITEM], tables(), context(as_of, minimum), None)
        self.assertEqual([each["uid"] for each in found], [UID])
        self.assertEqual((found[0]["kind"], found[0]["group"], found[0]["subject"]), ("pack-first-list", "jobs", "all"))
        detail = json.loads(found[0]["fields"]["detail"])
        self.assertFalse(detail["acts"])
        self.assertIsNone(detail["amount"])
        self.assertEqual(detail["facts"], [])
        self.assertEqual(detail["effect"], [])
        params = detail["params"]
        self.assertEqual(params["lots"], {"count": want[prefix + ".lots"], "unit": "pack-first-list.lots"})
        self.assertEqual(params["units"], {"count": want[prefix + ".units"], "unit": "pack-first-list.units"})
        self.assertEqual(params["value"], {"money": want[prefix + ".value"]})
        self.assertEqual(params["used"], {"number": want[prefix + ".used"]})
        given = candidate(as_of, minimum)
        rows = given["rows"]
        self.assertEqual(rows["main"], 3)
        self.assertEqual(rows["columns"], ["pack-first-list.col.part", "pack-first-list.col.last-day", "pack-first-list.col.units", "pack-first-list.col.value"])
        total, body = rows["rows"][0], rows["rows"][1:]
        self.assertEqual(total["kind"], "total")
        self.assertEqual(total["cells"], [params["lots"], {"text": ""}, params["units"], params["value"]])
        order = want[prefix + ".order"].split()
        self.assertEqual(len(body), want[prefix + ".lots"])
        self.assertEqual(len(order), len(body))
        names = {row["ID"]: row["Name"] for row in tables()["SC_Data.Product"]}
        lots = {lot["uid"]: lot for lot in stock.inventory_lots(tables())}
        for uid, row in zip(order, body):
            lot = lots[uid]
            self.assertEqual(row["kind"], "row")
            self.assertEqual(row["cells"][0], {"text": names[lot["part"]]})
            self.assertEqual(row["cells"][2], {"count": int(lot["units"]), "unit": "pack-first-list.units"})
        worked = job.listed(tables(), as_of, horizon(), int(minimum))["rows"]
        self.assertEqual([row["uid"] for row in worked], order)
        for found, row in zip(worked, body):
            self.assertEqual(row["cells"][1], {"date": found["last"]})
            self.assertEqual(plain_money(row["cells"][3]["money"]), found["value"])
        self.assertEqual(sum(row["cells"][2]["count"] for row in body), want[prefix + ".units"])
        self.assertEqual(sum(plain_money(row["cells"][3]["money"]) for row in body), plain_money(want[prefix + ".value"]))
        last = [row["cells"][1]["date"] for row in body]
        self.assertEqual(last, sorted(last))
        return want, order, body, lots

    def test_friday_list_equals_its_expected_file(self):
        self.check("2026-12-11", "pack-first-list", "21")

    def test_monday_list_equals_its_expected_file(self):
        self.check("2026-12-14", "pack-first-list", "21")

    def test_the_14_day_list_equals_the_fourteen_day_figures_on_both_dates(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                self.check(as_of, "pack-first-list.14", "14")

    def test_a_missing_setting_is_the_default_minimum_days(self):
        for as_of in DATES:
            self.assertEqual(candidate(as_of, None), candidate(as_of, str(stock.DEFAULT_MINIMUM_DAYS)))

    def test_each_row_shows_the_last_day_it_can_ship_and_the_rows_are_in_that_day_then_stock_order(self):
        for as_of in DATES:
            for minimum in (21, 14):
                with self.subTest(as_of=as_of, minimum=minimum):
                    worked = job.listed(tables(), as_of, horizon(), minimum)
                    lots = {lot["uid"]: lot for lot in stock.inventory_lots(tables())}
                    keys = []
                    for row in worked["rows"]:
                        lot = lots[row["uid"]]
                        after = (date.fromisoformat(row["last"]) + timedelta(days=1)).isoformat()
                        self.assertTrue(stock.can_ship(lot["expiry"], row["last"], minimum))
                        self.assertFalse(stock.can_ship(lot["expiry"], after, minimum))
                        self.assertTrue(as_of <= row["last"] <= (date.fromisoformat(as_of) + timedelta(days=6)).isoformat())
                        keys.append((row["last"], stock._order(lot)))
                    self.assertEqual(keys, sorted(keys))
                    window = (date.fromisoformat(as_of) + timedelta(days=7)).isoformat()
                    on_list = {row["uid"] for row in worked["rows"]}
                    for lot in lots.values():
                        qualifies = lot["units"] > 0 and stock.can_ship(lot["expiry"], as_of, minimum) and not stock.can_ship(lot["expiry"], window, minimum)
                        self.assertEqual(lot["uid"] in on_list, qualifies, lot["uid"])


class InstanceTablesTest(unittest.TestCase):
    def test_the_part_names_are_read_from_the_instances_own_column_names_too(self):
        csv = tables()
        instance = dict(csv)
        # The instance's SELECT * row: ID is the row id, the part is uid and the name is name.
        instance[job.PRODUCT] = [{"ID": str(place), "uid": row["ID"], "name": row["Name"]} for place, row in enumerate(csv[job.PRODUCT], 1)]
        for as_of in DATES:
            self.assertEqual(candidate(as_of, "21", instance), candidate(as_of, "21"))
        self.assertEqual(job.listed(instance, "2026-12-11", horizon(), 21)["rows"][0]["name"], job.listed(csv, "2026-12-11", horizon(), 21)["rows"][0]["name"])
        names = {row["ID"]: row["Name"] for row in csv[job.PRODUCT]}
        first = job.listed(csv, "2026-12-11", horizon(), 21)["rows"][0]
        self.assertEqual(first["name"], names[first["part"]])


class FiguresTest(unittest.TestCase):
    def test_the_figures_equal_both_files_through_the_installs_comparison(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                result = expected.compare_steps(
                    EXPECTED, dataset_cache.SUPPLIED, "supplied", as_of, [ITEM], [], context(as_of), inverted_query(tables())
                )
                self.assertIsNone(result["difference"])
                self.assertEqual(len(result["compared"]), len(figures(as_of)))
                self.assertEqual(len(result["compared"]), 10)
                for item in result["compared"]:
                    self.assertTrue(item["figure"].startswith("pack-first-list/pack-first-list."), item["figure"])

    def test_the_plain_names_follow_the_contexts_minimum_days_and_the_14_names_do_not(self):
        worked = job.figures(tables(), context("2026-12-11", "14"))
        for name in ("lots", "units", "value", "used", "order"):
            self.assertEqual(worked["pack-first-list." + name], worked["pack-first-list.14." + name])
        self.assertEqual(worked["pack-first-list.14.lots"], figures("2026-12-11")["pack-first-list.14.lots"])
        other = job.figures(tables(), context("2026-12-11", "60"))
        for name in ("lots", "units", "value", "used", "order"):
            self.assertEqual(other["pack-first-list.14." + name], figures("2026-12-11")["pack-first-list.14." + name])

    def test_the_figures_are_integers_and_strings_only(self):
        for value in job.figures(tables(), context("2026-12-14")).values():
            self.assertIsInstance(value, (int, str))
            self.assertNotIsInstance(value, bool)


class AgreementTest(unittest.TestCase):
    def test_the_first_lot_of_every_part_on_the_list_is_the_next_expiring_lot_of_the_api_rule(self):
        lots = stock.inventory_lots(tables())
        for as_of in DATES:
            for minimum in (21, 14):
                worked = job.listed(tables(), as_of, horizon(), minimum)
                first = {}
                for row in worked["rows"]:
                    first.setdefault(row["part"], row["uid"])
                self.assertTrue(first)
                for part, uid in first.items():
                    with self.subTest(as_of=as_of, minimum=minimum, part=part):
                        self.assertEqual(stock.next_expiring_lot(lots, part, as_of, minimum)["lot"]["uid"], uid)


class EmptyListTest(unittest.TestCase):
    def test_a_list_with_no_lot_is_still_one_candidate_with_the_total_row_only_and_no_used(self):
        found = plugins.detect([ITEM], tables(), context("2026-12-11", "60"), None)
        self.assertEqual([each["uid"] for each in found], [UID])
        detail = json.loads(found[0]["fields"]["detail"])
        self.assertEqual(detail["params"]["lots"]["count"], 0)
        self.assertEqual(detail["params"]["units"]["count"], 0)
        self.assertEqual(detail["params"]["value"], {"money": "0.00"})
        self.assertNotIn("used", detail["params"])
        rows = candidate("2026-12-11", "60")["rows"]["rows"]
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0]["kind"], "total")
        worked = job.figures(tables(), context("2026-12-11", "60"))
        self.assertEqual((worked["pack-first-list.lots"], worked["pack-first-list.used"], worked["pack-first-list.order"]), (0, 0, ""))


class NoFloatTest(unittest.TestCase):
    def test_no_float_is_anywhere_in_the_candidate_or_the_figures(self):
        for as_of in DATES:
            for minimum in ("21", "14", "60"):
                with self.subTest(as_of=as_of, minimum=minimum):
                    for value in walk(job.detect(tables(), context(as_of, minimum), None)):
                        self.assertNotIsInstance(value, float)
                    for value in job.figures(tables(), context(as_of, minimum)).values():
                        self.assertNotIsInstance(value, float)


class RefusalTest(unittest.TestCase):
    def test_a_minimum_days_that_is_not_a_whole_number_raises_naming_the_setting(self):
        for bad in ("abc", "2.5", "", "-1", "1e1"):
            with self.subTest(bad=bad):
                with self.assertRaises(ValueError) as caught:
                    job.detect(tables(), context("2026-12-11", bad), None)
                self.assertIn("minimum-days", str(caught.exception))
                with self.assertRaises(plugins.PluginError) as plugin:
                    plugins.detect([ITEM], tables(), context("2026-12-11", bad), None)
                self.assertIn("minimum-days", str(plugin.exception))
                with self.assertRaises(plugins.PluginError):
                    plugins.figures([ITEM], tables(), context("2026-12-11", bad))

    def test_a_listed_lot_with_a_fraction_of_a_unit_raises_naming_the_lot(self):
        first = job.listed(tables(), "2026-12-11", horizon(), 21)["rows"][0]["uid"]
        changed = dict(tables())
        changed[stock.INVENTORY] = [dict(row, Quantity="10.5") if row["id"] == first else row for row in tables()[stock.INVENTORY]]
        with self.assertRaises(ValueError) as caught:
            job.detect(changed, context("2026-12-11"), None)
        self.assertIn(first, str(caught.exception))

    def test_a_bad_price_of_a_part_that_is_not_listed_does_not_stop_the_list_and_one_of_a_listed_part_raises_naming_it(self):
        worked = job.listed(tables(), "2026-12-11", horizon(), 21)
        listed_parts = {row["part"] for row in worked["rows"]}
        other = sorted({row["ProductId"] for row in tables()[stock.INVENTORY]} - listed_parts)[0]
        line = {"ID": "zz-line", "OrderId": "zz", "ProductId": other, "Quantity": "5", "Value": "", "Status": "open"}
        extra = dict(tables(), **{stock.ORDER_LINES: tables()[stock.ORDER_LINES] + [line]})
        self.assertEqual(job.listed(extra, "2026-12-11", horizon(), 21), worked)
        part = sorted(listed_parts)[0]
        bad = dict(tables(), **{stock.ORDER_LINES: tables()[stock.ORDER_LINES] + [dict(line, ProductId=part)]})
        with self.assertRaises(ValueError) as caught:
            job.listed(bad, "2026-12-11", horizon(), 21)
        self.assertIn("zz-line", str(caught.exception))

    def test_a_horizon_before_the_as_of_date_raises(self):
        with self.assertRaises(ValueError):
            job.detect(tables(), dict(context("2026-12-11"), horizon="2026-12-01"), None)


if __name__ == "__main__":
    unittest.main()
