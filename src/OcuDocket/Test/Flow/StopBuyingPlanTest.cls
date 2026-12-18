/// Pins the plan of the stop buying decision (kind stop-buying, python/ocudocket/kinds/stop_buying.py) and its Approve on a stack,
/// over the real plug-in and the supplied dataset the install loaded, as of the date ListsCase sets (Friday, December 11, 2026). It
/// extends OcuDocket.Test.Flow.DecisionPlanCase (the plan, press and approve helpers it shares with ShippingRulePlanTest, over
/// OcuDocket.Test.Api.ShippingRuleCase) with the kind set to stop buying, which prepares the instance (steps, minimum days,
/// the kind recorded as a feature, the issue KPI), writes the decision's record (Raise) and puts everything back, as
/// StopBuyingListTest does. The plan is asked of the instance (ocudocket_io.recompute:plan), and the number of lines it stops is
/// stop-buying.stoppable.lines of expected/ (Lines). The tests: (1) cancel and defer each give one set row on PurchaseOrderLine for
/// each of those lines, each naming a line the data API holds, with the values of the story and in the order of the rows the
/// decision serves; (2) for cancel and for defer, a fault at the middle row and at the last row of the plan applied through the
/// executor (OcuDocket.Test.Flow.ExecutorFixture) fails the run and every line of the plan reads back through the data API as it
/// did before, the journal as it was and changes not stopped; (2b) a defer plan applied in full through the same fixture, to lines that record no requested date of their own, leaves no decision for the instance to plan, and the two line dates are then cleared; (3) an Approve of keep through the gate is applied, calls no executor,
/// changes no line, settles the record and writes one log entry; (4) an Approve of keep whose settle write is refused (the Writer
/// of the command is OcuDocket.Test.Flow.WriterFixture) is still applied, writes its entry, leaves the record open and puts the
/// error in the event log; (5) an Approve of keep whose decision the plug-in no longer returns fails like any option, changes no line and writes one failed entry (DecisionPlanCase.ApproveGone). The Approve is a test-only subclass of OcuDocket.Flow.Approve (CommandSource) that names the two fixtures
/// and does not wait for a product issue and asks the plug-in for a subject it does not return while the switch ^OcuDocket.Test("gone") is set. The real shipping rule decision, which the same recompute raises, is kept quiet (a
/// withdrawn record of it, written before each test), so that no analysis of it is left running when the class ends. STACK ONLY,
/// NEVER A DEVELOPMENT SLOT: it writes the decision's record, press records and log entries, and applies plans to the lines of the
/// dataset (each put back by the test). The class ends with ^OcuDocket.State as it found it, an empty one included.
Class OcuDocket.Test.Flow.StopBuyingPlanTest Extends OcuDocket.Test.Flow.DecisionPlanCase
{

Parameter Kind = "stop-buying";

Parameter KindUid = "stop-buying__all";

/// The test-only command: Approve with the fixtures below.
Parameter Command = "OcuDocket.Test.Flow.ZzStopBuyingCommand";

/// The real step 2a decision that the same recompute raises, kept quiet.
Parameter OtherKind = "shipping-rule";

Parameter OtherUid = "shipping-rule__all";

/// The instant the plans are applied at.
Parameter At = "2026-12-11T10:20:30Z";

/// The person the tests press as.
Parameter Who = "Zz StopBuying Sam";

/// The instant the plan moves a deferred line to: midnight UTC of the first day after the horizon, the form the data API accepts.
Parameter DeferredTo = "2027-02-01T00:00:00Z";

/// Approve with the executor's fault seam, the candidate writer's fault seam and no wait for a product issue (the issue's
/// analysis has ended before the press: DecisionPlanCase.Press ends it, and its issue is closed), and a Recheck that asks the plug-in
/// for a subject it does not return while the switch ^OcuDocket.Test("gone") is set (DecisionPlanCase.GoneOf).
XData CommandSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Approve
    {
    Parameter Step = "@STEP@";
    Parameter Executor = "OcuDocket.Test.Flow.ExecutorFixture";
    Parameter Writer = "OcuDocket.Test.Flow.WriterFixture";
    Method AwaitAction(issueUid As %String)
    {
    }
    Method Recheck(context As OcuDocket.Core.Context, press As OcuDocket.Store.Press, record As %DynamicObject, Output item As %DynamicObject, Output option As %DynamicObject, Output plan As %DynamicObject, Output recordOfPlan As %DynamicObject) As %String
    {
        Quit ##super(context, press, ##class(OcuDocket.Test.Flow.DecisionPlanCase).GoneOf(record), .item, .option, .plan, .recordOfPlan)
    }
    }
}

