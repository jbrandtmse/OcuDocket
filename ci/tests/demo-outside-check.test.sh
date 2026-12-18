#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.6): demo/outside-check.py against a local stand-in for the demo's front door (a threaded HTTP server on
# 127.0.0.1 whose answers a case sets), demo/host-signal.py against fixture gateway logs, and the workflow demo-check.yml as
# text. No Docker, no network beyond the loopback. The pause between tries is 0 s and the timeout 1 s (the overrides the script
# documents). Pins:
#   - all well: PASS for the eight checks in their order, SKIP weather, alerts=0, exit 0, one sign-out after the sign-in and the
#     status call and none before (the thirteen check lines of a run include `superset`, which every case but the Superset ones turns off with
#     --no-superset);
#   - the `superset` check (Story 18.10), with the report's routes in the stand-in: PASS when the page, the chart list, the dataset
#     list and one chart's names-only query answer and each of the 17 refused areas (sign-in page and API, the user and role screens,
#     SQL Lab and its execute call, the chart and dataset editors, a dataset create, a chart update and delete, the four list APIs,
#     the dashboard and its API by number) answers 404 from the proxy; an ALERT that names the call and its status for a report that
#     answers 502, a chart-data call that answers 403 or no row, and for each area that answers 200, 403 (not the proxy's) or 404 with
#     no proxy header, or holds a result; SKIP
#     superset off with --no-superset, and nothing of Superset asked; SKIP when the gate does not open; no token and no query;
#   - the demo does not answer (a closed port, a gate that times out, a page that times out): ALERT page and SKIP for the rest, or
#     the host signal still read when the page alone is silent; a slow call that a retry answers, a 5xx tried 3 times, a 4xx tried
#     once, a `fresh` page tried 9 times, `fresh` twice and then 200, and the daily install's page with the instance checks skipped;
#   - the gate (no password, 403, no cookie, the gate page again), the sign-in (demo false, a refused login) and the status call
#     (500 three times, a malformed instant, a missing list) each alert their own check and print SKIP for what needs them;
#   - the limits on both sides: saved copy 36 h and 36 h + 1 s and null; host signal 600 s and 601 s; weather 3,600 s and 3,601 s,
#     a run of 3 over 1,800 s and 1,799 s, a run of 2, both references null, the gateway's start alone; no humidity feature;
#   - no serverTime (the daily install's page, a failed page or status call): host-check reads the signal against the Date header
#     of the same answer (600 s passes, 601 s alerts, no usable Date prints SKIP), and the Date header is not used when serverTime
#     is known;
#   - the signal's absence, bad JSON and a missing key, and the alert count in the alert text with no key named;
#   - every decision is the same for instants near 1970, 2026 and 2099, and the script's source names no clock function;
#   - usage errors exit 2; the gate password is read from the environment; the cookie rides every request after the gate and the
#     signal is asked with it; no request carries a query but the recorded chart-data call's;
#   - no output of any case (standard output, standard error, the step summary) holds the gate password, the gate cookie, the
#     shared password or a token, and the summary holds the lines of standard output;
#   - demo/host-signal.py: refused entries left out, the run counted after the newest 200, the run with no 200, lines that are not
#     JSON or not access-log entries ignored (the error log's line for a failed call included), `-` and a fractional start time, and
#     usage errors;
#   - the defaults, by behavior with the real retry loops and the sleep and the request replaced by recorders: a 20 s timeout, a 15 s
#     pause, 3 tries for a call, 9 fresh-page tries;
#   - the workflow: it parses as YAML (ruby, when present), triggers schedule and workflow_dispatch only, read-only permission, the
#     secret only in the step's env, ci.yml's checkout pin, no persisted credentials, the command line, the timeout, the concurrency
#     group and the cron line.
# The stand-in door and the harness's helpers are in ci/tests/demo-outside-lib.sh, which ci/tests/demo-outside-figures.test.sh and
# ci/tests/demo-presses.test.sh share; the checks of Story 18.9 (task-checks, decisions, reading) are pinned in the figures test, and here
# each case sees them skip or pass with the lines of the earlier nine unchanged.
# Needs bash and python3 (3.9 or later). Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root" || exit 1
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

if ! command -v python3 >/dev/null 2>&1; then
  echo "SKIP python3 is missing"
  exit 0
fi

. "$root/ci/tests/demo-outside-lib.sh"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-outside.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT


cat > "$tmp/cases.py" <<'PYEOF'
# --- all well ---

r = run(world())
expect("all well: PASS for the eight checks, SKIP weather, alerts=0, exit 0", r, ALLPASS, 0, 0)
lines = r.out.splitlines()
check("all well: the lines come in the order of the checks and end with alerts=0", [l.split()[1] for l in lines[:-1]] == CHECKS_ALL and lines[-1] == "alerts=0" and lines[-2] == "SKIP superset off", r.out)
check("all well: the step summary holds the lines of standard output", r.summary == r.out and r.summary != "")
paths = [(e["method"], e["path"]) for e in r.log]
login_i = paths.index(("POST", "/ocudocket/api/login")) if ("POST", "/ocudocket/api/login") in paths else -1
status_i = paths.index(("GET", "/ocudocket/api/v1/status")) if ("GET", "/ocudocket/api/v1/status") in paths else -1
logout_i = paths.index(("POST", "/ocudocket/api/logout")) if ("POST", "/ocudocket/api/logout") in paths else -1
check("logout after sign-in: one sign-out, after the login and the status call", r.count("/ocudocket/api/logout") == 1 and 0 <= login_i < status_i < logout_i, str(paths))
check("every request but the gate's carries the gate cookie, and the gate's carries the password header and no cookie",
      all(e["cookie"] for e in r.log[1:]) and r.log[0]["path"] == "/_demo/gate" and not r.log[0]["has_cookie_header"] and r.log[0]["gate_header"] == PASSWORD, str(r.log[:2]))
check("outside.json is asked with the cookie, once", r.count("/_demo/outside.json") == 1 and [e for e in r.log if e["path"] == "/_demo/outside.json"][0]["cookie"])
check("the status call and the sign-out carry the token", all(e["bearer"] for e in r.log if e["path"] in ("/ocudocket/api/v1/status", "/ocudocket/api/logout")))

# --- the demo does not answer ---

