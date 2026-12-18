#!/usr/bin/env bash
# Tier 2: a pack list and a chased mark through the executor, the decision log and the log call over HTTP, on the tier's stack
# (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from ci/tier.sh).
#   0. The script starts from a restore (AD-22), so the log is empty and no shipment is marked, whatever ran on the stack before it.
#   1. In a session with the step list "0 1 2a 3", OcuDocket.Test.Flow.PackListEntryTest.Sample() applies a test-only plan that sets
#      ocuChasedTime of a supply shipment to @now through the executor, renders a pack list at Action.EntryOf and writes the entry.
#   2. Signed in, the log call answers 200, and the whole answer, with the record of the entry, validates against listLogEntries
#      (contract/log.json). The entry's record equals the record the sample says the pack list is rendered to.
#   3. In a session, SQL reads the shipment's ocuChasedTime as the instant of the entry.
#   4. In a session, OcuDocket.Test.Api.SettledRecordTest.Sample() settles a test decision whose log entry holds the pack list. Signed
#      in, the decision read answers 200, the whole answer validates against getDecision (contract/decisions.json), and its record
#      equals the record the sample says the entry holds.
# The sample of check 4 is taken away (Unsample), the install's step list is put back as it was, and the stack is restored on exit. The script prints pack_list_fails=<n> and exits
# non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-pack-list.XXXXXX") || exit 1
# Until the full cleanup below takes over, an early exit still removes the scratch folder.
trap 'rm -rf -- "$scratch"' EXIT
need_restore=0
need_unsample=0

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# session: the lines on stdin in an SC session of the stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r' | grep '^RES '; }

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

# 0: a restored stack.
if bash "$stack" restore --name "$stack_name" > "$scratch/restore-first.out" 2>&1 && wait_status 120; then
  pass "pack list: the stack is restored before the first call"
else
  echo "FAIL pack list: the first restore did not leave an answering stack: $(tail -n 3 "$scratch/restore-first.out")"
  echo "pack_list_fails=1"
  exit 1
fi

# The step list as the stack holds it now, as <$Data>|<value>.
original=$(session <<'LINES' | sed -n 's/^RES steps //p'
Write !,"RES steps ",$Data(^OcuDocket.Config("steps")),"|",$Get(^OcuDocket.Config("steps"))
LINES
)
if [ -z "$original" ]; then
  echo "FAIL pack list: the stack's step list could not be read"
  echo "pack_list_fails=1"
  exit 1
fi

cleanup() {
  local rc=$?
  if [ "$need_unsample" = 1 ]; then
    session > /dev/null <<'LINES'
Do ##class(OcuDocket.Test.Api.SettledRecordTest).Unsample()
LINES
  fi
  if [ "$need_restore" = 1 ]; then
    bash "$stack" restore --name "$stack_name" > /dev/null 2>&1
    wait_status 120 || true
  fi
  if [ "${original%%|*}" = 0 ]; then
    session > /dev/null <<'LINES'
Kill ^OcuDocket.Config("steps")
LINES
  else
    session > /dev/null <<LINES
Set ^OcuDocket.Config("steps") = "${original#*|}"
LINES
  fi
  rm -rf -- "$scratch"
  exit "$rc"
}
trap cleanup EXIT

