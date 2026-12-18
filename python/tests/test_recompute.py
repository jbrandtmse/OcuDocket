"""Tier 1: plugins.detect and recompute.run, on probe plug-in packages."""
import json
import os
import shutil
import sys
import tempfile
import unittest

from ocudocket import plugins
from ocudocket_io import recompute
from tests.test_plugins import ProbePackages

MANIFEST = {"name": "probe", "snapshotDate": "2026-12-11", "files": [{"file": "a.csv", "table": "SC_Data.Carrier", "rows": 1, "loader": "LoadData"}]}
CONTEXT = {"dataset": "probe", "asOf": "2026-12-11", "horizon": "", "settings": {}}
LISTED = {"group": "warnings", "id": "zz-det", "step": "0"}
JOB_FIELDS = {"detail": '{"acts":false,"amount":null,"effect":[],"facts":[],"group":"jobs","params":{}}'}


def job_item(subject):
    """The source of a job candidate of the interface (ocudocket.items), built with its helpers: the subject, a total row and no
    amount."""
    return "    from ocudocket import items\n    return [{'subject': %r, 'rows': {'columns': ['zz-job.part'], 'main': 0, 'rows': [{'kind': 'total', 'cells': [items.text('')]}]}, 'amount': None}]" % subject


def detecting(body, kind="zz-det", step="0"):
    return 'STEP = "%s"\nKIND = "%s"\n\n\ndef detect(tables, context, readings):\n%s\n' % (step, kind, body)


class Rewritable(ProbePackages):
    """A probe package whose module is imported afresh each time its file is written. No bytecode is written while the test runs,
    so two writes of one size in one second never run the first one's cached code, whatever flags the runner passes."""

    def setUp(self):
        self.bytecode = sys.dont_write_bytecode
        sys.dont_write_bytecode = True
        super().setUp()

    def tearDown(self):
        super().tearDown()
        sys.dont_write_bytecode = self.bytecode

    def write(self, group, module, text):
        super().write(group, module, text)
        sys.modules.pop("%s.%s.%s" % (self.package, group, module), None)


class DetectTest(Rewritable):
    def detect(self, listed=None, tables=None, readings=None):
        return plugins.detect(listed if listed is not None else [LISTED], tables or {}, CONTEXT, readings, self.groups)

    def assertBreach(self, body, *phrases, listed=None):
        self.write("warnings", "zz_det", detecting(body))
        with self.assertRaises(plugins.PluginError) as caught:
            self.detect(listed)
        self.assertIn("%s.warnings.zz_det" % self.package, str(caught.exception))
        for phrase in phrases:
            self.assertIn(phrase, str(caught.exception))

    def test_a_candidate_is_given_its_uid_kind_group_and_fields_in_listing_order(self):
        self.write("jobs", "zz_job", detecting(job_item("all"), "zz-job"))
        self.write("warnings", "zz_det", detecting("    return [{'subject': 'b', 'hours': 12, 'highest': '93.00'}, {'subject': 'a'}]"))
        found = self.detect([{"group": "jobs", "id": "zz-job", "step": "0"}, LISTED])
        self.assertEqual(
            found,
            [
                {"kind": "zz-job", "group": "jobs", "subject": "all", "uid": "zz-job__all", "fields": JOB_FIELDS},
                {"kind": "zz-det", "group": "warnings", "subject": "b", "uid": "zz-det__b", "fields": {"hours": 12, "highest": "93.00"}},
                {"kind": "zz-det", "group": "warnings", "subject": "a", "uid": "zz-det__a", "fields": {}},
            ],
        )

    def test_detect_gets_the_tables_the_context_and_the_readings(self):
        self.write("warnings", "zz_det", detecting("    return [{'subject': '%s-%s-%s' % (len(tables['T']), context['asOf'], readings[0]['source'])}]"))
        found = self.detect(tables={"T": [{}, {}]}, readings=[{"source": "x"}])
        self.assertEqual(found[0]["subject"], "2-2026-12-11-x")

    def test_a_plug_in_that_is_not_listed_is_not_called(self):
        self.write("warnings", "zz_det", detecting("    raise RuntimeError('called')"))
        self.write("warnings", "zz_other", detecting("    return []", "zz-other"))
        self.assertEqual(self.detect([{"group": "warnings", "id": "zz-other", "step": "0"}]), [])

    def test_an_error_inside_detect_names_the_module(self):
        self.assertBreach("    raise KeyError('boom')", "detect failed", "KeyError")

    def test_a_result_that_is_not_a_list_is_a_breach(self):
        self.assertBreach("    return {'subject': 'a'}", "list")

    def test_a_candidate_that_is_not_an_object_is_a_breach(self):
        self.assertBreach("    return ['a']", "object")

    def test_a_missing_or_empty_subject_is_a_breach(self):
        for body in ("[{'hours': 1}]", "[{'subject': ''}]", "[{'subject': 5}]"):
            with self.subTest(body=body):
                self.assertBreach("    return " + body, "subject")

    def test_a_head_field_other_than_subject_is_a_breach(self):
        for name in ("uid", "kind", "state", "issueUid", "listedAt", "cause"):
            with self.subTest(name=name):
                self.assertBreach("    return [{'subject': 'a', %r: 'x'}]" % name, name)

    def test_a_uid_of_fifty_one_characters_is_a_breach_and_fifty_passes(self):
        self.write("warnings", "zz_det", detecting("    return [{'subject': 's' * 42}]"))
        self.assertEqual(len(self.detect()[0]["uid"]), 50)
        self.assertBreach("    return [{'subject': 's' * 43}]", "51")

    def test_a_field_that_is_not_plain_data_is_a_breach_and_a_decimal_is_given_as_its_text(self):
        self.assertBreach("    return [{'subject': 'a', 'highest': 93.5}]", "detect returned a float")
        self.write("warnings", "zz_det", detecting("    import decimal\n    return [{'subject': 'a', 'highest': decimal.Decimal('93.50')}]"))
        self.assertEqual(self.detect()[0]["fields"], {"highest": "93.50"})

    def test_two_candidates_with_one_uid_are_a_breach(self):
        self.assertBreach("    return [{'subject': 'a'}, {'subject': 'a', 'hours': 1}]", "two candidates")

    def test_a_uid_given_by_two_plug_ins_cannot_happen_because_the_kind_differs(self):
        self.write("warnings", "zz_det", detecting("    return [{'subject': 'a'}]"))
        self.write("jobs", "zz_job", detecting(job_item("a"), "zz-job"))
        found = self.detect([LISTED, {"group": "jobs", "id": "zz-job", "step": "0"}])
        self.assertEqual([item["uid"] for item in found], ["zz-det__a", "zz-job__a"])

    def test_a_group_that_is_not_a_plug_in_group_is_a_breach(self):
        with self.assertRaises(plugins.PluginError):
            self.detect([{"group": "nowhere", "id": "zz-det", "step": "0"}])


