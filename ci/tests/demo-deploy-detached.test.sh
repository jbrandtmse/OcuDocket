#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.11, DW-333): `bash demo/deploy.sh --config <file> update` runs the update detached on the host, against the
# fakes of demo-deploy-lib.sh. The tree and the configuration are put beside the deploy folder, one ssh call (update-start) launches the
# runner (`deploy-host.sh update-run`, no terminal, its output in demo/log/update-run.log) and deploy.sh follows it with short
# update-follow calls. The drop is a fake ssh that exits 255 on a follow call, the death is a runner (and the processes of its step) killed
# by their PIDs, the fake install waits on a file the test removes, and every wait is on a PID, a file or demo/state/update.run, never on a
# process name. Pins:
#   - a session that drops: exit 2 with one line that says so; the runner is alive, named deploy-host.sh update-run, and goes on to its
#     end; the next run reports the result, runs the proxy wait and the exposure check (one each) and starts nothing; a run after that
#     refuses as for any package already on the host;
#   - a runner that is alive when the next run starts is followed to its end, with one update-start in all;
#   - an unreported result of another package with the same deploy-host.sh is reported as that package's (exit 1, no label, no exposure
#     check, nothing started), and the run after it installs this package;
#   - a runner that dies while deploy.sh follows it: the follow prints `unfinished <step>` itself, closes the update and exits 1;
#   - a runner that died: the next run prints `unfinished <step>` and exits 1. Not switched: the earlier package is put back (files, tags,
#     copy, hold, lock) and cron is on. Switched: the new package keeps serving, its label is written, the hold and the lock are gone and
#     cron is on. The evidence (the copy, the tag marker) is still there when update-begin refuses an earlier update's remains;
#   - a session that drops at update-start (before the runner starts): exit 2 with one line that says so, and the deploy folder, the
#     crontab and the label as they were;
#   - the files: demo/state/update.run and demo/log/update-run.log are mode 600 and the deploy user's, the staged configure.env is mode 600
#     when the runner is started and gone after it ended, and update.run holds pid, sha, step, result and reported.
# Needs bash, git, python3, rsync and the standard tools; no Docker, no network. Prints one PASS or FAIL line per case.
set -u
. "$(cd "$(dirname "$0")" && pwd)/demo-deploy-lib.sh"

run_state() { sed -n "s/^$1=//p" "$dep/demo/state/update.run" 2>/dev/null | head -n 1; }
# wait_until <seconds> <command...>: polls every 0.2 s; succeeds when the command does.
wait_until() {
  local n=$(($1 * 5))
  shift
  while [ "$n" -gt 0 ]; do
    if "$@"; then return 0; fi
    /bin/sleep 0.2
    n=$((n - 1))
  done
  return 1
}
result_is_final() { case $(run_state result) in done | fell-back | failed) return 0 ;; esac; return 1; }
result_is() { [ "$(run_state result)" = "$1" ]; }
gone() { ! kill -0 "$1" 2>/dev/null; }
# descendants <pid>: the pid and every process below it.
descendants() {
  local p=$1 k
  echo "$p"
  for k in $(pgrep -P "$p" 2>/dev/null); do descendants "$k"; done
}
holders() { ps -ax -o args= | grep -F -- "$home/" | grep -c "[d]eploy-host.sh update-hold"; }

# fake_ssh <name> <state>: a fake ssh in $c/<name> that behaves as the real fake, except that it exits 255 without running the command
# when the command names the step in <drop-step> and the call is the <n>th of that step (<n> is in the file drop-at of the fake's state).
fake_ssh() {
  mkdir -p "$c/$1"
  cp "$fake"/* "$c/$1/"
  cat > "$c/$1/ssh" <<EOS
#!/bin/sh
step=\$(cat "\$FAKE_DIR/drop-step" 2>/dev/null)
if [ -n "\$step" ]; then
  case "\$*" in
    *"\$step"*)
      n=\$(cat "\$FAKE_DIR/drop-n" 2>/dev/null || echo 0)
      n=\$((n + 1))
      echo "\$n" > "\$FAKE_DIR/drop-n"
      if [ "\$n" -eq "\$(cat "\$FAKE_DIR/drop-at")" ]; then
        printf 'ssh %s\n' "\$*" >> "\$CALLS"
        exit 255
      fi
      ;;
  esac
fi
case "\$*" in
  *update-start*)
    for f in "\$FAKE_HOME"/OcuDocket.update/*/configure.env; do
      [ -f "\$f" ] && { stat -c %a "\$f" 2>/dev/null || stat -f %Lp "\$f"; } > "\$FAKE_DIR/configure-mode"
    done
    ;;
esac
exec $fake/ssh "\$@"
EOS
  chmod +x "$c/$1/ssh"
}
# deploy_with <fake folder> <args...>: deploy.sh with that fake folder first in the PATH; sets out and rc.
deploy_with() {
  local f=$1
  shift
  out=$(cd / && env PATH="$f:$PATH" FAKE_DIR="$fdir" FAKE_HOME="$home" CALLS="$calls" TMPDIR="$tmp" DEMO_UPDATE_POLL=1 DEMO_DEPLOY_TEST_RESOLVER="$fake/resolve" DEMO_DEPLOY_TEST_EXPOSURE="$fake/exposure" \
    bash "$root/demo/deploy.sh" --config "$conf" "$@" 2>&1 </dev/null)
  rc=$?
}

