#!/usr/bin/env bash
# Tier 2: the status call over HTTP, read twice on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from ci/tier.sh).
# Each answer validates against the 200 schema of contract/status.json (ci/contract.py validate, common.json resolved), and each of
# its eight fields equals what its seam gives in an SC session of the same stack: StateVersion.Current(), SavedCopy.CapturedAt(),
# ResetNumber() and RestoredAt(), Store.State.StartsFreshAt(Config.Demo(), FreshAfter(), FreshCap()), State.ChangesStopped(),
# Clock.Now() (the answer's serverTime lies between the session's two reads around the call) and the sorted union of
# Api.Area.Prefixes() and Rules.Bridge.Features() (the record the install made of the plug-in features: the call never scans).
#   1. restored: right after ci/stack.sh restore, with the README's account: capturedAt and restoredAt times (not null), startsFreshAt
#      null, changesStopped false, stateVersion <resetNumber>-0.
#   2. moved: every field moved off its default: a change counted (State.Moved()), the demo setting on with a press counted,
#      changes stopped, ^OcuDocket.Clock("testOffset") at 400 days, and a test-only area (prefix zz-status) made at run time with
#      Test/Core/ClassFixture. stateVersion is <resetNumber>-1, startsFreshAt is the seam's instant, changesStopped is true,
#      serverTime lies 400 days ahead of this host's clock, and features hold zz-status.
#   3. alone: the stack restored again, a broken plug-in file (STEP "0" and no detect) written into the instance's
#      python/ocudocket/warnings/ and the dataset's manifest.json copy moved aside. The status call still answers 200 and validates,
#      with the recorded dataset and as-of date and the features of row 1, and a route of another area (the test area zz-status
#      made again, with its /ping route) answers 500 with exactly {code, message}.
# The script starts and ends with a restore; the area class is removed, the offset killed, the broken plug-in file removed, the
# manifest copy put back and the stack restored also on a failure.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
area=OcuDocket.Test.Api.ZzStatusArea
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-status.XXXXXX") || exit 1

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
  session > /dev/null <<LINES
Do ##class(OcuDocket.Test.Core.ClassFixture).Remove("$area")
Kill ^OcuDocket.Clock("testOffset")
Do ##class(%File).Delete(\$SYSTEM.Util.ManagerDirectory() _ "python/ocudocket/warnings/zz_status_broken.py")
Set manifest = ##class(OcuDocket.Product.Dataset).Folder(##class(OcuDocket.Core.Config).Dataset()) _ "manifest.json"
If '##class(%File).Exists(manifest) && ##class(%File).Exists(manifest _ ".aside") Do ##class(%File).Rename(manifest _ ".aside", manifest)
LINES
  bash "$stack" restore --name "$stack_name" > /dev/null 2>&1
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

# seams <out file>: the seam values of the eight fields, one RES line each.
seams() {
  session > "$1" <<'LINES'
Write !,"RES time ",##class(OcuDocket.Core.Clock).Now()
Write !,"RES version ",##class(OcuDocket.Core.StateVersion).Current()
Write !,"RES captured ",##class(OcuDocket.Core.SavedCopy).CapturedAt()
Write !,"RES reset ",##class(OcuDocket.Core.SavedCopy).ResetNumber()
Write !,"RES restored ",##class(OcuDocket.Core.SavedCopy).RestoredAt()
Write !,"RES fresh ",##class(OcuDocket.Store.State).StartsFreshAt(##class(OcuDocket.Core.Config).Demo(), ##class(OcuDocket.Core.Config).FreshAfter(), ##class(OcuDocket.Core.Config).FreshCap())
Write !,"RES stopped ",##class(OcuDocket.Store.State).ChangesStopped()
Kill union
For list = ##class(OcuDocket.Api.Area).Prefixes(), ##class(OcuDocket.Rules.Bridge).Features() { Set iterator = list.%GetIterator() While iterator.%GetNext(.index, .feature) { Set union(feature) = "" } }
Set features = "", feature = $Order(union(""))
While feature '= "" { Set features = features _ $Select(features = "": "", 1: "|") _ feature, feature = $Order(union(feature)) }
Write !,"RES features ",features
LINES
}

# read_call <out file>: the status call with HTTP Basic; prints the code.
read_call() { curl -s -m 20 -o "$1" -w '%{http_code}' -u sam:ocudocket "$url/v1/status" 2>/dev/null; }

