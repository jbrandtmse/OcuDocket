/// Pins the reconcile's failure of a warning that can never be listed (OcuDocket.Flow.Reconcile, DW-175) on an installed instance
/// of a stack: a record whose issue the product closed, whose analysis ended failed, or whose analysis has not ended 120 seconds
/// (by the clock) after it was created, becomes failed with the cause product, through the one candidate writer. Its issue is
/// closed once the product can close it, the state version moves, the reconciler's timer has nothing pending, and a later return
/// of the warning raises nothing. STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches step 1 on, creates and deletes product issues
/// and analyses, stops and starts the analysis item and moves the clock's test offset. It runs only where an install has ended and
/// stops at once on any other instance, before any change. The fixture holds the reconciler's pause, and the install's record
/// ^OcuDocket.Config is put back and the fixture's classes are removed when the class ends. The helpers are ReconcileTest's.
/// Some tests reach the reconcile's rarer paths with an issue made by SQL (ReconcileTest.SqlIssue), so no analysis of the
/// product runs and the product's own task decides nothing: a spent issue found for a record that does not hold it, a step 7 close
/// the product refuses and the next reconcile that goes on past it, a listed warning that no age fails, the close the timer has due
/// once a failed warning's analysis has ended, and the issues the reconcile leaves alone. Three tests let the reconciler's timer
/// run alone, with the fixture's pause lifted and put back: it fails a listed warning whose issue the product spent, it queues the
/// close of an issue the product keeps refusing on a hold that grows (the service credential's password is withheld for that
/// test, and put back on every path), and it queues nothing for an issue whose analysis has not ended.
Class OcuDocket.Test.Tier3.Flow.FailTest Extends %UnitTest.TestCase
{

/// The helpers of the reconcile's tier 3 class.
Parameter Helpers = "OcuDocket.Test.Tier3.Flow.ReconcileTest";

/// A trigger no KPI has: the product leaves an issue under it alone.
Parameter NoKpi = "OcuZzNoKpi";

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
    If ..Ready Do ..Restore()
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
        Do ..Restore()
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).RemoveIssues(..#NoKpi)
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Reset()
    }
    Quit $$$OK
}

/// Takes the clock's test offset away and starts the analysis item again when it does not run. It is safe to call at any time.
ClassMethod Restore()
{
    Kill ^OcuDocket.Clock("testOffset")
    Set item = $Parameter("OcuDocket.Ops.AnalysisItem", "ItemName")
    If '##class(OcuDocket.Product.Production).IsItemRunning(item) Do ##class(OcuDocket.Product.Production).StartItem(item)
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

/// The issue's status, by its uid.
ClassMethod IssueStatus(issueUid As %String) As %String
{
    Quit ##class(OcuDocket.Product.Issues).StatusOf(issueUid)
}

/// The test warning's row: an open record, raised and analyzed with one reconcile. issueUid is its issue.
Method RaiseWarning(uid As %String, Output issueUid As %String)
{
    Do $$$AssertStatusOK($ClassMethod("OcuDocket.Test.Product.IssueKpiFixture", "Record", uid), "the open warning is stored")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "raise: the reconcile is applied")
    Set issueUid = $ClassMethod(..#Helpers, "Row", uid).issueUid
    Do $$$AssertNotEquals(issueUid, "", "raise: the warning holds its issue")
}

/// What a failed record must show: failed with the cause product, not listed, the timer with nothing pending.
Method AssertFailed(uid As %String, label As %String)
{
    Set row = $ClassMethod(..#Helpers, "Row", uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", label _ ": the record is failed with the cause product")
    Do $$$AssertEquals(row.listedAt, "", label _ ": and was never listed")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 0, label _ ": the timer has nothing pending")
}

/// The warning comes back from a recompute, and a reconcile follows: no write to the record, no new issue, no new analysis of its
/// issue. The analyses counted are the issue's own: the product's minute task can close an issue and raise a second one for a
/// record within about 75 seconds, and the analyses of such an issue are not the reconcile's.
Method AssertNotRaisedAgain(uid As %String, issueUid As %String, label As %String)
{
    Set row = $ClassMethod(..#Helpers, "Row", uid)
    Set issues = $ClassMethod(..#Helpers, "Issues").%Size(), analyses = $ClassMethod(..#Helpers, "Analyses", issueUid).%Size()
    Set version = $ClassMethod(..#Helpers, "Version")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "WriteRan", [($ClassMethod(..#Helpers, "Candidate", $Piece(uid, "__", 2)))], .changed), label _ ": the writer is given the subject again")
    Do $$$AssertEquals(changed, 0, label _ ": and wrote nothing")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", label _ ": the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 0, label _ ": with changed 0")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uid).lastUpdatedTime, row.lastUpdatedTime, label _ ": the record was not written")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Issues").%Size(), issues, label _ ": no issue was added")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Analyses", issueUid).%Size(), analyses, label _ ": no analysis of its issue was added")
    Do $$$AssertEquals(..IssueStatus(issueUid), "closed", label _ ": the issue is closed")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version, label _ ": the state version did not move")
}

