#!/usr/bin/env python3
"""The number of decisions that should be open on a dataset and an as-of date, from the expected files alone.

    python3 -I demo/expected-count.py <dataset> <asOf> [feature ...]

A feature is a name from the status call's list. The expected number of open decisions is the number of deadline figures in the
files of the listed features k, in expected/<dataset>/<asOf>/<k>.json: a kind that is loaded and open has a deadline, and a job
or an area has none (AD-21: only the files of the loaded plug-ins are read). A kind that is decided once holds <k>.deadline and
counts 1. A kind that is decided per part (short-today) names each part's deadline <k>.partNNN.deadline and counts 1 for each
part, as the product lists one decision for each (DW-809). A name that is not a plug-in id (it holds a slash, a capital letter or
any other character) has no file and counts for nothing.

<dataset> matches [A-Za-z0-9][A-Za-z0-9_-]* and <asOf> matches YYYY-MM-DD; anything else exits 2. The count is printed alone. When
the folder expected/<dataset>/<asOf> does not exist it prints `no expected files for <dataset> <asOf>` and exits 1.

The module functions, for the outside check, the many-presses tool and the route spec, which load this file by path:
open_decisions(root, dataset, as_of, features) and figure(root, dataset, as_of, owner, name); root is the folder that holds
expected/. Python 3.9 or later, standard library only.
"""
import json
import os
import re
import sys

PLAIN = re.compile(r"[A-Za-z0-9][A-Za-z0-9_-]*")
DATE = re.compile(r"[0-9]{4}-[0-9]{2}-[0-9]{2}")
OWNER = re.compile(r"[a-z0-9]+(-[a-z0-9]+)*")
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class NoExpected(Exception):
    """The folder expected/<dataset>/<asOf> does not exist."""


def folder(root, dataset, as_of):
    """The folder of one dataset and date, or ValueError for a name that is not plain or a date that is not YYYY-MM-DD."""
    if PLAIN.fullmatch(dataset) is None or DATE.fullmatch(as_of) is None:
        raise ValueError("the dataset or the as-of date is not a plain name")
    return os.path.join(root, "expected", dataset, as_of)


def figures_of(root, dataset, as_of, owner):
    """The figures of an owner's file as a dict, or None when the file is absent or not readable, or holds none.
    NoExpected when the folder of the dataset and date does not exist."""
    where = folder(root, dataset, as_of)
    if not os.path.isdir(where):
        raise NoExpected("no expected files for %s %s" % (dataset, as_of))
    if OWNER.fullmatch(owner) is None:
        return None
    try:
        with open(os.path.join(where, owner + ".json"), encoding="utf-8") as handle:
            data = json.load(handle)
    except (OSError, ValueError, RecursionError):
        return None
    figures = data.get("figures") if isinstance(data, dict) else None
    return figures if isinstance(figures, dict) else None


def figure(root, dataset, as_of, owner, name):
    """The value of one figure of an owner's file, or None when the file or the figure is absent or the file is not readable.
    NoExpected when the folder of the dataset and date does not exist."""
    figures = figures_of(root, dataset, as_of, owner)
    return figures.get(name) if figures is not None else None


def open_decisions(root, dataset, as_of, features):
    """How many deadline figures the features hold in their own files: <feature>.deadline counts 1 and each <feature>.partNNN.deadline
    counts 1 (a kind decided per part). NoExpected for a missing folder."""
    if not os.path.isdir(folder(root, dataset, as_of)):
        raise NoExpected("no expected files for %s %s" % (dataset, as_of))
    count = 0
    seen = set()
    for feature in features:
        if not isinstance(feature, str) or feature in seen:
            continue
        seen.add(feature)
        figures = figures_of(root, dataset, as_of, feature)
        if figures is None:
            continue
        if figures.get(feature + ".deadline") is not None:
            count += 1
        part = re.compile(re.escape(feature) + r"\.part[0-9]+\.deadline")
        count += sum(1 for name, value in figures.items() if value is not None and part.fullmatch(name) is not None)
    return count


def main(argv):
    if len(argv) < 3 or PLAIN.fullmatch(argv[1]) is None or DATE.fullmatch(argv[2]) is None:
        sys.stderr.write("usage: python3 -I demo/expected-count.py <dataset> <asOf> [feature ...]\n")
        return 2
    try:
        count = open_decisions(ROOT, argv[1], argv[2], argv[3:])
    except NoExpected as error:
        print(error)
        return 1
    print(count)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
