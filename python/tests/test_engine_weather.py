"""Tier 1: the humid-period function on synthetic readings only."""
import os
import re
import unittest
from datetime import datetime, timedelta
from decimal import Decimal

from ocudocket.engine import weather
from tests import dataset_cache
from tests.test_engine_stock import plain

NOW = "2026-12-11T12:00:00Z"
START = datetime(2026, 12, 11, 12)


def hour(offset):
    return (START + timedelta(hours=offset)).strftime("%Y-%m-%dT%H:00:00Z")


def run(first, humidities):
    """Readings of consecutive hours from NOW plus first hours."""
    return [{"hour": hour(first + index), "humidity": value} for index, value in enumerate(humidities)]


def periods(readings, now=NOW, threshold=90, shortest=12, look_ahead=48):
    return weather.humid_periods(readings, now, threshold, shortest, look_ahead)


class HumidPeriodsTest(unittest.TestCase):
    def test_a_run_of_exactly_the_shortest_length_at_the_threshold_is_one_period(self):
        found = periods(run(6, [90] * 12))
        self.assertEqual(found, [{"start": hour(6), "hours": 12, "highest": 90, "underWay": False}])
        self.assertTrue(found[0]["start"].endswith("Z"))
        plain(self, found)

    def test_the_highest_humidity_of_the_run_is_given(self):
        self.assertEqual(periods(run(6, [90, 95, 99, 92] + [91] * 8))[0]["highest"], 99)

    def test_a_run_one_hour_short_is_no_period_whatever_its_humidity(self):
        self.assertEqual(periods(run(6, [95] * 11)), [])

    def test_a_dry_hour_inside_a_run_breaks_it(self):
        self.assertEqual(periods(run(6, [90] * 5 + [89] + [90] * 6)), [])

    def test_a_run_starting_exactly_at_the_look_ahead_is_returned_and_one_hour_later_is_not(self):
        self.assertEqual([p["start"] for p in periods(run(48, [90] * 12))], [hour(48)])
        self.assertEqual(periods(run(49, [90] * 12)), [])

    def test_a_run_starting_exactly_now_is_returned_and_not_under_way(self):
        found = periods(run(0, [90] * 12))
        self.assertEqual([(p["start"], p["underWay"]) for p in found], [(hour(0), False)])

    def test_two_runs_split_by_a_dry_hour_are_two_periods_in_start_order(self):
        readings = run(2, [91] * 12) + run(14, [89]) + run(15, [92] * 13)
        found = periods(list(reversed(readings)))
        self.assertEqual([(p["start"], p["hours"], p["highest"]) for p in found], [(hour(2), 12, 91), (hour(15), 13, 92)])

    def test_a_run_under_way_keeps_its_whole_start_and_length(self):
        found = periods(run(-3, [90] * 13))
        self.assertEqual(found, [{"start": hour(-3), "hours": 13, "highest": 90, "underWay": True}])

    def test_the_shortest_length_applies_to_the_whole_of_a_run_under_way(self):
        self.assertEqual(periods(run(-3, [90] * 11)), [])

    def test_a_run_that_ended_at_or_before_now_is_not_returned(self):
        self.assertEqual(periods(run(-12, [90] * 12)), [])
        self.assertEqual(periods(run(-13, [90] * 12)), [])
        self.assertEqual(len(periods(run(-11, [90] * 12))), 1)

    def test_a_run_that_started_before_now_with_no_hour_after_it_is_not_returned(self):
        self.assertEqual(periods(run(-20, [90] * 12)), [])

    def test_now_is_an_input_the_same_readings_answer_differently_for_another_now(self):
        readings = run(0, [90] * 12)
        self.assertEqual([(p["start"], p["underWay"]) for p in periods(readings)], [(hour(0), False)])
        self.assertEqual([(p["start"], p["underWay"]) for p in periods(readings, now=hour(5))], [(hour(0), True)])
        self.assertEqual(periods(readings, now=hour(12)), [])
        self.assertEqual(periods(readings, now=hour(-1), look_ahead=0), [])
        self.assertEqual(len(periods(readings, now=hour(-1), look_ahead=1)), 1)

    def test_a_run_under_way_is_returned_even_with_no_look_ahead(self):
        found = periods(run(-3, [90] * 13), look_ahead=0)
        self.assertEqual([(p["start"], p["underWay"]) for p in found], [(hour(-3), True)])

    def test_a_run_starting_exactly_now_is_returned_with_no_look_ahead_and_one_hour_later_is_not(self):
        self.assertEqual(len(periods(run(0, [90] * 12), look_ahead=0)), 1)
        self.assertEqual(periods(run(1, [90] * 12), look_ahead=0), [])

    def test_the_look_ahead_edge_is_measured_from_now_not_from_the_hour(self):
        now = "2026-12-11T12:20:00Z"
        self.assertEqual(len(periods(run(48, [90] * 12), now=now)), 1, "12:00 two days on is before now plus 48 hours")
        self.assertEqual(periods(run(49, [90] * 12), now=now), [], "13:00 two days on is after now plus 48 hours")
        self.assertEqual(periods(run(1, [90] * 12), now=now, look_ahead=0), [], "13:00 is 40 minutes after now")
        self.assertEqual(len(periods(run(1, [90] * 12), now=now, look_ahead=1)), 1)
        self.assertEqual(len(periods(run(1, [90] * 12), now="2026-12-11T13:00:00Z", look_ahead=0)), 1)
        started = periods(run(0, [90] * 12), now=now, look_ahead=0)
        self.assertEqual([(p["start"], p["underWay"]) for p in started], [(hour(0), True)], "12:00 is 20 minutes before now")

    def test_a_run_that_crosses_midnight_and_a_month_end_is_one_run(self):
        readings = [{"hour": "2026-12-31T%02d:00:00Z" % h, "humidity": 91} for h in range(18, 24)]
        readings += [{"hour": "2027-01-01T%02d:00:00Z" % h, "humidity": 91} for h in range(0, 6)]
        found = periods(readings, now="2026-12-31T12:00:00Z")
        self.assertEqual(found, [{"start": "2026-12-31T18:00:00Z", "hours": 12, "highest": 91, "underWay": False}])

    def test_a_run_of_exactly_the_shortest_length_one_hour_below_the_threshold_in_its_last_hour_is_no_period(self):
        self.assertEqual(periods(run(6, [90] * 11 + [89])), [])
        self.assertEqual(periods(run(6, [89] + [90] * 11)), [])

    def test_the_readings_may_come_in_any_order(self):
        readings = run(6, [90] * 12)
        self.assertEqual(periods(list(reversed(readings))), periods(readings))
        self.assertEqual(len(periods(readings[6:] + readings[:6])), 1)

    def test_a_gap_in_the_hours_ends_a_run(self):
        readings = run(2, [90] * 6) + run(9, [90] * 6)
        self.assertEqual(periods(readings), [])
        self.assertEqual(len(periods(readings, shortest=6)), 2)

    def test_the_humidity_may_be_a_decimal(self):
        found = periods(run(6, [Decimal("90.0")] * 12), threshold=Decimal("89.25"))
        self.assertEqual(found[0]["highest"], Decimal("90.0"))
        plain(self, found)

    def test_no_readings_give_no_period(self):
        self.assertEqual(periods([]), [])

    def test_a_repeated_hour_a_float_and_an_off_hour_time_raise(self):
        with self.assertRaises(ValueError):
            periods(run(6, [90] * 12) + run(6, [90]))
        with self.assertRaises(ValueError):
            periods(run(6, [90.0] * 12))
        with self.assertRaises(ValueError):
            periods([{"hour": "2026-12-11T18:30:00Z", "humidity": 90}])
        with self.assertRaises(ValueError):
            periods([{"hour": "2026-12-11T18:00:00+00:00", "humidity": 90}])
        with self.assertRaises(ValueError):
            periods([{"hour": "2026-12-11T25:00:00Z", "humidity": 90}])

    def test_a_float_threshold_a_bad_now_and_a_bad_hour_count_raise(self):
        readings = run(6, [90] * 12)
        with self.assertRaises(ValueError):
            periods(readings, threshold=90.0)
        with self.assertRaises(ValueError):
            periods(readings, now="2026-12-11 12:00:00")
        for bad in (-1, 1.5, "12", True):
            with self.assertRaises(ValueError, msg=repr(bad)):
                periods(readings, shortest=bad)
            with self.assertRaises(ValueError, msg=repr(bad)):
                periods(readings, look_ahead=bad)

    def test_a_decimal_that_is_not_a_finite_number_raises(self):
        for bad in (Decimal("NaN"), Decimal("Infinity")):
            with self.assertRaises(ValueError, msg=repr(bad)):
                periods(run(6, [bad] * 12))
            with self.assertRaises(ValueError, msg=repr(bad)):
                periods([], threshold=bad)

    def test_now_need_not_be_on_the_hour(self):
        self.assertEqual(len(periods(run(6, [90] * 12), now="2026-12-11T12:20:00Z")), 1)
        self.assertEqual(len(periods(run(0, [90] * 12), now="2026-12-11T12:20:00Z")), 1, "a run that started before now and lasts past it")

    def test_the_function_has_no_default_for_a_setting(self):
        with self.assertRaises(TypeError):
            weather.humid_periods(run(6, [90] * 12), NOW)

    def test_humid_periods_exists_once_under_python_ocudocket(self):
        found = []
        for folder, dirs, names in os.walk(os.path.join(dataset_cache.ROOT, "python", "ocudocket")):
            dirs[:] = [d for d in dirs if d != "__pycache__"]
            for name in names:
                if name.endswith(".py"):
                    with open(os.path.join(folder, name), encoding="utf-8") as handle:
                        found += [name for line in handle if re.match(r"\s*def humid_periods\(", line)]
        self.assertEqual(found, ["weather.py"])


if __name__ == "__main__":
    unittest.main()
