#!/usr/bin/env python3
"""Checks the text of the Open Exchange listing before the owner submits it (Python standard library only; nothing is started).

  python3 ci/listing-check.py <file>

Three checks, one PASS or FAIL line each, and exit 1 on any FAIL (exit 2 on a usage error or an unreadable file):
  - the file holds the README's TL;DR (docs/readme/01-tldr.md, the paragraphs under its "## TL;DR" heading) word for word: runs of
    white space count as one space, and hidden comments (<!-- ... -->, the markers of the TL;DR's figures) are dropped from both
    texts, so a listing may hold them or not; nothing else is changed;
  - the file holds the demo's address, https://demo.ocudocket.com/;
  - no bracketed marker is left: no text that starts [AFTER, [CHECK, [Paste, [OWNER, [COUNT or [CONFIRM AT RELEASE (one FAIL line for
    each, with its line number).
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEMO = "https://demo.ocudocket.com/"
MARKERS = ("[AFTER", "[CHECK", "[Paste", "[OWNER", "[COUNT", "[CONFIRM AT RELEASE")


def squeeze(text):
    return " ".join(text.split())


def drop_comments(text):
    return re.sub(r"<!--.*?-->", "", text, flags=re.S)


def tldr(root):
    """The README's TL;DR: the lines under the "## TL;DR" heading up to the next heading, joined, without its hidden comments."""
    with open(os.path.join(root, "docs", "readme", "01-tldr.md"), encoding="utf-8") as handle:
        lines = handle.read().split("\n")
    start = lines.index("## TL;DR") + 1
    found = []
    for line in lines[start:]:
        if line.startswith("#"):
            break
        found.append(line)
    return squeeze(drop_comments(" ".join(found)))


def check(text, root=ROOT):
    """The result lines, as (ok, line)."""
    results = []
    if tldr(root) in squeeze(drop_comments(text)):
        results.append((True, "PASS the listing holds the README's TL;DR word for word"))
    else:
        results.append((False, "FAIL the listing does not hold the README's TL;DR (docs/readme/01-tldr.md) word for word"))
    if DEMO in text:
        results.append((True, "PASS the listing holds the demo's address %s" % DEMO))
    else:
        results.append((False, "FAIL the listing does not hold the demo's address %s" % DEMO))
    left = []
    for number, line in enumerate(text.split("\n"), 1):
        for marker in MARKERS:
            if marker in line:
                left.append("FAIL line %d holds the marker %s" % (number, marker))
    if left:
        results.extend((False, line) for line in left)
    else:
        results.append((True, "PASS no bracketed marker is left"))
    return results


def main(argv):
    if len(argv) != 2:
        sys.stderr.write("usage: python3 ci/listing-check.py <file>\n")
        return 2
    try:
        with open(argv[1], encoding="utf-8") as handle:
            text = handle.read()
    except (OSError, UnicodeDecodeError) as error:
        sys.stderr.write("listing-check: %s cannot be read: %s\n" % (argv[1], error.__class__.__name__))
        return 2
    results = check(text)
    for _ok, line in results:
        print(line)
    return 0 if all(ok for ok, _line in results) else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
