/// The head cube of the humid periods: one cube over the records of OcuDocket.Ops.OcuHumidPeriodObject, generated at the install
/// with no source file, and built by the reconcile only.
Class OcuDocket.Ops.OcuHumidPeriodCube Extends OcuDocket.Ops.CubeDeclaration
{

Parameter Step = "1";

Parameter CubeClass = "OcuDocket.BI.OcuHumidPeriodHeads";

Parameter OverCandidates As BOOLEAN = 1;

Parameter HeadObject = "OcuDocket.Ops.OcuHumidPeriodObject";

}
