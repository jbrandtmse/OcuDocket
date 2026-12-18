/// Pins the plan and the Confirm of the job chase-overdue-shipments (python/ocudocket/jobs/chase_overdue_shipments.py) on a stack, over
/// the supplied dataset as of the as-of date ListsCase sets (Friday, December 11, 2026), with the steps 0, 1, 2a and 3 on. It extends
/// OcuDocket.Test.Flow.ChaseOverdueShipmentsCase (the parameters, the preparation and the helpers it shares with
/// ChaseOverdueShipmentsListTest) and keeps the other step 3 decisions quiet (StepThreeCase). Every figure is that of expected/ (the
/// kind's file, read through the rules bridge). The tests: (1) the plan of the job, asked of the instance as Flow.Confirm asks it,
/// holds one set of the chased time attribute to "@now" for each shipment of the file's listed.order, in its order, and applied
/// through the executor fixture with no fault every one of those shipments holds the instant given, read back through the data API
/// and through SQL, and no other shipment holds a mark; (2) a Confirm through the test-only command of OcuDocket.Test.Flow.ConfirmTest
/// (its CommandSource, compiled here at step 3: Confirm with the executor's fault seam) whose write at the middle of the plan fails:
/// the outcome is failed, no shipment holds a mark (data API and SQL), the newest log entry is failed with the choice "Confirmed:"
/// and the file's number of shipments, and the candidate is failed with the cause action; (3) the served job, with a large amount
/// of 0.01, has a Confirm, is no list, states no amount, asks nothing first and states the progress line with the file's number of
/// shipments. Each test starts and ends with no record of the kind and no chased mark; the press records, the log entries and the
/// nodes of the state a Confirm leaves are removed by the class's own clean-up, and ^OcuDocket.State is put back as the class found
/// it. STACK ONLY, NEVER A DEVELOPMENT SLOT: it writes the job's record, press records and log entries, and the chased time of
/// shipments.
Class OcuDocket.Test.Flow.ChaseOverdueShipmentsPlanTest Extends OcuDocket.Test.Flow.ChaseOverdueShipmentsCase
{

/// The test-only command: Confirm with the executor's fault seam (the source is ConfirmTest's CommandSource).
Parameter Command = "OcuDocket.Test.Flow.ZzChaseCommand";

/// The person the tests press as.
Parameter Who = "Zz Chase Sam";

/// The instant the plan is applied at when a test applies it itself.
Parameter At = "2026-12-12T10:20:30Z";

/// ChaseOverdueShipmentsCase's preparation, then the command class from ConfirmTest's source at step 3. A node notes that
/// ^OcuDocket.State was copied (the copy may be empty), so that Unprepare puts it back.
Method OnBeforeAllTests() As %Status
{
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit ##super()
    Kill ^||ChasePlanState
    Merge ^||ChasePlanState = ^OcuDocket.State
    Set ^||ChasePlanStateTaken = 1
    Set sc = ##super()
    If $$$ISOK(sc) && ..Ready {
        Set fixture = "OcuDocket.Test.Core.ClassFixture"
        Set sc = $ClassMethod(fixture, "Create", ..#Command, $ClassMethod(fixture, "Source", "OcuDocket.Test.Flow.ConfirmTest", "CommandSource", ..#Command, "", "3"))
    }
    If $$$ISERR(sc) || ('..Ready) {
        Do ..Clean()
        Do ..Restore()
        Do ..Unprepare()
        Set ..Ready = 0
    }
    Quit sc
}

/// The base's own teardown first, then takes away the command class and puts ^OcuDocket.State back.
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
    If $Get(^||ChasePlanStateTaken) {
        Kill ^OcuDocket.State
        Merge ^OcuDocket.State = ^||ChasePlanState
    }
    Kill ^||ChasePlanState, ^||ChasePlanStateTaken
}

/// The test nodes are empty before each test, and the reconciles the test queues are counted from here (OnAfterOneTest settles them).
Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Test
    Set ^||ChasePlanMark = ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
    Quit ##super(testname)
}

/// Waits for the reconciles the test queued (a Confirm queues one), so that the next test starts with an idle change item, then the
/// base's own.
Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(+$Get(^||ChasePlanMark))
    Kill ^||ChasePlanMark
    Quit ##super(testname)
}

