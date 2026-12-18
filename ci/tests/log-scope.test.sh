#!/usr/bin/env bash
# Tier 1, hermetic: the scope rules of the decision log (AD-13, FR-23), from the source files. Pins that, in the tracked and untracked
# files of src/, python/, mcp/, web/src/ and contract/,
#   (a) only src/OcuDocket/Store/DecisionLog.cls, the classes whose Class line extends OcuDocket.Flow.Command (the commands that run in
#       the change item) and the tests (src/OcuDocket/Test/, python/tests/) call the log's writer: DecisionLog).Write( or a
#       $ClassMethod of the class with "Write";
#   (b) only src/OcuDocket/Store/DecisionLog.cls and the tests write the table or reach into it: an INSERT, UPDATE or DELETE of
#       OcuDocket_Store.DecisionLog, %New, %DeleteId, %KillExtent, %Delete or %DeleteExtent of the class, and the counter global
#       ^OcuDocket.Store.DecisionLogNumber;
#   (c) no file of src/OcuDocket/Ops/ and no installer file (module.xml, install.sh, reset.sh, Dockerfile, docker/) names the log's class
#       or table: a repeated install keeps the entries, and no installer step touches them.
# Then one mutant per rule, on a temporary copy, goes red with the named pin, and a command that calls the writer stays green.
# Needs bash, git, tar and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-log-scope.XXXXXX") || exit 1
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
OWNER = "src/OcuDocket/Store/DecisionLog.cls"
TESTS = ("src/OcuDocket/Test/", "python/tests/")
WRITE = re.compile(r"""DecisionLog\s*\)\s*\.\s*Write\s*\(|\$(?:ClassMethod|ZObjClassMethod)\(\s*["']OcuDocket\.Store\.DecisionLog["']\s*,\s*["']Write["']""", re.I)
COMMAND = re.compile(r"^Class\s+\S+\s+Extends\s+\(?[^{\n]*\bOcuDocket\.Flow\.Command\b", re.M)
TABLE = re.compile(
    r"\b(?:INSERT|UPDATE|DELETE)\b[^;\n]{0,60}OcuDocket_Store\.DecisionLog"
    r"|DecisionLog\s*\)\s*\.\s*(?:%New|%DeleteId|%KillExtent|%Delete|%DeleteExtent)\b"
    r"|\^OcuDocket\.Store\.DecisionLogNumber",
    re.I,
)
NAMED = re.compile(r"Store[._]DecisionLog|DecisionLog\s*\)", re.I)
INSTALLERS = ("src/OcuDocket/Ops/", "docker/")
INSTALL_FILES = {"module.xml", "install.sh", "reset.sh", "Dockerfile"}
problems = []
for top in ("src", "python", "mcp", os.path.join("web", "src"), "contract", "docker", "module.xml", "install.sh", "reset.sh", "Dockerfile"):
    start = os.path.join(folder, top)
    if os.path.isfile(start):
        walk = [(os.path.dirname(start), [], [os.path.basename(start)])]
    else:
        walk = os.walk(start)
    for folder_path, dirs, names in walk:
        dirs[:] = [d for d in dirs if d not in ("__pycache__", "node_modules")]
        for name in sorted(names):
            path = os.path.join(folder_path, name)
            relative = os.path.relpath(path, folder).replace(os.sep, "/")
            with open(path, encoding="utf-8", errors="replace") as handle:
                text = handle.read()
            tested = relative.startswith(TESTS)
            if WRITE.search(text) and relative != OWNER and not tested and not COMMAND.search(text):
                problems.append("FAIL only the change item and the tests call the log writer: %s" % relative)
            if TABLE.search(text) and relative != OWNER and not tested:
                problems.append("FAIL only the log's class and the tests write the decision log table or its counter: %s" % relative)
            if NAMED.search(text) and (relative.startswith(INSTALLERS) or relative in INSTALL_FILES):
                problems.append("FAIL no Ops or installer file names the decision log: %s" % relative)
if not os.path.isfile(os.path.join(folder, OWNER)):
    problems.append("FAIL the log's one writer exists: %s" % OWNER)
print("\n".join(problems))
sys.exit(1 if problems else 0)
PY

base=$tmp/base
mkdir -p "$base"
(cd "$root" && git ls-files --cached --others --exclude-standard -z -- src python mcp web/src contract docker module.xml install.sh reset.sh Dockerfile | while IFS= read -r -d '' file; do [ -e "$file" ] && printf '%s\0' "$file"; done | tar -c --null -T - -f -) | tar -x -C "$base"

