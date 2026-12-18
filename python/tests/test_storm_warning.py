"""Tier 1: the storm warning plug-in on fixture readings built here (no file, no instance, no weather source)."""
import importlib
import unittest
from unittest import mock
from datetime import datetime, timedelta
from decimal import Decimal

from ocudocket import plugins
from ocudocket.engine import weather
from ocudocket.warnings import storm_warning
from tests.test_plugins import ProbePackages

NOW = "2026-12-11T12:00:00Z"
START = datetime(2026, 12, 11, 12)
SETTINGS = {"humidity-threshold": "90", "shortest-humid-period": "12", "storm-look-ahead": "48"}
CONTEXT = {"dataset": "first", "asOf": "2026-12-11", "horizon": "", "settings": SETTINGS}
SIX = {"subject", "source", "start", "hours", "highest", "dataTime"}
ALL_STEPS = ["0", "1", "2a", "health-view", "second-dataset", "3", "soft-goods", "back-test"]


def hour(offset):
    return (START + timedelta(hours=offset)).strftime("%Y-%m-%dT%H:00:00Z")


def rows(first, humidities, source="weather-source", data_time=NOW, kind="forecast"):
    """Rows of text as the recompute reads them, one for each humidity, on consecutive hours from NOW plus first hours."""
    return [
        {"source": source, "readingHour": hour(first + index), "humidity": str(value), "readingType": kind, "dataTime": data_time}
        for index, value in enumerate(humidities)
    ]


def detect(readings, settings=None):
    context = dict(CONTEXT, settings=SETTINGS if settings is None else settings)
    return storm_warning.detect({}, context, readings)


class ComingPeriodsTest(unittest.TestCase):
    def test_a_coming_run_of_the_shortest_length_is_one_candidate_with_the_six_fields(self):
        found = detect(rows(5, [90] * 5 + [93.5] + [91] * 6))
        self.assertEqual(
            found,
            [{"subject": "weather-source_20261211T1700Z", "source": "weather-source", "start": hour(5), "hours": 12, "highest": Decimal("93.5"), "dataTime": NOW}],
        )
        self.assertEqual(set(found[0]), SIX)
        self.assertIsInstance(found[0]["hours"], int)
        self.assertEqual(len(found[0]["start"]), 20)
        self.assertEqual(len(found[0]["dataTime"]), 20)

    def test_a_run_one_hour_short_is_no_candidate(self):
        self.assertEqual(detect(rows(5, [95] * 11)), [])

    def test_two_runs_are_two_candidates_in_start_order_with_distinct_subjects(self):
        found = detect(rows(30, [91] * 12) + rows(2, [92] * 12))
        self.assertEqual([item["start"] for item in found], [hour(2), hour(30)])
        self.assertEqual(len({item["subject"] for item in found}), 2)

    def test_a_run_that_starts_beyond_the_look_ahead_is_no_candidate(self):
        self.assertEqual(detect(rows(49, [95] * 12)), [])
        self.assertEqual(len(detect(rows(48, [95] * 12))), 1)


class UnderWayTest(unittest.TestCase):
    """The rule for a humid period under way (the module's description): the hours already past count."""

    def test_nine_past_hours_and_three_coming_give_one_candidate_with_the_whole_run(self):
        found = detect(rows(-9, [95] * 12))
        self.assertEqual(len(found), 1)
        self.assertEqual(found[0]["start"], hour(-9))
        self.assertEqual(found[0]["hours"], 12)
        self.assertEqual(found[0]["subject"], "weather-source_20261211T0300Z")

    def test_eight_past_hours_and_three_coming_are_too_short_in_all(self):
        self.assertEqual(detect(rows(-8, [95] * 11)), [])

    def test_hours_before_the_stored_forecast_do_not_count(self):
        """Nine held hours before now and two to come: 11 known hours, whatever ran before the first stored hour."""
        self.assertEqual(detect(rows(-9, [95] * 11)), [])

    def test_a_run_that_has_ended_is_no_candidate(self):
        self.assertEqual(detect(rows(-14, [95] * 14)), [])


