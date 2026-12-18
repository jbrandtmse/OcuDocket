"""Tier 1 (source text): DW-249. The test classes of USERS build their contexts, store their readings and delete them through
OcuDocket.Test.Product.ReadingsFixture and keep no copy of its helpers. The classes run on a stack (tier 2); this pins what they
are made of, as test_weather_tool's SeedClassTest pins the seed class."""
import os
import re
import unittest

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TEST = os.path.join(REPO, "src", "OcuDocket", "Test")
USERS = {
    "Rules/StormWarningTest.cls": ("LoadedContext", "ContextWith", "SettingsWith", "MakeReading", "DeleteWhere", "StepOne", "Restore", "Candidates"),
    "Api/LotsTest.cls": ("LoadedContext", "ContextWith"),
    "Flow/RecomputeTest.cls": ("DeleteWhere", "MakeReading"),
    "Ops/WeatherSampleSeedTest.cls": ("DeleteWhere", "MakeReading", "StepOne", "Restore", "SettingsWith", "LoadedContext"),
    "Ops/WeatherSampleTest.cls": ("LoadedContext", "StepOne", "Restore", "Candidates", "Stated"),
    "Api/HumidityWarningsTest.cls": ("LoadedContext", "StepOne", "Restore", "DeleteWhere", "Stated"),
}
FIXTURE = "Product/ReadingsFixture.cls"


def text_of(relative):
    with open(os.path.join(TEST, *relative.split("/")), encoding="utf-8") as handle:
        return handle.read()


class FixtureUseTest(unittest.TestCase):
    def test_each_class_calls_the_fixture_for_the_helpers_it_uses(self):
        for name, methods in USERS.items():
            text = text_of(name)
            for method in methods:
                with self.subTest(name, method=method):
                    self.assertRegex(text, r"ReadingsFixture\)\.%s\(" % method)

    def test_no_class_keeps_a_copy_of_a_helper(self):
        for name in USERS:
            text = text_of(name)
            with self.subTest(name):
                self.assertIsNone(re.search(r"^ClassMethod DeleteWhere\b", text, re.M), "a copy of DeleteWhere")
                self.assertNotIn("Context).Load(", text, "a context loaded by hand")
                self.assertNotIn("Context).%New()", text, "a context built by hand")
                self.assertNotRegex(text, r"DataApi\)\.Create\([^\n]*PathOf\(\"OcuHumidityReading\"\)", "a reading created by hand")
                self.assertNotRegex(text, r"SELECT uid FROM SC_Data\.", "a delete query by hand")

    def test_the_storm_warning_test_keeps_no_copy_of_the_bridge_call(self):
        self.assertNotIn('Call("ocudocket_io.recompute:run"', text_of("Rules/StormWarningTest.cls"))

    def test_no_class_keeps_a_copy_of_the_expected_figures_read(self):
        for name in ("Ops/WeatherSampleTest.cls", "Api/HumidityWarningsTest.cls"):
            with self.subTest(name):
                self.assertNotIn('Call("ocudocket_io.expected:read"', text_of(name))

    def test_step_one_and_restore_use_the_issue_kpi_fixtures_saved_copy(self):
        text = text_of(FIXTURE)
        for call in ("IssueKpiFixture).HeadsLoaded()", "IssueKpiFixture).LoadHeads()", "IssueKpiFixture).UnloadHeads()"):
            with self.subTest(call):
                self.assertIn(call, text)
        self.assertNotIn("^OcuDocket.Config =", text, "a second saved copy of the install's record")

    def test_the_fixture_is_a_helper_that_asserts_nothing(self):
        text = text_of(FIXTURE)
        self.assertIsNone(re.search(r"\$\$\$Assert", text))
        self.assertIn("Extends %RegisteredObject", text)
        for method in ("LoadedContext", "ContextWith", "SettingsWith", "MakeReading", "DeleteWhere", "StepOne", "Restore", "Candidates", "Stated"):
            with self.subTest(method):
                self.assertIsNotNone(re.search(r"^ClassMethod %s\(" % method, text, re.M))
