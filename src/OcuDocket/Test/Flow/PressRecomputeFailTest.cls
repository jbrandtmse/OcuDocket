/// Pins what an Approve and a Confirm do after the apply when the recompute reports an error, and when the recompute succeeds and
/// the KPI read after it fails (OcuDocket.Flow.Approve, OcuDocket.Flow.Confirm, AD-10, AD-11, AD-13). A failed recompute: the
/// press stays applied, with the done path's sentence, entry, effect and version, and no figure is stated as moved, because the
/// KPI figures are not read again; the failure is logged once, by Action.RecomputeAfter, no other line is logged after the apply,
/// and the reconcile it queues still follows. A good recompute: the KPI figures are read again, and a read that fails then is
/// logged once and leaves the press applied with no figure moved. Each test drives the fixture and the command of ApproveTest or
/// ConfirmTest through a helper instance of that class (Drive: its setup, its seams, its teardown), with the seams of that
/// command: figuresMove (the KPI figure zz-k1 moves between the read before and the read after) with recomputeFail (the
/// recompute fails inside the real RecomputeAfter), or figuresFail alone (the second KPI read fails). The answer is the
/// contract's, made by Api.Area.PressAnswer from the press record alone. Each test sets up and removes its own fixture, because
/// the two classes load the same fixture and cannot both be set up at once. STACK ONLY, NEVER A DEVELOPMENT SLOT, as ApproveTest
/// and ConfirmTest are: it switches steps on, writes test records and rows of the data API, plants a plug-in and restarts the
/// change item. It stops at once on an instance whose install has not ended.
Class OcuDocket.Test.Flow.PressRecomputeFailTest Extends %UnitTest.TestCase
{

/// The Approve whose recompute fails stays applied and moves no figure.
Method TestAnApproveWhoseRecomputeFailsStaysAppliedAndMovesNoFigure()
{
    Do ..Drive("OcuDocket.Test.Flow.ApproveTest", "TestAnApproveWhoseRecomputeFailsStaysAppliedAndMovesNoFigure", "ApproveBody")
}

/// The Confirm whose recompute fails stays applied and moves no figure.
Method TestAConfirmWhoseRecomputeFailsStaysAppliedAndMovesNoFigure()
{
    Do ..Drive("OcuDocket.Test.Flow.ConfirmTest", "TestAConfirmWhoseRecomputeFailsStaysAppliedAndMovesNoFigure", "ConfirmBody")
}

/// The Approve whose recompute succeeds reads the KPI figures again; a read that fails then is logged once and moves no figure.
Method TestAnApproveWhoseKpiReadFailsAfterAGoodRecomputeLogsItOnce()
{
    Do ..Drive("OcuDocket.Test.Flow.ApproveTest", "TestAnApproveWhoseKpiReadFailsAfterAGoodRecomputeLogsItOnce", "ApproveReadBody")
}

/// The Confirm whose recompute succeeds reads the KPI figures again; a read that fails then is logged once and moves no figure.
Method TestAConfirmWhoseKpiReadFailsAfterAGoodRecomputeLogsItOnce()
{
    Do ..Drive("OcuDocket.Test.Flow.ConfirmTest", "TestAConfirmWhoseKpiReadFailsAfterAGoodRecomputeLogsItOnce", "ConfirmReadBody")
}

/// Runs the method body of this class with a helper instance of the test class helperClass, inside that class's own setup and
/// teardown: OnBeforeAllTests, Guard and OnBeforeOneTest(name), then the body, then a wait for every reconcile queued since the
/// start (RecomputeTest.Settle), OnAfterOneTest(name) and OnAfterAllTests. The teardown also runs after an error in the setup or
/// the body, and the error fails the test. The helper's assertions log into this test.
Method Drive(helperClass As %String, name As %String, body As %String)
{
    Do ..ForgetPackages()
    Set start = ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
    Set helper = $ClassMethod(helperClass, "%New", ..Manager)
    Set error = ""
    Try {
        Set sc = helper.OnBeforeAllTests()
        Do $$$AssertStatusOK(sc, "the fixture of " _ helperClass _ " is prepared")
        If $$$ISOK(sc) && helper.Guard() {
            Do helper.OnBeforeOneTest(name)
            Do $Method($this, body, helper)
        }
    } Catch exception {
        Set error = exception.DisplayString()
    }
    Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(start)
    Try {
        Do helper.OnAfterOneTest(name)
    } Catch exception {
        Set error = error _ exception.DisplayString()
    }
    Do helper.OnAfterAllTests()
    Do $$$AssertEquals(error, "", "the test ran to its end without an error")
}

/// Drops the OcuDocket Python packages from this process, so that the next call of the bridge imports the files that are on disk
/// then. The two fixtures plant different plug-in files, and the bridge refuses a process whose loaded package no longer matches
/// the files on disk (Rules.Bridge.RestartMessage); a test that runs one fixture after the other in one process needs a clean
/// import for each. It touches this process only, never the product's code.
ClassMethod ForgetPackages() [ Language = python ]
{
    import importlib
    import sys
    for name in list(sys.modules):
        if name.split(".")[0] in ("ocudocket", "ocudocket_io", "ocudocket_tools"):
            del sys.modules[name]
    importlib.invalidate_caches()
}

/// The Approve of the cancel option with the recompute made to fail, and every value the done path holds.
Method ApproveBody(helper As OcuDocket.Test.Flow.ApproveTest)
{
    Set approve = "OcuDocket.Test.Flow.ApproveTest"
    Set uid = $Parameter(approve, "Uid")
    Do helper.Decision()
    Set id = helper.Press("cancel", $ClassMethod(approve, "Amount"))
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set header = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set ^OcuDocket.Test("approve", "recomputeFail") = 1
    Set ^OcuDocket.Test("approve", "figuresMove") = 1
    Set outcome = helper.Approve(uid, "cancel", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve stays applied and changed is 1")
    Do $$$AssertEquals($ClassMethod(approve, "Rows"), "canceled|absent|open", "the plan was applied")
    Set row = $ClassMethod(approve, "Row", uid)
    Do $$$AssertEquals(row.state, "settled", "the candidate is settled")
    Set press = $ClassMethod(approve, "Record", id)
    Set entry = $ClassMethod(approve, "Newest")
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Code, "applied|", "the press record is ended applied, with no code")
    Do $$$AssertEquals(press.Sentence, "You canceled 172 lines.", "it holds the done path's sentence")
    Do $$$AssertEquals(press.LogEntry, entry.id, "it holds the newest entry")
    Do $$$AssertEquals(press.Moved, "[]", "and no figure moved")
    Set answer = ##class(OcuDocket.Api.Area).PressAnswer(press, "")
    Do $$$AssertEquals(answer.moved.%Size(), 0, "the contract's answer states no figure as moved")
    Do $$$AssertEquals(answer.outcome _ "|" _ answer.sentence, "applied|You canceled 172 lines.", "the answer is applied, with the same sentence")
    Do $$$AssertEquals(answer.effect.%ToJSON(), press.StatedEffect, "and its effect is the press's stated lines")
    Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "done|You canceled 172 lines.", "the entry is done, with the option's sentence as its effect")
    Do $$$AssertTrue(entry.figures.%Size() > 0, "the press stated its lines")
    Do $$$AssertEquals(entry.figures.%ToJSON(), press.StatedEffect, "and the press's stated lines are the entry's figures")
    Do $$$AssertEquals($Get(^OcuDocket.Test("approve", "moves")), 1, "the KPI figures were read once, before the apply")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, "The recompute after the command failed"), 1, "the failed recompute is logged once")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, "after the Approve of " _ uid), 0, "and no other line is logged after the apply")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(header, "OcuDocket.Flow.Reconcile") >= 1, "a reconcile is still queued")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once")
}

