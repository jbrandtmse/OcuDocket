"""Tier 1 (source text): the recompute builds each cube through the one lock-retry loop of OcuDocket.BI.BuildCubes.Build (DW-243),
and keeps no loop of its own. The class runs on a stack (tier 2, RecomputeTest); this pins what it is made of."""
import os
import re
import unittest

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RECOMPUTE = os.path.join(REPO, "src", "OcuDocket", "Flow", "Recompute.cls")
BUILD_CUBES = os.path.join(REPO, "src", "OcuDocket", "BI", "BuildCubes.cls")


class CubeBuildSourceTest(unittest.TestCase):
    def setUp(self):
        with open(RECOMPUTE, encoding="utf-8") as handle:
            self.text = handle.read()

    def test_the_recompute_builds_each_cube_through_bi_build_cubes(self):
        self.assertIn("##class(OcuDocket.BI.BuildCubes).Build(", self.text)
        self.assertNotIn("OcuDocket.Product.Cubes).Build(", self.text)

    def test_the_recompute_holds_no_retry_loop_of_its_own(self):
        self.assertIsNone(re.search(r"\bHang\b", self.text))
        self.assertNotIn("BuildTries", self.text)
        self.assertNotIn("BuildBusy", self.text)
        self.assertNotIn("BuildPause", self.text)

    def test_the_lock_retry_matches_the_status_code_and_never_its_text(self):
        with open(BUILD_CUBES, encoding="utf-8") as handle:
            text = handle.read()
        self.assertIn("$SYSTEM.Status.Equals(", text)
        self.assertIn("$$$NoCubeLock", text)
        self.assertNotIn("GetErrorText", text)


if __name__ == "__main__":
    unittest.main()
