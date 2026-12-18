#!/usr/bin/env bash
# Tier 1, no daemon (Story 18.11, DW-393): the proxy's chart-data rule (demo/caddy/Caddyfile, the @recorded expression of the
# @supersetdata handle), read as the pattern it is and run in Python (the same pattern language as Caddy's Go regexps, an end anchor
# read as the end of the text), against demo/superset-queries.json:
#   - the file holds the six requests of the report (the filter's values, each of the three charts, and the two charts a picked
#     supplier asks again), each a path with its query and a body, the supplier values marked as the one variable (twice in a picked
#     chart's body: the query's own filter and its copy in the form data);
#   - the rule has one alternative for each request (each tests the body first, so that the body is always read), and each alternative is the recorded text with every character escaped, the
#     supplier values being the one open part (a JSON array of JSON strings);
#   - every recorded request matches its own alternative and no other, with one supplier, several, and a name that holds escapes;
#   - near misses match nothing: a column-only body on the report's dataset, another chart id, another dataset id, an extra column,
#     metric, row limit, WHERE or HAVING text, csv or xlsx as the result format, a form-encoded body, the right body with whitespace
#     added, a query string that differs, and supplier values that are not a JSON array of JSON strings.
# Needs bash and python3. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root" || exit 1

python3 -I - demo/caddy/Caddyfile demo/superset-queries.json <<'PY'
import copy
import json
import re
import sys
from urllib.parse import quote

caddy_file, queries_file = sys.argv[1:3]
text = open(caddy_file).read()
fails = 0


def say(ok, what):
    global fails
    if not ok:
        fails += 1
    print(("PASS " if ok else "FAIL ") + what)


MARK = "<suppliers>"
SUPPLIERS = r'\[("([^"\\\x27]|\\[^\x27])*"(,"([^"\\\x27]|\\[^\x27])*")*)\]'
ORDER = ["filter-values", "ranked", "weekly", "table", "weekly-picked", "table-picked"]


def escaped(literal):
    out = []
    for ch in literal:
        if ch == "'":
            out.append(r"\x27")
        elif ch in "\\.+*?()|[]{}^$":
            out.append("\\" + ch)
        else:
            out.append(ch)
    return "".join(out)


# --- the recorded file ---
data = json.load(open(queries_file))
requests = data["requests"]
say(data.get("suppliers") == MARK, "the file names the one variable: the supplier values are marked %s" % MARK)
say([r["name"] for r in requests] == ORDER, "the file holds the six recorded requests, in order: %s" % ", ".join(r["name"] for r in requests))
say(all(set(r) == {"name", "path", "body"} for r in requests), "each request is a name, a path with its query and a body")
say(all(r["path"].startswith("/api/v1/chart/data") for r in requests), "each request is a call to /api/v1/chart/data")
say([r["name"] for r in requests if MARK in r["body"]] == ["weekly-picked", "table-picked"], "only the two requests a picked supplier asks again hold the marker")
say(all(r["body"].count(MARK) in (0, 2) for r in requests), "a request with the marker holds it twice: the supplier filter of the query and its copy in the form data")
sample = {r["name"]: r["body"].replace(MARK, '["Sample Supplier"]') for r in requests}
roundtrip = all(json.dumps(json.loads(b), separators=(",", ":"), ensure_ascii=False) == b for b in sample.values())
say(roundtrip, "each body is compact JSON as the browser sends it (no whitespace outside strings)")

# --- the rule, read from the Caddyfile ---
block = re.search(r"handle @supersetdata \{\n(.*?)\n\t\}\n", text, re.S)
say(block is not None, "the @supersetdata handle is read from the Caddyfile")
if block is None:
    sys.exit(1)
rule = re.search(r"@recorded expression `(.*?)`", block.group(1), re.S)
say(rule is not None, "the handle holds the @recorded expression")
if rule is None:
    sys.exit(1)
alts = [(q, p) for p, q in re.findall(r"\(\{http\.request\.body\}\.matches\(r'([^']*)'\) && \{http\.request\.uri\.query\} == '([^']*)'\)", rule.group(1))]
say(len(alts) == len(requests), "the rule has %d alternatives, one for each recorded request" % len(requests))
joined = " || ".join("({http.request.body}.matches(r'%s') && {http.request.uri.query} == '%s')" % (p, q) for q, p in alts)
say(re.sub(r"\s+", " ", rule.group(1)).strip() == joined, "the rule is those alternatives joined by ||, and nothing else")
say(all(p.startswith("^") and p.endswith("$") for _q, p in alts), "each body pattern is anchored at both ends")
say(all(p.count(SUPPLIERS) == r["body"].count(MARK) for (_q, p), r in zip(alts, requests)), "the supplier pattern appears in each alternative as often as the marker in its request, and nowhere else")
exact = []
for (query, pattern), r in zip(alts, requests):
    want = "^" + SUPPLIERS.join(escaped(part) for part in r["body"].split(MARK)) + "$"
    exact.append(query == r["path"].partition("?")[2] and pattern == want)
