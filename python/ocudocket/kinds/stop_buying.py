"""Step 2a's "stop buying" decision: ten parts are already covered through the horizon, and the purchase order lines for them that
nothing has shipped yet can still be stopped. One candidate, stop-buying__all (the subject is always all).

detect(tables, context, readings) returns [] or one item of the interface of ocudocket.items. Every quantity is an engine quantity:
the covered parts and the value on order for them come from ocudocket.engine.supply.supply at the context's minimum days (the
setting minimum-days, whole days, the default minimum days when the context holds none), the lines on order from
ocudocket.engine.deliveries.on_order, kept to the window as supply keeps them, and the values from ocudocket.engine.stock.value_of.
This module adds no engine function: only the stop rule and the assembly of the rows are its own.

A line can still be stopped when it is on order for a covered part within the window (from the as-of date through the horizon), its
purchase order's own status is Open, no line of its purchase order is shipped by any supply shipment line (a part-shipped order
with no shipment line is not stoppable, and neither is any line of an order that another part's shipped line makes part-shipped),
and its purchase order's requested ship date is after the as-of date. An order with no requested ship date is not stoppable.

Deadline: the earliest requested ship date of the stoppable lines. moneyAtRisk: their value. Nothing stoppable returns [], so an
open record of the decision is withdrawn by the candidate writer (AD-27).

The facts state the value on order for the covered parts (with the forecast and expiry notes beside it) and the stoppable lines.
The options are cancel (recommended, amount the value of the stoppable lines), defer (cautious, the same amount) and keep
(leave-as-is, no amount). The effect of cancel and defer is the value on order for the covered parts before and after the
stoppable lines leave it. The rows behind the main number are the stoppable lines, total first, sorted by requested ship date, part
and line uid, each changed by cancel and defer; the main number is the value column.

plan(tables, context, candidate, option) is worked when the command runs, from the tables it is given, over the same stoppable lines
that detect finds (_worked), one set row for each on PurchaseOrderLine, in the order of the rows behind the main number
(requested ship date, part, line uid). Cancel sets the line's status to Cancelled (deliveries.CANCELLED). Defer sets the line's
requested ship date and requested delivery date to midnight UTC of the first day after the horizon (the form the product's data API
accepts for a date and time, YYYY-MM-DDT00:00:00Z; a bare date is refused): it moves line dates and never an order's, and
the engine reads a line's own requested delivery date (deliveries.on_order), so a deferred line leaves the window and every other
line of its order stays on order. Keep gives no rows. Any other option id raises ValueError naming it.

figures(tables, context) returns the figures this kind owns (its file is expected/<dataset>/<as-of>/stop-buying.json): the covered
parts, the stoppable lines, units and value, the deadline, and the value on order for the covered parts after the stoppable lines
leave it.
"""
import datetime
import math
import re
from decimal import Decimal
from fractions import Fraction

from ocudocket import items
from ocudocket.engine import deliveries, sales, stock, supply

STEP = "2a"
KIND = "stop-buying"

SETTING = "minimum-days"
WHOLE = re.compile(r"[0-9]+")
ORDERS = "SC_Data.PurchaseOrder"
PRODUCT = "SC_Data.Product"
SUPPLIER = "SC_Data.Supplier"
OPEN = "Open"
LINE_OBJECT = "PurchaseOrderLine"
MIDNIGHT = "T00:00:00Z"

PART = KIND + ".part"
LINE = KIND + ".line"
SHORT_LINE = KIND + ".short-line"
UNIT = KIND + ".unit"

COVERED_PARTS = KIND + ".covered.parts"
STOPPABLE_LINES = KIND + ".stoppable.lines"
STOPPABLE_UNITS = KIND + ".stoppable.units"
STOPPABLE_VALUE = KIND + ".stoppable.value"
DEADLINE = KIND + ".deadline"
AFTER_VALUE = KIND + ".after.value"


def _minimum(context):
    """The minimum days of the context's settings, as a whole number; the default when the context holds none, and ValueError
    naming the key when the setting is not a whole number."""
    settings = (context or {}).get("settings") or {}
    text = settings.get(SETTING)
    if text is None or (isinstance(text, str) and text.strip() == ""):
        return stock.DEFAULT_MINIMUM_DAYS
    if not isinstance(text, str) or WHOLE.fullmatch(text.strip()) is None:
        raise ValueError("the setting %s is %r, and it must be a whole number of days, 0 or more" % (SETTING, text))
    return int(text.strip())


