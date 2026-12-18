#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.9): the outside check's three figure checks, demo/outside-check.py against the stand-in door of
# ci/tests/demo-outside-lib.sh, and demo/expected-count.py against the repository's expected files. No Docker, no network beyond the
# loopback. Pins:
#   - all well, with the kpis, next-expiring and humidity areas and two decision kinds listed: PASS `task-checks` with 4 task checks and
#     5 rows, PASS `decisions` and PASS `reading`; the three reads carry the token and come before the one sign-out;
#   - `task-checks`: a row marked `differs` alerts with the task and the count (`task 2 3 differs`), in each of the three areas; a
#     row marked `changed` does not; `compared: false` alerts; an answer that is not 200 alerts and is tried 3 times for a 5xx and
#     once for a 4xx; a body that is not shaped as the contract says alerts; SKIP when no area is listed; one area alone reads
#     only its own call; the alert text holds the task, the count and fixed words;
#   - `decisions`: the count equal to `open_decisions` passes (a number or a string of digits), 3 against 2 and 1 against 2 alert
#     `<n> open, expected <m>`, a due change (startsFreshAt set) prints SKIP and asks nothing, a date or dataset with no expected files
#     alerts, a name that is not plain alerts, a list that answers 500 or holds no count alerts, and the expected number follows the
#     listed kinds (one kind listed expects 1, none expects 0);
#   - `reading`: the limit is 3,600 s: 3,600 s passes and 3,601 s alerts, for the live reading's own time, for restoredAt and for
#     capturedAt; the latest of the three is the reference; all three null alerts; no humidity feature prints SKIP; a humidity task
#     check that answers 500 alerts `task-checks` and prints SKIP for `reading`;
#   - the same decisions near 1970, 2026 and 2099 (the check reads no clock);
#   - skipped with their reason when the status call fails, the daily install is under way, the gate does not open or the demo does
#     not answer;
#   - demo/expected-count.py: 2 on `supplied 2026-12-11` with stop-buying and shipping-rule listed, 1 with one, 0 with a job and an
#     area, short-today 1 (its deadline is named by part: DW-809), the five kinds 5, a scratch kind with two part deadlines 2, a name with
#     a slash counted for nothing, the other date, the missing folder (the line `no expected files for <dataset>
#     <asOf>`, exit 1) and each usage error (exit 2);
#   - no output of any case holds the gate password, the gate cookie, the shared password or a token.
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

tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-outside-figures.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

cat > "$tmp/cases.py" <<'PYEOF'
EXPECTED = os.path.join(ROOT, "demo", "expected-count.py")
FEATURES = ["kpis", "lots/next-expiring", "humidity", "decisions", "stop-buying", "shipping-rule"]


def W(**kw):
    kw.setdefault("started", 600)
    return world(**kw)


def line(r, name):
    return r.rows.get(name, ("-", ""))


def asked(r, path):
    return r.count(path)


TC_KPIS = "/ocudocket/api/v1/kpis/task-checks"
TC_LOTS = "/ocudocket/api/v1/lots/next-expiring/task-check"
TC_HUM = "/ocudocket/api/v1/humidity/task-check"
DECISIONS_PATH = "/ocudocket/api/v1/decisions"

# --- all well ---

r = run(W(features=FEATURES, count="2"))
check("all well: PASS task-checks with 4 task checks and 5 rows, PASS decisions, PASS reading, exit 0", r.rc == 0 and r.alerts == 0 and line(r, "task-checks") == (P, "4 task checks, 5 rows") and line(r, "decisions") == (P, "") and line(r, "reading") == (P, ""), r.out)
names = [l.split()[1] for l in r.out.splitlines()[:-1]]
check("all well: the checks come in the order of the 13, the three new ones after weather and before superset", names == CHECKS_ALL, str(names))
paths = [e["path"] for e in r.log]
last_read = max(paths.index(p) for p in (TC_KPIS, TC_LOTS, TC_HUM, DECISIONS_PATH))
check("all well: the four reads carry the token and come after the status call and before the one sign-out", all(e["bearer"] for e in r.log if e["path"] in (TC_KPIS, TC_LOTS, TC_HUM, DECISIONS_PATH)) and paths.index("/ocudocket/api/v1/status") < min(paths.index(p) for p in (TC_KPIS, TC_LOTS, TC_HUM, DECISIONS_PATH)) and last_read < paths.index("/ocudocket/api/logout") and r.count("/ocudocket/api/logout") == 1, str(paths))
check("all well: each read is asked once", all(asked(r, p) == 1 for p in (TC_KPIS, TC_LOTS, TC_HUM, DECISIONS_PATH)))

