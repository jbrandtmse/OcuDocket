"""Step 3's "short today" decision: a part whose shippable stock is less than what the sales order lines due today need, so some of
those lines cannot ship whole. One candidate for each such part, short-today__<part uid>; none when no part is short.

detect(tables, context, readings) returns [] or one item of the interface of ocudocket.items for each part short today, sorted by part
uid. Every shared quantity is an engine quantity: the parts short today, their shippable stock, the due lines and the units each
needs come from ocudocket.engine.today.parts_short_today (at the context's minimum days, the default when the context holds none), the
stock on hand from ocudocket.engine.stock, a line's requested ship date from ocudocket.engine.sales.sales_orders, and the shipments
on the way, the overdue rule and the estimated arrival from ocudocket.engine.deliveries. This module adds no engine function: only
the two packs and the assembly of the item are its own.

The pack of an option walks the due lines that need the part in the option's order. A line ships whole when its units fit in what
is left of the shippable stock, and otherwise it waits and the walk goes on (first fit). A due line that does not need the part
always ships. The revenue of a line is its value; its revenue per unit is that value over the units of the part it needs, exact.
  by-revenue   revenue per unit, highest first; then the older requested ship date; then the sales order uid; then the line uid.
  oldest-first the older requested ship date first; then the sales order uid; then the line uid. A due order with no requested ship
               date sorts as the as-of date, where the engine places it.
The options are by-revenue (productNumber 1) and oldest-first (productNumber 2, leave-as-is), both with no amount. By-revenue is
recommended when the revenue it ships is greater than the revenue oldest-first ships, otherwise oldest-first is. The deadline is the
as-of date and the money at risk is the value of the lines that wait under oldest-first.

The words of the part reach a sentence only through three key parameters of the item (AD-15): title (<kind>.<part>.title), part
(<kind>.<part>.one) and parts (<kind>.<part>.many), <part> being the part uid in lowercase. When that is no key segment, the kind
passes <kind>.subject.fallback and <kind>.unit.one and <kind>.unit.many instead.

The facts state the part's stock and need, the shipments on the way that carry it, and that ordering more cannot help today. The
rows behind the main number are those shipments, total row first, sorted by ship date and uid: supplier, ship date, units of the
part and estimated arrival. The main cell of the total row is the count of the part's units on them. An overdue shipment has no
estimated arrival, so its arrival cell is the catalog key <kind>.row.overdue.

plan(tables, context, candidate, option) returns the change plan of an option, by-revenue or oldest-first (any other raises ValueError
naming it): {"operations": [...], "logRecord": {"packList": ...}}. The pack list is the pack of the option over every due line, once
each, in packing order: first the lines that need the part, in the option's walk order, then the lines that need none of it (they
ship), oldest first. A line is {group, store, basket, quantity, requestedShipDate, units, revenue, revenuePerUnit}: group is ship or
wait; store is the sales order's customer name (the customer id, then the order uid, when it has none) and basket the product name
(the product id when it has none); quantity and units are whole numbers, units being the units of the part the line needs; revenue is
the line's value and revenuePerUnit that value over the units, rounded half up to two places ("0.00" for a line that needs none of the
part). groups is {ship, wait}, each {count, revenue}, the option's figures. columns is {units, revenuePerUnit}, each the part's own
heading key with the kind's fallback heading (short-today.col.needed, short-today.col.per-unit); a part that is no key segment gets
the fallback key alone. The operations are one set of ocuChasedTime to @now on each listed shipment the overdue rule marks (the
shipments whose rows show the overdue key: deliveries.is_overdue, never a second date test) and that is not chased yet (the chase
job's own test, chase_overdue_shipments.chased_times: any non-empty ChasedTime), in row order, and no other write: a shipment already
chased keeps its first chased instant, the pack list is a plan, and stock on hand does not change.

figures(tables, context) returns the figures this kind owns (its file is expected/<dataset>/<as-of>/short-today.json), named
short-today.<part uid lowercase>.<name> for each part short today: on-hand, by-revenue.ship, by-revenue.ship-value,
by-revenue.wait, by-revenue.wait-value, oldest-first.ship, oldest-first.ship-value, oldest-first.wait, oldest-first.wait-value,
oldest-first.wait-orders, more-revenue, recommended (the productNumber of the recommended option), deadline, money-at-risk,
on-the-way.shipments, on-the-way.units, overdue.shipments, overdue.units, chased.shipments and chased.units (the listed shipments the
overdue rule marks that are not chased yet, which plan marks as chased, and the units of the part on them; with no mark they are the
shipments of overdue.* and their units). It returns {} when no part is short, and names no figure for a part whose uid makes no
figure name (its item is still served, with the fallback words).
"""
from decimal import Decimal
from fractions import Fraction

