#!/usr/bin/env bash
# Tier 3: Approve over HTTP, as Sam's screen presses it, on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from
# ci/tier.sh). One session first stages the stack (OcuDocket.Test.Tier3.Flow.ApproveFlowTest.Stage): it saves the install's record
# and whether the reconciler ran, loads the test decision kind zz-test-decision with its issue KPI, plants the kind's plug-in and
# restarts the change item, writes 16 test decisions and, to follow the rows the first Approve changes, a decision zz-follow1 and
# the test job's records all and zz-follow1 (the two zz-follow1 amounts rise by 1000.00 for each of the lines zz-test-pol-1, zz-test-lot-1 and
# zz-test-lot-2 that is there), and has the product raise an issue and run an analysis for each until all of them wait on their
# tasks (the jobs, until their analyses end) and are listed, and then settles the candidates (ReconcileTest.SettleCandidates: a
# recompute, then reconciles until no open record waits to be listed), so that check 1's Approve is the only change check 4 reads
# across. A trap puts everything back (Unstage), also on a failure; when Unstage returns an error, the trap prints FAIL, prints
# approve_cleanup_fails=1 and makes the exit non-zero. Then, signed in as sam over HTTP
# Basic with the header X-OcuDocket-Channel: screen:
#   1. one Approve of the option cancel (the plan sets an order, creates a line and deletes a line) answers 200, and the body
#      validates against the contract's approveDecision (PressAnswer); the outcome is applied, its entry is on the channel screen,
#      the decision is settled and its issue reads closed;
#   2. ten Approves of the option half on ten more decisions, one after the other, each timed from the press to the answer
#      (approve_seconds=<s> for each), all applied; at least 9 of the 10 answer within 10 seconds;
#   3. three Approves of the option half on decisions 12 to 14 started at the same moment, at second 58.5 of a minute (the
#      script waits for it, at most 60 s, and prints approve_three_second=<the second it read>), so that the product's minute task
#      at :00 closes an issue before its report, as it did on a hosted run: all three are applied, there are three entries on
#      the channel screen, three decisions are settled and three issues read closed (concurrent_presses=3);
#   4. (made right after check 1's applied Approve) the follower decision zz-follow1 and the follower job zz-follow1, read over HTTP
#      as sam just before and just after that Approve and validated against the contract (getDecision, getStrip), carry the state
#      version of the Approve's answer, and their amounts are 1000.00 less (one line fewer) than before: the Approve's one
#      recompute moved the figures of every other open decision and job (Story 10.7 AC 1);
#   5. (after check 3, once the reconciles the earlier Approves queued have run) a reconcile that holds the change item for its
#      budget plus a product call's timeout (35 s) is queued, and one Approve of the option half on the 15th decision is pressed
#      at once: it answers 200 applied after 30 to 50 s (it queued behind that reconcile, and the press deadline is 50 s), its wait
#      for the issue to leave the workflow ended with the status (no warning that the issue still read workflow when its wait
#      was cut), the analysis item's queue holds no Outcome message when the slow reconcile is queued (an Outcome there is the change
#      item's answer to a report that is still waiting for its issue to read triggered), and the decision is settled with its issue closed
#      and its entry on the channel screen;
#   6. (after check 5, DW-757) two slow reconciles are queued and one Approve of the option half on the 16th decision is pressed:
#      it answers 503 no-outcome (its command waits behind both reconciles, so the area's deadline comes first), and the Approve
#      that was queued runs when the reconciles end and applies it: the decision is settled with its issue closed and its entry on
#      the channel screen, which the script waits for, and its press record reads applied. It prints approve_late_queue= (the
#      queues, as for check 5), approve_late_seconds= (the time of the 503) and approve_late_timeline <line> (Timeline of that
#      press, as for check 5). It ends by counting the reports of the analysis item since check 3's mark, taken before its wait
#      for second 58.5 (ApproveFlowTest.MarkLog and Reports), and fails when one of them waited its whole wait for the status
#      workflow action triggered.
# It prints approve_stage_seconds= (the time of Stage), approve_one_seconds= (check 1), approve_seconds= for each Approve of
# check 2, concurrent_presses= (check 3),
# approve_queued_seconds= (check 5), approve_lost_reports=<n> (after check 5: the reports of the analysis item since check 3's
# mark that ended on a status other than workflow, because the product's minute task or the reconcile closed the issue before
# the report; printed, never a failure; check 6's own report is not counted), approve_late_seconds= (check 6) and
# approve_fails=<n>, and exits non-zero when n > 0 or when the trap's Unstage returns an
# error (approve_cleanup_fails=1, which can follow approve_fails=0). It also prints, to place a late answer:
#   - approve_slow_timeline <n> <line> (check 2, for each Approve of over 10 seconds, after the ten settled): the message
#     headers to and from the change item and the analysis item around that press, as ApproveFlowTest.Timeline writes them
#     (line <created> <changed> <source>-><target> <class> s<status>, seconds after the press's first command, which is the
#     lookup of the account's full name; <changed> is the message's last status change, its completion when s9), and task
#     <start> <finish> for each run of the product's minute task in the window (whole seconds of the task history, so up to a
#     second before the real time), and event <offset> <Analysis|Changes> <error|warning> <session> <text> for each error and
#     warning that the two items wrote to the event log in the window (oldest first, up to 100; the session is - when it has none,
#     and the text is cut at 200 characters);
#   - approve_queued_queue=<item> <n> <classes>; ... (check 5): what the change item's and the analysis item's queues held once
#     the slow reconcile was queued (<class>:<status> of each message that is created, queued or delivered);
#   - approve_queued_approve_start_seconds=, approve_queued_before_wait_seconds=, approve_queued_left_workflow_seconds=,
#     approve_queued_after_wait_seconds= and approve_queued_outcome_seconds= (check 5), from a watcher that polls every 0.1 second
#     in a session of its own (ApproveFlowTest.Watch). Times are seconds after the press's first command. "Before the wait" is
#     from the Approve's start to the candidate reading settled; "after the wait" is from the issue leaving the workflow to the
#     outcome on the press record. The watcher's zero is the poll that first saw the press record, so its times run up to a
#     quarter second under those of the timeline lines. A missing event is -. Check 5's "not cut" check reads the press record when the
#     answer has come, before the watcher ends, and it fails when the Approve had not ended by then;
#   - approve_queued_watch <event> <seconds> [<detail>] (the watcher's own lines), approve_queued_timeline <line> and
#     approve_minute_task <start> <finish> (check 5, as the lines of check 2). They are printed whether check 5 passes or fails.
# The scratch folder under ${TMPDIR:-/tmp} is left for the caller.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-approve.XXXXXX") || exit 1
flow=OcuDocket.Test.Tier3.Flow.ApproveFlowTest
kind=zz-test-decision
count=16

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
    unstage_cleanup "approve" approve || { [ "$rc" = 0 ] && rc=1; }
  fi
  exit "$rc"
}
trap cleanup EXIT

