"""Step 2a's need: how many units of each basket (a product) and of each part are needed on each day from the as-of date through the
horizon, from the demand forecast and the open sales order lines.

The module is pure: it reads no clock, file, network or environment value; the as-of date and the horizon are arguments. Dates are
YYYY-MM-DD text and units are exact (fractions.Fraction); rounding to whole units belongs to the caller that names a figure
(figures_2a). Every result is plain data (numbers, dates, ids and dict keys), never prose.

The rules (PRD section 4.4 and addendum section 1):
  - A forecast row is spread evenly over its period: its quantity over the days from its start date's date part, for its number of
    days. Only the days from the as-of date through the horizon count.
  - An unshipped sales order line (sales.unshipped_lines, the one rule for it) is needed on its order's requested ship date, or on
    the as-of date when that date is before it or the order has none. A line requested after the horizon is not in need.
  - Weeks run Monday to Sunday, cut to the days from the as-of date through the horizon. For each basket and week the orders are
    needed on their days, and the forecast's excess over them (the week's forecast minus the week's orders, when above 0) is spread
    over the week's days in proportion to each day's forecast.
  - A part's need is the basket's need times the bill of materials' quantity. A row marked alternate is a substitute and adds no
    need.

Shapes: a day map {day: Fraction} holds every day from the as-of date through the horizon, 0 where nothing is needed (part_need's
maps hold the days of the basket maps it is given); a basket or part map is {id: day map}, its keys in the order first seen in
the table.
"""
from datetime import date, timedelta
from fractions import Fraction

from ocudocket.engine import sales

FORECAST = "SC_Data.DemandPlan"
BILL = "SC_Data.BOM"

_ALTERNATE = {"1": True, "0": False, "": False}


def _day(text, what, uid):
    """The YYYY-MM-DD date part of a date text, or ValueError naming the row."""
    try:
        return date.fromisoformat((text or "").strip()[:10]).isoformat()
    except ValueError:
        raise ValueError("the %s %s has a date that is not a date: %s" % (what, uid, text)) from None


def demand_forecast(tables):
    """The demand forecast rows of the tables as [{uid, basket, start, days, quantity}] in table order: start is the date part of
    the start date as YYYY-MM-DD, days is the whole number of days of the period (above 0) and quantity is a Decimal. This is the
    one place that knows the demand forecast table's columns. A period that is not a whole number above 0, a quantity that is not a
    number or a start date that is not a date raises ValueError naming the row."""
    found = []
    for row in tables[FORECAST]:
        uid = row["ID"]
        period = sales._number(row["PeriodLength"], "period of the demand forecast row", uid)
        if period != period.to_integral_value() or period <= 0:
            raise ValueError("the demand forecast row %s has a period that is not a whole number of days above 0: %s" % (uid, row["PeriodLength"]))
        found.append(
            {
                "uid": uid,
                "basket": row["Product"],
                "start": _day(row["StartDate"], "demand forecast row", uid),
                "days": int(period),
                "quantity": sales._number(row["Quantity"], "quantity of the demand forecast row", uid),
            }
        )
    return found


def bill_of_materials(tables):
    """The bill of materials rows of the tables as [{uid, basket, part, quantity, alternate}] in table order: quantity is a Decimal
    (the parts in one basket) and alternate is whether the row is a substitute. This is the one place that knows the bill of
    materials table's columns. An empty alternate flag (a NULL on the instance) is not alternate. A quantity that is not a number
    or an alternate flag other than 1, 0 or empty raises ValueError naming the row."""
    found = []
    for row in tables[BILL]:
        uid = row["bomid"]
        flag = (row["IsAlternate"] or "").strip()
        if flag not in _ALTERNATE:
            raise ValueError("the bill of materials row %s has an alternate flag that is not 1 or 0: %s" % (uid, row["IsAlternate"]))
        found.append(
            {
                "uid": uid,
                "basket": row["ProductId"],
                "part": row["ItemId"],
                "quantity": sales._number(row["Quantity"], "quantity of the bill of materials row", uid),
                "alternate": _ALTERNATE[flag],
            }
        )
    return found


def days(as_of, horizon):
    """Every day from as_of through horizon, inclusive, as YYYY-MM-DD text in order. A date that is not a date, or a horizon before
    the as-of date, raises ValueError."""
    try:
        first, last = date.fromisoformat(as_of), date.fromisoformat(horizon)
    except (TypeError, ValueError):
        raise ValueError("the as-of date %r and the horizon %r are not both dates" % (as_of, horizon)) from None
    if last < first:
        raise ValueError("the horizon %s is before the as-of date %s" % (horizon, as_of))
    return [(first + timedelta(days=offset)).isoformat() for offset in range((last - first).days + 1)]


