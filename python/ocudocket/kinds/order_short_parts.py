"""Step 3's "order short parts" decision: the parts that will run short against need through the horizon, what ordering them costs and
how much forecast revenue rests on them. One candidate, order-short-parts__all, over every short part; none when no part is short,
and none when no order lead time or no supplier can be worked (there is then no order-by date and no supplier to name) or when no
short part is left to order (every one is too soon for any order, has no one unit price or rounds to no unit).

detect(tables, context, readings) returns [] or that one item of the interface of ocudocket.items. Every shared quantity is an
engine quantity (AD-4): the supply against need, the parts that run short and the units short on each day come from
ocudocket.engine.supply.supply, the order lead time, the supplier choice and the order-by date (with its worked-from and too-soon
days) from ocudocket.engine.ordering, the supplier's on-time record from ocudocket.engine.deliveries, the forecast and open-order
need from ocudocket.engine.need, the unit prices from ocudocket.engine.stock and a basket's ordered revenue from
ocudocket.engine.sales. This module adds no engine function: the three orders, the baskets not built and the assembly of the item
are its own. Units are whole numbers, the exact figure rounded half up.

The three options are full-order (productNumber 1), cautious (productNumber 2) and order-nothing (productNumber 3, leave-as-is, no
amount). The cautious option is offered only when it orders something and less than the full order (0 < its units < the full
order's units); otherwise it is left out of the item, order-nothing takes the cautious label in its place, and no press of cautious
can settle the decision (plan refuses it). When it is left out and every ordered part's worked-from day (ordering.order_by_date) is
after the end of the as-of date's month, order-nothing carries one note, no-cautious, with the params through (that month end)
and coverFrom (the earliest worked-from day of the ordered parts): no short day through the month end can be covered by an order
placed on the as-of date, and coverFrom is the first short day one can cover. When it is left out while some ordered part's
worked-from day is on or before the month end (it then orders the full order's units or rounds to no unit), no note is shown. A
part's delivery day is the day before the short day its order-by date is worked from. Its full quantity is the largest
unmet need carried at the end of any day from its delivery day through the horizon, in whole units (half up), so that an order
delivered that day leaves no short day from it. Its cautious quantity is the same through the end of the as-of date's month (the
horizon when that is earlier), and 0 when the delivery day is after it; the days it covers are among the full quantity's, so it is
never more than the full quantity. A part is ordered only when it has an order-by date, a unit price and a full quantity above 0: a
part whose every short day is too soon for any order, or whose shortfall rounds to no unit, has no order, no deadline and no part
fact, and a part with no one unit price (one with no lot and no purchase order line, or one that plugins sets aside under the
one-price rule) adds nothing to a cost or to the money at risk. Each short part with no one unit price that has an order-by date is
given a fact.no-price; a part whose every short day is too soon is not orderable and is not named. A cost is the units times the part's
one price, rounded half up to cents. The recommended option is full-order when its cost is less than the money at risk, otherwise
cautious when it is offered, otherwise order-nothing. The deadline is the earliest order-by date of the ordered parts.

The money at risk is the forecast revenue of the baskets that are not built when nothing is ordered. A part's shortfall falls on the
one basket that holds it (a bill of materials row that is not an alternate) and has the least ordered revenue per unit ordered over
the quantity of the part in it, the smaller basket uid on a tie; a basket that has no ordered revenue takes none. A basket's units
not built are the largest shortfall over quantity of the parts that fall on it (counted once), and its revenue is those units times
its price, rounded half up to cents; the money at risk is the sum of the baskets' revenues. No option names a substitute part.

The words of a part, a basket and the supplier reach a sentence only as key parameters of the item (AD-15): <kind>.<uid in
lowercase>.one and .many for a part or a basket, <kind>.<supplier uid in lowercase>.name for the supplier. A uid that is no key
segment passes <kind>.unit.one and .many (a part), <kind>.basket.one and .many (a basket) or <kind>.subject.fallback (the supplier)
instead. The week table's headings that name a part are {key, fallback} columns: the part's own key and the kind's col.* heading.

The effect of full-order and cautious is one line, the forecast revenue not built before and after: before is the money at risk and
after is the money at risk of the shortfall the option leaves (the basket rule over each ordered part's exact horizon shortfall less
the option's units, a remainder below half a unit counting as none). cautious also states in remaining the whole units that it
leaves (the half-up sum of those remainders). order-nothing has no effect line.

The facts state, in order: for each part with an order, its shortfall at the horizon, what is needed through the end of the month and
its order-by date with the short day it is worked from; for each run of consecutive too-soon days of a part, that ordering cannot
help (and the day after the run when it closes the shortage); for each short part with no one unit price that has an order-by date,
that it is not ordered;
the forecast and open-order need; and the supplier with its on-time record. The rows behind the main number are the baskets not built, total row first, by basket uid: the basket, its units not built
and its forecast revenue (the main cell). The weeks block holds, for each short part in uid order, the units needed, delivered and
short at the end of each week of the window (need.weeks); need and delivered are the whole units of the running total less those of
the week before, so each column adds up to the part's whole units.

plan(tables, context, candidate, option) is worked when the command runs, from the same _worked that detect uses. full-order and
cautious create, for each ordered part with units to order, by part uid, one PurchaseOrder followed by its PurchaseOrderLine: the
order {supplierId (the supplier the engine chose), orderStatus Open, orderPlacedDate (the as-of date), requestedDeliveryDate (the
part's delivery day), orderValue} and the line {purchaseOrderId (the order's uid), lineNumber 10, productId, quantity (whole
units), value, status Active}. Dates are midnight UTC of the day (YYYY-MM-DDT00:00:00Z, the form the product's data API accepts),
a value is the units times the part's one price as a two-place decimal string, and each created uid is items.created_uid of the
candidate's uid and the row's place in the plan. A value that is not a whole number of cents raises ValueError naming the part, and
so does a decision that is no longer raised. order-nothing gives no row, and any other option id raises ValueError naming it, and so
does cautious when it is not offered, naming the as-of date. The
created lines carry the part's one price, so the one-price rule and the order lead time read the same after the orders.

figures(tables, context) returns the figures this kind owns (its file is expected/<dataset>/<as-of>/order-short-parts.json), named
order-short-parts.<name>: deadline, money-at-risk, recommended (the productNumber: 1, 2 or 3), full.cost, full.units, cautious.cost,
cautious.units, cautious.through, not-built (the units not built in all), full.at-risk-after and cautious.at-risk-after (the money
at risk after the option), cautious.remaining (the units it leaves), for each part with an order <part uid lowercase>.full,
.full-cost, .cautious, .cautious-cost and .delivery, for each part with a too-soon run (the first run) .too-soon.short, .too-soon.days and
.too-soon.closed-by (left out when the run has no closing day), and for each basket not built <basket uid lowercase>.not-built and
.revenue. Every cautious.* figure and each part's .cautious and .cautious-cost are left out when the cautious option is not offered.
It returns {} when no part is short or no candidate can be worked, and names no figure for a uid that makes no figure name
(its item is still served, with the fallback words). The order-by dates, the lead time, the supplier, need and supply are not
restated: the engine's files own them.
"""
from datetime import date, timedelta
from fractions import Fraction

