#!/usr/bin/env bash
# Tier 3: the short today decision on a fresh list, over HTTP, as Sam's screen presses it (Story 23.2). It starts its own stack, because a
# restore must not hit the tier stack (the saved copy is taken once for each install), and it needs only OCD_TIER_ROOT: the stack is
# installed from a release tree that this script assembles from the working tree (the files git tracks and the ones it does not ignore),
# or copies without its .env when OCD_TIER_ROOT is already an assembled tree (ci/tier.sh --from). Step 3 is switched on through the
# stack's configuration (--env OCUDOCKET_STEPS='1 2a 3', AD-23); the tree's release/steps is not edited. The tree is made in a folder of
# its own (<scratch>/ocd-e232-shorttoday.XXXXXX/e232tree) and the stack has a name of its own (shorttoday<pid>); the stack and its volume
# are taken down at the end, also on a failure. Every figure is read from the tree's expected/ files of the install's date (the dataset's
# figures, formatted here: grouped digits) and none is written in this script. Every press is over HTTP as sam with the header
# X-OcuDocket-Channel: screen, and every answer validates against the contract (listDecisions, getDecision, approveDecision,
# listLogEntries). The checks, in order:
#   1. install: ci/stack.sh up exits 0 on its first attempt; the decision short-today__<part> is open, has an issue and is listed;
#   2. asks first: the decision serves asksFirst false on both options, and both have no amount;
#   3. press: Approve of by-revenue with no amount answers 200 applied and validates against approveDecision;
#   4. answer: the sentence is the rendered by-revenue .result of the catalog (the pack list is recorded, the figures of expected/);
#      remaining is the decisions-left sentence of what GET /v1/decisions counts; the notice the screen joins (press.notice.done, the
#      sentence and remaining) is "Done. " + the sentence + " " + remaining;
#   5. record: the decision is no longer in GET /v1/decisions, reads settled, its issue closed, with one done entry on the screen channel;
#   6. chased: the one shipment that holds a chased time reads, through SQL and through the data API, the instant of the log entry;
#   7. pack list: GET /v1/log holds one entry for the decision whose record.packList holds the by-revenue counts of expected/ under
#      the headings "Candy Canes (12 ct) needed" and "Revenue per unit of Candy Canes (12 ct)" (columns.units, columns.revenuePerUnit) and
#      validates against listLogEntries, and GET /v1/decisions/<uid> serves the same record (the "See the pack list" link of the log);
#   8. stays: one Recompute and one Reconcile through the gate: the decision is still settled, the kind holds one record and the
#      product holds no new issue (AD-27);
#   9. reset: ci/stack.sh restore, and once GET /v1/status answers 200 (at most 300 s) the decision is open and listed again and no
#      shipment holds a chased time.
# It prints short_today_seconds= (the whole run, install and restore included) and short_today_fails=<n>; it exits non-zero when n > 0.
set -u

root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-e232-shorttoday.XXXXXX") || exit 1
sname="shorttoday$$"
tree="$scratch/e232tree"
kind=short-today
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

# The release tree: the working tree assembled when the root is a git checkout, else a copy of the root, which ci/tier.sh --from gives
# as an assembled tree.
if [ -e "$root/.git" ]; then
  index="$scratch/index"
  tree_id=$(GIT_INDEX_FILE="$index" sh -c 'git read-tree HEAD && git add -A && git write-tree') || tree_id=""
  if [ -z "$tree_id" ] || ! bash "$root/ci/release-tree.sh" "$tree" --ref "$tree_id" > "$scratch/tree.log" 2>&1; then
    echo "FAIL tree: the release tree of the working tree could not be assembled"
    tail -n 5 "$scratch/tree.log" 2> /dev/null
    echo "short_today_fails=1"
    exit 1
  fi
elif ! { mkdir -p "$tree" && (cd "$root" && tar -cf - --exclude=./.env .) | (cd "$tree" && tar -xf -); }; then
  echo "FAIL tree: the assembled tree $root could not be copied"
  echo "short_today_fails=1"
  exit 1
fi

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

part=$(expected step-3-engine short-today.parts)
uid="${kind}__$part"
lower=$(printf '%s' "$part" | tr '[:upper:]' '[:lower:]')
fig() { expected "$kind" "$kind.$lower.$1"; }

# snapshot: "<state>|<cause>|<issueUid>|<listedAt>|<records of the kind>|<issues the product holds>" of the decision's record.
snapshot() {
  session << LINES | sed -n 's/^RES rec //p'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT state, cause, issueUid, listedAt FROM SC_Data.OcuCandidate WHERE uid = ?","$uid") Set f=r.%Next() Set k=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.OcuCandidate WHERE kind = ?","$kind") Do k.%Next() Set i=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.Issue") Do i.%Next() Write !,"RES rec ",\$Select(f:r.%Get("state")_"|"_r.%Get("cause")_"|"_r.%Get("issueUid")_"|"_r.%Get("listedAt"),1:"missing|||"),"|",k.%Get("n"),"|",i.%Get("n")
