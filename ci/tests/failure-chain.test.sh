#!/usr/bin/env bash
# Tier 1, hermetic (QA, Story 1.3): the whole chain of a failed copy (DW-2), with the REAL docker/before-start.sh and the REAL
# reset.sh and install.sh, joined by a fake docker. The other tier-1 tests fake one side of each join (container-scripts feeds
# before-start but reads `failed` itself; reset-sh and install-sh are fed a canned `failed`). Here the line that before-start
# writes is the line that the user's command prints. Pins:
#   - a restore whose copy fails: ./reset.sh prints before-start's own plain line and the logs hint, exits 1 at once, the flag and
#     the live folder stay; the same command works once the obstacle is gone (reset number plus 1);
#   - a restore with no saved copy at the start: the same, with the line that names the missing copy;
#   - an unknown flag and an empty flag: before-start's line names the cause (the unknown verb quoted) and keeps the flag; then
#     ./reset.sh (which overwrites the flag) recovers: exit 0, the saved copy back, the reset number plus 1, no `failed` left;
#   - a capture whose copy fails: ./install.sh prints before-start's own plain line, exits 1, the flag capture stays and no saved
#     copy is made.
# The fake `docker compose restart` and `up` run before-start (and write the ready marker when no flag and no `failed` is left,
# which stands for after-start's captured start; that command is pinned in container-scripts.test.sh). Commands run "inside the
# container" run for real, with /durable replaced by a temporary folder, except install.sh's read of the `failed` marker: that one
# command reads /proc, so the fake answers it itself in the shape the real one prints ("<recorded> <current>" run identities,
# then the text). Each `up` or `restart` is a new run: it gives the fake /proc (OCUDOCKET_PROC) new start ticks before it runs
# before-start, which records them in `started`, so the line before-start writes belongs to the current run and install.sh prints it. The obstacle that stops a restore copy cannot stop root,
# so that case is skipped as root, with the reason printed. Needs bash and nothing from Docker.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-chain.XXXXXX") || exit 1
trap 'chmod -R u+w "$tmp" 2>/dev/null; rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}
is_root=0
if [ "$(id -u)" -eq 0 ]; then is_root=1; fi

fake=$tmp/fake
mkdir -p "$fake"
cat > "$fake/docker" <<'EOS'
#!/bin/sh
D=$FAKE_DIR/durable
S=$D/ocudocket
case $1 in
  version) echo 29.0.0 ;;
  compose)
    case $2 in
      version) echo 5.0.0 ;;
      ps)
        if [ -e "$S/ready" ]; then echo "running healthy"; else echo "running starting"; fi
        ;;
      exec)
        case $7 in *random/boot_id*) is_marker=1 ;; *) is_marker=0 ;; esac
        if [ "$5" = sh ] && [ "$is_marker" = 1 ]; then
          [ -s "$S/failed" ] || exit 0
          rec=$(head -n 1 "$S/started" 2>/dev/null)
          echo "${rec:--} $(cat "$FAKE_DIR/proc/sys/kernel/random/boot_id"):$(cat "$FAKE_DIR/ticks")"
          cat "$S/failed"
          exit 0
        fi
        shift 4
        n=$#
        i=0
        while [ "$i" -lt "$n" ]; do
          a=$1
          shift
          set -- "$@" "$(printf '%s' "$a" | sed "s#/durable#$D#g")"
          i=$((i + 1))
        done
        "$@"
        ;;
      restart | up)
        # A new run of the container: new start ticks for process 1 in the fake /proc, and a second before before-start, so that a
        # `failed` written now is newer than the flag that reset.sh wrote (reset.sh compares the two files' times).
        sleep 1
        t=$(($(cat "$FAKE_DIR/ticks" 2>/dev/null || echo 1000) + 1))
        echo "$t" > "$FAKE_DIR/ticks"
        mkdir -p "$FAKE_DIR/proc/sys/kernel/random" "$FAKE_DIR/proc/1"
        echo 0123abcd-0000-4000-8000-00000000cafe > "$FAKE_DIR/proc/sys/kernel/random/boot_id"
        echo "1 (iris-main) S 0 1 1 0 -1 4194560 100 0 0 0 1 1 0 0 20 0 3 0 $t 12345678 500" > "$FAKE_DIR/proc/1/stat"
        [ -f "$FAKE_DIR/vanish" ] && rm -rf "$S/saved"
        OCUDOCKET_DURABLE=$D OCUDOCKET_PROC=$FAKE_DIR/proc sh "$FAKE_ROOT/docker/before-start.sh"
        if [ ! -e "$S/flag" ] && [ ! -e "$S/failed" ]; then printf 'now\n' > "$S/ready"; fi
        ;;
    esac
    ;;
esac
exit 0
EOS
chmod +x "$fake/docker"

# new_case <name>: a fresh stack folder holding the real scripts and a fake volume with a live folder and a saved copy.
new_case() {
  case_dir=$tmp/$1
  state=$tmp/$1-state
  D=$state/durable
  S=$D/ocudocket
  mkdir -p "$case_dir" "$D/iris" "$S/saved"
  cp "$root/reset.sh" "$root/install.sh" "$root/docker-compose.yml" "$case_dir/"
  mkdir -p "$case_dir/web/dist" && printf '<html></html>\n' > "$case_dir/web/dist/index.html"
  printf 'OCUDOCKET_WEB_PORT=24999\n' > "$case_dir/.env"
  printf 'saved\n' > "$S/saved/data"
  printf 'live\n' > "$D/iris/data"
  printf '7\n' > "$S/reset-number"
}

