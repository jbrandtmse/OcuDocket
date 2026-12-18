#!/usr/bin/env python3
"""Shared by ci/tests/demo-broker-query.test.sh and demo/tests/proxy.test.sh (Story 18.11, DW-74): the request states of the dashboards
(demo/broker-states.json) as bodies, and the changed bodies that the proxy's rule must refuse.

  python3 -I ci/tests/demo-broker-states-lib.py write <folder>   writes pass-NN.body (one sample of each kind) and refuse-NN.body with
                                                                  refuse-NN.label (the changes), and prints the two counts

Standard library only.
"""
import importlib.util
import os
import random
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))


def generator():
    spec = importlib.util.spec_from_file_location("brokerstates", os.path.join(ROOT, "demo", "broker-states.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


G = generator()


def compiled(pattern=None):
    """The rule's pattern as Python reads it: the end of the text is \\Z, as in Go's regexps (a $ here would allow a final newline)."""
    pattern = G.pattern() if pattern is None else pattern
    assert pattern.endswith("$")
    return re.compile(pattern[:-1] + r"\Z")


def parts_of(kind, rng):
    """[(key, [(text, type, piece)])]: one sample of the kind, each piece with its type (lit, alt or slot)."""
    out = []
    for key, pieces in kind["fields"]:
        row = []
        for piece in pieces:
            if isinstance(piece, str):
                row.append((piece, "lit", piece))
            elif "alt" in piece:
                row.append((rng.choice(piece["alt"]), "alt", piece))
            else:
                row.append((G.SLOTS[piece["slot"]][1](rng), "slot", piece))
        out.append((key, row))
    return out


def join(parts):
    return "&".join(key + "=" + "".join(text for text, _, _ in row) for key, row in parts)


def sample(kind, seed=1):
    return join(parts_of(kind, random.Random(seed)))


def outside(piece):
    """A value of a slot or alternative that the slot or list does not allow."""
    if "alt" in piece:
        return "x" + piece["alt"][0]
    return {
        "event": "x" * 127,
        "event107": "x" * 106,
        "t43": "x" * 42,
        "t22": "x" * 21,
        "t50": "x" * 51,
        "blob": "x" * 99,
        "digits": "x",
        "small": "1234",
        "index": "12345",
        "counter": "x",
        "number": "1x",
        "widget": "7",
    }[piece["slot"]]


def changes(kind, parts, others):
    """[(label, body)]: the sample with one thing changed, each of which the rule must refuse."""
    out = []
    n = len(parts)
    for fi, (key, row) in enumerate(parts):
        for pi, (text, type_, piece) in enumerate(row):
            def put(new):
                fields = [(k, [t for t, _, _ in r]) for k, r in parts]
                fields[fi][1][pi] = new
                return "&".join(k + "=" + "".join(r) for k, r in fields)
            if type_ == "lit":
                out.append(("%s: a literal of the state followed by a space (field %d, part %d)" % (kind["name"], fi, pi), put(text + "%20")))
                if text:
                    out.append(("%s: a literal of the state with its last character gone (field %d, part %d)" % (kind["name"], fi, pi), put(text[:-1])))
            else:
                out.append(("%s: a value outside what the slot or the list allows (field %d, part %d)" % (kind["name"], fi, pi), put(outside(piece))))
        fields = [(k, "".join(t for t, _, _ in r)) for k, r in parts]
        out.append(("%s: field %d left out" % (kind["name"], fi), "&".join(k + "=" + v for i, (k, v) in enumerate(fields) if i != fi)))
        out.append(("%s: field %d empty" % (kind["name"], fi), "&".join(k + "=" + ("" if i == fi else v) for i, (k, v) in enumerate(fields))))
        if fi + 1 < n:
            swapped = list(fields)
            swapped[fi], swapped[fi + 1] = swapped[fi + 1], swapped[fi]
            out.append(("%s: fields %d and %d in the other order" % (kind["name"], fi, fi + 1), "&".join(k + "=" + v for k, v in swapped)))
        out.append(("%s: field %d twice" % (kind["name"], fi), "&".join([k + "=" + v for k, v in fields] + [fields[fi][0] + "=" + fields[fi][1]])))
    body = join(parts)
    out.append(("%s: one more field after the state" % kind["name"], body + "&k=1"))
    out.append(("%s: one more field before the state" % kind["name"], "k=1&" + body))
    out.append(("%s: a statement as one more field" % kind["name"], body + "&k=SELECT%20x%20FROM%20y"))
    out.append(("%s: a final newline" % kind["name"], body + "\n"))
    out.append(("%s: a final separator" % kind["name"], body + "&"))
    out.append(("%s: a leading separator" % kind["name"], "&" + body))
    out.append(("%s: the state twice" % kind["name"], body + "&" + body))
    out.append(("%s: the state and another kind's" % kind["name"], body + "&" + others))
    out.append(("%s: the state with a space" % kind["name"], body.replace("&", "&%20", 1)))
    out.append(("%s: the state in lower case" % kind["name"], body.lower()))
    return out


def all_changes(seed=1):
    """The changes of one seed's samples that really change the body (a change of an empty field to empty is dropped)."""
    kinds = G.load()
    rng = random.Random(seed)
    out = []
    for i, kind in enumerate(kinds):
        parts = parts_of(kind, rng)
        others = sample(kinds[(i + 1) % len(kinds)], seed + 1)
        body = join(parts)
        out.extend(c for c in changes(kind, parts, others) if c[1] != body)
    # bodies that are not a state at all
    out.append(("an empty body", ""))
    out.append(("one field only", "k1=1"))
    out.append(("a statement as the whole body", "SELECT%20x%20FROM%20y"))
    out.append(("a statement after the first field", "k1=1&SELECT%20x%20FROM%20y"))
    out.append(("a comment opener and a statement", "k1=%2F%2Ax%2A%2FSELECT%20x"))
    out.append(("a byte outside ASCII", "k1=\u00e9"))
    out.append(("a control byte", "k1=a\x01b"))
    return out


def element_changes(seed=1, step=1):
    """[(label, body)]: for each recorded kind that has a field holding a long list of elements (the page's state), the sample with each
    element in turn (every step-th one) changed, apart from those the state lets vary (a session token, a number, a message): the
    element with a space added, with x in front and, if it is not empty, emptied. Each must be refused."""
    kinds = G.load()
    rng = random.Random(seed)
    out = []
    for kind in kinds:
        parts = parts_of(kind, rng)
        for fi, (key, row) in enumerate(parts):
            text = ""
            free = []
            for t, type_, _ in row:
                if type_ != "lit":
                    free.append((len(text), len(text) + len(t)))
                text += t
            if text.count("%01") < 20:
                continue  # only the field that holds the page's list of elements
            at = 0
            for i, element in enumerate(text.split("%01")):
                span = (at, at + len(element))
                at += len(element) + 3
                if i % step or any(a <= span[1] and span[0] <= b for a, b in free):
                    continue
                for what, new in (("with a space added", element + "%20"), ("with x in front", "x" + element), ("emptied", "")):
                    if new == element:
                        continue
                    pieces = text.split("%01")
                    pieces[i] = new
                    fields = ["%s=%s" % (k, "%01".join(pieces) if k == key else "".join(t for t, _, _ in r)) for k, r in parts]
                    out.append(("%s: element %d of the state %s" % (kind["name"], i, what), "&".join(fields)))
    return out


SEEDS = (1, 2, 3, 4, 5)


def refused_changes(seed):
    """The changes of this seed that the rule refuses, and the labels of those it passes."""
    rule = compiled()
    rows = all_changes(seed) + semantic(G.load(), seed)
    return [r for r in rows if not rule.search(r[1])], [r[0] for r in rows if rule.search(r[1])]


def holes():
    """The changes that pass under every seed: a change of the state that the rule does not see. A change that passes under one seed
    only turned the sample into another valid one by chance (a digit of a slot taking the place of the character removed)."""
    sets = [set(refused_changes(seed)[1]) for seed in SEEDS]
    common = set.intersection(*sets)
    return sorted(common), sorted(set.union(*sets))


def semantic(kinds, seed=1):
    """[(label, body)]: changes of what a state asks for, made on the kinds' samples: another cube, no query text, a filter and a
    restriction put in where the state holds none, a class name put in, and for each list of values (the cubes and their numbers) a
    value that is not in the list: a cube the dashboards do not use, and one cube's name with another cube's number; and text typed into
    the portal's search box, whose value the states pin to empty."""
    out = []
    for kind in kinds:
        body = sample(kind, seed)
        parts = parts_of(kind, random.Random(seed))
        for key, row in parts:
            for pi, (text, type_, piece) in enumerate(row):
                if type_ != "alt" or "%04en" not in text:
                    continue
                name, number = text.rsplit("%04en", 1)
                numbers = {a.rsplit("%04en", 1)[1] for a in piece["alt"] if a.rsplit("%04en", 1)[0] != name}
                changed = [("a cube that the dashboards do not use", "OCUDOCKETNOSUCH%04en" + number)]
                changed += [("the name of one cube with the number of another", name + "%04en" + other) for other in sorted(numbers)[:1]]
                for what, new in changed:
                    fields = ["%s=%s" % (k, "".join(new if (k == key and i == pi) else t for i, (t, _, _) in enumerate(r))) for k, r in parts]
                    out.append(("%s: %s in the list of cubes (field %s)" % (kind["name"], what, key), "&".join(fields)))
        w6 = dict(f.split("=", 1) for f in body.split("&")).get("WARG_6", "")
        els = w6.split("%01")
        if kind["name"].startswith("portal-") and len(els) > 189 and els[188] == "":
            for typed in ("Revenue", "x%20y"):
                out.append(("%s: text typed into the portal's search box" % kind["name"], body.replace("WARG_6=" + w6, "WARG_6=" + "%01".join(els[:188] + [typed] + els[189:]), 1)))
        if "OcuDocketInventory" in body:
            out.append(("%s: the cube named by the state replaced by another" % kind["name"], body.replace("OcuDocketInventory", "OcuDocketOnTime")))
        for what, value in (("a filter", "%25FILTER%20x"), ("a restriction", "ID%3C0"), ("a class name", "SC.NoSuchKpi")):
            m = re.search(r"(%01)(%01)", body)
            if m:
                out.append(("%s: %s put in where the state holds nothing" % (kind["name"], what), body[: m.start(2)] + value + body[m.start(2):]))
    return out


def main(argv):
    if len(argv) == 3 and argv[1] == "write":
        folder = argv[2]
        kinds = G.load()
        for i, kind in enumerate(kinds):
            with open(os.path.join(folder, "pass-%02d.body" % i), "w") as handle:
                handle.write(sample(kind, 7 + i))
        rows = refused_changes(7)[0]
        for i, (label, body) in enumerate(rows):
            with open(os.path.join(folder, "refuse-%03d.body" % i), "w", newline="") as handle:
                handle.write(body)
            with open(os.path.join(folder, "refuse-%03d.label" % i), "w") as handle:
                handle.write(label)
        print(len(kinds), len(rows))
        return 0
    sys.stderr.write(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
