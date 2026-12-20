"""Tier 1: the source of Story 8.3's dashboard container against the story's fixed rules, read from the files (no instance is
needed): the dashboard is named by the catalog entry calls.dashboard.name, the widget titles and the pivot names are the tiles'
catalog names, every pivot is in manual mode over an OcuDocket cube that src/OcuDocket/BI/ defines (none shipped) and mirrors the
levels, members and measures of its KPI declarations (the on-time pivot lists the level named by the supplier's name, PIVOT_LEVELS,
where its KPI expands over the level of the supplier uids; the expired stock has two pivots, one for each measure), no pivot names an
All member, every widget has no toolbar and the widgets tile the grid without overlap, the on-time pivot works the share in
percent from the two counts of its KPI declaration, the supplier pivot is over the one on-time cube with one OcuOnTime
declaration, and nothing in src/ or web/src/ opens the Analyzer, the Architect or the Workbench."""
import json
import os
import re
import unittest
import xml.etree.ElementTree as ET

from tests import dataset_cache

SRC = os.path.join(dataset_cache.ROOT, "src", "OcuDocket")
WEB_SRC = os.path.join(dataset_cache.ROOT, "web", "src")
LIBRARY = "{http://www.intersystems.com/deepsee/library}"
# The catalog key of each tile's name, in the order of the dashboard's widgets, and the declaration that the pivot mirrors.
TILES = [
    ("warehouse.expiring.name", "ExpiringStockKpi"),
    ("warehouse.expired.lots-chart", "ExpiredStockKpi"),
    ("warehouse.expired.units-chart", "ExpiredStockKpi"),
    ("warehouse.late.name", "LateSalesOrdersKpi"),
    ("warehouse.overdue.name", "OverdueShipmentsKpi"),
    ("warehouse.revenue.name", "RevenueByBasketKpi"),
    ("ontime.kpi.name", "OnTimeKpi"),
]
# The pivots that name the members that their KPI reads; the others list every member of the level.
NAMED_MEMBERS = ("ExpiredStockKpi", "OnTimeKpi")
# The level a pivot lists when it is not the KPI's: the on-time KPI expands over the level whose member names are the supplier uids
# (SupplierKey), and the pivot shows the level named by the supplier's name.
PIVOT_LEVELS = {"OnTimeKpi": "[Supplier].[H1].[Supplier]"}
# Spelled in pieces so that this file does not hold the words that its own scan looks for.
FORBIDDEN = re.compile("|".join(("DeepSee" + r"\.UI\.Analyzer", "DeepSee" + r"\.UI\.Architect", "Work" + "bench")), re.I)


def source(folder, name):
    with open(os.path.join(SRC, folder, name + ".cls"), encoding="utf-8") as handle:
        return handle.read()


def parameter(text, name):
    found = re.search(r'^Parameter %s(?:\s+As\s+\S+)?\s*=\s*"?([^";\n]*)"?\s*;' % name, text, re.M)
    return found.group(1).strip() if found else None


def entries(name):
    """The entries of a catalog class: the lines of its XData Entries block between the lone braces."""
    lines = source("Text", name).split("\n")
    start = next(index for index, line in enumerate(lines) if line.startswith("XData Entries"))
    assert lines[start + 1] == "{"
    body = []
    for line in lines[start + 2:]:
        if line == "}":
            break
        body.append(line)
    return json.loads("\n".join(body))


def catalog():
    found = {}
    for name in ("Warehouse", "OnTime", "Calls"):
        found.update({key: value["text"] if isinstance(value, dict) else value for key, value in entries(name).items()})
    return found


def contents():
    """The root of the container's XData Contents block."""
    lines = source("BI", "Dashboards").split("\n")
    start = next(index for index, line in enumerate(lines) if line.startswith("XData Contents"))
    assert lines[start + 1] == "{"
    body = []
    for line in lines[start + 2:]:
        if line == "}":
            break
        body.append(line)
    return ET.fromstring("\n".join(body))


def pivots():
    return [item for item in contents() if item.tag == LIBRARY + "pivot"]


def dashboards():
    return [item for item in contents() if item.tag == LIBRARY + "dashboard"]


def cubes_defined():
    """The cube names that the classes of src/OcuDocket/BI/ define, with the class that defines each."""
    found = {}
    folder = os.path.join(SRC, "BI")
    for name in sorted(os.listdir(folder)):
        if not os.path.isfile(os.path.join(folder, name)):
            continue
        with open(os.path.join(folder, name), encoding="utf-8") as handle:
            for match in re.finditer(r'<cube [^>]*\bname="([^"]+)"', handle.read()):
                found[match.group(1)] = name
    return found


