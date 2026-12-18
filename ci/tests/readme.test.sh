#!/usr/bin/env bash
# Tier 1, hermetic: ci/readme.py check (the README parts against expected/ and the catalogs, AD-21) against the repository and
# against a temporary root for each mutant. The temporary root holds a test-only README part with figure and definition markers,
# a test-only catalog class (key zz.figures.carrier-rows), two test-only plug-ins (zz_figures at step 0, zz_later at step
# back-test) and their expected files, and the file of an engine owner (step-1-engine, whose step is off in the shipped line of
# release/steps). Pins that the shipped repository passes, that the test root passes with the step-off
# marker skipped, and that each change below fails the check naming the part, the marker and both values: a different figure; a
# figure, a file or a catalog key that does not exist; a different definition; a marker with no number after it; an owner that
# is no plug-in; a malformed expected file; a step-off owner whose step is switched on; and an unmarked number equal to a loaded
# figure, in a README part and in a catalog entry, and one that is a figure of another as-of folder; an engine owner (step-1-engine):
# its marker is a SKIP while step 1 is off, a match passes and a different number FAILs naming both values once `1` is in release/steps,
# and an unmarked number equal to its figure FAILs only then (DW-101); a paragraph without a figure
# before a paragraph with one, a plug-in that cannot be imported, a missing release/steps, a malformed file of another as-of
# folder, a figure marker with three parts and a definition marker with no closing marker (the first mutant also pins the part and
# its line). An unmarked number of 100 or more that differs from a loaded figure by 1 or less FAILs naming both (DW-446): 4322 beside 4321
# with step 1 on, 1233 and $1,235 beside 1234, and 100 beside 101 (the floor itself; 99 beside 100 passes: DW-806); with the engine owner's step off, or 2 away, it passes. The test root also holds the repository's humidity part (docs/details/53-humidity.md) and its catalog: while step 1 is
# off its three definitions are skipped, with `1` in release/steps they are compared with the catalog (the count of definitions
# rises by 3) and a changed word in one of them fails naming its marker. Its task 3 part holds markers of the area owner humidity
# (DW-267, the area's expected file humidity.json, copied into the test root): skipped while step 1 is off, matched with `1` in
# release/steps (the count of figures rises by 2), a changed number fails naming both values, an unknown area owner (zz-area) still
# fails as no plug-in, and an unmarked 3-digit number equal to a figure of humidity.json fails only with step 1 on. The shipped task 1 part (docs/details/51-on-time.md) is
# read against the repository's expected/ files and catalogs with
# step 1 on: all 18 figures and 3 definitions match, and a changed figure or a changed definition word each FAIL naming the marker.
# It accepts a stated number with a dollar sign, a comma and a percent sign, a marker inside a fenced block, a definition
# of a step-off owner, the number behind a step-off marker that equals a loaded figure, and a file such as .gitkeep beside the as-of
# folders, an unmarked number under 100 beside a figure of 3 significant digits (Python 3.12 beside 2.19), a stated figure within 1 of
# another figure, and the repository's whole README with every step of ci/steps.py on (no skipped marker, no FAIL); a bad command
# line is a usage error. A figure that is stated behind its marker is accepted. Starts nothing. Needs
# bash and python3. A setup command that fails is a FAIL.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-readme.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

out=$(cd "$root" && python3 -I ci/readme.py check 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^PASS' && ! echo "$out" | grep -q '^FAIL'; then pass "the repository passes"; else fail "the repository: rc $rc: $out"; fi

base=$tmp/base
mkdir -p "$base/ci" "$base/python" "$base/docs/readme" "$base/docs/details" "$base/release" "$base/expected/supplied/2026-12-11" "$base/src/OcuDocket/Text"
cp "$root/ci/readme.py" "$root/ci/catalogs.py" "$root/ci/steps.py" "$root/ci/layers.py" "$base/ci/"
cp -R "$root/python/ocudocket" "$root/python/ocudocket_io" "$base/python/"
printf '0\n' > "$base/release/steps"
printf 'STEP = "0"\nKIND = "zz-figures"\n\n\ndef detect(tables, context, readings):\n    return []\n' > "$base/python/ocudocket/kinds/zz_figures.py"
printf 'STEP = "back-test"\nKIND = "zz-later"\n\n\ndef detect(tables, context, readings):\n    return []\n' > "$base/python/ocudocket/kinds/zz_later.py"
printf '{"figures": {"carrier-rows": 1234, "minimum-days": "21", "as-of": "2026-12-11"}}\n' > "$base/expected/supplied/2026-12-11/zz-figures.json"
printf '{"figures": {"total": 5000}}\n' > "$base/expected/supplied/2026-12-11/zz-later.json"
printf '{"figures": {"stock.on-hand.units": 4321}}\n' > "$base/expected/supplied/2026-12-11/step-1-engine.json"
cat > "$base/src/OcuDocket/Text/ZzFigures.cls" <<'CLS'
Class OcuDocket.Text.ZzFigures Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "zz";

Parameter Step = "0";

XData Entries [ MimeType = application/json ]
{
    {
        "zz.figures.carrier-rows": "A carrier row is one carrier of the dataset.",
        "zz.figures.minimum-days": "The minimum is the days of cover a shipment needs."
    }
}

}
CLS
cp "$root/expected/supplied/2026-12-11/humidity.json" "$base/expected/supplied/2026-12-11/humidity.json"
cp "$root/docs/details/53-humidity.md" "$base/docs/details/53-humidity.md"
cp "$root/src/OcuDocket/Text/Humidity.cls" "$base/src/OcuDocket/Text/Humidity.cls"
cat > "$base/docs/readme/50-zz.md" <<'MD'
## A test-only part

