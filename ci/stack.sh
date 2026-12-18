#!/usr/bin/env bash
# One OcuDocket stack per lane: the way a lane or a test starts, restores, reloads, reads and removes a throwaway stack.
#
#   ci/stack.sh up|reload [--name N] [--ref R | --from DIR]
#   ci/stack.sh up [--bare | --bi] [--env NAME=VALUE ...] [--name N] [--ref R | --from DIR]
#   ci/stack.sh restore|info [--name N]
#   ci/stack.sh down|session [--name N | --dir DIR]     (session: <namespace> argument, lines on stdin, prints the output)
#   ci/stack.sh cut [--name N | --dir DIR]
#   ci/stack.sh disk [--name N | --dir DIR]
#   ci/stack.sh prune
#   ci/stack.sh ls
#
# A stack is a folder holding an assembled release tree, and the compose project named after the folder: ocd-<lane>[-<name>]
# under $OCD_STACK_ROOT (default ${TMPDIR:-/tmp}/ocd-stacks). The lane is $OCD_STACK_LANE, else the name of the git worktree this
# script is in, else the name of the folder that holds the script, lowercase with [a-z0-9-] only.
#   up       assembles the source (by default the working tree, uncommitted and untracked-not-ignored files included; --ref takes
#            a tree-ish; --from copies an already assembled tree), waits for a free place (OCD_STACK_CAP, default 4, counts every
#            ocd-* compose project on the machine in any state, for up to OCD_STACK_WAIT seconds, default 300), picks a free port in
#            24000-24999 and pins it in .env, creates the containers, backs off when a race left more projects than the cap, and runs
#            ./install.sh in the stack's folder. A failed install is run once more on a new volume and a new port. A second up on a
#            healthy stack installs nothing. It prints project=, dir=, port= and url= (the API's base address), bi_url= when the
#            stack has a BI port (Superset's address), then attempt=<n>: the number of ./install.sh runs this up made (1 or 2; 0
#            when it installed nothing). An install that passes only on its second attempt prints attempt=2 and, on stderr, under a
#            line that names the project, the first attempt's evidence, taken before its project is removed (down -v destroys the
#            container's log): "install.sh exited <rc> after <s> s", the install's tail, the container's state and health, the
#            container's last 20 log lines and, when the container runs, the last 20 lines of /durable/ocudocket/log and the LOAD
#            DATA errors (the count of failed statements, oldest first: all up to 10, otherwise the first 5 and the last 5); in the
#            whole block, every line with "password" in it is dropped. When OCD_STACK_NOTES names a file, each block printed is also appended to it (an attempt-2
#            pass, or a failure twice, with both attempts' blocks), so a caller that sends up's output elsewhere can print it; the
#            caller decides whether that is a failure (ci/tier.sh and ci/install-tier.sh fail on a non-empty notes file; ci/tier.sh's
#            own stack and the tier 3 scripts that start a stack of their own fail on attempt=2).
#            info and reload print the lines before attempt= (four, or five with bi_url=).
#   up --bi  a stack that also runs Superset (the compose profile bi, which the stack's .env turns on with COMPOSE_PROFILES=bi) on a
#            second port from 24000-24999, pinned as OCUDOCKET_BI_PORT. Without --bi the stack's .env holds COMPOSE_PROFILES= and no
#            Superset runs. ./install.sh, which up runs, generates Superset's secrets into the stack's .env; this script never
#            writes one. The stack's own .env holds the port line first, then the profile line, the BI port line with --bi, then the
#            --env lines; the retry after a failed install writes its new BI port line right after the new port line.
#   up --env NAME=VALUE  one more line of the stack's .env, after the port and profile lines (repeatable; NAME is OCUDOCKET_ and capital letters or
#            underscores, and is not OCUDOCKET_WEB_PORT or OCUDOCKET_BI_PORT; anything else is a usage error). reload keeps them with the rest of .env. A
#            stack that already exists keeps the .env it has, and the retry after a failed install keeps its lines with the new port
#            (and the new BI port).
#   up weather source  a new stack's .env gets OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid (RFC 6761: never resolves) after
#            the --env lines, unless one of them gives the variable (./install.sh may append its own lines after it). A bare stack's
#            .env has no such line: ci/bare-compose.yml pins its container, and an --env weather line of a bare stack stays in .env
#            only. --env OCUDOCKET_WEATHER_SOURCE is accepted only with an empty value or an http or https address, with no backslash or
#            space in it, whose host is localhost, 127.0.0.1 or ends in .invalid; any other address (the real weather service included)
#            is a usage error, exit 2, before anything is assembled or started. The retry after a failed install keeps the line, and
#            reload, or up on a stack that is not healthy, adds the pin line to a kept .env that names no weather source.
#   up --bare  a bare stack: the required image with nothing installed (ci/bare-compose.yml: no build, no install, no volume), the
#            tree visible read-only inside it at /tmp/ocudocket, the web port published on 127.0.0.1 and pinned in .env. It assembles
#            the tree, takes a place under the same cap and a port as up, and waits (for up to OCD_STACK_WAIT seconds) until an IRIS
#            session in SC answers and the web port answers. It prints the same four lines and attempt=0. The stack's folder holds the file
#            .bare; session and down work on it, restore and reload refuse it with a plain line and exit 1. It is for the tests
#            that run the package manager's own install on an instance (the install tier's --ipm cases).
#   reload   puts changed source into a captured stack: it assembles the source again (keeping .env), builds the image, writes the
#            flag `reload`, recreates the container (before-start puts the saved copy back, after-start installs the new package
#            and asks for a new capture) and waits with ./install.sh. It is the one way new code reaches a captured instance.
#   restore  runs ./reset.sh in the stack's folder.
#   down     removes the compose project, its volume and its built image. It removes the folder only for --name.
#   session  runs the lines on stdin in an IRIS session of the given namespace inside the stack's container.
#   cut      cuts the stack's outbound network, for a test of an install with no network: it deletes the default route of the
#            iris container's network namespace, with a one-off container of the stack's own image that shares that namespace
#            (ip route del default, with the one capability NET_ADMIN), so that nothing on a public address is reached from inside. It then proves the cut: a connect from inside the container to a public address must fail at once with
#            "Network is unreachable", and the web port on the host must still answer. It prints cut=1, or says what failed and
#            exits 1. It refuses a stack that does not exist or whose iris service does not run. The cut lasts until the container
#            restarts or is recreated (a restart, reload, or a new up gives it a new network namespace); down needs nothing extra.
#   disk     prints one line, on stdout, with the use of the disks and the memory, whatever the stack's state, and exits 0:
#            "docker <use>% used, <MB> MB free; tmp <use>% used, <MB> MB free; memory <MB> MB available; images <x>, containers
#            <y>, volumes <z>, build cache <w>". The docker disk is /durable in the stack's running iris container (df -Pk), the
#            memory is MemAvailable of its /proc/meminfo, tmp is the host's ${TMPDIR:-/tmp} (df -Pk), and the four sizes are those of
#            docker system df. A part that cannot be read is "?" (a stack that does not run has no docker or memory part).
#   prune    on a GitHub-hosted runner (GITHUB_ACTIONS=true and RUNNER_ENVIRONMENT=github-hosted), where the daemon holds this
#            run's objects alone, removes the dangling images and the build cache (docker image prune -f and docker builder prune
#            -f, never -a, so no pulled image goes) and prints prune=done, or prune=failed when a prune command fails. Anywhere else
#            (a self-hosted runner and a dev machine included) it touches nothing and prints prune=skipped. It exits 0.
#   OCD_STACK_STARTED  when it names a file, up appends to it one line "<project> <dir>" for each stack it creates (once, after the
#            project is created, however many attempts the install takes), and none for a stack that exists already. A caller that
#            runs scripts which start stacks of their own (ci/tier.sh) reads it to remove what a script left behind.
# It holds no install or restore logic: everything is done by ./install.sh and ./reset.sh of the stack's own folder.
# It runs in the shell that macOS ships (bash 3.2). Test-only overrides: OCD_STACK_POLL, the seconds between two looks at the
# cap (5, plus up to as many again at random), and OCD_STACK_PORT_START, the offset in 24000-24999 where the search for a free
# port begins (random).
if [ -z "${BASH_VERSION:-}" ]; then
  echo "stack.sh needs bash. Run it as ci/stack.sh, or as bash ci/stack.sh." >&2
  exit 1
