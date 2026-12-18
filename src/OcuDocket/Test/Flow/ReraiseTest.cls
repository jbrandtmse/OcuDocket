/// Pins the reconcile's recovery of an open decision whose only issue the product closed itself as no longer valid, with no press
/// (DW-632, Story 32.1), on a stack, over the real shipping rule decision (shipping-rule__all, step 2a). It extends
/// OcuDocket.Test.Flow.DecisionPlanCase (the helpers that raise and list the decision and end the analysis of its issue), whose
/// teardown ends the analysis of the issue that the record holds after each test. Force makes the product's close the way the
/// 25.3 test does (the record is kept from the KPI for one kpiissues call and is open again after it) but keeps its listedAt:
/// SetState, beside Unlist. The tests: the product's close of a listed decision is raised again by the next reconcile (the same
/// issue and listedAt, one issue for the record, the left analysis ended, the new one waiting, no state version moved, one warning
/// that names the issue, the record and the try); the same for a record not yet listed, which is listed once its analysis is
/// ready; the reconciler's timer alone raises it again; the bound (3 tries, the 4th close fails the record with the cause
/// product, shown by the sentence items.failed.decision-product, with no analysis left uncompleted); a settled and a withdrawn
/// decision whose issue the product closed are left as they are, with no warning; an issue that our own closeissue closed fails
/// the record as before; a pending press record that a CompleteCall of the issue names holds the recovery back until the press
/// record has its outcome; and a run whose budget is spent in the kind's steps neither recovers nor fails the record. Each test
/// logs its class, its name and the number of analyses the reconcile reported it ended, and asserts that number. A test that ends
/// with an analysis the product's close left waiting ends it itself (EndAnalysis with reopen 1). The press that a CompleteCall
/// names and the run with no budget are tested at the bound too (4 analyses), where each is the only guard that keeps the record
/// from failing. A call of the recovery that the product refuses is made with a record whose issueUid names an issue made by SQL
/// (no task, no process): the record fails with the cause product in that run, with one warning. An issue whose analysis still
/// runs when the product closes it is left alone until the analysis has settled (DW-671). A decision raised again is
/// approved through a test-only Approve and settles. A decision raised again is also served as open by the area (the decision and the
/// decision list) with its own issue and no analysis left uncompleted once it is ended (QA, U-221 c5). The bounds of the recovery
/// are pinned too: an analysis that still runs ReadyWithin seconds or more after it was created fails the record (the clock is
/// moved, because the product computes the creation time), a listed decision raised again whose new analysis is not ready fails
/// by the same age unless a press younger than PressHold names it (and the timer has no failure due while such a press holds it),
/// PressHold is longer than the press deadline, a press record PressHold seconds old or older no longer holds the recovery back,
/// and a recovery whose budget is spent starts no further call (EndLeft and Reraise with a limit; a reconcile whose budget is spent
/// before its first call, which still makes that call and starts no close; and one whose budget is spent after the close, which
/// starts neither the status write that opens the issue nor the analysis). STACK ONLY, NEVER A DEVELOPMENT SLOT: it writes the
/// decision's record, press records and calls, moves the clock, closes and raises issues, and compiles test-only reconciles and
/// a test-only Approve.
Class OcuDocket.Test.Flow.ReraiseTest Extends OcuDocket.Test.Flow.DecisionPlanCase
{

/// The class asserts on the shipping rule only: the real stop buying decision is kept quiet.
Parameter QuietStopBuying As BOOLEAN = 1;

/// The test-only reconcile whose budget is spent inside each kind's steps (not at the start of a kind).
Parameter BudgetCommand = "OcuDocket.Test.Flow.ZzReraiseBudgetCommand";

/// The test-only Approve the press test sends, and the person it presses as.
Parameter Command = "OcuDocket.Test.Flow.ZzReraiseApprove";

Parameter Who = "Zz Reraise Sam";

/// The trigger of the issue the refused-call test makes by SQL (no KPI has this name), and its uid.
Parameter Trigger = "OcuZzReraiseTrigger";

Parameter MadeIssue = "zz-reraise-made";

/// The issue the R-3 test makes by SQL: the reconcile's re-raise warnings of it stay in the event log, so no other test uses it.
Parameter RaisedIssue = "zz-reraise-raised";

/// The issue the FailDue test makes by SQL: no re-raise warning ever names it (it is never passed to WarnRaised), so the event log
/// stays free of it.
Parameter UnnamedIssue = "zz-reraise-unnamed";

/// The test-only reconcile whose recovery runs out of budget where the node HangNode says.
Parameter HangCommand = "OcuDocket.Test.Flow.ZzReraiseHangCommand";

/// The node the hang command reads: 1 makes the next TriesOf last longer than the budget, once, so the budget is spent before the
/// recovery's first call; 2 makes the second Left of the run (the seconds passed on to Reraise, after the close) answer the budget
/// long spent, once.
Parameter HangNode = "^IRIS.Temp.OcuDocketReraiseHang";

/// The test-only issue calls whose status write lasts 0.3 seconds longer than the product's.
Parameter SlowIssues = "OcuDocket.Test.Flow.ZzReraiseSlowIssues";

/// The node the test-only reconcile writes the kind's cut to, for the test to read (the run's own memory is private to its job).
Parameter CutNode = "^IRIS.Temp.OcuDocketReraiseCut";

/// A reconcile that reads the budget as spent in everything a kind's steps ask, and as not spent at the start of the kind, so that
/// the run reaches the recovery with no budget left. It notes each kind's cut (the kind that is the next run's first) in the node
/// CutNode.
XData BudgetSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Reconcile
    {
    ClassMethod ReconcileKind(declaration As %String, ByRef changed As %Boolean, failedIssues As %DynamicArray, started As %String, Output cut As %Boolean) As %Status [ Private ]
    {
        Set ^||OcuDocketReraiseSpent = 1
        Try {
            Set sc = ##super(declaration, .changed, failedIssues, started, .cut)
        } Catch exception {
            Set sc = exception.AsStatus()
        }
        Kill ^||OcuDocketReraiseSpent
        Set ^IRIS.Temp.OcuDocketReraiseCut($Parameter(declaration, "KindId")) = cut
        Quit sc
    }
    ClassMethod Spent(started As %String, now As %String) As %Boolean
    {
        Quit +$Get(^||OcuDocketReraiseSpent)
    }
    }
}

/// A reconcile whose recovery runs out of budget where the node HangNode says. With 1, its first TriesOf of a run lasts longer
/// than the budget: TriesOf is read just before the recovery's first call, so the budget is spent before that call. With 2, the
/// first Left of the run (passed to EndLeft) is as usual and the second (passed to Reraise, after the close) answers the budget
/// long spent.
XData HangSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Reconcile
    {
    ClassMethod TriesOf(issueUid As %String) As %Integer
    {
        If $Get(^IRIS.Temp.OcuDocketReraiseHang) = 1 {
            Kill ^IRIS.Temp.OcuDocketReraiseHang
            Hang ..#Budget + 1
        }
        Quit ##super(issueUid)
    }
    ClassMethod Left(started As %String) As %Integer [ Private ]
    {
        Set how = $Get(^IRIS.Temp.OcuDocketReraiseHang)
        If how = 2 {
            Set ^IRIS.Temp.OcuDocketReraiseHang = 3
        } ElseIf how = 3 {
            Kill ^IRIS.Temp.OcuDocketReraiseHang
            Quit -3600
        }
        Quit ##super(started)
    }
    }
}

/// The product's issue calls with a status write that lasts 0.3 seconds longer, so that a limit of a fraction of a second passes
/// the gate before the status write and is spent by the gate before the start of the analysis.
XData SlowWriteSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Product.Issues
    {
    ClassMethod SetStatus(issueUid As %String, status As %String) As %Status
    {
        Set sc = ##super(issueUid, status)
        Hang 0.3
        Quit sc
    }
    }
}

/// A test-only Approve of the decision's step, whose executor is the fixture.
XData CommandSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Approve
    {
    Parameter Step = "@STEP@";
    Parameter Executor = "OcuDocket.Test.Flow.ExecutorFixture";
    }
}

