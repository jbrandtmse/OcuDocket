#!/usr/bin/env bash
# Tier 3: the MCP server's approve tool against a real install, with Sam's screen open in Chromium (Story 29.2, AD-25, FR-43). It
# starts a stack of its own, because it presses decisions and restores the stack, which must not hit the tier stack: a fresh install
# of the supplied dataset with steps 1 and 2a on (--env 'OCUDOCKET_STEPS=1 2a'). Under ci/tier.sh (OCD_TIER_STACK set) the install is
# made from a copy of the tier stack's assembled tree, as ci/tier3/mcp-reads.test.sh does; run alone, ci/stack.sh up assembles the
# tree itself. The stack has a name of its own (mcpapprove<pid>) and is taken down at the end, also on a failure.
# Then, in mcp/ of the tree: npm ci --ignore-scripts and the generated client. Phase A: mcp/test/stack/approve.mjs starts the server
# over stdio with the stack's address and account (the install default sam / ocudocket, or the OCUDOCKET_USER and OCUDOCKET_PASSWORD
# of the stack's .env), refuses six wrong requests, shows the refusal of a decision approved elsewhere, approves one decision, and
# reads the log's "By <full name>. Channel: MCP server." line; the tool's answer must validate against the contract's approveDecision.
# Phase B: web/browser/mcp-approve.spec.ts in Chromium (npm ci --ignore-scripts in web/ when playwright is missing, then the browser
# is installed): the row goes with no reload, an opened decision turns read-only, and a press before the next check is refused.
# It prints mcp_approve_install_seconds=, mcp_approve_seconds= (the whole run) and mcp_approve_fails=<n>; it exits non-zero when n > 0.
# The account's password is masked in every line it prints.
set -u

here=$(cd "$(dirname "$0")/../.." && pwd)
root=${OCD_TIER_ROOT:-$here}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-mcpapprove.XXXXXX") || exit 1
sname="mcpapprove$$"
started=$SECONDS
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

finish() {
  echo "mcp_approve_seconds=$((SECONDS - started))"
  echo "mcp_approve_fails=$fails"
  [ "$fails" -eq 0 ]
  exit $?
}

from=()
if [ -n "${OCD_TIER_STACK:-}" ]; then
  src_dir=$(bash "$stack" info --name "$OCD_TIER_STACK" | sed -n 's/^dir=//p')
  if [ -z "$src_dir" ] || [ ! -f "$src_dir/docker-compose.yml" ]; then
    fail "mcp-approve: the tier stack $OCD_TIER_STACK holds no assembled tree"
    finish
  fi
  tree="$scratch/tree"
  mkdir -p "$tree" || exit 1
  (cd "$src_dir" && tar -cf - --exclude=./.env .) | (cd "$tree" && tar -xf -) || {
    fail "mcp-approve: the tree of $OCD_TIER_STACK could not be copied"
    finish
  }
  from=(--from "$tree")
fi

# 1: the install, with steps 1 and 2a on.
t0=$SECONDS
bash "$stack" up --name "$sname" ${from[@]+"${from[@]}"} --env 'OCUDOCKET_STEPS=1 2a' > "$scratch/up.log" 2>&1
up_rc=$?
install_seconds=$((SECONDS - t0))
echo "mcp_approve_install_seconds=$install_seconds"
if [ "$up_rc" != 0 ]; then
  fail "install: ci/stack.sh up exited $up_rc; its last lines follow"
  tail -n 25 "$scratch/up.log"
  finish
fi
attempt=$(sed -n 's/^attempt=//p' "$scratch/up.log" | tail -n 1)
if [ "$attempt" = 1 ]; then
  pass "install: ci/stack.sh up exited 0 on its first attempt, after $install_seconds s"
else
  fail "install: the stack's install did not pass on its first attempt (attempt=${attempt:-none})"
  awk '/^The install failed on its first attempt/ { on = 1 } /^project=/ { on = 0 } on' "$scratch/up.log"
  finish
fi

sinfo=$(bash "$stack" info --name "$sname")
url=$(printf '%s\n' "$sinfo" | sed -n 's/^url=//p')
sdir=$(printf '%s\n' "$sinfo" | sed -n 's/^dir=//p')
if [ -z "$url" ]; then
  fail "install: ci/stack.sh info prints no url="
  finish
fi
origin=$(printf '%s' "$url" | sed -E 's#^(https?://[^/]+).*#\1#')

# The stack's account: the install default, or what its .env sets.
user=sam
password=ocudocket
if [ -f "$sdir/.env" ]; then
  env_user=$(sed -n 's/^OCUDOCKET_USER=//p' "$sdir/.env" | tail -n 1)
  env_password=$(sed -n 's/^OCUDOCKET_PASSWORD=//p' "$sdir/.env" | tail -n 1)
  [ -z "$env_user" ] || user=$env_user
  [ -z "$env_password" ] || password=$env_password