LINES
}

# chased: "<count of shipments that hold a chased time>|<uid of the first>|<its chased time through SQL>|<its chased time through the data API>".
chased() {
  session << 'LINES' | sed -n 's/^RES chased //p'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT uid, ocuChasedTime FROM SC_Data.SupplyShipment WHERE ocuChasedTime IS NOT NULL ORDER BY uid") Set n=0,u="",s="" While r.%Next() { Set n=n+1 If n=1 Set u=r.%Get("uid"),s=r.%Get("ocuChasedTime") } Set g=""
If u'="" Do ##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf("SupplyShipment"),u,.rec) Set g=rec.%Get("ocuChasedTime")
Write !,"RES chased ",n,"|",u,"|",s,"|",g
LINES
}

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

# 1: the install, with step 3 on through the stack's configuration.
t0=$SECONDS
bash "$stack" up --name "$sname" --from "$tree" --env 'OCUDOCKET_STEPS=1 2a 3' > "$scratch/up.log" 2>&1
up_rc=$?
install_seconds=$((SECONDS - t0))
echo "short_today_install_seconds=$install_seconds"
if [ "$up_rc" = 0 ]; then
  pass "install: ci/stack.sh up exited 0 with step 3 on through the configuration, after $install_seconds s"
  attempt=$(sed -n 's/^attempt=//p' "$scratch/up.log" | tail -n 1)
  if [ "$attempt" != 1 ]; then fail "install: the stack's install did not pass on its first attempt (attempt=${attempt:-none})"; fi
else
  fail "install: ci/stack.sh up exited $up_rc; its last lines follow"
  tail -n 25 "$scratch/up.log"
  echo "short_today_fails=$fails"
  exit 1
fi
url=$(bash "$stack" info --name "$sname" | sed -n 's/^url=//p')

first=$(snapshot)
if [ "$(field "$first" 1)" = open ] && [ -n "$(field "$first" 3)" ] && [ -n "$(field "$first" 4)" ] && [ "$(field "$first" 5)" = 1 ]; then
  pass "listed: the decision $uid is open, holds an issueUid and a listedAt, and is the kind's one record"
else
  fail "listed: the record reads: $first"
  echo "short_today_fails=$fails"
  exit 1
fi
out=""
code=$(get /v1/decisions "$scratch/list-0.json")
if [ "$code" = 200 ] && out=$(validate decisions.json listDecisions "$scratch/list-0.json") && [ "$(decision_listed "$scratch/list-0.json")" = open ]; then
  pass "listed: GET /v1/decisions validates against listDecisions and lists the decision open"
else
  fail "listed: GET /v1/decisions answered $code: $out"
fi
if [ "$(chased | awk -F'|' '{ print $1 }')" = 0 ]; then pass "before: no shipment holds a chased time"; else fail "before: a shipment holds a chased time: $(chased)"; fi

# 2: neither option asks first.
out=""
code=$(get "/v1/decisions/$uid" "$scratch/decision-0.json")
if [ "$code" = 200 ] && out=$(validate decisions.json getDecision "$scratch/decision-0.json") && out=$(python3 -I - "$scratch/decision-0.json" << 'PY'
import json
import sys

options = json.load(open(sys.argv[1]))["data"]["options"]
bad = ["%s asksFirst %r amount %r" % (one["id"], one["asksFirst"], one["amount"]) for one in options if one["asksFirst"] is not False or one["amount"] is not None]
ids = sorted(one["id"] for one in options)
if ids != ["by-revenue", "oldest-first"]:
    bad.append("the options are %r" % ids)
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
); then
  pass "asks first: GET of the decision validates against getDecision, and both options serve asksFirst false with no amount"
else
  fail "asks first: GET of the decision answered $code: $out"
fi

# 3: press by-revenue with no amount.
code=$(post "/v1/decisions/$uid/approve" '{"optionId":"by-revenue","amountShown":null}' "$scratch/p-pack.json")
if [ "$code" = 200 ] && [ "$(jq "$scratch/p-pack.json" 'd["data"]["outcome"]')" = applied ] && validate decisions.json approveDecision "$scratch/p-pack.json" > /dev/null; then
  pass "press: Approve of by-revenue with no amount answers 200 applied and validates against approveDecision"