from ocudocket import items
from ocudocket.engine import deliveries, need, ordering, sales, stock, supply
from ocudocket.engine.figures import FIGURE_NAME
from ocudocket.engine.figures_2a import _total, _units
from ocudocket.kinds import stop_buying

STEP = "3"
KIND = "order-short-parts"
SUBJECT = "all"

FULL = "full-order"
CAUTIOUS = "cautious"
NOTHING = "order-nothing"

UNIT = KIND + ".unit"
BASKET = KIND + ".basket"
DAY = KIND + ".day"
DELIVERY = KIND + ".delivery"
FALLBACK = KIND + ".subject.fallback"
COLUMNS = ("need", "delivered", "short")
PRODUCT = stop_buying.PRODUCT
HALF = Fraction(1, 2)
MIDNIGHT = stop_buying.MIDNIGHT
ORDER_OBJECT = "PurchaseOrder"
LINE_OBJECT = stop_buying.LINE_OBJECT
ORDER_STATUS = stop_buying.OPEN
LINE_STATUS = "Active"
LINE_NUMBER = "10"


def _segment(uid, names):
    """The keys <kind>.<uid in lowercase>.<name> for each of the names when every one is a catalog key of three segments, else None."""
    keys = ["%s.%s.%s" % (KIND, uid.lower(), name) for name in names]
    if all(items.KEY.fullmatch(key) is not None and key.count(".") == 2 for key in keys):
        return keys
    return None


