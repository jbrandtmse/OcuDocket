#!/usr/bin/env bash
# Tier 3: the stop buying decision on a fresh list, over HTTP, as Sam's screen presses it (Story 12.2). It starts its own stack,
# because a restore must not hit the tier stack (the saved copy is taken once for each install), and it needs only OCD_TIER_ROOT:
# the stack is installed from a release tree that this script assembles from the working tree (the files git tracks and the ones it
# does not ignore), or copies without its .env when OCD_TIER_ROOT is already an assembled tree (ci/tier.sh --from), in which
# release/steps is 0, 1 and 2a (the repository's release/steps keeps 0; the install lists the decision only with step 2a on). None
# of it is committed. The tree is made in a folder of its own (<scratch>/ocd-e122-stopbuy.XXXXXX/e122tree) and the stack has a name of
# its own (stopbuy<pid>); the stack and its volume are taken down at the end, also on a failure. Every figure is read from the tree's
# expected/ files of the install's date (the dataset's figures, formatted here: grouped digits, a dollar sign) and none is written in
# this script. Every press is over HTTP as sam with the header X-OcuDocket-Channel: screen, and every answer validates against the
# contract (listDecisions, getDecision, approveDecision, listLogEntries, listKpiTaskChecks, getNextExpiringTaskCheck,
# getHumidityTaskCheck). The checks, in order:
#   1. install: ci/stack.sh up exits 0 on its first attempt; the decision stop-buying__all is open, has an issue and is listed;
#   2. before: the three task-check calls (/v1/kpis/task-checks, /v1/lots/next-expiring/task-check, /v1/humidity/task-check) read
#      every row as matches, and the lines that read Cancelled are counted;
#   3. press: Approve of cancel with its served amount answers 200 applied and validates against approveDecision;
#   4. answer: the sentence is the rendered cancel.result of the catalog; the one effect line is "Value on order for covered
#      parts", before supply.covered.on-order.value and after stop-buying.after.value (both of expected/); remaining is the
#      decisions-left sentence of what GET /v1/decisions counts; the notice the screen joins (press.notice.done, the sentence, "name:
#      before to after." and remaining) is the string of the story;
#   5. record: the decision reads settled, its issue closed, with one done entry on the screen channel, and GET /v1/log holds one
#      entry for it whose effect lines are the answer's;
#   6. lines: as many lines read Cancelled by SQL as stop-buying.stoppable.lines of expected/ more than before;
#   7. stays: one Recompute and one Reconcile through the gate: the decision is still settled, the kind holds one record and the
#      product holds no new issue;
#   8. task checks: every row of the three calls reads matches, each value as it was before the press;
#   9. reset: ci/stack.sh restore, and once GET /v1/status answers 200 (at most 300 s) the decision is open and listed again with the
#      figures of expected/ (the lines and the money at risk), and the number of canceled lines is what it was before the press.
# A watcher session (ApproveFlowTest.WatchUid, the watcher of ci/tier3/approve.test.sh check 5) starts before check 3's press, and
# the press waits until the watcher is polling. The watcher times the real-kind Approve from its zero, the first poll that sees the
# press record (up to one poll after the record's write, so each reading may be that much under the time since the write):
# stop_buying_approve_start_seconds= (the Approve command's message reaches the change item), stop_buying_before_wait_seconds=
# (from the approve start to the candidate reading settled, where its wait for the issue starts), stop_buying_left_workflow_seconds=
# (the issue's status is no longer the workflow one), stop_buying_after_wait_seconds= (from that to the outcome on the press
# record), stop_buying_outcome_seconds= and stop_buying_outside_wait_seconds= (from zero to the outcome, less the wait: settled
# plus after-wait, which is the approve start plus before-wait plus after-wait), and one stop_buying_watch line for each event
# the watcher saw. The readings are printed and bound by nothing. The timing check fails only when a reading is missing or cannot
# be trusted: the press mark or the queue mark was not read, the watcher was not polling before the press, the watcher saw no
# press or no end, or the approve start or the outside seconds is - (not read; the other four readings are read with them).
# It prints stop_buying_seconds= (the whole run, install and restore included), the six timing lines and the stop_buying_watch
# lines above, and stop_buying_fails=<n>; it exits non-zero when n > 0.
set -u

