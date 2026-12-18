"""Tier 1: the quiet of the step 3 decisions in the tier 2 classes, pinned from the sources, since the classes run on a stack only.

QuietFixture.StepThreeUids lists the step 3 decisions and jobs that one recompute raises, and the two bases of the step 3 tier 2
classes (StepThreeCase and DecisionPlanCase) quiet every other one before each test. The list must name every step 3 plug-in, so
that a step 3 kind added without a quiet fails here, and short today's uid must name the part the engine files give for both
as-of dates. The helpers that the four step 3 list tests used to copy live in StepThreeCase alone (DW-621)."""
import os
import re
import unittest

from ocudocket import plugins
from ocudocket_io import expected
from tests import dataset_cache

ROOT = dataset_cache.ROOT
FLOW = os.path.join(ROOT, "src", "OcuDocket", "Test", "Flow")
EXPECTED = os.path.join(ROOT, "expected")
DATES = ("2026-12-11", "2026-12-14")
BASE = "StepThreeCase"
# The classes of the four step 3 list tests, with the cases they share and the other tests that extend those cases.
LIST_CLASSES = (
    "ShortTodayListTest",
    "MoveSuppliersListTest",
    "OrderShortPartsCase",
    "OrderShortPartsListTest",
    "OrderShortPartsLateTest",
    "ChaseOverdueShipmentsCase",
    "ChaseOverdueShipmentsListTest",
    "ChaseOverdueShipmentsPlanTest",
)
SHARED = ("Pass(", "Waits(", "AwaitTask(", "Records(", "StateOf(", "IssueOf(", "Figures(", "Text(")


def source(name):
    with open(os.path.join(FLOW, name + ".cls"), encoding="utf-8") as handle:
        return handle.read()


def uids():
    """The uids of QuietFixture.StepThreeUids."""
    found = re.search(r'^Parameter StepThreeUids = "([^"]*)";$', source("QuietFixture"), re.M)
    assert found is not None, "QuietFixture has no StepThreeUids parameter"
    return found.group(1).split(" ")


def method(text, name):
    """The text of the method of the name: its header line to its closing brace line."""
    found = re.search(r"^Method %s\(.*?^\}$" % name, text, re.M | re.S)
    assert found is not None, "no method " + name
    return found.group(0)


def definitions(text, name):
    """How many methods or class methods of the name (a header such as 'Pass(', with any arguments) the class source defines."""
    return len(re.findall(r"^(?:Class)?Method %s" % re.escape(name), text, re.M))


class QuietStepThreeTest(unittest.TestCase):
    def test_the_uids_name_every_step_3_plug_in_once(self):
        kinds = [uid.split("__")[0] for uid in uids()]
        self.assertEqual(len(kinds), len(set(kinds)))
        self.assertEqual(set(kinds), {one["id"] for one in plugins.scan(["3"])})

    def test_short_todays_uid_names_the_part_the_step_3_engine_file_gives_on_both_dates(self):
        subject = [uid.split("__")[1] for uid in uids() if uid.startswith("short-today__")]
        self.assertEqual(len(subject), 1)
        for as_of in DATES:
            with self.subTest(as_of):
                found = expected.read(EXPECTED, "supplied", as_of, ["step-3-engine"])
                self.assertEqual(found[0]["figures"]["short-today.parts"], subject[0])

    def test_every_other_uid_has_the_subject_all(self):
        for uid in uids():
            if not uid.startswith("short-today__"):
                self.assertTrue(uid.endswith("__all"), uid)

    def test_each_base_quiets_the_step_three_uids_before_each_test_and_takes_them_away_after_it(self):
        for name in (BASE, "DecisionPlanCase"):
            text = source(name)
            with self.subTest(name):
                before = method(text, "OnBeforeOneTest")
                self.assertIn("QuietStepThree(..#Steps, ..#Kind", before)
                self.assertIn(".quieted)", before)
                self.assertIn("Set ..Quieted = $Get(quieted)", before)
                self.assertIn("UnquietAll(..Quieted)", method(text, "OnAfterOneTest"))

    def test_the_helpers_of_the_list_tests_are_defined_in_the_base_alone(self):
        base = source(BASE)
        for helper in SHARED:
            self.assertEqual(definitions(base, helper), 1, helper)
        for name in LIST_CLASSES:
            text = source(name)
            for helper in SHARED:
                with self.subTest(name=name, helper=helper):
                    self.assertEqual(definitions(text, helper), 0)

    def test_the_step_3_list_tests_reach_the_base(self):
        for name in LIST_CLASSES:
            text = source(name)
            parent = re.search(r"^Class OcuDocket\.Test\.Flow\.%s Extends OcuDocket\.Test\.Flow\.(\w+)" % name, text, re.M)
            with self.subTest(name):
                self.assertIsNotNone(parent)
                self.assertIn(parent.group(1), (BASE, "OrderShortPartsCase", "ChaseOverdueShipmentsCase"))
        for name in ("OrderShortPartsCase", "ChaseOverdueShipmentsCase", "ShortTodayListTest", "MoveSuppliersListTest"):
            self.assertRegex(source(name), r"(?m)^Class OcuDocket\.Test\.Flow\.%s Extends OcuDocket\.Test\.Flow\.%s" % (name, BASE), name)

    def test_the_job_only_pass_of_the_chase_case_does_not_take_the_name_of_the_base_method(self):
        text = source("ChaseOverdueShipmentsCase")
        self.assertEqual(definitions(text, "PassJob("), 1)
        self.assertEqual(definitions(text, "Pass("), 0)


if __name__ == "__main__":
    unittest.main()
