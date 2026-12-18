#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.9): demo/presses.py against the stand-in door of ci/tests/demo-outside-lib.sh, and demo/press-rows.sh and
# demo/executor-timing.sh against a fake `docker` on PATH with canned session output. No Docker, no network beyond the loopback.
# Pins:
#   - presses.py: 6 presses (the default) go 3 and 3 to the two open decisions, 3 presses to stop-buying (option cancel, the amount it
#     shows) and 3 to the first other one (its recommended option), 4 and 3 for 7, 3 and 1 for 4, and 3 and 0 for 3; each press has
#     its own sign-in; each POST carries the Origin and the token; nothing is asked twice; the requests go out together;
#   - every mix of outcomes passes: 200 applied and 409 not-open, 409 changes-stopped, 200 failed (the decision stays open), with the
#     RESULT line's counts;
#   - FAIL: two 200s on one decision, a 503 no-outcome, a bare 502, a 400, a press that gets no answer, a log with too few or too many
#     entries, an applied decision still listed, changes stopped after the presses, and nothing due not being so;
#   - `fresh` (something due, one open decision only, stop-buying missing, no sign-in) prints FAIL and presses nothing;
#   - rows: 0 changed with no stop-buying press applied, 172 canceled with the others falling by 172 (the number of the expected
#     file), 171 and 173 canceled, a status that rises, a change with no press applied, and a command that fails;
#     SKIP with no DEMO_PRESSES_ROWS;
#   - usage errors exit 2; no output holds the gate password, the cookie, the shared password or a token;
#   - demo/press-rows.sh and demo/executor-timing.sh: their lines, the 5 s bound on each side (4.999 and 5.000), the refusal when changes
#     are stopped (before the run), the failed test run, and their session texts (the timing text runs one test and holds no `Set ^`,
#     `Kill` or `%Save` beyond ^UnitTestRoot; the rows text holds none at all).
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

tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-presses.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

cat > "$tmp/cases.py" <<'PYEOF'
BOTH = ["stop-buying__all", "shipping-rule__all"]
STOP = "/ocudocket/api/v1/decisions/stop-buying__all/approve"
OTHER = "/ocudocket/api/v1/decisions/shipping-rule__all/approve"
APPROVALS = (STOP, OTHER)
ROWS_SCRIPT = os.path.join(SCRATCH, "rows.sh")
with open(ROWS_SCRIPT, "w") as handle:
    handle.write('n=$(cat "$ROWSDIR/n" 2>/dev/null || echo 0)\necho $((n + 1)) > "$ROWSDIR/n"\nif [ "$n" = 0 ]; then cat "$ROWSDIR/before"; else cat "$ROWSDIR/after"; fi\n[ -f "$ROWSDIR/exit" ] && exit "$(cat "$ROWSDIR/exit")"\nexit 0\n')


def dlist(*uids):
    return {"asOf": "2026-12-11", "dataset": "supplied", "stateVersion": "1", "data": {"count": {"text": "", "value": str(len(uids))}, "groups": [{"id": "this-week", "name": "This week", "decisions": [{"uid": u, "state": "open"} for u in uids]}]}}


def entries(*uids):
    return [{"id": "log-%04d" % (i + 1), "decision": u, "result": "done"} for i, u in enumerate(uids)]


def pw(applied=BOTH, log_after=None, list_after=None, fresh=None, **kw):
    """A demo with both decisions open and nothing due; the first press of each decision is applied and the rest are refused."""
    refuse = R(409, {"code": "not-open", "message": "x"})
    left = [u for u in BOTH if u not in applied]
    w = world(features=["kpis", "stop-buying", "shipping-rule"], started=600, fresh=fresh)
    w.update({
        "decisions": [R(200, dlist(*BOTH)), R(200, dlist(*(list_after if list_after is not None else left)))],
        "log": [R(200, {"data": []}), R(200, {"data": entries(*(applied if log_after is None else log_after))})],
        "approve-stop": [R(200, {"data": {"outcome": "applied"}}), refuse],
        "approve-other": [R(200, {"data": {"outcome": "applied"}}), refuse],
    })
    w.update({k.replace("_", "-"): v for k, v in kw.items()})
    return w


def go(w, *args, env=None, count=None):
    flags = list(args) + (["--count", str(count)] if count is not None else [])
    return run(w, args=flags, script=PRESSES, extra_env=env)


