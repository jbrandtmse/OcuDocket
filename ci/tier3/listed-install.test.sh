#!/usr/bin/env bash
# Tier 3: an install reports ready only after every open warning is listed (AD-7). It starts its own stack, because the case is an
# install, from a copy of the tier stack's assembled tree (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from ci/tier.sh) in which
# the test warning is switched on at run time:
#   - step 1 in the copy's release/steps (the repository's release/steps keeps 0);
#   - the plug-in python/ocudocket/warnings/zz_test_warning.py, which finds one candidate (subject zz-install);
#   - the issue KPI declaration OcuDocket.Test.Flow.ZzListedKpi and its catalog OcuDocket.Test.Flow.ZzListedCatalog, whose name,
#     title and description are 128 characters or fewer.
# None of it is committed under python/ or src/. The copy is made in a folder of its own (<folder>/e3tree) and the stack has a name
# of its own (listed<pid>), so that no other lane meets it. The stack and its volume are taken down at the end, also on a failure.
# The checks, on the stack after ci/stack.sh up returned (the install passed, and the saved copy was taken after the wait):
#   1. up exits 0 on its first attempt (its stdout holds attempt=1: an install that passed only on a second attempt fails, and the
#      first attempt's lines are printed) and ^OcuDocket.Config("afterInstall") is passed;
#   2. the STEP lines of the step after the install read: changes started, analysis started, reconciler started, production
#      settled, the recompute applied, the reconcile applied, and `listed every candidate is listed`;
#   3. the record zz-test-warning__zz-install is open and holds an issueUid and a listedAt, the listing is at or before the instant
#      of the capture (/durable/ocudocket/capture-time) and at most 120 seconds after the record was created;
#   4. the product holds exactly one issue for the record (trigger OcuZzTestWarning, uid = issueUid, not closed, a description of
#      128 characters or fewer) and that issue has exactly one analysis, completed, of the process OcuDocket Analysis, with no
#      workflow, and the product holds no action scenario;
#   5. at least one Reconcile of the timer (source OcuDocket Reconciler) completed on the stack: the reconcile that lists the
#      warning runs after the product's minute task ended its analysis, and only the timer queues one then.
# Story 7.2 adds three checks of the recorded storm warning, which the same install seeds and raises (step 1 loads the 80 rows of the
# recorded sample and the storm warning's issue KPI):
#   i.   the record of the kind storm-warning and the source recorded-sample is the only one, open, holds an issueUid and a listedAt
#        at or before the capture and at most 120 seconds after the sample's earliest row was created, and its issue (found by its
#        impactedObjectId) is the one issue of the KPI OcuStormWarning, not closed, with a description that holds humidity and has
#        128 characters or fewer, and one completed analysis of OcuDocket Analysis with no workflow (it prints storm_listed_seconds=);
#   ii.  one OcuDocket.Flow.Recompute sent through the gate in a session, then one OcuDocket.Flow.Reconcile (so that any reconcile
#        the recompute queued has run), leaves the record open with the same issueUid and listedAt, and the number of the KPI's
#        issues that are not closed unchanged;
#   iii. ci/stack.sh restore, and once the status call answers again, the record is open with the same issueUid and listedAt, its
#        issue is not closed, and no humid period record of any kind is failed (it prints storm_reset_seconds=).
# It prints listed_install_seconds= (the time of ci/stack.sh up), listed_seconds= (from the record's creation to its listing),
# listed_timer_reconciles= and listed_timer_longest_ms= (the timer's reconciles on the stack, and the longest from creation to the
# end of processing), and listed_fails=<n>; it exits non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-listed.XXXXXX") || exit 1
sname="listed$$"
tree="$scratch/e3tree"

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

cleanup() {
  local rc=$?
  bash "$stack" down --name "$sname" > /dev/null 2>&1
  exit "$rc"
}
trap cleanup EXIT

# The tier stack's assembled tree, without its .env, in a folder of its own.
src_dir=$(bash "$stack" info --name "$stack_name" | sed -n 's/^dir=//p')
if [ -z "$src_dir" ] || [ ! -f "$src_dir/docker-compose.yml" ]; then
  echo "FAIL listed: the tier stack $stack_name holds no assembled tree"
  echo "listed_fails=1"
  exit 1
