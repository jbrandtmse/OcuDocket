"""Tier 1: recompute.rows and plugins.candidate, on probe plug-in packages and a fake table reader (no instance is needed): the one
plug-in that is named runs, the rows come back total first with a left-out row last, a subject the plug-in no longer returns is
found: false, and the reader is asked for each table of the manifest, and for the readings, by name only. The lists reader gives
a NULL as the empty text the SQL reader gives, and the agreement of the two readers tells a NULL from the empty text."""
import json
import os
import shutil
import sys
import tempfile
import types
import unittest
from unittest import mock

from ocudocket import plugins
from ocudocket_io import agreement
from ocudocket_io import manifest as manifest_module
from ocudocket_io import recompute, tables
from tests.test_recompute import Rewritable

MANIFEST = {
    "name": "probe",
    "snapshotDate": "2026-12-11",
    "files": [
        {"file": "a.csv", "table": "SC_Data.Carrier", "rows": 2, "loader": "LoadData"},
        {"file": "b.csv", "table": "SC_Data.Supplier", "rows": 1, "loader": "LoadData"},
    ],
}
CONTEXT = {"dataset": "probe", "asOf": "2026-12-11", "horizon": "", "settings": {}}
READINGS = {"table": "SC_Data.Reading", "columns": ["source", "humidity"]}

JOB = '''STEP = "0"
KIND = "zz-job"


def detect(tables, context, readings):
    from ocudocket import items

    count = len(tables["SC_Data.Carrier"])
    found = []
    for subject in ("all", "other"):
        found.append({
            "subject": subject,
            "amount": "%d.00" % (10 * count),
            "rows": {
                "columns": ["zz-job.rows.part"],
                "main": 0,
                "rows": [
                    {"kind": "total", "cells": [items.money("%d.00" % (10 * count))]},
                    {"kind": "row", "cells": [items.money("%d.00" % (10 * count))]},
                    {"kind": "left-out", "cells": [items.money("0.00")], "note": "zz-job.rows.note"},
                ],
            },
        })
    return found
'''
OTHER = 'STEP = "0"\nKIND = "zz-other"\n\n\ndef detect(tables, context, readings):\n    raise RuntimeError("called")\n'
LISTED_JOB = {"group": "jobs", "id": "zz-job", "step": "0"}


class RowsTest(Rewritable):
    def setUp(self):
        super().setUp()
        self.dataset = tempfile.mkdtemp(prefix="ocd-dataset-")
        with open(os.path.join(self.dataset, "manifest.json"), "w", encoding="utf-8") as handle:
            json.dump(MANIFEST, handle)
        self.asked = []
        self.write("jobs", "zz_job", JOB)

    def tearDown(self):
        shutil.rmtree(self.dataset)
        super().tearDown()

    def table_rows(self, table):
        self.asked.append(table)
        if table == "SC_Data.Reading":
            return [{"source": "zz-test", "humidity": None, "other": "x"}]
        if table == "SC_Data.Supplier":
            return [{"uid": "S1", "name": "Acme"}]
        return [{"uid": "1"}, {"uid": "2"}]

    def rows(self, kind="zz-job", subject="all", readings=None, table_rows=None):
        return recompute.rows(self.dataset, ["0"], CONTEXT, readings, kind, subject, table_rows or self.table_rows, self.groups)

    def test_the_found_candidate_gives_the_total_first_and_the_left_out_row_last(self):
        answer = self.rows()
        self.assertTrue(answer["found"])
        kinds = [row["kind"] for row in answer["rows"]["rows"]]
        self.assertEqual(kinds, ["total", "row", "left-out"])
        self.assertEqual(answer["rows"]["rows"][0]["cells"][0], {"money": "20.00"})
        self.assertEqual(answer["rows"]["rows"][2]["note"], "zz-job.rows.note")

    def test_a_subject_the_plug_in_no_longer_returns_is_not_found(self):
        self.assertEqual(self.rows(subject="gone"), {"found": False, "rows": None})

    def test_only_the_named_plug_in_runs_and_an_unknown_kind_reads_nothing(self):
        self.write("kinds", "zz_other", OTHER)
        self.assertTrue(self.rows()["found"])
        self.assertEqual(self.rows(kind="zz-nobody"), {"found": False, "rows": None})
        self.asked.clear()
        self.assertEqual(self.rows(kind="zz-nobody"), {"found": False, "rows": None})
        self.assertEqual(self.asked, [])

    def test_a_plug_in_of_the_warnings_group_has_no_rows(self):
        self.write("warnings", "zz_warn", 'STEP = "0"\nKIND = "zz-warn"\n\n\ndef detect(tables, context, readings):\n    return [{"subject": "all"}]\n')
        self.assertEqual(self.rows(kind="zz-warn"), {"found": False, "rows": None})

    def test_the_reader_is_asked_for_each_table_once_by_name_only_and_for_the_readings_when_given(self):
        self.rows(readings=READINGS)
        self.assertEqual(sorted(self.asked), ["SC_Data.Carrier", "SC_Data.Reading", "SC_Data.Supplier"])
        for name in self.asked:
            self.assertTrue(manifest_module.TABLE.fullmatch(name), name)
        self.asked.clear()
        self.rows()
        self.assertEqual(sorted(self.asked), ["SC_Data.Carrier", "SC_Data.Supplier"])

    def test_a_readings_name_or_column_that_does_not_fit_is_refused_before_any_read(self):
        for readings in (
            {"table": "Other.Reading", "columns": ["a"]},
            {"table": "SC_Data.Reading; DROP", "columns": ["a"]},
            {"table": "SC_Data.Reading", "columns": ["a b"]},
            {"table": "SC_Data.Reading", "columns": []},
            {"columns": ["a"]},
        ):
            with self.subTest(readings=readings), self.assertRaises(ValueError):
                self.rows(readings=readings)
            self.assertEqual(self.asked, [])

    def test_only_the_declared_readings_columns_are_kept(self):
        self.write("jobs", "zz_job", JOB.replace('count = len(tables["SC_Data.Carrier"])', "count = len(readings[0]) if readings and 'other' not in readings[0] else 9"))
        self.assertEqual(self.rows(readings=READINGS)["rows"]["rows"][0]["cells"][0], {"money": "20.00"})

    def test_a_candidate_that_breaks_the_interface_is_refused_with_its_uid(self):
        self.write("jobs", "zz_job", JOB.replace("amount", "bogus", 1))
        with self.assertRaises(ValueError) as caught:
            self.rows()
        self.assertIn("zz-job__all", str(caught.exception))


