#!/usr/bin/env bash
# Tier 3: Confirm over HTTP, as Sam's screen presses it, on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from
# ci/tier.sh). One session first stages the stack (OcuDocket.Test.Tier3.Flow.ConfirmFlowTest.Stage): it saves the install's record
# and whether the reconciler ran, loads the test job zz-test-job with its issue KPI, makes the lines of its plan, plants the job's
# plug-in (and the test decision's) and restarts the change item, writes the test job and, to follow the lines the Confirm deletes,
# the test decisions all and zz-follow1 and the test job zz-follow1 (the two zz-follow1 amounts rise by 1000.00 for each of the lines
# zz-test-pol-1, zz-test-lot-1 and zz-test-lot-2 that is there), and has the product raise an issue and run an analysis for each
# until they are listed, and then settles the candidates (ReconcileTest.SettleCandidates: a recompute, then reconciles until no open
# record waits to be listed), so that check 1's Confirm is the only change check 3 reads across. A trap puts everything back
# (Unstage), also on a failure; an Unstage whose status is an error (its plug-in removal or the web jobs' recycle) prints
# confirm_cleanup_fails=1 and makes the exit non-zero. Then, signed in as sam over HTTP Basic with the header
# X-OcuDocket-Channel: screen:
#   1. one Confirm of the job (the plan deletes two lines and leaves one out) answers 200, and the body validates against the
#      contract's confirmJob (PressAnswer); the outcome is applied, its entry is on the channel screen and names no decision, and the
#      job reads confirmed with its issue not closed at that moment (before the reconcile the Confirm queued has run; that the issue
#      stays open after it is ConfirmFlowTest's (a));
#   2. a second Confirm of the same job answers 409 with the code not-open, and no second entry is written;
#   3. (made right after check 1's applied Confirm) the follower decision zz-follow1 and the follower job zz-follow1, read over HTTP
#      as sam just before and just after that Confirm and validated against the contract (getDecision, getStrip), carry the state
#      version of the Confirm's answer, and their amounts are 2000.00 less (two lines fewer) than before: the Confirm's one
#      recompute moved the figures of every other open decision and job (Story 10.7 AC 1).
# It prints confirm_stage_seconds= (the time of Stage), confirm_seconds= (the time of the one Confirm, from the press to the answer)
# and confirm_fails=<n>, and exits non-zero when n > 0. The scratch folder under ${TMPDIR:-/tmp} is left for the caller.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-confirm.XXXXXX") || exit 1
flow=OcuDocket.Test.Tier3.Flow.ConfirmFlowTest
uid=zz-test-job__all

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
    unstage_cleanup "confirm" confirm || { [ "$rc" = 0 ] && rc=1; }
  fi
  exit "$rc"
}
trap cleanup EXIT

# 0: the stage.
staged=1
t0=$SECONDS
result=$(session <<LINES | sed -n 's/^RES staged //p'
Set sc = ##class($flow).Stage(1)
Write !,"RES staged ",\$Select(sc: "ok", 1: \$System.Status.GetErrorText(sc))
LINES
)
echo "confirm_stage_seconds=$((SECONDS - t0))"
if [ "$result" = ok ]; then pass "confirm: the job and the followers are listed"; else
  fail "confirm: the stack was not staged: $result"
  echo "confirm_fails=$fails"
  exit 1
fi

# press <amount JSON> <file>: Confirm of the job over HTTP as sam on the screen channel; prints <http status>|<seconds>.
press() {
  local body
  body=$(printf '{"amountShown":%s}' "$1")
  curl -s -m 70 -o "$2" -w '%{http_code}|%{time_total}' -u sam:ocudocket -X POST -H 'Content-Type: application/json' -H 'X-OcuDocket-Channel: screen' -d "$body" "$url/v1/strip/$uid/confirm" 2> /dev/null
}

# outcome <file>: the outcome of a PressAnswer envelope, or the code of an error.
outcome() { python3 -I -c 'import json, sys; d = json.load(open(sys.argv[1])); print(d["data"]["outcome"] if "data" in d else d.get("code", "?"))' "$1" 2> /dev/null || echo "?"; }

# facts: the line "<uid> <state> <issue status> <entries> <channel/result>" of the job.
facts() {
  session <<LINES | sed -n 's/^RES //p'
Do ##class($flow).Facts()
LINES
}

# confirmed: waits up to 40 seconds for the job to read confirmed, with an issue that does not read closed and one done entry on
# the screen channel.
confirmed() {
  local tries line
  for tries in $(seq 1 20); do
    line=$(facts)
    case "$line" in
      *" confirmed closed "*) ;;
      *" confirmed "*" 1 screen/done") return 0 ;;
    esac
    sleep 2
  done
  return 1
}

