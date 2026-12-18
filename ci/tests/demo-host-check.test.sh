#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.4): demo/host-check.sh against a fake docker, a fake id, a fake date and a fake reset.sh, run from a
# scratch copy of the tree under `env -i PATH=<fakes>:/usr/bin:/bin`, the way cron runs it. Pins:
#   - the decision: nothing due (startsFreshAt null), not yet due (1 s later), due at the equal instant and when earlier; a host
#     clock at 1970 or at 2099 changes no decision;
#   - a stopped container: `docker compose start iris` once, then the status and the decision in the same run (a restore when due,
#     only the start when not), and the alerts `start` when the start fails or the instance is not healthy in time;
#   - a container that is starting or restarting causes no other action than the free-space read of a running one (low space
#     raises `space`), and a missing one raises `instance`;
#   - each status failure (the sign-in form is not the demo form, a refused login, a failing status call, an unreadable instant)
#     raises `status` and never restores;
#   - the post-check after a restore and after a start: no alert when everything holds; `task` for a suspended task (with no
#     heartbeat wait), `items` for a production that does not run (either `IsRunning` or the state) and for an item with no job,
#     `heartbeat` when the last start does not move, reads 0 or cannot be read, and no alert when it moves only on a later read; a
#     key is cleared once its check passes;
#   - a restore that fails (reset.sh exits 1, the reset number does not move) raises `restore` with reset.sh's reason, not Docker
#     Compose's progress lines;
#   - free space: one alert while it is low, none repeated, one cleared line after; the threshold comes from the last
#     DEMO_MIN_FREE_MB line of demo/.env, and the file is never sourced;
#   - the cron line as written in demo/host-check.cron, from a home folder holding the clone;
#   - one run at a time: a live lock gives `skip` and exit 0, a dead one is taken over, and the lock is gone after every run, a
#     run ended by TERM included;
#   - every key (`instance`, `start`, `status`, `restore`, `task`, `items`, `heartbeat`, `space`) is cleared once and raised again;
#   - the lock (DW-90): 29 skips are silent, the 30th raises `lock`, the next run that takes the lock clears it, a live
#     process that is not a host check does not hold it, and a live one that ps cannot read keeps it;
#   - the restore back-off (DW-91): after a failed restore, 10 runs log `restore-wait` and the 11th tries again;
#   - the owed post-check (DW-92): a start, restore, switch or fall-back leaves post-check.pending until a run whose status call
#     answered, and in which nothing failed, runs the post-check;
#   - the sign-in call carries the demo's user and password body on stdin; the status call and the sign-out (DW-95) are raw HTTP/1.0
#     requests with the Bearer header on the stdin of nc, so that no command line in the proxy's container holds the token (a chunked
#     answer is read, and a status that is not 2xx raises `status`);
#   - a run as root stops before it writes anything;
#   - in every case: each log line starts with a UTC timestamp and one action word, no daily-install marker is left, no argument of any docker call and no file or
#     output holds the fixture password or token, the sign-in body goes on stdin (never --post-data), every file written belongs
#     to the running user with mode 600, and no ALERT appears where none is expected.
# Needs bash, python3 and the standard tools; no Docker. Prints one PASS or FAIL line per case (SKIP for the load row off macOS); on
# macOS that row keeps every core busy for about 30 s.
# The file is one of three that share demo-host-check-lib.sh (the fakes, new_case, run_check, verdict, hygiene and the helpers every case
# uses): demo-host-check.test.sh, demo-host-check-install.test.sh and demo-host-check-signal.test.sh.
set -u

. "$(cd "$(dirname "$0")" && pwd)/demo-host-check-lib.sh"

# --- the decision ---

new_case nothingdue
run_check
verdict "nothing due: one not-due line with the three values, no reset, exit 0" "$([ "$rc" -eq 0 ] && [ "$(run_log | grep -c ' not-due ')" = 1 ] && run_log | grep -q 'not-due resetNumber=4 startsFreshAt=null serverTime=2026-12-11T10:00:00Z' && [ "$(count_calls '^reset')" = 0 ] && quiet && echo 0 || echo 1)"
verdict "nothing due: no post-check and no session" "$(! has_line post-check && [ "$(count_calls 'iris session')" = 0 ] && echo 0 || echo 1)"
verdict "the calls go from inside the proxy's container to the instance, then sign out" "$(calls | grep -q 'compose exec -T caddy sh -c' && [ "$(count_calls 'caddy')" = 4 ] && [ "$(grep -c '^logout$' "$state/requests")" = 1 ] && [ "$(grep -c '^status$' "$state/requests")" = 1 ] && echo 0 || echo 1)"
verdict "the sign-in runs under wget, the status call and the sign-out under nc, and no command line in the container holds the token or the password" "$([ "$(grep -c '^wget ' "$state/container-argv")" = 2 ] && [ "$(grep -c '^nc -w 20 iris 52773$' "$state/container-argv")" = 2 ] && ! grep -qF -e "$token" -e "$password" "$state/container-argv" && ! grep -qiE 'authorization|bearer|--header "?Auth' "$state/container-argv" && echo 0 || echo 1)"
verdict "no argument of any docker call, and no process argument on the host, holds the token" "$(! calls | grep -qF "$token" && echo 0 || echo 1)"
hygiene nothingdue

