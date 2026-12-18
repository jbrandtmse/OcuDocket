#!/usr/bin/env bash
# Tier 1, hermetic: the scope rules of the executor's change journal (AD-11, AD-13, AR-44), from the source files. Pins that, in
# the tracked and untracked files of src/, python/, mcp/, web/src/ and contract/,
#   (a) only src/OcuDocket/Flow/Executor.cls, src/OcuDocket/Store/Journal.cls and the tests (src/OcuDocket/Test/, python/tests/)
#       name the change journal: its class or table (Store.Journal, Store_Journal, ##class(Journal)) or its globals;
#   (b) no file under contract/, src/OcuDocket/Api/, src/OcuDocket/Text/ (the catalogs), src/OcuDocket/Flow/, web/src/ or mcp/
#       names an Undo (the word undo, in any case): the journal serves the put-back only.
# Then one mutant per rule, on a temporary copy, goes red with the named pin. Needs bash, git and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-executor-scope.XXXXXX") || exit 1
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
OWNERS = {"src/OcuDocket/Flow/Executor.cls", "src/OcuDocket/Store/Journal.cls"}
TESTS = ("src/OcuDocket/Test/", "python/tests/")
JOURNAL = re.compile(r"Store[._]Journal|##class\(\s*Journal\s*\)")
UNDO = re.compile(r"\bundo\b", re.IGNORECASE)
NO_UNDO = ("contract/", "src/OcuDocket/Api/", "src/OcuDocket/Text/", "src/OcuDocket/Flow/", "web/src/", "mcp/")
problems = []
for top in ("src", "python", "mcp", os.path.join("web", "src"), "contract"):
    for folder_path, dirs, names in os.walk(os.path.join(folder, top)):
        dirs[:] = [d for d in dirs if d not in ("__pycache__", "node_modules")]
        for name in sorted(names):
            path = os.path.join(folder_path, name)
            relative = os.path.relpath(path, folder).replace(os.sep, "/")
            with open(path, encoding="utf-8", errors="replace") as handle:
                text = handle.read()
            if relative not in OWNERS and not relative.startswith(TESTS) and JOURNAL.search(text):
                problems.append("FAIL only the executor and the tests name the journal: %s" % relative)
            if relative.startswith(NO_UNDO) and UNDO.search(text):
                problems.append("FAIL no contract, catalog, MCP, Api, Flow or screen file names an Undo: %s" % relative)
for owner in sorted(OWNERS):
    if not os.path.isfile(os.path.join(folder, owner)):
        problems.append("FAIL the journal and its one user exist: %s" % owner)
print("\n".join(problems))
sys.exit(1 if problems else 0)
PY

base=$tmp/base
mkdir -p "$base"
(cd "$root" && git ls-files --cached --others --exclude-standard -z -- src python mcp web/src contract | while IFS= read -r -d '' file; do [ -e "$file" ] && printf '%s\0' "$file"; done | tar -c --null -T - -f -) | tar -x -C "$base"

out=$(python3 -I "$tmp/pins.py" "$base" 2>&1)
if [ $? -eq 0 ]; then pass "only the executor and the tests name the journal, and nothing names an Undo"; else fail "the repository: $out"; fi

# One mutant: mutant_copy makes the copy of the base in $tmp/mutant, the caller changes it, and mutant_red <name> <pin text> runs the
# pins on it (they must go red with the pin text) and removes it.
mutant_copy() {
  mkdir -p "$tmp/mutant"
  cp -R "$base/." "$tmp/mutant/"
}
mutant_red() {
  local result
  result=$(python3 -I "$tmp/pins.py" "$tmp/mutant" 2>&1)
  if [ $? -ne 0 ] && printf '%s\n' "$result" | grep -qF "$2"; then pass "mutant: $1"; else fail "mutant: $1 did not go red with: $2"; fi
  rm -rf "$tmp/mutant"
}

# mutant <name> <pin text> <relative file> <line to append>: the pin must go red.
mutant() {
  mutant_copy
  mkdir -p "$(dirname "$tmp/mutant/$3")"
  printf '%s\n' "$4" >> "$tmp/mutant/$3"
  mutant_red "$1" "$2"
}

mutant "an Api class clears the journal" "only the executor and the tests name the journal: src/OcuDocket/Api/Status.cls" src/OcuDocket/Api/Status.cls '// Do ##class(OcuDocket.Store.Journal).Clear(1)'
mutant "a Store class reads the journal by its short name" "only the executor and the tests name the journal: src/OcuDocket/Store/Press.cls" src/OcuDocket/Store/Press.cls '// Set run = ##class(Journal).Start()'
mutant "a Python module reads the journal table" "only the executor and the tests name the journal: python/ocudocket_io/zz.py" python/ocudocket_io/zz.py '# SELECT * FROM OcuDocket_Store.Journal'
mutant "an MCP tool reads the journal" "only the executor and the tests name the journal: mcp/zz.py" mcp/zz.py '# ^OcuDocket.Store.JournalD'
mutant "a catalog offers an Undo" "names an Undo: src/OcuDocket/Text/Common.cls" src/OcuDocket/Text/Common.cls '// "common.action.undo": "Undo"'
mutant "the contract has an Undo call" "names an Undo: contract/zz.json" contract/zz.json '{"summary": "Undo a decision"}'
mutant "a screen offers an Undo" "names an Undo: web/src/app/zz.ts" web/src/app/zz.ts "// <button>Undo</button>"
mutant "an MCP tool offers an Undo" "names an Undo: mcp/zz.py" mcp/zz.py '# def undo(entry):'

if [ "$fails" -eq 0 ]; then echo "executor_scope_fails=0"; exit 0; fi
echo "executor_scope_fails=$fails"
exit 1
