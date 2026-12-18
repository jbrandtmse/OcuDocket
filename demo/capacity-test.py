#!/usr/bin/env python3
"""The capacity test of the online demo: ten visitors, the dashboards' license units and the full license, measured from a workstation.

    DEMO_GATE_PASSWORD=<password> DEMO_CAPACITY_SAMPLE=<command> [DEMO_CAPACITY_HOLD=<command>] \\
        python3 -I demo/capacity-test.py [--insecure] <base-url> visitors|sessions|basic|busy [options]

<base-url> is the demo's address, scheme and host only (https://demo.ocudocket.com). --insecure accepts any certificate without
checking it, and is for tests against a local authority only. Python 3.9 or later, standard library only. Run it against the gated demo
or a throwaway stack only: it opens many sessions and, for `busy`, takes every free license unit for about two minutes.

Inputs, from the environment and nowhere else:
  DEMO_GATE_PASSWORD   the gate's password, as for demo/outside-check.py (whose Client, Answer, open_gate and check_sign_in this tool
                       loads by path). It is never printed.
  DEMO_CAPACITY_SAMPLE a command, split into words, that prints the sample lines of `bash demo/units.sh` (UNITS, LICENSE, HOLDER,
                       MEMORY, INSTALL and SAMPLE lines; MEMORY is `iris_mib=<n> superset_mib=<n|none> host_available_mib=<n|unknown>`
                       and INSTALL is `hour=<h|none> now=<UTC hour> window=<yes|no>`); a sample that fails is tried up to 3 times, 2 s apart (a reading session needs a unit
                       itself). Required. This tool never runs ssh itself; the command is the caller's:
                         on a local stack, run from the stack's folder:      DEMO_CAPACITY_SAMPLE="bash demo/units.sh"
                         on the host, from a workstation:                    DEMO_CAPACITY_SAMPLE="ssh <host> 'cd <dir> && bash demo/units.sh'"
  DEMO_CAPACITY_HOLD   the same kind of command for `bash demo/units.sh hold --fill <seconds>`, which takes every free license unit
                       and prints HELD <n> when it has them. Required by `busy` only:
                         on a local stack, run from the stack's folder:      DEMO_CAPACITY_HOLD="bash demo/units.sh hold --fill 90"
                         on the host, from a workstation:                    DEMO_CAPACITY_HOLD="ssh <host> 'cd <dir> && bash demo/units.sh hold --fill 90'"
  DEMO_OUTSIDE_PAUSE, DEMO_OUTSIDE_TIMEOUT  for tests only, as for demo/outside-check.py.

The measurements (every one samples before, settled by three equal unit readings 2 s apart for at most 60 s, at each step, and after):
  visitors [--count 10] [--dashboards 4] [--seconds 60] [--superset 0]
        Runs the visitors at once for the seconds, the first --dashboards of them on the dashboard, with the sampler every 5 s. With
        --superset <n> the first n visitors also open the Superset report (its page, its chart and dataset lists by name) and post
        the names-only queries of its three charts and one filtered query; an answer that is not a 200 with a row is refused as for
        any call. RESULT visitors then also holds superset_mib_peak and host_available_min_mib (recordings: the memory check below
        reads the instance's memory only). Halfway
        through, while they run, an eleventh visitor signs in and asks the page and the status. Checks: visitors (with at least one
        reading taken while they ran), memory, eleventh. A visitor opens the gate, GET /ocudocket/ and the files its
        index.html names, GET /ocudocket/sign-in.json, the token sign-in POST /ocudocket/api/login, GET the status every 2 s, GET the
        KPIs once and POST the logout; a dashboard visitor also GETs the viewer (with the cookies its sign-in set) and the viewer's
        SVG page. As the screen's shell does, a 401 from the status or the KPIs call refreshes the token once (POST
        /ocudocket/api/refresh with the login's refresh token and no Authorization header) or, when the refresh is refused with a 401,
        signs in again with the shared account (sign-in.json is read again) and repeats the call once. A call whose repeat answers 2xx
        is counted as refreshed, not refused; any other answer to the repeat, a 401 included, is refused. As in the shell, the logout
        is sent once and a 401 to it (the token has expired) counts as signed out.
        RESULT visitors count dashboards superset units_before units_peak holders_peak mem_peak_mib superset_mib_peak
                       host_available_min_mib refused refreshed seconds
  sessions [--counts 10,30] [--hold-max 600] [--skip-abandon | --only-abandon] [--keep <seconds>]
        For each count, opens that many dashboard sessions from this address (each its own sign-in) and holds them open together,
        reads units and holders after the 1st, 2nd, 5th, 10th and every 5th after that, and records the first session whose viewer
        did not open. Then it signs them all out (a sign-out refused with a 401 refreshes the token once and is sent again, so that it
        ends the sign-in, as a tab whose polls kept its token fresh would) and reads every 5 s until the units are back at the baseline
        or --hold-max passes,
        then opens one session and drops it with no sign-out and reads the same way. --keep holds the last count's sessions open that
        many seconds more, checking every 5 s that their viewers still open.
        An abandoned session whose viewer did not open is FAIL sessions. The first sample says whether the daily install's window is on
        (units.sh's INSTALL line, window=yes; a sample with no INSTALL line counts as on): then nothing is opened and the run prints
        FAIL install-hour and exits 1. The run ends with the check units-back: a settled reading equal to the settled baseline within
        --hold-max seconds.
        RESULT sessions count units holders shared first_refused status busy maxcon; RESULT step k units holders;
        RESULT hold end=signout|abandoned seconds; RESULT keep at open of units
  basic [--calls 20] [--hold-max 15]
        HTTP Basic status calls as the shared account, sampled after each, once no unit of the shared account is held (it waits for
        one to go, as busy does). A recording for the Contest Planner: the verdict is never a FAIL, but a status call that does not
        answer 200 is FAIL basic (nothing was measured).
        RESULT basic units_before units_peak units_after holder held_seconds verdict=moment|held
  busy [--hold-max 300]
        Refuses to run inside the daily install's window and ends with units-back, as sessions does. Starts DEMO_CAPACITY_HOLD and waits for HELD <n> (with the baseline's units apart from the reading session's own, n must make
        the enforced units; nothing can be read while every unit is held), then a new dashboard
        visitor asks the user portal's Home page and the viewer: each must answer the proxy's busy page (503, X-OcuDocket-Proxy: busy,
        Cache-Control: no-store). The other viewer paths' statuses are recorded. A new visitor must still get the screen, the login and
        the status (200 each). Waits for the hold to end and reads the units back at the baseline. Checks: busy, screen-when-full.

When busy's hold command ends, or prints FAIL, with no HELD <n>, the line FAIL busy the hold command did not print HELD is followed by
one RESULT hold-line <text> for each of the hold's last 20 stdout lines (masked first, then cut at 200 characters) and by
RESULT hold-end exit=<code|running> seconds=<waited> lines=<n> (the exit code once the hold's stdout has closed and it has exited, within about 7 s, else running; n counts
every stdout line read by then). The hold's stderr is not read, and its environment has no DEMO_GATE_PASSWORD. A hold-line is the hold
command's own text, masked for addresses only, so the promise below that the output holds no secret rests on a hold command that prints
none: demo/units.sh prints fixed words and counts.

Every measurement prints RESULT baseline units=<n> settled=yes|no for its starting reading (no when the units did not settle in 60 s).

Every address the run prints is masked: 127.x.x.x as <loopback>, any other IPv4 or IPv6 literal as <address>.

Output: one RESULT <measurement> key=value ... line for each result, one line per check, then a last line failed=<n>:

    PASS <check> <count>  |  FAIL <check> <text>

The check `gate` comes first; when it fails every later check prints FAIL <check> no control. Exit codes: 0 no check failed, 1 one did,
2 a usage error (a missing sample command, or a missing hold command for busy, a bad address, an unknown subcommand or option, a
second address). The output holds fixed words, check names, counts, statuses, holders (<account>@<address>, the address masked) and numbers: never a
secret (the gate's password or cookie, the shared account's password, a token or a session cookie) and never the body of
sign-in.json or of a login answer.
"""
import base64
import importlib.util
import json
import os
import re
import shlex
import subprocess
import sys
import threading
import time
import urllib.parse

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("outside_check", os.path.join(HERE, "outside-check.py"))
oc = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(oc)

