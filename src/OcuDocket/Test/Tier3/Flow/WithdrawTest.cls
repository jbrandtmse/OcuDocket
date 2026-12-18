/// Pins the reconcile's closing of the issue of a withdrawn warning (OcuDocket.Flow.Reconcile) on an installed instance of a
/// stack: the reconcile closes the issue with the product's own closeissue before it builds the cube, so the product's own close
/// of an issue it no longer counts (resolution noLongerValid) never happens, and nothing is left waiting in the product. The
/// warnings are withdrawn by the one candidate writer, with the result of a recompute that returned nothing for the kind. STACK
/// ONLY, NEVER A DEVELOPMENT SLOT: it switches step 1 on, creates and deletes product issues and analyses. It runs only where an
/// install has ended and stops at once on any other instance, before any change. The fixture holds the reconciler's pause, and
/// the install's record ^OcuDocket.Config is put back and the fixture's classes are removed when the class ends. The helpers are
/// ReconcileTest's. One test makes the issue of a withdrawn warning by SQL, for a record that does not hold its issue's uid, and
/// one pins that the close step reads no record whose issue is closed.
Class OcuDocket.Test.Tier3.Flow.WithdrawTest Extends %UnitTest.TestCase
{

/// The helpers of the reconcile's tier 3 class.
Parameter Helpers = "OcuDocket.Test.Tier3.Flow.ReconcileTest";

/// The uid of the second warning.
Parameter SecondUid = "zz-test-warning__zz-test_20261211T1000Z";

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).Load()
    If $$$ISERR(sc) Quit sc
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Unload()
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.IssueKpiFixture).Reset(), "the KPI and the records start clean")
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready {
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).RemoveIssues($Parameter("OcuDocket.Test.Tier3.Flow.FailTest", "NoKpi"))
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Reset()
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

/// The issue's status, resolution type and last update, by its uid.
ClassMethod IssueRow(issueUid As %String) As %DynamicObject
{
    Quit ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status, resolutionType, lastUpdatedTime", issueUid)
}

/// Writes the test warnings of the uids as open records, raises and analyzes their issues with one reconcile, waits until each
/// analysis has completed, and lists them with a second reconcile. issueUids(n) is the issue of the nth uid.
Method ListWarnings(ByRef uids, Output issueUids)
{
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    For number = 1:1:uids {
        Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uids(number)), "warning " _ number _ " is stored")
    }
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "raise: the reconcile is applied")
    For number = 1:1:uids {
        Set issueUids(number) = $ClassMethod(..#Helpers, "Row", uids(number)).issueUid
        Do $$$AssertNotEquals(issueUids(number), "", "raise: warning " _ number _ " holds its issue")
        Do $$$AssertEquals($ClassMethod(..#Helpers, "WaitEnded", issueUids(number)), "completed", "raise: the analysis of warning " _ number _ " completes")
    }
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "list: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "list: with changed 1")
    For number = 1:1:uids {
        Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", $ClassMethod(..#Helpers, "Row", uids(number)).listedAt), "list: warning " _ number _ " is listed")
    }
}

Method TestTwoListedWarningsWithdrawnTogetherAreClosedFirstAndLeaveNothing()
{
    If '..Guard() Quit
    Set uids = 2, uids(1) = $Parameter("OcuDocket.Test.Product.IssueKpiFixture", "Uid"), uids(2) = ..#SecondUid
    Do ..ListWarnings(.uids, .issueUids)
    If (issueUids(1) = "") || (issueUids(2) = "") Quit
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Issues").%Size(), 2, "the KPI has two issues")

    // Withdrawn: the writer withdraws both, then one reconcile.
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "WriteRan", [], .changed), "the writer is given a recompute that returned nothing")
    Do $$$AssertEquals(changed, 1, "and wrote")
    For number = 1:1:2 {
        Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uids(number)).state, "withdrawn", "warning " _ number _ " is withdrawn")
        Set stamp(number) = $ClassMethod(..#Helpers, "Row", uids(number)).lastUpdatedTime
    }
    Set version = $ClassMethod(..#Helpers, "Version")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "withdrawn: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 0, "withdrawn: with changed 0")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version, "withdrawn: the state version did not move")
    For number = 1:1:2 {
        Set issue = ..IssueRow(issueUids(number))
        Do $$$AssertEquals(issue.status, "closed", "withdrawn: the issue of warning " _ number _ " is closed")
        Do $$$AssertNotEquals(issue.resolutionType, "noLongerValid", "withdrawn: and not by the product's own close of an issue it no longer counts: " _ issue.resolutionType)
        Set analyses = $ClassMethod(..#Helpers, "Analyses", issueUids(number))
        Do $$$AssertEquals(analyses.%Size(), 1, "withdrawn: it has its one analysis")
        Do $$$AssertEquals(analyses.%Get(0).status, "completed", "withdrawn: which has ended")
        Do $$$AssertEquals(analyses.%Get(0).workflowId, "", "withdrawn: with no workflow")
        Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uids(number)).lastUpdatedTime, stamp(number), "withdrawn: the record was not written again")
        Set closed(number) = issue.lastUpdatedTime
    }
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Waiting"), 0, "withdrawn: no analysis, task or process of the analysis item waits")

    // Already closed: the next reconcile changes nothing, and a close of a closed issue is no error.
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "closed: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 0, "closed: with changed 0")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).CloseOne(issueUids(1)), "closed: a refused close of an issue that is closed is no error")
    For number = 1:1:2 {
        Set issue = ..IssueRow(issueUids(number))
        Do $$$AssertEquals(issue.status, "closed", "closed: the issue of warning " _ number _ " is still closed")
        Do $$$AssertEquals(issue.lastUpdatedTime, closed(number), "closed: and was not changed")
    }
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Issues").%Size(), 2, "closed: the KPI still has two issues")
}

