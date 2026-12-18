"""Tier 1: the README part of the back-test (docs/readme/70-back-test.md) against expected/ and the README check's tool owners
(ci/readme.py tool_owners). The part holds exactly one marker for each figure of expected/supplied/<snapshot date>/backtest.json
and the one command the class OcuDocket.Ops.Backtest answers. With the step back-test on, ci/readme.py compares the four figures
and fails on a changed number; with it off it skips the markers. A tool module is an owner by its module-level STEP = "<string
literal>" alone, which the convention cases pin on a minimal root. Needs the repository's files only; no instance."""
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from decimal import Decimal

from ocudocket_io import expected, manifest
from tests import dataset_cache

ROOT = dataset_cache.ROOT
PART_FILE = os.path.join(ROOT, "docs", "readme", "70-back-test.md")
CLASS_FILE = os.path.join(ROOT, "src", "OcuDocket", "Ops", "Backtest.cls")
COMMAND = "docker compose exec -T iris iris session IRIS -U SC '##class(OcuDocket.Ops.Backtest).Run()'"
MARKER = re.compile(r"<!--\s*expected:\s*(\S+)\s*-->")
AS_OF = manifest.load(dataset_cache.SUPPLIED)["snapshotDate"]


def readme():
    with open(PART_FILE, encoding="utf-8") as handle:
        return handle.read()


def figures():
    return expected.read(os.path.join(ROOT, "expected"), "supplied", AS_OF, ["backtest"])[0]["figures"]


def copy_packages(copy):
    """The packages and the catalogs a README check root needs, copied from the repository."""
    for folder in ("expected", os.path.join("python", "ocudocket"), os.path.join("python", "ocudocket_io"), os.path.join("python", "ocudocket_tools"), os.path.join("src", "OcuDocket", "Text")):
        shutil.copytree(os.path.join(ROOT, folder), os.path.join(copy, folder), ignore=shutil.ignore_patterns("__pycache__"))


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as handle:
        handle.write(text)


def check(copy, steps):
    write(os.path.join(copy, "release", "steps"), steps)
    done = subprocess.run([sys.executable, "-I", os.path.join(ROOT, "ci", "readme.py"), "check", copy], capture_output=True, text=True, check=False)
    return done.returncode, done.stdout + done.stderr


class Part(unittest.TestCase):
    def test_the_part_holds_exactly_one_marker_for_each_figure_of_the_file(self):
        found = MARKER.findall(readme())
        self.assertEqual(sorted(found), sorted("supplied/%s/backtest/%s" % (AS_OF, name) for name in figures()))
        self.assertEqual(len(found), 4)

    def test_the_part_gives_the_command_the_class_answers(self):
        text = readme()
        self.assertEqual(re.findall(r"<!-- ci-run: ([a-z0-9-]+) -->\n```sh\n(.*?)\n```", text, re.S), [("backtest", COMMAND)])
        self.assertEqual(text.count("```"), 2)
        self.assertTrue(os.path.isfile(CLASS_FILE))
        with open(CLASS_FILE, encoding="utf-8") as handle:
            self.assertIn("ClassMethod Run(", handle.read())

    def test_the_part_has_a_heading_and_a_table_of_the_three_estimates(self):
        text = readme()
        self.assertTrue(text.startswith("## The back-test of the arrival estimates\n"))
        self.assertIn("| Estimate | Mean absolute error in days |", text)
        for label in ("Ship date plus 3 days", "ETA field", "Requested delivery date"):
            self.assertIn("| %s | <!-- expected: " % label, text)


