"""Tier 1: the weather service reader (ocudocket_io.weather) over fixture answers built here, shaped as the National Weather Service
serves them. Nothing reads a file, the network or the clock."""
import json
import re
import unittest
from decimal import Decimal

from ocudocket.warnings import storm_warning
from ocudocket_io import weather

RECORDED = "2026-12-11T12:17:38Z"
SETTINGS = {"humidity-threshold": "90", "shortest-humid-period": "12", "storm-look-ahead": "48"}
DRY = 80


def forecast(intervals, uom="wmoUnit:percent", update="2026-12-11T12:05:42+00:00"):
    """A gridpoint answer: intervals are (start, duration, value)."""
    values = [{"validTime": "%s/%s" % (start, duration), "value": value} for start, duration, value in intervals]
    return json.dumps({"properties": {"updateTime": update, "relativeHumidity": {"uom": uom, "values": values}}})


def observation(value=93.553471551667, stamp="2026-12-11T11:25:00+00:00", unit="wmoUnit:percent"):
    return '{"properties": {"timestamp": "%s", "relativeHumidity": {"unitCode": "%s", "value": %s, "qualityControl": "V"}}}' % (
        stamp, unit, "null" if value is None else repr(value)
    )


def one_period():
    """One 12-hour run from 14:00Z with its highest hour 97, in a forecast of dry hours."""
    return forecast([
        ("2026-12-11T05:00:00+00:00", "PT9H", DRY),
        ("2026-12-11T14:00:00+00:00", "PT6H", 96),
        ("2026-12-11T20:00:00+00:00", "PT1H", 97),
        ("2026-12-11T21:00:00+00:00", "PT5H", 96),
        ("2026-12-12T02:00:00+00:00", "PT46H", DRY),
    ])


def two_periods():
    return forecast([
        ("2026-12-11T14:00:00+00:00", "PT12H", 95),
        ("2026-12-12T02:00:00+00:00", "PT4H", DRY),
        ("2026-12-12T06:00:00+00:00", "PT12H", 91),
    ])


def text_rows(rows):
    return weather.text_rows(rows)