# running_case <name>: a first deploy that succeeded, then a changed class in the tree.
running_case() {
  new_case "$1"
  printf '0 5 * * * /usr/local/bin/other-job\n' > "$fdir/crontab"
  touch -t 202001010000 "$tree/src/a.cls"
  deploy --from "$tree" up
  if [ "$rc" -ne 0 ]; then printf '%s\n' "$out" | tail -n 8; fi
  first_label=$(label_of)
  first_digest=$(digest_of)
  echo 'DEMO_VOLUME=ocudocket_durable_20261203040000' >> "$dep/.env"
  echo 'two' > "$tree/src/a.cls"
  n_before=$(wc -l < "$calls" | tr -d ' ')
  folder_before=$(synced_sum "$dep")
}
# drop_case <name> <sleep> [switches]: a running case whose install takes <sleep> seconds (after it switched to the new volume, with the
# third argument), then waits until the test removes demo-deploy-lib.sh's install-now-hold file, and whose second follow call is dropped.
drop_case() {
  running_case "$1"
  echo "$2" > "$fdir/install-now-sleep"
  : > "$fdir/install-now-hold"
  if [ "${3:-}" = switches ]; then : > "$fdir/install-now-switches"; fi
  fake_ssh fakedrop
  echo update-follow > "$fdir/drop-step"
  echo 2 > "$fdir/drop-at"
  deploy_with "$c/fakedrop" --from "$tree" update
  drop_rc=$rc
  drop_out=$out
  runner_pid=$(run_state pid)
}

# =====================================================================================================================
# 1. A session that drops
# =====================================================================================================================

drop_case dropped 0
check "a session that drops during the install: exit 2 and one line that says the session dropped and the update goes on" bash -c '
  [ "$1" = 2 ] && [ "$(printf "%s\n" "$2" | grep -c "^deploy: the session dropped; the update continues on the host")" = 1 ]' _ "$drop_rc" "$drop_out"
check "the runner is alive when deploy.sh has gone, its command line names deploy-host.sh update-run, and update.run says running" bash -c '
  kill -0 "$1" 2>/dev/null && ps -p "$1" -o args= | grep -q "deploy-host.sh update-run" && [ "$2" = running ]' _ "$runner_pid" "$(run_state result)"
rm -f -- "$fdir/install-now-hold"
check "the runner ends by itself with result done" wait_until 40 result_is done
check "update.run holds pid, sha (12 hex), step, result and reported; it and update-run.log are mode 600 and the deploy user's" bash -c '
  f=$1/demo/state/update.run; l=$1/demo/log/update-run.log
  grep -qE "^pid=[0-9]+$" "$f" && grep -qE "^sha=[0-9a-f]{12}$" "$f" && grep -qx "step=done" "$f" && grep -qx "result=done" "$f" && grep -qE "^reported=[01]$" "$f" \
  && [ "$(stat -c %a "$f" 2>/dev/null || stat -f %Lp "$f")" = 600 ] && [ "$(stat -c %a "$l" 2>/dev/null || stat -f %Lp "$l")" = 600 ] \
  && [ "$(stat -c %U "$f" 2>/dev/null || stat -f %Su "$f")" = "$2" ] && [ "$(stat -c %U "$l" 2>/dev/null || stat -f %Su "$l")" = "$2" ]' _ "$dep" "$me"
check "the staged configuration was mode 600 when the runner started, and it is gone now" bash -c '[ "$(cat "$1/configure-mode")" = 600 ] && ! ls "$2"/OcuDocket.update/*/configure.env >/dev/null 2>&1' _ "$fdir" "$home"
check "the update ran to its end with no deploy.sh: the label is the new package's, the new files serve, cron is on, no hold or lock is left" bash -c '
  [ "$1" != "$2" ] && [ -n "$1" ] && [ "$(cat "$3/src/a.cls")" = two ] && [ "$4" = 1 ] && [ ! -e "$3/demo/state/update.hold" ] && [ ! -e "$3/demo/state/host-check.lock" ] && [ "$5" = 0 ]' _ "$(digest_of)" "$first_digest" "$dep" "$(cron_lines)" "$(holders)"
