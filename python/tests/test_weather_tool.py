"""Tier 1: the weather recording tool (ci/weather.py) run as a real command against a loopback stand-in for the service on
127.0.0.1 (plain http, no network). The stand-in records each request's path and headers. Fixture answers are built relative to the
hour of the tool's own recordedAt, which a first probe of a dry forecast prints (the tool's one clock read; this test reads no
clock), so the humid run lies well inside the look-ahead; the written recordedAt is read back to compare the files with
ocudocket_io.weather.recording. Nothing here asks the real service."""
import http.server
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import unittest
from datetime import datetime, timedelta, timezone
from decimal import Decimal

from ocudocket_io import weather
from tests.test_weather import forecast, observation

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TOOL = os.path.join(REPO, "ci", "weather.py")
OPS = os.path.join("src", "OcuDocket", "Ops")
SETTING_FILES = ("HumidityThresholdSetting.cls", "ShortestHumidPeriodSetting.cls", "StormLookAheadSetting.cls")
POINTS = "/points/40.2641,-76.7954"
GRIDPOINT = "/gridpoints/CTP/109,38"
STATIONS = GRIDPOINT + "/stations"
POINTS_ANSWER = '{"properties": {"gridId": "CTP", "gridX": 109, "gridY": 38}}'


def slurp(path, mode="r"):
    with open(path, mode) as handle:
        return handle.read()


def spit(path, text):
    with open(path, "w") as handle:
        handle.write(text)


def stations_answer(*names):
    return json.dumps({"features": [{"properties": {"stationIdentifier": name}} for name in names]})


def hour_of(base, offset):
    """The UTC hour that many hours from the base hour, as the service writes a start."""
    return (base + timedelta(hours=offset)).strftime("%Y-%m-%dT%H:00:00+00:00")


