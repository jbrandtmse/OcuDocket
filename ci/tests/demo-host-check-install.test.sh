#!/usr/bin/env bash
# Tier 1, hermetic (Story 18.4): demo/host-check.sh against a fake docker, a fake id, a fake date and a fake reset.sh, run from a
# scratch copy of the tree under `env -i PATH=<fakes>:/usr/bin:/bin`, the way cron runs it. Pins:
#   - the daily install (Story 18.5): off with no valid DEMO_INSTALL_HOUR, not before the hour of serverTime and at the equal hour,
#     once a date, in place of a due restore, with the marker and the journal written before the stop, the host copy and the free
#     space checked before anything changes, the new volume named in the root .env before the earlier one is removed (and never a
#     volume that is mounted), every other line of the root .env kept byte for byte, the fall-back for a refused install, a late
#     one, a failed or hung preparation and a reset number that did not rise, the marker gone after each exit path (TERM and the
#     recovery of a killed run included), and the host's clock deciding nothing;
#   - the daily install's fall-back lands on the earlier volume: a root .env that names another volume stops the install before
#     anything changes, a fall-back whose own start fails keeps the journal and the next run finishes it, a failed write of the
#     root .env never removes the earlier volume, a removal Docker cannot confirm is not taken as done, and a DEMO_VOLUME in the
#     check's environment reaches no call;
# In every case: each log line starts with a UTC timestamp and one action word, no daily-install marker is left, no argument of any docker call
# and no file or output holds the fixture password or token, and every file written belongs to the running user with mode 600.
# Needs bash, python3 and the standard tools; no Docker. Prints one PASS or FAIL line per case (SKIP for the load row off macOS); on
# macOS that row keeps every core busy for about 30 s.
# The file is one of three that share demo-host-check-lib.sh (the fakes, new_case, run_check, verdict, hygiene and the helpers every case
# uses): demo-host-check.test.sh, demo-host-check-install.test.sh and demo-host-check-signal.test.sh.
set -u

. "$(cd "$(dirname "$0")" && pwd)/demo-host-check-lib.sh"

# --- the daily install (Story 18.5) ---

old_vol=ocdp_durable
new_vol=ocdp_durable_20261211100000
env_text='COMPOSE_FILE=docker-compose.yml:demo/compose.yml
OCUDOCKET_DATASET=supplied
SECOND=a b "c"
'
line_of() { calls | grep -n -- "$1" | head -n 1 | cut -d: -f1; }
volrm() { cat "$state/volrm" 2>/dev/null; }
mount_now() { cat "$state/mount" 2>/dev/null; }
day_of() { cat "$case_dir/demo/state/daily-install.day" 2>/dev/null; }
# daily_case <name> [hour]: a healthy instance whose status call (serverTime 2026-12-11T10:00:00Z) has nothing due, the demo/.env
# with the hour, a root .env, and fakes that let the install succeed: the new instance is healthy on its second look and its reset
# number is 5.
daily_case() {
  new_case "$1"
  mkdir -p "$case_dir/demo/state"
  printf 'DEMO_INSTALL_HOUR=%s\nDEMO_MIN_FREE_MB=100\n' "${2:-10}" > "$case_dir/demo/.env"
  printf '%s' "$env_text" > "$case_dir/.env"
  status_line 4 null 2026-12-11T10:00:00Z > "$state/status-seq"
  status_line 5 null 2026-12-11T10:04:00Z >> "$state/status-seq"
  printf 'exited \n' > "$state/ps-after-stop"
  printf 'running starting\nrunning healthy\n' > "$state/ps-after-up"
}
# no_install: the run changed nothing of the instance.
no_install() {
  [ "$(count_calls 'compose stop')" = 0 ] && [ "$(count_calls 'compose run')" = 0 ] && [ "$(count_calls 'compose up')" = 0 ] && [ "$(count_calls 'volume rm')" = 0 ] && [ ! -e "$case_dir/demo/state/daily-install.run" ] && [ ! -e "$case_dir/demo/state/daily-install" ]
}

# the hour and the off switch
for v in none 24 ab 1x 100; do
  daily_case "daily-off-$v"
  if [ "$v" = none ]; then : > "$case_dir/demo/.env"; else printf 'DEMO_INSTALL_HOUR=%s\n' "$v" > "$case_dir/demo/.env"; fi
  run_check
  verdict "no valid DEMO_INSTALL_HOUR ($v): the daily install is off, one not-due line" "$([ "$rc" -eq 0 ] && has_line not-due && no_install && ! has_line install && quiet && [ ! -e "$case_dir/demo/state/daily-install.day" ] && echo 0 || echo 1)"
  hygiene "daily-off-$v"
done

daily_case daily-hour-later 11
run_check
verdict "the hour is one later than serverTime's hour: no install, not-due" "$([ "$rc" -eq 0 ] && has_line not-due && no_install && ! has_line install && quiet && [ -z "$(day_of)" ] && echo 0 || echo 1)"
hygiene daily-hour-later

daily_case daily-hour-earlier 9
run_check
verdict "the hour is one earlier than serverTime's hour: the install runs" "$([ "$rc" -eq 0 ] && has_line installed && echo 0 || echo 1)"
hygiene daily-hour-earlier

daily_case daily-hour-zero 0
run_check
verdict "DEMO_INSTALL_HOUR=0 (the last of its lines is read): the install runs at 10:00" "$([ "$rc" -eq 0 ] && has_line installed && echo 0 || echo 1)"
hygiene daily-hour-zero

# hours written with a leading zero are read as base 10 (08 and 09 are not octal numbers)
daily_case daily-hour-09 09
status_line 4 null 2026-12-11T09:30:00Z > "$state/status-seq"
status_line 5 null 2026-12-11T09:34:00Z >> "$state/status-seq"
run_check
verdict "DEMO_INSTALL_HOUR=09 at serverTime 09:30: the install runs" "$([ "$rc" -eq 0 ] && has_line installed && echo 0 || echo 1)"
hygiene daily-hour-09

daily_case daily-hour-08 08
status_line 4 null 2026-12-11T08:00:00Z > "$state/status-seq"
status_line 5 null 2026-12-11T08:04:00Z >> "$state/status-seq"
run_check
verdict "DEMO_INSTALL_HOUR=08 at serverTime 08:00: the install runs" "$([ "$rc" -eq 0 ] && has_line installed && echo 0 || echo 1)"
hygiene daily-hour-08