n_exposure=$(grep -c '^exposure' "$calls")
n_start=$(grep -c 'update-start' "$calls")
n_before=$(wc -l < "$calls" | tr -d ' ')
deploy --from "$tree" update
after_calls
check "the next update run reports the finished update: exit 0, the runner's steps in its output, the proxy wait and the exposure check once each" bash -c '
  [ "$1" = 0 ] && printf "%s\n" "$2" | grep -q "step end [0-9]* s" && printf "%s\n" "$2" | grep -q "^deploy: label " && [ "$(grep -c "^exposure" "$3")" = 1 ] && grep -q "^curl proxy-wait" "$3"' _ "$rc" "$out" "$c/calls-update"
check "the next run starts nothing: no update-start, no sync of the folder, no crontab write" bash -c '! grep -qE "update-start|^rsync |^crontab-write" "$1"' _ "$c/calls-update"
check "the result is reported once: update.run says reported=1, and a run after that refuses as for a package already on the host" bash -c '
  [ "$1" = 1 ] && [ "$2" = 1 ] && [ "$3" = 1 ] && [ "$4" = 1 ]' _ "$(run_state reported)" "$n_start" "$(( $(grep -c '^exposure' "$calls") - n_exposure ))" "$(if deploy --from "$tree" update; [ "$rc" = 1 ] && printf '%s\n' "$out" | grep -q 'the host already runs this package'; then echo 1; else echo 0; fi)"

# =====================================================================================================================
# 2. A runner that is alive when the next run starts
# =====================================================================================================================

drop_case alive 0
check "the first run dropped (exit 2) with the runner alive" bash -c '[ "$1" = 2 ] && kill -0 "$2" 2>/dev/null' _ "$drop_rc" "$runner_pid"
after_calls_start=$(wc -l < "$calls" | tr -d ' ')
# the install ends only once the next run has made its first follow call, so that run finds the runner alive
(
  wait_until 60 sh -c 'tail -n +$(($1 + 1)) "$2" | grep -q update-follow' _ "$after_calls_start" "$calls"
  rm -f -- "$fdir/install-now-hold"
) &
releaser=$!
deploy --from "$tree" update
wait "$releaser"
tail -n +$((after_calls_start + 1)) "$calls" > "$c/calls-second"
check "a run that finds the runner alive follows it to its end: exit 0, one line that says so, the runner's lines, the exposure check once" bash -c '
  [ "$1" = 0 ] && printf "%s\n" "$2" | grep -q "^deploy: an update is under way on the host (step [a-z]*): following it" && printf "%s\n" "$2" | grep -q "step end [0-9]* s" \
  && [ "$(grep -c "^exposure" "$3")" = 1 ]' _ "$rc" "$out" "$c/calls-second"
check "one update-start in all, and the new package is on the host with cron on" bash -c '[ "$(grep -c "update-start" "$1")" = 1 ] && [ "$(cat "$2/src/a.cls")" = two ] && [ "$3" = 1 ]' _ "$calls" "$dep" "$(cron_lines)"

# An unreported result of another package: the next run of a package whose deploy-host.sh is the same (so is its staged name) reports
# that result as the other package's and installs nothing; the run after it installs this package.
drop_case otherpkg 0
rm -f -- "$fdir/install-now-hold"
check "the other package's runner ends by itself with result done" wait_until 40 result_is done
other_digest=$(digest_of)
echo 'three' > "$tree/src/a.cls"
n_before=$(wc -l < "$calls" | tr -d ' ')
deploy --from "$tree" update
after_calls
check "a run of another package with the same deploy-host.sh reports the earlier package's result: exit 1, one line, no label, no exposure check, no start" bash -c '
  [ "$1" = 1 ] && [ "$(printf "%s\n" "$2" | grep -c "^deploy: an update of another package ([^)]*) finished on the host[.] Run update again for this package")" = 1 ] \
  && ! printf "%s\n" "$2" | grep -qE "^deploy: label [^,]*$" && ! grep -qE "^exposure|update-start" "$3" && [ "$(cat "$4/src/a.cls")" = two ]' _ "$rc" "$out" "$c/calls-update" "$dep"
