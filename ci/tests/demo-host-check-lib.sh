#!/usr/bin/env bash
# Sourced by the three tier-1 files of Story 18.4's host check (demo-host-check.test.sh, demo-host-check-install.test.sh and
# demo-host-check-signal.test.sh): the scratch folder and its cleanup, pass and fail, the fake docker, id, date and reset.sh, the
# case folders (new_case), run_check, the readers (calls, run_log, alerts), hygiene and verdict, holder_start and put_state. It runs
# nothing by itself. The sourcing file ends with `[ "$fails" -eq 0 ]`.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-hostcheck.XXXXXX") || exit 1
stress_pids=""
trap 'if [ -n "$stress_pids" ]; then kill $stress_pids 2>/dev/null; fi; rm -rf "$tmp"' EXIT
# the folder as the check's own `cd ... && pwd` writes it (a TMPDIR that ends in / gives mktemp a //)
tmp=$(cd "$tmp" && pwd) || exit 1

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

password=PwFixture9Zq
token=TokFixture7Xk
me=$(/usr/bin/id -un)

# The fakes. State lives in $FAKE_DIR: calls (one line of arguments per call), ps-seq (one "<state> <health>" line per
# `compose ps`, the last repeated; empty means no container), ps-after-start (replaces ps-seq at `compose start`), start-fails,
# signin.json, login.json, signin-fails, login-fails, chunked (the status answer in chunked coding), status-seq (one answer per status call, the last repeated), status-fails,
# sys.N and sc.N (the output of the Nth session in %SYS and in SC, the last repeated), df-out, uid and date; status-fail-range
# ("<first> <last>": the status calls numbered so fail), hang (a `compose ps` that takes 2 s and leaves hanging) and badshape (written
# when a login or status call is not shaped as the check must send it: the body on stdin, the request with its token on stdin of nc);
# container-argv (the argv of every wget and nc the check runs in the proxy's container) and requests (status and logout, as answered).
# The daily install adds: project and mount (what `docker inspect` answers; `compose up` moves the mount to the volume it was
# given or the root .env names), ps-after-stop, ps-after-up and ps-after-fallback (the `ps` lines after each), stop-fails, up-fails,
# fallback-up-fails, prep-fails, prep-hang, volume-rm-fails, volume-absent (the new volume does not exist: its removal and its inspection fail), volume-ls-fails (Docker does not answer a listing), env-mv-fails (the fake mv refuses the root .env), ps-fails (the fake ps fails), failed-out (what the instance's failed message reads), copy-bad (the
# fake `python3 demo/dataset.py check` fails), hang-after-up, and the records marker-at-stop, journal-at-stop, marker-at-run and
# volrm (each volume removal with the volume the root .env then names and the one that is mounted).
# The code update (--install-now) adds: image (what `docker inspect` answers for the container's image id), image-fails, tag-fails and
# tags (each `docker tag <source> <target>`).
# The host signal adds: gateway-log (what `compose logs` prints), gateway-started (what `inspect` answers for State.StartedAt) and
# logs-fails (`compose logs` fails), and logs-hang, psq-hang and inspect-hang (the read of the log, of the container id and of the
# start time takes 6 s, or the seconds in hang-secs; hang-pids holds the pids of the fake and of its sleep).
fake=$tmp/fake
mkdir -p "$fake"
cat > "$fake/docker" <<'EOS'
#!/bin/sh
printf '%s' "$*" | tr '\n' ' ' >> "$FAKE_DIR/calls"
[ -n "${DEMO_VOLUME:-}" ] && printf ' @DEMO_VOLUME=%s' "$DEMO_VOLUME" >> "$FAKE_DIR/calls"
echo >> "$FAKE_DIR/calls"
nth() { # nth <counter file> <prefix> : prints the file <prefix>N, N being the counter, the last file repeated
  n=$(cat "$FAKE_DIR/$1" 2>/dev/null || echo 0)
  n=$((n + 1))
  echo "$n" > "$FAKE_DIR/$1"
  last=$n
  while [ ! -f "$FAKE_DIR/$2$last" ] && [ "$last" -gt 1 ]; do last=$((last - 1)); done
  cat "$FAKE_DIR/$2$last" 2>/dev/null
}
hang_read() { # a read that does not answer: it and the sleep below it write their pids, then wait 6 s (or hang-secs)
  sleep "$(cat "$FAKE_DIR/hang-secs" 2>/dev/null || echo 6)" &
  echo "$$ $!" >> "$FAKE_DIR/hang-pids"
  wait
}
env_volume() { sed -n 's/^DEMO_VOLUME=//p' .env 2>/dev/null | tail -n 1; }
project=$(cat "$FAKE_DIR/project" 2>/dev/null || echo ocdp)
mount=$(cat "$FAKE_DIR/mount" 2>/dev/null || echo "${project}_durable")
case $1 in
  version) echo 29.0.0 ;;
  inspect)
    case $* in
      *State.StartedAt*)
        [ -f "$FAKE_DIR/inspect-hang" ] && hang_read
        cat "$FAKE_DIR/gateway-started" 2>/dev/null
        ;;
      *'{{.Image}}'*)
        [ -f "$FAKE_DIR/image-fails" ] && exit 1
        cat "$FAKE_DIR/image" 2>/dev/null || echo sha256:0a1b2c3d4e5f
        ;;
      *) echo "$project $mount" ;;
    esac
    ;;
  rm) ;;
  tag)
    [ -f "$FAKE_DIR/tag-fails" ] && exit 1
    printf '%s %s\n' "$2" "$3" >> "$FAKE_DIR/tags"
    ;;
  volume)
    if [ "$2" = inspect ]; then [ -f "$FAKE_DIR/volume-absent" ] && exit 1; exit 0; fi
    if [ "$2" = ls ]; then [ -f "$FAKE_DIR/volume-ls-fails" ] && exit 1; exit 0; fi
    [ "$2" = rm ] || exit 0
    e=$(env_volume)
    printf '%s env=%s mount=%s\n' "$3" "${e:-none}" "$mount" >> "$FAKE_DIR/volrm"
    [ -f "$FAKE_DIR/volume-rm-fails" ] && exit 1
    [ -f "$FAKE_DIR/volume-absent" ] && exit 1
    [ "$3" = "$mount" ] && exit 1
    ;;
  compose)
    case $2 in
      version) echo 5.0.0 ;;
      ps)
        case " $* " in *' -q '*) [ -f "$FAKE_DIR/psq-hang" ] && hang_read; echo cid0001; exit 0 ;; esac
        if [ -f "$FAKE_DIR/hang" ] || { [ -f "$FAKE_DIR/hang-after-up" ] && [ -f "$FAKE_DIR/up-done" ]; }; then
          : > "$FAKE_DIR/hanging"
          sleep 2
        fi
        n=$(cat "$FAKE_DIR/ps-count" 2>/dev/null || echo 0)
        n=$((n + 1))
        echo "$n" > "$FAKE_DIR/ps-count"
        total=$(wc -l < "$FAKE_DIR/ps-seq")
        [ "$total" -eq 0 ] && exit 0
        [ "$n" -gt "$total" ] && n=$total
        sed -n "${n}p" "$FAKE_DIR/ps-seq"
        ;;
      start)
        [ -f "$FAKE_DIR/start-fails" ] && exit 1
        if [ -f "$FAKE_DIR/ps-after-start" ]; then
          cp "$FAKE_DIR/ps-after-start" "$FAKE_DIR/ps-seq"
          echo 0 > "$FAKE_DIR/ps-count"
        fi
        ;;
      logs)
        [ -f "$FAKE_DIR/logs-fails" ] && exit 1
        [ -f "$FAKE_DIR/logs-hang" ] && hang_read
        cat "$FAKE_DIR/gateway-log" 2>/dev/null
        ;;
      stop)
        [ -f "$FAKE_DIR/stop-fails" ] && exit 1
        [ -e demo/state/daily-install ] && : > "$FAKE_DIR/marker-at-stop"
        [ -e demo/state/daily-install.run ] && : > "$FAKE_DIR/journal-at-stop" && cp demo/state/daily-install.run "$FAKE_DIR/journal-text-at-stop"
        [ -e demo/state/post-check.pending ] && : > "$FAKE_DIR/pending-at-stop"
        if [ -f "$FAKE_DIR/ps-after-stop" ]; then
          cp "$FAKE_DIR/ps-after-stop" "$FAKE_DIR/ps-seq"
          echo 0 > "$FAKE_DIR/ps-count"
        fi
        ;;
      up)
        if [ -n "${DEMO_VOLUME:-}" ]; then
          [ -f "$FAKE_DIR/up-fails" ] && exit 1
          echo "$DEMO_VOLUME" > "$FAKE_DIR/mount"
          src=ps-after-up
        else
          [ -f "$FAKE_DIR/fallback-up-fails" ] && exit 1
          v=$(env_volume)
          [ -e demo/state/post-check.pending ] && : > "$FAKE_DIR/pending-at-fallback-up"
          echo "${v:-${project}_durable}" > "$FAKE_DIR/mount"
          src=ps-after-fallback
        fi
        : > "$FAKE_DIR/up-done"
        if [ -f "$FAKE_DIR/$src" ]; then cp "$FAKE_DIR/$src" "$FAKE_DIR/ps-seq"; else echo 'running healthy' > "$FAKE_DIR/ps-seq"; fi
        echo 0 > "$FAKE_DIR/ps-count"
        ;;
      run)
        [ -e demo/state/daily-install ] && : > "$FAKE_DIR/marker-at-run"
        [ -f "$FAKE_DIR/prep-hang" ] && sleep 5
        [ -f "$FAKE_DIR/prep-fails" ] && exit 3
        ;;
      exec)
        case $4 in
          caddy)
            # the script the check runs in the proxy's container, run here under a PATH of fake wget and nc (which log their argv)
            PATH="$(dirname "$0")/incontainer:/usr/bin:/bin" exec sh -c "$7"
            ;;
          iris)
            case $5 in
              df) cat "$FAKE_DIR/df-out" ;;
              sh) cat "$FAKE_DIR/failed-out" 2>/dev/null ;;
              iris)
                cat > /dev/null
                case $9 in
                  %SYS) nth sys-count sys. ;;
                  SC) nth sc-count sc. ;;
                esac
                ;;
            esac
            ;;
        esac
        ;;
    esac
    ;;
