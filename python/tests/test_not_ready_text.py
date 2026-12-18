"""Tier 1: the not-ready refusal's sentence (common.error.not-ready, DW-751, DW-795) and the README's IPM part
(docs/readme/11-ipm.md). The sentence says that OcuDocket has not finished its install or its restart, that the press changed
nothing, and to wait and press again; it names no command, no class and no namespace, and says neither undo nor reset. The
readiness check (IsReady, its 1 and 0, and what to do when it keeps printing 0) is in the IPM part."""
import importlib.util
import os
import re
import unittest

from tests import dataset_cache

ROOT = dataset_cache.ROOT
IPM_PART = os.path.join(ROOT, "docs", "readme", "11-ipm.md")
KEY = "common.error.not-ready"
GOLDEN = ("Not applied. OcuDocket has not finished its install or its restart, so your press changed nothing. "
          "Wait, then press again.")
IPM_CHECK = ("To see whether it has passed, run Write ##class(OcuDocket.Core.SavedCopy).IsReady() in the SC namespace: "
             "it prints 1 once it has, and 0 while it has not. If it keeps printing 0, the install did not finish: "
             "install again on a clean instance of the image.")


def catalog():
    """Every catalog entry's text, by key (ci/catalogs.py)."""
    spec = importlib.util.spec_from_file_location("ocd_catalogs", os.path.join(ROOT, "ci", "catalogs.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return {key: value[2] for key, value in module.collect(ROOT, []).items()}


def ipm_words():
    """The IPM part's text with its backticks taken out and the lines joined."""
    with open(IPM_PART, encoding="utf-8") as handle:
        return " ".join(handle.read().replace("`", "").split())


class NotReadyText(unittest.TestCase):
    def test_the_sentence_is_the_owners_and_ends_with_wait_then_press_again(self):
        sentence = catalog()[KEY]
        self.assertEqual(sentence, GOLDEN)

    def test_the_sentence_names_no_command_class_or_namespace(self):
        sentence = catalog()[KEY]
        for word in ("##class", "IsReady", "Write ", "namespace"):
            self.assertNotIn(word, sentence)

    def test_the_ipm_part_holds_the_check_its_meaning_and_what_to_do_when_it_keeps_printing_0(self):
        self.assertIn(IPM_CHECK, ipm_words())

    def test_the_sentence_opens_with_the_refusal_words_and_says_nothing_it_may_not(self):
        sentence = catalog()[KEY]
        self.assertTrue(sentence.startswith("Not applied. "), sentence)
        self.assertIn("so your press changed nothing", sentence)
        self.assertIsNone(re.search(r"undo|reset", sentence, re.I), sentence)
        self.assertIsNone(re.search(r"\d{3,}", sentence), sentence)


if __name__ == "__main__":
    unittest.main()