fi

# mask: copies stdin to stdout with the account's password replaced.
mask() { sed "s/$(printf '%s' "$password" | sed 's/[][\\/.*^$&]/\\&/g')/(password)/g"; }

# The account's full name, as the install recorded it: what the log's by-line shows.
case "$user" in
  *'"'*)
    fail "account: the user name holds a quote"
    finish
    ;;
esac
full_name=$(printf 'Write !,"RES ",##class(OcuDocket.Core.Config).FullName("%s")\nHalt\n' "$user" | bash "$stack" session --name "$sname" SC | LC_ALL=C tr -d '\r' | sed -n 's/^RES //p' | tail -n 1)
if [ -z "$full_name" ]; then
  fail "account: the install recorded no full name for $user"
  finish
fi

# 2: the server's packages and its generated client, in mcp/ of the tree.
mcp="$root/mcp"
if (cd "$mcp" && npm ci --ignore-scripts --no-audit --no-fund) > "$scratch/npm.log" 2>&1; then
  pass "mcp: npm ci --ignore-scripts"
else
  fail "mcp: npm ci failed; its last lines follow"
  tail -n 15 "$scratch/npm.log"
  finish
fi
if gen=$(cd "$mcp" && node tools/generate.mjs 2>&1); then
  pass "mcp: the client is generated from the contract ($gen)"
else
  fail "mcp: the client was not generated: $gen"
  finish
fi

# 3, phase A: the tool, through the server over stdio.
answer="$scratch/answer.json"
(cd "$mcp" && OCUDOCKET_MCP_URL="$origin" OCUDOCKET_MCP_USER="$user" OCUDOCKET_MCP_PASSWORD="$password" OCD_MCP_FULL_NAME="$full_name" OCD_MCP_ANSWER_FILE="$answer" node test/stack/approve.mjs) 2>&1 | mask > "$scratch/approve.out"
approve_rc=${PIPESTATUS[0]}
grep -v '^mcp_approve_fails=' "$scratch/approve.out"
approve_fails=$(sed -n 's/^mcp_approve_fails=//p' "$scratch/approve.out" | tail -n 1)
if [ -z "$approve_fails" ]; then
  fail "approve: test/stack/approve.mjs printed no mcp_approve_fails= line (exit $approve_rc)"
elif [ "$approve_fails" != 0 ] || [ "$approve_rc" != 0 ]; then
  fails=$((fails + ${approve_fails:-0}))
  [ "$approve_fails" != 0 ] || fail "approve: test/stack/approve.mjs exited $approve_rc"
fi
if [ -s "$answer" ]; then
  if out=$(python3 -I "$root/ci/contract.py" validate contract/decisions.json approveDecision 200 "$answer" "$root" 2>&1); then
    pass "approve: the tool's answer validates against approveDecision"
  else
    fail "approve: the tool's answer does not validate against approveDecision: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ' | mask)"
  fi
else
  fail "approve: the tool's answer was not written"
fi

# 4, phase B: Sam's screen in Chromium.
web="$root/web"
playwright="$web/node_modules/.bin/playwright"
if [ ! -x "$playwright" ]; then
  if (cd "$web" && npm ci --ignore-scripts --no-audit --no-fund) > "$scratch/npm-web.log" 2>&1; then
    pass "screen: npm ci --ignore-scripts in web/"
  else
    fail "screen: npm ci in web/ failed; its last lines follow"
    tail -n 15 "$scratch/npm-web.log"
    finish
  fi
fi
deps=()
if [ "${GITHUB_ACTIONS:-}" = true ] && [ "$(uname -s)" = Linux ]; then deps=(--with-deps); fi
if (cd "$web" && "$playwright" install ${deps[@]+"${deps[@]}"} chromium) > "$scratch/browser.log" 2>&1; then
  pass "screen: Chromium is installed"
else
  fail "screen: Chromium could not be installed; its last lines follow"
  tail -n 15 "$scratch/browser.log"
  finish
fi
(cd "$web" && OCD_MCP_STACK="$sname" OCD_MCP_SCREEN_URL="$origin/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$password" "$playwright" test browser/mcp-approve.spec.ts) 2>&1 | mask > "$scratch/spec.out"
spec_rc=${PIPESTATUS[0]}
if [ "$spec_rc" = 0 ] && grep -q 'mcp-approve\.spec\.ts' "$scratch/spec.out" && grep -qE '(^|[^0-9])3 passed' "$scratch/spec.out" && ! grep -qE '[0-9]+ (skipped|failed|flaky|did not run)' "$scratch/spec.out"; then
  pass "screen: mcp-approve.spec.ts, 3 passed"
else
  fail "screen: mcp-approve.spec.ts did not pass 3 tests (exit $spec_rc); its last lines follow"
  tail -n 40 "$scratch/spec.out"
fi

finish