root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-e122-stopbuy.XXXXXX") || exit 1
sname="stopbuy$$"
tree="$scratch/e122tree"
uid=stop-buying__all
flow=OcuDocket.Test.Tier3.Flow.ApproveFlowTest
dataset=supplied
as_of=2026-12-11
cd "$root" || exit 1
t_start=$SECONDS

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

# The release tree with the steps: the working tree assembled when the root is a git checkout, else a copy of the root, which
# ci/tier.sh --from gives as an assembled tree.
if [ -e "$root/.git" ]; then
  index="$scratch/index"
  tree_id=$(GIT_INDEX_FILE="$index" sh -c 'git read-tree HEAD && git add -A && git write-tree') || tree_id=""
  if [ -z "$tree_id" ] || ! bash "$root/ci/release-tree.sh" "$tree" --ref "$tree_id" > "$scratch/tree.log" 2>&1; then
    echo "FAIL tree: the release tree of the working tree could not be assembled"
    tail -n 5 "$scratch/tree.log" 2> /dev/null
    echo "stop_buying_fails=1"
    exit 1
  fi
elif ! { mkdir -p "$tree" && (cd "$root" && tar -cf - --exclude=./.env .) | (cd "$tree" && tar -xf -); }; then
  echo "FAIL tree: the assembled tree $root could not be copied"
  echo "stop_buying_fails=1"
  exit 1
fi
printf '0\n1\n2a\n' > "$tree/release/steps"

# session: the lines on stdin in an SC session of this script's stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$sname" SC | LC_ALL=C tr -d '\r' | LC_ALL=C grep '^RES '; }

# get <path> <file>: GET as sam on the screen channel; prints the HTTP status.
get() { curl -s -m 30 -o "$2" -w '%{http_code}' -u sam:ocudocket -H 'X-OcuDocket-Channel: screen' "$url$1" 2> /dev/null; }

# post <path> <body> <file>: POST as sam on the screen channel; prints the HTTP status.
post() { curl -s -m 70 -o "$3" -w '%{http_code}' -u sam:ocudocket -X POST -H 'Content-Type: application/json' -H 'X-OcuDocket-Channel: screen' -d "$2" "$url$1" 2> /dev/null; }

# validate <contract file> <operation> <file>: succeeds, or prints the first lines of the contract check.
validate() {
  local out
  if out=$(python3 -I "$root/ci/contract.py" validate "contract/$1" "$2" 200 "$3" "$root" 2>&1); then return 0; fi
  printf '%s\n' "$out" | head -n 2 | tr '\n' ' '
  return 1
}

# jq <file> <python expression of d>: prints the value of the expression over the JSON of the file.
jq() { python3 -I -c 'import json, sys; d = json.load(open(sys.argv[1])); print(eval(sys.argv[2]))' "$1" "$2" 2> /dev/null; }

# expected <owner> <name>: a figure of expected/<dataset>/<as-of>/<owner>.json, read from the tree's file.
expected() { python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["figures"][sys.argv[2]])' "$tree/expected/$dataset/$as_of/$1.json" "$2"; }

# snapshot: "<state>|<cause>|<issueUid>|<listedAt>|<records of the kind>|<issues the product holds>" of the decision's record.
snapshot() {
  session << 'LINES' | sed -n 's/^RES rec //p'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT state, cause, issueUid, listedAt FROM SC_Data.OcuCandidate WHERE uid = ?","stop-buying__all") Set f=r.%Next() Set k=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.OcuCandidate WHERE kind = ?","stop-buying") Do k.%Next() Set i=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.Issue") Do i.%Next() Write !,"RES rec ",$Select(f:r.%Get("state")_"|"_r.%Get("cause")_"|"_r.%Get("issueUid")_"|"_r.%Get("listedAt"),1:"missing|||"),"|",k.%Get("n"),"|",i.%Get("n")
