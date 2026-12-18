#!/usr/bin/env bash
# Tier 3: the web jobs that answered a request before a test stage still answer 200 after the stage and after its unstage, on the
# tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from ci/tier.sh). A test stage plants plug-in files into the
# instance's Python package, and the Bridge refuses every Python call in a process that loaded other files (AD-1: a changed
# package runs only in new processes). A web job that called Python before the plant, or while the files were planted, answered
# GET /v1/decisions with 500 until the test code ended the idle web jobs (BridgeTest.WriteFile and RemoveFile, DW-503).
# The decision list is served only with step 2a on, and a default install has only step 0, so the script switches the steps 1 and 2a
# on first (the install's record, as CandidateKpiFixture.Attach does) and puts the recorded steps back at the end. Signed in as sam
# over HTTP Basic with the header X-OcuDocket-Channel: screen:
#   0. (precondition) 6 GETs of /v1/decisions one after the other, then 18 at the same moment, all answer 200, so that many web
#      jobs hold the Python packages as they were installed;
#   1. one session stages the stack (OcuDocket.Test.Tier3.Flow.ApproveFlowTest.Stage with 1 decision), with a trap that unstages it
#      on any exit; then 9 GETs one after the other and 18 at the same moment all answer 200 (web_jobs_after_stage=<ok>/<n>);
#   2. the session unstages (ApproveFlowTest.Unstage, whose status must be OK) and reads that the two plug-in files
#      (CandidateKpiFixture's DecisionFile and JobFile) are gone, else the trap unstages again at exit and, when that returns an
#      error too, prints FAIL and web_jobs_cleanup_fails=1 and makes the exit non-zero; then 9 GETs one after the other and 18 at
#      the same moment all answer 200 (web_jobs_after_unstage=<ok>/<n>).
# It prints web_jobs_stage_seconds= (the time of Stage), web_jobs_after_stage=<ok>/<n>, web_jobs_after_unstage=<ok>/<n>,
# web_jobs_seconds= (the whole script) and web_jobs_fails=<n>, and web_jobs_cleanup_fails=1 when the trap's Unstage returns an
# error; it exits non-zero when n > 0 or the cleanup failed. The scratch folder under ${TMPDIR:-/tmp} is left for the caller.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-web-jobs.XXXXXX") || exit 1
flow=OcuDocket.Test.Tier3.Flow.ApproveFlowTest
fixture=OcuDocket.Test.Product.CandidateKpiFixture
started=$SECONDS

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
steps_changed=0
original_steps=
cleanup() {
  local rc=$?
  if [ "$staged" = 1 ]; then
    unstage_cleanup "web jobs" web_jobs || { [ "$rc" = 0 ] && rc=1; }
  fi
  if [ "$steps_changed" = 1 ]; then
    session > /dev/null <<LINES
If "$original_steps" = "" { Kill ^OcuDocket.Config("steps") } Else { Set ^OcuDocket.Config("steps") = "$original_steps" }
Write !,"RES steps put back"
LINES
  fi
  exit "$rc"
}
trap cleanup EXIT

# get_status: the HTTP status of GET /v1/decisions as sam on the screen channel.
get_status() { curl -s -m 30 -o /dev/null -w '%{http_code}' -u sam:ocudocket -H 'X-OcuDocket-Channel: screen' "$url/v1/decisions" 2> /dev/null; }

# burst <label> <sequential> <parallel>: that many GETs one after the other, then that many at the same moment; prints "<ok> <n>".
burst() {
  local label=$1 sequential=$2 parallel=$3 ok=0 n=0 i code
  for i in $(seq 1 "$sequential"); do
    code=$(get_status)
    n=$((n + 1))
    if [ "$code" = 200 ]; then ok=$((ok + 1)); else echo "web_jobs_answer $label sequential $i $code"; fi
  done
  for i in $(seq 1 "$parallel"); do
    get_status > "$scratch/$label-$i.status" &
  done
  wait
  for i in $(seq 1 "$parallel"); do
    code=$(cat "$scratch/$label-$i.status")
    n=$((n + 1))
    if [ "$code" = 200 ]; then ok=$((ok + 1)); else echo "web_jobs_answer $label parallel $i ${code:-none}"; fi
  done
  echo "$ok $n"
}

