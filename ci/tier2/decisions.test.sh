#!/usr/bin/env bash
# Tier 2: the decision list, one decision, the strip and the decision log over HTTP, on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL
# and OCD_TIER_ROOT from ci/tier.sh). It plants no plug-in, so it reads no rows (the install tier's --decisions case does). A stack
# that was not installed with step 1 is first brought to the state of a step 1 install in one session
# (OcuDocket.Test.Product.CandidateKpiFixture.LoadHeads: steps 0, 1 and 2a on, the minimum days held at 14, the declarations run,
# the recorded storm warning listed), the install's record and whether the reconciler ran having been saved in a global of its own,
# and put back on exit with the minimum days (CandidateKpiFixture.ReleaseMinimum). The
# three test catalogs are compiled with no issue KPI, and OcuDocket.Test.Api.ListsCase.Seed writes four test decisions (open, open
# and due today, failed, not listed), one with a space and an e acute in its subject, one open job, a live and a recorded warning,
# and records the test kinds as the only features. Then:
#   1. with no credentials the list, a decision and the strip answer 401 with an empty body;
#   2. signed in as sam, the list answers 200 and validates against listDecisions: three open decisions counted, the groups and
#      their order, the failed decision listed and not counted, the unlisted one absent. The first read is printed
#      (decisions_first_seconds=);
#   3. one decision answers 200 and validates against getDecision, and so does the decision whose uid holds a space and an e acute
#      when it is asked for percent-encoded (DW-242); a uid with an encoded slash is asked for and the answer's status is printed,
#      not judged (encoded_slash_status=: the web server of the instance answers it before the call reaches OcuDocket);
#   4. an unknown uid, the rows of a failed decision and a hostile uid (a quote, a semicolon and a percent sign) on the decision,
#      decision rows and job rows routes answer 404 with the code not-found, and the list asked for with that text as a query value
#      answers what it answers without it (U-109);
#   5. the strip answers 200 and validates against getStrip: the job, then the live warning before the recorded one. The first read
#      is printed (strip_first_seconds=);
#   6. five more reads of each of the list and the strip each take 1.0 second or less (their times are printed);
#   7. the state version and a digest of the records of the head objects, the log entries and the press records are the same after
#      every read;
#   8. the four commands of the README (docs/readme/35-decisions.md), word for word with the port replaced, each answer their
#      contract shape (the one decision may answer not-found);
#   9. once the open decision's detail is written as text that is not JSON (OcuDocket.Test.Api.ListedDetailTest.Spoil, read back), the
#      list answers 200 and validates against listDecisions, without that decision and with the three others, counting two, and
#      the decision itself answers 404 not-found (DW-443). The clean-up's Unseed removes the record.
# The script prints decisions_fails=<n> and exits non-zero when n > 0. The scratch folder under ${TMPDIR:-/tmp} is left for the
# caller.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-decisions.XXXXXX") || exit 1
readme="$root/docs/readme/35-decisions.md"
fixture=OcuDocket.Test.Product.CandidateKpiFixture
cases=OcuDocket.Test.Api.ListsCase
spoiler=OcuDocket.Test.Api.ListedDetailTest

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# session: the lines on stdin in an SC session of the stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$stack_name" SC | LC_ALL=C tr -d '\r' | LC_ALL=C grep '^RES '; }

