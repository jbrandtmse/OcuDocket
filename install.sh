#!/usr/bin/env bash
# OcuDocket install: checks Docker, picks free host ports once and pins them in .env, starts the stack, waits until the
# container is healthy and prints where to sign in. With Superset (the compose profile bi, which it pins on a first run) it
# also pins Superset's port, generates its secrets and waits for it.
#
#   ./install.sh        (or: bash install.sh, from any folder)
#
# It holds no install logic: everything inside the instance is done by the package's installer, run by the container's
# after-start command. The first start restarts the container once, on purpose, to take the saved copy; this script treats that
# restart as normal and keeps waiting. It stops before it changes anything when the folder holds no built screen
# (web/dist/index.html, which only a release tree has). It stops with exit 1 when the container is not running for 60 s, when the installer
# wrote a failure message (it prints that message), or when the container is not healthy 4402 s after docker compose up -d
# returned (the image build, and the base image's download on a first install, are not counted).
# The 4402 s are the installer's own longest waits on the path of an install over a running instance, added: the package load 300 s
# (the install tier's limit), the starts of the change item, the KPI reader item, the analysis item, the reconciler item and the
# weather item, 2 x (60 + 80) s each (AfterInstall ChangesWait for each of the two polls of an item that AfterInstall starts, and
# AfterInstall UpdateWait for each of the two production updates of a restart: an item that runs already is restarted, which polls
# ChangesWait for its stop and as long again for its new job; a fresh start's worst case, about 141 s, is inside the 280 s), 2 x 240 s for
# the weather item's stop (AfterInstall WeatherStopWait: its production update waits that long for the lock on the active production and
# again for the stop of a job in the middle of an attempt), 302 s for AfterInstall's own production update after the reconciler start,
# which is tried up to three times, one second apart (AfterInstall ProductionUpdateRetries and ProductionUpdateTimeout: 3 x (30 + 30 +
# 20 + 20) + 2 with every director lock contended and one job to stop, 62 s when none is contended; each further job to stop adds 20 s
# to a try, and this update has at most one: the one running item whose settings the install changes is the product's Queue Issue
# Analysis, which has one job), 600 s for each install-time command (AfterInstall CommandWait; two exist, OcuDocket.Flow.Recompute and
# OcuDocket.Flow.Reconcile, so 2 x 600), the wait for every candidate to be listed 600 s (AfterInstall
# ListedWait) and the capture restart 120 s: 300 + 2 x (60 + 80) x 5 + 2 x 240 + 302 + 2 x 600 + 600 + 120.
# ci/tests/install-sh.test.sh fails when this default falls below that sum, so a story that adds an install-time command raises it.
# The sum covers every timed wait of the code, with time to spare (inference, read from the code): a restart's two production updates make
# no check for a needed update, so each restart but the weather item's leaves 50 s or more of its 280 s unused and the weather item's restart
# about 80 s of its 760 s, the runtime lock of its stop update (up to 30 s) included.
# Measured basis of the per-start bound. Locally (2026-12-17 UTC, Docker on an Apple Silicon Mac, the container uncapped, other IRIS
# containers running on the machine, the default step list, images present), the first OcuDocket item start came 37 s after the first
# install began (the package load included), the capture was requested 2 s after it, and the instance was ready 7 s after that: 46 s from
# the first install to ready, 54 s for the whole install.sh run. On the hosted rehearsal run 49778391326 (docs/rehearsal/49778391326/), the
# first OcuDocket item start to the capture request took 28 s on x86_64 and 29 s on aarch64, and the whole install.sh run 158 s and 163 s.
# Both runs were first installs, so every item start was a fresh one and no restart was measured, and the span from the first item start
# to the capture request holds the item starts, the install-time commands and the wait until every candidate is listed together. Both are
# far inside the bound, which is the code's worst case (inference: the director's lock waits and the stop of a busy job are not reached in
# either run) and is reached only by an install that is already failing.
# A failure message counts only when the container wrote it in its current run: the container's before-start records the run's
# identity (the boot id and process 1's start time, read in the container) when it starts, and a message found while that
# record is missing or of another run is the answer of an earlier install and is not printed.
# While it waits it reads the installer's log in the container, and prints each dataset check that passed (a CHECK line of the
# latest install in the log, without the word CHECK) once, in order, before it reports ready, and before a failure message too.
# A SKIP line (a dataset check that did not run, such as the skipped figure comparison) is printed the same way, without its prefix.
#
# Superset. On its first run, when .env has no COMPOSE_PROFILES= line, it pins COMPOSE_PROFILES=bi (a line that is there, empty or
# not, is the caller's choice and is kept). While the profiles include bi it pins OCUDOCKET_BI_PORT once (8088, or the next free
# port up to 8187) and generates, once each and never again, SUPERSET_SECRET_KEY, SUPERSET_ADMIN_PASSWORD and
# OCUDOCKET_BI_PASSWORD: 32 bytes of /dev/urandom as 64 hex characters, written only to .env (mode 600) and never printed. It
# then starts the instance's service on its own (docker compose up -d iris) and Superset's after it (docker compose up -d
# superset), so that a Superset image that cannot be built or started never stops OcuDocket's install. After the container is
# healthy it waits up to 600 s for Superset to be healthy (the start period of Superset's health check in docker-compose.yml); Superset that could not be started, or is not healthy, ends the install
# with exit 1 after the OcuDocket lines. With no bi profile, nothing of Superset is pinned, started, waited for or printed, and
# the stack starts with docker compose up -d.
#
# Measured basis of the Superset wait. Locally (2026-12-17 UTC, Docker on an Apple Silicon Mac, the container uncapped, other IRIS containers
# running on the machine, the image present) Superset was healthy 26 s after its container started (docker inspect StartedAt to the
# health_status event). On the hosted rehearsal run 49778391326, the whole install.sh run took 158 s on x86_64 and 163 s on aarch64,
# Superset's wait included (inference: the rehearsal's .env holds no profile line, so install.sh pinned the bi profile on its first run).
# The wait is the start period of the health check, the time compose allows Superset to start before a failing check counts.
#
# Tableau. Only when .env has OCUDOCKET_TABLEAU=1, on any run: it pins OCUDOCKET_TABLEAU_PORT once (1972, or the next free port up
# to 2071), generates OCUDOCKET_TABLEAU_PASSWORD once, the password of the read-only SQL account ocudocket_tableau, written only to
# .env (mode 600) and never printed, and then pins COMPOSE_FILE=docker-compose.yml:bi/tableau/compose.yml (the override that
# publishes the instance's superserver port on 127.0.0.1 only; a COMPOSE_FILE line that does not name the override stops the
# install before anything is changed). The instance makes the account when it first installs, so the line belongs in .env before
# the first install; set later, the lines are pinned and the port is published, but the account is made only on a new volume.
# Without the line, nothing of Tableau is pinned, generated, published or printed.
#
# It runs in the shell that macOS ships (bash 3.2): no associative arrays, mapfile, ${v,,}, |&, &>>, timeout, sed -i or grep -P.
# Four overrides exist for the tests only (whole seconds; anything else means the default): OCUDOCKET_INSTALL_POLL, the
# seconds between two polls (5), OCUDOCKET_INSTALL_DOWN, the seconds a container may be down (60), OCUDOCKET_INSTALL_WAIT, the
# seconds to wait for a healthy container (4402), and OCUDOCKET_INSTALL_BI_WAIT, the seconds to wait for a healthy Superset (600).
if [ -z "${BASH_VERSION:-}" ]; then
  echo "install.sh needs bash. Run it as ./install.sh, or as bash install.sh." >&2
  exit 1
