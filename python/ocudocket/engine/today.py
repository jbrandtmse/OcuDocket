"""Step 3's part short today: a part whose shippable stock is less than the quantity needed by the sales order lines due on or
before the as-of date.

The module is pure: it reads no clock, file, network or environment value, and the as-of date is an argument. Units are exact
(Decimal) and every result is plain data (numbers, dates, ids and dict keys), never prose.

A sales order line is due when it is unshipped (sales.unshipped_lines) and need.orders_by_day puts it on the as-of date: its
order's requested ship date is on or before the as-of date, or the order has none. A due line needs, of each part of its basket's
bill of materials (a row marked alternate adds nothing), its quantity times the row's quantity. The stock is the part's shippable
stock at the minimum days (stock.shippable_stock).
"""
from decimal import Decimal

from ocudocket.engine import need, sales, stock


def due_lines(orders, unshipped, as_of):
    """The lines of unshipped (sales.unshipped_lines) that need.orders_by_day puts on the as-of date, in the order given."""
    probes = {line["uid"]: {**line, "basket": line["uid"], "quantity": 1} for line in unshipped}
    placed = need.orders_by_day(orders, list(probes.values()), as_of, as_of)
    return [line for line in unshipped if placed[line["uid"]][as_of] > 0]


def parts_short_today(tables, as_of, minimum_days=None):
    """{asOf, lines, parts} of the tables on the as-of date: lines are the due lines, [{uid, order, basket, quantity, value}] as
    sales.sales_lines gives them, in table order; parts is [{part, shippable, needed, lines}] sorted by part, for each part whose
    shippable stock at minimum_days (the default when none is given) is below needed, the units the due lines need of it. shippable
    and needed are Decimals and lines is [{line, units}] in table order, the due lines that need the part. A part that no due
    line needs is never short. A bad minimum days raises ValueError."""
    stock.cutoff(as_of, stock._minimum(minimum_days))
    orders = sales.sales_orders(tables)
    unshipped = sales.unshipped_lines(orders, sales.sales_lines(tables), sales.shipped_line_uids(tables))
    due = due_lines(orders, unshipped, as_of)
    needs = {}
    for row in need.bill_of_materials(tables):
        if row["alternate"]:
            continue
        for line in due:
            if line["basket"] == row["basket"]:
                units = line["quantity"] * row["quantity"]
                part_lines = needs.setdefault(row["part"], {})
                part_lines[line["uid"]] = part_lines.get(line["uid"], Decimal(0)) + units
    lots = stock.inventory_lots(tables)
    prices = stock.unit_prices(tables)
    found = []
    for part in sorted(needs):
        needed = sum(needs[part].values(), Decimal(0))
        shippable = stock.shippable_stock([lot for lot in lots if lot["part"] == part], prices, as_of, minimum_days)["units"]
        if shippable < needed:
            found.append(
                {
                    "part": part,
                    "shippable": shippable,
                    "needed": needed,
                    "lines": [{"line": line["uid"], "units": needs[part][line["uid"]]} for line in due if needs[part].get(line["uid"], 0) > 0],
                }
            )
    return {"asOf": as_of, "lines": due, "parts": found}