def _ship_day(text, uid):
    """The YYYY-MM-DD date part of an order's recorded requested ship date (engine.sales._date_part, as the engine reads an order's
    dates), or None when none is recorded; ValueError naming the order when it is no date."""
    return sales._date_part(text, "purchase order", "requested ship date", uid)


def _orders(tables):
    """{order uid: {supplier, ship, status}}: the supplier uid, the recorded requested ship date, as recorded, and the status of each purchase order.
    This is the one place that knows the columns of the purchase order table that the stop rule reads, and a reader without one of
    them raises KeyError; the date is read by _ship_day only for an order that holds a covered line on order."""
    return {row["ID"]: {"supplier": row["SupplierId"], "ship": row["RequestShipDate"], "status": row["Status"]} for row in tables[ORDERS]}


def _names(tables, table):
    """{uid: name} of a table, from its rows' ID and Name: both readers give the product and supplier tables under those headers."""
    return {row["ID"]: row["Name"] for row in tables.get(table) or [] if row["ID"] and row["Name"]}


def _money(value):
    """A Decimal as items.money writes it: a decimal string of two places, rounded half up."""
    return items.money(value)["money"]


def _worked(tables, context):
    """What the decision is worked from: {covered, on_order, stoppable, prices, orders, horizon, as_of}. covered is the engine's
    covered parts, on_order the lines on order for them within the window and stoppable the lines among them that can still be
    stopped, as deliveries.on_order gives them with the order's requested ship date and supplier added (ship, supplier)."""
    as_of, horizon = context["asOf"], context["horizon"]
    found = supply.supply(tables, as_of, horizon, _minimum(context))
    covered = set(found["covered"])
    shipments = deliveries.supply_shipments(tables)
    order_lines = deliveries.purchase_order_lines(tables)
    window = supply._on_order_in_window(deliveries.on_order(deliveries.purchase_orders(tables), order_lines, shipments), as_of, horizon)
    shipped_lines = {line["orderLine"] for shipment in shipments for line in shipment["lines"]}
    shipped_orders = {line["order"] for line in order_lines if line["uid"] in shipped_lines}
    orders = _orders(tables)
    on_order = [line for line in window if line["part"] in covered]
    stoppable = []
    for line in on_order:
        order = orders.get(line["order"]) or {"supplier": "", "ship": None, "status": ""}
        ship = _ship_day(order["ship"], line["order"])
        if order["status"] == OPEN and line["order"] not in shipped_orders and ship is not None and ship > as_of:
            stoppable.append({**line, "ship": ship, "supplier": order["supplier"]})
    return {
        "covered": covered,
        "on_order": on_order,
        "stoppable": stoppable,
        "coveredOnOrder": found["coveredOnOrder"],
        "prices": stock.unit_prices(tables),
        "as_of": as_of,
        "horizon": horizon,
    }


def _value(lines, prices):
    return stock.value_of([(line["part"], line["units"]) for line in lines], prices)


def _whole(units):
    """Units (a Decimal or an exact Fraction) as a whole number, rounded half up."""
    return math.floor(Fraction(units) + Fraction(1, 2))


def _figures(worked):
    """The figures of the module doc, as the typed pieces the item and figures() are made of."""
    lines = worked["stoppable"]
    covered_value = worked["coveredOnOrder"]["value"]
    value = _value(lines, worked["prices"])
    return {
        "parts": len(worked["covered"]),
        "lines": len(lines),
        "units": _whole(sum((line["units"] for line in lines), Decimal(0))),
        "value": _money(value),
        "deadline": min(line["ship"] for line in lines) if lines else None,
        "on_order": _money(covered_value),
        "after": _money(covered_value - value),
    }


def _in_row_order(lines):
    """The lines sorted by requested ship date, part and line uid: the order of the rows and of the plan."""
    return sorted(lines, key=lambda one: (one["ship"], one["part"], one["uid"]))


