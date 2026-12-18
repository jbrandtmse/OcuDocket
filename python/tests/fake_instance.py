"""Tier 1 helper: a fake instance query made by inverting tables.COLUMNS over the CSV reader's rows. A mapped table answers its
SELECT with the instance's column names and None for an empty cell and for an OPTIONAL header the CSV row lacks; any other table answers SELECT * with the CSV rows as they are."""
from ocudocket_io import tables


def inverted_query(csv_read, statements=None, change=None):
    """query(sql) for tables.read. statements, when given, collects each statement. change(table, rows), when given, may alter
    the instance rows of a table after the inversion (rows are fresh dicts)."""

    def query(sql):
        if statements is not None:
            statements.append(sql)
        table = sql.rsplit(" ", 1)[1]
        if table in tables.COLUMNS:
            rows = [
                {column: ((row.get(header) if header in tables.OPTIONAL.get(table, ()) else row[header]) or None) for column, header in tables.COLUMNS[table].items()}
                for row in csv_read[table]
            ]
        else:
            rows = [dict(row) for row in csv_read[table]]
        if change is not None:
            change(table, rows)
        return rows

    return query