class ToolTest(unittest.TestCase):
    def setUp(self):
        self.hits = []
        self.routes = {}
        hits, routes = self.hits, self.routes

        class Handler(http.server.BaseHTTPRequestHandler):
            def do_GET(self):
                hits.append((self.path, dict(self.headers)))
                answers = routes.get(self.path)
                if not answers:
                    code, body = 404, b"missing"
                else:
                    seen = sum(1 for path, _ in hits if path == self.path)
                    code, body, *declared = answers[min(seen, len(answers)) - 1]
                self.send_response(code)
                self.send_header("Content-Length", str(declared[0] if declared else len(body)))
                self.end_headers()
                self.wfile.write(body)

            def log_message(self, *args):
                pass

        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.base = "http://127.0.0.1:%d" % self.server.server_address[1]
        thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        thread.start()
        self.addCleanup(thread.join, 5)
        self.addCleanup(self.server.server_close)
        self.addCleanup(self.server.shutdown)
        self.root = tempfile.mkdtemp(prefix="ocd-weather-tool-")
        self.addCleanup(shutil.rmtree, self.root, ignore_errors=True)
        os.makedirs(os.path.join(self.root, OPS))
        for name in SETTING_FILES:
            shutil.copy(os.path.join(REPO, OPS, name), os.path.join(self.root, OPS, name))
        self.environment = {key: value for key, value in os.environ.items() if key != "OCUDOCKET_DEMO"}
        self.environment.update({"no_proxy": "*", "NO_PROXY": "*", "http_proxy": "", "HTTP_PROXY": "", "https_proxy": "", "HTTPS_PROXY": ""})
        self.base_hour = self.tool_hour()

    def tool_hour(self):
        """The UTC hour of the tool's recordedAt, from a probe of a dry forecast; the stand-in's routes and hits are cleared after."""
        self.serve(forecast([("2026-01-01T00:00:00+00:00", "PT1H", 80)]))
        done = self.run_tool("probe")
        found = re.search(r"^recordedAt: (\d{4}-\d{2}-\d{2}T\d{2}):\d{2}:\d{2}Z$", done.stdout, re.M)
        self.assertIsNotNone(found, done.stderr + done.stdout)
        self.routes.clear()
        del self.hits[:]
        return datetime.strptime(found.group(1), "%Y-%m-%dT%H").replace(tzinfo=timezone.utc)

    def hour(self, offset):
        """The UTC hour that many hours from this test's base hour."""
        return hour_of(self.base_hour, offset)

    def run_of(self, hours, offset=3, value=96, peak=None):
        """A forecast of dry hours with one run of the given length starting offset hours after the base hour."""
        intervals = [(self.hour(-6), "PT%dH" % (6 + offset), 80)]
        if peak is None:
            intervals.append((self.hour(offset), "PT%dH" % hours, value))
        else:
            intervals += [(self.hour(offset), "PT%dH" % (hours - 1), value), (self.hour(offset + hours - 1), "PT1H", peak)]
        intervals.append((self.hour(offset + hours), "PT30H", 80))
        return forecast(intervals)

    def two_runs(self):
        return forecast([(self.hour(-6), "PT9H", 80), (self.hour(3), "PT12H", 95), (self.hour(15), "PT3H", 80), (self.hour(18), "PT12H", 92), (self.hour(30), "PT10H", 80)])

    def serve(self, forecast_text, stations=("KCXY",), humidity=None, observations=None):
        """Answers for the four paths: one forecast, the stations, and each station's latest observation."""
        self.routes[POINTS] = [(200, POINTS_ANSWER.encode())]
        self.routes[GRIDPOINT] = [(200, forecast_text.encode())]
        self.routes[STATIONS] = [(200, stations_answer(*stations).encode())]
        for index, name in enumerate(stations):
            text = (observations or {}).get(name) or observation(93.553471551667 if humidity is None else humidity)
            self.routes["/stations/%s/observations/latest" % name] = [(200, text.encode())]

    def run_tool(self, command, extra=(), base=None, environment=None):
        arguments = [sys.executable, "-I", "-B", TOOL, command, "--base", base or self.base, "--root", self.root, *extra]
        return subprocess.run(arguments, capture_output=True, text=True, env=environment or self.environment, timeout=120)

    def listing(self):
        found = []
        for folder, names, files in os.walk(self.root):
            found += [os.path.join(folder, name) for name in names + files]
        return sorted(found)

    def written(self):
        return {name: slurp(os.path.join(self.root, "data", name), "rb") for name in sorted(os.listdir(os.path.join(self.root, "data")))}

    def settings(self):
        return {"humidity-threshold": "90", "shortest-humid-period": "12", "storm-look-ahead": "48"}


