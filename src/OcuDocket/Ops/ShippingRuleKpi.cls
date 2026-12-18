/// The shipping rule decision's issue KPI (step 2a): the raw KPI that raises the product's issue for each open or confirmed record
/// of the kind shipping-rule in OcuCandidate. Everything but the step and the kind id is OcuDocket.Ops.CandidateKpiDeclaration's
/// rule, and its catalog is OcuDocket.Text.ShippingRule.
Class OcuDocket.Ops.ShippingRuleKpi Extends OcuDocket.Ops.CandidateKpiDeclaration
{

Parameter Step = "2a";

Parameter KindId = "shipping-rule";

}
