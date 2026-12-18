"""Tier 1: DW-705. The dataset generator keeps the supplied dataset's catalog of baskets, recipes and suppliers: every generated basket
holds the same parts as the supplied basket of its id (the same bill of materials rows apart from the quantities), a recipe quantity
stays inside the range the supplied recipes use, and every part is bought from the same suppliers as in the supplied dataset. Orders,
stock, lots, shipments, demand, prices, quantities and dates stay the seed's. The supplied mapping is read from the cached supplied
dataset as test_order_short_parts_catalog reads it. Needs the host cache (ci/dataset.py fetch); starts no instance."""
import os
import tempfile
import unittest

from ocudocket_io import csv_files
from ocudocket_tools import generator
from tests import dataset_cache

CASES = (("1", "2026-12-11"), ("21", "2026-12-11"), ("5", "2027-03-03"), ("2", "2026-12-11"))
BOM = "SC_Data.BOM"
LINES = "SC_Data.PurchaseOrderLine"
ORDERS = "SC_Data.PurchaseOrder"


def recipes(tables):
    """{basket: {part: quantity}} of the bill of materials' rows that are not alternates."""
    found = {}
    for row in tables[BOM]:
        if row["IsAlternate"] in ("0", "", "false"):
            found.setdefault(row["ProductId"], {})[row["ItemId"]] = int(row["Quantity"])
    return found


def suppliers(tables):
    """{part: sorted suppliers} that a purchase order line of the part names through its purchase order."""
    placed = {row["ID"]: row["SupplierId"] for row in tables[ORDERS]}
    found = {}
    for row in tables[LINES]:
        found.setdefault(row["ProductId"], set()).add(placed[row["OrderId"]])
    return {part: sorted(names) for part, names in found.items()}


class Catalog(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.supplied = csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())
        cls.recipes = recipes(cls.supplied)
        cls.suppliers = suppliers(cls.supplied)
        cls.made = {}
        for seed, day in CASES:
            holder = tempfile.TemporaryDirectory()
            cls.addClassCleanup(holder.cleanup)
            folder = os.path.join(holder.name, "dataset")
            generator.main([seed, day, folder])
            cls.made[(seed, day)] = csv_files.read(folder)
        quantities = [units for recipe in cls.recipes.values() for units in recipe.values()]
        cls.low, cls.high = min(quantities), max(quantities)

    def test_the_supplied_catalog_is_what_the_test_expects(self):
        self.assertEqual(len(self.recipes), 8)
        self.assertEqual(len(self.suppliers), 16)
        self.assertEqual((self.low, self.high), (1, 4))

    def test_every_basket_holds_the_parts_of_the_supplied_basket(self):
        for case, tables in self.made.items():
            with self.subTest(case=case):
                self.assertEqual({basket: sorted(recipe) for basket, recipe in recipes(tables).items()}, {basket: sorted(recipe) for basket, recipe in self.recipes.items()})

    def test_the_bill_of_materials_has_the_supplied_rows_apart_from_the_quantities(self):
        columns = ("bomid", "ProductId", "ItemId", "ParentItemId", "UnitOfMeasure", "IsAlternate", "SubstituteFor")
        for case, tables in self.made.items():
            with self.subTest(case=case):
                self.assertEqual([[row[name] for name in columns] for row in tables[BOM]], [[row[name] for name in columns] for row in self.supplied[BOM]])

    def test_a_recipe_quantity_stays_inside_the_supplied_range(self):
        for case, tables in self.made.items():
            with self.subTest(case=case):
                outside = [(row["ProductId"], row["ItemId"], row["Quantity"]) for row in tables[BOM] if not self.low <= int(row["Quantity"]) <= self.high]
                self.assertEqual(outside, [])

    def test_every_part_is_bought_from_the_suppliers_of_the_supplied_dataset(self):
        for case, tables in self.made.items():
            with self.subTest(case=case):
                self.assertEqual(suppliers(tables), self.suppliers)


if __name__ == "__main__":
    unittest.main()