esac
exit 0
EOS
cat > "$fake/python3" <<'EOS'
#!/bin/sh
case "$*" in
  *dataset.py*)
    printf 'python3 %s\n' "$*" >> "$FAKE_DIR/calls"
    if [ -f "$FAKE_DIR/copy-bad" ]; then
      echo "FAIL supplied: x.csv (dataset/x.csv) does not match its sha256"
      exit 1
    fi
    echo "PASS supplied: 17 files match their sha256"
    exit 0
    ;;
esac
exec /usr/bin/python3 "$@"
EOS
cat > "$fake/id" <<'EOS'
#!/bin/sh
if [ "$1" = -u ] && [ -f "$FAKE_DIR/uid" ]; then cat "$FAKE_DIR/uid"; exit 0; fi
exec /usr/bin/id "$@"
EOS
cat > "$fake/date" <<'EOS'
#!/bin/sh
if [ -f "$FAKE_DIR/date" ]; then cat "$FAKE_DIR/date"; exit 0; fi
exec /bin/date "$@"
EOS
# mv fails for a target that is the root .env when env-mv-fails exists; ps fails when ps-fails exists
cat > "$fake/mv" <<'EOS'
#!/bin/sh
if [ -f "$FAKE_DIR/env-mv-fails" ]; then
  for last in "$@"; do :; done
  case $last in */.env) exit 1 ;; esac
