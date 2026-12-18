#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.8): demo/capacity-test.py against a stand-in for the demo's front door (a threaded HTTP server on 127.0.0.1
# that models page sessions, license units, a unit that lingers after a sign-out, a session that expires when idle, and a hold that
# fills the license), with a fake sample command and a fake hold command that ask the stand-in; and demo/units.sh against a fake
# docker on PATH. No Docker, no network beyond the loopback; the pause between tries is 0 s. It is a new harness because the door of
# ci/tests/demo-release-test.test.sh answers by who asks, not by what the license holds. Pins:
#   - visitors: PASS gate, visitors, memory and eleventh with the RESULT line and failed=0; every visitor has a gate cookie of its own;
#     the calls of a visitor (the page and its files, sign-in.json, the login with Origin, the status polls with the token, the KPIs, the
#     logout) and of a dashboard visitor (the viewer with the sign-in's cookie, the SVG page); a memory peak of 4096 MiB fails and 4095
#     passes; units above the enforced units, a 5xx or a 4xx on a screen call, a refused sign-in, and an eleventh visitor refused at the
#     login or the status call each FAIL naming the path or the step and the status;
#   - tokens that expire during the run (the stand-in's token_life, a refresh endpoint, refresh_refused, relogin_limit and an always-401
#     status): the visitor refreshes once with the login's refresh token (no Authorization) and repeats the call with the new token, with no
#     new login, and the run passes with refused=0 and refreshed counted; a refused refresh makes it read sign-in.json and sign in again;
#     a 401 that the repeat gets again, or a refresh refused with the new sign-in refused, is FAIL visitors status 401 with refreshed=0; a
#     KPIs call refused once is refreshed once and repeated once; a refresh token is single-use, so a visitor that keeps its first one signs in again;
#     refreshed=<n> is the number of calls the refreshes cured; after a refresh refused once (refresh_refused_first) the next refresh uses
#     the new login's refresh token; the logout is sent once and a 401 to it counts as signed out, as the shell reads it;
#   - sessions: the units for each count, shared yes or no, the first refused session with its status and the busy page, the time a unit
#     stays held after a sign-out and after an abandoned session (and >max), --keep, --only-abandon; a sign-out whose token has expired
#     refreshes once and is sent again (so the session ends), and with the refresh refused it never signs in again only to sign out;
#   - basic: verdict=moment, verdict=held, never a FAIL;
#   - busy: the busy page on the portal's Home page and the viewer (503, busy, no-store), the statuses of the other paths recorded, the
#     screen when full, and a FAIL naming the path when the platform answers another status;
#   - busy with a hold that ends with no HELD (a FAIL line after 2 s, nothing at all, 30 long lines, or a FAIL line and still running): after FAIL busy, one RESULT hold-line for each of the
#     last 20 lines of the hold, masked before it is cut at 200 characters, then RESULT hold-end exit=<code|running> seconds=<waited> lines=<n>, before FAIL screen-when-full; the hold never sees the gate password; a hold that prints HELD has neither;
#   - a failed gate makes every later check FAIL with `no control`; a sample command that fails is a FAIL; usage errors (no address, two
#     addresses, an unknown subcommand or option, no sample command, no hold command for busy) exit 2 and print no value;
#   - no output of any case holds the gate password or cookie, the shared password, a token or a session cookie;
#   - DW-354 and the report (Story 18.10): every address a run prints is masked (<loopback> for 127.x.x.x, <address> for any other
#     IPv4 or IPv6 literal, in holder lines and in what the tool prints) while the units and the holders count as before; the MEMORY
#     line's superset_mib and host_available_mib reach RESULT visitors as superset_mib_peak and host_available_min_mib; `sessions` and
#     `busy` stop with FAIL install-hour, open nothing and start no hold when the first sample says window=yes (or has no INSTALL line),
#     and end with the check
#     units-back (PASS when a settled reading equals the settled baseline, FAIL when units linger past --hold-max); `visitors
#     --superset <n>` has the first n visitors ask the report's page and lists and post the report's recorded chart-data requests
#     (demo/superset-queries.json: the filter's values and the three charts, then the two that a picked supplier asks again, with the
#     first bar's supplier), and fails visitors naming the call when the report answers otherwise, when the recorded requests cannot be
#     read (report-charts) or when it gives no supplier to filter by (report-filtered);
#   - demo/units.sh against a fake docker: the sample lines, the hold (--fill and a count) with HELD and RELEASED, a docker that fails
#     (FAIL units the instance could not be read, exit 1), usage exit 2, the caller's Compose settings dropped, session texts that set,
#     kill, modify, save and delete nothing and only the hold's text calls License.Login, no file written, no sudo, ssh, scp or rsync.
# Needs bash and python3 (3.9 or later). Prints one PASS or FAIL line per case; takes about three minutes.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root" || exit 1
if ! command -v python3 >/dev/null 2>&1; then
  echo "SKIP python3 is missing"
  exit 0
fi
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-capacity.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT
tmp=$(cd "$tmp" && pwd) || exit 1
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

cat > "$tmp/sample.py" <<'PYEOF'
import os, sys, urllib.request
mode = sys.argv[2] if len(sys.argv) > 2 else ""
if mode == "fail":
    sys.exit(3)
if mode.startswith("calls"):
    # calls<a>-<b>: the calls numbered a to b of this door fail (each call is counted, the retries too)
    first, last = (int(x) for x in mode[5:].split("-"))
    counter = os.path.join(os.path.dirname(os.path.abspath(__file__)), "count-" + sys.argv[1].rsplit(":", 1)[1])
    n = int(open(counter).read()) + 1 if os.path.exists(counter) else 1
    open(counter, "w").write(str(n))
    if first <= n <= last:
        sys.exit(3)
sys.stdout.write(urllib.request.urlopen(sys.argv[1] + "/_ctl/state", timeout=10).read().decode())
PYEOF
cat > "$tmp/hold.py" <<'PYEOF'
import sys, time, urllib.request
base, seconds = sys.argv[1], int(sys.argv[2])
held = sys.argv[3] if len(sys.argv) > 3 else "8"
urllib.request.urlopen(urllib.request.Request(base + "/_ctl/hold-on", method="POST"), timeout=10).read()
print("HELD " + held, flush=True)
time.sleep(seconds)
urllib.request.urlopen(urllib.request.Request(base + "/_ctl/hold-off", method="POST"), timeout=10).read()
print("RELEASED", flush=True)
PYEOF

# A hold with no HELD: fail (after 2 s a FAIL line and a line with addresses, exit 1), none (nothing, exit 0), long (30 lines, an address across the 200th character, exit 1), running (a FAIL line and the gate password its environment gives it, then it keeps running).
cat > "$tmp/holdfail.py" <<'PYEOF'
import os, sys, time
mode = sys.argv[1]
if mode == "fail":
    time.sleep(2)
    print("FAIL units 3 holds were asked for and not all took a unit in time", flush=True)
    print("holder demo@203.0.113.9 and 2001:db8::7 took no unit, seen from 127.0.0.1", flush=True)
if mode == "running":
    print("FAIL units still taking a unit", flush=True)
    print("env gate=" + os.environ.get("DEMO_GATE_PASSWORD", ""), flush=True)
    time.sleep(30)
if mode == "long":
    for n in range(1, 31):
        print("line %d " % n + "x" * 185 + "203.0.113.9" + "x" * 50, flush=True)
sys.exit(0 if mode == "none" else 1)
PYEOF

cat > "$tmp/harness.py" <<'PYEOF'
import http.server
import json
import os
import re
import subprocess
import sys
import threading
import time
import urllib.parse
import base64

ROOT = sys.argv[1]
# the report's own recorded chart-data requests, with the one supplier the stand-in's answers name in the place of the marker
RECORDED_ASKS = {(r["path"], r["body"].replace("<suppliers>", '["Golden Oven Bakery"]')) for r in json.load(open(os.path.join(ROOT, "demo", "superset-queries.json")))["requests"]}
SCRATCH = sys.argv[2]
SCRIPT = os.path.join(ROOT, "demo", "capacity-test.py")
GATE = "GatePw" + "Aq7Zk2Lm9Xc4Vb8Nd3Rt"
SHARED = "SharedPwHs6Jd9Kf2Lg"
ENFORCED = 8
SECRETS = [GATE, SHARED]
fails = 0
outputs = []


def check(name, ok, detail=""):
    global fails
    if ok:
        print("PASS " + name)
    else:
        fails += 1
        print("FAIL " + name + ((" (" + detail + ")") if detail else ""))
    sys.stdout.flush()


class Door:
    def __init__(self, **flags):
        self.flags = flags
        self.lock = threading.Lock()
        self.log = []
        self.gates = 0
        self.logins = 0
        self.tokens = {}
        self.sessions = {}
        self.opens = 0
        self.hold = False
        self.basic_until = time.time() + flags.get("basic_hold_initial", 0)
        self.secrets = []
        self.refresh_tokens = {}
        self.refresh_issued = []
        self.refresh_ever = set()
        self.kpis_seen = set()
        self.refresh_seen = set()
        self.refreshes = 0
        self.gate_logins = set()
        self.relogins = 0

    def bearer_of(self, auth):
        """The token record a Bearer header names, or None for no token, an unknown one, or one past token_life seconds."""
        found = self.tokens.get(auth[7:]) if auth.startswith("Bearer ") else None
        life = self.flags.get("token_life")
        if found is not None and life and time.time() - found["born"] >= life:
            return None
        return found

    def units(self):
        now = time.time()
        active = 0
        for s in self.sessions.values():
            if not s["opened"]:
                continue
            idle = self.flags.get("idle_expire")
            if idle and s["ended"] is None and now - s["touch"] > idle:
                continue
            if s["ended"] is not None and now - s["ended"] >= self.flags.get("linger", 0):
                continue
            active += 1
        if self.flags.get("shared_units"):
            active = min(active, 1)
        n = 1 + active + self.flags.get("extra_units", 0)
        if self.flags.get("units_base", 1) != 1:
            n = self.flags["units_base"] + active
        if now < self.basic_until:
            n += 1
        if self.hold:
            n = ENFORCED
        return n, active


