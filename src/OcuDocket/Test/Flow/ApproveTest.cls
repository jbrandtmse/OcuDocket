/// Pins the Approve command (OcuDocket.Flow.Approve, AD-9, AD-10, AD-11) through the gate and the change item on an installed
/// instance of a stack, with the test decision zz-test-decision (OcuDocket.Test.Product.CandidateKpiFixture), its plug-in planted in
/// the instance's Python package and the change item restarted so that its job loads the package with it (as RecomputeTest does).
/// The command is a subclass of Approve whose Executor parameter is the fault seam OcuDocket.Test.Flow.ExecutorFixture and whose
/// KPI read and recompute can be made to fail. Each test writes the open, listed decision and the press record that the decisions
/// area would have written, sends the command, and asserts the rows of the data API, the log entries, the candidate's state, the
/// press record and the state version: applied (the plan applied, the entry with its copy, the candidate settled before the one
/// recompute, the sentence, the figures that moved, the version), a leave-as-is (no executor call, no amount checked, the entry's
/// effect "Nothing was changed."), a re-check that fails, a record that is not open, a failure partway (DW-344: the failed entry
/// is kept, every row is as it was, the candidate failed with the cause action), a put-back that fails (changes stopped), an entry
/// the writer would refuse (DW-347: no data call), no pending press, a pending press that a refusal ended (never matched), changes
/// stopped, and a recompute or KPI read that fails after the apply (the outcome stays applied). The failure branches after the
/// apply have a test each: a Log that fails (applied, no entry on the record), a Fill that fails (applied, no sentence), an
/// executor that finds changes stopped (refused changes-stopped, nothing written), an issue that still reads workflow when
/// ActionWithin has passed and a status read that throws (each one warning, applied) and a coded reason (failed, no code). The press
/// record is the one the Approve names (PressId, as the analysis process sets it): an Approve naming none is refused not-open and
/// leaves every outcome-less record as it is (DW-412). The failed settle write is Story 12.2's. The timings use Core.Clock.Ticks
/// beside the whole-second start that Press.Await takes. STACK ONLY, NEVER A DEVELOPMENT
/// SLOT: it switches steps 1 and 2a on, writes test records and rows of the data API, plants a plug-in and restarts the change
/// item. It runs only where an install has ended and stops at once on any other instance, before any change. The install's record
/// ^OcuDocket.Config and ^OcuDocket.State are put back and the fixture's classes are removed when the class ends. Before its first
/// test the class waits for the weather item's first feed and the reconcile it queues (AwaitWeather), because that feed moves the
/// state version in the first minute after a stack up or a reload, and so would fail a test that compares the version. The tests that
/// give the decision an issue by SQL (SqlIssueEnded) end the analysis of any other issue of the KPI first: the product's minute
/// task may raise and analyze an issue of its own between the head cube's build and the added issue, and the reconcile after an
/// Approve would close it under its running analysis (DW-631); a test forces that order and asserts that no analysis of that issue
/// is left uncompleted.
Class OcuDocket.Test.Flow.ApproveTest Extends %UnitTest.TestCase
{

Parameter Fixture = "OcuDocket.Test.Product.CandidateKpiFixture";

/// The command of the tests: Approve with the executor's fault seam.
Parameter Command = "OcuDocket.Test.Flow.ZzApproveCommand";

/// The reconcile that holds the change item for Budget plus the product call's timeout (the longest a reconcile runs before its
/// budget is spent, with one product call already started), and records the seconds it started and ended at.
Parameter SlowCommand = "OcuDocket.Test.Flow.ZzApproveSlowReconcile";

/// The uid of the issue that the waiting tests give the decision.
Parameter IssueUid = "zz-approve-wait-issue";

/// The uid of the decision the tests approve: the plug-in returns the subject all, so the recompute that follows an Approve writes
/// no other candidate.
Parameter Uid = "zz-test-decision__all";

/// The instant the tests list a record at.
Parameter ListedAt = "2026-12-11T10:00:00Z";

/// Approve with the executor's fault seam, a KPI read that fails on its second call, KPI reads whose figure zz-k1 moves from the
/// first read to the second, a recompute that fails (inside the real RecomputeAfter, so its reconcile still follows), a read of
/// the record that fails with internal (readFail) or with the coded not-open (readCoded), a Log whose entry the writer refuses
/// (logFail: its who holds a clock time), a Fill whose sentence the store refuses (fillFail: over 1024 characters), an executor
/// that finds changes stopped (executorStops) and a status read that throws (statusThrows), each when its node in
/// ^OcuDocket.Test("approve") says so; it records what was true when the recompute ran.
XData CommandSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Approve
    {
    Parameter Step = "@STEP@";
    Parameter Executor = "OcuDocket.Test.Flow.ExecutorFixture";
    ClassMethod Figures(context As OcuDocket.Core.Context, Output figures As %DynamicObject) As %Status
    {
        If +$Get(^OcuDocket.Test("approve", "figuresMove")) {
            Set read = $Increment(^OcuDocket.Test("approve", "moves"))
            Set figures = {"zz-k1": {"text": ("t" _ read), "value": ("v" _ read)}, "zz-k2": {"text": "t", "value": "v"}}
            Quit $$$OK
        }
        If +$Get(^OcuDocket.Test("approve", "figuresFail")) && ($Increment(^OcuDocket.Test("approve", "figures")) = 2) {
            Set figures = {}
            Quit $$$ERROR($$$GeneralError, "The KPI read is made to fail.")
        }
        Quit ##super(context, .figures)
    }
    ClassMethod Recompute(context As OcuDocket.Core.Context, Output queued As %Boolean) As %Status
    {
        Set queued = 0
        Set sc = ##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf("OcuCandidate"), $Get(^OcuDocket.Test("approve", "uid")), .record)
        Set ^OcuDocket.Test("approve", "stateAtRecompute") = $Select($$$ISOK(sc): record.%Get("state"), 1: "unreadable")
        Set ^OcuDocket.Test("approve", "entriesAtRecompute") = ##class(OcuDocket.Store.DecisionLog).Entries().%Size()
        If $Get(^OcuDocket.Test("approve", "recomputeFail")) Quit $$$ERROR($$$GeneralError, "The recompute is made to fail.")
        Quit ##super(context, .queued)
    }
    Method Read(objectName As %String, uid As %String, Output record As %DynamicObject) As %Status
    {
        Set record = ""
        If $Get(^OcuDocket.Test("approve", "readFail")) Quit ##class(OcuDocket.Api.CodedError).%New("internal").AsStatus()
        If $Get(^OcuDocket.Test("approve", "readCoded")) Quit ##class(OcuDocket.Api.CodedError).%New("not-open").AsStatus()
        Quit ##super(objectName, uid, .record)
    }
    Method Log(entry As %DynamicObject, context As OcuDocket.Core.Context, Output id As %String) As %Status
    {
        If $Get(^OcuDocket.Test("approve", "logFail")) {
            Set entry = {}.%FromJSON(entry.%ToJSON())
            Do entry.%Set("who", "Zz Approve 12:30")
        }
        Quit ##super(entry, context, .id)
    }
    ClassMethod Fill(press As OcuDocket.Store.Press, logEntry As %String, sentence As %String, moved As %DynamicArray) As %Status
    {
        If $Get(^OcuDocket.Test("approve", "fillFail")) Set sentence = $Translate($Justify("", 1100), " ", "x")
        Quit ##super(press, logEntry, sentence, moved)
    }
    Method Execute(plan As %DynamicObject, at As %String, Output result As %String, Output cause As %String) As %Status
    {
        If $Get(^OcuDocket.Test("approve", "executorStops")) Do ##class(OcuDocket.Store.State).StopChanges()
        Quit ##super(plan, at, .result, .cause)
    }
    Method IssueStatus(issueUid As %String) As %String
    {
        If $Get(^OcuDocket.Test("approve", "statusThrows")) Throw ##class(%Exception.General).%New("StatusRead", 5001, , "the status read is made to fail")
        Quit ##super(issueUid)
    }
    Method AwaitAction(issueUid As %String)
    {
        Do ##super(issueUid)
        Set ^OcuDocket.Test("approve", "waitEnded") = ##class(OcuDocket.Core.Clock).Ticks()
    }
    }
}

