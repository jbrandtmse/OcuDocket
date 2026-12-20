#!/usr/bin/env bash
# Tier 2: the decision log call over HTTP, on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from ci/tier.sh).
#   0. The script needs an empty log, so it starts from a restore (AD-22), whatever ran on the stack before it.
#   1. Step 2a on ("0 1 2a"): with no credentials /v1/log answers 401 with an empty body (the platform's bare 401).
#   2. Signed in with HTTP Basic, the empty log answers 200, data is [], and the answer validates against listLogEntries
#      (contract/log.json).
#   3. In a session, OcuDocket.Test.Store.DecisionLogTest.Sample() writes one entry of each kind through the writer: a decision with
#      its copy and a record of plain data, a change of the minimum days, a confirmed job, a failed action and one not put back.
#   4. Signed in, data holds the five newest first. The whole answer, with the record of the one entry that has it, validates against
#      listLogEntries (the record is a LogRecord). That entry's record equals the record the sample attached as JSON, its decision is the copy's uid, and the copy
#      of the decision (no rows, its logEntry the entry's id) validates against SettledDecision (contract/decisions.json). The
#      entry's issueUid is the copy's, and every other entry's is null. The
#      by-lines, the failure sentences and the settings strings are those the renderer gives in a session for the Log catalog's keys
#      (only "Demo visitor" is fixed wording, so no sentence is written out here).
#      The class is then compiled again, and the entries are the same.
#   5. ci/stack.sh restore, and the status call answers again. With step 2a on again, the log serves data [], the id counter is back
#      at its start, and the call with no credentials is still a bare 401.
# The install's step list is put back as it was, and the stack is restored on exit when the entries are still there. The script prints
# log_fails=<n> and exits non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-log.XXXXXX") || exit 1
need_restore=0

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

# 0: an empty log, whatever ran on the stack before this script.
if bash "$stack" restore --name "$stack_name" > "$scratch/restore-first.out" 2>&1 && wait_status 120; then
  pass "log: the stack is restored before the first call"
else
  echo "FAIL log: the first restore did not leave an answering stack: $(tail -n 3 "$scratch/restore-first.out")"
  echo "log_fails=1"
  exit 1
fi

# The step list as the stack holds it now, as <$Data>|<value>.
original=$(session <<'LINES' | sed -n 's/^RES steps //p'
Write !,"RES steps ",$Data(^OcuDocket.Config("steps")),"|",$Get(^OcuDocket.Config("steps"))
LINES
)
if [ -z "$original" ]; then
  echo "FAIL log: the stack's step list could not be read"
  echo "log_fails=1"
  exit 1
fi

# set_steps <list>: the install's step list.
set_steps() { session > /dev/null <<LINES
Set ^OcuDocket.Config("steps") = "$1"
LINES
}

