#!/usr/bin/env bash
# Tier 3: the job remove-expired-stock over HTTP, as Sam's screen presses it, on a stack of its own (AD-27, AD-11, Story 14.1). The stack
# is installed from a copy of the tier stack's assembled tree (the dir= of ci/stack.sh info for OCD_TIER_STACK, as settled-reset.test.sh
# copies it: OCD_TIER_ROOT is the source checkout when ci/tier.sh runs without --from, and a checkout has no built screen) in which
# release/steps is 0, 1 and 2a (the repository's release/steps keeps 0, and the install lists the job and compares its expected file
# only with step 2a on). The copy is made in a folder of its own
# (<folder>/rtree) and the stack has a name of its own (rexp<pid>), so that no other lane meets it; the stack and its volume are taken
# down at the end, also on a failure. Every figure is read from the copy's expected/ file of the install's date and formatted here
# (grouped digits, a dollar sign); none is written in this script. Every press is as sam with the header X-OcuDocket-Channel: screen,
# and every read answers 200 (a read that does not is a FAIL, never a pass) and validates against the contract (getStrip, getJobRows,
# confirmJob, listLogEntries with the record of a plan taken out, listKpiTaskChecks). A check whose inline python crashes or prints
# nothing is a FAIL, as is a lot digest that is empty. The checks, in order (each prints one PASS line):
#   1. install: ci/stack.sh up exits 0 on its first attempt with step 2a on (an install that passed only on a second attempt fails,
#      and the first attempt's lines are printed);
#   2. listed: GET /v1/strip lists remove-expired-stock__all open with its title, figures, sentence, asksFirst true, agree and
#      progress texts, and its rows read the total, the removed lots in expiry order, then the left-out packaging lot with its note;
#   3. confirm: Confirm with amountShown = the removed value answers 200 applied, validates against confirmJob, says
#      You confirmed "Remove expired stock". and states the effect Expired stock, the listed units to the left-out units;
#   4. log: the log holds one entry, Confirmed: <removed lots>, with that effect, on the screen channel;
#   5. kpi: the expired-stock KPI reads the left-out lots and units (polled, at most 120 s);
#   6. task check 4: the expired-stock row is marked changed (Changed since the last reset);
#   7. stays: the strip shows the job confirmed, with no Confirm, figures of 0 lots, 0 units and $0.00, and the left-out lot still
#      listed with its note;
#   8. second Confirm: answers 409 not-open, with the first amount and with the amount the confirmed job now serves, and adds no log
#      entry;
#   9. reset: ci/stack.sh restore, and once GET /v1/status answers 200 (at most 300 s) the job is open again with the removed lots
#      and every lot has its quantity back.
# It prints remove_expired_install_seconds= (ci/stack.sh up), remove_expired_confirm_seconds= (the one Confirm, press to answer),
# remove_expired_reset_seconds= (the restore) and remove_expired_seconds= (all of it), then remove_expired_fails=<n>, and exits
# non-zero when n > 0.
set -u

root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-rexp.XXXXXX") || exit 1
sname="rexp$$"
tree="$scratch/rtree"
uid=remove-expired-stock__all
cd "$root" || exit 1

fails=0
started=$SECONDS
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# session: the lines on stdin in an SC session of this script's stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$sname" SC | LC_ALL=C tr -d '\r' | LC_ALL=C grep '^RES '; }

cleanup() {
  local rc=$?
  bash "$stack" down --name "$sname" > /dev/null 2>&1
  exit "$rc"
}
trap cleanup EXIT

finish() {
  echo "remove_expired_seconds=$((SECONDS - started))"
  echo "remove_expired_fails=$fails"
  [ "$fails" = 0 ]
  exit $?
}

# The tier stack's assembled tree, without its .env, with step 2a on.
src_dir=$(bash "$stack" info --name "$stack_name" | sed -n 's/^dir=//p')
if [ -z "$src_dir" ] || [ ! -f "$src_dir/docker-compose.yml" ] || [ ! -f "$src_dir/web/dist/index.html" ]; then
  echo "FAIL install: the tier stack $stack_name holds no assembled tree"
  fails=1
  finish