r = run(None)
expect("demo down (a closed port): ALERT page, SKIP for every other check, exit 1", r, "SKIP ALERT SKIP SKIP SKIP SKIP SKIP SKIP SKIP", 1, 1)
r = run(world(gate=[R(204, sleep=3)]))
expect("demo down (the gate times out on every try): ALERT page, the rest SKIP", r, "SKIP ALERT SKIP SKIP SKIP SKIP SKIP SKIP SKIP", 1, 1)
check("demo down: the gate is tried 3 times", r.count("/_demo/gate") == 3, str(r.count("/_demo/gate")))
r = run(world(page=[R(200, "p", sleep=3)]))
expect("paused container (the page times out on every try): ALERT page, sign-in, status and saved-copy SKIP, the host signal still read", r, "PASS ALERT SKIP SKIP SKIP PASS PASS PASS SKIP", 1, 1)
check("paused container: the page is tried 3 times", r.count("/ocudocket/") == 3, str(r.count("/ocudocket/")))

# --- retries ---

r = run(world(status=[R(200, {"data": {"serverTime": BASE}}, sleep=3)] + [world()["status"][0]]))
expect("one slow call: the first status try times out, the second answers: PASS, no alert", r, ALLPASS, 0, 0)
check("one slow call: the status call was asked twice", r.count("/ocudocket/api/v1/status") == 2)
r = run(world(signin=[R(503, "x"), world()["signin"][0]]))
expect("one 503 at sign-in.json, then the form: PASS, no alert", r, ALLPASS, 0, 0)
r = run(world(status=[R(500, "x")]))
expect("status 500 on every try: ALERT status, saved-copy SKIP", r, "PASS PASS PASS ALERT SKIP PASS PASS PASS SKIP", 1, 1)
check("status 500: tried 3 times, and the sign-out still follows", r.count("/ocudocket/api/v1/status") == 3 and r.count("/ocudocket/api/logout") == 1)
r = run(world(status=[R(200, "[" * 1000000 + "]" * 1000000)]))
expect("status: a deeply nested body: ALERT status, no traceback", r, "PASS PASS PASS ALERT SKIP PASS PASS PASS SKIP", 1, 1)
check("status: a deeply nested body ends in the report, not a traceback", "Traceback" not in r.err and r.alerts == 1, r.err[:200])
r = run(world(status=[R(404, "x")]))
expect("status 404: ALERT status", r, "PASS PASS PASS ALERT SKIP PASS PASS PASS SKIP", 1, 1)
check("status 404: a 4xx is asked once", r.count("/ocudocket/api/v1/status") == 1)
r = run(world(page=[R(503, "fresh", proxy="fresh")]))
expect("restarting (a fresh page on every try): ALERT page after 9 tries", r, "PASS ALERT SKIP SKIP SKIP PASS PASS PASS SKIP", 1, 1)
check("restarting: the page is asked 9 times", r.count("/ocudocket/") == 9, str(r.count("/ocudocket/")))
r = run(world(page=[R(503, "fresh", proxy="fresh"), R(503, "fresh", proxy="fresh"), R(200, "p")]))
expect("restore in progress (fresh twice, then 200): PASS page", r, ALLPASS, 0, 0)
check("restore in progress: the page is asked 3 times", r.count("/ocudocket/") == 3)
r = run(world(page=[R(404, "x")]))
expect("page 404: ALERT page, asked once", r, "PASS ALERT SKIP SKIP SKIP PASS PASS PASS SKIP", 1, 1)
check("page 404: a 4xx is asked once", r.count("/ocudocket/") == 1)
r = run(world(page=[R(502, "x")]))
expect("page 502 on every try: ALERT page", r, "PASS ALERT SKIP SKIP SKIP PASS PASS PASS SKIP", 1, 1)
check("page 502: tried 3 times", r.count("/ocudocket/") == 3)

# --- the daily install ---

r = run(world(page=[R(503, "install", proxy="install")]))
expect("daily install: PASS page, SKIP sign-in, status and saved-copy, host-check read against the signal's own Date header, exit 0", r, "PASS PASS SKIP SKIP SKIP PASS PASS PASS SKIP", 0, 0)
check("daily install: the instance is not asked for sign-in.json, the login or the status call", r.count("/ocudocket/sign-in.json") == 0 and r.count("/ocudocket/api/login") == 0 and r.count("/ocudocket/api/v1/status") == 0 and r.count("/ocudocket/api/logout") == 0)
r = run(world(page=[R(503, "install", proxy="install")], alerts=1))
expect("daily install with an active host alert: host-alerts still alerts", r, "PASS PASS SKIP SKIP SKIP PASS PASS ALERT SKIP", 1, 1)
INSTALL = [R(503, "install", proxy="install")]
r = run(world(page=INSTALL, written=601))
expect("daily install, the host check stopped (signal 601 s older than its answer's Date): ALERT host-check", r, "PASS PASS SKIP SKIP SKIP PASS ALERT PASS SKIP", 1, 1)
check("daily install, stale signal: the alert text gives the age and the limit only", r.rows["host-check"][1] == "the host signal is 601 s old, limit 600 s", r.rows["host-check"][1])
r = run(world(page=INSTALL, written=600))
expect("daily install, signal exactly 600 s older than its answer's Date: PASS host-check", r, "PASS PASS SKIP SKIP SKIP PASS PASS PASS SKIP", 0, 0)
w = world(page=INSTALL)
w["outside"] = [R(200, w["outside"][0]["body"], headers={"Date": "garbage"})]
r = run(w)
expect("daily install, no usable Date header: SKIP host-check, nothing else changes", r, "PASS PASS SKIP SKIP SKIP PASS SKIP PASS SKIP", 0, 0)
w = world(page=INSTALL)
w["outside"] = [R(200, w["outside"][0]["body"], headers={"Date": httpdate(BASE, 99999)})]
r = run(w)
expect("daily install, a Date far ahead of the signal: ALERT host-check (the answer's Date is the reference)", r, "PASS PASS SKIP SKIP SKIP PASS ALERT PASS SKIP", 1, 1)
w = world()
w["outside"] = [R(200, w["outside"][0]["body"], headers={"Date": httpdate(BASE, 99999)})]
r = run(w)
expect("status gave serverTime: the Date header is not used, host-check passes by serverTime", r, ALLPASS, 0, 0)

# --- the gate ---