cleanup() {
  local rc=$?
  if [ "$need_restore" = 1 ]; then bash "$stack" restore --name "$stack_name" > /dev/null 2>&1; fi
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

# bare_401 <label>: the log call with no credentials answers 401 with an empty body.
bare_401() {
  local code
  code=$(curl -s -m 20 -o "$scratch/bare.out" -w '%{http_code}' "$url/v1/log" 2> /dev/null)
  if [ "$code" = 401 ] && [ ! -s "$scratch/bare.out" ]; then pass "$1: /v1/log with no credentials answers a bare 401"; else fail "$1: /v1/log with no credentials answered $code with $(head -c 120 "$scratch/bare.out")"; fi
}

# empty_log <label>: signed in, the log answers 200, validates against listLogEntries and holds no entry.
empty_log() {
  local code out
  code=$(curl -s -m 20 -o "$scratch/log.json" -w '%{http_code}' -u sam:ocudocket "$url/v1/log" 2> /dev/null)
  if [ "$code" = 200 ]; then pass "$1: /v1/log answers 200"; else fail "$1: /v1/log answered $code with $(head -c 120 "$scratch/log.json")"; return; fi
  if out=$(python3 -I "$root/ci/contract.py" validate contract/log.json listLogEntries 200 "$scratch/log.json" "$root" 2>&1); then
    pass "$1: the answer validates against listLogEntries"
  else
    fail "$1: the answer does not validate against listLogEntries: $(printf '%s\n' "$out" | head -n 3 | tr '\n' ' ')"
  fi
  if python3 -I -c '
import json, sys
sys.exit(0 if json.load(open(sys.argv[1]))["data"] == [] else 1)
' "$scratch/log.json"; then
    pass "$1: data is []"
  else
    fail "$1: data is not []: $(head -c 200 "$scratch/log.json")"
  fi
}

# 1 and 2: step 2a on, nothing written yet.
set_steps "0 1 2a"
bare_401 "log (before)"
empty_log "log (before)"

# 3: the sample entries, written through the writer.
need_restore=1
session > "$scratch/sample.txt" <<'LINES'
Set sample = ##class(OcuDocket.Test.Store.DecisionLogTest).Sample()
Set iterator = sample.%GetIterator() While iterator.%GetNext(.key, .value) { Write !, "RES sample ", key, " ", ##class(OcuDocket.Test.Flow.ShapeTest).Ascii($Select($IsObject(value): value.%ToJSON(), 1: value)) }
LINES
error=$(sed -n 's/^RES sample error //p' "$scratch/sample.txt")
if [ -n "$error" ]; then
  fail "log: the sample reported an error: $error"
  echo "log_fails=$fails"
  exit 1
fi
for name in ids copy record; do
  sed -n "s/^RES sample $name //p" "$scratch/sample.txt" > "$scratch/$name.json"
  if [ -s "$scratch/$name.json" ]; then pass "log: the sample printed its $name"; else fail "log: the sample printed no $name"; fi
done
# The writes are in step 2a, whatever the sample's fixtures left.
set_steps "0 1 2a"
# The Log catalog's sentences as the renderer gives them, with the sample's who ("Demo visitor", the fixed wording) and figures.
session <<'LINES' | sed -n 's/^RES expected //p' > "$scratch/expected.json"
Set r = "OcuDocket.Text.Renderer", f = "OcuDocket.Text.Formatter", who = {"who": "Demo visitor"}, e = {}
For key = "by.screen", "by.mcp", "by.api" { Do e.%Set(key, $ClassMethod(r, "Render", "log." _ key, who)) }
For key = "failed.nothing-changed", "failed.not-put-back", "setting.title" { Do e.%Set(key, $ClassMethod(r, "Render", "log." _ key)) }
Do e.%Set("setting.choice", $ClassMethod(r, "Render", "log.setting.choice", {"days": "14"}))
Set days = $ClassMethod(f, "Change", "21", "14"), stock = $ClassMethod(f, "Change", $ClassMethod(f, "Count", 41210, "unit", "units"), $ClassMethod(f, "Count", 52430, "unit", "units"))
Do e.%Set("setting.effect", $ClassMethod(r, "Render", "log.setting.effect", {"days": (days), "stock": (stock)}))
Write !, "RES expected ", ##class(OcuDocket.Test.Flow.ShapeTest).Ascii(e.%ToJSON())
LINES
if [ -s "$scratch/expected.json" ]; then pass "log: the catalog's sentences were rendered in a session"; else fail "log: the catalog's sentences could not be rendered"; fi

# 4: the log call over the entries.
code=$(curl -s -m 20 -o "$scratch/log.json" -w '%{http_code}' -u sam:ocudocket "$url/v1/log" 2> /dev/null)
if [ "$code" = 200 ]; then pass "log: /v1/log answers 200 with the entries"; else fail "log: /v1/log answered $code with $(head -c 120 "$scratch/log.json")"; fi
if python3 -I -c '
import json, sys
folder = sys.argv[1]
ids = json.load(open(folder + "/ids.json"))
data = json.load(open(folder + "/log.json"))["data"]
assert [entry["id"] for entry in data] == list(reversed(ids)), "newest first: %r" % [entry["id"] for entry in data]
assert len(data) == 5, len(data)
with_record = [entry for entry in data if "record" in entry]
assert len(with_record) == 1, "one entry has a record"
assert with_record[0]["record"] == json.load(open(folder + "/record.json")), "the record equals the record the sample attached"
' "$scratch" 2> "$scratch/check.err"; then
  pass "log: the entries are newest first, and the record equals the one the sample attached"
else
  fail "log: the entries are not as written: $(tail -n 1 "$scratch/check.err")"
fi
# The whole answer, with its envelope and the record of the one entry that has it, validates against listLogEntries.
if out=$(python3 -I "$root/ci/contract.py" validate contract/log.json listLogEntries 200 "$scratch/log.json" "$root" 2>&1); then
  pass "log: the answer, with its record kept, validates against listLogEntries"
else
  fail "log: the answer does not validate against listLogEntries: $(printf '%s\n' "$out" | head -n 3 | tr '\n' ' ')"
fi
if out=$(python3 -I "$root/ci/contract.py" validate-schema contract/decisions.json SettledDecision "$scratch/copy.json" "$root" 2>&1); then
  pass "log: the copy validates against SettledDecision"
else
  fail "log: the copy does not validate against SettledDecision: $(printf '%s\n' "$out" | head -n 3 | tr '\n' ' ')"
fi
if python3 -I -c '
import json, sys
folder = sys.argv[1]
copy = json.load(open(folder + "/copy.json"))
ids = json.load(open(folder + "/ids.json"))
assert "rows" not in copy and copy["state"] == "settled", "no rows and settled"
assert copy["logEntry"] == ids[0], "the copy carries the id of its entry"
assert copy["chosenOption"] == "cancel", "the chosen option"
data = json.load(open(folder + "/log.json"))["data"]
assert data[4]["decision"] == copy["uid"], "the entry names the uid of the decision it settled: %r" % data[4]["decision"]
assert isinstance(copy["issueUid"], str) and copy["issueUid"], "the copy holds an issue id: %r" % copy["issueUid"]
assert data[4]["issueUid"] == copy["issueUid"], "the entry serves the issue id of its copy: %r" % data[4]["issueUid"]
assert [entry["issueUid"] for entry in data[:4]] == [None] * 4, "every other entry serves a null issueUid"
assert list(data[4])[list(data[4]).index("decision") + 1] == "issueUid", "issueUid stands right after decision"
' "$scratch" 2> "$scratch/check.err"; then
  pass "log: the copy has no rows and carries the id of its entry, and the entry names the copy's decision and its issue"
else
  fail "log: the copy is not as written: $(tail -n 1 "$scratch/check.err")"
fi
if python3 -I -c '
import json, sys
data = json.load(open(sys.argv[1] + "/log.json"))["data"]
said = json.load(open(sys.argv[1] + "/expected.json"))
setting = [entry for entry in data if entry["title"] == said["setting.title"]]
assert len(setting) == 1, "one settings entry"
entry = setting[0]
assert entry["choice"] == said["setting.choice"], entry["choice"]
assert entry["effect"] == said["setting.effect"], entry["effect"]
assert "\u2192" in entry["effect"], "the arrow is served over HTTP: %r" % entry["effect"]
assert entry["byLine"] == said["by.api"], entry["byLine"]
assert [entry["byLine"] for entry in data] == [said["by.screen"], said["by.screen"], said["by.mcp"], said["by.api"], said["by.screen"]], "the by-lines"
assert [entry["effect"] for entry in data[:2]] == [said["failed.not-put-back"], said["failed.nothing-changed"]], "the failure sentences"
assert [entry["result"] for entry in data] == ["not-done", "not-done", "done", "done", "done"], "the results"
assert all(entry["decision"] is None for entry in data[:4]) and data[4]["decision"], "the decision of the entry that has a copy only"
' "$scratch" 2> "$scratch/check.err"; then
  pass "log: the by-lines, the failure sentences and the settings strings are the catalog's"
else
  fail "log: the strings are not the catalog's: $(tail -n 1 "$scratch/check.err")"
fi
bare_401 "log (written)"

# A class that is compiled again over its entries keeps them.
compiled=$(session <<'LINES' | sed -n 's/^RES compile //p'
Set sc = $System.OBJ.Compile("OcuDocket.Store.DecisionLog", "ck-d")
Write !, "RES compile ", +$System.Status.IsOK(sc)
LINES
)
code=$(curl -s -m 20 -o "$scratch/again.json" -w '%{http_code}' -u sam:ocudocket "$url/v1/log" 2> /dev/null)
if [ "$compiled" = 1 ] && [ "$code" = 200 ] && python3 -I -c '
import json, sys
a = json.load(open(sys.argv[1] + "/again.json"))["data"]
b = json.load(open(sys.argv[1] + "/log.json"))["data"]
sys.exit(0 if a == b and len(a) == 5 else 1)
' "$scratch"; then
  pass "log: the class compiled again over its entries keeps all five"
else
  fail "log: the entries are not the same after the class was compiled again (compiled=$compiled, status $code)"
fi

# 5: a restore empties the log.
if bash "$stack" restore --name "$stack_name" > "$scratch/restore.out" 2>&1 && wait_status 120; then
  pass "log: the stack is restored and answers"
  need_restore=0
else
  fail "log: the restore did not leave an answering stack: $(tail -n 3 "$scratch/restore.out")"
  echo "log_fails=$fails"
  exit 1
fi
set_steps "0 1 2a"
empty_log "log (restored)"
counter=$(session <<'LINES' | sed -n 's/^RES counter //p'
Write !, "RES counter ", $Data(^OcuDocket.Store.DecisionLogNumber)
LINES
)
if [ "$counter" = 0 ]; then pass "log (restored): the id counter is back at its start"; else fail "log (restored): the id counter survived the restore ($counter)"; fi
bare_401 "log (restored)"

echo "log_fails=$fails"
[ "$fails" -eq 0 ]