fi
mkdir -p "$tree" || exit 1
(cd "$src_dir" && tar -cf - --exclude=./.env .) | (cd "$tree" && tar -xf -) || {
  echo "FAIL install: the tree of $stack_name could not be copied"
  fails=1
  finish
}
printf '0\n1\n2a\n' > "$tree/release/steps"

# The figures of the install's date (the default dataset and as-of date), formatted as the screen writes them.
python3 -I - "$tree/expected/supplied/2026-12-11/remove-expired-stock.json" "$scratch/want.json" << 'PY' || {
import json
import sys
from decimal import Decimal

figures = json.load(open(sys.argv[1]))["figures"]


def count(number, one, many):
    return "{:,} {}".format(number, one if number == 1 else many)


def money(text):
    return "${:,.2f}".format(Decimal(text))


want = {
    "removedLots": figures["removed.lots"],
    "removedLotsText": count(figures["removed.lots"], "lot", "lots"),
    "removedUnitsText": count(figures["removed.units"], "unit", "units"),
    "removedValue": figures["removed.value"],
    "removedValueText": money(figures["removed.value"]),
    "listedUnitsText": count(figures["listed.units"], "unit", "units"),
    "leftLots": figures["left-out.lots"],
    "leftLotsText": count(figures["left-out.lots"], "lot", "lots"),
    "leftUnits": figures["left-out.units"],
    "leftUnitsText": count(figures["left-out.units"], "unit", "units"),
    "leftValue": figures["left-out.value"],
}
json.dump(want, open(sys.argv[2], "w"))
PY
  echo "FAIL install: the expected file of the job could not be read"
  fails=1
  finish
}
removed_value=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["removedValue"])' "$scratch/want.json")

# get <path> <file>: GET as sam on the screen channel; prints the HTTP status.
get() { curl -s -m 30 -o "$2" -w '%{http_code}' -u sam:ocudocket -H 'X-OcuDocket-Channel: screen' "$url$1" 2> /dev/null; }

# post <path> <body> <file>: POST as sam on the screen channel; prints <HTTP status>|<seconds>.
post() { curl -s -m 70 -o "$3" -w '%{http_code}|%{time_total}' -u sam:ocudocket -X POST -H 'Content-Type: application/json' -H 'X-OcuDocket-Channel: screen' -d "$2" "$url$1" 2> /dev/null; }

# outcome <file>: the outcome of a PressAnswer envelope, or the code of an error.
outcome() { python3 -I -c 'import json, sys; d = json.load(open(sys.argv[1])); print(d["data"]["outcome"] if "data" in d else d.get("code", "?"))' "$1" 2> /dev/null || echo "?"; }

# validate <contract file> <operation> <file>: nothing and success, or the first lines of the contract check and failure.
validate() {
  local out
  if out=$(python3 -I "$root/ci/contract.py" validate "contract/$1" "$2" 200 "$3" "$root" 2>&1); then return 0; fi
  printf '%s\n' "$out" | head -n 2 | tr '\n' ' '
  return 1
}

# log_entries <file> <norecord file>: the answer of GET /v1/log with the record a plan attached taken out of each entry (its shape is
# not in the contract yet); prints the number of entries.
log_entries() {
  python3 -I -c 'import json, sys; d = json.load(open(sys.argv[1])); [e.pop("record", None) for e in d["data"]]; json.dump(d, open(sys.argv[2], "w")); print(len(d["data"]))' "$1" "$2" 2> /dev/null || echo "?"
}

# lots: "<digest> <number of lots>" of every ProductInventory row's quantity on the stack.
lots() {
  session << 'LINES' | sed -n 's/^RES lots //p'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT uid, quantity FROM SC_Data.ProductInventory ORDER BY uid") Set t="" While r.%Next() { Set t=t_r.%Get("uid")_"="_r.%Get("quantity")_";" } Write !,"RES lots ",$System.Encryption.Base64Encode($System.Encryption.SHA1Hash(t))," ",$Length(t,";")-1
LINES
}