class Server(http.server.ThreadingHTTPServer):
    daemon_threads = True

    def handle_error(self, request, client_address):
        pass


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.0"

    def log_message(self, *a):
        pass

    def send(self, status, body="", headers=(), proxy=None, nostore=False):
        data = body.encode() if isinstance(body, str) else json.dumps(body).encode()
        self.send_response(status)
        for k, v in headers:
            self.send_header(k, v)
        if proxy:
            self.send_header("X-OcuDocket-Proxy", proxy)
        if nostore:
            self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def handle_any(self):
        d = self.server.door
        f = d.flags
        n = int(self.headers.get("Content-Length") or 0)
        raw = self.rfile.read(n) if n else b""
        parts = urllib.parse.urlsplit(self.path)
        path = parts.path
        cookie = self.headers.get("Cookie") or ""
        auth = self.headers.get("Authorization") or ""
        entry = {"method": self.command, "path": path, "raw": self.path, "cookie": cookie, "origin": self.headers.get("Origin"), "auth": auth, "t": time.time(), "body": raw[:8000].decode("utf-8", "replace")}
        with d.lock:
            d.log.append(entry)
        if path == "/_ctl/state":
            with d.lock:
                total, active = d.units()
                lines = ["UNITS consumed=%d available=%d enforced=%d" % (total, ENFORCED - total, ENFORCED), "LICENSE maxcon=1",
                         "HOLDER 00 lu=1 type=User connects=1 cspcon=0 grace=0"]
                if d.hold:
                    lines.append("HOLDER ocd-hold-1@10.0.0.9 lu=%d type=User connects=%d cspcon=0 grace=0" % (ENFORCED - 1, ENFORCED - 1))
                elif total > 1:
                    lines.append("HOLDER demo@10.0.0.2 lu=%d type=CSP connects=%d cspcon=%d grace=0" % (total - 1, max(active, 1), max(active, 1)))
                if f.get("loopback_holder"):
                    lines.append("HOLDER _SYSTEM@127.0.0.1 lu=0 type=User connects=1 cspcon=0 grace=0")
                    lines.append("HOLDER ocd-aux@fe80::1 lu=0 type=User connects=1 cspcon=0 grace=0")
                # <name>_busy, when set, replaces the figure while a session holds a unit (total > 1), so a peak and a minimum differ from the first and last
                def series(key, default):
                    return f.get(key + "_busy", f.get(key, default)) if total > 1 else f.get(key, default)
                lines.append("MEMORY iris_mib=%d superset_mib=%s host_available_mib=%s" % (series("mem", 900), series("superset_mem", "none"), series("host_avail", "unknown")))
                if f.get("install_window") != "absent":  # absent: a units.sh that prints no INSTALL line
                    lines.append("INSTALL hour=%s now=%s window=%s" % ((("23", "23") if f.get("install_window") == "yes" else ("none", "12")) + (f.get("install_window", "no"),)))
                lines.append("SAMPLE seconds=1")
            return self.send(200, "\n".join(lines) + "\n")
        if path == "/_ctl/hold-on":
            with d.lock:
                d.hold = True
            return self.send(200, "ok")
        if path == "/_ctl/hold-off":
            with d.lock:
                d.hold = False
            return self.send(200, "ok")
        if path == "/_demo/gate" and self.command == "POST":
            if self.headers.get("X-OcuDocket-Gate") != GATE:
                return self.send(403, "no", proxy="refused")
            with d.lock:
                d.gates += 1
                value = "Gc%06d" % d.gates + "x" * 24
            return self.send(204, "", [("Set-Cookie", "ocudocket_gate=%s; Path=/; HttpOnly; Secure" % value)])
        if "ocudocket_gate=Gc" not in cookie:
            return self.send(200, "gate page", proxy="gate")
        if path == "/superset/dashboard/late-shipments/":
            return self.send(f.get("ss_page_status", 200), "<!DOCTYPE html><html>report</html>")
        if path == "/api/v1/dashboard/late-shipments/charts":
            if f.get("ss_charts_status"):
                return self.send(f["ss_charts_status"], {"message": "nf"})
            return self.send(200, {"result": [
                {"id": 1, "slice_name": "Late shipments by supplier", "form_data": {"x_axis": "supplier", "metrics": ["Late shipments"], "groupby": []}},
                {"id": 2, "slice_name": "Late shipments by week of delivery", "form_data": {"x_axis": "delivered", "metrics": ["Late shipments"]}},
                {"id": 3, "slice_name": "Late shipments", "form_data": {"all_columns": ["supplier", "purchaseOrder"], "metrics": []}}]})
        if path == "/api/v1/dashboard/late-shipments/datasets":
            return self.send(200, {"result": [{"id": 7}]})
        if path == "/api/v1/chart/data" and self.command == "POST":
            if f.get("ss_data_status"):
                return self.send(f["ss_data_status"], {"message": "Forbidden"})
            if (self.path, raw.decode("utf-8", "replace")) not in RECORDED_ASKS:
                return self.send(404, "Not found", proxy="refused")
            return self.send(200, {"result": [{"data": [{"vendor" if f.get("ss_no_supplier") else "supplier": "Golden Oven Bakery", "Late shipments": 3}]}]})
        if path == "/ocudocket/":
            m = re.search(r"ocudocket_gate=Gc([0-9]{6})", cookie)
            if f.get("page_status_from") and m and int(m.group(1)) >= f["page_status_from"]:
                return self.send(500, "x")
            return self.send(200, '<html><link href="styles.css" rel="stylesheet"><script src="app.js"></script></html>')
        if path in ("/ocudocket/styles.css", "/ocudocket/app.js"):
            return self.send(f.get("asset_status", 200), "asset")
        if path == "/ocudocket/sign-in.json":
            return self.send(200, {"demo": True, "name": "demo", "password": SHARED})
        if path == "/ocudocket/api/login" and self.command == "POST":
            try:
                body = json.loads(raw.decode())
            except ValueError:
                body = {}
            if f.get("login_refused") or body.get("password") != SHARED:
                return self.send(401, {"error": "no"})
            gate = re.search(r"ocudocket_gate=(Gc[0-9]+)", cookie).group(1)
            with d.lock:
                # a login by a gate cookie that signed in before is a re-login; relogin_limit is how many the door allows in all
                if gate in d.gate_logins:
                    if d.relogins >= f.get("relogin_limit", 10 ** 6):
                        return self.send(401, {"error": "no"})
                    d.relogins += 1
                d.gate_logins.add(gate)
                d.logins += 1
                number = d.logins
                token = "Tok%03dQq7Zz2Xx9Ww4Vv8" % number
                refresh = "Ref%03dMm3Nn6Pp1Rr5Ss" % number
                session = "Sess%03dAa5Bb1Cc6Dd3Ee0" % number
                d.tokens[token] = {"number": number, "session": session, "born": time.time()}
                d.refresh_tokens[refresh] = {"number": number, "session": session}
                d.refresh_ever.add(refresh)
                d.sessions[session] = {"opened": False, "ended": None, "touch": time.time()}
                d.secrets += [token, session, refresh]
            return self.send(200, {"access_token": token, "refresh_token": refresh}, [("Set-Cookie", "CSPSESSIONID-SC=%s; path=/csp/sc/" % session)])
        if path == "/ocudocket/api/refresh" and self.command == "POST":
            try:
                body = json.loads(raw.decode())
            except ValueError:
                body = {}
            with d.lock:
                # a refresh token is single-use: the platform answers 401 to one it has already seen used
                known = d.refresh_tokens.pop(body.get("refresh_token"), None) if body.get("grant_type") == "refresh_token" else None
                # refresh_refused_first: the first refresh of each gate cookie is refused, and its refresh token is spent
                first = f.get("refresh_refused_first") and cookie not in d.refresh_seen
                d.refresh_seen.add(cookie)
            if f.get("refresh_refused") or known is None or first:
                return self.send(401, {"error": "no"})
            with d.lock:
                d.refreshes += 1
                token = "Rtk%03dQq7Zz2Xx9Ww4Vv8" % d.refreshes
                refresh = "Rrf%03dMm3Nn6Pp1Rr5Ss" % d.refreshes
                d.tokens[token] = {"number": known["number"], "session": known["session"], "born": time.time()}
                d.refresh_tokens[refresh] = known
                d.refresh_ever.add(refresh)
                d.refresh_issued.append(token)
                d.secrets += [token, refresh]
            return self.send(200, {"access_token": token, "refresh_token": refresh, "exp": 0, "iat": 0, "sub": "demo"})
        bearer = d.bearer_of(auth)
        if path == "/ocudocket/api/logout" and self.command == "POST":
            if bearer is None:
                return self.send(401, {})
            with d.lock:
                s = d.sessions[bearer["session"]]
                if s["ended"] is None:
                    s["ended"] = time.time()
            return self.send(f.get("logout_status", 200), {})
        if path == "/ocudocket/api/v1/status":
            if auth.startswith("Basic "):
                user, _, pw = base64.b64decode(auth[6:]).decode().partition(":")
                if user == "demo" and pw == SHARED and not f.get("basic_refused"):
                    if f.get("basic_hold"):
                        with d.lock:
                            d.basic_until = time.time() + f["basic_hold"]
                    return self.send(200, {"data": {}})
                return self.send(401, {})
            if bearer is None:
                return self.send(401, {})
            if f.get("status_status"):
                return self.send(f["status_status"], {"error": "x"})
            if d.hold and f.get("full_status"):
                return self.send(f["full_status"], {"error": "full"})
            if f.get("fail_status_from") and bearer["number"] >= f["fail_status_from"]:
                return self.send(500, {"error": "x"})
            return self.send(200, {"data": {}})
        if path == "/ocudocket/api/v1/kpis":
            if f.get("kpis_first_401"):
                # the first KPIs call of each gate cookie is refused, as a token that expired before the call would be
                with d.lock:
                    first = cookie not in d.kpis_seen
                    d.kpis_seen.add(cookie)
                if first:
                    return self.send(401, {})
            return self.send(f.get("kpis_status", 200), {"data": {}})
        if path.startswith("/csp/sc/"):
            m = re.search(r"CSPSESSIONID-SC=([A-Za-z0-9]+)", cookie)
            session = m.group(1) if m else None
            with d.lock:
                s = d.sessions.get(session)
            if path == "/csp/sc/_DeepSee.UserPortal.Home.zen" or path == "/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen":
                if d.hold:
                    if f.get("busy_wrong") and path.endswith("DashboardViewer.zen"):
                        return self.send(403, "forbidden")
                    return self.send(503, "busy", proxy="busy", nostore=not f.get("busy_no_store"))
                if s is None or f.get("viewer_form"):
                    return self.send(200, '<form><input name="IRISPassword"></form>')
                with d.lock:
                    if not s["opened"]:
                        if f.get("refuse_from") and d.opens + 1 >= f["refuse_from"]:
                            d.opens += 1
                            return self.send(503, "busy", proxy="busy", nostore=True)
                        d.opens += 1
                        s["opened"] = True
                    s["touch"] = time.time()
                return self.send(200, "<html>dashboard</html>")
            if d.hold:
                return self.send(403, "forbidden")
            return self.send(200, "x")
        return self.send(404, "nf", proxy="refused")

    do_GET = do_POST = handle_any


