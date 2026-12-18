#!/usr/bin/env bash
# Tier 2: the next-expiring-lot call over HTTP, on the tier's stack (OCD_TIER_STACK, OCD_TIER_URL and OCD_TIER_ROOT from ci/tier.sh).
# Step 1 is switched on through the install's step list for the length of the script, and the list is put back as it was, also on
# a failure. Every expected value is read from the files of expected/ (the cases of their step-1-engine files); none is written here.
#   (a) the address with no credentials answers 401 with an empty body;
#   (b) the README's api-next-expiring command (docs/readme/07-four-tasks.md, with the stack's port put in) prints an answer that
#       validates against getNextExpiringLot 200, whose data equals the found case, and whose sentence is in docs/details/52-lots.md word for word;
#   (c) the call for every case of the files (the found case with no date and no days, every other case with its own) answers the
#       case, and validates; the what-if call still takes a whole number the settings refuse: minimumDays=10 answers 200, validates
#       and states minimumDays 10 (only the stored setting is narrowed to 21, 14, 7 and 0);
#   (d) a missing, an unknown and a lowercase part answer 404 unknown-part, a bad date 400 invalid-date and bad days 400
#       invalid-minimum-days, each validating against the default response;
#   (e) a product with no inventory row answers 200 with lot null;
#   (f) the task-check address with no credentials answers 401 with an empty body;
#   (g) as sam, the task check validates against getNextExpiringTaskCheck 200 and holds task 2, compared, one row whose expected
#       value is the found case's uid, with the mark matches;
#   (h) with a lot of the found case's part added through the product's data API that qualifies and expires before the found lot,
#       the task check holds that lot now, beside the found case's uid, with the mark differs; then, after ci/stack.sh restore and
#       step 1 switched on again, (g) holds again, so the restore took the added lot away.
# The action record (^OcuDocket.State("actionApplied")) is cleared before (g), so that a press an earlier test left cannot turn the
# mark into changed, and put back as it was. The added lot is removed on exit too, in case the restore failed. It prints
# lots_fails=<n> and exits non-zero when n > 0.
set -u

stack_name=${OCD_TIER_STACK:?OCD_TIER_STACK is not set: run this through ci/tier.sh}
url=${OCD_TIER_URL:?OCD_TIER_URL is not set: run this through ci/tier.sh}
root=${OCD_TIER_ROOT:?OCD_TIER_ROOT is not set: run this through ci/tier.sh}
stack="$root/ci/stack.sh"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/ocd-lots.XXXXXX") || exit 1
readme="$root/docs/readme/07-four-tasks.md"
details="$root/docs/details/52-lots.md"
call_path=/v1/lots/next-expiring
# The uid of the lot (h) adds, and the exit removes.
earlier=tier-task-earlier-lot

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

# session: the lines on stdin in an SC session of the stack, then Halt; prints the RES lines.
session() { { cat; echo Halt; } | bash "$stack" session --name "$stack_name" SC | tr -d '\r' | grep '^RES '; }

# The step list as the stack holds it now, as <$Data>|<value>.
original=$(session <<'LINES' | sed -n 's/^RES steps //p'
Write !,"RES steps ",$Data(^OcuDocket.Config("steps")),"|",$Get(^OcuDocket.Config("steps"))
LINES
)
if [ -z "$original" ]; then
  echo "FAIL lots: the stack's step list could not be read"
  echo "lots_fails=1"
  exit 1
fi

# The action record as the stack holds it now, as <$Data>|<value>.
applied=$(session <<'LINES' | sed -n 's/^RES applied //p'
Write !,"RES applied ",$Data(^OcuDocket.State("actionApplied")),"|",$Get(^OcuDocket.State("actionApplied"))
LINES
)
if [ -z "$applied" ]; then
  echo "FAIL lots: the stack's action record could not be read"
  echo "lots_fails=1"
  exit 1
fi

cleanup() {
  local rc=$?
  if [ "${original%%|*}" = 0 ]; then
    session > /dev/null <<'LINES'
Kill ^OcuDocket.Config("steps")
LINES
  else
    session > /dev/null <<LINES
Set ^OcuDocket.Config("steps") = "${original#*|}"
LINES
  fi
  if [ "${applied%%|*}" = 0 ]; then
    session > /dev/null <<'LINES'
Kill ^OcuDocket.State("actionApplied")
LINES
  else
    session > /dev/null <<LINES
Set ^OcuDocket.State("actionApplied") = "${applied#*|}"
LINES
  fi
  session > /dev/null <<LINES
Do ##class(OcuDocket.Product.DataApi).Delete("productinventories", "$earlier")
LINES
  exit "$rc"
}
trap cleanup EXIT

