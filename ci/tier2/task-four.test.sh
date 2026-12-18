#!/usr/bin/env bash
# Tier 2: task check 4 of the warehouse KPIs over HTTP as sam, on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from
# ci/tier.sh). On an install without step 1 it switches step 1 on ("0 1") and applies the loaded declarations and builds the declared
# cubes (OcuDocket.Test.BI.DeclaredKpis.Ready), and takes them away again on exit; on an install with step 1 it changes nothing. With
# OCD_TASK_FOUR_FRESH=1 (the install tier's --dashboards case, on a stack installed with step 1 on) it builds nothing, calls no Ready
# and changes no step list. Then, signed in as sam with HTTP Basic:
#   1. GET /v1/kpis/task-checks answers 200 as JSON, validates against listKpiTaskChecks in contract/kpis.json and holds task 4,
#      timed as task_checks_seconds=<seconds> (A-8: the call reads every declaration through the one reader);
#   2. task 4 has five rows, and each row's checked is the name of the tile of GET /v1/kpis, in grid order;
#   3. on the supplied dataset at 2026-12-11 task 4 compares: each row's now and README texts are equal and each value equals
#      expected/supplied/2026-12-11/step-1-engine.json (the expiring share, the expired "<lots>|<units>", the late sales orders, the
#      overdue shipments and the revenue total), and each mark is matches; on any other install it compares nothing, says so, and its
#      five rows have no expected value and no mark.
# The script prints task_four_fails=<n> and exits non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-task-four.XXXXXX") || exit 1

fresh=${OCD_TASK_FOUR_FRESH:-0}
fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# session: the lines on stdin in an SC session of the stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r' | grep '^RES '; }

# The step list as the stack holds it now, as <$Data>|<value>.
original=$(session <<'LINES' | sed -n 's/^RES steps //p'
Write !,"RES steps ",$Data(^OcuDocket.Config("steps")),"|",$Get(^OcuDocket.Config("steps"))
LINES
)
if [ -z "$original" ]; then
  echo "FAIL task four: the stack's step list could not be read"
  echo "task_four_fails=1"
  exit 1
fi

# Whether this run switched step 1 on and applied the declarations itself (never in the fresh mode).
has_step_one=0
case " ${original#*|} " in *" 1 "*) has_step_one=1 ;; esac
cleanup() {
  local rc=$?
  if [ "$fresh" != 1 ] && [ "$has_step_one" = 0 ]; then
    session > /dev/null <<'LINES'
Do ##class(OcuDocket.Test.BI.DeclaredKpis).Unready()
LINES
    if [ "${original%%|*}" = 0 ]; then
      session > /dev/null <<'LINES'
Kill ^OcuDocket.Config("steps")
LINES
    else
      session > /dev/null <<LINES
Set ^OcuDocket.Config("steps") = "${original#*|}"
LINES
    fi
  fi
  exit "$rc"
}
trap cleanup EXIT

if [ "$fresh" = 1 ]; then
  if [ "$has_step_one" = 1 ]; then pass "task four: step 1 is on as installed, and nothing builds"; else
    fail "task four: the fresh mode needs an install with step 1 on, and the step list is '${original#*|}'"
    echo "task_four_fails=$fails"
    exit 1
  fi
elif [ "$has_step_one" = 0 ]; then
  ready=$(session <<'LINES' | sed -n 's/^RES ready //p'
Set ^OcuDocket.Config("steps") = "0 1"
Set sc = ##class(OcuDocket.Test.BI.DeclaredKpis).Ready()
Write !,"RES ready ",$Select(sc: "ok", 1: $SYSTEM.Status.GetErrorText(sc))
LINES
)
  if [ "$ready" = ok ]; then pass "task four: step 1 is on and the loaded declarations are applied"; else
    fail "task four: the declarations were not applied: $ready"
    echo "task_four_fails=$fails"
    exit 1
  fi
else
  pass "task four: the install has step 1 on already"
fi

# The install's dataset and as-of date, as <dataset>|<as-of>.
install=$(session <<'LINES' | sed -n 's/^RES install //p'
Write !,"RES install ",##class(OcuDocket.Core.Config).Dataset(),"|",##class(OcuDocket.Core.Config).AsOf()
LINES
)

answer=$(curl -s -m 60 -o "$scratch/checks.json" -w '%{http_code}|%{content_type}|%{time_total}' -u sam:ocudocket "$url/v1/kpis/task-checks" 2> /dev/null)
code=${answer%%|*}
seconds=${answer##*|}
ctype=${answer#*|}
ctype=${ctype%|*}
echo "task_checks_seconds=$seconds"
if [ "$code" = 200 ]; then pass "task four: GET /v1/kpis/task-checks as sam answers 200"; else fail "task four: GET /v1/kpis/task-checks answered $code with $(head -c 200 "$scratch/checks.json")"; fi
case "$ctype" in application/json*) pass "task four: the answer is JSON" ;; *) fail "task four: the answer's content type is $ctype" ;; esac
if out=$(python3 -I "$root/ci/contract.py" validate contract/kpis.json listKpiTaskChecks 200 "$scratch/checks.json" "$root" 2>&1); then
  pass "task four: the task checks validate against contract/kpis.json"
