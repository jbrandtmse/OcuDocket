"""Tier 1: the live weather feed (ocudocket_io.weather_feed) over a fake transport and fixture answers built here, shaped as the
National Weather Service serves them. Nothing here asks the network, reads a clock or needs the requests package: the one test of
the real transport puts a fake requests module in its place."""
import json
import os
import subprocess
import sys
import types
import unittest
from decimal import Decimal
from unittest import mock

from ocudocket_io import weather, weather_feed
from tests.test_weather import forecast, observation

BASE = "https://example.invalid"
FETCH = "2026-12-11T12:17:38Z"
PAUSE = 5
GRID = "/gridpoints/CTP/109,38"
STATIONS = GRID + "/stations"
PYTHON = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def stations(*names):
    return json.dumps({"features": [{"properties": {"stationIdentifier": name}} for name in names]})


def latest(name):
    return "/stations/%s/observations/latest" % name


def long_forecast():
    return forecast([("2026-12-11T05:00:00+00:00", "P5D", 96)])


class Fake:
    """A transport that answers each path from a list: a text is a 200 answer and an exception class or instance is raised. The
    list of a path is used in order, and its last entry repeats."""

    def __init__(self, answers):
        self.answers = {path: list(items) for path, items in answers.items()}
        self.asked = []
        self.slept = []

    def get(self, url):
        self.asked.append(url)
        path = url[len(BASE):]
        items = self.answers[path]
        item = items.pop(0) if len(items) > 1 else items[0]
        if isinstance(item, BaseException) or (isinstance(item, type) and issubclass(item, BaseException)):
            raise item
        return item

    def count(self, path):
        return self.asked.count(BASE + path)

    def run(self, base=BASE, data_time=FETCH):
        return weather_feed.attempt(base, data_time, self.get, PAUSE, self.slept.append)


def good_answers(**changes):
    answers = {GRID: [long_forecast()], STATIONS: [stations("KCXY", "KMDT")], latest("KCXY"): [observation()]}
    answers.update(changes)
    return answers


class GoodTest(unittest.TestCase):
    def test_good_rows_hold_the_current_reading_first_the_fetch_time_and_hours_up_to_72_after_it(self):
        fake = Fake(good_answers())
        result = fake.run()
        self.assertEqual(result["outcome"], "good")
        self.assertEqual(result["detail"], "")
        rows = result["rows"]
        self.assertEqual(rows[0]["readingType"], "current")
        self.assertEqual(rows[0]["uid"], "weather-source-current-20261211T1125Z")
        self.assertEqual({row["source"] for row in rows}, {"weather-source"})
        self.assertEqual({row["dataTime"] for row in rows}, {FETCH})
        self.assertEqual(rows[1]["readingHour"], "2026-12-11T05:00:00Z")
        self.assertEqual(rows[-1]["readingHour"], "2026-12-14T12:00:00Z")
        self.assertEqual(rows[1]["uid"], "weather-source-20261211T121738Z-20261211T0500Z")
        self.assertEqual(rows[-1]["uid"], "weather-source-20261211T121738Z-20261214T1200Z")
        self.assertTrue(all(len(row["uid"]) <= 50 for row in rows))
        self.assertEqual(len({row["uid"] for row in rows}), len(rows))
        self.assertEqual(fake.slept, [])

    def test_the_requests_are_asked_in_order_once_each(self):
        fake = Fake(good_answers())
        result = fake.run(BASE + "/")
        self.assertEqual(result["requests"], [BASE + GRID, BASE + STATIONS, BASE + latest("KCXY")])
        self.assertEqual(fake.asked, result["requests"])

    def test_the_hours_before_the_fetch_are_kept(self):
        rows = Fake(good_answers()).run()["rows"]
        self.assertTrue(any(row["readingHour"] < FETCH for row in rows if row["readingType"] == "forecast"))

    def test_the_result_is_plain_data_but_for_the_humidity_decimals(self):
        result = Fake(good_answers()).run()
        self.assertEqual(sorted(result), ["detail", "outcome", "requests", "rows"])
        for row in result["rows"]:
            self.assertIsInstance(row["humidity"], Decimal)
        plain = {**result, "rows": [{key: value for key, value in row.items() if key != "humidity"} for row in result["rows"]]}
        self.assertEqual(json.loads(json.dumps(plain)), plain)