fi
set -u
# The stack's .env decides the port, the project and the profiles, not values exported in the caller's shell.
unset OCUDOCKET_WEB_PORT COMPOSE_FILE COMPOSE_PROJECT_NAME COMPOSE_PROFILES

usage() {
  cat >&2 <<'EOF'
usage: ci/stack.sh up|reload [--name N] [--ref R | --from DIR]
       ci/stack.sh up [--bare | --bi] [--env NAME=VALUE ...] [--name N] [--ref R | --from DIR]
       ci/stack.sh restore|info [--name N]
       ci/stack.sh down|session [--name N | --dir DIR]      (session: <namespace> argument, lines on stdin)
       ci/stack.sh cut [--name N | --dir DIR]
       ci/stack.sh disk [--name N | --dir DIR]
       ci/stack.sh prune
       ci/stack.sh ls
EOF
  exit 2
}

# weather_allowed <value>: whether a stack may take the value as OCUDOCKET_WEATHER_SOURCE: empty (no fetch), or an http or https
# address with no backslash or space in it (a client may end the host at a backslash) whose host is localhost, 127.0.0.1 or ends
# in .invalid. No stack of this script reaches the real weather service.
weather_allowed() {
  local value host
  [ -n "$1" ] || return 0
  case $1 in *\\* | *[[:space:]]*) return 1 ;; esac
  value=$(printf '%s' "$1" | tr 'A-Z' 'a-z')
  case $value in
    http://* | https://*) ;;
    *) return 1 ;;
  esac
  host=${value#*://}
  host=${host%%[/?#]*}
  host=${host##*@}
  host=${host%%:*}
  case $host in
    127.0.0.1 | localhost | ?*.invalid) return 0 ;;
  esac
  return 1
}

weather_refused() {
  printf '%s\n' "OCUDOCKET_WEATHER_SOURCE for a stack must be empty (no fetch), or an http or https address whose host is localhost, 127.0.0.1 or ends in .invalid: no stack reaches the real weather service." >&2
  exit 2
}

die() {
  printf '%s\n' "$@" >&2
  exit 1
}

secs_of() {
  local value=${!1:-}
  case $value in
    '' | *[!0-9]*) value=$2 ;;
  esac
  if [ "${#value}" -gt 6 ]; then value=$2; fi
  printf '%s' "$((10#$value))"
}

here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/.." && pwd)
cap=$(secs_of OCD_STACK_CAP 4)
wait_max=$(secs_of OCD_STACK_WAIT 300)
poll=$(secs_of OCD_STACK_POLL 5)
stack_root=${OCD_STACK_ROOT:-${TMPDIR:-/tmp}/ocd-stacks}
stack_root=${stack_root%/}

# --- the command line ---

[ $# -ge 1 ] || usage
cmd=$1
shift
name=""
dir_arg=""
ref=""
from=""
bare=0
bi=0
extra_env=""
weather_pin="https://weather-source.invalid"
namespace=""
while [ $# -gt 0 ]; do
  case $1 in
    --name) [ $# -ge 2 ] && [ -n "$2" ] || usage; name=$2; shift 2 ;;
    --dir) [ $# -ge 2 ] && [ -n "$2" ] || usage; dir_arg=$2; shift 2 ;;
    --ref) [ $# -ge 2 ] && [ -n "$2" ] || usage; ref=$2; shift 2 ;;
    --from) [ $# -ge 2 ] && [ -n "$2" ] || usage; from=$2; shift 2 ;;
    --bare) bare=1; shift ;;
    --bi) bi=1; shift ;;
    --env)
      [ $# -ge 2 ] || usage
      printf '%s' "$2" | grep -Eq '^OCUDOCKET_[A-Z_]+=' || usage
      case $2 in OCUDOCKET_WEB_PORT=* | OCUDOCKET_BI_PORT=*) usage ;; esac
      case $2 in OCUDOCKET_WEATHER_SOURCE=*) weather_allowed "${2#OCUDOCKET_WEATHER_SOURCE=}" || weather_refused ;; esac
      case $2 in *"
