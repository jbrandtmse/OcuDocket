#!/usr/bin/env bash
# Tier 2: the eighth KPI, shippable stock (Story 16.1), over HTTP as sam, on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and
# OCD_TIER_ROOT from ci/tier.sh). On an install without steps 1 and 2a it switches them on ("0 1 2a") and applies the loaded
# declarations and builds the declared cubes (OcuDocket.Test.BI.DeclaredKpis.Ready); on an install with both on it changes nothing.
# Then, signed in as sam with HTTP Basic:
#   1. GET /v1/kpis answers 200 as JSON and the body validates against the 200 response of listKpis in contract/kpis.json;
#   2. the list holds 8 ids, and OcuShippableUnits is the last (grid place 8), after the seven KPIs of step 1;
#   3. its tile is {id, name "Shippable stock", figure {text, value} with the value equal to stock.shippable.21.units of
#      expected/<dataset>/<as-of of the envelope>/step-1-engine.json (read here in Python), units "units", setting "Minimum days: 21"
#      and a definition of exactly counted, against and leftOut}, and the name, the unit word, the line and the three terms are the
#      entries of OcuDocket.Text.Shippable, read from the source by ci/catalogs.py.
# The step list is put back as it was and the definitions that Ready created are taken away, also on a failure. The script prints
# shippable_stock_fails=<n> and exits non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-shippable-stock.XXXXXX") || exit 1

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
  echo "FAIL shippable stock: the stack's step list could not be read"
  echo "shippable_stock_fails=1"
  exit 1
fi

# Whether the install has steps 1 and 2a on already: a step list that names both.
has_both=0
case " ${original#*|} " in *" 1 "*) case " ${original#*|} " in *" 2a "*) has_both=1 ;; esac ;; esac

cleanup() {
  local rc=$?
  if [ "$has_both" = 0 ]; then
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

if [ "$has_both" = 0 ]; then
  ready=$(session <<'LINES' | sed -n 's/^RES ready //p'
Set ^OcuDocket.Config("steps") = "0 1 2a"
Set sc = ##class(OcuDocket.Test.BI.DeclaredKpis).Ready()
Write !,"RES ready ",$Select(sc: "ok", 1: $SYSTEM.Status.GetErrorText(sc))
LINES
)
  if [ "$ready" = ok ]; then pass "shippable stock: steps 1 and 2a are on and the loaded declarations are applied"; else
    fail "shippable stock: the declarations were not applied: $ready"
    echo "shippable_stock_fails=$fails"
    exit 1
  fi
else
  pass "shippable stock: the install has steps 1 and 2a on already"
fi

minimum=$(session <<'LINES' | sed -n 's/^RES minimum //p'
Do ##class(OcuDocket.Core.Context).ReadSettings(.settings)
Write !,"RES minimum ",settings.%Get("minimum-days")
LINES
)
if [ "$minimum" = 21 ]; then pass "shippable stock: the install's minimum days are 21"; else fail "shippable stock: the install's minimum days are '$minimum', not 21"; fi

answer=$(curl -s -m 60 -o "$scratch/list.json" -w '%{http_code}|%{content_type}' -u sam:ocudocket "$url/v1/kpis" 2> /dev/null)
code=${answer%%|*}
ctype=${answer#*|}
if [ "$code" = 200 ]; then pass "shippable stock: GET /v1/kpis as sam answers 200"; else fail "shippable stock: GET /v1/kpis answered $code with $(head -c 200 "$scratch/list.json")"; fi
case "$ctype" in application/json*) pass "shippable stock: the answer is JSON" ;; *) fail "shippable stock: the answer's content type is $ctype" ;; esac
if out=$(python3 -I "$root/ci/contract.py" validate contract/kpis.json listKpis 200 "$scratch/list.json" "$root" 2>&1); then
  pass "shippable stock: the list validates against contract/kpis.json"
else
  fail "shippable stock: the list does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"
fi

# The text catalogs of the tree, key -> text, from the source files.
if ! python3 -I "$root/ci/catalogs.py" dump "$root" > "$scratch/catalog.json" 2> /dev/null; then : > "$scratch/catalog.json"; fi

findings=$(python3 -I - "$scratch/list.json" "$root" "$scratch/catalog.json" "$minimum" <<'PY'
import json, os, sys

def say(text):
    print(text)

try:
    body = json.load(open(sys.argv[1]))
    data = body["data"]
except (OSError, ValueError, KeyError, TypeError):
    say("the list is unreadable")
    sys.exit(0)
ids = [item["id"] for item in data]
if len(ids) != 8:
    say("the list holds %d ids, not 8: %s" % (len(ids), ids))
if not ids or ids[-1] != "OcuShippableUnits":
    say("the last id is %s, not OcuShippableUnits (grid place 8): %s" % (ids[-1:] , ids))
    sys.exit(0)
tile = data[-1]
path = os.path.join(sys.argv[2], "expected", body["dataset"], body["asOf"], "step-1-engine.json")
try:
    figures = json.load(open(path))["figures"]
except (OSError, ValueError, KeyError, TypeError):
    say("no reference file at expected/%s/%s/step-1-engine.json" % (body["dataset"], body["asOf"]))
    sys.exit(0)
try:
    catalog = json.load(open(sys.argv[3]))
except (OSError, ValueError):
    catalog = {}
units = figures["stock.shippable.21.units"]
want = {"text": "{:,}".format(int(units)), "value": str(units)}
if tile.get("figure") != want:
    say("the figure is %r and the file says %r" % (tile.get("figure"), want))
for name, got, key in (
    ("name", tile.get("name"), "shippable.kpi.name"),
    ("unit words", tile.get("units"), "shippable.kpi.units"),
):
    if got != catalog.get(key) or got is None:
        say("the %s is %r and the catalog says %r" % (name, got, catalog.get(key)))
if tile.get("name") != "Shippable stock" or tile.get("units") != "units":
    say("the name and unit words are %r and %r" % (tile.get("name"), tile.get("units")))
wanted_line = (catalog.get("shippable.kpi.line") or "").replace("{minimum-days}", sys.argv[4])
if tile.get("setting") != wanted_line or tile.get("setting") != "Minimum days: 21":
    say("the line is %r, and the catalog gives %r" % (tile.get("setting"), wanted_line))
definition = tile.get("definition") or {}
if sorted(definition) != ["against", "counted", "leftOut"]:
    say("the definition has the terms %s" % sorted(definition))
for term, key in (("counted", "shippable.kpi.counted"), ("against", "shippable.kpi.against"), ("leftOut", "shippable.kpi.left-out")):
    if definition.get(term) != catalog.get(key) or definition.get(term) is None:
        say("the %s term is %r and the catalog says %r" % (term, definition.get(term), catalog.get(key)))
if "rows" in tile:
    say("the tile has rows")
PY
) || findings="the figure checker did not finish: $findings"
if [ -z "$findings" ]; then
  pass "shippable stock: the tile is last of 8, and its figure, units, line and definition equal the reference file and the catalog"
else
  while IFS= read -r line; do fail "shippable stock: $line"; done <<< "$findings"
fi

echo "shippable_stock_fails=$fails"
[ "$fails" -eq 0 ]
