"""Tier 1: the reference figures of step 1 and step 3 (AD-21, check a). The engine's figures, worked over the supplied dataset through
the CSV reader (the host cache that `python3 -I ci/dataset.py fetch` fills), must equal expected/supplied/<as-of>/step-1-engine.json
and step-3-engine.json, and no source file may state a figure of those files (nor a need, supply or decision-order money at risk
figure of step 2a's file). The scan watches the figures that are long numbers, decimals or ids, in step 3's file as in step 1's. The
contract's examples are tied to the files: a part a contract file names is named by no expected file, and a decision object of an
example dated as an expected file's date holds that file's deadline and money at risk. A failure names the figure and the file."""
import json
import os
import re
import shutil
import tempfile
import unittest
from datetime import date, timedelta
from decimal import Decimal, InvalidOperation

from ocudocket.engine import figures as engine_figures
from ocudocket.engine import figures_2a, figures_3
from ocudocket.engine import stock
from ocudocket.kinds import move_suppliers, order_short_parts, short_today, stop_buying
from ocudocket_io import csv_files, expected, manifest
from tests import dataset_cache

ROOT = dataset_cache.ROOT
EXPECTED = os.path.join(ROOT, "expected")
OWNER = engine_figures.OWNER
STOP_BUYING = stop_buying.KIND
SHORT_TODAY = short_today.KIND
MOVE_SUPPLIERS = move_suppliers.KIND
ORDER_SHORT_PARTS = order_short_parts.KIND
DATASET = "supplied"
DATES = ("2026-12-11", "2026-12-14")


def parts_in(entries):
    """Every part id (PART<n>) that a string value of the entries' figures holds, a list of ids such as supply.short.parts included."""
    found = set()
    for entry in entries:
        for value in entry["figures"].values():
            if isinstance(value, str):
                found |= set(PART_ID.findall(value))
    return found


def parts_named_by_the_files(folder):
    """The parts that a step-1-engine, step-2a-engine or step-3-engine file of either date names, in a text or in a list of ids."""
    found = set()
    for as_of in DATES:
        found |= parts_in(expected.read(folder, DATASET, as_of, [OWNER, figures_2a.OWNER, figures_3.OWNER]))
    return found


def contract_files(root):
    folder = os.path.join(root, "contract")
    return [name for name in sorted(os.listdir(folder)) if name.endswith(".json")]


def parts_named_by_the_contract(root):
    found = set()
    for name in contract_files(root):
        with open(os.path.join(root, "contract", name), encoding="utf-8") as handle:
            found |= set(PART_ID.findall(handle.read()))
    return found


def part_problems(root, folder, tables):
    """The messages for every part a contract file under root names that the dataset does not hold, that has no lot, or that an
    expected file under folder names (a step 1 text, or an id in a step 2a list)."""
    parts = {row["ID"] for row in tables["SC_Data.Product"] if row["Type"] == "Part"}
    stocked = {row["ProductId"] for row in tables["SC_Data.ProductInventory"]}
    named = parts_named_by_the_files(folder)
    problems = []
    for name in contract_files(root):
        with open(os.path.join(root, "contract", name), encoding="utf-8") as handle:
            found = sorted(set(PART_ID.findall(handle.read())))
        for part in found:
            if part not in parts:
                problems.append("contract/%s names %s, a part the dataset does not hold" % (name, part))
            elif part not in stocked:
                problems.append("contract/%s names %s, a part with no lot" % (name, part))
            if part in named:
                problems.append("contract/%s names %s, a part that an expected file names" % (name, part))
    return problems


def decision_figures(folder):
    """{as-of: {kind: {"deadline": text, "money-at-risk": text}}} from the decision-order figures of the step-2a-engine files."""
    found = {}
    for as_of in DATES:
        for entry in expected.read(folder, DATASET, as_of, [figures_2a.OWNER]):
            for name, value in entry["figures"].items():
                match = DECISION_FIGURE.fullmatch(name)
                if match:
                    found.setdefault(as_of, {}).setdefault(match.group(1), {})[match.group(2)] = value
    return found


