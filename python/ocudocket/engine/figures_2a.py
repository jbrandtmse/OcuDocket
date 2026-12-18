"""The step 2a engine's figures: the order of the decision list worked from the case the file states, in the shape of a plug-in's
figures function. The owner of these figures in expected/ is OWNER (expected/<dataset>/<as-of>/step-2a-engine.json). The order is
worked by deadlines.groups, the one function that orders decisions, and need by need.need; this module reads the case and the
context, and names the answers.

The case decision-order is stated by its inputs, and worked from them (nothing is read from the tables or the context):
  decision-order.as-of                       the as-of date, YYYY-MM-DD
  decision-order.<kind>.deadline             the deadline of the decision of the kind, YYYY-MM-DD
  decision-order.<kind>.money-at-risk        its money at risk, a two-place decimal string
  decision-order.step-2a.kinds               the kinds that exist at step 2a alone, separated by spaces
The inputs are echoed, and the answers are:
  decision-order.<n>                         the kind in the n-th place of the whole list, from 1, today first
  decision-order.<kind>.group                the group of the kind: today, this-week or later
  decision-order.step-2a.<n>                 the kind in the n-th place of the list of the step 2a kinds alone
A kind with only one of its two inputs, and a step 2a kind that has no inputs, is not worked: the figure then has no worked value.

Need (need.need, worked from the tables over the days from context["asOf"] through context["horizon"]) is worked only when the file
names a figure whose name starts with "need." and the context holds an as-of date and a horizon that is not before it; otherwise
no need figure is worked. Each is a whole number of units, the exact figure rounded half up:
  need.forecast.baskets                      the demand forecast's units over the window
  need.open-orders.baskets                   the units of the unshipped sales order lines needed in the window
  need.<part uid lowercase>.units            the part's need over the window
  need.<part uid lowercase>.<YYYY-MM-DD>     the part's need on that day

Supply against need (supply.supply, worked the same way: only when the file names a figure whose name starts with "supply." and the
context holds an as-of date and a horizon that is not before it) at the minimum days of stock.DEFAULT_MINIMUM_DAYS unless the name
says another. Units are whole numbers, the exact figure rounded half up; money is a two-place decimal string, and the value of
expires-unused and saves is first rounded half up to a whole dollar:
  supply.<part>.stock                        the units of the part's lots that can ship on the as-of date
  supply.<part>.on-the-way                   the units on shipments on the way that count in the window
  supply.<part>.on-order                     the units on order that count in the window
  supply.<part>.short                        the unmet need at the end of the horizon
  supply.<part>.first-short-day              the first short day, YYYY-MM-DD (none when the part has none)
  supply.<part>.short-every-day-from         the first day of the run of short days that ends on the horizon (none when there is none)
  supply.<part>.<YYYY-MM-DD>.delivered       the units delivered that day
  supply.<part>.<YYYY-MM-DD>.stock           the stock left after that day's packing
  supply.<part>.<YYYY-MM-DD>.short           the unmet need at the end of that day
  supply.short.parts                         the short parts' uids, sorted, separated by spaces
  supply.covered.parts                       the covered parts' uids, sorted, separated by spaces
  supply.covered.on-order.lines|units|value  what is on order for the covered parts
  supply.expires-unused.<M>.units|value      the stock that expires unused at a minimum days M of 21, 14, 7 and 0
  supply.saves.<M>.units|value               what M of 14, 7 and 0 saves against 21
  supply.store-delivery.longest-days         the longest warehouse-to-store delivery on record (none when no delivery is on record)
  supply.shelf-life-left.<M>                 the days of shelf life left for stores at each M (none when no delivery is on record)
A figure rounded from fractional units or dollars (ROUNDED) may differ from its file by 1 in expected.check; every other figure is
compared exactly.
"""
import re
from collections.abc import Mapping
from decimal import ROUND_HALF_UP, Decimal
from fractions import Fraction

from ocudocket.engine import deadlines
from ocudocket.engine import need
from ocudocket.engine.figures import FIGURE_NAME
from ocudocket.engine.figures import _money
from ocudocket.engine import deliveries, sales, stock, supply

OWNER = "step-2a-engine"
STEP = "2a"

AS_OF = "decision-order.as-of"
STEP_KINDS = "decision-order.step-2a.kinds"
DEADLINE = re.compile(r"^decision-order\.([a-z0-9]+(?:-[a-z0-9]+)*)\.deadline$")


def _kinds(given):
    """The kinds of the case that have both inputs, in file order."""
    found = []
    for name in given:
        named = DEADLINE.fullmatch(name)
        if named is not None and "decision-order.%s.money-at-risk" % named.group(1) in given:
            found.append(named.group(1))
    return found


def _list(kinds, given, as_of):
    """The kinds in the order of the list: the flattened groups of deadlines.groups."""
    decisions = [{"uid": kind, "deadline": given["decision-order.%s.deadline" % kind], "moneyAtRisk": given["decision-order.%s.money-at-risk" % kind]} for kind in kinds]
    return [decision["uid"] for one in deadlines.groups(decisions, as_of) for decision in one["decisions"]]


NEED = "need."
_HALF = Fraction(1, 2)


def _units(exact):
    """An exact number of units as a whole number, rounded half up."""
    return int((exact + _HALF).__floor__())


def _total(by_basket):
    return sum((units for spread in by_basket.values() for units in spread.values()), Fraction(0))


