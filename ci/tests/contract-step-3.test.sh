#!/usr/bin/env bash
# Tier 1, hermetic: what contract/log.json, decisions.json and codes.json say for build step 3 (Story 22.2). Copies contract/,
# ci/contract.py and the five source files that name ocuChasedTime into a temporary folder and pins
#   (a) the optional record: LogEntry.record and SettledDecision.record are LogRecord, PressAnswer has no record, and a record
#       with a pack list validates on a log entry and on a settled decision;
#   (b) the pack list's shape: groups ship and wait both required, the seven headings, the eight fields of a line, a money figure
#       with a two-place decimal string, an integer count, a date with format date, and each of the Pack* and LogRecord schemas
#       declared once, in log.json, each part of the list and of a group a $ref to its schema, and every Pack schema with
#       additionalProperties false; synthetic values through the validator (a float revenue, a count as text, a date that is not a
#       date, a group missing, a line in no group) are each refused with their own FAIL line;
#   (c) the examples: with-pack-list (a log entry whose record holds the list) validates, and shipments-on-the-way holds a date
#       cell, the one fixed text cell and a chasedAt instant;
#   (d) the description of invalid-minimum-days;
#   (e) outside tests, ocuChasedTime is named in src/ only by ChasedTimeAttribute.cls and the one statement of Flow/Lists.cls, and
#       in python/ only by ocudocket_io/tables.py, the short today kind's chase plan and the chase overdue shipments job's plan: after
#       the install only the executor writes it, through a plan (AD-11).
# Then one mutant per area, on a temporary copy, goes red with the named pin. Needs bash and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-step-3.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

cat > "$tmp/pins.py" <<'PY'
import copy
import json
import os
import re
import subprocess
import sys

folder = sys.argv[1]
scan_root = os.environ.get("SCAN_ROOT") or folder
problems = []
CONTRACT = os.path.join(folder, "ci", "contract.py")
JSON = "application/json"


def pin(name, condition):
    if not condition:
        problems.append(name)


def load(name):
    with open(os.path.join(folder, "contract", name), encoding="utf-8") as handle:
        return json.load(handle)


def get(node, *path):
    for step in path:
        try:
            node = node[step]
        except (KeyError, IndexError, TypeError):
            return None
    return node


files = {name + ".json": load(name + ".json") for name in ("log", "decisions", "common")}
codes = load("codes.json")
schemas = {name: get(doc, "components", "schemas") or {} for name, doc in files.items()}
scratch = os.path.join(folder, "answers")
os.makedirs(scratch, exist_ok=True)
count = [0]


def run(*args):
    result = subprocess.run([sys.executable, "-I", CONTRACT] + list(args) + [folder], capture_output=True, text=True)
    if result.returncode not in (0, 1):
        raise RuntimeError("ci/contract.py failed to run: " + result.stderr.strip())
    return result.returncode, [line for line in result.stdout.splitlines() if line.startswith("FAIL ")]


def write(value):
    count[0] += 1
    path = os.path.join(scratch, "value-%d.json" % count[0])
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(value, handle)
    return path


def answer(file, op_id, value):
    return run("validate", file, op_id, "200", write(value))


def schema_value(file, schema, value):
    return run("validate-schema", file, schema, write(value))


def refused(result, *parts):
    """True only when the validator refused with a FAIL line holding every part, so that a crash or a refusal for another reason
    is not read as this refusal."""
    code, lines = result
    return code == 1 and any(all(part in line for part in parts) for line in lines)


def holds(result):
    return result[0] == 0


def example(file, path, method, name):
    examples = get(files[file], "paths", path, method, "responses", "200", "content", JSON, "examples") or {}
    return copy.deepcopy(get(examples, name, "value"))


