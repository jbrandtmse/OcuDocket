/// Pins the Confirm command (OcuDocket.Flow.Confirm, AD-10, AD-11, AD-19) through the gate and the change item on an installed
/// instance of a stack, with the test job zz-test-job (OcuDocket.Test.Product.CandidateKpiFixture), its plug-in planted in the
/// instance's Python package and the change item restarted so that its job loads the package with it (as ApproveTest does). The
/// command is a subclass of Confirm whose Executor parameter is the fault seam OcuDocket.Test.Flow.ExecutorFixture and whose KPI
/// read, recompute and record read can be made to fail. Each test writes the open, listed job, the lines its plan deletes and the
/// press record that the strip area would have written, sends the command with that record's id (as the area does), and asserts
/// the rows of the data API, the log entries, the candidate's state, the press record and the state version: applied (the plan
/// applied, the left-out line untouched, the entry with its choice, effect text and figures and no decision, the candidate
/// confirmed before the one recompute, the sentence, the figures that moved, the version, a reconcile queued), a job that states
/// no effect, a re-check that fails (the job stays open and nothing is written), a record that is not open, is not a job or has no
/// plan, a failure partway (DW-344: the failed entry is kept, every row is as it was, the candidate failed with the cause
/// action), a put-back that fails (changes stopped), an entry the writer would refuse (DW-347: no data call), changes stopped, a
/// recompute or KPI read that fails after the apply (the outcome stays applied), a Log that fails after the apply (applied, no entry
/// on the record), a Fill that fails (applied, no sentence), an executor that finds changes stopped (refused changes-stopped, nothing
/// written), a coded reason on the failed path (failed, no code), a press id that names no record, and an instance
/// that is not ready (the change item does not run the command). A Confirm has no wait on the product's issue (AD-19), so the two
/// tests of that wait in ApproveTest (an issue that still reads workflow, a status read that throws) have none here. A confirm
/// write that fails after the apply (the Writer parameter names OcuDocket.Test.Flow.WriterFixture, which refuses RecordConfirmed while
/// ^OcuDocket.Test("writer","fail") is set) leaves the outcome applied with the error in the event log. STACK ONLY,
/// NEVER A DEVELOPMENT SLOT: it switches steps 1 and 2a on, writes test records and rows of the data API, plants a plug-in,
/// restarts the change item, and holds the product's minute task (MinuteTask) in two tests while they run. It runs only where an
/// install has ended and stops at once on any other instance, before any change.
/// Before its first test it sends a recompute and reconciles until no head object holds a record waiting to be listed (Rest: the
/// install's own job candidates and the planted test job's), and leaves them listed. The install's record ^OcuDocket.Config and
/// ^OcuDocket.State are put back and the fixture's classes are removed when the class ends.
Class OcuDocket.Test.Flow.ConfirmTest Extends %UnitTest.TestCase
{

Parameter Fixture = "OcuDocket.Test.Product.CandidateKpiFixture";

/// The command of the tests: Confirm with the executor's fault seam.
Parameter Command = "OcuDocket.Test.Flow.ZzConfirmCommand";

/// The uid of the job the tests confirm: the plug-in returns the subject all, so the recompute that follows a Confirm writes no
/// other candidate that a test reads.
Parameter Uid = "zz-test-job__all";

/// The instant the tests list a record at.
Parameter ListedAt = "2026-12-11T10:00:00Z";

/// Confirm with the executor's fault seam, a KPI read that fails on its second call, KPI reads whose figure zz-k1 moves from the
/// first read to the second, a recompute that fails (inside the real RecomputeAfter, so its reconcile still follows), a read of
/// the record that fails with internal (readFail) or with the coded not-open (readCoded), a Log whose entry the writer refuses
/// (logFail: its who holds a clock time), a Fill whose sentence the store refuses (fillFail: over 1024 characters) and an executor
/// that finds changes stopped (executorStops), each when its node in ^OcuDocket.Test("confirm") says so; it records what was true when
/// the recompute ran (the candidate's state, the entries, the KPI reads made) and the KPI reads made when the executor ran.
XData CommandSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Confirm
    {
    Parameter Step = "@STEP@";
    Parameter Executor = "OcuDocket.Test.Flow.ExecutorFixture";
    Parameter Writer = "OcuDocket.Test.Flow.WriterFixture";
    ClassMethod Figures(context As OcuDocket.Core.Context, Output figures As %DynamicObject) As %Status
    {
        If +$Get(^OcuDocket.Test("confirm", "figuresMove")) {
            Set read = $Increment(^OcuDocket.Test("confirm", "moves"))
            Set figures = {"zz-k1": {"text": ("t" _ read), "value": ("v" _ read)}, "zz-k2": {"text": "t", "value": "v"}}
            Quit $$$OK
        }
        If +$Get(^OcuDocket.Test("confirm", "figuresFail")) && ($Increment(^OcuDocket.Test("confirm", "figures")) = 2) {
            Set figures = {}
            Quit $$$ERROR($$$GeneralError, "The KPI read is made to fail.")
        }
        Quit ##super(context, .figures)
    }
    ClassMethod Recompute(context As OcuDocket.Core.Context, Output queued As %Boolean) As %Status
    {
        Set queued = 0
        Set sc = ##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf("OcuCandidate"), $Get(^OcuDocket.Test("confirm", "uid")), .record)
        Set ^OcuDocket.Test("confirm", "stateAtRecompute") = $Select($$$ISOK(sc): record.%Get("state"), 1: "unreadable")
        Set ^OcuDocket.Test("confirm", "entriesAtRecompute") = ##class(OcuDocket.Store.DecisionLog).Entries().%Size()
        Set ^OcuDocket.Test("confirm", "readsAtRecompute") = +$Get(^OcuDocket.Test("confirm", "moves"))
        If $Get(^OcuDocket.Test("confirm", "recomputeFail")) Quit $$$ERROR($$$GeneralError, "The recompute is made to fail.")
        Quit ##super(context, .queued)
    }
    Method Execute(plan As %DynamicObject, at As %String, Output result As %String, Output cause As %String) As %Status
    {
        Set ^OcuDocket.Test("confirm", "readsAtExecute") = +$Get(^OcuDocket.Test("confirm", "moves"))
        If $Get(^OcuDocket.Test("confirm", "executorStops")) Do ##class(OcuDocket.Store.State).StopChanges()
        Quit ##super(plan, at, .result, .cause)
    }
    Method Read(objectName As %String, uid As %String, Output record As %DynamicObject) As %Status
    {
        Set record = ""
        If $Get(^OcuDocket.Test("confirm", "readFail")) Quit ##class(OcuDocket.Api.CodedError).%New("internal").AsStatus()
        If $Get(^OcuDocket.Test("confirm", "readCoded")) Quit ##class(OcuDocket.Api.CodedError).%New("not-open").AsStatus()
        Quit ##super(objectName, uid, .record)
    }
    Method Log(entry As %DynamicObject, context As OcuDocket.Core.Context, Output id As %String) As %Status
    {
        If $Get(^OcuDocket.Test("confirm", "logFail")) {
            Set entry = {}.%FromJSON(entry.%ToJSON())
            Do entry.%Set("who", "Zz Confirm 12:30")
        }
        Quit ##super(entry, context, .id)
    }
    ClassMethod Fill(press As OcuDocket.Store.Press, logEntry As %String, sentence As %String, moved As %DynamicArray) As %Status
    {
        If $Get(^OcuDocket.Test("confirm", "fillFail")) Set sentence = $Translate($Justify("", 1100), " ", "x")
        Quit ##super(press, logEntry, sentence, moved)
    }
    }
}

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Kill ^||ConfirmStateSaved
    Merge ^||ConfirmStateSaved = ^OcuDocket.State
    Set sc = $ClassMethod(..#Fixture, "Load")
    If $$$ISERR(sc) Quit sc
    Set ^||ConfirmLoaded = 1
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures(["zz-test-job"])
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Set sc = $ClassMethod(fixture, "Create", ..#Command, $ClassMethod(fixture, "Source", $ClassName(), "CommandSource", ..#Command, "", "2a"))
    If $$$ISOK(sc) Set sc = $ClassMethod(..#Fixture, "PlantJob", "zz-break1,zz-gone1,zz-noamount1")
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    If $$$ISOK(sc) Set sc = ..Rest()
    If $$$ISERR(sc) {
        Do ..TearDown()
        Quit sc
    }
    Set ..Ready = 1
    Quit $$$OK
}

/// Brings every record that is waiting to be listed to rest before the first test. The first recompute with step 2a on writes the
/// candidate of every job plug-in on the instance (the install's own, and the test job this class plants), and the reconciles
/// after it write the issue and the listing of each one; each such write moves the state version, which the tests count to the
/// unit. This sends one recompute, then one reconcile at a time, each waited for and a second apart, until no head object holds a
/// record of any kind that is waiting to be listed (Reconcile.WaitingCondition), so the versions the tests read move only for
/// what they do. A job is listed once its analysis has ended, and the product's minute task is what moves an analysis to its end,
/// so after each reconcile that leaves records waiting the product's own status check is run (ProductTasks.CheckAnalysis): the
/// wait then needs no run of the minute task. reconciles is the number of reconciles sent, and polls the most of them (60; a test
/// passes fewer to see the error). It answers an error status when a command is not applied, when a head table cannot be read, or
/// when a record still waits after the last reconcile; that error names the waiting records of the candidate object (Giving).
ClassMethod Rest(Output reconciles As %Integer, polls As %Integer = 60) As %Status
{
    Set reconciles = 0
    Set sc = $ClassMethod(..#Fixture, "SendCommand", ##class(OcuDocket.Flow.Recompute).%New())
    For poll = 1:1:polls {
        If $$$ISERR(sc) Quit
        Set sc = $ClassMethod(..#Fixture, "SendCommand", ##class(OcuDocket.Flow.Reconcile).%New())
        If $$$ISERR(sc) Quit
        Set reconciles = poll
        Set waiting = ..Waiting()
        If waiting = 0 Quit
        If waiting < 0 {
            Set sc = $$$ERROR($$$GeneralError, "A head table of the install cannot be read.")
            Quit
        }
        If poll = polls {
            Set sc = $$$ERROR($$$GeneralError, waiting _ " records of the head objects still wait to be listed after " _ polls _ " reconciles: " _ ..Giving())
            Quit
        }
        Do ##class(OcuDocket.Test.Product.ProductTasks).CheckAnalysis()
        Hang 1
    }
    Quit sc
}

/// The records of the candidate object that are waiting to be listed, at most 10, for the error of Rest, each as <uid> issue
/// <issueUid> <status of the issue>/<status of its latest analysis>, joined by "; ". A record that holds no issue shows - for it,
/// and an issue with no analysis shows - for the analysis. A read that fails ends the list, and its reason closes the text.
ClassMethod Giving() As %String
{
    Set text = ""
    Try {
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 10 uid, issueUid FROM SC_Data.OcuCandidate WHERE " _ ##class(OcuDocket.Flow.Reconcile).#WaitingSql _ " ORDER BY uid")
        If result.%SQLCODE < 0 Return "the waiting records cannot be read: SQLCODE " _ result.%SQLCODE
        While result.%Next() {
            Set uid = result.%GetData(1), issue = $Translate(result.%GetData(2), $Char(0))
            Set state = "-/-"
            If issue '= "" {
                Set analysis = ##class(OcuDocket.Test.Product.IssueKpiFixture).LatestAnalysis(issue).%Get("status")
                Set state = ##class(OcuDocket.Product.Issues).StatusOf(issue) _ "/" _ $Select(analysis = "": "-", 1: analysis)
            }
            Set text = text _ $Select(text = "": "", 1: "; ") _ uid _ " issue " _ $Select(issue = "": "-", 1: issue) _ " " _ state
        }
    } Catch exception {
        Set text = text _ " (a row cannot be read: " _ $Translate(exception.DisplayString(), $Char(13, 10), "  ") _ ")"
    }
    Quit text
}

/// How many records of every head object are waiting to be listed (Reconcile.WaitingCondition), or -1 when a head table cannot be
/// read.
ClassMethod Waiting() As %Integer
{
    Set waiting = 0
    Set heads = ##class(OcuDocket.Ops.AfterInstall).HeadObjects()
    Set iterator = heads.%GetIterator()
    While iterator.%GetNext(.index, .object) {
        Set count = ##class(OcuDocket.Ops.AfterInstall).CountRows(object, ##class(OcuDocket.Flow.Reconcile).WaitingCondition())
        If count < 0 Return -1
        Set waiting = waiting + count
    }
    Quit waiting
}

Method OnAfterAllTests() As %Status
{
    Quit ..TearDown()
}

/// Removes what the class made, in the order that keeps the bridge usable: the records and rows, the plug-in files and a restart of
/// the change item, the command class, the fixture and the state. It does nothing when nothing was loaded. Everything is removed
/// all the same; the status is the fixture's Unplant (the plug-in files and the web jobs' recycle).
ClassMethod TearDown() As %Status
{
    If '$Get(^||ConfirmLoaded) Quit $$$OK
    Do ..Clean()
    Set sc = $ClassMethod(..#Fixture, "Unplant")
    Do ##class(OcuDocket.Product.Production).RestartItem($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Command)
    Do $ClassMethod(..#Fixture, "Unload")
    Kill ^OcuDocket.State
    Merge ^OcuDocket.State = ^||ConfirmStateSaved
    Kill ^||ConfirmStateSaved, ^||ConfirmLoaded, ^OcuDocket.Test
    Quit sc
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready Do ..Clean()
    If ..Ready Do $$$AssertStatusOK($ClassMethod(..#Fixture, "MakeJobRows", "zz-break1"), "the lines of the plans are made")
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Set sc = $$$OK
    If ##class(OcuDocket.Test.Product.MinuteTask).Held() Set sc = ##class(OcuDocket.Test.Product.MinuteTask).Release()
    If ..Ready Do ..Clean()
    Quit sc
}

/// Removes the records, the lines, the press records and entries of the tests, the journal and the fault seams.
ClassMethod Clean()
{
    Kill ^OcuDocket.Test
    Kill ^OcuDocket.State("changesStopped"), ^OcuDocket.State("firstPressAt"), ^OcuDocket.State("latestPressAt"), ^OcuDocket.State("actionApplied")
    Do $ClassMethod(..#Fixture, "PurgeRecords")
    Do $ClassMethod(..#Fixture, "DropJobRows")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Who %STARTSWITH 'Zz Confirm'")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Journal WHERE Uid %STARTSWITH 'zz-test-' OR Uid %STARTSWITH 'zz-break' OR Uid %STARTSWITH 'zz-gone'")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.DecisionLog WHERE Who %STARTSWITH 'Zz Confirm'")
    While result.%Next() {
        Do ##class(OcuDocket.Store.DecisionLog).%DeleteId(result.%GetData(1))
    }
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// Writes the job with the state and lists it, unless listed is 0. The cause is action for a failed one. acts is 0 for a job whose
/// module has no plan, and item is the job's item (the fixture's test job when none is given).
Method Job(state As %String = "open", listed As %Boolean = 1, uid As %String = {..#Uid}, acts As %Boolean = 1, item As %DynamicObject = "")
{
    If '$IsObject(item) Set item = $ClassMethod(..#Fixture, "JobItem")
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "RecordItem", uid, $Parameter(..#Fixture, "JobKind"), state, item, "jobs", acts, $Select(listed: ..#ListedAt, 1: ""), $Select(state = "failed": "action", 1: "")), "the " _ state _ " job is stored")
}

/// The amount of the job, as the press shows it.
ClassMethod Amount() As %String
{
    Quit $ClassMethod(..#Fixture, "JobItem").amount
}

/// The effect of the job as the area serves it and states it in a press: the lines of the served job (an empty list for a job that
/// states none, and when the job is not served).
ClassMethod Stated(uid As %String) As %String
{
    Set stated = "[]"
    If $$$ISOK(##class(OcuDocket.Flow.Lists).Job(uid, $ClassMethod("OcuDocket.Test.Flow.ShapeTest", "Context"), .item, .effect)) Set stated = effect.%ToJSON()
    Quit stated
}

/// Writes the press record that the strip area writes for a Confirm of the job, with the amount shown, and returns its id. The
/// effect is the one the area states. who names the record for Clean.
Method Press(amountShown As %String, who As %String = "Zz Confirm Sam", uid As %String = {..#Uid}) As %String
{
    Set rests = {"uid": (uid)}
    Do rests.%Set("amountShown", amountShown, $Select(amountShown = "": "null", 1: "string"))
    Do $$$AssertStatusOK(##class(OcuDocket.Store.Press).Begin(who, "screen", ..#Command, rests.%ToJSON(), ..Stated(uid), .id), "the press record is written")
    Quit id
}

/// The outcome of the Confirm of the uid sent through the gate with the press record's id, as the area sends it. The gate's status
/// is asserted.
Method Confirm(uid As %String, id As %String) As OcuDocket.Flow.Outcome
{
    Set ^OcuDocket.Test("confirm", "uid") = uid
    Set command = $ClassMethod(..#Command, "%New")
    Set command.CandidateUid = uid, command.PressId = id
    Set sc = ##class(OcuDocket.Flow.Gate).Send(command, .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers")
    If '$IsObject($Get(outcome)) {
        Set outcome = ##class(OcuDocket.Flow.Outcome).%New()
        Set outcome.Outcome = "none"
    }
    Quit outcome
}

/// The lines of the subject's plan, as one text of their status: the line the plan deletes first, the one it deletes second and
/// the one its rule leaves out.
ClassMethod Lines(subject As %String = "all") As %String
{
    Set prefix = $ClassMethod(..#Fixture, "JobLinePrefix", subject)
    Quit ##class(OcuDocket.Test.Flow.ApproveTest).Canon("PurchaseOrderLine", prefix _ "-lot-1") _ "|" _ ##class(OcuDocket.Test.Flow.ApproveTest).Canon("PurchaseOrderLine", prefix _ "-lot-2") _ "|" _ ##class(OcuDocket.Test.Flow.ApproveTest).Canon("PurchaseOrderLine", prefix _ "-lot-left")
}

/// The effect text of the test job's entry: the stated line in words, with the arrow.
ClassMethod EffectText() As %String
{
    Quit "Expired stock: 8 lots " _ $Char(8594) _ " 1 lot."
}

/// Asserts that a refused Confirm wrote nothing: refused with the code, no entry, and the version where it was.
Method AssertRefused(outcome As OcuDocket.Flow.Outcome, code As %String, entries As %Integer, number As %Integer, label As %String)
{
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "refused|" _ code _ "|0", label _ ": refused with " _ code _ " and changed 0")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Entries(), entries, label _ ": nothing was logged")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, label _ ": the state version did not move")
}

Method TestAConfirmedJobIsAppliedLoggedConfirmedAndTheVersionMoves()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Job()
    Set id = ..Press(..Amount())
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Do $$$AssertEquals(..Lines(), "open|open|open", "the lines are as the test made them")
    Set ^OcuDocket.Test("confirm", "figuresMove") = 1
    Set outcome = ..Confirm(uid, id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "applied||1", "the Confirm is applied, with no code and changed 1")
    Do $$$AssertEquals(..Lines(), "absent|absent|open", "the plan was applied: its two lines are deleted and the left-out line is untouched")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Row(uid).state, "confirmed", "the candidate is confirmed")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Entries(), entries + 1, "one entry was written")
    Set entry = ##class(OcuDocket.Test.Flow.ApproveTest).Newest()
    Do $$$AssertEquals(entry.result _ "|" _ entry.who _ "|" _ entry.channel, "done|Zz Confirm Sam|screen", "a done entry of the press's who and channel")
    Do $$$AssertEquals(entry.%GetTypeOf("decision"), "null", "it names no decision, so no copy was made")
    Do $$$AssertEquals(entry.title _ "|" _ entry.choice, "Remove expired stock|Confirmed: 7 lots", "its title and its choice, from the kind's catalog")
    Do $$$AssertEquals(entry.effect, ..EffectText(), "its effect is the stated line in words")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(entry.figures.%ToJSON(), press.StatedEffect, "its figures are the press's stated lines")
    Do $$$AssertEquals(entry.figures.%Size(), 1, "and there is one")
    Do $$$AssertEquals(entry.record.%ToJSON(), "{""removed"":[""zz-test-lot-1"",""zz-test-lot-2""]}", "its record is the plan's record")
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Code, "applied|", "the press record is ended applied")
    Do $$$AssertEquals(press.LogEntry _ "|" _ press.Sentence, entry.id _ "|You confirmed ""Remove expired stock"".", "and holds the entry and the sentence")
    Do $$$AssertEquals(press.StatedEffect, ..Stated(uid), "the stated effect is as the area wrote it")
    Do $$$AssertEquals(press.Moved, "[{""id"":""zz-k1"",""figure"":{""text"":""t2"",""value"":""v2""}}]", "the figures that moved are the KPI whose value changed, with its figure after")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once")
    Do $$$AssertEquals(press.StateVersion, ##class(OcuDocket.Core.StateVersion).Current(), "and the record holds the version it moved to")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ActionApplied(), 1, "an action is recorded as applied")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(base, "OcuDocket.Flow.Reconcile") >= 1, "a reconcile was queued")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(base, "OcuDocket.Flow.CompleteCall"), 0, "and no call that takes a decision was made")
}

Method TestTheCandidateIsConfirmedAndTheEntryWrittenBeforeTheOneRecompute()
{
    If '..Guard() Quit
    Do ..Job()
    Set id = ..Press(..Amount())
    Set entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set outcome = ..Confirm(..#Uid, id)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the Confirm is applied")
    Do $$$AssertEquals($Get(^OcuDocket.Test("confirm", "stateAtRecompute")), "confirmed", "the candidate was confirmed when the recompute ran")
    Do $$$AssertEquals($Get(^OcuDocket.Test("confirm", "entriesAtRecompute")), entries + 1, "and the entry was written")
}

Method TestAJobThatStatesNoEffectLogsTheAnswerSentenceAsItsEffect()
{
    If '..Guard() Quit
    Set item = $ClassMethod(..#Fixture, "JobItem")
    Do item.%Remove("effect")
    Do ..Job("open", 1, ..#Uid, 1, item)
    Set id = ..Press(..Amount())
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(id).StatedEffect, "[]", "the press states no effect")
    Set outcome = ..Confirm(..#Uid, id)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the Confirm is applied")
    Set entry = ##class(OcuDocket.Test.Flow.ApproveTest).Newest()
    Do $$$AssertEquals(entry.effect _ "|" _ entry.figures.%Size(), "You confirmed ""Remove expired stock"".|0", "the entry's effect is the answer sentence and it holds no figures")
}

Method TestTheFiguresThatMovedAreWorkedFromTheReadBeforeAndTheReadAfterTheApply()
{
    If '..Guard() Quit
    Do ..Job()
    Set id = ..Press(..Amount())
    Set ^OcuDocket.Test("confirm", "figuresMove") = 1
    Set outcome = ..Confirm(..#Uid, id)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the Confirm is applied")
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(id).Moved, "[{""id"":""zz-k1"",""figure"":{""text"":""t2"",""value"":""v2""}}]", "moved holds the KPI whose value changed, with its figure after")
    Do $$$AssertEquals($Get(^OcuDocket.Test("confirm", "moves")), 2, "the figures were read twice: before and after")
    Do $$$AssertEquals($Get(^OcuDocket.Test("confirm", "readsAtExecute")), 1, "one read (the one before) was made when the executor ran")
    Do $$$AssertEquals($Get(^OcuDocket.Test("confirm", "readsAtRecompute")), 1, "still only that read was made when the recompute ran: the read after follows the recompute")
}

Method TestARecheckThatFailsRefusesTheConfirmAndLeavesTheJobOpenWithNothingWritten()
{
    If '..Guard() Quit
    Set cases = $ListBuild("amount", "unlisted", "gone", "gonenull", "noplan")
    For index = 1:1:$ListLength(cases) {
        Set case = $List(cases, index)
        Do ..Clean()
        Do $ClassMethod(..#Fixture, "MakeJobRows", "zz-break1")
        Set subject = $Select((case = "gone") || (case = "gonenull"): "zz-gone1", 1: "all")
        Set uid = "zz-test-job__" _ subject
        // gonenull: the plug-in no longer returns a job whose amount is null and shown as null, so that only the plug-in's answer
        // (not a differing amount) refuses it.
        Set item = ""
        If case = "gonenull" {
            Set item = $ClassMethod(..#Fixture, "JobItem")
            Do item.%Set("amount", "", "null")
        }
        Do ..Job("open", (case '= "unlisted"), uid, (case '= "noplan"), item)
        Set id = ..Press($Select(case = "amount": "1.00", case = "gonenull": "", 1: ..Amount()), "Zz Confirm Sam", uid)
        Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
        Set outcome = ..Confirm(uid, id)
        Do ..AssertRefused(outcome, "not-open", entries, number, case)
        Do $$$AssertEquals(..Lines(), "open|open|open", case _ ": nothing was applied")
        Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), "", case _ ": the executor was not called")
        Set row = ##class(OcuDocket.Test.Flow.ApproveTest).Row(uid)
        Do $$$AssertEquals(row.state _ "|" _ row.cause, "open|", case _ ": the job is still open, with no cause")
        Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
        Do $$$AssertEquals(press.Outcome _ "|" _ press.Code _ "|" _ press.LogEntry, "refused|not-open|", case _ ": the press is ended refused and holds no entry")
    }
}

Method TestAJobThatIsNotOpenOrIsNotAJobOrIsUnknownIsRefusedAndNothingIsWritten()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    For state = "confirmed", "failed", "withdrawn" {
        Do ..Clean()
        Do ..Job(state)
        Set id = ..Press(..Amount())
        Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
        Set outcome = ..Confirm(uid, id)
        Do ..AssertRefused(outcome, "not-open", entries, number, state)
        Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Row(uid).state, state, state _ ": the job is as it was")
        Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
        Do $$$AssertEquals(press.Outcome _ "|" _ press.Code, "refused|not-open", state _ ": the press is ended refused")
    }
    Do ..Clean()
    Set decision = $Parameter(..#Fixture, "Uid")
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "Record", decision), "a decision is stored")
    Set id = ..Press("", "Zz Confirm Sam", decision)
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set outcome = ..Confirm(decision, id)
    Do ..AssertRefused(outcome, "not-open", entries, number, "a decision's uid")
    Do ..Clean()
    Set nobody = "zz-test-job__zz-nobody"
    Set id = ..Press(..Amount(), "Zz Confirm Sam", nobody)
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set outcome = ..Confirm(nobody, id)
    Do ..AssertRefused(outcome, "not-found", entries, number, "an unknown uid")
}

/// While the instance is not ready (its ready marker is held away, as StripAreaTest and ChangesTest do), the change item does not
/// run a Confirm: Confirm is no install-time command (InstallOrder 0), so Changes.Admits refuses it with not-ready. The job's plug-in
/// is planted, so a Confirm that ran would be applied: nothing is applied or logged, the job stays open and the record is ended
/// refused.
Method TestAConfirmWhileTheInstanceIsNotReadyIsNotRunAndNothingIsApplied()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Job()
    Set id = ..Press(..Amount())
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set folder = ##class(OcuDocket.Core.SavedCopy).Folder(), ready = folder _ "ready", held = folder _ "ready-held-by-test"
    Set moved = ##class(%File).Rename(ready, held)
    Do $$$AssertTrue(moved, "the stack's ready marker is held away")
    If 'moved Quit
    Set outcome = ""
    Try {
        Set outcome = ..Confirm(uid, id)
    } Catch exception {
        Do $$$AssertEquals(exception.DisplayString(), "", "the Confirm is sent without an error")
    }
    Do ##class(%File).Rename(held, ready)
    Do $$$AssertTrue(##class(%File).Exists(ready), "the ready marker is back")
    If '$IsObject(outcome) Quit
    Do ..AssertRefused(outcome, "not-ready", entries, number, "not ready")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), "", "the executor was not called")
    Do $$$AssertEquals(..Lines(), "open|open|open", "no line changed")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Row(uid).state, "open", "the job is still open")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Code, "refused|not-ready", "the press is ended refused with not-ready")
}

Method TestAFailureInTheMiddleOfThePlanPutsEveryRowBackAndKeepsTheFailedEntry()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Job()
    Set id = ..Press(..Amount())
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set ^OcuDocket.Test("executor", "fail", 2) = ""
    Set outcome = ..Confirm(uid, id)
    Kill ^OcuDocket.Test("executor", "fail")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "failed||1", "the Confirm failed with no code and changed 1")
    Do $$$AssertEquals(..Lines(), "open|open|open", "every row is as before: the line deleted was put back")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")) >= 3, 1, "the executor made its calls and the put-back call")
    Set row = ##class(OcuDocket.Test.Flow.ApproveTest).Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the job is failed, with the cause action")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Entries(), entries + 1, "the failed entry is there after the command (kept: there is no transaction)")
    Set entry = ##class(OcuDocket.Test.Flow.ApproveTest).Newest()
    Do $$$AssertEquals(entry.result _ "|" _ entry.effect _ "|" _ entry.%GetTypeOf("decision"), "failed|The action failed. Nothing was changed.|null", "it says the action failed and nothing was changed, and names no decision")
    Do $$$AssertEquals(entry.title _ "|" _ entry.choice, "Remove expired stock|Confirmed: 7 lots", "with the job's title and choice")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.LogEntry _ "|" _ press.Sentence _ "|" _ press.Moved, "failed|" _ entry.id _ "|" _ ##class(OcuDocket.Text.Renderer).Render("items.failed.job-action") _ "|[]", "the press is failed with the entry, the job's failure sentence and no figures")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangesStopped(), 0, "changes are not stopped")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ActionApplied(), 0, "and no action is recorded as applied")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(base, "OcuDocket.Flow.Reconcile") >= 1, "a reconcile was queued")
    // A second press on the same job is refused: it is failed.
    Set second = ..Press(..Amount())
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set outcome = ..Confirm(uid, second)
    Do ..AssertRefused(outcome, "not-open", entries, number, "second")
}

Method TestAPutBackThatFailsStopsChangesAndLogsThatItWasNotPutBack()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Job()
    Set id = ..Press(..Amount())
    Set ^OcuDocket.Test("executor", "fail", 2) = ""
    Set ^OcuDocket.Test("executor", "fail", 3) = ""
    Set outcome = ..Confirm(uid, id)
    Kill ^OcuDocket.Test("executor", "fail")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "failed|1", "the Confirm failed and changed 1")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangesStopped(), 1, "changes are stopped")
    Set entry = ##class(OcuDocket.Test.Flow.ApproveTest).Newest()
    Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "not-put-back|The action failed and could not be put back.", "the entry says it was not put back")
    Set row = ##class(OcuDocket.Test.Flow.ApproveTest).Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the job is failed, with the cause action")
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(id).Outcome, "failed", "the press is failed")
    // Every later press is refused while changes are stopped.
    Set later = "zz-test-job__zz-break1"
    Set second = ..Press(..Amount(), "Zz Confirm Sam", later)
    Set outcome = ..Confirm(later, second)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code, "refused|changes-stopped", "a later press is refused with changes-stopped")
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(second).Code, "changes-stopped", "and its press record says so")
}