def run(sub, args=(), flags=None, env_extra=None, gate=GATE, sample=True, hold=False, base=None, extra_args=(), sample_fails=False, held=None, sample_mode=""):
    flags = flags or {}
    door = Door(**flags)
    srv = Server(("127.0.0.1", 0), Handler)
    srv.door = door
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    url = "http://127.0.0.1:%d" % srv.server_address[1]
    env = {"PATH": os.environ.get("PATH", "/usr/bin:/bin"), "DEMO_OUTSIDE_PAUSE": "0", "DEMO_OUTSIDE_TIMEOUT": "5"}
    if gate is not None:
        env["DEMO_GATE_PASSWORD"] = gate
    if sample:
        env["DEMO_CAPACITY_SAMPLE"] = "%s -I %s/sample.py %s%s" % (sys.executable, SCRATCH, url, " fail" if sample_fails else (" " + sample_mode if sample_mode else ""))
    if hold:
        env["DEMO_CAPACITY_HOLD"] = "%s -I %s/hold.py %s 4%s" % (sys.executable, SCRATCH, url, (" " + str(held)) if held else "")
    env.update(env_extra or {})
    argv = [sys.executable, "-I", SCRIPT] + list(extra_args) + ([base if base is not None else url] if base != "" else []) + ([sub] if sub else []) + list(args)
    p = subprocess.run(argv, env=env, capture_output=True, text=True, timeout=400)
    srv.shutdown()
    srv.server_close()
    outputs.append((p.stdout, p.stderr, door))
    return p, door


def lines(p):
    return p.stdout.splitlines()


def result(p, name):
    for line in lines(p):
        if line.startswith("RESULT %s " % name):
            return dict(w.split("=", 1) for w in line.split()[2:])
    return None


def results(p, name):
    return [dict(w.split("=", 1) for w in line.split()[2:]) for line in lines(p) if line.startswith("RESULT %s " % name)]


def has(p, text):
    return text in lines(p)


def startswith(p, prefix):
    return any(line.startswith(prefix) for line in lines(p))


# --- visitors ---
p, door = run("visitors", ["--count", "4", "--dashboards", "2", "--seconds", "3"])
r = result(p, "visitors")
check("visitors: PASS for gate, visitors, memory and eleventh, failed=0, exit 0", p.returncode == 0 and has(p, "failed=0") and startswith(p, "PASS gate 1") and startswith(p, "PASS visitors ")
      and startswith(p, "PASS memory 900") and has(p, "PASS eleventh 3"), p.stdout[-400:] + p.stderr[-200:])
check("visitors: the RESULT line holds the count, the dashboards, the units, the holders, the memory and the seconds", r is not None and r["count"] == "4" and r["dashboards"] == "2"
      and r["units_before"] == "1" and r["units_peak"] == "3" and r["holders_peak"] == "2" and r["mem_peak_mib"] == "900" and r["refused"] == "0" and r["seconds"].isdigit(), str(r))
gate_cookies = {re.search(r"ocudocket_gate=(\S+?)(;|$)", e["cookie"]).group(1) for e in door.log if "ocudocket_gate=Gc" in e["cookie"] and e["path"].startswith("/ocudocket")}
check("visitors: the four visitors and the eleventh each have a gate cookie of their own", len(gate_cookies) == 5 and door.gates == 6, "%d cookies, %d gates" % (len(gate_cookies), door.gates))
login_at = [i for i, e in enumerate(door.log) if e["path"] == "/ocudocket/api/login"]
logout_at = [i for i, e in enumerate(door.log) if e["path"] == "/ocudocket/api/logout"]
check("visitors: the eleventh visitor signs in while the four are still signed in, before any of them signs out", len(login_at) == 5 and len(logout_at) == 5 and login_at[4] < logout_at[0], "%s %s" % (login_at, logout_at))
b = result(p, "baseline")
check("visitors: the starting reading is printed with whether it settled", b is not None and b["units"] == "1" and b["settled"] == "yes", str(b))
by_cookie = {}
for e in door.log:
    m = re.search(r"ocudocket_gate=(\S+?)(;|$)", e["cookie"])
    if m and e["path"].startswith(("/ocudocket", "/csp")):
        by_cookie.setdefault(m.group(1), []).append(e)
screens = [v for v in by_cookie.values() if any(e["path"] == "/ocudocket/api/logout" for e in v)]
full = [v for v in screens if any(e["path"] == "/ocudocket/api/v1/kpis" for e in v)]
check("visitors: each visitor asks the page, its files, sign-in.json, the login, the status with the token, the KPIs once and the logout", len(full) == 4 and all(
    any(e["path"] == "/ocudocket/" for e in v) and any(e["path"] == "/ocudocket/app.js" for e in v) and any(e["path"] == "/ocudocket/styles.css" for e in v)
    and any(e["path"] == "/ocudocket/sign-in.json" for e in v) and sum(1 for e in v if e["path"] == "/ocudocket/api/login") == 1
    and any(e["path"] == "/ocudocket/api/v1/status" and e["auth"].startswith("Bearer ") for e in v) and sum(1 for e in v if e["path"] == "/ocudocket/api/v1/kpis") == 1 for v in full))
check("visitors: the login carries Origin (the demo's own address), and so does the logout", all(e["origin"] and e["origin"].startswith("http://127.0.0.1:") for v in full for e in v if e["method"] == "POST" and e["path"].startswith("/ocudocket/api/")))
dash = [v for v in full if any(e["path"].startswith("/csp/sc/") for e in v)]
check("visitors: the two dashboard visitors ask the viewer and its SVG page with the sign-in's cookie, and the others ask nothing under /csp/sc/", len(dash) == 2 and all(
    any(e["path"] == "/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen" and "CSPSESSIONID-SC=Sess" in e["cookie"] for e in v) and any(e["path"] == "/csp/sc/%25ZEN.SVGComponent.svgPage.cls" for e in v) for v in dash))
check("visitors: the status is polled more than once while the visitor runs", all(sum(1 for e in v if e["path"] == "/ocudocket/api/v1/status") >= 2 for v in full))

p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2"], {"mem": 4096})
check("visitors: a memory peak of 4096 MiB fails memory with the peak, exit 1", p.returncode == 1 and has(p, "FAIL memory 4096") and has(p, "PASS eleventh 3") and has(p, "failed=1"), p.stdout[-300:])
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2"], {"mem": 4095})
check("visitors: a peak of 4095 MiB passes memory", p.returncode == 0 and has(p, "PASS memory 4095"), p.stdout[-300:])
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2"], {"extra_units": 20})
check("visitors: units above the enforced units fail visitors", p.returncode == 1 and startswith(p, "FAIL visitors units ") and "above the enforced 8" in p.stdout, p.stdout[-300:])
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2"], {"status_status": 503})
check("visitors: a 5xx on a screen call fails visitors naming the path kind and the status", p.returncode == 1 and has(p, "FAIL visitors status 503"), p.stdout[-300:])
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2"], {"kpis_status": 403})
check("visitors: a 4xx on a screen call fails visitors naming the path kind and the status", p.returncode == 1 and has(p, "FAIL visitors kpis 403"), p.stdout[-300:])
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2"], {"login_refused": True})
check("visitors: a refused sign-in is a FAIL, never a vacuous pass, and the eleventh fails too", p.returncode == 1 and startswith(p, "FAIL visitors sign-in ") and startswith(p, "FAIL eleventh sign-in "), p.stdout[-400:])
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2"], {"fail_status_from": 3})
check("visitors: an eleventh visitor whose status call is refused fails eleventh naming the step and the status", p.returncode == 1 and has(p, "FAIL eleventh status 500") and startswith(p, "PASS visitors "), p.stdout[-300:])
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2"], {"logout_status": 500})
check("visitors: a logout that answers 500 fails visitors naming the path kind and the status", p.returncode == 1 and has(p, "FAIL visitors logout 500"), p.stdout[-300:])
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2"], {"asset_status": 404})
check("visitors: a file of the page that answers 404 fails visitors", p.returncode == 1 and has(p, "FAIL visitors asset 404"), p.stdout[-300:])

# --- the gate, the sample command, usage ---
p, door = run("visitors", ["--count", "2", "--seconds", "2"], gate="WrongGatePw12345678901")
check("a wrong gate password fails gate and every later check with no control, exit 1", p.returncode == 1 and startswith(p, "FAIL gate ") and has(p, "FAIL visitors no control") and has(p, "FAIL memory no control")
      and has(p, "FAIL eleventh no control") and has(p, "failed=4"), p.stdout)
p, door = run("busy", [], gate="WrongGatePw12345678901", hold=True)
check("busy with a failed gate: busy and screen-when-full fail with no control", p.returncode == 1 and has(p, "FAIL busy no control") and has(p, "FAIL screen-when-full no control"), p.stdout)
p, door = run("visitors", ["--count", "2", "--seconds", "2"], sample_fails=True)
check("a sample command that fails is a FAIL of visitors, exit 1", p.returncode == 1 and startswith(p, "FAIL visitors the sample command exited 3"), p.stdout)
p, door = run("visitors", [], sample=False)
check("no sample command: usage, exit 2, nothing on stdout", p.returncode == 2 and p.stdout == "" and "usage:" in p.stderr)
p, door = run("busy", [], hold=False)
check("busy with no hold command: usage, exit 2", p.returncode == 2 and p.stdout == "")
for label, kw in (("an unknown subcommand", dict(sub="measure", args=())), ("an unknown option", dict(sub="visitors", args=("--loud", "1"))), ("an option of another subcommand", dict(sub="basic", args=("--count", "3"))),
                  ("no address", dict(sub="visitors", args=(), base="")), ("two addresses", dict(sub="visitors", args=(), extra_args=("http://127.0.0.1:9",))), ("a bad address", dict(sub="visitors", args=(), base="ftp://x")),
                  ("an option with no value", dict(sub="visitors", args=("--count",))), ("a value that is not a number", dict(sub="visitors", args=("--count", "x")))):
    sub = kw.pop("sub")
    p, door = run(sub, **kw)
    check("usage: %s: exit 2, nothing on stdout, a usage line with no value" % label, p.returncode == 2 and p.stdout == "" and "usage:" in p.stderr and GATE not in p.stderr)

# --- sessions ---
p, door = run("sessions", ["--counts", "3,6", "--hold-max", "10", "--skip-abandon"], {})
rs = results(p, "sessions")
check("sessions, a unit for each session: units 4 and 7, shared=no, no refusal, PASS", p.returncode == 0 and len(rs) == 2 and rs[0]["count"] == "3" and rs[0]["units"] == "4" and rs[0]["shared"] == "no" and rs[0]["first_refused"] == "none"
      and rs[1]["units"] == "7" and rs[1]["shared"] == "no" and has(p, "PASS sessions 9") and has(p, "PASS units-back 1"), p.stdout[-500:] + p.stderr[-200:])