# (a) the optional record.
pin("LogEntry.record is a LogRecord", get(schemas["log.json"], "LogEntry", "properties", "record") == {"$ref": "#/components/schemas/LogRecord"})
pin("SettledDecision.record is a LogRecord", get(schemas["decisions.json"], "SettledDecision", "properties", "record") == {"$ref": "log.json#/components/schemas/LogRecord"})
pin("record is optional on LogEntry and SettledDecision", "record" not in (get(schemas["log.json"], "LogEntry", "required") or []) and "record" not in (get(schemas["decisions.json"], "SettledDecision", "required") or []))
pin("PressAnswer has no record", "record" not in (get(schemas["decisions.json"], "PressAnswer", "properties") or {"record": 1}) and get(schemas["decisions.json"], "PressAnswer", "additionalProperties") is False)

# (b) the pack list's shape.
pack_names = ("LogRecord", "PackList", "PackColumns", "PackGroups", "PackGroup", "PackLine", "PackMoney", "PackCount", "PackDate")
for name in pack_names:
    pin("%s is declared once, in log.json" % name, [n for n, found in schemas.items() if name in found] == ["log.json"])
line_fields = ["group", "store", "basket", "quantity", "requestedShipDate", "units", "revenue", "revenuePerUnit"]
pin("LogRecord holds packList and any other plain data", get(schemas["log.json"], "LogRecord", "properties", "packList") == {"$ref": "#/components/schemas/PackList"} and get(schemas["log.json"], "LogRecord", "additionalProperties") is True)
pin("a pack list requires its columns, groups and lines", get(schemas["log.json"], "PackList", "required") == ["columns", "groups", "lines"])
pin("the groups ship and wait are both required", get(schemas["log.json"], "PackGroups", "required") == ["ship", "wait"] and sorted(get(schemas["log.json"], "PackGroups", "properties") or {}) == ["ship", "wait"])
pin("a group has a name, a count and a revenue", get(schemas["log.json"], "PackGroup", "required") == ["name", "count", "revenue"])
pin("the seven headings are required", get(schemas["log.json"], "PackColumns", "required") == line_fields[1:])
pin("a line has the eight fields", get(schemas["log.json"], "PackLine", "required") == line_fields and sorted(get(schemas["log.json"], "PackLine", "properties") or {}) == sorted(line_fields))
pin("a line's group is ship or wait", get(schemas["log.json"], "PackLine", "properties", "group", "enum") == ["ship", "wait"])
pin("the money figure's value is a two-place decimal string", get(schemas["log.json"], "PackMoney", "properties", "value") == {"type": "string", "pattern": "^[0-9]+\\.[0-9]{2}$"})
pin("PackCount value is an integer", get(schemas["log.json"], "PackCount", "properties", "value") == {"type": "integer"})
pin("the date figure's value has format date", get(schemas["log.json"], "PackDate", "properties", "value") == {"type": "string", "format": "date"})
pin("a line's money is PackMoney, its counts PackCount and its date PackDate", all(get(schemas["log.json"], "PackLine", "properties", field, "$ref") == "#/components/schemas/" + kind for field, kind in (("quantity", "PackCount"), ("units", "PackCount"), ("revenue", "PackMoney"), ("revenuePerUnit", "PackMoney"), ("requestedShipDate", "PackDate"))))
pin("a pack list's parts are PackColumns, PackGroups and PackLine, and a group's count and revenue PackCount and PackMoney", get(schemas["log.json"], "PackList", "properties", "columns", "$ref") == "#/components/schemas/PackColumns" and get(schemas["log.json"], "PackList", "properties", "groups", "$ref") == "#/components/schemas/PackGroups" and get(schemas["log.json"], "PackList", "properties", "lines") == {"type": "array", "items": {"$ref": "#/components/schemas/PackLine"}} and get(schemas["log.json"], "PackGroup", "properties", "count", "$ref") == "#/components/schemas/PackCount" and get(schemas["log.json"], "PackGroup", "properties", "revenue", "$ref") == "#/components/schemas/PackMoney")
pin("every Pack schema refuses a key it does not name", all(get(schemas["log.json"], name, "additionalProperties") is False for name in pack_names[1:]))

