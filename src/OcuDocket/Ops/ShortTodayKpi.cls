/// The short today decision's issue KPI (step 3): the raw KPI that raises the product's issue for each open or confirmed record of
/// the kind short-today in OcuCandidate. Everything but the step and the kind id is OcuDocket.Ops.CandidateKpiDeclaration's rule, and
/// its catalog is OcuDocket.Text.ShortToday.
Class OcuDocket.Ops.ShortTodayKpi Extends OcuDocket.Ops.CandidateKpiDeclaration
{

Parameter Step = "3";

Parameter KindId = "short-today";

}
