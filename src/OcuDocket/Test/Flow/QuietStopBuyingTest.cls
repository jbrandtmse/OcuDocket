/// Pins the quiet stop buying record that a class sets with ShippingRuleCase.QuietStopBuying (a class that asserts on the shipping
/// rule only), over the supplied dataset the stack installed. Each test runs with the parameter at 1, so ShippingRuleCase writes
/// the withdrawn record stop-buying__all (CandidateKpiFixture.QuietKinds) before the test. The tests assert that the record stands
/// before a recompute, that one recompute at step 2a, with the reconcile it queues let finish, raises the shipping rule decision and
/// leaves the stop buying record withdrawn (the candidate writer writes nothing for a withdrawn record, AD-27), so that no issue and
/// no analysis of the stop buying decision can start, and that Clean takes the record away. ShippingRuleCase puts the steps, the
/// minimum days and the records of the decisions back when the class ends.
/// STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps 1 and 2a on, changes the minimum days and writes the records of the decisions.
Class OcuDocket.Test.Flow.QuietStopBuyingTest Extends OcuDocket.Test.Api.ShippingRuleCase
{

Parameter QuietStopBuying As BOOLEAN = 1;

/// The record of the stop buying decision as the product holds it (the uid CandidateKpiFixture.QuietKinds writes), and the status
/// of the read (an unknown uid is not-found).
ClassMethod StopRecord(Output record As %DynamicAbstractObject) As %Status
{
    Set uid = $Parameter("OcuDocket.Test.Product.CandidateKpiFixture", "QuietUid")
    Quit ##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf(..#Object), uid, .record)
}

Method TestTheQuietRecordStandsBeforeTheTestAsAWithdrawnStopBuyingRecord()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..StopRecord(.record), "the stop buying record stands before the test")
    If '$IsObject($Get(record)) Quit
    Do $$$AssertEquals(record.state, "withdrawn", "and it is withdrawn")
}

Method TestARecomputeRaisesTheShippingRuleAndLeavesStopBuyingWithdrawn()
{
    If '..Guard() Quit
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the shipping rule record and lists it")
    Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(mark)
    Do $$$AssertStatusOK(..StopRecord(.record), "the stop buying record still stands after the reconcile the recompute queued")
    If '$IsObject($Get(record)) Quit
    Do $$$AssertEquals(record.state, "withdrawn", "withdrawn, not open: the recompute raised no stop buying decision")
}

Method TestCleanTakesTheQuietRecordAway()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..StopRecord(.record), "the stop buying record stands before Clean")
    Do ..Clean()
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(..StopRecord(.record)), "not-found", "the stop buying record is gone after Clean")
}

}