class UnderWayAcrossFetchesTest(unittest.TestCase):
    """DW-247: a period under way keeps its start when a later fetch starts after it, because the earlier fetches hold its hours."""

    EARLY = hour(-8)

    def test_a_later_fetch_that_starts_after_the_periods_start_keeps_its_start_subject_and_length(self):
        first = rows(-10, [95] * 13, data_time=self.EARLY)
        second = rows(-6, [95] * 10)
        alone = detect(first)
        found = detect(first + second)
        self.assertEqual([item["start"] for item in alone], [hour(-10)])
        self.assertEqual([item["start"] for item in found], [hour(-10)])
        self.assertEqual(found[0]["subject"], alone[0]["subject"])
        self.assertEqual(found[0]["subject"], "weather-source_20261211T0200Z")
        self.assertEqual(found[0]["hours"], 14)
        self.assertEqual(found[0]["dataTime"], NOW)
        self.assertEqual(detect(second + first), found)

    def test_the_later_fetch_alone_is_too_short(self):
        self.assertEqual(detect(rows(-6, [95] * 10)), [])

    def test_the_newest_earlier_fetch_gives_an_hour_that_two_earlier_fetches_hold(self):
        oldest = rows(-10, [50] * 4, data_time=hour(-9))
        earlier = rows(-10, [95] * 4, data_time=self.EARLY)
        found = detect(oldest + earlier + rows(-6, [95] * 10))
        self.assertEqual([(item["start"], item["hours"]) for item in found], [(hour(-10), 14)])

    def test_an_hour_the_newest_fetch_holds_or_one_after_its_data_time_is_not_taken_from_an_earlier_fetch(self):
        kept = detect(rows(-10, [95] * 13, data_time=self.EARLY) + rows(-6, [50] * 10))
        self.assertEqual([(item["start"], item["hours"], item["dataTime"]) for item in kept], [(hour(-10), 13, self.EARLY)])
        older = rows(-6, [95] * 12, data_time=self.EARLY)
        found = detect(older + rows(6, [95] * 12))
        self.assertEqual([(item["start"], item["hours"], item["dataTime"]) for item in found], [(hour(-6), 12, self.EARLY), (hour(6), 12, NOW)])


def fetch(offset, first, humidities, **kwargs):
    """The rows of the fetch made offset hours after NOW, whose first hour is first hours after NOW."""
    at = (START + timedelta(hours=offset)).strftime("%Y-%m-%dT%H:00:00Z")
    return rows(first, humidities, data_time=at, **kwargs)


