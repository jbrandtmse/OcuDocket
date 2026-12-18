"""Step 3's ordering quantities: the order lead time, the supplier an order goes to and the order-by date of a short part.

The module is pure: it reads no clock, file, network or environment value, and the as-of date and the lead time are arguments.
Dates are YYYY-MM-DD text and every result is plain data (numbers, dates, ids and dict keys), never prose.

The order lead time is the number of days within which 9 in 10 past orders were delivered. An order is counted once for each
delivered supplier shipment that ships one of its lines, from the day the order was placed (deliveries.placed_dates) to the
shipment's delivery date; the answer is the smallest whole number of days that at least 9 in 10 of them took at most.

The supplier choice is the supplier with the highest on-time share (deliveries.on_time_share), the one with more delivered
shipments when two share the highest share, and the smaller uid when those are equal too.

The order-by date of a short part is worked from the first short day that an order placed on the as-of date can still prevent:
the first short day on or after the as-of date plus the lead time. It is that short day less the lead time. A short day before
the as-of date plus the lead time is too soon for any order to prevent.
"""
from datetime import date, timedelta

from ocudocket.engine import stock

SHARE_TENTHS = 9


def _day(text):
    return date.fromisoformat(text)


def order_lead_time(shipments, orders_placed, order_lines):
    """The order lead time in whole days, or None when no shipment was delivered (or none ships an order line). shipments are
    deliveries.supply_shipments, orders_placed is deliveries.placed_dates and order_lines are deliveries.purchase_order_lines. For
    each delivered shipment and each purchase order its lines ship, the days are the delivery date less the order's placed date;
    the answer is the smallest whole number N such that at least 9 in 10 of those days are N or fewer. A delivered shipment whose
    line ships an order line that is not in order_lines, or whose order has no placed date, raises ValueError naming the
    shipment."""
    order_of = {line["uid"]: line["order"] for line in order_lines}
    days = []
    for shipment in shipments:
        if shipment["delivered"] is None:
            continue
        shipped = []
        for line in shipment["lines"]:
            order = order_of.get(line["orderLine"])
            if order is None:
                raise ValueError("the delivered shipment %s ships the order line %s, which is not a purchase order line" % (shipment["uid"], line["orderLine"]))
            if order not in shipped:
                shipped.append(order)
        for order in shipped:
            placed = orders_placed.get(order)
            if placed is None:
                raise ValueError("the delivered shipment %s ships the purchase order %s, which has no placed date" % (shipment["uid"], order))
            days.append((_day(shipment["delivered"]) - _day(placed)).days)
    if not days:
        return None
    days.sort()
    needed = (len(days) * SHARE_TENTHS + 9) // 10
    return days[needed - 1]


def supplier_choice(shares):
    """The uid of the supplier an order goes to, or None when no supplier has a share. shares is {supplier: {delivered, onTime,
    share}} as deliveries.on_time_share gives it; a supplier whose share is None (nothing delivered) is skipped. The highest share
    wins, then the larger delivered count, then the smaller uid."""
    ranked = [(-found["share"], -found["delivered"], uid) for uid, found in shares.items() if found["share"] is not None]
    return min(ranked)[2] if ranked else None


def order_by_date(short_days, as_of, lead_days):
    """{orderBy, workedFrom, tooSoon} for a part with the given short days (YYYY-MM-DD, ascending, as supply.supply gives them) as of as_of
    with lead_days of order lead time: workedFrom is the first short day on or after as_of plus lead_days, orderBy is workedFrom
    less lead_days (so as_of when the first short day is as_of plus lead_days) and tooSoon lists, in the order given, the short
    days before as_of plus lead_days. orderBy and workedFrom are None when no short day qualifies. lead_days that is not a whole
    number of 0 or more raises ValueError."""
    stock._whole_days(lead_days, "the lead days")
    earliest = _day(as_of) + timedelta(days=lead_days)
    too_soon = [day for day in short_days if _day(day) < earliest]
    worked_from = next((day for day in short_days if _day(day) >= earliest), None)
    order_by = None if worked_from is None else (_day(worked_from) - timedelta(days=lead_days)).isoformat()
    return {"orderBy": order_by, "workedFrom": worked_from, "tooSoon": too_soon}