job_follow=zz-test-job__zz-follow1

# uid <n>: the uid of the decision number n of the stage, or of the follower decision for follow.
uid() {
  if [ "$1" = follow ]; then echo "${kind}__zz-follow1"; elif [ "$1" = 1 ]; then echo "${kind}__all"; else printf '%s__zz-t%02d\n' "$kind" "$1"; fi
}

# 0: the stage.
staged=1
t0=$SECONDS
result=$(session <<LINES | sed -n 's/^RES staged //p'
Set sc = ##class($flow).Stage($count, 1)
Write !,"RES staged ",\$Select(sc: "ok", 1: \$System.Status.GetErrorText(sc))
LINES
)
echo "approve_stage_seconds=$((SECONDS - t0))"
if [ "$result" = ok ]; then pass "approve: $count decisions and the followers wait on their tasks and are listed"; else
  fail "approve: the stack was not staged: $result"
  echo "approve_fails=$fails"
  exit 1
fi

# press <n> <option> <amount JSON> <file>: Approve of the decision number n over HTTP as sam on the screen channel; prints
# <http status>|<seconds>.
press() {
  local body
  body=$(printf '{"optionId":"%s","amountShown":%s}' "$2" "$3")
  curl -s -m 70 -o "$4" -w '%{http_code}|%{time_total}' -u sam:ocudocket -X POST -H 'Content-Type: application/json' -H 'X-OcuDocket-Channel: screen' -d "$body" "$url/v1/decisions/$(uid "$1")/approve" 2> /dev/null
}