Method TestAnEntryTheWriterWouldRefuseStopsTheConfirmBeforeAnyDataCall()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Job()
    Set id = ..Press(..Amount(), "Zz Confirm 12:30")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set outcome = ..Confirm(uid, id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "failed|1", "the Confirm failed and changed 1")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), "", "no data call was made")
    Do $$$AssertEquals(..Lines(), "open|open|open", "no row changed")
    Set row = ##class(OcuDocket.Test.Flow.ApproveTest).Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the job is failed, with the cause action")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Entries(), entries, "the failed entry was refused too (a clock time in who), so none was written")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.LogEntry, "failed|", "the press is failed and holds no entry")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved")
}

Method TestAnEntryThatNamesTheJobAsADecisionIsRefusedByTheWriter()
{
    If '..Guard() Quit
    Do ..Job()
    Set id = ..Press(..Amount())
    Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
    Set entry = ##class(OcuDocket.Flow.Action).EntryOf(press, "2026-12-11T10:00:00Z", "done", "", "Remove expired stock", "Confirmed: 7 lots", "Done.", [])
    Do $$$AssertEquals(entry.%IsDefined("decision"), 0, "an entry of no uid has no decision key")
    Do $$$AssertTrue(##class(OcuDocket.Flow.Action).Check(entry, $ClassMethod("OcuDocket.Test.Flow.ShapeTest", "Context"), .cause), "and the writer accepts it: " _ $Get(cause))
    Set named = ##class(OcuDocket.Flow.Action).EntryOf(press, "2026-12-11T10:00:00Z", "done", ..#Uid, "Remove expired stock", "Confirmed: 7 lots", "Done.", [])
    Do $$$AssertNotTrue(##class(OcuDocket.Flow.Action).Check(named, $ClassMethod("OcuDocket.Test.Flow.ShapeTest", "Context"), .cause), "one that names the job as its decision is refused: the writer would make a copy of a job")
}

Method TestChangesStoppedWhileTheCommandWasQueuedRefusesItAndWritesNothing()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Job()
    Set id = ..Press(..Amount())
    Set entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Do ##class(OcuDocket.Store.State).StopChanges()
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set outcome = ..Confirm(uid, id)
    Do ..AssertRefused(outcome, "changes-stopped", entries, number, "stopped")
    Do $$$AssertEquals(..Lines(), "open|open|open", "no row changed")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Row(uid).state, "open", "the job is still open")
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(id).Outcome _ "|" _ ##class(OcuDocket.Store.Press).%OpenId(id).Code, "refused|changes-stopped", "the press is ended refused")
}