/// ShippingRuleCase's preparation, then the command class. A flag notes that ^OcuDocket.State was copied (the copy may be empty),
/// so that Unprepare puts it back.
Method OnBeforeAllTests() As %Status
{
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit ##super()
    Kill ^||StopBuyingPlanState
    Merge ^||StopBuyingPlanState = ^OcuDocket.State
    Set ^||StopBuyingPlanStateTaken = 1
    Set sc = ##super()
    If $$$ISERR(sc) || ('..Ready) {
        Do ..Unprepare()
        Quit sc
    }
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set sc = $ClassMethod(fixture, "Create", ..#Command, $ClassMethod(fixture, "Source", $ClassName(), "CommandSource", ..#Command, "", "2a"))
    If $$$ISERR(sc) {
        Do ..Clean()
        Do ..Restore()
        Do ..Unprepare()
        Set ..Ready = 0
    }
    Quit sc
}

/// ShippingRuleCase's own teardown first, then takes away what the class made and puts ^OcuDocket.State back as the class found it.
Method OnAfterAllTests() As %Status
{
    Set sc = ##super()
    Do ..Unprepare()
    Quit sc
}

/// Removes the command class and puts ^OcuDocket.State back as OnBeforeAllTests found it, also when it held no node.
ClassMethod Unprepare()
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Command)
    If $Get(^||StopBuyingPlanStateTaken) {
        Kill ^OcuDocket.State
        Merge ^OcuDocket.State = ^||StopBuyingPlanState
    }
    Kill ^||StopBuyingPlanState, ^||StopBuyingPlanStateTaken
}

/// The test nodes are empty and the real shipping rule decision is quiet, before each test.
Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Test
    Set sc = ##super(testname)
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(..#OtherUid, ..#OtherKind)
    Quit sc
}

/// ShippingRuleCase's clean, and the press records, the log entries and the action nodes the Approve of a test left.
ClassMethod Clean()
{
    Do ##super()
    Kill ^OcuDocket.Test
    Kill ^OcuDocket.State("changesStopped"), ^OcuDocket.State("firstPressAt"), ^OcuDocket.State("latestPressAt"), ^OcuDocket.State("actionApplied")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Who %STARTSWITH ?", "Zz StopBuying")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.DecisionLog WHERE Who %STARTSWITH ?", "Zz StopBuying")
    While result.%Next() {
        Do ##class(OcuDocket.Store.DecisionLog).%DeleteId(result.%GetData(1))
    }
}

/// The record of each line the plan sets, as the data API holds it now (ExecutorTest's Canon), in canons by place; the number of
/// lines the data API does not hold is missing.
ClassMethod Canons(plan As %DynamicObject, Output canons, Output missing As %Integer)
{
    Kill canons
    Set missing = 0
    Set iterator = plan.operations.%GetIterator()
    While iterator.%GetNext(.place, .row) {
        Set canons(place) = ##class(OcuDocket.Test.Flow.ExecutorTest).Canon(row.object, row.uid)
        If canons(place) = "absent" Set missing = missing + 1
    }
}