The dataset holds <!-- expected: supplied/2026-12-11/zz-figures/carrier-rows -->1,234 carriers, and the minimum is <!-- expected: supplied/2026-12-11/zz-figures/minimum-days -->21 days.
Version 2026.1-1.7.3 of the image and the date 2026-12-11 are not figures, and neither is 1234-ish.

<!-- definition: zz-figures zz.figures.carrier-rows -->A carrier row
is one carrier of the dataset.<!-- /definition -->

The later plug-in holds <!-- expected: supplied/2026-12-11/zz-later/total -->999 rows, which is skipped while its step is off.

The engine counts <!-- expected: supplied/2026-12-11/step-1-engine/stock.on-hand.units -->4,321 units, which is skipped while step 1 is off.

```sh
echo 1234
```
MD

# run <tree>: sets out and rc.
run() {
  out=$(cd "$1" && python3 -I ci/readme.py check 2>&1)
  rc=$?
}

run "$base"
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^PASS readme: 2 figures and 1 definitions match' && echo "$out" | grep -q '^SKIP .*zz-later' && echo "$out" | grep -q '^SKIP .*step-1-engine.*the step 1 of step-1-engine is off'; then pass "the test root passes: 2 figures and 1 definition match, the step-off markers (a plug-in and an engine owner) are skipped"; else fail "the test root: rc $rc: $out"; fi

if echo "$out" | grep -q '^SKIP .*supplied/2026-12-11/humidity/humid-period.hours.*the step 1 of humidity is off'; then pass "with step 1 off the area owner humidity's marker is skipped"; else fail "the humidity marker is not skipped with step 1 off: $out"; fi

# replace <file> <old> <new>: the exact text, once; fails when it is not there.
replace() {
  python3 -I -c '
import sys
path, old, new = sys.argv[1:4]
text = open(path, encoding="utf-8").read()
if text.count(old) != 1:
    sys.exit(1)
open(path, "w", encoding="utf-8").write(text.replace(old, new))
' "$@"
}

n=0
# mutant <name> <text the FAIL line must hold> <command run in the copy>
mutant() {
  local name=$1 want=$2 dir
  shift 2
  n=$((n + 1))
  dir=$tmp/mutant-$n
  cp -R "$base" "$dir"
  if ! (cd "$dir" && eval "$@") >/dev/null 2>&1; then
    fail "$name: the setup command failed"
    rm -rf "$dir"
    return
  fi
  run "$dir"
  if [ "$rc" -eq 1 ] && echo "$out" | grep '^FAIL' | grep -qF -- "$want"; then pass "$name: FAIL naming '$want'"; else fail "$name: rc $rc, wanted a FAIL line with '$want': $out"; fi
  rm -rf "$dir"
}