# 1: the sample, in step 3.
need_restore=1
session > "$scratch/sample.txt" <<'LINES'
Set ^OcuDocket.Config("steps") = "0 1 2a 3"
Set sample = ##class(OcuDocket.Test.Flow.PackListEntryTest).Sample()
Set iterator = sample.%GetIterator() While iterator.%GetNext(.key, .value) { Write !, "RES sample ", key, " ", ##class(OcuDocket.Test.Flow.ShapeTest).Ascii($Select($IsObject(value): value.%ToJSON(), 1: value)) }
Write !, "RES chased ", ##class(OcuDocket.Test.Ops.ChasedTimeAttributeTest).SqlChased(sample.uid)
LINES
error=$(sed -n 's/^RES sample error //p' "$scratch/sample.txt")
if [ -n "$error" ]; then
  fail "pack list: the sample reported an error: $error"
  echo "pack_list_fails=$fails"
  exit 1
fi
for name in ids uid at record; do
  sed -n "s/^RES sample $name //p" "$scratch/sample.txt" > "$scratch/$name.json"
  if [ -s "$scratch/$name.json" ]; then pass "pack list: the sample printed its $name"; else fail "pack list: the sample printed no $name"; fi
done
sed -n 's/^RES chased //p' "$scratch/sample.txt" > "$scratch/chased.txt"

# 2: the log call over the entry.
code=$(curl -s -m 20 -o "$scratch/log.json" -w '%{http_code}' -u sam:ocudocket "$url/v1/log" 2> /dev/null)
if [ "$code" = 200 ]; then pass "pack list: /v1/log answers 200 with the entry"; else fail "pack list: /v1/log answered $code with $(head -c 120 "$scratch/log.json")"; fi
if out=$(python3 -I "$root/ci/contract.py" validate contract/log.json listLogEntries 200 "$scratch/log.json" "$root" 2>&1); then
  pass "pack list: the whole answer, with the record, validates against listLogEntries"
else
  fail "pack list: the answer does not validate against listLogEntries: $(printf '%s\n' "$out" | head -n 3 | tr '\n' ' ')"
fi
if python3 -I -c '
import json, sys
folder = sys.argv[1]
ids = json.load(open(folder + "/ids.json"))
data = json.load(open(folder + "/log.json"))["data"]
assert [entry["id"] for entry in data] == ids, "the log serves the one entry: %r" % [entry["id"] for entry in data]
record = data[0]["record"]
assert record == json.load(open(folder + "/record.json")), "the record equals the rendered pack list"
pack = record["packList"]
assert [pack["groups"][name]["count"]["value"] for name in ("ship", "wait")] == [2, 1], "the groups count their lines"
assert [line["group"] for line in pack["lines"]] == ["ship", "wait", "ship"], "the lines keep the plan order"
assert data[0]["at"] == open(folder + "/at.json").read().strip(), "the entry has the instant of the plan"
' "$scratch" 2> "$scratch/check.err"; then
  pass "pack list: the entry's record is the rendered pack list, in the plan's order"
else
  fail "pack list: the entry is not as written: $(tail -n 1 "$scratch/check.err")"
fi
# The contract's with-pack-list example holds the record the server renders for the sample's pack list.
if python3 -I -c '
import json, sys
folder, root = sys.argv[1], sys.argv[2]
contract = json.load(open(root + "/contract/log.json"))
example = contract["paths"]["/v1/log"]["get"]["responses"]["200"]["content"]["application/json"]["examples"]["with-pack-list"]["value"]
served = json.load(open(folder + "/log.json"))["data"][0]["record"]
assert example["data"][0]["record"] == served, "the example record differs from the served record"
' "$scratch" "$root" 2> "$scratch/example.err"; then
  pass "pack list: the contract example's record is the record the server renders"
else
  fail "pack list: the contract example is not what the server renders: $(tail -n 1 "$scratch/example.err")"
fi

# 3: the shipment's chased time, read by SQL in the session.
if python3 -I -c '
import json, sys
at = open(sys.argv[1] + "/at.json").read().strip()
chased = open(sys.argv[1] + "/chased.txt").read().strip()
sys.exit(0 if chased == at else 1)
' "$scratch"; then
  pass "pack list: SQL reads the shipment's ocuChasedTime as the instant of the entry"
else
  fail "pack list: the shipment reads $(cat "$scratch/chased.txt") by SQL"
fi

# 4: the settled decision of an entry that holds a pack list, read over HTTP.
need_unsample=1
session > "$scratch/settled.txt" <<'LINES'
Set sample = ##class(OcuDocket.Test.Api.SettledRecordTest).Sample()
Write !, "RES settled error ", sample.error
Write !, "RES settled uid ", sample.uid
Write !, "RES settled record ", ##class(OcuDocket.Test.Flow.ShapeTest).Ascii($Select($IsObject(sample.record): sample.record.%ToJSON(), 1: ""))
LINES
settled_error=$(sed -n 's/^RES settled error //p' "$scratch/settled.txt")
settled_uid=$(sed -n 's/^RES settled uid //p' "$scratch/settled.txt")
sed -n 's/^RES settled record //p' "$scratch/settled.txt" > "$scratch/settled-record.json"
if [ -n "$settled_error" ] || [ -z "$settled_uid" ] || [ ! -s "$scratch/settled-record.json" ]; then
  fail "pack list: the settled sample was not made: ${settled_error:-no uid or record printed}"
else
  code=$(curl -s -m 20 -o "$scratch/decision.json" -w '%{http_code}' -u sam:ocudocket "$url/v1/decisions/$settled_uid" 2> /dev/null)
  if [ "$code" = 200 ]; then pass "pack list: the settled decision read answers 200"; else fail "pack list: the settled decision read answered $code with $(head -c 120 "$scratch/decision.json")"; fi
  if out=$(python3 -I "$root/ci/contract.py" validate contract/decisions.json getDecision 200 "$scratch/decision.json" "$root" 2>&1); then
    pass "pack list: the settled decision, with its record, validates against getDecision"
  else
    fail "pack list: the settled decision does not validate against getDecision: $(printf '%s\n' "$out" | head -n 3 | tr '\n' ' ')"
  fi
  if python3 -I -c '
import json, sys
folder = sys.argv[1]
served = json.load(open(folder + "/decision.json"))["data"]
assert served["state"] == "settled", "the decision is settled: %r" % served.get("state")
assert "record" in served, "the settled decision serves its record"
assert served["record"] == json.load(open(folder + "/settled-record.json")), "the served record equals the entry record"
assert "packList" in served["record"], "the record holds the pack list"
' "$scratch" 2> "$scratch/settled.err"; then
    pass "pack list: the settled decision serves the entry's record, unchanged"
  else
    fail "pack list: the settled decision's record is not the entry's: $(tail -n 1 "$scratch/settled.err")"
  fi
fi

echo "pack_list_fails=$fails"
[ "$fails" -eq 0 ]
