/// Pins the paths of the reconcile (OcuDocket.Flow.Reconcile) that a decision kind of step 2a makes real, on an installed instance
/// of a stack, with the test decision zz-test-decision (records of OcuCandidate) and the test warning zz-test-warning (records of
/// OcuHumidPeriod) loaded together. A decision whose issue waits on its workflow task is listed once and never failed for its age.
/// The timer's close is due for a withdrawn or failed decision whose issue is in the status workflow with an analysis that waits,
/// and for no other issue that is not open. One kind's error stops no other kind, whether it comes before or after another kind's
/// writes: every kind is reconciled, the failed records' issues are closed, the first kind's error is the error of the run (a
/// general error that names the kind and carries no code of the product client), each kind's error is a warning in the event log,
/// and the writes stay. An error in step 1 (the read of a kind's records) or an exception in a kind's steps 3 to 6 is that kind's
/// error too: every other kind is reconciled and step 7 runs. A run whose budget is spent starts no kind and answers without error,
/// and a kind that keeps failing warns, and is answered as an error, once in 600 seconds. The issues are made by SQL
/// (ReconcileTest.SqlIssue), so no analysis of the product runs. STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches steps 1 and 2a
/// on, creates the permanent custom object OcuCandidate, creates and deletes product issues (the analyses of an issue go first),
/// revokes and grants the service account's select on the two head cubes' listings, compiles and removes three more issue KPI
/// declarations (OcuDocket.Test.Product.ZzBrokenKpi, ZzThrowingKpi and ZzThrowingFirstKpi) and five reconcile command classes (one
/// that marks a kind's steps 3 to 6, ZzInKindReconcile; one with no budget, ZzNoBudgetReconcile; one whose budget is spent once a
/// kind has started, ZzSpentInAnalysesReconcile; one that moves the clock past its budget after each kind, ZzOneKindReconcile; one
/// for an instance that is not ready, ZzNotReadyReconcile, all in OcuDocket.Test.Product), restarts the change item before each test (its memory of the warnings and of the next run's first kind
/// starts empty) and moves the clock's test offset. A run whose budget is spent after a kind leaves the rest to the next run, which
/// starts with them. It runs only where an install has ended and stops at
/// once on any other instance, before any change. The install's record ^OcuDocket.Config is put back and the fixtures' classes are
/// removed when the class ends. The helpers are ReconcileTest's. A product kind over a revoked listing fails too: the storm warning
/// shares the head cube OcuHumidPeriodHeads with the test warning and comes first in the run, and the pack-first list shares the head
/// cube OcuCandidateHeads with the test decision and comes before it, so the tests that revoke a listing
/// take the kinds that fail, in the run's order, from the loaded declarations (Failing) and assert the run's error against the first.
Class OcuDocket.Test.Tier3.Flow.CandidateReconcileTest Extends %UnitTest.TestCase
{

/// The helpers of the reconcile's tier 3 class, the fixture of the decision kind and the fixture of the warning kind.
Parameter Helpers = "OcuDocket.Test.Tier3.Flow.ReconcileTest";

Parameter Decision = "OcuDocket.Test.Product.CandidateKpiFixture";

Parameter Warning = "OcuDocket.Test.Product.IssueKpiFixture";

/// The logical names of the two head cubes.
Parameter DecisionCube = "OcuCandidateHeads";

Parameter WarningCube = "OcuHumidPeriodHeads";

/// The uid of the second test warning, and the uids of the issues the tests make by SQL.
Parameter SecondWarningUid = "zz-test-warning__zz-test_20261211T1000Z";

Parameter DecisionIssue = "zz-cr-decision";

Parameter FirstIssue = "zz-cr-first";

Parameter SecondIssue = "zz-cr-second";

/// The uid of the second test decision and the uid of its issue.
Parameter SecondDecisionUid = "zz-test-decision__zz-test_20261212";

Parameter SecondDecisionIssue = "zz-cr-second-decision";

/// The class of a third issue KPI declaration that the step 1 test compiles, and its head object: this class, whose ObjectName
/// names a table that does not exist, so that the read of the withdrawn and failed records of that kind (Closing) fails.
Parameter BrokenDeclaration = "OcuDocket.Test.Product.ZzBrokenKpi";

/// The class of a fourth issue KPI declaration, whose records are none and whose KpiNameOf throws when a kind's steps 3 to 6
/// (ReconcileKind) call it, the class of the reconcile command that marks those steps for it, and the class of a reconcile command
/// with a budget of 0 seconds.
Parameter ThrowingDeclaration = "OcuDocket.Test.Product.ZzThrowingKpi";

Parameter InKindCommand = "OcuDocket.Test.Product.ZzInKindReconcile";

Parameter NoBudgetCommand = "OcuDocket.Test.Product.ZzNoBudgetReconcile";

/// The class of a reconcile command that moves the clock past its budget after each kind it runs.
Parameter OneKindCommand = "OcuDocket.Test.Product.ZzOneKindReconcile";

/// The class of a fifth issue KPI declaration, whose KpiNameOf throws at every call (step 1 included), and the class of a
/// reconcile command whose budget is spent only for the analyses of a kind (StartAnalyses).
Parameter ThrowingFirstDeclaration = "OcuDocket.Test.Product.ZzThrowingFirstKpi";

Parameter SpentInAnalysesCommand = "OcuDocket.Test.Product.ZzSpentInAnalysesReconcile";

/// The class of a reconcile command for an instance that is not ready (an install's reconcile).
Parameter NotReadyCommand = "OcuDocket.Test.Product.ZzNotReadyReconcile";

Parameter ObjectName = "OcuZzNoSuchTable";

XData BrokenSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.IssueKpiDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter KindId = "zz-test-broken";
    Parameter HeadObject = "OcuDocket.Test.Tier3.Flow.CandidateReconcileTest";
    }
}

/// The declaration of the kind zz-test-throwing, over the head object of the test decision: it holds no record, and its KpiNameOf
/// throws only while a kind's steps 3 to 6 run under the command ZzInKindReconcile (which marks them in ^||ZzInKind of the change
/// item's job), so that those steps raise an exception and step 1 is clean.
XData ThrowingSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.CandidateKpiDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter KindId = "zz-test-throwing";
    ClassMethod KpiNameOf() As %String
    {
        If $Get(^||ZzInKind) Throw ##class(%Exception.General).%New("ZzThrowingKind", 5001, , "The test kind throws in its steps 3 to 6.")
        Quit ##super()
    }
    }
}

/// A reconcile command that marks each kind's steps 3 to 6 in ^||ZzInKind while they run, also when they throw.
XData InKindSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Reconcile
    {
    ClassMethod ReconcileKind(declaration As %String, ByRef changed As %Boolean, failedIssues As %DynamicArray, started As %String, Output cut As %Boolean) As %Status [ Private ]
    {
        Set ^||ZzInKind = 1
        Try {
            Set sc = ##super(declaration, .changed, failedIssues, started, .cut)
        } Catch exception {
            Kill ^||ZzInKind
            Throw exception
        }
        Kill ^||ZzInKind
        Quit sc
    }
    }
}