Method TestARecomputeOrAKpiReadThatFailsAfterTheApplyLeavesTheOutcomeApplied()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Job()
    Set id = ..Press(..Amount())
    Set ^OcuDocket.Test("confirm", "recomputeFail") = 1
    Set ^OcuDocket.Test("confirm", "figuresFail") = 1
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set base = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set outcome = ..Confirm(uid, id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the Confirm stays applied")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(base, "OcuDocket.Flow.Reconcile") >= 1, "a reconcile is still queued when the recompute failed")
    Do $$$AssertEquals(..Lines(), "absent|absent|open", "the plan was applied")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Row(uid).state, "confirmed", "the job is confirmed")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Moved, "applied|[]", "the press is applied, and moved is empty because a KPI read failed")
    Do $$$AssertEquals(press.LogEntry, ##class(OcuDocket.Test.Flow.ApproveTest).Newest().id, "it holds the entry")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once")
}

/// A record the data API cannot read (an error other than not-found) takes the failed path: the failed entry, the job failed with
/// the cause action, the press failed with the failure sentence, and nothing applied.
Method TestARecordThatCannotBeReadFailsTheJobWithItsEntry()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Job()
    Set id = ..Press(..Amount())
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set ^OcuDocket.Test("confirm", "readFail") = 1
    Set outcome = ..Confirm(uid, id)
    Kill ^OcuDocket.Test("confirm", "readFail")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "failed|1", "the Confirm failed and changed 1")
    Do $$$AssertEquals(..Lines(), "open|open|open", "nothing was applied")
    Set row = ##class(OcuDocket.Test.Flow.ApproveTest).Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the job is failed, with the cause action")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Entries(), entries + 1, "one entry was written")
    Set entry = ##class(OcuDocket.Test.Flow.ApproveTest).Newest()
    Do $$$AssertEquals(entry.result _ "|" _ entry.effect, "failed|The action failed. Nothing was changed.", "a failed entry that says nothing was changed")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Sentence _ "|" _ press.LogEntry, "failed|" _ ##class(OcuDocket.Text.Renderer).Render("items.failed.job-action") _ "|" _ entry.id, "the press is failed with the failure sentence and holds the entry")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved")
}