SCREEN = "/ocudocket/"
STATUS = "/ocudocket/api/v1/status"
KPIS = "/ocudocket/api/v1/kpis"
LOGIN = "/ocudocket/api/login"
REFRESH = "/ocudocket/api/refresh"
LOGOUT = "/ocudocket/api/logout"
HOME = "/csp/sc/_DeepSee.UserPortal.Home.zen"
VIEWER = "/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD=OcuDocket/OcuDocket%20KPIs.dashboard"
SVG = "/csp/sc/%25ZEN.SVGComponent.svgPage.cls"
SCRIPT = "/csp/sc/zenutils.js"
IMAGE = "/csp/sc/deepsee/ds2_clock_44.png"
BROKER = "/csp/sc/%25CSP.Broker.cls"
FIELD = b"IRISPassword"
MEMORY_LIMIT_MIB = 4096
SAMPLE_EVERY = 5
POLL_EVERY = 2
SETTLE_READS = 3
SETTLE_SECONDS = 60
CLEAR_SECONDS = 420
SAMPLE_TIMEOUT = 120
SAMPLE_TRIES = 3
SUPERSET_PAGE = "/superset/dashboard/late-shipments/"
SUPERSET_CHARTS = "/api/v1/dashboard/late-shipments/charts"
SUPERSET_DATASETS = "/api/v1/dashboard/late-shipments/datasets"
SUPERSET_DATA = "/api/v1/chart/data"
CHECKS = {
    "visitors": ("gate", "visitors", "memory", "eleventh"),
    "sessions": ("gate", "sessions", "units-back"),
    "basic": ("gate", "basic"),
    "busy": ("gate", "busy", "screen-when-full", "units-back"),
}
OPTIONS = {
    "visitors": {"--count": int, "--dashboards": int, "--seconds": int, "--superset": int},
    "sessions": {"--counts": str, "--hold-max": int, "--keep": int, "--skip-abandon": None, "--only-abandon": None},
    "basic": {"--calls": int, "--hold-max": int},
    "busy": {"--hold-max": int},
}

# An address never leaves this tool unmasked: 127.x.x.x is <loopback>, any other IPv4 or IPv6 literal is <address> (demo/units.sh masks
# the same way at the source).
_LOOPBACK = re.compile(r"(^|[^0-9.])127(\.[0-9]{1,3}){3}")
_IPV4 = re.compile(r"(^|[^0-9.])[0-9]{1,3}(\.[0-9]{1,3}){3}")
_IPV6 = re.compile(r"[0-9A-Fa-f]*:[0-9A-Fa-f:]*:[0-9A-Fa-f]*(?:<(?:address|loopback)>)?(?:%[A-Za-z0-9_.-]+)?")


def mask_addresses(text):
    text = _LOOPBACK.sub(r"\1<loopback>", text)
    text = _IPV4.sub(r"\1<address>", text)
    return _IPV6.sub("<address>", text)


class Door(oc.Client):
    """The outside check's client with a cookie jar of its own and the address a browser would send as Origin on a POST."""

    def __init__(self, base, insecure):
        super().__init__(base, insecure)
        self.origin = base.rstrip("/")
        self.jar = {}
        self.refresh_token = None

    def cookie_header(self, path):
        parts = []
        if self.cookie is not None:
            parts.append("ocudocket_gate=" + self.cookie)
        for (cpath, name), value in self.jar.items():
            if path.startswith(cpath):
                parts.append(name + "=" + value)
        return "; ".join(parts)

    def absorb(self, answer):
        for line in answer.cookies:
            fields = [f.strip() for f in line.split(";")]
            name, sep, value = fields[0].partition("=")
            if not sep or name == "ocudocket_gate":
                continue
            path = "/"
            gone = value == ""
            for field in fields[1:]:
                key, _, val = field.partition("=")
                if key.lower() == "path" and val.startswith("/"):
                    path = val
                if key.lower() == "max-age" and val.strip() in ("0", "-1"):
                    gone = True
            if gone:
                self.jar.pop((path, name), None)
            else:
                self.jar[(path, name)] = value

    def once(self, method, path, headers=None, body=None):
        sent = dict(headers or {})
        if method == "POST":
            sent.setdefault("Origin", self.origin)
        if "Cookie" not in sent:
            cookie = self.cookie_header(urllib.parse.urlsplit(path).path)
            if cookie:
                sent["Cookie"] = cookie
        answer = super().once(method, path, sent, body)
        if answer is not None:
            self.absorb(answer)
        return answer

    def call(self, method, path, headers=None, body=None):
        """As the outside check's call; a login that answers 200 also leaves its refresh token here (check_sign_in returns only the access token)."""
        answer = super().call(method, path, headers, body)
        if method == "POST" and path == LOGIN and answer is not None and answer.status == 200:
            self.refresh_token = token_of(answer.json(), "refresh_token")
        return answer


