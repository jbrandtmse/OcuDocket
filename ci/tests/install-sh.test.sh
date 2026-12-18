#!/usr/bin/env bash
# Tier 1, hermetic: install.sh against a fake docker. Pins, in a temporary copy of install.sh and docker-compose.yml:
#   - docker missing, and the daemon down: a plain one-line message, exit 1, no .env;
#   - a folder with no built screen (web/dist/index.html, as in a source checkout): a plain message naming ci/release-tree.sh,
#     exit 1, no .env, no stack started;
#   - the default port free: it is pinned in .env and the address and account are printed;
#   - the default port taken (a listener on it): the next free port is pinned and printed;
#   - a port already in .env: kept, and not picked again on a second run;
#   - the account name printed comes from .env;
#   - the planned capture restart (running, exited, running, healthy) is waited out, and so is a 3 s outage under the default
#     down limit;
#   - the wait for healthy counts from the end of docker compose up -d, so a slow build or image download is not counted;
#   - OCUDOCKET_WEB_PORT, COMPOSE_PROJECT_NAME and COMPOSE_FILE exported in the shell do not reach docker compose;
#   - the dataset checks: the CHECK lines of the latest install in the container's log, and a SKIP line among them, are printed
#     once each, without the prefix, in order and across polls, the lines of an older install session are not printed, and on a failure the checks
#     come first, then the failure message, with exit 1;
#   - a container that stays down (the down limit's own message), an installer `failed` file (printed, exit 1), and no
#     healthy state in time all exit 1;
#   - the run identity of the `failed` file (R-11): the one command in the container answers "<recorded> <current>" (the identity
#     before-start recorded, the identity read now, "-" for one that is absent or unreadable) and the text; a file with another
#     run's record, or with no record, is not printed and the wait goes on to healthy; a file with the current run's record is
#     printed with exit 1, and so is one whose current identity cannot be read or whose record has an empty part;
#   - the closing lines (R-12): .env with OCUDOCKET_DEMO=1 prints `Sign in:  Enter the demo` and neither `User:` nor the
#     README's password sentence; OCUDOCKET_DEMO=0 or unset prints them as before;
#   - Superset (Story 8.5), with a fake docker whose ps answers per service: COMPOSE_PROFILES=bi is pinned on a first run only when .env
#     has no COMPOSE_PROFILES= line (a line that is empty or lists other profiles is kept, and then no Superset port, secret, wait
#     or line exists); the BI port is 8088's default, the next free port when that is taken, and kept over a second run; three
#     distinct 64-hex secrets are generated once, a second run changes nothing, a value already there is never replaced (an empty one
#     counts as missing), .env is mode 600, and none of the three values is ever in the output (counted with grep -F -f, only counts
#     are printed); COMPOSE_PROFILES exported in the shell does not reach docker compose or decide the profile; the wait for
#     Superset comes after the OcuDocket ready lines and prints its address and the account line, and a Superset that never turns
#     healthy, or that stays down, ends with a plain line naming docker compose logs superset and exit 1, after the OcuDocket lines;
#     with Superset the instance's service is started alone first (up -d iris) and Superset after it (up -d superset), so a Superset
#     that cannot be built or started still lets OcuDocket install and print its lines, then ends with a plain line naming
#     docker compose up -d superset and exit 1; with no bi profile the stack starts with one docker compose up -d;
#   - Superset, QA re-run (Story 8.5): the profile names bifoo and abi,xbi are not bi and * is; the BI port skips a port that the web
#     port holds; a .env with no newline at the end keeps its last line and every added line is on its own line; an od that gives
#     too few characters, non-hex text or nothing stops the install before docker compose up with a plain line; no generated value
#     is in a docker argument or in any file but .env; two installs share no generated value;
#   - Tableau (Story 31.1), with the same fake docker: with OCUDOCKET_TABLEAU=1 in .env, COMPOSE_FILE=docker-compose.yml:bi/tableau/compose.yml,
#     OCUDOCKET_TABLEAU_PORT (the override's default, or the next free port) and a 64-hex OCUDOCKET_TABLEAU_PASSWORD are pinned once, .env
#     is mode 600, a second run changes nothing, the value is never in the output, in a docker argument or in a file of the folder
#     other than .env, and the two closing lines come after the ready lines; a password that cannot be generated stops the install
#     with no password and no COMPOSE_FILE line; a COMPOSE_FILE line that does not name the override stops the install before anything changes; a
#     COMPOSE_FILE line that names it is kept; a password already there is kept; without OCUDOCKET_TABLEAU=1 (and with 0) no
#     Tableau or COMPOSE_FILE line is written and nothing of Tableau is printed;
#   - the wait ceiling (R-20, DW-73, DW-772, DW-835): install.sh's default of OCUDOCKET_INSTALL_WAIT is at least 300 (the package load) +
#     2 x (AfterInstall ChangesWait + AfterInstall UpdateWait) x the items that AfterInstall starts (its ..StartItem( calls: an item
#     that runs already is restarted, which polls ChangesWait for the stop and again for the new job, and waits on two production
#     updates of UpdateWait each) + 2 x AfterInstall WeatherStopWait (the weather item's stop update waits that long for the lock and
#     again for the stop) + (AfterInstall ProductionUpdateRetries + 1) x (60 + 2 x ProductionUpdateTimeout) + ProductionUpdateRetries
#     for each production update of Run (its ..UpdateProduction( calls: 30 s for each of two locks and the timeout for two more on
#     each try, and one second between tries) + AfterInstall CommandWait x the install-time commands of src/OcuDocket (not its tests)
#     + AfterInstall ListedWait + 120 (the capture restart), so a new install-time command, item, production update or longer wait fails here;
#   - the Superset wait (Epic 8 A-4): the default of OCUDOCKET_INSTALL_BI_WAIT is at least the start period of the superset
#     service's health check in docker-compose.yml;
#   - the header's words (Story 30.20): its waits, the per-start bound, the sum's terms and the ChangesWait doc equal the code's, and
#     each changed wait names its measured basis (the local run with its UTC date, hosted run 49778391326, (inference));
#   - the weather stop wait (DW-373): AfterInstall WeatherStopWait is at least one weather attempt's worst case, (2 + STATIONS_TRIED
#     of python/ocudocket_io/weather_feed.py) x (2 x Timeout + Pause of OcuDocket.Flow.Weather): the forecast, the station list and
#     each station's observation, each asked twice, so a longer request timeout or pause, or more stations, fails here.
# Needs bash, python3 (a listener, and free ports) and nothing from Docker. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-installsh.XXXXXX") || exit 1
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

# Two adjacent free ports, so that the port after the default is free when the default is taken.
pair=$(python3 - <<'PY'
import socket
while True:
    a = socket.socket(); a.bind(("127.0.0.1", 0)); p = a.getsockname()[1]
    b = socket.socket()
    try:
        b.bind(("127.0.0.1", p + 1))
        print(p)
        break
    except (OSError, OverflowError):
        pass
    finally:
        a.close(); b.close()
PY
)
default=$pair
next=$((pair + 1))

# The same for Superset's port: the compose copy of each case gets these two as the default of OCUDOCKET_BI_PORT.
bipair=$pair
while [ "$bipair" = "$pair" ] || [ "$bipair" = "$next" ] || [ "$bipair" = $((pair - 1)) ]; do
  bipair=$(python3 - <<'PY'
import socket
while True:
    a = socket.socket(); a.bind(("127.0.0.1", 0)); p = a.getsockname()[1]
    b = socket.socket()
    try:
        b.bind(("127.0.0.1", p + 1))
        print(p)
        break
    except (OSError, OverflowError):
        pass
    finally:
        a.close(); b.close()
PY
)
done
bidefault=$bipair
binext=$((bipair + 1))

# The same for Tableau's port: the copy of the override of each case gets these two as the default of OCUDOCKET_TABLEAU_PORT.
tabpair=$pair
while [ "$tabpair" = "$pair" ] || [ "$tabpair" = "$next" ] || [ "$tabpair" = $((pair - 1)) ] || [ "$tabpair" = "$bipair" ] || [ "$tabpair" = $((bipair + 1)) ] || [ "$tabpair" = $((bipair - 1)) ]; do
  tabpair=$(python3 - <<'PY'
import socket
while True:
    a = socket.socket(); a.bind(("127.0.0.1", 0)); p = a.getsockname()[1]
    b = socket.socket()
    try:
        b.bind(("127.0.0.1", p + 1))
        print(p)
        break
    except (OSError, OverflowError):
        pass
    finally:
        a.close(); b.close()
PY
)
done
tabdefault=$tabpair
tabnext=$((tabpair + 1))

