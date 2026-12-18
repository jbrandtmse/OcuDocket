"""Tier 1: the committed generated dataset, data/second. It pins that the folder is the generator's output for seed 1 at the snapshot
date 2026-12-11 byte for byte, that expected/second holds only its snapshot date's folder (test_second_expected pins the files), that the rules core reads it and
decides (all five kinds, no part set aside), and the two conditions that the dataset must keep: DW-602 (no part that is short today has two purchase prices) and
U-209 (every purchase order line has a requested date, and no purchase order line is part shipped). It also pins that the parts,
baskets and suppliers are those the text catalogs word, each named as the catalogs name it (read as ci/catalogs.py dump prints them),
and that a claim about this dataset's figures stands only in the README's own text, only in the recorded sentence, and never with the
hand words (NoClaim). It reads through ocudocket_io and the engine, writes only to its
own temporary folder, runs ci/catalogs.py dump and git ls-files as subprocesses, and starts no instance."""
import csv
import json
import os
import re
import subprocess
import sys
import tempfile
import unittest
from decimal import Decimal
from fractions import Fraction

from ocudocket import plugins
from ocudocket.engine import deliveries, today
from ocudocket_io import csv_files
from ocudocket_tools import generator

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FOLDER = os.path.join(ROOT, "data", "second")
SEED = "1"
DATE = "2026-12-11"
HORIZON = "2027-01-31"
MINIMUM_DAYS = 21
KINDS = ("shipping-rule", "stop-buying", "order-short-parts", "move-suppliers", "short-today")
ORDER_LINES = "SC_Data.PurchaseOrderLine"
ORDERS = "SC_Data.PurchaseOrder"
PART_KEY = re.compile(r"^order-short-parts\.(part[0-9]{3})\.one$")
# A catalog key that words a record by its id: <area>.<id>.<word>. The ids are those of the supplied dataset's parts, baskets and
# suppliers; a key with any other segment of letters, an optional hyphen and 3 or more digits is not one of the three kinds the test
# knows, and fails it.
ID_SEGMENT = re.compile(r"^[a-z]+-?[0-9]{3,}$")
KNOWN_ID = re.compile(r"^(?:(?:part|prod)[0-9]{3}|sup-[0-9]{4})$")
# The keys whose word is the record's name: order-short-parts.<part or basket>.one, and <order-short-parts or move-suppliers>.<supplier>.name.
NAMED_KEY = re.compile(r"^(?:order-short-parts\.((?:part|prod)[0-9]{3})\.one|(?:order-short-parts|move-suppliers)\.(sup-[0-9]{4})\.name)$")
SHORT_TODAY_WORDS = ("many", "needed", "one", "per-unit", "title")


def read_bytes(folder):
    """{name: bytes} of every entry of the folder; an entry that is not a file is a name with None."""
    found = {}
    for name in os.listdir(folder):
        path = os.path.join(folder, name)
        if os.path.isfile(path):
            with open(path, "rb") as handle:
                found[name] = handle.read()
        else:
            found[name] = None
    return found


def manifest_of(folder):
    with open(os.path.join(folder, "manifest.json"), encoding="utf-8") as handle:
        return json.load(handle)


class Committed(unittest.TestCase):
    """The committed folder, read once for the class, and the generator's output for the same seed and date."""

    @classmethod
    def setUpClass(cls):
        cls.manifest = manifest_of(FOLDER)
        cls.committed = read_bytes(FOLDER)
        holder = tempfile.TemporaryDirectory()
        cls.addClassCleanup(holder.cleanup)
        cls.fresh_folder = os.path.join(holder.name, "dataset")
        generator.main([SEED, DATE, cls.fresh_folder])
        cls.fresh = read_bytes(cls.fresh_folder)