def decision_differences(root, folder):
    """(checked, problems): the number of decision objects found, and a message for each deadline or moneyAtRisk.value that differs
    from the decision-order figure of the kind (the uid before its two underscores) for the as-of date of its example. A decision
    object is an object with a uid and a deadline or a moneyAtRisk, under an object whose asOf is a date of DATES (the nearest
    asOf counts) in a contract/*.json file under root."""
    figures = decision_figures(folder)
    problems = []
    checked = [0]

    def walk(node, name, as_of):
        if isinstance(node, dict):
            if isinstance(node.get("asOf"), str):
                as_of = node["asOf"]
            if as_of in DATES and isinstance(node.get("uid"), str) and ("deadline" in node or "moneyAtRisk" in node):
                checked[0] += 1
                kind = node["uid"].split("__")[0]
                stated = figures.get(as_of, {}).get(kind)
                money = node.get("moneyAtRisk")
                for field, given, key in (("deadline", node.get("deadline"), "deadline"), ("moneyAtRisk.value", money.get("value") if isinstance(money, dict) else money, "money-at-risk")):
                    if given is None:
                        continue
                    want = None if stated is None else stated.get(key)
                    if want is None:
                        problems.append("contract/%s: %s: no decision-order.%s.%s figure for %s" % (name, node["uid"], kind, key, as_of))
                    elif given != want:
                        problems.append("contract/%s: %s: %s is %s, and decision-order.%s.%s of %s says %s" % (name, node["uid"], field, given, kind, key, as_of, want))
            for value in node.values():
                walk(value, name, as_of)
        elif isinstance(node, list):
            for value in node:
                walk(value, name, as_of)

    for name in contract_files(root):
        with open(os.path.join(root, "contract", name), encoding="utf-8") as handle:
            walk(json.load(handle), name, None)
    return checked[0], problems


def tables_of_the_dataset():
    return csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())


def difference(folder, as_of, tables, engine=engine_figures):
    """None when every figure of the as-of date's file of the engine (step 1's by default, or figures_3) under folder equals the
    worked one, else the failure message '<owner>/<name>: worked <w>, <file> says <e>'."""
    found = expected.read(folder, DATASET, as_of, [engine.OWNER])
    if len(found) != 1:
        return "%s: no file under %s for %s" % (engine.OWNER, folder, as_of)
    worked = {engine.OWNER: engine.worked(tables, {"asOf": as_of, "horizon": manifest.load(dataset_cache.SUPPLIED)["horizon"]}, found[0]["figures"])}
    result = expected.check(found, worked)
    if result["difference"] is None:
        return None
    item = result["difference"]
    return "%s: worked %s, %s says %s" % (item["figure"], item["worked"], item["file"], item["expected"])


PART_ID = re.compile(r"PART\d+")
DECISION_FIGURE = re.compile(r"decision-order\.([a-z0-9-]+)\.(deadline|money-at-risk)")
NUMBER = re.compile(r"(?<![\w.])\d+(?:,\d{3})*(?:\.\d+)?(?![\w])")


def significant(number):
    try:
        return len(Decimal(number).normalize().as_tuple().digits)
    except InvalidOperation:
        return 0


# The contract examples and a few format and shape fixtures state some of step 2a's supply figures as examples of a shape, not as
# engine answers (Story 9.1 built the examples from the PRD's figures). Each file lists the figure names it may state; a token is
# allowed only on a listed path and only when every watched figure of its value is listed for that path, and an entry that no line
# uses fails test_every_example_entry_is_used.
EXAMPLES = {
    "contract/decisions.json": (
        "decision-order.shipping-rule.money-at-risk",
        "decision-order.stop-buying.money-at-risk",
        "stop-buying.after.value",
        "stop-buying.stoppable.units",
        "stop-buying.stoppable.value",
        "supply.covered.on-order.units",
        "supply.covered.on-order.value",
        "supply.saves.14.units",
        "supply.saves.14.value",
        "supply.saves.7.units",
        "supply.saves.7.value",
        "supply.saves.0.units",
        "supply.saves.0.value",
    ),
    "contract/settings.json": (
        "decision-order.shipping-rule.money-at-risk",
        "supply.saves.14.units",
        "supply.saves.14.value",
        "supply.saves.7.units",
        "supply.saves.7.value",
        "supply.saves.0.units",
        "supply.saves.0.value",
    ),
    "python/tests/test_items.py": (
        "decision-order.stop-buying.money-at-risk",
        "stop-buying.after.value",
        "stop-buying.stoppable.units",
        "stop-buying.stoppable.value",
        "supply.covered.on-order.value",
    ),
    "python/tests/test_readme_whole_entry.py": (
        "decision-order.stop-buying.money-at-risk",
        "stop-buying.after.value",
        "stop-buying.stoppable.value",
        "supply.covered.on-order.value",
    ),
    "src/OcuDocket/Test/Product/CandidateKpiFixture.cls": (
        "decision-order.stop-buying.money-at-risk",
        "stop-buying.after.value",
        "stop-buying.stoppable.value",
        "supply.covered.on-order.value",
    ),
    "src/OcuDocket/Test/Flow/ShapeTest.cls": (
        "decision-order.stop-buying.money-at-risk",
        "stop-buying.after.value",
        "stop-buying.stoppable.value",
        "supply.covered.on-order.value",
    ),
    "src/OcuDocket/Test/Store/DecisionLogTest.cls": ("stop-buying.after.value",),
    "src/OcuDocket/Test/Text/FormatterTest.cls": ("decision-order.shipping-rule.money-at-risk", "supply.saves.0.value"),
    "src/OcuDocket/Text/Formatter.cls": ("decision-order.shipping-rule.money-at-risk", "supply.saves.0.value"),
}


