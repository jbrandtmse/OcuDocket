#!/usr/bin/env bash
# Tier 3: the change of the minimum days over HTTP, as Sam's screen presses it, on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and
# OCD_TIER_ROOT from ci/tier.sh). One session first stages the stack (OcuDocket.Test.Tier3.Flow.MinimumDaysFlowTest.Stage): it saves
# the install's record, state and minimum days and whether the reconciler ran, loads the test decision kind zz-test-decision and the
# test job kind zz-test-job with their issue KPIs, writes the decision and the job of the subjects all and zz-days1, plants both
# plug-ins (the money figures of a zz-days1 subject rise by 100.00 for each day the minimum days are under 21) and restarts the change
# item, and has the product raise an issue and run an analysis for each until all four are listed. A trap puts everything back
# (Unstage), also on a failure. Then, signed in as sam over HTTP Basic with the header X-OcuDocket-Channel: screen:
#   1. the follower decision zz-days1 and the follower job zz-days1 are read over HTTP before the change (and validated against
#      getDecision and getStrip), and PUT /v1/settings/minimum-days from 21 to 14 answers 200 applied and validates against
#      changeMinimumDays;
#   2. the same two are read again right after it: both reads carry the answer's state version, and their amounts are 700.00 higher
#      (7 days under 21): the one recompute of the change moved the figures of every open decision and job (U-126, Story 10.7 AC 1);
#   3. PUT from 14 back to 21 answers 200 applied, and the two reads carry its state version and their amounts are as they were.
# It prints minimum_days_stage_seconds= (the time of Stage) and minimum_days_fails=<n>, and exits non-zero when n > 0. When Unstage
# does not answer ok (ClearDecision gave up: an issue still being analyzed, the issues unreadable or reconciles left unprocessed; or
# no answer at all), the trap also prints a FAIL line and minimum_days_cleanup_fails=1, and the exit code is non-zero although
# minimum_days_fails may be 0. Before the stage the script restores the stack when an earlier test left the recorded storm warning
# withdrawn, failed or settled (ci/tier3/recorded-fresh.sh), and says so on its first PASS line. The scratch
# folder under ${TMPDIR:-/tmp} is left for the caller.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-minimum-days.XXXXXX") || exit 1
flow=OcuDocket.Test.Tier3.Flow.MinimumDaysFlowTest
decision=zz-test-decision__zz-days1
job=zz-test-job__zz-days1

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# session: the lines on stdin in an SC session of the stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$stack_name" SC | LC_ALL=C tr -d '\r' | LC_ALL=C grep '^RES '; }

# unstage_cleanup <label> <prefix>: the trap's check of the Unstage status, shared by the scripts that stage the stack.
. "$root/ci/tier3/unstage.sh"

staged=0
cleanup() {
  local rc=$?
  if [ "$staged" = 1 ]; then
    unstage_cleanup "minimum days" minimum_days || { [ "$rc" = 0 ] && rc=1; }
  fi
  exit "$rc"
}
trap cleanup EXIT

# 0: the stack must not start from a dead recorded storm warning (DW-484): recorded_fresh restores the stack when an earlier test left
# the warning withdrawn, failed or settled, and does nothing when it is listed.
# shellcheck source=ci/tier3/recorded-fresh.sh
. "$root/ci/tier3/recorded-fresh.sh"
if fresh=$(recorded_fresh "$stack_name" "$url" "$scratch"); then pass "minimum days: $fresh"; else
  fail "minimum days: the stack was not made fresh: $fresh"
  echo "minimum_days_fails=$fails"
  exit 1
fi

# 0: the stage.
staged=1
t0=$SECONDS
result=$(session <<LINES | sed -n 's/^RES staged //p'
Set sc = ##class($flow).Stage()
Write !,"RES staged ",\$Select(sc: "ok", 1: \$System.Status.GetErrorText(sc))
LINES
)
echo "minimum_days_stage_seconds=$((SECONDS - t0))"
if [ "$result" = ok ]; then pass "minimum days: the decision and the job of the subject zz-days1 wait on their tasks and are listed"; else
  fail "minimum days: the stack was not staged: $result"
  echo "minimum_days_fails=$fails"
  exit 1
fi

# get <path> <file>: GET as sam on the screen channel; prints the HTTP status.
get() { curl -s -m 30 -o "$2" -w '%{http_code}' -u sam:ocudocket -H 'X-OcuDocket-Channel: screen' "$url$1" 2> /dev/null; }

