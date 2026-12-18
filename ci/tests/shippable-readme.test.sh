#!/usr/bin/env bash
# Tier 1, hermetic: the README part of the shippable-stock KPI (docs/details/60-shippable-stock.md, Story 16.1) against expected/ and
# the shippable catalog (src/OcuDocket/Text/Shippable.cls), through ci/readme.py on a temporary copy of the repository's files
# whose release/steps has steps 1 and 2a on (the shipped line has them off; every marker of the part belongs to step-1-engine, so
# with step 1 off readme.py skips them all) and
# whose docs/details/ holds this part alone, so the totals are the part's own. Pins that the copy passes with every figure marker and
# every definition marker of the part compared and none skipped, that the part states the units and lots at 21 days and the units at
# 14 days behind their markers and the three definition terms behind theirs, that it holds no fenced block, and that each change
# below fails the check on its own: a changed definition word, a changed definition term (against), one more unit at 21 days, one
# more lot at 21 days, a changed figure at 14 days and a figure whose marker is gone (its number is then an unmarked reference
# figure). The text each change starts from, and the one it makes, are worked at run time from
# expected/supplied/2026-12-11/step-1-engine.json (each figure and the figure plus one), so that this file states no figure (AD-21).
# Starts nothing. Needs bash and python3. A setup command that fails is a FAIL.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-shippable-readme.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

part=docs/details/60-shippable-stock.md
marker=supplied/2026-12-11/step-1-engine
if [ ! -f "$root/$part" ]; then
  echo "FAIL the README part $part is missing"
  echo "shippable_readme_fails=1"
  exit 1
fi

# fresh <name>: a copy of the files that readme.py reads, with steps 1 and 2a on and this part alone under docs/details/, in $tmp/<name>.
fresh() {
  mkdir -p "$tmp/$1/docs/details" || return 1
  (cd "$root" && cp -R expected python release src ci "$tmp/$1"/ && cp "$part" "$tmp/$1/docs/details/") || return 1
  printf '0\n1\n2a\n' > "$tmp/$1/release/steps"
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

text=$(cat "$root/$part")
figures=$(printf '%s\n' "$text" | grep -o '<!-- expected: ' | wc -l | tr -d ' ')
definitions=$(printf '%s\n' "$text" | grep -o '<!-- definition: ' | wc -l | tr -d ' ')

fresh base || { echo "FAIL the copy could not be made"; echo "shippable_readme_fails=1"; exit 1; }
check base
rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q "^PASS readme: $figures figures and $definitions definitions match expected/ and the catalogs (0 skipped"; then
  pass "with steps 1 and 2a on, the part's $figures figure markers and $definitions definition markers match and none is skipped"
else
  fail "the copy with steps 1 and 2a on: rc $rc: $out"
fi
if printf '%s\n' "$out" | grep -q '^FAIL\|^SKIP'; then fail "a FAIL or SKIP line for the part: $(printf '%s\n' "$out" | grep '^FAIL\|^SKIP' | head -n 2)"; else pass "no FAIL and no SKIP line"; fi

for figure in stock.shippable.21.units stock.shippable.21.lots stock.shippable.14.units; do
  case "$text" in *"<!-- expected: $marker/$figure -->"*) pass "the part states $figure behind its marker" ;; *) fail "the part has no marker for $figure" ;; esac
done
for term in counted against left-out; do
  case "$text" in *"<!-- definition: step-1-engine shippable.kpi.$term -->"*) pass "the part states shippable.kpi.$term behind its marker" ;; *) fail "the part has no definition marker for shippable.kpi.$term" ;; esac
done
case "$text" in *'```'*) fail "the part holds a fenced block" ;; *) pass "the part holds no fenced block" ;; esac

# Each change fails on its own, and the check names the part.
mutant() {
  local name=$1 from=$2 to=$3 why=$4
  fresh "$name" || { fail "$why: the copy could not be made"; return; }
  if ! change "$name" "$from" "$to"; then
    fail "$why: the text to change is not in the part"
    return
  fi
  check "$name"
  rc=$?
  if [ "$rc" -ne 0 ] && printf '%s\n' "$out" | grep -q '^FAIL' && printf '%s\n' "$out" | grep -q '60-shippable-stock.md'; then
    pass "$why fails the check, naming the part"
  else
    fail "$why did not fail the check naming the part: rc $rc: $out"
  fi
}
stated=$(python3 -I - "$root/expected/supplied/2026-12-11/step-1-engine.json" <<'PY'
import json
import sys

figures = json.load(open(sys.argv[1], encoding="utf-8"))["figures"]
for name, word in (("stock.shippable.21.units", "units"), ("stock.shippable.21.lots", "lots"), ("stock.shippable.14.units", "units")):
    value = int(figures[name])
    print("{:,} {}".format(value, word))
    print("{:,} {}".format(value + 1, word))
PY
)
units_text=$(printf '%s\n' "$stated" | sed -n 1p)
units_more=$(printf '%s\n' "$stated" | sed -n 2p)
lots_text=$(printf '%s\n' "$stated" | sed -n 3p)
lots_more=$(printf '%s\n' "$stated" | sed -n 4p)
fourteen_text=$(printf '%s\n' "$stated" | sed -n 5p)
fourteen_more=$(printf '%s\n' "$stated" | sed -n 6p)
mutant m-word 'Expired lots, lots that expire' 'Expired lots, lots that expired' "a changed definition word"
mutant m-against 'The as-of date.<!-- /definition -->' 'Today.<!-- /definition -->' "a changed definition term"
if [ -n "$units_text" ] && [ -n "$units_more" ] && [ -n "$lots_text" ] && [ -n "$lots_more" ] && [ -n "$fourteen_text" ] && [ -n "$fourteen_more" ]; then
  mutant m-units "$units_text" "$units_more" "one more unit at 21 days"
  mutant m-lots "$lots_text" "$lots_more" "one more lot at 21 days"
  mutant m-fourteen "$fourteen_text" "$fourteen_more" "a changed figure at 14 days"
else
  fail "the figures of expected/supplied/2026-12-11/step-1-engine.json could not be read: $stated"
fi
mutant m-marker "<!-- expected: $marker/stock.shippable.14.units -->" '' "a figure whose marker is gone"

echo "shippable_readme_fails=$fails"
[ "$fails" -eq 0 ]