/// A reconcile whose Run holds the change item for Budget plus the product call's timeout, as the worst case of a run does, and
/// writes the seconds it held it (a duration, from Core.Clock.Ticks, in its own process) as slowHeld.
XData SlowSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Reconcile
    {
    Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
    {
        Set changed = 0
        Set ticks = ##class(OcuDocket.Core.Clock).Ticks()
        Set seconds = ..#Budget + $Parameter("OcuDocket.Product.Client", "Timeout")
        Hang seconds
        Set ^OcuDocket.Test("approve", "slowHeld") = ##class(OcuDocket.Flow.Press).Since(ticks)
        Quit $$$OK
    }
    }
}

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

/// The highest message header id when the test began: the end of the test waits for the reconciles queued after it.
Property Mark As %Integer [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set ^||ApproveHeaderMark = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Kill ^||ApproveStateSaved
    Merge ^||ApproveStateSaved = ^OcuDocket.State
    Set sc = $ClassMethod(..#Fixture, "Load")
    If $$$ISERR(sc) Quit sc
    Set ^||ApproveLoaded = 1
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures(["zz-test-decision"])
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set sc = $ClassMethod(fixture, "Create", ..#Command, $ClassMethod(fixture, "Source", $ClassName(), "CommandSource", ..#Command, "", "2a"))
    If $$$ISOK(sc) Set sc = $ClassMethod(..#Fixture, "PlantDecision")
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    If $$$ISERR(sc) {
        Do ..TearDown()
        Quit sc
    }
    Do ..AwaitWeather()
    Set ..Ready = 1
    Quit $$$OK
}

/// The seconds AwaitWeather waits at most for the weather item's first attempt.
Parameter WeatherWait = 90;

/// The command class of the weather item's attempt.
Parameter FeedClass = "OcuDocket.Flow.Feed";

/// Whether a feed command was sent at or after the instant (an instant in the form of Clock.Now()): a message header of the feed
/// created then or later (the header's time is UTC).
ClassMethod FeedSeen(ended As %String) As %Boolean
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens.MessageHeader WHERE MessageBodyClassName = ? AND TimeCreated >= ?", ..#FeedClass, $Translate($Extract(ended, 1, 19), "T", " "))
    If result.%SQLCODE < 0 Quit 0
    Do result.%Next()
    Quit +result.n > 0
}

/// Waits up to seconds, checking once a second, until a feed command was sent at or after the instant; answers whether one was.
ClassMethod AwaitFeed(ended As %String, seconds As %Integer) As %Boolean
{
    Set seen = ..FeedSeen(ended)
    Set start = ##class(OcuDocket.Core.Clock).Ticks()
    While 'seen && ((##class(OcuDocket.Core.Clock).Ticks() - start) < seconds) {
        Hang 1
        Set seen = ..FeedSeen(ended)
    }
    Quit seen
}

/// The weather item attempts at once when it starts, a few seconds after an install ends, and the one feed command that attempt
/// sends writes an event, moves the state version and queues a reconcile: a class that reads the version must not start before the
/// feed and its reconcile have run, or a test that runs in that window finds the version moved by the feed (the first run after a
/// stack up or a reload). When the instance has a weather source and its weather item runs, waits (AwaitFeed, WeatherWait) for the
/// feed sent after the install ended, then until the feed and every reconcile are processed (RecomputeTest.Settle). It does nothing
/// when no attempt is due: no weather source, the item does not run, or no install has ended.
ClassMethod AwaitWeather()
{
    Set ended = ##class(OcuDocket.Core.Config).InstallEnded()
    If (ended = "") || (##class(OcuDocket.Core.Config).WeatherSource() = "") Quit
    If '##class(OcuDocket.Product.Production).IsItemRunning($Parameter("OcuDocket.Ops.WeatherItem", "ItemName")) Quit
    If ..AwaitFeed(ended, ..#WeatherWait) Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(0, ..#FeedClass)
    Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(0)
}

Method OnAfterAllTests() As %Status
{
    Quit ..TearDown()
}

/// Removes what the class made, in the order that keeps the bridge usable: the records and rows, the plug-in files and a restart of
/// the change item, the command class, the fixture and the state. It does nothing when nothing was loaded. It returns the fixture's
/// Unplant status (the plug-in files and the recycle of the web jobs), after it has put everything else back.
ClassMethod TearDown() As %Status
{
    If '$Get(^||ApproveLoaded) Quit $$$OK
    Do ..Clean()
    Set sc = $ClassMethod(..#Fixture, "Unplant")
    Do ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#SlowCommand)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Command)
    Do $ClassMethod(..#Fixture, "Unload")
    Kill ^OcuDocket.State
    Merge ^OcuDocket.State = ^||ApproveStateSaved
    Kill ^||ApproveStateSaved, ^||ApproveLoaded, ^||ApproveHeaderMark, ^OcuDocket.Test
    Quit sc
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Set ..Mark = ##class(OcuDocket.Test.Flow.RecomputeTest).HeaderMark()
    If ..Ready Do ..Clean()
    If ..Ready Do $$$AssertStatusOK($ClassMethod(..#Fixture, "MakeRows"), "the rows of the plans are made")
    Quit $$$OK
}

/// Waits for the reconciles the test queued (each applied Approve queues one) before it cleans, so the next test starts with an
/// idle change item and times nothing that this test left in its queue.
Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(..Mark)
    If ..Ready Do ..Clean()
    Quit $$$OK
}

/// Removes the records, the rows, the press records and entries of the tests, the journal and the fault seams, once every
/// reconcile queued since the class started has run (RecomputeTest.Settle): a reconcile that an Approve queued never runs while
/// the next test or case writes its records.
ClassMethod Clean()
{
    Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(+$Get(^||ApproveHeaderMark))
    Kill ^OcuDocket.Test
    Kill ^OcuDocket.State("changesStopped"), ^OcuDocket.State("firstPressAt"), ^OcuDocket.State("latestPressAt"), ^OcuDocket.State("actionApplied")
    Do $ClassMethod(..#Fixture, "PurgeIssues")
    Do $ClassMethod(..#Fixture, "PurgeRecords")
    Do $ClassMethod(..#Fixture, "DropRows")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Who %STARTSWITH 'Zz Approve'")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Journal WHERE Uid %STARTSWITH 'zz-test-'")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.DecisionLog WHERE Who %STARTSWITH 'Zz Approve'")
    While result.%Next() {
        Do ##class(OcuDocket.Store.DecisionLog).%DeleteId(result.%GetData(1))
    }
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// The row of the candidate: found, state, cause, listedAt.
ClassMethod Row(uid As %String) As %DynamicObject
{
    Quit ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("OcuCandidate", "state, cause, listedAt", uid)
}

/// Writes the decision with the state and lists it, unless listed is 0. The cause is action for a failed one.
Method Decision(state As %String = "open", listed As %Boolean = 1, uid As %String = {..#Uid})
{
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "RecordItem", uid, $Parameter(..#Fixture, "Kind"), state, $ClassMethod(..#Fixture, "DecisionItem"), "kinds", 1, $Select(listed: ..#ListedAt, 1: ""), $Select(state = "failed": "action", 1: "")), "the " _ state _ " decision is stored")
}

/// The amount of the option cancel, as the press shows it.
ClassMethod Amount() As %String
{
    Quit $ClassMethod(..#Fixture, "Amount", "cancel")
}

/// The effect of the option as the area serves it and states it in a press: the lines of the served option (an empty list for
/// an option with none, and when the decision is not served).
ClassMethod Stated(optionId As %String, uid As %String) As %String
{
    Set stated = "[]"
    If $$$ISOK(##class(OcuDocket.Flow.Lists).Decision(uid, $ClassMethod("OcuDocket.Test.Flow.ShapeTest", "Context"), .item)) {
        Set iterator = item.options.%GetIterator()
        While iterator.%GetNext(.index, .option) {
            If option.id = optionId Set stated = option.effect.%ToJSON()
        }
    }
    Quit stated
}

/// Writes the press record that the area writes for an Approve of the option, with the amount shown, and returns its id. The
/// effect is the one the area states. who names the record for Clean.
Method Press(optionId As %String, amountShown As %String, who As %String = "Zz Approve Sam", uid As %String = {..#Uid}) As %String
{
    Set rests = {"uid": (uid), "optionId": (optionId)}
    Do rests.%Set("amountShown", amountShown, $Select(amountShown = "": "null", 1: "string"))
    Do $$$AssertStatusOK(##class(OcuDocket.Store.Press).Begin(who, "screen", ..#Command, rests.%ToJSON(), ..Stated(optionId, uid), .id), "the press record is written")
    Quit id
}

/// The outcome of the Approve of the uid and the option sent through the gate, naming the press record id as the analysis process
/// does (an empty id names none: the command is then refused not-open). The gate's status is asserted.
Method Approve(uid As %String, optionId As %String, id As %String) As OcuDocket.Flow.Outcome
{
    Set ^OcuDocket.Test("approve", "uid") = uid
    Set command = $ClassMethod(..#Command, "%New")
    Set command.CandidateUid = uid, command.OptionId = optionId, command.PressId = id
    Set sc = ##class(OcuDocket.Flow.Gate).Send(command, .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers")
    If '$IsObject($Get(outcome)) {
        Set outcome = ##class(OcuDocket.Flow.Outcome).%New()
        Set outcome.Outcome = "none"
    }
    Quit outcome
}

/// The newest entry of the log, or an empty string.
ClassMethod Newest() As %DynamicObject
{
    Set entries = ##class(OcuDocket.Store.DecisionLog).Entries()
    Quit $Select(entries.%Size() > 0: entries.%Get(0), 1: "")
}

/// The number of entries in the log.
ClassMethod Entries() As %Integer
{
    Quit ##class(OcuDocket.Store.DecisionLog).Entries().%Size()
}

/// The text that says what a row of the data API holds, or absent: its status for an order and its quantity for a line.
ClassMethod Canon(object As %String, uid As %String) As %String
{
    Set sc = ##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf(object), uid, .record)
    If $$$ISERR(sc) Quit "absent"
    Quit $Select(object = "PurchaseOrder": record.%Get("orderStatus"), 1: record.%Get("status"))
}

/// The rows the cancel plan touches, as one text: the order, the line it deletes and the line it creates.
ClassMethod Rows() As %String
{
    Quit ..Canon("PurchaseOrder", "zz-test-po-1") _ "|" _ ..Canon("PurchaseOrderLine", "zz-test-pol-1") _ "|" _ ..Canon("PurchaseOrderLine", ..#Uid _ "__2")
}

/// The press record as it is now.
ClassMethod Record(id As %String) As OcuDocket.Store.Press
{
    Quit ##class(OcuDocket.Store.Press).%OpenId(id)
}

/// Asserts that nothing was written by a refused Approve: no entry, the candidate as it was, and the version.
Method AssertRefused(outcome As OcuDocket.Flow.Outcome, code As %String, entries As %Integer, number As %Integer, label As %String)
{
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "refused|" _ code _ "|0", label _ ": refused with " _ code _ " and changed 0")
    Do $$$AssertEquals(..Entries(), entries, label _ ": nothing was logged")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, label _ ": the state version did not move")
}

Method TestAnApprovedDecisionIsAppliedLoggedSettledAndTheVersionMoves()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Decision()
    Set id = ..Press("cancel", ..Amount())
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Do $$$AssertEquals(..Rows(), "open|open|absent", "the rows are as the test made them")
    Set outcome = ..Approve(uid, "cancel", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "applied||1", "the Approve is applied, with no code and changed 1")
    Do $$$AssertEquals(..Rows(), "canceled|absent|open", "the plan was applied: the order is set, the line deleted and the line created")
    Do $$$AssertEquals(..Row(uid).state, "settled", "the candidate is settled")
    Do $$$AssertEquals(..Entries(), entries + 1, "one entry was written")
    Set entry = ..Newest()
    Do $$$AssertEquals(entry.result _ "|" _ entry.who _ "|" _ entry.channel _ "|" _ entry.decision, "done|Zz Approve Sam|screen|" _ uid, "a done entry of the press's who and channel, for the decision")
    Do $$$AssertEquals(entry.title _ "|" _ entry.choice, "Stop buying 172 lines.|Cancel the lines that can still be stopped, and keep the rest on order as it is.", "its title and the option's name as the choice")
    Do $$$AssertEquals(entry.effect, "You canceled 172 lines.", "its effect is the sentence of the option")
    Do $$$AssertEquals(entry.figures.%ToJSON(), ..Record(id).StatedEffect, "its figures are the press's stated lines")
    Do $$$AssertTrue(entry.figures.%Size() > 0, "and there are some")
    Do $$$AssertEquals(entry.record.%ToJSON(), "{""canceled"":[""zz-test-pol-1""]}", "its record is the plan's record")
    Do $$$AssertTrue(##class(OcuDocket.Store.DecisionLog).Settled(uid, .copy, .record, .logId), "the entry holds the copy of the decision")
    Do $$$AssertEquals(logId, entry.id, "which is the newest entry")
    Do $$$AssertEquals(copy.state _ "|" _ copy.chosenOption _ "|" _ copy.approvedBy _ "|" _ copy.channel _ "|" _ copy.logEntry, "settled|cancel|Zz Approve Sam|screen|" _ entry.id, "settled, with the choice, who, the channel and its entry")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Code, "applied|", "the press record is ended applied")
    Do $$$AssertEquals(press.LogEntry _ "|" _ press.Sentence, entry.id _ "|You canceled 172 lines.", "and holds the entry and the sentence")
    Do $$$AssertEquals(press.StatedEffect, ..Stated("cancel", uid), "the stated effect is as the area wrote it")
    Do $$$AssertTrue(press.Moved '= "", "and the figures that moved, as JSON: " _ press.Moved)
    Do $$$AssertEquals({}.%FromJSON("{""m"":" _ press.Moved _ "}").m.%IsA("%Library.DynamicArray"), 1, "an array")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once")
    Do $$$AssertEquals(press.StateVersion, ##class(OcuDocket.Core.StateVersion).Current(), "and the record holds the version it moved to")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ActionApplied(), 1, "an action is recorded as applied")
}

/// Waits until the press record holds an outcome, for at most the seconds, and answers the record as last read.
ClassMethod Settled(id As %String, seconds As %Integer = 60) As OcuDocket.Store.Press
{
    For tries = 1:1:seconds {
        Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
        If press.Outcome '= "" Quit
        Hang 1
    }
    Quit press
}

/// Gives the decision with the uid an issue by SQL (ReconcileTest.SqlIssue: the head cube is built first, then the issue is added
/// with the status and one analysis of analysisStatus, and the record holds it) and then ends the analysis of each other issue of
/// the fixture's KPI (DecisionPlanCase.EndAnalysis). The product's own minute task may have raised and analyzed an issue of its own
/// for the record between the cube build and the added issue, and an Approve's reconcile would then close that issue under its
/// running analysis. With no other issue (the usual case) there is no wait. The status is SqlIssue's, else the first error of
/// an ending.
ClassMethod SqlIssueEnded(uid As %String, issueUid As %String, status As %String, analysisStatus As %String) As %Status
{
    Set sc = $ClassMethod("OcuDocket.Test.Tier3.Flow.ReconcileTest", "SqlIssue", uid, issueUid, status, analysisStatus, 1, ..#Fixture)
    If $$$ISERR(sc) Quit sc
    Set count = 0
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid FROM SC_Data.Issue WHERE triggerObjectId = ? AND uid <> ?", $Parameter(..#Fixture, "KpiName"), issueUid)
    If result.%SQLCODE < 0 Quit $$$ERROR($$$GeneralError, "The other issues of the KPI cannot be read: SQLCODE " _ result.%SQLCODE)
    While result.%Next() {
        Set count = count + 1, others(count) = result.%Get("uid")
    }
    For position = 1:1:count {
        If $$$ISOK(sc) Set sc = ##class(OcuDocket.Test.Flow.DecisionPlanCase).EndAnalysis(others(position))
    }
    Quit sc
}

/// The uid of the issue of the fixture's KPI that the product holds for the record with the uid, or an empty string.
ClassMethod IssueOfRecord(uid As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 uid FROM SC_Data.Issue WHERE triggerObjectId = ? AND impactedObjectId = ?", $Parameter(..#Fixture, "KpiName"), uid)
    If 'result.%Next() Quit ""
    Quit result.%Get("uid")
}

/// DW-631: the product raises and analyzes an issue of its own for the open decision between the head cube's build and the added
/// issue (SqlIssue), as its minute task does; the forced order is built here by the product's own calls. The helper then ends
/// that analysis before the press, the added issue keeps its status, and after the Approve and the reconcile it queues no analysis
/// of the product's issue is uncompleted. The minute task may start the analysis first: the product then refuses the test's own
/// start, which is no failure (Reconcile.AnalyzedNow).
Method TestTheAnalysisOfAnIssueTheProductRaisedBeforeTheSqlIssueIsEndedBeforeThePress()
{
    If '..Guard() Quit
    Set uid = ..#Uid, issueUid = ..#IssueUid, kpi = $Parameter(..#Fixture, "KpiName")
    Do ..Decision()
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Recompute).BuildCubes(1), "the head cube counts the open decision")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Issues).Raise(kpi), "the product raises an issue for it")
    Set own = ..IssueOfRecord(uid)
    If '$$$AssertTrue(own '= "", "the product holds an issue of its own for the decision") Quit
    Set started = ##class(OcuDocket.Product.Issues).Analyze(own)
    Do $$$AssertTrue($$$ISOK(started) || ##class(OcuDocket.Test.Product.IssueKpiFixture).LatestAnalysis(own).found, "the analysis of the product's issue is started, by this call or by the minute task before it")
    For poll = 1:1:60 {
        If ##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(own) > 0 Quit
        Hang 1
    }
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(own) > 0, "the analysis of the product's issue is uncompleted before the helper ends it")
    Do $$$AssertStatusOK(..SqlIssueEnded(uid, issueUid, "workflow action triggered", "workflow"), "the issue is added by SQL and the analysis of the other issue is ended")
    Do $$$AssertEquals(##class(OcuDocket.Product.Issues).StatusOf(issueUid), "workflow action triggered", "the issue made by SQL keeps its status")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(own), 0, "no analysis of the product's issue is uncompleted before the press")
    Set id = ..Press("cancel", ..Amount())
    Set outcome = ..Approve(uid, "cancel", id)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the Approve is applied")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Flow.RecomputeTest).Settle(..Mark), "the reconcile that the Approve queued has run")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.DecisionPlanCase).Uncompleted(own), 0, "no analysis of the product's issue is uncompleted after the Approve and its reconcile")
}

/// DW-440 (E-146, U-131): an Approve queued behind the worst reconcile run (Budget plus one product call's timeout), whose issue
/// stays in the status workflow because the product moves it never, still answers applied within the press deadline: its wait for
/// the status is cut at the deadline less OutsideWait, with a warning, and the outcome is written. The press record is written
/// while the slow reconcile holds the change item, and the Approve is queued behind it (the order of AD-9). The press's own wait
/// (Press.Await) ends with applied before Deadline seconds have passed since the record's write. The seconds after the cut are
/// logged. The test clock offset is not moved: Press.Seconds reads it too.
Method TestAnApproveQueuedBehindTheSlowestReconcileAnswersAppliedWithinThePressDeadlineWhenItsIssueNeverLeavesTheWorkflow()
{
    If '..Guard() Quit
    Set uid = ..#Uid, issueUid = ..#IssueUid, press = "OcuDocket.Flow.Press"
    Set deadline = $Parameter(press, "Deadline"), outside = $Parameter("OcuDocket.Flow.Action", "OutsideWait")
    Do ..Decision()
    Do $$$AssertStatusOK(..SqlIssueEnded(uid, issueUid, "workflow", "workflow"), "the decision holds an issue in the status workflow, which nothing moves")
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", ..#SlowCommand, $ClassMethod(fixture, "Source", $ClassName(), "SlowSource", ..#SlowCommand, "", "0")), "the slow reconcile is compiled")
    Set ^OcuDocket.Test("approve", "uid") = uid
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Gate).Queue($ClassMethod(..#SlowCommand, "%New")), "the slow reconcile is queued first")
    Set started = $ClassMethod(press, "Seconds")
    Set ticks = ##class(OcuDocket.Core.Clock).Ticks()
    Set id = ..Press("cancel", ..Amount())
    Set command = $ClassMethod(..#Command, "%New")
    Set command.CandidateUid = uid, command.OptionId = "cancel", command.PressId = id
    Set logMark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Gate).Queue(command), "the Approve is queued behind it")
    Set sc = $ClassMethod(press, "Await", id, started, .record)
    Set seconds = $ClassMethod(press, "Since", ticks)
    Set outcome = $Select($IsObject(record): record.Outcome, 1: "none")
    If outcome = "" Set record = ..Settled(id)
    Set shown = $FNumber(seconds, "", 3)
    Do $$$AssertStatusOK(sc, "the press record is read")
    Do $$$AssertEquals(outcome, "applied", "the press reads applied from the record before the deadline of " _ deadline _ " s (" _ shown _ " s after its write)")
    Do $$$AssertTrue(seconds < deadline, "and within the deadline: " _ shown _ " s")
    Set held = $Get(^OcuDocket.Test("approve", "slowHeld"), 0)
    Do $$$AssertTrue(held >= ($Parameter("OcuDocket.Flow.Reconcile", "Budget") + $Parameter("OcuDocket.Product.Client", "Timeout") - 2), "the Approve was queued behind a reconcile that held the item for the budget and one product call's timeout: " _ $FNumber(held, "", 3) _ " s")
    Do $$$AssertTrue(seconds >= (deadline - outside - 1), "its wait was cut at the deadline less " _ outside _ " s (the product counts whole seconds, so at least 1 s less), not ended by the status: " _ shown _ " s")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(logMark, "still reads workflow when the press deadline") > 0, "the cut wait is logged as a warning that names the deadline")
    Do $$$LogMessage("approve_after_cut_seconds=" _ $FNumber(seconds - (deadline - outside), "", 3) _ " approve_total_seconds=" _ shown)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#SlowCommand)
}

/// DW-440 (E-146): the seconds an Approve spends outside its wait, measured with no reconcile before it and an issue that has left
/// the workflow, so that its wait ends at once: from the press record's write to the outcome on the record. They are logged as
/// approve_outside_seconds=. The time after the wait stays under OutsideWait - 0.2 s (the reserve AwaitAction keeps, less its
/// 0.2 s check), and the whole time outside the wait stays under the room the deadline sum leaves: Press.Deadline less
/// Reconcile.Budget, Client.Timeout and the decision call's 5 s, which is 10 s. The hosted runs 48648929024, 48693836998 and
/// 48951703566 measured 3.831, 3.835 and 3.833 s outside the wait. At 0.4 CPU, 1.09 to 1.19 s are before the wait and 2.78 to
/// 2.85 s after it. The bounds are OutsideWait - 0.2 = 3.8 and 50 - 5 - 30 - 5 = 10.
Method TestAnApproveWhoseIssueHasLeftTheWorkflowSpendsLessThanOutsideWaitSecondsOutsideItsWait()
{
    If '..Guard() Quit
    Set uid = ..#Uid, issueUid = ..#IssueUid, press = "OcuDocket.Flow.Press"
    Set outside = $Parameter("OcuDocket.Flow.Action", "OutsideWait")
    Do ..Decision()
    Do $$$AssertStatusOK(..SqlIssueEnded(uid, issueUid, "workflow action triggered", "workflow"), "the decision holds an issue that has left the workflow")
    Set ^OcuDocket.Test("approve", "uid") = uid
    Set started = $ClassMethod(press, "Seconds")
    Set ticks = ##class(OcuDocket.Core.Clock).Ticks()
    Set id = ..Press("cancel", ..Amount())
    Set command = $ClassMethod(..#Command, "%New")
    Set command.CandidateUid = uid, command.OptionId = "cancel", command.PressId = id
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Gate).Queue(command), "the Approve is queued")
    Set sc = $ClassMethod(press, "Await", id, started, .record)
    Set seconds = $ClassMethod(press, "Since", ticks)
    Do $$$AssertStatusOK(sc, "the press record is read")
    Do $$$AssertEquals($Select($IsObject(record): record.Outcome, 1: "none"), "applied", "the Approve is applied")
    Do $$$LogMessage("approve_outside_seconds=" _ $FNumber(seconds, "", 3))
    Do $$$AssertTrue($Data(^OcuDocket.Test("approve", "waitEnded")), "the command recorded the end of its wait")
    Set after = seconds - (+$Get(^OcuDocket.Test("approve", "waitEnded"), ticks) - ticks)
    Set room = $Parameter(press, "Deadline") - $Parameter("OcuDocket.Flow.Reconcile", "Budget") - $Parameter("OcuDocket.Product.Client", "Timeout") - 5
    Do $$$LogMessage("approve_after_wait_seconds=" _ $FNumber(after, "", 3))
    Do $$$AssertTrue(after < (outside - 0.2), "the work after the wait took " _ $FNumber(after, "", 3) _ " s, under the " _ (outside - 0.2) _ " s the cut keeps before the press deadline")
    Do $$$AssertTrue(seconds < room, "the Approve spent " _ $FNumber(seconds, "", 3) _ " s outside its wait, under the " _ room _ " s the deadline sum leaves")
}

Method TestTheCandidateIsSettledAndTheEntryWrittenBeforeTheOneRecompute()
{
    If '..Guard() Quit
    Do ..Decision()
    Set id = ..Press("cancel", ..Amount())
    Set entries = ..Entries()
    Set outcome = ..Approve(..#Uid, "cancel", id)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the Approve is applied")
    Do $$$AssertEquals($Get(^OcuDocket.Test("approve", "stateAtRecompute")), "settled", "the candidate was settled when the recompute ran")
    Do $$$AssertEquals($Get(^OcuDocket.Test("approve", "entriesAtRecompute")), entries + 1, "and the entry was written")
}

Method TestALeaveAsIsChangesNoDataChecksNoAmountAndLogsThatNothingWasChanged()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Decision()
    Set id = ..Press("keep", "5.00")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Set outcome = ..Approve(uid, "keep", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the leave-as-is is applied, whatever amount the press shows")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), "", "the executor was not called")
    Do $$$AssertEquals(..Rows(), "open|open|absent", "no row of the data API changed")
    Do $$$AssertEquals(..Row(uid).state, "settled", "the candidate is settled")
    Set entry = ..Newest()
    Do $$$AssertEquals(..Entries(), entries + 1, "one entry was written")
    Do $$$AssertEquals(entry.result _ "|" _ entry.choice _ "|" _ entry.effect, "done|Keep everything on order|Nothing was changed.", "a done entry, its choice the option's name and its effect that nothing was changed, whatever the kind says")
    Do $$$AssertTrue(##class(OcuDocket.Store.DecisionLog).Settled(uid, .copy), "with the copy")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Sentence _ "|" _ press.Moved, "applied|You kept everything on order. Nothing was changed.|[]", "the press says what the kind says and moved nothing")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once")
}

Method TestAnOptionWithNoResultKeyAnswersWithItsName()
{
    If '..Guard() Quit
    Do ..Decision()
    Set id = ..Press("half", "9999.99")
    Set outcome = ..Approve(..#Uid, "half", id)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the Approve is applied")
    Do $$$AssertEquals(..Record(id).Sentence, "Cancel half of the lines", "the sentence is the option's name")
    Do $$$AssertEquals(..Canon("PurchaseOrder", "zz-test-po-2"), "halved", "and its plan was applied")
}

Method TestARecheckThatFailsFailsTheDecisionAfterTheProductCallAndAppliesNothing()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Set cases = $ListBuild("amount", "optionless", "unlisted", "gone", "mismatch")
    For index = 1:1:$ListLength(cases) {
        Set case = $List(cases, index)
        Do ..Clean()
        Do $ClassMethod(..#Fixture, "MakeRows")
        Set subject = $Select(case = "gone": "zz-gone", 1: "all")
        Set uid = "zz-test-decision__" _ subject
        Do ..Decision("open", (case '= "unlisted"), uid)
        Set optionId = $Select(case = "optionless": "no-such-option", 1: "cancel")
        Set id = ..Press(optionId, $Select(case = "amount": "1.00", 1: ..Amount()), "Zz Approve Sam", uid)
        Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
        Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
        // The mismatch: the press names cancel, the command carries the leave-as-is keep, which no amount check would stop.
        Set outcome = ..Approve(uid, $Select(case = "mismatch": "keep", 1: optionId), id)
        Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "failed|1", case _ ": the Approve failed and changed 1")
        Do $$$AssertTrue(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(base, "OcuDocket.Flow.Reconcile") >= 1, case _ ": a reconcile was queued by the failed path")
        Do $$$AssertEquals(..Rows(), "open|open|absent", case _ ": nothing was applied")
        Set row = ..Row(uid)
        Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", case _ ": the candidate is failed, with the cause action")
        Do $$$AssertEquals(..Entries(), entries + 1, case _ ": one entry was written")
        Set entry = ..Newest()
        Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "failed|The action failed. Nothing was changed.", case _ ": a failed entry that says nothing was changed")
        Set press = ..Record(id)
        Do $$$AssertEquals(press.Outcome _ "|" _ press.Sentence _ "|" _ press.Moved, "failed|" _ ##class(OcuDocket.Text.Renderer).Render("items.failed.decision-action") _ "|[]", case _ ": the press is failed with the failure sentence and no figures")
        Do $$$AssertEquals(press.LogEntry, entry.id, case _ ": and holds the entry")
        Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, case _ ": the state version moved")
    }
}

/// The class waits for the weather item's first attempt (AwaitWeather): a feed is waited for until one is sent after the instant, for
/// the seconds given and no longer, and a feed sent after an old instant is seen at once; with the weather item running, the feed
/// sent after the install ended was seen and processed before the first test began.
Method TestTheClassWaitsForTheWeatherItemsFirstFeedBeforeItsFirstTest()
{
    If '..Guard() Quit
    Set start = ##class(OcuDocket.Core.Clock).Ticks()
    Set seen = ..AwaitFeed("9999-12-31T23:59:59Z", 2)
    Set seconds = ##class(OcuDocket.Core.Clock).Ticks() - start
    Do $$$AssertEquals(seen, 0, "no feed is sent after an instant that has not come")
    Do $$$AssertTrue(seconds >= 1.5, "and the wait lasts for the seconds given (" _ seconds _ ")")
    Do $$$AssertTrue(seconds < 5, "and no longer (" _ seconds _ ")")
    Set body = ##class(%Dictionary.MethodDefinition).%OpenId("OcuDocket.Test.Flow.ApproveTest||OnBeforeAllTests")
    Do $$$AssertTrue($IsObject(body) && (body.Implementation.Read(100000) [ "..AwaitWeather()"), "and the class calls AwaitWeather before its first test")
    Set ended = ##class(OcuDocket.Core.Config).InstallEnded()
    If (##class(OcuDocket.Core.Config).WeatherSource() '= "") && ##class(OcuDocket.Product.Production).IsItemRunning($Parameter("OcuDocket.Ops.WeatherItem", "ItemName")) {
        Do $$$AssertTrue(..FeedSeen(ended), "the weather item's first feed was sent after the install ended")
        Do $$$AssertStatusOK(##class(OcuDocket.Test.Flow.RecomputeTest).Settle(0, ..#FeedClass), "and it is processed")
    }
}

Method TestADecisionThatIsNotOpenOrIsNotADecisionIsRefusedAndNothingIsWritten()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    For state = "settled", "failed", "withdrawn" {
        Do ..Clean()
        Do ..Decision(state)
        Set id = ..Press("cancel", ..Amount())
        Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
        Set outcome = ..Approve(uid, "cancel", id)
        Do ..AssertRefused(outcome, "not-open", entries, number, state)
        Do $$$AssertEquals(..Row(uid).state, state, state _ ": the candidate is as it was")
        Set press = ..Record(id)
        Do $$$AssertEquals(press.Outcome _ "|" _ press.Code, "refused|not-open", state _ ": the press is ended refused")
    }
    Do ..Clean()
    Set id = ..Press("cancel", ..Amount(), "Zz Approve Sam", "zz-test-decision__zz-nobody")
    Set outcome = ..Approve("zz-test-decision__zz-nobody", "cancel", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code, "refused|not-found", "an unknown uid is refused with not-found")
    Do ..Clean()
    Set job = $Parameter(..#Fixture, "JobUid")
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "RecordItem", job, $Parameter(..#Fixture, "JobKind"), "open", $ClassMethod(..#Fixture, "JobItem"), "jobs", 1, ..#ListedAt), "a listed job is stored")
    Set id = ..Press("cancel", "", "Zz Approve Sam", job)
    Set outcome = ..Approve(job, "cancel", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code, "refused|not-open", "a job is refused with not-open")
}

Method TestAFailureInTheMiddleOfThePlanPutsEveryRowBackAndKeepsTheFailedEntry()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Decision()
    Set id = ..Press("cancel", ..Amount())
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set ^OcuDocket.Test("executor", "fail", 3) = ""
    Set outcome = ..Approve(uid, "cancel", id)
    Kill ^OcuDocket.Test("executor", "fail")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "failed||1", "the Approve failed with no code and changed 1")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(base, "OcuDocket.Flow.Reconcile") >= 1, "a reconcile was queued by the failed path, as for a failed Confirm")
    Do $$$AssertEquals(..Rows(), "open|open|absent", "every row is as before: the two rows written were put back")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")) >= 4, 1, "the executor made its calls and the put-back calls")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the candidate is failed, with the cause action")
    Do $$$AssertEquals(..Entries(), entries + 1, "the failed entry is there after the command (kept: there is no transaction)")
    Set entry = ..Newest()
    Do $$$AssertEquals(entry.result _ "|" _ entry.effect _ "|" _ entry.decision, "failed|The action failed. Nothing was changed.|" _ uid, "it says the action failed and nothing was changed")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.LogEntry, "failed|" _ entry.id, "the press is failed and holds the entry")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangesStopped(), 0, "changes are not stopped")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ActionApplied(), 0, "and no action is recorded as applied")
    // A second press on the same decision is refused: it is failed.
    Set second = ..Press("cancel", ..Amount())
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Set outcome = ..Approve(uid, "cancel", second)
    Do ..AssertRefused(outcome, "not-open", entries, number, "second")
}

Method TestAPutBackThatFailsStopsChangesAndLogsThatItWasNotPutBack()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Decision()
    Set id = ..Press("cancel", ..Amount())
    Set ^OcuDocket.Test("executor", "fail", 3) = ""
    Set ^OcuDocket.Test("executor", "fail", 4) = ""
    Set outcome = ..Approve(uid, "cancel", id)
    Kill ^OcuDocket.Test("executor", "fail")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "failed|1", "the Approve failed and changed 1")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangesStopped(), 1, "changes are stopped")
    Set entry = ..Newest()
    Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "not-put-back|The action failed and could not be put back.", "the entry says it was not put back")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the candidate is failed, with the cause action")
    Do $$$AssertEquals(..Record(id).Outcome, "failed", "the press is failed")
    // Every later press is refused while changes are stopped.
    Set second = ..Press("cancel", ..Amount(), "Zz Approve Sam", "zz-test-decision__zz-later")
    Set outcome = ..Approve("zz-test-decision__zz-later", "cancel", second)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code, "refused|changes-stopped", "a later press is refused with changes-stopped")
    Do $$$AssertEquals(..Record(second).Code, "changes-stopped", "and its press record says so")
}

Method TestAnEntryTheWriterWouldRefuseStopsTheApproveBeforeAnyDataCall()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Decision()
    Set id = ..Press("cancel", ..Amount(), "Zz Approve 12:30")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Set outcome = ..Approve(uid, "cancel", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "failed|1", "the Approve failed and changed 1")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), "", "no data call was made")
    Do $$$AssertEquals(..Rows(), "open|open|absent", "no row changed")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the candidate is failed, with the cause action")
    Do $$$AssertEquals(..Entries(), entries, "the failed entry was refused too (a clock time in who), so none was written")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.LogEntry, "failed|", "the press is failed and holds no entry")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved")
}

Method TestAnApproveNamingNoPressIsRefusedAndNeverBindsAStaleOutcomelessRecord()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Decision()
    Set stale = ..Press("cancel", ..Amount(), "Zz Approve Stale")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Set outcome = ..Approve(uid, "cancel", "")
    Do ..AssertRefused(outcome, "not-open", entries, number, "no press named")
    Do $$$AssertEquals(..Rows(), "open|open|absent", "no row changed")
    Do $$$AssertEquals(..Row(uid).state, "open", "the candidate is still open")
    Set record = ..Record(stale)
    Do $$$AssertEquals(record.Outcome _ "|" _ record.Code _ "|" _ record.EndedAt _ "|" _ record.LogEntry, "|||", "the stale record of the decision was not bound: it keeps no outcome")
}

/// DW-412: an outcome-less record that never reached the change item (here the older of two) is not bound by an Approve that names
/// the live one.
Method TestAnApproveNamingTheLiveRecordBindsItAndLeavesTheStaleOneAlone()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Decision()
    Set stale = ..Press("cancel", ..Amount(), "Zz Approve Stale")
    Set live = ..Press("cancel", ..Amount())
    Set outcome = ..Approve(uid, "cancel", live)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve is applied")
    Set record = ..Record(live)
    Do $$$AssertEquals(record.Outcome _ "|" _ (record.LogEntry '= ""), "applied|1", "the record it named is ended applied and holds the entry")
    Set record = ..Record(stale)
    Do $$$AssertEquals(record.Outcome _ "|" _ record.Code _ "|" _ record.EndedAt _ "|" _ record.LogEntry, "|||", "the stale record is untouched")
}

/// DW-412 ruling condition 1 (QA): more than one open record of the decision (what an Approve whose sender found several
/// candidates carries: no PressId) is refused not-open, and neither record is picked, bound or ended.
Method TestAnApproveNamingNoPressWhileTwoOutcomelessRecordsRestOnTheUidIsRefusedAndPicksNeither()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Decision()
    Set first = ..Press("cancel", ..Amount(), "Zz Approve First")
    Set second = ..Press("cancel", ..Amount(), "Zz Approve Second")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Set outcome = ..Approve(uid, "cancel", "")
    Do ..AssertRefused(outcome, "not-open", entries, number, "two open records, none named")
    Do $$$AssertEquals(..Rows(), "open|open|absent", "no row changed")
    Do $$$AssertEquals(..Row(uid).state, "open", "the candidate is still open")
    For each = first, second {
        Set record = ..Record(each)
        Do $$$AssertEquals(record.Outcome _ "|" _ record.Code _ "|" _ record.EndedAt _ "|" _ record.LogEntry, "|||", "the record " _ each _ " was not picked: it keeps no outcome")
    }
}

/// E10 A-5: Log fails after the apply (the writer refuses the entry): the command goes on, the outcome is applied, the record holds
/// no log entry and the refusal is in the event log.
Method TestALogThatFailsAfterTheApplyLeavesTheOutcomeAppliedAndNoEntryOnTheRecord()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Decision()
    Set id = ..Press("cancel", ..Amount())
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Set logMark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set ^OcuDocket.Test("approve", "logFail") = 1
    Set outcome = ..Approve(uid, "cancel", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "applied||1", "the Approve is applied, with no code and changed 1")
    Do $$$AssertEquals(..Rows(), "canceled|absent|open", "the plan was applied")
    Do $$$AssertEquals(..Row(uid).state, "settled", "the candidate is settled")
    Do $$$AssertEquals(..Entries(), entries, "no entry was written")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.LogEntry, "applied|", "the press is applied and holds no log entry")
    Do $$$AssertEquals(press.Sentence, "You canceled 172 lines.", "its sentence is filled")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(logMark, "was not written") > 0, "the refusal is in the event log")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once")
}

