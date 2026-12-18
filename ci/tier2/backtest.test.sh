#!/usr/bin/env bash
# Tier 2: the README's back-test command on the tier's stack (OCD_TIER_STACK and OCD_TIER_ROOT from ci/tier.sh; OCD_TIER_URL is not
# used). It writes no state on the stack, so nothing is put back.
#   (a) the `backtest` block of docs/readme/70-back-test.md, run verbatim with bash -c in the stack's folder (the dir= line of
#       ci/stack.sh info), prints exactly four lines (blank lines and CRs are not counted): the header with the count and the
#       three estimates with their errors, every figure read from expected/supplied/<snapshot date>/backtest.json of the tree
#       under test through ocudocket_io.expected, the labels written here;
#   (b) OcuDocket.Ops.Backtest.Run("nosuch") in an SC session prints one line "The back-test could not run: <text>", the text plain
#       (no "ERROR #" prefix) and naming the dataset asked for.
# It prints backtest_fails=<n> and exits non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
readme="$root/docs/readme/70-back-test.md"

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# block <readme> <name>: the content of the sh block that follows the marker <!-- ci-run: name -->.
block() {
  awk -v want="$2" '
    state == 0 && $0 == "<!-- ci-run: " want " -->" { state = 1; next }
    state == 1 && $0 ~ /^[ \t]*$/ { next }
    state == 1 && $0 == "```sh" { state = 2; next }
    state == 1 { exit 1 }
    state == 2 && $0 == "```" { found = 1; exit 0 }
    state == 2 { print }
    END { if (!found) exit 1 }
  ' "$1"
}

# The four lines the command prints, from the expected file of the tree under test.
wanted=$(python3 -I - "$root" <<'PY'
import os
import sys

root = sys.argv[1]
sys.path.insert(0, os.path.join(root, "python"))
from ocudocket_io import expected, manifest

as_of = manifest.load(os.path.join(root, "data", "supplied"))["snapshotDate"]
figures = expected.read(os.path.join(root, "expected"), "supplied", as_of, ["backtest"])[0]["figures"]
print("Back-test over %s delivered shipments, mean absolute error in days:" % format(figures["backtest.delivered"], ","))
for name, label in (("backtest.ship-date-plus-3", "Ship date plus 3 days"), ("backtest.eta", "ETA field"), ("backtest.requested", "Requested delivery date")):
    print("%s: %s" % (label, figures[name]))
PY
)
if [ -z "$wanted" ]; then
  echo "FAIL backtest: the expected figures could not be read"
  echo "backtest_fails=1"
  exit 1
fi

folder=$(bash "$stack" info --name "$stack_name" | sed -n 's/^dir=//p')
command=$(block "$readme" backtest) || command=""
if [ -z "$folder" ] || [ ! -d "$folder" ]; then
  echo "FAIL backtest: the folder of the stack $stack_name could not be read"
  echo "backtest_fails=1"
  exit 1
fi
if [ -z "$command" ]; then
  echo "FAIL backtest: docs/readme/70-back-test.md has no backtest block"
  echo "backtest_fails=1"
  exit 1
fi

# (a) the README command, verbatim, in the stack's folder.
got=$(cd "$folder" && env -u COMPOSE_FILE -u COMPOSE_PROJECT_NAME -u COMPOSE_PROFILES bash -c "$command" < /dev/null 2>&1 | tr -d '\r' | grep -v '^[[:space:]]*$')
if [ "$got" = "$wanted" ]; then
  pass "(a) the README command prints the four lines of expected/"
else
  fail "(a) the README command printed:
$got
and expected/ calls for:
$wanted"
fi

# (b) the failure path: one line of plain text that names the dataset, nothing thrown.
failure=$({ echo 'Do ##class(OcuDocket.Ops.Backtest).Run("nosuch")'; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r' | grep -o 'The back-test could not run: .*')
text=${failure#The back-test could not run: }
if [ "$(printf '%s\n' "$failure" | grep -c .)" = 1 ] && [ -n "$text" ] && [ "${text#ERROR #}" = "$text" ] && [ "${text#*nosuch}" != "$text" ]; then
  pass "(b) a dataset that is not installed prints one could-not-run line of plain text naming it"
else
  fail "(b) the failure line was: ${failure:-none}"
fi

echo "backtest_fails=$fails"
[ "$fails" -eq 0 ]
