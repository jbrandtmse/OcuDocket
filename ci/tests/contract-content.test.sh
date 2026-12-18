#!/usr/bin/env bash
# Tier 1, hermetic: what contract/ says, not only that it is well formed (contract.test.sh pins the rules of ci/contract.py).
# Pins the three files against Story 1.2's contract: common.json (OpenAPI 3.1.0, base path /ocudocket/api, the platform's three
# sign-in calls with grant_type on refresh and Bearer on logout, the bare 401, the token and basic schemes, the channel header
# with screen and mcp, and the Envelope, Error, Figure, Instant and TokenPair schemas), status.json (getStatus with its example
# call in HTTP Basic, the Envelope around StatusPayload, which the 200 marks required, with its eight fields, all required, none
# extra, a 401 and a default Error), and codes.json (the ten codes and their HTTP statuses, with not-open as the one code for a press that is no longer as the reader saw it, the
# only description that says "not open"). Then one mutant per area of the contract on a temporary copy goes red with the named pin. Needs bash and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-contract-content.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

fails=0
pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  fails=$((fails + 1))
}

cat > "$tmp/pins.py" <<'PY'
import json
import re
import sys

folder = sys.argv[1]
common = json.load(open(folder + "/common.json"))
status = json.load(open(folder + "/status.json"))
codes = json.load(open(folder + "/codes.json"))
problems = []


def pin(name, condition):
    if not condition:
        problems.append(name)


def get(node, *path):
    for step in path:
        try:
            node = node[step]
        except (KeyError, IndexError, TypeError):
            return None
    return node


# common.json: the document and the three platform calls.
pin("common is openapi 3.1.0", common.get("openapi") == "3.1.0")
pin("common title is OcuDocket API", get(common, "info", "title") == "OcuDocket API")
pin("servers is /ocudocket/api", common.get("servers") == [{"url": "/ocudocket/api"}])
pin("common holds exactly /login, /refresh and /logout", sorted(common.get("paths", {})) == ["/login", "/logout", "/refresh"])
for path in ("/login", "/refresh", "/logout"):
    pin(path + " is x-platform", get(common, "paths", path, "x-platform") is True)
    pin(path + " is a POST and nothing else", sorted(k for k in get(common, "paths", path) or {} if k != "x-platform") == ["post"])
    pin(path + " answers 401 with the bare Unauthorized response",
        get(common, "paths", path, "post", "responses", "401") == {"$ref": "#/components/responses/Unauthorized"})
pin("login takes user and password", get(common, "paths", "/login", "post", "requestBody", "content", "application/json", "schema", "required") == ["user", "password"])
refresh = get(common, "paths", "/refresh", "post", "requestBody", "content", "application/json", "schema") or {}
pin("refresh requires grant_type and refresh_token", refresh.get("required") == ["grant_type", "refresh_token"])
pin("refresh grant_type is the one value refresh_token", get(refresh, "properties", "grant_type", "enum") == ["refresh_token"])
pin("logout takes the access token as a Bearer token", get(common, "paths", "/logout", "post", "security") == [{"token": []}])
pin("logout answers 200 with no body", "content" not in (get(common, "paths", "/logout", "post", "responses", "200") or {"content": 1}))
for path in ("/login", "/refresh"):
    pin(path + " answers a TokenPair", get(common, "paths", path, "post", "responses", "200", "content", "application/json", "schema") == {"$ref": "#/components/schemas/TokenPair"})
pin("Unauthorized has no body", "content" not in (get(common, "components", "responses", "Unauthorized") or {"content": 1}))
pin("Error response is the Error schema as JSON", get(common, "components", "responses", "Error", "content", "application/json", "schema") == {"$ref": "#/components/schemas/Error"})

# common.json: security and the channel header.
pin("token is an HTTP bearer JWT scheme", get(common, "components", "securitySchemes", "token") == {"type": "http", "scheme": "bearer", "bearerFormat": "JWT"})
pin("basic is an HTTP basic scheme", get(common, "components", "securitySchemes", "basic") == {"type": "http", "scheme": "basic"})
channel = get(common, "components", "parameters", "Channel") or {}
pin("Channel is the X-OcuDocket-Channel header", channel.get("name") == "X-OcuDocket-Channel" and channel.get("in") == "header")
pin("Channel is optional", channel.get("required") is False)
pin("Channel allows exactly screen and mcp", get(channel, "schema", "enum") == ["screen", "mcp"])

