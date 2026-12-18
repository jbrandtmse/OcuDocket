"""Tier 1: the README part of task 3 (docs/details/53-humidity.md, "Task 3, humidity alerts: the storm warning") against expected/ and
the Humidity catalog and data/weather-sample.json. The heading is the catalog's fixed title; the part has one step line that names "Humidity alerts" under "The
four tasks"; the start line is the instant of expected/supplied/2026-12-11/humidity.json written in words in UTC, and the line of
the recorded sample is its recorded-at instant written the same way (seconds dropped); the part says the check runs on the recorded
sample, labeled "recorded", and shows the latest live reading; its three answer lines are named as the catalog names the storm
warning's facts, in the screen's order; it names the National Weather Service, the gridpoint and the station of the sample and the
time of the forecast's update as the sample gives them, on the day it was recorded (U-101); its highest line states the expected
highest rounded down to a whole percent, as every humidity figure on the screen is (U-128); and the whole file, the humidity
KPI's section and its terms with it, holds no British spelling and no banned word (the patterns of ci/catalogs.py, U-93). With step 1
on, ci/readme.py reads every figure marker of the part and finds each equal to expected/ (the shipped check skips them), and the
area owner it reads them for (ci/readme.py AREAS) is the Prefix and the Step of the Humidity area class
(src/OcuDocket/Api/Humidity.cls). On a copy whose expected highest is 95.6, the check compares the stated percent with the figure
rounded down: 95% passes, and 96% fails on a line naming the marker and the 95% it compared. The same holds for 89.58: 89% passes
and 90% fails (Epic 20's humidity figure, F-6)."""
import ast
import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from datetime import datetime, timedelta, timezone
from decimal import ROUND_FLOOR, Decimal

from ocudocket_io import expected
from tests import dataset_cache

ROOT = dataset_cache.ROOT
PART_FILE = os.path.join(ROOT, "docs", "details", "53-humidity.md")
OWNER = "humidity"
AS_OF = "2026-12-11"
MONTHS = ("January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December")
WEEKDAYS = ("Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday")
MARKER = re.compile(r"<!--.*?-->")
HEADING = "## "


def part():
    """The text of the task 3 part: from its heading to the next heading of the file."""
    with open(PART_FILE, encoding="utf-8") as handle:
        text = handle.read()
    start = text.index(HEADING + title())
    end = text.find("\n" + HEADING, start + 1)
    return text[start:] if end < 0 else text[start:end]