new_case notyet
status_line 4 2026-12-11T10:00:01Z 2026-12-11T10:00:00Z > "$state/status-seq"
run_check
verdict "not yet due (1 s later): not-due, no reset" "$([ "$rc" -eq 0 ] && has_line not-due && [ "$(count_calls '^reset')" = 0 ] && quiet && echo 0 || echo 1)"
hygiene notyet

new_case equal
status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
status_line 5 null 2026-12-11T10:00:20Z >> "$state/status-seq"
run_check
verdict "due at the equal instant: restore, restored, one reset, the post-check, no alert" "$([ "$rc" -eq 0 ] && [ "$(count_calls '^reset')" = 1 ] && run_log | grep -q 'restore resetNumber=4 startsFreshAt=2026-12-11T10:00:00Z serverTime=2026-12-11T10:00:00Z' && run_log | grep -q ' restored resetNumber=5' && has_line post-check && ! has_line not-due && quiet && echo 0 || echo 1)"
hygiene equal

new_case earlier
status_line 4 2026-12-11T09:00:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
status_line 5 null 2026-12-11T10:00:20Z >> "$state/status-seq"
run_check
verdict "due earlier than the server time: restore" "$([ "$(count_calls '^reset')" = 1 ] && has_line restored && quiet && echo 0 || echo 1)"
hygiene earlier

for year in 1970 2099; do
  new_case "clock$year-eq"
  printf '%s-01-01T00:00:00Z\n' "$year" > "$state/date"
  status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
  status_line 5 null 2026-12-11T10:00:20Z >> "$state/status-seq"
  run_check
  verdict "the host clock at $year: the equal instant still restores" "$([ "$(count_calls '^reset')" = 1 ] && has_line restored && run_log | grep -q "^$year-01-01T00:00:00Z restore " && quiet && echo 0 || echo 1)"
  hygiene "clock$year-eq"
  new_case "clock$year-ny"
  printf '%s-01-01T00:00:00Z\n' "$year" > "$state/date"
  status_line 4 2026-12-11T10:00:01Z 2026-12-11T10:00:00Z > "$state/status-seq"
  run_check
  verdict "the host clock at $year: 1 s before due still does not restore" "$([ "$(count_calls '^reset')" = 0 ] && has_line not-due && quiet && echo 0 || echo 1)"
  hygiene "clock$year-ny"
done

# --- the container: stopped, starting, missing ---

new_case stoppednotdue
printf 'exited \n' > "$state/ps-seq"
printf 'running healthy\n' > "$state/ps-after-start"
run_check
start_line=$(calls | grep -n 'compose start iris' | head -n 1 | cut -d: -f1)
exec_line=$(calls | grep -n 'compose exec' | head -n 1 | cut -d: -f1)
verdict "stopped, nothing due: start iris once, then the status, no reset, the post-check, no alert" "$([ "$rc" -eq 0 ] && [ "$(count_calls 'compose start iris')" = 1 ] && [ -n "$start_line" ] && [ "$start_line" -lt "$exec_line" ] && has_line start && has_line started && has_line not-due && has_line post-check && [ "$(count_calls '^reset')" = 0 ] && quiet && echo 0 || echo 1)"
hygiene stoppednotdue

new_case stoppeddue
printf 'created \n' > "$state/ps-seq"
printf 'running healthy\n' > "$state/ps-after-start"
status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
status_line 5 null 2026-12-11T10:00:20Z >> "$state/status-seq"
run_check
verdict "stopped and due: the start, then the restore, in the same run" "$([ "$(count_calls 'compose start iris')" = 1 ] && [ "$(count_calls '^reset')" = 1 ] && has_line started && has_line restored && quiet && echo 0 || echo 1)"
verdict "stopped and due: one post-check run (tasks, production, heartbeat), not two" "$([ "$(run_log | grep -c ' post-check tasks ok')" = 1 ] && echo 0 || echo 1)"
hygiene stoppeddue

new_case deadcontainer
printf 'dead \n' > "$state/ps-seq"
printf 'running healthy\n' > "$state/ps-after-start"
run_check
verdict "a dead container is started like an exited one" "$([ "$(count_calls 'compose start iris')" = 1 ] && has_line started && quiet && echo 0 || echo 1)"
hygiene deadcontainer

new_case startfails
printf 'exited \n' > "$state/ps-seq"
: > "$state/start-fails"
run_check
verdict "docker compose start fails: alert start, no status call, no reset" "$([ "$(n_alerts)" = 1 ] && alerts | grep -q ' ALERT start ' && [ "$(count_calls 'compose exec')" = 0 ] && [ "$(count_calls '^reset')" = 0 ] && echo 0 || echo 1)"
hygiene startfails

