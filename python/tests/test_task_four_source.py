"""Tier 1: the source of Story 8.4's task 4 against the story's fixed rules, read from the files (no instance is needed): exactly the
five warehouse declarations declare Task 4, the expired stock KPI makes one row of its lots and units, the revenue KPI makes only its
total row, and the seven catalog entries of the task check and of its guide step say what the story fixes."""
import os
import re
import unittest

from tests import dataset_cache
from tests.test_sales_kpi_sources import parameter, source, warehouse_entries

SRC = os.path.join(dataset_cache.ROOT, "src", "OcuDocket")
WAREHOUSE = ("ExpiringStockKpi", "ExpiredStockKpi", "LateSalesOrdersKpi", "OverdueShipmentsKpi", "RevenueByBasketKpi")
WORDS = {
    "warehouse.task.title": "Task 4: Warehouse dashboard",
    "warehouse.task.asks": "The contest asks for the warehouse KPIs, each defined over a cube, and a dashboard over the same cubes.",
    "warehouse.task.dashboard": 'Open the dashboard "{name}"',
    "warehouse.task.dashboard-line": "The dashboard charts the counts and amounts behind these figures.",
    "warehouse.task.dashboard-compare": "This screen checks them against the README.",
    "warehouse.guide.label": "Warehouse dashboard",
    "warehouse.guide.next": "Check task 4: warehouse dashboard.",
}


def method(text, name):
    found = re.search(r"^ClassMethod %s\(" % name, text, re.M)
    return found is not None


class TaskFourDeclarationTest(unittest.TestCase):
    def test_exactly_the_five_warehouse_declarations_declare_task_4(self):
        named = {}
        for entry in sorted(os.listdir(os.path.join(SRC, "Ops"))):
            if entry.endswith("Kpi.cls"):
                task = parameter(source("Ops", entry[: -len(".cls")]), "Task")
                if task is not None:
                    named[entry[: -len(".cls")]] = task
        self.assertEqual(sorted(name for name, task in named.items() if task == "4"), sorted(WAREHOUSE))

    def test_expired_stock_makes_one_row_of_its_lots_and_units_and_revenue_makes_its_total_row(self):
        expired = source("Ops", "ExpiredStockKpi")
        self.assertTrue(method(expired, "CheckRows"))
        self.assertTrue(method(expired, "ExpectedOf"))
        self.assertEqual(parameter(expired, "ExpectedLotsFigure"), "stock.expired.lots")
        self.assertEqual(parameter(expired, "ExpectedFigure"), "stock.expired.units")
        revenue = source("Ops", "RevenueByBasketKpi")
        self.assertTrue(method(revenue, "CheckRows"))
        self.assertFalse(method(revenue, "ExpectedOf"))
        for name in ("ExpiringStockKpi", "LateSalesOrdersKpi", "OverdueShipmentsKpi"):
            with self.subTest(declaration=name):
                self.assertFalse(method(source("Ops", name), "CheckRows"))

    def test_the_revenue_row_is_keyed_by_the_total_and_by_no_basket(self):
        revenue = source("Ops", "RevenueByBasketKpi")
        body = revenue[revenue.index("ClassMethod CheckRows") : revenue.index("ClassMethod Answer")]
        self.assertIn('"expectedKey":(..#ExpectedFigure)', body)
        self.assertNotIn("Members(", body)
        self.assertEqual(parameter(revenue, "ExpectedFigure"), "sales.revenue.ordered")


class TaskFourCatalogTest(unittest.TestCase):
    def test_the_seven_entries_of_the_task_check_and_its_step_say_what_the_story_fixes(self):
        entries = warehouse_entries()
        for key, words in WORDS.items():
            with self.subTest(key=key):
                self.assertIn(key, entries)
                entry = entries[key]
                self.assertEqual(entry["text"] if isinstance(entry, dict) else entry, words)

    def test_each_entry_that_holds_the_word_dashboard_allows_it(self):
        entries = warehouse_entries()
        for key, words in WORDS.items():
            if "dashboard" not in words.lower():
                continue
            with self.subTest(key=key):
                entry = entries[key]
                self.assertTrue(isinstance(entry, dict) and entry.get("allow") == ["dashboard"])


if __name__ == "__main__":
    unittest.main()