/// The name of the KPI of the decision.
ClassMethod KpiName() As %String
{
    Quit ##class(OcuDocket.Ops.ShippingRuleKpi).KpiNameOf()
}

/// Sends a reconcile through the gate and waits for its outcome.
ClassMethod Reconcile() As %Status
{
    Quit ##class(OcuDocket.Test.Product.IssueKpiFixture).SendCommand(##class(OcuDocket.Flow.Reconcile).%New())
}

/// Raises the decision and returns its issue: asserts that the record is listed and holds an issue whose one analysis waits on its
/// task, and the guard of the class.
Method Prepare(Output issue As %String) As %Boolean
{
    Set issue = ""
    If '..Guard() Quit 0
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the decision's record, and it is listed")
    Set issue = ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(..#KindUid)
    If '$$$AssertTrue(issue '= "", "the record holds an issue") Quit 0
    Do $$$AssertTrue(..AwaitUntil("settled", "", issue), "the issue waits on its task")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(issue), 1, "the issue has one analysis")
    Quit 1
}

/// Makes the product close the issue as no longer valid, as the 25.3 test does, and leaves the record open with its listedAt kept
/// (with unlisted 1, with no listedAt: Unlist). The answer is 1 when the issue then reads closed as no longer valid.
Method Force(issue As %String, unlisted As %Boolean = 0) As %Boolean
{
    Set fixture = ..#Candidates
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetState", ..#KindUid, "settled"), "the record is kept from the KPI")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Recompute).BuildCubes(1), "the head cube is built without it")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).Raise(..KpiName()), "the product works the KPI's issues")
    If unlisted {
        Do $$$AssertStatusOK($ClassMethod(fixture, "Unlist", ..#KindUid, "open"), "the record is open again, and not listed")
    } Else {
        Do $$$AssertStatusOK($ClassMethod(fixture, "SetState", ..#KindUid, "open"), "the record is open again, and still listed")
    }
    Quit $$$AssertTrue(##class(OcuDocket.Product.Issues).ClosedByProduct(issue), "the product closed the issue as no longer valid")
}

/// Makes the product close the issue as no longer valid and leaves the record in the state (settled or withdrawn), with its
/// listedAt kept. The answer is 1 when the issue then reads closed as no longer valid.
Method ForceEnded(issue As %String, state As %String) As %Boolean
{
    Set fixture = ..#Candidates
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetState", ..#KindUid, "settled"), "the record is kept from the KPI")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Recompute).BuildCubes(1), "the head cube is built without it")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).Raise(..KpiName()), "the product works the KPI's issues")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetState", ..#KindUid, state), "the record is " _ state)
    Quit $$$AssertTrue(##class(OcuDocket.Product.Issues).ClosedByProduct(issue), "the product closed the issue as no longer valid")
}

/// Waits, one check a second and at most Checks checks, until the issue has the number of analyses and waits on its task, which
/// is what a reconcile that raised it again leaves. The product's status check runs between two checks. 1 when it was reached.
ClassMethod AwaitRaised(issue As %String, analyses As %Integer) As %Boolean
{
    Set reached = 0
    For check = 1:1:..#Checks {
        Set reached = (##class(OcuDocket.Product.Issues).Analyses(issue) = analyses) && ##class(OcuDocket.Test.Flow.MoveSuppliersListTest).Waits(issue)
        If reached Quit
        Hang 1
        Do ..CheckStatus()
    }
    Quit reached
}

/// Waits, at most Checks seconds, until the issue's uncompleted analyses number the count, which is what the end of a left analysis
/// and the start of the new one leave. 1 when it was reached.
ClassMethod AwaitUncompleted(issue As %String, count As %Integer) As %Boolean
{
    Set reached = 0
    For check = 1:1:..#Checks {
        Set reached = (..Uncompleted(issue) = count)
        If reached Quit
        Hang 1
        Do ..CheckStatus()
    }
    Quit reached
}

/// Waits, at most Checks seconds, until the record with the uid has the state. 1 when it was reached.
ClassMethod AwaitState(uid As %String, state As %String) As %Boolean
{
    Set reached = 0
    For check = 1:1:..#Checks {
        Set reached = (..Row(uid).state = state)
        If reached Quit
        Hang 1
        Do ..CheckStatus()
    }
    Quit reached
}

/// The text of the warning that a re-raise writes, for the issue, the record and the try (the first part of it).
ClassMethod RaisedText(issue As %String, uid As %String, try As %Integer) As %String
{
    Quit "The product closed the issue " _ issue _ " of the open record " _ uid _ " as no longer valid, with no press. The reconcile raised it again (try " _ try _ " of 3)."
}

/// The text of the warning that the fourth close writes (the first part of it).
ClassMethod BoundText(issue As %String, uid As %String) As %String
{
    Quit "The product closed the issue " _ issue _ " of the open record " _ uid _ " as no longer valid, with no press, after 3 tries. The record fails with the cause product."
}

/// How many warnings of any kind of the recovery the event log holds after the mark.
ClassMethod Warned(mark As %Integer) As %Integer
{
    Quit ##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, "The product closed the issue ")
}

/// The number of analyses that the warning after the mark says it ended, or -1 when the log holds none. The warning is the first
/// that names the issue, or the first that holds the text when there is one.
ClassMethod EndedOf(mark As %Integer, issue As %String, text As %String = "") As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 Text FROM Ens_Util.Log WHERE ID > ? AND Text [ ? ORDER BY ID", mark, $Select(text '= "": text, 1: "The product closed the issue " _ issue _ " "))
    If (result.%SQLCODE < 0) || 'result.%Next() Quit -1
    Set tag = "Analyses left waiting and ended: "
    Set found = result.%Get("Text")
    If found '[ tag Quit -1
    Quit +$Piece($Piece(found, tag, 2), ".")
}

/// The full text of the first warning after the mark that holds the text, or empty when there is none.
ClassMethod WarningText(mark As %Integer, text As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 Text FROM Ens_Util.Log WHERE ID > ? AND Text [ ? ORDER BY ID", mark, text)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit ""
    Quit result.%Get("Text")
}

/// The number of issues of the KPI for the record.
ClassMethod IssueCount(uid As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.Issue WHERE triggerObjectId = ? AND impactedObjectType = ? AND impactedObjectId = ?", ..KpiName(), ..#Object, uid)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit -1
    Quit +result.n
}

/// The cut that the test-only reconcile noted for the kind in its last run: 1 when the budget cut the kind (the next run's first
/// kind), 0 when it did not, and -1 when the run noted nothing for the kind.
ClassMethod CutOf(kind As %String) As %Integer
{
    Set node = ..#CutNode
    Quit $Select($Data(@node@(kind)): +@node@(kind), 1: -1)
}

/// The status of the issue's analysis with the run sequence, or empty when there is none.
ClassMethod AnalysisStatus(issue As %String, sequence As %Integer) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT status FROM SC_Core_Data_Internal.IssueAnalysis WHERE runSequence = ? AND issueId = (SELECT %ID FROM SC_Data.Issue WHERE uid = ?)", sequence, issue)
    If (result.%SQLCODE < 0) || 'result.%Next() Quit ""
    Quit result.%GetData(1)
}

/// The status and the resolution type of the issue, as "status|resolutionType".
ClassMethod IssueFacts(issue As %String) As %String
{
    Set row = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status, resolutionType", issue)
    Quit row.status _ "|" _ row.resolutionType
}

/// Asserts that the warning (the first that holds the text, else the first that names the issue) after the mark says the reconcile
/// ended the number of left analyses, and logs the class, the test and that number.
Method CheckEnded(test As %String, mark As %Integer, issue As %String, expected As %Integer = 1, text As %String = "")
{
    Do $$$AssertEquals(..EndedOf(mark, issue, text), expected, "the warning says " _ expected _ " left analysis(es) ended")
    Do $$$LogMessage($ClassName() _ " " _ test _ ": the reconcile ended " _ ..EndedOf(mark, issue, text) _ " left analysis(es)")
}

/// Raises the decision again with the 3 tries the bound allows: each close is raised again, and afterwards the issue has 4
/// analyses, the last waiting on its task. 1 when that was reached.
Method UseUpTries(issue As %String, uid As %String, mark As %Integer) As %Boolean
{
    For try = 1:1:3 {
        If '..Force(issue) Quit
        Do $$$AssertStatusOK(..Reconcile(), "try " _ try _ ": the reconcile is applied")
        If '$$$AssertTrue(..AwaitRaised(issue, try + 1), "try " _ try _ ": the same issue is analyzed again and waits on its task") Quit
        Do $$$AssertEquals(..Row(uid).state, "open", "try " _ try _ ": the record is open")
        Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, ..RaisedText(issue, uid, try)), 1, "try " _ try _ ": one warning names it")
        Do $$$AssertEquals(..EndedOf(mark, issue, ..RaisedText(issue, uid, try)), 1, "try " _ try _ ": the warning says 1 left analysis ended")
    }
    Quit $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(issue), 4, "the issue has 4 analyses: the tries are used up")
}

/// The product's close of a listed decision: the next reconcile ends the analysis the close left waiting and raises the same issue
/// again, with the record open and listed as it was.
Method TestTheProductsCloseOfAListedDecisionIsRaisedAgainByTheNextReconcile()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid
    Do $$$AssertStatusOK(..Reconcile(), "a reconcile settles what the preparation left, so that only the recovery could move the state version")
    Set before = ..Row(uid), version = ##class(OcuDocket.Core.StateVersion).Current()
    If '..Force(issue) Quit
    Do $$$AssertEquals(..Uncompleted(issue), 1, "the analysis the close left is uncompleted")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Do $$$AssertStatusOK(..Reconcile(), "the reconcile is applied")
    Do $$$AssertTrue(..AwaitRaised(issue, 2), "the same issue is analyzed again and waits on its task")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(issue), 2, "the issue has two analyses")
    Do $$$AssertTrue(..AwaitUncompleted(issue, 1), "the left analysis is ended: one analysis is uncompleted, the new one")
    Set after = ..Row(uid)
    Do $$$AssertEquals(after.state _ "|" _ after.listedAt, before.state _ "|" _ before.listedAt, "the record is open and listed as it was")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(uid), issue, "it holds the same issue")
    Do $$$AssertEquals(..IssueCount(uid), 1, "the record has one issue")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).StatusOf(issue), ##class(OcuDocket.Product.Issues).#InWorkflow, "the issue reads workflow")
    Do $$$AssertEquals(..AnalysisStatus(issue, 1), "terminated", "the first analysis is terminated")
    Do $$$AssertEquals(##class(OcuDocket.Core.StateVersion).Current(), version, "no state version moved")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, ..RaisedText(issue, uid, 1)), 1, "one warning names the issue, the record and try 1 of 3")
    Do $$$AssertEquals(..Warned(mark), 1, "and it is the only warning of the recovery")
    Do ..CheckEnded("TestTheProductsCloseOfAListedDecisionIsRaisedAgainByTheNextReconcile", mark, issue)
    Do $$$AssertEquals(..IssueFacts(issue), "workflow|manual", "the issue reads workflow, with the resolution of the close that ended its left analysis, so it no longer reads as the product's close")
}

