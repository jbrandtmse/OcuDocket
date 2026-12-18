#!/usr/bin/env bash
# One test tier, found by folder convention and run on a ci/stack.sh stack that this script starts and always takes down.
#
#   ci/tier.sh 2|3 [--from DIR] [--list] [--part 1|2]
#
# The convention (a later epic adds a test and edits no CI job):
#   tier 2   every class OcuDocket.Test.*Test outside OcuDocket.Test.Tier3. (src/OcuDocket/Test/**/*Test.cls, not under Tier3/),
#            plus every ci/tier2/*.test.sh;
#   tier 3   every class OcuDocket.Test.Tier3.*Test (src/OcuDocket/Test/Tier3/**/*Test.cls), plus every ci/tier3/*.test.sh.
# A class holds its tests in the methods whose names start with Test; its name is its path. A script is an HTTP-level test: it
# reads the stack from OCD_TIER_STACK (the stack's name for ci/stack.sh), OCD_TIER_URL (the API's base address) and OCD_TIER_ROOT
# (the tree under test), and exits non-zero on a failure. The tests of mcp/ are not a tier: ci/mcp-tests.sh runs them.
#   --from DIR   the tree under test is DIR, an assembled tree (ci/release-tree.sh), instead of the working tree.
#   --list       prints the tier's classes and scripts from source, then their count (`count=` is classes plus scripts), and
#                starts nothing.
#   --part N     tier 2 only (DW-635): the run takes the classes at the odd (N = 1) or the even (N = 2) positions of the sorted list,
#                and, separately, the scripts at those positions of theirs, and runs only those, on a stack named tier2-part<N>, so that
#                the CI job runs the two parts side by side, each on a stack of its own. The positions are by sorted name, never a
#                committed list: a test added later falls into a part by its place, and every class passes alone and in either order.
#                The check that the instance holds the tier's classes still compares the whole tier; the unit verdict, the per-class
#                settle, the uncompleted-analysis checks, the weather check and the stack's first-attempt check are the run's as they are.
#                After the class check the run prints `tier 2 part <N> of 2: <c> of <C> classes, <s> of <S> scripts`, and its last lines
#                count the part's classes, methods and scripts. With --list the part's own lists and counts are printed. No --part is the
#                whole tier, on a stack named tier2. A part other than 1 or 2, a --part with no value, or --part with tier 3, is a usage error.
# A run with no test prints `PASS tier <N>: 0 tests` and starts no stack. Otherwise it starts `ci/stack.sh up --name tier<N>` from
# the tree, fails unless the stack's install passed on its first attempt (attempt=1 of ci/stack.sh up), asks the instance for the classes of the tier and fails unless they equal the classes listed from source, runs each
# of them with the unit-test manager, each in its own IRIS session (a session keeps the Python modules it loaded, which binds the classes that follow it in
# that session, so no two classes share one), fails (taking the stack down) unless the instance's recorded weather source is empty, a
# .invalid host, localhost or 127.0.0.1 (the first read after the install), fails unless the number of methods that ran equals the number of Test methods (in
# the instance and in the source) and none failed, the totals being counted from the one range of results after the first
# session's last run, then runs each script, prints `tier <N>: <classes> classes, <methods> methods, <scripts> scripts`, and takes
# the stack down. When the unit tests fail, the FAIL line is followed by one `RES method <class>:<method> <error action> <error
# text>` line for each failed method and one `RES assert <class>:<method> <action> <text>` line for each of its failed asserts (each
# action cut at 300 characters, each text at 2,000, so that a clean-up's give-up that a test asserts reaches the log whole), so that
# a failed run names the method and the assertion. A failed class's own text (a failed
# class clean-up) is the `RES failed <class> <text>` line: one line, cut at 2,000 characters. Whether the unit tests pass or fail,
# one `RES timing <class>:<method> <text>` line for each LogMessage of the run that holds `_seconds=` (the text cut at 300
# characters) comes before the unit tests' PASS or FAIL line, so that the run log shows the measured seconds. A LogMessage that holds
# ` uncompleted analysis(es)` (the teardown of a class that ended an analysis, DW-636), or `status check answered an error` (the
# errors of the product's status check that a test's waits kept, ShippingRuleCase.LogKept), is printed the same way, as `RES teardown
# <class>:<method> <text>` (the text cut at 300 characters), in the order the run logged it and before the PASS or FAIL line, whether
# the unit tests passed or failed, so that the run log shows what a teardown ended. A `RES teardown` line has no `_seconds=`. The
# stack's folder is under ${TMPDIR:-/tmp}, as ci/stack.sh has it.
# A script is run with OCD_STACK_NOTES naming a file of its own (DW-596): ci/stack.sh appends to it the first attempt's evidence
# (exit code, seconds, tail, container state and log lines) whenever a stack that the script started needed a second install
# attempt. When the file is not empty after the script, it is printed under the script's "==" line and the run records
# `FAIL tier <N>: <script>: a stack's install passed only on its second attempt`, so a script that does not read attempt= is not
# silent.
# Disk, memory and leftovers (tier 2 and 3): after the tier's own stack is up and its weather source is checked, and before each script
# (and before the first class), the run prints `tier <N>: disk before <the first class | a script>: <ci/stack.sh disk --name <name>>`:
# the use of the docker disk, the host's tmp and the memory, and the sizes of docker's images, containers, volumes and build cache. A
# part that cannot be read is `?`, and the line never fails the run. After each script, a stack that the script started and that
# ci/stack.sh ls still lists (ci/stack.sh up appends each stack it creates to the file OCD_STACK_STARTED, which the run names for the
# script) is printed as `tier <N>: <script> left the stack <project>: removed` and removed with ci/stack.sh down --dir; this fails
# nothing, and the run removes only what its own scripts started: never the tier's own stack, another lane's stack or any other
# project. Then `ci/stack.sh prune` runs and its line is printed: on a GitHub-hosted runner (GITHUB_ACTIONS=true, RUNNER_ENVIRONMENT=github-hosted) it prunes the dangling
# images and the build cache (never a pulled image, never -a), anywhere else it prints prune=skipped and touches nothing.
# Tier 2 only (DW-510): no class may leave an uncompleted analysis behind. Each class's own session counts the rows of
# OcuDocket_Product.Analysis that are not completed (%IsCompleted = 0) before the class runs and after it; when the count grew, a session
# of its own reads it again each second for up to 90 s (the product's task completes an analysis within a minute; the environment
# variable OCD_TIER_SETTLE_SECONDS replaces the 90 and is for ci/tests/tier.test.sh only), and a count still above the one before
# the class is a FAIL naming the class, the two counts and the IssueUid and CandidateUid of the uncompleted rows, the newest first
# (at most 10). A class is judged by its own change, so the clean-up of a later class cannot hide it. The tier as a whole is judged
# the same way: the count after the scripts against the count before the first class. A count that cannot be read is a FAIL naming
# the class. Tier 3 counts nothing.
# Tier 3 only (DW-484): before the first class, recorded_fresh (ci/tier3/recorded-fresh.sh) reads the state of the recorded storm
# warning and, when an earlier test left it withdrawn, failed or settled, restores the stack and waits for the status call; a restore
# that fails is a FAIL, exit 1, and no class or script is run. A listed or absent warning costs no restore, and tier 2 never calls it. The restore
# comes once and before any class, because it takes the results of the classes run before it; a class that leaves the warning dead
# for a later class fails that class at its stage.
set -u

