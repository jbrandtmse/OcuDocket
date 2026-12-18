#!/usr/bin/env bash
# Tier 1, hermetic: what contract/decisions.json, strip.json, log.json and settings.json say about the step 2a calls. Copies
# contract/, ci/contract.py and src/OcuDocket/Flow/Press.cls into a temporary folder and pins
#   (a) the ten operations (operationId, method, path), each file holding exactly its own paths, the envelope around each answer,
#       and that the bundle holds the ten paths;
#   (b) at least one example of each operation's 200 answer, each passing `ci/contract.py validate`; every request body example
#       passing `validate-schema`; and a request example on each of the three press operations;
#   (c) synthetic values through the validator: a settled decision with rows, a failed decision without its cause, an option label
#       best, outcome refused in a press answer, amountShown as a number or as "5", a job state settled, a log result failed and an
#       Approve body without optionId are each refused with their own FAIL line (path and keyword); what must pass passes (an item
#       fact with its two counts, a press answer with a moved figure, a decision with a week table, a failed job without rows, a
#       later group), and the three optional fields of the rows block: hideLabel on a rows link and on a week table, chasedAt on a
#       row (an instant without its Z is refused; none of the three is required);
#   (d) in every example: the first group is today; an option has a reason exactly when its labels hold recommended; asksFirst is
#       false on every leave-as-is option and every null amount; rows start with one total row, each row has one cell for each
#       column, and every left-out row is last and has a note;
#   (e) every example call is one curl command with HTTP Basic that names exactly its own path, and a press names its method and
#       sends its body with -d;
#   (f) no operation of the four files sets security (the platform's sign-in applies), strip.json takes its Warning from
#       humidity.json, and the bundle's Warning is humidity.json's;
#   (g) no-outcome is 503, and its description names the value of Deadline in Press.cls and the gateway's 60 seconds, and says
#       that the message and the screen say that the outcome is not known yet; common.error.no-outcome in Text/Common.cls is the
#       owner's text, "Not known yet. The action has not finished, and it may still be applied.".
# Then one mutant per area of the files, on a temporary copy, goes red with the named pin. Needs bash and python3.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/ocd-step-2a.XXXXXX") || exit 1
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
problems = []
CONTRACT = os.path.join(folder, "ci", "contract.py")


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


files = {name + ".json": load(name + ".json") for name in ("decisions", "strip", "log", "settings")}
JSON = "application/json"

# (a) the ten operations.
wanted = {
    "decisions.json": {
        "/v1/decisions": ("get", "listDecisions"),
        "/v1/decisions/{uid}": ("get", "getDecision"),
        "/v1/decisions/{uid}/rows": ("get", "getDecisionRows"),
        "/v1/decisions/{uid}/approve": ("post", "approveDecision"),
    },
    "strip.json": {
        "/v1/strip": ("get", "getStrip"),
        "/v1/strip/{uid}/rows": ("get", "getJobRows"),
        "/v1/strip/{uid}/confirm": ("post", "confirmJob"),
    },
    "log.json": {"/v1/log": ("get", "listLogEntries")},
    "settings.json": {"/v1/settings": ("get", "listSettings"), "/v1/settings/minimum-days": ("put", "changeMinimumDays")},
}
bodies = {"approveDecision": "ApproveRequest", "confirmJob": "ConfirmRequest", "changeMinimumDays": "MinimumDaysChange"}
for name, paths in wanted.items():
    doc = files[name]
    pin(name + " holds exactly its paths", sorted(doc.get("paths", {})) == sorted(paths))
    for path, (method, op_id) in paths.items():
        item = get(doc, "paths", path) or {}
        pin(path + " is a " + method.upper() + " and nothing else", list(item) == [method])
        op = item.get(method) or {}
        pin(path + " is " + op_id, op.get("operationId") == op_id)
        allof = get(op, "responses", "200", "content", JSON, "schema", "allOf") or []
        pin(path + " answers the Envelope with its data required", len(allof) == 2 and allof[0] == {"$ref": "common.json#/components/schemas/Envelope"} and get(allof[1], "required") == ["data"])
        pin(path + " has a 401 and a default response by reference",
            get(op, "responses", "401") == {"$ref": "common.json#/components/responses/Unauthorized"} and get(op, "responses", "default") == {"$ref": "common.json#/components/responses/Error"})
        if op_id in bodies:
            pin(op_id + " has a required JSON body of " + bodies[op_id], get(op, "requestBody", "required") is True and get(op, "requestBody", "content", JSON, "schema") == {"$ref": "#/components/schemas/" + bodies[op_id]})
        else:
            pin(op_id + " has no body", "requestBody" not in op)
        if "{uid}" in path:
            pin(op_id + " takes the uid in the path", [(p.get("name"), p.get("in"), p.get("required")) for p in op.get("parameters", [])] == [("uid", "path", True)])
        else:
            pin(op_id + " takes no parameter", "parameters" not in op)

