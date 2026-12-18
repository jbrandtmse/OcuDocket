/// The declaration of the cube of the late sales orders (OcuDocket.BI.SalesOrders). The installer lets the service account read its
/// listing table; the recompute builds it (OcuDocket.Flow.Recompute.BuildOwnCubes).
Class OcuDocket.Ops.SalesOrdersCube Extends OcuDocket.Ops.CubeDeclaration
{

Parameter Step = "1";

Parameter CubeClass = "OcuDocket.BI.SalesOrders";

Parameter OverCandidates As BOOLEAN = 0;

}