def result_of(r):
    m = re.search(r"^RESULT presses count=(\d+) applied=(\d+) failed=(\d+) refused=(\d+) spread_ms=(\d+)$", r.out, re.M)
    return tuple(int(x) for x in m.groups()) if m else None


def verdict(r, name):
    return r.rows.get(name, ("-", ""))


def rows_env(name, before, after, code=None):
    folder = os.path.join(SCRATCH, "rows-" + name)
    os.makedirs(folder, exist_ok=True)
    for file, text in (("before", before), ("after", after)):
        with open(os.path.join(folder, file), "w") as handle:
            handle.write(text)
    if code is not None:
        with open(os.path.join(folder, "exit"), "w") as handle:
            handle.write(str(code))
    return {"ROWSDIR": folder, "DEMO_PRESSES_ROWS": "bash " + ROWS_SCRIPT}


def table(**counts):
    return "".join("ROWS %s %d\n" % (name.replace("_", " "), n) for name, n in counts.items())


BEFORE = table(Cancelled=100, Open=300, Closed=50)
CHECKS_P = ["gate", "fresh", "outcomes", "log", "list", "stopped", "rows"]

# --- the presses and their spread ---

r = go(pw())
check("6 presses (the default): every check passes, rows SKIP, RESULT applied=2 failed=0 refused=4, exit 0", r.rc == 0 and [r.v(c) for c in CHECKS_P] == ["PASS"] * 6 + ["SKIP"] and result_of(r)[:4] == (6, 2, 0, 4) and r.out.splitlines()[-1] == "failed=0", r.out)
check("6 presses: 3 go to stop-buying and 3 to the first other decision", r.count(STOP, "POST") == 3 and r.count(OTHER, "POST") == 3, "%d %d" % (r.count(STOP), r.count(OTHER)))
for n, stop, other in [(3, 3, 0), (4, 3, 1), (5, 3, 2), (7, 4, 3), (10, 5, 5)]:
    r = go(pw(), count=n)
    check("%d presses: %d to stop-buying and %d to the other decision, at least 3 to stop-buying" % (n, stop, other), r.count(STOP, "POST") == stop and r.count(OTHER, "POST") == other and result_of(r)[0] == n, "%d %d %s" % (r.count(STOP), r.count(OTHER), r.out))
r = go(pw())
approvals = [e for e in r.log if e["method"] == "POST" and e["path"] in APPROVALS]
logins = [e for e in r.log if e["path"] == "/ocudocket/api/login"]
check("each press has its own sign-in: one sign-in.json and one login for each press, and one reader before and one after", r.count("/ocudocket/sign-in.json") == 8 and len(logins) == 8, "%d %d" % (r.count("/ocudocket/sign-in.json"), len(logins)))
check("each press is one POST with the Origin, the token and the gate cookie, and is asked once (no second try)", len(approvals) == 6 and all((e["origin"] or "").startswith("http://127.0.0.1:") and e["bearer"] and e["cookie"] for e in approvals), str(approvals[:1]))
bodies = {(e["path"], e["body"]) for e in approvals}
check("stop-buying is pressed with its option cancel and the amount it shows, the other decision with its recommended option and no amount", bodies == {(STOP, json.dumps({"optionId": "cancel", "amountShown": "343457.50"})), (OTHER, json.dumps({"optionId": "keep", "amountShown": None}))}, str(bodies))
spread = max(e["t"] for e in approvals) - min(e["t"] for e in approvals)
check("the 6 requests reach the door together (under 1 s apart; spread_ms %s)" % (result_of(r) or ("?",) * 5)[4], spread < 1.0 and result_of(r)[4] < 1000, "%.3f" % spread)
check("the reads come before and after: the status call, the list and the log twice, the options once", r.count("/ocudocket/api/v1/status") == 2 and r.count("/ocudocket/api/v1/decisions", "GET") == 2 and r.count("/ocudocket/api/v1/log") == 2 and r.count("/ocudocket/api/v1/decisions/stop-buying__all", "GET") == 1)
check("the readers and the presses sign out", r.count("/ocudocket/api/logout") == 8, str(r.count("/ocudocket/api/logout")))

# --- outcome mixes ---

