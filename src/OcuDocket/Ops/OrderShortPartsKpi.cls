/// The order short parts decision's issue KPI (step 3): the raw KPI that raises the product's issue for each open or confirmed record
/// of the kind order-short-parts in OcuCandidate. Everything but the step and the kind id is OcuDocket.Ops.CandidateKpiDeclaration's
/// rule, and its catalog is OcuDocket.Text.OrderShortParts.
Class OcuDocket.Ops.OrderShortPartsKpi Extends OcuDocket.Ops.CandidateKpiDeclaration
{

Parameter Step = "3";

Parameter KindId = "order-short-parts";

}
