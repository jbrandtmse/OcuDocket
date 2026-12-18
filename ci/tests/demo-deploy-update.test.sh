#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.8, DW-114): `bash demo/deploy.sh --config <file> update` and the host steps update-begin, update-hold,
# update-tag, update-build, update-install, update-end and update-abort of demo/deploy-host.sh, against the fakes of
# demo-deploy-lib.sh (a fake ssh into a fake host home, a fake docker, crontab, curl and exposure check, a fake host-check.sh that logs
# its arguments and what the host held when it ran). Pins:
#   - the update's steps in order: preflight, the cron line out, the lock held, the folder copied, rsync, configure, validate, the image
#     tagged, build, host-check.sh --install-now (with cron off and the lock named by update.hold), the label, the proxy and gateway
#     restarted, the cron line back, the proxy's answer, the exposure check; the label and the digest are the new package's, the copy,
#     the hold and the lock are gone, every other crontab line is kept, and every secret stays out of the output;
#   - the refusals, each one line with nothing changed: the same package digest (names up), a host that is not running (names up), a
#     host that runs no recorded label; `up` on another package names update;
#   - the lock: a live host check that ends is waited for and the update goes on; one that outlives DEMO_UPDATE_WAIT gives exit 1, the cron
#     line back, no rsync and the files as they were;
#   - the fall-back and the failure of any step after the copy (validate, tag, build, install): exit 1 with one line naming the step, the
#     earlier image tagged back, the folder's synced files as before, the label unchanged, the hold and the lock gone, cron on; a runner
#     that fails before its configure step leaves no staged configuration on the host;
#   - a stale update.hold file (its process is gone) does not stop the next update;
#   - the stage: before update-begin the package's deploy-host.sh is put at $HOME/<dir>.update/<12 characters of its sha256>/, mode 600,
#     and every update step and the abort run from it; on a host whose deploy-host.sh is the earlier one (the fixture
#     fixtures/demo-deploy-host-earlier.sh.txt, demo/deploy-host.sh at commit 2d71446) the update reaches update-end with that deploy's
#     cron line out and the lock held, and a failed rsync aborts from the staged copy; a copy that cannot be staged ends the update
#     before update-begin with nothing changed; a refused update stages nothing.
#   - Story 18.9, DW-320 and U-82: `up` and `update` always send DEMO_WEATHER_SERVICE, OCUDOCKET_WEATHER_SOURCE and OCUDOCKET_STEPS, empty when
#     the config has no line, so that a config that dropped them leaves the host's lines empty (NAME=), not the earlier value; OCUDOCKET_STEPS
#     is step names separated by commas (the eight of AD-23), and `1;2`, `2b`, an empty item and a wrong letter case are refused with one
#     line before any call to the host; with DEMO_WEATHER_SERVICE=nws the source is empty or exactly http://gateway:8090.
#   - Story 30.13, DW-724: `update` and `up` refuse OCUDOCKET_DATASET=second with one line, the whole refusal text, before any call to the
#     host (the demo fetches its dataset from the source its manifest names, and the second dataset's manifest names none); the refusal is
#     the exact id, so other, supplied and secondary pass the config checks; demo/deploy.conf.example and the header of demo/deploy.sh say it.
# Needs bash, git, python3, rsync and the standard tools; no Docker, no network. Prints one PASS or FAIL line per case.
set -u
. "$(cd "$(dirname "$0")" && pwd)/demo-deploy-lib.sh"

no_hold() { [ ! -e "$dep/demo/state/update.hold" ] && [ ! -e "$dep/demo/state/host-check.lock" ] && [ ! -e "$dep/demo/state/update-copy" ] && [ ! -e "$dep/demo/state/update-copy.done" ]; }
# install_held <calls>: host-check --install-now ran with no host-check line in the crontab and the lock naming the process that
# update.hold names.
install_held() {
  local l lock hold
  l=$(grep "^install-now " "$1")
  case $l in *"crontab_lines=0"*) ;; *) return 1 ;; esac
  lock=$(printf '%s' "$l" | sed -n 's/.*lock=\([0-9]*\) hold=.*/\1/p')
  hold=$(printf '%s' "$l" | sed -n 's/.* hold=\([0-9]*\) .*/\1/p')
  [ -n "$lock" ] && [ "$lock" = "$hold" ]
}

# running_case <name>: a first deploy that succeeded, then a changed class in the tree. Sets first_label, first_digest, gpw, gck, rpw.
running_case() {
  new_case "$1"
  printf '0 5 * * * /usr/local/bin/other-job\n' > "$fdir/crontab"
  # earlier=1: the host holds the earlier deploy-host.sh when the update starts (the first deploy ran the package's own, which knows the
  # three names that `up` always sends; the earlier copy replaces it after the deploy); the package that the update deploys carries a
  # changed copy of the current one
  # the first deploy's copy of the class has an mtime of its own: the changed class below has the same size, and rsync's size and time
  # check would otherwise skip it when both writes fall in the same second
  touch -t 202001010000 "$tree/src/a.cls"
  if [ -n "${first_extra:-}" ]; then printf '%s\n' "$first_extra" >> "$conf"; fi
  deploy --from "$tree" up
  up_rc=$rc
  if [ "$rc" -ne 0 ]; then printf '%s\n' "$out" | tail -n 8; fi
  if [ -n "${earlier:-}" ]; then
    cp "$old_script" "$dep/demo/deploy-host.sh" && chmod +x "$dep/demo/deploy-host.sh"
    cp "$root/demo/deploy-host.sh" "$tree/demo/deploy-host.sh" && printf '# the package copy\n' >> "$tree/demo/deploy-host.sh"
  fi
  first_label=$(label_of)
  first_digest=$(digest_of)
  gpw=$(env_val "$dep/demo/.env" DEMO_GATE_PASSWORD)
  gck=$(env_val "$dep/demo/.env" DEMO_GATE_COOKIE)
  rpw=$(env_val "$dep/.env" OCUDOCKET_PASSWORD)
  echo 'DEMO_VOLUME=ocudocket_durable_20261203040000' >> "$dep/.env"
  echo 'host-owned' > "$dep/demo/state/daily-install.day"
  echo 'two' > "$tree/src/a.cls"
  # the update's config switches step 1 on and selects the nws rule, so that its configure changes both .env files
  printf 'OCUDOCKET_STEPS=1\nDEMO_WEATHER_SERVICE=nws\n' >> "$conf"
  n_before=$(wc -l < "$calls" | tr -d ' ')
  folder_before=$(synced_sum "$dep")
  envs_before="$(sum_of "$dep/.env") $(sum_of "$dep/demo/.env")"
}
envs_now() { echo "$(sum_of "$dep/.env") $(sum_of "$dep/demo/.env")"; }

