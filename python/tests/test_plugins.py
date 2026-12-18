"""Tier 1: the plug-in scan, on probe packages that each test builds in a temporary folder and removes."""
import importlib
import itertools
import os
import shutil
import sys
import tempfile
import unittest

from ocudocket import plugins

_counter = itertools.count(1)

GOOD = 'STEP = "%s"\nKIND = "%s"\n\n\ndef detect(tables, context, readings):\n    return []\n'


class ProbePackages(unittest.TestCase):
    """Builds <package>/{kinds,jobs,warnings}/ in a temporary folder that is on sys.path while the test runs."""

    def setUp(self):
        self.folder = tempfile.mkdtemp(prefix="ocd-probe-")
        self.package = "ocdprobe%d" % next(_counter)
        self.groups = tuple("%s.%s" % (self.package, group) for group in ("kinds", "jobs", "warnings"))
        for group in ("kinds", "jobs", "warnings"):
            os.makedirs(os.path.join(self.folder, self.package, group))
            self.write(group, "__init__", "")
        self.write(None, "__init__", "")
        sys.path.insert(0, self.folder)

    def tearDown(self):
        sys.path.remove(self.folder)
        for name in [n for n in sys.modules if n == self.package or n.startswith(self.package + ".")]:
            del sys.modules[name]
        shutil.rmtree(self.folder)

    def write(self, group, module, text):
        parts = [self.folder, self.package] + ([group] if group else []) + [module + ".py"]
        with open(os.path.join(*parts), "w", encoding="utf-8") as handle:
            handle.write(text)
        importlib.invalidate_caches()

    def scan(self, steps):
        return plugins.scan(steps, self.groups)