say(all(exact) and len(exact) == len(requests), "each alternative is its request's query and its body, every character escaped, the supplier values the one open part")
say(all(re.fullmatch(r"[A-Za-z0-9_%&=]*", q) is not None for q, _p in alts), "each query string is plain text with no quote or pattern character")
rules = [(q, re.compile(p[1:-1])) for q, p in alts]


def matched(path, body):
    """The names of the requests whose alternative this call matches (the query string is compared as text, the body as the pattern)."""
    query = path.partition("?")[2]
    return [requests[i]["name"] for i, (q, rx) in enumerate(rules) if q == query and rx.fullmatch(body)]


# --- every recorded request matches its own alternative and no other ---
for r in requests:
    for label, supplier in (("one supplier", '["Prairie Crunch Snacks"]'), ("two suppliers", '["A","B"]'), ("a name with escapes", '["Say \\"hi\\" \\\\ \\u00e9"]')):
        body = r["body"].replace(MARK, supplier)
        got = matched(r["path"], body)
        if MARK not in r["body"] and label != "one supplier":
            continue
        say(got == [r["name"]], "recorded request %s%s matches its own alternative only%s" % (r["name"], "" if MARK not in r["body"] else " with " + label, "" if got == [r["name"]] else " (got %s)" % got))

# --- near misses ---
misses = []


def edit(name, change, supplier='["Prairie Crunch Snacks"]'):
    r = next(x for x in requests if x["name"] == name)
    doc = json.loads(r["body"].replace(MARK, supplier))
    change(doc)
    return r["path"], json.dumps(doc, separators=(",", ":"), ensure_ascii=False)


def miss(label, path, body):
    misses.append((label, path, body))


for r in requests:
    n = r["name"]
    base = r["body"].replace(MARK, '["Prairie Crunch Snacks"]')
    miss("%s: whitespace added at the end" % n, r["path"], base + " ")
    miss("%s: whitespace added at the start" % n, r["path"], " " + base)
    miss("%s: a newline at the end" % n, r["path"], base + "\n")
    miss("%s: whitespace after the first comma" % n, r["path"], base.replace(",", ", ", 1))
    miss("%s: an empty body" % n, r["path"], "")
    miss("%s: a form-encoded body" % n, r["path"], "form_data=" + quote(base))
    miss("%s: the query string removed" % n if "?" in r["path"] else "%s: a query string added" % n, r["path"].partition("?")[0] if "?" in r["path"] else r["path"] + "?dashboard_id=1", base)
    if "dashboard_id=1" in r["path"]:
        miss("%s: another dashboard id in the query string" % n, r["path"].replace("dashboard_id=1", "dashboard_id=2"), base)
    miss("%s: a trailing parameter in the query string" % n, r["path"] + ("&" if "?" in r["path"] else "?") + "a=b", base)
    miss("%s: a second copy of the body" % n, r["path"], base + base)
    other = next(x for x in requests if x["name"] != n and MARK not in x["body"] and x["path"] != r["path"])
    miss("%s: the body of %s under this query string" % (n, other["name"]), r["path"], other["body"])
    path, body = edit(n, lambda d: d["queries"][0].update({"extras": {"where": "1=1", "having": ""}}))
    miss("%s: WHERE text" % n, path, body)
    path, body = edit(n, lambda d: d["queries"][0].update({"extras": {"where": "", "having": "COUNT(*) > 0"}}))
    miss("%s: HAVING text" % n, path, body)
    path, body = edit(n, lambda d: d.update({"result_format": "csv"}))
    miss("%s: csv as the result format" % n, path, body)
    path, body = edit(n, lambda d: d.update({"result_format": "xlsx"}))
    miss("%s: xlsx as the result format" % n, path, body)
    path, body = edit(n, lambda d: d.update({"result_type": "samples"}))
    miss("%s: another result type" % n, path, body)
    path, body = edit(n, lambda d: d["datasource"].update({"id": 2}))
    miss("%s: another dataset id" % n, path, body)
    path, body = edit(n, lambda d: d["datasource"].update({"type": "query"}))
    miss("%s: a datasource that is not a table" % n, path, body)
    path, body = edit(n, lambda d: d["queries"][0]["columns"].append("daysLate") if isinstance(d["queries"][0].get("columns"), list) else None)
    miss("%s: an extra column" % n, path, body)
    path, body = edit(n, lambda d: d["queries"][0].setdefault("metrics", []).append("COUNT(*)"))
    miss("%s: an extra metric" % n, path, body)
    path, body = edit(n, lambda d: d["queries"][0].update({"row_limit": d["queries"][0].get("row_limit", 0) + 1}))
    miss("%s: another row limit" % n, path, body)
    path, body = edit(n, lambda d: d["queries"][0]["filters"].append({"col": "supplier", "op": "IN", "val": ["x"]}))
    miss("%s: an extra filter" % n, path, body)
    path, body = edit(n, lambda d: d["queries"].append(copy.deepcopy(d["queries"][0])))
    miss("%s: a second query" % n, path, body)
    path, body = edit(n, lambda d: d["form_data"].update({"slice_id": 99}) if "slice_id" in d["form_data"] else d["form_data"].update({"native_filter_id": "NATIVE_FILTER-other"}))
    miss("%s: another chart or filter id in the form data" % n, path, body)
    miss("%s: another chart id in the query string" % n if "slice_id" in r["path"] else "%s: a slice id in the query string" % n, r["path"].replace("%3A1%7D", "%3A9%7D").replace("%3A2%7D", "%3A9%7D").replace("%3A3%7D", "%3A9%7D") if "slice_id" in r["path"] else r["path"] + "?form_data=%7B%22slice_id%22%3A9%7D", base)