usage() {
  echo "usage: ci/tier.sh 2|3 [--from DIR] [--list] [--part 1|2]" >&2
  exit 2
}

root=$(cd "$(dirname "$0")/.." && pwd)
stack="$root/ci/stack.sh"
tier=""
from=""
list=0
part=""
while [ $# -gt 0 ]; do
  case $1 in
    2 | 3)
      [ -z "$tier" ] || usage
      tier=$1
      shift
      ;;
    --from)
      [ $# -ge 2 ] && [ -z "$from" ] || usage
      from=$2
      shift 2
      ;;
    --list)
      list=1
      shift
      ;;
    --part)
      [ $# -ge 2 ] && [ -z "$part" ] || usage
      case $2 in 1 | 2) part=$2 ;; *) usage ;; esac
      shift 2
      ;;
    *) usage ;;
  esac
done
[ -n "$tier" ] || usage
[ -z "$part" ] || [ "$tier" = 2 ] || usage
if [ -n "$from" ]; then
  src=$(cd "$from" 2>/dev/null && pwd) || { echo "tier: no such folder: $from" >&2; exit 2; }
else
  src=$root
fi
export LC_ALL=C

# class_in_tier <tier> <class name>: the one selection of a tier's classes.
class_in_tier() {
  case $2 in
    OcuDocket.Test.Tier3.*Test) [ "$1" = 3 ] ;;
    OcuDocket.Test.*Test) [ "$1" = 2 ] ;;
    *) return 1 ;;
  esac
}

