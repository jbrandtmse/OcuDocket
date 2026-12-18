#!/usr/bin/env bash
# Tier 2: task check 3 of the humidity alerts over HTTP, on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from
# ci/tier.sh). On a stack that was not installed with step 1 it brings the instance to the state of a step 1 install in one session
# (OcuDocket.Test.Product.IssueKpiFixture.LoadHeads: step 1 on, the declarations run, the recorded storm warning listed), after
# saving the install's record in a global of its own, and puts the record back on exit (it does not call UnloadHeads, whose saved
# copy is process-private and ends with the session that made it). With OCD_HUMIDITY_TASK_FRESH=1 (the install
# tier's offline case, on a stack installed with step 1 on) it changes nothing. Then:
#   1. with no credentials GET /v1/humidity/task-check answers 401 with an empty body;
#   2. signed in as sam with HTTP Basic it answers 200 as JSON and the body validates against getHumidityTaskCheck in
#      contract/humidity.json;
#   3. on the supplied dataset at 2026-12-11 the check is task 3, compares, and has three rows whose checked are the catalog's names of
#      the storm warning's facts (ci/catalogs.py dump), whose now and README answers equal the figures of
#      expected/supplied/2026-12-11/humidity.json (the start as an instant, the length and the highest humidity as figures) and whose
#      marks are matches; on any other install it compares nothing and its rows have no expected value and no mark;
#   4. the rule's threshold, hours and look-ahead equal the values of the stack's OcuSetting records.
# The script prints humidity_task_fails=<n> and exits non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-humidity-task.XXXXXX") || exit 1

fresh=${OCD_HUMIDITY_TASK_FRESH:-0}
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# session: the lines on stdin in an SC session of the stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r' | grep '^RES '; }

# Whether this run saved the install's record (never in the fresh mode), so that the exit puts it back.
saved=0
cleanup() {
  local rc=$?
  if [ "$saved" = 1 ]; then
    session > /dev/null <<'LINES'
If $Get(^OcuDocketTierHumidityTask) { Kill ^OcuDocket.Config Merge ^OcuDocket.Config = ^OcuDocketTierHumidityTask("config") Kill ^OcuDocketTierHumidityTask }
LINES
  fi
  exit "$rc"
}
trap cleanup EXIT

if [ "$fresh" = 1 ]; then
  steps=$(session <<'LINES' | sed -n 's/^RES steps //p'
Write !,"RES steps ",$Get(^OcuDocket.Config("steps"))
LINES
)
  case " $steps " in
    *" 1 "*) pass "humidity task: step 1 is on as installed, and nothing is changed" ;;
    *)
      fail "humidity task: the fresh mode needs an install with step 1 on, and the step list is '$steps'"
      echo "humidity_task_fails=$fails"
      exit 1
      ;;
  esac
else
  saved=1
  loaded=$(session <<'LINES' | sed -n 's/^RES loaded //p'
Kill ^OcuDocketTierHumidityTask
Merge ^OcuDocketTierHumidityTask("config") = ^OcuDocket.Config
Set ^OcuDocketTierHumidityTask = 1
Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).LoadHeads()
Write !,"RES loaded ",$Select(sc: "ok", 1: $SYSTEM.Status.GetErrorText(sc))
LINES
)
  if [ "$loaded" = ok ]; then pass "humidity task: step 1 is on and the recorded storm warning is listed"; else
    fail "humidity task: the instance was not brought to the state of a step 1 install: $loaded"
    echo "humidity_task_fails=$fails"
    exit 1
  fi
fi

# The install's dataset and as-of date, as <dataset>|<as-of>, and the two settings the rule is made of.
facts=$(session <<'LINES'
Write !,"RES install ",##class(OcuDocket.Core.Config).Dataset(),"|",##class(OcuDocket.Core.Config).AsOf()
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT settingValue FROM SC_Data.OcuSetting WHERE uid = 'humidity-threshold'") Do r.%Next() Write !,"RES threshold ",r.%Get("settingValue")
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT settingValue FROM SC_Data.OcuSetting WHERE uid = 'shortest-humid-period'") Do r.%Next() Write !,"RES hours ",r.%Get("settingValue")
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT settingValue FROM SC_Data.OcuSetting WHERE uid = 'storm-look-ahead'") Do r.%Next() Write !,"RES lookahead ",r.%Get("settingValue")
LINES
)
install=$(printf '%s\n' "$facts" | sed -n 's/^RES install //p')
threshold=$(printf '%s\n' "$facts" | sed -n 's/^RES threshold //p')
hours=$(printf '%s\n' "$facts" | sed -n 's/^RES hours //p')
lookahead=$(printf '%s\n' "$facts" | sed -n 's/^RES lookahead //p')

code=$(curl -s -m 60 -o "$scratch/bare.json" -w '%{http_code}' "$url/v1/humidity/task-check" 2> /dev/null)
if [ "$code" = 401 ] && [ ! -s "$scratch/bare.json" ]; then pass "humidity task: with no credentials the call answers 401 with an empty body"; else fail "humidity task: with no credentials the call answered $code with $(head -c 120 "$scratch/bare.json")"; fi