Method TestAWithdrawnWarningReturnedAgainIsNotRaisedAgain()
{
    If '..Guard() Quit
    Set uids = 1, uids(1) = $Parameter("OcuDocket.Test.Product.IssueKpiFixture", "Uid")
    Do ..ListWarnings(.uids, .issueUids)
    If issueUids(1) = "" Quit
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "WriteRan", [], .changed), "the writer withdraws the warning")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "withdrawn: the reconcile is applied")
    Set issue = ..IssueRow(issueUids(1))
    Do $$$AssertEquals(issue.status, "closed", "withdrawn: its issue is closed")
    Do $$$AssertNotEquals(issue.resolutionType, "noLongerValid", "withdrawn: by the reconcile's closeissue, not by the product's own close: " _ issue.resolutionType)
    Set row = $ClassMethod(..#Helpers, "Row", uids(1))
    Do $$$AssertEquals(row.state, "withdrawn", "withdrawn: the record is withdrawn")
    // The analyses counted are the issue's own: the product's minute task can close an issue and raise a second one for a record.
    Set issues = $ClassMethod(..#Helpers, "Issues").%Size(), analyses = $ClassMethod(..#Helpers, "Analyses", issueUids(1)).%Size()
    Set version = $ClassMethod(..#Helpers, "Version")

    // Returned again: the writer is given its subject, and a reconcile follows.
    Set candidates = [($ClassMethod(..#Helpers, "Candidate", $Piece(uids(1), "__", 2)))]
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "WriteRan", candidates, .changed), "again: the writer is given the subject again")
    Do $$$AssertEquals(changed, 0, "again: and wrote nothing")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "again: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 0, "again: with changed 0")
    Set again = $ClassMethod(..#Helpers, "Row", uids(1))
    Do $$$AssertEquals(again.state, "withdrawn", "again: the record is still withdrawn")
    Do $$$AssertEquals(again.lastUpdatedTime, row.lastUpdatedTime, "again: and was not written")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Issues").%Size(), issues, "again: the KPI has no new issue")
    Do $$$AssertEquals(..IssueRow(issueUids(1)).status, "closed", "again: and its issue is still closed")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Analyses", issueUids(1)).%Size(), analyses, "again: nor a new analysis of its issue")
    Do $$$AssertEquals(..IssueRow(issueUids(1)).resolutionType, issue.resolutionType, "again: and its issue is closed as it was")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version, "again: and the state version did not move")
}

/// DW-200: the issue of a withdrawn record that does not hold its issue's uid (the reconcile that would have recorded it never
/// ran) is found by IssueOf and closed first, with the product's closeissue and not by the product's own close.
Method TestAWithdrawnWarningThatHoldsNoIssueUidHasItsIssueFoundAndClosed()
{
    If '..Guard() Quit
    Set uid = $Parameter("OcuDocket.Test.Product.IssueKpiFixture", "Uid"), issueUid = "zz-wd-unrecorded"
    Do $$$AssertStatusOK($ClassMethod("OcuDocket.Test.Product.IssueKpiFixture", "Record", uid), "the open warning is stored")
    // An open issue whose analysis completed, made by SQL, that the record does not hold.
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", uid, issueUid, "open", "completed"), "the warning has an open issue that it does not hold")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "WriteRan", [], .changed), "the writer withdraws the warning")
    Do $$$AssertEquals(changed, 1, "and wrote")
    Set row = $ClassMethod(..#Helpers, "Row", uid)
    Do $$$AssertEquals(row.state _ "|" _ row.issueUid, "withdrawn|", "the record is withdrawn and holds no issue")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 0, "with changed 0")
    Set issue = ..IssueRow(issueUid)
    Do $$$AssertEquals(issue.status, "closed", "its issue is closed")
    Do $$$AssertNotEquals(issue.resolutionType, "noLongerValid", "by the reconcile's closeissue, not by the product's own close: " _ issue.resolutionType)
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Issues").%Size(), 1, "the KPI has no other issue")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uid).lastUpdatedTime, row.lastUpdatedTime, "and the record was not written")
}

/// DW-211: the close step's one read per declaration returns only the withdrawn and failed records whose issue the product holds
/// and has not closed, so an idle tick asks the product nothing about a closed one. The issues the records hold are made by SQL
/// under a trigger no KPI has, which the product leaves alone; the one a record does not hold is the KPI's, read at once.
Method TestTheCloseStepReadsOnlyTheRecordsWhoseIssueIsNotClosed()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture", object = $Parameter(fixture, "Object"), trigger = $Parameter("OcuDocket.Test.Tier3.Flow.FailTest", "NoKpi")
    Set closedUid = $Parameter(fixture, "Uid"), openUid = ..#SecondUid
    Set writer = "OcuDocket.Flow.CandidateWriter"
    Do $ClassMethod(fixture, "RemoveIssues", trigger)
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", closedUid, , "withdrawn"), "a withdrawn warning is stored")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", openUid, , "withdrawn"), "a second withdrawn warning is stored")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", trigger, "zz-wd-closed", closedUid, "closed"), "the first has a closed issue")
    Do $$$AssertStatusOK($ClassMethod(writer, "RecordIssue", object, closedUid, "zz-wd-closed"), "which it holds")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", trigger, "zz-wd-open", openUid, "open"), "the second has an open issue")
    Do $$$AssertStatusOK($ClassMethod(writer, "RecordIssue", object, openUid, "zz-wd-open"), "which it holds")
    Set foundUid = "zz-test-warning__zz-test_20261211T1200Z"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", foundUid, , "withdrawn"), "a third withdrawn warning is stored, with no issue uid")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", $Parameter(fixture, "KpiName"), "zz-wd-found", foundUid, "closed"), "its issue, which the KPI made, is closed")
    Set declaration = $Parameter(fixture, "Declaration")
    Do $$$AssertStatusOK($ClassMethod("OcuDocket.Flow.Reconcile", "ClosingRecords", declaration, .records), "the close step reads its records")
    Do $$$AssertEquals(records.%Size(), 1, "it reads one record")
    Set first = $Select(records.%Size(): records.%Get(0), 1: {})
    Do $$$AssertEquals(first.uid, openUid, "the one whose issue is open")
    Do $$$AssertEquals(first.issue, "zz-wd-open", "with its issue")
    Do $ClassMethod(fixture, "RemoveIssues", trigger)
    Do $ClassMethod(fixture, "RemoveIssues", $Parameter(fixture, "KpiName"))
}

}