fi
exec /bin/mv "$@"
EOS
cat > "$fake/ps" <<'EOS'
#!/bin/sh
[ -f "$FAKE_DIR/ps-fails" ] && exit 1
exec /bin/ps "$@"
EOS
# The programs of the proxy's container that the check's calls run: busybox wget (sign-in form and login) and busybox nc (the status
# call and the sign-out, as raw HTTP/1.0 requests on stdin). Each logs its argv to $FAKE_DIR/container-argv and the requests it
# answers to $FAKE_DIR/requests; a call not shaped as the check must send it writes badshape. chunked in $FAKE_DIR makes the status
# answer use chunked coding.
mkdir -p "$fake/incontainer"
cat > "$fake/incontainer/wget" <<'EOS'
#!/bin/sh
printf 'wget %s\n' "$*" >> "$FAKE_DIR/container-argv"
case "$*" in
  *sign-in.json*)
    [ -f "$FAKE_DIR/signin-fails" ] && exit 1
    cat "$FAKE_DIR/signin.json"
    ;;
  *api/login*)
    body=$(cat)
    case $*$body in
      *'--post-data'*) : > "$FAKE_DIR/badshape"; exit 1 ;;
      *'Content-Type: application/json'*'--post-file /dev/stdin'*'"user"'*'"password"'*) ;;
      *) : > "$FAKE_DIR/badshape"; exit 1 ;;
    esac
    [ -f "$FAKE_DIR/login-fails" ] && exit 1
    cat "$FAKE_DIR/login.json"
    ;;
  *) : > "$FAKE_DIR/badshape"; exit 1 ;;
