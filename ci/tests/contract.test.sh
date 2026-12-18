#!/usr/bin/env bash
# Tier 1, hermetic: ci/contract.py against copies of contract/ and of the error writer's source. Pins that `check` passes on
# the repository; that `bundle` writes one OpenAPI document that parses, has no external $ref and holds the sign-in calls and
# the status call; and that each rule of `check` fails, with its own message, when a copy breaks it: a file that does not
# parse, an area file that is not openapi 3.1.x, a path outside /v1/, a path in the wrong area file, a path segment that is
# not kebab-case, a property that is not camelCase, a $ref that does not resolve, a repeated operationId, a 2xx without
# Envelope, a missing 401, a missing default response, x-platform outside common.json (on a path or on a schema), a code that
# is not kebab-case, a repeated code, a code without a description or an x-http-status, and a code list that differs from the
# error writer's. It also pins that a bundle keeps the pointer of a reference to one code, and writes nothing for a contract
# that fails its check. For `validate` it pins that a good status answer passes (the 200 schema, common.json resolved), and
# that each of these fails with the JSON path and the keyword: an extra field, a missing field, a wrong type, a time without Z,
# null where it is not allowed, an enum or format or pattern miss, an answer that is not JSON, a status the operation does not
# have, and a schema keyword the validator does not know (a FAIL, never skipped). For `validate-schema` it pins that a good
# Warning (with a soft goods block) passes, and that a Warning without its assumption, an extra field, a bad nested instant, a
# schema the file does not declare, a value that is not JSON and a contract that defines the schema in two files each fail with
# the path and the keyword. It also runs validate_node on inline schemas for
# enum, const, pattern (a final $ does not match before a trailing newline), date-time, an unknown format on a value that is not a
# string, allOf, oneOf (none or two branches hold; an unknown keyword or a $ref that does not resolve in a branch is a FAIL even when
# another branch holds), a $ref that does not resolve, type lists and unknown types, and additionalProperties as a schema. Needs bash
# and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-contract.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

