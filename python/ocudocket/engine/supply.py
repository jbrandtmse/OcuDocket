"""Step 2a's supply against need: each part's supply compared with its need day by day from the as-of date through the horizon, the
short days, the short and covered parts, the stock that expires unused at a minimum days, the savings of a lower minimum days and the
shelf life that is left for stores.

The module is pure: it reads no clock, file, network or environment value; the as-of date, the horizon and the minimum days are
arguments. Dates are YYYY-MM-DD text, units are exact (fractions.Fraction), money is Decimal and every result is plain data
(numbers, dates, ids and dict keys), never prose. Rounding belongs to the caller that names a figure (figures_2a).

The rules (PRD section 4.4 and addendum section 1):
  - A shipment on the way (no delivery date) and a quantity on order (deliveries.on_order) count on their requested delivery date,
    or on the as-of date when that date is before it or none is recorded, and not at all after the horizon.
  - Received goods carry no expiry and last through the horizon. A lot is stock when its quantity is above 0 and it is not expired on
    the as-of date; a lot expiring on the as-of date is stock that cannot ship at any minimum days.
  - Each day, in order: the day's deliveries are added to the received goods, the lots that can no longer ship (not stock.can_ship
    on that day at the minimum days) are dropped, then the day's need plus the unmet need carried in is taken from the lots,
    first-expiring-first (stock._order), and then from the received goods. The as-of day's need is packed on the as-of date.
  - A day that ends with need unmet is a short day, and the unmet need carries forward. The units of the lots dropped with units
    left expire unused.
  - A part is short when it has a short day. A part is covered when it has no short day with the quantity on order left out.
  - A saving at a minimum days is the stock that expires unused at the current minimum days less at that one. The shelf life left
    for stores is the minimum days less the longest warehouse-to-store delivery on record, or None with no delivery on record, and
    0 (none) when that is not above 0.
Need comes only from need.need, lots, prices, the can-ship rule and the expiry order only from stock, shipments and what is on
order only from deliveries.

Shapes: a day map {day: Fraction} holds every day from the as-of date through the horizon; a part list is sorted by uid.
"""
from fractions import Fraction

from ocudocket.engine import deliveries, need, stock


def _arrival_day(requested, as_of, horizon):
    """The day a delivery requested on requested counts on: that day, or as_of when it is before it or none is recorded; None when
    that day is after the horizon."""
    day = as_of if requested is None or requested < as_of else requested
    return None if day > horizon else day


def arrivals(shipments, on_order, as_of, horizon):
    """{part: day map}: the units that arrive on each day of the window, from the shipments on the way (shipments as
    deliveries.supply_shipments gives them; one with a delivery date is not on the way) and the lines on order (on_order as
    deliveries.on_order gives them), each on its requested delivery date (see the module doc). A part with a delivery has a day
    map of every day of the window; a delivery after the horizon is left out."""
    window = need.days(as_of, horizon)
    found = {}

    def add(part, requested, units):
        day = _arrival_day(requested, as_of, horizon)
        if day is not None:
            found.setdefault(part, {each: Fraction(0) for each in window})[day] += Fraction(units)

    for shipment in deliveries.on_the_way(shipments):
        for line in shipment["lines"]:
            add(line["part"], shipment["requested"], line["units"])
    for line in on_order:
        add(line["part"], line["requested"], line["units"])
    return found


def _total(spread):
    return sum(spread.values(), Fraction(0)) if spread else Fraction(0)


def _simulate_part(part_lots, need_days, arriving, window, minimum_days):
    """One part's days, short days, the unmet need at the horizon and the units of its lots that expire unused."""
    remaining = [[lot, Fraction(lot["units"])] for lot in sorted(part_lots, key=stock._order)]
    received = Fraction(0)
    carried = Fraction(0)
    expires = Fraction(0)
    days = {}
    for day in window:
        delivered = arriving.get(day, Fraction(0))
        received += delivered
        kept = []
        for entry in remaining:
            if stock.can_ship(entry[0]["expiry"], day, minimum_days):
                kept.append(entry)
            else:
                expires += entry[1]
        remaining = kept
        wanted = need_days.get(day, Fraction(0))
        owed = wanted + carried
        for entry in remaining:
            taken = min(entry[1], owed)
            entry[1] -= taken
            owed -= taken
        taken = min(received, owed)
        received -= taken
        owed -= taken
        carried = owed
        days[day] = {
            "need": wanted,
            "delivered": delivered,
            "stock": sum((entry[1] for entry in remaining), Fraction(0)) + received,
            "short": carried,
        }
    return days, carried, expires