LINES
}

# canceled: the number of purchase order lines whose status reads Cancelled.
canceled() {
  session << 'LINES' | sed -n 's/^RES canceled //p'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.PurchaseOrderLine WHERE status = ?","Cancelled") Do r.%Next() Write !,"RES canceled ",r.%Get("n")
LINES
}

# watched <event>: the seconds of the event in the watcher's output, or - when it did not happen. The event left-workflow also
# counts when the watcher wrote it as left-workflow-unseen (the issue's first read already was another status).
watched() { awk -v event="$1" '$1 == "RES" && $2 == "watch" && ($3 == event || $3 == event "-unseen") { print $4; found = 1; exit } END { if (!found) print "-" }' "$scratch/watch.out"; }

# between <from> <to>: the seconds from one reading to the other, or - when either is missing.
between() { python3 -I -c 'import sys; a, b = sys.argv[1:3]; print("-" if "-" in (a, b) else "%.3f" % (float(b) - float(a)))' "$1" "$2"; }

# field <snapshot> <n>: the nth field.
field() { printf '%s\n' "$1" | awk -F'|' -v n="$2" '{ print $n }'; }

# gate <Recompute|Reconcile>: sends the command through the gate in a session; prints its outcome.
gate() {
  session << LINES | sed -n 's/^RES sent //p'
Set sc=##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.$1).%New(), .outcome, 120) Write !,"RES sent ",\$Select(\$System.Status.IsOK(sc)&&\$IsObject(\$Get(outcome)): outcome.Outcome, 1: "error")
LINES
}

# facts: the line "<uid> <state> <issue status> <entries> <channel/result>" of the decision (the stage's own helper).
facts() {
  session << LINES | sed -n 's/^RES //p'
Do ##class($flow).Facts("$uid")
LINES
}