/// The product's close of a decision that is not listed yet: it is raised again and listed once its analysis is ready.
Method TestADecisionNotListedYetIsRaisedAgainAndListedOnceItsAnalysisIsReady()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid
    If '..Force(issue, 1) Quit
    Do $$$AssertNotTrue(..Listed(uid), "the record is not listed")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Do $$$AssertStatusOK(..Reconcile(), "the reconcile is applied")
    Do $$$AssertTrue(..AwaitRaised(issue, 2), "the same issue is analyzed again and waits on its task")
    Do $$$AssertStatusOK(..Reconcile(), "a reconcile after the analysis waits is applied")
    Do $$$AssertTrue(..Listed(uid), "the record is listed")
    Do $$$AssertEquals(..Row(uid).state, "open", "and open")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(uid), issue, "it holds the same issue")
    Do $$$AssertEquals(..IssueCount(uid), 1, "the record has one issue")
    Do $$$AssertTrue(..AwaitUncompleted(issue, 1), "one analysis is uncompleted, the new one")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, ..RaisedText(issue, uid, 1)), 1, "one warning names try 1 of 3")
    Do ..CheckEnded("TestADecisionNotListedYetIsRaisedAgainAndListedOnceItsAnalysisIsReady", mark, issue)
}

/// (QA, U-221 c5) The forced test of the owner's condition end to end: the record the product's close left open is served again by
/// the area (the single decision and the decision list), open and not failed, with the same issueUid, and once its new analysis
/// is ended no analysis of the issue is left uncompleted.
Method TestTheDecisionIsBackOnTheServedListWithTheSameIssueAndNoUnfinishedAnalysisAfterwards()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid
    If '..Force(issue) Quit
    Do $$$AssertStatusOK(..Reconcile(), "the reconcile is applied")
    If '$$$AssertTrue(..AwaitRaised(issue, 2), "the same issue is analyzed again and waits on its task") Quit
    Do $$$AssertEquals(..Row(uid).state, "open", "the record is open, not failed")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(uid), issue, "it holds the same issueUid")
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Context).Load(.context), "the context is loaded")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Lists).Decision(uid, context, .item), "the area serves the decision")
    Do $$$AssertEquals(item.state, "open", "it is served as open")
    Do $$$AssertEquals(item.%Get("failure"), "", "with no failure sentence")
    Set found = 0, list = ##class(OcuDocket.Flow.Lists).DecisionList(context), groups = list.groups.%GetIterator()
    While groups.%GetNext(.index, .group) {
        Set decisions = group.decisions.%GetIterator()
        While decisions.%GetNext(.place, .one) {
            If (one.uid = uid) && (one.state = "open") Set found = found + 1
        }
    }
    Do $$$AssertEquals(found, 1, "the decision list holds it once, open")
    Do $$$AssertStatusOK(..EndAnalysis(issue), "the test ends the new analysis")
    Do $$$AssertEquals(..Uncompleted(issue), 0, "no analysis of the issue is left uncompleted")
}

/// The reconciler's timer alone: it sees an open listed record whose issue is spent and queues the reconcile that raises it again.
/// The class holds the item stopped; this test makes the product's close first, then starts the item, and stops it again.
Method TestTheReconcilersTimerAloneRaisesTheDecisionAgain()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid, item = $Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    If '..Force(issue) Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Production).StartItem(item), "the reconciler's timer is started")
    Set reached = 0
    Try {
        Set reached = ..AwaitRaised(issue, 2)
    } Catch exception {
        Do $$$AssertStatusOK(exception.AsStatus(), "the wait for the timer's reconcile runs")
    }
    Do ##class(OcuDocket.Product.Production).StopItem(item)
    For tries = 1:1:60 {
        If ##class(OcuDocket.Test.Product.IssueKpiFixture).TimerInFlight() = 0 Quit
        Hang 1
    }
    Do $$$AssertTrue(reached, "the timer's reconcile raised the same issue again, with no command sent by the test")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(uid), issue, "the record holds the same issue")
    Do $$$AssertEquals(..Row(uid).state, "open", "and is open")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, ..RaisedText(issue, uid, 1)), 1, "one warning names try 1 of 3")
    Do ..CheckEnded("TestTheReconcilersTimerAloneRaisesTheDecisionAgain", mark, issue)
}