# The fake docker. State lives in $FAKE_DIR: calls (a log, with the compose variables `up` sees), ps-seq (one
# "<state> <health>" line per poll, the last repeated; bi-ps-seq and bi-ps-count are the same for the superset service, which
# answers "running healthy" when bi-ps-seq is absent), ps-count, failed (the text of the installer's failure marker: the
# `sh -c` command that reads it prints the content of failed-ids first, "<recorded> <current>" identities, "run-a:1 run-a:1"
# (the same run) when there is no failed-ids file, then this text), log-1, log-2, ... (the text that `cat /durable/ocudocket/log` prints on the n-th read, the last repeated), log-count,
# daemon-down (present: `docker version` fails), up-seconds (how long `up` takes) and superset-up-fails (present: `up -d superset`
# fails, as a Superset image that cannot be built does).
fake=$tmp/fake
mkdir -p "$fake"
cat > "$fake/docker" <<'EOS'
#!/bin/sh
echo "$*" >> "$FAKE_DIR/calls"
case $1 in
  version)
    [ -f "$FAKE_DIR/daemon-down" ] && exit 1
    echo 29.0.0
    ;;
  compose)
    case $2 in
      version) echo 5.0.0 ;;
      up)
        echo "up-env ${OCUDOCKET_WEB_PORT-unset} ${COMPOSE_PROJECT_NAME-unset} ${COMPOSE_FILE-unset} ${COMPOSE_PROFILES-unset}" >> "$FAKE_DIR/calls"
        echo "up-port2 ${OCUDOCKET_TABLEAU_PORT-unset}" >> "$FAKE_DIR/calls"
        [ -f "$FAKE_DIR/up-seconds" ] && sleep "$(cat "$FAKE_DIR/up-seconds")"
        if [ "${4:-}" = superset ] && [ -f "$FAKE_DIR/superset-up-fails" ]; then
          echo "failed to solve: superset" >&2
          exit 1
        fi
        echo "started"
        ;;
      ps)
        pfx=""
        [ "$6" = superset ] && pfx=bi-
        if [ ! -f "$FAKE_DIR/${pfx}ps-seq" ]; then
          echo "running healthy"
          exit 0
        fi
        n=$(cat "$FAKE_DIR/${pfx}ps-count" 2>/dev/null || echo 0)
        n=$((n + 1))
        echo "$n" > "$FAKE_DIR/${pfx}ps-count"
        total=$(wc -l < "$FAKE_DIR/${pfx}ps-seq")
        [ "$n" -gt "$total" ] && n=$total
        sed -n "${n}p" "$FAKE_DIR/${pfx}ps-seq"
        ;;
      exec)
        case $5 in
          sh)
            case $7 in
              */ocudocket/failed*)
                if [ -s "$FAKE_DIR/failed" ]; then
                  if [ -f "$FAKE_DIR/failed-ids" ]; then cat "$FAKE_DIR/failed-ids"; else echo "run-a:1 run-a:1"; fi
                  cat "$FAKE_DIR/failed"
                fi
                ;;
            esac
            ;;
          cat)
            case $6 in
              */log)
                n=$(cat "$FAKE_DIR/log-count" 2>/dev/null || echo 0)
                n=$((n + 1))
                echo "$n" > "$FAKE_DIR/log-count"
                while [ "$n" -gt 1 ] && [ ! -f "$FAKE_DIR/log-$n" ]; do n=$((n - 1)); done
                [ -f "$FAKE_DIR/log-$n" ] && cat "$FAKE_DIR/log-$n"
                ;;
            esac
            ;;
        esac
        exit 0
        ;;
    esac
    ;;
esac
exit 0
EOS
chmod +x "$fake/docker"

# new_case <name> [nobundle]: a fresh folder with install.sh, a compose file whose default port is $default, the built screen's
# web/dist/index.html (left out with nobundle, as in a source checkout), and a fresh fake state.
new_case() {
  case_dir=$tmp/$1
  state=$tmp/$1-state
  mkdir -p "$case_dir" "$state"
  cp "$root/install.sh" "$case_dir/install.sh"
  sed -e "s/:-52773}/:-$default}/" -e "s/:-8088}/:-$bidefault}/" "$root/docker-compose.yml" > "$case_dir/docker-compose.yml"
  mkdir -p "$case_dir/bi/tableau"
  sed -e "s/:-1972}/:-$tabdefault}/" "$root/bi/tableau/compose.yml" > "$case_dir/bi/tableau/compose.yml"
  if [ "${2:-}" != nobundle ]; then mkdir -p "$case_dir/web/dist" && printf '<html></html>\n' > "$case_dir/web/dist/index.html"; fi
  printf 'running healthy\n' > "$state/ps-seq"
}

# run_install: runs the case's install.sh from another folder; sets out and rc. A case that expects a failure message while the
# container never turns healthy passes OCUDOCKET_INSTALL_WAIT=5, so a message that is not printed ends in a named FAIL in
# seconds, not in a wait of the default ceiling.
run_install() {
  out=$(cd "$tmp" && FAKE_DIR=$state PATH="$fake:$PATH" OCUDOCKET_INSTALL_POLL=0 "$@" bash "$case_dir/install.sh" 2>&1)
  rc=$?
}