/// The number of lines of the plan whose record now differs from the canons read before.
ClassMethod Differing(plan As %DynamicObject, ByRef before) As %Integer
{
    Kill after
    Do ..Canons(plan, .after)
    Set differing = 0, place = ""
    For {
        Set place = $Order(before(place))
        If place = "" Quit
        If before(place) '= $Get(after(place)) Set differing = differing + 1
    }
    Quit differing
}

/// The lines the plan stops on the date the class reads at: stop-buying.stoppable.lines of expected/, read as StopBuyingListTest
/// reads its figures.
ClassMethod Lines() As %Integer
{
    Quit +##class(OcuDocket.Test.Flow.StopBuyingListTest).Figures(..#Kind).%Get("stop-buying.stoppable.lines")
}

/// The number of lines of the plan that record a requested ship date or a requested delivery date of their own.
ClassMethod Dated(plan As %DynamicObject) As %Integer
{
    Set dated = 0
    Set iterator = plan.operations.%GetIterator()
    While iterator.%GetNext(.place, .row) {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.PurchaseOrderLine WHERE uid = ? AND (requestedShipDate IS NOT NULL OR requestedDeliveryDate IS NOT NULL)", row.uid)
        Do result.%Next()
        Set dated = dated + result.%GetData(1)
    }
    Quit dated
}

/// The number of lines of the dataset whose status is Cancelled.
ClassMethod Cancelled() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.PurchaseOrderLine WHERE status = ?", "Cancelled")
    Do result.%Next()
    Quit result.%GetData(1)
}

/// The number of rows the change journal holds.
ClassMethod JournalRows() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM OcuDocket_Store.Journal")
    Do result.%Next()
    Quit result.%GetData(1)
}

/// The first ten characters of the order's requested ship date and the quantity of the line, joined by a bar.
ClassMethod LineFacts(uid As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT o.requestedShipDate, l.quantity FROM SC_Data.PurchaseOrderLine AS l JOIN SC_Data.PurchaseOrder AS o ON l.purchaseOrderId = o.uid WHERE l.uid = ?", uid)
    If 'result.%Next() Quit "absent"
    Quit $Extract(result.%GetData(1), 1, 10) _ "|" _ +result.%GetData(2)
}

