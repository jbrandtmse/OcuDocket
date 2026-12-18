"""Tier 1 (QA, Story 7.11): the US-spelling rule of the catalog lint (ci/catalogs.py BRITISH, U-93, U-97) on its own words.

Every British form of the list is found and named by its label, and no valid US word is refused: the US form of each listed
word, its inflections, and nearby words that share a stem (analysis, analyses, organism, programmer, greyhound, parameter).
The word that the static checks forbid in the tree is built from two pieces here, so this file does not hold it."""
import importlib.util
import os
import re
import unittest

from tests import dataset_cache

# The British spelling of license is forbidden in any committed text (ci/static-checks.sh), so it is built, not written.
BRITISH_LICENSE = "licen" + "ce"

# British form -> the label the lint names it by.
BRITISH_FORMS = {
    "colour": "colour", "colours": "colour", "coloured": "colour", "colouring": "colour",
    "colourful": "colour", "favour": "favour", "favourite": "favour", "favourable": "favour", "behaviour": "behaviour",
    "behavioural": "behaviour", "honour": "honour", "honourable": "honour", "neighbour": "neighbour", "neighbouring": "neighbour",
    "neighbourhood": "neighbour", "flavour": "flavour", "flavoured": "flavour", "vapour": "vapour", "vapours": "vapour",
    "mould": "mould", "mouldy": "mould", "labelled": "labelled", "labelling": "labelled",
    "cancelled": "cancelled", "modelled": "modelled", "travelled": "travelled", "traveller": "travelled",
    "centre": "centre", "centres": "centre", "metre": "metre", "litres": "litre", "catalogue": "catalogue",
    "programme": "programme", "grey": "grey", "greyed": "grey", "greying": "grey", "greys": "grey",
    "optimise": "optimise", "optimises": "optimise", "optimised": "optimise", "optimising": "optimise",
    "customise": "customise", "customises": "customise", "customised": "customise", "customising": "customise",
    "authorise": "authorise", "authorises": "authorise", "authorised": "authorise", "authorising": "authorise",
    "finalise": "finalise", "finalises": "finalise", "finalised": "finalise", "finalising": "finalise",
    "optimisation": "optimise", "customisations": "customise", "authorisation": "authorise", "finalisation": "finalise",
    "analyse": "analyse", "analysed": "analyse", "analysing": "analyse",
    "organise": "organise", "organised": "organise", "organising": "organise", "organisation": "organise",
    "recognise": "recognise", "realised": "realise", "summarise": "summarise", "prioritised": "prioritise",
    "minimise": "minimise", "maximising": "maximise", BRITISH_LICENSE: "license", BRITISH_LICENSE + "s": "license",
    "whilst": "whilst", "amongst": "amongst", "judgement": "judgement", "defence": "defence", "offences": "offence",
}

US_WORDS = """
color colors colored coloring colorful favorite favorites favorable behavior behaviors behavioral honor honored honorable neighbor
neighbors neighboring neighborhood flavor flavored vapor vapors vaporize mold molds moldy molding
label labels labeled labeling cancel canceled canceling model models modeled modeling traveled traveling traveler
center centers centered centrally meter meters kilometer thermometer diameter parameter parameters liter liters
catalog catalogs cataloged program programs programmed programmer gray grayed graying greyhound
optimize optimized optimizing optimization customize customized customizing customization
authorize authorized authorizing authorization finalize finalized finalizing finalization
analysis analyses analyze analyzed analyzing analyst analytics organize organized organizing organization organizations organism organist
recognize recognized recognition realize realized realization realistic summarize summarized summary prioritize prioritized
minimize maximize license licenses licensed licensing licensee while among judgment defense defenses offense offenses defensive offensive
""".split()


def lint():
    """ci/catalogs.py, loaded from its file."""
    spec = importlib.util.spec_from_file_location("ocd_catalogs_spelling", os.path.join(dataset_cache.ROOT, "ci", "catalogs.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def found(text):
    """The labels of the BRITISH patterns that match the text, ignoring case (as the lint does)."""
    return [label for label, pattern in lint().BRITISH if re.search(pattern, text, re.I)]


class CatalogSpellingTest(unittest.TestCase):
    def test_each_british_form_is_found_and_named_by_its_label(self):
        for word, label in BRITISH_FORMS.items():
            with self.subTest(word=word):
                self.assertEqual(found("The %s of the lot" % word), [label])

    def test_a_british_form_is_found_in_capitals_and_inside_a_sentence(self):
        self.assertEqual(found("COLOUR"), ["colour"])
        self.assertEqual(found("Reviewed whilst the lot was held."), ["whilst"])

    def test_every_label_of_the_list_has_a_form_here(self):
        self.assertEqual(sorted(set(BRITISH_FORMS.values())), sorted(label for label, _ in lint().BRITISH))

    def test_no_valid_us_word_is_refused(self):
        for word in US_WORDS:
            with self.subTest(word=word):
                self.assertEqual(found("The %s of the lot" % word), [])
                self.assertEqual(found(word.capitalize()), [])

    def test_a_us_sentence_is_not_refused(self):
        self.assertEqual(found("The analysis and the analyses of a parameter, labeled and organized, in color, with behavior."), [])


if __name__ == "__main__":
    unittest.main()