/// E10 A-5: Log fails after the apply (the writer refuses the entry): the command goes on, the outcome is applied, the record holds
/// no log entry and the refusal is in the event log.
Method TestALogThatFailsAfterTheApplyLeavesTheOutcomeAppliedAndNoEntryOnTheRecord()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Job()
    Set id = ..Press(..Amount())
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set logMark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set ^OcuDocket.Test("confirm", "logFail") = 1
    Set outcome = ..Confirm(uid, id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "applied||1", "the Confirm is applied, with no code and changed 1")
    Do $$$AssertEquals(..Lines(), "absent|absent|open", "the plan was applied")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Row(uid).state, "confirmed", "the job is confirmed")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Entries(), entries, "no entry was written")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.LogEntry, "applied|", "the press is applied and holds no log entry")
    Do $$$AssertEquals(press.Sentence, "You confirmed ""Remove expired stock"".", "its sentence is filled")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(logMark, "was not written") > 0, "the refusal is in the event log")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once")
}

/// E10 A-5: Fill fails after the apply (the store refuses a sentence over its 1024 characters): the outcome is applied, the entry
/// was written, the record holds no sentence and the error is in the event log.
Method TestAFillThatFailsAfterTheApplyLeavesTheOutcomeAppliedAndNoSentenceOnTheRecord()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Job()
    Set id = ..Press(..Amount())
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set logMark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set ^OcuDocket.Test("confirm", "fillFail") = 1
    Set outcome = ..Confirm(uid, id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "applied||1", "the Confirm is applied, with no code and changed 1")
    Do $$$AssertEquals(..Lines(), "absent|absent|open", "the plan was applied")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Entries(), entries + 1, "the entry was written")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Sentence, "applied|", "the press is applied and holds no sentence")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(logMark, "was not filled") > 0, "the error is in the event log")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once")
}