part=docs/readme/50-zz.md
mutant "a different figure" "docs/readme/50-zz.md:3: <!-- expected: supplied/2026-12-11/zz-figures/carrier-rows --> states 1,235, and expected/supplied/2026-12-11/zz-figures.json says 1234" "replace $part '>1,234 carriers' '>1,235 carriers'"
mutant "a different decimal in a string figure" "<!-- expected: supplied/2026-12-11/zz-figures/minimum-days --> states 22, and expected/supplied/2026-12-11/zz-figures.json says 21" "replace $part '>21 days' '>22 days'"
mutant "a figure that does not exist" "has no figure no-such-figure" "replace $part 'zz-figures/minimum-days' 'zz-figures/no-such-figure'"
mutant "an owner without a file" "expected/supplied/2026-12-11/zz-nothing.json does not exist" "replace $part 'zz-figures/minimum-days' 'zz-nothing/minimum-days'; printf 'STEP = \"0\"\nKIND = \"zz-nothing\"\n\n\ndef detect(tables, context, readings):\n    return []\n' > python/ocudocket/kinds/zz_nothing.py"
mutant "an owner that is no plug-in" "names the owner zz-nobody, which is no plug-in" "replace $part 'zz-figures/minimum-days' 'zz-nobody/minimum-days'"
mutant "a definition that differs" "the catalog (src/OcuDocket/Text/ZzFigures.cls) says 'A carrier row is one carrier of the dataset.'" "replace $part 'is one carrier of the dataset.<' 'is one carrier of the file.<'"
mutant "a definition key that no catalog holds" "names a key that no catalog holds" "replace $part 'zz-figures zz.figures.carrier-rows' 'zz-figures zz.figures.no-such'"
mutant "a marker with no number after it" "has no figure after it" "replace $part '>21 days.' '>days.'"
mutant "a malformed expected file (a float)" "expected/supplied/2026-12-11/zz-figures.json is not valid JSON" "printf '{\"figures\": {\"carrier-rows\": 1234.5}}\n' > expected/supplied/2026-12-11/zz-figures.json"
mutant "an expected file with an unknown top-level key" "holds no key but \"figures\"" "printf '{\"figures\": {\"carrier-rows\": 1234}, \"notes\": \"x\"}\n' > expected/supplied/2026-12-11/zz-figures.json"
mutant "a step-off owner whose step is switched on" "<!-- expected: supplied/2026-12-11/zz-later/total --> states 999, and expected/supplied/2026-12-11/zz-later.json says 5000" "printf '0\nback-test\n' > release/steps"
mutant "an engine owner whose step is switched on and a different number" "<!-- expected: supplied/2026-12-11/step-1-engine/stock.on-hand.units --> states 4,322, and expected/supplied/2026-12-11/step-1-engine.json says 4321" "printf '0\n1\n' > release/steps; replace $part '>4,321 units' '>4,322 units'"
mutant "an unmarked number equal to a figure of an engine owner whose step is on" "the number 4321 equals a reference figure and has no expected marker" "printf '0\n1\n' > release/steps; printf '\nThere are 4321 units.\n' >> $part"
mutant "an unmarked number within 1 of a figure of an engine owner whose step is on (DW-446)" "docs/readme/50-zz.md:17: the number 4322 is within 1 of the reference figure 4321 and has no expected marker" "printf '0\n1\n' > release/steps; printf '\nThere are 4322 units.\n' >> $part"
mutant "an unmarked number one below a loaded figure of a plug-in at step 0" "the number 1233 is within 1 of the reference figure 1234 and has no expected marker" "printf '\nThere are 1233 carriers.\n' >> $part"
mutant "an unmarked number with a comma and a dollar sign within 1 of a loaded figure" "the number \$1,235 is within 1 of the reference figure 1234 and has no expected marker" "printf '\nIt costs \$1,235.\n' >> $part"
mutant "an unmarked number equal to a loaded figure in a README part" "the number 1234 equals a reference figure and has no expected marker" "printf '\nThere are 1234 carriers.\n' >> $part"
mutant "an unmarked number with a comma and a dollar sign" "the number \$1,234 equals a reference figure and has no expected marker" "printf '\nIt costs \$1,234.\n' >> $part"
mutant "an unmarked number equal to a loaded figure in a catalog entry" "the entry zz.figures.carrier-rows holds the number 1,234, which equals a reference figure" "replace src/OcuDocket/Text/ZzFigures.cls 'one carrier of the dataset.' 'one of 1,234 carriers.'"
mutant "a catalog that cannot be read" "the catalogs cannot be read" "replace src/OcuDocket/Text/ZzFigures.cls 'XData Entries [ MimeType = application/json ]' 'XData Other [ MimeType = application/json ]'"