def _zeros(window):
    return {day: Fraction(0) for day in window}


def forecast_by_day(forecast, as_of, horizon):
    """{basket: day map}: each forecast row spread evenly over its days, counting only the days from as_of through horizon."""
    window = days(as_of, horizon)
    first, last = date.fromisoformat(as_of), date.fromisoformat(horizon)
    found = {}
    for row in forecast:
        spread = found.setdefault(row["basket"], _zeros(window))
        start = date.fromisoformat(row["start"])
        end = start + timedelta(days=row["days"] - 1)
        share = Fraction(row["quantity"]) / row["days"]
        for offset in range((max(start, first) - first).days, (min(end, last) - first).days + 1):
            spread[window[offset]] += share
    return found


def orders_by_day(orders, unshipped, as_of, horizon):
    """{basket: day map}: each unshipped line's quantity on its order's requested ship date, or on as_of when that date is before
    it or the order has none. A line needed after the horizon is not in need. orders are sales.sales_orders and unshipped are the
    lines sales.unshipped_lines gives."""
    window = days(as_of, horizon)
    by_uid = {order["uid"]: order for order in orders}
    found = {}
    for line in unshipped:
        needed = by_uid[line["order"]]["requested"]
        day = as_of if needed is None or needed < as_of else needed
        spread = found.setdefault(line["basket"], _zeros(window))
        if day <= horizon:
            spread[day] += Fraction(line["quantity"])
    return found


def weeks(window):
    """The weeks of a window of days (YYYY-MM-DD, ascending, as days gives them): a list of day lists, one for each Monday that starts a
    week, in order, each holding the days of the window that fall in that week. The first and the last group are cut by the window,
    so they may hold fewer than seven days, and the groups, joined, are the window. This is the one place that cuts a window into
    weeks: the need of a basket and a decision's week table both use it."""
    found = {}
    for day in window:
        monday = date.fromisoformat(day) - timedelta(days=date.fromisoformat(day).weekday())
        found.setdefault(monday, []).append(day)
    return list(found.values())


def basket_need(forecast_days, order_days, as_of, horizon):
    """{basket: day map}: the need of each basket on each day. In each week of the window the orders are needed on their days and
    the forecast's excess over them is spread over the week's days in proportion to each day's forecast; a week whose orders are
    at or above its forecast needs the orders alone."""
    window = days(as_of, horizon)
    found = {}
    for basket in list(forecast_days) + [name for name in order_days if name not in forecast_days]:
        forecast = forecast_days.get(basket) or _zeros(window)
        booked = order_days.get(basket) or _zeros(window)
        need = _zeros(window)
        for week in weeks(window):
            total = sum((forecast[day] for day in week), Fraction(0))
            excess = total - sum((booked[day] for day in week), Fraction(0))
            for day in week:
                need[day] = booked[day] + (excess * forecast[day] / total if excess > 0 else 0)
        found[basket] = need
    return found


def part_need(baskets, bom):
    """{part: day map}: the need of each part on each day, each basket's need times the bill of materials' quantity. A row marked
    alternate adds nothing, and its part still has a map of zeros. Each map holds the days of the basket maps given, so none when
    no basket is given; need gives every part every day of the window."""
    found = {}
    for row in bom:
        need = found.setdefault(row["part"], {day: Fraction(0) for day in next(iter(baskets.values()), {})})
        if row["alternate"] or row["basket"] not in baskets:
            continue
        for day, units in baskets[row["basket"]].items():
            need[day] += units * Fraction(row["quantity"])
    return found


def need(tables, as_of, horizon):
    """The need of the tables from as_of through horizon, {days, forecast, orders, baskets, parts}: days is the list of days,
    forecast and orders are the baskets' day maps of the forecast alone and of the open sales order lines alone, baskets the need
    of each basket and parts the need of each part. A horizon before as_of raises ValueError. The tables are read once."""
    window = days(as_of, horizon)
    orders = sales.sales_orders(tables)
    unshipped = sales.unshipped_lines(orders, sales.sales_lines(tables), sales.shipped_line_uids(tables))
    forecast = forecast_by_day(demand_forecast(tables), as_of, horizon)
    booked = orders_by_day(orders, unshipped, as_of, horizon)
    baskets = basket_need(forecast, booked, as_of, horizon)
    parts = {part: spread or _zeros(window) for part, spread in part_need(baskets, bill_of_materials(tables)).items()}
    return {"days": window, "forecast": forecast, "orders": booked, "baskets": baskets, "parts": parts}
