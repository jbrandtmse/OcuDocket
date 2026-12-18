#!/usr/bin/env bash
# Tier 1, hermetic: what contract/kpis.json, lots.json and humidity.json say, and that the three step 1 area classes serve exactly
# those paths. Copies contract/, ci/contract.py, the three area classes and the Calls catalog into a temporary folder and pins
#   (a) the six operations (operationId, path, GET only), the three parameters of getNextExpiringLot (part required, asOf a date,
#       minimumDays an integer), the envelope around the payload of each, and that the bundle holds the six paths;
#   (b) each area class: its Prefix, Step "1", every route written in the one form the pins read, and a UrlMap whose {Url, Method}
#       set equals the contract's paths for its prefix. Humidity routes / to its method Read and /task-check to GetTaskCheck; Kpi has the two methods List and TaskChecks and its routes call them; Lots routes / and /task-check each
#       to a method of its own;
#   (c) synthetic answers through `ci/contract.py validate`: a found lot and a none answer validate; a skipped reason spelled
#       tooSoon, units as a string, a skipped lot that carries its part and a Warning whose state, source or cause is outside its
#       list are refused, each with its own FAIL line (path and keyword), so a validator that crashes or refuses for another
#       reason fails the pin; a Warning without softGoods validates; a TaskCheck that compared nothing, with rows that have no
#       expected value or mark, validates, and a start time is a value;
#   (d) each calls.next-expiring.* entry of the Calls catalog (the path apart) names a parameter of getNextExpiringLot or a field
#       of NextExpiringLot, Lot, SkippedLot or SkippedCounts, each of those has an entry, and the path is /ocudocket/api plus the
#       contract's path;
#   (e) every example call is one curl command with HTTP Basic that names exactly its own path.
# Then one mutant per area of the files, on a temporary copy, goes red with the named pin. Needs bash and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-step-one.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

cat > "$tmp/pins.py" <<'PY'
import json
import os
import re
import subprocess
import sys

folder = sys.argv[1]
problems = []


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


def text_of(relative):
    with open(os.path.join(folder, relative), encoding="utf-8") as handle:
        return handle.read()


files = {"kpis.json": load("kpis.json"), "lots.json": load("lots.json"), "humidity.json": load("humidity.json")}

# (a) the six operations.
wanted = {
    "kpis.json": {"/v1/kpis": "listKpis", "/v1/kpis/task-checks": "listKpiTaskChecks"},
    "lots.json": {"/v1/lots/next-expiring": "getNextExpiringLot", "/v1/lots/next-expiring/task-check": "getNextExpiringTaskCheck"},
    "humidity.json": {"/v1/humidity": "getHumidity", "/v1/humidity/task-check": "getHumidityTaskCheck"},
}
for name, paths in wanted.items():
    doc = files[name]
    pin(name + " holds exactly its paths", sorted(doc.get("paths", {})) == sorted(paths))
    for path, op_id in paths.items():
        item = get(doc, "paths", path) or {}
        pin(path + " is a GET and nothing else", list(item) == ["get"])
        pin(path + " is " + op_id, get(item, "get", "operationId") == op_id)
        allof = get(item, "get", "responses", "200", "content", "application/json", "schema", "allOf") or []
        pin(path + " answers the Envelope with its data required", len(allof) == 2 and allof[0] == {"$ref": "common.json#/components/schemas/Envelope"} and get(allof[1], "required") == ["data"])
parameters = get(files["lots.json"], "paths", "/v1/lots/next-expiring", "get", "parameters") or []
described = {p.get("name"): (p.get("in"), p.get("required"), p.get("schema", {}).get("type"), p.get("schema", {}).get("format")) for p in parameters}
pin("getNextExpiringLot takes part (required string), asOf (a date) and minimumDays (an integer) in the query and nothing else",
    described == {"part": ("query", True, "string", None), "asOf": ("query", False, "string", "date"), "minimumDays": ("query", False, "integer", None)})
for name in ("kpis.json", "humidity.json"):
    for path in wanted[name]:
        pin(path + " takes no parameter", "parameters" not in (get(files[name], "paths", path, "get") or {}))

bundle_file = os.path.join(folder, "bundle.json")
made = subprocess.run([sys.executable, "-I", os.path.join(folder, "ci", "contract.py"), "bundle", bundle_file, folder], capture_output=True, text=True)
pin("the contract bundles", made.returncode == 0)
bundled = {}
if made.returncode == 0:
    with open(bundle_file, encoding="utf-8") as handle:
        bundled = json.load(handle).get("paths", {})