mutant "a marker with no number in its paragraph, and a number in the next paragraph" "has no figure after it" "printf '\n<!-- expected: supplied/2026-12-11/zz-figures/carrier-rows -->carriers.\n\nThere are 9999 rows.\n' >> $part"
mutant "a plug-in that cannot be imported" "the plug-ins cannot be listed" "printf 'STEP = \"0\"\nKIND = (\n' > python/ocudocket/kinds/zz_figures.py"
mutant "no release/steps" "the plug-ins cannot be listed" "mv release/steps release/steps.off"
mutant "a malformed file in another as-of folder of a loaded plug-in" "expected/supplied/2026-12-14/zz-figures.json is not valid JSON" "mkdir -p expected/supplied/2026-12-14 && printf 'nope\n' > expected/supplied/2026-12-14/zz-figures.json"
mutant "an unmarked number equal to a figure of another as-of folder" "the number 7777 equals a reference figure and has no expected marker" "mkdir -p expected/supplied/2026-12-14 && printf '{\"figures\": {\"carrier-rows\": 7777}}\n' > expected/supplied/2026-12-14/zz-figures.json && printf '\nThere are 7777 carriers.\n' >> $part"
mutant "a figure marker with three parts" "<!-- expected: supplied/zz-figures/minimum-days --> is not a marker the check reads" "replace $part 'supplied/2026-12-11/zz-figures/minimum-days' 'supplied/zz-figures/minimum-days'"
mutant "a definition marker with no closing marker" "<!-- definition: zz-figures zz.figures.carrier-rows --> is not a marker the check reads" "replace $part 'dataset.<!-- /definition -->' 'dataset.'"

# What the check accepts.
accept() {
  local name=$1 dir
  shift
  n=$((n + 1))
  dir=$tmp/accept-$n
  cp -R "$base" "$dir"
  if ! (cd "$dir" && eval "$@") >/dev/null 2>&1; then
    fail "$name: the setup command failed"
    rm -rf "$dir"
    return
  fi
  run "$dir"
  if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q '^FAIL'; then pass "$name: passes"; else fail "$name: rc $rc: $out"; fi
  rm -rf "$dir"
}
accept "an engine owner whose step is switched on and a matching marker" "printf '0\n1\n' > release/steps"
mutant "a changed number in a marker of the area owner humidity" "<!-- expected: supplied/2026-12-11/humidity/humid-period.hours --> states 13, and expected/supplied/2026-12-11/humidity.json says 12" "printf '0\n1\n' > release/steps; replace docs/details/53-humidity.md '>12 hours.' '>13 hours.'"
mutant "an unknown area owner" "names the owner zz-area, which is no plug-in" "printf '0\n1\n' > release/steps; replace docs/details/53-humidity.md 'supplied/2026-12-11/humidity/humid-period.hours' 'supplied/2026-12-11/zz-area/humid-period.hours'"
mutant "an unmarked 3-digit number equal to a figure of humidity.json, with step 1 on" "the number 100 equals a reference figure and has no expected marker" "printf '0\n1\n' > release/steps; printf '\nThe highest is 100 percent.\n' >> $part"
accept "an unmarked 3-digit number equal to a figure of humidity.json, with step 1 off" "printf '\nThe highest is 100 percent.\n' >> $part"
mutant "a changed word in the humidity definition against" "<!-- definition: storm-warning humidity.kpi.against --> states" "printf '0\n1\n' > release/steps; replace docs/details/53-humidity.md '3 hours old or more' '3 hours old or less'"
mutant "a changed word in the humidity definition counted" "<!-- definition: storm-warning humidity.kpi.counted --> states" "printf '0\n1\n' > release/steps; replace docs/details/53-humidity.md 'the same two figures of the recorded sample' 'the same two figures of the live sample'"
mutant "a changed word in the humidity definition left out" "<!-- definition: storm-warning humidity.kpi.left-out --> states" "printf '0\n1\n' > release/steps; replace docs/details/53-humidity.md 'outdoor air' 'indoor air'"
accept "an unmarked number equal to a figure of an engine owner whose step is off" "printf '\nThere are 4321 units.\n' >> $part"
accept "a number of fewer than three digits equal to a figure" "printf '\nThere are 21 days.\n' >> $part"
accept "an unmarked number 2 from a loaded figure" "printf '\nThere are 1236 carriers.\n' >> $part"
accept "an unmarked number within 1 of a figure of an engine owner whose step is off" "printf '\nThere are 4322 units.\n' >> $part"
accept "an unmarked number under 100 within 1 of a figure of 3 significant digits (the Python version 3.12 beside 2.19)" "printf '{\"figures\": {\"carrier-rows\": 1234, \"minimum-days\": \"21\", \"as-of\": \"2026-12-11\", \"ratio\": \"2.19\"}}\n' > expected/supplied/2026-12-11/zz-figures.json && printf '\nThe rules run on Python 3.12.\n' >> $part"
mutant "an unmarked 100 beside a figure of 101: the floor of 100 itself is checked (DW-806)" "docs/readme/50-zz.md:17: the number 100 is within 1 of the reference figure 101 and has no expected marker" "printf '{\"figures\": {\"carrier-rows\": 1234, \"minimum-days\": \"21\", \"as-of\": \"2026-12-11\", \"edge\": 101}}\n' > expected/supplied/2026-12-11/zz-figures.json && printf '\nThere are 100 rows.\n' >> $part"
accept "an unmarked 99 beside a figure of 100: one below the floor of 100 is not checked (DW-806)" "printf '{\"figures\": {\"carrier-rows\": 1234, \"minimum-days\": \"21\", \"as-of\": \"2026-12-11\", \"edge\": 100}}\n' > expected/supplied/2026-12-11/zz-figures.json && printf '\nThere are 99 rows.\n' >> $part"
accept "a stated figure within 1 of another figure" "printf '{\"figures\": {\"carrier-rows\": 1234, \"minimum-days\": \"21\", \"as-of\": \"2026-12-11\", \"other\": 1235}}\n' > expected/supplied/2026-12-11/zz-figures.json && printf '\nThe other is <!-- expected: supplied/2026-12-11/zz-figures/other -->1235 rows.\n' >> $part"
accept "a number that is part of a date, a version or a range" "printf '\nSee 1234-5678, v1234.5 and 12/1234 and abc1234.\n' >> $part"
accept "a figure of a plug-in whose step is off, stated in prose" "printf '\nThe later total is 5000.\n' >> $part"
accept "the same figure in a fenced block" "printf '\n\`\`\`\n1234\n\`\`\`\n' >> $part"
accept "a marker inside a fenced block is not read" "printf '\n\`\`\`\n<!-- expected: supplied/2026-12-11/zz-nobody/x -->1\n\`\`\`\n' >> $part"
accept "a definition marker of a step-off owner, naming no key, is skipped" "printf '\n<!-- definition: zz-later zz.no.key -->x<!-- /definition -->\n' >> $part"
accept "the number behind a step-off marker that equals a loaded figure is stated, not unmarked" "printf '\nThe later plug-in also counts <!-- expected: supplied/2026-12-11/zz-later/total -->1234 rows.\n' >> $part"
accept "a file beside the as-of folders is not an as-of date" "printf '' > expected/supplied/.gitkeep && printf 'x' > expected/supplied/.DS_Store"
accept "a stated number with a dollar sign, a comma and a percent sign" "printf '{\"figures\": {\"carrier-rows\": 1234, \"minimum-days\": \"21\", \"as-of\": \"2026-12-11\", \"price\": \"1250.5\", \"share\": \"12.5\"}}\n' > expected/supplied/2026-12-11/zz-figures.json && printf '\nIt costs <!-- expected: supplied/2026-12-11/zz-figures/price -->\$1,250.50 and the share is <!-- expected: supplied/2026-12-11/zz-figures/share -->12.50%%.\n' >> $part"