class ScanTest(ProbePackages):
    def test_an_on_module_is_listed(self):
        self.write("warnings", "zz_probe", GOOD % ("0", "zz-probe"))
        self.assertEqual(self.scan(["0"]), [{"group": "warnings", "id": "zz-probe", "step": "0"}])

    def test_an_off_module_is_not_listed_and_never_imported(self):
        marker = os.path.join(self.folder, "imported.txt")
        body = 'STEP = "back-test"\nopen(%r, "w").close()\nraise RuntimeError("imported while off")\n' % marker
        self.write("kinds", "zz_later", body)
        self.assertEqual(self.scan(["0"]), [])
        self.assertFalse(os.path.exists(marker), "the off module's body never ran")

    def test_the_listing_is_sorted_by_group_and_then_id(self):
        self.write("warnings", "b_two", GOOD % ("0", "b-two"))
        self.write("warnings", "a_one", GOOD % ("0", "a-one"))
        self.write("kinds", "k_one", GOOD % ("0", "k-one"))
        self.write("jobs", "j_one", GOOD % ("0", "j-one"))
        self.assertEqual(
            [(item["group"], item["id"]) for item in self.scan(["0"])],
            [("jobs", "j-one"), ("kinds", "k-one"), ("warnings", "a-one"), ("warnings", "b-two")],
        )

    def test_a_recorded_step_switches_its_module_on(self):
        self.write("kinds", "zz_later", GOOD % ("back-test", "zz-later"))
        self.assertEqual(self.scan(["0"]), [])
        self.assertEqual(self.scan(["0", "back-test"]), [{"group": "kinds", "id": "zz-later", "step": "back-test"}])

    def test_the_real_groups_hold_no_plug_in_of_step_zero_and_the_storm_warning_of_step_one(self):
        self.assertEqual(plugins.scan(["0"]), [])
        self.assertIn({"group": "warnings", "id": "storm-warning", "step": "1"}, plugins.scan(["0", "1"]))

    def test_every_shipped_plug_in_keeps_the_contract_with_every_step_on(self):
        """A plug-in of a step that is off is checked here, before an install switches its step on. Pins no list of plug-ins."""
        self.assertIsInstance(plugins.scan(["0", "1", "2a", "health-view", "second-dataset", "3", "soft-goods", "back-test"]), list)

    def assertBreach(self, module, text, steps, *phrases):
        self.write("warnings", module, text)
        with self.assertRaises(plugins.PluginError) as caught:
            self.scan(steps)
        message = str(caught.exception)
        self.assertIn("%s.warnings.%s" % (self.package, module), message)
        for phrase in phrases:
            self.assertIn(phrase, message)

    def test_a_module_without_detect_is_a_breach(self):
        self.assertBreach("zz_broken", 'STEP = "0"\nKIND = "zz-broken"\n', ["0"], "detect")

    def test_a_step_that_is_not_a_literal_is_a_breach_even_when_off(self):
        self.assertBreach("zz_dynamic", 'STEP = "0".strip()\nKIND = "zz-dynamic"\ndef detect(tables, context, readings):\n    pass\n', [], "STEP")

    def test_a_missing_step_is_a_breach(self):
        self.assertBreach("zz_nostep", 'KIND = "zz-nostep"\ndef detect(tables, context, readings):\n    pass\n', ["0"], "STEP")

    def test_a_kind_that_does_not_match_the_name_is_a_breach(self):
        self.assertBreach("zz_kind", GOOD % ("0", "zz_kind"), ["0"], "KIND")

    def test_a_plan_that_is_not_callable_is_a_breach(self):
        self.assertBreach("zz_plan", GOOD % ("0", "zz-plan") + "\nplan = 3\n", ["0"], "plan")

    def test_a_module_that_cannot_be_imported_is_a_breach(self):
        self.assertBreach("zz_raises", 'STEP = "0"\nraise RuntimeError("boom")\n', ["0"], "boom")

    def test_the_scan_stops_at_the_first_breach_in_module_name_order(self):
        self.write("warnings", "a_first", 'STEP = "0"\nKIND = "a-first"\n')
        self.write("warnings", "b_second", 'STEP = "0"\nKIND = "b-second"\n')
        with self.assertRaises(plugins.PluginError) as caught:
            self.scan(["0"])
        self.assertIn("a_first", str(caught.exception))
        self.assertNotIn("b_second", str(caught.exception))

    def test_a_plan_that_is_callable_passes(self):
        self.write("jobs", "zz_plans", GOOD % ("0", "zz-plans") + "\n\ndef plan(row):\n    return []\n")
        self.assertEqual(self.scan(["0"]), [{"group": "jobs", "id": "zz-plans", "step": "0"}])


    def test_a_plug_in_id_of_33_characters_is_refused_naming_the_module_and_32(self):
        module = "z" * 33
        self.write("kinds", module, GOOD % ("0", module))
        with self.assertRaises(plugins.PluginError) as caught:
            self.scan(["0"])
        message = str(caught.exception)
        self.assertIn("%s.kinds.%s" % (self.package, module), message)
        self.assertIn("33 characters", message)
        self.assertIn("the most is 32", message)

    def test_a_plug_in_id_of_32_characters_is_listed(self):
        module = "z" * 32
        self.write("kinds", module, GOOD % ("0", module))
        self.assertEqual(self.scan(["0"]), [{"group": "kinds", "id": module, "step": "0"}])

    def test_a_module_whose_name_starts_with_an_underscore_is_not_a_plug_in(self):
        self.write("warnings", "_helper", "raise RuntimeError('a helper is never scanned')\n")
        self.assertEqual(self.scan(["0"]), [])

    def test_a_package_inside_a_group_is_not_a_plug_in(self):
        os.makedirs(os.path.join(self.folder, self.package, "kinds", "zz_pkg"))
        self.write("kinds", os.path.join("zz_pkg", "__init__"), "raise RuntimeError('a package is never scanned')\n")
        self.assertEqual(self.scan(["0"]), [])

    def test_a_module_that_is_not_valid_python_is_a_breach_naming_it(self):
        self.assertBreach("zz_syntax", "STEP = (\n", ["0"], "not valid Python")

    def test_a_kind_is_the_module_name_with_hyphens_and_digits_kept(self):
        self.write("kinds", "zz_a2_b", GOOD % ("0", "zz-a2-b"))
        self.assertEqual(self.scan(["0"]), [{"group": "kinds", "id": "zz-a2-b", "step": "0"}])

    def test_a_module_name_that_gives_no_plug_in_id_is_a_breach_naming_the_module(self):
        for module, kind in (("zz__x", "zz--x"), ("zz_", "zz-"), ("Zz", "Zz"), ("zz-x", "zz-x")):
            with self.subTest(module=module):
                try:
                    self.assertBreach(module, GOOD % ("0", kind), ["0"], "plug-in id")
                finally:
                    os.remove(os.path.join(self.folder, self.package, "warnings", module + ".py"))

    def test_the_engine_owners_id_is_a_breach_naming_the_module_when_its_step_is_on(self):
        for module in ("step_1_engine", "step_health_view_engine"):
            with self.subTest(module=module):
                try:
                    self.assertBreach(module, GOOD % ("0", module.replace("_", "-")), ["0"], "engine owner")
                finally:
                    os.remove(os.path.join(self.folder, self.package, "warnings", module + ".py"))

    def test_a_plug_in_id_of_32_characters_is_listed_and_one_of_33_is_refused_before_it_is_imported(self):
        name32 = "zz_" + "a" * 29
        name33 = "zz_" + "a" * 30
        self.assertEqual((len(name32), len(name33)), (32, 33))
        self.write("kinds", name32, GOOD % ("0", name32.replace("_", "-")))
        self.assertEqual(self.scan(["0"]), [{"group": "kinds", "id": name32.replace("_", "-"), "step": "0"}])
        marker = os.path.join(self.folder, "imported.txt")
        self.write("jobs", name33, 'STEP = "0"\nopen(%r, "w").close()\nKIND = "x"\n' % marker)
        with self.assertRaises(plugins.PluginError) as caught:
            self.scan(["0"])
        self.assertEqual(caught.exception.module, "%s.jobs.%s" % (self.package, name33))
        reason = caught.exception.reason
        self.assertIn(name33.replace("_", "-"), reason)
        self.assertIn("is 33 characters", reason)
        self.assertIn("at most 32", reason)
        self.assertFalse(os.path.exists(marker), "the module is refused before it is imported")

    def test_a_name_near_the_engine_owners_form_is_listed(self):
        self.write("kinds", "step_1_engines", GOOD % ("0", "step-1-engines"))
        self.write("kinds", "zz_step_1_engine", GOOD % ("0", "zz-step-1-engine"))
        self.write("kinds", "step_engine", GOOD % ("0", "step-engine"))
        self.assertEqual(
            self.scan(["0"]),
            [
                {"group": "kinds", "id": "step-1-engines", "step": "0"},
                {"group": "kinds", "id": "step-engine", "step": "0"},
                {"group": "kinds", "id": "zz-step-1-engine", "step": "0"},
            ],
        )

    def test_the_rule_refuses_the_engine_owner_of_every_step(self):
        from ocudocket_io import expected

        for step in ("0", "1", "2a", "health-view", "second-dataset", "3", "soft-goods", "back-test"):
            module = expected.engine_owner(step).replace("-", "_")
            with self.subTest(step=step):
                try:
                    self.assertBreach(module, GOOD % ("0", expected.engine_owner(step)), ["0"], "engine owner")
                finally:
                    os.remove(os.path.join(self.folder, self.package, "warnings", module + ".py"))

    def test_a_module_name_that_gives_no_plug_in_id_is_not_listed_while_off(self):
        for module, kind in (("zz__x", "zz--x"), ("zz_", "zz-"), ("Zz", "Zz")):
            with self.subTest(module=module):
                self.write("kinds", module, GOOD % ("back-test", kind))
        self.assertEqual(self.scan(["0"]), [])


