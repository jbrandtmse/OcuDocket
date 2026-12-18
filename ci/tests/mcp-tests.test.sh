#!/usr/bin/env bash
# Tier 1, hermetic: ci/mcp-tests.sh against temporary folders that hold a mcp/ of their own, with probe tests written at run time
# (none is committed). Pins that a folder with no test prints `PASS mcp: 0 tests`; that one passing
# probe in mcp/zz/ prints `PASS mcp: 1 tests`; that a failing probe exits 1 and prints a FAIL line; that a probe under
# mcp/node_modules/ is not run (a folder that holds only that probe counts 0, and the passing probe beside a failing one in
# node_modules still passes); that a test file that does not end in .test.mjs is not run; and that a wrong call exits 2. Needs bash
# and Node. A stub npm pins that `npm ci --ignore-scripts` runs in mcp/ only when mcp/package-lock.json exists and that a failing
# one fails the run, and a test file that does not load is a failure.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-mcp-test.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# run_mcp <folder>: sets out and rc.
run_mcp() {
  out=$(bash "$root/ci/mcp-tests.sh" "$1" 2>&1)
  rc=$?
}

passing() { printf "import test from 'node:test';\nimport assert from 'node:assert/strict';\ntest('probe passes', () => { assert.equal(1, 1); });\n" > "$1"; }
failing() { printf "import test from 'node:test';\nimport assert from 'node:assert/strict';\ntest('probe fails', () => { assert.equal(1, 2); });\n" > "$1"; }

dir=$tmp/none
mkdir -p "$dir/mcp"
: > "$dir/mcp/.gitkeep"
run_mcp "$dir"
if [ "$rc" -eq 0 ] && [ "$out" = "PASS mcp: 0 tests" ]; then pass "no test: PASS mcp: 0 tests"; else fail "no test: rc $rc: $out"; fi

dir=$tmp/one
mkdir -p "$dir/mcp/zz"
passing "$dir/mcp/zz/probe.test.mjs"
run_mcp "$dir"
if [ "$rc" -eq 0 ] && [ "$out" = "PASS mcp: 1 tests" ]; then pass "one passing probe in mcp/zz/: PASS mcp: 1 tests"; else fail "one passing probe: rc $rc: $out"; fi

dir=$tmp/failing
mkdir -p "$dir/mcp/zz"
passing "$dir/mcp/zz/probe.test.mjs"
failing "$dir/mcp/zz/other.test.mjs"
run_mcp "$dir"
if [ "$rc" -eq 1 ] && echo "$out" | grep -q '^FAIL mcp: 1 of 2 tests failed'; then pass "a failing probe: exit 1 and FAIL mcp: 1 of 2 tests failed"; else fail "a failing probe: rc $rc: $out"; fi

dir=$tmp/modules
mkdir -p "$dir/mcp/node_modules/dep" "$dir/mcp/zz"
failing "$dir/mcp/node_modules/dep/probe.test.mjs"
run_mcp "$dir"
if [ "$rc" -eq 0 ] && [ "$out" = "PASS mcp: 0 tests" ]; then pass "a probe under mcp/node_modules/ is not run"; else fail "a probe under node_modules: rc $rc: $out"; fi
passing "$dir/mcp/zz/probe.test.mjs"
run_mcp "$dir"
if [ "$rc" -eq 0 ] && [ "$out" = "PASS mcp: 1 tests" ]; then pass "a failing probe under node_modules does not fail the run beside a passing one"; else fail "node_modules beside a probe: rc $rc: $out"; fi

dir=$tmp/other-name
mkdir -p "$dir/mcp"
failing "$dir/mcp/probe.mjs"
failing "$dir/mcp/probe.test.js"
run_mcp "$dir"
if [ "$rc" -eq 0 ] && [ "$out" = "PASS mcp: 0 tests" ]; then pass "a file that does not end in .test.mjs is not run"; else fail "other names: rc $rc: $out"; fi

# A stub npm on the PATH records its call: npm ci runs in mcp/ only when mcp/package-lock.json exists, with --ignore-scripts, and
# before the tests; a failing npm ci fails the run (rc 1, FAIL mcp: npm ci failed) without running a test.
stub=$tmp/stub
mkdir -p "$stub"
printf '#!/bin/sh\necho "npm $* in $(basename "$(pwd)")" >> "$NPM_LOG"\nexit "${NPM_RC:-0}"\n' > "$stub/npm"
chmod +x "$stub/npm"
dir=$tmp/lock
mkdir -p "$dir/mcp/zz"
passing "$dir/mcp/zz/probe.test.mjs"
printf '{}\n' > "$dir/mcp/package-lock.json"
out=$(NPM_LOG="$tmp/npm.log" PATH="$stub:$PATH" bash "$root/ci/mcp-tests.sh" "$dir" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "PASS mcp: 1 tests" ] && grep -q '^npm ci --ignore-scripts .* in mcp$' "$tmp/npm.log"; then pass "a package-lock.json: npm ci --ignore-scripts runs in mcp/ before the tests"; else fail "a package-lock.json: rc $rc: $out: $(cat "$tmp/npm.log" 2>&1)"; fi
dir=$tmp/lock-fails
mkdir -p "$dir/mcp/zz"
passing "$dir/mcp/zz/probe.test.mjs"
printf '{}\n' > "$dir/mcp/package-lock.json"
out=$(NPM_RC=1 NPM_LOG="$tmp/npm2.log" PATH="$stub:$PATH" bash "$root/ci/mcp-tests.sh" "$dir" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && echo "$out" | grep -q '^FAIL mcp: npm ci failed' && ! echo "$out" | grep -q '^PASS'; then pass "a failing npm ci: exit 1 and FAIL mcp: npm ci failed"; else fail "a failing npm ci: rc $rc: $out"; fi
dir=$tmp/nolock
mkdir -p "$dir/mcp/zz"
passing "$dir/mcp/zz/probe.test.mjs"
: > "$tmp/npm3.log"
out=$(NPM_LOG="$tmp/npm3.log" PATH="$stub:$PATH" bash "$root/ci/mcp-tests.sh" "$dir" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "PASS mcp: 1 tests" ] && [ ! -s "$tmp/npm3.log" ]; then pass "no package-lock.json: npm is not called"; else fail "no package-lock.json: rc $rc: $out: $(cat "$tmp/npm3.log")"; fi

# A test file that does not load is a failure, not a skipped file.
dir=$tmp/broken
mkdir -p "$dir/mcp/zz"
printf 'this is not javascript (\n' > "$dir/mcp/zz/broken.test.mjs"
run_mcp "$dir"
if [ "$rc" -eq 1 ] && echo "$out" | grep -q '^FAIL mcp: '; then pass "a test file that does not load: exit 1 and FAIL mcp"; else fail "a broken test file: rc $rc: $out"; fi

out=$(bash "$root/ci/mcp-tests.sh" "$tmp/nowhere" "$tmp" 2>&1)
rc=$?
if [ "$rc" -eq 2 ]; then pass "two arguments exit 2"; else fail "two arguments: rc $rc: $out"; fi

[ "$fails" -eq 0 ]