bundle_file = os.path.join(folder, "bundle.json")
made = subprocess.run([sys.executable, "-I", CONTRACT, "bundle", bundle_file, folder], capture_output=True, text=True)
pin("the contract bundles", made.returncode == 0)
bundled = {}
if made.returncode == 0:
    with open(bundle_file, encoding="utf-8") as handle:
        bundled = json.load(handle)
for paths in wanted.values():
    for path in paths:
        pin("the bundle holds " + path, path in bundled.get("paths", {}))

# (b) the examples, through the validator.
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
    """True only when the validator refused with a FAIL line holding every part, so that a crash, a contract that does not check
    or a refusal for another reason is not read as this refusal."""
    code, lines = result
    return code == 1 and any(all(part in line for part in parts) for line in lines)


def holds(result):
    return result[0] == 0


all_examples = []
for name, paths in wanted.items():
    for path, (method, op_id) in paths.items():
        op = get(files[name], "paths", path, method) or {}
        found = get(op, "responses", "200", "content", JSON, "examples") or {}
        pin(op_id + " has at least one 200 example", len(found) >= 1)
        for key, example in found.items():
            all_examples.append((op_id, key, example.get("value")))
            pin("the 200 example %s of %s validates" % (key, op_id), holds(answer(name, op_id, example.get("value"))))
        sent = get(op, "requestBody", "content", JSON, "examples") or {}
        if op_id in bodies:
            pin(op_id + " has a request example", len(sent) >= 1)
        for key, example in sent.items():
            all_examples.append((op_id, key, example.get("value")))
            pin("the request example %s of %s validates" % (key, op_id), holds(schema_value(name, bodies[op_id], example.get("value"))))

# (c) synthetic values.
def figure(text):
    return {"text": text, "value": text}


def example_of(op_id, key):
    for found_op, found_key, value in all_examples:
        if found_op == op_id and found_key == key:
            return copy.deepcopy(value)
    return {}


def with_data(op_id, key, change):
    value = example_of(op_id, key)
    change(value.get("data"))
    return value


settled = with_data("getDecision", "settled", lambda d: d.update(rows={"label": "See the lines", "path": "/ocudocket/api/v1/decisions/x/rows"}))
pin("a settled decision with rows is refused", refused(answer("decisions.json", "getDecision", settled), "FAIL $.data: oneOf:", "additionalProperties"))
failed = with_data("getDecision", "failed", lambda d: d.pop("cause"))
pin("a failed decision without its cause is refused", refused(answer("decisions.json", "getDecision", failed), "FAIL $.data: oneOf:", "required the field is missing"))
opened = with_data("getDecision", "open", lambda d: d.update(state="settled"))
pin("an open decision that says settled is refused", refused(answer("decisions.json", "getDecision", opened), "FAIL $.data: oneOf:"))

