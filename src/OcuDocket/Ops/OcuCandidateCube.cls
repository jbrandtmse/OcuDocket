/// The head cube of the decisions and jobs: one cube over the records of OcuDocket.Ops.OcuCandidateObject, generated at the install
/// with no source file, and built by the reconcile only. Every kind and job counts its own records from it, filtered by its kind.
Class OcuDocket.Ops.OcuCandidateCube Extends OcuDocket.Ops.CubeDeclaration
{

Parameter Step = "2a";

Parameter CubeClass = "OcuDocket.BI.OcuCandidateHeads";

Parameter OverCandidates As BOOLEAN = 1;

Parameter HeadObject = "OcuDocket.Ops.OcuCandidateObject";

}