class SampleError(Exception):
    pass


class Sample:
    """One reading of demo/units.sh: units, holders, memory."""

    def __init__(self, consumed, available, enforced, maxcon, holders, mem, superset_mem=None, host_available=None, install=None):
        self.consumed = consumed
        self.available = available
        self.enforced = enforced
        self.maxcon = maxcon
        self.holders = holders
        self.mem = mem
        self.superset_mem = superset_mem
        self.host_available = host_available
        self.install = install or {}

    def in_install_window(self):
        """Whether the sample's INSTALL line says the daily install's window is on."""
        return self.install.get("window") == "yes"

    def held(self):
        """The holders that hold at least one unit, as {id: units}. Holders that share a masked id add their units."""
        held = {}
        for h in self.holders:
            if h["lu"] > 0:
                held[h["id"]] = held.get(h["id"], 0) + h["lu"]
        return held

    def holder_count(self):
        """How many holders hold at least one unit, one per HOLDER line."""
        return sum(1 for h in self.holders if h["lu"] > 0)

    def holder_text(self):
        held = self.held()
        if not held:
            return "none"
        return ",".join("%s=%d" % (re.sub(r"[^A-Za-z0-9@._:<>-]", "_", mask_addresses(k)), v) for k, v in sorted(held.items()))

    def account_units(self, account):
        return sum(v for k, v in self.held().items() if k.startswith(account + "@"))


def token_of(data, key):
    """A token from a login or refresh answer, or None when the answer holds none that can go in a header or a body."""
    value = data.get(key) if isinstance(data, dict) else None
    return value if isinstance(value, str) and value != "" and "\n" not in value and "\r" not in value else None


def signed_out(answer):
    """A logout's answer as the shell reads it: a 2xx, or a 401 (the token has expired), is signed out."""
    return answer is not None and (200 <= answer.status < 300 or answer.status == 401)


def number(value):
    return int(value) if isinstance(value, str) and re.fullmatch(r"[0-9]{1,9}", value) else None


def parse_sample(text):
    consumed = available = enforced = maxcon = mem = superset_mem = host_available = None
    install = {}
    holders = []
    for line in text.splitlines():
        words = line.split()
        if not words:
            continue
        pairs = dict(w.split("=", 1) for w in words[1:] if "=" in w)
        if words[0] == "UNITS":
            consumed, available, enforced = number(pairs.get("consumed")), number(pairs.get("available")), number(pairs.get("enforced"))
        elif words[0] == "LICENSE":
            maxcon = number(pairs.get("maxcon"))
        elif words[0] == "HOLDER" and len(words) >= 2:
            lu = number(pairs.get("lu"))
            holders.append({"id": mask_addresses(words[1]), "lu": lu if lu is not None else 0, "type": pairs.get("type", "")})
        elif words[0] == "MEMORY":
            mem = number(pairs.get("iris_mib"))
            superset_mem = number(pairs.get("superset_mib"))
            host_available = number(pairs.get("host_available_mib"))
        elif words[0] == "INSTALL":
            install = {"hour": pairs.get("hour", ""), "now": pairs.get("now", ""), "window": pairs.get("window", "")}
    if consumed is None or enforced is None:
        raise SampleError("the sample has no UNITS line")
    return Sample(consumed, available, enforced, maxcon, holders, mem, superset_mem, host_available, install)


def take_sample(command):
    """One sample, or a SampleError."""
    env = dict(os.environ)
    env.pop("DEMO_GATE_PASSWORD", None)
    done = None
    for attempt in range(SAMPLE_TRIES):
        if attempt:
            time.sleep(2)
        try:
            done = subprocess.run(command, env=env, capture_output=True, text=True, timeout=SAMPLE_TIMEOUT, stdin=subprocess.DEVNULL)
        except (OSError, subprocess.SubprocessError):
            raise SampleError("the sample command did not run")
        if done.returncode == 0:
            break
    if done.returncode != 0:
        raise SampleError("the sample command exited %d" % done.returncode)
    return parse_sample(done.stdout)


def settle(command, log):
    """Reads the units every 2 s until three readings in a row are equal, at most 60 s. Returns (sample, settled)."""
    last = None
    equal = 0
    began = time.monotonic()
    while True:
        sample = take_sample(command)
        log.append(sample)
        if last is not None and sample.consumed == last.consumed:
            equal += 1
        else:
            equal = 1
        last = sample
        if equal >= SETTLE_READS:
            return sample, True
        if time.monotonic() - began >= SETTLE_SECONDS:
            return sample, False
        time.sleep(2)


def baseline_result(out, sample, settled):
    """The starting reading of a measurement, and whether it settled."""
    out.result("baseline", units=sample.consumed, settled="yes" if settled else "no")


def wait_clear(command, sample, name):
    """Reads every 5 s, for at most CLEAR_SECONDS, until no unit of the account is held. Returns (sample, seconds waited, cleared)."""
    began = time.monotonic()
    while sample.account_units(name) > 0 and time.monotonic() - began < CLEAR_SECONDS:
        time.sleep(SAMPLE_EVERY)
        sample = take_sample(command)
    return sample, int(time.monotonic() - began), sample.account_units(name) == 0


class Out:
    """The lines of the run, printed as they come and counted."""

    def __init__(self):
        self.lock = threading.Lock()
        self.failed = 0
        self.no_control = False
        self.seen = set()

    def line(self, text):
        with self.lock:
            sys.stdout.write(mask_addresses(text) + "\n")
            sys.stdout.flush()

    def result(self, name, **pairs):
        self.line(("RESULT %s %s" % (name, " ".join("%s=%s" % kv for kv in pairs.items()))).rstrip())

    def passed(self, check, count):
        self.seen.add(check)
        self.line("PASS %s %s" % (check, count))

    def fail(self, check, text):
        self.failed += 1
        self.seen.add(check)
        self.line("FAIL %s %s" % (check, text))