/// The write that confirms the candidate fails after the apply (the writer refuses RecordConfirmed): the outcome stays applied,
/// the plan was applied, the entry was written, the candidate is not confirmed and the error is in the event log.
Method TestAConfirmWriteThatFailsAfterTheApplyLeavesTheOutcomeAppliedAndTheErrorInTheEventLog()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Job()
    Set id = ..Press(..Amount())
    Set entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set logMark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set ^OcuDocket.Test("writer", "fail") = 1
    Set outcome = ..Confirm(uid, id)
    Kill ^OcuDocket.Test("writer")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "applied||1", "the Confirm is applied, with no code and changed 1")
    Do $$$AssertEquals(..Lines(), "absent|absent|open", "the plan was applied")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Entries(), entries + 1, "the entry was written")
    Do $$$AssertNotEquals(##class(OcuDocket.Test.Flow.ApproveTest).Row(uid).state, "confirmed", "the job was not confirmed")
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(id).Outcome, "applied", "the press is applied")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(logMark, "The job " _ uid _ " was applied and could not be confirmed"), 1, "the error is in the event log once")
}

/// The executor refuses because changes were stopped after the command's own check: refused with changes-stopped, nothing
/// written, no line changed, the version where it was.
Method TestAnExecutorThatRefusesBecauseChangesStoppedRefusesTheConfirmAndWritesNothing()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Job()
    Set id = ..Press(..Amount())
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set ^OcuDocket.Test("confirm", "executorStops") = 1
    Set outcome = ..Confirm(uid, id)
    Do ..AssertRefused(outcome, "changes-stopped", entries, number, "executor")
    Do $$$AssertEquals(..Lines(), "open|open|open", "no line changed")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Row(uid).state, "open", "the job is still open")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Code _ "|" _ press.LogEntry, "refused|changes-stopped|", "the press is ended refused with changes-stopped and holds no entry")
}