# =====================================================================================================================
# 1. The update
# =====================================================================================================================

running_case update
deploy --from "$tree" update
after_calls
check "the update exits 0" test "$rc" -eq 0
if [ "$rc" -ne 0 ]; then printf '%s\n' "$out" | tail -n 12; fi
order_ok=1
prev=0
for pat in 'bash -s -- preflight' 'bash -s -- update-status' 'cat > .*deploy-host.sh.new' '^rsync .*deploy@host.test:' 'update-start' '^crontab-write' '^rsync .*--exclude=/demo/dataset/ .*/tree/ ./' \
  'docker run .*caddy validate' '^docker tag ' 'docker compose build iris' '^host-check --install-now' '^install-now ' 'docker compose up -d caddy gateway' 'docker compose restart caddy gateway' \
  '^curl proxy-wait' 'deploy-host.sh secret DEMO_GATE_PASSWORD' '^exposure'; do
  n=$(first_line "$c/calls-update" "$pat")
  if [ -z "$n" ] || [ "$n" -le "$prev" ]; then
    order_ok=0
    echo "  out of order or missing: $pat (line ${n:-none}, after line $prev)"
  fi
  [ -n "$n" ] && prev=$n
done
check "the update's steps run in order: preflight, the status read, the stage, the tree and the configuration put beside the folder, the runner, cron off, the folder's sync, validate, tag, build, install-now, the proxy and gateway restarted, the proxy's answer, exposure" test "$order_ok" = 1
run_order=$(sed -n 's/^step \([a-z]*\) [0-9]* s$/\1/p' "$dep/demo/log/update-run.log" | tr '\n' ' ')
check "the runner's steps ran in order, each with its seconds: begin sync configure validate tag build dataset install label end" test "$run_order" = "begin sync configure validate tag build dataset install label end "
check "the cron line is written out before the rsync and back after the install, once, with the other job's line kept" bash -c '
  [ "$(grep -c "^crontab-write" "$1")" = 2 ] && [ "$2" = 1 ] && grep -qx "0 5 \* \* \* /usr/local/bin/other-job" "$3"' _ "$c/calls-update" "$(cron_lines)" "$fdir/crontab"
check "host-check --install-now ran with the cron line out and the lock naming the process update.hold names" install_held "$c/calls-update"
check "the earlier image is tagged <project>-before-update, and nothing tags it back" bash -c 'grep -q "^docker tag sha256:0123456789abcdef ocudocket-before-update" "$1" && ! grep -q "tag ocudocket-before-update ocudocket-iris" "$1"' _ "$c/calls-update"
check "the label and the digest are written for the new package" test -n "$(label_of)" -a "$(digest_of)" != "$first_digest" -a -n "$(digest_of)"
check "the new package's files are on the host" test "$(cat "$dep/src/a.cls")" = two
check "the copy, the hold and the lock are gone, and no process of the hold is left" bash -c 'no_hold=1; [ ! -e "$1/demo/state/update.hold" ] && [ ! -e "$1/demo/state/host-check.lock" ] && [ ! -e "$1/demo/state/update-copy" ] && [ ! -e "$1/demo/state/update-copy.done" ] && ! ps -ax -o args= | grep -q "[d]eploy-host.sh update-hold"' _ "$dep"
check "the host-owned files are as they were: the root .env's DEMO_VOLUME line, the day file" bash -c 'grep -qx "DEMO_VOLUME=ocudocket_durable_20261203040000" "$1/.env" && [ "$(cat "$1/demo/state/daily-install.day")" = host-owned ]' _ "$dep"
check "the config's new names reach the host: OCUDOCKET_STEPS=1 in the root .env, DEMO_WEATHER_SERVICE=nws in demo/.env, each in its own file" bash -c '
  grep -qx "OCUDOCKET_STEPS=1" "$1/.env" && grep -qx "DEMO_WEATHER_SERVICE=nws" "$1/demo/.env" && ! grep -q "^OCUDOCKET_STEPS=" "$1/demo/.env" && ! grep -q "^DEMO_WEATHER_SERVICE=" "$1/.env"' _ "$dep"
check "the update's copies of the .env files and its tag marker are gone" bash -c '[ ! -e "$1/demo/state/update-env" ] && [ ! -e "$1/demo/state/update.tagged" ] && [ ! -e "$1/demo/state/update.switched" ]' _ "$dep"
check "the exposure check ran with the gate password" bash -c 'grep -qE "^exposure args=https://demo.test/ pw_set=yes pw_len=24$" "$1"' _ "$c/calls-update"
check "each step prints its seconds, the host's among the deploy's own lines" bash -c 'for s in stage begin sync configure validate tag build dataset install label end; do printf "%s\n" "$1" | grep -q "step $s [0-9]* s" || exit 1; done' _ "$out"
leaks=""
printf '%s\n' "$out" > "$c/out.txt"
for f in "$c/out.txt" "$dep/demo/log/deploy.log" "$dep/demo/log/host-check.log" "$calls"; do
  [ -f "$f" ] || continue
  for sec in "$gpw" "$gck" "$rpw"; do grep -qF -- "$sec" "$f" && leaks="$leaks ${f##*/}"; done
done
check "no generated secret is in the update's output, the deploy log, the host-check log or the call log" test -z "$leaks"
check "every file the update wrote is owned by the running user, and demo/log/update-build.log is mode 600" bash -c '[ "$(stat -c %U "$1" 2>/dev/null || stat -f %Su "$1")" = "$2" ] && [ "$(stat -c %a "$1" 2>/dev/null || stat -f %Lp "$1")" = 600 ]' _ "$dep/demo/log/update-build.log" "$(/usr/bin/id -un)"

# =====================================================================================================================
# 2. Refusals, each one line with nothing changed
# =====================================================================================================================

