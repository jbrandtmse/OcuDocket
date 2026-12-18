#!/usr/bin/env bash
# The long-lived saved copy: how it is started and how it is read once it is old. Built only on ci/stack.sh.
#
#   ci/saved-copy-age.sh start [--name age]   starts a stack (ci/stack.sh up) and prints the copy's capture time
#   ci/saved-copy-age.sh check [--name age]   prints the copy's age in hours and, once before and once 130 s after a restore
#                                             (ci/stack.sh restore), what the product's two scheduled tasks and the instance did:
#                                             SC_MasterTask and SC_SCDailyTask (last started, last finished, next scheduled,
#                                             status), the SC_Data.Issue row count and the error-log entry count. It exits 0.
# Run `check` at 36 hours or later after `start`. The stack stays up until `ci/stack.sh down --name age`.
set -u

here=$(cd "$(dirname "$0")" && pwd)
stack="$here/stack.sh"

usage() {
  echo "usage: ci/saved-copy-age.sh start|check [--name age]" >&2
  exit 2
}

[ $# -ge 1 ] || usage
cmd=$1
shift
name=age
while [ $# -gt 0 ]; do
  case $1 in
    --name) [ $# -ge 2 ] || usage; name=$2; shift 2 ;;
    *) usage ;;
  esac
done
case $cmd in start | check) ;; *) usage ;; esac

# field <text> <key>: the value of key=value in the text.
field() { printf '%s\n' "$1" | sed -n "s/^$2=//p" | head -n 1; }

# captured_at <url>: the capture time from the status call (HTTP Basic with the default account).
captured_at() {
  curl -s -m 20 -u sam:ocudocket "$1/v1/status" | python3 -c 'import json,sys; print(json.load(sys.stdin)["data"]["capturedAt"])' 2>/dev/null
}

# report <label> <dir>: the two tasks, the issue count and the error-log count, read inside the instance.
report() {
  echo "-- $1 ($(date -u +%Y-%m-%dT%H:%M:%SZ))"
  bash "$stack" session --dir "$2" %SYS <<'COS' | sed -n 's/^RES //p'
For taskname = "SC_MasterTask", "SC_SCDailyTask" { Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT LastStarted, LastFinished, DayNextScheduled, TimeNextScheduled, Status, Suspended FROM %SYS.Task WHERE Name = ?", taskname) If 'rs.%Next() { Write !, "RES task ", taskname, ": not found" } Else { Set next = $Select(rs.DayNextScheduled = "": "none", 1: $ZDate(rs.DayNextScheduled, 3) _ " " _ $ZTime(+rs.TimeNextScheduled, 1)) Write !, "RES task ", taskname, ": lastStarted=", $Select(+rs.LastStarted = 0: "never", 1: $ZDateTime(rs.LastStarted, 3, 1)), " lastFinished=", $Select(+rs.LastFinished = 0: "never", 1: $ZDateTime(rs.LastFinished, 3, 1)), " nextScheduled=", next, " status=", rs.Status, " suspended=", rs.Suspended } }
Zn "SC"
Set issues = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) n FROM SC_Data.Issue")
Do issues.%Next()
Write !, "RES issues: SC_Data.Issue rows=", issues.%Get("n")
Set errors = 0, day = ""
For { Set day = $Order(^ERRORS(day)) Quit:day=""  Set errors = errors + $Order(^ERRORS(day, ""), -1) }
Write !, "RES errors: error-log entries in SC=", errors
Halt
COS
}

case $cmd in
  start)
    out=$(bash "$stack" up --name "$name" 2>&1) || { printf '%s\n' "$out" >&2; exit 1; }
    url=$(field "$out" url)
    project=$(field "$out" project)
    lane=${project#ocd-}
    lane=${lane%-"$name"}
    echo "stack=$project"
    echo "startedAt=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    cap=$(captured_at "$url")
    echo "capturedAt=$cap"
    [ -n "$cap" ] || { echo "The status call did not answer with a capture time: this run has no baseline." >&2; exit 1; }
    echo "Read it at 36 hours or later, from any checkout: OCD_STACK_LANE=$lane OCD_STACK_ROOT=$(dirname "$(field "$out" dir)") ci/saved-copy-age.sh check --name $name"
    exit 0
    ;;
  check)
    out=$(bash "$stack" info --name "$name" 2>&1) || { printf '%s\n' "$out" >&2; exit 1; }
    dir=$(field "$out" dir)
    url=$(field "$out" url)
    cap=$(captured_at "$url")
    age=$(python3 - "$cap" <<'PY' 2>/dev/null || echo "?"
import calendar, sys, time
print("%.1f" % ((time.time() - calendar.timegm(time.strptime(sys.argv[1], "%Y-%m-%dT%H:%M:%SZ"))) / 3600))
PY
)
    echo "capturedAt=$cap"
    echo "age_hours=$age"
    report "before the restore" "$dir"
    bash "$stack" restore --name "$name" || echo "the restore did not finish"
    sleep 130
    report "130 s after the restore" "$dir"
    exit 0
    ;;
esac