class Folder(Committed):
    def test_the_manifest_records_the_seed_and_the_snapshot_date(self):
        self.assertEqual(self.manifest["generator"]["seed"], SEED)
        self.assertEqual(self.manifest["snapshotDate"], DATE)
        self.assertEqual(self.manifest["generator"]["tool"], "ocudocket_tools.generator")
        self.assertEqual(self.manifest["name"], "Generated dataset, seed %s" % SEED)
        self.assertEqual(self.manifest["horizon"], HORIZON)
        self.assertEqual(list(self.manifest), ["name", "snapshotDate", "horizon", "generator", "files"])

    def test_the_folder_is_the_generators_output_byte_for_byte(self):
        self.assertEqual(sorted(self.committed), sorted(self.fresh))
        for name in sorted(self.fresh):
            with self.subTest(file=name):
                self.assertTrue(self.committed[name] == self.fresh[name], "%s differs from the generator's output" % name)

    def test_the_folder_holds_the_manifest_and_the_17_listed_files_only(self):
        listed = [entry["file"] for entry in self.manifest["files"]]
        self.assertEqual(len(listed), 17)
        self.assertEqual(sorted(self.committed), sorted(listed + ["manifest.json"]))
        self.assertTrue(all(content is not None for content in self.committed.values()))

    def test_every_file_is_utf_8_with_no_bom_and_lf_endings(self):
        for name, content in sorted(self.committed.items()):
            with self.subTest(file=name):
                content.decode("utf-8")
                self.assertFalse(content.startswith(b"\xef\xbb\xbf"))
                self.assertNotIn(b"\r", content)
                self.assertTrue(content.endswith(b"\n"))


class ExpectedFolder(unittest.TestCase):
    def test_expected_second_holds_only_the_snapshot_dates_folder_and_no_other_path_is_named_second(self):
        expected = os.path.join(ROOT, "expected")
        self.assertTrue(os.path.isdir(os.path.join(expected, "supplied")))
        self.assertEqual(os.listdir(os.path.join(expected, "second")), [DATE])
        named = []
        for base, folders, files in os.walk(expected):
            for name in folders + files:
                if name.split(".")[0].lower() == "second":
                    named.append(os.path.relpath(os.path.join(base, name), ROOT))
        self.assertEqual(named, ["expected/second"])


class PartNames(unittest.TestCase):
    """The text catalogs word each part, basket and supplier by its id, with the supplied dataset's names. The second dataset's parts,
    baskets and suppliers must be those records, named as the catalogs name them, so that no decision on it names the wrong one. The
    catalogs are read as ci/catalogs.py dump prints them."""

    @classmethod
    def setUpClass(cls):
        dump = subprocess.run([sys.executable, "-I", "-B", os.path.join(ROOT, "ci", "catalogs.py"), "dump", ROOT], capture_output=True, check=True)
        cls.catalog = json.loads(dump.stdout.decode("utf-8"))
        with open(os.path.join(FOLDER, "products.csv"), newline="", encoding="utf-8") as handle:
            cls.parts = {row["ID"].lower(): row["Name"] for row in csv.DictReader(handle) if row["Type"] == "Part"}
        if len(cls.parts) != generator.PARTS:
            raise AssertionError("products.csv holds %d parts, not %d" % (len(cls.parts), generator.PARTS))
        with open(os.path.join(FOLDER, "products.csv"), newline="", encoding="utf-8") as handle:
            cls.names = {row["ID"].lower(): row["Name"] for row in csv.DictReader(handle)}
        with open(os.path.join(FOLDER, "suppliers.csv"), newline="", encoding="utf-8") as handle:
            cls.names.update({row["ID"].lower(): row["Name"] for row in csv.DictReader(handle)})

    def test_the_parts_are_the_parts_the_catalogs_word(self):
        worded = {match.group(1) for match in map(PART_KEY.match, self.catalog) if match}
        self.assertTrue(worded)
        self.assertEqual(set(self.parts), worded)

    def test_each_part_is_named_as_the_order_short_parts_catalog_names_it(self):
        self.assertEqual(self.parts, {part: self.catalog["order-short-parts.%s.one" % part] for part in self.parts})

    def test_every_id_a_catalog_words_is_a_row_of_the_dataset_with_the_catalogs_name(self):
        """One test over the whole dump: each key that words a name (a part, a basket or a supplier) has a row with that id in
        products.csv or suppliers.csv, and the row's Name is the catalog's word. A key with a segment of letters, an optional hyphen and
        3 or more digits that is not one of those ids fails."""
        named = {}
        unknown = []
        for key, word in self.catalog.items():
            unknown += [key for segment in key.split(".") if ID_SEGMENT.match(segment) and not KNOWN_ID.match(segment)]
            match = NAMED_KEY.match(key)
            if match:
                named[key] = (match.group(1) or match.group(2), word)
        self.assertEqual(unknown, [])
        kinds = {identifier[:3] for identifier, _ in named.values()}
        self.assertEqual(kinds, {"par", "pro", "sup"})
        wrong = {key: (word, self.names.get(identifier)) for key, (identifier, word) in sorted(named.items()) if self.names.get(identifier) != word}
        self.assertEqual(wrong, {})

    def test_the_baskets_and_suppliers_are_those_the_catalogs_word(self):
        worded = {match.group(1) or match.group(2) for match in map(NAMED_KEY.match, self.catalog) if match}
        found = {identifier for identifier in self.names if identifier.startswith(("part", "prod", "sup-"))}
        self.assertEqual(found, worded)

    def test_every_part_has_its_short_today_words(self):
        missing = ["short-today.%s.%s" % (part, word) for part in sorted(self.parts) for word in SHORT_TODAY_WORDS if "short-today.%s.%s" % (part, word) not in self.catalog]
        self.assertEqual(missing, [])


