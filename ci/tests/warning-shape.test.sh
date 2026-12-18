#!/usr/bin/env bash
# Tier 1, hermetic: who builds the warning part of the humidity contract, from the source files. Pins that, in the tracked and
# untracked files of src/ and python/ outside src/OcuDocket/Test/,
#   (a) only src/OcuDocket/Flow/Shape.cls holds "assumption", "softGoods" or "asksFirst" (in double or single quotes) or assigns
#       one as a property (.softGoods =), the keys of the contract's Warning and of its Option and Job that no other class builds
#       (AD-28: one shape class);
#   (b) src/OcuDocket/Flow/Shape.cls exists and holds all three;
#   (c) Shape.cls writes nothing: it names neither the data API (DataApi) nor the candidate writer, calls no %Save, and holds no
#       INSERT, UPDATE or DELETE.
# Then one mutant for each rule, on a temporary copy, goes red with the named pin. Needs bash, git and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-warning-shape.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

cat > "$tmp/pins.py" <<'PY'
import os
import re
import sys

folder = sys.argv[1]
SHAPE = "src/OcuDocket/Flow/Shape.cls"
TESTS = "src/OcuDocket/Test/"
KEYS = re.compile(r"([\"'])(?:assumption|softGoods|asksFirst)\1|\.(?:assumption|softGoods|asksFirst)\s*=[^=]")
WRITES = re.compile(r"\bDataApi\b|\bCandidateWriter\b|%Save\(|\b(?:INSERT|UPDATE|DELETE)\b", re.IGNORECASE)
problems = []
for top in ("src", "python"):
    for folder_path, dirs, names in os.walk(os.path.join(folder, top)):
        dirs[:] = [d for d in dirs if d != "__pycache__"]
        for name in sorted(names):
            path = os.path.join(folder_path, name)
            relative = os.path.relpath(path, folder).replace(os.sep, "/")
            if relative.startswith(TESTS):
                continue
            with open(path, encoding="utf-8", errors="replace") as handle:
                text = handle.read()
            if relative != SHAPE and KEYS.search(text):
                problems.append("FAIL only Shape.cls holds the assumption, softGoods or asksFirst key: %s" % relative)
            if relative == SHAPE and WRITES.search(text):
                problems.append("FAIL Shape.cls writes: %s" % relative)
shape = os.path.join(folder, SHAPE)
if not os.path.isfile(shape):
    problems.append("FAIL the class exists: %s" % SHAPE)
else:
    with open(shape, encoding="utf-8", errors="replace") as handle:
        text = handle.read()
    for key in ("assumption", "softGoods", "asksFirst"):
        if '"%s"' % key not in text:
            problems.append("FAIL Shape.cls holds the %s key: %s" % (key, SHAPE))
print("\n".join(problems))
sys.exit(1 if problems else 0)
PY

base=$tmp/base
mkdir -p "$base"
(cd "$root" && git ls-files --cached --others --exclude-standard -z -- src python | while IFS= read -r -d '' file; do [ -e "$file" ] && printf '%s\0' "$file"; done | tar -c --null -T - -f -) | tar -x -C "$base"

out=$(python3 -I "$tmp/pins.py" "$base" 2>&1)
if [ $? -eq 0 ]; then pass "the warning is built only where the rules say, in the repository"; else fail "the repository: $out"; fi

# mutant <name> <pin text> <relative file> <line to append>: the pin must go red.
mutant() {
  local copy="$tmp/mutant"
  mkdir -p "$copy"
  cp -R "$base/." "$copy/"
  printf '%s\n' "$4" >> "$copy/$3"
  local result
  result=$(python3 -I "$tmp/pins.py" "$copy" 2>&1)
  if [ $? -ne 0 ] && printf '%s\n' "$result" | grep -qF "$2"; then pass "mutant: $1"; else fail "mutant: $1 did not go red with: $2"; fi
  rm -rf "$copy"
}

