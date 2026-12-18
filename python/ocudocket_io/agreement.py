"""The proof that the two readers agree (AD-21): the CSV reader over the dataset's files and the tables reader over the instance's
tables give the engine the same rows and the same figures.

differences works both readers over one dataset and returns {dates, engines, compared, differences}. It compares every cell of the
tables of tables.COLUMNS, row by row, with the rows matched by the header that uid maps to (expected.same, so 230 and 230.0 are one
number and an empty cell equals an empty cell, and a date equals the same date at midnight), and then, for each engine of
expected.ENGINES (step 1's, step 2a's and step 3's) and each as-of folder under expected_folder/<dataset>/ that holds the engine's
file, every figure that the engine's worked gives over either reader, with the manifest's horizon in the context (the need and
supply figures of step 2a, the order-by figures of step 3), each compared exactly (expected.same, never check's rounding allowance). A difference is plain text that names the table,
the header and the key, or the date and the figure. A header that tables.OPTIONAL names and the dataset's files do not carry reads
as an empty cell from the CSV reader. No difference means the readers agree.
"""
import os

from ocudocket.engine import figures as engine_figures
from ocudocket_io import csv_files, expected
from ocudocket_io import manifest as manifest_module
from ocudocket_io import recompute
from ocudocket_io import tables as tables_module


MIDNIGHT = " 00:00:00"


def _same_cell(left, right):
    """Whether two cells are one value: expected.same, or a date (YYYY-MM-DD) against the same date at midnight, which is how the
    instance writes a date-only value of a date and time column. Any other time of day is a difference."""
    if expected.same(left, right):
        return True
    for date_only, stamped in ((left, right), (right, left)):
        if len(date_only) == 10 and stamped == date_only + MIDNIGHT:
            return True
    return False


def _by_key(rows, header):
    return {row[header]: row for row in rows}


def _cells(table, csv_rows, instance_rows, found):
    """Compares the rows of one mapped table: counts each cell and adds a text to found differences for each difference."""
    header = tables_module.COLUMNS[table]["uid"]
    csv_keyed, instance_keyed = _by_key(csv_rows, header), _by_key(instance_rows, header)
    if len(csv_rows) != len(instance_rows) or len(csv_keyed) != len(csv_rows) or len(instance_keyed) != len(instance_rows):
        found["differences"].append("%s: the CSV reader gives %d rows and the tables reader %d" % (table, len(csv_rows), len(instance_rows)))
    for key, row in csv_keyed.items():
        other = instance_keyed.get(key)
        if other is None:
            found["differences"].append("%s %s=%s: the tables reader has no such row" % (table, header, key))
            continue
        for name in tables_module.COLUMNS[table].values():
            found["compared"] += 1
            mine = row.get(name, "") if name in tables_module.OPTIONAL.get(table, ()) else row[name]
            if not _same_cell(mine, other[name]):
                found["differences"].append("%s %s of %s=%s: the CSV reader gives %r and the tables reader %r" % (table, name, header, key, mine, other[name]))
    for key in instance_keyed:
        if key not in csv_keyed:
            found["differences"].append("%s %s=%s: the CSV reader has no such row" % (table, header, key))


def _dates(expected_folder, dataset, owner):
    """The as-of dates under expected_folder/<dataset>/ whose folder holds the file of the engine owner, in date order."""
    base = os.path.join(expected_folder, dataset)
    names = sorted(name for name in os.listdir(base) if os.path.isdir(os.path.join(base, name))) if os.path.isdir(base) else []
    return [name for name in names if expected.DATE.fullmatch(name) and os.path.exists(os.path.join(base, name, owner + ".json"))]


