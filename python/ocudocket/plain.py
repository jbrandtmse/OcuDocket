"""The boundary conversion: what a result looks like when it crosses to ObjectScript.

Money and quantities are Decimal inside the rules and cross as decimal strings, so that nothing is rounded on the way. A float
never crosses: it is an error that names the function.
"""
from decimal import Decimal


class PlainError(Exception):
    """A value cannot cross the boundary as plain data."""


def to_plain(value, where):
    """The value as plain data: None, bool, int and str unchanged; Decimal as a decimal string; lists and tuples as lists;
    dicts with string keys as dicts. Anything else, a float included, raises PlainError naming where."""
    if value is None or isinstance(value, (bool, int, str)):
        return value
    if isinstance(value, Decimal):
        if not value.is_finite():
            raise PlainError("%s returned %s, which is not a number that can cross the bridge." % (where, value))
        return format(value, "f")
    if isinstance(value, (list, tuple)):
        return [to_plain(item, where) for item in value]
    if isinstance(value, dict):
        plain = {}
        for key, item in value.items():
            if not isinstance(key, str):
                raise PlainError("%s returned a dict with a key that is not a string (%s)." % (where, type(key).__name__))
            plain[key] = to_plain(item, where)
        return plain
    raise PlainError("%s returned a %s, and only decimals, integers, booleans, strings, lists and dicts cross the bridge." % (where, type(value).__name__))
