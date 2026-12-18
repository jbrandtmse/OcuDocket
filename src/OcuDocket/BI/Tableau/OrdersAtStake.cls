/// The view OcuDocket_BI_Tableau.OrdersAtStake: one row for each pair of a supplier and a sales order that a late shipment of the
/// supplier holds up, with the order's customer and requested ship date. It reads OcuDocket_BI_Tableau.LateShipments (so "late"
/// is defined once), SC_Data.SupplyShipmentLine, SC_Data.BOM, SC_Data.SalesOrderLine, SC_Data.SalesOrder and
/// SC_Data.SalesShipmentLine, and writes nothing.
///
/// A sales order is at stake for a supplier when all of these hold:
/// <ul>
/// <li>A late shipment of the supplier has a line for a part, and a row of the bill of materials that is not alternate (an empty
/// flag is not alternate) puts the part in a basket.</li>
/// <li>The order has an unshipped line of that basket. This is the engine's rule (python/ocudocket/engine/sales.py, AR-31): the
/// order's status is exactly Open or PartialShip, and no sales shipment line of quantity above 0 ships the line. A shipment line
/// of quantity 0 counts nowhere.</li>
/// <li>The order's requested ship date (the date part) is on or after the shipment's requested arrival date and before its actual
/// arrival date: the part was due in time for the order, and it arrived after the order was due to ship.</li>
/// </ul>
/// A late shipment with no requested arrival date, and an order with no requested ship date, hold up nothing. A pair is listed
/// once however many shipments, parts and lines link it.
///
/// Every string column is selected through %EXACT, so that a GROUP BY over it gives the stored value and not its upper-case
/// collation.
Class OcuDocket.BI.Tableau.OrdersAtStake [ ClassType = view, CompileAfter = OcuDocket.BI.Tableau.LateShipments, DdlAllowed, Not ProcedureBlock, Owner = {_SYSTEM}, SqlTableName = OrdersAtStake, ViewQuery = { SELECT DISTINCT %EXACT(late.SupplierId) AS SupplierId, %EXACT(late.SupplierName) AS SupplierName, %EXACT(so.uid) AS SalesOrderId, %EXACT(so.customerId) AS CustomerId, CAST(SUBSTRING(so.requestedShipDate, 1, 10) AS DATE) AS RequestedShipDate FROM OcuDocket_BI_Tableau.LateShipments late JOIN SC_Data.SupplyShipmentLine sl ON sl.supplyShipmentId = late.ShipmentId JOIN SC_Data.BOM bom ON bom.itemId = sl.productId AND (bom.isAlternate IS NULL OR bom.isAlternate = 0) JOIN SC_Data.SalesOrderLine ol ON ol.productId = bom.productId JOIN SC_Data.SalesOrder so ON so.uid = ol.salesOrderId WHERE %EXACT(so.orderStatus) IN ('Open', 'PartialShip') AND NOT EXISTS (SELECT 1 FROM SC_Data.SalesShipmentLine ssl WHERE ssl.salesOrderLineId = ol.uid AND ssl.quantityShipped > 0) AND late.ExpectedDate <= CAST(SUBSTRING(so.requestedShipDate, 1, 10) AS DATE) AND CAST(SUBSTRING(so.requestedShipDate, 1, 10) AS DATE) < late.ActualDate } ]
{
}
