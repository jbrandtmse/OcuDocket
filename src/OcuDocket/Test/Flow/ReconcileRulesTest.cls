/// Pins the rules the reconcile and its timer share (OcuDocket.Flow.Reconcile, OcuDocket.Flow.Reconciler) on an installed instance
/// of a stack, with no product call and no loaded issue KPI: the one waiting rule (IsWaiting) over every state and listedAt, the
/// failure rule (IsFailing) over built records and fixed instants (an issue the product closed itself fails an open record only once
/// its tries are used up), the time budget of a run (Spent), its place under the press deadline
/// with the product call's timeout, the decision call and the time an Approve spends outside its wait (DW-440), the order in which
/// a run takes the kinds (Order) and the rate of a failing kind's warning (Warns and Forget, and Warns before the instance is ready),
/// all pure, the hold schedule of the timer's close tries (Reconciler.Hold
/// and Reconciler.Next, pure), and a pin on the source that the five callers use the one waiting rule and hold no listedAt
/// condition of their own. It also pins the reconcile's own Ready on an instance that is not ready: for that test only, this
/// process's ISC_DATA_DIRECTORY names a folder with no saved copy beside it and the install's record in ^OcuDocket.Config is
/// rewritten, and both are put back as they were found. The issues the failure rule reads are made by SQL under a trigger no KPI
/// has (the product leaves them alone) and removed after each test. STACK ONLY, NEVER A DEVELOPMENT SLOT.
Class OcuDocket.Test.Flow.ReconcileRulesTest Extends %UnitTest.TestCase
{

/// The trigger of the issues the tests make: no KPI has this name.
Parameter Trigger = "OcuZzRulesTrigger";

/// The creation instant of the records the tests build.
Parameter Created = "2026-12-11T10:00:00Z";

Method OnBeforeOneTest(testname As %String) As %Status
{
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).RemoveIssues(..#Trigger)
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).RemoveIssues(..#Trigger)
    Quit $$$OK
}

/// The instant that is the given number of seconds after the instant, in the form of Clock.Now().
ClassMethod Shift(instant As %String, seconds As %Integer) As %String
{
    Set h = $ZDateTimeH($Translate($Extract(instant, 1, 19), "T", " "), 3)
    Set total = ($Piece(h, ",", 1) * 86400) + $Piece(h, ",", 2) + seconds
    Quit $Translate($ZDateTime((total \ 86400) _ "," _ (total # 86400), 3), " ", "T") _ "Z"
}

/// A record as Reconcile.Records answers it.
ClassMethod Record(issue As %String, state As %String, listed As %String, created As %String = {..#Created}) As %DynamicObject
{
    Quit {"uid":"zz-rules-record", "issue":(issue), "state":(state), "listed":(listed), "created":(created)}
}

Method TestAWaitingRecordIsOpenOrConfirmedWithNoListedAt()
{
    For state = "open", "confirmed", "settled", "withdrawn", "failed" {
        For listed = "", $Char(0), "2026-12-11T10:00:00Z" {
            Set expected = (((state = "open") || (state = "confirmed")) && (listed '= "2026-12-11T10:00:00Z"))
            Do $$$AssertEquals(##class(OcuDocket.Flow.Reconcile).IsWaiting(state, listed), expected, "the state " _ state _ " with listedAt " _ $Select(listed = "": "none", listed = $Char(0): "empty", 1: "an instant"))
        }
    }
    Do $$$AssertEquals(##class(OcuDocket.Flow.Reconcile).WaitingCondition(), "state IN ('open', 'confirmed') AND (listedAt IS NULL OR listedAt = '')", "the SQL form")
}

Method TestARecordWithNoIssueFailsOnceReadyWithinHasPassedSinceItWasCreated()
{
    Set rule = "OcuDocket.Flow.Reconcile"
    Set record = ..Record("", "open", "")
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", record, ..Shift(..#Created, 100)), 0, "100 s after it was created, a record with no issue stays open")
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", record, ..Shift(..#Created, 125)), 1, "125 s after, it fails")
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", ..Record("", "open", "", ""), ..Shift(..#Created, 500)), 0, "a record with no creation instant cannot be judged by age")
}

Method TestARecordWhoseIssueTheProductDoesNotHoldFailsByItsAgeListedOrNot()
{
    Set rule = "OcuDocket.Flow.Reconcile"
    Set gone = "zz-rules-nothing"
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).Held(gone), 0, "the product holds no such issue")
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", ..Record(gone, "open", ""), ..Shift(..#Created, 100)), 0, "100 s: not listed, it stays open")
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", ..Record(gone, "open", ""), ..Shift(..#Created, 125)), 1, "125 s: not listed, it fails")
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", ..Record(gone, "open", ..#Created), ..Shift(..#Created, 125)), 1, "125 s: listed, it fails too")
}

Method TestARecordWhoseHeldIssueIsSpentFailsAtOnce()
{
    Set rule = "OcuDocket.Flow.Reconcile"
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, "zz-rules-closed", "zz-rules-record", "closed"), "a closed issue is made")
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", ..Record("zz-rules-closed", "open", ..#Created), ..#Created), 1, "a listed record whose issue is closed fails, at the instant it was created")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, "zz-rules-ended", "zz-rules-record", "open"), "an open issue is made")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", "zz-rules-ended", 1, "terminated"), "its analysis was terminated")
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", ..Record("zz-rules-ended", "open", ""), ..#Created), 1, "a record whose issue's analysis was terminated fails")
}

Method TestAListedRecordWhoseIssueIsOpenAndAnalysisCompletedNeverFailsForItsAge()
{
    Set rule = "OcuDocket.Flow.Reconcile"
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, "zz-rules-done", "zz-rules-record", "open"), "an open issue is made")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", "zz-rules-done", 1, "completed"), "its analysis completed")
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", ..Record("zz-rules-done", "open", ..#Created), ..Shift(..#Created, 300)), 0, "300 s: listed, the record stays open")
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", ..Record("zz-rules-done", "open", ""), ..Shift(..#Created, 300)), 0, "300 s: not listed yet, but its analysis has ended, so it stays open")
}

/// An issue the product closed itself (closed, noLongerValid) does not fail an open record while the tries made (TriesMade: its
/// re-raise warnings, and never fewer than its analyses less one) are fewer than Reraises, and fails it once they are used up. An
/// issue our own close closed (manual) fails an open record at once. The issue of this test has no re-raise warning, so its
/// analyses alone count its tries.
Method TestARecordWhoseIssueTheProductClosedFailsOnlyOnceItsTriesAreUsedUp()
{
    Set rule = "OcuDocket.Flow.Reconcile", fixture = "OcuDocket.Test.Product.IssueKpiFixture", uid = "zz-rules-product"
    Do $$$AssertEquals($Parameter(rule, "Reraises"), 3, "the record is raised again 3 times")
    Do $$$AssertEquals($ClassMethod(rule, "TriesMade", 0) _ "|" _ $ClassMethod(rule, "TriesMade", 1) _ "|" _ $ClassMethod(rule, "TriesMade", 2) _ "|" _ $ClassMethod(rule, "TriesMade", 4), "0|0|1|3", "with no re-raise warning the tries made are the analyses less one, never below 0")
    Do $$$AssertEquals($ClassMethod(rule, "TriesMade", 1, 1) _ "|" _ $ClassMethod(rule, "TriesMade", 2, 2) _ "|" _ $ClassMethod(rule, "TriesMade", 3, 3) _ "|" _ $ClassMethod(rule, "TriesMade", 4, 1), "1|2|3|3", "the re-raise warnings count each try, also the one that started the first analysis, and the analyses are the floor")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, uid, "zz-rules-record", "closed"), "a closed issue is made")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetResolution", uid, "noLongerValid"), "the product closed it")
    Set record = ..Record(uid, "open", ..#Created)
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", record, ..#Created), 0, "with no analysis (try 1 of 3 is next) the open record does not fail")
    Do $$$AssertEquals($ClassMethod(rule, "Reraisable", uid), 1, "and the issue is raised again")
    For sequence = 1:1:4 {
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", uid, sequence, "terminated"), "analysis " _ sequence _ " is made")
        Do $$$AssertEquals($ClassMethod(rule, "IsFailing", record, ..#Created), (sequence = 4), sequence _ " analysis(es), " _ (sequence - 1) _ " tries made: " _ $Select(sequence = 4: "the record fails", 1: "it does not"))
    }
    Do $$$AssertEquals($ClassMethod(rule, "Reraisable", uid), 0, "at 4 analyses the issue is not raised again")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, "zz-rules-manual", "zz-rules-record", "closed"), "an issue is made")
    Do $$$AssertStatusOK($ClassMethod(fixture, "SetResolution", "zz-rules-manual", "manual"), "our own close closed it")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", "zz-rules-manual", 1, "terminated"), "with one analysis")
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", ..Record("zz-rules-manual", "open", ..#Created), ..#Created), 1, "closed as manual: the open record fails")
}

/// (QA, U-221 c2 and c3) The bound is at most Reraises raises of one candidate, whatever the number of analyses the issue held at
/// the product's first close, and the tries read 1, 2 and 3. A raise is made the way Recover makes it: the try is TriesOf plus 1,
/// the raise starts one more analysis (Issues.Reraise), which the test makes by SQL, and writes its warning (Reconcile.WarnRaised);
/// then the rule is asked again (Reraisable, the rule Recover and IsFailing use). An issue closed with one analysis is raised 3
/// times, and so is an issue closed before any analysis: its first raise starts its first analysis, and its warning counts that
/// try. Each issue's uid is new for each run, so the warnings of an earlier run on the same instance count for none of them.
Method TestAnIssueIsRaisedAgainAtMostThreeTimesWhetherItHoldsNoAnalysisOrOneAtTheFirstClose()
{
    Set rule = "OcuDocket.Flow.Reconcile", fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Set run = $System.Util.CreateGUID()
    For first = 1, 0 {
        Set uid = "zz-rules-bound-" _ first _ "-" _ run, raises = 0, analyses = first, tries = ""
        Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, uid, "zz-rules-record", "closed"), "a closed issue is made")
        Do $$$AssertStatusOK($ClassMethod(fixture, "SetResolution", uid, "noLongerValid"), "the product closed it")
        If first Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", uid, 1, "terminated"), "with its first analysis")
        While $ClassMethod(rule, "Reraisable", uid) && (raises < 10) {
            Set try = $ClassMethod(rule, "TriesOf", uid) + 1
            Set raises = raises + 1, analyses = analyses + 1, tries = tries _ $Select(tries = "": "", 1: ",") _ try
            Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", uid, analyses, "terminated"), "raise " _ raises _ " starts analysis " _ analyses)
            Do $ClassMethod(rule, "WarnRaised", uid, "zz-rules-record", try, 0)
        }
        Do $$$AssertEquals(raises, $Parameter(rule, "Reraises"), "an issue closed by the product with " _ first _ " analysis(es) is raised again " _ $Parameter(rule, "Reraises") _ " times and no more")
        Do $$$AssertEquals(tries, "1,2,3", "its warnings name the tries 1, 2 and 3")
        Do $$$AssertEquals($ClassMethod(rule, "Raised", uid), 3, "the event log holds its 3 re-raise warnings")
    }
}

