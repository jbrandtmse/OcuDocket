/// The declaration of the cube of the overdue shipments (OcuDocket.BI.SupplyShipments). The installer lets the service account read its
/// listing table; the recompute builds it (OcuDocket.Flow.Recompute.BuildOwnCubes).
Class OcuDocket.Ops.SupplyShipmentsCube Extends OcuDocket.Ops.CubeDeclaration
{

Parameter Step = "1";

Parameter CubeClass = "OcuDocket.BI.SupplyShipments";

Parameter OverCandidates As BOOLEAN = 0;

}