fi
set -u
# .env and this folder decide the port and the compose project, not values exported in the caller's shell.
unset OCUDOCKET_WEB_PORT COMPOSE_FILE COMPOSE_PROJECT_NAME COMPOSE_PROFILES OCUDOCKET_TABLEAU_PORT

# secs_of <name> <default>: the value of an override when it is whole seconds, else the default.
secs_of() {
  local value=${!1:-}
  case $value in
    '' | *[!0-9]*) value=$2 ;;
  esac
  if [ "${#value}" -gt 6 ]; then value=$2; fi
  printf '%s' "$((10#$value))"
}
poll=$(secs_of OCUDOCKET_INSTALL_POLL 5)
max_down=$(secs_of OCUDOCKET_INSTALL_DOWN 60)
max_wait=$(secs_of OCUDOCKET_INSTALL_WAIT 4402)
bi_wait=$(secs_of OCUDOCKET_INSTALL_BI_WAIT 600)

# Work from the script's own folder, so the compose file and .env are found from any directory.
case $0 in
  */*) here=${0%/*} ;;
  *) here=. ;;
esac
if [ -z "$here" ]; then here=/; fi
CDPATH='' cd -- "$here" || exit 1

# die <line>...: each argument is a line of the message, on standard error; exits 1.
die() {
  printf '%s\n' "$@" >&2
  exit 1
}

# fmt_time <seconds>: 45 s, or 2 min 5 s.
fmt_time() {
  if [ "$1" -ge 60 ]; then
    printf '%d min %d s' $((10#$1 / 60)) $((10#$1 % 60))
  else
    printf '%d s' "$1"
  fi
}

# env_value <name>: the last value of NAME=value in .env, without quotes; empty when there is none.
env_value() {
  local line value=""
  [ -f .env ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    case $line in
      "$1="*) value=${line#*=} ;;
    esac
  done < .env
  value=${value%$'\r'}
  value=${value#\"}
  value=${value%\"}
  value=${value#\'}
  value=${value%\'}
  printf '%s' "$value"
}

# port_taken <port>: succeeds when something listens on that port on this machine.
port_taken() {
  (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null
}

# read_service <service>: sets state and health to that service's container state and health ("" when there is no container).
read_service() {
  local line
  state=""
  health=""
  line=$(docker compose ps --all --format '{{.State}} {{.Health}}' "$1" 2>/dev/null </dev/null) || line=""
  read -r state health <<EOF
$line
EOF
}

# read_failure: sets failure to the installer's failure message of the container's current run, or to "" when there is none. One
# command in the container prints a first line "<recorded> <current>", then the file's text. <recorded> is the identity that the
# container's before-start wrote to `started` when it ran in this run, and <current> is the identity of the container's current
# run read now: the kernel's boot id and process 1's start time in clock ticks, as "<boot id>:<ticks>" (no clock is compared).
# A "-" is an identity that is not there or cannot be read. The message counts when the two are equal; with no record (the
# before-start of this run has not run yet, so the file is an earlier run's) or another run's record it does not. When the
# current identity cannot be read, or the record has an empty part, the message counts, so that a real failure is never hidden.
marker_command='f=/durable/ocudocket/failed
[ -s "$f" ] || exit 0
r=$(head -n 1 /durable/ocudocket/started 2>/dev/null | tr -d " \r")
b=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null | tr -cd "0-9a-fA-F-")
t=$(cat /proc/1/stat 2>/dev/null | sed "s/^.*) //" | cut -d" " -f20)
case $t in "" | *[!0-9]*) t= ;; esac
c=-
[ -n "$b" ] && [ -n "$t" ] && c=$b:$t
[ -n "$r" ] || r=-
echo "$r $c"
cat "$f"'
read_failure() {
  local out first recorded current
  failure=""
  out=$(docker compose exec -T iris sh -c "$marker_command" 2>/dev/null </dev/null) || return 0
  [ -n "$out" ] || return 0
  first=${out%%$'\n'*}
  case $out in
    *$'\n'*) failure=${out#*$'\n'} ;;
  esac
  read -r recorded current <<EOF
$first
EOF
  case $current in
    '' | -) return 0 ;;
  esac
  case $recorded in
    -) failure="" ;;
    :* | *:) ;;
    "$current") ;;
    *) failure="" ;;
  esac
}

# show_checks: prints each CHECK line of the latest install session in the container's log that is not printed yet, without its
# prefix. A line of an earlier session (before the latest "install begins") is never printed.
shown=0
show_checks() {
  local text count
  text=$(docker compose exec -T iris cat /durable/ocudocket/log 2>/dev/null </dev/null | tr -d '\r' \
    | sed 's/^SKIP /CHECK /' \
    | awk '/install begins/ { out = "" } /^CHECK / { out = out $0 "\n" } END { printf "%s", out }') || text=""
  [ -n "$text" ] || return 0
  count=$(printf '%s\n' "$text" | wc -l | tr -d ' ')
  if [ "$count" -gt "$shown" ]; then
    printf '%s\n' "$text" | tail -n +$((shown + 1)) | sed 's/^CHECK //'
    shown=$count
  fi
}

echo "OcuDocket install"

# --- the checks: nothing is written or started until all of them pass ---

if ! command -v docker >/dev/null 2>&1; then
  die "Docker is not installed (the docker command was not found): install Docker, then run ./install.sh again. Nothing was changed."
fi
if ! docker version --format '{{.Server.Version}}' >/dev/null 2>&1 </dev/null; then
  die "Docker is installed but not running, or this user cannot reach it: start Docker, then run ./install.sh again. Nothing was changed."
fi
if ! docker compose version >/dev/null 2>&1 </dev/null; then
  die "Docker Compose is missing (the docker compose command does not work): install the Compose plugin, then run ./install.sh again. Nothing was changed."
fi
if [ ! -f docker-compose.yml ]; then
  die "docker-compose.yml is not in this folder. Run ./install.sh from the OcuDocket folder." \
    "Nothing was changed."
fi
if [ ! -f web/dist/index.html ]; then
  die "This folder has no built screen (web/dist/index.html is missing): it is a source checkout, not a release tree." \
    "Run ./install.sh in a release tree. To make one from this checkout (it needs git, Node.js 26, npm and python3), run" \
    "  bash ci/release-tree.sh <a new folder>" \
    "and run ./install.sh in that folder. Nothing was changed."
fi
default_port=$(sed -n 's/.*\${OCUDOCKET_WEB_PORT:-\([0-9][0-9]*\)}.*/\1/p' docker-compose.yml | head -n 1)
if [ -z "$default_port" ]; then
  die "docker-compose.yml names no default web port." \
    "Nothing was changed."
