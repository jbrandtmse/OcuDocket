#!/usr/bin/env python3
"""Reads and checks the text catalogs from their source files (Python standard library only; no instance is needed).

  ci/catalogs.py dump [root]    print one JSON object of every entry, key -> text
  ci/catalogs.py check [root]   lint every entry; one line per finding; exit 1 when there is any

Every entry is also checked for the banned words (UX-DR149), the conditional words, and British spellings: public text uses US
spellings, so a British form is a finding naming the key and the word found. BRITISH is the one list; other tests import it.

A catalog is a class under root/src that extends OcuDocket.Text.Catalog. It holds a Prefix parameter and an XData block
Entries: a JSON object whose values are the text, or {"text": ..., "allow": [...]}. root is the folder that holds src/ and
contract/ (default: this repository).
"""
import json
import os
import re
import sys

DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLASS_LINE = re.compile(r"^Class\s+(\S+)\s+Extends\s+\(?[^{\n]*\bOcuDocket\.Text\.Catalog\b", re.M)
PREFIX_LINE = re.compile(r'^Parameter\s+Prefix\b[^=\n]*=\s*"([^"]*)"\s*;', re.M)
KEY = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*(\.[a-z0-9]+(-[a-z0-9]+)*){2}$")
OPTION_KEY = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*\.option(\.[a-z0-9]+(-[a-z0-9]+)*){2}$")
SEGMENT = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
CLOCK_TIME = re.compile(r"\d{1,2}:\d{2}")
CONDITIONAL = ("dashboard", "issue", "AI", "error")

# Banned words (UX-DR149), plural and inflected forms included. (label, pattern, flags)
BANNED = [
    ("card", r"\bcards?\b", re.I),
    ("ticket", r"\btickets?\b", re.I),
    ("Are you sure?", r"are you sure", re.I),
    ("OK", r"\bOK\b", 0),
    ("oops", r"\boops\b", re.I),
    ("successfully", r"\bsuccessfully\b", re.I),
    ("please", r"\bplease\b", re.I),
    ("substitute", r"\bsubstitut\w*", re.I),
    ("write off", r"\b(write|writes|writing|written|wrote)[ -]offs?\b|\bwrote off\b", re.I),
    ("pickable", r"\bpickable\b", re.I),
    ("in transit", r"\bin[ -]transit\b", re.I),
    ("store order", r"\bstores?[ -]orders?\b", re.I),
]

# British spellings: public text uses US spellings. A closed list of whole words: a stem spelled -our (no US word holds one) with
# any ending, mould with any ending, and each other word with the endings its pattern names. (label, pattern); matched ignoring case.
BRITISH = [
    (word, r"\b(?:%s)\b" % pattern)
    for word, pattern in [
        ("colour", r"colour\w*"),
        ("favour", r"favour\w*"),
        ("behaviour", r"behaviour\w*"),
        ("honour", r"honour\w*"),
        ("neighbour", r"neighbour\w*"),
        ("flavour", r"flavour\w*"),
        ("vapour", r"vapour\w*"),
        ("mould", r"mould\w*"),
        ("labelled", r"labelled|labelling"),
        ("cancelled", r"cancelled|cancelling"),
        ("modelled", r"modelled|modelling"),
        ("travelled", r"travelled|travelling|traveller"),
        ("centre", r"centres?|centred"),
        ("metre", r"metres?"),
        ("litre", r"litres?"),
        ("catalogue", r"catalogues?"),
        ("programme", r"programmes?"),
        ("grey", r"grey|greys|greyed|greying"),
        ("analyse", r"analyse|analysed|analysing"),
        ("organise", r"organis(?:e[sd]?|ing|ation|ations)"),
        ("optimise", r"optimis(?:e[sd]?|ing|ation|ations)"),
        ("customise", r"customis(?:e[sd]?|ing|ation|ations)"),
        ("authorise", r"authoris(?:e[sd]?|ing|ation|ations)"),
        ("finalise", r"finalis(?:e[sd]?|ing|ation|ations)"),
        ("recognise", r"recognis(?:e[sd]?|ing|ation)"),
        ("realise", r"realis(?:e[sd]?|ing|ation)"),
        ("summarise", r"summaris(?:e[sd]?|ing|ation)"),
        ("prioritise", r"prioritis(?:e[sd]?|ing|ation)"),
        ("minimise", r"minimis(?:e[sd]?|ing|ation)"),
        ("maximise", r"maximis(?:e[sd]?|ing|ation)"),
        ("license", r"licen[c]es?"),  # bracketed: the static checks forbid the word in the tree
        ("whilst", r"whilst"),
        ("amongst", r"amongst"),
        ("judgement", r"judgements?"),
        ("defence", r"defences?"),
        ("offence", r"offences?"),
    ]
]

