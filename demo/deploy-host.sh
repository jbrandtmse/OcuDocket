#!/usr/bin/env bash
# The online demo's deploy steps, run on the host by the deploy user from the deploy folder (demo/deploy.sh drives them over ssh):
#
#   bash demo/deploy-host.sh <step> [arguments]
#
# The read-only steps check, preflight and state also run from a copy of this file on standard input, before the folder exists
# (bash -s -- <step>), with DEMO_DEPLOY_ROOT naming the deploy folder; they change nothing and read no standard input.
# Every step of a code update (update-begin to update-abort, with configure, validate, label and log between them) runs from a copy of this
# file that demo/deploy.sh puts at $HOME/<folder>.update/<12 characters of its sha256>/deploy-host.sh before update-begin (outside the deploy
# folder, replaced as one file, kept after the update), run as DEMO_DEPLOY_ROOT=<deploy folder> bash <that copy> <step>: the folder's own
# copy may be the earlier one, which has no update steps, until the update's sync replaces it.
#
#   check [<old>]       prints what the host offers, one name=value line each: the Docker Engine and Compose versions, the groups
#                       of the user, its umask, the free space of the home folder, the number of host-check lines of the crontab,
#                       whether Docker starts at boot, the restart policy of every running container, and the old project's containers
#   preflight [<old>]   prints the versions and the host's state, and exits 1 with one `refused:` line for an Engine below 26.0, a
#                       Compose below 5, an old project folder that is missing or has the new project's Compose name, a state that
#                       is unclear, or a first deploy into a folder whose files the copy of the tree would remove when no deploy
#                       wrote them (it holds neither demo/deploy-host.sh nor demo/log/deploy.log; the host-owned .env files,
#                       demo/home, demo/state, demo/log and demo/dataset do not count). Prints state=<first|running|unclear>,
#                       label=<deployed label> and digest=<deployed package digest>
#   state               prints the same three lines. first: no container of the project's iris service and no volume named
#                       <project>_durable...; running: such a container exists; unclear: no container, but such a volume does
#   configure           reads NAME=value lines on standard input (the non-secret values of the deploy config) and writes them into
#                       demo/.env and the root .env, replacing the last line of the same name or appending one and keeping every other
#                       line. It generates any missing DEMO_GATE_PASSWORD (24 characters), DEMO_GATE_COOKIE (40) and OCUDOCKET_PASSWORD
#                       (24), letters and digits only, sets DEMO_GATE=on only when demo/.env has no DEMO_GATE= line, adds the root
#                       lines COMPOSE_FILE and OCUDOCKET_DEMO=1, sets the root line COMPOSE_PROFILES=bi (the demo runs Superset: an
#                       absent, empty or other line is replaced), generates any missing SUPERSET_SECRET_KEY, SUPERSET_ADMIN_PASSWORD
#                       and OCUDOCKET_BI_PASSWORD into the root .env only (64 hexadecimal characters each, as install.sh makes them,
#                       kept on every later run and never printed or sent), and sets the mode of both files to 600
#   secret <name>       prints the value of DEMO_GATE_PASSWORD or DEMO_GATE_COOKIE from demo/.env, for the workstation to read
#   home <old>          copies the top-level regular files of <old>/site/ (not symbolic links) into demo/home/ when
#                       demo/home/index.html is absent, and exits 1 when that is absent and <old>/site/index.html is too
#   dataset             runs demo/dataset.py fetch, then check, into the host copy demo/dataset/<id>.<sha12> for the dataset the root .env
#                       names (<sha12> is the first 12 hexadecimal characters of the SHA-256 of data/<id>/manifest.json)
#   validate            runs caddy validate for both Caddyfiles in the caddy:2.11.9 image with demo/.env; caddy's own output goes
#                       to demo/log/validate.log only, since it can quote a value of demo/.env
#   install [<old>]     builds the image, seeds a new <project>_durable volume from the host copy of the dataset, creates the
#                       containers, copies the old project's /data volume into the new caddy-data volume when that is empty, stops the
#                       old project, runs ./install.sh, and on a failure from the seed on saves the iris log, takes the new project
#                       down, removes the durable volume this run created, starts the old project again when this run stopped it,
#                       and exits 1. A closed standard output (a dropped ssh session) ends neither ./install.sh nor the rollback
#   update              docker compose up -d caddy gateway superset, then docker compose restart caddy gateway
#   update-begin [<wait>]   the first step of a code update (demo/deploy.sh update): turns the host check's cron line off, waits at most
#                       <wait> seconds (1200 when absent) for a host check that runs to end, then holds the lock for the whole update
#                       (a background process, `deploy-host.sh update-hold`, takes demo/state/host-check.lock and writes its PID to
#                       demo/state/update.hold) and keeps a copy of the folder's synced files in demo/state/update-copy/ and of
#                       demo/.env and the root .env in demo/state/update-env/. When the wait runs out it turns cron on again, prints
#                       one line and exits 1, having changed nothing else. Every update step ignores SIGPIPE, so a dropped ssh session
#                       does not end it at its next line of output
#   update-tag          tags the image the instance's container runs as <project>-before-update, and the image Superset's container
#                       runs (when there is one) as <project>-superset-before-update
#   update-build        docker compose build iris superset (the log is demo/log/update-build.log)
#   update-install      bash demo/host-check.sh --install-now: the daily install's steps on a new volume, which falls back to the
#                       earlier image and volume on a failure (exit 1)
#   update-end          after the new volume serves: brings up caddy, gateway and superset, restarts caddy and gateway, ends the
#                       hold, turns cron on and removes the copy, the tags and the host copies of the dataset other than the one the
#                       manifest names (the earlier folder demo/dataset/<id>/ included)
#   update-abort <step> after a failure: tags the earlier images back as <project>-iris and <project>-superset (each when this update
#                       tagged it), puts the folder's synced files and both .env files back from the copy, ends the hold and turns
#                       cron on, and exits 0;
#                       when the root .env already names a new volume, the new package serves: it puts nothing back and exits 3;
#                       when the files cannot be put back it keeps the copy and exits 1
#   update-start <sha12> <wait> <label> <digest>   starts the update's runner (update-run) detached, from the staged copy and the
#                       staged tree and configuration beside it ($HOME/<folder>.update/<sha12>/: deploy-host.sh, tree/ and the mode 600
#                       configure.env), with its output in demo/log/update-run.log, and prints its PID once demo/state/update.run names
#                       it; it changes nothing while an earlier runner is alive or ended unfinished
#   update-run <sha12> <wait> <label> <digest>   the runner: update-begin, the sync of the staged tree into the folder (with the same
#                       excludes as the copy), configure (then the file is deleted), validate, update-tag, update-build, the dataset
#                       step, update-install, label and update-end, each step with its seconds. A failed step puts the earlier package
#                       back (the update_restore of update-abort). demo/state/update.run holds pid=, sha=, step=, result=running|done|
#                       fell-back|failed, reported=, label= and digest=
#   update-follow <lines>   prints the lines of demo/log/update-run.log after the first <lines>, then one `follow ...` line with the
#                       state and the label and digest of the package the update installs; a final result is marked reported
#   update-status       read-only: the state of demo/state/update.run and whether its runner is alive
#   update-close        for a runner that died: the new package keeps serving with its label written and the update's end run (exit 3)
#                       when the files or demo/state/update.switched show it serves, else the earlier package is put back (exit 0)
#   update-hold         the background process of update-begin: waits for the lock, takes it, writes demo/state/update.hold and
#                       holds both until the file is gone or DEMO_UPDATE_HOLD_MAX seconds (3600) have passed since it took the lock,
#                       never while an install's journal (demo/state/daily-install.run) exists; at that time it also turns cron on.
#                       Its command line names deploy-host.sh, so the host check counts it as a host check
#   postcheck           writes demo/state/post-check.pending, runs demo/host-check.sh until it has logged a post-check, and exits 1
#                       when demo/state/alerts.active holds task, items, heartbeat, start or instance
#   cron                installs demo/host-check.cron's line for this folder unless a line already runs the host check there
#   minutes             sets DEMO_INSTALL_MINUTES in demo/.env from the latest `installed ... seconds=N` line of
#                       demo/log/host-check.log (N in whole minutes rounded up, at least 2 and at most 99), then runs
#                       docker compose up -d caddy; with no such line it exits 1 and changes nothing
#   label <label> <digest>   writes demo/state/deploy.label (label, UTC time and package digest)
#   log <action> <text...>   appends one line to demo/log/deploy.log
#
# Files it writes, owned by the deploy user, mode 600 and never sudo: demo/.env, the root .env, demo/log/deploy.log,
# demo/log/validate.log, demo/log/install-build.log, demo/log/install-seed.log and demo/log/install-iris.log (the iris log of a
# failed install), demo/log/update-build.log, demo/state/deploy.label, demo/state/post-check.pending, demo/state/update.hold,
# demo/state/update.tagged, demo/state/update.tagged-superset, demo/state/update.switched, demo/state/update.run, demo/log/update-run.log, the copy demo/state/update-copy/ with its mark demo/state/update-copy.done
# and the .env copies in demo/state/update-env/ (a mode 700 folder); demo/home/ files are mode 644. demo/log/deploy.log has
# one line per action:
# <UTC> <action> <text>. The actions are configure, home, dataset, validate, build, seed, create, certs, stop-old, install, rollback, update,
# postcheck, cron, minutes, label, note, sync, exposure and update. A secret is generated here, kept on every later run and never
# printed, logged or put on a command line.
# Needs bash 3.2 or later, docker with Compose, and python3 (the dataset step). It refuses to run as root before it writes anything.
if [ -z "${BASH_VERSION:-}" ]; then
  echo "deploy-host.sh needs bash. Run it as bash demo/deploy-host.sh <step>." >&2
  exit 1
