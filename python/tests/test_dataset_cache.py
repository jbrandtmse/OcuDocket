"""Tier 1: the shared reader helper (tests/dataset_cache.py) never writes, renames or removes anything in the host dataset cache
(DW-578). Another lane's `python3 -I ci/dataset.py fetch` or reader run may be filling the same cache, and a reader that rewrote
the shared load/ folder removed that process's in-flight <file>.<pid>.part file. This test plants such a file in a temporary copy of
the host cache and expects it to stay, byte for byte. It also pins the helper's contract: every file is verified against its
sha256, and a cache that lacks a verified file fails with the command that fills it, even after an earlier call succeeded.
It needs the host cache (python3 -I ci/dataset.py fetch)."""
import hashlib
import os
import shutil
import tempfile
import unittest
import unittest.mock

from ocudocket_io import dataset_fetch, manifest
from tests import dataset_cache

PART = "supplier.csv.99999.part"
IN_FLIGHT = b"another process is still writing this file"


class DatasetCacheTest(unittest.TestCase):
    def setUp(self):
        self.base = tempfile.mkdtemp(prefix="ocd-dataset-cache-test-")
        self.addCleanup(shutil.rmtree, self.base, True)
        self.commit = manifest.load(dataset_cache.SUPPLIED)["source"]["commit"]
        self.shared = os.path.join(self.base, self.commit)
        shutil.copytree(os.path.join(dataset_cache.cache_folder(), dataset_fetch.UPSTREAM), os.path.join(self.shared, dataset_fetch.UPSTREAM))
        patch = unittest.mock.patch.dict(os.environ, {"OCD_DATASET_CACHE": self.base})
        patch.start()
        self.addCleanup(patch.stop)

    def plant_part(self):
        folder = os.path.join(self.shared, dataset_fetch.LOAD)
        os.makedirs(folder, exist_ok=True)
        path = os.path.join(folder, PART)
        with open(path, "wb") as handle:
            handle.write(IN_FLIGHT)
        return path

    def test_an_in_flight_part_file_of_another_process_stays_and_the_folder_is_private(self):
        part = self.plant_part()
        before = sorted(os.listdir(os.path.join(self.shared, dataset_fetch.LOAD)))
        folder = dataset_cache.load_folder()
        self.assertTrue(os.path.isfile(part), "the shared load/ folder lost another process's in-flight file")
        with open(part, "rb") as handle:
            self.assertEqual(handle.read(), IN_FLIGHT)
        self.assertEqual(sorted(os.listdir(os.path.join(self.shared, dataset_fetch.LOAD))), before)
        base = os.path.realpath(self.base)
        self.assertFalse((os.path.realpath(folder) + os.sep).startswith(base + os.sep), "the folder is inside the cache base")
        self.assertTrue(manifest.load(dataset_cache.SUPPLIED)["files"])
        for entry in manifest.load(dataset_cache.SUPPLIED)["files"]:
            with open(os.path.join(self.shared, dataset_fetch.UPSTREAM, *entry["path"].split("/")), "rb") as handle:
                upstream = handle.read()
            self.assertEqual(hashlib.sha256(upstream).hexdigest(), entry["sha256"], entry["path"])
            with open(os.path.join(folder, entry["file"]), "rb") as handle:
                loaded = handle.read()
            self.assertEqual(loaded, dataset_fetch.fix_bom(upstream) if entry["loader"] == "LoadBOM" else upstream, entry["file"])

    def test_the_shared_cache_is_not_changed_by_a_call(self):
        def listing():
            return sorted(
                (os.path.relpath(os.path.join(top, name), self.base), os.path.getsize(os.path.join(top, name)))
                for top, _, names in os.walk(self.base)
                for name in names
            )

        before = listing()
        dataset_cache.load_folder()
        self.assertEqual(listing(), before)

    def test_a_cache_missing_a_verified_file_fails_with_the_fill_command_even_after_a_call_succeeded(self):
        dataset_cache.load_folder()
        entry = manifest.load(dataset_cache.SUPPLIED)["files"][0]
        os.remove(os.path.join(self.shared, dataset_fetch.UPSTREAM, *entry["path"].split("/")))
        with self.assertRaises(AssertionError) as caught:
            dataset_cache.load_folder()
        self.assertIn("python3 -I ci/dataset.py fetch", str(caught.exception))

    def test_a_cache_file_that_does_not_match_its_hash_fails_with_the_fill_command(self):
        dataset_cache.load_folder()
        entry = manifest.load(dataset_cache.SUPPLIED)["files"][0]
        with open(os.path.join(self.shared, dataset_fetch.UPSTREAM, *entry["path"].split("/")), "ab") as handle:
            handle.write(b"x")
        with self.assertRaises(AssertionError) as caught:
            dataset_cache.load_folder()
        self.assertIn("python3 -I ci/dataset.py fetch", str(caught.exception))


if __name__ == "__main__":
    unittest.main()