class ForecastHoursTest(unittest.TestCase):
    def test_interval_hours(self):
        update, hours = weather.forecast_hours(forecast([("2026-12-11T05:00:00+00:00", "PT8H", 96), ("2026-12-11T13:00:00+00:00", "PT2H", 97)]))
        self.assertEqual(update, "2026-12-11T12:05:42+00:00")
        self.assertEqual([item["hour"] for item in hours], ["2026-12-11T%02d:00:00Z" % hour for hour in range(5, 15)])
        self.assertEqual([item["humidity"] for item in hours], [Decimal(96)] * 8 + [Decimal(97)] * 2)

    def test_a_day_and_hours(self):
        _update, hours = weather.forecast_hours(forecast([("2026-12-11T00:00:00+00:00", "P1DT2H", 90)]))
        self.assertEqual(len(hours), 26)
        self.assertEqual(hours[-1]["hour"], "2026-12-12T01:00:00Z")

    def test_an_offset_is_turned_into_utc(self):
        _update, hours = weather.forecast_hours(forecast([("2026-12-11T00:00:00-05:00", "PT1H", 90)]))
        self.assertEqual([item["hour"] for item in hours], ["2026-12-11T05:00:00Z"])

    def test_a_null_value_gives_no_hour(self):
        _update, hours = weather.forecast_hours(forecast([("2026-12-11T05:00:00+00:00", "PT2H", None), ("2026-12-11T07:00:00+00:00", "PT1H", 90)]))
        self.assertEqual([item["hour"] for item in hours], ["2026-12-11T07:00:00Z"])

    def test_a_decimal_value_is_rounded_half_up_to_two_decimals(self):
        _update, hours = weather.forecast_hours(forecast([("2026-12-11T05:00:00+00:00", "PT1H", 93.555)]))
        self.assertEqual(hours[0]["humidity"], Decimal("93.56"))
        _update, hours = weather.forecast_hours(forecast([("2026-12-11T05:00:00+00:00", "PT1H", 93.545)]))
        self.assertEqual(hours[0]["humidity"], Decimal("93.55"))

    def test_what_is_refused_is_named(self):
        cases = {
            "off the hour": forecast([("2026-12-11T05:30:00+00:00", "PT1H", 90)]),
            "a duration with minutes": forecast([("2026-12-11T05:00:00+00:00", "PT1H30M", 90)]),
            "a duration with seconds": forecast([("2026-12-11T05:00:00+00:00", "PT30S", 90)]),
            "a duration in the digits of another script": forecast([("2026-12-11T05:00:00+00:00", "PT٣H", 90)]),
            "no duration": forecast([("2026-12-11T05:00:00+00:00", "", 90)]),
            "no offset": forecast([("2026-12-11T05:00:00", "PT1H", 90)]),
            "a repeated hour": forecast([("2026-12-11T05:00:00+00:00", "PT2H", 90), ("2026-12-11T06:00:00+00:00", "PT1H", 90)]),
            "another unit": forecast([("2026-12-11T05:00:00+00:00", "PT1H", 90)], uom="wmoUnit:degC"),
            "a text value": forecast([("2026-12-11T05:00:00+00:00", "PT1H", "90")]),
            "a true value": forecast([("2026-12-11T05:00:00+00:00", "PT1H", True)]),
            "no relativeHumidity": '{"properties": {"updateTime": "2026-12-11T12:05:42+00:00"}}',
            "not JSON": "<html>",
            "a NaN": '{"properties": {"relativeHumidity": {"uom": "wmoUnit:percent", "values": [{"validTime": "2026-12-11T05:00:00+00:00/PT1H", "value": NaN}]}}}',
        }
        for name, text in cases.items():
            with self.subTest(name):
                with self.assertRaises(ValueError):
                    weather.forecast_hours(text)

    def test_the_message_names_what_is_wrong(self):
        with self.assertRaisesRegex(ValueError, "PT1H30M"):
            weather.forecast_hours(forecast([("2026-12-11T05:00:00+00:00", "PT1H30M", 90)]))
        with self.assertRaisesRegex(ValueError, "2026-12-11T06:00:00Z"):
            weather.forecast_hours(forecast([("2026-12-11T05:00:00+00:00", "PT2H", 90), ("2026-12-11T06:00:00+00:00", "PT1H", 90)]))