deploy --from "$tree" update
check "the run after it installs this package: exit 0, the new files and a new digest" bash -c '
  [ "$1" = 0 ] && [ "$(cat "$2/src/a.cls")" = three ] && [ -n "$3" ] && [ "$3" != "$4" ] && [ "$3" != "$5" ]' _ "$rc" "$dep" "$(digest_of)" "$other_digest" "$first_digest"

# =====================================================================================================================
# 3. A runner that died
# =====================================================================================================================

# died_case <name> <switches>: the install runs long; the session drops; the runner and the processes of its step are killed.
died_case() {
  drop_case "$1" 60 "$2"
  # the install must be under way before the kill: its process id is written when it starts, after it has switched or not
  wait_until 20 test -s "$fdir/install-now-pid"
  hc_pid=$(cat "$fdir/install-now-pid" 2>/dev/null)
  /bin/sleep 0.5
  doomed=$(descendants "$runner_pid" | tr '\n' ' ')
  # shellcheck disable=SC2086
  kill -9 $doomed 2>/dev/null
  wait_until 10 gone "$runner_pid"
  wait_until 10 gone "${hc_pid:-0}"
}

died_case died noswitch
check "the runner is dead, update.run still says running, and the evidence of the update is on the host" bash -c '
  ! kill -0 "$1" 2>/dev/null && [ "$2" = running ] && [ -f "$3/demo/state/update-copy.done" ] && [ -f "$3/demo/state/update.tagged" ]' _ "$runner_pid" "$(run_state result)" "$dep"
host_step update-begin 1
check "update-begin refuses an earlier update's remains and deletes none of the evidence" bash -c '
  [ "$1" -ne 0 ] && printf "%s\n" "$2" | grep -q "An earlier update did not finish at step install" && [ -f "$3/demo/state/update-copy.done" ] && [ -f "$3/demo/state/update.tagged" ] && [ -d "$3/demo/state/update-env" ]' _ "$hrc" "$hout" "$dep"
