#!/usr/bin/env bash
# Tier 2: the six step 1 calls over HTTP, on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from ci/tier.sh).
#   1. step 1 off (^OcuDocket.Config("steps") = "0"): with no credentials each of the six paths answers 401 with an empty body (the
#      platform's bare 401); signed in with HTTP Basic each answers 404 not-found, and the status call's features hold none of
#      kpis, lots/next-expiring and humidity.
#   2. step 1 on ("0 1"), after the loaded declarations are applied and their cubes built (Test.BI.DeclaredKpis.Ready, which notes
#      the KPI definitions it creates for the cleanup and runs KpiFixture.Declared: what a step 1 install and a recompute leave):
#      the status call's features hold the three; signed in, each of the two kpis paths, getNextExpiringLot,
#      getNextExpiringTaskCheck, getHumidity and getHumidityTaskCheck answer 200 with a body that validates against the 200 response
#      of its operation in contract/ (ci/contract.py validate; the next-expiring-lot answers are pinned by ci/tier2/lots.test.sh
#      and the humidity task check's by ci/tier2/humidity-task.test.sh); a POST to a listed path answers 404 not-found; with no credentials each path still answers 401 with an empty body.
# The install's step list is put back as it was, also on a failure. The script prints step_one_fails=<n> and exits non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-step-one.XXXXXX") || exit 1

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# The six calls: contract file, operationId, path.
calls="kpis.json listKpis /v1/kpis
kpis.json listKpiTaskChecks /v1/kpis/task-checks
lots.json getNextExpiringLot /v1/lots/next-expiring?part=PART003
lots.json getNextExpiringTaskCheck /v1/lots/next-expiring/task-check
humidity.json getHumidity /v1/humidity
humidity.json getHumidityTaskCheck /v1/humidity/task-check"
prefixes="kpis lots/next-expiring humidity"

# session: the lines on stdin in an SC session of the stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r' | grep '^RES '; }

# The step list as the stack holds it now, as <$Data>|<value>.
original=$(session <<'LINES' | sed -n 's/^RES steps //p'
Write !,"RES steps ",$Data(^OcuDocket.Config("steps")),"|",$Get(^OcuDocket.Config("steps"))
LINES
)
if [ -z "$original" ]; then
  echo "FAIL step one: the stack's step list could not be read"
  echo "step_one_fails=1"
  exit 1
fi

# set_steps <list>: the install's step list.
set_steps() { session > /dev/null <<LINES
Set ^OcuDocket.Config("steps") = "$1"
LINES
}

cleanup() {
  local rc=$?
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
  exit "$rc"
}
trap cleanup EXIT

# call <auth: basic|none> <method> <path> <out file>: prints the HTTP status.
call() {
  if [ "$1" = basic ]; then
    curl -s -m 20 -X "$2" -o "$4" -w '%{http_code}' -u sam:ocudocket "$url$3" 2> /dev/null
  else
    curl -s -m 20 -X "$2" -o "$4" -w '%{http_code}' "$url$3" 2> /dev/null
  fi
}

# code_of <file>: the code of an error body, else nothing.
code_of() { python3 -I -c '
import json, sys
try:
    body = json.load(open(sys.argv[1]))
    print(body["code"] if sorted(body) == ["code", "message"] else "")
except (OSError, ValueError, KeyError, TypeError):
    print("")
' "$1"; }

# features_of <out file>: the status call's features, one per line.
features_of() {
  curl -s -m 20 -u sam:ocudocket "$url/v1/status" > "$1" 2> /dev/null
  python3 -I -c '
import json, sys
try:
    for feature in json.load(open(sys.argv[1]))["data"]["features"]:
        print(feature)
except (OSError, ValueError, KeyError, TypeError):
    sys.exit(1)
' "$1"
}

# bare_401 <label>: every path with no credentials answers 401 with an empty body.
bare_401() {
  local file op path code
  while read -r file op path; do
    code=$(call none GET "$path" "$scratch/bare.out")
    if [ "$code" = 401 ] && [ ! -s "$scratch/bare.out" ]; then pass "$1: $op with no credentials answers a bare 401"; else fail "$1: $op with no credentials answered $code with $(head -c 120 "$scratch/bare.out")"; fi
  done <<< "$calls"
}

# Step 1 off.
set_steps 0
bare_401 "step 1 off"
while read -r file op path; do
  code=$(call basic GET "$path" "$scratch/off.json")
  if [ "$code" = 404 ] && [ "$(code_of "$scratch/off.json")" = not-found ]; then pass "step 1 off: $op answers 404 not-found"; else fail "step 1 off: $op answered $code with $(head -c 120 "$scratch/off.json")"; fi
done <<< "$calls"
if features=$(features_of "$scratch/off-status.json"); then
  held=""
  for prefix in $prefixes; do printf '%s\n' "$features" | grep -qx "$prefix" && held="$held $prefix"; done
  if [ -z "$held" ]; then pass "step 1 off: the status call's features hold none of the three"; else fail "step 1 off: the status call's features hold$held"; fi
else
  fail "step 1 off: the status call's features could not be read"
fi

# Step 1 on, with the loaded declarations applied and their cubes built (what a step 1 install and a recompute leave). A step 0
# install never applied them: Ready notes the definitions it creates, which the cleanup takes away, and applies them as a step 1
# install does (KpiFixture.Declared).
set_steps "0 1"
ready=$(session <<'LINES' | sed -n 's/^RES ready //p'
Set sc = ##class(OcuDocket.Test.BI.DeclaredKpis).Ready()
Write !,"RES ready ",$Select(sc: "ok", 1: $SYSTEM.Status.GetErrorText(sc))
LINES
)
if [ "$ready" = ok ]; then pass "step 1 on: the loaded KPI declarations are applied"; else fail "step 1 on: the loaded KPI declarations were not applied: $ready"; fi
if features=$(features_of "$scratch/on-status.json"); then
  missing=""
  for prefix in $prefixes; do printf '%s\n' "$features" | grep -qx "$prefix" || missing="$missing $prefix"; done
  if [ -z "$missing" ]; then pass "step 1 on: the status call's features hold the three"; else fail "step 1 on: the status call's features lack$missing"; fi
else
  fail "step 1 on: the status call's features could not be read"
fi
while read -r file op path; do
  code=$(call basic GET "$path" "$scratch/on.json")
  out=""
  if [ "$code" = 200 ] && out=$(python3 -I "$root/ci/contract.py" validate "contract/$file" "$op" 200 "$scratch/on.json" "$root" 2>&1); then
    pass "step 1 on: $op answers 200 and the body validates against its 200 response"
  else
    fail "step 1 on: $op answered $code with a body that does not validate against its 200 response: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ') $(head -c 120 "$scratch/on.json")"
  fi
done <<< "$calls"
code=$(call basic POST /v1/kpis "$scratch/post.json")
if [ "$code" = 404 ] && [ "$(code_of "$scratch/post.json")" = not-found ]; then pass "step 1 on: a POST to /v1/kpis answers 404 not-found"; else fail "step 1 on: a POST to /v1/kpis answered $code with $(head -c 120 "$scratch/post.json")"; fi
bare_401 "step 1 on"

echo "step_one_fails=$fails"
[ "$fails" -eq 0 ]