class FiguresTest(ProbePackages):
    """plugins.figures: what a plug-in's figures(tables, context) returns, checked at the boundary."""

    def figures(self, listed, tables=None, context=None):
        return plugins.figures(listed, tables or {}, context or {}, self.groups)

    def listed(self, group, name):
        return [{"group": group, "id": name.replace("_", "-"), "step": "0"}]

    def test_a_listed_plug_in_with_figures_gives_its_entry_and_one_without_gives_none(self):
        self.write("kinds", "zz_has", GOOD % ("0", "zz-has") + "\n\ndef figures(tables, context):\n    return {'rows': len(tables['T']), 'as-of': context['asOf'], 'a.b-1': '2.50'}\n")
        self.write("kinds", "zz_none", GOOD % ("0", "zz-none"))
        listed = self.listed("kinds", "zz_has") + self.listed("kinds", "zz_none")
        self.assertEqual(
            self.figures(listed, {"T": [{}, {}]}, {"asOf": "2026-12-11"}),
            {"zz-has": {"rows": 2, "as-of": "2026-12-11", "a.b-1": "2.50"}},
        )

    def test_a_figures_attribute_that_is_not_callable_is_a_breach_of_the_scan(self):
        self.write("warnings", "zz_attr", GOOD % ("0", "zz-attr") + "\nfigures = 3\n")
        with self.assertRaises(plugins.PluginError) as caught:
            self.scan(["0"])
        self.assertIn("figures", str(caught.exception))
        self.assertIn("zz_attr", str(caught.exception))

    def assertBadFigures(self, body, *phrases):
        self.write("kinds", "zz_bad", GOOD % ("0", "zz-bad") + "\n\ndef figures(tables, context):\n    return " + body + "\n")
        with self.assertRaises(plugins.PluginError) as caught:
            self.figures(self.listed("kinds", "zz_bad"))
        self.assertIn("%s.kinds.zz_bad" % self.package, str(caught.exception))
        for phrase in phrases:
            self.assertIn(phrase, str(caught.exception))

    def test_a_result_that_is_not_a_dict_names_the_module(self):
        self.assertBadFigures("[1, 2]", "dict")

    def test_a_float_names_the_module_and_the_figure(self):
        self.assertBadFigures("{'ratio': 0.5}", "ratio", "float")

    def test_a_boolean_is_not_a_figure(self):
        self.assertBadFigures("{'flag': True}", "flag", "bool")

    def test_a_bad_name_names_the_module(self):
        self.assertBadFigures("{'Bad_Name': 1}", "Bad_Name")

    def test_a_name_that_ends_in_a_hyphen_is_refused(self):
        self.assertBadFigures("{'trailing-': 1}", "trailing-")

    def test_an_error_inside_figures_names_the_module(self):
        self.assertBadFigures("{}['missing']", "KeyError")

    def test_a_name_that_is_not_text_names_the_module(self):
        self.assertBadFigures("{1: 2}", "the figure name 1 is not")

    def test_a_list_value_is_not_a_figure(self):
        self.assertBadFigures("{'rows': [1]}", "rows", "list")

    def test_a_none_value_is_not_a_figure(self):
        self.assertBadFigures("{'rows': None}", "rows", "NoneType")

    def test_a_plug_in_error_raised_inside_figures_is_passed_on_unchanged(self):
        self.write("kinds", "zz_raises", GOOD % ("0", "zz-raises") + "\n\ndef figures(tables, context):\n    from ocudocket.plugins import PluginError\n    raise PluginError('my.module', 'its own words')\n")
        with self.assertRaises(plugins.PluginError) as caught:
            self.figures(self.listed("kinds", "zz_raises"))
        self.assertIn("my.module", str(caught.exception))
        self.assertIn("its own words", str(caught.exception))
        self.assertNotIn("figures failed", str(caught.exception))

    def test_the_figures_of_the_listed_plug_ins_only_are_worked_out(self):
        self.write("kinds", "zz_not_listed", GOOD % ("0", "zz-not-listed") + "\n\ndef figures(tables, context):\n    raise RuntimeError('called')\n")
        self.write("kinds", "zz_listed", GOOD % ("0", "zz-listed") + "\n\ndef figures(tables, context):\n    return {'x': 1}\n")
        self.assertEqual(self.figures(self.listed("kinds", "zz_listed")), {"zz-listed": {"x": 1}})

    def test_a_plug_in_outside_the_groups_is_refused(self):
        with self.assertRaises(plugins.PluginError):
            self.figures([{"group": "other", "id": "zz-x", "step": "0"}])


