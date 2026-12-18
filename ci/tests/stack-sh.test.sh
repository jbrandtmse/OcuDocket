#!/usr/bin/env bash
# Tier 1, hermetic: ci/stack.sh against a fake docker and a fake tree (its own install.sh and reset.sh). Pins:
#   - the project and folder name from the lane (the folder that holds the script, or OCD_STACK_LANE) and --name; the port: in
#     24000-24999, free (one held by a listener is skipped), not another stack's, pinned first in .env, then COMPOSE_PROFILES= (no Superset);
#   - the printed key=value lines (five: project, dir, port, url and attempt=<n>, the number of install.sh runs: 1 on a first up, 0 on a
#     second up on a healthy stack and on a bare stack, 2 on the retry, which also prints a plain stderr line and the first attempt's
#     lines; info and reload keep four, and a stack with a BI port also prints bi_url=), and a second up on a healthy stack that installs nothing and prints the same port;
#   - an up on a stack that exists but is not healthy: install.sh again in its folder, with no create and no cap wait; the cap: a wait that ends in a plain message naming the projects with nothing created, a wait that ends when a place frees up,
#     and the back-off when a race left more projects than the cap; the install that fails once (run again on a new volume and a new port) and twice (both messages, exit 1, nothing left);
#   - reload: after the build a stale `failed` is removed and the flag `reload` written, then the container is recreated; .env is kept as it was; a build that fails writes no flag and recreates nothing;
#   - restore runs the stack's reset.sh, session runs the lines in the namespace and keeps a byte that is not UTF-8 and the line after it
#     under a UTF-8 locale (DW-30), info, ls;
#   - down --dir never removes the folder, down --name does, a down with neither keeps the folder, and the next up assembles it again;
#   - the source: by default the working tree (changed, staged and untracked files, the user's index untouched), or --ref;
#   - up --bare: no build and no install.sh call, the pinned port alone in .env, the bare compose file and the project name in the environment of every docker call, the cap counted for it, a wait that ends in a plain line and removes the stack when
#     nothing answers, a second up that creates nothing, the refusal of restore and reload (exit 1, nothing run), and session
#     and down that work on it;
#   - DW-596: an install that fails once prints the first attempt's evidence on stderr, read before its project is removed: install.sh's
#     exit code and seconds, its tail, the container's state and health, the container's last log lines, and with a running container the
#     last lines of /durable/ocudocket/log, with every line that holds "password" dropped; the same text is appended to the file
#     OCD_STACK_NOTES names (both attempts' blocks after two failures);
#   - up --env NAME=VALUE (repeatable): the lines follow the port line in .env, on the first path, on the retry path (a new port, the
#     same lines) and on a bare stack, and reload keeps them; a stack that exists keeps its .env, a healthy one at a second up --env and
#     one that is not healthy across a retry on a new port; a name that is not OCUDOCKET_ and capitals, OCUDOCKET_WEB_PORT, a line
#     without a value's equals sign and the option on any command but up are usage errors;
#   - cut: the one-off container of the stack's image that shares the iris container's network namespace and deletes its default route (NET_ADMIN, user 0, ip route del default), then the proof from inside (a connect to a public address must fail with
#     "Network is unreachable"; a connect that succeeds, or fails otherwise, fails the cut) and the web port that must still answer;
#     it prints cut=1, refuses a stack that is not there or does not run, and a route that cannot be deleted;
#   - up --bi (Story 8.5): .env holds the port line, COMPOSE_PROFILES=bi and a BI port line, then the --env lines; the BI port is in
#     24000-24999 and differs from the web port and from every other stack's web and BI port, and a listener on a candidate is
#     skipped; no secret is written (install.sh makes them); info prints bi_url= (and a stack with no BI port prints none); the retry
#     after a failed install pins a new web port and a new BI port and keeps every other line; --bi on a bare stack, on reload and
#     with a value are usage errors; an --env of OCUDOCKET_BI_PORT is a usage error; the retry's BI port is not the first install's;
#     COMPOSE_PROFILES exported in the shell reaches no compose call;
#   - the weather source: every stack's .env ends with OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid (a bare stack's has no
#     such line: its compose file pins it), a first install and its retry both see it, an --env value replaces it when it is empty,
#     a .invalid host, 127.0.0.1 or localhost, and any other address (the real service among them, and one with a backslash or a
#     space) exits 2 with nothing started; reload, and up on a stack that is not healthy, add the pin to a kept .env that names no
#     weather source and keep one that does (empty included);
#   - Story 33.10: OCD_STACK_STARTED gets "<project> <dir>" once for each stack up creates (a retry and a bare stack included) and
#     never for one that exists, healthy or not; disk prints its one line, with ? for a part nothing answers, exit 0; prune does nothing
#     off a GitHub-hosted runner (GITHUB_ACTIONS=true, RUNNER_ENVIRONMENT=github-hosted) and on one prunes the dangling images and the build cache, never with -a; a failed attempt's block holds
#     the LOAD DATA heading, then the count of failed statements and the session's lines, oldest first (all up to 10, otherwise the first 5,
#     "... <n-10> more ..." and the last 5), or none, when the container runs, the session's SQL being constant text;
#   - the usage errors (exit 2), an empty option value among them.
# Needs bash, git and python3 (a listener). Prints one PASS or FAIL line per case.
set -u
# A notes file of a caller (ci/tier.sh or ci/install-tier.sh) is not this test's: a fake retry would append to it. Cases that want
# notes pass OCD_STACK_NOTES to run_stack.
unset OCD_STACK_NOTES

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-stacksh.XXXXXX") || exit 1
listener_pid=""
cleanup() {
  if [ -n "$listener_pid" ]; then
    kill "$listener_pid" 2>/dev/null
    wait "$listener_pid" 2>/dev/null
  fi
  rm -rf "$tmp"
}
trap cleanup EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# A repository stand-in: the script in a folder named like a lane.
repo=$tmp/My_Lane.7
mkdir -p "$repo/ci"
cp "$root/ci/stack.sh" "$repo/ci/stack.sh"

# The fake docker. State lives in $FAKE_DIR: calls (one line per call, with the folder's name), projects (what `compose ls`
# lists), containers ("<id> <created> <project>"), ps-<project> (the line `compose ps` prints), race-clears (present: the first
# `down` removes the oldest foreign container), exec-fails (present: `compose exec` of a shell command fails), build-fails
# (present: `compose build` fails), no-ready (present: an IRIS session prints no answer; it answers only an input that writes "RES ready" and the namespace), web-down
# (present: the web port does not answer), cut-holds-not (present: the connect proof of cut succeeds), cut-other-error (present: it fails with
# another error), run-fails (present: `docker run` fails), bad-byte (present: an IRIS session first prints a byte that is not UTF-8), envs (the compose file and project
# name of every call) and profiles (COMPOSE_PROFILES as every compose call sees it, "unset" when it is not set).
fake=$tmp/fake
mkdir -p "$fake"
cat > "$fake/docker" <<'EOS'
#!/bin/sh
proj=$(basename "$PWD")
printf '%s\n' "$proj $*" >> "$FAKE_DIR/calls"
case "$1 $2" in
  "compose version" | "compose ls") ;;
  compose*) printf '%s\n' "${COMPOSE_FILE:-none} ${COMPOSE_PROJECT_NAME:-none}" >> "$FAKE_DIR/envs"
    printf '%s\n' "${COMPOSE_PROFILES-unset}" >> "$FAKE_DIR/profiles" ;;
esac
case $1 in
  version) echo 29.0.0 ;;
  system)
    [ -f "$FAKE_DIR/df-fails" ] && exit 1
    printf 'Images|1.5GB\nContainers|20MB\nLocal Volumes|3GB\nBuild Cache|2GB\n'
    ;;
  run)
    [ -f "$FAKE_DIR/run-fails" ] && exit 1
    ;;
  ps)
    cut -d' ' -f1 "$FAKE_DIR/containers" 2>/dev/null
    ;;
  inspect)
    [ "$3" = '{{.Image}}' ] && { echo "sha256:fakeimage"; exit 0; }
    shift 3
    for id in "$@"; do grep "^$id " "$FAKE_DIR/containers" | cut -d' ' -f2-; done
    ;;
  compose)
    case $2 in
      version) echo 5.0.0 ;;
      ls)
        case $* in
          *-q*) cat "$FAKE_DIR/projects" 2>/dev/null ;;
          *) echo "NAME STATUS"; sed 's/$/ running(1)/' "$FAKE_DIR/projects" 2>/dev/null ;;
        esac
        ;;
      create)
        n=$(cat "$FAKE_DIR/create-count" 2>/dev/null || echo 0)
        n=$((n + 1))
        echo "$n" > "$FAKE_DIR/create-count"
        grep -qx "$proj" "$FAKE_DIR/projects" 2>/dev/null || echo "$proj" >> "$FAKE_DIR/projects"
        printf 'new%s 2026-12-01T10:00:%02d.000000000Z %s\n' "$n" "$n" "$proj" >> "$FAKE_DIR/containers"
        ;;
      down)
        echo "env $(cat .env 2>/dev/null)" >> "$FAKE_DIR/calls"
        grep -vx "$proj" "$FAKE_DIR/projects" > "$FAKE_DIR/projects.new" 2>/dev/null; mv "$FAKE_DIR/projects.new" "$FAKE_DIR/projects" 2>/dev/null
        grep -v " $proj\$" "$FAKE_DIR/containers" > "$FAKE_DIR/containers.new" 2>/dev/null; mv "$FAKE_DIR/containers.new" "$FAKE_DIR/containers" 2>/dev/null
        if [ -f "$FAKE_DIR/race-clears" ]; then
          rm -f "$FAKE_DIR/race-clears"
          sed '1d' "$FAKE_DIR/containers" > "$FAKE_DIR/containers.new"; mv "$FAKE_DIR/containers.new" "$FAKE_DIR/containers"
        fi
        ;;
      ps)
        case $* in *" -q "*) echo "cid-$proj"; exit 0 ;; esac
        cat "$FAKE_DIR/ps-$proj" 2>/dev/null
        ;;
      logs)
        echo "fake iris log line"
        echo "fake password=x line"
        ;;
      build)
        if [ -f "$FAKE_DIR/build-fails" ]; then echo "build says no"; exit 1; fi
        ;;
      exec)
        case $5 in
          bash)
            if [ -f "$FAKE_DIR/cut-holds-not" ]; then exit 0; fi
            if [ -f "$FAKE_DIR/cut-other-error" ]; then echo "bash: connect: Connection timed out" >&2; exit 1; fi
            echo "bash: connect: Network is unreachable" >&2
            exit 1
            ;;
          iris)
            in=$(cat)
            [ -f "$FAKE_DIR/bad-byte" ] && printf 'x\377\n'
            echo "RES namespace=$9 input=$in"
            case $in in *'%SQL_Diag.Result'*) [ -f "$FAKE_DIR/load-errors" ] && cat "$FAKE_DIR/load-errors"; [ -f "$FAKE_DIR/load-broken" ] || echo "RES end" ;; esac
            [ -f "$FAKE_DIR/no-ready" ] || case $in in *'Write !,"RES ready ",$Namespace'*) echo "RES ready $9" ;; esac
            ;;
          tail)
            echo "fake durable log line"
            echo "fake password=y line"
            ;;
          *)
            [ -f "$FAKE_DIR/exec-fails" ] && exit 1
            case $7 in
              *"df -Pk /durable"*)
                printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/fake 100000000 95500000 4500000 96%% /durable\nMemAvailable:    2048000 kB\n'
                exit 0
                ;;
            esac
            printf '%s\n' "exec-script $7" >> "$FAKE_DIR/calls"
            ;;
        esac
        ;;
    esac
    ;;