daily_case daily-hour-09-early 09
status_line 4 null 2026-12-11T08:59:00Z > "$state/status-seq"
run_check
verdict "DEMO_INSTALL_HOUR=09 at serverTime 08:59: no install" "$([ "$rc" -eq 0 ] && has_line not-due && no_install && echo 0 || echo 1)"
hygiene daily-hour-09-early

# the install itself: nothing due
daily_case daily-ok
run_check
printf '%sDEMO_VOLUME=%s\n' "$env_text" "$new_vol" > "$state/env-want"
stop_n=$(line_of 'compose stop iris')
run_n=$(line_of 'compose run')
up_n=$(line_of 'compose up -d --no-deps iris')
verdict "the hour equals serverTime's hour, nothing due: install, installed with its seconds, no reset, no alert" "$([ "$rc" -eq 0 ] && has_line install && run_log | grep -qE " installed volume=$new_vol earlier=$old_vol resetNumber=5 seconds=[0-9]+\$" && [ "$(count_calls '^reset')" = 0 ] && has_line post-check && quiet && echo 0 || echo 1)"
verdict "the journal, the marker and the pending post-check exist when the instance is stopped, and the marker when the one-off container runs" "$([ -e "$state/marker-at-stop" ] && [ -e "$state/journal-at-stop" ] && [ -e "$state/pending-at-stop" ] && [ -e "$state/marker-at-run" ] && echo 0 || echo 1)"
verdict "the stop, the one-off container and the start come in that order, each once" "$([ -n "$stop_n" ] && [ -n "$run_n" ] && [ -n "$up_n" ] && [ "$stop_n" -lt "$run_n" ] && [ "$run_n" -lt "$up_n" ] && [ "$(count_calls 'compose stop')" = 1 ] && [ "$(count_calls 'compose run')" = 1 ] && [ "$(count_calls 'compose up')" = 1 ] && echo 0 || echo 1)"
run_line=$(calls | grep 'compose run')
run_ok=1
m12=$(shasum -a 256 "$case_dir/data/supplied/manifest.json" | cut -c1-12)
case $run_line in
  *'--rm --no-deps'*"DEMO_DATASET_ID=supplied"*"-v $case_dir/demo/dataset/supplied.$m12/upstream:/opt/demo/upstream:ro"*"-v $case_dir/demo/seed-volume.sh:/opt/demo/seed-volume.sh:ro"*"iris --after /opt/demo/seed-volume.sh @DEMO_VOLUME=$new_vol") run_ok=0 ;;
esac
verdict "the one-off container runs the seed script as --after, with the host copy named by the manifest's digest and the script mounted read-only and the new volume in its environment" "$run_ok"
verdict "the daily install's check names that copy: dataset.py check supplied <the copy's folder>" "$(calls | grep -qF "dataset.py check supplied $case_dir/demo/dataset/supplied.$m12" && echo 0 || echo 1)"
verdict "the stop and the sign-in calls carry no DEMO_VOLUME; the start carries the new volume" "$(! calls | sed -n "1,${stop_n}p" | grep -q DEMO_VOLUME && calls | sed -n "1,${stop_n}p" | grep -q 'exec -T caddy' && calls | grep -q "compose up -d --no-deps iris @DEMO_VOLUME=$new_vol\$" && echo 0 || echo 1)"
verdict "the root .env keeps every other line byte for byte and gains DEMO_VOLUME=<new>" "$(cmp -s "$case_dir/.env" "$state/env-want" && echo 0 || echo 1)"
verdict "the earlier volume is removed once, after the .env names the new one, and only the earlier one" "$([ "$(volrm)" = "$old_vol env=$new_vol mount=$new_vol" ] && echo 0 || echo 1)"
verdict "the instance mounts the new volume; the marker, the journal and the pending file are gone; the day file holds the date" "$([ "$(mount_now)" = "$new_vol" ] && [ ! -e "$case_dir/demo/state/daily-install" ] && [ ! -e "$case_dir/demo/state/daily-install.run" ] && [ ! -e "$case_dir/demo/state/post-check.pending" ] && [ "$(day_of)" = 2026-12-11 ] && echo 0 || echo 1)"
hygiene daily-ok

# a second run on the same date
printf '%s\n' "$(status_line 5 null 2026-12-11T10:09:00Z)" >> "$state/status-seq"
run_check
verdict "a second run that date: no second install, not-due" "$([ "$rc" -eq 0 ] && has_line not-due && [ "$(count_calls 'compose stop')" = 1 ] && [ "$(count_calls 'compose run')" = 1 ] && [ "$(volrm | wc -l | tr -d ' ')" = 1 ] && echo 0 || echo 1)"
hygiene daily-ok-again

daily_case daily-day-file
put_state daily-install.day "2026-12-11
"
run_check
verdict "the date's attempt is already made: no install, not-due" "$([ "$rc" -eq 0 ] && has_line not-due && [ "$(count_calls 'compose stop')" = 0 ] && quiet && echo 0 || echo 1)"
hygiene daily-day-file

daily_case daily-day-yesterday
put_state daily-install.day "2026-12-10
"
run_check
verdict "an attempt of the day before does not stop today's install" "$([ "$rc" -eq 0 ] && has_line installed && [ "$(day_of)" = 2026-12-11 ] && echo 0 || echo 1)"
hygiene daily-day-yesterday

# in place of a due restore
daily_case daily-restore-due
status_line 4 2026-12-11T09:59:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
status_line 5 null 2026-12-11T10:04:00Z >> "$state/status-seq"
run_check
verdict "a restore is due: the install runs in its place, reset.sh is not run, and no restore line is logged" "$([ "$rc" -eq 0 ] && has_line installed && [ "$(count_calls '^reset')" = 0 ] && ! has_line restore && quiet && echo 0 || echo 1)"
hygiene daily-restore-due

daily_case daily-restore-backoff
status_line 4 2026-12-11T09:59:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
status_line 5 null 2026-12-11T10:04:00Z >> "$state/status-seq"
put_state restore.wait "5
"
run_check
verdict "a restore due during a restore back-off: the install runs in its place and the back-off count is removed" "$([ "$rc" -eq 0 ] && has_line installed && [ "$(count_calls '^reset')" = 0 ] && ! has_line restore-wait && [ ! -e "$case_dir/demo/state/restore.wait" ] && echo 0 || echo 1)"
hygiene daily-restore-backoff