# --- task-checks ---

r = run(W(features=FEATURES, count="2", tc_kpis=[R(200, {"data": [task_check(1, "matches"), task_check(2, "differs", "differs", "differs", "matches")]})]))
check("task-checks: a row marked differs alerts with the task and the count: ALERT task-checks task 2 3 differs, exit 1", line(r, "task-checks") == (A, "task 2 3 differs") and r.rc == 1 and r.alerts == 1, r.out)
r = run(W(features=FEATURES, count="2", tc_lots=[R(200, {"data": task_check(4, "differs")})]))
check("task-checks: a differing row of the next-expiring check alerts: task 4 1 differs", line(r, "task-checks") == (A, "task 4 1 differs"), r.out)
r = run(W(features=FEATURES, count="2", tc_humidity=[R(200, {"data": {"check": task_check(3, "matches", "differs"), "live": None, "rule": {}}})]))
check("task-checks: a differing row of the humidity check (data.check) alerts: task 3 1 differs", line(r, "task-checks") == (A, "task 3 1 differs"), r.out)
r = run(W(features=FEATURES, count="2", tc_kpis=[R(200, {"data": [task_check(1, "differs"), task_check(2, "differs")]})], tc_lots=[R(200, {"data": task_check(4, "differs")})]))
check("task-checks: several differing tasks are all named, in the order of the areas", line(r, "task-checks") == (A, "task 1 1 differs; task 2 1 differs; task 4 1 differs"), r.out)
r = run(W(features=FEATURES, count="2", tc_kpis=[R(200, {"data": [task_check(1, "changed", "changed"), task_check(2, "matches")]})]))
check("task-checks: a row marked changed is a visitor's change and is no alert", line(r, "task-checks")[0] == P and r.rc == 0, r.out)
r = run(W(features=FEATURES, count="2", tc_lots=[R(200, {"data": task_check(4, compared=False)})]))
check("task-checks: compared false alerts: task 4 not compared", line(r, "task-checks") == (A, "task 4 not compared") and r.rc == 1, r.out)
r = run(W(features=FEATURES, count="2", tc_humidity=[R(200, {"data": {"check": task_check(3, compared=False), "live": None, "rule": {}}})]))
check("task-checks: compared false in the humidity check alerts", line(r, "task-checks") == (A, "task 3 not compared"), r.out)
r = run(W(features=FEATURES, count="2", tc_humidity=[R(500, "x")]))
check("task-checks: an answer of 500 on every try alerts (humidity answered 500) and is asked 3 times", line(r, "task-checks") == (A, "humidity answered 500") and asked(r, TC_HUM) == 3, r.out)
r = run(W(features=FEATURES, count="2", tc_kpis=[R(404, "x")]))
check("task-checks: a 404 alerts and is asked once", line(r, "task-checks") == (A, "kpis answered 404") and asked(r, TC_KPIS) == 1, r.out)
r = run(W(features=FEATURES, count="2", tc_kpis=[R(200, {"data": {"task": 1}})]))
check("task-checks: a list that is not a list alerts: kpis is not shaped as the contract says", line(r, "task-checks") == (A, "kpis is not shaped as the contract says"), r.out)
r = run(W(features=FEATURES, count="2", tc_lots=[R(200, {"data": [task_check(4, "matches")]})]))
check("task-checks: a list where one check belongs alerts", line(r, "task-checks") == (A, "lots/next-expiring is not shaped as the contract says"), r.out)
r = run(W(features=FEATURES, count="2", tc_kpis=[R(200, {"data": [{"task": "1", "compared": True, "rows": []}]})]))
check("task-checks: a task that is not a whole number alerts", line(r, "task-checks")[0] == A, r.out)
r = run(W(features=FEATURES, count="2", tc_kpis=[R(200, {"data": [{"task": 1, "compared": True, "rows": []}]})]))
check("task-checks: a check that compared and has no rows is no alert (no data)", line(r, "task-checks")[0] == P, r.out)
r = run(W(features=FEATURES, count="2", tc_kpis=[R(500, "x")], tc_lots=[R(404, "x")], tc_humidity=[R(500, "x")]))
check("task-checks: three failing areas are all named", line(r, "task-checks") == (A, "kpis answered 500; lots/next-expiring answered 404; humidity answered 500"), r.out)
r = run(W(features=["kpis", "lots/next-expiring", "humidity", "log"], count="0", tc_kpis=[R(200, {"data": [task_check(i, "differs") for i in range(1, 6)]})]))
check("task-checks: five failing tasks print 3 and the count of the rest", line(r, "task-checks") == (A, "task 1 1 differs; task 2 1 differs; task 3 1 differs and 2 more"), r.out)
r = run(W(features=["decisions", "log"], count="0"))
check("task-checks: no area with a task check listed prints SKIP and asks none of the three", line(r, "task-checks")[0] == S and not any(asked(r, p) for p in (TC_KPIS, TC_LOTS, TC_HUM)), r.out)
r = run(W(features=["humidity"], count="0"))
check("task-checks: only the humidity area listed reads only its call: PASS 1 task checks, 1 rows", line(r, "task-checks") == (P, "1 task checks, 1 rows") and not asked(r, TC_KPIS) and not asked(r, TC_LOTS) and asked(r, TC_HUM) == 1, r.out)
r = run(W(features=["kpis"], count="0"))
check("task-checks: only the kpis area listed reads only its call: PASS 2 task checks, 3 rows", line(r, "task-checks") == (P, "2 task checks, 3 rows") and asked(r, TC_KPIS) == 1 and not asked(r, TC_HUM), r.out)
r = run(W(features=FEATURES, count="2", tc_kpis=[R(200, {"data": [task_check(1, "differs")]})]))
check("task-checks: the alert text holds fixed words, the task and the count only", re.fullmatch(r"task [0-9]+ [0-9]+ differs", line(r, "task-checks")[1]) is not None)

