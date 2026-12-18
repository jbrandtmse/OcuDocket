#!/usr/bin/env python3
"""Checks and bundles the API contract in contract/ (Python standard library only).

  ci/contract.py check [root]               lint the contract; one line per finding; exit 1 when there is any
  ci/contract.py bundle <out-file> [root]   write one OpenAPI document with every external $ref made internal
  ci/contract.py validate <contract-file> <operationId> <http-status> <answer.json> [root]
                                            check an answer against the schema the contract gives that operation's response
  ci/contract.py validate-schema <contract-file> <schema-name> <value.json> [root]
                                            check a value against a schema the contract file declares in components.schemas

root is the folder that holds contract/ and src/ (default: this repository). validate bundles the contract, takes the operation
from the file's paths, takes the response's application/json schema (a response reference followed) and prints PASS, or one
FAIL <json-path>: <keyword>: <detail> line per difference (exit 1). Supported schema keywords: $ref, type (object, array, string,
integer, number, boolean, null), required, properties, additionalProperties (true or false), items, oneOf (exactly one), allOf,
enum, const, pattern and format (date, date-time). validate-schema takes the schema by name instead of by operation, from the
contract file's own components.schemas (bundled, so its references resolve); it prints the same lines. description, summary,
title, examples and x-* keys are annotations. Any other keyword is a FAIL, never skipped.
"""
import datetime
import json
import os
import re
import sys

KEBAB = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
CAMEL = re.compile(r"^[a-z][a-zA-Z0-9]*$")
PATH_PARAM = re.compile(r"^\{[a-z][a-zA-Z0-9]*\}$")
METHODS = ("get", "put", "post", "delete", "options", "head", "patch", "trace")
COMMON = "common.json"
CODES = "codes.json"
WRITER = os.path.join("src", "OcuDocket", "Api", "ErrorWriter.cls")
DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def load_files(contract_dir, findings):
    """The parsed contract files as {name: document}."""
    docs = {}
    names = sorted(n for n in os.listdir(contract_dir) if n.endswith(".json") and n != "ocudocket-api.json")
    for name in names:
        try:
            with open(os.path.join(contract_dir, name), encoding="utf-8") as handle:
                docs[name] = json.load(handle)
        except (OSError, ValueError) as exc:
            findings.append("contract/%s: does not parse: %s" % (name, exc))
    return docs


def resolve_pointer(doc, fragment):
    """The node a JSON pointer fragment (without the leading #) names, or raises KeyError."""
    node = doc
    if fragment in ("", "/"):
        return node
    for part in fragment.lstrip("/").split("/"):
        part = part.replace("~1", "/").replace("~0", "~")
        if isinstance(node, list):
            node = node[int(part)]
        else:
            node = node[part]
    return node


def walk(node, visit, path=()):
    """Calls visit(node, path) for every dict in the tree."""
    if isinstance(node, dict):
        visit(node, path)
        for key, value in node.items():
            walk(value, visit, path + (key,))
    elif isinstance(node, list):
        for index, value in enumerate(node):
            walk(value, visit, path + (index,))


def check_refs(docs, findings, label=lambda name: "contract/" + name):
    for name, doc in docs.items():
        def visit(node, path, name=name):
            ref = node.get("$ref")
            if not isinstance(ref, str):
                return
            target_file, _, fragment = ref.partition("#")
            target = name if target_file == "" else target_file
            if target not in docs:
                findings.append("%s: $ref %s names a file that does not exist" % (label(name), ref))
                return
            try:
                resolve_pointer(docs[target], fragment)
            except (KeyError, IndexError, ValueError):
                findings.append("%s: $ref %s does not resolve" % (label(name), ref))
        walk(doc, visit)


def check_properties(name, doc, findings):
    def visit(node, path, platform):
        if node.get("x-platform") is True and name == COMMON:
            platform = True
        for key, value in node.items():
            if key == "properties" and isinstance(value, dict) and not platform:
                for prop in value:
                    if not CAMEL.match(prop):
                        findings.append("contract/%s: property %s is not camelCase" % (name, prop))
            if isinstance(value, dict):
                visit(value, path + (key,), platform)
            elif isinstance(value, list):
                for item in value:
                    if isinstance(item, dict):
                        visit(item, path + (key,), platform)
    visit(doc, (), False)


