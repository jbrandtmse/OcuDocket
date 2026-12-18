#!/usr/bin/env bash
# The online demo's host check. Cron runs it each minute as the deploy user (see demo/host-check.cron). One run:
#   - takes a lock (demo/state/host-check.lock); a live host check that holds it makes this run log `skip` and exit 0, and the 30th
#     skip in a row raises the alert `lock`. A lock whose process is not a host check is taken over, like a lock of a dead process;
#   - finishes an earlier daily install that was killed (its journal demo/state/daily-install.run) before anything else, and
#     does nothing else in a run that cannot finish it;
#   - starts the instance's container with `docker compose start iris` when it exists and is not running, and waits until it is
#     healthy; a container that is running but not healthy yet makes the run log `starting`, read the free space and stop;
#   - reads sign-in.json, signs in as the shared account and reads the status call from inside the proxy's container (the
#     `caddy` service, on the internal network `inside`) with busybox wget (sign-in) and busybox nc (the status call and the
#     sign-out, which carry the token), then signs out;
#   - once a day, at or after the UTC hour DEMO_INSTALL_HOUR of that answer's serverTime and with no attempt on that date, installs
#     the demo again on a new Docker volume, in place of a due restore or when nothing is due (see "The daily install" below);
#   - else runs ./reset.sh when startsFreshAt is not null and not later than serverTime in that one answer. The decision holds no
#     interval and no clock of its own: the host's clock only stamps log lines. After a failed restore, the next 10 runs that find
#     a restore due log `restore-wait <remaining>` and do not run ./reset.sh;
#   - after a restore, a start, a switch or a fall-back, reads (and sets nothing) in the instance: the product's scheduled tasks
#     SC_MasterTask and SC_SCDailyTask are not suspended, the product's production runs, each enabled OcuDocket item with a pool
#     has a job, and SC_MasterTask's last start moves within DEMO_CHECK_BEAT seconds. Every start, restore, switch and fall-back
#     first writes demo/state/post-check.pending; a run whose status call answered and in which no restore or install failed runs
#     the post-check and removes the file, so a post-check that a late status call or a failed restore cost is run by a later run;
#   - on every run in which the instance is running, compares the volume's free space with DEMO_MIN_FREE_MB.
#
# The daily install (all inside one run, under its lock):
#   1. checks that the host copy of the dataset, demo/dataset/<id>.<sha12>/, matches the manifest (python3 -I demo/dataset.py check <id>
#      <that folder>; <id> is the last OCUDOCKET_DATASET= line of the root .env, else supplied, and <sha12> is the first 12 hexadecimal
#      characters of the SHA-256 of data/<id>/manifest.json in the active tree), that the root .env names the volume the instance
#      mounts (the one a fall-back starts) and that the free space is at least DEMO_MIN_FREE_MB. A failure raises `install` and
#      changes nothing;
#   2. writes the journal demo/state/daily-install.run (old=<volume> new=<volume> step=prepare|install|switched), the marker
#      demo/state/daily-install (the proxy serves its long page while the file exists) and demo/state/post-check.pending;
#   3. stops the instance (the earlier volume is kept), runs a one-off container of the iris service on the new volume
#      <project>_durable_<serverTime as YYYYMMDDHHMMSS> that seeds the host copy's upstream files (demo/seed-volume.sh), then
#      starts the instance on the new volume, which runs its own first install;
#   4. waits at most DEMO_INSTALL_WAIT seconds from the stop for a healthy instance with no `failed` message whose status call
#      shows a higher reset number than before;
#   5. then writes DEMO_VOLUME=<new> into the root .env, journals step=switched, removes the earlier volume, removes the marker
#      and the journal, logs `installed` and runs the post-check. On any failure from the stop on, it removes the one-off
#      container, starts the instance on the earlier volume, removes the new volume, removes the marker and the journal, logs
#      `fell-back`, raises `install` with the step and the reason and runs the post-check. When the instance does not mount the
#      earlier volume after that start, it removes only the marker and raises `install`; the journal stays for the next run.
# It removes a volume only when the journal names it and no container of the instance mounts it.
#
#   bash demo/host-check.sh                  (from any folder; it works from the repository root above this folder)
#   bash demo/host-check.sh --install-now    the daily install's steps at once (see "The code update" below)
#
# The code update (--install-now; demo/deploy.sh update drives it): the same install as the daily one, with no hour and no day
# test, and nothing else in the run. It needs a healthy instance and a status call that answers. Before it stops the instance it
# reads the image the instance's container runs and writes it to the journal as image=<id>, so that a fall-back, or the run that
# finishes a killed update, tags that image back as <project>-iris before the instance starts again on the earlier volume. It takes
# the lock like a run, or shares it with the process that demo/state/update.hold names (the deploy's holder, whose command line
# names deploy-host.sh and which keeps the lock for the whole update). It exits 0 when the new volume serves and 1 when it fell
# back, could not start or found the lock held (a `skip` line); any other argument is a usage error (exit 2).
#
# Files it writes, all owned by the deploy user and readable by that user only (umask 077); the dataset copy is written by
# demo/dataset.py, and the root .env keeps no other change than its one DEMO_VOLUME line:
#   demo/log/host-check.log    one line per action: <UTC> <action> <text>. The actions are not-due, restore, restored, restore-wait,
#                              start, started, starting, skip, install, installed, fell-back, post-check, alert and cleared. The
#                              same lines go to stdout. The cron line may create this file first; the check sets its mode to 600.
#   demo/log/alerts.log        <UTC> ALERT <key> <message> when a key is raised and is not active, <UTC> CLEARED <key> when the
#                              check behind an active key passes again. The keys are instance, start, status, restore, task,
#                              items, heartbeat, space, install and lock.
#   demo/state/alerts.active   the active keys, one a line.
#   demo/state/host-check.lock the PID of the run that is working.
#   demo/state/host-check.skips  the number of runs in a row that found the lock held.
#   demo/state/restore.wait    the runs left that skip a due restore after a failed one.
#   demo/state/post-check.pending, daily-install, daily-install.run, daily-install.day (the date of serverTime of the last
#                              attempt): the files of the daily install and of the owed post-check.
#   demo/state/outside.json    the host signal the outside check reads (demo/outside-check.py): one JSON object that every run
#                              that gets past the root and tool checks writes at its end, the skip path included, to
#                              outside.json.<PID> and then renames. Its keys are written (the run's UTC stamp), alerts (the
#                              number of lines of alerts.active), gatewayStartedAt, weatherLastOk, weatherFailedRun and
#                              weatherFailedSince. The gateway fields come from
#                              `docker compose logs --since 24h gateway` and the container's start time, through
#                              python3 -I demo/host-signal.py; when Docker does not answer they are null and the run is 0.
#                              Each of those three Docker reads ends within DEMO_CHECK_READ seconds; a read that runs out is
#                              killed with its process group and counts as Docker not answering. While it reads, the outputs go
#                              to outside.json.<PID>.log, .cid and .started, removed at the end of the step and by the cleanup.
#                              Writing it logs no line and raises no alert.
# Environment it reads: DEMO_MIN_FREE_MB and DEMO_INSTALL_HOUR, from demo/.env only (the last NAME= line, used when its value is
# digits; the file is never sourced; whole megabytes, default 4096; the hour is 0 to 23, and any other value or none turns the
# daily install off); from the root .env, the last OCUDOCKET_DATASET= and DEMO_VOLUME= lines; and for the tests only, whole
# seconds (anything else means the default): DEMO_CHECK_WAIT, the most it waits for health after a start (300), DEMO_CHECK_BEAT,
# the most it waits for the heartbeat (150), DEMO_CHECK_POLL, the seconds between two looks while it waits (5), and
# DEMO_INSTALL_WAIT, the most the daily install waits from the stop for the new install (900), and DEMO_CHECK_READ, the most each
# of the three Docker reads of the host signal waits (10; 0 means 10).
# It needs docker with Compose and python3, runs in the shell that macOS ships (bash 3.2) and in cron's minimal environment, and
# must not run as root: run as root it prints one line and exits 1 before it writes anything. It never uses sudo.
if [ -z "${BASH_VERSION:-}" ]; then
  echo "host-check.sh needs bash. Run it as bash demo/host-check.sh." >&2
  exit 1