# --- decisions ---

r = run(W(features=FEATURES, count="2"))
check("decisions: 2 open and 2 expected on supplied 2026-12-11 with stop-buying and shipping-rule listed: PASS", line(r, "decisions") == (P, "") and asked(r, DECISIONS_PATH) == 1, r.out)
r = run(W(features=FEATURES, count="3"))
check("decisions: 3 open, 2 expected: ALERT decisions 3 open, expected 2, exit 1", line(r, "decisions") == (A, "3 open, expected 2") and r.rc == 1, r.out)
r = run(W(features=FEATURES, count="1"))
check("decisions: 1 open, 2 expected: ALERT decisions 1 open, expected 2", line(r, "decisions") == (A, "1 open, expected 2"), r.out)
r = run(W(features=FEATURES, decisions=[R(200, {"data": {"count": {"text": "2", "value": 2}, "groups": []}})]))
check("decisions: a count that is a number passes", line(r, "decisions")[0] == P, r.out)
r = run(W(features=FEATURES, fresh="2026-12-11T12:05:00Z", count="3"))
check("decisions: startsFreshAt set (a change waits for the reset): SKIP decisions a change waits for the reset, and the list is not asked", line(r, "decisions") == (S, "a change waits for the reset") and not asked(r, DECISIONS_PATH) and r.rc == 0, r.out)
r = run(W(features=["kpis", "stop-buying", "shipping-rule"], count="0"))
check("decisions: no decisions feature listed (a step that has no decision area) prints SKIP and asks nothing", line(r, "decisions") == (S, "the status call lists no decisions feature") and not asked(r, DECISIONS_PATH) and r.rc == 0, r.out)
r = run(W(features=["decisions", "kpis", "stop-buying"], count="1"))
check("decisions: one kind listed expects 1", line(r, "decisions")[0] == P, r.out)
r = run(W(features=["decisions", "kpis", "pack-first-list", "remove-expired-stock", "humidity"], count="0"))
check("decisions: jobs and areas have no deadline figure: 0 expected, 0 open passes", line(r, "decisions")[0] == P, r.out)
r = run(W(features=["decisions", "pack-first-list", "stop-buying"], count="2"))
check("decisions: a job listed with one kind: 2 open against 1 expected alerts", line(r, "decisions") == (A, "2 open, expected 1"), r.out)
r = run(W(features=FEATURES, as_of="2030-01-01", count="2"))
check("decisions: a date with no expected files alerts: no expected files for supplied 2030-01-01", line(r, "decisions") == (A, "no expected files for supplied 2030-01-01") and not asked(r, DECISIONS_PATH), r.out)
r = run(W(features=FEATURES, dataset="third", count="2"))
check("decisions: a dataset with no expected files alerts", line(r, "decisions") == (A, "no expected files for third 2026-12-11"), r.out)
r = run(W(features=FEATURES, dataset="../x", count="2"))
check("decisions: a dataset name that is not plain alerts and names nothing of it", line(r, "decisions") == (A, "the status answer names no usable dataset and date"), r.out)
r = run(W(features=FEATURES, as_of="tomorrow", count="2"))
check("decisions: an as-of date that is not a date alerts", line(r, "decisions")[0] == A, r.out)
r = run(W(features=FEATURES, count="2", decisions=[R(500, "x")]))
check("decisions: a list that answers 500 on every try alerts, asked 3 times", line(r, "decisions") == (A, "the decision list answered 500") and asked(r, DECISIONS_PATH) == 3, r.out)
r = run(W(features=FEATURES, count="2", decisions=[R(200, {"data": {"groups": []}})]))
check("decisions: a list with no count alerts", line(r, "decisions") == (A, "the decision list has no count"), r.out)
r = run(W(features=FEATURES, count="2", decisions=[R(200, {"data": {"count": {"text": "x", "value": "-1"}}})]))
check("decisions: a count that is not a whole number alerts", line(r, "decisions") == (A, "the decision list has no count"), r.out)
r = run(W(features=FEATURES, count="2", as_of="2026-12-14"))
check("decisions: the other date of the dataset reads its own files (2 expected on 2026-12-14)", line(r, "decisions")[0] == P, r.out)
ALL_KINDS = ["decisions", "short-today", "stop-buying", "order-short-parts", "move-suppliers", "shipping-rule"]
r = run(W(features=ALL_KINDS, count="5"))
check("decisions (DW-809): the five kinds listed expect 5 on supplied 2026-12-11 (short-today holds its deadline per part): 5 open passes", line(r, "decisions") == (P, ""), r.out)
r = run(W(features=ALL_KINDS, count="4"))
check("decisions (DW-809): the five kinds listed with 4 open alerts 4 open, expected 5", line(r, "decisions") == (A, "4 open, expected 5"), r.out)
r = run(W(features=["decisions", "short-today"], count="1"))
check("decisions (DW-809): short-today alone expects 1", line(r, "decisions") == (P, ""), r.out)