# outcome <file>: the outcome of a PressAnswer envelope, or the code of an error.
outcome() { python3 -I -c 'import json, sys; d = json.load(open(sys.argv[1])); print(d["data"]["outcome"] if "data" in d else d.get("code", "?"))' "$1" 2> /dev/null || echo "?"; }

# facts <n>...: the lines "<uid> <state> <issue status> <entries> <channel/result>" of the decisions.
facts() {
  local uids="" n
  for n in "$@"; do uids="$uids${uids:+,}$(uid "$n")"; done
  session <<LINES | sed -n 's/^RES //p'
Do ##class($flow).Facts("$uids")
LINES
}

# timeline <n>: the lines "RES line ...", "RES event ...", "RES task ..." and "RES error ..." of ApproveFlowTest.Timeline for the decision number n.
timeline() {
  session <<LINES
Do ##class($flow).Timeline("$(uid "$1")")
LINES
}

# timeline_text <line>: a line of Timeline without its RES prefix and without the word line (event, task and error lines keep their word).
timeline_text() { local text=${1#RES }; echo "${text#line }"; }

# watched <event>: the seconds of the event in the watcher's output, or - when it did not happen. The event left-workflow also
# counts when the watcher wrote it as left-workflow-unseen (the issue's first read already was another status).
watched() { awk -v event="$1" '$1 == "RES" && $2 == "watch" && ($3 == event || $3 == event "-unseen") { print $4; found = 1; exit } END { if (!found) print "-" }' "$scratch/watch.out"; }

# between <from> <to>: the seconds from one reading to the other, or - when either is missing.
between() { python3 -I -c 'import sys; a, b = sys.argv[1:3]; print("-" if "-" in (a, b) else "%.3f" % (float(b) - float(a)))' "$1" "$2"; }

# settled <n>...: waits up to 40 seconds for the decisions to read settled, closed and with one done entry on the screen channel:
# one result line for each decision asked about, and every line of that form (no output is not success).
settled() {
  local tries line bad seen
  for tries in $(seq 1 20); do
    bad=0
    seen=0
    while IFS= read -r line; do
      [ -n "$line" ] || continue
      seen=$((seen + 1))
      case "$line" in *" settled closed 1 screen/done") ;; *) bad=1 ;; esac
    done <<EOF
$(facts "$@")
EOF
    [ "$bad" = 0 ] && [ "$seen" = "$#" ] && return 0
    sleep 2
  done
  return 1
}

# get <path> <file>: GET as sam on the screen channel; prints the HTTP status.
get() { curl -s -m 30 -o "$2" -w '%{http_code}' -u sam:ocudocket -H 'X-OcuDocket-Channel: screen' "$url$1" 2> /dev/null; }

# followers <prefix>: reads the follower decision and the strip into <prefix>-decision.json and <prefix>-strip.json, and prints
# "<decision money at risk> <job amount> <decision state version> <strip state version>" ("-" for what cannot be read).
followers() {
  get "/v1/decisions/$(uid follow)" "$scratch/$1-decision.json" > /dev/null
  get "/v1/strip" "$scratch/$1-strip.json" > /dev/null
  python3 -I - "$scratch/$1-decision.json" "$scratch/$1-strip.json" "$job_follow" <<'PY' 2> /dev/null || echo "- - - -"
import json
import sys

decision = json.load(open(sys.argv[1]))
strip = json.load(open(sys.argv[2]))
jobs = [job for job in strip["data"]["jobs"] if job["uid"] == sys.argv[3]]
print(decision["data"]["moneyAtRisk"]["value"], jobs[0]["amount"]["value"], decision["stateVersion"], strip["stateVersion"])
PY
}