class Visitor:
    """One visitor: its own door (gate cookie, token, cookies) and the calls of the screen, counted."""

    def __init__(self, base, insecure, name):
        self.door = Door(base, insecure)
        self.name = name
        self.token = None
        self.calls = []
        self.refused = []
        self.refreshed = 0
        self.viewer_open = None
        self.viewer_answer = None
        self.problem = None

    def note(self, label, answer, ok=None):
        status = answer.status if answer is not None else 0
        good = (200 <= status < 300) if ok is None else ok(answer)
        self.calls.append((label, status))
        if not good:
            self.refused.append((label, status))
        return good

    def gate_and_sign_in(self):
        report = oc.Report()
        state = oc.open_gate(self.door, report)
        if state != "open":
            self.problem = ("gate", report.rows.get("gate", ("", state))[1] or state)
            return False
        self.calls.append(("gate", 204))
        token = oc.check_sign_in(self.door, report)
        if token is None:
            self.problem = ("sign-in", report.rows.get("sign-in", ("", "no token"))[1])
            self.refused.append(("sign-in", 0))
            return False
        self.token = token
        self.calls.append(("sign-in", 200))
        return True

    def bearer(self):
        return {"Authorization": "Bearer " + self.token}

    def renew(self, sign_in_again=True):
        """What the screen's shell does with a 401: one refresh with the refresh token (no Authorization header); when the platform refuses
        it with a 401, the sign-in again from sign-in.json (unless sign_in_again is False). Returns True with a new token held, False when
        none could be had."""
        refresh = self.door.refresh_token
        if refresh is not None:
            body = json.dumps({"grant_type": "refresh_token", "refresh_token": refresh})
            answer = self.door.once("POST", REFRESH, {"Content-Type": "application/json"}, body)
            if answer is None or answer.status != 401:
                data = answer.json() if answer is not None and answer.status == 200 else None
                token = token_of(data, "access_token")
                if token is None:
                    return False
                self.token = token
                self.door.refresh_token = token_of(data, "refresh_token") or refresh
                return True
        if not sign_in_again:
            return False
        token = oc.check_sign_in(self.door, oc.Report())
        if token is None:
            return False
        self.token = token
        return True

    def send(self, method, path):
        """A call with the token. A 401 renews the token once and repeats the call once; the repeat's answer is the answer, and a repeat
        that answers 2xx is counted as refreshed; any other answer is refused as usual."""
        answer = self.door.once(method, path, self.bearer())
        if answer is not None and answer.status == 401 and self.renew():
            answer = self.door.once(method, path, self.bearer())
            if answer is not None and 200 <= answer.status < 300:
                self.refreshed += 1
        return answer

    def screen(self):
        """The page and the files its index.html names."""
        page = self.door.once("GET", SCREEN)
        if not self.note("page", page):
            return
        text = page.body.decode("utf-8", "replace")
        seen = []
        for ref in re.findall(r'(?:src|href)="([^"#?]+)"', text):
            if ref.startswith("/"):
                path = ref
            elif "://" in ref or ref.startswith("//") or ref.startswith("data:"):
                continue
            else:
                path = SCREEN + ref.lstrip("./")
            if path.startswith(SCREEN) and path not in seen and len(seen) < 24:
                seen.append(path)
        for path in seen:
            self.note("asset", self.door.once("GET", path))

    def poll(self):
        return self.note("status", self.send("GET", STATUS))

    def kpis(self):
        self.note("kpis", self.send("GET", KPIS))

    def open_dashboard(self):
        """The viewer and its SVG page with the cookies the sign-in set. Returns True when the viewer is open."""
        answer = self.door.once("GET", VIEWER)
        self.viewer_answer = answer
        opened = answer is not None and answer.status == 200 and FIELD not in answer.body and answer.proxy() is None
        self.viewer_open = opened
        self.calls.append(("viewer", answer.status if answer is not None else 0))
        if not opened:
            self.refused.append(("viewer", answer.status if answer is not None else 0))
            return False
        svg = self.door.once("GET", SVG)
        status = svg.status if svg is not None else 0
        self.calls.append(("svg", status))
        if svg is None or svg.status >= 500 or svg.proxy() is not None:
            self.refused.append(("svg", status))
        return True

    def viewer_still_open(self):
        answer = self.door.once("GET", VIEWER)
        return answer is not None and answer.status == 200 and FIELD not in answer.body and answer.proxy() is None

    def report(self):
        """The Superset report as a visitor with the gate cookie and no account opens it: its page, its chart and dataset lists by its
        name, then the report's own recorded chart-data requests (demo/superset-queries.json: the filter's values and each of the three
        charts), and the two requests a picked supplier asks again, with the first bar's supplier. A call that does not answer as the
        report does (the page 200 with no proxy header, a list 200, chart data 200 with a row) is refused."""
        page = self.door.once("GET", SUPERSET_PAGE, {"Accept": "text/html"})
        if not self.note("report", page, lambda a: a is not None and a.status == 200 and a.proxy() is None):
            return
        charts = self.door.once("GET", SUPERSET_CHARTS)
        sets = self.door.once("GET", SUPERSET_DATASETS)
        if not (self.note("report-charts", charts) and self.note("report-datasets", sets)):
            return
        recorded = oc.recorded_requests()
        if recorded is None or "ranked" not in recorded:
            self.note("report-charts", None)
            return
        bars = None
        for name in ("filter-values", "ranked", "weekly", "table"):
            path, body = recorded[name]
            answer = self.door.once("POST", path, {"Content-Type": "application/json"}, body)
            data = answer.json() if answer is not None and answer.status == 200 else None
            rows = data["result"][0].get("data") if isinstance(data, dict) and data.get("result") else None
            self.note("report-data", answer, lambda a: isinstance(rows, list) and len(rows) > 0)
            if name == "ranked" and isinstance(rows, list) and rows and isinstance(rows[0], dict) and "supplier" in rows[0]:
                bars = rows
        if bars is None:
            self.note("report-filtered", None)
            return
        picked = json.dumps([bars[0]["supplier"]], separators=(",", ":"))
        for name in ("weekly-picked", "table-picked"):
            path, body = recorded[name]
            answer = self.door.once("POST", path, {"Content-Type": "application/json"}, body.replace("<suppliers>", picked))
            data = answer.json() if answer is not None and answer.status == 200 else None
            rows = data["result"][0].get("data") if isinstance(data, dict) and data.get("result") else None
            self.note("report-filtered", answer, lambda a: isinstance(rows, list) and len(rows) > 0)

    def sign_out(self, refresh=False):
        """Ends the sign-in. As the shell does, the logout is sent once, and a 401 (the token has expired) counts as signed out
        (signed_out). With refresh, for sessions that make no calls between their sign-in and their sign-out, a 401 refreshes the token
        once (never a new sign-in) and the logout is sent again, so that it ends the sign-in as a tab whose polls kept its token fresh
        would. Returns the answer, or None when there was no sign-in."""
        answer = None
        if self.token is not None:
            answer = self.door.once("POST", LOGOUT, self.bearer())
            if refresh and answer is not None and answer.status == 401 and self.renew(sign_in_again=False):
                answer = self.door.once("POST", LOGOUT, self.bearer())
            self.token = None
        return answer

    def run(self, seconds, dashboard, stop, superset=False):
        """The screen's work for the seconds. A fault in a visitor is its own problem, never a missing visitor."""
        try:
            self.work(seconds, dashboard, stop, superset)
        except Exception as e:  # noqa: BLE001
            self.problem = ("visitor", type(e).__name__)

    def work(self, seconds, dashboard, stop, superset=False):
        if not self.gate_and_sign_in():
            return
        self.screen()
        self.kpis()
        if dashboard:
            self.open_dashboard()
        if superset:
            self.report()
        end = time.monotonic() + seconds
        while time.monotonic() < end and not stop.is_set():
            self.poll()
            time.sleep(POLL_EVERY)
        self.note("logout", self.sign_out(), signed_out)


