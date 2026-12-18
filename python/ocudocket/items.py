"""The item interface of a decision kind and of a job (step 2a): what a plug-in of the kinds or jobs group returns from detect, what
it returns from plan, and the one canonical text that is stored of it. Standard library only (AD-1); it reads no clock, no table and
no file.

A candidate that detect returns has exactly these keys (anything else is refused):

  subject      a non-empty string; the uid of the record is <kind>__<subject> (candidates.uid)
  params       {name: V}, the parameters of the item's sentences (optional)
  facts        [{key, params?, figure?: V, counts?: {count, total}, notes?: [key]}] (optional)
  rows         {columns: [key], main: column index, rows: [{kind: "total" | "row" | "left-out", cells: [V], changedBy?: [option id],
               note?: key, chasedAt?: instant}]}: one total row first, the left-out rows last, each with a note. A row (not the total
               row) may carry chasedAt, the instant a shipment was marked chased (YYYY-MM-DDTHH:MM:SSZ): a field of its own, never in a
               sentence and never stored. The cell of the total row at main is
               the item's main number: for a decision, its moneyAtRisk as money, or a count that the kind names as its main number;
               for a job, its amount (when it has one). Rows are never stored: they
               are worked again when read (rows below), and a job's changedBy is empty.
  decisions (group kinds) add
    deadline     YYYY-MM-DD
    moneyAtRisk  money
    options      [{id, productNumber, labels, params?, effect?: [{key, before: V, after: V}], amount: money or None, notes?: [key]}]:
                 an id is lowercase words joined by hyphens, an id and a productNumber (an integer, 1 or more) belong to one option,
                 labels are some of recommended, cautious and leave-as-is, and exactly one option is recommended; an option's effect
                 holds at most EFFECT_LINES lines, and its amount is never negative
    weeks        {columns: [key or {key, fallback}], weeks: [{week: YYYY-MM-DD, cells: [V]}]} (optional): a column is a catalog key of
                 the kind, or {key, fallback}, two such keys: the heading is the key's text when the catalog holds it, else the
                 fallback's (Shape.WeeksOf)
  jobs (group jobs) add
    amount       money or None, never negative
    effect       [{key, before: V, after: V}], checked exactly as an option's effect lines are (optional): the job's effect before and
                 after, which the press states and the log entry keeps

An effect holds at most EFFECT_LINES (4) lines. The press record keeps the effect that a press states in 1024 characters: a served
line is 74 characters of JSON frame, and with a name of 80 characters, a text of 32 and a value of 16 it is 250, which makes 1,005 for
4 lines in compact JSON. Detect bounds what it can see: the lines (EFFECT_LINES) and each figure's value as written (EFFECT_VALUE,
16 characters: the money string, the digits of a number or a count, the date). It cannot see a rendered name or text, which the
catalog makes: stop buying's catalog test bounds the rendered name of its effect line at 80 characters and its figure text at 32,
and any rendered effect longer than the press record holds is refused when the press record is begun, before anything changes.
An option's amount
and a job's amount are the amount a press shows, so a negative one is refused at detect and every served amount passes the amount
check of the API. A fact's figure and an effect's figures may be negative.

money is a two-place decimal string ("1234.50"); a float is refused. A key is a catalog key of the kind: it starts with the kind id
and a dot. V is a typed value, one of {"money": "123.45"}, {"number": 12}, {"count": 3, "unit": key} (the words of the count are
<unit>.one and <unit>.many), {"date": "2026-12-11"}, {"at": "2026-12-11T14:05:00Z"}, {"key": "<kind>.<thing>.<part>"} (a catalog key
of the item's own kind, three segments, in a parameter or a row cell only) and, in a row cell only, {"text": "..."}; the helpers money,
number, count, date, text, keyed and at make them. What is stored (params, a fact's params, an option's params, an effect's
before and after, a week's cells) holds catalog keys, option ids, labels, booleans, null and money, number, count, date and at
values and, in a parameter, key values, never a text: free text is refused there, and a text is accepted only in a row cell, which
is never stored. A parameter takes a money, number, count, date, at or key (Shape renders a key parameter through the kind's
catalog: a key the catalog does not hold, or of another kind, shows the kind's unit.one or unit.many when it ends in .one or .many,
otherwise the kind's subject.fallback, and with neither the item is refused; the entry of a key that the catalog holds may hold
placeholders, which Shape fills from the other parameters of the same object that are no such key, one level), a figure (a fact's, an effect's) is a money,
number, count or date, a week's cell is a figure, and a row cell is a figure, a text or a key (Shape.RowsOf renders a key cell into
the cell's text and value). An instant is for a record text only (an option's .record key, written with its date and "UTC"): a
sentence the screen shows never holds a clock time (AD-15), so the renderer refuses a parameter that holds an instant there, and the
item cannot be served.

fields stores everything but the subject and the rows as one canonical JSON text, {"detail": <text>}: the keys sorted, no space, the
defaults written out, and "group" and "acts" (whether the module has a plan) added; the same item always gives the same text, and
the text is at most DETAIL_LENGTH characters. plan(tables, context, candidate, option) of a module returns {"operations":
[{op: "set" | "create" | "delete", object, uid, values?}], "logRecord": a non-empty dict of plain data (strings, integers, booleans,
None, and lists and dicts of them, such as a pack list; AD-11) or None}; the uid of a create is
created_uid(candidate uid, its 1-based place in operations), a value may name the uid of an earlier create and never of a later one,
and the string "@now" stands for the time the plan is run. check_plan checks and returns a plan.

Every refusal is a ValueError that names the candidate uid and the field.
"""
import datetime
import json
import re
from decimal import ROUND_HALF_UP, Decimal, InvalidOperation