r = run(world(), password=None)
expect("gate: no password in the environment: ALERT gate, the rest SKIP, exit 1", r, "ALERT SKIP SKIP SKIP SKIP SKIP SKIP SKIP SKIP", 1, 1)
r = run(world(), password="")
expect("gate: an empty password: ALERT gate", r, "ALERT SKIP SKIP SKIP SKIP SKIP SKIP SKIP SKIP", 1, 1)
r = run(world(), password=PASSWORD + "x")
expect("gate: a wrong password (403): ALERT gate, the rest SKIP", r, "ALERT SKIP SKIP SKIP SKIP SKIP SKIP SKIP SKIP", 1, 1)
check("gate: a 403 is asked once", r.count("/_demo/gate") == 1)
r = run(world(), password=PASSWORD + "\n")
expect("gate: a password with a trailing newline: ALERT gate, nothing asked", r, "ALERT SKIP SKIP SKIP SKIP SKIP SKIP SKIP SKIP", 1, 1)
check("gate: the alert for a trailing newline says the password has a character that is not printable ASCII, and the gate is not asked", "not printable ASCII" in r.rows.get("gate", ("", ""))[1] and r.count("/_demo/gate") == 0, r.out)
r = run(world(gate=[R(204)]))
expect("gate: 204 with no cookie: ALERT gate", r, "ALERT SKIP SKIP SKIP SKIP SKIP SKIP SKIP SKIP", 1, 1)
r = run(world(page=[R(200, "gate page", proxy="gate")]))
expect("gate: the gate page answers although the cookie was sent: ALERT gate", r, "ALERT SKIP SKIP SKIP SKIP PASS PASS PASS SKIP", 1, 1)
r = run(world(gate=[R(502, "x")]))
expect("gate: a 502 on every try: ALERT gate", r, "ALERT SKIP SKIP SKIP SKIP SKIP SKIP SKIP SKIP", 1, 1)

# --- sign-in and status ---

r = run(world(signin=[R(200, {"demo": False, "name": "demo", "password": SHARED})]))
expect("sign-in: demo false: ALERT sign-in, status and saved-copy SKIP", r, "PASS PASS ALERT SKIP SKIP PASS PASS PASS SKIP", 1, 1)
check("sign-in: demo false: no login, no sign-out", r.count("/ocudocket/api/login") == 0 and r.count("/ocudocket/api/logout") == 0)
r = run(world(signin=[R(200, {"demo": True, "name": "", "password": SHARED})]))
expect("sign-in: an empty name: ALERT sign-in", r, "PASS PASS ALERT SKIP SKIP PASS PASS PASS SKIP", 1, 1)
r = run(world(signin=[R(200, "not json")]))
expect("sign-in: sign-in.json is not JSON: ALERT sign-in", r, "PASS PASS ALERT SKIP SKIP PASS PASS PASS SKIP", 1, 1)
r = run(world(login=[R(401, {"error": "no"})]))
expect("sign-in: the login answers 401: ALERT sign-in", r, "PASS PASS ALERT SKIP SKIP PASS PASS PASS SKIP", 1, 1)
check("sign-in: a refused login is asked once and no sign-out follows", r.count("/ocudocket/api/login") == 1 and r.count("/ocudocket/api/logout") == 0)
r = run(world(login=[R(200, {"refresh_token": "x"})]))
expect("sign-in: the login answers no access_token: ALERT sign-in", r, "PASS PASS ALERT SKIP SKIP PASS PASS PASS SKIP", 1, 1)
w = world()
w["status"] = [R(200, {"data": {"capturedAt": None, "serverTime": "2026-13-01T00:00:00Z", "features": []}})]
r = run(w)
expect("status: a malformed serverTime: ALERT status, saved-copy SKIP, the checks that need serverTime SKIP, host-check read against the Date header", r, "PASS PASS PASS ALERT SKIP PASS PASS PASS SKIP", 1, 1)
w = world()
w["status"] = [R(200, {"data": {"capturedAt": "yesterday", "serverTime": BASE, "features": []}})]
r = run(w)
expect("status: a malformed capturedAt: ALERT status, saved-copy SKIP", r, "PASS PASS PASS ALERT SKIP PASS PASS PASS SKIP", 1, 1)
w = world()
w["status"] = [R(200, {"data": {"capturedAt": None, "serverTime": BASE, "features": "humidity"}})]
r = run(w)
expect("status: features is not a list: ALERT status", r, "PASS PASS PASS ALERT SKIP PASS PASS PASS SKIP", 1, 1)
w = world()
w["status"] = [R(200, {"data": {"serverTime": BASE, "features": []}})]
r = run(w)
expect("status: no capturedAt key: ALERT status", r, "PASS PASS PASS ALERT SKIP PASS PASS PASS SKIP", 1, 1)

# --- the limits, and the same decisions at three dates ---

LIMITS = [
    ("saved copy exactly 36 h old", dict(captured=129600), "saved-copy", P),
    ("saved copy 36 h and 1 s old", dict(captured=129601), "saved-copy", A),
    ("saved copy null", dict(captured=None), "saved-copy", A),
    ("saved copy 1 h old", dict(captured=3600), "saved-copy", P),
    ("host signal 600 s old", dict(written=600), "host-check", P),
    ("host signal 601 s old", dict(written=601), "host-check", A),
    ("daily install page, host signal 600 s old", dict(written=600, page=[R(503, "install", proxy="install")]), "host-check", P),
    ("daily install page, host signal 601 s old", dict(written=601, page=[R(503, "install", proxy="install")]), "host-check", A),
    ("no active host alert", dict(alerts=0), "host-alerts", P),
    ("2 active host alerts", dict(alerts=2), "host-alerts", A),
    ("weather: last ok 3,600 s ago", dict(features=["humidity"], last_ok=3600), "weather", P),
    ("weather: last ok 3,601 s ago", dict(features=["humidity"], last_ok=3601), "weather", A),
    ("weather: last ok 2 h ago, gateway started 10 min ago", dict(features=["humidity"], last_ok=7200, started=600), "weather", P),
    ("weather: only the gateway's start, 10 min ago", dict(features=["humidity"], started=600), "weather", P),
    ("weather: only the gateway's start, 3,601 s ago", dict(features=["humidity"], started=3601), "weather", A),
    ("weather: no answer and no start known", dict(features=["humidity"]), "weather", A),
    ("weather: a run of 3 since 1,800 s", dict(features=["humidity"], last_ok=3000, run=3, since=1800), "weather", A),
    ("weather: a run of 3 since 1,799 s", dict(features=["humidity"], last_ok=3000, run=3, since=1799), "weather", P),
    ("weather: a run of 2 since 2 h, last ok recent", dict(features=["humidity"], last_ok=300, run=2, since=7200), "weather", P),
    ("weather: a run of 4 since 3,000 s, last ok recent", dict(features=["humidity"], last_ok=3500, run=4, since=3000), "weather", A),
    ("weather: no humidity feature, nothing known", dict(), "weather", S),
    ("weather: no humidity feature, a stale reading", dict(last_ok=99999), "weather", S),
]
decisions = {}
for base in (BASE, "1970-01-05T00:00:00Z", "2099-06-01T00:00:00Z"):
    for name, kw, which, want in LIMITS:
        r = run(world(base=base, **kw))
        got = r.v(which)
        decisions.setdefault(name, []).append(got)
        if base == BASE:
            check("limit: %s: %s %s" % (name, want, which), got == want, "got %s" % got)
            if which == "host-alerts" and want == A:
                check("host-alerts: the text gives the count only ('%s')" % r.rows[which][1], r.rows[which][1] == "2 active")