"*) usage ;; esac
      extra_env="$extra_env$2
"
      shift 2
      ;;
    -*) usage ;;
    *)
      [ "$cmd" = session ] && [ -z "$namespace" ] || usage
      namespace=$1
      shift
      ;;
  esac
done
[ "$bare" -eq 0 ] || [ "$cmd" = up ] || usage
[ "$bi" -eq 0 ] || { [ "$cmd" = up ] && [ "$bare" -eq 0 ]; } || usage
[ -z "$extra_env" ] || [ "$cmd" = up ] || usage
case $cmd in
  up | reload) [ -z "$dir_arg" ] && { [ -z "$ref" ] || [ -z "$from" ]; } || usage ;;
  restore | info) [ -z "$dir_arg" ] && [ -z "$ref" ] && [ -z "$from" ] || usage ;;
  down | session | cut | disk) [ -z "$ref" ] && [ -z "$from" ] && { [ -z "$name" ] || [ -z "$dir_arg" ]; } || usage ;;
  ls | prune) [ -z "$name" ] && [ -z "$dir_arg" ] && [ -z "$ref" ] && [ -z "$from" ] || usage ;;
  *) usage ;;
esac
if [ "$cmd" = session ] && [ -z "$namespace" ]; then usage; fi
if [ -n "$name" ]; then
  name=$(printf '%s' "$name" | tr 'A-Z' 'a-z')
  case $name in
    '' | -* | *[!a-z0-9-]*) usage ;;
  esac
fi

# slug <text>: lowercase, with [a-z0-9-] only.
slug() { printf '%s' "$1" | tr 'A-Z' 'a-z' | tr -c 'a-z0-9-' '-' | sed 's/^-*//; s/-*$//'; }

lane=${OCD_STACK_LANE:-}
if [ -z "$lane" ]; then
  top=$(git -C "$root" rev-parse --show-toplevel 2>/dev/null) || top=""
  lane=$(basename "${top:-$root}")
fi
lane=$(slug "$lane")
[ -n "$lane" ] || lane=lane
project=ocd-$lane
if [ -n "$name" ]; then project=$project-$name; fi
dir=$stack_root/$project
if [ -n "$dir_arg" ]; then
  dir=$(cd "$dir_arg" 2>/dev/null && pwd) || die "ci/stack.sh: no such folder: $dir_arg"
  project=$(basename "$dir")
fi

# --- helpers ---

