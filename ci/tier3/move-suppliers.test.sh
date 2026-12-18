#!/usr/bin/env bash
# Tier 3: the move suppliers decision on a fresh list, over HTTP, as Sam's screen presses it (Story 25.2). It starts its own stack,
# because the orders and lines it changes must never reach the tier stack, and it needs only OCD_TIER_ROOT: the stack is installed
# from a release tree that this script assembles from the working tree (the files git tracks and the ones it does not ignore), or
# copies without its .env when OCD_TIER_ROOT is already an assembled tree (ci/tier.sh --from). Step 3 is switched on through the
# stack's configuration (--env OCUDOCKET_STEPS='1 2a 3', AD-23); the tree's release/steps is not edited. The tree is made in a folder
# of its own (<scratch>/ocd-e252-movesuppliers.XXXXXX/e252tree) and the stack has a name of its own (movesuppliers<pid>); the stack and
# its volume are taken down at the end, also on a failure. Every figure is read from the tree's expected/ files of the install's date
# (the dataset's figures, formatted here: grouped digits) and none is written in this script. Every press is over HTTP as sam with
# the header X-OcuDocket-Channel: screen, and every answer validates against the contract (listDecisions, getDecision,
# approveDecision, listLogEntries). The checks, in order:
#   1. install: ci/stack.sh up exits 0 on its first attempt; the decision move-suppliers__all is open, has an issue and is listed;
#   2. asks first: move-all asks first with the agree text and the amount of expected/, and move-short and keep do not;
#   3. press: Approve of move-short with the served amount answers 200 applied and validates against approveDecision;
#   4. answer: the sentence is the rendered move-short .result of the catalog, the one effect line is the value on order with
#      unreliable suppliers, from the money at risk to move-short.after of expected/, remaining is the decisions-left sentence of what
#      GET /v1/decisions counts, and the notice the screen joins is "Done. " + the sentence + the effect line + the remaining sentence;
#   5. record: the decision is no longer in GET /v1/decisions, reads settled, its issue closed, with one done entry on the screen
#      channel (the product's completeissueworkflow ran);
#   6. rows: SQL before and after the press: every order whose supplier changed, and every line whose order changed, is now with the
#      supplier choice of expected/, and at least the lines of move-short changed supplier;
#   6b. value: the instance reads move-all's amount, the value still on order with unreliable suppliers, from the lines again: it
#      is move-short.after of expected/, which is the money at risk less the value of move-short;
#   7. log: GET /v1/log holds one entry for the decision with the option's name, the sentence and the figures of the answer's effect,
#      and validates against listLogEntries;
#   8. stays: one Recompute and one Reconcile through the gate: the decision is still settled, the kind holds one record and the
#      product holds no new issue (AD-27).
# It prints move_suppliers_seconds= (the whole run, install included) and move_suppliers_fails=<n>; it exits non-zero when n > 0.
set -u

root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-e252-movesuppliers.XXXXXX") || exit 1
sname="movesuppliers$$"
tree="$scratch/e252tree"
kind=move-suppliers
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
    echo "move_suppliers_fails=1"
    exit 1
  fi
elif ! { mkdir -p "$tree" && (cd "$root" && tar -cf - --exclude=./.env .) | (cd "$tree" && tar -xf -); }; then
  echo "FAIL tree: the assembled tree $root could not be copied"
  echo "move_suppliers_fails=1"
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

uid="${kind}__all"
fig() { expected "$kind" "$kind.$1"; }

# snapshot: "<state>|<cause>|<issueUid>|<listedAt>|<records of the kind>|<issues the product holds>" of the decision's record.
snapshot() {
  session << LINES | sed -n 's/^RES rec //p'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT state, cause, issueUid, listedAt FROM SC_Data.OcuCandidate WHERE uid = ?","$uid") Set f=r.%Next() Set k=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.OcuCandidate WHERE kind = ?","$kind") Do k.%Next() Set i=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.Issue") Do i.%Next() Write !,"RES rec ",\$Select(f:r.%Get("state")_"|"_r.%Get("cause")_"|"_r.%Get("issueUid")_"|"_r.%Get("listedAt"),1:"missing|||"),"|",k.%Get("n"),"|",i.%Get("n")
LINES
}

