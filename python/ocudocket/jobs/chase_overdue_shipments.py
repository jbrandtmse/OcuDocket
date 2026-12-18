"""Step 3's job chase-overdue-shipments: the supplier shipments that have been on the way at least as long as the longest delivery on
record and are not chased yet, listed so that Sam knows which suppliers to chase (FR-21).

detect(tables, context, readings) returns [] when no overdue shipment is left unchased (no delivery on record, no shipment on the
way that long, or every one chased), and when the engine refuses the tables (a shipment with no ship date, a line with no price,
a bad minimum days setting): a plug-in that raises stops the recompute of every other kind and job, so the job is not listed
while the data cannot be read, and figures raises ValueError with the engine's words, so that the install's figure compare
refuses. Otherwise it returns one job, subject all, with no amount (FR-9: marking a shipment chased orders, cancels, moves and
removes nothing, and no parameter is an amount).

plan(tables, context, candidate, option) is the job's Confirm: it lists exactly the shipments of the job (_worked, in row order) and
returns one set operation for each, on the object SupplyShipment, giving the shipment's chased time attribute the value "@now", and
a logRecord of None. Nothing else is set, so a Confirm marks every listed shipment and no other. The core reads no clock (AD-1,
AD-3): the executor puts its own instant (Core.Clock.Now(), the time of the log entry) in place of "@now", journals each
shipment's before-state and, on a failure, puts every changed row back in reverse order (AD-11, AD-13); the plan is checked by
items.check_plan. A ValueError of the engine passes, and then the Confirm is refused. The job is served with a Confirm, no amount
and no agreement: asksFirst is false at any large-amount setting. The catalog holds the Confirm texts: job.agree (never shown, as
the job asks nothing first), job.progress, job.confirmed (the log entry's choice) and job.result (the answer's sentence, whose
count carries the verb: the chased parameter, which is the same count as shipments).

Every quantity is the engine's. A shipment is overdue by ocudocket.engine.deliveries.overdue_shipments (it asks is_overdue, the one
overdue rule, with longest_delivery_days) and its estimated arrival is deliveries.estimated_arrival, which is None for an overdue
shipment, so every row's arrival cell is the key row.overdue. A shipment is chased when its row in SC_Data.SupplyShipment has a
ChasedTime that is not empty (the instance reader maps the shipment's chased time attribute to it and gives "" for NULL; the CSV
reader has no such column), and a chased shipment is never listed. chased_times is the one reader of the mark: {shipment uid: the
chased time} of the shipments that have one; a kind that serves a shipment's chased time, or leaves a chased shipment out of its own
chase, asks it. A part is flagged when it is a short part (supply.supply) or a part short today (today.parts_short_today), both at
the context's minimum days, as the move-suppliers kind asks them. Units and value come from deliveries.shipment_totals and the part
prices of stock.unit_prices.

The rows are the shipments (AD-28), the total row first, then the flagged shipments (one that carries a flagged part) and then the
others, each group by ship date and then shipment uid. A shipment's row names its supplier, the flagged part on it with the most
units (then the lower part uid) or nothing, that part's units on the shipment (a count, empty text when no flagged part is on it),
the number of parts on it, its units and value, its days on the way and its arrival cell. The parameters are shipments, units and
value, chased (the count of shipments again, whose words carry the verb), and the facts are none.

figures(tables, context) gives what expected/<dataset>/<as-of>/chase-overdue-shipments.json states: listed.shipments, listed.units
(an integer), listed.value (a two-place string), listed.order (the shipment uids, space-separated), first.shipments (the flagged
shipments, which come first), first.parts (the flagged part of each, space-separated) and first.units (that part's units on the
shipment, space-separated). The module reads no clock and no file.
"""
from decimal import Decimal

from ocudocket import items
from ocudocket.engine import deliveries, stock, supply, today
from ocudocket.kinds import stop_buying

STEP = "3"
KIND = "chase-overdue-shipments"
SUBJECT = "all"

SHIPMENT = KIND + ".shipment"
UNIT = KIND + ".unit"
CHASED = KIND + ".chased"
PART = KIND + ".part"
OVERDUE = KIND + ".row.overdue"
COLUMNS = [
    KIND + ".col.supplier",
    KIND + ".col.short-part",
    KIND + ".col.short-units",
    KIND + ".col.parts",
    KIND + ".col.units",
    KIND + ".col.value",
    KIND + ".col.days",
    KIND + ".col.arrival",
]
MAIN = 5
SHIPMENT_OBJECT = "SupplyShipment"
CHASED_ATTRIBUTE = "ocuChasedTime"
NOW = "@now"


def chased_times(tables):
    """{shipment uid: its chased time} of the shipments whose row has a ChasedTime that is not empty, as the reader gives it (the
    instant the executor wrote)."""
    return {row["ID"]: row["ChasedTime"] for row in tables.get(deliveries.SHIPMENTS) or [] if row.get("ChasedTime")}


def _chased(tables):
    """The uids of the shipments whose row has a ChasedTime that is not empty."""
    return set(chased_times(tables))


def _flagged(tables, context):
    """The part uids that are short or short today, at the context's minimum days."""
    minimum = stop_buying._minimum(context)
    short = set(supply.supply(tables, context["asOf"], context["horizon"], minimum)["short"])
    return short | {one["part"] for one in today.parts_short_today(tables, context["asOf"], minimum)["parts"]}