# The words that no repository text may use about this dataset's figures, except the recorded wording in the README's own text. The
# patterns are built from parts so that this file does not hold them.
_DATASET = r"(?:second|generated) dataset"
_VERB = r"(?:check" + "ed|review" + "ed)"
_HAND = "by" + " hand"
CLAIM = re.compile(r"%s.*%s|%s.*%s" % (_DATASET, _VERB, _VERB, _DATASET), re.IGNORECASE)
# The two hand words in any case, parted by any run of spaces or a hyphen.
HAND = re.compile(r"\bby[\s-]+" + "hand", re.IGNORECASE)
# A line that names the dataset and says the figures were worked by hand, in either order; no file may hold one.
BY_HAND = re.compile(r"%s.*%s|%s.*%s" % (_DATASET, HAND.pattern, HAND.pattern, _DATASET), re.IGNORECASE)
# The one wording of the claim, as the owner fixed it in the answer to inbox U-257 (the S-7 review of the expected figures, with its
# scope), built from parts.
RECORDED = "were " + "check" + "ed against the CSV files: most by an independent recompute, and the week-by-week simulation's results by a review"
# The one sentence that holds it, as the README's text must hold it: exact, with its subject and its closing period.
RECORDED_SENTENCE = "Its expected figures " + RECORDED + "."
RECORDED_EXACT = re.compile(re.escape(RECORDED_SENTENCE))
# The recorded wording in any case, its words parted by any run of spaces, line breaks, comment marks or punctuation.
RECORDED_ANY = re.compile(r"[\W_]+".join(re.findall(r"[A-Za-z0-9]+", RECORDED)), re.IGNORECASE)
# In the README's text, the recompute word stands only inside the recorded sentence.
RECOMPUTE = re.compile(r"recomput", re.IGNORECASE)
# The core of the wording that S-7 first allowed and U-257 retired (it said every figure was recomputed, the simulation's results too).
# No file may hold it, in any case or spacing, with or without the words around it. Built from parts.
RETIRED = "against the CSV files by an independent recom" + "pute"
RETIRED_ANY = re.compile(r"[\W_]+".join(re.findall(r"[A-Za-z0-9]+", RETIRED)), re.IGNORECASE)
# The README's own text: its parts and the README assembled from them. The only files that may hold the recorded wording.
CLAIM_PLACES = re.compile(r"^(?:README\.md|docs/readme/[^/]+\.md)$")
# Tracked or unignored text that may name the words: the build's planning and tooling folders (the same exclusions as the story's search).
CLAIM_SKIP = ("_bmad-output/", "_bmad/", ".claude/")


