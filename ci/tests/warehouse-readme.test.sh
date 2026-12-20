#!/usr/bin/env bash
# Tier 1, hermetic: the README part of the warehouse KPIs (docs/details/58-warehouse-kpis.md, Stories 8.1 and 8.4, U-41) against
# expected/ and the warehouse catalog (src/OcuDocket/Text/Warehouse.cls), through ci/readme.py on a temporary copy of the repository's
# files whose release/steps has step 1 on (the shipped line has it off, and readme.py then skips every step-1-engine marker) and whose
# docs/details/ holds this part alone, so the totals are the part's own. Pins that the copy passes with every figure marker and every
# definition marker of the part compared and none skipped, that the part states each figure of the five KPIs behind its marker (the
# eight baskets of the revenue included, and the other reading of late sales orders behind sales.late-orders.on-or-before), each of
# the 15 definition terms of the five KPIs and the dashboard's name behind their markers, that it says that expired stock is not in the
# share and is shown separately and, behind their markers, the expired units and the share counting both, that it says "the KPIs of
# the contest's tasks", names "Warehouse dashboard" under "The four tasks", says that the IRIS BI dashboard, named behind its
# marker, charts the counts and amounts behind these figures (the approved sentence, word for word), says how the dashboards open
# (in a new tab, signed in with the account you use, with no second sign-in), holds no fenced block and never says "every KPI", and that each change below
# fails the check on its own: a changed share, a changed share with expired stock, a changed expired figure, a changed late,
# overdue, revenue or basket figure, a changed figure of the other reading of late sales orders (each the figure behind its marker
# with its last digit changed, so no reference figure is written here), a changed definition term, a changed late definition term,
# a figure whose marker is gone (its number is then an unmarked reference figure) and the other reading's marker gone. Starts
# nothing. Needs bash and python3. A setup command that fails is a FAIL.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-warehouse-readme.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

part=docs/details/58-warehouse-kpis.md
marker=supplied/2026-12-11/step-1-engine
if [ ! -f "$root/$part" ]; then
  echo "FAIL the README part $part is missing"
  echo "warehouse_readme_fails=1"
  exit 1
fi

# fresh <name>: a copy of the files that readme.py reads, with step 1 on and this part alone under docs/details/, in $tmp/<name>.
fresh() {
  mkdir -p "$tmp/$1/docs/details" || return 1
  (cd "$root" && cp -R expected python release src ci "$tmp/$1"/ && cp "$part" "$tmp/$1/docs/details/") || return 1
  printf '0\n1\n' > "$tmp/$1/release/steps"
}

# check <name>: readme.py on the copy; the output goes to $out and the exit status is returned.
check() {
  out=$(python3 -I "$root/ci/readme.py" check "$tmp/$1" 2>&1)
}

# change <name> <from> <to>: the text of the part in the copy with the first <from> replaced by <to>; fails when <from> is not there.
change() {
  python3 -I - "$tmp/$1/$part" "$2" "$3" <<'PY'
import sys

path, old, new = sys.argv[1:4]
text = open(path, encoding="utf-8").read()
if old not in text:
    sys.exit(1)
open(path, "w", encoding="utf-8").write(text.replace(old, new, 1))
PY
}

# bump <name> <figure>: the number right behind the figure's expected marker in the copy's part, with its last digit changed;
# fails when the marker or a number behind it is not there.
bump() {
  python3 -I - "$tmp/$1/$part" "<!-- expected: $marker/$2 -->" <<'PY'
import re
import sys

path, marker = sys.argv[1:3]
text = open(path, encoding="utf-8").read()
at = text.find(marker)
found = re.match(r"\$?([0-9][0-9,.]*[0-9]|[0-9])", text[at + len(marker):]) if at >= 0 else None
if found is None:
    sys.exit(1)
number = found.group(1)
changed = number[:-1] + str((int(number[-1]) + 1) % 10)
start = at + len(marker) + found.start(1)
open(path, "w", encoding="utf-8").write(text[:start] + changed + text[start + len(number):])
PY
}

text=$(cat "$root/$part")
figures=$(printf '%s\n' "$text" | grep -o '<!-- expected: ' | wc -l | tr -d ' ')
definitions=$(printf '%s\n' "$text" | grep -o '<!-- definition: ' | wc -l | tr -d ' ')

fresh base || { echo "FAIL the copy could not be made"; echo "warehouse_readme_fails=1"; exit 1; }
check base
rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q "^PASS readme: $figures figures and $definitions definitions match expected/ and the catalogs (0 skipped"; then
  pass "with step 1 on, the part's $figures figure markers and $definitions definition markers match and none is skipped"
else
  fail "the copy with step 1 on: rc $rc: $out"
fi
if printf '%s\n' "$out" | grep -q '^FAIL\|^SKIP'; then fail "a FAIL or SKIP line for the part: $(printf '%s\n' "$out" | grep '^FAIL\|^SKIP' | head -n 2)"; else pass "no FAIL and no SKIP line"; fi

for figure in stock.expiring.21.share stock.expiring.21.units stock.on-hand.units stock.expiring.21.share-with-expired stock.expired.lots stock.expired.units sales.late-orders sales.late-orders.on-or-before shipments.overdue.shipments sales.revenue.ordered; do
  case "$text" in *"<!-- expected: $marker/$figure -->"*) pass "the part states $figure behind its marker" ;; *) fail "the part has no marker for $figure" ;; esac
done
for basket in 1 2 3 4 5 6 7 8; do
  case "$text" in *"<!-- expected: $marker/sales.revenue.ordered.prod00$basket -->"*) pass "the part states the basket prod00$basket behind its marker" ;; *) fail "the part has no marker for the basket prod00$basket" ;; esac
