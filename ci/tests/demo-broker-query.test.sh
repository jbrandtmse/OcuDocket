#!/usr/bin/env bash
# Tier 1, no daemon (Story 18.11, DW-74): the proxy's rule on the viewer's broker. demo/caddy/Caddyfile imports the snippet
# demo/caddy/broker-states.caddy, which demo/broker-states.py writes from demo/broker-states.json (the request states that the seven
# widgets of the dashboard and the IRIS BI user portal were measured to send). The rule is read as the expression it is and run in Python (the same
# pattern language as Caddy's Go regexps, the end of the text read as \Z). Pins:
#   - the snippet is what the generator writes, and the Caddyfile imports it and uses it in the @broker handle after the body cap,
#     with the refuse snippet for everything else;
#   - the rule is three clauses, the body first: the whole body is one recorded state, no query string, the content type
#     application/x-www-form-urlencoded exactly;
#   - the states file: twenty-one kinds (the dashboard's four calls and eight refreshes, one for each of the seven widgets and a second
#     for the on-time widget's state after a click on the chart's empty area, and the portal's nine: five
#     refreshes of its panels, one of its folder list and three calls), the field order, known slot names, and the cube names of the
#     five cubes that the seven widgets of the product's dashboard use (src/OcuDocket/BI/Dashboards.cls), each widget's query a
#     literal of its own refresh kinds and of no other kind, and the status, slicer, item and format calls naming the same seven
#     query keys, one for each widget's query;
#   - samples of every kind pass, every value of every list in a kind passes, the portal's search box text is pinned to its empty value,
#     and each slot passes at its two ends of length and fails just outside them;
#   - every change of a sample (a literal changed, a value outside a slot or list, a field left out, empty, doubled or moved, one more
#     field, a statement added) answers no, and every element of the page's state, changed in turn, answers no except the ones the
#     state lets vary (a session token, a number, a message);
#   - a request with a query string or another content type answers no whatever the body.
# Needs bash and python3. Prints one PASS or FAIL line per case.
set -u

root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root" || exit 1

python3 -I - "$root" <<'PY'
import importlib.util
import json
import os
import random
import re
import subprocess
import sys

root = sys.argv[1]
spec = importlib.util.spec_from_file_location("lib", os.path.join(root, "ci", "tests", "demo-broker-states-lib.py"))
lib = importlib.util.module_from_spec(spec)
spec.loader.exec_module(lib)
G = lib.G
fails = 0


def say(ok, what):
    global fails
    if not ok:
        fails += 1
    print(("PASS " if ok else "FAIL ") + what)


caddy = open(os.path.join(root, "demo", "caddy", "Caddyfile")).read()
snippet = open(os.path.join(root, "demo", "caddy", "broker-states.caddy")).read()
kinds = G.load()

# --- the snippet and the Caddyfile ---
say(snippet == G.snippet(), "demo/caddy/broker-states.caddy is what demo/broker-states.py writes from demo/broker-states.json")
cli = subprocess.run([sys.executable, "-I", os.path.join(root, "demo", "broker-states.py"), "snippet"], capture_output=True, text=True)
say(cli.returncode == 0 and cli.stdout == snippet, "the generator's snippet command prints the file")
say(len(re.findall(r"^import broker-states\.caddy$", caddy, re.M)) == 1, "the Caddyfile imports broker-states.caddy once, at the top level")
block = re.search(r"\thandle @broker \{\n(.*?)\n\t\}\n", caddy, re.S)
body_text = block.group(1) if block else ""
say(bool(block), "the Caddyfile has the @broker handle")
cap = body_text.find("max_size 64KiB")
use = body_text.find("import brokerstates")
up = body_text.find("import viewerupstream")
say(0 <= cap < use < up, "in the @broker handle the body cap comes first, then the imported matcher, then the upstream")
say(bool(re.search(r"handle @ownquery \{\n\s*import viewerupstream\n\s*\}\n\s*handle \{\n\s*import refuse\n\s*\}", body_text)),
    "a request that passes the matcher goes to the instance, and every other answers with the refuse snippet (404, refused, no-store)")