def allowed(name, line):
    """True when a line that matches CLAIM, holds the recorded wording or, in the README's text, the recompute word may stand: a README
    text file, the exact recorded sentence in the line, no other claim and no other recompute word left once that sentence is removed,
    and no hand words."""
    rest = RECORDED_EXACT.sub("", line)
    return bool(
        CLAIM_PLACES.match(name)
        and RECORDED_EXACT.search(line)
        and not CLAIM.search(rest)
        and not RECOMPUTE.search(rest)
        and not HAND.search(line)
    )


def flagged(name, line):
    """True when a line breaks the contract: it names the dataset and has the hand words, or holds the retired wording (any file); or it
    matches CLAIM, holds the recorded wording in any case or spacing or, in the README's text, holds the recompute word, and is not
    allowed."""
    if BY_HAND.search(line) or RETIRED_ANY.search(line):
        return True
    recompute = CLAIM_PLACES.match(name) and RECOMPUTE.search(line)
    return bool(CLAIM.search(line) or RECORDED_ANY.search(line) or recompute) and not allowed(name, line)


def flagged_lines(name, text):
    """The numbers of a file's lines that break the contract: each flagged line, each line where the retired wording starts and, outside
    the README's own text, each line where the recorded wording starts, also when they run over several lines."""
    numbers = {number for number, line in enumerate(text.splitlines(), 1) if flagged(name, line)}
    numbers.update(text.count("\n", 0, match.start()) + 1 for match in RETIRED_ANY.finditer(text))
    if not CLAIM_PLACES.match(name):
        numbers.update(text.count("\n", 0, match.start()) + 1 for match in RECORDED_ANY.finditer(text))
    return sorted(numbers)