def first_refusal(visitors):
    for v in visitors:
        if v.problem is not None:
            return v.problem[0], v.problem[1]
        if v.refused:
            return v.refused[0]
    return None


def eleventh_visit(base, insecure):
    """One more visitor while the others run: the gate, the login with a token, the page and the status. Returns None, or the step
    that was refused and its status."""
    eleventh = Visitor(base, insecure, "eleventh")
    if not eleventh.gate_and_sign_in():
        return (eleventh.problem[0], eleventh.problem[1]) if eleventh.problem else ("sign-in", "no answer")
    problem = None
    page = eleventh.door.once("GET", SCREEN)
    if page is None or page.status != 200 or page.proxy() is not None:
        problem = ("page", page.status if page is not None else 0)
    else:
        status = eleventh.send("GET", STATUS)
        if status is None or status.status != 200:
            problem = ("status", status.status if status is not None else 0)
    eleventh.sign_out()
    return problem


# --- visitors ---

def measure_visitors(out, base, insecure, command, opts):
    count = opts.get("--count", 10)
    dashboards = min(opts.get("--dashboards", 4), count)
    superset = min(opts.get("--superset", 0), count)
    seconds = opts.get("--seconds", 60)
    samples = []
    try:
        before, settled = settle(command, samples)
    except SampleError as e:
        out.fail("visitors", str(e))
        out.fail("memory", "no sample")
        out.fail("eleventh", "no control")
        return
    baseline_result(out, before, settled)
    readings = [before]
    stop = threading.Event()
    done = threading.Event()
    sample_problem = []

    def sampler():
        while not done.is_set():
            try:
                readings.append(take_sample(command))
            except SampleError as e:
                sample_problem.append(str(e))
            done.wait(SAMPLE_EVERY)

    visitors = [Visitor(base, insecure, "v%d" % i) for i in range(count)]
    threads = [threading.Thread(target=v.run, args=(seconds, i < dashboards, stop, i < superset), daemon=True) for i, v in enumerate(visitors)]
    began = time.monotonic()
    sampler_thread = threading.Thread(target=sampler, daemon=True)
    sampler_thread.start()
    for t in threads:
        t.start()
    time.sleep(max(1.0, seconds / 2.0))
    eleventh_problem = eleventh_visit(base, insecure)
    for t, v in zip(threads, visitors):
        t.join(seconds + 120)
        if t.is_alive() and v.problem is None:
            v.problem = ("visitor", "did not finish")
    done.set()
    sampler_thread.join(SAMPLE_TIMEOUT + 5)
    elapsed = int(time.monotonic() - began)
    during = len(readings) - 1
    try:
        readings.append(take_sample(command))
    except SampleError as e:
        sample_problem.append(str(e))
    enforced = before.enforced
    peak = max(r.consumed for r in readings)
    holders_peak = max(r.holder_count() for r in readings)
    mems = [r.mem for r in readings if r.mem is not None]
    mem_peak = max(mems) if mems else None
    superset_mems = [r.superset_mem for r in readings if r.superset_mem is not None]
    superset_peak = max(superset_mems) if superset_mems else None
    host_avail = [r.host_available for r in readings if r.host_available is not None]
    host_min = min(host_avail) if host_avail else None
    total_calls = sum(len(v.calls) for v in visitors)
    refused = sum(len(v.refused) + (1 if v.problem is not None and not v.refused else 0) for v in visitors)
    refreshed = sum(v.refreshed for v in visitors)
    out.result("visitors", count=count, dashboards=dashboards, superset=superset, units_before=before.consumed, units_peak=peak, holders_peak=holders_peak,
               mem_peak_mib=mem_peak if mem_peak is not None else "unknown", superset_mib_peak=superset_peak if superset_peak is not None else "none",
               host_available_min_mib=host_min if host_min is not None else "unknown", refused=refused, refreshed=refreshed, seconds=elapsed)
    bad = first_refusal(visitors)
    unopened = [v for v in visitors[:dashboards] if v.viewer_open is not True and v.problem is None and not v.refused]
    if count < 1 or total_calls == 0:
        out.fail("visitors", "no visitor made a call")
    elif bad is not None:
        out.fail("visitors", "%s %s" % bad)
    elif peak > enforced:
        out.fail("visitors", "units %d above the enforced %d" % (peak, enforced))
    elif unopened:
        out.fail("visitors", "a dashboard visitor's viewer did not open")
    elif during < 1:
        out.fail("visitors", "no reading while the visitors ran" + (": " + sample_problem[0] if sample_problem else ""))
    else:
        out.passed("visitors", total_calls)
    if mem_peak is None:
        out.fail("memory", "no reading")
    elif mem_peak >= MEMORY_LIMIT_MIB:
        out.fail("memory", str(mem_peak))
    else:
        out.passed("memory", mem_peak)
    if eleventh_problem is None:
        out.passed("eleventh", 3)
    else:
        out.fail("eleventh", "%s %s" % eleventh_problem)