Method TestAWarningWhoseIssueIsClosedFailsAndIsNotRaisedAgain()
{
    If '..Guard() Quit
    Set uid = $Parameter("OcuDocket.Test.Product.IssueKpiFixture", "Uid")
    Do ..RaiseWarning(uid, .issueUid)
    If issueUid = "" Quit
    Do $$$AssertEquals($ClassMethod(..#Helpers, "WaitEnded", issueUid), "completed", "the analysis completes")
    // The test closes the issue, as the product does when it no longer counts the record.
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).Close([(issueUid)]), "the issue is closed")
    Set version = $ClassMethod(..#Helpers, "Version")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "product closed: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "product closed: with changed 1")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version + 1, "product closed: and the state version moved once")
    Do ..AssertFailed(uid, "product closed")
    Do $$$AssertEquals(..IssueStatus(issueUid), "closed", "product closed: the issue is closed")
    Do ..AssertNotRaisedAgain(uid, issueUid, "again")
}

Method TestAWarningWhoseAnalysisEndsFailedFailsAndIsNotListed()
{
    If '..Guard() Quit
    Set uid = $Parameter("OcuDocket.Test.Product.IssueKpiFixture", "Uid")
    Do ..RaiseWarning(uid, .issueUid)
    If issueUid = "" Quit
    Do $$$AssertEquals($ClassMethod(..#Helpers, "WaitEnded", issueUid), "completed", "the analysis completes")
    // The test ends the analysis other than completed, before any reconcile lists the record.
    Do $$$AssertStatusOK($ClassMethod("OcuDocket.Test.Product.IssueKpiFixture", "SetAnalysisStatus", issueUid, "failed"), "the analysis ends failed")
    Set version = $ClassMethod(..#Helpers, "Version")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "analysis failed: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "analysis failed: with changed 1")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version + 1, "analysis failed: and the state version moved once")
    Do ..AssertFailed(uid, "analysis failed")
    Do $$$AssertEquals(..IssueStatus(issueUid), "closed", "analysis failed: and its issue is closed")
    Do ..AssertNotRaisedAgain(uid, issueUid, "again")
}

/// The Reconcile paths that no real analysis has to reach (DW-200). The issues are made by SQL (ReconcileTest.SqlIssue), so no
/// analysis of the product runs and the product's own task has nothing to decide.
Method TestAnIssueSpentBeforeItsAnalysisStartsIsRecordedNotAnalyzedAndFailsTheRecord()
{
    If '..Guard() Quit
    Set uid = $Parameter("OcuDocket.Test.Product.IssueKpiFixture", "Uid"), issueUid = "zz-fail-spent"
    Do $$$AssertStatusOK($ClassMethod("OcuDocket.Test.Product.IssueKpiFixture", "Record", uid), "the open warning is stored")
    // The issue is closed, has no analysis, and the record does not hold it yet: StartAnalyses finds it by IssueOf.
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", uid, issueUid, "closed"), "the warning has a closed issue with no analysis")
    Set version = $ClassMethod(..#Helpers, "Version")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "spent: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "spent: with changed 1")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version + 1, "spent: and the state version moved once")
    Do ..AssertFailed(uid, "spent")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uid).issueUid, issueUid, "spent: the record holds the issue that was found by IssueOf")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Analyses", issueUid).%Size(), 0, "spent: no analysis was started for the spent issue")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Issues").%Size(), 1, "spent: and no second issue was raised")
    Do ..AssertNotRaisedAgain(uid, issueUid, "again")
}

/// DW-209: step 7 cannot close the issue of a record it just failed, and that is no error of the run. The issue, made by SQL in the
/// status workflow with no workflow task behind it, is one the product refuses to close, and its analysis failed: step 6 fails the
/// record (a write), then step 7's close is refused. The reconcile is applied, with changed 1 and the state version moved once,
/// and the refusal is one warning in the event log. DW-199: the next reconcile tries that close again in step 1, logs the refusal
/// as a warning and goes on with the rest, so its raise runs and the product closes the issue of the record its KPI no longer
/// counts.
Method TestAStepSevenCloseTheProductRefusesIsALoggedWarningAndNotTheErrorOfTheRun()
{
    If '..Guard() Quit
    Set uid = $Parameter("OcuDocket.Test.Product.IssueKpiFixture", "Uid"), issueUid = "zz-fail-workflow"
    Do $$$AssertStatusOK($ClassMethod("OcuDocket.Test.Product.IssueKpiFixture", "Record", uid), "the open warning is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", uid, issueUid, "workflow", "failed", 1), "the warning holds an issue in the status workflow whose analysis failed")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Settled(issueUid), 1, "the reconcile will try to close it")
    Set version = $ClassMethod(..#Helpers, "Version")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "step 7: the reconcile is applied, as the refused close is no error of the run")
    Do $$$AssertEquals(outcome.Changed, 1, "step 7: and it says that it changed what a reader sees")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version + 1, "step 7: the state version moved once")
    Do ..AssertFailed(uid, "step 7")
    Do $$$AssertEquals(..IssueStatus(issueUid), "workflow", "step 7: the issue is as it was")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "ErrorsLogged", mark, "a later reconcile tries again", 3), 1, "step 7: the refusal is one warning in the event log")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "ErrorsLogged", mark, "OcuDocket coded error"), 0, "step 7: and no error")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "again: a close refused in step 1 stops nothing, so the reconcile is applied")
    Do $$$AssertTrue($ClassMethod(..#Helpers, "ErrorsLogged", mark, "a later reconcile tries again", 3) >= 1, "again: the refusal went to the event log as a warning")
    // The raise that the refused close no longer stops runs: the product closes the issue of a record its KPI no longer counts.
    Set issue = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status, resolutionType", issueUid)
    Do $$$AssertEquals(issue.status _ "|" _ issue.resolutionType, "closed|noLongerValid", "again: the raise ran, and the product closed the issue itself")
}

/// A warning that is listed is never failed for its age: once its analysis ended and it was listed, 300 seconds later (by the
/// clock) it is open still, also when its issue has a later analysis that has not ended. The 120 seconds count only for a record
/// that is not listed.
Method TestAListedWarningNeverFailsForItsAge()
{
    If '..Guard() Quit
    Set uid = $Parameter("OcuDocket.Test.Product.IssueKpiFixture", "Uid"), issueUid = "zz-fail-age"
    Do $$$AssertStatusOK($ClassMethod("OcuDocket.Test.Product.IssueKpiFixture", "Record", uid), "the open warning is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", uid, issueUid, "open", "completed", 1), "the warning holds an open issue whose analysis completed")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "listed: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "listed: with changed 1")
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", $ClassMethod(..#Helpers, "Row", uid).listedAt), "listed: the warning is listed")
    Do $$$AssertStatusOK($ClassMethod("OcuDocket.Test.Product.IssueKpiFixture", "AddAnalysis", issueUid, 2, "running custom bp"), "listed: the issue has a second analysis, which runs")
    Set started = ##class(OcuDocket.Product.Issues).AnalysisStarted(issueUid)
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", started), "listed: its latest analysis has a creation instant: " _ started)
    Set version = $ClassMethod(..#Helpers, "Version")
    Try {
        Set ^OcuDocket.Clock("testOffset") = 300
        Set outcome = ..Reconcile()
        Do $$$AssertEquals(outcome.Outcome, "applied", "300 s: the reconcile is applied")
        Do $$$AssertEquals(outcome.Changed, 0, "300 s: with changed 0")
    } Catch exception {
        Do $$$AssertFailure("the age test raised " _ exception.DisplayString())
    }
    Kill ^OcuDocket.Clock("testOffset")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uid).state, "open", "300 s: the listed warning is still open")
    Do $$$AssertEquals(..IssueStatus(issueUid), "open", "300 s: and its issue is open")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version, "300 s: and the state version did not move")
}