log = example("log.json", "/v1/log", "get", "with-pack-list")
pin("the with-pack-list example exists and validates", isinstance(log, dict) and holds(answer("log.json", "listLogEntries", log)))
newest = example("log.json", "/v1/log", "get", "newest-first")
pin("the newest-first example still validates and holds no record", isinstance(newest, dict) and holds(answer("log.json", "listLogEntries", newest)) and all("record" not in entry for entry in newest["data"]))
if isinstance(log, dict):
    pack = log["data"][0]["record"]["packList"]
    pin("the example's groups count their lines", [pack["groups"][g]["count"]["value"] for g in ("ship", "wait")] == [sum(1 for l in pack["lines"] if l["group"] == g) for g in ("ship", "wait")])

    def with_pack(change):
        value = copy.deepcopy(log)
        change(value["data"][0]["record"]["packList"])
        return value

    pin("a float revenue is refused", refused(answer("log.json", "listLogEntries", with_pack(lambda p: p["lines"][0].update(revenue=18.0))), "$.data[0].record.packList.lines[0].revenue", "expected object"))
    pin("a count as text is refused", refused(answer("log.json", "listLogEntries", with_pack(lambda p: p["groups"]["ship"]["count"].update(value="2"))), "packList.groups.ship.count.value", "expected integer"))
    pin("a money value with one decimal is refused", refused(answer("log.json", "listLogEntries", with_pack(lambda p: p["lines"][0]["revenue"].update(value="18.5"))), "packList.lines[0].revenue.value", "pattern"))
    pin("a date that is not a date is refused", refused(answer("log.json", "listLogEntries", with_pack(lambda p: p["lines"][0]["requestedShipDate"].update(value="2026-02-30"))), "packList.lines[0].requestedShipDate.value", "format"))
    pin("a pack list without its wait group is refused", refused(answer("log.json", "listLogEntries", with_pack(lambda p: p["groups"].pop("wait"))), "packList.groups.wait", "required"))
    pin("a line in no group is refused", refused(answer("log.json", "listLogEntries", with_pack(lambda p: p["lines"][0].update(group="hold"))), "packList.lines[0].group", "enum"))
    pin("a line with a field missing is refused", refused(answer("log.json", "listLogEntries", with_pack(lambda p: p["lines"][1].pop("units"))), "packList.lines[1].units", "required"))
    pin("a record with other plain data still validates", holds(answer("log.json", "listLogEntries", dict(log, data=[dict(log["data"][0], record={"removed": ["L-1"], "n": 3, "nested": {"a": [1, None]}})]))))

settled = example("decisions.json", "/v1/decisions/{uid}", "get", "settled")
if isinstance(settled, dict) and isinstance(log, dict):
    pin("a settled decision carries a record with a pack list", holds(answer("decisions.json", "getDecision", dict(settled, data=dict(settled["data"], record=log["data"][0]["record"])))))
    broken = copy.deepcopy(log["data"][0]["record"])
    broken["packList"]["lines"][0]["group"] = "hold"
    pin("a settled decision's record is checked like a log entry's", refused(answer("decisions.json", "getDecision", dict(settled, data=dict(settled["data"], record=broken))), "FAIL $.data: oneOf:", "enum \"hold\""))
else:
    pin("the settled getDecision example exists", False)
applied = example("decisions.json", "/v1/decisions/{uid}/approve", "post", "applied")
if isinstance(applied, dict) and isinstance(log, dict):
    pin("a press answer cannot carry a record", refused(answer("decisions.json", "approveDecision", dict(applied, data=dict(applied["data"], record=log["data"][0]["record"]))), "$.data.record", "additionalProperties"))
else:
    pin("the applied approveDecision example exists", False)

