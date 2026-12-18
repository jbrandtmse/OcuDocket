"""The reference figures: the expected answers under expected/<dataset>/<as-of>/<owner>.json, and their comparison with what the
loaded plug-ins and the engine work out from the instance's tables.

A file is {"figures": {"<name>": <value>}}: a name matches [a-z0-9]+([.-][a-z0-9]+)*, a value is an integer or a string (a decimal
is a string), and no other key, no float and no repeated name is allowed. An owner is the id of a plug-in that the scan lists, or
step-<n>-engine (engine_owner) for the engine's figures of step n. The install compares the files of the loaded plug-ins and of the
engine owner of every step that is on (owners, compare_steps). Only the files of the owners asked for, for the one dataset and
as-of date, are opened. A figure matches when it is the same (same); a figure of an engine owner whose name matches that engine's
ROUNDED pattern (rounded from fractional units or dollars) also matches a worked number at most 1 away (check). ENGINES holds the
module that works each engine owner's figures: figures for step 1, figures_2a for step 2a and figures_3 for step 3.
"""
import json
import os
import re

from ocudocket import plugins
from ocudocket.engine import figures as engine_figures
from ocudocket.engine import figures_2a as engine_figures_2a
from ocudocket.engine import figures_3 as engine_figures_3
from ocudocket.marks import number as _numeric
from ocudocket.marks import same as _same
from ocudocket_io import manifest as manifest_module
from ocudocket_io import tables as tables_module

NAME = plugins.FIGURE_NAME
ENGINES = (engine_figures, engine_figures_2a, engine_figures_3)
PLAIN = re.compile(r"^[A-Za-z0-9][A-Za-z0-9_-]*$")
DATE = re.compile(r"^\d{4}-\d{2}-\d{2}$")


class ExpectedError(Exception):
    """An expected file cannot be read or is malformed. The text is plain and names the file."""


def _relative(dataset, as_of, owner):
    return "expected/%s/%s/%s.json" % (dataset, as_of, owner)


def _no_float(text):
    raise ValueError("a number with a fraction or an exponent: %s" % text)


def _no_constant(text):
    raise ValueError("%s is not a figure" % text)


class _Object(list):
    """A JSON object read as its (name, value) pairs, in file order."""


def _pairs(pairs):
    names = [name for name, _ in pairs]
    if len(set(names)) != len(names):
        raise ValueError("a name is repeated")
    return _Object(pairs)


def _parse(path, relative):
    """The ordered [(name, value)] of one file, or ExpectedError naming the file."""
    try:
        with open(path, encoding="utf-8") as handle:
            data = json.load(handle, object_pairs_hook=_pairs, parse_float=_no_float, parse_constant=_no_constant)
    except OSError:
        raise ExpectedError("%s cannot be opened." % relative) from None
    except ValueError as error:
        raise ExpectedError("%s is not valid JSON of whole numbers and strings (%s)." % (relative, error)) from None
    if not isinstance(data, _Object) or [name for name, _ in data] != ["figures"]:
        raise ExpectedError('%s holds no key but "figures".' % relative)
    figures = data[0][1]
    if not isinstance(figures, _Object) or not figures:
        raise ExpectedError('%s holds an empty or malformed "figures".' % relative)
    for name, value in figures:
        if NAME.fullmatch(name) is None:
            raise ExpectedError("%s names a figure %r that is not lowercase letters and digits joined by hyphens or dots." % (relative, name))
        if isinstance(value, bool) or not isinstance(value, (int, str)):
            raise ExpectedError("%s gives the figure %s a value that is not an integer or a string." % (relative, name))
    return figures


def read(folder, dataset, as_of, owners):
    """[{owner, file, figures}] for each owner of owners that has a file under folder/<dataset>/<as-of>/, in sorted owner order;
    figures is a dict of name to value in file order and file is expected/<dataset>/<as-of>/<owner>.json. An owner without a file is
    left out, and no other file is opened. A malformed file raises ExpectedError naming it."""
    if PLAIN.fullmatch(dataset) is None or DATE.fullmatch(as_of) is None:
        raise ExpectedError("The dataset %r or the as-of date %r is not a plain name." % (dataset, as_of))
    found = []
    for owner in sorted(set(owners)):
        if plugins.PLUGIN_ID.fullmatch(owner) is None:
            raise ExpectedError("The owner %r is not the id of a plug-in." % (owner,))
        relative = _relative(dataset, as_of, owner)
        path = os.path.join(folder, dataset, as_of, owner + ".json")
        if not os.path.exists(path):
            continue
        found.append({"owner": owner, "file": relative, "figures": dict(_parse(path, relative))})
    return found


