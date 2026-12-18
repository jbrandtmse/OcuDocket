"""Tier 1: the README part of the second dataset (docs/readme/80-second-dataset.md). It copies python/ocudocket_tools into a temporary
root and runs the part's host blocks (generate-dataset and generate-another-dataset) word for word with bash there: the seed 1 folder is
byte for byte data/second, and the other folder, which is outside data/ (the image carries the files of data/second only), holds
another seed and passes ci/dataset.py's generated(). It also pins that the part names the one setting, the seed and the snapshot
date, that its in-instance block holds the command the class OcuDocket.Ops.Generator answers and the copy that can run twice, the
sentence the story fixes about the catalog, the expected folder it names (expected/second/2026-12-11/) with no skip line, the two sentences that end the catalog paragraph, each once (the one that names the expected folder, then the recorded sentence, RECORDED_SENTENCE, owned by test_second_dataset), the two sentences that say
what the install prints (a line for each figure that matches, and a figure that differs stops the install), the steps it names for the decision list and the task checks (they equal what the plug-in scan and the API areas say, and the install-tier case
switches them on), the install paragraph (no github.com fetch, no SHA-256) and the IPM sentence, and that
no line claims more than the product does (the part holds the check verb only inside the recorded wording, no review verb and no hand words). Needs the repository's files only; no instance."""
import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest

from tests import dataset_cache
from tests.test_second_dataset import HAND
from tests.test_second_dataset import RECORDED_SENTENCE as SENTENCE

ROOT = dataset_cache.ROOT
PART_FILE = os.path.join(ROOT, "docs", "readme", "80-second-dataset.md")
SECOND_CASE = os.path.join(ROOT, "ci", "install-tier", "second.sh")
API_AREAS = ("Kpi", "Lots", "Humidity")
BLOCK = re.compile(r"<!-- ci-run: ([a-z0-9-]+) -->\n```sh\n(.*?)\n```", re.S)
FOLDER_SENTENCE = "Its figures, worked by the same rules, are in `expected/second/2026-12-11/`."
CATALOG_SENTENCE = "the same catalog of parts, baskets, recipes and suppliers as the supplied dataset, with its own orders, stock, shipments, demand, prices and dates"
FIRST_TIME = "The install reads this setting only the first time."
KEEPS_ITS_DATASET = (
    "An instance that is already installed keeps its dataset: to change it, run `docker compose down -v`, which deletes the instance "
    "and all its data, then run `./install.sh` again."
)
INSTALL_PRINTS = (
    "It prints a row-count line for each of its files. Then, as for the supplied dataset, it compares each figure of the steps switched on in "
    "`release/steps` with the figure in `expected/second/2026-12-11/`, prints one line for each figure that matches, and stops the install at "
    "the first figure that differs."
)
IN_INSTANCE = [
    "docker compose exec -T iris iris session IRIS -U SC '##class(OcuDocket.Ops.Generator).Run(\"1\",\"2026-12-11\")'",
    "docker compose cp iris:/tmp/ocudocket-generated/1-2026-12-11/. generated-1",
]


def readme():
    with open(PART_FILE, encoding="utf-8") as handle:
        return handle.read()


def blocks():
    return dict(BLOCK.findall(readme()))


def read_bytes(folder):
    found = {}
    for name in sorted(os.listdir(folder)):
        with open(os.path.join(folder, name), "rb") as handle:
            found[name] = handle.read()
    return found


