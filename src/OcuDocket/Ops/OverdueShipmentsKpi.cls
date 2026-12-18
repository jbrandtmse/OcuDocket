/// The KPI of the overdue shipments: the supplier shipments with no delivery date that have been on the way, from their ship date
/// to the as-of date, for at least as many days as the longest delivery on record. Its one raw KPI, OcuOverdueShipments, counts the
/// Overdue members of the cube of supplier shipments, whose level the build worked from the context and the delivery record.
Class OcuDocket.Ops.OverdueShipmentsKpi Extends OcuDocket.Ops.KpiDeclaration
{

Parameter Step = "1";

Parameter KpiName = "OcuOverdueShipments";

Parameter CubeName = "OcuDocketSupplyShipments";

Parameter Measure = "Shipments";

Parameter Conditions = "[Overdue].[H1].[Status].&[Overdue]";

Parameter CatalogKeys = "warehouse.overdue";

Parameter GridPlace = 4;

Parameter ExpectedOwner = "step-1-engine";

Parameter ExpectedFigure = "shipments.overdue.shipments";

Parameter Task = 4;

}