# lines: one line "<line uid>|<its order uid>|<the order's supplier>" for each purchase order line, by line (SQL).
lines() {
  session << 'LINES' | sed -n 's/^RES l //p'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT l.uid AS lu, l.purchaseOrderId AS po, o.supplierId AS sup FROM SC_Data.PurchaseOrderLine l JOIN SC_Data.PurchaseOrder o ON l.purchaseOrderId = o.uid ORDER BY l.uid") While r.%Next() { Write !,"RES l ",r.%Get("lu"),"|",r.%Get("po"),"|",r.%Get("sup") }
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
echo "move_suppliers_install_seconds=$install_seconds"
if [ "$up_rc" = 0 ]; then
  pass "install: ci/stack.sh up exited 0 with step 3 on through the configuration, after $install_seconds s"
  attempt=$(sed -n 's/^attempt=//p' "$scratch/up.log" | tail -n 1)
  if [ "$attempt" != 1 ]; then fail "install: the stack's install did not pass on its first attempt (attempt=${attempt:-none})"; fi
else
  fail "install: ci/stack.sh up exited $up_rc; its last lines follow"
  tail -n 25 "$scratch/up.log"
  echo "move_suppliers_fails=$fails"
  exit 1
fi
url=$(bash "$stack" info --name "$sname" | sed -n 's/^url=//p')

first=$(snapshot)
if [ "$(field "$first" 1)" = open ] && [ -n "$(field "$first" 3)" ] && [ -n "$(field "$first" 4)" ] && [ "$(field "$first" 5)" = 1 ]; then
  pass "listed: the decision $uid is open, holds an issueUid and a listedAt, and is the kind's one record"
else
  fail "listed: the record reads: $first"
  echo "move_suppliers_fails=$fails"
  exit 1
fi
out=""
code=$(get /v1/decisions "$scratch/list-0.json")
if [ "$code" = 200 ] && out=$(validate decisions.json listDecisions "$scratch/list-0.json") && [ "$(decision_listed "$scratch/list-0.json")" = open ]; then
  pass "listed: GET /v1/decisions validates against listDecisions and lists the decision open"
else
  fail "listed: GET /v1/decisions answered $code: $out"
fi
lines > "$scratch/lines-before.txt"
if [ "$(wc -l < "$scratch/lines-before.txt" | tr -d ' ')" -gt 0 ]; then pass "before: SQL reads $(wc -l < "$scratch/lines-before.txt" | tr -d ' ') purchase order lines"; else fail "before: SQL read no purchase order line"; fi

# 2: move-all asks first with its agree text and its amount; move-short and keep do not.
all_value=$(fig move-all.value)
short_value=$(fig move-short.value)
out=""
code=$(get "/v1/decisions/$uid" "$scratch/decision-0.json")
if [ "$code" = 200 ] && out=$(validate decisions.json getDecision "$scratch/decision-0.json") && out=$(python3 -I - "$scratch/decision-0.json" "$all_value" "$short_value" << 'PY'
import json
import sys
from decimal import Decimal

options = {one["id"]: one for one in json.load(open(sys.argv[1]))["data"]["options"]}
all_value, short_value = sys.argv[2], sys.argv[3]
bad = []
if sorted(options) != ["keep", "move-all", "move-short"]:
    bad.append("the options are %r" % sorted(options))
else:
    every = options["move-all"]
    if every["amount"]["value"] != all_value or every["asksFirst"] is not True or every["agreeLabel"] != "Agree to move ${:,.2f}".format(Decimal(all_value)):
        bad.append("move-all reads amount %r asksFirst %r agree %r" % (every["amount"], every["asksFirst"], every["agreeLabel"]))
    short = options["move-short"]
    if short["amount"]["value"] != short_value or short["asksFirst"] is not False:
        bad.append("move-short reads amount %r asksFirst %r" % (short["amount"], short["asksFirst"]))
    if options["keep"]["asksFirst"] is not False or options["keep"]["amount"] is not None:
        bad.append("keep reads amount %r asksFirst %r" % (options["keep"]["amount"], options["keep"]["asksFirst"]))
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
); then
  pass "asks first: GET of the decision validates against getDecision, move-all asks first with 'Agree to move' and the amount of expected/, and move-short and keep ask nothing"
else
  fail "asks first: GET of the decision answered $code: $out"
  echo "move_suppliers_fails=$fails"
  exit 1
fi

# 3: press move-short with the served amount.
code=$(post "/v1/decisions/$uid/approve" "{\"optionId\":\"move-short\",\"amountShown\":\"$short_value\"}" "$scratch/p-move.json")
if [ "$code" = 200 ] && [ "$(jq "$scratch/p-move.json" 'd["data"]["outcome"]')" = applied ] && validate decisions.json approveDecision "$scratch/p-move.json" > /dev/null; then
  pass "press: Approve of move-short with $short_value answers 200 applied and validates against approveDecision"
else
  fail "press: Approve of move-short answered $code: $(head -c 400 "$scratch/p-move.json")"
fi

# 4: the answer, and the notice the screen joins from it.
short_lines=$(fig move-short.lines)
short_units=$(fig move-short.units)
before=$(fig money-at-risk)
after=$(fig move-short.after)
chosen=$(expected step-3-engine supplier-choice.supplier)
python3 -I "$root/ci/catalogs.py" dump "$root" > "$scratch/catalog.json" 2> /dev/null
out=""
code=$(get /v1/decisions "$scratch/list-1.json")
if [ "$code" = 200 ] && validate decisions.json listDecisions "$scratch/list-1.json" > /dev/null && out=$(python3 -I - "$scratch/p-move.json" "$scratch/list-1.json" "$scratch/catalog.json" "$short_lines" "$short_units" "$short_value" "$before" "$after" "$chosen" << 'PY'
import json
import sys
from decimal import Decimal

answer = json.load(open(sys.argv[1]))["data"]
count = json.load(open(sys.argv[2]))["data"]["count"]
catalog = json.load(open(sys.argv[3]))
lines, units, value, before, after, chosen = int(sys.argv[4]), int(sys.argv[5]), sys.argv[6], sys.argv[7], sys.argv[8], sys.argv[9]
bad = []


def money(text):
    return "${:,.2f}".format(Decimal(text))


supplier = catalog["move-suppliers.%s.name" % chosen.lower()]
sentence = (
    catalog["move-suppliers.option.move-short.result"]
    .replace("{lines}", "{:,} {}".format(lines, catalog["move-suppliers.line.one" if lines == 1 else "move-suppliers.line.many"]))
    .replace("{units}", "{:,} {}".format(units, catalog["move-suppliers.unit.one" if units == 1 else "move-suppliers.unit.many"]))
    .replace("{value}", money(value))
    .replace("{to}", supplier)
)
told = "You moved {:,} lines: {:,} units, {}. {} is now the supplier.".format(lines, units, money(value), supplier)
if answer["sentence"] != sentence or answer["sentence"] != told:
    bad.append("the sentence is %r, not the rendered result %r or the story's %r" % (answer["sentence"], sentence, told))
name = "Value on order with unreliable suppliers"
effect = [(line["name"], line["before"]["text"], line["after"]["text"], line["before"]["value"], line["after"]["value"]) for line in answer["effect"]]
want = [(name, money(before), money(after), "{:.2f}".format(Decimal(before)), "{:.2f}".format(Decimal(after)))]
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
joined = " ".join([catalog["press.notice.done"], answer["sentence"]] + [catalog["press.notice.effect"].replace("{name}", n).replace("{before}", b).replace("{after}", a) for n, b, a, _, _ in effect] + [answer["remaining"]])
story = "Done. {} {}: {} \u2192 {}. {}".format(told, name, money(before), money(after), remaining)
if joined != story:
    bad.append("the notice is %r, not %r" % (joined, story))
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
); then
  pass "answer: the sentence ($(jq "$scratch/p-move.json" 'd["data"]["sentence"]')), the one effect line ($(jq "$scratch/p-move.json" 'd["data"]["effect"][0]["before"]["text"]') to $(jq "$scratch/p-move.json" 'd["data"]["effect"][0]["after"]["text"]')), the remaining sentence and the notice the screen joins are the story's"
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

# 6: the lines, by SQL before and after.
lines > "$scratch/lines-after.txt"
out=$(python3 -I - "$scratch/lines-before.txt" "$scratch/lines-after.txt" "$chosen" "$short_lines" << 'PY'
import sys


def read(name):
    return {row[0]: row[1:] for row in (line.rstrip("\n").split("|") for line in open(name) if line.strip())}


before, after = read(sys.argv[1]), read(sys.argv[2])
chosen, least = sys.argv[3], int(sys.argv[4])
bad = []
if sorted(before) != sorted(after):
    bad.append("the lines differ: %d before, %d after" % (len(before), len(after)))
changed = [uid for uid in before if uid in after and before[uid] != after[uid]]
moved = [uid for uid in changed if before[uid][0] != after[uid][0]]
if len(changed) < least:
    bad.append("%d lines changed, fewer than the %d lines of move-short" % (len(changed), least))
if not moved:
    bad.append("no line changed its order")
elsewhere = [uid for uid in changed if after[uid][1] != chosen]
if elsewhere:
    bad.append("%d changed lines are not with %s: %s" % (len(elsewhere), chosen, ", ".join(elsewhere[:3])))
print("; ".join(bad) if bad else "ok %d %d" % (len(changed), len(moved)))
sys.exit(1 if bad else 0)
PY
)
case "$out" in
  ok*) pass "rows: SQL reads every order whose supplier changed and every line whose order changed with $chosen (changed lines and moved lines: ${out#ok })" ;;
  *) fail "rows: $out" ;;