check("sessions: the holders are named with their units, and each reading point is a step line", bool(rs) and "demo@<address>=3" in rs[0]["holders"] and len(results(p, "step")) >= 6, str(rs))
check("sessions: each step line names its holders, and each sessions line gives MaxConnections", bool(rs) and all(r.get("maxcon") == "1" for r in rs)
      and all("00=1" in s.get("holders", "") for s in results(p, "step")), str(rs) + str(results(p, "step"))[:300])
hold = results(p, "hold")
check("sessions: a sign-out that returns the units at once records seconds=0 for each count", len(hold) == 2 and all(h["end"] == "signout" and h["seconds"] == "0" for h in hold), str(hold))
p, door = run("sessions", ["--counts", "4", "--hold-max", "10", "--skip-abandon"], {"shared_units": True})
rs = results(p, "sessions")
check("sessions, sessions that share a unit: units 2 for 4 sessions, shared=yes", bool(rs) and rs[0]["units"] == "2" and rs[0]["shared"] == "yes", str(rs))
p, door = run("sessions", ["--counts", "5", "--hold-max", "10", "--skip-abandon"], {"refuse_from": 3})
rs = results(p, "sessions")
check("sessions: the first session whose viewer did not open is recorded with its status and the busy page, and the run still passes", p.returncode == 0 and rs and rs[0]["first_refused"] == "3" and rs[0]["status"] == "503" and rs[0]["busy"] == "yes", str(rs))
p, door = run("sessions", ["--counts", "2", "--hold-max", "12", "--skip-abandon"], {"linger": 7})
hold = results(p, "hold")
check("sessions: a unit that lingers after the sign-out is timed in seconds", len(hold) == 1 and hold[0]["end"] == "signout" and hold[0]["seconds"].isdigit() and 5 <= int(hold[0]["seconds"]) <= 12, str(hold))
p, door = run("sessions", ["--counts", "2", "--hold-max", "6", "--skip-abandon"], {"linger": 400})
hold = results(p, "hold")
check("sessions: a unit still held when --hold-max passes records >max, and units-back fails", len(hold) == 1 and hold[0]["seconds"] == ">max" and p.returncode == 1 and startswith(p, "FAIL units-back units 3, baseline 1"), str(hold) + p.stdout[-200:])
p, door = run("sessions", ["--counts", "1", "--hold-max", "20", "--only-abandon"], {"idle_expire": 7})
hold = results(p, "hold")
check("sessions --only-abandon: an abandoned session is dropped with no sign-out and its unit is timed", len(hold) == 1 and hold[0]["end"] == "abandoned" and hold[0]["seconds"].isdigit() and 5 <= int(hold[0]["seconds"]) <= 20
      and not any(e["path"] == "/ocudocket/api/logout" for e in door.log) and results(p, "sessions") == [], str(hold) + p.stdout[-300:])
p, door = run("sessions", ["--counts", "2", "--hold-max", "0", "--skip-abandon", "--keep", "6"], {})
kept = results(p, "keep")
check("sessions --keep: the viewers are checked every 5 s while the sessions stay open", len(kept) >= 1 and all(k["open"] == "2" and k["of"] == "2" for k in kept), str(kept))

# --- basic ---
p, door = run("basic", ["--calls", "3", "--hold-max", "6"], {})
r = result(p, "basic")
check("basic: no unit held by the shared account gives verdict=moment, PASS", p.returncode == 0 and r and r["verdict"] == "moment" and r["holder"] == "none" and r["held_seconds"] == "0" and r["units_before"] == "1", p.stdout[-300:])
p, door = run("basic", ["--calls", "3", "--hold-max", "6"], {"basic_hold": 30})
r = result(p, "basic")
check("basic: a unit that stays after the calls gives verdict=held with the holder, and it is never a FAIL", p.returncode == 0 and bool(r) and r["verdict"] == "held" and r["holder"].startswith("demo@") and r["held_seconds"] == ">max", p.stdout[-300:])
check("basic: the calls are HTTP Basic status calls as the shared account, and the shared password is never printed", sum(1 for e in door.log if e["auth"].startswith("Basic ")) == 3 and SHARED not in p.stdout)

# --- busy ---
p, door = run("busy", [], hold=True)
check("busy: PASS busy and screen-when-full, failed=0, exit 0", p.returncode == 0 and has(p, "PASS busy 2") and has(p, "PASS screen-when-full 3") and has(p, "failed=0"), p.stdout[-500:] + p.stderr[-300:])
r = result(p, "busy")
check("busy: the units equal the enforced units, the Home page and the viewer answered the busy page, and the other paths' statuses are recorded", r and r["units"] == "8" and r["enforced"] == "8" and r["home"] == "503/busy" and r["viewer"] == "503/busy"
      and r["svg"] == "403/-" and r["script"] == "403/-" and r["image"] == "403/-" and r["broker"] == "403/-", str(r))
e = result(p, "busy-end")
check("busy: after the hold ends the units are back at the baseline", e and e["released"] == "yes" and e["units_after"] == e["units_before"], str(e))
p, door = run("busy", [], {"busy_wrong": True}, hold=True)
check("busy: a viewer that answers 403 instead of the busy page is FAIL busy naming the path and the status", p.returncode == 1 and has(p, "FAIL busy viewer 403") and has(p, "PASS screen-when-full 3"), p.stdout[-500:])

p, door = run("busy", [], {"busy_no_store": True}, hold=True)
check("busy: a busy page that is not no-store is FAIL busy naming both pages and the status, and the screen is still checked", p.returncode == 1 and has(p, "FAIL busy home 503; viewer 503") and has(p, "PASS screen-when-full 3"), p.stdout[-500:])
p, door = run("busy", [], hold=True, held=5)
check("busy: a hold that takes fewer units than the instance enforces is FAIL busy naming the units", p.returncode == 1 and startswith(p, "FAIL busy units 5 of the enforced 8"), p.stdout[-500:])
p, door = run("busy", [], {"full_status": 503}, hold=True)
check("busy: a new visitor whose status call is refused while every unit is held is FAIL screen-when-full naming the step and the status", p.returncode == 1 and has(p, "FAIL screen-when-full status 503") and has(p, "PASS busy 2"), p.stdout[-500:])
p, door = run("visitors", ["--count", "3", "--dashboards", "2", "--seconds", "2"], {"viewer_form": True})
check("visitors: a dashboard visitor whose viewer shows the sign-in form is FAIL visitors naming the viewer and the status", p.returncode == 1 and has(p, "FAIL visitors viewer 200") and has(p, "PASS memory 900"), p.stdout[-500:])
p, door = run("visitors", ["--count", "0", "--seconds", "2"])
check("visitors: --count 0 is usage (exit 2), never a vacuous pass", p.returncode == 2 and p.stdout == "" and "PASS" not in p.stdout, p.stdout[-300:] + p.stderr[-200:])
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2"], {"page_status_from": 4})
check("visitors: an eleventh visitor whose page is refused fails eleventh naming the step and the status", p.returncode == 1 and has(p, "FAIL eleventh page 500") and startswith(p, "PASS visitors "), p.stdout[-300:])
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2"], sample_mode="calls4-6")
check("visitors: no reading taken while the visitors ran is FAIL visitors, never a pass on the readings before and after", p.returncode == 1 and startswith(p, "FAIL visitors no reading while the visitors ran"), p.stdout[-400:])
p, door = run("busy", [], {"page_status_from": 4}, hold=True)
check("busy: a new visitor whose page is refused while every unit is held is FAIL screen-when-full naming the step and the status", p.returncode == 1 and has(p, "FAIL screen-when-full page 500") and has(p, "PASS busy 2"), p.stdout[-500:])
hold_env = lambda mode: {"DEMO_CAPACITY_HOLD": "%s -I %s/holdfail.py %s" % (sys.executable, SCRATCH, mode)}
end_of, at = (lambda p: result(p, "hold-end") or {}), (lambda p, prefix: next((i for i, l in enumerate(lines(p)) if l.startswith(prefix)), -1))
p, door = run("busy", [], {}, env_extra=hold_env("fail"))
check("busy: a hold that ends with FAIL and no HELD prints its own lines, masked, and its end with the seconds it was waited for, after FAIL busy", p.returncode == 1 and has(p, "FAIL busy the hold command did not print HELD")
      and has(p, "RESULT hold-line FAIL units 3 holds were asked for and not all took a unit in time") and has(p, "RESULT hold-line holder demo@<address> and <address> took no unit, seen from <loopback>") and has(p, "FAIL screen-when-full no control") and has(p, "failed=3")
      and end_of(p).get("exit") == "1" and end_of(p).get("lines") == "2" and end_of(p).get("seconds", "").isdigit() and 1 <= int(end_of(p).get("seconds") or 0) <= 10 and "203.0.113.9" not in p.stdout and "2001:db8" not in p.stdout and GATE not in p.stdout and SHARED not in p.stdout
      and at(p, "FAIL busy the hold command") < at(p, "RESULT hold-line FAIL units 3 ") < at(p, "RESULT hold-line holder ") < at(p, "RESULT hold-end ") < at(p, "FAIL screen-when-full no control"), p.stdout[-600:])
p, door = run("busy", [], {}, env_extra=hold_env("none"))
check("busy: a hold that prints nothing and exits 0 ends with RESULT hold-end exit=0 and lines=0, and no hold-line", p.returncode == 1 and has(p, "FAIL busy the hold command did not print HELD")
      and end_of(p).get("exit") == "0" and end_of(p).get("lines") == "0" and "RESULT hold-line" not in p.stdout, p.stdout[-600:])
p, door = run("busy", [], {}, env_extra=hold_env("long"))
hl = [l for l in lines(p) if l.startswith("RESULT hold-line ")]
check("busy: a hold of 30 long lines prints the last 20, each masked before it is cut at 200 characters, and counts all 30", len(hl) == 20 and hl[0].startswith("RESULT hold-line line 11 ") and hl[-1].startswith("RESULT hold-line line 30 ")
      and all(len(l) == len("RESULT hold-line ") + 200 and l.endswith("<addres") for l in hl) and "203.0" not in p.stdout and end_of(p).get("exit") == "1" and end_of(p).get("lines") == "30", p.stdout[-400:])
