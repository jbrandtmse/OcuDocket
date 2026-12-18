#!/usr/bin/env bash
# Tier 3: a settled, failed, withdrawn or confirmed item stays that way when its condition holds again, and a reset brings every
# one of them back open, listed, with its capture-time issue (AD-6, AD-7, AD-12, AD-27). It starts its own stack, because the saved
# copy is taken once for each install: the install itself must list the test items. The stack is installed from a copy of the tier
# stack's assembled tree (OCD_TIER_STACK and OCD_TIER_ROOT from ci/tier.sh) in which the test decision kind and the test job are
# switched on at run time:
#   - release/steps in the copy is 0, 1 and 2a (the repository's release/steps keeps 0);
#   - the plug-ins python/ocudocket/kinds/zz_test_decision.py and python/ocudocket/jobs/zz_test_job.py, and the four classes of
#     the test kinds' issue KPI declarations and catalogs, are the files of OcuDocket.Test.Product.CandidateKpiFixture.TreeFiles,
#     written by a session on the tier stack and copied out of its container, so that the fixture's XData is their one source;
#   - the test decision subjects are all (the base item), zz-keep1, zz-break1 and zz-until1, the test job subjects all,
#     zz-break1 and zz-until1. A subject that starts with zz-until is returned only while the line zz-test-pol-1 is not in
#     SC_Data.PurchaseOrderLine.
# None of it is committed under python/ or src/. The copy is made in a folder of its own (<folder>/stree) and the stack has a name
# of its own (settled<pid>), so that no other lane meets it. The stack and its volume are taken down at the end, also on a failure.
# The checks, in order (every press is over HTTP, as sam with the header X-OcuDocket-Channel: screen; every read answers 200 and
# validates against the contract's getDecision, listDecisions, getStrip or listLogEntries, the last with the record a plan attached
# taken out of each entry, as ci/tier2/log.test.sh does, since the record's shape is not in the contract yet; every press answer
# validates against approveDecision or confirmJob):
#   1. install: ci/stack.sh up exits 0 on its first attempt, after the install listed every candidate and before its capture;
#   2. listed: the seven records (the four decisions and the three jobs) are open, hold an issueUid and a listedAt at or before the
#      capture (/durable/ocudocket/capture-time), and the product holds exactly one issue for each; /v1/decisions lists the four
#      decisions open and /v1/strip the three jobs open. Each one's issueUid, listedAt and issue status are kept for check 7. A
#      failure of check 1 or 2 stops the script there (every later check rests on the listed records);
#   3. withdrawn: the lines of the plans are written (MakeRows, and MakeJobRows for zz-break1), which makes zz-until1 stop being
#      returned, and one Recompute and one Reconcile through the gate withdraw the decision and the job zz-until1 and close their
#      issues;
#   4. settled, failed, confirmed: Approve of the option keep of zz-keep1 answers 200 applied, Approve of cancel of zz-break1
#      answers failed, Confirm of the job zz-break1 answers failed, Confirm of the job all answers applied; the records read
#      settled, failed (cause action), failed (cause action) and confirmed;
#   5. condition true again: Approve of the option cancel of the decision all (it deletes zz-test-pol-1, so zz-until1 is returned
#      again by both plug-ins) answers 200 applied, then one Recompute through the gate, which asks both plug-ins again with the
#      line gone, and one Reconcile through the gate. No test record is open; the decision all is settled, zz-keep1 settled,
#      zz-break1 failed, the jobs all confirmed and zz-break1 failed, and both zz-until1 are withdrawn (no settled, withdrawn, failed
#      or confirmed record changed its state or cause). Each record keeps its capture-time issueUid and the product
#      holds exactly one issue for it. /v1/decisions holds only zz-break1 of the test decisions, marked failed, and /v1/strip holds
#      the job all confirmed (with no Confirm) and zz-break1 failed, and no zz-until1;
#   6. the decision log holds an entry;
#   7. reset: ci/stack.sh restore (./reset.sh), and once GET /v1/status answers 200 (at most 300 s): the seven records are open with
#      the issueUid, listedAt and issue status of check 2, /v1/decisions lists the four decisions open and none failed, /v1/strip
#      lists the three jobs open, and GET /v1/log holds no entry (it prints settled_reset_seconds=).
# It prints settled_install_seconds= (the time of ci/stack.sh up), settled_reset_seconds= and settled_fails=<n>; it exits non-zero
# when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-settled.XXXXXX") || exit 1
sname="settled$$"
tree="$scratch/stree"
cd "$root" || exit 1

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