from ocudocket import candidates

GROUPS = ("kinds", "jobs")
DETAIL_LENGTH = 32000
EFFECT_LINES = 4
EFFECT_VALUE = 16
LABELS = ("recommended", "cautious", "leave-as-is")
OPERATIONS = ("set", "create", "delete")

MONEY = re.compile(r"^-?[0-9]+\.[0-9]{2}$")
DATE = re.compile(r"^[0-9]{4}-[0-9]{2}-[0-9]{2}$")
INSTANT = re.compile(r"^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$")
IDENTIFIER = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
KEY = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*(\.[a-z0-9]+(-[a-z0-9]+)*)+$")
PARAMETER = re.compile(r"^[a-z][A-Za-z0-9]*$")
PLACE = Decimal("0.01")

DECISION_KEYS = {"subject", "params", "facts", "rows", "deadline", "moneyAtRisk", "options", "weeks"}
JOB_KEYS = {"subject", "params", "facts", "rows", "amount", "effect"}
FACT_KEYS = {"key", "params", "figure", "counts", "notes"}
OPTION_KEYS = {"id", "productNumber", "labels", "params", "effect", "amount", "notes"}
ROW_KEYS = {"kind", "cells", "changedBy", "note", "chasedAt"}
PLAN_KEYS = {"operations", "logRecord"}
OPERATION_KEYS = {"op", "object", "uid", "values"}


def _is_int(value):
    return isinstance(value, int) and not isinstance(value, bool)


def _money_text(value):
    """The two-place decimal string of a money: a string already of that form, or an integer or a Decimal rounded half up to two
    places. A float or anything else raises ValueError."""
    if isinstance(value, str):
        if MONEY.fullmatch(value) is None:
            raise ValueError("%r is not a decimal string of two places" % (value,))
        return value
    if _is_int(value) or isinstance(value, Decimal):
        try:
            amount = Decimal(value)
            if not amount.is_finite():
                raise InvalidOperation
            return format(amount.quantize(PLACE, rounding=ROUND_HALF_UP), "f")
        except InvalidOperation:
            raise ValueError("%r is not a number that fits two decimal places" % (value,)) from None
    raise ValueError("%r is a %s, and money is a decimal string (a float is refused)" % (value, type(value).__name__))