# the host's clock decides nothing
daily_case daily-clock-1970
printf '1970-01-01T00:00:00Z\n' > "$state/date"
run_check
verdict "the host clock at 1970: the install still runs and the day file holds serverTime's date" "$([ "$rc" -eq 0 ] && has_line installed && [ "$(day_of)" = 2026-12-11 ] && echo 0 || echo 1)"
hygiene daily-clock-1970
daily_case daily-clock-2099 11
printf '2099-01-01T12:00:00Z\n' > "$state/date"
run_check
verdict "the host clock at 2099 (hour 12) and the hour 11 against serverTime's hour 10: no install" "$([ "$rc" -eq 0 ] && has_line not-due && no_install && echo 0 || echo 1)"
hygiene daily-clock-2099

# the dataset's name
daily_case daily-dataset-name
printf 'COMPOSE_FILE=a\nOCUDOCKET_DATASET="second"\nOCUDOCKET_DATASET=%s\n' "'other'" > "$case_dir/.env"
run_check
o12=$(shasum -a 256 "$case_dir/data/other/manifest.json" | cut -c1-12)
verdict "the last OCUDOCKET_DATASET= line of the root .env, without its quotes, names the host copy" "$(calls | grep -q "dataset.py check other $case_dir/demo/dataset/other.$o12\$" && calls | grep 'compose run' | grep -qF -e "/demo/dataset/other.$o12/upstream:" -e 'DEMO_DATASET_ID=other' && echo 0 || echo 1)"
hygiene daily-dataset-name
daily_case daily-dataset-unsafe
printf 'OCUDOCKET_DATASET=../x\n' > "$case_dir/.env"
run_check
verdict "a dataset name that is not a plain name: alert install, nothing changed" "$([ "$rc" -eq 0 ] && alerts | grep -q ' ALERT install ' && [ "$(count_calls 'dataset.py')" = 0 ] && no_install && echo 0 || echo 1)"
hygiene daily-dataset-unsafe

# the host's checks, with nothing changed yet
daily_case daily-copybad
: > "$state/copy-bad"
run_check
verdict "the host copy does not match: alert install with the check's line, nothing stopped, no marker, no journal, no volume change" "$([ "$rc" -eq 0 ] && alerts | grep -q ' ALERT install The host copy of the dataset does not match its manifest: FAIL supplied' && [ "$(n_alerts)" = 1 ] && no_install && [ ! -e "$state/marker-at-stop" ] && cmp -s "$case_dir/.env" <(printf '%s' "$env_text") && echo 0 || echo 1)"
rm -f "$state/copy-bad"
run_check
verdict "the attempt made that date was this one: the repaired copy is not installed until the next date" "$([ "$rc" -eq 0 ] && has_line not-due && no_install && echo 0 || echo 1)"
hygiene daily-copybad

daily_case daily-lowspace
printf 'DEMO_INSTALL_HOUR=10\nDEMO_MIN_FREE_MB=5000\n' > "$case_dir/demo/.env"
printf '%s\n' "$df_low" > "$state/df-out"
run_check
verdict "the free space is below DEMO_MIN_FREE_MB: alert install, nothing stopped, no marker" "$([ "$rc" -eq 0 ] && alerts | grep -q ' ALERT install The volume has 1000 MB free, below the 5000 MB the daily install needs' && no_install && echo 0 || echo 1)"
hygiene daily-lowspace

daily_case daily-space-unreadable
: > "$state/df-out"
run_check
verdict "the free space cannot be read: alert install, nothing stopped" "$([ "$rc" -eq 0 ] && alerts | grep -q ' ALERT install The volume.s free space could not be read' && no_install && echo 0 || echo 1)"
hygiene daily-space-unreadable

# a failure from the stop on: the earlier volume serves again
fallback_checks() { # <name> <step> <reason fragment>: what every fall-back leaves behind
  verdict "$1: fell-back, the alert install names the step ($2) and the reason, the exit is 0" "$([ "$rc" -eq 0 ] && run_log | grep -q " fell-back volume=$old_vol step=$2 resetNumber=4 seconds=[0-9]*\$" && [ "$(alerts | grep -c ' ALERT install ')" = 1 ] && alerts | grep ' ALERT install ' | grep -qE "fell back at step $2: $3" && echo 0 || echo 1)"
  verdict "$1: the earlier volume serves again (the .env is as it was), the new volume is removed and the earlier is not, the one-off container is removed" "$([ "$(mount_now)" = "$old_vol" ] && cmp -s "$case_dir/.env" <(printf '%s' "$env_text") && [ "$(volrm)" = "$new_vol env=none mount=$old_vol" ] && calls | grep -q "^rm -f ${new_vol}_seed" && echo 0 || echo 1)"
  verdict "$1: the marker, the journal and the pending file are gone, the post-check ran, the reset number is the earlier one" "$([ ! -e "$case_dir/demo/state/daily-install" ] && [ ! -e "$case_dir/demo/state/daily-install.run" ] && [ ! -e "$case_dir/demo/state/post-check.pending" ] && has_line post-check && has_line fell-back && ! has_line installed && echo 0 || echo 1)"
}
daily_case daily-fails
status_line 4 null 2026-12-11T10:00:00Z > "$state/status-seq"
printf 'OcuDocket could not be installed: a table differs.\n' > "$state/failed-out"
run_check
fallback_checks "the new install writes failed" install "OcuDocket could not be installed: a table differs"
verdict "the start on the new volume was made once, and the start on the earlier volume carries no DEMO_VOLUME" "$([ "$(count_calls 'compose up')" = 2 ] && [ "$(count_calls "compose up -d --no-deps iris @DEMO_VOLUME=$new_vol")" = 1 ] && [ "$(count_calls 'compose up -d --no-deps iris$')" = 1 ] && echo 0 || echo 1)"
hygiene daily-fails

daily_case daily-late
printf 'running starting\n' > "$state/ps-after-up"
status_line 4 null 2026-12-11T10:00:00Z > "$state/status-seq"
run_check DEMO_INSTALL_WAIT=2
fallback_checks "the install is not ready within DEMO_INSTALL_WAIT" install 'not ready in [0-9]* s'
hygiene daily-late

daily_case daily-prepfails
status_line 4 null 2026-12-11T10:00:00Z > "$state/status-seq"
: > "$state/prep-fails"
run_check
fallback_checks "the one-off container fails" prepare 'the one-off container ended with status 3'
verdict "the one-off container fails: the new volume's install is never started" "$([ "$(count_calls 'compose up')" = 1 ] && ! calls | grep 'compose up' | grep -q DEMO_VOLUME && echo 0 || echo 1)"
hygiene daily-prepfails