running_case same
echo 'one' > "$tree/src/a.cls"
host_before=$(tree_sum "$dep")
deploy --from "$tree" update
after_calls
check "the same package digest: exit 1, one line that names up" bash -c '[ "$1" = 1 ] && [ "$(printf "%s\n" "$2" | grep -c "^deploy: ")" -ge 1 ] && printf "%s\n" "$2" | grep "^deploy: the host already runs" | grep -q "use up"' _ "$rc" "$out"
check "the same digest changes nothing: no rsync, no update step, no docker call but reads, the crontab and the host folder identical" bash -c '! grep -E "^rsync |update-begin|deploy-host\.sh[^ ]* configure|compose (up|restart|build|run|create)|^crontab-write|^docker tag|deploy-host\.sh\.new" "$1"' _ "$c/calls-update"
check "the same digest: the host folder is byte-identical, and no copy of deploy-host.sh is staged beside it" bash -c '[ "$1" = "$2" ] && [ ! -e "$3" ]' _ "$(tree_sum "$dep")" "$host_before" "$home/OcuDocket.update"

new_case notrunning
deploy --from "$tree" update
check "a host that is not running (a first state): exit 1, one line that names up, no rsync, nothing staged" bash -c '
  [ "$1" = 1 ] && printf "%s\n" "$2" | grep "^deploy: the host.s state is first" | grep -q "use up" && ! grep -qE "^rsync |deploy-host\.sh\.new" "$3" && [ ! -e "$4" ]' _ "$rc" "$out" "$calls" "$home/OcuDocket.update"

running_case nolabel
rm "$dep/demo/state/deploy.label"
deploy --from "$tree" update
check "a running host with no recorded label: exit 1 with the label command, nothing changed" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "deploy-host.sh label" && ! grep -q "update-begin" "$3"' _ "$rc" "$out" "$calls"

running_case upother
deploy --from "$tree" up
check "up on another package names the update subcommand and changes nothing" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "the update subcommand" && ! tail -n +"$3" "$4" | grep -qE "^rsync |update-begin|compose (up|restart|build)"' _ "$rc" "$out" "$((n_before + 1))" "$calls"

# =====================================================================================================================
# 3. The host check's lock
# =====================================================================================================================

# live_check <seconds>: a process whose command line names host-check.sh that holds the lock, as a running check does.
live_check() {
  mkdir -p "$dep/demo/state"
  bash -c 's=$1; sleep "$s" & p=$!; trap "kill \$p 2>/dev/null; exit 0" TERM; wait "$p"' host-check.sh "$1" &
  holder_pid=$!
  # the lock is written once the process's command line names host-check.sh, as a running check's does
  local n=0
  while [ "$n" -lt 50 ] && ! ps -p "$holder_pid" -o args= 2>/dev/null | grep -q 'host-check\.sh'; do
    sleep 0.1
    n=$((n + 1))
  done
  printf '%s\n' "$holder_pid" > "$dep/demo/state/host-check.lock"
}

running_case waits
live_check 3
deploy --from "$tree" update
after_calls
check "a live host check that ends is waited for: the update goes on and exits 0" test "$rc" -eq 0
check "the update took the lock only after that host check ended" bash -c '! kill -0 "$1" 2>/dev/null' _ "$holder_pid"
wait "$holder_pid" 2>/dev/null

running_case timeout
live_check 40
DEMO_UPDATE_WAIT=2 deploy --from "$tree" update
after_calls
kill "$holder_pid" 2>/dev/null
wait "$holder_pid" 2>/dev/null
check "a host check that outlives DEMO_UPDATE_WAIT: exit 1" test "$rc" -eq 1
check "the time-out leaves the cron line on again, no sync of the folder, no configure, no build, and the label as it was" bash -c '! grep -E "^rsync .*--exclude=|compose build|install-now" "$1" && ! grep -q "^step configure " "$5/demo/log/update-run.log" && [ "$2" = 1 ] && [ "$3" = "$4" ]' _ "$c/calls-update" "$(cron_lines)" "$(label_of)" "$first_label" "$dep"
check "the time-out leaves the host's synced files byte-identical and the hold file gone" bash -c '[ "$1" = "$2" ] && [ ! -e "$3/demo/state/update.hold" ]' _ "$(synced_sum "$dep")" "$folder_before" "$dep"
check "the time-out prints one line about the host check" bash -c 'printf "%s\n" "$1" | grep -c "^update: a host check held the lock" | grep -qx 1' _ "$out"
sleep 1

# =====================================================================================================================
# 4. A fall-back, and a failure of any step after the copy
# =====================================================================================================================

# failure_case <name> <state file to create> <step the line names>
failure_case() {
  running_case "$1"
  [ -z "$2" ] || echo 1 > "$fdir/$2"
  deploy --from "$tree" update
  after_calls
  check "$1: exit 1 with one line that names the step $3" bash -c '[ "$1" = 1 ] && [ "$(printf "%s\n" "$2" | grep -c "^deploy: the update failed at step $3[.]")" = 1 ]' _ "$rc" "$out" "$3"
  check "$1: the label is unchanged and the synced files are as before" bash -c '[ "$1" = "$2" ] && [ "$3" = "$4" ]' _ "$(label_of)" "$first_label" "$(synced_sum "$dep")" "$folder_before"
  check "$1: demo/.env and the root .env are as before, mode 600, and their copies are gone" bash -c '[ "$1" = "$2" ] && [ "$3" = 600 ] && [ "$4" = 600 ] && [ ! -e "$5/demo/state/update-env" ]' \
    _ "$(envs_now)" "$envs_before" "$(mode_of "$dep/.env")" "$(mode_of "$dep/demo/.env")" "$dep"
  check "$1: the hold, the copy and the lock are gone and cron is on" bash -c '[ "$1" = 1 ] && ! ps -ax -o args= | grep -q "[d]eploy-host.sh update-hold"' _ "$(cron_lines)"
  check "$1: nothing was written to the volumes: no volume was removed and DEMO_VOLUME is as it was" bash -c '! grep -q "volume-removed" "$1" && grep -qx "DEMO_VOLUME=ocudocket_durable_20261203040000" "$2/.env"' _ "$c/calls-update" "$dep"
  check "$1: the host-owned file is untouched and the hold files are gone" bash -c '[ "$(cat "$1/demo/state/daily-install.day")" = host-owned ] && [ ! -e "$1/demo/state/update.hold" ] && [ ! -e "$1/demo/state/host-check.lock" ] && [ ! -e "$1/demo/state/update-copy" ]' _ "$dep"
}