for name, paths in wanted.items():
    for path in paths:
        pin("the bundle holds " + path, path in bundled)

# (b) the area classes.
for cls, name, prefix in (("Kpi", "kpis.json", "kpis"), ("Lots", "lots.json", "lots/next-expiring"), ("Humidity", "humidity.json", "humidity")):
    source = text_of("src/OcuDocket/Api/%s.cls" % cls)
    pin(cls + " extends OcuDocket.Api.Area", re.search(r"^Class OcuDocket\.Api\.%s Extends OcuDocket\.Api\.Area\b" % cls, source, re.M) is not None)
    pin(cls + " has the Prefix " + prefix, re.search(r'^Parameter Prefix = "%s";' % re.escape(prefix), source, re.M) is not None)
    pin(cls + " is Step 1", re.search(r'^Parameter Step = "1";', source, re.M) is not None)
    routes = re.findall(r'<Route Url="([^"]*)" Method="([^"]*)" Call="([^"]*)"/>', source)
    pin(cls + " writes every route in the one form these pins read", len(re.findall(r"<(?:Route|Map)\b", source)) == len(routes))
    served = sorted((url, method) for url, method, _ in routes)
    from_contract = sorted(((path[len("/v1/" + prefix):] or "/"), "GET") for path in wanted[name])
    pin(cls + " serves exactly the paths of " + name, served == from_contract)
    if cls == "Lots":
        own = [call for url, _, call in routes if url == "/"]
        pin("Lots answers / with a method of its own", len(own) == 1 and own[0] != "NotBuilt" and re.search(r"^ClassMethod %s\(" % re.escape(own[0]), source, re.M) is not None)
        check = [call for url, _, call in routes if url == "/task-check"]
        pin("Lots answers /task-check with a method of its own", len(check) == 1 and check[0] != "NotBuilt" and re.search(r"^ClassMethod %s\(" % re.escape(check[0]), source, re.M) is not None)
    elif cls == "Kpi":
        pin("Kpi answers its routes with List and TaskChecks", sorted((url, call) for url, _, call in routes) == [("/", "List"), ("/task-checks", "TaskChecks")])
        pin("Kpi has the methods List and TaskChecks", all(re.search(r"^ClassMethod %s\(\)" % name, source, re.M) for name in ("List", "TaskChecks")))
    else:
        pin("Humidity answers / with Read and /task-check with GetTaskCheck", sorted((url, call) for url, _, call in routes) == [("/", "Read"), ("/task-check", "GetTaskCheck")])
        pin("Humidity has the methods Read and GetTaskCheck", all(re.search(r"^ClassMethod %s\(\)" % name, source, re.M) for name in ("Read", "GetTaskCheck")))

# (c) synthetic answers.
scratch = os.path.join(folder, "answers")
os.makedirs(scratch, exist_ok=True)
count = [0]


def answer(file, op_id, data):
    """(exit code, FAIL lines) of ci/contract.py validate on the enveloped data; any exit other than 0 or 1 raises."""
    count[0] += 1
    path = os.path.join(scratch, "answer-%d.json" % count[0])
    body = {"asOf": "2030-01-01", "asOfText": "Tuesday, January 1, 2030", "dataset": "synthetic", "stateVersion": "1-0", "data": data}
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(body, handle)
    result = subprocess.run([sys.executable, "-I", os.path.join(folder, "ci", "contract.py"), "validate", file, op_id, "200", path, folder], capture_output=True, text=True)
    if result.returncode not in (0, 1):
        raise RuntimeError("ci/contract.py validate failed to run: " + result.stderr.strip())
    return result.returncode, [line for line in result.stdout.splitlines() if line.startswith("FAIL ")]


def validates(file, op_id, data):
    return answer(file, op_id, data)[0] == 0


def refused(file, op_id, data, *parts):
    """True only when the validator refuses the data with a FAIL line holding every part (its JSON path and keyword first), so a
    crash, a contract that does not check or a refusal for another reason is not read as this refusal."""
    code, lines = answer(file, op_id, data)
    return code == 1 and any(all(part in line for part in parts) for line in lines) and all(line.startswith("FAIL $.data") for line in lines)


def figure(text):
    return {"text": text, "value": text}


skipped_lot = {"uid": "lot-b", "units": 5, "expiry": "2030-01-10", "reason": "too-soon"}
found = {"part": "PART900", "lot": {"uid": "lot-a", "units": 10, "expiry": "2030-03-15"}, "asOf": "2030-01-01", "minimumDays": 21, "cutoff": "2030-01-22",
         "skipped": {"expired": 0, "tooSoon": 1, "empty": 0}, "skippedLots": [skipped_lot], "sentence": "A sentence."}
