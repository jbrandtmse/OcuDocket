#!/usr/bin/env bash
# Sourced by ci/tier.sh (once, before the first tier 3 class: a restore between classes would take the results of the classes before
# it) and by ci/tier3/minimum-days.test.sh (before its stage); not a test, and not run by itself. recorded_fresh <stack> <url> <scratch>
# makes sure the stack does not start from a dead recorded storm warning (DW-484, AD-22).
# An earlier test can leave the warning withdrawn, failed or settled, which IssueKpiFixture.LoadHeads refuses, and the stage of a tier 3
# class or script then stops with "not staged". It reads IssueKpiFixture.RecordedState in a session of the stack; when the state is
# withdrawn, failed or settled it runs `ci/stack.sh restore` (the caller's $stack when that names a file, else ci/stack.sh, the folder
# above this file's) and waits up to 120 s until GET /v1/status answers 200, as ci/tier2/settings.test.sh does. A listed, open or absent warning, or a
# state that cannot be read, costs no restore. It prints one line that names what it did, writes its working files into <scratch>, and
# returns non-zero only when the restore did not leave an answering stack.
recorded_fresh() {
  local name=$1 url=$2 scratch=$3 stack_sh state t0 code
  stack_sh=${stack:-}
  [ -f "$stack_sh" ] || stack_sh="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/stack.sh"
  state=$({
    echo 'Set state = ##class(OcuDocket.Test.Product.IssueKpiFixture).RecordedState()'
    echo 'Write !,"RES recorded-state [",state,"]"'
    echo Halt
  } | bash "$stack_sh" session --name "$name" SC 2> /dev/null | LC_ALL=C tr -d '\r' | LC_ALL=C sed -n 's/^RES recorded-state \[\(.*\)\]$/\1/p' | tail -n 1)
  case $state in
    withdrawn | failed | settled) ;;
    *)
      echo "recorded warning: ${state:-none or unreadable}, no restore"
      return 0
      ;;
  esac
  if ! bash "$stack_sh" restore --name "$name" > "$scratch/recorded-fresh-restore.out" 2>&1; then
    echo "recorded warning: $state, and the restore failed: $(tail -n 3 "$scratch/recorded-fresh-restore.out" | tr '\n' ' ')"
    return 1
  fi
  t0=$SECONDS
  while :; do
    code=$(curl -s -m 20 -o "$scratch/recorded-fresh-status.json" -w '%{http_code}' -u sam:ocudocket "$url/v1/status" 2> /dev/null)
    if [ "$code" = 200 ]; then
      echo "recorded warning: $state, the stack was restored"
      return 0
    fi
    if [ $((SECONDS - t0)) -ge 120 ]; then
      echo "recorded warning: $state, the stack was restored but did not answer within 120 s"
      return 1
    fi
    sleep 1
  done
}
