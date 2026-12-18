"""Tier 1: the next-expiring-lot adapter (ocudocket_io.next_expiring), worked over the supplied dataset through the CSV reader (the
host cache that `python3 -I ci/dataset.py fetch` fills). For each case of expected/supplied/<as-of>/step-1-engine.json the adapter's
data must equal the case's figures field by field, and the data, with a stand-in sentence and envelope, must pass the contract
validator for getNextExpiringLot 200 (ci/contract.py), so an engine that renames a field or a reason fails here. Every request
value the adapter owns, the currentSetting rule, whole-number units and the instance-row form are pinned. No expected figure is
copied into this file."""
import importlib.util
import json
import os
import tempfile
import unittest
from copy import deepcopy

from ocudocket.engine import figures as engine_figures
from ocudocket.engine import stock
from ocudocket_io import csv_files, expected, next_expiring, tables
from tests import dataset_cache

ROOT = dataset_cache.ROOT
EXPECTED = os.path.join(ROOT, "expected")
OWNER = engine_figures.OWNER
DATASET = "supplied"
DATES = ("2026-12-11", "2026-12-14")
REASONS = (("expired", "expired"), ("too-soon", "too-soon"), ("empty", "empty"))
COUNT_KEY = {"expired": "expired", "too-soon": "tooSoon", "empty": "empty"}
FOUND = "found"
FIELDS = ["part", "lot", "asOf", "minimumDays", "cutoff", "skipped", "skippedLots"]


