#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.4): demo/host-check.sh against a fake docker, a fake id, a fake date and a fake reset.sh, run from a
# scratch copy of the tree under `env -i PATH=<fakes>:/usr/bin:/bin`, the way cron runs it. Pins:
#   - the host signal (Story 18.6): every run writes demo/state/outside.json, the skip path included, by a rename, with mode 600, the
#     number of active keys as `alerts` (the 30th skip counts `lock`) and the gateway fields from the log and the start time the fake
#     docker answers; a log read that fails gives null gateway fields and a run of 0 and still writes the file; a signal step that
#     fails leaves the earlier file and no temporary file; no new log action word and no line or alert for the file; a failing log
#     read run 48 times, 8 at a time, exits 0 and prints only what it logs; a read's launch prints nothing on stderr (an output file
#     that cannot be opened), and on macOS neither do 4000 launches under load (bash 3.2's job-control race);
# Needs bash, python3 and the standard tools; no Docker. Prints one PASS or FAIL line per case (SKIP for the load row off macOS); on
# macOS that row keeps every core busy for about 30 s.
# The file is one of three that share demo-host-check-lib.sh (the fakes, new_case, run_check, verdict, hygiene and the helpers every case
# uses): demo-host-check.test.sh, demo-host-check-install.test.sh and demo-host-check-signal.test.sh.
set -u

. "$(cd "$(dirname "$0")" && pwd)/demo-host-check-lib.sh"

# --- the host signal (Story 18.6) ---

gw_entry() { # <ts> <status> [refused]
  printf '{"level":"info","ts":%s,"logger":"http.log.access.log0","msg":"handled request","request":{"method":"GET","uri":"/f"},"status":%s,"resp_headers":{%s}}\n' "$1" "$2" "${3:+\"X-Ocudocket-Proxy\":[\"refused\"]}"
}
new_signal_case() {
  new_case "$1"
  printf '2026-12-11T10:00:00Z\n' > "$state/date"
  printf '2026-12-03T01:02:03.456789012Z\n' > "$state/gateway-started"
  {
    gw_entry 1796000000.5 200
    gw_entry 1796000600.1 503
    gw_entry 1796000650 403 refused
    gw_entry 1796001200 502
    printf 'not json\n'
  } > "$state/gateway-log"
}

new_signal_case signal
printf '%s\n' "$df_low" > "$state/df-out"
run_check
verdict "a run writes outside.json: written is its stamp, alerts the active keys (space), the gateway fields come from the log and the start time" "$([ "$rc" -eq 0 ] && [ "$(sig written)" = '"2026-12-11T10:00:00Z"' ] && [ "$(sig alerts)" = 1 ] && [ "$(cat "$case_dir/demo/state/alerts.active")" = space ] && [ "$(sig gatewayStartedAt)" = '"2026-12-03T01:02:03Z"' ] && [ "$(sig weatherLastOk)" = '"2026-11-30T00:53:20Z"' ] && [ "$(sig weatherFailedRun)" = 2 ] && [ "$(sig weatherFailedSince)" = '"2026-11-30T01:03:20Z"' ] && echo 0 || echo 1)"
verdict "outside.json is mode 600, holds exactly the six keys, and no temporary file is left" "$(ls -l "$case_dir/demo/state/outside.json" | grep -q '^-rw-------' && [ "$(python3 -I -c 'import json, sys; print(" ".join(sorted(json.load(open(sys.argv[1])))))' "$case_dir/demo/state/outside.json")" = "alerts gatewayStartedAt weatherFailedRun weatherFailedSince weatherLastOk written" ] && [ -z "$(ls "$case_dir/demo/state" | grep 'outside.json.')" ] && echo 0 || echo 1)"
verdict "the log read is the gateway's, 24 hours, with no prefix and no color, and the start time is read from its container" "$([ "$(count_calls 'compose logs --no-color --no-log-prefix --since 24h gateway')" = 1 ] && [ "$(count_calls 'compose ps -q gateway')" = 1 ] && [ "$(count_calls 'inspect -f {{.State.StartedAt}} cid0001')" = 1 ] && echo 0 || echo 1)"
verdict "writing the signal logs no line and raises no alert of its own" "$(! run_log | grep -qi 'outside\|signal' && ! alerts | grep -qi 'outside\|signal' && [ "$(n_alerts)" = 1 ] && echo 0 || echo 1)"
hygiene signal

