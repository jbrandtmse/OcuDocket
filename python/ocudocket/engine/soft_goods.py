"""Step soft-goods: the shippable stock of the soft goods categories on the as-of date, in units and dollars, by category and in total.

The module is pure: it reads no clock, file, network or environment value; the as-of date, the categories and the minimum days
come from the context. It owns the quantity "the shippable stock of a set of categories" (AD-4) and takes the lots, the prices and
the can-ship rule from ocudocket.engine.stock alone: the stock is stock.shippable_stock of the lots of each category's parts at the
minimum days, so a lot ships only if it expires after the as-of date plus the minimum days.

The context's settings are text. settings["soft-goods-categories"] is the category names joined by commas, in the order the figure
states them; a category is a SC_Data.Product category as the product holds it. settings["minimum-days"] is a whole number of days;
without it the default of stock applies. soft_goods returns plain data only:

  {units, value, groups: [{name, units, value}]}

units is a whole number (an integer) and value a Decimal of two places, half up. A group is one category, in the setting's order;
a category that no product has is a group of 0 units and 0.00. The total is worked over the union of the categories' lots, not
summed from the groups' rounded values. A lot of a part that no product row names counts in no category. The figure names no place
in the warehouse and no cost.
"""
import re
from decimal import Decimal

from ocudocket.engine import figures as first_figures
from ocudocket.engine import stock

STEP = "soft-goods"
SETTING = "soft-goods-categories"
MINIMUM = "minimum-days"
PRODUCT = "SC_Data.Product"
TABLES = (stock.INVENTORY, stock.ORDER_LINES, PRODUCT)

WHOLE = re.compile(r"[0-9]+")


def categories(context):
    """The category names of the context's settings, in order. A missing or empty setting, a blank piece or a repeated name raises
    ValueError naming the setting."""
    settings = (context or {}).get("settings") or {}
    text = settings.get(SETTING)
    if not isinstance(text, str) or text.strip() == "":
        raise ValueError("the setting %s is missing or empty" % SETTING)
    names = [piece.strip() for piece in text.split(",")]
    if "" in names:
        raise ValueError("the setting %s has a blank category: %r" % (SETTING, text))
    if len(set(names)) != len(names):
        raise ValueError("the setting %s names a category more than once: %r" % (SETTING, text))
    return names


def _minimum(context):
    """The minimum days of the context's settings: the default when the setting is missing; a text that is not a whole number of
    days raises ValueError naming the setting."""
    settings = (context or {}).get("settings") or {}
    if MINIMUM not in settings:
        return stock.DEFAULT_MINIMUM_DAYS
    text = settings[MINIMUM]
    if not isinstance(text, str) or WHOLE.fullmatch(text.strip()) is None:
        raise ValueError("the setting %s is not a whole number of days: %r" % (MINIMUM, text))
    return int(text.strip())


def _figure(total):
    """The units and the value of a stock total by the rules of the engine's figures: a whole number of units (a fraction raises
    ValueError) and money to two places, half up, as a Decimal."""
    return {"units": first_figures._count(total["units"]), "value": Decimal(first_figures._money(total["value"]))}


def soft_goods(tables, context):
    """{units, value, groups: [{name, units, value}]}: the shippable stock on context["asOf"] of the categories of the context's
    settings (see the module's description). A part with two prices or a lot with no price, a lot that cannot be read, a total that
    is not a whole number of units, and a bad setting raise ValueError."""
    names = categories(context)
    minimum = _minimum(context)
    as_of = context["asOf"]
    lots = stock.inventory_lots(tables)
    prices = stock.unit_prices(tables)
    category_of = {row["ID"]: row["Category"] for row in tables[PRODUCT]}
    wanted = set(names)
    union = [lot for lot in lots if category_of.get(lot["part"]) in wanted]
    groups = []
    for name in names:
        own = [lot for lot in union if category_of[lot["part"]] == name]
        groups.append(dict(name=name, **_figure(stock.shippable_stock(own, prices, as_of, minimum))))
    total = _figure(stock.shippable_stock(union, prices, as_of, minimum))
    return {"units": total["units"], "value": total["value"], "groups": groups}


def _slug(name):
    """The figure-name part of a category: lowercase, each run of characters other than letters and digits written as one hyphen."""
    return re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")


def figures(tables, context):
    """The reference figures of the expected file soft-goods.json: soft-goods.units, soft-goods.value, then
    soft-goods.<category>.units and .value for each category in the setting's order. The units are integers and a value is a
    two-place decimal string. A category that does not make a figure name, or two that make one, raises ValueError."""
    worked = soft_goods(tables, context)
    found = {"soft-goods.units": worked["units"], "soft-goods.value": format(worked["value"], "f")}
    seen = {}
    for group in worked["groups"]:
        slug = _slug(group["name"])
        if first_figures.FIGURE_NAME.fullmatch("soft-goods.%s.units" % slug) is None:
            raise ValueError("the category %r does not make a figure name" % group["name"])
        if slug in seen:
            raise ValueError("the categories %r and %r make one figure name, %s" % (seen[slug], group["name"], slug))
        seen[slug] = group["name"]
        found["soft-goods.%s.units" % slug] = group["units"]
        found["soft-goods.%s.value" % slug] = format(group["value"], "f")
    return found
