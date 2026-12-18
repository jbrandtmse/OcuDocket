"""Step 3's "move suppliers" decision: purchase order lines on order sit with suppliers that deliver late too often, and the lines can
go to the supplier most often on time. One candidate, move-suppliers__all (the subject is always all).

detect(tables, context, readings) returns [] or one item of the interface of ocudocket.items. Every shared quantity is an engine
quantity: the lines on order come from ocudocket.engine.deliveries.on_order, the on-time counts from deliveries.on_time_share, the
supplier a moved line goes to from ocudocket.engine.ordering.supplier_choice, the short parts from ocudocket.engine.supply.supply, the
parts short today from ocudocket.engine.today.parts_short_today (both at the context's minimum days, by stop_buying._minimum) and
the values from ocudocket.engine.stock.value_of. A purchase order's supplier, requested ship date and status are read as stop buying
reads them (stop_buying._orders, stop_buying._ship_day). A line's requested ship date is its own where it records one (stop buying's
defer writes one) and its order's otherwise, in the rows, the deadline and the plan alike. This module adds no engine function: only
the unreliable rule, the two move sets, the expected-late sums and the lateness probe are its own.

A supplier is unreliable when onTime over delivered is below the setting unreliable-share over 100. The comparison uses the two
counts as an exact fraction, never the rounded share, and a supplier with nothing delivered is never unreliable. The setting is a
whole number from 0 to 100 as text, 75 when the context holds none or a blank one, and anything else raises ValueError naming the
key. The lines are the lines on order whose purchase order's supplier is unreliable. There is no candidate when no such line exists,
or when the supplier choice is None or is itself unreliable: no move can lower the risk then.

The deadline is the earliest requested ship date of the lines that is after the as-of date, the as-of date when none is. The money
at risk is the value of all the lines.

The options are move-short (productNumber 1, recommended: the lines whose part is a short part, a part short today or a part that
the lateness probe below finds newly short, in one pass), move-all (productNumber 2: every line) and keep (productNumber 3,
leave-as-is: nothing moves). A move option's amount is the value of the lines it moves, and keep has none. When no line is for such
a part, move-short is left out and keep is recommended. Each option has the lines, units and value it moves, the lines expected
late and the supplier the lines go to (the supplier choice). The lines expected late of an option are the sum over every line of one
minus onTime over delivered of the supplier the line ends up with, worked exactly and rounded half up. The two move options carry
one effect line: the value on order with unreliable suppliers before and after the move.

The risk note's lateness clause is worked, not assumed. The worst lateness on record is the most whole days over all suppliers that a
delivered supplier shipment arrived after its requested delivery date. The module delays the requested delivery date of every
purchase order of an unreliable supplier, and of each of its lines that records its own, by that many days, and runs
ocudocket.engine.supply.supply on those tables. When the short parts are unchanged the item says so (note.risk); otherwise it says
only that the move reduces a risk (note.risk-only). The reason of the recommended option follows the same probe through two key
parameters: premise (<kind>.reason.short-only, the sentence that only the lines for short parts and parts short today can add to a
shortfall) and, on move-short, lateness (<kind>.reason.no-new-short, the clause that the other lines' lateness creates no short part);
each is <kind>.reason.none, the empty entry, when the probe finds a new short part. In that case move-short's premise is instead
<kind>.reason.newly-short, which names the new part whose first short day is earliest (then the lower uid) through three more
parameters of the option: newUnits (that day's unmet need in whole units), newPart (the key of the part's words,
<kind>.<part uid lowercase>.one or .many by the units, or the kind's unit words when the uid is no key segment) and newDay (the
day); the entry's placeholders are filled from them. One pass is enough: a move keeps the lines' dates, so a part whose lines
all moved has no delayed arrival, and a part with lines left has the same delayed arrivals in the next probe as in this one.

The words of a supplier reach a sentence only as key parameters (AD-15): <kind>.<supplier uid lowercase>.name. A supplier uid that is
no key segment passes <kind>.subject.fallback. The words of a part do too: <kind>.<part uid lowercase>.one or .many, or the kind's
unit.one or unit.many when the uid is no key segment.

plan(tables, context, candidate, option) is worked when the command runs, from the tables it is given, over the lines that detect
showed for the option (_worked: moves) and the supplier it showed (chosen). It returns {"operations": [...], "logRecord": None},
and every operation is a set. An order whose lines on order all move (a line that is shipped in full or cancelled does not count)
has its supplier changed: one set on PurchaseOrder with supplierId. A moved line whose order also holds a line on order that
stays is set on PurchaseOrderLine: purchaseOrderId is the target order, and requestedShipDate and requestedDeliveryDate are the
line's own dates where it records them and its order's otherwise, as the date part plus stop_buying.MIDNIGHT (a date that neither
records is left out), so that the engine's lines on order are the same before and after. The target is an order of the chosen
supplier that holds a line on order and has the status of the line's present order; of those, the order whose requested delivery
date is the fewest days from the line's, then the earlier such date, then the lower uid (an order or line with no such date comes
after every dated one). An order that the plan itself turns over to the chosen supplier is never a target: the tables still give it
its old supplier. The order rows come first and the line rows after them, each group in the _in_row_order of its first moved line.
No order's value, and no other field of a line, is sent. keep gives no operation and no record. ValueError names the option, the
supplier, the line or the part when the option is not one of the decision, the decision is no longer raised (no candidate, or the
option moves no line), the chosen supplier is not in the supplier table, a moved line's part is not in the product table or a split
line has no target order.

figures(tables, context) returns the figures this kind owns (its file is expected/<dataset>/<as-of>/move-suppliers.json), named
move-suppliers.<name>: unreliable (the uids, joined by a space), deadline, money-at-risk, past.lines (the lines whose requested ship
date is before the as-of date), recommended (the productNumber of the recommended option), move-short.lines|units|value|late|after and
move-short.<part uid lowercase>.lines|units|value for each part it moves, move-all.lines|units|value|late|after (the value on order
with unreliable suppliers once the option's lines have moved), keep.late, lateness.days
and lateness.new-short (the short parts that the delay adds). It returns {} when there is no candidate, and names no per-part figure
for a part whose uid makes no figure name.
"""
import datetime
import re
from decimal import Decimal
from fractions import Fraction