class TwoFetchesTest(unittest.TestCase):
    """U-110, DW-389: a period leaves only when two good fetches in a row no longer hold it. S is 13 hours that start 2 hours
    after fetch A's time; A, B, C and D are an hour apart, and the hours are 95% unless stated."""

    S = (2, [95] * 13)

    def a(self):
        return fetch(0, *self.S)

    def results(self, readings):
        return [(item["start"], item["hours"], item["dataTime"]) for item in detect(readings)]

    def test_a_dip_in_the_second_fetch_keeps_the_period_and_the_third_that_holds_it_is_the_same_subject(self):
        dip = fetch(1, 1, [50] + [95] * 3 + [89] + [95] * 11)
        self.assertEqual(self.results(self.a() + dip), [(hour(2), 13, hour(0))])
        self.assertEqual(detect(self.a() + dip), detect(self.a()), "the kept candidate is the first fetch's, so its record is not written")
        third = fetch(2, 2, [95] * 13)
        found = detect(self.a() + dip + third)
        self.assertEqual([(item["subject"], item["dataTime"]) for item in found], [("weather-source_20261211T1400Z", hour(2))])

    def test_a_null_hour_inside_the_period_keeps_it(self):
        gap = fetch(1, 1, [95] * 16)
        del gap[4]
        self.assertEqual(self.results(self.a() + gap), [(hour(2), 13, hour(0))])

    def test_a_fetch_whose_rows_stop_partway_keeps_the_period(self):
        self.assertEqual(self.results(self.a() + fetch(1, 1, [95] * 5)), [(hour(2), 13, hour(0))])

    def test_a_stale_fetch_that_does_not_hold_the_period_keeps_it(self):
        self.assertEqual(self.results(self.a() + fetch(1, -30, [95] * 10)), [(hour(2), 13, hour(0))])

    def test_two_fetches_in_a_row_that_do_not_hold_it_withdraw_it_and_a_later_one_that_holds_it_is_a_candidate_for_the_match(self):
        b = fetch(1, 1, [50] * 15)
        c = fetch(2, 2, [50] * 15)
        self.assertEqual(self.results(self.a() + b), [(hour(2), 13, hour(0))])
        self.assertEqual(self.results(self.a() + b + c), [])
        self.assertEqual(self.results(self.a() + b + c + fetch(3, 2, [95] * 13)), [(hour(2), 13, hour(3))])

    def test_a_failed_attempt_stores_no_row_so_the_fetches_after_it_are_the_next_ones(self):
        a, b = self.a(), fetch(1, 1, [50] * 15)
        self.assertEqual(self.results(a + b), [(hour(2), 13, hour(0))])
        self.assertEqual(self.results(a + b + fetch(3, 3, [50] * 15)), [])

    def test_a_period_that_has_passed_is_not_kept(self):
        self.assertEqual(self.results(self.a() + fetch(15, 15, [50] * 15)), [])
        self.assertEqual(self.results(self.a() + fetch(14, 14, [50] * 15)), [(hour(2), 13, hour(0))])

    def test_a_moved_start_returns_both_periods_each_with_its_own_data_time_and_the_next_fetch_returns_the_new_one(self):
        moved = fetch(1, 1, [50] * 3 + [95] * 13)
        self.assertEqual(self.results(self.a() + moved), [(hour(2), 13, hour(0)), (hour(4), 13, hour(1))])
        self.assertEqual(self.results(self.a() + moved + fetch(2, 2, [50] * 2 + [95] * 13)), [(hour(4), 13, hour(2))])

    def test_a_subject_both_views_return_is_the_newest_views_candidate(self):
        found = detect(self.a() + fetch(1, 2, [95] * 18))
        self.assertEqual([(item["start"], item["hours"], item["highest"], item["dataTime"]) for item in found], [(hour(2), 18, Decimal(95), hour(1))])
        found = detect(self.a() + fetch(1, 2, [96] * 13))
        self.assertEqual([(item["hours"], item["highest"], item["dataTime"]) for item in found], [(13, Decimal(96), hour(1))])

    def test_a_period_beyond_the_previous_fetchs_look_ahead_was_never_raised_and_is_not_kept(self):
        far = fetch(0, 49, [95] * 12)
        self.assertEqual(self.results(far + fetch(2, 49, [50] * 12)), [])
        near = fetch(0, 48, [95] * 12)
        self.assertEqual(self.results(near + fetch(2, 48, [50] * 12)), [(hour(48), 12, hour(0))])

    def test_a_newer_stale_fetch_gives_the_previous_fetchs_view_no_hour_so_the_period_under_way_is_kept_as_it_was(self):
        """QA, Story 20.5: the previous fetch's view takes its earlier hours only from fetches older than itself. A under way
        (hours -9 to +5 at 95%), B (an hour later) holds hours +1 to +3 at 95% and then drops, so at B the period is 13 hours from
        hour -9. C is newer than B but a stale forecast that starts at hour -5 and holds no period: B's view must still read the
        hours before B's time from A, never from C, or B's view would lose the period and the kept period would vanish."""
        a = fetch(0, -9, [95] * 15)
        b = fetch(1, 1, [95] * 3 + [50] * 12)
        c = fetch(2, -5, [50] * 15)
        self.assertEqual(self.results(a + b), [(hour(-9), 13, hour(1))])
        self.assertEqual(self.results(a + b + c), [(hour(-9), 13, hour(1))])

    def test_the_recorded_sample_is_one_fetch_and_is_unchanged(self):
        recorded = [
            {"source": "recorded-sample", "readingHour": hour(-12 + index), "humidity": "95", "readingType": "forecast", "dataTime": "2026-12-11T00:00:00Z"}
            for index in range(12 + 12)
        ]
        found = detect(recorded + self.a())
        self.assertEqual([(item["source"], item["dataTime"]) for item in found], [("recorded-sample", "2026-12-11T00:00:00Z"), ("weather-source", hour(0))])
        self.assertEqual(detect(recorded), [item for item in found if item["source"] == "recorded-sample"])