from ocudocket import items
from ocudocket.engine import deliveries, sales, stock, today
from ocudocket.engine.figures import FIGURE_NAME
from ocudocket.jobs import chase_overdue_shipments
from ocudocket.kinds import stop_buying

STEP = "3"
KIND = "short-today"

BY_REVENUE = "by-revenue"
OLDEST_FIRST = "oldest-first"

LINE = KIND + ".line"
SHIPMENT = KIND + ".shipment"
ORDER = KIND + ".order"
UNIT = KIND + ".unit"
FALLBACK = KIND + ".subject.fallback"
OVERDUE = KIND + ".row.overdue"
CHASED = KIND + ".chased"
SUPPLIER = stop_buying.SUPPLIER
PRODUCT = stop_buying.PRODUCT
CUSTOMER = "SC_Data.Customer"
SHIPMENT_OBJECT = "SupplyShipment"
CHASED_ATTRIBUTE = "ocuChasedTime"
NOW = "@now"


def _words(part):
    """The three keys that stand for the words of the part: {title, part, parts}. The part uid in lowercase names the keys; a part uid
    that is no key segment gets the kind's fallback and unit words."""
    segment = part.lower()
    keys = ["%s.%s.%s" % (KIND, segment, name) for name in ("title", "one", "many")]
    if all(items.KEY.fullmatch(key) is not None and key.count(".") == 2 for key in keys):
        return {"title": keys[0], "part": keys[1], "parts": keys[2]}
    return {"title": FALLBACK, "part": UNIT + ".one", "parts": UNIT + ".many"}


def _pack(lines, units, stock_units, key):
    """(ships, waits) of the lines that need the part, in the order of key (a function of a line): a line ships whole when its
    units (units is {line uid: units}) fit in what is left of stock_units, and otherwise it waits and the walk goes on."""
    left = stock_units
    ships, waits = [], []
    for line in sorted(lines, key=key):
        if units[line["uid"]] <= left:
            left -= units[line["uid"]]
            ships.append(line)
        else:
            waits.append(line)
    return ships, waits


def _by_revenue(units):
    def key(line):
        return (-(Fraction(line["value"]) / Fraction(units[line["uid"]])), line["requested"], line["order"], line["uid"])

    return key


def _oldest_first(line):
    return (line["requested"], line["order"], line["uid"])


def _option_figures(due, waits):
    """The figures of a pack of the due lines [{uid, order, value, ...}] in which the lines of waits wait: the lines and revenue that
    ship, those that wait, and the orders that wait."""
    waiting = {line["uid"] for line in waits}
    wait_value = sum((line["value"] for line in waits), Decimal(0))
    ship_value = sum((line["value"] for line in due if line["uid"] not in waiting), Decimal(0))
    return {
        "ship": len(due) - len(waits),
        "ship_value": ship_value,
        "wait": len(waits),
        "wait_value": wait_value,
        "wait_orders": len({line["order"] for line in waits}),
    }


def _shipments(tables, part, as_of):
    """The shipments on the way that carry the part (units of it above 0), sorted by ship date and uid: [{uid, supplier, shipped,
    units, overdue, chased, arrival}], units being the part's units on the shipment (a Decimal), overdue what deliveries.is_overdue says,
    chased whether the chase job's reader (chased_times) holds a mark for it and arrival the estimated arrival (None when overdue)."""
    shipments = deliveries.supply_shipments(tables)
    longest = deliveries.longest_delivery_days(shipments)
    marked = chase_overdue_shipments.chased_times(tables)
    found = []
    for shipment in deliveries.on_the_way(shipments):
        carried = sum((line["units"] for line in shipment["lines"] if line["part"] == part), Decimal(0))
        if carried <= 0:
            continue
        overdue = deliveries.is_overdue(shipment, as_of, longest)
        found.append(
            {
                "uid": shipment["uid"],
                "supplier": shipment["supplier"],
                "shipped": shipment["shipped"],
                "units": carried,
                "overdue": overdue,
                "chased": shipment["uid"] in marked,
                "arrival": deliveries.estimated_arrival(shipment, as_of, longest),
            }
        )
    return sorted(found, key=lambda one: (one["shipped"], one["uid"]))