answer=$(curl -s -m 60 -o "$scratch/check.json" -w '%{http_code}|%{content_type}' -u sam:ocudocket "$url/v1/humidity/task-check" 2> /dev/null)
code=${answer%%|*}
ctype=${answer#*|}
if [ "$code" = 200 ]; then pass "humidity task: GET /v1/humidity/task-check as sam answers 200"; else fail "humidity task: the call answered $code with $(head -c 200 "$scratch/check.json")"; fi
case "$ctype" in application/json*) pass "humidity task: the answer is JSON" ;; *) fail "humidity task: the answer's content type is $ctype" ;; esac
if out=$(python3 -I "$root/ci/contract.py" validate contract/humidity.json getHumidityTaskCheck 200 "$scratch/check.json" "$root" 2>&1); then
  pass "humidity task: the answer validates against getHumidityTaskCheck in contract/humidity.json"
else
  fail "humidity task: the answer does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"
fi
python3 -I "$root/ci/catalogs.py" dump "$root" > "$scratch/catalog.json"

# One line per finding (PASS or FAIL), from the answer, the catalog, the reference file and the settings.
python3 -I - "$scratch/check.json" "$scratch/catalog.json" "$root" "$install" "$threshold" "$hours" "$lookahead" > "$scratch/humidity-task.out" <<'PY'
import json
import os
import sys
from decimal import Decimal, InvalidOperation

answer_file, catalog_file, root, install, threshold, hours, lookahead = sys.argv[1:8]
try:
    data = json.load(open(answer_file))["data"]
    texts = json.load(open(catalog_file))
except (OSError, ValueError, KeyError) as error:
    print("FAIL humidity task: the answer could not be read: %s" % error)
    sys.exit(0)


def same(left, right):
    try:
        return Decimal(str(left)) == Decimal(str(right))
    except InvalidOperation:
        return str(left) == str(right)


check = data["check"]
rows = check["rows"]
dataset, _, as_of = install.partition("|")
path = os.path.join(root, "expected", dataset, as_of, "humidity.json")
try:
    figures = json.load(open(path))["figures"]
except (OSError, ValueError, KeyError):
    figures = None
names = [texts["storm-warning.start.name"], texts["storm-warning.length.name"], texts["storm-warning.highest.name"]]
if check["task"] == 3:
    print("PASS humidity task: the check is task 3")
else:
    print("FAIL humidity task: the check is task %r" % check["task"])
if [row["checked"] for row in rows] == names:
    print("PASS humidity task: the three rows are named as the catalog names the facts")
else:
    print("FAIL humidity task: the rows are %r, the catalog names %r" % ([row["checked"] for row in rows], names))
    sys.exit(0)

def wanted(index):
    if figures is None:
        return None
    return [figures["humid-period.start"], figures["humid-period.hours"], figures["humid-period.highest"]][index]


def value(figure):
    """The comparable value of a row's now or expected: an instant is a text, a figure has its value."""
    return figure.get("value") if isinstance(figure, dict) else figure


if install == "supplied|2026-12-11":
    if check["compared"] is True and "notCompared" not in check:
        print("PASS humidity task: task check 3 compares on the supplied dataset at 2026-12-11")
    else:
        print("FAIL humidity task: task check 3 compared %r with notCompared %r" % (check["compared"], check.get("notCompared")))
    for index, row in enumerate(rows):
        now, expected = value(row.get("now")), value(row.get("expected"))
        ok = figures is not None and same(now, wanted(index)) and same(expected, wanted(index)) and row.get("mark") == "matches"
        if ok:
            print("PASS humidity task: %s reads %s, equals the file and matches" % (row["checked"], row["now"]["text"] if isinstance(row["now"], dict) else row["now"]))
        else:
            print("FAIL humidity task: %s reads now %s, README %s, mark %s, and the file says %s" % (row["checked"], row.get("now"), row.get("expected"), row.get("mark"), wanted(index)))
else:
    if check["compared"] is False and check.get("notCompared"):
        print("PASS humidity task: task check 3 compares nothing on this install and says so: %s" % check["notCompared"])
    else:
        print("FAIL humidity task: task check 3 compared %r with notCompared %r on the install %s" % (check["compared"], check.get("notCompared"), install))
    for index, row in enumerate(rows):
        if "expected" not in row and "mark" not in row:
            print("PASS humidity task: %s has no expected value and no mark" % row["checked"])
        else:
            print("FAIL humidity task: %s reads %s, with an expected value or a mark" % (row["checked"], row))

rule = data["rule"]
if same(rule["threshold"]["value"], threshold) and same(rule["hours"]["value"], hours) and same(rule["lookAhead"]["value"], lookahead) and threshold != "" and hours != "" and lookahead != "":
    print("PASS humidity task: the rule's threshold %s, hours %s and look-ahead %s are the values of the stack's settings" % (rule["threshold"]["text"], rule["hours"]["text"], rule["lookAhead"]["text"]))
else:
    print("FAIL humidity task: the rule is %s, and the settings hold threshold '%s', hours '%s' and look-ahead '%s'" % (rule, threshold, hours, lookahead))
PY
py=$?
cat "$scratch/humidity-task.out"
if [ "$py" -ne 0 ] || [ ! -s "$scratch/humidity-task.out" ]; then fail "humidity task: the checks did not run to the end (exit $py)"; fi
fails=$((fails + $(grep -c '^FAIL' "$scratch/humidity-task.out")))

echo "humidity_task_fails=$fails"
[ "$fails" -eq 0 ]
