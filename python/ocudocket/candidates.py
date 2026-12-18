"""The candidate match (AD-27), pure: what to write for the candidates a recompute returned, given the rows held now.

A candidate record is a row of a custom object that carries the head HEAD. Its uid is <kind id>__<subject>, at most UID_LENGTH
characters; the kind id is at most KIND_LENGTH characters, the length of the kind attribute of every head object. match works out the plan the one candidate writer applies:

  returned, no row                       create: uid, kind, subject, state open and the declared attributes the candidate gives;
  returned, row open or confirmed        update: only the attributes whose values differ, state and issueUid kept; no step when none differs;
  not returned, row open or confirmed    withdraw: state withdrawn, issueUid kept;
  row settled, withdrawn or failed       nothing, returned or not.

A value the candidate gives for a number attribute is first rounded, half away from zero, to the decimals the product keeps of
it, so the match compares and writes what the record will hold; one that is not a number is refused before anything is written.

Nothing here reads a clock, a table or a file.
"""
import re
from decimal import ROUND_HALF_UP, Decimal, InvalidOperation

HEAD = ("uid", "kind", "subject", "state", "issueUid", "listedAt", "cause")
UID_LENGTH = 50
KIND_LENGTH = 32
LIVE = ("open", "confirmed")
NUMBER = re.compile(r"^[+-]?(\d+(\.\d*)?|\.\d+)$")


def uid(kind, subject):
    """The uid of a candidate: the kind, two underscores, the subject. A subject that is not a non-empty string, or a uid of
    more than UID_LENGTH characters, raises ValueError."""
    if not isinstance(kind, str) or not kind:
        raise ValueError("the kind of a candidate is a non-empty string")
    if not isinstance(subject, str) or not subject:
        raise ValueError("the subject of a candidate is a non-empty string")
    text = "%s__%s" % (kind, subject)
    if len(text) > UID_LENGTH:
        raise ValueError("the uid %s is %d characters and the most is %d" % (text, len(text), UID_LENGTH))
    return text


def _text(value):
    return "" if value is None else str(value)


def same(left, right):
    """Whether two values are the same: as decimals when both read as numbers, else as text, with null and "" equal."""
    one, two = _text(left), _text(right)
    if NUMBER.fullmatch(one) is not None and NUMBER.fullmatch(two) is not None:
        try:
            return Decimal(one) == Decimal(two)
        except InvalidOperation:
            pass
    return one == two


def _number(value, places, key, name):
    """The value of a number attribute as the product keeps it: text rounded half away from zero to places decimals. None and ""
    stay as they are; any other value that is not a decimal or an integer (a boolean included) raises ValueError naming the
    candidate and the attribute."""
    if value is None or value == "":
        return value
    text = value if isinstance(value, str) else (str(value) if isinstance(value, int) and not isinstance(value, bool) else None)
    if text is None or NUMBER.fullmatch(text) is None:
        raise ValueError("the candidate %s gives %s the value %r, and %s is a number" % (key, name, value, name))
    return str(Decimal(text).quantize(Decimal(1).scaleb(-places), rounding=ROUND_HALF_UP))


def match(returned, held, attributes, numbers=None):
    """The write plan: {"plan": [{"op": "create" | "update" | "withdraw", "uid", "values"}]}, sorted by uid. returned is the
    candidates of the recompute, [{uid, kind, subject, fields}]; held is the rows of the kinds that ran, [{uid, kind, subject,
    state, <attribute>: value}]; attributes is the declared attribute names of the object; numbers is {attribute: places} for its
    Numeric and Integer attributes (see _number). The head names among the attributes are neither compared nor copied, and a
    field that is no attribute is not stored. A uid returned twice raises ValueError."""
    stored = [name for name in attributes if name not in HEAD]
    places = numbers or {}
    rows = {row["uid"]: row for row in held}
    seen = set()
    plan = []
    for candidate in returned:
        if candidate["uid"] in seen:
            raise ValueError("the uid %s is returned twice" % candidate["uid"])
        seen.add(candidate["uid"])
        given = {name: candidate["fields"][name] for name in stored if name in candidate["fields"]}
        for name in given:
            if name in places:
                given[name] = _number(given[name], places[name], candidate["uid"], name)
        row = rows.get(candidate["uid"])
        if row is None:
            values = {"uid": candidate["uid"], "kind": candidate["kind"], "subject": candidate["subject"], "state": "open"}
            values.update(given)
            plan.append({"op": "create", "uid": candidate["uid"], "values": values})
        elif row.get("state") in LIVE:
            changed = {name: value for name, value in given.items() if not same(value, row.get(name))}
            if changed:
                plan.append({"op": "update", "uid": candidate["uid"], "values": changed})
    for key, row in rows.items():
        if key not in seen and row.get("state") in LIVE:
            plan.append({"op": "withdraw", "uid": key, "values": {"state": "withdrawn"}})
    return {"plan": sorted(plan, key=lambda step: step["uid"])}