# (c) the shipments on the way.
rows = example("decisions.json", "/v1/decisions/{uid}/rows", "get", "shipments-on-the-way")
pin("getDecisionRows has the shipments-on-the-way example and it validates", isinstance(rows, dict) and holds(answer("decisions.json", "getDecisionRows", rows)))
if isinstance(rows, dict):
    cells = [cell for row in rows["data"]["rows"] if row["kind"] == "row" for cell in row["cells"]]
    pin("shipments-on-the-way holds a date cell", any(re.fullmatch(r"\d{4}-\d{2}-\d{2}", c["value"]) and c["text"] != c["value"] for c in cells))
    pin("shipments-on-the-way holds the fixed overdue text cell", any(c == {"text": "At least as long as the longest delivery on record", "value": "At least as long as the longest delivery on record"} for c in cells))
    pin("shipments-on-the-way holds a chasedAt instant", any(re.fullmatch(r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z", row.get("chasedAt", "")) for row in rows["data"]["rows"]))
    pin("shipments-on-the-way starts with the total row, one cell for each column", rows["data"]["rows"][0]["kind"] == "total" and all(len(r["cells"]) == len(rows["data"]["columns"]) for r in rows["data"]["rows"]))
    pin("no cell of shipments-on-the-way holds a clock time", not any(re.search(r"\d{1,2}:\d{2}", c["text"]) for r in rows["data"]["rows"] for c in r["cells"]))
description = get(files["decisions.json"], "components", "schemas", "Row", "description") or ""
pin("the Row description names the date cell, the fixed text cell and chasedAt", "date cell" in description and "\"At least as long as the longest delivery on record\"" in description and "chasedAt" in description)

# (d) the invalid-minimum-days description.
listed = {entry.get("const"): entry for entry in codes.get("oneOf", [])}
pin("invalid-minimum-days also covers a minimum days other than 21, 14, 7 and 0", get(listed, "invalid-minimum-days", "description") == "A minimum days that is not a whole number of 0 or more, or, for the minimum days setting, one other than 21, 14, 7 and 0.")
pin("invalid-minimum-days is 400", get(listed, "invalid-minimum-days", "x-http-status") == 400)

# (e) who names ocuChasedTime.
ALLOWED = {"src/OcuDocket/Ops/ChasedTimeAttribute.cls", "src/OcuDocket/Flow/Lists.cls", "python/ocudocket_io/tables.py", "python/ocudocket/kinds/short_today.py", "python/ocudocket/jobs/chase_overdue_shipments.py"}
found = set()
for top in ("src", "python"):
    for folder_path, dirs, names in os.walk(os.path.join(scan_root, top)):
        dirs[:] = [d for d in dirs if d not in ("__pycache__", "Test", "tests")]
        for name in names:
            if name.endswith((".cls", ".py")):
                path = os.path.join(folder_path, name)
                with open(path, encoding="utf-8") as handle:
                    if "ocuChasedTime" in handle.read():
                        found.add(os.path.relpath(path, scan_root).replace(os.sep, "/"))
pin("outside tests only ChasedTimeAttribute.cls, Lists.cls, tables.py, short_today.py and chase_overdue_shipments.py name ocuChasedTime: " + ", ".join(sorted(found - ALLOWED)), found <= ALLOWED)
pin("those five do name it", found == ALLOWED)
lists_text = open(os.path.join(scan_root, "src/OcuDocket/Flow/Lists.cls"), encoding="utf-8").read()
pin("Lists.cls names it once, in the SupplyShipment statement", len(re.findall(r"ocuChasedTime FROM SC_Data\.SupplyShipment\"", lists_text)) == 1 and lists_text.count("ocuChasedTime") == 1)

for problem in problems:
    print("pin: " + problem)
sys.exit(1 if problems else 0)
PY

base=$tmp/base
mkdir -p "$base/contract" "$base/ci" "$base/src/OcuDocket/Ops" "$base/src/OcuDocket/Flow" "$base/python/ocudocket_io" "$base/python/ocudocket/kinds" "$base/python/ocudocket/jobs"
cp "$root"/contract/*.json "$base/contract/"
cp "$root/ci/contract.py" "$base/ci/"
cp "$root/src/OcuDocket/Ops/ChasedTimeAttribute.cls" "$base/src/OcuDocket/Ops/"
cp "$root/src/OcuDocket/Flow/Lists.cls" "$base/src/OcuDocket/Flow/"
cp "$root/python/ocudocket_io/tables.py" "$base/python/ocudocket_io/"
cp "$root/python/ocudocket/kinds/short_today.py" "$base/python/ocudocket/kinds/"
cp "$root/python/ocudocket/jobs/chase_overdue_shipments.py" "$base/python/ocudocket/jobs/"

# edit <file> <old> <new>: replaces the one occurrence of old in the file; fails loudly when old is not there exactly once.
edit() {
  python3 - "$1" "$2" "$3" <<'PY'
import sys
path, old, new = sys.argv[1:4]
text = open(path, encoding="utf-8").read()
if text.count(old) != 1:
    sys.exit("edit: %r occurs %d times in %s" % (old, text.count(old), path))
open(path, "w", encoding="utf-8", newline="").write(text.replace(old, new))
PY
}

# jedit <file> <python statements>: loads the JSON file as d, runs the statements and writes it back.
jedit() {
  python3 - "$1" "$2" <<'PY'
import json
import sys
path, code = sys.argv[1:3]
with open(path, encoding="utf-8") as handle:
    d = json.load(handle)
exec(code)
with open(path, "w", encoding="utf-8", newline="\n") as handle:
    json.dump(d, handle, indent=2)
PY
}

out=$(SCAN_ROOT="$root" python3 -I "$tmp/pins.py" "$base" 2>&1)
rc=$?
if [ "$rc" -eq 0 ]; then pass "the repository's step 3 contract holds every pin"; else fail "the repository breaks a pin: $out"; fi

n=0
# mutant <name> <expected pin text> <edit command run in the copy>: the pins must fail with that text.
mutant() {
  local name=$1 expect=$2 dir
  shift 2
  n=$((n + 1))
  dir=$tmp/mutant-$n
  cp -R "$base" "$dir"
  if ! (cd "$dir" && eval "$@") > "$tmp/edit.out" 2>&1; then
    fail "$name: the edit itself failed: $(cat "$tmp/edit.out")"
    return
  fi
  out=$(python3 -I "$tmp/pins.py" "$dir" 2>&1)
  rc=$?
  if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF "pin: $expect"; then pass "$name: '$expect'"; else fail "$name: rc $rc, wanted 'pin: $expect': $out"; fi
}

mutant "PackCount.value is a string" "PackCount value is an integer" "jedit contract/log.json 'd[\"components\"][\"schemas\"][\"PackCount\"][\"properties\"][\"value\"] = {\"type\": \"string\"}'"
mutant "PackMoney.value has no pattern" "the money figure's value is a two-place decimal string" "jedit contract/log.json 'del d[\"components\"][\"schemas\"][\"PackMoney\"][\"properties\"][\"value\"][\"pattern\"]'"
mutant "PackDate.value has no date format" "the date figure's value has format date" "jedit contract/log.json 'del d[\"components\"][\"schemas\"][\"PackDate\"][\"properties\"][\"value\"][\"format\"]'"
mutant "the wait group is not required" "the groups ship and wait are both required" "jedit contract/log.json 'd[\"components\"][\"schemas\"][\"PackGroups\"][\"required\"] = [\"ship\"]'"
mutant "a line loses its units" "a line has the eight fields" "jedit contract/log.json 'd[\"components\"][\"schemas\"][\"PackLine\"][\"required\"].remove(\"units\")'"
mutant "a line may be in any group" "a line in no group is refused" "jedit contract/log.json 'del d[\"components\"][\"schemas\"][\"PackLine\"][\"properties\"][\"group\"][\"enum\"]'"
mutant "PackList.columns is any object" "a pack list's parts are PackColumns, PackGroups and PackLine, and a group's count and revenue PackCount and PackMoney" "jedit contract/log.json 'd[\"components\"][\"schemas\"][\"PackList\"][\"properties\"][\"columns\"] = {\"type\": \"object\"}'"
mutant "PackGroup.revenue is any object" "a pack list's parts are PackColumns, PackGroups and PackLine, and a group's count and revenue PackCount and PackMoney" "jedit contract/log.json 'd[\"components\"][\"schemas\"][\"PackGroup\"][\"properties\"][\"revenue\"] = {\"type\": \"object\"}'"
mutant "PackLine takes any key" "every Pack schema refuses a key it does not name" "jedit contract/log.json 'del d[\"components\"][\"schemas\"][\"PackLine\"][\"additionalProperties\"]'"
mutant "LogEntry loses its record" "LogEntry.record is a LogRecord" "jedit contract/log.json 'del d[\"components\"][\"schemas\"][\"LogEntry\"][\"properties\"][\"record\"]'"
mutant "LogEntry requires its record" "record is optional on LogEntry and SettledDecision" "jedit contract/log.json 'd[\"components\"][\"schemas\"][\"LogEntry\"][\"required\"].append(\"record\")'"
mutant "SettledDecision loses its record" "SettledDecision.record is a LogRecord" "jedit contract/decisions.json 'del d[\"components\"][\"schemas\"][\"SettledDecision\"][\"properties\"][\"record\"]'"
mutant "PressAnswer gets a record" "PressAnswer has no record" "jedit contract/decisions.json 'd[\"components\"][\"schemas\"][\"PressAnswer\"][\"properties\"][\"record\"] = {\"\$ref\": \"log.json#/components/schemas/LogRecord\"}'"
mutant "PackList is declared again in decisions.json" "PackList is declared once, in log.json" "jedit contract/decisions.json 'd[\"components\"][\"schemas\"][\"PackList\"] = {\"type\": \"object\"}'"
mutant "the date cell is dropped from shipments-on-the-way" "shipments-on-the-way holds a date cell" "jedit contract/decisions.json 'ex = d[\"paths\"][\"/v1/decisions/{uid}/rows\"][\"get\"][\"responses\"][\"200\"][\"content\"][\"application/json\"][\"examples\"][\"shipments-on-the-way\"][\"value\"][\"data\"][\"rows\"]; ex[1][\"cells\"][2] = {\"text\": \"soon\", \"value\": \"soon\"}; ex[3][\"cells\"][2] = {\"text\": \"soon\", \"value\": \"soon\"}'"
mutant "the fixed overdue text changes" "shipments-on-the-way holds the fixed overdue text cell" "edit contract/decisions.json '\"text\": \"At least as long as the longest delivery on record\"' '\"text\": \"very late\"'"
mutant "chasedAt is dropped from shipments-on-the-way" "shipments-on-the-way holds a chasedAt instant" "edit contract/decisions.json '\"chasedAt\": \"2026-12-10T15:20:00Z\"' '\"note\": \"chased\"'"
mutant "the old invalid-minimum-days description is back" "invalid-minimum-days also covers a minimum days other than 21, 14, 7 and 0" "edit contract/codes.json 'A minimum days that is not a whole number of 0 or more, or, for the minimum days setting, one other than 21, 14, 7 and 0.' 'A minimum days that is not a whole number of 0 or more.'"
mutant "another source file names ocuChasedTime" "outside tests only ChasedTimeAttribute.cls, Lists.cls, tables.py, short_today.py and chase_overdue_shipments.py name ocuChasedTime: src/OcuDocket/Flow/Other.cls" "printf '%s\n' '// ocuChasedTime' > src/OcuDocket/Flow/Other.cls"
mutant "tables.py stops naming ocuChasedTime" "those five do name it" "python3 -c 'import sys; p = sys.argv[1]; t = open(p, encoding=\"utf-8\").read(); open(p, \"w\", encoding=\"utf-8\").write(t.replace(\"ocuChasedTime\", \"ocuChased\"))' python/ocudocket_io/tables.py"

[ "$fails" -eq 0 ]
