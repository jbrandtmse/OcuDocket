#!/usr/bin/env bash
# Sourced by the tier 3 scripts that stage the stack with a flow test class (ci/tier3/approve.test.sh, confirm.test.sh,
# minimum-days.test.sh and web-jobs.test.sh), from the trap that puts everything back; not a test, and not run by itself.
# unstage_cleanup <label> <prefix> runs <flow class>.Unstage() in a session of the stack and checks its status, which is the
# fixture's Unplant (the plug-in files and the web jobs' recycle). The caller defines session (the lines on stdin in an SC
# session, which prints the RES lines) and flow (the class). When Unstage does not answer ok it prints
# "FAIL <label>: the cleanup did not finish quietly: <the error, or no answer>" and "<prefix>_cleanup_fails=1", and returns 1;
# otherwise it prints nothing and returns 0.
unstage_cleanup() {
  local unstaged
  unstaged=$(session <<LINES | sed -n 's/^RES unstaged //p'
Set sc = ##class($flow).Unstage()
Write !,"RES unstaged ",\$Select(sc: "ok", 1: \$System.Status.GetErrorText(sc))
LINES
)
  if [ "$unstaged" != ok ]; then
    echo "FAIL $1: the cleanup did not finish quietly: ${unstaged:-no answer}"
    echo "$2_cleanup_fails=1"
    return 1
  fi
  return 0
}