# Docker missing: no docker on PATH at all.
new_case nodocker
out=$(cd "$tmp" && PATH="$tmp/empty" "$BASH" "$case_dir/install.sh" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'Docker is not installed' && [ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" = 2 ] && [ ! -e "$case_dir/.env" ]; then pass "docker missing: exit 1, a plain message, no .env"; else fail "docker missing: rc $rc, .env $([ -e "$case_dir/.env" ] && echo present || echo absent): $out"; fi

# The daemon is down.
new_case daemondown
touch "$state/daemon-down"
run_install env
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'not running' && [ ! -e "$case_dir/.env" ] && ! grep -q '^compose up' "$state/calls"; then
  pass "daemon down: exit 1, a plain message, no .env, no stack started"
else
  fail "daemon down: rc $rc: $out"
fi

# A source checkout with no built screen: a plain message naming the release tree, exit 1, no .env, no stack started.
new_case nobundle nobundle
run_install env
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'web/dist/index.html is missing' && echo "$out" | grep -q 'bash ci/release-tree.sh' && [ ! -e "$case_dir/.env" ] && ! grep -q '^compose up' "$state/calls"; then
  pass "no built screen: exit 1, a plain message naming ci/release-tree.sh, no .env, no stack started"
else
  fail "no built screen: rc $rc, .env $([ -e "$case_dir/.env" ] && echo present || echo absent): $out"
fi

# The default port is free.
new_case free
run_install env
if [ "$rc" -eq 0 ] && grep -qx "OCUDOCKET_WEB_PORT=$default" "$case_dir/.env" && echo "$out" | grep -q "http://localhost:$default/ocudocket/" && echo "$out" | grep -q 'User:  sam'; then
  pass "default port free: pinned $default in .env, address and account printed"
else
  fail "default port free: rc $rc, .env $(cat "$case_dir/.env" 2>/dev/null): $out"
fi

# The default port is taken.
python3 -c '
import socket, sys, time
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("127.0.0.1", int(sys.argv[1]))); s.listen(5); time.sleep(120)
' "$default" &
listener_pid=$!
tries=0
while ! (exec 3<>"/dev/tcp/127.0.0.1/$default") 2>/dev/null && [ "$tries" -lt 50 ]; do
  tries=$((tries + 1))
  sleep 0.1
done
new_case taken
run_install env
if [ "$rc" -eq 0 ] && grep -qx "OCUDOCKET_WEB_PORT=$next" "$case_dir/.env" && echo "$out" | grep -q "http://localhost:$next/ocudocket/"; then
  pass "default port taken: the next free port $next is pinned and printed"
else
  fail "default port taken: rc $rc, .env $(cat "$case_dir/.env" 2>/dev/null): $out"
fi

# A port already in .env is kept, and a second run does not pick again (the default is still taken).
new_case pinned
printf 'OCUDOCKET_USER=pat\nOCUDOCKET_WEB_PORT=%s\nCOMPOSE_PROFILES=\n' "$((default + 5))" > "$case_dir/.env"
before=$(cat "$case_dir/.env")
run_install env
run_install env
if [ "$rc" -eq 0 ] && [ "$(cat "$case_dir/.env")" = "$before" ] && echo "$out" | grep -q "http://localhost:$((default + 5))/ocudocket/" && echo "$out" | grep -q 'User:  pat'; then
  pass "port pinned once: .env unchanged over two runs (with its empty profile line), its port and account are printed"
else
  fail "port pinned once: rc $rc, .env $(cat "$case_dir/.env"): $out"
fi

# The planned capture restart: running, exited, running, healthy.
new_case restart
printf 'running starting\nexited \nrunning starting\nrunning healthy\n' > "$state/ps-seq"
run_install env
if [ "$rc" -eq 0 ] && echo "$out" | grep -q 'OcuDocket is ready after'; then pass "capture restart: running, exited, running, healthy is waited out"; else fail "capture restart: rc $rc: $out"; fi

# A 3 s outage is waited out under the default down limit (60 s).
new_case outage
printf 'exited \nexited \nexited \nrunning healthy\n' > "$state/ps-seq"
run_install env OCUDOCKET_INSTALL_POLL=1
if [ "$rc" -eq 0 ] && echo "$out" | grep -q 'OcuDocket is ready after'; then pass "a 3 s outage: waited out under the default down limit"; else fail "a 3 s outage: rc $rc: $out"; fi

# A container that stays down fails after the allowed down time, well before the wait for healthy ends.
new_case down
printf 'exited \n' > "$state/ps-seq"
run_install env OCUDOCKET_INSTALL_DOWN=2 OCUDOCKET_INSTALL_POLL=1 OCUDOCKET_INSTALL_WAIT=30
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'has not been running for' && echo "$out" | grep -q 'docker compose logs'; then pass "container down: exit 1 on the down limit, pointing to docker compose logs"; else fail "container down: rc $rc: $out"; fi

# A slow docker compose up -d (a build, or the base image's download) is not counted in the wait for healthy.
new_case slowup
printf '3\n' > "$state/up-seconds"
printf 'running starting\nrunning healthy\n' > "$state/ps-seq"
run_install env OCUDOCKET_INSTALL_WAIT=2 OCUDOCKET_INSTALL_POLL=1
if [ "$rc" -eq 0 ] && echo "$out" | grep -q 'OcuDocket is ready after'; then pass "slow compose up: the wait for healthy starts when it returns"; else fail "slow compose up: rc $rc: $out"; fi

# Compose variables exported in the caller's shell do not reach docker compose; .env decides the port.
new_case exported
printf 'COMPOSE_PROFILES=\n' > "$case_dir/.env"
run_install env OCUDOCKET_WEB_PORT=1 COMPOSE_PROJECT_NAME=other COMPOSE_FILE=other.yml COMPOSE_PROFILES=bi
if [ "$rc" -eq 0 ] && grep -qx 'up-env unset unset unset unset' "$state/calls" && grep -qxE "OCUDOCKET_WEB_PORT=($default|$next)" "$case_dir/.env" \
  && grep -qx 'COMPOSE_PROFILES=' "$case_dir/.env" && ! grep -q 'SUPERSET_SECRET_KEY' "$case_dir/.env"; then
  pass "exported compose variables: unset for docker compose, the picked port pinned in .env, and the exported profile does not turn Superset on"
else
  fail "exported compose variables: rc $rc, calls $(grep up-env "$state/calls"): $out"
fi

# An installer failure is printed, with exit 1.
new_case failed
printf 'running starting\n' > "$state/ps-seq"
printf 'OcuDocket could not be installed: the package did not load: a reason\n' > "$state/failed"
run_install env OCUDOCKET_INSTALL_WAIT=5
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'the package did not load: a reason'; then pass "installer failed: the message is printed, exit 1"; else fail "installer failed: rc $rc: $out"; fi

# A failed file with another run's record is an earlier install's: it is not printed, and the wait goes on to healthy.
new_case stale
printf 'running starting\nrunning starting\nrunning healthy\n' > "$state/ps-seq"
printf 'OcuDocket could not be installed: an earlier run failed\n' > "$state/failed"
printf 'run-a:1 run-b:2\n' > "$state/failed-ids"
run_install env
if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q 'an earlier run failed' && echo "$out" | grep -q 'OcuDocket is ready after'; then
  pass "stale failed file: the record is of an earlier run, not printed, the wait goes on and exits 0"
else
  fail "stale failed file: rc $rc: $out"
fi

# No record at all (this run's before-start has not run yet): the file is an earlier run's, not printed.
new_case norecord
printf 'running starting\nrunning starting\nrunning healthy\n' > "$state/ps-seq"
printf 'OcuDocket could not be installed: an earlier run failed, no record\n' > "$state/failed"
printf -- '- run-b:2\n' > "$state/failed-ids"
run_install env
if [ "$rc" -eq 0 ] && ! echo "$out" | grep -q 'no record' && echo "$out" | grep -q 'OcuDocket is ready after'; then
  pass "failed file with no identity record: not printed, the wait goes on and exits 0"
else
  fail "failed file with no identity record: rc $rc: $out"
fi

# A failed file with the current run's record is printed, with exit 1.
new_case fresh
printf 'running starting\n' > "$state/ps-seq"
printf 'OcuDocket could not be installed: this run failed\n' > "$state/failed"
printf 'run-b:2 run-b:2\n' > "$state/failed-ids"
run_install env OCUDOCKET_INSTALL_WAIT=5
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'this run failed'; then
  pass "fresh failed file: the record equals the current run, printed, exit 1"
else
  fail "fresh failed file: rc $rc: $out"
fi

# A current identity that cannot be read, and a record with an empty part, count: both are printed, with exit 1.
new_case unreadable
printf 'running starting\n' > "$state/ps-seq"
printf 'OcuDocket could not be installed: identity not read\n' > "$state/failed"
printf 'run-a:1 -\n' > "$state/failed-ids"
run_install env OCUDOCKET_INSTALL_WAIT=5
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'identity not read'; then pass "failed file whose current identity cannot be read: printed, exit 1"; else fail "failed file whose current identity cannot be read: rc $rc: $out"; fi
new_case emptypart
printf 'running starting\n' > "$state/ps-seq"
printf 'OcuDocket could not be installed: record with an empty part\n' > "$state/failed"
printf 'run-a: run-b:2\n' > "$state/failed-ids"
run_install env OCUDOCKET_INSTALL_WAIT=5
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'record with an empty part'; then pass "failed file whose record has an empty part: printed, exit 1"; else fail "failed file whose record has an empty part: rc $rc: $out"; fi

new_case emptyboot
printf 'running starting\n' > "$state/ps-seq"
printf 'OcuDocket could not be installed: record with an empty boot id\n' > "$state/failed"
printf ':123 run-b:2\n' > "$state/failed-ids"
run_install env OCUDOCKET_INSTALL_WAIT=5
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'record with an empty boot id'; then pass "failed file whose record has an empty boot id: printed, exit 1"; else fail "failed file whose record has an empty boot id: rc $rc: $out"; fi

# The closing lines under the demo setting: no account and no password sentence.
new_case demoon
printf 'OCUDOCKET_DEMO=1\n' > "$case_dir/.env"
run_install env
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^  Open:  http://localhost:' && echo "$out" | grep -qx '  Sign in:  Enter the demo' \
  && ! echo "$out" | grep -q 'User:' && ! echo "$out" | grep -q 'README'; then
  pass "demo setting: Open and Sign in lines, no User line, no README password line"
else
  fail "demo setting: rc $rc: $out"
fi
new_case demooff
printf 'OCUDOCKET_DEMO=0\n' > "$case_dir/.env"
run_install env
if [ "$rc" -eq 0 ] && echo "$out" | grep -q 'User:  sam' && echo "$out" | grep -q 'The password is in the README' && ! echo "$out" | grep -q 'Sign in:'; then
  pass "demo setting 0: the User line and the README password line, as before"
else
  fail "demo setting 0: rc $rc: $out"
fi

# --- Superset (Story 8.5) ---

# secret_names: the three generated values. count_in <file-of-values> <text>: how many of the lines of the values file occur in the
# text (grep -F -f; only a count is ever printed).
secret_names="SUPERSET_SECRET_KEY SUPERSET_ADMIN_PASSWORD OCUDOCKET_BI_PASSWORD"
# secrets_of <case dir>: the three values of the case's .env, one for each line, into $tmp/values (empty when one is missing).
secrets_of() {
  : > "$tmp/values"
  local name
  for name in $secret_names; do
    sed -n "s/^$name=//p" "$1/.env" | tail -n 1 >> "$tmp/values"
  done
}
# count_in <text>: how many of the lines of $tmp/values the text holds.
count_in() { printf '%s\n' "$1" | grep -c -F -f "$tmp/values"; }
# mode_of <file>: the permission string of the file, as ls prints it.
mode_of() { ls -l "$1" | cut -c1-10; }

# A first run with no .env: the profile, the BI port and the three secrets are pinned; 64 hex characters each, distinct; mode 600;
# the output holds the Superset address and the account line and none of the values.
new_case bifirst
run_install env
secrets_of "$case_dir"
hex_ok=1
distinct=$(sort -u "$tmp/values" | wc -l | tr -d ' ')
while IFS= read -r value; do
  case $value in *[!0-9a-f]* | '') hex_ok=0 ;; esac
  [ "${#value}" -eq 64 ] || hex_ok=0
done < "$tmp/values"
if [ "$rc" -eq 0 ] && [ "$(grep -c '^COMPOSE_PROFILES=bi$' "$case_dir/.env")" = 1 ] && grep -qx "OCUDOCKET_BI_PORT=$bidefault" "$case_dir/.env" \
  && [ "$hex_ok" = 1 ] && [ "$distinct" = 3 ] && [ "$(wc -l < "$tmp/values" | tr -d ' ')" = 3 ]; then
  pass "Superset first run: COMPOSE_PROFILES=bi, the BI port $bidefault and three distinct 64-hex secrets are pinned in .env"
else
  fail "Superset first run: rc $rc, hex $hex_ok, distinct $distinct, profile lines $(grep -c '^COMPOSE_PROFILES=' "$case_dir/.env"), .env names $(sed 's/=.*//' "$case_dir/.env" | tr '\n' ' ')"
fi
if [ "$(mode_of "$case_dir/.env")" = "-rw-------" ]; then pass "Superset first run: .env is mode 600"; else fail "Superset first run: .env is $(mode_of "$case_dir/.env")"; fi
if echo "$out" | grep -qx "  Superset:  http://localhost:$bidefault/" && echo "$out" | grep -qx '  Superset user:  admin (its password is SUPERSET_ADMIN_PASSWORD in .env)' \
  && [ "$(count_in "$out")" = 0 ]; then
  pass "Superset first run: the output prints the Superset address and the account line, and holds none of the three values (count 0)"
else
  fail "Superset first run: the Superset lines are missing, or a value is in the output (count $(count_in "$out")): $(echo "$out" | grep -i superset | grep -v -F -f "$tmp/values")"