# check_open <strip file> <rows file> <want file>: prints each way the job is not as listed with its removed lots, and succeeds when none.
check_open() {
  python3 -I - "$1" "$2" "$3" << 'PY'
import json
import sys

strip = json.load(open(sys.argv[1]))["data"]
rows = json.load(open(sys.argv[2]))["data"]
want = json.load(open(sys.argv[3]))
bad = []
found = [job for job in strip["jobs"] if job["uid"] == "remove-expired-stock__all"]
if len(found) != 1:
    print("the strip holds %d jobs of the uid" % len(found))
    sys.exit(1)
job = found[0]
expect = {
    "state": "open",
    "confirm": True,
    "asksFirst": True,
    "title": "Remove expired stock",
    "figures": "%s \u00b7 %s \u00b7 %s" % (want["removedLotsText"], want["removedUnitsText"], want["removedValueText"]),
    "sentence": "1 packaging lot is left out.",
    "agreeLabel": "Agree to remove %s" % want["removedValueText"],
    "progressText": "Removing %s\u2026" % want["removedLotsText"],
}
for name, value in expect.items():
    if job.get(name) != value:
        bad.append("%s is %r, not %r" % (name, job.get(name), value))
if (job.get("amount") or {}).get("value") != want["removedValue"]:
    bad.append("amount is %r, not %r" % (job.get("amount"), want["removedValue"]))
kinds = [row["kind"] for row in rows["rows"]]
if kinds != ["total"] + ["row"] * want["removedLots"] + ["left-out"] * want["leftLots"]:
    bad.append("the rows are %r" % kinds)
elif rows["columns"] != ["Part", "Expired on", "Units", "Value"]:
    bad.append("the columns are %r" % rows["columns"])
else:
    total, left = rows["rows"][0], rows["rows"][-1]
    if total["cells"][0]["text"] != want["removedLotsText"] or total["cells"][3]["value"] != want["removedValue"]:
        bad.append("the total row is %r" % total["cells"])
    if left["cells"][0]["text"] != "Gift Basket & Wrap Set" or left["cells"][2]["text"] != want["leftUnitsText"] or left["cells"][3]["value"] != want["leftValue"]:
        bad.append("the left-out row is %r" % left["cells"])
    if left.get("note") != "Packaging with an expiry date may be a data error.":
        bad.append("the left-out note is %r" % left.get("note"))
    expiries = [row["cells"][1]["value"] for row in rows["rows"][1:-1]]
    if expiries != sorted(expiries):
        bad.append("the removed lots are not in expiry order: %r" % expiries)
print("; ".join(bad))
sys.exit(1 if bad else 0)
PY
}

# 1: the install.
t0=$SECONDS
bash "$stack" up --name "$sname" --from "$tree" > "$scratch/up.log" 2>&1
up_rc=$?
echo "remove_expired_install_seconds=$((SECONDS - t0))"
attempt=$(sed -n 's/^attempt=//p' "$scratch/up.log" | tail -n 1)
if [ "$up_rc" = 0 ] && [ "$attempt" = 1 ]; then
  pass "install: ci/stack.sh up exited 0 on its first attempt with step 2a on"
elif [ "$up_rc" = 0 ]; then
  fail "install: the stack's install did not pass on its first attempt (attempt=${attempt:-none})"
  awk '/^The install failed on its first attempt/ { on = 1 } /^project=/ { on = 0 } on' "$scratch/up.log"
  finish
else
  fail "install: ci/stack.sh up exited $up_rc; its last lines follow"
  tail -n 25 "$scratch/up.log"
  finish
fi
url=$(bash "$stack" info --name "$sname" | sed -n 's/^url=//p')

# 2: listed.
before_lots=$(lots)
code=$(get /v1/strip "$scratch/strip-0.json")
rcode=$(get "/v1/strip/$uid/rows" "$scratch/rows-0.json")
out=""
if [ "$code" = 200 ] && [ "$rcode" = 200 ] && [ -n "$before_lots" ] && out=$(validate strip.json getStrip "$scratch/strip-0.json") && out=$(validate strip.json getJobRows "$scratch/rows-0.json") && out=$(check_open "$scratch/strip-0.json" "$scratch/rows-0.json" "$scratch/want.json"); then
  pass "listed: the strip lists the job open with its figures, sentence, agree and progress texts, and its rows end with the left-out packaging lot and its note"
