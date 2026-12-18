"""Tier 1: the README part of the next-expiring-lot call (docs/details/52-lots.md) against expected/ and the supplied dataset. Its
boundary table has exactly one row for each cutoff case of expected/supplied/2026-12-11/step-1-engine.json, and each row's part,
product name, units, expiry and reason are the case's and the dataset's, and no other lot of the dataset expires on the cutoff; the
stated cutoff, as-of date and minimum days are the case's; the command asks for the found case's part and names its product, and
the sentence block is the Lots catalog's found sentence with the found case's units and dates. The product names and the lots are
read from the supplied dataset (the host cache that `python3 -I ci/dataset.py fetch` fills), which ci/readme.py cannot read. With
step 1 on, ci/readme.py reads every figure marker of the part and finds each equal to expected/ (the shipped check skips them).
The full dataset name of the product (pack size included) and the minimum days of the Lots catalog's task check 2 texts
(lots.task.request, lots.task.checked) are the found case's, and the README's command has the scheme, host, port, path and
account of the contract's example call of getNextExpiringLot."""
import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from datetime import date
from urllib.parse import urlsplit

from ocudocket.engine import figures as engine_figures
from ocudocket.engine import stock
from ocudocket_io import csv_files, expected
from tests import dataset_cache

ROOT = dataset_cache.ROOT
PART_FILE = os.path.join(ROOT, "docs", "details", "52-lots.md")
TASKS_FILE = os.path.join(ROOT, "docs", "readme", "07-four-tasks.md")
OWNER = engine_figures.OWNER
AS_OF = "2026-12-11"
MARKER = re.compile(r"<!--.*?-->")
MONTHS = ("January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December")
WEEKDAYS = ("Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday")
REASON = "too soon to ship"


def long_date(text):
    """The date as the README writes it: January 1, 2027."""
    day = date.fromisoformat(text)
    return "%s %d, %d" % (MONTHS[day.month - 1], day.day, day.year)


def weekday_date(text):
    """The date as the sentence writes it: Friday, January 1, 2027."""
    return "%s, %s" % (WEEKDAYS[date.fromisoformat(text).weekday()], long_date(text))


def tasks():
    """The README part that holds the command of task 2 and the sentence that asks for its part (Story 30.19 moved both here)."""
    with open(TASKS_FILE, encoding="utf-8") as handle:
        return handle.read()


def readme():
    with open(PART_FILE, encoding="utf-8") as handle:
        return handle.read()


def figures():
    return expected.read(os.path.join(ROOT, "expected"), "supplied", AS_OF, [OWNER])[0]["figures"]


def tables():
    return csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())


def names():
    return {row["ID"]: row["Name"] for row in tables()["SC_Data.Product"]}


