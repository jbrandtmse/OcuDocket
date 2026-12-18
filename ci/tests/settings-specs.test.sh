#!/usr/bin/env bash
# Tier 1, hermetic, no Docker: the order of the browser specs that the --settings case of ci/install-tier.sh runs on its first stack
# (ci/install-tier/settings.sh). Pins that web/browser/guide-route-bound.spec.ts, which needs no stack, runs there as a named spec
# (settings_spec), after guide-route-used.spec.ts and before the first stack goes down, and that settings_spec's PASS line names the
# spec by its file name, so that the hosted log shows it. A spec line counts only when it runs: a commented-out line is not one. The
# seven specs' own order is pinned by install-tier-cli.test.sh.
# Needs bash. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
case_file=$root/ci/install-tier/settings.sh

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

used_at=$(grep -n '^[[:space:]]*settings_spec browser/guide-route-used\.spec\.ts' "$case_file" 2>/dev/null | head -n 1 | cut -d: -f1)
bound_at=$(grep -n '^[[:space:]]*settings_spec browser/guide-route-bound\.spec\.ts' "$case_file" 2>/dev/null | head -n 1 | cut -d: -f1)
# The first stack's down is the first one after the spec lines (the exit trap's own down comes before them).
down_at=$(grep -n 'bash "\$stack" down --name "\$name"' "$case_file" 2>/dev/null | cut -d: -f1 | awk -v after="${used_at:-0}" '$1 > after { print; exit }')

if [ -n "$used_at" ] && [ -n "$bound_at" ] && [ -n "$down_at" ] && [ "$used_at" -lt "$bound_at" ] && [ "$bound_at" -lt "$down_at" ]; then
  pass "settings.sh runs guide-route-bound.spec.ts after guide-route-used.spec.ts and before the first stack's down"
else
  fail "settings.sh runs guide-route-bound.spec.ts at line '$bound_at', not after guide-route-used.spec.ts (line '$used_at') and before the first stack's down (line '$down_at')"
fi

# The spec is run once, so that its PASS line appears once.
if [ "$(grep -c '^[[:space:]]*settings_spec browser/guide-route-bound\.spec\.ts' "$case_file" 2>/dev/null)" = 1 ]; then
  pass "settings.sh runs guide-route-bound.spec.ts exactly once"
else
  fail "settings.sh does not run guide-route-bound.spec.ts exactly once"
fi

# The PASS line of settings_spec names the spec's file name ($base), whatever the spec.
if grep -qF 'pass "$base ran and passed' "$case_file" 2>/dev/null; then
  pass "settings_spec's PASS line names the spec by its file name"
else
  fail "settings_spec's PASS line does not name \$base"
fi

[ "$fails" -eq 0 ]