class Check(unittest.TestCase):
    def full_root(self, copy):
        copy_packages(copy)
        os.makedirs(os.path.join(copy, "docs"))
        shutil.copytree(os.path.join(ROOT, "docs", "readme"), os.path.join(copy, "docs", "readme"))

    def test_with_the_step_on_the_four_figures_are_read_and_each_matches(self):
        with tempfile.TemporaryDirectory() as copy:
            self.full_root(copy)
            code, out = check(copy, "0\nback-test\n")
        self.assertEqual(code, 0, out)
        self.assertRegex(out, r"(?m)^PASS readme: 4 figures and 0 definitions match ")
        self.assertNotIn("backtest/", "\n".join(line for line in out.splitlines() if line.startswith("SKIP")))

    def test_a_changed_number_fails_naming_the_marker_and_both_values(self):
        name = "backtest.eta"
        wanted = Decimal(figures()[name])
        changed = str(wanted + Decimal("0.01"))
        marker = "<!-- expected: supplied/%s/backtest/%s -->" % (AS_OF, name)
        text = readme()
        self.assertIn(marker + str(wanted), text)
        with tempfile.TemporaryDirectory() as copy:
            self.full_root(copy)
            write(os.path.join(copy, "docs", "readme", "70-back-test.md"), text.replace(marker + str(wanted), marker + changed))
            code, out = check(copy, "0\nback-test\n")
        self.assertEqual(code, 1, out)
        fail = [line for line in out.splitlines() if line.startswith("FAIL")]
        self.assertEqual(len(fail), 1, out)
        self.assertIn(marker, fail[0])
        self.assertIn("states %s" % changed, fail[0])
        self.assertIn("says %s" % wanted, fail[0])

    def test_a_marker_that_names_a_figure_the_file_lacks_fails(self):
        text = readme().replace("backtest/backtest.eta", "backtest/backtest.nosuch")
        with tempfile.TemporaryDirectory() as copy:
            self.full_root(copy)
            write(os.path.join(copy, "docs", "readme", "70-back-test.md"), text)
            code, out = check(copy, "0\nback-test\n")
        self.assertEqual(code, 1, out)
        self.assertRegex(out, r"FAIL readme: expected/supplied/[^ ]*/backtest.json has no figure backtest.nosuch")

    def test_with_the_step_off_the_four_markers_are_skipped(self):
        with tempfile.TemporaryDirectory() as copy:
            self.full_root(copy)
            code, out = check(copy, "0\n")
        self.assertEqual(code, 0, out)
        skipped = [line for line in out.splitlines() if line.startswith("SKIP docs/readme/70-back-test.md")]
        self.assertEqual(len(skipped), 4, out)
        self.assertTrue(all("the step back-test of backtest is off" in line for line in skipped))

    def test_the_repository_passes_as_shipped(self):
        done = subprocess.run([sys.executable, "-I", os.path.join(ROOT, "ci", "readme.py"), "check"], capture_output=True, text=True, check=False)
        self.assertEqual(done.returncode, 0, done.stdout)
        with open(os.path.join(ROOT, "release", "steps"), encoding="utf-8") as handle:
            step_on = "back-test" in handle.read().split()
        skipped = [line for line in done.stdout.splitlines() if line.startswith("SKIP docs/readme/70-back-test.md")]
        self.assertEqual(len(skipped), 0 if step_on else 4)


