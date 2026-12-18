#!/usr/bin/env python3
"""The outside check of the online demo: asks the demo from the internet and fails when it is down, stale or silent.

    DEMO_GATE_PASSWORD=<password> python3 -I demo/outside-check.py [--insecure] [--no-superset] <base-url>

<base-url> is the demo's address, scheme and host only (https://demo.ocudocket.com). --insecure accepts any certificate
without checking it, and is for tests against a local authority only. --no-superset prints SKIP for the `superset` check and
runs nothing of it; it is for a stack that does not run Superset, and the deploy and the workflow never pass it. The gate password comes from the environment variable
DEMO_GATE_PASSWORD and from nowhere else. Python 3.9 or later, standard library only.

Output: one line per check, in this order, then a last line alerts=<n>:

    PASS <check>  |  PASS task-checks <n> task checks, <m> rows  |  SKIP <check> <reason>  |  ALERT <check> <text>

When GITHUB_STEP_SUMMARY names a file, the same lines are appended to it. Exit codes: 0 no check alerted, 1 one did, 2 usage.
The text of a line holds fixed words, check names, counts, HTTP statuses and instants only: never a secret, a header value, an
address with a query or an answer's body.

The calls, in order (every later request carries the gate cookie):
  1. POST /_demo/gate with the header X-OcuDocket-Gate: a 204 with the cookie ocudocket_gate passes `gate`.
  2. GET /ocudocket/: a 200 with no X-OcuDocket-Proxy header passes `page`. The proxy's `fresh` page (a restart) is tried again,
     up to 9 times in all. The `install` page (the daily install) passes `page`, and `sign-in`, `status` and `saved-copy` print SKIP.
  3. GET /ocudocket/sign-in.json, then POST /ocudocket/api/login with the account it names: `sign-in`.
  4. GET /ocudocket/api/v1/status with the token: `status`. Then, with the same token, the task checks of the areas the status
     call lists, the decision list and, when `humidity` is listed, the humidity task check's reading: `task-checks`, `decisions`
     and `reading` (the age of the reading is judged after step 5). POST /ocudocket/api/logout follows them, once, after any sign-in
     that gave a token; it is best effort and never alerts.
  5. GET /_demo/outside.json, the host's signal (demo/host-signal.py), with the cookie: `host-signal`.
  6. The Superset report, as a visitor with the gate cookie and no account or token: `superset`.

The checks:
  gate         the gate opened with the password.
  page         the screen's page answered.
  sign-in      sign-in.json names the demo's shared account and the login answers a token.
  status       the status call has data.serverTime, data.capturedAt (an instant or null) and data.features (a list).
  saved-copy   capturedAt is not null and serverTime - capturedAt is at most 36 h (129,600 s).
  host-signal  the signal answered 200 with its six keys.
  host-check   serverTime - written is at most 600 s: the host check is still writing. When the status call gave no serverTime
               (the daily install's page, or a failed page or status call), the time of the signal's own answer, its Date header,
               stands in for serverTime; with no usable Date header the check prints SKIP.
  host-alerts  the signal's alerts is 0. The text gives the count only.
  weather      armed only when features holds `humidity`, else SKIP. With the reference that is the later of weatherLastOk and
               gatewayStartedAt: it alerts when both are null, when serverTime - reference is more than 3,600 s, or when
               weatherFailedRun is at least 3 and serverTime - weatherFailedSince is at least 1,800 s.
  task-checks  armed by the areas the status call lists, one task check each: `kpis` (GET /ocudocket/api/v1/kpis/task-checks, a list),
               `lots/next-expiring` (GET /ocudocket/api/v1/lots/next-expiring/task-check) and `humidity` (GET
               /ocudocket/api/v1/humidity/task-check, whose data.check is the task check). It alerts on an answer that is not 200, on
               `compared: false` (the demo always runs the supplied dataset on its default date) and on a row marked `differs`; a
               row marked `changed` is a visitor's change and does not alert. The text names the task and the count of rows
               (`task 2 1 differs`). PASS prints `<n> task checks, <m> rows`. SKIP when the status call lists none of the three.
  decisions    armed when the status call's startsFreshAt is null (nothing is due) and the status call lists the `decisions`
               feature. It prints SKIP `a change waits for the reset` when something is due, `the status call gave no
               startsFreshAt` when that field is missing, and `the status call lists no decisions feature` without the feature. It
               reads GET /ocudocket/api/v1/decisions and compares data.count.value with the number demo/expected-count.py gives for
               the status answer's dataset and asOf and its feature list (the deadline figures in the listed kinds' own expected
               files: `<kind>.deadline` counts 1, and each `<kind>.partNNN.deadline` of a kind decided per part counts 1, AD-21). It
               alerts `<n> open, expected <m>` on a difference, and when no expected files exist for the dataset and date.
  reading      armed by the `humidity` feature; it reads the humidity task check's answer of `task-checks`. The reference is the latest
               of data.live.dataTime, the status call's restoredAt and capturedAt (a restore or an install brings back an older reading
               until the feed's first fetch, which comes at once). It alerts when serverTime - reference is more than 3,600 s
               (READING_AGE_LIMIT; 6 fetches at 10 minutes, and a third of the tile's stale mark), and when every reference is null.
  superset     the report opens and reads, and every door beside it is shut. It asks, with the gate cookie only:
               GET /superset/dashboard/late-shipments/ (200 with HTML), the report's chart list and dataset list by its name
               (200), one of the report's own recorded chart-data requests (demo/superset-queries.json, beside this script) posted
               to /api/v1/chart/data (200 with at least one row), and then each area the proxy does not pass (the SUPERSET_DOORS
               list: sign-in page and API, the user and role screens, SQL Lab and its execute call, the chart and dataset editors,
               a dataset create, a chart update and delete, the four list APIs, the dashboard and its API by number, and
               `chart-other`, a column-only query on the report's dataset): each must answer 404 from the proxy and hold no
               result. An alert names the call and its status only.

Every time comes from the answers: the script reads no clock. Instants are parsed to numbers and compared as numbers; a check
that needs serverTime prints SKIP when the status call gave none, except host-check, which then compares the signal with the Date
header of the same answer.

Limits: each request waits at most 20 s to connect and at most 20 s for each read. A connection error, a timeout or a 5xx is
tried 3 times in all, 15 s apart; a 4xx is not tried again. For tests only, DEMO_OUTSIDE_TIMEOUT and DEMO_OUTSIDE_PAUSE set the
timeout and the pause in whole seconds; any other value means the default.

When no try at the gate gets an HTTP answer, the demo does not answer: `gate` prints SKIP, `page` alerts and every other check
prints SKIP. When the gate itself fails (no password, a refusal, no cookie), `gate` alerts and every other check prints SKIP.
"""
import calendar
import datetime
import http.client
import importlib.util
import json
import os
import re
import ssl
import sys
import time
import urllib.parse

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))