# common.json: the shared schemas.
schemas = get(common, "components", "schemas") or {}
pin("the schemas are Envelope, Error, Figure, Instant and TokenPair", sorted(schemas) == ["Envelope", "Error", "Figure", "Instant", "TokenPair"])
envelope = schemas.get("Envelope") or {}
pin("Envelope requires asOf, asOfText, dataset, stateVersion and data", envelope.get("required") == ["asOf", "asOfText", "dataset", "stateVersion", "data"])
pin("Envelope has those properties and no other", sorted(envelope.get("properties", {})) == ["asOf", "asOfText", "data", "dataset", "stateVersion"] and envelope.get("additionalProperties") is False)
pin("Envelope asOf is a date", get(envelope, "properties", "asOf") == {"type": "string", "format": "date"})
error = schemas.get("Error") or {}
pin("Error is exactly code and message", error.get("required") == ["code", "message"] and sorted(error.get("properties", {})) == ["code", "message"] and error.get("additionalProperties") is False)
pin("Error code is the code list", get(error, "properties", "code") == {"$ref": "codes.json"})
figure = schemas.get("Figure") or {}
pin("Figure is exactly text and value", figure.get("required") == ["text", "value"] and sorted(figure.get("properties", {})) == ["text", "value"] and figure.get("additionalProperties") is False)
instant = schemas.get("Instant") or {}
pattern = instant.get("pattern", "(")
try:
    regex = re.compile(pattern)
    pin("Instant accepts a UTC instant with Z", bool(regex.search("2026-12-11T14:05:00Z")))
    pin("Instant refuses an instant with no Z, an offset or a date alone", not any(regex.search(s) for s in ("2026-12-11T14:05:00", "2026-12-11T14:05:00+02:00", "2026-12-11")))
except re.error:
    pin("Instant pattern compiles", False)
token_pair = schemas.get("TokenPair") or {}
pin("TokenPair is x-platform with the platform's five fields", token_pair.get("x-platform") is True and token_pair.get("required") == ["access_token", "refresh_token", "sub", "iat", "exp"])

# status.json.
operation = get(status, "paths", "/v1/status", "get") or {}
pin("status holds only /v1/status", list(status.get("paths", {})) == ["/v1/status"] and list(status["paths"]["/v1/status"]) == ["get"])
pin("the status call is getStatus", operation.get("operationId") == "getStatus")
samples = [s.get("source") or "" for s in operation.get("x-codeSamples", []) if isinstance(s, dict)]
pin("getStatus carries its example call with HTTP Basic", any(s.startswith("curl -s -u sam:ocudocket ") and s.endswith("/ocudocket/api/v1/status") for s in samples))
ok = get(operation, "responses", "200", "content", "application/json", "schema", "allOf") or []
pin("200 is the Envelope with data as StatusPayload", len(ok) == 2 and ok[0] == {"$ref": "common.json#/components/schemas/Envelope"} and get(ok[1], "properties", "data") == {"$ref": "#/components/schemas/StatusPayload"})
pin("200 requires data, so the generated getStatus type holds it", len(ok) == 2 and get(ok[1], "required") == ["data"])
pin("401 is the bare Unauthorized", get(operation, "responses", "401") == {"$ref": "common.json#/components/responses/Unauthorized"})
pin("default is the Error response", get(operation, "responses", "default") == {"$ref": "common.json#/components/responses/Error"})
payload = get(status, "components", "schemas", "StatusPayload") or {}
fields = ["stateVersion", "capturedAt", "resetNumber", "restoredAt", "startsFreshAt", "changesStopped", "serverTime", "features"]
pin("StatusPayload requires its eight fields", payload.get("required") == fields)
pin("StatusPayload has those fields and no other", sorted(payload.get("properties", {})) == sorted(fields) and payload.get("additionalProperties") is False)
properties = payload.get("properties", {})
nullable = [{"$ref": "common.json#/components/schemas/Instant"}, {"type": "null"}]
for name in ("capturedAt", "restoredAt", "startsFreshAt"):
    pin(name + " is an Instant or null", get(properties, name, "oneOf") == nullable)