# 0: the steps on, then the precondition.
steps_line=$(session <<'LINES' | grep '^RES steps='
Write !,"RES steps=",$Get(^OcuDocket.Config("steps"))
Set ^OcuDocket.Config("steps") = "0 1 2a"
LINES
)
case "$steps_line" in
  "RES steps="*)
    original_steps=${steps_line#RES steps=}
    steps_changed=1
    ;;
  *)
    fail "web jobs: the recorded steps could not be read"
    echo "web_jobs_fails=$fails"
    exit 1
    ;;
esac
out=$(burst before 6 18)
printf '%s\n' "$out" | grep '^web_jobs_answer '
set -- $(printf '%s\n' "$out" | tail -n 1)
if [ "$1" = "$2" ]; then pass "web jobs: all $2 GETs before the stage answer 200"; else
  fail "web jobs: precondition: only $1 of $2 GETs before the stage answered 200"
  echo "web_jobs_seconds=$((SECONDS - started))"
  echo "web_jobs_fails=$fails"
  exit 1
fi

# 1: the stage.
staged=1
t0=$SECONDS
result=$(session <<LINES | sed -n 's/^RES staged //p'
Set sc = ##class($flow).Stage(1)
Write !,"RES staged ",\$Select(sc: "ok", 1: \$System.Status.GetErrorText(sc))
LINES
)
echo "web_jobs_stage_seconds=$((SECONDS - t0))"
if [ "$result" = ok ]; then pass "web jobs: the stack is staged"; else
  fail "web jobs: the stack was not staged: $result"
  echo "web_jobs_seconds=$((SECONDS - started))"
  echo "web_jobs_fails=$fails"
  exit 1
fi
out=$(burst staged 9 18)
printf '%s\n' "$out" | grep '^web_jobs_answer '
set -- $(printf '%s\n' "$out" | tail -n 1)
echo "web_jobs_after_stage=$1/$2"
if [ "$1" = "$2" ]; then pass "web jobs: all $2 GETs after the stage answer 200"; else fail "web jobs: only $1 of $2 GETs after the stage answered 200"; fi

# 2: the unstage (its status is the fixture's Unplant: the plug-in files and the web jobs' recycle), then a read that both plug-in
# files are gone. The line is ok only when the status is OK and no file is left.
result=$(session <<LINES | sed -n 's/^RES unstaged //p'
Set sc = ##class($flow).Unstage()
Set left = "" For file = \$Parameter("$fixture", "DecisionFile"), \$Parameter("$fixture", "JobFile") { If ##class(%File).Exists(##class(OcuDocket.Test.Rules.BridgeTest).PackagePath(file)) Set left = left _ " " _ file }
Set text = "" If \$System.Status.IsError(sc) Set text = \$System.Status.GetErrorText(sc)
If \$Length(left) Set text = text _ \$Select(text = "": "", 1: "; ") _ "with plug-in files left:" _ left
Write !,"RES unstaged ",\$Select(text = "": "ok", 1: text)
LINES
)
if [ "$result" = ok ]; then staged=0; else fail "web jobs: the stack was not unstaged: ${result:-no answer}"; fi
out=$(burst unstaged 9 18)
printf '%s\n' "$out" | grep '^web_jobs_answer '
set -- $(printf '%s\n' "$out" | tail -n 1)
echo "web_jobs_after_unstage=$1/$2"
if [ "$1" = "$2" ]; then pass "web jobs: all $2 GETs after the unstage answer 200"; else fail "web jobs: only $1 of $2 GETs after the unstage answered 200"; fi

echo "web_jobs_seconds=$((SECONDS - started))"
echo "web_jobs_fails=$fails"
[ "$fails" -eq 0 ]