# --- reading ---

LIVE = dict(features=["humidity"], count="0", captured=None)
for label, kw, want in [
    ("the live reading is 3,600 s old", dict(data_age=3600), P),
    ("the live reading is 3,601 s old", dict(data_age=3601), A),
    ("the live reading is 3,601 s old and restoredAt 3,600 s", dict(data_age=3601, restored=3600), P),
    ("the live reading is 9,999 s old and restoredAt 3,601 s", dict(data_age=9999, restored=3601), A),
    ("the live reading is 9,999 s old and capturedAt 3,600 s", dict(data_age=9999, captured=3600), P),
    ("the live reading is 9,999 s old and capturedAt 3,601 s", dict(data_age=9999, captured=3601), A),
    ("the live reading is 100 s old and the others are old", dict(data_age=100, restored=99999, captured=99999), P),
    ("the live reading is null and restoredAt is 100 s old", dict(live_null=True, restored=100), P),
    ("the live reading is null and capturedAt is 100 s old", dict(live_null=True, captured=100), P),
]:
    kw = dict(LIVE, **kw)
    null = kw.pop("live_null", False)
    w = W(**kw)
    if null:
        w["tc-humidity"] = [R(200, {"data": {"check": task_check(3, "matches"), "live": None, "rule": {}}})]
    r = run(w)
    check("reading: %s: %s reading" % (label, want), line(r, "reading")[0] == want, r.out)
    if want == A:
        check("reading: the alert text gives the age and the limit only (%s)" % label, re.fullmatch(r"the newest live reading, restore or capture is [0-9]+ s old, limit 3600 s", line(r, "reading")[1]) is not None, r.out)
