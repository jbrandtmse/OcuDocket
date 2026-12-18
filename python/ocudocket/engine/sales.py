"""Step 1's sales: which sales order lines are not shipped, which sales orders are late, and what each basket ordered.

The module is pure: it reads no clock, file, network or environment value, and the as-of date is always an argument. Money is
Decimal, dates are YYYY-MM-DD text, and every result is plain data (numbers, dates, ids and dict keys), never prose.

A sales order line is unshipped when its order is open or part-shipped and no sales shipment line of quantity above 0 ships it: a
shipment line of quantity 0 counts nowhere. A sales order is late when it has an unshipped line and its requested ship date is
before the as-of date; an order due on the as-of date is not late. A basket is a product, and its revenue is the sum of the value of
every sales order line of the product, shipped or not. Dates are compared by their date part.

The sales shipments (warehouse to store) are read here too, by sales_shipments: deliveries.longest_delivery_days works the longest
store delivery from them, and step 2a's shelf life left for stores is that delivery's days taken from the minimum days.
"""
from datetime import date
from decimal import Decimal

ORDERS = "SC_Data.SalesOrder"
LINES = "SC_Data.SalesOrderLine"
SHIPPED = "SC_Data.SalesShipmentLine"
SHIPMENTS = "SC_Data.SalesShipment"

OPEN_STATUSES = ("Open", "PartialShip")


def _number(text, what, uid):
    try:
        value = Decimal(text)
    except (ArithmeticError, TypeError, ValueError):
        raise ValueError("the %s %s is not a number" % (what, uid)) from None
    if not value.is_finite():
        raise ValueError("the %s %s is not a number" % (what, uid))
    return value


def _date_part(text, row, what, uid):
    """The YYYY-MM-DD date part of a recorded date, or None when none is recorded. A text that is not a date raises ValueError
    naming the row: "the <row> <uid> has a <what> that is not a date: <text>"."""
    text = (text or "").strip()
    if not text:
        return None
    try:
        return date.fromisoformat(text[:10]).isoformat()
    except ValueError:
        raise ValueError("the %s %s has a %s that is not a date: %s" % (row, uid, what, text)) from None


def _requested(text, uid):
    """The YYYY-MM-DD date part of a requested ship date, or None when none is recorded."""
    return _date_part(text, "sales order", "requested ship date", uid)


def sales_orders(tables):
    """The sales orders of the tables, {table: [row dict]}, as [{uid, open, requested, customer}] in table order: open is whether
    the status is one of OPEN_STATUSES, requested is the date part of the requested ship date as YYYY-MM-DD, None when none is
    recorded, and customer is the customer id, None when the row has none (a row without the CustomerId column included).
    This is the one place that knows the columns of the sales order table. A requested ship date that is not a date raises
    ValueError naming the order."""
    return [
        {
            "uid": row["ID"],
            "open": row["Status"] in OPEN_STATUSES,
            "requested": _requested(row["RequestShipDate"], row["ID"]),
            "customer": row.get("CustomerId") or None,
        }
        for row in tables[ORDERS]
    ]


def sales_lines(tables):
    """The sales order lines of the tables as [{uid, order, basket, quantity, value}] in table order, quantity (the units ordered,
    which the need of Story 9.3 counts) and value Decimals. This is the one place that knows the columns of the sales order line
    table. A quantity or a value that is not a number raises ValueError naming the line."""
    return [
        {
            "uid": row["ID"],
            "order": row["OrderId"],
            "basket": row["ProductId"],
            "quantity": _number(row["Quantity"], "quantity of the sales order line", row["ID"]),
            "value": _number(row["Value"], "value of the sales order line", row["ID"]),
        }
        for row in tables[LINES]
    ]


def shipped_line_uids(tables):
    """The set of sales order line uids that a sales shipment line of quantity above 0 ships. This is the one place that knows the
    columns of the sales shipment line table. A quantity that is not a number raises ValueError naming the shipment line."""
    return {
        row["OrderLineId"]
        for row in tables[SHIPPED]
        if _number(row["Quantity"], "quantity of the sales shipment line", row["ID"]) > 0
    }


def unshipped_lines(orders, lines, shipped):
    """The lines of the lines list that are unshipped (the order is open or part-shipped, and the line's uid is not in shipped), in
    the order given. A line whose order is not in orders raises ValueError naming the line. The late sales orders and the need of
    Story 9.3 both ask this."""
    by_uid = {order["uid"]: order for order in orders}
    found = []
    for line in lines:
        order = by_uid.get(line["order"])
        if order is None:
            raise ValueError("the sales order line %s has no sales order %s" % (line["uid"], line["order"]))
        if order["open"] and line["uid"] not in shipped:
            found.append(line)
    return found


def late_sales_orders(orders, unshipped, as_of):
    """The sales orders that have an unshipped line and a requested ship date before as_of, in the order of orders. An order with no
    requested ship date is not late. Each is a copy of the order."""
    waiting = {line["order"] for line in unshipped}
    today = date.fromisoformat(as_of)
    return [
        dict(order)
        for order in orders
        if order["uid"] in waiting and order["requested"] is not None and date.fromisoformat(order["requested"]) < today
    ]


def ordered_revenue_by_basket(lines):
    """{basket: Decimal}: the sum of the value of every line for each basket (product), shipped or not, in the order the baskets
    first appear."""
    found = {}
    for line in lines:
        found[line["basket"]] = found.get(line["basket"], Decimal(0)) + line["value"]
    return found


def sales_shipments(tables):
    """The sales shipments (warehouse to store) of the tables as [{uid, shipped, delivered}] in table order: the dates are the date
    part as YYYY-MM-DD and delivered is None when none is recorded. This is the one place that knows the sales shipment table's
    columns; deliveries.longest_delivery_days works the longest store delivery from it. A shipment with no ship date, or a date that
    is not a date, raises ValueError naming the shipment."""
    found = []
    for row in tables[SHIPMENTS]:
        uid = row["ID"]
        shipped = _date_part(row["ShipDate"], "sales shipment", "ship date", uid)
        if shipped is None:
            raise ValueError("the sales shipment %s has no ship date" % uid)
        found.append({"uid": uid, "shipped": shipped, "delivered": _date_part(row["DeliveryDate"], "sales shipment", "delivery date", uid)})
    return found
