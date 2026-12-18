"""Step 1's stock: what is on hand, what is expired, what expires soon, what can ship, and the next lot to expire.

The module is pure: it reads no clock, file, network or environment value, and the as-of date is always an argument. Units and
money are Decimal, except a unit price, which is an exact Fraction so that a value is divided once, at its end (value_of); dates
are YYYY-MM-DD text, and every result is plain data (numbers, dates, ids and dict keys), never prose.
A lot of quantity 0 is never stock. A lot expiring on the as-of date is not expired. A lot can ship on a day only if its expiry
date is later than the cutoff, the day plus the minimum days; the shippable stock and the next-expiring lot both ask can_ship, and
the next-expiring answer states the cutoff and lists every lot of the part it skipped, with its reason.
"""
from datetime import date, timedelta
from decimal import ROUND_HALF_UP, Decimal
from fractions import Fraction

DEFAULT_MINIMUM_DAYS = 21

INVENTORY = "SC_Data.ProductInventory"
ORDER_LINES = "SC_Data.PurchaseOrderLine"

_PERCENT_PLACE = Decimal("0.1")


def _whole_days(value, name):
    if isinstance(value, bool) or not isinstance(value, int) or value < 0:
        raise ValueError("%s must be a whole number of days, 0 or more (got %r)" % (name, value))
    return value


def _minimum(minimum_days):
    """The minimum days to use: the default when none is given, else the given whole number of days."""
    if minimum_days is None:
        return DEFAULT_MINIMUM_DAYS
    return _whole_days(minimum_days, "the minimum days")


def _day(text):
    return date.fromisoformat(text)


def _lot(row):
    """One inventory row as {uid, part, units, expiry, expiryText}; a row with no expiry or a quantity that is not a number
    raises ValueError naming the lot."""
    uid = row["id"]
    text = (row["ExpirationDate"] or "").strip()
    if not text:
        raise ValueError("the lot %s has no expiry date" % uid)
    try:
        units = Decimal(row["Quantity"])
        expiry = _day(text[:10]).isoformat()
    except (ArithmeticError, TypeError, ValueError):
        raise ValueError("the lot %s has a quantity or an expiry date that is not valid" % uid) from None
    if not units.is_finite():
        raise ValueError("the lot %s has a quantity that is not a number" % uid)
    return {"uid": uid, "part": row["ProductId"], "units": units, "expiry": expiry, "expiryText": text}


def inventory_lots(tables):
    """The lots of the inventory table, {table: [row dict]}, as [{uid, part, units, expiry, expiryText}] in table order: units is a
    Decimal, expiry is the date part of the expiry as YYYY-MM-DD and expiryText is the whole expiry as the table holds it (it only
    orders lots that expire on one day). This is the one place that knows the inventory table's columns. A lot with no expiry or a
    quantity that is not a number raises ValueError naming the lot."""
    return [_lot(row) for row in tables[INVENTORY]]


def _decimal(exact):
    """An exact Fraction as a Decimal: one division."""
    return Decimal(exact.numerator) / Decimal(exact.denominator)


class _NegativePrice(ValueError):
    """An order line of quantity above 0 whose value is below 0."""


def _line_price(row):
    """The exact unit price of one order line (its value over its quantity, a Fraction), or None for a line whose quantity is a
    finite number of 0 or less, which is not a price. Any other line whose quantity or value is missing, empty or not a finite
    number, or whose value is below 0, raises ValueError naming the line's ID. This is the one reading of an order line's price."""
    try:
        quantity = Decimal(row["Quantity"])
        if quantity.is_finite() and quantity <= 0:
            return None
        value = Decimal(row["Value"])
    except (ArithmeticError, KeyError, TypeError, ValueError):
        raise ValueError("the order line %s has a quantity or a value that is not valid" % row["ID"]) from None
    if not (quantity.is_finite() and value.is_finite()):
        raise ValueError("the order line %s has a quantity or a value that is not a number" % row["ID"])
    if value < 0:
        raise _NegativePrice("the order line %s has a negative value %s for a quantity of %s" % (row["ID"], value, quantity))
    return Fraction(value) / Fraction(quantity)