r = go(pw(applied=["stop-buying__all"], approve_other=[R(409, {"code": "changes-stopped", "message": "x"})]), count=6)
check("outcomes: stop-buying applied, the other refused changes-stopped: PASS, applied=1 refused=5, the other decision stays listed", r.rc == 0 and result_of(r)[:4] == (6, 1, 0, 5) and verdict(r, "list")[0] == "PASS", r.out)
r = go(pw(applied=[], approve_stop=[R(409, {"code": "changes-stopped", "message": "x"})], approve_other=[R(409, {"code": "changes-stopped", "message": "x"})], list_after=BOTH, log_after=[]))
check("outcomes: every press refused changes-stopped: PASS, applied=0 refused=6, no log entry, both decisions still listed", r.rc == 0 and result_of(r)[:4] == (6, 0, 0, 6) and verdict(r, "log")[0] == "PASS" and verdict(r, "list") == ("PASS", "0"), r.out)
r = go(pw(applied=["shipping-rule__all"], approve_stop=[R(200, {"data": {"outcome": "failed"}}), R(409, {"code": "not-open", "message": "x"})], list_after=["stop-buying__all"], log_after=["stop-buying__all", "shipping-rule__all"]))
check("outcomes: stop-buying answered 200 failed (it stays open and has its log entry), the other applied: PASS, applied=1 failed=1", r.rc == 0 and result_of(r)[:4] == (6, 1, 1, 4), r.out)

# --- FAIL ---

r = go(pw(approve_stop=[R(200, {"data": {"outcome": "applied"}}), R(200, {"data": {"outcome": "applied"}}), R(409, {"code": "not-open", "message": "x"})]))
check("outcomes: two 200s on one decision is a FAIL naming the count of decisions, and the exit is 1", verdict(r, "outcomes") == ("FAIL", "1 decisions answered 200 more than once") and r.rc == 1, r.out)
r = go(pw(approve_stop=[R(200, {"data": {"outcome": "applied"}}), R(503, {"code": "no-outcome", "message": "x"})]))
check("outcomes: a 503 no-outcome is a FAIL", verdict(r, "outcomes") == ("FAIL", "2 answers outside the four: no-outcome") and r.rc == 1, r.out)
r = go(pw(approve_other=[R(200, {"data": {"outcome": "applied"}}), R(502, "bad gateway")]))
check("outcomes: a bare 502 is a FAIL, and a press is asked once", verdict(r, "outcomes")[0] == "FAIL" and "status-502" in verdict(r, "outcomes")[1] and r.count(OTHER, "POST") == 3, r.out)
r = go(pw(approve_other=[R(200, {"data": {"outcome": "applied"}}), R(400, {"code": "invalid-request", "message": "x"})]))
check("outcomes: a 400 is a FAIL", verdict(r, "outcomes")[0] == "FAIL", r.out)
r = go(pw(approve_other=[R(409, {"code": "something-else", "message": "x"})]))
check("outcomes: a 409 with a code that is not one of the two is a FAIL", verdict(r, "outcomes")[0] == "FAIL", r.out)
r = go(pw(approve_other=[R(200, {"data": {"outcome": "applied"}}), R(409, {"code": "not-ready", "message": "x"})]))
check("outcomes: a 409 not-ready (the demo has not finished its restart) is a FAIL that names not-ready, not status-409 (DW-751, QA)", verdict(r, "outcomes") == ("FAIL", "2 answers outside the four: not-ready") and r.rc == 1 and "status-409" not in r.out, r.out)
r = go(pw(approve_other=[R(200, {"data": {"outcome": "applied"}}), R(200, {"data": {"outcome": "applied"}}, sleep=3)]), env={"DEMO_OUTSIDE_TIMEOUT": "1"})
check("outcomes: a press that gets no answer is a FAIL", verdict(r, "outcomes")[0] == "FAIL" and "no-answer" in verdict(r, "outcomes")[1], r.out)
r = go(pw(log_after=["stop-buying__all"]))
check("log: 1 new entry for 2 answers of 200 is a FAIL", verdict(r, "log") == ("FAIL", "1 new entries for 2 answers of 200") and r.rc == 1, r.out)
r = go(pw(log_after=["stop-buying__all", "shipping-rule__all", "shipping-rule__all"]))
check("log: 3 new entries for 2 answers of 200 is a FAIL", verdict(r, "log")[0] == "FAIL", r.out)
r = go(pw(log_after=["stop-buying__all", "stop-buying__all"]))
check("log: two entries for one decision and none for the other is a FAIL", verdict(r, "log")[0] == "FAIL", r.out)
r = go(pw(list_after=["stop-buying__all"]))
check("list: an applied decision still listed is a FAIL", verdict(r, "list") == ("FAIL", "1 applied decisions still listed") and r.rc == 1, r.out)
w = pw()
w["status"] = [w["status"][0], R(200, {"asOf": "2026-12-11", "dataset": "supplied", "stateVersion": "1", "data": {"changesStopped": True, "startsFreshAt": None, "serverTime": BASE, "features": [], "capturedAt": None}})]
r = go(w)
check("stopped: changesStopped true after the presses is a FAIL", verdict(r, "stopped")[0] == "FAIL" and r.rc == 1, r.out)

