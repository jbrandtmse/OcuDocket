"""Tier 1: the minimum-days choices' adapter (ocudocket_io.minimum_days), worked over the supplied dataset through the CSV reader
(the host cache that `python3 -I ci/dataset.py fetch` fills). For each as-of date of the expected files the choices equal the figures
of expected/<dataset>/<as-of>/step-2a-engine.json, with a difference of one allowed only for a name that figures_2a.ROUNDED
matches. The one exact test asks the engine again and compares, so it writes no figure out."""
import os
import unittest

from ocudocket.engine import figures_2a, stock
from ocudocket_io import csv_files, expected, manifest, minimum_days
from tests import dataset_cache, fake_instance

ROOT = dataset_cache.ROOT
EXPECTED = os.path.join(ROOT, "expected")
DATASET = "supplied"
DATES = ("2026-12-11", "2026-12-14")
DATA = {}


def dataset():
    """The supplied dataset's tables, read once."""
    if not DATA:
        DATA.update(csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder()))
    return DATA


def context_of(as_of, horizon=None):
    horizon = manifest.load(dataset_cache.SUPPLIED)["horizon"] if horizon is None else horizon
    return {"dataset": DATASET, "asOf": as_of, "horizon": horizon, "settings": {}}


def figures_of(as_of):
    return expected.read(EXPECTED, DATASET, as_of, [figures_2a.OWNER])[0]["figures"]


class MinimumDaysChoicesTest(unittest.TestCase):
    def test_the_order_is_21_14_7_0(self):
        found = minimum_days.choices(dataset(), context_of(DATES[0]))
        self.assertEqual([entry["days"] for entry in found], [21, 14, 7, 0])
        self.assertEqual(list(figures_2a.MINIMUM_DAYS), [21, 14, 7, 0])

    def test_the_rule_itself_saves_none(self):
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                found = minimum_days.choices(dataset(), context_of(as_of))
                self.assertEqual(found[0]["days"], stock.DEFAULT_MINIMUM_DAYS)
                self.assertIsNone(found[0]["saves"])

    def test_the_saves_and_the_shelf_life_equal_the_expected_figures_within_the_rounded_rule(self):
        for as_of in DATES:
            figures = figures_of(as_of)
            found = minimum_days.choices(dataset(), context_of(as_of))
            for entry in found[1:]:
                for part, worked in (("units", entry["saves"]["units"]), ("value", entry["saves"]["value"])):
                    name = "supply.saves.%d.%s" % (entry["days"], part)
                    with self.subTest(as_of=as_of, name=name):
                        self.assertIsNotNone(figures_2a.ROUNDED.fullmatch(name))
                        self.assertTrue(expected.check([{"owner": figures_2a.OWNER, "file": "f", "figures": {name: figures[name]}}], {figures_2a.OWNER: {name: worked}})["difference"] is None)
            for entry in found:
                name = "supply.shelf-life-left.%d" % entry["days"]
                if name in figures:
                    with self.subTest(as_of=as_of, name=name):
                        self.assertEqual(entry["shelfLeft"], figures[name])

    def test_the_choices_are_the_engines_own_figures_exactly(self):
        """Owner answer U-134: the settings list shows the engine's own figures, which differ from the reference file by one dollar at
        14 and 0 days (within the Rounded figures rule). The adapter adds nothing and rounds nothing: each saves and shelf life is
        the figure that figures_2a.worked gives, asked again here, so a drift of one in the adapter shows."""
        for as_of in DATES:
            with self.subTest(as_of=as_of):
                context = context_of(as_of)
                worked = figures_2a.worked(dataset(), context, {"supply.saves.14.units": None})
                for entry in minimum_days.choices(dataset(), context):
                    days = entry["days"]
                    if days == stock.DEFAULT_MINIMUM_DAYS:
                        self.assertIsNone(entry["saves"])
                    else:
                        self.assertEqual(entry["saves"], {"units": worked["supply.saves.%d.units" % days], "value": worked["supply.saves.%d.value" % days]})
                    self.assertEqual(entry["shelfLeft"], worked.get("supply.shelf-life-left.%d" % days))

    def test_the_choices_do_not_follow_the_current_minimum_days(self):
        """The saves are compared with the contest's rule (21), so the four choices are the same whatever the setting holds."""
        rule = minimum_days.choices(dataset(), context_of(DATES[0]))
        for value in ("14", "7", "0"):
            with self.subTest(value=value):
                context = context_of(DATES[0])
                context["settings"] = {"minimum-days": value}
                self.assertEqual(minimum_days.choices(dataset(), context), rule)

    def test_a_context_with_no_horizon_raises_value_error(self):
        for horizon in ("", None):
            with self.subTest(horizon=horizon):
                context = context_of(DATES[0])
                context["horizon"] = horizon
                with self.assertRaises(ValueError):
                    minimum_days.choices(dataset(), context)

    def test_instance_choices_reads_the_manifest_tables_through_the_reader_and_equals_choices(self):
        tables = dataset()
        asked = []
        query = fake_instance.inverted_query(tables)

        def table_rows(table):
            asked.append(table)
            return query("SELECT * FROM " + table)

        context = context_of(DATES[0])
        self.assertEqual(minimum_days.instance_choices(dataset_cache.SUPPLIED, context, table_rows), minimum_days.choices(tables, context))
        self.assertEqual(asked, [entry["table"] for entry in manifest.load(dataset_cache.SUPPLIED)["files"]])


if __name__ == "__main__":
    unittest.main()