/// The real seconds that have passed since the instant, with no test offset.
ClassMethod Passed(started As %String) As %Integer
{
    Kill ^OcuDocket.Clock("testOffset")
    Quit ##class(OcuDocket.Flow.Reconcile).Elapsed(started, ##class(OcuDocket.Core.Clock).Now())
}

Method TestAWarningNotReadyIn120SecondsFails()
{
    If '..Guard() Quit
    Set uid = $Parameter("OcuDocket.Test.Product.IssueKpiFixture", "Uid")
    Set item = $Parameter("OcuDocket.Ops.AnalysisItem", "ItemName")
    Set issueUid = ""
    // The analysis item is held, so the analysis the raise starts does not end.
    Set held = ##class(OcuDocket.Product.Production).StopItem(item)
    Do $$$AssertStatusOK(held, "the analysis item is held")
    If $$$ISOK(held) {
        Try {
            Do ..RaiseWarning(uid, .issueUid)
            Set status = $ClassMethod(..#Helpers, "LatestStatus")
            Do $$$AssertTrue((status '= "completed") && (status '= "failed") && (status '= "terminated"), "the analysis is held: " _ status)
            Set started = ##class(OcuDocket.Product.Issues).AnalysisStarted(issueUid)
            Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", started), "the analysis has a creation instant: " _ started)

            // 100 seconds after the analysis was created, by the clock: the record stays open. The offset leaves out the real
            // seconds that have passed since the analysis was created.
            Set ^OcuDocket.Clock("testOffset") = 100 - ..Passed(started)
            Set version = $ClassMethod(..#Helpers, "Version")
            Set outcome = ..Reconcile()
            Do $$$AssertEquals(outcome.Outcome, "applied", "100 s: the reconcile is applied")
            Do $$$AssertEquals(outcome.Changed, 0, "100 s: with changed 0")
            Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uid).state, "open", "100 s: the record stays open")

            // 125 seconds after it was created: the record fails. The product refuses to close an issue while its analysis runs,
            // so the reconcile leaves the issue to a later one.
            Set ^OcuDocket.Clock("testOffset") = 125 - ..Passed(started)
            Set outcome = ..Reconcile()
            Do $$$AssertEquals(outcome.Outcome, "applied", "125 s: the reconcile is applied")
            Do $$$AssertEquals(outcome.Changed, 1, "125 s: with changed 1")
            Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version + 1, "125 s: and the state version moved once")
            Do ..AssertFailed(uid, "125 s")
        } Catch exception {
            Do $$$AssertFailure("the 120 second test raised " _ exception.DisplayString())
        }
    }
    // Whatever happened: the offset goes, the item runs again, and the analysis is let end.
    Kill ^OcuDocket.Clock("testOffset")
    Do ##class(OcuDocket.Product.Production).StartItem(item)
    For tries = 1:1:30 {
        If ##class(OcuDocket.Product.Production).IsItemRunning(item) Quit
        Hang 1
    }
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).IsItemRunning(item), "the analysis item runs again")
    If issueUid = "" Quit
    Do $$$AssertEquals($ClassMethod(..#Helpers, "WaitEnded", issueUid), "completed", "the held analysis ends once the item runs again")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "ended: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 0, "ended: with changed 0")
    Do $$$AssertEquals(..IssueStatus(issueUid), "closed", "ended: the issue of the failed record is closed")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uid).state, "failed", "ended: and the record is still failed")
    Do $$$AssertEquals($ClassMethod(..#Helpers, "Waiting"), 0, "ended: nothing waits in the product")
    Do ..AssertNotRaisedAgain(uid, issueUid, "again")
}

/// DW-198: a warning failed while its analysis ran keeps an open issue, which the product cannot close until the analysis ends.
/// The reconciler's timer has nothing pending while it runs, has the close pending once it has ended, and the next reconcile's
/// step 1 closes it with closeissue, not the product's own close of an issue it no longer counts.
Method TestTheIssueOfAWarningFailedWhileItsAnalysisRanIsClosedOnceTheAnalysisEnds()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set uid = $Parameter(fixture, "Uid"), issueUid = "zz-fail-later"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid), "the open warning is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", uid, issueUid, "open", "running custom bp", 1), "the warning holds an open issue whose analysis runs")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordFailed($Parameter(fixture, "Object"), uid, "product", .written), "the warning is failed, as for its age")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 0, "running: the timer has nothing pending, as the product cannot close the issue yet")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetAnalysisStatus", issueUid, "completed"), "the analysis ends")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 1, "ended: the timer has the close of the issue pending")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "ended: the reconcile is applied")
    Do $$$AssertEquals(outcome.Changed, 0, "ended: with changed 0")
    Set issue = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status, resolutionType", issueUid)
    Do $$$AssertEquals(issue.status, "closed", "ended: the issue is closed")
    Do $$$AssertNotEquals(issue.resolutionType, "noLongerValid", "ended: by step 1's closeissue, not by the product's own close: " _ issue.resolutionType)
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 0, "closed: the timer has nothing pending")
}

