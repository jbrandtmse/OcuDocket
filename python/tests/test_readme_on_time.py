"""Tier 1: the README part of task 1 (docs/details/51-on-time.md) against the supplied dataset. Its table has one row for each
supplier of the dataset, in uid order; each row's name is the dataset's name of the supplier whose uid its three markers name, and
the three markers of a row stand under the Delivered, On time and On-time share columns in that order (delivered, on-time,
share) and name the engine owner's file of the default as-of date. The three definition markers name the catalog's keys
ontime.kpi.counted, ontime.kpi.against and ontime.kpi.left-out. The figures behind the markers are checked by ci/readme.py (and
ci/tests/readme.test.sh); this file pins the structure that the check cannot read: which supplier each row is. The supplier names
are read from the supplied dataset (the host cache that `python3 -I ci/dataset.py fetch` fills)."""
import os
import re
import unittest

from ocudocket_io import csv_files
from tests import dataset_cache

ROOT = dataset_cache.ROOT
PART_FILE = os.path.join(ROOT, "docs", "details", "51-on-time.md")
OWNER = "step-1-engine"
DATASET_AND_DATE = "supplied/2026-12-11"
FIGURE_MARKER = re.compile(r"<!-- expected: ([^ ]+) -->")
DEFINITION_MARKER = re.compile(r"<!-- definition: ([^ ]+) ([^ ]+) -->")
COLUMNS = ("delivered", "on-time", "share")
TERMS = ("ontime.kpi.counted", "ontime.kpi.against", "ontime.kpi.left-out")


def readme():
    with open(PART_FILE, encoding="utf-8") as handle:
        return handle.read()


def suppliers():
    """[(uid in lower case, name)] of the supplied dataset in uid order."""
    rows = csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())["SC_Data.Supplier"]
    return sorted((row["ID"].lower(), row["Name"]) for row in rows)


def table_rows(text):
    """[(name, [marker path, ...])] of the body rows of the table: the first cell's text and the markers of the other cells."""
    rows = []
    for line in text.split("\n"):
        if not line.startswith("|"):
            continue
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
        if cells[0] == "Supplier" or set("".join(cells)) <= set("-: "):
            continue
        rows.append((cells[0], [FIGURE_MARKER.findall(cell) for cell in cells[1:]]))
    return rows


REASON = (
    "Each supplier's on-time share comes from two raw KPIs of the product's KPI framework over "
    "OcuDocket's own cube, which brings in purchase orders and supplier shipments: its delivered "
    'shipments, and those delivered on time. OcuDocket works the share from the two counts, because the '
    "product's percentage KPI rounds its value up to a whole percent (reported as "
    'https://github.com/intersystems-community/sco-bug-reports/issues/23).'
)


class ReadmeOnTime(unittest.TestCase):
    def test_the_first_sentence_gives_the_reason_for_the_two_raw_kpis(self):
        flat = " ".join(readme().split())
        self.assertIn(REASON, flat)
        self.assertEqual(flat.count("rounds its value up to a whole percent"), 1)

    def test_the_table_has_one_row_for_each_supplier_in_uid_order(self):
        rows = table_rows(readme())
        self.assertEqual([name for name, _ in rows], [name for _, name in suppliers()])

    def test_each_row_names_its_supplier_by_its_three_markers(self):
        rows = table_rows(readme())
        self.assertEqual(len(rows), 6)
        for (uid, name), (cell, markers) in zip(suppliers(), rows):
            with self.subTest(supplier=name):
                self.assertEqual(cell, name)
                self.assertEqual([len(found) for found in markers], [1, 1, 1], "one marker in each figure cell")
                self.assertEqual([found[0] for found in markers], ["%s/%s/on-time.%s.%s" % (DATASET_AND_DATE, OWNER, uid, column) for column in COLUMNS])

    def test_the_head_row_names_the_three_columns_in_the_markers_order(self):
        head = [line for line in readme().split("\n") if line.startswith("| Supplier")]
        self.assertEqual(len(head), 1)
        self.assertEqual([cell.strip() for cell in head[0].strip().strip("|").split("|")], ["Supplier", "Delivered", "On time", "On-time share"])

    def test_the_definition_markers_name_the_catalogs_three_terms(self):
        found = DEFINITION_MARKER.findall(readme())
        self.assertEqual(found, [(OWNER, key) for key in TERMS])

    def test_the_part_has_no_other_figure_marker(self):
        markers = FIGURE_MARKER.findall(readme())
        self.assertEqual(len(markers), 18)
        self.assertEqual(len(set(markers)), 18)


if __name__ == "__main__":
    unittest.main()