/// E10 A-5: Fill fails after the apply (the store refuses a sentence over its 1024 characters): the outcome is applied, the entry
/// was written, the record holds no sentence and the error is in the event log.
Method TestAFillThatFailsAfterTheApplyLeavesTheOutcomeAppliedAndNoSentenceOnTheRecord()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Decision()
    Set id = ..Press("cancel", ..Amount())
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Set logMark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set ^OcuDocket.Test("approve", "fillFail") = 1
    Set outcome = ..Approve(uid, "cancel", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "applied||1", "the Approve is applied, with no code and changed 1")
    Do $$$AssertEquals(..Rows(), "canceled|absent|open", "the plan was applied")
    Do $$$AssertEquals(..Entries(), entries + 1, "the entry was written")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Sentence, "applied|", "the press is applied and holds no sentence")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(logMark, "was not filled") > 0, "the error is in the event log")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once")
}

/// The executor refuses because changes were stopped after the command's own check: refused with changes-stopped, nothing
/// written, no row changed, the version where it was.
Method TestAnExecutorThatRefusesBecauseChangesStoppedRefusesTheApproveAndWritesNothing()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Decision()
    Set id = ..Press("cancel", ..Amount())
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Set ^OcuDocket.Test("approve", "executorStops") = 1
    Set outcome = ..Approve(uid, "cancel", id)
    Do ..AssertRefused(outcome, "changes-stopped", entries, number, "executor")
    Do $$$AssertEquals(..Rows(), "open|open|absent", "no row changed")
    Do $$$AssertEquals(..Row(uid).state, "open", "the candidate is still open")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Code _ "|" _ press.LogEntry, "refused|changes-stopped|", "the press is ended refused with changes-stopped and holds no entry")
}

