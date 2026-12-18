/// The declaration of the cube of the shippable-stock KPI (OcuDocket.BI.ShippableStock), which build step 2a adds. The installer
/// lets the service account read its listing table; the recompute builds it (OcuDocket.Flow.Recompute.BuildOwnCubes) in every
/// command that recomputes, so a change of the minimum days shows in the KPI.
Class OcuDocket.Ops.ShippableStockCube Extends OcuDocket.Ops.CubeDeclaration
{

Parameter Step = "2a";

Parameter CubeClass = "OcuDocket.BI.ShippableStock";

Parameter OverCandidates As BOOLEAN = 0;

}
