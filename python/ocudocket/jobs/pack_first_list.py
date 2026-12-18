"""Step 2a's pack-first list: the lots that leave shippable stock within the next 7 days, in the order they leave it, and how much
of them this week's need is expected to use. It is a list only: it has no plan, so it has no Confirm, changes no stock and writes no
log record. It adds no rule of its own: it asks stock.can_ship, works its need with need.need and supply.simulate, and prices with
stock.value_of.

detect(tables, context, readings) always returns exactly one candidate, the subject "all", even when no lot qualifies. Its item
(ocudocket.items) has no amount and no effect, no facts, and the params:

  lots    the number of lots on the list (a count of pack-first-list.lots)
  units   their units (a count of pack-first-list.units)
  value   their value (money, two places)
  used    the units of them that this week's need is expected to use (a number); left out when the list holds no lot

Its rows have the columns part, last day, units and value, with the value column the main one. The total row comes first (the
count of lots, an empty text, the units and the value), then one row for each lot: the part's name, the last day the lot can ship, its
units and its value.

A lot is on the list when it is stock (quantity above 0), can ship on the as-of date at the current minimum days and cannot ship
on the as-of date plus 7 days. Its last day to ship is the latest of the 7 days from the as-of date on which stock.can_ship holds,
found by asking can_ship day by day. The rows are ordered by that day, then by stock._order. The minimum days are the context's
settings["minimum-days"], a whole number as text, and stock.DEFAULT_MINIMUM_DAYS when the setting is missing; a setting that is
not a whole number raises ValueError naming it. A listed lot with a fraction of a unit raises ValueError naming the lot. Prices are
worked from the order lines of the listed parts alone (stock.unit_prices), so a bad price of another part does not stop the list;
a bad price of a listed part raises ValueError naming it.

Need uses. Supply packs the lots of a part first-expiring-first before any received goods, and drops a lot once can_ship fails, and
every shippable lot of a part that expires before a listed lot is itself listed. So the use of the listed lots does not depend on the
other lots or on deliveries: the simulation runs over the listed lots alone, with no arrival, from the as-of date through the
context's horizon, at the current minimum days, with need.need's parts. used is the listed units less what the simulation leaves
unused (expiresUnused) or unpacked (the stock at the horizon), rounded half up to whole units.

figures(tables, context) gives the figures of expected/<dataset>/<as-of>/pack-first-list.json: pack-first-list.lots|units|value|
used|order at the context's minimum days, and pack-first-list.14.lots|units|value|used|order at 14; order is the lot uids in list
order, separated by spaces.
"""
import re
from datetime import date, timedelta
from decimal import ROUND_HALF_UP, Decimal
from fractions import Fraction

from ocudocket import items
from ocudocket.engine import figures_2a, need, stock, supply

STEP = "2a"
KIND = "pack-first-list"
SUBJECT = "all"

SETTING = "minimum-days"
WINDOW = 7
PRODUCT = "SC_Data.Product"
FIGURE_MINIMUM_DAYS = 14
WHOLE = re.compile(r"[0-9]+")
_PLACE = Decimal("0.01")


def _minimum(context):
    """The current minimum days: the whole number of settings["minimum-days"], or the default when the setting is missing."""
    settings = (context or {}).get("settings") or {}
    if SETTING not in settings:
        return stock.DEFAULT_MINIMUM_DAYS
    text = settings[SETTING]
    if not isinstance(text, str) or WHOLE.fullmatch(text.strip()) is None:
        raise ValueError("the setting %s is not a whole number of days: %r" % (SETTING, text))
    return int(text.strip())


def _names(tables):
    """{part: name} of the product table. The CSV reader gives the part as ID and the name as Name. The instance's table, read
    whole, keeps its own column names: the part is uid (ID is the row id there) and the name is name."""
    return {(row["uid"] if "uid" in row else row["ID"]): (row["Name"] if "Name" in row else row["name"]) for row in tables.get(PRODUCT, [])}


def _whole_units(lot):
    if lot["units"] != lot["units"].to_integral_value():
        raise ValueError("the lot %s has a quantity with a fraction of a unit: %s" % (lot["uid"], lot["units"]))
    return int(lot["units"])


def _last_day(lot, as_of, minimum):
    """The latest of the 7 days from the as-of date on which the lot can ship, asking can_ship day by day."""
    last = None
    for offset in range(WINDOW):
        day = (date.fromisoformat(as_of) + timedelta(days=offset)).isoformat()
        if stock.can_ship(lot["expiry"], day, minimum):
            last = day
    return last