/// F-8: the issue stays in the status workflow: the wait ends after ActionWithin seconds (the press deadline is far off), one
/// warning names it, and the outcome is applied.
Method TestAnApproveWhoseIssueStillReadsWorkflowWaitsActionWithinWarnsAndStaysApplied()
{
    If '..Guard() Quit
    Set uid = ..#Uid, issueUid = ..#IssueUid
    Set within = $Parameter("OcuDocket.Flow.Action", "ActionWithin")
    Do ..Decision()
    Do $$$AssertStatusOK(..SqlIssueEnded(uid, issueUid, "workflow", "workflow"), "the decision holds an issue in the status workflow, which nothing moves")
    Set id = ..Press("cancel", ..Amount())
    Set logMark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set ticks = ##class(OcuDocket.Core.Clock).Ticks()
    Set outcome = ..Approve(uid, "cancel", id)
    Set waited = ##class(OcuDocket.Flow.Press).Since(ticks)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "applied||1", "the Approve is applied")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(logMark, "The issue " _ issueUid _ " still reads workflow when " _ within _ " seconds passed") = 1, "one warning says the issue still reads workflow after " _ within _ " seconds")
    Do $$$AssertTrue(waited >= within, "the wait ended after ActionWithin, not before (it counts polls of 0.2 s): " _ $FNumber(waited, "", 3) _ " s")
    Do $$$AssertTrue(waited < $Parameter("OcuDocket.Flow.Press", "Deadline"), "and within the press deadline: " _ $FNumber(waited, "", 3) _ " s")
    Do $$$AssertEquals(..Record(id).Outcome, "applied", "the press record is applied")
}