n_before=$(wc -l < "$calls" | tr -d ' ')
deploy --from "$tree" update
after_calls
check "the next run prints unfinished install, closes the update by the host's state and exits 1" bash -c '
  [ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "^deploy: unfinished install$" && printf "%s\n" "$2" | grep -q "^deploy: the update was unfinished at step install[.] The host runs the earlier package" && grep -q "update-close" "$3"' _ "$rc" "$out" "$c/calls-update"
check "not switched: the earlier files, the label, the crontab line and the tag are back; the copy, the hold and the lock are gone" bash -c '
  [ "$1" = "$2" ] && [ "$3" = "$4" ] && [ "$5" = 1 ] && [ "$(cat "$6/src/a.cls")" = one ] && [ ! -e "$6/demo/state/update-copy" ] && [ ! -e "$6/demo/state/update.hold" ] && [ ! -e "$6/demo/state/host-check.lock" ] \
  && [ "$7" = 0 ] && grep -q "^docker tag ocudocket-before-update ocudocket-iris" "$8"' _ "$(synced_sum "$dep")" "$folder_before" "$(digest_of)" "$first_digest" "$(cron_lines)" "$dep" "$(holders)" "$c/calls-update"
check "update.run says fell-back at step install and reported, and the log names the unfinished step" bash -c '
  [ "$1" = fell-back ] && [ "$2" = install ] && [ "$3" = 1 ] && grep -q " update unfinished at step install: it is closed by what the host shows" "$4/demo/log/deploy.log"' _ "$(run_state result)" "$(run_state step)" "$(run_state reported)" "$dep"

died_case diedswitched switches
deploy --from "$tree" update
check "a runner that died after the install switched: unfinished install, exit 1, and the line says the new package serves" bash -c '
  [ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "^deploy: unfinished install$" && printf "%s\n" "$2" | grep -q "^deploy: the update was unfinished at step install, but the host had installed the new package"' _ "$rc" "$out"
check "switched: the new package keeps serving, its label is written, the hold and the lock are gone and cron is on" bash -c '
  [ "$1" != "$2" ] && [ -n "$1" ] && [ "$(cat "$3/src/a.cls")" = two ] && grep -qx "DEMO_VOLUME=ocudocket_durable_20261206000000" "$3/.env" && [ "$4" = 1 ] \
  && [ ! -e "$3/demo/state/update.hold" ] && [ ! -e "$3/demo/state/host-check.lock" ] && [ ! -e "$3/demo/state/update-copy" ] && [ "$5" = 0 ] && ! grep -q "^docker tag ocudocket-before-update ocudocket-iris" "$6"' \
  _ "$(digest_of)" "$first_digest" "$dep" "$(cron_lines)" "$(holders)" "$calls"
check "switched: update.run says failed at step install, reported" bash -c '[ "$1" = failed ] && [ "$2" = install ] && [ "$3" = 1 ]' _ "$(run_state result)" "$(run_state step)" "$(run_state reported)"

# A runner that dies while deploy.sh follows it: the follow reads result running with the runner gone, prints unfinished <step> from
# follow_update's own path (not from the status read before the follow), closes the update by the host's state and exits 1.
running_case diedfollow
echo 60 > "$fdir/install-now-sleep"
n_follow=$(wc -l < "$calls" | tr -d ' ')
(
  wait_until 60 sh -c 'tail -n +$(($1 + 1)) "$2" | grep -q update-follow' _ "$n_follow" "$calls"
  wait_until 20 test -s "$fdir/install-now-pid"
  /bin/sleep 0.5
  doomed=$(descendants "$(run_state pid)" | tr '\n' ' ')
  # shellcheck disable=SC2086
  kill -9 $doomed 2>/dev/null
) &
killer=$!
n_before=$(wc -l < "$calls" | tr -d ' ')
deploy_with "$fake" --from "$tree" update
wait "$killer"
after_calls
check "a runner that dies while deploy.sh follows it: unfinished install is printed by the follow, update-close runs once, and the exit is 1" bash -c '
  [ "$1" = 1 ] && [ "$(printf "%s\n" "$2" | grep -c "^deploy: unfinished install$")" = 1 ] && [ "$(grep -c "update-close" "$3")" = 1 ] \
  && [ "$(grep -c "update-start" "$3")" = 1 ] && printf "%s\n" "$2" | grep -q "^deploy: the update was unfinished at step install[.] The host runs the earlier package"' _ "$rc" "$out" "$c/calls-update"
check "the follow's close put the earlier package back: its files and label, cron on, no hold or lock, update.run says fell-back at step install" bash -c '
  [ "$1" = "$2" ] && [ "$3" = "$4" ] && [ "$5" = 1 ] && [ ! -e "$6/demo/state/update.hold" ] && [ ! -e "$6/demo/state/host-check.lock" ] && [ "$7" = fell-back ] && [ "$8" = install ]' _ \
  "$(synced_sum "$dep")" "$folder_before" "$(digest_of)" "$first_digest" "$(cron_lines)" "$dep" "$(run_state result)" "$(run_state step)"

# =====================================================================================================================
# 4. A drop before the runner starts
# =====================================================================================================================

running_case early
fake_ssh fakeearly
echo update-start > "$fdir/drop-step"
echo 1 > "$fdir/drop-at"
deploy_with "$c/fakeearly" --from "$tree" update
after_calls
check "a session that drops at update-start: exit 2 with one line that says so, no follow call, the deploy folder, the crontab line and the label as before, no update.run" bash -c '
  [ "$1" = 2 ] && [ "$(printf "%s\n" "$9" | grep -c "^deploy: the session dropped while the update was starting on the host")" = 1 ] && ! grep -q "update-follow" "$2" && ! grep -q "^crontab-write" "$2" && [ "$3" = "$4" ] && [ "$5" = 1 ] && [ "$6" = "$7" ] && [ ! -e "$8/demo/state/update.run" ]' _ \
  "$rc" "$c/calls-update" "$(synced_sum "$dep")" "$folder_before" "$(cron_lines)" "$(digest_of)" "$first_digest" "$dep" "$out"
check "the tree and the configuration are beside the folder, not in it: the staged tree has the new class and the folder the old" bash -c '
  [ "$(cat "$1"/OcuDocket.update/*/tree/src/a.cls)" = two ] && [ "$(cat "$2/src/a.cls")" = one ]' _ "$home" "$dep"

# =====================================================================================================================
# 5. The state a follow, a status read and a close report is read after the liveness answer
# =====================================================================================================================

# A runner that exits between a state read and the liveness check would be reported dead with its state still running.
check "update-follow, update-status and update-close ask whether the runner is alive before they read demo/state/update.run" python3 -I -c '
import re, sys
text = open(sys.argv[1]).read()
for fn in ("step_update_follow", "step_update_status", "step_update_close"):
    body = re.search(r"^" + fn + r"\(\) \{\n(.*?)^\}", text, re.S | re.M).group(1)
    alive = body.find("run_alive")
    field = re.search(r"run_field (result|step|sha|reported)", body)
    if alive < 0 or (field and field.start() < alive):
        sys.exit(1)
' "$root/demo/deploy-host.sh"

echo
[ "$fails" -eq 0 ]