esac
EOS
cat > "$fake/incontainer/nc" <<'EOS'
#!/bin/sh
printf 'nc %s\n' "$*" >> "$FAKE_DIR/container-argv"
if [ "$*" != "-w 20 iris 52773" ]; then : > "$FAKE_DIR/badshape"; exit 1; fi
req=$(cat | tr -d '\r')
first=$(printf '%s\n' "$req" | sed -n 1p)
tok=$(printf '%s\n' "$req" | sed -n 's/^Authorization: Bearer //p')
if [ -z "$tok" ] || ! grep -qF -- "\"$tok\"" "$FAKE_DIR/login.json"; then : > "$FAKE_DIR/badshape"; exit 1; fi
printf '%s\n' "$req" | grep -q '^Connection: close$' || { : > "$FAKE_DIR/badshape"; exit 1; }
case $first in
  'GET /ocudocket/api/v1/status HTTP/1.0')
    echo status >> "$FAKE_DIR/requests"
    [ -f "$FAKE_DIR/status-fails" ] && exit 1
    n=$(cat "$FAKE_DIR/status-count" 2>/dev/null || echo 0)
    n=$((n + 1))
    echo "$n" > "$FAKE_DIR/status-count"
    if [ -f "$FAKE_DIR/status-fail-range" ]; then
      read -r lo hi < "$FAKE_DIR/status-fail-range"
      if [ "$n" -ge "$lo" ] && [ "$n" -le "$hi" ]; then printf 'HTTP/1.0 500 Internal Server Error\r\n\r\n'; exit 0; fi
    fi
    total=$(wc -l < "$FAKE_DIR/status-seq")
    [ "$n" -gt "$total" ] && n=$total
    body=$(sed -n "${n}p" "$FAKE_DIR/status-seq")
    if [ -f "$FAKE_DIR/chunked" ]; then
      printf 'HTTP/1.0 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n%x\r\n%s\r\n0\r\n\r\n' "${#body}" "$body"
    else
      printf 'HTTP/1.0 200 OK\r\nContent-Type: application/json\r\n\r\n%s\n' "$body"
    fi
    ;;
  'POST /ocudocket/api/logout HTTP/1.0')
    echo logout >> "$FAKE_DIR/requests"
    printf 'HTTP/1.0 200 OK\r\nContent-Length: 0\r\n\r\n'
    ;;
  *) : > "$FAKE_DIR/badshape"; exit 1 ;;
esac
EOS
chmod +x "$fake/incontainer/wget" "$fake/incontainer/nc"
chmod +x "$fake/docker" "$fake/id" "$fake/date" "$fake/python3" "$fake/mv" "$fake/ps"

# status_line <reset number> <startsFreshAt or null> <serverTime>
status_line() {
  local fresh=null
  [ "$2" = null ] || fresh="\"$2\""
  printf '{"data":{"stateVersion":"1","capturedAt":"2026-12-01T00:00:00Z","resetNumber":%s,"restoredAt":null,"startsFreshAt":%s,"changesStopped":false,"serverTime":"%s","features":[]}}\n' "$1" "$fresh" "$3"
}

ok_tasks='SC>
RES task SC_MasterTask suspended=0 started=100~5
RES task SC_SCDailyTask suspended=0 started=100~9'
moved_tasks='RES task SC_MasterTask suspended=0 started=200~5
RES task SC_SCDailyTask suspended=0 started=100~9'
ok_production='SC>
RES production running=1 state=1
RES item OcuDocket~Changes jobs=1'
df_ok='Filesystem 1024-blocks Used Available Capacity Mounted on
/dev/vdb 100000000 1000 9999999 1% /durable'
df_low='Filesystem 1024-blocks Used Available Capacity Mounted on
/dev/vdb 100000000 1000 1024000 1% /durable'

