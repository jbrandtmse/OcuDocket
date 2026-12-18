"""The step 3 engine's figures: the order lead time, the supplier an order goes to, the parts short today and the order-by date of
each short part, in the shape of a plug-in's figures function. The owner of these figures in expected/ is OWNER
(expected/<dataset>/<as-of>/step-3-engine.json). The quantities are worked by ordering.py and today.py; this module names the
answers. Every figure is exact: units are whole numbers (the exact figure rounded half up), and no figure is rounded from a
fraction of a unit that a file could state two ways.

  order-lead-time.days                 the order lead time in whole days (none when nothing was delivered)
  supplier-choice.supplier             the uid of the supplier an order goes to (none when no supplier delivered); its share is
                                       the on-time share figure of the step 1 engine's file, which no step 3 figure restates
  short-today.lines                    the number of sales order lines due on or before the as-of date
  short-today.parts                    the uids of the parts short today, sorted, separated by spaces ("" when none)
  short-today.<part uid lowercase>.shippable|needed
                                       for each part short today: its shippable stock on the as-of date and the units the due
                                       lines need

short-today.* is worked when the context holds an as-of date. The order-by figures are worked only when the context holds an
as-of date and a horizon that is not before it (need.days), for each part that supply.supply finds short at the default minimum
days, with the order lead time of the tables:
  order-by.<part uid lowercase>.date         the order-by date, YYYY-MM-DD
  order-by.<part uid lowercase>.worked-from  the short day the date is worked from, YYYY-MM-DD
  order-by.<part uid lowercase>.too-soon     the short days before the as-of date plus the lead time, separated by spaces
A figure with no value (no date that an order can prevent, no short day too soon) is left out.
"""
from collections.abc import Mapping
from fractions import Fraction

from ocudocket.engine import deliveries, need, ordering, supply, today
from ocudocket.engine.figures import FIGURE_NAME
from ocudocket.engine.figures_2a import _units

OWNER = "step-3-engine"
STEP = "3"


def _name(prefix, part, suffix):
    name = "%s.%s.%s" % (prefix, part.lower(), suffix)
    if FIGURE_NAME.fullmatch(name) is None:
        raise ValueError("the part %s does not make a figure name" % part)
    return name


def _short_today_figures(found, tables, as_of):
    worked = today.parts_short_today(tables, as_of)
    found["short-today.lines"] = len(worked["lines"])
    found["short-today.parts"] = " ".join(each["part"] for each in worked["parts"])
    for each in worked["parts"]:
        found[_name("short-today", each["part"], "shippable")] = _units(Fraction(each["shippable"]))
        found[_name("short-today", each["part"], "needed")] = _units(Fraction(each["needed"]))


def _order_by_figures(found, tables, as_of, horizon, lead):
    worked = supply.supply(tables, as_of, horizon)
    for part in worked["short"]:
        answer = ordering.order_by_date(worked["parts"][part]["shortDays"], as_of, lead)
        if answer["orderBy"] is not None:
            found[_name("order-by", part, "date")] = answer["orderBy"]
            found[_name("order-by", part, "worked-from")] = answer["workedFrom"]
        if answer["tooSoon"]:
            found[_name("order-by", part, "too-soon")] = " ".join(answer["tooSoon"])


def worked(tables, context, expected):
    """Every figure of the module doc that the tables and the context allow. expected (the file's {name: value}) is not read: the
    figures are the same whatever the file names."""
    found = {}
    shipments = deliveries.supply_shipments(tables)
    lead = ordering.order_lead_time(shipments, deliveries.placed_dates(tables), deliveries.purchase_order_lines(tables))
    if lead is not None:
        found["order-lead-time.days"] = lead
    chosen = ordering.supplier_choice(deliveries.on_time_share(shipments, deliveries.suppliers(tables)))
    if chosen is not None:
        found["supplier-choice.supplier"] = chosen
    context = context if isinstance(context, Mapping) else {}
    as_of, horizon = context.get("asOf"), context.get("horizon")
    try:
        need.days(as_of, as_of)
    except ValueError:
        return found
    _short_today_figures(found, tables, as_of)
    try:
        need.days(as_of, horizon)
    except ValueError:
        return found
    if lead is not None:
        _order_by_figures(found, tables, as_of, horizon, lead)
    return found