def is_money_at_risk(name):
    """Whether the figure name is a decision-order money at risk (decision-order.<kind>.money-at-risk). The other decision-order
    figures are kind ids, ranks, groups and dates, which every file names."""
    found = DECISION_FIGURE.fullmatch(name)
    return found is not None and found.group(2) == "money-at-risk"


SUFFIXES = {"python": ".py", os.path.join("src", "OcuDocket"): ".cls", "contract": ".json", os.path.join("docs", "readme"): ".md", os.path.join("docs", "details"): ".md"}
TOPS = ("python", os.path.join("src", "OcuDocket"), "contract")
OWNERS = (OWNER, figures_2a.OWNER, figures_3.OWNER, STOP_BUYING, SHORT_TODAY, MOVE_SUPPLIERS, ORDER_SHORT_PARTS)


def stated_figures(root, folder, examples=None, used=None, dataset=DATASET, dates=DATES, owners=OWNERS, tops=TOPS, unwatched_text=None):
    """['<file>:<line>: <figure>'] for every figure of a step-1-engine or step-3-engine file, and every need, supply and decision-order money at risk
    figure of a step-2a-engine file, under folder that a line of python/**/*.py, src/OcuDocket/**/*.cls or contract/*.json under root states: a number equal
    to an integer figure of 4 or more digits or to a decimal string of 3 or more significant digits (a comma and a dollar sign are
    stripped first), or the whole text of a string figure that is neither a number nor a date, such as a lot uid or a part id.
    examples is {<path under root>: (<figure name>, ...)}: a number on a listed path is left out when every watched figure of its
    value is listed for that path (a text is never left out). The (path, name) pairs that left a line out are added to used, a
    set, when it is given. The keyword parameters default to the supplied dataset's behavior: dataset and dates name the files
    under folder, owners the files read, tops the folders of root scanned (a key of SUFFIXES, each with its file suffix), and
    unwatched_text, a compiled pattern, leaves out a string value that it matches whole (an id the datasets share)."""
    examples = examples or {}
    watched = {}
    texts = {}
    for as_of in dates:
        for entry in expected.read(folder, dataset, as_of, list(owners)):
            for name, value in entry["figures"].items():
                if entry["owner"] == figures_2a.OWNER and not name.startswith((figures_2a.NEED, figures_2a.SUPPLY)) and not is_money_at_risk(name):
                    continue
                if isinstance(value, int) and len(str(abs(value))) >= 4:
                    watched.setdefault(Decimal(value), set()).add(name)
                elif isinstance(value, str) and re.fullmatch(r"-?\d+\.\d+", value) and significant(value) >= 3:
                    watched.setdefault(Decimal(value), set()).add(name)
                elif isinstance(value, str) and value and not re.fullmatch(r"-?\d+(\.\d+)?|\d{4}-\d{2}-\d{2}", value) and not (unwatched_text is not None and unwatched_text.fullmatch(value)):
                    texts.setdefault(value, set()).add(name)
    words = [(text, re.compile(r"(?<![\w-])" + re.escape(text) + r"(?![\w-])")) for text in sorted(texts)]
    found = []
    for top, suffix in [(top, SUFFIXES[top]) for top in tops]:
        for folder_path, dirs, names in os.walk(os.path.join(root, top)):
            dirs[:] = [d for d in dirs if d != "__pycache__"]
            for name in sorted(names):
                if not name.endswith(suffix):
                    continue
                path = os.path.join(folder_path, name)
                relative = os.path.relpath(path, root)
                with open(path, encoding="utf-8") as handle:
                    for number, line in enumerate(handle, 1):
                        for token in NUMBER.findall(line.replace("$", "")):
                            figure_names = watched.get(Decimal(token.replace(",", "")))
                            if figure_names is None:
                                continue
                            if figure_names <= set(examples.get(relative, ())):
                                if used is not None:
                                    used.update((relative, figure) for figure in figure_names)
                                continue
                            found.append("%s:%d: %s" % (relative, number, token))
                        found += ["%s:%d: %s" % (relative, number, text) for text, word in words if word.search(line)]
    return found