/// The bound: the decision is raised again 3 times; the 4th close fails it with the cause product, the screen says so and no
/// analysis of its issue is left uncompleted.
Method TestTheFourthCloseFailsTheDecisionAfterThreeTriesWithNoAnalysisLeftUncompleted()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    If '..UseUpTries(issue, uid, mark) Quit
    If '..Force(issue) Quit
    Do $$$AssertStatusOK(..Reconcile(), "the reconcile of the 4th close is applied")
    Do $$$AssertTrue(..AwaitState(uid, "failed"), "the record is failed")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "with the cause product")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(uid), issue, "it still holds its issue")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(issue), 4, "the issue has 4 analyses: no fourth raise")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, ..BoundText(issue, uid)), 1, "one warning says the record fails after 3 tries")
    Do $$$AssertEquals(..IssueCount(uid), 1, "the record has one issue")
    Do $$$AssertTrue(..AwaitUncompleted(issue, 0), "no analysis of the issue is uncompleted")
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Context).Load(.context), "the context is loaded")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Lists).Decision(uid, context, .item), "the area serves the decision")
    Do $$$AssertEquals(item.failure, ##class(OcuDocket.Text.Renderer).Render("items.failed.decision-product"), "as failed, with the sentence items.failed.decision-product")
    Do $$$AssertEquals(item.state, "failed", "the area serves it as failed")
    Do $$$AssertEquals(item.failure, "This decision could not be made ready. It cannot be approved before the next reset.", "and the screen's sentence is the one the owner approved (U-221 c2), word for word")
    Do ..CheckEnded("TestTheFourthCloseFailsTheDecisionAfterThreeTriesWithNoAnalysisLeftUncompleted", mark, issue, 1, ..BoundText(issue, uid))
}

/// A settled decision whose issue the product closed is not raised again, and nothing is written.
Method TestASettledDecisionWhoseIssueTheProductClosedIsLeftAsItIs()
{
    Do ..NotOurs("settled", "TestASettledDecisionWhoseIssueTheProductClosedIsLeftAsItIs")
}

/// A withdrawn decision whose issue the product closed is not raised again, and nothing is written.
Method TestAWithdrawnDecisionWhoseIssueTheProductClosedIsLeftAsItIs()
{
    Do ..NotOurs("withdrawn", "TestAWithdrawnDecisionWhoseIssueTheProductClosedIsLeftAsItIs")
}

/// (QA, U-221 c1) A failed decision whose issue the product closed is not raised again either, and nothing is written.
Method TestAFailedDecisionWhoseIssueTheProductClosedIsLeftAsItIs()
{
    Do ..NotOurs("failed", "TestAFailedDecisionWhoseIssueTheProductClosedIsLeftAsItIs")
}

/// (QA, U-221 c1) A confirmed decision whose issue the product closed is not raised again either, and nothing is written.
Method TestAConfirmedDecisionWhoseIssueTheProductClosedIsLeftAsItIs()
{
    Do ..NotOurs("confirmed", "TestAConfirmedDecisionWhoseIssueTheProductClosedIsLeftAsItIs")
}

/// The record in the state (settled, withdrawn, failed or confirmed) whose issue the product closed: the reconcile touches nothing (no status write, the same analyses, no
/// warning), then the test ends the left analysis itself.
Method NotOurs(state As %String, test As %String)
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid
    If '..ForceEnded(issue, state) Quit
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark(), facts = ..IssueFacts(issue)
    Do $$$AssertStatusOK(..Reconcile(), "the reconcile is applied")
    Do $$$AssertEquals(..Row(uid).state, state, "the record is still " _ state)
    Do $$$AssertEquals(..IssueFacts(issue), facts, "the issue reads as the product left it")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(issue), 1, "the issue has one analysis")
    Do $$$AssertEquals(..Uncompleted(issue), 1, "and it is still uncompleted")
    Do $$$AssertEquals(..IssueCount(uid), 1, "the record has one issue")
    Do $$$AssertEquals(..Warned(mark), 0, "no warning of the recovery was written")
    Do $$$AssertStatusOK(..EndAnalysis(issue, 1), "the test ends the left analysis")
    Do $$$AssertEquals(..Uncompleted(issue), 0, "no analysis of the issue is uncompleted")
    Do $$$LogMessage($ClassName() _ " " _ test _ ": the reconcile ended 0 left analysis(es)")
}

/// An issue that our own closeissue closed (resolution manual) under an open decision fails the record with the cause product,
/// as before.
Method TestAnIssueOurOwnCloseClosedFailsTheOpenDecision()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).CloseOne(issue), "closeissue closes the issue")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).StatusOf(issue), ##class(OcuDocket.Product.Issues).#Closed, "the issue reads closed")
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Issues).ClosedByProduct(issue), "and not as the product's own close")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Do $$$AssertStatusOK(..Reconcile(), "the reconcile is applied")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "the record is failed with the cause product")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(issue), 1, "the issue has one analysis")
    Do $$$AssertEquals(..Warned(mark), 0, "no warning of the recovery was written")
    Do $$$AssertTrue(..AwaitUncompleted(issue, 0), "no analysis of the issue is uncompleted")
    Do $$$LogMessage($ClassName() _ " TestAnIssueOurOwnCloseClosedFailsTheOpenDecision: the reconcile ended 0 left analysis(es)")
}

/// A pending Approve press record that a CompleteCall of the issue names: the reconcile neither raises the issue again nor fails the
/// record; once the press record has its outcome, the next reconcile raises it again.
Method TestAPressThatTheIssueNamesHoldsTheRecoveryBackUntilItHasItsOutcome()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid
    Set id = ##class(OcuDocket.Test.Product.AnalysisTest).Planted("OcuDocket.Flow.Approve", uid)
    If '$$$AssertTrue(id '= "", "a pending press record is written") Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.AnalysisTest).Called(id, issue), "a call of the issue names it")
    If '..Force(issue) Quit
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark(), facts = ..IssueFacts(issue)
    Do $$$AssertStatusOK(..Reconcile(), "the reconcile is applied")
    Do $$$AssertEquals(..Row(uid).state, "open", "the record is not failed")
    Do $$$AssertEquals(..IssueFacts(issue), facts, "the issue reads as the product left it")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(issue), 1, "the issue has one analysis")
    Do $$$AssertEquals(..Warned(mark), 0, "no warning of the recovery was written")
    Do $$$AssertStatusOK(##class(OcuDocket.Store.Press).End(id, "refused", "not-open", .pressedAt), "the press record has its outcome")
    Do $$$AssertStatusOK(..Reconcile(), "the next reconcile is applied")
    Do $$$AssertTrue(..AwaitRaised(issue, 2), "the same issue is analyzed again and waits on its task")
    Do $$$AssertEquals(..Row(uid).state, "open", "the record is open")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, ..RaisedText(issue, uid, 1)), 1, "one warning names try 1 of 3")
    Do ..CheckEnded("TestAPressThatTheIssueNamesHoldsTheRecoveryBackUntilItHasItsOutcome", mark, issue)
}

/// A run whose budget is spent when the kind's steps reach the recovery: the record is neither raised again nor failed in that run;
/// the next run, with its budget, raises it again.
Method TestARunWithNoBudgetLeftNeitherRecoversNorFailsTheDecision()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid, fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#BudgetCommand, $ClassMethod(fixture, "Source", $ClassName(), "BudgetSource", ..#BudgetCommand, "", "0")), "the reconcile with no budget in its kinds is compiled")
    If '..Force(issue) Quit
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark(), facts = ..IssueFacts(issue)
    Kill @..#CutNode
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.IssueKpiFixture).SendCommand($ClassMethod(..#BudgetCommand, "%New")), "the run is applied")
    Do $$$AssertEquals(..Row(uid).state, "open", "the record is not failed")
    Do $$$AssertEquals(..IssueFacts(issue), facts, "the issue reads as the product left it")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(issue), 1, "the issue has one analysis")
    Do $$$AssertEquals(..Warned(mark), 0, "no warning of the recovery was written")
    Do $$$AssertEquals(..CutOf(..#Kind), 1, "the run reports the kind cut, so it is the next run's first kind")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#BudgetCommand)
    Do $$$AssertStatusOK(..Reconcile(), "the next run is applied")
    Do $$$AssertTrue(..AwaitRaised(issue, 2), "the same issue is analyzed again and waits on its task")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, ..RaisedText(issue, uid, 1)), 1, "one warning names try 1 of 3")
    Do ..CheckEnded("TestARunWithNoBudgetLeftNeitherRecoversNorFailsTheDecision", mark, issue)
}