class ProbeTest(ToolTest):
    def test_one_period_is_printed_and_nothing_is_written(self):
        self.serve(self.run_of(12, peak=97))
        before = self.listing()
        done = self.run_tool("probe")
        self.assertEqual(done.returncode, 0, done.stderr + done.stdout)
        self.assertIn("forecast updateTime: 2026-12-11T12:05:42+00:00", done.stdout)
        self.assertRegex(done.stdout, r"recordedAt: \d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z")
        self.assertIn("station: KCXY", done.stdout)
        self.assertIn("humid period: start %s, 12 hours, highest 97" % self.hour(3).replace("+00:00", "Z"), done.stdout)
        self.assertEqual(self.listing(), before)

    def test_no_period_exits_3_and_a_shorter_run_is_marked_too_short(self):
        self.serve(self.run_of(11))
        before = self.listing()
        done = self.run_tool("probe")
        self.assertEqual(done.returncode, 3, done.stderr + done.stdout)
        self.assertIn("too short: start %s, 11 hours" % self.hour(3).replace("+00:00", "Z"), done.stdout)
        self.assertNotIn("humid period:", done.stdout)
        self.assertEqual(self.listing(), before)

    def test_two_periods_exit_3(self):
        self.serve(self.two_runs())
        done = self.run_tool("probe")
        self.assertEqual(done.returncode, 3, done.stderr + done.stdout)
        self.assertEqual(done.stdout.count("humid period:"), 2)
        self.assertEqual(os.path.exists(os.path.join(self.root, "data")), False)

    def test_a_period_that_the_window_cuts_exits_3_and_record_would_write_nothing(self):
        self.serve(forecast([(self.hour(-6), "PT52H", 80), (self.hour(46), "PT30H", 95)]))
        before = self.listing()
        done = self.run_tool("probe")
        self.assertEqual(done.returncode, 3, done.stderr + done.stdout)
        self.assertIn("humid period: start %s" % self.hour(46).replace("+00:00", "Z"), done.stdout)
        self.assertIn("window", done.stdout)
        self.assertNotIn("exactly one humid period", done.stdout)
        self.assertEqual(self.listing(), before)
        recorded = self.run_tool("record")
        self.assertEqual(recorded.returncode, 3, recorded.stderr + recorded.stdout)
        self.assertFalse(os.path.exists(os.path.join(self.root, "data")))

    def test_the_settings_come_from_the_classes(self):
        path = os.path.join(self.root, OPS, "ShortestHumidPeriodSetting.cls")
        text = slurp(path)
        self.assertIn("Parameter Default = 12;", text)
        spit(path, text.replace("Parameter Default = 12;", "Parameter Default = 10;"))
        self.serve(self.run_of(10))
        self.assertEqual(self.run_tool("probe").returncode, 0)

    def test_a_setting_class_that_is_missing_or_has_no_default_exits_2(self):
        self.serve(self.run_of(12))
        path = os.path.join(self.root, OPS, "StormLookAheadSetting.cls")
        text = slurp(path)
        spit(path, text.replace("Parameter Default = 48;", ""))
        self.assertEqual(self.run_tool("probe").returncode, 2)
        os.replace(path, path + ".away")
        self.assertEqual(self.run_tool("probe").returncode, 2)
        self.assertEqual(self.hits, [])

    def test_a_usage_error_exits_2(self):
        done = subprocess.run([sys.executable, "-I", "-B", TOOL, "sing"], capture_output=True, text=True, env=self.environment, timeout=60)
        self.assertEqual(done.returncode, 2)


class RecordTest(ToolTest):
    def test_one_period_writes_the_four_files(self):
        self.serve(self.run_of(12, peak=97))
        done = self.run_tool("record")
        self.assertEqual(done.returncode, 0, done.stderr + done.stdout)
        files = self.written()
        self.assertEqual(sorted(files), ["weather-sample-current.json", "weather-sample-forecast.json", "weather-sample-readings.json", "weather-sample.json"])
        self.assertEqual(files["weather-sample-forecast.json"], self.routes[GRIDPOINT][0][1])
        self.assertEqual(files["weather-sample-current.json"], self.routes["/stations/KCXY/observations/latest"][0][1])
        source = json.loads(files["weather-sample.json"])
        self.assertEqual(source["station"], "KCXY")
        self.assertEqual(source["requests"], [self.base + path for path in (POINTS, GRIDPOINT, STATIONS, "/stations/KCXY/observations/latest")])
        expected = weather.recording(
            files["weather-sample-forecast.json"].decode(), files["weather-sample-current.json"].decode(), source["recordedAt"], "KCXY", self.settings(), source["requests"]
        )
        self.assertEqual({name: text.encode() for name, text in ((path.split("/", 1)[1], text) for path, text in expected["files"].items())}, files)
        self.assertIn("recorded: start %s, 12 hours, highest 97" % self.hour(3).replace("+00:00", "Z"), done.stdout)
        readings = json.loads(files["weather-sample-readings.json"], parse_float=Decimal)
        self.assertEqual(readings, weather.seed_records(files["weather-sample-forecast.json"].decode(), files["weather-sample-current.json"].decode(), source["recordedAt"]))
        self.assertEqual([name for name in os.listdir(os.path.join(self.root, "data")) if name.endswith(".part")], [])

    def test_a_write_that_fails_exits_4_and_leaves_no_temporary_file(self):
        self.serve(self.run_of(12))
        spit(os.path.join(self.root, "data"), "a file where the folder should be")
        done = self.run_tool("record")
        self.assertEqual(done.returncode, 4, done.stderr + done.stdout)
        self.assertNotIn("Traceback", done.stderr)
        self.assertEqual([path for path in self.listing() if path.endswith(".part")], [])

    def test_a_rename_that_fails_removes_the_temporary_files_not_yet_renamed(self):
        self.serve(self.run_of(12))
        os.makedirs(os.path.join(self.root, "data", "weather-sample.json"))
        done = self.run_tool("record")
        self.assertEqual(done.returncode, 4, done.stderr + done.stdout)
        self.assertNotIn("Traceback", done.stderr)
        self.assertEqual([path for path in self.listing() if path.endswith(".part")], [])

    def test_one_period_with_no_update_time_exits_4_and_writes_nothing(self):
        answer = json.loads(self.run_of(12))
        del answer["properties"]["updateTime"]
        self.serve(json.dumps(answer))
        for command in ("probe", "record"):
            with self.subTest(command):
                done = self.run_tool(command)
                self.assertEqual(done.returncode, 4, done.stderr + done.stdout)
                self.assertNotIn("Traceback", done.stderr)
                self.assertIn("updateTime", done.stderr)
        self.assertFalse(os.path.exists(os.path.join(self.root, "data")))

    def test_no_period_or_two_write_nothing(self):
        for name, text in (("none", self.run_of(11)), ("two", self.two_runs())):
            with self.subTest(name):
                self.serve(text)
                done = self.run_tool("record")
                self.assertEqual(done.returncode, 3, done.stderr + done.stdout)
                self.assertFalse(os.path.exists(os.path.join(self.root, "data")))