fi
default_port=$((10#$default_port))

# env_append <name> <value>: one more line NAME=value at the end of .env, which is made, with mode 600, when it is not there.
env_append() {
  if [ ! -f .env ]; then
    (umask 077 && : > .env) || die "The file .env could not be written." "Nothing else was changed."
  fi
  if [ -s .env ] && [ -n "$(tail -c 1 .env)" ]; then
    printf '\n' >> .env || die "The file .env could not be written." "Nothing else was changed."
  fi
  printf '%s=%s\n' "$1" "$2" >> .env || die "The file .env could not be written." "Nothing else was changed."
}

# pin_port <name> <default> <ceiling> <label>: pins NAME in .env once, as the default port or the next free one up to the ceiling,
# and says so; a port already there is kept.
pin_port() {
  local value candidate
  value=$(env_value "$1")
  case $value in
    '' | *[!0-9]*)
      value=""
      candidate=$2
      while [ "$candidate" -le "$3" ]; do
        if [ "$candidate" != "${port:-}" ] && ! port_taken "$candidate"; then
          value=$candidate
          break
        fi
        candidate=$((candidate + 1))
      done
      if [ -z "$value" ]; then
        die "No host port from $2 to $3 is free." \
          "Free one of them, or set $1 in .env to a free port, then run ./install.sh again." \
          "Nothing was changed."
      fi
      env_append "$1" "$value"
      echo "$4 port $value is pinned in .env."
      ;;
    *)
      echo "$4 port $value is already pinned in .env."
      ;;
  esac
  pinned=$value
}

