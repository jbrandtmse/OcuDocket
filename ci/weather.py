#!/usr/bin/env python3
"""Reads the National Weather Service's forecast and a station's latest observation, and records them as the weather sample (Python
standard library and the repository's python/ only).

  python3 -I ci/weather.py probe  [--base URL] [--root DIR]   print what the service holds now; write nothing
  python3 -I ci/weather.py record [--base URL] [--root DIR]   write the four data/ files of the sample, only when the forecast holds exactly one humid period

This tool never runs on the demo host: it refuses before any request when OCUDOCKET_DEMO is 1 in the environment or in <root>/.env.

base is the service's address (default https://api.weather.gov); root is the folder that holds src/ and data/ (default: this
repository). Every request carries the User-Agent "OcuDocket (weather sample)" and Accept: application/geo+json, never a person's
name, email or contact detail. A request has a timeout of 30 s and up to 3 tries when there is no answer, or the answer is 429 or
5xx (a pause of 1 s, then 2 s); any other answer but 200 stops it at once.

The requests, in order: /points/40.2641,-76.7954 (it must name the gridpoint CTP 109,38), /gridpoints/CTP/109,38 (the forecast),
/gridpoints/CTP/109,38/stations and /stations/<id>/observations/latest for the first listed station whose humidity is not null (at
most 3 tried). recordedAt is the UTC second just before the gridpoint request; this is the one clock read, and everything else
(ocudocket_io.weather) takes times as arguments.

A humid period is decided by the storm warning's own rule under the settings of the product, read from the Default parameter of
HumidityThresholdSetting, ShortestHumidPeriodSetting and StormLookAheadSetting under <root>/src/OcuDocket/Ops/. probe prints the
forecast's updateTime, recordedAt, the station, each humid period, and each shorter run at the threshold marked too short. record
writes data/weather-sample-forecast.json and data/weather-sample-current.json (the two answers as served), data/weather-sample.json
(the source record) and data/weather-sample-readings.json (the rows the seed declaration reads), and only when
ocudocket_io.weather.recording returns. Each file is written under a temporary name first, and then all are renamed into place; if
a write or a rename fails the temporary files not yet renamed are removed and the tool exits 4 (a file already renamed stays).
probe runs the same recording over the same answers and settings and writes nothing, so its exit 0 means that record would write.

Exit codes: 0 exactly one humid period; 2 usage, or the settings cannot be read; 3 not exactly one humid period, or one that the
sample's window of 72 hours cuts (probe prints what it found; record writes nothing); 4 a request or an answer failed; 5 refused on
the demo host.
"""
import argparse
import http.client
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "python"))

from ocudocket_io import weather  # noqa: E402

BASE = "https://api.weather.gov"
TIMEOUT = 30
TRIES = 3
LIMIT = 16 * 1024 * 1024
STATIONS_TRIED = 3
SETTING_CLASSES = ("HumidityThresholdSetting", "ShortestHumidPeriodSetting", "StormLookAheadSetting")
KEY = re.compile(r'^Parameter\s+Key\s*=\s*"([^"\n]+)"\s*;', re.M)
DEFAULT = re.compile(r'^Parameter\s+Default\s*=\s*"?([^";\s]+)"?\s*;', re.M)
STATION = re.compile(r"[A-Za-z0-9]{1,16}")


class Failed(Exception):
    """A request or an answer that stops the tool, with the exit code."""

    def __init__(self, text, code=4):
        super().__init__(text)
        self.code = code


def env_demo(root):
    """Whether OCUDOCKET_DEMO is 1 in the environment or in <root>/.env (the last line of the file that sets it, as install.sh reads it)."""
    if os.environ.get("OCUDOCKET_DEMO") == "1":
        return True
    value = ""
    try:
        with open(os.path.join(root, ".env"), encoding="utf-8", errors="replace") as handle:
            for line in handle.read().split("\n"):
                if line.startswith("OCUDOCKET_DEMO="):
                    value = line.split("=", 1)[1]
    except OSError:
        return False
    return value.rstrip("\r").strip("\"'") == "1"


