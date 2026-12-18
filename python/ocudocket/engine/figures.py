"""The step 1 engine's figures: the stock and supplier delivery quantities of one as-of date, in the shape of a plug-in's figures
function.

The owner of these figures in expected/ is OWNER. Names are lowercase, dotted and hyphenated; units and lots are integers, money is a
two-place decimal string and a share is a one-place decimal string of a percent. No figure reads a setting: the minimum days of a
shippable figure is part of its name.
"""
import re
from datetime import date, timedelta
from decimal import ROUND_HALF_UP, Decimal

from ocudocket.engine import deliveries, sales, stock

OWNER = "step-1-engine"
STEP = "1"
FIGURE_NAME = re.compile(r"^[a-z0-9]+([.-][a-z0-9]+)*$")

EXPIRING_DAYS = (7, 14, 21, 30)
SHIPPABLE_MINIMUM_DAYS = (0, 7, 14, 21)

_MONEY_PLACE = Decimal("0.01")


def _count(units):
    whole = units.to_integral_value()
    if whole != units:
        raise ValueError("a stock of %s units is not a whole number of units" % units)
    return int(whole)


def _money(value):
    return format(value.quantize(_MONEY_PLACE, rounding=ROUND_HALF_UP), "f")


def _put(found, name, total):
    found[name + ".lots"] = total["lots"]
    found[name + ".units"] = _count(total["units"])
    found[name + ".value"] = _money(total["value"])


def _put_shipments(found, name, shipments, prices):
    total = deliveries.shipment_totals(shipments, prices)
    found[name + ".shipments"] = total["shipments"]
    found[name + ".units"] = _count(total["units"])
    found[name + ".value"] = _money(total["value"])


def _delivery_figures(found, tables, as_of, prices):
    shipments = deliveries.supply_shipments(tables)
    for uid, count in deliveries.on_time_share(shipments, deliveries.suppliers(tables)).items():
        name = "on-time.%s" % uid.lower()
        if FIGURE_NAME.fullmatch(name) is None:
            raise ValueError("the supplier %s does not make a figure name" % uid)
        found[name + ".delivered"] = count["delivered"]
        found[name + ".on-time"] = count["onTime"]
        found[name + ".share"] = None if count["share"] is None else format(count["share"], "f")
    longest = deliveries.longest_delivery_days(shipments)
    found["delivery.longest-days"] = longest
    _put_shipments(found, "shipments.on-the-way", deliveries.on_the_way(shipments), prices)
    _put_shipments(found, "shipments.overdue", deliveries.overdue_shipments(shipments, as_of, longest), prices)


def _sales_figures(found, tables, as_of):
    orders = sales.sales_orders(tables)
    lines = sales.sales_lines(tables)
    unshipped = sales.unshipped_lines(orders, lines, sales.shipped_line_uids(tables))
    found["sales.late-orders"] = len(sales.late_sales_orders(orders, unshipped, as_of))
    by_basket = sales.ordered_revenue_by_basket(lines)
    found["sales.revenue.ordered"] = _money(sum(by_basket.values(), Decimal(0)))
    for basket, revenue in by_basket.items():
        name = "sales.revenue.ordered.%s" % basket.lower()
        if FIGURE_NAME.fullmatch(name) is None:
            raise ValueError("the basket %s does not make a figure name" % basket)
        found[name] = _money(revenue)


def _late_orders_on_or_before(found, tables, as_of):
    # The other reading of late: an order whose requested ship date is the as-of date counts too, which is the count before the
    # day after the as-of date.
    orders = sales.sales_orders(tables)
    unshipped = sales.unshipped_lines(orders, sales.sales_lines(tables), sales.shipped_line_uids(tables))
    day_after = (date.fromisoformat(as_of) + timedelta(days=1)).isoformat()
    found["sales.late-orders.on-or-before"] = len(sales.late_sales_orders(orders, unshipped, day_after))


