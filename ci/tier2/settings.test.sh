#!/usr/bin/env bash
# Tier 2: the settings area and the change of the minimum days (Story 16.2) over HTTP, as sam with the header X-OcuDocket-Channel:
# screen, on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from ci/tier.sh). On an install without steps 1 and 2a
# (the tier's stack is a step 0 install) it saves the install's record (^OcuDocket.Config) in ^OcuDocketTierSettings, switches steps
# 0, 1 and 2a on and runs the declarations, so that the recompute of a change has what it needs, and waits until the recorded storm
# warning is listed (OcuDocket.Test.Product.CandidateKpiFixture.LoadHeads), after the restore of step 0 and again after the restore
# of step 6, then puts the minimum days back to the install's value, also when LoadHeads failed (LoadHeads holds them at 14;
# ReleaseMinimum, which also builds the shippable-stock cube again at them); at the end it puts the record back. In order:
#   0. The stack is restored first (AD-22), whatever ran on it before, so that the recorded storm warning is as the install left it;
#      after the step preparation the instance is brought to rest (MinimumDaysTest.Quiet: the weather item stopped, the state
#      version still), so that the version checks below count only the presses.
#   1. GET /v1/settings answers 200 and validates against listSettings: the five settings in the PRD's order with their values, their
#      lines on what they affect and changeable (only the minimum days), and the four choices of the minimum days, whose saves and
#      shelf life equal the figures of expected/<dataset>/<as-of>/step-2a-engine.json (read here in Python; the saves within one,
#      under the Rounded figures rule);
#   2. PUT /v1/settings/minimum-days from 21 to 14 answers 200 and validates against changeMinimumDays: applied, the effect, the
#      shippable stock among the figures that moved (stock.shippable.14.units of step-1-engine.json), the sentence of the log entry,
#      a log entry; then GET /v1/log has that entry newest (title, choice, effect, done, the channel screen), GET /v1/kpis holds
#      OcuShippableUnits at the 14-day figure with the line "Minimum days: 14", and GET /v1/status carries the answer's state
#      version;
#   3. the same press again, resting on 21, answers 409 not-open;
#   4. a body that is not exactly two numbers, equal values, a value the engine cannot take, and a whole number other than 21, 14, 7
#      and 0 (a new value of 10, 30 or 1, and an old value of 10) answer 400 (invalid-request and invalid-minimum-days), each
#      validated against the error schema. The number spellings that an HTTP body can carry: a new value as a string, "", null or
#      007 is not read (invalid-request); a number too large to read (1E400), one past the last date (99999999999999999999), 1e1
#      and 10.0 (each a 10 under another spelling) and 0.5 are refused for the minimum days; 14.0 against a stored 14 is equal
#      values. Every invalid-minimum-days answer states the catalog's sentence of common.error.invalid-minimum-days. No bad press
#      moves the state version or adds a log entry (the newest entry is the one of step 2), the KPI still reads the 14-day figure
#      with the line Minimum days: 14, and the list still marks 14 as current;
#   4b. the accepted values over HTTP, ending at 14 again: 14 to 7 (a new value written 7.0), 7 to 0 (written -0) and 0 (written
#      0.0) to 14, each 200 applied and validated; after each GET /v1/settings lists exactly one current choice, the new value,
#      whose text is the line's value, validated, the KPI line reads Minimum days: <value> and the status call carries the
#      answer's state version; back at 14 the KPI reads the 14-day figure again;
#   5. with changes stopped (through a session), a press answers 409 changes-stopped;
#   6. ci/stack.sh restore and the status call answering again: GET /v1/settings holds the install values again (21 days and the
#      other four as in step 1) and the KPI reads the 21-day figure.
# Every answer is validated against the contract. A trap restores the stack when it was left changed, and otherwise puts the
# install's record back. It prints settings_seconds= (the list), minimum_days_press_seconds= (the press, which must answer within the
# 50 second press deadline) and settings_fails=<n>, and exits non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-settings.XXXXXX") || exit 1
deadline=50
need_restore=0
stepped=0

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# wait_status <seconds>: succeeds once the status call answers 200 within the time.
wait_status() {
  local t0=$SECONDS code
  while :; do
    code=$(curl -s -m 20 -o "$scratch/wait.json" -w '%{http_code}' -u sam:ocudocket "$url/v1/status" 2> /dev/null)
    [ "$code" = 200 ] && return 0
    [ $((SECONDS - t0)) -ge "$1" ] && return 1
    sleep 1
  done
}