# port_taken <port>: succeeds when something listens on that port on this machine.
port_taken() { (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null; }

need_docker() {
  if ! command -v docker >/dev/null 2>&1 || ! docker compose version >/dev/null 2>&1 </dev/null; then
    die "Docker or Docker Compose is not available. Start Docker, then run ci/stack.sh again."
  fi
}

# is_bare <dir>: succeeds when that folder holds a bare stack.
is_bare() { [ -f "$1/.bare" ]; }

# compose_env <dir> <args...>: docker compose in that folder, with the caller's input. A bare stack uses its own compose file, its
# own project name and its own .env, whatever the copied tree holds.
compose_env() {
  local d=$1
  shift
  if is_bare "$d"; then
    (cd "$d" && COMPOSE_FILE=ci/bare-compose.yml COMPOSE_PROJECT_NAME=$(basename "$d") COMPOSE_ENV_FILES=$d/.env docker compose "$@")
  else
    (cd "$d" && docker compose "$@")
  fi
}

# compose_in <dir> <args...>: docker compose in that folder, with no input.
compose_in() { compose_env "$@" </dev/null; }

# remove_project <dir> [--rmi]: removes that folder's compose project and its volume (and its built image with --rmi).
remove_project() {
  [ -f "$1/docker-compose.yml" ] || return 0
  if [ "${2:-}" = --rmi ]; then
    compose_in "$1" down -v --rmi local >/dev/null 2>&1
  else
    compose_in "$1" down -v >/dev/null 2>&1
  fi
  return 0
}

# projects: the names of the ocd-* compose projects on this machine, in any state.
projects() { docker compose ls --all -q 2>/dev/null </dev/null | grep '^ocd-' | sort -u; }

# rank_of <project>: its place among the ocd-* projects by the creation time of its oldest container, then by name (1 is the
# oldest); 0 when it has no container.
rank_of() {
  local ids
  ids=$(docker ps -a -q 2>/dev/null </dev/null)
  if [ -z "$ids" ]; then
    echo 0
    return 0
  fi
  # shellcheck disable=SC2086
  docker inspect --format '{{.Created}} {{index .Config.Labels "com.docker.compose.project"}}' $ids 2>/dev/null </dev/null \
    | awk '$2 ~ /^ocd-/' | LC_ALL=C sort | awk '!seen[$2]++' | awk -v p="$1" '$2 == p { print NR; found = 1 } END { if (!found) print 0 }'
}

# write_env <dir> <port> [<bi port>]: the stack's .env, the port line first, then COMPOSE_PROFILES= (Superset off) or, with a BI
# port, COMPOSE_PROFILES=bi and the BI port line, then the lines given with --env, and last the weather pin (weather_pin) unless
# an --env line names OCUDOCKET_WEATHER_SOURCE. A bare stack's file has no profile line and no pin line: ci/bare-compose.yml pins
# the container (an --env weather line of a bare stack is kept in .env only).
write_env() {
  {
    printf 'OCUDOCKET_WEB_PORT=%s\n' "$2"
    if [ "$bare" -eq 1 ]; then
      :
    elif [ -n "${3:-}" ]; then
      printf 'COMPOSE_PROFILES=bi\nOCUDOCKET_BI_PORT=%s\n' "$3"
    else
      printf 'COMPOSE_PROFILES=\n'
    fi
    printf '%s' "$extra_env"
    if [ "$bare" -eq 0 ] && ! printf '%s' "$extra_env" | grep -q '^OCUDOCKET_WEATHER_SOURCE='; then
      printf 'OCUDOCKET_WEATHER_SOURCE=%s\n' "$weather_pin"
    fi
  } > "$1/.env"
}

# pin_weather_env <dir>: adds the weather pin line to the .env of a stack that is installed again in place (reload, or up on a stack
# that is not healthy) when that .env names no OCUDOCKET_WEATHER_SOURCE, as a stack started before the pin existed does; a line
# that is there is kept.
pin_weather_env() {
  grep -q '^OCUDOCKET_WEATHER_SOURCE=' "$1/.env" 2>/dev/null && return 0
  {
    if [ -s "$1/.env" ] && [ -n "$(tail -c 1 "$1/.env")" ]; then printf '\n'; fi
    echo "OCUDOCKET_WEATHER_SOURCE=$weather_pin"
  } >> "$1/.env"
}

# repin_port <dir> <port> [<bi port>]: the stack's .env with a new port line first (and a new BI port line after it, when a BI port
# is given) and every other line it holds kept. The new file is private to the owner: install.sh may have put secrets in it.
repin_port() {
  (
    umask 077
    {
      printf 'OCUDOCKET_WEB_PORT=%s\n' "$2"
      if [ -n "${3:-}" ]; then printf 'OCUDOCKET_BI_PORT=%s\n' "$3"; fi
      grep -v -e '^OCUDOCKET_WEB_PORT=' -e '^OCUDOCKET_BI_PORT=' "$1/.env" 2>/dev/null || :
    } > "$1/.env.new"
  ) && mv "$1/.env.new" "$1/.env"
}

# env_port <dir>: the port pinned in <dir>/.env.
env_port() { sed -n 's/^OCUDOCKET_WEB_PORT=//p' "$1/.env" 2>/dev/null | tail -n 1 | tr -d '\r"'"'"; }

# env_bi_port <dir>: the BI port pinned in <dir>/.env, empty when there is none.
env_bi_port() { sed -n 's/^OCUDOCKET_BI_PORT=//p' "$1/.env" 2>/dev/null | tail -n 1 | tr -d '\r"'"'"; }

# print_info <dir> <project>
print_info() {
  local p b
  p=$(env_port "$1")
  b=$(env_bi_port "$1")
  printf 'project=%s\ndir=%s\nport=%s\nurl=http://127.0.0.1:%s/ocudocket/api\n' "$2" "$1" "$p" "$p"
  if [ -n "$b" ]; then printf 'bi_url=http://127.0.0.1:%s/\n' "$b"; fi
}

# read_service <dir>: sets state and health of the stack's iris service.
read_service() {
  local line
  state=""
  health=""
  line=$(compose_in "$1" ps --all --format '{{.State}} {{.Health}}' iris 2>/dev/null) || line=""
  read -r state health <<EOF2
$line
EOF2
}

# pick_port <exclude-port>: a free port in 24000-24999 that no other stack's .env holds, as its web port or its BI port, from a
# random start.
pick_port() {
  local start i p used
  used=" $(cat "$stack_root"/*/.env 2>/dev/null | sed -n -e 's/^OCUDOCKET_WEB_PORT=//p' -e 's/^OCUDOCKET_BI_PORT=//p' | tr -d '\r' | tr '\n' ' ') "
  start=$(( ${OCD_STACK_PORT_START:-$RANDOM} % 1000))
  i=0
  while [ "$i" -lt 1000 ]; do
    p=$((24000 + (start + i) % 1000))
    case $used in
      *" $p "*) ;;
      *)
        if [ "$p" != "${1:-}" ] && ! port_taken "$p"; then
          printf '%s' "$p"
          return 0
        fi
        ;;
    esac
    i=$((i + 1))
  done
  return 1
}

