/// The KPI of the late sales orders: the orders that are open or part-shipped, have a line that no sales shipment line of quantity
/// above 0 ships, and have a requested ship date before the as-of date. Its one raw KPI, OcuLateSalesOrders, counts the Late
/// members of the cube of sales orders, and its line says what late means.
Class OcuDocket.Ops.LateSalesOrdersKpi Extends OcuDocket.Ops.KpiDeclaration
{

Parameter Step = "1";

Parameter KpiName = "OcuLateSalesOrders";

Parameter CubeName = "OcuDocketSalesOrders";

Parameter Measure = "Orders";

Parameter Conditions = "[Late].[H1].[Status].&[Late]";

Parameter CatalogKeys = "warehouse.late";

Parameter GridPlace = 3;

Parameter ExpectedOwner = "step-1-engine";

Parameter ExpectedFigure = "sales.late-orders";

Parameter Task = 4;

}