/// F-8: the status read throws: one warning says it could not be read, and the outcome is applied.
Method TestAnApproveWhoseStatusReadThrowsWarnsAndStaysApplied()
{
    If '..Guard() Quit
    Set uid = ..#Uid, issueUid = ..#IssueUid
    Do ..Decision()
    Do $$$AssertStatusOK(..SqlIssueEnded(uid, issueUid, "workflow action triggered", "workflow"), "the decision holds an issue that has left the workflow")
    Set id = ..Press("cancel", ..Amount())
    Set logMark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set ^OcuDocket.Test("approve", "statusThrows") = 1
    Set outcome = ..Approve(uid, "cancel", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "applied||1", "the Approve is applied")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(logMark, "The status of the issue " _ issueUid _ " could not be read") = 1, "one warning says the status could not be read")
    Do $$$AssertEquals(..Record(id).Outcome, "applied", "the press record is applied")
}

/// F-9: a reason that holds the text of a coded error never becomes the code of a failed press.
Method TestACodedReasonOnTheFailedPathLeavesTheCodeOfTheOutcomeAndTheRecordEmpty()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Decision()
    Set id = ..Press("cancel", ..Amount())
    Set ^OcuDocket.Test("approve", "readCoded") = 1
    Set outcome = ..Approve(uid, "cancel", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "failed||1", "the Approve failed, with no code and changed 1")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Code, "failed|", "the press record is failed with no code")
    Do $$$AssertEquals(..Row(uid).state _ "|" _ ..Row(uid).cause, "failed|action", "the candidate is failed, with the cause action")
}