class SourcesTest(unittest.TestCase):
    def test_each_source_is_worked_against_its_own_now_and_the_candidates_are_sorted_by_source(self):
        """The recorded run starts at the recorded now and has ended by the weather source's now, so it is a candidate only
        when each source is worked against its own now."""
        recorded_now = "2026-12-11T00:00:00Z"
        recorded = [
            {"source": "recorded-sample", "readingHour": hour(-12 + index), "humidity": "95", "readingType": "forecast", "dataTime": recorded_now}
            for index in range(12)
        ]
        found = detect(rows(1, [95] * 12) + recorded)
        self.assertEqual([item["source"] for item in found], ["recorded-sample", "weather-source"])
        self.assertEqual([item["dataTime"] for item in found], [recorded_now, NOW])
        self.assertEqual(found[0]["subject"], "recorded-sample_20261211T0000Z")
        self.assertEqual(found[0]["start"], hour(-12))
        self.assertEqual(found[0]["hours"], 12)
        self.assertEqual(found[1]["subject"], "weather-source_20261211T1300Z")

    def test_only_the_newest_fetch_of_a_source_is_worked_and_the_previous_one_only_keeps_its_period_once(self):
        before = "2026-12-11T06:00:00Z"
        older = rows(5, [95] * 12, data_time=before)
        kept = detect(older + rows(5, [50] * 12))
        self.assertEqual([(item["start"], item["dataTime"]) for item in kept], [(hour(5), before)])
        self.assertEqual(detect(rows(5, [50] * 12) + older), kept)
        newer = detect(older + rows(30, [95] * 12))
        self.assertEqual([(item["start"], item["dataTime"]) for item in newer], [(hour(5), before), (hour(30), NOW)])
        third = "2026-12-11T18:00:00Z"
        self.assertEqual(detect(older + rows(5, [50] * 12) + rows(5, [50] * 12, data_time=third)), [])

    def test_rows_that_are_not_worked_are_skipped_before_anything_is_parsed(self):
        skipped = rows(5, [95] * 12, kind="current") + rows(5, ["abc"] * 12, source="zz-test") + rows(5, [""] * 3, source="zz-boom")
        self.assertEqual(detect(skipped), [])
        found = detect(skipped + rows(5, [95] * 12))
        self.assertEqual([item["source"] for item in found], ["weather-source"])

    def test_a_current_row_of_a_worked_source_does_not_set_now(self):
        newer_current = rows(0, [95], kind="current", data_time="2026-12-11T18:00:00Z")
        found = detect(newer_current + rows(5, [95] * 12))
        self.assertEqual([item["dataTime"] for item in found], [NOW])


class NoReadingsTest(unittest.TestCase):
    def test_no_readings_give_no_warning_and_read_no_setting(self):
        bare = {}
        for readings in (None, [], rows(5, [95] * 12, kind="current"), rows(5, [95] * 12, source="zz-test")):
            with self.subTest(readings=readings):
                self.assertEqual(storm_warning.detect({}, bare, readings), [])
                self.assertEqual(storm_warning.detect({}, {"settings": {}}, readings), [])
                self.assertEqual(storm_warning.detect({}, None, readings), [])


