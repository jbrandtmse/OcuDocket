"""Tier 1: the lots call's SQL against the owner's condition U-56, read from the files (no instance is needed): each
%ExecDirectNoPriv read of Api/Lots.cls takes one string literal with ? placeholders, and the only value that it binds is the part
id; the %ExecDirectNoPriv reads of the product code equal a fixed list, so a new read fails here and names the veto rule; and
(U-96) every one of them takes constant SQL text: the frozen list of reads that took their table, columns or condition from an
argument is empty (DW-363) and must stay empty, so a read or a new caller that joins anything else fails here. Constant SQL
text is string literals joined by _ with ..#Name of a literal Parameter of the same class: resolved when the class compiles,
never from a caller. A bound value (?) is not SQL text."""
import glob
import json
import os
import re
import unittest

from ocudocket_io import tables as tables_module
from tests import dataset_cache

SRC = os.path.join(dataset_cache.ROOT, "src", "OcuDocket")
# Every file under src/OcuDocket outside Test/ that calls %ExecDirectNoPriv, with how many times (U-56: a new read is a veto item).
# Epic 7's reads (Flow/Feed.cls, Product/HumidityFigures.cls and the fifth of Product/Issues.cls, Issues.Held) were built beside this
# list and met it at the Epic 8 merge; they are listed with their veto item raised at that merge (U-56).
# Story 7.2's read (Api/Humidity.cls, the uids of the listed storm warnings: one parameterized SELECT of the head object's table,
# named by the area's parameter, so its SQL text is constant) is listed with its veto item raised in the story's report (U-56).
# Story 20.1's three reads (Product/FeedRetention.cls: the old weather-source readings, the old completed feed messages and a
# message's replies, each of constant SQL text) are listed with their veto item raised in the story's spec (U-56, U-113).
# Story 20.2's read (Api/Feeds.cls: the oldest stored feed attempt, one MIN over the feed event table named by the area's
# parameter, so its SQL text is constant) is listed with its veto item raised in the story's spec (U-56, U-117).
# Story 20.5's two reads (Product/FeedRetention.cls: the weather source's forecast rows, one more read of the same table as the
# first; Ops/StormWarningKpi.cls: the live humid periods of a source, for the label of the warning a newer one replaces), each of
# constant SQL text, are listed with their veto item raised in the story's spec (U-56, U-125).
# Story 17.3's counts (orchestrator ruling A, 2026-12-08, the U-56 count amendment): each read that took its table, columns or
# condition from an argument (Product/Analysis.cls KindOf, Flow/Reconcile.cls Records, Flow/Shape.cls ReadRow, Flow/CandidateWriter.cls
# Held, RecordListed and WriteOpen) is now one constant statement for each head table (and each condition of Records), so each
# replaces one read with several: Analysis 2 to 3, Reconcile 1 to 8, Shape 1 to 2, CandidateWriter 3 to 6. None is a new read.
# Story 32.1's three reads (Product/Issues.cls: ClosedByProduct, the issue the product closed as no longer valid; Analyses, the
# number of analyses of an issue; Unfinished, the analyses of an issue that are not completed), each of constant SQL text, are
# listed with their veto item raised in the story's spec (U-56, DW-632).
ALLOWED = {
    "Api/Humidity.cls": 1,
    "Api/Lots.cls": 2,
    "Core/Context.cls": 1,
    "Product/Issues.cls": 8,
    "Product/Analysis.cls": 3,
    "Flow/Reconcile.cls": 8,
    "Flow/Shape.cls": 2,
    "Flow/CandidateWriter.cls": 6,
    "Flow/Feed.cls": 1,
    "Product/HumidityFigures.cls": 3,
    # Story 10.4's rows read (U-109): Flow/Lists.cls TableRows runs one constant statement for each table that a dataset's manifest
    # names (17 of data/supplied) and one for the stored readings. Python sends a table name only. ListsSqlTest keeps the list exact.
    "Flow/Lists.cls": 18,
    "Product/FeedRetention.cls": 4,
    "Ops/StormWarningKpi.cls": 1,
    "Api/Feeds.cls": 1,
}
CALL = re.compile(r"%ExecDirectNoPriv\s*\(", re.IGNORECASE)
RULE = "a new %ExecDirectNoPriv read is a veto item (owner condition U-56): ask for its veto item before adding it, then list it here"