Method TestARecordWhoseAnalysisRunsFailsReadyWithinAfterTheAnalysisWasCreatedAndAHeldIssueWithNoAnalysisAfterTheRecord()
{
    Set rule = "OcuDocket.Flow.Reconcile"
    Set fixture = "OcuDocket.Test.Product.IssueKpiFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, "zz-rules-runs", "zz-rules-record", "open"), "an open issue is made")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddAnalysis", "zz-rules-runs", 1, "running custom bp"), "its analysis runs")
    Set started = ##class(OcuDocket.Product.Issues).AnalysisStarted("zz-rules-runs")
    Do $$$AssertTrue(started '= "", "the analysis has a creation instant: " _ started)
    Set young = ..Record("zz-rules-runs", "open", "", ..Shift(started, -1000))
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", young, ..Shift(started, 100)), 0, "100 s after the analysis was created, the record stays open, however old the record is")
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", young, ..Shift(started, 125)), 1, "125 s after, it fails")
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", ..Record("zz-rules-runs", "open", ..#Created), ..Shift(started, 300)), 0, "a listed record is not failed by its age while its later analysis runs")
    Do $$$AssertStatusOK($ClassMethod(fixture, "AddIssue", ..#Trigger, "zz-rules-bare", "zz-rules-record", "open"), "an open issue with no analysis is made")
    Set bare = ..Record("zz-rules-bare", "open", "")
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", bare, ..Shift(..#Created, 100)), 0, "100 s after the record was created, a held issue with no analysis leaves it open")
    Do $$$AssertEquals($ClassMethod(rule, "IsFailing", bare, ..Shift(..#Created, 125)), 1, "125 s after, it fails")
}

Method TestARunIsSpentAfterItsBudgetOfFiveWholeSeconds()
{
    Set rule = "OcuDocket.Flow.Reconcile", started = "2026-12-11T10:00:00Z"
    Do $$$AssertEquals($Parameter(rule, "Budget"), 5, "the budget is 5 seconds")
    Do $$$AssertEquals($ClassMethod(rule, "Spent", started, started), 0, "at the start the budget is not spent")
    Do $$$AssertEquals($ClassMethod(rule, "Spent", started, ..Shift(started, 4)), 0, "4 seconds on, it is not spent")
    Do $$$AssertEquals($ClassMethod(rule, "Spent", started, ..Shift(started, 5)), 1, "5 seconds on, it is spent")
    Do $$$AssertEquals($ClassMethod(rule, "Spent", started, ..Shift(started, 80)), 1, "80 seconds on, it is spent")
    Do $$$AssertEquals($ClassMethod(rule, "Spent", "2026-12-11T23:59:55Z", "2026-12-11T23:59:59Z"), 0, "4 seconds on, it is not spent")
    Do $$$AssertEquals($ClassMethod(rule, "Spent", "2026-12-11T23:59:57Z", "2026-12-12T00:00:01Z"), 0, "across midnight, 4 seconds on, it is not spent")
    Do $$$AssertEquals($ClassMethod(rule, "Spent", "2026-12-11T23:59:57Z", "2026-12-12T00:00:02Z"), 1, "across midnight, 5 seconds on, it is spent")
}

/// The press deadline pin (DW-440, E-146). (a) A press queued behind a reconcile reaches the product after the budget and one
/// product call at its timeout (the reconcile's call already started), then spends the decision call's 5 seconds (E-40; a
/// literal) and the Approve's time outside its wait: the sum stays under the deadline, so the Approve's wait is not cut.
/// Action.OutsideWait is the reserve that AwaitAction keeps after the wait, and ApproveTest measures the whole time outside the
/// wait against the room this sum leaves. (b) The wait's own limit and the time outside it stay under the deadline. (c) The
/// reserve is at least 4 s, the room the work after the wait needs at the hosted speed (ApproveTest). A budget, a call timeout,
/// a wait or a deadline moved past that room fails here. The sum counts no step 7 close and no slow step 1 or 2, which the budget
/// does not bound (inference).
Method TestTheBudgetAProductCallTheDecisionCallAndTheTimeOutsideTheWaitFitUnderThePressDeadline()
{
    Set budget = $Parameter("OcuDocket.Flow.Reconcile", "Budget")
    Set timeout = $Parameter("OcuDocket.Product.Client", "Timeout")
    Set within = $Parameter("OcuDocket.Flow.Action", "ActionWithin")
    Set outside = $Parameter("OcuDocket.Flow.Action", "OutsideWait")
    Set deadline = $Parameter("OcuDocket.Flow.Press", "Deadline")
    Do $$$AssertTrue((budget + timeout + 5 + outside) < deadline, "(a) the budget " _ budget _ " s, a product call's timeout " _ timeout _ " s, the decision call's 5 s and " _ outside _ " s outside the wait stay under the press deadline of " _ deadline _ " s")
    Do $$$AssertTrue((within + outside) < deadline, "(b) the wait of " _ within _ " s and " _ outside _ " s outside it stay under the press deadline of " _ deadline _ " s")
    Do $$$AssertTrue(outside >= 4, "(c) the reserve after the wait is at least 4 s")
}

/// The second press deadline inequality (DW-681, DW-676). The sum above leaves out the whole second the product counts: the cut of
/// a wait comes when the whole seconds left of the deadline are at most OutsideWait, which is at the earliest Deadline - OutsideWait
/// - 1 s after the press record's write. A press queued behind the slowest reconcile sees its issue leave the status workflow after
/// the reconcile's hold (Budget plus one product call's Timeout, both read from their parameters) and the decision call's 5 s (E-40;
/// a literal, as in the sum above, because the call's 5 s is no parameter). The earliest cut must be later than that, so that the
/// wait ends with the status and is not cut. A change to the Deadline, the OutsideWait, the Budget or the Timeout that closes the
/// gap fails here, though the sum still holds.
Method TestTheEarliestCutOfAWaitIsLaterThanTheWorstCaseStatusLeave()
{
    Set budget = $Parameter("OcuDocket.Flow.Reconcile", "Budget")
    Set timeout = $Parameter("OcuDocket.Product.Client", "Timeout")
    Set outside = $Parameter("OcuDocket.Flow.Action", "OutsideWait")
    Set deadline = $Parameter("OcuDocket.Flow.Press", "Deadline")
    Set earliestCut = deadline - outside - 1
    Set latestLeave = budget + timeout + 5
    Do $$$AssertTrue(earliestCut > latestLeave, "the earliest cut, at " _ earliestCut _ " s (the deadline " _ deadline _ " s less " _ outside _ " s outside the wait and the whole second the product counts), is later than the worst-case status leave at " _ latestLeave _ " s (the budget " _ budget _ " s, a product call's timeout " _ timeout _ " s and the decision call's 5 s)")
}

Method TestAFailingKindWarnsTheFirstTimeAndThenOnceEveryTenMinutes()
{
    Set rule = "OcuDocket.Flow.Reconcile", first = "2026-12-11T10:00:00Z"
    Do $$$AssertEquals($Parameter(rule, "WarnEvery"), 600, "a kind warns at most every 600 seconds")
    Kill memory
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-a", first, .memory), 1, "the first failure of a kind warns")
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-a", first, .memory), 0, "the same instant again does not")
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-a", ..Shift(first, 599), .memory), 0, "599 seconds on, it does not")
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-a", ..Shift(first, 600), .memory), 1, "600 seconds on, it warns")
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-a", ..Shift(first, 1199), .memory), 0, "599 seconds after that warning, it does not")
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-a", ..Shift(first, 1200), .memory), 1, "600 seconds after that warning, it warns again")
}

Method TestAKindThatSucceededIsForgottenAndTwoKindsAreIndependent()
{
    Set rule = "OcuDocket.Flow.Reconcile", first = "2026-12-11T10:00:00Z"
    Kill memory
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-a", first, .memory), 1, "kind a warns the first time")
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-b", ..Shift(first, 10), .memory), 1, "kind b warns at its first failure, 10 seconds on")
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-a", ..Shift(first, 20), .memory), 0, "kind a does not warn 20 seconds on")
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-b", ..Shift(first, 20), .memory), 0, "nor does kind b")
    Do $ClassMethod(rule, "Forget", "zz-a", .memory)
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-a", ..Shift(first, 30), .memory), 1, "after a run in which kind a succeeded, its next failure warns at once")
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-b", ..Shift(first, 30), .memory), 0, "and kind b is not forgotten with it")
    Do $ClassMethod(rule, "Forget", "zz-never", .memory)
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-never", ..Shift(first, 30), .memory), 1, "a kind forgotten that was never remembered warns")
}

/// DW-436: before the instance is ready (an install's reconcile) every failure of a kind is answered, so Warns with ready 0 answers
/// 1 on a repeat within 600 seconds and still records the instant; with ready 1, or no argument, it is the rate of the tests above.
Method TestAKindThatFailsBeforeTheInstanceIsReadyWarnsOnEveryRun()
{
    Set rule = "OcuDocket.Flow.Reconcile", first = "2026-12-11T10:00:00Z"
    Kill memory
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-a", first, .memory, 0), 1, "not ready: the first failure warns")
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-a", ..Shift(first, 5), .memory, 0), 1, "not ready: 5 seconds on, it warns again")
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-a", ..Shift(first, 5), .memory, 0), 1, "not ready: the same instant again, it warns")
    Do $$$AssertEquals(memory("zz-a"), ..Shift(first, 5), "the instant of the last warning is recorded")
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-a", ..Shift(first, 10), .memory, 1), 0, "ready: 5 seconds after the last warning, the rate holds")
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-a", ..Shift(first, 605), .memory, 1), 1, "ready: 600 seconds after it, it warns")
    Do $$$AssertEquals($ClassMethod(rule, "Warns", "zz-a", ..Shift(first, 606), .memory, 1), 0, "ready: a repeat is suppressed")
    Do $$$AssertEquals($ClassMethod(rule, "Ready"), ##class(OcuDocket.Core.SavedCopy).IsReady(), "Ready answers the saved copy's rule")
}

/// DW-461: the real Reconcile.Ready() (no test subclass) answers 0 on an instance that is not ready and 1 once it is, because it
/// is the saved copy's one ready method. The instance is made not ready for this process alone: ISC_DATA_DIRECTORY names a data
/// directory whose sibling folder does not exist (the IPM path), so the answer is the step after the install's record in
/// ^OcuDocket.Config. The variable and that record are put back as they were found, also when an assertion fails.
Method TestTheRealReadyOfAReconcileAnswersZeroWhileTheInstallHasNotPassedAndOneOnceItHas()
{
    Set rule = "OcuDocket.Flow.Reconcile"
    Set os = ##class(%SYS.Python).Import("os")
    Set original = $System.Util.GetEnviron("ISC_DATA_DIRECTORY")
    Set hadEnded = $Data(^OcuDocket.Config("installEnded")), ended = $Get(^OcuDocket.Config("installEnded"))
    Kill saved
    Merge saved = ^OcuDocket.Config("afterInstall")
    Set file = ##class(%File).TempFilename("ocd")
    Do ##class(%File).Delete(file)
    Set dir = ##class(%File).NormalizeDirectory(file) _ "data"
    Try {
        Do os.environ."__setitem__"("ISC_DATA_DIRECTORY", dir)
        Do $$$AssertEquals($System.Util.GetEnviron("ISC_DATA_DIRECTORY"), dir, "the data directory of this process names a folder with no sibling")
        Do $$$AssertNotTrue(##class(%File).DirectoryExists(##class(OcuDocket.Core.SavedCopy).Folder()), "its sibling folder does not exist, so the install's record decides")
        Kill ^OcuDocket.Config("installEnded"), ^OcuDocket.Config("afterInstall")
        Do $$$AssertEquals($ClassMethod(rule, "Ready"), 0, "no install has ended: Ready is 0")
        Set ^OcuDocket.Config("installEnded") = "2026-12-01T10:00:00Z"
        Do $$$AssertEquals($ClassMethod(rule, "Ready"), 0, "the install has ended and the step after it recorded nothing: Ready is 0")
        Set ^OcuDocket.Config("afterInstall") = "failed", ^OcuDocket.Config("afterInstall", "for") = "2026-12-01T10:00:00Z"
        Do $$$AssertEquals($ClassMethod(rule, "Ready"), 0, "the step after it failed: Ready is 0")
        Set ^OcuDocket.Config("afterInstall") = "passed"
        Do $$$AssertEquals($ClassMethod(rule, "Ready"), 1, "the step after it passed: Ready is 1")
        Do $$$AssertEquals($ClassMethod(rule, "Ready"), ##class(OcuDocket.Core.SavedCopy).IsReady(), "and Ready is the saved copy's answer")
    } Catch exception {
        Do $$$AssertEquals(exception.DisplayString(), "", "no exception while the instance is made not ready")
    }
    If original = "" {
        Do os.environ."pop"("ISC_DATA_DIRECTORY", "")
    } Else {
        Do os.environ."__setitem__"("ISC_DATA_DIRECTORY", original)
    }
    If hadEnded {
        Set ^OcuDocket.Config("installEnded") = ended
    } Else {
        Kill ^OcuDocket.Config("installEnded")
    }
    Kill ^OcuDocket.Config("afterInstall")
    Merge ^OcuDocket.Config("afterInstall") = saved
    Do $$$AssertEquals($System.Util.GetEnviron("ISC_DATA_DIRECTORY"), original, "the data directory of the process is put back")
}

/// DW-434: a run takes the kinds from the first kind the budget of the run before it left, then the kinds before it, so no kind is
/// left by every run.
Method TestARunStartsWithTheFirstKindTheRunBeforeItLeft()
{
    Set rule = "OcuDocket.Flow.Reconcile", kinds = $ListBuild("zz-a", "zz-b", "zz-c")
    Do $$$AssertEquals($ListToString($ClassMethod(rule, "Order", kinds, "")), "0,1,2", "with no kind left, the declarations' own order")
    Do $$$AssertEquals($ListToString($ClassMethod(rule, "Order", kinds, "zz-b")), "1,2,0", "from the kind left, then the kinds before it")
    Do $$$AssertEquals($ListToString($ClassMethod(rule, "Order", kinds, "zz-c")), "2,0,1", "from the last kind, then the first two")
    Do $$$AssertEquals($ListToString($ClassMethod(rule, "Order", kinds, "zz-a")), "0,1,2", "from the first kind: their own order")
    Do $$$AssertEquals($ListToString($ClassMethod(rule, "Order", kinds, "zz-gone")), "0,1,2", "a kind no longer loaded: their own order")
    Do $$$AssertEquals($ClassMethod(rule, "Order", "", "zz-a"), "", "no kind: no place")
}

/// The ticks, from 0 to last, at which Reconciler.Next answers 1 when each of the uids is due from its first tick to the tick it
/// stops being due (a list of uid, first, stop; stop 0 = due to the end).
ClassMethod Queued(schedule As %List, last As %Integer) As %String
{
    Kill memory
    Set queued = ""
    For tick = 0:1:last {
        Set due = []
        Set position = 0
        While $ListNext(schedule, position, entry) {
            If (tick >= $List(entry, 2)) && (($List(entry, 3) = 0) || (tick < $List(entry, 3))) Do due.%Push($List(entry, 1))
        }
        If ##class(OcuDocket.Flow.Reconciler).Next(.memory, due, tick) Set queued = queued _ $Select(queued = "": "", 1: ",") _ tick
    }
    Quit queued
}

Method TestTheHoldDoublesFromTwoTicksToTheMostAndNoLonger()
{
    Set hold = "OcuDocket.Flow.Reconciler"
    Set values = ""
    For attempts = 1:1:10 {
        Set values = values _ $Select(values = "": "", 1: ",") _ $ClassMethod(hold, "Hold", attempts)
    }
    Do $$$AssertEquals(values, "2,4,8,16,32,64,120,120,120,120", "2 ticks, doubling, at most 120 ticks (10 minutes at 5 seconds)")
    Do $$$AssertEquals($Parameter(hold, "HoldMost"), 120, "the most is the parameter")
}

Method TestAnIssueAlwaysDueIsTriedAtTicksZeroTwoSixFourteenAndThirty()
{
    Do $$$AssertEquals(..Queued($ListBuild($ListBuild("a", 0, 0)), 40), "0,2,6,14,30", "one issue due from the start, over 40 ticks")
    Do $$$AssertEquals(..Queued($ListBuild($ListBuild("a", 0, 0)), 400), "0,2,6,14,30,62,126,246,366", "and over 400 ticks the gap stops growing at 120")
}

Method TestAnIssueDueLaterIsTriedAtOnceAndEachIssueKeepsItsOwnHold()
{
    Do $$$AssertEquals(..Queued($ListBuild($ListBuild("a", 0, 0), $ListBuild("b", 5, 0)), 40), "0,2,5,6,7,11,14,19,30,35", "a second issue due from tick 5 is tried at tick 5, then after 2, 4, 8 and 16 ticks")
}

Method TestAnIssueThatIsNoLongerDueIsForgottenAndIsTriedAtOnceWhenItReturns()
{
    Do $$$AssertEquals(..Queued($ListBuild($ListBuild("c", 0, 4), $ListBuild("c", 6, 0)), 12), "0,2,6,8,12", "an issue due at ticks 0 to 3 is tried at 0 and 2, forgotten, and tried at 6 as if new, then after 2 and 4 ticks")
    Do $$$AssertEquals(..Queued($ListBuild($ListBuild("d", 0, 1)), 10), "0", "an issue due for one tick is tried once")
}

/// The source of a method of a class.
ClassMethod Source(class As %String, method As %String) As %String
{
    Set text = ""
    Set stream = ##class(%Dictionary.MethodDefinition).%OpenId(class _ "||" _ method).Implementation
    While 'stream.AtEnd { Set text = text _ stream.ReadLine() _ $Char(10) }
    Quit text
}

/// How many times the needle occurs in the text, the matches not overlapping.
ClassMethod Count(text As %String, needle As %String) As %Integer
{
    Set found = 0, at = 1
    For {
        Set at = $Find(text, needle, at)
        Quit:'at
        Set found = found + 1
    }
    Quit found
}

Method TestTheFiveCallersUseTheOneWaitingRuleAndHoldNoListedAtCondition()
{
    Set reconcile = "OcuDocket.Flow.Reconcile"
    For pin = $ListBuild("OcuDocket.Flow.Reconciler", "Waits", "WaitingCondition()"), $ListBuild(reconcile, "ListRecords", """listed"""), $ListBuild(reconcile, "StartAnalyses", """unlisted"""), $ListBuild(reconcile, "IsFailing", "IsWaiting("), $ListBuild("OcuDocket.Ops.AfterInstall", "WaitListed", "Reconcile).WaitingCondition()") {
        Set text = ..Source($List(pin, 1), $List(pin, 2))
        Do $$$AssertTrue(text [ $List(pin, 3), $List(pin, 1) _ "." _ $List(pin, 2) _ " calls the rule: " _ $List(pin, 3))
        Do $$$AssertTrue($ZConvert(text, "L") '[ "listedat", $List(pin, 1) _ "." _ $List(pin, 2) _ " holds no listedAt condition of its own")
    }
    Set records = ..Source(reconcile, "Records"), literal = ##class(OcuDocket.Flow.Reconcile).WaitingCondition()
    Do $$$AssertEquals(..Count(records, "..#WaitingSql"), 4, "Records writes the Parameter WaitingSql into its two waiting statements of each of the two head tables")
    Do $$$AssertEquals(..Count(records, literal), 0, "and holds no copy of the rule's text")
    Do $$$AssertEquals(..Count(records, "..#IssueTable"), 4, "Records writes the Parameter IssueTable at each EXISTS of its closing statements")
    Do $$$AssertEquals(..Count(records, "SC_Data.Issue"), 0, "and holds no copy of the issue table's name")
    Do $$$AssertEquals(..Count($ZConvert(records, "L"), "listedat"), 8, "listedAt is written only in the eight select lists")
    Do $$$AssertEquals($Parameter(reconcile, "WaitingSql"), literal, "WaitingCondition answers the Parameter WaitingSql")
    Do $$$AssertEquals($Parameter(reconcile, "IssueTable"), $Parameter("OcuDocket.Product.Issues", "IssueTable"), "the issue table of Reconcile is the one Issues names")
    Do $$$AssertTrue(..Source("OcuDocket.Flow.Reconciler", "Immediate") [ "..Waits(""open"")", "the timer's immediate rule asks the waiting rule (Waits) for open records")
    Do $$$AssertTrue(..Source("OcuDocket.Flow.Reconciler", "Pending") [ "Immediate()", "Pending asks the timer's immediate rule")
}

}