/// The Confirm of the job with the recompute made to fail, and every value the done path holds.
Method ConfirmBody(helper As OcuDocket.Test.Flow.ConfirmTest)
{
    Set confirm = "OcuDocket.Test.Flow.ConfirmTest"
    Set approve = "OcuDocket.Test.Flow.ApproveTest"
    Set uid = $Parameter(confirm, "Uid")
    Do helper.Job()
    Set id = helper.Press($ClassMethod(confirm, "Amount"))
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set header = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set ^OcuDocket.Test("confirm", "recomputeFail") = 1
    Set ^OcuDocket.Test("confirm", "figuresMove") = 1
    Set outcome = helper.Confirm(uid, id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Confirm stays applied and changed is 1")
    Do $$$AssertEquals($ClassMethod(confirm, "Lines"), "absent|absent|open", "the plan was applied")
    Set row = $ClassMethod(approve, "Row", uid)
    Do $$$AssertEquals(row.state, "confirmed", "the candidate is confirmed")
    Set press = $ClassMethod(approve, "Record", id)
    Set entry = $ClassMethod(approve, "Newest")
    Set sentence = "You confirmed ""Remove expired stock""."
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Code, "applied|", "the press record is ended applied, with no code")
    Do $$$AssertEquals(press.Sentence, sentence, "it holds the done path's sentence")
    Do $$$AssertEquals(press.LogEntry, entry.id, "it holds the newest entry")
    Do $$$AssertEquals(press.Moved, "[]", "and no figure moved")
    Set answer = ##class(OcuDocket.Api.Area).PressAnswer(press, "")
    Do $$$AssertEquals(answer.moved.%Size(), 0, "the contract's answer states no figure as moved")
    Do $$$AssertEquals(answer.outcome _ "|" _ answer.sentence, "applied|" _ sentence, "the answer is applied, with the same sentence")
    Do $$$AssertEquals(answer.effect.%ToJSON(), press.StatedEffect, "and its effect is the press's stated lines")
    Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "done|" _ $ClassMethod(confirm, "EffectText"), "the entry is done, with the job's effect text")
    Do $$$AssertTrue(entry.figures.%Size() > 0, "the press stated its lines")
    Do $$$AssertEquals(entry.figures.%ToJSON(), press.StatedEffect, "and the press's stated lines are the entry's figures")
    Do $$$AssertEquals($Get(^OcuDocket.Test("confirm", "moves")), 1, "the KPI figures were read once, before the apply")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, "The recompute after the command failed"), 1, "the failed recompute is logged once")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, "after the Confirm of " _ uid), 0, "and no other line is logged after the apply")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(header, "OcuDocket.Flow.Reconcile") >= 1, "a reconcile is still queued")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once")
}