new_case nothealthy
printf 'exited \n' > "$state/ps-seq"
printf 'running starting\n' > "$state/ps-after-start"
run_check DEMO_CHECK_POLL=1 DEMO_CHECK_WAIT=1
verdict "not healthy in time after a start: alert start, no status call" "$([ "$(n_alerts)" = 1 ] && alerts | grep -q ' ALERT start ' && [ "$(count_calls 'compose exec')" = 0 ] && echo 0 || echo 1)"
printf 'running healthy\n' > "$state/ps-seq"
: > "$state/ps-count"
rm -f "$state/ps-after-start"
run_check
verdict "healthy after the failed start: the next run clears start and runs the post-check" "$(alerts | grep -q ' CLEARED start$' && has_line post-check && [ "$(n_alerts)" = 1 ] && echo 0 || echo 1)"
hygiene nothealthy

for st in 'running starting' 'running unhealthy' 'running ' 'restarting '; do
  new_case "starting-${st%% *}-${#st}"
  printf '%s\n' "$st" > "$state/ps-seq"
  want_df=0
  [ "${st%% *}" = running ] && want_df=1
  run_check
  verdict "state '$st': one starting line, no start, no status call, no session, $want_df free-space read" "$([ "$rc" -eq 0 ] && [ "$(run_log | wc -l | tr -d ' ')" = 1 ] && has_line starting && [ "$(count_calls 'compose exec -T caddy')" = 0 ] && [ "$(count_calls 'iris session')" = 0 ] && [ "$(count_calls 'compose start')" = 0 ] && [ "$(count_calls 'df -Pk')" = "$want_df" ] && quiet && echo 0 || echo 1)"
  hygiene "starting-${st%% *}-${#st}"
done

new_case nocontainer
: > "$state/ps-seq"
run_check
verdict "no container: alert instance, nothing else" "$([ "$rc" -eq 0 ] && [ "$(n_alerts)" = 1 ] && alerts | grep -q ' ALERT instance ' && [ "$(count_calls 'compose exec')" = 0 ] && [ "$(count_calls 'compose start')" = 0 ] && echo 0 || echo 1)"
hygiene nocontainer

# --- the status call fails ---

status_alert_case() {
  # status_alert_case <name> <what to break: a command run in the case>
  new_case "$1"
  status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
  eval "$2"
  run_check
  verdict "$1: alert status and no reset" "$([ "$rc" -eq 0 ] && [ "$(n_alerts)" = 1 ] && alerts | grep -q ' ALERT status ' && [ "$(count_calls '^reset')" = 0 ] && ! has_line restore && echo 0 || echo 1)"
  hygiene "$1"
}
status_alert_case signin-not-demo "printf '{\"demo\":false}' > \"\$state/signin.json\""
status_alert_case signin-unreadable "printf 'not json' > \"\$state/signin.json\""
status_alert_case signin-unreachable ": > \"\$state/signin-fails\""
status_alert_case login-refused ": > \"\$state/login-fails\""
status_alert_case login-no-token "printf '{\"refresh_token\":\"x\"}' > \"\$state/login.json\""
status_alert_case status-fails ": > \"\$state/status-fails\""
status_alert_case status-500 "printf '1 1\n' > \"\$state/status-fail-range\""
status_alert_case status-garbage "printf 'oops\n' > \"\$state/status-seq\""
status_alert_case status-bad-instant "status_line 4 yesterday 2026-12-11T10:00:00Z > \"\$state/status-seq\""

new_case status-chunked
status_line 4 null 2026-12-11T10:00:00Z > "$state/status-seq"
: > "$state/chunked"
run_check
verdict "status: a chunked answer is read like a plain one" "$([ "$rc" -eq 0 ] && [ "$(run_log | grep -c ' not-due ')" = 1 ] && [ "$(n_alerts)" = 0 ] && echo 0 || echo 1)"
hygiene status-chunked

new_case status-clears
: > "$state/status-fails"
run_check
rm -f "$state/status-fails"
run_check
verdict "status: a later good run clears the alert once" "$([ "$(alerts | grep -c ' CLEARED status')" = 1 ] && [ "$(n_alerts)" = 1 ] && echo 0 || echo 1)"
hygiene status-clears

# --- the post-check ---