# decision_listed <list file>: "<state>" of the decision in the list, or nothing.
decision_listed() {
  python3 -I -c '
import json, sys
for group in json.load(open(sys.argv[1]))["data"]["groups"]:
    for row in group["decisions"]:
        if row["uid"] == sys.argv[2]:
            print(row["state"])
' "$1" "$uid"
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

# checks <prefix>: reads the three task-check calls into <prefix>-*.json and prints "<http statuses>" and, in <prefix>.rows, one
# line "<source>|<task>|<checked>|<now>|<mark>" for each row of each call.
checks() {
  local a b c
  a=$(get /v1/kpis/task-checks "$scratch/$1-kpis.json")
  b=$(get /v1/lots/next-expiring/task-check "$scratch/$1-lots.json")
  c=$(get /v1/humidity/task-check "$scratch/$1-humidity.json")
  echo "$a $b $c"
  python3 -I - "$scratch/$1-kpis.json" "$scratch/$1-lots.json" "$scratch/$1-humidity.json" > "$scratch/$1.rows" << 'PY'
import json
import sys

kpis = json.load(open(sys.argv[1]))["data"]
lots = [json.load(open(sys.argv[2]))["data"]]
humidity = [json.load(open(sys.argv[3]))["data"]["check"]]
for source, found in (("kpis", kpis), ("lots", lots), ("humidity", humidity)):
    for check in found:
        for row in check["rows"]:
            print("%s|%s|%s|%s|%s" % (source, check["task"], row["checked"], json.dumps(row["now"], sort_keys=True), row.get("mark")))
PY
}

# 1: the install.
t0=$SECONDS
bash "$stack" up --name "$sname" --from "$tree" > "$scratch/up.log" 2>&1
up_rc=$?
install_seconds=$((SECONDS - t0))
echo "stop_buying_install_seconds=$install_seconds"
if [ "$up_rc" = 0 ]; then
  pass "install: ci/stack.sh up exited 0 with steps 0, 1 and 2a, after $install_seconds s"
  attempt=$(sed -n 's/^attempt=//p' "$scratch/up.log" | tail -n 1)
  if [ "$attempt" != 1 ]; then fail "install: the stack's install did not pass on its first attempt (attempt=${attempt:-none})"; fi
else
  fail "install: ci/stack.sh up exited $up_rc; its last lines follow"
  tail -n 25 "$scratch/up.log"
  echo "stop_buying_fails=$fails"
  exit 1
fi
url=$(bash "$stack" info --name "$sname" | sed -n 's/^url=//p')

first=$(snapshot)
if [ "$(field "$first" 1)" = open ] && [ -n "$(field "$first" 3)" ] && [ -n "$(field "$first" 4)" ] && [ "$(field "$first" 5)" = 1 ]; then
  pass "listed: the decision $uid is open, holds an issueUid and a listedAt, and is the kind's one record"
else
  fail "listed: the record reads: $first"
  echo "stop_buying_fails=$fails"
  exit 1
fi
out=""
code=$(get /v1/decisions "$scratch/list-0.json")
if [ "$code" = 200 ] && out=$(validate decisions.json listDecisions "$scratch/list-0.json") && [ "$(decision_listed "$scratch/list-0.json")" = open ]; then
  pass "listed: GET /v1/decisions validates against listDecisions and lists the decision open"
else
  fail "listed: GET /v1/decisions answered $code: $out"
fi

# 2: before.
canceled_before=$(canceled)
statuses=$(checks before)
if [ "$statuses" = "200 200 200" ] && [ -s "$scratch/before.rows" ] && ! grep -qv '|matches$' "$scratch/before.rows" \
  && validate kpis.json listKpiTaskChecks "$scratch/before-kpis.json" > /dev/null && validate lots.json getNextExpiringTaskCheck "$scratch/before-lots.json" > /dev/null \
  && validate humidity.json getHumidityTaskCheck "$scratch/before-humidity.json" > /dev/null; then
  pass "before: the three task-check calls answer 200, validate, and read every one of their $(wc -l < "$scratch/before.rows" | tr -d ' ') rows as matches"
else
  fail "before: the task checks answered $statuses and read: $(head -n 5 "$scratch/before.rows" 2> /dev/null | tr '\n' ' ')"
fi
if [ -n "$canceled_before" ]; then pass "before: $canceled_before purchase order lines read Cancelled"; else fail "before: the canceled lines could not be counted"; fi

# 3: press cancel with the served amount.
lines=$(expected stop-buying stop-buying.stoppable.lines)
value=$(expected stop-buying stop-buying.stoppable.value)
after_value=$(expected stop-buying stop-buying.after.value)
on_order=$(expected step-2a-engine supply.covered.on-order.value)
if [ -z "$lines" ] || [ -z "$value" ] || [ -z "$after_value" ] || [ -z "$on_order" ]; then fail "press: the expected figures could not be read"; fi
out=""
code=$(get "/v1/decisions/$uid" "$scratch/decision-0.json")
if [ "$code" = 200 ] && out=$(validate decisions.json getDecision "$scratch/decision-0.json"); then pass "press: GET of the decision answers 200 and validates against getDecision"; else fail "press: GET of the decision answered $code: $out"; fi
amount=$(option_amount "$scratch/decision-0.json" cancel)
marks=$(session <<LINES | sed -n 's/^RES marks //p'
Write !,"RES marks ",##class($flow).LastPressId()," ",##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
LINES
)
read -r press_mark queue_mark <<< "$marks"
if [ -z "${press_mark:-}" ] || [ -z "${queue_mark:-}" ]; then fail "timing: the press mark and the queue mark were not read: ${marks:-no answer}"; fi
session > "$scratch/watch.out" 2>&1 <<LINES &
Do ##class($flow).WatchUid("$uid", ${press_mark:-0}, ${queue_mark:-0}, 75, 1)
LINES
watcher=$!
polling=0
for _ in $(seq 1 30); do
  polling=$(session <<LINES | sed -n 's/^RES watching //p'
Write !,"RES watching ",+\$Get(^OcuDocketTierApprove("watching"))
LINES
)
  [ "$polling" = 1 ] && break
done
if [ "$polling" != 1 ]; then fail "timing: the watcher was not polling before the press"; fi
code=$(post "/v1/decisions/$uid/approve" "{\"optionId\":\"cancel\",\"amountShown\":$amount}" "$scratch/p-cancel.json")
if [ "$code" = 200 ] && [ "$(jq "$scratch/p-cancel.json" 'd["data"]["outcome"]')" = applied ] && validate decisions.json approveDecision "$scratch/p-cancel.json" > /dev/null; then
  pass "press: Approve of cancel with $amount answers 200 applied and validates against approveDecision"
else
  fail "press: Approve of cancel answered $code: $(head -c 400 "$scratch/p-cancel.json")"
fi

# 4: the answer, and the notice the screen joins from it.
python3 -I "$root/ci/catalogs.py" dump "$root" > "$scratch/catalog.json" 2> /dev/null
out=""
code=$(get /v1/decisions "$scratch/list-1.json")
if [ "$code" = 200 ] && validate decisions.json listDecisions "$scratch/list-1.json" > /dev/null && out=$(python3 -I - "$scratch/p-cancel.json" "$scratch/list-1.json" "$scratch/catalog.json" "$lines" "$on_order" "$after_value" << 'PY'
import json
import sys
from decimal import Decimal

answer = json.load(open(sys.argv[1]))["data"]
count = json.load(open(sys.argv[2]))["data"]["count"]
catalog = json.load(open(sys.argv[3]))
lines = int(sys.argv[4])
bad = []


def money(text):
    return "${:,.2f}".format(Decimal(text))


noun = catalog["stop-buying.line.one" if lines == 1 else "stop-buying.line.many"]
sentence = catalog["stop-buying.option.cancel.result"].replace("{lines}", "{:,} {}".format(lines, noun))
if answer["sentence"] != sentence:
    bad.append("the sentence is %r, not the rendered cancel.result %r" % (answer["sentence"], sentence))
effect = [(line["name"], line["before"]["text"], line["after"]["text"], line["before"]["value"], line["after"]["value"]) for line in answer["effect"]]
want = [(catalog["stop-buying.effect.on-order"], money(sys.argv[5]), money(sys.argv[6]), "{:.2f}".format(Decimal(sys.argv[5])), "{:.2f}".format(Decimal(sys.argv[6])))]
if effect != want:
    bad.append("the effect is %r, not %r" % (effect, want))
left = int(count["value"])
if left == 0:
    remaining = catalog["decisions.left.none"]
elif left == 1:
    remaining = catalog["decisions.left.one"]
else:
    remaining = catalog["decisions.left.many"].replace("{n}", "{:,}".format(left))
if answer["remaining"] == "" or answer["remaining"] != remaining:
    bad.append("remaining is %r, not %r" % (answer["remaining"], remaining))
joined = " ".join([catalog["press.notice.done"], answer["sentence"]] + [catalog["press.notice.effect"].replace("{name}", name).replace("{before}", before).replace("{after}", after) for name, before, after, _, _ in effect] + [answer["remaining"]])
story = "Done. You canceled %d purchase order lines. Value on order for covered parts: %s \u2192 %s. %s" % (lines, money(sys.argv[5]), money(sys.argv[6]), remaining)
if joined != story:
    bad.append("the notice is %r, not %r" % (joined, story))
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
); then
  pass "answer: the sentence, the one effect line ($(jq "$scratch/p-cancel.json" 'd["data"]["effect"][0]["before"]["text"]') to $(jq "$scratch/p-cancel.json" 'd["data"]["effect"][0]["after"]["text"]')), the remaining sentence and the notice the screen joins are the story's"
else
  fail "answer: the list answered $code and the check says: $out"
fi

# 5: the record, polled until the issue is closed, and the log.
settled=""
for tries in $(seq 1 20); do
  settled=$(facts)
  case "$settled" in *" settled closed 1 screen/done") break ;; esac
  sleep 2