say("@broker {\n\t\tmethod POST\n\t\tpath_regexp broker" in caddy, "the @broker matcher is the POST of the broker's path")
say(snippet.count("(brokerstates) {") == 1 and snippet.count("@ownquery expression `") == 1, "the snippet defines the matcher @ownquery once, as an expression")

# --- the rule, read ---
m = re.search(r"@ownquery expression `\n(.*?)\n\t`", snippet, re.S)
expr = m.group(1) if m else ""
clauses = [c.strip() for c in expr.split("\n")]
say(len(clauses) == 3, "the rule is three clauses")
first = re.fullmatch(r"\{http\.request\.body\}\.matches\(r'(.*)'\)", clauses[0]) if len(clauses) == 3 else None
say(bool(first) and first.group(1) == G.pattern(), "the first clause is the whole body against the generator's pattern, so the body is read first")
say(len(clauses) == 3 and clauses[1] == "&& {http.request.uri.query} == ''", "the second clause is an empty query string")
say(len(clauses) == 3 and clauses[2] == "&& {http.request.header.Content-Type} == 'application/x-www-form-urlencoded'", "the third clause is the content type application/x-www-form-urlencoded, exactly")
pattern = G.pattern()
say(pattern.startswith("^(?:") and pattern.endswith(")$"), "the pattern is anchored at both ends")
say("'" not in pattern and "`" not in pattern, "the pattern holds no quote or backtick (it sits in a raw string inside backticks)")
say(not re.search(r"\{\$|\{[A-Za-z]", pattern.replace("{128}", "")), "the pattern holds no text that the Caddyfile or the expression would read as a placeholder")

# --- the states file ---
say(len(kinds) == 21 and len({k["name"] for k in kinds}) == 21, "the states file has twenty-one kinds with twenty-one names")
say(sum(k["name"].startswith("call-") for k in kinds) == 4 and sum(k["name"].startswith("refresh-") for k in kinds) == 8, "four calls and eight refreshes of the dashboard (seven widgets, the on-time widget twice)")
say(sum(k["name"].startswith("portal-") for k in kinds) == 9 and sum(k["name"].startswith("portal-refresh-") for k in kinds) == 5
    and sum(k["name"].startswith("portal-folders-") for k in kinds) == 1 and sum(k["name"].startswith("portal-call-") for k in kinds) == 3,
    "nine kinds of the portal: five refreshes of its panels, one of its folder list and three calls")
order = ["WARGC", "WEVENT"] + ["WARG_%d" % i for i in range(1, 11)]
say(all([key for key, _ in k["fields"]] == order for k in kinds), "every kind has the fields in the order the viewer sends them")
used = {p["slot"] for k in kinds for _, ps in k["fields"] for p in ps if isinstance(p, dict) and "slot" in p}
say(used <= set(G.SLOTS), "every slot a kind uses is one the generator knows")
say(len({dict((key, "".join(p for p in ps if isinstance(p, str))) for key, ps in k["fields"])["WARG_1"] for k in kinds if k["name"].startswith("refresh-")}) == 7,
    "the eight refreshes name seven different widgets")
say(len({dict((key, "".join(p for p in ps if isinstance(p, str))) for key, ps in k["fields"])["WARG_1"] for k in kinds if k["name"].startswith("portal-refresh-")}) == 5,
    "the five refreshes of the portal name five different panels")