def _real_date(text):
    if not isinstance(text, str) or DATE.fullmatch(text) is None:
        return False
    try:
        datetime.date.fromisoformat(text)
    except ValueError:
        return False
    return True


def _real_instant(text):
    if not isinstance(text, str) or INSTANT.fullmatch(text) is None:
        return False
    try:
        datetime.datetime.strptime(text, "%Y-%m-%dT%H:%M:%SZ")
    except ValueError:
        return False
    return True


def money(value):
    """The typed value {"money": "123.45"} of a decimal string of two places, an integer or a Decimal (rounded half up to two
    places). A float is refused with ValueError."""
    return {"money": _money_text(value)}


def number(value):
    """The typed value {"number": n} of an integer; anything else, a float included, is refused with ValueError."""
    if not _is_int(value):
        raise ValueError("%r is not an integer" % (value,))
    return {"number": value}


def count(value, unit):
    """The typed value {"count": n, "unit": key} of a whole number of 0 or more and the key of its words (<unit>.one, <unit>.many)."""
    if not _is_int(value) or value < 0:
        raise ValueError("%r is not a whole number of 0 or more" % (value,))
    if not isinstance(unit, str) or KEY.fullmatch(unit) is None:
        raise ValueError("%r is not the key of a unit" % (unit,))
    return {"count": value, "unit": unit}


def date(value):
    """The typed value {"date": "YYYY-MM-DD"} of a calendar date, as text or as a datetime.date."""
    text = value.isoformat() if isinstance(value, datetime.date) and not isinstance(value, datetime.datetime) else value
    if not _real_date(text):
        raise ValueError("%r is not a calendar date YYYY-MM-DD" % (value,))
    return {"date": text}


def text(value):
    """The typed value {"text": s} of a string."""
    if not isinstance(value, str):
        raise ValueError("%r is not a string" % (value,))
    return {"text": value}


def keyed(key):
    """The typed value {"key": K} of a catalog key of three segments, <kind>.<thing>.<part>."""
    if not isinstance(key, str) or KEY.fullmatch(key) is None or key.count(".") != 2:
        raise ValueError("%r is not a catalog key of three segments" % (key,))
    return {"key": key}


def at(value):
    """The typed value {"at": "YYYY-MM-DDTHH:MM:SSZ"} of an instant in UTC."""
    if not _real_instant(value):
        raise ValueError("%r is not an instant YYYY-MM-DDTHH:MM:SSZ" % (value,))
    return {"at": value}


def created_uid(uid, place):
    """The uid of the record that the create at the 1-based place of a plan's operations makes: <candidate uid>__<place>."""
    if not isinstance(uid, str) or not uid:
        raise ValueError("the uid of a candidate is a non-empty string")
    if not _is_int(place) or place < 1:
        raise ValueError("the place of an operation is a whole number from 1")
    return "%s__%d" % (uid, place)