def _worked(tables, context):
    """What the decisions are worked from: [{part, on_hand, shippable, needed, lines, due, by_revenue, oldest_first, shipments,
    as_of, units}] for each part short today, sorted by part uid. lines is the number of due lines, due the due lines [{uid, order,
    basket, quantity, value, requested}], units is {line uid: units of the part} of the lines that need the part, by_revenue and
    oldest_first are the figures of _option_figures of each pack, and as_of is the context's as-of date."""
    as_of = context["asOf"]
    found = today.parts_short_today(tables, as_of, stop_buying._minimum(context))
    if not found["parts"]:
        return []
    requested = {order["uid"]: order["requested"] for order in sales.sales_orders(tables)}
    due = [{**line, "requested": requested.get(line["order"]) or as_of} for line in found["lines"]]
    by_uid = {line["uid"]: line for line in due}
    lots = stock.inventory_lots(tables)
    prices = stock.unit_prices(tables)
    worked = []
    for each in found["parts"]:
        units = {one["line"]: one["units"] for one in each["lines"]}
        needing = [by_uid[uid] for uid in units]
        revenue = _option_figures(due, _pack(needing, units, each["shippable"], _by_revenue(units))[1])
        oldest = _option_figures(due, _pack(needing, units, each["shippable"], _oldest_first)[1])
        worked.append(
            {
                "part": each["part"],
                "on_hand": stock.stock_on_hand([lot for lot in lots if lot["part"] == each["part"]], prices)["units"],
                "shippable": each["shippable"],
                "needed": each["needed"],
                "lines": len(due),
                "due": due,
                "by_revenue": revenue,
                "oldest_first": oldest,
                "shipments": _shipments(tables, each["part"], as_of),
                "as_of": as_of,
                "units": units,
            }
        )
    return worked


def _more(one):
    """The revenue by-revenue ships beyond oldest-first, as money, never below 0."""
    return stop_buying._money(max(one["by_revenue"]["ship_value"] - one["oldest_first"]["ship_value"], Decimal(0)))


def _recommended(one):
    """The id of the recommended option: by-revenue when it ships more revenue than oldest-first, otherwise oldest-first."""
    return BY_REVENUE if one["by_revenue"]["ship_value"] > one["oldest_first"]["ship_value"] else OLDEST_FIRST


def _total_units(one):
    return sum((shipment["units"] for shipment in one["shipments"]), Decimal(0))


def _rows(one, tables):
    """The rows behind the main number: the total row, then one row for each shipment on the way that carries the part."""
    suppliers = stop_buying._names(tables, SUPPLIER)
    chased = chase_overdue_shipments.chased_times(tables)
    rows = [
        {
            "kind": "total",
            "cells": [items.text(""), items.text(""), items.count(stop_buying._whole(_total_units(one)), UNIT), items.text("")],
        }
    ]
    for shipment in one["shipments"]:
        rows.append(
            {
                "kind": "row",
                "cells": [
                    items.text(suppliers.get(shipment["supplier"], shipment["supplier"])),
                    items.date(shipment["shipped"]),
                    items.count(stop_buying._whole(shipment["units"]), UNIT),
                    items.keyed(OVERDUE) if shipment["overdue"] else items.date(shipment["arrival"]),
                ],
            }
        )
        if items._real_instant(chased.get(shipment["uid"])):
            rows[-1]["chasedAt"] = chased[shipment["uid"]]
    return {
        "columns": [KIND + ".col.supplier", KIND + ".col.shipped", KIND + ".col.units", KIND + ".col.arrival"],
        "main": 2,
        "rows": rows,
    }


