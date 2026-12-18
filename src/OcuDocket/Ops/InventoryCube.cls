/// The declaration of the cube of the stock KPIs (OcuDocket.BI.Inventory). The installer lets the service account read its
/// listing table; the recompute builds it (OcuDocket.Flow.Recompute.BuildOwnCubes).
Class OcuDocket.Ops.InventoryCube Extends OcuDocket.Ops.CubeDeclaration
{

Parameter Step = "1";

Parameter CubeClass = "OcuDocket.BI.Inventory";

Parameter OverCandidates As BOOLEAN = 0;

}