/// F-9: a reason that holds the text of a coded error never becomes the code of a failed press.
Method TestACodedReasonOnTheFailedPathLeavesTheCodeOfTheOutcomeAndTheRecordEmpty()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Job()
    Set id = ..Press(..Amount())
    Set ^OcuDocket.Test("confirm", "readCoded") = 1
    Set outcome = ..Confirm(uid, id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "failed||1", "the Confirm failed, with no code and changed 1")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Code, "failed|", "the press record is failed with no code")
    Set row = ##class(OcuDocket.Test.Flow.ApproveTest).Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the job is failed, with the cause action")
}

/// A press id that names no record is an error before anything is read or written: no entry, no line changed, the job open.
Method TestAPressIdThatNamesNoRecordFailsAndNothingIsWritten()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Job()
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set outcome = ..Confirm(uid, 987654321)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "failed||0", "the Confirm failed with no code and changed 0")
    Do $$$AssertEquals(..Lines(), "open|open|open", "no line changed")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Row(uid).state, "open", "the job is still open")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Entries(), entries, "nothing was logged")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "and the state version did not move")
}

/// A command whose press record already holds an outcome (a replayed command) is refused with not-open before anything is read or
/// written, and the ended record is left as it is.
Method TestACommandWhosePressRecordHasAnOutcomeIsRefusedAndTheRecordIsLeftAlone()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Job()
    Set id = ..Press(..Amount())
    Do $$$AssertStatusOK(##class(OcuDocket.Store.Press).End(id, "applied", ""), "the press record is ended applied")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set outcome = ..Confirm(uid, id)
    Do ..AssertRefused(outcome, "not-open", entries, number, "replayed")
    Do $$$AssertEquals(..Lines(), "open|open|open", "nothing was applied")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), "", "the executor was not called")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Row(uid).state, "open", "the job is still open")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Code _ "|" _ press.StateVersion, "applied||", "the ended record is as it was: not ended again, no version written")
}