# --- sessions ---

def reading_points(count):
    return [k for k in range(1, count + 1) if k in (1, 2, 5, 10) or (k > 10 and k % 5 == 0) or k == count]


def install_window_stop(out, first):
    """True, after FAIL install-hour, when the first sample says the daily install's window is on, or says nothing of it (no INSTALL
    line): nothing is opened then."""
    if not first.install:
        out.fail("install-hour", "the sample has no INSTALL line: nothing was opened")
        return True
    if not first.in_install_window():
        return False
    out.fail("install-hour", "the daily install's window is on (hour=%s now=%s): nothing was opened" % (first.install.get("hour") or "none", first.install.get("now") or "unknown"))
    return True


def units_back(out, command, baseline, settled, hold_max):
    """The check units-back: a settled reading equal to the settled baseline, within hold_max seconds of the end of the measurement."""
    if not settled:
        out.fail("units-back", "the baseline did not settle")
        return
    began = time.monotonic()
    while True:
        try:
            reading, calm = settle(command, [])
        except SampleError as e:
            out.fail("units-back", str(e))
            return
        waited = int(time.monotonic() - began)
        if calm and reading.consumed == baseline.consumed:
            out.passed("units-back", reading.consumed)
            return
        if time.monotonic() - began >= hold_max:
            out.fail("units-back", "units %d, baseline %d after %d s%s" % (reading.consumed, baseline.consumed, waited, "" if calm else ", not settled"))
            return
        time.sleep(SAMPLE_EVERY)


def read_until_baseline(out, command, baseline, hold_max, end, count=None):
    """Reads every 5 s until the units are back at the baseline or hold_max passes. Records RESULT hold."""
    began = time.monotonic()
    seconds = None
    while True:
        sample = take_sample(command)
        if sample.consumed <= baseline:
            seconds = int(time.monotonic() - began)
            break
        if time.monotonic() - began >= hold_max:
            break
        time.sleep(SAMPLE_EVERY)
    extra = {} if count is None else {"count": count}
    out.result("hold", end=end, seconds=seconds if seconds is not None else ">max", **extra)


def measure_sessions(out, base, insecure, command, opts):
    counts = []
    for word in opts.get("--counts", "10,30").split(","):
        n = number(word)
        if n is None or n < 1 or n > 200:
            out.fail("sessions", "the counts are whole numbers from 1 to 200")
            return
        counts.append(n)
    hold_max = opts.get("--hold-max", 600)
    keep = opts.get("--keep", 0)
    only_abandon = "--only-abandon" in opts
    skip_abandon = "--skip-abandon" in opts
    samples = []
    try:
        baseline, settled = settle(command, samples)
    except SampleError as e:
        out.fail("sessions", str(e))
        return
    if install_window_stop(out, samples[0]):
        return
    baseline_result(out, baseline, settled)
    base_units = baseline.consumed
    problem = None
    if not only_abandon:
        for index, count in enumerate(counts):
            sessions = []
            first_refused = None
            status_of_first = ""
            last_sample = baseline
            for k in range(1, count + 1):
                v = Visitor(base, insecure, "s%d" % k)
                opened = v.gate_and_sign_in() and v.open_dashboard()
                sessions.append(v)
                if not opened and first_refused is None:
                    first_refused = k
                    if v.problem is not None:
                        status_of_first = "0"
                    else:
                        answer = v.viewer_answer
                        status_of_first = "%d%s" % (answer.status if answer is not None else 0, "/busy" if answer is not None and answer.proxy() == "busy" else "")
                if k in reading_points(count):
                    try:
                        last_sample = take_sample(command)
                    except SampleError as e:
                        problem = str(e)
                        break
                    out.result("step", k=k, units=last_sample.consumed, holders=last_sample.holder_text())
            if problem is not None:
                out.result("refusal", first_refused=first_refused if first_refused is not None else "none", status=status_of_first.split("/")[0] or "none")
                for v in sessions:
                    v.sign_out(refresh=True)
                break
            opened_count = sum(1 for v in sessions if v.viewer_open)
            delta = last_sample.consumed - base_units
            shared = "yes" if opened_count > 0 and delta < opened_count else "no"
            out.result("sessions", count=count, units=last_sample.consumed, holders=last_sample.holder_text(), shared=shared,
                       first_refused=first_refused if first_refused is not None else "none",
                       status=status_of_first.split("/")[0] if first_refused is not None else "none",
                       busy=("yes" if status_of_first.endswith("/busy") else "no") if first_refused is not None else "no",
                       maxcon=last_sample.maxcon if last_sample.maxcon is not None else "unknown")
            if keep > 0 and index == len(counts) - 1:
                end = time.monotonic() + keep
                while time.monotonic() < end:
                    still = sum(1 for v in sessions if v.viewer_open and v.viewer_still_open())
                    try:
                        sample = take_sample(command)
                    except SampleError as e:
                        problem = str(e)
                        break
                    out.result("keep", at=int(time.time()), open=still, of=opened_count, units=sample.consumed)
                    time.sleep(SAMPLE_EVERY)
            for v in sessions:
                v.sign_out(refresh=True)
            if hold_max > 0 and problem is None:
                try:
                    read_until_baseline(out, command, base_units, hold_max, "signout", count)
                except SampleError as e:
                    problem = str(e)
            if problem is not None:
                break
    if problem is None and not skip_abandon:
        v = Visitor(base, insecure, "abandoned")
        if not (v.gate_and_sign_in() and v.open_dashboard()):
            v.sign_out(refresh=True)
            problem = "the abandoned session did not open"
        elif hold_max > 0:
            try:
                read_until_baseline(out, command, base_units, hold_max, "abandoned")
            except SampleError as e:
                problem = str(e)
    if problem is not None:
        out.fail("sessions", problem)
        out.fail("units-back", "no control")
    else:
        out.passed("sessions", sum(counts) if not only_abandon else 1)
        units_back(out, command, baseline, settled, hold_max)


# --- basic ---

def shared_account(door):
    """The shared account's name and password from sign-in.json; (None, None) when it is not the demo form."""
    form = door.call("GET", "/ocudocket/sign-in.json")
    data = form.json() if form is not None and form.status == 200 else None
    if isinstance(data, dict) and data.get("demo") is True and isinstance(data.get("name"), str) and isinstance(data.get("password"), str):
        return data["name"], data["password"]
    return None, None


