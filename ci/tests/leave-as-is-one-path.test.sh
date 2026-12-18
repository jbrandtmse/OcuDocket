#!/usr/bin/env bash
# Tier 1, hermetic: the one path of every kind's leave-as-is option (Story 32.5, DW-607, Decided 10 of Story 23.2), from the source
# files. Pins that, in the tracked and untracked files of src/OcuDocket/,
#   (a) no file under src/OcuDocket/Flow/ names a kind id or an option id of the five kinds (stop-buying, shipping-rule,
#       short-today, move-suppliers, order-short-parts; keep, keep-21, oldest-first, order-nothing) in double quotes: the Approve
#       flow is the same for every kind;
#   (b) Approve.cls reads the label (IsLeaveAsIs) in exactly two places, apart from its definition: the leaveAsIs flag of Run and
#       the amount check of Recheck, so a leave-as-is is asked of the plug-in like any option;
#   (c) Recheck keeps, once, the line that fails a decision the plug-in no longer returns with no other condition: a code line that
#       starts `If 'answer.found Quit ` (its reason and indent are free);
#   (d) the switch's record swap, the Who-filtered Entries and the Newest of the log are defined once, in DecisionPlanCase
#       (ClassMethod Entries, ClassMethod Newest, ClassMethod GoneOf); the subject zz-gone is written once in DecisionPlanCase and the
#       five plan tests, and no code line of the five plan tests reads the switch ^OcuDocket.Test("gone") or sets a record's subject;
#   (e) each of the five plan classes presses its own leave-as-is through ApproveGone, and its test-only Approve passes the record it
#       rechecks through GoneOf.
# Then mutants on a temporary copy each go red with the pin they name. Needs bash, git and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-one-path.XXXXXX") || exit 1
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
FLOW = "src/OcuDocket/Flow/"
APPROVE = "src/OcuDocket/Flow/Approve.cls"
TESTS = "src/OcuDocket/Test/Flow/"
BASE = "src/OcuDocket/Test/Flow/DecisionPlanCase.cls"
IDS = re.compile(r'"(?:stop-buying|shipping-rule|short-today|move-suppliers|order-short-parts|keep|keep-21|oldest-first|order-nothing)"')
GONE_LINE = re.compile(r"^[ \t]+If 'answer\.found Quit ")
SWAP = re.compile(r'\^OcuDocket\.Test\("gone"\)|%Set\("subject"')
KINDS = {
    "StopBuyingPlanTest": "keep",
    "ShippingRulePlanTest": "keep-21",
    "ShortTodayPlanTest": "oldest-first",
    "MoveSuppliersPlanTest": "keep",
    "OrderShortPartsPlanTest": "order-nothing",
}
problems = []


def read(relative):
    path = os.path.join(folder, relative)
    if not os.path.isfile(path):
        problems.append("FAIL the file exists: %s" % relative)
        return ""
    with open(path, encoding="utf-8", errors="replace") as handle:
        return handle.read()


for folder_path, dirs, names in os.walk(os.path.join(folder, FLOW)):
    for name in sorted(names):
        relative = os.path.relpath(os.path.join(folder_path, name), folder).replace(os.sep, "/")
        for number, line in enumerate(read(relative).split("\n"), 1):
            if IDS.search(line):
                problems.append("FAIL no Flow file names a kind or option id of the five kinds: %s:%d" % (relative, number))

approve = read(APPROVE)
code = [line for line in approve.split("\n") if not line.lstrip().startswith("///") and not line.lstrip().startswith("//")]
reads = [line for line in code if "..IsLeaveAsIs(" in line]
if len(reads) != 2:
    problems.append("FAIL Approve reads the leave-as-is label in exactly two places (found %d)" % len(reads))
else:
    if not any(line.lstrip().startswith("Set leaveAsIs =") for line in reads):
        problems.append("FAIL Approve reads the leave-as-is label for the leaveAsIs flag of Run")
    if not any(line.lstrip().startswith("If '..IsLeaveAsIs(option) && (answer.%Get(\"amount\")") for line in reads):
        problems.append("FAIL Approve reads the leave-as-is label for the amount check of Recheck")
if sum(1 for line in code if GONE_LINE.match(line)) != 1:
    problems.append("FAIL Recheck fails a decision the plug-in no longer returns, with no condition")

base = read(BASE)
defined = {name: len(re.findall(r"^(?:Class)?Method %s\(" % name, base, re.M)) for name in ("Entries", "Newest", "GoneOf")}
for name, count in defined.items():
    if count != 1:
        problems.append("FAIL DecisionPlanCase defines %s once (found %d)" % (name, count))
swaps = len(re.findall(r'"zz-gone"', base))
for kind in sorted(KINDS):
    text = read(TESTS + kind + ".cls")
    swaps += len(re.findall(r'"zz-gone"', text))
    for other in ("Entries", "Newest", "GoneOf"):
        if re.search(r"^(?:Class)?Method %s\(" % other, text, re.M):
            problems.append("FAIL only DecisionPlanCase defines %s: %s.cls" % (other, kind))
    for number, line in enumerate(text.split("\n"), 1):
        if not line.lstrip().startswith("//") and SWAP.search(line):
            problems.append("FAIL only DecisionPlanCase swaps the subject under the gone switch: %s.cls:%d" % (kind, number))