class RunTest(Rewritable):
    def setUp(self):
        super().setUp()
        self.dataset = tempfile.mkdtemp(prefix="ocd-dataset-")
        with open(os.path.join(self.dataset, "manifest.json"), "w", encoding="utf-8") as handle:
            json.dump(MANIFEST, handle)
        self.statements = []

    def tearDown(self):
        shutil.rmtree(self.dataset)
        super().tearDown()

    def query(self, sql):
        self.statements.append(sql)
        if "FROM SC_Data.Reading" in sql:
            return [{"source": "zz-test", "humidity": None}]
        return [{"id": "1"}]

    def run_it(self, steps=("0",), readings=None):
        return recompute.run(self.dataset, list(steps), CONTEXT, readings, self.query, self.groups)

    def test_with_no_plug_in_it_returns_at_once_and_runs_no_statement(self):
        self.assertEqual(self.run_it(readings={"table": "SC_Data.Reading", "columns": ["source"]}), {"ran": [], "candidates": [], "skipped": []})
        self.assertEqual(self.statements, [])

    def test_a_plug_in_of_a_step_that_is_off_is_never_imported_or_run(self):
        marker = os.path.join(self.folder, "imported.txt")
        self.write("warnings", "zz_later", 'STEP = "back-test"\nopen(%r, "w").close()\nraise RuntimeError("imported while off")\n' % marker)
        self.assertEqual(self.run_it(), {"ran": [], "candidates": [], "skipped": []})
        self.assertFalse(os.path.exists(marker))
        self.assertEqual(self.statements, [])

    def test_a_listed_plug_in_gets_the_tables_and_the_readings_with_null_as_empty_text(self):
        self.write("warnings", "zz_det", detecting("    return [{'subject': '%s_%s_%s' % (len(tables['SC_Data.Carrier']), readings[0]['source'], repr(readings[0]['humidity']))}]"))
        result = self.run_it(readings={"table": "SC_Data.Reading", "columns": ["source", "humidity"]})
        self.assertEqual(result["ran"], [LISTED])
        self.assertEqual(result["candidates"][0]["subject"], "1_zz-test_''")
        self.assertIn("SELECT source, humidity FROM SC_Data.Reading", self.statements)

    def test_no_readings_gives_none_and_runs_no_readings_statement(self):
        self.write("warnings", "zz_det", detecting("    return [{'subject': repr(readings)}]"))
        self.assertEqual(self.run_it()["candidates"][0]["subject"], "None")
        self.assertEqual(self.statements, ["SELECT * FROM SC_Data.Carrier"])

    def test_a_readings_table_or_column_that_does_not_fit_is_refused_before_any_statement(self):
        self.write("warnings", "zz_det", detecting("    return []"))
        for readings in (
            {"table": "Other.Reading", "columns": ["a"]},
            {"table": "SC_Data.Reading; DROP", "columns": ["a"]},
            {"table": "SC_Data.Reading", "columns": ["a b"]},
            {"table": "SC_Data.Reading", "columns": ["a, b"]},
            {"table": "SC_Data.Reading", "columns": []},
            {"table": "SC_Data.Reading", "columns": "a"},
            {"columns": ["a"]},
        ):
            with self.subTest(readings=readings), self.assertRaises(ValueError):
                self.run_it(readings=readings)
            self.assertEqual(self.statements, [])

    def test_a_breach_of_a_plug_in_is_a_plugin_error(self):
        self.write("warnings", "zz_det", detecting("    raise RuntimeError('boom')"))
        with self.assertRaises(plugins.PluginError):
            self.run_it()


if __name__ == "__main__":
    unittest.main()