esac
exit 0
EOS
chmod +x "$fake/docker"
cat > "$fake/curl" <<'EOS'
#!/bin/sh
if [ -f "$FAKE_DIR/web-down" ]; then printf '000'; else printf '200'; fi
EOS
chmod +x "$fake/curl"

# The fake tree: a compose file with a marker, an install.sh that fails FAKE_INSTALL_FAILS times first, and a reset.sh.
tree=$tmp/tree
mkdir -p "$tree"
printf 'services:\n  iris:\n    build: .\n# marker one\n' > "$tree/docker-compose.yml"
cat > "$tree/install.sh" <<'EOS'
#!/bin/sh
echo "install $(basename "$PWD") $(cat .env)" >> "$FAKE_DIR/calls"
n=$(cat "$FAKE_DIR/install-count" 2>/dev/null || echo 0)
n=$((n + 1))
echo "$n" > "$FAKE_DIR/install-count"
fails=$(cat "$FAKE_DIR/install-fails" 2>/dev/null || echo 0)
echo "Waiting, 5 s so far: container missing"
if [ "$n" -le "$fails" ]; then
  echo "install says no #$n" >&2
  exit 1
fi
echo ready
EOS
cat > "$tree/reset.sh" <<'EOS'
#!/bin/sh
echo "reset $(basename "$PWD")" >> "$FAKE_DIR/calls"
echo "back to its just-installed state"
EOS
chmod +x "$tree/install.sh" "$tree/reset.sh"
tree2=$tmp/tree2
mkdir -p "$tree2"
cp "$tree/install.sh" "$tree/reset.sh" "$tree2/"
printf 'services:\n  iris:\n    build: .\n# marker two\n' > "$tree2/docker-compose.yml"
printf 'new\n' > "$tree2/added-file"

# new_case <name>: a fresh fake state and a fresh stack root; sets state and stacks.
new_case() {
  state=$tmp/$1-state
  stacks=$tmp/$1-stacks
  mkdir -p "$state" "$stacks"
  : > "$state/projects"
  : > "$state/containers"
}