new_signal_case signal2
printf '%s\n' "$df_low" > "$state/df-out"
run_check
alerts_raised=$(sig alerts)
printf '%s\n' "$df_ok" > "$state/df-out"
run_check
ino_before=$(ls -i "$case_dir/demo/state/outside.json" | awk '{ print $1 }')
run_check
verdict "the next run rewrites the file by a rename (a new inode) and its alerts follow the cleared key (1, then 0)" "$([ "$alerts_raised" = 1 ] && [ "$(ls -i "$case_dir/demo/state/outside.json" | awk '{ print $1 }')" != "$ino_before" ] && [ "$(sig alerts)" = 0 ] && echo 0 || echo 1)"
hygiene signal2

new_signal_case signalfail
: > "$state/logs-fails"
run_check
verdict "a failing log read: exit 0, the file is still written, the gateway fields are null and the run is 0" "$([ "$rc" -eq 0 ] && [ "$(sig written)" = '"2026-12-11T10:00:00Z"' ] && [ "$(sig gatewayStartedAt)" = null ] && [ "$(sig weatherLastOk)" = null ] && [ "$(sig weatherFailedRun)" = 0 ] && [ "$(sig weatherFailedSince)" = null ] && quiet && echo 0 || echo 1)"
hygiene signalfail

# The failing log read, run 48 times (8 at a time, so the machine is busy) through run_check: each run exits 0 after the failing read
# alone (no container-id read follows it) and leaves nothing on its stdout that it did not log, as the hygiene row checks. This row
# pins that contract on the real path; it shows the shell's job-control race only by chance (the next row pins the silenced launch).
race_bad=""
race_seen=""
race_pids=""
race_round=0
while [ "$race_round" -lt 6 ]; do
  race_i=0
  while [ "$race_i" -lt 8 ]; do
    race_n="sigrace-$race_round-$race_i"
    new_signal_case "$race_n"
    : > "$state/logs-fails"
    (run_check; printf '%s\n' "$out" > "$tmp/$race_n.out"; echo "$rc" > "$tmp/$race_n.rc") &
    race_pids="$race_pids $!"
    race_i=$((race_i + 1))
  done
  for race_p in $race_pids; do wait "$race_p"; done
  race_pids=""
  race_i=0
  while [ "$race_i" -lt 8 ]; do
    race_n="sigrace-$race_round-$race_i"
    race_log=$(cat "$tmp/$race_n/demo/log/host-check.log" 2>/dev/null)
    race_out=$(cat "$tmp/$race_n.out")
    if [ -z "$race_log" ] || [ "$race_out" != "$race_log" ] || [ "$(cat "$tmp/$race_n.rc" 2>/dev/null)" != 0 ] || ! grep -q 'compose logs' "$tmp/$race_n-state/calls" || grep -q 'compose ps -q gateway' "$tmp/$race_n-state/calls"; then
      race_bad="$race_bad $race_n"
      if [ -z "$race_seen" ]; then race_seen=$(not_logged "$race_out" "$tmp/$race_n/demo/log/host-check.log"); fi
    fi
    race_i=$((race_i + 1))
  done
  race_round=$((race_round + 1))
done
if [ -z "$race_bad" ]; then pass "a failing log read, 48 runs 8 at a time: each exits 0 after the failing read alone, and its stdout is exactly the lines it logged"; else fail "a failing log read, 48 runs 8 at a time: a run failed in:$race_bad (first stdout lines not in its log: $race_seen)"; fi

