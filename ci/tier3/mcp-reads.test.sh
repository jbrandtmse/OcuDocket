#!/usr/bin/env bash
# Tier 3: the MCP server's five read tools, its canned request and the README's MCP commands answer what the screen's own API calls
# answer (Stories 29.1, 29.3 and 29.4, AD-25), against a real install. It starts a stack of its own, because the tier stack holds
# step 0 only and so no decision, KPI or warning to compare: a fresh install of the supplied dataset with steps 1 and 2a on
# (--env 'OCUDOCKET_STEPS=1 2a'), at the default as-of date. Under ci/tier.sh (OCD_TIER_STACK set) the install is made from a copy of
# the tier stack's assembled tree, as ci/tier3/settled-reset.test.sh does; run alone, ci/stack.sh up assembles the tree itself. The
# stack has a name of its own (mcpreads<pid>) and is taken down at the end, also on a failure.
# Then, in mcp/ of the repository under test (OCD_TIER_ROOT under ci/tier.sh, else this checkout): npm ci --ignore-scripts, the
# generated client, and mcp/test/stack/reads.mjs, which starts the server over stdio with the stack's address and account (the
# install default sam / ocudocket, or the OCUDOCKET_USER and OCUDOCKET_PASSWORD of the stack's .env), calls each tool, and reads the
# screen's call for the same thing with HTTP Basic: the same asOf, dataset and data (decisions, their order, their figures), and the
# API's own error bodies for an unknown part and an invalid date. It also runs the canned request (node canned-request.mjs, FR-44,
# Story 29.3) and compares the list it prints with GET /v1/decisions. Right after that, before the tools are compared one by one, it
# takes the README's two commands (the ci-run blocks mcp-packages and mcp-canned of docs/readme/45-mcp.md, Story 29.4, DW-579) and
# runs them in one shell, with the stack's address and account in place of the README's, from the stack's own folder
# (OCD_README_ROOT: the assembled tree the install was made from, with no node_modules and no generated client), and compares what
# they print the same way.
# It prints mcp_reads_install_seconds= and mcp_reads_fails=<n>; it exits non-zero when n > 0.
set -u

here=$(cd "$(dirname "$0")/../.." && pwd)
root=${OCD_TIER_ROOT:-$here}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-mcpreads.XXXXXX") || exit 1
sname="mcpreads$$"
cd "$root" || exit 1

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

cleanup() {
  local rc=$?
  bash "$stack" down --name "$sname" > /dev/null 2>&1
  exit "$rc"
}
trap cleanup EXIT

from=()
if [ -n "${OCD_TIER_STACK:-}" ]; then
  src_dir=$(bash "$stack" info --name "$OCD_TIER_STACK" | sed -n 's/^dir=//p')
  if [ -z "$src_dir" ] || [ ! -f "$src_dir/docker-compose.yml" ]; then
    echo "FAIL mcp-reads: the tier stack $OCD_TIER_STACK holds no assembled tree"
    echo "mcp_reads_fails=1"
    exit 1
  fi
  tree="$scratch/tree"
  mkdir -p "$tree" || exit 1
  (cd "$src_dir" && tar -cf - --exclude=./.env .) | (cd "$tree" && tar -xf -) || {
    echo "FAIL mcp-reads: the tree of $OCD_TIER_STACK could not be copied"
    echo "mcp_reads_fails=1"
    exit 1
  }
  from=(--from "$tree")
fi

# 1: the install, with steps 1 and 2a on.
t0=$SECONDS
bash "$stack" up --name "$sname" ${from[@]+"${from[@]}"} --env 'OCUDOCKET_STEPS=1 2a' > "$scratch/up.log" 2>&1
up_rc=$?
install_seconds=$((SECONDS - t0))
echo "mcp_reads_install_seconds=$install_seconds"
if [ "$up_rc" != 0 ]; then
  fail "install: ci/stack.sh up exited $up_rc; its last lines follow"
  tail -n 25 "$scratch/up.log"
  echo "mcp_reads_fails=$fails"
  exit 1
fi
attempt=$(sed -n 's/^attempt=//p' "$scratch/up.log" | tail -n 1)
if [ "$attempt" = 1 ]; then
  pass "install: ci/stack.sh up exited 0 on its first attempt, after $install_seconds s"
else
  fail "install: the stack's install did not pass on its first attempt (attempt=${attempt:-none})"
  awk '/^The install failed on its first attempt/ { on = 1 } /^project=/ { on = 0 } on' "$scratch/up.log"
  echo "mcp_reads_fails=$fails"
  exit 1
fi

sinfo=$(bash "$stack" info --name "$sname")
url=$(printf '%s\n' "$sinfo" | sed -n 's/^url=//p')
sdir=$(printf '%s\n' "$sinfo" | sed -n 's/^dir=//p')
if [ -z "$url" ]; then
  fail "install: ci/stack.sh info prints no url="
  echo "mcp_reads_fails=$fails"
  exit 1
fi

# The stack's account: the install default, or what its .env sets.
user=sam
password=ocudocket
if [ -f "$sdir/.env" ]; then
  env_user=$(sed -n 's/^OCUDOCKET_USER=//p' "$sdir/.env" | tail -n 1)
  env_password=$(sed -n 's/^OCUDOCKET_PASSWORD=//p' "$sdir/.env" | tail -n 1)
  [ -z "$env_user" ] || user=$env_user
  [ -z "$env_password" ] || password=$env_password
fi

# 2: the server's packages and its generated client, in mcp/ of the repository under test.
mcp="$root/mcp"
if (cd "$mcp" && npm ci --ignore-scripts --no-audit --no-fund) > "$scratch/npm.log" 2>&1; then
  pass "mcp: npm ci --ignore-scripts"
else
  fail "mcp: npm ci failed; its last lines follow"
  tail -n 15 "$scratch/npm.log"
  echo "mcp_reads_fails=$fails"
  exit 1
fi
if gen=$(cd "$mcp" && node tools/generate.mjs 2>&1); then
  pass "mcp: the client is generated from the contract ($gen)"
else
  fail "mcp: the client was not generated: $gen"
  echo "mcp_reads_fails=$fails"
  exit 1
fi

# 3: the comparison.
(cd "$mcp" && OCUDOCKET_MCP_URL="$url" OCUDOCKET_MCP_USER="$user" OCUDOCKET_MCP_PASSWORD="$password" OCD_README_ROOT="$sdir" node test/stack/reads.mjs) > "$scratch/reads.out" 2>&1
reads_rc=$?
grep -v '^mcp_reads_fails=' "$scratch/reads.out"
reads_fails=$(sed -n 's/^mcp_reads_fails=//p' "$scratch/reads.out" | tail -n 1)
if [ -z "$reads_fails" ]; then
  fail "reads: test/stack/reads.mjs printed no mcp_reads_fails= line (exit $reads_rc)"
elif [ "$reads_fails" != 0 ] || [ "$reads_rc" != 0 ]; then
  fails=$((fails + ${reads_fails:-0}))
  [ "$reads_fails" != 0 ] || fail "reads: test/stack/reads.mjs exited $reads_rc"
fi

echo "mcp_reads_fails=$fails"
[ "$fails" -eq 0 ]