class StationsTest(unittest.TestCase):
    def test_the_first_station_without_a_humidity_is_passed_over(self):
        fake = Fake(good_answers(**{STATIONS: [stations("AAA", "KCXY", "KMDT")], latest("AAA"): [observation(None)], latest("KCXY"): [observation()]}))
        result = fake.run()
        self.assertEqual(result["outcome"], "good")
        self.assertEqual(result["rows"][0]["readingType"], "current")
        self.assertEqual([url[len(BASE):] for url in result["requests"]][2:], [latest("AAA"), latest("KCXY")])

    def test_three_stations_without_a_humidity_give_a_good_attempt_with_no_current_row(self):
        names = ("AAA", "BBB", "CCC", "DDD")
        answers = good_answers(**{STATIONS: [stations(*names)]})
        for name in names:
            answers[latest(name)] = [observation(None)]
        fake = Fake(answers)
        result = fake.run()
        self.assertEqual(result["outcome"], "good")
        self.assertEqual(sum(1 for url in result["requests"] if "/observations/" in url), 3)
        self.assertEqual({row["readingType"] for row in result["rows"]}, {"forecast"})

    def test_no_listed_station_gives_a_good_attempt_with_no_current_row(self):
        result = Fake(good_answers(**{STATIONS: [stations()]})).run()
        self.assertEqual(result["outcome"], "good")
        self.assertEqual({row["readingType"] for row in result["rows"]}, {"forecast"})

    def test_a_station_id_that_is_not_ascii_letters_and_digits_or_is_longer_than_16_is_never_asked(self):
        names = ("../x", "K CXY", "K" * 17, "KCX\u00dd", "KCXY")
        result = Fake(good_answers(**{STATIONS: [stations(*names)]})).run()
        self.assertEqual(result["outcome"], "good")
        self.assertEqual([url[len(BASE):] for url in result["requests"]][2:], [latest("KCXY")])

    def test_a_failed_station_request_is_passed_over_and_the_forecast_is_kept(self):
        fake = Fake(good_answers(**{STATIONS: [stations("KCXY")], latest("KCXY"): [weather_feed.NoAnswer("x")]}))
        result = fake.run()
        self.assertEqual(result["outcome"], "good")
        self.assertEqual(result["detail"], "")
        self.assertEqual({row["readingType"] for row in result["rows"]}, {"forecast"})
        self.assertEqual(fake.count(latest("KCXY")), 2)


GOOD_STAMPS = {"S1": "2026-12-11T11:01:00+00:00", "S2": "2026-12-11T11:02:00+00:00", "S3": "2026-12-11T11:03:00+00:00"}
# Each failure kind: (the answers of a failing station, how often it is asked, the sleeps it causes).
FAILURES = {
    "refused 403": ([weather_feed.Refused("403")], 2, 1),
    "refused 429": ([weather_feed.Refused("429")], 2, 1),
    "refused connection": ([weather_feed.Refused("connection refused")], 2, 1),
    "no answer 5xx": ([weather_feed.NoAnswer("503")], 2, 1),
    "no answer timeout": ([weather_feed.NoAnswer("timed out")], 2, 1),
    "unreadable 404": ([weather_feed.Unreadable("404")], 1, 0),
    "unreadable not JSON": (["<html>no</html>"], 1, 0),
    "unreadable bad unit": ([observation(unit="wmoUnit:degC")], 1, 0),
    "unreadable no timestamp": (['{"properties": {"relativeHumidity": {"unitCode": "wmoUnit:percent", "value": 90}}}'], 1, 0),
}