def catalog():
    """The catalog entries, key -> text, read from the source by ci/catalogs.py."""
    spec = importlib.util.spec_from_file_location("ocd_catalogs", os.path.join(ROOT, "ci", "catalogs.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return {key: value[2] for key, value in module.collect(ROOT, []).items()}


def cutoff_cases(found):
    """{case: part} for each cutoff-<n> case of the figures."""
    cases = {}
    for name, value in found.items():
        named = engine_figures.CASE_PART.fullmatch(name)
        if named is not None and re.fullmatch(r"cutoff-[0-9]+", named.group(1)):
            cases[named.group(1)] = value
    return cases


def table_rows(text):
    """[[cell, ...]] of the table's body rows, markers and backticks dropped, cells trimmed."""
    rows = []
    for line in text.split("\n"):
        if not line.startswith("|"):
            continue
        cells = [MARKER.sub("", cell).replace("`", "").strip() for cell in line.strip().strip("|").split("|")]
        if cells[0] in ("Product",) or set("".join(cells)) <= set("-: "):
            continue
        rows.append(cells)
    return rows


def too_soon_units(found, case, expiry):
    """The units of the case's too-soon lot that expires on expiry."""
    prefix = "next-expiring.%s.skipped-too-soon" % case
    lots = [found["%s.%d.units" % (prefix, i)] for i in range(1, found[prefix] + 1) if found["%s.%d.expiry" % (prefix, i)] == expiry]
    assert len(lots) == 1, "the case %s has %d too-soon lots that expire on %s" % (case, len(lots), expiry)
    return lots[0]


class ReadmeLots(unittest.TestCase):
    def test_the_boundary_table_has_one_row_for_each_cutoff_case(self):
        found = figures()
        cases = cutoff_cases(found)
        self.assertEqual(len(cases), 3)
        rows = table_rows(readme())
        self.assertEqual(sorted(row[1] for row in rows), sorted(cases.values()))
        self.assertEqual(len(rows), len(cases))
        cutoffs = {found["next-expiring.%s.cutoff" % case] for case in cases}
        on_the_cutoff = [row for row in tables()[stock.INVENTORY] if row["ExpirationDate"][:10] in cutoffs]
        self.assertEqual(len(on_the_cutoff), len(rows), "the table lists every lot of the supplied data that expires on the cutoff")

    def test_each_row_is_the_cases_part_product_units_expiry_and_reason(self):
        found, product = figures(), names()
        by_part = {row[1]: row for row in table_rows(readme())}
        for case, part in cutoff_cases(found).items():
            with self.subTest(case=case):
                cutoff = found["next-expiring.%s.cutoff" % case]
                product_cell, part_cell, units_cell, expires_cell, reason_cell = by_part[part]
                self.assertEqual(product_cell, product[part])
                self.assertEqual(int(units_cell.replace(",", "")), too_soon_units(found, case, cutoff))
                self.assertEqual(expires_cell, long_date(cutoff))
                self.assertEqual(reason_cell, REASON)

    def test_the_stated_cutoff_is_the_cases_cutoff(self):
        found = figures()
        text = readme()
        for case in cutoff_cases(found):
            self.assertIn("the cutoff is %s." % long_date(found["next-expiring.%s.cutoff" % case]), text)
            self.assertIn("so a lot that expires on %s is too soon to ship" % long_date(found["next-expiring.%s.cutoff" % case]), text)
        self.assertEqual(len({found["next-expiring.%s.cutoff" % case] for case in cutoff_cases(found)}), 1)

    def test_the_stated_minimum_days_and_as_of_date_are_the_cases(self):
        found = figures()
        text = MARKER.sub("", readme())
        self.assertIn("it always uses %d, as the contest states" % found["next-expiring.found.minimum-days"], text)
        for case in cutoff_cases(found):
            prefix = "next-expiring.%s." % case
            self.assertIn("the as-of date %s and the minimum days %d, the cutoff is" % (long_date(found[prefix + "as-of"]), found[prefix + "minimum-days"]), text)

    def test_the_command_asks_for_the_found_part_and_the_readme_names_its_product(self):
        found = figures()
        part = found["next-expiring.found.part"]
        text = tasks()
        block = re.search(r"<!-- ci-run: api-next-expiring -->\n```sh\n(.*?)\n```", text, re.S)
        self.assertIsNotNone(block)
        self.assertEqual(re.findall(r"[?&]part=([^&\"\s]+)", block.group(1)), [part])
        self.assertIn("%s, part `%s`" % (names()[part], part), text)

    def test_the_sentence_block_states_the_found_units_and_dates(self):
        found, entries = figures(), catalog()
        block = re.search(r"```text\n(.*?)\n```", readme(), re.S)
        self.assertIsNotNone(block)
        units = found["next-expiring.found.units"]
        noun = entries["lots.next-expiring.unit" if units == 1 else "lots.next-expiring.units"]
        self.assertEqual(
            block.group(1),
            entries["lots.next-expiring.found"].format(
                units="%s %s" % (format(units, ","), noun),
                expiry=weekday_date(found["next-expiring.found.expiry"]),
                asOf=weekday_date(found["next-expiring.found.as-of"]),
                minimumDays=format(found["next-expiring.found.minimum-days"], ","),
            ),
        )


def contract_sample():
    """The command of the x-codeSamples of the contract's getNextExpiringLot."""
    with open(os.path.join(ROOT, "contract", "lots.json"), encoding="utf-8") as handle:
        samples = json.load(handle)["paths"]["/v1/lots/next-expiring"]["get"]["x-codeSamples"]
    assert len(samples) == 1, "the contract gives %d example calls for getNextExpiringLot" % len(samples)
    return samples[0]["source"]


def command_parts(command):
    """(account, scheme, host, port, path) of a curl command with HTTP Basic that has one quoted or bare address."""
    account = re.search(r"-u\s+\"?([^\s\"]+)\"?", command)
    address = re.search(r"(https?://[^\s\"]+)", command)
    assert account is not None and address is not None, "not a curl command with an account and an address: %r" % command
    url = urlsplit(address.group(1))
    return account.group(1), url.scheme, url.hostname, url.port, url.path


class ReadmeTaskTexts(unittest.TestCase):
    """DW-224 and DW-225: the task check 2 texts and the README's command are tied to expected/ and to the contract."""

    def test_the_request_and_checked_texts_hold_the_found_products_full_dataset_name_and_the_request_its_minimum_days(self):
        found = figures()
        entries = catalog()
        name = names()[found["next-expiring.found.part"]]
        self.assertNotEqual(name, "")
        self.assertIn(name, entries["lots.task.request"], "lots.task.request")
        self.assertIn(name, entries["lots.task.checked"], "lots.task.checked")
        days = format(found["next-expiring.found.minimum-days"], ",")
        self.assertRegex(entries["lots.task.request"], r"(?<![\w,.])%s(?!\w|[,.]\d)" % re.escape(days))

    def test_the_readmes_command_has_the_scheme_host_port_path_and_account_of_the_contracts_example_call(self):
        block = re.search(r"<!-- ci-run: api-next-expiring -->\n```sh\n(.*?)\n```", tasks(), re.S)
        self.assertIsNotNone(block)
        self.assertEqual(command_parts(block.group(1)), command_parts(contract_sample()))


def parameter(folder, name, key):
    """The value of a quoted Parameter of a class under src/OcuDocket."""
    with open(os.path.join(ROOT, "src", "OcuDocket", folder, name + ".cls"), encoding="utf-8") as handle:
        found = re.search(r'^Parameter %s = "([^"]*)";' % key, handle.read(), re.M)
    assert found is not None, "%s.%s has no Parameter %s" % (folder, name, key)
    return found.group(1)


class ReadmeDemoAccount(unittest.TestCase):
    """U-63: the account that task check 2 shows on the online demo is the published shared account, not the service account or the
    local one."""

    def test_the_account_the_readme_names_for_the_demo_is_the_demo_settings_and_neither_the_service_account_nor_the_local_one(self):
        text = readme()
        named = re.findall(r"On the online demo, task check 2 shows the whole command with the demo's shared account, `([^`]+)`\.", text)
        self.assertEqual(len(named), 1)
        local = re.search(r"curl -s -u ([^:\s]+):", tasks())
        self.assertIsNotNone(local)
        self.assertEqual(named[0], parameter("Ops", "DemoSetting", "Name"))
        self.assertNotEqual(named[0], parameter("Ops", "ServiceAccount", "Name"))
        self.assertNotEqual(named[0], local.group(1))
        self.assertNotIn(parameter("Ops", "ServiceAccount", "Name"), text + tasks())


class ReadmeLotsMarkers(unittest.TestCase):
    def test_with_step_1_on_readme_py_reads_every_figure_marker_of_the_part_and_each_matches(self):
        with tempfile.TemporaryDirectory() as copy:
            for folder in ("expected", os.path.join("python", "ocudocket"), os.path.join("python", "ocudocket_io"), os.path.join("src", "OcuDocket", "Text")):
                shutil.copytree(os.path.join(ROOT, folder), os.path.join(copy, folder), ignore=shutil.ignore_patterns("__pycache__"))
            os.makedirs(os.path.join(copy, "docs", "details"))
            os.makedirs(os.path.join(copy, "release"))
            shutil.copy(PART_FILE, os.path.join(copy, "docs", "details"))
            with open(os.path.join(copy, "release", "steps"), "w", encoding="utf-8") as handle:
                handle.write("0\n1\n")
            done = subprocess.run([sys.executable, "-I", os.path.join(ROOT, "ci", "readme.py"), "check", copy], capture_output=True, text=True, check=False)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        markers = len(re.findall(r"<!-- expected: ", readme()))
        self.assertRegex(done.stdout, r"(?m)^PASS readme: %d figures and 0 definitions match .*\(0 skipped" % markers)


if __name__ == "__main__":
    unittest.main()