else
  fail "press: Approve of by-revenue answered $code: $(head -c 400 "$scratch/p-pack.json")"
fi

# 4: the answer, and the notice the screen joins from it (the sentence is compared with the catalog's text and with the story's words).
ship=$(fig by-revenue.ship)
wait_lines=$(fig by-revenue.wait)
chased_shipments=$(fig chased.shipments)
python3 -I "$root/ci/catalogs.py" dump "$root" > "$scratch/catalog.json" 2> /dev/null
out=""
code=$(get /v1/decisions "$scratch/list-1.json")
if [ "$code" = 200 ] && validate decisions.json listDecisions "$scratch/list-1.json" > /dev/null && out=$(python3 -I - "$scratch/p-pack.json" "$scratch/list-1.json" "$scratch/catalog.json" "$lower" "$ship" "$wait_lines" "$chased_shipments" << 'PY'
import json
import sys

answer = json.load(open(sys.argv[1]))["data"]
count = json.load(open(sys.argv[2]))["data"]["count"]
catalog = json.load(open(sys.argv[3]))
part, ship, wait, chased = sys.argv[4], int(sys.argv[5]), int(sys.argv[6]), int(sys.argv[7])
bad = []
lines = "{:,} {}".format(ship, catalog["short-today.line.one" if ship == 1 else "short-today.line.many"])
shipments = "{:,} {}".format(chased, catalog["short-today.chased.one" if chased == 1 else "short-today.chased.many"])
sentence = (
    catalog["short-today.option.by-revenue.result"]
    .replace("{part}", catalog["short-today.%s.one" % part])
    .replace("{ship}", lines)
    .replace("{wait}", "{:,}".format(wait))
    .replace("{chased}", shipments)
)
if answer["sentence"] != sentence:
    bad.append("the sentence is %r, not the rendered by-revenue result %r" % (answer["sentence"], sentence))
story_lines = "{:,} {}".format(ship, "line" if ship == 1 else "lines")
story_shipments = "{:,} {}".format(chased, "overdue shipment is" if chased == 1 else "overdue shipments are")
told = "You chose to pack first the orders that earn the most per unit of Candy Canes (12 ct). The pack list is recorded: %s ship, %d wait. %s marked as chased." % (story_lines, wait, story_shipments)
if answer["sentence"] != told:
    bad.append("the sentence is %r, not the story's %r" % (answer["sentence"], told))
if answer["effect"] != []:
    bad.append("the effect is %r, not no line" % (answer["effect"],))
left = int(count["value"])
if left == 0:
    remaining = catalog["decisions.left.none"]
elif left == 1:
    remaining = catalog["decisions.left.one"]
else:
    remaining = catalog["decisions.left.many"].replace("{n}", "{:,}".format(left))
if answer["remaining"] == "" or answer["remaining"] != remaining:
    bad.append("remaining is %r, not %r" % (answer["remaining"], remaining))
joined = " ".join([catalog["press.notice.done"], answer["sentence"]] + [catalog["press.notice.effect"].replace("{name}", line["name"]) for line in answer["effect"]] + [answer["remaining"]])
story = "Done. " + sentence + " " + remaining
if joined != story:
    bad.append("the notice is %r, not %r" % (joined, story))
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
); then
  pass "answer: the sentence ($(jq "$scratch/p-pack.json" 'd["data"]["sentence"]')), the remaining sentence and the notice the screen joins are the story's"
else
  fail "answer: the list answered $code and the check says: $out"
fi

# 5: the record, polled until the issue is closed, and the list.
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
code=$(get /v1/decisions "$scratch/list-2.json")
if [ "$code" = 200 ] && validate decisions.json listDecisions "$scratch/list-2.json" > /dev/null && [ -z "$(decision_listed "$scratch/list-2.json")" ]; then
  pass "record: the decision is no longer in GET /v1/decisions"
else
  fail "record: GET /v1/decisions answered $code and lists the decision as '$(decision_listed "$scratch/list-2.json")'"
fi

