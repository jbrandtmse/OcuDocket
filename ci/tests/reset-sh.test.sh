#!/usr/bin/env bash
# Tier 1, hermetic: reset.sh against a fake docker, run from a temporary copy. Pins:
#   - docker missing, the service not running, and no saved copy yet: a plain message, exit 1, nothing changed (no flag
#     written, no restart);
#   - a flag that cannot be written: exit 1, no restart;
#   - the success path: the flag `restore` is written into the sibling folder first, then exactly one restart, then the script
#     waits through "starting" until healthy, prints one line and exits 0;
#   - a container that never gets healthy: exit 1 pointing to docker compose logs;
#   - a failure message that the container wrote after the flag (a failed restore): printed with the logs hint, exit 1, at once;
#     one older than the flag is a leftover and is ignored.
# Needs bash and nothing from Docker. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-resetsh.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# The fake docker. State lives in $FAKE_DIR: calls (a log, one line per call), ps-seq (one "<state> <health>" line per
# `compose ps`, the last repeated), no-saved (present: the saved-copy test fails), flag-fails and restart-fails (present: that call fails),
# restart-failed (its text: the restart writes it into `failed` a second later), restart-clears-flag (present: the restart removes the flag). The shell commands that reset.sh runs inside the
# container run for real against the folder durable/ in $FAKE_DIR, with /durable replaced by it, under dash where this machine
# has it: the container's /bin/sh is dash, whose `-nt` is false when the second file is missing (bash's is true).
fake=$tmp/fake
mkdir -p "$fake"
cat > "$fake/docker" <<'EOS'
#!/bin/sh
printf '%s\n' "$*" | tr '\n' ' ' >> "$FAKE_DIR/calls"
echo >> "$FAKE_DIR/calls"
case $1 in
  version) echo 29.0.0 ;;
  compose)
    case $2 in
      version) echo 5.0.0 ;;
      ps)
        n=$(cat "$FAKE_DIR/ps-count" 2>/dev/null || echo 0)
        n=$((n + 1))
        echo "$n" > "$FAKE_DIR/ps-count"
        total=$(wc -l < "$FAKE_DIR/ps-seq")
        [ "$n" -gt "$total" ] && n=$total
        sed -n "${n}p" "$FAKE_DIR/ps-seq"
        ;;
      exec)
        case $5 in
          test) [ -f "$FAKE_DIR/no-saved" ] && exit 1 ;;
          sh)
            script=$7
            if [ -f "$FAKE_DIR/flag-fails" ] && printf '%s' "$script" | grep -q 'flag.tmp'; then exit 1; fi
            script=$(printf '%s' "$script" | sed "s#/durable#$FAKE_DIR/durable#g")
            if [ -x /bin/dash ]; then /bin/dash -c "$script"; else sh -c "$script"; fi
            ;;
        esac
        ;;
      restart)
        [ -f "$FAKE_DIR/restart-fails" ] && exit 1
        if [ -f "$FAKE_DIR/restart-failed" ]; then
          sleep 1
          cp "$FAKE_DIR/restart-failed" "$FAKE_DIR/durable/ocudocket/failed"
        fi
        [ -f "$FAKE_DIR/restart-clears-flag" ] && rm -f "$FAKE_DIR/durable/ocudocket/flag"
        ;;
    esac
    ;;
esac
exit 0
EOS
chmod +x "$fake/docker"

# new_case <name>: a fresh folder with reset.sh and a fresh fake state that shows a healthy, running service.
new_case() {
  case_dir=$tmp/$1
  state=$tmp/$1-state
  mkdir -p "$case_dir" "$state" "$state/durable/ocudocket"
  cp "$root/reset.sh" "$case_dir/reset.sh"
  printf 'running healthy\n' > "$state/ps-seq"
}

# run_reset [env...]: runs the case's reset.sh from another folder; sets out and rc.
run_reset() {
  out=$(cd "$tmp" && FAKE_DIR=$state PATH="$fake:$PATH" OCUDOCKET_RESET_POLL=0 env "$@" bash "$case_dir/reset.sh" 2>&1)
  rc=$?
}

calls() { cat "$state/calls" 2>/dev/null; }

# No docker on PATH at all (a PATH of tools that exist but not docker).
new_case nodocker
nodocker_bin=$tmp/nodocker-bin
mkdir -p "$nodocker_bin"
for tool in dirname printf cat sleep mktemp rm mkdir; do
  src=$(command -v "$tool") && ln -s "$src" "$nodocker_bin/$tool"