done
case "$settled" in
  *" settled closed 1 screen/done") pass "record: the decision reads settled, its issue closed, with one done entry on the screen channel" ;;
  *) fail "record: the decision reads: $settled" ;;
esac
# The watcher ends at the outcome and the closed issue, or after 75 seconds. Its readings are printed and recorded, not bounded.
wait "$watcher"
approve_start=$(watched approve-start)
settled_at=$(watched settled)
left=$(watched left-workflow)
outcome_at=$(watched outcome)
after_wait=$(between "$left" "$outcome_at")
outside=$(python3 -I -c 'import sys; a, b = sys.argv[1:3]; print("-" if "-" in (a, b) else "%.3f" % (float(a) + float(b)))' "$settled_at" "$after_wait")
echo "stop_buying_approve_start_seconds=$approve_start"
echo "stop_buying_before_wait_seconds=$(between "$approve_start" "$settled_at")"
echo "stop_buying_left_workflow_seconds=$left"
echo "stop_buying_after_wait_seconds=$after_wait"
echo "stop_buying_outcome_seconds=$outcome_at"
echo "stop_buying_outside_wait_seconds=$outside"
grep '^RES watch ' "$scratch/watch.out" | sed 's/^RES watch /stop_buying_watch /'
if grep -q '^RES watch press ' "$scratch/watch.out" && grep -q '^RES watch end ' "$scratch/watch.out" && [ -n "$approve_start" ] && [ "$approve_start" != - ] && [ -n "$outside" ] && [ "$outside" != - ]; then
  pass "timing: the Approve's seconds before its wait, after it and outside it were read"