/// A reconcile command that moves the clock's test offset on by Budget seconds after each kind's steps 3 to 6, so that its own
/// budget (Spent, from the instant the run started) is spent once one kind has run.
XData OneKindSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Reconcile
    {
    ClassMethod ReconcileKind(declaration As %String, ByRef changed As %Boolean, failedIssues As %DynamicArray, started As %String, Output cut As %Boolean) As %Status [ Private ]
    {
        Set sc = ##super(declaration, .changed, failedIssues, started, .cut)
        Set ^OcuDocket.Clock("testOffset") = $Get(^OcuDocket.Clock("testOffset")) + ..#Budget
        Quit sc
    }
    }
}

/// The declaration of the kind zz-test-throwingfirst: its KpiNameOf throws at every call, so that step 1 (Closing) raises an
/// exception for it.
XData ThrowingFirstSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.CandidateKpiDeclaration
    {
    Parameter Step = "@STEP@";
    Parameter KindId = "zz-test-throwingfirst";
    ClassMethod KpiNameOf() As %String
    {
        Throw ##class(%Exception.General).%New("ZzThrowingFirstKind", 5001, , "The test kind throws in its step 1.")
    }
    }
}

/// A reconcile command whose budget is not spent before a kind starts, and is spent for everything a kind's steps 3 to 6 check.
XData SpentInAnalysesSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Reconcile
    {
    ClassMethod Spent(started As %String, now As %String) As %Boolean
    {
        Quit +$Get(^||ZzInKind)
    }
    ClassMethod ReconcileKind(declaration As %String, ByRef changed As %Boolean, failedIssues As %DynamicArray, started As %String, Output cut As %Boolean) As %Status [ Private ]
    {
        Set ^||ZzInKind = 1
        Try {
            Set sc = ##super(declaration, .changed, failedIssues, started, .cut)
        } Catch exception {
            Kill ^||ZzInKind
            Throw exception
        }
        Kill ^||ZzInKind
        Quit sc
    }
    }
}

/// A reconcile command for an instance that is not ready: Ready answers 0, as it does during an install.
XData NotReadySource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Reconcile
    {
    ClassMethod Ready() As %Boolean
    {
        Quit 0
    }
    }
}

