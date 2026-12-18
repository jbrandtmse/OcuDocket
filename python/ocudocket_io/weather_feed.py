"""The live weather feed: one attempt to read the National Weather Service's forecast for the warehouse's gridpoint, as the
readings of source weather-source.

attempt() asks the service, in order, for the gridpoint forecast (/gridpoints/CTP/109,38), the gridpoint's station list
(/gridpoints/CTP/109,38/stations) and the latest observation of the first listed stations, at most 3, until one holds a humidity
(/stations/<id>/observations/latest). A station whose request is refused or gets no answer (after its one more try), or whose
answer cannot be read (never tried again), is passed over and the next is asked. Every request carries the User-Agent "OcuDocket (weather feed)", which names the
application and no person, and Accept: application/geo+json. The rows are weather.records() for the source weather-source: every
row's dataTime is the fetch time given, the hours are those the forecast holds up to WINDOW_HOURS after it, and the current row
comes first (none when the 3 stations hold no humidity). A forecast row's uid names its fetch (records(named=True)), so a newer
fetch never overwrites an older fetch's forecast rows, and the feed's retention bounds what is kept (U-120); a current row's uid
stays the same and is updated in place.

The outcome of an attempt, one of:
  good               the forecast and the station list answered 200 and the reader accepted them (a station that fails is passed
                     over, so the attempt is good with forecast rows only when every station failed or held no humidity);
  no-answer          a forecast or station-list request that got no answer, an answer cut short, or a 5xx, after its one more try,
                     or an unexpected error anywhere in the attempt;
  refused-connection a forecast or station-list request that met a refused connection, a 403 or a 429, after its one more try;
  unreadable-answer  any other status of the forecast or the station list, or a 200 that the reader refuses there (not JSON, no usable
                     time), or a forecast that holds no hour with a humidity; never tried again.
A request that ends in no answer, a refused connection, 403, 429 or 5xx is asked once more after a pause; the attempt ends at
the first forecast or station-list request that fails. The forecast is read before the next request is asked, so a forecast the reader refuses ends the attempt there. A failed attempt holds no rows. attempt() never raises: an unexpected error is a no-answer attempt.

The transport is injected: get(url) answers the body text of a 200 answer or raises NoAnswer, Refused or Unreadable. requests_get()
is the one transport that touches the network; it imports requests inside the function, so this module imports on a host that
has none, and fetch() is the bridge's entry. The module reads no clock: the fetch time comes in as an argument.
"""
import errno
import json
import time
from datetime import datetime, timedelta

from ocudocket_io import weather

USER_AGENT = "OcuDocket (weather feed)"
SOURCE = "weather-source"
GOOD = "good"
NO_ANSWER = "no-answer"
REFUSED = "refused-connection"
UNREADABLE = "unreadable-answer"
STATIONS_TRIED = 3
LIMIT = 16 * 1024 * 1024
RETRIED = (403, 429)


class NoAnswer(Exception):
    """A request that got no answer, an answer cut short, or a 5xx."""


class Refused(Exception):
    """A request that met a refused connection, a 403 or a 429."""


class Unreadable(Exception):
    """A request whose answer is not one the feed reads: another status, or a body that is not text."""


def _refused(error):
    """Whether the error, or anything it was raised from, is a refused connection."""
    seen = set()
    pending = [error]
    while pending:
        item = pending.pop()
        if item is None or id(item) in seen:
            continue
        seen.add(id(item))
        if isinstance(item, ConnectionRefusedError) or getattr(item, "errno", None) == errno.ECONNREFUSED:
            return True
        if isinstance(item, BaseException):
            pending.extend([item.__cause__, item.__context__, getattr(item, "reason", None)])
            pending.extend(item.args)
    return False


def requests_get(timeout):
    """The transport over the image's requests: get(url) answers the body text of a 200 answer. A timeout, a reset, a cut-short
    answer and a 5xx raise NoAnswer (a transport error's text names its type and its first 300 characters); a refused connection,
    a 403 and a 429 raise Refused; another status, a body of more than LIMIT bytes and a body that is not UTF-8 raise Unreadable.
    A redirect is followed (the requests default), so a status is the one of the final answer."""
    import requests

    headers = {"User-Agent": USER_AGENT, "Accept": weather.ACCEPT}

    def get(url):
        try:
            with requests.get(url, headers=headers, timeout=timeout, stream=True) as answer:
                status = answer.status_code
                if status == 200:
                    body = b""
                    for chunk in answer.iter_content(65536):
                        body += chunk
                        if len(body) > LIMIT:
                            raise Unreadable("%s answered more than %d bytes" % (url, LIMIT))
        except (Unreadable, NoAnswer, Refused):
            raise
        except (requests.exceptions.RequestException, OSError) as error:
            if _refused(error):
                raise Refused("%s: connection refused" % url) from None
            raise NoAnswer("%s: no answer (%s: %s)" % (url, type(error).__name__, str(error)[:300])) from None
        if status in RETRIED:
            raise Refused("%s answered %d" % (url, status))
        if status >= 500:
            raise NoAnswer("%s answered %d" % (url, status))
        if status != 200:
            raise Unreadable("%s answered %d" % (url, status))
        try:
            return body.decode("utf-8")
        except UnicodeDecodeError:
            raise Unreadable("%s answered bytes that are not UTF-8 text" % url) from None

    return get