from ocudocket import items
from ocudocket.engine import deliveries, ordering, sales, stock, supply, today
from ocudocket.engine.figures import FIGURE_NAME
from ocudocket.kinds import stop_buying

STEP = "3"
KIND = "move-suppliers"

SETTING = "unreliable-share"
DEFAULT_SHARE = 75
WHOLE = re.compile(r"[0-9]+")

MOVE_SHORT = "move-short"
MOVE_ALL = "move-all"
KEEP = "keep"

LINE = KIND + ".line"
UNIT = KIND + ".unit"
FALLBACK = KIND + ".subject.fallback"
SHORT_ONLY = KIND + ".reason.short-only"
NO_NEW_SHORT = KIND + ".reason.no-new-short"
NEWLY_SHORT = KIND + ".reason.newly-short"
NONE = KIND + ".reason.none"
SUPPLIER = stop_buying.SUPPLIER
PRODUCT = stop_buying.PRODUCT
ORDER_OBJECT = "PurchaseOrder"


def _share(context):
    """The setting unreliable-share of the context, as a whole number of percent from 0 to 100; the default when the context holds
    none or a blank one, and ValueError naming the key when it is anything else."""
    settings = (context or {}).get("settings") or {}
    text = settings.get(SETTING)
    if text is None or (isinstance(text, str) and text.strip() == ""):
        return DEFAULT_SHARE
    if not isinstance(text, str) or WHOLE.fullmatch(text.strip()) is None or int(text.strip()) > 100:
        raise ValueError("the setting %s is %r, and it must be a whole number of percent from 0 to 100" % (SETTING, text))
    return int(text.strip())