# new_case <name>: a scratch tree (only the script and a fake reset.sh) and a fresh fake state that shows a healthy instance with
# nothing due, healthy tasks that move, a running production and ample space.
new_case() {
  case_dir=$tmp/$1
  state=$tmp/$1-state
  mkdir -p "$case_dir/demo" "$case_dir/data/supplied" "$case_dir/data/other" "$state"
  printf '{"files":[]}\n' > "$case_dir/data/supplied/manifest.json"
  printf '{"files":[1]}\n' > "$case_dir/data/other/manifest.json"
  cp "$root/demo/host-check.sh" "$case_dir/demo/host-check.sh"
  cp "$root/demo/host-signal.py" "$case_dir/demo/host-signal.py"
  cat > "$case_dir/reset.sh" <<'EOS'
#!/bin/sh
echo reset >> "$FAKE_DIR/calls"
if [ -f "$FAKE_DIR/reset-fails" ]; then
  echo " Container ocd-iris-1  Restarting"
  echo " Container ocd-iris-1  Started"
  echo "OcuDocket was not healthy 300 s after the reset, the longest this script waits."
  echo "To read what is happening, run:  docker compose logs iris"
  exit 1
fi
echo "OcuDocket is back to its just-installed state (11 s)."
EOS
  printf 'running healthy\n' > "$state/ps-seq"
  printf '{"demo":true,"name":"demo","password":"%s"}' "$password" > "$state/signin.json"
  printf '{"access_token":"%s","refresh_token":"Refresh1","token_type":"bearer"}' "$token" > "$state/login.json"
  status_line 4 null 2026-12-11T10:00:00Z > "$state/status-seq"
  printf '%s\n' "$ok_tasks" > "$state/sys.1"
  printf '%s\n' "$moved_tasks" > "$state/sys.2"
  printf '%s\n' "$ok_production" > "$state/sc.1"
  printf '%s\n' "$df_ok" > "$state/df-out"
  : > "$state/calls"
}

# run_check [env...]: runs the case's script the way cron does; sets out and rc.
run_check() {
  out=$(cd / && env -i PATH="$fake:/usr/bin:/bin" HOME="$case_dir" FAKE_DIR="$state" DEMO_CHECK_POLL=0 DEMO_CHECK_WAIT=2 DEMO_CHECK_BEAT=2 DEMO_INSTALL_WAIT=20 "$@" bash "$case_dir/demo/host-check.sh" ${check_args:-} 2>&1 </dev/null)
  rc=$?
}

calls() { cat "$state/calls" 2>/dev/null; }
count_calls() { calls | grep -c -- "$1"; }
other_compose_calls() { calls | grep 'compose \(ps\|start\|exec\)' | grep -vc 'compose ps -q gateway'; }
run_log() { cat "$case_dir/demo/log/host-check.log" 2>/dev/null; }
alerts() { cat "$case_dir/demo/log/alerts.log" 2>/dev/null; }
n_alerts() { alerts | grep -c ' ALERT '; }
has_line() { run_log | grep -qE "^[0-9TZ:-]+ $1( |$)"; }

# not_logged <stdout> <run log file>: the first 3 lines of a run's stdout that the run log does not hold, joined by |, or none.
not_logged() {
  local log=$2 lines
  [ -f "$log" ] || log=/dev/null
  lines=$(printf '%s\n' "$1" | grep -vxF -f "$log" | head -n 3 | tr '\n' '|' | cut -c1-300)
  printf '%s' "${lines:-none}"
}