fi
mkdir -p "$tree" || exit 1
(cd "$src_dir" && tar -cf - --exclude=./.env .) | (cd "$tree" && tar -xf -) || {
  echo "FAIL listed: the tree of $stack_name could not be copied"
  echo "listed_fails=1"
  exit 1
}

# The probes, written into the copy.
kind=zz-test-warning
uid=${kind}__zz-install
name="Test humid periods: the open humid periods of the test kind"
counted="A humid period of the test kind is open, so the product holds one issue for it"
if [ "${#name}" -le 128 ] && [ "${#counted}" -le 128 ]; then
  pass "probes: the catalog's name (${#name}) and title (${#counted}) are 128 characters or fewer"
else
  fail "probes: the catalog's name (${#name}) or title (${#counted}) is over 128 characters"
fi
mkdir -p "$tree/python/ocudocket/warnings" "$tree/src/OcuDocket/Test/Flow" || exit 1
printf '0\n1\n' > "$tree/release/steps"
cat > "$tree/python/ocudocket/warnings/zz_test_warning.py" << 'EOF'
STEP = "1"
KIND = "zz-test-warning"


def detect(tables, context, readings):
    return [{"subject": "zz-install", "source": "zz-test", "start": "2026-12-11T09:00:00Z", "hours": 12, "highest": 93, "dataTime": "2026-12-11T05:30:00Z"}]
EOF
cat > "$tree/src/OcuDocket/Test/Flow/ZzListedKpi.cls" << 'EOF'
/// A probe of the listed-install test, written at run time: the issue KPI of the kind zz-test-warning over the periods object.
Class OcuDocket.Test.Flow.ZzListedKpi Extends OcuDocket.Ops.IssueKpiDeclaration
{

Parameter Step = "1";

Parameter KindId = "zz-test-warning";

Parameter HeadObject = "OcuDocket.Ops.OcuHumidPeriodObject";

}
EOF
cat > "$tree/src/OcuDocket/Test/Flow/ZzListedCatalog.cls" << EOF
/// A probe of the listed-install test, written at run time: the catalog of the kind zz-test-warning.
Class OcuDocket.Test.Flow.ZzListedCatalog Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "zz-test-warning";

Parameter Step = "1";

XData Entries [ MimeType = application/json ]
{
{
    "zz-test-warning.issue.name": "$name",
    "zz-test-warning.issue.counted": "$counted",
    "zz-test-warning.issue.text": "The humid period {subject} starts {start}. Keep the soft goods dry."
}
}

}
EOF

# session: the lines on stdin in an SC session of the new stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$sname" SC | tr -d '\r' | grep '^RES '; }

t0=$SECONDS
bash "$stack" up --name "$sname" --from "$tree" > "$scratch/up.log" 2>&1
up_rc=$?
listed_install_seconds=$((SECONDS - t0))
echo "listed_install_seconds=$listed_install_seconds"
if [ "$up_rc" = 0 ]; then
  pass "install: ci/stack.sh up exited 0 with the test warning switched on, after $listed_install_seconds s"
  attempt=$(sed -n 's/^attempt=//p' "$scratch/up.log" | tail -n 1)
  if [ "$attempt" != 1 ]; then
    fail "install: the stack's install did not pass on its first attempt (attempt=${attempt:-none})"
    awk '/^The install failed on its first attempt/ { on = 1 } /^project=/ { on = 0 } on' "$scratch/up.log"
  fi
else
  fail "install: ci/stack.sh up exited $up_rc; its last lines follow"
  tail -n 25 "$scratch/up.log"
fi