class SettingsTest(unittest.TestCase):
    def test_settings_as_text_give_what_the_engine_gives_for_the_numbers(self):
        readings = rows(5, [Decimal("93.5")] + [90] * 11)
        worked = weather.humid_periods(
            [{"hour": row["readingHour"], "humidity": Decimal(row["humidity"])} for row in readings], NOW, Decimal(90), 12, 48
        )
        found = detect(readings)
        self.assertEqual([(item["start"], item["hours"], item["highest"]) for item in found], [(w["start"], w["hours"], w["highest"]) for w in worked])
        self.assertEqual(len(found), 1)

    def test_a_threshold_with_decimals_is_read_as_a_decimal(self):
        readings = rows(5, [92] * 12)
        self.assertEqual(len(detect(readings, dict(SETTINGS, **{"humidity-threshold": "92"}))), 1)
        self.assertEqual(detect(readings, dict(SETTINGS, **{"humidity-threshold": "92.5"})), [])

    def test_a_missing_or_unparsable_setting_raises_ValueError_naming_its_key(self):
        readings = rows(5, [95] * 12)
        cases = [
            ("humidity-threshold", None), ("humidity-threshold", "x"), ("humidity-threshold", "NaN"), ("humidity-threshold", "Infinity"),
            ("shortest-humid-period", None), ("shortest-humid-period", "x"), ("shortest-humid-period", "-1"), ("shortest-humid-period", "12.5"),
            ("storm-look-ahead", None), ("storm-look-ahead", ""), ("storm-look-ahead", "-1"), ("storm-look-ahead", "12.5"),
        ]
        for key, text in cases:
            with self.subTest(key=key, text=text):
                settings = dict(SETTINGS)
                if text is None:
                    del settings[key]
                else:
                    settings[key] = text
                with self.assertRaises(ValueError) as caught:
                    detect(readings, settings)
                self.assertIn(key, str(caught.exception))

    def test_a_zero_look_ahead_and_a_zero_shortest_period_are_settings(self):
        readings = rows(0, [95] * 3)
        found = detect(readings, dict(SETTINGS, **{"shortest-humid-period": "0", "storm-look-ahead": "0"}))
        self.assertEqual(len(found), 1)

    def test_a_bad_reading_raises_ValueError_naming_the_source_and_the_hour(self):
        for text in ("", "abc", "NaN", "Infinity"):
            with self.subTest(text=text):
                readings = rows(5, [95] * 12)
                readings[3]["humidity"] = text
                with self.assertRaises(ValueError) as caught:
                    detect(readings)
                self.assertIn("weather-source", str(caught.exception))
                self.assertIn(hour(8), str(caught.exception))