class NoClaim(unittest.TestCase):
    """AC 2: a line that matches CLAIM (the figures of the second or generated dataset called verified) stands only in the README's own text
    (docs/readme/*.md and README.md) and only in the exact recorded sentence (RECORDED_SENTENCE), with no second claim, no other recompute
    word and no hand words on the line; in the README's text, a line with the recompute word must be such a line. The recorded wording
    itself, in any case or spacing and also over several lines, stands only in the README's own text. The retired wording (RETIRED_ANY)
    fails in every file, also over several lines. A line that names the dataset and has the hand words fails in every file. The search
    runs over the files that git tracks or leaves unignored, except the build's planning and tooling folders, which are exempt
    (CLAIM_SKIP: _bmad-output/, _bmad/ and .claude/)."""

    def test_flagged_confines_the_claim_to_the_readmes_text_and_the_recorded_wording(self):
        part, readme, other = "docs/readme/80-second-dataset.md", "README.md", "docs/notes.md"
        about = "The second " + "dataset's figures "
        claim = "It holds the second " + "dataset. " + RECORDED_SENTENCE
        second = claim + " " + about + "were " + "review" + "ed."
        by_hand = RECORDED_SENTENCE + " Not " + _HAND + "."
        for name in (part, readme, "docs/readme/50-other.md"):
            self.assertFalse(flagged(name, claim), name)
            self.assertFalse(flagged(name, RECORDED_SENTENCE), name)
            self.assertFalse(flagged(name, "| Build Your Own Dataset | A second " + "dataset. " + RECORDED_SENTENCE + " | + |"), name)
        for name in (other, "python/x.py", "ci/x.sh"):
            self.assertTrue(flagged(name, claim), name)
            self.assertTrue(flagged(name, RECORDED_SENTENCE), name)
        for name in (part, readme, other):
            self.assertTrue(flagged(name, second), name)
            self.assertTrue(flagged(name, by_hand), name)
            self.assertTrue(flagged(name, "the second " + "dataset, " + _HAND), name)
            self.assertTrue(flagged(name, about + "were " + "check" + "ed against the data by a review."), name)
            self.assertTrue(flagged(name, about + "were " + "check" + "ed " + RETIRED + " and a review."), name)
        self.assertFalse(flagged(other, "Safari and Firefox are check" + "ed " + _HAND + "."))
        for name in (part, readme, "docs/readme/50-other.md"):
            self.assertTrue(flagged(name, "Its figures " + RECORDED + ", " + _HAND + "."), name)
            self.assertTrue(flagged(name, about + RECORDED + "ed by the owner."), name)
            self.assertTrue(flagged(name, "Its figures " + RECORDED + "er's sign-off."), name)
            self.assertTrue(flagged(name, "Its figures " + RECORDED.upper() + "."), name)
            self.assertTrue(flagged(name, "Its figures " + RECORDED + "."), name)
            self.assertTrue(flagged(name, "The supplied " + "dataset's figures " + RECORDED + "."), name)
            self.assertTrue(flagged(name, RECORDED_SENTENCE + " The rest were recom" + "puted too."), name)
            self.assertTrue(flagged(name, RECORDED_SENTENCE.replace("most", "all")), name)
        for name in (part, readme, other, "python/x.py"):
            self.assertTrue(flagged(name, "Its figures " + RETIRED + "."), name)
            self.assertTrue(flagged(name, "| Verified | Its expected figures " + RETIRED.upper() + " |"), name)
            self.assertTrue(flagged(name, "Its figures " + RECORDED.replace(":", "").replace(",", "") + "."), name)
        for line in (
            "Its figures " + RECORDED.capitalize() + ".",
            "Its figures " + RECORDED.replace(" ", "  ") + ".",
            "Its figures " + RECORDED.replace(":", "").replace(",", "") + ".",
        ):
            self.assertTrue(flagged(other, line), line)
        for words in ("by-" + "hand", "By\t" + "Hand", "by  " + "hand"):
            self.assertTrue(flagged(other, "the second " + "dataset, " + words), words)
        self.assertFalse(flagged(other, "the second " + "dataset is nearby" + " hand" + "outs."))

    def test_flagged_lines_finds_the_recorded_wording_over_two_lines_outside_the_readmes_text(self):
        words = RECORDED.split(" ")
        text = "x = 1\n# Its figures " + " ".join(words[:7]) + "\n# " + " ".join(words[7:]) + ".\n"
        self.assertEqual(flagged_lines("python/x.py", text), [2])
        self.assertEqual(flagged_lines("docs/readme/50-other.md", text), [3])
        self.assertEqual(flagged_lines("python/x.py", "x = 1\nIts figures " + RECORDED + ".\n"), [2])
        retired = RETIRED.split(" ")
        wrapped = "x = 1\n# Its figures " + " ".join(retired[:6]) + "\n# " + " ".join(retired[6:]) + ".\n"
        self.assertEqual(flagged_lines("python/x.py", wrapped), [2])
        for name in ("docs/readme/50-other.md", "README.md"):
            self.assertEqual(flagged_lines(name, wrapped), [2, 3], name)

    def test_the_claim_is_allowed_only_in_the_readmes_text_and_only_in_the_recorded_wording(self):
        try:
            listing = subprocess.run(
                ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"], cwd=ROOT, capture_output=True, check=True
            ).stdout
        except (OSError, subprocess.CalledProcessError):
            self.skipTest("not a git work tree")
        found = []
        for name in listing.decode("utf-8", "replace").split("\0"):
            if not name or name.startswith(CLAIM_SKIP) or not os.path.isfile(os.path.join(ROOT, name)):
                continue
            with open(os.path.join(ROOT, name), "rb") as handle:
                data = handle.read()
            if b"\0" in data:
                continue
            found.extend("%s:%d" % (name, number) for number in flagged_lines(name, data.decode("utf-8", "replace")))
        self.assertEqual(found, [])