def _asked(get, url, asked, pause, sleep):
    """The body text of the request, asked once more after a pause when it ends in no answer or a refusal."""
    for tries in (1, 2):
        asked.append(url)
        try:
            return get(url)
        except (NoAnswer, Refused):
            if tries == 2:
                raise
            sleep(pause)


def _stations(text):
    """The first STATIONS_TRIED station identifiers the station list gives, or Unreadable."""
    try:
        listed = json.loads(text)
    except (ValueError, RecursionError):
        raise Unreadable("the stations answer is not JSON") from None
    features = listed.get("features") if isinstance(listed, dict) else None
    if not isinstance(features, list):
        raise Unreadable("the stations answer holds no features list")
    found = []
    for feature in features:
        properties = feature.get("properties") if isinstance(feature, dict) else None
        identifier = properties.get("stationIdentifier") if isinstance(properties, dict) else None
        if isinstance(identifier, str) and identifier.isalnum() and identifier.isascii() and len(identifier) <= 16:
            found.append(identifier)
    return found[:STATIONS_TRIED]


def _until(data_time):
    """The instant WINDOW_HOURS after the fetch time."""
    moment = datetime.strptime(data_time, "%Y-%m-%dT%H:%M:%SZ") + timedelta(hours=weather.WINDOW_HOURS)
    return moment.strftime("%Y-%m-%dT%H:%M:%SZ")


def _no_humidity(data_time):
    """An observation answer that holds no humidity, for an attempt whose stations list none."""
    return json.dumps({"properties": {"timestamp": data_time[:-1] + "+00:00", "relativeHumidity": {"value": None}}})


def _current_observation(get, root, stations, asked, pause, sleep):
    """The answer of the first station that holds a readable, non-null humidity, or None. A station whose request ends in no
    answer or a refusal (after its one more try) or in an unreadable answer, or whose observation the reader refuses, is passed
    over; any other error is raised to the attempt."""
    for station in stations:
        try:
            observation = _asked(get, root + "/stations/%s/observations/latest" % station, asked, pause, sleep)
            if weather.current_reading(observation) is not None:
                return observation
        except (NoAnswer, Refused, Unreadable, ValueError):
            continue
    return None


def _result(outcome, rows, asked, detail):
    return {"outcome": outcome, "rows": rows, "requests": asked, "detail": detail}


def attempt(base, data_time, get, pause, sleep):
    """{outcome, rows, requests, detail} of one attempt at the service at base (such as https://api.weather.gov): outcome as in the
    module's description, rows the reading rows (empty unless good), requests the URLs asked in order (a retry is asked again),
    detail the text of the failure, empty when good. data_time is the fetch time, a 20-character UTC instant. Never raises."""
    asked = []
    root = str(base).rstrip("/")
    grid = "%s/%d,%d" % weather.GRIDPOINT
    try:
        forecast = _asked(get, root + "/gridpoints/" + grid, asked, pause, sleep)
        if not weather.forecast_hours(forecast)[1]:
            raise Unreadable("the forecast holds no hour with a humidity")
        stations = _stations(_asked(get, root + "/gridpoints/%s/stations" % grid, asked, pause, sleep))
        observation = _current_observation(get, root, stations, asked, pause, sleep)
        rows = weather.records(forecast, observation if observation is not None else _no_humidity(data_time), SOURCE, data_time, _until(data_time), named=True)
        return _result(GOOD, rows, asked, "")
    except Refused as error:
        return _result(REFUSED, [], asked, str(error))
    except NoAnswer as error:
        return _result(NO_ANSWER, [], asked, str(error))
    except (Unreadable, ValueError) as error:
        return _result(UNREADABLE, [], asked, str(error))
    except Exception as error:
        return _result(NO_ANSWER, [], asked, "%s: %s" % (type(error).__name__, error))


def fetch(base, data_time, timeout, pause):
    """The bridge's entry: attempt() over the image's requests, with timeout seconds for a request and pause seconds before the
    one more try. It answers the attempt as plain data."""
    try:
        get = requests_get(timeout)
    except Exception as error:
        return _result(NO_ANSWER, [], [], "requests cannot be imported: %s: %s" % (type(error).__name__, error))
    return attempt(base, data_time, get, pause, time.sleep)
