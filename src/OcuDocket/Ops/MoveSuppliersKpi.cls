/// The move suppliers decision's issue KPI (step 3): the raw KPI that raises the product's issue for each open or confirmed record of
/// the kind move-suppliers in OcuCandidate. Everything but the step and the kind id is OcuDocket.Ops.CandidateKpiDeclaration's rule,
/// and its catalog is OcuDocket.Text.MoveSuppliers.
Class OcuDocket.Ops.MoveSuppliersKpi Extends OcuDocket.Ops.CandidateKpiDeclaration
{

Parameter Step = "3";

Parameter KindId = "move-suppliers";

}