class ScanTest(unittest.TestCase):
    def test_the_scan_of_step_one_lists_the_plug_in_with_no_plan_and_no_figures(self):
        listed = plugins.scan(["1"])
        self.assertIn({"group": "warnings", "id": "storm-warning", "step": "1"}, listed)
        module = importlib.import_module("ocudocket.warnings.storm_warning")
        self.assertEqual((module.STEP, module.KIND), ("1", "storm-warning"))
        self.assertTrue(callable(module.detect))
        self.assertFalse(hasattr(module, "plan"))
        self.assertFalse(hasattr(module, "figures"))

    def test_the_plug_in_is_off_while_step_one_is_off(self):
        self.assertNotIn("storm-warning", [item["id"] for item in plugins.scan(["0"])])

    def test_the_uid_and_the_highest_humidity_as_a_decimal_string_through_the_scan(self):
        listed = [{"group": "warnings", "id": "storm-warning", "step": "1"}]
        found = plugins.detect(listed, {}, CONTEXT, rows(5, [90] * 5 + [93.5] + [91] * 6))
        self.assertEqual(len(found), 1)
        self.assertEqual(found[0]["uid"], "storm-warning__weather-source_20261211T1700Z")
        self.assertEqual(len(found[0]["uid"]), 44)
        self.assertEqual(found[0]["fields"]["highest"], "93.5")
        self.assertEqual(set(found[0]["fields"]), SIX - {"subject"})

    def test_a_bad_setting_or_reading_is_a_plug_in_error_naming_the_module(self):
        listed = [{"group": "warnings", "id": "storm-warning", "step": "1"}]
        bad_setting = dict(CONTEXT, settings=dict(SETTINGS, **{"shortest-humid-period": "12.5"}))
        with self.assertRaises(plugins.PluginError) as caught:
            plugins.detect(listed, {}, bad_setting, rows(5, [95] * 12))
        self.assertIn("ocudocket.warnings.storm_warning", str(caught.exception))
        self.assertIn("shortest-humid-period", str(caught.exception))
        readings = rows(5, [95] * 12)
        readings[0]["humidity"] = ""
        with self.assertRaises(plugins.PluginError) as caught:
            plugins.detect(listed, {}, CONTEXT, readings)
        self.assertIn("ocudocket.warnings.storm_warning", str(caught.exception))

    def test_the_foreign_source_with_an_unparsable_humidity_never_breaks_the_scan(self):
        listed = [{"group": "warnings", "id": "storm-warning", "step": "1"}]
        self.assertEqual(plugins.detect(listed, {}, CONTEXT, rows(5, ["abc"] * 12, source="zz-boom")), [])


class SoftGoodsHookTest(ProbePackages):
    """The hook finds the one engine module whose STEP is soft-goods, without importing the others. The probe package stands for
    the engine package: the modules are written at its top, and its group packages are skipped as packages."""

    def hook(self, steps):
        return storm_warning.soft_goods({"T": []}, {"asOf": "2026-12-11"}, steps, self.package)

    def test_the_real_engine_package_holds_no_soft_goods_module_in_step_one(self):
        """With step 1's engine package, the hook gives no block, whatever steps are on. The soft-goods step (AD-28) adds its
        engine module and edits no step 1 file, so where that module exists this test leaves the block to that step's tests."""
        self.assertIsNone(storm_warning.soft_goods({}, {}, ["0", "1"]))
        if storm_warning._soft_goods_module(storm_warning.ENGINE) is not None:
            self.skipTest("the engine package holds the soft-goods step's module, so this is no longer step 1's engine package")
        self.assertIsNone(storm_warning.soft_goods({}, {}, ALL_STEPS))

    def test_a_probe_engine_module_of_step_soft_goods_gives_its_result_only_while_the_step_is_on(self):
        self.write(None, "goods", 'STEP = "soft-goods"\n\n\ndef soft_goods(tables, context):\n    return {"asOf": context["asOf"], "tables": sorted(tables)}\n')
        self.write(None, "figures", 'STEP = "1"\nraise RuntimeError("imported while its step is not soft-goods")\n')
        self.write(None, "plain", 'raise RuntimeError("a module with no STEP is never imported")\n')
        self.assertEqual(self.hook(["0", "1", "soft-goods"]), {"asOf": "2026-12-11", "tables": ["T"]})
        self.assertIsNone(self.hook(["0", "1"]))
        self.assertIsNone(self.hook([]))

    def test_two_modules_of_step_soft_goods_find_none(self):
        for name in ("one", "two"):
            self.write(None, name, 'STEP = "soft-goods"\n\n\ndef soft_goods(tables, context):\n    return {"module": "%s"}\n' % name)
        self.assertIsNone(self.hook(["soft-goods"]))

    def test_detect_never_calls_the_hook(self):
        with mock.patch.object(storm_warning, "soft_goods", side_effect=AssertionError("detect called the hook")) as hook:
            found = detect(rows(5, [95] * 12))
        self.assertEqual(len(found), 1)
        hook.assert_not_called()


if __name__ == "__main__":
    unittest.main()