def check_paths(name, doc, findings):
    paths = doc.get("paths") or {}
    for path, item in paths.items():
        platform = name == COMMON and isinstance(item, dict) and item.get("x-platform") is True
        if name == COMMON:
            if not platform and not path.startswith("/v1/"):
                findings.append("contract/%s: path %s is outside /v1/ and is not x-platform" % (name, path))
        else:
            if not path.startswith("/v1/"):
                findings.append("contract/%s: path %s is outside /v1/" % (name, path))
            else:
                area = name[: -len(".json")]
                base = "/v1/" + area
                if path != base and not path.startswith(base + "/"):
                    findings.append("contract/%s: path %s is not under %s" % (name, path, base))
        for segment in [s for s in path.split("/") if s != ""]:
            if not (KEBAB.match(segment) or PATH_PARAM.match(segment)):
                findings.append("contract/%s: path %s has the segment %s, which is not kebab-case or {camelCase}" % (name, path, segment))


def check_operations(name, doc, operation_ids, findings):
    for path, item in (doc.get("paths") or {}).items():
        if not isinstance(item, dict):
            continue
        platform = name == COMMON and item.get("x-platform") is True
        for method in METHODS:
            op = item.get(method)
            if not isinstance(op, dict):
                continue
            where = "contract/%s: %s %s" % (name, method.upper(), path)
            op_id = op.get("operationId")
            if not isinstance(op_id, str) or op_id == "":
                findings.append("%s has no operationId" % where)
            elif op_id in operation_ids:
                findings.append("%s repeats the operationId %s" % (where, op_id))
            else:
                operation_ids.add(op_id)
            if platform:
                continue
            responses = op.get("responses") or {}
            twoxx = [code for code in responses if str(code).startswith("2")]
            if not twoxx:
                findings.append("%s has no 2xx response" % where)
            for code in twoxx:
                if not re.search(r"#/components/schemas/Envelope\"", json.dumps(responses[code])):
                    findings.append("%s: the %s response does not use Envelope" % (where, code))
            if "401" not in responses:
                findings.append("%s has no 401 response" % where)
            if "default" not in responses:
                findings.append("%s has no default response" % where)


def codes_of(doc):
    return [entry for entry in (doc.get("oneOf") or []) if isinstance(entry, dict)]


def check_codes(doc, findings):
    seen = set()
    for entry in codes_of(doc):
        code = entry.get("const")
        if not isinstance(code, str) or not KEBAB.match(code):
            findings.append("contract/%s: the code %r is not kebab-case" % (CODES, code))
            continue
        if code in seen:
            findings.append("contract/%s: the code %s is listed twice" % (CODES, code))
        seen.add(code)
        if not entry.get("description"):
            findings.append("contract/%s: the code %s has no description" % (CODES, code))
        if not isinstance(entry.get("x-http-status"), int) or isinstance(entry.get("x-http-status"), bool):
            findings.append("contract/%s: the code %s has no x-http-status" % (CODES, code))


def xdata(text, name):
    """The body of the XData block `name` in a class source, or None."""
    lines = text.split("\n")
    for index, line in enumerate(lines):
        if re.match(r"^XData\s+%s\b" % re.escape(name), line):
            if index + 1 >= len(lines) or lines[index + 1].rstrip() != "{":
                return None
            body = []
            for inner in lines[index + 2:]:
                if inner.rstrip() == "}":
                    return "\n".join(body)
                body.append(inner)
            return None
    return None


def check_writer(root, codes_doc, findings):
    path = os.path.join(root, WRITER)
    try:
        with open(path, encoding="utf-8") as handle:
            body = xdata(handle.read(), "Codes")
    except OSError:
        findings.append("%s: not found" % WRITER)
        return
    try:
        held = json.loads(body) if body is not None else None
    except ValueError:
        held = None
    if not isinstance(held, dict):
        findings.append("%s: the XData Codes is missing or does not parse" % WRITER)
        return
    listed = {entry.get("const"): entry.get("x-http-status") for entry in codes_of(codes_doc)}
    if held != listed:
        findings.append("%s: the XData Codes %s differs from contract/%s %s" % (WRITER, json.dumps(held, sort_keys=True), CODES, json.dumps(listed, sort_keys=True)))


def check_contract(root, with_writer=True):
    """The list of findings for the contract under root."""
    findings = []
    contract_dir = os.path.join(root, "contract")
    if not os.path.isdir(contract_dir):
        return ["contract/: not found"]
    docs = load_files(contract_dir, findings)
    for required in (COMMON, CODES):
        if required not in docs and not any(required in f for f in findings):
            findings.append("contract/%s: not found" % required)
    operation_ids = set()
    for name, doc in docs.items():
        if name == CODES:
            check_codes(doc, findings)
            continue
        if not isinstance(doc, dict) or not str(doc.get("openapi", "")).startswith("3.1"):
            findings.append("contract/%s: is not openapi 3.1.x" % name)
            continue
        check_paths(name, doc, findings)
        check_properties(name, doc, findings)
        check_operations(name, doc, operation_ids, findings)
    check_refs(docs, findings)
    if with_writer and CODES in docs:
        check_writer(root, docs[CODES], findings)
    return findings