def measure_basic(out, base, insecure, command, opts):
    calls = opts.get("--calls", 20)
    hold_max = opts.get("--hold-max", 15)
    door = Door(base, insecure)
    report = oc.Report()
    if oc.open_gate(door, report) != "open":
        out.fail("basic", "the gate did not open")
        return
    name, password = shared_account(door)
    if name is None:
        out.fail("basic", "sign-in.json is not the demo form")
        return
    header = {"Authorization": "Basic " + base64.b64encode((name + ":" + password).encode("utf-8")).decode("ascii")}
    password = None
    bad = None
    try:
        before, settled = settle(command, [])
        baseline_result(out, before, settled)
        # A unit the shared account still holds from an earlier session would be read as the calls' own, so it goes first.
        before, waited, cleared = wait_clear(command, before, name)
        if not cleared:
            out.fail("basic", "a unit of the shared account is still held after %d s, so the calls' own units cannot be told apart" % waited)
            return
        if waited:
            out.result("basic-wait", account_units_cleared_after=waited)
        peak = before.consumed
        holder_seen = "none"
        for _ in range(calls):
            answer = door.once("GET", STATUS, header)
            if bad is None and (answer is None or answer.status != 200):
                bad = answer.status if answer is not None else 0
            sample = take_sample(command)
            peak = max(peak, sample.consumed)
            held = sample.account_units(name)
            if held:
                holder_seen = next(k for k in sorted(sample.held()) if k.startswith(name + "@"))
        after = take_sample(command)
        began = time.monotonic()
        held_seconds = 0
        verdict = "moment"
        last = after
        while True:
            if last.account_units(name) > 0:
                verdict = "held"
                holder_seen = next(k for k in sorted(last.held()) if k.startswith(name + "@"))
                held_seconds = int(time.monotonic() - began)
            elif verdict == "held":
                break
            if time.monotonic() - began >= hold_max:
                if verdict == "held" and last.account_units(name) > 0:
                    held_seconds = ">max"
                break
            time.sleep(SAMPLE_EVERY)
            last = take_sample(command)
    except SampleError as e:
        out.fail("basic", str(e))
        return
    out.result("basic", units_before=before.consumed, units_peak=peak, units_after=after.consumed, holder=holder_seen,
               held_seconds=held_seconds, verdict=verdict)
    if bad is not None:
        out.fail("basic", "a status call answered %s, so no HTTP Basic call was measured" % bad)
    else:
        out.passed("basic", calls)


# --- busy ---

class Hold:
    """The hold command: a process that prints HELD <n> once it has the units and RELEASED when it ends."""

    def __init__(self, command):
        env = dict(os.environ)
        env.pop("DEMO_GATE_PASSWORD", None)
        self.proc = subprocess.Popen(command, env=env, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL, text=True)
        self.lines = []
        self.held = threading.Event()
        self.answered = threading.Event()
        self.released = threading.Event()
        self.reader = threading.Thread(target=self.read, daemon=True)
        self.reader.start()

    def read(self):
        for line in self.proc.stdout:
            line = line.strip()
            self.lines.append(line)
            if re.fullmatch(r"HELD [0-9]+", line):
                self.held.set()
                self.answered.set()
            if line.startswith("FAIL "):
                self.answered.set()
            if line == "RELEASED":
                self.released.set()
        self.released.set()
        self.answered.set()

    def stop(self):
        if self.proc.poll() is None:
            self.proc.terminate()

    def exit_code(self):
        """The hold's exit code: waits up to 2 s for its stdout to close and then up to 5 s for it to exit, else "running"."""
        self.reader.join(2)
        if self.reader.is_alive():
            return "running"
        try:
            return str(self.proc.wait(5))
        except subprocess.TimeoutExpired:
            return "running"


HOLD_LINES_SHOWN = 20
HOLD_LINE_CUT = 200


def show_hold(out, hold, waited):
    """A hold that ended with no HELD: its last lines (masked, each cut) and its end, so the log says why."""
    code = hold.exit_code()
    seen = list(hold.lines)
    for line in seen[-HOLD_LINES_SHOWN:]:
        out.line("RESULT hold-line " + mask_addresses(line)[:HOLD_LINE_CUT])
    out.result("hold-end", exit=code, seconds=waited, lines=len(seen))


def proxy_kind(answer):
    if answer is None:
        return "none"
    return answer.proxy() or "-"