Method TestAPressThatARefusalEndedIsNeverMatched()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Decision()
    Set id = ..Press("cancel", ..Amount())
    Set refusal = ##class(OcuDocket.Flow.Refusal).%New()
    Set refusal.Target = id, refusal.IssueUid = "zz-no-such-issue"
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Gate).Send(refusal, .refused, 60), "the refusal is sent")
    Set ended = ..Record(id).EndedAt
    Do $$$AssertEquals(..Record(id).Outcome _ "|" _ ..Record(id).Code, "refused|not-open", "the press is ended refused")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Set outcome = ..Approve(uid, "cancel", id)
    Do ..AssertRefused(outcome, "not-open", entries, number, "after the refusal")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Code _ "|" _ press.EndedAt, "refused|not-open|" _ ended, "the refused record is unchanged")
    Do $$$AssertEquals(..Row(uid).state, "open", "and the decision is still open")
    // A new press is matched and applied.
    Set again = ..Press("cancel", ..Amount())
    Set outcome = ..Approve(uid, "cancel", again)
    Do $$$AssertEquals(outcome.Outcome, "applied", "a later press is applied")
    Do $$$AssertEquals(..Record(again).Outcome _ "|" _ (..Record(again).LogEntry '= ""), "applied|1", "and it is the one that was filled")
    Do $$$AssertEquals(..Record(id).LogEntry, "", "the refused one was not")
}

Method TestChangesStoppedWhileTheCommandWasQueuedRefusesItAndWritesNothing()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Decision()
    Set id = ..Press("cancel", ..Amount())
    Set entries = ..Entries()
    Do ##class(OcuDocket.Store.State).StopChanges()
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set outcome = ..Approve(uid, "cancel", id)
    Do ..AssertRefused(outcome, "changes-stopped", entries, number, "stopped")
    Do $$$AssertEquals(..Rows(), "open|open|absent", "no row changed")
    Do $$$AssertEquals(..Row(uid).state, "open", "the candidate is still open")
    Do $$$AssertEquals(..Record(id).Outcome _ "|" _ ..Record(id).Code, "refused|changes-stopped", "the press is ended refused")
}