# put <old> <new> <file>: the change as sam on the screen channel; prints <http status>|<seconds>.
put() { curl -s -m 70 -o "$3" -w '%{http_code}|%{time_total}' -u sam:ocudocket -X PUT -H 'Content-Type: application/json' -H 'X-OcuDocket-Channel: screen' -d "{\"oldValue\":$1,\"newValue\":$2}" "$url/v1/settings/minimum-days" 2> /dev/null; }

# followers <prefix>: reads the follower decision and the strip into <prefix>-decision.json and <prefix>-strip.json, and prints
# "<decision money at risk> <job amount> <decision state version> <strip state version>" ("-" for what cannot be read).
followers() {
  get "/v1/decisions/$decision" "$scratch/$1-decision.json" > /dev/null
  get "/v1/strip" "$scratch/$1-strip.json" > /dev/null
  python3 -I - "$scratch/$1-decision.json" "$scratch/$1-strip.json" "$job" <<'PY' 2> /dev/null || echo "- - - -"
import json
import sys

decision = json.load(open(sys.argv[1]))
strip = json.load(open(sys.argv[2]))
jobs = [job for job in strip["data"]["jobs"] if job["uid"] == sys.argv[3]]
print(decision["data"]["moneyAtRisk"]["value"], jobs[0]["amount"]["value"], decision["stateVersion"], strip["stateVersion"])
PY
}

# validate_reads <prefix> <label>: the two reads validate against getDecision and getStrip.
validate_reads() {
  local prefix=$1 label=$2 operation out
  for operation in "decisions.json getDecision $prefix-decision" "strip.json getStrip $prefix-strip"; do
    set -- $operation
    if out=$(python3 -I "$root/ci/contract.py" validate "contract/$1" "$2" 200 "$scratch/$3.json" "$root" 2>&1); then pass "minimum days: the read of the follower $label validates against $2"; else fail "minimum days: the read $label does not validate against $2: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi
  done
}

# difference <before> <after> <want>: succeeds when after - before is want, by Decimal.
difference() { python3 -I -c 'import sys; from decimal import Decimal; sys.exit(0 if Decimal(sys.argv[2]) - Decimal(sys.argv[1]) == Decimal(sys.argv[3]) else 1)' "$1" "$2" "$3" 2> /dev/null; }

# change <old> <new> <label> <want>: presses the change, reads the followers right after it and checks the answer, the state
# version both reads carry and the difference of both amounts from the reads before the first change (want, in dollars).
change() {
  local old=$1 new=$2 label=$3 want=$4 answer code sent after
  answer=$(put "$old" "$new" "$scratch/$label.json")
  code=${answer%%|*}
  echo "minimum_days_press_seconds=${answer##*|}"
  if [ "$code" = 200 ] && [ "$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["data"]["outcome"])' "$scratch/$label.json" 2> /dev/null)" = applied ]; then pass "minimum days: the change from $old to $new answers 200 applied"; else fail "minimum days: the change from $old to $new answered $code with $(head -c 300 "$scratch/$label.json")"; fi
  if out=$(python3 -I "$root/ci/contract.py" validate contract/settings.json changeMinimumDays 200 "$scratch/$label.json" "$root" 2>&1); then pass "minimum days: the answer validates against changeMinimumDays"; else fail "minimum days: the answer does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi
  after=$(followers "$label-after")
  sent=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["data"]["stateVersion"])' "$scratch/$label.json" 2> /dev/null || echo "?")
  validate_reads "$label-after" "after the change to $new"
  set -- $after
  if [ "$3" = "$sent" ] && [ "$4" = "$sent" ]; then pass "minimum days: both reads carry the state version of the answer ($sent)"; else fail "minimum days: the reads carry $3 and $4, the answer $sent"; fi
  if difference "$before_decision" "$1" "$want" && difference "$before_job" "$2" "$want"; then pass "minimum days: the follower decision and job read $want more than before ($before_decision to $1, $before_job to $2)"; else fail "minimum days: the follower figures were $before_decision and $before_job, and are $1 and $2 after the change to $new: $(session <<LINES | sed -n 's/^RES //p'
Do ##class($flow).Followers()
LINES
)"; fi
}

before=$(followers before)
validate_reads before "before the change"
set -- $before
before_decision=$1 before_job=$2

# 1 and 2: 21 to 14, 700.00 more.
change 21 14 to14 700
# 3: 14 back to 21, as they were.
change 14 21 to21 0

echo "minimum_days_fails=$fails"
[ "$fails" -eq 0 ]
