"""Step 2a's shipping rule decision: keep the minimum days at its default, or relax it to a lower value that saves stock from
expiring unused. One candidate, shipping-rule__all (the subject is always all).

detect(tables, context, readings) returns [] or one item of the interface of ocudocket.items. Every quantity is an engine quantity:
the lots, prices, expired and expiring stock and the cutoff rule come from ocudocket.engine.stock, and the savings, the money they
are worth, what expires unused and the shelf life left for stores are the step 2a figures of ocudocket.engine.figures_2a.worked
(whole units and whole dollars, rounded half up by that engine). This module adds no engine function: only the deadline rule and
the assembly of the rows are its own.

The minimum days is the context's setting minimum-days, as text (AD-3). A missing, empty or non-integer value raises ValueError
naming the key. The decision is raised only at the default minimum days (the value the savings are worked against); at any other
value it is not raised, and an open record of it is withdrawn by the candidate writer (AD-27). It is also not raised when no lower
minimum days saves a unit, when no delivery is on record (the shelf life left for stores cannot then be stated), or when no lot can
ship on the as-of date (the deadline cannot then be stated).

Deadline. The first day after the as-of date on which a lot that can ship on the as-of date can no longer ship: the least, over the
lots of quantity above 0 that can ship on the as-of date (stock.can_ship), of the lot's expiry date less the minimum days.

moneyAtRisk is what a minimum days of 0 saves. The options are keep-<default> (recommended, cautious and leave-as-is, no amount) and
relax-<M> for each lower M of the engine (an amount: what the relaxed rule saves). The rows behind the main number are the lots that
are not expired and expire within the minimum days, total first; the main number is the units column, a count (AD-28). The total
row's expiry cell is the earliest expiry of those lots, or an empty text when none is held back on the as-of date (a lower minimum
days can still save stock that the rule holds back later in the horizon).

figures(tables, context) returns {"shipping-rule.deadline": the deadline}, the one figure this kind owns (its file is
expected/<dataset>/<as-of>/shipping-rule.json); every other figure is the engine's.

plan(tables, context, candidate, option) is worked when a command runs and never stored (AD-11). relax-<M> returns one set row on
the OcuSetting record minimum-days with the value M as text (a setting is text, AD-3); keep-<default> returns no rows. Only the
executor applies the rows.
"""
import re
from datetime import date, timedelta
from decimal import ROUND_HALF_UP

from ocudocket import items
from ocudocket.engine import figures_2a, stock

STEP = "2a"
KIND = "shipping-rule"

SETTING = "minimum-days"
DEADLINE = "shipping-rule.deadline"
WHOLE = re.compile(r"[0-9]+")
PRODUCT = "SC_Data.Product"
LOWER = tuple(minimum for minimum in figures_2a.MINIMUM_DAYS if minimum < stock.DEFAULT_MINIMUM_DAYS)

LOT = KIND + ".lot"
UNIT = KIND + ".unit"
DAY = KIND + ".day"


def _minimum(context):
    """The minimum days of the context's settings, as a whole number; ValueError naming the key when it is missing or not whole."""
    settings = (context or {}).get("settings") or {}
    text = settings.get(SETTING)
    if not isinstance(text, str) or text.strip() == "":
        raise ValueError("the setting %s is missing" % SETTING)
    if WHOLE.fullmatch(text.strip()) is None:
        raise ValueError("the setting %s is %r, and it must be a whole number of days, 0 or more" % (SETTING, text))
    return int(text.strip())


def _whole(units):
    """A number of units as a whole number, rounded half up."""
    return int(units.to_integral_value(rounding=ROUND_HALF_UP))


def _deadline(lots, as_of, minimum):
    """The deadline (YYYY-MM-DD) of the module doc, or None when no lot can ship on the as-of date."""
    found = [
        date.fromisoformat(lot["expiry"]) - timedelta(days=minimum)
        for lot in lots
        if lot["units"] > 0 and stock.can_ship(lot["expiry"], as_of, minimum)
    ]
    return min(found).isoformat() if found else None


def _names(tables):
    """{part id: product name} of the product table. The CSV reader gives its rows under the headers ID and Name, and the tables
    reader, which reads the table whole, under the instance's column names uid and name (its ID is the row number, so uid is read
    first)."""
    found = {}
    for row in tables.get(PRODUCT) or []:
        part, name = row.get("uid", row.get("ID")), row.get("Name", row.get("name"))
        if part and name:
            found[part] = name
    return found


def _engine(tables, context):
    """The step 2a figures of the engine for the context, or ValueError when the context holds no valid as-of date and horizon."""
    found = figures_2a.worked(tables, context, {figures_2a.SUPPLY + "x": 0})
    if figures_2a.SUPPLY + "saves.0.units" not in found:
        raise ValueError("the context holds no as-of date and horizon that the supply figures can be worked over")
    return found


def _rows(lots, prices, names, as_of, minimum):
    """The rows behind the main number: the total row, then one row for each lot that stock.expiring_within counts (asked of the lot
    alone), in the order of stock._order. changedBy holds the relax options under which the lot can ship on the as-of date."""
    counted = [lot for lot in sorted(lots, key=stock._order) if stock.expiring_within([lot], prices, as_of, minimum)["lots"]]
    total = stock.expiring_within(lots, prices, as_of, minimum)
    rows = [{
        "kind": "total",
        "cells": [
            items.count(total["lots"], LOT),
            items.count(_whole(total["units"]), UNIT),
            items.money(total["value"]),
            items.date(counted[0]["expiry"]) if counted else items.text(""),
        ],
    }]
    for lot in counted:
        rows.append({
            "kind": "row",
            "cells": [
                items.text(names.get(lot["part"], lot["part"])),
                items.count(_whole(lot["units"]), UNIT),
                items.money(stock.value_of([(lot["part"], lot["units"])], prices)),
                items.date(lot["expiry"]),
            ],
            "changedBy": ["relax-%d" % lower for lower in LOWER if stock.can_ship(lot["expiry"], as_of, lower)],
        })
    return {"columns": [KIND + ".col.part", KIND + ".col.units", KIND + ".col.value", KIND + ".col.expiry"], "main": 1, "rows": rows}