option = example_of("getDecision", "open")["data"]["options"][0]
pin("an option label best is refused", refused(schema_value("decisions.json", "Option", dict(option, labels=["best"])), "FAIL $.labels[0]: enum:"))
pin("an option without its stated effect is refused", refused(schema_value("decisions.json", "Option", {k: v for k, v in option.items() if k != "effect"}), "FAIL $.effect: required:"))
refused_answer = with_data("approveDecision", "applied", lambda d: d.update(outcome="refused"))
pin("outcome refused in a press answer is refused", refused(answer("decisions.json", "approveDecision", refused_answer), "FAIL $.data.outcome: enum:"))
request = example_of("approveDecision", "cancel")
pin("amountShown as a number is refused", refused(schema_value("decisions.json", "ApproveRequest", dict(request, amountShown=343457.5)), "FAIL $.amountShown: oneOf:", "type expected string"))
pin("amountShown as 5 is refused", refused(schema_value("decisions.json", "ApproveRequest", dict(request, amountShown="5")), "FAIL $.amountShown: oneOf:", "pattern"))
pin("an Approve body without optionId is refused", refused(schema_value("decisions.json", "ApproveRequest", {"amountShown": "5.00"}), "FAIL $.optionId: required:"))
pin("an Approve body that states no amount (null) validates", holds(schema_value("decisions.json", "ApproveRequest", {"optionId": "keep", "amountShown": None})))
job = example_of("getStrip", "fresh-must-ship")["data"]["jobs"][0]
pin("a job state settled is refused", refused(schema_value("strip.json", "Job", dict(job, state="settled")), "FAIL $.state: enum:"))
pin("a failed job without rows validates", holds(schema_value("strip.json", "Job", dict(job, state="failed", cause="action", rows=None, confirm=False, asksFirst=False, failure="A sentence."))))
log = example_of("listLogEntries", "newest-first")
log["data"][0]["result"] = "failed"
pin("a log result failed is refused", refused(answer("log.json", "listLogEntries", log), "FAIL $.data[0].result: enum:"))

counts = {"share": figure("63.7%"), "count": figure("186"), "total": figure("292")}
pin("an item fact with its two counts validates", holds(schema_value("decisions.json", "ItemFact", {"sentence": "A sentence.", "counts": counts, "notes": []})))
pin("an item fact whose counts lack the total is refused", refused(schema_value("decisions.json", "ItemFact", {"sentence": "A sentence.", "counts": {"share": figure("1"), "count": figure("1")}, "notes": []}), "FAIL $.counts.total: required:"))
pin("a press answer with a moved figure validates", holds(schema_value("decisions.json", "PressAnswer", dict(example_of("approveDecision", "applied")["data"], moved=[{"id": "a-kpi", "figure": figure("1")}]))))
week = {"label": "See supply against need by week", "columns": ["Supply", "Need"], "weeks": [{"week": "2030-01-07", "weekText": "Monday, January 7", "cells": [figure("1"), figure("2")]}]}
pin("a decision with a week table validates", holds(answer("decisions.json", "getDecision", with_data("getDecision", "open", lambda d: d.update(weeks=week)))))
pin("a rows link with its hide words validates", holds(schema_value("decisions.json", "RowsLink", {"label": "See the lines", "hideLabel": "Hide the lines", "path": "/ocudocket/api/v1/decisions/x/rows"})))
pin("a week table with its hide words validates", holds(answer("decisions.json", "getDecision", with_data("getDecision", "open", lambda d: d.update(weeks=dict(week, hideLabel="Hide supply against need by week"))))))
rows_row = example_of("getDecisionRows", "stop-buying")["data"]["rows"][1]
pin("a row with chasedAt validates", holds(schema_value("decisions.json", "Row", dict(rows_row, chasedAt="2026-12-10T15:20:00Z"))))
pin("a row whose chasedAt has no Z is refused", refused(schema_value("decisions.json", "Row", dict(rows_row, chasedAt="2026-12-10T15:20:00")), "FAIL $.chasedAt: pattern"))
pin("hideLabel and chasedAt stay optional", all(name not in get(files["decisions.json"], "components", "schemas", schema, "required") for schema, name in (("RowsLink", "hideLabel"), ("WeekTable", "hideLabel"), ("Row", "chasedAt"))))
later = with_data("listDecisions", "fresh-must-ship", lambda d: d["groups"].append({"id": "later", "name": "Later", "decisions": []}))
pin("a list with a later group validates", holds(answer("decisions.json", "listDecisions", later)))
other = with_data("listDecisions", "fresh-must-ship", lambda d: d["groups"].append({"id": "never", "name": "Never", "decisions": []}))
pin("a group id outside the list is refused", refused(answer("decisions.json", "listDecisions", other), "FAIL $.data.groups[2].id: enum:"))
pin("a Setting whose choices carry no days is refused", refused(schema_value("settings.json", "MinimumDaysChoice", {"text": "21 days", "saves": "Nothing", "shelfLifeLeft": "17 days", "current": True}), "FAIL $.days: required:"))
pin("a minimum days change as a string is refused", refused(schema_value("settings.json", "MinimumDaysChange", {"oldValue": "21", "newValue": 14}), "FAIL $.oldValue: type:"))