for name, got in decisions.items():
    check("clock-free: %s decides the same near 1970, 2026 and 2099" % name, len(set(got)) == 1, str(got))

# --- the signal ---

r = run(world(outside=[R(404, "nf")]))
expect("host signal missing (404): ALERT host-signal, host-check, host-alerts and weather SKIP", r, "PASS PASS PASS PASS PASS ALERT SKIP SKIP SKIP", 1, 1)
r = run(world(outside=[R(200, "not json")]))
expect("host signal is not JSON: ALERT host-signal", r, "PASS PASS PASS PASS PASS ALERT SKIP SKIP SKIP", 1, 1)
good = world()["outside"][0]["body"]
for key in sorted(good):
    broken = {k: v for k, v in good.items() if k != key}
    r = run(world(outside=[R(200, broken)]))
    check("host signal without %s: ALERT host-signal" % key, r.v("host-signal") == A and r.rc == 1, r.verdicts())
r = run(world(outside=[R(200, dict(good, alerts="2"))]))
check("host signal with alerts as text: ALERT host-signal", r.v("host-signal") == A)
r = run(world(outside=[R(200, dict(good, written="2026-12-11 11:59:00"))]))
check("host signal with a malformed instant: ALERT host-signal", r.v("host-signal") == A)
r = run(world(outside=[R(200, dict(good, extra=1))]))
check("host signal with an extra key: still read", r.v("host-signal") == P)
r = run(world(outside=[R(500, "x")]))
check("host signal answering 500 on every try: ALERT host-signal, asked 3 times", r.v("host-signal") == A and r.count("/_demo/outside.json") == 3)
r = run(world(alerts=2, features=["humidity"], last_ok=100))
check("two active host alerts: the line is exactly 'ALERT host-alerts 2 active' and the exit is 1", r.rows["host-alerts"] == (A, "2 active") and r.rc == 1)

# --- the Superset report ---

r = run(world(), superset=True)
check("superset: all well, the report opens and reads and every door answers 404: PASS superset, alerts=0, exit 0", r.v("superset") == P and r.rc == 0 and r.alerts == 0 and r.verdicts() == ALLPASS, r.out)
asked = [(e["method"], e["path"]) for e in r.log if e["path"] in SUPERSET_ASKED]
check("superset: the page, the chart list, the dataset list, one recorded chart-data call and then each of the %d refused areas (the column-only query last), each asked once, in that order" % len(DOORS),
      asked == [("GET", "/superset/dashboard/late-shipments/"), ("GET", "/api/v1/dashboard/late-shipments/charts"), ("GET", "/api/v1/dashboard/late-shipments/datasets"), ("POST", RECORDED["ranked"][0])] + [(m, p) for m, p, _r, _n in DOORS], str(asked))
check("superset: the areas asked are the named ones of AC 8: sign-in, user and role screens, SQL Lab, the editors, a dataset create, a chart update and delete",
      {n for _m, _p, _r, n in DOORS} >= {"login-page", "login-api", "users-screen", "roles-screen", "sqllab", "sqllab-execute", "chart-editor", "dataset-editor", "dataset-create", "chart-update", "chart-delete"})
check("superset: every one of those requests carries the gate cookie and no token", all(e["cookie"] and e["auth"] is None for e in r.log if e["path"] in SUPERSET_ASKED))
data = [e for e in r.log if e["path"] == RECORDED["ranked"][0]][0]
check("superset: the chart-data call is the report's own recorded ranked-chart request, byte for byte, as read from demo/superset-queries.json", data["body"] == RECORDED["ranked"][1])
other = [e for e in r.log if e["path"] == "/api/v1/chart/data"]
check("superset: the chart-other door is one column-only query on the report's dataset (the id the dataset list gave), with no metric, SQL, WHERE or HAVING text",
      len(other) == 1 and json.loads(other[0]["body"])["datasource"] == {"id": 7, "type": "table"} and json.loads(other[0]["body"])["queries"] == [{"columns": ["supplier"], "metrics": [], "row_limit": 10}]
      and not any(w in other[0]["body"] for w in ("sqlExpression", "where", "having", "filters")), str(other))