# 1: one Approve with a plan, validated against the contract.
before=$(followers before)
answer=$(press 1 cancel '"343457.50"' "$scratch/one.json")
code=${answer%%|*}
echo "approve_one_seconds=${answer##*|}"
if [ "$code" = 200 ] && [ "$(outcome "$scratch/one.json")" = applied ]; then pass "approve: the Approve of the option cancel answers 200 applied"; else fail "approve: the Approve of cancel answered $code with $(head -c 300 "$scratch/one.json")"; fi
if out=$(python3 -I "$root/ci/contract.py" validate contract/decisions.json approveDecision 200 "$scratch/one.json" "$root" 2>&1); then pass "approve: the answer validates against approveDecision"; else fail "approve: the answer does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi

# 4: the followers, read right after the applied Approve: the answer's state version and 1000.00 less (one line fewer).
after=$(followers after)
sent=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["data"]["stateVersion"])' "$scratch/one.json" 2> /dev/null || echo "?")
for operation in "decisions.json getDecision after-decision" "strip.json getStrip after-strip"; do
  set -- $operation
  if out=$(python3 -I "$root/ci/contract.py" validate "contract/$1" "$2" 200 "$scratch/$3.json" "$root" 2>&1); then pass "approve: the read of the follower after the Approve validates against $2"; else fail "approve: the read after the Approve does not validate against $2: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi
done
set -- $before
before_decision=$1 before_job=$2
set -- $after
if [ "$3" = "$sent" ] && [ "$4" = "$sent" ]; then pass "approve: both reads carry the state version of the Approve's answer ($sent)"; else fail "approve: the reads carry $3 and $4, the answer $sent"; fi
if python3 -I -c 'import sys; from decimal import Decimal; sys.exit(0 if Decimal(sys.argv[1]) - Decimal(sys.argv[3]) == 1000 and Decimal(sys.argv[2]) - Decimal(sys.argv[4]) == 1000 else 1)' "$before_decision" "$before_job" "$1" "$2" 2> /dev/null; then pass "approve: the follower decision and job read 1000.00 less after the Approve ($before_decision to $1, $before_job to $2)"; else fail "approve: the follower figures were $before_decision and $before_job, and are $1 and $2 after the Approve: $(session <<LINES | sed -n 's/^RES //p'
Do ##class($flow).Followers()
LINES
)"; fi

if settled 1; then pass "approve: the decision is settled, its issue is closed and its entry is on the channel screen"; else fail "approve: the first decision did not settle: $(facts 1)"; fi