class BadAnswerTest(unittest.TestCase):
    """Every bad answer is a ValueError that names what is wrong, never another exception."""

    def raw(self, value):
        """A forecast of one hour whose value is the JSON text given (a number json.dumps cannot make from a Decimal)."""
        return forecast([("2026-12-11T05:00:00+00:00", "PT1H", "VALUE")]).replace('"VALUE"', value)

    def test_a_number_beyond_decimal_precision_is_refused(self):
        for name, value in (("1e999", "1e999"), ("10 to the 40th", str(10**40)), ("minus 1e999", "-1e999")):
            with self.subTest(name):
                with self.assertRaisesRegex(ValueError, "the forecast's interval 0's value"):
                    weather.forecast_hours(self.raw(value))
        with self.assertRaisesRegex(ValueError, "the observation's humidity"):
            weather.current_reading(observation(10**40))
        with self.assertRaisesRegex(ValueError, "the observation's humidity"):
            weather.current_reading('{"properties": {"timestamp": "2026-12-11T11:25:00+00:00", "relativeHumidity": {"unitCode": "wmoUnit:percent", "value": 1e999}}}')

    def test_an_answer_nested_too_deep_is_refused(self):
        with self.assertRaisesRegex(ValueError, "the forecast is not readable JSON"):
            weather.forecast_hours("[" * 200000)
        with self.assertRaisesRegex(ValueError, "the observation is not readable JSON"):
            weather.current_reading("[" * 200000)

    def test_a_number_that_decimal_holds_is_read(self):
        for value, expected in (("1e-999", "0.00"), ("5." + "0" * 40 + "1", "5.00"), ("99.999", "100.00")):
            with self.subTest(value=value[:12]):
                self.assertEqual(weather.forecast_hours(self.raw(value))[1][0]["humidity"], Decimal(expected))

    def test_a_value_below_0_or_above_100_is_refused(self):
        for value in (-1, -0.01, 100.01, 101, 1000):
            with self.subTest(value=value):
                with self.assertRaisesRegex(ValueError, "0 to 100"):
                    weather.forecast_hours(forecast([("2026-12-11T05:00:00+00:00", "PT1H", value)]))
                with self.assertRaisesRegex(ValueError, "0 to 100"):
                    weather.current_reading(observation(value))
        for value in (0, 100):
            with self.subTest(value=value):
                self.assertEqual(weather.forecast_hours(forecast([("2026-12-11T05:00:00+00:00", "PT1H", value)]))[1][0]["humidity"], Decimal(value))

    def test_a_duration_over_a_year_is_refused(self):
        _update, hours = weather.forecast_hours(forecast([("2026-01-01T00:00:00+00:00", "P366D", 90)]))
        self.assertEqual(len(hours), 24 * 366)
        for duration in ("P367D", "P99999D", "PT99999999H", "P1DT8761H", "P" + "9" * 5000 + "D"):
            with self.subTest(duration=duration[:20]):
                with self.assertRaisesRegex(ValueError, "more than 8784 hours"):
                    weather.forecast_hours(forecast([("2026-12-11T05:00:00+00:00", duration, 90)]))

    def test_a_start_near_the_end_of_the_calendar_is_refused(self):
        for name, start, duration in (
            ("year 1 with a positive offset", "0001-01-01T00:00:00+05:00", "PT1H"),
            ("year 9999 plus its hours", "9999-12-31T23:00:00+00:00", "PT2H"),
            ("year 9999 with a negative offset", "9999-12-31T23:00:00-05:00", "PT1H"),
        ):
            with self.subTest(name):
                with self.assertRaises(ValueError) as caught:
                    weather.forecast_hours(forecast([(start, duration, 90)]))
                self.assertIn("the forecast's interval 0", str(caught.exception))
        with self.assertRaisesRegex(ValueError, "timestamp"):
            weather.current_reading(observation(stamp="0001-01-01T00:00:00+05:00"))

    def test_a_recording_time_at_the_end_of_the_calendar_is_refused(self):
        with self.assertRaisesRegex(ValueError, "recorded_at"):
            weather.seed_records(one_period(), observation(), "9999-12-31T23:00:00Z")


class CurrentReadingTest(unittest.TestCase):
    def test_the_current_reading(self):
        self.assertEqual(weather.current_reading(observation()), {"readingHour": "2026-12-11T11:25:00Z", "humidity": Decimal("93.55")})
        self.assertEqual(weather.current_reading(observation(93.555))["humidity"], Decimal("93.56"))
        self.assertEqual(weather.current_reading(observation(93.545))["humidity"], Decimal("93.55"))
        self.assertEqual(weather.current_reading(observation(100))["humidity"], Decimal(100))

    def test_a_null_humidity_gives_none(self):
        self.assertIsNone(weather.current_reading(observation(None)))

    def test_what_is_refused(self):
        for name, text in {
            "another unit": observation(unit="wmoUnit:degC"),
            "no offset": observation(stamp="2026-12-11T11:25:00"),
            "no timestamp": '{"properties": {"relativeHumidity": {"unitCode": "wmoUnit:percent", "value": 90}}}',
            "malformed": "{",
        }.items():
            with self.subTest(name):
                with self.assertRaises(ValueError):
                    weather.current_reading(text)


