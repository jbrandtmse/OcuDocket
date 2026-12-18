#!/usr/bin/env bash
# Tier 1, hermetic: what contract/feeds.json says (the health view of the weather feed), and that the area class OcuDocket.Api.Feeds
# serves exactly that path. Copies contract/, ci/contract.py, the area class, the Feeds catalog and the feed command into a
# temporary folder and pins
#   (a) the one operation: getFeeds, GET /v1/feeds and nothing else, no parameter and no security override of its own, the envelope
#       around the payload with its data required, the 401 and default responses of the common file, and that the bundle holds
#       the path;
#   (b) the schemas: FeedHealth (six fields, all required, nothing else), FeedErrorType (three fields, its type enum the failed
#       outcomes of the feed command, in its order), countingSince an instant, the figures the common Figure;
#   (c) the three examples (no-attempt, no-error, with-errors) validate against the 200 response and each holds its state: the
#       plain name and the one-line sentences are the catalog's, the types are empty with a line and in the order of the failed
#       outcomes with the catalog's names without one, and the errors are the sum of the types;
#   (d) synthetic answers through `ci/contract.py validate`: a type outside the enum, a countingSince without Z, an extra field, a
#       missing types and a missing emptyLine are refused, each with its own FAIL line (path and keyword);
#   (e) the area class: it extends OcuDocket.Api.Area, Prefix "feeds", Step "health-view", serves exactly / (GET) with its
#       method Read, and its read of the oldest attempt names the feed command's event table (its EventObject is the feed
#       command's);
#   (f) the catalog: the two one-line states are the sentences the story quotes and the four names are the UX document's;
#   (g) the example call is one curl command with HTTP Basic that names the path.
# Then one mutant per group, on a temporary copy, goes red with the named pin. Needs bash and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-health-view.XXXXXX") || exit 1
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


def text_of(relative):
    with open(os.path.join(folder, relative), encoding="utf-8") as handle:
        return handle.read()


def get(node, *path):
    for step in path:
        try:
            node = node[step]
        except (KeyError, IndexError, TypeError):
            return None
    return node


doc = json.loads(text_of("contract/feeds.json"))
operation = get(doc, "paths", "/v1/feeds", "get") or {}

# (a) the operation.
pin("feeds.json holds exactly /v1/feeds", sorted(doc.get("paths", {})) == ["/v1/feeds"])
pin("/v1/feeds is a GET and nothing else", list(get(doc, "paths", "/v1/feeds") or {}) == ["get"])
pin("/v1/feeds is getFeeds", operation.get("operationId") == "getFeeds")
pin("getFeeds takes no parameter and has no security override", "parameters" not in operation and "security" not in operation)
allof = get(operation, "responses", "200", "content", "application/json", "schema", "allOf") or []
pin("getFeeds answers the Envelope with its data required",
    len(allof) == 2 and allof[0] == {"$ref": "common.json#/components/schemas/Envelope"} and get(allof[1], "required") == ["data"])
pin("getFeeds answers the FeedHealth as its data", len(allof) == 2 and get(allof[1], "properties", "data") == {"$ref": "#/components/schemas/FeedHealth"})
pin("getFeeds answers 401 with the common Unauthorized", get(operation, "responses", "401") == {"$ref": "common.json#/components/responses/Unauthorized"})
pin("getFeeds answers the other statuses with the common Error", get(operation, "responses", "default") == {"$ref": "common.json#/components/responses/Error"})

bundle_file = os.path.join(folder, "bundle.json")
made = subprocess.run([sys.executable, "-I", os.path.join(folder, "ci", "contract.py"), "bundle", bundle_file, folder], capture_output=True, text=True)
pin("the contract bundles", made.returncode == 0)
if made.returncode == 0:
    with open(bundle_file, encoding="utf-8") as handle:
        pin("the bundle holds /v1/feeds", "/v1/feeds" in json.load(handle).get("paths", {}))