class Convention(unittest.TestCase):
    """The tool owners of a minimal root: a part with one marker of the owner zz-tool and its expected file."""

    PART = "## Tool\n\nThe tool counts <!-- expected: supplied/2026-12-11/zz-tool/total -->7 rows.\n"

    def root(self, copy, tools, steps="0\nback-test\n", part=None, folder=True, figures='{"total": 7}'):
        for name in ("ocudocket", "ocudocket_io"):
            shutil.copytree(os.path.join(ROOT, "python", name), os.path.join(copy, "python", name), ignore=shutil.ignore_patterns("__pycache__"))
        shutil.copytree(os.path.join(ROOT, "src", "OcuDocket", "Text"), os.path.join(copy, "src", "OcuDocket", "Text"))
        if folder:
            write(os.path.join(copy, "python", "ocudocket_tools", "__init__.py"), "")
        for name, source in tools.items():
            write(os.path.join(copy, "python", "ocudocket_tools", name), source)
        write(os.path.join(copy, "expected", "supplied", "2026-12-11", "zz-tool.json"), '{"figures": %s}\n' % figures)
        write(os.path.join(copy, "docs", "readme", "90-tool.md"), self.PART if part is None else part)
        return check(copy, steps)

    def run_root(self, tools, **options):
        with tempfile.TemporaryDirectory() as copy:
            return self.root(copy, tools, **options)

    def test_a_module_with_a_step_literal_is_an_owner_named_after_the_module(self):
        for source in ('STEP = "back-test"\n', 'STEP: str = "back-test"\n', 'STEP = "nope"\nSTEP = "back-test"\n'):
            with self.subTest(source=source):
                code, out = self.run_root({"zz_tool.py": source})
                self.assertEqual(code, 0, out)
                self.assertRegex(out, r"(?m)^PASS readme: 1 figures ")

    def test_an_owner_of_a_step_that_is_off_is_skipped(self):
        code, out = self.run_root({"zz_tool.py": 'STEP = "back-test"\n'}, steps="0\n")
        self.assertEqual(code, 0, out)
        self.assertIn("SKIP docs/readme/90-tool.md:3", out)
        self.assertIn("the step back-test of zz-tool is off", out)

    def test_a_module_with_no_step_is_no_owner(self):
        for source in ("VALUE = 1\n", "STEP: str\n"):
            with self.subTest(source=source):
                code, out = self.run_root({"zz_tool.py": source})
                self.assertEqual(code, 1, out)
                self.assertIn("names the owner zz-tool, which is no plug-in", out)

    def test_a_module_that_cannot_be_parsed_fails_naming_the_module(self):
        code, out = self.run_root({"zz_tool.py": "STEP = (\n"})
        self.assertEqual(code, 1, out)
        self.assertRegex(out, r"FAIL readme: the tool zz_tool cannot be read")

    def test_a_module_that_starts_with_an_underscore_is_not_read(self):
        code, out = self.run_root({"_zz_tool.py": 'STEP = "nope"\n'}, part="## Tool\n\nNo figure here.\n")
        self.assertEqual(code, 0, out)

    def test_a_step_that_names_no_step_fails_naming_the_module(self):
        code, out = self.run_root({"zz_tool.py": 'STEP = "nope"\n'})
        self.assertEqual(code, 1, out)
        self.assertRegex(out, r"FAIL readme: the tool zz_tool has a STEP that is not a string literal naming one of the steps")

    def test_a_step_that_is_not_a_string_literal_fails_naming_the_module(self):
        for source in ('STEP = "back" + "-test"\n', 'import os\nSTEP = os.environ.get("X")\n', "STEP = 3\n"):
            with self.subTest(source=source):
                code, out = self.run_root({"zz_tool.py": source})
                self.assertEqual(code, 1, out)
                self.assertRegex(out, r"FAIL readme: the tool zz_tool has a STEP that is not a string literal")

    def test_a_figure_of_a_tool_owner_that_is_on_is_a_reference_figure_outside_its_marker(self):
        part = self.PART + "\nA second part names 1234 rows without a marker.\n"
        figures = '{"total": 7, "wide": 1234}'
        code, out = self.run_root({"zz_tool.py": 'STEP = "back-test"\n'}, part=part, figures=figures)
        self.assertEqual(code, 1, out)
        self.assertRegex(out, r"FAIL docs/readme/90-tool.md:\d+: the number 1234 equals a reference figure and has no expected marker")
        code, out = self.run_root({"zz_tool.py": 'STEP = "back-test"\n'}, part=part, figures=figures, steps="0\n")
        self.assertEqual(code, 0, out)

    def test_the_tool_is_read_from_its_syntax_tree_and_never_imported(self):
        code, out = self.run_root({"zz_tool.py": 'raise SystemExit(9)\nSTEP = "back-test"\n'})
        self.assertEqual(code, 0, out)

    def test_a_missing_tools_folder_gives_no_owner_and_no_failure(self):
        code, out = self.run_root({}, part="## Tool\n\nNo figure here.\n", folder=False)
        self.assertEqual(code, 0, out)
        self.assertRegex(out, r"(?m)^PASS readme: 0 figures ")


if __name__ == "__main__":
    unittest.main()