class RequestsTest(ToolTest):
    def test_every_request_carries_the_generic_headers_and_the_paths_are_these(self):
        self.serve(self.run_of(12))
        self.assertEqual(self.run_tool("probe").returncode, 0)
        self.assertEqual([path for path, _ in self.hits], [POINTS, GRIDPOINT, STATIONS, "/stations/KCXY/observations/latest"])
        for _path, headers in self.hits:
            self.assertEqual(headers.get("User-Agent"), "OcuDocket (weather sample)")
            self.assertEqual(headers.get("Accept"), "application/geo+json")
            self.assertEqual(headers.get("User-Agent"), weather.SAMPLE_USER_AGENT)
            self.assertNotIn("@", "".join(headers.values()))

    def test_the_next_station_is_used_when_the_first_has_no_humidity(self):
        self.serve(self.run_of(12), stations=("KCXY", "KMDT"), observations={"KCXY": observation(None)})
        self.assertEqual(self.run_tool("record").returncode, 0)
        source = json.loads(self.written()["weather-sample.json"])
        self.assertEqual(source["station"], "KMDT")
        self.assertIn("station KMDT", source["line"])
        stations = ("/stations/KCXY/observations/latest", "/stations/KMDT/observations/latest")
        self.assertEqual(source["requests"], [self.base + path for path in (POINTS, GRIDPOINT, STATIONS, *stations)])

    def test_three_stations_without_humidity_exit_4(self):
        none = observation(None)
        self.serve(self.run_of(12), stations=("KCXY", "KMDT", "KMUI", "KABE"), observations={"KCXY": none, "KMDT": none, "KMUI": none})
        done = self.run_tool("record")
        self.assertEqual(done.returncode, 4, done.stderr)
        self.assertFalse(os.path.exists(os.path.join(self.root, "data")))
        self.assertNotIn("/stations/KABE/observations/latest", [path for path, _ in self.hits])

    def test_a_base_that_cannot_be_asked_exits_4_with_no_traceback(self):
        self.serve(self.run_of(12))
        for base in ("not a url", "http://[::1", "http://127.0.0.1:notaport", "/"):
            with self.subTest(base=base):
                done = self.run_tool("probe", base=base)
                self.assertEqual(done.returncode, 4, done.stderr + done.stdout)
                self.assertNotIn("Traceback", done.stderr)
                self.assertIn("cannot be asked", done.stderr)
        self.assertEqual(self.hits, [])

    def test_an_answer_cut_short_is_tried_three_times_and_exits_4(self):
        self.serve(self.run_of(12))
        full = self.routes[GRIDPOINT][0][1]
        self.routes[GRIDPOINT] = [(200, full[:100], len(full))]
        done = self.run_tool("record")
        self.assertEqual(done.returncode, 4, done.stderr + done.stdout)
        self.assertNotIn("Traceback", done.stderr)
        self.assertEqual([path for path, _ in self.hits].count(GRIDPOINT), 3)
        self.assertFalse(os.path.exists(os.path.join(self.root, "data")))

    def test_an_answer_nested_too_deep_exits_4_with_no_traceback(self):
        for path in (POINTS, GRIDPOINT):
            with self.subTest(path=path):
                self.serve(self.run_of(12))
                self.routes[path] = [(200, b"[" * 200000)]
                del self.hits[:]
                done = self.run_tool("record")
                self.assertEqual(done.returncode, 4, done.stderr + done.stdout)
                self.assertNotIn("Traceback", done.stderr)
                self.assertIn(path, [hit for hit, _ in self.hits])
        self.assertFalse(os.path.exists(os.path.join(self.root, "data")))

    def test_a_429_is_tried_again(self):
        self.serve(self.run_of(12))
        self.routes[GRIDPOINT] = [(429, b"slow down"), (200, self.routes[GRIDPOINT][0][1])]
        done = self.run_tool("probe")
        self.assertEqual(done.returncode, 0, done.stderr + done.stdout)
        self.assertEqual([path for path, _ in self.hits].count(GRIDPOINT), 2)

    def test_a_station_that_answers_404_stops_the_tool_and_the_next_is_not_asked(self):
        self.serve(self.run_of(12), stations=("KCXY", "KMDT"))
        self.routes["/stations/KCXY/observations/latest"] = [(404, b"gone")]
        done = self.run_tool("record")
        self.assertEqual(done.returncode, 4, done.stderr + done.stdout)
        self.assertNotIn("/stations/KMDT/observations/latest", [path for path, _ in self.hits])
        self.assertFalse(os.path.exists(os.path.join(self.root, "data")))

    def test_an_answer_that_is_not_utf_8_exits_4(self):
        self.serve(self.run_of(12))
        self.routes[GRIDPOINT] = [(200, b'{"properties": "\xff\xfe"}')]
        done = self.run_tool("record")
        self.assertEqual(done.returncode, 4, done.stderr + done.stdout)
        self.assertNotIn("Traceback", done.stderr)
        self.assertIn("UTF-8", done.stderr)
        self.assertFalse(os.path.exists(os.path.join(self.root, "data")))

    def test_a_station_id_outside_the_safe_pattern_is_never_asked(self):
        self.serve(self.run_of(12))
        self.routes[STATIONS] = [(200, stations_answer("../../admin", "KC XY", "K%2FX", "").encode())]
        done = self.run_tool("record")
        self.assertEqual(done.returncode, 4, done.stderr + done.stdout)
        self.assertEqual([path for path, _ in self.hits], [POINTS, GRIDPOINT, STATIONS])
        self.assertFalse(os.path.exists(os.path.join(self.root, "data")))

    def test_a_500_once_is_tried_again(self):
        self.serve(self.run_of(12))
        self.routes[GRIDPOINT] = [(500, b"busy"), (200, self.routes[GRIDPOINT][0][1])]
        self.assertEqual(self.run_tool("probe").returncode, 0)
        self.assertEqual([path for path, _ in self.hits].count(GRIDPOINT), 2)

    def test_a_500_always_stops_after_three_tries(self):
        self.serve(self.run_of(12))
        self.routes[GRIDPOINT] = [(500, b"busy")]
        done = self.run_tool("record")
        self.assertEqual(done.returncode, 4, done.stderr)
        self.assertEqual([path for path, _ in self.hits].count(GRIDPOINT), 3)
        self.assertFalse(os.path.exists(os.path.join(self.root, "data")))

    def test_a_404_is_not_tried_again(self):
        self.serve(self.run_of(12))
        self.routes[GRIDPOINT] = [(404, b"gone")]
        self.assertEqual(self.run_tool("record").returncode, 4)
        self.assertEqual([path for path, _ in self.hits].count(GRIDPOINT), 1)

    def test_unreadable_json_exits_4(self):
        self.serve(self.run_of(12))
        self.routes[STATIONS] = [(200, b"<html>")]
        self.assertEqual(self.run_tool("record").returncode, 4)
        self.serve(self.run_of(12))
        self.routes[GRIDPOINT] = [(200, b"{")]
        done = self.run_tool("record")
        self.assertEqual(done.returncode, 4, done.stderr)
        self.assertFalse(os.path.exists(os.path.join(self.root, "data")))

    def test_another_gridpoint_exits_4_before_the_forecast_is_asked(self):
        self.serve(self.run_of(12))
        self.routes[POINTS] = [(200, b'{"properties": {"gridId": "LWX", "gridX": 109, "gridY": 38}}')]
        self.assertEqual(self.run_tool("record").returncode, 4)
        self.assertEqual([path for path, _ in self.hits], [POINTS])