def unit_prices(tables):
    """{part: price}: each part's one price, the value over the quantity of its purchase order lines of quantity above 0. A price
    is kept exact (a Fraction), so that a value of units times prices is divided once, in value_of, and never before. A line
    whose quantity is a finite number of 0 or less is skipped before its value is read; any other line whose quantity or value is
    missing, empty or not a finite number, or whose value is below 0 (a negative price), raises ValueError naming the line's ID. A
    part with two prices, or a part of a lot of quantity above 0 with no price, raises ValueError naming the part."""
    prices = {}
    for row in tables[ORDER_LINES]:
        price = _line_price(row)
        if price is None:
            continue
        part = row["ProductId"]
        if part in prices and prices[part] != price:
            raise ValueError("the part %s has two prices, %s and %s" % (part, _decimal(prices[part]), _decimal(price)))
        prices[part] = price
    for lot in inventory_lots(tables):
        if lot["units"] > 0 and lot["part"] not in prices:
            raise ValueError("the part %s has a lot on hand and no price" % lot["part"])
    return prices


def unpriced_parts(tables):
    """The parts that break the one-price rule of unit_prices, as [{"part", "reason"}] sorted by part, each part once, under the
    first reason that holds: "unreadable-line" (an order line whose quantity or value is missing, empty or not a finite number),
    "negative-price" (a line of quantity above 0 and a value below 0), "two-prices" (two readable lines of quantity above 0 at
    different exact prices) and "no-price" (a readable lot of quantity above 0 and no such line). A lot the engine cannot read is
    not judged here: a part whose only unreadable row is a lot is not named, so that refusal stays, and a line with no part cannot
    be named. A missing inventory or order line table counts as no rows."""
    prices = {}
    two = set()
    unreadable = set()
    negative = set()
    for row in tables.get(ORDER_LINES, []):
        try:
            price = _line_price(row)
        except _NegativePrice:
            negative.add(row.get("ProductId"))
            continue
        except ValueError:
            unreadable.add(row.get("ProductId"))
            continue
        if price is None:
            continue
        part = row["ProductId"]
        if part in prices and prices[part] != price:
            two.add(part)
        prices.setdefault(part, price)
    none = set()
    unread_lot = set()
    for row in tables.get(INVENTORY, []):
        try:
            lot = _lot(row)
        except ValueError:
            unread_lot.add(row.get("ProductId"))
            continue
        if lot["units"] > 0 and lot["part"] not in prices:
            none.add(lot["part"])
    unreadable.discard(None)
    unreadable.discard("")
    negative -= unreadable | {None, ""}
    left = unread_lot - unreadable - negative
    two -= unreadable | negative | left
    none -= unreadable | negative | two | left
    named = (
        [{"part": part, "reason": "unreadable-line"} for part in unreadable]
        + [{"part": part, "reason": "negative-price"} for part in negative]
        + [{"part": part, "reason": "two-prices"} for part in two]
        + [{"part": part, "reason": "no-price"} for part in none]
    )
    return sorted(named, key=lambda item: item["part"])


def value_of(lines, prices):
    """The Decimal value of lines, [(part, units)]: the sum of units times the part's exact price (prices as unit_prices gives
    them, or Decimals), divided once at the end. A part with no price raises ValueError naming the part."""
    total = Fraction(0)
    for part, units in lines:
        if part not in prices:
            raise ValueError("the part %s has no price" % part)
        total += Fraction(units) * Fraction(prices[part])
    return _decimal(total)


def cutoff(day, minimum_days):
    """The cutoff of day at minimum_days, as YYYY-MM-DD: day plus the whole minimum days. A lot ships only if it expires after it.
    A minimum days that is not a whole number of 0 or more, or that takes the cutoff past the last date, raises ValueError."""
    days = _whole_days(minimum_days, "the minimum days")
    try:
        return (_day(day) + timedelta(days=days)).isoformat()
    except OverflowError:
        raise ValueError("the minimum days %d takes the cutoff of %s past the last date" % (days, day)) from None


def can_ship(expiry, day, minimum_days):
    """Whether a lot that expires on expiry can ship on day: only if its expiry date is later than the cutoff of day."""
    return _day(expiry) > _day(cutoff(day, minimum_days))