Method TestARecomputeOrAKpiReadThatFailsAfterTheApplyLeavesTheOutcomeApplied()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Decision()
    Set id = ..Press("cancel", ..Amount())
    Set ^OcuDocket.Test("approve", "recomputeFail") = 1
    Set ^OcuDocket.Test("approve", "figuresFail") = 1
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set outcome = ..Approve(uid, "cancel", id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Approve stays applied")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(base, "OcuDocket.Flow.Reconcile") >= 1, "a reconcile is still queued when the recompute failed")
    Do $$$AssertEquals(..Rows(), "canceled|absent|open", "the plan was applied")
    Do $$$AssertEquals(..Row(uid).state, "settled", "the candidate is settled")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Moved, "applied|[]", "the press is applied, and moved is empty because a KPI read failed")
    Do $$$AssertEquals(press.LogEntry, ..Newest().id, "it holds the entry")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once")
}

Method TestTheFiguresThatMovedAreTheKpisWhoseValueChanged()
{
    Set before = {"a": {"text": "1 item", "value": "1"}, "b": {"text": "2 items", "value": "2"}, "c": {"text": "3 items", "value": "3"}}
    Set after = {"a": {"text": "1 item", "value": "1"}, "b": {"text": "5 items", "value": "5"}, "c": {"text": "3 items", "value": "3"}, "d": {"text": "9 items", "value": "9"}}
    Set moved = ##class(OcuDocket.Flow.Action).MovedOf(before, after)
    Do $$$AssertEquals(moved.%ToJSON(), "[{""id"":""b"",""figure"":{""text"":""5 items"",""value"":""5""}}]", "only the KPI whose value changed is listed, with its figure after; one with no figure before is not compared")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Action).MovedOf(before, before).%ToJSON(), "[]", "none moved is an empty list")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Action).MovedOf("", after).%ToJSON(), "[]", "a read that failed gives an empty list")
}