postcheck_case() {
  # postcheck_case <name> <key> <setup command> [env...]: a stopped instance that starts and fails one part of the post-check
  local name=$1 key=$2 setup=$3
  shift 3
  new_case "$name"
  printf 'exited \n' > "$state/ps-seq"
  printf 'running healthy\n' > "$state/ps-after-start"
  eval "$setup"
  run_check "$@"
  verdict "$name: exactly one alert, $key" "$([ "$rc" -eq 0 ] && [ "$(n_alerts)" = 1 ] && alerts | grep -q " ALERT $key " && echo 0 || echo 1)"
  hygiene "$name"
}
postcheck_case suspended-task task "printf 'RES task SC_MasterTask suspended=1 started=100~5\nRES task SC_SCDailyTask suspended=0 started=100~9\n' > \"\$state/sys.1\""
verdict "a suspended task: one %SYS session only, so no heartbeat wait" "$([ "$(count_calls 'iris session IRIS -U %SYS')" = 1 ] && echo 0 || echo 1)"
postcheck_case suspended-daily task "printf 'RES task SC_MasterTask suspended=0 started=100~5\nRES task SC_SCDailyTask suspended=1 started=100~9\n' > \"\$state/sys.1\""
postcheck_case task-missing task "printf 'RES task SC_MasterTask suspended=0 started=100~5\nRES task SC_SCDailyTask missing\n' > \"\$state/sys.1\""
postcheck_case production-stopped items "printf 'RES production running=0 state=2\nRES item OcuDocket~Changes jobs=1\n' > \"\$state/sc.1\""
postcheck_case production-troubled items "printf 'RES production running=1 state=4\nRES item OcuDocket~Changes jobs=1\n' > \"\$state/sc.1\""
postcheck_case production-not-ours items "printf 'RES production running=0 state=1\nRES item OcuDocket~Changes jobs=1\n' > \"\$state/sc.1\""
postcheck_case production-unreadable items ": > \"\$state/sc.1\""
postcheck_case item-without-job items "printf 'RES production running=1 state=1\nRES item OcuDocket~Changes jobs=0\n' > \"\$state/sc.1\""
verdict "an item with no job is named" "$(alerts | grep -q 'OcuDocket Changes has no job' && echo 0 || echo 1)"
postcheck_case no-heartbeat heartbeat "printf '%s\n' \"\$ok_tasks\" > \"\$state/sys.2\"" DEMO_CHECK_POLL=1 DEMO_CHECK_BEAT=2
postcheck_case heartbeat-zero heartbeat "printf 'RES task SC_MasterTask suspended=0 started=0\nRES task SC_SCDailyTask suspended=0 started=100~9\n' > \"\$state/sys.2\"" DEMO_CHECK_POLL=1 DEMO_CHECK_BEAT=2
postcheck_case heartbeat-empty heartbeat ": > \"\$state/sys.2\"" DEMO_CHECK_POLL=1 DEMO_CHECK_BEAT=2

new_case heartbeat-late
printf 'exited \n' > "$state/ps-seq"
printf 'running healthy\n' > "$state/ps-after-start"
cp "$state/sys.1" "$state/sys.2"
printf '%s\n' "$moved_tasks" > "$state/sys.3"
run_check DEMO_CHECK_POLL=1 DEMO_CHECK_BEAT=6
verdict "a heartbeat that moves only on the second later read: no alert" "$(quiet && run_log | grep -q 'heartbeat moved' && echo 0 || echo 1)"
hygiene heartbeat-late

new_case post-clears
printf 'exited \n' > "$state/ps-seq"
printf 'running healthy\n' > "$state/ps-after-start"
printf 'RES task SC_MasterTask suspended=1 started=100~5\nRES task SC_SCDailyTask suspended=0 started=100~9\n' > "$state/sys.1"
run_check
printf 'exited \n' > "$state/ps-seq"
: > "$state/ps-count"
: > "$state/sys-count"
printf '%s\n' "$ok_tasks" > "$state/sys.1"
run_check
verdict "a start whose post-check passes clears the task alert once" "$([ "$(n_alerts)" = 1 ] && [ "$(alerts | grep -c ' CLEARED task')" = 1 ] && echo 0 || echo 1)"
hygiene post-clears

# --- a restore that fails ---

new_case reset-fails
status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
: > "$state/reset-fails"
run_check
verdict "reset.sh exits 1: alert restore with reset.sh's reason, no restored line, no post-check" "$([ "$(n_alerts)" = 1 ] && alerts | grep -q ' ALERT restore reset.sh failed: OcuDocket was not healthy' && ! has_line restored && ! has_line post-check && echo 0 || echo 1)"
hygiene reset-fails

new_case reset-no-move
status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
run_check
verdict "the reset number does not move: alert restore, no restored line" "$([ "$(n_alerts)" = 1 ] && alerts | grep -q ' ALERT restore ' && ! has_line restored && echo 0 || echo 1)"
hygiene reset-no-move

new_case reset-still-due
status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
status_line 5 2026-12-11T10:00:00Z 2026-12-11T10:00:30Z >> "$state/status-seq"
run_check
verdict "a new number with something still due: alert restore" "$([ "$(n_alerts)" = 1 ] && alerts | grep -q ' ALERT restore ' && ! has_line restored && echo 0 || echo 1)"
hygiene reset-still-due

new_case reset-then-press
status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
status_line 5 2026-12-11T10:05:00Z 2026-12-11T10:00:30Z >> "$state/status-seq"
run_check
verdict "a new number and a change made right after it (startsFreshAt later than serverTime): restored, the post-check, no alert" "$([ "$(count_calls '^reset')" = 1 ] && has_line restored && has_line post-check && quiet && echo 0 || echo 1)"
hygiene reset-then-press

new_case restore-retry
status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:00:00Z >> "$state/status-seq"
status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:00:00Z >> "$state/status-seq"
status_line 5 null 2026-12-11T10:00:20Z >> "$state/status-seq"
printf '2 3\n' > "$state/status-fail-range"
run_check
verdict "a status call that answers only on the third try after the restore: restored, no alert" "$([ "$(count_calls '^reset')" = 1 ] && has_line restored && quiet && echo 0 || echo 1)"
hygiene restore-retry

