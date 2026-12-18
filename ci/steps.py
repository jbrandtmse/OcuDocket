#!/usr/bin/env python3
"""Checks the step switch from the source files (Python standard library only; no instance is needed).

  ci/steps.py check [root]    one PASS or FAIL line per rule; exit 1 on any FAIL

root is the folder that holds src/, python/ and release/ (default: this repository). A step is one of eight names. The rules:
  - every line of release/steps names a step that exists, and a step that needs another is not listed without it (health-view
    needs step 1: its feed events are step 1's; step 0 is always on);
  - every Python plug-in module (python/ocudocket/{kinds,jobs,warnings}/) has a module-level STEP that is a string literal
    naming a step that exists;
  - every class parameter Step of a .cls file names a step that exists;
  - a class that extends OcuDocket.Api.Area, OcuDocket.Text.Catalog, OcuDocket.Core.Declaration, one of the eight declaration
    type bases of OcuDocket.Ops, OcuDocket.Ops.CandidateKpiDeclaration, or OcuDocket.Flow.Command declares Parameter Step, unless
    its Class line is marked [ Abstract (an abstract base leaves the step to the classes that extend it);
  - OcuDocket.Core.Config's StepNames lists exactly the eight names;
  - plug-in pairing: every module of python/ocudocket/{kinds,jobs}/ (a name that does not start with an underscore) has exactly one
    concrete class under src/ that extends OcuDocket.Ops.CandidateKpiDeclaration with Parameter KindId equal to the plug-in id (the
    module name with each underscore written as a hyphen) and a Parameter Step equal to the module's STEP. Without it the plug-in's
    records are never reconciled (queued at every tick) or raise two issues each. A declaration with no plug-in is allowed. The
    FAIL names the plug-in, and both classes when two declare it.
"""
import ast
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from layers import files, line_of, text_of  # noqa: E402  (the source listing and reading both scans share)

DEFAULT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STEPS = ["0", "1", "2a", "health-view", "second-dataset", "3", "soft-goods", "back-test"]
NEEDS = {"health-view": "1"}
GROUPS = ("kinds", "jobs", "warnings")
TYPE_BASES = tuple(
    "OcuDocket.Ops." + name for name in (
        "RoleDeclaration", "CustomObjectDeclaration", "SeedDeclaration", "ProductionItemDeclaration", "CubeDeclaration",
        "KpiDeclaration", "SettingDeclaration", "IssueKpiDeclaration",
    )
)
CANDIDATE_DECLARATION = "OcuDocket.Ops.CandidateKpiDeclaration"
BASES = ("OcuDocket.Api.Area", "OcuDocket.Text.Catalog", "OcuDocket.Core.Declaration", "OcuDocket.Flow.Command") + TYPE_BASES + (
    CANDIDATE_DECLARATION,
)
CLASS_LINE = re.compile(r"^Class\s+(\S+)\s+Extends\s+(\([^)]*\)|[^\s\[{]+)[ \t]*(\[[^\]\n]*\])?", re.M)
ABSTRACT = re.compile(r"\bAbstract\b")
STEP_PARAMETER = re.compile(r'^Parameter\s+Step\b[^=;\n]*(?:=\s*(?:"([^"\n]*)"|([^\s;"]+)))?\s*;', re.M)
KIND_PARAMETER = re.compile(r'^Parameter\s+KindId\b[^=;\n]*=\s*"([^"\n]*)"\s*;', re.M)
PAIRED_GROUPS = ("kinds", "jobs")
STEP_NAMES = re.compile(r'^Parameter\s+StepNames\s*=\s*"([^"\n]*)"\s*;', re.M)


def step_value(match):
    """The value of a Parameter Step match, quoted or not; None when the parameter has no value."""
    return match.group(1) if match.group(1) is not None else match.group(2)


def plug_in_modules(names, groups):
    """(file, module name) of every plug-in module of the groups: python/ocudocket/<group>/<module>.py, a module name that does
    not start with an underscore (the modules plugins.py scans)."""
    for name in names:
        parts = name.split("/")
        if len(parts) == 4 and parts[:2] == ["python", "ocudocket"] and parts[2] in groups and name.endswith(".py"):
            if not parts[3].startswith("_"):
                yield name, parts[3][:-3]


def step_nodes(tree):
    """The value node of every module-level assignment to STEP of the parsed module, in source order (the last one counts)."""
    return [
        node.value for node in tree.body
        if (isinstance(node, ast.Assign) and any(isinstance(t, ast.Name) and t.id == "STEP" for t in node.targets))
        or (isinstance(node, ast.AnnAssign) and isinstance(node.target, ast.Name) and node.target.id == "STEP" and node.value is not None)
    ]


def parents_of(match):
    """The parent class names of a CLASS_LINE match."""
    return [p.strip() for p in match.group(2).strip("()").split(",")]


def rule_release(root, names):
    bad = []
    if "release/steps" not in names:
        return ["release/steps is missing"]
    for number, line in enumerate(text_of(root, "release/steps").split("\n"), 1):
        if line.strip() and line.strip() not in STEPS:
            bad.append("release/steps:%d names %r" % (number, line.strip()))
    listed = [line.strip() for line in text_of(root, "release/steps").split("\n") if line.strip()]
    for step, needed in NEEDS.items():
        if step in listed and needed != "0" and needed not in listed:
            bad.append("release/steps switches on %s without step %s (%s needs step %s)" % (step, needed, step, needed))
    return bad