# With `1` in release/steps the three humidity definitions are compared with the catalog: three more definitions match.
dir=$tmp/humidity-on
cp -R "$base" "$dir"
printf '0\n1\n' > "$dir/release/steps"
run "$dir"
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^PASS readme: 5 figures and 4 definitions match' && ! echo "$out" | grep -q 'humidity.kpi.*SKIP\|^SKIP.*humidity.kpi'; then
  pass "with step 1 on the humidity part is compared: 5 figures (3 of the test part and 2 of task 3) and 4 definitions (1 and 3) match"
else
  fail "with step 1 on: rc $rc: $out"
fi

# The shipped task 1 part (docs/details/51-on-time.md) against the repository's expected/ files, catalogs and plug-ins with step 1
# on: all 18 figures of its six suppliers and its 3 definitions are read and match; one changed figure and one changed word of a
# definition each FAIL naming the marker.
shipped=$tmp/shipped
mkdir -p "$shipped/ci" "$shipped/python" "$shipped/docs/details" "$shipped/release" "$shipped/src/OcuDocket"
cp "$root/ci/readme.py" "$root/ci/catalogs.py" "$root/ci/steps.py" "$root/ci/layers.py" "$shipped/ci/"
cp -R "$root/python/ocudocket" "$root/python/ocudocket_io" "$shipped/python/"
cp -R "$root/expected" "$shipped/"
cp -R "$root/src/OcuDocket/Text" "$shipped/src/OcuDocket/"
cp "$root/docs/details/51-on-time.md" "$shipped/docs/details/"
printf '0\n1\n' > "$shipped/release/steps"
run "$shipped"
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^PASS readme: 18 figures and 3 definitions match' && ! echo "$out" | grep -q '^SKIP' && ! echo "$out" | grep -q '^FAIL'; then pass "the task 1 part with step 1 on: 18 figures and 3 definitions match, none skipped"; else fail "the task 1 part: rc $rc: $out"; fi
saved_base=$base
base=$shipped
part=docs/details/51-on-time.md
mutant "a changed on-time count of the task 1 part" "<!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0001.on-time --> states 288, and expected/supplied/2026-12-11/step-1-engine.json says 287" "replace $part 'sup-0001.on-time -->287' 'sup-0001.on-time -->288'"
mutant "a changed share of the task 1 part" "<!-- expected: supplied/2026-12-11/step-1-engine/on-time.sup-0006.share --> states 97.5%, and expected/supplied/2026-12-11/step-1-engine.json says 97.4" "replace $part 'sup-0006.share -->97.4%' 'sup-0006.share -->97.5%'"
mutant "a changed figure in a part of docs/details" "docs/details/51-on-time.md:" "replace $part 'sup-0001.on-time -->287' 'sup-0001.on-time -->288'"
mutant "a changed word of a definition of the task 1 part" "<!-- definition: step-1-engine ontime.kpi.counted --> states" "replace $part 'divided by the delivered count.<' 'divided by the shipped count.<'"
base=$saved_base
part=docs/readme/50-zz.md