new_case start-retry
printf 'exited \n' > "$state/ps-seq"
printf 'running healthy\n' > "$state/ps-after-start"
printf '1 1\n' > "$state/status-fail-range"
run_check
verdict "a status call that fails once right after a start: read again in the same run, not-due, the post-check, no alert" "$([ "$rc" -eq 0 ] && has_line not-due && has_line post-check && quiet && echo 0 || echo 1)"
hygiene start-retry

# --- every key clears once, and can be raised again ---

new_case restore-clears
status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
status_line 4 null 2026-12-11T10:00:30Z >> "$state/status-seq"
status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:01:00Z >> "$state/status-seq"
: > "$state/reset-fails"
run_check
run_check
run_check
verdict "restore: one alert, one cleared line after a run with nothing due, a new alert when the restore fails again" "$([ "$(alerts | grep -c ' ALERT restore ')" = 2 ] && [ "$(alerts | grep -c ' CLEARED restore')" = 1 ] && echo 0 || echo 1)"
hygiene restore-clears

# again_started: the same case's next run starts the stopped container again, with the post-check's sessions counted from 1
again_started() {
  printf 'exited \n' > "$state/ps-seq"
  : > "$state/ps-count"
  : > "$state/sys-count"
  : > "$state/sc-count"
}

new_case items-clears
printf 'exited \n' > "$state/ps-seq"
printf 'running healthy\n' > "$state/ps-after-start"
printf 'RES production running=0 state=2\nRES item OcuDocket~Changes jobs=1\n' > "$state/sc.1"
run_check
again_started
printf '%s\n' "$ok_production" > "$state/sc.1"
run_check
verdict "items: one alert, then one cleared line once the production runs" "$([ "$(alerts | grep -c ' ALERT items ')" = 1 ] && [ "$(alerts | grep -c ' CLEARED items')" = 1 ] && echo 0 || echo 1)"
hygiene items-clears

new_case items-none
printf 'exited \n' > "$state/ps-seq"
printf 'running healthy\n' > "$state/ps-after-start"
printf 'RES production running=1 state=1\n' > "$state/sc.1"
run_check
verdict "a running production with no item that has a pool: alert items" "$([ "$(n_alerts)" = 1 ] && alerts | grep -q ' ALERT items .*no enabled OcuDocket item' && echo 0 || echo 1)"
hygiene items-none

new_case item-unreadable
printf 'exited \n' > "$state/ps-seq"
printf 'running healthy\n' > "$state/ps-after-start"
printf 'RES production running=1 state=1\nRES item unreadable\n' > "$state/sc.1"
run_check
verdict "an unreadable item list: alert items says so and names no item" "$([ "$(n_alerts)" = 1 ] && alerts | grep -q 'items could not be read' && ! alerts | grep -q 'unreadable has no job' && echo 0 || echo 1)"
hygiene item-unreadable

new_case heartbeat-clears
printf 'exited \n' > "$state/ps-seq"
printf 'running healthy\n' > "$state/ps-after-start"
printf '%s\n' "$ok_tasks" > "$state/sys.2"
run_check DEMO_CHECK_POLL=1 DEMO_CHECK_BEAT=2
again_started
printf '%s\n' "$moved_tasks" > "$state/sys.2"
run_check
verdict "heartbeat: one alert, then one cleared line once the last start moves" "$([ "$(alerts | grep -c ' ALERT heartbeat ')" = 1 ] && [ "$(alerts | grep -c ' CLEARED heartbeat')" = 1 ] && echo 0 || echo 1)"
hygiene heartbeat-clears

new_case instance-clears
: > "$state/ps-seq"
run_check
printf 'running healthy\n' > "$state/ps-seq"
: > "$state/ps-count"
run_check
verdict "instance: one alert for the missing container, one cleared line when it exists again" "$([ "$(alerts | grep -c ' ALERT instance ')" = 1 ] && [ "$(alerts | grep -c ' CLEARED instance')" = 1 ] && echo 0 || echo 1)"
hygiene instance-clears

# --- free space ---

new_case space
printf '%s\n' "$df_low" > "$state/df-out"
run_check
run_check
verdict "free space low on two runs: one ALERT space line" "$([ "$(alerts | grep -c ' ALERT space ')" = 1 ] && [ "$(run_log | grep -c ' alert space ')" = 1 ] && echo 0 || echo 1)"
printf '%s\n' "$df_ok" > "$state/df-out"
run_check
run_check
verdict "space above the threshold again: one CLEARED space line, none after" "$([ "$(alerts | grep -c ' CLEARED space')" = 1 ] && [ "$(n_alerts)" = 1 ] && echo 0 || echo 1)"
hygiene space

new_case space-env
printf '%s\n' "$df_low" > "$state/df-out"
printf 'DEMO_MIN_FREE_MB=5000\nDEMO_GATE_PASSWORD=GatePw0123456789abcdefg\nDEMO_MIN_FREE_MB=100\nOTHER=$(touch %s/sourced)\n' "$case_dir" > "$case_dir/demo/.env"
run_check
verdict "DEMO_MIN_FREE_MB=100, the last of its two lines in demo/.env: 1000 MB free is not low, the file is not sourced, its other lines are not printed" "$(quiet && [ ! -e "$case_dir/sourced" ] && ! printf '%s' "$out" | grep -q GatePw && ! grep -rq GatePw "$case_dir/demo/log" && echo 0 || echo 1)"
printf 'DEMO_MIN_FREE_MB=5000\n' > "$case_dir/demo/.env"
run_check
verdict "DEMO_MIN_FREE_MB=5000: 1000 MB free is low" "$([ "$(n_alerts)" = 1 ] && alerts | grep -q ' ALERT space ' && echo 0 || echo 1)"
hygiene space-env