def measure_busy(out, base, insecure, command, hold_command, opts):
    samples = []
    try:
        baseline, settled = settle(command, samples)
    except SampleError as e:
        out.fail("busy", str(e))
        out.fail("screen-when-full", "no control")
        return
    hold = None
    problems = []
    if install_window_stop(out, samples[0]):
        return
    baseline_result(out, baseline, settled)
    # A page session that the shared account still holds from this address would serve the new visitor with no new unit, so the
    # measurement waits for it to go (a unit stays held for minutes after a session ends).
    probe = Door(base, insecure)
    name = None
    if oc.open_gate(probe, oc.Report()) == "open":
        name, _ = shared_account(probe)
    if name is None:
        out.fail("busy", "sign-in.json is not the demo form")
        out.fail("screen-when-full", "no control")
        return
    try:
        baseline, waited, cleared = wait_clear(command, baseline, name)
    except SampleError as e:
        out.fail("busy", str(e))
        out.fail("screen-when-full", "no control")
        return
    if not cleared:
        out.fail("busy", "a unit of the shared account is still held after %d s, so a new visitor would need no new unit" % waited)
        out.fail("screen-when-full", "no control")
        return
    out.result("busy-wait", account_units_cleared_after=waited)
    try:
        hold = Hold(hold_command)
    except OSError:
        out.fail("busy", "the hold command did not run")
        out.fail("screen-when-full", "no control")
        return
    try:
        waiting_since = time.monotonic()
        hold.answered.wait(180)
        if not hold.held.is_set():
            out.fail("busy", "the hold command did not print HELD")
            show_hold(out, hold, int(time.monotonic() - waiting_since))
            out.fail("screen-when-full", "no control")
            return
        # A reading session needs a unit itself, so nothing can be read while every unit is held: the units are the ones the baseline
        # held apart from the reading session's own (the holder 00) and the ones the hold took.
        held_lines = [m.group(1) for m in (re.fullmatch(r"HELD ([0-9]+)", line) for line in hold.lines) if m]
        steady = baseline.consumed - (1 if "00" in baseline.held() else 0)
        total = steady + int(held_lines[-1])
        if total != baseline.enforced:
            problems.append("units %d of the enforced %d" % (total, baseline.enforced))
        visitor = Visitor(base, insecure, "full")
        asked = {}
        if not visitor.gate_and_sign_in():
            problems.append("sign-in %s" % visitor.problem[1] if visitor.problem else "sign-in")
        else:
            for label, path in (("home", HOME), ("viewer", VIEWER)):
                answer = visitor.door.once("GET", path)
                asked[label] = answer
                busy = (answer is not None and answer.status == 503 and answer.proxy() == "busy"
                        and answer.headers.get("cache-control") == "no-store")
                if not busy:
                    problems.append("%s %s" % (label, answer.status if answer is not None else 0))
            others = {}
            for label, method, path in (("svg", "GET", SVG), ("script", "GET", SCRIPT), ("image", "GET", IMAGE), ("broker", "POST", BROKER)):
                answer = visitor.door.once(method, path, {"Content-Type": "application/x-www-form-urlencoded"} if method == "POST" else None, "" if method == "POST" else None)
                others[label] = "%s/%s" % (answer.status if answer is not None else 0, proxy_kind(answer))
            out.result("busy", units=total, enforced=baseline.enforced, home="%s/%s" % (asked["home"].status if asked.get("home") else 0, proxy_kind(asked.get("home"))),
                       viewer="%s/%s" % (asked["viewer"].status if asked.get("viewer") else 0, proxy_kind(asked.get("viewer"))),
                       **{"svg": others["svg"], "script": others["script"], "image": others["image"], "broker": others["broker"]})
            try:
                seen = take_sample(command)
                out.result("busy-after", units=seen.consumed, enforced=seen.enforced, holders=seen.holder_text())
            except SampleError:
                out.result("busy-after", units="unreadable")
            visitor.sign_out(refresh=True)
        if problems:
            out.fail("busy", "; ".join(problems))
        else:
            out.passed("busy", 2)
        new = Visitor(base, insecure, "new")
        step = None
        if not new.gate_and_sign_in():
            step = ("login", new.problem[1] if new.problem else "no answer")
        else:
            page = new.door.once("GET", SCREEN)
            if page is None or page.status != 200 or page.proxy() is not None:
                step = ("page", page.status if page is not None else 0)
            else:
                status = new.door.once("GET", STATUS, new.bearer())
                if status is None or status.status != 200:
                    step = ("status", status.status if status is not None else 0)
            new.sign_out(refresh=True)
        if step is None:
            out.passed("screen-when-full", 3)
        else:
            out.fail("screen-when-full", "%s %s" % step)
    finally:
        if hold is not None:
            if not hold.released.wait(240):
                hold.stop()
    try:
        after, _ = settle(command, [])
        out.result("busy-end", units_before=baseline.consumed, units_after=after.consumed, released="yes" if hold is not None and hold.released.is_set() else "no")
    except SampleError as e:
        out.result("busy-end", units_after="unknown", released="no")
    units_back(out, command, baseline, settled, opts.get("--hold-max", 300))


# --- main ---

def usage():
    sys.stderr.write("usage: DEMO_GATE_PASSWORD=<password> DEMO_CAPACITY_SAMPLE=<command> python3 -I demo/capacity-test.py [--insecure] <base-url> "
                     "visitors|sessions|basic|busy [options]\n")
    return 2


def parse(argv):
    insecure = False
    bases = []
    sub = None
    opts = {}
    i = 1
    while i < len(argv):
        arg = argv[i]
        i += 1
        if sub is None:
            if arg == "--insecure":
                insecure = True
            elif arg in OPTIONS:
                sub = arg
            elif arg.startswith("-"):
                return None
            else:
                bases.append(arg)
            continue
        kinds = OPTIONS[sub]
        if arg not in kinds:
            return None
        if kinds[arg] is None:
            opts[arg] = True
            continue
        if i >= len(argv):
            return None
        value = argv[i]
        i += 1
        if kinds[arg] is int:
            n = number(value)
            if n is None:
                return None
            opts[arg] = n
        else:
            if value == "" or value.startswith("-"):
                return None
            opts[arg] = value
    if sub is None or len(bases) != 1:
        return None
    if "--only-abandon" in opts and "--skip-abandon" in opts:
        return None
    if sub == "visitors" and opts.get("--count", 10) < 1:
        return None
    return insecure, bases[0], sub, opts


def main(argv):
    parsed = parse(argv)
    if parsed is None:
        return usage()
    insecure, base, sub, opts = parsed
    try:
        parts = urllib.parse.urlsplit(base)
        port = parts.port
    except ValueError:
        return usage()
    if parts.scheme not in ("http", "https") or not parts.hostname or parts.path not in ("", "/") or parts.query or parts.fragment or parts.username or port == 0:
        return usage()
    try:
        sample_command = shlex.split(os.environ.get("DEMO_CAPACITY_SAMPLE", ""))
        hold_command = shlex.split(os.environ.get("DEMO_CAPACITY_HOLD", ""))
    except ValueError:
        return usage()
    if not sample_command or (sub == "busy" and not hold_command):
        return usage()
    out = Out()
    door = Door(base, insecure)
    report = oc.Report()
    state = oc.open_gate(door, report)
    if state != "open":
        reason = report.rows.get("gate", ("", "the demo did not answer"))[1] or "the demo did not answer"
        out.fail("gate", reason)
        for check in CHECKS[sub][1:]:
            out.fail(check, "no control")
        out.line("failed=%d" % out.failed)
        return 1
    out.passed("gate", 1)
    try:
        if sub == "visitors":
            measure_visitors(out, base, insecure, sample_command, opts)
        elif sub == "sessions":
            measure_sessions(out, base, insecure, sample_command, opts)
        elif sub == "basic":
            measure_basic(out, base, insecure, sample_command, opts)
        else:
            measure_busy(out, base, insecure, sample_command, hold_command, opts)
    except SampleError as e:
        out.fail(CHECKS[sub][1], str(e))
    if "units-back" in CHECKS[sub] and "units-back" not in out.seen:
        out.fail("units-back", "no control")
    out.line("failed=%d" % out.failed)
    return 1 if out.failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
