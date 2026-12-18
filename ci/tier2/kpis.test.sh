#!/usr/bin/env bash
# Tier 2: the KPI read path over HTTP as sam, on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from ci/tier.sh).
# It sets the step list to "0 1", loads the test KPIs of OcuDocket.Test.Product.KpiFixture in an SC session (a test cube of
# OcuDocket.BI, a catalog, three KPI declarations applied, the cube built, the test owner's README file written from the cube's MDX
# answers), and then, signed in as sam with HTTP Basic:
#   1. GET /v1/kpis answers 200 as JSON (its Content-Type), the body validates against the 200 response of listKpis in contract/kpis.json (ci/contract.py
#      validate), it holds the three test KPIs (the ids OcuZzKpi..., whatever real KPIs sit beside them) in grid order, and the figure of the lot count equals the cube's MDX value that the
#      session reads;
#   2. GET /v1/kpis/task-checks answers 200 as JSON, validates against listKpiTaskChecks, holds the fixture's task 901 (every row matches) and task 902 (exactly
#      one row differs), compared true;
#   3. the job of the item OcuDocket Kpi Reader runs as _Ensemble (%SYS.ProcessQuery), so the read went through the production
#      and not through the API's own process;
#   4. a call as sam answers within 20 seconds (the time of one call is printed).
# The action record (^OcuDocket.State("actionApplied")) is cleared before the calls, so that a press an earlier test left cannot
# turn the differing row into changed. The fixture is taken away and the step list and the action record put back as they were,
# also on a failure. The script prints kpis_fails=<n> and exits non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-kpis.XXXXXX") || exit 1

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
# The action record as the stack holds it now, as <$Data>|<value>.
applied=$(session <<'LINES' | sed -n 's/^RES applied //p'
Write !,"RES applied ",$Data(^OcuDocket.State("actionApplied")),"|",$Get(^OcuDocket.State("actionApplied"))
LINES
)
if [ -z "$original" ] || [ -z "$applied" ]; then
  echo "FAIL kpis: the stack's step list or action record could not be read"
  echo "kpis_fails=1"
  exit 1
fi

cleanup() {
  local rc=$?
  session > /dev/null <<'LINES'
Do ##class(OcuDocket.Test.Product.KpiFixture).Unload()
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
  if [ "${applied%%|*}" = 0 ]; then
    session > /dev/null <<'LINES'
Kill ^OcuDocket.State("actionApplied")
LINES
  else
    session > /dev/null <<LINES
Set ^OcuDocket.State("actionApplied") = "${applied#*|}"
LINES
  fi
  exit "$rc"
}
trap cleanup EXIT

loaded=$(session <<'LINES' | sed -n 's/^RES load //p'
Set ^OcuDocket.Config("steps") = "0 1"
Kill ^OcuDocket.State("actionApplied")
Set sc = ##class(OcuDocket.Test.Product.KpiFixture).Load()
Write !,"RES load ",$Select(sc: "ok", 1: $SYSTEM.Status.GetErrorText(sc))
LINES
)
if [ "$loaded" = ok ]; then pass "kpis: the test KPIs are loaded and the cube is built"; else
  fail "kpis: the fixture did not load: $loaded"
  echo "kpis_fails=$fails"
  exit 1
fi

# The cube's own value, read by the session.
mdx=$(session <<'LINES' | sed -n 's/^RES mdx //p'
Write !,"RES mdx ",##class(OcuDocket.Test.Product.KpiFixture).MdxValue()
LINES
)
if [ -n "$mdx" ]; then pass "kpis: the cube's MDX value is $mdx"; else fail "kpis: the cube's MDX value could not be read"; fi