check("superset: the chart-other door is not a recorded request, so the stand-in treats it as one the proxy refuses", (other[0]["path"], other[0]["body"]) not in RECORDED.values())
r = run(world(door_chart_other=[R(200, {"result": [{"data": [{"supplier": "x"}]}]})]), superset=True)
check("superset: a column-only query that Superset answers with rows (the proxy passed it): ALERT superset chart-other 200, exit 1, and the alert text holds the call and the status only", r.rows.get("superset") == (A, "chart-other 200") and r.rc == 1 and "supplier" not in r.out, r.out)
r = run(world(door_chart_other=[R(403, {"message": "Forbidden"})]), superset=True)
check("superset: a column-only query that Superset itself refuses with 403 (no proxy rule): ALERT superset chart-other 403", r.rows.get("superset") == (A, "chart-other 403") and r.rc == 1, r.out)
r = run(world())
check("superset: with --no-superset the line is SKIP superset off and nothing of Superset is asked", r.rows.get("superset") == (S, "off") and not [e for e in r.log if e["path"] in SUPERSET_ASKED], r.out)
r = run(world(ss_page=[R(502, "x")]), superset=True)
check("superset: a report that answers 502 on every try: ALERT superset page 502, exit 1, tried 3 times", r.rows.get("superset") == (A, "page 502") and r.rc == 1 and r.count("/superset/dashboard/late-shipments/") == 3, r.out)
r = run(world(ss_page=[R(200, "gate page", proxy="gate")]), superset=True)
check("superset: the gate page in place of the report: ALERT superset page 200", r.rows.get("superset") == (A, "page 200"), r.out)
r = run(world(ss_page=[R(200, "plain text")]), superset=True)
check("superset: a 200 that is not HTML: ALERT superset page 200", r.rows.get("superset") == (A, "page 200"), r.out)
r = run(world(ss_charts=[R(404, "x")]), superset=True)
check("superset: the chart list refused: ALERT superset charts 404", r.rows.get("superset") == (A, "charts 404"), r.out)
r = run(world(ss_datasets=[R(200, {"result": []})]), superset=True)
check("superset: no dataset listed: ALERT superset datasets 200", r.rows.get("superset") == (A, "datasets 200"), r.out)
r = run(world(ss_data=[R(403, {"message": "Forbidden"})]), superset=True)
check("superset: chart data refused: ALERT superset chart-data 403", r.rows.get("superset") == (A, "chart-data 403"), r.out)
r = run(world(ss_data=[R(200, {"result": [{"data": []}]})]), superset=True)
check("superset: chart data with no row: ALERT superset chart-data 200", r.rows.get("superset") == (A, "chart-data 200"), r.out)
for door in DOOR_NAMES:
    r = run(world(**{door: [R(200, "open")]}), superset=True)
    check("superset: %s answers 200: ALERT superset %s 200" % (door, DOOR_NAMES[door]), r.rows.get("superset") == (A, "%s 200" % DOOR_NAMES[door]) and r.rc == 1, r.out)
    r = run(world(**{door: [R(403, {"message": "Forbidden"})]}), superset=True)
    check("superset: %s answers 403, not the proxy's 404: ALERT superset %s 403" % (door, DOOR_NAMES[door]), r.rows.get("superset") == (A, "%s 403" % DOOR_NAMES[door]) and r.rc == 1, r.out)
    r = run(world(**{door: [R(404, "nf")]}), superset=True)
    check("superset: %s answers 404 with no proxy header (Superset's own answer): ALERT superset %s 404" % (door, DOOR_NAMES[door]), r.rows.get("superset") == (A, "%s 404" % DOOR_NAMES[door]) and r.rc == 1, r.out)
r = run(world(door_dashboards=[R(200, {"ids": [1], "result": []})]), superset=True)
check("superset: an open list API holding a result: ALERT superset dashboard-list 200", r.rows.get("superset") == (A, "dashboard-list 200"), r.out)
r = run(world(door_dashboards=[R(404, {"result": [1]}, proxy="refused")]), superset=True)
check("superset: a 404 that holds a result is not shut: ALERT superset dashboard-list 404", r.rows.get("superset") == (A, "dashboard-list 404"), r.out)
r = run(world(door_login=[R(200, {"access_token": "x"})]), superset=True)
check("superset: an open sign-in API: ALERT superset login-api 200", r.rows.get("superset") == (A, "login-api 200"), r.out)
r = run(world(door_login=[R(200, {"access_token": "x"})]), superset=True)
check("superset: the alert text holds the call and the status only", re.fullmatch(r"ALERT superset [a-z0-9-]+ [0-9]+", "ALERT superset " + r.rows["superset"][1]) is not None and "x" not in r.rows["superset"][1].split()[-1])
r = run(world(), superset=True, password=PASSWORD + "x")
check("superset: the gate refuses: SKIP superset, nothing of Superset asked", r.v("superset") == S and not [e for e in r.log if e["path"] in SUPERSET_ASKED], r.out)
r = run(None, superset=True)
check("superset: the demo does not answer: SKIP superset", r.v("superset") == S, r.out)
r = run(world(page=INSTALL), superset=True)
check("superset: during the daily install the instance is being swapped: SKIP superset, nothing of Superset asked", r.v("superset") == S and not [e for e in r.log if e["path"] in SUPERSET_ASKED], r.out)

# --- usage ---

for label, args, url, pw in [
    ("no address", [], "", PASSWORD),
    ("an unknown flag", ["--bogus"], None, PASSWORD),
    ("an ftp address", [], "ftp://127.0.0.1:1", PASSWORD),
    ("an address with a path", [], "http://127.0.0.1:1/ocudocket/", PASSWORD),
    ("an address with a query", [], "http://127.0.0.1:1/?a=b", PASSWORD),
    ("no scheme", [], "127.0.0.1:1", PASSWORD),
]:
    cmd = [sys.executable, "-I", SCRIPT] + args + ([url] if url else [])
    if url is None:
        cmd += ["http://127.0.0.1:1"]
    p = subprocess.run(cmd, env={"PATH": os.environ.get("PATH", "/usr/bin:/bin"), "DEMO_GATE_PASSWORD": pw, "DEMO_OUTSIDE_PAUSE": "0", "DEMO_OUTSIDE_TIMEOUT": "1"}, capture_output=True, text=True, timeout=60)
    all_outputs.append((p.stdout, p.stderr, ""))
    check("usage: %s exits 2 and prints no check line" % label, p.returncode == 2 and "alerts=" not in p.stdout, "rc %s" % p.returncode)