# 0: the script starts from a restore (AD-22), whatever ran on the stack before it: an earlier test can leave the recorded storm
# warning failed, withdrawn or settled, which LoadHeads refuses.
if bash "$stack" restore --name "$stack_name" > "$scratch/restore-first.out" 2>&1 && wait_status 120; then
  pass "settings: the stack is restored before the first call"
else
  echo "FAIL settings: the first restore did not leave an answering stack: $(tail -n 3 "$scratch/restore-first.out")"
  echo "settings_fails=1"
  exit 1
fi

# session: the lines on stdin in an SC session of the stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r' | grep '^RES '; }

# The install's step list, as <$Data>|<value>, and whether it has steps 1 and 2a on already.
original=$(session <<'LINES' | sed -n 's/^RES steps //p'
Write !,"RES steps ",$Data(^OcuDocket.Config("steps")),"|",$Get(^OcuDocket.Config("steps"))
LINES
)
has_both=0
case " ${original#*|} " in *" 1 "*) case " ${original#*|} " in *" 2a "*) has_both=1 ;; esac ;; esac

# steps_on: on an install without steps 1 and 2a, saves the install's record (once per restore), switches steps 0, 1 and 2a on, runs
# the declarations and waits until the recorded storm warning is listed (LoadHeads); prints ok or the error. It runs in a subshell
# ($(...)), so the caller sets stepped.
steps_on() {
  if [ "$has_both" = 1 ]; then
    echo ok
    return 0
  fi
  session <<'LINES' | sed -n 's/^RES ready //p'
If '$Data(^OcuDocketTierSettings("config")) Merge ^OcuDocketTierSettings("config") = ^OcuDocket.Config
Set sc = ##class(OcuDocket.Test.Product.CandidateKpiFixture).LoadHeads()
Do ##class(OcuDocket.Test.Product.CandidateKpiFixture).ReleaseMinimum()
Write !,"RES ready ",$Select(sc: "ok", 1: $SYSTEM.Status.GetErrorText(sc))
LINES
}

cleanup() {
  local rc=$?
  if [ "$need_restore" = 1 ]; then
    bash "$stack" restore --name "$stack_name" > /dev/null 2>&1
  elif [ "$stepped" = 1 ]; then
    session > /dev/null <<'LINES'
If $Data(^OcuDocketTierSettings("config")) Kill ^OcuDocket.Config  Merge ^OcuDocket.Config = ^OcuDocketTierSettings("config")
Kill ^OcuDocketTierSettings
LINES
  fi
  exit "$rc"
}
trap cleanup EXIT

[ "$has_both" = 1 ] || stepped=1
ready=$(steps_on)
if [ "$ready" = ok ]; then pass "settings: steps 1 and 2a are on and the loaded declarations are applied"; else
  fail "settings: the steps were not switched on: $ready"
  echo "settings_fails=$fails"
  exit 1
fi

# The instance at rest before the version checks of steps 2 to 4 (MinimumDaysTest.Quiet): the restore restarted it, and a weather
# item that runs makes its first attempt at once, whose feed command moves the state version. Quiet stops the item, sends one
# recompute behind any queued feed and waits until the version stands still. A restore (step 6, or the trap's) starts it again.
quiet=$(session <<'LINES' | sed -n 's/^RES quiet //p'
Set sc = ##class(OcuDocket.Test.Flow.MinimumDaysTest).Quiet(.ran)
Write !,"RES quiet ",$Select(sc: "ok "_ran, 1: $SYSTEM.Status.GetErrorText(sc))
LINES
)
[ "$quiet" = "ok 1" ] && need_restore=1
case "$quiet" in
  "ok 0" | "ok 1") pass "settings: the instance is at rest before the change (no weather item running, the state version still)" ;;
  *)
    fail "settings: the instance did not come to rest: $quiet"
    echo "settings_fails=$fails"
    exit 1
    ;;