fi
set -u
install_now=0
case ${1:-} in
  '') ;;
  --install-now)
    if [ $# -ne 1 ]; then
      echo "usage: bash demo/host-check.sh [--install-now]" >&2
      exit 2
    fi
    install_now=1
    ;;
  *)
    echo "usage: bash demo/host-check.sh [--install-now]" >&2
    exit 2
    ;;
esac
if [ "$(id -u)" = 0 ]; then
  echo "The host check must run as the deploy user, never as root. Nothing was done." >&2
  exit 1
fi
umask 077
unset OCUDOCKET_WEB_PORT COMPOSE_FILE COMPOSE_PROJECT_NAME DEMO_VOLUME

secs_of() {
  local value=${!1:-}
  case $value in
    '' | *[!0-9]*) value=$2 ;;
  esac
  if [ "${#value}" -gt 6 ]; then value=$2; fi
  printf '%s' "$((10#$value))"
}
max_wait=$(secs_of DEMO_CHECK_WAIT 300)
max_beat=$(secs_of DEMO_CHECK_BEAT 150)
poll=$(secs_of DEMO_CHECK_POLL 5)
install_wait=$(secs_of DEMO_INSTALL_WAIT 900)
read_wait=$(secs_of DEMO_CHECK_READ 10)
if [ "$read_wait" -lt 1 ]; then read_wait=10; fi
# The most the status call is waited for after a start or a fall-back: 60 seconds, or DEMO_CHECK_WAIT when that is less.
status_wait=60
if [ "$max_wait" -lt "$status_wait" ]; then status_wait=$max_wait; fi