/// The press test at the bound (4 analyses): the pending press record that the issue names is the only guard that keeps the record
/// from failing, so the record stays open in that run; once the press record has its outcome, the next reconcile ends the left
/// analysis and fails the record with the cause product.
Method TestAPressThatTheIssueNamesHoldsTheRecordOpenAlsoWhenTheTriesAreUsedUp()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid, mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    If '..UseUpTries(issue, uid, mark) Quit
    Set id = ##class(OcuDocket.Test.Product.AnalysisTest).Planted("OcuDocket.Flow.Approve", uid)
    If '$$$AssertTrue(id '= "", "a pending press record is written") Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.AnalysisTest).Called(id, issue), "a call of the issue names it")
    If '..Force(issue) Quit
    Set warned = ..Warned(mark), facts = ..IssueFacts(issue)
    Do $$$AssertStatusOK(..Reconcile(), "the reconcile is applied")
    Do $$$AssertEquals(..Row(uid).state, "open", "the record is not failed in that run")
    Do $$$AssertEquals(..IssueFacts(issue), facts, "the issue reads as the product left it")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(issue), 4, "the issue has 4 analyses")
    Do $$$AssertEquals(..Warned(mark), warned, "no warning of the recovery was written")
    Do $$$AssertStatusOK(##class(OcuDocket.Store.Press).End(id, "refused", "not-open", .pressedAt), "the press record has its outcome")
    Do $$$AssertStatusOK(..Reconcile(), "the next reconcile is applied")
    Do $$$AssertTrue(..AwaitState(uid, "failed"), "the record is failed")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "with the cause product")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(issue), 4, "no fourth raise")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, ..BoundText(issue, uid)), 1, "one warning says the record fails after 3 tries")
    Do $$$AssertTrue(..AwaitUncompleted(issue, 0), "no analysis of the issue is uncompleted")
    Do ..CheckEnded("TestAPressThatTheIssueNamesHoldsTheRecordOpenAlsoWhenTheTriesAreUsedUp", mark, issue, 1, ..BoundText(issue, uid))
}

/// The budget test at the bound (4 analyses): the spent budget is the only guard that keeps the record from failing, so the record
/// stays open in that run and the kind is the next run's first; the next run, with its budget, fails it with the cause product.
Method TestARunWithNoBudgetLeftDoesNotFailTheDecisionAtTheBoundEither()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid, fixture = "OcuDocket.Test.Core.ClassFixture", mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#BudgetCommand, $ClassMethod(fixture, "Source", $ClassName(), "BudgetSource", ..#BudgetCommand, "", "0")), "the reconcile with no budget in its kinds is compiled")
    If '..UseUpTries(issue, uid, mark) Quit
    If '..Force(issue) Quit
    Set warned = ..Warned(mark), facts = ..IssueFacts(issue)
    Kill @..#CutNode
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.IssueKpiFixture).SendCommand($ClassMethod(..#BudgetCommand, "%New")), "the run is applied")
    Do $$$AssertEquals(..Row(uid).state, "open", "the record is not failed in that run")
    Do $$$AssertEquals(..IssueFacts(issue), facts, "the issue reads as the product left it")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(issue), 4, "the issue has 4 analyses")
    Do $$$AssertEquals(..Warned(mark), warned, "no warning of the recovery was written")
    Do $$$AssertEquals(..CutOf(..#Kind), 1, "the run reports the kind cut, so it is the next run's first kind")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#BudgetCommand)
    Do $$$AssertStatusOK(..Reconcile(), "the next run is applied")
    Do $$$AssertTrue(..AwaitState(uid, "failed"), "the record is failed")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "with the cause product")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(issue), 4, "no fourth raise")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, ..BoundText(issue, uid)), 1, "one warning says the record fails after 3 tries")
    Do $$$AssertTrue(..AwaitUncompleted(issue, 0), "no analysis of the issue is uncompleted")
    Do ..CheckEnded("TestARunWithNoBudgetLeftDoesNotFailTheDecisionAtTheBoundEither", mark, issue, 1, ..BoundText(issue, uid))
}

/// A decision that was raised again is approved through the test-only Approve: the record is settled, the issue reads closed (with
/// the resolution manual, as Press closes it: bpl is the resolution of a real press, which the tier 3 tests read), and no analysis
/// of it is left uncompleted.
Method TestADecisionRaisedAgainIsApprovedAndSettledWithNoAnalysisLeft()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid, mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    If '..Force(issue) Quit
    Do $$$AssertStatusOK(..Reconcile(), "the reconcile is applied")
    If '$$$AssertTrue(..AwaitRaised(issue, 2), "the same issue is analyzed again and waits on its task") Quit
    Do $$$AssertEquals(..Row(uid).state, "open", "the record is open")
    Kill ^||ReraiseState
    Merge ^||ReraiseState = ^OcuDocket.State
    Set ^||ReraiseStateTaken = 1
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#Command, $ClassMethod(fixture, "Source", $ClassName(), "CommandSource", ..#Command, "", "2a")), "the test-only Approve is compiled")
    Set id = ..Press("keep-21", .amount)
    Set outcome = ..Approve("keep-21", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Do $$$AssertEquals(..Row(uid).state, "settled", "the record is settled")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.MoveSuppliersListTest).IssueOf(uid), issue, "it still holds the same issue")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).StatusOf(issue), ##class(OcuDocket.Product.Issues).#Closed, "the issue reads closed")
    Do $$$AssertEquals(..IssueFacts(issue), "closed|manual", "closed by the press's own close (the test-only Approve makes no call that takes a decision, so the resolution is not bpl)")
    Do $$$AssertTrue(..AwaitUncompleted(issue, 0), "no analysis of the issue is uncompleted")
}

/// A call of the recovery that the product refuses: the record holds an issue made by SQL (closed as no longer valid, one analysis
/// that completed, and no task or process behind it). The data API writes its status open, and runissueanalysis is refused. The
/// issue then reads open with a completed analysis, so IsFailing does not fail the record: only the failed call does (force). The
/// record fails with the cause product in that run, and one warning says the reconcile could not raise the issue again, with the
/// error text once and no analysis of the record's own issue left uncompleted. A refused close of a waiting analysis is pinned in
/// IssuesTest (EndLeft).
Method TestARecoveryCallTheProductRefusesFailsTheRecordWithTheCauseProductInThatRun()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid, fixture = "OcuDocket.Test.Product.IssueKpiFixture", made = ..#MadeIssue
    Do $$$AssertStatusOK(..EndAnalysis(issue), "the analysis of the decision's own issue is ended first")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, made, uid, "closed"), "an issue is made by SQL")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetResolution", made, "noLongerValid"), "closed by the product")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", made, 1, "completed"), "with one analysis that completed")
    Do $$$AssertTrue(##class(OcuDocket.Product.Issues).ClosedByProduct(made), "it reads closed as no longer valid")
    Do $$$AssertStatusOK($ClassMethod(..#Candidates, "SetRecordIssue", uid, made), "the record holds it")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Do $$$AssertStatusOK(..Reconcile(), "the reconcile is applied")
    Do $$$AssertStatusOK($ClassMethod(..#Candidates, "SetRecordIssue", uid, issue), "the record holds its own issue again")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "the record is failed with the cause product in that run")
    Set refused = "The product closed the issue " _ made _ " of the open record " _ uid _ " as no longer valid, with no press, and the reconcile could not raise it again: "
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, refused), 1, "one warning says the reconcile could not raise it again")
    Do $$$AssertEquals(..Warned(mark), 1, "and it is the only warning of the recovery")
    Set text = ..WarningText(mark, refused)
    Do $$$AssertEquals($Length(text, "ERROR #"), 1, "the warning holds no ERROR # prefix: " _ text)
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(made), 1, "the issue made by SQL has no analysis raised")
    Do $$$AssertEquals(..Uncompleted(made), 0, "no analysis of it is uncompleted")
    Do $$$AssertEquals(..Uncompleted(issue), 0, "nor one of the decision's own issue")
    Do $$$LogMessage($ClassName() _ " TestARecoveryCallTheProductRefusesFailsTheRecordWithTheCauseProductInThatRun: the reconcile ended " _ ..EndedOf(mark, made) _ " left analysis(es); the warning reads " _ text)
}

/// (DW-671) The product closed the issue while its latest analysis still runs: its close cannot end that analysis and a raise would
/// start a second one beside it, so the reconcile leaves the record for that run (not failed, no second analysis, no warning, the
/// issue as the product left it); once the analysis has settled the next reconcile recovers it, and here the product refuses the
/// raise of the issue made by SQL, so the record fails with the cause product with one warning. The record holds an issue made by
/// SQL (closed as no longer valid, one analysis in progress, no task or process behind it).
Method TestAnIssueWhoseAnalysisStillRunsIsLeftUntilTheAnalysisHasSettled()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid, fixture = "OcuDocket.Test.Product.IssueKpiFixture", made = ..#MadeIssue
    Do $$$AssertStatusOK(..EndAnalysis(issue), "the analysis of the decision's own issue is ended first")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, made, uid, "closed"), "an issue is made by SQL")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetResolution", made, "noLongerValid"), "closed by the product")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", made, 1, "in progress"), "with one analysis that still runs")
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Issues).Settled(made), "the analysis has not settled")
    Do $$$AssertStatusOK($ClassMethod(..#Candidates, "SetRecordIssue", uid, made), "the record holds it")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark(), facts = ..IssueFacts(made)
    Do $$$AssertStatusOK(..Reconcile(), "the reconcile is applied")
    Do $$$AssertEquals(..Row(uid).state, "open", "the record is not failed in that run")
    Do $$$AssertEquals(..IssueFacts(made), facts, "the issue reads as the product left it")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(made), 1, "no second analysis was started beside the running one")
    Do $$$AssertEquals(..Warned(mark), 0, "no warning of the recovery was written")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetAnalysisStatus", made, "completed"), "the analysis completes")
    Do $$$AssertStatusOK(..Reconcile(), "the next reconcile is applied")
    Do $$$AssertStatusOK($ClassMethod(..#Candidates, "SetRecordIssue", uid, issue), "the record holds its own issue again")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "once the analysis settled the recovery went on, and the product's refusal failed the record")
    Set refused = "The product closed the issue " _ made _ " of the open record " _ uid _ " as no longer valid, with no press, and the reconcile could not raise it again: "
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, refused), 1, "one warning says the reconcile could not raise it again")
    Do $$$AssertEquals(..Warned(mark), 1, "and it is the only warning of the recovery")
    Do $$$LogMessage($ClassName() _ " TestAnIssueWhoseAnalysisStillRunsIsLeftUntilTheAnalysisHasSettled: the reconcile ended " _ ..EndedOf(mark, made) _ " left analysis(es)")
}