def read_settings(root):
    """{key: default text} of the three storm warning settings, or Failed with code 2 naming the class that cannot be read."""
    found = {}
    for name in SETTING_CLASSES:
        path = os.path.join(root, "src", "OcuDocket", "Ops", name + ".cls")
        try:
            with open(path, encoding="utf-8") as handle:
                text = handle.read()
        except OSError:
            raise Failed("the setting class %s cannot be read under %s" % (name, root), 2) from None
        key, default = KEY.search(text), DEFAULT.search(text)
        if key is None or default is None:
            raise Failed("the setting class %s has no Key or no Default parameter" % name, 2)
        found[key.group(1)] = default.group(1)
    if sorted(found) != sorted(weather.SETTING_KEYS):
        raise Failed("the setting classes name the keys %s, and the tool needs %s" % (sorted(found), sorted(weather.SETTING_KEYS)), 2)
    return found


def get(url, pause=(1, 2)):
    """The body (bytes) of a 200 answer to the URL. Up to 3 tries for no answer (including an answer cut short or not HTTP), 429 or
    5xx; any other answer, and a URL that cannot be asked, stop at once."""
    reason = "no answer"
    for attempt in range(TRIES):
        try:
            request = urllib.request.Request(url, headers={"User-Agent": weather.SAMPLE_USER_AGENT, "Accept": weather.ACCEPT})
            with urllib.request.urlopen(request, timeout=TIMEOUT) as answer:
                body = answer.read(LIMIT + 1)
                if answer.status != 200:
                    raise Failed("%s answered %d" % (url, answer.status))
                if len(body) > LIMIT:
                    raise Failed("%s answered more than %d bytes" % (url, LIMIT))
                declared = answer.headers.get("Content-Length", "")
                if declared.isdigit() and len(body) < int(declared):
                    raise http.client.IncompleteRead(body, int(declared) - len(body))
                return body
        except urllib.error.HTTPError as error:
            if error.code != 429 and error.code < 500:
                raise Failed("%s answered %d" % (url, error.code)) from None
            reason = "answered %d" % error.code
        except (ValueError, OverflowError, http.client.InvalidURL) as error:
            raise Failed("%s cannot be asked: %s" % (url, error)) from None
        except (urllib.error.URLError, http.client.HTTPException, OSError) as error:
            reason = "no answer (%s)" % getattr(error, "reason", error)
        if attempt < TRIES - 1:
            time.sleep(pause[attempt])
    raise Failed("%s: %s, %d tries" % (url, reason, TRIES))


def text_of(body, url):
    try:
        return body.decode("utf-8")
    except UnicodeDecodeError:
        raise Failed("%s answered bytes that are not UTF-8 text" % url) from None


def fetch(base):
    """(recordedAt, forecast text, observation text, station, [url]) of the service's answers, or Failed."""
    urls = []

    def ask(path):
        url = base.rstrip("/") + path
        urls.append(url)
        return text_of(get(url), url)

    def parsed(text, what):
        try:
            return json.loads(text)
        except (ValueError, RecursionError):
            raise Failed("the %s answer is not JSON" % what) from None

    grid = "%s/%d,%d" % weather.GRIDPOINT
    points = parsed(ask("/points/" + weather.POINT), "points")
    found = points.get("properties") if isinstance(points, dict) else None
    named = (found.get("gridId"), found.get("gridX"), found.get("gridY")) if isinstance(found, dict) else None
    if named != weather.GRIDPOINT:
        raise Failed("the points answer names the gridpoint %r, and it must be %s" % (named, grid))
    recorded_at = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    forecast_text = ask("/gridpoints/" + grid)
    listed = parsed(ask("/gridpoints/%s/stations" % grid), "stations")
    features = listed.get("features") if isinstance(listed, dict) else None
    if not isinstance(features, list):
        raise Failed("the stations answer holds no features list")
    stations = []
    for feature in features:
        properties = feature.get("properties") if isinstance(feature, dict) else None
        identifier = properties.get("stationIdentifier") if isinstance(properties, dict) else None
        if isinstance(identifier, str) and STATION.fullmatch(identifier):
            stations.append(identifier)
    for station in stations[:STATIONS_TRIED]:
        observation_text = ask("/stations/%s/observations/latest" % station)
        try:
            current = weather.current_reading(observation_text)
        except ValueError as error:
            raise Failed("the observation of %s: %s" % (station, error)) from None
        if current is not None:
            return recorded_at, forecast_text, observation_text, station, urls
    raise Failed("none of the first %d stations of the gridpoint (%s) holds a humidity" % (STATIONS_TRIED, ", ".join(stations[:STATIONS_TRIED]) or "none listed"))