fi
set -u
if [ "$(id -u)" = 0 ]; then
  echo "The deploy must run as the deploy user, never as root. Nothing was done." >&2
  exit 1
fi
orig_umask=$(umask)
umask 077
export LC_ALL=C
unset OCUDOCKET_WEB_PORT COMPOSE_FILE COMPOSE_PROJECT_NAME DEMO_VOLUME

step=${1:-}
if [ $# -gt 0 ]; then shift; fi

if [ -n "${DEMO_DEPLOY_ROOT:-}" ]; then
  root=$DEMO_DEPLOY_ROOT
else
  case $0 in
    */demo/deploy-host.sh | demo/deploy-host.sh) ;;
    *)
      echo "Run this script as bash demo/deploy-host.sh from the deploy folder, or set DEMO_DEPLOY_ROOT." >&2
      exit 2
      ;;
  esac
  case $0 in
    */*) here=${0%/*} ;;
    *) here=. ;;
  esac
  root=$(CDPATH='' cd -- "$here/.." 2>/dev/null && pwd) || root=""
fi
if [ -z "$root" ]; then
  echo "The deploy folder could not be found." >&2
  exit 1
fi
# self: the path update-begin starts its holder from. A copy that deploy.sh staged outside the folder
# ($HOME/<dir>.update/<hash>/deploy-host.sh, run with DEMO_DEPLOY_ROOT set) starts itself; otherwise the folder's own copy.
self=$root/demo/deploy-host.sh
if [ -n "${DEMO_DEPLOY_ROOT:-}" ] && [ -f "$0" ] && self_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" 2>/dev/null && pwd) && [ -n "$self_dir" ]; then
  self=$self_dir/${0##*/}
fi
# compose_name <folder>: the Compose project name a folder gives: its name in lower case, letters, digits, _ and - only, with
# no leading _ or -.
compose_name() { printf '%s' "${1##*/}" | tr 'A-Z' 'a-z' | tr -cd 'a-z0-9_-' | sed 's/^[_-]*//'; }
project=$(compose_name "$root")
if [ -z "$project" ]; then
  echo "The deploy folder's name gives no Compose project name." >&2
  exit 1
fi
vol=${project}_durable
caddy_data=${project}_caddy-data
caddy_image=caddy:2.11.9

deploy_log=$root/demo/log/deploy.log
env_demo=$root/demo/.env
env_root=$root/.env
label_file=$root/demo/state/deploy.label

stamp() { date -u +%Y-%m-%dT%H:%M:%SZ; }

# log <action> <text>: one timestamped line in demo/log/deploy.log, and on standard output.
log() {
  local line
  line="$(stamp) $1 $2"
  mkdir -p -- "$root/demo/log"
  : >> "$deploy_log" && chmod 600 "$deploy_log"
  printf '%s\n' "$line" >> "$deploy_log"
  printf '%s\n' "$line"
}

die() {
  printf '%s\n' "$1" >&2
  exit 1
}

# enter: works from the deploy folder; creates the folders the demo needs.
enter() {
  cd -- "$root" 2>/dev/null || die "The deploy folder $root does not exist. Nothing was done."
  mkdir -p -- demo/log demo/state demo/home || die "The demo folders could not be made."
  chmod 755 demo/home
}