none = dict(found, lot=None, currentSetting=14)


def lot_answer(**changes):
    return dict(found, **changes)


pin("a found answer validates", validates("lots.json", "getNextExpiringLot", found))
pin("a none answer (lot null, with currentSetting) validates", validates("lots.json", "getNextExpiringLot", none))
for reason in ("expired", "too-soon", "empty"):
    pin("the reason %s validates" % reason, validates("lots.json", "getNextExpiringLot", lot_answer(skippedLots=[dict(skipped_lot, reason=reason)])))
pin("the reason tooSoon is refused", refused("lots.json", "getNextExpiringLot", lot_answer(skippedLots=[dict(skipped_lot, reason="tooSoon")]),
                                             "FAIL $.data.skippedLots[0].reason: enum:"))
pin("units as a string are refused", refused("lots.json", "getNextExpiringLot", lot_answer(lot={"uid": "lot-a", "units": "10", "expiry": "2030-03-15"}),
                                             "FAIL $.data.lot: oneOf:", 'type expected integer, found "10"'))
pin("a skipped lot that carries its part is refused", refused("lots.json", "getNextExpiringLot", lot_answer(skippedLots=[dict(skipped_lot, part="PART900")]),
                                                              "FAIL $.data.skippedLots[0].part: additionalProperties:"))
pin("an answer with no sentence is refused", refused("lots.json", "getNextExpiringLot", {k: v for k, v in found.items() if k != "sentence"},
                                                     "FAIL $.data.sentence: required:"))

reading = {"humidity": figure("71"), "at": "2030-01-01T10:00:00Z", "source": "weather-source", "dataTime": "2030-01-01T10:00:00Z"}
warning = {"uid": "w-1", "kind": "humidity", "subject": "area", "state": "open", "issueUid": None, "listedAt": None, "title": "A title.",
           "facts": [{"name": "Level", "figure": figure("71"), "notes": []}, {"name": "Since", "at": "2030-01-01T08:00:00Z", "notes": ["A note."]}],
           "source": "recorded-sample", "dataTime": "2030-01-01T10:00:00Z", "assumption": "An assumption."}
humidity = {"live": reading, "peak": None, "stale": False, "recorded": reading, "warnings": [warning]}
pin("a humidity answer with a Warning without softGoods validates", validates("humidity.json", "getHumidity", humidity))
soft = {"sentence": "A sentence.", "units": figure("5"), "value": figure("9"), "groups": [{"name": "Group", "units": figure("5"), "value": figure("9")}]}
pin("a Warning with softGoods and a cause validates", validates("humidity.json", "getHumidity", dict(humidity, warnings=[dict(warning, softGoods=soft, cause="action")])))
pin("a Warning with a null cause validates", validates("humidity.json", "getHumidity", dict(humidity, warnings=[dict(warning, cause=None)])))
pin("a Warning with a state outside the list is refused", refused("humidity.json", "getHumidity", dict(humidity, warnings=[dict(warning, state="lost")]),
                                                                  "FAIL $.data.warnings[0].state: enum:"))
pin("a Warning with a source outside the list is refused", refused("humidity.json", "getHumidity", dict(humidity, warnings=[dict(warning, source="guess")]),
                                                                   "FAIL $.data.warnings[0].source: enum:"))
pin("a Warning with a cause outside the list is refused", refused("humidity.json", "getHumidity", dict(humidity, warnings=[dict(warning, cause="other")]),
                                                                  "FAIL $.data.warnings[0].cause: oneOf:", 'enum "other"'))
pin("a reading with a source outside the list is refused", refused("humidity.json", "getHumidity", dict(humidity, live=dict(reading, source="guess")),
                                                                   "FAIL $.data.live: oneOf:", 'enum "guess"'))
pin("a humidity answer with no reading validates", validates("humidity.json", "getHumidity", dict(humidity, live=None, recorded=None)))

compared_none = {"task": 1, "compared": False, "notCompared": "Nothing was compared.", "rows": [{"checked": "A value", "now": figure("3")}]}
compared = {"task": 1, "compared": True, "rows": [{"checked": "A value", "expected": figure("3"), "now": figure("4"), "mark": "changed"},
                                                  {"checked": "A start", "expected": "2030-01-01T08:00:00Z", "now": "2030-01-01T09:00:00Z", "mark": "differs"}]}