w = W(**dict(LIVE, data_age=100))
w["tc-humidity"] = [R(200, {"data": {"check": task_check(3, "matches"), "live": None, "rule": {}}})]
r = run(w)
check("reading: every reference null: ALERT reading", line(r, "reading") == (A, "no live reading, restore or capture time is known"), r.out)
r = run(W(features=["kpis"], count="0", data_age=99999))
check("reading: no humidity feature prints SKIP and the humidity check is not asked", line(r, "reading")[0] == S and not asked(r, TC_HUM), r.out)
r = run(W(features=["humidity"], count="0", tc_humidity=[R(500, "x")]))
check("reading: a humidity task check that answers 500 alerts task-checks and prints SKIP for reading", line(r, "task-checks")[0] == A and line(r, "reading")[0] == S, r.out)
r = run(W(features=["humidity"], count="0", tc_humidity=[R(200, {"data": {"check": task_check(3, "matches"), "live": {"humidity": {"text": "1", "value": "1"}, "at": "x", "source": "recorded-sample", "dataTime": "yesterday"}, "rule": {}}})], captured=None))
check("reading: a dataTime that is not an instant counts as no reading", line(r, "reading")[0] == A, r.out)
r = run(W(features=["humidity"], count="0", data_age=4000, restored=10))
check("reading: a restore just now stands in for the reading that came back older", line(r, "reading")[0] == P, r.out)

# --- the same decisions at three dates ---

CASES = [
    ("a differing row", dict(features=FEATURES, count="2", tc_kpis=[R(200, {"data": [task_check(1, "differs")]})]), "task-checks"),
    ("a matching row", dict(features=FEATURES, count="2"), "task-checks"),
    ("a count of 3", dict(features=FEATURES, count="3"), "decisions"),
    ("a count of 2", dict(features=FEATURES, count="2"), "decisions"),
    ("a reading of 3,600 s", dict(features=["humidity"], count="0", captured=None, data_age=3600), "reading"),
    ("a reading of 3,601 s", dict(features=["humidity"], count="0", captured=None, data_age=3601), "reading"),
]
seen = {}
for base in (BASE, "1970-01-05T00:00:00Z", "2099-06-01T00:00:00Z"):
    for label, kw, which in CASES:
        r = run(W(base=base, **kw))
        seen.setdefault(label, []).append(r.v(which))
for label, got in seen.items():
    check("clock-free: %s decides the same near 1970, 2026 and 2099" % label, len(set(got)) == 1, str(got))

# --- skipped with their reason ---

r = run(W(features=FEATURES, count="2", status=[R(500, "x")]))
check("status failed: the three figure checks print SKIP and nothing of them is asked", all(r.v(c) == S for c in FIGURES) and not any(asked(r, p) for p in (TC_KPIS, TC_LOTS, TC_HUM, DECISIONS_PATH)), r.out)
r = run(W(features=FEATURES, count="2", page=[R(503, "install", proxy="install")]))
check("daily install: the figure checks print SKIP the daily install is under way", all(line(r, c) == (S, "the daily install is under way") for c in FIGURES), r.out)
r = run(W(features=FEATURES, count="2"), password=PASSWORD + "x")
check("the gate does not open: the figure checks print SKIP", all(r.v(c) == S for c in FIGURES), r.out)
r = run(None)
check("the demo does not answer: the figure checks print SKIP", all(r.v(c) == S for c in FIGURES), r.out)
r = run(W(features=FEATURES, count="2", signin=[R(200, {"demo": False, "name": "demo", "password": SHARED})]))
check("sign-in fails: the figure checks print SKIP", all(r.v(c) == S for c in FIGURES), r.out)
w = W(features=FEATURES, count="2")
w["status"] = [R(200, {"data": {"capturedAt": None, "serverTime": "2026-13-01T00:00:00Z", "features": FEATURES}})]
r = run(w)
check("status is malformed: ALERT status and the figure checks print SKIP", r.v("status") == A and all(r.v(c) == S for c in FIGURES), r.out)