def _prices(tables, parts):
    """stock.unit_prices over the lots and the order lines of the parts alone, so that a line or a price of a part that is not on the
    list (two prices, a missing value) cannot stop the list; a bad price of a listed part raises ValueError naming it."""
    return stock.unit_prices(
        {
            stock.ORDER_LINES: [row for row in tables[stock.ORDER_LINES] if row["ProductId"] in parts],
            stock.INVENTORY: [row for row in tables[stock.INVENTORY] if row["ProductId"] in parts],
        }
    )


def _used(lots, tables, as_of, horizon, minimum):
    """The units of lots (the whole list) that the need of as_of through horizon is expected to use, a whole number half up."""
    worked_need = need.need(tables, as_of, horizon)
    simulated = supply.simulate(lots, worked_need["parts"], {}, as_of, horizon, minimum)
    unused = sum((found["expiresUnused"] for found in simulated.values()), Fraction(0))
    left = sum((found["days"][horizon]["stock"] for found in simulated.values()), Fraction(0))
    return figures_2a._units(sum((Fraction(lot["units"]) for lot in lots), Fraction(0)) - unused - left)


def listed(tables, as_of, horizon, minimum):
    """The list at the minimum days: {lots, units, value, used, rows}. lots and units are counts (units the total of the rows), value
    the total value (one division, two places, a Decimal), used the units this week's need is expected to use (a whole number, 0 for
    no lot) and rows the lots on the list in list order, each {uid, part, name, units, expiry, last, value} (units an integer,
    value a two-place Decimal)."""
    found = [lot for lot in stock.inventory_lots(tables) if lot["units"] > 0 and stock.can_ship(lot["expiry"], as_of, minimum)]
    cutoff = (date.fromisoformat(as_of) + timedelta(days=WINDOW)).isoformat()
    found = [lot for lot in found if not stock.can_ship(lot["expiry"], cutoff, minimum)]
    for lot in found:
        lot["last"] = _last_day(lot, as_of, minimum)
    found.sort(key=lambda lot: (lot["last"], stock._order(lot)))
    prices = _prices(tables, {lot["part"] for lot in found})
    names = _names(tables)
    rows = []
    for lot in found:
        rows.append(
            {
                "uid": lot["uid"],
                "part": lot["part"],
                "name": names.get(lot["part"]) or lot["part"],
                "units": _whole_units(lot),
                "expiry": lot["expiry"],
                "last": lot["last"],
                "value": stock.value_of([(lot["part"], lot["units"])], prices).quantize(_PLACE, rounding=ROUND_HALF_UP),
            }
        )
    total = stock.value_of([(lot["part"], lot["units"]) for lot in found], prices).quantize(_PLACE, rounding=ROUND_HALF_UP)
    used = _used(found, tables, as_of, horizon, minimum) if found else 0
    return {"lots": len(rows), "units": sum(row["units"] for row in rows), "value": total, "used": used, "rows": rows}


def detect(tables, context, readings):
    """The one candidate of the list (the module doc), at the context's as-of date, horizon and minimum days."""
    worked = listed(tables, context["asOf"], context["horizon"], _minimum(context))
    params = {
        "lots": items.count(worked["lots"], KIND + ".lots"),
        "units": items.count(worked["units"], KIND + ".units"),
        "value": items.money(worked["value"]),
    }
    if worked["rows"]:
        params["used"] = items.number(worked["used"])
    body = [
        {
            "kind": "total",
            "cells": [items.count(worked["lots"], KIND + ".lots"), items.text(""), items.count(worked["units"], KIND + ".units"), items.money(worked["value"])],
        }
    ]
    for row in worked["rows"]:
        body.append(
            {
                "kind": "row",
                "cells": [items.text(row["name"]), items.date(row["last"]), items.count(row["units"], KIND + ".units"), items.money(row["value"])],
            }
        )
    return [
        {
            "subject": SUBJECT,
            "params": params,
            "facts": [],
            "rows": {"columns": [KIND + ".col.part", KIND + ".col.last-day", KIND + ".col.units", KIND + ".col.value"], "main": 3, "rows": body},
            "amount": None,
        }
    ]


def _named(found, prefix, worked):
    found[prefix + ".lots"] = worked["lots"]
    found[prefix + ".units"] = worked["units"]
    found[prefix + ".value"] = format(worked["value"], "f")
    found[prefix + ".used"] = worked["used"]
    found[prefix + ".order"] = " ".join(row["uid"] for row in worked["rows"])


def figures(tables, context):
    """The figures of the module doc: the list at the context's minimum days (pack-first-list.*) and at 14 (pack-first-list.14.*)."""
    found = {}
    _named(found, KIND, listed(tables, context["asOf"], context["horizon"], _minimum(context)))
    _named(found, KIND + "." + str(FIGURE_MINIMUM_DAYS), listed(tables, context["asOf"], context["horizon"], FIGURE_MINIMUM_DAYS))
    return found