CHECKS = ("gate", "page", "sign-in", "status", "saved-copy", "host-signal", "host-check", "host-alerts", "weather", "task-checks", "decisions", "reading", "superset")
# The areas that have a task check, as the status call lists them, and the path of the check (under the screen's API).
TASK_CHECK_AREAS = (
    ("kpis", "/ocudocket/api/v1/kpis/task-checks"),
    ("lots/next-expiring", "/ocudocket/api/v1/lots/next-expiring/task-check"),
    ("humidity", "/ocudocket/api/v1/humidity/task-check"),
)
DECISIONS = "/ocudocket/api/v1/decisions"
SUPERSET_PAGE = "/superset/dashboard/late-shipments/"
# Each area of Superset that the proxy does not pass, one request each: sign-in, the user and role screens, SQL Lab and its API, the chart
# and dataset editors, the calls that change a chart or a dataset, and the list and by-number reads. Each answers 404 from the proxy.
SUPERSET_DOORS = (
    ("GET", "/login/", "login-page"),
    ("POST", "/api/v1/security/login", "login-api"),
    ("GET", "/users/list/", "users-screen"),
    ("GET", "/roles/list/", "roles-screen"),
    ("GET", "/sqllab/", "sqllab"),
    ("POST", "/api/v1/sqllab/execute/", "sqllab-execute"),
    ("GET", "/explore/", "chart-editor"),
    ("GET", "/tablemodelview/list/", "dataset-editor"),
    ("POST", "/api/v1/dataset/", "dataset-create"),
    ("PUT", "/api/v1/chart/1", "chart-update"),
    ("DELETE", "/api/v1/chart/1", "chart-delete"),
    ("GET", "/api/v1/dashboard/", "dashboard-list"),
    ("GET", "/api/v1/chart/", "chart-list"),
    ("GET", "/api/v1/database/", "database-list"),
    ("GET", "/api/v1/dataset/", "dataset-list"),
    ("GET", "/superset/dashboard/1/", "dashboard-1"),
    ("GET", "/api/v1/dashboard/1", "dashboard-api-1"),
    ("POST", "/api/v1/chart/data", "chart-other"),
)
SUPERSET_QUERIES = os.path.join(HERE, "superset-queries.json")
TRIES = 3
FRESH_TRIES = 9
SAVED_COPY_LIMIT = 129600
HOST_CHECK_LIMIT = 600
WEATHER_AGE_LIMIT = 3600
WEATHER_RUN = 3
WEATHER_RUN_AGE = 1800
READING_AGE_LIMIT = 3600
MAX_LISTED = 3
MAX_BODY = 1 << 20
HTTP_DATE = re.compile(r"(?:Mon|Tue|Wed|Thu|Fri|Sat|Sun), ([0-9]{2}) (Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec) ([0-9]{4}) ([0-9]{2}):([0-9]{2}):([0-9]{2}) GMT")
MONTHS = ("Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")
INSTANT = re.compile(r"([0-9]{4})-([0-9]{2})-([0-9]{2})T([0-9]{2}):([0-9]{2}):([0-9]{2})Z")