class DemoHostTest(ToolTest):
    def test_the_environment_refuses_before_any_request(self):
        self.serve(self.run_of(12))
        before = self.listing()
        for command in ("probe", "record"):
            done = self.run_tool(command, environment={**self.environment, "OCUDOCKET_DEMO": "1"})
            self.assertEqual(done.returncode, 5, done.stderr)
        self.assertEqual(self.hits, [])
        self.assertEqual(self.listing(), before)

    def test_the_env_file_refuses_before_any_request(self):
        self.serve(self.run_of(12))
        spit(os.path.join(self.root, ".env"), "OCUDOCKET_PORT=1\nOCUDOCKET_DEMO=1\r\n")
        done = self.run_tool("record")
        self.assertEqual(done.returncode, 5, done.stderr)
        self.assertEqual(self.hits, [])
        self.assertFalse(os.path.exists(os.path.join(self.root, "data")))

    def test_the_env_file_is_read_as_install_sh_reads_it(self):
        """The last line that sets OCUDOCKET_DEMO wins, and quotes around its value are taken off (install.sh env_value)."""
        self.serve(self.run_of(12))
        for text, code in (('OCUDOCKET_DEMO="1"\n', 5), ("OCUDOCKET_DEMO='1'\n", 5), ("OCUDOCKET_DEMO=0\nOCUDOCKET_DEMO=1\n", 5), ("OCUDOCKET_DEMO=1\nOCUDOCKET_DEMO=0\n", 0)):
            with self.subTest(text=text):
                spit(os.path.join(self.root, ".env"), text)
                del self.hits[:]
                done = self.run_tool("probe")
                self.assertEqual(done.returncode, code, done.stderr + done.stdout)
                self.assertEqual(self.hits == [], code == 5)
        self.assertFalse(os.path.exists(os.path.join(self.root, "data")))

    def test_a_demo_setting_that_is_not_one_does_not_refuse(self):
        self.serve(self.run_of(12))
        spit(os.path.join(self.root, ".env"), "OCUDOCKET_DEMO=0\n")
        self.assertEqual(self.run_tool("probe", environment={**self.environment, "OCUDOCKET_DEMO": "0"}).returncode, 0)


class SeedClassTest(unittest.TestCase):
    def test_the_file_and_source_of_the_seed_declaration_are_the_tools(self):
        text = slurp(os.path.join(REPO, "src", "OcuDocket", "Ops", "WeatherSampleSeed.cls"))
        self.assertEqual(re.search(r'^Parameter File = "([^"]+)";', text, re.M).group(1), weather.READINGS_FILE.split("/", 1)[1])
        self.assertEqual(re.search(r'^Parameter Source = "([^"]+)";', text, re.M).group(1), weather.SOURCE)
        self.assertEqual(re.search(r'^Parameter ObjectName = "([^"]+)";', text, re.M).group(1), "OcuHumidityReading")


if __name__ == "__main__":
    unittest.main()