done
out=$(cd "$tmp" && PATH="$nodocker_bin" /bin/bash "$case_dir/reset.sh" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'Docker or Docker Compose is not available' && echo "$out" | grep -q 'Nothing was changed'; then
  pass "docker missing: exit 1, a plain message, nothing changed"
else
  fail "docker missing: rc $rc: $out"
fi

# The service is not running.
new_case stopped
printf 'exited \n' > "$state/ps-seq"
run_reset
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'is not running here' && ! calls | grep -q 'exec\|restart'; then
  pass "not running: exit 1, a plain message, no flag written, no restart"
else
  fail "not running: rc $rc: $out / $(calls)"
fi

# Running, but the install has not captured a saved copy yet.
new_case nosaved
: > "$state/no-saved"
run_reset
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'no saved copy yet' && ! calls | grep -q 'restart' && ! calls | grep -q 'exec -T iris sh'; then
  pass "no saved copy: exit 1, a plain message, no flag written, no restart"
else
  fail "no saved copy: rc $rc: $out / $(calls)"
fi

# The flag cannot be written.
new_case flagfails
: > "$state/flag-fails"
run_reset
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'could not be requested' && ! calls | grep -q 'restart'; then
  pass "flag write fails: exit 1, no restart"
else
  fail "flag write fails: rc $rc: $out / $(calls)"
fi

# The restart itself fails.
new_case restartfails
: > "$state/restart-fails"
run_reset
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'could not restart'; then
  pass "restart fails: exit 1 with a plain message"
else
  fail "restart fails: rc $rc: $out"
fi

# The success path: flag, then one restart, then a wait through "starting" to healthy.
new_case ok
printf 'running healthy\nrunning starting\nrunning starting\nrunning healthy\n' > "$state/ps-seq"
run_reset
flag_line=$(calls | grep -n 'exec -T iris sh -c' | head -n 1 | cut -d: -f1)
restart_line=$(calls | grep -n 'compose restart iris' | head -n 1 | cut -d: -f1)
if [ "$rc" -eq 0 ] && [ -n "$flag_line" ] && [ -n "$restart_line" ] && [ "$flag_line" -lt "$restart_line" ] \
  && calls | grep 'exec -T iris sh -c' | grep -q 'restore' && calls | grep 'exec -T iris sh -c' | grep -q '/durable/ocudocket/flag' \
  && [ "$(calls | grep -c 'compose restart')" = 1 ]; then
  pass "reset: the flag restore is written, then one restart"
else
  fail "reset: rc $rc, flag at $flag_line, restart at $restart_line: $(calls)"
fi
if [ "$rc" -eq 0 ] && [ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" = 1 ] && echo "$out" | grep -q 'back to its just-installed state'; then
  pass "reset: waits through starting, prints one line, exit 0"
else
  fail "reset: rc $rc: $out"
fi

# The container never gets healthy.
new_case nothealthy
printf 'running healthy\nrunning starting\n' > "$state/ps-seq"
run_reset OCUDOCKET_RESET_WAIT=1
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'was not healthy' && echo "$out" | grep -q 'docker compose logs'; then
  pass "never healthy: exit 1 pointing to docker compose logs"
else
  fail "never healthy: rc $rc: $out"
fi

# A restore that failed: the container wrote `failed` after the flag, so the script prints it at once and exits 1.
new_case failedfresh
printf 'running starting\n' > "$state/ps-seq"
printf 'OcuDocket could not restore its saved copy, and the instance was left as it was.\n' > "$state/restart-failed"
t0=$SECONDS
run_reset OCUDOCKET_RESET_WAIT=20
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'could not restore its saved copy' && echo "$out" | grep -q 'docker compose logs iris' && [ $((SECONDS - t0)) -lt 20 ]; then
  pass "a fresh failed: printed with the logs hint, exit 1, well before the limit"
else
  fail "a fresh failed: rc $rc after $((SECONDS - t0)) s: $out"
fi

# A failure written after the container removed the flag (a captured start that refused the image's version): printed, exit 1.
new_case failedflaggone
printf 'running starting\n' > "$state/ps-seq"
printf 'This OcuDocket is version 0.2.0, but the saved copy holds version 0.1.0.\n' > "$state/restart-failed"
: > "$state/restart-clears-flag"
t0=$SECONDS
run_reset OCUDOCKET_RESET_WAIT=20
if [ "$rc" -eq 1 ] && echo "$out" | grep -q 'saved copy holds version' && [ $((SECONDS - t0)) -lt 20 ]; then
  pass "a failed with no flag left: printed, exit 1, well before the limit"
else
  fail "a failed with no flag left: rc $rc after $((SECONDS - t0)) s: $out"
fi

# A failure message older than the flag is a leftover: it is ignored, so the script waits and ends on its own limit.
new_case failedstale
printf 'running starting\n' > "$state/ps-seq"
printf 'A leftover failure from an earlier start.\n' > "$state/durable/ocudocket/failed"
touch -t 202001010000 "$state/durable/ocudocket/failed"
run_reset OCUDOCKET_RESET_WAIT=2
if [ "$rc" -eq 1 ] && ! echo "$out" | grep -q 'leftover failure' && echo "$out" | grep -q 'was not healthy'; then
  pass "a stale failed (older than the flag) is ignored"
else
  fail "a stale failed: rc $rc: $out"
fi

[ "$fails" -eq 0 ]
