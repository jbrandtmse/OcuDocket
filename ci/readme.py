#!/usr/bin/env python3
"""Ties the README parts to the reference figures and to the text catalogs (Python standard library only; no instance is needed).

  ci/readme.py check [root]    one PASS, FAIL or SKIP line per finding; exit 1 on any FAIL

root is the folder that holds docs/readme/, docs/details/, expected/, python/, release/ and src/ (default: this repository). Only the
text of docs/readme/*.md and then docs/details/*.md outside fenced blocks is read; a folder that is missing is skipped.
Two markers tie it to the rest:

  <!-- expected: <dataset>/<as-of>/<owner>/<figure> -->   the next number of the paragraph is the figure that
                                                          expected/<dataset>/<as-of>/<owner>.json gives
  <!-- definition: <owner> <catalog key> -->text<!-- /definition -->   the text is the catalog entry's text

A number is compared as a decimal after its $, comma and % are dropped; a percent of an area's figure (AREAS) is compared with the
figure rounded down to a whole percent, as the screen shows a humidity. An owner is the id of a plug-in; a marker of an owner
whose step is off is skipped. A tool is an owner too (tool_owners): each module of python/ocudocket_tools/ whose name does not start
with an underscore and whose syntax tree has a module-level STEP = "<step>" (the last one counts, read as ci/steps.py reads a plug-in's)
is an owner with the module's name, each underscore written as a hyphen, and that step; a STEP that is not a string literal naming
a step is a FAIL naming the module, nothing is imported from a tool, and the install's figure gate does not read its file. The engine's figures belong to the owner step-<n>-engine of each step (expected.engine_owner), which is
on when step n is. An area that serves a task check from its own expected file is an owner too (AREAS: the id of the area and its
step), and its figures are loaded when its step is on; the install's figure gate does not read it. The check fails on a different value or text, a figure or a key that does not exist, a marker
with no number after it, a marker it cannot read (a figure marker without its four parts, a definition marker without its closing
marker), an owner that is no plug-in, a malformed expected file, and a number of three or more significant
digits in a README part or a catalog entry that equals a figure of a loaded owner (a plug-in, or an engine owner, area or tool whose
step is on) and is not the stated figure of a marker; only the files of the supplied dataset (README_DATASET) are watched for it,
and so only they are read for that guard's malformed-file check. In a README part, an unmarked number of 100 or more (NEAR_FLOOR)
that is not such a figure but differs from one by 1 or less fails too: a figure worked by hand that is off by one. A smaller number
is not watched, so a version such as Python 3.12 passes beside a ratio figure of 3 significant digits.
"""
import ast
import os
import re
import sys
from decimal import ROUND_FLOOR, Decimal, InvalidOperation

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import catalogs  # noqa: E402
from steps import STEPS, step_nodes  # noqa: E402

EXPECTED = re.compile(r"<!--\s*expected:\s*([^\s/]+)/([^\s/]+)/([^\s/]+)/([^\s/]+)\s*-->")
DEFINITION = re.compile(r"<!--\s*definition:\s*(\S+)\s+(\S+)\s*-->(.*?)<!--\s*/definition\s*-->", re.S)
ANY_MARKER = re.compile(r"<!--\s*(?:expected:[^>]*|definition:[^>]*|/definition\s*)-->")
# The areas whose expected file the README may cite: the area's id and the step that switches it on (the API's Humidity area).
AREAS = {"humidity": "1", "soft-goods": "soft-goods"}
NUMBER = re.compile(r"\$?\d[\d,]*(?:\.\d+)?%?")
# The dataset the README's answers are for (UX-DR95, AD-21): only its files are watched for a number that is not a marker's.
README_DATASET = "supplied"
# An unmarked number of this size or more that is within 1 of a loaded figure (and not equal to it) is a hand-worked figure that is off
# by one; a smaller number is not watched, because a version such as Python 3.12 is within 1 of a ratio figure of 3 significant digits.
NEAR_FLOOR = 100


