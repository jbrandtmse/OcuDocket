"""Step 1's supplier deliveries: how often each supplier delivers on time, the longest delivery on record, what is on the way and
what is overdue.

The module is pure: it reads no clock, file, network or environment value, and the as-of date is always an argument. Units and
money are Decimal, dates are YYYY-MM-DD text, and every result is plain data (numbers, dates, ids and dict keys), never prose.
A shipment is delivered when a delivery date is recorded and on the way when none is; the as-of date never moves a shipment from
one to the other, it only measures the days a shipment has been on the way. Dates are compared by their date part. The on-time
share counts delivered shipments only, by the delivery date against the requested delivery date.

What is on order (Story 9.4) is read here beside the shipments: purchase_orders, purchase_order_lines and on_order. A purchase
order line is on order when its order is open or part-shipped and the line's own status is not Cancelled (how "stop buying"
cancels a line), for its quantity less the quantity of the supply shipment lines that ship it (orderLine of a shipment line), when
that is above 0. A line is due on its own requested delivery date when it records one (how "stop buying" defers a line), and
otherwise on its order's.

Step 3 reads the purchase order table a second time, for the day each order was placed (placed_dates), and adds the estimated
arrival of a shipment on the way (estimated_arrival). Whether a shipment is overdue is one rule, is_overdue, which
overdue_shipments and estimated_arrival both ask.
"""
from datetime import date, timedelta
from decimal import Decimal

from ocudocket.engine import sales, stock

SHIPMENTS = "SC_Data.SupplyShipment"
LINES = "SC_Data.SupplyShipmentLine"
SUPPLIERS = "SC_Data.Supplier"
ORDERS = "SC_Data.PurchaseOrder"
ORDER_LINES = "SC_Data.PurchaseOrderLine"
CANCELLED = "Cancelled"
ESTIMATE_DAYS = 3


def _day(text):
    return date.fromisoformat(text)


def _date_part(text, what, uid):
    """The YYYY-MM-DD date part of a shipment's recorded date and time, or None when none is recorded (sales._date_part)."""
    return sales._date_part(text, "shipment", what, uid)


def supply_shipments(tables):
    """The supplier shipments of the tables, {table: [row dict]}, as [{uid, supplier, shipped, delivered, requested, lines}] in
    table order: the dates are the date part as YYYY-MM-DD, delivered and requested are None when the table records none, and
    lines is [{part, units, orderLine}] in table order with units a Decimal and orderLine the uid of the purchase order line the
    line ships. This is the one place that knows the columns of the shipment
    and shipment line tables. A shipment with no ship date, or a line quantity that is not a number, raises ValueError naming
    the shipment."""
    lines = {}
    for row in tables[LINES]:
        uid = row["ShipmentId"]
        try:
            units = Decimal(row["Quantity"])
        except (ArithmeticError, TypeError, ValueError):
            raise ValueError("the shipment %s has a line quantity that is not a number" % uid) from None
        if not units.is_finite():
            raise ValueError("the shipment %s has a line quantity that is not a number" % uid)
        lines.setdefault(uid, []).append({"part": row["ProductId"], "units": units, "orderLine": row["OrderLineId"]})
    shipments = []
    for row in tables[SHIPMENTS]:
        uid = row["ID"]
        shipped = _date_part(row["ShipDate"], "ship date", uid)
        if shipped is None:
            raise ValueError("the shipment %s has no ship date" % uid)
        shipments.append(
            {
                "uid": uid,
                "supplier": row["SupplierId"],
                "shipped": shipped,
                "delivered": _date_part(row["DeliveryDate"], "delivery date", uid),
                "requested": _date_part(row["RequestedDeliveryDate"], "requested delivery date", uid),
                "lines": lines.get(uid, []),
            }
        )
    return shipments


def purchase_orders(tables):
    """The purchase orders of the tables as [{uid, open, requested}] in table order: open is whether the status is one of
    sales.OPEN_STATUSES and requested is the date part of the requested delivery date as YYYY-MM-DD, None when none is recorded.
    It and placed_dates are the two places that know the purchase order table's columns. A requested delivery date that is not a
    date raises ValueError naming the order."""
    return [
        {
            "uid": row["ID"],
            "open": row["Status"] in sales.OPEN_STATUSES,
            "requested": sales._date_part(row["RequestedDeliveryDate"], "purchase order", "requested delivery date", row["ID"]),
        }
        for row in tables[ORDERS]
    ]


def placed_dates(tables):
    """{purchase order uid: the day the order was placed as YYYY-MM-DD, or None when none is recorded} for the purchase orders of
    the tables, in table order. This is the purchase order table's second reader (purchase_orders reads its status and requested
    delivery date); the order lead time is worked from it. A placed date that is not a date raises ValueError naming the order."""
    return {row["ID"]: sales._date_part(row.get("PlacedDate"), "purchase order", "placed date", row["ID"]) for row in tables[ORDERS]}


def purchase_order_lines(tables):
    """The purchase order lines of the tables as [{uid, order, part, units, cancelled, requested}] in table order, units a Decimal,
    cancelled whether the line's status is Cancelled and requested the date part of the line's own requested delivery date as
    YYYY-MM-DD, None when the line records none (an empty cell or a table without the column). This is the one place that knows the purchase order line table's columns for
    what is on order (stock.unit_prices reads the same table for a price). A quantity that is not a number, or a requested
    delivery date that is not a date, raises ValueError naming the line."""
    return [
        {
            "uid": row["ID"],
            "order": row["OrderId"],
            "part": row["ProductId"],
            "units": sales._number(row["Quantity"], "quantity of the purchase order line", row["ID"]),
            "cancelled": row["Status"] == CANCELLED,
            "requested": sales._date_part(row.get("RequestedDeliveryDate"), "purchase order line", "requested delivery date", row["ID"]),
        }
        for row in tables[ORDER_LINES]
    ]