fi
ready_line=$(printf '%s\n' "$out" | grep -n 'OcuDocket is ready after' | head -n 1 | cut -d: -f1)
bi_line=$(printf '%s\n' "$out" | grep -n '^  Superset:  ' | head -n 1 | cut -d: -f1)
if [ -n "$ready_line" ] && [ -n "$bi_line" ] && [ "$ready_line" -lt "$bi_line" ] && grep -q '^compose ps --all .* superset$' "$state/calls"; then
  pass "Superset first run: the ready lines come first, and the wait read the superset service"
else
  fail "Superset first run: ready line '$ready_line', Superset line '$bi_line'"
fi

# A second run changes nothing: no profile, port or secret is pinned again, and .env is as it was.
before=$(cat "$case_dir/.env")
run_install env
if [ "$rc" -eq 0 ] && [ "$(cat "$case_dir/.env")" = "$before" ] && [ "$(count_in "$out")" = 0 ] && echo "$out" | grep -q "Superset port $bidefault is already pinned"; then
  pass "Superset second run: .env is byte for byte as it was, the BI port is kept and no value is printed"
else
  fail "Superset second run: rc $rc, .env changed: $(diff <(echo "$before" | sed 's/=.*//') <(sed 's/=.*//' "$case_dir/.env") | head -n 3)"
fi

# A value already there is never replaced, an empty one counts as missing, and a .env that is mode 644 ends at 600.
new_case bikept
printf 'SUPERSET_SECRET_KEY=abc\nSUPERSET_ADMIN_PASSWORD=\n' > "$case_dir/.env"
chmod 644 "$case_dir/.env"
run_install env
admin=$(sed -n 's/^SUPERSET_ADMIN_PASSWORD=//p' "$case_dir/.env" | tail -n 1)
if [ "$rc" -eq 0 ] && [ "$(sed -n 's/^SUPERSET_SECRET_KEY=//p' "$case_dir/.env")" = abc ] && [ "${#admin}" -eq 64 ] \
  && [ "$(grep -c '^OCUDOCKET_BI_PASSWORD=' "$case_dir/.env")" = 1 ] && [ "$(mode_of "$case_dir/.env")" = "-rw-------" ]; then
  pass "Superset secrets: a value already in .env is kept, an empty one is generated, the missing one is added, and .env ends at mode 600"
else
  fail "Superset secrets: key '$(sed -n 's/^SUPERSET_SECRET_KEY=//p' "$case_dir/.env")', admin length ${#admin}, mode $(mode_of "$case_dir/.env")"
fi

# The BI port: the next free port when the default is taken; one already pinned is kept.
python3 -c '
import socket, sys, time
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("127.0.0.1", int(sys.argv[1]))); s.listen(5); time.sleep(120)
' "$bidefault" &
bi_listener_pid=$!
tries=0
while ! (exec 3<>"/dev/tcp/127.0.0.1/$bidefault") 2>/dev/null && [ "$tries" -lt 50 ]; do
  tries=$((tries + 1))
  sleep 0.1
done
new_case bitaken
run_install env
if [ "$rc" -eq 0 ] && grep -qx "OCUDOCKET_BI_PORT=$binext" "$case_dir/.env" && echo "$out" | grep -qx "  Superset:  http://localhost:$binext/"; then
  pass "Superset port taken: the next free port $binext is pinned and printed"
else
  fail "Superset port taken: rc $rc, .env $(sed 's/=.*//' "$case_dir/.env" | tr '\n' ' ')"
fi
new_case bipinned
printf 'OCUDOCKET_BI_PORT=%s\n' "$((bidefault + 7))" > "$case_dir/.env"
run_install env
if [ "$rc" -eq 0 ] && [ "$(grep -c '^OCUDOCKET_BI_PORT=' "$case_dir/.env")" = 1 ] && grep -qx "OCUDOCKET_BI_PORT=$((bidefault + 7))" "$case_dir/.env" && echo "$out" | grep -qx "  Superset:  http://localhost:$((bidefault + 7))/"; then
  pass "Superset port pinned: a port already in .env is kept and printed"
else
  fail "Superset port pinned: rc $rc, .env $(sed 's/=.*//' "$case_dir/.env" | tr '\n' ' ')"
fi
kill "$bi_listener_pid" 2>/dev/null
wait "$bi_listener_pid" 2>/dev/null

# The profile is pinned only when .env has no COMPOSE_PROFILES= line: an empty line and a list without bi are the caller's choice,
# and then no Superset port, secret, wait or line exists.
for profiles in "" "other"; do
  new_case "biprofile-${profiles:-empty}"
  printf 'COMPOSE_PROFILES=%s\n' "$profiles" > "$case_dir/.env"
  run_install env
  if [ "$rc" -eq 0 ] && [ "$(grep -c '^COMPOSE_PROFILES=' "$case_dir/.env")" = 1 ] && grep -qx "COMPOSE_PROFILES=$profiles" "$case_dir/.env" \
    && ! grep -q -e 'SUPERSET' -e 'BI_' "$case_dir/.env" && ! echo "$out" | grep -qi 'superset' && ! grep -q 'superset' "$state/calls" \
    && [ "$(grep -c '^compose up' "$state/calls")" = 1 ] && grep -qx 'compose up -d' "$state/calls"; then
    pass "no bi profile (COMPOSE_PROFILES=$profiles): the line is kept, no Superset port, secret, wait or line exists, and one docker compose up -d starts the stack"
  else
    fail "no bi profile (COMPOSE_PROFILES=$profiles): rc $rc, .env $(sed 's/=.*//' "$case_dir/.env" | tr '\n' ' '): $(echo "$out" | grep -i superset)"
  fi
done
new_case biprofile-list
printf 'COMPOSE_PROFILES=zz,bi\n' > "$case_dir/.env"
run_install env
if [ "$rc" -eq 0 ] && grep -qx 'COMPOSE_PROFILES=zz,bi' "$case_dir/.env" && grep -qx "OCUDOCKET_BI_PORT=$bidefault" "$case_dir/.env" && echo "$out" | grep -q '^  Superset:  '; then
  pass "a profile list that includes bi (zz,bi) is kept and Superset is pinned and waited for"
else
  fail "profile list zz,bi: rc $rc, .env $(sed 's/=.*//' "$case_dir/.env" | tr '\n' ' ')"
fi

# The wait for Superset: it waits through a starting Superset and prints progress lines, then the address.
new_case biwait
printf 'running starting\nrunning starting\nrunning healthy\n' > "$state/bi-ps-seq"
run_install env
if [ "$rc" -eq 0 ] && echo "$out" | grep -q '^Waiting, .*Superset container running, health starting' && echo "$out" | grep -q '^  Superset:  '; then
  pass "Superset wait: a starting Superset is waited out, with progress lines, then its address is printed"
else
  fail "Superset wait: rc $rc: $(echo "$out" | tail -n 8)"
fi

# Superset that never turns healthy: the OcuDocket lines first, then one plain line on standard error naming docker compose logs
# superset, exit 1, and no value in the output.
new_case binever
printf 'running starting\n' > "$state/bi-ps-seq"
run_install env OCUDOCKET_INSTALL_BI_WAIT=2 OCUDOCKET_INSTALL_POLL=1
secrets_of "$case_dir"
ready_line=$(printf '%s\n' "$out" | grep -n 'OcuDocket is ready after' | head -n 1 | cut -d: -f1)
open_line=$(printf '%s\n' "$out" | grep -n '^  Open:  ' | head -n 1 | cut -d: -f1)
fail_line=$(printf '%s\n' "$out" | grep -n 'Superset was not healthy after' | head -n 1 | cut -d: -f1)
logs_line=$(printf '%s\n' "$out" | grep -n 'docker compose logs superset' | head -n 1 | cut -d: -f1)
if [ "$rc" -eq 1 ] && [ -n "$ready_line" ] && [ -n "$open_line" ] && [ -n "$fail_line" ] && [ -n "$logs_line" ] && [ "$open_line" -lt "$fail_line" ] \
  && [ "$fail_line" -le "$logs_line" ] && ! echo "$out" | grep -q '^  Superset:  ' && [ "$(count_in "$out")" = 0 ]; then
  pass "Superset never healthy: the OcuDocket lines first, then a plain line naming docker compose logs superset, exit 1, no value printed"
else
  fail "Superset never healthy: rc $rc, lines ready '$ready_line' open '$open_line' failure '$fail_line' logs '$logs_line': $(echo "$out" | tail -n 6)"
fi
# Superset that stays down fails on the down limit.
new_case bidown
printf 'exited \n' > "$state/bi-ps-seq"
run_install env OCUDOCKET_INSTALL_DOWN=2 OCUDOCKET_INSTALL_POLL=1 OCUDOCKET_INSTALL_BI_WAIT=30
if [ "$rc" -eq 1 ] && echo "$out" | grep -q "Superset's container has not been running for" && echo "$out" | grep -q 'docker compose logs superset' && echo "$out" | grep -q 'OcuDocket is ready after'; then
  pass "Superset down: exit 1 on the down limit, after the OcuDocket lines, pointing to docker compose logs superset"
else
  fail "Superset down: rc $rc: $(echo "$out" | tail -n 5)"
