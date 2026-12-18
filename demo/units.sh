#!/usr/bin/env bash
# The demo's license and memory reader, on the host or in a stack's folder: it reports the license units the instance holds and the
# memory its container uses, and it can hold units so that a measurement meets a full license.
#
#   bash demo/units.sh [sample]
#   bash demo/units.sh hold --fill <seconds>
#   bash demo/units.sh hold <n> <seconds>
#
# It works in the folder that holds its demo/ folder (the repository root on the host, or a stack's folder), wherever it is started;
# that folder's .env names the Compose project: the caller's COMPOSE_FILE, COMPOSE_PROJECT_NAME, DEMO_VOLUME and OCUDOCKET_WEB_PORT
# are dropped (demo/session.sh). It runs as the user that runs the demo (bash 3.2, no root, no sudo) and writes no file. Its only way
# into the instance is docker compose exec -T iris iris session IRIS -U %SYS.
#
# sample (the default) is one session in %SYS that sets, kills and saves nothing, and one docker stats read. It prints:
#   UNITS consumed=<n> available=<n> enforced=<n>   $SYSTEM.License LUConsumed, LUAvailable and KeyEnforcedUnits
#   LICENSE maxcon=<n>                              $SYSTEM.License MaxConnections
#   HOLDER <UserId> lu=<n> type=<type> connects=<n> cspcon=<n> grace=<n>
#                                                   one line for each row of the %SYSTEM.License:UserList query; the holder 00 is
#                                                   the reading session itself. An address in a line is masked: 127.x.x.x as
#                                                   <loopback>, any other IPv4 or IPv6 literal as <address>.
#   MEMORY iris_mib=<n> superset_mib=<n|none> host_available_mib=<n|unknown>
#                                                   the instance container's memory use and Superset's, in whole MiB (none when
#                                                   no Superset container runs), and the host's MemAvailable from /proc/meminfo
#                                                   in whole MiB (unknown when it is not readable, as on macOS)
#   INSTALL hour=<h|none> now=<UTC hour> window=<yes|no>
#                                                   DEMO_INSTALL_HOUR as demo/.env holds it, the UTC hour now, and whether now is
#                                                   inside the daily install's window: that hour or the hour before it, or the
#                                                   marker demo/state/daily-install exists
#   SAMPLE seconds=<n>                              the seconds the sample took
# hold starts n background sessions (with --fill, n is the enforced units minus the units consumed apart from the reading session's
# own, so that every unit is taken and no reader or visitor can get one), each of which takes one license unit with
# $SYSTEM.License.Login("ocd-hold-<i>") (tried every half second for up to two minutes, since a reading session may hold the unit for a
# moment), waits the given seconds and halts, which returns the unit. It starts n minus 1 holds and reads
# the sample until it shows them, starts the last, and prints HELD <n> once no reading session can start any more (every unit is held;
# with a fake instance that never refuses a reading session, once the sample shows all n). It then waits on the sessions' PIDs and
# prints RELEASED. Nothing is written in the instance. A stop signal ends the waiting; the sessions end by themselves when their time
# is up. Inside the daily install's window (the INSTALL line says window=yes) hold prints FAIL units inside the daily install hour and
# exits 1 before it reads the instance or takes anything.
#
# Output is fixed words, numbers and the instance's own holder ids with every address masked. Exit codes: 0 done, 1 when the
# instance could not be read (the line FAIL units the instance could not be read) or the holds did not all start or the window is
# on, 2 for a usage error.
set -u
export LC_ALL=C

usage() {
  echo "usage: bash demo/units.sh [sample | hold --fill <seconds> | hold <n> <seconds>]" >&2
  exit 2
}