p = subprocess.run([sys.executable, "-I", SCRIPT, "http://127.0.0.1:1", "http://127.0.0.1:2"], env={"PATH": os.environ.get("PATH", "/usr/bin:/bin")}, capture_output=True, text=True, timeout=60)
check("usage: two addresses exit 2", p.returncode == 2)
r = run(world(), args=["--insecure"])
expect("--insecure is accepted", r, ALLPASS, 0, 0)
r = run(world(logout=[R(500, "x")]))
expect("logout answers 500: no alert, exit 0", r, ALLPASS, 0, 0)
check("logout answers 500: it is asked once, never retried", r.count("/ocudocket/api/logout") == 1)
r = run(world(logout=[R(200, {}, sleep=3)]))
expect("logout times out: no alert, exit 0", r, ALLPASS, 0, 0)
for var, value in [
    ("DEMO_OUTSIDE_TIMEOUT", "20"), ("DEMO_OUTSIDE_TIMEOUT", "1"), ("DEMO_OUTSIDE_TIMEOUT", "0"), ("DEMO_OUTSIDE_TIMEOUT", "1.5"),
    ("DEMO_OUTSIDE_TIMEOUT", "-1"), ("DEMO_OUTSIDE_TIMEOUT", "abc"), ("DEMO_OUTSIDE_TIMEOUT", ""),
    ("DEMO_OUTSIDE_PAUSE", "0"), ("DEMO_OUTSIDE_PAUSE", "7"), ("DEMO_OUTSIDE_PAUSE", "1.5"), ("DEMO_OUTSIDE_PAUSE", "-1"), ("DEMO_OUTSIDE_PAUSE", "abc"),
]:
    default = 20 if var == "DEMO_OUTSIDE_TIMEOUT" else 15
    minimum = 1 if var == "DEMO_OUTSIDE_TIMEOUT" else 0
    expected = int(value) if re.fullmatch(r"[0-9]{1,6}", value) and int(value) >= minimum else default
    probe = subprocess.run(
        [sys.executable, "-I", "-c", "import importlib.util, sys; s = importlib.util.spec_from_file_location('oc', sys.argv[1]); m = importlib.util.module_from_spec(s); s.loader.exec_module(m); print(m.whole_seconds(sys.argv[2], int(sys.argv[3]), int(sys.argv[4])))", SCRIPT, var, str(default), str(minimum)],
        env={"PATH": os.environ.get("PATH", "/usr/bin:/bin"), var: value}, capture_output=True, text=True, timeout=60)
    check("override %s=%r: whole seconds count from the minimum, any other value means the default" % (var, value), probe.stdout.strip() == str(expected), probe.stdout + probe.stderr)

# --- what every request looked like, and every output ---

check("no request carries a query, but the report's recorded chart-data call, whose query string is part of the recorded request", all("?" not in e["path"] or e["path"] == RECORDED["ranked"][0] for e in all_requests) and len(all_requests) > 100, str(len(all_requests)))
check("no request carries a token but the status call's, the figure reads' and the sign-out's", all(e["auth"] is None for e in all_requests if e["path"] not in ("/ocudocket/api/v1/status", "/ocudocket/api/logout") + FIGURE_PATHS))
check("no request names a path outside the five calls, the sign-out and the figure reads", all(e["path"] in ("/_demo/gate", "/ocudocket/", "/ocudocket/sign-in.json", "/ocudocket/api/login", "/ocudocket/api/v1/status", "/ocudocket/api/logout", "/_demo/outside.json") + FIGURE_PATHS + SUPERSET_ASKED for e in all_requests))
leaks = [s for out in all_outputs for part in out for s in SECRETS if s in part]
check("no output of any case (standard output, standard error, the step summary) holds the gate password, the gate cookie, the shared password or a token", not leaks and len(all_outputs) > 80, "%d leaks in %d outputs" % (len(leaks), len(all_outputs)))
bad_lines = [l for out in all_outputs for l in out[0].splitlines() if not re.match(r"^(PASS \S+|PASS task-checks \d+ task checks, \d+ rows|SKIP \S+ .+|ALERT \S+ .+|alerts=\d+)$", l)]
check("every output line is PASS <check> (text only for task-checks: its two counts), SKIP <check> <reason>, ALERT <check> <text> or alerts=<n>", not bad_lines, str(bad_lines[:3]))
check("the standard error of every case that ran the checks is empty", all(out[1] == "" for out in all_outputs if "alerts=" in out[0]))
pw_args = open(SCRIPT).read()
check("the script reads the gate password from the environment variable DEMO_GATE_PASSWORD, with no default", 'os.environ.get("DEMO_GATE_PASSWORD", "")' in pw_args)

source = open(SCRIPT).read()
code = "\n".join(l for l in source.splitlines() if not l.lstrip().startswith("#"))
code = re.sub(r'""".*?"""', "", code, flags=re.S)
clock = re.findall(r"time\.(?:time|time_ns|monotonic|perf_counter|process_time|gmtime|localtime|ctime|strftime|clock)\b|datetime\.(?:now|utcnow|today)|date\.today|\.now\(|\.utcnow\(|\.today\(", code)
check("the script calls no clock function (time.sleep is its only use of time)", not clock and "time.sleep(" in code, str(clock))
check("the script is ASCII, starts with a python3 shebang and uses only the standard library", re.fullmatch(r"[\x00-\x7f]*", source) is not None and source.startswith("#!/usr/bin/env python3\n") and set(re.findall(r"^import (\w+)", source, re.M)) <= {"calendar", "datetime", "http", "importlib", "json", "os", "re", "ssl", "sys", "time", "urllib"})
check("the script's retry figures are 3 tries, 9 fresh tries, a 20 s timeout and a 15 s pause", "TRIES = 3" in source and "FRESH_TRIES = 9" in source and 'whole_seconds("DEMO_OUTSIDE_TIMEOUT", 20, 1)' in source and 'whole_seconds("DEMO_OUTSIDE_PAUSE", 15, 0)' in source)

# The defaults, by behavior: with no override set, the script's own client waits 15 s between tries, makes 3 tries for a call and
# 9 fresh-page tries, and gives each request 20 s. A probe loads the script, replaces the one request and the sleep with recorders,
# and reads what the real retry loops do, so no case waits and the figures are not read from the source text.
probe_code = r"""
import importlib.util, sys, http.client
spec = importlib.util.spec_from_file_location("oc", sys.argv[1])
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
sleeps = []
m.time.sleep = lambda s: sleeps.append(s)
client = m.Client("http://127.0.0.1:9", False)
calls = []
def silent(self, method, path, headers=None, body=None):
    calls.append(path)
    return None
def fresh(self, method, path, headers=None, body=None):
    calls.append(path)
    return m.Answer(200, {"x-ocudocket-proxy": "fresh"}, [], b"")
def five(self, method, path, headers=None, body=None):
    calls.append(path)
    return m.Answer(503, {}, [], b"")
seen = []
class Spy:
    def __init__(self, host, port, timeout=None, context=None):
        seen.append(timeout)
    def request(self, *a, **k):
        raise OSError("no")
    def close(self):
        pass
out = {"timeout": client.timeout, "pause": client.pause}
m.http.client.HTTPConnection = Spy
client.once("GET", "/x")
out["spied_timeout"] = seen
m.Client.once = silent
client.call("GET", "/x")
out["call_tries"], out["call_sleeps"] = len(calls), list(sleeps)
del calls[:]; del sleeps[:]
m.Client.once = five
client.call("GET", "/x")
out["five_tries"], out["five_sleeps"] = len(calls), list(sleeps)
del calls[:]; del sleeps[:]
m.Client.once = fresh
kind, _ = client.page("/p")
out["fresh_kind"], out["fresh_tries"], out["fresh_sleeps"] = kind, len(calls), list(sleeps)
del calls[:]; del sleeps[:]
m.Client.once = silent
kind, _ = client.page("/p")
out["silent_kind"], out["silent_tries"], out["silent_sleeps"] = kind, len(calls), list(sleeps)
import json
print(json.dumps(out))
"""
clean_env = {k: v for k, v in os.environ.items() if not k.startswith("DEMO_OUTSIDE_")}
dp = subprocess.run([sys.executable, "-I", "-c", probe_code, SCRIPT], env=clean_env, capture_output=True, text=True, timeout=60)
try:
    d = json.loads(dp.stdout)
