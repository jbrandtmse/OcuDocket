#!/usr/bin/env bash
# Tier 3: the shipping rule decision on a fresh list, over HTTP, as Sam's screen presses it (Story 13.2). It starts its own stack,
# because a restore must not hit the tier stack (the saved copy is taken once for each install), and it needs only OCD_TIER_ROOT:
# the stack is installed from a release tree that this script assembles from the working tree (the files git tracks and the ones it
# does not ignore), or copies without its .env when OCD_TIER_ROOT is already an assembled tree (ci/tier.sh --from), in which
#   - release/steps is 0, 1 and 2a (the repository's release/steps keeps 0);
#   - the test-only Python function of OcuDocket.Test.Flow.ShippingRulePlanTest (its XData ProbeSource, the one source of the text)
#     is planted as python/ocudocket_io/zz_shipping_probe.py. It works the units that are shippable under the minimum days of a
#     context loaded now, so that the figure of expected/ is compared with what the engine says on the instance.
# None of it is committed under python/. The tree is made in a folder of its own (<scratch>/ocd-e13-shipping.XXXXXX/e13tree) and the
# stack has a name of its own (shiprule<pid>); the stack and its volume are taken down at the end, also on a failure.
# The checks, in order (every press is over HTTP as sam with the header X-OcuDocket-Channel: screen; every answer validates against
# the contract's listDecisions, getDecision or approveDecision):
#   1. install: ci/stack.sh up exits 0 on its first attempt; the decision shipping-rule__all is open and listed, and /v1/decisions
#      lists it;
#   2. before: the minimum days reads 21 and the engine's shippable units are stock.shippable.21.units of expected/;
#   3. relax: Approve of relax-14 with the served amount answers 200 applied; the minimum days reads 14 and the engine's shippable
#      units are stock.shippable.14.units;
#   4. stays: one Recompute and one Reconcile through the gate: the minimum days still reads 14 and the decision is still settled;
#   5. settled stays settled: the minimum days is set back to 21 in a session (the data API write a test uses; Settings is not in
#      this tree), then one Recompute and one Reconcile: the decision is still settled, the kind holds one record, and the product
#      holds no new issue;
#   6. reset: ci/stack.sh restore, and once GET /v1/status answers 200 (at most 300 s): the decision is open and listed, the
#      minimum days reads 21 and moneyAtRisk is supply.saves.0.value (the engine's own figure, as the screen shows it);
#   7. keep: Approve of keep-21 (no amount) answers 200 applied; the sentence is the rendered shipping-rule.option.keep-21.result of
#      the catalog and the quoted "You kept the 3-week rule. Nothing was changed.", remaining is the decisions-left sentence of what GET /v1/decisions counts, and the minimum days reads 21.
# It prints shipping_rule_seconds= (the whole run, install and restore included) and shipping_rule_fails=<n>; it exits non-zero when
# n > 0.
set -u

root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-e13-shipping.XXXXXX") || exit 1
sname="shiprule$$"
tree="$scratch/e13tree"
uid=shipping-rule__all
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

# The release tree, with the steps and the probe: the working tree assembled when the root is a git checkout, else a copy of the
# root, which ci/tier.sh --from gives as an assembled tree.
if [ -e "$root/.git" ]; then
  index="$scratch/index"
  tree_id=$(GIT_INDEX_FILE="$index" sh -c 'git read-tree HEAD && git add -A && git write-tree') || tree_id=""
  if [ -z "$tree_id" ] || ! bash "$root/ci/release-tree.sh" "$tree" --ref "$tree_id" > "$scratch/tree.log" 2>&1; then
    echo "FAIL tree: the release tree of the working tree could not be assembled"
    tail -n 5 "$scratch/tree.log" 2> /dev/null
    echo "shipping_rule_fails=1"
    exit 1
  fi
elif ! { mkdir -p "$tree" && (cd "$root" && tar -cf - --exclude=./.env .) | (cd "$tree" && tar -xf -); }; then
  echo "FAIL tree: the assembled tree $root could not be copied"
  echo "shipping_rule_fails=1"
  exit 1