p, door = run("busy", [], {}, env_extra=hold_env("running"))
check("busy: a hold that prints FAIL and is still running ends with RESULT hold-end exit=running and lines=2, after its lines, and the hold never sees the gate password", p.returncode == 1 and has(p, "FAIL busy the hold command did not print HELD")
      and has(p, "RESULT hold-line FAIL units still taking a unit") and has(p, "RESULT hold-line env gate=") and GATE not in p.stdout and end_of(p).get("exit") == "running" and end_of(p).get("lines") == "2" and has(p, "failed=3")
      and at(p, "RESULT hold-line FAIL units still") < at(p, "RESULT hold-line env gate=") < at(p, "RESULT hold-end "), p.stdout[-600:])
p, door = run("busy", [], {}, hold=True)
check("busy: a hold that prints HELD has no RESULT hold-line and no RESULT hold-end", p.returncode == 0 and "RESULT hold-" not in p.stdout, p.stdout[-300:])
p, door = run("sessions", ["--counts", "5", "--hold-max", "5", "--skip-abandon"], {}, sample_mode="calls6-99")
check("sessions: a reading that fails part way prints the refusal line, signs every session out and fails sessions", p.returncode == 1 and startswith(p, "RESULT refusal ")
      and startswith(p, "FAIL sessions the sample command exited 3") and sum(1 for e in door.log if e["path"] == "/ocudocket/api/logout") == 5, p.stdout[-400:])
p, door = run("sessions", ["--counts", "1", "--hold-max", "5", "--only-abandon"], {"viewer_form": True})
check("sessions --only-abandon: an abandoned session whose viewer did not open is FAIL sessions, with no hold recorded", p.returncode == 1 and has(p, "FAIL sessions the abandoned session did not open") and results(p, "hold") == [], p.stdout[-300:])
p, door = run("basic", ["--calls", "2", "--hold-max", "3"], {"basic_refused": True})
check("basic: a status call that is refused is FAIL basic, so no verdict stands for calls that were not measured", p.returncode == 1 and startswith(p, "FAIL basic a status call answered 401"), p.stdout[-300:])
p, door = run("basic", ["--calls", "2", "--hold-max", "3"], {"basic_hold_initial": 8})
r = result(p, "basic")
w = result(p, "basic-wait")
check("basic: a unit the shared account held before the calls is waited for, and the verdict is the calls' own", p.returncode == 0 and bool(r) and r["verdict"] == "moment" and r["units_before"] == "1"
      and bool(w) and w["account_units_cleared_after"].isdigit() and int(w["account_units_cleared_after"]) >= 1, p.stdout[-400:])

# --- tokens that expire during the run (the demo's token lives 60 s; the shell refreshes once on a 401, and signs in again when the refresh is refused) ---
SHORT = ["--count", "2", "--dashboards", "1", "--seconds", "6"]


def visits(door):
    """The door's log of each visitor, by gate cookie, in order."""
    by = {}
    for e in door.log:
        m = re.search(r"ocudocket_gate=(\S+?)(;|$)", e["cookie"])
        if m and e["path"].startswith("/ocudocket"):
            by.setdefault(m.group(1), []).append(e)
    return by


def refresh_calls(v):
    return [i for i, e in enumerate(v) if e["path"] == "/ocudocket/api/refresh"]


p, door = run("visitors", SHORT, {"token_life": 2})
r = result(p, "visitors") or {}
check("tokens that expire during the run: PASS visitors with refused=0 and refreshed counted, exit 0", p.returncode == 0 and has(p, "failed=0") and startswith(p, "PASS visitors ") and r.get("refused") == "0"
      and r.get("refreshed", "").isdigit() and int(r["refreshed"]) >= 2 and has(p, "PASS eleventh 3"), p.stdout[-500:] + p.stderr[-200:])
vs = visits(door)
two = [v for v in vs.values() if any(e["path"] == "/ocudocket/api/v1/kpis" for e in v)]
check("tokens that expire during the run: every visitor refreshes at least once and nobody signs in again (one login and one sign-in.json each, the eleventh included)", len(two) == 2 and all(len(refresh_calls(v)) >= 1 for v in two)
      and door.logins == 3 and door.relogins == 0 and sum(1 for e in door.log if e["path"] == "/ocudocket/sign-in.json") == 3 and door.refreshes >= 2, "%d logins, %d refreshes" % (door.logins, door.refreshes))
check("tokens that expire during the run: refreshed=<n> is the number of calls the refreshes cured, one for each refresh of the two visitors", r.get("refreshed", "").isdigit() and len(two) == 2
      and int(r["refreshed"]) == sum(len(refresh_calls(v)) for v in two), "%s against %s" % (r.get("refreshed"), [len(refresh_calls(v)) for v in two]))
shape = bool(two)
for v in two:
    for i in refresh_calls(v):
        e = v[i]
        sent = json.loads(e["body"]) if e["body"].startswith("{") else {}
        before = [x for x in v[:i] if x["auth"].startswith("Bearer ")]
        after = [x for x in v[i + 1:] if before and (x["method"], x["path"]) == (before[-1]["method"], before[-1]["path"])]
        shape = shape and e["method"] == "POST" and e["auth"] == "" and sent.get("grant_type") == "refresh_token" and sent.get("refresh_token") in door.refresh_ever \
            and bool(e["origin"]) and e["origin"].startswith("http://127.0.0.1:") and bool(before) and bool(after) and after[0]["auth"] != before[-1]["auth"] and after[0]["auth"][7:] in door.refresh_issued
check("tokens that expire during the run: the refresh is a POST with the grant, the login's refresh token, an Origin and no Authorization, and the repeated call carries the new token, not the expired one", shape)

p, door = run("visitors", SHORT, {"token_life": 2, "refresh_refused": True})
r = result(p, "visitors") or {}
vs = visits(door)
two = [v for v in vs.values() if any(e["path"] == "/ocudocket/api/v1/kpis" for e in v)]
check("a refused refresh: the visitor signs in again with the shared account and the run passes with refused=0 and refreshed counted", p.returncode == 0 and startswith(p, "PASS visitors ") and r.get("refused") == "0"
      and r.get("refreshed", "").isdigit() and int(r["refreshed"]) >= 2 and sum(1 for e in door.log if e["path"] == "/ocudocket/api/refresh") >= 2, p.stdout[-500:] + p.stderr[-200:])
again = len(two) == 2 and all(refresh_calls(v) for v in two)
for v in two:
    for i in refresh_calls(v):
        files = [j for j in range(i + 1, len(v)) if v[j]["path"] == "/ocudocket/sign-in.json"]
        logins = [j for j in range(i + 1, len(v)) if v[j]["path"] == "/ocudocket/api/login"]
        again = again and bool(files) and bool(logins) and files[0] < logins[0]
check("a refused refresh: sign-in.json is read again and a new login follows the refused refresh, for each visitor", again and door.relogins >= 2 and door.logins >= 5 and sum(1 for e in door.log if e["path"] == "/ocudocket/sign-in.json") >= 5,
      "%d logins, %d re-logins" % (door.logins, door.relogins))

p, door = run("visitors", SHORT, {"status_status": 401})
vs = visits(door)
paired = bool(vs)
for v in vs.values():
    asked = sum(1 for e in v if e["path"] == "/ocudocket/api/v1/status" and e["auth"].startswith("Bearer "))
    paired = paired and asked == 2 * len(refresh_calls(v))
r = result(p, "visitors") or {}
check("a 401 that survives the refresh is refused, never counted as refreshed: FAIL visitors status 401, refreshed=0, exit 1", p.returncode == 1 and has(p, "FAIL visitors status 401") and has(p, "FAIL eleventh status 401")
      and r.get("refreshed") == "0" and r.get("refused", "0") != "0", p.stdout[-500:])
check("a 401 that survives the refresh: each refused status call is refreshed once and repeated once, and no more", paired and door.refreshes >= 2 and door.relogins == 0, "%d refreshes" % door.refreshes)

p, door = run("visitors", ["--count", "2", "--dashboards", "0", "--seconds", "2"], {"kpis_first_401": True})
r = result(p, "visitors") or {}
kp = [[e for e in v if e["path"] == "/ocudocket/api/v1/kpis"] for v in visits(door).values()]
kp = [k for k in kp if k]
check("a KPIs call refused with a 401 is refreshed once and repeated once with the new token: refused=0, refreshed=2, one refresh and two KPIs calls for each visitor, no new sign-in", p.returncode == 0 and r.get("refused") == "0" and r.get("refreshed") == "2"
      and len(kp) == 2 and all(len(k) == 2 and k[1]["auth"] != k[0]["auth"] and k[1]["auth"][7:] in door.refresh_issued for k in kp) and door.refreshes == 2 and door.relogins == 0, p.stdout[-400:] + str([len(k) for k in kp]))

p, door = run("visitors", SHORT, {"token_life": 2, "refresh_refused": True, "relogin_limit": 0})
r = result(p, "visitors") or {}
files = sum(1 for e in door.log if e["path"] == "/ocudocket/sign-in.json")
vs = visits(door)
two = [v for v in vs.values() if any(e["path"] == "/ocudocket/api/v1/kpis" for e in v)]
once = len(two) == 2 and all(refresh_calls(v) for v in two)
for v in vs.values():
    paths = [e["path"] for e in v]
    # after a refused refresh the visitor reads sign-in.json and asks the login; with both refused the call is not repeated at once
    # (the next status call is the next poll, 2 s after the refused one)
    for i in refresh_calls(v):
        later = [e for e in v[i + 1:] if e["path"] == "/ocudocket/api/v1/status"]
        once = once and paths[i + 1:i + 3] == ["/ocudocket/sign-in.json", "/ocudocket/api/login"] and (not later or later[0]["t"] - v[i - 1]["t"] >= 1.5)
check("a refresh refused with the new sign-in refused too: FAIL visitors status 401, refused counted, exit 1", p.returncode == 1 and has(p, "FAIL visitors status 401") and r.get("refused", "0") != "0" and r.get("refreshed") == "0", p.stdout[-500:])
check("a refresh refused with the new sign-in refused too: sign-in.json is read and the login asked again after each refused refresh, and the call is not repeated when no new token came", files > 3 and once, "%d reads" % files)

p, door = run("visitors", ["--count", "2", "--dashboards", "0", "--seconds", "6"], {"token_life": 1, "refresh_refused_first": True})
r = result(p, "visitors") or {}
two = [v for v in visits(door).values() if any(e["path"] == "/ocudocket/api/v1/kpis" for e in v)]
check("a refresh refused once: the visitor signs in again, and its next refresh uses the new login's refresh token and is not refused (one new sign-in each)", p.returncode == 0 and r.get("refused") == "0" and len(two) == 2
      and all(sum(1 for e in v if e["path"] == "/ocudocket/api/login") == 2 and len(refresh_calls(v)) >= 2 for v in two) and door.refreshes >= 2, p.stdout[-400:] + " %d refreshes, %d re-logins" % (door.refreshes, door.relogins))

