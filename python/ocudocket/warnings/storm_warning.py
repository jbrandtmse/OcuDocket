"""Step 1's storm warning: one candidate for each humid period that is coming or under way in a weather source's forecast.

detect(tables, context, readings) returns a list of candidates {subject, source, start, hours, highest, dataTime}, sorted by
source and then start. The subject is <source>_<YYYYMMDDTHHMMZ of start> (for example weather-source_20261211T0900Z), start is
the period's first hour and dataTime the "now" of its source, both UTC instants of 20 characters, hours is a whole number of
hours and highest the period's highest humidity (a Decimal, sent as a decimal string). A candidate holds codes, instants and
numbers only: no sentence, no message text, no soft goods field and no flag that the period is under way.

Sources. Only the sources recorded-sample and weather-source are worked. A row of any other source, and a row whose readingType
is not forecast (a current reading), is skipped before anything in it is read.

Now (AD-3). A fetch is one distinct dataTime among a source's forecast rows. For each source, "now" is the dataTime of the
newest fetch, and the rows worked are those of that fetch plus, for each hour before both that fetch's first hour and its
dataTime, the row of the newest earlier fetch that holds that hour (DW-247). A fetch of a live forecast starts at its own time, so
a period under way would otherwise move its start at every fetch; the earlier fetches hold its hours before. An older fetch's hour
at or after the newest fetch's first hour, or at or after its dataTime, is not worked by that view: the newest fetch answers for
it. The previous fetch is worked the same way, as a view of its own (its rows plus the hours before it from the fetches older
still), at the newest fetch's "now". With no forecast row of a worked source there is no warning and no setting is read.

The rule for a humid period already under way at the forecast's time (PRD open question 13):

  A humid period already under way at the forecast's time counts its humid hours already past. A run of consecutive forecast
  hours at or above the threshold that started before "now" and ends after it is a humid period when its whole length (the hours
  before now that the stored forecast holds, plus the hours from now on) is at least the shortest humid period. Its start and its
  length are those of the whole run. Hours before the first hour any stored forecast of the source holds are not known and do not count. So a
  storm warning raised for a coming period stays while the period runs, and leaves only when the period has passed or two good
  fetches in a row no longer hold it (U-110).

The rules core already works a period under way that way, so this module keeps its periods as they come and filters none by
whether they are under way.

Two fetches (U-110, DW-389). A period that the previous fetch raised (its start no later than that fetch's time plus the
look-ahead) and that the previous fetch's view still returns at the newest fetch's "now" is also a candidate when the newest
fetch's view does not return its subject, for this one more fetch. Its dataTime is the previous fetch's time, so the record the
candidate matches is not rewritten. When both views return a subject, the newest fetch's candidate is the one returned. A period
that has passed is returned by neither view. A failed attempt stores no forecast row, so it is no fetch and changes nothing.

Conversion (Epic 2 retro A-5). The context's settings are text and the readings are rows of text; the private helpers below turn
them into what the rules core takes, in this one place. There is no default for a setting: a missing or unparsable one raises
ValueError naming its key, and an unparsable humidity raises ValueError naming the source and the hour.

soft_goods(tables, context, steps) is the hook of the soft goods block (AD-28); detect never calls it.
"""
import importlib
import re
from datetime import datetime, timedelta
from decimal import Decimal, InvalidOperation

from ocudocket import plugins
from ocudocket.engine import weather

STEP = "1"
KIND = "storm-warning"

SOURCES = ("recorded-sample", "weather-source")
FORECAST = "forecast"
THRESHOLD = "humidity-threshold"
SHORTEST = "shortest-humid-period"
LOOK_AHEAD = "storm-look-ahead"
SOFT_GOODS_STEP = "soft-goods"
ENGINE = "ocudocket.engine"
WHOLE = re.compile(r"[0-9]+")


def _text(context, key):
    """The context's setting text for the key, or ValueError naming the key when it is missing."""
    settings = (context or {}).get("settings") or {}
    text = settings.get(key)
    if not isinstance(text, str) or text.strip() == "":
        raise ValueError("the setting %s is missing" % key)
    return text.strip()


def _threshold(context):
    text = _text(context, THRESHOLD)
    try:
        value = Decimal(text)
    except InvalidOperation:
        value = None
    if value is None or not value.is_finite():
        raise ValueError("the setting %s is %r, and it must be a number" % (THRESHOLD, text))
    return value


def _hours(context, key):
    text = _text(context, key)
    if WHOLE.fullmatch(text) is None:
        raise ValueError("the setting %s is %r, and it must be a whole number of hours, 0 or more" % (key, text))
    return int(text)


