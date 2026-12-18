"""Tier 1: the job chase-overdue-shipments (ocudocket.jobs.chase_overdue_shipments) over the supplied dataset (the host cache that
`python3 -I ci/dataset.py fetch` fills), through both readers. Every figure is read from expected/ at run time (or worked from the
engine in the test) and none is stated here. The tests cover the scan (step 3 only, a plan), the candidate of each date (its
shipments, units, value, order, first rows and their short parts), the job's totals against the step 1 engine's overdue figures
(one quantity), the arrival cell, the figures through the install's comparison, every row of the edge-case matrix (one chased, all
chased, none overdue, the instance reader, an unpriced part, an engine refusal), the plan of the Confirm (one set of the chased
time attribute to "@now" on each listed shipment and nothing else, with some shipments chased, with short today's chase applied
first and on tables the engine refuses), the stored detail (no amount, a plan, no money parameter), the absence of a float and the
catalog's keys, lengths and Confirm texts."""
import copy
import importlib
import json
import os
import subprocess
import sys
import unittest
from decimal import Decimal
from functools import lru_cache

from ocudocket import plugins
from ocudocket.engine import deliveries, stock
from ocudocket.engine import figures as engine_figures
from ocudocket.jobs import chase_overdue_shipments as job
from ocudocket.kinds import short_today, stop_buying
from ocudocket_io import csv_files, expected, manifest
from ocudocket_io import tables as tables_module
from tests import dataset_cache
from tests.fake_instance import inverted_query

ROOT = dataset_cache.ROOT
EXPECTED = os.path.join(ROOT, "expected")
DATES = ("2026-12-11", "2026-12-14")
ITEM = {"group": "jobs", "id": "chase-overdue-shipments", "step": "3"}
UID = "chase-overdue-shipments__all"
SHIPMENTS = deliveries.SHIPMENTS
OVERDUE_CELL = {"key": "chase-overdue-shipments.row.overdue"}
MARK = "2026-12-12T09:30:00Z"
CLASS = os.path.join(ROOT, "src", "OcuDocket", "Text", "ChaseOverdueShipments.cls")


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


def engine_of(as_of):
    return expected.read(EXPECTED, "supplied", as_of, [engine_figures.OWNER])[0]["figures"]


def detect(data, as_of):
    return job.detect(data, context(as_of), None)


def candidate(as_of, data=None):
    """The one candidate of the plug-in, as plugins.candidate checks it, over the tables given (default: the supplied dataset)."""
    return plugins.candidate(ITEM, data or tables(), context(as_of), None, job.SUBJECT)


def listed_uids(as_of, data=None):
    return [row["uid"] for row in deliveries.overdue_shipments(deliveries.supply_shipments(data or tables()), as_of, deliveries.longest_delivery_days(deliveries.supply_shipments(data or tables())))]


def chased(data, uids):
    """A copy of the tables in which the shipments of uids carry a ChasedTime."""
    found = copy.deepcopy(data)
    for row in found[SHIPMENTS]:
        if row["ID"] in uids:
            row["ChasedTime"] = MARK
    return found


def walk(value):
    yield value
    if isinstance(value, dict):
        for each in value.values():
            yield from walk(each)
    elif isinstance(value, list):
        for each in value:
            yield from walk(each)


def names():
    return stop_buying._names(tables(), stop_buying.PRODUCT)


class ScanTest(unittest.TestCase):
    def test_the_scan_lists_the_job_at_step_3_only_and_the_module_has_a_plan(self):
        self.assertIn(ITEM, plugins.scan(["3"]))
        for step in (["0"], ["1"], ["2a"], ["0", "1", "2a"]):
            with self.subTest(steps=step):
                self.assertNotIn(job.KIND, [item["id"] for item in plugins.scan(step)])
        module = importlib.import_module("ocudocket.jobs.chase_overdue_shipments")
        self.assertTrue(callable(module.plan))
        self.assertEqual((module.KIND, module.STEP, module.SUBJECT), ("chase-overdue-shipments", "3", "all"))
        self.assertTrue(callable(module.figures))