def _figures(csv_tables, instance_tables, expected_folder, dataset, horizon, found):
    """Works the figures of every engine (expected.ENGINES) for each as-of date whose folder holds the engine's file, over both
    readers and adds the differences. found["engines"] gets {owner: [dates compared]}: a date where neither reader works a figure
    of the file, or the tables reader cannot work them, is not listed. A row the tables reader lacks a cell of (KeyError) is a
    difference, like a value it cannot work."""
    for engine in expected.ENGINES:
        compared = found["engines"][engine.OWNER] = []
        for as_of in _dates(expected_folder, dataset, engine.OWNER):
            given = expected.read(expected_folder, dataset, as_of, [engine.OWNER])[0]["figures"]
            context = {"asOf": as_of, "horizon": horizon}
            left = engine.worked(csv_tables, context, given)
            try:
                right = engine.worked(instance_tables, context, given)
            except (ArithmeticError, KeyError, ValueError) as error:
                found["differences"].append("%s: the figures cannot be worked over the tables reader (%s)" % (as_of, error))
                continue
            names = list(left) + [name for name in right if name not in left]
            if names:
                compared.append(as_of)
            for name in names:
                found["compared"] += 1
                if not expected.same(left.get(name), right.get(name)):
                    found["differences"].append(
                        "%s %s: the CSV reader gives %s and the tables reader %s" % (as_of, name, left.get(name), right.get(name))
                    )


def differences(dataset_folder, files_folder, expected_folder, dataset, query=None):
    """{dates, engines, compared, differences}: dates are the as-of dates whose folder holds the step 1 engine's file, engines is
    {owner: [as-of dates whose figures were compared]} for every engine of expected.ENGINES (the step 1, step 2a and step 3 engines), compared counts the cells
    and figures compared and differences is a list of plain texts, empty when the readers agree. dataset_folder holds the
    manifest, files_folder the CSV files, expected_folder the expected/ folder and query is as tables.read takes it."""
    csv_tables = csv_files.read(dataset_folder, files_folder)
    manifest = manifest_module.load(dataset_folder)
    instance_tables = tables_module.read(manifest, query)
    found = {"dates": _dates(expected_folder, dataset, engine_figures.OWNER), "engines": {}, "compared": 0, "differences": []}
    for table in tables_module.COLUMNS:
        if table in csv_tables and table in instance_tables:
            _cells(table, csv_tables[table], instance_tables[table], found)
    _figures(csv_tables, instance_tables, expected_folder, dataset, manifest["horizon"], found)
    return found


def _same_rows(name, sql_rows, lists_rows, found):
    """Compares two lists of row dicts row by row, in the order each gives, every cell with _same_cell, a NULL (None) differing
    from any text, and adds a text to found["differences"] for each difference."""
    if len(sql_rows) != len(lists_rows):
        found["differences"].append("%s: the SQL reader gives %d rows and the lists reader %d" % (name, len(sql_rows), len(lists_rows)))
    for place, (left, right) in enumerate(zip(sql_rows, lists_rows), 1):
        if list(left) != list(right):
            found["differences"].append("%s row %d: the SQL reader gives the columns %s and the lists reader %s" % (name, place, list(left), list(right)))
            continue
        for column in left:
            if (left[column] is None) != (right[column] is None) or not _same_cell(_text(left[column]), _text(right[column])):
                found["differences"].append("%s row %d %s: the SQL reader gives %r and the lists reader %r" % (name, place, column, left[column], right[column]))


def _text(value):
    return "" if value is None else str(value)


def lists_differences(dataset_folder, readings=None):
    """{tables, rows, differences}: every table of the manifest in dataset_folder, and the stored readings when readings is
    given, read through the SQL reader (tables.read, recompute._readings with the instance's query) and through the lists reader
    (table_rows=tables.lists_rows, the constant statements of OcuDocket.Flow.Lists), and compared row by row in the order each
    gives, every cell with _same_cell and a NULL (None) differing from any text. tables counts the tables compared (the readings
    table included), rows the rows of the SQL reader, and differences is a list of plain texts, empty when the two readers agree.
    It needs the instance."""
    found = {"tables": 0, "rows": 0, "differences": []}
    manifest = manifest_module.load(dataset_folder)
    sql_tables = tables_module.read(manifest)
    list_tables = tables_module.read(manifest, table_rows=tables_module.lists_rows)
    for table, sql_rows in sql_tables.items():
        found["tables"] += 1
        found["rows"] += len(sql_rows)
        _same_rows(table, sql_rows, list_tables[table], found)
    if readings is not None:
        sql_readings = recompute._readings(readings, tables_module._iris_query)
        list_readings = recompute._readings(readings, table_rows=tables_module.lists_rows)
        found["tables"] += 1
        found["rows"] += len(sql_readings)
        _same_rows(readings["table"], sql_readings, list_readings, found)
    return found