# assemble <dir>: the source as a release tree in that empty folder.
assemble() {
  local out=$1 idx tree
  if [ -n "$from" ]; then
    [ -f "$from/docker-compose.yml" ] || die "ci/stack.sh: $from holds no assembled tree (no docker-compose.yml)."
    mkdir -p "$out" && cp -R "$from/." "$out/" || die "ci/stack.sh: the tree could not be copied."
    return 0
  fi
  if [ -n "$ref" ]; then
    bash "$root/ci/release-tree.sh" "$out" --ref "$ref" >/dev/null || die "ci/stack.sh: the release tree could not be assembled from $ref."
    return 0
  fi
  idx=$(mktemp -u "${TMPDIR:-/tmp}/ocd-stack-index.XXXXXX")
  tree=$(cd "$root" && GIT_INDEX_FILE=$idx sh -c 'git read-tree HEAD && git add -A && git write-tree') || tree=""
  rm -f "$idx"
  [ -n "$tree" ] || die "ci/stack.sh: the working tree could not be read."
  bash "$root/ci/release-tree.sh" "$out" --ref "$tree" >/dev/null || die "ci/stack.sh: the release tree could not be assembled from the working tree."
}

# wait_for_place <deadline>: returns when fewer than the cap of ocd-* projects exist; exits 1 at the deadline.
wait_for_place() {
  local n names
  while :; do
    n=$(projects | wc -l | tr -d ' ')
    if [ "$n" -lt "$cap" ]; then return 0; fi
    if [ "$SECONDS" -ge "$1" ]; then
      names=$(projects | tr '\n' ' ')
      die "There is no place for a new stack: $n ocd-* compose projects exist and the cap is $cap (${names% }). Nothing was started. Remove one with ci/stack.sh down, or raise OCD_STACK_CAP."
    fi
    sleep $((poll + RANDOM % (poll + 1)))
  done
}

# tail_of <file>: the last lines of an install's output, without its progress lines.
tail_of() { grep -v '^Waiting, ' "$1" | tail -n 8; }

# load_errors_lines: the lines of one IRIS session in SC (constant SQL) that write `RES <file> sqlcode=<n> errors=<k>: <message>` for
# each statement that reported an error, oldest first (the diagnostics of LOAD DATA, which survive a rolled-back install), the
# message being the first of severity above info, then `RES end` when the statement ran.
load_errors_lines() {
  cat <<'EOT'
Set st = ##class(%SQL.Statement).%New()
Set sc = st.%Prepare("SELECT r.statement AS stmt, r.sqlcode AS code, r.errorCount AS errs, (SELECT TOP 1 m.message FROM %SQL_Diag.Message m WHERE m.diagResult = r.ID AND m.severity > 1 ORDER BY m.ID) AS msg FROM %SQL_Diag.Result r WHERE r.errorCount > 0 OR r.sqlcode < 0 ORDER BY r.ID")
Set rs = $Select(sc = 1: st.%Execute(), 1: "")
While $IsObject(rs) && rs.%Next() { Set file = $Piece(rs.stmt, "'", 2), file = $Piece(file, "/", $Length(file, "/")) Write !, "RES ", $Select(file = "": "?", 1: file), " sqlcode=", +rs.code, " errors=", +rs.errs, ": ", $Extract($Translate(rs.msg, $Char(13, 10), "  "), 1, 200) }
If $IsObject(rs) { Write !, "RES end" }
Halt
EOT
}

# load_errors <dir>: "<n> failed statements", then the lines "<file> sqlcode=<n> errors=<k>: <first error message>" of the LOAD DATA
# statements of the stack's instance that failed, oldest first: all of them when n is 10 or fewer, otherwise the first 5, "... <n-10>
# more ...", and the last 5. "none" when the statement ran and found no failed one, or "unavailable" when it did not run.
load_errors() {
  local answer found n
  answer=$(load_errors_lines | compose_env "$1" exec -T iris iris session IRIS -U SC 2>&1 | LC_ALL=C tr -d '\r')
  if ! printf '%s\n' "$answer" | grep -qx 'RES end'; then echo "unavailable: the diagnostics could not be read"; return 0; fi
  found=$(printf '%s\n' "$answer" | sed -n 's/^RES \(.* sqlcode=.*\)$/\1/p')
  if [ -z "$found" ]; then echo none; return 0; fi
  n=$(printf '%s\n' "$found" | wc -l | tr -d ' ')
  echo "$n failed statements"
  if [ "$n" -le 10 ]; then printf '%s\n' "$found"; return 0; fi
  printf '%s\n' "$found" | head -n 5
  echo "... $((n - 10)) more ..."
  printf '%s\n' "$found" | tail -n 5
}