# (d) rules every example keeps.
def walk(node, visit):
    if isinstance(node, dict):
        visit(node)
        for value in node.values():
            walk(value, visit)
    elif isinstance(node, list):
        for value in node:
            walk(value, visit)


seen = {"options": 0, "groups": 0, "rows": 0, "left-out": 0}


def rules(op_id, key):
    def visit(node):
        if "labels" in node and "asksFirst" in node and "agreeLabel" in node and "productNumber" in node:
            seen["options"] += 1
            pin("%s/%s: an option has a reason exactly when its labels hold recommended" % (op_id, key), ("reason" in node) == ("recommended" in node["labels"]))
            pin("%s/%s: a leave-as-is option or a null amount does not ask first" % (op_id, key), not (("leave-as-is" in node["labels"] or node["amount"] is None) and node["asksFirst"]))
            pin("%s/%s: an option that asks first has an amount" % (op_id, key), not (node["asksFirst"] and node["amount"] is None))
        if "confirm" in node and "asksFirst" in node:
            pin("%s/%s: a job with no amount does not ask first" % (op_id, key), not (node["amount"] is None and node["asksFirst"]))
        if isinstance(node.get("groups"), list) and node["groups"] and "noneLeft" in node:
            seen["groups"] += 1
            pin("%s/%s: the first group is today" % (op_id, key), node["groups"][0].get("id") == "today")
            pin("%s/%s: the groups are in the order today, this-week, later" % (op_id, key), [g.get("id") for g in node["groups"]] == [i for i in ("today", "this-week", "later") if i in [g.get("id") for g in node["groups"]]])
        if "columns" in node and isinstance(node.get("rows"), list) and "asOf" in node:
            seen["rows"] += 1
            kinds = [row.get("kind") for row in node["rows"]]
            pin("%s/%s: rows start with one total row" % (op_id, key), kinds[:1] == ["total"] and kinds.count("total") == 1)
            pin("%s/%s: every row has one cell for each column" % (op_id, key), all(len(row.get("cells", [])) == len(node["columns"]) for row in node["rows"]))
            left = [i for i, kind in enumerate(kinds) if kind == "left-out"]
            seen["left-out"] += len(left)
            pin("%s/%s: every left-out row is last" % (op_id, key), left == list(range(len(kinds) - len(left), len(kinds))))
            pin("%s/%s: a left-out row has a note and no other row has one" % (op_id, key), all(("note" in row) == (row.get("kind") == "left-out") for row in node["rows"]))
    return visit


for op_id, key, value in all_examples:
    walk(value, rules(op_id, key))
pin("the examples hold options, groups, rows and a left-out row to check", all(seen[k] > 0 for k in seen))

# (e) the example calls.
for name, paths in wanted.items():
    for path, (method, op_id) in paths.items():
        samples = get(files[name], "paths", path, method, "x-codeSamples") or []
        pin(path + " has one example call", len(samples) == 1)
        for sample in samples:
            source = sample.get("source", "")
            pin(path + " example is a curl command with HTTP Basic", source.startswith("curl -s -u sam:ocudocket "))
            pin(path + " example is one command", not re.search(r"[\n;|&]", source))
            pattern = re.escape("/ocudocket/api" + path).replace(re.escape("{uid}"), r"[a-z0-9_-]+")
            pin(path + " example names its own path", re.search(pattern + r"(?![\w/-])", source) is not None)
            if method == "get":
                pin(path + " example has no method or body", " -X " not in source and " -d " not in source)
            else:
                pin(path + " example names its method and sends its body", (" -X " + method.upper() + " ") in source and " -d '" in source)