class StationFailureTest(unittest.TestCase):
    """A station that fails is passed over: the next is asked and the forecast already read is kept."""

    def walk(self, states):
        """An attempt over S1, S2, S3 whose answers are states: None (a null humidity), "good", or a failure name."""
        answers = {GRID: [long_forecast()], STATIONS: [stations(*sorted(GOOD_STAMPS))]}
        for name, state in zip(sorted(GOOD_STAMPS), states):
            if state is None:
                answers[latest(name)] = [observation(None, GOOD_STAMPS[name])]
            elif state == "good":
                answers[latest(name)] = [observation(90.5, GOOD_STAMPS[name])]
            else:
                answers[latest(name)] = list(FAILURES[state][0])
        fake = Fake(answers)
        return fake, fake.run()

    def check_kept(self, result):
        self.assertEqual(result["outcome"], "good")
        self.assertEqual(result["detail"], "")
        forecast_rows = [row for row in result["rows"] if row["readingType"] == "forecast"]
        self.assertGreater(len(forecast_rows), 0)
        return [row for row in result["rows"] if row["readingType"] == "current"]

    def test_a_failure_at_station_1_gives_the_current_row_of_station_2(self):
        for name, (_, asked, sleeps) in FAILURES.items():
            with self.subTest(name):
                fake, result = self.walk([name, "good", "good"])
                current = self.check_kept(result)
                self.assertEqual([row["uid"] for row in current], ["weather-source-current-20261211T1102Z"])
                self.assertEqual(fake.count(latest("S1")), asked)
                self.assertEqual(fake.count(latest("S2")), 1)
                self.assertEqual(fake.count(latest("S3")), 0)
                self.assertEqual(fake.slept, [PAUSE] * sleeps)
                order = [url[len(BASE):] for url in result["requests"]][2:]
                self.assertEqual(order, [latest("S1")] * asked + [latest("S2")])

    def test_a_failure_at_station_2_after_a_null_humidity_gives_the_current_row_of_station_3(self):
        for name, (_, asked, _) in FAILURES.items():
            with self.subTest(name):
                fake, result = self.walk([None, name, "good"])
                current = self.check_kept(result)
                self.assertEqual([row["uid"] for row in current], ["weather-source-current-20261211T1103Z"])
                self.assertEqual((fake.count(latest("S1")), fake.count(latest("S2")), fake.count(latest("S3"))), (1, asked, 1))

    def test_a_failure_at_station_3_after_two_null_humidities_gives_no_current_row_and_a_good_attempt(self):
        for name, (_, asked, _) in FAILURES.items():
            with self.subTest(name):
                fake, result = self.walk([None, None, name])
                self.assertEqual(self.check_kept(result), [])
                self.assertEqual(fake.count(latest("S3")), asked)

    def test_a_mixed_walk_takes_the_first_readable_humidity(self):
        fake, result = self.walk([None, "refused 403", "good"])
        current = self.check_kept(result)
        self.assertEqual([row["uid"] for row in current], ["weather-source-current-20261211T1103Z"])
        self.assertEqual([url[len(BASE):] for url in result["requests"]][2:], [latest("S1"), latest("S2"), latest("S2"), latest("S3")])

    def test_a_failed_station_after_a_good_one_is_never_asked(self):
        fake, result = self.walk(["good", "refused 403", "no answer 5xx"])
        self.assertEqual([row["uid"] for row in self.check_kept(result)], ["weather-source-current-20261211T1101Z"])
        self.assertEqual((fake.count(latest("S2")), fake.count(latest("S3"))), (0, 0))

    def test_every_station_failing_gives_a_good_attempt_with_forecast_rows_only(self):
        fake, result = self.walk(["refused 429", "no answer timeout", "unreadable 404"])
        self.assertEqual(self.check_kept(result), [])
        self.assertEqual((fake.count(latest("S1")), fake.count(latest("S2")), fake.count(latest("S3"))), (2, 2, 1))

    def test_a_failing_station_after_a_failing_one_after_a_null_one(self):
        fake, result = self.walk(["unreadable bad unit", "unreadable not JSON", None])
        self.assertEqual(self.check_kept(result), [])
        self.assertEqual((fake.count(latest("S1")), fake.count(latest("S2")), fake.count(latest("S3"))), (1, 1, 1))

    def test_the_station_list_request_still_ends_the_attempt_when_it_fails(self):
        fake = Fake(good_answers(**{STATIONS: [weather_feed.Refused("403")]}))
        result = fake.run()
        self.assertEqual(result["outcome"], "refused-connection")
        self.assertEqual(result["rows"], [])