def _need_figures(tables, context, expected):
    """The need figures of the module doc: none unless expected names one and the context holds an as-of date and a horizon that
    is not before it."""
    if not any(name.startswith(NEED) for name in expected) or not isinstance(context, Mapping):
        return {}
    as_of, horizon = context.get("asOf"), context.get("horizon")
    try:
        need.days(as_of, horizon)
    except ValueError:
        return {}
    worked_need = need.need(tables, as_of, horizon)
    found = {"need.forecast.baskets": _units(_total(worked_need["forecast"])), "need.open-orders.baskets": _units(_total(worked_need["orders"]))}
    for part, spread in worked_need["parts"].items():
        name = "need.%s" % part.lower()
        if FIGURE_NAME.fullmatch(name + ".units") is None:
            raise ValueError("the part %s does not make a figure name" % part)
        found[name + ".units"] = _units(sum(spread.values(), Fraction(0)))
        for day, units in spread.items():
            found["%s.%s" % (name, day)] = _units(units)
    return found


SUPPLY = "supply."
MINIMUM_DAYS = (21, 14, 7, 0)
ROUNDED = re.compile(r"^supply\.(expires-unused|saves)\.\d+\.(units|value)$|^supply\.[a-z0-9]+\.(short|\d{4}-\d{2}-\d{2}\.(short|stock))$")


def _dollars(value):
    """A money value rounded half up to a whole dollar, as a two-place decimal string."""
    return _money(value.quantize(Decimal(1), rounding=ROUND_HALF_UP))


def _part_figures(found, worked_supply):
    window = worked_supply["days"]
    for part, simulated in worked_supply["parts"].items():
        name = "supply.%s" % part.lower()
        if FIGURE_NAME.fullmatch(name + ".stock") is None:
            raise ValueError("the part %s does not make a figure name" % part)
        found[name + ".stock"] = _units(simulated["stock"])
        found[name + ".on-the-way"] = _units(simulated["onTheWay"])
        found[name + ".on-order"] = _units(simulated["onOrder"])
        found[name + ".short"] = _units(simulated["short"])
        if simulated["shortDays"]:
            found[name + ".first-short-day"] = simulated["shortDays"][0]
        run = None
        for day in reversed(window):
            if simulated["days"][day]["short"] <= 0:
                break
            run = day
        if run is not None:
            found[name + ".short-every-day-from"] = run
        for day, spread in simulated["days"].items():
            found["%s.%s.delivered" % (name, day)] = _units(spread["delivered"])
            found["%s.%s.stock" % (name, day)] = _units(spread["stock"])
            found["%s.%s.short" % (name, day)] = _units(spread["short"])


def _supply_figures(tables, context, expected):
    """The supply figures of the module doc: none unless expected names one and the context holds an as-of date and a horizon that
    is not before it."""
    if not any(name.startswith(SUPPLY) for name in expected) or not isinstance(context, Mapping):
        return {}
    as_of, horizon = context.get("asOf"), context.get("horizon")
    try:
        need.days(as_of, horizon)
    except ValueError:
        return {}
    found = {}
    by_minimum = {minimum: supply.supply(tables, as_of, horizon, minimum) for minimum in MINIMUM_DAYS}
    current = by_minimum[stock.DEFAULT_MINIMUM_DAYS]
    _part_figures(found, current)
    found["supply.short.parts"] = " ".join(current["short"])
    found["supply.covered.parts"] = " ".join(current["covered"])
    covered = current["coveredOnOrder"]
    found["supply.covered.on-order.lines"] = covered["lines"]
    found["supply.covered.on-order.units"] = _units(covered["units"])
    found["supply.covered.on-order.value"] = _money(covered["value"])
    expiring = {minimum: worked_supply["expiresUnused"] for minimum, worked_supply in by_minimum.items()}
    for minimum, total in expiring.items():
        found["supply.expires-unused.%d.units" % minimum] = _units(total["units"])
        found["supply.expires-unused.%d.value" % minimum] = _dollars(total["value"])
    for minimum, saved in supply.savings(expiring, stock.DEFAULT_MINIMUM_DAYS).items():
        found["supply.saves.%d.units" % minimum] = _units(saved["units"])
        found["supply.saves.%d.value" % minimum] = _dollars(saved["value"])
    longest = deliveries.longest_delivery_days(sales.sales_shipments(tables))
    if longest is not None:
        found["supply.store-delivery.longest-days"] = longest
    for minimum in MINIMUM_DAYS:
        left = supply.shelf_life_left(minimum, longest)
        if left is not None:
            found["supply.shelf-life-left.%d" % minimum] = left
    return found


def worked(tables, context, expected):
    """The figures of the decision-order case that expected (the file's {name: value}) states, and nothing for a decision-order
    name it does not know; when expected names a need figure, every need figure of the module doc, those of the parts and days the
    file does not name among them, and the same for the supply figures when it names one. The inputs are echoed, then the answers
    (see the module doc). The decision order reads neither tables nor context; the need and supply figures read both and need a
    valid window in the context."""
    found = {}
    found.update(_need_figures(tables, context, expected))
    found.update(_supply_figures(tables, context, expected))
    as_of = expected.get(AS_OF)
    if not isinstance(as_of, str):
        return found
    found[AS_OF] = as_of
    kinds = _kinds(expected)
    for kind in kinds:
        for name in ("deadline", "money-at-risk"):
            found["decision-order.%s.%s" % (kind, name)] = expected["decision-order.%s.%s" % (kind, name)]
    for place, kind in enumerate(_list(kinds, expected, as_of), 1):
        found["decision-order.%d" % place] = kind
    for kind in kinds:
        found["decision-order.%s.group" % kind] = deadlines.group(expected["decision-order.%s.deadline" % kind], as_of)
    listed = expected.get(STEP_KINDS)
    if isinstance(listed, str):
        found[STEP_KINDS] = listed
        names = listed.split()
        if names and all(name in kinds for name in names):
            for place, kind in enumerate(_list(names, expected, as_of), 1):
                found["decision-order.step-2a.%d" % place] = kind
    return found