failure_case fallback install-now-rc install
check "fallback: the earlier image is tagged back as <project>-iris by the host's abort path" bash -c 'grep -q "^docker tag ocudocket-before-update ocudocket-iris" "$1"' _ "$c/calls-update"
check "fallback: host-check --install-now ran once and the update did not label or restart anything" bash -c '[ "$(grep -c "^host-check --install-now" "$1")" = 1 ] && ! grep -qE "deploy-host\.sh[^ ]* label|update-end|docker compose restart" "$1"' _ "$c/calls-update"
failure_case validate validate-fails validate
check "validate: the earlier image is not tagged away: no build ran" bash -c '! grep -q "compose build" "$1"' _ "$c/calls-update"
failure_case build build-fails build
check "build: the earlier image is tagged back as <project>-iris and no install ran" bash -c 'grep -q "^docker tag ocudocket-before-update ocudocket-iris" "$1" && ! grep -q "install-now" "$1"' _ "$c/calls-update"
failure_case tag tag-fails tag
check "tag: the host's runner puts the earlier package back by itself: update.run says fell-back at step tag" bash -c '[ "$(sed -n "s/^result=//p" "$1/demo/state/update.run")" = fell-back ] && [ "$(sed -n "s/^step=//p" "$1/demo/state/update.run")" = tag ] && ! grep -q "update-abort" "$2"' _ "$dep" "$c/calls-update"
check "tag: no build ran" bash -c '! grep -q "compose build" "$1"' _ "$c/calls-update"

# a failed upload of the tree: it goes beside the deploy folder, so the folder is as it was and no runner starts
running_case uploadfail
{
  echo '#!/bin/sh'
  echo 'printf "rsync %s\n" "$*" >> "$CALLS"'
  echo 'case $* in'
  echo '  *deploy@host.test:*)'
  echo '    # a partial transfer: one file reaches the staging folder, then the transfer fails'
  echo '    mkdir -p "$FAKE_HOME/OcuDocket.update"'
  echo '    echo partial > "$FAKE_HOME/OcuDocket.update/partial"'
  echo '    exit 23'
  echo '    ;;'
  echo 'esac'
  echo "exec $real_rsync \"\$@\""
} > "$c/rsync-once"
chmod +x "$c/rsync-once"
mkdir -p "$c/fake2"
cp "$fake"/* "$c/fake2/"
cp "$c/rsync-once" "$c/fake2/rsync"
out=$(cd / && env PATH="$c/fake2:$PATH" FAKE_DIR="$fdir" FAKE_HOME="$home" CALLS="$calls" TMPDIR="$tmp" DEMO_UPDATE_POLL=1 DEMO_DEPLOY_TEST_RESOLVER="$fake/resolve" DEMO_DEPLOY_TEST_EXPOSURE="$fake/exposure" \
  bash "$root/demo/deploy.sh" --config "$conf" --from "$tree" update 2>&1 </dev/null)
rc=$?
after_calls
check "an upload of the tree that fails after a partial transfer beside the folder: exit 1 with one line, no runner, the deploy folder, the label and the cron line as before" bash -c '
  [ "$1" = 1 ] && [ "$(printf "%s\n" "$2" | grep -c "^deploy: the release tree could not be put on the host[.] Nothing in the deploy folder was changed")" = 1 ] && ! grep -q "update-start" "$3" \
  && [ "$4" = "$5" ] && [ -f "$6/../OcuDocket.update/partial" ] && [ "$7" = 1 ] && [ "$8" = "$9" ]' _ \
  "$rc" "$out" "$c/calls-update" "$(synced_sum "$dep")" "$folder_before" "$dep" "$(cron_lines)" "$(label_of)" "$first_label"

# a failed sync of the folder from the staged tree (the runner's own rsync): the host's folder is put back from the copy
running_case syncfail
{
  echo '#!/bin/sh'
  echo 'printf "rsync %s\n" "$*" >> "$CALLS"'
  echo 'case $* in'
  echo "  *'/tree/ ./'*)"
  echo '    # a partial transfer: one file is written into the host folder, then the transfer fails'
  echo '    mkdir -p src'
  echo '    echo partial > src/partial.cls'
  echo '    exit 23'
  echo '    ;;'
  echo 'esac'
  echo "exec $real_rsync \"\$@\""
} > "$c/rsync-once"
chmod +x "$c/rsync-once"
mkdir -p "$c/fake2"
cp "$fake"/* "$c/fake2/"
cp "$c/rsync-once" "$c/fake2/rsync"
out=$(cd / && env PATH="$c/fake2:$PATH" FAKE_DIR="$fdir" FAKE_HOME="$home" CALLS="$calls" TMPDIR="$tmp" DEMO_UPDATE_POLL=1 DEMO_DEPLOY_TEST_RESOLVER="$fake/resolve" DEMO_DEPLOY_TEST_EXPOSURE="$fake/exposure" \
  bash "$root/demo/deploy.sh" --config "$conf" --from "$tree" update 2>&1 </dev/null)
rc=$?
check "an rsync of the folder that fails after a partial transfer: exit 1 naming the step sync, the host's files put back, the label unchanged, cron on" bash -c '
  [ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "^deploy: the update failed at step sync\\." && [ "$3" = "$4" ] && [ ! -e "$5/src/partial.cls" ] && [ "$6" = 1 ] && [ "$7" = "$8" ]' _ \
  "$rc" "$out" "$(synced_sum "$dep")" "$folder_before" "$dep" "$(cron_lines)" "$(label_of)" "$first_label"
check "a runner that fails before its configure step leaves no staged configuration on the host" bash -c '! ls "$1"/OcuDocket.update/*/configure.env >/dev/null 2>&1' _ "$home"

# =====================================================================================================================
# 5. A stale hold file, and the steps' own refusals
# =====================================================================================================================

running_case stale
printf '999999\n' > "$dep/demo/state/update.hold"
deploy --from "$tree" update
check "an update.hold whose process is gone does not stop the next update" test "$rc" -eq 0