if swaps != 1:
    problems.append("FAIL the subject zz-gone is written once in DecisionPlanCase and the five plan tests (found %d)" % swaps)

for kind, option in sorted(KINDS.items()):
    text = read(TESTS + kind + ".cls")
    if '..ApproveGone("%s")' % option not in text:
        problems.append("FAIL %s presses its leave-as-is through ApproveGone: %s" % (kind, option))
    if "DecisionPlanCase).GoneOf(record)" not in text:
        problems.append("FAIL %s passes the rechecked record through GoneOf" % kind)
print("\n".join(problems))
sys.exit(1 if problems else 0)
PY

base=$tmp/base
mkdir -p "$base"
(cd "$root" && git ls-files --cached --others --exclude-standard -z -- src/OcuDocket | while IFS= read -r -d '' file; do [ -e "$file" ] && printf '%s\0' "$file"; done | tar -c --null -T - -f -) | tar -x -C "$base"

out=$(python3 -I "$tmp/pins.py" "$base" 2>&1)
if [ $? -eq 0 ]; then pass "every kind's leave-as-is takes the one path in the repository"; else fail "the repository: $out"; fi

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

# mutant_replace <name> <pin text> <relative file> <old text> <new text>: the copy's file with the text replaced; the pin must go red.
mutant_replace() {
  mutant_copy
  python3 -I - "$tmp/mutant/$3" "$4" "$5" <<'PYR'
import sys
path, old, new = sys.argv[1:4]
text = open(path, encoding="utf-8").read()
assert old in text, "the text to replace is not in the file"
open(path, "w", encoding="utf-8").write(text.replace(old, new, 1))
PYR
  mutant_red "$1" "$2"
}

# mutant_append <name> <pin text> <relative file> <line>: the copy's file with a line appended; the pin must go red.
mutant_append() {
  mutant_copy
  printf '%s\n' "$4" >> "$tmp/mutant/$3"
  mutant_red "$1" "$2"
}

A=src/OcuDocket/Flow/Approve.cls
T=src/OcuDocket/Test/Flow
mutant_append "Approve names a kind's option" "no Flow file names a kind or option id of the five kinds: $A" $A '    If option = "keep-21" Quit'
mutant_append "another Flow class names a kind" "no Flow file names a kind or option id of the five kinds: src/OcuDocket/Flow/Shape.cls" src/OcuDocket/Flow/Shape.cls '    If kind = "short-today" Quit'
mutant_replace "a gone leave-as-is passes the gone line" "Recheck fails a decision the plug-in no longer returns, with no condition" $A "    If 'answer.found Quit \"the plug-in no longer returns the decision\"" "    If 'answer.found && '..IsLeaveAsIs(option) Quit \"the plug-in no longer returns the decision\""
mutant_replace "a third place reads the label" "Approve reads the leave-as-is label in exactly two places (found 3)" $A "    Set plan = answer.plan" "    If ..IsLeaveAsIs(option) Set plan = {\"operations\": []}"
mutant_replace "a copy of Entries in a plan class" "only DecisionPlanCase defines Entries: StopBuyingPlanTest.cls" $T/StopBuyingPlanTest.cls "Method TestAnApproveOfKeepWhoseDecisionThePlugInNoLongerReturnsFailsAndChangesNoLine" "ClassMethod Entries() As %Integer
{
    Quit 0
}

Method TestAnApproveOfKeepWhoseDecisionThePlugInNoLongerReturnsFailsAndChangesNoLine"
mutant_replace "a second record swap" "the subject zz-gone is written once in DecisionPlanCase and the five plan tests (found 2)" $T/MoveSuppliersPlanTest.cls "GoneOf(record)" "GoneOf(record) // \"zz-gone\""
mutant_replace "a plan class swaps the subject itself" "only DecisionPlanCase swaps the subject under the gone switch: ShortTodayPlanTest.cls:" $T/ShortTodayPlanTest.cls "        Set reason = ##super(context, press, ##class" "        If \$Data(^OcuDocket.Test(\"gone\")) Do record.%Set(\"subject\", \"PART999\")
        Set reason = ##super(context, press, ##class"
mutant_replace "a plan test stops using the shared helper" "OrderShortPartsPlanTest presses its leave-as-is through ApproveGone: order-nothing" $T/OrderShortPartsPlanTest.cls '..ApproveGone("order-nothing")' '..Approve("order-nothing", ..Press("order-nothing"))'
mutant_replace "a plan class does not pass the record through GoneOf" "ShippingRulePlanTest passes the rechecked record through GoneOf" $T/ShippingRulePlanTest.cls "DecisionPlanCase).GoneOf(record)" "DecisionPlanCase).Same(record)"

if [ "$fails" -eq 0 ]; then echo "leave_as_is_one_path_fails=0"; exit 0; fi
echo "leave_as_is_one_path_fails=$fails"
exit 1