# --- the Date-less decisions: nothing due is read from the status call only ---

w = W(features=FEATURES, count="2")
w["status"][0]["body"]["data"].pop("startsFreshAt")
r = run(w)
check("decisions: a status call with no startsFreshAt prints SKIP and asks nothing", line(r, "decisions")[0] == S and not asked(r, DECISIONS_PATH), r.out)

# --- demo/expected-count.py ---


def count_of(*args):
    p = subprocess.run([sys.executable, "-I", EXPECTED] + list(args), capture_output=True, text=True, timeout=60)
    all_outputs.append((p.stdout, p.stderr, ""))
    return p.returncode, p.stdout.strip(), p.stderr.strip()


check("expected-count: supplied 2026-12-11 with stop-buying and shipping-rule prints 2", count_of("supplied", "2026-12-11", "stop-buying", "shipping-rule")[:2] == (0, "2"))
check("expected-count: one kind prints 1", count_of("supplied", "2026-12-11", "shipping-rule")[:2] == (0, "1"))
check("expected-count: jobs and areas print 0", count_of("supplied", "2026-12-11", "pack-first-list", "remove-expired-stock", "humidity", "kpis")[:2] == (0, "0"))
check("expected-count: no feature prints 0", count_of("supplied", "2026-12-11")[:2] == (0, "0"))
check("expected-count: a name with a slash, a capital or a dot counts for nothing and opens no file", count_of("supplied", "2026-12-11", "lots/next-expiring", "../stop-buying", "Stop-Buying", "stop-buying.json")[:2] == (0, "0"))
check("expected-count (DW-809): short-today alone prints 1 (its deadline is named by part: short-today.part001.deadline)", count_of("supplied", "2026-12-11", "short-today")[:2] == (0, "1"))
check("expected-count (DW-809): the five kinds print 5 on supplied 2026-12-11", count_of("supplied", "2026-12-11", "short-today", "stop-buying", "order-short-parts", "move-suppliers", "shipping-rule")[:2] == (0, "5"))
check("expected-count (DW-809): short-today prints 1 on supplied 2026-12-14 (part001) and on second 2026-12-11 (part011)", count_of("supplied", "2026-12-14", "short-today")[:2] == (0, "1") and count_of("second", "2026-12-11", "short-today")[:2] == (0, "1"))
# A kind decided per part counts each part's deadline: a scratch expected folder with two parts, a part with no deadline and a name that is not a part.
import importlib.util
import json as _json
import tempfile as _tempfile
_spec = importlib.util.spec_from_file_location("expected_count_scratch", EXPECTED)
_mod = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_mod)
_root = _tempfile.mkdtemp(prefix="parts-", dir=SCRATCH)
os.makedirs(os.path.join(_root, "expected", "supplied", "2026-12-11"))
with open(os.path.join(_root, "expected", "supplied", "2026-12-11", "short-today.json"), "w") as _h:
    _json.dump({"figures": {"short-today.part001.deadline": "2026-12-11", "short-today.part002.deadline": "2026-12-12", "short-today.part003.on-hand": 4,
                            "short-today.partx.deadline": "x", "short-today.part004.deadline": None, "other.part001.deadline": "2026-12-11"}}, _h)
check("expected-count (DW-809): a kind with two part deadlines counts 2; a part with no deadline, a name that is not partNNN and another kind's part count for nothing",
      _mod.open_decisions(_root, "supplied", "2026-12-11", ["short-today"]) == 2)