# The states file is the recorded one: for each kind the number of its literal parts and of its slots, and a digest of its literal text
# (the recorded values, the lists of values) and of the places of its slots. A change of a recorded value, or a recorded value turned into a
# slot, is a change of what the proxy lets through: it is made here on purpose, after the dashboards were measured again.
PINS = {
    'call-status': (16, 6, 'dc652a42cde426fe', '3129ab8874fe5a2b'),
    'call-slicer': (18, 9, 'abb372754d06182c', '50529c3deced9294'),
    'call-item': (17, 6, 'e4a066c40df9855d', 'a60006e0585f56f9'),
    'call-format': (15, 8, '0325bb3419fa33b4', '9451fb58ff806ec3'),
    'refresh-182': (50, 24, '54fc5c5650fe0740', '32ef80df318c4976'),
    'refresh-164': (50, 24, '0174be12e43118ce', '32ef80df318c4976'),
    'refresh-146': (50, 24, 'ce6aed44069b6ebc', '32ef80df318c4976'),
    'refresh-128': (50, 24, '6a39b5001f39365c', '32ef80df318c4976'),
    'refresh-110': (48, 22, '964378e955791c6c', '507997db0ef4d525'),
    'refresh-92': (46, 24, 'ec5e4c4751eaaa75', '3d996d4f63c6b01f'),
    'refresh-74': (50, 24, '6a141232d0c20764', '32ef80df318c4976'),
    'refresh-182-deselected': (50, 26, 'c106d6e7f9f97fc0', 'a4e9a2ae21234d0e'),
    'portal-refresh-19': (16, 6, 'ae454e3a7737147e', '3cb630a687ecc31f'),
    'portal-folders-32': (29, 11, 'bde9995d61fd8a82', '7f406507e3f27078'),
    'portal-refresh-21': (26, 8, '571607578472fe18', '779c3ac62ad0c4cf'),
    'portal-refresh-22': (26, 8, 'bcc9a56cfac0a5d9', '680362b6650c92c0'),
    'portal-refresh-25': (26, 8, 'c01e6c18ec9735bb', '779c3ac62ad0c4cf'),
    'portal-refresh-26': (26, 8, '05f57ff79478354c', '680362b6650c92c0'),
    'portal-call-details': (10, 2, '486402405e50ef6a', '0895341777fc2e7d'),
    'portal-call-add': (10, 2, 'c1a08b64914d7578', '0895341777fc2e7d'),
    'portal-call-remove': (10, 2, '29fb177db060ad19', '0895341777fc2e7d'),
}
import hashlib
for k in kinds:
    lit, slots = [], []
    for key, ps in k["fields"]:
        for p in ps:
            if isinstance(p, str):
                lit.append(key + ":" + p)
            elif "alt" in p:
                lit.append(key + ":alt:" + "|".join(p["alt"]))
            else:
                slots.append(key + ":" + p["slot"])
    got = (len(lit), len(slots), hashlib.sha256("\n".join(lit).encode()).hexdigest()[:16], hashlib.sha256("\n".join(slots).encode()).hexdigest()[:16])
    say(PINS.get(k["name"]) == got, "kind %s holds the recorded values (%d literal parts, %d slots)" % (k["name"], got[0], got[1]))

import html
from urllib.parse import quote

dash = open(os.path.join(root, "src", "OcuDocket", "BI", "Dashboards.cls")).read()
cubes = sorted(set(re.findall(r'cubeName="([A-Za-z]+)"', dash)))
text = json.dumps(kinds)
say(len(cubes) == 5 and all(c in text for c in cubes), "the states name the product's dashboards' five cubes")
mdx = [quote(html.unescape(m), safe="!~*'()") for m in re.findall(r'userMDX="([^"]*)"', dash)]
ids = {k["name"]: dict((key, "".join(p for p in ps if isinstance(p, str))) for key, ps in k["fields"])["WARG_1"] for k in kinds if k["name"].startswith("refresh-")}
holders = [[ids[k["name"]] for k in kinds if k["name"] in ids and q in json.dumps(k)] for q in mdx]
say(len(re.findall(r"<widget ", dash)) == 7 and len(mdx) == 7 and len(set(mdx)) == 7 and all(len(set(h)) == 1 for h in holders) and [len(h) for h in holders] == [1, 1, 1, 1, 1, 1, 2] and len({h[0] for h in holders}) == 7
    and all(text.count(q) == len(h) for q, h in zip(mdx, holders)),
    "the product's dashboard has seven widgets, and each of its seven userMDX queries is a literal of the refresh kinds of exactly one widget (the on-time widget has two) and of no other kind")