def product_files():
    for folder, names, files in os.walk(SRC):
        names[:] = [name for name in names if name != "Test"]
        for name in files:
            if name.endswith(".cls"):
                path = os.path.join(folder, name)
                yield os.path.relpath(path, SRC).replace(os.sep, "/"), path


def calls(text):
    """The argument text of each %ExecDirectNoPriv call: from its opening parenthesis to the one that closes it."""
    found = []
    for match in CALL.finditer(text):
        depth, index, quoted = 1, match.end(), False
        while depth and index < len(text):
            char = text[index]
            if char == '"':
                quoted = not quoted
            elif not quoted:
                depth += {"(": 1, ")": -1}.get(char, 0)
            index += 1
        found.append(text[match.end() : index - 1])
    return found


def arguments(call):
    """The top-level comma-separated arguments of one call, each stripped."""
    parts, depth, quoted, start = [], 0, False, 0
    for index, char in enumerate(call):
        if char == '"':
            quoted = not quoted
        elif not quoted:
            if char in "(":
                depth += 1
            elif char == ")":
                depth -= 1
            elif char == "," and depth == 0:
                parts.append(call[start:index].strip())
                start = index + 1
    parts.append(call[start:].strip())
    return parts


class LotsSqlTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(os.path.join(SRC, "Api", "Lots.cls"), encoding="utf-8") as handle:
            cls.calls = [arguments(call) for call in calls(handle.read())]

    def test_the_lots_call_has_the_two_reads(self):
        self.assertEqual(len(self.calls), 2)

    def test_each_read_takes_one_string_literal_with_no_concatenation_and_no_variable(self):
        for call in self.calls:
            with self.subTest(call=call[1][:40]):
                literals = [part for part in call if part.startswith('"')]
                self.assertEqual(len(literals), 1)
                self.assertTrue(re.fullmatch(r'"(?:[^"]|"")*"', literals[0]), "the SQL text is one string literal: %s" % literals[0])
                self.assertEqual(call.index(literals[0]), 1, "the SQL text is the second argument")

    def test_the_only_bound_value_is_the_part_id_and_the_inventory_read_binds_nothing(self):
        bound = []
        for call in self.calls:
            literal = next(part for part in call if part.startswith('"'))
            values = call[call.index(literal) + 1 :]
            bound.append((literal.count("?"), values))
        self.assertEqual(sorted(count for count, _ in bound), [0, 1])
        for count, values in bound:
            if count == 1:
                self.assertEqual(values, ["part"])
            else:
                self.assertEqual(values, [])


LISTS = os.path.join(SRC, "Flow", "Lists.cls")
READINGS_OBJECT = os.path.join(SRC, "Ops", "OcuHumidityReadingObject.cls")
LITERAL_TEXT = re.compile(r'^"((?:[^"]|"")*)"$')
TABLE_CONDITION = re.compile(r'\btable\s*=\s*"(SC_Data\.[A-Za-z][A-Za-z0-9]*)"')
FROM = re.compile(r"\bFROM\s+(\S+)")


def readings_statement():
    """The statement that recompute._readings builds for the readings object: its declared attribute names and its table, read from
    Ops/OcuHumidityReadingObject.cls."""
    with open(READINGS_OBJECT, encoding="utf-8") as handle:
        text = handle.read()
    name = re.search(r'^Parameter ObjectName\s*=\s*"(\w+)";', text, re.MULTILINE).group(1)
    block = re.search(r"XData Attributes[^\n]*\n\{\n(.*?)\n\}\n", text, re.DOTALL).group(1)
    names = [attribute["name"] for attribute in json.loads(block)]
    return "SELECT %s FROM SC_Data.%s" % (", ".join(names), name)


def manifest_tables():
    """{table: the manifest it comes from} for every data/*/manifest.json."""
    found = {}
    for path in sorted(glob.glob(os.path.join(dataset_cache.ROOT, "data", "*", "manifest.json"))):
        with open(path, encoding="utf-8") as handle:
            for entry in json.load(handle)["files"]:
                found.setdefault(entry["table"], os.path.relpath(path, dataset_cache.ROOT))
    return found


