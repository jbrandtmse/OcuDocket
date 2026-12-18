"""Tier 1 (QA, Story 21.6): the screen places and job kinds that the delta review sheet names are real on this product.

The delta sheet tells the reviewer where to see a figure after an install of the second dataset: a KPI tile and a job of the strip,
by their names and their REST calls. The sheet tests check that every REST path is a path of the contract; this file checks the
other half, the names in the place text (the quoted names, the job kind and the fields) against the product's own sources:
- a quoted name is a text of the catalogs under src/OcuDocket/Text (the name the screen shows);
- a job kind is one of the job kinds the strip puts first (OcuDocket.Flow.Lists FixedJobs), and its catalog class holds texts under
  that kind's prefix;
- a field a place names (jobs[], figures, rows[], figure.value) is a property of the contract schema that carries it.
The file states no figure value. It reads files, starts no instance and writes nothing."""
import glob
import json
import os
import re
import unittest

from tests import second_expected as writer

ROOT = writer.ROOT
TEXT = os.path.join(ROOT, "src", "OcuDocket", "Text")
LISTS = os.path.join(ROOT, "src", "OcuDocket", "Flow", "Lists.cls")


def catalog_texts():
    """Every quoted text value of the catalogs under src/OcuDocket/Text."""
    found = set()
    for path in glob.glob(os.path.join(TEXT, "*.cls")):
        with open(path, encoding="utf-8") as handle:
            found.update(re.findall(r'^\s+"[A-Za-z0-9.-]+": "((?:[^"\\]|\\.)*)"', handle.read(), re.MULTILINE))
    return found


def fixed_jobs():
    with open(LISTS, encoding="utf-8") as handle:
        return re.search(r'Parameter FixedJobs = "([^"]*)"', handle.read()).group(1).split(",")


def contract(name):
    with open(os.path.join(ROOT, "contract", name), encoding="utf-8") as handle:
        return json.load(handle)


def delta_places():
    return [(owner + "/" + name, place) for title, owner, name, value, place, sources in writer.spots(ROOT, True)]


class DeltaSheetPlaces(unittest.TestCase):
    def test_every_quoted_name_of_a_delta_place_is_a_text_the_screen_shows(self):
        shown = catalog_texts()
        found = 0
        for figure, place in delta_places():
            for name in re.findall(r'"([^"]+)"', place):
                found += 1
                with self.subTest(figure=figure, name=name):
                    self.assertIn(name, shown)
        self.assertGreater(found, 0)

    def test_every_job_kind_a_delta_place_names_is_a_job_the_strip_serves_with_its_own_catalog(self):
        served = fixed_jobs()
        found = 0
        for figure, place in delta_places():
            for kind in re.findall(r"\bkind ([a-z][a-z0-9-]+)", place):
                found += 1
                with self.subTest(figure=figure, kind=kind):
                    self.assertIn(kind, served)
                    catalog = os.path.join(TEXT, "".join(part.capitalize() for part in kind.split("-")) + ".cls")
                    self.assertTrue(os.path.isfile(catalog))
                    with open(catalog, encoding="utf-8") as handle:
                        self.assertIn('"%s.' % kind, handle.read())
        self.assertGreater(found, 0)

    def test_the_fields_a_delta_place_names_are_properties_of_the_contract_schemas_that_carry_them(self):
        strip = contract("strip.json")["components"]["schemas"]
        decisions = contract("decisions.json")["components"]["schemas"]
        figure = contract("common.json")["components"]["schemas"]["Figure"]["properties"]
        kpi = contract("kpis.json")["components"]["schemas"]["Kpi"]["properties"]
        listing = next(schema["properties"] for schema in strip.values() if "jobs" in schema.get("properties", {}))
        job = next(schema["properties"] for schema in strip.values() if {"kind", "figures", "rows"} <= set(schema.get("properties", {})))
        # (the phrase of the place text, the properties that carry the field, the field)
        carried = (
            ("jobs[]", listing, "jobs"),
            ("field figures", job, "figures"),
            ("the item named", kpi, "name"),
            ("field figure.value", kpi, "figure"),
            ("field figure.value", figure, "value"),
            ("rows[]", decisions["Rows"]["properties"], "rows"),
        )
        text = " ".join(place for figure_name, place in delta_places())
        for phrase, properties, field in carried:
            with self.subTest(phrase=phrase, field=field):
                self.assertIn(phrase, text)
                self.assertIn(field, properties)


if __name__ == "__main__":
    unittest.main()