# Whether this run changed the stack, so that the exit puts it back.
changed=0
cleanup() {
  local rc=$?
  if [ "$changed" = 1 ]; then
    session > /dev/null <<LINES
Do ##class($cases).Unseed()
Do ##class($fixture).UnloadCatalogs()
Do ##class($fixture).ReleaseMinimum()
If \$Get(^OcuDocketTierDecisions) { Kill ^OcuDocket.Config Merge ^OcuDocket.Config = ^OcuDocketTierDecisions("config") }
If \$Get(^OcuDocketTierDecisions("reconciler")) { Set sc = ##class(OcuDocket.Product.Production).StartItem(\$Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName")) }
Kill ^OcuDocketTierDecisions
LINES
  fi
  exit "$rc"
}
trap cleanup EXIT

# 0: the stack at the state of a step 1 install with step 2a on, the test catalogs and the records.
changed=1
loaded=$(session <<LINES | sed -n 's/^RES loaded //p'
Kill ^OcuDocketTierDecisions
Merge ^OcuDocketTierDecisions("config") = ^OcuDocket.Config
Set ^OcuDocketTierDecisions = 1
Set item = \$Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName")
Set ^OcuDocketTierDecisions("reconciler") = ##class(OcuDocket.Product.Production).IsItemRunning(item)
Set sc = 1
If ^OcuDocketTierDecisions("reconciler") Set sc = ##class(OcuDocket.Product.Production).StopItem(item)
If sc Set sc = ##class($fixture).LoadHeads()
If sc Set sc = ##class($fixture).LoadCatalogs()
If sc Set ^OcuDocket.Config("asOf") = "2026-12-11"
If sc { Try { Do ##class($cases).Seed() } Catch e { Set sc = e.AsStatus() } }
Write !,"RES loaded ",\$Select(sc: "ok", 1: \$System.Status.GetErrorText(sc))
LINES
)
if [ "$loaded" = ok ]; then pass "decisions: the stack is at step 2a with the test catalogs and the test records"; else
  fail "decisions: the stack was not prepared: $loaded"
  echo "decisions_fails=$fails"
  exit 1
fi

# fingerprint <file>: a text that changes with anything a read could change, as the test class works it, ASCII only.
fingerprint() {
  session <<LINES | sed -n 's/^RES print //p' > "$1"
Write !,"RES print ",##class(OcuDocket.Test.Flow.ShapeTest).Ascii(##class(OcuDocket.Test.Api.DecisionsAreaTest).Fingerprint())
LINES
}
version_of() { python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["stateVersion"])' "$1"; }

fingerprint "$scratch/print-before.txt"
curl -s -m 20 -o "$scratch/status-before.json" -u sam:ocudocket "$url/v1/status" 2> /dev/null
[ -s "$scratch/print-before.txt" ] && pass "decisions: the fingerprint of the records was taken" || fail "decisions: no fingerprint of the records"

# 1: no credentials.
for path in /v1/decisions /v1/decisions/zz-test-decision__zz-test_open /v1/strip; do
  code=$(curl -s -m 20 -o "$scratch/bare.out" -w '%{http_code}' "$url$path" 2> /dev/null)
  if [ "$code" = 401 ] && [ ! -s "$scratch/bare.out" ]; then pass "decisions: $path with no credentials answers a bare 401"; else fail "decisions: $path with no credentials answered $code with $(head -c 120 "$scratch/bare.out")"; fi
done

# get <path> <file>: the answer with HTTP Basic; prints the status, the content type and the seconds, as code|type|seconds.
get() { curl -s -m 30 -o "$2" -w '%{http_code}|%{content_type}|%{time_total}' -u sam:ocudocket "$url$1" 2> /dev/null; }

# validate <operation> <status> <file> [contract file]: ci/contract.py's verdict.
validate() { python3 -I "$root/ci/contract.py" validate "contract/${4:-decisions}.json" "$1" "$2" "$3" "$root" 2>&1; }

# 2: the list.
answer=$(get /v1/decisions "$scratch/list.json")
echo "decisions_first_seconds=${answer##*|}"
code=${answer%%|*}
if [ "$code" = 200 ]; then pass "decisions: GET /v1/decisions answers 200"; else fail "decisions: GET /v1/decisions answered $code with $(head -c 200 "$scratch/list.json")"; fi
case "$answer" in *application/json*) pass "decisions: the answer is JSON" ;; *) fail "decisions: the answer's content type is not JSON: $answer" ;; esac
if out=$(validate listDecisions 200 "$scratch/list.json"); then pass "decisions: the list validates against listDecisions"; else fail "decisions: the list does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi
python3 -I - "$scratch/list.json" > "$scratch/list.check" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1]))["data"]
kind = "zz-test-decision__"
groups = [(group["id"], [row["uid"] for row in group["decisions"]]) for group in data["groups"]]
want = [("today", [kind + "zz-test_today"]), ("this-week", [kind + "zz-te st \u00e9", kind + "zz-test_open"]), ("later", [kind + "zz-test_failed"])]
print("PASS the groups and their order" if groups == want else "FAIL the groups are %r, and %r were expected" % (groups, want))
print("PASS the count is the three open decisions" if (data["count"]["text"], data["count"]["value"]) == ("3 decisions", "3") else "FAIL the count is %r" % (data["count"],))
print("PASS noneLeft is null" if data["noneLeft"] is None else "FAIL noneLeft is %r" % (data["noneLeft"],))
failed = [row for group in data["groups"] for row in group["decisions"] if row["state"] == "failed"]
print("PASS the failed decision is listed and marked" if [row["uid"] for row in failed] == [kind + "zz-test_failed"] else "FAIL the failed rows are %r" % (failed,))
print("PASS the unlisted decision is absent" if "unlisted" not in json.dumps(data) else "FAIL the unlisted decision is on the list")
PY
while IFS= read -r line; do case "$line" in PASS*) pass "decisions: ${line#PASS }" ;; *) fail "decisions: ${line#FAIL }" ;; esac; done < "$scratch/list.check"

