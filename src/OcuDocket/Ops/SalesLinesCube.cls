/// The declaration of the cube of the revenue by basket (OcuDocket.BI.SalesLines). The installer lets the service account read its
/// listing table; the recompute builds it (OcuDocket.Flow.Recompute.BuildOwnCubes).
Class OcuDocket.Ops.SalesLinesCube Extends OcuDocket.Ops.CubeDeclaration
{

Parameter Step = "1";

Parameter CubeClass = "OcuDocket.BI.SalesLines";

Parameter OverCandidates As BOOLEAN = 0;

}