esac

# 6b: the value read again. The instance works move-all's amount, the value still on order with unreliable suppliers, from the
# lines after the press, as Recompute does; it is the money at risk less the value of move-short.
reread=$(session << LINES | sed -n 's/^RES amt //p'
Set sc=##class(OcuDocket.Core.Context).Load(.context) Set args=##class(OcuDocket.Flow.Recompute).Arguments(context) Do args.%Push("$kind") Do args.%Push("all") Do args.%Push("move-all") Set sc=##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.recompute:plan",args,.answer) Write !,"RES amt ",\$Select(\$System.Status.IsOK(sc)&&answer.%IsDefined("amount"):answer.amount,1:"unreadable")
LINES
)
fell=$(python3 -I -c 'from decimal import Decimal; import sys; print(Decimal(sys.argv[1]) - Decimal(sys.argv[2]))' "$before" "$short_value" 2> /dev/null)
if [ "$reread" = "$after" ] && [ "$fell" = "$after" ]; then
  pass "value: read again from the lines, the value on order with unreliable suppliers is $reread, which is $before less $short_value"
else
  fail "value: read again it is '$reread', not $after (the money at risk $before less $short_value is '$fell')"
fi

# 7: the log.
code=$(get /v1/log "$scratch/log-1.json")
out=""
if [ "$code" = 200 ] && validate log.json listLogEntries "$scratch/log-1.json" > /dev/null && out=$(python3 -I - "$scratch/log-1.json" "$scratch/p-move.json" "$scratch/catalog.json" "$uid" "$before" "$after" << 'PY'
import json
import sys
from decimal import Decimal

entries = json.load(open(sys.argv[1]))["data"]
answer = json.load(open(sys.argv[2]))["data"]
catalog = json.load(open(sys.argv[3]))
mine = [entry for entry in entries if entry["decision"] == sys.argv[4]]
if len(mine) != 1:
    print("the log holds %d entries of the decision" % len(mine))
    sys.exit(1)
entry = mine[0]
bad = []
if entry["figures"] != answer["effect"] or entry["result"] != "done" or entry["id"] != answer["logEntry"]:
    bad.append("the entry reads %r, the answer %r" % (entry, answer))
# The entry itself states the value on order with unreliable suppliers from the money at risk to move-short.after of expected/
# (not only what the answer says), as the log screen reads it.
told = [(line["name"], line["before"]["text"], line["after"]["text"]) for line in entry["figures"]]
money = lambda text: "${:,.2f}".format(Decimal(text))
if told != [("Value on order with unreliable suppliers", money(sys.argv[5]), money(sys.argv[6]))]:
    bad.append("the entry's figures read %r, not the value on order with unreliable suppliers from %s to %s" % (told, money(sys.argv[5]), money(sys.argv[6])))
if entry["choice"] != catalog["move-suppliers.option.move-short.name"]:
    bad.append("the entry's choice is %r, not the option's name" % (entry["choice"],))
if entry["effect"] != answer["sentence"]:
    bad.append("the entry's effect is %r, not the answer's sentence" % (entry["effect"],))
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
); then
  pass "log: the log holds the one entry of the decision, done, with the option's name, the sentence and the effect of the answer before and after"
else
  fail "log: GET /v1/log answered $code: $out"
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

bash "$stack" down --name "$sname" > /dev/null 2>&1
if listing=$(bash "$stack" ls 2> /dev/null) && printf '%s\n' "$listing" | grep -q '^NAME' && ! printf '%s\n' "$listing" | grep -qw "$sname"; then pass "down: the stack $sname is gone"; else fail "down: the stack $sname is still listed, or the listing failed"; fi

echo "move_suppliers_seconds=$((SECONDS - t_start))"
echo "move_suppliers_fails=$fails"
[ "$fails" = 0 ]