# (f) the platform's sign-in, and the one Warning.
for name, paths in wanted.items():
    for path, (method, op_id) in paths.items():
        pin(op_id + " does not set security", "security" not in (get(files[name], "paths", path, method) or {"security": 1}))
    pin(name + " does not set security at its top", "security" not in files[name])
warning_ref = get(files["strip.json"], "components", "schemas", "Strip", "properties", "warnings", "items")
pin("strip.json takes its Warning from humidity.json", warning_ref == {"$ref": "humidity.json#/components/schemas/Warning"})
pin("strip.json does not declare a Warning", "Warning" not in (get(files["strip.json"], "components", "schemas") or {}))
humidity_warning = get(load("humidity.json"), "components", "schemas", "Warning")
internal = json.loads(json.dumps(humidity_warning).replace('"common.json#', '"#'))
pin("the bundle's Warning is humidity.json's", humidity_warning is not None and get(bundled, "components", "schemas", "Warning") == internal)
for schema in ("Rows", "PressAnswer", "EffectLine", "ItemFact"):
    pin("%s is declared once, in decisions.json" % schema, [n for n, d in files.items() if schema in (get(d, "components", "schemas") or {})] == ["decisions.json"])

# (g) no-outcome and the press deadline.
codes = load("codes.json")
listed = {entry.get("const"): entry for entry in codes.get("oneOf", [])}
press = text_of("src/OcuDocket/Flow/Press.cls")
deadline = re.search(r"^Parameter Deadline = (\d+);", press, re.M)
pin("Press.cls declares its Deadline in whole seconds", deadline is not None)
pin("no-outcome is 503", get(listed, "no-outcome", "x-http-status") == 503)
description = get(listed, "no-outcome", "description") or ""
pin("the no-outcome description names the Deadline of Press.cls", deadline is not None and re.search(r"\b%s seconds\b" % deadline.group(1), description) is not None and "Deadline" in description)
pin("the no-outcome description names the gateway's 60 seconds", re.search(r"\b60 seconds\b", description) is not None)
pin("the no-outcome description says that the message and the screen say the outcome is not known yet", "The message and the screen say that the outcome is not known yet." in description)
common = text_of("src/OcuDocket/Text/Common.cls")
message = re.search(r'"common\.error\.no-outcome": "([^"]*)"', common)
pin("common.error.no-outcome is the owner's not-known-yet text", message is not None and message.group(1) == "Not known yet. The action has not finished, and it may still be applied.")
pin("invalid-request is 400", get(listed, "invalid-request", "x-http-status") == 400)

for problem in problems:
    print("pin: " + problem)
sys.exit(1 if problems else 0)
PY