/// The seconds a pending press record holds the recovery back (Reconcile.PressHold).
ClassMethod PressHold() As %Integer
{
    Quit ##class(OcuDocket.Flow.Reconcile).#PressHold
}

/// (R-4) PressHold is longer than the press deadline (Flow.Press.Deadline), so a pending press record PressHold seconds old belongs
/// to a press whose deadline has passed. The screen's lock (65 seconds) lives in the web app and is not read here.
Method TestPressHoldIsLongerThanThePressDeadline()
{
    Set deadline = ##class(OcuDocket.Flow.Press).#Deadline
    Do $$$AssertTrue(..PressHold() > deadline, "PressHold (" _ ..PressHold() _ " s) is longer than the press deadline (" _ deadline _ " s)")
}

/// The real seconds that have passed since the instant, with no clock offset.
ClassMethod Passed(instant As %String) As %Integer
{
    Kill ^OcuDocket.Clock("testOffset")
    Quit ##class(OcuDocket.Flow.Reconcile).Elapsed(instant, ##class(OcuDocket.Core.Clock).Now())
}

/// Makes the issue (made, the uid MadeIssue unless one is given) by SQL (no KPI has its trigger) for the record: its status, its resolution when one is given, and one analysis
/// for each of the statuses, with run sequences from 1.
Method MakeIssue(uid As %String, status As %String, resolution As %String, analyses As %List, made As %String = "") As %Boolean
{
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture", ok = 1
    If made = "" Set made = ..#MadeIssue
    Set ok = ok && $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, made, uid, status), "an issue is made by SQL")
    If resolution '= "" Set ok = ok && $$$AssertStatusOK($ClassMethod(fixture, "SetResolution", made, resolution), "its resolution is " _ resolution)
    For position = 1:1:$ListLength(analyses) {
        Set ok = ok && $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", made, position, $List(analyses, position)), "analysis " _ position _ " is " _ $List(analyses, position))
    }
    Quit ok
}