# The sentences of the catalog and the outcomes of the feed command.
catalog = text_of("src/OcuDocket/Text/Feeds.cls")
entries = dict(re.findall(r'"(feeds\.[a-z.-]+)": "([^"]*)"', catalog))
outcomes = re.search(r'^Parameter Outcomes = "([^"]*)";', text_of("src/OcuDocket/Flow/Feed.cls"), re.M)
failed = [name for name in (outcomes.group(1).split(",") if outcomes else []) if name != "good"]
pin("the feed command has the three failed outcomes", failed == ["no-answer", "refused-connection", "unreadable-answer"])

# (b) the schemas.
health = get(doc, "components", "schemas", "FeedHealth") or {}
pin("FeedHealth has six fields, all required, and nothing else",
    health.get("additionalProperties") is False
    and sorted(health.get("required", [])) == sorted(["name", "countingSince", "attempts", "errors", "types", "emptyLine"])
    and sorted(health.get("properties", {})) == sorted(["name", "countingSince", "attempts", "errors", "types", "emptyLine"]))
pin("countingSince is an Instant", get(health, "properties", "countingSince", "$ref") == "common.json#/components/schemas/Instant")
pin("attempts and errors are Figures", get(health, "properties", "attempts", "$ref") == "common.json#/components/schemas/Figure"
    and get(health, "properties", "errors", "$ref") == "common.json#/components/schemas/Figure")
pin("types is an array of FeedErrorType", get(health, "properties", "types", "type") == "array" and get(health, "properties", "types", "items", "$ref") == "#/components/schemas/FeedErrorType")
pin("emptyLine is a string or null", get(health, "properties", "emptyLine", "oneOf") == [{"type": "string"}, {"type": "null"}])
kind = get(doc, "components", "schemas", "FeedErrorType") or {}
pin("FeedErrorType has type, name and count, all required, and nothing else",
    kind.get("additionalProperties") is False and sorted(kind.get("required", [])) == ["count", "name", "type"] and sorted(kind.get("properties", {})) == ["count", "name", "type"])
pin("the type of a FeedErrorType is one of the failed outcomes, in their order", get(kind, "properties", "type", "enum") == failed)
pin("the count of a FeedErrorType is a Figure", get(kind, "properties", "count", "$ref") == "common.json#/components/schemas/Figure")

# (c) the examples.
scratch = os.path.join(folder, "answers")
os.makedirs(scratch, exist_ok=True)
count = [0]


def answer(body):
    """(exit code, FAIL lines) of ci/contract.py validate on the whole answer; any exit other than 0 or 1 raises."""
    count[0] += 1
    path = os.path.join(scratch, "answer-%d.json" % count[0])
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(body, handle)
    result = subprocess.run([sys.executable, "-I", os.path.join(folder, "ci", "contract.py"), "validate", "contract/feeds.json", "getFeeds", "200", path, folder],
                            capture_output=True, text=True)
    if result.returncode not in (0, 1):
        raise RuntimeError("ci/contract.py validate failed to run: " + result.stderr.strip())
    return result.returncode, [line for line in result.stdout.splitlines() if line.startswith("FAIL ")]


def enveloped(data):
    return {"asOf": "2030-01-01", "asOfText": "Tuesday, January 1, 2030", "dataset": "synthetic", "stateVersion": "1-0", "data": data}


def validates(data):
    return answer(enveloped(data))[0] == 0


def refused(data, *parts):
    """True only when the validator refuses the data with a FAIL line holding every part (its JSON path and keyword first), so a
    crash, a contract that does not check or a refusal for another reason is not read as this refusal."""
    code, lines = answer(enveloped(data))
    return code == 1 and any(all(part in line for part in parts) for line in lines) and all(line.startswith("FAIL $.data") for line in lines)


examples = get(operation, "responses", "200", "content", "application/json", "examples") or {}
pin("getFeeds has the three examples", sorted(examples) == ["no-attempt", "no-error", "with-errors"])
for name in ("no-attempt", "no-error", "with-errors"):
    value = get(examples, name, "value")
    pin("the %s example validates" % name, value is not None and answer(value)[0] == 0)