class RetryTest(unittest.TestCase):
    def check(self, error, outcome, tries):
        fake = Fake(good_answers(**{GRID: [error]}))
        result = fake.run()
        self.assertEqual(result["outcome"], outcome)
        self.assertEqual(result["rows"], [])
        self.assertEqual(fake.count(GRID), tries)
        self.assertEqual(fake.count(STATIONS), 0)
        self.assertEqual(fake.slept, [PAUSE] * (tries - 1))
        self.assertNotEqual(result["detail"], "")

    def test_no_answer_twice_is_no_answer_and_the_request_is_asked_twice(self):
        self.check(weather_feed.NoAnswer("timed out"), "no-answer", 2)

    def test_a_refusal_twice_is_refused_connection_and_the_request_is_asked_twice(self):
        self.check(weather_feed.Refused("refused"), "refused-connection", 2)

    def test_an_unreadable_answer_is_asked_once_and_not_tried_again(self):
        self.check(weather_feed.Unreadable("404"), "unreadable-answer", 1)

    def test_a_503_then_a_200_is_good_and_the_request_is_asked_twice(self):
        fake = Fake(good_answers(**{GRID: [weather_feed.NoAnswer("503"), long_forecast()]}))
        result = fake.run()
        self.assertEqual(result["outcome"], "good")
        self.assertEqual(fake.count(GRID), 2)
        self.assertEqual(fake.slept, [PAUSE])

    def test_a_refusal_then_a_200_is_good(self):
        fake = Fake(good_answers(**{GRID: [weather_feed.Refused("429"), long_forecast()]}))
        self.assertEqual(fake.run()["outcome"], "good")
        self.assertEqual(fake.count(GRID), 2)

    def test_the_stations_request_is_retried_the_same_way(self):
        fake = Fake(good_answers(**{STATIONS: [weather_feed.Refused("403")]}))
        result = fake.run()
        self.assertEqual(result["outcome"], "refused-connection")
        self.assertEqual((fake.count(GRID), fake.count(STATIONS)), (1, 2))

    def test_the_pause_is_the_one_given(self):
        fake = Fake(good_answers(**{GRID: [weather_feed.NoAnswer("x")]}))
        weather_feed.attempt(BASE, FETCH, fake.get, 0, fake.slept.append)
        self.assertEqual(fake.slept, [0])


