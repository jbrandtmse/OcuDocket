#!/usr/bin/env bash
# Tier 3: the order short parts decision on a fresh list, over HTTP, as Sam's screen presses it (Story 24.2). It starts its own stack,
# because the purchase orders it creates must never reach the tier stack, and it needs only OCD_TIER_ROOT: the stack is installed from
# a release tree that this script assembles from the working tree (the files git tracks and the ones it does not ignore), or copies
# without its .env when OCD_TIER_ROOT is already an assembled tree (ci/tier.sh --from). Step 3 is switched on through the stack's
# configuration (--env OCUDOCKET_STEPS='1 2a 3', AD-23); the tree's release/steps is not edited. The tree is made in a folder of its
# own (<scratch>/ocd-e242-ordershort.XXXXXX/e242tree) and the stack has a name of its own (ordershort<pid>); the stack and its volume
# are taken down at the end, also on a failure. Every figure is read from the tree's expected/ files of the install's date (the
# dataset's figures, formatted here: grouped digits) and none is written in this script. Every press is over HTTP as sam with the
# header X-OcuDocket-Channel: screen, and every answer validates against the contract (listDecisions, getDecision, approveDecision,
# listLogEntries). The checks, in order:
#   1. install: ci/stack.sh up exits 0 on its first attempt; the decision order-short-parts__all is open, has an issue and is listed;
#   2. asks first: the recommended option (the productNumber that expected/ gives) asks first with the agree text and the amount of
#      expected/, and the other options do not;
#   3. press: Approve of the recommended option with the served amount answers 200 applied and validates against approveDecision;
#   4. answer: the sentence is the rendered .result of the catalog, the one effect line is the money at risk before and after of
#      expected/, remaining is the decisions-left sentence of what GET /v1/decisions counts, and the notice the screen joins is
#      "Done. " + the sentence + the effect line + the remaining sentence;
#   5. record: the decision is no longer in GET /v1/decisions, reads settled, its issue closed, with one done entry on the screen channel;
#   6. orders: SQL reads the purchase orders and lines the plan created (one order and one line for each part, by part, and no other
#      order of the kind): the supplier, the status, the placed date (the as-of date), the requested delivery date, the line number,
#      the quantity and the value of expected/;
#   7. log: GET /v1/log holds one entry for the decision with the option's name, the figures of the answer's effect and the sentence,
#      and validates against listLogEntries;
#   8. stays: one Recompute and one Reconcile through the gate: the decision is still settled, the kind holds one record and the
#      product holds no new issue (AD-27).
# It prints order_short_parts_seconds= (the whole run, install included) and order_short_parts_fails=<n>; it exits non-zero when n > 0.
set -u

root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-e242-ordershort.XXXXXX") || exit 1
sname="ordershort$$"
tree="$scratch/e242tree"
kind=order-short-parts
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
    echo "order_short_parts_fails=1"
    exit 1
  fi
elif ! { mkdir -p "$tree" && (cd "$root" && tar -cf - --exclude=./.env .) | (cd "$tree" && tar -xf -); }; then
  echo "FAIL tree: the assembled tree $root could not be copied"
  echo "order_short_parts_fails=1"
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