p, door = run("visitors", ["--count", "2", "--dashboards", "0", "--seconds", "2"], {"logout_status": 401})
r = result(p, "visitors") or {}
outs = [e for e in door.log if e["path"] == "/ocudocket/api/logout"]
check("a logout refused with a 401 counts as signed out, as the shell reads it: sent once, no refresh, no new sign-in, PASS visitors with refused=0 and refreshed=0", p.returncode == 0 and startswith(p, "PASS visitors ")
      and r.get("refused") == "0" and r.get("refreshed") == "0" and len(outs) == 3 and door.logins == 3 and not any(e["path"] == "/ocudocket/api/refresh" for e in door.log), p.stdout[-400:] + " %d logouts" % len(outs))

p, door = run("sessions", ["--counts", "2", "--hold-max", "10", "--skip-abandon", "--keep", "1"], {"token_life": 1})
hold = results(p, "hold")
outs = [e for e in door.log if e["path"] == "/ocudocket/api/logout"]
check("sessions: a sign-out whose token has expired refreshes it once (no new sign-in) and is sent again, so the sessions end and the unit is timed from a real sign-out", p.returncode == 0 and door.refreshes == 2
      and door.logins == 2 and len(outs) == 4 and all(s["ended"] is not None for s in door.sessions.values() if s["opened"]) and len(hold) == 1 and hold[0]["end"] == "signout" and hold[0]["seconds"].isdigit(),
      p.stdout[-400:] + " %d refreshes, %d logouts" % (door.refreshes, len(outs)))
p, door = run("sessions", ["--counts", "2", "--hold-max", "0", "--skip-abandon", "--keep", "1"], {"token_life": 1, "refresh_refused": True})
check("sessions: a sign-out whose refresh is refused is left at its 401: no sign-in again only to sign out", p.returncode == 1 and startswith(p, "FAIL units-back ") and door.logins == 2 and sum(1 for e in door.log if e["path"] == "/ocudocket/api/refresh") == 2
      and len([e for e in door.log if e["path"] == "/ocudocket/api/logout"]) == 2, p.stdout[-400:] + " %d logins" % door.logins)

# --- Story 18.10: masking, the install hour, units-back, the report ---
p, door = run("sessions", ["--counts", "3", "--hold-max", "10", "--skip-abandon"], {"loopback_holder": True})
rs = results(p, "sessions")
check("masking: a holder at a private address prints as demo@<address> and the units still count (the loopback and IPv6 holders hold no unit, so the run does not print them; the probe below masks each form)", p.returncode == 0 and bool(rs) and "demo@<address>=3" in rs[0]["holders"] and rs[0]["units"] == "4" and rs[0]["shared"] == "no", str(rs) + p.stdout[-200:])
check("masking: no line of the run holds an IPv4 or IPv6 literal", not re.search(r"[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+|[0-9A-Fa-f]*:[0-9A-Fa-f:]*:", p.stdout), p.stdout[-300:])
probe = subprocess.run([sys.executable, "-I", "-c", "import importlib.util, sys, json; s = importlib.util.spec_from_file_location('ct', sys.argv[1]); m = importlib.util.module_from_spec(s); s.loader.exec_module(m); "
                        "print(json.dumps([m.mask_addresses(t) for t in sys.argv[2:]]))", SCRIPT, "demo@10.0.0.2", "_SYSTEM@127.0.0.1", "a@10.0.0.3,b@10.0.0.4", "u@::1", "u@fe80::1%eth0", "u@2001:db8::8a2e:370:7334", "u@::ffff:10.0.0.1", "ocd-hold-3 lu=1", "k=127.1.2.3"],
                       capture_output=True, text=True, timeout=60)
check("masking: demo@10.0.0.2 is demo@<address>, _SYSTEM@127.0.0.1 is _SYSTEM@<loopback>, every other IPv4 and IPv6 literal is <address>, a name with no address is as it was",
      json.loads(probe.stdout or "[]") == ["demo@<address>", "_SYSTEM@<loopback>", "a@<address>,b@<address>", "u@<address>", "u@<address>", "u@<address>", "u@<address>", "ocd-hold-3 lu=1", "k=<loopback>"], probe.stdout + probe.stderr)
probe = subprocess.run([sys.executable, "-I", "-c", "import importlib.util, sys, json; s = importlib.util.spec_from_file_location('ct', sys.argv[1]); m = importlib.util.module_from_spec(s); s.loader.exec_module(m); "
                        "x = m.Sample(3, 0, 0, 0, [{'id': m.mask_addresses('demo@10.0.0.2'), 'lu': 2, 'type': ''}, {'id': m.mask_addresses('demo@10.0.0.9'), 'lu': 1, 'type': ''}, {'id': 'idle', 'lu': 0, 'type': ''}], 0); "
                        "print(json.dumps([x.held(), x.holder_count(), x.account_units('demo')]))", SCRIPT],
                       capture_output=True, text=True, timeout=60)
check("masking: two holders of one account from two addresses keep their units (3) and still count as two holders", json.loads(probe.stdout or "[]") == [{"demo@<address>": 3}, 2, 3], probe.stdout + probe.stderr)
p, door = run("sessions", ["--counts", "3", "--hold-max", "10", "--skip-abandon"], {"install_window": "yes"})
check("install hour: sessions with window=yes prints FAIL install-hour, exits 1, opens no session and signs in nobody", p.returncode == 1 and startswith(p, "FAIL install-hour ")
      and not any(e["path"] in ("/ocudocket/api/login", "/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen") for e in door.log) and has(p, "FAIL units-back no control"), p.stdout[-400:])
p, door = run("busy", [], {"install_window": "yes"}, hold=True)
check("install hour: busy with window=yes prints FAIL install-hour, exits 1, starts no hold and opens nothing", p.returncode == 1 and startswith(p, "FAIL install-hour ")
      and not any(e["path"] in ("/_ctl/hold-on", "/ocudocket/api/login") for e in door.log), p.stdout[-400:])
p, door = run("sessions", ["--counts", "2", "--hold-max", "10", "--skip-abandon"], {"install_window": "no"})
check("install hour: window=no runs as before", p.returncode == 0 and not startswith(p, "FAIL install-hour"), p.stdout[-300:])
p, door = run("sessions", ["--counts", "2", "--hold-max", "10", "--skip-abandon"], {"install_window": "absent"})
check("install hour: a sample with no INSTALL line stops sessions with FAIL install-hour and opens nothing", p.returncode == 1 and startswith(p, "FAIL install-hour ")
      and not any(e["path"] == "/ocudocket/api/login" for e in door.log), p.stdout[-400:])
p, door = run("sessions", ["--counts", "2", "--hold-max", "14", "--skip-abandon"], {"linger": 4})
check("units-back: units that return within --hold-max after a lingering sign-out pass units-back", p.returncode == 0 and has(p, "PASS units-back 1"), p.stdout[-300:])
p, door = run("sessions", ["--counts", "2", "--hold-max", "4", "--skip-abandon"], {"linger": 400})
check("units-back: units still held when --hold-max passes fail units-back, naming the units and the baseline, and the run exits 1", p.returncode == 1 and startswith(p, "FAIL units-back units 3, baseline 1 after ") and not has(p, "PASS units-back 1"), p.stdout[-300:])
p, door = run("busy", [], {}, hold=True)
check("units-back: busy ends with PASS units-back when the hold is released", p.returncode == 0 and has(p, "PASS units-back 1"), p.stdout[-300:])
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2"], {"superset_mem": 250, "host_avail": 5000})
r = result(p, "visitors") or {}
check("memory: superset_mib and host_available_mib of the sample reach RESULT visitors as superset_mib_peak and host_available_min_mib, the memory check unchanged", p.returncode == 0 and r.get("superset_mib_peak") == "250"
      and r.get("host_available_min_mib") == "5000" and r.get("mem_peak_mib") == "900" and r.get("superset") == "0" and has(p, "PASS memory 900"), str(r))
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "3"], {"mem": 800, "mem_busy": 1200, "superset_mem": 200, "superset_mem_busy": 400, "host_avail": 6000, "host_avail_busy": 3000})
r = result(p, "visitors") or {}
check("memory (QA): readings that move while visitors are in give the peak of the instance's and Superset's memory and the minimum of the host's available memory, not the first or last",
      p.returncode == 0 and r.get("mem_peak_mib") == "1200" and r.get("superset_mib_peak") == "400" and r.get("host_available_min_mib") == "3000", str(r))
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2"], {})
r = result(p, "visitors") or {}
check("memory: with no Superset container and no meminfo the figures read none and unknown", r.get("superset_mib_peak") == "none" and r.get("host_available_min_mib") == "unknown", str(r))
check("visitors: without --superset nothing of Superset is asked", not any(e["path"].startswith(("/superset", "/api/v1/")) for e in door.log))
p, door = run("visitors", ["--count", "3", "--dashboards", "1", "--seconds", "2", "--superset", "2"], {"superset_mem": 300})
r = result(p, "visitors") or {}
report_calls = [e for e in door.log if e["path"].startswith(("/superset", "/api/v1/"))]
by_path = {}
for e in report_calls:
    by_path[e["path"]] = by_path.get(e["path"], 0) + 1
check("visitors --superset 2: two visitors ask the page, the chart list, the dataset list, the filter's values, the three charts' recorded queries and the two a picked supplier asks again; the third asks nothing of Superset",
      p.returncode == 0 and r.get("superset") == "2" and by_path == {"/superset/dashboard/late-shipments/": 2, "/api/v1/dashboard/late-shipments/charts": 2, "/api/v1/dashboard/late-shipments/datasets": 2, "/api/v1/chart/data": 12} and has(p, "PASS gate 1")
      and r.get("superset_mib_peak") == "300", str(by_path) + p.stdout[-300:])
check("visitors --superset: the report's calls carry the gate cookie and no token, the reads carry no query, and every post is one of the recorded requests, byte for byte, with the one supplier in place of the marker",
      all("ocudocket_gate=Gc" in e["cookie"] and e["auth"] == "" for e in report_calls) and all("?" not in e["raw"] for e in report_calls if e["method"] == "GET")
      and all((e["raw"], e["body"]) in RECORDED_ASKS for e in report_calls if e["method"] == "POST"))
