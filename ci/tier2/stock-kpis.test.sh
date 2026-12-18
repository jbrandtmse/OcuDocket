#!/usr/bin/env bash
# Tier 2: the five warehouse KPIs of step 1 (stock expiring, stock expired, late sales orders, overdue shipments and revenue by basket) over HTTP as sam, on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from
# ci/tier.sh). On an install without step 1 it switches step 1 on ("0 1") and applies the loaded declarations and builds the declared
# cubes (OcuDocket.Test.BI.DeclaredKpis.Ready); on an install with step 1 it changes nothing. Then, signed in as sam with HTTP Basic:
#   1. GET /v1/kpis answers 200 as JSON and the body validates against the 200 response of listKpis in contract/kpis.json;
#   2. its first two ids are OcuExpiringUnits and OcuExpiredUnits, in that order, and the five ids of this epic are in the list in
#      grid order (OcuLateSalesOrders, OcuOverdueShipments and OcuOrderedRevenue come after the two stock KPIs);
#   3. their figures and lines equal expected/<dataset>/<as-of of the envelope>/step-1-engine.json: the share and its text, the
#      expired figure "<lots> lots, a middle dot, <units> units" with its value and no unit words, the two counts and the expired units in the
#      expiring tile's line, the share with the expired units counted too in the line and in the definition's left-out term. Both the line and the left-out term
#      say that expired stock is not in this figure and is shown separately (U-41);
#   4. the late sales orders and the overdue shipments equal the file's figures and the late tile's setting is the muted line; the
#      revenue figure is the file's total as money with its decimal value, the tile has no rows, and its counted term has one line
#      for each basket of the file, each with the basket's name and the file's figure; every definition has its three terms, and
#      each new tile's name, unit words and terms (and the muted line) are the entries of OcuDocket.Text.Warehouse, read from the
#      source by ci/catalogs.py.
# The time of that one call is printed as kpis_seconds=<seconds>. The step list is put back as it was and the definitions that Ready
# created are taken away, also on a failure. The script prints stock_kpis_fails=<n> and exits non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-stock-kpis.XXXXXX") || exit 1

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# session: the lines on stdin in an SC session of the stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r' | grep '^RES '; }

# The step list as the stack holds it now, as <$Data>|<value>.
original=$(session <<'LINES' | sed -n 's/^RES steps //p'
Write !,"RES steps ",$Data(^OcuDocket.Config("steps")),"|",$Get(^OcuDocket.Config("steps"))
LINES
)
if [ -z "$original" ]; then
  echo "FAIL stock kpis: the stack's step list could not be read"
  echo "stock_kpis_fails=1"
  exit 1
fi

# Whether the install has step 1 on already: a step list that names it.
has_step_one=0
case " ${original#*|} " in *" 1 "*) has_step_one=1 ;; esac

cleanup() {
  local rc=$?
  if [ "$has_step_one" = 0 ]; then
    session > /dev/null <<'LINES'
Do ##class(OcuDocket.Test.BI.DeclaredKpis).Unready()
LINES
    if [ "${original%%|*}" = 0 ]; then
      session > /dev/null <<'LINES'
Kill ^OcuDocket.Config("steps")
LINES
    else
      session > /dev/null <<LINES
Set ^OcuDocket.Config("steps") = "${original#*|}"
LINES
    fi
  fi
  exit "$rc"
}
trap cleanup EXIT

if [ "$has_step_one" = 0 ]; then
  ready=$(session <<'LINES' | sed -n 's/^RES ready //p'
Set ^OcuDocket.Config("steps") = "0 1"
Set sc = ##class(OcuDocket.Test.BI.DeclaredKpis).Ready()
Write !,"RES ready ",$Select(sc: "ok", 1: $SYSTEM.Status.GetErrorText(sc))
LINES
)
  if [ "$ready" = ok ]; then pass "stock kpis: step 1 is on and the loaded declarations are applied"; else
    fail "stock kpis: the declarations were not applied: $ready"
    echo "stock_kpis_fails=$fails"
    exit 1
  fi
else
  pass "stock kpis: the install has step 1 on already"
fi