class _Check:
    """The checks of one candidate: every refusal names its uid and the field."""

    def __init__(self, uid, kind):
        self.uid = uid
        self.kind = kind

    def refuse(self, field, reason):
        raise ValueError("the candidate %s: %s %s" % (self.uid, field, reason))

    def mapping(self, field, value, allowed, required=()):
        if not isinstance(value, dict):
            self.refuse(field, "is not an object")
        for name in value:
            if not isinstance(name, str):
                self.refuse(field, "has a key that is not a string")
        for name in sorted(value):
            if allowed is not None and name not in allowed:
                self.refuse(field, "has the key %s, which the interface does not know" % name)
        for name in required:
            if name not in value:
                self.refuse(field, "lacks the key %s" % name)

    def sequence(self, field, value):
        if not isinstance(value, list):
            self.refuse(field, "is not a list")

    def key(self, field, value):
        if not isinstance(value, str) or KEY.fullmatch(value) is None:
            self.refuse(field, "%r is not a catalog key" % (value,))
        if not value.startswith(self.kind + "."):
            self.refuse(field, "%s is not a key of the kind %s (it must start with %s.)" % (value, self.kind, self.kind))

    def keys(self, field, value):
        self.sequence(field, value)
        for place, one in enumerate(value):
            self.key("%s[%d]" % (field, place), one)
        return list(value)

    def headings(self, field, value):
        """A list of column headings: each a catalog key of the kind, or {key, fallback} of two such keys (the fallback is shown when
        the catalog lacks the key). Anything else is refused."""
        self.sequence(field, value)
        found = []
        for place, one in enumerate(value):
            name = "%s[%d]" % (field, place)
            if isinstance(one, dict):
                self.mapping(name, one, {"key", "fallback"}, ("key", "fallback"))
                self.key(name + ".key", one["key"])
                self.key(name + ".fallback", one["fallback"])
                found.append({"key": one["key"], "fallback": one["fallback"]})
            else:
                self.key(name, one)
                found.append(one)
        return found

    def money(self, field, value):
        try:
            return _money_text(value)
        except ValueError as error:
            self.refuse(field, "is not money: %s" % error)

    def money_or_none(self, field, value):
        return None if value is None else self.money(field, value)

    def amount(self, field, value):
        """The amount of an option or a job: a money that is not negative, or None."""
        found = self.money_or_none(field, value)
        if found is not None and found.startswith("-"):
            self.refuse(field, "is %s, and an amount is never negative" % found)
        return found

    def calendar_date(self, field, value):
        if not _real_date(value):
            self.refuse(field, "%r is not a calendar date YYYY-MM-DD" % (value,))
        return value

    def typed(self, field, value, kinds):
        """The typed value, copied, when it is one of the kinds of V named (money, number, count, date, text, key, at)."""
        if not isinstance(value, dict):
            self.refuse(field, "is not a typed value")
        names = sorted(name for name in value if name != "unit")
        if len(names) != 1 or names[0] not in kinds or (("unit" in value) != (names[0] == "count")):
            self.refuse(field, "is not a typed value of the kinds %s: %r" % (", ".join(kinds), value))
        name = names[0]
        if name == "key":
            self.key(field, value["key"])
        try:
            if name == "key":
                return keyed(value["key"])
            if name == "money":
                if not isinstance(value["money"], str):
                    raise ValueError("a money value is a string, and %r is not" % (value["money"],))
                return money(value["money"])
            if name == "number":
                return number(value["number"])
            if name == "count":
                found = count(value["count"], value["unit"])
                if not found["unit"].startswith(self.kind + "."):
                    raise ValueError("the unit %s is not a key of the kind %s (it must start with %s.)" % (found["unit"], self.kind, self.kind))
                return found
            if name == "date":
                return date(value["date"])
            if name == "text":
                return text(value["text"])
            return at(value["at"])
        except ValueError as error:
            self.refuse(field, "is not a valid %s: %s" % (name, error))

    def parameters(self, field, value):
        if value is None:
            return {}
        self.mapping(field, value, None)
        result = {}
        for name in sorted(value):
            if PARAMETER.fullmatch(name) is None:
                self.refuse(field, "has the parameter name %r, which is not a lowercase letter and then letters and digits" % name)
            result[name] = self.typed("%s.%s" % (field, name), value[name], ("money", "number", "count", "date", "at", "key"))
        return result

    def facts(self, value):
        if value is None:
            return []
        self.sequence("facts", value)
        found = []
        for place, fact in enumerate(value):
            field = "facts[%d]" % place
            self.mapping(field, fact, FACT_KEYS, ("key",))
            self.key(field + ".key", fact["key"])
            one = {"key": fact["key"], "params": self.parameters(field + ".params", fact.get("params")), "notes": self.keys(field + ".notes", fact.get("notes", []))}
            if "figure" in fact:
                one["figure"] = self.typed(field + ".figure", fact["figure"], ("money", "number", "count", "date"))
            if "counts" in fact:
                counts = fact["counts"]
                self.mapping(field + ".counts", counts, {"count", "total"}, ("count", "total"))
                if not _is_int(counts["count"]) or not _is_int(counts["total"]) or counts["total"] < 1 or not 0 <= counts["count"] <= counts["total"]:
                    self.refuse(field + ".counts", "is not a count of whole numbers within a total of 1 or more: %r" % (counts,))
                one["counts"] = {"count": counts["count"], "total": counts["total"]}
            found.append(one)
        return found

    def options(self, value):
        self.sequence("options", value)
        if not value:
            self.refuse("options", "is empty, and a decision has at least one option")
        found = []
        ids = set()
        numbers = set()
        for place, option in enumerate(value):
            field = "options[%d]" % place
            self.mapping(field, option, OPTION_KEYS, ("id", "productNumber", "labels", "amount"))
            name = option["id"]
            if not isinstance(name, str) or IDENTIFIER.fullmatch(name) is None:
                self.refuse(field + ".id", "%r is not lowercase words joined by hyphens" % (name,))
            if name in ids:
                self.refuse(field + ".id", "%s is the id of two options" % name)
            ids.add(name)
            product = option["productNumber"]
            if not _is_int(product) or product < 1:
                self.refuse(field + ".productNumber", "%r is not a whole number of 1 or more" % (product,))
            if product in numbers:
                self.refuse(field + ".productNumber", "%d is the number of two options" % product)
            numbers.add(product)
            labels = option["labels"]
            self.sequence(field + ".labels", labels)
            for label in labels:
                if label not in LABELS:
                    self.refuse(field + ".labels", "has %r, which is none of %s" % (label, ", ".join(LABELS)))
            if len(set(labels)) != len(labels):
                self.refuse(field + ".labels", "names a label twice")
            lines = self.effect(field + ".effect", option.get("effect", []))
            found.append({
                "id": name,
                "productNumber": product,
                "labels": list(labels),
                "params": self.parameters(field + ".params", option.get("params")),
                "effect": lines,
                "amount": self.amount(field + ".amount", option["amount"]),
                "notes": self.keys(field + ".notes", option.get("notes", [])),
            })
        recommended = sum(1 for option in found if "recommended" in option["labels"])
        if recommended != 1:
            self.refuse("options", "has %d options labeled recommended, and exactly one is" % recommended)
        return found

    def effect(self, field, effect):
        """The checked effect lines [{key, before, after}] of an option or a job: each key a catalog key, each value a figure."""
        self.sequence(field, effect)
        if len(effect) > EFFECT_LINES:
            self.refuse(field, "has %d effect lines, and the most is %d" % (len(effect), EFFECT_LINES))
        lines = []
        for place, line in enumerate(effect):
            line_field = "%s[%d]" % (field, place)
            self.mapping(line_field, line, {"key", "before", "after"}, ("key", "before", "after"))
            self.key(line_field + ".key", line["key"])
            figures = ("money", "number", "count", "date")
            lines.append({"key": line["key"], "before": self.figure(line_field + ".before", line["before"], figures), "after": self.figure(line_field + ".after", line["after"], figures)})
        return lines

    def figure(self, field, value, kinds):
        """The typed value of an effect line (typed), refused when its value as written is longer than EFFECT_VALUE characters."""
        found = self.typed(field, value, kinds)
        written = str(found[next(name for name in found if name != "unit")])
        if len(written) > EFFECT_VALUE:
            self.refuse(field, "is written in %d characters (%s), and the most is %d" % (len(written), written, EFFECT_VALUE))
        return found

    def weeks(self, value):
        self.mapping("weeks", value, {"columns", "weeks"}, ("columns", "weeks"))
        columns = self.headings("weeks.columns", value["columns"])
        self.sequence("weeks.weeks", value["weeks"])
        found = []
        for place, week in enumerate(value["weeks"]):
            field = "weeks.weeks[%d]" % place
            self.mapping(field, week, {"week", "cells"}, ("week", "cells"))
            self.sequence(field + ".cells", week["cells"])
            if len(week["cells"]) != len(columns):
                self.refuse(field + ".cells", "holds %d cells for %d columns" % (len(week["cells"]), len(columns)))
            found.append({
                "week": self.calendar_date(field + ".week", week["week"]),
                "cells": [self.typed("%s.cells[%d]" % (field, cell), one, ("money", "number", "count", "date")) for cell, one in enumerate(week["cells"])],
            })
        return {"columns": columns, "weeks": found}

    def rows(self, value, option_ids, main):
        self.mapping("rows", value, {"columns", "main", "rows"}, ("columns", "main", "rows"))
        columns = self.keys("rows.columns", value["columns"])
        position = value["main"]
        if not _is_int(position) or not 0 <= position < len(columns):
            self.refuse("rows.main", "%r is not the place of one of the %d columns" % (position, len(columns)))
        self.sequence("rows.rows", value["rows"])
        found = []
        left_out = False
        for place, row in enumerate(value["rows"]):
            field = "rows.rows[%d]" % place
            self.mapping(field, row, ROW_KEYS, ("kind", "cells"))
            kind = row["kind"]
            if kind not in ("total", "row", "left-out"):
                self.refuse(field + ".kind", "%r is none of total, row and left-out" % (kind,))
            if (kind == "total") != (place == 0):
                self.refuse(field + ".kind", "is %s, and the first row, and only the first, is the total row" % kind)
            if left_out and kind != "left-out":
                self.refuse(field + ".kind", "is %s after a left-out row, and the left-out rows come last" % kind)
            left_out = left_out or kind == "left-out"
            self.sequence(field + ".cells", row["cells"])
            if len(row["cells"]) != len(columns):
                self.refuse(field + ".cells", "holds %d cells for %d columns" % (len(row["cells"]), len(columns)))
            cells = [self.typed("%s.cells[%d]" % (field, cell), one, ("money", "number", "count", "date", "text", "key")) for cell, one in enumerate(row["cells"])]
            changed = row.get("changedBy", [])
            self.sequence(field + ".changedBy", changed)
            for name in changed:
                if not isinstance(name, str):
                    self.refuse(field + ".changedBy", "has %r, and an option id is a string" % (name,))
                if name not in option_ids:
                    self.refuse(field + ".changedBy", "names %r, which is not an option of the item" % (name,))
            one = {"kind": kind, "cells": cells, "changedBy": list(changed)}
            if kind == "left-out":
                if "note" not in row:
                    self.refuse(field, "is left out and has no note")
                self.key(field + ".note", row["note"])
                one["note"] = row["note"]
            elif "note" in row:
                self.refuse(field + ".note", "is on a row that is not left out")
            if "chasedAt" in row:
                if kind == "total":
                    self.refuse(field + ".chasedAt", "is on the total row, and only a row or a left-out row carries it")
                if not _real_instant(row["chasedAt"]):
                    self.refuse(field + ".chasedAt", "is %r, and it is an instant YYYY-MM-DDTHH:MM:SSZ" % (row["chasedAt"],))
                one["chasedAt"] = row["chasedAt"]
            found.append(one)
        if not found:
            self.refuse("rows.rows", "is empty, and the total row comes first")
        counted = bool(option_ids) and "count" in found[0]["cells"][position]
        if main is not None and not counted and found[0]["cells"][position] != {"money": main}:
            self.refuse("rows.rows[0].cells[%d]" % position, "is %r, and the main number of the item is the money %s" % (found[0]["cells"][position], main))
        return {"columns": columns, "main": position, "rows": found}


