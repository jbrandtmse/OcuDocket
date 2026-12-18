"""Tier 1: the recorded weather sample as committed (data/weather-sample*.json) and the one statement of its humid period
(expected/supplied/2026-12-11/humidity.json). It pins that the two answers are the bytes the service gave (sha256), that the reader
reproduces all four files from them, that the storm warning's own rule finds exactly one humid period in the readings and in the whole
answer, that the period is the one humidity.json states (compared as read, never against a literal here), that the readings file holds
the 80 rows the seed loads, that the source record names its source, and that THIRD-PARTY-NOTICES.md credits the data. Settings are the
Default parameters of the setting classes (ci/weather.py read_settings). Nothing here reads the clock or the network."""
import hashlib
import importlib.util
import json
import os
import unittest
from decimal import Decimal

from ocudocket.warnings import storm_warning
from ocudocket_io import expected, weather

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
AS_OF = "2026-12-11"
FORECAST_SHA256 = "8aa683eea8fb7efb8865ffb8fe2073c0e94e21f67cc2731764c77338486927b7"
CURRENT_SHA256 = "a86007e64d84aa682b40ddb93fe16b88fb292d2e3ab101607f8e499335969654"
FILES = (weather.FORECAST_FILE, weather.CURRENT_FILE, weather.SOURCE_FILE, weather.READINGS_FILE)


def slurp(relative):
    with open(os.path.join(REPO, relative), encoding="utf-8", newline="") as handle:
        return handle.read()


def raw(relative):
    with open(os.path.join(REPO, relative), "rb") as handle:
        return handle.read()