class CandidateTest(Rewritable):
    def test_candidate_gives_the_plain_candidate_with_that_subject_or_none(self):
        self.write("jobs", "zz_job", JOB)
        found = plugins.candidate(LISTED_JOB, {"SC_Data.Carrier": [{}]}, CONTEXT, None, "other", self.groups)
        self.assertEqual(found["subject"], "other")
        self.assertEqual(found["amount"], "10.00")
        self.assertIsNone(plugins.candidate(LISTED_JOB, {"SC_Data.Carrier": [{}]}, CONTEXT, None, "gone", self.groups))

    def test_candidate_applies_the_checks_of_detect(self):
        self.write("jobs", "zz_job", 'STEP = "0"\nKIND = "zz-job"\n\n\ndef detect(tables, context, readings):\n    return [{"subject": "a"}, {"subject": "a"}]\n')
        with self.assertRaises(plugins.PluginError) as caught:
            plugins.candidate(LISTED_JOB, {}, CONTEXT, None, "a", self.groups)
        self.assertIn("two candidates", str(caught.exception))


class TableRowsTest(unittest.TestCase):
    ENTRIES = {"files": [{"table": "SC_Data.ProductInventory"}, {"table": "SC_Data.Carrier"}]}

    def test_read_through_table_rows_gives_the_rows_read_through_a_query_and_runs_no_query(self):
        by_sql = {
            "SELECT uid, productId, quantity, expirationDate FROM SC_Data.ProductInventory": [
                {"uid": "u1", "productId": "P", "quantity": "5", "expirationDate": None}
            ],
            "SELECT * FROM SC_Data.Carrier": [{"uid": "CAR001", "name": "UPS"}],
        }
        asked = []

        def query(sql):
            return by_sql[sql]

        def table_rows(table):
            asked.append(table)
            return by_sql[tables._statement(table)]

        self.assertEqual(tables.read(self.ENTRIES, table_rows=table_rows), tables.read(self.ENTRIES, query))
        self.assertEqual(asked, ["SC_Data.ProductInventory", "SC_Data.Carrier"])

    def test_with_table_rows_no_query_is_called(self):
        def query(sql):
            raise AssertionError("no statement runs: %s" % sql)

        tables.read(self.ENTRIES, query, table_rows=lambda table: [])

    def test_a_table_name_that_does_not_fit_is_refused_before_any_read(self):
        asked = []
        with self.assertRaises(ValueError):
            tables.read({"files": [{"table": "SC_Data.Carrier"}, {"table": "Other.Table"}]}, table_rows=asked.append)
        self.assertEqual(asked, [])


class _Stream:
    """A stand-in for the %Stream.TmpCharacter that OcuDocket.Flow.Lists.TableRows answers."""

    def __init__(self, text):
        self.text, self.at = text, 0

    @property
    def AtEnd(self):
        return self.at >= len(self.text)

    def Rewind(self):
        self.at = 0

    def Read(self, count):
        part = self.text[self.at : self.at + count]
        self.at += count
        return part


class ListsCellsTest(unittest.TestCase):
    def test_lists_rows_gives_a_null_as_the_empty_text_of_the_sql_reader_and_reads_the_stream_in_chunks(self):
        stored = [{"uid": "CAR001", "name": None, "count": "3"}, {"uid": "CAR002", "name": "UPS", "count": None}]
        asked = []

        def table_rows(table):
            asked.append(table)
            return _Stream(json.dumps(stored))

        def cls(name):
            asked.append(name)
            return types.SimpleNamespace(TableRows=table_rows)

        with mock.patch.dict(sys.modules, {"iris": types.SimpleNamespace(cls=cls)}), mock.patch.object(tables, "CHUNK", 7):
            rows = tables.lists_rows("SC_Data.Carrier")
        self.assertEqual(rows, [{"uid": "CAR001", "name": "", "count": "3"}, {"uid": "CAR002", "name": "UPS", "count": ""}])
        self.assertEqual(asked, ["OcuDocket.Flow.Lists", "SC_Data.Carrier"])

    def test_the_agreement_of_the_two_readers_tells_a_null_from_the_empty_text(self):
        found = {"differences": []}
        agreement._same_rows("SC_Data.Carrier", [{"uid": "CAR001", "name": ""}], [{"uid": "CAR001", "name": None}], found)
        self.assertEqual(len(found["differences"]), 1)
        self.assertIn("SC_Data.Carrier row 1 name", found["differences"][0])
        found = {"differences": []}
        agreement._same_rows("SC_Data.Carrier", [{"uid": "CAR001", "name": "", "count": "230.0"}], [{"uid": "CAR001", "name": "", "count": "230"}], found)
        self.assertEqual(found["differences"], [])


if __name__ == "__main__":
    unittest.main()