/// (R-1) The product closed the issue while its latest analysis still runs, and the analysis was created ReadyWithin seconds or
/// more ago (the clock is moved by the difference): the record fails with the cause product in that run, the issue is left as the
/// product left it, no second analysis starts, and one warning says the analysis still runs "120 seconds or more after it was
/// created".
Method TestAnAnalysisThatStillRunsReadyWithinSecondsAfterItWasCreatedFailsTheRecord()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid, made = ..#MadeIssue
    Do $$$AssertStatusOK(..EndAnalysis(issue), "the analysis of the decision's own issue is ended first")
    If '..MakeIssue(uid, "closed", "noLongerValid", $ListBuild("in progress")) Quit
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Issues).Settled(made), "the analysis has not settled")
    Do $$$AssertStatusOK($ClassMethod(..#Candidates, "SetRecordIssue", uid, made), "the record holds it")
    Set started = ##class(OcuDocket.Product.Issues).AnalysisStarted(made)
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark(), facts = ..IssueFacts(made)
    Set limit = ##class(OcuDocket.Flow.Reconcile).#ReadyWithin
    Try {
        Set ^OcuDocket.Clock("testOffset") = limit + 5 - ..Passed(started)
        Do $$$AssertStatusOK(..Reconcile(), "the reconcile is applied")
    } Catch exception {
        Do $$$AssertFailure("the reconcile raised " _ exception.DisplayString())
    }
    Kill ^OcuDocket.Clock("testOffset")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "the record is failed with the cause product in that run")
    Do $$$AssertEquals(..IssueFacts(made), facts, "the issue reads as the product left it")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(made), 1, "no second analysis was started beside the running one")
    Set text = "The latest analysis of the issue " _ made _ " still runs " _ limit _ " seconds or more after it was created"
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, text), 1, "one warning says: " _ text)
    Do $$$AssertEquals(..Warned(mark), 1, "and it is the only warning of the recovery")
    Do $$$AssertStatusOK($ClassMethod(..#Candidates, "SetRecordIssue", uid, issue), "the record holds its own issue again")
}

/// (R-3) A listed decision whose issue the reconcile raised again (a re-raise warning names it, and the second analysis is not ready) fails with the cause product once
/// ReadyWithin seconds have passed since that analysis was created, and not before; the timer's FailDue is 1 while it waits. A
/// pending Approve press that a call of the issue names, pressed less than PressHold seconds before, holds the failure back (the
/// rule IsFailing applies to the same row, called directly), and while it does the timer has no failure due (FailDue is 0); once
/// the press is PressHold seconds old the failure is due again.
Method TestAListedDecisionRaisedAgainWhoseNewAnalysisIsNotReadyFailsAfterReadyWithinSeconds()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid, made = ..#RaisedIssue, reconcile = "OcuDocket.Flow.Reconcile"
    Do $$$AssertStatusOK(..EndAnalysis(issue), "the analysis of the decision's own issue is ended first")
    If '..MakeIssue(uid, "open", "", $ListBuild("completed", "in progress"), made) Quit
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(made), 2, "the issue has two analyses")
    Do $ClassMethod(reconcile, "WarnRaised", made, uid, 1, 1)
    Do $$$AssertTrue($ClassMethod(reconcile, "Raised", made) > 0, "the event log holds the re-raise warning of the issue")
    Do $$$AssertStatusOK($ClassMethod(..#Candidates, "SetRecordIssue", uid, made), "the record holds it")
    Set listed = ..Row(uid).listedAt, started = ##class(OcuDocket.Product.Issues).AnalysisStarted(made)
    Do $$$AssertNotEquals(listed, "", "the record is listed")
    Do $$$AssertEquals($ClassMethod(reconcile, "FailDue"), 1, "the timer has the record's failure due")
    Set id = ##class(OcuDocket.Test.Product.AnalysisTest).Planted("OcuDocket.Flow.Approve", uid)
    If '$$$AssertTrue(id '= "", "a pending press record is written") Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.AnalysisTest).Called(id, made), "a call of the issue names it")
    Do $$$AssertEquals($ClassMethod(reconcile, "FailDue"), 0, "a press younger than PressHold holds the record back: the timer has no failure due")
    Set update = ##class(%SQL.Statement).%ExecDirect(, "UPDATE OcuDocket_Store.Press SET PressedAt = ? WHERE %ID = ?", ##class(OcuDocket.Test.Flow.ReconcileRulesTest).Shift(started, -(..PressHold() + 5)), id)
    Do $$$AssertTrue(update.%SQLCODE >= 0, "the press was made PressHold + 5 seconds before the analysis was created")
    Do $$$AssertEquals($ClassMethod(reconcile, "FailDue"), 1, "a press PressHold seconds old or older holds nothing back: the failure is due again")
    Do $$$AssertStatusOK(..Reconcile(), "a reconcile with no clock offset is applied")
    Do $$$AssertEquals(..Row(uid).state, "open", "the record is open: the new analysis is younger than ReadyWithin")
    Set limit = $Parameter(reconcile, "ReadyWithin")
    Try {
        Set ^OcuDocket.Clock("testOffset") = limit + 5 - ..Passed(started)
        Do $$$AssertStatusOK(..Reconcile(), "a reconcile ReadyWithin seconds after the analysis was created is applied")
    } Catch exception {
        Do $$$AssertFailure("the reconcile raised " _ exception.DisplayString())
    }
    Kill ^OcuDocket.Clock("testOffset")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "the record is failed with the cause product")
    Set shift = "OcuDocket.Test.Flow.ReconcileRulesTest"
    Set update = ##class(%SQL.Statement).%ExecDirect(, "UPDATE OcuDocket_Store.Press SET PressedAt = ? WHERE %ID = ?", $ClassMethod(shift, "Shift", started, 100), id)
    Do $$$AssertTrue(update.%SQLCODE >= 0, "the press was made 100 seconds after the analysis was created")
    Set built = {"uid":(uid), "issue":(made), "state":"open", "listed":(listed), "created":(started)}
    Do $$$AssertEquals($ClassMethod(reconcile, "IsFailing", built, $ClassMethod(shift, "Shift", started, 125)), 0, "125 seconds after the analysis: the press is 25 seconds old, so the record is not failed")
    Do $$$AssertEquals($ClassMethod(reconcile, "IsFailing", built, $ClassMethod(shift, "Shift", started, 195)), 1, "195 seconds after the analysis: the press is 95 seconds old, so the record is failed")
    Do $$$AssertStatusOK($ClassMethod(..#Candidates, "SetRecordIssue", uid, issue), "the record holds its own issue again")
}

/// (R-4) A pending press record that a call of the issue names no longer holds the recovery back once it is PressHold seconds
/// old: the same issue is raised again, and the press record keeps its (missing) outcome.
Method TestAPressThatIsPressHoldSecondsOldNoLongerHoldsTheRecoveryBack()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid
    Set id = ##class(OcuDocket.Test.Product.AnalysisTest).Planted("OcuDocket.Flow.Approve", uid)
    If '$$$AssertTrue(id '= "", "a pending press record is written") Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.AnalysisTest).Called(id, issue), "a call of the issue names it")
    If '..Force(issue) Quit
    Set pressed = ##class(OcuDocket.Store.Press).%OpenId(id).PressedAt
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Try {
        Set ^OcuDocket.Clock("testOffset") = ..PressHold() + 5 - ..Passed(pressed)
        Do $$$AssertStatusOK(..Reconcile(), "the reconcile PressHold seconds after the press is applied")
    } Catch exception {
        Do $$$AssertFailure("the reconcile raised " _ exception.DisplayString())
    }
    Kill ^OcuDocket.Clock("testOffset")
    Do $$$AssertTrue(..AwaitRaised(issue, 2), "the same issue is analyzed again and waits on its task")
    Do $$$AssertEquals(..Row(uid).state, "open", "the record is open")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, ..RaisedText(issue, uid, 1)), 1, "one warning names try 1 of 3")
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(id).Outcome, "", "the press record is still without an outcome")
}

/// (DW-684) EndLeft and Reraise with a limit of 0 seconds start no product call past the limit. EndLeft writes the first call (the
/// status workflow) and answers an error that names closeissue; Reraise starts nothing.
Method TestEndLeftAndReraiseWithNoTimeLeftStartNoFurtherCall()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid, issues = "OcuDocket.Product.Issues", made = ..#MadeIssue
    If '..Force(issue) Quit
    Set uncompleted = ..Uncompleted(issue), ended = ""
    Set sc = $ClassMethod(issues, "EndLeft", issue, .ended, 0)
    Do $$$AssertStatusNotOK(sc, "EndLeft with no time left is an error")
    Do $$$AssertTrue($System.Status.GetErrorText(sc) [ "closeissue", "the error names closeissue: " _ $System.Status.GetErrorText(sc))
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).StatusOf(issue), ##class(OcuDocket.Product.Issues).#InWorkflow, "the status was written back to workflow")
    Do $$$AssertEquals(..AnalysisStatus(issue, 1), "workflow", "the analysis still waits")
    Do $$$AssertEquals(..Uncompleted(issue), uncompleted, "no analysis was ended")
    Do $$$AssertStatusOK(..EndAnalysis(issue, 1), "the test ends the left analysis")
    If '..MakeIssue(uid, "closed", "noLongerValid", $ListBuild("completed")) Quit
    Set facts = ..IssueFacts(made)
    Do $$$AssertEquals(facts, "closed|noLongerValid", "the issue made by SQL reads closed as no longer valid")
    Set sc = $ClassMethod(issues, "Reraise", made, 0)
    Do $$$AssertStatusNotOK(sc, "Reraise with no time left is an error")
    Do $$$AssertTrue($System.Status.GetErrorText(sc) [ "status write that opens the issue", "the error names the call not started, the status write: " _ $System.Status.GetErrorText(sc))
    Do $$$AssertEquals(..IssueFacts(made), facts, "no status was written")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(made), 1, "no analysis was started")
}