# attempt_block <dir> <install output file> <exit code> <seconds>: the evidence of an install attempt that failed, read while its
# project still exists: the exit code and seconds of ./install.sh, the install's tail, the iris service's state and health, its last
# 20 container log lines and, when it runs, the last 20 lines of the install's own log in the container and the LOAD DATA errors
# of the instance (load_errors). Lines with "password" in them are dropped.
attempt_block() {
  local d=$1 f=$2 rc=$3 secs=$4
  {
    echo "install.sh exited $rc after $secs s"
    tail_of "$f"
    read_service "$d"
    echo "Container: state ${state:-none}, health ${health:-none}"
    echo "Container log, last 20 lines:"
    compose_in "$d" logs --no-color --tail 20 iris 2>&1
    if [ "$state" = running ]; then
      echo "/durable/ocudocket/log, last 20 lines:"
      compose_in "$d" exec -T iris tail -n 20 /durable/ocudocket/log 2>&1
      echo "LOAD DATA errors, oldest first:"
      load_errors "$d"
    fi
  } | grep -v -i password || true
}

# note_started: appends "<project> <dir>" to the file OCD_STACK_STARTED names, when it names one.
note_started() {
  if [ -n "${OCD_STACK_STARTED:-}" ]; then printf '%s %s\n' "$project" "$dir" >> "$OCD_STACK_STARTED"; fi
  return 0
}

# report <file>: prints that file's text on stderr and appends it to the notes file when OCD_STACK_NOTES names one.
report() {
  cat "$1" >&2
  if [ -n "${OCD_STACK_NOTES:-}" ]; then cat "$1" >> "$OCD_STACK_NOTES"; fi
  return 0
}

# --- the commands ---