else
  fail "listed: GET /v1/strip answered $code and the rows $rcode (lots at the install '$before_lots'): $out"
  finish
fi

# 3: Confirm.
answer=$(post "/v1/strip/$uid/confirm" "{\"amountShown\":\"$removed_value\"}" "$scratch/confirm.json")
code=${answer%%|*}
echo "remove_expired_confirm_seconds=${answer##*|}"
out=$(python3 -I - "$scratch/confirm.json" "$scratch/want.json" << 'PY'
import json
import sys

data = json.load(open(sys.argv[1]))["data"]
want = json.load(open(sys.argv[2]))
bad = []
if data["sentence"] != 'You confirmed "Remove expired stock".':
    bad.append("the sentence is %r" % data["sentence"])
effect = [(line["name"], line["before"]["text"], line["after"]["text"]) for line in data["effect"]]
if effect != [("Expired stock", want["listedUnitsText"], want["leftUnitsText"])]:
    bad.append("the effect is %r" % effect)
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
)
py_rc=$?
if [ "$code" = 200 ] && [ "$(outcome "$scratch/confirm.json")" = applied ] && validate strip.json confirmJob "$scratch/confirm.json" > /dev/null && [ "$py_rc" = 0 ] && [ "$out" = ok ]; then
  pass "confirm: Confirm with the removed value answers 200 applied, validates against confirmJob, and states the effect Expired stock"
else
  fail "confirm: Confirm answered $code (python exit $py_rc): $out $(head -c 300 "$scratch/confirm.json")"
fi

# 4: the log entry.
code=$(get /v1/log "$scratch/log-1.json")
entries=$(log_entries "$scratch/log-1.json" "$scratch/log-1.norecord")
out=$(python3 -I - "$scratch/log-1.json" "$scratch/want.json" << 'PY'
import json
import sys

data = json.load(open(sys.argv[1]))["data"]
want = json.load(open(sys.argv[2]))
mine = [entry for entry in data if entry["choice"] == "Confirmed: %s" % want["removedLotsText"]]
bad = []
if len(mine) != 1:
    bad.append("the log holds %d entries of the job" % len(mine))
else:
    entry = mine[0]
    lines = [(line["name"], line["before"]["text"], line["after"]["text"]) for line in entry["figures"]]
    if lines != [("Expired stock", want["listedUnitsText"], want["leftUnitsText"])]:
        bad.append("the effect lines are %r" % lines)
    for text in ("Expired stock", want["listedUnitsText"], want["leftUnitsText"]):
        if text not in entry["effect"]:
            bad.append("the effect text %r lacks %r" % (entry["effect"], text))
    if "Sam's screen" not in entry["byLine"]:
        bad.append("the by-line is %r" % entry["byLine"])
    if entry["result"] != "done":
        bad.append("the result is %r" % entry["result"])
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
)
py_rc=$?
if [ "$code" = 200 ] && [ "$entries" = 1 ] && validate log.json listLogEntries "$scratch/log-1.norecord" > /dev/null && [ "$py_rc" = 0 ] && [ "$out" = ok ]; then
  pass "log: the log holds the one entry Confirmed with the effect Expired stock, done, on Sam's screen"
else
  fail "log: GET /v1/log answered $code with '$entries' entries (python exit $py_rc): $out"
fi