/// The reconcile leaves two issues alone, and the timer has neither pending: the issue of a warning failed with the cause action
/// (Epic 9 decides about it), and an issue that a withdrawn warning holds but the product no longer has.
Method TestTheIssuesOfAnActionFailureAndOfAnIssueThatIsGoneAreLeftAlone()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture", object = $Parameter(fixture, "Object")
    Set uid = $Parameter(fixture, "Uid"), issueUid = "zz-fail-action", gone = "zz-test-warning__zz-test_20261211T1000Z"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid), "the open warning is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", uid, issueUid, "open", "completed", 1), "it holds an open issue whose analysis completed")
    Set path = ##class(OcuDocket.Product.DataApi).PathOf(object)
    Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Update(path, uid, {"state":"failed", "cause":"action"}), "the warning is failed by an action")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", gone, , "withdrawn"), "a withdrawn warning is stored")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordIssue(object, gone, "zz-fail-gone"), "it holds the uid of an issue the product does not have")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 0, "the timer has nothing pending")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Outcome, "applied", "the reconcile is applied")
    Set issue = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("Issue", "status, resolutionType", issueUid)
    Do $$$AssertNotEquals(issue.resolutionType, "manual", "the reconcile did not close the action failure's issue with closeissue: " _ issue.status _ " " _ issue.resolutionType)
    Do $$$AssertEquals($ClassMethod(..#Helpers, "ErrorsLogged", mark, "a later reconcile tries again", 3), 0, "and it tried no close the product refused")
}

/// The creation instant of the record with the uid, in the form of Clock.Now(), or empty.
ClassMethod CreatedOf(uid As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT recordCreatedTime FROM SC_Data." _ $Parameter("OcuDocket.Test.Product.IssueKpiFixture", "Object") _ " WHERE uid = ?", uid)
    If 'result.%Next() || (result.%GetData(1) = "") Quit ""
    Quit $Translate($Extract(result.%GetData(1), 1, 19), " ", "T") _ "Z"
}

/// Lets the reconciler's timer run: ends the fixture's pause (the timer starts when it was the last one), and the timer's item
/// runs, so a window with no reconcile queued is the timer's own answer.
Method LetTheTimerRun()
{
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.IssueKpiFixture).ResumeReconciler(), "the timer runs")
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).IsItemRunning($Parameter("OcuDocket.Ops.ReconcilerItem", "ItemName")), "the timer's item is running")
}

