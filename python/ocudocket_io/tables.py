"""The tables reader: the instance's product tables, by the same manifest.

A table that the engine reads has an entry in COLUMNS: it is read through those columns only and every row comes back under the CSV
headers, the keys of the CSV reader, with a NULL as "" (the CSV reader's empty cell). Every other table is read whole, under the
instance's own column names, as the query gives them. In both forms a value is the text the instance gives (a number such as 230.0
keeps its fraction, so a figure compares it as a decimal), and the rows are in the instance's order, which is not always the CSV
files' order. A mapped header that the dataset files do not carry (OPTIONAL: the purchase order line's two requested dates and the supply shipment's chased time) is a
column of the instance that the loader leaves NULL: the CSV reader's rows lack the header and the agreement reads it as an empty
cell; a missing header of any other mapped column is an error. The shipment's ChasedTime (the custom attribute ocuChasedTime, which
only the executor writes after the load) is the same: the dataset files carry no such header, and the instance holds it NULL until
a plan sets it (the Approve of a short today decision, or a chase job's). The reader's agreement with the CSV reader is proved by
ocudocket_io.agreement (AD-21).
"""
from ocudocket_io.manifest import TABLE

CHUNK = 1000000

OPTIONAL = {"SC_Data.PurchaseOrderLine": ("RequestShipDate", "RequestedDeliveryDate"), "SC_Data.SupplyShipment": ("ChasedTime",)}

COLUMNS = {
    "SC_Data.ProductInventory": {"uid": "id", "productId": "ProductId", "quantity": "Quantity", "expirationDate": "ExpirationDate"},
    "SC_Data.PurchaseOrder": {
        "uid": "ID",
        "orderStatus": "Status",
        "orderPlacedDate": "PlacedDate",
        "requestedDeliveryDate": "RequestedDeliveryDate",
        "supplierId": "SupplierId",
        "requestedShipDate": "RequestShipDate",
    },
    "SC_Data.PurchaseOrderLine": {
        "uid": "ID",
        "purchaseOrderId": "OrderId",
        "productId": "ProductId",
        "quantity": "Quantity",
        "value": "Value",
        "status": "Status",
        "requestedShipDate": "RequestShipDate",
        "requestedDeliveryDate": "RequestedDeliveryDate",
    },
    "SC_Data.Supplier": {"uid": "ID", "name": "Name"},
    "SC_Data.Product": {"uid": "ID", "name": "Name", "productCategory": "Category"},
    "SC_Data.SupplyShipment": {
        "uid": "ID",
        "supplierId": "SupplierId",
        "status": "Status",
        "actualShipDate": "ShipDate",
        "actualTimeOfArrival": "DeliveryDate",
        "requestedTimeOfArrival": "RequestedDeliveryDate",
        "ocuChasedTime": "ChasedTime",
    },
    "SC_Data.SalesOrder": {"uid": "ID", "orderStatus": "Status", "requestedShipDate": "RequestShipDate", "customerId": "CustomerId"},
    "SC_Data.Customer": {"uid": "ID", "name": "Name"},
    "SC_Data.SalesOrderLine": {"uid": "ID", "salesOrderId": "OrderId", "productId": "ProductId", "quantity": "Quantity", "value": "Value"},
    "SC_Data.SalesShipmentLine": {"uid": "ID", "salesOrderLineId": "OrderLineId", "quantityShipped": "Quantity"},
    "SC_Data.SupplyShipmentLine": {
        "uid": "ID",
        "supplyShipmentId": "ShipmentId",
        "purchaseOrderLineId": "OrderLineId",
        "productId": "ProductId",
        "quantityShipped": "Quantity",
    },
    "SC_Data.SalesShipment": {"uid": "ID", "actualShipDate": "ShipDate", "actualTimeOfArrival": "DeliveryDate"},
    "SC_Data.DemandPlan": {"uid": "ID", "productId": "Product", "startDate": "StartDate", "timeFrameDays": "PeriodLength", "quantity": "Quantity"},
    "SC_Data.BOM": {"uid": "bomid", "productId": "ProductId", "itemId": "ItemId", "quantity": "Quantity", "isAlternate": "IsAlternate"},
}


def _iris_query(sql):
    """Runs the statement in the instance and returns its rows as dicts of column name to text, None for NULL."""
    import iris

    result = iris.sql.exec(sql)
    metadata = result.ResultSet._GetMetadata()
    names = [metadata.columns.GetAt(index + 1).colName for index in range(metadata.columnCount)]
    return [{name: (None if value is None else str(value)) for name, value in zip(names, row)} for row in result]


def _statement(table):
    if table in COLUMNS:
        return "SELECT %s FROM %s" % (", ".join(COLUMNS[table]), table)
    return "SELECT * FROM " + table


def _rows(table, rows):
    if table not in COLUMNS:
        return [dict(row) for row in rows]
    return [{header: ("" if row[column] is None else row[column]) for column, header in COLUMNS[table].items()} for row in rows]


def lists_rows(table):
    """The rows of one table as the instance's own reader gives them to the lists read: the rows of the table's statement
    (_statement), as dicts of column name to text, a NULL as "" as the SQL reader's iris.sql.exec gives it, so that a plug-in is
    given the same cells by both readers. Python sends only the table name to OcuDocket.Flow.Lists.TableRows, which holds one
    constant statement for each table and writes the rows as JSON (a NULL as null) into a stream, read here in chunks of CHUNK
    characters. A name that is not a table of the product's data schema is refused first."""
    import json

    import iris

    if TABLE.fullmatch(table) is None:
        raise ValueError("The table name %r is not a table of the product's data schema." % table)
    stream = iris.cls("OcuDocket.Flow.Lists").TableRows(table)
    stream.Rewind()
    parts = []
    while not stream.AtEnd:
        parts.append(stream.Read(CHUNK))
    return [{name: ("" if value is None else value) for name, value in row.items()} for row in json.loads("".join(parts))]


def read(manifest, query=None, table_rows=None):
    """{table: [row dict]} for every table of the manifest, in the manifest's order. query(sql) returns a list of row dicts;
    its default runs the statement in the instance. A table of COLUMNS is read through its columns and its rows come back under
    the CSV headers with a NULL as ""; any other table is read with SELECT * and its rows keep the instance's column names. A
    table name that is not SC_Data.<name> is refused before any statement runs. When table_rows is given, each table's rows come
    from table_rows(table), which is given the table name only and returns the rows of the table's statement (_statement); no
    statement is built or run, and the rows are shaped as query's are."""
    tables = [entry["table"] for entry in manifest["files"]]
    for table in tables:
        if TABLE.fullmatch(table) is None:
            raise ValueError("The table name %r is not a table of the product's data schema." % table)
    if table_rows is not None:
        return {table: _rows(table, table_rows(table)) for table in tables}
    run = query if query is not None else _iris_query
    return {table: _rows(table, run(_statement(table))) for table in tables}