# 5 and 6: the expired-stock KPI and task check 4, polled until the KPI reads the left-out lots and units.
polled=0
kpi_out=""
while :; do
  code=$(get /v1/kpis "$scratch/kpis.json")
  checks_code=$(get /v1/kpis/task-checks "$scratch/checks.json")
  kpi_out="unreadable"
  [ "$code" = 200 ] && [ "$checks_code" = 200 ] && kpi_out=$(python3 -I - "$scratch/kpis.json" "$scratch/checks.json" "$scratch/want.json" << 'PY'
import json
import sys

tiles = json.load(open(sys.argv[1]))["data"]
checks = json.load(open(sys.argv[2]))["data"]
want = json.load(open(sys.argv[3]))
names = [tile["name"] for tile in tiles if tile["id"] == "OcuExpiredUnits"]
rows = [row for check in checks if check["task"] == 4 for row in check["rows"] if names and row["checked"] == names[0]]
if len(rows) != 1:
    print("task check 4 holds %d expired-stock rows" % len(rows))
    sys.exit(1)
wanted = "%s|%s" % (want["leftLots"], want["leftUnits"])
print("%s %s" % (rows[0]["now"]["value"] == wanted, rows[0].get("mark")))
PY
  ) || kpi_out="unreadable"
  case "$kpi_out" in "True "*) break ;; esac
  [ "$polled" -ge 120 ] && break
  sleep 5
  polled=$((polled + 5))
done
if [ "$code" = 200 ] && [ "$checks_code" = 200 ] && validate kpis.json listKpiTaskChecks "$scratch/checks.json" > /dev/null && [ "${kpi_out%% *}" = True ]; then
  pass "kpi: the expired-stock KPI reads the left-out lots and units after $polled s"
else
  fail "kpi: the expired-stock row read '$kpi_out' (GET /v1/kpis $code, task checks $checks_code) after $polled s"
fi
if [ "${kpi_out#* }" = changed ]; then
  pass "task check 4: the expired-stock row is marked changed (Changed since the last reset)"
else
  fail "task check 4: the expired-stock row's mark is '${kpi_out#* }', not changed"
fi

# 7: the job stays, confirmed.
stays=""
for tries in $(seq 1 12); do
  code=$(get /v1/strip "$scratch/strip-1.json")
  rcode=$(get "/v1/strip/$uid/rows" "$scratch/rows-1.json")
  stays=$(python3 -I - "$scratch/strip-1.json" "$scratch/rows-1.json" "$scratch/want.json" << 'PY'
import json
import sys

strip = json.load(open(sys.argv[1]))["data"]
rows = json.load(open(sys.argv[2]))["data"]
want = json.load(open(sys.argv[3]))
bad = []
found = [job for job in strip["jobs"] if job["uid"] == "remove-expired-stock__all"]
if len(found) != 1:
    print("the strip holds %d jobs of the uid" % len(found))
    sys.exit(1)
job = found[0]
if job["state"] != "confirmed" or job["confirm"] is not False:
    bad.append("the job is %s with confirm %r" % (job["state"], job["confirm"]))
if job["figures"] != "0 lots \u00b7 0 units \u00b7 $0.00":
    bad.append("the figures are %r" % job["figures"])
kinds = [row["kind"] for row in rows["rows"]]
if kinds != ["total", "left-out"]:
    bad.append("the rows are %r" % kinds)
elif rows["rows"][-1].get("note") != "Packaging with an expiry date may be a data error." or rows["rows"][-1]["cells"][2]["text"] != want["leftUnitsText"]:
    bad.append("the left-out row is %r" % rows["rows"][-1])
print("; ".join(bad) if bad else "ok")
sys.exit(1 if bad else 0)
PY
  ) || stays="${stays:-no result: the check did not run to its end}"
  [ "$code" = 200 ] && [ "$rcode" = 200 ] && [ "$stays" = ok ] && break
  sleep 5
done
after_lots=$(lots)
if [ "$code" = 200 ] && [ "$rcode" = 200 ] && validate strip.json getStrip "$scratch/strip-1.json" > /dev/null && validate strip.json getJobRows "$scratch/rows-1.json" > /dev/null && [ "$stays" = ok ] && [ -n "$before_lots" ] && [ -n "$after_lots" ]; then
  pass "stays: the strip shows the job confirmed with no Confirm, 0 lots, 0 units and \$0.00, and the left-out lot still listed with its note"
else
  fail "stays: the strip answered $code and the rows $rcode: $stays (lots at the install '$before_lots', after the Confirm '$after_lots')"
fi

