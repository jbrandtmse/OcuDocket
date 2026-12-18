#!/usr/bin/env bash
# The executor's 172-row timing on the demo's stack (DW-445): it runs the test method
# OcuDocket.Test.Flow.ExecutorTest:Test172SetsAreAppliedAndPutBackEachWithinTheBudget in an IRIS session of SC, the way ci/tier.sh runs
# a test class (^UnitTestRoot, then %UnitTest.Manager DebugRunTestCase with the method as its fourth argument), and reads the two
# times the method logs: 172 sets applied, and 172 sets failing on their last row with 171 put back.
#
#   bash demo/executor-timing.sh
#
# It works in the folder that holds its demo/ folder (the repository root on the host, or a stack's folder), wherever it is started
# (demo/session.sh drops the caller's Compose variables). It runs as the user that runs the demo (bash 3.2, no root, no sudo).
#
# It is the one helper of demo/ that writes in the instance: the test's own rows (orders and lines named zz-exec-...), which the test
# class removes, and the unit test run's result rows. A ./reset.sh follows every run. It refuses before the run, in the same session,
# when changes are stopped (OcuDocket.Store.State.ChangesStopped()): the test's rows could not be written then.
#
# Output, and the exit code:
#   TIMING applied=<s.sss> putback=<s.sss>   the two times in seconds
#   PASS executor-timing                     each time is under 5 s (the bound is 5 s with nothing added for the machine); exit 0
#   FAIL executor-timing <run> <s.sss>       one line for each run that is not under the bound, <run> being applied or putback; exit 1
#   FAIL executor-timing changes are stopped, nothing was run; exit 1
#   FAIL executor-timing test did not pass   the method's own assertions failed; exit 1
#   FAIL executor-timing the instance could not be read   exit 1
# Any argument is a usage error (exit 2).
set -u
export LC_ALL=C

[ $# -eq 0 ] || { echo "usage: bash demo/executor-timing.sh" >&2; exit 2; }

root=$(cd "$(dirname "$0")/.." && pwd) || exit 1
cd "$root" || exit 1
. "$root/demo/session.sh"

bound=5

text='If ##class(OcuDocket.Store.State).ChangesStopped() { Write !, "RES stopped" Halt }
Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")
Set first = +$Order(^UnitTest.Result(""), -1)
Set ^UnitTestRoot = "/tmp/ocd-unit"
Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test", "OcuDocket.Test.Flow.ExecutorTest", "/nodelete", "Test172SetsAreAppliedAndPutBackEachWithinTheBudget")
Set m = ##class(%SQL.Statement).%ExecDirect(, "SELECT tm.ID, tm.Status FROM %UnitTest_Result.TestInstance ti JOIN %UnitTest_Result.TestSuite ts ON ts.TestInstance = ti.ID JOIN %UnitTest_Result.TestCase tc ON tc.TestSuite = ts.ID JOIN %UnitTest_Result.TestMethod tm ON tm.TestCase = tc.ID WHERE ti.InstanceIndex > ?", first)
While m.%Next() { Write !, "RES method ", m.%GetData(2) Set a = ##class(%SQL.Statement).%ExecDirect(, "SELECT Action, Description FROM %UnitTest_Result.TestAssert WHERE TestMethod = ? ORDER BY Counter", m.%GetData(1)) While a.%Next() { If a.%GetData(1) = "LogMessage" { Write !, "RES log ", a.%GetData(2) } } }
Do ##class(%File).RemoveDirectoryTree("/tmp/ocd-unit")
Write !, "RES done"
Halt'

out=$(session SC "$text")
if printf '%s\n' "$out" | grep -qx 'stopped'; then
  echo "FAIL executor-timing changes are stopped, nothing was run"
  exit 1
fi
if ! printf '%s\n' "$out" | grep -qx 'done'; then
  echo "FAIL executor-timing the instance could not be read"
  exit 1
fi
applied=$(printf '%s\n' "$out" | sed -n 's/^log 172 sets applied in \([0-9]*\.[0-9][0-9]*\) s$/\1/p' | head -n 1)
putback=$(printf '%s\n' "$out" | sed -n 's/^log 172 sets failing on the last row, 171 put back, in \([0-9]*\.[0-9][0-9]*\) s$/\1/p' | head -n 1)
if [ -z "$applied" ] || [ -z "$putback" ]; then
  # a method that failed before it logged both times is a failed test, not an unreadable instance
  if printf '%s\n' "$out" | grep -qx 'method 0'; then echo "FAIL executor-timing test did not pass"; else echo "FAIL executor-timing the instance could not be read"; fi
  exit 1
fi
applied=$(awk -v t="$applied" 'BEGIN { printf "%.3f", t }')
putback=$(awk -v t="$putback" 'BEGIN { printf "%.3f", t }')
echo "TIMING applied=$applied putback=$putback"
status=0
if ! printf '%s\n' "$out" | grep -qx 'method 1'; then
  echo "FAIL executor-timing test did not pass"
  status=1
fi
for run in applied putback; do
  eval "value=\$$run"
  if ! awk -v t="$value" -v b="$bound" 'BEGIN { exit !(t + 0 < b + 0) }'; then
    echo "FAIL executor-timing $run $value"
    status=1
  fi
done
if [ "$status" -eq 0 ]; then echo "PASS executor-timing"; fi
exit "$status"
