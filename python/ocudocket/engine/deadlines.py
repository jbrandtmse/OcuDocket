"""The order of the decision list (PRD section 4): the deadline groups and the order inside each. The one function that orders the
decisions (AD-4); the server and the tests ask it, and no other file restates the order. It reads no clock: the as-of date is given.

A decision's group is today when its deadline is the as-of date or earlier, this-week when it falls 1 to 7 days after, and later when
it falls further out. The groups come in that order, and today is always the first, empty or not; this-week and later are left out
when they hold no decision. Inside a group the decision with the most money at risk comes first, then the earlier deadline, then the
smaller uid. A deadline is YYYY-MM-DD and money at risk a two-place decimal string; a value of any other form raises ValueError.
"""
import datetime
import re
from decimal import Decimal, InvalidOperation

TODAY = "today"
THIS_WEEK = "this-week"
LATER = "later"
ORDER = (TODAY, THIS_WEEK, LATER)
WEEK_DAYS = 7

DATE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
MONEY = re.compile(r"^-?[0-9]+\.[0-9]{2}$")


def _day(text, what):
    if not isinstance(text, str) or DATE.fullmatch(text) is None:
        raise ValueError("%s %r is not a date YYYY-MM-DD" % (what, text))
    try:
        return datetime.date.fromisoformat(text)
    except ValueError:
        raise ValueError("%s %r is not a calendar date" % (what, text)) from None


def group(deadline, as_of):
    """The id of the group of a deadline on the as-of date: today, this-week or later."""
    days = (_day(deadline, "the deadline") - _day(as_of, "the as-of date")).days
    if days <= 0:
        return TODAY
    if days <= WEEK_DAYS:
        return THIS_WEEK
    return LATER


def _amount(decision):
    text = decision["moneyAtRisk"]
    if not isinstance(text, str) or MONEY.fullmatch(text) is None:
        raise ValueError("the money at risk %r of %s is not a decimal string of two places" % (text, decision["uid"]))
    try:
        return Decimal(text)
    except InvalidOperation:
        raise ValueError("the money at risk %r of %s is not a number" % (text, decision["uid"])) from None


def groups(decisions, as_of):
    """The decisions, each {uid, deadline, moneyAtRisk}, in the order of the list: [{"id": group id, "decisions": [decision]}],
    today first and always, the other groups only when they hold a decision. Inside a group the money at risk comes largest first,
    then the earlier deadline, then the uid."""
    held = {name: [] for name in ORDER}
    for decision in decisions:
        held[group(decision["deadline"], as_of)].append(decision)
    result = []
    for name in ORDER:
        if name == TODAY or held[name]:
            ordered = sorted(held[name], key=lambda one: (-_amount(one), _day(one["deadline"], "the deadline"), one["uid"]))
            result.append({"id": name, "decisions": [dict(one) for one in ordered]})
    return result