# bounded_read, taken from demo/host-check.sh and run under the shell cron uses (env -i PATH=/usr/bin:/bin bash): its launch prints
# nothing on stderr, whatever the shell or the read reports while the read starts. A read whose output file is in a missing folder
# reports that from the forked read before the read's own 2>/dev/null applies, the route bash 3.2's job-control message (a failed
# setpgid) takes, so this row is red in every run, on every shell, when the launch is not silenced. Its status is 1.
cat > "$tmp/readfail" <<'EOS'
#!/bin/bash
if [ -f /nonexistent ]; then :; fi
exit 1
EOS
chmod +x "$tmp/readfail"
cat > "$tmp/readloop.sh" <<'EOS'
#!/bin/bash
# readloop.sh <host-check.sh> <output file> <launches> <command>: runs that script's bounded_read <launches> times and prints the
# number of statuses other than 1.
read_wait=5
read_pid=""
eval "$(sed -n '/^kill_group() {/,/^}/p' "$1")"
eval "$(sed -n '/^bounded_read() {/,/^}/p' "$1")"
n=0
rcs=0
while [ "$n" -lt "$3" ]; do
  bounded_read "$2" "$4"
  if [ "$?" -ne 1 ]; then rcs=$((rcs + 1)); fi
  n=$((n + 1))
done
echo "$rcs"
EOS
launch_rcs=$(env -i PATH=/usr/bin:/bin bash "$tmp/readloop.sh" "$root/demo/host-check.sh" "$tmp/no-such-folder/read.out" 1 "$tmp/readfail" 2> "$tmp/readlaunch.err" </dev/null)
launch_err=$(head -n 3 "$tmp/readlaunch.err" | tr '\n' '|' | cut -c1-300)
if [ -z "$launch_err" ] && [ "$launch_rcs" = 0 ]; then pass "bounded_read: a launch whose output file cannot be opened prints nothing on stderr, status 1"; else fail "bounded_read: the launch printed on stderr or its status was not 1 (stderr: ${launch_err:-none}; statuses other than 1: ${launch_rcs:-none})"; fi

# On macOS only (bash 3.2's job control; ci.yml's Ubuntu runners have no such race): 16 workers at 250 launches each (4000) of a read
# that ends at once, with 16 busy loops on the machine, print nothing on stderr and every status is 1. A failed setpgid in the forked
# read is a race, so a lost guard shows here in some runs and not in others. The busy loops end when this file's shell does.
if [ "$(uname -s)" = Darwin ]; then
  burners=""
  workers=""
  b=0
  while [ "$b" -lt 16 ]; do
    (while kill -0 $$ 2>/dev/null; do :; done) &
    burners="$burners $!"
    stress_pids="$stress_pids $!"
    b=$((b + 1))
  done
  w=0
  while [ "$w" -lt 16 ]; do
    env -i PATH=/usr/bin:/bin bash "$tmp/readloop.sh" "$root/demo/host-check.sh" /dev/null 250 "$tmp/readfail" > "$tmp/readstress-$w.rc" 2> "$tmp/readstress-$w.err" </dev/null &
    workers="$workers $!"
    stress_pids="$stress_pids $!"
    w=$((w + 1))
  done
  for w in $workers; do wait "$w"; done
  kill $burners 2>/dev/null
  for b in $burners; do wait "$b" 2>/dev/null; done
  stress_pids=""
  stress_rc_files=$(grep -l . "$tmp"/readstress-*.rc 2>/dev/null | grep -c .)
  stress_noise=$(cat "$tmp"/readstress-*.err | grep -c .)
  stress_seen=$(cat "$tmp"/readstress-*.err | head -n 3 | tr '\n' '|' | cut -c1-300)
  stress_rcs=$(cat "$tmp"/readstress-*.rc | awk '{ s += $1 } END { print s + 0 }')
  if [ "$stress_noise" -eq 0 ] && [ "$stress_rcs" -eq 0 ] && [ "$stress_rc_files" -eq 16 ]; then pass "bounded_read, 4000 launches of a read that ends at once under load: nothing on stderr, every status 1"; else fail "bounded_read under load: $stress_noise noise lines, $stress_rcs statuses other than 1 and $stress_rc_files of 16 workers finished, in 4000 launches (first lines: ${stress_seen:-none})"; fi