def _rows(worked, tables, figure):
    """The rows behind the main number: the total row, then one row for each stoppable line, sorted by requested ship date, part and
    line uid. Names are the product's and the supplier's names, and a uid stands in for a name the tables do not hold."""
    parts, suppliers = _names(tables, PRODUCT), _names(tables, SUPPLIER)
    rows = [{
        "kind": "total",
        "cells": [
            items.count(figure["lines"], LINE),
            items.text(""),
            items.text(""),
            items.text(""),
            items.count(figure["units"], UNIT),
            items.money(figure["value"]),
        ],
    }]
    for line in _in_row_order(worked["stoppable"]):
        rows.append({
            "kind": "row",
            "cells": [
                items.text(parts.get(line["part"], line["part"])),
                items.text(suppliers.get(line["supplier"], line["supplier"])),
                items.date(line["ship"]),
                items.date(line["requested"]) if line["requested"] is not None else items.text(""),
                items.count(_whole(line["units"]), UNIT),
                items.money(_money(_value([line], worked["prices"]))),
            ],
            "changedBy": ["cancel", "defer"],
        })
    return {
        "columns": [KIND + ".col.part", KIND + ".col.supplier", KIND + ".col.ship", KIND + ".col.delivery", KIND + ".col.units", KIND + ".col.value"],
        "main": 5,
        "rows": rows,
    }


def _options(figure):
    """The three options: cancel, defer and keep."""
    effect = [{"key": KIND + ".effect.on-order", "before": items.money(figure["on_order"]), "after": items.money(figure["after"])}]
    return [
        {
            "id": "cancel",
            "productNumber": 1,
            "labels": ["recommended"],
            "amount": figure["value"],
            "effect": effect,
            "notes": [KIND + ".note.cancel"],
        },
        {
            "id": "defer",
            "productNumber": 2,
            "labels": ["cautious"],
            "amount": figure["value"],
            "effect": effect,
            "notes": [KIND + ".note.defer"],
        },
        {
            "id": "keep",
            "productNumber": 3,
            "labels": ["leave-as-is"],
            "amount": None,
            "effect": [],
            "notes": [KIND + ".note.keep"],
        },
    ]


def detect(tables, context, readings):
    """The one stop buying candidate, or [] (see the module doc)."""
    worked = _worked(tables, context)
    if not worked["stoppable"]:
        return []
    figure = _figures(worked)
    on_order = worked["coveredOnOrder"]
    return [{
        "subject": "all",
        "params": {
            "parts": items.count(figure["parts"], PART),
            "lines": items.count(figure["lines"], LINE),
            "linesShort": items.count(figure["lines"], SHORT_LINE),
            "units": items.count(figure["units"], UNIT),
            "value": items.money(figure["value"]),
            "horizon": items.date(worked["horizon"]),
            "onOrder": items.money(figure["on_order"]),
            "onOrderLines": items.count(on_order["lines"], LINE),
            "onOrderUnits": items.count(_whole(on_order["units"]), UNIT),
        },
        "facts": [
            {
                "key": KIND + ".fact.on-order",
                "figure": items.money(figure["on_order"]),
                "notes": [KIND + ".note.forecast", KIND + ".note.expiry"],
            },
            {"key": KIND + ".fact.stoppable"},
        ],
        "rows": _rows(worked, tables, figure),
        "deadline": figure["deadline"],
        "moneyAtRisk": figure["value"],
        "options": _options(figure),
    }]


def plan(tables, context, candidate, option):
    """The change plan of an option (see the module doc): {"operations": [...], "logRecord": None}. An unknown option raises
    ValueError naming it."""
    if option == "keep":
        return {"operations": [], "logRecord": None}
    if option == "cancel":
        values = {"status": deliveries.CANCELLED}
    elif option == "defer":
        later = (datetime.date.fromisoformat(context["horizon"]) + datetime.timedelta(days=1)).isoformat() + MIDNIGHT
        values = {"requestedShipDate": later, "requestedDeliveryDate": later}
    else:
        raise ValueError("%r is not an option of the stop buying decision" % (option,))
    lines = _in_row_order(_worked(tables, context)["stoppable"])
    return {"operations": [{"op": "set", "object": LINE_OBJECT, "uid": line["uid"], "values": dict(values)} for line in lines], "logRecord": None}


def figures(tables, context):
    """The figures of the module doc, or {} when nothing is stoppable."""
    worked = _worked(tables, context)
    if not worked["stoppable"]:
        return {}
    figure = _figures(worked)
    return {
        COVERED_PARTS: figure["parts"],
        STOPPABLE_LINES: figure["lines"],
        STOPPABLE_UNITS: figure["units"],
        STOPPABLE_VALUE: figure["value"],
        DEADLINE: figure["deadline"],
        AFTER_VALUE: figure["after"],
    }