else
  fail "timing: the Approve's timing was not read: $(head -c 300 "$scratch/watch.out" | tr '\r\n' '  ')"
fi
out=""
code=$(get /v1/log "$scratch/log-1.json")
if [ "$code" = 200 ] && validate log.json listLogEntries "$scratch/log-1.json" > /dev/null && out=$(python3 -I - "$scratch/log-1.json" "$scratch/p-cancel.json" "$uid" << 'PY'
import json
import sys

entries = json.load(open(sys.argv[1]))["data"]
answer = json.load(open(sys.argv[2]))["data"]
mine = [entry for entry in entries if entry["decision"] == sys.argv[3]]
if len(mine) != 1:
    print("the log holds %d entries of the decision" % len(mine))
    sys.exit(1)
entry = mine[0]
if entry["figures"] != answer["effect"] or entry["result"] != "done" or entry["id"] != answer["logEntry"]:
    print("the entry reads %r, the answer %r" % (entry, answer))
    sys.exit(1)
print("ok")
PY
); then
  pass "log: the log holds the one entry of the decision, done, with the effect of the answer"
else
  fail "log: GET /v1/log answered $code: $out"
fi

# 6: the lines, by SQL.
canceled_after=$(canceled)
if [ -n "$canceled_before" ] && [ -n "$canceled_after" ] && [ $((canceled_after - canceled_before)) = "$lines" ]; then
  pass "lines: $lines more purchase order lines read Cancelled ($canceled_before to $canceled_after)"
else
  fail "lines: the lines reading Cancelled went from '$canceled_before' to '$canceled_after', not $lines more"
fi

# 7: a recompute and a reconcile leave it settled.
second=$(snapshot)
if [ "$(gate Recompute)|$(gate Reconcile)" = 'applied|applied' ]; then pass "stays: one recompute and one reconcile through the gate are applied"; else fail "stays: the recompute or the reconcile was not applied"; fi
third=$(snapshot)
for tries in $(seq 1 10); do
  sleep 2
  later=$(snapshot)
  if [ "$later" = "$third" ]; then break; fi
  third=$later