daily_case daily-prephang
status_line 4 null 2026-12-11T10:00:00Z > "$state/status-seq"
: > "$state/prep-hang"
run_check DEMO_INSTALL_WAIT=2
fallback_checks "the one-off container does not end in the budget" prepare 'the one-off container did not end in [0-9]* s'
hygiene daily-prephang

daily_case daily-notlater
status_line 4 null 2026-12-11T10:00:00Z > "$state/status-seq"
status_line 4 null 2026-12-11T10:04:00Z >> "$state/status-seq"
run_check
fallback_checks "the new reset number is not above the earlier" install 'the reset number 4 is not above 4'
hygiene daily-notlater

daily_case daily-stopfails
status_line 4 null 2026-12-11T10:00:00Z > "$state/status-seq"
: > "$state/stop-fails"
run_check
verdict "docker compose cannot stop the instance: fell back at prepare, the marker is gone" "$([ "$rc" -eq 0 ] && has_line fell-back && alerts | grep -q 'fell back at step prepare: docker compose could not stop the instance' && [ "$(count_calls 'compose run')" = 0 ] && echo 0 || echo 1)"
hygiene daily-stopfails

daily_case daily-stopfails-absent
status_line 4 null 2026-12-11T10:00:00Z > "$state/status-seq"
: > "$state/stop-fails"
: > "$state/volume-absent"
run_check
verdict "the stop fails and the new volume was never made: the alert names the stop only, not a volume that could not be removed" "$([ "$rc" -eq 0 ] && has_line fell-back && alerts | grep -q 'fell back at step prepare: docker compose could not stop the instance\.$' && ! alerts | grep -q 'could not be removed' && echo 0 || echo 1)"
hygiene daily-stopfails-absent

daily_case daily-upfails
status_line 4 null 2026-12-11T10:00:00Z > "$state/status-seq"
: > "$state/up-fails"
run_check
verdict "docker compose cannot start the instance on the new volume: fell back at install" "$([ "$rc" -eq 0 ] && has_line fell-back && alerts | grep -q "fell back at step install: docker compose could not start the instance on $new_vol" && [ "$(mount_now)" = "$old_vol" ] && echo 0 || echo 1)"
hygiene daily-upfails

daily_case daily-fallback-unhealthy
status_line 4 null 2026-12-11T10:00:00Z > "$state/status-seq"
printf 'OcuDocket could not be installed: x.\n' > "$state/failed-out"
printf 'running starting\n' > "$state/ps-after-fallback"
run_check DEMO_CHECK_WAIT=2
verdict "the earlier volume does not become healthy again: alert start as well, and no post-check" "$([ "$rc" -eq 0 ] && has_line fell-back && alerts | grep -q ' ALERT start The instance was not healthy' && alerts | grep -q ' ALERT install ' && ! has_line post-check && [ -e "$case_dir/demo/state/post-check.pending" ] && echo 0 || echo 1)"
hygiene daily-fallback-unhealthy

# the earlier volume cannot be removed after the switch
daily_case daily-volrm-fails
: > "$state/volume-rm-fails"
run_check
verdict "the earlier volume cannot be removed: the switch stands, installed is logged, one alert install names the volume" "$([ "$rc" -eq 0 ] && printf '%sDEMO_VOLUME=%s\n' "$env_text" "$new_vol" | cmp -s "$case_dir/.env" - && has_line installed && [ "$(n_alerts)" = 1 ] && alerts | grep -q " ALERT install The earlier volume $old_vol could not be removed" && echo 0 || echo 1)"
hygiene daily-volrm-fails

daily_case daily-volrm-unanswered
: > "$state/volume-absent"
: > "$state/volume-ls-fails"
run_check
verdict "the earlier volume's removal and inspection fail and Docker does not answer a listing: not taken as removed, one alert install names the volume" "$([ "$rc" -eq 0 ] && has_line installed && alerts | grep -q " ALERT install The earlier volume $old_vol could not be removed" && echo 0 || echo 1)"
hygiene daily-volrm-unanswered

# the root .env cannot be written: the earlier volume is never removed
daily_case daily-env-write-fails
: > "$state/env-mv-fails"
run_check
verdict "the root .env cannot be written: fell back at install, the earlier volume is never removed, the .env is as it was, no temporary file is left" "$([ "$rc" -eq 0 ] && alerts | grep -q 'fell back at step install: the root .env could not be written' && [ "$(volrm)" = "$new_vol env=none mount=$old_vol" ] && [ "$(mount_now)" = "$old_vol" ] && cmp -s "$case_dir/.env" <(printf '%s' "$env_text") && [ ! -e "$case_dir/.env.host-check.tmp" ] && echo 0 || echo 1)"
hygiene daily-env-write-fails

# the fall-back's own start fails: the journal stays until a run is back on the earlier volume
daily_case daily-fallback-upfails
status_line 4 null 2026-12-11T10:00:00Z > "$state/status-seq"
printf 'OcuDocket could not be installed: x.\n' > "$state/failed-out"
: > "$state/fallback-up-fails"
run_check
verdict "the fall-back's start fails and the instance still mounts the new volume: the journal stays, no volume is removed, the marker goes, no fell-back line, and the alert install says so" "$([ "$rc" -eq 0 ] && [ "$(mount_now)" = "$new_vol" ] && grep -qx "old=$old_vol new=$new_vol step=install" "$case_dir/demo/state/daily-install.run" && [ -z "$(volrm)" ] && [ ! -e "$case_dir/demo/state/daily-install" ] && ! has_line fell-back && alerts | grep -q " ALERT install The daily install could not fall back to $old_vol at step install: OcuDocket could not be installed: x" && echo 0 || echo 1)"
hygiene daily-fallback-upfails
rm -f "$state/fallback-up-fails"
run_check
verdict "the next run falls back again before anything else: the earlier volume serves, the new volume is removed, the journal goes, the .env is as it was" "$([ "$rc" -eq 0 ] && [ "$(mount_now)" = "$old_vol" ] && [ "$(volrm)" = "$new_vol env=none mount=$old_vol" ] && has_line fell-back && [ ! -e "$case_dir/demo/state/daily-install.run" ] && cmp -s "$case_dir/.env" <(printf '%s' "$env_text") && echo 0 || echo 1)"
hygiene daily-fallback-upfails-recovered