esac

# validate <contract file> <operation> <status> <file>: ci/contract.py's verdict.
validate() { python3 -I "$root/ci/contract.py" validate "contract/$1.json" "$2" "$3" "$4" "$root" 2>&1; }

# get <path> <file>: GET as sam on the screen channel; prints <http status>|<seconds>.
get() { curl -s -m 60 -o "$2" -w '%{http_code}|%{time_total}' -u sam:ocudocket -H 'X-OcuDocket-Channel: screen' "$url$1" 2> /dev/null; }

# put <body> <file>: PUT of the body to the minimum days as sam on the screen channel; prints <http status>|<seconds>.
put() { curl -s -m 70 -o "$2" -w '%{http_code}|%{time_total}' -u sam:ocudocket -X PUT -H 'Content-Type: application/json' -H 'X-OcuDocket-Channel: screen' -d "$1" "$url/v1/settings/minimum-days" 2> /dev/null; }

# field <file> <python expression over d, the parsed answer>: the value of the expression, or ? when it cannot be worked.
field() { python3 -I -c 'import json, sys; d = json.load(open(sys.argv[1])); print(eval(sys.argv[2]))' "$1" "$2" 2> /dev/null || echo "?"; }



# check_list <file>: the findings of the list in the file, one per line, none when it is right: the five settings of the install,
# with 21 days current.
check_list() {
  python3 -I - "$1" "$root" <<'PY'
import json
import os
import sys

root = sys.argv[2]
sys.path.insert(0, os.path.join(root, "python"))
from ocudocket.engine import figures_2a


def say(text):
    print(text)


try:
    body = json.load(open(sys.argv[1]))
    data = body["data"]
except (OSError, ValueError, KeyError, TypeError):
    say("the list is unreadable")
    sys.exit(0)
ids = [row["id"] for row in data]
want_ids = ["minimum-days", "humidity-threshold", "shortest-humid-period", "storm-look-ahead", "large-amount"]
if ids != want_ids:
    say("the settings are %s, not %s" % (ids, want_ids))
    sys.exit(0)
words = {
    "minimum-days": ("Minimum days", "21 days", "Shippable stock, the pack-first list, and every decision that depends on the minimum days"),
    "humidity-threshold": ("Humidity threshold", "90% relative humidity", "The hours that count as humid"),
    "shortest-humid-period": ("Shortest humid period", "12 hours in a row", "How long a humid period must last"),
    "storm-look-ahead": ("How far ahead a storm warning looks", "48 hours", "How soon a humid period must start to raise a storm warning"),
    "large-amount": ("Large amount", "$10,000.00", "The amounts that ask first"),
}
for row in data:
    name, value, affects = words[row["id"]]
    if (row["name"], row["value"], row["affects"]) != (name, value, affects):
        say("%s reads %r, %r, %r" % (row["id"], row["name"], row["value"], row["affects"]))
    if row["changeable"] is not (row["id"] == "minimum-days"):
        say("%s has changeable %r" % (row["id"], row["changeable"]))
    if ("choices" in row) != (row["id"] == "minimum-days"):
        say("%s has choices %r" % (row["id"], "choices" in row))
choices = data[0].get("choices", [])
if [choice["days"] for choice in choices] != [21, 14, 7, 0]:
    say("the choices are %s" % [choice["days"] for choice in choices])
    sys.exit(0)
if [choice["current"] for choice in choices] != [True, False, False, False]:
    say("the current flags are %s" % [choice["current"] for choice in choices])
if [choice["text"] for choice in choices] != ["21 days", "14 days", "7 days", "0 days (pack until expiry)"]:
    say("the texts are %s" % [choice["text"] for choice in choices])
path = os.path.join(root, "expected", body["dataset"], body["asOf"], "step-2a-engine.json")
try:
    figures = json.load(open(path))["figures"]
except (OSError, ValueError, KeyError, TypeError):
    say("no reference file at expected/%s/%s/step-2a-engine.json" % (body["dataset"], body["asOf"]))
    sys.exit(0)
if choices[0]["saves"] != "Nothing":
    say("21 days saves %r" % choices[0]["saves"])
for choice in choices[1:]:
    days = choice["days"]
    units, money = choice["saves"].split(" units, $")
    for part, got in (("units", int(units.replace(",", ""))), ("value", float(money.replace(",", "")))):
        name = "supply.saves.%d.%s" % (days, part)
        if figures_2a.ROUNDED.fullmatch(name) is None:
            say("%s is not a rounded name" % name)
        elif abs(float(figures[name]) - got) > 1:
            say("%s is %s and the file says %s" % (name, got, figures[name]))
    name = "supply.shelf-life-left.%d" % days
    if name in figures:
        want = "None" if figures[name] == 0 else "%d days" % figures[name]
        if choice["shelfLifeLeft"] != want:
            say("the shelf life left at %d days is %r, the file says %r" % (days, choice["shelfLifeLeft"], want))
PY
}