done
terms=0
for kpi in expiring expired late overdue revenue; do
  for term in counted against left-out; do
    key=warehouse.$kpi.$term
    case "$text" in *"<!-- definition: step-1-engine $key -->"*) terms=$((terms + 1)) ;; *) fail "the part has no definition marker for $key" ;; esac
  done
done
if [ "$terms" -eq 15 ]; then pass "the part states the 15 definition terms of the five KPIs behind their markers"; else fail "the part states $terms of the 15 definition terms behind their markers"; fi
case "$text" in *"<!-- definition: step-1-engine calls.dashboard.name -->"*) pass "the part states the dashboard's name behind its marker" ;; *) fail "the part has no marker for the dashboard's name" ;; esac
case "$text" in *'The IRIS BI dashboard "<!-- definition: step-1-engine calls.dashboard.name -->OcuDocket KPIs<!-- /definition -->" charts the counts and amounts behind these figures.'*) pass "the part says that the IRIS BI dashboard charts the counts and amounts behind these figures" ;; *) fail "the part does not say, word for word, that the IRIS BI dashboard charts the counts and amounts behind these figures" ;; esac
case "$text" in *"the KPIs of the contest's tasks"*) pass "the part says \"the KPIs of the contest's tasks\"" ;; *) fail "the part does not say \"the KPIs of the contest's tasks\"" ;; esac
case "$text" in *'"Warehouse dashboard" under "The four tasks"'*) pass "the part names \"Warehouse dashboard\" under \"The four tasks\"" ;; *) fail "the part does not name \"Warehouse dashboard\" under \"The four tasks\"" ;; esac
case "$text" in *'open it in a new tab, signed in with the account you use, with no second sign-in.'*) pass "the part says how the dashboards open: in a new tab, with the same account and no second sign-in" ;; *) fail "the part does not say how the dashboards open (a new tab, the same account, no second sign-in)" ;; esac
case "$text" in *"| Basket | Ordered |"*) pass "the part has the basket table" ;; *) fail "the part has no basket table" ;; esac
case "$text" in *"requested ship date is the as-of date, gives <!-- expected: $marker/sales.late-orders.on-or-before -->"*) pass "the part gives the other reading of late sales orders behind its marker" ;; *) fail "the part does not give the other reading of late sales orders behind its marker" ;; esac
case "$text" in *"Expired stock is not in this share. It is shown separately"*) pass "the part says that expired stock is not in the share and is shown separately" ;; *) fail "the part does not say that expired stock is not in the share and is shown separately" ;; esac
case "$text" in *"Counting both, with the <!-- expected: $marker/stock.expired.units -->"*"expired units, the share is <!-- expected: $marker/stock.expiring.21.share-with-expired -->"*) pass "the part says, behind their markers, the expired units and the share counting both" ;; *) fail "the part does not say the expired units and the share counting both behind their markers" ;; esac
case "$text" in *'```'*) fail "the part holds a fenced block" ;; *) pass "the part holds no fenced block" ;; esac
case "$text" in *[Ee]very\ KPI*) fail "the part says every KPI" ;; *) pass "the part never says every KPI" ;; esac

# Each change fails on its own, and the check names the part.
failed() {
  local why=$1
  check "$2"
  rc=$?
  if [ "$rc" -ne 0 ] && printf '%s\n' "$out" | grep -q '^FAIL' && printf '%s\n' "$out" | grep -q '58-warehouse-kpis.md'; then
    pass "$why fails the check, naming the part"
  else
    fail "$why did not fail the check naming the part: rc $rc: $out"
  fi
}
mutant() {
  local name=$1 from=$2 to=$3 why=$4
  fresh "$name" || { fail "$why: the copy could not be made"; return; }
  if ! change "$name" "$from" "$to"; then
    fail "$why: the text to change is not in the part"
    return
  fi
  failed "$why" "$name"
}
bumped() {
  local name=$1 figure=$2 why=$3
  fresh "$name" || { fail "$why: the copy could not be made"; return; }
  if ! bump "$name" "$figure"; then
    fail "$why: no number behind the marker of $figure"
    return
  fi
  failed "$why" "$name"
}
bumped m-share stock.expiring.21.share "a changed share"
bumped m-with stock.expiring.21.share-with-expired "a changed share with expired stock"
bumped m-units stock.expired.units "a changed expired figure"
bumped m-late sales.late-orders "a changed late sales orders figure"
bumped m-overdue shipments.overdue.shipments "a changed overdue shipments figure"
bumped m-revenue sales.revenue.ordered "a changed revenue figure"
bumped m-basket sales.revenue.ordered.prod003 "a changed basket figure"
bumped m-other sales.late-orders.on-or-before "a changed figure of the other reading of late sales orders"
mutant m-term 'Lots of quantity 0.<!-- /definition -->' 'Lots with no stock.<!-- /definition -->' "a changed definition term"
mutant m-late-term 'An order whose requested ship date is the as-of date is not late.<!-- /definition -->' 'An order whose requested ship date is the as-of date is late.<!-- /definition -->' "a changed late definition term"
mutant m-marker "<!-- expected: $marker/stock.on-hand.units -->" '' "a figure whose marker is gone"
mutant m-other-marker "<!-- expected: $marker/sales.late-orders.on-or-before -->" '' "the marker of the other reading gone (its number is then an unmarked reference figure)"

echo "warehouse_readme_fails=$fails"
[ "$fails" -eq 0 ]
