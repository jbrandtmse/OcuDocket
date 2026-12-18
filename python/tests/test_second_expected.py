"""Tier 1: the second dataset's expected files, expected/second/<snapshotDate>/ (AD-21 checks c and the agreement of the readers).
Written only by tests/second_expected.py from the rules core over data/second, never by hand. The tests pin that the folder holds one
file per owner the install compares, that the rules core reproduces every figure of every file exactly (expected.same, never
expected.check's allowance of 1), that each file's sha256 equals the pin of its review (S-7), that the two readers agree on this
dataset, that no source, contract or README text states one of its figures (as stated_figures watches one: an integer of 4 or more
digits, a decimal of 3 or more significant digits, or a text that is no catalog id), that the review sheets (the main sheet and the delta sheet of the owners added after it, both approved in S-7) are the files' generated views
and each sheet's bytes are pinned and never changed by `sheet` or `sheet delta`, and that ci/readme.py watches the supplied dataset's figures alone. A failure names <owner>/<name> and the file. The file states no
figure value: every value is read from the files or from the rules core. It reads files, starts no instance, and writes only to
its own temporary folders."""
import contextlib
import csv
import hashlib
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
import unittest.mock
from decimal import Decimal

from ocudocket import plugins
from ocudocket_io import agreement, csv_files, expected
from ocudocket_io import manifest as manifest_module
from tests import second_expected as writer
from tests.fake_instance import inverted_query
from tests.test_reference_figures import stated_figures

ROOT = writer.ROOT
EXPECTED = writer.EXPECTED
DATASET = writer.DATASET
STEPS = writer.STEPS
# The S-7 pins: the sha256 of each committed file of the approved owners. S-7 is recorded, so a changed hash needs a recorded new review
# (a story spec's Spec Change Log), then this table is updated from `cd python && python3.12 -B -m tests.second_expected pins`. The
# recipe in the docstring of tests/second_expected.py names every pin an owner change moves.
PINS = {
    "chase-overdue-shipments": "975bc8f80d820a71aa25308897137160451532f1204c488d3b6522b0950fff45",
    "move-suppliers": "352124e23dd5b51c5fd403973db38765b1d5dd7412558fbcdd82db4a6a5a4746",
    "order-short-parts": "dbae6326984a9d55076015a84cb01d5c99f8d160daed39b39e225fbfa45993ff",
    "pack-first-list": "03a5ba4533e27abe8291fa6f3c97ca758fd9b4a99c64e001d192961aacd5a9f3",
    "remove-expired-stock": "5f148979bc87781536b42cb0a7195cc71ebeec83e821499ca9a5259d8710a8c5",
    "shipping-rule": "c1af51e3ae50fd501b28d7ee5fdee8c0630c49e51bc02907fc92348f0fd66232",
    "short-today": "edf88faeda8a39363c242fc72f220a8048031cac2b249900e644266981d30854",
    "step-1-engine": "6fb875d319c3454ecbe9977974fac25285288008d2edd63f14a96e2eda9d7fc4",
    "step-2a-engine": "31a9969f4bec9bd8732e46df4dc2039892885cce2956d185a32679519101ea97",
    "step-3-engine": "c774b7d39dc48f21bb26d4ef5b677242765e324261fb232bd7e1ca92fec46fc6",
    "stop-buying": "489e82980338d9f120f29b53e49c7bb716ab0ec295ff59b80131f6cb07055da7",
}
# The sha256 of the main review sheet, approved in S-7: it is never regenerated in place, so a change to it, or to the code that builds
# it, fails here. It changes only with a recorded new review.
SHEET_PIN = "0e79a3b64c0dbc4c6601f5d920b785221fc6c339ab82e229253be3e48930acef"
# The same for the delta review sheet, approved in S-7 too. A new owner gets its own sheet and its own pin (the recipe).
DELTA_SHEET_PIN = "2100b1cbc4f2f3a0a4a19d54e20a5b52b93377a5997ed8889ab0b5e50f6379fc"
SHEETS = (False, True)
# The catalog ids the dataset shares with the supplied one (U-242): a part, a basket or a supplier, alone or in a list of them.
_ID = r"(?:(?:PART|PROD)\d+|SUP-\d+)"
CATALOG_IDS = re.compile(r"%s(?: %s)*" % (_ID, _ID), re.IGNORECASE)
SCAN_TOPS = ("python", os.path.join("src", "OcuDocket"), "contract", os.path.join("docs", "readme"), os.path.join("docs", "details"))