# run_stack [env...] -- <args>: runs the copied stack.sh; sets out and rc (stdout and stderr together) and sout (stdout only).
run_stack() {
  local envs=()
  while [ $# -gt 0 ] && [ "$1" != -- ]; do
    envs+=("$1")
    shift
  done
  shift
  if [ ${#envs[@]} -gt 0 ]; then
    sout=$(cd "$tmp" && env GIT_CEILING_DIRECTORIES="$tmp" FAKE_DIR="$state" OCD_STACK_ROOT="$stacks" OCD_STACK_POLL=1 PATH="$fake:$PATH" "${envs[@]}" bash "$repo/ci/stack.sh" "$@" 2>"$tmp/stderr")
  else
    sout=$(cd "$tmp" && env GIT_CEILING_DIRECTORIES="$tmp" FAKE_DIR="$state" OCD_STACK_ROOT="$stacks" OCD_STACK_POLL=1 PATH="$fake:$PATH" bash "$repo/ci/stack.sh" "$@" 2>"$tmp/stderr")
  fi
  rc=$?
  out="$sout$(cat "$tmp/stderr")"
}

calls() { cat "$state/calls" 2>/dev/null; }
value_of() { printf '%s\n' "$sout" | sed -n "s/^$1=//p" | head -n 1; }

# --- the name, the port, the printed lines ---
new_case up
run_stack -- up --name t --from "$tree"
port=$(value_of port)
if [ "$rc" -eq 0 ] && [ "$(value_of project)" = ocd-my-lane-7-t ] && [ "$(value_of dir)" = "$stacks/ocd-my-lane-7-t" ] \
  && [ "$(value_of url)" = "http://127.0.0.1:$port/ocudocket/api" ] && [ "$(printf '%s\n' "$sout" | wc -l | tr -d ' ')" = 5 ] && [ "$(value_of attempt)" = 1 ] && [ ! -s "$tmp/stderr" ]; then
  pass "up: project and folder ocd-<lane>-<name>, five key=value lines with attempt=1 and nothing on stderr"
else
  fail "up: rc $rc: $out"
fi
if [ "$port" -ge 24000 ] 2>/dev/null && [ "$port" -le 24999 ] && [ "$(cat "$stacks/ocd-my-lane-7-t/.env")" = "$(printf 'OCUDOCKET_WEB_PORT=%s\nCOMPOSE_PROFILES=\nOCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid' "$port")" ]; then
  pass "up: the port is in 24000-24999, the first line of .env, and the empty profile line (no Superset) follows it"
else
  fail "up: port '$port', .env '$(cat "$stacks/ocd-my-lane-7-t/.env" 2>/dev/null)'"
fi
create_line=$(calls | grep -n 'ocd-my-lane-7-t compose create' | head -n 1 | cut -d: -f1)
install_line=$(calls | grep -n '^install ocd-my-lane-7-t' | head -n 1 | cut -d: -f1)
if [ -n "$create_line" ] && [ -n "$install_line" ] && [ "$create_line" -lt "$install_line" ] && [ -f "$stacks/ocd-my-lane-7-t/docker-compose.yml" ]; then
  pass "up: the tree is copied, the containers are created, then install.sh runs in the folder"
else
  fail "up: create at '$create_line', install at '$install_line': $(calls)"
fi
if ! printf '%s' "$out" | grep -q 'Waiting, '; then pass "up: install.sh's progress lines are not printed"; else fail "up: progress lines were printed: $out"; fi

# A second up on a healthy stack installs nothing and prints the same port.
printf 'running healthy\n' > "$state/ps-ocd-my-lane-7-t"
before=$(calls | grep -c 'compose create')
run_stack -- up --name t --from "$tree"
if [ "$rc" -eq 0 ] && [ "$(value_of port)" = "$port" ] && [ "$(value_of attempt)" = 0 ] && [ "$(calls | grep -c 'compose create')" = "$before" ] && [ "$(calls | grep -c '^install ')" = 1 ]; then
  pass "a second up on a healthy stack: nothing created or installed (attempt=0), the same port"
else
  fail "a second up: rc $rc, port '$(value_of port)' (was $port): $out"
fi
run_stack -- info --name t
if [ "$rc" -eq 0 ] && [ "$(value_of port)" = "$port" ] && [ "$(value_of project)" = ocd-my-lane-7-t ] && [ "$(printf '%s\n' "$sout" | wc -l | tr -d ' ')" = 4 ] && [ -z "$(value_of attempt)" ]; then pass "info: prints the same four lines, no attempt="; else fail "info: rc $rc: $out"; fi
run_stack -- info --name nothere
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'There is no stack'; then pass "info: a stack that is not there exits 1 with a plain line"; else fail "info missing: rc $rc: $out"; fi

# An up on a stack that exists but is not healthy installs again in its own folder: no new place under the cap (this stack
# fills it), no create, the same port, and the folder's source kept (new code reaches a stack only through reload).
printf 'exited \n' > "$state/ps-ocd-my-lane-7-t"
before=$(calls | grep -c 'compose create')
run_stack OCD_STACK_CAP=1 OCD_STACK_WAIT=2 OCD_STACK_STARTED="$tmp/started-unhealthy" -- up --name t --from "$tree2"
if [ "$rc" -eq 0 ] && [ "$(value_of port)" = "$port" ] && [ "$(value_of attempt)" = 1 ] && [ "$(calls | grep -c 'compose create')" = "$before" ] \
  && [ "$(calls | grep -c '^install ocd-my-lane-7-t')" = 2 ] && grep -q 'marker one' "$stacks/ocd-my-lane-7-t/docker-compose.yml" && [ ! -s "$tmp/started-unhealthy" ]; then
  pass "up on a stack that is not healthy: install.sh runs again in its folder, no create, no cap wait, the same port and source, no OCD_STACK_STARTED line"
else
  fail "up on a stack that is not healthy: rc $rc, port '$(value_of port)' (was $port): $out"
fi

# The lane from OCD_STACK_LANE.
new_case lane
run_stack OCD_STACK_LANE='Foo_Bar' -- up --from "$tree"
if [ "$rc" -eq 0 ] && [ "$(value_of project)" = ocd-foo-bar ]; then pass "the lane from OCD_STACK_LANE, lowercase [a-z0-9-]"; else fail "lane: rc $rc: $out"; fi

# A port held by a listener is skipped, and so is another stack's port.
new_case port
# Three free ports in a row, so that a stack already running on this machine cannot change the answer.
base=""
for b in 24850 24750 24650 24550 24450 24350 24250 24150; do
  if python3 - "$b" <<'PY'
import socket, sys
b = int(sys.argv[1])
for p in (b, b + 1, b + 2):
    s = socket.socket()
    s.settimeout(1)
    if s.connect_ex(("127.0.0.1", p)) == 0:
        sys.exit(1)
sys.exit(0)
PY
  then
    base=$b
    break
  fi
done
python3 - "${base:-24850}" <<'PY' &
import socket, sys, time
s = socket.socket()
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
try:
    s.bind(("127.0.0.1", int(sys.argv[1])))
    s.listen(5)
    time.sleep(60)
except OSError:
    pass
PY
listener_pid=$!
sleep 1
if [ -n "$base" ] && python3 - "$base" <<'PY'
import socket, sys
s = socket.socket()
s.settimeout(1)
sys.exit(0 if s.connect_ex(("127.0.0.1", int(sys.argv[1]))) == 0 else 1)
PY
then
  run_stack OCD_STACK_PORT_START=$((base - 24000)) -- up --name a --from "$tree"
  pa=$(value_of port)
  run_stack OCD_STACK_PORT_START=$((base - 24000 + 1)) -- up --name b --from "$tree"
  pb=$(value_of port)
  if [ "$pa" = $((base + 1)) ] && [ "$pb" = $((base + 2)) ]; then
    pass "port: a port with a listener is skipped, and a port that another stack pinned is skipped"
  else
    fail "port: first $pa, second $pb (wanted $((base + 1)) and $((base + 2)))"
  fi
else
  echo "SKIP port: no three free ports in a row could be held here"
fi
kill "$listener_pid" 2>/dev/null
wait "$listener_pid" 2>/dev/null
listener_pid=""

# --- the cap ---
new_case cap
printf 'ocd-a\nocd-b\nocd-c\nocd-d\n' > "$state/projects"
run_stack OCD_STACK_WAIT=2 -- up --name x --from "$tree"
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'no place for a new stack' && printf '%s' "$out" | grep -q 'ocd-a ocd-b ocd-c ocd-d' \
  && ! calls | grep -q 'compose create' && [ ! -e "$stacks/ocd-my-lane-7-x" ] && ! calls | grep -q '^install '; then
  pass "cap: at the cap the wait times out with a plain line naming the projects, nothing created, exit 1"
else
  fail "cap: rc $rc: $out / $(calls)"
fi
new_case capfree
printf 'ocd-a\nocd-b\nocd-c\nocd-d\n' > "$state/projects"
( sleep 1; printf 'ocd-a\n' > "$state/projects" ) &
freer=$!
run_stack OCD_STACK_WAIT=30 -- up --name x --from "$tree"
wait "$freer" 2>/dev/null
if [ "$rc" -eq 0 ] && calls | grep -q 'compose create'; then pass "cap: the wait ends when a place frees up"; else fail "cap free: rc $rc: $out"; fi
new_case capcount
printf 'ocd-a\nocd-b\nocd-c\n' > "$state/projects"
run_stack OCD_STACK_CAP=3 OCD_STACK_WAIT=1 -- up --name x --from "$tree"
if [ "$rc" -eq 1 ] && ! calls | grep -q 'compose create'; then pass "cap: OCD_STACK_CAP sets the number"; else fail "cap count: rc $rc: $out"; fi

# The race: the count passed, but four older stacks exist, so the new one is the fifth. It gives its place back and tries again.
new_case race
printf 'ocd-a\nocd-b\nocd-c\n' > "$state/projects"
printf 'o1 2026-11-30T10:00:00.000000000Z ocd-a\no2 2026-11-30T10:00:01.000000000Z ocd-b\no3 2026-11-30T10:00:02.000000000Z ocd-c\no4 2026-11-30T10:00:03.000000000Z ocd-z\n' > "$state/containers"
: > "$state/race-clears"
run_stack OCD_STACK_WAIT=30 -- up --name r --from "$tree"
creates=$(calls | grep -c 'compose create')
downs=$(calls | grep -c 'compose down')
if [ "$rc" -eq 0 ] && [ "$creates" = 2 ] && [ "$downs" = 1 ] && [ "$(calls | grep -c '^install ')" = 1 ]; then
  pass "race: ranked above the cap, the stack removes its project, waits and creates it again (2 creates, 1 down)"
else
  fail "race: rc $rc, creates $creates, downs $downs: $out / $(calls)"
fi

# --- up --bi: Superset's profile and a second port ---

# Four free ports in a row (a stack already running on this machine cannot change the answer).
bibase=""
for b in 24860 24760 24660 24560 24460 24360 24260 24160; do
  if python3 - "$b" <<'PY'
import socket, sys
b = int(sys.argv[1])
for p in (b, b + 1, b + 2, b + 3):
    s = socket.socket()
    s.settimeout(1)
    if s.connect_ex(("127.0.0.1", p)) == 0:
        sys.exit(1)
sys.exit(0)
PY
  then
    bibase=$b
    break
  fi
done
if [ -z "$bibase" ]; then bibase=24860; fi
new_case bi
# Another stack pins the first two ports of the run, as its web port and its BI port: both are taken.
mkdir -p "$stacks/ocd-other"
printf 'OCUDOCKET_WEB_PORT=%s\nCOMPOSE_PROFILES=bi\nOCUDOCKET_BI_PORT=%s\n' "$bibase" "$((bibase + 1))" > "$stacks/ocd-other/.env"
run_stack OCD_STACK_PORT_START=$((bibase - 24000)) -- up --bi --name s --from "$tree" --env OCUDOCKET_AS_OF=2026-12-14
bidir=$stacks/ocd-my-lane-7-s
if [ "$rc" -eq 0 ] && [ "$(cat "$bidir/.env")" = "$(printf 'OCUDOCKET_WEB_PORT=%s\nCOMPOSE_PROFILES=bi\nOCUDOCKET_BI_PORT=%s\nOCUDOCKET_AS_OF=2026-12-14\nOCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid' "$((bibase + 2))" "$((bibase + 3))")" ]; then
  pass "up --bi: .env holds the web port, COMPOSE_PROFILES=bi, a BI port distinct from every pinned web and BI port (another stack's two were skipped), then the --env lines"
else
  fail "up --bi: rc $rc, .env '$(cat "$bidir/.env" 2>/dev/null)' (wanted web $((bibase + 2)), BI $((bibase + 3))): $out"
fi
if [ "$(value_of bi_url)" = "http://127.0.0.1:$((bibase + 3))/" ] && [ "$(value_of port)" = "$((bibase + 2))" ]; then
  pass "up --bi: the printed lines hold bi_url= with the BI port beside port= and url="
else
  fail "up --bi: bi_url '$(value_of bi_url)', port '$(value_of port)': $out"
fi
run_stack -- info --name s
if [ "$rc" -eq 0 ] && [ "$(value_of bi_url)" = "http://127.0.0.1:$((bibase + 3))/" ]; then pass "info: a stack with a BI port prints bi_url="; else fail "info (bi): rc $rc: $out"; fi
if ! grep -qE 'SUPERSET|OCUDOCKET_BI_PASSWORD' "$bidir/.env"; then pass "up --bi: stack.sh writes no secret into .env (install.sh makes them)"; else fail "up --bi: .env holds a secret name"; fi
new_case bioff
run_stack -- up --name p --from "$tree"
if [ "$rc" -eq 0 ] && [ -z "$(value_of bi_url)" ] && ! grep -q 'BI_PORT' "$stacks/ocd-my-lane-7-p/.env" && grep -qx 'COMPOSE_PROFILES=' "$stacks/ocd-my-lane-7-p/.env"; then
  pass "up without --bi: COMPOSE_PROFILES= and no BI port line, and no bi_url= line"
else
  fail "up without --bi: rc $rc, .env '$(cat "$stacks/ocd-my-lane-7-p/.env" 2>/dev/null)': $out"
fi
# The retry after a failed install: a new web port and a new BI port, and every other line (the profile and the --env line) kept.
new_case biretry
printf '1\n' > "$state/install-fails"
run_stack -- up --bi --name y --from "$tree" --env OCUDOCKET_AS_OF=2026-12-14
envs_seen=$(calls | sed -n 's/^install ocd-my-lane-7-y OCUDOCKET_WEB_PORT=//p' | tr '\n' ' ')
new_web=$(sed -n 's/^OCUDOCKET_WEB_PORT=//p' "$stacks/ocd-my-lane-7-y/.env")
new_bi=$(sed -n 's/^OCUDOCKET_BI_PORT=//p' "$stacks/ocd-my-lane-7-y/.env")
first_bi=$(calls | sed -n 's/^OCUDOCKET_BI_PORT=//p' | head -n 1)
set -- $envs_seen
if [ "$rc" -eq 0 ] && [ "$#" = 2 ] && [ "$1" != "$2" ] && [ "$new_web" = "$2" ] && [ -n "$new_bi" ] && [ "$new_bi" != "$new_web" ] \
  && [ -n "$first_bi" ] && [ "$new_bi" != "$first_bi" ] \
  && [ "$(grep -c '^OCUDOCKET_BI_PORT=' "$stacks/ocd-my-lane-7-y/.env")" = 1 ] && grep -qx 'COMPOSE_PROFILES=bi' "$stacks/ocd-my-lane-7-y/.env" \
  && grep -qx 'OCUDOCKET_AS_OF=2026-12-14' "$stacks/ocd-my-lane-7-y/.env" && [ "$(value_of bi_url)" = "http://127.0.0.1:$new_bi/" ]; then
  pass "up --bi retry: the new .env holds a new web port, a new BI port (not the first install's), the profile and the --env line, and bi_url= names the new BI port"
else
  fail "up --bi retry: rc $rc, installs saw '$envs_seen', first BI port '$first_bi', .env '$(cat "$stacks/ocd-my-lane-7-y/.env" 2>/dev/null)': $out"
fi
# COMPOSE_PROFILES exported in the caller's shell never reaches docker compose: the stack's .env decides the profiles.
new_case biexported
run_stack COMPOSE_PROFILES=bi -- up --name x --from "$tree"
if [ "$rc" -eq 0 ] && [ -s "$state/profiles" ] && [ "$(sort -u "$state/profiles")" = unset ] && grep -qx 'COMPOSE_PROFILES=' "$stacks/ocd-my-lane-7-x/.env"; then
  pass "up with COMPOSE_PROFILES=bi exported: no compose call sees it, and the stack's .env keeps COMPOSE_PROFILES="
else
  fail "up with COMPOSE_PROFILES=bi exported: rc $rc, compose saw '$(sort -u "$state/profiles" 2>/dev/null | tr '\n' ' ')': $out"
fi

# --- the install that fails ---
new_case retry
printf '1\n' > "$state/install-fails"
printf 'exited \n' > "$state/ps-ocd-my-lane-7-y"
run_stack OCD_STACK_NOTES="$tmp/notes-retry" -- up --name y --from "$tree"
ports=$(calls | sed -n 's/^install ocd-my-lane-7-y OCUDOCKET_WEB_PORT=//p' | tr '\n' ' ')
set -- $ports
if [ "$rc" -eq 0 ] && [ "$#" = 2 ] && [ "$1" != "$2" ] && [ "$(value_of port)" = "$2" ] && calls | grep -q 'compose down -v$' && ! calls | grep -q 'compose down -v --rmi'; then
  pass "retry: a failed install is run again on a new volume and a new port (ports $1, then $2)"
else
  fail "retry: rc $rc, ports '$ports': $out / $(calls)"
fi
if [ "$(value_of attempt)" = 2 ] && [ "$(printf '%s\n' "$sout" | wc -l | tr -d ' ')" = 5 ] \
  && grep -qF "The install failed on its first attempt and passed on its second, on a new volume and port $(value_of port) (project ocd-my-lane-7-y). First attempt:" "$tmp/stderr" \
  && grep -q 'install says no #1' "$tmp/stderr" && ! grep -q 'install says no #2' "$tmp/stderr"; then
  pass "retry: a pass on the second attempt prints attempt=2 and, on stderr, the plain line with the first attempt's lines"
else
  fail "retry: attempt '$(value_of attempt)', stderr: $(cat "$tmp/stderr")"
fi
# DW-596: the first attempt's evidence is read before its project is removed: the exit code and seconds, the 8-line tail, the
# container's state, its log line (the password line dropped), and the same block in the notes file.
if grep -q '^install.sh exited 1 after [0-9]* s$' "$tmp/stderr" && grep -qx 'Container: state exited, health none' "$tmp/stderr" \
  && grep -qx 'fake iris log line' "$tmp/stderr" && ! grep -qi 'password' "$tmp/stderr" && ! grep -q '/durable/ocudocket/log' "$tmp/stderr" \
  && [ "$(cat "$tmp/notes-retry")" = "$(cat "$tmp/stderr")" ]; then
  pass "retry: stderr and the notes file hold the first attempt's exit code and seconds, the tail, state exited, and the container log line, with the password line dropped"
else
  fail "retry: the first attempt's evidence: stderr '$(cat "$tmp/stderr")', notes '$(cat "$tmp/notes-retry" 2>/dev/null)'"
fi
# The evidence is taken before the project is removed: the logs call comes before the first down.
if [ "$(calls | grep -n 'compose logs' | head -n 1 | cut -d: -f1)" -lt "$(calls | grep -n 'compose down' | head -n 1 | cut -d: -f1)" ]; then
  pass "retry: the container's log is read before the first attempt's project is removed"
else
  fail "retry: the log was read after the project's removal: $(calls)"
fi
# A running container also gives the last lines of the install's own log.
new_case retryrun
printf '1\n' > "$state/install-fails"
printf 'running healthy\n' > "$state/ps-ocd-my-lane-7-y"
run_stack OCD_STACK_NOTES="$tmp/notes-retryrun" -- up --name y --from "$tree"
if grep -qx '/durable/ocudocket/log, last 20 lines:' "$tmp/stderr" && grep -qx 'fake durable log line' "$tmp/stderr" && ! grep -qi 'password' "$tmp/stderr" \
  && grep -qx 'Container: state running, health healthy' "$tmp/stderr"; then
  pass "retry: a running container adds the last lines of /durable/ocudocket/log, the password line dropped"
else
  fail "retry: a running container's evidence: $(cat "$tmp/stderr")"
fi
new_case twice
printf '2\n' > "$state/install-fails"
printf 'exited \n' > "$state/ps-ocd-my-lane-7-z"
run_stack OCD_STACK_NOTES="$tmp/notes-twice" -- up --name z --from "$tree"
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'install says no #1' && printf '%s' "$out" | grep -q 'install says no #2' \
  && calls | grep -q 'compose down -v --rmi local' && [ ! -e "$stacks/ocd-my-lane-7-z" ] && [ "$(calls | grep -c '^install ')" = 2 ]; then
  pass "retry: a second failure prints both messages, removes the project and the folder, exit 1"
else
  fail "twice: rc $rc: $out / $(calls)"
fi
if [ "$(grep -c '^install.sh exited 1 after [0-9]* s$' "$tmp/stderr")" = 2 ] && [ "$(grep -c '^install.sh exited 1 after [0-9]* s$' "$tmp/notes-twice")" = 2 ] \
  && grep -q 'install says no #1' "$tmp/notes-twice" && grep -q 'install says no #2' "$tmp/notes-twice" && ! grep -qi password "$tmp/notes-twice" \
  && grep -qx 'The install failed twice, each time on a new volume (project ocd-my-lane-7-z).' "$tmp/notes-twice"; then
  pass "twice: both attempts' blocks are on stderr and in the notes file, under a line that names the project"
else
  fail "twice: stderr '$(cat "$tmp/stderr")', notes '$(cat "$tmp/notes-twice" 2>/dev/null)'"
fi

# --- up --env: extra lines of .env, after the port line ---
new_case env
run_stack -- up --name e --env OCUDOCKET_AS_OF=2026-12-14 --env OCUDOCKET_ZZ_TEST=a=b --from "$tree"
eport=$(value_of port)
edir=$stacks/ocd-my-lane-7-e
if [ "$rc" -eq 0 ] && [ "$(cat "$edir/.env")" = "$(printf 'OCUDOCKET_WEB_PORT=%s\nCOMPOSE_PROFILES=\nOCUDOCKET_AS_OF=2026-12-14\nOCUDOCKET_ZZ_TEST=a=b\nOCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid' "$eport")" ] \
  && calls | grep -q '^OCUDOCKET_AS_OF=2026-12-14$'; then
  pass "up --env: the lines follow the port line in .env, in the order given, and install.sh sees them"
else
  fail "up --env: rc $rc, .env '$(cat "$edir/.env" 2>/dev/null)': $out"
fi
run_stack -- reload --name e --from "$tree2"
if [ "$rc" -eq 0 ] && [ "$(cat "$edir/.env")" = "$(printf 'OCUDOCKET_WEB_PORT=%s\nCOMPOSE_PROFILES=\nOCUDOCKET_AS_OF=2026-12-14\nOCUDOCKET_ZZ_TEST=a=b\nOCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid' "$eport")" ]; then
  pass "up --env: a reload keeps the lines"
else
  fail "up --env then reload: rc $rc, .env '$(cat "$edir/.env" 2>/dev/null)': $out"
fi
new_case envretry
printf '1\n' > "$state/install-fails"
run_stack -- up --name r --env OCUDOCKET_AS_OF=2026-12-14 --from "$tree"
rport=$(value_of port)
if [ "$rc" -eq 0 ] && [ "$(calls | grep -c '^install ')" = 2 ] && [ "$(cat "$stacks/ocd-my-lane-7-r/.env")" = "$(printf 'OCUDOCKET_WEB_PORT=%s\nCOMPOSE_PROFILES=\nOCUDOCKET_AS_OF=2026-12-14\nOCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid' "$rport")" ] \
  && calls | grep -q '^OCUDOCKET_AS_OF=2026-12-14$'; then
  pass "up --env: after a failed install the new .env holds the new port and the same lines"
else
  fail "up --env on the retry path: rc $rc, .env '$(cat "$stacks/ocd-my-lane-7-r/.env" 2>/dev/null)': $out / $(calls)"
fi
new_case envbare
run_stack -- up --bare --name b --env OCUDOCKET_AS_OF=2026-12-14 --from "$tree"
bport=$(value_of port)
if [ "$rc" -eq 0 ] && [ "$(cat "$stacks/ocd-my-lane-7-b/.env")" = "$(printf 'OCUDOCKET_WEB_PORT=%s\nOCUDOCKET_AS_OF=2026-12-14' "$bport")" ]; then
  pass "up --bare --env: the lines follow the port line in .env"
else
  fail "up --bare --env: rc $rc, .env '$(cat "$stacks/ocd-my-lane-7-b/.env" 2>/dev/null)': $out"
fi
new_case envnone
run_stack -- up --name n --from "$tree"
if [ "$rc" -eq 0 ] && [ "$(wc -l < "$stacks/ocd-my-lane-7-n/.env" | tr -d ' ')" = 3 ]; then pass "up without --env: .env holds the port line, the empty profile line and the weather pin"; else fail "up without --env: .env '$(cat "$stacks/ocd-my-lane-7-n/.env" 2>/dev/null)'"; fi
# The weather source: every stack's .env carries the pin unless --env gives the variable; only hermetic values are accepted.
new_case weatherallowed
wn=0
for wvalue in "" "https://x.invalid/p" "http://127.0.0.1:9/zz" "HTTP://LocalHost:8080"; do
  wn=$((wn + 1))
  run_stack -- up --name "wa$wn" --env "OCUDOCKET_WEATHER_SOURCE=$wvalue" --from "$tree"
  if [ "$rc" -eq 0 ] && [ "$(grep -c '^OCUDOCKET_WEATHER_SOURCE=' "$stacks/ocd-my-lane-7-wa$wn/.env")" = 1 ] \
    && [ "$(sed -n 's/^OCUDOCKET_WEATHER_SOURCE=//p' "$stacks/ocd-my-lane-7-wa$wn/.env")" = "$wvalue" ]; then
    pass "up --env OCUDOCKET_WEATHER_SOURCE='$wvalue': accepted, that value only and no pin line"
  else
    fail "up --env OCUDOCKET_WEATHER_SOURCE='$wvalue': rc $rc, .env '$(cat "$stacks/ocd-my-lane-7-wa$wn/.env" 2>/dev/null)': $out"
  fi
done
new_case weatherrefused
wn=0
for wvalue in "https://api.weather.gov" "https://api.weather.gov/" "ftp://x.invalid" "https://example.com" "https://x.invalid@api.weather.gov/p" "https://api.weather.gov#x.invalid" "x.invalid" "https://.invalid.example.com" "https://api.weather.gov\\.invalid" "http://api.weather.gov\\@localhost/" "https://api.weather.gov .invalid"; do
  wn=$((wn + 1))
  run_stack -- up --name "wr$wn" --env "OCUDOCKET_WEATHER_SOURCE=$wvalue" --from "$tree"
  if [ "$rc" -eq 2 ] && printf '%s' "$out" | grep -q 'OCUDOCKET_WEATHER_SOURCE' && printf '%s' "$out" | grep -q '\.invalid' && [ -z "$(calls)" ] && [ -z "$(ls "$stacks")" ]; then
    pass "up --env OCUDOCKET_WEATHER_SOURCE='$wvalue': refused with exit 2 and a plain line, nothing assembled or started"
  else
    fail "up --env OCUDOCKET_WEATHER_SOURCE='$wvalue': rc $rc, stacks '$(ls "$stacks" 2>/dev/null | tr '\n' ' ')': $out"
  fi
done
new_case weatherbare
run_stack -- up --bare --name wb --from "$tree"
if [ "$rc" -eq 0 ] && ! grep -q 'WEATHER' "$stacks/ocd-my-lane-7-wb/.env"; then pass "up --bare: .env holds no weather line (ci/bare-compose.yml pins the container)"; else fail "up --bare: .env '$(cat "$stacks/ocd-my-lane-7-wb/.env" 2>/dev/null)'"; fi
new_case weatherbi
run_stack -- up --bi --name wi --from "$tree"
if [ "$rc" -eq 0 ] && [ "$(tail -n 1 "$stacks/ocd-my-lane-7-wi/.env")" = "OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid" ]; then pass "up --bi: .env ends with the weather pin"; else fail "up --bi: .env '$(cat "$stacks/ocd-my-lane-7-wi/.env" 2>/dev/null)'"; fi
new_case weatherretry
printf '1\n' > "$state/install-fails"
run_stack -- up --name wy --from "$tree"
if [ "$rc" -eq 0 ] && [ "$(calls | grep -c '^install ')" = 2 ] && [ "$(grep -c '^OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid$' "$stacks/ocd-my-lane-7-wy/.env")" = 1 ] \
  && [ "$(calls | grep -c '^OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid$')" -ge 2 ]; then
  pass "up: after a failed install the retry keeps the one weather pin line, and both installs saw it"
else
  fail "up retry: rc $rc, .env '$(cat "$stacks/ocd-my-lane-7-wy/.env" 2>/dev/null)': $out"
fi
# A stack started before the pin existed (its .env names no weather source) gets the pin when it is installed again in place:
# by reload, and by up on a stack that is not healthy. A weather line that is there (here empty) is kept.
new_case weatherold
pinline=OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid
for how in reload up; do
  run_stack -- up --name "o$how" --from "$tree"
  odir=$stacks/ocd-my-lane-7-o$how
  grep -v '^OCUDOCKET_WEATHER_SOURCE=' "$odir/.env" > "$odir/.env.old" && mv "$odir/.env.old" "$odir/.env"
  : > "$state/calls"
  if [ "$how" = reload ]; then run_stack -- reload --name "o$how" --from "$tree2"; else run_stack -- up --name "o$how" --from "$tree"; fi
  if [ "$rc" -eq 0 ] && [ "$(grep -c '^OCUDOCKET_WEATHER_SOURCE=' "$odir/.env")" = 1 ] && [ "$(tail -n 1 "$odir/.env")" = "$pinline" ] && calls | grep -qx "$pinline"; then
    pass "$how of a stack whose .env names no weather source: the pin line is added and install.sh sees it"
  else
    fail "$how of a stack whose .env names no weather source: rc $rc, .env '$(cat "$odir/.env" 2>/dev/null)': $out"
  fi
done
run_stack -- up --name oe --env OCUDOCKET_WEATHER_SOURCE= --from "$tree"
run_stack -- reload --name oe --from "$tree2"
if [ "$rc" -eq 0 ] && [ "$(grep -c '^OCUDOCKET_WEATHER_SOURCE=' "$stacks/ocd-my-lane-7-oe/.env")" = 1 ] && grep -qx 'OCUDOCKET_WEATHER_SOURCE=' "$stacks/ocd-my-lane-7-oe/.env"; then
  pass "reload of a stack whose .env holds OCUDOCKET_WEATHER_SOURCE= keeps that line and adds no pin"
else
  fail "reload of a stack with an empty weather line: rc $rc, .env '$(cat "$stacks/ocd-my-lane-7-oe/.env" 2>/dev/null)': $out"
fi
new_case envkeep
run_stack -- up --name k --env OCUDOCKET_AS_OF=2026-12-14 --from "$tree"
kdir=$stacks/ocd-my-lane-7-k
printf 'running healthy\n' > "$state/ps-ocd-my-lane-7-k"
run_stack -- up --name k --env OCUDOCKET_ZZ_TEST=1 --from "$tree"
kport=$(value_of port)
if [ "$rc" -eq 0 ] && [ "$(cat "$kdir/.env")" = "$(printf 'OCUDOCKET_WEB_PORT=%s\nCOMPOSE_PROFILES=\nOCUDOCKET_AS_OF=2026-12-14\nOCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid' "$kport")" ]; then
  pass "up --env on a healthy stack: the stack keeps the .env it has"
else
  fail "up --env on a healthy stack: rc $rc, .env '$(cat "$kdir/.env" 2>/dev/null)': $out"
fi
printf 'exited \n' > "$state/ps-ocd-my-lane-7-k"
printf '2\n' > "$state/install-fails"
run_stack -- up --name k --from "$tree"
kport2=$(value_of port)
if [ "$rc" -eq 0 ] && [ "$(calls | grep -c '^install ocd-my-lane-7-k')" = 3 ] && [ "$kport2" != "$kport" ] \
  && [ "$(cat "$kdir/.env")" = "$(printf 'OCUDOCKET_WEB_PORT=%s\nCOMPOSE_PROFILES=\nOCUDOCKET_AS_OF=2026-12-14\nOCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid' "$kport2")" ]; then
  pass "up on a stack that is not healthy: after a failed install in its folder, the new .env holds the new port and the stack's own lines"
else
  fail "up on a stack that is not healthy, retry: rc $rc, .env '$(cat "$kdir/.env" 2>/dev/null)': $out / $(calls)"
fi

# --- reload and restore ---
new_case reload
run_stack -- up --name w --from "$tree"
port=$(value_of port)
: > "$state/calls"
printf 'OCUDOCKET_AS_OF=2026-12-14\n' >> "$stacks/ocd-my-lane-7-w/.env"
printf 'OCUDOCKET_WEB_PORT=1\n' > "$tree2/.env"
run_stack -- reload --name w --from "$tree2"
rm -f "$tree2/.env"
b=$(calls | grep -n 'compose build' | head -n 1 | cut -d: -f1)
e=$(calls | grep -n '^exec-script' | head -n 1 | cut -d: -f1)
r=$(calls | grep -n 'compose up -d --force-recreate --no-build' | head -n 1 | cut -d: -f1)
i=$(calls | grep -n '^install ' | head -n 1 | cut -d: -f1)
if [ "$rc" -eq 0 ] && [ -n "$b" ] && [ -n "$e" ] && [ -n "$r" ] && [ -n "$i" ] && [ "$b" -lt "$e" ] && [ "$e" -lt "$r" ] && [ "$r" -lt "$i" ] \
  && calls | grep '^exec-script' | grep -q 'reload' && calls | grep '^exec-script' | grep -q '/durable/ocudocket/flag' \
  && calls | grep '^exec-script' | grep -q '^exec-script rm -f /durable/ocudocket/failed; '; then
  pass "reload: build, then a stale failed is removed and the flag reload is written, then the container is recreated, then install.sh waits"
else
  fail "reload: rc $rc, build $b, flag $e, recreate $r, install $i: $out / $(calls)"
fi
stack_dir=$stacks/ocd-my-lane-7-w
if grep -q 'marker two' "$stack_dir/docker-compose.yml" && [ -f "$stack_dir/added-file" ] \
  && [ "$(cat "$stack_dir/.env")" = "$(printf 'OCUDOCKET_WEB_PORT=%s\nCOMPOSE_PROFILES=\nOCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid\nOCUDOCKET_AS_OF=2026-12-14' "$port")" ] && [ "$(value_of port)" = "$port" ]; then
  pass "reload: the new source is in the folder, and .env is kept as it was (the pinned port and a line added to it)"
else
  fail "reload: folder holds '$(ls "$stack_dir" | tr '\n' ' ')', .env '$(cat "$stack_dir/.env")', port $port"
fi
# reload shares print_info with up and info: it keeps the four lines, and attempt= belongs to up alone (DW-192).
if [ "$(printf '%s\n' "$sout" | wc -l | tr -d ' ')" = 4 ] && [ -n "$(value_of project)" ] && [ -n "$(value_of url)" ] && [ -z "$(value_of attempt)" ]; then
  pass "reload: prints the same four key=value lines and no attempt="
else
  fail "reload: expected four lines and no attempt=, got: $sout"
fi
: > "$state/calls"
touch "$state/exec-fails"
run_stack -- reload --name w --from "$tree2"
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'could not be requested' && ! calls | grep -q 'force-recreate'; then
  pass "reload: when the flag cannot be written, nothing is recreated and the exit is 1"
else
  fail "reload flag fails: rc $rc: $out / $(calls)"
fi
rm -f "$state/exec-fails"
: > "$state/calls"
touch "$state/build-fails"
run_stack -- reload --name w --from "$tree2"
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'could not be built' && ! calls | grep -q '^exec-script' && ! calls | grep -q 'force-recreate'; then
  pass "reload: when the image cannot be built, no flag is written, nothing is recreated and the exit is 1"
else
  fail "reload build fails: rc $rc: $out / $(calls)"
fi
rm -f "$state/build-fails"
: > "$state/calls"
run_stack -- restore --name w
if [ "$rc" -eq 0 ] && calls | grep -q '^reset ocd-my-lane-7-w'; then pass "restore: runs reset.sh in the stack's folder"; else fail "restore: rc $rc: $out / $(calls)"; fi
run_stack -- session --name w SC <<'EOF'
Write 1
EOF
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q 'RES namespace=SC input=Write 1'; then pass "session: the lines on stdin run in the namespace and the output is printed"; else fail "session: rc $rc: $out"; fi
run_stack -- ls
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q 'ocd-my-lane-7-w'; then pass "ls: lists the ocd-* projects"; else fail "ls: rc $rc: $out"; fi

# --- down ---
run_stack -- down --dir "$stack_dir"
if [ "$rc" -eq 0 ] && [ -d "$stack_dir" ] && calls | grep -q 'compose down -v --rmi local'; then
  pass "down --dir: the project is removed and the folder is never removed"
else
  fail "down --dir: rc $rc, folder $([ -d "$stack_dir" ] && echo kept || echo gone)"
fi
run_stack -- down --name w
if [ "$rc" -eq 0 ] && [ ! -e "$stack_dir" ]; then pass "down --name: the folder goes too"; else fail "down --name: rc $rc, folder $([ -d "$stack_dir" ] && echo kept || echo gone)"; fi
new_case plain
run_stack -- up --from "$tree"
run_stack -- down
if [ "$rc" -eq 0 ] && [ -d "$stacks/ocd-my-lane-7" ] && ! grep -qx ocd-my-lane-7 "$state/projects"; then pass "down with no name: the project goes, the lane's folder stays"; else fail "down, no name: rc $rc"; fi
# An up after that takes the source it is given, not the folder that stayed.
run_stack -- up --from "$tree2"
if [ "$rc" -eq 0 ] && grep -q 'marker two' "$stacks/ocd-my-lane-7/docker-compose.yml" && [ -f "$stacks/ocd-my-lane-7/added-file" ]; then
  pass "up after a down with no name: the folder is assembled again from the given source"
else
  fail "up after a down with no name: rc $rc, compose file '$(tail -n 1 "$stacks/ocd-my-lane-7/docker-compose.yml" 2>/dev/null)'"
fi

# --- the source: by default the working tree (a temporary index), or --ref ---
# A git repository of its own, with a committed tree, a changed tracked file, a staged file and an untracked file. The user's
# own index and status must be the same after the up.
new_case source
src=$tmp/Src_Lane
mkdir -p "$src/ci" "$src/docs/readme"
cp "$root/ci/stack.sh" "$root/ci/release-tree.sh" "$src/ci/"
cp "$tree/install.sh" "$tree/reset.sh" "$tree/docker-compose.yml" "$src/"
printf '## Part\n' > "$src/docs/readme/10-part.md"
git_src() { (cd "$src" && GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 git "$@"); }
git_src init -q && git_src add -A && git_src -c user.name=test -c user.email=test@example.invalid -c commit.gpgsign=false commit -q --no-verify -m one
printf 'changed\n' >> "$src/docs/readme/10-part.md"
printf 'staged\n' > "$src/staged-file"
git_src add staged-file
printf 'untracked\n' > "$src/untracked-file"
index_before="$(git_src status --porcelain)|$(git_src diff --cached --name-only)|$(git_src ls-files -s | shasum)"
saved_repo=$repo
repo=$src
run_stack GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 -- up --name s
sdir=$stacks/ocd-src-lane-s
if [ "$rc" -eq 0 ] && [ -f "$sdir/untracked-file" ] && [ -f "$sdir/staged-file" ] && grep -q 'changed' "$sdir/README.md" \
  && [ "$(git_src status --porcelain)|$(git_src diff --cached --name-only)|$(git_src ls-files -s | shasum)" = "$index_before" ]; then
  pass "up with no source: the working tree, with its changed, staged and untracked files, and the user's index untouched"
else
  fail "up with no source: rc $rc, folder holds '$(ls -A "$sdir" 2>/dev/null | tr '\n' ' ')': $out"
fi
run_stack GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 -- up --name r --ref HEAD
rdir=$stacks/ocd-src-lane-r
if [ "$rc" -eq 0 ] && [ -f "$rdir/docker-compose.yml" ] && [ ! -e "$rdir/untracked-file" ] && [ ! -e "$rdir/staged-file" ] && ! grep -q 'changed' "$rdir/README.md"; then
  pass "up --ref HEAD: only the committed tree"
else
  fail "up --ref HEAD: rc $rc, folder holds '$(ls -A "$rdir" 2>/dev/null | tr '\n' ' ')': $out"
fi
repo=$saved_repo

# --- a bare stack ---
new_case bare
run_stack -- up --bare --name b --from "$tree"
bport=$(value_of port)
bdir=$stacks/ocd-my-lane-7-b
if [ "$rc" -eq 0 ] && [ "$(value_of project)" = ocd-my-lane-7-b ] && [ "$(value_of dir)" = "$bdir" ] && [ "$(value_of url)" = "http://127.0.0.1:$bport/ocudocket/api" ] \
  && [ "$(printf '%s\n' "$sout" | wc -l | tr -d ' ')" = 5 ] && [ "$(value_of attempt)" = 0 ] && [ -f "$bdir/.bare" ]; then
  pass "up --bare: the same four key=value lines and attempt=0, and the stack's folder records that it is bare"
else
  fail "up --bare: rc $rc: $out"
fi
if [ "$bport" -ge 24000 ] 2>/dev/null && [ "$bport" -le 24999 ] && [ "$(cat "$bdir/.env")" = "OCUDOCKET_WEB_PORT=$bport" ]; then
  pass "up --bare: the port is in 24000-24999 and is the only line of .env"
else
  fail "up --bare: port '$bport', .env '$(cat "$bdir/.env" 2>/dev/null)'"
fi
if ! calls | grep -q 'compose build' && ! calls | grep -q '^install ' && calls | grep -q 'compose create' && calls | grep -q 'compose up -d --no-build'; then
  pass "up --bare: the containers are created and started, with no build and no install.sh call"
else
  fail "up --bare: calls: $(calls)"
fi
if [ "$(sort -u "$state/envs")" = "ci/bare-compose.yml ocd-my-lane-7-b" ]; then
  pass "up --bare: every docker call uses ci/bare-compose.yml and the stack's project name"
else
  fail "up --bare: compose environments: $(sort -u "$state/envs" | tr '\n' '|')"
fi
before=$(calls | grep -c 'compose create')
printf 'running healthy\n' > "$state/ps-ocd-my-lane-7-b"
run_stack -- up --bare --name b --from "$tree"
if [ "$rc" -eq 0 ] && [ "$(value_of port)" = "$bport" ] && [ "$(calls | grep -c 'compose create')" = "$before" ]; then
  pass "a second up --bare on the same stack: nothing is created, the same port"
else
  fail "a second up --bare: rc $rc, port '$(value_of port)' (was $bport): $out"
fi
run_stack -- up --name b --from "$tree"
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'is a bare stack'; then pass "up on a bare stack's name: a plain line, exit 1"; else fail "up on a bare stack: rc $rc: $out"; fi
: > "$state/calls"
run_stack -- restore --name b
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'is bare' && ! calls | grep -q '^reset '; then pass "restore refuses a bare stack: a plain line, exit 1, reset.sh not run"; else fail "restore on a bare stack: rc $rc: $out / $(calls)"; fi
run_stack -- reload --name b --from "$tree2"
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'is bare' && ! calls | grep -q 'compose build' && ! calls | grep -q 'force-recreate' && grep -q 'marker one' "$bdir/docker-compose.yml"; then
  pass "reload refuses a bare stack: a plain line, exit 1, nothing built, recreated or changed"
else
  fail "reload on a bare stack: rc $rc: $out / $(calls)"
fi
run_stack -- session --name b SC <<'EOF'
Write 1
EOF
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q 'RES namespace=SC input=Write 1'; then pass "session works on a bare stack"; else fail "session on a bare stack: rc $rc: $out"; fi
run_stack -- down --name b
if [ "$rc" -eq 0 ] && [ ! -e "$bdir" ] && ! grep -qx ocd-my-lane-7-b "$state/projects" && calls | grep -q 'compose down -v --rmi local'; then
  pass "down --name works on a bare stack: the project and the folder go"
else
  fail "down on a bare stack: rc $rc, folder $([ -d "$bdir" ] && echo kept || echo gone)"
fi
# DW-30: a byte that is not valid UTF-8 in the session output must not cut it short under a UTF-8 locale (on a stack of its own).
new_case bytesession
run_stack -- up --name d --from "$tree"
up_rc=$rc
printf 'Write 1 \377\nnext\n' > "$tmp/dw30-input"
run_stack LC_ALL=en_US.UTF-8 -- session --name d SC < "$tmp/dw30-input"
if [ "$up_rc" -eq 0 ] && [ "$rc" -eq 0 ] && [ "$(printf '%s' "$out" | LC_ALL=C grep -c 'next')" -ge 1 ] && [ "$(printf '%s' "$out" | LC_ALL=C tr -d -c '\377' | wc -c | tr -d ' ')" = 1 ]; then
  pass "session: a byte that is not UTF-8 and the line after it survive under a UTF-8 locale (DW-30)"
else
  fail "session DW-30: up rc $up_rc, session rc $rc: $out"
fi
# DW-30: a byte that is not valid UTF-8 ahead of the answer must not hide it from the ready probe of a bare stack.
new_case bytebare
: > "$state/bad-byte"
run_stack LC_ALL=en_US.UTF-8 OCD_STACK_WAIT=20 -- up --bare --name b --from "$tree"
if [ "$rc" -eq 0 ] && [ -n "$(value_of port)" ]; then
  pass "up --bare: the ready probe sees its answer after a byte that is not UTF-8, under a UTF-8 locale (DW-30)"
else
  fail "up --bare DW-30: rc $rc: $out"
fi
new_case barecap
printf 'ocd-a\nocd-b\nocd-c\nocd-d\n' > "$state/projects"
run_stack OCD_STACK_WAIT=2 -- up --bare --name x --from "$tree"
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'no place for a new stack' && ! calls | grep -q 'compose create' && [ ! -e "$stacks/ocd-my-lane-7-x" ]; then
  pass "up --bare at the cap: a plain line, nothing created, exit 1"
else
  fail "up --bare at the cap: rc $rc: $out / $(calls)"
fi
new_case barecount
run_stack -- up --bare --name c --from "$tree"
run_stack OCD_STACK_CAP=1 OCD_STACK_WAIT=1 -- up --name d --from "$tree"
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'no place for a new stack' && printf '%s' "$out" | grep -q 'ocd-my-lane-7-c'; then
  pass "a bare stack counts against the cap like any other"
else
  fail "a bare stack and the cap: rc $rc: $out"
fi
new_case bareslow
touch "$state/no-ready"
run_stack OCD_STACK_WAIT=2 -- up --bare --name n --from "$tree"
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'did not answer within 2 seconds' && [ ! -e "$stacks/ocd-my-lane-7-n" ] && ! grep -qx ocd-my-lane-7-n "$state/projects"; then
  pass "up --bare that never answers: a plain line, the stack removed, exit 1"
else
  fail "up --bare that never answers: rc $rc: $out"
fi

new_case barenoweb
touch "$state/web-down"
run_stack OCD_STACK_WAIT=2 -- up --bare --name w --from "$tree"
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'did not answer within 2 seconds' && [ ! -e "$stacks/ocd-my-lane-7-w" ]; then
  pass "up --bare whose web port never answers: a plain line, the stack removed, exit 1"
else
  fail "up --bare whose web port never answers: rc $rc: $out"
fi

# --- cut ---
new_case cut
run_stack -- up --name c --from "$tree"
printf 'running healthy\n' > "$state/ps-ocd-my-lane-7-c"
run_stack -- cut --name c
if [ "$rc" -eq 0 ] && [ "$(value_of cut)" = 1 ] && [ "$(printf '%s\n' "$sout" | wc -l | tr -d ' ')" = 1 ]; then pass "cut: prints cut=1 and nothing else, exit 0"; else fail "cut: rc $rc: $out"; fi
if calls | grep -q -- 'run --rm --user 0 --cap-add NET_ADMIN --network container:cid-ocd-my-lane-7-c --entrypoint /usr/sbin/ip sha256:fakeimage route del default'; then
  pass "cut: a one-off container of the stack's image shares the iris container's network and deletes the default route with NET_ADMIN"
else
  fail "cut: the route was not deleted as measured: $(calls)"
fi
run_line=$(calls | grep -n ' run --rm' | head -n 1 | cut -d: -f1)
proof_line=$(calls | grep -n 'compose exec -T iris bash -c' | head -n 1 | cut -d: -f1)
if [ -n "$run_line" ] && [ -n "$proof_line" ] && [ "$run_line" -lt "$proof_line" ]; then pass "cut: the proof from inside runs after the route is deleted"; else fail "cut: run at '$run_line', proof at '$proof_line': $(calls)"; fi
touch "$state/cut-holds-not"
run_stack -- cut --name c
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'did not hold' && [ -z "$(value_of cut)" ]; then pass "cut: a connect that still succeeds fails the cut (exit 1, no cut=1)"; else fail "cut proof succeeds: rc $rc: $out"; fi
rm -f "$state/cut-holds-not"
touch "$state/cut-other-error"
run_stack -- cut --name c
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'not proven' && [ -z "$(value_of cut)" ]; then pass "cut: a connect that fails for another reason than Network is unreachable is not a proof"; else fail "cut other error: rc $rc: $out"; fi
rm -f "$state/cut-other-error"
touch "$state/web-down"
run_stack -- cut --name c
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'web port' && [ -z "$(value_of cut)" ]; then pass "cut: a web port that no longer answers fails the cut"; else fail "cut web down: rc $rc: $out"; fi
rm -f "$state/web-down"
touch "$state/run-fails"
run_stack -- cut --name c
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'could not be deleted' && [ -z "$(value_of cut)" ]; then pass "cut: a route that cannot be deleted exits 1 and proves nothing"; else fail "cut run fails: rc $rc: $out"; fi
rm -f "$state/run-fails"
run_stack -- cut --name nothere
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'There is no stack' && ! calls | grep -q ' run --rm.*nothere'; then pass "cut: a stack that is not there is refused with a plain line"; else fail "cut missing: rc $rc: $out"; fi
printf 'exited \n' > "$state/ps-ocd-my-lane-7-c"
before=$(calls | grep -c ' run --rm')
run_stack -- cut --name c
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'does not run' && [ "$(calls | grep -c ' run --rm')" = "$before" ]; then pass "cut: a stack whose iris service does not run is refused and nothing is cut"; else fail "cut not running: rc $rc: $out"; fi
run_stack -- down --name c
if [ "$rc" -eq 0 ] && [ ! -e "$stacks/ocd-my-lane-7-c" ]; then pass "cut: down needs nothing extra after a cut"; else fail "down after cut: rc $rc: $out"; fi

# --- Story 33.10: OCD_STACK_STARTED, disk, prune and the LOAD DATA block of a failed attempt ---
# started: one line for each stack up creates (a retry on a new volume and a bare stack included), none for a healthy one that exists.
new_case started
started=$tmp/started-lines
: > "$started"
run_stack OCD_STACK_STARTED="$started" -- up --name s1 --from "$tree"
printf 'running healthy\n' > "$state/ps-ocd-my-lane-7-s1"
run_stack OCD_STACK_STARTED="$started" -- up --name s1 --from "$tree"
if [ "$rc" -eq 0 ] && [ "$(cat "$started")" = "ocd-my-lane-7-s1 $stacks/ocd-my-lane-7-s1" ]; then pass "OCD_STACK_STARTED: a created stack is recorded once as '<project> <dir>' and a healthy one that exists adds no line"; else fail "OCD_STACK_STARTED: rc $rc, file '$(cat "$started")'"; fi
printf '2\n' > "$state/install-fails"
printf 'exited \n' > "$state/ps-ocd-my-lane-7-s2"
run_stack OCD_STACK_STARTED="$started" -- up --name s2 --from "$tree"
if [ "$rc" -eq 0 ] && [ "$(value_of attempt)" = 2 ] && [ "$(grep -c '^ocd-my-lane-7-s2 ' "$started")" = 1 ] && [ "$(wc -l < "$started" | tr -d ' ')" = 2 ]; then pass "OCD_STACK_STARTED: a stack whose install passed on its second attempt is recorded once"; else fail "OCD_STACK_STARTED with a retry: rc $rc, file '$(cat "$started")'"; fi
run_stack OCD_STACK_STARTED="$started" -- up --bare --name s3 --from "$tree"
if [ "$rc" -eq 0 ] && [ "$(tail -n 1 "$started")" = "ocd-my-lane-7-s3 $stacks/ocd-my-lane-7-s3" ] && [ "$(wc -l < "$started" | tr -d ' ')" = 3 ]; then pass "OCD_STACK_STARTED: a bare stack is recorded too"; else fail "OCD_STACK_STARTED with a bare stack: rc $rc, file '$(cat "$started")': $out"; fi
run_stack -- up --name s4 --from "$tree"
if [ "$rc" -eq 0 ] && [ "$(wc -l < "$started" | tr -d ' ')" = 3 ]; then pass "OCD_STACK_STARTED: without the variable up writes no record"; else fail "up without OCD_STACK_STARTED: rc $rc, file '$(cat "$started")'"; fi

# disk: the one line, from the container (df -P /durable and MemAvailable), the host's tmp and docker system df; ? for what cannot be read.
new_case disk
run_stack -- up --name d --from "$tree"
printf 'running healthy\n' > "$state/ps-ocd-my-lane-7-d"
run_stack -- disk --name d
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$sout" | wc -l | tr -d ' ')" = 1 ] && printf '%s\n' "$sout" | grep -Eqx 'docker 96% used, 4394 MB free; tmp [0-9]+% used, [0-9]+ MB free; memory 2000 MB available; images 1.5GB, containers 20MB, volumes 3GB, build cache 2GB'; then pass "disk: one line with the docker disk use and free MB, the host's tmp, the memory and the four sizes"; else fail "disk: rc $rc: $out"; fi
touch "$state/exec-fails" "$state/df-fails"
run_stack -- disk --name d
if [ "$rc" -eq 0 ] && printf '%s\n' "$sout" | grep -Eqx 'docker \?% used, \? MB free; tmp [0-9]+% used, [0-9]+ MB free; memory \? MB available; images \?, containers \?, volumes \?, build cache \?'; then pass "disk: a container and a docker that answer nothing give ? for each part, exit 0"; else fail "disk with nothing answered: rc $rc: $out"; fi
run_stack -- disk --name nothere
if [ "$rc" -eq 0 ] && printf '%s\n' "$sout" | grep -q '^docker ?% used, ? MB free; tmp '; then pass "disk: a stack that is not there gives ? for its parts and exit 0"; else fail "disk of a missing stack: rc $rc: $out"; fi

# prune: nothing off a GitHub-hosted runner (no docker call), the two prunes (never -a) on one (GITHUB_ACTIONS=true, RUNNER_ENVIRONMENT=github-hosted).
new_case prune
run_stack GITHUB_ACTIONS= -- prune
if [ "$rc" -eq 0 ] && [ "$sout" = "prune=skipped" ] && ! calls | grep -q 'prune'; then pass "prune: without GITHUB_ACTIONS=true it prints prune=skipped and calls no prune"; else fail "prune without GITHUB_ACTIONS: rc $rc: $out / $(calls)"; fi
run_stack GITHUB_ACTIONS=true RUNNER_ENVIRONMENT=self-hosted -- prune
if [ "$rc" -eq 0 ] && [ "$sout" = "prune=skipped" ] && ! calls | grep -q 'prune'; then pass "prune: a self-hosted runner (GITHUB_ACTIONS=true) is skipped too"; else fail "prune on a self-hosted runner: rc $rc: $out / $(calls)"; fi
run_stack GITHUB_ACTIONS=true RUNNER_ENVIRONMENT=github-hosted -- prune
if [ "$rc" -eq 0 ] && [ "$sout" = "prune=done" ] && calls | grep -q ' image prune -f$' && calls | grep -q ' builder prune -f$' && ! calls | grep -q ' -a' && [ "$(calls | grep -c 'prune')" = 2 ]; then pass "prune: on a hosted runner it prunes the dangling images and the build cache, never with -a, and prints prune=done"; else fail "prune on a GitHub-hosted runner: rc $rc: $out / $(calls)"; fi

# A failed attempt's block: with a running container the LOAD DATA heading and the lines the session answers, or none; no block otherwise.
new_case loaderr
printf '1\n' > "$state/install-fails"; printf 'running healthy\n' > "$state/ps-ocd-my-lane-7-l"
printf 'RES carriers.csv sqlcode=-400 errors=1: the file is not there\nRES customers.csv sqlcode=-400 errors=2: another message\n' > "$state/load-errors"
run_stack OCD_STACK_NOTES="$tmp/notes-load" -- up --name l --from "$tree"
if [ "$rc" -eq 0 ] && grep -qx 'LOAD DATA errors, oldest first:' "$tmp/stderr" && grep -qx '2 failed statements' "$tmp/stderr" && grep -qx 'carriers.csv sqlcode=-400 errors=1: the file is not there' "$tmp/stderr" && grep -qx 'customers.csv sqlcode=-400 errors=2: another message' "$tmp/stderr" && ! grep -qx 'none' "$tmp/stderr" && grep -qx 'LOAD DATA errors, oldest first:' "$tmp/notes-load"; then pass "a failed attempt with a running container prints the LOAD DATA heading, the count and each line the session answered, on stderr and in the notes"; else fail "the LOAD DATA block: rc $rc: $(cat "$tmp/stderr")"; fi
for n in 10 11 12; do
  new_case "loadmany$n"; printf '1\n' > "$state/install-fails"; printf 'running healthy\n' > "$state/ps-ocd-my-lane-7-l"; for i in $(seq 1 "$n"); do printf 'RES f%s.csv sqlcode=-219 errors=0: m%s\n' "$i" "$i"; done > "$state/load-errors"
  want="$n failed statements|"; for i in $(seq 1 "$n"); do if [ "$n" -gt 10 ] && [ "$i" -gt 5 ] && [ "$i" -le $((n - 5)) ]; then [ "$i" = 6 ] && want="${want}... $((n - 10)) more ...|"; continue; fi; want="${want}f${i}.csv sqlcode=-219 errors=0: m${i}|"; done
  run_stack -- up --name l --from "$tree"
  if [ "$rc" -eq 0 ] && [ "$(sed -n "/^$n failed statements\$/,\$p" "$tmp/stderr" | grep -E "^(f[0-9]+\.csv sqlcode=-219 errors=0: m[0-9]+|[.]{3} [0-9]+ more [.]{3}|$n failed statements)\$" | tr '\n' '|')" = "$want" ]; then pass "$n failed statements: the count, then every line up to 10, otherwise the first 5, the omitted count and the last 5"; else fail "the LOAD DATA block of $n failures: rc $rc: $(cat "$tmp/stderr")"; fi
done
new_case loadnone
printf '1\n' > "$state/install-fails"; printf 'running healthy\n' > "$state/ps-ocd-my-lane-7-l"
run_stack -- up --name l --from "$tree"
if [ "$rc" -eq 0 ] && grep -A1 -x 'LOAD DATA errors, oldest first:' "$tmp/stderr" | grep -qx 'none'; then pass "a failed attempt with no LOAD DATA error prints the heading and none"; else fail "the LOAD DATA block with none: rc $rc: $(cat "$tmp/stderr")"; fi
new_case loadbroken
touch "$state/load-broken"; printf '1\n' > "$state/install-fails"; printf 'running healthy\n' > "$state/ps-ocd-my-lane-7-l"
run_stack -- up --name l --from "$tree"
if [ "$rc" -eq 0 ] && grep -A1 -x 'LOAD DATA errors, oldest first:' "$tmp/stderr" | grep -q '^unavailable' && ! grep -qx 'none' "$tmp/stderr"; then pass "a diagnostics session that does not run prints unavailable, never none"; else fail "the LOAD DATA block of a broken session: rc $rc: $(cat "$tmp/stderr")"; fi
new_case loadoff
printf '1\n' > "$state/install-fails"; printf 'exited \n' > "$state/ps-ocd-my-lane-7-l"
run_stack -- up --name l --from "$tree"
if [ "$rc" -eq 0 ] && ! grep -q 'LOAD DATA' "$tmp/stderr"; then pass "a failed attempt whose container does not run prints no LOAD DATA block"; else fail "the LOAD DATA block of a stopped container: $(cat "$tmp/stderr")"; fi
sqltext=$(bash -c 'cd "$1"; sed -n "/^load_errors_lines() {/,/^}/p" ci/stack.sh' _ "$root")
if printf '%s\n' "$sqltext" | grep -q 'FROM %SQL_Diag.Result r WHERE r.errorCount > 0 OR r.sqlcode < 0 ORDER BY r.ID' && printf '%s\n' "$sqltext" | grep -qF '%Prepare("SELECT r.statement AS stmt, ' && ! printf '%s\n' "$sqltext" | grep -q 'DESC' &&printf '%s\n' "$sqltext" | grep -q 'FROM %SQL_Diag.Message m WHERE m.diagResult = r.ID AND m.severity > 1' && ! printf '%s\n' "$sqltext" | grep -Eqi 'INSERT|UPDATE |DELETE|DROP|\$[A-Za-z{(]+[^,]*%Prepare'; then pass "the LOAD DATA session reads the diagnostics in constant SQL (every statement that failed, oldest first, the first message above info)"; else fail "the LOAD DATA session's SQL: $sqltext"; fi

# --- the usage errors ---
new_case usage
for args in "" "bogus" "up --bogus" "up --name" "up --dir x" "up --ref a --from b" "up --name Bad_Name" "up extra" "session" "session --name a --dir b SC" "ls --name x" "restore --from x" "down --ref x" "up --bare --dir x" "up --bare --ref a --from b" "reload --bare" "restore --bare" "down --bare" "session --bare SC" "up --env" "up --env X=1" "up --env OCUDOCKET_WEB_PORT=1" "up --env OCUDOCKET_BI_PORT=9" "up --bi --bare" "reload --bi" "restore --bi" "down --bi" "session --bi SC" "info --bi" "ls --bi" "up --bi extra" "up --env OCUDOCKET_=1" "up --env OCUDOCKET_x=1" "up --env OCUDOCKET_AS_OF" "restore --env OCUDOCKET_X=1" "reload --env OCUDOCKET_X=1" "down --env OCUDOCKET_X=1" "ls --env OCUDOCKET_X=1" "session --env OCUDOCKET_X=1 SC" "info --env OCUDOCKET_X=1" "cut --ref x" "cut --from x" "cut --name a --dir b" "cut extra" "cut --bare" "cut --env OCUDOCKET_X=1" "disk --ref x" "disk --from x" "disk --name a --dir b" "disk extra" "disk --bare" "prune --name a" "prune --dir a" "prune --ref a" "prune --from a" "prune extra"; do
  # shellcheck disable=SC2086
  run_stack -- $args
  if [ "$rc" -eq 2 ] && printf '%s' "$out" | grep -q '^usage: ci/stack.sh'; then pass "usage: 'ci/stack.sh $args' exits 2 with the usage"; else fail "usage: 'ci/stack.sh $args' rc $rc: $out"; fi
done
for opt in --name --dir --ref --from; do
  run_stack -- down "$opt" ""
  if [ "$rc" -eq 2 ] && printf '%s' "$out" | grep -q '^usage: ci/stack.sh'; then pass "usage: an empty $opt value exits 2, never the lane's own stack"; else fail "usage: 'down $opt \"\"' rc $rc: $out"; fi
done
run_stack -- up --name nl --env "$(printf 'OCUDOCKET_AS_OF=2026-12-14\nOCUDOCKET_WEB_PORT=9')" --from "$tree"
if [ "$rc" -eq 2 ] && printf '%s' "$out" | grep -q '^usage: ci/stack.sh'; then pass "usage: an --env value with a second line exits 2, so it cannot carry OCUDOCKET_WEB_PORT"; else fail "usage: a two-line --env value rc $rc: $out"; fi
if ! calls | grep -q 'compose'; then pass "usage: no docker call was made for a bad call"; else fail "usage: docker was called: $(calls)"; fi

[ "$fails" -eq 0 ]