def rule_python(root, names):
    bad = []
    for name, _module in plug_in_modules(names, GROUPS):
        try:
            tree = ast.parse(text_of(root, name))
        except SyntaxError:
            bad.append("%s is not valid Python" % name)
            continue
        values = step_nodes(tree)
        if not values:
            bad.append("%s has no STEP" % name)
        elif not (isinstance(values[-1], ast.Constant) and isinstance(values[-1].value, str)):
            bad.append("%s: STEP is not a string literal" % name)
        elif values[-1].value not in STEPS:
            bad.append("%s: STEP names %r" % (name, values[-1].value))
    return bad


def rule_parameter(root, names):
    bad = []
    for name in names:
        if name.endswith(".cls"):
            text = text_of(root, name)
            for match in STEP_PARAMETER.finditer(text):
                value = step_value(match)
                if value is not None and value not in STEPS:
                    bad.append("%s:%d: Parameter Step names %r" % (name, line_of(text, match.start()), value))
    return bad


def rule_declared(root, names):
    bad = []
    for name in names:
        if name.endswith(".cls"):
            text = text_of(root, name)
            for match in CLASS_LINE.finditer(text):
                parents = parents_of(match)
                if ABSTRACT.search(match.group(3) or ""):
                    continue
                if any(p in BASES for p in parents) and STEP_PARAMETER.search(text) is None:
                    bad.append("%s: class %s has no Parameter Step" % (name, match.group(1)))
                elif any(p in BASES for p in parents):
                    value = step_value(STEP_PARAMETER.search(text))
                    if not value:
                        bad.append("%s: class %s has an empty Step" % (name, match.group(1)))
    return bad


def rule_names(root, names):
    path = "src/OcuDocket/Core/Config.cls"
    if path not in names:
        return ["%s is missing" % path]
    match = STEP_NAMES.search(text_of(root, path))
    if match is None:
        return ["%s has no Parameter StepNames" % path]
    if match.group(1).split() != STEPS:
        return ["StepNames is %r, not %r" % (match.group(1), " ".join(STEPS))]
    return []


def plug_in_step(root, name):
    """The module-level STEP of the plug-in module when it is a string literal, else None (rule_python reports the other cases)."""
    try:
        values = step_nodes(ast.parse(text_of(root, name)))
    except SyntaxError:
        return None
    if values and isinstance(values[-1], ast.Constant) and isinstance(values[-1].value, str):
        return values[-1].value
    return None


def declarations_of_kinds(root, names):
    """{KindId: [(class, Step)]} for every concrete class under src/ that extends CandidateKpiDeclaration and sets a KindId."""
    found = {}
    for name in names:
        if not (name.startswith("src/") and name.endswith(".cls")):
            continue
        text = text_of(root, name)
        for match in CLASS_LINE.finditer(text):
            if CANDIDATE_DECLARATION not in parents_of(match) or ABSTRACT.search(match.group(3) or ""):
                continue
            kind = KIND_PARAMETER.search(text)
            if kind is not None:
                step = STEP_PARAMETER.search(text)
                found.setdefault(kind.group(1), []).append((match.group(1), step_value(step) if step else None))
    return found


def rule_pairing(root, names):
    bad = []
    declared = None
    for name, module in plug_in_modules(names, PAIRED_GROUPS):
        if declared is None:
            declared = declarations_of_kinds(root, names)
        plug_in = module.replace("_", "-")
        found = declared.get(plug_in, [])
        step = plug_in_step(root, name)
        if not found:
            bad.append("%s (%s) has no class that extends %s with KindId %r" % (plug_in, name, CANDIDATE_DECLARATION, plug_in))
        elif len(found) > 1:
            bad.append("%s (%s) has %d declarations, %s" % (plug_in, name, len(found), " and ".join(sorted(one[0] for one in found))))
        elif step is not None and found[0][1] != step:
            bad.append("%s (%s): its declaration %s has Step %r, and the plug-in's STEP is %r" % (plug_in, name, found[0][0], found[0][1], step))
    return bad


RULES = [
    ("release/steps", "every line names a step that exists", rule_release),
    ("python plug-ins", "every module has a STEP that is a string literal naming a step that exists", rule_python),
    ("class parameters", "every Parameter Step names a step that exists", rule_parameter),
    ("plug-in classes", "every class that extends Area, Catalog, Declaration or Command declares a Step", rule_declared),
    ("StepNames", "Config lists exactly the eight step names", rule_names),
    ("plug-in pairing", "every kinds and jobs plug-in has exactly one CandidateKpiDeclaration of its id and step", rule_pairing),
]


def check(root):
    names = files(root)
    failed = 0
    for label, text, rule in RULES:
        bad = rule(root, names)
        if bad:
            failed += 1
            print("FAIL steps (%s): %s: %s" % (label, text, "; ".join(bad[:5]) + ("; and %d more" % (len(bad) - 5) if len(bad) > 5 else "")))
        else:
            print("PASS steps (%s): %s" % (label, text))
    return 1 if failed else 0


def main(argv):
    if len(argv) in (2, 3) and argv[1] == "check":
        return check(os.path.abspath(argv[2]) if len(argv) == 3 else DEFAULT_ROOT)
    sys.stderr.write("usage: ci/steps.py check [root]\n")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