new_case space-unreadable
: > "$state/df-out"
run_check
verdict "free space that cannot be read: alert space" "$([ "$(n_alerts)" = 1 ] && alerts | grep -q ' ALERT space ' && echo 0 || echo 1)"
hygiene space-unreadable

new_case space-unhealthy
printf 'running unhealthy\n' > "$state/ps-seq"
printf '%s\n' "$df_low" > "$state/df-out"
run_check
verdict "a running instance that is not healthy: the free space is read, and low space raises one ALERT space" "$([ "$(count_calls 'df -Pk')" = 1 ] && [ "$(n_alerts)" = 1 ] && alerts | grep -q ' ALERT space ' && has_line starting && [ "$(count_calls 'compose exec -T caddy')" = 0 ] && echo 0 || echo 1)"
hygiene space-unhealthy

new_case space-not-running
printf 'restarting \n' > "$state/ps-seq"
printf '%s\n' "$df_low" > "$state/df-out"
run_check
verdict "space is not read while the container is not running (restarting)" "$(quiet && [ "$(count_calls 'df -Pk')" = 0 ] && echo 0 || echo 1)"
hygiene space-not-running

# --- one run at a time ---

new_case livelock
mkdir -p "$case_dir/demo/state"
holder_start 60
printf '%s\n' "$holder" > "$case_dir/demo/state/host-check.lock"
run_check
kept=$(sed -n 1p "$case_dir/demo/state/host-check.lock")
kill "$holder" 2>/dev/null
wait "$holder" 2>/dev/null
verdict "a live lock held by a host check: skip, exit 0, nothing else, the holder's lock is kept" "$([ "$rc" -eq 0 ] && has_line skip && [ "$(run_log | wc -l | tr -d ' ')" = 1 ] && [ "$(other_compose_calls)" = 0 ] && [ "$kept" = "$holder" ] && echo 0 || echo 1)"
rm -f "$case_dir/demo/state/host-check.lock"
hygiene livelock

new_case deadlock
mkdir -p "$case_dir/demo/state"
sh -c 'exit 0' &
dead=$!
wait "$dead"
printf '%s\n' "$dead" > "$case_dir/demo/state/host-check.lock"
run_check
verdict "a dead lock is taken over: the run goes on and removes the lock" "$([ "$rc" -eq 0 ] && has_line not-due && ! has_line skip && quiet && echo 0 || echo 1)"
hygiene deadlock

new_case lock-after-failure
: > "$state/status-fails"
run_check
verdict "a failed run (status alert) leaves no lock" "$([ ! -e "$case_dir/demo/state/host-check.lock" ] && echo 0 || echo 1)"
hygiene lock-after-failure

new_case killed
printf 'running healthy\n' > "$state/ps-seq"
: > "$state/hang"
env -i PATH="$fake:/usr/bin:/bin" HOME="$case_dir" FAKE_DIR="$state" DEMO_CHECK_POLL=0 DEMO_CHECK_WAIT=2 DEMO_CHECK_BEAT=2 DEMO_INSTALL_WAIT=20 bash "$case_dir/demo/host-check.sh" >/dev/null 2>&1 </dev/null &
runner=$!
waited=0
while [ ! -e "$state/hanging" ] && [ "$waited" -lt 50 ]; do
  sleep 0.1
  waited=$((waited + 1))
done
lock_held=0
[ -e "$case_dir/demo/state/host-check.lock" ] && lock_held=1
kill -TERM "$runner" 2>/dev/null
wait "$runner" 2>/dev/null
rc=$?
out=""
verdict "a run ended by TERM while it holds the lock: exit 143 and the lock is gone" "$([ "$lock_held" = 1 ] && [ "$rc" -eq 143 ] && [ ! -e "$case_dir/demo/state/host-check.lock" ] && echo 0 || echo 1)"
hygiene killed

# --- the lock (DW-90) ---

new_case skips
mkdir -p "$case_dir/demo/state"
holder_start 120
put_state host-check.lock "$holder
"
skip_ok=1
i=1
while [ "$i" -le 29 ]; do
  run_check
  if [ "$rc" -ne 0 ] || [ "$(n_alerts)" != 0 ]; then skip_ok=0; fi
  i=$((i + 1))