# --- fresh ---

w = pw(fresh="2026-12-11T12:05:00Z")
r = go(w)
check("fresh: something is due: FAIL fresh, every later check FAIL no control, no press sent, exit 1", verdict(r, "fresh")[0] == "FAIL" and all(verdict(r, c) == ("FAIL", "no control") for c in CHECKS_P[2:]) and not any(r.count(p, "POST") for p in APPROVALS) and r.rc == 1 and result_of(r) is None, r.out)
r = go(pw(decisions=[R(200, dlist("stop-buying__all"))]))
check("fresh: one open decision only: FAIL fresh, no press sent", verdict(r, "fresh")[0] == "FAIL" and not any(r.count(p, "POST") for p in APPROVALS), r.out)
r = go(pw(decisions=[R(200, dlist("shipping-rule__all", "pack-first-list__all"))]))
check("fresh: stop-buying is not open: FAIL fresh, no press sent", verdict(r, "fresh")[0] == "FAIL" and not any(r.count(p, "POST") for p in APPROVALS), r.out)
r = go(pw(decision_stop=[R(404, "x")]))
check("fresh: the options of stop-buying cannot be read: FAIL fresh, and the reader signs out once", verdict(r, "fresh")[0] == "FAIL" and r.count("/ocudocket/api/logout") == 1, "%d %s" % (r.count("/ocudocket/api/logout"), r.out))
r = go(pw(signin=[R(200, {"demo": False, "name": "demo", "password": SHARED})]))
check("fresh: no sign-in: FAIL fresh", verdict(r, "fresh")[0] == "FAIL" and r.rc == 1, r.out)
r2 = run(pw(), args=[], password=PASSWORD + "x", script=PRESSES)
check("gate: a wrong password: FAIL gate and every other check FAIL no control", verdict(r2, "gate")[0] == "FAIL" and all(verdict(r2, c) == ("FAIL", "no control") for c in CHECKS_P[1:]) and r2.rc == 1, r2.out)
r3 = run(None, script=PRESSES)
check("gate: the demo does not answer: FAIL gate, exit 1", verdict(r3, "gate")[0] == "FAIL" and r3.rc == 1, r3.out)

# --- rows ---