case $cmd in
  ls)
    need_docker
    docker compose ls --all 2>/dev/null </dev/null | awk 'NR == 1 || $1 ~ /^ocd-/'
    exit 0
    ;;

  disk)
    # Every part is read on its own and an unreadable one is "?": the line is for the log of a run, never a gate.
    docker_part="docker ?% used, ? MB free"
    memory_part="?"
    if [ -f "$dir/docker-compose.yml" ] && command -v docker >/dev/null 2>&1; then
      inside=$(compose_in "$dir" exec -T iris sh -c 'df -Pk /durable; grep MemAvailable /proc/meminfo' 2>/dev/null </dev/null | LC_ALL=C tr -d '\r') || inside=""
      docker_use=$(printf '%s\n' "$inside" | awk 'NR == 2 { print $5; exit }')
      docker_free=$(printf '%s\n' "$inside" | awk 'NR == 2 { print int($4 / 1024); exit }')
      memory=$(printf '%s\n' "$inside" | awk '/^MemAvailable:/ { print int($2 / 1024); exit }')
      case $docker_use in [0-9]*%) docker_part="docker $docker_use used, ${docker_free:-?} MB free" ;; esac
      case $memory in '' | *[!0-9]*) ;; *) memory_part=$memory ;; esac
    fi
    tmp_use=$(df -Pk "${TMPDIR:-/tmp}" 2>/dev/null | awk 'NR == 2 { print $5 }')
    tmp_free=$(df -Pk "${TMPDIR:-/tmp}" 2>/dev/null | awk 'NR == 2 { print int($4 / 1024) }')
    case $tmp_use in [0-9]*%) ;; *) tmp_use="?%"; tmp_free="?" ;; esac
    sizes=$(docker system df --format '{{.Type}}|{{.Size}}' 2>/dev/null </dev/null) || sizes=""
    size_images=$(printf '%s\n' "$sizes" | awk -F'|' '$1 == "Images" { print $2; exit }')
    size_containers=$(printf '%s\n' "$sizes" | awk -F'|' '$1 == "Containers" { print $2; exit }')
    size_volumes=$(printf '%s\n' "$sizes" | awk -F'|' '$1 == "Local Volumes" { print $2; exit }')
    size_cache=$(printf '%s\n' "$sizes" | awk -F'|' '$1 == "Build Cache" { print $2; exit }')
    printf '%s; tmp %s used, %s MB free; memory %s MB available; images %s, containers %s, volumes %s, build cache %s\n' \
      "$docker_part" "$tmp_use" "${tmp_free:-?}" "$memory_part" "${size_images:-?}" "${size_containers:-?}" "${size_volumes:-?}" "${size_cache:-?}"
    exit 0
    ;;

  prune)
    if [ "${GITHUB_ACTIONS:-}" = true ] && [ "${RUNNER_ENVIRONMENT:-}" = github-hosted ]; then
      if docker image prune -f >/dev/null 2>&1 </dev/null && docker builder prune -f >/dev/null 2>&1 </dev/null; then echo "prune=done"; else echo "prune=failed"; fi
    else
      echo "prune=skipped"
    fi
    exit 0
    ;;

  info)
    [ -f "$dir/docker-compose.yml" ] || die "There is no stack $project here ($dir). Start one with ci/stack.sh up."
    print_info "$dir" "$project"
    exit 0
    ;;

  restore)
    need_docker
    [ -f "$dir/reset.sh" ] || die "There is no stack $project here. Start one with ci/stack.sh up."
    ! is_bare "$dir" || die "The stack $project is bare: it has no saved copy, so restore does nothing. Remove it with ci/stack.sh down and start it again."
    (cd "$dir" && ./reset.sh)
    exit $?
    ;;

  session)
    need_docker
    [ -f "$dir/docker-compose.yml" ] || die "There is no stack $project here."
    compose_env "$dir" exec -T iris iris session IRIS -U "$namespace" 2>&1 | LC_ALL=C tr -d '\r'
    exit 0
    ;;

  cut)
    need_docker
    [ -f "$dir/docker-compose.yml" ] || die "There is no stack $project here."
    read_service "$dir"
    [ "$state" = running ] || die "The stack $project does not run (its iris service is '${state:-missing}'): nothing was cut."
    cid=$(compose_in "$dir" ps -q iris 2>/dev/null | head -n 1)
    [ -n "$cid" ] || die "The stack $project has no iris container: nothing was cut."
    image=$(docker inspect --format '{{.Image}}' "$cid" 2>/dev/null </dev/null)
    [ -n "$image" ] || die "The image of the stack $project could not be read: nothing was cut."
    if ! docker run --rm --user 0 --cap-add NET_ADMIN --network "container:$cid" --entrypoint /usr/sbin/ip "$image" route del default >/dev/null 2>&1 </dev/null; then
      die "The default route of the stack $project could not be deleted."
    fi
    # The proof: a connect to a public address fails at once with "Network is unreachable", from inside the container.
    attempt=$(compose_in "$dir" exec -T iris bash -c 'exec 3<>/dev/tcp/1.1.1.1/443' 2>&1) && die "The cut of the stack $project did not hold: a connect to a public address from inside succeeded."
    case $attempt in
      *"Network is unreachable"*) ;;
      *) die "The cut of the stack $project is not proven: the connect to a public address did not fail with Network is unreachable ($(printf '%s' "$attempt" | head -n 1))." ;;
    esac
    port=$(env_port "$dir")
    [ -n "$port" ] && [ "$(curl -s -o /dev/null -m 10 -w '%{http_code}' "http://127.0.0.1:$port/csp/sys/UtilHome.csp" 2>/dev/null)" != 000 ] \
      || die "The web port of the stack $project does not answer after the cut."
    echo "cut=1"
    exit 0
    ;;

  down)
    need_docker
    remove_project "$dir" --rmi
    if [ -n "$name" ] && [ -z "$dir_arg" ]; then rm -rf "$dir"; fi
    exit 0
    ;;

  reload)
    need_docker
    [ -f "$dir/docker-compose.yml" ] || die "There is no stack $project here. Start one with ci/stack.sh up."
    ! is_bare "$dir" || die "The stack $project is bare: it holds no installed package, so reload does nothing. Remove it with ci/stack.sh down and start it again."
    log=$(mktemp "${TMPDIR:-/tmp}/ocd-stack-reload.XXXXXX") || exit 1
    new=$(mktemp -d "${TMPDIR:-/tmp}/ocd-stack-tree.XXXXXX") || exit 1
    trap 'rm -rf "$log" "$new"' EXIT
    pinned=$(sed -n 's/^OCUDOCKET_WEB_PORT=//p' "$dir/.env" 2>/dev/null | tail -n 1)
    [ -n "$pinned" ] || die "The stack has no pinned port in .env."
    pin_weather_env "$dir" || die "The file .env could not be written."
    rm -rf "$new"
    assemble "$new"
    rm -f "$new/.env"
    find "$dir" -mindepth 1 -maxdepth 1 ! -name .env -exec rm -rf {} +
    cp -R "$new/." "$dir/" || die "The new source could not be copied into the stack."
    if ! compose_in "$dir" build >"$log" 2>&1; then
      tail_of "$log" >&2
      die "The image could not be built for the reload."
    fi
    if ! compose_in "$dir" exec -T iris sh -c 'rm -f /durable/ocudocket/failed; printf "reload\n" > /durable/ocudocket/flag.tmp && mv -f /durable/ocudocket/flag.tmp /durable/ocudocket/flag' >/dev/null 2>&1; then
      die "The reload could not be requested: the stack's container is not running."
    fi
    if ! compose_in "$dir" up -d --force-recreate --no-build >"$log" 2>&1; then
      tail_of "$log" >&2
      die "The container could not be recreated for the reload."
    fi
    if ! (cd "$dir" && ./install.sh) >"$log" 2>&1; then
      tail_of "$log" >&2
      exit 1
    fi
    print_info "$dir" "$project"
    exit 0
    ;;

  up)
    need_docker
    mkdir -p "$stack_root" || die "ci/stack.sh: $stack_root could not be made."
    if [ -f "$dir/docker-compose.yml" ]; then
      if [ "$bare" -eq 1 ] && ! is_bare "$dir"; then die "The stack $project exists and is not a bare stack. Remove it with ci/stack.sh down, or use another --name."; fi
      if [ "$bare" -eq 0 ] && is_bare "$dir"; then die "The stack $project exists and is a bare stack. Remove it with ci/stack.sh down, or use another --name."; fi
    fi
    if [ "$bare" -eq 1 ]; then
      deadline=$((SECONDS + wait_max))
      log=$(mktemp "${TMPDIR:-/tmp}/ocd-stack-up.XXXXXX") || exit 1
      trap 'rm -f "$log"' EXIT
      if [ -f "$dir/docker-compose.yml" ] && projects | grep -qx "$project"; then
        : # the stack exists: it is started again where it is
      else
        while :; do
          wait_for_place "$deadline"
          rm -rf "$dir"
          assemble "$dir"
          port=$(pick_port "") || { rm -rf "$dir"; die "No host port from 24000 to 24999 is free."; }
          write_env "$dir" "$port" || die "The file .env could not be written."
          : > "$dir/.bare" || die "The marker .bare could not be written."
          if ! compose_in "$dir" create >"$log" 2>&1; then
            tail_of "$log" >&2
            remove_project "$dir"
            rm -rf "$dir"
            die "The stack's containers could not be created."
          fi
          mine=$(rank_of "$project")
          if [ "$mine" -gt "$cap" ]; then
            remove_project "$dir"
            sleep $((poll + RANDOM % (poll + 1)))
            continue
          fi
          note_started
          break
        done
      fi
      if ! compose_in "$dir" up -d --no-build >"$log" 2>&1; then
        tail_of "$log" >&2
        remove_project "$dir" --rmi
        rm -rf "$dir"
        die "The bare stack could not be started."
      fi
      port=$(env_port "$dir")
      deadline=$((SECONDS + wait_max))
      while :; do
        if printf 'Write !,"RES ready ",$Namespace,!\nHalt\n' | compose_env "$dir" exec -T iris iris session IRIS -U SC 2>/dev/null | LC_ALL=C tr -d '\r' | grep -q '^RES ready SC' \
          && [ "$(curl -s -o /dev/null -m 5 -w '%{http_code}' "http://127.0.0.1:$port/csp/sys/UtilHome.csp" 2>/dev/null)" != 000 ]; then
          break
        fi
        if [ "$SECONDS" -ge "$deadline" ]; then
          remove_project "$dir" --rmi
          rm -rf "$dir"
          die "The bare stack did not answer within $wait_max seconds (an IRIS session in SC and the web port on $port). It was removed."
        fi
        sleep 2
      done
      print_info "$dir" "$project"
      echo "attempt=0"
      exit 0
    fi
    if [ -f "$dir/docker-compose.yml" ]; then
      read_service "$dir"
      if [ "$state" = running ] && [ "$health" = healthy ] && [ -n "$(env_port "$dir")" ]; then
        print_info "$dir" "$project"
        echo "attempt=0"
        exit 0
      fi
    fi
    deadline=$((SECONDS + wait_max))
    log=$(mktemp "${TMPDIR:-/tmp}/ocd-stack-up.XXXXXX") || exit 1
    first_log=""
    trap 'rm -f "$log" "$first_log" ${first_log:+"$first_log.msg"}' EXIT
    made=0
    # A stack that exists but is not healthy is installed again where it is; a new one is assembled and created under the cap.
    if [ -f "$dir/docker-compose.yml" ] && projects | grep -qx "$project"; then
      made=1
      pin_weather_env "$dir" || die "The file .env could not be written."
    fi
    while [ "$made" -eq 0 ]; do
      wait_for_place "$deadline"
      rm -rf "$dir"
      assemble "$dir"
      port=$(pick_port "") || { rm -rf "$dir"; die "No host port from 24000 to 24999 is free."; }
      bi_port=""
      if [ "$bi" -eq 1 ]; then bi_port=$(pick_port "$port") || { rm -rf "$dir"; die "No host port from 24000 to 24999 is free."; }; fi
      write_env "$dir" "$port" "$bi_port" || die "The file .env could not be written."
      if ! compose_in "$dir" create >"$log" 2>&1; then
        tail_of "$log" >&2
        remove_project "$dir"
        rm -rf "$dir"
        die "The stack's containers could not be created."
      fi
      mine=$(rank_of "$project")
      if [ "$mine" -gt "$cap" ]; then
        # Another start passed the count at the same time and was created first: this one gives its place back and waits.
        remove_project "$dir"
        sleep $((poll + RANDOM % (poll + 1)))
        continue
      fi
      made=1
      note_started
    done
    attempt=1
    while :; do
      t0_install=$SECONDS
      (cd "$dir" && ./install.sh) >"$log" 2>&1
      install_rc=$?
      install_secs=$((SECONDS - t0_install))
      if [ "$install_rc" -eq 0 ]; then
        if [ "$attempt" -ge 2 ]; then
          {
            echo "The install failed on its first attempt and passed on its second, on a new volume and port $port (project $project). First attempt:"
            cat "$first_log"
          } > "$first_log.msg"
          report "$first_log.msg"
        fi
        print_info "$dir" "$project"
        printf 'attempt=%s\n' "$attempt"
        exit 0
      fi
      if [ "$attempt" -ge 2 ]; then
        {
          echo "The install failed twice, each time on a new volume (project $project)."
          echo "First attempt:"
          cat "$first_log"
          echo "Second attempt:"
          attempt_block "$dir" "$log" "$install_rc" "$install_secs"
        } > "$first_log.msg"
        report "$first_log.msg"
        remove_project "$dir" --rmi
        rm -rf "$dir" "$first_log" "$first_log.msg"
        exit 1
      fi
      first_log=$(mktemp "${TMPDIR:-/tmp}/ocd-stack-first.XXXXXX")
      attempt_block "$dir" "$log" "$install_rc" "$install_secs" > "$first_log"
      old_port=$(env_port "$dir")
      old_bi_port=$(env_bi_port "$dir")
      remove_project "$dir"
      port=$(pick_port "$old_port") || { rm -rf "$dir" "$first_log"; die "No host port from 24000 to 24999 is free."; }
      bi_port=""
      if [ -n "$old_bi_port" ]; then bi_port=$(pick_port "$port") || { rm -rf "$dir" "$first_log"; die "No host port from 24000 to 24999 is free."; }; fi
      repin_port "$dir" "$port" "$bi_port" || die "The file .env could not be written."
      attempt=2
    done
    ;;
esac