# drop_shape <name> <pin text>: the pin must go red when Shape.cls is not there.
drop_shape() {
  local copy="$tmp/mutant"
  mkdir -p "$copy"
  cp -R "$base/." "$copy/"
  rm -f "$copy/src/OcuDocket/Flow/Shape.cls"
  local result
  result=$(python3 -I "$tmp/pins.py" "$copy" 2>&1)
  if [ $? -ne 0 ] && printf '%s\n' "$result" | grep -qF "$2"; then pass "mutant: $1"; else fail "mutant: $1 did not go red with: $2"; fi
  rm -rf "$copy"
}

mutant "another class builds the assumption" "only Shape.cls holds the assumption, softGoods or asksFirst key: src/OcuDocket/Api/Humidity.cls" src/OcuDocket/Api/Humidity.cls '// Do warning.%Set("assumption", text)'
mutant "another class builds the soft goods block" "only Shape.cls holds the assumption, softGoods or asksFirst key: src/OcuDocket/Flow/Reconcile.cls" src/OcuDocket/Flow/Reconcile.cls '// Do warning.%Set("softGoods", block)'
mutant "another class sets the soft goods block as a property" "only Shape.cls holds the assumption, softGoods or asksFirst key: src/OcuDocket/Flow/Reconcile.cls" src/OcuDocket/Flow/Reconcile.cls '    Set warning.softGoods = block'
mutant "another class builds the asksFirst key" "only Shape.cls holds the assumption, softGoods or asksFirst key: src/OcuDocket/Api/Humidity.cls" src/OcuDocket/Api/Humidity.cls '// Do option.%Set("asksFirst", 1, "boolean")'
mutant "a Python module sets asksFirst as a property" "only Shape.cls holds the assumption, softGoods or asksFirst key: python/ocudocket/candidates.py" python/ocudocket/candidates.py "option.asksFirst = True"
mutant "a Python module builds the assumption with single quotes" "only Shape.cls holds the assumption, softGoods or asksFirst key: python/ocudocket/candidates.py" python/ocudocket/candidates.py "warning['assumption'] = text"
drop_shape "the shape class is gone" "the class exists: src/OcuDocket/Flow/Shape.cls"
# rename_key <name> <pin text> <key>: the pin must go red when Shape.cls no longer holds the quoted key.
rename_key() {
  local copy="$tmp/mutant"
  mkdir -p "$copy"
  cp -R "$base/." "$copy/"
  sed "s/\"$3\"/\"x$3\"/" "$base/src/OcuDocket/Flow/Shape.cls" > "$copy/src/OcuDocket/Flow/Shape.cls"
  local result
  result=$(python3 -I "$tmp/pins.py" "$copy" 2>&1)
  if [ $? -ne 0 ] && printf '%s\n' "$result" | grep -qF "$2"; then pass "mutant: $1"; else fail "mutant: $1 did not go red with: $2"; fi
  rm -rf "$copy"
}

rename_key "the shape no longer holds the assumption key" "Shape.cls holds the assumption key" assumption
rename_key "the shape no longer holds the softGoods key" "Shape.cls holds the softGoods key" softGoods
rename_key "the shape no longer holds the asksFirst key" "Shape.cls holds the asksFirst key" asksFirst
mutant "the shape calls the data API" "Shape.cls writes: src/OcuDocket/Flow/Shape.cls" src/OcuDocket/Flow/Shape.cls '// Do ##class(OcuDocket.Product.DataApi).Update(path, uid, values)'
mutant "the shape updates a table" "Shape.cls writes: src/OcuDocket/Flow/Shape.cls" src/OcuDocket/Flow/Shape.cls '// UPDATE SC_Data.OcuHumidPeriod SET state = ?'
mutant "the shape calls the data API by name" "Shape.cls writes: src/OcuDocket/Flow/Shape.cls" src/OcuDocket/Flow/Shape.cls '    Set sc = $ClassMethod("OcuDocket.Product.DataApi", "Create", path, values, .reply)'
mutant "the shape calls the candidate writer" "Shape.cls writes: src/OcuDocket/Flow/Shape.cls" src/OcuDocket/Flow/Shape.cls '    Do ##class(OcuDocket.Flow.CandidateWriter).RecordFailed(objectName, uid, "product")'

if [ "$fails" -eq 0 ]; then echo "warning_shape_static_fails=0"; exit 0; fi
echo "warning_shape_static_fails=$fails"
exit 1