def same(expected, worked):
    """Whether the two values are the same figure: by Decimal when both are numeric, else exactly equal. It is ocudocket.marks.same,
    the one exact comparison, which the task checks use too; check allows the rounded names of an engine owner a difference of one."""
    return _same(expected, worked)


def _rounded(owner, name):
    """Whether the engine of the owner declares the figure a name it rounds from fractional units or dollars (its ROUNDED pattern)."""
    for engine in ENGINES:
        if engine.OWNER == owner:
            pattern = getattr(engine, "ROUNDED", None)
            return pattern is not None and pattern.fullmatch(name) is not None
    return False


def _matches(owner, name, expected, got):
    """Whether the worked value is the figure's: the same (same), or, for a name its engine owner lists in ROUNDED, a number at most
    1 away from the file's number. The comparison of the readers (agreement) and every other figure stay exact."""
    if same(expected, got):
        return True
    if not _rounded(owner, name):
        return False
    left, right = _numeric(expected), _numeric(got)
    return left is not None and right is not None and abs(left - right) <= 1


def check(found, worked):
    """Compares what read returned with the worked figures, {owner: {name: value}}, in owner order, then file order. Returns
    {"compared": [{figure, value, file}], "difference": None or {figure, file, expected, worked}}: compared holds each figure that
    matched before the first difference (figure is <owner>/<name>), and worked is None for a figure that was not worked out. A figure
    of an engine owner whose name that engine's ROUNDED pattern matches (a figure rounded from fractional units or dollars) matches
    a worked number at most 1 away; every other figure matches only when same."""
    compared = []
    for entry in found:
        for name, expected in entry["figures"].items():
            got = worked.get(entry["owner"], {}).get(name)
            figure = "%s/%s" % (entry["owner"], name)
            if not _matches(entry["owner"], name, expected, got):
                return {"compared": compared, "difference": {"figure": figure, "file": entry["file"], "expected": expected, "worked": got}}
            compared.append({"figure": figure, "value": expected, "file": entry["file"]})
    return {"compared": compared, "difference": None}


def engine_owner(step):
    """The owner of the engine's figures of one step: step-<step>-engine."""
    return "step-%s-engine" % step


def owners(listed, steps):
    """The owners whose files the install compares, sorted: the ids of the listed plug-ins and the engine owner of each step of
    steps (the steps that are on)."""
    return sorted({item["id"] for item in listed} | {engine_owner(step) for step in steps})


def compare_steps(folder, dataset_folder, dataset, as_of, listed, steps, context, query=None, groups=plugins.GROUPS):
    """Works out every figure the files of the owners (listed plug-ins, and the engine owner of each step of steps) give and
    compares them with check. With no file to compare it returns at once and reads no table; otherwise it reads the tables of the
    dataset's manifest (query as tables.read takes it), calls plugins.figures once, with the plug-in groups named by groups, and
    works the figures of each engine owner that has a file through its module (ENGINES: step 1's figures.worked, step 2a's
    figures_2a.worked and step 3's figures_3.worked, each from its file's figures). A figure its module does not work out has no worked value."""
    found = read(folder, dataset, as_of, owners(listed, steps))
    if not found:
        return {"compared": [], "difference": None}
    present = {entry["owner"] for entry in found}
    tables = tables_module.read(manifest_module.load(dataset_folder), query)
    worked = plugins.figures([item for item in listed if item["id"] in present], tables, context, groups)
    for entry in found:
        for engine in ENGINES:
            if entry["owner"] == engine.OWNER:
                worked[entry["owner"]] = engine.worked(tables, context, entry["figures"])
    return check(found, worked)


def compare(folder, dataset_folder, dataset, as_of, listed, context, query=None, groups=plugins.GROUPS):
    """compare_steps for the listed plug-ins alone: no engine owner is compared."""
    return compare_steps(folder, dataset_folder, dataset, as_of, listed, [], context, query, groups)