# 2: ten Approves, one after the other, each timed.
within=0
applied=0
slow=""
for n in $(seq 2 11); do
  answer=$(press "$n" half '"9999.99"' "$scratch/ten-$n.json")
  seconds=${answer##*|}
  echo "approve_seconds=$seconds"
  if python3 -I -c 'import sys; sys.exit(0 if float(sys.argv[1]) > 10 else 1)' "$seconds"; then slow="$slow $n"; fi
  [ "${answer%%|*}" = 200 ] && [ "$(outcome "$scratch/ten-$n.json")" = applied ] && applied=$((applied + 1))
  if python3 -I -c 'import sys; sys.exit(0 if float(sys.argv[1]) <= 10 else 1)' "$seconds"; then within=$((within + 1)); fi
done
if [ "$applied" = 10 ]; then pass "approve: the ten Approves are applied"; else fail "approve: only $applied of the ten Approves were applied"; fi
if [ "$within" -ge 9 ]; then pass "approve: $within of the ten Approves answered within 10 seconds"; else fail "approve: only $within of the ten Approves answered within 10 seconds"; fi
if settled 2 3 4 5 6 7 8 9 10 11; then pass "approve: the ten decisions are settled, their issues closed, and one entry each is on the channel screen"; else fail "approve: the ten decisions did not all settle: $(facts 2 3 4 5 6 7 8 9 10 11 | tr '\n' ';')"; fi
# The timeline of each Approve of over 10 seconds, read after the ten settled so that no read moves the presses.
for n in $slow; do
  timeline "$n" | while IFS= read -r line; do echo "approve_slow_timeline $n $(timeline_text "$line")"; done
done

# 3: three Approves started at the same moment, at second 58.5 of a minute.
session <<LINES > /dev/null
Do ##class($flow).MarkLog()
LINES
three_second=$(python3 -I -c 'import time; time.sleep((58.5 - time.time() % 60) % 60); print("%.1f" % (time.time() % 60))')
echo "approve_three_second=$three_second"
if [ -z "$three_second" ]; then fail "approve: the wait for second 58.5 of the minute did not run"; fi
for n in 12 13 14; do
  ( press "$n" half '"9999.99"' "$scratch/three-$n.json" > "$scratch/three-$n.status" ) &
done
wait
ok=0
for n in 12 13 14; do
  [ "$(cut -d'|' -f1 "$scratch/three-$n.status")" = 200 ] && [ "$(outcome "$scratch/three-$n.json")" = applied ] && ok=$((ok + 1))
done
if [ "$ok" = 3 ]; then pass "approve: the three simultaneous Approves are all applied"; else fail "approve: only $ok of the three simultaneous Approves were applied: $(cat "$scratch"/three-*.json | head -c 400)"; fi
if settled 12 13 14; then
  pass "approve: three entries, three settled decisions and three closed issues"
  echo "concurrent_presses=3"
else
  fail "approve: the three decisions did not settle: $(facts 12 13 14 | tr '\n' ';')"
fi

# 5: one Approve queued behind the slowest reconcile.
queue_out=$(session <<LINES
Do ##class($flow).QueueSlowReconcile()
LINES
)
queued=$(printf '%s\n' "$queue_out" | sed -n 's/^RES queued //p')
echo "approve_queued_queue=$(printf '%s\n' "$queue_out" | sed -n 's/^RES queue //p' | paste -sd ';' - | sed 's/;/; /g')"
if [ "$queued" = ok ]; then pass "approve: the slow reconcile is queued"; else fail "approve: the slow reconcile was not queued: $queued"; fi
analysis_queue=$(printf '%s\n' "$queue_out" | sed -n 's/^RES queue OcuDocket Analysis //p')
case "$analysis_queue" in
  ""|"?"*) fail "approve: the analysis item's queue was not read: $analysis_queue" ;;
  *Outcome*) fail "approve: the analysis item holds an Outcome when the slow reconcile is queued: $analysis_queue" ;;
  *) pass "approve: the analysis item holds no Outcome when the slow reconcile is queued" ;;
esac
session > "$scratch/watch.out" 2>&1 <<LINES &
Do ##class($flow).Watch(15)
LINES
watcher=$!
answer=$(press 15 half '"9999.99"' "$scratch/queued.json")
seconds=${answer##*|}
echo "approve_queued_seconds=$seconds"
if [ "${answer%%|*}" = 200 ] && [ "$(outcome "$scratch/queued.json")" = applied ]; then pass "approve: the Approve queued behind the slowest reconcile answers 200 applied"; else fail "approve: the queued Approve answered ${answer%%|*} with $(head -c 300 "$scratch/queued.json")"; fi
if python3 -I -c 'import sys; sys.exit(0 if 30 <= float(sys.argv[1]) <= 50 else 1)' "$seconds"; then pass "approve: and within the press deadline of 50 seconds, after the queue ahead of it"; else fail "approve: and took $seconds seconds (30 to 50 expected: it queued behind a 35 second reconcile)"; fi
cut=$(session <<LINES | sed -n 's/^RES cut //p'
Do ##class($flow).WaitCut(15)
LINES
)
if [ "$cut" = 0 ]; then pass "approve: its wait for the issue to leave the workflow was not cut"; elif [ "$cut" = "?" ]; then fail "approve: the Approve had not ended, so its wait is not known"; else fail "approve: its wait was cut: $cut"; fi
# What the watcher saw and the message headers, before the last check: printed whether the checks passed or failed. The watcher
# ends at the outcome and the closed issue, or after 75 seconds.
wait "$watcher"
if ! { grep -q '^RES watch press ' "$scratch/watch.out" && grep -q '^RES watch end ' "$scratch/watch.out"; }; then fail "check 5's timeline was not read: $(head -c 300 "$scratch/watch.out" | tr '\r\n' '  ')"; fi
approve_start=$(watched approve-start)
settled_at=$(watched settled)
left=$(watched left-workflow)
outcome_at=$(watched outcome)
echo "approve_queued_approve_start_seconds=$approve_start"
echo "approve_queued_before_wait_seconds=$(between "$approve_start" "$settled_at")"
echo "approve_queued_left_workflow_seconds=$left"
echo "approve_queued_after_wait_seconds=$(between "$left" "$outcome_at")"
echo "approve_queued_outcome_seconds=$outcome_at"
grep '^RES watch ' "$scratch/watch.out" | sed 's/^RES watch /approve_queued_watch /'
timeline 15 | while IFS= read -r line; do
  case "$line" in
    "RES task "*) echo "approve_minute_task ${line#RES task }" ;;
    *) echo "approve_queued_timeline $(timeline_text "$line")" ;;
  esac