def _contract():
    spec = importlib.util.spec_from_file_location("ocd_contract", os.path.join(ROOT, "ci", "contract.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


CONTRACT = _contract()
DATA = {}


def dataset():
    """The supplied dataset's tables, read once."""
    if not DATA:
        DATA.update(csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder()))
    return DATA


def figures_of(as_of):
    return expected.read(EXPECTED, DATASET, as_of, [OWNER])[0]["figures"]


def cases():
    """[(as_of, case, figures)] for every next-expiring case of the expected files."""
    found = []
    for as_of in DATES:
        figures = figures_of(as_of)
        for name in figures:
            named = engine_figures.CASE_PART.fullmatch(name)
            if named is not None:
                found.append((as_of, named.group(1), figures))
    return found


def request_of(as_of, case, figures):
    """(part, as_of text, minimum days text) the case is asked with: the found case with no date and no days, any other case with
    its own."""
    prefix = "next-expiring.%s." % case
    if case == FOUND:
        return figures[prefix + "part"], "", ""
    return figures[prefix + "part"], figures[prefix + "as-of"], str(figures[prefix + "minimum-days"])


def expected_data(figures, case):
    """The data the case's figures give, in the contract's shape."""
    prefix = "next-expiring.%s." % case
    lot = None
    if prefix + "uid" in figures:
        lot = {"uid": figures[prefix + "uid"], "units": figures[prefix + "units"], "expiry": figures[prefix + "expiry"]}
    skipped = {COUNT_KEY[reason]: figures[prefix + "skipped-" + reason] for reason, _ in REASONS}
    return {
        "part": figures[prefix + "part"],
        "lot": lot,
        "asOf": figures[prefix + "as-of"],
        "minimumDays": figures[prefix + "minimum-days"],
        "cutoff": figures[prefix + "cutoff"],
        "skipped": skipped,
    }


def expected_skipped(figures, case, reason):
    prefix = "next-expiring.%s.skipped-%s" % (case, reason)
    return [
        {"uid": figures["%s.%d.uid" % (prefix, i)], "units": figures["%s.%d.units" % (prefix, i)], "expiry": figures["%s.%d.expiry" % (prefix, i)], "reason": reason}
        for i in range(1, figures[prefix] + 1)
    ]


def context_of(as_of, settings=None):
    return {"dataset": DATASET, "asOf": as_of, "horizon": "", "settings": {} if settings is None else settings}


def run(part, as_of="", minimum_days="", settings=None, context_as_of=DATES[0], tables_of=None):
    return next_expiring.answer(dataset() if tables_of is None else tables_of, part, as_of, minimum_days, context_of(context_as_of, settings))


def validation_of(data):
    """The validator's lines for the data inside a stand-in envelope, with a stand-in sentence."""
    body = {"asOf": DATES[0], "asOfText": "A date", "dataset": DATASET, "stateVersion": "1-0", "data": dict(data, sentence="A sentence.")}
    with tempfile.TemporaryDirectory(prefix="ocd-next-expiring-") as folder:
        path = os.path.join(folder, "answer.json")
        with open(path, "w", encoding="utf-8") as handle:
            json.dump(body, handle)
        return CONTRACT.validate_answer("lots.json", "getNextExpiringLot", "200", path, ROOT)


class ExpectedCases(unittest.TestCase):
    def test_the_expected_files_hold_the_found_case_the_cutoff_cases_and_the_none_case(self):
        names = sorted((as_of, case) for as_of, case, _ in cases())
        self.assertIn((DATES[0], FOUND), names)
        self.assertEqual([case for as_of, case in names if as_of == DATES[0] and case.startswith("cutoff-")], ["cutoff-1", "cutoff-2", "cutoff-3"])
        self.assertIn((DATES[1], "none"), names)

    def test_every_case_equals_its_figures_field_by_field(self):
        for as_of, case, figures in cases():
            with self.subTest(as_of=as_of, case=case):
                part, day, days = request_of(as_of, case, figures)
                got = run(part, day, days, context_as_of=as_of)
                self.assertEqual(list(got), ["data"])
                data = got["data"]
                self.assertEqual(sorted(data), sorted(FIELDS), "an answer holds these fields and no sentence")
                want = expected_data(figures, case)
                for field in ("part", "lot", "asOf", "minimumDays", "cutoff", "skipped"):
                    self.assertEqual(data[field], want[field], field)
                for reason, name in REASONS:
                    listed = [lot for lot in data["skippedLots"] if lot["reason"] == name]
                    self.assertEqual(listed, expected_skipped(figures, case, reason), "the skipped lots of reason " + name)
                self.assertEqual(len(data["skippedLots"]), sum(want["skipped"].values()))
                expiries = [lot["expiry"] for lot in data["skippedLots"]]
                self.assertEqual(expiries, sorted(expiries), "the skipped lots are in expiry order")

    def test_every_case_validates_against_the_contract(self):
        for as_of, case, figures in cases():
            with self.subTest(as_of=as_of, case=case):
                part, day, days = request_of(as_of, case, figures)
                self.assertEqual(validation_of(run(part, day, days, context_as_of=as_of)["data"]), [])

    def test_a_reason_the_contract_does_not_name_fails_the_validation(self):
        as_of, case, figures = [item for item in cases() if item[1] == "none"][0]
        part, day, days = request_of(as_of, case, figures)
        data = deepcopy(run(part, day, days, context_as_of=as_of)["data"])
        data["skippedLots"][0]["reason"] = "tooSoon"
        self.assertNotEqual(validation_of(data), [])

    def test_a_lot_that_expires_on_the_cutoff_is_too_soon(self):
        for as_of, case, figures in cases():
            if not case.startswith("cutoff-"):
                continue
            with self.subTest(case=case):
                part, day, days = request_of(as_of, case, figures)
                data = run(part, day, days, context_as_of=as_of)["data"]
                on_the_cutoff = [lot for lot in data["skippedLots"] if lot["expiry"] == data["cutoff"]]
                self.assertEqual([lot["reason"] for lot in on_the_cutoff], ["too-soon"])
                self.assertGreater(data["lot"]["expiry"], data["cutoff"])

    def test_units_are_whole_integers_and_no_lot_is_empty(self):
        parts = sorted({row["ProductId"] for row in dataset()[stock.INVENTORY]})
        self.assertTrue(parts)
        for part in parts:
            data = run(part)["data"]
            if data["lot"] is not None:
                self.assertIs(type(data["lot"]["units"]), int)
                self.assertGreater(data["lot"]["units"], 0)
            for lot in data["skippedLots"]:
                self.assertIs(type(lot["units"]), int)
                self.assertEqual(lot["reason"] == "empty", lot["units"] == 0)
            self.assertEqual(validation_of(data), [])

    def test_a_product_with_no_lot_answers_no_lot_and_zero_counts(self):
        stocked = {row["ProductId"] for row in dataset()[stock.INVENTORY]}
        unstocked = sorted(row["ID"] for row in dataset()["SC_Data.Product"] if row["ID"] not in stocked)
        self.assertTrue(unstocked)
        data = run(unstocked[0])["data"]
        self.assertIsNone(data["lot"])
        self.assertEqual(data["skipped"], {"expired": 0, "tooSoon": 0, "empty": 0})
        self.assertEqual(data["skippedLots"], [])
        self.assertEqual(validation_of(data), [])


class RequestValues(unittest.TestCase):
    PART = None

    @classmethod
    def setUpClass(cls):
        cls.PART = figures_of(DATES[0])["next-expiring.found.part"]

    def test_a_date_must_be_a_real_date_written_year_month_day(self):
        for text in ("2026-13-01", "20261211", "2026-12-1", "abc", "2026-02-30", "2026-12-11\n", " 2026-12-11", "0000-01-01", "\u0662\u0660\u0662\u0666-12-11", "2026/12/11"):
            with self.subTest(text=text):
                self.assertEqual(run(self.PART, text), {"code": "invalid-date"})

    def test_any_real_date_is_taken_and_echoed(self):
        for text in ("2026-12-11", "2024-02-29", "2000-01-01", "2031-06-30"):
            with self.subTest(text=text):
                self.assertEqual(run(self.PART, text)["data"]["asOf"], text)

    def test_a_date_before_1841_is_refused_and_1841_01_01_is_taken(self):
        for text in ("1840-12-31", "1800-06-01", "1000-01-01", "0001-01-01"):
            with self.subTest(text=text):
                self.assertEqual(run(self.PART, text), {"code": "invalid-date"})
        self.assertEqual(run(self.PART, "1841-01-01")["data"]["asOf"], "1841-01-01")
        self.assertEqual(run(self.PART, "1841-01-01", "0")["data"]["cutoff"], "1841-01-01")

    def test_the_bound_is_for_a_date_in_the_request_not_the_contexts_date(self):
        self.assertEqual(run(self.PART, context_as_of="1800-01-01")["data"]["asOf"], "1800-01-01")

    def test_with_no_date_the_contexts_date_is_used(self):
        self.assertEqual(run(self.PART, context_as_of=DATES[1])["data"]["asOf"], DATES[1])

    def test_minimum_days_must_be_a_whole_number_of_zero_or_more(self):
        for text in ("-1", "1.5", "abc", " 1", "1\n", "+1", "1e1", "\u0661\u0662"):
            with self.subTest(text=text):
                self.assertEqual(run(self.PART, minimum_days=text), {"code": "invalid-minimum-days"})

    def test_a_whole_number_of_days_is_taken_and_echoed(self):
        for text, days in (("0", 0), ("7", 7), ("021", 21), ("365", 365)):
            with self.subTest(text=text):
                data = run(self.PART, minimum_days=text)["data"]
                self.assertEqual(data["minimumDays"], days)
                self.assertIs(type(data["minimumDays"]), int)

    def test_minimum_days_that_take_the_cutoff_past_the_last_date_are_refused(self):
        self.assertEqual(run(self.PART, "9999-12-31", "1"), {"code": "invalid-minimum-days"})
        self.assertEqual(run(self.PART, "2026-12-11", "99999999999999999999"), {"code": "invalid-minimum-days"})
        self.assertEqual(run(self.PART, "2026-12-11", "9" * 5000), {"code": "invalid-minimum-days"})
        self.assertEqual(run(self.PART, "9999-12-30", "1")["data"]["cutoff"], "9999-12-31")

    def test_the_default_days_that_take_the_cutoff_past_the_last_date_are_refused(self):
        self.assertEqual(run(self.PART, "9999-12-31"), {"code": "invalid-minimum-days"})

    def test_the_date_is_checked_before_the_days(self):
        self.assertEqual(run(self.PART, "abc", "abc"), {"code": "invalid-date"})


class CurrentSetting(unittest.TestCase):
    PART = None

    @classmethod
    def setUpClass(cls):
        cls.PART = figures_of(DATES[0])["next-expiring.found.part"]

    def setting(self, value, minimum_days=""):
        settings = {} if value is None else {"minimum-days": value}
        return run(self.PART, minimum_days=minimum_days, settings=settings)["data"]

    def test_with_no_days_the_default_is_used_and_a_different_setting_is_stated(self):
        data = self.setting("14")
        self.assertEqual(data["minimumDays"], stock.DEFAULT_MINIMUM_DAYS)
        self.assertEqual(data["currentSetting"], 14)
        self.assertIs(type(data["currentSetting"]), int)
        self.assertEqual(data["cutoff"], run(self.PART)["data"]["cutoff"], "the setting never changes the figures")

    def test_a_setting_equal_to_the_days_used_is_not_stated(self):
        self.assertNotIn("currentSetting", self.setting(str(stock.DEFAULT_MINIMUM_DAYS)))

    def test_no_setting_states_nothing(self):
        self.assertNotIn("currentSetting", self.setting(None))

    def test_a_setting_that_is_not_a_whole_number_is_not_stated(self):
        for text in ("abc", "1.5", "-3", "", "14 days"):
            with self.subTest(text=text):
                self.assertNotIn("currentSetting", self.setting(text))

    def test_given_days_state_no_setting(self):
        self.assertNotIn("currentSetting", self.setting("14", minimum_days="14"))
        self.assertNotIn("currentSetting", self.setting("14", minimum_days="30"))
        self.assertEqual(self.setting("14", minimum_days="30")["minimumDays"], 30)

    def test_the_answer_with_a_setting_validates(self):
        self.assertEqual(validation_of(self.setting("14")), [])


class Quantities(unittest.TestCase):
    def changed(self, uid, quantity):
        """The inventory table with the quantity of the lot replaced."""
        copy = {stock.INVENTORY: [dict(row) for row in dataset()[stock.INVENTORY]]}
        rows = [row for row in copy[stock.INVENTORY] if row["id"] == uid]
        self.assertEqual(len(rows), 1)
        rows[0]["Quantity"] = quantity
        return copy

    def test_a_quantity_with_a_fraction_is_never_rounded(self):
        found = figures_of(DATES[0])
        part = found["next-expiring.found.part"]
        qualifying = run(part)["data"]["lot"]["uid"]
        with self.assertRaises(ValueError):
            run(part, tables_of=self.changed(qualifying, "10.5"))
        case = [item for item in cases() if item[0] == DATES[0] and item[1] == "cutoff-1"][0]
        part = case[2]["next-expiring.cutoff-1.part"]
        for reason in ("expired", "too-soon"):
            with self.subTest(reason=reason):
                skipped = [lot["uid"] for lot in run(part)["data"]["skippedLots"] if lot["reason"] == reason]
                self.assertTrue(skipped)
                with self.assertRaises(ValueError):
                    run(part, tables_of=self.changed(skipped[0], "1.25"))

    def test_a_fraction_on_a_lot_the_answer_does_not_list_is_refused_too(self):
        part = figures_of(DATES[0])["next-expiring.found.part"]
        data = run(part)["data"]
        listed = {data["lot"]["uid"]} | {lot["uid"] for lot in data["skippedLots"]}
        unlisted = [row["id"] for row in dataset()[stock.INVENTORY] if row["ProductId"] == part and row["id"] not in listed]
        self.assertTrue(unlisted, "the found part has a lot that qualifies and is not the earliest")
        with self.assertRaises(ValueError):
            run(part, tables_of=self.changed(unlisted[0], "2.5"))

    def test_a_whole_quantity_written_with_a_fraction_of_zero_is_whole(self):
        part = figures_of(DATES[0])["next-expiring.found.part"]
        uid = run(part)["data"]["lot"]["uid"]
        data = run(part, tables_of=self.changed(uid, "10.0"))["data"]
        self.assertEqual(data["lot"]["units"], 10)
        self.assertIs(type(data["lot"]["units"]), int)

    def test_a_lot_with_no_expiry_or_no_quantity_is_refused(self):
        part = figures_of(DATES[0])["next-expiring.found.part"]
        for column in ("ExpirationDate", "Quantity"):
            copy = {stock.INVENTORY: [dict(row) for row in dataset()[stock.INVENTORY]]}
            for row in copy[stock.INVENTORY]:
                if row["ProductId"] == part:
                    row[column] = ""
            with self.subTest(column=column):
                with self.assertRaises(ValueError):
                    run(part, tables_of=copy)


class OtherParts(unittest.TestCase):
    """DW-166: the answer depends on the asked part's inventory rows only; a row of another part with no expiry, a quantity that is not
    a number or a fraction changes neither the answer nor its refusal, in the header form and the instance form."""

    BAD = (("ExpirationDate", ""), ("Quantity", "abc"), ("Quantity", "1.5"), ("Quantity", ""), ("ExpirationDate", "not a date"))

    @classmethod
    def setUpClass(cls):
        cls.part = figures_of(DATES[0])["next-expiring.found.part"]
        others = sorted({row["ProductId"] for row in dataset()[stock.INVENTORY] if row["ProductId"] != cls.part})
        cls.other = others[0]

    def spoiled(self, column, value):
        """The inventory with every row of another part holding the bad value in the column, and a new row of that part with it."""
        rows = [dict(row) for row in dataset()[stock.INVENTORY]]
        for row in rows:
            if row["ProductId"] != self.part:
                row[column] = value
        extra = dict(next(row for row in rows if row["ProductId"] == self.other))
        extra["id"] = "extra-lot"
        extra[column] = value
        return {stock.INVENTORY: rows + [extra]}

    def test_a_bad_row_of_another_part_leaves_the_answer_unchanged(self):
        for column, value in self.BAD:
            for day, days in (("", ""), ("2026-12-11", "7"), ("2026-12-25", "")):
                with self.subTest(column=column, value=value, day=day, days=days):
                    self.assertEqual(run(self.part, day, days, tables_of=self.spoiled(column, value)), run(self.part, day, days))

    def test_the_instance_form_ignores_a_bad_row_of_another_part_too(self):
        by_header = {header: column for column, header in tables.COLUMNS[stock.INVENTORY].items()}
        for column, value in self.BAD:
            rows = [{by_header[header]: cell for header, cell in row.items() if header in by_header} for row in self.spoiled(column, value)[stock.INVENTORY]]
            if value == "":
                for row in rows:
                    if row["productId"] != self.part:
                        row[by_header[column]] = None
            with self.subTest(column=column, value=value):
                self.assertEqual(next_expiring.instance_answer(rows, self.part, "", "", context_of(DATES[0])), run(self.part))

    def test_a_bad_row_of_the_asked_part_is_still_refused(self):
        rows = [dict(row) for row in dataset()[stock.INVENTORY]]
        rows[[row["ProductId"] for row in rows].index(self.part)]["Quantity"] = "abc"
        with self.assertRaises(ValueError):
            run(self.part, tables_of={stock.INVENTORY: rows})


class InstanceRows(unittest.TestCase):
    def rows(self):
        """The inventory rows as the instance gives them: under the instance's column names, as text, NULL as None."""
        by_header = {header: column for column, header in tables.COLUMNS[stock.INVENTORY].items()}
        return [{by_header[header]: value for header, value in row.items() if header in by_header} for row in dataset()[stock.INVENTORY]]

    def test_the_instance_form_answers_what_the_header_form_answers(self):
        for as_of, case, figures in cases():
            with self.subTest(as_of=as_of, case=case):
                part, day, days = request_of(as_of, case, figures)
                got = next_expiring.instance_answer(self.rows(), part, day, days, context_of(as_of))
                self.assertEqual(got, run(part, day, days, context_as_of=as_of))

    def test_a_null_column_is_an_empty_cell(self):
        rows = self.rows()
        part = figures_of(DATES[0])["next-expiring.found.part"]
        for row in rows:
            if row["productId"] == part:
                row["expirationDate"] = None
        with self.assertRaises(ValueError):
            next_expiring.instance_answer(rows, part, "", "", context_of(DATES[0]))

    def test_a_timestamp_written_with_a_time_gives_its_date(self):
        rows = self.rows()
        for row in rows:
            row["expirationDate"] = row["expirationDate"][:10] + " 00:00:00"
        part = figures_of(DATES[0])["next-expiring.found.part"]
        self.assertEqual(next_expiring.instance_answer(rows, part, "", "", context_of(DATES[0])), run(part))


if __name__ == "__main__":
    unittest.main()