new_case holdlive
mkdir -p "$dep/demo/state"
host_step update-begin 1
check "update-begin on a host that is not set up: it dies before any change" test "$hrc" -ne 0

# =====================================================================================================================
# 6. A tag left by an earlier update, an abort that cannot put the files back, a new package that already serves, a label that
#    cannot be written, the hold's time limit, and the config's new names
# =====================================================================================================================

running_case staletag
echo 'sha256:stale ocudocket-before-update' >> "$fdir/tags"
echo 1 > "$fdir/validate-fails"
deploy --from "$tree" update
after_calls
check "a tag an earlier update left is never tagged back: the update failed before its own tag step and nothing tags <project>-iris" bash -c '
  [ "$1" = 1 ] && ! grep -q "^docker tag ocudocket-before-update ocudocket-iris" "$2"' _ "$rc" "$c/calls-update"

running_case abortfail
echo 1 > "$fdir/validate-fails"
mkdir -p "$c/fake3"
cp "$fake"/* "$c/fake3/"
{
  echo '#!/bin/sh'
  echo 'printf "rsync %s\n" "$*" >> "$CALLS"'
  echo "case \$* in *'update-copy/ ./'*) exit 23 ;; esac"
  echo "exec $real_rsync \"\$@\""
} > "$c/fake3/rsync"
chmod +x "$c/fake3/rsync"
out=$(cd / && env PATH="$c/fake3:$PATH" FAKE_DIR="$fdir" FAKE_HOME="$home" CALLS="$calls" TMPDIR="$tmp" DEMO_UPDATE_POLL=1 DEMO_DEPLOY_TEST_RESOLVER="$fake/resolve" DEMO_DEPLOY_TEST_EXPOSURE="$fake/exposure" \
  bash "$root/demo/deploy.sh" --config "$conf" --from "$tree" update 2>&1 </dev/null)
rc=$?
check "an abort that cannot put the files back: exit 1, one line that says the abort did not finish and names the command with the staged copy, never that the files are as before" bash -c '
  [ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "^deploy: the update failed at step validate, and the host.s abort did not finish: run " \
  && [ "$(printf "%s\n" "$2" | grep -cF "abort did not finish: run DEMO_DEPLOY_ROOT=\$HOME/OcuDocket bash \$HOME/$3/deploy-host.sh update-abort validate on the host")" = 1 ] \
  && ! printf "%s\n" "$2" | grep -q "files are as before"' _ "$rc" "$out" "OcuDocket.update/$(sum_of "$tree/demo/deploy-host.sh" | cut -c1-12)"
check "an abort that cannot put the files back keeps the copy of the files and of the .env files, and turns cron on" bash -c '[ -f "$1/demo/state/update-copy.done" ] && [ -f "$1/demo/state/update-env/root.env" ] && [ "$2" = 1 ]' _ "$dep" "$(cron_lines)"

running_case switched
echo 1 > "$fdir/install-now-rc"
: > "$fdir/install-now-switches"
deploy --from "$tree" update
after_calls
check "an install that switched to the new volume before it failed: exit 1, one line that says the new package serves and how to write the label" bash -c '
  [ "$1" = 1 ] && printf "%s\n" "$2" | grep "^deploy: the update failed at step install, but the host had installed the new package" | grep -q "bash demo/deploy-host.sh label "' _ "$rc" "$out"
check "a new package that serves is not put back: no image tagged back, the new files and the new volume kept, the label the earlier one, cron on, no hold" bash -c '
  ! grep -q "^docker tag ocudocket-before-update ocudocket-iris" "$1" && [ "$(cat "$2/src/a.cls")" = two ] && [ "$(sed -n "s/^DEMO_VOLUME=//p" "$2/.env" | tail -n 1)" = ocudocket_durable_20261206000000 ] \
  && [ "$3" = "$4" ] && [ "$5" = 1 ] && [ ! -e "$2/demo/state/update.hold" ] && [ ! -e "$2/demo/state/host-check.lock" ]' _ "$c/calls-update" "$dep" "$(label_of)" "$first_label" "$(cron_lines)"

running_case labelfail
mkdir -p "$dep/demo/state/deploy.label.tmp"
deploy --from "$tree" update
check "a label that cannot be written after the install: exit 1 with one line, the new files kept, the hold, lock and copy gone, cron on" bash -c '
  [ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "^deploy: the label could not be written: the new package serves" && [ "$(cat "$3/src/a.cls")" = two ] \
  && [ ! -e "$3/demo/state/update.hold" ] && [ ! -e "$3/demo/state/host-check.lock" ] && [ ! -e "$3/demo/state/update-copy" ] && [ "$4" = 1 ]' _ "$rc" "$out" "$dep" "$(cron_lines)"

running_case holdmax
(cd "$dep" && env PATH="$fake:$PATH" FAKE_DIR="$fdir" HOME="$home" CALLS="$calls" DEMO_UPDATE_HOLD_MAX=2 bash demo/deploy-host.sh update-begin 5 >/dev/null 2>&1 </dev/null)
hrc=$?
echo 'old=ocudocket_durable_a new=ocudocket_durable_b step=install' > "$dep/demo/state/daily-install.run"
sleep 4
check "the hold's time limit does not run out while an install's journal exists: the hold and the lock stay, cron stays off" bash -c '
  [ "$1" = 0 ] && [ -e "$2/demo/state/update.hold" ] && [ -e "$2/demo/state/host-check.lock" ] && [ "$3" = 0 ]' _ "$hrc" "$dep" "$(cron_lines)"
rm "$dep/demo/state/daily-install.run"
n=0
while [ "$n" -lt 40 ] && [ -e "$dep/demo/state/update.hold" ]; do sleep 0.25; n=$((n + 1)); done
sleep 1
check "the hold's time limit, with no end step: the hold and the lock end, cron is on again, and the deploy log says so" bash -c '
  [ ! -e "$1/demo/state/update.hold" ] && [ ! -e "$1/demo/state/host-check.lock" ] && [ "$2" = 1 ] && grep -q " update the hold ended after 2 s with no end step; cron is on again" "$1/demo/log/deploy.log"' _ "$dep" "$(cron_lines)"

# The whole refusal of OCUDOCKET_DATASET=second, as the operator reads it after "deploy: ".
t6="OCUDOCKET_DATASET is second, which the demo does not take: the demo fetches its dataset from the source its manifest names, and the second dataset's manifest names none."
for bad in "OCUDOCKET_DATASET=second|$t6" 'OCUDOCKET_STEPS=1;2|OCUDOCKET_STEPS is step names separated by commas' 'OCUDOCKET_STEPS=2b|OCUDOCKET_STEPS is step names separated by commas' 'OCUDOCKET_STEPS=1,,2a|OCUDOCKET_STEPS is step names separated by commas' 'OCUDOCKET_STEPS=,1|OCUDOCKET_STEPS is step names separated by commas' 'OCUDOCKET_STEPS=1,|OCUDOCKET_STEPS is step names separated by commas' 'OCUDOCKET_STEPS=Health-View|OCUDOCKET_STEPS is step names separated by commas' 'OCUDOCKET_STEPS=1 2a|OCUDOCKET_STEPS is step names separated by commas' 'OCUDOCKET_STEPS=1, 2a|OCUDOCKET_STEPS is step names separated by commas' 'DEMO_WEATHER_SERVICE=nwss|DEMO_WEATHER_SERVICE is nws, or empty' 'DEMO_WEATHER_PATH=|DEMO_WEATHER_PATH must be set in the config when DEMO_WEATHER_SERVICE is empty'; do
  new_case badconf
  echo "${bad%%|*}" >> "$conf"
  deploy --from "$tree" update
  check "a config with ${bad%%|*}: exit 1 with one line, before any call to the host" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -qF "$3" && [ "$(printf "%s\n" "$2" | wc -l | tr -d " ")" = 1 ] && ! grep -q "^ssh " "$4"' _ "$rc" "$out" "${bad#*|}" "$calls"
done
# The names deploy.sh accepts are those of ci/steps.py: the two lists are the same, and each name passes the config checks.
steps_py=$(python3 -I -c "import sys; sys.path.insert(0, sys.argv[1]); import steps; print(' '.join(steps.STEPS))" "$root/ci")
steps_sh=$(sed -n 's/^step_names="\(.*\)"$/\1/p' "$root/demo/deploy.sh")
check "deploy.sh's step names are those of ci/steps.py, in the same order ($steps_sh)" bash -c '[ -n "$1" ] && [ "$1" = "$2" ]' _ "$steps_py" "$steps_sh"
for name in $steps_py; do
  new_case stepname
  echo "OCUDOCKET_STEPS=$name" >> "$conf"
  deploy --from "$tree" update
  check "the step name $name (ci/steps.py) passes the config checks of update" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "^deploy: the host.s state is first" && ! printf "%s\n" "$2" | grep -q "OCUDOCKET_STEPS is step names"' _ "$rc" "$out"
done
# Story 30.13 (QA), DW-724: `up` takes the same refusal as `update`; the refusal is the exact id `second`, so another id passes the config
# checks; and the two texts that tell the operator (the config example, the deploy.sh header) say it.
new_case secondup
echo "OCUDOCKET_DATASET=second" >> "$conf"
deploy --from "$tree" up
check "a config with OCUDOCKET_DATASET=second: up exits 1 with one line, before any call to the host" bash -c '[ "$1" = 1 ] && [ "$2" = "deploy: $4" ] && ! grep -q "^ssh " "$3"' _ "$rc" "$out" "$calls" "$t6"
for id in other supplied secondary; do
  new_case "dataset-$id"
  echo "OCUDOCKET_DATASET=$id" >> "$conf"
  deploy --from "$tree" update
  check "OCUDOCKET_DATASET=$id is not refused by the config checks of update (it stops only at the host's first state)" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "^deploy: the host.s state is first" && ! printf "%s\n" "$2" | grep -q "OCUDOCKET_DATASET is"' _ "$rc" "$out"
done
check "demo/deploy.conf.example and the header of demo/deploy.sh both say that second is refused" bash -c '
  grep -qF "second is refused: the demo fetches its dataset from the source its manifest names, and the second dataset" "$1/demo/deploy.conf.example" &&
  tr "\n#" "  " < "$1/demo/deploy.sh" | tr -s " " | grep -qF "OCUDOCKET_DATASET=second is refused: the demo fetches its dataset from the source its manifest names"' _ "$root"
new_case nwsnopath
printf 'DEMO_WEATHER_PATH=\nDEMO_WEATHER_SERVICE=nws\n' >> "$conf"
deploy --from "$tree" update
check "a config with DEMO_WEATHER_SERVICE=nws needs no DEMO_WEATHER_PATH: it passes the config checks (and stops only at the host's first state)" bash -c '
  [ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "^deploy: the host.s state is first" && ! printf "%s\n" "$2" | grep -q "DEMO_WEATHER_PATH must be set"' _ "$rc" "$out"


# The gateway's address, held in a variable: ci/hermetic.py reads a literal weather source in a test as the address of a real service.
gw=http://gateway:8090
# The nws rule's source (U-82): with DEMO_WEATHER_SERVICE=nws the instance's weather source is empty or exactly the gateway's address, no path.
for bad in 'http://gateway:8090/zz-forecast' 'http://gateway:8090/' 'http://elsewhere.test:8090' 'https://gateway:8090' 'http://gateway:8091'; do
  new_case nwssource
  printf 'DEMO_WEATHER_SERVICE=nws\nOCUDOCKET_WEATHER_SOURCE=%s\n' "$bad" >> "$conf"
  deploy --from "$tree" update
  check "nws with the source $bad: exit 1 with one line that names the rule, before any call to the host" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -qF "OCUDOCKET_WEATHER_SOURCE is empty, or the gateway'"'"'s address with no path, when DEMO_WEATHER_SERVICE is nws" && [ "$(printf "%s\n" "$2" | wc -l | tr -d " ")" = 1 ] && ! grep -q "^ssh " "$3"' _ "$rc" "$out" "$calls"
done
for ok in '' 'http://gateway:8090'; do
  new_case nwssourceok
  printf 'DEMO_WEATHER_SERVICE=nws\nOCUDOCKET_WEATHER_SOURCE=%s\n' "$ok" >> "$conf"
  deploy --from "$tree" update
  check "nws with the source '$ok': the config checks pass (the update stops only at the host's first state)" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "^deploy: the host.s state is first" && ! printf "%s\n" "$2" | grep -q "OCUDOCKET_WEATHER_SOURCE is empty"' _ "$rc" "$out"
done
new_case plainsource
printf 'DEMO_WEATHER_SERVICE=\nOCUDOCKET_WEATHER_SOURCE=%s/zz-forecast\n' "$gw" >> "$conf"
deploy --from "$tree" update
check "without nws any http source with its forecast path passes the config checks" bash -c '[ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "^deploy: the host.s state is first"' _ "$rc" "$out"

# DW-320: the three names go to the host on every up and update, empty when the config has no line, so a line the config dropped does not
# leave the host's earlier value.
new_case dw320up
deploy --from "$tree" up
check "up with a config that has none of the three names writes them empty: OCUDOCKET_WEATHER_SOURCE= and OCUDOCKET_STEPS= in the root .env, DEMO_WEATHER_SERVICE= in demo/.env" bash -c '
  [ "$1" = 0 ] && grep -qx "OCUDOCKET_WEATHER_SOURCE=" "$2/.env" && grep -qx "OCUDOCKET_STEPS=" "$2/.env" && grep -qx "DEMO_WEATHER_SERVICE=" "$2/demo/.env"' _ "$rc" "$dep"
first_extra=$(printf 'DEMO_WEATHER_SERVICE=nws\nOCUDOCKET_WEATHER_SOURCE=%s\nOCUDOCKET_STEPS=1,2a' "$gw")
running_case dw320
first_extra=
check "the first deploy with the three names writes them: nws, the gateway's address and the steps 1,2a" bash -c '
  [ "$1" = 0 ] && grep -qx "OCUDOCKET_WEATHER_SOURCE=$3" "$2/.env" && grep -qx "OCUDOCKET_STEPS=1,2a" "$2/.env" && grep -qx "DEMO_WEATHER_SERVICE=nws" "$2/demo/.env"' _ "$up_rc" "$dep" "$gw"
grep -v -E '^(DEMO_WEATHER_SERVICE|OCUDOCKET_WEATHER_SOURCE|OCUDOCKET_STEPS)=' "$conf" > "$c/deploy.conf.new" && cp "$c/deploy.conf.new" "$conf"
deploy --from "$tree" update
after_calls
if [ "$rc" -ne 0 ]; then printf '%s\n' "$out" | tail -n 6; fi
check "an update whose config dropped the three names: exit 0 and the host's lines become empty (the root .env's source and steps, demo/.env's service)" bash -c '
  [ "$1" = 0 ] && grep -qx "OCUDOCKET_WEATHER_SOURCE=" "$2/.env" && grep -qx "OCUDOCKET_STEPS=" "$2/.env" && grep -qx "DEMO_WEATHER_SERVICE=" "$2/demo/.env" \
  && ! grep -q "1,2a" "$2/.env" && ! grep -q "gateway:8090" "$2/.env" && ! grep -q "=nws" "$2/demo/.env"' _ "$rc" "$dep"


# an update whose config names the three (the first deploy sent them empty): the host gets the config's values
running_case dw320keep
printf 'OCUDOCKET_WEATHER_SOURCE=%s\n' "$gw" >> "$conf"
deploy --from "$tree" update
check "an update whose config names the three writes them on the host: steps 1, the nws rule and the gateway's address" bash -c '
  [ "$1" = 0 ] && grep -qx "OCUDOCKET_WEATHER_SOURCE=$3" "$2/.env" && grep -qx "OCUDOCKET_STEPS=1" "$2/.env" && grep -qx "DEMO_WEATHER_SERVICE=nws" "$2/demo/.env"' _ "$rc" "$dep" "$gw"

# =====================================================================================================================
# 7. A host whose deploy-host.sh is the earlier one (demo/deploy-host.sh at commit 2d71446, with no update steps)
# =====================================================================================================================

# The first deploy puts the earlier deploy-host.sh on the host; the update's package carries another copy. Every host step of the update
# must run the package's copy, so the update reaches update-end although the host's own copy answers an update step with its usage line.
# The fixture is a byte copy of demo/deploy-host.sh at commit 2d71446 (git show 2d71446:demo/deploy-host.sh), kept so that a shallow
# checkout needs no git history.
old_script=$root/ci/tests/fixtures/demo-deploy-host-earlier.sh.txt
check "earlier host script: the fixture is the earlier deploy-host.sh, which has no update-begin step" bash -c '[ -s "$1" ] && ! grep -q "update-begin" "$1"' _ "$old_script"
earlier=1
running_case earlier
earlier=
check "earlier host script: the first deploy, with the earlier deploy-host.sh on the host, exits 0" test "$up_rc" -eq 0
pkg_script=$tree/demo/deploy-host.sh
stage_dir=$home/OcuDocket.update/$(sum_of "$pkg_script" | cut -c1-12)
host_script_before=$(sum_of "$dep/demo/deploy-host.sh")
# a known umask, so that the staged copy's mode comes from the update's own umask
saved_umask=$(umask)
umask 022
deploy --from "$tree" update
umask "$saved_umask"
after_calls
if [ "$rc" -ne 0 ]; then printf '%s\n' "$out" | tail -n 8; fi
check "earlier host script: the host's own deploy-host.sh was the earlier one before the update, not the package's" bash -c '[ "$1" = "$2" ] && [ "$1" != "$3" ]' _ "$host_script_before" "$(sum_of "$old_script")" "$(sum_of "$pkg_script")"
check "earlier host script: the update exits 0, with no usage line from the host" bash -c '[ "$1" = 0 ] && ! printf "%s\n" "$2" | grep -q "^usage: bash demo/deploy-host.sh"' _ "$rc" "$out"
check "earlier host script: every update step ran from the staged copy, none from the folder's own copy" bash -c '
  grep -qE "[.]update/[0-9a-f]+/deploy-host.sh\" update-start" "$1" && grep -qE "[.]update/[0-9a-f]+/deploy-host.sh\" update-follow" "$1" && ! grep -qE "&& bash demo/deploy-host.sh (update-|configure|validate|label)" "$1"' _ "$c/calls-update"
check "earlier host script: the staged copy is put on the host before the runner starts, and the folder is first changed by the runner's rsync after it" bash -c '
  a=$(grep -n "cat > .*deploy-host.sh.new" "$1" | head -n 1 | cut -d: -f1); b=$(grep -n "update-start" "$1" | head -n 1 | cut -d: -f1); r=$(grep -n "^rsync .*--exclude=/demo/dataset/ .*/tree/ ./" "$1" | head -n 1 | cut -d: -f1)
  [ -n "$a" ] && [ -n "$b" ] && [ -n "$r" ] && [ "$a" -lt "$b" ] && [ "$b" -lt "$r" ]' _ "$c/calls-update"