class ReadingsTest(unittest.TestCase):
    def test_the_rows_hold_the_current_reading_first_and_every_data_time_is_the_one_given(self):
        text = forecast([("2026-12-11T05:00:00+00:00", "PT3H", 96)])
        rows = weather.readings(text, observation(), "weather-source", RECORDED, until=None)
        self.assertEqual(rows[0], {"source": "weather-source", "readingHour": "2026-12-11T11:25:00Z", "humidity": Decimal("93.55"), "readingType": "current", "dataTime": RECORDED})
        self.assertEqual([row["readingHour"] for row in rows[1:]], ["2026-12-11T05:00:00Z", "2026-12-11T06:00:00Z", "2026-12-11T07:00:00Z"])
        self.assertEqual({row["readingType"] for row in rows[1:]}, {"forecast"})
        self.assertEqual({row["dataTime"] for row in rows}, {RECORDED})

    def test_no_current_row_when_the_humidity_is_null(self):
        rows = weather.readings(forecast([("2026-12-11T05:00:00+00:00", "PT1H", 96)]), observation(None), "weather-source", RECORDED)
        self.assertEqual([row["readingType"] for row in rows], ["forecast"])

    def test_the_hours_before_the_fetch_are_kept(self):
        text = forecast([("2026-12-11T05:00:00+00:00", "PT12H", 95)])
        rows = weather.readings(text, observation(), "weather-source", RECORDED, until="2026-12-11T20:00:00Z")
        hours = [row["readingHour"] for row in rows if row["readingType"] == "forecast"]
        self.assertEqual(hours[0], "2026-12-11T05:00:00Z")
        self.assertTrue(any(hour < RECORDED for hour in hours))

    def test_until_bounds_the_end_only(self):
        text = forecast([("2026-12-11T05:00:00+00:00", "PT10H", 95)])
        rows = weather.readings(text, observation(), "weather-source", RECORDED, until="2026-12-11T10:00:00Z")
        self.assertEqual([row["readingHour"] for row in rows if row["readingType"] == "forecast"], ["2026-12-11T%02d:00:00Z" % hour for hour in range(5, 11)])

    def test_a_time_of_another_form_is_refused(self):
        text = forecast([("2026-12-11T05:00:00+00:00", "PT1H", 96)])
        for data_time, until in (("2026-12-11T12:17:38", None), ("2026-12-11T12:17Z", None), (RECORDED, "2026-12-11"), (None, None)):
            with self.subTest(data_time=data_time, until=until):
                with self.assertRaises(ValueError):
                    weather.readings(text, observation(), "weather-source", data_time, until)

    def test_a_gap_ends_a_run(self):
        text = forecast([
            ("2026-12-11T14:00:00+00:00", "PT6H", 95),
            ("2026-12-11T20:00:00+00:00", "PT1H", None),
            ("2026-12-11T21:00:00+00:00", "PT6H", 95),
        ])
        found = storm_warning.detect(None, {"settings": SETTINGS}, text_rows(weather.seed_records(text, observation(), RECORDED)))
        self.assertEqual(found, [])

    def test_the_same_run_with_the_gap_filled_is_one_period(self):
        text = forecast([
            ("2026-12-11T14:00:00+00:00", "PT6H", 95),
            ("2026-12-11T20:00:00+00:00", "PT1H", 95),
            ("2026-12-11T21:00:00+00:00", "PT6H", 95),
        ])
        found = storm_warning.detect(None, {"settings": SETTINGS}, text_rows(weather.seed_records(text, observation(), RECORDED)))
        self.assertEqual([(item["start"], item["hours"]) for item in found], [("2026-12-11T14:00:00Z", 13)])


class SeedRecordsTest(unittest.TestCase):
    def test_the_window_the_source_and_the_uids(self):
        text = forecast([("2026-12-11T05:00:00+00:00", "P5D", 80)])
        records = weather.seed_records(text, observation(), RECORDED)
        self.assertEqual(weather.WINDOW_HOURS, 72)
        self.assertEqual(weather.SOURCE, "recorded-sample")
        self.assertEqual({record["source"] for record in records}, {"recorded-sample"})
        self.assertEqual(records[0]["uid"], "recorded-sample-current-20261211T1125Z")
        self.assertEqual(records[1]["uid"], "recorded-sample-forecast-20261211T0500Z")
        self.assertEqual(list(records[0]), ["uid", "source", "readingHour", "humidity", "readingType", "dataTime"])
        self.assertEqual(records[-1]["readingHour"], "2026-12-14T12:00:00Z")
        self.assertEqual(len({record["uid"] for record in records}), len(records))


