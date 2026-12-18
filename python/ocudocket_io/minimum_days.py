"""The minimum-days choices' adapter: the four values of the minimum days, each with what it saves and the shelf life it leaves for
stores, as the step 2a engine works them. It works no figure of its own: it asks ocudocket.engine.figures_2a.worked, the engine
owner's one public function, for the supply figures and maps them. The saves are compared with the contest's rule
(stock.DEFAULT_MINIMUM_DAYS), so the four values do not change when the setting does. The sentences and the figures' text are the
server's (OcuDocket.Text); nothing is formatted here.
"""
from ocudocket.engine import figures_2a, stock
from ocudocket_io import manifest as manifest_module
from ocudocket_io import tables as tables_module

# Any one name of the supply figures asks worked() for all of them: the saves and the shelf life of each of the four values.
SWITCH = {"supply.saves.14.units": None}


def choices(tables, context):
    """[{"days": int, "saves": {"units": int, "value": "d.dd"} or None, "shelfLeft": int or None}] in the order of
    figures_2a.MINIMUM_DAYS. saves is None for the days of the rule itself (stock.DEFAULT_MINIMUM_DAYS), and shelfLeft is None when
    the dataset records no delivery. tables is {table: [row]} under the engine's headers and context is the plain context ({asOf,
    horizon, ...}). A figure the engine does not give (no horizon, an as-of date after it) raises ValueError."""
    found = figures_2a.worked(tables, context, dict(SWITCH))
    result = []
    for days in figures_2a.MINIMUM_DAYS:
        saves = None
        if days != stock.DEFAULT_MINIMUM_DAYS:
            units = found.get("supply.saves.%d.units" % days)
            value = found.get("supply.saves.%d.value" % days)
            if units is None or value is None:
                raise ValueError("the engine gave no saves figure for %d days" % days)
            saves = {"units": units, "value": value}
        result.append({"days": days, "saves": saves, "shelfLeft": found.get("supply.shelf-life-left.%d" % days)})
    return result


def instance_choices(dataset_folder, context, table_rows=None):
    """choices for the instance's tables: the tables of the manifest in dataset_folder are read through table_rows(table), by table
    name only (default: tables.lists_rows, the instance's reader through OcuDocket.Flow.Lists)."""
    reader = table_rows if table_rows is not None else tables_module.lists_rows
    tables = tables_module.read(manifest_module.load(dataset_folder), table_rows=reader)
    return choices(tables, context)