def _supplier_key(uid):
    """The key that stands for the name of the supplier: <kind>.<uid lowercase>.name; the kind's fallback when that is no key."""
    key = "%s.%s.name" % (KIND, uid.lower())
    if items.KEY.fullmatch(key) is not None and key.count(".") == 2:
        return key
    return FALLBACK


def _part_words(part, units):
    """The key of the words of a part for a number of units: <kind>.<part uid lowercase>.one for one unit, else .many; the kind's
    unit.one or unit.many when the uid is no key segment."""
    many = units != 1
    key = "%s.%s.%s" % (KIND, part.lower(), "many" if many else "one")
    if items.KEY.fullmatch(key) is not None and key.count(".") == 2:
        return key
    return UNIT + (".many" if many else ".one")


def _unreliable(shares, percent):
    """The supplier uids, sorted, whose on-time share is below percent: onTime over delivered as an exact fraction. A supplier with
    nothing delivered is never among them."""
    limit = Fraction(percent, 100)
    return sorted(uid for uid, found in shares.items() if found["delivered"] > 0 and Fraction(found["onTime"], found["delivered"]) < limit)


def _fraction(shares, uid):
    return Fraction(shares[uid]["onTime"], shares[uid]["delivered"])


def _late(lines, moved, shares, chosen):
    """The lines expected late, as a whole number: over every line one minus onTime over delivered of the supplier the line ends
    up with (chosen for a line whose uid is in moved, its own supplier otherwise), summed exactly and rounded half up."""
    total = sum((1 - _fraction(shares, chosen if line["uid"] in moved else line["supplier"]) for line in lines), Fraction(0))
    return stop_buying._whole(total)


def _later(text, days):
    """The recorded date text with its date part moved days later (the rest of the text stays); an empty text stays empty."""
    text = (text or "").strip()
    if not text:
        return text
    day = datetime.date.fromisoformat(text[:10]) + datetime.timedelta(days=days)
    return day.isoformat() + text[10:]


def _worst_lateness(shipments):
    """The most whole days a delivered supplier shipment arrived after its requested delivery date, 0 when none arrived late."""
    days = [
        (datetime.date.fromisoformat(shipment["delivered"]) - datetime.date.fromisoformat(shipment["requested"])).days
        for shipment in shipments
        if shipment["delivered"] is not None and shipment["requested"] is not None
    ]
    return max([0, *days])


def _delayed(tables, suppliers, days):
    """The tables with the requested delivery date of every purchase order of the suppliers, and of each of their lines that
    records its own, days later."""
    orders = stop_buying._orders(tables)
    held = {uid for uid, order in orders.items() if order["supplier"] in suppliers}
    data = dict(tables)
    data[deliveries.ORDERS] = [
        dict(row, RequestedDeliveryDate=_later(row.get("RequestedDeliveryDate"), days)) if row["ID"] in held else row
        for row in tables[deliveries.ORDERS]
    ]
    data[deliveries.ORDER_LINES] = [
        dict(row, RequestedDeliveryDate=_later(row["RequestedDeliveryDate"], days))
        if row["OrderId"] in held and (row.get("RequestedDeliveryDate") or "").strip()
        else row
        for row in tables[deliveries.ORDER_LINES]
    ]
    return data


def _lateness(tables, context, shipments, suppliers, short):
    """{days, newShort, same, new}: the worst lateness on record, the number of parts that are short once the requested delivery
    dates of the unreliable suppliers' orders are that many days later and were not short before (short is the short parts as they
    are), whether the short parts are then the same, and those new parts as [{part, day, units}] sorted by day and uid: day is the
    part's first short day, units that day's unmet need in whole units."""
    days = _worst_lateness(shipments)
    delayed = _delayed(tables, suppliers, days)
    found = supply.supply(delayed, context["asOf"], context["horizon"], stop_buying._minimum(context))
    after = found["short"]
    new = []
    for part in set(after) - set(short):
        first = found["parts"][part]["shortDays"][0]
        new.append({"part": part, "day": first, "units": stop_buying._whole(found["parts"][part]["days"][first]["short"])})
    new.sort(key=lambda one: (one["day"], one["part"]))
    return {"days": days, "newShort": len(new), "same": sorted(after) == sorted(short), "new": new}