class RecordsTest(unittest.TestCase):
    def test_the_uid_scheme_is_the_sources_and_the_rows_keep_every_hour_of_the_answer(self):
        text = forecast([("2026-12-11T05:00:00+00:00", "PT8H", 80)])
        rows = weather.records(text, observation(), "weather-source", RECORDED)
        self.assertEqual(rows[0]["uid"], "weather-source-current-20261211T1125Z")
        self.assertEqual(rows[1]["uid"], "weather-source-forecast-20261211T0500Z")
        self.assertEqual(rows, weather.records(text, observation(), "weather-source", RECORDED, named=False))
        self.assertEqual(len(rows), 9)
        self.assertEqual(list(rows[0]), ["uid", "source", "readingHour", "humidity", "readingType", "dataTime"])
        self.assertEqual({row["source"] for row in rows}, {"weather-source"})
        self.assertEqual({row["dataTime"] for row in rows}, {RECORDED})

    def test_a_named_forecast_uid_holds_the_fetch_with_its_seconds_and_stays_within_50_characters(self):
        text = forecast([("2026-12-11T05:00:00+00:00", "PT8H", 80)])
        rows = weather.records(text, observation(), "weather-source", RECORDED, named=True)
        self.assertEqual(rows[0]["uid"], "weather-source-current-20261211T1125Z")
        self.assertEqual(rows[1]["uid"], "weather-source-20261211T121738Z-20261211T0500Z")
        self.assertEqual(len(rows[1]["uid"]), 46)
        self.assertTrue(all(len(row["uid"]) <= 50 for row in rows))
        self.assertEqual(len({row["uid"] for row in rows}), len(rows))
        self.assertEqual([{key: value for key, value in row.items() if key != "uid"} for row in rows],
                         [{key: value for key, value in row.items() if key != "uid"} for row in weather.records(text, observation(), "weather-source", RECORDED)])

    def test_two_fetch_times_give_distinct_forecast_uids_for_one_hour_even_in_one_minute_and_the_current_uid_is_shared(self):
        text = forecast([("2026-12-11T05:00:00+00:00", "PT8H", 80)])
        first = weather.records(text, observation(), "weather-source", "2026-12-11T12:17:38Z", named=True)
        second = weather.records(text, observation(), "weather-source", "2026-12-11T12:17:39Z", named=True)
        self.assertEqual(first[0]["uid"], second[0]["uid"])
        self.assertTrue({row["uid"] for row in first[1:]}.isdisjoint({row["uid"] for row in second[1:]}))

    def test_until_bounds_the_end_and_the_rows_are_those_of_readings(self):
        text = forecast([("2026-12-11T05:00:00+00:00", "PT8H", 80)])
        rows = weather.records(text, observation(), "weather-source", RECORDED, "2026-12-11T07:00:00Z")
        plain_rows = weather.readings(text, observation(), "weather-source", RECORDED, "2026-12-11T07:00:00Z")
        self.assertEqual([{key: value for key, value in row.items() if key != "uid"} for row in rows], plain_rows)

    def test_the_sample_is_the_records_of_its_source_and_window(self):
        text = forecast([("2026-12-11T05:00:00+00:00", "P5D", 80)])
        self.assertEqual(
            weather.seed_records(text, observation(), RECORDED),
            weather.records(text, observation(), "recorded-sample", RECORDED, "2026-12-14T12:17:38Z"),
        )


