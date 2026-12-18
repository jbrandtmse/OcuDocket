#!/usr/bin/env bash
# Tier 2: the executor's stop, seen by its consumers on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from
# ci/tier.sh). The executor (OcuDocket.Flow.Executor) applies a plan row by row and, when a put-back fails, sets changes-stopped
# through OcuDocket.Store.State; the status call and the press helper read that state.
#   1. In an SC session, a plan of two creates of zz-exec- orders is applied through OcuDocket.Test.Flow.ExecutorFixture with the
#      second call and the put-back of the first made to fail: the result is not-put-back and changes are stopped (RES not-put-back 1).
#   2. The status call over HTTP validates against the 200 schema of contract/status.json and says changesStopped true.
#   3. In a session, Press.Run answers changes-stopped on the channels screen, mcp and API, and writes no press record.
#   4. ci/stack.sh restore, and the status call answers again.
#   5. The status call says changesStopped false, the seam State.ChangesStopped() reads 0, the journal that row 1 kept is empty
#      again, and a plan of one create of a zz-exec- order is applied done.
# The stack is restored on exit when changes are still stopped.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-executor.XXXXXX") || exit 1
need_restore=0

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# session: the lines on stdin in an SC session of the stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r' | grep '^RES '; }

cleanup() {
  local rc=$?
  if [ "$need_restore" = 1 ]; then bash "$stack" restore --name "$stack_name" > /dev/null 2>&1; fi
  exit "$rc"
}
trap cleanup EXIT

# wait_status <seconds>: succeeds once the status call answers 200 with HTTP Basic within the time.
wait_status() {
  local t0=$SECONDS code
  while :; do
    code=$(curl -s -m 20 -o "$scratch/wait.json" -w '%{http_code}' -u sam:ocudocket "$url/v1/status" 2>/dev/null)
    [ "$code" = 200 ] && return 0
    [ $((SECONDS - t0)) -ge "$1" ] && return 1
    sleep 1
  done
}

# status_row <label> <true|false>: the status call answers 200, validates against the contract and says changesStopped as expected.
status_row() {
  local label=$1 want=$2 code out
  code=$(curl -s -m 20 -o "$scratch/status.json" -w '%{http_code}' -u sam:ocudocket "$url/v1/status" 2>/dev/null)
  if [ "$code" = 200 ]; then pass "$label: the status call answers 200"; else fail "$label: the status call answers $code"; return; fi
  if out=$(python3 -I "$root/ci/contract.py" validate contract/status.json getStatus 200 "$scratch/status.json" "$root" 2>&1); then
    pass "$label: the answer validates against the 200 schema of contract/status.json"
  else
    fail "$label: the answer does not validate: $(printf '%s\n' "$out" | head -n 3 | tr '\n' ' ')"
  fi
  if python3 -I -c '
import json, sys
data = json.load(open(sys.argv[1]))["data"]
sys.exit(0 if data["changesStopped"] is (sys.argv[2] == "true") else 1)
' "$scratch/status.json" "$want"; then
    pass "$label: changesStopped is $want"
  else
    fail "$label: changesStopped is not $want: $(head -c 300 "$scratch/status.json")"
  fi
}

started=$(session <<'LINES'
Write !,"RES stopped ",##class(OcuDocket.Store.State).ChangesStopped()
LINES
)
if [ "$started" = "RES stopped 0" ]; then
  pass "executor: changes are not stopped when the script starts"
else
  fail "executor: changes are stopped when the script starts: $started"
  exit 1
fi

# Row 1: the second call fails, and so does the put-back of the first.
need_restore=1
applied=$(session <<'LINES'
Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 uid FROM SC_Data.Supplier ORDER BY uid")
Do result.%Next()
Set supplier = result.%GetData(1)
Kill ^OcuDocket.Test("executor")
Set ^OcuDocket.Test("executor", "fail", 2) = 1, ^OcuDocket.Test("executor", "fail", 3) = 1
Set plan = {"operations": [{"op": "create", "object": "PurchaseOrder", "uid": "zz-exec-t1", "values": {"supplierId": (supplier)}}, {"op": "create", "object": "PurchaseOrder", "uid": "zz-exec-t2", "values": {"supplierId": (supplier)}}]}
Set sc = ##class(OcuDocket.Test.Flow.ExecutorFixture).Apply(plan, "2026-12-11T10:20:30Z", .outcome, .cause)
Write !,"RES ",outcome," ",##class(OcuDocket.Store.State).ChangesStopped()
Kill ^OcuDocket.Test("executor")
LINES
)
if [ "$applied" = "RES not-put-back 1" ]; then
  pass "executor: a failed put-back ends not-put-back and changes are stopped"
else
  fail "executor: the run did not end not-put-back with changes stopped: $applied"
  exit 1
fi

# Row 2: the status call over HTTP.
status_row "executor (stopped)" true

# Row 3: every channel is refused, with no press record.
pressed=$(session <<'LINES'
Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM OcuDocket_Store.Press")
Do result.%Next()
Set before = result.%GetData(1)
For channel = "screen", "mcp", "API" { Kill %request Set %request = ##class(%CSP.Request).%New() If channel '= "API" { Do %request.InsertCgiEnv(##class(OcuDocket.Flow.Press).#ChannelHeader, channel) } Set command = ##class(OcuDocket.Flow.FullNameLookup).%New() Set sc = ##class(OcuDocket.Flow.Press).Run(command, {}, "", .press) Write !,"RES ",channel," ",##class(OcuDocket.Api.CodedError).CodeOf(sc) }
Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM OcuDocket_Store.Press")
Do result.%Next()
Write !,"RES records ",result.%GetData(1) - before
LINES
)
if [ "$pressed" = "$(printf 'RES screen changes-stopped\nRES mcp changes-stopped\nRES API changes-stopped\nRES records 0')" ]; then
  pass "executor: a press on screen, mcp and API is refused with changes-stopped and writes no record"
else
  fail "executor: the presses were not all refused with no record: $pressed"
fi

# Row 4: a restore puts the saved copy back.
if bash "$stack" restore --name "$stack_name" > "$scratch/restore.out" 2>&1 && wait_status 120; then
  pass "executor: the stack is restored and answers"
  need_restore=0
else
  fail "executor: the restore did not leave an answering stack: $(tail -n 3 "$scratch/restore.out")"
  exit 1
fi

# Row 5: changes run again.
status_row "executor (restored)" false
after=$(session <<'LINES'
Write !,"RES stopped ",##class(OcuDocket.Store.State).ChangesStopped()
Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM OcuDocket_Store.Journal")
Do result.%Next()
Write !,"RES journal ",result.%GetData(1)
Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 uid FROM SC_Data.Supplier ORDER BY uid")
Do result.%Next()
Set supplier = result.%GetData(1)
Set plan = {"operations": [{"op": "create", "object": "PurchaseOrder", "uid": "zz-exec-t3", "values": {"supplierId": (supplier)}}]}
Set sc = ##class(OcuDocket.Flow.Executor).Apply(plan, "2026-12-11T10:20:30Z", .outcome, .cause)
Write !,"RES applied ",outcome," ",$System.Status.IsOK(sc)
Do ##class(OcuDocket.Product.DataApi).Delete("purchaseorders", "zz-exec-t3")
LINES
)
if [ "$after" = "$(printf 'RES stopped 0\nRES journal 0\nRES applied done 1')" ]; then
  pass "executor: after a restore the seam reads 0, the journal is empty and a plan is applied done"
else
  fail "executor: after the restore: $after"
fi

echo "executor_fails=$fails"
[ "$fails" -eq 0 ]