# 3: one decision, and the decision whose uid holds a space and an e acute.
code=$(get /v1/decisions/zz-test-decision__zz-test_open "$scratch/one.json")
code=${code%%|*}
if [ "$code" = 200 ]; then pass "decisions: GET one decision answers 200"; else fail "decisions: GET one decision answered $code with $(head -c 200 "$scratch/one.json")"; fi
if out=$(validate getDecision 200 "$scratch/one.json"); then pass "decisions: the decision validates against getDecision"; else fail "decisions: the decision does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi
odd=/v1/decisions/zz-test-decision__zz-te%20st%20%C3%A9
code=$(get "$odd" "$scratch/odd.json")
code=${code%%|*}
if [ "$code" = 200 ] && out=$(validate getDecision 200 "$scratch/odd.json"); then pass "decisions: the uid with a space and an e acute is reached percent-encoded and validates (DW-242)"; else fail "decisions: the odd uid answered $code with $(head -c 200 "$scratch/odd.json") $out"; fi
if python3 -I -c '
import json, sys
path = json.load(open(sys.argv[1]))["data"]["rows"]["path"]
sys.exit(0 if path == "/ocudocket/api/v1/decisions/zz-test-decision__zz-te%20st%20%C3%A9/rows" else 1)
' "$scratch/odd.json"; then pass "decisions: its rows path is UTF-8 percent-encoded"; else fail "decisions: its rows path is not the encoded uid: $(head -c 300 "$scratch/odd.json")"; fi
echo "encoded_slash_status=$(curl -s -m 20 -o /dev/null -w '%{http_code}' -u sam:ocudocket "$url/v1/decisions/zz-test-decision__zz%2Fte" 2> /dev/null)"

# 4: what is not found, and the hostile uid.
hostile="zz-test-decision__a%27b%3Bc%25d"
for path in /v1/decisions/zz-test-decision__nobody /v1/decisions/zz-test-decision__zz-test_failed/rows "/v1/decisions/$hostile" "/v1/decisions/$hostile/rows" "/v1/strip/$hostile/rows"; do
  code=$(get "$path" "$scratch/nf.json")
  code=${code%%|*}
  body=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1])).get("code", ""))' "$scratch/nf.json" 2> /dev/null)
  if [ "$code" = 404 ] && [ "$body" = not-found ]; then pass "decisions: $path answers 404 not-found"; else fail "decisions: $path answered $code with $(head -c 160 "$scratch/nf.json")"; fi
done
curl -s -m 30 -o "$scratch/query.json" -u sam:ocudocket "$url/v1/decisions?uid=$hostile" 2> /dev/null
if cmp -s "$scratch/query.json" "$scratch/list.json"; then pass "decisions: the list asked for with the hostile text as a query value is the list"; else fail "decisions: the list with a query value differs: $(head -c 200 "$scratch/query.json")"; fi

# 5: the strip.
answer=$(get /v1/strip "$scratch/strip.json")
echo "strip_first_seconds=${answer##*|}"
code=${answer%%|*}
if [ "$code" = 200 ]; then pass "decisions: GET /v1/strip answers 200"; else fail "decisions: GET /v1/strip answered $code with $(head -c 200 "$scratch/strip.json")"; fi
if out=$(validate getStrip 200 "$scratch/strip.json" strip); then pass "decisions: the strip validates against getStrip"; else fail "decisions: the strip does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi
if python3 -I - "$scratch/strip.json" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1]))["data"]
jobs = [job["uid"] for job in data["jobs"]]
warnings = [(warning["uid"], warning["source"]) for warning in data["warnings"]]
assert jobs == ["zz-test-job__zz-test_open"], jobs
assert warnings == [("zz-test-warning__zz-test_live", "weather-source"), ("zz-test-warning__zz-test_recorded", "recorded-sample")], warnings
assert data["jobs"][0]["confirm"] is True and data["jobs"][0]["rows"]["hideLabel"], data["jobs"][0]
PY
then pass "decisions: the strip holds the open job, then the live warning before the recorded one"; else fail "decisions: the strip is not as seeded: $(head -c 300 "$scratch/strip.json")"; fi