def number_of(token):
    """The Decimal of a stated number (its $, commas and % dropped), or None."""
    try:
        return Decimal(token.replace("$", "").replace(",", "").replace("%", ""))
    except InvalidOperation:
        return None


def numbers_in(text):
    """[(start, end, token)] of the figures in the text: a number not joined to a letter, a hyphen, a slash or a dot."""
    found = []
    for match in NUMBER.finditer(text):
        start, end = match.span()
        token = match.group(0).rstrip(",")
        end = start + len(token)
        before = text[start - 1] if start > 0 else ""
        after = text[end] if end < len(text) else ""
        after2 = text[end + 1] if end + 1 < len(text) else ""
        if before != "" and (before.isalnum() or before in "-/_."):
            continue
        if after != "" and (after.isalnum() or after in "-/_" or (after == "." and after2.isdigit())):
            continue
        found.append((start, end, token))
    return found


def significant(value):
    """The number of significant digits of a decimal: its digits without leading zeros."""
    digits = "".join(character for character in format(abs(value), "f") if character.isdigit()).lstrip("0")
    return len(digits)


def outside_fences(text):
    """The text with every fenced block blanked, keeping the line numbers."""
    lines, inside = [], False
    for line in text.split("\n"):
        if line.lstrip().startswith("```"):
            inside = not inside
            lines.append("")
        else:
            lines.append("" if inside else line)
    return "\n".join(lines)


def line_of(text, index):
    return text.count("\n", 0, index) + 1


def paragraph_after(text, index):
    """The text from index to the end of its paragraph or the next marker."""
    rest = text[index:]
    stop = len(rest)
    blank = re.search(r"\n[ \t]*\n", rest)
    if blank:
        stop = min(stop, blank.start())
    marker = ANY_MARKER.search(rest)
    if marker:
        stop = min(stop, marker.start())
    return rest[:stop]