# new_secret: 32 bytes of /dev/urandom as 64 hex characters on standard output.
new_secret() {
  local value
  value=$(od -An -N32 -tx1 /dev/urandom 2>/dev/null | tr -d ' \n')
  case $value in
    *[!0-9a-f]* | '') value="" ;;
  esac
  [ "${#value}" -eq 64 ] || return 1
  printf '%s' "$value"
}

# --- Tableau's override must be named by a COMPOSE_FILE line that is already there: checked before anything is pinned ---

tableau_override=bi/tableau/compose.yml
tableau_files="docker-compose.yml:$tableau_override"
if [ "$(env_value OCUDOCKET_TABLEAU)" = 1 ] && [ -n "$(env_value COMPOSE_FILE)" ]; then
  case ":$(env_value COMPOSE_FILE):" in
    *":$tableau_override:"*) ;;
    *)
      die "OCUDOCKET_TABLEAU=1 is set, but .env has a COMPOSE_FILE line that does not name $tableau_override." \
        "Put $tableau_files in that line, or remove the line, then run ./install.sh again." \
        "Nothing was changed."
      ;;
  esac
fi

# --- the port: pinned in .env once, never picked again ---

port=""
pin_port OCUDOCKET_WEB_PORT "$default_port" $((default_port + 99)) Host
port=$pinned
account=$(env_value OCUDOCKET_USER)
if [ -z "$account" ]; then account=sam; fi