# run_cmd <script> [env...]: runs the case's script from another folder with a short wait; sets out, rc and took.
run_cmd() {
  local script=$1 t0=$SECONDS
  shift
  out=$(cd "$tmp" && FAKE_DIR=$state FAKE_ROOT=$root PATH="$fake:$PATH" OCUDOCKET_RESET_POLL=0 OCUDOCKET_INSTALL_POLL=0 \
    OCUDOCKET_RESET_WAIT=20 OCUDOCKET_INSTALL_WAIT=20 env "$@" bash "$case_dir/$script" 2>&1)
  rc=$?
  took=$((SECONDS - t0))
}

# Before-start's own line is on the output, the logs hint follows, and the exit is 1, well before the wait limit.
printed_line() { [ -s "$S/failed" ] && printf '%s\n' "$out" | grep -qxF "$(cat "$S/failed")"; }

# A restore whose copy fails: a folder that holds a file and cannot be written stands for the root-owned obstacle.
if [ "$is_root" -eq 1 ]; then
  echo "SKIP restore copy fails: this test runs as root, which no folder permission stops"
else
  new_case resfail
  mkdir -p "$D/iris.tmp" && printf 'x\n' > "$D/iris.tmp/file" && chmod 555 "$D/iris.tmp"
  run_cmd reset.sh
  if [ "$rc" -eq 1 ] && printed_line && printf '%s\n' "$out" | grep -q 'docker compose logs iris' && [ "$took" -lt 15 ] \
    && [ "$(cat "$S/flag")" = restore ] && [ "$(cat "$D/iris/data")" = live ] && [ "$(cat "$S/reset-number")" = 7 ]; then
    pass "restore copy fails: reset.sh prints before-start's own plain line and the logs hint, exit 1 after $took s, flag and live folder stay"
  else
    fail "restore copy fails: rc $rc after $took s, failed '$(cat "$S/failed" 2>/dev/null)', output: $out"
  fi
  chmod -R u+w "$D/iris.tmp" && rm -rf "$D/iris.tmp"
  run_cmd reset.sh
  if [ "$rc" -eq 0 ] && [ "$(cat "$D/iris/data")" = saved ] && [ "$(cat "$S/reset-number")" = 8 ] && [ ! -e "$S/failed" ] && [ ! -e "$S/flag" ]; then
    pass "restore copy fails: once the obstacle is gone the same ./reset.sh succeeds (reset number 8, no failed, no flag)"
  else
    fail "restore copy fails, then recovery: rc $rc, number '$(cat "$S/reset-number" 2>/dev/null)', files: $(ls "$S" | tr '\n' ' '): $out"
  fi
fi

# The saved copy is gone by the time the container starts (it was there when reset.sh looked): the line names the missing copy.
new_case vanish
: > "$state/vanish"
run_cmd reset.sh
if [ "$rc" -eq 1 ] && printed_line && grep -q 'there is none' "$S/failed" && [ "$took" -lt 15 ] && [ "$(cat "$S/flag")" = restore ] \
  && [ "$(cat "$D/iris/data")" = live ] && [ "$(cat "$S/reset-number")" = 7 ]; then
  pass "restore with no saved copy: reset.sh prints the line that names the missing copy, exit 1 after $took s, nothing changed"
else
  fail "restore with no saved copy: rc $rc after $took s, failed '$(cat "$S/failed" 2>/dev/null)', output: $out"
fi

# An unknown flag and an empty flag: before-start's line, the flag kept; ./reset.sh recovers.
for kind in unknown empty; do
  new_case "flag-$kind"
  if [ "$kind" = unknown ]; then printf 'bogus\n' > "$S/flag"; else : > "$S/flag"; fi
  rm -f "$S/ready"
  (cd "$tmp" && FAKE_DIR=$state FAKE_ROOT=$root PATH="$fake:$PATH" docker compose restart iris >/dev/null 2>&1)
  want="empty"
  if [ "$kind" = unknown ]; then want="'bogus'"; fi
  if [ -s "$S/failed" ] && grep -qF "$want" "$S/failed" && [ -e "$S/flag" ] && [ ! -e "$S/ready" ] && [ "$(cat "$D/iris/data")" = live ]; then
    pass "$kind flag: failed names the cause ($want), the flag is kept, nothing is copied"
  else
    fail "$kind flag: failed '$(cat "$S/failed" 2>/dev/null)', files: $(ls "$S" | tr '\n' ' ')"
  fi
  run_cmd reset.sh
  if [ "$rc" -eq 0 ] && [ "$(cat "$D/iris/data")" = saved ] && [ "$(cat "$S/reset-number")" = 8 ] && [ ! -e "$S/failed" ] && [ ! -e "$S/flag" ]; then
    pass "$kind flag: ./reset.sh overwrites the flag and recovers (saved copy back, reset number 8, no failed)"
  else
    fail "$kind flag, then reset.sh: rc $rc, files: $(ls "$S" | tr '\n' ' '): $out"
  fi
done

# A capture whose copy fails (the live folder is gone): install.sh prints before-start's own line and exits 1.
new_case capfail
rm -rf "$D/iris" "$S/saved"
printf 'capture\n' > "$S/flag"
run_cmd install.sh
if [ "$rc" -eq 1 ] && printed_line && grep -q 'could not save its copy' "$S/failed" && [ "$took" -lt 15 ] && [ "$(cat "$S/flag")" = capture ] && [ ! -e "$S/saved" ]; then
  pass "capture copy fails: install.sh prints before-start's own plain line, exit 1 after $took s, the flag capture stays and no saved copy exists"
else
  fail "capture copy fails: rc $rc after $took s, failed '$(cat "$S/failed" 2>/dev/null)', output: $out"
fi

[ "$fails" -eq 0 ]