except ValueError:
    d = {}
check("defaults: a request waits 20 s and the pause between tries is 15 s", d.get("timeout") == 20 and d.get("pause") == 15 and d.get("spied_timeout") == [20], dp.stdout + dp.stderr)
check("defaults: a call that gets no answer is tried 3 times with two 15 s pauses", d.get("call_tries") == 3 and d.get("call_sleeps") == [15, 15], str(d))
check("defaults: a call that answers 5xx is tried 3 times with two 15 s pauses", d.get("five_tries") == 3 and d.get("five_sleeps") == [15, 15], str(d))
check("defaults: a page that is always `fresh` is tried 9 times with eight 15 s pauses, about 2 minutes", d.get("fresh_kind") == "fresh" and d.get("fresh_tries") == 9 and d.get("fresh_sleeps") == [15] * 8, str(d))
check("defaults: a page that never answers is tried 3 times with two 15 s pauses", d.get("silent_kind") == "none" and d.get("silent_tries") == 3 and d.get("silent_sleeps") == [15, 15], str(d))

# --- demo/host-signal.py ---


def entry(ts, status, refused=False, extra=None):
    e = {"level": "info", "ts": ts, "logger": "http.log.access.log0", "msg": "handled request", "request": {"method": "GET", "uri": "/f"}, "status": status, "resp_headers": {}}
    if refused:
        e["resp_headers"]["X-Ocudocket-Proxy"] = ["refused"]
    e.update(extra or {})
    return json.dumps(e)


def signal(lines, started="-", written="2026-12-11T12:00:00Z", alerts="3"):
    p = subprocess.run([sys.executable, "-I", SIGNAL, written, alerts, started], input="\n".join(lines) + "\n", capture_output=True, text=True, timeout=60)
    return p.returncode, (json.loads(p.stdout) if p.returncode == 0 else None)


T0 = seconds("2026-12-11T10:00:00Z")
rc, o = signal([entry(T0 + 0.9, 200), entry(T0 + 60, 200), entry(T0 + 120, 503)], "2026-12-03T01:02:03.123456789Z")
check("host-signal: keys, alerts, written and a fractional start time cut to whole seconds", rc == 0 and o == {"written": "2026-12-11T12:00:00Z", "alerts": 3, "gatewayStartedAt": "2026-12-03T01:02:03Z", "weatherLastOk": at("2026-12-11T10:00:00Z", 60), "weatherFailedRun": 1, "weatherFailedSince": at("2026-12-11T10:00:00Z", 120)}, str(o))
rc, o = signal([entry(T0, 200), entry(T0 + 60, 503), entry(T0 + 120, 502), entry(T0 + 180, 403, refused=True), entry(T0 + 240, 504)])
check("host-signal: the run counts the answers after the newest 200, and the gateway's own refusal is not an answer", o["weatherFailedRun"] == 3 and o["weatherFailedSince"] == at("2026-12-11T10:00:00Z", 60) and o["weatherLastOk"] == at("2026-12-11T10:00:00Z", 0), str(o))
rc, o = signal([entry(T0, 503), entry(T0 + 60, 503)])
check("host-signal: a run with no 200 counts every answer and has no last ok", o["weatherLastOk"] is None and o["weatherFailedRun"] == 2 and o["weatherFailedSince"] == at("2026-12-11T10:00:00Z", 0), str(o))
rc, o = signal([entry(T0, 503), entry(T0 + 60, 200)])
check("host-signal: a 200 after the failures ends the run", o["weatherFailedRun"] == 0 and o["weatherFailedSince"] is None and o["weatherLastOk"] == at("2026-12-11T10:00:00Z", 60), str(o))
rc, o = signal(["not json", "{", json.dumps({"msg": "no request"}), json.dumps({"ts": T0, "request": {}, "status": "200"}), json.dumps([1, 2]), entry(T0, 200, extra={"status": True}), ""])
check("host-signal: lines that are not JSON or not access-log entries are ignored", o["weatherLastOk"] is None and o["weatherFailedRun"] == 0, str(o))
error_line = json.dumps({"level": "error", "ts": T0 + 60.0001, "logger": "http.log.error.log0", "msg": "dial tcp: connection refused", "request": {"method": "GET", "uri": "/f"}, "duration": 0.001, "status": 502, "err_id": "e1", "err_trace": "reverseproxy.statusError"})
rc, o = signal([entry(T0, 200), entry(T0 + 60, 502), error_line])
check("host-signal: the error log's line for a failed call is not a second answer (only access-log entries count)", rc == 0 and o["weatherFailedRun"] == 1 and o["weatherFailedSince"] == at("2026-12-11T10:00:00Z", 60), str(o))
rc, o = signal([entry(T0 + 60, 200), entry(T0, 503)])
check("host-signal: answers are ordered by their time", o["weatherLastOk"] == at("2026-12-11T10:00:00Z", 60) and o["weatherFailedRun"] == 0, str(o))
rc, o = signal([], "-")
check("host-signal: an empty log and - give null gateway fields and a run of 0", o["gatewayStartedAt"] is None and o["weatherLastOk"] is None and o["weatherFailedRun"] == 0 and o["weatherFailedSince"] is None, str(o))
rc, o = signal([], "yesterday")
check("host-signal: a start time that is not an instant gives null", o["gatewayStartedAt"] is None)
rc, o = signal([entry(T0, 200, extra={"resp_headers": {"x-ocudocket-proxy": "refused"}})])
check("host-signal: the refusal header is read by any letter case", o["weatherLastOk"] is None, str(o))
for label, args in [("no arguments", []), ("a malformed written instant", ["x", "0", "-"]), ("a negative count", ["2026-12-11T12:00:00Z", "-1", "-"]), ("a fourth argument", ["2026-12-11T12:00:00Z", "0", "-", "x"])]:
    p = subprocess.run([sys.executable, "-I", SIGNAL] + args, input="", capture_output=True, text=True, timeout=60)
    check("host-signal: %s exits 2" % label, p.returncode == 2 and p.stdout == "")