def tool():
    """The recording tool ci/weather.py as a module (its settings reader and its base address)."""
    spec = importlib.util.spec_from_file_location("ocd_ci_weather", os.path.join(REPO, "ci", "weather.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def readings_rows():
    """The records of the readings file with every number a Decimal, as the seed stores them."""
    return json.loads(slurp(weather.READINGS_FILE), parse_float=Decimal, parse_int=Decimal)


def stated():
    """The Humidity area's file as the tests and the task checks read it (expected.read; the install's figure gate never opens it):
    {figure name: value}, in file order."""
    found = expected.read(os.path.join(REPO, "expected"), "supplied", AS_OF, ["humidity"])
    return found[0]["figures"] if len(found) == 1 else None


class WeatherSampleTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tool = tool()
        cls.settings = cls.tool.read_settings(REPO)
        cls.source = json.loads(slurp(weather.SOURCE_FILE))
        cls.recorded_at = cls.source["recordedAt"]

    def detect(self, rows, **changes):
        context = {"settings": {**self.settings, **changes}}
        return storm_warning.detect(None, context, weather.text_rows(rows))

    def test_the_two_answers_are_the_bytes_the_service_gave(self):
        self.assertEqual(hashlib.sha256(raw(weather.FORECAST_FILE)).hexdigest(), FORECAST_SHA256)
        self.assertEqual(hashlib.sha256(raw(weather.CURRENT_FILE)).hexdigest(), CURRENT_SHA256)

    def test_the_reader_reproduces_the_four_files(self):
        """The recording gives the four files; the two answers go through it as they are (their bytes are pinned by sha256 above),
        and the source record and the readings it works from them equal the committed files."""
        made = weather.recording(
            slurp(weather.FORECAST_FILE), slurp(weather.CURRENT_FILE), self.recorded_at, self.source["station"], self.settings, self.source["requests"]
        )
        self.assertEqual(sorted(made["files"]), sorted(FILES))
        for path in (weather.SOURCE_FILE, weather.READINGS_FILE):
            self.assertEqual(made["files"][path], slurp(path), path)

    def test_the_readings_hold_exactly_one_humid_period(self):
        found = self.detect(readings_rows())
        self.assertEqual(len(found), 1)
        self.assertEqual(found[0]["source"], weather.SOURCE)
        self.assertEqual(found[0]["dataTime"], self.recorded_at)

    def test_every_hour_of_the_answer_gives_the_same_period(self):
        rows = weather.readings(slurp(weather.FORECAST_FILE), slurp(weather.CURRENT_FILE), weather.SOURCE, self.recorded_at)
        whole = self.detect(rows)
        self.assertEqual(len(whole), 1)
        self.assertEqual(whole, self.detect(readings_rows()))

    def test_the_period_is_the_one_humidity_json_states(self):
        found = self.detect(readings_rows())
        period = weather.recording(
            slurp(weather.FORECAST_FILE), slurp(weather.CURRENT_FILE), self.recorded_at, self.source["station"], self.settings, self.source["requests"]
        )["period"]
        self.assertEqual((period["start"], period["hours"], period["highest"]), (found[0]["start"], found[0]["hours"], weather.plain(found[0]["highest"])))
        worked = {
            "humid-period.start": period["start"],
            "humid-period.hours": period["hours"],
            "humid-period.highest": period["highest"],
            "sample.recorded-at": period["recordedAt"],
        }
        figures = stated()
        self.assertIsNotNone(figures, "expected/supplied/%s/humidity.json is missing" % AS_OF)
        self.assertEqual([(name, type(value)) for name, value in figures.items()], [(name, type(value)) for name, value in worked.items()])
        self.assertEqual(figures, worked)

    def test_one_hour_longer_than_the_period_gives_no_period(self):
        figures = stated()
        self.assertIsNotNone(figures)
        longer = str(figures["humid-period.hours"] + 1)
        self.assertEqual(self.detect(readings_rows(), **{storm_warning.SHORTEST: longer}), [])

    def test_the_readings_are_the_current_reading_and_the_forecast_hours(self):
        rows = readings_rows()
        self.assertEqual(len(rows), 80)
        self.assertEqual(len({row["uid"] for row in rows}), 80)
        current, forecast = rows[0], rows[1:]
        self.assertEqual(current["readingType"], weather.CURRENT)
        self.assertEqual(current["readingHour"], "2026-12-05T17:56:00Z")
        self.assertEqual(current["humidity"], Decimal("89.58"))
        self.assertEqual(self.source["station"], "KCXY")
        self.assertEqual({row["readingType"] for row in forecast}, {weather.FORECAST})
        self.assertEqual(len(forecast), 79)
        self.assertEqual(forecast[0]["readingHour"], "2026-12-05T12:00:00Z")
        self.assertEqual(forecast[-1]["readingHour"], "2026-12-08T18:00:00Z")
        hours = [row["readingHour"] for row in forecast]
        self.assertEqual(hours, sorted(hours))
        for row in rows:
            self.assertEqual(len(row["readingHour"]), 20, row["uid"])
            self.assertEqual(row["dataTime"], self.recorded_at, row["uid"])
            self.assertEqual(row["source"], weather.SOURCE, row["uid"])

    def test_the_source_record_names_its_source(self):
        self.assertEqual(self.source["license"], "public domain")
        self.assertEqual(self.source["userAgent"], weather.SAMPLE_USER_AGENT)
        station = json.loads(slurp(weather.CURRENT_FILE))["properties"]["stationId"]
        self.assertEqual(self.source["station"], station, "the station is the one the current answer names")
        grid = "%s/%d,%d" % weather.GRIDPOINT
        asked = ["/points/" + weather.POINT, "/gridpoints/" + grid, "/gridpoints/%s/stations" % grid, "/stations/%s/observations/latest" % station]
        self.assertEqual(self.source["requests"], [self.tool.BASE + path for path in asked], "the requests are the tool's four, in order")
        line = self.source["line"]
        for part in ("National Weather Service", "public domain", "CTP/109,38", self.recorded_at):
            self.assertIn(part, line)

    def test_the_notices_credit_the_data_and_name_its_files(self):
        notices = slurp("THIRD-PARTY-NOTICES.md")
        sections = [part for part in notices.split("\n## ")[1:] if "National Weather Service" in part.split("\n", 1)[0]]
        self.assertEqual(len(sections), 1, "one section about the National Weather Service")
        section = sections[0]
        self.assertIn("public domain", section)
        for path in FILES:
            self.assertIn(path, section)


if __name__ == "__main__":
    unittest.main()
