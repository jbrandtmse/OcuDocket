#!/usr/bin/env bash
# Tier 1, hermetic, no instance (QA, Story 17.5, AC 1): the check of the offline case that follows a restore, feeds_after_restore in
# ci/install-tier/offline.sh, run on its own. The function (and the count helper it calls) is cut out of the script by name, together with
# `json` from ci/install-tier/lib.sh, and given a fake `http` (the status and the feeds answers), a fake `session` (the counts of stored
# feed events, one answer for the count before the read and one for the count after it) and a `sleep` that moves the clock by five seconds.
# Pins: a consistent answer passes three checks; countingSince other than restoredAt fails; a stored feed event older than restoredAt
# fails; the between-bound fails when the attempts stay below the events stored before the read for the 90 seconds and when they are
# above the events stored after it; attempts below the events stored before the read (a fetch's cube not yet built) are read again
# and pass once they catch up; an attempts count that stays at 0 is polled for the 90 seconds and then fails; and a session that does
# not bind restoredAt as the parameter of the older events' count is answered with nothing, so no count is read. Needs bash and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-feedsrestore.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

cut_function() { # cut_function <file> <name> <indent>: the function's text, from its first line to the closing brace at the same indent
  awk -v head="$3$2() {" -v tail="$3}" '$0 == head { on = 1 } on { print } on && $0 == tail { exit }' "$1"
}
offline=$root/ci/install-tier/offline.sh
counts_fn=$(cut_function "$offline" feed_event_counts "  ")
check_fn=$(cut_function "$offline" feeds_after_restore "  ")
json_fn=$(cut_function "$root/ci/install-tier/lib.sh" json "")
if [ -z "$counts_fn" ] || [ -z "$check_fn" ] || [ -z "$json_fn" ]; then
  echo "FAIL ci/install-tier/offline.sh has no feed_event_counts or feeds_after_restore function, or lib.sh no json function"
  exit 1
fi
eval "$counts_fn"
eval "$check_fn"
eval "$json_fn"

scratch=$tmp
user=sam pw=none oapi=http://fake/api
restored_at=2026-12-10T04:22:58Z

# The fakes read their answers from variables the case sets.
http() { # the body file is the first argument, the URL the last
  local body=$1 url
  for url; do :; done
  case $url in
    */v1/status) printf '{"data":{"restoredAt":"%s"}}' "$restored_at" > "$body" ;;
    */v1/feeds) # attempts_are holds one value for each read, the last one for every read after it
      local reads value
      reads=$(($(cat "$tmp/feeds") + 1))
      echo "$reads" > "$tmp/feeds"
      value=$(printf '%s\n' $attempts_are | sed -n "${reads}p")
      printf '{"data":{"countingSince":"%s","attempts":{"value":%s}}}' "$since_is" "${value:-${attempts_are##* }}" > "$body" ;;
  esac
  printf 200
}
session() { # the first answer of a read is the count before it, the second the count after it; a session that does not bind
  # restoredAt to the count of the older events answers nothing
  local input calls
  input=$(cat)
  case $input in *"WHERE %EXACT(attemptedAt) < ?\",\"$restored_at\")"*) ;; *) return 0 ;; esac
  calls=$(cat "$tmp/calls" 2> /dev/null || echo 0)
  calls=$((calls + 1))
  echo "$calls" > "$tmp/calls"
  if [ $((calls % 2)) = 1 ]; then printf 'RES total %s\nRES older %s\n' "$before_total" "$before_older"; else printf 'RES total %s\nRES older %s\n' "$after_total" "$after_older"; fi
}
sleep() { fake_slept=$((fake_slept + 5)); SECONDS=$fake_slept; } # five seconds a sleep whatever the host's speed, inside the case's command substitution

# run_case <countingSince> <attempts> <total before> <older before> <total after> <older after>: the PASS and FAIL lines in lines.
run_case() {
  since_is=$1 attempts_are=$2 before_total=$3 before_older=$4 after_total=$5 after_older=$6
  echo 0 > "$tmp/calls"
  echo 0 > "$tmp/feeds"
  SECONDS=0
  fake_slept=0
  lines=$(feeds_after_restore "after a reset" 2>&1)
}
count() { printf '%s\n' "$lines" | grep -c "^$1"; }

run_case "$restored_at" 2 2 0 2 0
if [ "$(count PASS)" = 3 ] && [ "$(count FAIL)" = 0 ]; then pass "a consistent answer passes the three checks (countingSince, no older event, the between-bound)"; else fail "a consistent answer: $lines"; fi

run_case "2026-12-10T04:00:00Z" 2 2 0 2 0
if [ "$(count FAIL)" = 1 ] && printf '%s\n' "$lines" | grep -q "^FAIL after a reset: GET /v1/feeds answered 200 with countingSince '2026-12-10T04:00:00Z'"; then pass "a countingSince other than restoredAt fails that check alone"; else fail "countingSince: $lines"; fi

run_case "$restored_at" 2 2 0 2 1
if [ "$(count FAIL)" = 1 ] && printf '%s\n' "$lines" | grep -q "^FAIL after a reset: 1 of 2 stored feed events were attempted before the restore"; then pass "a stored feed event older than restoredAt fails that check alone"; else fail "older event: $lines"; fi

run_case "$restored_at" 1 3 0 3 0
if [ "$(count FAIL)" = 1 ] && printf '%s\n' "$lines" | grep -q "^FAIL after a reset: the attempts of GET /v1/feeds are 1, the feed events stored before the read 3 and after it 3"; then pass "attempts below the events stored before the read fail the between-bound"; else fail "attempts below the lower bound: $lines"; fi

run_case "$restored_at" 5 1 0 2 0
if [ "$(count FAIL)" = 1 ] && printf '%s\n' "$lines" | grep -q "^FAIL after a reset: the attempts of GET /v1/feeds are 5, the feed events stored before the read 1 and after it 2"; then pass "attempts above the events stored after the read fail the between-bound"; else fail "attempts above the upper bound: $lines"; fi

run_case "$restored_at" 2 1 0 3 0
if [ "$(count PASS)" = 3 ] && [ "$(count FAIL)" = 0 ]; then pass "attempts anywhere between the two counts (1 and 3) pass, the two ends included"; else fail "attempts inside the bound: $lines"; fi

run_case "$restored_at" "1 2" 2 0 2 0
if [ "$(count PASS)" = 3 ] && [ "$(count FAIL)" = 0 ] && [ "$(cat "$tmp/feeds")" = 2 ]; then pass "attempts below the events stored before the read (the cube not yet built) are read again, and pass once they catch up"; else fail "attempts that catch up ($(cat "$tmp/feeds") reads): $lines"; fi

run_case "$restored_at" 0 0 0 0 0
reads=$(cat "$tmp/calls")
if [ "$(count FAIL)" = 1 ] && printf '%s\n' "$lines" | grep -q "^FAIL after a reset: the attempts of GET /v1/feeds are 0" && [ "$reads" -ge 36 ]; then pass "an attempts count that stays at 0 is polled for the 90 seconds ($reads count sessions at 5 s each) and then fails"; else fail "attempts that stay 0 ($reads count sessions): $lines"; fi

[ "$fails" -eq 0 ]