print("FAILS=%d" % fails)
sys.exit(1 if fails else 0)
PYEOF

outside_harness "$tmp" "$tmp/cases.py"

# --- the workflow, as text ---

wf=.github/workflows/demo-check.yml
ci=.github/workflows/ci.yml
if [ -f "$wf" ]; then pass "$wf exists"; else fail "$wf is missing"; fi
if command -v ruby >/dev/null 2>&1; then
  if ruby -ryaml -e 'YAML.load_file(ARGV[0])' "$wf" >/dev/null 2>&1; then pass "$wf parses as YAML (ruby, as ci.yml's parse step reads its files)"; else fail "$wf does not parse as YAML"; fi
else
  echo "SKIP ruby is missing: the YAML parse of $wf did not run"
fi
wf_code=$(grep -vE '^[[:space:]]*#' "$wf")
on_keys=$(printf '%s\n' "$wf_code" | awk '/^on:/ { on = 1; next } on && /^[a-z]/ { on = 0 } on && /^  [a-z_]+:/ { gsub(/[ :]/, ""); print }' | tr '\n' ' ')
if [ "$on_keys" = "schedule workflow_dispatch " ]; then pass "the workflow's triggers are schedule and workflow_dispatch only"; else fail "triggers: $on_keys"; fi
if printf '%s\n' "$wf_code" | grep -qE '^[[:space:]]*(push|pull_request|pull_request_target|workflow_run|release|issues|issue_comment)[[:space:]]*:'; then fail "the workflow has a push, pull request or other trigger"; else pass "the workflow has no push and no pull_request trigger"; fi
if printf '%s\n' "$wf_code" | grep -qE '^[[:space:]]+- cron: "4,19,34,49 \* \* \* \*"$' && [ "$(printf '%s\n' "$wf_code" | grep -c 'cron:')" = 1 ]; then pass "one cron line: 4,19,34,49 * * * *"; else fail "the cron line"; fi
perm=$(printf '%s\n' "$wf_code" | awk '/^permissions:/ { on = 1; next } on && /^[a-z]/ { on = 0 } on { print }' | tr -d ' \n')
if [ "$perm" = "contents:read" ] && ! printf '%s\n' "$wf_code" | grep -qE ':[[:space:]]*write'; then pass "permissions: contents: read, and no write anywhere"; else fail "permissions: $perm"; fi
if [ "$(printf '%s\n' "$wf_code" | grep -c 'secrets\.')" = 1 ] && printf '%s\n' "$wf_code" | awk '/^[[:space:]]+env:[[:space:]]*$/ { on = 1; next } on && /secrets\./ { found = 1 } on && !/^[[:space:]]{10}/ { on = 0 } END { exit !found }' && printf '%s\n' "$wf_code" | grep -qxF '          DEMO_GATE_PASSWORD: ${{ secrets.DEMO_GATE_PASSWORD }}'; then pass "the secret appears once, in the step's env"; else fail "the secret's place"; fi
wf_sha=$(printf '%s\n' "$wf_code" | sed -n 's/^[[:space:]]*- uses: actions\/checkout@\([0-9a-f]\{40\}\).*/\1/p')
ci_sha=$(sed -n 's/^[[:space:]]*- uses: actions\/checkout@\([0-9a-f]\{40\}\).*/\1/p' "$ci" | head -n 1)
if [ -n "$wf_sha" ] && [ "$wf_sha" = "$ci_sha" ]; then pass "the checkout is pinned to ci.yml's commit"; else fail "the checkout pin ($wf_sha, ci.yml $ci_sha)"; fi
if printf '%s\n' "$wf_code" | grep -qxF '          persist-credentials: false'; then pass "persist-credentials: false"; else fail "persist-credentials"; fi
if printf '%s\n' "$wf_code" | grep -qxF '        run: python3 -I demo/outside-check.py https://demo.ocudocket.com' && [ "$(printf '%s\n' "$wf_code" | grep -c 'run:')" = 1 ]; then pass "one step runs python3 -I demo/outside-check.py https://demo.ocudocket.com"; else fail "the command line"; fi
if printf '%s\n' "$wf_code" | grep -qxF '    timeout-minutes: 10' && printf '%s\n' "$wf_code" | grep -qxF '    runs-on: ubuntu-24.04'; then pass "one job on ubuntu-24.04 with timeout-minutes: 10"; else fail "the job's runner or timeout"; fi
if [ "$(printf '%s\n' "$wf_code" | awk '/^jobs:/ { on = 1; next } on && /^  [a-z]/ { n++ } END { print n + 0 }')" = 1 ]; then pass "the workflow has one job"; else fail "the number of jobs"; fi
if printf '%s\n' "$wf_code" | awk '/^concurrency:/ { on = 1; next } on && /^[a-z]/ { on = 0 } on { print }' | tr -d ' \n' | grep -qx 'group:demo-checkcancel-in-progress:false'; then pass "concurrency group demo-check with no cancel"; else fail "the concurrency block"; fi
if grep -qF 'DEMO_GATE_PASSWORD' "$wf" && grep -qiF 'default branch' "$wf" && grep -qF 'failed scheduled run' "$wf"; then pass "the workflow's header names the secret, the default branch and the alert channel"; else fail "the workflow's header"; fi
if grep -rIlE 'GatePw|ocudocket_gate=[A-Za-z0-9]{20,}' "$wf" demo/outside-check.py demo/host-signal.py >/dev/null 2>&1; then fail "a secret is in the workflow or a script"; else pass "no secret is in the workflow or in the scripts"; fi
if [ "$(printf '%s\n' "$wf_code" | grep -c 'DEMO_GATE_PASSWORD')" = 1 ] && ! grep -niE '(password|secret|token|cookie)[A-Za-z_]*[[:space:]]*=[[:space:]]*["'"'"'][^"'"'"']' demo/outside-check.py demo/host-signal.py >/dev/null; then pass "the workflow names the password once, and no script assigns a literal to a password, secret, token or cookie name, in any letter case"; else fail "a literal credential, or a second place for the password"; fi

[ "$fails" -eq 0 ]