fi
# Superset that cannot be built or started (its up fails, as with no Docker Hub or PyPI): the instance's service was started alone
# first, so OcuDocket installs and prints its lines; then one plain line naming docker compose up -d superset, and exit 1.
new_case biupfail
: > "$state/superset-up-fails"
run_install env
secrets_of "$case_dir"
ups=$(grep '^compose up' "$state/calls" | tr '\n' '|')
open_line=$(printf '%s\n' "$out" | grep -n '^  Open:  ' | head -n 1 | cut -d: -f1)
fail_line=$(printf '%s\n' "$out" | grep -n 'Docker Compose could not build or start Superset' | head -n 1 | cut -d: -f1)
if [ "$rc" -eq 1 ] && [ "$ups" = 'compose up -d iris|compose up -d superset|' ] && [ -n "$open_line" ] && [ -n "$fail_line" ] \
  && [ "$open_line" -lt "$fail_line" ] && echo "$out" | grep -q 'docker compose up -d superset' && ! echo "$out" | grep -q '^  Superset:  ' \
  && ! grep -q '^compose ps --all .* superset$' "$state/calls" && [ "$(count_in "$out")" = 0 ]; then
  pass "Superset up fails: up -d iris first, then up -d superset; OcuDocket's lines, then a plain line naming docker compose up -d superset, exit 1"
else
  fail "Superset up fails: rc $rc, ups '$ups', lines open '$open_line' failure '$fail_line': $(echo "$out" | tail -n 4 | grep -v -F -f "$tmp/values")"
fi

# --- Superset, QA re-run (Story 8.5) ---

# A profile list is read by whole names: bifoo and abi,xbi do not turn Superset on (no port, no secret, no Superset line, no wait),
# and the wildcard * (all profiles, Compose's own meaning) does.
for profiles in "bifoo" "abi,xbi"; do
  new_case "bi-notbi-$profiles"
  printf 'COMPOSE_PROFILES=%s\n' "$profiles" > "$case_dir/.env"
  run_install env
  if [ "$rc" -eq 0 ] && ! grep -q -e 'SUPERSET' -e 'BI_' "$case_dir/.env" && ! echo "$out" | grep -qi 'superset' && ! grep -q 'superset' "$state/calls"; then
    pass "profile name $profiles is not bi: no Superset port, secret, line or wait"
  else
    fail "profile name $profiles is not bi: rc $rc, .env $(sed 's/=.*//' "$case_dir/.env" | tr '\n' ' ')"
  fi
done
new_case bi-star
printf 'COMPOSE_PROFILES=*\n' > "$case_dir/.env"
run_install env
if [ "$rc" -eq 0 ] && grep -qx 'COMPOSE_PROFILES=\*' "$case_dir/.env" && grep -qx "OCUDOCKET_BI_PORT=$bidefault" "$case_dir/.env" && echo "$out" | grep -q '^  Superset:  '; then
  pass "profile * (all profiles) turns Superset on: the port and secrets are pinned and Superset is waited for"
else
  fail "profile *: rc $rc, .env $(sed 's/=.*//' "$case_dir/.env" | tr '\n' ' ')"
fi

# The BI port is never the web port: with the web port pinned at the default BI port, the BI port is the next one.
new_case bi-sameport
printf 'OCUDOCKET_WEB_PORT=%s\n' "$bidefault" > "$case_dir/.env"
run_install env
if [ "$rc" -eq 0 ] && grep -qx "OCUDOCKET_BI_PORT=$binext" "$case_dir/.env" && ! grep -qx "OCUDOCKET_BI_PORT=$bidefault" "$case_dir/.env"; then
  pass "Superset port against the web port: the BI port skips a port that the web port holds ($binext, not $bidefault)"
else
  fail "Superset port against the web port: rc $rc, web port $(sed -n 's/^OCUDOCKET_WEB_PORT=//p' "$case_dir/.env"), BI port $(sed -n 's/^OCUDOCKET_BI_PORT=//p' "$case_dir/.env")"
fi

# A .env whose last line has no newline: every added line starts on its own line, and the old last line is intact. The web port
# comes first, so that the profile line is the first thing appended and the repair in env_append is what is reached.
new_case bi-nonewline
printf 'OCUDOCKET_WEB_PORT=%s\nOCUDOCKET_USER=pat' "$default" > "$case_dir/.env"
run_install env
bad=""
grep -qx 'OCUDOCKET_USER=pat' "$case_dir/.env" || bad="$bad user-line"
grep -qx 'COMPOSE_PROFILES=bi' "$case_dir/.env" || bad="$bad profile-line"
grep -qx "OCUDOCKET_BI_PORT=$bidefault" "$case_dir/.env" || bad="$bad port-line"
for name in $secret_names; do
  [ "$(sed -n "s/^$name=//p" "$case_dir/.env" | tr -d '\n' | wc -c | tr -d ' ')" = 64 ] || bad="$bad $name"
done
if [ "$rc" -eq 0 ] && [ -z "$bad" ]; then pass "a .env with no newline at the end: the old line is intact and each added line is on its own line"; else fail "a .env with no newline at the end: rc $rc, bad:$bad"; fi

# A secret that cannot be made 64 hex characters long (od short, od not hex, od silent) stops the install before docker compose up,
# with a plain line and exit 1, and no secret half-written.
mkdir -p "$tmp/badod-short" "$tmp/badod-text" "$tmp/badod-none"
printf '#!/bin/sh\necho "00 11 22"\n' > "$tmp/badod-short/od"
printf '#!/bin/sh\necho "zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz zz"\n' > "$tmp/badod-text/od"
printf '#!/bin/sh\nexit 1\n' > "$tmp/badod-none/od"
chmod +x "$tmp/badod-short/od" "$tmp/badod-text/od" "$tmp/badod-none/od"
for kind in short text none; do
  new_case "bi-od-$kind"
  run_install env PATH="$fake:$tmp/badod-$kind:$PATH"
  if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'A secret could not be generated' && ! grep -q '^compose up' "$state/calls" && [ "$(grep -c '^SUPERSET_SECRET_KEY=.' "$case_dir/.env")" = 0 ]; then
    pass "od $kind: no 64-hex secret, so the install stops with a plain line before docker compose up and no key is written"
  else
    fail "od $kind: rc $rc, up called $(grep -c '^compose up' "$state/calls"): $out"
  fi
done

# No secret reaches a docker call (its arguments are logged), and none is written anywhere but .env.
new_case bi-argv
run_install env
secrets_of "$case_dir"
elsewhere=$(grep -rlF -f "$tmp/values" "$case_dir" 2>/dev/null | grep -v '/\.env$' | wc -l | tr -d ' ')
if [ "$rc" -eq 0 ] && [ "$(count_in "$(cat "$state/calls")")" = 0 ] && [ "$elsewhere" = 0 ] && [ "$(wc -l < "$tmp/values" | tr -d ' ')" = 3 ]; then
  pass "Superset secrets: none is in any docker argument (count 0), and none is in a file of the folder other than .env"
else
  fail "Superset secrets: in docker calls $(count_in "$(cat "$state/calls")"), in other files $elsewhere"
fi

# Two installs share no secret: the generator draws fresh values each time. Both installs are this case's own.
new_case bi-one
run_install env
secrets_of "$case_dir"
cp "$tmp/values" "$tmp/values-first"
new_case bi-other
run_install env
secrets_of "$case_dir"
shared=$(cat "$tmp/values-first" "$tmp/values" | sort | uniq -d | wc -l | tr -d ' ')
if [ "$rc" -eq 0 ] && [ "$shared" = 0 ] && [ "$(sort -u "$tmp/values" | wc -l | tr -d ' ')" = 3 ] && [ "$(sort -u "$tmp/values-first" | grep -c .)" = 3 ]; then
  pass "two installs share no generated value (shared count 0)"
else
  fail "two installs share $shared generated values"
fi

# The wait ceiling covers the installer's own waits (R-20, DW-73).
installer_param() { sed -n "s/^Parameter $1 = \([0-9][0-9]*\);.*/\1/p" "$root/src/OcuDocket/Ops/AfterInstall.cls" | head -n 1; }
ceiling=$(sed -n 's/^max_wait=.*secs_of OCUDOCKET_INSTALL_WAIT \([0-9][0-9]*\)).*/\1/p' "$root/install.sh" | head -n 1)
changes_wait=$(installer_param ChangesWait)
command_wait=$(installer_param CommandWait)
listed_wait=$(installer_param ListedWait)
weather_stop_wait=$(installer_param WeatherStopWait)
update_wait=$(installer_param UpdateWait); run_updates=$(grep -c '\.\.UpdateProduction(' "$root/src/OcuDocket/Ops/AfterInstall.cls"); update_timeout=$(installer_param ProductionUpdateTimeout); update_retries=$(installer_param ProductionUpdateRetries)
# item_starts: the items AfterInstall starts, each waiting up to ChangesWait (its calls of the one StartItem helper).
item_starts=$(grep -c '\.\.StartItem(' "$root/src/OcuDocket/Ops/AfterInstall.cls")
# count_install_commands <folder>: the classes outside a Test folder (below the folder) that declare an InstallOrder of 1 or more,
# typed or not, with keywords or not, quoted or not.
count_install_commands() {
  (cd "$1" 2>/dev/null && grep -rlE '^[[:space:]]*Parameter[[:space:]]+InstallOrder([[:space:]]+As[[:space:]]+[%A-Za-z.]+)?([[:space:]]*\[[^]]*\])?[[:space:]]*=[[:space:]]*"?0*[1-9][0-9]*"?[[:space:]]*;' --include='*.cls' . 2>/dev/null) | grep -vc '/Test/'
}
install_commands=$(count_install_commands "$root/src/OcuDocket")
ceiling_ok=1
for pair in "default:$ceiling" "ChangesWait:$changes_wait" "UpdateWait:$update_wait" "starts:$item_starts" "CommandWait:$command_wait" "ListedWait:$listed_wait" "WeatherStopWait:$weather_stop_wait" "commands:$install_commands" "updates:$run_updates" "ProductionUpdateTimeout:$update_timeout" "ProductionUpdateRetries:$update_retries"; do
  case ${pair#*:} in
    '' | *[!0-9]*) fail "wait ceiling: a number could not be read (${pair%%:*} '${pair#*:}')"; ceiling_ok=0 ;;
  esac
done
if [ "$ceiling_ok" = 1 ]; then
  run_update_wait=$(((update_retries + 1) * (60 + 2 * update_timeout) + update_retries)); needed=$((300 + 2 * (changes_wait + update_wait) * item_starts + 2 * weather_stop_wait + run_update_wait * run_updates + command_wait * install_commands + listed_wait + 120))
  if [ "$ceiling" -ge "$needed" ]; then
    pass "wait ceiling: the default $ceiling s covers the installer's waits ($needed s: 300 + 2 x ($changes_wait + $update_wait) x $item_starts + 2 x WeatherStopWait $weather_stop_wait + the production update $run_update_wait x $run_updates + $command_wait x $install_commands + $listed_wait + 120)"
  else
    fail "wait ceiling: install.sh waits $ceiling s by default, but the installer's own waits need $needed s (300 + 2 x ($changes_wait + $update_wait) x $item_starts + 2 x WeatherStopWait $weather_stop_wait + the production update $run_update_wait x $run_updates + $command_wait x $install_commands + $listed_wait + 120): raise OCUDOCKET_INSTALL_WAIT's default"
  fi
fi

# The Superset wait is at least its health check's start period (Epic 8 A-4).
bi_default=$(sed -n 's/^bi_wait=.*secs_of OCUDOCKET_INSTALL_BI_WAIT \([0-9][0-9]*\)).*/\1/p' "$root/install.sh" | head -n 1)
start_period=$(awk '/^  [A-Za-z0-9_.-]+:/ { in_bi = ($1 == "superset:") } in_bi && $1 == "start_period:" { sub(/s$/, "", $2); print $2; exit }' "$root/docker-compose.yml")
case "$bi_default:$start_period" in
  :* | *: | *[!0-9:]*) fail "Superset wait: a number could not be read (default '$bi_default', start period '$start_period')" ;;
  *)
    if [ "$bi_default" -ge "$start_period" ]; then
      pass "Superset wait: the default $bi_default s covers its health check's start period ($start_period s)"
    else
      fail "Superset wait: install.sh waits $bi_default s for Superset by default, below its health check's start period of $start_period s: raise OCUDOCKET_INSTALL_BI_WAIT's default"
    fi ;;