class UnreadableTest(unittest.TestCase):
    def check(self, **changes):
        fake = Fake(good_answers(**changes))
        result = fake.run()
        self.assertEqual(result["outcome"], "unreadable-answer")
        self.assertEqual(result["rows"], [])
        self.assertEqual(fake.slept, [])
        return fake

    def test_a_forecast_that_is_not_json(self):
        fake = self.check(**{GRID: ["<html>no</html>"]})
        self.assertEqual(fake.count(GRID), 1)
        self.assertEqual(fake.count(STATIONS), 0)

    def test_a_forecast_the_reader_refuses(self):
        fake = self.check(**{GRID: [forecast([("2026-12-11T05:00:00+00:00", "PT3H", 96)], uom="wmoUnit:degC")]})
        self.assertEqual(fake.count(GRID), 1)
        self.assertEqual(fake.count(STATIONS), 0)

    def test_a_station_list_that_is_not_json_or_holds_no_features(self):
        self.check(**{STATIONS: ["no"]})
        self.check(**{STATIONS: ["{}"]})

    def test_a_forecast_that_holds_no_hour_with_a_humidity(self):
        for empty in (forecast([]), forecast([("2026-12-11T05:00:00+00:00", "PT3H", None)])):
            fake = self.check(**{GRID: [empty]})
            self.assertEqual(fake.count(GRID), 1)
            self.assertEqual(fake.count(STATIONS), 0)

    def test_an_observation_the_reader_refuses_is_passed_over_not_unreadable(self):
        fake = Fake(good_answers(**{latest("KCXY"): [observation(unit="wmoUnit:degC")], latest("KMDT"): [observation()]}))
        result = fake.run()
        self.assertEqual(result["outcome"], "good")
        self.assertEqual(result["rows"][0]["readingType"], "current")
        self.assertEqual(fake.count(latest("KCXY")), 1)

    def test_an_error_of_the_reader_never_raises_past_the_attempt(self):
        with mock.patch.object(weather, "records", side_effect=ValueError("bad")):
            result = Fake(good_answers()).run()
        self.assertEqual(result["outcome"], "unreadable-answer")
        self.assertIn("bad", result["detail"])


class NeverRaisesTest(unittest.TestCase):
    def test_an_unexpected_transport_error_is_no_answer(self):
        fake = Fake(good_answers(**{GRID: [RuntimeError("boom")]}))
        result = fake.run()
        self.assertEqual(result["outcome"], "no-answer")
        self.assertIn("boom", result["detail"])
        self.assertEqual(fake.count(GRID), 1)

    def test_an_unexpected_error_of_the_sleep_is_no_answer(self):
        fake = Fake(good_answers(**{GRID: [weather_feed.NoAnswer("x")]}))

        def broken(_seconds):
            raise OSError("no sleep")

        result = weather_feed.attempt(BASE, FETCH, fake.get, PAUSE, broken)
        self.assertEqual(result["outcome"], "no-answer")

    def test_an_unexpected_error_at_a_station_is_not_passed_over(self):
        fake = Fake(good_answers(**{latest("KCXY"): [RuntimeError("boom")]}))
        result = fake.run()
        self.assertEqual((result["outcome"], result["rows"]), ("no-answer", []))
        self.assertIn("boom", result["detail"])
        self.assertEqual((fake.count(latest("KCXY")), fake.count(latest("KMDT"))), (1, 0))

    def test_an_unexpected_error_of_the_sleep_at_a_station_is_not_passed_over(self):
        fake = Fake(good_answers(**{latest("KCXY"): [weather_feed.NoAnswer("x")]}))

        def broken(_seconds):
            raise OSError("no sleep")

        result = weather_feed.attempt(BASE, FETCH, fake.get, PAUSE, broken)
        self.assertEqual((result["outcome"], result["rows"]), ("no-answer", []))
        self.assertEqual(fake.count(latest("KMDT")), 0)

    def test_a_fetch_time_that_is_not_an_instant_is_unreadable_not_a_raise(self):
        result = Fake(good_answers()).run(data_time="yesterday")
        self.assertEqual(result["outcome"], "unreadable-answer")


class ImportTest(unittest.TestCase):
    def test_the_module_imports_with_no_requests_installed(self):
        code = "import sys; sys.modules['requests'] = None; sys.path.insert(0, %r); import ocudocket_io.weather_feed" % PYTHON
        done = subprocess.run([sys.executable, "-I", "-B", "-c", code], capture_output=True, text=True)
        self.assertEqual(done.returncode, 0, done.stderr)

    def test_fetch_with_no_requests_is_a_no_answer_attempt(self):
        with mock.patch.dict(sys.modules, {"requests": None}):
            result = weather_feed.fetch(BASE, FETCH, 1, 0)
        self.assertEqual(result["outcome"], "no-answer")
        self.assertIn("requests", result["detail"])

    def test_the_user_agent_names_the_application_and_no_person(self):
        self.assertEqual(weather_feed.USER_AGENT, "OcuDocket (weather feed)")
        self.assertNotIn("@", weather_feed.USER_AGENT)


