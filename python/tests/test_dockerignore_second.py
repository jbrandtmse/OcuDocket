"""Tier 1 (QA, Story 21.3): what the image takes of data/ (.dockerignore, which Dockerfile's COPY data/ obeys). The second dataset's
CSV files are in the image and nothing wider: no CSV file of the supplied dataset, of another dataset folder or in a folder below
data/second/ gets in. The Docker rule is read here as Docker states it: patterns are matched in order, the last match decides,
`!` re-includes, `*` does not cross a `/` and `**` matches any number of folders. It also pins that every CSV file that a generated manifest under data/ lists (ci/dataset.py
generated_files, the list that static-checks.sh and release-check.sh accept) is let in, so that a generated dataset in another
folder of data/ shows here, as it would arrive in the image without its files. It reads the file in the repository; it starts no
image."""
import importlib.util
import os
import re
import shutil
import tempfile
import unittest

from tests import dataset_cache

IGNORE_FILE = os.path.join(dataset_cache.ROOT, ".dockerignore")
SECOND = os.path.join(dataset_cache.ROOT, "data", "second")


def ci_generated_files():
    """ci/dataset.py's generated_files(), loaded from the repository path (ci/ is not in the package)."""
    spec = importlib.util.spec_from_file_location("ocd_ci_dataset", os.path.join(dataset_cache.ROOT, "ci", "dataset.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module.generated_files


def left_out(data_dir):
    """The <id>/<file> lines that a generated manifest under data_dir lists and that .dockerignore leaves out of the image."""
    return [line for line in ci_generated_files()(data_dir) if ignored("data/" + line)]


def regex_of(pattern):
    """The regular expression of one .dockerignore pattern (a path from the context root, no leading slash)."""
    out = ""
    at = 0
    while at < len(pattern):
        if pattern.startswith("**/", at):
            out += "(?:.*/)?"
            at += 3
        elif pattern.startswith("**", at):
            out += ".*"
            at += 2
        elif pattern[at] == "*":
            out += "[^/]*"
            at += 1
        elif pattern[at] == "?":
            out += "[^/]"
            at += 1
        else:
            out += re.escape(pattern[at])
            at += 1
    return re.compile(out + "(?:/.*)?")


def patterns():
    with open(IGNORE_FILE, encoding="utf-8") as handle:
        lines = [line.strip() for line in handle if line.strip() and not line.startswith("#")]
    return [(line.startswith("!"), regex_of(line.lstrip("!").strip("/"))) for line in lines]


def ignored(path):
    """Whether Docker leaves the path out of the build context."""
    result = False
    for negated, rule in patterns():
        if rule.fullmatch(path):
            result = not negated
    return result


class DataInTheImage(unittest.TestCase):
    def test_every_csv_file_of_the_second_dataset_is_in_the_image(self):
        names = sorted(name for name in os.listdir(SECOND) if name.endswith(".csv"))
        self.assertEqual(len(names), 17)
        for name in names:
            self.assertFalse(ignored("data/second/" + name), name)

    def test_the_manifest_of_the_second_dataset_is_in_the_image(self):
        self.assertFalse(ignored("data/second/manifest.json"))

    def test_no_csv_file_of_the_supplied_dataset_is_in_the_image(self):
        for name in ("orders.csv", "carriers.csv", "bill-of-materials.csv", "load/orders.csv", "upstream/orders.csv"):
            self.assertTrue(ignored("data/supplied/" + name), name)

    def test_no_other_dataset_folder_and_no_nested_folder_lets_a_csv_file_in(self):
        for path in ("data/seed-2/orders.csv", "data/third/orders.csv", "data/second/nested/orders.csv", "data/orders.csv"):
            self.assertTrue(ignored(path), path)

    def test_every_csv_file_a_generated_manifest_lists_is_let_in(self):
        data = os.path.join(dataset_cache.ROOT, "data")
        self.assertEqual(len(ci_generated_files()(data)), 17)
        self.assertEqual(left_out(data), [])

    def test_a_generated_seed_2_folder_in_data_is_left_out_and_the_agreement_shows_it(self):
        with tempfile.TemporaryDirectory() as holder:
            data = os.path.join(holder, "data")
            os.makedirs(data)
            shutil.copytree(SECOND, os.path.join(data, "second"))
            shutil.copytree(SECOND, os.path.join(data, "seed-2"))
            found = left_out(data)
            self.assertEqual(len(found), 17)
            self.assertTrue(all(line.startswith("seed-2/") for line in found))

    def test_the_matcher_reads_a_wider_negation_as_letting_the_supplied_files_in(self):
        """The matcher is not a constant: a pattern that re-includes every dataset's CSV files lets the supplied one in."""
        wider = regex_of("data/**/*.csv")
        self.assertTrue(wider.fullmatch("data/supplied/orders.csv"))
        self.assertTrue(wider.fullmatch("data/second/orders.csv"))
        self.assertIsNone(regex_of("data/second/*.csv").fullmatch("data/supplied/orders.csv"))
        self.assertIsNone(regex_of("data/second/*.csv").fullmatch("data/second/nested/orders.csv"))


if __name__ == "__main__":
    unittest.main()