# env_last <file> <name>: the last value of NAME=value in the file, without quotes; empty when there is none.
env_last() {
  local line value=""
  [ -f "$1" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    case $line in
      "$2="*) value=${line#*=} ;;
    esac
  done < "$1"
  value=${value%$'\r'}
  value=${value#\"}
  value=${value%\"}
  value=${value#\'}
  value=${value%\'}
  printf '%s' "$value"
}

# env_has <file> <name>: succeeds when the file has a NAME= line.
env_has() { [ -f "$1" ] && grep -q "^$2=" "$1"; }

# env_set <file> <name> <value>: the file with its last NAME= line replaced, or one appended, every other line as it was (a
# temporary file in the same folder, then a rename), mode 600.
env_set() {
  local file=$1 n="" tmp="$1.deploy.tmp"
  if [ -f "$file" ]; then n=$(grep -n "^$2=" "$file" | tail -n 1 | cut -d: -f1); fi
  {
    if [ -n "$n" ]; then
      if [ "$n" -gt 1 ]; then head -n $((n - 1)) "$file"; fi
      printf '%s=%s\n' "$2" "$3"
      tail -n +$((n + 1)) "$file"
    else
      if [ -f "$file" ]; then cat "$file"; fi
      if [ -s "$file" ] && [ -n "$(tail -c 1 "$file")" ]; then printf '\n'; fi
      printf '%s=%s\n' "$2" "$3"
    fi
  } > "$tmp" && chmod 600 "$tmp" && mv -f -- "$tmp" "$file" && return 0
  [ -n "$tmp" ] && rm -f -- "$tmp"
  return 1
}

# gen_secret <length>: letters and digits only.
gen_secret() {
  local s
  s=$(LC_ALL=C tr -dc 'A-Za-z0-9' < /dev/urandom | head -c "$1")
  [ "${#s}" -eq "$1" ] || return 1
  printf '%s' "$s"
}

# gen_hex: 64 hexadecimal characters from 32 bytes of /dev/urandom, as install.sh makes its secrets.
gen_hex() {
  local s
  s=$(od -An -N32 -tx1 /dev/urandom 2>/dev/null | tr -d ' \n')
  case $s in
    *[!0-9a-f]* | '') return 1 ;;
  esac
  [ "${#s}" -eq 64 ] || return 1
  printf '%s' "$s"
}

major_of() {
  local v=${1#v}
  v=${v%%.*}
  case $v in
    '' | *[!0-9]*) printf '%s' -1 ;;
    *) printf '%s' "$((10#$v))" ;;
  esac
}

# The state of the project: sets st (first, running or unclear), st_label and st_digest.
st=""
st_label=""
st_digest=""
read_state() {
  local ids vols
  ids=$(docker ps -a -q --filter "label=com.docker.compose.project=$project" --filter "label=com.docker.compose.service=iris" </dev/null 2>/dev/null)
  if [ -n "$ids" ]; then
    st=running
  else
    vols=$(docker volume ls -q --filter "name=${project}_durable" </dev/null 2>/dev/null | grep "^${project}_durable" | head -n 1)
    if [ -n "$vols" ]; then st=unclear; else st=first; fi
  fi
  st_label=$(env_last "$label_file" label)
  st_digest=$(env_last "$label_file" digest)
}

print_state() {
  read_state
  printf 'state=%s\nlabel=%s\ndigest=%s\n' "$st" "$st_label" "$st_digest"
}

engine_v=""
compose_v=""
read_versions() {
  engine_v=$(docker version --format '{{.Server.Version}}' </dev/null 2>/dev/null)
  compose_v=$(docker compose version --short </dev/null 2>/dev/null)
  printf 'engine=%s\ncompose=%s\n' "${engine_v:-unreadable}" "${compose_v:-unreadable}"
}

step_check() {
  local old=${1:-} id sysd
  read_versions
  printf 'groups=%s\n' "$(id -nG)"
  printf 'umask=%s\n' "$orig_umask"
  printf 'free=%s\n' "$(df -Pk "$HOME" 2>/dev/null | tail -n 1)"
  printf 'cron-lines=%s\n' "$(crontab -l 2>/dev/null </dev/null | grep -v '^[[:space:]]*#' | grep -c 'host-check\.sh')"
  sysd=$(systemctl is-enabled docker 2>/dev/null </dev/null)
  printf 'docker-enabled=%s\n' "${sysd:-unknown}"
  for id in $(docker ps -q </dev/null 2>/dev/null); do
    printf 'restart=%s\n' "$(docker inspect -f '{{.Name}} {{.HostConfig.RestartPolicy.Name}}' "$id" </dev/null 2>/dev/null)"
  done
  if [ -n "$old" ]; then
    docker compose --project-directory "$old" ps --all --format 'old={{.Name}} {{.State}}' </dev/null 2>/dev/null
  fi
  print_state
}

step_preflight() {
  local old=${1:-}
  read_versions
  if [ -z "$engine_v" ] || [ -z "$compose_v" ]; then
    echo "refused: Docker did not answer, or Docker Compose is missing."
    exit 1
  fi
  if [ "$(major_of "$engine_v")" -lt 26 ]; then
    echo "refused: Docker Engine $engine_v is below 26.0."
    exit 1
  fi
  if [ "$(major_of "$compose_v")" -lt 5 ]; then
    echo "refused: Docker Compose $compose_v is below 5."
    exit 1
  fi
  if [ -n "$old" ] && [ ! -d "$old" ]; then
    echo "refused: the old project's folder does not exist on the host."
    exit 1
  fi
  if [ -n "$old" ] && [ "$(compose_name "$old")" = "$project" ]; then
    echo "refused: the old project and the new one share the Compose project name $project. Nothing was changed."
    exit 1
  fi
  print_state
  if [ "$st" = unclear ]; then
    echo "refused: the host has a volume named ${vol}... and no instance container, so its state is unclear. Nothing was changed."
    exit 1
  fi
  if [ "$st" = first ] && [ ! -f "$root/demo/deploy-host.sh" ] && [ ! -f "$root/demo/log/deploy.log" ] && [ -n "$(first_foreign "$root")" ]; then
    echo "refused: the deploy folder already holds files that no deploy wrote, and the copy of the tree would remove them. Nothing was changed."
    exit 1
  fi
}

# first_foreign <folder>: the first path in the folder that the copy of the tree (rsync --delete) would remove, that is any path but
# the host-owned .env, .env.*, demo/.env, demo/home, demo/state, demo/log and demo/dataset; empty when there is none.
first_foreign() {
  (cd -- "$1" 2>/dev/null && find . -mindepth 1 \( -path ./.env -o -path './.env.*' -o -path ./demo/.env -o -path ./demo/home -o -path ./demo/state -o -path ./demo/log -o -path ./demo/dataset \) -prune -o ! -path ./demo -print 2>/dev/null | head -n 1)
}

# --- configure ---

step_configure() {
  local line name value
  local c_site="" c_aliases="" c_wup="" c_wpath="" c_hour="" c_min="" c_bind="" c_http="" c_https="" c_dataset="" c_wsource="" c_wsvc="" c_steps=""
  local s_site=0 s_aliases=0 s_wup=0 s_wpath=0 s_hour=0 s_min=0 s_bind=0 s_http=0 s_https=0 s_dataset=0 s_wsource=0 s_wsvc=0 s_steps=0
  local pw cookie rootpw cf
  enter
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%$'\r'}
    case $line in
      '' | '#'*) continue ;;
    esac
    name=${line%%=*}
    if [ "$name" = "$line" ]; then die "A configuration line has no =. Nothing was changed."; fi
    value=${line#*=}
    case $value in
      *[!\ -~]* | *\$* | *\`* | *\"* | *\'* | *\\* | *\#*) die "The value of $name holds a character that is not allowed. Nothing was changed." ;;
    esac
    case $name in
      DEMO_SITE) c_site=$value; s_site=1 ;;
      DEMO_ALIASES) c_aliases=$value; s_aliases=1 ;;
      DEMO_WEATHER_UPSTREAM) c_wup=$value; s_wup=1 ;;
      DEMO_WEATHER_PATH) c_wpath=$value; s_wpath=1 ;;
      DEMO_INSTALL_HOUR) c_hour=$value; s_hour=1 ;;
      DEMO_MIN_FREE_MB) c_min=$value; s_min=1 ;;
      DEMO_BIND) c_bind=$value; s_bind=1 ;;
      DEMO_HTTP_PORT) c_http=$value; s_http=1 ;;
      DEMO_HTTPS_PORT) c_https=$value; s_https=1 ;;
      OCUDOCKET_DATASET) c_dataset=$value; s_dataset=1 ;;
      OCUDOCKET_WEATHER_SOURCE) c_wsource=$value; s_wsource=1 ;;
      DEMO_WEATHER_SERVICE) c_wsvc=$value; s_wsvc=1 ;;
      OCUDOCKET_STEPS) c_steps=$value; s_steps=1 ;;
      *) die "The name $name is not one the deploy writes. Nothing was changed." ;;
    esac
  done

  # The secrets: generated once, kept on every later run.
  pw=$(env_last "$env_demo" DEMO_GATE_PASSWORD)
  cookie=$(env_last "$env_demo" DEMO_GATE_COOKIE)
  rootpw=$(env_last "$env_root" OCUDOCKET_PASSWORD)
  if [ -z "$pw" ]; then pw=$(gen_secret 24) || die "A secret could not be generated."; env_set "$env_demo" DEMO_GATE_PASSWORD "$pw" || die "demo/.env could not be written."; fi
  if [ -z "$cookie" ]; then cookie=$(gen_secret 40) || die "A secret could not be generated."; env_set "$env_demo" DEMO_GATE_COOKIE "$cookie" || die "demo/.env could not be written."; fi
  if [ -z "$rootpw" ]; then rootpw=$(gen_secret 24) || die "A secret could not be generated."; env_set "$env_root" OCUDOCKET_PASSWORD "$rootpw" || die "The root .env could not be written."; fi
  pw=""
  cookie=""
  rootpw=""

  # The gate stays on: DEMO_GATE is written only when demo/.env has no such line.
  if ! env_has "$env_demo" DEMO_GATE; then env_set "$env_demo" DEMO_GATE on || die "demo/.env could not be written."; fi

  if [ "$s_site" = 1 ]; then env_set "$env_demo" DEMO_SITE "$c_site" || die "demo/.env could not be written."; fi
  if [ "$s_aliases" = 1 ]; then env_set "$env_demo" DEMO_ALIASES "$c_aliases" || die "demo/.env could not be written."; fi
  if [ "$s_wup" = 1 ]; then env_set "$env_demo" DEMO_WEATHER_UPSTREAM "$c_wup" || die "demo/.env could not be written."; fi
  if [ "$s_wpath" = 1 ]; then env_set "$env_demo" DEMO_WEATHER_PATH "$c_wpath" || die "demo/.env could not be written."; fi
  if [ "$s_wsvc" = 1 ]; then env_set "$env_demo" DEMO_WEATHER_SERVICE "$c_wsvc" || die "demo/.env could not be written."; fi
  if [ "$s_hour" = 1 ]; then env_set "$env_demo" DEMO_INSTALL_HOUR "$c_hour" || die "demo/.env could not be written."; fi
  if [ "$s_min" = 1 ]; then env_set "$env_demo" DEMO_MIN_FREE_MB "$c_min" || die "demo/.env could not be written."; fi

  # The root .env: the config's value, else the default, for the four lines the demo always sets.
  if [ -z "$c_bind" ]; then c_bind=0.0.0.0; fi
  if [ -z "$c_http" ]; then c_http=80; fi
  if [ -z "$c_https" ]; then c_https=443; fi
  if [ -z "$c_dataset" ]; then c_dataset=supplied; fi
  env_set "$env_root" DEMO_BIND "$c_bind" || die "The root .env could not be written."
  env_set "$env_root" DEMO_HTTP_PORT "$c_http" || die "The root .env could not be written."
  env_set "$env_root" DEMO_HTTPS_PORT "$c_https" || die "The root .env could not be written."
  env_set "$env_root" OCUDOCKET_DATASET "$c_dataset" || die "The root .env could not be written."
  # A name the deploy sent is written even when its value is empty (NAME=), so that a line the config dropped does not leave the
  # earlier value in place; an empty weather source means no fetch.
  if [ "$s_wsource" = 1 ]; then env_set "$env_root" OCUDOCKET_WEATHER_SOURCE "$c_wsource" || die "The root .env could not be written."; fi
  if [ "$s_steps" = 1 ]; then env_set "$env_root" OCUDOCKET_STEPS "$c_steps" || die "The root .env could not be written."; fi
  cf=$(env_last "$env_root" COMPOSE_FILE)
  case $cf in
    *demo/compose.yml*) ;;
    *) env_set "$env_root" COMPOSE_FILE docker-compose.yml:demo/compose.yml || die "The root .env could not be written." ;;
  esac
  env_set "$env_root" OCUDOCKET_DEMO 1 || die "The root .env could not be written."
  # The demo runs Superset: the profile bi, whatever the line was (absent, empty or other). Superset's three secrets are generated
  # here, once, into the root .env only, in install.sh's format (64 hexadecimal characters), and kept on every later run.
  env_set "$env_root" COMPOSE_PROFILES bi || die "The root .env could not be written."
  for name in SUPERSET_SECRET_KEY SUPERSET_ADMIN_PASSWORD OCUDOCKET_BI_PASSWORD; do
    if [ -z "$(env_last "$env_root" "$name")" ]; then
      value=$(gen_hex) || die "A secret could not be generated."
      env_set "$env_root" "$name" "$value" || die "The root .env could not be written."
      value=""
    fi
  done
  chmod 600 "$env_demo" "$env_root"
  log configure "demo/.env and .env written; secrets generated when missing; the gate is $(env_last "$env_demo" DEMO_GATE)"
}

step_secret() {
  case ${1:-} in
    DEMO_GATE_PASSWORD | DEMO_GATE_COOKIE) ;;
    *) die "Only DEMO_GATE_PASSWORD and DEMO_GATE_COOKIE can be read." ;;
  esac
  [ -f "$env_demo" ] || die "demo/.env does not exist."
  printf '%s\n' "$(env_last "$env_demo" "$1")"
}

# --- home, dataset, validate ---

step_home() {
  local old=${1:-} f n=0
  enter
  [ -n "$old" ] || die "home needs the old project's folder."
  if [ -f demo/home/index.html ]; then
    log home "demo/home/index.html exists; nothing copied"
    return 0
  fi
  [ -f "$old/site/index.html" ] || die "The old project has no site/index.html, so there is no page to keep at /. Nothing was changed."
  for f in "$old"/site/*; do
    [ -f "$f" ] && [ ! -L "$f" ] || continue
    cp -- "$f" demo/home/ || die "A file of the old site could not be copied."
    chmod 644 "demo/home/${f##*/}"
    n=$((n + 1))
  done
  log home "$n files of the old project's site are in demo/home/"
}

dataset_id() {
  local id
  id=$(env_last "$env_root" OCUDOCKET_DATASET)
  if [ -z "$id" ]; then id=supplied; fi
  printf '%s' "$id"
}

# dataset_sha12 <tree> <id>: the first 12 hexadecimal characters of the SHA-256 of <tree>/data/<id>/manifest.json; empty when the
# file is absent.
dataset_sha12() {
  local f=$1/data/$2/manifest.json
  [ -f "$f" ] || return 0
  if command -v sha256sum >/dev/null 2>&1; then sha256sum < "$f" | cut -c1-12; else shasum -a 256 < "$f" | cut -c1-12; fi
}

# dataset_copy <tree> <id>: the host copy of the dataset that tree's manifest names, demo/dataset/<id>.<sha12>; empty when the
# manifest is absent.
dataset_copy() {
  local h
  h=$(dataset_sha12 "$1" "$2")
  [ -n "$h" ] || return 0
  printf 'demo/dataset/%s.%s' "$2" "$h"
}

step_dataset() {
  local id out copy
  enter
  id=$(dataset_id)
  copy=$(dataset_copy "$root" "$id")
  [ -n "$copy" ] || { log dataset "data/$id/manifest.json is missing"; exit 1; }
  out=$(python3 -I demo/dataset.py fetch "$id" "$copy" </dev/null 2>&1) || { log dataset "fetch failed: $(printf '%s\n' "$out" | tail -n 1 | cut -c1-200)"; exit 1; }
  out=$(python3 -I demo/dataset.py check "$id" "$copy" </dev/null 2>&1) || { log dataset "check failed: $(printf '%s\n' "$out" | tail -n 1 | cut -c1-200)"; exit 1; }
  log dataset "$(printf '%s\n' "$out" | tail -n 1 | cut -c1-200)"
}

step_validate() {
  local vlog=demo/log/validate.log
  enter
  [ -f demo/.env ] || die "demo/.env does not exist: run configure first."
  : > "$vlog" && chmod 600 "$vlog"
  docker run --rm --env-file demo/.env -v "$root/demo/caddy:/etc/caddy:ro" "$caddy_image" caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile </dev/null >> "$vlog" 2>&1 || {
    log validate "the proxy's Caddyfile is not valid; caddy's output is in $vlog"
    exit 1
  }
  docker run --rm --env-file demo/.env -v "$root/demo/gateway:/etc/caddy:ro" "$caddy_image" caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile </dev/null >> "$vlog" 2>&1 || {
    log validate "the gateway's Caddyfile is not valid; caddy's output is in $vlog"
    exit 1
  }
  log validate "both Caddyfiles are valid"
}

# --- install ---

created_volume=0
old_dir=""

# old_data_volume <old>: the volume mounted at /data in a container of the old project; empty when there is none.
old_data_volume() {
  local c v
  for c in $(docker compose --project-directory "$1" ps --all -q </dev/null 2>/dev/null); do
    v=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/data"}}{{.Name}}{{end}}{{end}}' "$c" </dev/null 2>/dev/null)
    if [ -n "$v" ]; then
      printf '%s' "$v"
      return 0
    fi
  done
  return 0
}

# rollback <reason>: saves the iris log, takes the new project down, removes the durable volume this run created, starts the old
# project again and exits 1.
rollback() {
  log rollback "$1"
  : > demo/log/install-iris.log && chmod 600 demo/log/install-iris.log
  docker compose logs --no-color iris </dev/null >> demo/log/install-iris.log 2>&1
  docker compose down --remove-orphans </dev/null >/dev/null 2>&1 || log rollback "docker compose down failed; the new project may still hold the ports"
  if [ "$created_volume" = 1 ]; then
    if docker volume rm "$vol" </dev/null >/dev/null 2>&1; then log rollback "the volume $vol this run created is removed"; else log rollback "the volume $vol could not be removed"; fi
  fi
  if [ -n "$old_dir" ]; then
    if docker compose --project-directory "$old_dir" start </dev/null >/dev/null 2>&1; then log rollback "the old project is started again"; else log rollback "the old project could not be started"; fi
  fi
  log rollback "the iris log is in demo/log/install-iris.log"
  exit 1
}

# timed <name> <started>: prints one line with the seconds a step took.
timed() { printf 'step %s %s s\n' "$1" "$((SECONDS - $2))"; }

step_install() {
  local old=${1:-} id copy t out oldvol rc=0
  enter
  [ -f "$env_demo" ] && [ -f "$env_root" ] || die "demo/.env or the root .env does not exist: run configure first."
  read_state
  [ "$st" = first ] || die "The host's state is $st, not first: the install needs a host with no instance. Nothing was changed."
  id=$(dataset_id)
  copy=$(dataset_copy "$root" "$id")
  [ -n "$copy" ] && [ -d "$copy/upstream" ] || die "The host copy of the dataset $id does not exist: run dataset first."
  # A dropped ssh session closes standard output. With SIGPIPE ignored, a write to it fails and this script, ./install.sh and the
  # rollback go on to their end.
  trap '' PIPE
  trap 'rollback "the install was interrupted"' HUP INT TERM

  t=$SECONDS
  : > demo/log/install-build.log && chmod 600 demo/log/install-build.log
  if ! docker compose build iris </dev/null >> demo/log/install-build.log 2>&1; then
    log build "docker compose build iris failed; see demo/log/install-build.log"
    exit 1
  fi
  log build "built the iris image"
  timed build "$t"

  t=$SECONDS
  created_volume=1
  : > demo/log/install-seed.log && chmod 600 demo/log/install-seed.log
  DEMO_VOLUME=$vol docker compose run --rm --no-deps -T --name "${vol}_seed" -e "DEMO_DATASET_ID=$id" \
    -v "$root/$copy/upstream:/opt/demo/upstream:ro" -v "$root/demo/seed-volume.sh:/opt/demo/seed-volume.sh:ro" \
    iris --after /opt/demo/seed-volume.sh </dev/null >> demo/log/install-seed.log 2>&1 || rollback "the seed run ended with an error"
  log seed "volume $vol is seeded from $copy/upstream"
  timed seed "$t"

  docker compose create </dev/null >/dev/null 2>&1 || rollback "docker compose create failed"
  log create "the new project's containers are created"

  t=$SECONDS
  if [ -n "$old" ]; then
    oldvol=$(old_data_volume "$old")
    if [ -n "$oldvol" ]; then
      out=$(docker run --rm -v "$oldvol:/from:ro" -v "$caddy_data:/to" "$caddy_image" sh -c 'if [ -n "$(find /to -type f | head -n 1)" ]; then echo kept; else cp -a /from/. /to/ && echo copied; fi' </dev/null 2>&1) || rollback "the certificate volume could not be copied"
      case $out in
        *copied*) log certs "the old project's /data volume is copied into $caddy_data" ;;
        *kept*) log certs "$caddy_data is not empty; it is kept as it is" ;;
        *) rollback "the certificate copy answered something else" ;;
      esac
    else
      log certs "the old project has no /data volume; Caddy will issue its own certificates"
    fi
  else
    log certs "no old project; Caddy will issue its own certificates"
  fi
  timed certs "$t"

  if [ -n "$old" ]; then
    old_dir=$old
    docker compose --project-directory "$old" stop </dev/null >/dev/null 2>&1 || rollback "the old project could not be stopped"
    log stop-old "the old project is stopped; its containers, volumes and folder are kept"
  fi

  t=$SECONDS
  log install "./install.sh starts"
  bash ./install.sh </dev/null
  rc=$?
  if [ "$rc" -ne 0 ]; then rollback "./install.sh exited with status $rc"; fi
  log install "./install.sh exited 0"
  # install.sh starts the instance, then Superset; the proxy and the gateway are started here, still under the rollback trap.
  docker compose up -d caddy gateway </dev/null >/dev/null 2>&1 || rollback "docker compose up -d caddy gateway failed after ./install.sh"
  trap - HUP INT TERM
  log install "the proxy and the gateway are up"
  timed install "$t"
}

step_update() {
  enter
  docker compose up -d caddy gateway superset </dev/null >/dev/null 2>&1 || { log update "docker compose up -d caddy gateway superset failed"; exit 1; }
  docker compose restart caddy gateway </dev/null >/dev/null 2>&1 || { log update "docker compose restart caddy gateway failed"; exit 1; }
  log update "the proxy, the gateway and Superset are up, the proxy and the gateway restarted"
}

# --- the code update ---

hold_file=$root/demo/state/update.hold
lock_file=$root/demo/state/host-check.lock
copy_dir=$root/demo/state/update-copy
copy_done=$root/demo/state/update-copy.done
# The copy of demo/.env and the root .env taken with the synced files (mode 600 in a mode 700 folder), put back with them.
env_copy=$root/demo/state/update-env
# Written by update-tag once this update has tagged the earlier image; only then is it tagged back.
tagged_file=$root/demo/state/update.tagged
# Written when a failed update finds the new package already serving on its new volume; it names that volume.
switched_file=$root/demo/state/update.switched
install_journal=$root/demo/state/daily-install.run
tag_name=${project}-before-update
# The same for Superset's image, tagged only when Superset's container exists (the first update on a host that never ran Superset has none).
tag_superset=${project}-superset-before-update
tagged_superset_file=$root/demo/state/update.tagged-superset
# The paths the tree's copy (rsync --delete in demo/deploy.sh) never touches; the update's copy and its restore leave them alone too.
sync_excludes="--exclude=/.env --exclude=/.env.* --exclude=/demo/.env --exclude=/demo/home/ --exclude=/demo/state/ --exclude=/demo/log/ --exclude=/demo/dataset/"

# hold_pid: the PID that demo/state/update.hold names, or nothing.
hold_pid() {
  local pid
  pid=$(sed -n '1p' "$hold_file" 2>/dev/null)
  case $pid in '' | *[!0-9]*) return 0 ;; esac
  printf '%s' "$pid"
}

# holder_alive <pid>: succeeds when the process runs deploy-host.sh.
holder_alive() {
  local args
  kill -0 "$1" 2>/dev/null || return 1
  args=$(ps -p "$1" -o args= 2>/dev/null) || return 0
  case $args in *deploy-host.sh*) return 0 ;; esac
  return 1
}

# lock_taken_by_other: succeeds when the lock names a live host check or deploy holder other than this process.
lock_taken_by_other() {
  local pid args
  pid=$(sed -n '1p' "$lock_file" 2>/dev/null)
  case $pid in '' | *[!0-9]*) return 1 ;; esac
  [ "$pid" != "$$" ] || return 1
  kill -0 "$pid" 2>/dev/null || return 1
  args=$(ps -p "$pid" -o args= 2>/dev/null) || return 0
  case $args in *host-check.sh* | *deploy-host.sh*) return 0 ;; esac
  return 1
}

# update_hold_end: ends the hold of this folder's update: the holder's PID is told by removing the file, and waited for.
update_hold_end() {
  local pid n=0
  pid=$(hold_pid)
  rm -f -- "$hold_file"
  [ -n "$pid" ] || return 0
  while [ "$n" -lt 100 ] && holder_alive "$pid"; do
    /bin/sleep 0.1
    n=$((n + 1))
  done
  if holder_alive "$pid"; then kill "$pid" 2>/dev/null; fi
  return 0
}

# step_update_hold: the holder. It waits for the lock, takes it and writes demo/state/update.hold, and keeps both until the file
# is gone or DEMO_UPDATE_HOLD_MAX seconds (3600) have passed.
hold_max=3600
hold_began=0
held=0
expired=0
step_update_hold() {
  hold_max=${DEMO_UPDATE_HOLD_MAX:-3600}
  hold_began=$SECONDS
  enter
  case $hold_max in '' | *[!0-9]*) hold_max=3600 ;; esac
  trap 'exit 143' TERM HUP INT
  hold_cleanup() {
    if [ "$held" = 1 ]; then
      if [ "$(sed -n '1p' "$lock_file" 2>/dev/null)" = "$$" ]; then rm -f -- "$lock_file"; fi
      if [ "$(hold_pid)" = "$$" ]; then rm -f -- "$hold_file"; fi
    fi
    if [ "$expired" = 1 ]; then
      ( step_cron ) >/dev/null 2>&1
      log update "the hold ended after $hold_max s with no end step; cron is on again"
    fi
  }
  trap hold_cleanup EXIT
  while :; do
    if (set -C; printf '%s\n' "$$" > "$lock_file") 2>/dev/null; then break; fi
    if ! lock_taken_by_other; then rm -f -- "$lock_file"; fi
    /bin/sleep 1
  done
  held=1
  hold_began=$SECONDS
  printf '%s\n' "$$" > "$hold_file.tmp" && chmod 600 "$hold_file.tmp" && mv -f -- "$hold_file.tmp" "$hold_file"
  # The time counts from the lock, and never runs out while an install has a journal: the install shares this lock.
  while [ "$(hold_pid)" = "$$" ]; do
    if [ $((SECONDS - hold_began)) -ge "$hold_max" ] && [ ! -e "$install_journal" ]; then
      expired=1
      break
    fi
    /bin/sleep 1
  done
}

step_update_begin() {
  local wait=${1:-1200} began=$SECONDS holder=""
  # a dropped ssh session must not end an update step at its next line of output
  trap '' PIPE
  enter
  case $wait in '' | *[!0-9]*) wait=1200 ;; esac
  [ -f "$env_demo" ] && [ -f "$env_root" ] || die "demo/.env or the root .env does not exist. Nothing was changed."
  read_state
  [ "$st" = running ] || die "The host's state is $st, not running: a code update needs a running demo. Nothing was changed."
  if [ "$(run_field result)" = running ] && [ "$(run_field pid)" != "$$" ]; then
    if run_alive; then die "An update is under way (demo/state/update.run names a live runner). Nothing was changed."; fi
    die "An earlier update did not finish at step $(run_field step): run the update again to close it. Nothing was changed."
  fi
  if [ -n "$(hold_pid)" ] && holder_alive "$(hold_pid)"; then die "An update is under way (demo/state/update.hold names a live process). Nothing was changed."; fi
  rm -f -- "$hold_file"
  cron_off || die "The crontab could not be changed. Nothing was changed."
  nohup bash "$self" update-hold </dev/null >/dev/null 2>&1 &
  holder=$!
  while [ "$(hold_pid)" != "$holder" ]; do
    if ! kill -0 "$holder" 2>/dev/null || [ $((SECONDS - began)) -ge "$wait" ]; then
      kill "$holder" 2>/dev/null
      ( step_cron ) >/dev/null 2>&1
      log update "the host check did not end in $((SECONDS - began)) s; cron is on again and nothing was changed"
      echo "update: a host check held the lock for $((SECONDS - began)) s; cron is on again and nothing was changed."
      exit 1
    fi
    /bin/sleep 0.2
  done
  log update "cron is off and the lock is held (process $holder, steps from $self) after $((SECONDS - began)) s"
  rm -f -- "$copy_done" "$tagged_file" "$switched_file"
  rm -rf -- "$env_copy"
  # shellcheck disable=SC2086
  if mkdir -p -- "$copy_dir" && chmod 700 "$copy_dir" && rsync -a --delete $sync_excludes ./ "$copy_dir/" </dev/null >/dev/null 2>&1 \
    && mkdir -p -- "$env_copy" && chmod 700 "$env_copy" && cp -p -- "$env_root" "$env_copy/root.env" && cp -p -- "$env_demo" "$env_copy/demo.env" \
    && : > "$copy_done"; then
    log update "the synced files and both .env files are copied to demo/state/update-copy and demo/state/update-env"
  else
    update_hold_end
    ( step_cron ) >/dev/null 2>&1
    rm -rf -- "$copy_dir"
    rm -rf -- "$env_copy"
    log update "the copy of the synced files failed; cron is on again and nothing was changed"
    echo "update: the copy of the folder's synced files failed; cron is on again and nothing was changed."
    exit 1
  fi
}

# update_failed <step> <reason>: the failure path of every update step: the earlier image, the earlier files, no hold, cron on.
update_failed() {
  local rc=0
  update_restore || rc=$?
  if [ "$rc" = 3 ]; then
    log update "failed at step $1: $2; the new package serves on its new volume"
  else
    log update "failed at step $1: $2; the host runs the earlier package"
  fi
  exit 1
}

# update_restore: the end of a failed update. When the root .env names another volume than the copy taken at update-begin (or an
# earlier call found that), the new package already serves on its new volume: nothing is put back, and it returns 3. Otherwise it
# tags the earlier image back as <project>-iris when this update tagged it, puts the synced files and both .env files back from the
# copy and returns 0, or 1 when they could not be put back (the copy is then kept). Either way it ends the hold, turns cron on and
# drops the update's tag.
update_restore() {
  local rc=0 was now
  now=$(env_last "$env_root" DEMO_VOLUME)
  if [ -f "$switched_file" ]; then
    rc=3
  elif [ -f "$env_copy/root.env" ]; then
    was=$(env_last "$env_copy/root.env" DEMO_VOLUME)
    if [ "$was" != "$now" ]; then rc=3; fi
  fi
  if [ "$rc" = 3 ]; then
    printf '%s\n' "$now" > "$switched_file"
    log update "the new package serves on volume ${now:-unknown}: nothing is put back, and the label is the earlier one"
  else
    if [ -f "$tagged_file" ] && docker image inspect "$tag_name" </dev/null >/dev/null 2>&1; then
      docker tag "$tag_name" "${project}-iris" </dev/null >/dev/null 2>&1 && log update "the earlier image is tagged back as ${project}-iris"
    fi
    if [ -f "$tagged_superset_file" ] && docker image inspect "$tag_superset" </dev/null >/dev/null 2>&1; then
      docker tag "$tag_superset" "${project}-superset" </dev/null >/dev/null 2>&1 && log update "the earlier Superset image is tagged back as ${project}-superset"
    fi
    if [ -d "$copy_dir" ] && [ -f "$copy_done" ]; then
      # shellcheck disable=SC2086
      if rsync -a --delete $sync_excludes "$copy_dir/" ./ </dev/null >/dev/null 2>&1 && cp -p -- "$env_copy/root.env" "$env_root" \
        && cp -p -- "$env_copy/demo.env" "$env_demo"; then
        log update "the synced files and both .env files are put back from the copy"
      else
        log update "the synced files could not be put back; demo/state/update-copy and demo/state/update-env are kept"
        rc=1
      fi
    fi
  fi
  update_hold_end
  ( step_cron ) >/dev/null 2>&1 || log update "cron could not be turned on"
  rm -f -- "$tagged_file" "$tagged_superset_file"
  docker image rm "$tag_name" </dev/null >/dev/null 2>&1
  docker image rm "$tag_superset" </dev/null >/dev/null 2>&1
  if [ "$rc" != 1 ]; then
    rm -rf -- "$copy_dir"
    rm -rf -- "$env_copy"
    rm -f -- "$copy_done"
  fi
  return "$rc"
}

step_update_tag() {
  local cid img sid simg
  trap '' PIPE
  enter
  cid=$(docker ps -a -q --filter "label=com.docker.compose.project=$project" --filter "label=com.docker.compose.service=iris" \
    --filter "label=com.docker.compose.oneoff=False" </dev/null 2>/dev/null | head -n 1)
  [ -n "$cid" ] || update_failed tag "the instance's container was not found"
  img=$(docker inspect --format '{{.Image}}' "$cid" </dev/null 2>/dev/null | head -n 1)
  [ -n "$img" ] || update_failed tag "the instance's image could not be read"
  docker tag "$img" "$tag_name" </dev/null >/dev/null 2>&1 || update_failed tag "the earlier image could not be tagged"
  : > "$tagged_file"
  log update "the earlier image is tagged $tag_name"
  sid=$(docker ps -a -q --filter "label=com.docker.compose.project=$project" --filter "label=com.docker.compose.service=superset" \
    --filter "label=com.docker.compose.oneoff=False" </dev/null 2>/dev/null | head -n 1)
  if [ -n "$sid" ]; then
    simg=$(docker inspect --format '{{.Image}}' "$sid" </dev/null 2>/dev/null | head -n 1)
    [ -n "$simg" ] || update_failed tag "Superset's image could not be read"
    docker tag "$simg" "$tag_superset" </dev/null >/dev/null 2>&1 || update_failed tag "Superset's earlier image could not be tagged"
    : > "$tagged_superset_file"
    log update "Superset's earlier image is tagged $tag_superset"
  fi
}

step_update_build() {
  trap '' PIPE
  enter
  : > demo/log/update-build.log && chmod 600 demo/log/update-build.log
  docker compose build iris superset </dev/null >> demo/log/update-build.log 2>&1 || update_failed build "docker compose build iris superset failed; see demo/log/update-build.log"
  log update "built the iris and superset images"
}

step_update_install() {
  local rc=0
  trap '' PIPE
  enter
  bash demo/host-check.sh --install-now </dev/null
  rc=$?
  if [ "$rc" -ne 0 ]; then update_failed install "the install on a new volume did not finish (host-check.sh --install-now exited $rc; demo/log/host-check.log says how)"; fi
  log update "the new volume serves"
}

step_update_end() {
  trap '' PIPE
  enter
  docker compose up -d caddy gateway superset </dev/null >/dev/null 2>&1 || { log update "docker compose up -d caddy gateway superset failed"; update_hold_end; ( step_cron ) >/dev/null 2>&1; exit 1; }
  docker compose restart caddy gateway </dev/null >/dev/null 2>&1 || { log update "docker compose restart caddy gateway failed"; update_hold_end; ( step_cron ) >/dev/null 2>&1; exit 1; }
  update_hold_end
  ( step_cron ) >/dev/null 2>&1 || { log update "cron could not be turned on"; exit 1; }
  dataset_cleanup
  rm -rf -- "$copy_dir"
  rm -rf -- "$env_copy"
  rm -f -- "$copy_done" "$tagged_file" "$tagged_superset_file" "$switched_file"
  docker image rm "$tag_name" </dev/null >/dev/null 2>&1
  docker image rm "$tag_superset" </dev/null >/dev/null 2>&1
  log update "the proxy, the gateway and Superset are up, the proxy and the gateway are restarted, the hold is ended and cron is on"
}

# step_update_abort <step>: the deploy's end of a failed update (update_restore). Exit 0: the host runs the earlier package; 3: the
# new package already serves on its new volume and the label is the earlier one; 1: the files could not be put back.
step_update_abort() {
  local rc=0
  trap '' PIPE
  enter
  update_restore || rc=$?
  case $rc in
    0) log update "aborted at step ${1:-unknown}: the host runs the earlier package" ;;
    3) log update "aborted at step ${1:-unknown}: the new package serves on its new volume" ;;
    *) log update "aborted at step ${1:-unknown}: the synced files could not be put back" ;;
  esac
  exit "$rc"
}

# dataset_cleanup: removes the host copies of the dataset the root .env names other than the one its manifest names now, and the
# legacy copy demo/dataset/<id>/. It does nothing unless the current copy is there, and never with an empty name or digest.
dataset_cleanup() {
  local id cur d
  id=$(dataset_id)
  cur=$(dataset_copy "$root" "$id")
  [ -n "$id" ] && [ -n "$cur" ] && [ -d "$cur/upstream" ] || return 0
  for d in demo/dataset/"$id".* "demo/dataset/$id"; do
    [ -d "$d" ] && [ "$d" != "$cur" ] || continue
    rm -rf -- "$d"
  done
  log update "the host copies of the dataset $id other than ${cur#demo/dataset/} are removed"
}

# step_update_dataset: the update's dataset step, after the new files are in place. The digest is the first 12 characters of the
# SHA-256 of data/<id>/manifest.json: the earlier tree's (the copy taken at update-begin) against the folder's now. The same
# digest and id use the existing copy demo/dataset/<id>.<digest> (the first one is made from the legacy demo/dataset/<id>/, with no
# request), check it, and fetch into it and check it again when that check fails; another digest or id seeds a new copy from the earlier
# one, then fetches and checks it, and the earlier copy is not changed.
step_update_dataset() {
  local id_new id_old old12 new12 copy_new src="" out
  trap '' PIPE
  enter
  id_new=$(dataset_id)
  id_old=$(env_last "$env_copy/root.env" OCUDOCKET_DATASET)
  if [ -z "$id_old" ]; then id_old=supplied; fi
  old12=""
  if [ -d "$copy_dir" ]; then old12=$(dataset_sha12 "$copy_dir" "$id_old"); fi
  new12=$(dataset_sha12 "$root" "$id_new")
  [ -n "$new12" ] || update_failed dataset "data/$id_new/manifest.json is missing"
  copy_new=demo/dataset/$id_new.$new12
  if [ "$id_old" = "$id_new" ] && [ "$old12" = "$new12" ]; then
    if [ ! -d "$copy_new/upstream" ] && [ -d "demo/dataset/$id_new/upstream" ]; then
      { mkdir -p -- "$copy_new" && cp -Rp -- "demo/dataset/$id_new/." "$copy_new/"; } </dev/null >/dev/null 2>&1 || update_failed dataset "the earlier host copy could not be copied"
    fi
    # The copy is checked every time. A copy that fails its check is fetched into (the files that match are kept) and checked again.
    if ! out=$(python3 -I demo/dataset.py check "$id_new" "$copy_new" </dev/null 2>&1); then
      log dataset "the host copy $copy_new does not match its manifest: fetching into it"
      out=$(python3 -I demo/dataset.py fetch "$id_new" "$copy_new" </dev/null 2>&1) || update_failed dataset "fetch failed: $(printf '%s\n' "$out" | tail -n 1 | cut -c1-200)"
      out=$(python3 -I demo/dataset.py check "$id_new" "$copy_new" </dev/null 2>&1) || update_failed dataset "the host copy does not match its manifest: $(printf '%s\n' "$out" | tail -n 1 | cut -c1-200)"
    fi
    log dataset "same $new12"
    return 0
  fi
  log dataset "changed ${old12:-none} $new12"
  if [ -d "demo/dataset/$id_old.$old12/upstream" ]; then
    src=demo/dataset/$id_old.$old12
  elif [ -d "demo/dataset/$id_old/upstream" ]; then
    src=demo/dataset/$id_old
  fi
  if [ ! -d "$copy_new" ] && [ -n "$src" ]; then
    { mkdir -p -- "$copy_new" && cp -Rp -- "$src/." "$copy_new/"; } </dev/null >/dev/null 2>&1 || update_failed dataset "the earlier host copy could not be copied"
  fi
  out=$(python3 -I demo/dataset.py fetch "$id_new" "$copy_new" </dev/null 2>&1) || update_failed dataset "fetch failed: $(printf '%s\n' "$out" | tail -n 1 | cut -c1-200)"
  out=$(python3 -I demo/dataset.py check "$id_new" "$copy_new" </dev/null 2>&1) || update_failed dataset "check failed: $(printf '%s\n' "$out" | tail -n 1 | cut -c1-200)"
  log dataset "$(printf '%s\n' "$out" | tail -n 1 | cut -c1-200)"
}

# --- the detached update ---

# demo/state/update.run: pid=, sha= (the staged copy's name), step=, result=running|done|fell-back|failed, reported= (1 once a deploy has
# been told the result), label= and digest= (the package's). Written as one file, mode 600. The runner's output is demo/log/update-run.log.
run_file=$root/demo/state/update.run
run_log=$root/demo/log/update-run.log
run_sha=""
run_label=""
run_digest=""
run_pid=""

# run_field <name>: the value of a line of demo/state/update.run, or nothing.
run_field() { sed -n "s/^$1=//p" "$run_file" 2>/dev/null | head -n 1; }

# run_alive: succeeds when demo/state/update.run names a running deploy-host.sh process.
run_alive() {
  local pid
  pid=$(run_field pid)
  case $pid in '' | *[!0-9]* | 0) return 1 ;; esac
  holder_alive "$pid"
}

# run_write <step> <result> <reported>: demo/state/update.run for this runner (or, with run_pid set, for that process).
run_write() {
  local tmp=$run_file.tmp
  printf 'pid=%s\nsha=%s\nstep=%s\nresult=%s\nreported=%s\nlabel=%s\ndigest=%s\n' "${run_pid:-$$}" "$run_sha" "$1" "$2" "${3:-0}" "$run_label" "$run_digest" > "$tmp" \
    && chmod 600 "$tmp" && mv -f -- "$tmp" "$run_file"
}

# step_update_start <sha12> <wait> <label> <digest>: starts the runner of an update that deploy.sh staged in this copy's folder
# ($HOME/<folder>.update/<sha12>/: deploy-host.sh, tree/ and configure.env), detached (no terminal, its output in
# demo/log/update-run.log), and prints its PID once demo/state/update.run names it. It changes nothing when an earlier runner is alive
# or ended unfinished.
step_update_start() {
  local sha=${1:-} wait=${2:-1200} label=${3:-} digest=${4:-} pid sdir began=$SECONDS
  trap '' PIPE
  enter
  sdir=$(dirname -- "$self")
  case $sha in '' | *[!0-9a-f]*) die "The staged update's name is not a hex name. Nothing was changed." ;; esac
  case $wait in '' | *[!0-9]*) wait=1200 ;; esac
  case $label in '' | *[!A-Za-z0-9._+-]*) die "The label is not a plain label. Nothing was changed." ;; esac
  case $digest in '' | *[!0-9a-f]*) die "The digest is not a hex digest. Nothing was changed." ;; esac
  [ "${sdir##*/}" = "$sha" ] && [ -d "$sdir/tree" ] && [ -f "$sdir/configure.env" ] || die "The staged update is not complete on the host. Nothing was changed."
  if [ "$(run_field result)" = running ]; then
    if run_alive; then die "An update is under way (demo/state/update.run names a live runner). Nothing was changed."; fi
    die "An earlier update did not finish at step $(run_field step): run the update again to close it. Nothing was changed."
  fi
  : > "$run_log" && chmod 600 "$run_log"
  nohup bash "$self" update-run "$sha" "$wait" "$label" "$digest" </dev/null >> "$run_log" 2>&1 &
  pid=$!
  while [ "$(run_field pid)" != "$pid" ]; do
    if ! kill -0 "$pid" 2>/dev/null || [ $((SECONDS - began)) -ge 30 ]; then die "The update's runner did not start."; fi
    /bin/sleep 0.1
  done
  printf '%s\n' "$pid"
}

# step_update_run <sha12> <wait> <label> <digest>: the update, in the background of step_update_start. In order: begin (the hold and the
# copy), sync (the staged tree into the folder), configure (the staged configure.env, then deleted), validate, tag, build, dataset,
# install, label and end. It writes demo/state/update.run at each step. A failed step puts the earlier package back (update_restore):
# result fell-back, or failed when the new package already serves or the files could not be put back.
step_update_run() {
  local sdir rc=0 label_rc=0
  trap '' PIPE
  enter
  run_sha=${1:-}
  run_label=${3:-}
  run_digest=${4:-}
  sdir=$(dirname -- "$self")
  run_write start running
  log update "the update runs detached on the host (process $$, staged $run_sha)"
  run_step() {
    local name=$1 t=$SECONDS r=0
    shift
    run_write "$name" running
    ( "$@" ) || r=$?
    if [ "$r" = 0 ]; then timed "$name" "$t"; fi
    return "$r"
  }
  run_fail() {
    local r=0
    rm -f -- "$sdir/configure.env"
    update_restore || r=$?
    if [ "$r" = 0 ]; then run_write "$1" fell-back; else run_write "$1" failed; fi
    log update "the update ended at step $1: $(run_field result)"
    exit 1
  }
  update_apply() {
    rsync -a --delete $sync_excludes "$sdir/tree/" ./ </dev/null >/dev/null 2>&1 || { log update "the staged tree could not be copied into the folder"; return 1; }
    log sync "the tree for $run_label was copied for the update"
  }
  update_configure() {
    local r=0
    ( step_configure < "$sdir/configure.env" ) || r=$?
    rm -f -- "$sdir/configure.env"
    return "$r"
  }
  if ! run_step begin step_update_begin "${2:-1200}"; then
    rm -f -- "$sdir/configure.env"
    run_write begin failed
    exit 1
  fi
  run_step sync update_apply || run_fail sync
  run_step configure update_configure || run_fail configure
  run_step validate step_validate || run_fail validate
  run_step tag step_update_tag || run_fail tag
  run_step build step_update_build || run_fail build
  run_step dataset step_update_dataset || run_fail dataset
  run_step install step_update_install || run_fail install
  run_step label step_label "$run_label" "$run_digest" || label_rc=$?
  run_step end step_update_end || rc=$?
  if [ "$rc" != 0 ]; then
    run_write end failed
    exit 1
  fi
  if [ "$label_rc" != 0 ]; then
    run_write label failed
    exit 1
  fi
  run_write done done
  log update "the update is done"
}

# step_update_follow <lines>: prints the lines of demo/log/update-run.log after the first <lines>, then one line
# `follow lines=<n> result=<r> step=<s> sha=<name> alive=<0|1> switched=<0|1> reported=<0|1> label=<label> digest=<digest>` (label and
# digest are the package's that the update installs). A final result (done, fell-back, failed) is marked reported once printed.
step_update_follow() {
  local off=${1:-0} n=0 result step sha alive=0 sw=0 reported label digest
  trap '' PIPE
  enter
  case $off in '' | *[!0-9]*) off=0 ;; esac
  if run_alive; then alive=1; fi
  result=$(run_field result)
  step=$(run_field step)
  sha=$(run_field sha)
  reported=$(run_field reported)
  label=$(run_field label)
  digest=$(run_field digest)
  if [ -f "$switched_file" ]; then sw=1; fi
  if [ -f "$run_log" ]; then n=$(wc -l < "$run_log" | tr -d ' '); fi
  if [ "$n" -gt "$off" ]; then sed -n "$((off + 1)),${n}p" "$run_log"; fi
  printf 'follow lines=%s result=%s step=%s sha=%s alive=%s switched=%s reported=%s label=%s digest=%s\n' "$n" "${result:-none}" "${step:-none}" \
    "${sha:-none}" "$alive" "$sw" "${reported:-0}" "${label:-none}" "${digest:-none}"
  case $result in
    done | fell-back | failed)
      if [ "$reported" != 1 ]; then
        run_pid=$(run_field pid)
        run_sha=$sha
        run_label=$label
        run_digest=$digest
        run_write "$step" "$result" 1
      fi
      ;;
  esac
}

# step_update_status: read-only; prints the lines of demo/state/update.run that a deploy needs, and whether the runner is alive and
# whether the new package already serves.
step_update_status() {
  local alive=0 sw=0
  cd -- "$root" 2>/dev/null || exit 0
  if run_alive; then alive=1; fi
  if [ -f "$switched_file" ]; then sw=1; fi
  # The runner's last write comes before its exit, so a state read after a dead answer is final.
  printf 'result=%s\nstep=%s\nsha=%s\nreported=%s\nalive=%s\nswitched=%s\n' "$(run_field result)" "$(run_field step)" "$(run_field sha)" "$(run_field reported)" "$alive" "$sw"
}

# step_update_close: ends an update whose runner died, by what the host shows: when the new package already serves (update.switched,
# or a root .env that names another volume than the copy taken at update-begin) its label is written and the update's end runs
# (exit 3); otherwise the earlier package is put back (exit 0, or 1 when the files could not be put back). An install journal is left
# for the next host check, which finishes or rolls it back.
step_update_close() {
  local result step was now sw=0 rc=0
  trap '' PIPE
  enter
  if run_alive; then die "There is no unfinished update on the host. Nothing was changed."; fi
  result=$(run_field result)
  step=$(run_field step)
  if [ "$result" != running ]; then die "There is no unfinished update on the host. Nothing was changed."; fi
  run_pid=$(run_field pid)
  run_sha=$(run_field sha)
  run_label=$(run_field label)
  run_digest=$(run_field digest)
  log update "unfinished at step ${step:-unknown}: it is closed by what the host shows"
  now=$(env_last "$env_root" DEMO_VOLUME)
  if [ -f "$switched_file" ]; then
    sw=1
  elif [ -f "$env_copy/root.env" ]; then
    was=$(env_last "$env_copy/root.env" DEMO_VOLUME)
    if [ "$was" != "$now" ]; then sw=1; fi
  fi
  if [ "$sw" = 1 ]; then
    printf '%s\n' "$now" > "$switched_file"
    if [ -n "$run_label" ] && [ -n "$run_digest" ]; then ( step_label "$run_label" "$run_digest" ) >/dev/null 2>&1 || log update "the label could not be written"; fi
    ( step_update_end ) >/dev/null 2>&1 || log update "the end of the update did not finish"
    run_write "$step" failed 1
    log update "closed: the new package serves on volume ${now:-unknown}, and its label is written"
    exit 3
  fi
  update_restore || rc=$?
  if [ "$rc" = 0 ]; then
    run_write "$step" fell-back 1
    log update "closed: the host runs the earlier package"
  else
    run_write "$step" failed 1
    log update "closed: the synced files could not be put back"
  fi
  exit "$rc"
}

# --- postcheck, cron, minutes, label ---

post_count() { grep -c ' post-check ' demo/log/host-check.log 2>/dev/null; }

step_postcheck() {
  local before after tries=0 key bad=""
  enter
  before=$(post_count)
  : "${before:=0}"
  : > demo/state/post-check.pending && chmod 600 demo/state/post-check.pending
  while [ "$tries" -lt 3 ]; do
    bash demo/host-check.sh </dev/null
    after=$(post_count)
    : "${after:=0}"
    if [ "$after" -gt "$before" ]; then break; fi
    tries=$((tries + 1))
    if [ "$tries" -lt 3 ]; then sleep 20; fi
  done
  if [ "${after:-0}" -le "$before" ]; then
    log postcheck "the host check logged no post-check in $tries runs"
    exit 1
  fi
  for key in task items heartbeat start instance; do
    if [ -f demo/state/alerts.active ] && grep -qx -- "$key" demo/state/alerts.active; then bad="$bad $key"; fi
  done
  if [ -n "$bad" ]; then
    log postcheck "alerts active:$bad"
    exit 1
  fi
  log postcheck "the host check ran and logged a post-check; no alert is active"
}

# cron_where: the folder as the crontab line writes it ($HOME/<rest> under the home folder).
cron_where() {
  case $root in
    "$HOME"/*) printf '%s' "\$HOME/${root#"$HOME"/}" ;;
    *) printf '%s' "$root" ;;
  esac
}

# read_crontab: sets current to the deploy user's crontab ("" when there is none); dies when it cannot be read.
current=""
read_crontab() {
  local cron_err=$root/demo/state/crontab.err
  if current=$(crontab -l 2>"$cron_err" </dev/null); then
    :
  elif grep -qi 'no crontab' "$cron_err"; then
    current=""
  else
    log cron "crontab -l failed: $(head -n 1 "$cron_err" | tr -cd ' -~' | cut -c1-200)"
    [ -n "$cron_err" ] && rm -f -- "$cron_err"
    die "The crontab could not be read. Nothing was changed."
  fi
  [ -n "$cron_err" ] && rm -f -- "$cron_err"
  return 0
}

# runs_here <line> <where>: succeeds when the crontab line (not a comment) runs the host check of this folder.
runs_here() {
  case $1 in
    [[:space:]]*'#'* | '#'*) return 1 ;;
  esac
  case $1 in
    *demo/host-check.sh*) ;;
    *) return 1 ;;
  esac
  case $1 in
    *"cd \"$2\" &&"* | *"cd \"$root\" &&"*) return 0 ;;
  esac
  return 1
}

step_cron() {
  local src line where tmp
  enter
  src=demo/host-check.cron
  [ -f "$src" ] || die "demo/host-check.cron does not exist."
  line=$(grep -v '^[[:space:]]*#' "$src" | grep -v '^[[:space:]]*$' | head -n 1)
  where=$(cron_where)
  line=${line//\$HOME\/OcuDocket/$where}
  read_crontab
  if printf '%s\n' "$current" | grep -v '^[[:space:]]*#' | grep -F 'demo/host-check.sh' | grep -qF -e "cd \"$where\" &&" -e "cd \"$root\" &&"; then
    log cron "the crontab already runs the host check for this folder"
    return 0
  fi
  tmp=$root/demo/state/crontab.deploy.tmp
  {
    if [ -n "$current" ]; then printf '%s\n' "$current"; fi
    printf '%s\n' "$line"
  } > "$tmp" || die "The crontab file could not be written."
  if crontab "$tmp" </dev/null; then
    [ -n "$tmp" ] && rm -f -- "$tmp"
    log cron "the host check's line is in the crontab for $where"
  else
    [ -n "$tmp" ] && rm -f -- "$tmp"
    log cron "crontab refused the file"
    exit 1
  fi
}

# cron_off: the crontab without the line that runs this folder's host check; every other line stays.
cron_off() {
  local where tmp l n=0
  where=$(cron_where)
  read_crontab
  tmp=$root/demo/state/crontab.deploy.tmp
  : > "$tmp" || die "The crontab file could not be written."
  while IFS= read -r l || [ -n "$l" ]; do
    if runs_here "$l" "$where"; then
      n=$((n + 1))
      continue
    fi
    printf '%s\n' "$l" >> "$tmp"
  done <<EOF2
$current
EOF2
  if [ "$n" = 0 ]; then
    [ -n "$tmp" ] && rm -f -- "$tmp"
    log cron "the crontab has no host check line for this folder; nothing taken out"
    return 0
  fi
  if crontab "$tmp" </dev/null; then
    [ -n "$tmp" ] && rm -f -- "$tmp"
    log cron "the host check's line is out of the crontab"
  else
    [ -n "$tmp" ] && rm -f -- "$tmp"
    log cron "crontab refused the file"
    return 1
  fi
}

step_minutes() {
  local line secs n
  enter
  [ -f "$env_demo" ] || die "demo/.env does not exist."
  line=$(grep -E '^[^ ]+ installed .*seconds=[0-9]+' demo/log/host-check.log 2>/dev/null | tail -n 1)
  if [ -z "$line" ]; then
    log minutes "demo/log/host-check.log has no installed line with seconds=; nothing changed"
    exit 1
  fi
  secs=${line##*seconds=}
  secs=${secs%%[!0-9]*}
  if [ "${#secs}" -gt 9 ]; then secs=999999999; fi
  n=$(((10#$secs + 59) / 60))
  if [ "$n" -lt 2 ]; then n=2; fi
  if [ "$n" -gt 99 ]; then n=99; fi
  env_set "$env_demo" DEMO_INSTALL_MINUTES "$n" || die "demo/.env could not be written."
  docker compose up -d caddy </dev/null >/dev/null 2>&1 || { log minutes "DEMO_INSTALL_MINUTES=$n is written, and docker compose up -d caddy failed"; exit 1; }
  log minutes "DEMO_INSTALL_MINUTES=$n from $secs seconds"
  printf 'DEMO_INSTALL_MINUTES=%s\n' "$n"
}

step_label() {
  local label=${1:-} digest=${2:-} tmp
  enter
  case $label in
    '' | *[!A-Za-z0-9._+-]*) die "The label is not a plain label." ;;
  esac
  case $digest in
    '' | *[!0-9a-f]*) die "The digest is not a hex digest." ;;
  esac
  tmp=$label_file.tmp
  printf 'label=%s\ntime=%s\ndigest=%s\n' "$label" "$(stamp)" "$digest" > "$tmp" && chmod 600 "$tmp" && mv -f -- "$tmp" "$label_file" || die "demo/state/deploy.label could not be written."
  log label "$label $digest"
}

step_log() {
  local action=${1:-note} text
  if [ $# -gt 0 ]; then shift; fi
  enter
  case $action in
    *[!a-z-]*) action=note ;;
  esac
  text=$(printf '%s ' "$@" | tr -cd ' -~')
  log "$action" "$text"
}

main() {
  case $step in
    check) step_check "$@" ;;
    preflight) step_preflight "$@" ;;
    state)
      cd -- "$root" 2>/dev/null || true
      print_state
      ;;
    configure) step_configure ;;
    secret) step_secret "$@" ;;
    home) step_home "$@" ;;
    dataset) step_dataset ;;
    validate) step_validate ;;
    install) step_install "$@" ;;
    update) step_update ;;
    update-begin) step_update_begin "$@" ;;
    update-hold) step_update_hold ;;
    update-tag) step_update_tag ;;
    update-build) step_update_build ;;
    update-install) step_update_install ;;
    update-end) step_update_end ;;
    update-abort) step_update_abort "$@" ;;
    update-start) step_update_start "$@" ;;
    update-run) step_update_run "$@" ;;
    update-follow) step_update_follow "$@" ;;
    update-status) step_update_status ;;
    update-close) step_update_close ;;
    postcheck) step_postcheck ;;
    cron) step_cron ;;
    minutes) step_minutes ;;
    label) step_label "$@" ;;
    log) step_log "$@" ;;
    *)
      echo "usage: bash demo/deploy-host.sh check|preflight|state|configure|secret|home|dataset|validate|install|update|update-begin|update-hold|update-tag|update-build|update-install|update-end|update-abort|postcheck|cron|minutes|label|log|update-start|update-run|update-follow|update-status|update-close" >&2
      exit 2
      ;;
  esac
}
main "$@"
exit $?