def data_of(name):
    return get(examples, name, "value", "data") or {}


def figure_ok(value, shown):
    return isinstance(value, dict) and value.get("value") == shown and re.fullmatch(r"\d{1,3}(,\d{3})*", value.get("text", "")) is not None and value["text"].replace(",", "") == shown


for name in ("no-attempt", "no-error", "with-errors"):
    pin("the %s example names the feed with the catalog's name" % name, data_of(name).get("name") == entries.get("feeds.weather.name"))
none, quiet, noisy = data_of("no-attempt"), data_of("no-error"), data_of("with-errors")
pin("the no-attempt example has no attempt, no error, no type and the no-attempt line",
    get(none, "attempts") == {"text": "0", "value": "0"} and get(none, "errors") == {"text": "0", "value": "0"} and none.get("types") == []
    and none.get("emptyLine") == entries.get("feeds.line.no-attempt"))
pin("the no-error example has attempts above 0, no error, no type and the no-error line",
    figure_ok(quiet.get("attempts"), (quiet.get("attempts") or {}).get("value", "0")) and int((quiet.get("attempts") or {}).get("value", "0")) > 0
    and get(quiet, "errors") == {"text": "0", "value": "0"} and quiet.get("types") == [] and quiet.get("emptyLine") == entries.get("feeds.line.no-error"))
types = noisy.get("types") or []
positions = [failed.index(item.get("type")) if item.get("type") in failed else -1 for item in types]
pin("the with-errors example has types, and no line", len(types) > 0 and noisy.get("emptyLine") is None)
pin("the with-errors example lists its types in the order of the failed outcomes", all(a >= 0 for a in positions) and positions == sorted(set(positions)))
pin("the with-errors example names each type with the catalog's name", all(item.get("name") == entries.get("feeds.type." + str(item.get("type"))) for item in types))
pin("the with-errors example has a count above 0 for each type, and the errors are their sum",
    all(figure_ok(item.get("count"), (item.get("count") or {}).get("value", "0")) and int(item["count"]["value"]) > 0 for item in types)
    and (noisy.get("errors") or {}).get("value") == str(sum(int(item["count"]["value"]) for item in types if isinstance(item.get("count"), dict))))
pin("the with-errors example has more attempts than errors", int((noisy.get("attempts") or {}).get("value", "0")) > int((noisy.get("errors") or {}).get("value", "0")))
for name in ("no-attempt", "no-error", "with-errors"):
    pin("the %s example counts since an instant" % name, re.fullmatch(r"[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z", str(data_of(name).get("countingSince"))) is not None)

# (d) synthetic answers.
row = {"type": "no-answer", "name": "No answer", "count": {"text": "2", "value": "2"}}
good = {"name": "Weather feed", "countingSince": "2030-01-01T08:00:00Z", "attempts": {"text": "9", "value": "9"}, "errors": {"text": "2", "value": "2"},
        "types": [row], "emptyLine": None}
pin("a with-errors answer validates", validates(good))
pin("an answer with no type and a line validates", validates(dict(good, types=[], emptyLine="A line.")))
pin("a type outside the enum is refused", refused(dict(good, types=[dict(row, type="timeout")]), "FAIL $.data.types[0].type: enum:"))
pin("a countingSince without Z is refused", refused(dict(good, countingSince="2030-01-01T08:00:00"), "FAIL $.data.countingSince: pattern:"))
pin("an extra field is refused", refused(dict(good, share={"text": "5", "value": "5"}), "FAIL $.data.share: additionalProperties:"))
pin("an answer with no types is refused", refused({k: v for k, v in good.items() if k != "types"}, "FAIL $.data.types: required:"))
pin("an answer with no emptyLine is refused", refused({k: v for k, v in good.items() if k != "emptyLine"}, "FAIL $.data.emptyLine: required:"))
pin("a type with a share is refused", refused(dict(good, types=[dict(row, share="5%")]), "FAIL $.data.types[0].share: additionalProperties:"))
pin("a count that is a number is refused", refused(dict(good, attempts=5), "FAIL $.data.attempts: type:"))