r = go(pw(applied=BOTH), env=rows_env("both", BEFORE, table(Cancelled=272, Open=128, Closed=50)))
check("rows: stop-buying applied and 172 lines canceled, the others falling by 172: PASS rows 172 changed", verdict(r, "rows") == ("PASS", "172 changed") and r.rc == 0, r.out)
r = go(pw(applied=BOTH), env=rows_env("caps", "ROWS ACTIVE 2974\n", "ROWS ACTIVE 2802\nROWS CANCELLED 172\n"))
check("rows: the read's capitals (ACTIVE, CANCELLED) are folded: 172 lines canceled, PASS rows 172 changed", verdict(r, "rows") == ("PASS", "172 changed") and r.rc == 0, r.out)
r = go(pw(applied=BOTH), env=rows_env("mixed", "ROWS ACTIVE 2974\nROWS Cancelled 0\n", "ROWS ACTIVE 2802\nROWS CANCELLED 172\n"))
check("rows: Cancelled before and CANCELLED after count as one status", verdict(r, "rows") == ("PASS", "172 changed"), r.out)
r = go(pw(applied=BOTH), env=rows_env("l171", BEFORE, table(Cancelled=271, Open=129, Closed=50)))
check("rows: 171 lines canceled is a FAIL (a partial change)", verdict(r, "rows") == ("FAIL", "171 lines canceled, expected 172") and r.rc == 1, r.out)
r = go(pw(applied=BOTH), env=rows_env("l173", BEFORE, table(Cancelled=273, Open=127, Closed=50)))
check("rows: 173 lines canceled is a FAIL", verdict(r, "rows")[0] == "FAIL", r.out)
r = go(pw(applied=BOTH), env=rows_env("rise", BEFORE, table(Cancelled=272, Open=126, Closed=52)))
check("rows: another status that rises while 172 are canceled is a FAIL", verdict(r, "rows")[0] == "FAIL", r.out)
r = go(pw(applied=BOTH), env=rows_env("sum", BEFORE, table(Cancelled=272, Open=128, Closed=51)))
check("rows: the other statuses falling by 171 for 172 canceled is a FAIL", verdict(r, "rows")[0] == "FAIL", r.out)
r = go(pw(applied=BOTH), env=rows_env("none", BEFORE, BEFORE))
check("rows: stop-buying applied and no line changed is a FAIL", verdict(r, "rows") == ("FAIL", "0 lines canceled, expected 172"), r.out)
r = go(pw(applied=["shipping-rule__all"], list_after=["stop-buying__all"], approve_stop=[R(200, {"data": {"outcome": "failed"}}), R(409, {"code": "not-open", "message": "x"})], log_after=["stop-buying__all", "shipping-rule__all"]), env=rows_env("failed", BEFORE, BEFORE))
check("rows: no stop-buying press applied and no line changed: PASS rows 0 changed", verdict(r, "rows") == ("PASS", "0 changed") and r.rc == 0, r.out)
r = go(pw(applied=["shipping-rule__all"], list_after=["stop-buying__all"], approve_stop=[R(200, {"data": {"outcome": "failed"}}), R(409, {"code": "not-open", "message": "x"})], log_after=["stop-buying__all", "shipping-rule__all"]), env=rows_env("half", BEFORE, table(Cancelled=101, Open=299, Closed=50)))
check("rows: no stop-buying press applied and one line moved is a FAIL", verdict(r, "rows") == ("FAIL", "2 lines changed with no stop-buying press applied"), r.out)
r = go(pw(applied=["shipping-rule__all"], list_after=["stop-buying__all"], approve_stop=[R(409, {"code": "changes-stopped", "message": "x"})], log_after=["shipping-rule__all"]), env=rows_env("refused", BEFORE, BEFORE))
check("rows: stop-buying refused throughout and nothing changed: PASS", verdict(r, "rows")[0] == "PASS" and result_of(r)[:4] == (6, 1, 0, 5), r.out)
r = go(pw(applied=BOTH), env=rows_env("exit", BEFORE, BEFORE, code=3))
check("rows: a command that fails is a FAIL, never a pass", verdict(r, "rows") == ("FAIL", "the rows could not be read") and r.rc == 1, r.out)
r = go(pw(applied=BOTH), env=rows_env("empty", "", ""))
check("rows: a command that prints no ROWS line is a FAIL", verdict(r, "rows")[0] == "FAIL", r.out)
r = go(pw(applied=BOTH), env=rows_env("new", BEFORE, table(Cancelled=272, Open=128, Closed=50, Shipped=0)))
check("rows: a status that appears with no line is not a change", verdict(r, "rows")[0] == "PASS", r.out)
r = go(pw())
check("rows: no DEMO_PRESSES_ROWS prints SKIP rows with its reason", verdict(r, "rows") == ("SKIP", "DEMO_PRESSES_ROWS is not set"), r.out)
w = pw(applied=BOTH)
w["status"] = [R(200, {"asOf": "2030-01-01", "dataset": "supplied", "stateVersion": "1", "data": {"changesStopped": False, "startsFreshAt": None, "serverTime": BASE, "features": [], "capturedAt": None}})]
r = go(w, env=rows_env("nofile", BEFORE, table(Cancelled=272, Open=128, Closed=50)))
check("rows: a date with no expected file for stop-buying is a FAIL (the number to match is not known)", verdict(r, "rows") == ("FAIL", "the expected number of lines is not known"), r.out)

# --- usage ---

for label, args in [("no address", []), ("--count 2", ["--count", "2", "http://127.0.0.1:1"]), ("--count 0", ["--count", "0", "http://127.0.0.1:1"]), ("--count x", ["--count", "x", "http://127.0.0.1:1"]), ("--count with no number", ["http://127.0.0.1:1", "--count"]),
                    ("an unknown flag", ["--bogus", "http://127.0.0.1:1"]), ("two addresses", ["http://127.0.0.1:1", "http://127.0.0.1:2"]), ("an address with a path", ["http://127.0.0.1:1/x"]), ("an ftp address", ["ftp://127.0.0.1:1"])]:
    p = subprocess.run([sys.executable, "-I", PRESSES] + args, env={"PATH": os.environ.get("PATH", "/usr/bin:/bin"), "DEMO_GATE_PASSWORD": PASSWORD}, capture_output=True, text=True, timeout=60)
    all_outputs.append((p.stdout, p.stderr, ""))
    check("usage: %s exits 2 and prints no check line" % label, p.returncode == 2 and p.stdout == "", "rc %s" % p.returncode)