# read_row <label> <expectation: restored|moved>: reads the call between two clock reads, validates it, and compares each field with its seam.
read_row() {
  local label=$1 mode=$2 code time2 out
  seams "$scratch/$mode-seams.txt"
  code=$(read_call "$scratch/$mode.json")
  time2=$(session <<'LINES' | sed -n 's/^RES time2 //p'
Write !,"RES time2 ",##class(OcuDocket.Core.Clock).Now()
LINES
)
  if [ "$code" = 200 ]; then pass "$label: the status call answers 200"; else fail "$label: the status call answers $code"; return; fi
  if out=$(python3 -I "$root/ci/contract.py" validate contract/status.json getStatus 200 "$scratch/$mode.json" "$root" 2>&1); then
    pass "$label: the answer validates against the 200 schema of contract/status.json"
  else
    fail "$label: the answer does not validate: $(printf '%s\n' "$out" | head -n 3 | tr '\n' ' ')"
  fi
  if out=$(python3 -I - "$scratch/$mode.json" "$scratch/$mode-seams.txt" "$mode" "$time2" "$scratch/restored.json" <<'PY' 2>&1
import calendar, json, re, sys, time

answer = json.load(open(sys.argv[1]))
seam = {}
for line in open(sys.argv[2]):
    key, _, value = line.rstrip("\n")[4:].partition(" ")
    seam[key] = value
mode, time2 = sys.argv[3], sys.argv[4]
first = json.load(open(sys.argv[5])) if mode == "alone" else None
data = answer["data"]
bad = []


def same(name, found, wanted):
    if found != wanted:
        bad.append("%s is %r, its seam gives %r" % (name, found, wanted))


def or_null(text):
    return text if text != "" else None


same("stateVersion", data["stateVersion"], seam["version"])
same("envelope stateVersion", answer["stateVersion"], seam["version"])
same("capturedAt", data["capturedAt"], or_null(seam["captured"]))
same("resetNumber", data["resetNumber"], int(seam["reset"]))
same("restoredAt", data["restoredAt"], or_null(seam["restored"]))
same("startsFreshAt", data["startsFreshAt"], or_null(seam["fresh"]))
same("changesStopped", data["changesStopped"], seam["stopped"] == "1")
same("features", data["features"], sorted(set(f for f in seam["features"].split("|") if f)))
if not (seam["time"] <= data["serverTime"] <= time2):
    bad.append("serverTime %s is not between the session's reads %s and %s" % (data["serverTime"], seam["time"], time2))
for name in ("capturedAt", "restoredAt"):
    if not isinstance(data[name], str):
        bad.append("%s is %r, not a time, on a stack that was captured and restored" % (name, data[name]))
if mode in ("restored", "alone"):
    same("stateVersion (restored)", data["stateVersion"], "%s-0" % data["resetNumber"])
    same("startsFreshAt (restored)", data["startsFreshAt"], None)
    same("changesStopped (restored)", data["changesStopped"], False)
    if "zz-status" in data["features"] or "status" not in data["features"]:
        bad.append("features %r hold zz-status or lack status" % data["features"])
if mode == "alone":
    same("features (alone)", data["features"], first["data"]["features"])
    same("dataset (alone)", answer["dataset"], first["dataset"])
    same("asOf (alone)", answer["asOf"], first["asOf"])
if mode == "moved":
    same("stateVersion (moved)", data["stateVersion"], "%s-1" % data["resetNumber"])
    if data["startsFreshAt"] is None:
        bad.append("startsFreshAt is null although a press is counted with the demo setting on")
    same("changesStopped (moved)", data["changesStopped"], True)
    if "zz-status" not in data["features"]:
        bad.append("features %r lack zz-status" % data["features"])
    ahead = (calendar.timegm(time.strptime(data["serverTime"], "%Y-%m-%dT%H:%M:%SZ")) - time.time()) / 86400
    if not (399 <= ahead <= 401):
        bad.append("serverTime is %.1f days ahead of this host's clock, not 400" % ahead)
if not re.match(r"^[0-9]+-[0-9]+$", data["stateVersion"]):
    bad.append("stateVersion %r is not <reset number>-<change number>" % data["stateVersion"])
print("; ".join(bad))
sys.exit(1 if bad else 0)
PY
); then
    pass "$label: each of the eight fields equals its seam on the same stack"
  else
    fail "$label: $out"
  fi
}

# Row 1: just restored.
if bash "$stack" restore --name "$stack_name" > "$scratch/restore.out" 2>&1 && wait_status 120; then
  pass "status: the stack is restored and answers"
else
  fail "status: the restore did not leave an answering stack: $(tail -n 3 "$scratch/restore.out")"
  exit 1
fi
read_row "status (restored)" restored

