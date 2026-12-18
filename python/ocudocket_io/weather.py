"""The weather service reader: the National Weather Service's answers (api.weather.gov, public domain) as hourly humidity rows.

It is the one reader of the service's answers. The recording tool (ci/weather.py) calls it to record the sample, and the live
feed (Story 7.3) calls records() with the source weather-source. It reads two answers, both given as the text the service
served: the gridpoint forecast (properties.relativeHumidity, a list of intervals "<start>/<duration>" with a value) and a
station's latest observation (properties.timestamp and properties.relativeHumidity). Standard library plus ocudocket.* only: it
reads no clock, file, network or environment value, and every time it needs comes in as an argument.

The rules:
  - Instants are 20 characters, YYYY-MM-DDTHH:MM:SSZ, in UTC. An instant of the service carries an offset, and it is turned into UTC.
  - An interval's duration is whole days and hours (P1DT2H, PT8H) and its start is on the hour; it gives one hour for each hour
    of its length. A start or a duration of any other form, an hour that two intervals give, a unit other than wmoUnit:percent and a
    value that is neither a number nor null are ValueError, and the message names what is wrong. A null value gives no hour, so a
    missing hour ends a humid run. A duration of more than 24 * 366 hours, a time that leaves the calendar and a value below 0 or
    above 100 are ValueError too: a bad answer never raises another kind of exception.
  - Humidity is a Decimal rounded half up to 2 decimals, as the product's Numeric scale 2 stores it.
  - A row is {source, readingHour, humidity, readingType, dataTime}. The current reading (readingType current, the hour being the
    observation's own time) comes first, then the forecast hours (readingType forecast) in time order. Every row's dataTime is
    the data_time given. The hours before data_time are kept, so that a run under way is seen from its first held hour (DW-247).
  - The recorded sample's rows are named by their reading type and hour. The live feed names each forecast row by its fetch as well
    (records(named=True)), so two fetches never share a forecast row and a warning is withdrawn only after two good fetches in a
    row no longer hold its period (U-110, U-120). A current row is still named by its hour.
  - The recorded sample holds the hours up to WINDOW_HOURS after the time it was recorded (seed_records), so the sample is the
    same whenever it is read (AD-3, AD-20).
  - The sample is recorded only when exactly one humid period is coming or under way (recording), decided by the storm warning's own
    rule (ocudocket.warnings.storm_warning.detect) over the rows as the recompute passes them (text), under the settings of the
    product; and the seed rows must give the same period as every hour of the answer.
"""
import json
import re
from datetime import datetime, timedelta, timezone
from decimal import ROUND_HALF_UP, Decimal, InvalidOperation

from ocudocket.warnings import storm_warning

SAMPLE_USER_AGENT = "OcuDocket (weather sample)"
ACCEPT = "application/geo+json"
POINT = "40.2641,-76.7954"
GRIDPOINT = ("CTP", 109, 38)
SOURCE = "recorded-sample"
WINDOW_HOURS = 72
UNIT = "wmoUnit:percent"

FORECAST_FILE = "data/weather-sample-forecast.json"
CURRENT_FILE = "data/weather-sample-current.json"
SOURCE_FILE = "data/weather-sample.json"
READINGS_FILE = "data/weather-sample-readings.json"

CURRENT = "current"
FORECAST = "forecast"
SETTING_KEYS = (storm_warning.THRESHOLD, storm_warning.SHORTEST, storm_warning.LOOK_AHEAD)