else
  echo "SKIP bounded_read under load: the job-control race is macOS's bash 3.2's; the row above pins the silenced launch on this shell"
fi

new_signal_case signalnostart
: > "$state/gateway-started"
run_check
verdict "a container with no start time: gatewayStartedAt is null, the log's fields stay" "$([ "$(sig gatewayStartedAt)" = null ] && [ "$(sig weatherFailedRun)" = 2 ] && echo 0 || echo 1)"
hygiene signalnostart

new_signal_case signalstopped
printf 'exited \n' > "$state/ps-seq"
printf 'running healthy\n' > "$state/ps-after-start"
run_check
verdict "a run that starts a stopped container writes the file at its end" "$([ "$rc" -eq 0 ] && has_line started && [ "$(sig weatherFailedRun)" = 2 ] && echo 0 || echo 1)"
hygiene signalstopped

new_signal_case signalbroken
run_check
signal_before=$(cat "$case_dir/demo/state/outside.json" 2>/dev/null)
printf '2026-12-11T10:05:00Z\n' > "$state/date"
printf 'import sys\nsys.exit(2)\n' > "$case_dir/demo/host-signal.py"
run_check
verdict "a signal step that fails: exit 0, no line or alert of its own, no outside.json.<PID> left, and the earlier file kept" "$([ "$rc" -eq 0 ] && [ -n "$signal_before" ] && [ "$(cat "$case_dir/demo/state/outside.json")" = "$signal_before" ] && [ -z "$(ls "$case_dir/demo/state" | grep 'outside.json.')" ] && ! run_log | grep -qi 'outside\|signal' && quiet && echo 0 || echo 1)"
hygiene signalbroken

# hung_gone: succeeds when the fake docker of a hang case and the sleep below it are both gone (a timed-out read is killed with its children).
hung_gone() {
  local a b n
  [ -s "$state/hang-pids" ] || return 1
  while read -r a b; do
    n=0
    # a killed process is gone once its parent has collected it, which can take a moment
    while { kill -0 "$a" 2>/dev/null || kill -0 "$b" 2>/dev/null; } && [ "$n" -lt 30 ]; do
      sleep 0.1
      n=$((n + 1))
    done
    if kill -0 "$a" 2>/dev/null || kill -0 "$b" 2>/dev/null; then return 1; fi
  done < "$state/hang-pids"
  return 0
}

# A Docker read that does not answer: each of the three reads of the signal is cut off after DEMO_CHECK_READ seconds, the gateway
# fields are null and the run is 0, the file is still written, the run ends long before the fake's 6 s, and the hung fake and its sleep are killed.
for hang in logs-hang psq-hang inspect-hang; do
  new_signal_case "signal-$hang"
  : > "$state/$hang"
  began=$SECONDS
  run_check DEMO_CHECK_READ=1
  took=$((SECONDS - began))
  verdict "$hang: the run ends within the limit (took $took s), exit 0, the file is written, the gateway fields are null and the run is 0" "$([ "$rc" -eq 0 ] && [ "$took" -lt 5 ] && [ "$(sig written)" = '"2026-12-11T10:00:00Z"' ] && [ "$(sig gatewayStartedAt)" = null ] && [ "$(sig weatherLastOk)" = null ] && [ "$(sig weatherFailedRun)" = 0 ] && [ "$(sig weatherFailedSince)" = null ] && [ -z "$(ls "$case_dir/demo/state" | grep 'outside.json.')" ] && hung_gone && quiet && echo 0 || echo 1)"
  hygiene "signal-$hang"
