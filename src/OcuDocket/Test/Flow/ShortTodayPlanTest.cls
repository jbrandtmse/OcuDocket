/// Pins the plan of the short today decision (kind short-today, python/ocudocket/kinds/short_today.py) and its Approve on a stack, over
/// the real plug-in and the supplied dataset the install loaded, as of the date ListsCase sets (Friday, December 11, 2026), with the
/// steps 0, 1, 2a and 3 on (the declarations run after them, so that the kind's issue KPI exists). It extends
/// OcuDocket.Test.Flow.DecisionPlanCase (the plan, press and approve helpers it shares with StopBuyingPlanTest) with the kind set to
/// short today, writes the decision's record (Raise) and puts everything back, as ShortTodayListTest does. Stop buying and the shipping
/// rule are kept quiet (a withdrawn record of each), so that one recompute raises this decision only. The figures are those of
/// expected/ (the kind's file and the step 3 engine file), read through ShortTodayListTest. The tests: (a) the plan of each option,
/// asked of the instance, holds the pack list of every due line (its groups the option's figures) and one chase operation naming a
/// shipment the data API holds; (b) an Approve of by-revenue through the executor fixture whose commit fault answers an error after the
/// chase was written fails, the shipment reads back with no chased time (GET and SQL), no pack list is kept, the journal is as it was,
/// the candidate is failed with the cause action and the entry is failed with no record; (c) an Approve whose Recheck swaps the plan's
/// record for a malformed pack list (the ship count one off) fails with no record, calls no executor and changes no shipment (DW-570);
/// (d) a full Approve of by-revenue chases the shipment at the entry's instant (GET and SQL), keeps the rendered pack list (131 ship,
/// 8 wait, a line that needs none of the part with an empty price for each unit) in the entry, says the by-revenue sentence and
/// settles the candidate; (e) an Approve of oldest-first, a leave-as-is, asks no amount, goes through the executor, records its pack
/// list (129 ship, 10 wait), chases the same shipment and says its own sentence, not that nothing was changed; (f) the same Approve of
/// a plan with a record and no operation, and (g) of a plan with operations and no record, are applied too (a leave-as-is is left out
/// of the executor only when its plan has neither); (h) an Approve of oldest-first whose decision the plug-in no longer returns fails
/// like any option (DecisionPlanCase.ApproveGone), with no executor call, no chase and no record. The Approve is a
/// test-only subclass of OcuDocket.Flow.Approve (CommandSource) that names the two fixtures, does not wait for a product issue and
/// breaks the record of the plan while the switch ^OcuDocket.Test("break") is set, drops the operations (or the record) of the plan
/// while ^OcuDocket.Test("plan") is "record-only" (or "operations-only"), and asks the plug-in for a subject it does not return while
/// ^OcuDocket.Test("gone") is set. STACK ONLY, NEVER A DEVELOPMENT SLOT: it writes the
/// decision's record, press records and log entries, and chases a shipment of the dataset (put back by the class, each read back). The
/// class ends with ^OcuDocket.State as it found it, an empty one included.
Class OcuDocket.Test.Flow.ShortTodayPlanTest Extends OcuDocket.Test.Flow.DecisionPlanCase
{

Parameter Kind = "short-today";

Parameter KindUid = "short-today__PART001";

/// The steps that are on while a test runs.
Parameter Steps = "0 1 2a 3";

/// Stop buying is kept quiet by each test.
Parameter QuietStopBuying As BOOLEAN = 1;

/// The test-only command: Approve with the fixtures below.
Parameter Command = "OcuDocket.Test.Flow.ZzShortTodayCommand";

/// The real step 2a decision that the same recompute raises, kept quiet.
Parameter OtherKind = "shipping-rule";

Parameter OtherUid = "shipping-rule__all";

/// The step 3 decision that the same recompute raises too, kept quiet (a second QuietFixture record).
Parameter StepThreeKind = "order-short-parts";

Parameter StepThreeUid = "order-short-parts__all";

/// The move suppliers decision that the same recompute raises, kept quiet (a QuietFixture record).
Parameter MoveKind = "move-suppliers";

Parameter MoveUid = "move-suppliers__all";

/// The records of the real decisions that a recompute may write, removed by Clean.
Parameter RealUids = "shipping-rule__all stop-buying__all short-today__PART001 short-today__PART016 order-short-parts__all move-suppliers__all";

/// The owner of the step 3 engine file, which names the part short today and the lines due.
Parameter EngineOwner = "step-3-engine";

/// The person the tests press as.
Parameter Who = "Zz ShortToday Sam";

/// The product's name of the attribute the chase sets.
Parameter Attribute = "ocuChasedTime";

/// Approve with the executor's fault seam, the candidate writer's fault seam, no wait for a product issue (the issue's
/// analysis has ended before the press: DecisionPlanCase.Press ends it, and its issue is closed) and a Recheck that asks the plug-in for a subject it does not return while the switch
/// ^OcuDocket.Test("gone") is set (DecisionPlanCase.GoneOf), breaks the record of the plan while the switch ^OcuDocket.Test("break") is set
/// and drops the operations or the record of the plan while ^OcuDocket.Test("plan") names it.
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
        Set reason = ##super(context, press, ##class(OcuDocket.Test.Flow.DecisionPlanCase).GoneOf(record), .item, .option, .plan, .recordOfPlan)
        If (reason = "") && $Data(^OcuDocket.Test("break")) && $IsObject(recordOfPlan) {
            Set ship = recordOfPlan.packList.groups.ship
            Do ship.%Set("count", ship.count + 1, "number")
        }
        If (reason = "") && ($Get(^OcuDocket.Test("plan")) = "record-only") {
            Do plan.%Set("operations", [])
        }
        If (reason = "") && ($Get(^OcuDocket.Test("plan")) = "operations-only") {
            Do plan.%Remove("logRecord")
            Set recordOfPlan = ""
        }
        Quit reason
    }
    }
}