mode=sample
hold_n=""
hold_secs=""
case ${1:-} in
  '' | sample)
    [ $# -le 1 ] || usage
    ;;
  hold)
    mode=hold
    case ${2:-} in
      --fill)
        [ $# -eq 3 ] || usage
        hold_n=fill
        hold_secs=$3
        ;;
      *)
        [ $# -eq 3 ] || usage
        hold_n=$2
        hold_secs=$3
        case $hold_n in '' | *[!0-9]*) usage ;; esac
        [ "$hold_n" -ge 1 ] && [ "$hold_n" -le 64 ] || usage
        ;;
    esac
    case $hold_secs in '' | *[!0-9]*) usage ;; esac
    [ "${#hold_secs}" -le 4 ] && [ "$((10#$hold_secs))" -ge 1 ] && [ "$((10#$hold_secs))" -le 3600 ] || usage
    hold_secs=$((10#$hold_secs))
    ;;
  *) usage ;;
esac

root=$(cd "$(dirname "$0")/.." && pwd) || exit 1
cd "$root" || exit 1
. "$root/demo/session.sh"

sample_text='Write !,"RES units ",$SYSTEM.License.LUConsumed()," ",$SYSTEM.License.LUAvailable()," ",$SYSTEM.License.KeyEnforcedUnits()
Write !,"RES maxcon ",$SYSTEM.License.MaxConnections()
Set r=##class(%ResultSet).%New("%SYSTEM.License:UserList") If $SYSTEM.Status.IsOK(r.Execute()) { While r.Next() { Write !,"RES holder ",r.Get("UserId")," lu=",r.Get("LU")," type=",r.Get("Type")," connects=",r.Get("Connects")," cspcon=",r.Get("CSPCon")," grace=",r.Get("Grace") } }
Write !,"RES done"
Halt'

unreadable() {
  echo "FAIL units the instance could not be read"
  exit 1
}

# mask: standard input with every address masked. 127.x.x.x is <loopback>; any other IPv4 or IPv6 literal is <address>. An IPv4
# address inside an IPv6 one goes with it.
mask() {
  sed -E -e 's/(^|[^0-9.])127(\.[0-9]{1,3}){3}/\1<loopback>/g' \
    -e 's/(^|[^0-9.])[0-9]{1,3}(\.[0-9]{1,3}){3}/\1<address>/g' \
    -e 's/[0-9A-Fa-f]*:[0-9A-Fa-f:]*:[0-9A-Fa-f]*(<(address|loopback)>)?(%[A-Za-z0-9_.-]+)?/<address>/g'
}

# hour_of <text>: the number of a whole hour, 0 to 23, without a leading zero, or nothing.
hour_of() {
  case $1 in '' | *[!0-9]*) return 0 ;; esac
  [ "${#1}" -le 2 ] && [ "$((10#$1))" -le 23 ] && printf '%s' "$((10#$1))"
}

# install_line: the INSTALL line. It sets install_window to yes or no. DEMO_INSTALL_HOUR is read as host-check.sh reads it: the last
# line NAME=<digits> of demo/.env, the file never sourced.
install_window=no
install_line() {
  local line="" value="" hour="" now before
  if [ -r "$root/demo/.env" ]; then line=$(grep -E '^DEMO_INSTALL_HOUR=' "$root/demo/.env" 2>/dev/null | tail -n 1); fi
  value=${line#*=}
  if printf '%s\n' "$value" | grep -qxE '[0-9]{1,2}'; then hour=$(hour_of "$value"); fi
  now=$(hour_of "$(date -u +%H 2>/dev/null)")
  install_window=no
  if [ -n "$hour" ] && [ -n "$now" ]; then
    before=$(((hour + 23) % 24))
    if [ "$now" = "$hour" ] || [ "$now" = "$before" ]; then install_window=yes; fi
  fi
  if [ -e "$root/demo/state/daily-install" ]; then install_window=yes; fi
  echo "INSTALL hour=${hour:-none} now=${now:-unknown} window=$install_window"
}

# host_available_mib: MemAvailable of /proc/meminfo in whole MiB, or nothing when it cannot be read.
host_available_mib() {
  local kb
  kb=$(sed -n 's/^MemAvailable:[[:space:]]*\([0-9][0-9]*\)[[:space:]]*kB.*/\1/p' /proc/meminfo 2>/dev/null | head -n 1)
  if [ -n "$kb" ]; then printf '%s' "$((kb / 1024))"; fi
}

# memory_mib <service>: that service's container's memory use in whole MiB, or nothing.
memory_mib() {
  local cid use
  cid=$(docker compose ps -q "$1" </dev/null 2>/dev/null | head -n 1)
  [ -n "$cid" ] || return 0
  use=$(docker stats --no-stream --format '{{.MemUsage}}' "$cid" </dev/null 2>/dev/null | head -n 1)
  printf '%s\n' "$use" | awk -F' / ' '{
    v = $1; n = v + 0
    if (v ~ /[Kk][Ii]?[Bb]/) n = n / 1024
    else if (v ~ /[Gg][Ii]?[Bb]/) n = n * 1024
    else if (v ~ /[Tt][Ii]?[Bb]/) n = n * 1048576
    else if (v ~ /^[0-9.]+[Bb]$/) n = n / 1048576
    if (0 < n) printf "%d\n", n + 0.5
  }'
}

# take_sample: sets sample_lines to the RES lines of one session, and exits 1 when the units cannot be read.
sample_lines=""
take_sample() {
  sample_lines=$(session %SYS "$sample_text")
  printf '%s\n' "$sample_lines" | grep -q '^done$' || unreadable
  printf '%s\n' "$sample_lines" | grep -q '^units [0-9]* [0-9]* [0-9]*$' || unreadable
}