/// Holds the timer again, as the fixture had it.
Method HoldTheTimer()
{
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.IssueKpiFixture).PauseReconciler(), "the timer is held again")
}

/// DW-206: an open, listed warning whose issue the product then spends is failed by the timer alone: Pending is 1, and with the
/// timer running and no reconcile sent by the test, the record reads failed with the cause product within 20 seconds.
Method TestAListedWarningWhoseIssueTheProductSpendsIsFailedByTheTimerAlone()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set uid = $Parameter(fixture, "Uid"), issueUid = "zz-fail-timer"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid), "the open warning is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", uid, issueUid, "open", "completed", 1), "it holds an open issue whose analysis completed")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Changed, 1, "listed: the reconcile lists it")
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", $ClassMethod(..#Helpers, "Row", uid).listedAt), "listed: the warning is listed")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 0, "listed: the timer has nothing pending")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetAnalysisStatus", issueUid, "failed"), "the product's analysis ends failed")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 1, "spent: the timer has the failure pending")
    Set state = ""
    Try {
        Do ..LetTheTimerRun()
        For tries = 1:1:100 {
            Set state = $ClassMethod(..#Helpers, "Row", uid).state
            If state '= "open" Quit
            Hang 0.2
        }
    } Catch exception {
        Do $$$AssertFailure("the timer test raised " _ exception.DisplayString())
    }
    Do ..HoldTheTimer()
    Set row = $ClassMethod(..#Helpers, "Row", uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "timer: the record is failed with the cause product within 20 seconds, with no command sent by the test")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 0, "timer: and nothing is pending")
}

/// DW-207: an open record whose issue the product no longer holds is failed once its creation is ReadyWithin seconds back, and
/// the install's wait stops at once on it. The issue and its analyses are purged after the raise; the clock's offset puts the
/// record's creation 100, then 125 seconds back.
Method TestAWarningWhoseIssueIsGoneFailsOnceItIsOldEnoughAndTheInstallWaitStopsAtOnce()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set uid = $Parameter(fixture, "Uid"), object = $Parameter(fixture, "Object")
    Set since = ##class(OcuDocket.Core.Clock).Now()
    Do ..RaiseWarning(uid, .issueUid)
    If issueUid = "" Quit
    Do $ClassMethod(fixture, "PurgeIssues")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Held(issueUid), 0, "the product holds the issue no more")
    Set created = ..CreatedOf(uid)
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", created), "the record has a creation instant: " _ created)
    If created = "" Quit
    Try {
        Set ^OcuDocket.Clock("testOffset") = 100 - ..Passed(created)
        Set version = $ClassMethod(..#Helpers, "Version")
        Set outcome = ..Reconcile()
        Do $$$AssertEquals(outcome.Outcome, "applied", "100 s: the reconcile is applied")
        Do $$$AssertEquals(outcome.Changed, 0, "100 s: with changed 0")
        Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uid).state, "open", "100 s: the record stays open")
        Set ^OcuDocket.Clock("testOffset") = 125 - ..Passed(created)
        Set outcome = ..Reconcile()
        Do $$$AssertEquals(outcome.Outcome, "applied", "125 s: the reconcile is applied")
        Do $$$AssertEquals(outcome.Changed, 1, "125 s: with changed 1")
        Do $$$AssertEquals($ClassMethod(..#Helpers, "Version"), version + 1, "125 s: and the state version moved once")
        Do ..AssertFailed(uid, "125 s")
    } Catch exception {
        Do $$$AssertFailure("the 125 second test raised " _ exception.DisplayString())
    }
    Kill ^OcuDocket.Clock("testOffset")
    Set sc = ##class(OcuDocket.Ops.AfterInstall).WaitListed(10, .report, [(object)], since)
    Do $$$AssertStatusNotOK(sc, "the install's wait stops")
    Set text = $System.Status.GetErrorText(sc)
    Do $$$AssertTrue(text [ "failed while the install waited", "with the message of a failed candidate, found at its first poll")
    Do $$$AssertTrue(text '[ "was not listed within", "and not the message of its limit of 10 seconds")
}

/// DW-207 (a): an open record that holds no issue, because the product made none for it, is failed once its creation is
/// ReadyWithin seconds back, listed or not, and nothing is pending for it afterwards. The step that fails records is called
/// alone, so the raise does not make the issue the record lacks; the clock's offset puts its creation 100, then 125 seconds back.
Method TestAnOpenRecordThatHoldsNoIssueFailsOnceItIsOldEnoughAndLeavesNothingPending()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set uid = $Parameter(fixture, "Uid"), object = $Parameter(fixture, "Object"), kind = $Parameter(fixture, "Kind")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid), "the open warning is stored, with no issue")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 1, "it waits to be listed, so the timer has it pending")
    Set created = ..CreatedOf(uid)
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", created), "the record has a creation instant: " _ created)
    If created = "" Quit
    Set changed = 0
    Try {
        Set ^OcuDocket.Clock("testOffset") = 100 - ..Passed(created)
        Do $$$AssertStatusOK(##class(OcuDocket.Flow.Reconcile).FailRecords(kind, object, .changed, []), "100 s: the step runs")
        Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uid).state, "open", "100 s: the record stays open")
        Set ^OcuDocket.Clock("testOffset") = 125 - ..Passed(created)
        Set failed = []
        Do $$$AssertStatusOK(##class(OcuDocket.Flow.Reconcile).FailRecords(kind, object, .changed, failed), "125 s: the step runs")
        Do $$$AssertEquals(changed, 1, "125 s: it reports a change")
        Do ..AssertFailed(uid, "125 s")
    } Catch exception {
        Do $$$AssertFailure("the 125 second test raised " _ exception.DisplayString())
    }
    Kill ^OcuDocket.Clock("testOffset")
}