class RecordingTest(unittest.TestCase):
    def record(self, text, current=None):
        return weather.recording(text, current or observation(), RECORDED, "KCXY", SETTINGS, ["https://example.invalid/a"])

    def test_one_period_gives_what_detect_gives_over_the_seed_rows(self):
        result = self.record(one_period())
        rows = text_rows(weather.seed_records(one_period(), observation(), RECORDED))
        found = storm_warning.detect(None, {"settings": SETTINGS}, rows)
        self.assertEqual(len(found), 1)
        self.assertEqual(found[0]["source"], "recorded-sample")
        self.assertEqual(result["period"], {"start": "2026-12-11T14:00:00Z", "hours": 12, "highest": "97", "recordedAt": RECORDED})
        self.assertEqual(result["period"]["start"], found[0]["start"])
        self.assertEqual(result["period"]["hours"], found[0]["hours"])
        self.assertEqual(Decimal(result["period"]["highest"]), found[0]["highest"])

    def test_a_decimal_highest_is_text(self):
        text = forecast([("2026-12-11T14:00:00+00:00", "PT5H", 90), ("2026-12-11T19:00:00+00:00", "PT1H", 93.5), ("2026-12-11T20:00:00+00:00", "PT6H", 90)])
        self.assertEqual(self.record(text)["period"], {"start": "2026-12-11T14:00:00Z", "hours": 12, "highest": "93.5", "recordedAt": RECORDED})

    def test_the_four_files(self):
        text = one_period()
        result = self.record(text)
        files = result["files"]
        self.assertEqual(sorted(files), sorted([weather.FORECAST_FILE, weather.CURRENT_FILE, weather.SOURCE_FILE, weather.READINGS_FILE]))
        self.assertTrue(all(path.startswith("data/") for path in files))
        self.assertEqual(files[weather.FORECAST_FILE], text)
        self.assertEqual(files[weather.CURRENT_FILE], observation())
        source = json.loads(files[weather.SOURCE_FILE])
        self.assertTrue(source["source"].startswith("National Weather Service (") and source["source"].endswith(")"))
        self.assertEqual(source["license"], "public domain")
        self.assertEqual(source["gridpoint"], "CTP/109,38")
        self.assertEqual(source["coordinates"], "40.2641,-76.7954")
        self.assertEqual(source["station"], "KCXY")
        self.assertEqual(source["recordedAt"], RECORDED)
        self.assertEqual(source["forecastUpdateTime"], "2026-12-11T12:05:42+00:00")
        self.assertEqual(source["userAgent"], weather.SAMPLE_USER_AGENT)
        self.assertEqual(source["requests"], ["https://example.invalid/a"])
        self.assertEqual(source["line"], "%s, public domain. Gridpoint CTP/109,38, station KCXY. Fetched %s." % (source["source"], RECORDED))

    def test_the_readings_file_is_the_seed_records_one_to_a_line(self):
        text = self.record(one_period())["files"][weather.READINGS_FILE]
        self.assertTrue(text.startswith("[\n") and text.endswith("\n]\n"))
        self.assertNotIn("\r", text)
        parsed = json.loads(text, parse_float=Decimal)
        self.assertEqual(parsed, weather.seed_records(one_period(), observation(), RECORDED))
        self.assertEqual(len(text.splitlines()), len(parsed) + 2)
        self.assertIn('"humidity": 93.55,', text)
        self.assertIn('"humidity": 97,', text)

    def test_the_same_inputs_give_the_same_bytes(self):
        self.assertEqual(self.record(one_period()), self.record(one_period()))

    def test_no_period_or_two_raise_and_name_the_runs(self):
        with self.assertRaises(weather.NoSinglePeriod) as none:
            self.record(forecast([("2026-12-11T14:00:00+00:00", "PT11H", 95)]))
        self.assertIn("2026-12-11T14:00:00Z for 11 hours", str(none.exception))
        with self.assertRaises(weather.NoSinglePeriod) as two:
            self.record(two_periods())
        self.assertIn("2026-12-11T14:00:00Z for 12 hours", str(two.exception))
        self.assertIn("2026-12-12T06:00:00Z for 12 hours", str(two.exception))
        self.assertTrue(issubclass(weather.NoSinglePeriod, ValueError))

    def test_a_window_that_cuts_the_period_raises(self):
        text = forecast([("2026-12-11T05:00:00+00:00", "PT55H", DRY), ("2026-12-13T12:00:00+00:00", "PT30H", 95)])
        with self.assertRaisesRegex(weather.NoSinglePeriod, "window"):
            self.record(text)

    def test_a_forecast_with_no_update_time_is_refused(self):
        without = json.loads(one_period())
        del without["properties"]["updateTime"]
        for name, text in (("a missing updateTime", json.dumps(without)), ("a null updateTime", forecast([("2026-12-11T14:00:00+00:00", "PT12H", 95)], update=None)), ("a number", forecast([("2026-12-11T14:00:00+00:00", "PT12H", 95)], update=5))):
            with self.subTest(name):
                with self.assertRaisesRegex(ValueError, "updateTime"):
                    self.record(text)

    def test_a_forecast_with_no_update_time_and_no_period_or_two_is_no_single_period(self):
        """The period is decided before the updateTime is checked, so the tool exits 3 (not yet), not 4."""
        none = forecast([("2026-12-11T14:00:00+00:00", "PT11H", 95)], update=None)
        two = forecast([("2026-12-11T14:00:00+00:00", "PT12H", 95), ("2026-12-12T02:00:00+00:00", "PT4H", DRY), ("2026-12-12T06:00:00+00:00", "PT12H", 91)], update=None)
        for name, text in (("none", none), ("two", two)):
            with self.subTest(name):
                with self.assertRaises(weather.NoSinglePeriod):
                    self.record(text)

    def test_a_period_under_way_is_seen_from_its_first_held_hour(self):
        """DW-247: the run started before the fetch (07:00Z, the fetch 12:17Z); the seed rows keep the hours before it, so the
        period keeps its whole start and length (13 hours), where a reader that dropped them would see 7 hours and no period."""
        text = forecast([
            ("2026-12-11T05:00:00+00:00", "PT2H", DRY),
            ("2026-12-11T07:00:00+00:00", "PT6H", 92),
            ("2026-12-11T13:00:00+00:00", "PT1H", 98),
            ("2026-12-11T14:00:00+00:00", "PT6H", 92),
            ("2026-12-11T20:00:00+00:00", "PT50H", DRY),
        ])
        self.assertEqual(self.record(text)["period"], {"start": "2026-12-11T07:00:00Z", "hours": 13, "highest": "98", "recordedAt": RECORDED})

    def test_a_missing_current_reading_is_refused(self):
        with self.assertRaises(ValueError):
            self.record(one_period(), observation(None))

    def test_runs_mark_the_shorter_ones(self):
        text = forecast([
            ("2026-12-11T14:00:00+00:00", "PT12H", 95),
            ("2026-12-12T02:00:00+00:00", "PT2H", DRY),
            ("2026-12-12T04:00:00+00:00", "PT3H", 91),
        ])
        found = weather.runs(text, observation(), RECORDED, SETTINGS)
        self.assertEqual([(item["start"], item["hours"], item["tooShort"]) for item in found], [("2026-12-11T14:00:00Z", 12, False), ("2026-12-12T04:00:00Z", 3, True)])

    def test_a_setting_that_is_missing_is_refused(self):
        with self.assertRaises(ValueError):
            weather.recording(one_period(), observation(), RECORDED, "KCXY", {"humidity-threshold": "90"}, [])


