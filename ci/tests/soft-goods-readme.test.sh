#!/usr/bin/env bash
# Tier 1, hermetic: the README part of the soft goods step (docs/details/56-soft-goods.md, Story 27.2) against expected/ and the
# soft goods catalog (src/OcuDocket/Text/SoftGoods.cls), through ci/readme.py on a temporary copy of the repository's files whose
# release/steps has steps 1, 2a and soft-goods on (the shipped line has them off; every marker of the part belongs to the area
# soft-goods, which readme.py compares only while its step is on) and whose docs/details/ holds this part alone, so the totals are
# the part's own. Pins that the copy passes with every figure marker and every definition marker of the part compared and none
# skipped; that the part states the eight figures of the two dates behind their markers and the categories' affects line behind
# its definition marker; that it says the figure names no place in the warehouse and costs no option; that it holds no fenced
# block; that with the step off every marker is skipped and the check still passes; that each change below fails the check on its
# own, naming the part: the total units plus one, a category's value changed (both texts worked from expected/ at run time, so no
# figure is stated here), the total units' marker gone (its number is then an
# unmarked reference figure), a changed definition word, and the copy's own ci/readme.py with an AREAS line that lacks soft-goods;
# and that the whole docs/readme/ and docs/details/ folders pass with the step on. Starts nothing. Needs bash and python3. A setup command that
# fails is a FAIL.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-soft-goods-readme.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

part=docs/details/56-soft-goods.md
partname=56-soft-goods.md
if [ ! -f "$root/$part" ]; then
  echo "FAIL the README part $part is missing"
  echo "soft_goods_readme_fails=1"
  exit 1
fi

# fresh <name> <steps>: a copy of the files that readme.py reads, with the steps (a space-separated list) on and this part alone
# under docs/details/, in $tmp/<name>.
fresh() {
  mkdir -p "$tmp/$1/docs/details" || return 1
  (cd "$root" && cp -R expected python release src ci "$tmp/$1"/ && cp "$part" "$tmp/$1/docs/details/") || return 1
  printf '%s\n' $2 > "$tmp/$1/release/steps"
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
markers=$((figures + definitions))
on="0 1 2a soft-goods"

fresh base "$on" || { echo "FAIL the copy could not be made"; echo "soft_goods_readme_fails=1"; exit 1; }
check base
rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q "^PASS readme: $figures figures and $definitions definitions match expected/ and the catalogs (0 skipped"; then
  pass "with the step soft-goods on, the part's $figures figure markers and $definitions definition markers match and none is skipped"
else
  fail "the copy with the step on: rc $rc: $out"
fi
if printf '%s\n' "$out" | grep -q '^FAIL\|^SKIP'; then fail "a FAIL or SKIP line for the part: $(printf '%s\n' "$out" | grep '^FAIL\|^SKIP' | head -n 2)"; else pass "no FAIL and no SKIP line"; fi

if [ "$figures" -eq 8 ] && [ "$definitions" -eq 1 ]; then pass "the part holds 8 figure markers and 1 definition marker"; else fail "the part holds $figures figure markers and $definitions definition markers, not 8 and 1"; fi
for date in 2026-12-11 2026-12-14; do
  for figure in soft-goods.units soft-goods.value; do
    case "$text" in *"<!-- expected: supplied/$date/soft-goods/$figure -->"*) pass "the part states $date $figure behind its marker" ;; *) fail "the part has no marker for $date $figure" ;; esac
  done
done
for category in cookies candy; do
  for figure in units value; do
    case "$text" in *"<!-- expected: supplied/2026-12-11/soft-goods/soft-goods.$category.$figure -->"*) pass "the part states soft-goods.$category.$figure behind its marker" ;; *) fail "the part has no marker for soft-goods.$category.$figure" ;; esac
  done
done
case "$text" in *"<!-- definition: soft-goods soft-goods.categories.affects -->"*) pass "the part states soft-goods.categories.affects behind its marker" ;; *) fail "the part has no definition marker for soft-goods.categories.affects" ;; esac
case "$text" in *"names no place in the warehouse"*) pass "the part says the figure names no place in the warehouse" ;; *) fail "the part does not say the figure names no place in the warehouse" ;; esac
case "$text" in *"costs no option"*) pass "the part says the figure costs no option" ;; *) fail "the part does not say the figure costs no option" ;; esac
case "$text" in *'```'*) fail "the part holds a fenced block" ;; *) pass "the part holds no fenced block" ;; esac

# With the step off every marker of the part is skipped, and the check passes.
fresh off "0 1 2a" || { fail "the copy with the step off could not be made"; }
check off
rc=$?
skips=$(printf '%s\n' "$out" | grep -c '^SKIP')
if [ "$rc" -eq 0 ] && [ "$skips" -eq "$markers" ] && printf '%s\n' "$out" | grep -q "^PASS readme: 0 figures and 0 definitions match expected/ and the catalogs ($markers skipped"; then
  pass "with the step off, all $markers markers of the part are skipped and the check passes"