/// DW-206 and DW-207 (b), the timer's side: an open, listed record whose issue the product no longer holds has the failure pending
/// at once, whatever its age, and the next reconcile fails it once its creation is ReadyWithin seconds back.
Method TestAListedWarningWhoseIssueIsGoneHasTheFailurePending()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set uid = $Parameter(fixture, "Uid"), issueUid = "zz-fail-gone"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid), "the open warning is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", uid, issueUid, "open", "completed", 1), "it holds an open issue whose analysis completed")
    Set outcome = ..Reconcile()
    Do $$$AssertEquals(outcome.Changed, 1, "listed: the reconcile lists it")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconcile).FailDue(), 0, "listed: no failure is due")
    Do $ClassMethod(fixture, "PurgeIssues")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Held(issueUid), 0, "the product holds the issue no more")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconcile).FailDue(), 1, "gone: a failure is due at once, whatever the record's age (the timer queues for it until the next reconcile fails it)")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 1, "gone: the timer has it pending")
    Set created = ..CreatedOf(uid)
    Do $$$AssertTrue($ClassMethod(..#Helpers, "IsInstant", created), "the record has a creation instant: " _ created)
    If created = "" Quit
    Try {
        Set ^OcuDocket.Clock("testOffset") = 125 - ..Passed(created)
        Set outcome = ..Reconcile()
        Do $$$AssertEquals(outcome.Changed, 1, "125 s: the reconcile fails it")
        Do $$$AssertEquals($ClassMethod(..#Helpers, "Row", uid).state, "failed", "125 s: the record is failed")
    } Catch exception {
        Do $$$AssertFailure("the 125 second test raised " _ exception.DisplayString())
    }
    Kill ^OcuDocket.Clock("testOffset")
}

/// The password of the service credential, kept for the caller to put back (never printed or logged).
ClassMethod WithholdPassword() As %String
{
    Set credential = ##class(Ens.Config.Credentials).%OpenId(##class(OcuDocket.Product.Client).#CredentialsId)
    If '$IsObject(credential) Quit ""
    Set password = credential.Password
    Set credential.Password = ""
    Set sc = credential.%Save()
    If $$$ISERR(sc) {
        Set credential.Password = password
        Quit ""
    }
    Quit password
}

/// Puts the service credential's password back.
ClassMethod RestorePassword(password As %String) As %Status
{
    If password = "" Quit $$$OK
    Set credential = ##class(Ens.Config.Credentials).%OpenId(##class(OcuDocket.Product.Client).#CredentialsId)
    If '$IsObject(credential) Quit $$$ERROR($$$GeneralError, "The service credential is not there.")
    Set credential.Password = password
    Quit credential.%Save()
}

/// DW-208: the close of an issue that the product refuses on every try is queued on a hold that grows, not every tick. A record
/// failed with the cause product holds an open issue whose analysis waits with no workflow task (the product can close it); the
/// service credential's password is withheld, so every close is refused. With the timer running for 40 seconds it queues at most 4
/// reconciles, with growing gaps (ticks 0, 2 and 6 of a timer that ticks every 5 seconds), where it queued one for every tick
/// before. With the password back, the issue is closed within 80 seconds, on the next try of the schedule.
Method TestTheTimerBacksOffFromAnIssueTheProductKeepsRefusingToClose()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture", object = $Parameter(fixture, "Object")
    Set uid = $Parameter(fixture, "Uid"), issueUid = "zz-fail-refused", records = "OcuDocket.Test.Flow.ReconcilerTest"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid), "the open warning is stored")
    // The issue is under a trigger no KPI has, so the product's own minute task never closes it while the timer's tries are refused.
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#NoKpi, issueUid, uid, "open"), "it has an open issue")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", issueUid, 1, "workflow"), "whose analysis waits on a task that there is none of")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordIssue($Parameter(fixture, "Object"), uid, issueUid), "which the record holds")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordFailed(object, uid, "product", .written), "the warning is failed with the cause product")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconcile).CloseDue(), 1, "its close is due")
    Set password = ..WithholdPassword()
    Do $$$AssertTrue(password '= "", "the service credential's password is withheld")
    Set queued = 0, offsets = ""
    Set held = (password '= "")
    Try {
        If held {
            Set mark = $ClassMethod(records, "HeaderMark")
            Do ..LetTheTimerRun()
            Hang 40
            Set queued = $ClassMethod(records, "Timers", mark)
            Set first = $ClassMethod(records, "FirstHeader", mark)
            If first '= "" Set offsets = $ClassMethod(records, "Offsets", first)
            Do $$$AssertEquals(..IssueStatus(issueUid), "open", "40 s: the issue is as it was")
            // The password goes back while the timer runs on, so that the next try of its schedule is the one that closes the issue.
            Do $$$AssertStatusOK(..RestorePassword(password), "the service credential's password is back")
            Set password = ""
            For tries = 1:1:80 {
                If ..IssueStatus(issueUid) = "closed" Quit
                Hang 1
            }
        }
    } Catch exception {
        Do $$$AssertFailure("the refused close test raised " _ exception.DisplayString())
    }
    If password '= "" Do $$$AssertStatusOK(..RestorePassword(password), "the service credential's password is back on every path")
    Set password = ""
    If held Do ..HoldTheTimer()
    Do $$$AssertTrue((queued >= 3) && (queued <= 4), "the timer queued 3 or 4 reconciles in 40 seconds (it queued one for every tick, about 8, before): " _ queued)
    Do $$$AssertTrue($ListLength(offsets) >= 3, "and at least 3, to see the gaps: " _ $ListToString(offsets))
    If $ListLength(offsets) >= 3 Do $$$AssertTrue((($List(offsets, 3) - $List(offsets, 2)) - ($List(offsets, 2) - $List(offsets, 1))) >= 5000, "and each gap is at least one tick (5 s) longer than the one before: " _ $ListToString(offsets))
    Do $$$AssertEquals(..IssueStatus(issueUid), "closed", "with the password back, the issue is closed within 80 seconds")
}

/// DW-213 (measured, see the spec): a warning failed while its analysis runs keeps an open issue, and an analysis that never ends
/// leaves it open. With the timer running for 15 seconds, it has neither a close nor a failure due and queues no reconcile for
/// that issue, and the record stays failed with the cause product.
Method TestNoTimerReconcileIsQueuedWhileTheAnalysisOfAFailedWarningHasNotEnded()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture", object = $Parameter(fixture, "Object")
    Set uid = $Parameter(fixture, "Uid"), issueUid = "zz-fail-never", records = "OcuDocket.Test.Flow.ReconcilerTest"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Record", uid), "the open warning is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Helpers, "SqlIssue", uid, issueUid, "open", "running custom bp", 1), "it holds an open issue whose analysis runs and does not end")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordFailed(object, uid, "product", .written), "the warning is failed, as for its age")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconcile).CloseDue(), 0, "no close is due")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconcile).FailDue(), 0, "no failure is due")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconciler).Pending(), 0, "the timer has nothing pending")
    Set mark = $ClassMethod(records, "HeaderMark")
    Do ..LetTheTimerRun()
    Hang 15
    Set queued = $ClassMethod(records, "Timers", mark)
    Do ..HoldTheTimer()
    Do $$$AssertEquals(queued, 0, "15 seconds with the timer running: no reconcile was queued")
    Do $$$AssertEquals(..IssueStatus(issueUid), "open", "the issue is open still (the recorded residual of DW-213: nothing closes it while its analysis runs)")
    Set row = $ClassMethod(..#Helpers, "Row", uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|product", "and the record is failed with the cause product")
}

}