done
if [ "$(field "$third" 1)" = settled ] && [ "$(field "$third" 3)" = "$(field "$second" 3)" ] && [ "$(field "$third" 5)" = 1 ] && [ "$(field "$third" 6)" = "$(field "$second" 6)" ]; then
  pass "stays: the decision is still settled, the kind holds one record and the product holds no new issue"
else
  fail "stays: before: $second, after: $third"
fi

# 8: the task checks.
statuses=$(checks after)
if [ "$statuses" = "200 200 200" ] && [ -s "$scratch/after.rows" ] && ! grep -qv '|matches$' "$scratch/after.rows" && cmp -s "$scratch/before.rows" "$scratch/after.rows" \
  && validate kpis.json listKpiTaskChecks "$scratch/after-kpis.json" > /dev/null && validate lots.json getNextExpiringTaskCheck "$scratch/after-lots.json" > /dev/null \
  && validate humidity.json getHumidityTaskCheck "$scratch/after-humidity.json" > /dev/null; then
  pass "task checks: every row of the three calls still reads matches, with its value as before the press"
else
  fail "task checks: the calls answered $statuses; the rows that differ from before: $(diff "$scratch/before.rows" "$scratch/after.rows" | head -n 6 | tr '\n' ' ')"
fi

# 9: the reset brings the decision back open, with no line canceled.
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
  echo "stop_buying_reset_seconds=$((SECONDS - r0))"
  if [ "$ready" = 1 ]; then
    fourth=$(snapshot)
    out=""
    code=$(get /v1/decisions "$scratch/list-2.json")
    codeb=$(get "/v1/decisions/$uid" "$scratch/decision-1.json")
    if [ "$(field "$fourth" 1)" = open ] && [ -n "$(field "$fourth" 4)" ] && [ "$code" = 200 ] && [ "$(decision_listed "$scratch/list-2.json")" = open ] && out=$(validate decisions.json listDecisions "$scratch/list-2.json") && [ "$codeb" = 200 ] && out=$(validate decisions.json getDecision "$scratch/decision-1.json"); then
      pass "reset: the decision is open and listed again"
    else
      fail "reset: the record reads $fourth, the list answered $code and the decision $codeb: $out"
    fi
    if out=$(python3 -I - "$scratch/decision-1.json" "$lines" "$value" << 'PY'
import json
import sys
from decimal import Decimal

decision = json.load(open(sys.argv[1]))["data"]
lines, value = int(sys.argv[2]), Decimal(sys.argv[3])
bad = []
if Decimal(decision["moneyAtRisk"]["value"]) != value:
    bad.append("the money at risk is %s" % decision["moneyAtRisk"]["value"])
text = " ".join(fact["sentence"] for fact in decision["facts"])
for want in ("{:,} purchase order lines".format(lines), "${:,.2f}".format(value)):
    if want not in text:
        bad.append("the facts lack %r" % want)
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
    ); then
      pass "reset: the served figures are those of expected/ ($lines lines, $value)"
    else
      fail "reset: $out"
    fi
    canceled_end=$(canceled)
    if [ "$canceled_end" = "$canceled_before" ]; then pass "reset: no line reads Cancelled that did not before the press ($canceled_end)"; else fail "reset: $canceled_end lines read Cancelled, and $canceled_before did before the press"; fi
  else
    fail "reset: the instance did not answer the status call within 300 s after the restore"
  fi
else
  fail "reset: ci/stack.sh restore did not exit 0: $(tail -n 4 "$scratch/restore.out" | tr '\n' ' ')"
fi

bash "$stack" down --name "$sname" > /dev/null 2>&1
if listing=$(bash "$stack" ls 2> /dev/null) && printf '%s\n' "$listing" | grep -q '^NAME' && ! printf '%s\n' "$listing" | grep -qw "$sname"; then pass "down: the stack $sname is gone"; else fail "down: the stack $sname is still listed, or the listing failed"; fi

echo "stop_buying_seconds=$((SECONDS - t_start))"
echo "stop_buying_fails=$fails"
[ "$fails" = 0 ]