def whole_seconds(name, default, minimum):
    value = os.environ.get(name, "")
    if re.fullmatch(r"[0-9]{1,6}", value) is None or int(value) < minimum:
        return default
    return int(value)


class Answer:
    def __init__(self, status, headers, cookies, body):
        self.status = status
        self.headers = headers
        self.cookies = cookies
        self.body = body

    def proxy(self):
        return self.headers.get("x-ocudocket-proxy")

    def json(self):
        try:
            return json.loads(self.body.decode("utf-8"))
        except (ValueError, RecursionError):
            return None


class Client:
    def __init__(self, base, insecure):
        parts = urllib.parse.urlsplit(base)
        self.scheme = parts.scheme
        self.host = parts.hostname
        self.port = parts.port
        self.timeout = whole_seconds("DEMO_OUTSIDE_TIMEOUT", 20, 1)
        self.pause = whole_seconds("DEMO_OUTSIDE_PAUSE", 15, 0)
        self.cookie = None
        self.context = None
        if self.scheme == "https":
            self.context = ssl.create_default_context()
            if insecure:
                self.context.check_hostname = False
                self.context.verify_mode = ssl.CERT_NONE

    def once(self, method, path, headers=None, body=None):
        """One request: an Answer, or None when no HTTP answer came."""
        sent = {"Accept": "application/json, text/html"}
        if self.cookie is not None:
            sent["Cookie"] = "ocudocket_gate=" + self.cookie
        sent.update(headers or {})
        payload = None
        if body is not None:
            payload = body.encode("utf-8")
        elif method == "POST":
            payload = b""
        connection = None
        try:
            if self.scheme == "https":
                connection = http.client.HTTPSConnection(self.host, self.port, timeout=self.timeout, context=self.context)
            else:
                connection = http.client.HTTPConnection(self.host, self.port, timeout=self.timeout)
            connection.request(method, path, body=payload, headers=sent)
            response = connection.getresponse()
            data = response.read(MAX_BODY)
            headers_in = {}
            for name, value in response.getheaders():
                headers_in[name.lower()] = value
            cookies = response.msg.get_all("Set-Cookie") or []
            return Answer(response.status, headers_in, cookies, data)
        except Exception:
            return None
        finally:
            if connection is not None:
                try:
                    connection.close()
                except Exception:
                    pass

    def call(self, method, path, headers=None, body=None):
        """A request with retries: the last answer, or None when no try got one."""
        seen = None
        for attempt in range(TRIES):
            if attempt:
                time.sleep(self.pause)
            answer = self.once(method, path, headers, body)
            if answer is not None:
                seen = answer
                if answer.status < 500:
                    return answer
        return seen

    def page(self, path):
        """The screen's page. Returns (kind, answer): ok, install, gate, fresh (still starting), bad or none."""
        bad = 0
        fresh = 0
        last = None
        while True:
            answer = self.once("GET", path)
            if answer is not None:
                last = answer
                kind = answer.proxy()
                if answer.status == 200 and kind is None:
                    return "ok", answer
                if kind == "gate":
                    return "gate", answer
                if kind == "install":
                    return "install", answer
                if kind == "fresh":
                    fresh += 1
                elif answer.status < 500:
                    return "bad", answer
                else:
                    bad += 1
            else:
                bad += 1
            if fresh >= FRESH_TRIES:
                return "fresh", last
            if bad >= TRIES:
                return ("bad", last) if last is not None else ("none", None)
            time.sleep(self.pause)