fi
printf '0\n1\n2a\n' > "$tree/release/steps"
probe=$(python3 -I - "$root/src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls" << 'PY'
import re
import sys

text = open(sys.argv[1], encoding="utf-8").read()
found = re.search(r"XData ProbeSource \[ MimeType = text/plain \]\n\{\n(.*?)\n\}\n", text, re.S)
if found is None:
    sys.exit(1)
print("\n".join(line[4:] if line.startswith("    ") else line for line in found.group(1).split("\n")))
PY
) || probe=""
if [ -z "$probe" ]; then
  echo "FAIL tree: the probe's source was not found in ShippingRulePlanTest"
  echo "shipping_rule_fails=1"
  exit 1
fi
printf '%s\n' "$probe" > "$tree/python/ocudocket_io/zz_shipping_probe.py"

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

# expected <owner> <name>: a figure of expected/<dataset>/<as-of>/<owner>.json, read from the repository's file.
expected() { python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["figures"][sys.argv[2]])' "$root/expected/$dataset/$as_of/$1.json" "$2"; }

# minimum: the minimum days setting as the instance holds it.
minimum() {
  session << 'LINES' | sed -n 's/^RES min //p'
Set sc=##class(OcuDocket.Core.Context).ReadSettings(.s) Write !,"RES min ",$Select($System.Status.IsOK(sc):s.%Get("minimum-days"),1:"error")
LINES
}

# units: the units the engine works as shippable under the minimum days of a context loaded now (the planted probe).
units() {
  session << 'LINES' | sed -n 's/^RES units //p'
Set sc=##class(OcuDocket.Core.Context).Load(.c) Set:$System.Status.IsOK(sc) sc=##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.zz_shipping_probe:units",##class(OcuDocket.Flow.Recompute).Arguments(c),.a) Write !,"RES units ",$Select($System.Status.IsOK(sc):a.units,1:"error "_$System.Status.GetErrorText(sc))
LINES
}

# set_minimum_21: the data API write that a test uses, with a read back.
set_minimum_21() {
  session << 'LINES' | sed -n 's/^RES set //p'
Set sc=##class(OcuDocket.Test.Api.ShippingRuleCase).SetMinimum("21",.was) Write !,"RES set ",$Select($System.Status.IsOK(sc):"ok",1:$System.Status.GetErrorText(sc))
LINES
}

# snapshot: "<state>|<cause>|<issueUid>|<listedAt>|<records of the kind>|<issues the product holds>" of the decision's record.
snapshot() {
  session << 'LINES' | sed -n 's/^RES rec //p'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT state, cause, issueUid, listedAt FROM SC_Data.OcuCandidate WHERE uid = ?","shipping-rule__all") Set f=r.%Next() Set k=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.OcuCandidate WHERE kind = ?","shipping-rule") Do k.%Next() Set i=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM SC_Data.Issue") Do i.%Next() Write !,"RES rec ",$Select(f:r.%Get("state")_"|"_r.%Get("cause")_"|"_r.%Get("issueUid")_"|"_r.%Get("listedAt"),1:"missing|||"),"|",k.%Get("n"),"|",i.%Get("n")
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

# 1: the install.
t0=$SECONDS
bash "$stack" up --name "$sname" --from "$tree" > "$scratch/up.log" 2>&1
up_rc=$?
install_seconds=$((SECONDS - t0))
echo "shipping_rule_install_seconds=$install_seconds"
if [ "$up_rc" = 0 ]; then
  pass "install: ci/stack.sh up exited 0 with steps 0, 1 and 2a, after $install_seconds s"
  attempt=$(sed -n 's/^attempt=//p' "$scratch/up.log" | tail -n 1)
  if [ "$attempt" != 1 ]; then fail "install: the stack's install did not pass on its first attempt (attempt=${attempt:-none})"; fi
else
  fail "install: ci/stack.sh up exited $up_rc; its last lines follow"
  tail -n 25 "$scratch/up.log"
  echo "shipping_rule_fails=$fails"
  exit 1
fi
url=$(bash "$stack" info --name "$sname" | sed -n 's/^url=//p')

first=$(snapshot)
if [ "$(field "$first" 1)" = open ] && [ -n "$(field "$first" 3)" ] && [ -n "$(field "$first" 4)" ] && [ "$(field "$first" 5)" = 1 ]; then
  pass "listed: the decision $uid is open, holds an issueUid and a listedAt, and is the kind's one record"