pin("a TaskCheck that compared nothing, with no expected value or mark, validates", validates("lots.json", "getNextExpiringTaskCheck", compared_none))
pin("a TaskCheck that compared, with a start time as a value, validates", validates("lots.json", "getNextExpiringTaskCheck", compared))
pin("a mark outside the list is refused", refused("lots.json", "getNextExpiringTaskCheck", dict(compared, rows=[dict(compared["rows"][0], mark="wrong")]),
                                                  "FAIL $.data.rows[0].mark: enum:"))
pin("a TaskCheck row with no current value is refused", refused("lots.json", "getNextExpiringTaskCheck", dict(compared_none, rows=[{"checked": "A value"}]),
                                                                "FAIL $.data.rows[0].now: required:"))
pin("a humidity task check validates", validates("humidity.json", "getHumidityTaskCheck", {"check": compared_none, "live": None, "rule": {"threshold": figure("70"), "hours": figure("2"), "lookAhead": figure("48")}}))
pin("a humidity task check with no look-ahead in its rule is refused", refused("humidity.json", "getHumidityTaskCheck", {"check": compared_none, "live": None, "rule": {"threshold": figure("70"), "hours": figure("2")}},
                                                                                "FAIL $.data.rule.lookAhead: required:"))
kpi = {"id": "kpi-1", "name": "A KPI", "figure": figure("5"), "units": "units", "definition": {"counted": "a", "against": "b", "leftOut": "c"},
       "rows": [{"name": "Row", "value": figure("5"), "counts": {"share": figure("50"), "count": figure("1"), "total": figure("2")}}], "setting": "21 days"}
pin("a KPI with rows, counts and a setting validates", validates("kpis.json", "listKpis", [kpi]))
pin("a KPI with no definition is refused", refused("kpis.json", "listKpis", [{k: v for k, v in kpi.items() if k != "definition"}], "FAIL $.data[0].definition: required:"))
pin("the KPI task checks validate", validates("kpis.json", "listKpiTaskChecks", [compared_none, compared]))

# (d) the names of the next-expiring call.
catalog = text_of("src/OcuDocket/Text/Calls.cls")
entries = dict(re.findall(r'"calls\.next-expiring\.([a-z-]+)": "([^"]*)"', catalog))
pin("the Calls catalog holds the path", "path" in entries)
parameter_names = set(described)
field_names = set()
for schema in ("NextExpiringLot", "Lot", "SkippedLot", "SkippedCounts"):
    field_names |= set(get(files["lots.json"], "components", "schemas", schema, "properties") or {})
for key, value in entries.items():
    if key != "path":
        pin("calls.next-expiring.%s names a parameter or a field" % key, value in parameter_names | field_names)
for name in sorted(parameter_names | field_names):
    pin("the Calls catalog names the parameter or field " + name, name in entries.values())
pin("calls.next-expiring.path is /ocudocket/api plus the contract's path", entries.get("path") == "/ocudocket/api/v1/lots/next-expiring" and "/v1/lots/next-expiring" in files["lots.json"]["paths"])
pin("the Calls catalog is Step 1 with the prefix calls", re.search(r'^Parameter Prefix = "calls";', catalog, re.M) is not None and re.search(r'^Parameter Step = "1";', catalog, re.M) is not None)
pin("calls.dashboard.name has text", re.search(r'"calls\.dashboard\.name": "[^"]+"', catalog) is not None)

# (e) the example calls.
for name, paths in wanted.items():
    for path in paths:
        samples = get(files[name], "paths", path, "get", "x-codeSamples") or []
        pin(path + " has one example call", len(samples) == 1)
        for sample in samples:
            source = sample.get("source", "")
            pin(path + " example is a curl command with HTTP Basic", source.startswith("curl -s -u sam:ocudocket "))
            pin(path + " example is one command", not re.search(r"[\n;|&]", source))
            pin(path + " example names its own path", re.search(re.escape("/ocudocket/api" + path) + r"(?![\w/-])", source) is not None)

for problem in problems:
    print("pin: " + problem)
sys.exit(1 if problems else 0)
PY