def _humidity(row):
    """The row's humidity text as a finite Decimal, or ValueError naming its source and hour."""
    text = row.get("humidity")
    try:
        value = Decimal(text.strip()) if isinstance(text, str) else None
    except InvalidOperation:
        value = None
    if value is None or not value.is_finite():
        raise ValueError("the humidity %r of source %s at %s is not a number" % (text, row.get("source"), row.get("readingHour")))
    return value


def _view(held, now):
    """The engine readings [{hour, humidity}] of one source's fetch at now, from held (the source's forecast rows, none with a
    dataTime after now): the rows of the fetch whose dataTime is now, plus the hours before both that fetch's first hour and now
    that the newest earlier fetch holding the hour gives. One row for each hour; rows are converted here, and only these."""
    worked = [row for row in held if (row.get("dataTime") or "") == now]
    bound = min(now, min(row.get("readingHour") or "" for row in worked))
    earlier = {}
    for row in held:
        hour, fetched = row.get("readingHour") or "", row.get("dataTime") or ""
        if fetched != now and hour < bound and (hour not in earlier or fetched > (earlier[hour].get("dataTime") or "")):
            earlier[hour] = row
    return [{"hour": row.get("readingHour"), "humidity": _humidity(row)} for row in worked + list(earlier.values())]


def _forecasts(readings):
    """{source: (newest dataTime, newest view, previous dataTime or None, previous view or None)} for each worked source: the
    views of its newest and of its second newest fetch (see _view). Rows not worked are skipped before anything is parsed."""
    rows = {}
    for row in readings or []:
        if row.get("source") in SOURCES and row.get("readingType") == FORECAST:
            rows.setdefault(row["source"], []).append(row)
    found = {}
    for source, held in rows.items():
        fetches = sorted({row.get("dataTime") or "" for row in held}, reverse=True)
        now = fetches[0]
        previous = fetches[1] if len(fetches) > 1 else None
        older = _view([row for row in held if (row.get("dataTime") or "") <= previous], previous) if previous is not None else None
        found[source] = (now, _view(held, now), previous, older)
    return found


def _subject(source, start):
    """<source>_<YYYYMMDDTHHMMZ> for the period's first hour, an instant written YYYY-MM-DDTHH:MM:SSZ."""
    return "%s_%s%s%sT%s%sZ" % (source, start[0:4], start[5:7], start[8:10], start[11:13], start[14:16])


def _candidate(source, now, period):
    return {
        "subject": _subject(source, period["start"]),
        "source": source,
        "start": period["start"],
        "hours": period["hours"],
        "highest": period["highest"],
        "dataTime": now,
    }


def _raised(start, fetched, look_ahead):
    """True when a period that starts at start was within the look-ahead of the fetch made at fetched, so that fetch raised it."""
    moment = datetime.strptime(fetched, "%Y-%m-%dT%H:%M:%SZ") + timedelta(hours=look_ahead)
    return datetime.strptime(start, "%Y-%m-%dT%H:%M:%SZ") <= moment


def detect(tables, context, readings):
    """The storm warning candidates of the stored readings (see the module's description). readings is the list of row dicts of
    text that the recompute passes, or None."""
    forecasts = _forecasts(readings)
    if not forecasts:
        return []
    threshold = _threshold(context)
    shortest = _hours(context, SHORTEST)
    look_ahead = _hours(context, LOOK_AHEAD)
    found = []
    for source in sorted(forecasts):
        now, held, previous, older = forecasts[source]
        newest = [_candidate(source, now, period) for period in weather.humid_periods(held, now, threshold, shortest, look_ahead)]
        found.extend(newest)
        if older is None:
            continue
        returned = {candidate["subject"] for candidate in newest}
        for period in weather.humid_periods(older, now, threshold, shortest, look_ahead):
            candidate = _candidate(source, previous, period)
            if candidate["subject"] not in returned and _raised(period["start"], previous, look_ahead):
                found.append(candidate)
    return sorted(found, key=lambda candidate: (candidate["source"], candidate["start"]))


def _soft_goods_module(package):
    """The full name of the one module of the package whose STEP literal is soft-goods, or None when there is none or more than
    one. The modules are listed and their STEP read by the scan's own helpers, without importing them."""
    found = []
    for full_name, _group, _name in plugins._modules((package,)):
        try:
            step = plugins._step_of(full_name)
        except plugins.PluginError:
            continue
        if step == SOFT_GOODS_STEP:
            found.append(full_name)
    return found[0] if len(found) == 1 else None


def soft_goods(tables, context, steps, package=ENGINE):
    """The soft goods block of the warning (AD-28): None unless soft-goods is in steps and the engine package (package) holds
    exactly one module whose STEP is soft-goods; then that module's soft_goods(tables, context) result."""
    if SOFT_GOODS_STEP not in steps:
        return None
    full_name = _soft_goods_module(package)
    if full_name is None:
        return None
    return importlib.import_module(full_name).soft_goods(tables, context)
