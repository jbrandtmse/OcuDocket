/// The declaration of the cube OcuDocketOnTime (OcuDocket.BI.OnTime), which the on-time KPI (OnTimeKpi) reads. The installer
/// lets the service account read its listing table; the change item's build covers it.
Class OcuDocket.Ops.OnTimeCube Extends OcuDocket.Ops.CubeDeclaration
{

Parameter Step = "1";

Parameter CubeClass = "OcuDocket.BI.OnTime";

}