if [ "$up_rc" = 0 ]; then
  sdir=$(bash "$stack" info --name "$sname" | sed -n 's/^dir=//p')
  in_stack() { (cd "$sdir" && docker compose exec -T iris "$@" < /dev/null 2> /dev/null); }

  after=$(session << 'LINES' | sed -n 's/^RES after //p'
Write !,"RES after ",$Get(^OcuDocket.Config("afterInstall"))
LINES
)
  if [ "$after" = passed ]; then pass "install: afterInstall is passed"; else fail "install: afterInstall is '$after'"; fi

  steps=$(in_stack cat /durable/ocudocket/log | tr -d '\r' | awk '/install begins/ { out = "" } match($0, /STEP (changes|analysis|reconciler|production|install-commands|listed) .*/) { line = substr($0, RSTART, RLENGTH); sub(/^STEP production (updated|up to date)$/, "STEP production settled", line); out = out line "|" } END { print out }')
  want='STEP changes started|STEP analysis started|STEP reconciler started|STEP production settled|STEP install-commands sent OcuDocket.Flow.Recompute applied|STEP install-commands sent OcuDocket.Flow.Reconcile applied|STEP listed every candidate is listed|'
  if [ "$steps" = "$want" ]; then
    pass "install: the step after the install started the reconciler and reported ready only after every candidate was listed"
  else
    fail "install: the STEP lines are: $steps"
  fi

  capture=$(in_stack cat /durable/ocudocket/capture-time | tr -d '\r\n ')
  record=$(session << LINES
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT state, issueUid, listedAt, recordCreatedTime FROM SC_Data.OcuHumidPeriod WHERE uid = '$uid'") Set n=0
While r.%Next() { Set n=n+1 Set s=r.%Get("state"),i=r.%Get("issueUid"),l=r.%Get("listedAt"),c=r.%Get("recordCreatedTime") Write !,"RES record ",s,"|",i,"|",l,"|",c }
Write !,"RES records ",n
If n=1 Set a=\$ZDateTimeH(\$Replace(\$Replace(l,"T"," "),"Z",""),3),b=\$ZDateTimeH(\$Piece(c,".",1),3) Write !,"RES seconds ",(\$Piece(a,",",1)-\$Piece(b,",",1))*86400+\$Piece(a,",",2)-\$Piece(b,",",2)
LINES
)
  records=$(printf '%s\n' "$record" | sed -n 's/^RES records //p')
  row=$(printf '%s\n' "$record" | sed -n 's/^RES record //p')
  listed_seconds=$(printf '%s\n' "$record" | sed -n 's/^RES seconds //p')
  state=${row%%|*}
  rest=${row#*|}
  issue_uid=${rest%%|*}
  rest=${rest#*|}
  listed_at=${rest%%|*}
  created=${rest#*|}
  echo "listed_seconds=$listed_seconds"
  if [ "$records" = 1 ] && [ "$state" = open ] && [ -n "$issue_uid" ] && [ -n "$listed_at" ]; then
    pass "record: $uid is open, holds the issue $issue_uid and is listed at $listed_at (created $created)"
  else
    fail "record: $uid: $records record(s), state '$state', issue '$issue_uid', listedAt '$listed_at'"
  fi
  case $listed_seconds in
    '' | *[!0-9]*) fail "record: the seconds from creation to listing could not be read ('$listed_seconds')" ;;
    *)
      if [ "$listed_seconds" -le 120 ]; then pass "record: listed $listed_seconds s after it was created (at most 120)"; else fail "record: listed $listed_seconds s after it was created (over 120)"; fi
      ;;
  esac
  # Both instants are ISO 8601 UTC with a Z: the first 19 characters compare as text.
  la=$(printf '%.19s' "$listed_at")
  ca=$(printf '%.19s' "$capture")
  if [ -n "$capture" ] && [ -n "$listed_at" ] && { [ "$la" \< "$ca" ] || [ "$la" = "$ca" ]; }; then
    pass "record: listedAt $listed_at is at or before the capture $capture"
  else
    fail "record: listedAt '$listed_at' is not at or before the capture '$capture'"
  fi

  issues=$(session << LINES
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT uid, triggerObjectId, status, LENGTH(description) AS len, impactedObjectId FROM SC_Data.Issue WHERE impactedObjectId = '$uid'") Set n=0
While r.%Next() { Set n=n+1 Write !,"RES issue ",r.%Get("uid"),"|",r.%Get("triggerObjectId"),"|",r.%Get("status"),"|",r.%Get("len") }
Write !,"RES issues ",n
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT status, processName, workflowId FROM SC_Core_Data_Internal.IssueAnalysis WHERE issueId IN (SELECT %ID FROM SC_Data.Issue WHERE impactedObjectId = '$uid')") Set n=0
While r.%Next() { Set n=n+1 Write !,"RES analysis ",r.%Get("status"),"|",r.%Get("processName"),"|",r.%Get("workflowId") }
Write !,"RES analyses ",n
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Core_Data_Internal.ActionScenario") Do r.%Next() Write !,"RES scenarios ",r.%Get("n")
LINES
)
  issue_count=$(printf '%s\n' "$issues" | sed -n 's/^RES issues //p')
  issue_row=$(printf '%s\n' "$issues" | sed -n 's/^RES issue //p')
  i_uid=${issue_row%%|*}
  i_rest=${issue_row#*|}
  i_trigger=${i_rest%%|*}
  i_rest=${i_rest#*|}
  i_status=${i_rest%%|*}
  i_len=${i_rest#*|}
  if [ "$issue_count" = 1 ] && [ "$i_trigger" = OcuZzTestWarning ] && [ "$i_uid" = "$issue_uid" ] && [ "$i_status" != closed ] && [ -n "$i_len" ] && [ "$i_len" -ge 1 ] && [ "$i_len" -le 128 ]; then
    pass "issue: exactly one issue, trigger OcuZzTestWarning, uid = the record's issueUid, status $i_status, a description of $i_len characters"
  else
    fail "issue: $issue_count issue(s): uid '$i_uid' (want '$issue_uid'), trigger '$i_trigger', status '$i_status', description length '$i_len'"
  fi
  analysis_count=$(printf '%s\n' "$issues" | sed -n 's/^RES analyses //p')
  analysis=$(printf '%s\n' "$issues" | sed -n 's/^RES analysis //p')
  scenarios=$(printf '%s\n' "$issues" | sed -n 's/^RES scenarios //p')
  if [ "$analysis_count" = 1 ] && [ "$analysis" = 'completed|OcuDocket Analysis|' ]; then
    pass "analysis: exactly one, completed, of the process OcuDocket Analysis, with no workflow"
  else
    fail "analysis: $analysis_count analysis(es): '$analysis'"
  fi
  if [ "$scenarios" = 0 ]; then pass "analysis: the product holds no action scenario"; else fail "analysis: the product holds '$scenarios' action scenario(s)"; fi

  # The timer's own Reconcile headers on this stack (the product's minute task ends the analysis after the install-time reconcile).
  timer=$(session << 'LINES'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM Ens.MessageHeader WHERE SourceConfigName = 'OcuDocket Reconciler' AND MessageBodyClassName = 'OcuDocket.Flow.Reconcile'") Do r.%Next() Write !,"RES timer ",+r.%Get("n")
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n, MAX(DATEDIFF('ms', TimeCreated, TimeProcessed)) AS ms FROM Ens.MessageHeader WHERE SourceConfigName = 'OcuDocket Reconciler' AND MessageBodyClassName = 'OcuDocket.Flow.Reconcile' AND Status = 9") Do r.%Next() Write !,"RES timer-done ",+r.%Get("n"),"|",+r.%Get("ms")
LINES
)
  timer_queued=$(printf '%s\n' "$timer" | sed -n 's/^RES timer //p')
  timer_row=$(printf '%s\n' "$timer" | sed -n 's/^RES timer-done //p')
  timer_done=${timer_row%%|*}
  timer_longest=${timer_row#*|}
  echo "listed_timer_reconciles=$timer_queued"
  echo "listed_timer_longest_ms=$timer_longest"
  case $timer_done in
    '' | *[!0-9]*) fail "timer: the reconciles of the timer could not be counted ('$timer_row')" ;;
    *)
      if [ "$timer_done" -ge 1 ]; then
        pass "timer: OcuDocket Reconciler queued $timer_queued reconcile(s) during the install, $timer_done completed, the longest in $timer_longest ms"
      else
        fail "timer: no reconcile of OcuDocket Reconciler completed during the install ($timer_queued queued)"
      fi
      ;;
  esac
fi

# The recorded storm warning: raised and listed by the same install, sent a recompute, then reset.
if [ "$up_rc" = 0 ]; then
  . "$root/ci/storm-checks.sh"
  storm_record
  storm_listed_checks "storm" "$capture"
  storm_issue_checks "storm"
  sample_rows=$(python3 -I -c 'import json, sys; print(len(json.load(open(sys.argv[1]))))' "$root/data/weather-sample-readings.json")
  if [ "$storm_sample_rows" = "$sample_rows" ]; then pass "storm: the install holds the seed's $sample_rows rows of the recorded sample"; else fail "storm: the install holds '$storm_sample_rows' rows of the recorded sample, not $sample_rows"; fi
  before_uid=$storm_uid
  before_issue=$storm_issue_uid
  before_listed=$storm_listed_at
  open_issues() { session << 'LINES' | sed -n 's/^RES open //p'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.Issue WHERE triggerObjectId = 'OcuStormWarning' AND status <> 'closed'") Do r.%Next() Write !,"RES open ",+r.%Get("n")
LINES
  }
  open_before=$(open_issues)

  # (ii) one recompute, through the gate, leaves the record and its issue as they are; a reconcile sent after it (also through the
  # gate, so any reconcile the recompute queued has run) raises no new issue.
  sent=$(session << 'LINES' | sed -n 's/^RES sent //p'
Set sc=##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120) Set a=$Select($System.Status.IsOK(sc)&&$IsObject($Get(outcome)): outcome.Outcome, 1: "error") Kill outcome
Set sc=##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Reconcile).%New(), .outcome, 120) Write !,"RES sent ",a,"|",$Select($System.Status.IsOK(sc)&&$IsObject($Get(outcome)): outcome.Outcome, 1: "error")
LINES
)
  storm_record
  open_after=$(open_issues)
  if [ "$sent" = 'applied|applied' ] && [ -n "$before_issue" ] && [ -n "$before_listed" ] && [ -n "$open_before" ] && [ "$storm_records" = 1 ] && [ "$storm_state" = open ] && [ "$storm_issue_uid" = "$before_issue" ] && [ "$storm_listed_at" = "$before_listed" ] && [ "$open_after" = "$open_before" ]; then
    pass "recompute: after one recompute and one reconcile ($sent) the record is open with the same issueUid and listedAt, and the KPI holds the same $open_after open issue(s)"
  else
    fail "recompute: the recompute was '$sent'; $storm_records record(s), state '$storm_state', issue '$storm_issue_uid' (was '$before_issue'), listedAt '$storm_listed_at' (was '$before_listed'), open issues '$open_after' (was '$open_before')"
  fi

  # (iii) a reset brings the saved copy back, with the warning listed.
  sinfo=$(bash "$stack" info --name "$sname")
  surl=$(printf '%s\n' "$sinfo" | sed -n 's/^url=//p')
  r0=$SECONDS
  if bash "$stack" restore --name "$sname" > "$scratch/restore.out" 2>&1; then
    ready=0
    while [ $((SECONDS - r0)) -lt 300 ]; do
      code=$(curl -s -m 20 -o /dev/null -w '%{http_code}' -u sam:ocudocket "$surl/v1/status" 2> /dev/null)
      if [ "$code" = 200 ]; then
        ready=1
        break
      fi
      sleep 1
    done
    storm_reset_seconds=$((SECONDS - r0))
    echo "storm_reset_seconds=$storm_reset_seconds"
    if [ "$ready" = 1 ]; then
      storm_record
      state_now=$(session << LINES | sed -n 's/^RES now //p'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.Issue WHERE uid = '$before_issue' AND status <> 'closed'") Do r.%Next() Set open=+r.%Get("n")
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.OcuHumidPeriod WHERE state = 'failed'") Do r.%Next() Write !,"RES now ",open,"|",+r.%Get("n")
LINES
)
      if [ -n "$before_issue" ] && [ -n "$before_listed" ] && [ "$storm_records" = 1 ] && [ "$storm_uid" = "$before_uid" ] && [ "$storm_state" = open ] && [ "$storm_issue_uid" = "$before_issue" ] && [ "$storm_listed_at" = "$before_listed" ] && [ "$state_now" = '1|0' ]; then
        pass "reset: ci/stack.sh restore, then as soon as the status call answered ($storm_reset_seconds s) the record is open with the same issueUid and listedAt, its issue is not closed and nothing is failed"
      else
        fail "reset: $storm_records record(s), state '$storm_state', issue '$storm_issue_uid' (was '$before_issue'), listedAt '$storm_listed_at' (was '$before_listed'), issue open and failed records '$state_now'"
      fi
    else
      fail "reset: the instance did not answer the status call within 300 s after the restore"
    fi
  else
    fail "reset: ci/stack.sh restore did not exit 0: $(tail -n 4 "$scratch/restore.out" | tr '\n' ' ')"
  fi
fi

bash "$stack" down --name "$sname" > /dev/null 2>&1
if listing=$(bash "$stack" ls 2> /dev/null) && ! printf '%s\n' "$listing" | grep -qw "$sname"; then pass "down: the stack $sname is gone"; else fail "down: the stack $sname is still listed, or the listing failed"; fi

echo "listed_fails=$fails"
[ "$fails" = 0 ]