def owners_with_figures():
    """The owners the install compares for STEPS that work figures: each listed plug-in with a figures function, and each engine
    owner of expected.ENGINES that expected.owners gives."""
    import importlib

    listed = plugins.scan(STEPS)
    found = set()
    for item in listed:
        module = importlib.import_module("ocudocket.%s.%s" % (item["group"], item["id"].replace("-", "_")))
        if callable(getattr(module, "figures", None)):
            found.add(item["id"])
    given = expected.owners(listed, STEPS)
    return sorted(found | {engine.OWNER for engine in expected.ENGINES if engine.OWNER in given})


def owner_problems(root):
    """The messages for a folder under root that is not the one file per owner of owners_with_figures: a missing file, a file of
    no owner, and a date folder besides the dataset's own."""
    problems = []
    base = os.path.join(root, "expected", DATASET)
    if sorted(os.listdir(base)) != [writer.as_of()]:
        problems.append("expected/%s holds %s, and only %s is allowed" % (DATASET, sorted(os.listdir(base)), writer.as_of()))
    target = writer.folder(root)
    names = sorted(name[: -len(".json")] for name in os.listdir(target) if name.endswith(".json"))
    for owner in owners_with_figures():
        if owner not in names:
            problems.append("%s has figures but expected/%s/%s/%s.json does not exist" % (owner, DATASET, writer.as_of(), owner))
    for name in names:
        if name not in owners_with_figures():
            problems.append("expected/%s/%s/%s.json is the file of no owner" % (DATASET, writer.as_of(), name))
    return problems


def figure_difference(root, made):
    """None when every figure of every file under root equals the worked one exactly and in file order, and the bytes are the helper's
    text; else the message naming <owner>/<name> and the file."""
    names = sorted(made)
    found = expected.read(os.path.join(root, "expected"), DATASET, writer.as_of(), names)
    if [entry["owner"] for entry in found] != names:
        return "the files of %s are not all there" % names
    for entry in found:
        have, want = list(entry["figures"]), list(made[entry["owner"]])
        if have != want:
            at = next((i for i in range(min(len(have), len(want))) if have[i] != want[i]), min(len(have), len(want)))
            return "%s/%s: the figures of %s are not the worked ones, in the worked order" % (
                entry["owner"], want[at] if at < len(want) else have[at], entry["file"])
        for name, value in entry["figures"].items():
            worked = made[entry["owner"]][name]
            if not expected.same(value, worked):
                return "%s/%s: worked %s, %s says %s" % (entry["owner"], name, worked, entry["file"], value)
        with open(os.path.join(root, entry["file"]), "rb") as handle:
            if handle.read() != writer.text(made[entry["owner"]]).encode("ascii"):
                return "%s: the bytes are not the helper's text of the worked figures" % entry["file"]
    return None


def groups_of(delta):
    return writer.DELTA_GROUPS if delta else writer.GROUPS


def sheet_difference(path, root=ROOT, delta=False):
    """None when the sheet at path is the main sheet (the delta sheet when delta) generated from the files under root, else the message."""
    with open(path, encoding="ascii") as handle:
        if handle.read() != writer.sheet(root, delta):
            return "%s is not the sheet generated from the files" % path
    return None


def copy_of_the_files(holder):
    """A temporary root holding a copy of expected/second."""
    target = os.path.join(holder, "expected", DATASET)
    shutil.copytree(os.path.join(EXPECTED, DATASET), target)
    return holder