/// A kind whose catalog lacks <kind>.job.confirmed has texts that cannot be worked: the Confirm takes the failed path before any
/// data call, as for an entry the writer would refuse.
Method TestATextThatCannotBeWorkedFailsTheJobBeforeAnyDataCall()
{
    If '..Guard() Quit
    Set uid = ..#Uid
    Do ..Job()
    Set id = ..Press(..Amount())
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ##class(OcuDocket.Test.Flow.ApproveTest).Entries()
    Set fixture = "OcuDocket.Test.Core.ClassFixture", catalog = $Parameter(..#Fixture, "JobCatalog")
    Set source = $ClassMethod(fixture, "Source", ..#Fixture, "JobCatalogSource", catalog, "", $Parameter(..#Fixture, "Step"))
    Set cut = $Replace(source, """zz-test-job.job.confirmed""", """zz-test-job.job.confirmedx""")
    Do $$$AssertNotEquals(cut, source, "the key of the choice is renamed in the catalog's source")
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", catalog, cut), "the kind's catalog is loaded without its confirmed key")
    Set outcome = ..Confirm(uid, id)
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "LoadJobCatalog"), "the kind's catalog is put back")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "failed|1", "the Confirm failed and changed 1")
    Do $$$AssertEquals($Get(^OcuDocket.Test("executor", "calls")), "", "the executor was not called: no data call was made")
    Do $$$AssertEquals(..Lines(), "open|open|open", "no row changed")
    Set row = ##class(OcuDocket.Test.Flow.ApproveTest).Row(uid)
    Do $$$AssertEquals(row.state _ "|" _ row.cause, "failed|action", "the job is failed, with the cause action")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Entries(), entries + 1, "one entry was written")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Sentence _ "|" _ press.Moved, "failed|" _ ##class(OcuDocket.Text.Renderer).Render("items.failed.job-action") _ "|[]", "the press is failed with the job's failure sentence and no figures")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved")
}