# the report's own queries, stripped to names only (a column-only body on the report's dataset)
for cols in (["supplier"], ["supplier", "purchaseOrder"], ["daysLate"]):
    column_only = json.dumps({"datasource": {"id": 1, "type": "table"}, "force": False, "queries": [{"columns": cols, "metrics": [], "row_limit": 10}], "result_format": "json", "result_type": "full"}, separators=(",", ":"))
    for r in requests:
        miss("a column-only query on the report's dataset (%s) under the query string of %s" % (",".join(cols), r["name"]), r["path"], column_only)
miss("a column-only query on the report's dataset, with spaces, under no query string", "/api/v1/chart/data", json.dumps({"datasource": {"id": 1, "type": "table"}, "queries": [{"columns": ["supplier"]}]}))
miss("an empty JSON object", "/api/v1/chart/data", "{}")

# supplier values that are not a JSON array of JSON strings
for label, value in (
    ("an empty array", "[]"), ("a number", "[1]"), ("a null", "[null]"), ("an object", '[{"a":"b"}]'), ("a nested array", '[["a"]]'), ("a bare string", '"a"'),
    ("an unclosed array", '["a"'), ("a space after the comma", '["a", "b"]'), ("a space inside the array", '[ "a"]'), ("an unterminated string", '["a]'),
    ("a closing bracket and more keys", '["a"],"extras":{"where":"1=1"},"z":["b"]'), ("a string with a raw quote and a key", '["a","extras":"x"]'),
    ("a trailing comma", '["a",]'), ("an apostrophe in a string", '["it\'s"]'), ("an escaped apostrophe", '["it\\\'s"]'), ("a lone backslash at the end", '["a\\"]'),
):
    for name in ("weekly-picked", "table-picked"):
        r = next(x for x in requests if x["name"] == name)
        miss("%s: supplier values that are %s" % (name, label), r["path"], r["body"].replace(MARK, value))

bad = [(label, matched(path, body)) for label, path, body in misses if matched(path, body)]
say(len(misses) > 150, "%d near misses are tried" % len(misses))
say(not bad, "no near miss matches any alternative%s" % ("" if not bad else ": %s" % bad[:5]))
families = {
    "column-only": [m for m in misses if "column-only" in m[0] or "empty JSON" in m[0]],
    "another id": [m for m in misses if "another" in m[0] and " id" in m[0]],
    "extra column, metric, row limit, filter or query": [m for m in misses if " extra " in m[0] or "another row limit" in m[0] or "second query" in m[0]],
    "WHERE, HAVING, csv, xlsx": [m for m in misses if "WHERE" in m[0] or "HAVING" in m[0] or "csv" in m[0] or "xlsx" in m[0]],
    "form-encoded and whitespace": [m for m in misses if "form-encoded" in m[0] or "whitespace" in m[0] or "newline" in m[0]],
    "supplier values": [m for m in misses if "supplier values" in m[0]],
}
for family, rows in families.items():
    stray = [label for label, path, body in rows if matched(path, body)]
    say(bool(rows) and not stray, "the %s family: %d near misses, none matched%s" % (family, len(rows), "" if not stray else " (matched: %s)" % stray[:3]))

sys.exit(1 if fails else 0)
PY