class PlanTest(ProbePackages):
    """plugins.plan on a probe module: its answer is checked, and a module that cannot plan is a breach naming it."""

    def item(self, group="jobs", name="zz-planner"):
        return {"group": group, "id": name, "step": "0"}

    def test_the_plan_of_a_module_is_checked_and_answered(self):
        self.write("jobs", "zz_planner", GOOD % ("0", "zz-planner") + "\n\ndef plan(tables, context, candidate, option):\n    return {'operations': [{'op': 'delete', 'object': 'Part', 'uid': candidate['subject']}], 'logRecord': None}\n")
        answer = plugins.plan(self.item(), {}, {}, {"uid": "zz-planner__p1", "subject": "p1"}, None, self.groups)
        self.assertEqual(answer, {"operations": [{"op": "delete", "object": "Part", "uid": "p1"}], "logRecord": None})

    def test_a_module_with_no_plan_and_a_group_that_is_not_one_are_breaches(self):
        self.write("jobs", "zz_planner", GOOD % ("0", "zz-planner"))
        with self.assertRaises(plugins.PluginError) as caught:
            plugins.plan(self.item(), {}, {}, {"uid": "zz-planner__p1"}, None, self.groups)
        self.assertIn("%s.jobs.zz_planner" % self.package, str(caught.exception))
        with self.assertRaises(plugins.PluginError):
            plugins.plan(self.item("nowhere"), {}, {}, {"uid": "zz-planner__p1"}, None, self.groups)

    def test_a_plan_the_interface_refuses_is_a_breach_naming_the_module(self):
        self.write("jobs", "zz_planner", GOOD % ("0", "zz-planner") + "\n\ndef plan(tables, context, candidate, option):\n    return {'operations': [{'op': 'rename', 'object': 'Part', 'uid': 'x'}], 'logRecord': None}\n")
        with self.assertRaises(plugins.PluginError) as caught:
            plugins.plan(self.item(), {}, {}, {"uid": "zz-planner__p1"}, None, self.groups)
        self.assertIn("%s.jobs.zz_planner" % self.package, str(caught.exception))
        self.assertIn("zz-planner__p1", str(caught.exception))


if __name__ == "__main__":
    unittest.main()