# get <path> <file>: GET as sam on the screen channel; prints the HTTP status.
get() { curl -s -m 30 -o "$2" -w '%{http_code}' -u sam:ocudocket -H 'X-OcuDocket-Channel: screen' "$url$1" 2> /dev/null; }

# followers <prefix>: reads the follower decision and the strip into <prefix>-decision.json and <prefix>-strip.json, and prints
# "<decision money at risk> <job amount> <decision state version> <strip state version>" ("-" for what cannot be read).
followers() {
  get "/v1/decisions/zz-test-decision__zz-follow1" "$scratch/$1-decision.json" > /dev/null
  get "/v1/strip" "$scratch/$1-strip.json" > /dev/null
  python3 -I - "$scratch/$1-decision.json" "$scratch/$1-strip.json" zz-test-job__zz-follow1 <<'PY' 2> /dev/null || echo "- - - -"
import json
import sys

decision = json.load(open(sys.argv[1]))
strip = json.load(open(sys.argv[2]))
jobs = [job for job in strip["data"]["jobs"] if job["uid"] == sys.argv[3]]
print(decision["data"]["moneyAtRisk"]["value"], jobs[0]["amount"]["value"], decision["stateVersion"], strip["stateVersion"])
PY
}

# 1: one Confirm, validated against the contract.
before=$(followers before)
answer=$(press '"19302.50"' "$scratch/one.json")
code=${answer%%|*}
echo "confirm_seconds=${answer##*|}"
if [ "$code" = 200 ] && [ "$(outcome "$scratch/one.json")" = applied ]; then pass "confirm: the Confirm of the job answers 200 applied"; else fail "confirm: the Confirm answered $code with $(head -c 300 "$scratch/one.json")"; fi
if out=$(python3 -I "$root/ci/contract.py" validate contract/strip.json confirmJob 200 "$scratch/one.json" "$root" 2>&1); then pass "confirm: the answer validates against confirmJob"; else fail "confirm: the answer does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi

# 3: the followers, read right after the applied Confirm: the answer's state version and 2000.00 less (two lines fewer).
after=$(followers after)
sent=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["data"]["stateVersion"])' "$scratch/one.json" 2> /dev/null || echo "?")
for operation in "decisions.json getDecision after-decision" "strip.json getStrip after-strip"; do
  set -- $operation
  if out=$(python3 -I "$root/ci/contract.py" validate "contract/$1" "$2" 200 "$scratch/$3.json" "$root" 2>&1); then pass "confirm: the read of the follower after the Confirm validates against $2"; else fail "confirm: the read after the Confirm does not validate against $2: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi
done
set -- $before
before_decision=$1 before_job=$2
set -- $after
if [ "$3" = "$sent" ] && [ "$4" = "$sent" ]; then pass "confirm: both reads carry the state version of the Confirm's answer ($sent)"; else fail "confirm: the reads carry $3 and $4, the answer $sent"; fi
if python3 -I -c 'import sys; from decimal import Decimal; sys.exit(0 if Decimal(sys.argv[1]) - Decimal(sys.argv[3]) == 2000 and Decimal(sys.argv[2]) - Decimal(sys.argv[4]) == 2000 else 1)' "$before_decision" "$before_job" "$1" "$2" 2> /dev/null; then pass "confirm: the follower decision and job read 2000.00 less after the Confirm ($before_decision to $1, $before_job to $2)"; else fail "confirm: the follower figures were $before_decision and $before_job, and are $1 and $2 after the Confirm"; fi

if confirmed; then pass "confirm: the job is confirmed, its issue is not closed yet and its entry is on the channel screen"; else fail "confirm: the job did not read confirmed: $(facts)"; fi

# 2: a second Confirm is refused and logs nothing.
answer=$(press '"19302.50"' "$scratch/two.json")
code=${answer%%|*}
if [ "$code" = 409 ] && [ "$(outcome "$scratch/two.json")" = not-open ]; then pass "confirm: a second Confirm answers 409 not-open"; else fail "confirm: the second Confirm answered $code with $(head -c 300 "$scratch/two.json")"; fi
case "$(facts)" in
  *" confirmed "*" 1 screen/done") pass "confirm: and no second entry was written" ;;
  *) fail "confirm: the entries after the second Confirm: $(facts)" ;;
esac

echo "confirm_fails=$fails"
[ "$fails" -eq 0 ]