class ListsSqlTest(unittest.TestCase):
    """U-109: the rows read of an API process runs only constant statements, one for each table a manifest names and one for the
    readings, and no request value reaches any of them."""

    @classmethod
    def setUpClass(cls):
        with open(LISTS, encoding="utf-8") as handle:
            cls.text = handle.read()
        cls.calls = [arguments(call) for call in calls(cls.text)]
        cls.literals = [LITERAL_TEXT.match(call[1]).group(1) for call in cls.calls if len(call) > 1 and LITERAL_TEXT.match(call[1])]

    def test_every_call_takes_one_string_literal_as_its_sql_text_and_passes_nothing_after_it(self):
        self.assertTrue(self.calls)
        for call in self.calls:
            with self.subTest(call=call):
                self.assertEqual(len(call), 2, "the statement variable and the SQL text: nothing after the text")
                self.assertRegex(call[1], r'^"(?:[^"]|"")*"$', "the SQL text is one string literal")
                self.assertNotIn("?", call[1], "no placeholder: nothing is bound")

    def test_every_table_of_every_manifest_has_the_literal_the_sql_reader_runs(self):
        tables = manifest_tables()
        self.assertTrue(tables)
        for table, source in tables.items():
            with self.subTest(table=table):
                self.assertIn(tables_module._statement(table), self.literals, "%s (named by %s) has no literal statement in Flow/Lists.cls" % (table, source))

    def test_the_readings_literal_is_the_select_of_the_declared_columns_of_the_readings_object(self):
        self.assertIn(readings_statement(), self.literals)

    def test_no_other_literal_exists_and_their_number_is_the_allow_list(self):
        expected = {tables_module._statement(table) for table in manifest_tables()} | {readings_statement()}
        self.assertEqual(sorted(set(self.literals)), sorted(expected))
        self.assertEqual(len(self.literals), len(expected), "one literal for each statement")
        self.assertEqual(len(self.calls), ALLOWED["Flow/Lists.cls"])

    def test_the_nearest_table_condition_before_each_call_names_the_table_of_its_literal(self):
        for match, call in zip(CALL.finditer(self.text), self.calls):
            literal = LITERAL_TEXT.match(call[1]).group(1)
            conditions = TABLE_CONDITION.findall(self.text[: match.start()])
            with self.subTest(literal=literal):
                self.assertTrue(conditions, "no table condition before the call")
                self.assertEqual(FROM.search(literal).group(1), conditions[-1])


METHOD = re.compile(r"^(?:Class)?Method\s+(\w+)", re.MULTILINE)
PARAMETER = re.compile(r'^Parameter\s+(\w+)\s*(?:\[[^\]]*\])?\s*=\s*(.*?);\s*$', re.MULTILINE)
LITERAL = re.compile(r'"(?:[^"]|"")*"')
PARAMETER_REF = re.compile(r"\.\.#(\w+)")

# The allow-listed reads whose SQL text is not constant, by "file:method" and how many calls each holds. Empty (DW-363, U-96): every
# allow-listed read takes constant SQL text. It is kept, with its test, so that a read that joins an object name, a column list, a
# condition or a whole statement from an argument fails here, naming its file and method.
NOT_CONSTANT = {}
# Epic 7's reads, by "file:method" and calls: each must stay constant (U-96).
EPIC_7 = {
    "Flow/Feed.cls:WriteReadings": 1,
    "Product/HumidityFigures.cls:Newest": 1,
    "Product/HumidityFigures.cls:Reading": 2,
    "Product/Issues.cls:Held": 1,
    "Api/Humidity.cls:Warnings": 1,
}


def parameters(text):
    """{name: literal text or None} of the Parameter lines of a class: None when the value is not one string literal."""
    found = {}
    for match in PARAMETER.finditer(text):
        value = match.group(2).strip()
        found[match.group(1)] = value if LITERAL.fullmatch(value) else None
    return found


def concatenated(sql):
    """The parts of an SQL argument joined by the _ operator outside string literals."""
    parts, start, quoted = [], 0, False
    for index, char in enumerate(sql):
        if char == '"':
            quoted = not quoted
        elif char == "_" and not quoted:
            parts.append(sql[start:index].strip())
            start = index + 1
    parts.append(sql[start:].strip())
    return parts


def constant(text, known):
    """Whether the SQL text (the second argument) is only string literals and ..#Name of a literal Parameter of the same class."""
    for part in concatenated(text):
        if LITERAL.fullmatch(part):
            continue
        reference = PARAMETER_REF.fullmatch(part)
        if reference and known.get(reference.group(1)) is not None:
            continue
        return False
    return True


def reads(text):
    """[(method, SQL text or None, parameters of the class)] for each %ExecDirectNoPriv call of a class source, in order."""
    known = parameters(text)
    found = []
    for match, call in zip(CALL.finditer(text), calls(text)):
        methods = METHOD.findall(text[: match.start()])
        sql = arguments(call)
        found.append((methods[-1] if methods else "", sql[1] if len(sql) > 1 else None, known))
    return found