done
verdict "29 runs that find the lock held log skip and raise nothing" "$([ "$skip_ok" = 1 ] && [ "$(run_log | grep -c ' skip ')" = 29 ] && [ "$(cat "$case_dir/demo/state/host-check.skips")" = 29 ] && echo 0 || echo 1)"
verdict "the skip path writes outside.json too: alerts 0 after 29 skips" "$([ "$(sig alerts)" = 0 ] && printf '%s' "$(sig written)" | grep -qE '^"[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z"$' && echo 0 || echo 1)"
run_check
verdict "the 30th run in a row that finds the lock held raises lock, once" "$([ "$rc" -eq 0 ] && [ "$(alerts | grep -c ' ALERT lock ')" = 1 ] && [ "$(cat "$case_dir/demo/state/host-check.skips")" = 30 ] && echo 0 || echo 1)"
verdict "the 30th skip writes outside.json with alerts 1: the key lock counts, and the file is mode 600" "$([ "$(sig alerts)" = 1 ] && [ "$(cat "$case_dir/demo/state/alerts.active")" = lock ] && ls -l "$case_dir/demo/state/outside.json" | grep -q '^-rw-------' && echo 0 || echo 1)"
run_check
verdict "the 31st run adds no second alert" "$([ "$(alerts | grep -c ' ALERT lock ')" = 1 ] && echo 0 || echo 1)"
kill "$holder" 2>/dev/null
wait "$holder" 2>/dev/null
run_check
verdict "the next run that takes the lock goes on, clears lock once and resets the count" "$([ "$rc" -eq 0 ] && has_line not-due && [ "$(alerts | grep -c ' CLEARED lock')" = 1 ] && [ ! -e "$case_dir/demo/state/host-check.skips" ] && echo 0 || echo 1)"
hygiene skips

new_case lock-other-process
mkdir -p "$case_dir/demo/state"
sleep 60 &
holder=$!
put_state host-check.lock "$holder
"
run_check
kill "$holder" 2>/dev/null
wait "$holder" 2>/dev/null
verdict "a lock held by a live process that is not a host check is taken over: the run goes on, no skip" "$([ "$rc" -eq 0 ] && has_line not-due && ! has_line skip && quiet && echo 0 || echo 1)"
hygiene lock-other-process

new_case lock-ps-fails
mkdir -p "$case_dir/demo/state"
sleep 60 &
holder=$!
put_state host-check.lock "$holder
"
: > "$state/ps-fails"
run_check
kill "$holder" 2>/dev/null
wait "$holder" 2>/dev/null
verdict "a live lock whose process ps cannot read is kept, not taken over: skip, nothing else" "$([ "$rc" -eq 0 ] && has_line skip && [ "$(run_log | wc -l | tr -d ' ')" = 1 ] && [ "$(other_compose_calls)" = 0 ] && echo 0 || echo 1)"
rm -f "$case_dir/demo/state/host-check.lock" "$state/ps-fails"
hygiene lock-ps-fails

# --- the restore back-off (DW-91) ---

new_case backoff
status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
: > "$state/reset-fails"
run_check
verdict "a restore that fails: alert restore, one reset.sh run, the back-off count is 10" "$([ "$(count_calls '^reset')" = 1 ] && [ "$(alerts | grep -c ' ALERT restore ')" = 1 ] && [ "$(cat "$case_dir/demo/state/restore.wait")" = 10 ] && echo 0 || echo 1)"
i=1
while [ "$i" -le 10 ]; do
  run_check
  i=$((i + 1))
done
verdict "the next 10 runs with a restore due log restore-wait with the runs that remain and do not run reset.sh" "$([ "$(count_calls '^reset')" = 1 ] && [ "$(run_log | grep ' restore-wait ' | sed 's/.* restore-wait \([0-9]*\) .*/\1/' | tr '\n' ' ')" = '9 8 7 6 5 4 3 2 1 0 ' ] && echo 0 || echo 1)"
verdict "the owed post-check ran once, in the first of those runs, and nothing else was raised" "$([ "$(run_log | grep -c ' post-check tasks')" = 1 ] && [ "$(n_alerts)" = 1 ] && echo 0 || echo 1)"
run_check
verdict "the 11th run after the failure tries again" "$([ "$(count_calls '^reset')" = 2 ] && [ "$(run_log | grep -c ' restore-wait ')" = 10 ] && [ "$(cat "$case_dir/demo/state/restore.wait")" = 10 ] && echo 0 || echo 1)"
hygiene backoff

new_case backoff-success
status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:01:00Z >> "$state/status-seq"
status_line 5 null 2026-12-11T10:01:20Z >> "$state/status-seq"
put_state restore.wait "1
"
run_check
run_check
verdict "a restore that succeeds after the back-off removes the count" "$([ "$(run_log | grep -c ' restore-wait ')" = 1 ] && [ "$(count_calls '^reset')" = 1 ] && has_line restored && [ ! -e "$case_dir/demo/state/restore.wait" ] && echo 0 || echo 1)"
hygiene backoff-success

new_case backoff-nothing-due
put_state restore.wait "5
"
run_check
verdict "a run with nothing due removes the back-off count" "$(has_line not-due && [ ! -e "$case_dir/demo/state/restore.wait" ] && echo 0 || echo 1)"
hygiene backoff-nothing-due

# --- the owed post-check (DW-92) ---

new_case late-status
printf 'exited \n' > "$state/ps-seq"
printf 'running healthy\n' > "$state/ps-after-start"
: > "$state/status-fails"
run_check DEMO_CHECK_POLL=1
verdict "a start whose status call does not answer: the status alert, the pending file stays, no post-check" "$([ "$rc" -eq 0 ] && has_line started && alerts | grep -q ' ALERT status ' && [ -e "$case_dir/demo/state/post-check.pending" ] && ! has_line post-check && echo 0 || echo 1)"
rm -f "$state/status-fails"
run_check
verdict "the first later run whose status call answers runs the post-check once and removes the file" "$([ "$rc" -eq 0 ] && [ "$(run_log | grep -c ' post-check tasks')" = 1 ] && [ ! -e "$case_dir/demo/state/post-check.pending" ] && alerts | grep -q ' CLEARED status' && echo 0 || echo 1)"
run_check
verdict "a run after that runs no post-check" "$([ "$(run_log | grep -c ' post-check tasks')" = 1 ] && echo 0 || echo 1)"
hygiene late-status

new_case pending-failed-restore
printf 'exited \n' > "$state/ps-seq"
printf 'running healthy\n' > "$state/ps-after-start"
status_line 4 2026-12-11T10:00:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
: > "$state/reset-fails"
run_check
verdict "a start, then a restore that fails: the pending file stays and no post-check runs" "$([ "$rc" -eq 0 ] && has_line started && alerts | grep -q ' ALERT restore ' && [ -e "$case_dir/demo/state/post-check.pending" ] && ! has_line post-check && echo 0 || echo 1)"
run_check
verdict "the next run reads the status call, waits out the restore and runs the owed post-check once" "$([ "$(run_log | grep -c ' post-check tasks')" = 1 ] && has_line restore-wait && [ ! -e "$case_dir/demo/state/post-check.pending" ] && echo 0 || echo 1)"
hygiene pending-failed-restore

new_case pending-seeded
put_state post-check.pending ""
run_check
verdict "a pending file and a status call that answers: one post-check, the file removed" "$([ "$(run_log | grep -c ' post-check tasks')" = 1 ] && [ ! -e "$case_dir/demo/state/post-check.pending" ] && has_line not-due && quiet && echo 0 || echo 1)"
hygiene pending-seeded

new_case pending-status-fails
put_state post-check.pending ""
: > "$state/status-fails"
run_check
verdict "a pending file and a status call that does not answer: no post-check, the file stays" "$(! has_line post-check && [ -e "$case_dir/demo/state/post-check.pending" ] && echo 0 || echo 1)"
hygiene pending-status-fails

# --- root ---

new_case root
echo 0 > "$state/uid"
rm -rf "$case_dir/demo/log" "$case_dir/demo/state"
run_check
verdict "run as root: one plain line, exit 1, nothing written, no docker call" "$([ "$rc" -eq 1 ] && [ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" = 1 ] && [ ! -e "$case_dir/demo/log" ] && [ ! -e "$case_dir/demo/state" ] && [ -z "$(calls)" ] && echo 0 || echo 1)"