filtered = [e for e in report_calls if e["method"] == "POST" and "Golden Oven Bakery" in e["body"]]
check("visitors --superset: two queries for each visitor are filtered by the first bar's supplier (the weekly chart and the table)", len(filtered) == 4, str(len(filtered)))
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2", "--superset", "1"], {"ss_data_status": 403})
check("visitors --superset: chart data that answers 403 fails visitors naming the call and the status", p.returncode == 1 and has(p, "FAIL visitors report-data 403"), p.stdout[-300:])
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2", "--superset", "1"], {"ss_page_status": 502})
check("visitors --superset: a report page that answers 502 fails visitors naming the call and the status", p.returncode == 1 and has(p, "FAIL visitors report 502"), p.stdout[-300:])
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2", "--superset", "1"], {"ss_charts_status": 404})
check("visitors --superset: a chart list that answers 404 fails visitors naming report-charts and the status", p.returncode == 1 and has(p, "FAIL visitors report-charts 404"), p.stdout[-300:])
p, door = run("visitors", ["--count", "2", "--dashboards", "1", "--seconds", "2", "--superset", "1"], {"ss_no_supplier": True})
check("visitors --superset: chart data with no supplier to filter by fails visitors naming report-filtered", p.returncode == 1 and has(p, "FAIL visitors report-filtered 0"), p.stdout[-300:])
check("no output of any case holds a private or loopback address", not any(re.search(r"(?<![0-9.])(10|127|172|192)\.[0-9]+\.[0-9]+\.[0-9]+", out) for out, err, door in outputs if "usage:" not in err))

# --- no secret anywhere ---
leaks = []
for out, err, door in outputs:
    for secret in SECRETS + door.secrets:
        if secret in out or secret in err:
            leaks.append(secret[:4])
check("no output of any case holds the gate password, the shared password, a token or a session cookie", not leaks, str(leaks))
check("no output holds a gate cookie value", not any(re.search(r"Gc[0-9]{6}x+", out + err) for out, err, door in outputs))
sys.exit(1 if fails else 0)
PYEOF
python3 -I "$tmp/harness.py" "$root" "$tmp" > "$tmp/harness.out" 2>&1
cat "$tmp/harness.out"
if grep -q '^FAIL' "$tmp/harness.out" || ! grep -q '^PASS' "$tmp/harness.out"; then fails=$((fails + 1)); fi

# --- demo/units.sh against a fake docker ---
fakebin=$tmp/fakebin
mkdir -p "$fakebin"
cat > "$fakebin/docker" <<'EOS'
#!/bin/sh
# compose ps -q iris, compose exec -T iris iris session IRIS -U %SYS (the sample text, or a hold text), stats --no-stream.
printf '%s\n' "$*" >> "$FAKE_DIR/calls"
env | grep -E '^(COMPOSE_FILE|COMPOSE_PROJECT_NAME|DEMO_VOLUME|OCUDOCKET_WEB_PORT)=' >> "$FAKE_DIR/env"
[ -f "$FAKE_DIR/docker-fails" ] && exit 1
case $* in
  "compose ps -q iris") echo cid0001 ;;
  "compose ps -q superset") [ -f "$FAKE_DIR/stats-superset" ] && echo cid0002 ;;
  stats*cid0002) cat "$FAKE_DIR/stats-superset" ;;
  stats*) cat "$FAKE_DIR/stats" ;;
  "compose exec -T iris iris session IRIS -U %SYS")
    text=$(cat)
    printf '%s\n' "$text" >> "$FAKE_DIR/all.in"
    case $text in
      *License.Login*)
        n=$(printf '%s' "$text" | sed -n 's/.*ocd-hold-\([0-9]*\).*/\1/p' | head -n 1)
        printf '%s\n' "$text" >> "$FAKE_DIR/hold.in"
        : > "$FAKE_DIR/held-$n"
        echo "RES held $n 1"
        sleep "$(cat "$FAKE_DIR/hold-sleep" 2>/dev/null || echo 2)"
        rm -f "$FAKE_DIR/held-$n"
        ;;
      *)
        printf '%s\n' "$text" >> "$FAKE_DIR/sample.in"
        cat "$FAKE_DIR/sample.out"
        for f in "$FAKE_DIR"/held-*; do
          [ -e "$f" ] || continue
          echo "RES holder ocd-hold-${f##*-}@10.0.0.9 lu=1 type=User connects=1 cspcon=0 grace=0"
        done
        [ -f "$FAKE_DIR/no-done" ] || echo "RES done"
        ;;
    esac
    ;;
  *) exit 1 ;;
esac
exit 0
EOS
chmod +x "$fakebin/docker"
# a date that tells the hour the case sets, two digits as date -u +%H prints it, so that the install window is a state of the case
# and not of the clock
cat > "$fakebin/date" <<'EOS'
#!/bin/sh
case $* in
  "-u +%H") printf '%02d\n' "$(cat "$FAKE_DIR/hour")" ;;
  *) exec /bin/date "$@" ;;
esac
EOS
chmod +x "$fakebin/date"
mkdir -p "$tmp/tree/demo"
cp demo/units.sh demo/session.sh "$tmp/tree/demo/"
units="$tmp/tree/demo/units.sh"
export FAKE_DIR=$tmp/fake
setup_fake() { # <consumed>
  rm -rf "$FAKE_DIR"
  mkdir -p "$FAKE_DIR"
  printf 'RES units %s 5 8\nRES maxcon 1\nRES holder 00 lu=1 type=User connects=1 cspcon=0 grace=0\nRES holder demo@10.0.0.2 lu=2 type=CSP connects=2 cspcon=2 grace=0\nRES holder _SYSTEM@127.0.0.1 lu=0 type=User connects=1 cspcon=0 grace=0\nRES holder ocd-aux@fe80::1 lu=0 type=User connects=1 cspcon=0 grace=0\n' "$1" > "$FAKE_DIR/sample.out"
  printf '1.5GiB / 7.7GiB\n' > "$FAKE_DIR/stats"
  printf '12\n' > "$FAKE_DIR/hour"
  rm -f "$tmp/tree/demo/.env" "$tmp/tree/demo/state/daily-install"
}
units_run() {
  u_out=$(cd "$tmp/tree" && env -i PATH="$fakebin:/usr/bin:/bin" FAKE_DIR="$FAKE_DIR" ${U_ENV:-} bash demo/units.sh "$@" 2>&1 </dev/null)
  u_rc=$?
}
# host_available_mib is a number where /proc/meminfo can be read (Linux) and unknown where it cannot (macOS)
if [ -r /proc/meminfo ]; then avail='[0-9]+'; else avail='unknown'; fi
setup_fake 3
units_run
want=$'UNITS consumed=3 available=5 enforced=8\nLICENSE maxcon=1\nHOLDER 00 lu=1 type=User connects=1 cspcon=0 grace=0\nHOLDER demo@<address> lu=2 type=CSP connects=2 cspcon=2 grace=0\nHOLDER _SYSTEM@<loopback> lu=0 type=User connects=1 cspcon=0 grace=0\nHOLDER ocd-aux@<address> lu=0 type=User connects=1 cspcon=0 grace=0\nMEMORY iris_mib=1536 superset_mib=none host_available_mib=X\nINSTALL hour=none now=12 window=no'
if [ "$u_rc" -eq 0 ] && [ "$(printf '%s\n' "$u_out" | sed '$d' | sed -E "s/host_available_mib=$avail\$/host_available_mib=X/")" = "$want" ] && printf '%s\n' "$u_out" | tail -n 1 | grep -qE '^SAMPLE seconds=[0-9]+$'; then pass "units.sh: the sample prints UNITS, LICENSE, one HOLDER for each row with its address masked, MEMORY, INSTALL and SAMPLE seconds"; else fail "units.sh sample: rc $u_rc, $u_out"; fi
units_run sample
if [ "$u_rc" -eq 0 ] && printf '%s\n' "$u_out" | grep -q '^UNITS consumed=3'; then pass "units.sh: the word sample does the same"; else fail "units.sh sample word: rc $u_rc"; fi
printf '512MiB / 7.7GiB\n' > "$FAKE_DIR/stats"
units_run
if printf '%s\n' "$u_out" | grep -qE "^MEMORY iris_mib=512 superset_mib=none host_available_mib=$avail\$"; then pass "units.sh: a memory use in MiB is read as it is"; else fail "units.sh MiB: $u_out"; fi
printf '2048KiB / 7.7GiB\n' > "$FAKE_DIR/stats"
units_run
if printf '%s\n' "$u_out" | grep -qE '^MEMORY iris_mib=2 '; then pass "units.sh: a memory use in KiB is converted to MiB"; else fail "units.sh KiB: $u_out"; fi
: > "$FAKE_DIR/stats"
units_run
if [ "$u_rc" -eq 0 ] && printf '%s\n' "$u_out" | grep -qE '^MEMORY iris_mib=unknown '; then pass "units.sh: a memory that docker stats does not give is printed as unknown, and the units are still read"; else fail "units.sh no stats: rc $u_rc, $u_out"; fi
setup_fake 3
printf '300MiB / 1GiB\n' > "$FAKE_DIR/stats-superset"
units_run
if printf '%s\n' "$u_out" | grep -qE "^MEMORY iris_mib=1536 superset_mib=300 host_available_mib=$avail\$"; then pass "units.sh: Superset's container gives superset_mib, and the host's MemAvailable gives host_available_mib (a number where /proc/meminfo is readable, else unknown)"; else fail "units.sh superset memory: $(printf '%s\n' "$u_out" | grep '^MEMORY')"; fi
setup_fake 3
install_line() { printf '%s\n' "$u_out" | grep '^INSTALL '; }
mkdir -p "$tmp/tree/demo/state"
window_ok=1
for case_ in "5 5 yes" "5 4 yes" "5 6 no" "5 3 no" "0 23 yes" "0 0 yes" "0 1 no" "23 22 yes" "23 23 yes" "23 0 no" "x 5 no" "25 24 no" "'' 5 no"; do
  set -- $case_
  printf 'DEMO_INSTALL_HOUR=%s\n' "$(printf '%s' "$1" | tr -d "'")" > "$tmp/tree/demo/.env"
  printf '%s\n' "$2" > "$FAKE_DIR/hour"
  units_run
  if [ "$(install_line | sed -n 's/.*window=//p')" = "$3" ]; then :; else fail "units.sh INSTALL with DEMO_INSTALL_HOUR=$1 at hour $2: $(install_line), wanted window=$3"; window_ok=0; break; fi