/// The base's clean, and the press records, the log entries, the fault seams and the nodes of the state that a Confirm of a test
/// left.
ClassMethod Clean()
{
    Do ##super()
    Kill ^OcuDocket.Test
    Kill ^OcuDocket.State("changesStopped"), ^OcuDocket.State("firstPressAt"), ^OcuDocket.State("latestPressAt"), ^OcuDocket.State("actionApplied")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Who %STARTSWITH ?", "Zz Chase")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.DecisionLog WHERE Who %STARTSWITH ?", "Zz Chase")
    While result.%Next() {
        Do ##class(OcuDocket.Store.DecisionLog).%DeleteId(result.%GetData(1))
    }
}

/// The plan of the job, asked as Flow.Confirm.Recheck asks it: ocudocket_io.recompute:plan over the installed tables, with the kind,
/// the subject all and no option. The answer is {found, amount, plan}.
ClassMethod Plan(Output answer As %DynamicObject) As %Status
{
    Set answer = ""
    Set context = ""
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If $$$ISERR(sc) Quit sc
    Set args = ##class(OcuDocket.Flow.Recompute).Arguments(context)
    Do args.%Push(..#Kind)
    Do args.%Push("all")
    Do args.%Push("", "null")
    Quit ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.recompute:plan", args, .answer)
}

/// The context of the served job: the as-of date and the large amount given.
ClassMethod ContextOf(large As %String) As OcuDocket.Core.Context
{
    Quit ##class(OcuDocket.Test.Flow.ShapeTest).Context(large)
}

/// The effect of the served job as the strip states it in a press: its lines as JSON text, "[]" when it states none.
ClassMethod Stated() As %String
{
    Set stated = "[]"
    If $$$ISOK(##class(OcuDocket.Flow.Lists).Job(..#KindUid, ..ContextOf(""), .item, .effect)) Set stated = effect.%ToJSON()
    Quit stated
}

/// Writes the press record that the strip writes for a Confirm of the job (no amount shown) and returns its id.
Method Press() As %String
{
    Set rests = {"uid": (..#KindUid)}
    Do rests.%Set("amountShown", "", "null")
    Do $$$AssertStatusOK(##class(OcuDocket.Store.Press).Begin(..#Who, "screen", ..#Command, rests.%ToJSON(), ..Stated(), .id), "the press record is written")
    Quit id
}

/// The outcome of the Confirm of the job sent through the gate with the press record's id. The gate's status is asserted.
Method Confirm(id As %String) As OcuDocket.Flow.Outcome
{
    Set ^OcuDocket.Test("confirm", "uid") = ..#KindUid
    Set command = $ClassMethod(..#Command, "%New")
    Set command.CandidateUid = ..#KindUid, command.PressId = id
    Set sc = ##class(OcuDocket.Flow.Gate).Send(command, .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers")
    If '$IsObject($Get(outcome)) {
        Set outcome = ##class(OcuDocket.Flow.Outcome).%New()
        Set outcome.Outcome = "none"
    }
    Quit outcome
}

/// The uids of the listed shipments that do not read the instant given through the data API and through SQL, as one text of the
/// uid and what each reads; empty when every one does.
ClassMethod NotMarkedAs(listed As %List, instant As %String) As %String
{
    Set found = ""
    For place = 1:1:$ListLength(listed) {
        Set uid = $List(listed, place)
        If (..ChasedOf(uid) '= instant) || (..ChasedSql(uid) '= instant) Set found = found _ " " _ uid _ "=" _ ..ChasedOf(uid) _ "/" _ ..ChasedSql(uid)
    }
    Quit found
}

Method TestThePlanSetsTheChasedTimeOnEveryListedShipmentAndTheExecutorMarksThemAndNoOther()
{
    If '..Guard() Quit
    Set figures = ..Figures(..#Kind)
    Set listed = ..Listed()
    Do $$$AssertEquals(..Records() _ "|" _ ..ChasedCount(), "0|0", "the test starts with no record of the kind and no chased mark")
    Do $$$AssertEquals($ListLength(listed), figures.%Get("listed.shipments"), "the file lists as many uids as shipments")
    Set sc = ..Plan(.answer)
    If '$$$AssertStatusOK(sc, "the plan is asked") Quit
    Set plan = answer.plan
    Do $$$AssertEquals(plan.operations.%Size(), figures.%Get("listed.shipments"), "the plan has one operation for each listed shipment")
    Do $$$AssertEquals(plan.%GetTypeOf("logRecord"), "null", "and no log record")
    Set wrong = ""
    For place = 1:1:plan.operations.%Size() {
        Set operation = plan.operations.%Get(place - 1)
        Set text = operation.op _ "|" _ operation.object _ "|" _ operation.uid _ "|" _ operation.values.%ToJSON()
        If text '= ("set|SupplyShipment|" _ $ListGet(listed, place) _ "|{""ocuChasedTime"":""@now""}") Set wrong = wrong _ " " _ place
    }
    Do $$$AssertEquals(wrong, "", "every operation sets ocuChasedTime to @now on the shipment of its place in the file's order, and nothing else")
    Kill ^OcuDocket.Test("executor")
    Set sc = $ClassMethod("OcuDocket.Test.Flow.ExecutorFixture", "Apply", plan, ..#At, .result, .cause)
    Do $$$AssertStatusOK(sc, "the executor applies the plan")
    Do $$$AssertEquals(result, "done", "the result is done")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), figures.%Get("listed.shipments"), "one write call for each shipment")
    Do $$$AssertEquals(..NotMarkedAs(listed, ..#At), "", "every listed shipment holds the instant, read back through the data API and through SQL")
    Do $$$AssertEquals(..ChasedCount(), figures.%Get("listed.shipments"), "no other shipment holds a mark")
}

Method TestAConfirmWhoseWriteAtTheMiddleFailsLeavesNoMarkAndIsLoggedAsFailed()
{
    If '..Guard() Quit
    Set figures = ..Figures(..#Kind)
    Set listed = ..Listed()
    Set count = figures.%Get("listed.shipments")
    Do $$$AssertEquals(..Records() _ "|" _ ..ChasedCount(), "0|0", "the test starts with no record of the kind and no chased mark")
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the record, its issue is raised and the record is listed")
    Set id = ..Press()
    Set entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set middle = (count \ 2) + 1
    Set ^OcuDocket.Test("executor", "fail", middle) = ""
    Set outcome = ..Confirm(id)
    Kill ^OcuDocket.Test("executor", "fail")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code, "failed|", "the Confirm failed with no code")
    Do $$$AssertEquals(..ChasedCount(), 0, "no shipment holds a chased mark (SQL)")
    Do $$$AssertEquals(..NotMarkedAs(listed, ""), "", "every listed shipment reads no mark through the data API and through SQL")
    Do $$$AssertTrue($Get(^OcuDocket.Test("executor", "calls")) > middle, "the executor made its write calls and the put-back calls")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Entries(), entries + 1, "one entry was logged")
    Set entry = ##class(OcuDocket.Test.Flow.ApproveTest).Newest()
    Do $$$AssertEquals(entry.result _ "|" _ entry.title _ "|" _ entry.choice, "failed|Chase overdue shipments|Confirmed: " _ count _ " shipments", "the entry is failed, with the job's title and the choice that names the file's number of shipments")
    Set row = ##class(OcuDocket.Test.Flow.ApproveTest).Row(..#KindUid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the candidate is failed, with the cause action")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangesStopped(), 0, "changes are not stopped")
}

Method TestTheServedJobHasAConfirmStatesNoAmountAndAsksNothingFirstAtASmallLargeAmount()
{
    If '..Guard() Quit
    Set figures = ..Figures(..#Kind)
    Do $$$AssertEquals(..Records() _ "|" _ ..ChasedCount(), "0|0", "the test starts with no record of the kind and no chased mark")
    Do $$$AssertStatusOK(..Raise(), "the recompute writes the record, its issue is raised and the record is listed")
    Set sc = ##class(OcuDocket.Flow.Lists).Job(..#KindUid, ..ContextOf("0.01"), .item, .effect)
    Do $$$AssertStatusOK(sc, "the job is served")
    If '$IsObject($Get(item)) Quit
    Do $$$AssertEquals(item.confirm _ "|" _ item.list _ "|" _ item.%GetTypeOf("amount") _ "|" _ item.asksFirst, "1|0|null|0", "a Confirm, no list, no amount, and nothing asked first at a large amount of 0.01")
    Do $$$AssertEquals(item.progressText, "Marking " _ figures.%Get("listed.shipments") _ " shipments as chased" _ $Char(8230), "the progress line states the file's number of shipments")
    Do $$$AssertEquals(item.%GetTypeOf("agreeLabel"), "string", "an agree label is served, which a job that asks nothing first never shows")
}

}
