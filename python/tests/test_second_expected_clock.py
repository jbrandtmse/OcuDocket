"""Tier 1 (QA, Story 21.5): the second dataset's figures depend on the seed and the snapshot date and on nothing else (AD-1, the
generator's determinism rule), and the files were worked at the declared default settings.

- The compare command (tests.second_expected compare) is run in separate processes with different time zones, hash seeds and
  locales. Every run exits 0 with every figure matching, and the output of the runs is identical. A figure that read the zone or the
  local date, or an iteration order, would differ in one of them: the two outer zones are 26 hours apart, so their local dates differ
  at any time of day, and each run's zone is confirmed to have taken effect. A read of the UTC clock would not differ between runs a
  few seconds apart; the comparison of the committed files with the rules core (test_second_expected) catches it on a later day.
- The context the files are worked in is the declared default: the manifest's snapshot date and horizon, the dataset's name, and the
  minimum days of the rule itself (stock.DEFAULT_MINIMUM_DAYS), read from the engine and not from the helper.
The file states no figure value. It starts no instance and writes nothing."""
import os
import subprocess
import sys
import unittest

from ocudocket.engine import stock
from ocudocket_io import manifest as manifest_module
from tests import second_expected as writer

ROOT = writer.ROOT
# Each run: UTC+14, UTC and UTC-12 (26 hours apart end to end); a different hash seed and locale each time.
RUNS = (
    {"TZ": "Etc/GMT-14", "PYTHONHASHSEED": "1", "LC_ALL": "C"},
    {"TZ": "UTC", "PYTHONHASHSEED": "2", "LC_ALL": "C.UTF-8"},
    {"TZ": "Etc/GMT+12", "PYTHONHASHSEED": "3", "LC_ALL": "C"},
)


class ClockFree(unittest.TestCase):
    def environment(self, settings):
        environment = {key: value for key, value in os.environ.items() if key not in ("TZ", "PYTHONHASHSEED", "LC_ALL", "LANG")}
        environment.update(settings, PYTHONDONTWRITEBYTECODE="1")
        return environment

    def offset(self, settings):
        """The UTC offset a process started with settings sees, as time.strftime('%z') writes it."""
        command = [sys.executable, "-I", "-c", "import time; print(time.strftime('%z'))"]
        return subprocess.run(command, env=self.environment(settings), capture_output=True, text=True, check=True).stdout.strip()

    def compare(self, settings):
        return subprocess.run(
            [sys.executable, "-B", "-m", "tests.second_expected", "compare"],
            cwd=os.path.join(ROOT, "python"),
            env=self.environment(settings),
            capture_output=True,
            text=True,
            check=False,
        )

    def test_the_compare_command_gives_the_same_all_match_output_under_other_zones_hash_seeds_and_locales(self):
        total = len(writer.committed())
        self.assertGreater(total, 0)
        self.assertEqual(len({self.offset(settings) for settings in RUNS}), len(RUNS), "a zone of RUNS did not take effect")
        outputs = []
        for settings in RUNS:
            with self.subTest(**settings):
                done = self.compare(settings)
                self.assertEqual((done.returncode, done.stderr), (0, ""))
                self.assertEqual(done.stdout.splitlines()[-1], "%d of %d match" % (total, total))
                outputs.append(done.stdout)
        self.assertEqual(len(outputs), len(RUNS))
        self.assertEqual(len(set(outputs)), 1, "the figures differ between the runs")

    def test_the_context_the_files_are_worked_in_is_the_declared_default(self):
        found = manifest_module.load(writer.DATASET_FOLDER)
        self.assertEqual(
            writer.context(),
            {
                "dataset": "second",
                "asOf": found["snapshotDate"],
                "horizon": found["horizon"],
                "settings": {"minimum-days": str(stock.DEFAULT_MINIMUM_DAYS)},
            },
        )
        self.assertEqual(writer.as_of(), found["snapshotDate"])
        self.assertEqual(os.path.basename(writer.folder()), found["snapshotDate"])


if __name__ == "__main__":
    unittest.main()