# orders: "<count of orders of the kind>" on the first line, then one line for each order of the kind with its line, by order uid:
# order|supplier|status|requested delivery|value|line|part|quantity|value|status|placed|line number (SQL).
orders() {
  session << 'LINES' | sed -n 's/^RES o //p'
Set c=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.PurchaseOrder WHERE uid %STARTSWITH ?","order-short-parts__all__") Do c.%Next() Write !,"RES o ",c.%Get("n")
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT o.uid AS ou, o.supplierId AS sup, o.orderStatus AS st, o.requestedDeliveryDate AS dd, o.orderValue AS ov, l.uid AS lu, l.productId AS pr, l.quantity AS q, l.value AS lv, l.status AS ls, o.orderPlacedDate AS pd, l.lineNumber AS ln FROM SC_Data.PurchaseOrder o JOIN SC_Data.PurchaseOrderLine l ON l.purchaseOrderId = o.uid WHERE o.uid %STARTSWITH ? ORDER BY o.ID","order-short-parts__all__") While r.%Next() { Write !,"RES o ",r.%Get("ou"),"|",r.%Get("sup"),"|",r.%Get("st"),"|",r.%Get("dd"),"|",r.%Get("ov"),"|",r.%Get("lu"),"|",r.%Get("pr"),"|",r.%Get("q"),"|",r.%Get("lv"),"|",r.%Get("ls"),"|",r.%Get("pd"),"|",r.%Get("ln") }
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
echo "order_short_parts_install_seconds=$install_seconds"
if [ "$up_rc" = 0 ]; then
  pass "install: ci/stack.sh up exited 0 with step 3 on through the configuration, after $install_seconds s"
  attempt=$(sed -n 's/^attempt=//p' "$scratch/up.log" | tail -n 1)
  if [ "$attempt" != 1 ]; then fail "install: the stack's install did not pass on its first attempt (attempt=${attempt:-none})"; fi
else
  fail "install: ci/stack.sh up exited $up_rc; its last lines follow"
  tail -n 25 "$scratch/up.log"
  echo "order_short_parts_fails=$fails"
  exit 1
fi
url=$(bash "$stack" info --name "$sname" | sed -n 's/^url=//p')

first=$(snapshot)
if [ "$(field "$first" 1)" = open ] && [ -n "$(field "$first" 3)" ] && [ -n "$(field "$first" 4)" ] && [ "$(field "$first" 5)" = 1 ]; then
  pass "listed: the decision $uid is open, holds an issueUid and a listedAt, and is the kind's one record"
else
  fail "listed: the record reads: $first"
  echo "order_short_parts_fails=$fails"
  exit 1
fi
out=""
code=$(get /v1/decisions "$scratch/list-0.json")
if [ "$code" = 200 ] && out=$(validate decisions.json listDecisions "$scratch/list-0.json") && [ "$(decision_listed "$scratch/list-0.json")" = open ]; then
  pass "listed: GET /v1/decisions validates against listDecisions and lists the decision open"
else
  fail "listed: GET /v1/decisions answered $code: $out"
fi
before_orders=$(orders | head -n 1)
if [ "$before_orders" = 0 ]; then pass "before: no purchase order of the kind exists"; else fail "before: $before_orders purchase orders of the kind exist"; fi

# 2: the recommended option asks first with its agree text; the others do not.
recommended=$(fig recommended)
full_cost=$(fig full.cost)
out=""
code=$(get "/v1/decisions/$uid" "$scratch/decision-0.json")
if [ "$code" = 200 ] && out=$(validate decisions.json getDecision "$scratch/decision-0.json") && out=$(python3 -I - "$scratch/decision-0.json" "$recommended" "$full_cost" << 'PY'
import json
import sys
from decimal import Decimal

options = json.load(open(sys.argv[1]))["data"]["options"]
number, cost = int(sys.argv[2]), sys.argv[3]
bad = []
chosen = [one for one in options if one["productNumber"] == number]
if len(chosen) != 1:
    print("no one option has the number %d" % number)
    sys.exit(1)
one = chosen[0]
if one["amount"]["value"] != cost or one["asksFirst"] is not True or one["agreeLabel"] != "Agree to order ${:,.2f}".format(Decimal(cost)):
    bad.append("the recommended option %s reads amount %r asksFirst %r agree %r" % (one["id"], one["amount"], one["asksFirst"], one["agreeLabel"]))
for other in options:
    if other is not one and other["asksFirst"] is True:
        bad.append("%s asks first" % other["id"])
nothing = [other for other in options if "leave-as-is" in other["labels"]]
if len(nothing) != 1 or nothing[0]["asksFirst"] is not False or nothing[0]["amount"] is not None:
    bad.append("the leave-as-is option reads %r" % (nothing,))
print("; ".join(bad) if bad else one["id"])
sys.exit(1 if bad else 0)
PY
); then
  option_id=$out
  pass "asks first: GET of the decision validates against getDecision, and $option_id (number $recommended) asks first with 'Agree to order' and the amount of expected/"
else
  option_id=""
  fail "asks first: GET of the decision answered $code: $out"
  echo "order_short_parts_fails=$fails"
  exit 1
fi

# 3: press the recommended option with the served amount.
amount=$(python3 -I -c 'import json, sys; print(json.dumps([o for o in json.load(open(sys.argv[1]))["data"]["options"] if o["id"] == sys.argv[2]][0]["amount"]["value"]))' "$scratch/decision-0.json" "$option_id")
code=$(post "/v1/decisions/$uid/approve" "{\"optionId\":\"$option_id\",\"amountShown\":$amount}" "$scratch/p-order.json")
if [ "$code" = 200 ] && [ "$(jq "$scratch/p-order.json" 'd["data"]["outcome"]')" = applied ] && validate decisions.json approveDecision "$scratch/p-order.json" > /dev/null; then
  pass "press: Approve of $option_id with $amount answers 200 applied and validates against approveDecision"
else
  fail "press: Approve of $option_id answered $code: $(head -c 400 "$scratch/p-order.json")"
fi

# 4: the answer, and the notice the screen joins from it.
units=$(fig full.units)
before=$(fig money-at-risk)
after=$(fig full.at-risk-after)
python3 -I "$root/ci/catalogs.py" dump "$root" > "$scratch/catalog.json" 2> /dev/null
out=""
code=$(get /v1/decisions "$scratch/list-1.json")
if [ "$code" = 200 ] && validate decisions.json listDecisions "$scratch/list-1.json" > /dev/null && out=$(python3 -I - "$scratch/p-order.json" "$scratch/list-1.json" "$scratch/catalog.json" "$option_id" "$units" "$full_cost" "$before" "$after" << 'PY'
import json
import sys
from decimal import Decimal

answer = json.load(open(sys.argv[1]))["data"]
count = json.load(open(sys.argv[2]))["data"]["count"]
catalog = json.load(open(sys.argv[3]))
option, units, cost, before, after = sys.argv[4], int(sys.argv[5]), sys.argv[6], sys.argv[7], sys.argv[8]
bad = []


def money(text):
    return "${:,.2f}".format(Decimal(text))


sentence = catalog["order-short-parts.option.%s.result" % option].replace("{units}", "{:,} {}".format(units, catalog["order-short-parts.unit.many"])).replace("{cost}", money(cost))
if answer["sentence"] != sentence:
    bad.append("the sentence is %r, not the rendered %s result %r" % (answer["sentence"], option, sentence))
effect = [(line["name"], line["before"]["text"], line["after"]["text"], line["before"]["value"], line["after"]["value"]) for line in answer["effect"]]
want = [(catalog["order-short-parts.effect.not-built"], money(before), money(after), "{:.2f}".format(Decimal(before)), "{:.2f}".format(Decimal(after)))]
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
joined = " ".join([catalog["press.notice.done"], answer["sentence"]] + [catalog["press.notice.effect"].replace("{name}", name).replace("{before}", b).replace("{after}", a) for name, b, a, _, _ in effect] + [answer["remaining"]])
story = "Done. You ordered the full shortfall: {:,} units for {}. Forecast revenue not built: {} \u2192 {}. {}".format(units, money(cost), money(before), money(after), remaining)
if joined != story:
    bad.append("the notice is %r, not %r" % (joined, story))
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
); then
  pass "answer: the sentence ($(jq "$scratch/p-order.json" 'd["data"]["sentence"]')), the one effect line ($(jq "$scratch/p-order.json" 'd["data"]["effect"][0]["before"]["text"]') to $(jq "$scratch/p-order.json" 'd["data"]["effect"][0]["after"]["text"]')), the remaining sentence and the notice the screen joins are the story's"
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

# 6: the purchase orders and lines, by SQL.
orders > "$scratch/orders.txt"
python3 -I -c '
import json, re, sys
tree, uid, as_of = sys.argv[1], sys.argv[2], sys.argv[4]
own = json.load(open("%s/order-short-parts.json" % tree))["figures"]
engine = json.load(open("%s/step-3-engine.json" % tree))["figures"]
wanted = []
for name in sorted(own):
    match = re.fullmatch(r"order-short-parts\.(part\d+)\.full", name)
    if match and own[name] > 0:
        wanted.append(match.group(1))
lines = open(sys.argv[3]).read().splitlines()
rows = [line.rstrip("\n").split("|") for line in lines[1:] if line.strip()]
bad = []
if not lines or lines[0].strip() != str(len(wanted)):
    bad.append("%s orders of the kind, not %d" % (lines[0].strip() if lines else "no count of", len(wanted)))
if len(rows) != len(wanted):
    bad.append("%d order rows, not %d" % (len(rows), len(wanted)))
for place, (segment, row) in enumerate(zip(wanted, rows)):
    want = [
        "%s__%d" % (uid, 2 * place + 1), engine["supplier-choice.supplier"], "Open", own["order-short-parts.%s.delivery" % segment],
        own["order-short-parts.%s.full-cost" % segment], "%s__%d" % (uid, 2 * place + 2), segment.upper(), str(own["order-short-parts.%s.full" % segment]),
        own["order-short-parts.%s.full-cost" % segment], "Active", as_of, "10",
    ]
    got = [row[0], row[1], row[2], row[3][:10], row[4], row[5], row[6], row[7], row[8], row[9], row[10][:10], row[11]]
    for index in (4, 8):
        got[index] = "%.2f" % float(got[index])
    got[7] = str(int(float(got[7])))
    if got != want:
        bad.append("row %d reads %r, not %r" % (place + 1, got, want))
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
' "$tree/expected/$dataset/$as_of" "$uid" "$scratch/orders.txt" "$as_of" > "$scratch/orders.check" 2>&1
if [ "$(cat "$scratch/orders.check")" = ok ]; then
  pass "orders: SQL reads one order and one line for each part and no other order of the kind, with the supplier, status, placed and delivery days, line number, quantity and value of expected/"
else
  fail "orders: $(cat "$scratch/orders.check" | head -c 600)"
fi

# 7: the log.
code=$(get /v1/log "$scratch/log-1.json")
out=""
if [ "$code" = 200 ] && validate log.json listLogEntries "$scratch/log-1.json" > /dev/null && out=$(python3 -I - "$scratch/log-1.json" "$scratch/p-order.json" "$scratch/catalog.json" "$option_id" "$uid" << 'PY'
import json
import sys

entries = json.load(open(sys.argv[1]))["data"]
answer = json.load(open(sys.argv[2]))["data"]
catalog = json.load(open(sys.argv[3]))
mine = [entry for entry in entries if entry["decision"] == sys.argv[5]]
if len(mine) != 1:
    print("the log holds %d entries of the decision" % len(mine))
    sys.exit(1)
entry = mine[0]
bad = []
if entry["figures"] != answer["effect"] or entry["result"] != "done" or entry["id"] != answer["logEntry"]:
    bad.append("the entry reads %r, the answer %r" % (entry, answer))
if entry["choice"] != catalog["order-short-parts.option.%s.name" % sys.argv[4]]:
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

echo "order_short_parts_seconds=$((SECONDS - t_start))"
echo "order_short_parts_fails=$fails"
[ "$fails" = 0 ]