# hygiene: the checks every case ends with (the shape of the sign-in and status calls included). $1 is the case's name.
hygiene() {
  local bad="" f bad_lines
  if printf '%s\n' "$out" | grep -qF -e "$password" -e "$token" || grep -rqF -e "$password" -e "$token" "$case_dir" || calls | grep -qF -e "$password" -e "$token"; then bad="$bad a secret appears;"; fi
  bad_lines=$(run_log | grep -vE '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z (not-due|restore|restored|restore-wait|start|started|starting|skip|install|installed|fell-back|post-check|alert|cleared) ')
  if [ -n "$bad_lines" ]; then bad="$bad a log line is not stamped with one action word;"; fi
  bad_lines=$(alerts | grep -vE '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z (ALERT|CLEARED) (instance|start|status|restore|task|items|heartbeat|space|install|lock)( |$)')
  if [ -n "$bad_lines" ]; then bad="$bad an alert line is malformed;"; fi
  f=$(find "$case_dir" ! -user "$me" 2>/dev/null | head -n 1)
  if [ -n "$f" ]; then bad="$bad a file is not owned by the running user;"; fi
  f=$(find "$case_dir/demo/log" "$case_dir/demo/state" -type f ! -name .gitkeep ! -perm 600 2>/dev/null | head -n 1)
  if [ -n "$f" ]; then bad="$bad a file the check wrote is not mode 600 (${f#"$case_dir"/});"; fi
  if [ -e "$case_dir/demo/state/host-check.lock" ]; then bad="$bad the lock is still there;"; fi
  if [ -e "$case_dir/demo/state/daily-install" ]; then bad="$bad the daily-install marker is still there;"; fi
  if [ -e "$case_dir/.env.host-check.tmp" ]; then bad="$bad a temporary .env is left;"; fi
  if [ -e "$state/badshape" ]; then bad="$bad a login or status call was not shaped as the check must send it;"; fi
  if [ -f "$state/container-argv" ] && grep -qF -e "$password" -e "$token" "$state/container-argv"; then bad="$bad a command line in the proxy's container holds the password or the token;"; fi
  if grep -rqF "$token" "$tmp/fake" 2>/dev/null; then bad="$bad a fake holds the token;"; fi
  # the same lines go to stdout: the last run's output is the tail of the run log, and a log with lines has output
  n_out=$(printf '%s\n' "$out" | grep -c .)
  if [ -n "$(run_log)" ] && { [ "$n_out" -eq 0 ] || [ "$(run_log | tail -n "$n_out")" != "$out" ]; }; then bad="$bad the run's stdout is not the lines it logged (first lines not in the log: $(not_logged "$out" "$case_dir/demo/log/host-check.log"));"; fi
  # ./reset.sh is the only writer of the restore flag: no call of the check names it, and no file of that name appears
  if calls | grep -v '^reset' | grep -v 'head -n 1 /durable/ocudocket/failed' | grep -qiE 'flag|/durable/ocudocket' || [ -n "$(find "$case_dir" -iname 'flag*' 2>/dev/null | head -n 1)" ]; then bad="$bad the check touched the restore flag;"; fi
  if [ -n "$bad" ]; then fail "$1: hygiene:$bad"; else pass "$1: stamped lines, no secret, files owned by the user, no lock left"; fi
}

# verdict <name> <condition result 0|1> [detail]
verdict() {
  if [ "$2" -eq 0 ]; then pass "$1"; else fail "$1 (rc $rc; $(printf '%s' "$out" | tr '\n' '|' | cut -c1-600); calls: $(calls | tr '\n' '|' | cut -c1-400))"; fi
}
quiet() { [ "$(n_alerts)" = 0 ]; }

# sig <key>: the value of a key of the case's demo/state/outside.json (null as null), or - when the file is not JSON.
sig() { python3 -I -c 'import json, sys
try:
    v = json.load(open(sys.argv[1]))[sys.argv[2]]
except Exception:
    v = "-"
print(json.dumps(v))' "$case_dir/demo/state/outside.json" "$1" 2>/dev/null; }

# holder_start <seconds>: a process whose command line names host-check.sh, as a running check's does; it returns once ps shows
# that name, and the process stops its own sleep when it gets TERM. Sets holder.
holder_start() {
  local n=0
  bash -c 's=$1; sleep "$s" & p=$!; trap "kill \$p 2>/dev/null; exit 0" TERM; wait "$p"' host-check.sh "$1" &
  holder=$!
  while [ "$n" -lt 100 ] && ! ps -p "$holder" -o args= 2>/dev/null | grep -q 'host-check\.sh'; do
    sleep 0.1
    n=$((n + 1))
  done
}

# put_state <name> <text>: a file of demo/state with mode 600.
put_state() {
  mkdir -p "$case_dir/demo/state"
  printf '%s' "$2" > "$case_dir/demo/state/$1"
  chmod 600 "$case_dir/demo/state/$1"
}