Method TestCancelAndDeferEachSetTheStoppableLinesInTheOrderOfTheServedRows()
{
    If '..Guard() Quit
    Set lines = ..Lines()
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the decision's record, and it is listed")
    Set answer = ..Get("/v1/decisions/" _ ..#KindUid _ "/rows", .status)
    Do $$$AssertEquals(status, "200", "the rows are served")
    Set served = answer.data.rows
    Do $$$AssertEquals(served.%Size(), lines + 1, "the total row and one row for each line that can still be stopped")
    For option = "cancel", "defer" {
        Do $$$AssertStatusOK(..PlanOf(option, .plan), option _ ": the instance works the plan")
        Do $$$AssertTrue(plan.found, option _ ": the plug-in returns the decision")
        Set operations = plan.plan.operations
        Do $$$AssertEquals(operations.%Size(), lines, option _ ": one row for each stoppable line")
        Do $$$AssertEquals(plan.plan.%GetTypeOf("logRecord"), "null", option _ ": no log record")
        Set wrong = 0, kinds = 0, valued = 0, ordered = 0, missing = 0
        Set iterator = operations.%GetIterator()
        While iterator.%GetNext(.place, .row) {
            If (row.op '= "set") || (row.object '= "PurchaseOrderLine") Set wrong = wrong + 1
            Set values = row.values.%ToJSON()
            If values = $Select(option = "cancel": "{""status"":""Cancelled""}", 1: "{""requestedShipDate"":""" _ ..#DeferredTo _ """,""requestedDeliveryDate"":""" _ ..#DeferredTo _ """}") Set valued = valued + 1
            Set facts = ..LineFacts(row.uid)
            If facts = "absent" Set missing = missing + 1
            Set cells = served.%Get(place + 1).cells
            If facts '= (cells.%Get(2).value _ "|" _ +cells.%Get(4).value) Set ordered = ordered + 1
        }
        Do $$$AssertEquals(wrong, 0, option _ ": every row is a set on PurchaseOrderLine")
        Do $$$AssertEquals(valued, lines, option _ ": every row has the values of the story")
        Do $$$AssertEquals(missing, 0, option _ ": every row names a line the dataset holds")
        Do $$$AssertEquals(ordered, 0, option _ ": the rows are in the order of the served rows (requested ship date and units)")
        Do ..Canons(plan.plan, .canons, .absent)
        Do $$$AssertEquals(absent, 0, option _ ": every line reads through the data API")
    }
    Do $$$AssertStatusOK(..PlanOf("keep", .keep), "the instance works the plan of keep")
    Do $$$AssertEquals(keep.plan.operations.%Size() _ "|" _ keep.plan.%GetTypeOf("logRecord"), "0|null", "keep has no row and no log record")
}

Method TestAFaultPartwayInACancelOrDeferPlanPutsEveryLineBack()
{
    If '..Guard() Quit
    Set journal = ..JournalRows(), cancelled = ..Cancelled(), lines = ..Lines()
    For option = "cancel", "defer" {
        Do $$$AssertStatusOK(..PlanOf(option, .plan), option _ ": the instance works the plan")
        Do ..Canons(plan.plan, .before, .absent)
        Do $$$AssertEquals(absent, 0, option _ ": every line reads before")
        For row = lines \ 2, lines {
            Kill ^OcuDocket.Test("executor")
            Set ^OcuDocket.Test("executor", "fail", row) = 1
            Set sc = ##class(OcuDocket.Test.Flow.ExecutorFixture).Apply(plan.plan, ..#At, .result, .cause)
            Do $$$AssertStatusNotOK(sc, option _ " row " _ row _ ": the status is an error")
            Do $$$AssertEquals(result, "failed", option _ " row " _ row _ ": the result is failed")
            Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), 2 * row - 1, option _ " row " _ row _ ": the calls are the " _ row _ " rows applied, the last made to fail, and the " _ (row - 1) _ " put back")
            Do $$$AssertEquals(..Differing(plan.plan, .before), 0, option _ " row " _ row _ ": every one of the " _ lines _ " lines reads as before")
            Do $$$AssertEquals(..Cancelled(), cancelled, option _ " row " _ row _ ": no line reads Cancelled that did not before")
            Do $$$AssertEquals(..JournalRows(), journal, option _ " row " _ row _ ": the journal is as it was")
            Do $$$AssertNotTrue(##class(OcuDocket.Store.State).ChangesStopped(), option _ " row " _ row _ ": changes are not stopped")
        }
    }
    Kill ^OcuDocket.Test("executor")
}

/// A plan that puts the two line dates of each line of the defer plan back to none (an empty value clears a line date).
ClassMethod ClearDates(plan As %DynamicObject) As %DynamicObject
{
    Set undo = {"operations": []}
    Set iterator = plan.operations.%GetIterator()
    While iterator.%GetNext(.place, .row) {
        Do undo.operations.%Push({"op": "set", "object": (row.object), "uid": (row.uid), "values": {"requestedShipDate": "", "requestedDeliveryDate": ""}})
    }
    Quit undo
}

Method TestADeferAppliedInFullLeavesNoStoppableLineAsTheInstanceReadsItAndIsPutBack()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..PlanOf("defer", .plan), "the instance works the plan of defer")
    Do ..Canons(plan.plan, .before, .absent)
    Do $$$AssertEquals(absent, 0, "every line reads before")
    Set dated = ..Dated(plan.plan)
    Do $$$AssertEquals(dated, 0, "no line of the plan records a requested date of its own, so clearing both dates puts each back")
    If dated Quit
    Set sc = ##class(OcuDocket.Test.Flow.ExecutorFixture).Apply(plan.plan, ..#At, .result, .cause)
    Set read = ..PlanOf("defer", .later)
    Set undone = ##class(OcuDocket.Test.Flow.ExecutorFixture).Apply(..ClearDates(plan.plan), ..#At, .undoResult, .undoCause)
    Do $$$AssertStatusOK(sc, "the defer plan is applied")
    Do $$$AssertStatusOK(undone, "the dates are put back to none")
    Do $$$AssertStatusOK(read, "the instance works the plan again with the lines deferred")
    Do $$$AssertNotTrue(later.found, "the instance's reader sees every deferred line out of the window: the decision no longer holds")
    Do $$$AssertEquals(..Differing(plan.plan, .before), 0, "every line reads as before once its dates are cleared")
    Do $$$AssertStatusOK(..PlanOf("defer", .again), "the instance works the plan after the put-back")
    Do $$$AssertEquals(again.plan.operations.%Size(), ..Lines(), "all the lines can be stopped again")
    Kill ^OcuDocket.Test("executor")
}