# 8: a second Confirm, twice: with the amount of the first press (no longer the job's amount) and with the amount the confirmed job
# now serves (so that the check of the amount shown cannot be the layer that refuses; the refusal is the job's state, in every layer
# that holds it).
served=$(python3 -I -c 'import json, sys; print([j for j in json.load(open(sys.argv[1]))["data"]["jobs"] if j["uid"] == sys.argv[2]][0]["amount"]["value"])' "$scratch/strip-1.json" "$uid" 2> /dev/null)
answer=$(post "/v1/strip/$uid/confirm" "{\"amountShown\":\"$removed_value\"}" "$scratch/confirm-2.json")
code=${answer%%|*}
answer=$(post "/v1/strip/$uid/confirm" "{\"amountShown\":\"$served\"}" "$scratch/confirm-3.json")
code_served=${answer%%|*}
log_code=$(get /v1/log "$scratch/log-2.json")
entries=$(log_entries "$scratch/log-2.json" "$scratch/log-2.norecord")
if [ -n "$served" ] && [ "$served" != "$removed_value" ] && [ "$code" = 409 ] && [ "$(outcome "$scratch/confirm-2.json")" = not-open ] && [ "$code_served" = 409 ] && [ "$(outcome "$scratch/confirm-3.json")" = not-open ] && [ "$log_code" = 200 ] && [ "$entries" = 1 ] && validate log.json listLogEntries "$scratch/log-2.norecord" > /dev/null; then
  pass "second Confirm: answers 409 not-open with the first amount and with the served amount ($served), and adds no log entry"
else
  fail "second Confirm: answered $code with $(head -c 300 "$scratch/confirm-2.json"), and $code_served with the served amount '$served' $(head -c 300 "$scratch/confirm-3.json"); the log (GET /v1/log answered $log_code) holds '$entries' entries"
fi

# 9: the reset.
r0=$SECONDS
reset_out=""
if bash "$stack" restore --name "$sname" > "$scratch/restore.out" 2>&1; then
  ready=0
  while [ $((SECONDS - r0)) -lt 300 ]; do
    if [ "$(curl -s -m 20 -o /dev/null -w '%{http_code}' -u sam:ocudocket "$url/v1/status" 2> /dev/null)" = 200 ]; then
      ready=1
      break
    fi
    sleep 1
  done
  echo "remove_expired_reset_seconds=$((SECONDS - r0))"
  if [ "$ready" = 1 ]; then
    code=$(get /v1/strip "$scratch/strip-3.json")
    rcode=$(get "/v1/strip/$uid/rows" "$scratch/rows-3.json")
    reset_ok=0
    reset_out=$(check_open "$scratch/strip-3.json" "$scratch/rows-3.json" "$scratch/want.json") && reset_ok=1
    reset_lots=$(lots)
    if [ "$code" = 200 ] && [ "$rcode" = 200 ] && validate strip.json getStrip "$scratch/strip-3.json" > /dev/null && validate strip.json getJobRows "$scratch/rows-3.json" > /dev/null && [ "$reset_ok" = 1 ] && [ -z "$reset_out" ] && [ -n "$before_lots" ] && [ -n "$after_lots" ] && [ -n "$reset_lots" ] && [ "$reset_lots" = "$before_lots" ] && [ "$after_lots" != "$before_lots" ]; then
      pass "reset: after the restore the job is open again with its removed lots, and every lot has its quantity back"
    else
      fail "reset: the strip answered $code and the rows $rcode: $reset_out; lots at the install '$before_lots', after the Confirm '$after_lots', after the restore '$reset_lots'"
    fi
  else
    fail "reset: the instance did not answer the status call within 300 s after the restore"
  fi
else
  fail "reset: ci/stack.sh restore did not exit 0: $(tail -n 4 "$scratch/restore.out" | tr '\n' ' ')"
fi

bash "$stack" down --name "$sname" > /dev/null 2>&1
if listing=$(bash "$stack" ls 2> /dev/null) && ! printf '%s\n' "$listing" | grep -qw "$sname"; then :; else fail "down: the stack $sname is still listed, or the listing failed"; fi

finish