def _line_dates(tables, uids):
    """{line uid: the date part of the line's own requested ship date, or None when it records none}, for the lines of uids."""
    return {
        row["ID"]: sales._date_part(row.get("RequestShipDate"), "purchase order line", "requested ship date", row["ID"])
        for row in tables[deliveries.ORDER_LINES]
        if row["ID"] in uids
    }


def _worked(tables, context):
    """What the decision is worked from, or None when there is no candidate: {as_of, lines, on_order, orders, suppliers, shares,
    chosen, prices, moves, late, lateness}. lines are the lines on order of the unreliable suppliers [{uid, order, part, units,
    requested, supplier, ship}] in the order of deliveries.on_order, ship being the line's own requested ship date, else its order's
    (None when neither records one), on_order every line on order as deliveries.on_order gives it,
    orders stop_buying._orders, suppliers their uids sorted, shares deliveries.on_time_share, chosen the
    supplier choice, prices stock.unit_prices, moves the uids of the lines of each option ({move-short: the lines whose part is a
    short part, a part short today or a part that the lateness check finds newly short, move-all: every line}), late the lines expected late of each option ({move-short, move-all,
    keep}) and lateness _lateness."""
    as_of = context["asOf"]
    minimum = stop_buying._minimum(context)
    percent = _share(context)
    shipments = deliveries.supply_shipments(tables)
    shares = deliveries.on_time_share(shipments, deliveries.suppliers(tables))
    suppliers = _unreliable(shares, percent)
    chosen = ordering.supplier_choice(shares)
    if not suppliers or chosen is None or chosen in suppliers:
        return None
    orders = stop_buying._orders(tables)
    on_order = deliveries.on_order(deliveries.purchase_orders(tables), deliveries.purchase_order_lines(tables), shipments)
    held = [line for line in on_order if orders[line["order"]]["supplier"] in suppliers]
    if not held:
        return None
    own = _line_dates(tables, {line["uid"] for line in held})
    lines = []
    for line in held:
        order = orders[line["order"]]
        ship = own[line["uid"]] or stop_buying._ship_day(order["ship"], line["order"])
        lines.append({**line, "supplier": order["supplier"], "ship": ship})
    short = set(supply.supply(tables, as_of, context["horizon"], minimum)["short"])
    lateness = _lateness(tables, context, shipments, suppliers, short)
    parts = short | {one["part"] for one in today.parts_short_today(tables, as_of, minimum)["parts"]} | {one["part"] for one in lateness["new"]}
    every = {line["uid"] for line in lines}
    moved = {line["uid"] for line in lines if line["part"] in parts}
    moves = {MOVE_SHORT: moved, MOVE_ALL: every}
    return {
        "as_of": as_of,
        "lines": lines,
        "on_order": on_order,
        "orders": orders,
        "suppliers": suppliers,
        "shares": shares,
        "chosen": chosen,
        "prices": stock.unit_prices(tables),
        "moves": moves,
        "late": {MOVE_SHORT: _late(lines, moved, shares, chosen), MOVE_ALL: _late(lines, every, shares, chosen), KEEP: _late(lines, set(), shares, chosen)},
        "lateness": lateness,
    }


def _of(worked, moved):
    """The lines of the uids in moved, in line order."""
    return [line for line in worked["lines"] if line["uid"] in moved]


def _sum(worked, lines):
    """{lines, units, value} of the lines: the count, the whole units and the value as money."""
    return {
        "lines": len(lines),
        "units": stop_buying._whole(sum((line["units"] for line in lines), Decimal(0))),
        "value": stop_buying._money(stop_buying._value(lines, worked["prices"])),
    }


def _figure(worked, option_id):
    return _sum(worked, _of(worked, worked["moves"][option_id]))


def _present(worked):
    """The ids of the move options that are offered: move-short only when it moves a line."""
    return [one for one in (MOVE_SHORT, MOVE_ALL) if worked["moves"][one]]