# ---------------------------------------------------------------------------------------------------------------------
def rewrite_refs(node, own_name):
    """A copy of the node with every external $ref made internal."""
    if isinstance(node, dict):
        copy = {}
        for key, value in node.items():
            if key == "$ref" and isinstance(value, str):
                target_file, _, fragment = value.partition("#")
                if target_file == CODES:
                    value = "#/components/schemas/ErrorCode" + ("" if fragment in ("", "/") else fragment)
                elif target_file != "":
                    value = "#" + fragment
                copy[key] = value
            else:
                copy[key] = rewrite_refs(value, own_name)
        return copy
    if isinstance(node, list):
        return [rewrite_refs(item, own_name) for item in node]
    return node


def bundle_contract(root):
    """(document, findings): the one OpenAPI document of every contract file."""
    findings = check_contract(root, with_writer=False)
    if findings:
        return None, findings
    contract_dir = os.path.join(root, "contract")
    docs = load_files(contract_dir, findings)
    common = docs[COMMON]
    out = {
        "openapi": common["openapi"],
        "info": common["info"],
        "servers": common.get("servers", []),
        "security": common.get("security", []),
        "paths": {},
        "components": {},
    }
    codes = {k: v for k, v in docs[CODES].items() if k != "$schema"}
    out["components"]["schemas"] = {"ErrorCode": codes}
    for name in [COMMON] + sorted(n for n in docs if n not in (COMMON, CODES)):
        doc = rewrite_refs(docs[name], name)
        for path, item in doc.get("paths", {}).items():
            if path in out["paths"]:
                findings.append("bundle: the path %s is in two files" % path)
            out["paths"][path] = item
        for kind, entries in doc.get("components", {}).items():
            target = out["components"].setdefault(kind, {})
            for key, value in entries.items():
                if key in target and target[key] != value:
                    findings.append("bundle: components.%s.%s is defined twice" % (kind, key))
                target[key] = value
    return out, findings


def check_bundle(document):
    findings = []

    def visit(node, path):
        ref = node.get("$ref")
        if isinstance(ref, str) and not ref.startswith("#"):
            findings.append("bundle: external $ref %s" % ref)
    walk(document, visit)
    check_refs({"bundle": document}, findings, label=lambda name: name)
    return findings


# ---------------------------------------------------------------------------------------------------------------------
ANNOTATIONS = ("description", "summary", "title", "examples")
FORMATS = ("date", "date-time")
DATE_TIME = re.compile(r"[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]+)?(Z|[+-][0-9]{2}:[0-9]{2})")


def is_type(value, name):
    if name == "object":
        return isinstance(value, dict)
    if name == "array":
        return isinstance(value, list)
    if name == "string":
        return isinstance(value, str)
    if name == "boolean":
        return isinstance(value, bool)
    if name == "null":
        return value is None
    if name == "integer":
        return isinstance(value, int) and not isinstance(value, bool)
    if name == "number":
        return isinstance(value, (int, float)) and not isinstance(value, bool)
    return None


def same_json(left, right):
    """JSON equality: a boolean never equals a number, and the members of arrays and objects are compared the same way."""
    if isinstance(left, bool) or isinstance(right, bool):
        return isinstance(left, bool) and isinstance(right, bool) and left == right
    if isinstance(left, list) and isinstance(right, list):
        return len(left) == len(right) and all(same_json(a, b) for a, b in zip(left, right))
    if isinstance(left, dict) and isinstance(right, dict):
        return left.keys() == right.keys() and all(same_json(left[k], right[k]) for k in left)
    return left == right


def ecma_end(pattern):
    """The pattern with its final $ matching only at the very end, as in ECMA-262 (Python's $ also matches before a final newline)."""
    return pattern[:-1] + r"\Z" if pattern.endswith("$") and not pattern.endswith("\\$") else pattern


def schema_problem(finding):
    """Whether a finding is about the schema itself (a keyword, type, format, reference or setting the validator cannot read)."""
    _, keyword, detail = finding
    return (keyword == "schema" or detail == "the validator does not know this keyword" or detail.endswith("does not resolve")
            or detail.startswith(("unknown type ", "unknown format ", "only true or false")))


