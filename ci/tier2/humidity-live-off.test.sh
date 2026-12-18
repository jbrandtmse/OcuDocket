#!/usr/bin/env bash
# Tier 2: liveOff of GET /v1/humidity over HTTP, on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from ci/tier.sh).
# The real answer of the running product, signed in as sam with HTTP Basic, with step 1 on and the loaded KPI declarations applied
# (Test.BI.DeclaredKpis.Ready, as ci/tier2/step-one.test.sh does):
#   1. with the weather source recorded empty (^OcuDocket.Config("weatherSource") = "", the README's off switch) the answer is 200,
#      validates against getHumidity in contract/humidity.json, and data.liveOff is the JSON boolean true;
#   2. with a source recorded (an address that never resolves) the answer is 200, validates, and data.liveOff is the JSON boolean
#      false (not absent);
#   3. a control: the same body with liveOff turned into a text is refused by the contract, so the check of 1 and 2 can fail.
# The install's step list and weather source are put back as they were ($Data-aware), also on a failure. The script prints
# humidity_live_off_fails=<n> and exits non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-humidity-live-off.XXXXXX") || exit 1

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# session: the lines on stdin in an SC session of the stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r' | grep '^RES '; }

# Save the install's step list and weather source in a global of their own ($Data-aware); the exit puts them back. The global's
# top node marks a save that completed, and the exit puts back only under it, so a save that did not run changes nothing.
saved=0
cleanup() {
  local rc=$?
  if [ "$saved" = 1 ]; then
    session > /dev/null <<'LINES'
Do ##class(OcuDocket.Test.BI.DeclaredKpis).Unready()
Set done = +$Get(^OcuDocketTierLiveOff)
If done { If $Data(^OcuDocketTierLiveOff("steps"))#2 { Set ^OcuDocket.Config("steps") = ^OcuDocketTierLiveOff("steps") } Else { Kill ^OcuDocket.Config("steps") } }
If done { If $Data(^OcuDocketTierLiveOff("source"))#2 { Set ^OcuDocket.Config("weatherSource") = ^OcuDocketTierLiveOff("source") } Else { Kill ^OcuDocket.Config("weatherSource") } }
If done Kill ^OcuDocketTierLiveOff
LINES
  fi
  exit "$rc"
}
trap cleanup EXIT

saved=1
session > /dev/null <<'LINES'
Kill ^OcuDocketTierLiveOff
If $Data(^OcuDocket.Config("steps"))#2 Set ^OcuDocketTierLiveOff("steps") = ^OcuDocket.Config("steps")
If $Data(^OcuDocket.Config("weatherSource"))#2 Set ^OcuDocketTierLiveOff("source") = ^OcuDocket.Config("weatherSource")
Set ^OcuDocketTierLiveOff = 1
Set ^OcuDocket.Config("steps") = "0 1"
LINES
ready=$(session <<'LINES' | sed -n 's/^RES ready //p'
Set sc = ##class(OcuDocket.Test.BI.DeclaredKpis).Ready()
Write !,"RES ready ",$Select(sc: "ok", 1: $SYSTEM.Status.GetErrorText(sc))
LINES
)
if [ "$ready" = ok ]; then pass "step 1 is on and the loaded KPI declarations are applied"; else
  fail "the instance was not brought to the state of a step 1 install: $ready"
  echo "humidity_live_off_fails=$fails"
  exit 1
fi

# liveoff_of <file>: the JSON type and value of data.liveOff, as <type>=<value>, "absent" when there is none.
liveoff_of() { python3 -I -c '
import json, sys
try:
    data = json.load(open(sys.argv[1]))["data"]
except (OSError, ValueError, KeyError, TypeError):
    print("unreadable")
    sys.exit(0)
if "liveOff" not in data:
    print("absent")
else:
    value = data["liveOff"]
    print(type(value).__name__ + "=" + str(value))
' "$1"; }

# check <label> <expected>: GET /v1/humidity with the recorded source as set, validate it, read liveOff.
check() {
  local label=$1 expected=$2 code out="" got
  code=$(curl -s -m 20 -o "$scratch/$label.json" -w '%{http_code}' -u sam:ocudocket "$url/v1/humidity" 2> /dev/null)
  if [ "$code" = 200 ] && out=$(python3 -I "$root/ci/contract.py" validate contract/humidity.json getHumidity 200 "$scratch/$label.json" "$root" 2>&1); then
    pass "$label: GET /v1/humidity answers 200 and the body validates against getHumidity"
  else
    fail "$label: GET /v1/humidity answered $code with a body that does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ') $(head -c 120 "$scratch/$label.json")"
  fi
  got=$(liveoff_of "$scratch/$label.json")
  if [ "$got" = "$expected" ]; then pass "$label: data.liveOff is $expected"; else fail "$label: data.liveOff is $got, expected $expected"; fi
}

# 1. The off switch: the source recorded empty.
session > /dev/null <<'LINES'
Set ^OcuDocket.Config("weatherSource") = ""
LINES
check source-empty bool=True

# 2. A source recorded.
session > /dev/null <<'LINES'
Set ^OcuDocket.Config("weatherSource") = "https://weather-source.invalid"
LINES
check source-set bool=False

# 3. The control: liveOff as a text is refused.
python3 -I -c '
import json, sys
value = json.load(open(sys.argv[1]))
value["data"]["liveOff"] = "yes"
print(json.dumps(value))
' "$scratch/source-set.json" > "$scratch/control.json"
out=$(python3 -I "$root/ci/contract.py" validate contract/humidity.json getHumidity 200 "$scratch/control.json" "$root" 2>&1)
if [ $? -eq 1 ] && printf '%s\n' "$out" | grep '^FAIL ' | grep -qF 'liveOff'; then
  pass "control: a liveOff that is a text is refused"
else
  fail "control: a liveOff that is a text was not refused: $out"
fi

echo "humidity_live_off_fails=$fails"
[ "$fails" -eq 0 ]