def _deadline(worked):
    after = [line["ship"] for line in worked["lines"] if line["ship"] is not None and line["ship"] > worked["as_of"]]
    return min(after) if after else worked["as_of"]


def _past(worked):
    return sum(1 for line in worked["lines"] if line["ship"] is not None and line["ship"] < worked["as_of"])


def _in_row_order(lines):
    """The lines sorted by requested ship date (none first), part and line uid: the order of the rows."""
    return sorted(lines, key=lambda one: (one["ship"] or "", one["part"], one["uid"]))


def _rows(worked, tables, total):
    """The rows behind the main number: the total row, then one row for each line, sorted by requested ship date, part and line
    uid. Names are the product's and the supplier's names, and a uid stands in for a name the tables do not hold."""
    parts, suppliers = stop_buying._names(tables, PRODUCT), stop_buying._names(tables, SUPPLIER)
    offered = _present(worked)
    rows = [
        {
            "kind": "total",
            "cells": [items.count(total["lines"], LINE), items.text(""), items.text(""), items.count(total["units"], UNIT), items.money(total["value"])],
        }
    ]
    for line in _in_row_order(worked["lines"]):
        rows.append(
            {
                "kind": "row",
                "cells": [
                    items.text(parts.get(line["part"], line["part"])),
                    items.text(suppliers.get(line["supplier"], line["supplier"])),
                    items.date(line["ship"]) if line["ship"] is not None else items.text(""),
                    items.count(stop_buying._whole(line["units"]), UNIT),
                    items.money(stop_buying._money(stop_buying._value([line], worked["prices"]))),
                ],
                "changedBy": [one for one in offered if line["uid"] in worked["moves"][one]],
            }
        )
    return {
        "columns": [KIND + ".col.part", KIND + ".col.supplier", KIND + ".col.ship", KIND + ".col.units", KIND + ".col.value"],
        "main": 4,
        "rows": rows,
    }


def _after(total, figure):
    """The value on order with unreliable suppliers once the lines of the figure have moved, as money text: the total's value less the
    figure's. The effect line and the figures read it here."""
    return stop_buying._money(Decimal(total["value"]) - Decimal(figure["value"]))


def _option(worked, option_id, number, labels, total):
    """One option: its figures as parameters, its amount (the value it moves, none for keep), its effect line and its note. The
    recommended option also holds the key parameters of its reason (premise, and lateness on move-short), which follow the
    lateness probe: the empty entry when the probe finds a new short part, except that move-short then names the first new part
    (premise reason.newly-short, with the parameters newUnits, newPart and newDay that fill it)."""
    figure = _sum(worked, []) if option_id == KEEP else _figure(worked, option_id)
    params = {
        "lines": items.count(figure["lines"], LINE),
        "units": items.count(figure["units"], UNIT),
        "value": items.money(figure["value"]),
        "late": items.number(worked["late"][option_id]),
        "allLines": items.count(total["lines"], LINE),
        "to": items.keyed(_supplier_key(worked["chosen"])),
    }
    holds = worked["lateness"]["same"]
    new = worked["lateness"]["new"]
    if "recommended" in labels:
        if option_id == MOVE_SHORT and new:
            params["premise"] = items.keyed(NEWLY_SHORT)
            params["newUnits"] = items.number(new[0]["units"])
            params["newPart"] = items.keyed(_part_words(new[0]["part"], new[0]["units"]))
            params["newDay"] = items.date(new[0]["day"])
        else:
            params["premise"] = items.keyed(SHORT_ONLY if holds else NONE)
    if option_id == MOVE_SHORT and "recommended" in labels:
        everything = _figure(worked, MOVE_ALL)
        params["allLate"] = items.number(worked["late"][MOVE_ALL])
        params["otherLines"] = items.number(total["lines"] - figure["lines"])
        params["allValue"] = items.money(everything["value"])
        params["lateness"] = items.keyed(NO_NEW_SHORT if holds else NONE)
    moves = option_id != KEEP
    return {
        "id": option_id,
        "productNumber": number,
        "labels": labels,
        "params": params,
        "amount": figure["value"] if moves else None,
        "effect": [{"key": KIND + ".effect.on-order", "before": items.money(total["value"]), "after": items.money(_after(total, figure))}] if moves else [],
        "notes": [KIND + ".note." + option_id],
    }