def figures(tables, context):
    """Every figure for context["asOf"]: {name: integer or string}, from the tables {table: [row dict]}. The names are
    stock.on-hand.<lots|units|value>, stock.expired.<...>, stock.expiring.<N>.<lots|units|value|share|share-with-expired> for N in
    EXPIRING_DAYS (the share with expired stock included is the expired and the expiring units over the units on hand),
    stock.shippable.<M>.<lots|units|value> for M in SHIPPABLE_MINIMUM_DAYS, on-time.<supplier uid in lowercase>.<delivered|on-time|
    share> (no share for a supplier that delivered nothing), delivery.longest-days (none with nothing delivered) and
    shipments.<on-the-way|overdue>.<shipments|units|value>, sales.late-orders (the sales orders with an unshipped line and a
    requested ship date before the as-of date), sales.revenue.ordered (money: the value of every sales order line) and
    sales.revenue.ordered.<basket uid in lowercase> (money: the same for one product, which add up to the total)."""
    as_of = context["asOf"]
    lots = stock.inventory_lots(tables)
    prices = stock.unit_prices(tables)
    found = {}
    on_hand = stock.stock_on_hand(lots, prices)
    _put(found, "stock.on-hand", on_hand)
    expired = stock.expired_stock(lots, prices, as_of)
    _put(found, "stock.expired", expired)
    for days in EXPIRING_DAYS:
        name = "stock.expiring.%d" % days
        total = stock.expiring_within(lots, prices, as_of, days)
        _put(found, name, total)
        percent = stock.share(total["units"], on_hand["units"])
        found[name + ".share"] = None if percent is None else format(percent, "f")
        with_expired = stock.share(expired["units"] + total["units"], on_hand["units"])
        found[name + ".share-with-expired"] = None if with_expired is None else format(with_expired, "f")
    for days in SHIPPABLE_MINIMUM_DAYS:
        _put(found, "stock.shippable.%d" % days, stock.shippable_stock(lots, prices, as_of, days))
    _delivery_figures(found, tables, as_of, prices)
    _sales_figures(found, tables, as_of)
    _late_orders_on_or_before(found, tables, as_of)
    return {name: value for name, value in found.items() if value is not None}


CASE_PART = re.compile(r"^next-expiring\.([a-z0-9]+(?:-[a-z0-9]+)*)\.part$")
REASON_NAMES = (("expired", "expired"), ("tooSoon", "too-soon"), ("empty", "empty"))


def worked(tables, context, given):
    """Everything a step-1-engine file asks for: figures plus the next-expiring cases that given (the file's {name: value})
    names. A case <case> is every next-expiring.<case>.part in given (<case> is lowercase words joined by hyphens). Every case
    runs with given's next-expiring.<case>.minimum-days, the found case too (the default minimum days when absent). A case's
    inputs are echoed and its outputs come from stock.next_expiring_lot: next-expiring.<case>.<part|as-of|minimum-days|cutoff>, the
    lot's .uid, .units and .expiry when one qualifies, the counts .skipped-<expired|too-soon|empty>, and for the i-th skipped lot of
    a reason (from 1, in the answer's order) .skipped-<reason>.<i>.<uid|units|expiry>."""
    found = figures(tables, context)
    lots = stock.inventory_lots(tables)
    for name in given:
        named = CASE_PART.fullmatch(name)
        if named is None:
            continue
        kind = named.group(1)
        minimum = given.get("next-expiring.%s.minimum-days" % kind)
        case = stock.next_expiring_lot(lots, given[name], context["asOf"], minimum)
        prefix = "next-expiring.%s." % kind
        found[name] = given[name]
        found[prefix + "as-of"] = case["asOf"]
        found[prefix + "minimum-days"] = case["minimumDays"]
        found[prefix + "cutoff"] = case["cutoff"]
        if case["lot"] is not None:
            found[prefix + "uid"] = case["lot"]["uid"]
            found[prefix + "units"] = _count(case["lot"]["units"])
            found[prefix + "expiry"] = case["lot"]["expiry"]
        for reason, word in REASON_NAMES:
            found[prefix + "skipped-" + word] = case["skipped"][reason]
            for index, lot in enumerate([item for item in case["skippedLots"] if item["reason"] == reason], 1):
                lot_prefix = "%sskipped-%s.%d." % (prefix, word, index)
                found[lot_prefix + "uid"] = lot["uid"]
                found[lot_prefix + "units"] = _count(lot["units"])
                found[lot_prefix + "expiry"] = lot["expiry"]
    return found