esac

# The waits install.sh's header and the ChangesWait doc state in words equal the defaults, 2 x (ChangesWait + UpdateWait) and AfterInstall's terms (Story 30.20).
hdr_text=$(grep '^#' "$root/install.sh" | sed 's/^# *//' | tr '\n' ' ')
hdr_num() { printf '%s' "$hdr_text" | grep -o "$1" | head -n 1 | grep -o '[0-9][0-9]*'; }
hdr_exit=$(hdr_num 'not healthy [0-9][0-9]* s after')
hdr_sum=$(hdr_num 'The [0-9][0-9]* s are the installer')
hdr_bi=$(hdr_num 'waits up to [0-9][0-9]* s for Superset')
hdr_ovr_wait=$(hdr_num 'a healthy container ([0-9][0-9]*)')
hdr_ovr_bi=$(hdr_num 'a healthy Superset ([0-9][0-9]*)')
hdr_start=$(hdr_num 'is inside the [0-9][0-9]* s)')
doc_start=$(grep -o 'within the [0-9][0-9]* seconds' "$root/src/OcuDocket/Ops/AfterInstall.cls" | head -n 1 | grep -o '[0-9][0-9]*')
per_start=$((2 * (changes_wait + update_wait))); hdr_terms="2 x ($changes_wait + $update_wait) s each|about $((changes_wait + 1 + update_wait)) s, is inside|300 + 2 x ($changes_wait + $update_wait) x $item_starts + 2 x $weather_stop_wait + $((run_update_wait * run_updates)) + $install_commands x $command_wait + $listed_wait + 120."
hdr_missing=$(printf '%s\n' "$hdr_terms" | tr '|' '\n' | while IFS= read -r term; do printf '%s' "$hdr_text" | grep -qF "$term" || printf "'%s' " "$term"; done)
if [ "$hdr_exit:$hdr_sum:$hdr_ovr_wait" = "$ceiling:$ceiling:$ceiling" ] && [ "$hdr_bi:$hdr_ovr_bi" = "$bi_default:$bi_default" ] && [ "$hdr_start:$doc_start" = "$per_start:$per_start" ] && [ -z "$hdr_missing" ]; then
  pass "install.sh's header and the ChangesWait doc state the defaults ($ceiling s, Superset $bi_default s) and the per-start bound ($per_start s) that the code holds"
else
  fail "install.sh's header or the ChangesWait doc states a wait that is not the code's (container: exit '$hdr_exit', sum '$hdr_sum', override '$hdr_ovr_wait', default '$ceiling'; Superset: sentence '$hdr_bi', override '$hdr_ovr_bi', default '$bi_default'; per start: header '$hdr_start', doc '$doc_start', 2 x (ChangesWait + UpdateWait) '$per_start'; AfterInstall's terms not in the header: $hdr_missing)"
fi

# AC5 of Story 30.20: beside each of the two waits the header gives the local run and hosted run 49778391326, the unmeasured part (inference).
basis_runs=$(printf '%s' "$hdr_text" | grep -o 'rehearsal run 49778391326' | wc -l | tr -d ' ')
basis_inf=$(printf '%s' "$hdr_text" | grep -o '(inference' | wc -l | tr -d ' ')
basis_local=$(printf '%s' "$hdr_text" | grep -o 'Locally (20[0-9-]* UTC,' | wc -l | tr -d ' ')
if [ "$basis_runs" -ge 2 ] && [ "$basis_inf" -ge 2 ] && [ "$basis_local" -ge 2 ]; then
  pass "install.sh's header gives each changed wait its local measurement and the hosted run 49778391326, with the unmeasured parts labeled (inference)"
else
  fail "install.sh's header lacks a measured basis beside a changed wait (hosted run named $basis_runs of 2, local run $basis_local of 2, (inference) $basis_inf of 2)"
fi

# WeatherStopWait covers one weather attempt's worst case (DW-373).
weather_param() { sed -n "s/^Parameter $1 = \([0-9][0-9]*\);.*/\1/p" "$root/src/OcuDocket/Flow/Weather.cls" | head -n 1; }
weather_timeout=$(weather_param Timeout)
weather_pause=$(weather_param Pause)
stations_tried=$(sed -n 's/^STATIONS_TRIED = \([0-9][0-9]*\)$/\1/p' "$root/python/ocudocket_io/weather_feed.py" | head -n 1)
case "$weather_timeout:$weather_pause:$stations_tried:$weather_stop_wait" in
  *::* | :* | *: | *[!0-9:]*)
    fail "weather stop wait: a number could not be read (Timeout '$weather_timeout', Pause '$weather_pause', STATIONS_TRIED '$stations_tried', WeatherStopWait '$weather_stop_wait')" ;;
  *)
    worst=$(((2 + stations_tried) * (2 * weather_timeout + weather_pause)))
    if [ "$weather_stop_wait" -ge "$worst" ]; then
      pass "weather stop wait: WeatherStopWait $weather_stop_wait s covers one attempt's worst case ($worst s: (2 + $stations_tried) x (2 x $weather_timeout + $weather_pause))"
    else
      fail "weather stop wait: WeatherStopWait is $weather_stop_wait s, below one weather attempt's worst case of $worst s ((2 + $stations_tried) x (2 x $weather_timeout + $weather_pause)): raise it, and install.sh's default with it"
    fi ;;
esac

# The counter itself: install-time commands are counted in any form, a base class and a test class are not, and a folder named
# Test above the counted folder changes nothing.
cnt=$tmp/Test/count
mkdir -p "$cnt/Flow" "$cnt/Test"
printf 'Class A.One Extends %%RegisteredObject\n{\n\nParameter InstallOrder As %%Integer = 2;\n\n}\n' > "$cnt/Flow/One.cls"
printf 'Class A.Two Extends %%RegisteredObject\n{\n\nParameter InstallOrder [ Final ] = "3";\n\n}\n' > "$cnt/Flow/Two.cls"
printf 'Class A.Base Extends %%RegisteredObject\n{\n\nParameter InstallOrder As INTEGER = 0;\n\n}\n' > "$cnt/Flow/Base.cls"
printf 'Class A.T Extends %%RegisteredObject\n{\n\nParameter InstallOrder = 5;\n\n}\n' > "$cnt/Test/T.cls"
counted=$(count_install_commands "$cnt")
if [ "$counted" = 2 ]; then
  pass "wait ceiling: the counter finds the two install-time commands (typed 2, and quoted 3 with a keyword) and not the base class (0) or a test class, under a folder named Test"
else
  fail "wait ceiling: the counter found '$counted' install-time commands in a folder that holds exactly two"
fi