def instant(value):
    """An Instant (YYYY-MM-DDTHH:MM:SSZ) as whole seconds since 1970, or None."""
    m = INSTANT.fullmatch(value) if isinstance(value, str) else None
    if m is None:
        return None
    try:
        moment = datetime.datetime(*[int(g) for g in m.groups()])
    except ValueError:
        return None
    return calendar.timegm(moment.timetuple())


def http_date(value):
    """An HTTP date (Thu, 03 Dec 2026 15:22:00 GMT) as whole seconds since 1970, or None."""
    m = HTTP_DATE.fullmatch(value) if isinstance(value, str) else None
    if m is None:
        return None
    try:
        moment = datetime.datetime(int(m.group(3)), MONTHS.index(m.group(2)) + 1, int(m.group(1)), int(m.group(4)), int(m.group(5)), int(m.group(6)))
    except ValueError:
        return None
    return calendar.timegm(moment.timetuple())


def is_count(value):
    return isinstance(value, int) and not isinstance(value, bool) and value >= 0


class Report:
    def __init__(self):
        self.rows = {}

    def put(self, check, verdict, text=""):
        self.rows[check] = (verdict, text)

    def has(self, check):
        return check in self.rows

    def lines(self):
        out = []
        for check in CHECKS:
            verdict, text = self.rows.get(check, ("SKIP", "not reached"))
            out.append(("%s %s %s" % (verdict, check, text)).rstrip())
        return out

    def alerts(self):
        return sum(1 for verdict, _ in self.rows.values() if verdict == "ALERT")


def skip_rest(report, reason, only=None):
    for check in CHECKS:
        if (only is None or check in only) and not report.has(check):
            report.put(check, "SKIP", reason)


def open_gate(client, report):
    """The gate check. Returns "open", "none" (no HTTP answer) or "closed"."""
    password = os.environ.get("DEMO_GATE_PASSWORD", "")
    if password == "":
        report.put("gate", "ALERT", "no gate password is set")
        return "closed"
    if not password.isascii() or not password.isprintable():
        report.put("gate", "ALERT", "the gate password has a character that is not printable ASCII")
        return "closed"
    answer = client.call("POST", "/_demo/gate", {"X-OcuDocket-Gate": password})
    if answer is None:
        return "none"
    if answer.status != 204:
        report.put("gate", "ALERT", "the gate answered %d" % answer.status)
        return "closed"
    for line in answer.cookies:
        m = re.match(r"ocudocket_gate=([A-Za-z0-9]+)(;|$)", line)
        if m:
            client.cookie = m.group(1)
            report.put("gate", "PASS")
            return "open"
    report.put("gate", "ALERT", "the gate gave no cookie")
    return "closed"


def check_sign_in(client, report):
    """Signs in as the shared account. Returns the token, or None after an ALERT."""
    form = client.call("GET", "/ocudocket/sign-in.json")
    if form is None or form.status != 200:
        report.put("sign-in", "ALERT", "sign-in.json answered %s" % ("nothing" if form is None else form.status))
        return None
    data = form.json()
    if not (isinstance(data, dict) and data.get("demo") is True and isinstance(data.get("name"), str)
            and isinstance(data.get("password"), str) and data["name"] != "" and data["password"] != ""):
        report.put("sign-in", "ALERT", "sign-in.json is not the demo form")
        return None
    body = json.dumps({"user": data["name"], "password": data["password"]})
    login = client.call("POST", "/ocudocket/api/login", {"Content-Type": "application/json"}, body)
    if login is None or login.status != 200:
        report.put("sign-in", "ALERT", "the login answered %s" % ("nothing" if login is None else login.status))
        return None
    token = (login.json() or {}).get("access_token") if isinstance(login.json(), dict) else None
    if not isinstance(token, str) or token == "" or "\n" in token or "\r" in token:
        report.put("sign-in", "ALERT", "the login gave no token")
        return None
    report.put("sign-in", "PASS")
    return token