class ReferenceFiguresTest(unittest.TestCase):
    def test_the_engine_equals_the_expected_file_of_each_date(self):
        tables = tables_of_the_dataset()
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                self.assertIsNone(difference(EXPECTED, as_of, tables))

    def test_each_file_holds_stock_delivery_figures_and_the_next_expiring_case_of_its_date(self):
        for as_of in DATES:
            found = expected.read(EXPECTED, DATASET, as_of, [OWNER])
            self.assertEqual([entry["file"] for entry in found], ["expected/supplied/%s/%s.json" % (as_of, OWNER)])
            names = set(found[0]["figures"])
            self.assertTrue({"stock.on-hand.lots", "stock.expired.units", "stock.shippable.21.value", "stock.expiring.30.share"} <= names)
            self.assertEqual("stock.shippable.14.units" in names, as_of == DATES[0])
            self.assertTrue(
                {
                    "on-time.sup-0001.delivered",
                    "on-time.sup-0006.on-time",
                    "on-time.sup-0003.share",
                    "delivery.longest-days",
                    "shipments.on-the-way.value",
                    "shipments.overdue.units",
                }
                <= names,
                as_of,
            )
            self.assertEqual(len([name for name in names if name.startswith("on-time.") and name.endswith(".share")]), 6)
        first = expected.read(EXPECTED, DATASET, DATES[0], [OWNER])[0]["figures"]
        second = expected.read(EXPECTED, DATASET, DATES[1], [OWNER])[0]["figures"]
        self.assertEqual(first["next-expiring.found.minimum-days"], stock.DEFAULT_MINIMUM_DAYS)
        self.assertTrue(any(name.startswith("next-expiring.none.") for name in second))
        self.assertTrue(
            {
                "stock.expiring.21.share-with-expired",
                "next-expiring.found.cutoff",
                "next-expiring.found.skipped-empty.1.uid",
                "next-expiring.cutoff-1.part",
                "next-expiring.cutoff-2.part",
                "next-expiring.cutoff-3.part",
            }
            <= set(first)
        )
        self.assertTrue(
            {"stock.expiring.21.share-with-expired", "next-expiring.none.cutoff", "next-expiring.none.skipped-too-soon.1.uid"} <= set(second)
            and "next-expiring.none.skipped-expired.1.uid" in second
        )

    def test_each_case_lists_as_many_skipped_lots_as_it_counts_and_its_cutoff_is_the_date_plus_the_minimum_days(self):
        for as_of in DATES:
            figures_of_file = expected.read(EXPECTED, DATASET, as_of, [OWNER])[0]["figures"]
            cases = [match.group(1) for match in map(engine_figures.CASE_PART.fullmatch, figures_of_file) if match]
            self.assertTrue(cases, as_of)
            for case in cases:
                prefix = "next-expiring.%s." % case
                with self.subTest(as_of=as_of, case=case):
                    self.assertEqual(figures_of_file[prefix + "as-of"], as_of)
                    days = figures_of_file[prefix + "minimum-days"]
                    self.assertEqual(figures_of_file[prefix + "cutoff"], (date.fromisoformat(as_of) + timedelta(days=days)).isoformat())
                    for _, word in engine_figures.REASON_NAMES:
                        pattern = re.escape(prefix) + "skipped-" + word + r"\.(\d+)\.uid"
                        listed = sorted(int(match.group(1)) for match in map(re.compile(pattern).fullmatch, figures_of_file) if match)
                        self.assertEqual(listed, list(range(1, figures_of_file[prefix + "skipped-" + word] + 1)), word)
                        for index in listed:
                            for field in ("units", "expiry"):
                                self.assertIn("%sskipped-%s.%d.%s" % (prefix, word, index, field), figures_of_file)

    def test_the_next_expiring_cases_come_from_the_file_and_the_zero_lot_is_counted_as_empty(self):
        tables = tables_of_the_dataset()
        lots = stock.inventory_lots(tables)
        first = expected.read(EXPECTED, DATASET, DATES[0], [OWNER])[0]["figures"]
        part = first["next-expiring.found.part"]
        found = stock.next_expiring_lot(lots, part, DATES[0])
        self.assertIsNotNone(found["lot"])
        empty = [lot for lot in lots if lot["part"] == part and lot["units"] == 0]
        self.assertTrue(empty, "the found case's part has no lot of quantity 0")
        self.assertEqual(found["skipped"]["empty"], len(empty))
        second = expected.read(EXPECTED, DATASET, DATES[1], [OWNER])[0]["figures"]
        none = stock.next_expiring_lot(lots, second["next-expiring.none.part"], DATES[1], second["next-expiring.none.minimum-days"])
        self.assertIsNone(none["lot"])

    def test_a_changed_value_fails_naming_the_figure_and_the_file(self):
        tables = tables_of_the_dataset()
        folder = tempfile.mkdtemp(prefix="ocd-reference-")
        try:
            copy = os.path.join(folder, "expected")
            shutil.copytree(EXPECTED, copy)
            path = os.path.join(copy, DATASET, DATES[0], OWNER + ".json")
            with open(path, encoding="utf-8") as handle:
                text = handle.read()
            self.assertRegex(text, r'"stock.on-hand.units": \d+')
            worked = expected.read(EXPECTED, DATASET, DATES[0], [OWNER])[0]["figures"]["stock.on-hand.units"]
            with open(path, "w", encoding="utf-8", newline="\n") as handle:
                handle.write(re.sub(r'("stock.on-hand.units": )\d+', r"\g<1>%d" % (worked + 1), text, count=1))
            self.assertEqual(
                difference(copy, DATES[0], tables),
                "step-1-engine/stock.on-hand.units: worked %d, expected/supplied/%s/step-1-engine.json says %d" % (worked, DATES[0], worked + 1),
            )
            self.assertIsNone(difference(copy, DATES[1], tables))
        finally:
            shutil.rmtree(folder)

    def test_the_step_3_engine_file_of_each_date_is_reproduced_exactly(self):
        tables = tables_of_the_dataset()
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                self.assertIsNone(difference(EXPECTED, as_of, tables, figures_3))
                self.assertEqual(
                    [entry["file"] for entry in expected.read(EXPECTED, DATASET, as_of, [figures_3.OWNER])],
                    ["expected/supplied/%s/step-3-engine.json" % as_of],
                )

    def test_a_changed_step_3_value_fails_naming_the_figure_and_the_file(self):
        tables = tables_of_the_dataset()
        folder = tempfile.mkdtemp(prefix="ocd-reference-")
        try:
            copy = os.path.join(folder, "expected")
            shutil.copytree(EXPECTED, copy)
            path = os.path.join(copy, DATASET, DATES[0], figures_3.OWNER + ".json")
            with open(path, encoding="utf-8") as handle:
                text = handle.read()
            worked = expected.read(EXPECTED, DATASET, DATES[0], [figures_3.OWNER])[0]["figures"]["order-lead-time.days"]
            self.assertRegex(text, r'"order-lead-time.days": \d+')
            with open(path, "w", encoding="utf-8", newline="\n") as handle:
                handle.write(re.sub(r'("order-lead-time.days": )\d+', r"\g<1>%d" % (worked + 1), text, count=1))
            self.assertEqual(
                difference(copy, DATES[0], tables, figures_3),
                "step-3-engine/order-lead-time.days: worked %d, expected/supplied/%s/step-3-engine.json says %d" % (worked, DATES[0], worked + 1),
            )
            self.assertIsNone(difference(copy, DATES[1], tables, figures_3))
        finally:
            shutil.rmtree(folder)

    def test_the_scan_watches_the_step_3_figures_and_the_step_3_parts_are_named_by_the_files(self):
        given = expected.read(EXPECTED, DATASET, DATES[0], [figures_3.OWNER])[0]["figures"]
        part = given["short-today.parts"]
        self.assertRegex(part, r"^PART\d+$")
        self.assertIn(part, parts_in(expected.read(EXPECTED, DATASET, DATES[0], [figures_3.OWNER])))
        self.assertIn(part, parts_named_by_the_files(EXPECTED))
        folder = tempfile.mkdtemp(prefix="ocd-reference-")
        try:
            os.makedirs(os.path.join(folder, "python"))
            with open(os.path.join(folder, "python", "probe.py"), "w", encoding="utf-8") as handle:
                handle.write("chosen = \"%s\"\n" % given["supplier-choice.supplier"])
            self.assertEqual(stated_figures(folder, EXPECTED), ["python/probe.py:1: %s" % given["supplier-choice.supplier"]])
        finally:
            shutil.rmtree(folder)

    def test_a_changed_case_output_fails_naming_the_case(self):
        tables = tables_of_the_dataset()
        folder = tempfile.mkdtemp(prefix="ocd-reference-")
        try:
            copy = os.path.join(folder, "expected")
            shutil.copytree(EXPECTED, copy)
            path = os.path.join(copy, DATASET, DATES[1], OWNER + ".json")
            with open(path, encoding="utf-8") as handle:
                text = handle.read()
            self.assertIn('"next-expiring.none.skipped-too-soon": ', text)
            with open(path, "w", encoding="utf-8", newline="\n") as handle:
                handle.write(re.sub(r'("next-expiring.none.skipped-too-soon": )\d+', r"\g<1>0", text, count=1))
            message = difference(copy, DATES[1], tables)
            self.assertIsNotNone(message)
            self.assertTrue(message.startswith("step-1-engine/next-expiring.none.skipped-too-soon: worked "), message)
            self.assertIn("expected/supplied/%s/step-1-engine.json says 0" % DATES[1], message)
        finally:
            shutil.rmtree(folder)

    def test_no_source_file_states_a_figure_of_the_expected_files_outside_the_examples(self):
        self.assertEqual(stated_figures(ROOT, EXPECTED, EXAMPLES), [])

    def test_every_example_entry_is_used_by_a_line(self):
        used = set()
        stated_figures(ROOT, EXPECTED, EXAMPLES, used)
        listed = {(path, name) for path, names in EXAMPLES.items() for name in names}
        self.assertEqual(sorted(listed - used), [])

    def test_every_example_names_a_watched_figure_of_a_step_2a_expected_file(self):
        names = set()
        for as_of in DATES:
            for entry in expected.read(EXPECTED, DATASET, as_of, [figures_2a.OWNER, STOP_BUYING]):
                names |= set(entry["figures"])
        for path, listed in EXAMPLES.items():
            self.assertTrue(os.path.exists(os.path.join(ROOT, path)), path)
            self.assertEqual(sorted(set(listed) - names), [], path)

    def test_each_part_a_contract_file_names_is_a_part_of_the_supplied_dataset_that_no_expected_file_names(self):
        tables = tables_of_the_dataset()
        self.assertTrue(parts_named_by_the_files(EXPECTED), "the expected files name no part")
        self.assertTrue(parts_named_by_the_contract(ROOT), "no contract file gives a part example")
        self.assertEqual(part_problems(ROOT, EXPECTED, tables), [])

    def test_a_contract_part_that_only_a_step_2a_list_names_is_a_problem_naming_the_file(self):
        tables = tables_of_the_dataset()
        step_one = set()
        for as_of in DATES:
            step_one |= parts_in(expected.read(EXPECTED, DATASET, as_of, [OWNER]))
        only_2a = sorted(parts_named_by_the_files(EXPECTED) - step_one)
        self.assertTrue(only_2a, "no part is named only by a step 2a file")
        stocked = {row["ProductId"] for row in tables["SC_Data.ProductInventory"]}
        candidates = [one for one in only_2a if one in stocked]
        self.assertTrue(candidates, "no stocked part is named only by a step 2a file")
        part = candidates[0]
        folder = tempfile.mkdtemp(prefix="ocd-reference-")
        try:
            os.makedirs(os.path.join(folder, "contract"))
            with open(os.path.join(folder, "contract", "probe.json"), "w", encoding="utf-8") as handle:
                handle.write('{"example": "%s is covered"}\n' % part)
            self.assertEqual(part_problems(folder, EXPECTED, tables), ["contract/probe.json names %s, a part that an expected file names" % part])
        finally:
            shutil.rmtree(folder)

    def test_the_scan_watches_the_need_figures_and_the_money_at_risk_of_step_2a_and_no_other_decision_order_figure(self):
        figures = expected.read(EXPECTED, DATASET, DATES[0], [figures_2a.OWNER])[0]["figures"]
        units = figures["need.forecast.baskets"]
        money = figures["decision-order.stop-buying.money-at-risk"]
        folder = tempfile.mkdtemp(prefix="ocd-reference-")
        try:
            os.makedirs(os.path.join(folder, "python"))
            with open(os.path.join(folder, "python", "probe.py"), "w", encoding="utf-8") as handle:
                handle.write("need = %d\norder = %s\nkind = \"%s\"\n" % (units, money, figures["decision-order.2"]))
            self.assertEqual(stated_figures(folder, EXPECTED), ["python/probe.py:1: %d" % units, "python/probe.py:2: %s" % money])
        finally:
            shutil.rmtree(folder)

    def test_a_money_at_risk_a_line_states_is_found_and_an_example_entry_for_its_path_allows_it(self):
        figures = expected.read(EXPECTED, DATASET, DATES[0], [figures_2a.OWNER])[0]["figures"]
        money = figures["decision-order.stop-buying.money-at-risk"]
        folder = tempfile.mkdtemp(prefix="ocd-reference-")
        try:
            os.makedirs(os.path.join(folder, "src", "OcuDocket", "Test"))
            with open(os.path.join(folder, "src", "OcuDocket", "Test", "ProbeTest.cls"), "w", encoding="utf-8") as handle:
                handle.write("// at risk $%s\n" % format(Decimal(money), ",f"))
            self.assertEqual(stated_figures(folder, EXPECTED), ["src/OcuDocket/Test/ProbeTest.cls:1: %s" % format(Decimal(money), ",f")])
            used = set()
            names = ("decision-order.stop-buying.money-at-risk", "stop-buying.stoppable.value")
            examples = {"src/OcuDocket/Test/ProbeTest.cls": names}
            self.assertEqual(stated_figures(folder, EXPECTED, examples, used), [])
            self.assertEqual(used, {("src/OcuDocket/Test/ProbeTest.cls", name) for name in names})
        finally:
            shutil.rmtree(folder)

    def test_each_decision_of_a_contract_example_holds_the_deadline_and_money_at_risk_of_the_expected_file_of_its_date(self):
        checked, problems = decision_differences(ROOT, EXPECTED)
        self.assertGreaterEqual(checked, 5, "the contract holds decision examples dated as an expected file")
        self.assertEqual(problems, [])

    def test_a_changed_deadline_or_money_at_risk_in_a_contract_fails_naming_the_file_the_uid_and_the_figure(self):
        figures = decision_figures(EXPECTED)[DATES[0]]["stop-buying"]
        with open(os.path.join(ROOT, "contract", "decisions.json"), encoding="utf-8") as handle:
            text = handle.read()
        for field, key, old, new in (
            ("moneyAtRisk.value", "money-at-risk", '"value": "%s"' % figures["money-at-risk"], '"value": "%s1"' % figures["money-at-risk"]),
            ("deadline", "deadline", '"deadline": "%s"' % figures["deadline"], '"deadline": "2030-01-01"'),
        ):
            with self.subTest(field=field):
                self.assertIn(old, text)
                folder = tempfile.mkdtemp(prefix="ocd-reference-")
                try:
                    os.makedirs(os.path.join(folder, "contract"))
                    with open(os.path.join(folder, "contract", "decisions.json"), "w", encoding="utf-8", newline="\n") as handle:
                        handle.write(text.replace(old, new))
                    checked, problems = decision_differences(folder, EXPECTED)
                    self.assertGreater(checked, 0)
                    self.assertTrue(problems)
                    self.assertTrue(all(one.startswith("contract/decisions.json: stop-buying__all: %s is " % field) and "decision-order.stop-buying.%s of %s says" % (key, DATES[0]) in one for one in problems), problems)
                finally:
                    shutil.rmtree(folder)

    def test_a_decision_of_a_kind_with_no_decision_order_figure_is_a_problem_and_one_under_another_date_is_not_checked(self):
        figures = decision_figures(EXPECTED)[DATES[0]]["stop-buying"]
        decision = {"uid": "zz-unknown__all", "deadline": figures["deadline"], "moneyAtRisk": {"text": "$1.00", "value": "1.00"}}
        folder = tempfile.mkdtemp(prefix="ocd-reference-")
        try:
            os.makedirs(os.path.join(folder, "contract"))
            with open(os.path.join(folder, "contract", "probe.json"), "w", encoding="utf-8", newline="\n") as handle:
                json.dump({"examples": [{"asOf": DATES[0], "decisions": [decision]}, {"asOf": "2030-01-01", "decisions": [dict(decision, uid="stop-buying__all")]}]}, handle)
            checked, problems = decision_differences(folder, EXPECTED)
            self.assertEqual(checked, 1, "only the decision under a date of an expected file is checked")
            self.assertEqual(len(problems), 2, problems)
            self.assertTrue(all(one.startswith("contract/probe.json: zz-unknown__all: no decision-order.zz-unknown.") and DATES[0] in one for one in problems), problems)
        finally:
            shutil.rmtree(folder)

    def test_an_example_allows_a_figure_on_its_path_only_and_only_the_figures_it_lists(self):
        figures = expected.read(EXPECTED, DATASET, DATES[0], [figures_2a.OWNER])[0]["figures"]
        listed, other = figures["supply.covered.on-order.value"], figures["supply.saves.0.value"]
        examples = {"contract/probe.json": ("supply.covered.on-order.value",)}
        folder = tempfile.mkdtemp(prefix="ocd-reference-")
        try:
            os.makedirs(os.path.join(folder, "contract"))
            os.makedirs(os.path.join(folder, "python"))
            with open(os.path.join(folder, "contract", "probe.json"), "w", encoding="utf-8") as handle:
                handle.write("{\n  \"listed\": \"%s\",\n  \"other\": \"%s\"\n}\n" % (listed, other))
            with open(os.path.join(folder, "python", "probe.py"), "w", encoding="utf-8") as handle:
                handle.write("listed = \"%s\"\n" % listed)
            used = set()
            self.assertEqual(
                stated_figures(folder, EXPECTED, examples, used),
                ["python/probe.py:1: %s" % listed, "contract/probe.json:3: %s" % other],
            )
            self.assertEqual(used, {("contract/probe.json", "supply.covered.on-order.value")})
            self.assertEqual(len(stated_figures(folder, EXPECTED)), 3)
        finally:
            shutil.rmtree(folder)

    def test_an_entry_no_line_uses_is_not_in_the_used_set(self):
        figures = expected.read(EXPECTED, DATASET, DATES[0], [figures_2a.OWNER])[0]["figures"]
        folder = tempfile.mkdtemp(prefix="ocd-reference-")
        try:
            os.makedirs(os.path.join(folder, "contract"))
            with open(os.path.join(folder, "contract", "probe.json"), "w", encoding="utf-8") as handle:
                handle.write("{\"listed\": \"%s\"}\n" % figures["supply.covered.on-order.value"])
            examples = {"contract/probe.json": ("supply.covered.on-order.value", "supply.saves.0.value")}
            used = set()
            self.assertEqual(stated_figures(folder, EXPECTED, examples, used), [])
            self.assertEqual(used, {("contract/probe.json", "supply.covered.on-order.value")})
        finally:
            shutil.rmtree(folder)

    def test_an_empty_text_figure_such_as_no_short_part_is_not_a_word_the_scan_looks_for(self):
        folder = tempfile.mkdtemp(prefix="ocd-reference-")
        try:
            os.makedirs(os.path.join(folder, "expected", DATASET, DATES[0]))
            os.makedirs(os.path.join(folder, "python"))
            with open(os.path.join(folder, "expected", DATASET, DATES[0], figures_2a.OWNER + ".json"), "w", encoding="utf-8") as handle:
                handle.write('{"figures": {"supply.short.parts": ""}}\n')
            with open(os.path.join(folder, "python", "probe.py"), "w", encoding="utf-8") as handle:
                handle.write("ok = 1\n\n")
            self.assertEqual(stated_figures(folder, os.path.join(folder, "expected")), [])
        finally:
            shutil.rmtree(folder)

    def test_the_scan_watches_the_supply_figures_of_step_2a(self):
        figures = expected.read(EXPECTED, DATASET, DATES[0], [figures_2a.OWNER])[0]["figures"]
        units = figures["supply.expires-unused.21.units"]
        folder = tempfile.mkdtemp(prefix="ocd-reference-")
        try:
            os.makedirs(os.path.join(folder, "python"))
            with open(os.path.join(folder, "python", "probe.py"), "w", encoding="utf-8") as handle:
                handle.write("expiring = %d\n" % units)
            self.assertEqual(stated_figures(folder, EXPECTED), ["python/probe.py:1: %d" % units])
        finally:
            shutil.rmtree(folder)

    def test_the_scan_watches_the_order_short_parts_figures_of_step_3(self):
        figures = expected.read(EXPECTED, DATASET, DATES[0], [ORDER_SHORT_PARTS])[0]["figures"]
        units, money = figures["order-short-parts.full.units"], figures["order-short-parts.money-at-risk"]
        folder = tempfile.mkdtemp(prefix="ocd-reference-")
        try:
            os.makedirs(os.path.join(folder, "python"))
            with open(os.path.join(folder, "python", "probe.py"), "w", encoding="utf-8") as handle:
                handle.write("ordered = %d\nat_risk = \"%s\"\n" % (units, money))
            self.assertEqual(stated_figures(folder, EXPECTED), ["python/probe.py:1: %d" % units, "python/probe.py:2: %s" % money])
        finally:
            shutil.rmtree(folder)

    def test_the_scan_names_the_file_and_line_of_a_stated_figure(self):
        figures = expected.read(EXPECTED, DATASET, DATES[0], [OWNER])[0]["figures"]
        units, money, uid = figures["stock.on-hand.units"], figures["stock.on-hand.value"], figures["next-expiring.found.uid"]
        part = figures["next-expiring.found.part"]
        folder = tempfile.mkdtemp(prefix="ocd-reference-")
        try:
            os.makedirs(os.path.join(folder, "python", "tests"))
            os.makedirs(os.path.join(folder, "src", "OcuDocket", "Test"))
            os.makedirs(os.path.join(folder, "contract"))
            with open(os.path.join(folder, "python", "tests", "test_probe.py"), "w", encoding="utf-8") as handle:
                handle.write("ok = 12\nbad = %s\nlot = \"%s\"\nnear = \"%sx\"\n" % (format(units, ","), uid, uid))
            with open(os.path.join(folder, "src", "OcuDocket", "Test", "ProbeTest.cls"), "w", encoding="utf-8") as handle:
                handle.write("// $%s\n// %s\n" % (format(Decimal(money), ",f"), units + 1))
            with open(os.path.join(folder, "contract", "probe.json"), "w", encoding="utf-8") as handle:
                handle.write("{\n  \"examples\": [\"%s\", \"%s\"]\n}\n" % (part, units))
            self.assertEqual(
                stated_figures(folder, EXPECTED),
                [
                    "python/tests/test_probe.py:2: %s" % format(units, ","),
                    "python/tests/test_probe.py:3: %s" % uid,
                    "src/OcuDocket/Test/ProbeTest.cls:1: %s" % format(Decimal(money), ",f"),
                    "contract/probe.json:2: %s" % units,
                    "contract/probe.json:2: %s" % part,
                ],
            )
        finally:
            shutil.rmtree(folder)


if __name__ == "__main__":
    unittest.main()