def on_order(orders, lines, shipments):
    """The purchase order lines that are on order, [{uid, order, part, units, requested}] in the order of lines: a line that is not
    cancelled, of an open or part-shipped order (orders as purchase_orders gives them), with units the line's quantity less the
    quantity of the lines of shipments (as supply_shipments gives them, delivered or not) that ship it, when above 0, and requested
    the line's own requested delivery date when it has one, otherwise the order's (None when neither has one). A line whose order is not in orders raises ValueError naming the
    line."""
    by_uid = {order["uid"]: order for order in orders}
    shipped = {}
    for shipment in shipments:
        for line in shipment["lines"]:
            shipped[line["orderLine"]] = shipped.get(line["orderLine"], Decimal(0)) + line["units"]
    found = []
    for line in lines:
        order = by_uid.get(line["order"])
        if order is None:
            raise ValueError("the purchase order line %s has no purchase order %s" % (line["uid"], line["order"]))
        units = line["units"] - shipped.get(line["uid"], Decimal(0))
        if order["open"] and not line["cancelled"] and units > 0:
            found.append({"uid": line["uid"], "order": line["order"], "part": line["part"], "units": units, "requested": line.get("requested") or order["requested"]})
    return found


def suppliers(tables):
    """The supplier uids of the supplier table, in table order."""
    return [row["ID"] for row in tables[SUPPLIERS]]


def on_time_share(shipments, supplier_uids):
    """{supplier: {delivered, onTime, share}} for each supplier of supplier_uids, in that order. delivered counts the supplier's
    shipments with a delivery date, onTime those whose delivery date is on or before the requested delivery date, and share is
    onTime over delivered as a percent (stock.share, a Decimal to one place) or None when nothing was delivered. A delivered
    shipment with no requested delivery date raises ValueError naming it."""
    found = {uid: {"delivered": 0, "onTime": 0} for uid in supplier_uids}
    for shipment in shipments:
        if shipment["delivered"] is None or shipment["supplier"] not in found:
            continue
        if shipment["requested"] is None:
            raise ValueError("the delivered shipment %s has no requested delivery date" % shipment["uid"])
        found[shipment["supplier"]]["delivered"] += 1
        if _day(shipment["delivered"]) <= _day(shipment["requested"]):
            found[shipment["supplier"]]["onTime"] += 1
    return {uid: {**count, "share": stock.share(count["onTime"], count["delivered"])} for uid, count in found.items()}


def longest_delivery_days(shipments):
    """The most whole days from ship date to delivery date over the delivered shipments, or None when none was delivered. The
    shipments are the supplier shipments of supply_shipments or the sales shipments of sales.sales_shipments: only shipped and
    delivered are read."""
    days = [(_day(shipment["delivered"]) - _day(shipment["shipped"])).days for shipment in shipments if shipment["delivered"] is not None]
    return max(days) if days else None


def on_the_way(shipments):
    """The shipments with no delivery date, in the order given."""
    return [shipment for shipment in shipments if shipment["delivered"] is None]


def _days_on_the_way(shipment, as_of):
    return (_day(as_of) - _day(shipment["shipped"])).days


def is_overdue(shipment, as_of, longest_days):
    """Whether the shipment is overdue: it is on the way (no delivery date) and its days on the way (as_of minus the ship date)
    are at least longest_days, the longest delivery on record. None for longest_days (no delivery on record) leaves none overdue.
    This is the one overdue rule (Epic 2): overdue_shipments and estimated_arrival both ask it."""
    if longest_days is None or shipment["delivered"] is not None:
        return False
    return _days_on_the_way(shipment, as_of) >= longest_days


def overdue_shipments(shipments, as_of, longest_days):
    """The shipments on the way for which is_overdue holds, in the order given, each as a copy with daysOnTheWay added (as_of minus
    the ship date, in whole days). None for longest_days (no delivery on record) leaves none overdue."""
    return [
        {**shipment, "daysOnTheWay": _days_on_the_way(shipment, as_of)}
        for shipment in on_the_way(shipments)
        if is_overdue(shipment, as_of, longest_days)
    ]


def estimated_arrival(shipment, as_of, longest_days):
    """The estimated arrival of a shipment on the way as YYYY-MM-DD: its ship date plus ESTIMATE_DAYS days, or the as-of date when
    that is later; None for an overdue shipment (is_overdue), which has none. A shipment with a delivery date raises ValueError
    naming it."""
    if shipment["delivered"] is not None:
        raise ValueError("the shipment %s is delivered, so it has no estimated arrival" % shipment["uid"])
    if is_overdue(shipment, as_of, longest_days):
        return None
    return max(_day(shipment["shipped"]) + timedelta(days=ESTIMATE_DAYS), _day(as_of)).isoformat()


def shipment_totals(shipments, prices):
    """{shipments, units, value} of the given shipments: their count, the units of their lines and those units at the part's
    price (prices as stock.unit_prices gives them). A line whose part has no price raises ValueError naming the part."""
    units = Decimal(0)
    priced = []
    for shipment in shipments:
        for line in shipment["lines"]:
            if line["part"] not in prices:
                raise ValueError("the part %s of the shipment %s has no price" % (line["part"], shipment["uid"]))
            units += line["units"]
            priced.append((line["part"], line["units"]))
    return {"shipments": len(shipments), "units": units, "value": stock.value_of(priced, prices)}
