#!/usr/bin/env bash
# Tier 2: the failed-method and failed-assert queries of ci/tier.sh, run on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and
# OCD_TIER_ROOT from ci/tier.sh). ci/tests/tier.test.sh feeds tier.sh a fake session, so a renamed column or table of the unit-test
# results would pass it; this script runs the real thing against a real %UnitTest result.
#   1. In an SC session, it makes the class OcuDocket.QaProbe.FailureCase (not a *Test class of OcuDocket.Test.*, so no tier lists
#      it) with four test methods: one passes, one fails an assert (text "probe marker assert"), one raises an error (text "probe
#      marker error"), one passes and logs two messages, `probe_seconds=1.250` and one without `_seconds=`, and runs it with the
#      unit-test manager.
#   2. It cuts the queries out of tier.sh itself (the lines from `Do methods.%Next()` to the `RES unit` line of its unit.cos) and
#      runs them in the same session for the results after that run. They must print: one `RES method` line for each failed method
#      and none for the passing ones, the `RES assert` line of the failed assert and none for the raising method (its text is in
#      its `RES method` line), one `RES timing` line, for the message that holds `_seconds=`, and `RES unit 1 1 4 4 2`.
#   3. It deletes the class and the results of the run, whatever the outcome.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-tierfail.XXXXXX") || exit 1
class=OcuDocket.QaProbe.FailureCase

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# session: the lines on stdin in an SC session of the stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r' | grep '^RES '; }

# remove_probe <first>: deletes the probe class and every unit-test result after the one numbered first (the instance index), each
# through %UnitTest.Result.TestInstance's %DeleteId, so that its children and its index entries go with it.
remove_probe() {
  session <<LINES > /dev/null
Do \$System.OBJ.Delete("$class", "-d")
Set n = ${1:-0} For { Set n = \$Order(^UnitTest.Result(n)) Quit:n=""  Do ##class(%UnitTest.Result.TestInstance).%DeleteId(n) }
Do ##class(%File).RemoveDirectoryTree("/tmp/ocd-unit")
LINES
}

# The queries of tier.sh, as that script holds them.
if ! sed -n '/^Do methods.%Next()$/,/^Write !, "RES unit /p' "$root/ci/tier.sh" > "$scratch/queries.cos" || ! grep -q '^Write !, "RES unit ' "$scratch/queries.cos" || ! grep -q 'RES assert' "$scratch/queries.cos"; then
  fail "tier-failures: the queries could not be cut out of ci/tier.sh"
  exit 1
fi

first=$(session <<'LINES' | sed -n 's/^RES first //p' | tail -n 1
Write !, "RES first ", +$Order(^UnitTest.Result(""), -1)
LINES
)
case $first in '' | *[!0-9]*) fail "tier-failures: the last unit-test result could not be read ($first)"; exit 1 ;; esac
trap 'remove_probe "$first"' EXIT

made=$(session <<LINES
Do \$System.OBJ.Delete("$class", "-d")
Set c = ##class(%Dictionary.ClassDefinition).%New("$class")
Set c.Super = "%UnitTest.TestCase"
Write !, "RES made ", \$System.Status.IsOK(c.%Save())
For pair = \$ListBuild("TestPasses", "Do \$\$\$AssertEquals(1, 1, ""probe fine"")"), \$ListBuild("TestAssertFails", "Do \$\$\$AssertEquals(1, 2, ""probe marker assert"")"), \$ListBuild("TestRaises", "Throw ##class(%Exception.General).%New(""ProbeThrow"", 5001, , ""probe marker error"")"), \$ListBuild("TestLogs", "Do \$\$\$LogMessage(""probe_seconds=1.250"") Do \$\$\$LogMessage(""probe plain"")") { Set m = ##class(%Dictionary.MethodDefinition).%New("$class:" _ \$List(pair, 1)) Do m.Implementation.WriteLine("    " _ \$List(pair, 2)) Write !, "RES made ", \$System.Status.IsOK(m.%Save()) }
Write !, "RES made ", \$System.Status.IsOK(\$System.OBJ.Compile("$class", "ck-d"))
LINES
)
if [ "$made" = "$(printf 'RES made 1\nRES made 1\nRES made 1\nRES made 1\nRES made 1\nRES made 1')" ]; then
  pass "tier-failures: the probe class with one passing, one failing, one raising and one logging method is made and compiled"
else
  fail "tier-failures: the probe class was not made: $made"
  exit 1
fi

session <<LINES > /dev/null
Set ^UnitTestRoot = "/tmp/ocd-unit"
Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")
Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test", "$class", "/nodelete")
LINES

out=$(
  {
    echo "Set first = $first"
    echo "Set methods = ##class(%SQL.Statement).%ExecDirect(, \"SELECT COUNT(*) n FROM %Dictionary.MethodDefinition WHERE parent = ? AND Name %STARTSWITH 'Test'\", \"$class\")"
    cat "$scratch/queries.cos"
  } | session
)

if printf '%s\n' "$out" | grep -q "^RES method $class:TestAssertFails "; then
  pass "tier-failures: the failed assert's method is named"
else
  fail "tier-failures: no RES method line for $class:TestAssertFails: $out"
fi
if printf '%s\n' "$out" | grep -qx "RES assert $class:TestAssertFails AssertEquals probe marker assert"; then
  pass "tier-failures: the failed assert is named with its action and text"
else
  fail "tier-failures: no RES assert line with the assert's action and text: $out"
fi
if printf '%s\n' "$out" | grep "^RES method $class:TestRaises " | grep -q 'probe marker error'; then
  pass "tier-failures: the raising method is named with its error text"
else
  fail "tier-failures: no RES method line with the error text of $class:TestRaises: $out"
fi
if printf '%s\n' "$out" | grep -q "TestPasses"; then
  fail "tier-failures: the passing method is named as failed: $out"
else
  pass "tier-failures: the passing method is not named"
fi
if printf '%s\n' "$out" | grep -q "^RES assert $class:TestRaises "; then
  fail "tier-failures: the raising method has a RES assert line: $out"
else
  pass "tier-failures: the raising method has no RES assert line"
fi
timing=$(printf '%s\n' "$out" | grep '^RES timing ')
if [ "$timing" = "RES timing $class:TestLogs probe_seconds=1.250" ]; then
  pass "tier-failures: the one LogMessage that holds _seconds= is printed as a RES timing line"
else
  fail "tier-failures: the RES timing lines are not the one of $class:TestLogs: $timing"
fi
if printf '%s\n' "$out" | grep -qx 'RES unit 1 1 4 4 2'; then
  pass "tier-failures: the totals are 1 case (1 failed), 4 methods, 4 ran, 2 failed"
else
  fail "tier-failures: the RES unit line is not 'RES unit 1 1 4 4 2': $out"
fi

echo "tier_failures_fails=$fails"
[ "$fails" -eq 0 ]
