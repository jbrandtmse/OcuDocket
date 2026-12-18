/// The view OcuDocket_BI_Tableau.LateShipments: one row for each late supplier shipment, with its supplier, its shipment, the
/// date it was due, the date it arrived and the whole days between the two dates. It reads SC_Data.SupplyShipment and
/// SC_Data.Supplier and writes nothing.
///
/// The rule is the on-time KPI's lateness (OcuDocket.BI.OnTime, Timeliness equal to Late). A shipment is late when an arrival is
/// recorded and either no requested arrival is recorded, or the date part of the arrival is after the date part of the requested
/// arrival. A time of day never makes a shipment late. A shipment with no requested arrival is late with no due date and no days
/// late. For each supplier, the rows are the delivered shipments less the on-time ones that the KPI counts. Neither the clock, the
/// as-of date nor the product's delay-hours column is read: the view depends on the shipment's own date fields.
///
/// SupplierName is the supplier's name, or its uid when the supplier table has no name for it. Every string column is selected
/// through %EXACT, so that a GROUP BY over it gives the stored value and not its upper-case collation.
Class OcuDocket.BI.Tableau.LateShipments [ ClassType = view, DdlAllowed, Not ProcedureBlock, Owner = {_SYSTEM}, SqlTableName = LateShipments, ViewQuery = { SELECT %EXACT(sh.supplierId) AS SupplierId, %EXACT(CASE WHEN sp.name IS NULL OR sp.name = '' THEN sh.supplierId ELSE sp.name END) AS SupplierName, %EXACT(sh.uid) AS ShipmentId, CAST(SUBSTRING(sh.requestedTimeOfArrival, 1, 10) AS DATE) AS ExpectedDate, CAST(SUBSTRING(sh.actualTimeOfArrival, 1, 10) AS DATE) AS ActualDate, DATEDIFF('dd', CAST(SUBSTRING(sh.requestedTimeOfArrival, 1, 10) AS DATE), CAST(SUBSTRING(sh.actualTimeOfArrival, 1, 10) AS DATE)) AS DaysLate FROM SC_Data.SupplyShipment sh LEFT JOIN SC_Data.Supplier sp ON sp.uid = sh.supplierId WHERE sh.actualTimeOfArrival IS NOT NULL AND sh.actualTimeOfArrival <> '' AND (sh.requestedTimeOfArrival IS NULL OR sh.requestedTimeOfArrival = '' OR SUBSTRING(sh.actualTimeOfArrival, 1, 10) > SUBSTRING(sh.requestedTimeOfArrival, 1, 10)) } ]
{
}