else
  fail "listed: the record reads: $first"
  echo "shipping_rule_fails=$fails"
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
shippable21=$(expected step-1-engine stock.shippable.21.units)
shippable14=$(expected step-1-engine stock.shippable.14.units)
if [ -z "$shippable21" ] || [ -z "$shippable14" ]; then fail "before: the expected shippable units could not be read"; fi
if [ "$(minimum)" = 21 ] && [ "$(units)" = "$shippable21" ]; then
  pass "before: the minimum days reads 21 and the engine's shippable units are stock.shippable.21.units of expected/ ($shippable21)"
else
  fail "before: the minimum days reads '$(minimum)' and the units read '$(units)', not $shippable21"
fi

# 3: relax to 14 days with the served amount.
out=""
code=$(get "/v1/decisions/$uid" "$scratch/decision-0.json")
if [ "$code" = 200 ] && out=$(validate decisions.json getDecision "$scratch/decision-0.json"); then pass "relax: GET of the decision answers 200 and validates against getDecision"; else fail "relax: GET of the decision answered $code: $out"; fi
code=$(post "/v1/decisions/$uid/approve" "{\"optionId\":\"relax-14\",\"amountShown\":$(option_amount "$scratch/decision-0.json" relax-14)}" "$scratch/p-relax.json")
if [ "$code" = 200 ] && [ "$(jq "$scratch/p-relax.json" 'd["data"]["outcome"]')" = applied ] && validate decisions.json approveDecision "$scratch/p-relax.json" > /dev/null; then
  pass "relax: Approve of relax-14 answers 200 applied and validates against approveDecision"
else
  fail "relax: Approve of relax-14 answered $code: $(head -c 300 "$scratch/p-relax.json")"
fi
if [ "$(minimum)" = 14 ] && [ "$(units)" = "$shippable14" ]; then
  pass "relax: the minimum days reads 14 and the engine's shippable units are stock.shippable.14.units of expected/ ($shippable21 to $shippable14)"
else
  fail "relax: the minimum days reads '$(minimum)' and the units read '$(units)', not $shippable14"
fi

# 4: a later recompute and reconcile leave it at 14.
if [ "$(gate Recompute)|$(gate Reconcile)" = 'applied|applied' ]; then pass "stays: one recompute and one reconcile through the gate are applied"; else fail "stays: the recompute or the reconcile was not applied"; fi
second=$(snapshot)
if [ "$(minimum)" = 14 ] && [ "$(field "$second" 1)" = settled ]; then pass "stays: the minimum days still reads 14 and the decision is still settled"; else fail "stays: the minimum days reads '$(minimum)' and the record reads: $second"; fi

# 5: back at 21, the settled decision stays settled.
if [ "$(set_minimum_21)" = ok ] && [ "$(minimum)" = 21 ]; then pass "settled: the minimum days is set back to 21 and reads back"; else fail "settled: the minimum days could not be set back to 21"; fi
if [ "$(gate Recompute)|$(gate Reconcile)" = 'applied|applied' ]; then pass "settled: one recompute and one reconcile through the gate are applied"; else fail "settled: the recompute or the reconcile was not applied"; fi
sleep 5
third=$(snapshot)
if [ "$(field "$third" 1)" = settled ] && [ "$(field "$third" 3)" = "$(field "$second" 3)" ] && [ "$(field "$third" 5)" = 1 ] && [ "$(field "$third" 6)" = "$(field "$second" 6)" ]; then
  pass "settled: the decision is still settled, the kind holds one record and the product holds no new issue"
else
  fail "settled: before: $second, after: $third"
fi