def ci_steps():
    """ci/steps.py's STEPS, the eight step names."""
    spec = importlib.util.spec_from_file_location("ocd_ci_steps", os.path.join(ROOT, "ci", "steps.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module.STEPS


def ci_generated():
    spec = importlib.util.spec_from_file_location("ocd_ci_dataset", os.path.join(ROOT, "ci", "dataset.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module.generated


class Part(unittest.TestCase):
    def test_the_part_has_its_heading_and_its_three_blocks_in_order(self):
        text = readme()
        self.assertTrue(text.startswith("## A second dataset\n"))
        self.assertEqual([name for name, _ in BLOCK.findall(text)], ["generate-dataset", "generate-another-dataset", "generate-in-instance"])
        self.assertEqual(text.count("```sh"), 3)

    def test_the_part_names_the_one_setting_the_seed_and_the_snapshot_date(self):
        text = readme()
        self.assertRegex(text, r"(?m)^OCUDOCKET_DATASET=second$")
        self.assertEqual(text.count("OCUDOCKET_DATASET="), 1)
        self.assertIn("seed `1`", text)
        self.assertIn("`2026-12-11`", text)
        self.assertIn('generator.main(["1", "2026-12-11", "../data/second"])', blocks()["generate-dataset"])

    def test_the_part_says_what_the_story_fixes_about_the_catalog(self):
        self.assertIn(CATALOG_SENTENCE, readme())

    def test_the_in_instance_block_holds_the_generator_command_and_the_copy(self):
        self.assertEqual(blocks()["generate-in-instance"].split("\n"), IN_INSTANCE)

    def test_the_part_names_the_expected_folder_of_the_dataset_and_prints_no_skip_line(self):
        text = readme()
        self.assertIn("`expected/second/2026-12-11/`", text)
        self.assertNotIn("The figure comparison is skipped", text)
        self.assertNotIn("no `expected/`", text)
        self.assertNotIn("skipped", text)

    def test_the_part_says_what_the_install_prints_in_two_sentences(self):
        # Figures.CompareFigures writes one FigureLine for each figure that matches, in owner and file order, and stops the install at
        # the first figure that differs (DifferDetail); expected.check, through compare_steps, returns at that first difference.
        text = readme()
        self.assertIn(INSTALL_PRINTS, text)
        paragraph = next(line for line in text.splitlines() if INSTALL_PRINTS in line)
        self.assertEqual(paragraph.count("prints one line for each figure that matches"), 1)
        self.assertEqual(paragraph.count("stops the install at the first figure that differs"), 1)
        self.assertTrue(paragraph.endswith(INSTALL_PRINTS))

    def test_the_install_paragraph_says_it_fetches_no_file_from_github_and_checks_no_sha256_and_the_ipm_install_loads_the_supplied_dataset(self):
        text = readme()
        self.assertIn("the install fetches no dataset file from github.com and checks no SHA-256", text)
        self.assertIn("This setting is for the Docker install. The IPM install in the IPM part loads the supplied dataset.", text)
        self.assertNotIn("needs no internet", text)

    def test_the_first_paragraph_after_the_setting_holds_the_two_owner_sentences_whole_once_first_time_first(self):
        # Config.Dataset() prefers the dataset recorded at install, and a volume that holds a saved copy installs nothing (after-start.sh),
        # so the setting is read again only on a new volume: `docker compose down -v` removes the durable volume.
        text = readme()
        self.assertEqual(text.count(FIRST_TIME), 1)
        self.assertEqual(text.count(KEEPS_ITS_DATASET), 1)
        section = text.split("### Install with it\n", 1)[1].split("\n### ", 1)[0]
        paragraphs = [paragraph for paragraph in section.split("\n\n") if paragraph.strip()]
        setting = next(index for index, paragraph in enumerate(paragraphs) if "OCUDOCKET_DATASET=second" in paragraph)
        self.assertEqual(paragraphs[setting + 1], FIRST_TIME + " " + KEEPS_ITS_DATASET)
        self.assertNotIn("data lost", text)

    def test_the_part_holds_the_recorded_sentence_once_at_the_end_of_its_paragraph(self):
        text = readme()
        self.assertEqual(text.count(SENTENCE), 1)
        self.assertEqual(text.count(FOLDER_SENTENCE), 1)
        paragraph = next(line for line in text.splitlines() if SENTENCE in line)
        self.assertTrue(paragraph.endswith(FOLDER_SENTENCE + " " + SENTENCE))

    def test_the_part_makes_no_other_claim_and_no_other_dataset_installs(self):
        text = readme()
        self.assertEqual(len(re.findall(r"(?i)check" + "ed", text)), 1)
        self.assertEqual(len(re.findall(r"(?i)check" + "ed", SENTENCE)), 1)
        self.assertNotRegex(text, r"(?i)review" + "ed")
        self.assertNotRegex(text, HAND)
        self.assertNotRegex(text, r"(?i)another (seed|dataset)[^.\n]*install|install[^.\n]*another (seed|dataset)")
        self.assertNotRegex(text, r"[^\x00-\x7f]")


class Steps(unittest.TestCase):
    """The steps the part names are the steps that the screen elements it describes need (retro finding R-1)."""

    def named(self, pattern):
        found = re.search(pattern, readme())
        self.assertIsNotNone(found, pattern)
        return re.findall(r"`([^`]+)`", found.group(0))

    def test_the_part_names_release_steps(self):
        self.assertIn("`release/steps`", readme())

    def test_the_steps_it_names_for_the_decision_list_are_the_steps_of_the_decision_kinds(self):
        from ocudocket import plugins

        named = self.named(r"decision kinds of steps `[^`]+`(?:,? (?:and )?`[^`]+`)*")
        scanned = sorted({item["step"] for item in plugins.scan(ci_steps()) if item["group"] == "kinds"})
        self.assertEqual(len(ci_steps()), 8)
        self.assertEqual(sorted(named), scanned)

    def test_the_step_it_names_for_the_task_checks_is_the_step_of_their_api_areas(self):
        named = self.named(r"task checks of step `[^`]+`")
        steps = set()
        for area in API_AREAS:
            with open(os.path.join(ROOT, "src", "OcuDocket", "Api", area + ".cls"), encoding="utf-8") as handle:
                steps.add(re.search(r'(?m)^Parameter Step = "([^"]+)";', handle.read()).group(1))
        self.assertEqual(len(steps), 1)
        self.assertEqual(named, sorted(steps))

    def test_every_step_it_names_is_switched_on_by_the_install_tier_case(self):
        with open(SECOND_CASE, encoding="utf-8") as handle:
            on = re.search(r"printf '[^']*\\nOCUDOCKET_STEPS=([^\\']+)\\n'", handle.read()).group(1).split()
        for step in self.named(r"decision kinds of steps `[^`]+`(?:,? (?:and )?`[^`]+`)*") + self.named(r"task checks of step `[^`]+`"):
            with self.subTest(step=step):
                self.assertIn(step, on)


class HostBlocks(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        holder = tempfile.TemporaryDirectory(prefix="ocd-readme-second-")
        cls.addClassCleanup(holder.cleanup)
        cls.root = os.path.join(holder.name, "tree")
        os.makedirs(os.path.join(cls.root, "python"))
        shutil.copytree(os.path.join(ROOT, "python", "ocudocket_tools"), os.path.join(cls.root, "python", "ocudocket_tools"), ignore=shutil.ignore_patterns("__pycache__"))
        cls.bin = os.path.join(holder.name, "bin")
        os.makedirs(cls.bin)
        os.symlink(os.path.realpath(shutil.which("python3.12") or sys.executable), os.path.join(cls.bin, "python3.12"))
        cls.ran = {}
        cls.other = blocks()["generate-another-dataset"]
        for name in ("generate-dataset", "generate-another-dataset"):
            env = dict(os.environ, PATH=cls.bin + os.pathsep + os.environ["PATH"], PYTHONDONTWRITEBYTECODE="1")
            cls.ran[name] = subprocess.run(["bash", "-c", blocks()[name]], cwd=cls.root, env=env, capture_output=True, text=True, check=False)

    def test_each_block_runs_and_prints_the_tools_answer(self):
        for name, done in self.ran.items():
            with self.subTest(block=name):
                self.assertEqual(done.returncode, 0, done.stderr)
                self.assertIn("'files'", done.stdout)

    def test_the_seed_1_folder_is_byte_for_byte_data_second(self):
        made = read_bytes(os.path.join(self.root, "data", "second"))
        committed = read_bytes(os.path.join(ROOT, "data", "second"))
        self.assertEqual(sorted(made), sorted(committed))
        self.assertEqual([name for name in committed if made[name] != committed[name]], [])

    def test_the_other_seeds_folder_is_outside_data_where_the_image_does_not_carry_it(self):
        argument = re.search(r'generator\.main\(\["2", "2026-12-11", "([^"]+)"\]\)', self.other).group(1)
        self.assertFalse(argument.startswith("../data/"), argument)
        self.assertEqual(argument, "../generated-2")
        self.assertFalse(os.path.exists(os.path.join(self.root, "data", "seed-2")))

    def test_the_other_seeds_manifest_holds_another_seed_and_passes_the_generated_predicate(self):
        folder = os.path.join(self.root, "generated-2")
        with open(os.path.join(folder, "manifest.json"), encoding="utf-8") as handle:
            body = json.load(handle)
        self.assertNotEqual(body["generator"]["seed"], "1")
        self.assertTrue(ci_generated()(body))
        self.assertNotEqual(read_bytes(folder)["purchaseOrders.csv"], read_bytes(os.path.join(ROOT, "data", "second"))["purchaseOrders.csv"])


if __name__ == "__main__":
    unittest.main()
