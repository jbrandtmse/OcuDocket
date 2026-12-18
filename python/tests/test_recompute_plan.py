"""Tier 1: recompute.plan on a probe kinds plug-in and a fake query (no instance is needed): the plan of the named option and the
amount the candidate's stored detail gives it, a subject the plug-in no longer returns, a kind with no plug-in that is on, an
option the candidate does not list, a job (no option), and that the statements are the ones of the tables and the readings."""
import collections
import json
import os
import shutil
import tempfile

from ocudocket import plugins
from ocudocket_io import recompute
from tests.test_items import JOB, KIND, ItemProbe, decision, job, source
from tests.test_recompute_rows import CONTEXT, MANIFEST, READINGS

AMOUNT = decision()["options"][0]["amount"]


class PlanTest(ItemProbe):
    def setUp(self):
        super().setUp()
        self.dataset = tempfile.mkdtemp(prefix="ocd-dataset-")
        with open(os.path.join(self.dataset, "manifest.json"), "w", encoding="utf-8") as handle:
            json.dump(MANIFEST, handle)
        self.asked = []
        self.write_kind()

    def tearDown(self):
        shutil.rmtree(self.dataset)
        super().tearDown()

    def query(self, sql):
        self.asked.append(sql)
        if "Reading" in sql:
            return [{"source": "zz-test", "humidity": None}]
        return [collections.defaultdict(lambda: "x", uid="1")]

    def plan(self, kind=KIND, subject="all", option="cancel", readings=None, steps=("0",)):
        return recompute.plan(self.dataset, list(steps), CONTEXT, readings, kind, subject, option, self.query, self.groups)

    def test_the_plan_of_the_option_comes_with_its_stored_amount(self):
        answer = self.plan()
        self.assertTrue(answer["found"])
        self.assertEqual(answer["amount"], AMOUNT)
        self.assertEqual([row["op"] for row in answer["plan"]["operations"]], ["create", "create", "create", "set", "delete"])
        self.assertEqual(answer["plan"]["logRecord"], {"option": "cancel"})

    def test_an_option_with_no_amount_gives_none(self):
        answer = self.plan(option="keep")
        self.assertTrue(answer["found"])
        self.assertIsNone(answer["amount"])
        self.assertEqual(answer["plan"]["logRecord"], {"option": "keep"})

    def test_a_subject_the_plug_in_no_longer_returns_is_not_found(self):
        self.assertEqual(self.plan(subject="gone"), {"found": False, "amount": None, "plan": None})

    def test_a_kind_with_no_plug_in_that_is_on_reads_nothing(self):
        self.assertEqual(self.plan(kind="zz-nobody"), {"found": False, "amount": None, "plan": None})
        self.assertEqual(self.plan(steps=("1",)), {"found": False, "amount": None, "plan": None})
        self.assertEqual(self.asked, [])

    def test_an_option_the_candidate_does_not_list_is_a_plug_in_error_that_names_it(self):
        with self.assertRaises(plugins.PluginError) as caught:
            self.plan(option="no-such-option")
        self.assertIn("no-such-option", str(caught.exception))

    def test_a_job_takes_no_option_and_its_amount_is_its_own(self):
        self.write_job()
        answer = self.plan(kind=JOB, option=None)
        self.assertTrue(answer["found"])
        self.assertEqual(answer["amount"], "19302.50")
        self.assertEqual(len(answer["plan"]["operations"]), 5)

    def test_the_tables_of_the_manifest_and_the_readings_are_read_once_each(self):
        self.plan(readings=READINGS)
        self.assertEqual(len(self.asked), 3)
        self.assertEqual(sum("Reading" in sql for sql in self.asked), 1)

    def test_a_readings_name_that_does_not_fit_is_refused_before_any_read(self):
        with self.assertRaises(ValueError):
            self.plan(readings={"table": "Other.Reading", "columns": ["a"]})
        self.assertEqual(self.asked, [])

    def test_the_plan_is_the_one_plugins_plan_gives(self):
        listed = self.listed()
        tables = {name: [{"uid": "1"}] for name in ("SC_Data.Carrier", "SC_Data.Supplier")}
        candidate = plugins.detect(listed, tables, CONTEXT, None, self.groups)[0]
        self.assertEqual(self.plan()["plan"], plugins.plan(listed[0], tables, CONTEXT, candidate, "cancel", self.groups))