# --- Superset: the profile on a first run, its port and its secrets, pinned in .env once ---

if ! grep -q '^COMPOSE_PROFILES=' .env 2>/dev/null; then
  env_append COMPOSE_PROFILES bi
  echo "Superset is turned on: COMPOSE_PROFILES=bi is pinned in .env."
fi
bi=0
case ",$(env_value COMPOSE_PROFILES)," in
  *,bi,* | *,'*',*) bi=1 ;;
esac
bi_port=""
if [ "$bi" -eq 1 ]; then
  default_bi_port=$(sed -n 's/.*\${OCUDOCKET_BI_PORT:-\([0-9][0-9]*\)}.*/\1/p' docker-compose.yml | head -n 1)
  if [ -z "$default_bi_port" ]; then
    die "docker-compose.yml names no default Superset port." \
      "Nothing was changed."
  fi
  default_bi_port=$((10#$default_bi_port))
  chmod 600 .env || die "The file .env could not be set to mode 600." "Nothing else was changed."
  pin_port OCUDOCKET_BI_PORT "$default_bi_port" $((default_bi_port + 99)) Superset
  bi_port=$pinned
  for secret in SUPERSET_SECRET_KEY SUPERSET_ADMIN_PASSWORD OCUDOCKET_BI_PASSWORD; do
    if [ -z "$(env_value "$secret")" ]; then
      value=$(new_secret) || die "A secret could not be generated from /dev/urandom." "Nothing else was changed."
      env_append "$secret" "$value"
      value=""
      echo "$secret is generated into .env."
    fi
  done
fi

# --- Tableau: only with OCUDOCKET_TABLEAU=1 in .env: the port override, its port and the reader's password, pinned in .env once ---

tableau=0
tableau_port=""
if [ "$(env_value OCUDOCKET_TABLEAU)" = 1 ]; then
  tableau=1
  tableau_pinned=$(env_value COMPOSE_FILE)
  default_tableau_port=$(sed -n 's/.*\${OCUDOCKET_TABLEAU_PORT:-\([0-9][0-9]*\)}.*/\1/p' "$tableau_override" 2>/dev/null | head -n 1)
  if [ -z "$default_tableau_port" ]; then
    die "$tableau_override names no default Tableau port." \
      "Nothing else was changed."
  fi
  default_tableau_port=$((10#$default_tableau_port))
  chmod 600 .env || die "The file .env could not be set to mode 600." "Nothing else was changed."
  pin_port OCUDOCKET_TABLEAU_PORT "$default_tableau_port" $((default_tableau_port + 99)) Tableau
  tableau_port=$pinned
  if [ -z "$(env_value OCUDOCKET_TABLEAU_PASSWORD)" ]; then
    value=$(new_secret) || die "A secret could not be generated from /dev/urandom." "Nothing else was changed."
    env_append OCUDOCKET_TABLEAU_PASSWORD "$value"
    value=""
    echo "OCUDOCKET_TABLEAU_PASSWORD is generated into .env."
  fi
  # Last, so that a port or a password that cannot be pinned leaves the override unselected.
  if [ -z "$tableau_pinned" ]; then
    env_append COMPOSE_FILE "$tableau_files"
    echo "Tableau is turned on: COMPOSE_FILE=$tableau_files is pinned in .env."
  fi
fi

# --- start, then wait for healthy ---

echo "Starting OcuDocket with docker compose up -d. The first start takes a few minutes and restarts the container once."
begun=$SECONDS
# With Superset, the instance's service starts on its own first, so that a Superset image that cannot be built or started never
# stops OcuDocket's install; whether Superset started is told after the OcuDocket lines.
up_ok=0
if [ "$bi" -eq 1 ]; then
  docker compose up -d iris </dev/null && up_ok=1
else
  docker compose up -d </dev/null && up_ok=1
fi
if [ "$up_ok" -eq 0 ]; then
  die "Docker Compose could not start OcuDocket." \
    "The messages above say why. To read the container's log, run:  docker compose logs iris"
fi
bi_up=1
if [ "$bi" -eq 1 ]; then
  docker compose up -d superset </dev/null || bi_up=0
fi
started=$SECONDS

down_since=""
while :; do
  read_service iris
  elapsed=$((SECONDS - started))
  if [ "$state" = running ] && [ "$health" = healthy ]; then
    show_checks
    break
  fi
  if [ "$state" = running ]; then
    down_since=""
    read_failure
    show_checks
    if [ -n "$failure" ]; then
      die "$failure" \
        "Fix the cause (for example in .env), then run ./install.sh again. If .env did not change, run  docker compose restart iris  first." \
        "To read the container's log, run:  docker compose logs iris"
    fi
  else
    if [ -z "$down_since" ]; then down_since=$SECONDS; fi
    if [ $((SECONDS - down_since)) -ge "$max_down" ]; then
      die "OcuDocket's container has not been running for $(fmt_time $((SECONDS - down_since))) (state: ${state:-no container})." \
        "To read what happened, run:  docker compose logs iris"
    fi
  fi
  if [ "$elapsed" -ge "$max_wait" ]; then
    die "OcuDocket was not healthy after $(fmt_time "$elapsed"), the longest this script waits." \
      "To read what is happening, run:  docker compose logs iris"
  fi
  echo "Waiting, $(fmt_time "$elapsed") so far: container ${state:-missing}${health:+, health $health}"
  sleep "$poll"
done

echo
echo "OcuDocket is ready after $(fmt_time $((SECONDS - begun)))."
echo
echo "  Open:  http://localhost:$port/ocudocket/"
if [ "$(env_value OCUDOCKET_DEMO)" = 1 ]; then
  echo "  Sign in:  Enter the demo"
else
  echo "  User:  $account"
  echo
  echo "The password is in the README, unless OCUDOCKET_PASSWORD is set in .env."
fi

# --- Tableau: where it connects, after the OcuDocket lines ---

if [ "$tableau" -eq 1 ]; then
  echo
  echo "  Tableau:  jdbc:IRIS://127.0.0.1:$tableau_port/SC"
  echo "  Tableau account:  ocudocket_tableau (its password is OCUDOCKET_TABLEAU_PASSWORD in .env)"
fi

# --- Superset: waits for it after the OcuDocket lines, so that a Superset that fails never hides the instance's address ---

if [ "$bi" -eq 1 ]; then
  if [ "$bi_up" -eq 0 ]; then
    die "Docker Compose could not build or start Superset." \
      "To read why, run:  docker compose up -d superset"
  fi
  bi_started=$SECONDS
  down_since=""
  while :; do
    read_service superset
    bi_elapsed=$((SECONDS - bi_started))
    if [ "$state" = running ] && [ "$health" = healthy ]; then break; fi
    if [ "$state" = running ]; then
      down_since=""
    else
      if [ -z "$down_since" ]; then down_since=$SECONDS; fi
      if [ $((SECONDS - down_since)) -ge "$max_down" ]; then
        die "Superset's container has not been running for $(fmt_time $((SECONDS - down_since))) (state: ${state:-no container})." \
          "To read what happened, run:  docker compose logs superset"
      fi
    fi
    if [ "$bi_elapsed" -ge "$bi_wait" ]; then
      die "Superset was not healthy after $(fmt_time "$bi_elapsed"), the longest this script waits for it." \
        "To read what is happening, run:  docker compose logs superset"
    fi
    echo "Waiting, $(fmt_time "$bi_elapsed") so far: Superset container ${state:-missing}${health:+, health $health}"
    sleep "$poll"
  done
  echo
  echo "  Superset:  http://localhost:$bi_port/"
  echo "  Superset user:  admin (its password is SUPERSET_ADMIN_PASSWORD in .env)"
fi
exit 0