# the fall-back starts the volume the root .env names: before anything changes, it must be the mounted one
daily_case daily-env-elsewhere
printf '%sDEMO_VOLUME=ocdp_durable_other\n' "$env_text" > "$case_dir/.env"
run_check
verdict "the root .env names another volume than the mounted one: alert install, nothing stopped or changed" "$([ "$rc" -eq 0 ] && alerts | grep -q " ALERT install The root .env does not name the volume the instance mounts ($old_vol)" && no_install && echo 0 || echo 1)"
hygiene daily-env-elsewhere

# a DEMO_VOLUME in the check's own environment reaches no Compose call
daily_case daily-fails-stray-env
status_line 4 null 2026-12-11T10:00:00Z > "$state/status-seq"
printf 'OcuDocket could not be installed: x.\n' > "$state/failed-out"
run_check DEMO_VOLUME=ocdp_durable_stray
verdict "DEMO_VOLUME in the check's environment: no call carries it, and the fall-back starts the earlier volume" "$([ "$rc" -eq 0 ] && ! calls | grep -q 'DEMO_VOLUME=ocdp_durable_stray' && [ "$(mount_now)" = "$old_vol" ] && has_line fell-back && echo 0 || echo 1)"
hygiene daily-fails-stray-env

# a run with nothing due removes the restore back-off count, the install's failure included
daily_case daily-fails-backoff
status_line 4 null 2026-12-11T10:00:00Z > "$state/status-seq"
printf 'OcuDocket could not be installed: x.\n' > "$state/failed-out"
put_state restore.wait "5
"
run_check
verdict "an install that fails in a run with nothing due: the restore back-off count is removed" "$([ "$rc" -eq 0 ] && has_line fell-back && [ ! -e "$case_dir/demo/state/restore.wait" ] && echo 0 || echo 1)"
hygiene daily-fails-backoff

# the last DEMO_INSTALL_HOUR line decides: an empty one appended turns the install off
daily_case daily-hour-appended-off
printf 'DEMO_INSTALL_HOUR=10\nDEMO_MIN_FREE_MB=100\nDEMO_INSTALL_HOUR=\n' > "$case_dir/demo/.env"
run_check
verdict "DEMO_INSTALL_HOUR=10, then an empty DEMO_INSTALL_HOUR= line: the daily install is off" "$([ "$rc" -eq 0 ] && has_line not-due && no_install && ! has_line install && echo 0 || echo 1)"
hygiene daily-hour-appended-off