# (e) the area class.
source = text_of("src/OcuDocket/Api/Feeds.cls")
pin("Feeds extends OcuDocket.Api.Area", re.search(r"^Class OcuDocket\.Api\.Feeds Extends OcuDocket\.Api\.Area\b", source, re.M) is not None)
pin("Feeds has the Prefix feeds", re.search(r'^Parameter Prefix = "feeds";', source, re.M) is not None)
pin("Feeds is Step health-view", re.search(r'^Parameter Step = "health-view";', source, re.M) is not None)
routes = re.findall(r'<Route Url="([^"]*)" Method="([^"]*)" Call="([^"]*)"/>', source)
pin("Feeds writes every route in the one form these pins read", len(re.findall(r"<(?:Route|Map)\b", source)) == len(routes))
pin("Feeds serves exactly the path of feeds.json", sorted((url, method) for url, method, _ in routes) == [("/", "GET")] and sorted(doc.get("paths", {})) == ["/v1/feeds"])
pin("Feeds answers / with its method Read", [call for url, _, call in routes if url == "/"] == ["Read"] and re.search(r"^ClassMethod Read\(\)", source, re.M) is not None)
event_object = re.search(r'^Parameter EventObject = "([^"]*)";', text_of("src/OcuDocket/Flow/Feed.cls"), re.M)
pin("Feeds reads the feed command's event table",
    event_object is not None and re.search(r'^Parameter EventObject = "%s";' % re.escape(event_object.group(1)), source, re.M) is not None
    and 'FROM SC_Data." _ ..#EventObject)' in source)

# (f) the catalog.
pin("the catalog is Step health-view with the prefix feeds", re.search(r'^Parameter Prefix = "feeds";', catalog, re.M) is not None and re.search(r'^Parameter Step = "health-view";', catalog, re.M) is not None)
pin("the no-attempt line is the sentence of the story", entries.get("feeds.line.no-attempt") == "No attempt has been made yet.")
pin("the no-error line is the sentence of the story", entries.get("feeds.line.no-error") == "No attempt has failed.")
pin("the feed's plain name is Weather feed", entries.get("feeds.weather.name") == "Weather feed")
pin("the names of the types are the UX document's",
    [entries.get("feeds.type." + name) for name in failed] == ["No answer", "Connection refused", "Answer that could not be read"])

# (g) the example call.
samples = operation.get("x-codeSamples") or []
pin("/v1/feeds has one example call", len(samples) == 1)
for sample in samples:
    code = sample.get("source", "")
    pin("/v1/feeds example is a curl command with HTTP Basic", code.startswith("curl -s -u sam:ocudocket "))
    pin("/v1/feeds example is one command", not re.search(r"[\n;|&]", code))
    pin("/v1/feeds example names its own path", re.search(re.escape("/ocudocket/api/v1/feeds") + r"(?![\w/-])", code) is not None)

for problem in problems:
    print("pin: " + problem)
sys.exit(1 if problems else 0)
PY