case $0 in
  */*) here=${0%/*} ;;
  *) here=. ;;
esac
if [ -z "$here" ]; then here=/; fi
root=$(CDPATH='' cd -- "$here/.." && pwd) || exit 1
cd -- "$root" || exit 1

if ! command -v docker >/dev/null 2>&1 || ! command -v python3 >/dev/null 2>&1 || ! docker compose version >/dev/null 2>&1 </dev/null; then
  echo "The host check needs docker with Compose and python3. Nothing was done." >&2
  exit 1
fi

run_log=$root/demo/log/host-check.log
alert_log=$root/demo/log/alerts.log
active_file=$root/demo/state/alerts.active
lock_file=$root/demo/state/host-check.lock
skips_file=$root/demo/state/host-check.skips
wait_file=$root/demo/state/restore.wait
pending_file=$root/demo/state/post-check.pending
marker_file=$root/demo/state/daily-install
journal_file=$root/demo/state/daily-install.run
hold_file=$root/demo/state/update.hold
day_file=$root/demo/state/daily-install.day
env_path=$root/.env
mkdir -p -- "$root/demo/log" "$root/demo/state" || exit 1
: >> "$run_log" && chmod 600 "$run_log"

stamp() { date -u +%Y-%m-%dT%H:%M:%SZ; }

# log <action> <text>: one timestamped line to the run log and to stdout.
log() {
  local line
  line="$(stamp) $1 $2"
  printf '%s\n' "$line" >> "$run_log"
  printf '%s\n' "$line"
}

# --- the lock, and the one cleanup point ---

# cleanup removes the daily-install marker this run set and the lock, on every exit path, and stops a read of the host signal that
# is still running, with that step's temporary files. It runs no docker command: a journal left behind is finished by the next run.
have_lock=0
have_marker=0
seed_pid=""
read_pid=""
signal_tmp=""
# kill_group <pid>: stops a read started by bounded_read, which leads its own process group, and every process in that group.
kill_group() {
  kill -9 -- "-$1" 2>/dev/null
  kill -9 "$1" 2>/dev/null
}
cleanup() {
  if [ -n "$seed_pid" ]; then kill "$seed_pid" 2>/dev/null; fi
  if [ -n "$read_pid" ]; then
    kill_group "$read_pid"
    { wait "$read_pid"; } 2>/dev/null
  fi
  if [ -n "$signal_tmp" ]; then rm -f -- "$signal_tmp" "$signal_tmp.log" "$signal_tmp.cid" "$signal_tmp.started"; fi
  if [ "$have_marker" = 1 ]; then rm -f -- "$marker_file"; fi
  if [ "$have_lock" = 1 ]; then rm -f -- "$lock_file"; fi
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

# is_host_check <pid>: succeeds when the process runs this script, and when ps cannot tell (the lock is then kept, never shared).
is_host_check() {
  local args
  args=$(ps -p "$1" -o args= 2>/dev/null) || return 0
  case $args in
    *host-check.sh* | *deploy-host.sh*) return 0 ;;
  esac
  return 1
}

# held_by_update: succeeds when the lock names the live process that demo/state/update.hold names, the deploy's holder.
held_by_update() {
  local lock_pid hold_pid
  lock_pid=$(sed -n '1p' "$lock_file" 2>/dev/null)
  hold_pid=$(sed -n '1p' "$hold_file" 2>/dev/null)
  case $lock_pid in '' | *[!0-9]*) return 1 ;; esac
  [ "$lock_pid" = "$hold_pid" ] && kill -0 "$lock_pid" 2>/dev/null && is_host_check "$lock_pid"
}

# take_lock: creates the lock with this PID. It fails while another live host check holds it; a lock of a dead process, or of a
# live process that is not a host check, is taken over. A run with --install-now shares a lock that the deploy's holder keeps (it
# does not remove it).
take_lock() {
  local pid tries=0
  if [ "$install_now" = 1 ] && held_by_update; then return 0; fi
  while [ "$tries" -lt 3 ]; do
    if (set -C; printf '%s\n' "$$" > "$lock_file") 2>/dev/null; then
      have_lock=1
      return 0
    fi
    pid=$(sed -n '1p' "$lock_file" 2>/dev/null)
    if [ -z "$pid" ] && [ -e "$lock_file" ]; then
      sleep 1
      pid=$(sed -n '1p' "$lock_file" 2>/dev/null)
    fi
    case $pid in
      '' | *[!0-9]*) pid="" ;;
    esac
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null && is_host_check "$pid"; then return 1; fi
    rm -f -- "$lock_file"
    tries=$((tries + 1))
  done
  return 1
}

# note_skip: counts a run that found the lock held; the 30th in a row raises the alert `lock`.
note_skip() {
  local n=0
  { read -r n < "$skips_file"; } 2>/dev/null
  case $n in
    '' | *[!0-9]*) n=0 ;;
  esac
  n=$((n + 1))
  printf '%s\n' "$n" > "$skips_file"
  if [ "$n" -ge 30 ]; then raise lock "Another host check has held the lock for $n runs in a row."; fi
}

# --- alerts ---

is_active() { [ -f "$active_file" ] && grep -qx -- "$1" "$active_file"; }

# raise <key> <message>: an alert line for a key that is not active yet.
raise() {
  if is_active "$1"; then return 0; fi
  printf '%s ALERT %s %s\n' "$(stamp)" "$1" "$2" >> "$alert_log"
  printf '%s\n' "$1" >> "$active_file"
  log alert "$1 $2"
}

# pass <key>: the check behind the key passed; a cleared line when the key was active.
pass() {
  if ! is_active "$1"; then return 0; fi
  grep -vx -- "$1" "$active_file" > "$active_file.tmp"
  mv -f -- "$active_file.tmp" "$active_file"
  printf '%s CLEARED %s\n' "$(stamp)" "$1" >> "$alert_log"
  log cleared "$1"
}

# --- the instance's container ---

# dc <docker compose arguments>: Compose with the new volume's name in its environment while the daily install runs on it.
install_new=""
dc() {
  if [ -n "$install_new" ]; then DEMO_VOLUME=$install_new docker compose "$@"; else docker compose "$@"; fi
}

# read_service: sets state and health to the iris service's container state and health ("" when there is no container).
read_service() {
  local line
  state=""
  health=""
  line=$(dc ps --all --format '{{.State}} {{.Health}}' iris 2>/dev/null </dev/null) || line=""
  read -r state health <<EOF2
$line
EOF2
}

# wait_healthy <began>: waits until the iris container is running and healthy, at most DEMO_CHECK_WAIT seconds from <began>.
wait_healthy() {
  while :; do
    read_service
    if [ "$state" = running ] && [ "$health" = healthy ]; then return 0; fi
    if [ $((SECONDS - $1)) -ge "$max_wait" ]; then return 1; fi
    sleep "$poll"
  done
}

# start_instance: starts the stopped container and waits until it is healthy. Returns 1 with the alert `start` when it does not.
start_instance() {
  local began=$SECONDS
  log start "docker compose start iris"
  write_pending
  if ! dc start iris </dev/null >/dev/null 2>&1; then
    raise start "Docker Compose could not start the instance."
    return 1
  fi
  if wait_healthy "$began"; then
    log started "healthy after $((SECONDS - began)) s"
    pass start
    return 0
  fi
  raise start "The instance was not healthy $((SECONDS - began)) s after the start."
  return 1
}

# --- the status call, from inside the proxy's container ---

# The sign-in body, with the password, reaches wget on stdin (--post-file /dev/stdin). The token never is an argument of any command
# on the host or in the container: the status call and the sign-out are raw HTTP/1.0 requests that the shell's builtin printf
# writes to the standard input of busybox nc, and the answer is read back from its output. The python parts print only what the
# checks use.
py_signin='
import json, sys
try:
    d = json.load(sys.stdin)
    ok = isinstance(d, dict) and d.get("demo") is True and isinstance(d.get("name"), str) and isinstance(d.get("password"), str) and d["name"] != "" and d["password"] != ""
except Exception:
    ok = False
if not ok:
    sys.exit(1)
print(json.dumps({"user": d["name"], "password": d["password"]}))
'
py_token='
import json, sys
try:
    t = json.load(sys.stdin).get("access_token")
except Exception:
    t = None
if not isinstance(t, str) or t == "" or "\n" in t:
    sys.exit(1)
print(t)
'
# The answer of one raw HTTP/1.0 request, on stdin: prints the body (chunked coding decoded) when the status line is 2xx, else exits 1.
py_http='
import re, sys
raw = sys.stdin.buffer.read()
head, sep, body = raw.partition(b"\r\n\r\n")
if not sep:
    sys.exit(1)
lines = head.split(b"\r\n")
m = re.fullmatch(rb"HTTP/1\.[01] (\d{3})(?: .*)?", lines[0])
if not m or not 200 <= int(m.group(1)) < 300:
    sys.exit(1)
chunked = any(l.lower().replace(b" ", b"").startswith(b"transfer-encoding:chunked") for l in lines[1:])
if chunked:
    out = b""
    while True:
        size_line, sep, body = body.partition(b"\r\n")
        if not sep:
            sys.exit(1)
        try:
            n = int(size_line.split(b";")[0].strip() or b"x", 16)
        except ValueError:
            sys.exit(1)
        if n == 0:
            break
        if len(body) < n:
            sys.exit(1)
        out += body[:n]
        body = body[n + 2:]
    body = out
sys.stdout.write(body.decode("utf-8", "replace"))
'
# Prints: <resetNumber> <startsFreshAt or null> <serverTime> <1 when due, else 0>. Instants are parsed into numbers; they are not
# compared as text.
py_status='
import json, re, sys
pat = re.compile(r"(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})Z")
def instant(v):
    m = pat.fullmatch(v) if isinstance(v, str) else None
    if not m:
        raise ValueError("instant")
    return tuple(int(g) for g in m.groups())
try:
    d = json.load(sys.stdin)["data"]
    n = d["resetNumber"]
    if isinstance(n, bool) or not isinstance(n, int):
        raise ValueError("number")
    server = instant(d["serverTime"])
    fresh = d["startsFreshAt"]
    due = fresh is not None and instant(fresh) <= server
except Exception:
    sys.exit(1)
print(n, "null" if fresh is None else fresh, d["serverTime"], 1 if due else 0)
'

# read_status: signs in as the shared account, reads the status call and signs out. It sets s_reset, s_fresh, s_server and s_due,
# and returns 1 when the sign-in form, the sign-in or the status call does not answer as expected.
read_status() {
  local signin body login token raw line
  s_reset=""
  s_fresh=""
  s_server=""
  s_due=0
  signin=$(dc exec -T caddy sh -c 'exec wget -q -O - -T 20 http://iris:52773/ocudocket/sign-in.json' </dev/null 2>/dev/null) || return 1
  body=$(printf '%s' "$signin" | python3 -I -c "$py_signin") || return 1
  login=$(printf '%s' "$body" | dc exec -T caddy sh -c 'exec wget -q -O - -T 20 --header "Content-Type: application/json" --post-file /dev/stdin http://iris:52773/ocudocket/api/login' 2>/dev/null) || return 1
  body=""
  token=$(printf '%s' "$login" | python3 -I -c "$py_token") || return 1
  login=""
  raw=$(printf 'GET /ocudocket/api/v1/status HTTP/1.0\r\nHost: iris:52773\r\nAuthorization: Bearer %s\r\nConnection: close\r\n\r\n' "$token" | dc exec -T caddy sh -c 'exec nc -w 20 iris 52773' 2>/dev/null | python3 -I -c "$py_http")
  printf 'POST /ocudocket/api/logout HTTP/1.0\r\nHost: iris:52773\r\nAuthorization: Bearer %s\r\nContent-Length: 0\r\nConnection: close\r\n\r\n' "$token" | dc exec -T caddy sh -c 'exec nc -w 20 iris 52773' >/dev/null 2>&1
  token=""
  line=$(printf '%s' "$raw" | python3 -I -c "$py_status") || return 1
  read -r s_reset s_fresh s_server s_due <<EOF2
$line
EOF2
  return 0
}

# read_status_wait <seconds>: read_status, repeated every poll seconds until it answers or the seconds have passed.
read_status_wait() {
  local began=$SECONDS
  while :; do
    if read_status; then return 0; fi
    if [ $((SECONDS - began)) -ge "$1" ]; then return 1; fi
    sleep "$poll"
  done
}

# decide: prints restore when the answer just read is due, else none.
decide() {
  if [ "$s_due" = 1 ]; then echo restore; else echo none; fi
}

# write_pending: the post-check is owed from now on; post_pending runs it and removes the file.
write_pending() { : > "$pending_file"; }

# restore_instance: runs ./reset.sh and checks the answer after it. Returns 1 with the alert `restore` when either fails.
restore_instance() {
  local before=$s_reset out rc
  log restore "resetNumber=$s_reset startsFreshAt=$s_fresh serverTime=$s_server"
  write_pending
  out=$(bash ./reset.sh </dev/null 2>&1)
  rc=$?
  if [ "$rc" -ne 0 ]; then
    raise restore "reset.sh failed: $(printf '%s\n' "$out" | grep -vE '^[[:space:]]*Container ' | sed -n '1p' | cut -c1-200)"
    return 1
  fi
  if ! read_status_wait 120; then
    raise restore "The status call did not answer after the restore."
    return 1
  fi
  if [ "$s_reset" -gt "$before" ] && [ "$s_due" = 0 ]; then
    log restored "resetNumber=$s_reset"
    pass restore
    return 0
  fi
  raise restore "The status call did not show a new reset number and nothing due after the restore."
  return 1
}

# --- the post-check: reads only, in sessions of the instance ---

sys_text='For n = "SC_MasterTask", "SC_SCDailyTask" { Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT Suspended, LastStarted FROM %SYS.Task WHERE Name = ?", n) If '"'"'rs.%Next() { Write !, "RES task ", n, " missing" } Else { Write !, "RES task ", n, " suspended=", +rs.Suspended, " started=", $Translate(rs.LastStarted, " ", "~") } }
Halt'
sc_text='Set ok = ##class(OcuDocket.Product.Production).IsRunning()
Set sc = ##class(Ens.Director).GetProductionStatus(.pn, .ps)
Write !, "RES production running=", +ok, " state=", $Get(ps)
Set p = ##class(Ens.Config.Production).%OpenId($Parameter("OcuDocket.Product.Production", "Name"))
If $IsObject(p) { For i = 1:1:p.Items.Count() { Set it = p.Items.GetAt(i) If it.Enabled, it.PoolSize >= 1, $Extract(it.Name, 1, 10) = "OcuDocket " { Write !, "RES item ", $Translate(it.Name, " ", "~"), " jobs=", +##class(OcuDocket.Product.Production).IsItemRunning(it.Name) } } } Else { Write !, "RES item unreadable" }
Halt'

# session <namespace> <text>: the RES lines the text prints in an IRIS session of that namespace in the iris container.
session() {
  printf '%s\n' "$2" | dc exec -T iris iris session IRIS -U "$1" 2>/dev/null | LC_ALL=C tr -d '\r' | sed -n 's/^RES //p'
}

# field <text> <key>: the value of key=value on the line, up to the next space.
field() {
  local rest=${1#*" $2="}
  if [ "$rest" = "$1" ]; then return 1; fi
  printf '%s' "${rest%% *}"
}

post_check() {
  local out line name susp master_started="" first_started susp_any=0 msg="" seen=0 jobs began now

  out=$(session %SYS "$sys_text")
  for name in SC_MasterTask SC_SCDailyTask; do
    line=$(printf '%s\n' "$out" | grep "^task $name " | head -n 1)
    if [ -z "$line" ] || ! susp=$(field "$line" suspended); then
      msg="$msg $name could not be read."
      susp_any=1
      continue
    fi
    if [ "$susp" != 0 ]; then
      msg="$msg $name is suspended."
      susp_any=1
    fi
    if [ "$name" = SC_MasterTask ]; then master_started=$(field "$line" started); fi
  done
  if [ "$susp_any" = 1 ]; then
    raise task "The product's scheduled tasks:$msg"
    log post-check "tasks failed; the heartbeat wait is skipped"
  else
    pass task
    log post-check "tasks ok: SC_MasterTask and SC_SCDailyTask are not suspended"
  fi

  out=$(session SC "$sc_text")
  msg=""
  line=$(printf '%s\n' "$out" | grep '^production ' | head -n 1)
  if [ -z "$line" ]; then
    msg="$msg The production could not be read."
  elif [ "$(field "$line" running)" != 1 ] || [ "$(field "$line" state)" != 1 ]; then
    msg="$msg The product's production is not running (state $(field "$line" state))."
  fi
  if printf '%s\n' "$out" | grep -q '^item unreadable'; then
    msg="$msg The production's items could not be read."
  fi
  while IFS= read -r line; do
    case $line in
      "item unreadable"*) ;;
      "item "*)
        seen=$((seen + 1))
        jobs=$(field "$line" jobs)
        name=${line#item }
        name=${name%% *}
        if [ "$jobs" != 1 ]; then msg="$msg ${name//\~/ } has no job."; fi
        ;;
    esac
  done <<EOF2
$out
EOF2
  if [ "$seen" -lt 1 ] && [ -z "$msg" ]; then msg="$msg The production has no enabled OcuDocket item with a pool."; fi
  if [ -n "$msg" ]; then
    raise items "$msg"
    log post-check "production failed"
  else
    pass items
    log post-check "production ok: running, $seen item(s) with a pool each have a job"
  fi

  if [ "$susp_any" = 1 ]; then return 0; fi
  first_started=$master_started
  began=$SECONDS
  while :; do
    if [ $((SECONDS - began)) -ge "$max_beat" ]; then
      raise heartbeat "SC_MasterTask's last start did not change within $((SECONDS - began)) s."
      log post-check "heartbeat did not move"
      return 0
    fi
    sleep "$poll"
    out=$(session %SYS "$sys_text")
    line=$(printf '%s\n' "$out" | grep '^task SC_MasterTask ' | head -n 1)
    now=$(field "$line" started)
    if [ -n "$now" ] && [ "$now" != "$first_started" ] && [ "$now" != 0 ]; then
      pass heartbeat
      log post-check "heartbeat moved after $((SECONDS - began)) s"
      return 0
    fi
  done
}

# post_pending: runs the owed post-check when the status call answered in this run and no restore or install failed in it.
run_failed=0
post_pending() {
  if [ -e "$pending_file" ] && [ "$s_reset" != "" ] && [ "$run_failed" = 0 ]; then
    post_check
    rm -f -- "$pending_file"
  fi
}

# --- free space ---

# demo_env <name> <value pattern>: the value of the last line NAME=<value> of demo/.env when that value matches the extended
# expression, else nothing (so a later empty or other line turns an earlier value off); the file is never sourced.
demo_env() {
  local line="" value
  if [ -r "$root/demo/.env" ]; then
    line=$(grep -E "^$1=" "$root/demo/.env" 2>/dev/null | tail -n 1)
  fi
  value=${line#*=}
  if ! printf '%s\n' "$value" | grep -qxE -- "$2"; then value=""; fi
  printf '%s' "$value"
}

# min_free_mb: DEMO_MIN_FREE_MB from demo/.env (only digits), else 4096.
min_free_mb() {
  local value
  value=$(demo_env DEMO_MIN_FREE_MB '[0-9]+')
  if [ -z "$value" ] || [ "${#value}" -gt 9 ]; then value=4096; fi
  printf '%s' "$((10#$value))"
}

# free_mb: prints the whole megabytes free on the iris container's /durable; fails when they cannot be read.
free_mb() {
  local kb
  kb=$(dc exec -T iris df -Pk /durable </dev/null 2>/dev/null | awk 'NR == 2 { print $4 }')
  case $kb in
    '' | *[!0-9]*) return 1 ;;
  esac
  printf '%s' "$((kb / 1024))"
}

check_space() {
  local mb min
  if ! mb=$(free_mb); then
    raise space "The volume's free space could not be read."
    return 0
  fi
  min=$(min_free_mb)
  if [ "$mb" -lt "$min" ]; then
    raise space "The volume has $mb MB free, below the $min MB the check keeps."
  else
    pass space
  fi
}

# --- the daily install ---

# valid_name <text>: a Docker volume or container name that the check will use: letters, digits, underscore, dot and hyphen,
# beginning with a letter or digit.
valid_name() {
  case $1 in
    '' | [!A-Za-z0-9]* | *[!A-Za-z0-9_.-]*) return 1 ;;
  esac
  return 0
}

# root_env <name>: the last value of NAME=value in the root .env, without quotes; empty when there is none.
root_env() {
  local line value=""
  [ -f "$env_path" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    case $line in
      "$1="*) value=${line#*=} ;;
    esac
  done < "$env_path"
  value=${value%$'\r'}
  value=${value#\"}
  value=${value%\"}
  value=${value#\'}
  value=${value%\'}
  printf '%s' "$value"
}

# dataset_copy <id>: the host copy of the dataset that the active tree's manifest names, demo/dataset/<id>.<first 12 hexadecimal
# characters of the SHA-256 of data/<id>/manifest.json>; empty when the manifest is absent.
dataset_copy() {
  local f="$root/data/$1/manifest.json" h
  [ -f "$f" ] || return 0
  if command -v sha256sum >/dev/null 2>&1; then h=$(sha256sum < "$f" | cut -c1-12); else h=$(shasum -a 256 < "$f" | cut -c1-12); fi
  [ -n "$h" ] || return 0
  printf 'demo/dataset/%s.%s' "$1" "$h"
}

# write_env_volume <name>: the root .env with its last DEMO_VOLUME= line replaced, or one appended, and every other line as it was
# (a temporary file in the same folder, then a rename).
write_env_volume() {
  local n="" tmp="$root/.env.host-check.tmp"
  if [ -f "$env_path" ]; then n=$(grep -n '^DEMO_VOLUME=' "$env_path" | tail -n 1 | cut -d: -f1); fi
  {
    if [ -n "$n" ]; then
      if [ "$n" -gt 1 ]; then head -n $((n - 1)) "$env_path"; fi
      printf 'DEMO_VOLUME=%s\n' "$1"
      tail -n +$((n + 1)) "$env_path"
    else
      if [ -f "$env_path" ]; then cat "$env_path"; fi
      if [ -s "$env_path" ] && [ -n "$(tail -c 1 "$env_path")" ]; then printf '\n'; fi
      printf 'DEMO_VOLUME=%s\n' "$1"
    fi
  } > "$tmp" && mv -f -- "$tmp" "$env_path" && return 0
  rm -f -- "$tmp"
  return 1
}

# read_mount: sets m_project (the Compose project), m_volume (the volume mounted at /durable) and m_cid (the container's id) of
# the iris container.
read_mount() {
  local cid line
  m_project=""
  m_volume=""
  m_cid=""
  cid=$(dc ps --all -q iris </dev/null 2>/dev/null | head -n 1)
  [ -n "$cid" ] || return 1
  m_cid=$cid
  line=$(docker inspect --format '{{index .Config.Labels "com.docker.compose.project"}} {{range .Mounts}}{{if eq .Destination "/durable"}}{{.Name}}{{end}}{{end}}' "$cid" 2>/dev/null </dev/null) || return 1
  read -r m_project m_volume <<EOF2
$line
EOF2
  [ -n "$m_volume" ]
}

# The volumes of the install in hand: d_old (the one that serves) and d_new (the one the install builds).
d_old=""
d_new=""
# The image the instance ran before a code update (--install-now), as the journal's image= field; empty for the daily install.
d_image=""

# valid_image <id>: succeeds for an image id as Docker prints it (sha256: and hexadecimal digits).
valid_image() {
  case $1 in
    sha256:?*) ;;
    *) return 1 ;;
  esac
  case ${1#sha256:} in *[!0-9a-f]*) return 1 ;; esac
  return 0
}

# write_journal <step>: the journal of the install in hand.
write_journal() {
  printf 'old=%s new=%s step=%s%s\n' "$d_old" "$d_new" "$1" "${d_image:+ image=$d_image}" > "$journal_file"
}

# retag_image: tags the image of the journal back as <project>-iris, so that the earlier volume starts on the earlier code. It does
# nothing for the daily install.
retag_image() {
  [ -n "$d_image" ] || return 0
  read_mount
  if valid_name "$m_project" && docker tag "$d_image" "${m_project}-iris" </dev/null >/dev/null 2>&1; then
    log install "the earlier image is tagged back as ${m_project}-iris"
  else
    log install "the earlier image could not be tagged back"
  fi
}

# remove_volume <name>: the one place that removes a volume. It removes only a volume that the journal names (d_old or d_new)
# and that the iris container does not mount. A volume that Docker, still answering a listing, no longer has counts as removed.
remove_volume() {
  if ! valid_name "$1" || { [ "$1" != "$d_old" ] && [ "$1" != "$d_new" ]; }; then return 1; fi
  if read_mount && [ "$m_volume" = "$1" ]; then return 1; fi
  if docker volume rm "$1" </dev/null >/dev/null 2>&1; then return 0; fi
  if docker volume inspect "$1" </dev/null >/dev/null 2>&1; then return 1; fi
  docker volume ls -q </dev/null >/dev/null 2>&1
}

# remove_seed: removes the one-off container of the install in hand, if it is there.
remove_seed() { docker rm -f "${d_new}_seed" </dev/null >/dev/null 2>&1; }

# install_due: succeeds when DEMO_INSTALL_HOUR names an hour, the hour of serverTime in the answer just read is not earlier, and
# no attempt was made on the date of that serverTime.
install_due() {
  local hour
  hour=$(demo_env DEMO_INSTALL_HOUR '[0-9]{1,2}')
  [ -n "$hour" ] || return 1
  [ "$((10#$hour))" -le 23 ] || return 1
  [ "$((10#${s_server:11:2}))" -ge "$((10#$hour))" ] || return 1
  [ "$(cat "$day_file" 2>/dev/null)" != "${s_server%%T*}" ]
}

# fall_back <step> <reason>: the instance serves from the earlier volume again, the new volume and the marker and journal are
# gone, and the alert `install` names the step and the reason. It then runs the owed post-check. When the instance does not
# mount the earlier volume after the start (the start failed, or Docker did not answer), only the marker goes: the journal stays,
# and the next run falls back again before anything else.
fall_back() {
  local step=$1 reason=$2 began=$SECONDS healthy=0
  log install "falling back to $d_old at step $step: $reason"
  remove_seed
  install_new=""
  write_pending
  retag_image
  if dc up -d --no-deps iris </dev/null >/dev/null 2>&1 && wait_healthy "$began"; then healthy=1; fi
  if [ "$healthy" = 0 ]; then
    s_reset=""
    raise start "The instance was not healthy $((SECONDS - began)) s after the fall-back to $d_old."
  fi
  if ! read_mount || [ "$m_volume" != "$d_old" ]; then
    rm -f -- "$marker_file"
    have_marker=0
    s_reset=""
    log install "the instance does not mount $d_old after the fall-back's start: the journal stays for the next run"
    raise install "The daily install could not fall back to $d_old at step $step: $reason."
    return 0
  fi
  if [ "$healthy" = 1 ]; then read_status_wait "$status_wait"; fi
  if ! remove_volume "$d_new"; then reason="$reason; the new volume $d_new could not be removed"; fi
  rm -f -- "$marker_file" "$journal_file"
  have_marker=0
  log fell-back "volume=$d_old step=$step resetNumber=${s_reset:-unknown} seconds=$((SECONDS - began))"
  raise install "The daily install fell back at step $step: $reason."
  if [ "$s_reset" != "" ]; then
    post_check
    rm -f -- "$pending_file"
  fi
}

# finish_switch: the root .env names the new volume: the earlier one is removed when no container mounts it, and the marker and
# the journal go.
finish_switch() {
  local gone=1
  write_pending
  if ! remove_volume "$d_old"; then gone=0; fi
  rm -f -- "$marker_file" "$journal_file"
  have_marker=0
  if [ "$gone" = 0 ]; then raise install "The earlier volume $d_old could not be removed."; fi
  return "$((1 - gone))"
}

# daily_install: the install of a due run (see the header). Returns 0 when the new volume serves and 1 otherwise; every failure
# has raised the alert `install`.
daily_install() {
  local id copy before out mb min stop_at prep_at rc failed_line marker_at named
  before=$s_reset
  printf '%s\n' "${s_server%%T*}" > "$day_file"
  id=$(root_env OCUDOCKET_DATASET)
  if [ -z "$id" ]; then id=supplied; fi
  case $id in
    [A-Za-z0-9]*) ;;
    *)
      raise install "The dataset name in .env is not a plain name."
      return 1
      ;;
  esac
  case $id in
    *[!A-Za-z0-9_-]*)
      raise install "The dataset name in .env is not a plain name."
      return 1
      ;;
  esac
  log install "daily install: resetNumber=$s_reset serverTime=$s_server dataset=$id"

  copy=$(dataset_copy "$id")
  if [ -z "$copy" ]; then
    raise install "The dataset's manifest data/$id/manifest.json could not be read."
    return 1
  fi
  if ! out=$(python3 -I "$root/demo/dataset.py" check "$id" "$root/$copy" </dev/null 2>&1); then
    raise install "The host copy of the dataset does not match its manifest: $(printf '%s\n' "$out" | sed -n '1p' | cut -c1-200)"
    return 1
  fi
  if ! read_mount || ! valid_name "$m_project" || ! valid_name "$m_volume"; then
    raise install "The instance's volume could not be read."
    return 1
  fi
  d_old=$m_volume
  if [ "$install_now" = 1 ]; then
    d_image=$(docker inspect --format '{{.Image}}' "$m_cid" </dev/null 2>/dev/null | head -n 1)
    if ! valid_image "$d_image"; then
      d_image=""
      raise install "The instance's image could not be read."
      return 1
    fi
  fi
  d_new=${m_project}_durable_${s_server//[-:TZ]/}
  if ! valid_name "$d_new" || [ "$d_new" = "$d_old" ]; then
    raise install "The new volume's name $d_new is not usable."
    return 1
  fi
  # The fall-back starts the volume that the root .env names (Compose's default when it names none): it must be this one.
  named=$(root_env DEMO_VOLUME)
  if [ "${named:-${m_project}_durable}" != "$d_old" ]; then
    raise install "The root .env does not name the volume the instance mounts ($d_old), so a fall-back could not return to it."
    return 1
  fi
  if ! mb=$(free_mb); then
    raise install "The volume's free space could not be read."
    return 1
  fi
  min=$(min_free_mb)
  if [ "$mb" -lt "$min" ]; then
    raise install "The volume has $mb MB free, below the $min MB the daily install needs."
    return 1
  fi
  pass install

  write_journal prepare
  have_marker=1
  printf '%s\n' "$s_server" > "$marker_file"
  write_pending
  marker_at=$SECONDS
  stop_at=$SECONDS
  log install "marker set: $d_old stays until $d_new is ready"

  if ! dc stop iris </dev/null >/dev/null 2>&1; then
    fall_back prepare "docker compose could not stop the instance"
    return 1
  fi

  prep_at=$SECONDS
  install_new=$d_new
  DEMO_VOLUME=$d_new docker compose run --rm --no-deps -T --name "${d_new}_seed" -e "DEMO_DATASET_ID=$id" \
    -v "$root/$copy/upstream:/opt/demo/upstream:ro" -v "$root/demo/seed-volume.sh:/opt/demo/seed-volume.sh:ro" \
    iris --after /opt/demo/seed-volume.sh </dev/null >/dev/null 2>&1 &
  seed_pid=$!
  while kill -0 "$seed_pid" 2>/dev/null; do
    if [ $((SECONDS - stop_at)) -ge "$install_wait" ]; then
      kill "$seed_pid" 2>/dev/null
      remove_seed
      wait "$seed_pid" 2>/dev/null
      seed_pid=""
      fall_back prepare "the one-off container did not end in $((SECONDS - stop_at)) s"
      return 1
    fi
    sleep "$poll"
  done
  wait "$seed_pid"
  rc=$?
  seed_pid=""
  if [ "$rc" -ne 0 ]; then
    fall_back prepare "the one-off container ended with status $rc"
    return 1
  fi
  log install "prepared in $((SECONDS - prep_at)) s"

  write_journal install
  if ! dc up -d --no-deps iris </dev/null >/dev/null 2>&1; then
    fall_back install "docker compose could not start the instance on $d_new"
    return 1
  fi
  while :; do
    read_service
    failed_line=""
    if [ "$state" = running ]; then
      failed_line=$(dc exec -T iris sh -c 'head -n 1 /durable/ocudocket/failed 2>/dev/null' </dev/null 2>/dev/null | cut -c1-200)
    fi
    if [ -n "$failed_line" ]; then
      fall_back install "$failed_line"
      return 1
    fi
    if [ "$state" = running ] && [ "$health" = healthy ] && read_status; then
      if [ "$s_reset" -gt "$before" ]; then break; fi
      fall_back install "the reset number $s_reset is not above $before"
      return 1
    fi
    if [ $((SECONDS - stop_at)) -ge "$install_wait" ]; then
      fall_back install "not ready in $((SECONDS - stop_at)) s"
      return 1
    fi
    sleep "$poll"
  done

  write_pending
  if ! write_env_volume "$d_new"; then
    fall_back install "the root .env could not be written"
    return 1
  fi
  install_new=""
  write_journal switched
  finish_switch
  rc=$?
  log installed "volume=$d_new earlier=$d_old resetNumber=$s_reset seconds=$((SECONDS - marker_at))"
  rm -f -- "$wait_file"
  if [ "$rc" = 0 ]; then pass install; fi
  post_check
  rm -f -- "$pending_file"
  return 0
}

# recover_install: finishes the daily install that an earlier run began and did not end: a journal that names the new volume
# (step switched, or a root .env that already names it) is finished, any other is rolled back like a failed install.
recover_install() {
  local line step
  line=$(sed -n '1p' "$journal_file" 2>/dev/null)
  d_old=$(field " $line" old)
  d_new=$(field " $line" new)
  step=$(field " $line" step)
  d_image=$(field " $line" image)
  if ! valid_image "$d_image"; then d_image=""; fi
  if ! valid_name "$d_old" || ! valid_name "$d_new" || { [ "$step" != prepare ] && [ "$step" != install ] && [ "$step" != switched ]; }; then
    rm -f -- "$marker_file" "$journal_file"
    raise install "The journal of an earlier daily install could not be read."
    return 0
  fi
  if [ -e "$marker_file" ]; then have_marker=1; fi
  log install "finishing an earlier daily install: old=$d_old new=$d_new step=$step"
  if [ "$step" = switched ] || [ "$(root_env DEMO_VOLUME)" = "$d_new" ]; then
    if finish_switch; then pass install; fi
    log installed "volume=$d_new earlier=$d_old finished by a later run"
  else
    fall_back "$step" "an earlier run ended before the install was ready"
  fi
}

# install_now_run: the daily install's steps at once (--install-now). Returns 0 when the new volume serves and 1 otherwise.
install_now_run() {
  if [ -e "$journal_file" ]; then
    recover_install
    if [ -e "$journal_file" ]; then return 1; fi
  fi
  read_service
  if [ "$state" != running ] || [ "$health" != healthy ]; then
    raise install "The code update needs a healthy instance; it is ${state:-missing}${health:+, $health}."
    return 1
  fi
  read_status
  if [ "$s_reset" = "" ]; then
    raise status "The status call could not be read as the shared account."
    return 1
  fi
  pass status
  daily_install
}

# --- one run ---

main() {
  local started=0 action
  if [ -e "$journal_file" ]; then
    recover_install
    if [ -e "$journal_file" ]; then return 0; fi
  fi
  read_service
  if [ -z "$state" ]; then
    raise instance "The instance's container does not exist or Docker did not answer."
    return 0
  fi
  pass instance
  case $state in
    running) ;;
    exited | created | dead)
      if ! start_instance; then return 0; fi
      started=1
      ;;
    *)
      log starting "the instance is $state"
      return 0
      ;;
  esac
  if [ "$health" != healthy ]; then
    log starting "the instance is running and not healthy yet"
    check_space
    return 0
  fi
  if [ "$started" = 0 ] && is_active start; then
    log started "healthy after an earlier start"
    pass start
    started=1
  fi

  if [ "$started" = 1 ]; then
    read_status_wait "$status_wait"
  else
    read_status
  fi
  if [ "$s_reset" != "" ]; then
    pass status
    action=$(decide)
    if install_due; then
      if ! daily_install; then run_failed=1; fi
      if [ "$action" = none ]; then rm -f -- "$wait_file"; fi
    elif [ "$action" = restore ]; then
      if restore_waits; then
        :
      elif restore_instance; then
        rm -f -- "$wait_file"
      else
        run_failed=1
        printf '10\n' > "$wait_file"
      fi
    else
      log not-due "resetNumber=$s_reset startsFreshAt=$s_fresh serverTime=$s_server"
      pass restore
      rm -f -- "$wait_file"
    fi
    post_pending
  else
    raise status "The status call could not be read as the shared account."
  fi
  check_space
  return 0
}

# restore_waits: succeeds, with a `restore-wait` line, while a failed restore's back-off has runs left.
restore_waits() {
  local n=0
  { read -r n < "$wait_file"; } 2>/dev/null
  case $n in
    '' | *[!0-9]*) n=0 ;;
  esac
  if [ "$n" -le 0 ]; then return 1; fi
  n=$((n - 1))
  printf '%s\n' "$n" > "$wait_file"
  log restore-wait "$n more runs before the next try; the last restore failed"
  return 0
}

# bounded_read <output file> <command and arguments>: runs the command in a process group of its own, with its output in the file,
# and stops it once it has run read_wait seconds, counted in polls of 0.1 s so that it is never stopped sooner. Succeeds when the
# command ends in time with status 0. A command that runs out of time is killed with every process of its group (the one that
# waits on Docker included), and the status is 124. The cleanup does the same when the run is stopped meanwhile.
bounded_read() {
  local out=$1 polls=0 pid
  shift
  # The launch runs with stderr silenced: what the shell or the read reports while the read starts (bash 3.2's job control can report
  # a failed setpgid from the forked read, before the read's own redirections apply) reaches neither stdout nor the run log.
  {
    set -m
    "$@" > "$out" 2>/dev/null </dev/null &
    pid=$!
    read_pid=$pid
    set +m
  } 2>/dev/null
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$polls" -ge $((read_wait * 10)) ]; then
      kill_group "$pid"
      { wait "$pid"; } 2>/dev/null
      read_pid=""
      return 124
    fi
    sleep 0.1
    polls=$((polls + 1))
  done
  { wait "$pid"; } 2>/dev/null
  local rc=$?
  read_pid=""
  return $rc
}

# write_signal: writes demo/state/outside.json (see the header) by a temporary file and a rename. It logs nothing, raises nothing and
# never changes the run's exit code. Each of its three Docker reads ends within DEMO_CHECK_READ seconds; a read that fails or runs
# out of time leaves every gateway field null and the run 0.
write_signal() {
  local n=0 out_file=$root/demo/state/outside.json tmp_file cid="" started="-" glog="" ok=1
  if [ -f "$active_file" ]; then n=$(grep -c . "$active_file" 2>/dev/null); fi
  case $n in
    '' | *[!0-9]*) n=0 ;;
  esac
  tmp_file=$out_file.$$
  signal_tmp=$tmp_file
  if bounded_read "$tmp_file.log" dc logs --no-color --no-log-prefix --since 24h gateway; then
    glog=$(cat "$tmp_file.log" 2>/dev/null)
    bounded_read "$tmp_file.cid" dc ps -q gateway
    if [ "$?" = 124 ]; then ok=0; else cid=$(sed -n '1p' "$tmp_file.cid" 2>/dev/null); fi
    if [ "$ok" = 1 ] && [ -n "$cid" ]; then
      bounded_read "$tmp_file.started" docker inspect -f '{{.State.StartedAt}}' "$cid"
      if [ "$?" = 124 ]; then ok=0; else started=$(sed -n '1p' "$tmp_file.started" 2>/dev/null); fi
    fi
    if [ -z "$started" ]; then started="-"; fi
  else
    ok=0
  fi
  if [ "$ok" != 1 ]; then
    glog=""
    started="-"
  fi
  rm -f -- "$tmp_file.log" "$tmp_file.cid" "$tmp_file.started"
  if printf '%s\n' "$glog" | python3 -I "$root/demo/host-signal.py" "$(stamp)" "$n" "$started" > "$tmp_file" 2>/dev/null && chmod 600 "$tmp_file" 2>/dev/null && mv -f -- "$tmp_file" "$out_file" 2>/dev/null; then
    signal_tmp=""
    return 0
  fi
  rm -f -- "$tmp_file"
  signal_tmp=""
  return 0
}

if ! take_lock; then
  log skip "another run holds the lock"
  note_skip
  write_signal
  exit "$install_now"
fi
rm -f -- "$skips_file"
pass lock
if [ "$install_now" = 1 ]; then
  install_now_run
  now_rc=$?
  write_signal
  exit "$now_rc"
fi
main
write_signal
exit 0
