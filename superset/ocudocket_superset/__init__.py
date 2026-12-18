"""OcuDocket's Superset engine spec for InterSystems IRIS.

Superset 6.1 ships no engine spec for IRIS, and the community package does not load on it. This spec is registered as
`iris` through the `superset.db_engine_specs` entry point. It promises:

- a row limit is applied by the dialect (`SELECT TOP n`), never as a trailing `LIMIT`, which IRIS 2026.1 refuses on a
  grouped query that also has ORDER BY;
- the ORDER BY of a chart query is kept next to that TOP, so that a ranked chart sorts before the limit applies: sqlalchemy-iris
  0.18.1 leaves the ORDER BY out of a query that has a limit, and this module puts it back, in a subquery too (Superset ranks a
  chart's series for its series limit in a subquery with TOP, which IRIS accepts with an ORDER BY);
- an alias may be used in ORDER BY;
- a time-range filter (TEMPORAL_RANGE) on a DATE or a %DateTime column is written with Superset's default literal
  ('YYYY-MM-DD HH:MM:SS.ffffff', used because the spec defines no convert_dttm): IRIS accepts it and the counts equal the instance's
  own for a month and for a day (measured on a stack, Story 8.6), so the spec defines no literal of its own;
- the time grains none, day, week, month and year; a week starts on Monday whatever the instance's first-day-of-week
  setting, because the expression counts whole weeks from 1900-01-01, a Monday, and never asks IRIS for the day of the week (it
  also avoids MOD, which Superset's SQL parser reads as an operator).
"""
from sqlalchemy_iris.base import IRISCompiler
from superset.db_engine_specs.base import BaseEngineSpec, LimitMethod

_dialect_order_by_clause = IRISCompiler.order_by_clause


def _order_by_clause_with_top(self, select, **kw):
    """The dialect's ORDER BY, and, when the dialect left it out because the query has a limit written as TOP, that ORDER BY."""
    text = _dialect_order_by_clause(self, select, **kw)
    if text or select._offset_clause is not None or not self._use_top(select):
        return text
    ordering = self.process(select._order_by_clause, **kw)
    return " ORDER BY " + ordering if ordering else ""


if not getattr(IRISCompiler.order_by_clause, "ocudocket_keeps_order_by", False):
    _order_by_clause_with_top.ocudocket_keeps_order_by = True
    IRISCompiler.order_by_clause = _order_by_clause_with_top


class IRISEngineSpec(BaseEngineSpec):
    engine = "iris"
    engine_name = "InterSystems IRIS"
    limit_method = LimitMethod.FORCE_LIMIT
    allows_alias_in_orderby = True

    _time_grain_expressions = {
        None: "{col}",
        "P1D": "CAST({col} AS DATE)",
        "P1W": "DATEADD('dd', 7 * FLOOR(DATEDIFF('dd', '1900-01-01', {col}) / 7), '1900-01-01')",
        "P1M": "DATEADD('dd', 1 - DATEPART('dd', {col}), CAST({col} AS DATE))",
        "P1Y": "DATEADD('dd', 1 - DATEPART('dy', {col}), CAST({col} AS DATE))",
    }