answer=$(curl -s -m 30 -o "$scratch/list.json" -w '%{http_code}|%{content_type}|%{time_total}' -u sam:ocudocket "$url/v1/kpis" 2> /dev/null)
took=${answer##*|}
case $took in ''|*[!0-9.]*) elapsed= ;; *) elapsed=$(LC_ALL=C printf '%.3f' "$took") ;; esac
answer=${answer%|*}
code=${answer%%|*}
if [ "$code" = 200 ]; then pass "kpis: GET /v1/kpis as sam answers 200 ($elapsed s)"; else fail "kpis: GET /v1/kpis answered $code with $(head -c 200 "$scratch/list.json")"; fi
case ${answer#*|} in application/json*) pass "kpis: GET /v1/kpis answers JSON (${answer#*|})" ;; *) fail "kpis: GET /v1/kpis answers the content type '${answer#*|}'" ;; esac
if out=$(python3 -I "$root/ci/contract.py" validate contract/kpis.json listKpis 200 "$scratch/list.json" "$root" 2>&1); then
  pass "kpis: the list validates against contract/kpis.json"
else
  fail "kpis: the list does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"
fi
shape=$(python3 -I -c '
import json, sys
try:
    data = json.load(open(sys.argv[1]))["data"]
    ids = ",".join(item["id"] for item in data if item["id"].startswith("OcuZzKpi"))
    lots = [item for item in data if item["id"] == "OcuZzKpiLots"][0]
    print(ids + "|" + lots["figure"]["value"])
except (OSError, ValueError, KeyError, IndexError, TypeError):
    print("unreadable")
' "$scratch/list.json")
if [ "$shape" = "OcuZzKpiShare,OcuZzKpiLots,OcuZzKpiNone|$mdx" ]; then
  pass "kpis: the three test KPIs are in grid order and the lot count equals the cube's MDX value"
else
  fail "kpis: the list reads $shape, and the MDX value is $mdx"
fi

answer=$(curl -s -m 30 -o "$scratch/checks.json" -w '%{http_code}|%{content_type}' -u sam:ocudocket "$url/v1/kpis/task-checks" 2> /dev/null)
code=${answer%%|*}
if [ "$code" = 200 ]; then pass "kpis: GET /v1/kpis/task-checks as sam answers 200"; else fail "kpis: GET /v1/kpis/task-checks answered $code with $(head -c 200 "$scratch/checks.json")"; fi
case ${answer#*|} in application/json*) pass "kpis: GET /v1/kpis/task-checks answers JSON" ;; *) fail "kpis: GET /v1/kpis/task-checks answers the content type '${answer#*|}'" ;; esac
if out=$(python3 -I "$root/ci/contract.py" validate contract/kpis.json listKpiTaskChecks 200 "$scratch/checks.json" "$root" 2>&1); then
  pass "kpis: the task checks validate against contract/kpis.json"
else
  fail "kpis: the task checks do not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"
fi
marks=$(python3 -I -c '
import json, sys
try:
    data = json.load(open(sys.argv[1]))["data"]
    print(";".join("%d:%s:%s:%d" % (check["task"], check["compared"], ",".join(sorted({row["mark"] for row in check["rows"]})), sum(1 for row in check["rows"] if row["mark"] == "differs")) for check in data if check["task"] in (901, 902)))
except (OSError, ValueError, KeyError, TypeError):
    print("unreadable")
' "$scratch/checks.json")
if [ "$marks" = "901:True:matches:0;902:True:differs,matches:1" ]; then
  pass "kpis: task 901 matches in every row and task 902 has exactly one row that differs"
else
  fail "kpis: the marks read $marks"
fi

owner=$(session <<'LINES' | sed -n 's/^RES owner //p'
Set result = ##class(%ResultSet).%New("Ens.Util.Statistics:EnumerateJobStatus")
Do result.Execute("OcuDocket Kpi Reader")
Set users = "", jobs = 0
While result.Next() { Set jobs = jobs + 1, process = ##class(%SYS.ProcessQuery).%OpenId(result.Get("Job")), users = users _ $Select($IsObject(process): process.UserName, 1: "none") _ "," }
Write !,"RES owner ",jobs,"|",users
LINES
)
if [ "$owner" = "2|_Ensemble,_Ensemble," ]; then
  pass "kpis: the two jobs of OcuDocket Kpi Reader run as _Ensemble"
else
  fail "kpis: the jobs of OcuDocket Kpi Reader read $owner"
fi
if python3 -I -c 'import sys; sys.exit(0 if float(sys.argv[1]) <= 20 else 1)' "$elapsed" 2> /dev/null; then pass "kpis: one call took $elapsed s"; else fail "kpis: one call took ${elapsed:-no time} s"; fi

echo "kpis_fails=$fails"
[ "$fails" -eq 0 ]