# The whole README with every step on (DW-446): a copy of the repository's parts, expected files, catalogs, plug-ins and tools with
# release/steps listing every step of ci/steps.py reads every marker (none is skipped), matches them all and fails nothing.
steps=$(cd "$root" && python3 -I -c 'import sys; sys.path.insert(0, "ci"); import steps; print("\n".join(steps.STEPS))')
whole=$tmp/whole
mkdir -p "$whole/ci" "$whole/python" "$whole/src/OcuDocket" "$whole/release"
cp "$root/ci/readme.py" "$root/ci/catalogs.py" "$root/ci/steps.py" "$root/ci/layers.py" "$whole/ci/"
cp -R "$root/python/ocudocket" "$root/python/ocudocket_io" "$root/python/ocudocket_tools" "$whole/python/"
cp -R "$root/docs" "$root/expected" "$whole/"
cp -R "$root/src/OcuDocket/Text" "$whole/src/OcuDocket/"
printf '%s\n' "$steps" > "$whole/release/steps"
run "$whole"
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^PASS readme: [1-9][0-9]* figures and [1-9][0-9]* definitions match' && echo "$out" | grep -q ' (0 skipped, ' && ! echo "$out" | grep -q '^SKIP' && ! echo "$out" | grep -q '^FAIL'; then
  pass "the whole README with every step on: $(echo "$out" | sed -n 's/^PASS readme: //p')"
else
  fail "the whole README with every step on: rc $rc: $out"
fi
# The same copy with an unmarked number one above a figure of the engine (part 008's shortfall, read from the copy's expected file,
# which part 39 states) in part 39 fails naming both.
figure=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["figures"]["supply.part008.short"])' "$whole/expected/supplied/2026-12-11/step-2a-engine.json")
near=$((figure + 1))
printf '\nThere are %s units.\n' "$near" >> "$whole/docs/details/39-order-short-parts.md"
run "$whole"
if [ "$rc" -eq 1 ] && echo "$out" | grep '^FAIL' | grep -qF "the number $near is within 1 of the reference figure $figure and has no expected marker"; then
  pass "the whole README with every step on: an unmarked number one above part 008's shortfall FAILs naming that figure"
else
  fail "the whole README with an unmarked number one above part 008's shortfall ($near): rc $rc: $out"
fi

# The command line: anything but check, or check with two folders, is a usage error and reads nothing.
for args in "" "list" "check a b"; do
  # shellcheck disable=SC2086
  uout=$(cd "$base" && python3 -I ci/readme.py $args 2>&1)
  urc=$?
  if [ "$urc" -eq 2 ] && echo "$uout" | grep -q '^usage: ci/readme.py check'; then pass "the arguments '$args' are a usage error"; else fail "the arguments '$args': rc $urc: $uout"; fi
done

[ "$fails" -eq 0 ]