def _options(worked, total):
    """The offered options, in product order: move-short (when it moves a line), move-all and keep, with the recommended label on
    move-short, or on keep when move-short is left out."""
    offered = _present(worked)
    first = MOVE_SHORT in offered
    found = []
    if first:
        found.append(_option(worked, MOVE_SHORT, 1, ["recommended"], total))
    found.append(_option(worked, MOVE_ALL, 2, [], total))
    found.append(_option(worked, KEEP, 3, ["leave-as-is"] if first else ["recommended", "leave-as-is"], total))
    return found


def _candidate(worked, tables):
    total = _sum(worked, worked["lines"])
    chosen = worked["shares"][worked["chosen"]]
    facts = [
        {
            "key": KIND + ".fact.supplier",
            "params": {
                "supplier": items.keyed(_supplier_key(uid)),
                "onTime": items.number(worked["shares"][uid]["onTime"]),
                "delivered": items.number(worked["shares"][uid]["delivered"]),
            },
        }
        for uid in worked["suppliers"]
    ]
    risk = KIND + (".note.risk" if worked["lateness"]["same"] else ".note.risk-only")
    facts.append({"key": KIND + ".fact.on-order", "notes": [KIND + ".note.price", KIND + ".note.can-move", risk]})
    facts.append(
        {
            "key": KIND + ".fact.to",
            "params": {
                "to": items.keyed(_supplier_key(worked["chosen"])),
                "toOnTime": items.number(chosen["onTime"]),
                "toDelivered": items.number(chosen["delivered"]),
            },
        }
    )
    return {
        "subject": "all",
        "params": {
            "lines": items.count(total["lines"], LINE),
            "units": items.count(total["units"], UNIT),
            "value": items.money(total["value"]),
            "past": items.count(_past(worked), LINE),
        },
        "facts": facts,
        "rows": _rows(worked, tables, total),
        "deadline": _deadline(worked),
        "moneyAtRisk": total["value"],
        "options": _options(worked, total),
    }


def detect(tables, context, readings):
    """The one move suppliers candidate, or [] (see the module doc)."""
    worked = _worked(tables, context)
    return [] if worked is None else [_candidate(worked, tables)]


def _near(line, order):
    """The sort key of a target order for a line: the order whose requested delivery date is the fewest days from the line's, then
    the earlier such date, then the lower uid. An order or a line with no such date sorts after every dated one."""
    wanted, found = line["requested"], order["requested"]
    if wanted is None or found is None:
        return (1, 0, "", order["uid"])
    days = abs((datetime.date.fromisoformat(found) - datetime.date.fromisoformat(wanted)).days)
    return (0, days, found, order["uid"])


def _targets(worked, tables):
    """The orders a split line can go to: [{uid, status, requested}] in table order, the orders of the chosen supplier that hold a
    line on order."""
    holding = {line["order"] for line in worked["on_order"]}
    requested = {order["uid"]: order["requested"] for order in deliveries.purchase_orders(tables)}
    return [
        {"uid": uid, "status": order["status"], "requested": requested[uid]}
        for uid, order in worked["orders"].items()
        if order["supplier"] == worked["chosen"] and uid in holding
    ]


def _target(line, worked, targets):
    """The uid of the order a split line goes to (see the module doc); ValueError naming the line when there is none."""
    status = worked["orders"][line["order"]]["status"]
    found = sorted((order for order in targets if order["status"] == status), key=lambda order: _near(line, order))
    if not found:
        raise ValueError(
            "the purchase order line %s has no order of %s with the status %s and a line on order to move to" % (line["uid"], worked["chosen"], status)
        )
    return found[0]["uid"]