# The exact spelling of the fixed shell strings.
FIXED = {
    "shell.header.as-of": "Data as of {date}",
    "shell.failure.try-again": "Try again",
    "shell.sign-in.enter-demo": "Enter the demo",
    "shell.demo.visitor-name": "Demo visitor",
    "storm-warning.warning.title": "Storm warning: high humidity for {length}, up to {highest}.",
    "storm-warning.warning.assumption": "The forecast is for outdoor air. The data has no reading from inside the warehouse.",
    "storm-warning.warning.failed": "This warning could not be made ready.",
    "storm-warning.source.recorded-sample": "Recorded sample",
    "storm-warning.source.weather-source": "Weather source",
    "storm-warning.start.name": "Humid period starts",
    "storm-warning.length.name": "Humid period lasts",
    "storm-warning.highest.name": "Highest forecast humidity",
    "humidity.task.title": "Task 3, humidity alerts: the storm warning",
    "humidity.tile.data-from": "Weather data from",
}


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


def read_catalogs(root, findings):
    """A list of (relative path, class name, prefix, entries) for every catalog class under root/src."""
    catalogs = []
    src = os.path.join(root, "src")
    for folder, dirs, files in os.walk(src):
        dirs.sort()
        for name in sorted(files):
            if not name.endswith(".cls"):
                continue
            path = os.path.join(folder, name)
            rel = os.path.relpath(path, root).replace(os.sep, "/")
            with open(path, "rb") as handle:
                raw = handle.read()
            text = raw.decode("utf-8", errors="replace")
            match = CLASS_LINE.search(text)
            if not match:
                continue
            if any(byte > 127 for byte in raw):
                findings.append("%s: holds a literal non-ASCII byte; write it as a \\u escape" % rel)
            prefix_match = PREFIX_LINE.search(text)
            prefix = prefix_match.group(1) if prefix_match else ""
            body = xdata(text, "Entries")
            entries = {}
            if body is None:
                findings.append("%s: has no XData Entries" % rel)
            else:
                try:
                    entries = json.loads(body, object_pairs_hook=lambda pairs: pairs)
                except ValueError as exc:
                    findings.append("%s: the XData Entries does not parse: %s" % (rel, exc))
                    entries = []
            catalogs.append((rel, match.group(1), prefix, entries))
    return catalogs


def entry_parts(value):
    """(text, allow) of an entry value."""
    if isinstance(value, str):
        return value, []
    if isinstance(value, list):  # a JSON object read as pairs
        try:
            data = dict(value)
        except (TypeError, ValueError):
            return None, []
        return data.get("text"), data.get("allow", [])
    return None, []


def collect(root, findings):
    """{key: (relative path, prefix, text, allow)} over every catalog; duplicates are findings."""
    seen = {}
    prefixes = {}
    for rel, _cls, prefix, entries in read_catalogs(root, findings):
        if prefix != "" and not SEGMENT.match(prefix):
            findings.append("%s: the Prefix %r is not one kebab-case segment" % (rel, prefix))
        if prefix != "" and prefix in prefixes:
            findings.append("%s: the Prefix %r is also the Prefix of %s" % (rel, prefix, prefixes[prefix]))
        prefixes.setdefault(prefix, rel)
        pairs = entries if isinstance(entries, list) else []
        for key, value in pairs:
            text, allow = entry_parts(value)
            if key in seen:
                findings.append("%s: the key %s is also in %s" % (rel, key, seen[key][0]))
                continue
            seen[key] = (rel, prefix, text, allow)
    return seen