else
  fail "task four: the task checks do not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"
fi
if ! curl -s -m 60 -o "$scratch/list.json" -u sam:ocudocket "$url/v1/kpis" 2> /dev/null; then : > "$scratch/list.json"; fi

# One line per finding (PASS or FAIL), from the answer, the tile list and the reference file.
python3 -I - "$scratch/checks.json" "$scratch/list.json" "$root" "$install" > "$scratch/task-four.out" <<'PY'
import json
import os
import sys
from decimal import Decimal, InvalidOperation

checks_file, list_file, root, install = sys.argv[1:5]
try:
    data = json.load(open(checks_file))["data"]
    tiles = json.load(open(list_file))["data"]
except (OSError, ValueError, KeyError) as error:
    print("FAIL task four: the answers could not be read: %s" % error)
    sys.exit(0)

found = [check for check in data if check.get("task") == 4]
if len(found) != 1:
    print("FAIL task four: the task checks hold %d checks of task 4" % len(found))
    sys.exit(0)
check = found[0]
rows = check["rows"]
mine = ["OcuExpiringUnits", "OcuExpiredUnits", "OcuLateSalesOrders", "OcuOverdueShipments", "OcuOrderedRevenue"]
by_id = {tile["id"]: tile for tile in tiles}
names = [by_id[name]["name"] for name in mine if name in by_id]
if len(rows) == 5 and len(names) == 5 and [row["checked"] for row in rows] == names:
    print("PASS task four: task check 4 has five rows, named as the tiles are, in grid order")
else:
    print("FAIL task four: task check 4 has the rows %s, the tiles are %s" % ([row["checked"] for row in rows], names))
    sys.exit(0)

dataset, _, as_of = install.partition("|")
path = os.path.join(root, "expected", dataset, as_of, "step-1-engine.json")
try:
    figures = json.load(open(path))["figures"]
except (OSError, ValueError, KeyError):
    figures = None


def same(left, right):
    try:
        return Decimal(str(left)) == Decimal(str(right))
    except InvalidOperation:
        return str(left) == str(right)


def wanted(index):
    if figures is None:
        return None
    return [
        figures["stock.expiring.21.share"],
        "%s|%s" % (figures["stock.expired.lots"], figures["stock.expired.units"]),
        figures["sales.late-orders"],
        figures["shipments.overdue.shipments"],
        figures["sales.revenue.ordered"],
    ][index]


if install == "supplied|2026-12-11":
    if check["compared"] is True and "notCompared" not in check:
        print("PASS task four: task check 4 compares on the supplied dataset at 2026-12-11")
    else:
        print("FAIL task four: task check 4 compared %r with notCompared %r" % (check["compared"], check.get("notCompared")))
    for index, row in enumerate(rows):
        now, expected, mark = row.get("now", {}), row.get("expected", {}), row.get("mark")
        ok = (
            figures is not None
            and expected.get("text") == now.get("text")
            and same(now.get("value"), wanted(index))
            and same(expected.get("value"), wanted(index))
            and mark == "matches"
        )
        if ok:
            print("PASS task four: %s reads %s, equals the file and matches" % (row["checked"], now["text"]))
        else:
            print("FAIL task four: %s reads now %s, README %s, mark %s, and the file says %s" % (row["checked"], now, expected, mark, wanted(index)))
else:
    if check["compared"] is False and check.get("notCompared"):
        print("PASS task four: task check 4 compares nothing on this install and says so: %s" % check["notCompared"])
    else:
        print("FAIL task four: task check 4 compared %r with notCompared %r on the install %s" % (check["compared"], check.get("notCompared"), install))
    for index, row in enumerate(rows):
        if "expected" not in row and "mark" not in row and (figures is None or same(row.get("now", {}).get("value"), wanted(index))):
            print("PASS task four: %s reads %s with no expected value and no mark" % (row["checked"], row.get("now", {}).get("text")))
        else:
            print("FAIL task four: %s reads %s, and the file says %s with no expected value and no mark" % (row["checked"], row, wanted(index)))
PY
py=$?
cat "$scratch/task-four.out"
if [ "$py" -ne 0 ] || [ ! -s "$scratch/task-four.out" ]; then fail "task four: the task 4 checks did not run to the end (exit $py)"; fi
fails=$((fails + $(grep -c '^FAIL' "$scratch/task-four.out")))

echo "task_four_fails=$fails"
[ "$fails" -eq 0 ]