def _checked(worked, tables, moved):
    """Raises ValueError naming the supplier, or the part and its line, that the tables do not hold."""
    if worked["chosen"] not in {row["ID"] for row in tables.get(deliveries.SUPPLIERS) or []}:
        raise ValueError("the supplier %s is not in the supplier table" % worked["chosen"])
    parts = {row["ID"] for row in tables.get(PRODUCT) or []}
    for line in _in_row_order(moved):
        if line["part"] not in parts:
            raise ValueError("the part %s of the purchase order line %s is not in the product table" % (line["part"], line["uid"]))


def plan(tables, context, candidate, option):
    """The change plan of an option (see the module doc): {"operations": [...], "logRecord": None}. An unknown option, a decision
    that is no longer raised and a reference the tables do not hold raise ValueError naming it."""
    if option not in (MOVE_SHORT, MOVE_ALL, KEEP):
        raise ValueError("%r is not an option of the move suppliers decision" % (option,))
    worked = _worked(tables, context)
    if worked is None:
        raise ValueError("the move suppliers decision is no longer raised")
    if option == KEEP:
        return {"operations": [], "logRecord": None}
    if not worked["moves"][option]:
        raise ValueError("the option %s moves no line now" % option)
    moved = _of(worked, worked["moves"][option])
    _checked(worked, tables, moved)
    on_order = {}
    for line in worked["on_order"]:
        on_order.setdefault(line["order"], set()).add(line["uid"])
    whole, split = [], []
    for line in _in_row_order(moved):
        if on_order[line["order"]] <= worked["moves"][option]:
            if line["order"] not in whole:
                whole.append(line["order"])
        else:
            split.append(line)
    targets = _targets(worked, tables)
    operations = [{"op": "set", "object": ORDER_OBJECT, "uid": uid, "values": {"supplierId": worked["chosen"]}} for uid in whole]
    for line in split:
        values = {"purchaseOrderId": _target(line, worked, targets)}
        for name, day in (("requestedShipDate", line["ship"]), ("requestedDeliveryDate", line["requested"])):
            if day is not None:
                values[name] = day + stop_buying.MIDNIGHT
        operations.append({"op": "set", "object": stop_buying.LINE_OBJECT, "uid": line["uid"], "values": values})
    return {"operations": operations, "logRecord": None}


def _part_figure(part, name):
    """The name of a figure of a part that move-short moves: <kind>.move-short.<part uid lowercase>.<name>."""
    return "%s.%s.%s.%s" % (KIND, MOVE_SHORT, part.lower(), name)


def figures(tables, context):
    """The figures of the module doc, or {} when there is no candidate."""
    worked = _worked(tables, context)
    if worked is None:
        return {}
    total = _sum(worked, worked["lines"])
    found = {
        KIND + ".unreliable": " ".join(worked["suppliers"]),
        KIND + ".deadline": _deadline(worked),
        KIND + ".money-at-risk": total["value"],
        KIND + ".past.lines": _past(worked),
        KIND + ".recommended": 1 if worked["moves"][MOVE_SHORT] else 3,
    }
    for option_id in _present(worked):
        figure = _figure(worked, option_id)
        for name in ("lines", "units", "value"):
            found["%s.%s.%s" % (KIND, option_id, name)] = figure[name]
        found["%s.%s.late" % (KIND, option_id)] = worked["late"][option_id]
        found["%s.%s.after" % (KIND, option_id)] = _after(total, figure)
    moved = _of(worked, worked["moves"][MOVE_SHORT])
    for part in sorted({line["part"] for line in moved}):
        if FIGURE_NAME.fullmatch(_part_figure(part, "lines")) is None:
            continue
        figure = _sum(worked, [line for line in moved if line["part"] == part])
        for name in ("lines", "units", "value"):
            found[_part_figure(part, name)] = figure[name]
    found[KIND + ".keep.late"] = worked["late"][KEEP]
    found[KIND + ".lateness.days"] = worked["lateness"]["days"]
    found[KIND + ".lateness.new-short"] = worked["lateness"]["newShort"]
    return found