/// (DW-684) Reraise with a limit that the status write outlasts writes the status that opens the issue and starts no analysis: the
/// answer is an error that names runissueanalysis. The issue calls used (SlowIssues) make the status write last 0.3 seconds
/// longer and the limit is 0.15 seconds, so the gate before the status write passes and the one before runissueanalysis stops it.
/// Reraise with no limit then raises the issue.
Method TestReraiseWhoseLimitTheStatusWriteOutlastsStartsNoAnalysis()
{
    If '..Prepare(.issue) Quit
    Set issues = "OcuDocket.Product.Issues", fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#SlowIssues, $ClassMethod(fixture, "Source", $ClassName(), "SlowWriteSource", ..#SlowIssues, "", "0")), "the issue calls whose status write lasts 0.3 seconds longer are compiled")
    If '..Force(issue) Quit
    Do $$$AssertStatusOK($ClassMethod(issues, "EndLeft", issue, .ended), "the analysis the close left is ended")
    Set sc = $ClassMethod(..#SlowIssues, "Reraise", issue, 0.15)
    Do $$$AssertStatusNotOK(sc, "Reraise whose limit the status write outlasts is an error")
    Set text = $System.Status.GetErrorText(sc)
    Do $$$AssertTrue(text [ "runissueanalysis", "the error names runissueanalysis: " _ text)
    Do $$$AssertEquals($ClassMethod(issues, "StatusOf", issue), $Parameter(issues, "Open"), "the status that opens the issue was written")
    Do $$$AssertEquals($ClassMethod(issues, "Analyses", issue), 1, "no analysis was started")
    Do $$$AssertStatusOK($ClassMethod(issues, "Reraise", issue), "Reraise with no limit is applied")
    Do $$$AssertTrue(..AwaitRaised(issue, 2), "the same issue is analyzed again and waits on its task")
}

/// The run of the test-only reconcile HangCommand on the decision's issue, forced closed as no longer valid first, with the node
/// HangNode set to how (see HangNode), and what every recovery that its budget stops leaves: the record failed with the cause
/// product in that run, no new analysis, one warning of the recovery, and no analysis of the issue left uncompleted once step 7 has
/// closed it. text is the part of that warning after its fixed opening, and mark the log mark taken before the run. 0 when the
/// issue could not be forced closed.
Method SpentRun(issue As %String, how As %Integer, Output text As %String, Output mark As %String) As %Boolean
{
    Set uid = ..#KindUid, fixture = "OcuDocket.Test.Core.ClassFixture", text = "", mark = ""
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#HangCommand, $ClassMethod(fixture, "Source", $ClassName(), "HangSource", ..#HangCommand, "", "0")), "the reconcile whose recovery outlasts the budget is compiled")
    If '..Force(issue) Quit 0
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set node = ..#HangNode
    Try {
        Set @node = how
        Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.IssueKpiFixture).SendCommand($ClassMethod(..#HangCommand, "%New")), "the run is applied")
    } Catch exception {
        Do $$$AssertFailure("the run raised " _ exception.DisplayString())
    }
    Kill @node
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "the record is failed with the cause product in that run")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(issue), 1, "no new analysis was started")
    Do $$$AssertEquals(..Warned(mark), 1, "one warning of the recovery was written")
    Set text = ..WarningText(mark, "The product closed the issue " _ issue _ " of the open record " _ uid _ " as no longer valid, with no press, and the reconcile could not raise it again: ")
    Do $$$AssertTrue(..AwaitUncompleted(issue, 0), "step 7 closed the issue, so no analysis of it is uncompleted")
    Quit 1
}

/// (DW-684) A recovery whose budget is spent before its first call (the test-only reconcile's TriesOf, read just before that call,
/// lasts longer than the budget) still makes that call, the status write (only the per-record Spent check before it gates it),
/// and starts no further call: the record fails with the cause product in that run, one warning names closeissue, no analysis is
/// started, and step 7 closes the issue, which ends the analysis the first call left.
Method TestARecoveryWhoseBudgetIsSpentBetweenItsCallsFailsTheRecordInThatRun()
{
    If '..Prepare(.issue) Quit
    If '..SpentRun(issue, 1, .text, .mark) Quit
    Do $$$AssertTrue(text [ "closeissue", "and it names the call not started, closeissue: " _ text)
    Do $$$LogMessage($ClassName() _ " TestARecoveryWhoseBudgetIsSpentBetweenItsCallsFailsTheRecordInThatRun: the reconcile ended " _ ..EndedOf(mark, issue) _ " left analysis(es); the warning reads " _ text)
}

/// (DW-684) A recovery whose budget is spent after the close (the test-only reconcile answers the seconds left as usual for
/// EndLeft and as long spent for Reraise) starts neither the status write that opens the issue nor the analysis: the record fails
/// with the cause product in that run, one warning names the status write that opens the issue, and no analysis is started.
Method TestARecoveryWhoseBudgetIsSpentAfterTheCloseRaisesNothingAndFailsTheRecord()
{
    If '..Prepare(.issue) Quit
    If '..SpentRun(issue, 2, .text, .mark) Quit
    Do $$$AssertTrue(text [ "status write that opens the issue", "and it names the call not started, the status write that opens the issue: " _ text)
    Do $$$LogMessage($ClassName() _ " TestARecoveryWhoseBudgetIsSpentAfterTheCloseRaisesNothingAndFailsTheRecord: the reconcile ended " _ ..EndedOf(mark, issue) _ " left analysis(es); the warning reads " _ text)
}

/// (R-3, QA, DW-747) A listed record whose issue holds an analysis that is not ready, and that no re-raise warning names (the
/// reconcile never raised it again), is not due for a failure by age: the timer's FailDue is 0, as the age of an analysis that the
/// product itself runs decides nothing (the running analysis of such a record is left to settle).
Method TestAListedRecordWhoseIssueNoReRaiseWarningNamesIsNotDueForAFailure()
{
    If '..Prepare(.issue) Quit
    Set uid = ..#KindUid, made = ..#UnnamedIssue, reconcile = "OcuDocket.Flow.Reconcile"
    Do $$$AssertStatusOK(..EndAnalysis(issue), "the analysis of the decision's own issue is ended first")
    If '..MakeIssue(uid, "open", "", $ListBuild("completed", "in progress"), made) Quit
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Analyses(made), 2, "the issue has two analyses, the latest not ready")
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Issues).AnalysisReady(made), "its latest analysis is not ready")
    Do $$$AssertEquals($ClassMethod(reconcile, "Raised", made), 0, "no re-raise warning names the issue")
    Do $$$AssertStatusOK($ClassMethod(..#Candidates, "SetRecordIssue", uid, made), "the record holds it")
    Do $$$AssertNotEquals(..Row(uid).listedAt, "", "the record is listed")
    Do $$$AssertEquals(..Row(uid).state, "open", "the record is open")
    Do $$$AssertEquals($ClassMethod(reconcile, "FailDue"), 0, "the timer has no failure due")
    Do $$$AssertStatusOK($ClassMethod(..#Candidates, "SetRecordIssue", uid, issue), "the record holds its own issue again")
}

/// (DW-684, QA, DW-747) Reraise whose budget is spent after runissueanalysis, while the issue holds no new analysis, stops its
/// read-back wait at the budget: the error says so, and it is not the error of the RaisedWithin wait. The probe starts nothing in
/// the product (its status write and its start answer OK), so the issue never holds a new analysis.
Method TestReraiseWhoseBudgetIsSpentAfterTheStartStopsItsReadBackAtTheBudget()
{
    If '..Guard() Quit
    Set probe = "OcuDocket.Test.Flow.ReraiseIssuesProbe", issue = ..#UnnamedIssue
    Set began = ##class(OcuDocket.Core.Clock).Ticks()
    Set sc = $ClassMethod(probe, "Reraise", issue, 0.5)
    Set spent = ##class(OcuDocket.Core.Clock).Ticks() - began
    Do $$$AssertStatusNotOK(sc, "Reraise whose budget is spent after the start is an error")
    Set text = $System.Status.GetErrorText(sc)
    Do $$$AssertTrue(text [ ("The issue " _ issue _ " holds no new analysis when the run's time budget was spent after runissueanalysis"), "the error names the budget: " _ text)
    Do $$$AssertTrue(text '[ " seconds after runissueanalysis", "the error is not the RaisedWithin text: " _ text)
    Do $$$AssertTrue(spent < $Parameter("OcuDocket.Product.Issues", "RaisedWithin"), "the wait ended with the budget, not with RaisedWithin: " _ spent _ " seconds")
}

/// The removal of the planted press records and calls, then the class's teardown (DecisionPlanCase's, which ends the analysis of the
/// decision's issue and cleans). The test-only reconciles, issue calls and Approve are removed too, with the issue made by SQL, the press
/// records and decision log entries of the Approve, and ^OcuDocket.State as the Approve test found it.
Method OnAfterOneTest(testname As %String) As %Status
{
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Flow.CompleteCall WHERE IssueUid IN (SELECT uid FROM SC_Data.Issue WHERE triggerObjectId = ?)", ..KpiName())
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Flow.CompleteCall WHERE IssueUid = ?", ..#MadeIssue)
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Flow.CompleteCall WHERE IssueUid = ?", ..#RaisedIssue)
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Who = ?", "Zz Analysis")
    Kill ^OcuDocket.Clock("testOffset")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#BudgetCommand)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#HangCommand)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#SlowIssues)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Command)
    Kill @..#CutNode, @..#HangNode
    Set sc = ##super(testname)
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).RemoveIssues(..#Trigger)
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Who = ?", ..#Who)
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.DecisionLog WHERE Who = ?", ..#Who)
    While result.%Next() {
        Do ##class(OcuDocket.Store.DecisionLog).%DeleteId(result.%GetData(1))
    }
    If $Get(^||ReraiseStateTaken) {
        Kill ^OcuDocket.State
        Merge ^OcuDocket.State = ^||ReraiseState
    }
    Kill ^||ReraiseState, ^||ReraiseStateTaken
    Quit sc
}

}