class DashboardContainerSourceTest(unittest.TestCase):
    def test_the_one_dashboard_is_named_by_the_catalog_entry(self):
        found = dashboards()
        self.assertEqual(len(found), 1)
        self.assertEqual(found[0].get("name"), catalog()["calls.dashboard.name"])
        self.assertEqual(found[0].get("title"), catalog()["calls.dashboard.name"])
        self.assertEqual(found[0].get("folderName"), parameter(source("BI", "Dashboards"), "Folder"))
        self.assertEqual(found[0].get("shared"), "true")
        self.assertEqual(found[0].get("public"), "true")
        self.assertEqual(found[0].get("owner"), "")
        self.assertEqual(found[0].get("resource"), "")

    def test_the_pivot_names_titles_and_widget_titles_are_the_tiles_catalog_names(self):
        names = [catalog()[key] for key, _ in TILES]
        self.assertEqual([item.get("name") for item in pivots()], names)
        self.assertEqual([item.get("title") for item in pivots()], names)
        widgets = list(dashboards()[0])
        self.assertEqual([item.get("title") for item in widgets], names)
        folder = dashboards()[0].get("folderName")
        self.assertEqual([item.get("dataSource") for item in widgets], ["%s/%s.pivot" % (folder, name) for name in names])
        for item in widgets:
            self.assertEqual(item.get("type"), "pivot")
            self.assertIn(item.get("subtype"), ("barChart", "columnChart"))

    def test_every_pivot_is_in_manual_mode_over_an_own_cube_that_the_bi_folder_defines(self):
        defined = cubes_defined()
        for item in pivots():
            with self.subTest(pivot=item.get("name")):
                cube = item.get("cubeName")
                self.assertTrue(cube.startswith("OcuDocket"), cube)
                self.assertIn(cube, defined, "a shipped cube or a cube that src/OcuDocket/BI/ does not define")
                self.assertEqual(item.get("manualMode"), "true")
                self.assertIn("FROM [%s]" % cube, item.get("userMDX"))
                self.assertEqual(item.get("shared"), "true")
                self.assertEqual(item.get("resource"), "")

    def test_each_pivot_names_the_levels_members_and_measures_of_its_kpi_declaration(self):
        for item, (key, declaration) in zip(pivots(), TILES):
            text = source("Ops", declaration)
            mdx = item.get("userMDX")
            with self.subTest(pivot=key):
                self.assertEqual(item.get("cubeName"), parameter(text, "CubeName"))
                # The lots chart holds the declaration's count measure, the units chart its measure.
                measure = parameter(text, "LotsMeasure" if key == "warehouse.expired.lots-chart" else "Measure")
                self.assertIn("[Measures].[%s]" % measure, mdx)
                for name in ("Conditions", "TotalConditions", "DimensionLevel"):
                    value = parameter(text, name)
                    if name == "DimensionLevel":
                        value = PIVOT_LEVELS.get(declaration, value)
                    if value:
                        # A pivot that lists every member of the level holds the level; one that names its members holds each.
                        wanted = value if declaration in NAMED_MEMBERS else value.split(".&[")[0]
                        self.assertIn(wanted, mdx, "%s of %s" % (name, declaration))

    def test_the_two_expired_charts_each_hold_one_measure_of_the_expired_kpi(self):
        text = source("Ops", "ExpiredStockKpi")
        lots, units = pivots()[1].get("userMDX"), pivots()[2].get("userMDX")
        self.assertIn("{[Measures].[%s]} ON 0" % parameter(text, "LotsMeasure"), lots)
        self.assertNotIn("[Measures].[%s]" % parameter(text, "Measure"), lots)
        self.assertIn("{[Measures].[%s]} ON 0" % parameter(text, "Measure"), units)
        self.assertNotIn("[Measures].[%s]" % parameter(text, "LotsMeasure"), units)
        for mdx in (lots, units):
            self.assertIn("{%s} ON 1" % parameter(text, "Conditions"), mdx)

    def test_no_pivot_names_an_all_member(self):
        for item in pivots():
            with self.subTest(pivot=item.get("name")):
                self.assertNotIn("[All ", item.get("userMDX"))

    def test_every_widget_has_no_toolbar_and_the_widgets_tile_the_grid_without_overlap(self):
        dashboard = dashboards()[0]
        rows, cols = int(dashboard.get("gridRows")), int(dashboard.get("gridCols"))
        taken = set()
        for widget in dashboard:
            with self.subTest(widget=widget.get("name")):
                self.assertEqual(widget.get("showToolbar"), "false")
                row, col = int(widget.get("homeRowL")), int(widget.get("homeColL"))
                height, width = int(widget.get("rowSpanL")), int(widget.get("colSpanL"))
                self.assertTrue(row >= 0 and col >= 0 and row + height <= rows and col + width <= cols, "inside the grid")
                cells = {(r, c) for r in range(row, row + height) for c in range(col, col + width)}
                self.assertEqual(taken & cells, set(), "no overlap")
                taken |= cells
        self.assertEqual(len(list(dashboard)), len(TILES))

    def test_the_on_time_pivot_is_the_share_in_percent_worked_from_the_two_counts(self):
        mdx = pivots()[-1].get("userMDX")
        text = source("Ops", "OnTimeKpi")
        self.assertIn("WITH MEMBER [Measures].[On-time share (%)] AS", mdx)
        self.assertIn("FORMAT_STRING='#.#'", mdx)
        self.assertIn("{[Measures].[On-time share (%)]} ON 0", mdx)
        delivered = "([Measures].[%s],%s)" % (parameter(text, "Measure"), parameter(text, "TotalConditions"))
        on_time = "([Measures].[%s],%s)" % (parameter(text, "Measure"), parameter(text, "Conditions"))
        self.assertIn("IIF(%s>0,100*%s/%s,\"\")" % (delivered, on_time, delivered), mdx)
        self.assertNotIn("%PERCENT", mdx.upper())

    def test_the_chart_subtypes_stay_bar_and_column(self):
        subtypes = [widget.get("subtype") for widget in dashboards()[0]]
        self.assertEqual(subtypes, ["columnChart"] * 6 + ["barChart"])

    def test_exactly_one_cube_is_over_on_time_and_one_declaration_reads_ocuontime(self):
        cubes = [name for name in cubes_defined() if "ontime" in name.lower()]
        self.assertEqual(cubes, ["OcuDocketOnTime"])
        declared = []
        for folder, _dirs, names in os.walk(SRC):
            for name in names:
                if name.endswith(".cls"):
                    with open(os.path.join(folder, name), encoding="utf-8") as handle:
                        text = handle.read()
                    if re.search(r'^Parameter KpiName(?:\s+As\s+\S+)?\s*=\s*"OcuOnTime"\s*;', text, re.M):
                        declared.append(name)
        self.assertEqual(declared, ["OnTimeKpi.cls"])
        over_on_time = [item.get("name") for item in pivots() if "ontime" in item.get("cubeName").lower()]
        self.assertEqual(over_on_time, [catalog()["ontime.kpi.name"]])
        self.assertEqual(pivots()[-1].get("cubeName"), "OcuDocketOnTime")

    def test_the_container_depends_on_the_five_own_cubes(self):
        header = source("BI", "Dashboards").split("\n{", 1)[0]
        for name in ("Inventory", "SalesOrders", "SalesLines", "SupplyShipments", "OnTime"):
            self.assertIn("OcuDocket.BI.%s" % name, header)

    def test_the_container_calls_no_layer_but_bi_and_core(self):
        # The spine's layer graph has no arrow out of BI: a BI class may call only BI and Core.
        self.assertEqual(re.findall(r"OcuDocket\.(?!BI\.|Core\.)\w+\.\w+", source("BI", "Dashboards").split("\n{", 1)[1]), [])

    def test_nothing_in_src_or_web_src_opens_the_analyzer_the_architect_or_the_workbench(self):
        found = []
        for base in (os.path.join(dataset_cache.ROOT, "src"), WEB_SRC):
            for folder, dirs, names in os.walk(base):
                dirs[:] = [name for name in dirs if name not in ("node_modules", "generated")]
                for name in names:
                    path = os.path.join(folder, name)
                    with open(path, encoding="utf-8", errors="replace") as handle:
                        if FORBIDDEN.search(handle.read()):
                            found.append(os.path.relpath(path, dataset_cache.ROOT))
        self.assertEqual(found, [])


class DashboardEntrySourceTest(unittest.TestCase):
    def test_the_catalog_holds_the_entry_and_the_viewer_address_with_one_name_placeholder_and_no_figure(self):
        words = {key: value["text"] if isinstance(value, dict) else value for key, value in entries("Warehouse").items()}
        self.assertEqual(words["warehouse.dashboards.entry"], "Dashboards")
        self.assertEqual(words["warehouse.dashboards.viewer"].count("{name}"), 1)
        self.assertIn("DASHBOARD=%s/{name}.dashboard" % parameter(source("BI", "Dashboards"), "Folder"), words["warehouse.dashboards.viewer"])
        self.assertTrue(words["warehouse.dashboards.viewer"].startswith("/csp/sc/"))
        self.assertNotRegex(words["warehouse.dashboards.viewer"], r"\d")


if __name__ == "__main__":
    unittest.main()
