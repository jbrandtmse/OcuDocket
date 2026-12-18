#!/usr/bin/env bash
# Tier 1, hermetic: the press deadline written out as a number in the places that do not read OcuDocket.Flow.Press.Deadline
# (the stack scripts and two test message texts) equals the parameter, against the repository and against a temporary copy for each
# mutant. Pins that the repository agrees, and that each change below makes the check fail naming the file: Deadline changed in
# Press.cls (every literal then differs), the upper bound of check 5 in ci/tier3/approve.test.sh (the 30 to N seconds a press
# queued behind the slowest reconcile may take), the text of that check's pass line and of its fail line, the header's "press
# deadline is N s", `deadline=` in ci/tier2/settings.test.sh, the "N-second deadline" message of StripAreaTest and of
# DecisionsAreaTest, and a Deadline parameter the check cannot read (a FAIL, never a silent pass). Needs bash and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-press-deadline.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

files="src/OcuDocket/Flow/Press.cls ci/tier3/approve.test.sh ci/tier2/settings.test.sh src/OcuDocket/Test/Api/StripAreaTest.cls src/OcuDocket/Test/Api/DecisionsAreaTest.cls"
base=$tmp/base
for file in $files; do
  mkdir -p "$base/$(dirname "$file")" && cp "$root/$file" "$base/$file" || { echo "FAIL setup: $file"; exit 1; }
done

# run_check <tree>: sets out (one FAIL line per literal that differs from the parameter) and rc.
run_check() {
  out=$(python3 -I - "$1" <<'PY' 2>&1
import re
import sys

tree = sys.argv[1]


def read(path):
    with open(tree + "/" + path, encoding="utf-8") as handle:
        return handle.read()


def found(path, pattern, what):
    """Every number the pattern captures in the file, or a FAIL when it matches nowhere."""
    numbers = re.findall(pattern, read(path), re.M)
    if not numbers:
        print("FAIL %s: cannot read %s" % (path, what))
    return numbers


fails = 0
deadline = found("src/OcuDocket/Flow/Press.cls", r"^Parameter Deadline = (\d+);", "the Deadline parameter")
if len(deadline) != 1:
    sys.exit(1)
want = deadline[0]

approve = "ci/tier3/approve.test.sh"
settings = "ci/tier2/settings.test.sh"
checks = [
    (approve, r"30 <= float\(sys\.argv\[1\]\) <= (\d+) else", "the upper bound of check 5", 1),
    (approve, r"within the press deadline of (\d+) seconds", "the pass text of check 5", 1),
    (approve, r"\(30 to (\d+) expected", "the fail text of check 5", 1),
    (approve, r"the press deadline is (\d+) s\)", "the header's press deadline", 1),
    (settings, r"^deadline=(\d+)$", "deadline=", 1),
    ("src/OcuDocket/Test/Api/StripAreaTest.cls", r"after the (\d+)-second deadline", "the message of StripAreaTest", 1),
    ("src/OcuDocket/Test/Api/DecisionsAreaTest.cls", r"after the (\d+)-second deadline", "the message of DecisionsAreaTest", 1),
]
for path, pattern, what, count in checks:
    numbers = found(path, pattern, what)
    if not numbers:
        fails += 1
    elif len(numbers) != count:
        print("FAIL %s: %s is written %d times, expected %d" % (path, what, len(numbers), count))
        fails += 1
    elif numbers[0] != want:
        print("FAIL %s: %s is %s, but Press.Deadline is %s" % (path, what, numbers[0], want))
        fails += 1
sys.exit(1 if fails else 0)
PY
  )
  rc=$?
}

run_check "$base"
if [ "$rc" -eq 0 ] && [ -z "$out" ]; then pass "the repository: every literal equals Press.Deadline"; else fail "the repository: rc $rc: $out"; fi

n=0
# mutant <name> <file the failure must name, or "none" for an unreadable parameter> <command run in the copy>
mutant() {
  local name=$1 where=$2 dir
  shift 2
  n=$((n + 1))
  dir=$tmp/mutant-$n
  cp -R "$base" "$dir"
  (cd "$dir" && eval "$@") >/dev/null 2>&1
  run_check "$dir"
  if [ "$rc" -ne 0 ] && echo "$out" | grep -q "^FAIL $where"; then pass "$name"; else fail "$name: rc $rc: $out"; fi
}

mutant "Deadline changed in Press.cls: the bound of check 5 differs" "ci/tier3/approve.test.sh: the upper bound" "sed -i.bak 's/^Parameter Deadline = 50;/Parameter Deadline = 55;/' src/OcuDocket/Flow/Press.cls"
mutant "Deadline changed in Press.cls: deadline= of settings.test.sh differs" "ci/tier2/settings.test.sh: deadline=" "sed -i.bak 's/^Parameter Deadline = 50;/Parameter Deadline = 55;/' src/OcuDocket/Flow/Press.cls"
mutant "Deadline changed in Press.cls: the StripAreaTest message differs" "src/OcuDocket/Test/Api/StripAreaTest.cls" "sed -i.bak 's/^Parameter Deadline = 50;/Parameter Deadline = 55;/' src/OcuDocket/Flow/Press.cls"
mutant "Deadline changed in Press.cls: the DecisionsAreaTest message differs" "src/OcuDocket/Test/Api/DecisionsAreaTest.cls" "sed -i.bak 's/^Parameter Deadline = 50;/Parameter Deadline = 55;/' src/OcuDocket/Flow/Press.cls"
mutant "the upper bound of check 5 set back to 45" "ci/tier3/approve.test.sh: the upper bound" "sed -i.bak 's/<= float(sys.argv\[1\]) <= 50 else/<= float(sys.argv[1]) <= 45 else/' ci/tier3/approve.test.sh"
mutant "the pass text of check 5 says 45" "ci/tier3/approve.test.sh: the pass text" "sed -i.bak 's/within the press deadline of 50 seconds/within the press deadline of 45 seconds/' ci/tier3/approve.test.sh"
mutant "the fail text of check 5 says 45" "ci/tier3/approve.test.sh: the fail text" "sed -i.bak 's/(30 to 50 expected/(30 to 45 expected/' ci/tier3/approve.test.sh"
mutant "the header says the press deadline is 45 s" "ci/tier3/approve.test.sh: the header" "sed -i.bak 's/the press deadline is 50 s)/the press deadline is 45 s)/' ci/tier3/approve.test.sh"
mutant "deadline= of settings.test.sh set back to 45" "ci/tier2/settings.test.sh: deadline=" "sed -i.bak 's/^deadline=50\$/deadline=45/' ci/tier2/settings.test.sh"
mutant "the StripAreaTest message says 45-second" "src/OcuDocket/Test/Api/StripAreaTest.cls" "sed -i.bak 's/after the 50-second deadline/after the 45-second deadline/' src/OcuDocket/Test/Api/StripAreaTest.cls"
mutant "the DecisionsAreaTest message says 45-second" "src/OcuDocket/Test/Api/DecisionsAreaTest.cls" "sed -i.bak 's/after the 50-second deadline/after the 45-second deadline/' src/OcuDocket/Test/Api/DecisionsAreaTest.cls"
mutant "a Deadline parameter the check cannot read" "src/OcuDocket/Flow/Press.cls: cannot read" "sed -i.bak 's/^Parameter Deadline = 50;/Parameter PressDeadline = 50;/' src/OcuDocket/Flow/Press.cls"

echo "press_deadline_pins_fails=$fails"
[ "$fails" -eq 0 ]
