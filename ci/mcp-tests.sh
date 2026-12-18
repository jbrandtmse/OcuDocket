#!/usr/bin/env bash
# Runs the tests of the MCP server: every mcp/**/*.test.mjs outside node_modules, with `node --test`. No instance is needed, and a
# later epic adds a test and edits no CI job. When mcp/package-lock.json exists, `npm ci --ignore-scripts` runs in mcp/ first.
#
#   ci/mcp-tests.sh [root]      root is the folder that holds mcp/ (default: this repository)
#
# With no test it prints `PASS mcp: 0 tests` and needs no Node. Otherwise it prints `PASS mcp: <n> tests`, or `FAIL mcp: <failed> of
# <n> tests failed` and exits 1 (the failed tests are printed above it).
set -u

[ $# -le 1 ] || { echo "usage: ci/mcp-tests.sh [root]" >&2; exit 2; }
root=$(cd "${1:-$(dirname "$0")/..}" 2>/dev/null && pwd) || { echo "usage: ci/mcp-tests.sh [root]" >&2; exit 2; }
export LC_ALL=C

files=$(find "$root/mcp" -name node_modules -prune -o -name '*.test.mjs' -type f -print 2>/dev/null | sort)
if [ -z "$files" ]; then
  echo "PASS mcp: 0 tests"
  exit 0
fi
command -v node >/dev/null 2>&1 || { echo "FAIL mcp: the folder holds tests and node is not on the PATH"; exit 1; }
if [ -f "$root/mcp/package-lock.json" ]; then
  (cd "$root/mcp" && npm ci --ignore-scripts --no-audit --no-fund) || { echo "FAIL mcp: npm ci failed"; exit 1; }
fi
out=$(mktemp "${TMPDIR:-/tmp}/ocd-mcp.XXXXXX") || exit 1
# shellcheck disable=SC2086
(cd "$root/mcp" && node --test --test-reporter=tap $files) > "$out" 2>&1
rc=$?
count=$(sed -n 's/^# tests \([0-9][0-9]*\)$/\1/p' "$out" | tail -n 1)
failed=$(sed -n 's/^# fail \([0-9][0-9]*\)$/\1/p' "$out" | tail -n 1)
if [ "$rc" -eq 0 ] && [ -n "$count" ] && [ "${failed:-0}" = 0 ] && [ "$count" -gt 0 ]; then
  echo "PASS mcp: $count tests"
  exit 0
fi
grep -E '^\s*not ok|^# Subtest|error:' "$out" | head -n 30
echo "FAIL mcp: ${failed:-?} of ${count:-?} tests failed (exit $rc)"
exit 1