def _options(found, as_of, minimum):
    """The four options: keep, then relax for each lower minimum days."""
    options = [{
        "id": "keep-%d" % minimum,
        "productNumber": 1,
        "labels": ["recommended", "cautious", "leave-as-is"],
        "amount": None,
        "params": {
            "minimumDays": items.count(minimum, DAY),
            "left": items.count(found["supply.shelf-life-left.%d" % minimum], DAY),
        },
        "notes": [KIND + ".note.saves-nothing", KIND + ".note.rule-given"],
    }]
    for place, lower in enumerate(LOWER, 2):
        saves = "supply.saves.%d." % lower
        params = {
            "amount": items.money(found[saves + "value"]),
            "units": items.count(found[saves + "units"], UNIT),
            "minimumDays": items.count(lower, DAY),
            "days": items.number(lower),
        }
        if lower != min(LOWER):
            params["left"] = items.count(found["supply.shelf-life-left.%d" % lower], DAY)
        notes = [KIND + ".note.saves", KIND + ".note.whole-dollars", KIND + ".note.forecast"]
        if lower == min(LOWER):
            notes[0] = KIND + ".note.saves-none-left"
            notes.append(KIND + ".note.rest")
            params["rest"] = items.money(found["supply.expires-unused.%d.value" % lower])
            params["asOf"] = items.date(as_of)
        options.append({
            "id": "relax-%d" % lower,
            "productNumber": place,
            "labels": [],
            "amount": found[saves + "value"],
            "params": params,
            "effect": [{"key": KIND + ".effect.minimum-days", "before": items.count(minimum, DAY), "after": items.count(lower, DAY)}],
            "notes": notes,
        })
    return options


def detect(tables, context, readings):
    """The one shipping rule candidate, or [] (see the module doc)."""
    minimum = _minimum(context)
    if minimum != stock.DEFAULT_MINIMUM_DAYS:
        return []
    found = _engine(tables, context)
    if not any(found["supply.saves.%d.units" % lower] > 0 for lower in LOWER):
        return []
    if any("supply.shelf-life-left.%d" % each not in found for each in figures_2a.MINIMUM_DAYS) or "supply.store-delivery.longest-days" not in found:
        return []
    as_of = context["asOf"]
    lots = stock.inventory_lots(tables)
    deadline = _deadline(lots, as_of, minimum)
    if deadline is None:
        return []
    prices = stock.unit_prices(tables)
    on_hand = _whole(stock.stock_on_hand(lots, prices)["units"])
    expiring = stock.expiring_within(lots, prices, as_of, minimum)
    expired = stock.expired_stock(lots, prices, as_of)
    expiring_units, expired_units = _whole(expiring["units"]), _whole(expired["units"])
    first, second = LOWER[0], LOWER[1]
    return [{
        "subject": "all",
        "facts": [
            {
                "key": KIND + ".fact.expiring",
                "params": {"lots": items.count(expiring["lots"], LOT), "units": items.count(expiring_units, UNIT), "minimumDays": items.count(minimum, DAY)},
                "counts": {"count": expiring_units, "total": on_hand},
                "notes": [KIND + ".note.expired-apart"],
            },
            {
                "key": KIND + ".fact.with-expired",
                "params": {"expired": items.count(expired_units, UNIT), "total": items.count(expired_units + expiring_units, UNIT)},
                "counts": {"count": expired_units + expiring_units, "total": on_hand},
            },
            {
                "key": KIND + ".fact.shelf-life",
                "params": {
                    "longest": items.count(found["supply.store-delivery.longest-days"], DAY),
                    "m14": items.count(first, DAY),
                    "left14": items.count(found["supply.shelf-life-left.%d" % first], DAY),
                    "m7": items.count(second, DAY),
                    "left7": items.number(found["supply.shelf-life-left.%d" % second]),
                },
            },
        ],
        "rows": _rows(lots, prices, _names(tables), as_of, minimum),
        "deadline": deadline,
        "moneyAtRisk": found["supply.saves.%d.value" % min(LOWER)],
        "options": _options(found, as_of, minimum),
    }]


def plan(tables, context, candidate, option):
    """The change plan of an option: relax-<M> sets the minimum days setting to M (text), keep-<default> changes nothing; any other
    option id raises ValueError naming it."""
    keep = "keep-%d" % stock.DEFAULT_MINIMUM_DAYS
    if option == keep:
        return {"operations": [], "logRecord": None}
    for lower in LOWER:
        if option == "relax-%d" % lower:
            return {"operations": [{"op": "set", "object": "OcuSetting", "uid": SETTING, "values": {"settingValue": str(lower)}}], "logRecord": None}
    raise ValueError("%r is not an option of the shipping rule decision" % (option,))


def figures(tables, context):
    """{"shipping-rule.deadline": the deadline}, or {} when no lot can ship on the as-of date."""
    deadline = _deadline(stock.inventory_lots(tables), context["asOf"], _minimum(context))
    return {} if deadline is None else {DEADLINE: deadline}