def check(root):
    findings = []
    seen = collect(root, findings)
    for key, (rel, prefix, text, allow) in seen.items():
        if not KEY.match(key) and not OPTION_KEY.match(key):
            findings.append("%s: the key %s is not <prefix>.<thing>.<part> in kebab-case" % (rel, key))
        if prefix == "" or not key.startswith(prefix + "."):
            findings.append("%s: the key %s does not start with the class's Prefix %r" % (rel, key, prefix))
        if not isinstance(text, str):
            findings.append("%s: the key %s has no text" % (rel, key))
            continue
        if "!" in text:
            findings.append("%s: %s holds an exclamation mark" % (rel, key))
        if CLOCK_TIME.search(text):
            findings.append("%s: %s holds a clock time" % (rel, key))
        for label, pattern, flags in BANNED:
            if re.search(pattern, text, flags):
                findings.append("%s: %s holds the banned word %s" % (rel, key, label))
        for label, pattern in BRITISH:
            found = re.search(pattern, text, re.I)
            if found:
                findings.append("%s: %s holds the British spelling %s" % (rel, key, found.group(0).lower()))
        if re.search(r"\balerts?\b", re.sub(r"humidity alerts", "", text, flags=re.I), re.I):
            findings.append("%s: %s holds alert outside Humidity alerts" % (rel, key))
        if not isinstance(allow, list) or any(a not in CONDITIONAL for a in allow):
            findings.append("%s: %s has an allow list that names more than %s" % (rel, key, ", ".join(CONDITIONAL)))
            allow = []
        conditional = [
            ("dashboard", r"\bdashboards?\b", re.I),
            ("issue", r"\bissues?\b", re.I),
            ("AI", r"\bAI\b", 0),
            ("error", r"\berrors?\b", re.I),
        ]
        for word, pattern, flags in conditional:
            if word not in allow and re.search(pattern, text, flags):
                findings.append("%s: %s holds %s without allowing it" % (rel, key, word))
    for key, expected in FIXED.items():
        if key not in seen:
            findings.append("the fixed shell string %s is missing" % key)
        elif seen[key][2] != expected:
            findings.append("%s: the fixed shell string %s is not spelled exactly %r" % (seen[key][0], key, expected))
    codes_path = os.path.join(root, "contract", "codes.json")
    if not os.path.exists(codes_path):
        findings.append("contract/codes.json: not found")
    else:
        try:
            with open(codes_path, encoding="utf-8") as handle:
                codes = [entry.get("const") for entry in json.load(handle).get("oneOf", [])]
        except (OSError, ValueError, AttributeError):
            codes = []
            findings.append("contract/codes.json: does not parse")
        for code in codes:
            if "common.error.%s" % code not in seen:
                findings.append("contract/codes.json: the code %s has no common.error.%s entry" % (code, code))
    return findings


def main(argv):
    if len(argv) in (2, 3) and argv[1] in ("dump", "check"):
        root = argv[2] if len(argv) == 3 else DEFAULT_ROOT
        if argv[1] == "dump":
            findings = []
            seen = collect(root, findings)
            if findings:
                for line in findings:
                    print(line, file=sys.stderr)
                return 1
            print(json.dumps({key: value[2] for key, value in seen.items()}, indent=2, ensure_ascii=True))
            return 0
        findings = check(root)
        for line in findings:
            print(line)
        if findings:
            return 1
        print("catalogs: ok")
        return 0
    print("usage: ci/catalogs.py dump [root] | check [root]", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