# Row 2: every field moved off its default.
class_lines=$(awk 'BEGIN { printf "Set text = \"\"" } { gsub(/"/, "\"\""); printf " _ \"%s\" _ $Char(10)", $0 } END { print "" }' <<'CLS'
Class OcuDocket.Test.Api.ZzStatusArea Extends OcuDocket.Api.Area
{
Parameter Prefix = "zz-status";
Parameter Step = "0";
XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/ping" Method="GET" Call="Ping"/>
</Routes>
}
ClassMethod Ping() As %Status
{
    Quit ..Reply({})
}
}
CLS
)
moved=$(session <<LINES
Do ##class(OcuDocket.Store.State).Moved()
Set ^OcuDocket.Config("demo") = 1, ^OcuDocket.Config("freshAfter") = 5, ^OcuDocket.Config("freshCap") = 30
Set ^OcuDocket.Clock("testOffset") = 34560000
Do ##class(OcuDocket.Store.State).Counted(##class(OcuDocket.Core.Clock).Now())
Do ##class(OcuDocket.Store.State).StopChanges()
$class_lines
Write !,"RES area ",\$SYSTEM.Status.IsOK(##class(OcuDocket.Test.Core.ClassFixture).Create("$area", text))
LINES
)
if printf '%s\n' "$moved" | grep -qx 'RES area 1'; then pass "status (moved): a change counted, the demo flag on with a press counted, changes stopped, the clock 400 days ahead and the area $area made"; else fail "status (moved): the state was not moved: $moved"; exit 1; fi
read_row "status (moved)" moved

# Row 3: the status call stands alone. The stack is restored, the test area is removed, a plug-in file that breaks its contract is
# written into the instance and the dataset's manifest copy is moved aside; the status call is unchanged and another area fails.
session > /dev/null <<LINES
Do ##class(OcuDocket.Test.Core.ClassFixture).Remove("$area")
Kill ^OcuDocket.Clock("testOffset")
LINES
if bash "$stack" restore --name "$stack_name" > "$scratch/restore3.out" 2>&1 && wait_status 120; then
  pass "status (alone): the stack is restored again and answers"
else
  fail "status (alone): the restore did not leave an answering stack: $(tail -n 3 "$scratch/restore3.out")"
  exit 1
fi
alone=$(session <<'LINES'
Set file = $SYSTEM.Util.ManagerDirectory() _ "python/ocudocket/warnings/zz_status_broken.py"
Set stream = ##class(%Stream.FileCharacter).%New()
Do stream.LinkToFile(file)
Do stream.Write("STEP = ""0""" _ $Char(10) _ "KIND = ""zz-status-broken""" _ $Char(10))
Write !,"RES plugin ",$SYSTEM.Status.IsOK(stream.%Save())
Set manifest = ##class(OcuDocket.Product.Dataset).Folder(##class(OcuDocket.Core.Config).Dataset()) _ "manifest.json"
Write !,"RES aside ",##class(%File).Rename(manifest, manifest _ ".aside")
Write !,"RES gone ",1-##class(%File).Exists(manifest)
LINES
)
if printf '%s\n' "$alone" | grep -qx 'RES plugin 1' && printf '%s\n' "$alone" | grep -qx 'RES aside 1' && printf '%s\n' "$alone" | grep -qx 'RES gone 1'; then
  pass "status (alone): a broken plug-in file is written and the manifest copy is moved aside"
else
  fail "status (alone): the instance was not prepared: $alone"
  exit 1
fi
read_row "status (alone)" alone
made=$(session <<LINES
$class_lines
Write !,"RES area ",\$SYSTEM.Status.IsOK(##class(OcuDocket.Test.Core.ClassFixture).Create("$area", text))
LINES
)
if printf '%s\n' "$made" | grep -qx 'RES area 1'; then
  code=$(curl -s -m 20 -o "$scratch/ping.json" -w '%{http_code}' -u sam:ocudocket "$url/v1/zz-status/ping" 2>/dev/null)
  if [ "$code" = 500 ] && python3 -I -c '
import json, sys
body = json.load(open(sys.argv[1]))
ok = isinstance(body, dict) and sorted(body) == ["code", "message"] and body["code"] == "internal" and isinstance(body["message"], str) and body["message"] != ""
sys.exit(0 if ok else 1)
' "$scratch/ping.json"; then
    pass "status (alone): another area answers 500 with exactly {code, message}"
  else
    fail "status (alone): another area answered $code with $(head -c 300 "$scratch/ping.json")"
  fi
else
  fail "status (alone): the test area was not made: $made"
fi

echo "status_fails=$fails"
[ "$fails" -eq 0 ]