def _part_words(part, units):
    """The key of the words of a part for a number of units: its own .one for one unit, else its own .many, or the kind's unit.one or
    unit.many when the uid is no key segment."""
    keys = _segment(part, ("one", "many"))
    many = units != 1
    return keys[1 if many else 0] if keys else UNIT + (".many" if many else ".one")


def _basket_words(basket, many):
    """The key of the singular or plural words of a basket: its own, or the kind's basket.one or basket.many."""
    keys = _segment(basket, ("one", "many"))
    return keys[1 if many else 0] if keys else BASKET + (".many" if many else ".one")


def _supplier_name(uid):
    """The key of the supplier's name, or the kind's subject.fallback when the uid is no key segment."""
    keys = _segment(uid, ("name",))
    return keys[0] if keys else FALLBACK


def _cents(exact):
    """An exact amount of dollars as whole cents, rounded half up."""
    return int((Fraction(exact) * 100 + HALF).__floor__())


def _dollars(cents):
    """Whole cents as the two-place money string."""
    return "%d.%02d" % divmod(cents, 100)


def _through(as_of, horizon):
    """The last day of the as-of date's month, or the horizon when that is earlier."""
    day = date.fromisoformat(as_of)
    last = (day.replace(day=28) + timedelta(days=4)).replace(day=1) - timedelta(days=1)
    return min(last.isoformat(), horizon)


def _runs(days):
    """The runs of consecutive days (YYYY-MM-DD, ascending) as lists, in order."""
    runs = []
    for day in days:
        if runs and date.fromisoformat(runs[-1][-1]) + timedelta(days=1) == date.fromisoformat(day):
            runs[-1].append(day)
        else:
            runs.append([day])
    return runs


def _baskets(tables, short):
    """{basket: units not built} (exact) of the baskets that the shortfalls of the parts in short ({part: exact units}) fall on, and
    {basket: price} (exact) of those baskets (the module doc's basket rule)."""
    lines = sales.sales_lines(tables)
    revenue = sales.ordered_revenue_by_basket(lines)
    units = {}
    for line in lines:
        units[line["basket"]] = units.get(line["basket"], Fraction(0)) + Fraction(line["quantity"])
    prices = {basket: Fraction(value) / units[basket] for basket, value in revenue.items() if units.get(basket) and value > 0}
    rows = [row for row in need.bill_of_materials(tables) if not row["alternate"] and row["basket"] in prices and Fraction(row["quantity"]) > 0]
    built = {}
    for part, shortfall in short.items():
        held = [row for row in rows if row["part"] == part]
        if not held or shortfall <= 0:
            continue
        chosen = min(held, key=lambda row: (prices[row["basket"]] / Fraction(row["quantity"]), row["basket"]))
        basket = chosen["basket"]
        built[basket] = max(built.get(basket, Fraction(0)), shortfall / Fraction(chosen["quantity"]))
    return built, {basket: prices[basket] for basket in built}


def _peak(each, first, last):
    """The largest unmet need (exact) carried at the end of any day from first through last (YYYY-MM-DD) of a part's days as
    supply.supply gives them, 0 when no day of the window falls in that range."""
    return max((found["short"] for day, found in each["days"].items() if first <= day <= last), default=Fraction(0))


def _after(tables, parts, key):
    """(the money at risk in cents, the whole units left) after the option that orders part[key] units of each part of parts: the
    basket rule over each part's exact horizon shortfall less those units, a remainder below half a unit counting as none."""
    left = {}
    for part in parts:
        rest = part["short"] - part[key]
        left[part["part"]] = rest if rest >= HALF else Fraction(0)
    built, prices = _baskets(tables, left)
    return sum(_cents(built[basket] * prices[basket]) for basket in built), sum(_units(rest) for rest in left.values())


def _recommended(full_cost, risk, offered):
    """The id of the recommended option: full-order when its cost (cents) is less than the money at risk (cents), otherwise
    cautious when it is offered, otherwise order-nothing."""
    if full_cost < risk:
        return FULL
    return CAUTIOUS if offered else NOTHING