# unit_verdict <classes with a test case> <failed cases> <methods in the instance> <methods that ran> <failed methods> <classes in
# source> <methods in source>: succeeds only when every class has a test case, nothing failed, and the methods that ran are the
# Test methods of the instance and of source.
unit_verdict() {
  [ "${1:-x}" = "$6" ] && [ "${2:-x}" = 0 ] && [ "${4:-0}" -gt 0 ] && [ "$4" = "${3:-x}" ] && [ "$4" = "$7" ] && [ "${5:-x}" = 0 ]
}

# The tier's classes and their files, from source.
class_names=""
class_files=""
if [ -d "$src/src/OcuDocket/Test" ]; then
  while IFS= read -r file; do
    rel=${file#"$src/src/"}
    name=$(printf '%s' "${rel%.cls}" | tr '/' '.')
    if class_in_tier "$tier" "$name"; then
      class_names="$class_names$name
"
      class_files="$class_files$file
"
    fi
  done <<EOT
$(find "$src/src/OcuDocket/Test" -name '*Test.cls' | sort)
EOT
fi
scripts=""
for file in "$src"/ci/tier"$tier"/*.test.sh; do
  [ -f "$file" ] && scripts="$scripts${file#"$src/"}
"
done
# The whole tier's names, which the instance's class check compares, and its counts, which the part line names.
all_names=$(printf '%s' "$class_names" | sort)
n_all_classes=$(printf '%s' "$class_names" | grep -c .)
n_all_scripts=$(printf '%s' "$scripts" | grep -c .)
# pick_part <lines>: the lines at the odd positions (part 1) or the even positions (part 2), each ending in a newline.
pick_part() { printf '%s' "$1" | awk -v p="$part" 'NR % 2 == p % 2 { print }'; }
if [ -n "$part" ]; then
  class_names=$(pick_part "$class_names")
  class_files=$(pick_part "$class_files")
  scripts=$(pick_part "$scripts")
  [ -z "$class_names" ] || class_names="$class_names
"
  [ -z "$class_files" ] || class_files="$class_files
"
  [ -z "$scripts" ] || scripts="$scripts
"
fi
n_classes=$(printf '%s' "$class_names" | grep -c .)
n_scripts=$(printf '%s' "$scripts" | grep -c .)
n_methods=0
if [ "$n_classes" -gt 0 ]; then
  n_methods=$(printf '%s' "$class_files" | while IFS= read -r file; do [ -n "$file" ] && grep -cE '^(Class)?Method[[:space:]]+Test' "$file"; done | awk '{ n += $1 } END { print n + 0 }')
fi

if [ "$list" -eq 1 ]; then
  printf '%s' "$class_names" | sed -n 's/^\(.\)/class \1/p'
  printf '%s' "$scripts" | sed -n 's/^\(.\)/script \1/p'
  echo "tier $tier lists: $n_classes classes, $n_methods methods, $n_scripts scripts"
  echo "count=$((n_classes + n_scripts))"
  exit 0
fi
if [ $((n_classes + n_scripts)) -eq 0 ]; then
  echo "PASS tier $tier: 0 tests"
  exit 0
fi

name="tier$tier"
[ -z "$part" ] || name="tier$tier-part$part"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-tiersh.XXXXXX") || exit 1
fails=0
started=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}
cleanup() {
  if [ "$started" -eq 1 ]; then bash "$stack" down --name "$name" >/dev/null 2>&1; fi
}
trap cleanup EXIT

if bash "$stack" info --name "$name" >/dev/null 2>&1; then
  echo "tier: a stack named $name is already there; remove it with ci/stack.sh down --name $name first" >&2
  exit 2
fi
t0=$SECONDS
started=1
if [ -n "$from" ]; then up_out=$(bash "$stack" up --name "$name" --from "$src" 2>&1); else up_out=$(bash "$stack" up --name "$name" 2>&1); fi
up_rc=$?
url=$(printf '%s\n' "$up_out" | sed -n 's/^url=//p' | head -n 1)
if [ "$up_rc" -ne 0 ] || [ -z "$url" ]; then
  # An install that failed twice prints both attempts' evidence (DW-596), all of it; any other failure its last 6 lines.
  up_twice=$(printf '%s\n' "$up_out" | awk '/^The install failed twice/ { on = 1 } on')
  fail "tier $tier: ci/stack.sh up exited $up_rc: ${up_twice:-$(printf '%s\n' "$up_out" | tail -n 6)}"
  exit 1
fi
pass "tier $tier: the stack is up ($((SECONDS - t0)) s)"
# The stack's install must pass on its first attempt: ci/stack.sh retries a failed install once and prints attempt=2 when only the
# second passed, and with the retry a first-attempt failure would pass over silently.
attempt=$(printf '%s\n' "$up_out" | sed -n 's/^attempt=//p' | tail -n 1)
if [ "$attempt" != 1 ]; then
  fail "tier $tier: the stack's install did not pass on its first attempt (attempt=${attempt:-none})
$(printf '%s\n' "$up_out" | awk '/^The install failed on its first attempt/ { on = 1 } /^project=/ { on = 0 } on')"
fi
# A script that calls the stack.sh of the tree under test finds the same stack: the lane is the one of this script's stack.sh.
project=$(printf '%s\n' "$up_out" | sed -n 's/^project=//p' | head -n 1)
lane=${project#ocd-}
export OCD_STACK_LANE=${lane%-"$name"}

# session <script file>: the RES lines of the lines in the file, run in an SC session of the stack, then Halt.
session() { { cat "$1"; echo Halt; } | bash "$stack" session --name "$name" SC | tr -d '\r' | grep '^RES '; }

# The uncompleted analyses (DW-510), as lines typed into a session (every block on one line, constant SQL).
# open_before_lines: writes `RES open-before <n>` (nothing when the count cannot be read) and leaves the count in before.
open_before_lines() {
  cat <<'EOT'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0")
Do r.%Next() Set before=$Select(r.%SQLCODE<0:"",1:+r.%Get("n"))
Write:before'="" !,"RES open-before ",before
EOT
}
# open_count_lines: writes `RES open-after <n>` (nothing when the count cannot be read): one read of the count.
open_count_lines() {
  cat <<'EOT'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0")
Do r.%Next() Set n=$Select(r.%SQLCODE<0:"",1:+r.%Get("n"))
Write:n'="" !,"RES open-after ",n
EOT
}
# open_rows_lines: writes `RES open-row <IssueUid> <CandidateUid>` for each uncompleted row, the newest first.
open_rows_lines() {
  cat <<'EOT'
Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT IssueUid, CandidateUid FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0 ORDER BY ID DESC")
While r.%Next() { Write !,"RES open-row ",r.%Get("IssueUid")," ",r.%Get("CandidateUid") }
EOT
}
# open_settle <before> <answer>: sets open_answer to the answer of the session that read the count after the class (or after the scripts).
# While the count in it is above before, a session of its own reads the count again each second, for as long as OCD_TIER_SETTLE_SECONDS
# (90 by default; a test-only knob, which the hermetic case in ci/tests/tier.test.sh sets low) allows; the product's task completes an
# analysis within a minute. A count still above before after that wait is followed by one session that reads the rows.
open_settle() {
  local b=$1 a limit=${OCD_TIER_SETTLE_SECONDS:-90} end reread=0 read_out
  open_answer=$2
  a=$(printf '%s\n' "$open_answer" | sed -n 's/^RES open-after //p' | tail -n 1)
  end=$((SECONDS + limit))
  while : ; do
    case $b in '' | *[!0-9]*) return ;; esac
    case $a in '' | *[!0-9]*) return ;; esac
    [ "$a" -gt "$b" ] || return
    [ "$SECONDS" -lt "$end" ] || break
    sleep 1
    reread=$((reread + 1))
    { echo "Set reread=$reread"; open_count_lines; } > "$scratch/open-reread.cos"
    read_out=$(session "$scratch/open-reread.cos")
    open_answer=$read_out
    a=$(printf '%s\n' "$read_out" | sed -n 's/^RES open-after //p' | tail -n 1)
  done
  open_rows_lines > "$scratch/open-rows.cos"
  open_answer=$(printf '%s\n' "$open_answer"; session "$scratch/open-rows.cos")
}
# open_check <what> <before> <session answer> <before wording> <after wording>: fails unless both counts were read and the second is not
# above the first.
open_check() {
  local what=$1 b=$2 answer=$3 a rows
  a=$(printf '%s\n' "$answer" | sed -n 's/^RES open-after //p' | tail -n 1)
  case $b in '' | *[!0-9]*) fail "tier $tier: $what: the uncompleted analyses were not counted"; return ;; esac
  case $a in '' | *[!0-9]*) fail "tier $tier: $what: the uncompleted analyses were not counted"; return ;; esac
  if [ "$a" -gt "$b" ]; then
    rows=$(printf '%s\n' "$answer" | awk '/^RES open-row / && n < 10 { printf "%sIssueUid %s CandidateUid %s", (n++ ? "; " : ""), $3, $4 }')
    fail "tier $tier: $what left $((a - b)) uncompleted analyses ($b $4, $a $5): ${rows:-no row could be read}"
  fi
}

# weather_hermetic <address>: whether a test stack may hold the address as its weather source: empty (no fetch), or an http or https
# address with no backslash or space in it whose host is localhost, 127.0.0.1 or ends in .invalid. ci/stack.sh pins and enforces the
# same; this reads what the instance recorded.
weather_hermetic() {
  local value host
  [ -n "$1" ] || return 0
  case $1 in *\\* | *[[:space:]]*) return 1 ;; esac
  value=$(printf '%s' "$1" | tr 'A-Z' 'a-z')
  case $value in
    http://* | https://*) ;;
    *) return 1 ;;
  esac
  host=${value#*://}
  host=${host%%[/?#]*}
  host=${host##*@}
  host=${host%%:*}
  case $host in
    127.0.0.1 | localhost | ?*.invalid) return 0 ;;
  esac
  return 1
}

# The weather source the instance recorded must be one that never reaches the real service: no test of a tier may fetch from it.
cat > "$scratch/weather.cos" <<'EOF'
Write !, "RES weather ", ##class(OcuDocket.Core.Config).WeatherSource()
EOF
weather_out=$(session "$scratch/weather.cos")
if ! printf '%s\n' "$weather_out" | grep -q '^RES weather'; then
  fail "tier $tier: the instance's weather source could not be read, so it is not known to be hermetic"
  exit 1
fi
weather_source=$(printf '%s\n' "$weather_out" | sed -n 's/^RES weather *//p' | tail -n 1)
if ! weather_hermetic "$weather_source"; then
  fail "tier $tier: the instance's weather source is '$weather_source'; a test stack must hold an empty address, a .invalid host, localhost or 127.0.0.1"
  exit 1
fi
pass "tier $tier: the instance's weather source is hermetic (${weather_source:-empty})"

# disk_line <label>: prints the disk and memory line of the tier's own stack.
disk_line() { echo "tier $tier: disk before $1: $(bash "$stack" disk --name "$name" 2>/dev/null)"; }

ran=0
if [ "$n_all_classes" -gt 0 ]; then
  cat > "$scratch/classes.cos" <<'EOF'
Set classes = ##class(%SQL.Statement).%ExecDirect(, "SELECT Name FROM %Dictionary.ClassDefinition WHERE Name %STARTSWITH 'OcuDocket.Test.' AND Name LIKE '%Test' ORDER BY Name")
While classes.%Next() { Write !, "RES class ", classes.Name }
EOF
  instance_names=$(session "$scratch/classes.cos" | sed -n 's/^RES class //p' | while IFS= read -r each; do class_in_tier "$tier" "$each" && echo "$each"; done | sort)
  if [ "$instance_names" = "$all_names" ]; then
    pass "tier $tier: the instance holds the $n_all_classes classes that source lists"
  else
    fail "tier $tier: the classes of the instance differ from the source's list: $(diff <(printf '%s\n' "$all_names") <(printf '%s\n' "$instance_names") | grep '^[<>]' | head -n 10 | tr '\n' ' ')"
  fi
fi
[ -z "$part" ] || echo "tier $tier part $part of 2: $n_classes of $n_all_classes classes, $n_scripts of $n_all_scripts scripts"
if [ "$n_classes" -gt 0 ]; then
  disk_line "the first class"

  # The unit tests run inside the instance, in the package as the install loaded it, one run for each class of the tier, each in
  # its own session. The tier passes only when every class has a test case in the results, no test case failed, and the number of
  # methods that ran equals the number of Test methods. Each failed test case is printed with its class and error, and each failed method with its failed asserts.
  wanted_names=$(printf '%s' "$class_names" | sort)
  quoted=""
  for each in $wanted_names; do quoted="$quoted${quoted:+,}'$each'"; done
  # Tier 3 only (DW-484): the run does not start from a recorded storm warning that an earlier test left withdrawn, failed or settled,
  # which LoadHeads refuses. recorded_fresh restores the stack when it is dead and costs nothing when it is listed. It runs once, before
  # the first result is counted: a restore returns the instance to its saved copy and takes the results of the classes run before it.
  # A restore that fails fails the tier at once: no class and no script runs on a stack that could not be made fresh.
  if [ "$tier" = 3 ]; then
    . "$root/ci/tier3/recorded-fresh.sh"
    if fresh=$(recorded_fresh "$name" "$url" "$scratch"); then echo "tier $tier: $fresh"; else
      fail "tier $tier: no class was run, the stack was not made fresh: $fresh"
      exit 1
    fi
  fi
  cat > "$scratch/first.cos" <<'EOF'
Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")
Write !, "RES first ", +$Order(^UnitTest.Result(""), -1)
EOF
  if [ "$tier" = 2 ]; then open_before_lines >> "$scratch/first.cos"; fi
  first_out=$(session "$scratch/first.cos")
  first=$(printf '%s\n' "$first_out" | sed -n 's/^RES first //p' | tail -n 1)
  tier_open_before=$(printf '%s\n' "$first_out" | sed -n 's/^RES open-before //p' | tail -n 1)
  for each in $wanted_names; do
    {
      echo 'Set ^UnitTestRoot = "/tmp/ocd-unit"'
      if [ "$tier" = 2 ]; then open_before_lines; fi
      echo "Do ##class(%UnitTest.Manager).DebugRunTestCase(\"OcuDocket/Test\", \"$each\", \"/nodelete\")"
      if [ "$tier" = 2 ]; then open_count_lines; fi
    } > "$scratch/class.cos"
    class_out=$(session "$scratch/class.cos")
    if [ "$tier" = 2 ]; then
      class_before=$(printf '%s\n' "$class_out" | sed -n 's/^RES open-before //p' | tail -n 1)
      open_settle "$class_before" "$class_out"
      open_check "$each" "$class_before" "$open_answer" "before it" "after it"
    fi
  done
  {
    echo "Set first = ${first:-0}"
    echo "Set methods = ##class(%SQL.Statement).%ExecDirect(, \"SELECT COUNT(*) n FROM %Dictionary.MethodDefinition WHERE parent IN ($quoted) AND Name %STARTSWITH 'Test'\")"
    cat <<'EOF'
Do methods.%Next()
Set ran = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(tm.ID) t, SUM(CASE WHEN tm.Status = 0 THEN 1 ELSE 0 END) f FROM %UnitTest_Result.TestInstance ti JOIN %UnitTest_Result.TestSuite ts ON ts.TestInstance = ti.ID JOIN %UnitTest_Result.TestCase tc ON tc.TestSuite = ts.ID JOIN %UnitTest_Result.TestMethod tm ON tm.TestCase = tc.ID WHERE ti.InstanceIndex > ?", first)
Do ran.%Next()
Set cases = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(tc.ID) c, SUM(CASE WHEN tc.Status = 0 THEN 1 ELSE 0 END) f FROM %UnitTest_Result.TestInstance ti JOIN %UnitTest_Result.TestSuite ts ON ts.TestInstance = ti.ID JOIN %UnitTest_Result.TestCase tc ON tc.TestSuite = ts.ID WHERE ti.InstanceIndex > ?", first)
Do cases.%Next()
Set bad = ##class(%SQL.Statement).%ExecDirect(, "SELECT tc.Name c, tc.ErrorDescription e FROM %UnitTest_Result.TestInstance ti JOIN %UnitTest_Result.TestSuite ts ON ts.TestInstance = ti.ID JOIN %UnitTest_Result.TestCase tc ON tc.TestSuite = ts.ID WHERE ti.InstanceIndex > ? AND tc.Status = 0", first)
While bad.%Next() { Write !, "RES failed ", bad.c, " ", $Extract($Translate(bad.e, $Char(13, 10), "  "), 1, 2000) }
Set badm = ##class(%SQL.Statement).%ExecDirect(, "SELECT tc.Name cn, tm.ID mid, tm.Name mn, tm.ErrorAction ea, tm.ErrorDescription ed FROM %UnitTest_Result.TestInstance ti JOIN %UnitTest_Result.TestSuite ts ON ts.TestInstance = ti.ID JOIN %UnitTest_Result.TestCase tc ON tc.TestSuite = ts.ID JOIN %UnitTest_Result.TestMethod tm ON tm.TestCase = tc.ID WHERE ti.InstanceIndex > ? AND tm.Status = 0", first)
While badm.%Next() { Set label = badm.cn _ ":" _ badm.mn, methodId = badm.mid  Write !, "RES method ", label, " ", $Extract($Translate(badm.ea, $Char(13, 10), "  "), 1, 300), " ", $Extract($Translate(badm.ed, $Char(13, 10), "  "), 1, 2000)  Set asserts = ##class(%SQL.Statement).%ExecDirect(, "SELECT Action, Description FROM %UnitTest_Result.TestAssert WHERE TestMethod = ? AND Status = 0 ORDER BY Counter", methodId)  While asserts.%Next() { Write !, "RES assert ", label, " ", $Extract($Translate(asserts.Action, $Char(13, 10), "  "), 1, 300), " ", $Extract($Translate(asserts.Description, $Char(13, 10), "  "), 1, 2000) } }
Set timed = ##class(%SQL.Statement).%ExecDirect(, "SELECT tc.Name cn, tm.Name mn, ta.Description d FROM %UnitTest_Result.TestInstance ti JOIN %UnitTest_Result.TestSuite ts ON ts.TestInstance = ti.ID JOIN %UnitTest_Result.TestCase tc ON tc.TestSuite = ts.ID JOIN %UnitTest_Result.TestMethod tm ON tm.TestCase = tc.ID JOIN %UnitTest_Result.TestAssert ta ON ta.TestMethod = tm.ID WHERE ti.InstanceIndex > ? AND ta.Action = 'LogMessage' AND (ta.Description [ '_seconds=' OR ta.Description [ ' uncompleted analysis(es)' OR ta.Description [ 'status check answered an error') ORDER BY ta.ID", first)
While timed.%Next() { Write !, $Select(timed.d [ "_seconds=": "RES timing ", 1: "RES teardown "), timed.cn, ":", timed.mn, " ", $Extract($Translate(timed.d, $Char(13, 10), "  "), 1, 300) }
Write !, "RES unit ", +cases.%Get("c"), " ", +cases.%Get("f"), " ", +methods.%Get("n"), " ", +ran.%Get("t"), " ", +ran.%Get("f")
Do ##class(%File).RemoveDirectoryTree("/tmp/ocd-unit")
EOF
  } > "$scratch/unit.cos"
  unit=$(session "$scratch/unit.cos")
  # The seconds that the tests logged (every LogMessage that holds `_seconds=`) and what a teardown ended (every LogMessage that holds
  # ` uncompleted analysis(es)`), whether the run passed or failed.
  printf '%s\n' "$unit" | grep -E '^RES (timing|teardown) ' || true
  read -r u_cases u_failed_cases u_want u_ran u_failed <<EOF
$(printf '%s\n' "$unit" | sed -n 's/^RES unit //p' | tail -n 1)
EOF
  ran=${u_ran:-0}
  if unit_verdict "${u_cases:-}" "${u_failed_cases:-}" "${u_want:-}" "${u_ran:-}" "${u_failed:-}" "$n_classes" "$n_methods"; then
    pass "unit tests: $u_ran methods in $n_classes classes of tier $tier pass inside the installed instance"
  else
    fail "unit tests: ${u_cases:-?} of $n_classes classes have a test case (${u_failed_cases:-?} failed), ${u_ran:-?} methods ran of ${u_want:-?} in the instance and $n_methods in source (${u_failed:-?} failed): $(printf '%s\n' "$unit" | grep '^RES failed' | head -n 10)"
    # Each failed method with the text of its failed asserts (or its error text), each text cut at 300 characters.
    printf '%s\n' "$unit" | grep -E '^RES (method|assert) '
  fi
fi

# Each script gets its own OCD_STACK_NOTES file. A stack that the script starts through ci/stack.sh appends there the evidence of a
# first install attempt that failed (DW-596); a script that sends that output elsewhere, or ignores attempt=2, is not silent: the
# notes are printed under its "==" line and the run fails.
n_script=0
for script in $scripts; do
  n_script=$((n_script + 1))
  notes="$scratch/notes-$n_script"
  : > "$notes"
  started_file="$scratch/started-$n_script"
  : > "$started_file"
  disk_line "$script"
  echo "== $script"
  (cd "$src" && OCD_STACK_STARTED="$started_file" OCD_STACK_NOTES="$notes" OCD_TIER_STACK="$name" OCD_TIER_URL="$url" OCD_TIER_ROOT="$src" bash "$script")
  script_rc=$?
  if [ -s "$notes" ]; then cat "$notes"; fi
  if [ "$script_rc" -eq 0 ]; then pass "tier $tier: $script"; else fail "tier $tier: $script exited non-zero"; fi
  if [ -s "$notes" ]; then
    fail "tier $tier: $script: a stack's install passed only on its second attempt"
  fi
  # A stack the script started and left behind is removed (its project is still listed); the run is not failed for it.
  if [ -s "$started_file" ]; then
    listed=$(bash "$stack" ls 2>/dev/null)
    while read -r left_project left_dir; do
      [ -n "$left_project" ] || continue
      if printf '%s\n' "$listed" | awk -v p="$left_project" '$1 == p { found = 1 } END { exit !found }'; then
        echo "tier $tier: $script left the stack $left_project: removed"
        bash "$stack" down --dir "$left_dir" >/dev/null 2>&1 </dev/null
      fi
    done < "$started_file"
  fi
  echo "tier $tier: after $script: $(bash "$stack" prune 2>/dev/null)"
done

# The uncompleted analyses of the tier as a whole (DW-510): after the scripts against before the first class.
if [ "$tier" = 2 ] && [ "$n_classes" -gt 0 ]; then
  open_count_lines > "$scratch/open-after.cos"
  open_settle "${tier_open_before:-}" "$(session "$scratch/open-after.cos")"
  open_check "the tier" "${tier_open_before:-}" "$open_answer" "before the first class" "after the scripts"
fi

echo "tier $tier: $n_classes classes, $ran methods, $n_scripts scripts"
echo "tier_seconds=$((SECONDS - t0))"
if [ "$fails" -ne 0 ]; then
  echo "FAIL tier $tier: $fails check(s) failed"
  exit 1
fi
echo "PASS tier $tier: $n_classes classes, $ran methods, $n_scripts scripts"
exit 0