check("expected-count: a feature named twice counts once", count_of("supplied", "2026-12-11", "stop-buying", "stop-buying")[:2] == (0, "1"))
check("expected-count: the other date reads its own files", count_of("supplied", "2026-12-14", "stop-buying", "shipping-rule")[:2] == (0, "2"))
check("expected-count: a date with no folder prints no expected files for <dataset> <asOf> and exits 1", count_of("supplied", "2030-01-01", "stop-buying") == (1, "no expected files for supplied 2030-01-01", ""))
check("expected-count: a missing folder exits 1 with no feature listed too", count_of("supplied", "2030-01-01")[:2] == (1, "no expected files for supplied 2030-01-01"))
for label, args in [("no arguments", []), ("one argument", ["supplied"]), ("a dataset with a slash", ["a/b", "2026-12-11"]), ("a dataset that starts with a dot", [".x", "2026-12-11"]),
                    ("an empty dataset", ["", "2026-12-11"]), ("a date with a slash", ["supplied", "2026/12/11"]), ("a date that is not a date", ["supplied", "tomorrow"]), ("a short date", ["supplied", "2026-12-1"])]:
    rc, out, err = count_of(*args)
    check("expected-count: %s exits 2 and prints no count" % label, rc == 2 and out == "", "%s %s" % (rc, out))
src = open(EXPECTED).read()
check("expected-count: ASCII, a python3 shebang, standard library only", re.fullmatch(r"[\x00-\x7f]*", src) is not None and src.startswith("#!/usr/bin/env python3\n") and set(re.findall(r"^import (\w+)", src, re.M)) <= {"json", "os", "re", "sys"})

# --- the expected-count reader that cannot be read, and the one sign-out (QA) ---
# A scratch copy of the script with the reader missing, broken, or raising something that is not an Exception: the run is never lost.

import shutil
import tempfile


def copy_of(reader):
    folder = tempfile.mkdtemp(prefix="copy-", dir=SCRATCH)
    demo = os.path.join(folder, "demo")
    os.makedirs(demo)
    shutil.copy(SCRIPT, os.path.join(demo, "outside-check.py"))
    if reader is not None:
        with open(os.path.join(demo, "expected-count.py"), "w") as handle:
            handle.write(reader)
    return os.path.join(demo, "outside-check.py")


for label, reader in [("is missing", None), ("does not parse", "def (:\n"), ("raises on import", "raise RuntimeError('x')\n"), ("has no open_decisions", "X = 1\n")]:
    r = run(W(features=FEATURES, count="2"), args=("--no-superset",), script=copy_of(reader))
    check("decisions: a reader that %s alerts: the expected files could not be read" % label, line(r, "decisions") == (A, "the expected files could not be read") and r.rc == 1, r.out + r.err[:200])
    check("decisions: a reader that %s does not lose the run: the task checks and the reading still pass, the decision list is not asked, one sign-out" % label,
          r.v("reading") == P and r.v("task-checks") == P and not asked(r, DECISIONS_PATH) and r.count("/ocudocket/api/logout") == 1 and r.out.rstrip().endswith("alerts=1"), r.out)
r = run(W(features=FEATURES, count="2"), args=("--no-superset",), script=copy_of("raise SystemExit(7)\n"))
check("a reader that raises what is not an Exception still lets the one sign-out go out (the try/finally)", r.rc == 7 and r.count("/ocudocket/api/logout") == 1 and asked(r, TC_HUM) == 1, "%s %s" % (r.rc, r.err[:200]))

# --- every output ---

leaks = [s for out in all_outputs for part in out for s in SECRETS if s in part]
check("no output of any case (standard output, standard error, the step summary) holds the gate password, the gate cookie, the shared password or a token", not leaks and len(all_outputs) > 80, "%d leaks in %d outputs" % (len(leaks), len(all_outputs)))
bad_lines = [l for out in all_outputs for l in out[0].splitlines() if "alerts=" in out[0] and not re.match(r"^(PASS \S+|PASS task-checks \d+ task checks, \d+ rows|SKIP \S+ .+|ALERT \S+ .+|alerts=\d+)$", l)]
check("every output line is PASS <check> (text only for task-checks: its two counts), SKIP <check> <reason>, ALERT <check> <text> or alerts=<n>", not bad_lines, str(bad_lines[:3]))
check("no request carries a query", all("?" not in e["path"] for e in all_requests) and len(all_requests) > 100, str(len(all_requests)))
check("no figure read goes out without the token and the gate cookie", all(e["bearer"] and e["cookie"] for e in all_requests if e["path"] in FIGURE_PATHS))

print("FAILS=%d" % fails)
sys.exit(1 if fails else 0)
PYEOF

outside_harness "$tmp" "$tmp/cases.py"

[ "$fails" -eq 0 ]