def counted(only_constant):
    """{"file:method": calls} of the product code's reads whose SQL text is constant (True) or is not (False)."""
    found = {}
    for relative, path in product_files():
        with open(path, encoding="utf-8") as handle:
            source = handle.read()
        for method, sql, known in reads(source):
            if (sql is not None and constant(sql, known)) == only_constant:
                key = "%s:%s" % (relative, method)
                found[key] = found.get(key, 0) + 1
    return found


class ConstantSqlTest(unittest.TestCase):
    def test_the_reads_with_no_constant_sql_text_equal_the_frozen_list(self):
        self.assertEqual(counted(False), NOT_CONSTANT, "an allow-listed read takes constant SQL text: literals and ..#Name of a literal Parameter of its class, never a variable, an argument, a call or a property")

    def test_epic_7_reads_take_constant_sql_text(self):
        constants = counted(True)
        for key, count in EPIC_7.items():
            with self.subTest(read=key):
                self.assertEqual(constants.get(key), count)
        self.assertFalse(set(EPIC_7) & set(NOT_CONSTANT))

    def test_the_constant_check_refuses_what_a_caller_or_a_runtime_value_can_change(self):
        known = {"Table": '"OcuT"', "Computed": None}
        for sql in [
            '"SELECT 1 FROM " _ table',
            '"SELECT 1 FROM " _ ..#Table _ " WHERE " _ condition',
            '"SELECT 1 FROM SC_Data." _ object',
            'statement',
            '"SELECT 1 FROM " _ $Select(a: "X", 1: "Y")',
            '"SELECT 1 FROM " _ ..#Table _ $Get(x)',
            '"SELECT 1 FROM " _ ..Name()',
            '"SELECT 1 FROM " _ obj.table',
            '"SELECT 1 FROM " _ i + 1',
            '"SELECT 1 FROM " _ ..#Missing',
            '"SELECT 1 FROM " _ ..#Computed',
        ]:
            with self.subTest(sql=sql):
                self.assertFalse(constant(sql, known))

    def test_the_constant_check_accepts_literals_and_parameters_of_the_same_file_that_are_literals(self):
        known = parameters('Parameter Table = "OcuT";\nParameter Other [ Internal ] = "A_b";\nParameter Computed = {..#Table};\nParameter Number = 5;\n')
        self.assertEqual(known, {"Table": '"OcuT"', "Other": '"A_b"', "Computed": None, "Number": None})
        for sql in ['"SELECT 1"', '"SELECT 1 FROM " _ ..#Table', '"SELECT a_b FROM " _ ..#Table _ " WHERE x = ? ORDER BY ""start"", uid"', '"A" _ ..#Other _ ..#Table']:
            with self.subTest(sql=sql):
                self.assertTrue(constant(sql, known))
        self.assertFalse(constant('"SELECT 1 FROM " _ ..#Number', known))

    def test_a_read_that_concatenates_a_variable_is_named_by_its_file_and_method(self):
        text = 'Class A.B\n{\nParameter T = "x";\nClassMethod Ok()\n{\n    Set r = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT 1 FROM " _ ..#T, 1)\n}\nClassMethod Bad(name As %String)\n{\n    Set r = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT 1 FROM " _ name, 1)\n}\n}\n'
        self.assertEqual([(method, constant(sql, known)) for method, sql, known in reads(text)], [("Ok", True), ("Bad", False)])

    def test_a_helper_that_runs_the_sql_text_its_caller_passes_is_refused_and_named(self):
        text = 'Class A.B\n{\nClassMethod Run(statement As %String, argument As %String)\n{\n    Set r = ##class(%SQL.Statement).%ExecDirectNoPriv(, statement, argument)\n}\nClassMethod Caller()\n{\n    Do ..Run("SELECT 1", 1)\n}\n}\n'
        found = reads(text)
        self.assertEqual([(method, constant(sql, known)) for method, sql, known in found], [("Run", False)])
        self.assertEqual(found[0][1], "statement")


class ExecDirectNoPrivAllowListTest(unittest.TestCase):
    def test_the_reads_of_the_product_code_equal_the_list_of_the_story(self):
        found = {}
        for relative, path in product_files():
            with open(path, encoding="utf-8") as handle:
                count = len(CALL.findall(handle.read()))
            if count:
                found[relative] = count
        self.assertEqual(found, ALLOWED, RULE)


if __name__ == "__main__":
    unittest.main()