base=$tmp/base
mkdir -p "$base/contract" "$base/src/OcuDocket/Api"
cp "$root"/contract/*.json "$base/contract/"
cp "$root/src/OcuDocket/Api/ErrorWriter.cls" "$base/src/OcuDocket/Api/"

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

out=$(python3 "$root/ci/contract.py" check "$base" 2>&1)
rc=$?
if [ "$rc" -eq 0 ]; then pass "check passes on the repository's contract"; else fail "check fails on the repository's contract: $out"; fi

# The bundle.
out=$(python3 "$root/ci/contract.py" bundle "$tmp/bundle.json" "$base" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && python3 - "$tmp/bundle.json" <<'PY'
import json, sys
doc = json.load(open(sys.argv[1]))
text = json.dumps(doc)
refs = []
def walk(node):
    if isinstance(node, dict):
        for key, value in node.items():
            if key == "$ref":
                refs.append(value)
            walk(value)
    elif isinstance(node, list):
        for value in node:
            walk(value)
walk(doc)
ok = all(ref.startswith("#/") for ref in refs) and refs
ok = ok and all(path in doc["paths"] for path in ("/login", "/refresh", "/logout", "/v1/status"))
ok = ok and list(doc.keys()) == sorted(doc.keys()) and doc["openapi"].startswith("3.1")
sys.exit(0 if ok else 1)
PY
then pass "bundle writes one document: it parses, every \$ref is internal, it holds the sign-in calls and /v1/status"; else fail "bundle: rc $rc: $out"; fi

n=0
# mutant <name> <expected finding text> <edit command run in the copy>: check must exit 1 and print the text. That bundle
# refuses a contract that fails its check is pinned once, at the end.
mutant() {
  local name=$1 expect=$2 dir
  shift 2
  n=$((n + 1))
  dir=$tmp/mutant-$n
  cp -R "$base" "$dir"
  if ! (cd "$dir" && eval "$@") >"$tmp/edit.out" 2>&1; then
    fail "$name: the edit itself failed: $(cat "$tmp/edit.out")"
    return
  fi
  out=$(python3 "$root/ci/contract.py" check "$dir" 2>&1)
  rc=$?
  if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF "$expect"; then
    pass "$name: '$expect'"
  else
    fail "$name: rc $rc, wanted a line with '$expect': $out"
  fi
  rm -rf "$dir"
}

mutant "a file that does not parse" "contract/status.json: does not parse" "printf '{' > contract/status.json"
mutant "an area file that is openapi 3.0" "contract/status.json: is not openapi 3.1.x" "edit contract/status.json '\"openapi\": \"3.1.0\"' '\"openapi\": \"3.0.3\"'"
mutant "a path outside /v1/" "path /status is outside /v1/" "edit contract/status.json '\"/v1/status\": {' '\"/status\": {'"
mutant "a path that is in the wrong area file" "path /v1/other is not under /v1/status" "edit contract/status.json '\"/v1/status\": {' '\"/v1/other\": {'"
mutant "a common.json path that is not x-platform" "path /login is outside /v1/ and is not x-platform" "edit contract/common.json '\"/login\": {
      \"x-platform\": true,' '\"/login\": {'"
mutant "a path parameter that is not camelCase" "has the segment {Bad_Param}, which is not kebab-case or {camelCase}" "edit contract/status.json '\"/v1/status\": {' '\"/v1/status/{Bad_Param}\": {'"
mutant "a path segment that is not kebab-case" "the segment Bad_Segment, which is not kebab-case" "edit contract/status.json '\"/v1/status\": {' '\"/v1/status/Bad_Segment\": {'"
mutant "a property that is not camelCase" "property changes_stopped is not camelCase" "edit contract/status.json '\"changesStopped\": {' '\"changes_stopped\": {'"
mutant "a \$ref that does not resolve" "does not resolve" "edit contract/status.json '\"\$ref\": \"#/components/schemas/StatusPayload\"' '\"\$ref\": \"#/components/schemas/Nope\"'"
mutant "a \$ref to a file that does not exist" "names a file that does not exist" "edit contract/status.json 'common.json#/components/responses/Error' 'missing.json#/components/responses/Error'"
mutant "an operationId used twice" "repeats the operationId login" "edit contract/status.json '\"operationId\": \"getStatus\"' '\"operationId\": \"login\"'"
mutant "an operation without an operationId" "has no operationId" "edit contract/status.json '\"operationId\": \"getStatus\"' '\"operationId\": \"\"'"
mutant "a 2xx response without the Envelope" "the 200 response does not use Envelope" "edit contract/status.json 'common.json#/components/schemas/Envelope' 'common.json#/components/schemas/Figure'"
mutant "an operation without a 401" "has no 401 response" "edit contract/status.json '\"401\"' '\"402\"'"
mutant "an operation without a default response" "has no default response" "edit contract/status.json '\"default\"' '\"other\"'"
mutant "x-platform on a schema in an area file" "property changes_stopped is not camelCase" "edit contract/status.json '\"StatusPayload\": {' '\"StatusPayload\": {\"x-platform\": true,' && edit contract/status.json '\"changesStopped\": {' '\"changes_stopped\": {'"
mutant "x-platform in an area file" "has no 401 response" "edit contract/status.json '\"/v1/status\": {' '\"/v1/status\": {\"x-platform\": true,' && edit contract/status.json '\"401\"' '\"402\"'"
mutant "a code that is not kebab-case" "is not kebab-case" "edit contract/codes.json '\"changes-stopped\"' '\"changes_stopped\"'"
mutant "a code listed twice" "the code not-found is listed twice" "edit contract/codes.json '\"const\": \"not-open\"' '\"const\": \"not-found\"'"
mutant "a code without a description" "the code not-found has no description" "edit contract/codes.json '\"description\": \"No call at that path and method, or an item that is unknown or withdrawn.\"' '\"description\": \"\"'"
mutant "a code without an x-http-status" "the code not-built has no x-http-status" "edit contract/codes.json '\"x-http-status\": 501' '\"x-status\": 501'"
mutant "a code list that differs from the error writer's" "differs from contract/codes.json" "edit src/OcuDocket/Api/ErrorWriter.cls '\"not-open\": 409' '\"not-open\": 410'"
mutant "an error writer with no code table" "the XData Codes is missing or does not parse" "edit src/OcuDocket/Api/ErrorWriter.cls 'XData Codes' 'XData Kodes'"

# A reference to one code keeps its pointer in the bundle.
dir=$tmp/bundle-fragment
cp -R "$base" "$dir"
edit "$dir/contract/common.json" '"$ref": "codes.json"' '"$ref": "codes.json#/oneOf/1"' >/dev/null 2>&1
out=$(python3 "$root/ci/contract.py" bundle "$tmp/fragment-bundle.json" "$dir" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && grep -qF '"$ref": "#/components/schemas/ErrorCode/oneOf/1"' "$tmp/fragment-bundle.json"; then pass "bundle: a reference to one code keeps its pointer"; else fail "bundle: a reference to one code: rc $rc: $out"; fi

# The bundle fails when the contract fails.
dir=$tmp/bundle-mutant
cp -R "$base" "$dir"
edit "$dir/contract/status.json" '"changesStopped": {' '"changes_stopped": {' >/dev/null 2>&1
out=$(python3 "$root/ci/contract.py" bundle "$tmp/bad-bundle.json" "$dir" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && [ ! -e "$tmp/bad-bundle.json" ] && printf '%s\n' "$out" | grep -qF "is not camelCase"; then pass "bundle: a contract that fails the check writes no bundle"; else fail "bundle: rc $rc, file $(ls "$tmp/bad-bundle.json" 2>&1): $out"; fi

# validate: a good answer passes, and each change below fails with the JSON path and the keyword.
good='{"asOf":"2026-12-11","asOfText":"Friday, December 11, 2026","dataset":"supplied","stateVersion":"7-0","data":{"stateVersion":"7-0","capturedAt":"2026-12-02T10:00:00Z","resetNumber":7,"restoredAt":null,"startsFreshAt":"2026-12-02T10:05:00Z","changesStopped":false,"serverTime":"2026-12-02T10:00:01Z","features":["status"]}}'
printf '%s\n' "$good" > "$tmp/answer-good.json"
out=$(python3 "$root/ci/contract.py" validate contract/status.json getStatus 200 "$tmp/answer-good.json" "$base" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = PASS ]; then pass "validate: a good status answer passes"; else fail "validate: a good status answer: rc $rc: $out"; fi
# refuse <name> <expected text> <python statement over j>: the changed answer must exit 1 and print a FAIL line with the text.
refuse() {
  local name=$1 expect=$2
  python3 -c 'import json, sys; j = json.loads(sys.argv[1]); exec(sys.argv[2]); print(json.dumps(j))' "$good" "$3" > "$tmp/answer-bad.json" 2>"$tmp/edit.out" || { fail "$name: the edit itself failed: $(cat "$tmp/edit.out")"; return; }
  out=$(python3 "$root/ci/contract.py" validate status.json getStatus 200 "$tmp/answer-bad.json" "$base" 2>&1)
  rc=$?
  if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep '^FAIL ' | grep -qF "$expect"; then pass "$name: '$expect'"; else fail "$name: rc $rc, wanted a FAIL line with '$expect': $out"; fi
}
refuse "validate: an extra field" '$.data.extra: additionalProperties' 'j["data"]["extra"] = 1'
refuse "validate: an extra envelope key" '$.note: additionalProperties' 'j["note"] = "x"'
refuse "validate: a missing field" '$.data.features: required' 'del j["data"]["features"]'
refuse "validate: a wrong type" '$.data.resetNumber: type' 'j["data"]["resetNumber"] = "7"'
refuse "validate: a boolean where an integer is wanted" '$.data.resetNumber: type' 'j["data"]["resetNumber"] = True'
refuse "validate: a time without Z" '$.data.startsFreshAt: oneOf' 'j["data"]["startsFreshAt"] = "2026-12-02T10:05:00"'
refuse "validate: null where it is not allowed" '$.data.serverTime: type' 'j["data"]["serverTime"] = None'
refuse "validate: a wrong item type" '$.data.features[0]: type' 'j["data"]["features"] = [1]'
refuse "validate: a date that is not a date" '$.asOf: format' 'j["asOf"] = "2026-13-45"'
refuse "validate: a date that ends in a newline" '$.asOf: format' 'j["asOf"] = "2026-12-11\n"'
refuse "validate: an answer that is not an object" '$: type' 'j = []'
python3 -c 'print("{")' > "$tmp/answer-bad.json"
out=$(python3 "$root/ci/contract.py" validate status.json getStatus 200 "$tmp/answer-bad.json" "$base" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF 'FAIL $: json:'; then pass "validate: an answer that is not JSON fails"; else fail "validate: not JSON: rc $rc: $out"; fi
out=$(python3 "$root/ci/contract.py" validate status.json getStatus 404 "$tmp/answer-good.json" "$base" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF 'FAIL $: operation:'; then pass "validate: a status the operation does not have fails"; else fail "validate: no 404: rc $rc: $out"; fi
out=$(python3 "$root/ci/contract.py" validate status.json noSuchOperation 200 "$tmp/answer-good.json" "$base" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF 'FAIL $: operation:'; then pass "validate: an operation the file does not have fails"; else fail "validate: no such operation: rc $rc: $out"; fi
dir=$tmp/validate-keyword
cp -R "$base" "$dir"
edit "$dir/contract/status.json" '"stateVersion": {
            "type": "string"
          },
          "capturedAt"' '"stateVersion": {
            "type": "string",
            "minLength": 1
          },
          "capturedAt"' >/dev/null 2>&1
out=$(python3 "$root/ci/contract.py" validate status.json getStatus 200 "$tmp/answer-good.json" "$dir" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep '^FAIL ' | grep -qF '.stateVersion: minLength'; then pass "validate: a keyword the validator does not know is a FAIL naming it"; else fail "validate: unknown keyword: rc $rc: $out"; fi
edit "$dir/contract/status.json" '"minLength": 1' '"x-note": 1, "description": "kept"' >/dev/null 2>&1
out=$(python3 "$root/ci/contract.py" validate status.json getStatus 200 "$tmp/answer-good.json" "$dir" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = PASS ]; then pass "validate: description and an x- key are annotations"; else fail "validate: annotations: rc $rc: $out"; fi

# validate-schema: a good Warning passes; a Warning without its assumption fails with the path and the keyword; a schema the file
# does not declare (one that another file declares, or none) fails with the schema keyword; a value that is not JSON fails; a
# contract whose bundle defines a schema twice fails, so no value is checked against another file's schema.
warning='{"uid":"w1","kind":"storm-warning","subject":"s","state":"open","issueUid":null,"listedAt":null,"title":"t","facts":[{"name":"Start","at":"2026-12-11T09:00:00Z","notes":[]},{"name":"Length","figure":{"text":"12 hours","value":"12"},"notes":["n"]}],"source":"recorded-sample","dataTime":"2026-12-11T05:30:00Z","assumption":"a","softGoods":{"sentence":"s","units":{"text":"40 units","value":"40"},"value":{"text":"$1,000.00","value":"1000.00"},"groups":[{"name":"g","units":{"text":"40 units","value":"40"},"value":{"text":"$1,000.00","value":"1000.00"}}]}}'
printf '%s\n' "$warning" > "$tmp/warning-good.json"
out=$(python3 "$root/ci/contract.py" validate-schema contract/humidity.json Warning "$tmp/warning-good.json" "$base" 2>&1)
rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = PASS ]; then pass "validate-schema: a good Warning passes"; else fail "validate-schema: a good Warning: rc $rc: $out"; fi
python3 -c 'import json, sys; j = json.loads(sys.argv[1]); del j["assumption"]; print(json.dumps(j))' "$warning" > "$tmp/warning-bad.json"
out=$(python3 "$root/ci/contract.py" validate-schema humidity.json Warning "$tmp/warning-bad.json" "$base" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep '^FAIL ' | grep -qF '$.assumption: required'; then pass "validate-schema: a Warning without its assumption fails with '\$.assumption: required'"; else fail "validate-schema: a Warning without its assumption: rc $rc: $out"; fi
python3 -c 'import json, sys; j = json.loads(sys.argv[1]); j["extra"] = 1; j["facts"][0]["at"] = "x"; print(json.dumps(j))' "$warning" > "$tmp/warning-bad.json"
out=$(python3 "$root/ci/contract.py" validate-schema humidity.json Warning "$tmp/warning-bad.json" "$base" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF 'FAIL $.extra: additionalProperties' && printf '%s\n' "$out" | grep -qF 'FAIL $.facts[0].at: pattern'; then pass "validate-schema: an extra field and a nested instant that is not one fail with their paths"; else fail "validate-schema: extra field and bad instant: rc $rc: $out"; fi
out=$(python3 "$root/ci/contract.py" validate-schema humidity.json Figure "$tmp/warning-good.json" "$base" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF 'FAIL $: schema:'; then pass "validate-schema: a schema another file declares fails"; else fail "validate-schema: a schema of another file: rc $rc: $out"; fi
out=$(python3 "$root/ci/contract.py" validate-schema humidity.json NoSuchSchema "$tmp/warning-good.json" "$base" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF 'FAIL $: schema:'; then pass "validate-schema: a schema name the file does not declare fails"; else fail "validate-schema: no such schema: rc $rc: $out"; fi
python3 -c 'print("{")' > "$tmp/warning-bad.json"
out=$(python3 "$root/ci/contract.py" validate-schema humidity.json Warning "$tmp/warning-bad.json" "$base" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF 'FAIL $: json:'; then pass "validate-schema: a value that is not JSON fails"; else fail "validate-schema: not JSON: rc $rc: $out"; fi
out=$(python3 "$root/ci/contract.py" validate-schema humidity.json 2>&1)
rc=$?
if [ "$rc" -eq 2 ]; then pass "validate-schema: missing arguments are a usage error"; else fail "validate-schema: usage: rc $rc: $out"; fi
dir=$tmp/schema-twice
cp -R "$base" "$dir"
edit "$dir/contract/kpis.json" '"schemas": {' '"schemas": {"Fact": {"type": "string"},' >/dev/null 2>&1
out=$(python3 "$root/ci/contract.py" validate-schema humidity.json Warning "$tmp/warning-good.json" "$dir" 2>&1)
rc=$?
if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF 'FAIL $: contract:' && printf '%s\n' "$out" | grep -qF 'Fact is defined twice'; then pass "validate-schema: a schema another file defines again fails"; else fail "validate-schema: a schema defined twice: rc $rc: $out"; fi

# A boolean is never equal to a number in an enum or a const.
python3 - "$root/ci/contract.py" <<'PY' && pass "validate: a boolean does not equal 1 or 0 in an enum or a const" || fail "validate: a boolean equals a number"
import importlib.util, sys
spec = importlib.util.spec_from_file_location("contract", sys.argv[1])
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
same = module.same_json
assert not same(True, 1) and not same(0, False) and same(True, True) and same(1, 1) and not same([True], [1]) and same({"a": [1]}, {"a": [1]})
PY

# validate_node on inline schemas: each keyword the validator supports fails, with its keyword name, on a value that breaks it, and
# passes on one that does not (so a keyword that stopped being checked, or that checks too much, turns this red).
python3 - "$root/ci/contract.py" <<'PY' && pass "validate: enum, const, pattern (a trailing newline too), date-time, an unknown format on a number, allOf, oneOf (none, two, a branch's unknown keyword or bad ref), a bad ref, type lists, additionalProperties as a schema" || fail "validate: the inline keyword cases"
import importlib.util, sys
spec = importlib.util.spec_from_file_location("contract", sys.argv[1])
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

def keywords(schema, value, document):
    out = []
    module.validate_node(document, schema, value, "$", out)
    return [keyword for _, keyword, _ in out]

cases = [
    ({"enum": ["a", 1]}, "a", []), ({"enum": ["a", 1]}, "b", ["enum"]), ({"enum": [1]}, True, ["enum"]),
    ({"const": "x"}, "x", []), ({"const": "x"}, "y", ["const"]),
    ({"type": "string", "pattern": "^[a-z]+$"}, "abc", []), ({"type": "string", "pattern": "^[a-z]+$"}, "ab1", ["pattern"]),
    ({"type": "string", "format": "date-time"}, "2026-12-02T10:05:00Z", []),
    ({"type": "string", "format": "date-time"}, "2026-12-02T10:05:00", ["format"]),
    ({"type": "string", "format": "date-time"}, "2026-13-02T10:05:00Z", ["format"]),
    ({"type": "string", "format": "uuid"}, "x", ["format"]),
    ({"allOf": [{"type": "string"}, {"enum": ["a"]}]}, "a", []), ({"allOf": [{"type": "string"}, {"enum": ["a"]}]}, "b", ["enum"]),
    ({"allOf": [{"type": "string"}, {"enum": ["a"]}]}, 5, ["type", "enum"]),
    ({"oneOf": [{"type": "string"}, {"type": "null"}]}, None, []), ({"oneOf": [{"type": "string"}, {"type": "null"}]}, 5, ["oneOf"]),
    ({"oneOf": [{"type": "string"}, {"enum": ["a"]}]}, "a", ["oneOf"]),
    ({"type": ["string", "null"]}, None, []), ({"type": ["string", "null"]}, 1, ["type"]), ({"type": "sideways"}, 1, ["type"]),
    ({"type": "integer"}, 7, []), ({"type": "integer"}, 7.5, ["type"]), ({"type": "number"}, 7.5, []), ({"type": "number"}, True, ["type"]),
    ({"type": "object", "additionalProperties": {"type": "string"}}, {"a": "b"}, ["additionalProperties"]),
    ({"type": "object", "additionalProperties": True, "properties": {}}, {"a": 1}, []),
    ({"type": "object", "additionalProperties": False, "properties": {"a": {}}}, {"a": 1, "b": 2}, ["additionalProperties"]),
    ({"type": "array", "items": {"type": "string"}}, ["a", 2], ["type"]),
    ({"$ref": "#/defs/s"}, "a", []), ({"$ref": "#/defs/s"}, 1, ["type"]), ({"$ref": "#/defs/missing"}, "a", ["$ref"]), ({"$ref": "other.json#/x"}, "a", ["$ref"]),
    ({"type": "string", "pattern": "^[a-z]+$"}, "abc\n", ["pattern"]), ({"pattern": "^a\\$$"}, "a$", []),
    ({"type": "integer", "format": "int64"}, 7, ["format"]),
    ({"oneOf": [{"type": "string", "minLength": 20}, {"type": "null"}]}, None, ["minLength"]),
    ({"oneOf": [{"type": "string", "minLength": 20}, {"type": "null"}]}, "a", ["minLength", "oneOf"]),
    ({"oneOf": [{"$ref": "#/defs/missing"}, {"type": "null"}]}, None, ["$ref"]),
]
for schema, value, wanted in cases:
    got = keywords(schema, value, {"defs": {"s": {"type": "string"}}})
    assert got == wanted, (schema, value, wanted, got)
PY

[ "$fails" -eq 0 ]