decision=zz-test-decision
job=zz-test-job
d_all=${decision}__all d_keep=${decision}__zz-keep1 d_break=${decision}__zz-break1 d_until=${decision}__zz-until1
j_all=${job}__all j_break=${job}__zz-break1 j_until=${job}__zz-until1
all_uids="$d_all $d_keep $d_break $d_until $j_all $j_break $j_until"

# tier_session: the lines on stdin in an SC session of the tier stack, then Halt; prints the RES lines.
tier_session() { { cat; echo Halt; } | bash "$stack" session --name "$stack_name" SC | LC_ALL=C tr -d '\r' | LC_ALL=C grep '^RES '; }
# session: the same on this script's stack.
session() { { cat; echo Halt; } | bash "$stack" session --name "$sname" SC | LC_ALL=C tr -d '\r' | LC_ALL=C grep '^RES '; }

cleanup() {
  local rc=$?
  bash "$stack" down --name "$sname" > /dev/null 2>&1
  tier_session > /dev/null << 'LINES'
Do ##class(%File).RemoveDirectoryTree("/tmp/settled-tree")
LINES
  exit "$rc"
}
trap cleanup EXIT

# The tier stack's assembled tree, without its .env, in a folder of its own.
src_dir=$(bash "$stack" info --name "$stack_name" | sed -n 's/^dir=//p')
if [ -z "$src_dir" ] || [ ! -f "$src_dir/docker-compose.yml" ]; then
  echo "FAIL settled: the tier stack $stack_name holds no assembled tree"
  echo "settled_fails=1"
  exit 1
fi
mkdir -p "$tree" || exit 1
(cd "$src_dir" && tar -cf - --exclude=./.env .) | (cd "$tree" && tar -xf -) || {
  echo "FAIL settled: the tree of $stack_name could not be copied"
  echo "settled_fails=1"
  exit 1
}
printf '0\n1\n2a\n' > "$tree/release/steps"