# print_sample <began>: the sample's lines, as the words of the header says.
print_sample() {
  local m ss av
  printf '%s\n' "$sample_lines" | sed -n 's/^units \([0-9]*\) \([0-9]*\) \([0-9]*\)$/UNITS consumed=\1 available=\2 enforced=\3/p'
  printf '%s\n' "$sample_lines" | sed -n 's/^maxcon \([0-9]*\)$/LICENSE maxcon=\1/p'
  printf '%s\n' "$sample_lines" | sed -n 's/^holder /HOLDER /p' | mask
  m=$(memory_mib iris)
  ss=$(memory_mib superset)
  av=$(host_available_mib)
  echo "MEMORY iris_mib=${m:-unknown} superset_mib=${ss:-none} host_available_mib=${av:-unknown}"
  install_line
  echo "SAMPLE seconds=$((SECONDS - $1))"
}

began=$SECONDS
if [ "$mode" = hold ]; then
  install_line >/dev/null
  if [ "$install_window" = yes ]; then
    echo "FAIL units inside the daily install hour"
    exit 1
  fi
fi
take_sample
if [ "$mode" = sample ]; then
  print_sample "$began"
  exit 0
fi

# --- hold ---

consumed=$(printf '%s\n' "$sample_lines" | sed -n 's/^units \([0-9]*\) .*/\1/p')
enforced=$(printf '%s\n' "$sample_lines" | sed -n 's/^units [0-9]* [0-9]* \([0-9]*\)$/\1/p')
# the reading session above holds one unit as the holder 00 and is gone when this script's holds start
own=$(printf '%s\n' "$sample_lines" | grep -c '^holder 00 lu=[1-9]')
steady=$((consumed - own))
if [ "$hold_n" = fill ]; then
  hold_n=$((enforced - steady))
  if [ "$hold_n" -lt 1 ]; then
    echo "FAIL units no free unit to hold: consumed=$steady enforced=$enforced"
    exit 1
  fi
fi

stopped=0
pids=""
on_stop() {
  stopped=1
  # shellcheck disable=SC2086
  if [ -n "$pids" ]; then kill $pids 2>/dev/null; fi
}
trap on_stop HUP INT TERM

# start_hold <i>: a background session that takes one unit under its own name, waits and halts. A session's output reaches this
# script only when the session halts, so a hold is known by what the sample shows, not by a line from the session.
start_hold() {
  local text
  text="For t=1:1:240 { Set x=\$SYSTEM.License.Login(\"ocd-hold-$1\") Quit:x>0  Hang 0.5 }
Hang $hold_secs
Halt"
  { printf '%s\n' "$text" | docker compose exec -T iris iris session IRIS -U %SYS >/dev/null 2>&1; } &
  pids="$pids $!"
}
# held_seen: how many holds the sample shows now (nothing when no reading session can start).
held_seen() {
  local out
  out=$(session %SYS "$sample_text")
  printf '%s\n' "$out" | grep -q '^done$' || return 1
  printf '%s\n' "$out" | grep -c '^holder ocd-hold-[0-9]' || true
}

# The first n minus 1 holds leave one unit for the reading session, which shows them; the last takes that unit, and with every unit
# held no reading session can start: that, with the other holds seen before it, is the proof that the license is full.
i=1
while [ "$i" -lt "$hold_n" ]; do
  start_hold "$i"
  i=$((i + 1))
done
ready=0
tries=0
while [ "$tries" -lt 60 ] && [ "$stopped" = 0 ]; do
  seen=$(held_seen) && [ "${seen:-0}" -ge "$((hold_n - 1))" ] && { ready=1; break; }
  tries=$((tries + 1))
  sleep 1
done
if [ "$ready" = 1 ]; then
  start_hold "$hold_n"
  ready=0
  tries=0
  while [ "$tries" -lt 30 ] && [ "$stopped" = 0 ]; do
    seen=$(held_seen)
    if [ $? -ne 0 ] && docker compose ps -q iris </dev/null 2>/dev/null | grep -q .; then
      ready=1
      break
    fi
    if [ "${seen:-0}" -ge "$hold_n" ]; then
      ready=1
      break
    fi
    tries=$((tries + 1))
    sleep 1
  done
fi
rc=0
if [ "$ready" = 1 ]; then
  echo "HELD $hold_n"
else
  echo "FAIL units $hold_n holds were asked for and not all took a unit in time"
  rc=1
fi
for p in $pids; do wait "$p" 2>/dev/null; done
echo RELEASED
exit "$rc"