p = subprocess.run([sys.executable, "-I", PRESSES, "http://127.0.0.1:1"], env={"PATH": os.environ.get("PATH", "/usr/bin:/bin"), "DEMO_GATE_PASSWORD": PASSWORD, "DEMO_PRESSES_ROWS": "bash 'unclosed"}, capture_output=True, text=True, timeout=60)
check("usage: a DEMO_PRESSES_ROWS that cannot be split exits 2", p.returncode == 2)
r = go(pw(), "--insecure")
check("--insecure is accepted", r.rc == 0, r.out)

# --- no secret ---

leaks = [s for out in all_outputs for part in out for s in SECRETS if s in part]
check("no output of any case holds the gate password, the gate cookie, the shared password or a token", not leaks and len(all_outputs) > 40, "%d leaks in %d outputs" % (len(leaks), len(all_outputs)))
bad_lines = [l for out in all_outputs for l in out[0].splitlines() if l and not re.match(r"^((PASS|FAIL|SKIP) \S+( .+)?|RESULT presses count=\d+ applied=\d+ failed=\d+ refused=\d+ spread_ms=\d+|failed=\d+)$", l)]
check("every output line is PASS, FAIL or SKIP <check> [<text>], the RESULT line or failed=<n>", not bad_lines, str(bad_lines[:3]))
check("no request carries a query", all("?" not in e["path"] for e in all_requests))
src = open(PRESSES).read()
check("presses.py is ASCII, starts with a python3 shebang, uses only the standard library and holds under 1000 lines", re.fullmatch(r"[\x00-\x7f]*", src) is not None and src.startswith("#!/usr/bin/env python3\n") and set(re.findall(r"^import (\w+)", src, re.M)) <= {"importlib", "json", "os", "re", "shlex", "subprocess", "sys", "threading", "time", "urllib"} and len(src.splitlines()) < 1000)

print("FAILS=%d" % fails)
sys.exit(1 if fails else 0)
PYEOF

outside_harness "$tmp" "$tmp/cases.py"

# --- demo/press-rows.sh and demo/executor-timing.sh, against a fake docker with canned session output ---

bin=$tmp/bin
mkdir -p "$bin"
cat > "$bin/docker" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" > "$FAKE_ARGS"
cat > "$FAKE_STDIN"
cat "$FAKE_OUT"
exit "${FAKE_EXIT:-0}"
EOF
chmod +x "$bin/docker"
export FAKE_ARGS=$tmp/args FAKE_STDIN=$tmp/stdin FAKE_OUT=$tmp/canned

# canned <lines...>: the session output the fake docker prints, each line with a trailing carriage return as a terminal gives it.
canned() {
  : > "$FAKE_OUT"
  local l
  for l in "$@"; do printf '%s\r\n' "$l" >> "$FAKE_OUT"; done
}
# helper <script> [args]: runs the helper with the fake docker first on PATH; sets h_out, h_rc.
helper() {
  local script=$1
  shift
  h_out=$(cd "$tmp" && PATH="$bin:$PATH" bash "$root/demo/$script" "$@" 2>"$tmp/h.err" </dev/null)
  h_rc=$?
}