# the root .env in other shapes
env_case() { # <name> <.env text (printf %b escapes; @OLD@ and @NEW@ are the volumes) or NONE> <expected text>
  local before=$2 want=$3
  daily_case "$1"
  before=${before//@OLD@/$old_vol}
  want=${want//@OLD@/$old_vol}
  want=${want//@NEW@/$new_vol}
  if [ "$2" = NONE ]; then rm -f "$case_dir/.env"; else printf '%b' "$before" > "$case_dir/.env"; fi
  run_check
  printf '%b' "$want" > "$state/env-want-case"
  verdict "$1" "$([ "$rc" -eq 0 ] && has_line installed && cmp -s "$case_dir/.env" "$state/env-want-case" && echo 0 || echo 1)"
  hygiene "$1"
}
env_case "a root .env with no final newline: a newline is added before the line, every line kept" 'A=1\nB=2' 'A=1\nB=2\nDEMO_VOLUME=@NEW@\n'
env_case "a root .env that has a DEMO_VOLUME line: that line is replaced in place, every other line kept" 'A=1\nDEMO_VOLUME=@OLD@\nB=2 c\r\nC=3\n' 'A=1\nDEMO_VOLUME=@NEW@\nB=2 c\r\nC=3\n'
env_case "a root .env with two DEMO_VOLUME lines: the last one is replaced, as the last one wins" 'DEMO_VOLUME=a\nX=1\nDEMO_VOLUME=@OLD@\n' 'DEMO_VOLUME=a\nX=1\nDEMO_VOLUME=@NEW@\n'
env_case "no root .env: the file is created with the one line" NONE 'DEMO_VOLUME=@NEW@\n'
env_case "a root .env with a DEMO_VOLUME line on its first line" 'DEMO_VOLUME=@OLD@\nZ=9\n' 'DEMO_VOLUME=@NEW@\nZ=9\n'

# TERM during the install wait, then the next run finishes the journal
daily_case daily-term
printf 'running starting\n' > "$state/ps-after-up"
: > "$state/hang-after-up"
env -i PATH="$fake:/usr/bin:/bin" HOME="$case_dir" FAKE_DIR="$state" DEMO_CHECK_POLL=0 DEMO_CHECK_WAIT=2 DEMO_CHECK_BEAT=2 DEMO_INSTALL_WAIT=20 bash "$case_dir/demo/host-check.sh" >/dev/null 2>&1 </dev/null &
runner=$!
waited=0
while [ ! -e "$state/hanging" ] && [ "$waited" -lt 100 ]; do
  sleep 0.1
  waited=$((waited + 1))
done
marker_held=0
[ -e "$case_dir/demo/state/daily-install" ] && marker_held=1
kill -TERM "$runner" 2>/dev/null
wait "$runner" 2>/dev/null
rc=$?
out=$(run_log)
verdict "TERM during the install wait: exit 143, the marker and the lock are gone, the journal is left at step install" "$([ "$marker_held" = 1 ] && [ "$rc" -eq 143 ] && [ ! -e "$case_dir/demo/state/daily-install" ] && [ ! -e "$case_dir/demo/state/host-check.lock" ] && grep -qx "old=$old_vol new=$new_vol step=install" "$case_dir/demo/state/daily-install.run" && echo 0 || echo 1)"
hygiene daily-term
rm -f "$state/hang-after-up" "$state/hanging"
: > "$state/status-count"
status_line 4 null 2026-12-11T10:09:00Z > "$state/status-seq"
run_check
fallback_checks "the run after a TERM finishes the journal" install 'an earlier run ended before the install was ready'
verdict "the run after a TERM: the journal is finished before anything else, and the date is not installed again" "$([ "$(count_calls 'compose stop')" = 1 ] && [ -z "$(run_log | sed -n '1,/ fell-back /p' | grep ' not-due ')" ] && echo 0 || echo 1)"
hygiene daily-term-recovered

# a journal left by a killed run
recover_case() { # <name> <step> <the .env names the new volume: 1|0> <mounted volume>
  daily_case "$1"
  put_state daily-install.run "old=$old_vol new=$new_vol step=$2
"
  put_state daily-install "x
"
  put_state post-check.pending ""
  put_state daily-install.day "2026-12-11
"
  if [ "$3" = 1 ]; then printf 'DEMO_VOLUME=%s\n' "$new_vol" >> "$case_dir/.env"; fi
  printf '%s\n' "$4" > "$state/mount"
}
recover_case daily-recover-switched switched 1 "$new_vol"
run_check
verdict "a journal at step switched: the earlier volume is removed (the .env names the new one), the marker and the journal go, no stop and no start" "$([ "$rc" -eq 0 ] && [ "$(volrm)" = "$old_vol env=$new_vol mount=$new_vol" ] && has_line installed && [ ! -e "$case_dir/demo/state/daily-install.run" ] && [ "$(count_calls 'compose \(stop\|run\|up\)')" = 0 ] && quiet && echo 0 || echo 1)"
verdict "a journal at step switched: the owed post-check runs in that run" "$(has_line post-check && [ ! -e "$case_dir/demo/state/post-check.pending" ] && echo 0 || echo 1)"
hygiene daily-recover-switched

recover_case daily-recover-env switched 1 "$new_vol"
put_state daily-install.run "old=$old_vol new=$new_vol step=install
"
run_check
verdict "a journal at step install whose .env already names the new volume is finished, not rolled back" "$([ "$rc" -eq 0 ] && [ "$(volrm)" = "$old_vol env=$new_vol mount=$new_vol" ] && [ "$(count_calls 'compose up')" = 0 ] && ! has_line fell-back && echo 0 || echo 1)"
hygiene daily-recover-env

recover_case daily-recover-mounted switched 1 "$old_vol"
run_check
verdict "the earlier volume is still mounted: it is not removed, the alert install names it, the marker and the journal go" "$([ "$rc" -eq 0 ] && [ -z "$(volrm)" ] && alerts | grep -q " ALERT install The earlier volume $old_vol could not be removed" && [ ! -e "$case_dir/demo/state/daily-install.run" ] && echo 0 || echo 1)"
hygiene daily-recover-mounted

recover_case daily-recover-fallback prepare 0 "$new_vol"
status_line 4 null 2026-12-11T10:09:00Z > "$state/status-seq"
run_check
fallback_checks "a journal at step prepare" prepare 'an earlier run ended before the install was ready'
hygiene daily-recover-fallback

recover_case daily-recover-garbled prepare 0 "$old_vol"
put_state daily-install.run "old=../x new=$new_vol step=prepare
"
run_check
verdict "a journal that names an unusable volume: alert install, the marker and the journal go, no volume is removed" "$([ "$rc" -eq 0 ] && alerts | grep -q ' ALERT install The journal of an earlier daily install could not be read' && [ -z "$(volrm)" ] && [ "$(count_calls 'compose up')" = 0 ] && [ ! -e "$case_dir/demo/state/daily-install.run" ] && echo 0 || echo 1)"
hygiene daily-recover-garbled

# DW-92 on a recovered journal: the owed post-check is written before the fall-back's start and before the switch is finished
recover_case daily-recover-fallback-nopending prepare 0 "$new_vol"
rm -f "$case_dir/demo/state/post-check.pending"
status_line 4 null 2026-12-11T10:09:00Z > "$state/status-seq"
run_check
verdict "a recovered fall-back with no pending file: the pending file exists when the instance is started on the earlier volume, and the post-check runs once" "$([ "$rc" -eq 0 ] && [ -e "$state/pending-at-fallback-up" ] && [ "$(run_log | grep -c ' post-check tasks')" = 1 ] && [ ! -e "$case_dir/demo/state/post-check.pending" ] && echo 0 || echo 1)"
hygiene daily-recover-fallback-nopending

recover_case daily-recover-switched-nopending switched 1 "$new_vol"
rm -f "$case_dir/demo/state/post-check.pending"
run_check
verdict "a recovered switch with no pending file: the post-check is owed from the switch and runs once in that run" "$([ "$rc" -eq 0 ] && has_line installed && [ "$(run_log | grep -c ' post-check tasks')" = 1 ] && [ ! -e "$case_dir/demo/state/post-check.pending" ] && echo 0 || echo 1)"
hygiene daily-recover-switched-nopending

# the daily install needs an answer from the status call
daily_case daily-status-fails
: > "$state/status-fails"
run_check
verdict "the hour is reached and the status call does not answer: alert status, no install, no attempt recorded, nothing changed" "$([ "$rc" -eq 0 ] && alerts | grep -q ' ALERT status ' && no_install && [ ! -e "$case_dir/demo/state/daily-install.day" ] && ! has_line install && echo 0 || echo 1)"
hygiene daily-status-fails

# the alert install clears when a later daily install succeeds
daily_case daily-alert-clears
put_state alerts.active "install
"
mkdir -p "$case_dir/demo/log"
printf '2026-12-10T10:00:00Z ALERT install The daily install fell back at step install: x.\n' > "$case_dir/demo/log/alerts.log"
chmod 600 "$case_dir/demo/log/alerts.log"
run_check
verdict "an install alert raised on an earlier date is cleared, once, by a daily install that succeeds" "$([ "$rc" -eq 0 ] && has_line installed && [ "$(alerts | grep -c ' CLEARED install')" = 1 ] && ! grep -qx install "$case_dir/demo/state/alerts.active" && echo 0 || echo 1)"
hygiene daily-alert-clears

# TERM while a later run recovers a killed install: the killed run's marker goes with this run, the journal stays
recover_case daily-recover-term prepare 0 "$old_vol"
: > "$state/hang"
env -i PATH="$fake:/usr/bin:/bin" HOME="$case_dir" FAKE_DIR="$state" DEMO_CHECK_POLL=0 DEMO_CHECK_WAIT=2 DEMO_CHECK_BEAT=2 DEMO_INSTALL_WAIT=20 bash "$case_dir/demo/host-check.sh" >/dev/null 2>&1 </dev/null &
runner=$!
waited=0
while [ ! -e "$state/hanging" ] && [ "$waited" -lt 100 ]; do
  sleep 0.1
  waited=$((waited + 1))
done
kill -TERM "$runner" 2>/dev/null
wait "$runner" 2>/dev/null
rc=$?
out=$(run_log)
verdict "TERM while a later run recovers a killed install: exit 143, the killed run's marker is gone, the journal stays for the next run" "$([ -e "$state/hanging" ] && [ "$rc" -eq 143 ] && [ ! -e "$case_dir/demo/state/daily-install" ] && [ -e "$case_dir/demo/state/daily-install.run" ] && echo 0 || echo 1)"
rm -f "$state/hang" "$state/hanging"
hygiene daily-recover-term

# --- the code update: host-check.sh --install-now (Story 18.8, DW-114) ---

image_id=sha256:0a1b2c3d4e5f
tags() { cat "$state/tags" 2>/dev/null; }
check_args=""

# now_run: runs the check with --install-now.
now_run() {
  check_args=--install-now
  run_check "$@"
  check_args=""
}

# it ignores the hour: the daily install is set for hour 23 and serverTime's hour is 10
daily_case now-hour 23
now_run
verdict "--install-now with the hour later than serverTime's: the install runs, installed is logged, the exit is 0, no alert" "$([ "$rc" -eq 0 ] && has_line installed && [ "$(count_calls 'compose stop')" = 1 ] && [ "$(count_calls 'compose run')" = 1 ] && quiet && echo 0 || echo 1)"
verdict "--install-now writes the earlier image to the journal (image=<id>) before the stop and tags nothing on success" "$([ -e "$state/journal-at-stop" ] && grep -qx "old=$old_vol new=$new_vol step=prepare image=$image_id" "$state/journal-text-at-stop" && [ -z "$(tags)" ] && echo 0 || echo 1)"
verdict "--install-now: the root .env names the new volume, the earlier volume is removed, the day file holds the date, nothing is left" "$([ "$(mount_now)" = "$new_vol" ] && [ "$(volrm)" = "$old_vol env=$new_vol mount=$new_vol" ] && [ "$(day_of)" = 2026-12-11 ] && [ ! -e "$case_dir/demo/state/daily-install.run" ] && echo 0 || echo 1)"
hygiene now-hour

daily_case now-nohour
printf 'DEMO_MIN_FREE_MB=100\n' > "$case_dir/demo/.env"
now_run
verdict "--install-now with no DEMO_INSTALL_HOUR at all: the install runs" "$([ "$rc" -eq 0 ] && has_line installed && echo 0 || echo 1)"
hygiene now-nohour

daily_case now-dayfile 23
put_state daily-install.day "2026-12-11
"
now_run
verdict "--install-now with the day's attempt already made: the install runs again" "$([ "$rc" -eq 0 ] && has_line installed && [ "$(count_calls 'compose stop')" = 1 ] && echo 0 || echo 1)"
hygiene now-dayfile

daily_case now-restore-due 23
status_line 4 2026-12-11T09:59:00Z 2026-12-11T10:00:00Z > "$state/status-seq"
status_line 5 null 2026-12-11T10:04:00Z >> "$state/status-seq"
now_run
verdict "--install-now with a restore due: the install runs and reset.sh does not" "$([ "$rc" -eq 0 ] && has_line installed && [ "$(count_calls '^reset')" = 0 ] && echo 0 || echo 1)"
hygiene now-restore-due

# a bare run is what it was
daily_case now-bare 10
run_check
verdict "a bare run reads no image, writes no image to the journal and tags nothing" "$([ "$rc" -eq 0 ] && has_line installed && [ "$(count_calls '{{.Image}}')" = 0 ] && ! grep -q 'image=' "$state/journal-text-at-stop" && [ -z "$(tags)" ] && echo 0 || echo 1)"
hygiene now-bare
daily_case now-bare-late 23
run_check
verdict "a bare run before the hour does not install, as before" "$([ "$rc" -eq 0 ] && has_line not-due && no_install && echo 0 || echo 1)"
hygiene now-bare-late

# a fall-back tags the earlier image back before the instance starts on the earlier volume
daily_case now-fallback 23
: > "$state/prep-fails"
now_run
up_n=$(calls | grep -n 'compose up -d --no-deps iris' | tail -n 1 | cut -d: -f1)
tag_n=$(line_of "tag $image_id ocdp-iris")
verdict "--install-now whose preparation fails: it falls back, exits 1 and raises install" "$([ "$rc" -eq 1 ] && has_line fell-back && [ "$(alerts | grep -c ' ALERT install ')" = 1 ] && [ "$(mount_now)" = "$old_vol" ] && echo 0 || echo 1)"
verdict "the earlier image is tagged <project>-iris before the instance starts on the earlier volume, once" "$([ "$(tags)" = "$image_id ocdp-iris" ] && [ -n "$tag_n" ] && [ -n "$up_n" ] && [ "$tag_n" -lt "$up_n" ] && run_log | grep -q ' install the earlier image is tagged back as ocdp-iris' && echo 0 || echo 1)"
verdict "--install-now's fall-back: the earlier volume serves (the .env is as it was), the new volume and the one-off container are removed, the marker, the journal and the pending file are gone" "$([ "$(mount_now)" = "$old_vol" ] && cmp -s "$case_dir/.env" <(printf '%s' "$env_text") && [ "$(volrm)" = "$new_vol env=none mount=$old_vol" ] && [ ! -e "$case_dir/demo/state/daily-install" ] && [ ! -e "$case_dir/demo/state/daily-install.run" ] && [ ! -e "$case_dir/demo/state/post-check.pending" ] && echo 0 || echo 1)"
hygiene now-fallback

daily_case now-fallback-tagfail 23
: > "$state/prep-fails"
: > "$state/tag-fails"
now_run
verdict "a tag that fails does not stop the fall-back: the earlier volume still serves, and the log says the tag failed" "$([ "$rc" -eq 1 ] && has_line fell-back && [ "$(mount_now)" = "$old_vol" ] && run_log | grep -q ' install the earlier image could not be tagged back' && echo 0 || echo 1)"
hygiene now-fallback-tagfail

# the instance must be healthy and readable
daily_case now-stopped 23
printf 'exited \n' > "$state/ps-seq"
now_run
verdict "--install-now with a stopped instance: alert install, exit 1, nothing stopped or removed" "$([ "$rc" -eq 1 ] && alerts | grep -q ' ALERT install The code update needs a healthy instance' && [ "$(count_calls 'compose stop')" = 0 ] && [ "$(count_calls 'volume rm')" = 0 ] && echo 0 || echo 1)"
hygiene now-stopped
daily_case now-status-fails 23
: > "$state/status-fails"
now_run
verdict "--install-now with a status call that does not answer: alert status, exit 1, nothing stopped" "$([ "$rc" -eq 1 ] && alerts | grep -q ' ALERT status ' && [ "$(count_calls 'compose stop')" = 0 ] && echo 0 || echo 1)"
hygiene now-status-fails
daily_case now-image-fails 23
: > "$state/image-fails"
now_run
verdict "--install-now with an image that cannot be read: alert install, exit 1, nothing stopped, no journal" "$([ "$rc" -eq 1 ] && alerts | grep -q ' ALERT install The instance.s image could not be read' && [ "$(count_calls 'compose stop')" = 0 ] && no_install && echo 0 || echo 1)"
hygiene now-image-fails
daily_case now-image-odd 23
printf 'not-an-image\n' > "$state/image"
now_run
verdict "--install-now with an image id that is not a sha256 id: alert install, nothing stopped" "$([ "$rc" -eq 1 ] && alerts | grep -q ' ALERT install The instance.s image could not be read' && [ "$(count_calls 'compose stop')" = 0 ] && echo 0 || echo 1)"
hygiene now-image-odd

# recover_install with a journal of an update: the image of the journal is tagged back
daily_case now-recover 23
put_state daily-install.run "old=$old_vol new=$new_vol step=install image=sha256:feedbeef01
"
put_state daily-install "x
"
put_state post-check.pending ""
put_state daily-install.day "2026-12-11
"
printf '%s\n' "$old_vol" > "$state/mount"
run_check
verdict "a killed update's journal (image=<id>): the next run falls back, tags that image back as <project>-iris and removes the journal" "$([ "$rc" -eq 0 ] && has_line fell-back && [ "$(tags)" = "sha256:feedbeef01 ocdp-iris" ] && [ ! -e "$case_dir/demo/state/daily-install.run" ] && [ "$(mount_now)" = "$old_vol" ] && echo 0 || echo 1)"
hygiene now-recover
daily_case now-recover-plain 23
put_state daily-install.run "old=$old_vol new=$new_vol step=install
"
put_state daily-install "x
"
put_state post-check.pending ""
printf '%s\n' "$old_vol" > "$state/mount"
run_check
verdict "a daily install's journal (no image): the fall-back tags nothing" "$([ "$rc" -eq 0 ] && has_line fell-back && [ -z "$(tags)" ] && echo 0 || echo 1)"
hygiene now-recover-plain
daily_case now-recover-badimage 23
put_state daily-install.run "old=$old_vol new=$new_vol step=install image=../x
"
put_state daily-install "x
"
printf '%s\n' "$old_vol" > "$state/mount"
run_check
verdict "a journal whose image field is not an image id: the field is ignored, nothing is tagged" "$([ "$rc" -eq 0 ] && has_line fell-back && [ -z "$(tags)" ] && echo 0 || echo 1)"
hygiene now-recover-badimage

# the lock
daily_case now-shared-lock 23
mkdir -p "$case_dir/demo/state"
holder_start 120
put_state host-check.lock "$holder
"
put_state update.hold "$holder
"
now_run
shared_kept=$(sed -n 1p "$case_dir/demo/state/host-check.lock" 2>/dev/null)
verdict "--install-now shares the lock that update.hold names (a live process whose command line names host-check.sh): it installs and leaves the lock as it was" "$([ "$rc" -eq 0 ] && has_line installed && [ "$shared_kept" = "$holder" ] && echo 0 || echo 1)"
kill -TERM "$holder" 2>/dev/null
wait "$holder" 2>/dev/null
rm -f "$case_dir/demo/state/host-check.lock" "$case_dir/demo/state/update.hold"
hygiene now-shared-lock

daily_case now-other-lock 23
mkdir -p "$case_dir/demo/state"
holder_start 120
put_state host-check.lock "$holder
"
now_run
verdict "--install-now with a live host check's lock and no update.hold: a skip line, exit 1, nothing stopped" "$([ "$rc" -eq 1 ] && has_line skip && [ "$(count_calls 'compose stop')" = 0 ] && echo 0 || echo 1)"
kill -TERM "$holder" 2>/dev/null
wait "$holder" 2>/dev/null
rm -f "$case_dir/demo/state/host-check.lock" "$case_dir/demo/state/host-check.skips"
hygiene now-other-lock

daily_case now-hold-mismatch 23
mkdir -p "$case_dir/demo/state"
holder_start 120
put_state host-check.lock "$holder
"
put_state update.hold "999999
"
now_run
verdict "--install-now with an update.hold that names another process than the lock: it does not share the lock (skip, exit 1)" "$([ "$rc" -eq 1 ] && has_line skip && [ "$(count_calls 'compose stop')" = 0 ] && echo 0 || echo 1)"
kill -TERM "$holder" 2>/dev/null
wait "$holder" 2>/dev/null
rm -f "$case_dir/demo/state/host-check.lock" "$case_dir/demo/state/host-check.skips" "$case_dir/demo/state/update.hold"
hygiene now-hold-mismatch

daily_case now-deploy-holder 23
mkdir -p "$case_dir/demo/state"
bash -c 's=$1; sleep "$s" & p=$!; trap "kill \$p 2>/dev/null; exit 0" TERM; wait "$p"' deploy-host.sh 120 &
dholder=$!
n=0
while [ "$n" -lt 100 ] && ! ps -p "$dholder" -o args= 2>/dev/null | grep -q 'deploy-host\.sh'; do sleep 0.1; n=$((n + 1)); done
put_state host-check.lock "$dholder
"
run_check
verdict "a cron run (no argument) finds the deploy's holder (a process named deploy-host.sh) in the lock: it logs skip and does nothing" "$([ "$rc" -eq 0 ] && has_line skip && [ "$(count_calls 'compose stop')" = 0 ] && [ "$(count_calls 'exec')" = 0 ] && echo 0 || echo 1)"
kill -TERM "$dholder" 2>/dev/null
wait "$dholder" 2>/dev/null
rm -f "$case_dir/demo/state/host-check.lock" "$case_dir/demo/state/host-check.skips"
hygiene now-deploy-holder

# usage
daily_case now-usage 23
check_args=--bogus
run_check
verdict "an unknown argument: a usage line, exit 2, nothing written and no call" "$([ "$rc" -eq 2 ] && printf '%s\n' "$out" | grep -q '^usage: bash demo/host-check.sh \[--install-now\]' && [ ! -s "$case_dir/demo/log/host-check.log" ] && [ -z "$(calls)" ] && echo 0 || echo 1)"
check_args="--install-now extra"
run_check
verdict "--install-now with another argument: a usage line, exit 2, no call" "$([ "$rc" -eq 2 ] && [ -z "$(calls)" ] && echo 0 || echo 1)"
check_args=""

[ "$fails" -eq 0 ]
