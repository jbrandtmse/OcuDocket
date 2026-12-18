"""Tier 1: the short today catalog and the order short parts catalog name every part of the supplied dataset the same way. Over
`ci/catalogs.py dump`, the parts holding words in each catalog are the dataset's bill-of-materials parts, and for each part short
today's .one and .many equal the order short parts' (the dataset's name, units included) and short today's .needed equals the order
short parts' .need. The two catalogs stay two (an item names only keys of its own kind); this test is what keeps them alike. Each
failure names the part and the key. The same holds for the committed second dataset (data/second): its parts are those the catalogs
word, both kinds name each part alike and by the dataset's own name, and every part that is short today on it has catalog words (the
reopen condition of DW-647)."""
import json
import os
import re
import subprocess
import sys
import unittest

from ocudocket.engine import need, today
from ocudocket_io import csv_files, manifest
from tests.test_order_short_parts_catalog import name_of, parts_of_the_dataset

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CATALOGS = os.path.join(REPO, "ci", "catalogs.py")
TODAY = "short-today."
ORDER = "order-short-parts."
PART_KEY = re.compile(r"^part\d{3}\.")
SECOND = os.path.join(REPO, "data", "second")


def dump():
    done = subprocess.run([sys.executable, "-I", CATALOGS, "dump", REPO], capture_output=True, text=True, check=False)
    assert done.returncode == 0, done.stderr
    return json.loads(done.stdout)


def parts_with_words(entries, prefix):
    """The parts (by uid) that hold at least one key of their own in the catalog with the prefix."""
    return sorted({key[len(prefix):].split(".")[0].upper() for key in entries if key.startswith(prefix) and PART_KEY.match(key[len(prefix):])})


class PartNamesTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.entries = dump()
        cls.parts = parts_of_the_dataset()

    def test_both_catalogs_hold_words_for_exactly_the_parts_of_the_dataset(self):
        self.assertTrue(self.parts)
        self.assertEqual(parts_with_words(self.entries, TODAY), self.parts, "short today")
        self.assertEqual(parts_with_words(self.entries, ORDER), self.parts, "order short parts")

    def test_both_kinds_name_every_part_the_same_way(self):
        for part in self.parts:
            code = part.lower()
            for today, order in (("one", "one"), ("many", "many"), ("needed", "need")):
                with self.subTest(part=part, key=today):
                    left, right = TODAY + code + "." + today, ORDER + code + "." + order
                    self.assertEqual(self.entries[left], self.entries[right], "%s: %s differs from %s" % (part, left, right))
            with self.subTest(part=part, key="one is the dataset name"):
                self.assertEqual(self.entries[TODAY + code + ".one"], name_of(part), "%s: short-today.%s.one is not the dataset's name" % (part, code))


class SecondDatasetPartNamesTest(unittest.TestCase):
    """U-240 A-4: the parts of data/second, read from the committed folder."""

    @classmethod
    def setUpClass(cls):
        cls.entries = dump()
        cls.tables = csv_files.read(SECOND)
        cls.as_of = manifest.load(SECOND)["snapshotDate"]
        cls.parts = sorted({row["part"] for row in need.bill_of_materials(cls.tables) if not row["alternate"]})
        cls.names = {row["ID"]: row["Name"] for row in cls.tables["SC_Data.Product"]}

    def test_both_catalogs_hold_words_for_exactly_the_parts_of_the_second_dataset(self):
        self.assertTrue(self.parts)
        self.assertEqual(parts_with_words(self.entries, TODAY), self.parts, "short today")
        self.assertEqual(parts_with_words(self.entries, ORDER), self.parts, "order short parts")

    def test_both_kinds_name_every_part_of_the_second_dataset_the_same_way_and_by_its_name(self):
        for part in self.parts:
            code = part.lower()
            for today_word, order_word in (("one", "one"), ("many", "many"), ("needed", "need")):
                with self.subTest(part=part, key=today_word):
                    left, right = TODAY + code + "." + today_word, ORDER + code + "." + order_word
                    self.assertEqual(self.entries[left], self.entries[right], "%s: %s differs from %s" % (part, left, right))
            with self.subTest(part=part, key="one is the dataset name"):
                self.assertEqual(self.entries[TODAY + code + ".one"], self.names[part], "%s: short-today.%s.one is not the dataset's name" % (part, code))

    def test_every_part_that_is_short_today_on_the_second_dataset_has_catalog_words(self):
        short = [one["part"] for one in today.parts_short_today(self.tables, self.as_of)["parts"]]
        self.assertTrue(short, "no part is short today on the second dataset")
        for part in short:
            with self.subTest(part=part):
                self.assertIn(part, parts_with_words(self.entries, TODAY), "%s is short today and has no short-today words (DW-647)" % part)


if __name__ == "__main__":
    unittest.main()