_INSTANT = re.compile(r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z")
_DURATION = re.compile(r"P(?:([0-9]+)D)?(?:T([0-9]+)H)?")
_CENTS = Decimal("0.01")
MOST_HOURS = 24 * 366


class NoSinglePeriod(ValueError):
    """The forecast does not hold exactly one humid period that the seed rows and the whole answer agree on."""


def _load(text, what):
    """The JSON object of the text, with every fraction a Decimal, or ValueError naming what was read."""

    def refuse(constant):
        raise ValueError("%s holds the constant %s, which is not JSON" % (what, constant))

    try:
        found = json.loads(text, parse_float=Decimal, parse_constant=refuse)
    except (TypeError, ValueError, RecursionError) as error:
        raise ValueError("%s is not readable JSON: %s" % (what, error)) from None
    if not isinstance(found, dict) or not isinstance(found.get("properties"), dict):
        raise ValueError("%s has no properties object" % what)
    return found["properties"]


def _utc(text, what):
    """The UTC datetime of an ISO 8601 text that carries an offset, or ValueError naming what was read."""
    try:
        moment = datetime.fromisoformat(text) if isinstance(text, str) else None
    except ValueError:
        moment = None
    if moment is None or moment.tzinfo is None or moment.utcoffset() is None:
        raise ValueError("%s is not a time with an offset: %r" % (what, text))
    try:
        return moment.astimezone(timezone.utc).replace(microsecond=0, tzinfo=None)
    except OverflowError:
        raise ValueError("%s is outside the years the reader holds: %r" % (what, text)) from None


def _after(moment, hours, what):
    """The datetime that many hours after the moment, or ValueError naming what was read when it leaves the calendar."""
    try:
        return moment + timedelta(hours=hours)
    except OverflowError:
        raise ValueError("%s is outside the years the reader holds: %s plus %d hours" % (what, _text(moment), hours)) from None


def _text(moment):
    return moment.strftime("%Y-%m-%dT%H:%M:%SZ")


def _check_instant(text, what):
    """The datetime of a 20-character UTC instant, or ValueError naming what was read."""
    if not isinstance(text, str) or _INSTANT.fullmatch(text) is None:
        raise ValueError("%s is not a UTC time of the form YYYY-MM-DDTHH:MM:SSZ: %r" % (what, text))
    try:
        return datetime.strptime(text, "%Y-%m-%dT%H:%M:%SZ")
    except ValueError:
        raise ValueError("%s is not a time: %r" % (what, text)) from None


def _percent(value, what):
    """The value as a Decimal of 2 decimals, None for null, or ValueError for anything but a number from 0 to 100."""
    if value is None:
        return None
    if isinstance(value, bool) or not isinstance(value, (int, Decimal)) or (isinstance(value, Decimal) and not value.is_finite()):
        raise ValueError("%s is neither a number nor null: %r" % (what, value))
    if not 0 <= value <= 100:
        raise ValueError("%s is not a percentage from 0 to 100: %s" % (what, value))
    try:
        return Decimal(value).quantize(_CENTS, rounding=ROUND_HALF_UP)
    except InvalidOperation:
        raise ValueError("%s is a number the reader cannot hold: %s" % (what, value)) from None


def plain(value):
    """The Decimal as IRIS numeric text: no exponent, no trailing zero (96, 93.5, 93.56)."""
    text = format(value.normalize(), "f")
    return "0" if text in ("-0", "") else text


def _length(duration, what):
    """The hours of a duration of whole days and hours, or ValueError naming what was read."""
    found = _DURATION.fullmatch(duration) if isinstance(duration, str) else None
    if found is None or (found.group(1) is None and found.group(2) is None):
        raise ValueError("%s has a duration of days and hours only, and this is %r" % (what, duration))
    try:
        hours = int(found.group(1) or 0) * 24 + int(found.group(2) or 0)
    except ValueError:
        hours = MOST_HOURS + 1
    if hours == 0:
        raise ValueError("%s has a duration of no hours: %r" % (what, duration))
    if hours > MOST_HOURS:
        raise ValueError("%s has a duration of more than %d hours: %r" % (what, MOST_HOURS, duration))
    return hours


def forecast_hours(forecast_text):
    """(updateTime, [{hour, humidity}]) of the gridpoint forecast: updateTime as the answer gives it, and one entry for each hour
    that an interval with a value holds, in time order. A null value gives no hour. ValueError for an answer that is not readable
    or whose intervals break the rules of the module's description."""
    properties = _load(forecast_text, "the forecast")
    series = properties.get("relativeHumidity")
    if not isinstance(series, dict) or not isinstance(series.get("values"), list):
        raise ValueError("the forecast has no properties.relativeHumidity with values")
    if series.get("uom") != UNIT:
        raise ValueError("the forecast's relativeHumidity unit is %r, and it must be %s" % (series.get("uom"), UNIT))
    seen = set()
    hours = {}
    for index, interval in enumerate(series["values"]):
        what = "the forecast's interval %d" % index
        valid = interval.get("validTime") if isinstance(interval, dict) else None
        parts = valid.split("/") if isinstance(valid, str) else []
        if len(parts) != 2:
            raise ValueError("%s has a validTime that is not <start>/<duration>: %r" % (what, valid))
        start = _utc(parts[0], what + "'s start")
        if start.minute or start.second:
            raise ValueError("%s starts off the hour: %r" % (what, parts[0]))
        length = _length(parts[1], what)
        value = _percent(interval.get("value"), what + "'s value")
        for offset in range(length):
            hour = _text(_after(start, offset, what))
            if hour in seen:
                raise ValueError("the hour %s is given twice" % hour)
            seen.add(hour)
            if value is not None:
                hours[hour] = value
    return properties.get("updateTime"), [{"hour": hour, "humidity": hours[hour]} for hour in sorted(hours)]


def current_reading(observation_text):
    """{readingHour, humidity} of a station's latest observation: the observation's own time and its humidity; None when the
    station's humidity is null. ValueError for an answer that is not readable, has no timestamp, or gives another unit."""
    properties = _load(observation_text, "the observation")
    moment = _utc(properties.get("timestamp"), "the observation's timestamp")
    series = properties.get("relativeHumidity")
    if not isinstance(series, dict):
        raise ValueError("the observation has no properties.relativeHumidity")
    value = _percent(series.get("value"), "the observation's humidity")
    if value is None:
        return None
    if series.get("unitCode") != UNIT:
        raise ValueError("the observation's humidity unit is %r, and it must be %s" % (series.get("unitCode"), UNIT))
    return {"readingHour": _text(moment), "humidity": value}


def readings(forecast_text, observation_text, source, data_time, until=None):
    """The reading rows [{source, readingHour, humidity, readingType, dataTime}]: the current reading first (none when the station's
    humidity is null), then the forecast hours by hour, up to and including until when it is given and with no lower bound. Every
    row's dataTime is data_time. ValueError for a data_time or until that is not a 20-character UTC instant."""
    _check_instant(data_time, "data_time")
    if until is not None:
        _check_instant(until, "until")
    rows = []
    current = current_reading(observation_text)
    if current is not None:
        rows.append({"source": source, "readingHour": current["readingHour"], "humidity": current["humidity"], "readingType": CURRENT, "dataTime": data_time})
    _updated, hours = forecast_hours(forecast_text)
    for entry in hours:
        if until is None or entry["hour"] <= until:
            rows.append({"source": source, "readingHour": entry["hour"], "humidity": entry["humidity"], "readingType": FORECAST, "dataTime": data_time})
    return rows


def _compact(instant):
    return "%s%s%sT%s%sZ" % (instant[0:4], instant[5:7], instant[8:10], instant[11:13], instant[14:16])


def _compact_seconds(instant):
    return _compact(instant)[:-1] + instant[17:19] + "Z"


def _uid(row, source, data_time, named):
    if named and row["readingType"] == FORECAST:
        return "%s-%s-%s" % (source, _compact_seconds(data_time), _compact(row["readingHour"]))
    return "%s-%s-%s" % (source, row["readingType"], _compact(row["readingHour"]))


def records(forecast_text, observation_text, source, data_time, until=None, named=False):
    """The rows of readings() for the source, each with its uid, uid first. The uid is <source>-<readingType>-<YYYYMMDDTHHMMZ of
    its hour>; the recorded sample uses it for every row. With named, a forecast row's uid names its fetch instead,
    <source>-<YYYYMMDDTHHMMSSZ of data_time>-<YYYYMMDDTHHMMZ of its hour> (46 characters for a source of 14), so two fetches
    never share a forecast row and the stored readings keep the previous fetch's rows (U-120); a current row's uid is unchanged,
    so it is still updated in place."""
    return [
        {"uid": _uid(row, source, data_time, named), **row}
        for row in readings(forecast_text, observation_text, source, data_time, until)
    ]


def seed_records(forecast_text, observation_text, recorded_at):
    """The rows of the recorded sample: records() with the source recorded-sample, the data time recorded_at and the window of
    WINDOW_HOURS after it."""
    until = _text(_after(_check_instant(recorded_at, "recorded_at"), WINDOW_HOURS, "recorded_at"))
    return records(forecast_text, observation_text, SOURCE, recorded_at, until)


def text_rows(rows):
    """The rows as the recompute passes them to detect: every value text, a humidity as IRIS numeric text."""
    return [{key: (plain(value) if key == "humidity" else str(value)) for key, value in row.items()} for row in rows]


def _settings(settings, **changes):
    missing = [key for key in SETTING_KEYS if not isinstance(settings, dict) or not isinstance(settings.get(key), str)]
    if missing:
        raise ValueError("the settings lack %s" % ", ".join(missing))
    return {"settings": {**{key: settings[key] for key in SETTING_KEYS}, **changes}}


def _period(candidate, recorded_at):
    return {"start": candidate["start"], "hours": candidate["hours"], "highest": plain(candidate["highest"]), "recordedAt": recorded_at}


def runs(forecast_text, observation_text, recorded_at, settings):
    """[{start, hours, highest, tooShort}] of every run of consecutive hours at the threshold that is coming or under way at
    recorded_at, for the seed rows' window, in start order. highest is IRIS numeric text, and tooShort is true for a run shorter
    than the shortest humid period. A probe lists these to show how near the forecast is to a humid period."""
    rows = text_rows(seed_records(forecast_text, observation_text, recorded_at))
    shortest = int(_settings(settings)["settings"][storm_warning.SHORTEST])
    every = storm_warning.detect(None, _settings(settings, **{storm_warning.SHORTEST: "1"}), rows)
    return [
        {"start": item["start"], "hours": item["hours"], "highest": plain(item["highest"]), "tooShort": item["hours"] < shortest}
        for item in every
    ]


def _named(found):
    return ", ".join("%s for %d hours" % (item["start"], item["hours"]) for item in found) or "none"


def recording(forecast_text, observation_text, recorded_at, station, settings, requested):
    """{"files": {path: text}, "period": {start, hours, highest, recordedAt}} of the recorded sample, or NoSinglePeriod. The four
    files are the two answers as given, the source record and the readings file (a JSON array with one record on each line); the
    same inputs give the same bytes. settings is {key: text} of the three storm warning settings and requested the URLs asked
    for. The period is what detect gives over the seed rows as text, and it is accepted only when it is the one period of the
    seed rows and the one that every hour of the answer gives."""
    records = seed_records(forecast_text, observation_text, recorded_at)
    if not any(record["readingType"] == CURRENT for record in records):
        raise ValueError("the observation holds no humidity, and the sample needs a current reading")
    context = _settings(settings)
    found = storm_warning.detect(None, context, text_rows(records))
    if len(found) != 1:
        raise NoSinglePeriod(
            "the forecast holds %d humid periods, and the sample needs exactly one; the runs at the threshold are: %s"
            % (len(found), _named(storm_warning.detect(None, _settings(settings, **{storm_warning.SHORTEST: "1"}), text_rows(records))))
        )
    whole = storm_warning.detect(None, context, text_rows(readings(forecast_text, observation_text, SOURCE, recorded_at)))
    if [(item["start"], item["hours"], item["highest"]) for item in whole] != [(item["start"], item["hours"], item["highest"]) for item in found]:
        raise NoSinglePeriod(
            "the window of %d hours cuts the period: the seed rows give %s, and the whole answer gives %s"
            % (WINDOW_HOURS, _named(found), _named(whole))
        )
    updated, _hours = forecast_hours(forecast_text)
    if not isinstance(updated, str):
        raise ValueError("the forecast has no properties.updateTime text, and the source record names the answer by it")
    grid = "%s/%d,%d" % GRIDPOINT
    source = {
        "source": "National Weather Service (api.weather.gov)",
        "license": "public domain",
        "gridpoint": grid,
        "coordinates": POINT,
        "station": station,
        "recordedAt": recorded_at,
        "forecastUpdateTime": updated,
        "userAgent": SAMPLE_USER_AGENT,
        "requests": list(requested),
        "line": "National Weather Service (api.weather.gov), public domain. Gridpoint %s, station %s. Fetched %s." % (grid, station, recorded_at),
    }
    lines = []
    for record in records:
        lines.append(
            "{" + ", ".join(
                '"%s": %s' % (key, plain(record[key]) if key == "humidity" else json.dumps(record[key]))
                for key in ("uid", "source", "readingHour", "humidity", "readingType", "dataTime")
            ) + "}"
        )
    return {
        "files": {
            FORECAST_FILE: forecast_text,
            CURRENT_FILE: observation_text,
            SOURCE_FILE: json.dumps(source, indent=2) + "\n",
            READINGS_FILE: "[\n" + ",\n".join(lines) + "\n]\n",
        },
        "period": _period(found[0], recorded_at),
    }