# units_at <days>: the engine's shippable units at 21 or 14 days for the as-of date and dataset of the first list, from expected/.
units_at() {
  python3 -I -c '
import json, os, sys
body = json.load(open(sys.argv[1]))
path = os.path.join(sys.argv[2], "expected", body["dataset"], body["asOf"], "step-1-engine.json")
print(json.load(open(path))["figures"]["stock.shippable.%s.units" % sys.argv[3]])
' "$scratch/list.json" "$root" "$1" 2> /dev/null || echo "?"
}

# money_text <digits>: the digits with thousands separators.
money_text() { python3 -I -c 'import sys; print("{:,}".format(int(sys.argv[1])))' "$1" 2> /dev/null || echo "?"; }

# kpi_units: the figure of OcuShippableUnits as <text>|<value>|<line> from the KPI list.
kpi_units() {
  get /v1/kpis "$scratch/kpis.json" > /dev/null
  python3 -I -c '
import json, sys
tile = [kpi for kpi in json.load(open(sys.argv[1]))["data"] if kpi["id"] == "OcuShippableUnits"][0]
print("%s|%s|%s" % (tile["figure"]["text"], tile["figure"]["value"], tile["setting"]))
' "$scratch/kpis.json" 2> /dev/null || echo "?"
}

minimum=$(session <<'LINES' | sed -n 's/^RES minimum //p'
Do ##class(OcuDocket.Core.Context).ReadSettings(.settings)
Write !,"RES minimum ",settings.%Get("minimum-days")
LINES
)
if [ "$minimum" = 21 ]; then pass "settings: the install's minimum days are 21"; else
  fail "settings: the install's minimum days are '$minimum', not 21"
  echo "settings_fails=$fails"
  exit 1
fi

# 1: the list.
answer=$(get /v1/settings "$scratch/list.json")
code=${answer%%|*}
echo "settings_seconds=${answer##*|}"
if [ "$code" = 200 ]; then pass "settings: GET /v1/settings as sam answers 200"; else fail "settings: GET /v1/settings answered $code with $(head -c 300 "$scratch/list.json")"; fi
if out=$(validate settings listSettings 200 "$scratch/list.json"); then pass "settings: the list validates against listSettings"; else fail "settings: the list does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi
findings=$(check_list "$scratch/list.json") || findings="the list checker did not finish: $findings"
if [ -z "$findings" ]; then
  pass "settings: the five settings, their lines, changeable and the four choices equal the matrix and the reference file"
else
  while IFS= read -r line; do fail "settings: $line"; done <<< "$findings"
fi
units21=$(units_at 21)
units14=$(units_at 14)
if [ "$(kpi_units)" = "$(money_text "$units21")|$units21|Minimum days: 21" ]; then pass "settings: the KPI reads $units21 at 21 days"; else fail "settings: the KPI before the change reads $(kpi_units), not $units21"; fi