done
if [ "$window_ok" = 1 ]; then pass "units.sh: window=yes exactly when DEMO_INSTALL_HOUR is a whole hour of 0 to 23 and now is that hour or the hour before it (23 and 0 wrap), else no"; fi
printf 'DEMO_INSTALL_HOUR=7\nDEMO_INSTALL_HOUR=9\n' > "$tmp/tree/demo/.env"
printf '9\n' > "$FAKE_DIR/hour"
units_run
if [ "$(install_line)" = "INSTALL hour=9 now=9 window=yes" ]; then pass "units.sh: the last DEMO_INSTALL_HOUR line of demo/.env counts, as host-check.sh reads it"; else fail "units.sh last line: $(install_line)"; fi
rm -f "$tmp/tree/demo/.env" "$tmp/tree/demo/state/daily-install"
printf '9\n' > "$FAKE_DIR/hour"
units_run
if [ "$(install_line)" = "INSTALL hour=none now=9 window=no" ]; then pass "units.sh: with no demo/.env the hour is none and the window is no"; else fail "units.sh no env: $(install_line)"; fi
rm -f "$tmp/tree/demo/.env"
printf '9\n' > "$FAKE_DIR/hour"
: > "$tmp/tree/demo/state/daily-install"
units_run
if [ "$(install_line)" = "INSTALL hour=none now=9 window=yes" ]; then pass "units.sh: the marker demo/state/daily-install gives window=yes"; else fail "units.sh marker: $(install_line)"; fi
rm -f "$tmp/tree/demo/state/daily-install"
printf 'DEMO_INSTALL_HOUR=10\n' > "$tmp/tree/demo/.env"
printf '10\n' > "$FAKE_DIR/hour"
rm -f "$FAKE_DIR/calls"
units_run hold 2 1
if [ "$u_rc" -eq 1 ] && [ "$u_out" = "FAIL units inside the daily install hour" ] && [ ! -e "$FAKE_DIR/calls" ]; then pass "units.sh hold inside the window: FAIL units inside the daily install hour, exit 1, the instance is not asked and nothing is held"; else fail "units.sh hold in the window: rc $u_rc, $u_out"; fi
rm -f "$FAKE_DIR/calls"
units_run hold --fill 2
if [ "$u_rc" -eq 1 ] && [ "$u_out" = "FAIL units inside the daily install hour" ] && [ ! -e "$FAKE_DIR/calls" ]; then pass "units.sh hold --fill inside the window: the same refusal"; else fail "units.sh hold --fill in the window: rc $u_rc, $u_out"; fi
printf '12\n' > "$FAKE_DIR/hour"
setup_fake 3
echo 3 > "$FAKE_DIR/hold-sleep"
units_run hold 1 1
if [ "$u_rc" -eq 0 ] && printf '%s\n' "$u_out" | grep -qx 'HELD 1'; then pass "units.sh hold outside the window holds as before"; else fail "units.sh hold outside the window: rc $u_rc, $u_out"; fi
setup_fake 3
texts=$(cat "$FAKE_DIR/sample.in" 2>/dev/null)
units_run
# every text the sample run sent, whatever the fake did with it
texts=$(cat "$FAKE_DIR/all.in")
if printf '%s\n' "$texts" | grep -qiE '(^|[[:space:]{])(s|set)[[:space:]]+\^|(^|[[:space:]{])(k|kill)([[:space:]]|$)|modify|%save|delete|\$increment|\$zts|\$ztimestamp|License\.Login|\$h(orolog)?([^a-z]|$)'; then fail "the sample's session text sets, kills, modifies, saves, deletes, logs in or reads the clock"; else pass "the sample's session text sets, kills, modifies, saves and deletes nothing and takes no unit"; fi
if [ "$(grep -c 'iris session IRIS -U %SYS' "$FAKE_DIR/calls")" = 1 ] && grep -q 'compose exec -T iris iris session IRIS -U %SYS' "$FAKE_DIR/calls"; then pass "units.sh: one session in %SYS through docker compose exec -T iris, and one docker stats read"; else fail "units.sh calls: $(tr '\n' '|' < "$FAKE_DIR/calls")"; fi
setup_fake 3
: > "$FAKE_DIR/docker-fails"
units_run
if [ "$u_rc" -eq 1 ] && [ "$u_out" = "FAIL units the instance could not be read" ]; then pass "units.sh: a docker that fails gives FAIL units the instance could not be read, exit 1"; else fail "units.sh docker fails: rc $u_rc, $u_out"; fi
setup_fake 3
printf 'RES units 3 5 8\n' > "$FAKE_DIR/sample.out"
: > "$FAKE_DIR/no-done"
units_run
if [ "$u_rc" -eq 1 ] && [ "$u_out" = "FAIL units the instance could not be read" ]; then pass "units.sh: a session that does not end its list gives could not be read"; else fail "units.sh cut list: rc $u_rc, $u_out"; fi
setup_fake 3
bad_ok=1
for bad in "extra" "sample extra" "hold" "hold 3" "hold --fill" "hold 0 5" "hold 3 0" "hold x 5" "hold 3 y" "hold 99 5" "hold --fill x" "hold 1 2 3"; do
  # shellcheck disable=SC2086
  units_run $bad
  if [ "$u_rc" -eq 2 ] && printf '%s\n' "$u_out" | grep -q '^usage: bash demo/units.sh' && [ ! -e "$FAKE_DIR/calls" ]; then :; else fail "units.sh '$bad': rc $u_rc, $u_out"; bad_ok=0; break; fi
done
if [ "$bad_ok" = 1 ]; then pass "units.sh: every bad argument is a usage error (exit 2) and asks the instance nothing"; fi
setup_fake 6
echo 6 > "$FAKE_DIR/hold-sleep"
units_run hold --fill 3
if [ "$u_rc" -eq 0 ] && [ "$(printf '%s\n' "$u_out" | grep -c '^HELD ')" = 1 ] && printf '%s\n' "$u_out" | grep -qx 'HELD 3' && [ "$(printf '%s\n' "$u_out" | tail -n 1)" = RELEASED ]; then pass "units.sh hold --fill: it holds the enforced units minus the units consumed apart from the reading session's own (3 of 8), prints HELD 3 and then RELEASED"; else fail "units.sh hold --fill: rc $u_rc, $u_out"; fi
if [ "$(grep -c 'License.Login' "$FAKE_DIR/hold.in")" = 3 ] && grep -q 'License.Login("ocd-hold-1")' "$FAKE_DIR/hold.in" && grep -q 'License.Login("ocd-hold-3")' "$FAKE_DIR/hold.in" && grep -q 'Hang 3' "$FAKE_DIR/hold.in"; then pass "units.sh hold: each hold takes a unit with License.Login under its own name and hangs the given seconds"; else fail "units.sh hold text: $(cat "$FAKE_DIR/hold.in")"; fi
if sed 's/License\.Login("ocd-hold-[0-9]*")//' "$FAKE_DIR/hold.in" | grep -qiE '(^|[[:space:]{])(s|set)[[:space:]]+\^|(^|[[:space:]{])(k|kill)([[:space:]]|$)|modify|%save|delete|\$increment|License\.Login'; then fail "the hold's session text sets, kills, modifies, saves or deletes something: $(cat "$FAKE_DIR/hold.in")"; else pass "units.sh hold: the hold's session text sets, kills, modifies, saves and deletes nothing, and calls nothing but its own License.Login"; fi
setup_fake 2
echo 6 > "$FAKE_DIR/hold-sleep"
units_run hold 3 2
if [ "$u_rc" -eq 0 ] && printf '%s\n' "$u_out" | grep -qx 'HELD 3' && [ "$(printf '%s\n' "$u_out" | tail -n 1)" = RELEASED ]; then pass "units.sh hold <n> <seconds>: it holds n units"; else fail "units.sh hold 3: rc $u_rc, $u_out"; fi
setup_fake 9
units_run hold --fill 2
if [ "$u_rc" -eq 1 ] && printf '%s\n' "$u_out" | grep -q '^FAIL units no free unit to hold'; then pass "units.sh hold --fill with every unit consumed apart from the reading session's: FAIL, nothing started"; else fail "units.sh hold full: rc $u_rc, $u_out"; fi
setup_fake 3
U_ENV="COMPOSE_PROJECT_NAME=elsewhere COMPOSE_FILE=elsewhere.yml DEMO_VOLUME=elsewhere OCUDOCKET_WEB_PORT=1" units_run
U_ENV=""
if [ "$u_rc" -eq 0 ] && [ ! -s "$FAKE_DIR/env" ]; then pass "units.sh: docker compose gets no COMPOSE_FILE, COMPOSE_PROJECT_NAME, DEMO_VOLUME or OCUDOCKET_WEB_PORT from the caller"; else fail "units.sh passes the caller's Compose settings on"; fi
before_files=$(cd "$tmp/tree" && find . | LC_ALL=C sort)
setup_fake 3
units_run
echo 3 > "$FAKE_DIR/hold-sleep"
units_run hold 1 1
after_files=$(cd "$tmp/tree" && find . | LC_ALL=C sort)
if [ "$before_files" = "$after_files" ]; then pass "units.sh writes no file in its folder"; else fail "units.sh wrote a file"; fi
if grep -vE '^[[:space:]]*#|echo "usage|License\.Login' demo/units.sh | sed -E -e 's/<\((address\|loopback)\)>|<(address|loopback)>//g' | sed -e 's,2>/dev/null,,g' -e 's,>/dev/null,,g' -e 's,2>&1,,g' | grep -qE '(^|[^a-z])(sudo|ssh|scp|rsync)[[:space:]]|>[[:space:]]*[^&[:space:]]'; then fail "demo/units.sh writes a file or runs sudo, ssh, scp or rsync"; else pass "demo/units.sh writes no file and runs no sudo, ssh, scp or rsync"; fi
if [ "$(grep -vE '^[[:space:]]*#' demo/units.sh | grep -c 'License.Login')" = 1 ] && [ -x demo/units.sh ] && head -n 1 demo/units.sh | grep -qx '#!/usr/bin/env bash' && bash -n demo/units.sh; then pass "demo/units.sh is executable, parses, and only its hold calls License.Login"; else fail "demo/units.sh's mode, shebang, syntax or Login calls"; fi

# Story 30.17 AC5: the busy case runs the tool through run_tool, run_tool shows its output through show, and show (run here on sample lines) passes the RESULT hold-line and hold-end lines.
cap_show=$(grep -E '^show\(\) ' demo/tests/capacity.test.sh); cap_shown=$(eval "$cap_show"; show "$(printf 'RESULT hold-line FAIL units 8 holds were asked for\nnoise from the hold\nRESULT hold-end exit=running seconds=180 lines=1\n')")
if [ -n "$cap_show" ] && [ "$cap_shown" = "$(printf 'RESULT hold-line FAIL units 8 holds were asked for\nRESULT hold-end exit=running seconds=180 lines=1')" ] && sed -n '/^run_tool() /,/^}/p' demo/tests/capacity.test.sh | grep -qx '  show "\$out"' && sed -n '/^busy)$/,/;;$/p' demo/tests/capacity.test.sh | grep -qx '  run_tool "capacity-test.py busy" busy'; then pass "capacity.test.sh's busy case shows the RESULT hold-line and hold-end lines of the tool's run"; else fail "capacity.test.sh's busy case does not show the RESULT hold-line and hold-end lines of the tool's run"; fi

[ "$fails" -eq 0 ]