done

new_signal_case signal-skip-hang
mkdir -p "$case_dir/demo/state"
holder_start 120
put_state host-check.lock "$holder
"
: > "$state/logs-hang"
began=$SECONDS
run_check DEMO_CHECK_READ=1
took=$((SECONDS - began))
kill "$holder" 2>/dev/null
wait "$holder" 2>/dev/null
verdict "the skip path with a Docker that does not answer: the run ends within the limit (took $took s), logs skip, writes the file with null gateway fields" "$([ "$rc" -eq 0 ] && [ "$took" -lt 5 ] && has_line skip && [ "$(sig written)" = '"2026-12-11T10:00:00Z"' ] && [ "$(sig gatewayStartedAt)" = null ] && [ "$(sig weatherFailedRun)" = 0 ] && [ -z "$(ls "$case_dir/demo/state" | grep 'outside.json.')" ] && hung_gone && quiet && echo 0 || echo 1)"
rm -f -- "$case_dir/demo/state/host-check.lock"
hygiene signal-skip-hang

new_signal_case signal-read-default
run_check
verdict "a read that answers in time is not cut off (the default limit): the gateway fields come from the log" "$([ "$rc" -eq 0 ] && [ "$(sig weatherFailedRun)" = 2 ] && [ "$(sig gatewayStartedAt)" = '"2026-12-03T01:02:03Z"' ] && echo 0 || echo 1)"
hygiene signal-read-default

# The default limit, and 0 meaning the default: a log read that hangs 20 s is cut off after 10 s, well before it would end.
new_signal_case signal-read-zero
: > "$state/logs-hang"
printf '20\n' > "$state/hang-secs"
began=$SECONDS
run_check DEMO_CHECK_READ=0
took=$((SECONDS - began))
verdict "DEMO_CHECK_READ=0 means the default 10 s: a read that hangs 20 s is cut off (the run took $took s), the gateway fields are null" "$([ "$rc" -eq 0 ] && [ "$took" -ge 10 ] && [ "$took" -lt 18 ] && [ "$(sig gatewayStartedAt)" = null ] && [ "$(sig weatherFailedRun)" = 0 ] && hung_gone && quiet && echo 0 || echo 1)"
hygiene signal-read-zero

# A run stopped by TERM while a read of the signal hangs: exit 143, the hung read and its sleep are killed, and no temporary file
# of the signal is left in demo/state.
new_signal_case signal-term-hang
: > "$state/logs-hang"
env -i PATH="$fake:/usr/bin:/bin" HOME="$case_dir" FAKE_DIR="$state" DEMO_CHECK_POLL=0 DEMO_CHECK_WAIT=2 DEMO_CHECK_BEAT=2 DEMO_INSTALL_WAIT=20 DEMO_CHECK_READ=30 bash "$case_dir/demo/host-check.sh" >"$tmp/term-hang.out" 2>&1 </dev/null &
runner=$!
waited=0
while [ ! -s "$state/hang-pids" ] && [ "$waited" -lt 50 ]; do
  sleep 0.1
  waited=$((waited + 1))
done
read_hung=0
[ -s "$state/hang-pids" ] && read_hung=1
kill -TERM "$runner" 2>/dev/null
wait "$runner" 2>/dev/null
rc=$?
out=$(cat "$tmp/term-hang.out")
verdict "a run stopped by TERM while a signal read hangs: exit 143, the hung read is killed, no temporary file of the signal left" "$([ "$read_hung" = 1 ] && [ "$rc" -eq 143 ] && hung_gone && [ -z "$(ls "$case_dir/demo/state" | grep 'outside.json')" ] && echo 0 || echo 1)"
hygiene signal-term-hang

[ "$fails" -eq 0 ]