def _build(kind, group, candidate):
    """The checked item of a candidate: {"detail": the stored part, "rows": the rows}, or ValueError."""
    if not isinstance(candidate, dict):
        raise ValueError("the candidate of the kind %s is not an object" % kind)
    uid = candidates.uid(kind, candidate.get("subject"))
    if group not in GROUPS:
        raise ValueError("the candidate %s: the group %r is none of %s" % (uid, group, ", ".join(GROUPS)))
    check = _Check(uid, kind)
    decision = group == "kinds"
    check.mapping("the candidate", candidate, DECISION_KEYS if decision else JOB_KEYS, ("subject", "rows") + (("deadline", "moneyAtRisk", "options") if decision else ("amount",)))
    detail = {"params": check.parameters("params", candidate.get("params")), "facts": check.facts(candidate.get("facts"))}
    if decision:
        detail["deadline"] = check.calendar_date("deadline", candidate["deadline"])
        detail["moneyAtRisk"] = check.money("moneyAtRisk", candidate["moneyAtRisk"])
        detail["options"] = check.options(candidate["options"])
        if "weeks" in candidate:
            detail["weeks"] = check.weeks(candidate["weeks"])
        main = detail["moneyAtRisk"]
        ids = {option["id"] for option in detail["options"]}
    else:
        detail["amount"] = check.amount("amount", candidate["amount"])
        detail["effect"] = check.effect("effect", candidate.get("effect", []))
        main = detail["amount"]
        ids = set()
    return {"detail": detail, "rows": check.rows(candidate["rows"], ids, main)}