# The dataset checks: printed once each across polls, in order, without the prefix; an older session's lines are not printed.
new_case checks
printf 'running starting\nrunning starting\nrunning starting\nrunning healthy\n' > "$state/ps-seq"
printf '2026-12-01T10:00:00Z after-start: first install begins\nSTEP package loaded 0.1.0\nCHECK SC_Data.Carrier holds 3 rows, as carriers.csv says\n' > "$state/log-2"
printf '2026-11-30T10:00:00Z after-start: first install begins\nCHECK SC_Data.OldTable holds 1 rows, as old.csv says\n2026-12-01T10:00:00Z after-start: reload install begins\nSTEP package loaded 0.1.0\nCHECK SC_Data.Carrier holds 3 rows, as carriers.csv says\nCHECK SC_Data.Customer holds 10 rows, as customers.csv says\nRESULT OK 0.1.0\n' > "$state/log-3"
run_install env
carrier=$(printf '%s\n' "$out" | grep -c '^SC_Data.Carrier holds 3 rows, as carriers.csv says$')
customer=$(printf '%s\n' "$out" | grep -c '^SC_Data.Customer holds 10 rows, as customers.csv says$')
carrier_line=$(printf '%s\n' "$out" | grep -n '^SC_Data.Carrier ' | head -n 1 | cut -d: -f1)
customer_line=$(printf '%s\n' "$out" | grep -n '^SC_Data.Customer ' | head -n 1 | cut -d: -f1)
ready_line=$(printf '%s\n' "$out" | grep -n 'OcuDocket is ready after' | head -n 1 | cut -d: -f1)
if [ "$rc" -eq 0 ] && [ "$carrier" = 1 ] && [ "$customer" = 1 ] && [ -n "$carrier_line" ] && [ -n "$customer_line" ] && [ -n "$ready_line" ] \
  && [ "$carrier_line" -lt "$customer_line" ] && [ "$customer_line" -lt "$ready_line" ] && ! printf '%s\n' "$out" | grep -q 'CHECK '; then
  pass "dataset checks: each CHECK line is printed once across polls, in order, without its prefix, before ready"
else
  fail "dataset checks: rc $rc, carrier $carrier, customer $customer: $out"
fi
if ! printf '%s\n' "$out" | grep -q 'OldTable'; then pass "dataset checks: a line of an older install session is not printed"; else fail "dataset checks: an older session's line was printed: $out"; fi

# A SKIP line (a check that did not run) among the CHECK lines is printed once, in order, without its prefix, before ready.
new_case checksskip
printf 'running starting\nrunning starting\nrunning starting\nrunning healthy\n' > "$state/ps-seq"
printf '2026-12-01T10:00:00Z after-start: first install begins\nSTEP package loaded 0.1.0\nCHECK SC_Data.Carrier holds 3 rows, as carriers.csv says\nCHECK SC_Data.Customer holds 10 rows, as customers.csv says\n' > "$state/log-2"
printf '2026-12-01T10:00:00Z after-start: first install begins\nSTEP package loaded 0.1.0\nCHECK SC_Data.Carrier holds 3 rows, as carriers.csv says\nCHECK SC_Data.Customer holds 10 rows, as customers.csv says\nSKIP The figure comparison is skipped: the dataset second has no expected/ folder for 2026-12-11.\nRESULT OK 0.1.0\n' > "$state/log-3"
run_install env
carrier_line=$(printf '%s\n' "$out" | grep -n '^SC_Data.Carrier holds' | head -n 1 | cut -d: -f1)
customer_line=$(printf '%s\n' "$out" | grep -n '^SC_Data.Customer holds' | head -n 1 | cut -d: -f1)
skip_line=$(printf '%s\n' "$out" | grep -n '^The figure comparison is skipped: the dataset second has no expected/ folder for 2026-12-11.$' | head -n 1 | cut -d: -f1)
skip_count=$(printf '%s\n' "$out" | grep -c 'The figure comparison is skipped')
ready_line=$(printf '%s\n' "$out" | grep -n 'OcuDocket is ready after' | head -n 1 | cut -d: -f1)
if [ "$rc" -eq 0 ] && [ "$skip_count" = 1 ] && [ -n "$carrier_line" ] && [ -n "$customer_line" ] && [ -n "$skip_line" ] && [ -n "$ready_line" ] \
  && [ "$carrier_line" -lt "$customer_line" ] && [ "$customer_line" -lt "$skip_line" ] && [ "$skip_line" -lt "$ready_line" ] && ! printf '%s\n' "$out" | grep -qE '^(CHECK|SKIP) '; then
  pass "dataset checks: a SKIP line is printed once, in order, without its prefix, before ready"
else
  fail "dataset checks, SKIP line: rc $rc, skips $skip_count: $out"
fi

# A failure after some checks: the checks first, then the failure message, exit 1.
new_case checksfailed
printf 'running starting\n' > "$state/ps-seq"
printf '2026-12-01T10:00:00Z after-start: first install begins\nCHECK SC_Data.Carrier holds 3 rows, as carriers.csv says\nOcuDocket could not be installed: OcuDocket was not installed: SC_Data.Customer (customers.csv) holds 9 rows after the load.\n' > "$state/log-1"
printf 'OcuDocket could not be installed: OcuDocket was not installed: SC_Data.Customer (customers.csv) holds 9 rows after the load.\n' > "$state/failed"
run_install env OCUDOCKET_INSTALL_WAIT=5
check_line=$(printf '%s\n' "$out" | grep -n '^SC_Data.Carrier holds 3 rows' | head -n 1 | cut -d: -f1)
failed_line=$(printf '%s\n' "$out" | grep -n 'holds 9 rows after the load' | head -n 1 | cut -d: -f1)
if [ "$rc" -eq 1 ] && [ -n "$check_line" ] && [ -n "$failed_line" ] && [ "$check_line" -lt "$failed_line" ]; then
  pass "dataset checks, failed: the passed checks are printed first, then the failure message, exit 1"
else
  fail "dataset checks, failed: rc $rc, check line '$check_line', failed line '$failed_line': $out"
fi

# No healthy state in time.
new_case slow
printf 'running starting\n' > "$state/ps-seq"
run_install env OCUDOCKET_INSTALL_WAIT=2 OCUDOCKET_INSTALL_POLL=1
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'not healthy after' && echo "$out" | grep -q 'docker compose logs'; then pass "no healthy state in time: exit 1 pointing to docker compose logs"; else fail "no healthy state in time: rc $rc: $out"; fi

# --- Tableau (Story 31.1) ---

# tab_secret <case dir>: the case's Tableau password into $tmp/values (empty when there is none).
tab_secret() { sed -n 's/^OCUDOCKET_TABLEAU_PASSWORD=//p' "$1/.env" | tail -n 1 > "$tmp/values"; }
tab_lines_ok() {
  printf '%s\n' "$1" | grep -qx "  Tableau:  jdbc:IRIS://127.0.0.1:$2/SC" && printf '%s\n' "$1" | grep -qx '  Tableau account:  ocudocket_tableau (its password is OCUDOCKET_TABLEAU_PASSWORD in .env)'
}

# A first run with the opt-in: the three lines are pinned once, the port is the override's default, the password is 64 hex characters,
# .env is mode 600, and the output holds the two closing lines after the ready lines and no value.
new_case tabfirst
printf 'OCUDOCKET_TABLEAU=1\nCOMPOSE_PROFILES=\n' > "$case_dir/.env"
run_install env
tab_secret "$case_dir"
hex_ok=1
value=$(cat "$tmp/values")
case $value in *[!0-9a-f]* | '') hex_ok=0 ;; esac
[ "${#value}" -eq 64 ] || hex_ok=0
if [ "$rc" -eq 0 ] && [ "$(grep -c '^COMPOSE_FILE=' "$case_dir/.env")" = 1 ] && grep -qx 'COMPOSE_FILE=docker-compose.yml:bi/tableau/compose.yml' "$case_dir/.env" \
  && [ "$(grep -c '^OCUDOCKET_TABLEAU_PORT=' "$case_dir/.env")" = 1 ] && grep -qx "OCUDOCKET_TABLEAU_PORT=$tabdefault" "$case_dir/.env" \
  && [ "$(grep -c '^OCUDOCKET_TABLEAU_PASSWORD=' "$case_dir/.env")" = 1 ] && [ "$hex_ok" = 1 ]; then
  pass "Tableau first run: COMPOSE_FILE names the override, the Tableau port $tabdefault and a 64-hex password are pinned once in .env"
else
  fail "Tableau first run: rc $rc, hex $hex_ok, .env names $(sed 's/=.*//' "$case_dir/.env" | tr '\n' ' '): $(echo "$out" | tail -n 4)"
fi
if [ "$(mode_of "$case_dir/.env")" = "-rw-------" ]; then pass "Tableau first run: .env is mode 600"; else fail "Tableau first run: .env is $(mode_of "$case_dir/.env")"; fi
elsewhere=$(grep -rlF -f "$tmp/values" "$case_dir" 2>/dev/null | grep -v '/\.env$' | wc -l | tr -d ' ')
if [ -s "$tmp/values" ] && [ "$elsewhere" = 0 ]; then pass "Tableau first run: the password is in no file of the folder other than .env"; else fail "Tableau first run: the password is in $elsewhere other file(s) of the folder"; fi
ready_line=$(printf '%s\n' "$out" | grep -n 'OcuDocket is ready after' | head -n 1 | cut -d: -f1)
tab_line=$(printf '%s\n' "$out" | grep -n '^  Tableau:  ' | head -n 1 | cut -d: -f1)
if tab_lines_ok "$out" "$tabdefault" && [ -n "$ready_line" ] && [ -n "$tab_line" ] && [ "$ready_line" -lt "$tab_line" ] && [ "$(count_in "$out")" = 0 ] && [ "$(count_in "$(cat "$state/calls")")" = 0 ]; then
  pass "Tableau first run: the closing lines follow the ready lines, and the password is in no output line and no docker argument (count 0)"