# --- the cron environment and the shell ---

new_case env
run_check
verdict "runs with PATH=<fakes>:/usr/bin:/bin and no other variable, in $(bash --version | sed -n '1s/.*version \([0-9.]*\).*/bash \1/p')" "$([ "$rc" -eq 0 ] && has_line not-due && quiet && echo 0 || echo 1)"
hygiene env

new_case runlog-mode
mkdir -p "$case_dir/demo/log"
printf '2026-12-01T00:00:00Z not-due resetNumber=3 startsFreshAt=null serverTime=2026-12-01T00:00:00Z\n' > "$case_dir/demo/log/host-check.log"
chmod 644 "$case_dir/demo/log/host-check.log"
run_check
verdict "a run log that another shell created with mode 644 is set to 600, and its earlier lines are kept" "$(ls -l "$case_dir/demo/log/host-check.log" | grep -q '^-rw-------' && [ "$(run_log | grep -c ' not-due ')" = 2 ] && echo 0 || echo 1)"
hygiene runlog-mode

# the cron line as written: from the clone's folder under HOME, a relative path, stdout to nowhere, stderr to the run log
new_case cronhome/OcuDocket
mkdir -p "$case_dir/demo/log"
cron_cmd=$(grep -vE '^[[:space:]]*(#|$)' "$root/demo/host-check.cron" | sed 's/^\([^ ]* \)\{5\}//')
out=$(cd / && env -i PATH="$fake:/usr/bin:/bin" HOME="$tmp/cronhome" FAKE_DIR="$state" DEMO_CHECK_POLL=0 DEMO_CHECK_WAIT=2 DEMO_CHECK_BEAT=2 /bin/sh -c "$cron_cmd" 2>&1 </dev/null)
rc=$?
verdict "the cron line as written: exit 0, nothing on stdout, one not-due line in the clone's run log (mode 600), nothing written beside the clone" "$([ "$rc" -eq 0 ] && [ -z "$out" ] && [ "$(run_log | grep -c ' not-due ')" = 1 ] && [ ! -e "$tmp/cronhome/demo" ] && ls -l "$case_dir/demo/log/host-check.log" | grep -q '^-rw-------' && quiet && echo 0 || echo 1)"
out=$(run_log)
hygiene cronhome

[ "$fails" -eq 0 ]