def _expired(expiry, day):
    """Whether a lot that expires on expiry is expired on day: only if its expiry date is before day. Expired stock, the expiring
    stock and the next-expiring lot's skipped counts all ask this."""
    return _day(expiry) < _day(day)


def _stock(lots):
    """The lots that are stock: those of quantity above 0."""
    return [lot for lot in lots if lot["units"] > 0]


def _total(lots, prices):
    value = value_of([(lot["part"], lot["units"]) for lot in lots], prices)
    return {"lots": len(lots), "units": sum((lot["units"] for lot in lots), Decimal(0)), "value": value}


def stock_on_hand(lots, prices):
    """{lots, units, value} of every lot of quantity above 0."""
    return _total(_stock(lots), prices)


def expired_stock(lots, prices, as_of):
    """{lots, units, value} of the stock whose expiry date is before as_of."""
    return _total([lot for lot in _stock(lots) if _expired(lot["expiry"], as_of)], prices)


def expiring_within(lots, prices, as_of, days):
    """{lots, units, value} of the stock that is not expired and expires on or before as_of plus days."""
    last = _day(as_of) + timedelta(days=_whole_days(days, "the days"))
    return _total([lot for lot in _stock(lots) if not _expired(lot["expiry"], as_of) and _day(lot["expiry"]) <= last], prices)


def shippable_stock(lots, prices, as_of, minimum_days=None):
    """{lots, units, value} of the stock that can_ship on as_of at minimum_days (the default when none is given)."""
    minimum = _minimum(minimum_days)
    return _total([lot for lot in _stock(lots) if can_ship(lot["expiry"], as_of, minimum)], prices)


def share(part, whole):
    """The percent that part is of whole, to one place, half up, as a Decimal; None when whole is 0."""
    if whole == 0:
        return None
    return (Decimal(part) * 100 / Decimal(whole)).quantize(_PERCENT_PLACE, rounding=ROUND_HALF_UP)


def _order(lot):
    """The order of lots that expire: by expiry date, then by the whole expiry text, then by uid."""
    return (lot["expiry"], lot.get("expiryText", lot["expiry"]), lot["uid"])


def next_expiring_lot(lots, part, as_of, minimum_days=None):
    """The part's earliest-expiring lot of quantity above 0 that can ship on as_of at minimum_days (the default when none is
    given), as {lot, asOf, minimumDays, cutoff, skipped, skippedLots}. lot is {uid, part, units, expiry} or None when no lot
    qualifies; cutoff is as_of plus minimum_days, and a lot ships only if it expires after it. skipped counts the part's lots left
    out: expired (expiry before as_of), tooSoon (not expired, and not shippable at minimum_days) and empty (quantity 0, whatever its
    expiry). skippedLots lists those lots as {uid, units, expiry, reason}, reason being the skipped key the lot is counted under,
    in expiry order; a lot that qualifies but is not the earliest is not listed. Lots that expire on one date are ordered by their
    whole expiry text, then by uid. A minimum days that is not a whole number of 0 or more, or that takes the cutoff past the last
    date, raises ValueError."""
    minimum = _minimum(minimum_days)
    limit = cutoff(as_of, minimum)
    skipped = {"expired": 0, "tooSoon": 0, "empty": 0}
    listed = []
    best = None
    for lot in lots:
        if lot["part"] != part:
            continue
        if lot["units"] <= 0:
            reason = "empty"
        elif _expired(lot["expiry"], as_of):
            reason = "expired"
        elif not can_ship(lot["expiry"], as_of, minimum):
            reason = "tooSoon"
        else:
            if best is None or _order(lot) < _order(best):
                best = lot
            continue
        skipped[reason] += 1
        listed.append((lot, reason))
    skipped_lots = [
        {"uid": lot["uid"], "units": lot["units"], "expiry": lot["expiry"], "reason": reason}
        for lot, reason in sorted(listed, key=lambda item: _order(item[0]))
    ]
    found = None
    if best is not None:
        found = {"uid": best["uid"], "part": best["part"], "units": best["units"], "expiry": best["expiry"]}
    return {"lot": found, "asOf": as_of, "minimumDays": minimum, "cutoff": limit, "skipped": skipped, "skippedLots": skipped_lots}