def _cover_from(parts, through):
    """The earliest worked-from day of the ordered parts when every one of them is after through, else None."""
    days = [one["workedFrom"] for one in parts if one["ordered"]]
    return min(days) if days and all(day > through for day in days) else None


def _worked(tables, context):
    """What the decision is worked from, or None when there is no candidate: {as_of, horizon, through, found, parts, supplier,
    share, forecast, orders, deadline, baskets, risk, full, cautious, recommended}. found is supply.supply's answer; parts is
    [{part, short (exact units at the horizon), horizon (those units, whole), orderBy, workedFrom, delivery (the day before
    workedFrom), tooSoon, price (exact, None when the part has none), ordered, full (whole units), cautious (whole units),
    full_cost, cautious_cost (cents), runs}] for the short parts, sorted by uid, where ordered is whether the part is ordered (it
    has an order-by date, a price and a full quantity above 0) and full, cautious and the costs are 0 when it is not; runs is
    [{short, day, days, closedBy}] for its too-soon days; supplier is the uid the order goes to and share its on-time record
    {delivered, onTime, share}; baskets is [{basket, built (exact), units (whole), revenue (cents)}] by basket uid; risk is the money
    at risk in cents, full and cautious what each option orders ({cost (cents), units, after (the money at risk in cents once it is
    ordered)}, and for cautious remaining, the whole units left, offered (0 < its units < the full units) and coverFrom (the
    earliest worked-from day of the ordered parts when the option is not offered and each one is after through, else None)) and
    recommended the option id."""
    as_of, horizon = context["asOf"], context["horizon"]
    found = supply.supply(tables, as_of, horizon, stop_buying._minimum(context))
    if not found["short"]:
        return None
    shipments = deliveries.supply_shipments(tables)
    lead = ordering.order_lead_time(shipments, deliveries.placed_dates(tables), deliveries.purchase_order_lines(tables))
    shares = deliveries.on_time_share(shipments, deliveries.suppliers(tables))
    chosen = ordering.supplier_choice(shares)
    if lead is None or chosen is None:
        return None
    through = _through(as_of, horizon)
    prices = stock.unit_prices(tables)
    worked_need = need.need(tables, as_of, horizon)
    parts = []
    for part in sorted(found["short"]):
        each = found["parts"][part]
        answer = ordering.order_by_date(each["shortDays"], as_of, lead)
        runs = []
        for run in _runs(answer["tooSoon"]):
            after = (date.fromisoformat(run[-1]) + timedelta(days=1)).isoformat()
            closed = after if after in each["days"] and each["days"][after]["short"] == 0 else None
            runs.append({"short": _units(max(each["days"][day]["short"] for day in run)), "day": run[0], "days": len(run), "closedBy": closed})
        price = prices.get(part)
        delivery = None if answer["workedFrom"] is None else (date.fromisoformat(answer["workedFrom"]) - timedelta(days=1)).isoformat()
        full = _units(_peak(each, delivery, horizon)) if delivery is not None and price is not None else 0
        cautious = _units(_peak(each, delivery, through)) if full > 0 else 0
        parts.append(
            {
                "part": part,
                "short": each["short"],
                "horizon": _units(each["short"]),
                "orderBy": answer["orderBy"],
                "workedFrom": answer["workedFrom"],
                "delivery": delivery,
                "tooSoon": answer["tooSoon"],
                "price": price,
                "ordered": full > 0,
                "full": full,
                "cautious": cautious,
                "full_cost": _cents(full * price) if full else 0,
                "cautious_cost": _cents(cautious * price) if cautious else 0,
                "runs": runs,
            }
        )
    ordered = [one for one in parts if one["ordered"]]
    if not ordered:
        return None
    built, basket_prices = _baskets(tables, {one["part"]: one["short"] for one in ordered})
    baskets = [
        {"basket": basket, "built": built[basket], "units": _units(built[basket]), "revenue": _cents(built[basket] * basket_prices[basket])}
        for basket in sorted(built)
    ]
    risk = sum(one["revenue"] for one in baskets)
    after_full, _ = _after(tables, ordered, "full")
    after_cautious, remaining = _after(tables, ordered, "cautious")
    full = {"cost": sum(one["full_cost"] for one in parts), "units": sum(one["full"] for one in parts), "after": after_full}
    cautious = {
        "cost": sum(one["cautious_cost"] for one in parts),
        "units": sum(one["cautious"] for one in parts),
        "after": after_cautious,
        "remaining": remaining,
    }
    cautious["offered"] = 0 < cautious["units"] < full["units"]
    cautious["coverFrom"] = None if cautious["offered"] else _cover_from(parts, through)
    return {
        "as_of": as_of,
        "horizon": horizon,
        "through": through,
        "found": found,
        "parts": parts,
        "supplier": chosen,
        "share": shares[chosen],
        "forecast": _units(_total(worked_need["forecast"])),
        "orders": _units(_total(worked_need["orders"])),
        "deadline": min(one["orderBy"] for one in ordered),
        "baskets": baskets,
        "risk": risk,
        "full": full,
        "cautious": cautious,
        "recommended": _recommended(full["cost"], risk, cautious["offered"]),
    }