base=$tmp/base
mkdir -p "$base/contract" "$base/ci" "$base/src/OcuDocket/Flow" "$base/src/OcuDocket/Text"
cp "$root"/contract/*.json "$base/contract/"
cp "$root/ci/contract.py" "$base/ci/"
cp "$root/src/OcuDocket/Flow/Press.cls" "$base/src/OcuDocket/Flow/"
cp "$root/src/OcuDocket/Text/Common.cls" "$base/src/OcuDocket/Text/"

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

# jedit <file> <python statements>: loads the JSON file as d, runs the statements and writes it back. ex(d, path, method, name) is
# the data of the named 200 example.
jedit() {
  python3 - "$1" "$2" <<'PY'
import json
import sys
path, code = sys.argv[1:3]
with open(path, encoding="utf-8") as handle:
    d = json.load(handle)


def ex(d, path, method, name):
    return d["paths"][path][method]["responses"]["200"]["content"]["application/json"]["examples"][name]["value"]["data"]


exec(code)
with open(path, "w", encoding="utf-8", newline="\n") as handle:
    json.dump(d, handle, indent=2)
PY
}

out=$(python3 -I "$tmp/pins.py" "$base" 2>&1)
rc=$?
if [ "$rc" -eq 0 ]; then pass "the repository's step 2a contract holds every pin"; else fail "the repository breaks a pin: $out"; fi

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

mutant "a settled decision may carry rows" "a settled decision with rows is refused" "edit contract/decisions.json '\"chosenOption\": {' '\"rows\": {\"\$ref\": \"#/components/schemas/RowsLink\"}, \"chosenOption\": {'"
mutant "a failed decision no longer requires its cause" "a failed decision without its cause is refused" "edit contract/decisions.json '\"required\": [\"uid\", \"kind\", \"subject\", \"state\", \"issueUid\", \"listedAt\", \"title\", \"deadline\", \"deadlineText\", \"dueToday\", \"moneyAtRisk\", \"facts\", \"options\", \"cause\", \"failure\"]' '\"required\": [\"uid\", \"kind\", \"subject\", \"state\", \"issueUid\", \"listedAt\", \"title\", \"deadline\", \"deadlineText\", \"dueToday\", \"moneyAtRisk\", \"facts\", \"options\", \"failure\"]'"
mutant "an option label best is allowed" "an option label best is refused" "edit contract/decisions.json '\"enum\": [\"recommended\", \"cautious\", \"leave-as-is\"]' '\"enum\": [\"recommended\", \"cautious\", \"leave-as-is\", \"best\"]'"
mutant "a press answer may say refused" "outcome refused in a press answer is refused" "edit contract/decisions.json '\"enum\": [\"applied\", \"failed\"]' '\"enum\": [\"applied\", \"failed\", \"refused\"]'"
mutant "amountShown may be a number" "amountShown as a number is refused" "jedit contract/decisions.json 'd[\"components\"][\"schemas\"][\"ApproveRequest\"][\"properties\"][\"amountShown\"][\"oneOf\"][0] = {\"type\": \"number\"}'"
mutant "amountShown has no pattern" "amountShown as 5 is refused" "edit contract/decisions.json '\"pattern\": \"^[0-9]+\\\\.[0-9]{2}\$\"' '\"description\": \"any text\"'"
mutant "an Approve body does not require optionId" "an Approve body without optionId is refused" "edit contract/decisions.json '\"required\": [\"optionId\", \"amountShown\"]' '\"required\": [\"amountShown\"]'"
mutant "a job may be settled" "a job state settled is refused" "edit contract/strip.json 'enum\": [\"open\", \"confirmed\", \"failed\"]' 'enum\": [\"open\", \"confirmed\", \"failed\", \"settled\"]'"
mutant "a log result may be failed" "a log result failed is refused" "edit contract/log.json '\"enum\": [\"done\", \"not-done\"]' '\"enum\": [\"done\", \"not-done\", \"failed\"]'"
mutant "an example option loses its reason" "getDecision/open: an option has a reason exactly when its labels hold recommended" "jedit contract/decisions.json 'del ex(d, \"/v1/decisions/{uid}\", \"get\", \"open\")[\"options\"][0][\"reason\"]'"
mutant "an example's first group is not today" "listDecisions/fresh-must-ship: the first group is today" "jedit contract/decisions.json 'ex(d, \"/v1/decisions\", \"get\", \"fresh-must-ship\")[\"groups\"][0][\"id\"] = \"later\"'"
mutant "a leave-as-is example option asks first" "getDecision/open: a leave-as-is option or a null amount does not ask first" "jedit contract/decisions.json 'ex(d, \"/v1/decisions/{uid}\", \"get\", \"open\")[\"options\"][2][\"asksFirst\"] = True'"
mutant "a left-out row loses its note" "getJobRows/expired-stock: a left-out row has a note and no other row has one" "edit contract/strip.json '\"note\": \"Packaging' '\"remark\": \"Packaging'"
mutant "the rows do not start with the total" "getDecisionRows/stop-buying: rows start with one total row" "jedit contract/decisions.json 'ex(d, \"/v1/decisions/{uid}/rows\", \"get\", \"stop-buying\")[\"rows\"][0][\"kind\"] = \"row\"'"
mutant "a row loses its chasedAt field" "a row with chasedAt validates" "jedit contract/decisions.json 'del d[\"components\"][\"schemas\"][\"Row\"][\"properties\"][\"chasedAt\"]'"
mutant "a rows link requires its hide words" "hideLabel and chasedAt stay optional" "edit contract/decisions.json '\"required\": [\"label\", \"path\"]' '\"required\": [\"label\", \"hideLabel\", \"path\"]'"
mutant "an operation answers without the Envelope" "/v1/log answers the Envelope with its data required" "edit contract/log.json '\"\$ref\": \"common.json#/components/schemas/Envelope\"' '\"\$ref\": \"common.json#/components/schemas/Error\"'"
mutant "an operation loses its sign-in answer" "/v1/log has a 401 and a default response by reference" "edit contract/log.json '\"\$ref\": \"common.json#/components/responses/Unauthorized\"' '\"\$ref\": \"common.json#/components/responses/Error\"'"
mutant "a strip path is renamed" "the bundle holds /v1/strip/{uid}/confirm" "edit contract/strip.json '\"/v1/strip/{uid}/confirm\"' '\"/v1/strip/{uid}/confirmation\"'"
mutant "approveDecision is renamed" "/v1/decisions/{uid}/approve is approveDecision" "edit contract/decisions.json '\"operationId\": \"approveDecision\"' '\"operationId\": \"approve\"'"
mutant "approveDecision's body is optional" "approveDecision has a required JSON body of ApproveRequest" "edit contract/decisions.json '\"requestBody\": {
          \"required\": true' '\"requestBody\": {
          \"required\": false'"
mutant "an example value is invalid (amountShown a number)" "the request example cancel of approveDecision validates" "edit contract/decisions.json '\"amountShown\": \"343457.50\"' '\"amountShown\": 343457.50'"
mutant "a press loses its request example" "approveDecision has a request example" "jedit contract/decisions.json 'del d[\"paths\"][\"/v1/decisions/{uid}/approve\"][\"post\"][\"requestBody\"][\"content\"][\"application/json\"][\"examples\"]'"
mutant "an operation sets security" "listLogEntries does not set security" "edit contract/log.json '\"operationId\": \"listLogEntries\"' '\"security\": [], \"operationId\": \"listLogEntries\"'" 
mutant "an example call loses its method" "/v1/settings/minimum-days example names its method and sends its body" "edit contract/settings.json 'curl -s -u sam:ocudocket -X PUT' 'curl -s -u sam:ocudocket -X POST'"
mutant "an example call loses HTTP Basic" "/v1/log example is a curl command with HTTP Basic" "edit contract/log.json 'curl -s -u sam:ocudocket http' 'curl -s http'"
mutant "an example call names another path" "/v1/strip example names its own path" "edit contract/strip.json 'ocudocket/api/v1/strip\"' 'ocudocket/api/v1/strips\"'"
mutant "strip.json declares its own Warning" "strip.json takes its Warning from humidity.json" "edit contract/strip.json '\"\$ref\": \"humidity.json#/components/schemas/Warning\"' '\"\$ref\": \"#/components/schemas/Job\"'"
mutant "no-outcome is not 503" "no-outcome is 503" "edit contract/codes.json '\"x-http-status\": 503' '\"x-http-status\": 500'"
mutant "the no-outcome description loses its last sentence" "the no-outcome description says that the message and the screen say the outcome is not known yet" "edit contract/codes.json 'The message and the screen say that the outcome is not known yet.' 'The screen says that the outcome is not known yet.'"
mutant "the no-outcome message is the old text" "common.error.no-outcome is the owner's not-known-yet text" "edit src/OcuDocket/Text/Common.cls 'Not known yet. The action has not finished, and it may still be applied.' 'OcuDocket could not load or do that. The decision log shows whether your action was applied.'"
mutant "the press deadline changes" "the no-outcome description names the Deadline of Press.cls" "edit src/OcuDocket/Flow/Press.cls 'Parameter Deadline = 50;' 'Parameter Deadline = 55;'"

[ "$fails" -eq 0 ]
