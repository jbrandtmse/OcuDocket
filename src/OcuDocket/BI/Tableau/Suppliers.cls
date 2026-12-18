/// The view OcuDocket_BI_Tableau.Suppliers: one row for each supplier of the product, with its uid and its name, for the
/// supplier filter of the Tableau workbook. It reads SC_Data.Supplier and writes nothing. SupplierName is the supplier's name, or
/// its uid when the supplier table has no name for it, as in LateShipments and OrdersAtStake. Every string column is selected
/// through %EXACT, so that a GROUP BY over it gives the stored value and not its upper-case collation.
Class OcuDocket.BI.Tableau.Suppliers [ ClassType = view, DdlAllowed, Not ProcedureBlock, Owner = {_SYSTEM}, SqlTableName = Suppliers, ViewQuery = { SELECT %EXACT(sp.uid) AS SupplierId, %EXACT(CASE WHEN sp.name IS NULL OR sp.name = '' THEN sp.uid ELSE sp.name END) AS SupplierName FROM SC_Data.Supplier sp } ]
{
}