check "earlier host script: the staged copy is the package's deploy-host.sh (not the checkout's), outside the folder, beside the staged tree only, mode 600" bash -c '
  f=$1/deploy-host.sh; [ -f "$f" ] && cmp -s "$f" "$2" && ! cmp -s "$f" "$3" && [ "$4" = 600 ] && [ "$(ls -A "$1" | tr "\n" " ")" = "deploy-host.sh tree " ]' _ "$stage_dir" "$pkg_script" "$root/demo/deploy-host.sh" "$(mode_of "$stage_dir/deploy-host.sh")"
check "earlier host script: host-check --install-now ran with the earlier deploy's cron line out and the lock naming the process update.hold names" install_held "$c/calls-update"
check "earlier host script: the host's deploy.log has the update's sync line" grep -q " sync the tree for [^ ]* was copied for the update" "$dep/demo/log/deploy.log"
check "earlier host script: the new volume's install ran, the digest is the new package's, the new files serve and cron is on" bash -c '
  grep -q "^install-now " "$1" && [ -n "$2" ] && [ "$2" != "$3" ] && [ "$(cat "$4/src/a.cls")" = two ] && [ "$5" = 1 ] && [ "$7" = "$6" ]' \
  _ "$c/calls-update" "$(digest_of)" "$first_digest" "$dep" "$(cron_lines)" "$(sum_of "$pkg_script")" "$(sum_of "$dep/demo/deploy-host.sh")"
