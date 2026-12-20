#!/usr/bin/env bash
# Tier 2: the IRIS BI dashboard of the warehouse KPIs on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from
# ci/tier.sh). On an install without step 1 it switches step 1 on ("0 1") and applies the loaded declarations and builds the
# declared cubes (OcuDocket.Test.BI.DeclaredKpis.Ready), and takes them away again on exit; on an install with step 1 it changes
# nothing. With OCD_DASHBOARDS_FRESH=1 (the install tier's --dashboards case, on a stack installed with step 1 on) it builds nothing,
# calls no Ready and changes no step list. Then:
#   1. in an SC session, the cells of each of the seven pivots of OcuDocket.BI.Dashboards are read by the query that the viewer runs
#      (OcuDocket.Test.BI.Pivots.Cells), and signed in as sam with HTTP Basic, GET /v1/kpis answers 200 and validates against
#      contract/kpis.json; every cell equals the tile's figure: the expiring share (with its two counts, the rows adding up to
#      the units on hand), the expired lots and the expired units (two pivots), the late sales orders, the overdue shipments, the
#      baskets (adding up to the revenue total) and each basket's line, and for each supplier the on-time share, whose cell is
#      100 x on-time / delivered and shows, with its column's format, the tile's share; the expiring, expired, revenue and on-time
#      pivots have no row but their members (no row for an All member; the late and overdue cells are read by their member); and
#      the expiring units, the units on hand, the expired lots and units, the late orders, the overdue shipments and the ordered
#      revenue equal the figures of the reference file expected/<dataset>/<as-of>/step-1-engine.json (an empty cell counts as 0);
#   2. signed in at the portal of /csp/sc as sam (the form of the portal's own page, with the cookies of a jar, and signed out at the end), the dashboard viewer
#      with the dashboard named by the catalog answers 200, asks for no sign-in and holds the seven widget titles (the viewer
#      answers 200 for a dashboard it cannot load too, with no widget), and the Analyzer, the Architect, the production
#      configuration and the system pages answer 403.
# The script prints dashboards_fails=<n> and exits non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-dashboards.XXXXXX") || exit 1

fresh=${OCD_DASHBOARDS_FRESH:-0}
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
  echo "FAIL dashboards: the stack's step list could not be read"
  echo "dashboards_fails=1"
  exit 1
fi

