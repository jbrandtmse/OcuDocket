"""Tier 1: the README part of the health view (docs/details/59-feed-health.md, "Data feed health") against the Feeds catalog and the idea
it answers (DPI-I-772, FR-31). The part names the view and where it opens ("Data feed health" under "Other views"); quotes the idea's
title and links to it; says what is counted and since when; holds the KPI's three terms as definition markers that equal the catalog's
text; names the three labels and the three error types as the catalog has them; and holds no British spelling, no banned word and no
fenced code block. With the step health-view on, ci/readme.py reads the three markers of the part and finds each equal to the catalog
(the shipped check skips them), and the owner it reads them for is the step's engine owner."""
import importlib.util
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest

from tests import dataset_cache

ROOT = dataset_cache.ROOT
PART_FILE = os.path.join(ROOT, "docs", "details", "59-feed-health.md")
IDEA_TITLE = 'Add an "error stats" visualizer (graph, dashboard or KPI) to production interface'
IDEA_LINK = "https://ideas.intersystems.com/ideas/DPI-I-772"
OWNER = "step-health-view-engine"
MARKER = re.compile(r"<!--.*?-->", re.S)
TERMS = ("feeds.kpi.counted", "feeds.kpi.against", "feeds.kpi.left-out")
PICTURE = "![Data feed health with failed attempts: the attempts, the errors and a count for each type of error](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/feed-health-errors.png?raw=true)"
SOURCE_SENTENCE = (
    "This picture is from a test install whose `.env` held the line `OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid`. "
    'That address never resolves, so each attempt failed with "No answer".'
)


def text():
    with open(PART_FILE, encoding="utf-8") as handle:
        return handle.read()


def words():
    """The part's text with the markers taken out and the lines joined."""
    return " ".join(MARKER.sub("", text()).split())


def catalogs_module():
    spec = importlib.util.spec_from_file_location("ocd_catalogs", os.path.join(ROOT, "ci", "catalogs.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def catalog():
    """Every catalog entry's text, by key (ci/catalogs.py)."""
    return {key: value[2] for key, value in catalogs_module().collect(ROOT, []).items()}


class ReadmeFeedHealth(unittest.TestCase):
    def test_the_part_names_the_view_and_where_it_opens(self):
        found = catalog()
        self.assertEqual(text().split("\n")[0], "## " + found["feeds.view.title"])
        self.assertIn('choose "%s" under "Other views"' % found["feeds.view.title"], words())
        self.assertIn('after "Dashboards"', words())

    def test_the_picture_follows_the_live_counts_and_its_sentence_says_why_the_attempts_failed(self):
        body = text()
        self.assertEqual(body.count(PICTURE), 1)
        self.assertEqual(body.count(SOURCE_SENTENCE), 1)
        self.assertLess(body.index("with no reload."), body.index(PICTURE))
        self.assertIn(PICTURE + "\n\n" + SOURCE_SENTENCE, body)

    def test_the_part_quotes_the_ideas_title_and_links_to_it(self):
        self.assertIn('"%s"' % IDEA_TITLE, words())
        self.assertIn("(DPI-I-772)", words())
        self.assertIn(IDEA_LINK, text())

    def test_the_part_names_the_labels_and_the_types_as_the_catalog_has_them(self):
        found = catalog()
        for key in ("feeds.weather.name", "feeds.view.counting-since", "feeds.view.attempts", "feeds.view.errors", "feeds.type.no-answer", "feeds.type.refused-connection", "feeds.type.unreadable-answer", "feeds.line.no-attempt", "feeds.line.no-attempt-off", "feeds.line.no-error"):
            self.assertIn(found[key], words(), key)

    def test_the_part_says_what_is_counted_and_since_when_and_that_it_is_counts_only(self):
        said = words()
        for phrase in ("Attempts", "Errors", "since the latest reset", "since the install when there has been no reset", "no share, no percentage and no length of time"):
            self.assertIn(phrase, said)

    def test_the_three_terms_are_definition_markers_of_the_kpi_that_equal_the_catalog(self):
        found = catalog()
        markers = re.findall(r"<!-- definition: (\S+) (\S+) -->(.*?)<!-- /definition -->", text(), re.S)
        self.assertEqual([(owner, key) for owner, key, _ in markers], [(OWNER, key) for key in TERMS])
        for _, key, body in markers:
            self.assertEqual(body, found[key], key)

    def test_the_part_holds_no_fenced_block_no_british_spelling_and_no_banned_word(self):
        whole = text()
        self.assertNotIn("```", whole)
        module = catalogs_module()
        found = [label for label, pattern in module.BRITISH if re.search(pattern, whole, re.I)]
        found += [label for label, pattern, flags in module.BANNED if re.search(pattern, whole, flags)]
        self.assertEqual(found, [])


class ReadmeFeedHealthMarkers(unittest.TestCase):
    def check(self, steps, part=PART_FILE):
        """ci/readme.py check on a copy that holds the catalogs and `part`, with `steps` on."""
        with tempfile.TemporaryDirectory() as copy:
            for folder in ("expected", os.path.join("python", "ocudocket"), os.path.join("python", "ocudocket_io"), os.path.join("src", "OcuDocket", "Text")):
                shutil.copytree(os.path.join(ROOT, folder), os.path.join(copy, folder), ignore=shutil.ignore_patterns("__pycache__"))
            os.makedirs(os.path.join(copy, "docs", "details"))
            os.makedirs(os.path.join(copy, "release"))
            shutil.copy(part, os.path.join(copy, "docs", "details", "59-feed-health.md"))
            with open(os.path.join(copy, "release", "steps"), "w", encoding="utf-8") as handle:
                handle.write("\n".join(steps) + "\n")
            return subprocess.run([sys.executable, "-I", os.path.join(ROOT, "ci", "readme.py"), "check", copy], capture_output=True, text=True, check=False)

    def test_with_the_step_on_readme_py_reads_the_three_definitions_and_each_matches(self):
        done = self.check(["0", "health-view"])
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertRegex(done.stdout, r"(?m)^PASS readme: 0 figures and 3 definitions match .*\(0 skipped")

    def test_with_the_step_off_the_three_markers_are_skipped_not_read(self):
        done = self.check(["0"])
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertRegex(done.stdout, r"(?m)^PASS readme: 0 figures and 0 definitions match .*\(3 skipped")

    def test_a_definition_that_differs_by_one_word_is_found_red(self):
        with tempfile.TemporaryDirectory() as scratch:
            changed = os.path.join(scratch, "59-feed-health.md")
            with open(changed, "w", encoding="utf-8") as handle:
                handle.write(text().replace("Every attempt of the weather feed", "Each attempt of the weather feed", 1))
            done = self.check(["0", "health-view"], changed)
        self.assertNotEqual(done.returncode, 0, done.stdout)
        self.assertIn("FAIL", done.stdout)


if __name__ == "__main__":
    unittest.main()