/// A job with no amount is pressed with an amountShown of null: null against null holds, so the Confirm is applied.
Method TestAJobWithNoAmountIsAppliedWhenTheAmountShownIsNull()
{
    If '..Guard() Quit
    Set subject = "zz-noamount1", uid = "zz-test-job__" _ subject
    Do $$$AssertStatusOK($ClassMethod(..#Fixture, "MakeJobRows", subject), "the lines of the plan are made")
    Set item = $ClassMethod(..#Fixture, "JobItem")
    Do item.%Set("amount", "", "null")
    Do ..Job("open", 1, uid, 1, item)
    Set id = ..Press("", "Zz Confirm Sam", uid)
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(id).RestsOn, "{""uid"":""" _ uid _ """,""amountShown"":null}", "the press rests on a null amount shown")
    Do $$$AssertEquals(..Lines(subject), "open|open|open", "the lines are as the test made them")
    Set outcome = ..Confirm(uid, id)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "applied||1", "the Confirm is applied")
    Do $$$AssertEquals(..Lines(subject), "absent|absent|open", "the plan was applied and the left-out line is untouched")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Row(uid).state, "confirmed", "the job is confirmed")
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(id).Outcome, "applied", "the press is ended applied")
}

/// The candidate writer confirms only an open record: Confirm relies on it (CandidateWriter.RecordConfirmed).
Method TestTheWriterConfirmsOnlyAnOpenRecord()
{
    If '..Guard() Quit
    Set uid = ..#Uid, object = $Parameter("OcuDocket.Ops.OcuCandidateObject", "ObjectName")
    Do ..Job("failed")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordConfirmed(object, uid, .written), "a failed record is left as it is without an error")
    Do $$$AssertEquals(written, 0, "written is 0")
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.ApproveTest).Row(uid).state, "failed", "and the record is still failed")
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.CandidateWriter).RecordConfirmed(object, "zz-test-job__zz-test-none", .written), "an unknown uid is left alone without an error")
    Do $$$AssertEquals(written, 0, "written is 0 for it too")
}

/// DW-599: the wait of Rest does not depend on the product's minute task. With the task held, the job KPI's issues are cleared (an
/// open issue the product still holds would list a new record at once, with no wait), and the records that the next recompute
/// writes are listed by Rest alone, which runs the product's status check itself. The task is released in every path.
Method TestRestListsTheWaitingRecordsWithTheProductsMinuteTaskHeld()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.MinuteTask).Hold(), "the product's minute task is held")
    Do $$$AssertTrue(##class(OcuDocket.Test.Product.MinuteTask).Held(), "and the task manager reads it as suspended")
    Try {
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ClearIssues($Parameter(..#Fixture, "JobKpiName"))
        Set began = ##class(OcuDocket.Core.Clock).Ticks()
        Set sc = ..Rest(.reconciles)
        Do $$$LogMessage("rest_seconds=" _ (##class(OcuDocket.Core.Clock).Ticks() - began) _ " reconciles=" _ reconciles)
        Do $$$AssertStatusOK(sc, "Rest lists every waiting record")
        Do $$$AssertEquals(..Waiting(), 0, "and no record of the head objects is waiting")
        Do $$$AssertTrue(reconciles > 1, "Rest had records to wait for after its first reconcile (" _ reconciles _ " reconciles)")
    } Catch exception {
        Do $$$AssertStatusOK(exception.AsStatus(), "the test ran without an error")
    }
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.MinuteTask).Release(), "the product's minute task is released")
    Do $$$AssertNotTrue(##class(OcuDocket.Test.Product.MinuteTask).Held(), "and the task manager reads it as running")
}

/// The give-up error of Rest names the records that still wait (Giving): with the product's minute task held and the job KPI's
/// issues cleared, Rest with one reconcile gives up while the job's records wait for their analyses, and its error names them as
/// <uid> issue <issueUid> <status of the issue>/<status of its analysis>; Rest then lists them, so that nothing is left waiting.
/// The task is released in every path.
Method TestTheErrorOfRestNamesTheRecordsThatStillWait()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.MinuteTask).Hold(), "the product's minute task is held")
    Do $$$AssertTrue(##class(OcuDocket.Test.Product.MinuteTask).Held(), "and the task manager reads it as suspended")
    Try {
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).ClearIssues($Parameter(..#Fixture, "JobKpiName"))
        Set sc = ..Rest(.reconciles, 1)
        Set text = $System.Status.GetErrorText(sc)
        Do $$$AssertStatusNotOK(sc, "Rest with one reconcile gives up while the job's records wait for their analyses")
        Do $$$AssertTrue(text [ "still wait to be listed after 1 reconciles: ", "its error says how many reconciles it sent: " _ text)
        Do $$$AssertTrue(text [ "zz-test-job__", "and names a waiting job record: " _ text)
        Do $$$AssertTrue(text [ " open/", "with the issue the record holds, the issue's status and its analysis's: " _ text)
        Do $$$AssertStatusOK(..Rest(), "Rest then lists every waiting record")
        Do $$$AssertEquals(..Giving(), "", "and Giving names none")
    } Catch exception {
        Do $$$AssertStatusOK(exception.AsStatus(), "the test ran without an error")
    }
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.MinuteTask).Release(), "the product's minute task is released")
}

}
