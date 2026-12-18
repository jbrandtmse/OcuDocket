"""Tier 1: the job remove-expired-stock (step 2a) over the supplied dataset (the host cache that `python3 -I ci/dataset.py fetch`
fills), through both readers. Every figure is read from expected/remove-expired-stock.json and is never written here. The job lists
the expired lots in stock, the packaging lot left out last and outside the total; plan sets the quantity of each other expired lot to
0; a lot that expires on the as-of date is not listed; after a confirm the job is still returned with 0 lots; the README part's
figures match expected/ with step 2a on."""
import copy
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from datetime import date, timedelta
from decimal import Decimal

from ocudocket import items, plugins
from ocudocket.jobs import remove_expired_stock as job
from ocudocket_io import csv_files, expected, manifest, recompute
from ocudocket_io import tables as tables_module
from tests import dataset_cache
from tests.fake_instance import inverted_query

ROOT = dataset_cache.ROOT
EXPECTED = os.path.join(ROOT, "expected")
PART_FILE = os.path.join(ROOT, "docs", "details", "37-remove-expired-stock.md")
OWNER = "remove-expired-stock"
DATES = ("2026-12-11", "2026-12-14")
STEPS = ["0", "2a"]
INVENTORY = "SC_Data.ProductInventory"
PRODUCT = "SC_Data.Product"


def read_tables():
    return csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())


def figures_of(as_of):
    return expected.read(EXPECTED, "supplied", as_of, [OWNER])[0]["figures"]


def context_of(as_of):
    return {"asOf": as_of, "horizon": manifest.load(dataset_cache.SUPPLIED)["horizon"]}


def listed():
    """The scan at steps 0 and 2a, this job only: other step 2a plug-ins and their expected files stay out of these tests."""
    return [item for item in plugins.scan(STEPS) if item["id"] == OWNER]


def detect(tables, as_of):
    found = plugins.detect(listed(), tables, context_of(as_of), None)
    return [each for each in found if each["kind"] == OWNER]


def packaging_parts(tables):
    return {row["ID"] for row in tables[PRODUCT] if row["Category"] == job.PACKAGING}


def money_of(cell):
    return cell["money"]


class RemoveExpiredStockTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tables = read_tables()

    def candidate(self, tables=None, as_of="2026-12-11"):
        return job.detect(tables or self.tables, context_of(as_of), None)

    def test_the_scan_lists_the_job_at_step_2a_and_not_without_it(self):
        self.assertIn({"group": "jobs", "id": OWNER, "step": "2a"}, plugins.scan(STEPS))
        self.assertNotIn(OWNER, [item["id"] for item in plugins.scan(["0", "1"])])

    def test_the_figures_of_both_dates_equal_the_expected_files_through_the_mapped_product_shape(self):
        csv_read = self.tables
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                result = expected.compare_steps(EXPECTED, dataset_cache.SUPPLIED, "supplied", as_of, listed(), [], context_of(as_of), inverted_query(csv_read))
                self.assertIsNone(result["difference"])
                names = [item["figure"] for item in result["compared"]]
                self.assertEqual(names, [OWNER + "/" + name for name in figures_of(as_of)])
                self.assertEqual(len(names), 9)

    def test_the_item_of_the_first_date_lists_the_removed_lots_in_expiry_order_and_the_packaging_lot_last(self):
        figures = figures_of("2026-12-11")
        [candidate] = self.candidate()
        self.assertEqual(candidate["subject"], "all")
        rows = candidate["rows"]["rows"]
        self.assertEqual([row["kind"] for row in rows], ["total"] + ["row"] * figures["removed.lots"] + ["left-out"] * figures["left-out.lots"])
        self.assertEqual(len(rows), 1 + figures["listed.lots"])
        total = rows[0]["cells"]
        self.assertEqual(candidate["rows"]["main"], 3)
        self.assertEqual(money_of(total[3]), candidate["amount"])
        self.assertEqual(candidate["amount"], figures["removed.value"])
        self.assertEqual(total[0], {"count": figures["removed.lots"], "unit": job.LOT})
        self.assertEqual(total[1], {"text": ""})
        self.assertEqual(total[2], {"count": figures["removed.units"], "unit": job.UNIT})
        removed = rows[1:-1]
        expiries = [row["cells"][1]["date"] for row in removed]
        self.assertEqual(expiries, sorted(expiries))
        self.assertEqual(sum(row["cells"][2]["count"] for row in removed), figures["removed.units"])
        left = rows[-1]
        self.assertEqual(left["note"], job.NOTE)
        self.assertEqual(left["cells"][0], {"text": "Gift Basket & Wrap Set"})
        self.assertEqual(left["cells"][2], {"count": figures["left-out.units"], "unit": job.UNIT})
        self.assertEqual(money_of(left["cells"][3]), figures["left-out.value"])
        self.assertEqual({row["Name"]: row["Category"] for row in self.tables[PRODUCT]}["Gift Basket & Wrap Set"], "Packaging")
        self.assertEqual(candidate["params"]["lots"], total[0])
        self.assertEqual(candidate["params"]["units"], total[2])
        self.assertEqual(candidate["params"]["amount"], {"money": figures["removed.value"]})
        self.assertEqual(candidate["params"]["leftOut"], {"count": figures["left-out.lots"], "unit": job.LEFT})
        self.assertEqual(
            candidate["effect"],
            [{"key": job.EFFECT, "before": {"count": figures["listed.units"], "unit": job.UNIT}, "after": {"count": figures["left-out.units"], "unit": job.UNIT}}],
        )

    def test_the_item_of_the_second_date_lists_ten_lots_and_removes_nine(self):
        figures = figures_of("2026-12-14")
        [candidate] = self.candidate(as_of="2026-12-14")
        rows = candidate["rows"]["rows"]
        self.assertEqual(len(rows), 1 + figures["listed.lots"])
        self.assertEqual(rows[0]["cells"][0]["count"], figures["removed.lots"])
        self.assertEqual(candidate["amount"], figures["removed.value"])
        self.assertEqual(rows[-1]["kind"], "left-out")

    def test_the_plan_sets_each_removed_lot_to_quantity_0_and_no_left_out_lot(self):
        figures = figures_of("2026-12-11")
        [found] = detect(self.tables, "2026-12-11")
        plan = plugins.plan(listed()[0], self.tables, context_of("2026-12-11"), found)
        operations = plan["operations"]
        self.assertEqual(len(operations), figures["removed.lots"])
        for operation in operations:
            self.assertEqual({key: operation[key] for key in ("op", "object", "values")}, {"op": "set", "object": "ProductInventory", "values": {"quantity": 0}})
        planned = [operation["uid"] for operation in operations]
        self.assertEqual(len(set(planned)), len(planned))
        packaging = packaging_parts(self.tables)
        packaging_lots = {row["id"] for row in self.tables[INVENTORY] if row["ProductId"] in packaging}
        self.assertFalse(packaging_lots & set(planned))
        self.assertEqual(plan["logRecord"], {"removed": planned})
        self.assertEqual(items.check_plan(found["uid"], plan), plan)

    def test_the_plan_asked_as_confirm_asks_through_the_recompute_gives_the_same_plan(self):
        answer = recompute.plan(dataset_cache.SUPPLIED, STEPS, context_of("2026-12-11"), None, OWNER, "all", None, query=inverted_query(self.tables))
        self.assertTrue(answer["found"])
        self.assertEqual(answer["amount"], figures_of("2026-12-11")["removed.value"])
        self.assertEqual(len(answer["plan"]["operations"]), figures_of("2026-12-11")["removed.lots"])
        [found] = detect(self.tables, "2026-12-11")
        self.assertEqual(answer["plan"], plugins.plan(listed()[0], self.tables, context_of("2026-12-11"), found))

    def test_after_a_confirm_the_job_is_still_returned_with_no_lot_and_the_packaging_lot_left_out(self):
        figures = figures_of("2026-12-11")
        [found] = detect(self.tables, "2026-12-11")
        planned = {operation["uid"] for operation in plugins.plan(listed()[0], self.tables, context_of("2026-12-11"), found)["operations"]}
        after = copy.deepcopy(self.tables)
        for row in after[INVENTORY]:
            if row["id"] in planned:
                row["Quantity"] = "0"
        [candidate] = self.candidate(after)
        rows = candidate["rows"]["rows"]
        self.assertEqual([row["kind"] for row in rows], ["total", "left-out"])
        self.assertEqual(rows[0]["cells"][0], {"count": 0, "unit": job.LOT})
        self.assertEqual(rows[0]["cells"][2], {"count": 0, "unit": job.UNIT})
        self.assertEqual(candidate["amount"], "0.00")
        self.assertEqual(money_of(rows[0]["cells"][3]), "0.00")
        self.assertEqual(rows[1]["note"], job.NOTE)
        self.assertEqual(money_of(rows[1]["cells"][3]), figures["left-out.value"])
        self.assertEqual(job.figures(after, context_of("2026-12-11"))["removed.lots"], 0)
        self.assertEqual(job.plan(after, context_of("2026-12-11"), found, None), {"operations": [], "logRecord": None})

    def test_with_no_expired_lot_in_stock_there_is_no_job(self):
        emptied = copy.deepcopy(self.tables)
        for row in emptied[INVENTORY]:
            row["Quantity"] = "0"
        self.assertEqual(self.candidate(emptied), [])

    def lot_after(self, as_of):
        """A lot in stock that is not expired on as_of and is not a packaging lot."""
        packaging = packaging_parts(self.tables)
        for row in self.tables[INVENTORY]:
            if row["ProductId"] not in packaging and Decimal(row["Quantity"]) > 0 and row["ExpirationDate"][:10] > as_of:
                return row["id"]
        raise AssertionError("the dataset has no lot to move")

    def test_a_lot_that_expires_on_the_as_of_date_is_not_listed_and_one_a_day_earlier_is(self):
        as_of = "2026-12-11"
        before = figures_of(as_of)["removed.lots"]
        uid = self.lot_after(as_of)
        for expiry, lots in ((as_of, before), ((date.fromisoformat(as_of) - timedelta(days=1)).isoformat(), before + 1)):
            with self.subTest(expiry=expiry):
                moved = copy.deepcopy(self.tables)
                for row in moved[INVENTORY]:
                    if row["id"] == uid:
                        row["ExpirationDate"] = expiry + " 09:00:00"
                [candidate] = self.candidate(moved)
                self.assertEqual(candidate["rows"]["rows"][0]["cells"][0]["count"], lots)
                self.assertEqual(job.figures(moved, context_of(as_of))["removed.lots"], lots)

    def test_a_packaging_lot_is_not_left_out_when_its_part_is_not_packaging(self):
        changed = copy.deepcopy(self.tables)
        for row in changed[PRODUCT]:
            if row["Category"] == job.PACKAGING:
                row["Category"] = "Candy"
        figures = figures_of("2026-12-11")
        self.assertEqual(job.figures(changed, context_of("2026-12-11"))["removed.lots"], figures["listed.lots"])

    def test_the_left_out_count_of_the_sentence_follows_the_packaging_lots_listed(self):
        """job.sentence states params leftOut, so a second expired packaging lot, or none, changes the count it states."""
        packaging = packaging_parts(self.tables)
        twice = copy.deepcopy(self.tables)
        lot = next(row for row in twice[INVENTORY] if row["ProductId"] in packaging and Decimal(row["Quantity"]) > 0 and row["ExpirationDate"][:10] < "2026-12-11")
        twice[INVENTORY].append(dict(lot, id="zz-second-packaging-lot"))
        none = copy.deepcopy(self.tables)
        for row in none[PRODUCT]:
            if row["Category"] == job.PACKAGING:
                row["Category"] = "Candy"
        once = figures_of("2026-12-11")["left-out.lots"]
        for tables, count in ((self.tables, once), (twice, once + 1), (none, 0)):
            with self.subTest(count=count):
                [candidate] = self.candidate(tables)
                left = [row for row in candidate["rows"]["rows"] if row["kind"] == "left-out"]
                self.assertEqual(len(left), count)
                self.assertEqual(candidate["params"]["leftOut"], {"count": count, "unit": job.LEFT})

    def test_an_expired_lot_whose_quantity_has_a_fraction_lists_no_job_and_plan_and_figures_refuse(self):
        [found] = detect(self.tables, "2026-12-11")
        changed = copy.deepcopy(self.tables)
        packaging = packaging_parts(changed)
        lot = next(row for row in changed[INVENTORY] if row["ProductId"] not in packaging and Decimal(row["Quantity"]) > 0 and row["ExpirationDate"][:10] < "2026-12-11")
        lot["Quantity"] = str(Decimal(lot["Quantity"]) + Decimal("0.5"))
        self.assertEqual(self.candidate(changed), [])
        for call in (lambda: job.figures(changed, context_of("2026-12-11")), lambda: job.plan(changed, context_of("2026-12-11"), found, None)):
            with self.assertRaises(ValueError) as caught:
                call()
            self.assertIn("not a whole number", str(caught.exception))

    def test_an_order_line_with_no_price_and_a_lot_with_no_expiry_are_left_out_and_the_figures_stand(self):
        """A row the engine cannot read must not stop the recompute: the plans of other jobs create such rows."""
        changed = copy.deepcopy(self.tables)
        changed["SC_Data.PurchaseOrderLine"].append({"ID": "zz-no-price", "OrderId": "zz-po", "ProductId": changed[PRODUCT][0]["ID"], "Quantity": "", "Value": "", "Status": "open"})
        changed[INVENTORY].append({"id": "zz-no-expiry", "LocationId": "", "ProductId": changed[PRODUCT][0]["ID"], "Quantity": "4", "UoM": "", "ExpirationDate": ""})
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                self.assertEqual(job.figures(changed, context_of(as_of)), figures_of(as_of))
                self.assertEqual(job.detect(changed, context_of(as_of), None), job.detect(self.tables, context_of(as_of), None))

    def test_stock_the_engine_cannot_value_lists_no_job_and_plan_and_figures_refuse(self):
        """Two prices of one part (a plan of another kind may create an order line at another price) must not stop the recompute."""
        changed = copy.deepcopy(self.tables)
        line = dict(changed["SC_Data.PurchaseOrderLine"][0])
        line["ID"] = "zz-second-price"
        line["Quantity"] = "1"
        line["Value"] = str(Decimal(line["Value"]) * 3 + 1)
        changed["SC_Data.PurchaseOrderLine"].append(line)
        self.assertEqual(self.candidate(changed), [])
        with self.assertRaises(ValueError) as caught:
            job.figures(changed, context_of("2026-12-11"))
        self.assertIn("two prices", str(caught.exception))
        [found] = detect(self.tables, "2026-12-11")
        with self.assertRaises(ValueError):
            job.plan(changed, context_of("2026-12-11"), found, None)

    def test_the_two_readers_give_the_same_fields_and_rows(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                through_csv = detect(self.tables, as_of)
                statements = []
                read = tables_module.read(manifest.load(dataset_cache.SUPPLIED), inverted_query(self.tables, statements))
                self.assertIn("SELECT uid, name, productCategory FROM " + PRODUCT, statements)
                through_sql = detect(read, as_of)
                self.assertEqual(through_csv, through_sql)
                self.assertEqual(job.detect(self.tables, context_of(as_of), None), job.detect(read, context_of(as_of), None))
                self.assertEqual(job.figures(self.tables, context_of(as_of)), job.figures(read, context_of(as_of)))
                self.assertEqual(job.figures(read, context_of(as_of)), figures_of(as_of))

    def test_the_detail_stored_of_the_job_holds_the_removed_figures_the_left_out_count_and_the_effect(self):
        figures = figures_of("2026-12-11")
        [found] = detect(self.tables, "2026-12-11")
        detail = json.loads(found["fields"]["detail"])
        self.assertEqual(detail["group"], "jobs")
        self.assertTrue(detail["acts"])
        self.assertEqual(detail["amount"], figures["removed.value"])
        self.assertEqual(
            detail["params"],
            {
                "lots": {"count": figures["removed.lots"], "unit": job.LOT},
                "units": {"count": figures["removed.units"], "unit": job.UNIT},
                "amount": {"money": figures["removed.value"]},
                "leftOut": {"count": figures["left-out.lots"], "unit": job.LEFT},
            },
        )
        self.assertEqual(
            [(line["key"], line["before"]["count"], line["after"]["count"]) for line in detail["effect"]],
            [(job.EFFECT, figures["listed.units"], figures["left-out.units"])],
        )


def readme():
    with open(PART_FILE, encoding="utf-8") as handle:
        return handle.read()


class ReadmePartTest(unittest.TestCase):
    def test_with_step_2a_on_readme_py_reads_every_figure_marker_of_the_part_and_each_matches(self):
        with tempfile.TemporaryDirectory() as copy_folder:
            for folder in ("expected", os.path.join("python", "ocudocket"), os.path.join("python", "ocudocket_io"), os.path.join("src", "OcuDocket", "Text")):
                shutil.copytree(os.path.join(ROOT, folder), os.path.join(copy_folder, folder), ignore=shutil.ignore_patterns("__pycache__"))
            os.makedirs(os.path.join(copy_folder, "docs", "details"))
            os.makedirs(os.path.join(copy_folder, "release"))
            shutil.copy(PART_FILE, os.path.join(copy_folder, "docs", "details"))
            with open(os.path.join(copy_folder, "release", "steps"), "w", encoding="utf-8") as handle:
                handle.write("0\n2a\n")
            done = subprocess.run([sys.executable, "-I", os.path.join(ROOT, "ci", "readme.py"), "check", copy_folder], capture_output=True, text=True, check=False)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        markers = len(re.findall(r"<!-- expected: ", readme()))
        self.assertRegex(done.stdout, r"(?m)^PASS readme: %d figures and 0 definitions match .*\(0 skipped" % markers)

    def test_every_marker_of_the_part_names_this_job_and_a_figure_of_the_first_date(self):
        names = re.findall(r"<!-- expected: supplied/2026-12-11/%s/([a-z.-]+) -->" % OWNER, readme())
        self.assertEqual(len(names), len(re.findall(r"<!-- expected: ", readme())))
        self.assertEqual(set(names) - set(figures_of("2026-12-11")), set())


if __name__ == "__main__":
    unittest.main()