def fields(kind, group, candidate, acts=False):
    """{"detail": <canonical JSON text>}: the stored part of a candidate of the kind (a plug-in id) in the group (kinds or jobs): its
    params, facts, deadline, moneyAtRisk, options, weeks, amount and effect, with the defaults written out, and group and acts
    (whether the module has a plan) added. Keys are sorted and no space is written, so the same item is the same text. The subject and the rows
    are not stored, and no stored part holds a text (only a row cell may). An item that breaks the interface, or a detail of more than
    DETAIL_LENGTH characters, raises ValueError naming the candidate's uid and the field."""
    built = _build(kind, group, candidate)
    stored = dict(built["detail"])
    stored["group"] = group
    stored["acts"] = bool(acts)
    detail = json.dumps(stored, sort_keys=True, separators=(",", ":"))
    if len(detail) > DETAIL_LENGTH:
        raise ValueError("the candidate %s: its detail is %d characters, and the most is %d" % (candidates.uid(kind, candidate["subject"]), len(detail), DETAIL_LENGTH))
    return {"detail": detail}


def rows(kind, group, candidate):
    """The rows of a candidate, checked and written out: {"columns": [key], "main": place, "rows": [{kind, cells, changedBy,
    note?, chasedAt?}]}. They are worked again each time they are read and never stored (AD-27). A breach raises ValueError as fields does."""
    return _build(kind, group, candidate)["rows"]


