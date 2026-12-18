"""The mark of each row of a task check: the one place that decides whether a value matches the expected answer.

A row is {"now": <text>, "expected": <text or None>}. A row matches when the two are the same plain decimal number (so "7.5" is
"7.50" and "94" is "94.0"), or else the same text. same is also the comparison of the install's reference figures
(ocudocket_io.expected.same calls it), so a task check and the install never disagree about a match, except that the install
also accepts a rounded figure of an engine owner (its ROUNDED names) one unit away (ocudocket_io.expected.check). A row that does not match
is changed when an action has been applied since
the saved copy, else it differs: the first reads as changed since the list was last fresh, the second as a mismatch. A check that
compared nothing marks nothing. This module is not a plug-in: it has no STEP, and it imports nothing outside the standard
library.
"""
import re
from decimal import Decimal, InvalidOperation

NUMBER = re.compile(r"^-?\d+(\.\d+)?$")

MATCHES = "matches"
CHANGED = "changed"
DIFFERS = "differs"


def number(value):
    """The Decimal of an integer or of a text that holds a plain decimal number, else None (a boolean is not a number)."""
    if isinstance(value, bool):
        return None
    if isinstance(value, int):
        return Decimal(value)
    if isinstance(value, str) and NUMBER.fullmatch(value) is not None:
        try:
            return Decimal(value)
        except InvalidOperation:
            return None
    return None


def same(now, expected):
    """Whether the two values are the same figure: equal as numbers when both are plain decimal numbers or integers, else equal
    values of one type. A missing value on either side is never the same."""
    left, right = number(now), number(expected)
    if left is not None and right is not None:
        return left == right
    return now is not None and expected is not None and type(now) is type(expected) and now == expected


def mark_rows(rows, compared, action_applied):
    """{"marks": [...], "task_matches": bool or None} for the rows. marks holds one entry for each row: "matches", "changed" or
    "differs", or None for every row when compared is false. task_matches is true when no mark is "differs"; a compared check with
    no rows has no data, so its task_matches is None: neither a match nor a mismatch, because nothing was compared."""
    if not compared:
        return {"marks": [None for _ in rows], "task_matches": True}
    marks = []
    for row in rows:
        if same(row.get("now"), row.get("expected")):
            marks.append(MATCHES)
        else:
            marks.append(CHANGED if action_applied else DIFFERS)
    return {"marks": marks, "task_matches": None if len(rows) == 0 else DIFFERS not in marks}