check "earlier host script: the hold, the lock and the copy are gone and no holder process of this host is left" bash -c '
  [ ! -e "$1/demo/state/update.hold" ] && [ ! -e "$1/demo/state/host-check.lock" ] && [ ! -e "$1/demo/state/update-copy" ] \
  && ! ps -ax -o args= | grep -F -- "$2/" | grep -q "[d]eploy-host.sh update-hold"' _ "$dep" "$home"

# the staged copy cannot be put on the host: the update stops before update-begin, and nothing in the folder or the crontab changes
running_case stagefail
cp -R "$fake" "$c/fake3"
{
  echo '#!/bin/sh'
  echo 'case $* in *deploy-host.sh.new*) printf "ssh %s\n" "$*" >> "$CALLS"; exit 255 ;; esac'
  echo "exec $fake/ssh \"\$@\""
} > "$c/fake3/ssh"
chmod +x "$c/fake3/ssh"
out=$(cd / && env PATH="$c/fake3:$PATH" FAKE_DIR="$fdir" FAKE_HOME="$home" CALLS="$calls" TMPDIR="$tmp" DEMO_UPDATE_POLL=1 DEMO_DEPLOY_TEST_RESOLVER="$fake/resolve" DEMO_DEPLOY_TEST_EXPOSURE="$fake/exposure" \
  bash "$root/demo/deploy.sh" --config "$conf" --from "$tree" update 2>&1 </dev/null)