def simulate(lots, need_parts, arriving, as_of, horizon, minimum_days):
    """{part: {days, shortDays, short, expiresUnused}} for every part of need_parts (need.need's parts), arriving (arrivals) and the
    lots (stock.inventory_lots), sorted by uid: days is {day: {need, delivered, stock, short}} for every day of the window (stock
    is what is left after the day's packing, short the unmet need at the end of the day), shortDays the days with need unmet, short
    the unmet need at the horizon and expiresUnused the units of lots dropped with units left. A part with a lot or a delivery
    and no need has need 0. A minimum days that is not a whole number of 0 or more raises ValueError."""
    stock.cutoff(as_of, minimum_days)
    window = need.days(as_of, horizon)
    by_part = {}
    for lot in lots:
        if lot["units"] > 0 and not stock._expired(lot["expiry"], as_of):
            by_part.setdefault(lot["part"], []).append(lot)
    found = {}
    for part in sorted(set(need_parts) | set(arriving) | set(by_part)):
        days, short, expires = _simulate_part(by_part.get(part, []), need_parts.get(part, {}), arriving.get(part, {}), window, minimum_days)
        found[part] = {"days": days, "shortDays": [day for day in window if days[day]["short"] > 0], "short": short, "expiresUnused": expires}
    return found


def _on_order_in_window(on_order, as_of, horizon):
    return [line for line in on_order if _arrival_day(line["requested"], as_of, horizon) is not None]


def supply(tables, as_of, horizon, minimum_days=None):
    """The supply of the tables compared with need from as_of through horizon at minimum_days (the default when none is given):
    {days, parts, short, covered, coveredOnOrder, expiresUnused}. days is the list of days; parts is {part: {stock, onTheWay,
    onOrder, days, shortDays, short, expiresUnused}} sorted by uid, with stock the units of the lots that can ship on the as-of
    date, onTheWay and onOrder the units counted in the window and the rest as simulate gives it; short and covered are the part
    uids, sorted; coveredOnOrder is {lines, units, value} of the lines on order for the covered parts that count in the window and
    expiresUnused is {units, value} over every part, valued at the part's one price (stock.value_of). A horizon before the as-of
    date or a bad minimum days raises ValueError. The tables are read once."""
    minimum = stock._minimum(minimum_days)
    worked_need = need.need(tables, as_of, horizon)
    lots = stock.inventory_lots(tables)
    prices = stock.unit_prices(tables)
    shipments = deliveries.supply_shipments(tables)
    on_order = _on_order_in_window(
        deliveries.on_order(deliveries.purchase_orders(tables), deliveries.purchase_order_lines(tables), shipments), as_of, horizon
    )
    on_the_way = arrivals(shipments, [], as_of, horizon)
    ordered = arrivals([], on_order, as_of, horizon)
    with_order = simulate(lots, worked_need["parts"], arrivals(shipments, on_order, as_of, horizon), as_of, horizon, minimum)
    without_order = simulate(lots, worked_need["parts"], on_the_way, as_of, horizon, minimum)
    parts = {}
    for part, simulated in with_order.items():
        parts[part] = {
            "stock": Fraction(stock.shippable_stock([lot for lot in lots if lot["part"] == part], prices, as_of, minimum)["units"]),
            "onTheWay": _total(on_the_way.get(part)),
            "onOrder": _total(ordered.get(part)),
            **simulated,
        }
    covered = [part for part in parts if part not in without_order or not without_order[part]["shortDays"]]
    ordered_lines = [line for line in on_order if line["part"] in covered]
    units = sum((Fraction(line["units"]) for line in ordered_lines), Fraction(0))
    return {
        "days": need.days(as_of, horizon),
        "parts": parts,
        "short": [part for part, simulated in parts.items() if simulated["shortDays"]],
        "covered": covered,
        "coveredOnOrder": {
            "lines": len(ordered_lines),
            "units": units,
            "value": stock.value_of([(line["part"], line["units"]) for line in ordered_lines], prices),
        },
        "expiresUnused": {
            "units": sum((simulated["expiresUnused"] for simulated in parts.values()), Fraction(0)),
            "value": stock.value_of([(part, simulated["expiresUnused"]) for part, simulated in parts.items() if simulated["expiresUnused"] > 0], prices),
        },
    }


def savings(expiring, current):
    """{minimum: {units, value}} for every minimum days of expiring ({minimum: {units, value}}, what expires unused at each) other
    than current: the units and value that expire unused at current less those at that minimum days, in the order of expiring. A
    current that expiring does not hold raises ValueError."""
    if current not in expiring:
        raise ValueError("the current minimum days %r is not among the minimum days worked: %s" % (current, sorted(expiring)))
    now = expiring[current]
    return {
        minimum: {"units": now["units"] - found["units"], "value": now["value"] - found["value"]}
        for minimum, found in expiring.items()
        if minimum != current
    }


def shelf_life_left(minimum_days, longest_days):
    """The days of shelf life left for stores: minimum_days less longest_days (the longest warehouse-to-store delivery on record), 0
    when that is not above 0, and None when no delivery is on record (longest_days is None). A minimum days that is not a whole
    number of 0 or more raises ValueError."""
    stock._whole_days(minimum_days, "the minimum days")
    if longest_days is None:
        return None
    return max(minimum_days - longest_days, 0)
