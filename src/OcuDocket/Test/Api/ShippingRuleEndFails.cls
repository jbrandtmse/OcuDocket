/// A test double: OcuDocket.Test.Api.ShippingRuleCase whose end of one analysis the product closed its issue under
/// (EndOneClosedUnder) answers an error, as DecisionPlanCase.EndAnalysis does when a wait reaches its cap or the close is refused
/// (DW-846). ShippingRuleTest runs ClearKpi through it to pin that EndClosedUnder answers that error and ClearKpi then leaves the
/// issues in place. It is not a test class.
Class OcuDocket.Test.Api.ShippingRuleEndFails Extends OcuDocket.Test.Api.ShippingRuleCase
{

ClassMethod EndOneClosedUnder(issue As %String) As %Status
{
    Quit $$$ERROR($$$GeneralError, "The end of the analysis of the issue " _ issue _ " failed.")
}

}