done
if settled 15; then pass "approve: its decision is settled, its issue is closed and its entry is on the channel screen"; else fail "approve: the 15th decision did not settle: $(facts 15)"; fi

# The reports of the analysis item in checks 3 to 5 that ended on a status other than workflow, read before check 6, whose own
# report the reconcile's close ends that way too. Printed, never a failure.
lost=$(session <<LINES | sed -n 's/^RES reports //p'
Do ##class($flow).Reports()
LINES
)
set -f
set -- $lost
set +f
echo "approve_lost_reports=${2:-?}"

# 6: one Approve pressed behind two slow reconciles answers no-outcome, and is applied late (DW-757).
queue_out=$(session <<LINES
Do ##class($flow).QueueSlowReconcile(2)
LINES
)
queued=$(printf '%s\n' "$queue_out" | sed -n 's/^RES queued //p')
echo "approve_late_queue=$(printf '%s\n' "$queue_out" | sed -n 's/^RES queue //p' | paste -sd ';' - | sed 's/;/; /g')"
if [ "$queued" = ok ]; then pass "approve: the two slow reconciles are queued"; else fail "approve: the two slow reconciles were not queued: $queued"; fi
answer=$(press 16 half '"9999.99"' "$scratch/late.json")
echo "approve_late_seconds=${answer##*|}"
if [ "${answer%%|*}" = 503 ] && [ "$(outcome "$scratch/late.json")" = no-outcome ]; then pass "approve: the Approve behind two slow reconciles answers 503 no-outcome"; else fail "approve: the late Approve answered ${answer%%|*} with $(head -c 300 "$scratch/late.json")"; fi
if settled 16; then pass "approve: its decision is applied late: settled, its issue closed and its entry on the channel screen"; else fail "approve: the 16th decision did not settle after its no-outcome answer: $(facts 16)"; fi
late_outcome=$(session <<LINES | sed -n 's/^RES late //p'
Write !, "RES late ", ##class($flow).OutcomeOf(##class($flow).PressOf("$(uid 16)"))
LINES
)
if [ "$late_outcome" = applied ]; then pass "approve: and its press record reads applied"; else fail "approve: the press record of the 16th decision reads '$late_outcome', not applied"; fi
timeline 16 | while IFS= read -r line; do echo "approve_late_timeline $(timeline_text "$line")"; done

# The reports of the analysis item since check 3's mark, check 6's included: none waited its whole wait.
reports=$(session <<LINES | sed -n 's/^RES reports //p'
Do ##class($flow).Reports()
LINES
)
set -f
set -- $reports
set +f
if [ "${1:-?}" = 0 ]; then pass "approve: no report of the analysis item waited its whole wait"; else fail "approve: a report of the analysis item waited its whole wait (${1:-?} of them)"; fi

echo "approve_fails=$fails"
[ "$fails" -eq 0 ]