class FakeRequests:
    """A stand-in for the requests package: get() answers what was set, or raises it."""

    class exceptions:
        class RequestException(OSError):
            pass

        class ConnectionError(RequestException):
            pass

        class Timeout(RequestException):
            pass

    def __init__(self, status=200, body=b"{}", error=None, chunks=None):
        self.status, self.body, self.error, self.chunks = status, body, error, chunks
        self.calls = []

    def get(self, url, headers=None, timeout=None, stream=None):
        self.calls.append((url, headers, timeout, stream))
        if self.error is not None:
            raise self.error
        owner = self

        class Answer:
            status_code = owner.status

            def __enter__(self):
                return self

            def __exit__(self, *exc):
                return False

            def iter_content(self, size):
                return iter(owner.chunks if owner.chunks is not None else [owner.body])

        return Answer()

    def module(self):
        found = types.ModuleType("requests")
        found.get = self.get
        found.exceptions = self.exceptions
        return found


class RequestsTransportTest(unittest.TestCase):
    """requests_get maps the package's answers and errors to the module's own, over a fake requests module."""

    def ask(self, fake):
        with mock.patch.dict(sys.modules, {"requests": fake.module()}):
            return weather_feed.requests_get(7)("https://example.invalid/x")

    def test_a_200_answers_its_text_with_the_user_agent_the_accept_and_the_timeout(self):
        fake = FakeRequests(body="caf\u00e9".encode("utf-8"))
        self.assertEqual(self.ask(fake), "caf\u00e9")
        url, headers, timeout, _stream = fake.calls[0]
        self.assertEqual(headers, {"User-Agent": "OcuDocket (weather feed)", "Accept": "application/geo+json"})
        self.assertEqual((url, timeout), ("https://example.invalid/x", 7))

    def test_each_status_maps_to_its_error(self):
        for status, error in ((403, weather_feed.Refused), (429, weather_feed.Refused), (500, weather_feed.NoAnswer), (503, weather_feed.NoAnswer), (599, weather_feed.NoAnswer), (404, weather_feed.Unreadable), (301, weather_feed.Unreadable), (204, weather_feed.Unreadable)):
            with self.subTest(status=status):
                with self.assertRaises(error):
                    self.ask(FakeRequests(status=status))

    def test_a_timeout_and_a_reset_are_no_answer_and_say_what_failed(self):
        exceptions = FakeRequests.exceptions
        cases = ((exceptions.Timeout("slow"), "(Timeout: slow)"), (exceptions.ConnectionError(ConnectionResetError("reset")), "(ConnectionError: reset)"), (exceptions.RequestException("cut short"), "(RequestException: cut short)"))
        for error, text in cases:
            with self.subTest(error=error):
                with self.assertRaises(weather_feed.NoAnswer) as caught:
                    self.ask(FakeRequests(error=error))
                self.assertIn(text, str(caught.exception))

    def test_a_refused_connection_is_refused_however_deep_it_is_wrapped(self):
        exceptions = FakeRequests.exceptions
        inner = ConnectionRefusedError(111, "Connection refused")
        wrapped = exceptions.ConnectionError(exceptions.RequestException(inner))
        chained = exceptions.ConnectionError("failed")
        chained.__context__ = inner
        for error in (inner, wrapped, chained):
            with self.subTest(error=error):
                with self.assertRaises(weather_feed.Refused):
                    self.ask(FakeRequests(error=error))

    def test_a_body_that_is_not_utf8_or_is_too_large_is_unreadable(self):
        with self.assertRaises(weather_feed.Unreadable):
            self.ask(FakeRequests(body=b"\xff\xfe"))
        with mock.patch.object(weather_feed, "LIMIT", 10):
            with self.assertRaises(weather_feed.Unreadable):
                self.ask(FakeRequests(chunks=[b"123456", b"789012"]))


if __name__ == "__main__":
    unittest.main()