# 6: the reset brings the decision back open, with the minimum days at 21.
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
  echo "shipping_rule_reset_seconds=$((SECONDS - r0))"
  if [ "$ready" = 1 ]; then
    fourth=$(snapshot)
    out=""
    code=$(get /v1/decisions "$scratch/list-1.json")
    codeb=$(get "/v1/decisions/$uid" "$scratch/decision-1.json")
    if [ "$(field "$fourth" 1)" = open ] && [ -n "$(field "$fourth" 4)" ] && [ "$code" = 200 ] && [ "$(decision_listed "$scratch/list-1.json")" = open ] && out=$(validate decisions.json listDecisions "$scratch/list-1.json") && [ "$codeb" = 200 ] && out=$(validate decisions.json getDecision "$scratch/decision-1.json"); then
      pass "reset: the decision is open and listed again"
    else
      fail "reset: the record reads $fourth, the list answered $code and the decision $codeb: $out"
    fi
    saves0=$(expected step-2a-engine supply.saves.0.value)
    at_risk=$(jq "$scratch/decision-1.json" 'd["data"]["moneyAtRisk"]["value"]')
    if [ "$(minimum)" = 21 ] && python3 -I -c 'import sys; from decimal import Decimal; sys.exit(0 if Decimal(sys.argv[1]) == Decimal(sys.argv[2]) else 1)' "$at_risk" "$saves0" 2> /dev/null; then
      pass "reset: the minimum days reads 21 and the money at risk ($at_risk) is supply.saves.0.value ($saves0)"
    else
      fail "reset: the minimum days reads '$(minimum)' and the money at risk is '$at_risk', not $saves0"
    fi
  else
    fail "reset: the instance did not answer the status call within 300 s after the restore"
  fi
else
  fail "reset: ci/stack.sh restore did not exit 0: $(tail -n 4 "$scratch/restore.out" | tr '\n' ' ')"
fi

# 7: keep, with no amount.
out=""
code=$(post "/v1/decisions/$uid/approve" '{"optionId":"keep-21","amountShown":null}' "$scratch/p-keep.json")
if [ "$code" = 200 ] && [ "$(jq "$scratch/p-keep.json" 'd["data"]["outcome"]')" = applied ] && validate decisions.json approveDecision "$scratch/p-keep.json" > /dev/null; then
  pass "keep: Approve of keep-21 answers 200 applied and validates against approveDecision"
else
  fail "keep: Approve of keep-21 answered $code: $(head -c 300 "$scratch/p-keep.json")"
fi
python3 -I "$root/ci/catalogs.py" dump "$root" > "$scratch/catalog.json" 2> /dev/null
out=""
code=$(get /v1/decisions "$scratch/list-2.json")
if [ "$code" = 200 ] && out=$(validate decisions.json listDecisions "$scratch/list-2.json") && python3 -I - "$scratch/p-keep.json" "$scratch/list-2.json" "$scratch/catalog.json" << 'PY'
import json
import sys

answer = json.load(open(sys.argv[1]))["data"]
count = json.load(open(sys.argv[2]))["data"]["count"]
catalog = json.load(open(sys.argv[3]))
left = int(count["value"])
if left == 0:
    sentence = catalog["decisions.left.none"]
elif left == 1:
    sentence = catalog["decisions.left.one"]
else:
    sentence = catalog["decisions.left.many"].replace("{n}", "{:,}".format(left))
ok = answer["sentence"] == catalog["shipping-rule.option.keep-21.result"] == "You kept the 3-week rule. Nothing was changed." and answer["remaining"] != "" and answer["remaining"] == sentence
sys.exit(0 if ok else 1)
PY
then
  pass "keep: the sentence is the rendered result of the option and remaining is the decisions-left sentence of what the list counts ($(jq "$scratch/p-keep.json" 'd["data"]["remaining"]'))"
else
  fail "keep: the list answered $code ($out) and the answer reads: $(head -c 400 "$scratch/p-keep.json")"
fi
fifth=$(snapshot)
if [ "$(minimum)" = 21 ] && [ "$(field "$fifth" 1)" = settled ]; then pass "keep: nothing changed: the minimum days still reads 21 and the decision is settled"; else fail "keep: the minimum days reads '$(minimum)' and the record reads: $fifth"; fi

bash "$stack" down --name "$sname" > /dev/null 2>&1
if listing=$(bash "$stack" ls 2> /dev/null) && printf '%s\n' "$listing" | grep -q '^NAME' && ! printf '%s\n' "$listing" | grep -qw "$sname"; then pass "down: the stack $sname is gone"; else fail "down: the stack $sname is still listed, or the listing failed"; fi

echo "shipping_rule_seconds=$((SECONDS - t_start))"
echo "shipping_rule_fails=$fails"
[ "$fails" = 0 ]