class Status:
    """What the status call gave: serverTime and capturedAt as seconds (None when absent), the feature list, whether nothing is due
    (startsFreshAt present and null), restoredAt as seconds, and the envelope's dataset and asOf."""

    def __init__(self):
        self.server = None
        self.captured_at = None
        self.captured_null = False
        self.features = []
        self.nothing_due = None
        self.restored_at = None
        self.dataset = None
        self.as_of = None
        self.ok = False


def check_status(client, report, token):
    """The status call. Returns a Status."""
    result = Status()
    answer = client.call("GET", "/ocudocket/api/v1/status", {"Authorization": "Bearer " + token})
    if answer is None or answer.status != 200:
        report.put("status", "ALERT", "the status call answered %s" % ("nothing" if answer is None else answer.status))
        return result
    body = answer.json()
    data = body.get("data") if isinstance(body, dict) else None
    if not isinstance(data, dict):
        report.put("status", "ALERT", "the status answer has no data")
        return result
    server = instant(data.get("serverTime"))
    features = data.get("features")
    captured_given = "capturedAt" in data
    captured = data.get("capturedAt")
    captured_at = instant(captured)
    ok = server is not None and isinstance(features, list) and captured_given and (captured is None or captured_at is not None)
    if ok:
        report.put("status", "PASS")
    else:
        report.put("status", "ALERT", "the status answer is not shaped as the contract says")
    result.ok = ok
    result.server = server
    result.captured_at = captured_at if captured is not None else None
    result.captured_null = result.captured_at is None
    result.features = [f for f in features if isinstance(f, str)] if isinstance(features, list) else []
    if "startsFreshAt" in data:
        result.nothing_due = data["startsFreshAt"] is None
    result.restored_at = instant(data.get("restoredAt"))
    for key, name in (("dataset", "dataset"), ("as_of", "asOf")):
        value = body.get(name) if isinstance(body, dict) else None
        setattr(result, key, value if isinstance(value, str) else None)
    return result


def check_saved_copy(report, server, captured_at, captured_null):
    if server is None:
        report.put("saved-copy", "SKIP", "no server time")
    elif captured_null:
        report.put("saved-copy", "ALERT", "there is no saved copy")
    elif server - captured_at > SAVED_COPY_LIMIT:
        report.put("saved-copy", "ALERT", "the saved copy is %d s older than the answer, limit %d s" % (server - captured_at, SAVED_COPY_LIMIT))
    else:
        report.put("saved-copy", "PASS")


def read_signal(client, report):
    """The host signal. Returns (the object, the seconds of the answer's Date header or None), or (None, None) after an ALERT."""
    answer = client.call("GET", "/_demo/outside.json")
    if answer is None or answer.status != 200:
        report.put("host-signal", "ALERT", "the host signal answered %s" % ("nothing" if answer is None else answer.status))
        return None, None
    data = answer.json()
    ok = isinstance(data, dict) and instant(data.get("written")) is not None and is_count(data.get("alerts")) and is_count(data.get("weatherFailedRun"))
    if ok:
        for key in ("gatewayStartedAt", "weatherLastOk", "weatherFailedSince"):
            if key not in data or (data[key] is not None and instant(data[key]) is None):
                ok = False
    if not ok:
        report.put("host-signal", "ALERT", "the host signal is not shaped as expected")
        return None, None
    report.put("host-signal", "PASS")
    return data, http_date(answer.headers.get("date"))


def check_host(report, server, signal, answered_at):
    if signal is None:
        skip_rest(report, "no host signal", ("host-check", "host-alerts", "weather"))
        return
    now = server if server is not None else answered_at
    if now is None:
        report.put("host-check", "SKIP", "no server time and no usable Date header")
    else:
        age = now - instant(signal["written"])
        if age > HOST_CHECK_LIMIT:
            report.put("host-check", "ALERT", "the host signal is %d s old, limit %d s" % (age, HOST_CHECK_LIMIT))
        else:
            report.put("host-check", "PASS")
    if signal["alerts"] > 0:
        report.put("host-alerts", "ALERT", "%d active" % signal["alerts"])
    else:
        report.put("host-alerts", "PASS")