else
  fail "the copy with the step off: rc $rc, $skips of $markers markers skipped: $out"
fi

# Each change fails on its own, and the check names the part.
mutant() {
  local name=$1 from=$2 to=$3 why=$4
  fresh "$name" "$on" || { fail "$why: the copy could not be made"; return; }
  if ! change "$name" "$from" "$to"; then
    fail "$why: the text to change is not in the part"
    return
  fi
  check "$name"
  rc=$?
  if [ "$rc" -ne 0 ] && printf '%s\n' "$out" | grep -q '^FAIL' && printf '%s\n' "$out" | grep -q "$partname"; then
    pass "$why fails the check, naming the part"
  else
    fail "$why did not fail the check naming the part: rc $rc: $out"
  fi
}
# The part's text of two figures, worked at run time from expected/supplied/2026-12-11/soft-goods.json so that no figure is stated
# here (AD-21), each with its changed form: the total units ("<n> units") and one more, and Cookies' value ("$<n>.<cc>") and one
# dollar more.
stated=$(python3 -I - "$root/expected/supplied/2026-12-11/soft-goods.json" <<'PY'
import json
import sys
from decimal import Decimal

figures = json.load(open(sys.argv[1], encoding="utf-8"))["figures"]
units = int(figures["soft-goods.units"])
value = Decimal(figures["soft-goods.cookies.value"])
print("{:,} units".format(units))
print("{:,} units".format(units + 1))
print("${:,.2f}".format(value))
print("${:,.2f}".format(value + 1))
PY
)
units_text=$(printf '%s\n' "$stated" | sed -n 1p)
units_more=$(printf '%s\n' "$stated" | sed -n 2p)
value_text=$(printf '%s\n' "$stated" | sed -n 3p)
value_more=$(printf '%s\n' "$stated" | sed -n 4p)
if [ -n "$units_text" ] && [ -n "$units_more" ] && [ -n "$value_text" ] && [ -n "$value_more" ]; then
  mutant m-units "$units_text" "$units_more" "the total units plus one"
  mutant m-value "$value_text" "$value_more" "a changed value of a category"
else
  fail "the figures of expected/supplied/2026-12-11/soft-goods.json could not be read: $stated"
fi
mutant m-marker '<!-- expected: supplied/2026-12-11/soft-goods/soft-goods.units -->' '' "the total units' marker gone"
mutant m-word 'The soft goods a storm warning counts' 'The soft goods a storm warning counted' "a changed definition word"

# The copy's own readme.py with an AREAS line that lacks soft-goods: the markers name an owner that is no plug-in.
fresh m-areas "$on" || fail "an AREAS line without soft-goods: the copy could not be made"
python3 -I - "$tmp/m-areas/ci/readme.py" <<'PY'
import sys

path = sys.argv[1]
text = open(path, encoding="utf-8").read()
old = 'AREAS = {"humidity": "1", "soft-goods": "soft-goods"}'
if old not in text:
    sys.exit(1)
open(path, "w", encoding="utf-8").write(text.replace(old, 'AREAS = {"humidity": "1"}', 1))
PY
if [ $? -ne 0 ]; then
  fail "an AREAS line without soft-goods: the AREAS line of ci/readme.py is not the one the test expects"
else
  out=$(python3 -I "$tmp/m-areas/ci/readme.py" check "$tmp/m-areas" 2>&1)
  rc=$?
  if [ "$rc" -ne 0 ] && printf '%s\n' "$out" | grep -q '^FAIL' && printf '%s\n' "$out" | grep -q "$partname"; then
    pass "an AREAS line without soft-goods fails the check, naming the part"
  else
    fail "an AREAS line without soft-goods did not fail the check naming the part: rc $rc: $out"
  fi
fi

# The whole docs/readme/ and docs/details/ folders pass with the step on.
mkdir -p "$tmp/whole/docs" || fail "the whole-folder copy could not be made"
(cd "$root" && cp -R expected python release src ci "$tmp/whole"/ && cp -R docs/readme docs/details "$tmp/whole/docs/") || fail "the whole-folder copy could not be made"
printf '%s\n' $on > "$tmp/whole/release/steps"
out=$(python3 -I "$root/ci/readme.py" check "$tmp/whole" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && ! printf '%s\n' "$out" | grep -q '^FAIL'; then
  pass "the whole docs/readme/ and docs/details/ folders pass with the step on"
else
  fail "the whole docs/readme/ and docs/details/ folders with the step on: rc $rc: $out"
fi

echo "soft_goods_readme_fails=$fails"
[ "$fails" -eq 0 ]