def valid_format(value, name):
    try:
        if name == "date":
            return re.fullmatch(r"[0-9]{4}-[0-9]{2}-[0-9]{2}", value) is not None and bool(datetime.date(*[int(p) for p in value.split("-")]))
        return DATE_TIME.fullmatch(value) is not None and bool(datetime.datetime(*[int(p) for p in re.split(r"[-T:]", value[:19])]))
    except (ValueError, TypeError):
        return False


def validate_node(document, schema, value, path, out):
    """Appends one (path, keyword, detail) for each difference between the value and the schema."""
    if not isinstance(schema, dict):
        out.append((path, "schema", "a schema is not an object"))
        return
    for key in schema:
        if key in ANNOTATIONS or key.startswith("x-"):
            continue
        if key not in ("$ref", "type", "required", "properties", "additionalProperties", "items", "oneOf", "allOf", "enum", "const", "pattern", "format"):
            out.append((path, key, "the validator does not know this keyword"))
    if "$ref" in schema:
        ref = schema["$ref"]
        try:
            if not isinstance(ref, str) or not ref.startswith("#"):
                raise KeyError(ref)
            target = resolve_pointer(document, ref[1:])
        except (KeyError, IndexError, ValueError):
            out.append((path, "$ref", "%s does not resolve" % ref))
        else:
            validate_node(document, target, value, path, out)
    if "type" in schema:
        names = schema["type"] if isinstance(schema["type"], list) else [schema["type"]]
        kinds = [is_type(value, name) for name in names]
        if None in kinds:
            out.append((path, "type", "unknown type %s" % json.dumps(schema["type"])))
        elif not any(kinds):
            out.append((path, "type", "expected %s, found %s" % (" or ".join(names), json.dumps(value)[:60])))
    if "enum" in schema and not any(same_json(value, each) for each in schema["enum"]):
        out.append((path, "enum", "%s is not one of %s" % (json.dumps(value)[:60], json.dumps(schema["enum"]))))
    if "const" in schema and not same_json(value, schema["const"]):
        out.append((path, "const", "%s is not %s" % (json.dumps(value)[:60], json.dumps(schema["const"]))))
    if "pattern" in schema and isinstance(value, str) and re.search(ecma_end(schema["pattern"]), value) is None:
        out.append((path, "pattern", "%s does not match %s" % (json.dumps(value), schema["pattern"])))
    if "format" in schema and schema["format"] not in FORMATS:
        out.append((path, "format", "unknown format %s" % schema["format"]))
    elif "format" in schema and isinstance(value, str) and not valid_format(value, schema["format"]):
        out.append((path, "format", "%s is not a %s" % (json.dumps(value), schema["format"])))
    if isinstance(value, dict):
        for name in schema.get("required", []):
            if name not in value:
                out.append((path + "." + name, "required", "the field is missing"))
        properties = schema.get("properties", {})
        for name, sub in properties.items():
            if name in value:
                validate_node(document, sub, value[name], path + "." + name, out)
        extra = schema.get("additionalProperties", True)
        if extra is False:
            for name in value:
                if name not in properties:
                    out.append((path + "." + name, "additionalProperties", "the field is not allowed"))
        elif extra is not True:
            out.append((path, "additionalProperties", "only true or false is supported"))
    if isinstance(value, list) and "items" in schema:
        for index, item in enumerate(value):
            validate_node(document, schema["items"], item, "%s[%d]" % (path, index), out)
    for sub in schema.get("allOf", []):
        validate_node(document, sub, value, path, out)
    if "oneOf" in schema:
        held = 0
        reasons = []
        for sub in schema["oneOf"]:
            found = []
            validate_node(document, sub, value, path, found)
            out.extend(each for each in found if schema_problem(each))
            if not found:
                held += 1
            else:
                reasons.append("%s %s" % (found[0][1], found[0][2]))
        if held != 1:
            detail = "%d of %d branches hold for %s, not exactly 1" % (held, len(schema["oneOf"]), json.dumps(value)[:60])
            out.append((path, "oneOf", detail + ("" if held else " (" + "; ".join(reasons) + ")")))


def contract_path(contract_file, root):
    """The contract file named on the command line: under root, else under root/contract, else as given."""
    for candidate in (os.path.join(root, contract_file), os.path.join(root, "contract", contract_file), contract_file):
        if os.path.isfile(candidate):
            return candidate
    return None