def write_files(root, files):
    """Writes each file under a temporary name in <root>, then renames them all into place. An OSError removes the temporary files
    not yet renamed and is Failed (exit 4); a file already renamed stays."""
    temporary = []
    try:
        for path, text in files.items():
            target = os.path.join(root, *path.split("/"))
            os.makedirs(os.path.dirname(target), exist_ok=True)
            part = "%s.%d.part" % (target, os.getpid())
            temporary.append((part, target))
            with open(part, "wb") as handle:
                handle.write(text.encode("utf-8"))
        while temporary:
            os.replace(*temporary[0])
            temporary.pop(0)
    except OSError as error:
        for part, _target in temporary:
            try:
                os.unlink(part)
            except OSError:
                pass
        raise Failed("the sample cannot be written under %s: %s" % (root, error)) from None


def describe(period):
    return "start %s, %d hours, highest %s" % (period["start"], period["hours"], period["highest"])


def run(command, base, root):
    if env_demo(root):
        raise Failed("this tool never runs on the demo host (OCUDOCKET_DEMO is 1); nothing was requested", 5)
    settings = read_settings(root)
    recorded_at, forecast_text, observation_text, station, urls = fetch(base)
    try:
        updated, _hours = weather.forecast_hours(forecast_text)
        found = weather.runs(forecast_text, observation_text, recorded_at, settings)
    except ValueError as error:
        raise Failed("the answers cannot be read: %s" % error) from None
    print("forecast updateTime: %s" % updated)
    print("recordedAt: %s" % recorded_at)
    print("station: %s" % station)
    for item in found:
        print("%s: %s" % ("too short" if item["tooShort"] else "humid period", describe(item)))
    humid = [item for item in found if not item["tooShort"]]
    if command == "probe" and len(humid) != 1:
        print("%d humid periods, and the sample needs exactly one" % len(humid))
        return 3
    try:
        made = weather.recording(forecast_text, observation_text, recorded_at, station, settings, urls)
    except weather.NoSinglePeriod as error:
        print("nothing written: %s" % error)
        return 3
    except ValueError as error:
        raise Failed("the answers cannot be recorded: %s" % error) from None
    if command == "probe":
        print("exactly one humid period")
        return 0
    write_files(root, made["files"])
    print("recorded: %s" % describe(made["period"]))
    for path in made["files"]:
        print("wrote %s" % path)
    return 0


def main(argv):
    parser = argparse.ArgumentParser(prog="ci/weather.py", description="Probe or record the National Weather Service sample.")
    parser.add_argument("command", choices=("probe", "record"))
    parser.add_argument("--base", default=BASE)
    parser.add_argument("--root", default=ROOT)
    arguments = parser.parse_args(argv)
    try:
        return run(arguments.command, arguments.base, os.path.abspath(arguments.root))
    except Failed as error:
        print("weather.py: %s" % error, file=sys.stderr)
        return error.code


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