def _scalar_values(uid, field, values, later):
    """The values of an operation: names to strings, integers, booleans or None, none of them the uid of a create that comes
    later."""
    if not isinstance(values, dict) or not values:
        raise ValueError("the candidate %s: %s is not a non-empty object" % (uid, field))
    for name, value in values.items():
        if not isinstance(name, str) or not name:
            raise ValueError("the candidate %s: %s has a name that is not a string" % (uid, field))
        if value is not None and not isinstance(value, (str, int)):
            raise ValueError("the candidate %s: %s.%s is a %s, and a value is a string, an integer, a boolean or null (a float is refused)" % (uid, field, name, type(value).__name__))
        if isinstance(value, str) and value in later:
            raise ValueError("the candidate %s: %s.%s names %s, which a later operation creates" % (uid, field, name, value))


def _plain_data(uid, field, value):
    """A value of the log record, copied: a string, an integer, a boolean, None, or a list or a dict (names that are strings) of
    them. Anything else, a float included, raises ValueError naming the candidate's uid and the field."""
    if value is None or isinstance(value, (str, int)):
        return value
    if isinstance(value, list):
        return [_plain_data(uid, "%s[%d]" % (field, place), one) for place, one in enumerate(value)]
    if isinstance(value, dict):
        for name in value:
            if not isinstance(name, str) or not name:
                raise ValueError("the candidate %s: %s has a name that is not a string" % (uid, field))
        return {name: _plain_data(uid, "%s.%s" % (field, name), one) for name, one in value.items()}
    raise ValueError("the candidate %s: %s is a %s, and the log record holds plain data (a float is refused)" % (uid, field, type(value).__name__))