canned "RES ROWS Cancelled 100" "RES ROWS Open 300" "RES ROWS - 2" "RES done"
helper press-rows.sh
if [ "$h_rc" -eq 0 ] && [ "$h_out" = "$(printf 'ROWS Cancelled 100\nROWS Open 300\nROWS - 2')" ]; then pass "press-rows.sh prints one ROWS <status> <n> line for each status and nothing else"; else fail "press-rows.sh: rc $h_rc: $h_out"; fi
if grep -qx 'compose exec -T iris iris session IRIS -U SC' "$FAKE_ARGS"; then pass "press-rows.sh reaches the instance only through docker compose exec -T iris iris session IRIS -U SC"; else fail "press-rows.sh ran: $(cat "$FAKE_ARGS")"; fi
if grep -q 'SC_Data.PurchaseOrderLine' "$FAKE_STDIN" && ! grep -qE 'Set \^|Kill|%Save|%Delete|%New|UPDATE|INSERT|DELETE' "$FAKE_STDIN"; then pass "press-rows.sh's session reads SC_Data.PurchaseOrderLine and holds no Set ^, Kill, %Save, %Delete, UPDATE, INSERT or DELETE"; else fail "press-rows.sh's session text: $(cat "$FAKE_STDIN")"; fi
canned "RES ROWS Cancelled 100"
helper press-rows.sh
if [ "$h_rc" -eq 1 ] && [ "$h_out" = "FAIL rows the instance could not be read" ]; then pass "press-rows.sh with no done line (a cut session): FAIL rows, exit 1, no ROWS line"; else fail "press-rows.sh with no done: rc $h_rc: $h_out"; fi
canned "RES failed"
helper press-rows.sh
if [ "$h_rc" -eq 1 ] && [ "$h_out" = "FAIL rows the instance could not be read" ]; then pass "press-rows.sh with a failed read: FAIL rows, exit 1"; else fail "press-rows.sh with a failed read: rc $h_rc: $h_out"; fi
helper press-rows.sh extra
if [ "$h_rc" -eq 2 ]; then pass "press-rows.sh with an argument exits 2"; else fail "press-rows.sh with an argument: rc $h_rc"; fi

timing_ok=("RES method 1" "RES log 172 sets applied in 1.234 s" "RES log 172 sets failing on the last row, 171 put back, in 2.500 s" "RES done")
canned "${timing_ok[@]}"
helper executor-timing.sh
if [ "$h_rc" -eq 0 ] && [ "$h_out" = "$(printf 'TIMING applied=1.234 putback=2.500\nPASS executor-timing')" ]; then pass "executor-timing.sh prints TIMING applied=<s.sss> putback=<s.sss> and PASS executor-timing"; else fail "executor-timing.sh: rc $h_rc: $h_out"; fi
cp "$FAKE_STDIN" "$tmp/timing.text"
canned "RES method 1" "RES log 172 sets applied in 4.999 s" "RES log 172 sets failing on the last row, 171 put back, in .500 s" "RES done"
helper executor-timing.sh
if [ "$h_rc" -eq 0 ] && [ "$h_out" = "$(printf 'TIMING applied=4.999 putback=0.500\nPASS executor-timing')" ]; then pass "executor-timing.sh: 4.999 s passes, and .500 is read as 0.500"; else fail "executor-timing.sh 4.999: rc $h_rc: $h_out"; fi
canned "RES method 1" "RES log 172 sets applied in 5.000 s" "RES log 172 sets failing on the last row, 171 put back, in 1.000 s" "RES done"
helper executor-timing.sh
if [ "$h_rc" -eq 1 ] && [ "$h_out" = "$(printf 'TIMING applied=5.000 putback=1.000\nFAIL executor-timing applied 5.000')" ]; then pass "executor-timing.sh: 5.000 s for the applied run fails, FAIL executor-timing applied 5.000"; else fail "executor-timing.sh 5.000 applied: rc $h_rc: $h_out"; fi
canned "RES method 1" "RES log 172 sets applied in 1.000 s" "RES log 172 sets failing on the last row, 171 put back, in 5.000 s" "RES done"
helper executor-timing.sh
if [ "$h_rc" -eq 1 ] && [ "$h_out" = "$(printf 'TIMING applied=1.000 putback=5.000\nFAIL executor-timing putback 5.000')" ]; then pass "executor-timing.sh: 5.000 s for the put-back run fails, FAIL executor-timing putback 5.000"; else fail "executor-timing.sh 5.000 putback: rc $h_rc: $h_out"; fi
canned "RES method 1" "RES log 172 sets applied in 7.250 s" "RES log 172 sets failing on the last row, 171 put back, in 12.000 s" "RES done"
helper executor-timing.sh
if [ "$h_rc" -eq 1 ] && [ "$(printf '%s\n' "$h_out" | grep -c '^FAIL executor-timing')" = 2 ]; then pass "executor-timing.sh: both runs over the bound give one FAIL line each"; else fail "executor-timing.sh both over: rc $h_rc: $h_out"; fi
canned "RES method 0" "RES log 172 sets applied in 1.000 s" "RES log 172 sets failing on the last row, 171 put back, in 1.000 s" "RES done"
helper executor-timing.sh
if [ "$h_rc" -eq 1 ] && printf '%s\n' "$h_out" | grep -qx 'FAIL executor-timing test did not pass' && ! printf '%s\n' "$h_out" | grep -q '^PASS'; then pass "executor-timing.sh: a method whose own assertions failed is a FAIL, never a PASS"; else fail "executor-timing.sh method 0: rc $h_rc: $h_out"; fi
canned "RES stopped"
helper executor-timing.sh
if [ "$h_rc" -eq 1 ] && [ "$h_out" = "FAIL executor-timing changes are stopped, nothing was run" ]; then pass "executor-timing.sh: with changes stopped it refuses (exit 1) and prints no TIMING line"; else fail "executor-timing.sh stopped: rc $h_rc: $h_out"; fi
canned "RES method 1" "RES done"
helper executor-timing.sh
if [ "$h_rc" -eq 1 ] && [ "$h_out" = "FAIL executor-timing the instance could not be read" ]; then pass "executor-timing.sh: no log lines is a FAIL, exit 1"; else fail "executor-timing.sh no logs: rc $h_rc: $h_out"; fi
canned "RES method 0" "RES done"
helper executor-timing.sh
if [ "$h_rc" -eq 1 ] && [ "$h_out" = "FAIL executor-timing test did not pass" ]; then pass "executor-timing.sh: a method that failed before it logged both times is FAIL test did not pass, not an unreadable instance"; else fail "executor-timing.sh method 0 with no logs: rc $h_rc: $h_out"; fi
canned "RES method 1" "RES log 172 sets applied in 1.000 s"
helper executor-timing.sh
if [ "$h_rc" -eq 1 ]; then pass "executor-timing.sh: a session with no done line is a FAIL, exit 1"; else fail "executor-timing.sh no done: rc $h_rc: $h_out"; fi
helper executor-timing.sh extra
if [ "$h_rc" -eq 2 ]; then pass "executor-timing.sh with an argument exits 2"; else fail "executor-timing.sh with an argument: rc $h_rc"; fi