/// The Approve of the cancel option with a good recompute and the KPI read after it made to fail.
Method ApproveReadBody(helper As OcuDocket.Test.Flow.ApproveTest)
{
    Set approve = "OcuDocket.Test.Flow.ApproveTest"
    Set uid = $Parameter(approve, "Uid")
    Do helper.Decision()
    Set id = helper.Press("cancel", $ClassMethod(approve, "Amount"))
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set ^OcuDocket.Test("approve", "figuresFail") = 1
    Set outcome = helper.Approve(uid, "cancel", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve stays applied and changed is 1")
    Set press = $ClassMethod(approve, "Record", id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Sentence _ "|" _ press.Moved, "applied|You canceled 172 lines.|[]", "the press record is applied, with the done path's sentence and no figure moved")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, "The recompute after the command failed"), 0, "the recompute did not fail")
    Do $$$AssertEquals($Get(^OcuDocket.Test("approve", "figures")), 2, "the KPI figures were read again after the recompute")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, "The KPI figures after the Approve of " _ uid _ " could not be read"), 1, "the failed read after the apply is logged once")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once")
}

/// The Confirm of the job with a good recompute and the KPI read after it made to fail.
Method ConfirmReadBody(helper As OcuDocket.Test.Flow.ConfirmTest)
{
    Set confirm = "OcuDocket.Test.Flow.ConfirmTest"
    Set approve = "OcuDocket.Test.Flow.ApproveTest"
    Set uid = $Parameter(confirm, "Uid")
    Do helper.Job()
    Set id = helper.Press($ClassMethod(confirm, "Amount"))
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set ^OcuDocket.Test("confirm", "figuresFail") = 1
    Set outcome = helper.Confirm(uid, id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Confirm stays applied and changed is 1")
    Set press = $ClassMethod(approve, "Record", id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Sentence _ "|" _ press.Moved, "applied|You confirmed ""Remove expired stock"".|[]", "the press record is applied, with the done path's sentence and no figure moved")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, "The recompute after the command failed"), 0, "the recompute did not fail")
    Do $$$AssertEquals($Get(^OcuDocket.Test("confirm", "figures")), 2, "the KPI figures were read again after the recompute")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, "The KPI figures after the Confirm of " _ uid _ " could not be read"), 1, "the failed read after the apply is logged once")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once")
}

}
