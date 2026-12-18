"""Step 1's weather look-ahead: the humid periods of one weather source that are coming or under way.

The module is pure: it reads no clock, file, network or environment value, and "now" is always an argument. Instants are UTC
text, YYYY-MM-DDTHH:MM:SSZ (an hour is YYYY-MM-DDTHH:00:00Z), humidity is an integer or a Decimal and a float is refused. Every
result is plain data.
"""
import re
from datetime import datetime, timedelta
from decimal import Decimal

HOUR = re.compile(r"\d{4}-\d{2}-\d{2}T\d{2}:00:00Z")
INSTANT = re.compile(r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z")
_ONE_HOUR = timedelta(hours=1)


def _instant(text, pattern, what):
    if not isinstance(text, str) or pattern.fullmatch(text) is None:
        raise ValueError("%s is not a UTC time of the form it must have: %r" % (what, text))
    try:
        return datetime.strptime(text, "%Y-%m-%dT%H:%M:%SZ")
    except ValueError:
        raise ValueError("%s is not a time: %r" % (what, text)) from None


def _level(value, what):
    if isinstance(value, bool) or not isinstance(value, (int, Decimal)) or (isinstance(value, Decimal) and not value.is_finite()):
        raise ValueError("%s must be an integer or a finite Decimal, never a float (got %r)" % (what, value))
    return value


def _hours(value, what):
    if isinstance(value, bool) or not isinstance(value, int) or value < 0:
        raise ValueError("%s must be a whole number of hours, 0 or more (got %r)" % (what, value))
    return value


def _runs(readings, threshold):
    """[(start text, start, [humidity])] for each run of consecutive hours at or above the threshold, in time order."""
    hours = []
    for reading in readings:
        hours.append((_instant(reading["hour"], HOUR, "an hour"), reading["hour"], _level(reading["humidity"], "a humidity")))
    hours.sort(key=lambda item: item[0])
    runs = []
    previous = None
    for moment, text, humidity in hours:
        if previous is not None and moment == previous:
            raise ValueError("the hour %s is given twice" % text)
        if humidity >= threshold:
            if previous is not None and moment - previous == _ONE_HOUR and runs and runs[-1][3] == previous:
                runs[-1][2].append(humidity)
                runs[-1][3] = moment
            else:
                runs.append([text, moment, [humidity], moment])
        previous = moment
    return runs


def humid_periods(readings, now, threshold, shortest_hours, look_ahead_hours):
    """The humid periods of the readings [{hour, humidity}] of one source, as [{start, hours, highest, underWay}] in start
    order. A period is a run of consecutive hours with humidity at or above threshold (a missing hour ends it) that lasts at least
    shortest_hours and either starts at or after now and no later than now plus look_ahead_hours, or started before now and ends
    after it (underWay true, with its whole start and length). A run that ended at or before now is not returned. start keeps
    the hour's own text. A float, a repeated hour, an hour that is not on the hour, a now that is not a UTC time and a negative
    or non-integer hour count raise ValueError. There is no default for any setting."""
    moment = _instant(now, INSTANT, "now")
    _level(threshold, "the threshold")
    shortest = _hours(shortest_hours, "the shortest period")
    last_start = moment + timedelta(hours=_hours(look_ahead_hours, "the look-ahead"))
    found = []
    for text, start, humidities, _last in _runs(readings, threshold):
        length = len(humidities)
        end = start + timedelta(hours=length)
        if length < shortest:
            continue
        under_way = start < moment < end
        if under_way or moment <= start <= last_start:
            found.append({"start": text, "hours": length, "highest": max(humidities), "underWay": under_way})
    return found