def _overdue(one):
    """The listed shipments the overdue rule marks (their overdue field, from deliveries.is_overdue), in row order: the shipments whose
    rows show the overdue key and the overdue.* figures count."""
    return [shipment for shipment in one["shipments"] if shipment["overdue"]]


def _to_chase(one):
    """The listed shipments the overdue rule marks that are not chased yet, in row order: the shipments plan chases, the option's chased
    count and the chased.* figures count."""
    return [shipment for shipment in _overdue(one) if not shipment["chased"]]


def _option(option_id, number, labels, one):
    figure = one["by_revenue" if option_id == BY_REVENUE else "oldest_first"]
    params = {
        "chased": items.count(len(_to_chase(one)), CHASED),
        "ship": items.count(figure["ship"], LINE),
        "wait": items.number(figure["wait"]),
        "shipValue": items.money(stop_buying._money(figure["ship_value"])),
        "waitValue": items.money(stop_buying._money(figure["wait_value"])),
    }
    if option_id == BY_REVENUE:
        params["more"] = items.money(_more(one))
    else:
        params["waitOrders"] = items.count(figure["wait_orders"], ORDER)
    return {"id": option_id, "productNumber": number, "labels": labels, "params": params, "amount": None, "effect": []}


def _options(one):
    recommended = _recommended(one) == BY_REVENUE
    return [
        _option(BY_REVENUE, 1, ["recommended"] if recommended else [], one),
        _option(OLDEST_FIRST, 2, ["leave-as-is"] if recommended else ["recommended", "leave-as-is"], one),
    ]


def _candidate(one, tables):
    on_way = one["shipments"]
    risk = stop_buying._money(one["oldest_first"]["wait_value"])
    return {
        "subject": one["part"],
        "params": {
            **{name: items.keyed(key) for name, key in _words(one["part"]).items()},
            "onHand": items.number(stop_buying._whole(one["on_hand"])),
            "shippable": items.number(stop_buying._whole(one["shippable"])),
            "needed": items.number(stop_buying._whole(one["needed"])),
            "lines": items.count(one["lines"], LINE),
            "onTheWay": items.count(len(on_way), SHIPMENT),
            "onTheWayUnits": items.count(stop_buying._whole(_total_units(one)), UNIT),
        },
        "facts": [{"key": KIND + ".fact.stock"}, {"key": KIND + ".fact.on-the-way"}, {"key": KIND + ".fact.cannot-order"}],
        "rows": _rows(one, tables),
        "deadline": one["as_of"],
        "moneyAtRisk": risk,
        "options": _options(one),
    }


def detect(tables, context, readings):
    """One candidate for each part short today, sorted by part uid, or [] (see the module doc)."""
    return [_candidate(one, tables) for one in _worked(tables, context)]


def _headings(part):
    """{units, revenuePerUnit}: the headings that name the part in the pack list. Each is {key, fallback} (the part's own key, then the
    kind's), or the fallback key alone when the part uid is no key segment."""
    own = ["%s.%s.%s" % (KIND, part.lower(), name) for name in ("needed", "per-unit")]
    fallback = [KIND + ".col.needed", KIND + ".col.per-unit"]
    if _words(part)["title"] == FALLBACK or not all(items.KEY.fullmatch(key) is not None and key.count(".") == 2 for key in own):
        return {"units": fallback[0], "revenuePerUnit": fallback[1]}
    return {"units": {"key": own[0], "fallback": fallback[0]}, "revenuePerUnit": {"key": own[1], "fallback": fallback[1]}}


def _per_unit(value, units):
    """The revenue of a line over its units of the part, as money rounded half up to two places: "0.00" for no units."""
    return stop_buying._money(Decimal(value) / Decimal(units) if units else Decimal(0))