class ListTest(unittest.TestCase):
    def test_each_date_gives_one_job_whose_figures_are_the_expected_file(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                want = figures(as_of)
                found = plugins.detect([ITEM], tables(), context(as_of), None)
                self.assertEqual([each["uid"] for each in found], [UID])
                self.assertEqual((found[0]["kind"], found[0]["group"], found[0]["subject"]), (job.KIND, "jobs", job.SUBJECT))
                [given] = detect(tables(), as_of)
                params = given["params"]
                self.assertEqual(params["shipments"], {"count": want["listed.shipments"], "unit": job.SHIPMENT})
                self.assertEqual(params["units"], {"count": want["listed.units"], "unit": job.UNIT})
                self.assertEqual(params["value"], {"money": want["listed.value"]})
                self.assertEqual(params["chased"], {"count": want["listed.shipments"], "unit": job.CHASED})
                self.assertEqual(sorted(params), ["chased", "shipments", "units", "value"])
                self.assertIsNone(given["amount"])
                self.assertEqual(given["facts"], [])
                self.assertEqual(job.figures(tables(), context(as_of)), want)

    def test_the_rows_are_the_shipments_with_the_total_row_first_and_the_main_number_at_the_value(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                want = figures(as_of)
                rows = candidate(as_of)["rows"]
                self.assertEqual(rows["columns"], job.COLUMNS)
                self.assertEqual(rows["main"], 5)
                self.assertEqual(rows["columns"][rows["main"]], "chase-overdue-shipments.col.value")
                total, body = rows["rows"][0], rows["rows"][1:]
                self.assertEqual(total["kind"], "total")
                self.assertEqual(
                    total["cells"],
                    [
                        {"count": want["listed.shipments"], "unit": job.SHIPMENT},
                        {"text": ""},
                        {"text": ""},
                        {"text": ""},
                        {"count": want["listed.units"], "unit": job.UNIT},
                        {"money": want["listed.value"]},
                        {"text": ""},
                        {"text": ""},
                    ],
                )
                self.assertEqual(len(body), want["listed.shipments"])
                self.assertEqual({row["kind"] for row in body}, {"row"})
                self.assertEqual(sum(row["cells"][4]["count"] for row in body), want["listed.units"])
                self.assertEqual(sum(Decimal(row["cells"][5]["money"]) for row in body), Decimal(want["listed.value"]))

    def test_the_rows_follow_the_listed_order_flagged_first_then_by_ship_date_and_uid(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                want = figures(as_of)
                order = want["listed.order"].split()
                self.assertEqual(len(order), want["listed.shipments"])
                self.assertEqual(sorted(order), sorted(listed_uids(as_of)))
                shipments = {one["uid"]: one for one in deliveries.supply_shipments(tables())}
                flagged = want["first.shipments"]
                for group in (order[:flagged], order[flagged:]):
                    keys = [(shipments[uid]["shipped"], uid) for uid in group]
                    self.assertEqual(keys, sorted(keys))
                body = candidate(as_of)["rows"]["rows"][1:]
                self.assertEqual([row["cells"][1]["text"] != "" for row in body], [True] * flagged + [False] * (len(body) - flagged))

    def test_the_first_rows_name_the_short_part_and_its_units_on_the_shipment_as_the_engine_works_them(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                want = figures(as_of)
                order = want["listed.order"].split()[: want["first.shipments"]]
                parts, units = want["first.parts"].split(), want["first.units"].split()
                self.assertEqual((len(order), len(parts), len(units)), (want["first.shipments"],) * 3)
                shipments = {one["uid"]: one for one in deliveries.supply_shipments(tables())}
                body = candidate(as_of)["rows"]["rows"][1:]
                for place, uid in enumerate(order):
                    on = sum((line["units"] for line in shipments[uid]["lines"] if line["part"] == parts[place]), Decimal(0))
                    self.assertEqual(str(on), units[place])
                    self.assertEqual(body[place]["cells"][1], {"text": names()[parts[place]]})

    def test_the_short_part_units_cell_is_the_flagged_parts_units_on_the_shipment_and_empty_without_one(self):
        shipments = {one["uid"]: one for one in deliveries.supply_shipments(tables())}
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                want = figures(as_of)
                order = want["listed.order"].split()
                flagged = want["first.shipments"]
                parts = want["first.parts"].split()
                body = candidate(as_of)["rows"]["rows"][1:]
                self.assertEqual(candidate(as_of)["rows"]["columns"][2], job.KIND + ".col.short-units")
                self.assertEqual(candidate(as_of)["rows"]["columns"][1], job.KIND + ".col.short-part")
                for place, (uid, row) in enumerate(zip(order, body)):
                    if place < flagged:
                        on = sum((line["units"] for line in shipments[uid]["lines"] if line["part"] == parts[place]), Decimal(0))
                        self.assertEqual(row["cells"][2], {"count": stop_buying._whole(on), "unit": job.UNIT}, uid)
                        self.assertEqual(str(row["cells"][2]["count"]), want["first.units"].split()[place], uid)
                    else:
                        self.assertEqual(row["cells"][2], {"text": ""}, uid)

    def test_the_totals_equal_the_step_1_engines_overdue_figures_on_the_fresh_dataset(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                engine, want = engine_of(as_of), figures(as_of)
                self.assertEqual(want["listed.shipments"], engine["shipments.overdue.shipments"])
                self.assertEqual(want["listed.units"], engine["shipments.overdue.units"])
                self.assertEqual(want["listed.value"], engine["shipments.overdue.value"])

    def test_the_column_keys_are_in_the_order_of_the_cells(self):
        names = ("supplier", "short-part", "short-units", "parts", "units", "value", "days", "arrival")
        self.assertEqual(job.COLUMNS, [job.KIND + ".col." + name for name in names])

    def test_every_arrival_cell_is_the_key_of_the_fixed_words_and_every_row_has_the_eight_cells(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                body = candidate(as_of)["rows"]["rows"][1:]
                longest = deliveries.longest_delivery_days(deliveries.supply_shipments(tables()))
                for row in body:
                    self.assertEqual(len(row["cells"]), len(job.COLUMNS))
                    self.assertEqual(row["cells"][7], OVERDUE_CELL)
                    self.assertEqual(set(row["cells"][6]), {"number"})
                    self.assertGreaterEqual(row["cells"][6]["number"], longest)

    def test_the_supplier_and_the_part_count_of_a_row_are_the_shipments_own(self):
        shipments = {one["uid"]: one for one in deliveries.supply_shipments(tables())}
        suppliers = stop_buying._names(tables(), stop_buying.SUPPLIER)
        order = figures("2026-12-11")["listed.order"].split()
        body = candidate("2026-12-11")["rows"]["rows"][1:]
        for uid, row in zip(order, body):
            self.assertEqual(row["cells"][0], {"text": suppliers[shipments[uid]["supplier"]]})
            self.assertEqual(row["cells"][3], {"count": len({line["part"] for line in shipments[uid]["lines"]}), "unit": job.PART})
            self.assertEqual(row["cells"][4]["count"], stop_buying._whole(sum(line["units"] for line in shipments[uid]["lines"])))


class RowFiguresTest(unittest.TestCase):
    """Each row's own units, value and days on the way are the engine's for that shipment, not only their sums."""

    def test_each_rows_units_value_and_days_are_the_engines_for_its_own_shipment(self):
        shipments = {one["uid"]: one for one in deliveries.supply_shipments(tables())}
        prices = stock.unit_prices(tables())
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                order = figures(as_of)["listed.order"].split()
                body = candidate(as_of)["rows"]["rows"][1:]
                self.assertEqual(len(body), len(order))
                for uid, row in zip(order, body):
                    own = deliveries.shipment_totals([shipments[uid]], prices)
                    days = deliveries.overdue_shipments([shipments[uid]], as_of, deliveries.longest_delivery_days(shipments.values()))[0]["daysOnTheWay"]
                    self.assertEqual(row["cells"][4], {"count": stop_buying._whole(own["units"]), "unit": job.UNIT}, uid)
                    self.assertEqual(row["cells"][5], {"money": stop_buying._money(own["value"])}, uid)
                    self.assertEqual(row["cells"][6], {"number": days}, uid)


class FiguresTest(unittest.TestCase):
    def test_the_figures_of_both_dates_equal_the_expected_files_through_the_mapped_product_shape(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                item = [ITEM]
                result = expected.compare_steps(EXPECTED, dataset_cache.SUPPLIED, "supplied", as_of, item, [], context(as_of), inverted_query(tables()))
                self.assertIsNone(result["difference"])
                names_compared = [each["figure"] for each in result["compared"]]
                self.assertEqual(names_compared, [job.KIND + "/" + name for name in figures(as_of)])
                self.assertEqual(len(names_compared), 7)

    def test_the_two_readers_give_the_same_candidate_and_figures(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                read = tables_module.read(manifest.load(dataset_cache.SUPPLIED), inverted_query(tables()))
                self.assertEqual(detect(tables(), as_of), detect(read, as_of))
                self.assertEqual(job.figures(read, context(as_of)), figures(as_of))


class EdgeCaseTest(unittest.TestCase):
    def test_one_chased_shipment_is_gone_and_the_totals_drop_by_its_own(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                want = figures(as_of)
                uid = want["listed.order"].split()[-1]
                shipment = {one["uid"]: one for one in deliveries.supply_shipments(tables())}[uid]
                prices = stock.unit_prices(tables())
                own = deliveries.shipment_totals([shipment], prices)
                found = job.figures(chased(tables(), {uid}), context(as_of))
                self.assertNotIn(uid, found["listed.order"].split())
                self.assertEqual(found["listed.shipments"], want["listed.shipments"] - 1)
                self.assertEqual(found["listed.units"], want["listed.units"] - stop_buying._whole(own["units"]))
                self.assertEqual(Decimal(found["listed.value"]), Decimal(want["listed.value"]) - own["value"])
                [given] = detect(chased(tables(), {uid}), as_of)
                self.assertEqual(len(given["rows"]["rows"]), want["listed.shipments"])

    def test_a_chased_flagged_shipment_leaves_the_first_rows(self):
        want = figures("2026-12-11")
        uid = want["listed.order"].split()[0]
        found = job.figures(chased(tables(), {uid}), context("2026-12-11"))
        self.assertEqual(found["first.shipments"], want["first.shipments"] - 1)
        self.assertEqual(found["first.parts"], " ".join(want["first.parts"].split()[1:]))

    def test_every_overdue_shipment_chased_returns_no_job(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                every = chased(tables(), set(figures(as_of)["listed.order"].split()))
                self.assertEqual(detect(every, as_of), [])
                self.assertEqual(plugins.detect([ITEM], every, context(as_of), None), [])
                self.assertEqual(job.figures(every, context(as_of))["listed.shipments"], 0)

    def test_an_empty_chased_time_is_not_a_mark(self):
        data = copy.deepcopy(tables())
        for row in data[SHIPMENTS]:
            row["ChasedTime"] = ""
        self.assertEqual(job.figures(data, context("2026-12-11")), figures("2026-12-11"))

    def test_no_delivery_on_record_or_a_date_before_every_mark_returns_no_job(self):
        none_delivered = copy.deepcopy(tables())
        for row in none_delivered[SHIPMENTS]:
            row["DeliveryDate"] = ""
        self.assertIsNone(deliveries.longest_delivery_days(deliveries.supply_shipments(none_delivered)))
        self.assertEqual(detect(none_delivered, "2026-12-11"), [])
        earliest = min(one["shipped"] for one in deliveries.supply_shipments(tables()))
        self.assertEqual(detect(tables(), earliest), [])

    def test_the_instance_reader_with_a_null_mark_gives_the_csv_reader_candidate_and_a_set_mark_removes_the_shipment(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                uid = figures(as_of)["listed.order"].split()[0]

                def mark(table, rows):
                    if table == SHIPMENTS:
                        for row in rows:
                            if row["uid"] == uid:
                                row["ocuChasedTime"] = MARK

                read = tables_module.read(manifest.load(dataset_cache.SUPPLIED), inverted_query(tables()))
                self.assertEqual(detect(read, as_of), detect(tables(), as_of))
                marked = tables_module.read(manifest.load(dataset_cache.SUPPLIED), inverted_query(tables(), change=mark))
                self.assertEqual(job.figures(marked, context(as_of)), job.figures(chased(tables(), {uid}), context(as_of)))
                result = expected.compare_steps(EXPECTED, dataset_cache.SUPPLIED, "supplied", as_of, [ITEM], [], context(as_of), inverted_query(tables(), change=mark))
                self.assertIsNotNone(result["difference"])

    def test_a_part_at_a_second_price_does_not_raise_and_the_job_is_still_listed(self):
        data = copy.deepcopy(tables())
        line = dict(data["SC_Data.PurchaseOrderLine"][0])
        line["ID"] = "zz-second-price"
        line["Quantity"] = "1"
        line["Value"] = str(Decimal(line["Value"]) * 3 + 1)
        data["SC_Data.PurchaseOrderLine"].append(line)
        self.assertTrue(plugins.unpriced(data))
        found = plugins.detect([ITEM], data, context("2026-12-11"), None)
        self.assertEqual([each["uid"] for each in found], [UID])
        self.assertEqual(plugins.candidate(ITEM, data, context("2026-12-11"), None, job.SUBJECT)["subject"], job.SUBJECT)

    def test_an_engine_refusal_lists_no_job_and_figures_raises(self):
        data = copy.deepcopy(tables())
        data[SHIPMENTS][0]["ShipDate"] = ""
        self.assertEqual(detect(data, "2026-12-11"), [])
        self.assertEqual(plugins.detect([ITEM], data, context("2026-12-11"), None), [])
        with self.assertRaises(ValueError):
            job.figures(data, context("2026-12-11"))

    def test_a_minimum_days_that_is_not_a_whole_number_lists_no_job_and_figures_raises(self):
        bad = context("2026-12-11", "abc")
        self.assertEqual(job.detect(tables(), bad, None), [])
        with self.assertRaises(ValueError):
            job.figures(tables(), bad)


def plan_of(data, as_of):
    """The Confirm's plan over the tables, as the plug-in layer gives it: the candidate detect lists, then plugins.plan."""
    [found] = plugins.detect([ITEM], data, context(as_of), None)
    return plugins.plan(ITEM, data, context(as_of), found)


def sets_of(uids):
    return [{"op": "set", "object": "SupplyShipment", "uid": uid, "values": {"ocuChasedTime": "@now"}} for uid in uids]


class PlanTest(unittest.TestCase):
    def test_each_date_sets_the_chased_time_to_now_on_every_listed_shipment_in_row_order_and_nothing_else(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                order = figures(as_of)["listed.order"].split()
                self.assertEqual(len(order), figures(as_of)["listed.shipments"])
                found = plan_of(tables(), as_of)
                self.assertEqual(found, {"operations": sets_of(order), "logRecord": None})
                [given] = plugins.detect([ITEM], tables(), context(as_of), None)
                self.assertEqual(job.plan(tables(), context(as_of), given, None), found)
                self.assertEqual({tuple(each["values"].items()) for each in found["operations"]}, {(("ocuChasedTime", "@now"),)})

    def test_a_chased_shipment_is_left_out_of_the_plan(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                order = figures(as_of)["listed.order"].split()
                marked = {order[0], order[-1]}
                found = plan_of(chased(tables(), marked), as_of)
                self.assertEqual(found["operations"], sets_of([uid for uid in order if uid not in marked]))
                self.assertIsNone(found["logRecord"])

    def test_the_instance_reader_gives_the_same_plan_and_a_set_mark_leaves_the_shipment_out(self):
        as_of = DATES[0]
        order = figures(as_of)["listed.order"].split()
        manifest_of = manifest.load(dataset_cache.SUPPLIED)
        read = tables_module.read(manifest_of, inverted_query(tables()))
        self.assertEqual(plan_of(read, as_of), plan_of(tables(), as_of))

        def mark(table, rows):
            if table == SHIPMENTS:
                for row in rows:
                    if row["uid"] == order[0]:
                        row["ocuChasedTime"] = MARK

        marked = tables_module.read(manifest_of, inverted_query(tables(), change=mark))
        self.assertEqual(plan_of(marked, as_of)["operations"], sets_of(order[1:]))

    def test_with_every_listed_shipment_chased_the_plan_holds_no_operation(self):
        as_of = DATES[0]
        every = chased(tables(), set(figures(as_of)["listed.order"].split()))
        self.assertEqual(job.plan(every, context(as_of), {"uid": UID}, None), {"operations": [], "logRecord": None})

    def test_tables_the_engine_refuses_raise_in_plan_and_the_job_is_not_listed(self):
        data = copy.deepcopy(tables())
        data[SHIPMENTS][0]["ShipDate"] = ""
        as_of = DATES[0]
        self.assertEqual(detect(data, as_of), [])
        with self.assertRaises(ValueError):
            job.plan(data, context(as_of), {"uid": UID}, None)
        [given] = plugins.detect([ITEM], tables(), context(as_of), None)
        with self.assertRaises(plugins.PluginError):
            plugins.plan(ITEM, data, context(as_of), given)

    def test_short_today_approved_first_chases_one_listed_shipment_and_the_job_lists_the_rest(self):
        as_of = DATES[0]
        want = figures(as_of)
        order = want["listed.order"].split()
        short_part = want["first.parts"].split()[0]
        listed = [each for each in plugins.scan(["0", "1", "2a", "3"]) if each["id"] == short_today.KIND]
        [today_item] = [each for each in plugins.detect(listed, tables(), context(as_of), None) if each["subject"] == short_part]
        today_plan = plugins.plan(listed[0], tables(), context(as_of), today_item, short_today.BY_REVENUE)
        short_uids = [each["uid"] for each in today_plan["operations"]]
        both = [uid for uid in order if uid in short_uids]
        self.assertEqual(len(both), 1)
        [taken] = both
        shipments = {one["uid"]: one for one in deliveries.supply_shipments(tables())}
        on_it = sum((line["units"] for line in shipments[taken]["lines"] if line["part"] == short_part), Decimal(0))
        self.assertEqual(str(on_it), want["first.units"].split()[0])
        self.assertEqual(taken, order[0])
        after = chased(tables(), set(short_uids))
        self.assertEqual(job.figures(after, context(as_of))["listed.shipments"], want["listed.shipments"] - 1)
        self.assertEqual(job.figures(after, context(as_of))["listed.order"].split(), [uid for uid in order if uid != taken])
        removed = deliveries.shipment_totals([shipments[taken]], stock.unit_prices(tables()))
        self.assertEqual(job.figures(after, context(as_of))["listed.units"], want["listed.units"] - stop_buying._whole(removed["units"]))
        self.assertEqual(Decimal(job.figures(after, context(as_of))["listed.value"]), Decimal(want["listed.value"]) - Decimal(removed["value"]).quantize(Decimal("0.01")))
        self.assertEqual(plan_of(after, as_of)["operations"], sets_of([uid for uid in order if uid != taken]))
        self.assertNotIn(taken, [row["uid"] for row in plan_of(after, as_of)["operations"]])
        rows = candidate(as_of, after)["rows"]["rows"]
        self.assertEqual(len(rows), want["listed.shipments"])


class ChasedTimesTest(unittest.TestCase):
    def test_the_reader_gives_each_marked_shipments_time_and_leaves_out_an_empty_one(self):
        order = figures(DATES[0])["listed.order"].split()
        data = chased(tables(), {order[0]})
        data[SHIPMENTS][-1]["ChasedTime"] = ""
        self.assertEqual(job.chased_times(data), {order[0]: MARK})
        self.assertEqual(job.chased_times(tables()), {})

    def test_a_mark_that_is_not_an_instant_still_counts_as_chased_and_the_shipment_is_neither_listed_nor_planned(self):
        """Decided in-stage 5: the job treats any mark that is not empty as chased, an instant or not."""
        as_of = DATES[0]
        order = figures(as_of)["listed.order"].split()
        data = chased(tables(), {order[0]})
        for row in data[SHIPMENTS]:
            if row["ID"] == order[0]:
                row["ChasedTime"] = "2026-12-12 09:30:00"
        self.assertEqual(job.chased_times(data), {order[0]: "2026-12-12 09:30:00"})
        self.assertEqual(job.figures(data, context(as_of))["listed.order"].split(), order[1:])
        self.assertEqual(plan_of(data, as_of)["operations"], sets_of(order[1:]))


class StoredDetailTest(unittest.TestCase):
    def test_the_stored_detail_holds_no_amount_a_plan_and_its_one_money_parameter_is_the_value(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                [found] = plugins.detect([ITEM], tables(), context(as_of), None)
                detail = json.loads(found["fields"]["detail"])
                self.assertEqual(detail["group"], "jobs")
                self.assertTrue(detail["acts"])
                self.assertIsNone(detail["amount"])
                self.assertEqual(detail["facts"], [])
                self.assertEqual(detail["effect"], [])
                self.assertEqual([name for name, value in detail["params"].items() if "money" in value], ["value"])
                self.assertEqual(sorted(detail["params"]), ["chased", "shipments", "units", "value"])
                self.assertEqual(detail["params"]["chased"], {"count": detail["params"]["shipments"]["count"], "unit": job.CHASED})
                self.assertEqual(detail["params"]["value"], {"money": figures(as_of)["listed.value"]})
                self.assertNotIn("amount", detail["params"])


class NoFloatTest(unittest.TestCase):
    def test_no_float_is_anywhere_in_the_candidate_or_the_figures(self):
        for as_of in DATES:
            for minimum in ("21", "14", "60"):
                with self.subTest(as_of=as_of, minimum=minimum):
                    for value in walk(job.detect(tables(), context(as_of, minimum), None)):
                        self.assertNotIsInstance(value, float)
                    for value in job.figures(tables(), context(as_of, minimum)).values():
                        self.assertNotIsInstance(value, float)


class CatalogTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        done = subprocess.run([sys.executable, "-I", os.path.join(ROOT, "ci", "catalogs.py"), "dump", ROOT], capture_output=True, text=True, check=False)
        assert done.returncode == 0, done.stderr
        cls.entries = {key: text for key, text in json.loads(done.stdout).items() if key.startswith(job.KIND + ".")}

    def test_every_key_the_item_and_its_rows_use_is_in_the_catalog(self):
        item = candidate("2026-12-11")
        used = {job.KIND + ".job.title", job.KIND + ".job.figures", job.KIND + ".rows.label", job.KIND + ".rows.hide"}
        used.update(job.KIND + ".job." + part for part in ("agree", "progress", "confirmed", "result"))
        used.update(item["rows"]["columns"])
        values = list(item["params"].values())
        for row in item["rows"]["rows"]:
            values.extend(row["cells"])
        for value in values:
            if "unit" in value:
                used.update((value["unit"] + ".one", value["unit"] + ".many"))
            if "key" in value:
                used.add(value["key"])
        self.assertEqual(used - set(self.entries), set())
        issue = {job.KIND + ".issue." + part for part in ("name", "counted", "text")}
        self.assertEqual(issue - set(self.entries), set())
        self.assertEqual(set(self.entries) - used - issue, set())

    def test_the_figures_line_names_the_shipments_units_and_value_and_not_the_chased_count(self):
        item = candidate("2026-12-11")
        text = self.entries[job.KIND + ".job.figures"]
        for name in ("shipments", "units", "value"):
            self.assertIn("{" + name + "}", text)
        self.assertEqual(set(item["params"]), {"shipments", "units", "value", "chased"})
        self.assertNotIn("{chased}", text)
        self.assertEqual(text, "{shipments} \u00b7 {units} \u00b7 {value}")

    def test_the_issue_texts_fit_the_product_fields_and_the_catalog_check_passes(self):
        self.assertLessEqual(len(self.entries[job.KIND + ".issue.name"]), 128)
        self.assertLessEqual(len(self.entries[job.KIND + ".issue.counted"]), 128)
        self.assertLessEqual(len(self.entries[job.KIND + ".issue.text"]), 512)
        done = subprocess.run([sys.executable, "-I", os.path.join(ROOT, "ci", "catalogs.py"), "check", ROOT], capture_output=True, text=True, check=False)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)

    def test_the_two_fixed_texts_are_word_for_word(self):
        self.assertEqual(self.entries[job.KIND + ".job.title"], "Chase overdue shipments")
        self.assertEqual(self.entries[OVERDUE_CELL["key"]], "At least as long as the longest delivery on record")

    def test_the_confirm_texts_render_the_fixed_progress_confirmed_and_notice_words(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                count = figures(as_of)["listed.shipments"]
                [given] = detect(tables(), as_of)
                self.assertEqual(count, given["params"]["chased"]["count"])
                shipments = "%d %s" % (count, self.entries[job.KIND + ".shipment.many"])
                chased_words = "%d %s" % (count, self.entries[job.KIND + ".chased.many"])
                progress = self.entries[job.KIND + ".job.progress"].replace("{shipments}", shipments)
                self.assertEqual(progress, "Marking %d shipments as chased\u2026" % count)
                confirmed = self.entries[job.KIND + ".job.confirmed"].replace("{shipments}", shipments)
                self.assertEqual(confirmed, "Confirmed: %d shipments" % count)
                result = self.entries[job.KIND + ".job.result"].replace("{chased}", chased_words)
                self.assertEqual("Done. " + result, 'Done. You confirmed "Chase overdue shipments". %d shipments are marked as chased.' % count)

    def test_the_one_shipment_sentence_agrees_with_its_count(self):
        result = self.entries[job.KIND + ".job.result"].replace("{chased}", "1 " + self.entries[job.KIND + ".chased.one"])
        self.assertEqual(result, 'You confirmed "Chase overdue shipments". 1 shipment is marked as chased.')
        self.assertIn("{shipments}", self.entries[job.KIND + ".job.agree"])

    def test_a_job_that_lists_one_shipment_renders_the_notice_with_the_singular_verb_through_the_items_own_chased_count(self):
        """U-232: with one listed shipment the item's own count (chased, unit chased) is 1; applying here the rule of
        OcuDocket.Text.Formatter.Count (a count of 1 is "1 " and the unit's .one words, which Shape.CountText gives it), the screen's
        "Done." plus the served sentence reads exactly "1 shipment is marked as chased." The tier 2 and tier 3 tests serve the plural."""
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                order = figures(as_of)["listed.order"].split()
                [given] = detect(chased(tables(), set(order[1:])), as_of)
                self.assertEqual((given["params"]["shipments"]["count"], given["params"]["chased"]), (1, {"count": 1, "unit": job.CHASED}))
                unit = given["params"]["chased"]["unit"]
                words = self.entries[unit + (".one" if given["params"]["chased"]["count"] == 1 else ".many")]
                result = self.entries[job.KIND + ".job.result"].replace("{chased}", "1 " + words)
                self.assertEqual("Done. " + result, 'Done. You confirmed "Chase overdue shipments". 1 shipment is marked as chased.')
                self.assertTrue(result.endswith(" 1 shipment is marked as chased."), result)

    def test_the_catalog_names_the_job_and_the_step(self):
        with open(CLASS, encoding="utf-8") as handle:
            text = handle.read()
        self.assertIn('Parameter Prefix = "chase-overdue-shipments";', text)
        self.assertIn('Parameter Step = "3";', text)


if __name__ == "__main__":
    unittest.main()