def check_weather(report, server, features, signal):
    if "humidity" not in features:
        report.put("weather", "SKIP", "the status call lists no humidity feature")
        return
    if signal is None:
        report.put("weather", "SKIP", "no host signal")
        return
    if server is None:
        report.put("weather", "SKIP", "no server time")
        return
    marks = [instant(signal[k]) for k in ("weatherLastOk", "gatewayStartedAt") if signal[k] is not None]
    if not marks:
        report.put("weather", "ALERT", "no weather answer and no gateway start are known")
        return
    age = server - max(marks)
    if age > WEATHER_AGE_LIMIT:
        report.put("weather", "ALERT", "the newest weather answer or gateway start is %d s old, limit %d s" % (age, WEATHER_AGE_LIMIT))
        return
    if signal["weatherFailedRun"] >= WEATHER_RUN and signal["weatherFailedSince"] is not None:
        span = server - instant(signal["weatherFailedSince"])
        if span >= WEATHER_RUN_AGE:
            report.put("weather", "ALERT", "%d weather answers in a row failed for %d s" % (signal["weatherFailedRun"], span))
            return
    report.put("weather", "PASS")


def load_expected():
    """demo/expected-count.py, loaded by path (its name holds a hyphen)."""
    spec = importlib.util.spec_from_file_location("expected_count", os.path.join(HERE, "expected-count.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def whole_count(value):
    """The count of a decision list: an integer, or a string of digits, as a number; else None."""
    if isinstance(value, bool):
        return None
    if isinstance(value, int):
        return value if value >= 0 else None
    return int(value) if isinstance(value, str) and re.fullmatch(r"[0-9]{1,9}", value) else None


def task_check_rows(check):
    """(task, compared, differs, rows) of one TaskCheck, or None when the object is not shaped as the contract says."""
    if not isinstance(check, dict) or isinstance(check.get("task"), bool) or not isinstance(check.get("task"), int):
        return None
    if not isinstance(check.get("compared"), bool) or not isinstance(check.get("rows"), list):
        return None
    rows = check["rows"]
    if not all(isinstance(row, dict) for row in rows):
        return None
    return check["task"], check["compared"], sum(1 for row in rows if row.get("mark") == "differs"), len(rows)


def listed_text(problems):
    shown = problems[:MAX_LISTED]
    extra = len(problems) - len(shown)
    return "; ".join(shown) + (" and %d more" % extra if extra > 0 else "")


def check_task_checks(client, report, token, status):
    """The task checks of the areas the status call lists. Returns the humidity answer's data (a dict), or None."""
    problems = []
    checks = 0
    rows = 0
    asked = 0
    humidity = None
    for area, path in TASK_CHECK_AREAS:
        if area not in status.features:
            continue
        asked += 1
        answer = client.call("GET", path, {"Authorization": "Bearer " + token})
        if answer is None or answer.status != 200:
            problems.append("%s answered %s" % (area, "nothing" if answer is None else answer.status))
            continue
        body = answer.json()
        data = body.get("data") if isinstance(body, dict) else None
        if area == "humidity":
            humidity = data if isinstance(data, dict) else None
            data = data.get("check") if isinstance(data, dict) else None
        if area == "kpis":
            found = data if isinstance(data, list) else []
        else:
            found = [data] if isinstance(data, dict) else []
        parsed = [task_check_rows(check) for check in found]
        if not parsed or any(entry is None for entry in parsed):
            problems.append("%s is not shaped as the contract says" % area)
            continue
        for task, compared, differs, count in parsed:
            checks += 1
            rows += count
            if not compared:
                problems.append("task %d not compared" % task)
            elif differs:
                problems.append("task %d %d differs" % (task, differs))
    if not asked:
        report.put("task-checks", "SKIP", "the status call lists no area with a task check")
    elif problems:
        report.put("task-checks", "ALERT", listed_text(problems))
    else:
        report.put("task-checks", "PASS", "%d task checks, %d rows" % (checks, rows))
    return humidity


def check_decisions(client, report, token, status):
    """The open-decision count against the expected files of the loaded kinds, while nothing is due."""
    if status.nothing_due is not True:
        report.put("decisions", "SKIP", "a change waits for the reset" if status.nothing_due is False else "the status call gave no startsFreshAt")
        return
    if "decisions" not in status.features:
        report.put("decisions", "SKIP", "the status call lists no decisions feature")
        return
    try:
        expected = load_expected()
        want = expected.open_decisions(os.path.dirname(HERE), status.dataset or "", status.as_of or "", status.features)
    except ValueError:
        report.put("decisions", "ALERT", "the status answer names no usable dataset and date")
        return
    except Exception as error:  # noqa: BLE001  (a missing reader or a missing folder is an alert, never a lost run)
        report.put("decisions", "ALERT", str(error) if type(error).__name__ == "NoExpected" else "the expected files could not be read")
        return
    answer = client.call("GET", DECISIONS, {"Authorization": "Bearer " + token})
    if answer is None or answer.status != 200:
        report.put("decisions", "ALERT", "the decision list answered %s" % ("nothing" if answer is None else answer.status))
        return
    body = answer.json()
    data = body.get("data") if isinstance(body, dict) else None
    count = data.get("count") if isinstance(data, dict) else None
    got = whole_count(count.get("value")) if isinstance(count, dict) else None
    if got is None:
        report.put("decisions", "ALERT", "the decision list has no count")
    elif got != want:
        report.put("decisions", "ALERT", "%d open, expected %d" % (got, want))
    else:
        report.put("decisions", "PASS")


def check_reading(report, status, humidity, asked):
    """The age of the live humidity reading: the latest of its dataTime, restoredAt and capturedAt against serverTime."""
    if "humidity" not in status.features:
        report.put("reading", "SKIP", "the status call lists no humidity feature")
        return
    if not asked or humidity is None:
        report.put("reading", "SKIP", "the humidity task check gave no usable answer")
        return
    if status.server is None:
        report.put("reading", "SKIP", "no server time")
        return
    live = humidity.get("live")
    marks = [instant(live.get("dataTime")) if isinstance(live, dict) else None, status.restored_at, status.captured_at]
    marks = [m for m in marks if m is not None]
    if not marks:
        report.put("reading", "ALERT", "no live reading, restore or capture time is known")
        return
    age = status.server - max(marks)
    if age > READING_AGE_LIMIT:
        report.put("reading", "ALERT", "the newest live reading, restore or capture is %d s old, limit %d s" % (age, READING_AGE_LIMIT))
    else:
        report.put("reading", "PASS")


def recorded_requests():
    """The report's own chart-data requests, read from demo/superset-queries.json: {name: (path with its query, body)}, or None."""
    try:
        with open(SUPERSET_QUERIES, encoding="utf-8") as handle:
            listed = json.load(handle)["requests"]
        return {entry["name"]: (entry["path"], entry["body"]) for entry in listed}
    except (OSError, ValueError, KeyError, TypeError):
        return None


def check_superset(client, report):
    """The Superset report opens and reads for a visitor with the gate cookie, and every area it does not pass answers 404 from the proxy."""
    def stop(name, status):
        report.put("superset", "ALERT", "%s %s" % (name, "none" if status is None else status))

    page = client.call("GET", SUPERSET_PAGE, {"Accept": "text/html"})
    if page is None or page.status != 200 or page.proxy() is not None or b"<html" not in page.body[:4096].lower():
        return stop("page", None if page is None else page.status)
    charts = client.call("GET", "/api/v1/dashboard/late-shipments/charts")
    if charts is None or charts.status != 200 or not isinstance(charts.json(), dict) or not charts.json().get("result"):
        return stop("charts", None if charts is None else charts.status)
    datasets = client.call("GET", "/api/v1/dashboard/late-shipments/datasets")
    sets = datasets.json() if datasets is not None and datasets.status == 200 else None
    if not (isinstance(sets, dict) and isinstance(sets.get("result"), list) and sets["result"] and isinstance(sets["result"][0], dict) and isinstance(sets["result"][0].get("id"), int)):
        return stop("datasets", None if datasets is None else datasets.status)
    recorded = recorded_requests()
    if recorded is None or "ranked" not in recorded or "filter-values" not in recorded:
        return stop("queries", None)
    path, body = recorded["ranked"]
    data = client.call("POST", path, {"Content-Type": "application/json"}, body)
    parsed = data.json() if data is not None and data.status == 200 else None
    rows = parsed["result"][0].get("data") if isinstance(parsed, dict) and isinstance(parsed.get("result"), list) and parsed["result"] and isinstance(parsed["result"][0], dict) else None
    if not isinstance(rows, list) or not rows:
        return stop("chart-data", None if data is None else data.status)
    try:
        columns = json.loads(recorded["filter-values"][1])["queries"][0]["columns"]
    except (ValueError, KeyError, IndexError, TypeError):
        return stop("queries", None)
    column_only = json.dumps({"datasource": {"id": sets["result"][0]["id"], "type": "table"}, "force": False, "queries": [{"columns": columns, "metrics": [], "row_limit": 10}], "result_format": "json", "result_type": "full"})
    for method, path, name in SUPERSET_DOORS:
        sends = method in ("POST", "PUT")
        answer = client.call(method, path, {"Content-Type": "application/json"} if sends else None, (column_only if name == "chart-other" else "{}") if sends else None)
        if answer is None or answer.status != 404 or answer.proxy() != "refused" or b'"result"' in answer.body or b'"ids"' in answer.body:
            return stop(name, None if answer is None else answer.status)
    report.put("superset", "PASS")


def run(client, superset=True):
    report = Report()
    gate = open_gate(client, report)
    if gate == "none":
        report.put("gate", "SKIP", "no answer")
        report.put("page", "ALERT", "the demo does not answer")
        skip_rest(report, "no answer")
        return report
    if gate == "closed":
        skip_rest(report, "the gate did not open")
        return report

    kind, answer = client.page("/ocudocket/")
    if kind == "ok":
        report.put("page", "PASS")
    elif kind == "install":
        report.put("page", "PASS")
        skip_rest(report, "the daily install is under way", ("sign-in", "status", "saved-copy"))
    elif kind == "gate":
        report.put("gate", "ALERT", "the gate page answered although the cookie was sent")
        report.put("page", "SKIP", "the gate page answered")
        skip_rest(report, "the gate page answered", ("sign-in", "status", "saved-copy"))
    elif kind == "fresh":
        report.put("page", "ALERT", "the page was still starting after %d tries" % FRESH_TRIES)
    elif kind == "none":
        report.put("page", "ALERT", "the demo does not answer")
    else:
        report.put("page", "ALERT", "the page answered %d" % answer.status)

    status = Status()
    humidity = None
    asked_humidity = False
    if not report.has("sign-in"):
        if kind != "ok":
            skip_rest(report, "the page did not pass", ("sign-in", "status", "saved-copy"))
        else:
            token = check_sign_in(client, report)
            if token is None:
                skip_rest(report, "sign-in failed", ("status", "saved-copy"))
            else:
                status = check_status(client, report, token)
                try:
                    if report.rows["status"][0] == "ALERT":
                        skip_rest(report, "the status call failed", ("saved-copy",))
                    else:
                        asked_humidity = "humidity" in status.features
                        humidity = check_task_checks(client, report, token, status)
                        check_decisions(client, report, token, status)
                finally:
                    client.once("POST", "/ocudocket/api/logout", {"Authorization": "Bearer " + token})
    if not report.has("saved-copy"):
        check_saved_copy(report, status.server, status.captured_at, status.captured_null)

    signal, answered_at = read_signal(client, report)
    check_host(report, status.server, signal, answered_at)
    check_weather(report, status.server, status.features, signal)
    if report.has("task-checks"):
        check_reading(report, status, humidity, asked_humidity)
    else:
        skip_rest(report, "the daily install is under way" if kind == "install" else "no status answer", ("task-checks", "decisions", "reading"))
    if superset and kind == "install":
        report.put("superset", "SKIP", "the daily install is under way")
    elif superset:
        check_superset(client, report)
    else:
        report.put("superset", "SKIP", "off")
    return report


def usage():
    sys.stderr.write("usage: DEMO_GATE_PASSWORD=<password> python3 -I demo/outside-check.py [--insecure] [--no-superset] <base-url>\n")
    return 2


def main(argv):
    insecure = False
    superset = True
    bases = []
    for arg in argv[1:]:
        if arg == "--insecure":
            insecure = True
        elif arg == "--no-superset":
            superset = False
        elif arg.startswith("-"):
            return usage()
        else:
            bases.append(arg)
    if len(bases) != 1:
        return usage()
    try:
        parts = urllib.parse.urlsplit(bases[0])
        port = parts.port
    except ValueError:
        return usage()
    if parts.scheme not in ("http", "https") or not parts.hostname or parts.path not in ("", "/") or parts.query or parts.fragment or parts.username or port == 0:
        return usage()
    report = run(Client(bases[0], insecure), superset)
    lines = report.lines() + ["alerts=%d" % report.alerts()]
    text = "\n".join(lines) + "\n"
    sys.stdout.write(text)
    sys.stdout.flush()
    summary = os.environ.get("GITHUB_STEP_SUMMARY", "")
    if summary:
        try:
            with open(summary, "a", encoding="utf-8") as handle:
                handle.write(text)
        except OSError:
            pass
    return 1 if report.alerts() else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