/// A reconcile command whose budget is spent from its first instant.
XData NoBudgetSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Reconcile
    {
    Parameter Budget = 0;
    }
}

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = $ClassMethod(..#Decision, "Load")
    If $$$ISOK(sc) Set sc = $ClassMethod(..#Warning, "Attach")
    If $$$ISERR(sc) {
        Do $ClassMethod(..#Warning, "Detach")
        Do $ClassMethod(..#Decision, "Unload")
        Quit sc
    }
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    If ..Ready {
        Do ..Restore()
        Do $ClassMethod(..#Warning, "Detach")
        Do $ClassMethod(..#Decision, "Unload")
    }
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready {
        Do ..Restore()
        Do $$$AssertStatusOK(##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName")), "the change item starts, with no memory of an earlier warning")
        Do $$$AssertStatusOK($ClassMethod(..#Decision, "Reset"), "the decision KPI and its records start clean")
        Do $$$AssertStatusOK($ClassMethod(..#Warning, "Reset"), "the warning KPI and its records start clean")
    }
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready {
        Do ..Restore()
        Do $ClassMethod(..#Decision, "Reset")
        Do $ClassMethod(..#Warning, "Reset")
    }
    Quit $$$OK
}

/// Takes the clock's test offset away, removes the classes the tests compile and gives the service account its select on
/// both listings. It is safe to call at any time.
ClassMethod Restore()
{
    Kill ^OcuDocket.Clock("testOffset")
    For class = ..#BrokenDeclaration, ..#ThrowingDeclaration, ..#ThrowingFirstDeclaration, ..#InKindCommand, ..#NoBudgetCommand, ..#SpentInAnalysesCommand, ..#OneKindCommand, ..#NotReadyCommand {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(class)
    }
    For cube = ..#DecisionCube, ..#WarningCube {
        Do ##class(OcuDocket.Product.Cubes).GrantListing(##class(%DeepSee.Utils).%GetCubeClass(cube))
    }
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// A reconcile sent through the gate, and the gate's answer asserted. With a command class, that class's command is sent in its
/// place.
Method Reconcile(command As %String = "") As OcuDocket.Flow.Outcome
{
    If command = "" {
        Set outcome = $ClassMethod(..#Helpers, "ReconcileOutcome", .sc)
    } Else {
        Set sc = ##class(OcuDocket.Flow.Gate).Send($ClassMethod(command, "%New"), .outcome, 120)
        If '$IsObject($Get(outcome)) {
            Set outcome = ##class(OcuDocket.Flow.Outcome).%New()
            Set outcome.Outcome = "none"
        }
    }
    Do $$$AssertStatusOK(sc, "the gate answers")
    Quit outcome
}

/// A reconcile sent while the service account may not select from the listing of each cube of the comma separated list (the
/// product answers a kpiissues of that cube's KPI with an error). The grants are given again on every path. With a command class,
/// that class's command is the reconcile sent.
Method ReconcileRevoked(cubes As %String, command As %String = "") As OcuDocket.Flow.Outcome
{
    Set outcome = ""
    Do ##class(OcuDocket.Product.Client).Credentials(.user, .password)
    Try {
        For position = 1:1:$Length(cubes, ",") {
            Set table = $Translate(##class(%DeepSee.Utils).%GetCubeClass($Piece(cubes, ",", position)), ".", "_") _ ".Listing"
            Set revoked = ##class(%SQL.Statement).%ExecDirect(, "REVOKE SELECT ON " _ table _ " FROM " _ user)
            Do $$$AssertTrue(revoked.%SQLCODE >= 0, "the grant on " _ table _ " is revoked")
        }
        Set outcome = ..Reconcile(command)
    } Catch exception {
        Do $$$AssertFailure("the revoked reconcile raised " _ exception.DisplayString())
    }
    Do ..Restore()
    For position = 1:1:$Length(cubes, ",") {
        Set table = $Translate(##class(%DeepSee.Utils).%GetCubeClass($Piece(cubes, ",", position)), ".", "_") _ ".Listing"
        Do $$$AssertTrue($SYSTEM.SQL.Security.CheckPrivilege(user, 1, table, "s"), "the service account may select from " _ table _ " again")
    }
    If '$IsObject(outcome) {
        Set outcome = ##class(OcuDocket.Flow.Outcome).%New()
        Set outcome.Outcome = "none"
    }
    Quit outcome
}

/// Moves the clock's test offset so that the latest analysis of the issue was created the seconds ago, by the clock.
ClassMethod SetAge(issueUid As %String, seconds As %Integer)
{
    Kill ^OcuDocket.Clock("testOffset")
    Set started = ##class(OcuDocket.Product.Issues).AnalysisStarted(issueUid)
    Set ^OcuDocket.Clock("testOffset") = seconds - ##class(OcuDocket.Flow.Reconcile).Elapsed(started, ##class(OcuDocket.Core.Clock).Now())
}

/// The row of the test decision, or of the test warning when fixture is the warning's.
ClassMethod Row(uid As %String, fixture As %String = {..#Decision}) As %DynamicObject
{
    Quit $ClassMethod(..#Helpers, "Row", uid, fixture)
}

/// The count of entries of the event log of the type (2 an error, 3 a warning), written after the mark, that contain the text.
ClassMethod Logged(mark As %Integer, text As %String, type As %Integer) As %Integer
{
    Quit $ClassMethod(..#Helpers, "ErrorsLogged", mark, text, type)
}

/// The kinds a reconcile fails while the listing of each cube of the comma separated list is revoked, comma separated in the
/// order the run reconciles them (Subclasses.Loaded): the kind of every loaded issue KPI declaration whose head cube is one of them,
/// product kinds included.
ClassMethod Failing(cubes As %String) As %String
{
    Set revoked = "," _ $ZConvert(cubes, "U") _ ",", kinds = ""
    Set iterator = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.IssueKpiDeclaration").%GetIterator()
    While iterator.%GetNext(.index, .declaration) {
        Set cube = $ClassMethod(declaration, "CubeNameOf")
        If (cube '= "") && (revoked [ ("," _ $ZConvert(cube, "U") _ ",")) Set kinds = kinds _ $Select(kinds = "": "", 1: ",") _ $Parameter(declaration, "KindId")
    }
    Quit kinds
}

/// The run's error names the first of the failing kinds and no later one, and each of them is logged as one warning.
Method AssertKindErrors(mark As %Integer, failing As %String)
{
    Set firstKind = $Piece(failing, ",", 1)
    Do $$$AssertTrue(..Logged(mark, "The reconcile of the kind " _ firstKind _ " failed", 2) >= 1, "the error of the run is the first failing kind's, " _ firstKind _ " (" _ failing _ ")")
    For position = 1:1:$Length(failing, ",") {
        Set kind = $Piece(failing, ",", position)
        If position > 1 Do $$$AssertEquals(..Logged(mark, kind, 2), 0, "no error names the later failing kind " _ kind)
        Do $$$AssertEquals(..Logged(mark, kind, 3), 1, "one warning names the failing kind " _ kind)
    }
}

/// The state version's change number.
ClassMethod Version() As %Integer
{
    Quit $ClassMethod(..#Helpers, "Version")
}

/// A withdrawn test decision whose issue is in the status workflow (made by SQL) with a latest analysis of the status given.
Method WithdrawnWithIssue(analysisStatus As %String)
{
    Set uid = $Parameter(..#Decision, "Uid")
    Do $$$AssertStatusOK($ClassMethod(..#Decision, "Record", uid, , "withdrawn"), "a withdrawn decision is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", uid, ..#DecisionIssue, "workflow", analysisStatus, 1, ..#Decision), "it holds an issue in the status workflow whose analysis is " _ analysisStatus)
}

/// What the timer reads: the close the reconcile has due, and the reconciler's pending.
Method AssertDue(due As %Boolean, label As %String)
{
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconcile).CloseDue(), due, label _ ": Reconcile.CloseDue is " _ due)
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), due, label _ ": the timer's Pending is " _ due)
}

/// Three open records with an issue each, made by SQL and recorded: the test decision (analysis completed), the first test warning
/// (analysis completed) and the second test warning (analysis failed).
Method Prepare()
{
    Set decision = $Parameter(..#Decision, "Uid"), first = $Parameter(..#Warning, "Uid"), second = ..#SecondWarningUid
    Do $$$AssertStatusOK($ClassMethod(..#Decision, "Record", decision), "an open decision is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Warning, "Record", first), "a first open warning is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Warning, "Record", second), "a second open warning is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", decision, ..#DecisionIssue, "open", "completed", 1, ..#Decision), "the decision holds an open issue whose analysis completed")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", first, ..#FirstIssue, "open", "completed", 1, ..#Warning), "the first warning holds an open issue whose analysis completed")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", second, ..#SecondIssue, "open", "failed", 1, ..#Warning), "the second warning holds an open issue whose analysis failed")
}

/// DW-201: an open decision whose issue waits on its workflow task is listed once its record is found waiting, and a later
/// reconcile never fails it for its age.
Method TestADecisionWhoseIssueWaitsOnItsWorkflowIsListedAndNeverFailedForItsAge()
{
    If '..Guard() Quit
    Set uid = $Parameter(..#Decision, "Uid"), issueUid = ..#DecisionIssue
    Do $$$AssertStatusOK($ClassMethod(..#Decision, "Record", uid), "the open decision is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", uid, issueUid, "workflow", "workflow", 1, ..#Decision), "it holds an issue in the status workflow whose analysis waits on its task")
    Set version = ..Version()
    Set listedAt = "", updated = "", outcome = ""
    Try {
        // 200 seconds after the analysis was created, by the clock: past the 120 seconds an analysis that does not end may take.
        Do ..SetAge(issueUid, 200)
        Set outcome = ..Reconcile()
        Do $$$AssertEquals(outcome.Outcome, "applied", "200 s: the reconcile is applied")
        Do $$$AssertEquals(outcome.Changed, 1, "200 s: with changed 1")
        Set row = ..Row(uid)
        Do $$$AssertEquals(row.state, "open", "200 s: the decision is open")
        Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", row.listedAt), "200 s: and listed: " _ row.listedAt)
        Do $$$AssertEquals(..Version(), version + 1, "200 s: the state version moved once")
        Set listedAt = row.listedAt, updated = row.lastUpdatedTime
        // 300 seconds after: it is listed, so it is never failed for its age, and nothing is written.
        Do ..SetAge(issueUid, 300)
        Set outcome = ..Reconcile()
        Do $$$AssertEquals(outcome.Outcome, "applied", "300 s: the reconcile is applied")
        Do $$$AssertEquals(outcome.Changed, 0, "300 s: with changed 0")
    } Catch exception {
        Do $$$AssertFailure("the waiting decision test raised " _ exception.DisplayString())
    }
    Kill ^OcuDocket.Clock("testOffset")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state, "open", "300 s: the decision is still open")
    Do $$$AssertEquals(row.listedAt, listedAt, "300 s: and listed as it was")
    Do $$$AssertEquals(row.lastUpdatedTime, updated, "300 s: the record was not written")
    Do $$$AssertEquals(..Version(), version + 1, "300 s: and the state version did not move again")
}

/// R-7: the timer's close is due for a withdrawn decision whose issue is in the status workflow with an analysis that waits on its
/// task, as closeissue closes and cleans such an issue.
Method TestTheCloseOfAWithdrawnDecisionWhoseIssueWaitsOnItsWorkflowIsDue()
{
    If '..Guard() Quit
    Do ..WithdrawnWithIssue("workflow")
    Do ..AssertDue(1, "withdrawn")
}

/// R-7: the same for a decision failed with the cause product.
Method TestTheCloseOfAFailedDecisionWhoseIssueWaitsOnItsWorkflowIsDue()
{
    If '..Guard() Quit
    Set uid = $Parameter(..#Decision, "Uid")
    Do $$$AssertStatusOK($ClassMethod(..#Decision, "Record", uid), "an open decision is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", uid, ..#DecisionIssue, "workflow", "workflow", 1, ..#Decision), "it holds an issue in the status workflow whose analysis waits on its task")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordFailed($Parameter(..#Decision, "Object"), uid, "product", .written), "the decision is failed with the cause product")
    Do ..AssertDue(1, "failed")
}

/// R-7: an issue that is not open and does not wait on its workflow task is never due, so the timer never queues a close the
/// product refuses: a failed workflow action, a workflow action that has been triggered, and the status workflow with an analysis
/// that failed.
Method TestTheCloseOfAnIssueThatDoesNotWaitOnItsWorkflowIsNotDue()
{
    If '..Guard() Quit
    Set issueUid = ..#DecisionIssue, fixture = ..#Decision
    Do ..WithdrawnWithIssue("workflow")
    Do ..AssertDue(1, "waiting")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetIssueStatus", issueUid, "workflow action error"), "the issue's workflow action failed")
    Do ..AssertDue(0, "workflow action error")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetIssueStatus", issueUid, "workflow action triggered"), "the issue's workflow action was triggered")
    Do ..AssertDue(0, "workflow action triggered")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetIssueStatus", issueUid, "workflow"), "the issue is in the status workflow again")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetAnalysisStatus", issueUid, "failed"), "and its analysis failed")
    Do ..AssertDue(0, "workflow with a failed analysis")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetAnalysisStatus", issueUid, "workflow"), "its analysis waits on the task again")
    Do ..AssertDue(1, "waiting again")
}

/// R-10 and AD-7 (an error after a write): the first kind's error stops no other kind. Every kind over the decision cube fails in
/// its kpiissues: the decision kind, and any product kind over that cube, which may come before it (a job of step 2a). The warnings
/// are listed and failed all the same, the failed one's issue is closed in the same run, the run answers the first failing kind's
/// error and the state version moves for the writes.
Method TestAKindThatFailsAfterAnotherKindWroteStopsNoOtherKind()
{
    If '..Guard() Quit
    Set decision = $Parameter(..#Decision, "Uid"), first = $Parameter(..#Warning, "Uid"), second = ..#SecondWarningUid
    Do ..Prepare()
    Set failing = ..Failing(..#DecisionCube)
    Do $$$AssertTrue(("," _ failing _ ",") [ ("," _ $Parameter(..#Decision, "Kind") _ ","), "the decision kind is among the kinds that fail: " _ failing)
    Set version = ..Version(), mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set outcome = ..ReconcileRevoked(..#DecisionCube)
    Do $$$AssertEquals(outcome.Outcome, "failed", "the reconcile fails with the first kind's error")
    Do $$$AssertEquals(outcome.Changed, 1, "and says that it changed what a reader sees")
    Do $$$AssertEquals(..Version(), version + 1, "the state version moved once for the writes")
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", ..Row(first, ..#Warning).listedAt), "the first warning is listed")
    Set row = ..Row(second, ..#Warning)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "the second warning is failed with the cause product")
    Set issue = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status, resolutionType", ..#SecondIssue)
    Do $$$AssertEquals(issue.status, "closed", "the second warning's issue is closed in this run")
    Do $$$AssertNotEquals(issue.resolutionType, "noLongerValid", "by closeissue, not by the product's own close: " _ issue.resolutionType)
    Set row = ..Row(decision)
    Do $$$AssertEquals(row.state _ "|" _ row.listedAt, "open|", "the decision is open and not listed")
    Do ..AssertKindErrors(mark, failing)
    Do $$$AssertEquals(..Logged(mark, "zz-test-warning", 2), 0, "no error names the warning kind")
    Do $$$AssertEquals(..Logged(mark, "zz-test-warning", 3), 0, "no warning names the warning kind")
    Do $$$AssertEquals(..Logged(mark, "a later reconcile tries again", 3), 0, "and no warning says that a later reconcile tries again")
}

/// R-10 and AD-7 (an error after a write): the writes of an earlier kind stay when a later kind fails. The decision kind comes
/// first: it lists one decision and fails a second, whose issue step 7 closes. The warning kind comes next, and its kpiissues
/// fails. The run answers the error of the first kind that fails (the warning kind's, or a product kind's over the same listing
/// that comes before it), and the state version moves for the decision kind's writes.
Method TestTheWritesOfAnEarlierKindStayWhenALaterKindFails()
{
    If '..Guard() Quit
    Set decision = $Parameter(..#Decision, "Uid"), second = ..#SecondDecisionUid, warning = $Parameter(..#Warning, "Uid")
    Do $$$AssertStatusOK($ClassMethod(..#Decision, "Record", decision), "an open decision is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Decision, "Record", second), "a second open decision is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Warning, "Record", warning), "an open warning is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", decision, ..#DecisionIssue, "open", "completed", 1, ..#Decision), "the decision holds an open issue whose analysis completed")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", second, ..#SecondDecisionIssue, "open", "failed", 1, ..#Decision), "the second decision holds an open issue whose analysis failed")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", warning, ..#FirstIssue, "open", "completed", 1, ..#Warning), "the warning holds an open issue whose analysis completed")
    Set failing = ..Failing(..#WarningCube)
    Do $$$AssertEquals($Piece(failing, ",", *), $Parameter(..#Warning, "Kind"), "the warning kind is the last kind that fails: " _ failing)
    Do $$$AssertNotTrue(("," _ failing _ ",") [ ("," _ $Parameter(..#Decision, "Kind") _ ","), "and the decision kind does not fail: " _ failing)
    Set version = ..Version(), mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set outcome = ..ReconcileRevoked(..#WarningCube)
    Do $$$AssertEquals(outcome.Outcome, "failed", "the reconcile fails with the later kind's error")
    Do $$$AssertEquals(outcome.Changed, 1, "and says that it changed what a reader sees")
    Do $$$AssertEquals(..Version(), version + 1, "the state version moved once for the earlier kind's writes")
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", ..Row(decision).listedAt), "the decision is listed")
    Set row = ..Row(second)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "the second decision is failed with the cause product")
    Set issue = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status, resolutionType", ..#SecondDecisionIssue)
    Do $$$AssertEquals(issue.status, "closed", "the second decision's issue is closed in this run")
    Do $$$AssertNotEquals(issue.resolutionType, "noLongerValid", "by closeissue, not by the product's own close: " _ issue.resolutionType)
    Set row = ..Row(warning, ..#Warning)
    Do $$$AssertEquals(row.state _ "|" _ row.listedAt, "open|", "the warning is open and not listed")
    Do ..AssertKindErrors(mark, failing)
    Do $$$AssertEquals(..Logged(mark, "zz-test-decision", 2), 0, "no error names the decision kind")
    Do $$$AssertEquals(..Logged(mark, "zz-test-warning", 3), 1, "one warning names the warning kind")
    Do $$$AssertEquals(..Logged(mark, "zz-test-decision", 3), 0, "no warning names the decision kind")
}

/// DW-217: a kind whose step 1 fails stops no other kind. A third issue KPI declaration, compiled for this test, names a head object
/// whose table does not exist, so that Closing cannot read its withdrawn and failed records. The decision and the warnings are
/// listed and failed all the same, one warning names the broken kind, and the run answers its kind error. A repeat in the same job
/// within 600 seconds, the step 1 failure still there, warns nothing and answers OK (F-5).
Method TestAnErrorInStepOneOfOneKindStopsNoOtherKind()
{
    If '..Guard() Quit
    Set decision = $Parameter(..#Decision, "Uid"), first = $Parameter(..#Warning, "Uid"), second = ..#SecondWarningUid
    Do ..Prepare()
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#BrokenDeclaration, $ClassMethod(fixture, "Source", $ClassName(), "BrokenSource", ..#BrokenDeclaration, "", 1)), "a declaration whose head table does not exist is compiled")
    Do $$$AssertTrue(##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.IssueKpiDeclaration").%Size() >= 3, "and it is loaded with the decision and the warning declarations")
    Set version = ..Version(), mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set outcome = ..Reconcile()
    Set again = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set repeat = ..Reconcile()
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#BrokenDeclaration)
    Do $$$AssertEquals(repeat.Outcome, "applied", "again: the repeat of the step 1 failure answers OK")
    Do $$$AssertEquals(..Logged(again, "The reconcile of the kind", 3), 0, "again: and no kind warned")
    Do $$$AssertEquals(outcome.Outcome, "failed", "the reconcile fails with the broken kind's error")
    Do $$$AssertEquals(outcome.Changed, 1, "and says that it changed what a reader sees")
    Do $$$AssertEquals(..Version(), version + 1, "the state version moved once for the writes")
    Do $$$AssertTrue(..Logged(mark, ..#ObjectName, 2) >= 1, "the error in the event log is the read of the missing table")
    Do $$$AssertTrue(..Logged(mark, "The reconcile of the kind zz-test-broken failed", 2) >= 1, "and the run's error names the broken kind")
    Do $$$AssertEquals(..Logged(mark, "zz-test-broken", 3), 1, "one warning names the broken kind")
    Do $$$AssertEquals(..Logged(mark, "The reconcile of the kind", 3), 1, "and no other kind has a warning")
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", ..Row(decision).listedAt), "the decision is listed")
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", ..Row(first, ..#Warning).listedAt), "the first warning is listed")
    Set row = ..Row(second, ..#Warning)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "the second warning is failed with the cause product")
    Set issue = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status, resolutionType", ..#SecondIssue)
    Do $$$AssertEquals(issue.status, "closed", "and step 7 closed its issue")
}

/// DW-217: a kind that throws in its steps 3 to 6 stops no other kind and not step 7. A declaration whose KpiNameOf throws while
/// ReconcileKind runs (a reconcile command that marks those steps, ZzInKindReconcile, is sent through the gate) is loaded beside the
/// decision and warning kinds. The other kinds are listed and failed, the failed warning's issue is closed, one warning names the
/// throwing kind, and the run answers its kind error.
Method TestAKindThatThrowsInItsStepsThreeToSixStopsNoOtherKindAndNotStepSeven()
{
    If '..Guard() Quit
    Set decision = $Parameter(..#Decision, "Uid"), first = $Parameter(..#Warning, "Uid"), second = ..#SecondWarningUid
    Do ..Prepare()
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#ThrowingDeclaration, $ClassMethod(fixture, "Source", $ClassName(), "ThrowingSource", ..#ThrowingDeclaration, "", $Parameter(..#Decision, "Step"))), "a declaration whose steps 3 to 6 throw is compiled")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#InKindCommand, $ClassMethod(fixture, "Source", $ClassName(), "InKindSource", ..#InKindCommand, "", 1)), "a reconcile command that marks a kind's steps 3 to 6 is compiled")
    Do $$$AssertTrue(##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.IssueKpiDeclaration").%Size() >= 3, "and it is loaded with the decision and the warning declarations")
    Set version = ..Version(), mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set sc = ##class(OcuDocket.Flow.Gate).Send($ClassMethod(..#InKindCommand, "%New"), .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#InKindCommand)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#ThrowingDeclaration)
    Do $$$AssertEquals(outcome.Outcome, "failed", "the reconcile fails with the throwing kind's error")
    Do $$$AssertEquals(outcome.Changed, 1, "and says that it changed what a reader sees")
    Do $$$AssertEquals(..Version(), version + 1, "the state version moved once for the writes")
    Do $$$AssertTrue(..Logged(mark, "The reconcile of the kind zz-test-throwing failed", 2) >= 1, "the run's error names the throwing kind")
    Do $$$AssertEquals(..Logged(mark, "zz-test-throwing", 3), 1, "one warning names the throwing kind")
    Do $$$AssertEquals(..Logged(mark, "The reconcile of the kind", 3), 1, "and no other kind has a warning")
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", ..Row(decision).listedAt), "the decision is listed")
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", ..Row(first, ..#Warning).listedAt), "the first warning is listed")
    Set row = ..Row(second, ..#Warning)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "the second warning is failed with the cause product")
    Set issue = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status, resolutionType", ..#SecondIssue)
    Do $$$AssertEquals(issue.status, "closed", "and step 7 closed its issue")
}

/// DW-217: a kind that throws in step 1 stops no other kind's issues from closing, and the timer's close stays due for the other
/// kinds. A declaration whose KpiNameOf throws at every call is loaded with a declaration whose head table does not exist, beside
/// the decision and warning kinds. A withdrawn decision's issue is due while both fail (Closing counts a failing kind as none);
/// the run fails, one warning names each failing kind and no other kind, and step 1 closes the withdrawn decision's issue. That the
/// other kinds' steps 3 to 6 and step 7 run after a step 1 failure is TestAnErrorInStepOneOfOneKindStopsNoOtherKind's.
Method TestAKindThatThrowsInStepOneStopsNoOtherKindAndTheCloseOfAnotherKindStaysDue()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#BrokenDeclaration, $ClassMethod(fixture, "Source", $ClassName(), "BrokenSource", ..#BrokenDeclaration, "", 1)), "a declaration whose head table does not exist is compiled")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#ThrowingFirstDeclaration, $ClassMethod(fixture, "Source", $ClassName(), "ThrowingFirstSource", ..#ThrowingFirstDeclaration, "", $Parameter(..#Decision, "Step"))), "a declaration whose step 1 throws is compiled")
    Do ..WithdrawnWithIssue("workflow")
    Do ..AssertDue(1, "with a returning and a throwing kind in step 1")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#BrokenDeclaration)
    Do ..AssertDue(1, "with a throwing kind in step 1")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#BrokenDeclaration, $ClassMethod(fixture, "Source", $ClassName(), "BrokenSource", ..#BrokenDeclaration, "", 1)), "the broken declaration is compiled again")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set outcome = ..Reconcile()
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#BrokenDeclaration)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#ThrowingFirstDeclaration)
    Do $$$AssertEquals(outcome.Outcome, "failed", "the reconcile fails with the first failing kind's error")
    Do $$$AssertEquals(..Logged(mark, "zz-test-throwingfirst", 3), 1, "one warning names the kind that throws in step 1")
    Do $$$AssertEquals(..Logged(mark, "zz-test-broken", 3), 1, "one warning names the kind whose step 1 fails")
    Do $$$AssertEquals(..Logged(mark, "The reconcile of the kind", 3), 2, "and no other kind has a warning")
    Set issue = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status, resolutionType", ..#DecisionIssue)
    Do $$$AssertEquals(issue.status, "closed", "the withdrawn decision's issue is closed in the same run")
}

/// A-4 (F-6): a budget that is spent while a kind runs starts no further analysis. A reconcile command whose budget is spent for
/// every call that StartAnalyses makes is sent through the gate with an open decision that holds an issue with no analysis, the
/// decision written ReadyWithin seconds and more ago by the clock. No analysis is started, the decision does not hold the issue's
/// uid and is not failed for its age (DW-435: the product holds its issue, whose analysis the budget left unstarted), the run
/// answers without error and nothing is warned.
Method TestARunWhoseBudgetIsSpentWhileAKindRunsStartsNoAnalysis()
{
    If '..Guard() Quit
    Set uid = $Parameter(..#Decision, "Uid"), issueUid = ..#DecisionIssue
    Do $$$AssertStatusOK($ClassMethod(..#Decision, "Record", uid), "an open decision is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", uid, issueUid, "open", "", 0, ..#Decision), "it holds an open issue with no analysis, not recorded on it")
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#SpentInAnalysesCommand, $ClassMethod(fixture, "Source", $ClassName(), "SpentInAnalysesSource", ..#SpentInAnalysesCommand, "", 1)), "a reconcile command whose budget is spent in StartAnalyses is compiled")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set ^OcuDocket.Clock("testOffset") = 200
    Set sc = ##class(OcuDocket.Flow.Gate).Send($ClassMethod(..#SpentInAnalysesCommand, "%New"), .outcome, 120)
    Kill ^OcuDocket.Clock("testOffset")
    Do $$$AssertStatusOK(sc, "the gate answers")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#SpentInAnalysesCommand)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the run is applied")
    Do $$$AssertEquals(..Logged(mark, "The reconcile of the kind", 3), 0, "no kind warned")
    Do $$$AssertEquals(..Logged(mark, "The reconcile of the kind", 2), 0, "and no error names a kind")
    Do $$$AssertEquals(##class(OcuDocket.Test.Tier3.Flow.DecisionFlowTest).Analyses(issueUid).%Size(), 0, "no analysis was started")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.issueUid, "", "and the decision does not hold the issue")
    Do $$$AssertEquals(row.state, "open", "nor is it failed 200 s after it was written: its analysis was left to the next run")
}

/// A-4 (F-6): a run whose budget is spent starts no kind, and answers without error. A reconcile command with a budget of 0 is
/// sent through the gate with waiting records of two kinds and a withdrawn decision whose issue the product can close. Step 1
/// closes that issue all the same, no record is listed or failed, nothing is warned or logged as an error, the state version does
/// not move, and the next plain reconcile lists the records.
Method TestARunWhoseBudgetIsSpentStartsNoKindAndAnswersWithoutError()
{
    If '..Guard() Quit
    Set decision = $Parameter(..#Decision, "Uid"), first = $Parameter(..#Warning, "Uid"), second = ..#SecondWarningUid, withdrawn = ..#SecondDecisionUid
    Do ..Prepare()
    Do $$$AssertStatusOK($ClassMethod(..#Decision, "Record", withdrawn, , "withdrawn"), "a withdrawn decision is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", withdrawn, ..#SecondDecisionIssue, "open", "completed", 1, ..#Decision), "it holds an open issue whose analysis completed")
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#NoBudgetCommand, $ClassMethod(fixture, "Source", $ClassName(), "NoBudgetSource", ..#NoBudgetCommand, "", 1)), "a reconcile command with a budget of 0 is compiled")
    Do $$$AssertEquals($Parameter(..#NoBudgetCommand, "Budget"), 0, "its budget is 0")
    Set version = ..Version(), mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set sc = ##class(OcuDocket.Flow.Gate).Send($ClassMethod(..#NoBudgetCommand, "%New"), .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#NoBudgetCommand)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the run is applied")
    Do $$$AssertEquals(outcome.Changed, 0, "with changed 0")
    Do $$$AssertEquals(..Version(), version, "and the state version did not move")
    Do $$$AssertEquals(..Logged(mark, "The reconcile of the kind", 3), 0, "no kind warned")
    Do $$$AssertEquals(..Logged(mark, "The reconcile of the kind", 2), 0, "and no error names a kind")
    Do $$$AssertEquals(..Row(decision).listedAt, "", "the decision is not listed")
    Do $$$AssertEquals(..Row(first, ..#Warning).listedAt, "", "the first warning is not listed")
    Set row = ..Row(second, ..#Warning)
    Do $$$AssertEquals(row.state _ "|" _ row.listedAt, "open|", "the second warning is open, not listed and not failed")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Immediate(), 1, "the records left waiting keep the timer queuing the next reconcile (AD-7)")
    Set issue = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status, resolutionType", ..#SecondDecisionIssue)
    Do $$$AssertEquals(issue.status, "closed", "step 1 ran: the withdrawn decision's issue is closed")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "the next plain reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "with changed 1")
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", ..Row(decision).listedAt), "and lists the decision")
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", ..Row(first, ..#Warning).listedAt), "and the first warning")
}

/// A-4 (F-6) and DW-434: a run whose own budget is spent once a kind has run starts no further kind, and the next run starts with
/// the first kind it left. A reconcile command that moves the clock on by Budget seconds after each kind (ZzOneKindReconcile) is
/// sent through the gate once for each loaded kind, over Prepare's records: after run r the kinds of the first r places of the
/// declarations' order have run and no later one, so the decision and the first warning are listed from the runs of their kinds'
/// places on and not before. Every run is applied and nothing is warned; a plain reconcile after them is applied.
Method TestARunWhoseBudgetIsSpentAfterAKindLeavesTheRestToTheNextRunWhichStartsWithThem()
{
    If '..Guard() Quit
    Set decision = $Parameter(..#Decision, "Uid"), first = $Parameter(..#Warning, "Uid")
    Do ..Prepare()
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#OneKindCommand, $ClassMethod(fixture, "Source", $ClassName(), "OneKindSource", ..#OneKindCommand, "", 1)), "a reconcile command that moves the clock past its budget after each kind is compiled")
    Set declarations = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.IssueKpiDeclaration"), count = declarations.%Size()
    Set decisionAt = 0, warningAt = 0
    For index = 0:1:count - 1 {
        Set kind = $Parameter(declarations.%Get(index), "KindId")
        If kind = $Parameter(..#Decision, "Kind") Set decisionAt = index + 1
        If kind = $Parameter(..#Warning, "Kind") Set warningAt = index + 1
    }
    Do $$$AssertTrue(decisionAt && warningAt, "the decision kind (place " _ decisionAt _ ") and the warning kind (place " _ warningAt _ ") are among the " _ count _ " loaded kinds")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    For run = 1:1:count {
        Set sc = ##class(OcuDocket.Flow.Gate).Send($ClassMethod(..#OneKindCommand, "%New"), .outcome, 120)
        Do $$$AssertStatusOK(sc, "run " _ run _ ": the gate answers")
        Do $$$AssertEquals(outcome.Outcome, "applied", "run " _ run _ ": the run is applied")
        Do $$$AssertEquals($ClassMethod(..#Helpers, "IsInstant", ..Row(decision).listedAt), (run >= decisionAt), "run " _ run _ ": the decision kind (place " _ decisionAt _ ") has run from its own run on, and not before")
        Do $$$AssertEquals($ClassMethod(..#Helpers, "IsInstant", ..Row(first, ..#Warning).listedAt), (run >= warningAt), "run " _ run _ ": the warning kind (place " _ warningAt _ ") has run from its own run on, and not before")
    }
    Kill ^OcuDocket.Clock("testOffset")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#OneKindCommand)
    Do $$$AssertEquals(..Logged(mark, "The reconcile of the kind", 3), 0, "no kind warned")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "a plain reconcile after them is applied")
}

/// F-2 (Epic 10 A-2): a kind whose analyses the budget cut inside StartAnalyses is the next run's first kind. The decision's issue
/// holds no analysis, and a reconcile command whose budget is spent once a kind's steps have begun (ZzSpentInAnalysesReconcile)
/// cuts the decision kind, which is not the first kind of the declarations: the decision is neither recorded nor listed, and the
/// first warning, whose kind comes later, is listed. The issue is then given a completed analysis, and the next run, a command
/// whose budget is spent after one kind (ZzOneKindReconcile), runs one kind only: the decision kind, so the decision is listed.
Method TestAKindWhoseAnalysesTheBudgetCutIsTheNextRunsFirstKind()
{
    If '..Guard() Quit
    Set decision = $Parameter(..#Decision, "Uid"), first = $Parameter(..#Warning, "Uid"), issueUid = ..#DecisionIssue
    Set declarations = ##class(OcuDocket.Core.Subclasses).Loaded("OcuDocket.Ops.IssueKpiDeclaration"), decisionAt = 0
    For index = 0:1:declarations.%Size() - 1 {
        If $Parameter(declarations.%Get(index), "KindId") = $Parameter(..#Decision, "Kind") Set decisionAt = index + 1
    }
    Do $$$AssertTrue(decisionAt > 1, "the decision kind is not the first of the loaded kinds (place " _ decisionAt _ ")")
    Do $$$AssertStatusOK($ClassMethod(..#Decision, "Record", decision), "an open decision is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Warning, "Record", first), "a first open warning is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", decision, issueUid, "open", "", 0, ..#Decision), "the decision holds an open issue with no analysis, not recorded on it")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", first, ..#FirstIssue, "open", "completed", 1, ..#Warning), "the first warning holds an open issue whose analysis completed")
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#SpentInAnalysesCommand, $ClassMethod(fixture, "Source", $ClassName(), "SpentInAnalysesSource", ..#SpentInAnalysesCommand, "", 1)), "a reconcile command whose budget is spent in StartAnalyses is compiled")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#OneKindCommand, $ClassMethod(fixture, "Source", $ClassName(), "OneKindSource", ..#OneKindCommand, "", 1)), "a reconcile command that moves the clock past its budget after each kind is compiled")
    Set outcome = ..Reconcile(..#SpentInAnalysesCommand)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the run whose budget the analyses spent is applied")
    Do $$$AssertEquals(..Row(decision).issueUid, "", "it started no analysis of the decision, so the decision does not hold the issue")
    Do $$$AssertEquals(..Row(decision).listedAt, "", "and the decision is not listed")
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", ..Row(first, ..#Warning).listedAt), "the first warning, whose kind comes after it, is listed")
    Do $$$AssertStatusOK($ClassMethod(..#Decision, "AddAnalysis", issueUid, 1, "completed"), "the decision's issue is given an analysis that completed")
    Set outcome = ..Reconcile(..#OneKindCommand)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the next run, which runs one kind, is applied")
    Set row = ..Row(decision)
    Do $$$AssertEquals(row.issueUid, issueUid, "its one kind is the decision kind: the decision holds its issue")
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", row.listedAt), "and is listed")
    Kill ^OcuDocket.Clock("testOffset")
}

/// DW-436: an install's reconcile answers every kind's error. A reconcile command for an instance that is not ready (Ready
/// answers 0) runs twice within 600 seconds while the decision cube's listing is revoked: each run fails with the first failing
/// kind's error and warns for each failing kind.
Method TestAKindThatKeepsFailingBeforeTheInstanceIsReadyIsAnsweredOnEveryRun()
{
    If '..Guard() Quit
    Do ..Prepare()
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set failing = ..Failing(..#DecisionCube)
    For run = 1, 2 {
        Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#NotReadyCommand, $ClassMethod(fixture, "Source", $ClassName(), "NotReadySource", ..#NotReadyCommand, "", 1)), "run " _ run _ ": a reconcile command for an instance that is not ready is compiled (ReconcileRevoked removes it)")
        Do $$$AssertEquals($ClassMethod(..#NotReadyCommand, "Ready"), 0, "run " _ run _ ": it is not ready")
        Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
        Set outcome = ..ReconcileRevoked(..#DecisionCube, ..#NotReadyCommand)
        Do $$$AssertEquals(outcome.Outcome, "failed", "run " _ run _ ": the reconcile fails with the kind's error")
        Do ..AssertKindErrors(mark, failing)
    }
}

/// F-5: a kind that keeps failing warns, and the run answers its error, the first time and then once in 600 seconds. The decision
/// cube's listing is revoked, so the decision kind and the test job's kind fail in each run of one change item job. The second
/// run writes no warning and answers OK; a run in which the kinds succeed forgets them, so the next failure warns again; and a run
/// 600 seconds later warns again.
Method TestAKindThatKeepsFailingWarnsOnceInSixHundredSeconds()
{
    If '..Guard() Quit
    Do ..Prepare()
    Set failing = ..Failing(..#DecisionCube), kind = $Parameter(..#Decision, "Kind"), decision = $Parameter(..#Decision, "Uid")
    Do $$$AssertTrue(("," _ failing _ ",") [ ("," _ kind _ ","), "the decision kind fails while its listing is revoked: " _ failing)
    // The first run.
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set outcome = ..ReconcileRevoked(..#DecisionCube)
    Do $$$AssertEquals(outcome.Outcome, "failed", "first: the reconcile fails")
    Do ..AssertKindErrors(mark, failing)
    // The same kinds fail again within 600 seconds.
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set outcome = ..ReconcileRevoked(..#DecisionCube)
    Do $$$AssertEquals(outcome.Outcome, "applied", "again: the repeat answers OK")
    Do $$$AssertEquals(..Logged(mark, "The reconcile of the kind", 2), 0, "again: no error is logged for it")
    Do $$$AssertEquals(..Logged(mark, "The reconcile of the kind", 3), 0, "again: and no warning names any of the failing kinds (" _ failing _ ")")
    // A run in which the kinds succeed forgets them.
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "healthy: the reconcile is applied")
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", ..Row(decision).listedAt), "healthy: the decision kind ran and listed the decision")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set outcome = ..ReconcileRevoked(..#DecisionCube)
    Do $$$AssertEquals(outcome.Outcome, "failed", "after a healthy run: the reconcile fails again")
    Do ..AssertKindErrors(mark, failing)
    // 600 seconds later, by the clock.
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set ^OcuDocket.Clock("testOffset") = 600
    Set outcome = ..ReconcileRevoked(..#DecisionCube)
    Do $$$AssertEquals(outcome.Outcome, "failed", "600 s later: the reconcile fails")
    Do ..AssertKindErrors(mark, failing)
}

/// The run answers the first kind's error also when step 7's close is refused: every kind over the decision cube fails (the
/// decision kind among them), and the second warning, whose issue is in the status workflow with a failed analysis (the product
/// refuses its close, DW-200), is failed in step 6 and cannot be closed in step 7. The error of the run names the first failing
/// kind, not the close that the product refused.
Method TestTheRunAnswersTheFirstKindsErrorWhenTheCloseOfStepSevenIsRefused()
{
    If '..Guard() Quit
    Set decision = $Parameter(..#Decision, "Uid"), second = ..#SecondWarningUid
    Do $$$AssertStatusOK($ClassMethod(..#Decision, "Record", decision), "an open decision is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Warning, "Record", second), "an open warning is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", decision, ..#DecisionIssue, "open", "completed", 1, ..#Decision), "the decision holds an open issue whose analysis completed")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", second, ..#SecondIssue, "workflow", "failed", 1, ..#Warning), "the warning holds an issue in the status workflow whose analysis failed")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Settled(..#SecondIssue), 1, "step 7 will try to close it")
    Set failing = ..Failing(..#DecisionCube)
    Do $$$AssertTrue(("," _ failing _ ",") [ ("," _ $Parameter(..#Decision, "Kind") _ ","), "the decision kind is among the kinds that fail: " _ failing)
    Set version = ..Version(), mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set outcome = ..ReconcileRevoked(..#DecisionCube)
    Do $$$AssertEquals(outcome.Outcome, "failed", "the reconcile fails")
    Do $$$AssertEquals(outcome.Changed, 1, "and says that it changed what a reader sees")
    Do $$$AssertEquals(..Version(), version + 1, "the state version moved once for the failed warning")
    Set row = ..Row(second, ..#Warning)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "the warning is failed with the cause product")
    Set issue = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status", ..#SecondIssue)
    Do $$$AssertEquals(issue.status, "workflow", "step 7's close was refused: the issue is as it was")
    Do $$$AssertEquals(..Row(decision).listedAt, "", "the decision is not listed")
    Do ..AssertKindErrors(mark, failing)
    Do $$$AssertEquals(..Logged(mark, "zz-test-warning", 2), 0, "and no error names the warning kind")
}

/// R-10: the error of the run holds the kind's error text, but no code of the product's client: a not-found of one kind would
/// otherwise make the whole run a refusal (Changes.Handle), which drops the state version's move for the writes of the other kinds.
Method TestTheErrorOfAKindIsAGeneralErrorThatNamesTheKindAndCarriesNoCode()
{
    If '..Guard() Quit
    Set declaration = $Parameter(..#Decision, "Declaration")
    For code = "not-found", "internal" {
        Set kindSC = ##class(OcuDocket.Api.CodedError).%New(code).AsStatus()
        Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(kindSC), code, code _ ": the kind's own error carries the code")
        Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
        Set runSC = ##class(OcuDocket.Flow.Reconcile).KindError(declaration, kindSC)
        Do $$$AssertStatusNotOK(runSC, code _ ": the run's error is an error")
        Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(runSC), "", code _ ": and carries no code, so the run is no refusal")
        Set text = $System.Status.GetErrorText(runSC)
        Do $$$AssertEquals($Piece(text, ": ", 2, *), "The reconcile of the kind zz-test-decision failed: OcuDocket coded error " _ code, code _ ": and names the kind and keeps the kind's error text, with one error prefix only: " _ text)
        Do $$$AssertEquals($System.Status.GetErrorCodes(runSC), 5001, code _ ": as a general error (code 5001)")
        Do $$$AssertEquals(..Logged(mark, "The reconcile of the kind zz-test-decision failed", 3), 1, code _ ": and one warning was logged")
    }
}

/// R-10: every kind fails, and each is logged. The error of the run is the first kind's (the decision kind's, or a product kind's
/// over a revoked listing that comes before it), nothing is written, and the state version does not move.
Method TestEveryKindThatFailsIsLoggedAndTheRunAnswersTheFirstError()
{
    If '..Guard() Quit
    Set first = $Parameter(..#Warning, "Uid")
    Do ..Prepare()
    Set cubes = ..#DecisionCube _ "," _ ..#WarningCube
    Set failing = ..Failing(cubes)
    Do $$$AssertEquals($Piece(failing, ",", *-2, *), $Parameter(..#Decision, "Kind") _ "," _ $Parameter(..#Decision, "JobKind") _ "," _ $Parameter(..#Warning, "Kind"), "the decision kind, the test job's kind (on the same cube) and then the warning kind are the last kinds that fail: " _ failing)
    Set version = ..Version(), mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set outcome = ..ReconcileRevoked(cubes)
    Do $$$AssertEquals(outcome.Outcome, "failed", "the reconcile fails")
    Do $$$AssertEquals(outcome.Changed, 0, "with changed 0")
    Do $$$AssertEquals(..Version(), version, "and the state version did not move")
    Do $$$AssertEquals(..Row(first, ..#Warning).listedAt, "", "the first warning is not listed")
    Do ..AssertKindErrors(mark, failing)
    Do $$$AssertEquals(..Logged(mark, "zz-test-warning", 2), 0, "and no error names the warning kind")
    Do $$$AssertEquals(..Logged(mark, "zz-test-decision", 3), 1, "one warning names the decision kind")
    Do $$$AssertEquals(..Logged(mark, "zz-test-warning", 3), 1, "and one names the warning kind")
}

/// AD-7 (a repeated run): after the error of the first kind, with the grant given again, the next reconcile does the rest and
/// writes no record twice.
Method TestARepeatedReconcileDoesTheRestAfterAKindFailed()
{
    If '..Guard() Quit
    Set decision = $Parameter(..#Decision, "Uid"), first = $Parameter(..#Warning, "Uid"), second = ..#SecondWarningUid
    Do ..Prepare()
    Set outcome = ..ReconcileRevoked(..#DecisionCube)
    Do $$$AssertEquals(outcome.Outcome, "failed", "the first reconcile fails with the first kind's error")
    Set firstRow = ..Row(first, ..#Warning), secondRow = ..Row(second, ..#Warning)
    Set version = ..Version(), outcome = ""
    Try {
        // The clock is 30 seconds on, so that a record written again would get another instant (the second of the clock) and the
        // product, which writes nothing for a value that is the same, would show the write.
        Set ^OcuDocket.Clock("testOffset") = 30
        Set outcome = ..Reconcile()
    } Catch exception {
        Do $$$AssertFailure("the repeated reconcile raised " _ exception.DisplayString())
    }
    Kill ^OcuDocket.Clock("testOffset")
    If '$IsObject(outcome) Quit
    Do $$$AssertEquals(outcome.Outcome, "applied", "the repeated reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "with changed 1")
    Do $$$AssertEquals(..Version(), version + 1, "and the state version moved once")
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", ..Row(decision).listedAt), "the decision is listed")
    Set row = ..Row(first, ..#Warning)
    Do $$$AssertEquals(row.listedAt _ "|" _ row.lastUpdatedTime, firstRow.listedAt _ "|" _ firstRow.lastUpdatedTime, "the first warning was not written again")
    Set row = ..Row(second, ..#Warning)
    Do $$$AssertEquals(row.state _ "|" _ row.lastUpdatedTime, secondRow.state _ "|" _ secondRow.lastUpdatedTime, "the second warning is still failed, and its write time did not change")
}

}