def _facts(one):
    """The facts of the module doc, in order."""
    facts = []
    for part in one["parts"]:
        if not part["ordered"]:
            continue
        facts.append(
            {
                "key": KIND + ".fact.part",
                "params": {
                    "parts": items.keyed(_part_words(part["part"], part["horizon"])),
                    "short": items.number(part["horizon"]),
                    "cautious": items.number(part["cautious"]),
                    "through": items.date(one["through"]),
                    "horizon": items.date(one["horizon"]),
                    "orderBy": items.date(part["orderBy"]),
                    "workedFrom": items.date(part["workedFrom"]),
                },
            }
        )
    for part in one["parts"]:
        for run in part["runs"]:
            params = {
                "parts": items.keyed(_part_words(part["part"], run["short"])),
                "short": items.number(run["short"]),
                "day": items.date(run["day"]),
                "days": items.count(run["days"], DAY),
            }
            if run["closedBy"] is not None:
                params["closedBy"] = items.date(run["closedBy"])
            note = KIND + (".note.cannot-order" if run["closedBy"] is not None else ".note.cannot-order-open")
            facts.append({"key": KIND + ".fact.too-soon", "params": params, "notes": [note]})
    for part in one["parts"]:
        if part["price"] is None and part["orderBy"] is not None:
            facts.append({"key": KIND + ".fact.no-price", "params": {"parts": items.keyed(_part_words(part["part"], 0))}})
    facts.append(
        {
            "key": KIND + ".fact.need",
            "params": {
                "forecast": items.count(one["forecast"], BASKET),
                "orders": items.count(one["orders"], BASKET),
                "horizon": items.date(one["horizon"]),
            },
            "notes": [KIND + ".note.forecast"],
        }
    )
    share = one["share"]
    facts.append(
        {
            "key": KIND + ".fact.supplier",
            "params": {
                "supplier": items.keyed(_supplier_name(one["supplier"])),
                "onTime": items.number(share["onTime"]),
                "delivered": items.count(share["delivered"], DELIVERY),
            },
            "counts": {"count": share["onTime"], "total": share["delivered"]},
            "notes": [KIND + ".note.same-price"],
        }
    )
    return facts


def _rows(one, tables):
    """The rows behind the main number: the total row, then one row for each basket not built, by basket uid."""
    names = stop_buying._names(tables, PRODUCT)
    rows = [
        {
            "kind": "total",
            "cells": [items.text(""), items.count(sum(each["units"] for each in one["baskets"]), BASKET), items.money(_dollars(one["risk"]))],
        }
    ]
    for each in one["baskets"]:
        rows.append(
            {
                "kind": "row",
                "cells": [
                    items.text(names.get(each["basket"], each["basket"])),
                    items.count(each["units"], BASKET),
                    items.money(_dollars(each["revenue"])),
                ],
            }
        )
    return {"columns": [KIND + ".col.basket", KIND + ".col.not-built", KIND + ".col.revenue"], "main": 2, "rows": rows}


def _heading(part, name):
    """The week table's heading of a part: {key, fallback} (the part's own key, then the kind's col.*), or the fallback key alone
    when the part uid is no key segment."""
    fallback = "%s.col.%s" % (KIND, name)
    keys = _segment(part, (name,))
    return {"key": keys[0], "fallback": fallback} if keys else fallback