else
  fail "Tableau first run: closing lines missing or out of order, or the password is printed (output count $(count_in "$out"), docker calls $(count_in "$(cat "$state/calls")")): $(echo "$out" | grep -i tableau | grep -v -F -f "$tmp/values")"
fi

# A second run changes nothing and prints the same two lines.
before=$(cat "$case_dir/.env")
run_install env
if [ "$rc" -eq 0 ] && [ "$(cat "$case_dir/.env")" = "$before" ] && tab_lines_ok "$out" "$tabdefault" && [ "$(count_in "$out")" = 0 ] && echo "$out" | grep -q "Tableau port $tabdefault is already pinned"; then
  pass "Tableau second run: .env is byte for byte as it was, the port is kept, the two lines are printed and no value is"
else
  fail "Tableau second run: rc $rc, .env changed: $(diff <(echo "$before" | sed 's/=.*//') <(sed 's/=.*//' "$case_dir/.env") | head -n 3)"
fi

# The port: the next free one when the override's default is taken.
python3 -c '
import socket, sys, time
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("127.0.0.1", int(sys.argv[1]))); s.listen(5); time.sleep(120)
' "$tabdefault" &
tab_listener_pid=$!
tries=0
while ! (exec 3<>"/dev/tcp/127.0.0.1/$tabdefault") 2>/dev/null && [ "$tries" -lt 50 ]; do
  tries=$((tries + 1))
  sleep 0.1
done
new_case tabtaken
printf 'OCUDOCKET_TABLEAU=1\nCOMPOSE_PROFILES=\n' > "$case_dir/.env"
run_install env
if [ "$rc" -eq 0 ] && grep -qx "OCUDOCKET_TABLEAU_PORT=$tabnext" "$case_dir/.env" && tab_lines_ok "$out" "$tabnext"; then
  pass "Tableau port taken: the next free port $tabnext is pinned and printed"
else
  fail "Tableau port taken: rc $rc, .env $(sed 's/=.*//' "$case_dir/.env" | tr '\n' ' ')"
fi
kill "$tab_listener_pid" 2>/dev/null
wait "$tab_listener_pid" 2>/dev/null

# A COMPOSE_FILE line that does not name the override stops the install before anything is changed.
new_case tabconflict
printf 'OCUDOCKET_TABLEAU=1\nCOMPOSE_FILE=docker-compose.yml\n' > "$case_dir/.env"
chmod 644 "$case_dir/.env"
before=$(cat "$case_dir/.env")
run_install env
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'does not name bi/tableau/compose.yml' && echo "$out" | grep -q 'Nothing was changed' && [ "$(cat "$case_dir/.env")" = "$before" ] \
  && [ "$(mode_of "$case_dir/.env")" = "-rw-r--r--" ] && ! grep -q '^compose up' "$state/calls"; then
  pass "Tableau with a COMPOSE_FILE line that does not name the override: exit 1 with a plain message, .env as it was, and no compose up"
else
  fail "Tableau conflict: rc $rc, .env changed $([ "$(cat "$case_dir/.env")" = "$before" ] && echo no || echo yes): $(echo "$out" | tail -n 3)"
fi

# A Tableau password that cannot be made 64 hex characters long (od short, od not hex, od silent) stops the install before docker
# compose up, with a plain line and exit 1, and no empty or half-written password line, and the override is not selected.
for kind in short text none; do
  new_case tabod-$kind
  printf 'OCUDOCKET_TABLEAU=1\nCOMPOSE_PROFILES=\n' > "$case_dir/.env"
  run_install env PATH="$fake:$tmp/badod-$kind:$PATH"
  if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'A secret could not be generated' && ! grep -q '^compose up' "$state/calls" && [ "$(grep -c '^OCUDOCKET_TABLEAU_PASSWORD=' "$case_dir/.env")" = 0 ] \
    && [ "$(grep -c '^COMPOSE_FILE=' "$case_dir/.env")" = 0 ]; then
    pass "Tableau, od $kind: no 64-hex password, so the install stops with a plain line before docker compose up, no password line is written and no COMPOSE_FILE line selects the override"
  else
    fail "Tableau, od $kind: rc $rc, up called $(grep -c '^compose up' "$state/calls"), password lines $(grep -c '^OCUDOCKET_TABLEAU_PASSWORD=' "$case_dir/.env"), COMPOSE_FILE lines $(grep -c '^COMPOSE_FILE=' "$case_dir/.env"): $out"
  fi
done

# A Tableau port exported in the caller's shell does not decide the port: .env and the override's default do.
new_case tabshellport
printf 'OCUDOCKET_TABLEAU=1\nCOMPOSE_PROFILES=\n' > "$case_dir/.env"
run_install env OCUDOCKET_TABLEAU_PORT=1
if [ "$rc" -eq 0 ] && grep -qx "OCUDOCKET_TABLEAU_PORT=$tabdefault" "$case_dir/.env" && grep -qx 'up-port2 unset' "$state/calls" && tab_lines_ok "$out" "$tabdefault"; then
  pass "Tableau port exported in the shell: it does not reach docker compose, and the port pinned in .env is the override's default $tabdefault"
else
  fail "Tableau port exported in the shell: rc $rc, .env holds $(grep '^OCUDOCKET_TABLEAU_PORT=' "$case_dir/.env" | tr '\n' ' '): $(echo "$out" | tail -n 3)"
fi

# A COMPOSE_FILE line that names the override is kept, once; a password already there is kept.
new_case tabkept
printf 'OCUDOCKET_TABLEAU=1\nCOMPOSE_PROFILES=\nCOMPOSE_FILE=docker-compose.yml:bi/tableau/compose.yml\nOCUDOCKET_TABLEAU_PASSWORD=abc\n' > "$case_dir/.env"
run_install env
if [ "$rc" -eq 0 ] && [ "$(grep -c '^COMPOSE_FILE=' "$case_dir/.env")" = 1 ] && [ "$(sed -n 's/^OCUDOCKET_TABLEAU_PASSWORD=//p' "$case_dir/.env")" = abc ] && tab_lines_ok "$out" "$tabdefault"; then
  pass "Tableau kept: a COMPOSE_FILE line that names the override and a password already in .env are kept, and the lines are printed"
else
  fail "Tableau kept: rc $rc, .env $(sed 's/=.*//' "$case_dir/.env" | tr '\n' ' ')"
fi

# No opt-in (nothing, 0, or an empty value): no Tableau or COMPOSE_FILE line, nothing printed, no mention in the docker calls.
for optin in unset 0 ""; do
  new_case "tabno-${optin:-empty}"
  printf 'COMPOSE_PROFILES=\n' > "$case_dir/.env"
  if [ "$optin" != unset ]; then printf 'OCUDOCKET_TABLEAU=%s\n' "$optin" >> "$case_dir/.env"; fi
  run_install env
  if [ "$rc" -eq 0 ] && ! grep -q -e 'TABLEAU_PORT' -e 'TABLEAU_PASSWORD' -e '^COMPOSE_FILE=' "$case_dir/.env" && ! echo "$out" | grep -qi 'tableau' && ! grep -qi 'tableau' "$state/calls"; then
    pass "no Tableau opt-in (OCUDOCKET_TABLEAU=${optin:-empty}, or none): no Tableau or COMPOSE_FILE line, no password, nothing printed"
  else
    fail "no Tableau opt-in (OCUDOCKET_TABLEAU=${optin:-empty}): rc $rc, .env $(sed 's/=.*//' "$case_dir/.env" | tr '\n' ' ')"
  fi
done

# With the Superset default on as well, both blocks run, and the Superset lines are as they were.
new_case tabwithbi
printf 'OCUDOCKET_TABLEAU=1\n' > "$case_dir/.env"
run_install env
secrets_of "$case_dir"
if [ "$rc" -eq 0 ] && tab_lines_ok "$out" "$tabdefault" && echo "$out" | grep -qx "  Superset:  http://localhost:$bidefault/" && echo "$out" | grep -qx '  Superset user:  admin (its password is SUPERSET_ADMIN_PASSWORD in .env)' \
  && [ "$(count_in "$out")" = 0 ] && ! grep -q '^OCUDOCKET_BI_PASSWORD=$' "$case_dir/.env" && [ "$(grep -c '^OCUDOCKET_TABLEAU_PASSWORD=' "$case_dir/.env")" = 1 ] \
  && [ "$(sed -n 's/^OCUDOCKET_TABLEAU_PASSWORD=//p' "$case_dir/.env")" != "$(sed -n 's/^OCUDOCKET_BI_PASSWORD=//p' "$case_dir/.env")" ]; then
  pass "Tableau beside Superset: both blocks run, the Superset lines are printed as before, and the two accounts' passwords differ"
else
  fail "Tableau beside Superset: rc $rc: $(echo "$out" | tail -n 6)"
fi

[ "$fails" -eq 0 ]