class Tables(unittest.TestCase):
    """The tables of the committed folder, read through the rules core's reader."""

    @classmethod
    def setUpClass(cls):
        cls.manifest = manifest_of(FOLDER)
        cls.tables = csv_files.read(FOLDER)
        cls.as_of = cls.manifest["snapshotDate"]


class RulesCore(Tables):
    def test_the_rules_core_decides_all_five_kinds_and_sets_no_part_aside(self):
        listed = plugins.scan(["0", "1", "2a", "3"])
        context = {"dataset": "second", "asOf": self.as_of, "horizon": self.manifest["horizon"], "settings": {"minimum-days": str(MINIMUM_DAYS)}}
        self.assertEqual(plugins.unpriced(self.tables), [])
        found = plugins.detect(listed, self.tables, context, None)
        decisions = sorted(one["kind"] for one in found if one["group"] == "kinds")
        self.assertGreaterEqual(len(decisions), 1)
        self.assertEqual(sorted(set(decisions)), sorted(KINDS))


class DW602(Tables):
    """DW-602: no part that is short today has two purchase prices."""

    def test_every_part_has_exactly_one_unit_price(self):
        prices = {}
        for row in self.tables[ORDER_LINES]:
            quantity = Decimal(row["Quantity"])
            if quantity > 0:
                prices.setdefault(row["ProductId"], set()).add(Fraction(Decimal(row["Value"])) / Fraction(quantity))
        self.assertTrue(prices)
        self.assertEqual({part: sorted(found) for part, found in prices.items() if len(found) != 1}, {})

    def test_no_part_is_short_today_and_has_two_prices(self):
        prices = {}
        for row in self.tables[ORDER_LINES]:
            quantity = Decimal(row["Quantity"])
            if quantity > 0:
                prices.setdefault(row["ProductId"], set()).add(Fraction(Decimal(row["Value"])) / Fraction(quantity))
        two_prices = {part for part, found in prices.items() if len(found) > 1}
        short = {one["part"] for one in today.parts_short_today(self.tables, DATE, MINIMUM_DAYS)["parts"]}
        self.assertTrue(short, "the intersection would be empty for want of a part short today")
        self.assertEqual(short & two_prices, set())


class U209(Tables):
    """U-209: a plan limit that the dataset must never reach: a line with no requested date, and a part-shipped line."""

    def test_every_purchase_order_has_both_requested_dates(self):
        orders = self.tables[ORDERS]
        self.assertTrue(orders)
        self.assertEqual([row["ID"] for row in orders if not row["RequestShipDate"].strip() or not row["RequestedDeliveryDate"].strip()], [])

    def test_every_line_on_order_has_a_requested_date(self):
        lines = self.on_order()
        self.assertTrue(lines)
        self.assertEqual([line["uid"] for line in lines if not line["requested"]], [])

    def test_no_purchase_order_line_is_part_shipped(self):
        shipments = deliveries.supply_shipments(self.tables)
        shipped = {}
        for shipment in shipments:
            for line in shipment["lines"]:
                shipped[line["orderLine"]] = shipped.get(line["orderLine"], Decimal(0)) + line["units"]
        lines = deliveries.purchase_order_lines(self.tables)
        self.assertTrue(lines)
        part = [line["uid"] for line in lines if 0 < shipped.get(line["uid"], Decimal(0)) < line["units"]]
        self.assertEqual(part, [])

    def test_no_line_on_order_has_a_supply_shipment_line(self):
        shipped = {line["orderLine"] for shipment in deliveries.supply_shipments(self.tables) for line in shipment["lines"]}
        lines = self.on_order()
        self.assertTrue(lines)
        self.assertEqual([line["uid"] for line in lines if line["uid"] in shipped], [])

    def on_order(self):
        return deliveries.on_order(
            deliveries.purchase_orders(self.tables), deliveries.purchase_order_lines(self.tables), deliveries.supply_shipments(self.tables)
        )


if __name__ == "__main__":
    unittest.main()