/// The figures that moved, worked by the command from its read before the apply and its read after the recompute: the KPI zz-k1
/// moves from the first read (t1, v1) to the second (t2, v2) and zz-k2 does not.
Method TestTheFiguresThatMovedAreWorkedFromTheReadBeforeAndTheReadAfterTheApply()
{
    If '..Guard() Quit
    Do ..Decision()
    Set id = ..Press("cancel", ..Amount())
    Set ^OcuDocket.Test("approve", "figuresMove") = 1
    Set outcome = ..Approve(..#Uid, "cancel", id)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the Approve is applied")
    Do $$$AssertEquals(..Record(id).Moved, "[{""id"":""zz-k1"",""figure"":{""text"":""t2"",""value"":""v2""}}]", "moved holds the KPI whose value changed, with its figure after")
    Do $$$AssertEquals($Get(^OcuDocket.Test("approve", "moves")), 2, "the figures were read twice: before and after")
}

/// AD-9: a record the data API cannot read (an error other than not-found) after the product's call takes the failed path: the
/// failed entry, the candidate failed with the cause action, the press failed with the failure sentence, and nothing applied.
Method TestARecordThatCannotBeReadFailsTheDecisionWithItsEntry()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Decision()
    Set id = ..Press("cancel", ..Amount())
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set ^OcuDocket.Test("approve", "readFail") = 1
    Set outcome = ..Approve(uid, "cancel", id)
    Kill ^OcuDocket.Test("approve", "readFail")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "failed|1", "the Approve failed and changed 1")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(base, "OcuDocket.Flow.Reconcile") >= 1, "a reconcile was queued by the failed path")
    Do $$$AssertEquals(..Rows(), "open|open|absent", "nothing was applied")
    Set row = ..Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the candidate is failed, with the cause action")
    Do $$$AssertEquals(..Entries(), entries + 1, "one entry was written")
    Set entry = ..Newest()
    Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "failed|The action failed. Nothing was changed.", "a failed entry that says nothing was changed")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Sentence _ "|" _ press.LogEntry, "failed|" _ ##class(OcuDocket.Text.Renderer).Render("items.failed.decision-action") _ "|" _ entry.id, "the press is failed with the failure sentence and holds the entry")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved")
}

/// The candidate writer settles only an open record: Approve relies on it (CandidateWriter.RecordSettled).
Method TestTheWriterSettlesOnlyAnOpenRecord()
{
    If '..Guard() Quit
    Set uid = ..#Uid, object = $Parameter("OcuDocket.Ops.OcuCandidateObject", "ObjectName")
    Do ..Decision("failed")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordSettled(object, uid, .written), "a failed record is left as it is without an error")
    Do $$$AssertEquals(written, 0, "written is 0")
    Do $$$AssertEquals(..Row(uid).state _ "|" _ ..Row(uid).cause, "failed|action", "and the record is still failed")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordSettled(object, "zz-test-decision__zz-test-none", .written), "an unknown uid is left alone without an error")
    Do $$$AssertEquals(written, 0, "written is 0 for it too")
}

}