# 6: the budget, five reads of each after the first.
for area in decisions strip; do
  slow=0
  times=""
  for n in 1 2 3 4 5; do
    answer=$(get "/v1/$area" "$scratch/budget.json")
    seconds=${answer##*|}
    times="$times $seconds"
    [ "${answer%%|*}" = 200 ] || slow=1
    awk -v s="$seconds" 'BEGIN { exit !(s > 1.0) }' && slow=1
  done
  echo "${area}_read_seconds=$times"
  if [ "$slow" = 0 ]; then pass "decisions: five reads of /v1/$area each take 1.0 second or less"; else fail "decisions: a read of /v1/$area took more than 1.0 second:$times"; fi
done

# 7: nothing changed.
fingerprint "$scratch/print-after.txt"
curl -s -m 20 -o "$scratch/status-after.json" -u sam:ocudocket "$url/v1/status" 2> /dev/null
if [ -n "$(version_of "$scratch/status-before.json")" ] && [ "$(version_of "$scratch/status-before.json")" = "$(version_of "$scratch/status-after.json")" ] && [ -n "$(version_of "$scratch/list.json")" ] && [ "$(version_of "$scratch/list.json")" = "$(version_of "$scratch/strip.json")" ]; then pass "decisions: the state version is the same after every read"; else fail "decisions: the state version moved: $(version_of "$scratch/status-before.json") then $(version_of "$scratch/status-after.json")"; fi
if cmp -s "$scratch/print-before.txt" "$scratch/print-after.txt"; then pass "decisions: the records, the log entries and the press records are the same after every read"; else fail "decisions: the fingerprint of the records changed"; fi

# 8: the README's four commands.
port=${url#http://}
port=${port%%/*}
port=${port##*:}
for name in api-decisions api-decision api-strip api-log; do
  text=$(awk -v want="$name" '
    state == 0 && $0 == "<!-- ci-run: " want " -->" { state = 1; next }
    state == 1 && $0 ~ /^[ \t]*$/ { next }
    state == 1 && $0 == "```sh" { state = 2; next }
    state == 1 { exit 1 }
    state == 2 && $0 == "```" { found = 1; exit 0 }
    state == 2 { print }
    END { if (!found) exit 1 }
  ' "$readme") || text=""
  case "$text" in *localhost:52773*) ;; *) fail "decisions: the README block $name is missing or names no localhost:52773 address"; continue ;; esac
  text=${text//localhost:52773/localhost:$port}
  if ! (cd "$root" && bash -e -c "$text") > "$scratch/readme-$name.json" 2> /dev/null; then fail "decisions: the README command $name failed"; continue; fi
  case "$name" in
    api-decisions) out=$(validate listDecisions 200 "$scratch/readme-$name.json") ;;
    api-strip) out=$(validate getStrip 200 "$scratch/readme-$name.json" strip) ;;
    api-log) out=$(validate listLogEntries 200 "$scratch/readme-$name.json" log) ;;
    api-decision)
      if python3 -I -c 'import json, sys; sys.exit(0 if json.load(open(sys.argv[1])).get("code") == "not-found" else 1)' "$scratch/readme-$name.json"; then out=""; else out=$(validate getDecision 200 "$scratch/readme-$name.json"); fi
      ;;
  esac
  rc=$?
  if [ "$rc" = 0 ]; then pass "decisions: the README command $name answers its contract shape"; else fail "decisions: the README command $name does not: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ') $(head -c 160 "$scratch/readme-$name.json")"; fi
done

# 9: a listed decision whose detail is not JSON is left out of the list, and is not found (DW-443).
spoiled=zz-test-decision__zz-test_open
spoil=$(session <<LINES | sed -n 's/^RES spoil //p'
Set sc = ##class($spoiler).Spoil("$spoiled")
Write !,"RES spoil ",\$Select(sc: "ok", 1: \$System.Status.GetErrorText(sc))
LINES
)
if [ "$spoil" = ok ]; then pass "decisions: the open decision's detail is written as text that is not JSON and read back"; else fail "decisions: the detail could not be spoiled: $spoil"; fi
code=$(get /v1/decisions "$scratch/spoiled-list.json")
code=${code%%|*}
if [ "$code" = 200 ]; then pass "decisions: GET /v1/decisions answers 200 with a decision whose detail is not JSON"; else fail "decisions: GET /v1/decisions answered $code with $(head -c 200 "$scratch/spoiled-list.json")"; fi
if out=$(validate listDecisions 200 "$scratch/spoiled-list.json"); then pass "decisions: that list validates against listDecisions"; else fail "decisions: that list does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ')"; fi
if python3 -I - "$scratch/spoiled-list.json" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1]))["data"]
kind = "zz-test-decision__"
uids = sorted(row["uid"] for group in data["groups"] for row in group["decisions"])
want = sorted([kind + "zz-test_today", kind + "zz-te st \u00e9", kind + "zz-test_failed"])
assert uids == want, uids
assert (data["count"]["text"], data["count"]["value"]) == ("2 decisions", "2"), data["count"]
PY
then pass "decisions: the list holds the other three decisions and not the one whose detail is not JSON, and counts two"; else fail "decisions: the list is not the seeded one without the spoiled decision: $(head -c 300 "$scratch/spoiled-list.json")"; fi
code=$(get "/v1/decisions/$spoiled" "$scratch/spoiled-one.json")
code=${code%%|*}
body=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1])).get("code", ""))' "$scratch/spoiled-one.json" 2> /dev/null)
if [ "$code" = 404 ] && [ "$body" = not-found ]; then pass "decisions: the decision whose detail is not JSON answers 404 not-found"; else fail "decisions: that decision answered $code with $(head -c 160 "$scratch/spoiled-one.json")"; fi

echo "decisions_fails=$fails"
[ "$fails" = 0 ]