# 2: 21 to 14.
need_restore=1
answer=$(put '{"oldValue":21,"newValue":14}' "$scratch/to14.json")
code=${answer%%|*}
seconds=${answer##*|}
echo "minimum_days_press_seconds=$seconds"
if [ "$code" = 200 ] && [ "$(field "$scratch/to14.json" 'd["data"]["outcome"]')" = applied ]; then pass "settings: the change from 21 to 14 answers 200 applied"; else fail "settings: the change answered $code with $(head -c 400 "$scratch/to14.json")"; fi
if python3 -I -c 'import sys; sys.exit(0 if float(sys.argv[1]) <= float(sys.argv[2]) else 1)' "$seconds" "$deadline"; then pass "settings: the press answered within the ${deadline} second press deadline"; else fail "settings: the press took $seconds seconds"; fi
if out=$(validate settings changeMinimumDays 200 "$scratch/to14.json"); then pass "settings: the answer validates against changeMinimumDays"; else fail "settings: the answer does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi
sentence=$(python3 -I -c '
import sys
a = sys.argv[1]
arrow = chr(8594)
print("Minimum days: 21 %s 14. Shippable stock: %s units %s %s units." % (arrow, a, arrow, sys.argv[2]))
' "$(money_text "$units21")" "$(money_text "$units14")" 2> /dev/null || echo "?")
got=$(python3 -I - "$scratch/to14.json" "$units14" "$sentence" <<'PY' 2> /dev/null || echo "unreadable"
import json
import sys

data = json.load(open(sys.argv[1]))["data"]
problems = []
want_effect = [{"name": "Minimum days", "before": {"text": "21 days", "value": "21"}, "after": {"text": "14 days", "value": "14"}}]
if data["effect"] != want_effect:
    problems.append("effect %r" % (data["effect"],))
moved = [one for one in data["moved"] if one["id"] == "OcuShippableUnits"]
text = "{:,}".format(int(sys.argv[2]))
if len(moved) != 1 or moved[0]["figure"] != {"text": text, "value": sys.argv[2]}:
    problems.append("moved %r" % (data["moved"],))
if data["sentence"] != sys.argv[3]:
    problems.append("sentence %r" % (data["sentence"],))
if not data["logEntry"]:
    problems.append("no log entry")
if data["remaining"] != "":
    problems.append("remaining %r" % (data["remaining"],))
print("; ".join(problems))
PY
)
if [ -z "$got" ]; then pass "settings: the effect, the moved figure, the sentence and the log entry are the matrix's"; else fail "settings: the answer differs: $got"; fi
version=$(field "$scratch/to14.json" 'd["data"]["stateVersion"]')
entry=$(field "$scratch/to14.json" 'd["data"]["logEntry"]')

get /v1/log "$scratch/log.json" > /dev/null
logged=$(python3 -I - "$scratch/log.json" "$entry" "$sentence" <<'PY' 2> /dev/null || echo "unreadable"
import json
import sys

newest = json.load(open(sys.argv[1]))["data"][0]
problems = []
if newest["id"] != sys.argv[2]:
    problems.append("newest is %r, not %r" % (newest["id"], sys.argv[2]))
if (newest["title"], newest["choice"], newest["effect"], newest["result"]) != ("Minimum days", "Change to 14 days", sys.argv[3], "done"):
    problems.append("entry %r" % ((newest["title"], newest["choice"], newest["effect"], newest["result"]),))
if "screen" not in newest["byLine"].lower():
    problems.append("by line %r" % newest["byLine"])
print("; ".join(problems))
PY
)
if [ -z "$logged" ]; then pass "settings: the newest log entry reads Minimum days, Change to 14 days and the sentence, done, on the channel screen"; else fail "settings: the log entry differs: $logged"; fi
if out=$(validate log listLogEntries 200 "$scratch/log.json"); then pass "settings: the log validates against listLogEntries"; else fail "settings: the log does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi
if [ "$(kpi_units)" = "$(money_text "$units14")|$units14|Minimum days: 14" ]; then pass "settings: the KPI reads $units14 with the line Minimum days: 14"; else fail "settings: the KPI after the change reads $(kpi_units)"; fi
get /v1/status "$scratch/status.json" > /dev/null
if [ "$(field "$scratch/status.json" 'd["stateVersion"]')" = "$version" ]; then pass "settings: the status call carries the answer's state version ($version)"; else fail "settings: the status call carries $(field "$scratch/status.json" 'd["stateVersion"]'), the answer $version"; fi
get /v1/settings "$scratch/list14.json" > /dev/null
if [ "$(field "$scratch/list14.json" 'd["data"][0]["value"] + "|" + str([c["current"] for c in d["data"][0]["choices"]])')" = "14 days|[False, True, False, False]" ]; then pass "settings: the list now reads 14 days and marks 14 as current"; else fail "settings: the list after the change reads $(field "$scratch/list14.json" 'd["data"][0]["value"]')"; fi
if out=$(validate settings listSettings 200 "$scratch/list14.json"); then pass "settings: the list after the change validates against listSettings"; else fail "settings: the list after the change does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi

# 3: the stale old value.
answer=$(put '{"oldValue":21,"newValue":7}' "$scratch/stale.json")
if [ "${answer%%|*}" = 409 ] && [ "$(field "$scratch/stale.json" 'd["code"]')" = not-open ]; then pass "settings: a press resting on 21 while the minimum days are 14 answers 409 not-open"; else fail "settings: the stale press answered ${answer%%|*} with $(head -c 300 "$scratch/stale.json")"; fi
if out=$(validate settings changeMinimumDays default "$scratch/stale.json"); then pass "settings: the refusal validates against the error schema"; else fail "settings: the refusal does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi
get /v1/status "$scratch/status2.json" > /dev/null
if [ "$(field "$scratch/status2.json" 'd["stateVersion"]')" = "$version" ]; then pass "settings: the refusal left the state version"; else fail "settings: the state version moved to $(field "$scratch/status2.json" 'd["stateVersion"]') after a refusal"; fi

# 4: the bad bodies and values.
if ! python3 -I "$root/ci/catalogs.py" dump "$root" > "$scratch/catalog.json" 2> /dev/null; then : > "$scratch/catalog.json"; fi
refusal=$(field "$scratch/catalog.json" 'd["common.error.invalid-minimum-days"]')
for case in 'x|[]|invalid-request' 'y|{"oldValue":14}|invalid-request' 'z|{"oldValue":14,"newValue":7,"extra":1}|invalid-request' 'a|{"oldValue":"14","newValue":7}|invalid-request' 'b|{"oldValue":14,"newValue":14}|invalid-request' 'c|{"oldValue":14,"newValue":-1}|invalid-minimum-days' 'd|{"oldValue":14,"newValue":7.5}|invalid-minimum-days' 'e|{"oldValue":14,"newValue":9999999}|invalid-minimum-days' 'f|{"oldValue":14,"newValue":10}|invalid-minimum-days' 'g|{"oldValue":14,"newValue":30}|invalid-minimum-days' 'h|{"oldValue":14,"newValue":1}|invalid-minimum-days' 'i|{"oldValue":10,"newValue":14}|invalid-minimum-days' 'j|{"oldValue":14,"newValue":"7"}|invalid-request' 'k|{"oldValue":14,"newValue":""}|invalid-request' 'l|{"oldValue":14,"newValue":null}|invalid-request' 'm|{"oldValue":14,"newValue":007}|invalid-request' 'n|{"oldValue":14,"newValue":99999999999999999999}|invalid-minimum-days' 'o|{"oldValue":14,"newValue":1e1}|invalid-minimum-days' 'p|{"oldValue":14,"newValue":10.0}|invalid-minimum-days' 'q|{"oldValue":14,"newValue":14.0}|invalid-request' 'r|{"oldValue":14,"newValue":0.5}|invalid-minimum-days' 's|{"oldValue":14,"newValue":1E400}|invalid-minimum-days'; do
  tag=${case%%|*}
  rest=${case#*|}
  body=${rest%|*}
  want=${rest##*|}
  answer=$(put "$body" "$scratch/bad-$tag.json")
  if [ "${answer%%|*}" = 400 ] && [ "$(field "$scratch/bad-$tag.json" 'd["code"]')" = "$want" ]; then pass "settings: $body answers 400 $want"; else fail "settings: $body answered ${answer%%|*} with $(head -c 300 "$scratch/bad-$tag.json")"; fi
  if [ "$want" = invalid-minimum-days ]; then
    if [ "$refusal" != "?" ] && [ "$(field "$scratch/bad-$tag.json" 'd["message"]')" = "$refusal" ]; then pass "settings: the 400 of $body states the catalog's sentence"; else fail "settings: the 400 of $body states $(field "$scratch/bad-$tag.json" 'd["message"]'), not the catalog's sentence"; fi
  fi
  if out=$(validate settings changeMinimumDays default "$scratch/bad-$tag.json"); then pass "settings: the 400 of $body validates against the error schema"; else fail "settings: the 400 of $body does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi
done
get /v1/status "$scratch/status3.json" > /dev/null
if [ "$(field "$scratch/status3.json" 'd["stateVersion"]')" = "$version" ]; then pass "settings: no bad press moved the state version"; else fail "settings: the state version moved to $(field "$scratch/status3.json" 'd["stateVersion"]') after bad presses"; fi
if [ "$(kpi_units)" = "$(money_text "$units14")|$units14|Minimum days: 14" ]; then pass "settings: after the bad presses the KPI still reads $units14 with the line Minimum days: 14"; else fail "settings: after the bad presses the KPI reads $(kpi_units)"; fi
get /v1/log "$scratch/log-bad.json" > /dev/null
if [ "$(field "$scratch/log-bad.json" 'd["data"][0]["id"]')" = "$entry" ]; then pass "settings: no bad press added a log entry (the newest is still the entry of the change to 14)"; else fail "settings: the newest log entry is $(field "$scratch/log-bad.json" 'd["data"][0]["id"]') after bad presses, not $entry"; fi
get /v1/settings "$scratch/list14b.json" > /dev/null
if [ "$(field "$scratch/list14b.json" 'd["data"][0]["value"] + "|" + str([c["current"] for c in d["data"][0]["choices"]])')" = "14 days|[False, True, False, False]" ]; then pass "settings: after the bad presses the list still marks 14 as current"; else fail "settings: after the bad presses the list reads $(field "$scratch/list14b.json" 'd["data"][0]["value"]')"; fi

# 4b: every value the API accepts is listed as the one current choice, over HTTP: 14 to 7, 7 to 0 and 0 to 14 (the
# class MinimumDaysTest walks 21, 7, 0 and 21 in process). The bodies spell the numbers in other ways that a JSON reader takes as the
# same numbers: 7.0, -0 and 0.0. It ends at 14, where step 5 expects the setting.
walk_to() {
  local body=$1 days=$2 tag=$3 answer got
  answer=$(put "$body" "$scratch/walk-$tag.json")
  if [ "${answer%%|*}" = 200 ] && [ "$(field "$scratch/walk-$tag.json" 'd["data"]["outcome"]')" = applied ]; then pass "settings: $body answers 200 applied"; else fail "settings: $body answered ${answer%%|*} with $(head -c 300 "$scratch/walk-$tag.json")"; fi
  if out=$(validate settings changeMinimumDays 200 "$scratch/walk-$tag.json"); then pass "settings: the answer of $body validates against changeMinimumDays"; else fail "settings: the answer of $body does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi
  get /v1/settings "$scratch/walk-list-$tag.json" > /dev/null
  got=$(field "$scratch/walk-list-$tag.json" 'str([c["days"] for c in d["data"][0]["choices"] if c["current"]]) + "|" + str(d["data"][0]["value"] == [c["text"] for c in d["data"][0]["choices"] if c["current"]][0])')
  if [ "$got" = "[$days]|True" ]; then pass "settings: after $body the list marks exactly $days as current and the value is its text"; else fail "settings: after $body the list reads $got, not [$days]|True"; fi
  if out=$(validate settings listSettings 200 "$scratch/walk-list-$tag.json"); then pass "settings: the list after $body validates against listSettings"; else fail "settings: the list after $body does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi
  got=$(kpi_units)
  if [ "${got##*|}" = "Minimum days: $days" ]; then pass "settings: after $body the KPI line reads Minimum days: $days"; else fail "settings: after $body the KPI reads $got, not the line Minimum days: $days"; fi
  get /v1/status "$scratch/walk-status-$tag.json" > /dev/null
  if [ "$(field "$scratch/walk-status-$tag.json" 'd["stateVersion"]')" = "$(field "$scratch/walk-$tag.json" 'd["data"]["stateVersion"]')" ]; then pass "settings: after $body the status call carries the answer's state version"; else fail "settings: after $body the status call carries $(field "$scratch/walk-status-$tag.json" 'd["stateVersion"]')"; fi
}
walk_to '{"oldValue":14,"newValue":7.0}' 7 w1
walk_to '{"oldValue":7,"newValue":-0}' 0 w2
walk_to '{"oldValue":0.0,"newValue":14}' 14 w3
if [ "$(kpi_units)" = "$(money_text "$units14")|$units14|Minimum days: 14" ]; then pass "settings: back at 14 the KPI reads $units14 again"; else fail "settings: back at 14 the KPI reads $(kpi_units)"; fi

# 5: changes stopped.
stopped=$(session <<'LINES' | sed -n 's/^RES stopped //p'
Do ##class(OcuDocket.Store.State).StopChanges()
Write !,"RES stopped ",##class(OcuDocket.Store.State).ChangesStopped()
LINES
)
answer=$(put '{"oldValue":14,"newValue":21}' "$scratch/stopped.json")
if [ "$stopped" = 1 ] && [ "${answer%%|*}" = 409 ] && [ "$(field "$scratch/stopped.json" 'd["code"]')" = changes-stopped ]; then pass "settings: with changes stopped a press answers 409 changes-stopped"; else fail "settings: with changes stopped ($stopped) the press answered ${answer%%|*} with $(head -c 300 "$scratch/stopped.json")"; fi
if out=$(validate settings changeMinimumDays default "$scratch/stopped.json"); then pass "settings: the 409 changes-stopped validates against the error schema"; else fail "settings: the 409 changes-stopped does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi

# 6: a reset puts every install value back; the restore also puts the install's step list back, so the steps are switched on again.
if bash "$stack" restore --name "$stack_name" > "$scratch/restore.out" 2>&1 && wait_status 120; then
  pass "settings: the stack is restored and answers"
  need_restore=0
else
  fail "settings: the restore did not leave an answering stack: $(tail -n 3 "$scratch/restore.out")"
  echo "settings_fails=$fails"
  exit 1
fi
ready=$(steps_on)
if [ "$ready" = ok ]; then pass "settings: after the restore steps 1 and 2a are on again"; else fail "settings: after the restore the steps were not switched on: $ready"; fi
get /v1/settings "$scratch/after.json" > /dev/null
if out=$(validate settings listSettings 200 "$scratch/after.json"); then pass "settings: the list after the restore validates against listSettings"; else fail "settings: the list after the restore does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi
findings=$(check_list "$scratch/after.json") || findings="the list checker did not finish: $findings"
if [ -z "$findings" ]; then pass "settings: after the restore every setting has its install value (21 days and the other four)"; else
  while IFS= read -r line; do fail "settings: after the restore: $line"; done <<< "$findings"
fi
if [ "$(kpi_units)" = "$(money_text "$units21")|$units21|Minimum days: 21" ]; then pass "settings: after the restore the KPI reads $units21"; else fail "settings: after the restore the KPI reads $(kpi_units)"; fi

echo "settings_fails=$fails"
[ "$fails" -eq 0 ]
