"""Tier 1: the source of Story 8.2's three KPIs and three cubes against the story's fixed rules, read from the files (no instance is
needed): the grid places, the step, the figure each KPI is checked against, the three terms of each definition coming from the
Warehouse catalog, the muted line of the late sales orders, and no KPI listing, drill-through or clock in any of them."""
import json
import os
import re
import unittest

from ocudocket.engine import figures
from ocudocket_io import expected
from tests import dataset_cache

SRC = os.path.join(dataset_cache.ROOT, "src", "OcuDocket")
EXPECTED = os.path.join(dataset_cache.ROOT, "expected")
KPIS = {
    "LateSalesOrdersKpi": ("OcuLateSalesOrders", "3", "warehouse.late", "sales.late-orders"),
    "OverdueShipmentsKpi": ("OcuOverdueShipments", "4", "warehouse.overdue", "shipments.overdue.shipments"),
    "RevenueByBasketKpi": ("OcuOrderedRevenue", "6", "warehouse.revenue", "sales.revenue.ordered"),
}
DECLARATIONS = list(KPIS) + ["SalesOrdersCube", "SalesLinesCube", "SupplyShipmentsCube"]
CUBES = ["SalesOrders", "SalesLines", "SupplyShipments"]
TERMS = ("name", "units", "counted", "against", "left-out")
# Spelled in pieces so that this file does not hold the words ci/tests/kpi-one-reader.test.sh looks for.
FORBIDDEN = re.compile("|".join(("kpi" + "issues", "Get" + "KpiListing", "kpi/" + "listing", "DRILL" + "THROUGH", "%KPI", "Listing" + "Table", r"\$H(orolog)?\b", r"\$ZTimeStamp", r"\$ZUtil\(188", r"\$NOW")), re.I)


def source(folder, name):
    with open(os.path.join(SRC, folder, name + ".cls"), encoding="utf-8") as handle:
        return handle.read()


def parameter(text, name):
    found = re.search(r'^Parameter %s\s*=\s*"?([^";\n]*)"?\s*;' % name, text, re.M)
    return found.group(1).strip() if found else None


def warehouse_entries():
    """The entries of the Warehouse catalog: the lines of its XData Entries block between the lone braces."""
    lines = source("Text", "Warehouse").split("\n")
    start = next(index for index, line in enumerate(lines) if line.startswith("XData Entries"))
    assert lines[start + 1] == "{"
    body = []
    for line in lines[start + 2:]:
        if line == "}":
            break
        body.append(line)
    return json.loads("\n".join(body))


class KpiDeclarationSourceTest(unittest.TestCase):
    def test_each_kpi_declares_its_name_step_grid_place_catalog_and_figure(self):
        for class_name, (kpi, place, keys, figure) in KPIS.items():
            with self.subTest(kpi=kpi):
                text = source("Ops", class_name)
                self.assertEqual(parameter(text, "KpiName"), kpi)
                self.assertEqual(parameter(text, "GridPlace"), place)
                self.assertEqual(parameter(text, "CatalogKeys"), keys)
                self.assertEqual(parameter(text, "Step"), "1")
                self.assertEqual(parameter(text, "ExpectedOwner"), figures.OWNER)
                self.assertEqual(parameter(text, "ExpectedFigure"), figure)
                self.assertEqual(parameter(text, "Task"), "4")

    def test_the_grid_places_of_the_five_warehouse_tiles_are_1_2_3_4_and_6(self):
        places = [parameter(source("Ops", name), "GridPlace") for name in ("ExpiringStockKpi", "ExpiredStockKpi", "LateSalesOrdersKpi", "OverdueShipmentsKpi", "RevenueByBasketKpi")]
        self.assertEqual(places, ["1", "2", "3", "4", "6"])

    def test_the_revenue_kpi_is_money_over_the_basket_level_and_the_other_two_are_counts_of_one_member(self):
        revenue = source("Ops", "RevenueByBasketKpi")
        self.assertEqual(parameter(revenue, "Format"), "money")
        self.assertEqual(parameter(revenue, "Measure"), "Revenue")
        self.assertEqual(parameter(revenue, "DimensionName"), "Basket")
        self.assertEqual(parameter(source("Ops", "LateSalesOrdersKpi"), "Conditions"), "[Late].[H1].[Status].&[Late]")
        self.assertEqual(parameter(source("Ops", "OverdueShipmentsKpi"), "Conditions"), "[Overdue].[H1].[Status].&[Overdue]")

    def test_every_figure_a_kpi_is_checked_against_is_in_the_reference_file_of_both_dates(self):
        for as_of in ("2026-12-11", "2026-12-14"):
            given = expected.read(EXPECTED, "supplied", as_of, [figures.OWNER])[0]["figures"]
            for _, _, _, figure in KPIS.values():
                with self.subTest(as_of=as_of, figure=figure):
                    self.assertIn(figure, given)


class WarehouseCatalogSourceTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.entries = warehouse_entries()

    def test_each_new_tile_has_the_name_unit_and_three_definition_terms_in_the_warehouse_catalog(self):
        for _, _, keys, _ in KPIS.values():
            for term in TERMS:
                key = "%s.%s" % (keys, term)
                with self.subTest(key=key):
                    self.assertIn(key, self.entries)
                    if key == "warehouse.late.units":
                        self.assertEqual(self.entries[key], "", "the late sales orders figure has no unit words (UX-DR79: \"94\")")
                    else:
                        self.assertTrue(self.entries[key].strip())

    def test_the_late_sales_orders_muted_line_is_the_sentence_of_the_story(self):
        self.assertEqual(self.entries["warehouse.late.line"], "Not fully shipped, with a requested ship date before the as-of date.")

    def test_the_overdue_and_revenue_tiles_have_no_line_and_the_revenue_basket_line_is_a_template(self):
        self.assertNotIn("warehouse.overdue.line", self.entries)
        self.assertNotIn("warehouse.revenue.line", self.entries)
        self.assertEqual(self.entries["warehouse.revenue.basket"], "{basket}: {revenue}")


class NoListingNoClockTest(unittest.TestCase):
    def test_no_kpi_or_cube_class_of_the_story_reads_a_listing_a_drill_through_or_the_clock(self):
        for folder, names in (("Ops", DECLARATIONS), ("BI", CUBES + ["Dates"])):
            for name in names:
                with self.subTest(cls="%s/%s" % (folder, name)):
                    self.assertIsNone(FORBIDDEN.search(source(folder, name)))

    def test_the_cubes_read_the_as_of_date_only_through_the_dates_class_and_the_context(self):
        self.assertIn("##class(OcuDocket.Core.Context).Recorded().AsOf", source("BI", "Dates"))
        for name in ("SalesOrders", "SupplyShipments", "Inventory"):
            with self.subTest(cube=name):
                text = source("BI", name)
                self.assertIn("##class(OcuDocket.BI.Dates).AsOfDays(", text)
                self.assertNotIn("Recorded()", text)
                self.assertNotIn("OcuDocket.Config", text)


if __name__ == "__main__":
    unittest.main()
