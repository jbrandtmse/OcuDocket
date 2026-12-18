"""The recompute: the one Python call of the change item's recompute. It scans the plug-ins that are on and, when there is one,
reads the tables of the dataset's manifest and the stored readings, then asks every listed plug-in for its candidates
(plugins.detect) and names the parts that break the one-price rule, which detect set aside (plugins.unpriced). It reads no clock,
writes nothing and keeps nothing: the candidate writer (OcuDocket.Flow.CandidateWriter) does the match and the writing.
"""
import json
import re

from ocudocket import items, plugins
from ocudocket_io import manifest as manifest_module
from ocudocket_io import tables as tables_module

COLUMN = re.compile(r"^[A-Za-z][A-Za-z0-9]*$")


def _readings(readings, run=None, table_rows=None):
    """The stored readings as a list of row dicts of text, a NULL being "", or None when readings is None. readings is
    {"table": "SC_Data.<Name>", "columns": [name, ...]}; a table or a column name that does not fit is refused before any
    statement runs or any row is read. The rows come from run(sql), the one SELECT of the declared columns, or, when table_rows
    is given, from table_rows(table) (the table name only), of which only the declared columns are kept."""
    if readings is None:
        return None
    table = readings.get("table") if isinstance(readings, dict) else None
    columns = readings.get("columns") if isinstance(readings, dict) else None
    if not isinstance(table, str) or manifest_module.TABLE.fullmatch(table) is None:
        raise ValueError("The readings table %r is not a table of the product's data schema." % (table,))
    if not isinstance(columns, list) or not columns or any(not isinstance(name, str) or COLUMN.fullmatch(name) is None for name in columns):
        raise ValueError("The readings columns %r are not letters and digits that start with a letter." % (columns,))
    if table_rows is not None:
        rows = table_rows(table)
    else:
        rows = run("SELECT %s FROM %s" % (", ".join(columns), table))
    return [{name: ("" if row[name] is None else str(row[name])) for name in columns} for row in rows]


def run(dataset_folder, steps, context, readings=None, query=None, groups=plugins.GROUPS):
    """{"ran": [{group, id, step}], "candidates": [{kind, group, subject, uid, fields}], "skipped": [{part, reason}]}: the plug-ins
    that are on (the scan of steps), what their detect(tables, context, readings) returned (plugins.detect) and the parts that
    break the one-price rule, which detect set aside (plugins.unpriced; [] when none does). With no plug-in on it returns at once and
    runs no statement. Otherwise it reads, when readings is not None, the one SELECT of the readings (see _readings: a name that
    does not fit is refused before any statement), then the tables of the manifest in dataset_folder (tables.read), both through
    query (default: the instance), and calls the plug-ins once."""
    listed = plugins.scan(steps, groups)
    if not listed:
        return {"ran": [], "candidates": [], "skipped": []}
    run_query = query if query is not None else tables_module._iris_query
    stored = _readings(readings, run_query)
    tables = tables_module.read(manifest_module.load(dataset_folder), run_query)
    return {"ran": listed, "candidates": plugins.detect(listed, tables, context, stored, groups), "skipped": plugins.unpriced(tables)}


def rows(dataset_folder, steps, context, readings, kind, subject, table_rows=None, groups=plugins.GROUPS):
    """{"found": bool, "rows": the rows of the candidate or None}: the rows (items.rows) of the candidate with the subject that the
    one listed kinds or jobs plug-in with the id kind returns now. Only that plug-in runs (the scan of steps keeps the one
    whose id is kind): with none, the answer is {"found": False, "rows": None} and nothing is read. Otherwise the readings
    (when readings is not None) and the tables of the manifest in dataset_folder are read through table_rows(table), by table name
    only (default: tables.lists_rows, the instance's reader through OcuDocket.Flow.Lists), the plug-in is asked once, and a
    subject it no longer returns is {"found": False, "rows": None}. A plug-in breach raises PluginError, and a candidate that breaks
    the interface of ocudocket.items raises ValueError that names its uid. It reads no clock, writes nothing and keeps nothing."""
    listed = [item for item in plugins.scan(steps, groups) if item["id"] == kind and item["group"] in items.GROUPS]
    if not listed:
        return {"found": False, "rows": None}
    reader = table_rows if table_rows is not None else tables_module.lists_rows
    stored = _readings(readings, table_rows=reader)
    tables = tables_module.read(manifest_module.load(dataset_folder), table_rows=reader)
    candidate = plugins.candidate(listed[0], tables, context, stored, subject, groups)
    if candidate is None:
        return {"found": False, "rows": None}
    return {"found": True, "rows": items.rows(kind, listed[0]["group"], candidate)}


def plan(dataset_folder, steps, context, readings, kind, subject, option, query=None, groups=plugins.GROUPS):
    """{"found": bool, "amount": the option's stored amount or None, "plan": the plan or None}: the plan (plugins.plan) of the
    option of the candidate with the subject that the one listed kinds or jobs plug-in with the id kind returns now. Only that
    plug-in runs (the scan of steps keeps the one whose id is kind): with none, the answer is not found and nothing is read.
    Otherwise it reads the readings (when readings is not None) and the tables of the manifest in dataset_folder through query
    (default: the instance, as run does) and asks the plug-in once. A subject it no longer returns is not found. amount is the
    amount that the stored detail of the candidate gives the option (a two-place decimal string, or None for an option or a job
    that has none), so the caller can compare it with the amount the reader was shown. option is the id of the option of a
    decision, or None for a job; an option the candidate does not list raises PluginError, as plugins.plan does. A plug-in breach
    raises PluginError, and a candidate that breaks the interface of ocudocket.items raises PluginError naming the module. It
    reads no clock, writes nothing and keeps nothing."""
    listed = [item for item in plugins.scan(steps, groups) if item["id"] == kind and item["group"] in items.GROUPS]
    if not listed:
        return {"found": False, "amount": None, "plan": None}
    run_query = query if query is not None else tables_module._iris_query
    stored = _readings(readings, run_query)
    tables = tables_module.read(manifest_module.load(dataset_folder), run_query)
    found = [each for each in plugins.detect(listed[:1], tables, context, stored, groups) if each["subject"] == subject]
    if not found:
        return {"found": False, "amount": None, "plan": None}
    detail = json.loads(found[0]["fields"]["detail"])
    amount = detail.get("amount")
    for listed_option in detail.get("options", []):
        if listed_option.get("id") == option:
            amount = listed_option.get("amount")
    return {"found": True, "amount": amount, "plan": plugins.plan(listed[0], tables, context, found[0], option, groups)}