# A click, a hover or a selection in any widget sends the same three calls with that widget's query key, so the list of each call
# kind names the seven query keys that the status call names, one for each widget's query.
def call_keys(name):
    kind = next(k for k in kinds if k["name"] == name)
    return {(cube.lower(), key) for cube, key in re.findall(r"(OcuDocket[A-Za-z]+|OCUDOCKET[A-Z]+)%04(en[0-9]+)", json.dumps(kind))}
status_keys = call_keys("call-status")
say(len(status_keys) == 7 and all(call_keys(name) == status_keys for name in ("call-slicer", "call-item", "call-format")),
    "the status, slicer, item and format calls name the same seven query keys, one for each widget's query")

# --- samples ---
rule = lib.compiled()
rng_bad = [(k["name"], s) for k in kinds for s in range(1, 41) if not rule.search(lib.sample(k, s))]
say(not rng_bad, "40 samples of each of the %d kinds pass" % len(kinds))
for k in kinds:
    say(bool(rule.search(lib.sample(k, 99))), "a sample of %s passes" % k["name"])

LIMITS = {
    "event": (128, 128, "a"), "event107": (107, 107, "a"), "t22": (22, 22, "a"), "t43": (43, 43, "a"), "t50": (50, 50, "a"), "blob": (100, 800, "a"),
    "digits": (7, 10, "1"), "small": (0, 3, "1"), "index": (1, 4, "1"), "counter": (1, 6, "1"), "widget": (1, 1, "1"),
}
for name, (lo, hi, ch) in LIMITS.items():
    pat = re.compile("^" + G.SLOTS[name][0] + r"\Z")
    say(bool(pat.match(ch * lo)) and bool(pat.match(ch * hi)), "slot %s passes at %d and at %d characters" % (name, lo, hi))
    say(not pat.match(ch * (hi + 1)) and (lo == 0 or not pat.match(ch * (lo - 1))), "slot %s fails just outside %d to %d characters" % (name, lo, hi))
    say(not pat.match(ch * lo + " ") and not pat.match(ch * lo + "%20") and not pat.match(ch * lo + "["), "slot %s fails with a blank, an encoded blank or a bracket" % name)
    mid = ch * (lo // 2) + "{}" + ch * (lo - lo // 2 - 1)
    say(lo == 0 or not any(pat.match(mid.format(c)) for c in (" ", "[", "&", "=", "'", "\\", "\n", "%", "+")), "slot %s fails with a blank, a bracket, a separator, a quote, a newline, a percent sign or a plus inside" % name)
num = re.compile("^" + G.SLOTS["number"][0] + r"\Z")
say(all(num.match(v) for v in ("5", "-5", "12.5", "245566", "63.6986301369863", "1." + "1" * 17)) and not any(num.match(v) for v in ("", "x", "1e5", "1 2", "1.", ".5", "--1", "1." + "1" * 18)), "slot number takes a number of up to 17 decimals and nothing else")
tok = re.compile("^" + G.SLOTS["t22"][0] + r"\Z")
say(bool(tok.match("a" * 21 + "%24")) and not tok.match("a" * 21 + "$") and not tok.match("a" * 21 + "%2F"), "a session token takes letters, digits, an underscore and an encoded dollar")

# every value of every list in a kind passes, and the portal's search box text is pinned to its empty value
def with_value(parts, key, pi, text):
    return "&".join("%s=%s" % (k, "".join(text if (k == key and i == pi) else t for i, (t, _, _) in enumerate(r))) for k, r in parts)


lists = 0
bad_values = []
for kind in kinds:
    parts = lib.parts_of(kind, random.Random(11))
    for key, row in parts:
        for pi, (_, type_, piece) in enumerate(row):
            if type_ == "alt":
                lists += 1
                bad_values += [(kind["name"], v) for v in piece["alt"] if not rule.search(with_value(parts, key, pi, v))]
say(lists >= 20 and not bad_values, "every value of each of the %d lists in the kinds passes%s" % (lists, "" if not bad_values else ": " + str(bad_values[0])))
folders = next(k for k in kinds if k["name"] == "portal-folders-32")
text = {key: "".join(t for t, _, _ in row) for key, row in lib.parts_of(folders, random.Random(5))}["WARG_6"]
elements = text.split("%01")
say(elements[188] == "" and "%01".join(elements[:188] + ["Revenue"] + elements[189:]) != text, "the portal's folder list state holds the search box text as element 188, empty in a recorded request")
for typed in ("Revenue", "x%20y", "a", "%25"):
    changed = "&".join("%s=%s" % (k, "%01".join(elements[:188] + [typed] + elements[189:]) if k == "WARG_6" else "".join(t for t, _, _ in row))
                       for k, row in lib.parts_of(folders, random.Random(5)))
    say(bool(rule.search(lib.join(lib.parts_of(folders, random.Random(5))))) and not rule.search(changed), "text typed into the portal's search box (%s) makes the folder list request answer no" % typed)

# --- changes ---
holes, ever = lib.holes()
say(holes == [], "no change of a sample passes under every one of five seeds (%d passed under one, a digit of a slot standing in for a removed character)" % len(ever))
for seed in lib.SEEDS:
    refused, passed = lib.refused_changes(seed)
    say(len(refused) > 1000, "seed %d: %d changes of the samples, each answers no (%d turned the sample into another valid one)" % (seed, len(refused), len(passed)))
total = 0
bad = []
for seed in (1, 2, 3):
    rows = lib.element_changes(seed)
    total += len(rows)
    bad += [label for label, body in rows if rule.search(body)]
say(total > 30000 and not bad, "every element of the page's state, changed in turn (%d changes of 3 samples of each refresh), answers no%s" % (total, "" if not bad else ": " + bad[0]))

# the changes that say what a state asks for, put in on their own
sem = lib.semantic(kinds, 5)
say(len(sem) >= 10 and all(not rule.search(b) for _, b in sem), "another cube, a filter, a restriction and a class name put into a state each answer no (%d changes)" % len(sem))
other = "SELECT%20x%20FROM%20y"
for label, body in (("a statement alone", other), ("a statement after the first field", "k1=1&" + other), ("a statement behind a comment opener", "k1=%2F%2Ax%2A%2F" + other),
                    ("an empty body", ""), ("a body of letters", "a" * 4096), ("a body that is not a form", "{}"), ("a statement with a comment as the first field", "--x%0A" + other)):
    say(not rule.search(body), "%s answers no" % label)

# --- the request's other parts: the second and third clauses are read from the snippet and run on the request's query string and type ---
q_clause = re.fullmatch(r"&& \{http\.request\.uri\.query\} == '(.*)'", clauses[1]) if len(clauses) == 3 else None
t_clause = re.fullmatch(r"&& \{http\.request\.header\.Content-Type\} == '(.*)'", clauses[2]) if len(clauses) == 3 else None
say(bool(q_clause) and bool(t_clause), "the second and third clauses are each an equality of a request value with a text")


def passes(body, query="", ctype="application/x-www-form-urlencoded"):
    return bool(rule.search(body)) and bool(q_clause) and bool(t_clause) and query == q_clause.group(1) and ctype == t_clause.group(1)


good = lib.sample(kinds[0], 3)
say(passes(good), "a sample passes with no query string and the form type")
say(not passes(good, query="k1=1"), "a request with a query string answers no, whatever the body")
say(not passes(good, query="x"), "a request with a one-character query string answers no")
for ctype in ("multipart/form-data; boundary=zzb", "application/json", "text/plain", "", "application/x-www-form-urlencoded; charset=UTF-8",
              "APPLICATION/X-WWW-FORM-URLENCODED", "application/x-www-form-urlencoded, text/plain"):
    say(not passes(good, ctype=ctype), "the content type '%s' answers no" % ctype)

sys.exit(1 if fails else 0)
PY