def _pack_list(one, option, tables):
    """The pack list of the option for the worked part (see the module doc)."""
    units = one["units"]
    key = _by_revenue(units) if option == BY_REVENUE else _oldest_first
    needing = [line for line in one["due"] if line["uid"] in units]
    _, waits = _pack(needing, units, one["shippable"], key)
    waiting = {line["uid"] for line in waits}
    rest = sorted((line for line in one["due"] if line["uid"] not in units), key=_oldest_first)
    customers = stop_buying._names(tables, CUSTOMER)
    products = stop_buying._names(tables, PRODUCT)
    owners = {order["uid"]: order["customer"] for order in sales.sales_orders(tables)}
    figure = one["by_revenue" if option == BY_REVENUE else "oldest_first"]
    shown = []
    for line in [*sorted(needing, key=key), *rest]:
        each = units.get(line["uid"], Decimal(0))
        customer = owners.get(line["order"])
        shown.append(
            {
                "group": "wait" if line["uid"] in waiting else "ship",
                "store": customers.get(customer) or customer or line["order"],
                "basket": products.get(line["basket"]) or line["basket"],
                "quantity": stop_buying._whole(line["quantity"]),
                "requestedShipDate": line["requested"],
                "units": stop_buying._whole(each),
                "revenue": stop_buying._money(line["value"]),
                "revenuePerUnit": _per_unit(line["value"], each),
            }
        )
    return {
        "columns": _headings(one["part"]),
        "groups": {
            "ship": {"count": figure["ship"], "revenue": stop_buying._money(figure["ship_value"])},
            "wait": {"count": figure["wait"], "revenue": stop_buying._money(figure["wait_value"])},
        },
        "lines": shown,
    }


def plan(tables, context, candidate, option):
    """The change plan of an option (see the module doc): {"operations": [...], "logRecord": {"packList": ...}}. An unknown option, or
    a subject that is no longer short today, raises ValueError naming it."""
    if option not in (BY_REVENUE, OLDEST_FIRST):
        raise ValueError("%r is not an option of the short today decision" % (option,))
    part = candidate["subject"]
    found = [one for one in _worked(tables, context) if one["part"] == part]
    if not found:
        raise ValueError("the part %s is not short today" % part)
    one = found[0]
    operations = [
        {"op": "set", "object": SHIPMENT_OBJECT, "uid": shipment["uid"], "values": {CHASED_ATTRIBUTE: NOW}} for shipment in _to_chase(one)
    ]
    return {"operations": operations, "logRecord": {"packList": _pack_list(one, option, tables)}}


def _name(part, name):
    figure = "%s.%s.%s" % (KIND, part.lower(), name)
    if FIGURE_NAME.fullmatch(figure) is None:
        raise ValueError("the part %s does not make a figure name" % part)
    return figure


def figures(tables, context):
    """The figures of the module doc, or {} when no part is short today."""
    found = {}
    for one in _worked(tables, context):
        part = one["part"]
        if FIGURE_NAME.fullmatch("%s.%s.on-hand" % (KIND, part.lower())) is None:
            continue
        overdue = _overdue(one)
        to_chase = _to_chase(one)
        found[_name(part, "on-hand")] = stop_buying._whole(one["on_hand"])
        for option_id, name in ((BY_REVENUE, "by_revenue"), (OLDEST_FIRST, "oldest_first")):
            figure = one[name]
            found[_name(part, option_id + ".ship")] = figure["ship"]
            found[_name(part, option_id + ".ship-value")] = stop_buying._money(figure["ship_value"])
            found[_name(part, option_id + ".wait")] = figure["wait"]
            found[_name(part, option_id + ".wait-value")] = stop_buying._money(figure["wait_value"])
        found[_name(part, "oldest-first.wait-orders")] = one["oldest_first"]["wait_orders"]
        found[_name(part, "more-revenue")] = _more(one)
        found[_name(part, "recommended")] = 1 if _recommended(one) == BY_REVENUE else 2
        found[_name(part, "deadline")] = one["as_of"]
        found[_name(part, "money-at-risk")] = stop_buying._money(one["oldest_first"]["wait_value"])
        found[_name(part, "on-the-way.shipments")] = len(one["shipments"])
        found[_name(part, "on-the-way.units")] = stop_buying._whole(_total_units(one))
        found[_name(part, "overdue.shipments")] = len(overdue)
        found[_name(part, "overdue.units")] = stop_buying._whole(sum((shipment["units"] for shipment in overdue), Decimal(0)))
        found[_name(part, "chased.shipments")] = len(to_chase)
        found[_name(part, "chased.units")] = stop_buying._whole(sum((shipment["units"] for shipment in to_chase), Decimal(0)))
    return found