# 6: the chased shipment, by SQL and through the data API.
code=$(get /v1/log "$scratch/log-1.json")
entry_at=$(python3 -I -c '
import json, sys
mine = [entry for entry in json.load(open(sys.argv[1]))["data"] if entry["decision"] == sys.argv[2]]
print(mine[0]["at"] if len(mine) == 1 else "")
' "$scratch/log-1.json" "$uid")
found=$(chased)
if [ "$code" = 200 ] && [ -n "$entry_at" ] && [ "$(field "$found" 1)" = "$chased_shipments" ] && [ "$(field "$found" 3)" = "$entry_at" ] && [ "$(field "$found" 4)" = "$entry_at" ]; then
  pass "chased: $chased_shipments shipment holds a chased time, and SQL and the data API read the log entry's instant $entry_at"
else
  fail "chased: the shipments read '$found' and the log entry's instant is '$entry_at' (GET /v1/log answered $code)"
fi

# 7: the pack list, in the log and in the settled read.
code_decision=$(get "/v1/decisions/$uid" "$scratch/decision-1.json")
out=""
if [ "$code" = 200 ] && validate log.json listLogEntries "$scratch/log-1.json" > /dev/null && [ "$code_decision" = 200 ] && validate decisions.json getDecision "$scratch/decision-1.json" > /dev/null \
  && out=$(python3 -I - "$scratch/log-1.json" "$scratch/decision-1.json" "$scratch/p-pack.json" "$uid" "$ship" "$wait_lines" << 'PY'
import json
import sys

entries = json.load(open(sys.argv[1]))["data"]
settled = json.load(open(sys.argv[2]))["data"]
answer = json.load(open(sys.argv[3]))["data"]
ship, wait = int(sys.argv[5]), int(sys.argv[6])
mine = [entry for entry in entries if entry["decision"] == sys.argv[4]]
bad = []
if len(mine) != 1:
    print("the log holds %d entries of the decision" % len(mine))
    sys.exit(1)
entry = mine[0]
record = entry.get("record")
if not isinstance(record, dict) or "packList" not in record:
    bad.append("the entry holds no pack list: %r" % (record,))
else:
    columns = record["packList"]["columns"]
    for field, heading in (("units", "Candy Canes (12 ct) needed"), ("revenuePerUnit", "Revenue per unit of Candy Canes (12 ct)")):
        if columns.get(field) != heading:
            bad.append("the pack list heading %s reads %r, not %r" % (field, columns.get(field), heading))
    groups = record["packList"]["groups"]
    if (groups["ship"]["count"]["value"], groups["wait"]["count"]["value"]) != (ship, wait):
        bad.append("the pack list counts %r and %r, not %d and %d" % (groups["ship"]["count"], groups["wait"]["count"], ship, wait))
if entry["result"] != "done" or entry["id"] != answer["logEntry"]:
    bad.append("the entry reads %r, the answer %r" % (entry["id"], answer["logEntry"]))
if settled.get("state") != "settled" or settled.get("record") != record:
    bad.append("the settled read serves %r, not the entry's record" % (settled.get("record"),))
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
); then
  pass "pack list: the log holds the one entry of the decision with the pack list ($ship ship, $wait_lines wait) under the headings \"Candy Canes (12 ct) needed\" and \"Revenue per unit of Candy Canes (12 ct)\", and the settled read serves the same record"
else
  fail "pack list: GET /v1/log answered $code, the decision $code_decision: $out"
fi

# 8: a recompute and a reconcile leave it settled.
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

# 9: the reset brings the decision back open, with no shipment chased.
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
  echo "short_today_reset_seconds=$((SECONDS - r0))"
  if [ "$ready" = 1 ]; then
    fourth=$(snapshot)
    out=""
    code=$(get /v1/decisions "$scratch/list-3.json")
    codeb=$(get "/v1/decisions/$uid" "$scratch/decision-2.json")
    if [ "$(field "$fourth" 1)" = open ] && [ -n "$(field "$fourth" 4)" ] && [ "$code" = 200 ] && [ "$(decision_listed "$scratch/list-3.json")" = open ] && out=$(validate decisions.json listDecisions "$scratch/list-3.json") && [ "$codeb" = 200 ] && out=$(validate decisions.json getDecision "$scratch/decision-2.json"); then
      pass "reset: the decision is open and listed again"
    else
      fail "reset: the record reads $fourth, the list answered $code and the decision $codeb: $out"
    fi
    found=$(chased)
    if [ "$(field "$found" 1)" = 0 ]; then pass "reset: no shipment holds a chased time"; else fail "reset: a shipment holds a chased time: $found"; fi
  else
    fail "reset: the instance did not answer the status call within 300 s after the restore"
  fi
else
  fail "reset: ci/stack.sh restore did not exit 0: $(tail -n 4 "$scratch/restore.out" | tr '\n' ' ')"
fi

bash "$stack" down --name "$sname" > /dev/null 2>&1
if listing=$(bash "$stack" ls 2> /dev/null) && printf '%s\n' "$listing" | grep -q '^NAME' && ! printf '%s\n' "$listing" | grep -qw "$sname"; then pass "down: the stack $sname is gone"; else fail "down: the stack $sname is still listed, or the listing failed"; fi

echo "short_today_seconds=$((SECONDS - t_start))"
echo "short_today_fails=$fails"
[ "$fails" = 0 ]