stop_at=$(grep -n 'ChangesStopped' "$tmp/timing.text" | head -n 1 | cut -d: -f1)
run_at=$(grep -n 'DebugRunTestCase' "$tmp/timing.text" | head -n 1 | cut -d: -f1)
if [ -n "$stop_at" ] && [ -n "$run_at" ] && [ "$stop_at" -lt "$run_at" ] && [ "$(grep -c 'DebugRunTestCase' "$tmp/timing.text")" = 1 ]; then pass "executor-timing.sh's session asks ChangesStopped before it runs the one test"; else fail "the order of the stop check and the run: $stop_at $run_at"; fi
if grep -q '"OcuDocket.Test.Flow.ExecutorTest", "/nodelete", "Test172SetsAreAppliedAndPutBackEachWithinTheBudget")' "$tmp/timing.text" && grep -q 'ExecutorTest' "$tmp/timing.text" && ! grep -q 'RunTest(' "$tmp/timing.text"; then pass "executor-timing.sh runs the class's one method as the fourth argument of DebugRunTestCase, in the ci/tier.sh way"; else fail "the run line"; fi
sets=$(grep -o 'Set \^[A-Za-z.]*' "$tmp/timing.text" | sort -u | tr '\n' ' ')
if [ "$sets" = 'Set ^UnitTestRoot ' ] && ! grep -qE 'Kill|%Save|%Delete|UPDATE|INSERT' "$tmp/timing.text"; then pass "executor-timing.sh's session holds no Set ^ beyond ^UnitTestRoot, and no Kill, %Save, %Delete, UPDATE or INSERT"; else fail "executor-timing.sh's session writes: $sets"; fi
for f in demo/press-rows.sh demo/executor-timing.sh; do
  if [ -x "$f" ] && [ "$(head -n 1 "$f")" = '#!/usr/bin/env bash' ] && bash -n "$f" && ! grep -qE '^[^#]*sudo' "$f" && ! LC_ALL=C grep -q '[^[:print:][:space:]]' "$f"; then pass "$f is executable, starts with a bash shebang, parses, runs no sudo and is ASCII"; else fail "$f: mode, shebang, parse, sudo or ASCII"; fi
  if [ "$f" = demo/press-rows.sh ]; then said='^#.*sets, kills and saves nothing and writes no file'; else said='^#.*A \./reset\.sh follows every run'; fi
  if grep -q "$said" "$f"; then pass "$f: the header says what it writes ($(if [ "$f" = demo/press-rows.sh ]; then echo 'nothing'; else echo 'a ./reset.sh follows every run'; fi))"; else fail "$f: the header does not say what it writes"; fi
done

[ "$fails" -eq 0 ]