def _short_part(shipment, flagged):
    """(part uid, units of it on the shipment) of the flagged part with the most units on the shipment, then the lower part uid;
    (None, 0) when no flagged part is on it."""
    units = {}
    for line in shipment["lines"]:
        if line["part"] in flagged:
            units[line["part"]] = units.get(line["part"], Decimal(0)) + line["units"]
    if not units:
        return None, 0
    part = sorted(units, key=lambda each: (-units[each], each))[0]
    return part, stop_buying._whole(units[part])


def _worked(tables, context):
    """What the job is worked from: {shipments, total, suppliers, products}. shipments is the overdue shipments that are not chased,
    each {uid, supplier, shipped, days, arrival, units, value, parts, short, shortUnits}, sorted (flagged first, ship date, uid);
    total is {shipments, units, value} of all of them (deliveries.shipment_totals); suppliers and products are {uid: name}
    (stop_buying._names); a ValueError of the engine passes."""
    as_of = context["asOf"]
    found = deliveries.supply_shipments(tables)
    longest = deliveries.longest_delivery_days(found)
    chased = _chased(tables)
    overdue = [one for one in deliveries.overdue_shipments(found, as_of, longest) if one["uid"] not in chased]
    prices = stock.unit_prices(tables)
    flagged = _flagged(tables, context) if overdue else set()
    listed = []
    for one in overdue:
        totals = deliveries.shipment_totals([one], prices)
        part, part_units = _short_part(one, flagged)
        listed.append(
            {
                "uid": one["uid"],
                "supplier": one["supplier"],
                "shipped": one["shipped"],
                "days": one["daysOnTheWay"],
                "arrival": deliveries.estimated_arrival(one, as_of, longest),
                "units": stop_buying._whole(totals["units"]),
                "value": items.money(totals["value"])["money"],
                "parts": len({line["part"] for line in one["lines"]}),
                "short": part,
                "shortUnits": part_units,
            }
        )
    listed.sort(key=lambda one: (one["short"] is None, one["shipped"], one["uid"]))
    totals = deliveries.shipment_totals(overdue, prices)
    total = {"shipments": len(overdue), "units": stop_buying._whole(totals["units"]), "value": items.money(totals["value"])["money"]}
    return {
        "shipments": listed,
        "total": total,
        "suppliers": stop_buying._names(tables, stop_buying.SUPPLIER),
        "products": stop_buying._names(tables, stop_buying.PRODUCT),
    }


def _arrival(one):
    return items.keyed(OVERDUE) if one["arrival"] is None else items.date(one["arrival"])


def _row(one, worked):
    return {
        "kind": "row",
        "cells": [
            items.text(worked["suppliers"].get(one["supplier"], one["supplier"])),
            items.text("" if one["short"] is None else worked["products"].get(one["short"], one["short"])),
            items.text("") if one["short"] is None else items.count(one["shortUnits"], UNIT),
            items.count(one["parts"], PART),
            items.count(one["units"], UNIT),
            items.money(one["value"]),
            items.number(one["days"]),
            _arrival(one),
        ],
    }


def detect(tables, context, readings):
    try:
        worked = _worked(tables, context)
    except ValueError:
        return []
    total = worked["total"]
    if not worked["shipments"]:
        return []
    head = {
        "kind": "total",
        "cells": [
            items.count(total["shipments"], SHIPMENT),
            items.text(""),
            items.text(""),
            items.text(""),
            items.count(total["units"], UNIT),
            items.money(total["value"]),
            items.text(""),
            items.text(""),
        ],
    }
    return [
        {
            "subject": SUBJECT,
            "params": {
                "shipments": items.count(total["shipments"], SHIPMENT),
                "units": items.count(total["units"], UNIT),
                "value": items.money(total["value"]),
                "chased": items.count(total["shipments"], CHASED),
            },
            "facts": [],
            "rows": {"columns": COLUMNS, "main": MAIN, "rows": [head] + [_row(one, worked) for one in worked["shipments"]]},
            "amount": None,
        }
    ]


def plan(tables, context, candidate, option):
    """The change plan of the job's Confirm (see the module doc): one set of the chased time attribute to "@now" on each listed
    shipment, in row order, and no log record. A ValueError of the engine passes."""
    operations = [
        {"op": "set", "object": SHIPMENT_OBJECT, "uid": one["uid"], "values": {CHASED_ATTRIBUTE: NOW}}
        for one in _worked(tables, context)["shipments"]
    ]
    return {"operations": operations, "logRecord": None}


def figures(tables, context):
    """The figures of the module doc."""
    worked = _worked(tables, context)
    first = [one for one in worked["shipments"] if one["short"] is not None]
    return {
        "listed.shipments": worked["total"]["shipments"],
        "listed.units": worked["total"]["units"],
        "listed.value": worked["total"]["value"],
        "listed.order": " ".join(one["uid"] for one in worked["shipments"]),
        "first.shipments": len(first),
        "first.parts": " ".join(one["short"] for one in first),
        "first.units": " ".join(str(one["shortUnits"]) for one in first),
    }