rc=$?
after_calls
check "a staged copy that cannot be put on the host: exit 1, one line, no update-begin, no rsync, the folder, the crontab and the label as before" bash -c '
  [ "$1" = 1 ] && [ "$(printf "%s\n" "$2" | grep -c "^deploy: this copy of deploy-host.sh could not be put on the host")" = 1 ] && ! grep -qE "update-begin|^rsync |^crontab-write" "$3" && [ "$4" = "$5" ] && [ "$6" = 1 ] && [ "$7" = "$8" ]' _ \
  "$rc" "$out" "$c/calls-update" "$(synced_sum "$dep")" "$folder_before" "$(cron_lines)" "$(label_of)" "$first_label"

# an rsync that fails on a host with the earlier script: the abort runs from the staged copy (the folder's copy would answer with its usage line)
earlier=1
running_case earlysync
check "earlier host script, a failed rsync: the first deploy, with the earlier deploy-host.sh on the host, exits 0" test "$up_rc" -eq 0
mkdir -p "$c/fake2"
cp "$fake"/* "$c/fake2/"
{
  echo '#!/bin/sh'
  echo 'printf "rsync %s\n" "$*" >> "$CALLS"'
  echo "case \$* in *'/tree/ ./'*) exit 23 ;; esac"
  echo "exec $real_rsync \"\$@\""
} > "$c/fake2/rsync"
chmod +x "$c/fake2/rsync"
out=$(cd / && env PATH="$c/fake2:$PATH" FAKE_DIR="$fdir" FAKE_HOME="$home" CALLS="$calls" TMPDIR="$tmp" DEMO_UPDATE_POLL=1 DEMO_DEPLOY_TEST_RESOLVER="$fake/resolve" DEMO_DEPLOY_TEST_EXPOSURE="$fake/exposure" \
  bash "$root/demo/deploy.sh" --config "$conf" --from "$tree" update 2>&1 </dev/null)
rc=$?
after_calls
check "earlier host script, a failed rsync: exit 1 naming the step sync, the runner (from the staged copy) put the earlier package back and logged it, cron is on, the label and the folder (still the earlier script) as before" bash -c '
  [ "$1" = 1 ] && printf "%s\n" "$2" | grep -q "^deploy: the update failed at step sync[.] The host runs the earlier package" && grep -qE "[.]update/[0-9a-f]+/deploy-host.sh\" update-start" "$3" \
    && grep -q " update the update ended at step sync: fell-back$" "${11}/demo/log/deploy.log" \
    && [ "$4" = 1 ] && [ "$5" = "$6" ] && [ "$7" = "$8" ] && [ "$9" = "${10}" ] && [ ! -e "${11}/demo/state/update.hold" ]' _ \
  "$rc" "$out" "$c/calls-update" "$(cron_lines)" "$(label_of)" "$first_label" "$(synced_sum "$dep")" "$folder_before" "$(sum_of "$dep/demo/deploy-host.sh")" "$(sum_of "$old_script")" "$dep"
earlier=

echo
[ "$fails" -eq 0 ]
