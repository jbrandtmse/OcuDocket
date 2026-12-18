"""Story 21.7 (QA): pins that test_second_dataset's NoClaim contract and test_readme_second_dataset's sentence pin cannot be loosened
without a test going red. The wording is pinned here by its own literal, not through RECORDED, so a change of RECORDED together with
the README part still fails; so is the core of the retired wording, not through RETIRED, which fails in every form and file. The
README's own text is the one place that may hold the claim, and its path pattern is anchored; the by-hand rule holds in both word
orders and any case. Needs the repository's files only; no instance. Every claim word is built from parts, so this file holds no line
that NoClaim flags."""
import os
import re
import unittest

from tests import dataset_cache, test_second_dataset
from tests.test_second_dataset import CLAIM_PLACES, CLAIM_SKIP, RECORDED, flagged

ROOT = dataset_cache.ROOT
PART = "docs/readme/80-second-dataset.md"
# The wording the owner fixed in the answer to inbox U-257 (the S-7 review, with its scope), written here once more, apart from RECORDED.
RULED = "were " + "check" + "ed against the CSV files: most by an independent recompute, and the week-by-week simulation's results by a review"
LAST_SENTENCE = "Its figures, worked by the same rules, are in `expected/second/2026-12-11/`. Its expected figures " + RULED + "."
# The core of the wording that S-7 first allowed and U-257 retired, written here once more, apart from RETIRED.
RETIRED_CORE = "against the CSV files by an independent recom" + "pute"
HAND = "by" + " hand"
ABOUT = "The second " + "dataset's figures "


def part_lines():
    with open(os.path.join(ROOT, *PART.split("/")), encoding="utf-8") as handle:
        return handle.read().splitlines()


class RecordedWording(unittest.TestCase):
    def test_recorded_is_the_ruled_wording(self):
        self.assertEqual(RECORDED, RULED)

    def test_the_paragraph_line_of_the_part_ends_with_the_ruled_sentence_and_holds_it_once(self):
        lines = [line for line in part_lines() if "expected/second/2026-12-11/" in line and "worked by the same rules" in line]
        self.assertEqual(len(lines), 1)
        self.assertTrue(lines[0].endswith(LAST_SENTENCE), lines[0][-200:])
        self.assertEqual(lines[0].count(RULED), 1)

    def test_the_paragraph_line_is_the_third_line_of_the_part(self):
        lines = part_lines()
        self.assertTrue(lines[2].endswith(LAST_SENTENCE))

    def test_the_paragraph_line_is_plain_ascii_in_us_spelling(self):
        line = part_lines()[2]
        self.assertNotRegex(line, r"[^\x00-\x7f]")
        self.assertNotRegex(line, r"(?i)\b(?:recognis|organis|colour|behaviour|centre|catalogue|analys(?:e|ed|ing)\b|whilst)")


class RetiredWording(unittest.TestCase):
    def test_retired_is_the_core_of_the_retired_wording(self):
        self.assertEqual(test_second_dataset.RETIRED, RETIRED_CORE)

    def test_the_retired_wording_is_flagged_with_or_without_its_first_and_last_words_in_every_file(self):
        verb = "check" + "ed "
        for name in (PART, "README.md", "docs/readme/05-bonus.md", "docs/notes.md", "python/x.py"):
            for line in (
                "Its figures were " + verb + RETIRED_CORE + " and a review.",
                "| Build Your Own Dataset | Its expected figures, " + verb + RETIRED_CORE + " and a review | + |",
                "Its expected figures were " + verb + RETIRED_CORE + ".",
            ):
                self.assertTrue(flagged(name, line), (name, line))


class ClaimPlaces(unittest.TestCase):
    def test_the_readmes_own_text_is_the_top_level_readme_and_the_parts_directly_under_docs_readme(self):
        for name in ("README.md", "docs/readme/80-second-dataset.md", "docs/readme/00-x.md"):
            self.assertTrue(CLAIM_PLACES.match(name), name)

    def test_nothing_else_is_the_readmes_own_text(self):
        for name in (
            "docs/readme/sub/x.md",
            "docs/readme/x.md.bak",
            "docs/readme/x.txt",
            "docs/README.md",
            "web/README.md",
            "xREADME.md",
            "README.md.orig",
            "old/docs/readme/x.md",
            "docs/readme/",
        ):
            self.assertIsNone(CLAIM_PLACES.match(name), name)

    def test_the_recorded_wording_is_flagged_in_each_file_outside_the_readmes_text(self):
        line = ABOUT + RECORDED + "."
        for name in ("docs/readme/sub/x.md", "docs/readme/x.md.bak", "docs/README.md", "xREADME.md", "web/README.md"):
            self.assertTrue(flagged(name, line), name)
            self.assertTrue(flagged(name, "Its figures " + RECORDED + "."), name)


class Exemptions(unittest.TestCase):
    def test_the_noclaim_docstring_names_claim_skip_and_each_exempt_folder(self):
        self.assertIn("CLAIM_SKIP", test_second_dataset.NoClaim.__doc__)
        self.assertEqual(CLAIM_SKIP, ("_bmad-output/", "_bmad/", ".claude/"))
        for folder in CLAIM_SKIP:
            self.assertIn(folder, test_second_dataset.NoClaim.__doc__)


class ByHand(unittest.TestCase):
    def test_a_by_hand_line_about_the_dataset_is_flagged_in_either_order_and_any_case(self):
        for name in (PART, "README.md", "docs/notes.md", "python/x.py"):
            for line in (
                "The second " + "dataset was worked " + HAND + ".",
                "Worked " + HAND + ": the generated " + "dataset.",
                "The Second " + "Dataset was worked " + HAND.upper() + ".",
                "Worked " + HAND.title() + " on the generated " + "dataset.",
            ):
                self.assertTrue(flagged(name, line), (name, line))

    def test_by_hand_without_the_dataset_is_not_flagged(self):
        self.assertFalse(flagged("ci/x.sh", "Safari is tried " + HAND + "."))


if __name__ == "__main__":
    unittest.main()