session > /dev/null <<'LINES'
Set ^OcuDocket.Config("steps") = "0 1"
LINES

# call <auth: basic|none> <path> <out file>: prints the HTTP status.
call() {
  if [ "$1" = basic ]; then
    curl -s -m 30 -o "$3" -w '%{http_code}' -u sam:ocudocket "$url$2" 2> /dev/null
  else
    curl -s -m 30 -o "$3" -w '%{http_code}' "$url$2" 2> /dev/null
  fi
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

# validate <status> <file> [operation]: ci/contract.py's verdict of the answer against the response of that status of getNextExpiringLot
# (or of the operation named).
validate() { python3 -I "$root/ci/contract.py" validate lots.json "${3:-getNextExpiringLot}" "$1" "$2" "$root" 2>&1; }

# The one reader of the expected files: cases lists "<case>|<part>|<as-of>|<days>" of every case (as-of and days empty for the found
# case), and compare checks an answer's data against a case, printing nothing when they are equal.
cat > "$scratch/cases.py" <<'PY'
import datetime
import importlib.util
import json
import os
import re
import sys

REASONS = (("expired", "expired", "expired"), ("too-soon", "too-soon", "tooSoon"), ("empty", "empty", "empty"))


def figure_files(folder):
    base = os.path.join(folder, "expected", "supplied")
    for day in sorted(os.listdir(base)):
        path = os.path.join(base, day, "step-1-engine.json")
        if os.path.isfile(path):
            with open(path, encoding="utf-8") as handle:
                yield json.load(handle)["figures"]


def cases(folder):
    for figures in figure_files(folder):
        for name in figures:
            named = re.fullmatch(r"next-expiring\.([a-z0-9]+(?:-[a-z0-9]+)*)\.part", name)
            if named:
                yield figures, named.group(1)


def expected_data(figures, case):
    prefix = "next-expiring.%s." % case
    lot = None
    if prefix + "uid" in figures:
        lot = {"uid": figures[prefix + "uid"], "units": figures[prefix + "units"], "expiry": figures[prefix + "expiry"]}
    data = {
        "part": figures[prefix + "part"],
        "lot": lot,
        "asOf": figures[prefix + "as-of"],
        "minimumDays": figures[prefix + "minimum-days"],
        "cutoff": figures[prefix + "cutoff"],
        "skipped": {key: figures[prefix + "skipped-" + reason] for reason, _, key in REASONS},
    }
    data["skippedLots"] = []
    for reason, name, _ in REASONS:
        stem = prefix + "skipped-" + reason
        for i in range(1, figures[stem] + 1):
            data["skippedLots"].append({"uid": figures["%s.%d.uid" % (stem, i)], "units": figures["%s.%d.units" % (stem, i)], "expiry": figures["%s.%d.expiry" % (stem, i)], "reason": name})
    return data


def canonical(data):
    """The data with its skipped lots grouped by reason (each group in the answer's order), as JSON text."""
    data = dict(data)
    data["skippedLots"] = [lot for _, name, _ in REASONS for lot in data["skippedLots"] if lot["reason"] == name]
    return json.dumps(data, sort_keys=True)


def catalog(folder):
    """The catalog entries, key -> text, read from the source by ci/catalogs.py."""
    spec = importlib.util.spec_from_file_location("ocd_catalogs", os.path.join(folder, "ci", "catalogs.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return {key: value[2] for key, value in module.collect(folder, []).items()}


def long_date(text):
    day = datetime.date.fromisoformat(text)
    return "%s, %s %d, %d" % (day.strftime("%A"), day.strftime("%B"), day.day, day.year)


def sentence_of(data, entries):
    """The sentence the figures call for: the Lots catalog's entry, its placeholders filled with figures and dates written out
    here, not by the renderer or the formatter the product uses."""
    if data["lot"] is None:
        skipped = data["skipped"]
        return entries["lots.next-expiring.none"].format(expired=format(skipped["expired"], ","), tooSoon=format(skipped["tooSoon"], ","), empty=format(skipped["empty"], ","))
    units = data["lot"]["units"]
    noun = entries["lots.next-expiring.unit" if units == 1 else "lots.next-expiring.units"]
    return entries["lots.next-expiring.found"].format(
        units="%s %s" % (format(units, ","), noun), expiry=long_date(data["lot"]["expiry"]), asOf=long_date(data["asOf"]), minimumDays=format(data["minimumDays"], ","))


def task_check(folder, path, earlier=None):
    """What is wrong with the task check's answer in the file, or nothing: task 2, compared, one row whose expected value is the
    uid of the found case and whose lot now is the found case's, marked matches, or, with earlier, that lot, marked differs."""
    wanted = [figures["next-expiring.found.uid"] for figures, name in cases(folder) if name == "found"]
    with open(path, encoding="utf-8") as handle:
        data = json.load(handle)["data"]
    rows = data.get("rows", [])
    if len(wanted) != 1:
        return "the expected files hold %d found cases" % len(wanted)
    if data.get("task") != 2 or data.get("compared") is not True or len(rows) != 1:
        return "the check is not task 2, compared, with one row: %s" % json.dumps(data)[:300]
    if rows[0].get("expected", {}).get("value") != wanted[0] or rows[0].get("now", {}).get("value") != (earlier or wanted[0]):
        return "the row's lots are not the ones wanted: %s" % json.dumps(rows[0])[:300]
    if rows[0].get("mark") != ("differs" if earlier else "matches"):
        return "the row's mark is %s" % rows[0].get("mark")
    return ""


def main(argv):
    if argv[1] == "task-check":
        problem = task_check(argv[2], argv[3], argv[4] if len(argv) > 4 else None)
        print(problem)
        return 1 if problem else 0
    if argv[1] == "cases":
        for figures, case in cases(argv[2]):
            prefix = "next-expiring.%s." % case
            if case == "found":
                print("%s|%s||" % (case, figures[prefix + "part"]))
            else:
                print("%s|%s|%s|%s" % (case, figures[prefix + "part"], figures[prefix + "as-of"], figures[prefix + "minimum-days"]))
        return 0
    folder, case, path = argv[2:5]
    wanted = [expected_data(figures, name) for figures, name in cases(folder) if name == case]
    with open(path, encoding="utf-8") as handle:
        body = json.load(handle)
    data = dict(body["data"])
    sentence = data.pop("sentence", None)
    if not isinstance(sentence, str) or not sentence:
        print("the answer has no sentence")
        return 1
    if len(wanted) != 1 or canonical(data) != canonical(wanted[0]):
        print("the answer differs from the case %s: %s" % (case, canonical(data)[:300]))
        return 1
    if sentence != sentence_of(wanted[0], catalog(folder)):
        print("the sentence of the case %s is not the one its figures give: %s" % (case, sentence))
        return 1
    if argv[5:] == ["sentence"]:
        print(sentence)
    return 0


sys.exit(main(sys.argv))
PY
cases=$(python3 -I "$scratch/cases.py" cases "$root")
found_part=$(printf '%s\n' "$cases" | sed -n 's/^found|\([^|]*\)||$/\1/p')
if [ -z "$found_part" ] || [ "$(printf '%s\n' "$cases" | grep -c .)" -lt 5 ]; then
  fail "the expected files hold no found case, or fewer than five cases"
  echo "lots_fails=$fails"
  exit 1
fi
bare=$(call none "$call_path?part=$found_part" "$scratch/bare.out")

# (a) no credentials.
if [ "$bare" = 401 ] && [ ! -s "$scratch/bare.out" ]; then pass "(a) the address with no credentials answers a bare 401"; else fail "(a) the address with no credentials answered $bare with $(head -c 120 "$scratch/bare.out")"; fi

# (b) the README's command.
text=$(block "$readme" api-next-expiring) || text=""
named=0
case "$text" in *localhost:52773*) named=1 ;; esac
port=${url#http://}
port=${port%%/*}
port=${port##*:}
text=${text//localhost:52773/localhost:$port}
if [ -z "$text" ]; then
  fail "(b) the README has no api-next-expiring block"
elif [ "$named" -ne 1 ]; then
  fail "(b) the README command names no localhost:52773 address, so it cannot be pointed at the tier's stack"
elif ! (cd "$root" && bash -e -c "$text") > "$scratch/readme.json" 2> /dev/null; then
  fail "(b) the README command failed"
else
  out=$(validate 200 "$scratch/readme.json")
  rc=$?
  sentence=$(python3 -I "$scratch/cases.py" compare "$root" found "$scratch/readme.json" sentence 2>&1)
  crc=$?
  if [ "$rc" -ne 0 ]; then
    fail "(b) the README command printed an answer that does not validate: $(printf '%s\n' "$out" | head -n 2 | tr '\n' ' ') $(head -c 120 "$scratch/readme.json")"
  elif [ "$crc" -ne 0 ]; then
    fail "(b) the README command printed an answer that is not the found case: $sentence"
  elif grep -qF -- "$sentence" "$details"; then
    pass "(b) the README command prints the found case, it validates, and its sentence is in docs/details/52-lots.md word for word"
  else
    fail "(b) the sentence '$sentence' is not in docs/details/52-lots.md"
  fi
fi

# (c) every case.
while IFS='|' read -r case part day days; do
  [ -n "$case" ] || continue
  query="?part=$part"
  if [ "$case" != found ]; then query="$query&asOf=$day&minimumDays=$days"; fi
  code=$(call basic "$call_path$query" "$scratch/case.json")
  out=$(validate 200 "$scratch/case.json")
  rc=$?
  difference=$(python3 -I "$scratch/cases.py" compare "$root" "$case" "$scratch/case.json" 2>&1)
  crc=$?
  if [ "$code" = 200 ] && [ "$rc" -eq 0 ] && [ "$crc" -eq 0 ]; then
    pass "(c) the case $case: the answer equals its figures and validates"
  else
    fail "(c) the case $case answered $code, validation $rc ($(printf '%s\n' "$out" | head -n 1)), comparison: $difference"
  fi
done <<< "$cases"

# (c) the what-if takes days that the stored setting refuses.
code=$(call basic "$call_path?part=$found_part&minimumDays=10" "$scratch/whatif.json")
out=$(validate 200 "$scratch/whatif.json")
rc=$?
stated=$(python3 -I -c 'import json, sys; print(json.load(open(sys.argv[1]))["data"]["minimumDays"])' "$scratch/whatif.json" 2> /dev/null || echo "?")
if [ "$code" = 200 ] && [ "$rc" -eq 0 ] && [ "$stated" = 10 ]; then
  pass "(c) minimumDays=10, which the settings refuse, answers 200, validates and states minimumDays 10"
else
  fail "(c) minimumDays=10 answered $code, validation $rc ($(printf '%s\n' "$out" | head -n 1)), minimumDays $stated"
fi

# (d) the errors.
unknown="${found_part%%[0-9]*}999"
lower=$(printf '%s' "$found_part" | tr '[:upper:]' '[:lower:]')
errors="unknown-part 404 
unknown-part 404 ?part=
unknown-part 404 ?part=$unknown
unknown-part 404 ?part=$lower
unknown-part 404 ?part=${found_part}%27%3BDROP%25
invalid-date 400 ?part=$found_part&asOf=2026-13-01
invalid-date 400 ?part=$found_part&asOf=20261211
invalid-minimum-days 400 ?part=$found_part&minimumDays=-1
invalid-minimum-days 400 ?part=$found_part&minimumDays=1.5
invalid-minimum-days 400 ?part=$found_part&asOf=9999-12-31&minimumDays=1"
while read -r want status query; do
  code=$(call basic "$call_path$query" "$scratch/error.json")
  out=$(validate default "$scratch/error.json")
  rc=$?
  got=$(python3 -I -c '
import json, sys
try:
    body = json.load(open(sys.argv[1]))
    print(body["code"] if sorted(body) == ["code", "message"] and body["message"] else "")
except (OSError, ValueError, KeyError, TypeError):
    print("")
' "$scratch/error.json")
  if [ "$code" = "$status" ] && [ "$got" = "$want" ] && [ "$rc" -eq 0 ]; then
    pass "(d) $call_path$query answers $status $want and validates against the default response"
  else
    fail "(d) $call_path$query answered $code with code '$got' (validation $rc): $(head -c 120 "$scratch/error.json")"
  fi
done <<< "$errors"

# (e) a product with no lot.
product=$(session <<'LINES' | sed -n 's/^RES product //p'
Set r = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 uid FROM SC_Data.Product WHERE uid NOT IN (SELECT productId FROM SC_Data.ProductInventory) ORDER BY uid")
If r.%Next() Write !,"RES product ",r.%Get("uid")
LINES
)
if [ -z "$product" ]; then
  fail "(e) the dataset has no product without an inventory row"
else
  code=$(call basic "$call_path?part=$product" "$scratch/none.json")
  out=$(validate 200 "$scratch/none.json")
  rc=$?
  empty=$(python3 -I -c '
import json, sys
data = json.load(open(sys.argv[1]))["data"]
print("yes" if data["lot"] is None and data["skipped"] == {"expired": 0, "tooSoon": 0, "empty": 0} and data["skippedLots"] == [] else "no")
' "$scratch/none.json" 2> /dev/null)
  if [ "$code" = 200 ] && [ "$rc" -eq 0 ] && [ "$empty" = yes ]; then pass "(e) $product has no lot: 200, lot null, every count 0"; else fail "(e) $product answered $code (validation $rc, empty $empty): $(head -c 160 "$scratch/none.json")"; fi
fi

# (f) the task check with no credentials.
task_path=$call_path/task-check
bare=$(call none "$task_path" "$scratch/task-bare.out")
if [ "$bare" = 401 ] && [ ! -s "$scratch/task-bare.out" ]; then pass "(f) the task-check address with no credentials answers a bare 401"; else fail "(f) the task-check address with no credentials answered $bare with $(head -c 120 "$scratch/task-bare.out")"; fi

# task_check <label> [uid]: the check of a fresh answer as sam: the found case's lot now, marked matches, or, with a uid, that lot
# now, marked differs.
task_check() {
  local code out rc problem prc held="the found case's lot, marked matches"
  [ -z "${2:-}" ] || held="the added lot beside the found case's, marked differs"
  code=$(call basic "$task_path" "$scratch/task.json")
  out=$(validate 200 "$scratch/task.json" getNextExpiringTaskCheck)
  rc=$?
  problem=$(python3 -I "$scratch/cases.py" task-check "$root" "$scratch/task.json" ${2:+"$2"} 2>&1)
  prc=$?
  if [ "$code" = 200 ] && [ "$rc" -eq 0 ] && [ "$prc" -eq 0 ]; then
    pass "$1 the task check answers 200, validates, and holds the one row: $held"
  else
    fail "$1 the task check answered $code, validation $rc ($(printf '%s\n' "$out" | head -n 1)), check: $problem"
  fi
}

# (g) the task check as sam.
session > /dev/null <<'LINES'
Kill ^OcuDocket.State("actionApplied")
LINES
task_check "(g)"

# (h) a lot of the part that qualifies and expires the day after the found case's cutoff, so before the found lot: the check
# differs. Then a restore, with step 1 on again, must take the lot away for the check to match again.
code=$(call basic "$call_path?part=$found_part" "$scratch/cutoff.json")
day=$(python3 -I -c 'import datetime, json, sys; print(datetime.date.fromisoformat(json.load(open(sys.argv[1]))["data"]["cutoff"]) + datetime.timedelta(days=1))' "$scratch/cutoff.json" 2> /dev/null)
added=""
if [ "$code" = 200 ] && [ -n "$day" ]; then
  added=$(session <<LINES | sed -n 's/^RES added //p'
Set site = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 siteLocationId AS s FROM SC_Data.ProductInventory") Do site.%Next()
Set record = {"uid":"$earlier", "siteLocationId":(site.%Get("s")), "productId":"$found_part", "quantity":5, "expirationDate":"${day}T00:00:00Z"}
Write !,"RES added ",+##class(OcuDocket.Product.DataApi).Create("productinventories", record, .reply)
LINES
)
fi
if [ "$added" = 1 ]; then
  task_check "(h) with an earlier lot added," "$earlier"
else
  fail "(h) the earlier lot could not be added (call $code, day ${day:-none}, added ${added:-no answer})"
fi
if bash "$stack" restore --name "$stack_name" > "$scratch/restore.out" 2>&1; then
  session > /dev/null <<'LINES'
Set ^OcuDocket.Config("steps") = "0 1"
LINES
  waited=$SECONDS
  until [ "$(call basic "$task_path" "$scratch/wait.json")" = 200 ] || [ $((SECONDS - waited)) -ge 120 ]; do sleep 2; done
  task_check "(h)"
else
  fail "(h) the stack could not be restored: $(tail -n 2 "$scratch/restore.out" | tr '\n' ' ')"
fi

echo "lots_fails=$fails"
[ "$fails" -eq 0 ]
