"""The next-expiring-lot call's adapter: validates the request values, asks the engine and gives the answer in the shape of
contract/lots.json (NextExpiringLot) without its sentence.

The engine's answer (ocudocket.engine.stock.next_expiring_lot) is mapped here and nowhere else: a reason is named as the
contract names it (figures.REASON_NAMES), the part sits at the top level only, and units are whole integers. The sentence is the
server's text (OcuDocket.Text) and is never made here. A function answers {"code": <code>} for a request the contract refuses,
else {"data": {...}}; any other failure, such as a lot of the part whose quantity is not a whole number, raises ValueError.
"""
import re
from datetime import date

from ocudocket.engine import figures, stock
from ocudocket_io import tables as tables_module

DATE = re.compile(r"[0-9]{4}-[0-9]{2}-[0-9]{2}")
WHOLE_DAYS = re.compile(r"[0-9]+")
SETTING = "minimum-days"
FIRST_DAY = "1841-01-01"
REASONS = dict(figures.REASON_NAMES)


def _units(value):
    """The whole number of units a Decimal quantity holds, as an int; a quantity with a fraction raises ValueError."""
    whole = value.to_integral_value()
    if whole != value:
        raise ValueError("a lot of %s units is not a whole number of units" % value)
    return int(whole)


def _day(text):
    """The text when it is a real calendar date written YYYY-MM-DD, else None."""
    if DATE.fullmatch(text) is None:
        return None
    try:
        date.fromisoformat(text)
    except ValueError:
        return None
    return text


def _lot(lot):
    return {"uid": lot["uid"], "units": _units(lot["units"]), "expiry": lot["expiry"]}


def _setting(context, minimum):
    """The install's minimum days setting as an int when it is a whole number other than the minimum days used, else None."""
    text = (context.get("settings") or {}).get(SETTING)
    if not isinstance(text, str) or WHOLE_DAYS.fullmatch(text.strip()) is None:
        return None
    value = int(text.strip())
    return None if value == minimum else value


def answer(tables, part, as_of, minimum_days, context):
    """The answer for one request. tables is {table: [row]} under the engine's CSV headers (it holds the inventory table), part
    is the part's uid, as_of and minimum_days are the request's texts ("" when absent) and context is the request's plain context
    ({asOf, settings, ...}). With no as_of the context's as-of date is used. With no minimum_days the engine's default is used,
    never the install's setting, and currentSetting then states the setting when it is a whole number other than the days used.
    It returns {"code": "invalid-date"} for an as_of that is not a real date written YYYY-MM-DD or is before 1841-01-01 (DW-137),
    {"code": "invalid-minimum-days"} for a minimum_days (or the default days, when none is given) that is not a whole number the cutoff can
    take, else {"data": {...}} holding part, lot, asOf, minimumDays, cutoff, skipped, skippedLots and, when it applies,
    currentSetting. The answer depends on the asked part's inventory rows only (DW-166): a row of another part is never read, so one
    with no expiry or a quantity that is not a number changes nothing. A lot of the part whose quantity is not a whole number
    raises ValueError, whether or not the answer lists it."""
    day = context["asOf"] if as_of == "" else _day(as_of)
    if day is None or (as_of != "" and day < FIRST_DAY):
        return {"code": "invalid-date"}
    days = None
    if minimum_days != "" and WHOLE_DAYS.fullmatch(minimum_days) is None:
        return {"code": "invalid-minimum-days"}
    try:
        if minimum_days != "":
            days = int(minimum_days)
        stock.cutoff(day, stock.DEFAULT_MINIMUM_DAYS if days is None else days)
    except ValueError:
        return {"code": "invalid-minimum-days"}
    lots = stock.inventory_lots({stock.INVENTORY: [row for row in tables[stock.INVENTORY] if row["ProductId"] == part]})
    for lot in lots:
        _units(lot["units"])
    found = stock.next_expiring_lot(lots, part, day, days)
    data = {
        "part": part,
        "lot": None if found["lot"] is None else _lot(found["lot"]),
        "asOf": found["asOf"],
        "minimumDays": found["minimumDays"],
        "cutoff": found["cutoff"],
        "skipped": dict(found["skipped"]),
        "skippedLots": [
            {"uid": lot["uid"], "units": _units(lot["units"]), "expiry": lot["expiry"], "reason": REASONS[lot["reason"]]}
            for lot in found["skippedLots"]
        ],
    }
    if days is None:
        setting = _setting(context, found["minimumDays"])
        if setting is not None:
            data["currentSetting"] = setting
    return {"data": data}


def instance_answer(rows, part, as_of, minimum_days, context):
    """answer for the instance's inventory rows: rows is a list of {column: text or None} under the instance's own column names
    (the tables reader converts them to the engine's headers)."""
    tables = tables_module.read({"files": [{"table": stock.INVENTORY}]}, query=lambda _sql: rows)
    return answer(tables, part, as_of, minimum_days, context)