answer=$(curl -s -m 60 -o "$scratch/list.json" -w '%{http_code}|%{content_type}|%{time_total}' -u sam:ocudocket "$url/v1/kpis" 2> /dev/null)
code=${answer%%|*}
seconds=${answer##*|}
ctype=${answer#*|}
ctype=${ctype%|*}
echo "kpis_seconds=$seconds"
if [ "$code" = 200 ]; then pass "stock kpis: GET /v1/kpis as sam answers 200"; else fail "stock kpis: GET /v1/kpis answered $code with $(head -c 200 "$scratch/list.json")"; fi
case "$ctype" in application/json*) pass "stock kpis: the answer is JSON" ;; *) fail "stock kpis: the answer's content type is $ctype" ;; esac
if out=$(python3 -I "$root/ci/contract.py" validate contract/kpis.json listKpis 200 "$scratch/list.json" "$root" 2>&1); then
  pass "stock kpis: the list validates against contract/kpis.json"
else
  fail "stock kpis: the list does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"
fi

# The name of each product as the live product table holds it (a basket's name in the revenue tile), as <uid>|<name> lines.
session <<'LINES' | sed -n 's/^RES product //p' > "$scratch/products.txt"
Set rows = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, name FROM SC_Data.Product") While rows.%Next() { Write !,"RES product ",rows.%GetData(1),"|",rows.%GetData(2) }
LINES

# The text catalogs of the tree, key -> text, from the source files (the words the three new tiles must carry).
if ! python3 -I "$root/ci/catalogs.py" dump "$root" > "$scratch/catalog.json" 2> /dev/null; then : > "$scratch/catalog.json"; fi

