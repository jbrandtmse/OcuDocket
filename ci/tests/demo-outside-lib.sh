# Sourced by ci/tests/demo-outside-check.test.sh, ci/tests/demo-outside-figures.test.sh and ci/tests/demo-presses.test.sh: the stand-in
# for the demo's front door (a threaded HTTP server on 127.0.0.1 whose answers a case sets) and the helpers that run
# demo/outside-check.py against it. The caller sets root (the repository), fails, and the functions pass and fail, and a scratch
# folder tmp. outside_harness <tmp> <cases-file> writes the head below and the cases into <tmp>/harness.py, runs it under python3 -I
# and prints one PASS or FAIL line per case, adding to fails when a case failed or the harness did not finish.
# The head's world(...) is a healthy demo: each keyword changes one answer, and routes name a stand-in route (underscores stand for
# hyphens) whose answers are a list of R(status, body, headers, sleep, proxy), the last one repeating.

outside_head() {
  cat <<'PYEOF'
import calendar
import datetime
import email.utils
import http.server
import json
import os
import re
import socket
import subprocess
import sys
import threading
import time

ROOT = sys.argv[1]
SCRATCH = sys.argv[2]
SCRIPT = os.path.join(ROOT, "demo", "outside-check.py")
PRESSES = os.path.join(ROOT, "demo", "presses.py")
SIGNAL = os.path.join(ROOT, "demo", "host-signal.py")
PASSWORD = "GatePw" + "Aq7Zk2Lm9Xc4Vb8Nd3Rt"
COOKIE = "c0ok1e" + "Qw8Er5Ty2Ui9Op4As7Df3Gh6Jk1Lz0Xc"
SHARED = "SharedPwHs6Jd9Kf2Lg"
TOKEN = "TokXy3Wv8Uq5Tp2Sn7Rm"
SECRETS = (PASSWORD, COOKIE, SHARED, TOKEN)
CHECKS = ["gate", "page", "sign-in", "status", "saved-copy", "host-signal", "host-check", "host-alerts", "weather"]
FIGURES = ["task-checks", "decisions", "reading"]
CHECKS_ALL = CHECKS + FIGURES + ["superset"]
# method, path, the stand-in's route name, the name the check prints; the list is outside-check.py's SUPERSET_DOORS in its order
DOORS = [("GET", "/login/", "door-login-page", "login-page"), ("POST", "/api/v1/security/login", "door-login", "login-api"),
         ("GET", "/users/list/", "door-users", "users-screen"), ("GET", "/roles/list/", "door-roles", "roles-screen"),
         ("GET", "/sqllab/", "door-sqllab", "sqllab"), ("POST", "/api/v1/sqllab/execute/", "door-sqllab-execute", "sqllab-execute"),
         ("GET", "/explore/", "door-explore", "chart-editor"), ("GET", "/tablemodelview/list/", "door-dataset-editor", "dataset-editor"),
         ("POST", "/api/v1/dataset/", "door-dataset-create", "dataset-create"), ("PUT", "/api/v1/chart/1", "door-chart-update", "chart-update"),
         ("DELETE", "/api/v1/chart/1", "door-chart-delete", "chart-delete"), ("GET", "/api/v1/dashboard/", "door-dashboards", "dashboard-list"),
         ("GET", "/api/v1/chart/", "door-charts", "chart-list"), ("GET", "/api/v1/database/", "door-databases", "database-list"),
         ("GET", "/api/v1/dataset/", "door-datasets", "dataset-list"), ("GET", "/superset/dashboard/1/", "door-dashboard-1", "dashboard-1"),
         ("GET", "/api/v1/dashboard/1", "door-dashboard-api-1", "dashboard-api-1"), ("POST", "/api/v1/chart/data", "door-chart-other", "chart-other")]
# the report's own chart-data requests (demo/superset-queries.json): the stand-in answers these as the report's data, any other chart-data call as the door chart-other
RECORDED = {r["name"]: (r["path"], r["body"]) for r in json.load(open(os.path.join(ROOT, "demo", "superset-queries.json")))["requests"]}
DOOR_NAMES = {route: name for _m, _p, route, name in DOORS}
BASE = "2026-12-11T12:00:00Z"

fails = 0
all_outputs = []
all_requests = []


def check(name, ok, detail=""):
    global fails
    if ok:
        print("PASS " + name)
    else:
        fails += 1
        print("FAIL " + name + ((" (" + detail + ")") if detail else ""))
    sys.stdout.flush()


def seconds(text):
    return calendar.timegm(datetime.datetime.strptime(text, "%Y-%m-%dT%H:%M:%SZ").timetuple())


def at(base, delta):
    return (datetime.datetime(1970, 1, 1) + datetime.timedelta(seconds=seconds(base) + delta)).strftime("%Y-%m-%dT%H:%M:%SZ")


def httpdate(base, delta=0):
    return email.utils.formatdate(seconds(base) + delta, usegmt=True)


def R(status=200, body=None, headers=None, sleep=0, proxy=None):
    h = dict(headers or {})
    if proxy:
        h["X-OcuDocket-Proxy"] = proxy
    return {"status": status, "body": body, "headers": h, "sleep": sleep}


TASK_CHECK = {"task": 1, "compared": True, "rows": [{"checked": "a", "expected": {"text": "1", "value": "1"}, "now": {"text": "1", "value": "1"}, "mark": "matches"}]}


def task_check(task, *marks, compared=True):
    return {"task": task, "compared": compared, "rows": [{"checked": "row%d" % i, "now": {"text": "1", "value": "1"}, "mark": m} for i, m in enumerate(marks)]}


def world(base=BASE, captured=3600, written=60, alerts=0, features=(), started=None, last_ok=None, run=0, since=None, fresh=None, restored=None,
          dataset="supplied", as_of="2026-12-11", count="0", data_age=600, **routes):
    status_data = {
        "stateVersion": "1",
        "capturedAt": None if captured is None else at(base, -captured),
        "restoredAt": None if restored is None else at(base, -restored),
        "resetNumber": 1,
        "changesStopped": False,
        "startsFreshAt": fresh,
        "serverTime": base,
        "features": list(features),
    }
    w = {
        "gate": [R(204, headers={"Set-Cookie": "ocudocket_gate=%s; Path=/; HttpOnly; Secure" % COOKIE})],
        "page": [R(200, "page")],
        "signin": [R(200, {"demo": True, "name": "demo", "password": SHARED})],
        "login": [R(200, {"access_token": TOKEN, "refresh_token": "Refresh1"})],
        "status": [R(200, {"asOf": as_of, "dataset": dataset, "stateVersion": "1", "data": status_data})],
        "decisions": [R(200, {"asOf": as_of, "dataset": dataset, "stateVersion": "1", "data": {"count": {"text": "%s decisions" % count, "value": count}, "groups": []}})],
        "decision-stop": [R(200, {"data": {"uid": "stop-buying__all", "state": "open", "options": [
            {"id": "defer", "labels": ["cautious"], "amount": None}, {"id": "cancel", "labels": ["recommended"], "amount": {"text": "$343,457.50", "value": "343457.50"}}]}})],
        "decision-other": [R(200, {"data": {"uid": "shipping-rule__all", "state": "open", "options": [
            {"id": "relax", "labels": [], "amount": {"text": "$1.00", "value": "1.00"}}, {"id": "keep", "labels": ["recommended"], "amount": None}]}})],
        "approve-stop": [R(200, {"data": {"outcome": "applied"}})],
        "approve-other": [R(200, {"data": {"outcome": "applied"}})],
        "log": [R(200, {"data": []})],
        "tc-kpis": [R(200, {"data": [task_check(1, "matches"), task_check(2, "matches", "changed")]})],
        "tc-lots": [R(200, {"data": task_check(4, "matches")})],
        "tc-humidity": [R(200, {"data": {"check": task_check(3, "matches"), "live": {"humidity": {"text": "50%", "value": "50"}, "at": at(base, -data_age), "source": "weather-source", "dataTime": at(base, -data_age)}, "rule": {}}})],
        "logout": [R(200, {})],
        "ss-page": [R(200, "<!DOCTYPE html><html><head></head><body>report</body></html>")],
        "ss-charts": [R(200, {"result": [{"id": 1, "slice_name": "t", "form_data": {"viz_type": "table", "all_columns": ["a", "b"], "metrics": []}}]})],
        "ss-datasets": [R(200, {"result": [{"id": 7, "table_name": "t"}]})],
        "ss-data": [R(200, {"result": [{"data": [{"a": 1, "b": 2}]}]})],
        "outside": [R(200, {
            "written": at(base, -written),
            "alerts": alerts,
            "gatewayStartedAt": None if started is None else at(base, -started),
            "weatherLastOk": None if last_ok is None else at(base, -last_ok),
            "weatherFailedRun": run,
            "weatherFailedSince": None if since is None else at(base, -since),
        }, headers={"Date": httpdate(base)})],
    }
    for _route in DOOR_NAMES:
        w.setdefault(_route, [R(404, "nf", proxy="refused")])
    w.update({k.replace("_", "-"): v for k, v in routes.items()})
    return w


ROUTES = {
    ("POST", "/_demo/gate"): "gate",
    ("GET", "/ocudocket/"): "page",
    ("GET", "/ocudocket/sign-in.json"): "signin",
    ("POST", "/ocudocket/api/login"): "login",
    ("GET", "/ocudocket/api/v1/status"): "status",
    ("GET", "/ocudocket/api/v1/decisions"): "decisions",
    ("GET", "/ocudocket/api/v1/decisions/stop-buying__all"): "decision-stop",
    ("GET", "/ocudocket/api/v1/decisions/shipping-rule__all"): "decision-other",
    ("POST", "/ocudocket/api/v1/decisions/stop-buying__all/approve"): "approve-stop",
    ("POST", "/ocudocket/api/v1/decisions/shipping-rule__all/approve"): "approve-other",
    ("GET", "/ocudocket/api/v1/log"): "log",
    ("GET", "/ocudocket/api/v1/kpis/task-checks"): "tc-kpis",
    ("GET", "/ocudocket/api/v1/lots/next-expiring/task-check"): "tc-lots",
    ("GET", "/ocudocket/api/v1/humidity/task-check"): "tc-humidity",
    ("POST", "/ocudocket/api/logout"): "logout",
    ("GET", "/_demo/outside.json"): "outside",
    ("GET", "/superset/dashboard/late-shipments/"): "ss-page",
    ("GET", "/api/v1/dashboard/late-shipments/charts"): "ss-charts",
    ("GET", "/api/v1/dashboard/late-shipments/datasets"): "ss-datasets",
    ("POST", "/api/v1/chart/data"): "ss-data",
}
for _method, _path, _route, _name in DOORS:
    if (_method, _path) != ("POST", "/api/v1/chart/data"):
        ROUTES[(_method, _path)] = _route


class Server(http.server.ThreadingHTTPServer):
    daemon_threads = True
    request_queue_size = 128

    def handle_error(self, request, client_address):
        pass


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.0"
    fake_date = None

    def log_message(self, *a):
        pass

    def date_time_string(self, timestamp=None):
        return self.fake_date if self.fake_date is not None else super().date_time_string(timestamp)

    def reply(self, r):
        if r["sleep"]:
            time.sleep(r["sleep"])
        self.fake_date = r["headers"].get("Date")
        body = r["body"]
        data = body.encode() if isinstance(body, str) else (b"" if body is None else json.dumps(body).encode())
        self.send_response(r["status"])
        for k, v in r["headers"].items():
            if k != "Date":
                self.send_header(k, v)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(data)

    def handle_any(self):
        n = int(self.headers.get("Content-Length") or 0)
        raw = self.rfile.read(n) if n else b""
        srv = self.server
        cookie_ok = ("ocudocket_gate=" + COOKIE) in (self.headers.get("Cookie") or "")
        entry = {
            "method": self.command,
            "path": self.path,
            "cookie": cookie_ok,
            "has_cookie_header": self.headers.get("Cookie") is not None,
            "bearer": self.headers.get("Authorization") == "Bearer " + TOKEN,
            "gate_header": self.headers.get("X-OcuDocket-Gate"),
            "origin": self.headers.get("Origin"),
            "t": time.monotonic(),
            "auth": self.headers.get("Authorization"),
            "body": raw.decode("utf-8", "replace") if self.command == "POST" else "",
        }
        with srv.lock:
            srv.log.append(entry)
            all_requests.append(entry)
            name = ROUTES.get((self.command, self.path.split("?")[0]))
            n_seen = srv.counts.get(name, 0)
            srv.counts[name] = n_seen + 1
        if name is None:
            return self.reply(R(404, "nf", proxy="refused"))
        seq = srv.world[name]
        r = seq[min(n_seen, len(seq) - 1)]
        if name == "gate":
            if self.headers.get("X-OcuDocket-Gate") != PASSWORD:
                return self.reply(R(403, "no", proxy="refused"))
            return self.reply(r)
        if not cookie_ok:
            if name == "outside":
                return self.reply(R(404, "nf", proxy="refused"))
            return self.reply(R(200, "gate page", proxy="gate"))
        if name == "login":
            try:
                sent = json.loads(raw.decode())
            except ValueError:
                sent = None
            if sent != {"user": "demo", "password": SHARED}:
                return self.reply(R(401, {"error": "no"}))
        if name in ("status", "logout", "decisions", "tc-kpis", "tc-lots", "tc-humidity", "decision-stop", "decision-other", "approve-stop", "approve-other", "log") and not entry["bearer"]:
            return self.reply(R(401, {"error": "no"}))
        if name in ("approve-stop", "approve-other"):
            try:
                sent_press = json.loads(raw.decode())
            except ValueError:
                sent_press = None
            right = {"optionId": "cancel", "amountShown": "343457.50"} if name == "approve-stop" else {"optionId": "keep", "amountShown": None}
            if sent_press != right or self.headers.get("Origin") is None:
                return self.reply(R(400, {"code": "invalid-request", "message": "x"}))
        if name == "ss-data" and (self.path, raw.decode("utf-8", "replace")) not in RECORDED.values():
            return self.reply(srv.world["door-chart-other"][min(srv.counts.get("door-chart-other", 0), len(srv.world["door-chart-other"]) - 1)])
        return self.reply(r)

    do_GET = do_POST = do_HEAD = do_PUT = do_DELETE = handle_any


class Result:
    def __init__(self, rc, out, err, summary, log):
        self.rc = rc
        self.out = out
        self.err = err
        self.summary = summary
        self.log = log
        self.rows = {}
        self.alerts = None
        for line in out.splitlines():
            m = re.match(r"(PASS|SKIP|ALERT|FAIL) (\S+)(?: (.*))?$", line)
            if m:
                self.rows[m.group(2)] = (m.group(1), m.group(3) or "")
            m = re.match(r"alerts=(\d+)$", line)
            if m:
                self.alerts = int(m.group(1))

    def v(self, name):
        return self.rows.get(name, ("-", ""))[0]

    def verdicts(self):
        return " ".join(self.v(c) for c in CHECKS)

    def figures(self):
        return " ".join(self.v(c) for c in FIGURES)

    def count(self, path, method=None):
        return sum(1 for e in self.log if e["path"] == path and (method is None or e["method"] == method))


def free_port():
    s = socket.socket()
    s.bind(("127.0.0.1", 0))
    port = s.getsockname()[1]
    s.close()
    return port


def run(w=None, args=(), password=PASSWORD, extra_env=None, url=None, superset=False, script=None):
    srv = None
    if w is not None:
        srv = Server(("127.0.0.1", 0), Handler)
        srv.world = w
        srv.log = []
        srv.counts = {}
        srv.lock = threading.Lock()
        threading.Thread(target=srv.serve_forever, daemon=True).start()
        target = "http://127.0.0.1:%d" % srv.server_address[1]
    else:
        target = "http://127.0.0.1:%d" % free_port()
    summary_file = os.path.join(SCRATCH, "summary-%d.txt" % len(all_outputs))
    env = {"PATH": os.environ.get("PATH", "/usr/bin:/bin"), "DEMO_OUTSIDE_PAUSE": "0", "DEMO_OUTSIDE_TIMEOUT": "1", "GITHUB_STEP_SUMMARY": summary_file}
    if password is not None:
        env["DEMO_GATE_PASSWORD"] = password
    env.update(extra_env or {})
    flags = list(args) + ([] if superset or script else ["--no-superset"])
    p = subprocess.run([sys.executable, "-I", script or SCRIPT] + flags + [url or target], env=env, capture_output=True, text=True, timeout=240)
    summary = ""
    if os.path.exists(summary_file):
        with open(summary_file) as handle:
            summary = handle.read()
    log = list(srv.log) if srv is not None else []
    if srv is not None:
        srv.shutdown()
        srv.server_close()
    all_outputs.append((p.stdout, p.stderr, summary))
    return Result(p.returncode, p.stdout, p.stderr, summary, log)


def expect(name, r, verdicts, rc, alerts=None):
    ok = r.rc == rc and r.verdicts() == verdicts and (alerts is None or r.alerts == alerts)
    check(name, ok, "rc %s, %s, alerts %s; err %s" % (r.rc, r.verdicts(), r.alerts, r.err[:200]))


P, S, A = "PASS", "SKIP", "ALERT"
ALLPASS = "PASS PASS PASS PASS PASS PASS PASS PASS SKIP"
FIGURE_PATHS = ("/ocudocket/api/v1/decisions", "/ocudocket/api/v1/kpis/task-checks", "/ocudocket/api/v1/lots/next-expiring/task-check", "/ocudocket/api/v1/humidity/task-check")
SUPERSET_ASKED = ("/superset/dashboard/late-shipments/", "/api/v1/dashboard/late-shipments/charts", "/api/v1/dashboard/late-shipments/datasets", "/api/v1/chart/data", RECORDED["ranked"][0]) + tuple(dict.fromkeys(p for _m, p, _r, _n in DOORS))

PYEOF
}

outside_harness() {
  local t=$1 cases=$2
  { outside_head; cat "$cases"; } > "$t/harness.py"
  python3 -I "$t/harness.py" "$root" "$t" > "$t/harness.out" 2>&1
  grep -v '^FAILS=' "$t/harness.out"
  if ! grep -q '^FAILS=0$' "$t/harness.out"; then
    fails=$((fails + 1))
    if ! grep -q '^FAIL ' "$t/harness.out"; then fail "the harness did not finish: $(tail -n 5 "$t/harness.out" | tr '\n' '|')"; fi
  fi
}
