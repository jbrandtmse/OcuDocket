/// The cube of the humidity readings: one cube over the records of OcuDocket.Ops.OcuHumidityReadingObject, generated at the install
/// with no source file from the humidity template, and built by every recompute (OverCandidates 0), a feed command's included.
Class OcuDocket.Ops.OcuHumidityReadingCube Extends OcuDocket.Ops.CubeDeclaration
{

Parameter Step = "1";

Parameter CubeClass = "OcuDocket.BI.OcuDocketHumidity";

Parameter OverCandidates As BOOLEAN = 0;

Parameter HeadObject = "OcuDocket.Ops.OcuHumidityReadingObject";

Parameter Template = "HumidityCubeSource";

}
