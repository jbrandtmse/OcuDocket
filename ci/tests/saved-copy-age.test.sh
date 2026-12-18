#!/usr/bin/env bash
# Tier 1, hermetic (QA, Story 1.3): ci/saved-copy-age.sh against a fake ci/stack.sh, a fake curl and a fake sleep, run from a
# temporary copy. The real script runs for 36 hours and a day of waiting, so only this test shows that it works before then.
# Pins:
#   - usage errors exit 2 (no command, an unknown command, an unknown option, --name with no value);
#   - start runs `stack.sh up --name <name>` (default `age`), prints stack=, startedAt=, capturedAt= and a `check` command that
#     names the lane and the stack root (so it runs from any checkout), and exits 0; with no
#     capture time from the status call it exits 1 with a plain line (a run with no baseline must not look started); a failing
#     `up` exits 1 and shows the output;
#   - check reads `info`, prints capturedAt= and age_hours=, reads the tasks once, runs `restore`, waits 130 s, reads them again
#     (in that order), and exits 0 even when the restore did not finish; with no such stack it exits 1.
# Needs bash and python3. It never starts Docker.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-age.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

mkdir -p "$tmp/ci" "$tmp/bin"
cp "$root/ci/saved-copy-age.sh" "$tmp/ci/saved-copy-age.sh"
# The fake stack.sh logs each call, then answers by its first word; the files in $FAKE_DIR switch failures on.
cat > "$tmp/ci/stack.sh" <<'EOS'
#!/usr/bin/env bash
echo "stack $*" >> "$FAKE_DIR/calls"
case $1 in
  up)
    [ -f "$FAKE_DIR/up-fails" ] && { echo "the install stopped: a reason"; exit 1; }
    printf 'project=ocd-x-%s\ndir=/nowhere\nport=24001\nurl=http://127.0.0.1:24001/ocudocket/api\n' "$3"
    ;;
  info)
    [ -f "$FAKE_DIR/no-stack" ] && { echo "no such stack"; exit 1; }
    printf 'project=ocd-x-%s\ndir=/nowhere\nport=24001\nurl=http://127.0.0.1:24001/ocudocket/api\n' "$3"
    ;;
  restore)
    [ -f "$FAKE_DIR/restore-fails" ] && exit 1
    echo "restored"
    ;;
  session)
    cat > /dev/null
    echo "RES task SC_MasterTask: status=Scheduled"
    echo "RES issues: SC_Data.Issue rows=12"
    echo "noise that is not a RES line"
    ;;
esac
exit 0
EOS
cat > "$tmp/bin/curl" <<'EOS'
#!/bin/sh
echo "curl $*" >> "$FAKE_DIR/calls"
[ -f "$FAKE_DIR/no-capture" ] && exit 0
echo '{"data":{"capturedAt":"2026-11-20T10:00:00Z"}}'
EOS
cat > "$tmp/bin/sleep" <<'EOS'
#!/bin/sh
echo "sleep $*" >> "$FAKE_DIR/calls"
EOS
chmod +x "$tmp/ci/saved-copy-age.sh" "$tmp/ci/stack.sh" "$tmp/bin/curl" "$tmp/bin/sleep"

# run_age <args...>: runs the copy with a fresh state folder; sets out (stdout and stderr), rc and state.
n=0
run_age() {
  n=$((n + 1))
  state=$tmp/state$n
  mkdir -p "$state"
  for f in ${FLAGS:-}; do : > "$state/$f"; done
  out=$(cd "$tmp" && FAKE_DIR=$state PATH="$tmp/bin:$PATH" bash "$tmp/ci/saved-copy-age.sh" "$@" 2>&1)
  rc=$?
}
calls() { cat "$state/calls" 2>/dev/null; }

FLAGS=""
for bad in "" "bogus" "start --bogus" "start --name" "check extra"; do
  # shellcheck disable=SC2086
  run_age $bad
  if [ "$rc" -eq 2 ] && printf '%s\n' "$out" | grep -q '^usage:' && [ -z "$(calls)" ]; then
    pass "usage: '$bad' exits 2 with the usage and runs nothing"
  else
    fail "usage: '$bad' exit $rc: $out"
  fi
done

FLAGS=""
run_age start
if [ "$rc" -eq 0 ] && [ "$(calls | grep -c '^stack up')" = 1 ] && calls | grep -qx 'stack up --name age' \
  && printf '%s\n' "$out" | grep -q '^stack=ocd-x-age$' && printf '%s\n' "$out" | grep -q '^startedAt=20[0-9-]*T[0-9:]*Z$' \
  && printf '%s\n' "$out" | grep -qx 'capturedAt=2026-11-20T10:00:00Z' && calls | grep -q 'curl .*24001/ocudocket/api/v1/status' \
  && printf '%s\n' "$out" | grep -qF 'OCD_STACK_LANE=x OCD_STACK_ROOT=/ ci/saved-copy-age.sh check --name age'; then
  pass "start: runs stack.sh up --name age, reads the status call on the printed url, prints stack, startedAt, capturedAt and a check command with the lane and root, exit 0"
else
  fail "start: exit $rc: $out / $(calls)"
fi

run_age start --name other
if [ "$rc" -eq 0 ] && calls | grep -qx 'stack up --name other'; then pass "start: --name is passed on"; else fail "start --name other: exit $rc: $(calls)"; fi

FLAGS="no-capture"
run_age start
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q 'no baseline'; then
  pass "start: no capture time from the status call exits 1 with a plain line"
else
  fail "start with no capture time: exit $rc: $out"
fi

FLAGS="up-fails"
run_age start
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q 'the install stopped: a reason' && ! calls | grep -q '^curl'; then
  pass "start: a failing up exits 1, shows its output and reads no status"
else
  fail "start with a failing up: exit $rc: $out"
fi

FLAGS=""
run_age check
order=$(calls | grep -v '^curl' | sed -n 's/^stack \([a-z]*\).*/\1/p; s/^sleep 130$/sleep/p' | tr '\n' ' ')
if [ "$rc" -eq 0 ] && [ "$order" = "info session restore sleep session " ] \
  && printf '%s\n' "$out" | grep -qx 'capturedAt=2026-11-20T10:00:00Z' && printf '%s\n' "$out" | grep -Eq '^age_hours=[1-9][0-9]*\.[0-9]$' \
  && [ "$(printf '%s\n' "$out" | grep -c '^task SC_MasterTask: status=Scheduled$')" = 2 ] \
  && [ "$(printf '%s\n' "$out" | grep -c '^issues: SC_Data.Issue rows=12$')" = 2 ] && ! printf '%s\n' "$out" | grep -q 'noise'; then
  pass "check: info, the tasks, restore, 130 s, the tasks again; capturedAt and age printed; only RES lines shown; exit 0"
else
  fail "check: exit $rc, order '$order': $out"
fi

FLAGS="restore-fails"
run_age check
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -q 'the restore did not finish' && [ "$(calls | grep -c '^stack session')" = 2 ]; then
  pass "check: a restore that did not finish is said so, the second reading still happens, exit 0"
else
  fail "check with a failing restore: exit $rc: $out"
fi

FLAGS="no-stack"
run_age check
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -q 'no such stack' && ! calls | grep -q 'restore'; then
  pass "check: no such stack exits 1 and restores nothing"
else
  fail "check with no stack: exit $rc: $out"
fi

[ "$fails" -eq 0 ]