def response_schema(document, own, operation_id, status):
    """(schema, problem): the application/json schema of the response of the operation that the contract file `own` declares."""
    for path, item in (own.get("paths") or {}).items():
        for method in METHODS:
            op = (item or {}).get(method)
            if isinstance(op, dict) and op.get("operationId") == operation_id:
                bundled = ((document.get("paths") or {}).get(path) or {}).get(method) or {}
                response = (bundled.get("responses") or {}).get(str(status))
                if response is None:
                    return None, "%s has no %s response" % (operation_id, status)
                if "$ref" in response:
                    try:
                        response = resolve_pointer(document, response["$ref"][1:])
                    except (KeyError, IndexError, ValueError):
                        return None, "the response reference %s does not resolve" % response["$ref"]
                schema = ((response.get("content") or {}).get("application/json") or {}).get("schema")
                if schema is None:
                    return None, "%s %s has no application/json schema" % (operation_id, status)
                return schema, None
    return None, "the contract file has no operation %s" % operation_id


def contract_and_own(contract_file, root):
    """(document, own, problem): the bundled contract and the contract file named, or a "$: contract: ..." line. A bundle that
    reports a finding (a schema or path defined in two files) is a problem, so no value is checked against another file's schema."""
    document, findings = bundle_contract(root)
    if document is None or findings:
        return None, None, "$: contract: the contract does not check: %s" % "; ".join(findings)
    found = contract_path(contract_file, root)
    try:
        with open(found or "", encoding="utf-8") as handle:
            return document, json.load(handle), None
    except (OSError, ValueError):
        return None, None, "$: contract: the contract file %s does not read" % contract_file


def validate_answer(contract_file, operation_id, status, answer_file, root):
    """The list of "<json-path>: <keyword>: <detail>" lines; empty when the answer holds."""
    document, own, problem = contract_and_own(contract_file, root)
    if problem:
        return [problem]
    schema, problem = response_schema(document, own, operation_id, status)
    if problem:
        return ["$: operation: %s" % problem]
    try:
        with open(answer_file, encoding="utf-8") as handle:
            answer = json.load(handle)
    except (OSError, ValueError) as exc:
        return ["$: json: the answer does not parse: %s" % exc]
    out = []
    validate_node(document, schema, answer, "$", out)
    return ["%s: %s: %s" % line for line in out]


def validate_schema(contract_file, schema_name, value_file, root):
    """The list of "<json-path>: <keyword>: <detail>" lines; empty when the value holds the named schema of the contract file."""
    document, own, problem = contract_and_own(contract_file, root)
    if problem:
        return [problem]
    if schema_name not in ((own.get("components") or {}).get("schemas") or {}):
        return ["$: schema: the contract file %s declares no schema %s" % (contract_file, schema_name)]
    try:
        with open(value_file, encoding="utf-8") as handle:
            value = json.load(handle)
    except (OSError, ValueError) as exc:
        return ["$: json: the value does not parse: %s" % exc]
    out = []
    validate_node(document, {"$ref": "#/components/schemas/" + schema_name}, value, "$", out)
    return ["%s: %s: %s" % line for line in out]


def report(lines):
    """Prints PASS (exit 0), or one FAIL line for each difference (exit 1)."""
    for line in lines:
        print("FAIL " + line)
    if lines:
        return 1
    print("PASS")
    return 0


def main(argv):
    if len(argv) >= 2 and argv[1] == "check" and len(argv) <= 3:
        root = argv[2] if len(argv) == 3 else DEFAULT_ROOT
        findings = check_contract(root)
        for line in findings:
            print(line)
        if findings:
            return 1
        print("contract: ok")
        return 0
    if len(argv) >= 3 and argv[1] == "bundle" and len(argv) <= 4:
        out_file = argv[2]
        root = argv[3] if len(argv) == 4 else DEFAULT_ROOT
        document, findings = bundle_contract(root)
        if document is not None:
            findings += check_bundle(document)
        for line in findings:
            print(line)
        if findings:
            return 1
        with open(out_file, "w", encoding="utf-8", newline="\n") as handle:
            json.dump(document, handle, indent=2, sort_keys=True, ensure_ascii=True)
            handle.write("\n")
        print("contract: bundle written to " + os.path.basename(out_file))
        return 0
    if len(argv) in (6, 7) and argv[1] == "validate":
        root = os.path.abspath(argv[6]) if len(argv) == 7 else DEFAULT_ROOT
        return report(validate_answer(argv[2], argv[3], argv[4], argv[5], root))
    if len(argv) in (5, 6) and argv[1] == "validate-schema":
        root = os.path.abspath(argv[5]) if len(argv) == 6 else DEFAULT_ROOT
        return report(validate_schema(argv[2], argv[3], argv[4], root))
    print("usage: ci/contract.py check [root] | bundle <out-file> [root] | validate <contract-file> <operationId> <http-status> <answer.json> [root] | validate-schema <contract-file> <schema-name> <value.json> [root]", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