def catalogs_module():
    """ci/catalogs.py, loaded from its file."""
    spec = importlib.util.spec_from_file_location("ocd_catalogs", os.path.join(ROOT, "ci", "catalogs.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def catalog():
    """Every catalog entry's text, by key (ci/catalogs.py)."""
    return {key: value[2] for key, value in catalogs_module().collect(ROOT, []).items()}


def weather_sample():
    """data/weather-sample.json, the recorded sample's source and times."""
    with open(os.path.join(ROOT, "data", "weather-sample.json"), encoding="utf-8") as handle:
        return json.load(handle)


def title():
    return catalog()["humidity.task.title"]


def parameter(path, name):
    """The value of a quoted Parameter of a class file."""
    with open(path, encoding="utf-8") as handle:
        found = re.search(r'^Parameter %s = "([^"]*)";' % re.escape(name), handle.read(), re.M)
    assert found is not None, "%s has no Parameter %s" % (path, name)
    return found.group(1)


def readme_areas():
    """The AREAS literal of ci/readme.py, read without running the module."""
    with open(os.path.join(ROOT, "ci", "readme.py"), encoding="utf-8") as handle:
        tree = ast.parse(handle.read())
    for node in tree.body:
        if isinstance(node, ast.Assign) and any(isinstance(target, ast.Name) and target.id == "AREAS" for target in node.targets):
            return ast.literal_eval(node.value)
    raise AssertionError("ci/readme.py assigns no AREAS")


def figures():
    return expected.read(os.path.join(ROOT, "expected"), "supplied", AS_OF, [OWNER])[0]["figures"]


def in_words(instant):
    """The instant as the README writes it, as in Tuesday, January 5, 2027, 14:00 UTC (seconds dropped)."""
    moment = datetime.strptime(instant, "%Y-%m-%dT%H:%M:%SZ")
    return "%s, %s %d, %d, %02d:%02d UTC" % (WEEKDAYS[moment.weekday()], MONTHS[moment.month - 1], moment.day, moment.year, moment.hour, moment.minute)


def whole_percent_down(value):
    """A humidity value as the README writes the figure: the whole percent rounded down, as "89" for 89.58."""
    return str(Decimal(str(value)).to_integral_value(rounding=ROUND_FLOOR))


def lines_of(text):
    return MARKER.sub("", text).split("\n")


class ReadmeHumidity(unittest.TestCase):
    def test_the_heading_is_the_catalogs_fixed_title(self):
        with open(PART_FILE, encoding="utf-8") as handle:
            first = handle.read().split("\n")[0]
        self.assertEqual(first, HEADING + "Task 3, humidity alerts: the storm warning")
        self.assertEqual(first, HEADING + title())

    def test_one_step_line_names_humidity_alerts_under_the_four_tasks(self):
        steps = [line for line in lines_of(part()) if "Humidity alerts" in line]
        self.assertEqual(len(steps), 1)
        self.assertIn('open "Humidity alerts" under "The four tasks"', steps[0])
        self.assertTrue(steps[0].startswith("With the guide on"))

    def test_the_start_line_is_the_start_humidity_json_gives(self):
        found = figures()
        lines = [line for line in lines_of(part()) if line.startswith("- Humid period starts:")]
        self.assertEqual(lines, ["- Humid period starts: %s." % in_words(found["humid-period.start"])])

    def test_the_three_answer_lines_are_named_as_the_catalog_names_the_facts_in_order(self):
        texts = catalog()
        names = [texts["storm-warning.start.name"], texts["storm-warning.length.name"], texts["storm-warning.highest.name"]]
        answers = [line for line in lines_of(part()) if line.startswith("- ")]
        self.assertEqual([line.split(":", 1)[0] for line in answers], ["- " + name for name in names])

    def test_the_recorded_line_is_the_time_humidity_json_gives(self):
        found = figures()
        self.assertIn("The sample was recorded on %s." % in_words(found["sample.recorded-at"]), " ".join(lines_of(part())))

    def test_the_humid_period_sentence_follows_the_recorded_line_word_for_word(self):
        found = figures()
        recorded = "The sample was recorded on %s." % in_words(found["sample.recorded-at"])
        sentence = (
            "Its humid period starts on Sunday evening, December 6, in US time zones (02:00 UTC on Monday, December 7), before the data's "
            "as-of date, so the warning shows how a storm warning reads, not a storm ahead."
        )
        self.assertEqual(" ".join(lines_of(part())).count(sentence), 1)
        self.assertIn(recorded + " " + sentence + " The forecast in it", " ".join(lines_of(part())))
        # The sentence's times are the humid period's start in expected/: its UTC hour and day, the day it is in every US time zone
        # (UTC-5 to UTC-10 in December), and a date before the as-of date.
        start = datetime.strptime(found["humid-period.start"], "%Y-%m-%dT%H:%M:%SZ")
        self.assertIn("(%02d:%02d UTC on %s, %s %d)" % (start.hour, start.minute, WEEKDAYS[start.weekday()], MONTHS[start.month - 1], start.day), sentence)
        for hours in range(5, 11):
            local = start - timedelta(hours=hours)
            self.assertIn("starts on %s evening, %s %d, in US time zones" % (WEEKDAYS[local.weekday()], MONTHS[local.month - 1], local.day), sentence)
        self.assertLess(start.date().isoformat(), AS_OF)

    def test_the_hours_and_highest_lines_are_marked_and_state_the_figures(self):
        found = figures()
        text = part()
        self.assertIn("<!-- expected: supplied/%s/humidity/humid-period.hours -->%d hours." % (AS_OF, found["humid-period.hours"]), text)
        self.assertIn("<!-- expected: supplied/%s/humidity/humid-period.highest -->%s%%." % (AS_OF, whole_percent_down(found["humid-period.highest"])), text)

    def test_the_part_says_the_check_runs_on_the_recorded_sample_labeled_recorded_and_shows_the_latest_live_reading(self):
        text = " ".join(lines_of(part()))
        for words in ("recorded sample", 'labeled "recorded"', "latest live reading", "needs no network"):
            self.assertIn(words, text)

    def test_the_part_names_where_the_recorded_sample_came_from_and_when_its_forecast_was_updated(self):
        sample = weather_sample()
        text = " ".join(lines_of(part()))
        update = datetime.fromisoformat(sample["forecastUpdateTime"]).astimezone(timezone.utc)
        recorded = datetime.fromisoformat(sample["recordedAt"]).astimezone(timezone.utc)
        for words in ("National Weather Service", "gridpoint", sample["gridpoint"], "station " + sample["station"], "updated at %s UTC that day" % update.strftime("%H:%M")):
            self.assertIn(words, text)
        self.assertEqual(update.date(), recorded.date(), 'the part says the forecast was updated "that day", the day of the recording')
        # the sample's own times, in the order the part tells them: recorded, then the forecast's update
        self.assertLess(text.index("recorded on"), text.index("updated at"))

    def test_the_file_holds_no_british_spelling_and_no_banned_word(self):
        # the whole file: the task 3 part and the humidity KPI's section with its terms (U-93)
        with open(PART_FILE, encoding="utf-8") as handle:
            text = handle.read()
        module = catalogs_module()
        found = [label for label, pattern in module.BRITISH if re.search(pattern, text, re.I)]
        found += [label for label, pattern, flags in module.BANNED if re.search(pattern, text, flags)]
        self.assertEqual(found, [])


class WholePercentDown(unittest.TestCase):
    def test_the_figure_is_rounded_down_to_a_whole_percent(self):
        self.assertEqual(whole_percent_down("89.58"), "89")
        self.assertEqual(whole_percent_down("89.99"), "89")
        self.assertEqual(whole_percent_down("100"), "100")
        self.assertEqual(whole_percent_down("90.00"), "90")


class ReadmeHumidityMarkers(unittest.TestCase):
    def test_the_area_owner_of_readme_py_is_the_humidity_areas_prefix_and_step(self):
        area = os.path.join(ROOT, "src", "OcuDocket", "Api", "Humidity.cls")
        self.assertEqual(readme_areas(), {parameter(area, "Prefix"): parameter(area, "Step"), "soft-goods": "soft-goods"})

    def check_copy(self, part_text, highest=None):
        """ci/readme.py check, with step 1 on, on a copy of the tree whose README part is part_text and, when highest is given,
        whose humidity.json has that humid-period.highest."""
        with tempfile.TemporaryDirectory() as copy:
            for folder in ("expected", os.path.join("python", "ocudocket"), os.path.join("python", "ocudocket_io"), os.path.join("src", "OcuDocket", "Text")):
                shutil.copytree(os.path.join(ROOT, folder), os.path.join(copy, folder), ignore=shutil.ignore_patterns("__pycache__"))
            os.makedirs(os.path.join(copy, "docs", "details"))
            os.makedirs(os.path.join(copy, "release"))
            with open(os.path.join(copy, "docs", "details", os.path.basename(PART_FILE)), "w", encoding="utf-8") as handle:
                handle.write(part_text)
            with open(os.path.join(copy, "release", "steps"), "w", encoding="utf-8") as handle:
                handle.write("0\n1\n")
            if highest is not None:
                path = os.path.join(copy, "expected", "supplied", AS_OF, OWNER + ".json")
                with open(path, encoding="utf-8") as handle:
                    data = json.load(handle)
                data["figures"]["humid-period.highest"] = highest
                with open(path, "w", encoding="utf-8") as handle:
                    json.dump(data, handle)
            return subprocess.run([sys.executable, "-I", os.path.join(ROOT, "ci", "readme.py"), "check", copy], capture_output=True, text=True, check=False)

    def test_with_step_1_on_readme_py_reads_every_figure_marker_of_the_part_and_each_matches(self):
        with open(PART_FILE, encoding="utf-8") as handle:
            whole = handle.read()
        done = self.check_copy(whole)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        figures_marked = len(re.findall(r"<!-- expected: ", whole))
        definitions = len(re.findall(r"<!-- definition: ", whole))
        self.assertGreaterEqual(figures_marked, 2)
        self.assertRegex(done.stdout, r"(?m)^PASS readme: %d figures and %d definitions match .*\(0 skipped" % (figures_marked, definitions))

    def check_copy_with_highest(self, highest, stated):
        """ci/readme.py check on a copy whose humidity.json has the highest and whose README part states it as the stated text."""
        marker = "<!-- expected: supplied/2026-12-11/humidity/humid-period.highest -->"
        with open(PART_FILE, encoding="utf-8") as handle:
            text = handle.read()
        self.assertEqual(text.count(marker), 1)
        start = text.index(marker) + len(marker)
        end = text.index("\n", start)
        return self.check_copy(text[:start] + stated + text[end:], highest)

    def test_a_fractional_highest_is_stated_as_the_screen_shows_it_rounded_down(self):
        done = self.check_copy_with_highest("95.6", "95%.")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)

    def test_a_fractional_highest_stated_rounded_up_fails_naming_the_marker(self):
        done = self.check_copy_with_highest("95.6", "96%.")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertRegex(done.stdout, r"(?m)^FAIL .*humid-period\.highest.* says 95\.6 \(95% rounded down\)$")

    def test_a_highest_of_89_58_stated_as_89_passes(self):
        done = self.check_copy_with_highest("89.58", "89%.")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)

    def test_a_highest_of_89_58_stated_as_90_fails_naming_the_marker_and_89_rounded_down(self):
        done = self.check_copy_with_highest("89.58", "90%.")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertRegex(done.stdout, r"(?m)^FAIL .*humid-period\.highest.* says 89\.58 \(89% rounded down\)$")


if __name__ == "__main__":
    unittest.main()