/// ShippingRuleCase's preparation (the kind's issue KPI is noted first), the declarations with the steps on, then the command class.
/// A flag notes that ^OcuDocket.State was copied (the copy may be empty), so that Unprepare puts it back.
Method OnBeforeAllTests() As %Status
{
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit ##super()
    Kill ^||ShortTodayPlanState, ^||ShortTodayPlanKpi
    Merge ^||ShortTodayPlanState = ^OcuDocket.State
    Set ^||ShortTodayPlanStateTaken = 1
    Set held = ##class(OcuDocket.Product.Kpis).Get(##class(OcuDocket.Ops.ShortTodayKpi).KpiNameOf())
    If $$$ISERR(held) && (##class(OcuDocket.Api.CodedError).CodeOf(held) = "not-found") Set ^||ShortTodayPlanKpi = 1
    Set sc = ##super()
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    If $$$ISOK(sc) && ..Ready {
        Set fixture = "OcuDocket.Test.Core.ClassFixture"
        Set sc = $ClassMethod(fixture, "Create", ..#Command, $ClassMethod(fixture, "Source", $ClassName(), "CommandSource", ..#Command, "", "2a"))
    }
    If $$$ISERR(sc) || ('..Ready) {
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
    If $Get(^||ShortTodayPlanStateTaken) {
        Kill ^OcuDocket.State
        Merge ^OcuDocket.State = ^||ShortTodayPlanState
    }
    Kill ^||ShortTodayPlanState, ^||ShortTodayPlanStateTaken
}

/// Removes the kind's issue KPI only when the product did not hold it before the class ran, then ShippingRuleCase's restore.
ClassMethod Restore()
{
    If $Get(^||ShortTodayPlanKpi) Do ##class(OcuDocket.Product.Kpis).Remove(##class(OcuDocket.Ops.ShortTodayKpi).KpiNameOf())
    Kill ^||ShortTodayPlanKpi
    Do ##super()
}

/// The test nodes are empty and the real shipping rule decision is quiet, before each test; the reconciles the test queues are
/// counted from here (OnAfterOneTest settles them).
Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Test
    Set ^||ShortTodayPlanMark = ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
    Set sc = ##super(testname)
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(..#OtherUid, ..#OtherKind)
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(..#StepThreeUid, ..#StepThreeKind)
    If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(..#MoveUid, ..#MoveKind)
    Quit sc
}

/// Waits for the reconciles the test queued (each applied Approve queues one), so that the next test starts with an idle change
/// item, then ShippingRuleCase's own.
Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(+$Get(^||ShortTodayPlanMark))
    Kill ^||ShortTodayPlanMark
    Quit ##super(testname)
}

/// ShippingRuleCase's clean, the issues of the kind's KPI, the chased time of every shipment that holds one, and the press records,
/// the log entries and the action nodes the Approve of a test left.
ClassMethod Clean()
{
    Do ##super()
    Kill ^OcuDocket.Test
    Kill ^OcuDocket.State("changesStopped"), ^OcuDocket.State("firstPressAt"), ^OcuDocket.State("latestPressAt"), ^OcuDocket.State("actionApplied")
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ClearIssues(##class(OcuDocket.Ops.ShortTodayKpi).KpiNameOf())
    Do ..ClearChased()
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Who %STARTSWITH ?", "Zz ShortToday")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.DecisionLog WHERE Who %STARTSWITH ?", "Zz ShortToday")
    While result.%Next() {
        Do ##class(OcuDocket.Store.DecisionLog).%DeleteId(result.%GetData(1))
    }
}

/// Puts the chased time of every shipment that holds one back to null through the data API.
ClassMethod ClearChased()
{
    Set uids = []
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.SupplyShipment WHERE ocuChasedTime IS NOT NULL")
    While result.%Next() {
        Do uids.%Push(result.%GetData(1))
    }
    Set iterator = uids.%GetIterator()
    While iterator.%GetNext(.index, .uid) {
        Set changes = {}
        Do changes.%Set(..#Attribute, "", "null")
        Do ##class(OcuDocket.Product.DataApi).Update(##class(OcuDocket.Product.DataApi).PathOf("SupplyShipment"), uid, changes)
    }
}

/// The plan of the option, asked of the instance as the Approve asks it (ocudocket_io.recompute:plan), for the part short today.
ClassMethod PlanOf(option As %String, Output answer As %DynamicObject) As %Status
{
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If $$$ISERR(sc) Quit sc
    Set args = ##class(OcuDocket.Flow.Recompute).Arguments(context)
    Do args.%Push(..#Kind)
    Do args.%Push(..Part())
    Do args.%Push(option)
    Quit ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.recompute:plan", args, .answer)
}

/// The part the step 3 engine file says is short today, as its uid.
ClassMethod Part() As %String
{
    Quit ##class(OcuDocket.Test.Flow.ShortTodayListTest).FirstPart()
}

/// The figure of the kind's file for the part short today.
ClassMethod Figure(name As %String) As %String
{
    Quit ##class(OcuDocket.Test.Flow.ShortTodayListTest).Figure(..Part(), name)
}

/// The number of due lines, from the step 3 engine file.
ClassMethod DueLines() As %Integer
{
    Quit ##class(OcuDocket.Test.Flow.ShortTodayListTest).Figures(..#EngineOwner).%Get("short-today.lines")
}

/// The chased time of the shipment as the data API reads it: the text, empty when it holds none (null or not there), or (no row).
ClassMethod ChasedOf(uid As %String) As %String
{
    Set sc = ##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf("SupplyShipment"), uid, .record)
    If $$$ISERR(sc) Quit "(no row)"
    Quit $Select($Case(record.%GetTypeOf(..#Attribute), "null": 1, "unassigned": 1, : 0): "", 1: record.%Get(..#Attribute))
}

/// The number of shipments that hold a chased time, as SQL reads them.
ClassMethod ChasedCount() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM SC_Data.SupplyShipment WHERE ocuChasedTime IS NOT NULL")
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

/// The sentence of an Approve of the option, as the catalog says it for the figures of the files: the choice, the pack list's two
/// counts and the one chased shipment (the figure is 1 on the date the class reads at).
ClassMethod Sentence(optionId As %String) As %String
{
    Set ship = $FNumber(..Figure(optionId _ ".ship"), ",")
    Set choice = $Select(optionId = "by-revenue": "pack first the orders that earn the most per unit of Candy Canes (12 ct)", 1: "pack the oldest orders first")
    Quit "You chose to " _ choice _ ". The pack list is recorded: " _ ship _ " lines ship, " _ ..Figure(optionId _ ".wait") _ " wait. " _ ..Figure("chased.shipments") _ " overdue shipment is marked as chased."
}

Method TestThePlanOfEachOptionHoldsThePackListAndOneChaseOfAShipmentTheDataApiHolds()
{
    If '..Guard() Quit
    Do $$$AssertEquals(..#KindUid, ##class(OcuDocket.Test.Flow.ShortTodayListTest).UidOf(..Part()), "the record's uid is the kind's, with the part short today")
    Do $$$AssertEquals(..Figure("chased.shipments"), 1, "one shipment is overdue on the date the class reads at: on the way at least as long as the longest delivery on record")
    For option = "by-revenue", "oldest-first" {
        Do $$$AssertStatusOK(..PlanOf(option, .answer), option _ ": the instance works the plan")
        If '$$$AssertTrue(answer.found, option _ ": the plug-in returns the decision") Continue
        Set plan = answer.plan
        Set operations = plan.operations
        Do $$$AssertEquals(operations.%Size(), ..Figure("chased.shipments"), option _ ": one operation for each overdue shipment (on the way at least as long as the longest delivery on record)")
        Set operation = operations.%Get(0)
        Do $$$AssertEquals(operation.op _ "|" _ operation.object _ "|" _ operation.values.%ToJSON(), "set|SupplyShipment|{""" _ ..#Attribute _ """:""@now""}", option _ ": a set of the chased time to @now on a shipment and nothing else")
        Do $$$AssertStatusOK(##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf("SupplyShipment"), operation.uid, .shipment), option _ ": the shipment is one the data API holds")
        Do $$$AssertEquals(..ChasedOf(operation.uid), "", option _ ": it holds no chased time yet")
        Set pack = plan.logRecord.packList
        Do $$$AssertEquals(pack.lines.%Size(), ..DueLines(), option _ ": the pack list holds every due line")
        Do $$$AssertEquals(pack.groups.ship.count _ "|" _ pack.groups.ship.revenue, ..Figure(option _ ".ship") _ "|" _ ..Figure(option _ ".ship-value"), option _ ": the ship group is the option's figures")
        Do $$$AssertEquals(pack.groups.wait.count _ "|" _ pack.groups.wait.revenue, ..Figure(option _ ".wait") _ "|" _ ..Figure(option _ ".wait-value"), option _ ": the wait group is the option's figures")
        Do $$$AssertEquals(pack.columns.units.key _ "|" _ pack.columns.revenuePerUnit.key, "short-today." _ $ZConvert(..Part(), "L") _ ".needed|short-today." _ $ZConvert(..Part(), "L") _ ".per-unit", option _ ": the headings are the part's own keys")
    }
}

Method TestAForcedFailureAfterTheChaseIsWrittenPutsTheShipmentBackAndLogsAFailedEntryWithNoPackList()
{
    If '..Guard() Quit
    Set id = ..Press("by-revenue", .amount)
    Do $$$AssertStatusOK(..PlanOf("by-revenue", .answer), "the instance works the plan")
    Set uid = answer.plan.operations.%Get(0).uid
    Set journal = ..JournalRows(), entries = ..Entries()
    Set ^OcuDocket.Test("executor", "commit", 1) = 1
    Set outcome = ..Approve("by-revenue", id)
    Kill ^OcuDocket.Test("executor", "commit")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "failed|1", "the Approve failed and changed 1")
    Do $$$AssertTrue(+$Get(^OcuDocket.Test("executor", "calls")) >= 2, "the executor made the chase call and the put-back call")
    Do $$$AssertEquals(..ChasedOf(uid), "", "the shipment reads back with no chased time through the data API")
    Do $$$AssertEquals(##class(OcuDocket.Test.Ops.ChasedTimeAttributeTest).SqlChased(uid), "", "and through SQL")
    Do $$$AssertEquals(..ChasedCount(), 0, "no shipment holds a chased time")
    Do $$$AssertEquals(..JournalRows(), journal, "the journal is as it was")
    Set row = ..Row(..#KindUid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the candidate is failed, with the cause action")
    Do $$$AssertEquals(..Entries(), entries + 1, "one entry was written")
    Set entry = ..Newest()
    If '$$$AssertTrue($IsObject(entry), "the log holds an entry") Quit
    Do $$$AssertEquals(entry.result _ "|" _ entry.decision, "failed|" _ ..#KindUid, "it is a failed entry of the decision")
    Do $$$AssertEquals(entry.%IsDefined("record"), 0, "and it keeps no pack list")
    Do $$$AssertEquals(..Record(id).Outcome, "failed", "the press is failed")
}

Method TestARecordWhosePackListIsMalformedFailsTheEntryBeforeAnythingIsApplied()
{
    If '..Guard() Quit
    Set id = ..Press("by-revenue", .amount)
    Do $$$AssertStatusOK(..PlanOf("by-revenue", .answer), "the instance works the plan")
    Set uid = answer.plan.operations.%Get(0).uid
    Set entries = ..Entries()
    Set ^OcuDocket.Test("break") = 1
    Set outcome = ..Approve("by-revenue", id)
    Kill ^OcuDocket.Test("break")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "failed|1", "the Approve failed and changed 1")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), "", "the executor was not called")
    Do $$$AssertEquals(..ChasedOf(uid), "", "the shipment's chased time is unchanged (data API)")
    Do $$$AssertEquals(##class(OcuDocket.Test.Ops.ChasedTimeAttributeTest).SqlChased(uid), "", "and through SQL")
    Set row = ..Row(..#KindUid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the candidate is failed, with the cause action")
    Do $$$AssertEquals(..Entries(), entries + 1, "one entry was written")
    Set entry = ..Newest()
    If '$$$AssertTrue($IsObject(entry), "the log holds an entry") Quit
    Do $$$AssertEquals(entry.result, "failed", "it is a failed entry")
    Do $$$AssertEquals(entry.%IsDefined("record"), 0, "with no record")
}

Method TestAnApproveOfByRevenueChasesTheShipmentAtTheEntrysInstantAndKeepsTheRenderedPackList()
{
    If '..Guard() Quit
    Set id = ..Press("by-revenue", .amount)
    Do $$$AssertEquals(amount, "", "by-revenue has no amount")
    Do $$$AssertStatusOK(..PlanOf("by-revenue", .answer), "the instance works the plan")
    Set uid = answer.plan.operations.%Get(0).uid
    Set journal = ..JournalRows()
    Set outcome = ..Approve("by-revenue", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Do $$$AssertEquals(..Calls(), "set " _ uid, "the executor made the one chase call")
    Set entry = ..Newest()
    If '$$$AssertTrue($IsObject(entry), "the log holds an entry") Quit
    Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "done|" _ ..Sentence("by-revenue"), "a done entry whose effect is the by-revenue sentence")
    Do $$$AssertEquals(..ChasedOf(uid), entry.at, "the shipment reads the entry's instant through the data API")
    Do $$$AssertEquals(##class(OcuDocket.Test.Ops.ChasedTimeAttributeTest).SqlChased(uid), entry.at, "and through SQL")
    Do $$$AssertEquals(..ChasedCount(), 1, "no other shipment is chased")
    Do $$$AssertEquals(..JournalRows(), journal, "the journal is as it was")
    If '$$$AssertTrue($IsObject(entry.record), "the entry keeps its record") Quit
    Set pack = entry.record.packList
    Do $$$AssertEquals(pack.groups.ship.count.value _ "|" _ pack.groups.wait.count.value, ..Figure("by-revenue.ship") _ "|" _ ..Figure("by-revenue.wait"), "the rendered pack list holds the option's counts")
    Do $$$AssertEquals(pack.groups.ship.revenue.value _ "|" _ pack.groups.wait.revenue.value, ..Figure("by-revenue.ship-value") _ "|" _ ..Figure("by-revenue.wait-value"), "and its revenue")
    Do $$$AssertEquals(pack.lines.%Size(), ..DueLines(), "and every due line")
    Set none = "", priced = ""
    Set iterator = pack.lines.%GetIterator()
    While iterator.%GetNext(.index, .line) {
        If (line.units.value = 0) && (none = "") Set none = line
        If (line.units.value > 0) && (priced = "") Set priced = line
    }
    If $$$AssertTrue($IsObject(none), "a line needs none of the part") {
        Do $$$AssertEquals(none.revenuePerUnit.%ToJSON(), "{""text"":"""",""value"":""0.00""}", "its price for each unit is an empty text with the value 0.00")
    }
    If $$$AssertTrue($IsObject(priced), "a line needs the part") {
        Do $$$AssertEquals($Extract(priced.revenuePerUnit.text, 1), "$", "its price for each unit is shown as money")
    }
    Set candy = $ZConvert(..Part(), "L")
    Do $$$AssertEquals(pack.columns.units _ "|" _ pack.columns.revenuePerUnit, ##class(OcuDocket.Text.Renderer).Render("short-today." _ candy _ ".needed") _ "|" _ ##class(OcuDocket.Text.Renderer).Render("short-today." _ candy _ ".per-unit"), "the part headings are the part's own words")
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the candidate is settled")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Sentence, "applied|" _ ..Sentence("by-revenue"), "the press says the by-revenue sentence")
}

Method TestAnApproveOfOldestFirstALeaveAsIsGoesThroughTheExecutorAndRecordsItsPackList()
{
    If '..Guard() Quit
    Set id = ..Press("oldest-first", .amount)
    Do $$$AssertEquals(amount, "", "oldest first has no amount")
    Do $$$AssertStatusOK(..PlanOf("oldest-first", .answer), "the instance works the plan")
    Set uid = answer.plan.operations.%Get(0).uid
    Set outcome = ..Approve("oldest-first", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Do $$$AssertEquals(..Calls(), "set " _ uid, "the executor was called: the leave-as-is has a plan")
    Set entry = ..Newest()
    If '$$$AssertTrue($IsObject(entry), "the log holds an entry") Quit
    Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "done|" _ ..Sentence("oldest-first"), "a done entry whose effect is the oldest-first sentence")
    Do $$$AssertNotEquals(entry.effect, ##class(OcuDocket.Text.Renderer).Render("log.effect.nothing-changed"), "and not that nothing was changed")
    Do $$$AssertEquals(..ChasedOf(uid), entry.at, "the same shipment reads the entry's instant through the data API")
    Do $$$AssertEquals(##class(OcuDocket.Test.Ops.ChasedTimeAttributeTest).SqlChased(uid), entry.at, "and through SQL")
    If '$$$AssertTrue($IsObject(entry.record), "the entry keeps its record") Quit
    Set pack = entry.record.packList
    Do $$$AssertEquals(pack.groups.ship.count.value _ "|" _ pack.groups.wait.count.value, ..Figure("oldest-first.ship") _ "|" _ ..Figure("oldest-first.wait"), "the pack list holds the option's counts")
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the candidate is settled")
    Do $$$AssertEquals(..Record(id).Sentence, ..Sentence("oldest-first"), "the press says the oldest-first sentence")
}

Method TestAnApproveOfOldestFirstWhoseSetOfChasesIsEmptyStillRecordsItsPackList()
{
    If '..Guard() Quit
    Set id = ..Press("oldest-first", .amount)
    Set ^OcuDocket.Test("plan") = "record-only"
    Set outcome = ..Approve("oldest-first", id)
    Kill ^OcuDocket.Test("plan")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Set entry = ..Newest()
    If '$$$AssertTrue($IsObject(entry), "the log holds an entry") Quit
    Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "done|" _ ..Sentence("oldest-first"), "a done entry whose effect is the oldest-first sentence, not that nothing was changed")
    Do $$$AssertEquals(..ChasedCount(), 0, "no shipment is chased")
    If '$$$AssertTrue($IsObject(entry.record), "the entry keeps its record") Quit
    Do $$$AssertEquals(entry.record.packList.groups.ship.count.value, ..Figure("oldest-first.ship"), "the pack list is recorded")
    Do $$$AssertEquals(..Row(..#KindUid).state, "settled", "the candidate is settled")
}

Method TestAnApproveOfOldestFirstWithNoRecordStillChasesTheShipment()
{
    If '..Guard() Quit
    Set id = ..Press("oldest-first", .amount)
    Do $$$AssertStatusOK(..PlanOf("oldest-first", .answer), "the instance works the plan")
    Set uid = answer.plan.operations.%Get(0).uid
    Set ^OcuDocket.Test("plan") = "operations-only"
    Set outcome = ..Approve("oldest-first", id)
    Kill ^OcuDocket.Test("plan")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Do $$$AssertEquals(..Calls(), "set " _ uid, "the executor was called")
    Set entry = ..Newest()
    If '$$$AssertTrue($IsObject(entry), "the log holds an entry") Quit
    Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "done|" _ ..Sentence("oldest-first"), "a done entry whose effect is the oldest-first sentence")
    Do $$$AssertEquals(..ChasedOf(uid), entry.at, "the shipment reads the entry's instant")
    Do $$$AssertEquals(##class(OcuDocket.Test.Ops.ChasedTimeAttributeTest).SqlChased(uid), entry.at, "and through SQL")
    Do $$$AssertEquals(entry.%IsDefined("record"), 0, "the entry keeps no record")
}

Method TestAnApproveOfOldestFirstWhoseDecisionThePlugInNoLongerReturnsFailsWithNoChase()
{
    If '..Guard() Quit
    Do ..ApproveGone("oldest-first")
    Do $$$AssertEquals(..ChasedCount(), 0, "no shipment is chased")
}

}
