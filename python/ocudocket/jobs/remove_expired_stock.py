"""Step 2a's job remove-expired-stock: the expired lots in stock on hand, removed in one press, the packaging lot left out.

detect(tables, context, readings) returns [] when no lot is expired, or when the engine refuses to value the stock (a part with two
prices, a negative price, a lot with no price, a quantity with a fraction): a plug-in that raises stops the recompute of every
other kind and job, so the job is not listed while the data cannot be valued, and plan and figures raise ValueError with the
engine's words, so that a Confirm and the install's figure compare refuse. Otherwise it returns one job, subject all, that lists
every expired lot: the lots to remove first, in expiry order, then each lot left out. A lot is left out when its part's category
in SC_Data.Product is Packaging (a packaging lot with an expiry date may be a data error, so the job lists it and never acts on
it). The total row, the parameters lots, units and amount, and the amount count the removed lots only; the left-out lots are
listed last and are outside the total. The parameter leftOut counts the left-out lots (the job's sentence states it, so it holds
at every as-of date). The effect's before is every expired unit listed, its after the left-out units.

Expired quantities come from the engine (ocudocket.engine.stock): a lot is expired only when the engine counts it as expired stock
on the as-of date (context["asOf"]), so a lot that expires on that date, and a lot of quantity 0, are not listed. The job is
returned while at least one expired lot is in stock, the left-out lot included, so after a confirm it is still returned, with 0 lots
removed.

plan(tables, context, candidate, option) sets the quantity of each removed lot to 0 (a set on ProductInventory), and none for a
left-out lot. figures(tables, context) gives the listed, removed and left-out lots, units and value (units as integers, values as
two-place strings) that expected/<dataset>/<as-of>/remove-expired-stock.json states. The module reads no clock and no file.
"""
from decimal import Decimal

from ocudocket import items
from ocudocket.engine import stock

STEP = "2a"
KIND = "remove-expired-stock"

PRODUCT = "SC_Data.Product"
PACKAGING = "Packaging"
SUBJECT = "all"

LOT = KIND + ".lot"
UNIT = KIND + ".unit"
LEFT = KIND + ".left-out"
EFFECT = KIND + ".effect.units"
NOTE = KIND + ".note.packaging"
COLUMNS = [KIND + ".col.part", KIND + ".col.expired", KIND + ".col.units", KIND + ".col.value"]
MAIN = 3


def _whole(units, uid):
    """The lot's units as an integer, or ValueError naming the lot when the quantity has a fraction."""
    if units != units.to_integral_value():
        raise ValueError("the lot %s has a quantity of %s, which is not a whole number of units" % (uid, units))
    return int(units)


def _reads(read):
    """Whether the engine reads a row: read() raises no ValueError and no KeyError. A line at a negative price is read (it has a
    quantity and a value; the engine refuses its price)."""
    try:
        read()
    except stock._NegativePrice:
        return True
    except (KeyError, ValueError):
        return False
    return True


def _readable(tables):
    """The tables with every order line and every lot that the engine cannot read left out, each judged by the engine alone: a line
    with no quantity or no value gives no price, and a lot with no expiry date or no quantity is no stock to list. A row the
    engine reads is kept as it is, so the engine's own refusals of the rows it does read (a part with two prices, a line at a
    negative price, a lot with no price) stand."""
    found = dict(tables)
    found[stock.ORDER_LINES] = [row for row in tables[stock.ORDER_LINES] if _reads(lambda: stock.unit_prices({stock.ORDER_LINES: [row], stock.INVENTORY: []}))]
    found[stock.INVENTORY] = [row for row in tables[stock.INVENTORY] if _reads(lambda: stock.inventory_lots({stock.INVENTORY: [row]}))]
    return found


def _worked(tables, context):
    """The expired lots in stock, each {uid, part, name, units, expiry, value}, split into (removed, left_out), both in order of
    expiry date and then lot uid, and the prices they are valued at. The engine says which lots are expired."""
    as_of = context["asOf"]
    readable = _readable(tables)
    lots = stock.inventory_lots(readable)
    prices = stock.unit_prices(readable)
    products = {row["ID"]: row for row in tables.get(PRODUCT, [])}
    removed = []
    left_out = []
    for lot in sorted(lots, key=lambda each: (each["expiry"], each["uid"])):
        if stock.expired_stock([lot], prices, as_of)["lots"] != 1:
            continue
        product = products.get(lot["part"], {})
        one = {
            "uid": lot["uid"],
            "part": lot["part"],
            "name": product.get("Name") or lot["part"],
            "units": _whole(lot["units"], lot["uid"]),
            "expiry": lot["expiry"],
            "value": items.money(stock.value_of([(lot["part"], lot["units"])], prices))["money"],
        }
        (left_out if product.get("Category") == PACKAGING else removed).append(one)
    return removed, left_out, prices


def _total(lots, prices):
    """{lots, units, value} of the lots: the value is worked once over all of them (stock.value_of), as two places."""
    value = stock.value_of([(lot["part"], Decimal(lot["units"])) for lot in lots], prices)
    return {"lots": len(lots), "units": sum(lot["units"] for lot in lots), "value": items.money(value)["money"]}


def _row(kind, lot):
    cells = [items.text(lot["name"]), items.date(lot["expiry"]), items.count(lot["units"], UNIT), items.money(lot["value"])]
    row = {"kind": kind, "cells": cells}
    if kind == "left-out":
        row["note"] = NOTE
    return row


def detect(tables, context, readings):
    try:
        removed, left_out, prices = _worked(tables, context)
    except ValueError:
        return []
    if not removed and not left_out:
        return []
    done = _total(removed, prices)
    left = _total(left_out, prices)
    total = {
        "kind": "total",
        "cells": [items.count(done["lots"], LOT), items.text(""), items.count(done["units"], UNIT), items.money(done["value"])],
    }
    return [{
        "subject": SUBJECT,
        "params": {
            "lots": items.count(done["lots"], LOT),
            "units": items.count(done["units"], UNIT),
            "amount": items.money(done["value"]),
            "leftOut": items.count(left["lots"], LEFT),
        },
        "effect": [{"key": EFFECT, "before": items.count(done["units"] + left["units"], UNIT), "after": items.count(left["units"], UNIT)}],
        "rows": {
            "columns": COLUMNS,
            "main": MAIN,
            "rows": [total] + [_row("row", lot) for lot in removed] + [_row("left-out", lot) for lot in left_out],
        },
        "amount": done["value"],
    }]


def plan(tables, context, candidate, option):
    removed, _left_out, _prices = _worked(tables, context)
    operations = [{"op": "set", "object": "ProductInventory", "uid": lot["uid"], "values": {"quantity": 0}} for lot in removed]
    return {"operations": operations, "logRecord": {"removed": [lot["uid"] for lot in removed]} if removed else None}


def figures(tables, context):
    removed, left_out, prices = _worked(tables, context)
    found = {}
    for name, lots in (("listed", removed + left_out), ("removed", removed), ("left-out", left_out)):
        total = _total(lots, prices)
        found[name + ".lots"] = total["lots"]
        found[name + ".units"] = total["units"]
        found[name + ".value"] = total["value"]
    return found