class SecondExpected(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.made = writer.worked()

    def temporary(self):
        holder = tempfile.TemporaryDirectory(prefix="ocd-second-expected-")
        self.addCleanup(holder.cleanup)
        return holder.name

    def test_the_folder_holds_one_file_per_owner_and_no_other_date(self):
        self.assertEqual(owner_problems(ROOT), [])
        self.assertEqual(sorted(self.made), owners_with_figures())

    def test_a_dropped_file_fails_the_owner_set(self):
        root = copy_of_the_files(self.temporary())
        os.remove(os.path.join(writer.folder(root), "stop-buying.json"))
        self.assertEqual(
            owner_problems(root), ["stop-buying has figures but expected/second/%s/stop-buying.json does not exist" % writer.as_of()]
        )

    def test_every_figure_equals_the_rules_core_exactly_and_the_bytes_are_the_helpers(self):
        self.assertIsNone(figure_difference(ROOT, self.made))

    def test_a_changed_figure_fails_naming_the_figure_and_the_file(self):
        root = copy_of_the_files(self.temporary())
        path = os.path.join(writer.folder(root), "step-3-engine.json")
        with open(path, encoding="ascii") as handle:
            body = handle.read()
        changed, count = re.subn(r'("order-lead-time\.days": )(\d+)', lambda found: found.group(1) + str(int(found.group(2)) + 1), body, count=1)
        self.assertEqual(count, 1)
        with open(path, "w", encoding="ascii", newline="\n") as handle:
            handle.write(changed)
        worked = self.made["step-3-engine"]["order-lead-time.days"]
        self.assertEqual(
            figure_difference(root, self.made),
            "step-3-engine/order-lead-time.days: worked %s, expected/second/%s/step-3-engine.json says %d" % (worked, writer.as_of(), worked + 1),
        )

    def test_each_file_equals_its_pin(self):
        self.assertEqual(sorted(PINS), owners_with_figures())
        for owner, pinned in sorted(PINS.items()):
            with self.subTest(owner=owner):
                self.assertEqual(writer.digest(os.path.join(writer.folder(ROOT), owner + ".json")), pinned, "%s changed: a new review is needed (S-7)" % owner)

    def test_a_changed_byte_changes_the_pin(self):
        root = copy_of_the_files(self.temporary())
        self.assertEqual(writer.pins(root), PINS)
        with open(os.path.join(writer.folder(root), "shipping-rule.json"), "ab") as handle:
            handle.write(b" ")
        self.assertNotEqual(writer.pins(root)["shipping-rule"], PINS["shipping-rule"])

    def test_the_two_readers_agree_on_this_dataset_over_every_worked_figure(self):
        csv_read = csv_files.read(writer.DATASET_FOLDER)
        found = agreement.differences(writer.DATASET_FOLDER, writer.DATASET_FOLDER, EXPECTED, DATASET, inverted_query(csv_read))
        self.assertEqual(found["differences"], [])
        self.assertEqual(found["engines"], {engine: [writer.as_of()] for engine in ("step-1-engine", "step-2a-engine", "step-3-engine")})
        self.assertGreater(found["compared"], 1000)

    def test_a_changed_forecast_quantity_makes_the_readers_differ_on_a_need_figure(self):
        csv_read = csv_files.read(writer.DATASET_FOLDER)

        def change(table, rows):
            if table == "SC_Data.DemandPlan":
                for row in rows:
                    row["quantity"] = str(Decimal(row["quantity"]) + 7)

        found = agreement.differences(writer.DATASET_FOLDER, writer.DATASET_FOLDER, EXPECTED, DATASET, inverted_query(csv_read, None, change))
        self.assertTrue(any("need." in text for text in found["differences"]), found["differences"][:3])
        # The step 2a file holds 26 plain figures; the agreement compares every worked need figure, so a part's need differs too.
        self.assertTrue(any(re.search(r" need\.part\d+\.", text) for text in found["differences"]), found["differences"][:3])

    def scan(self, root, folder=EXPECTED):
        return stated_figures(
            root, folder, dataset=DATASET, dates=(writer.as_of(),), owners=sorted(self.made), tops=SCAN_TOPS, unwatched_text=CATALOG_IDS
        )

    def test_no_source_contract_or_readme_text_states_a_figure_of_the_files(self):
        self.assertEqual(self.scan(ROOT), [])

    def test_a_line_that_states_a_figure_is_found(self):
        stated = next(value for value in self.made["step-1-engine"].values() if isinstance(value, int) and len(str(abs(value))) >= 4)
        root = self.temporary()
        os.makedirs(os.path.join(root, "python"))
        with open(os.path.join(root, "python", "probe.py"), "w", encoding="ascii") as handle:
            handle.write("units = %d\n" % stated)
        self.assertEqual(self.scan(root), ["python/probe.py:1: %d" % stated])

    def sheet_text(self, delta=False):
        with open(writer.DELTA_SHEET if delta else writer.SHEET, encoding="ascii") as handle:
            return handle.read()

    def test_the_committed_sheets_are_the_generated_ones(self):
        for delta in SHEETS:
            with self.subTest(delta=delta):
                self.assertIsNone(sheet_difference(writer.DELTA_SHEET if delta else writer.SHEET, ROOT, delta))

    def test_each_sheet_stays_the_bytes_s7_approved(self):
        for delta, pin in ((False, SHEET_PIN), (True, DELTA_SHEET_PIN)):
            name = "the delta sheet" if delta else "the main sheet"
            with self.subTest(delta=delta):
                self.assertEqual(writer.digest(writer.DELTA_SHEET if delta else writer.SHEET), pin, "%s changed: it is approved (S-7)" % name)
                self.assertEqual(
                    hashlib.sha256(writer.sheet(ROOT, delta).encode("ascii")).hexdigest(),
                    pin,
                    "the code that builds %s now gives other bytes" % name,
                )

    def test_the_recipe_names_every_pin_an_owner_change_moves(self):
        intro, recipe = writer.__doc__.split("in this order:")
        self.assertRegex(intro, re.compile(r"`files` writes over the approved\s+files.*Nothing the recipe changes is committed until.*recorded", re.S))
        found = re.findall(r"^  (\d)\. (.*?)(?=^  \d\. |\Z)", recipe, re.S | re.M)
        self.assertEqual([int(number) for number, _ in found], list(range(1, 10)))
        steps = {int(number): text for number, text in found}
        for number, pattern in (
            (1, r"git rm expected/second/%s/<owner>\.json.*SHEET_OWNERS.*GROUPS" % re.escape(writer.as_of())),
            (2, r"its own sheet.*a command in main.*a pin like DELTA_SHEET_PIN.*SHEETS"),
            (3, r"GROUPS or DELTA_GROUPS"),
            (4, r"PINS of test_second_expected"),
            (5, r"git rm. its file.*reviews the new sheet"),
            (6, r"review is recorded: SHEET_PIN and DELTA_SHEET_PIN"),
            (7, r"ten-owner count"),
            (8, r"OcuDocket\.Test\.Ops\.FigureSkipTest"),
            (9, r"compare. \(exit 0\).*FigureSkipTest.*--second"),
        ):
            self.assertRegex(steps[number], re.compile(pattern, re.S), "step %d of the recipe" % number)
        for method in (
            "test_the_main_sheet_owners_are_the_ten_pinned_ones_and_the_delta_owners_are_the_rest",
            "test_each_sheet_lists_the_figures_of_its_owners_only",
        ):
            self.assertIn(method, steps[7])
            self.assertTrue(callable(getattr(SecondExpected, method, None)), method)
        self.assertIn("test_each_sheet_stays_the_bytes_s7_approved", steps[2])
        self.assertTrue(callable(getattr(SecondExpected, "test_each_sheet_stays_the_bytes_s7_approved", None)))

    def test_the_main_sheet_owners_are_the_ten_pinned_ones_and_the_delta_owners_are_the_rest(self):
        self.assertEqual(len(writer.SHEET_OWNERS), 10)
        self.assertEqual(len(set(writer.SHEET_OWNERS)), 10)
        for owner in writer.SHEET_OWNERS:
            self.assertIn(owner, PINS)
        rest = [owner for owner in owners_with_figures() if owner not in writer.SHEET_OWNERS]
        self.assertEqual(rest, ["chase-overdue-shipments"])
        self.assertEqual(sorted({owner for owner, _, _ in writer.committed(delta=True)}), rest)
        self.assertEqual(sorted({owner for owner, _, _ in writer.committed(delta=False)}), sorted(writer.SHEET_OWNERS))
        self.assertEqual(len(writer.committed()), len(writer.committed(delta=False)) + len(writer.committed(delta=True)))

    def test_the_sheets_name_the_compare_command_once_at_their_top_before_any_group(self):
        for delta in SHEETS:
            with self.subTest(delta=delta):
                text = self.sheet_text(delta)
                self.assertEqual(text.count(writer.COMPARE_COMMAND), 1)
                self.assertLess(text.index(writer.COMPARE_COMMAND), text.index("\n## 1. "))

    def test_each_sheet_groups_every_figure_of_its_owners_once_and_gives_two_or_three_spot_figures_to_each_group(self):
        for delta in SHEETS:
            text = self.sheet_text(delta)
            sections = re.split(r"(?m)^## \d+\. ", text)[1:]
            self.assertEqual(len(sections), len(groups_of(delta)))
            counted = 0
            for section in sections:
                with self.subTest(group=section.splitlines()[0], delta=delta):
                    self.assertIn(len(re.findall(r"(?m)^- `", section)), (2, 3))
                    self.assertEqual(len(re.findall(r"(?m)^Rule: [^\n]+$", section)), 1)
                    counted += int(re.search(r"(?m)^Figures in the group: (\d+)\.$", section).group(1))
            self.assertEqual(counted, len(writer.committed(delta=delta)))

    def test_each_sheet_lists_the_figures_of_its_owners_only(self):
        for delta in SHEETS:
            with self.subTest(delta=delta):
                found = re.findall(r"(?m)^- `([^/`]+)/", self.sheet_text(delta))
                self.assertTrue(found)
                for owner in found:
                    self.assertEqual(owner not in writer.SHEET_OWNERS, delta, owner)
        text = self.sheet_text(True)
        names = [name for owner, name, _ in writer.committed(delta=True)]
        self.assertEqual(len(names), 7)
        self.assertEqual(int(re.search(r"(?m)^Figures in the group: (\d+)\.$", text).group(1)), len(names))
        opening = text[: text.index("\n## 1. ")]
        added = sorted({owner for owner, _, _ in writer.committed(delta=True)})
        self.assertIn("not on `review-sheet-second-dataset.md`: %s." % ", ".join("`%s`" % owner for owner in added), opening)
        self.assertIn("(%d %s, %d figures)" % (len(added), "file" if len(added) == 1 else "files", len(names)), opening)
        self.assertIn("(%d files, %d figures in all)" % (len(owners_with_figures()), len(writer.committed())), opening)

    def test_each_spot_figure_is_on_its_sheet_once_with_its_value_its_place_and_its_rows(self):
        for delta in SHEETS:
            text = self.sheet_text(delta)
            spots = writer.spots(ROOT, delta)
            self.assertGreaterEqual(len(spots), 2 * len(groups_of(delta)))
            for title, owner, name, value, place, sources in spots:
                with self.subTest(figure="%s/%s" % (owner, name)):
                    self.assertEqual(text.count(writer.item(owner, name, value) + "\n"), 1)
                    self.assertTrue(place.startswith(("KPI", "Decision", "Task check", "Jobs strip", "The same", "Install output only")), place)
                    self.assertTrue(sources)
                    for source in sources:
                        self.assertIn("`data/second/%s` (column `%s`, %d in all)" % (source.file, source.column, len(source.keys)), text)

    def test_every_rest_path_a_spot_names_is_a_path_of_the_contract(self):
        known = set()
        for name in os.listdir(os.path.join(ROOT, "contract")):
            with open(os.path.join(ROOT, "contract", name), encoding="utf-8") as handle:
                known.update(json.load(handle).get("paths", {}))
        for delta in SHEETS:
            named = 0
            for title, owner, name, value, place, sources in writer.spots(ROOT, delta):
                for path in re.findall(r"GET (/v1/[A-Za-z/{}-]+)", place):
                    named += 1
                    with self.subTest(figure="%s/%s" % (owner, name), path=path):
                        self.assertIn(path, known)
            self.assertGreater(named, 0)

    def test_a_spot_whose_figure_is_not_what_the_engine_works_for_its_part_stops_the_sheet(self):
        root = copy_of_the_files(self.temporary())
        path = os.path.join(writer.folder(root), "order-short-parts.json")
        with open(path, encoding="ascii") as handle:
            body = handle.read()
        found = re.search(r'"order-short-parts\.part\d+\.full": (\d+)', body)
        changed = body.replace(found.group(0), found.group(0)[: -len(found.group(1))] + str(int(found.group(1)) + 1), 1)
        with open(path, "w", encoding="ascii", newline="\n") as handle:
            handle.write(changed)
        with self.assertRaises(ValueError) as caught:
            writer.spots(root)
        self.assertIn("the rows of the spot order-short-parts/", str(caught.exception))

    def test_a_delta_spot_whose_figure_is_not_what_the_rows_give_stops_the_delta_sheet(self):
        root = copy_of_the_files(self.temporary())
        path = os.path.join(writer.folder(root), "chase-overdue-shipments.json")
        with open(path, encoding="ascii") as handle:
            body = handle.read()
        found = re.search(r'"listed\.shipments": (\d+)', body)
        changed = body.replace(found.group(0), '"listed.shipments": %d' % (int(found.group(1)) + 1), 1)
        self.assertNotEqual(changed, body)
        with open(path, "w", encoding="ascii", newline="\n") as handle:
            handle.write(changed)
        with self.assertRaises(ValueError) as caught:
            writer.spots(root, True)
        self.assertIn("the rows of the spot chase-overdue-shipments/listed.shipments", str(caught.exception))
        with self.assertRaises(ValueError):
            writer.sheet(root, True)

    def test_a_delta_owner_that_no_delta_group_takes_stops_the_delta_sheet(self):
        root = copy_of_the_files(self.temporary())
        with open(os.path.join(writer.folder(root), "zz-new-owner.json"), "w", encoding="ascii", newline="\n") as handle:
            handle.write(writer.text({"extra.days": 1}))
        with self.assertRaises(ValueError) as caught:
            writer.grouped(root, True)
        self.assertIn("no rule group takes zz-new-owner/extra.days: ", str(caught.exception))
        self.assertIn("a new owner gets its own sheet (the recipe in python/tests/second_expected.py)", str(caught.exception))
        self.assertNotIn("zz-new-owner", {owner for owner, _, _ in writer.committed(root, False)})

    def test_the_sheet_command_writes_the_main_sheet_and_sheet_delta_writes_the_delta_sheet(self):
        written = []

        def fake(root=ROOT, delta=False):
            written.append(delta)
            return "sheet"

        with unittest.mock.patch.object(writer, "write_sheet", fake), contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(writer.main(["sheet"]), 0)
            self.assertEqual(writer.main(["sheet", "delta"]), 0)
        self.assertEqual(written, [False, True])
        with contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(writer.main(["sheet", "other"]), 2)

    def test_the_sheet_commands_never_change_an_existing_approved_sheet(self):
        root = copy_of_the_files(self.temporary())
        for delta in SHEETS:
            with self.subTest(delta=delta):
                path = os.path.join(root, writer.write_sheet(root, delta))
                self.assertIsNone(sheet_difference(path, root, delta))
                real_open = open
                modes = []

                def watching(file, mode="r", *args, **kwargs):
                    modes.append((os.path.abspath(os.fspath(file)), mode))
                    return real_open(file, mode, *args, **kwargs)

                with unittest.mock.patch("builtins.open", watching):
                    self.assertEqual(writer.write_sheet(root, delta), os.path.relpath(path, root))
                self.assertIn((os.path.abspath(path), "rb"), modes)
                self.assertEqual([mode for name, mode in modes if name == os.path.abspath(path) and set(mode) & set("wax+")], [])
                with open(path, "a", encoding="ascii", newline="\n") as handle:
                    handle.write("an edit\n")
                with open(path, "rb") as handle:
                    edited = handle.read()
                with self.assertRaises(ValueError) as caught:
                    writer.write_sheet(root, delta)
                self.assertIn("is approved (S-7)", str(caught.exception))
                self.assertIn(os.path.basename(path), str(caught.exception))
                self.assertIn("A change needs a recorded new review: follow the recipe in python/tests/second_expected.py.", str(caught.exception))
                with open(path, "rb") as handle:
                    self.assertEqual(handle.read(), edited)

    def test_an_approved_sheet_keeps_its_bytes_and_its_time_whatever_way_the_text_differs(self):
        """No write route reaches an existing sheet (the modification time is the witness, not the open mode), and every kind of
        difference is refused, also through a root path that is spelled another way."""
        root = copy_of_the_files(self.temporary())
        for delta in SHEETS:
            path = os.path.join(root, writer.write_sheet(root, delta))
            with open(path, "rb") as handle:
                approved = handle.read()
            os.utime(path, ns=(10**9, 10**9))
            self.assertEqual(writer.write_sheet(root, delta), os.path.relpath(path, root))
            self.assertEqual(os.stat(path).st_mtime_ns, 10**9, "an identical sheet was written again")
            for label, other in (
                ("empty", b""),
                ("cut short", approved[:-1]),
                ("longer", approved + b"\n"),
                ("CRLF", approved.replace(b"\n", b"\r\n")),
                ("one byte changed", approved[:-2] + bytes([approved[-2] ^ 1]) + approved[-1:]),
            ):
                with self.subTest(delta=delta, difference=label):
                    with open(path, "wb") as handle:
                        handle.write(other)
                    os.utime(path, ns=(10**9, 10**9))
                    for spelled in (root, os.path.join(root, "expected", ".."), os.path.join(root, ".") + os.sep):
                        with self.assertRaises(ValueError) as caught:
                            writer.write_sheet(spelled, delta)
                        self.assertIn("is approved (S-7)", str(caught.exception))
                        self.assertIn(os.path.basename(path), str(caught.exception))
                        with open(path, "rb") as handle:
                            self.assertEqual(handle.read(), other)
                        self.assertEqual(os.stat(path).st_mtime_ns, 10**9, "a refused sheet was touched")

    def test_every_row_key_the_sheets_name_exists_in_the_csv_file_it_names(self):
        for delta in SHEETS:
            for title, owner, name, value, place, sources in writer.spots(ROOT, delta):
                self.assertTrue(any(source.keys for source in sources), "%s/%s names no row" % (owner, name))
                for source in sources:
                    with self.subTest(figure="%s/%s" % (owner, name), file=source.file):
                        with open(os.path.join(writer.DATASET_FOLDER, source.file), newline="", encoding="utf-8") as handle:
                            reader = csv.DictReader(handle)
                            self.assertIn(source.column, reader.fieldnames)
                            present = {row[source.column] for row in reader}
                        self.assertEqual([key for key in source.keys if key not in present], [])
                        self.assertEqual(len(set(source.keys)), len(source.keys))

    def test_a_derivation_whose_rows_do_not_give_the_value_is_not_the_figures_value(self):
        values = [value for _, _, value in writer.committed()]
        whole = next(value for value in values if isinstance(value, int))
        share = next(value for value in values if isinstance(value, str) and re.fullmatch(r"\d+\.\d", value))
        day = next(value for value in values if isinstance(value, str) and re.fullmatch(r"\d{4}-\d{2}-\d{2}", value))
        self.assertTrue(writer.agrees(whole, Decimal(whole)))
        self.assertTrue(writer.agrees(share, Decimal(share) + Decimal("0.04")))
        self.assertTrue(writer.agrees(day, day))
        with self.assertRaises(ValueError):
            writer.agrees(whole, None)
        self.assertFalse(writer.agrees(whole, Decimal(whole) + 1))
        self.assertFalse(writer.agrees(share, Decimal(share) + Decimal("0.1")))
        self.assertFalse(writer.agrees(day, day[:-1] + "x"))

    def test_a_changed_value_on_the_sheet_is_not_the_generated_sheet(self):
        committed = self.sheet_text()
        owner, name, value = writer.spots()[0][1:4]
        changed = committed.replace(writer.item(owner, name, value), writer.item(owner, name, "changed"), 1)
        self.assertNotEqual(changed, committed)
        path = os.path.join(self.temporary(), "sheet.md")
        with open(path, "w", encoding="ascii", newline="\n") as handle:
            handle.write(changed)
        self.assertEqual(sheet_difference(path), "%s is not the sheet generated from the files" % path)

    def compare(self, *arguments):
        return subprocess.run(
            [sys.executable, "-B", "-m", "tests.second_expected", "compare", *arguments],
            cwd=os.path.join(ROOT, "python"),
            env=dict(os.environ, PYTHONDONTWRITEBYTECODE="1"),
            capture_output=True,
            text=True,
            check=False,
        )

    def test_the_compare_command_prints_every_figure_with_both_values_and_all_match(self):
        done = self.compare()
        self.assertEqual((done.returncode, done.stderr), (0, ""))
        lines = done.stdout.splitlines()
        figures = writer.committed()
        self.assertEqual(len(figures), sum(len(entries) for entries in self.made.values()))
        self.assertEqual(lines[-1], "%d of %d match" % (len(figures), len(figures)))
        self.assertEqual(len(lines), len(figures) + 1)
        for line, (owner, name, value) in zip(lines, figures):
            self.assertEqual(
                line, "%s/%s: engine %s, file %s: match" % (owner, name, writer.render(self.made[owner][name]), writer.render(value))
            )

    def test_a_changed_expected_value_makes_the_compare_command_fail_naming_the_figure(self):
        root = copy_of_the_files(self.temporary())
        path = os.path.join(writer.folder(root), "step-3-engine.json")
        with open(path, encoding="ascii") as handle:
            body = handle.read()
        worked = self.made["step-3-engine"]["order-lead-time.days"]
        changed = body.replace('"order-lead-time.days": %d' % worked, '"order-lead-time.days": %d' % (worked + 1), 1)
        self.assertNotEqual(changed, body)
        with open(path, "w", encoding="ascii", newline="\n") as handle:
            handle.write(changed)
        done = self.compare(root)
        self.assertNotEqual(done.returncode, 0)
        self.assertIn(
            "step-3-engine/order-lead-time.days: engine %d, file %d: DIFFERENT" % (worked, worked + 1), done.stdout.splitlines()
        )
        self.assertIn("step-3-engine/order-lead-time.days", done.stderr)
        self.assertIn("%d of %d match" % (len(writer.committed()) - 1, len(writer.committed())), done.stdout)

    def test_a_figure_the_file_lacks_or_the_engine_does_not_work_makes_the_compare_command_fail_naming_it(self):
        root = copy_of_the_files(self.temporary())
        path = os.path.join(writer.folder(root), "step-3-engine.json")
        with open(path, encoding="ascii") as handle:
            figures = json.load(handle)["figures"]
        dropped = next(iter(figures))
        del figures[dropped]
        figures["zz-not-worked.days"] = 1
        with open(path, "w", encoding="ascii", newline="\n") as handle:
            handle.write(json.dumps({"figures": figures}, indent=2) + "\n")
        done = self.compare(root)
        self.assertEqual(done.returncode, 1)
        lines = done.stdout.splitlines()
        self.assertIn("step-3-engine/zz-not-worked.days: engine (not worked), file 1: DIFFERENT", lines)
        self.assertTrue(any(line.startswith("step-3-engine/%s: engine " % dropped) and line.endswith("file (not in the file): DIFFERENT") for line in lines))
        self.assertIn("step-3-engine/%s" % dropped, done.stderr)
        self.assertIn("step-3-engine/zz-not-worked.days", done.stderr)

    def test_the_commands_write_the_committed_files_and_sheet(self):
        root = self.temporary()
        written = writer.files(root)
        self.assertEqual(sorted(written), sorted(os.path.relpath(os.path.join(writer.folder(ROOT), name), ROOT) for name in os.listdir(writer.folder(ROOT))))
        self.assertEqual(writer.pins(root), writer.pins(ROOT))
        self.assertEqual(writer.write_sheet(root), os.path.relpath(writer.SHEET, ROOT))
        self.assertIsNone(sheet_difference(os.path.join(root, os.path.relpath(writer.SHEET, ROOT)), root))
        self.assertEqual(writer.write_sheet(root, True), os.path.relpath(writer.DELTA_SHEET, ROOT))
        self.assertIsNone(sheet_difference(os.path.join(root, os.path.relpath(writer.DELTA_SHEET, ROOT)), root, True))
        self.assertIsNone(sheet_difference(writer.SHEET))
        self.assertIsNone(sheet_difference(writer.DELTA_SHEET, ROOT, True))

    def test_a_dropped_figure_fails_naming_the_figure_and_the_file(self):
        root = copy_of_the_files(self.temporary())
        path = os.path.join(writer.folder(root), "step-3-engine.json")
        with open(path, encoding="ascii") as handle:
            figures = json.load(handle)["figures"]
        dropped = next(iter(figures))
        del figures[dropped]
        with open(path, "w", encoding="ascii", newline="\n") as handle:
            handle.write(writer.text(figures))
        self.assertEqual(
            figure_difference(root, self.made),
            "step-3-engine/%s: the figures of expected/second/%s/step-3-engine.json are not the worked ones, in the worked order" % (dropped, writer.as_of()),
        )

    def probe(self, relative, line):
        root = self.temporary()
        os.makedirs(os.path.join(root, os.path.dirname(relative)))
        with open(os.path.join(root, relative), "w", encoding="ascii") as handle:
            handle.write(line)
        return self.scan(root)

    def test_a_readme_contract_or_class_line_that_states_a_figure_is_found(self):
        stated = next(value for value in self.made["step-1-engine"].values() if isinstance(value, int) and len(str(abs(value))) >= 4)
        for relative, line in (
            (os.path.join("docs", "readme", "probe.md"), "The count is %d.\n" % stated),
            (os.path.join("docs", "details", "probe.md"), "The count is %d.\n" % stated),
            (os.path.join("contract", "probe.json"), '{"n": %d}\n' % stated),
            (os.path.join("src", "OcuDocket", "Probe.cls"), "Parameter N = %d;\n" % stated),
        ):
            with self.subTest(path=relative):
                self.assertEqual(self.probe(relative, line), ["%s:1: %d" % (relative.replace(os.sep, "/"), stated)])

    def test_a_catalog_id_that_is_a_figure_is_never_watched(self):
        ids = [value for entries in self.made.values() for value in entries.values() if isinstance(value, str) and CATALOG_IDS.fullmatch(value)]
        self.assertTrue(ids, "no figure of the files is a catalog id, so the pattern is not pinned")
        self.assertEqual(self.probe(os.path.join("python", "probe.py"), "ids = %r\n" % ids[0]), [])


class ReadmeWatch(unittest.TestCase):
    """ci/readme.py watches the supplied dataset's figures for an unmarked number, and no other dataset's."""

    def run_check(self, dataset, number):
        holder = tempfile.TemporaryDirectory(prefix="ocd-second-readme-")
        self.addCleanup(holder.cleanup)
        root = holder.name
        for name in ("python", "src"):
            os.symlink(os.path.join(ROOT, name), os.path.join(root, name))
        os.makedirs(os.path.join(root, "release"))
        with open(os.path.join(root, "release", "steps"), "w", encoding="ascii") as handle:
            handle.write("1\n2a\n3\n")
        os.makedirs(os.path.join(root, "docs", "readme"))
        with open(os.path.join(root, "docs", "readme", "99-probe.md"), "w", encoding="ascii") as handle:
            handle.write("## Probe\n\nThe answer is %s.\n" % number)
        target = os.path.join(root, "expected", dataset, writer.as_of())
        os.makedirs(target)
        with open(os.path.join(target, "step-1-engine.json"), "w", encoding="ascii", newline="\n") as handle:
            handle.write(writer.text({"stock.on-hand.units": int(number)}))
        done = subprocess.run(
            [sys.executable, "-I", "-B", os.path.join(ROOT, "ci", "readme.py"), "check", root], capture_output=True, text=True, check=False
        )
        return done.returncode, done.stdout

    def test_a_number_that_is_only_a_second_figure_passes_and_the_same_number_as_a_supplied_figure_fails(self):
        number = str(next(value for value in writer.worked()["step-1-engine"].values() if isinstance(value, int) and len(str(abs(value))) >= 4))
        code, out = self.run_check(DATASET, number)
        self.assertEqual((code, out.count("FAIL")), (0, 0), out)
        code, out = self.run_check("supplied", number)
        self.assertEqual(code, 1, out)
        self.assertIn("docs/readme/99-probe.md:3: the number %s equals a reference figure and has no expected marker" % number, out)


if __name__ == "__main__":
    unittest.main()