def _cumulative(values):
    """The whole units of each running total less those of the one before: values are exact amounts, in order."""
    cells, total, before = [], Fraction(0), 0
    for value in values:
        total += value
        cells.append(_units(total) - before)
        before += cells[-1]
    return cells


def _weeks(one):
    """The weeks block: three columns for each short part, one row for each week of the window."""
    groups = need.weeks(one["found"]["days"])
    columns, series = [], []
    for part in one["parts"]:
        days = one["found"]["parts"][part["part"]]["days"]
        columns.extend(_heading(part["part"], name) for name in COLUMNS)
        series.append(_cumulative(sum((Fraction(days[day]["need"]) for day in group), Fraction(0)) for group in groups))
        series.append(_cumulative(sum((Fraction(days[day]["delivered"]) for day in group), Fraction(0)) for group in groups))
        series.append([_units(Fraction(days[group[-1]]["short"])) for group in groups])
    weeks = [{"week": group[0], "cells": [items.number(each[place]) for each in series]} for place, group in enumerate(groups)]
    return {"columns": columns, "weeks": weeks}


def _effect(one, ordered):
    """The one effect line of an ordering option: the forecast revenue not built, before and after the option."""
    return [{"key": KIND + ".effect.not-built", "before": items.money(_dollars(one["risk"])), "after": items.money(_dollars(ordered["after"]))}]


def _options(one):
    full = one["recommended"] == FULL
    risk = _dollars(one["risk"])
    built = sum(each["units"] for each in one["baskets"])
    single = one["baskets"][0]["basket"] if len(one["baskets"]) == 1 else None
    words = _basket_words(single, built != 1) if single is not None else BASKET + (".many" if built != 1 else ".one")
    offered = one["cautious"]["offered"]
    options = [
        {
            "id": FULL,
            "productNumber": 1,
            "labels": ["recommended"] if full else [],
            "params": {"cost": items.money(_dollars(one["full"]["cost"])), "units": items.count(one["full"]["units"], UNIT)},
            "amount": _dollars(one["full"]["cost"]),
            "effect": _effect(one, one["full"]),
        }
    ]
    if offered:
        options.append(
            {
                "id": CAUTIOUS,
                "productNumber": 2,
                "labels": ["cautious"] if full else ["recommended", "cautious"],
                "params": {
                    "cost": items.money(_dollars(one["cautious"]["cost"])),
                    "units": items.count(one["cautious"]["units"], UNIT),
                    "through": items.date(one["through"]),
                    "remaining": items.count(one["cautious"]["remaining"], UNIT),
                },
                "amount": _dollars(one["cautious"]["cost"]),
                "effect": _effect(one, one["cautious"]),
            }
        )
    nothing = {
        "id": NOTHING,
        "productNumber": 3,
        "labels": [] if offered else ["cautious"],
        "params": {"notBuilt": items.number(built), "baskets": items.keyed(words), "lost": items.money(risk)},
        "amount": None,
        "effect": [],
    }
    if one["recommended"] == NOTHING:
        nothing["labels"].insert(0, "recommended")
    nothing["labels"].append("leave-as-is")
    if one["cautious"]["coverFrom"] is not None:
        nothing["params"]["through"] = items.date(one["through"])
        nothing["params"]["coverFrom"] = items.date(one["cautious"]["coverFrom"])
        nothing["notes"] = [KIND + ".note.no-cautious"]
    options.append(nothing)
    return options


def _candidate(one, tables):
    return {
        "subject": SUBJECT,
        "params": {"atRisk": items.money(_dollars(one["risk"])), "fullCost": items.money(_dollars(one["full"]["cost"]))},
        "facts": _facts(one),
        "rows": _rows(one, tables),
        "weeks": _weeks(one),
        "deadline": one["deadline"],
        "moneyAtRisk": _dollars(one["risk"]),
        "options": _options(one),
    }


def detect(tables, context, readings):
    """One candidate, order-short-parts__all, or [] (see the module doc)."""
    one = _worked(tables, context)
    return [] if one is None else [_candidate(one, tables)]