base=$tmp/base
mkdir -p "$base/contract" "$base/ci" "$base/src/OcuDocket/Api" "$base/src/OcuDocket/Text" "$base/src/OcuDocket/Flow"
cp "$root"/contract/*.json "$base/contract/"
cp "$root/ci/contract.py" "$base/ci/"
cp "$root/src/OcuDocket/Api/Feeds.cls" "$base/src/OcuDocket/Api/"
cp "$root/src/OcuDocket/Text/Feeds.cls" "$base/src/OcuDocket/Text/"
cp "$root/src/OcuDocket/Flow/Feed.cls" "$base/src/OcuDocket/Flow/"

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
if [ "$rc" -eq 0 ]; then pass "the repository's health view contract and area hold every pin"; else fail "the repository breaks a pin: $out"; fi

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

mutant "the path is renamed" "feeds.json holds exactly /v1/feeds" "edit contract/feeds.json '\"/v1/feeds\": {' '\"/v1/feed\": {'"
mutant "the operation is renamed" "/v1/feeds is getFeeds" "edit contract/feeds.json '\"operationId\": \"getFeeds\"' '\"operationId\": \"feeds\"'"
mutant "the 401 response is dropped" "getFeeds answers 401 with the common Unauthorized" "edit contract/feeds.json '\"401\": {' '\"402\": {'"
mutant "emptyLine becomes a plain string" "the with-errors example validates" "edit contract/feeds.json '\"oneOf\": [
              {
                \"type\": \"string\"
              },
              {
                \"type\": \"null\"
              }
            ]' '\"type\": \"string\"'"
mutant "emptyLine is not required" "FeedHealth has six fields, all required, and nothing else" "edit contract/feeds.json ', \"types\", \"emptyLine\"],' ', \"types\"],'"
mutant "types is not required" "an answer with no types is refused" "edit contract/feeds.json '\"errors\", \"types\", \"emptyLine\"]' '\"errors\", \"emptyLine\"]'"
mutant "FeedHealth takes another field" "an extra field is refused" "edit contract/feeds.json '\"required\": [\"name\", \"countingSince\", \"attempts\", \"errors\", \"types\", \"emptyLine\"],
        \"additionalProperties\": false,' '\"required\": [\"name\", \"countingSince\", \"attempts\", \"errors\", \"types\", \"emptyLine\"],
        \"additionalProperties\": true,'"
mutant "countingSince is any string" "a countingSince without Z is refused" "edit contract/feeds.json '\"\$ref\": \"common.json#/components/schemas/Instant\",' '\"type\": \"string\",'"
mutant "the type enum has another member" "a type outside the enum is refused" "edit contract/feeds.json '\"enum\": [\"no-answer\", \"refused-connection\", \"unreadable-answer\"]' '\"enum\": [\"no-answer\", \"refused-connection\", \"unreadable-answer\", \"timeout\"]'"
mutant "the type enum is in another order" "the type of a FeedErrorType is one of the failed outcomes, in their order" "edit contract/feeds.json '\"enum\": [\"no-answer\", \"refused-connection\", \"unreadable-answer\"]' '\"enum\": [\"refused-connection\", \"no-answer\", \"unreadable-answer\"]'"
mutant "the attempts are no longer a Figure" "a count that is a number is refused" "edit contract/feeds.json '\"attempts\": {
            \"\$ref\": \"common.json#/components/schemas/Figure\"
          }' '\"attempts\": {}'"
mutant "the no-error example has no attempt" "the no-error example has attempts above 0, no error, no type and the no-error line" "edit contract/feeds.json '\"text\": \"1,234\",
                          \"value\": \"1234\"
                        },
                        \"errors\": {
                          \"text\": \"0\"' '\"text\": \"0\",
                          \"value\": \"0\"
                        },
                        \"errors\": {
                          \"text\": \"0\"'"
mutant "the with-errors example swaps its types" "the with-errors example lists its types in the order of the failed outcomes" "edit contract/feeds.json '\"type\": \"no-answer\",
                            \"name\": \"No answer\"' '\"type\": \"unreadable-answer\",
                            \"name\": \"Answer that could not be read\"' && edit contract/feeds.json '\"type\": \"unreadable-answer\",
                            \"name\": \"Answer that could not be read\",
                            \"count\": {
                              \"text\": \"1\"' '\"type\": \"no-answer\",
                            \"name\": \"No answer\",
                            \"count\": {
                              \"text\": \"1\"'"
mutant "the with-errors example gets a line" "the with-errors example has types, and no line" "edit contract/feeds.json '\"emptyLine\": null' '\"emptyLine\": \"No attempt has failed.\"'"
mutant "the errors are not the sum of the types" "the with-errors example has a count above 0 for each type, and the errors are their sum" "edit contract/feeds.json '\"errors\": {
                          \"text\": \"3\",
                          \"value\": \"3\"' '\"errors\": {
                          \"text\": \"4\",
                          \"value\": \"4\"'"
mutant "the Feeds step is 1" "Feeds is Step health-view" "edit src/OcuDocket/Api/Feeds.cls 'Parameter Step = \"health-view\";' 'Parameter Step = \"1\";'"
mutant "the Feeds prefix is feed" "Feeds has the Prefix feeds" "edit src/OcuDocket/Api/Feeds.cls 'Parameter Prefix = \"feeds\";' 'Parameter Prefix = \"feed\";'"
mutant "the Feeds area serves a second route" "Feeds serves exactly the path of feeds.json" "edit src/OcuDocket/Api/Feeds.cls '  <Route Url=\"/\" Method=\"GET\" Call=\"Read\"/>' '  <Route Url=\"/\" Method=\"GET\" Call=\"Read\"/>
  <Route Url=\"/detail\" Method=\"GET\" Call=\"Read\"/>'"
mutant "the Feeds route answers NotBuilt" "Feeds answers / with its method Read" "edit src/OcuDocket/Api/Feeds.cls 'Url=\"/\" Method=\"GET\" Call=\"Read\"' 'Url=\"/\" Method=\"GET\" Call=\"NotBuilt\"'"
mutant "the Feeds route is written in another form" "Feeds writes every route in the one form these pins read" "edit src/OcuDocket/Api/Feeds.cls 'Url=\"/\" Method=\"GET\" Call=\"Read\"/>' 'Url=\"/\" Method=\"GET\" Call=\"Read\" Cors=\"false\"/>'"
mutant "the Feeds event object is another table" "Feeds reads the feed command's event table" "edit src/OcuDocket/Api/Feeds.cls 'Parameter EventObject = \"OcuFeedEvent\";' 'Parameter EventObject = \"OcuFeedEvents\";'"
mutant "the feed command writes its events to another table" "Feeds reads the feed command's event table" "edit src/OcuDocket/Flow/Feed.cls 'Parameter EventObject = \"OcuFeedEvent\";' 'Parameter EventObject = \"OcuFeedRecord\";'"
mutant "the oldest attempt is read from a table the class does not name" "Feeds reads the feed command's event table" "edit src/OcuDocket/Api/Feeds.cls '_ ..#EventObject)' '_ \$Parameter(\"OcuDocket.Flow.Feed\", \"EventObject\"))'"
mutant "the no-attempt line changes by one word" "the no-attempt line is the sentence of the story" "edit src/OcuDocket/Text/Feeds.cls 'No attempt has been made yet.' 'No attempt has been made so far.'"
mutant "the no-error line changes by one word" "the no-error line is the sentence of the story" "edit src/OcuDocket/Text/Feeds.cls 'No attempt has failed.' 'No attempt failed.'"
mutant "a type name changes" "the names of the types are the UX document's" "edit src/OcuDocket/Text/Feeds.cls '\"Connection refused\"' '\"Connection was refused\"'"
mutant "the feed's name changes" "the feed's plain name is Weather feed" "edit src/OcuDocket/Text/Feeds.cls '\"feeds.weather.name\": \"Weather feed\"' '\"feeds.weather.name\": \"Weather service\"'"
mutant "the catalog's step changes" "the catalog is Step health-view with the prefix feeds" "edit src/OcuDocket/Text/Feeds.cls 'Parameter Step = \"health-view\";' 'Parameter Step = \"1\";'"
mutant "the example call loses HTTP Basic" "/v1/feeds example is a curl command with HTTP Basic" "edit contract/feeds.json '\"source\": \"curl -s -u sam:ocudocket http' '\"source\": \"curl -s http'"
mutant "the example call names another path" "/v1/feeds example names its own path" "edit contract/feeds.json 'ocudocket/api/v1/feeds\"' 'ocudocket/api/v1/feeds-old\"'"

[ "$fails" -eq 0 ]