out=$(python3 -I "$tmp/pins.py" "$base" 2>&1)
if [ $? -eq 0 ]; then pass "only the change item and the tests call the log writer, only its class writes the table, and no installer names it"; else fail "the repository: $out"; fi

# One mutant: mutant_copy makes the copy of the base in $tmp/mutant, the caller changes it, and mutant_red <name> <pin text> runs the
# pins on it (they must go red with the pin text) and removes it. mutant_green <name> runs them and wants no problem.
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
mutant_green() {
  local result
  result=$(python3 -I "$tmp/pins.py" "$tmp/mutant" 2>&1)
  if [ $? -eq 0 ]; then pass "control: $1"; else fail "control: $1 went red: $result"; fi
  rm -rf "$tmp/mutant"
}

# mutant <name> <pin text> <relative file> <line to append>: the pin must go red.
mutant() {
  mutant_copy
  mkdir -p "$(dirname "$tmp/mutant/$3")"
  printf '%s\n' "$4" >> "$tmp/mutant/$3"
  mutant_red "$1" "$2"
}

writer='only the change item and the tests call the log writer'
table="only the log's class and the tests write the decision log table or its counter"
named='no Ops or installer file names the decision log'

mutant "an Api class calls the writer" "$writer: src/OcuDocket/Api/Status.cls" src/OcuDocket/Api/Status.cls '// Do ##class(OcuDocket.Store.DecisionLog).Write(entry, context, .id, .cause)'
mutant "a class that is no command calls the writer" "$writer: src/OcuDocket/Flow/Shape.cls" src/OcuDocket/Flow/Shape.cls '// Set sc = ##class(OcuDocket.Store.DecisionLog).Write(entry, context, .id, .cause)'
mutant "Approve, which extends Action and not Command, calls the writer" "$writer: src/OcuDocket/Flow/Approve.cls" src/OcuDocket/Flow/Approve.cls '// Do ##class(OcuDocket.Store.DecisionLog).Write(entry, context, .id, .cause)'
mutant "a Store class calls the writer through its name" "$writer: src/OcuDocket/Store/Press.cls" src/OcuDocket/Store/Press.cls '// Do $ClassMethod("OcuDocket.Store.DecisionLog", "Write", entry, context)'
mutant "a Python module writes the table" "$table: python/ocudocket_io/zz.py" python/ocudocket_io/zz.py '# INSERT INTO OcuDocket_Store.DecisionLog (Number) VALUES (1)'
mutant "a command makes a new row itself" "$table: src/OcuDocket/Flow/FullNameLookup.cls" src/OcuDocket/Flow/FullNameLookup.cls '// Set row = ##class(OcuDocket.Store.DecisionLog).%New()'
mutant "an Api class deletes an entry" "$table: src/OcuDocket/Api/Status.cls" src/OcuDocket/Api/Status.cls '// Do ##class(OcuDocket.Store.DecisionLog).%DeleteId(1)'
mutant "a Flow class empties the table" "$table: src/OcuDocket/Flow/Shape.cls" src/OcuDocket/Flow/Shape.cls '// Do ##class(OcuDocket.Store.DecisionLog).%KillExtent()'
mutant "a Flow class takes a number itself" "$table: src/OcuDocket/Flow/Shape.cls" src/OcuDocket/Flow/Shape.cls '// Set n = $Increment(^OcuDocket.Store.DecisionLogNumber)'
mutant "an Ops class names the log" "$named: src/OcuDocket/Ops/Installer.cls" src/OcuDocket/Ops/Installer.cls '// OcuDocket.Store.DecisionLog'
mutant "the install script names the log table" "$named: install.sh" install.sh '# OcuDocket_Store.DecisionLog'

mutant_copy
printf '%s\n' '// Do ##class(OcuDocket.Store.DecisionLog).Write(entry, context, .id, .cause)' >> "$tmp/mutant/src/OcuDocket/Flow/FullNameLookup.cls"
printf '%s\n' '// Do ##class(OcuDocket.Store.DecisionLog).%DeleteId(1)' >> "$tmp/mutant/src/OcuDocket/Test/Store/DecisionLogTest.cls"
printf '%s\n' '// Do ##class(OcuDocket.Store.DecisionLog).Write(entry, context, .id, .cause)' >> "$tmp/mutant/src/OcuDocket/Flow/Action.cls"
mutant_green "a command, Action (whose Class line extends Command) and a test may call the writer, and a test may delete an entry"

if [ "$fails" -eq 0 ]; then echo "log_scope_fails=0"; exit 0; fi
echo "log_scope_fails=$fails"
exit 1