pin("serverTime is an Instant", get(properties, "serverTime") == {"$ref": "common.json#/components/schemas/Instant"})
pin("resetNumber is an integer", get(properties, "resetNumber", "type") == "integer")
pin("changesStopped is a boolean", get(properties, "changesStopped", "type") == "boolean")
pin("features is an array of strings", get(properties, "features", "type") == "array" and get(properties, "features", "items", "type") == "string")

# codes.json.
pin("codes is JSON Schema 2020-12", codes.get("$schema") == "https://json-schema.org/draft/2020-12/schema")
listed = {entry.get("const"): entry.get("x-http-status") for entry in codes.get("oneOf", [])}
pin("the codes and their statuses", listed == {"not-found": 404, "not-open": 409, "changes-stopped": 409, "not-ready": 409, "unknown-part": 404, "invalid-date": 400,
                                               "invalid-minimum-days": 400, "not-built": 501, "internal": 500, "no-outcome": 503, "invalid-request": 400})
pin("not-open is the one code for a press on anything not open", sum(1 for e in codes.get("oneOf", []) if "not open" in e.get("description", "")) == 1 and listed.get("not-open") == 409)

for problem in problems:
    print("pin: " + problem)
sys.exit(1 if problems else 0)
PY

out=$(python3 "$tmp/pins.py" "$root/contract" 2>&1)
rc=$?
if [ "$rc" -eq 0 ]; then pass "the repository's contract holds every pin"; else fail "the repository's contract breaks a pin: $out"; fi

base=$tmp/base
mkdir -p "$base"
cp "$root"/contract/*.json "$base/"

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
  out=$(python3 "$tmp/pins.py" "$dir" 2>&1)
  rc=$?
  if [ "$rc" -eq 1 ] && printf '%s\n' "$out" | grep -qF "pin: $expect"; then pass "$name: '$expect'"; else fail "$name: rc $rc, wanted 'pin: $expect': $out"; fi
  rm -rf "$dir"
}

mutant "the channel header loses mcp" "Channel allows exactly screen and mcp" "edit common.json '\"screen\", \"mcp\"' '\"screen\"'"
mutant "refresh stops requiring grant_type" "refresh requires grant_type and refresh_token" "edit common.json '\"required\": [\"grant_type\", \"refresh_token\"]' '\"required\": [\"refresh_token\"]'"
mutant "the basic scheme is gone" "basic is an HTTP basic scheme" "edit common.json '\"scheme\": \"basic\"' '\"scheme\": \"digest\"'"
mutant "the envelope loses asOfText as a required field" "Envelope requires asOf, asOfText, dataset, stateVersion and data" "edit common.json '[\"asOf\", \"asOfText\", \"dataset\"' '[\"asOf\", \"dataset\"'"
mutant "the instant pattern loses its Z" "Instant accepts a UTC instant with Z" "edit common.json '{2}:[0-9]{2}Z\$' '{2}:[0-9]{2}\$'"
mutant "the unauthorized response gets a body" "Unauthorized has no body" "edit common.json '\"description\": \"A refused sign-in' '\"content\": {}, \"description\": \"A refused sign-in'"
mutant "logout drops its Bearer token" "logout takes the access token as a Bearer token" "edit common.json '\"token\": []
          }
        ],
        \"responses\"' '\"basic\": []
          }
        ],
        \"responses\"'"
mutant "the status payload allows extra fields" "StatusPayload has those fields and no other" "edit status.json '\"additionalProperties\": false' '\"additionalProperties\": true'"
mutant "the status payload drops a field from required" "StatusPayload requires its eight fields" "edit status.json '\"serverTime\", \"features\"]' '\"serverTime\"]'"
mutant "the not-open code is renamed" "the codes and their statuses" "edit codes.json '\"const\": \"not-open\"' '\"const\": \"not-opened\"'"
mutant "the status answer stops requiring data" "200 requires data, so the generated getStatus type holds it" "edit status.json '\"required\": [\"data\"],' ''"
mutant "the status operation is renamed" "the status call is getStatus" "edit status.json '\"operationId\": \"getStatus\"' '\"operationId\": \"status\"'"

[ "$fails" -eq 0 ]