class Check:
    def __init__(self, root):
        self.root = root
        self.lines = []
        self.failed = False
        self.counts = {"figures": 0, "definitions": 0, "skipped": 0}

    def say(self, word, text):
        self.lines.append("%s %s" % (word, text))
        if word == "FAIL":
            self.failed = True

    def load(self):
        """Imports the plug-in scan and the expected reader from root/python; returns False after a FAIL."""
        sys.path.insert(0, os.path.join(self.root, "python"))
        try:
            from ocudocket import plugins
            from ocudocket_io import expected
        except Exception as error:  # a source tree that cannot be imported is a finding, not a crash
            self.say("FAIL", "readme: the packages of %s/python cannot be imported (%s: %s)" % (self.root, type(error).__name__, error))
            return False
        self.plugins, self.expected = plugins, expected
        steps = set(["0"])
        try:
            with open(os.path.join(self.root, "release", "steps"), encoding="utf-8") as handle:
                steps |= {line.strip() for line in handle if line.strip()}
            listed = plugins.scan(STEPS)
        except (OSError, plugins.PluginError) as error:
            self.say("FAIL", "readme: the plug-ins cannot be listed (%s)" % error)
            return False
        self.on = steps
        self.owners = {item["id"]: item["step"] for item in listed}
        self.owners.update({expected.engine_owner(step): step for step in STEPS})
        self.owners.update(AREAS)
        tools = self.tool_owners()
        self.owners.update(tools)
        self.loaded = expected.owners([item for item in listed if item["step"] in steps], [step for step in STEPS if step in steps])
        self.loaded = sorted(set(self.loaded) | {owner for owner, step in AREAS.items() if step in steps} | {owner for owner, step in tools.items() if step in steps})
        findings = []
        self.catalog = catalogs.collect(self.root, findings)
        if findings:
            self.say("FAIL", "readme: the catalogs cannot be read (%s)" % findings[0])
            return False
        return True

    def tool_owners(self):
        """{id: step} of the tools of root/python/ocudocket_tools: a module whose name does not start with an underscore and that has
        a module-level STEP = "<string literal>" (read from its syntax tree by steps.step_nodes, the last one counts; nothing is
        imported). A module with no STEP is no owner; a STEP that is not a string literal naming a step of STEPS, or a module that
        cannot be parsed, is a FAIL naming the module. A missing folder gives no owner."""
        folder = os.path.join(self.root, "python", "ocudocket_tools")
        found = {}
        names = sorted(name for name in os.listdir(folder) if name.endswith(".py") and not name.startswith("_")) if os.path.isdir(folder) else []
        for name in names:
            module = name[:-3]
            relative = "python/ocudocket_tools/" + name
            try:
                with open(os.path.join(folder, name), encoding="utf-8") as handle:
                    tree = ast.parse(handle.read(), filename=relative)
            except (OSError, SyntaxError, ValueError) as error:
                self.say("FAIL", "readme: the tool %s cannot be read (%s)" % (module, error))
                continue
            values = step_nodes(tree)
            if not values:
                continue
            value = values[-1]
            if not (isinstance(value, ast.Constant) and isinstance(value.value, str)) or value.value not in STEPS:
                self.say("FAIL", "readme: the tool %s has a STEP that is not a string literal naming one of the steps %s" % (module, ", ".join(STEPS)))
            else:
                found[module.replace("_", "-")] = value.value
        return found

    def figure_of(self, dataset, as_of, owner, name):
        """(value, file) of one figure; a FAIL line and None when it cannot be given."""
        try:
            found = self.expected.read(os.path.join(self.root, "expected"), dataset, as_of, [owner])
        except self.expected.ExpectedError as error:
            self.say("FAIL", "readme: %s" % error)
            return None
        if not found:
            self.say("FAIL", "readme: expected/%s/%s/%s.json does not exist" % (dataset, as_of, owner))
            return None
        if name not in found[0]["figures"]:
            self.say("FAIL", "readme: %s has no figure %s" % (found[0]["file"], name))
            return None
        return found[0]["figures"][name], found[0]["file"]

    def loaded_figures(self):
        """The decimals of every numeric figure of the loaded owners' files (the plug-ins, the engine owner of each step that is on,
        and the areas of AREAS and the tools whose step is on) of 3 or more significant digits, in the files of README_DATASET alone:
        the README's answers are for that dataset, so another dataset's figures are not watched."""
        values = set()
        base = os.path.join(self.root, "expected")
        if not os.path.isdir(base):
            return values
        for dataset in [README_DATASET]:
            folder = os.path.join(base, dataset)
            for as_of in sorted(name for name in os.listdir(folder) if os.path.isdir(os.path.join(folder, name))) if os.path.isdir(folder) else []:
                try:
                    found = self.expected.read(base, dataset, as_of, self.loaded)
                except self.expected.ExpectedError as error:
                    self.say("FAIL", "readme: %s" % error)
                    continue
                for entry in found:
                    for value in entry["figures"].values():
                        decimal = self.expected._numeric(value)
                        if decimal is not None and significant(decimal) >= 3:
                            values.add(decimal)
        return values

    def marker_owner(self, part, line, owner, marker):
        """Whether the marker of the owner is checked: a FAIL for an owner that is no plug-in, a SKIP for a step that is off."""
        if owner not in self.owners:
            self.say("FAIL", "%s:%d: %s names the owner %s, which is no plug-in" % (part, line, marker, owner))
            return False
        if self.owners[owner] not in self.on:
            self.counts["skipped"] += 1
            self.say("SKIP", "%s:%d: %s: the step %s of %s is off" % (part, line, marker, self.owners[owner], owner))
            return False
        return True

    def part(self, rel, text, figures):
        body = outside_fences(text)
        stated = set()
        read = {match.start() for match in EXPECTED.finditer(body)} | {match.start() for match in DEFINITION.finditer(body)}
        for match in ANY_MARKER.finditer(body):
            if match.start() not in read and "/definition" not in match.group(0):
                self.say("FAIL", "%s:%d: %s is not a marker the check reads (a figure marker has four parts, and a definition marker needs its closing <!-- /definition -->)" % (rel, line_of(body, match.start()), match.group(0)))
        for match in EXPECTED.finditer(body):
            line = line_of(body, match.start())
            dataset, as_of, owner, name = match.groups()
            marker = "<!-- expected: %s/%s/%s/%s -->" % (dataset, as_of, owner, name)
            tokens = numbers_in(paragraph_after(body, match.end()))
            if tokens:
                stated.add(match.end() + tokens[0][0])
            if not self.marker_owner(rel, line, owner, marker):
                continue
            given = self.figure_of(dataset, as_of, owner, name)
            if given is None:
                continue
            value, file = given
            if not tokens:
                self.say("FAIL", "%s:%d: %s has no figure after it" % (rel, line, marker))
                continue
            _start, _end, token = tokens[0]
            stated_value = token.replace("$", "").replace(",", "").replace("%", "")
            shown_as = ""
            if owner in AREAS and token.endswith("%"):
                shown = self.expected._numeric(value)
                floored = None if shown is None else str(shown.to_integral_value(rounding=ROUND_FLOOR))
                same = floored is not None and self.expected.same(floored, stated_value)
                shown_as = "" if floored is None else " (%s%% rounded down)" % floored
            else:
                same = self.expected.same(value, stated_value)
            if same:
                self.counts["figures"] += 1
            else:
                self.say("FAIL", "%s:%d: %s states %s, and %s says %s%s" % (rel, line, marker, token, file, value, shown_as))
        for match in DEFINITION.finditer(body):
            line = line_of(body, match.start())
            owner, key, shown = match.groups()
            marker = "<!-- definition: %s %s -->" % (owner, key)
            if not self.marker_owner(rel, line, owner, marker):
                continue
            if key not in self.catalog:
                self.say("FAIL", "%s:%d: %s names a key that no catalog holds" % (rel, line, marker))
                continue
            wanted = " ".join(str(self.catalog[key][2]).split())
            found = " ".join(shown.split())
            if found == wanted:
                self.counts["definitions"] += 1
            else:
                self.say("FAIL", "%s:%d: %s states %r, and the catalog (%s) says %r" % (rel, line, marker, found, self.catalog[key][0], wanted))
        for start, _end, token in numbers_in(ANY_MARKER.sub(lambda m: " " * len(m.group(0)), body)):
            value = number_of(token)
            if value is None or start in stated:
                continue
            if value in figures:
                self.say("FAIL", "%s:%d: the number %s equals a reference figure and has no expected marker" % (rel, line_of(body, start), token))
            elif abs(value) >= NEAR_FLOOR:
                near = min((figure for figure in figures if abs(figure - value) <= 1), default=None)
                if near is not None:
                    self.say("FAIL", "%s:%d: the number %s is within 1 of the reference figure %s and has no expected marker" % (rel, line_of(body, start), token, format(near, "f")))

    def run(self):
        if not self.load():
            return
        figures = self.loaded_figures()
        for sub in ("readme", "details"):
            folder = os.path.join(self.root, "docs", sub)
            names = sorted(name for name in os.listdir(folder) if name.endswith(".md")) if os.path.isdir(folder) else []
            for name in names:
                with open(os.path.join(folder, name), encoding="utf-8") as handle:
                    self.part("docs/%s/%s" % (sub, name), handle.read(), figures)
        for key, (rel, _prefix, text, _allow) in sorted(self.catalog.items()):
            for _start, _end, token in numbers_in(text if isinstance(text, str) else ""):
                value = number_of(token)
                if value is not None and value in figures:
                    self.say("FAIL", "%s: the entry %s holds the number %s, which equals a reference figure" % (rel, key, token))
        if not self.failed:
            self.say(
                "PASS",
                "readme: %d figures and %d definitions match expected/ and the catalogs (%d skipped, %d reference figures of %d loaded owners)"
                % (self.counts["figures"], self.counts["definitions"], self.counts["skipped"], len(figures), len(self.loaded)),
            )


def main(argv):
    if len(argv) in (2, 3) and argv[1] == "check":
        check = Check(os.path.abspath(argv[2]) if len(argv) == 3 else DEFAULT_ROOT)
        check.run()
        for line in check.lines:
            print(line)
        return 1 if check.failed else 0
    print("usage: ci/readme.py check [root]", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
