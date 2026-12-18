#!/usr/bin/env bash
# OcuDocket reset: returns the instance to its just-installed state. It writes the flag `restore` into the sibling
# folder on the volume, restarts the container (the before-start command copies the saved copy back in), waits until the
# container is healthy and prints one line. When the restore fails, the container writes a plain message and this script
# prints it and exits 1. It holds no restore logic and is the only writer of that flag.
#
#   ./reset.sh        (or: bash reset.sh, from any folder)
#
# It runs in the shell that macOS ships (bash 3.2). Two overrides exist for the tests only (whole seconds; anything else
# means the default): OCUDOCKET_RESET_POLL, the seconds between two polls (1), and OCUDOCKET_RESET_WAIT, the most it waits (300).
if [ -z "${BASH_VERSION:-}" ]; then
  echo "reset.sh needs bash. Run it as ./reset.sh, or as bash reset.sh." >&2
  exit 1
fi
set -u
# .env and this folder decide the compose project, not values exported in the caller's shell.
unset OCUDOCKET_WEB_PORT COMPOSE_FILE COMPOSE_PROJECT_NAME

secs_of() {
  local value=${!1:-}
  case $value in
    '' | *[!0-9]*) value=$2 ;;
  esac
  if [ "${#value}" -gt 6 ]; then value=$2; fi
  printf '%s' "$((10#$value))"
}
poll=$(secs_of OCUDOCKET_RESET_POLL 1)
max_wait=$(secs_of OCUDOCKET_RESET_WAIT 300)

case $0 in
  */*) here=${0%/*} ;;
  *) here=. ;;
esac
if [ -z "$here" ]; then here=/; fi
CDPATH='' cd -- "$here" || exit 1

die() {
  printf '%s\n' "$@" >&2
  exit 1
}

if ! command -v docker >/dev/null 2>&1 || ! docker compose version >/dev/null 2>&1 </dev/null; then
  die "Docker or Docker Compose is not available. Start Docker, then run ./reset.sh again." \
    "Nothing was changed."
fi

# read_service: sets state and health to the iris service's container state and health ("" when there is no container).
read_service() {
  local line
  state=""
  health=""
  line=$(docker compose ps --all --format '{{.State}} {{.Health}}' iris 2>/dev/null </dev/null) || line=""
  read -r state health <<EOF2
$line
EOF2
}

read_service
if [ "$state" != running ]; then
  die "OcuDocket is not running here, so there is nothing to reset. Start it with ./install.sh, then run ./reset.sh again." \
    "Nothing was changed."
fi
if ! docker compose exec -T iris test -d /durable/ocudocket/saved </dev/null >/dev/null 2>&1; then
  die "OcuDocket has no saved copy yet: the install is not finished. Wait for ./install.sh to end, then run ./reset.sh again." \
    "Nothing was changed."
fi

started=$SECONDS
if ! docker compose exec -T iris sh -c 'printf "restore\n" > /durable/ocudocket/flag.tmp && mv -f /durable/ocudocket/flag.tmp /durable/ocudocket/flag' </dev/null; then
  die "The reset could not be requested." \
    "Nothing was changed. To read the container's log, run:  docker compose logs iris"
fi
if ! docker compose restart iris </dev/null >/dev/null; then
  die "Docker Compose could not restart OcuDocket." \
    "To read the container's log, run:  docker compose logs iris"
fi

while :; do
  read_service
  elapsed=$((SECONDS - started))
  if [ "$state" = running ] && [ "$health" = healthy ]; then
    break
  fi
  if [ "$state" = running ]; then
    # A failure message counts only when it is newer than the flag written above (or the flag is gone): an older one is a
    # leftover that the start about to run removes first.
    failure=$(docker compose exec -T iris sh -c 'cd /durable/ocudocket 2>/dev/null && [ -s failed ] && { [ ! -e flag ] || [ failed -nt flag ]; } && cat failed' 2>/dev/null </dev/null) || failure=""
    if [ -n "$failure" ]; then
      die "$failure" \
        "To read the container's log, run:  docker compose logs iris"
    fi
  fi
  if [ "$elapsed" -ge "$max_wait" ]; then
    die "OcuDocket was not healthy $elapsed s after the reset, the longest this script waits." \
      "To read what is happening, run:  docker compose logs iris"
  fi
  sleep "$poll"
done

echo "OcuDocket is back to its just-installed state ($elapsed s)."
exit 0