def _created(uid, part, supplier, as_of, units):
    """The two rows that order the units of a part: the purchase order and its line, with the part's value, or ValueError naming
    the part when the units do not cost a whole number of cents."""
    exact = Fraction(units) * part["price"] * 100
    if exact.denominator != 1:
        raise ValueError("%d units of the part %s at its price do not cost a whole number of cents" % (units, part["part"]))
    value = _dollars(int(exact))
    order = {
        "supplierId": supplier,
        "orderStatus": ORDER_STATUS,
        "orderPlacedDate": as_of + MIDNIGHT,
        "requestedDeliveryDate": part["delivery"] + MIDNIGHT,
        "orderValue": value,
    }
    line = {"purchaseOrderId": uid, "lineNumber": LINE_NUMBER, "productId": part["part"], "quantity": units, "value": value, "status": LINE_STATUS}
    return order, line


def plan(tables, context, candidate, option):
    """The change plan of an option (see the module doc): {"operations": [...], "logRecord": None}. An unknown option, a decision
    that is no longer raised, the cautious option when it is not offered and a value that is not a whole number of cents raise
    ValueError."""
    if option == NOTHING:
        return {"operations": [], "logRecord": None}
    if option not in (FULL, CAUTIOUS):
        raise ValueError("%r is not an option of the order short parts decision" % (option,))
    one = _worked(tables, context)
    if one is None:
        raise ValueError("the decision %s is no longer raised" % candidate["uid"])
    if option == CAUTIOUS and not one["cautious"]["offered"]:
        raise ValueError("the option %s is not offered as of %s" % (option, one["as_of"]))
    key = "full" if option == FULL else "cautious"
    operations = []
    for part in one["parts"]:
        units = part[key]
        if not part["ordered"] or units <= 0:
            continue
        order_uid = items.created_uid(candidate["uid"], len(operations) + 1)
        order, line = _created(order_uid, part, one["supplier"], one["as_of"], units)
        operations.append({"op": "create", "object": ORDER_OBJECT, "uid": order_uid, "values": order})
        operations.append({"op": "create", "object": LINE_OBJECT, "uid": items.created_uid(candidate["uid"], len(operations) + 1), "values": line})
    return {"operations": operations, "logRecord": None}


def _name(*names):
    """The figure name <kind>.<names joined by dots>, or None when it is no figure name."""
    figure = ".".join((KIND, *names))
    return figure if FIGURE_NAME.fullmatch(figure) is not None else None


def figures(tables, context):
    """The figures of the module doc, or {} when there is no candidate."""
    one = _worked(tables, context)
    if one is None:
        return {}
    found = {}

    def put(name, value):
        if name is not None:
            found[name] = value

    put(_name("deadline"), one["deadline"])
    put(_name("money-at-risk"), _dollars(one["risk"]))
    put(_name("recommended"), {FULL: 1, CAUTIOUS: 2, NOTHING: 3}[one["recommended"]])
    put(_name("full", "cost"), _dollars(one["full"]["cost"]))
    put(_name("full", "units"), one["full"]["units"])
    offered = one["cautious"]["offered"]
    if offered:
        put(_name("cautious", "cost"), _dollars(one["cautious"]["cost"]))
        put(_name("cautious", "units"), one["cautious"]["units"])
        put(_name("cautious", "through"), one["through"])
    put(_name("not-built"), sum(each["units"] for each in one["baskets"]))
    put(_name("full", "at-risk-after"), _dollars(one["full"]["after"]))
    if offered:
        put(_name("cautious", "at-risk-after"), _dollars(one["cautious"]["after"]))
        put(_name("cautious", "remaining"), one["cautious"]["remaining"])
    for part in one["parts"]:
        segment = part["part"].lower()
        if part["ordered"]:
            put(_name(segment, "full"), part["full"])
            put(_name(segment, "full-cost"), _dollars(part["full_cost"]))
            if offered:
                put(_name(segment, "cautious"), part["cautious"])
                put(_name(segment, "cautious-cost"), _dollars(part["cautious_cost"]))
            put(_name(segment, "delivery"), part["delivery"])
        if part["runs"]:
            run = part["runs"][0]
            put(_name(segment, "too-soon", "short"), run["short"])
            put(_name(segment, "too-soon", "days"), run["days"])
            if run["closedBy"] is not None:
                put(_name(segment, "too-soon", "closed-by"), run["closedBy"])
    for each in one["baskets"]:
        segment = each["basket"].lower()
        put(_name(segment, "not-built"), each["units"])
        put(_name(segment, "revenue"), _dollars(each["revenue"]))
    return found
