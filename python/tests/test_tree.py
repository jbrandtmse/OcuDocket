"""Tier 1: the tree of python/ holds what the epic states, the plug-in and tool homes register nothing, and nothing in it
installs a package. It pins what must be there, never that nothing else is: a later story adds a kind, a job, a warning, a
tool or an engine module as a new file and edits no list here (AD-2)."""
import os
import re
import unittest

PYTHON = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.dirname(PYTHON)

PACKAGES = ("ocudocket", "ocudocket/engine", "ocudocket/kinds", "ocudocket/jobs", "ocudocket/warnings", "ocudocket_io", "ocudocket_tools")
# The folders whose modules the scan or the bridge finds by name: their __init__.py stays empty, so nothing is registered there.
FOUND_BY_NAME = ("ocudocket/kinds", "ocudocket/jobs", "ocudocket/warnings", "ocudocket_tools")


def files_in(relative):
    """The files of one folder of python/, without the interpreter's cache folders."""
    return sorted(name for name in os.listdir(os.path.join(PYTHON, relative)) if name != "__pycache__")


class TreeTest(unittest.TestCase):
    def test_every_package_has_an_init(self):
        for package in PACKAGES:
            self.assertTrue(os.path.isfile(os.path.join(PYTHON, package, "__init__.py")), package)

    def test_the_plug_in_and_tool_packages_have_an_empty_init(self):
        for package in FOUND_BY_NAME:
            self.assertEqual(os.path.getsize(os.path.join(PYTHON, package, "__init__.py")), 0, package)

    def test_the_core_holds_the_scan_and_the_conversion_and_the_readers_hold_theirs(self):
        self.assertLessEqual({"__init__.py", "engine", "jobs", "kinds", "plain.py", "plugins.py", "warnings"}, set(files_in("ocudocket")))
        self.assertLessEqual({"__init__.py", "csv_files.py", "dataset_fetch.py", "manifest.py", "tables.py"}, set(files_in("ocudocket_io")))
        self.assertTrue(os.path.isdir(os.path.join(PYTHON, "tests")))

    def test_no_placeholder_is_left_behind(self):
        for folder, _, names in os.walk(PYTHON):
            self.assertNotIn(".gitkeep", names, folder)

    def test_nothing_in_python_is_a_wheel_or_a_requirements_file(self):
        for folder, _, names in os.walk(PYTHON):
            for name in names:
                self.assertFalse(name.endswith((".whl", ".egg")) or re.fullmatch(r"requirements.*\.txt", name), os.path.join(folder, name))

    def test_the_module_installs_no_wheel_and_runs_no_package_installer(self):
        with open(os.path.join(ROOT, "module.xml"), encoding="utf-8") as handle:
            text = handle.read()
        self.assertNotRegex(text, r"(?i)\bpip\b|wheel|\.whl|requirements")
        copies = re.findall(r'<FileCopy Name="(python/[^"]*)"', text)
        self.assertEqual(copies, ["python/ocudocket/", "python/ocudocket_io/", "python/ocudocket_tools/"], "one copy per package, never python/ whole")


if __name__ == "__main__":
    unittest.main()
