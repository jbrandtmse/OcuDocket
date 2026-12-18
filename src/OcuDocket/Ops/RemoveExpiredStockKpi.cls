/// The issue KPI of the job remove-expired-stock (step 2a): the raw KPI OcuRemoveExpiredStock that raises the product's issue while
/// the job is open or confirmed. A job's declaration sets only Step and KindId; the head object, the cube and the filter are
/// OcuDocket.Ops.CandidateKpiDeclaration's, and the issue's texts are those of OcuDocket.Text.RemoveExpiredStock.
Class OcuDocket.Ops.RemoveExpiredStockKpi Extends OcuDocket.Ops.CandidateKpiDeclaration
{

Parameter Step = "2a";

Parameter KindId = "remove-expired-stock";

}