# Whether this run switched step 1 on and applied the declarations itself (never in the fresh mode).
has_step_one=0
case " ${original#*|} " in *" 1 "*) has_step_one=1 ;; esac
cleanup() {
  local rc=$?
  if [ "$fresh" != 1 ] && [ "$has_step_one" = 0 ]; then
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

if [ "$fresh" = 1 ]; then
  if [ "$has_step_one" = 1 ]; then pass "dashboards: step 1 is on as installed, and nothing builds"; else
    fail "dashboards: the fresh mode needs an install with step 1 on, and the step list is '${original#*|}'"
    echo "dashboards_fails=$fails"
    exit 1
  fi
elif [ "$has_step_one" = 0 ]; then
  ready=$(session <<'LINES' | sed -n 's/^RES ready //p'
Set ^OcuDocket.Config("steps") = "0 1"
Set sc = ##class(OcuDocket.Test.BI.DeclaredKpis).Ready()
Write !,"RES ready ",$Select(sc: "ok", 1: $SYSTEM.Status.GetErrorText(sc))
LINES
)
  if [ "$ready" = ok ]; then pass "dashboards: step 1 is on and the loaded declarations are applied"; else
    fail "dashboards: the declarations were not applied: $ready"
    echo "dashboards_fails=$fails"
    exit 1
  fi
else
  pass "dashboards: the install has step 1 on already"
fi

# The cells of the seven pivots, one JSON line each (an empty object when a pivot is missing or its query fails), in the order of
# OcuDocket.Test.BI.Pivots.Names.
session <<'LINES' | sed -n 's/^RES cells //p' > "$scratch/cells.txt"
Set pivots = ##class(OcuDocket.Test.BI.Pivots).Names()
For i = 0:1:pivots.%Size() - 1 { Set cells = ##class(OcuDocket.Test.BI.Pivots).Cells(pivots.%Get(i)) Write !,"RES cells ",i + 1," ",$Select($IsObject(cells): cells.%ToJSON(), 1: "{}") }
LINES
if [ "$(wc -l < "$scratch/cells.txt" | tr -d ' ')" = 7 ]; then pass "dashboards: the seven pivots answered a line of cells each"; else
  fail "dashboards: the pivots gave $(wc -l < "$scratch/cells.txt" | tr -d ' ') lines of cells, not 7"
fi

answer=$(curl -s -m 60 -o "$scratch/list.json" -w '%{http_code}' -u sam:ocudocket "$url/v1/kpis" 2> /dev/null)
if [ "$answer" = 200 ]; then pass "dashboards: GET /v1/kpis as sam answers 200"; else fail "dashboards: GET /v1/kpis answered $answer with $(head -c 200 "$scratch/list.json")"; fi
if out=$(python3 -I "$root/ci/contract.py" validate contract/kpis.json listKpis 200 "$scratch/list.json" "$root" 2>&1); then
  pass "dashboards: the list validates against contract/kpis.json"
else
  fail "dashboards: the list does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"
fi

# check <list file> <cells file> <root>: one line per finding, none when every cell equals the tile and the reference file.
findings=$(python3 -I - "$scratch/list.json" "$scratch/cells.txt" "$root" <<'PY'
import json, os, sys
from decimal import Decimal

def dec(value):
    return Decimal(str(value) or "0")

def say(text):
    print(text)

try:
    body = json.load(open(sys.argv[1]))
    tiles = {item["id"]: item for item in body["data"]}
    lines = [json.loads(line.split(" ", 1)[1]) for line in open(sys.argv[2]).read().splitlines()]
except (OSError, ValueError, KeyError, TypeError, IndexError):
    say("the list or the cells are unreadable")
    sys.exit(0)
if len(lines) != 7 or any(not cell for cell in lines):
    say("a pivot gave no cells: %s" % ["ok" if cell else "none" for cell in lines])
    sys.exit(0)
expiring, expired_lots, expired_units, late, overdue, revenue, ontime = lines

def table(cells):
    names = cells["columns"]
    return {row["label"]: dict(zip(names, row["values"])) for row in cells["rows"]}

def number(value):
    return "{:,}".format(int(dec(value)))

def word(count, one, many):
    return "1 " + one if int(dec(count)) == 1 else number(count) + " " + many

def share(part, whole):
    tenths = (2000 * int(dec(part)) + int(dec(whole))) // (2 * int(dec(whole)))
    return "%d.%d" % (tenths // 10, tenths % 10)

def one_decimal_half_up(value):
    """The text of a value to one decimal, a half rounded up, which is how the column's format '#.#' shows it."""
    tenths = int((dec(value) * 10 + dec("0.5")).to_integral_value(rounding="ROUND_FLOOR"))
    return "%d.%d" % (tenths // 10, tenths % 10)

def money(text):
    whole, cents = str(dec(text).quantize(dec("0.01"))).split(".")
    return "${:,}.{}".format(int(whole), cents)

for key in ("OcuExpiringUnits", "OcuExpiredUnits", "OcuLateSalesOrders", "OcuOverdueShipments", "OcuOrderedRevenue", "OcuOnTime"):
    if key not in tiles:
        say("the list has no tile %s" % key)
        sys.exit(0)

# Expiring: no All row; the share of Within21 over the rows' sum, and the two counts in the line.
rows = table(expiring)
statuses = {"Within21", "Expired", "Later", "None"}
if not set(rows) <= statuses or not {"Within21", "Expired", "Later"} <= set(rows):
    say("the expiring pivot has the rows %s, not statuses only" % sorted(rows))
else:
    part, whole = rows["Within21"]["Units"], sum(dec(cells["Units"]) for cells in rows.values())
    tile = tiles["OcuExpiringUnits"]
    want = {"text": share(part, whole) + "%", "value": share(part, whole)}
    if tile["figure"] != want:
        say("the expiring tile is %r and the cells say %r" % (tile["figure"], want))
    for name, text in (("the expiring units", number(part)), ("the units on hand", number(whole)), ("the expired units", number(rows["Expired"]["Units"]))):
        if text not in tile.get("setting", ""):
            say("the expiring line lacks %s (%s) of the cells" % (name, text))
# Expired: the lots of the one member in one pivot, the units in the other.
if expired_lots["columns"] != ["Lots"] or expired_units["columns"] != ["Units"]:
    say("the expired pivots have the columns %s and %s" % (expired_lots["columns"], expired_units["columns"]))
rows_lots, rows_units = table(expired_lots), table(expired_units)
if sorted(rows_lots) != ["Expired"] or sorted(rows_units) != ["Expired"]:
    say("the expired pivots have the rows %s and %s" % (sorted(rows_lots), sorted(rows_units)))
else:
    lots, units = rows_lots["Expired"]["Lots"], rows_units["Expired"]["Units"]
    want = {"text": word(lots, "lot", "lots") + " \u00b7 " + word(units, "unit", "units"), "value": str(int(dec(units)))}
    if tiles["OcuExpiredUnits"]["figure"] != want:
        say("the expired tile is %r and the cells say %r" % (tiles["OcuExpiredUnits"]["figure"], want))
# Late and overdue.
late_orders = table(late)["Late"]["Orders"]
overdue_shipments = table(overdue)["Overdue"]["Shipments"]
for key, value in (("OcuLateSalesOrders", late_orders), ("OcuOverdueShipments", overdue_shipments)):
    want = {"text": number(value), "value": str(int(dec(value)))}
    if tiles[key]["figure"] != want:
        say("the tile %s is %r and the cells say %r" % (key, tiles[key]["figure"], want))
# Revenue: one row for each basket of the tile and none more, each basket's line, and the baskets' sum equal to the tile's total.
rows = table(revenue)
tile = tiles["OcuOrderedRevenue"]
baskets = {}
for line in tile["definition"]["counted"].split("\n")[1:]:
    name, _, figure = line.rpartition(": ")
    baskets[name] = figure
if sorted(rows) != sorted(baskets):
    say("the revenue pivot has the rows %s, and the tile has the baskets %s" % (sorted(rows), sorted(baskets)))
else:
    total = sum(dec(cells["Revenue"]) for cells in rows.values())
    if tile["figure"] != {"text": money(total), "value": "%.2f" % total}:
        say("the revenue tile is %r and the baskets add up to %r" % (tile["figure"], total))
    for name, figure in baskets.items():
        if money(rows[name]["Revenue"]) != figure:
            say("the basket %s is %s in the cells and %s in the tile" % (name, money(rows[name]["Revenue"]), figure))
# On-time: one column, the share in percent; for each supplier the cell is 100 x on-time / delivered of the tile's two counts, shows
# (with the column's format) the tile's share, and is empty when nothing was delivered.
rows = table(ontime)
columns = ontime["columns"]
if columns != ["On-time share (%)"] or ontime["formats"] != ["#.#"]:
    say("the on-time pivot has the columns %s with the formats %s" % (columns, ontime["formats"]))
else:
    tile = tiles["OcuOnTime"]
    tile_rows = {row["name"]: row for row in tile["rows"]}
    if sorted(tile_rows) != sorted(rows):
        say("the on-time pivot's suppliers %s are not the tile's %s" % (sorted(rows), sorted(tile_rows)))
    for name, cells in rows.items():
        cell = cells[columns[0]]
        counts = tile_rows.get(name, {}).get("counts")
        if counts is None:
            continue
        on_time, delivered = dec(counts["count"]["value"]), dec(counts["total"]["value"])
        if delivered == 0:
            if str(cell) != "":
                say("%s: nothing was delivered and the cell is %r" % (name, cell))
            continue
        if str(cell) == "" or abs(dec(cell) - 100 * on_time / delivered) >= dec("1e-9"):
            say("%s: the cell is %r and the tile's counts give %s" % (name, cell, 100 * on_time / delivered))
        elif one_decimal_half_up(cell) != counts["share"]["value"]:
            say("%s: the cell shows %s and the tile's share is %s" % (name, one_decimal_half_up(cell), counts["share"]["value"]))
# The reference file of the envelope's as-of date: the figures that name a cell.
path = os.path.join(sys.argv[3], "expected", body["dataset"], body["asOf"], "step-1-engine.json")
try:
    figures = json.load(open(path))["figures"]
except (OSError, ValueError, KeyError, TypeError):
    figures = None
    say("no reference file at expected/%s/%s/step-1-engine.json" % (body["dataset"], body["asOf"]))
if figures is not None:
    checks = [
        ("stock.expiring.21.units", table(expiring)["Within21"]["Units"]),
        ("stock.on-hand.units", sum(dec(cells["Units"]) for cells in table(expiring).values())),
        ("stock.expired.lots", table(expired_lots)["Expired"]["Lots"]),
        ("stock.expired.units", table(expired_units)["Expired"]["Units"]),
        ("sales.late-orders", late_orders),
        ("shipments.overdue.shipments", overdue_shipments),
    ]
    for name, cell in checks:
        if name not in figures or dec(figures[name]) != dec(cell):
            say("the file's %s is %r and the cell is %r" % (name, figures.get(name), cell))
    revenue_sum = sum(dec(cells["Revenue"]) for cells in table(revenue).values())
    if dec(figures["sales.revenue.ordered"]) != revenue_sum:
        say("the file's sales.revenue.ordered is %r and the baskets add up to %r" % (figures["sales.revenue.ordered"], revenue_sum))
PY
) || findings="the checker did not finish: $findings"
if [ -z "$findings" ]; then
  pass "dashboards: every pivot cell equals the tile's figure and the reference file's"
else
  while IFS= read -r line; do fail "dashboards: $line"; done <<< "$findings"
fi

# The portal of /csp/sc as sam: the viewer with the named dashboard opens, and the tools and system pages answer 403.
base=$(printf '%s' "$url" | sed 's#^\(https\{0,1\}://[^/]*\).*#\1#')
if ! python3 -I "$root/ci/catalogs.py" dump "$root" > "$scratch/catalog.json" 2> /dev/null; then : > "$scratch/catalog.json"; fi
viewer=$(python3 -I - "$scratch/catalog.json" <<'PY'
import json, sys, urllib.parse
try:
    catalog = json.load(open(sys.argv[1]))
    print(catalog["warehouse.dashboards.viewer"].replace("{name}", urllib.parse.quote(catalog["calls.dashboard.name"], safe="")))
except (OSError, ValueError, KeyError):
    print("")
PY
)
if [ -z "$viewer" ]; then fail "dashboards: the catalogs give no viewer address"; else
  jar="$scratch/jar"
  page=/csp/sc/_DeepSee.UserPortal.Home.zen
  : > "$jar"
  curl -s -o "$scratch/login.html" -m 30 -c "$jar" "$base$page"
  token=$(grep -a -o 'name="IRISSessionToken" value="[^"]*"' "$scratch/login.html" | sed 's/.*value="//; s/"$//')
  curl -s -o /dev/null -m 30 -b "$jar" -c "$jar" -X POST --data-urlencode "IRISSessionToken=$token" --data-urlencode "IRISUsername=sam" \
    --data-urlencode "IRISPassword=ocudocket" --data-urlencode "IRISLogin=Login" "$base$page"
  code=$(curl -s -o "$scratch/viewer.html" -m 30 -w '%{http_code}' -b "$jar" -c "$jar" "$base$viewer")
  missing=$(python3 -I - "$scratch/catalog.json" "$scratch/viewer.html" <<'PY'
import json, sys
catalog = json.load(open(sys.argv[1]))
page = open(sys.argv[2], encoding="utf-8", errors="replace").read()
keys = ("warehouse.expiring.name", "warehouse.expired.lots-chart", "warehouse.expired.units-chart", "warehouse.late.name", "warehouse.overdue.name", "warehouse.revenue.name", "ontime.kpi.name")
print("; ".join(catalog[key] for key in keys if catalog[key] not in page))
PY
) || missing="(the titles could not be read)"
  if [ "$code" = 200 ] && ! grep -qa 'name="IRISPassword"' "$scratch/viewer.html" && [ -z "$missing" ]; then pass "dashboards: sam opens the viewer with the named dashboard (200, no sign-in form, the seven widget titles)"; else
    fail "dashboards: the viewer answered $code for $viewer${missing:+, without the widget titles: $missing}"
  fi
  denied=""
  for path in "/csp/sc/_DeepSee.UI.Analyzer.zen?CUBE=OcuDocketInventory.cube" /csp/sc/_DeepSee.UI.Architect.zen /csp/sc/EnsPortal.ProductionConfig.zen \
    /csp/sys/sec/_CSP.UI.Portal.Users.zen /csp/sys/sec/_CSP.UI.Portal.Roles.zen; do
    code=$(curl -s -o /dev/null -m 30 -w '%{http_code}' -b "$jar" -c "$jar" "$base$path")
    [ "$code" = 403 ] || denied="$denied $path=$code"
  done
  if [ -z "$denied" ]; then pass "dashboards: the Analyzer, the Architect, the production configuration and the system pages answer 403"; else fail "dashboards: not refused:$denied"; fi
  # The sign-out ends the page session and its license unit.
  curl -s -o /dev/null -m 30 -b "$jar" -c "$jar" "$base$page?IRISLogout=end"
fi

echo "dashboards_fails=$fails"
[ "$fails" -eq 0 ]