base=$tmp/base
mkdir -p "$base/contract" "$base/ci" "$base/src/OcuDocket/Api" "$base/src/OcuDocket/Text"
cp "$root"/contract/*.json "$base/contract/"
cp "$root/ci/contract.py" "$base/ci/"
for cls in Kpi Lots Humidity; do cp "$root/src/OcuDocket/Api/$cls.cls" "$base/src/OcuDocket/Api/"; done
cp "$root/src/OcuDocket/Text/Calls.cls" "$base/src/OcuDocket/Text/"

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

out=$(python3 -I "$tmp/pins.py" "$base" 2>&1)
rc=$?
if [ "$rc" -eq 0 ]; then pass "the repository's step 1 contract and areas hold every pin"; else fail "the repository breaks a pin: $out"; fi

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

mutant "a path is renamed in kpis.json" "the bundle holds /v1/kpis/task-checks" "edit contract/kpis.json '\"/v1/kpis/task-checks\"' '\"/v1/kpis/checks\"'"
mutant "the skipped reason is spelled tooSoon" "the reason tooSoon is refused" "edit contract/lots.json '\"too-soon\"' '\"tooSoon\"'"
mutant "the skipped reason is spelled tooSoon: too-soon no longer validates" "the reason too-soon validates" "edit contract/lots.json '\"too-soon\"' '\"tooSoon\"'"
mutant "a skipped lot may carry a part" "a skipped lot that carries its part is refused" "edit contract/lots.json '\"reason\": {' '\"part\": {\"type\": \"string\"}, \"reason\": {'"
mutant "lot units become a string" "units as a string are refused" "edit contract/lots.json '\"units\": {
            \"type\": \"integer\"
          },
          \"expiry\": {
            \"type\": \"string\",
            \"format\": \"date\"
          }
        }
      },
      \"SkippedLot\"' '\"units\": {
            \"type\": \"string\"
          },
          \"expiry\": {
            \"type\": \"string\",
            \"format\": \"date\"
          }
        }
      },
      \"SkippedLot\"'"
mutant "a Warning requires softGoods" "a humidity answer with a Warning without softGoods validates" "edit contract/humidity.json '\"dataTime\", \"assumption\"]' '\"dataTime\", \"assumption\", \"softGoods\"]'"
mutant "a TaskCheck row requires expected" "a TaskCheck that compared nothing, with no expected value or mark, validates" "edit contract/kpis.json '\"required\": [\"checked\", \"now\"]' '\"required\": [\"checked\", \"expected\", \"now\", \"mark\"]'"
mutant "a start time is no longer a task value" "a TaskCheck that compared, with a start time as a value, validates" "edit contract/kpis.json '\"description\": \"A figure, or a clock time as an instant.\",
        \"oneOf\": [
          {
            \"\$ref\": \"common.json#/components/schemas/Figure\"
          },
          {
            \"\$ref\": \"common.json#/components/schemas/Instant\"
          }
        ]' '\"description\": \"A figure.\",
        \"oneOf\": [
          {
            \"\$ref\": \"common.json#/components/schemas/Figure\"
          }
        ]'"
mutant "the Lots route /task-check is removed" "Lots serves exactly the paths of lots.json" "edit src/OcuDocket/Api/Lots.cls '  <Route Url=\"/task-check\" Method=\"GET\" Call=\"GetTaskCheck\"/>
' ''"
mutant "the Lots route / answers NotBuilt" "Lots answers / with a method of its own" "edit src/OcuDocket/Api/Lots.cls 'Url=\"/\" Method=\"GET\" Call=\"GetNextExpiring\"' 'Url=\"/\" Method=\"GET\" Call=\"NotBuilt\"'"
mutant "the Lots route /task-check answers NotBuilt" "Lots answers /task-check with a method of its own" "edit src/OcuDocket/Api/Lots.cls 'Url=\"/task-check\" Method=\"GET\" Call=\"GetTaskCheck\"' 'Url=\"/task-check\" Method=\"GET\" Call=\"NotBuilt\"'"
mutant "the Kpi step is 0" "Kpi is Step 1" "edit src/OcuDocket/Api/Kpi.cls 'Parameter Step = \"1\";' 'Parameter Step = \"0\";'"
mutant "the Humidity route / answers NotBuilt" "Humidity answers / with Read and /task-check with GetTaskCheck" "edit src/OcuDocket/Api/Humidity.cls 'Url=\"/\" Method=\"GET\" Call=\"Read\"' 'Url=\"/\" Method=\"GET\" Call=\"NotBuilt\"'"
mutant "the Humidity route /task-check answers Read" "Humidity answers / with Read and /task-check with GetTaskCheck" "edit src/OcuDocket/Api/Humidity.cls 'Url=\"/task-check\" Method=\"GET\" Call=\"GetTaskCheck\"' 'Url=\"/task-check\" Method=\"GET\" Call=\"Read\"'"
mutant "Humidity answers task-check with NotBuilt again" "Humidity answers / with Read and /task-check with GetTaskCheck" "edit src/OcuDocket/Api/Humidity.cls 'Url=\"/task-check\" Method=\"GET\" Call=\"GetTaskCheck\"' 'Url=\"/task-check\" Method=\"GET\" Call=\"NotBuilt\"'"
mutant "a getHumidity operation is renamed" "/v1/humidity is getHumidity" "edit contract/humidity.json '\"operationId\": \"getHumidity\"' '\"operationId\": \"humidity\"'"
mutant "minimumDays becomes a string" "getNextExpiringLot takes part (required string), asOf (a date) and minimumDays (an integer) in the query and nothing else" "edit contract/lots.json '\"name\": \"minimumDays\",
            \"in\": \"query\",
            \"required\": false,
            \"description\": \"The days a lot must still last; 21 when it is left out.\",
            \"schema\": {
              \"type\": \"integer\"' '\"name\": \"minimumDays\",
            \"in\": \"query\",
            \"required\": false,
            \"description\": \"The days a lot must still last; 21 when it is left out.\",
            \"schema\": {
              \"type\": \"string\"'"
mutant "the minimum days name is minDays" "calls.next-expiring.minimum-days names a parameter or a field" "edit src/OcuDocket/Text/Calls.cls '\"calls.next-expiring.minimum-days\": \"minimumDays\"' '\"calls.next-expiring.minimum-days\": \"minDays\"'"
mutant "the path of the call changes" "calls.next-expiring.path is /ocudocket/api plus the contract's path" "edit src/OcuDocket/Text/Calls.cls '\"/ocudocket/api/v1/lots/next-expiring\"' '\"/ocudocket/api/v1/lots/next\"'"
mutant "an example call loses HTTP Basic" "/v1/kpis example is a curl command with HTTP Basic" "edit contract/kpis.json '\"source\": \"curl -s -u sam:ocudocket http://localhost:52773/ocudocket/api/v1/kpis\"' '\"source\": \"curl -s http://localhost:52773/ocudocket/api/v1/kpis\"'"
mutant "an example call names another path" "/v1/humidity/task-check example names its own path" "edit contract/humidity.json 'ocudocket/api/v1/humidity/task-check\"' 'ocudocket/api/v1/humidity\"'"
mutant "an example call names a longer path" "/v1/kpis example names its own path" "edit contract/kpis.json 'ocudocket/api/v1/kpis\"' 'ocudocket/api/v1/kpis-old\"'"
mutant "a Kpi route is written in another form" "Kpi writes every route in the one form these pins read" "edit src/OcuDocket/Api/Kpi.cls 'Url=\"/task-checks\" Method=\"GET\" Call=\"TaskChecks\"/>' 'Url=\"/task-checks\" Method=\"GET\" Call=\"TaskChecks\" Cors=\"false\"/>'"
mutant "the Kpi task checks answer not-built again" "Kpi answers its routes with List and TaskChecks" "edit src/OcuDocket/Api/Kpi.cls 'Url=\"/task-checks\" Method=\"GET\" Call=\"TaskChecks\"/>' 'Url=\"/task-checks\" Method=\"GET\" Call=\"NotBuilt\"/>'"
mutant "the Kpi list method is renamed" "Kpi has the methods List and TaskChecks" "edit src/OcuDocket/Api/Kpi.cls 'ClassMethod List() As %Status' 'ClassMethod Listing() As %Status'"
mutant "a Warning source may be any of three" "a Warning with a source outside the list is refused" "edit contract/humidity.json '\"recorded-sample\"]
          },
          \"dataTime\": {
            \"\$ref\": \"common.json#/components/schemas/Instant\"
          },' '\"recorded-sample\", \"guess\"]
          },
          \"dataTime\": {
            \"\$ref\": \"common.json#/components/schemas/Instant\"
          },'"
mutant "a Warning cause may be other" "a Warning with a cause outside the list is refused" "edit contract/humidity.json '[\"action\", \"product\"]' '[\"action\", \"product\", \"other\"]'"
mutant "the validator refuses without naming the cause" "the reason tooSoon is refused" "edit ci/contract.py 'print(\"FAIL \" + line)' 'print(\"FAIL\")'"
mutant "the Calls catalog loses the field name reason" "the Calls catalog names the parameter or field reason" "edit src/OcuDocket/Text/Calls.cls '        \"calls.next-expiring.reason\": \"reason\",
' ''"

[ "$fails" -eq 0 ]