# check <list file> <root> <products> <catalog>: one line per finding, none when every figure matches the reference file of the
# envelope's as-of date.
findings=$(python3 -I - "$scratch/list.json" "$root" "$scratch/products.txt" "$scratch/catalog.json" <<'PY'
import json, os, sys
from decimal import Decimal

def say(text):
    print(text)

try:
    body = json.load(open(sys.argv[1]))
    data = body["data"]
except (OSError, ValueError, KeyError, TypeError):
    say("the list is unreadable")
    sys.exit(0)
ids = [item["id"] for item in data[:2]]
if ids != ["OcuExpiringUnits", "OcuExpiredUnits"]:
    say("the first two ids are %s" % ids)
    sys.exit(0)
mine = ["OcuExpiringUnits", "OcuExpiredUnits", "OcuLateSalesOrders", "OcuOverdueShipments", "OcuOrderedRevenue"]
order = [item["id"] for item in data if item["id"] in mine]
if order != mine:
    say("the ids of this epic are %s in the list, not %s" % (order, mine))
    sys.exit(0)
path = os.path.join(sys.argv[2], "expected", body["dataset"], body["asOf"], "step-1-engine.json")
try:
    figures = json.load(open(path))["figures"]
except (OSError, ValueError, KeyError, TypeError):
    say("no reference file at expected/%s/%s/step-1-engine.json" % (body["dataset"], body["asOf"]))
    sys.exit(0)

def number(value):
    return "{:,}".format(int(value))

def word(count, one, many):
    return "1 " + one if int(count) == 1 else number(count) + " " + many

expiring, expired = data[0], data[1]
share = figures["stock.expiring.21.share"]
with_expired = figures["stock.expiring.21.share-with-expired"]
wanted = [
    (expiring["figure"], {"text": share + "%", "value": share}, "the expiring figure"),
    (expired["figure"], {"text": word(figures["stock.expired.lots"], "lot", "lots") + " \u00b7 " + word(figures["stock.expired.units"], "unit", "units"), "value": str(figures["stock.expired.units"])}, "the expired figure"),
    (expired["units"], "", "the expired units words"),
]
for got, want, name in wanted:
    if got != want:
        say("%s is %r and the file says %r" % (name, got, want))
setting = expiring.get("setting", "")
for name, text in (
    ("the expiring units", number(figures["stock.expiring.21.units"])),
    ("all units", number(figures["stock.on-hand.units"])),
    ("the expired units", number(figures["stock.expired.units"])),
    ("the share with expired stock", with_expired + "%"),
):
    if text not in setting:
        say("the expiring line %r lacks %s (%s)" % (setting, name, text))
    if name == "the share with expired stock" and text not in expiring["definition"]["leftOut"]:
        say("the expiring definition's left-out term lacks %s (%s)" % (name, text))
if number(figures["stock.expired.units"]) not in expiring["definition"]["leftOut"]:
    say("the expiring definition's left-out term lacks the expired units")
for where, text in (("line", setting), ("definition's left-out term", expiring["definition"]["leftOut"])):
    for phrase in ("not in this figure", "shown separately"):
        if phrase not in text:
            say("the expiring %s does not say %r about expired stock (U-41)" % (where, phrase))
by_id = {item["id"]: item for item in data}
late, overdue, revenue = by_id["OcuLateSalesOrders"], by_id["OcuOverdueShipments"], by_id["OcuOrderedRevenue"]
for item, name in ((late, "sales.late-orders"), (overdue, "shipments.overdue.shipments")):
    want = {"text": number(figures[name]), "value": str(figures[name])}
    if item["figure"] != want:
        say("the figure of %s is %r and the file says %r" % (item["id"], item["figure"], want))
if late.get("setting") != "Not fully shipped, with a requested ship date before the as-of date.":
    say("the late sales orders line is %r" % late.get("setting"))
if "setting" in overdue:
    say("the overdue shipments tile has the line %r" % overdue["setting"])

def money(text):
    whole, cents = str(Decimal(text).quantize(Decimal("0.01"))).split(".")
    return "${:,}.{}".format(int(whole), cents)

total = figures["sales.revenue.ordered"]
if revenue["figure"] != {"text": money(total), "value": total}:
    say("the revenue figure is %r and the file says %r" % (revenue["figure"], total))
if "rows" in revenue:
    say("the revenue tile has rows")
baskets = {name: value for name, value in figures.items() if name.startswith("sales.revenue.ordered.")}
lines = revenue["definition"]["counted"].split("\n")[1:]
names = {}
try:
    for row in open(sys.argv[3], encoding="utf-8").read().splitlines():
        uid, _, product = row.partition("|")
        names[uid.lower()] = product
except OSError:
    pass
prefix = "sales.revenue.ordered."
wanted_lines = sorted(names.get(name[len(prefix):], name[len(prefix):]) + ": " + money(value) for name, value in baskets.items())
if len(baskets) < 2 or not names:
    say("the file has %d baskets and the product table gave %d names" % (len(baskets), len(names)))
elif sorted(lines) != wanted_lines:
    say("the revenue counted term has the basket lines %r and the file and the product table give %r" % (sorted(lines), wanted_lines))
if sum(int(value.replace(".", "")) for value in baskets.values()) != int(total.replace(".", "")):
    say("the file's baskets do not add up to its total")
# The name, the unit words and the three terms of each new tile are the Warehouse catalog's.
try:
    catalog = json.load(open(sys.argv[4]))
except (OSError, ValueError):
    catalog = {}
for item, area in ((late, "late"), (overdue, "overdue"), (revenue, "revenue")):
    base = "warehouse." + area
    if base + ".name" not in catalog:
        say("the catalog of the warehouse has no entries for %s" % area)
        continue
    counted = catalog[base + ".counted"]
    got_counted = item["definition"]["counted"].split("\n")[0] if area == "revenue" else item["definition"]["counted"]
    for name, got, want in (
        ("name", item["name"], catalog[base + ".name"]),
        ("unit words", item["units"], catalog[base + ".units"]),
        ("counted term", got_counted, counted),
        ("against term", item["definition"]["against"], catalog[base + ".against"]),
        ("left-out term", item["definition"]["leftOut"], catalog[base + ".left-out"]),
    ):
        if got != want:
            say("the %s of %s is %r and the catalog says %r" % (name, item["id"], got, want))
if late.get("setting") != catalog.get("warehouse.late.line"):
    say("the late sales orders line is %r and the catalog says %r" % (late.get("setting"), catalog.get("warehouse.late.line")))
for item in (expiring, expired, late, overdue, revenue):
    if sorted(item["definition"]) != ["against", "counted", "leftOut"]:
        say("%s has the definition terms %s" % (item["id"], sorted(item["definition"])))
PY
) || findings="the figure checker did not finish: $findings"
if [ -z "$findings" ]; then
  pass "stock kpis: the five tiles are in grid order and every figure and line equals the reference file of the envelope's as-of date"
else
  while IFS= read -r line; do fail "stock kpis: $line"; done <<< "$findings"
fi

echo "stock_kpis_fails=$fails"
[ "$fails" -eq 0 ]
