/// Pins the pack-first list (job pack-first-list of step 2a) through the product's issue flow on an installed instance of a stack, with
/// the real kind and its real issue KPI OcuPackFirstList (OcuDocket.Ops.PackFirstListKpi): a recompute sent through the gate writes the
/// one record pack-first-list__all, a reconcile raises one product issue for it, the product starts one analysis that ends with no
/// option and no task, and the reconcile lists the record. A second recompute and reconcile leave one issue, the same one. The
/// helpers are those of DecisionFlowTest and ReconcileTest. STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps 1 and 2a on, creates
/// the permanent custom object OcuCandidate, and creates and deletes product issues and analyses (the analyses first). It runs only where
/// an install has ended and the dataset is the supplied one, and stops at once on any other instance, before any change. The install's
/// record ^OcuDocket.Config is put back when the class ends, and the KPI definition of the list is removed. The class prints
/// pack_first_ready_seconds= (the seconds the polls counted, with no clock of their own).
Class OcuDocket.Test.Tier3.Flow.PackFirstListFlowTest Extends %UnitTest.TestCase
{

/// The helpers of the reconcile's tier 3 class and of the decision flow's, and the fixture that loads the head object, the cubes and
/// the declarations of the steps that are on.
Parameter Helpers = "OcuDocket.Test.Tier3.Flow.ReconcileTest";

Parameter Flow = "OcuDocket.Test.Tier3.Flow.DecisionFlowTest";

Parameter Fixture = "OcuDocket.Test.Product.CandidateKpiFixture";

/// The uid of the list's record.
Parameter Uid = "pack-first-list__all";

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    If ##class(OcuDocket.Core.Config).Dataset() '= "supplied" Quit $$$OK
    Set sc = $ClassMethod(..#Fixture, "Load")
    If $$$ISERR(sc) Quit sc
    Do ..Wipe()
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    If ..Ready {
        Do ..Wipe()
        Do ##class(OcuDocket.Product.Kpis).Remove(..KpiName())
    }
    Do $ClassMethod(..#Fixture, "Unload")
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready Do ..Wipe()
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do ..Wipe()
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance, its dataset is the supplied one and the class prepared it")
}

/// The name of the list's issue KPI.
ClassMethod KpiName() As %String
{
    Quit $ClassMethod("OcuDocket.Ops.PackFirstListKpi", "KpiNameOf")
}

/// Removes the list's issue and what the product holds for it (its options, then its analyses, then the issue), and the list's record.
ClassMethod Wipe()
{
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ClearIssues(..KpiName())
    Do ##class(OcuDocket.Test.Product.ReadingsFixture).DeleteWhere("OcuCandidate", "kind = 'pack-first-list'")
}

/// A recompute sent through the gate, and the gate's answer asserted.
Method Recompute() As OcuDocket.Flow.Outcome
{
    Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers")
    If '$IsObject(outcome) {
        Set outcome = ##class(OcuDocket.Flow.Outcome).%New()
        Set outcome.Outcome = "none"
    }
    Do $$$AssertEquals(outcome.Outcome, "applied", "the recompute is applied")
    Quit outcome
}

/// A reconcile sent through the gate, and the gate's answer asserted.
Method Reconcile() As OcuDocket.Flow.Outcome
{
    Set outcome = $ClassMethod(..#Helpers, "ReconcileOutcome", .sc)
    Do $$$AssertStatusOK(sc, "the gate answers")
    Quit outcome
}

/// The row of the list's record: issueUid, listedAt, state, cause, lastUpdatedTime.
ClassMethod Row() As %DynamicObject
{
    Quit $ClassMethod(..#Helpers, "Row", ..#Uid, ..#Fixture)
}

Method TestTheListIsBackedByOneIssueWithAnAnalysisWithNoOptionAndNoTaskAndIsListed()
{
    If '..Guard() Quit
    Set flow = ..#Flow, tasks = $ClassMethod(flow, "IncompleteTasks")
    Do ..Recompute()
    Do $$$AssertEquals(..Row().state, "open", "the recompute wrote the list's record, open")
    Do $$$AssertEquals(..Row().listedAt, "", "and not listed")
    Do $$$AssertEquals(..Reconcile().Outcome, "applied", "the reconcile is applied")
    Set issues = $ClassMethod(flow, "Issues", ..KpiName())
    Do $$$AssertEquals(issues.%Size(), 1, "the KPI " _ ..KpiName() _ " holds one issue")
    If issues.%Size() '= 1 Quit
    Set issueUid = issues.%Get(0).uid
    Do $$$AssertEquals(..Row().issueUid, issueUid, "the record holds its issue")
    Set analyses = $ClassMethod(flow, "Analyses", issueUid)
    Do $$$AssertEquals(analyses.%Size(), 1, "the issue has one analysis")
    Do $$$AssertEquals(analyses.%Get(0).processName, "OcuDocket Analysis", "which the analysis item runs")
    Set status = $ClassMethod(flow, "WaitAnalysis", issueUid, "completed,failed,terminated,workflow", $Parameter(flow, "ReadyUntil"), .waited)
    Do $$$LogMessage("pack_first_ready_seconds=" _ waited)
    Do $$$AssertEquals(status, "completed", "the analysis ends completed: " _ status)
    Set analysis = $ClassMethod(..#Fixture, "LatestAnalysis", issueUid)
    Do $$$AssertEquals(analysis.scenarios.%Size(), 0, "it holds no option")
    Do $$$AssertEquals(analysis.workflowId, "", "and no task")
    Do $$$AssertEquals($ClassMethod(flow, "IncompleteTasks"), tasks, "no task waits")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Get(..KpiName(), .definition), "the product holds the definition of the KPI")
    Do $$$AssertTrue($Length(definition.label) <= 128, "its label has 128 characters or fewer: " _ $Length(definition.label))
    Do $$$AssertTrue($Length(definition.description) <= 128, "its description has 128 characters or fewer: " _ $Length(definition.description))
    Set version = $ClassMethod(..#Helpers, "Version")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the reconcile lists the record")
    Set row = ..Row()
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", row.listedAt), "the list is listed: " _ row.listedAt)
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version + 1, "the state version moved once")
}

Method TestASecondRecomputeAndReconcileLeaveOneIssueTheSameOne()
{
    If '..Guard() Quit
    Set flow = ..#Flow
    Do ..Recompute()
    Do ..Reconcile()
    Set issues = $ClassMethod(flow, "Issues", ..KpiName())
    Do $$$AssertEquals(issues.%Size(), 1, "the KPI holds one issue")
    If issues.%Size() '= 1 Quit
    Set issueUid = issues.%Get(0).uid
    Do $$$AssertEquals($ClassMethod(flow, "WaitAnalysis", issueUid, "completed,failed,terminated,workflow", $Parameter(flow, "ReadyUntil"), .waited), "completed", "the analysis ends completed")
    Do ..Reconcile()
    Do ..Recompute()
    Do ..Reconcile()
    Set again = $ClassMethod(flow, "Issues", ..KpiName())
    Do $$$AssertEquals(again.%Size(), 1, "after a second recompute the KPI still holds one issue")
    If again.%Size() = 1 Do $$$AssertEquals(again.%Get(0).uid, issueUid, "the same one")
    Do $$$AssertEquals(..Row().issueUid, issueUid, "and the record still holds it")
    Do $$$AssertEquals(..Row().state, "open", "the record is open")
    Do $$$AssertEquals($ClassMethod(flow, "Analyses", issueUid).%Size(), 1, "and it has one analysis")
}

}