class PlainTest(unittest.TestCase):
    """The text the readings file and the period hold for a humidity: IRIS numeric text, never an exponent."""

    def test_a_decimal_as_iris_numeric_text(self):
        for value, text in (("100.00", "100"), ("90.00", "90"), ("0.00", "0"), ("90.10", "90.1"), ("93.55", "93.55"), ("5.00", "5")):
            with self.subTest(value=value):
                self.assertEqual(weather.plain(Decimal(value)), text)

    def test_the_readings_file_writes_a_whole_percentage_without_an_exponent(self):
        text = weather.recording(one_period(), observation(100), RECORDED, "KCXY", SETTINGS, [])["files"][weather.READINGS_FILE]
        self.assertIn('"readingType": "current", "dataTime": "%s"}' % RECORDED, text)
        self.assertIn('"humidity": 100, "readingType": "current"', text)
        self.assertNotIn("E+", text)


class UserAgentTest(unittest.TestCase):
    def test_the_user_agent_names_no_person_and_no_address(self):
        agent = weather.SAMPLE_USER_AGENT
        self.assertEqual(agent, "OcuDocket (weather sample)")
        self.assertNotIn("@", agent)
        self.assertNotIn("http", agent)
        self.assertIsNone(re.search(r"\d{7,}", agent))
        self.assertEqual(weather.ACCEPT, "application/geo+json")


if __name__ == "__main__":
    unittest.main()