# The test kinds' files, written by the fixture on the tier stack and copied out of its container.
manifest=$(tier_session << 'LINES' | sed -n 's/^RES file //p'
Do ##class(%File).RemoveDirectoryTree("/tmp/settled-tree")
Do ##class(%File).CreateDirectoryChain("/tmp/settled-tree")
Set files=##class(OcuDocket.Test.Product.CandidateKpiFixture).TreeFiles("zz-keep1,zz-break1,zz-until1","zz-break1,zz-until1")
Set it=files.%GetIterator()
While it.%GetNext(.i,.f) { Set out=##class(%Stream.FileBinary).%New() Set out.Filename="/tmp/settled-tree/"_i Do out.Write(f.text) Do out.%Save() Write !,"RES file ",i,"|",f.path }
LINES
)
copied=0
for entry in $manifest; do
  index=${entry%%|*}
  path=${entry#*|}
  mkdir -p "$tree/$(dirname "$path")" || exit 1
  if (cd "$src_dir" && docker compose cp "iris:/tmp/settled-tree/$index" "$tree/$path" > /dev/null 2>&1) && [ -s "$tree/$path" ]; then
    copied=$((copied + 1))
  else
    fail "files: $path could not be copied out of the tier stack"
  fi
done
if [ "$copied" = 6 ]; then pass "files: the two plug-ins and the four classes of the test kinds are in the copy of the tree"; else
  fail "files: $copied of the 6 files of the test kinds were copied"
  echo "settled_fails=$fails"
  exit 1
fi

# get <path> <file>: GET as sam on the screen channel; prints the HTTP status.
get() { curl -s -m 30 -o "$2" -w '%{http_code}' -u sam:ocudocket -H 'X-OcuDocket-Channel: screen' "$url$1" 2> /dev/null; }

# post <path> <body> <file>: POST as sam on the screen channel; prints the HTTP status.
post() { curl -s -m 70 -o "$3" -w '%{http_code}' -u sam:ocudocket -X POST -H 'Content-Type: application/json' -H 'X-OcuDocket-Channel: screen' -d "$2" "$url$1" 2> /dev/null; }

# outcome <file>: the outcome of a PressAnswer envelope, or the code of an error.
outcome() { python3 -I -c 'import json, sys; d = json.load(open(sys.argv[1])); print(d["data"]["outcome"] if "data" in d else d.get("code", "?"))' "$1" 2> /dev/null || echo "?"; }

# validate <contract file> <operation> <file>: PASS or the first lines of the contract check.
validate() {
  local out
  if out=$(python3 -I "$root/ci/contract.py" validate "contract/$1" "$2" 200 "$3" "$root" 2>&1); then return 0; fi
  printf '%s\n' "$out" | head -n 2 | tr '\n' ' '
  return 1
}

# validate_log <file>: validate of a GET /v1/log answer against listLogEntries, with the record a plan attached taken out of each
# entry first (its shape is not in the contract yet), into <file>.norecord.
validate_log() {
  if ! python3 -I -c 'import json, sys; d = json.load(open(sys.argv[1])); [e.pop("record", None) for e in d["data"]]; json.dump(d, open(sys.argv[2], "w"))' "$1" "$1.norecord" 2> /dev/null; then
    echo "the answer is not a list of log entries in the envelope"
    return 1
  fi
  validate log.json listLogEntries "$1.norecord"
}

# decision_rows <file>: "<uid> <state>" of each test decision of the decision list.
decision_rows() {
  python3 -I -c '
import json, sys
for group in json.load(open(sys.argv[1]))["data"]["groups"]:
    for row in group["decisions"]:
        if row["uid"].startswith("zz-test-decision__"):
            print(row["uid"], row["state"])
' "$1" | sort
}

# job_rows <file>: "<uid> <state> <confirm>" of each test job of the strip.
job_rows() {
  python3 -I -c '
import json, sys
for row in json.load(open(sys.argv[1]))["data"]["jobs"]:
    if row["uid"].startswith("zz-test-job__"):
        print(row["uid"], row["state"], str(row["confirm"]).lower())
' "$1" | sort
}

# option_amount <decision file> <option id>: the option's amount as a JSON value ("12.50" or null).
option_amount() {
  python3 -I -c '
import json, sys
for option in json.load(open(sys.argv[1]))["data"]["options"]:
    if option["id"] == sys.argv[2]:
        print(json.dumps(option["amount"]["value"]) if option["amount"] else "null")
' "$1" "$2"
}

# job_amount <strip file> <uid>: the job's amount as a JSON value.
job_amount() {
  python3 -I -c '
import json, sys
for row in json.load(open(sys.argv[1]))["data"]["jobs"]:
    if row["uid"] == sys.argv[2]:
        print(json.dumps(row["amount"]["value"]) if row["amount"] else "null")
' "$1" "$2"
}

# snapshot: one line "<uid>|<state>|<cause>|<issueUid>|<listedAt>|<issue status>|<issues the product holds for the uid>" for each
# of the seven records ("missing" for a record that is not there).
snapshot() {
  session << 'LINES' | sed -n 's/^RES rec //p'
For u="zz-test-decision__all","zz-test-decision__zz-keep1","zz-test-decision__zz-break1","zz-test-decision__zz-until1","zz-test-job__all","zz-test-job__zz-break1","zz-test-job__zz-until1" { Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT state, cause, issueUid, listedAt FROM SC_Data.OcuCandidate WHERE uid = ?",u) Set found=r.%Next() Set i=$Select(found:r.%Get("issueUid"),1:"") Set st="" If i'="" { Set q=##class(%SQL.Statement).%ExecDirect(,"SELECT status FROM SC_Data.Issue WHERE uid = ?",i) If q.%Next() Set st=q.%Get("status") } Set c=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.Issue WHERE impactedObjectId = ?",u) Do c.%Next() Write !,"RES rec ",u,"|",$Select(found:r.%Get("state")_"|"_r.%Get("cause")_"|"_i_"|"_r.%Get("listedAt"),1:"missing|||")_"|"_st_"|"_c.%Get("n") }
LINES
}

# field <snapshot> <uid> <n>: the nth field of the uid's line.
field() { printf '%s\n' "$1" | awk -F'|' -v u="$2" -v n="$3" '$1 == u { print $n }'; }

# await_states <seconds> <uid>=<state>/<cause>...: waits until every record reads as given (snap holds the last snapshot).
snap=""
await_states() {
  local limit=$1 started=$SECONDS ok pair u got
  shift
  while :; do
    snap=$(snapshot)
    ok=1
    for pair in "$@"; do
      u=${pair%%=*}
      got="$(field "$snap" "$u" 2)/$(field "$snap" "$u" 3)"
      [ "$got" = "${pair#*=}" ] || ok=0
    done
    [ "$ok" = 1 ] && return 0
    [ $((SECONDS - started)) -ge "$limit" ] && return 1
    sleep 3
  done
}

# await_closed <seconds> <uid>...: waits until the issue of each record reads closed.
await_closed() {
  local limit=$1 started=$SECONDS ok u
  shift
  while :; do
    snap=$(snapshot)
    ok=1
    for u in "$@"; do [ "$(field "$snap" "$u" 6)" = closed ] || ok=0; done
    [ "$ok" = 1 ] && return 0
    [ $((SECONDS - started)) -ge "$limit" ] && return 1
    sleep 3
  done
}

# gate <Recompute|Reconcile>: sends the command through the gate in a session; prints its outcome.
gate() {
  session << LINES | sed -n 's/^RES sent //p'
Set sc=##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.$1).%New(), .outcome, 120) Write !,"RES sent ",\$Select(\$System.Status.IsOK(sc)&&\$IsObject(\$Get(outcome)): outcome.Outcome, 1: "error")
LINES
}

# 1: the install.
t0=$SECONDS
bash "$stack" up --name "$sname" --from "$tree" > "$scratch/up.log" 2>&1
up_rc=$?
settled_install_seconds=$((SECONDS - t0))
echo "settled_install_seconds=$settled_install_seconds"
if [ "$up_rc" = 0 ]; then
  pass "install: ci/stack.sh up exited 0 with the test decisions and jobs switched on, after $settled_install_seconds s"
  attempt=$(sed -n 's/^attempt=//p' "$scratch/up.log" | tail -n 1)
  if [ "$attempt" != 1 ]; then
    fail "install: the stack's install did not pass on its first attempt (attempt=${attempt:-none})"
    awk '/^The install failed on its first attempt/ { on = 1 } /^project=/ { on = 0 } on' "$scratch/up.log"
  fi
else
  fail "install: ci/stack.sh up exited $up_rc; its last lines follow"
  tail -n 25 "$scratch/up.log"
  echo "settled_fails=$fails"
  exit 1
fi

sinfo=$(bash "$stack" info --name "$sname")
url=$(printf '%s\n' "$sinfo" | sed -n 's/^url=//p')
sdir=$(printf '%s\n' "$sinfo" | sed -n 's/^dir=//p')
in_stack() { (cd "$sdir" && docker compose exec -T iris "$@" < /dev/null 2> /dev/null); }

# 2: listed at the install.
capture=$(in_stack cat /durable/ocudocket/capture-time | tr -d '\r\n ')
first=$(snapshot)
listed_bad=""
for u in $all_uids; do
  state=$(field "$first" "$u" 2)
  issue=$(field "$first" "$u" 4)
  listed=$(field "$first" "$u" 5)
  held=$(field "$first" "$u" 7)
  la=$(printf '%.19s' "$listed")
  ca=$(printf '%.19s' "$capture")
  if [ "$state" = open ] && [ -n "$issue" ] && [ -n "$listed" ] && [ -n "$capture" ] && { [ "$la" \< "$ca" ] || [ "$la" = "$ca" ]; } && [ "$held" = 1 ]; then :; else
    listed_bad="$listed_bad $u(state '$state', issue '$issue', listedAt '$listed', capture '$capture', issues $held)"
  fi
done
if [ -z "$listed_bad" ]; then pass "listed: the four decisions and the three jobs are open with an issueUid and a listedAt at or before the capture, one issue each"; else fail "listed: not as expected:$listed_bad"; fi
out=""
code=$(get /v1/decisions "$scratch/list-0.json")
if [ "$code" = 200 ] && out=$(validate decisions.json listDecisions "$scratch/list-0.json"); then pass "listed: GET /v1/decisions validates against listDecisions"; else fail "listed: GET /v1/decisions answered $code: $out"; fi
want=$(printf '%s open\n' "$d_all" "$d_break" "$d_keep" "$d_until" | sort)
if [ "$(decision_rows "$scratch/list-0.json")" = "$want" ]; then pass "listed: /v1/decisions lists the four test decisions open"; else fail "listed: /v1/decisions holds: $(decision_rows "$scratch/list-0.json" | tr '\n' ';')"; fi
out=""
code=$(get /v1/strip "$scratch/strip-0.json")
if [ "$code" = 200 ] && out=$(validate strip.json getStrip "$scratch/strip-0.json"); then pass "listed: GET /v1/strip validates against getStrip"; else fail "listed: GET /v1/strip answered $code: $out"; fi
want=$(printf '%s open true\n' "$j_all" "$j_break" "$j_until" | sort)
if [ "$(job_rows "$scratch/strip-0.json")" = "$want" ]; then pass "listed: /v1/strip lists the three test jobs open"; else fail "listed: /v1/strip holds: $(job_rows "$scratch/strip-0.json" | tr '\n' ';')"; fi
if [ "$fails" -gt 0 ]; then
  echo "FAIL listed: the install did not list the test items as the later checks need, so they are not run"
  fails=$((fails + 1))
  echo "settled_fails=$fails"
  exit 1
fi

# 3: withdrawn. The lines of the plans make zz-until1 stop being returned.
rows=$(session << 'LINES' | sed -n 's/^RES rows //p'
Set sc=##class(OcuDocket.Test.Product.CandidateKpiFixture).MakeRows() Set a=$Select($System.Status.IsOK(sc):"ok",1:$System.Status.GetErrorText(sc))
Set sc=##class(OcuDocket.Test.Product.CandidateKpiFixture).MakeJobRows("zz-break1") Write !,"RES rows ",a,"|",$Select($System.Status.IsOK(sc):"ok",1:$System.Status.GetErrorText(sc))
LINES
)
if [ "$rows" = 'ok|ok' ]; then pass "withdrawn: the lines of the plans are written"; else fail "withdrawn: the lines were not written: $rows"; fi
sent="$(gate Recompute)|$(gate Reconcile)"
if [ "$sent" = 'applied|applied' ]; then pass "withdrawn: one recompute and one reconcile through the gate are applied"; else fail "withdrawn: the recompute and the reconcile were '$sent'"; fi
if await_states 90 "$d_until=withdrawn/" "$j_until=withdrawn/" "$d_all=open/" "$j_all=open/" && await_closed 90 "$d_until" "$j_until"; then
  pass "withdrawn: the decision and the job zz-until1 read withdrawn and their issues read closed; the others stay open"
else
  fail "withdrawn: the records read: $snap"
fi

# 4: settled, failed, confirmed.
out=""
code=$(get "/v1/decisions/$d_keep" "$scratch/keep.json")$(get "/v1/decisions/$d_break" "$scratch/break.json")$(get /v1/strip "$scratch/strip-1.json")
if [ "$code" = 200200200 ] && out=$(validate decisions.json getDecision "$scratch/keep.json") && out=$(validate decisions.json getDecision "$scratch/break.json") && out=$(validate strip.json getStrip "$scratch/strip-1.json"); then
  pass "settled: GET of zz-keep1, of zz-break1 and of the strip answer 200 and validate against getDecision and getStrip"
else
  fail "settled: the reads before the presses answered $code: $out"
fi
code=$(post "/v1/decisions/$d_keep/approve" '{"optionId":"keep","amountShown":null}' "$scratch/p-keep.json")
if [ "$code" = 200 ] && [ "$(outcome "$scratch/p-keep.json")" = applied ] && validate decisions.json approveDecision "$scratch/p-keep.json" > /dev/null; then pass "settled: Approve of keep for zz-keep1 answers 200 applied"; else fail "settled: Approve of keep answered $code: $(head -c 300 "$scratch/p-keep.json")"; fi
code=$(post "/v1/decisions/$d_break/approve" "{\"optionId\":\"cancel\",\"amountShown\":$(option_amount "$scratch/break.json" cancel)}" "$scratch/p-break.json")
if [ "$code" = 200 ] && [ "$(outcome "$scratch/p-break.json")" = failed ] && validate decisions.json approveDecision "$scratch/p-break.json" > /dev/null; then pass "failed: Approve of cancel for zz-break1 answers 200 failed"; else fail "failed: Approve of cancel answered $code: $(head -c 300 "$scratch/p-break.json")"; fi
code=$(post "/v1/strip/$j_break/confirm" "{\"amountShown\":$(job_amount "$scratch/strip-1.json" "$j_break")}" "$scratch/c-break.json")
if [ "$code" = 200 ] && [ "$(outcome "$scratch/c-break.json")" = failed ] && validate strip.json confirmJob "$scratch/c-break.json" > /dev/null; then pass "failed: Confirm of the job zz-break1 answers 200 failed"; else fail "failed: Confirm of zz-break1 answered $code: $(head -c 300 "$scratch/c-break.json")"; fi
code=$(post "/v1/strip/$j_all/confirm" "{\"amountShown\":$(job_amount "$scratch/strip-1.json" "$j_all")}" "$scratch/c-all.json")
if [ "$code" = 200 ] && [ "$(outcome "$scratch/c-all.json")" = applied ] && validate strip.json confirmJob "$scratch/c-all.json" > /dev/null; then pass "confirmed: Confirm of the job all answers 200 applied"; else fail "confirmed: Confirm of all answered $code: $(head -c 300 "$scratch/c-all.json")"; fi
if await_states 60 "$d_keep=settled/" "$d_break=failed/action" "$j_break=failed/action" "$j_all=confirmed/" "$d_all=open/"; then
  pass "settled: the records read settled, failed (action), failed (action) and confirmed"
else
  fail "settled: the records read: $snap"
fi

# 5: the condition holds again: Approve of cancel for the decision all deletes zz-test-pol-1.
out=""
code=$(get "/v1/decisions/$d_all" "$scratch/all.json")
if [ "$code" = 200 ] && out=$(validate decisions.json getDecision "$scratch/all.json"); then pass "again: GET of the decision all answers 200 and validates against getDecision"; else fail "again: GET of the decision all answered $code: $out"; fi
code=$(post "/v1/decisions/$d_all/approve" "{\"optionId\":\"cancel\",\"amountShown\":$(option_amount "$scratch/all.json" cancel)}" "$scratch/p-all.json")
if [ "$code" = 200 ] && [ "$(outcome "$scratch/p-all.json")" = applied ] && validate decisions.json approveDecision "$scratch/p-all.json" > /dev/null; then pass "again: Approve of cancel for the decision all answers 200 applied"; else fail "again: Approve of cancel for all answered $code: $(head -c 300 "$scratch/p-all.json")"; fi
gone=$(session << 'LINES' | sed -n 's/^RES gone //p'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.PurchaseOrderLine WHERE uid = 'zz-test-pol-1'") Do r.%Next() Write !,"RES gone ",r.%Get("n")
LINES
)
if [ "$gone" = 0 ]; then pass "again: the line zz-test-pol-1 is gone, so both plug-ins return zz-until1 again"; else fail "again: the line zz-test-pol-1 is still there ($gone)"; fi
if [ "$(gate Recompute)" = applied ]; then pass "again: a recompute through the gate is applied: both plug-ins are asked again with the line gone"; else fail "again: the recompute was not applied"; fi
if [ "$(gate Reconcile)" = applied ]; then pass "again: a reconcile through the gate is applied"; else fail "again: the reconcile was not applied"; fi
await_states 60 "$d_all=settled/" > /dev/null
second=$snap
state_bad=""
for pair in "$d_all=settled/" "$d_keep=settled/" "$d_break=failed/action" "$d_until=withdrawn/" "$j_all=confirmed/" "$j_break=failed/action" "$j_until=withdrawn/"; do
  u=${pair%%=*}
  got="$(field "$second" "$u" 2)/$(field "$second" "$u" 3)"
  [ "$got" = "${pair#*=}" ] || state_bad="$state_bad $u($got)"
done
if [ -z "$state_bad" ]; then pass "again: nothing is open, and no settled, failed, confirmed or withdrawn record came back (settled, settled, failed, withdrawn, confirmed, failed, withdrawn)"; else fail "again: the records read:$state_bad"; fi
issue_bad=""
for u in $all_uids; do
  if [ "$(field "$second" "$u" 4)" = "$(field "$first" "$u" 4)" ] && [ -n "$(field "$first" "$u" 4)" ] && [ "$(field "$second" "$u" 7)" = 1 ]; then :; else
    issue_bad="$issue_bad $u(issue '$(field "$second" "$u" 4)' was '$(field "$first" "$u" 4)', $(field "$second" "$u" 7) issue(s))"
  fi
done
if [ -z "$issue_bad" ]; then pass "again: every record keeps its capture-time issueUid and the product holds exactly one issue for it"; else fail "again: not as at the install:$issue_bad"; fi
out=""
code=$(get /v1/decisions "$scratch/list-1.json")
if [ "$code" = 200 ] && out=$(validate decisions.json listDecisions "$scratch/list-1.json") && [ "$(decision_rows "$scratch/list-1.json")" = "$d_break failed" ]; then
  pass "again: /v1/decisions holds only zz-break1 of the test decisions, marked failed"
else
  fail "again: /v1/decisions answered $code: $(decision_rows "$scratch/list-1.json" | tr '\n' ';') $out"
fi
out=""
code=$(get /v1/strip "$scratch/strip-2.json")
want=$(printf '%s confirmed false\n%s failed false\n' "$j_all" "$j_break" | sort)
if [ "$code" = 200 ] && out=$(validate strip.json getStrip "$scratch/strip-2.json") && [ "$(job_rows "$scratch/strip-2.json")" = "$want" ]; then
  pass "again: /v1/strip holds the job all confirmed with no Confirm and zz-break1 failed, and no zz-until1"
else
  fail "again: /v1/strip answered $code: $(job_rows "$scratch/strip-2.json" | tr '\n' ';') $out"
fi

# 6: the decision log holds what was decided.
out=""
code=$(get /v1/log "$scratch/log-1.json")
entries=$(python3 -I -c 'import json, sys; print(len(json.load(open(sys.argv[1]))["data"]))' "$scratch/log-1.json" 2> /dev/null || echo "?")
if [ "$code" = 200 ] && [ "$entries" != "?" ] && [ "$entries" -ge 1 ] && out=$(validate_log "$scratch/log-1.json"); then pass "log: the decision log holds $entries entries before the reset and validates against listLogEntries"; else fail "log: GET /v1/log answered $code with '$entries' entries: $out"; fi

# 7: the reset brings the saved copy back.
r0=$SECONDS
if bash "$stack" restore --name "$sname" > "$scratch/restore.out" 2>&1; then
  ready=0
  while [ $((SECONDS - r0)) -lt 300 ]; do
    status=$(curl -s -m 20 -o /dev/null -w '%{http_code}' -u sam:ocudocket "$url/v1/status" 2> /dev/null)
    if [ "$status" = 200 ]; then
      ready=1
      break
    fi
    sleep 1
  done
  settled_reset_seconds=$((SECONDS - r0))
  echo "settled_reset_seconds=$settled_reset_seconds"
  if [ "$ready" = 1 ]; then
    third=$(snapshot)
    back_bad=""
    for u in $all_uids; do
      if [ "$(field "$third" "$u" 2)" = open ] && [ "$(field "$third" "$u" 4)" = "$(field "$first" "$u" 4)" ] && [ "$(field "$third" "$u" 5)" = "$(field "$first" "$u" 5)" ] && [ "$(field "$third" "$u" 6)" = "$(field "$first" "$u" 6)" ] && [ "$(field "$third" "$u" 7)" = 1 ]; then :; else
        back_bad="$back_bad $u(now: $(printf '%s\n' "$third" | awk -F'|' -v u="$u" '$1 == u'); at the install: $(printf '%s\n' "$first" | awk -F'|' -v u="$u" '$1 == u'))"
      fi
    done
    if [ -z "$back_bad" ]; then pass "reset: after $settled_reset_seconds s all seven records are open with the issueUid, listedAt and issue status they had after the install"; else fail "reset: not as at the install:$back_bad"; fi
    code=$(get /v1/decisions "$scratch/list-2.json")
    want=$(printf '%s open\n' "$d_all" "$d_break" "$d_keep" "$d_until" | sort)
    if [ "$code" = 200 ] && validate decisions.json listDecisions "$scratch/list-2.json" > /dev/null && [ "$(decision_rows "$scratch/list-2.json")" = "$want" ]; then pass "reset: /v1/decisions lists the four test decisions open, none failed"; else fail "reset: /v1/decisions answered $code: $(decision_rows "$scratch/list-2.json" | tr '\n' ';')"; fi
    code=$(get /v1/strip "$scratch/strip-3.json")
    want=$(printf '%s open true\n' "$j_all" "$j_break" "$j_until" | sort)
    if [ "$code" = 200 ] && validate strip.json getStrip "$scratch/strip-3.json" > /dev/null && [ "$(job_rows "$scratch/strip-3.json")" = "$want" ]; then pass "reset: /v1/strip lists the three test jobs open"; else fail "reset: /v1/strip answered $code: $(job_rows "$scratch/strip-3.json" | tr '\n' ';')"; fi
    code=$(get /v1/log "$scratch/log-2.json")
    entries=$(python3 -I -c 'import json, sys; print(len(json.load(open(sys.argv[1]))["data"]))' "$scratch/log-2.json" 2> /dev/null || echo "?")
    if [ "$code" = 200 ] && [ "$entries" = 0 ] && validate_log "$scratch/log-2.json" > /dev/null; then pass "reset: the decision log holds no entry"; else fail "reset: GET /v1/log answered $code with '$entries' entries"; fi
  else
    fail "reset: the instance did not answer the status call within 300 s after the restore"
  fi
else
  fail "reset: ci/stack.sh restore did not exit 0: $(tail -n 4 "$scratch/restore.out" | tr '\n' ' ')"
fi

bash "$stack" down --name "$sname" > /dev/null 2>&1
if listing=$(bash "$stack" ls 2> /dev/null) && ! printf '%s\n' "$listing" | grep -qw "$sname"; then pass "down: the stack $sname is gone"; else fail "down: the stack $sname is still listed, or the listing failed"; fi

echo "settled_fails=$fails"
[ "$fails" = 0 ]
