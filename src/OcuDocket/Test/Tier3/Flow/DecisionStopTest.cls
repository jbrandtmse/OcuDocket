/// Pins the paths of a decision that do not end in an applied choice (OcuDocket.Product.Analysis, AD-9), on an installed instance of
/// a stack, with the test decision zz-test-decision (records of OcuCandidate, the fixture OcuDocket.Test.Product.CandidateKpiFixture):
/// a re-run of the analysis while the choice waits stops the first process and applies nothing, a choice taken for a record that is
/// no longer open is refused by the change item and the product reads workflow action error, and a decision whose analysis never
/// reaches the status workflow fails with the cause product after 120 seconds and is not raised again. STACK ONLY, NEVER A
/// DEVELOPMENT SLOT: it switches steps 1 and 2a on, creates the permanent custom object OcuCandidate, creates and deletes product
/// issues, analyses, options and tasks, and moves the clock's test offset. It runs only where an install has ended and stops at
/// once on any other instance, before any change. The install's record ^OcuDocket.Config is put back and the fixture's classes are
/// removed when the class ends. The helpers are DecisionFlowTest's and ReconcileTest's. The product's call that takes a decision
/// refuses an option number the decision does not have, so the process's branch for one is pinned by OcuDocket.Test.Product.AnalysisTest.
Class OcuDocket.Test.Tier3.Flow.DecisionStopTest Extends %UnitTest.TestCase
{

/// The decision chain's tier 3 class, whose helpers this class uses, the reconcile's, and the fixture.
Parameter Chain = "OcuDocket.Test.Tier3.Flow.DecisionFlowTest";

Parameter Helpers = "OcuDocket.Test.Tier3.Flow.ReconcileTest";

Parameter Fixture = "OcuDocket.Test.Product.CandidateKpiFixture";

/// The tier 3 class whose SetAge moves the clock's test offset to give an issue's analysis an age.
Parameter Ages = "OcuDocket.Test.Tier3.Flow.CandidateReconcileTest";

/// The uid of the issue the 120 second test makes by SQL.
Parameter SlowIssue = "zz-ds-slow";

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = $ClassMethod(..#Fixture, "Load")
    If $$$ISERR(sc) Quit sc
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Kill ^OcuDocket.Clock("testOffset")
    Do $ClassMethod(..#Fixture, "Unload")
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready Do $$$AssertStatusOK($ClassMethod(..#Fixture, "Reset"), "the KPIs and the records start clean")
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready {
        Kill ^OcuDocket.Clock("testOffset")
        Do $ClassMethod(..#Fixture, "Reset")
    }
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// A reconcile sent through the gate, and the gate's answer asserted.
Method Reconcile() As OcuDocket.Flow.Outcome
{
    Set outcome = $ClassMethod(..#Helpers, "ReconcileOutcome", .sc)
    Do $$$AssertStatusOK(sc, "the gate answers")
    Quit outcome
}

/// The test decision, raised and analyzed by one reconcile and waiting on its task: issueUid is empty when it did not get there.
Method Waiting(Output issueUid As %String)
{
    Set uid = $Parameter(..#Fixture, "Uid")
    Set issueUid = ""
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "Record", uid), "the open test decision is stored")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "raise: the reconcile is applied")
    Set found = $ClassMethod(..#Helpers, "Row", uid, ..#Fixture).issueUid
    Do $$$AssertNotEquals(found, "", "raise: the decision holds its issue")
    If found = "" Quit
    Set status = $ClassMethod(..#Chain, "WaitAnalysis", found, "workflow,completed,failed,terminated", $Parameter(..#Chain, "ReadyUntil"), .waited)
    Do $$$AssertEquals(status, "workflow", "the analysis waits on its task: " _ status)
    If status = "workflow" Set issueUid = found
}

/// A re-run of the analysis while the choice is pending resumes the first process with Cancelled: that analysis is terminated, no
/// Approve is sent, the record stays open, and the issue is not reported on. The test waits longer than the report's wait, so that
/// a process that went on after Cancelled would have written its warning and its error by then.
Method TestAReRunWhileTheChoiceWaitsStopsTheProcessAndAppliesNothing()
{
    If '..Guard() Quit
    Set uid = $Parameter(..#Fixture, "Uid"), item = "OcuDocket Analysis"
    Do ..Waiting(.issueUid)
    If issueUid = "" Quit
    Set mark = $ClassMethod("OcuDocket.Test.Flow.RecomputeTest", "HeaderMark"), logMark = $ClassMethod("OcuDocket.Test.Flow.RecomputeTest", "LogMark")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).Analyze(issueUid), "the analysis is run again")
    // The first process is resumed with Cancelled: it writes one line of information and stops.
    For tries = 1:1:30 {
        If $ClassMethod(..#Chain, "Logged", logMark, 4, item, "was cancelled while its decision waited") > 0 Quit
        Hang 1
    }
    Do $$$AssertEquals($ClassMethod(..#Chain, "Logged", logMark, 4, item, "was cancelled while its decision waited"), 1, "the first process logged that it stops")
    // A process that went on after Cancelled would wait for the issue for the report's TriggeredWithin seconds and then write its
    // error: the test waits longer than that before it looks.
    Hang ##class(OcuDocket.Product.Analysis).#TriggeredWithin + 5
    Set first = $ClassMethod(..#Chain, "Analyses", issueUid).%Get(0)
    Do $$$AssertEquals(first.sequence, 1, "the first analysis is the run sequence 1")
    Do $$$AssertEquals(first.status, "terminated", "and the product ended it terminated")
    Do $$$AssertEquals($ClassMethod(..#Chain, "Approves", mark, uid), 0, "no Approve was sent")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uid, ..#Fixture).state, "open", "the record stays open")
    Do $$$AssertEquals($ClassMethod(..#Chain, "Logged", logMark, 2, item, issueUid), 0, "the process wrote no error that names the issue")
    Do $$$AssertEquals($ClassMethod(..#Chain, "Logged", logMark, 3, item, issueUid), 0, "no warning names the issue")
    Do $$$AssertEquals($ClassMethod(..#Chain, "Logged", logMark, 3, item, uid), 0, "and no warning names the decision")
    Set status = ##class(OcuDocket.Product.Issues).StatusOf(issueUid)
    Do $$$AssertTrue((status '[ "workflow action") && (status '= "closed"), "the issue was not reported on: " _ status)
    // The second analysis is let reach its task, so that the fixture closes the issue cleanly.
    Do $$$AssertEquals($ClassMethod(..#Chain, "WaitAnalysis", issueUid, "workflow,completed,failed", $Parameter(..#Chain, "ReadyUntil"), .waited), "workflow", "the second analysis waits on its task (" _ waited _ " s)")
}

/// The record is failed before the choice is taken (the writer, as a later story's executor does), with no press: the choice is
/// taken through the product's call directly, which no press record names, so the Approve command finds none and is refused with
/// not-open (the record's state is never read), the process reports an error, and the product reads workflow action error. The
/// refusal is a warning of the process in the event log.
Method TestAChoiceForARecordThatIsNoLongerOpenReadsWorkflowActionError()
{
    If '..Guard() Quit
    Set uid = $Parameter(..#Fixture, "Uid"), object = $Parameter(..#Fixture, "Object"), item = "OcuDocket Analysis"
    Do ..Waiting(.issueUid)
    If issueUid = "" Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordFailed(object, uid, "product", .written), "the record is failed through the writer")
    Do $$$AssertEquals(written, 1, "and it was written")
    Set mark = $ClassMethod("OcuDocket.Test.Flow.RecomputeTest", "HeaderMark"), logMark = $ClassMethod("OcuDocket.Test.Flow.RecomputeTest", "LogMark")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).Complete(issueUid, 1, "the tier 3 test chose the first option"), "the product takes the choice")
    Set final = $ClassMethod(..#Chain, "WaitIssue", issueUid, "workflow action error", $Parameter(..#Chain, "ClosedWithin"), .polls)
    Do $$$AssertEquals(final, "workflow action error", "the product reads workflow action error: " _ final)
    Do $$$AssertEquals($ClassMethod(..#Chain, "Approves", mark, uid), 1, "one Approve reached the change item")
    Do $$$AssertEquals($ClassMethod(..#Chain, "Logged", logMark, 3, item, "not-open"), 1, "and its refusal is a warning of the process, with the code not-open")
    Do $$$AssertEquals($ClassMethod(..#Chain, "Logged", logMark, 2, item), 0, "the process wrote no error: the report of the refusal was recorded")
    Set row = $ClassMethod(..#Helpers, "Row", uid, ..#Fixture)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "the record is still failed, with the cause it had")
}

/// DW-200 for a decision: an analysis that never reaches the status workflow does not list the record, which fails with the cause
/// product 120 seconds (by the clock) after the analysis was created, and a later reconcile raises no new issue for it. The issue is
/// made by SQL with an analysis that is in progress, so no process of the product runs for it.
Method TestADecisionWhoseAnalysisNeverReachesItsTaskFailsAfter120SecondsAndIsNotRaisedAgain()
{
    If '..Guard() Quit
    Set uid = $Parameter(..#Fixture, "Uid"), issueUid = ..#SlowIssue, kpi = $Parameter(..#Fixture, "KpiName")
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "Record", uid), "the open test decision is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", uid, issueUid, "open", "in progress", 1, ..#Fixture), "it holds an issue whose analysis is in progress")
    Set version = $ClassMethod(..#Helpers, "Version")
    // 100 seconds after the analysis was created, by the clock: the record stays open.
    Do $ClassMethod(..#Ages, "SetAge", issueUid, 100)
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "100 s: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 0, "100 s: with changed 0")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uid, ..#Fixture).state, "open", "100 s: the record stays open")
    // 125 seconds after: the record fails with the cause product, and the state version moves once.
    Do $ClassMethod(..#Ages, "SetAge", issueUid, 125)
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "125 s: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "125 s: with changed 1")
    Set row = $ClassMethod(..#Helpers, "Row", uid, ..#Fixture)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "125 s: the record is failed with the cause product")
    Do $$$AssertEquals(row.listedAt, "", "125 s: and was never listed")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version + 1, "125 s: and the state version moved once")
    Kill ^OcuDocket.Clock("testOffset")
    // A later reconcile: no new issue, no new analysis, nothing written.
    Set issues = $ClassMethod(..#Chain, "Issues", kpi).%Size()
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "again: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 0, "again: with changed 0")
    Do $$$AssertEquals($ClassMethod(..#Chain, "Issues", kpi).%Size(), issues, "again: the product raised no new issue")
    Do $$$AssertEquals($ClassMethod(..#Chain, "Analyses", issueUid).%Size(), 1, "again: and started no new analysis")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uid, ..#Fixture).state, "failed", "again: the record is still failed")
}

}