def check_plan(uid, plan):
    """The plan of a candidate (the plain result of a module's plan), checked, or ValueError naming the candidate's uid and the
    field. The keys are operations (a list) and logRecord (a non-empty object of plain data, such as a pack list, or None, and None
    when it is left out). An operation has op (set, create or delete), object, uid and, for a create or a set, values; the uid of the
    create at the 1-based place n is created_uid(uid, n); no value names the uid of a create that comes later; no value is a float."""
    if not isinstance(plan, dict):
        raise ValueError("the candidate %s: the plan is not an object" % uid)
    for name in sorted(plan):
        if name not in PLAN_KEYS:
            raise ValueError("the candidate %s: the plan has the key %s, which the interface does not know" % (uid, name))
    operations = plan.get("operations")
    if not isinstance(operations, list):
        raise ValueError("the candidate %s: operations is not a list" % uid)
    made = {}
    for place, operation in enumerate(operations, 1):
        if isinstance(operation, dict) and operation.get("op") == "create":
            made[place] = created_uid(uid, place)
    checked = []
    for place, operation in enumerate(operations, 1):
        field = "operations[%d]" % (place - 1)
        if not isinstance(operation, dict):
            raise ValueError("the candidate %s: %s is not an object" % (uid, field))
        for name in sorted(operation):
            if name not in OPERATION_KEYS:
                raise ValueError("the candidate %s: %s has the key %s, which the interface does not know" % (uid, field, name))
        if operation.get("op") not in OPERATIONS:
            raise ValueError("the candidate %s: %s.op is %r, and an operation is one of %s" % (uid, field, operation.get("op"), ", ".join(OPERATIONS)))
        for name in ("object", "uid"):
            if not isinstance(operation.get(name), str) or not operation[name]:
                raise ValueError("the candidate %s: %s.%s is not a non-empty string" % (uid, field, name))
        later = {made[other] for other in made if other > place}
        if operation["op"] == "create" and operation["uid"] != made[place]:
            raise ValueError("the candidate %s: %s.uid is %s, and the create at place %d makes %s" % (uid, field, operation["uid"], place, made[place]))
        if operation["uid"] in later:
            raise ValueError("the candidate %s: %s.uid names %s, which a later operation creates" % (uid, field, operation["uid"]))
        step = {"op": operation["op"], "object": operation["object"], "uid": operation["uid"]}
        if operation["op"] == "delete":
            if "values" in operation:
                raise ValueError("the candidate %s: %s is a delete and has values" % (uid, field))
        else:
            _scalar_values(uid, field + ".values", operation.get("values"), later)
            step["values"] = dict(operation["values"])
        checked.append(step)
    record = plan.get("logRecord")
    if record is not None:
        if not isinstance(record, dict) or not record:
            raise ValueError("the candidate %s: logRecord is not a non-empty object" % uid)
        record = _plain_data(uid, "logRecord", record)
    return {"operations": checked, "logRecord": record}