Method TestAnApproveOfKeepIsAppliedChangesNoLineSettlesTheRecordAndWritesOneEntry()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..PlanOf("cancel", .plan), "the instance works the plan of cancel, to name the lines")
    Do $$$AssertEquals(plan.plan.operations.%Size(), ..Lines(), "the plan names every line that can be stopped")
    Do ..Canons(plan.plan, .before, .absent)
    Do $$$AssertEquals(absent, 0, "every line reads before")
    Set cancelled = ..Cancelled(), entries = ..Entries()
    Set id = ..Press("keep", .amount)
    Do $$$AssertEquals(amount, "", "keeping has no amount")
    Set outcome = ..Approve("keep", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), "", "a leave-as-is Approve calls no executor")
    Do $$$AssertEquals(..Differing(plan.plan, .before), 0, "no line changed")
    Do $$$AssertEquals(..Cancelled(), cancelled, "and no line reads Cancelled that did not")
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the decision is settled")
    Do $$$AssertEquals(..Entries(), entries + 1, "one log entry was written")
    Do $$$AssertTrue(##class(OcuDocket.Store.DecisionLog).Settled(..#KindUid, .copy), "and it holds the decision's copy")
    Do $$$AssertEquals(copy.chosenOption, "keep", "the copy holds the choice")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Sentence, "applied|" _ ##class(OcuDocket.Text.Renderer).Render("stop-buying.option.keep.name"), "the press is applied and its sentence is the option's name (keep has no result sentence)")
    Do $$$AssertStatusOK(..Recompute(), "a later recompute")
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the decision stays settled")
}

Method TestAnApproveOfKeepWhoseSettleWriteFailsIsAppliedAndTheErrorIsInTheEventLog()
{
    If '..Guard() Quit
    Set entries = ..Entries()
    Set id = ..Press("keep", .amount)
    Set logMark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set ^OcuDocket.Test("writer", "fail") = 1
    Set outcome = ..Approve("keep", id)
    Kill ^OcuDocket.Test("writer")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "applied||1", "the Approve is applied, with no code and changed 1")
    Do $$$AssertEquals(..Entries(), entries + 1, "the log entry was written")
    Do $$$AssertEquals(..Row(..#KindUid).state, "open", "the record is still open")
    Do $$$AssertEquals(..Record(id).Outcome, "applied", "the press is applied")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(logMark, "The decision " _ ..#KindUid _ " was applied and could not be settled"), 1, "the error is in the event log once")
}

Method TestAnApproveOfKeepWhoseDecisionThePlugInNoLongerReturnsFailsAndChangesNoLine()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..PlanOf("cancel", .plan), "the instance works the plan of cancel, to name the lines")
    Do ..Canons(plan.plan, .before, .absent)
    Do $$$AssertEquals(absent, 0, "every line reads before")
    Set cancelled = ..Cancelled()
    Do ..ApproveGone("keep")
    Do $$$AssertEquals(..Differing(plan.plan, .before), 0, "no line changed")
    Do $$$AssertEquals(..Cancelled(), cancelled, "and no line reads Cancelled that did not")
}

}
