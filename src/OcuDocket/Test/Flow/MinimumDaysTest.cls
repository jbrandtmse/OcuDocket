/// Pins the minimum-days command (OcuDocket.Flow.MinimumDays, AD-10, AD-11) through the gate and the change item on an installed
/// instance of a stack. Before the tests it switches steps 0, 1 and 2a on and runs the declarations, so that a step 0 install, as
/// the tier's stack is, holds what the recompute of those steps needs (CandidateKpiFixture.LoadHeads, which also waits until the
/// recorded storm warning is listed), and brings the instance to rest (Quiet: the weather item stopped, one recompute and its
/// reconciles processed, the state version standing still). The command is a subclass of MinimumDays whose Executor parameter is
/// the fault seam OcuDocket.Test.Flow.ExecutorFixture, and whose other seams act on a node of ^OcuDocket.Test("minimumDays"):
/// "figuresFail" fails its KPI read; "recomputeFail" fails its Recompute, which the real Action.RecomputeAfter calls, before it
/// builds anything; "recomputeFailAfterBuild" fails it after the real recompute built the cubes; and "queueFail" makes its
/// Recompute answer OK without recomputing or queuing, and fails its QueueReconcile, which replaces Action.QueueReconcile (the
/// call RecomputeAfter makes whenever the recompute queued none), so that Action's own line for a queue that failed is not
/// logged. Each test writes the press record that the settings area would have written, sends the command, and asserts what the
/// data API, the decision log, the press record, the state version and the press counters hold: a change 21 to 14 (the effect,
/// the figures that moved, the three texts of the entry, the version, the counted press, the recorded action, a queued
/// reconcile, and the KPI of the 14-day figure of the reference file), the way back to 21, a stale old value, a press found with
/// changes stopped, a set that fails (the setting is put back, the entry is served as Not done, and the settings area answers it
/// as failed), a KPI read that fails, a recompute that fails before or after its build, or a reconcile that is not queued (the
/// minimum days alone are stated, no figure moved, and the change stays applied and moves the state version), and an invalid
/// value (negative, past the last date, or a whole number outside 21, 14, 7 and 0 such as 10, 30 and 1, each refused with nothing
/// written and the shippable stock as it was). The date bound of Valid is pinned with values in the four. A change to 7, then 0,
/// then back to 21 through the area is answered applied, and each time the list of settings marks exactly that value current.
/// Valid takes the four only as plain text (a text with a fraction of zero, a leading zero, a sign, a space, an exponent or a
/// hexadecimal is refused); a JSON body's number reaches Valid as its value, so the area takes 7.0 as 7.
/// The press helper's own call is pinned once (the answer's sentence), and the press record that the settings area writes
/// is read back once. STACK ONLY, NEVER A DEVELOPMENT SLOT: it changes the minimum days of the install, writes press records,
/// entries and journal rows, sends recomputes, and deletes the records, issues and analyses of every candidate kind. The minimum
/// days are put back through the executor and read back, the cubes are built again, the decisions that the presses at 21 raised
/// are taken away (ShippingRuleCase.ClearRaised), ^OcuDocket.State, the install's record (CandidateKpiFixture.UnloadHeads)
/// and then the weather item are put back, and the class's command is removed when the class ends. It prints minimum_days_seconds=
/// (the seconds of the press helper's change from 21 to 14).
Class OcuDocket.Test.Flow.MinimumDaysTest Extends %UnitTest.TestCase
{

/// The fixture whose LoadHeads switches steps 0, 1 and 2a on and runs the declarations.
Parameter Heads = "OcuDocket.Test.Product.CandidateKpiFixture";

/// The command of the tests: MinimumDays with the executor's fault seam.
Parameter Command = "OcuDocket.Test.Flow.ZzMinimumDaysCommand";

/// The name the press records of the tests carry.
Parameter Who = "Zz MinimumDays Sam";

/// The id of the shippable-stock KPI and the engine's figure name of its units at 14 days.
Parameter Kpi = "OcuShippableUnits";

Parameter Units14 = "stock.shippable.14.units";

Parameter Setting = "minimum-days";

XData CommandSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.MinimumDays
    {
    Parameter Step = "@STEP@";
    Parameter Executor = "OcuDocket.Test.Flow.ExecutorFixture";
    ClassMethod Figures(context As OcuDocket.Core.Context, Output figures As %DynamicObject) As %Status
    {
        If $Data(^OcuDocket.Test("minimumDays", "figuresFail")) {
            Set figures = {}
            Quit $$$ERROR($$$GeneralError, "The KPI read is made to fail.")
        }
        Quit ##super(context, .figures)
    }
    ClassMethod Recompute(context As OcuDocket.Core.Context, Output queued As %Boolean) As %Status
    {
        Set queued = 0
        If $Get(^OcuDocket.Test("minimumDays", "recomputeFail")) Quit $$$ERROR($$$GeneralError, "The recompute is made to fail.")
        If $Get(^OcuDocket.Test("minimumDays", "queueFail")) Quit $$$OK
        Set sc = ##super(context, .queued)
        If $Get(^OcuDocket.Test("minimumDays", "recomputeFailAfterBuild")) Quit $$$ERROR($$$GeneralError, "The recompute is made to fail after its build.")
        Quit sc
    }
    ClassMethod QueueReconcile() As %Status
    {
        If $Get(^OcuDocket.Test("minimumDays", "queueFail")) Quit $$$ERROR($$$GeneralError, "The reconcile queue is made to fail.")
        Quit ##super()
    }
    }
}

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

/// Whether the class switched the steps on (LoadHeads) and saved the instance state, so that OnAfterAllTests puts them back.
Property Stepped As %Boolean [ InitialExpression = 0 ];

/// Whether the weather item ran before Quiet stopped it.
Property WeatherRan As %Boolean [ InitialExpression = 0 ];

/// The minimum days of the install before the class, as text.
Property Original As %String;

/// The newest message header before the class started: the reconciles after it were queued by the class.
Property Mark As %Integer;

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0, ..Stepped = 0, ..WeatherRan = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Kill ^||MinimumDaysStateSaved
    Merge ^||MinimumDaysStateSaved = ^OcuDocket.State
    Set ..Original = ..Minimum()
    Set ..Mark = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set ..Stepped = 1
    Set sc = $ClassMethod(..#Heads, "LoadHeads")
    If $$$ISOK(sc) {
        Set fixture = "OcuDocket.Test.Core.ClassFixture"
        Set sc = $ClassMethod(fixture, "Create", ..#Command, $ClassMethod(fixture, "Source", $ClassName(), "CommandSource", ..#Command, "", "2a"))
    }
    If $$$ISOK(sc) {
        Set sc = ..Quiet(.ran)
        Set ..WeatherRan = ran
    }
    If $$$ISERR(sc) {
        Do ..OnAfterAllTests()
        Quit sc
    }
    Set ..Ready = 1
    Quit $$$OK
}

/// Brings the instance to rest for a class that counts the moves of the state version. It stops the weather item, whose feed
/// commands move the version (OcuDocket.Test.Api.FeedsTest.StopWeather; ran is whether it ran, for Wake). With prime it then sends
/// one recompute through the gate and waits until the reconciles queued after it are processed (RecomputeTest.Settle), so that the
/// first recompute of steps just switched on moves nothing inside a test. Last it waits until the version stands still (Settle).
ClassMethod Quiet(Output ran As %Boolean, prime As %Boolean = 1) As %Status
{
    Set ran = 0
    Set sc = ##class(OcuDocket.Test.Api.FeedsTest).StopWeather(.ran)
    If $$$ISERR(sc) Quit sc
    If prime {
        Set mark = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
        Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120)
        If $$$ISERR(sc) Quit sc
        Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(mark)
    }
    Quit ..Settle()
}

/// Starts the weather item again when Quiet stopped it (ran is Quiet's).
ClassMethod Wake(ran As %Boolean) As %Status
{
    Quit ##class(OcuDocket.Test.Api.FeedsTest).StartAgain(ran)
}

/// Waits until the state version has stood still for 3 seconds, at most 30. The status is an error when it did not.
ClassMethod Settle() As %Status
{
    Set last = ##class(OcuDocket.Store.State).ChangeNumber(), still = 0
    For poll = 1:1:30 {
        Hang 1
        Set now = ##class(OcuDocket.Store.State).ChangeNumber()
        Set still = $Select(now = last: still + 1, 1: 0), last = now
        If still >= 3 Quit
    }
    Quit $Select(still >= 3: $$$OK, 1: $$$ERROR($$$GeneralError, "The state version did not stand still for 3 seconds within 30 seconds."))
}

/// Puts the minimum days back through the executor and reads them back, then takes away the decisions that the presses at 21 raised
/// (the shipping rule, the pack-first list and the remove-expired-stock job), with their issues and analyses
/// (ShippingRuleCase.ClearRaised: an analysis left waiting stops the analysis item from being restarted by a later class), then
/// the class's records, command and instance state, the install's record (UnloadHeads) and last the weather item, whose first
/// attempt recomputes at once and so runs on the install's own steps. The status is an error when the minimum days did not read
/// back or a decision could not be cleared quietly (ClearRaised gave up).
Method OnAfterAllTests() As %Status
{
    Set sc = $$$OK
    If ..Ready && (..Original '= "") && (..Original '= "?") {
        Do ..Put(..Original)
        Set back = ..Minimum()
        If back '= ..Original Set sc = $$$ERROR($$$GeneralError, "The minimum days read " _ back _ " after the class put back " _ ..Original _ ".")
        Set sc = $$$ADDSC(sc, ##class(OcuDocket.Test.Api.ShippingRuleCase).ClearRaised(+..Mark))
    }
    Set ..Ready = 0
    If ..Stepped {
        Set ..Stepped = 0
        Do ..TearDown()
        Do $ClassMethod(..#Heads, "UnloadHeads")
        Set sc = $$$ADDSC(sc, ..Wake(..WeatherRan))
    }
    Quit sc
}

/// Removes the command class, the records of the tests and the fault seams, and puts the instance state back.
ClassMethod TearDown()
{
    Do ..Clean()
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Command)
    Kill ^OcuDocket.State
    Merge ^OcuDocket.State = ^||MinimumDaysStateSaved
    Kill ^||MinimumDaysStateSaved, ^OcuDocket.Test
}

/// Each test starts at 21 days with no press counted and no fault set.
Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready {
        Do ..Clean()
        If ..Minimum() '= 21 Do ..Put(21)
    }
    Quit $$$OK
}

/// Each test ends at 21 days again and removes what it wrote.
Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready {
        Kill ^OcuDocket.State("changesStopped")
        If ..Minimum() '= 21 Do ..Put(21)
        Do ..Clean()
    }
    Quit $$$OK
}

/// Removes the press records, the log entries and the journal rows of the tests, the fault seams, and the counters of the presses.
ClassMethod Clean()
{
    Kill ^OcuDocket.Test
    Kill ^OcuDocket.State("changesStopped"), ^OcuDocket.State("firstPressAt"), ^OcuDocket.State("latestPressAt"), ^OcuDocket.State("actionApplied")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Command = ?", ..#Command)
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Command = ?", "OcuDocket.Flow.MinimumDays")
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Journal WHERE Uid = ?", ..#Setting)
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID FROM OcuDocket_Store.DecisionLog WHERE Who = ? OR Title = ?", ..#Who, "Minimum days")
    While result.%Next() {
        Do ##class(OcuDocket.Store.DecisionLog).%DeleteId(result.%GetData(1))
    }
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it with steps 0, 1 and 2a")
}

/// The minimum days as the product's data API holds them (read back, #50), or "?" when they cannot be read.
ClassMethod Minimum() As %String
{
    Set sc = ##class(OcuDocket.Product.DataApi).Get(##class(OcuDocket.Product.DataApi).PathOf("OcuSetting"), ..#Setting, .record)
    Quit $Select($$$ISOK(sc): record.%Get("settingValue"), 1: "?")
}

/// Sets the minimum days through the executor as a one-row set plan and sends one recompute through the gate, so that the figures
/// follow. It answers the executor's result and the recompute's outcome as <result>|<outcome>.
ClassMethod Put(days As %String) As %String
{
    Set plan = {"operations": [{"op": "set", "object": "OcuSetting", "uid": (..#Setting), "values": {"settingValue": (days _ "")}}]}
    Do ##class(OcuDocket.Flow.Executor).Apply(plan, ##class(OcuDocket.Core.Clock).Now(), .result, .cause)
    Set sc = ##class(OcuDocket.Flow.Gate).Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120)
    Quit result _ "|" _ $Select($$$ISOK(sc) && $IsObject($Get(outcome)): outcome.Outcome, 1: "no outcome")
}

/// The raw value of the shippable-stock KPI as the reader gives it.
ClassMethod Units() As %String
{
    Quit ##class(OcuDocket.Test.BI.Reference).Raw(..#Kpi)
}

/// The line that the settings area states for a change, as an array's text.
ClassMethod Stated(old As %Integer, new As %Integer) As %String
{
    Set setting = "OcuDocket.Ops.MinimumDaysSetting"
    Set line = {"name": ($ClassMethod(setting, "Say", ".name")), "before": {"text": ($ClassMethod(setting, "Shown", old)), "value": (old _ "")}, "after": {"text": ($ClassMethod(setting, "Shown", new)), "value": (new _ "")}}
    Quit [(line)].%ToJSON()
}

/// Writes the press record that the area writes for a change, and returns its id.
Method Press(old As %Integer, new As %Integer) As %String
{
    Do $$$AssertStatusOK(##class(OcuDocket.Store.Press).Begin(..#Who, "screen", ..#Command, {"oldValue": (old)}.%ToJSON(), ..Stated(old, new), .id), "the press record is written")
    Quit id
}

/// The command for the change, with the press record's id.
ClassMethod CommandOf(old As %Integer, new As %Integer, id As %String = "") As OcuDocket.Flow.Command
{
    Set command = $ClassMethod(..#Command, "%New")
    Set command.OldValue = old, command.NewValue = new, command.PressId = id
    Quit command
}

/// The outcome of the command sent through the gate. The gate's status is asserted.
Method Send(command As OcuDocket.Flow.Command) As OcuDocket.Flow.Outcome
{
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

/// The press record as it is now.
ClassMethod Record(id As %String) As OcuDocket.Store.Press
{
    Quit ##class(OcuDocket.Store.Press).%OpenId(id)
}

/// The sentence of a change of the minimum days with the shippable stock, as the catalog and the formatter write it.
ClassMethod Sentence(old As %Integer, new As %Integer, before As %String, after As %String) As %String
{
    Set arrow = " " _ $Char(8594) _ " "
    Quit "Minimum days: " _ old _ arrow _ new _ ". Shippable stock: " _ before _ " units" _ arrow _ after _ " units."
}

/// The figure of the KPI in the press record's moved figures, or an empty string.
ClassMethod MovedOf(press As OcuDocket.Store.Press) As %DynamicObject
{
    Set moved = {}.%FromJSON("{""m"":" _ press.Moved _ "}").m
    Set iterator = moved.%GetIterator()
    While iterator.%GetNext(.index, .one) {
        If one.id = ..#Kpi Quit
    }
    Quit $Select($IsObject($Get(one)) && (one.id = ..#Kpi): one.figure, 1: "")
}

/// Asserts that a refused command wrote nothing: the outcome, no entry, the setting as it was and the version.
Method AssertRefused(outcome As OcuDocket.Flow.Outcome, code As %String, entries As %Integer, number As %Integer, minimum As %String, label As %String)
{
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "refused|" _ code _ "|0", label _ ": refused with " _ code _ " and changed 0")
    Do $$$AssertEquals(..Entries(), entries, label _ ": nothing was logged")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, label _ ": the state version did not move")
    Do $$$AssertEquals(..Minimum(), minimum, label _ ": the minimum days are as they were")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), "", label _ ": the press is not counted")
}

Method TestAChangeTo14IsAppliedLoggedAndEveryFigureFollows()
{
    If '..Guard() Quit
    Do $$$AssertEquals(..Minimum(), "21", "the minimum days are 21")
    // The class's own setup recomputed at 21 and so raised Epic 13's shipping rule decision. The recompute of the change withdraws
    // it and the reconcile that follows closes its issue, which are changes of their own: the version is counted with none standing.
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Api.ShippingRuleCase).ClearDecision(+..Mark), "the shipping rule decision that the setup raised is cleared, so that nothing is withdrawn by the change")
    Do $$$AssertStatusOK(..Settle(), "and the state version stands still")
    Set before = ..Units()
    Set id = ..Press(21, 14)
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Set mark = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set outcome = ..Send(..CommandOf(21, 14, id))
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "applied||1", "the change is applied, with no code and changed 1")
    Do $$$AssertEquals(+$Get(^OcuDocket.Test("executor", "calls")) _ "|" _ $ListToString($Get(^OcuDocket.Test("executor", "calls", 1))), "1|set,minimum-days", "the setting was written by one executor call: a one-row set plan of minimum-days")
    Do $$$AssertEquals(..Minimum(), "14", "the setting reads 14 through the data API")
    Set after = ..Units()
    Do $$$AssertNotEquals(after, before, "the shippable stock moved")
    Set figures = ##class(OcuDocket.Test.BI.Reference).FileFigures(##class(OcuDocket.Core.Config).AsOf())
    If $IsObject(figures) && figures.%IsDefined(..#Units14) {
        Do $$$AssertEquals(after, +figures.%Get(..#Units14), "the KPI is the reference file's shippable stock at 14 days")
    } Else {
        Do $$$AssertSkipped("the install's dataset is not the supplied one, which holds the reference files")
    }
    Set sentence = ..Sentence(21, 14, ##class(OcuDocket.Text.Formatter).Number(before), ##class(OcuDocket.Text.Formatter).Number(after))
    Do $$$AssertEquals(..Entries(), entries + 1, "one entry was written")
    Set entry = ..Newest()
    Do $$$AssertEquals(entry.title _ "|" _ entry.choice _ "|" _ entry.effect, "Minimum days|Change to 14 days|" _ sentence, "the entry reads Minimum days, Change to 14 days and the sentence")
    Do $$$AssertEquals(entry.result _ "|" _ entry.who _ "|" _ entry.channel, "done|" _ ..#Who _ "|screen", "a done entry of the press's who and channel")
    Do $$$AssertEquals(entry.%GetTypeOf("decision"), "null", "it names no decision")
    Do $$$AssertEquals(entry.figures.%Size(), 2, "it holds the minimum days and the shippable stock")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Code, "applied|", "the press record is ended applied")
    Do $$$AssertEquals(press.LogEntry _ "|" _ press.Sentence, entry.id _ "|" _ sentence, "and holds the entry and the sentence")
    Set stated = {}.%FromJSON("{""m"":" _ press.StatedEffect _ "}").m
    Do $$$AssertEquals(stated.%Get(0).name _ "|" _ stated.%Get(0).before.text _ "|" _ stated.%Get(0).before.value _ "|" _ stated.%Get(0).after.text _ "|" _ stated.%Get(0).after.value, "Minimum days|21 days|21|14 days|14", "the stated effect is the minimum days from 21 to 14")
    Do $$$AssertEquals(entry.figures.%Get(0).before.text _ "|" _ entry.figures.%Get(0).after.text, "21 days|14 days", "the entry's first figure is that line")
    Do $$$AssertEquals(entry.figures.%Get(1).name _ "|" _ entry.figures.%Get(1).before.text _ "|" _ entry.figures.%Get(1).after.text, "Shippable stock|" _ ##class(OcuDocket.Text.Formatter).Number(before) _ " units|" _ ##class(OcuDocket.Text.Formatter).Number(after) _ " units", "and its second is the shippable stock")
    Set moved = ..MovedOf(press)
    Do $$$AssertTrue($IsObject(moved), "the shippable stock is among the figures that moved")
    If $IsObject(moved) Do $$$AssertEquals(moved.text _ "|" _ moved.value, ##class(OcuDocket.Text.Formatter).Number(after) _ "|" _ after, "with its new figure")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Flow.RecomputeTest).Settle(mark), "the reconcile that the recompute queued has run")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved once, with that reconcile run: it changed nothing")
    Do $$$AssertEquals(press.StateVersion, ##class(OcuDocket.Core.StateVersion).Current(), "and the record holds the version it moved to")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).LatestPressAt(), press.PressedAt, "the press is counted at its press time")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ActionApplied(), 1, "an action is recorded as applied")
    Do $$$AssertTrue(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(mark, "OcuDocket.Flow.Reconcile") >= 1, "a reconcile was queued")
    Set tile = ##class(OcuDocket.Test.BI.Reference).Tile(..#Kpi)
    Do $$$AssertEquals($Select($IsObject(tile): tile.setting, 1: ""), "Minimum days: 14", "the tile's line reads Minimum days: 14")
}

Method TestTheWayBackTo21IsAppliedAndTheKpiReadsAsBefore()
{
    If '..Guard() Quit
    Set start = ..Units()
    Do $$$AssertEquals(..Put(14), "done|applied", "the minimum days are set to 14 through the executor")
    Set middle = ..Units()
    Do $$$AssertNotEquals(middle, start, "the shippable stock moved")
    Set id = ..Press(14, 21)
    Set outcome = ..Send(..CommandOf(14, 21, id))
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|1", "the change back is applied")
    Do $$$AssertEquals(..Minimum(), "21", "the setting reads 21")
    Do $$$AssertEquals(..Units(), start, "and the KPI reads as before")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Sentence, ..Sentence(14, 21, ##class(OcuDocket.Text.Formatter).Number(middle), ##class(OcuDocket.Text.Formatter).Number(start)), "the sentence goes from 14 to 21")
    Do $$$AssertEquals(..Newest().choice, "Change to 21 days", "the entry reads Change to 21 days")
}

Method TestAStaleOldValueIsRefusedNotOpenAndWritesNothing()
{
    If '..Guard() Quit
    Do $$$AssertEquals(..Put(14), "done|applied", "the minimum days are 14")
    Set id = ..Press(21, 7)
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Kill ^OcuDocket.State("firstPressAt"), ^OcuDocket.State("latestPressAt")
    Set outcome = ..Send(..CommandOf(21, 7, id))
    Do ..AssertRefused(outcome, "not-open", entries, number, "14", "stale")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.Code, "refused|not-open", "the press record is ended refused")
}

Method TestChangesStoppedAfterTheRecordIsWrittenRefusesAndWritesNothing()
{
    If '..Guard() Quit
    Set id = ..Press(21, 14)
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Do ##class(OcuDocket.Store.State).StopChanges()
    Set outcome = ..Send(..CommandOf(21, 14, id))
    Kill ^OcuDocket.State("changesStopped")
    Do ..AssertRefused(outcome, "changes-stopped", entries, number, "21", "stopped")
    Do $$$AssertEquals(..Record(id).Outcome, "refused", "the press record is ended refused")
    Set id = ..Press(14, -1)
    Do ##class(OcuDocket.Store.State).StopChanges()
    Set outcome = ..Send(..CommandOf(14, -1, id))
    Kill ^OcuDocket.State("changesStopped")
    Do ..AssertRefused(outcome, "changes-stopped", entries, number, "21", "stopped, with a stale old value and an invalid new value")
}

Method TestAnInvalidNewValueIsRefusedAndWritesNothing()
{
    If '..Guard() Quit
    Set id = ..Press(21, -1)
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Set outcome = ..Send(..CommandOf(21, -1, id))
    Do ..AssertRefused(outcome, "invalid-minimum-days", entries, number, "21", "negative")
    Set id = ..Press(21, 9999999)
    Set outcome = ..Send(..CommandOf(21, 9999999, id))
    Do ..AssertRefused(outcome, "invalid-minimum-days", entries, number, "21", "past the last date")
    Set units = ..Units()
    Do $$$AssertNotEquals(units, "?", "the shippable stock can be read, so that the comparisons below can fail")
    For value = 10, 30, 1 {
        Set id = ..Press(21, value)
        Set outcome = ..Send(..CommandOf(21, value, id))
        Do ..AssertRefused(outcome, "invalid-minimum-days", entries, number, "21", value _ ", a whole number outside the four")
        Do $$$AssertEquals(..Units(), units, value _ ": the shippable stock is as it was")
        Do $$$AssertEquals(..Record(id).Outcome, "refused", value _ ": the press record is ended refused")
    }
    For value = 21, 14, 7, 0 {
        Do $$$AssertTrue(##class(OcuDocket.Flow.MinimumDays).Valid(value, ##class(OcuDocket.Core.Context).Recorded()), value _ " is one of the four")
    }
    For value = 10, 30, 1, 22, "07" {
        Do $$$AssertNotTrue(##class(OcuDocket.Flow.MinimumDays).Valid(value, ##class(OcuDocket.Core.Context).Recorded()), value _ " is not")
    }
    Do $$$AssertTrue(##class(OcuDocket.Flow.MinimumDays).Valid(0, ##class(OcuDocket.Core.Context).Recorded()), "0 is a value")
    Do $$$AssertNotTrue(##class(OcuDocket.Flow.MinimumDays).Valid("", ##class(OcuDocket.Core.Context).Recorded()), "an empty value is not")
    Do $$$AssertNotTrue(##class(OcuDocket.Flow.MinimumDays).Valid("1.5", ##class(OcuDocket.Core.Context).Recorded()), "a fraction is not")
}

/// The text spellings of a value that Valid takes: only 21, 14, 7 and 0 written plainly. A text that is one of them in another
/// spelling (a fraction of zero, a leading zero or plus sign, a space, an exponent, a hexadecimal, a negative zero) is not valid,
/// so that no spelling reaches the executor as another number than the four. A JSON body's number is read as its value before
/// Valid sees it, which ci/tier2/settings.test.sh step 4b pins over HTTP.
Method TestOnlyThePlainWholeNumbersOfTheFourAreValid()
{
    If '..Guard() Quit
    Set context = ##class(OcuDocket.Core.Context).Recorded()
    For value = "21", "14", "7", "0", 21, 14, 7, 0 {
        Do $$$AssertTrue(##class(OcuDocket.Flow.MinimumDays).Valid(value, context), "[" _ value _ "] is valid")
    }
    For value = "14.0", "7.0", "0.0", "-0", "007", "07", "00", "+7", " 7", "7 ", "1E1", "2.1E1", "7e0", "0x7", "21.5", "1.4E1", "14,0", "abc" {
        Do $$$AssertNotTrue(##class(OcuDocket.Flow.MinimumDays).Valid(value, context), "[" _ value _ "] is not valid")
    }
}

/// The date bound of Valid, with values in the four: a value is valid only when the later of the as-of date and the horizon plus
/// the value is no later than 9999-12-31, the limit of the stock cutoff. The context is built here, so that the figures do not
/// depend on the install.
Method TestAValueWhoseCutoffPassesTheLastDateIsRefusedFromTheLaterOfTheAsOfDateAndTheHorizon()
{
    Set context = ##class(OcuDocket.Core.Context).Recorded()
    Set context.AsOf = "9999-12-17"
    Set context.Horizon = ""
    Do $$$AssertTrue(##class(OcuDocket.Flow.MinimumDays).Valid(14, context), "with no horizon 14 reaches 9999-12-31 from the as-of date and is valid")
    Do $$$AssertNotTrue(##class(OcuDocket.Flow.MinimumDays).Valid(21, context), "and 21 passes it and is not")
    Set context.AsOf = "9999-12-18"
    Do $$$AssertNotTrue(##class(OcuDocket.Flow.MinimumDays).Valid(14, context), "one day past the last date, 14 is not valid")
    Set context.AsOf = "2026-12-11"
    Set context.Horizon = "9999-12-25"
    Do $$$AssertNotTrue(##class(OcuDocket.Flow.MinimumDays).Valid(7, context), "with the horizon one day later, 7 is not valid")
    Set context.Horizon = "9999-12-24"
    Do $$$AssertTrue(##class(OcuDocket.Flow.MinimumDays).Valid(7, context), "with the horizon after the as-of date, 7 reaches 9999-12-31 from the horizon and is valid")
    Do $$$AssertNotTrue(##class(OcuDocket.Flow.MinimumDays).Valid(14, context), "and 14 passes it and is not")
    Set context.AsOf = "9999-12-17"
    Set context.Horizon = "2026-01-01"
    Do $$$AssertTrue(##class(OcuDocket.Flow.MinimumDays).Valid(14, context), "a horizon before the as-of date leaves the as-of date as the start")
    Do $$$AssertNotTrue(##class(OcuDocket.Flow.MinimumDays).Valid(21, context), "and 21 is still not valid from it")
    Set context.AsOf = "2026-12-11"
    Set context.Horizon = "not a date"
    Do $$$AssertNotTrue(##class(OcuDocket.Flow.MinimumDays).Valid(21, context), "a horizon that is not a date is refused, not raised")
}

/// Every value the area accepts is served as the one current choice: a change to 7, then 0, then back to 21 is answered applied,
/// and after each the list of settings marks exactly one choice current, the new value. The class's own cleanup puts 21 back.
Method TestEveryValueTheApiAcceptsIsListedAsTheCurrentChoice()
{
    If '..Guard() Quit
    Set was = 21
    For days = 7, 0, 21 {
        Set text = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/settings/minimum-days", "PUT", .httpStatus, .contentType, "{""oldValue"":" _ was _ ",""newValue"":" _ days _ "}", "screen")
        Set answer = {}.%FromJSON(text)
        Do $$$AssertEquals($Extract(httpStatus, 1, 3) _ "|" _ answer.data.outcome, "200|applied", was _ " to " _ days _ " is answered applied")
        Set list = {}.%FromJSON(##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/settings", "GET", .httpStatus))
        Set current = "", count = 0
        Set iterator = list.data.%Get(0).choices.%GetIterator()
        While iterator.%GetNext(.index, .choice) {
            If choice.current {
                Set count = count + 1
                Set current = choice.days
            }
        }
        Do $$$AssertEquals(count _ "|" _ current, "1|" _ days, "after " _ days _ " exactly one choice is current, and it is " _ days)
        Set was = days
    }
}

Method TestASetThatFailsIsPutBackAndFailedLoggedCountedAndServedAsNotDone()
{
    If '..Guard() Quit
    Set id = ..Press(21, 14)
    Set number = ##class(OcuDocket.Store.State).ChangeNumber(), entries = ..Entries()
    Set units = ..Units()
    Do $$$AssertNotEquals(units, "?", "the KPI can be read before the change")
    Set ^OcuDocket.Test("executor", "fail", 1) = ""
    Set outcome = ..Send(..CommandOf(21, 14, id))
    Kill ^OcuDocket.Test("executor", "fail")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "failed||1", "the change failed with no code and changed 1")
    Do $$$AssertEquals(..Minimum(), "21", "the setting reads 21: the executor put everything back")
    Do $$$AssertEquals(..Units(), units, "and the KPI is as before")
    Do $$$AssertEquals(..Entries(), entries + 1, "the failed entry was written")
    Set entry = ..Newest()
    Set sentence = ##class(OcuDocket.Text.Renderer).Render("log.failed.nothing-changed")
    Do $$$AssertEquals(entry.result _ "|" _ entry.title _ "|" _ entry.choice _ "|" _ entry.effect, "failed|Minimum days|Change to 14 days|" _ sentence, "it is failed, with the title, the choice and the nothing-was-changed sentence")
    Do $$$AssertEquals(entry.figures.%Size(), 0, "and holds no figures")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Outcome _ "|" _ press.LogEntry _ "|" _ press.Sentence _ "|" _ press.Moved, "failed|" _ entry.id _ "|" _ sentence _ "|[]", "the press is failed and holds the entry, the sentence and no figure")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the state version moved")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).LatestPressAt(), press.PressedAt, "the failed press is counted")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ActionApplied(), 0, "and no action is recorded as applied")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangesStopped(), 0, "changes are not stopped")
    Set log = {}.%FromJSON(##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/log", "GET", .httpStatus))
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), "200", "the log is served")
    Set served = ""
    Set iterator = log.data.%GetIterator()
    While iterator.%GetNext(.index, .one) {
        If one.id = entry.id Set served = one
    }
    Do $$$AssertTrue($IsObject(served), "the log serves the entry")
    If $IsObject(served) Do $$$AssertEquals(served.result _ "|" _ served.title _ "|" _ served.choice _ "|" _ served.effect, "not-done|Minimum days|Change to 14 days|" _ sentence, "as Not done, with its title and choice")
}

Method TestThePressHelperAnswersTheAppliedChangeWithinItsDeadline()
{
    If '..Guard() Quit
    Set command = ..CommandOf(21, 14)
    Set before = ..Units()
    Set begun = ##class(OcuDocket.Flow.Press).Seconds()
    Set sc = ##class(OcuDocket.Flow.Press).Run(command, {"oldValue": 21}, ..Stated(21, 14), .press)
    Set seconds = ##class(OcuDocket.Flow.Press).Seconds() - begun
    Do $$$LogMessage("minimum_days_seconds=" _ seconds)
    Do $$$AssertStatusOK(sc, "the press helper's change is applied")
    Do $$$AssertTrue(seconds < ##class(OcuDocket.Flow.Press).#Deadline, "and answered within the press deadline")
    Do $$$AssertEquals(press.Outcome, "applied", "the record is applied")
    Do $$$AssertEquals(press.Sentence, ..Sentence(21, 14, ##class(OcuDocket.Text.Formatter).Number(before), ##class(OcuDocket.Text.Formatter).Number(..Units())), "its sentence is the entry's effect")
    Do $$$AssertEquals(press.Command, ..#Command, "the record names the command")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).LatestPressAt(), press.PressedAt, "and the press is counted")
    Set second = ##class(OcuDocket.Flow.Press).Run(..CommandOf(21, 7), {"oldValue": 21}, ..Stated(21, 7), .again)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(second), "not-open", "a second press on the old value is refused not-open")
    Do $$$AssertEquals(..Minimum(), "14", "and the minimum days are still 14")
}

/// The press record that the settings area writes for a change: the command, the channel, the old value it rests on, and the line
/// it states, read from the record that a PUT through the router left.
Method TestTheAreaWritesThePressRecordWithTheOldValueAndTheStatedEffect()
{
    If '..Guard() Quit
    Set text = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/settings/minimum-days", "PUT", .httpStatus, .contentType, "{""oldValue"":21,""newValue"":14}", "screen")
    Set answer = {}.%FromJSON(text)
    Do $$$AssertEquals($Extract(httpStatus, 1, 3) _ "|" _ answer.data.outcome, "200|applied", "the area answers the change as applied")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 %ID FROM OcuDocket_Store.Press WHERE Command = ? ORDER BY %ID DESC", "OcuDocket.Flow.MinimumDays")
    Do $$$AssertTrue(result.%Next(), "the area left a press record of the command")
    Set record = ##class(OcuDocket.Store.Press).%OpenId(result.%GetData(1))
    Do $$$AssertTrue($IsObject(record), "and it can be read")
    If '$IsObject(record) Quit
    Do $$$AssertEquals(record.Channel _ "|" _ record.RestsOn, "screen|{""oldValue"":21}", "it carries the channel and the old value it rests on")
    Do $$$AssertEquals(record.StatedEffect, "[{""name"":""Minimum days"",""before"":{""text"":""21 days"",""value"":""21""},""after"":{""text"":""14 days"",""value"":""14""}}]", "it states the change of the minimum days")
    Do $$$AssertEquals(record.Outcome _ "|" _ ..Minimum(), "applied|14", "it is applied and the minimum days read 14")
}

/// The settings area answers a change whose set fails as the contract's PressAnswer (AC 6): 200, failed, the failure sentence, no
/// effect and no figure moved. The area's own part (Api.Settings.Pressed) is called with the command of the tests, so that the
/// executor's fault seam applies.
Method TestTheAreaAnswersAChangeWhoseSetFailsAsFailed()
{
    If '..Guard() Quit
    Set ^OcuDocket.Test("executor", "fail", 1) = ""
    Set text = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.Settings", "Pressed", .httpStatus, .contentType, 21, 14, ..#Command)
    Kill ^OcuDocket.Test("executor", "fail")
    Set data = {}.%FromJSON($Select(text = "": "{}", 1: text)).data
    Set got = $Extract(httpStatus, 1, 3) _ "|" _ $Select($IsObject(data): data.outcome _ "|" _ data.sentence _ "|" _ data.effect.%Size() _ "|" _ data.moved.%Size(), 1: "no answer")
    Do $$$AssertEquals(got, "200|failed|" _ ##class(OcuDocket.Text.Renderer).Render("log.failed.nothing-changed") _ "|0|0", "the area answers 200 failed, with the failure sentence and no effect or figure moved")
    Do $$$AssertEquals(..Minimum(), "21", "and the minimum days read 21")
}

/// A change whose KPI reads fail is still applied, and its entry and its answer state the minimum days alone (log.effect.line),
/// with no figure moved.
Method TestAChangeWhoseKpiReadFailsStatesTheMinimumDaysAlone()
{
    If '..Guard() Quit
    Set id = ..Press(21, 14)
    Set ^OcuDocket.Test("minimumDays", "figuresFail") = 1
    Set outcome = ..Send(..CommandOf(21, 14, id))
    Kill ^OcuDocket.Test("minimumDays")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed _ "|" _ ..Minimum(), "applied|1|14", "the change is applied and the minimum days read 14")
    Set sentence = "Minimum days: 21 " _ $Char(8594) _ " 14."
    Set entry = ..Newest()
    Do $$$AssertEquals(entry.effect _ "|" _ entry.figures.%Size(), sentence _ "|1", "the entry states the minimum days alone, with its one figure")
    Set press = ..Record(id)
    Do $$$AssertEquals(press.Sentence _ "|" _ press.Moved, sentence _ "|[]", "the answer's sentence is the same, and no figure moved")
}

/// A change whose recompute fails, inside the real Action.RecomputeAfter, is still applied, and its entry, its press record and the
/// settings area's answer state the minimum days alone, with no figure moved and no shippable stock the change did not produce
/// (DW-691). The failure is logged once and a reconcile is still queued.
Method TestAChangeWhoseRecomputeFailsStatesTheMinimumDaysAlone()
{
    If '..Guard() Quit
    Do ..AssertMinimumDaysAlone("recomputeFail", "The recompute after the command failed", 1)
}

/// A change whose recompute built the cubes and then answered an error, as Recompute.Apply does when a write fails after the
/// build, states the minimum days alone too: the cube now holds the 14-day figure, so an after-read would move the KPI, yet no
/// figure is stated or moved. The failure is logged once and a reconcile is still queued.
Method TestAChangeWhoseRecomputeFailsAfterItsBuildMovesNoFigure()
{
    If '..Guard() Quit
    Do ..AssertMinimumDaysAlone("recomputeFailAfterBuild", "The recompute after the command failed", 1)
}

/// A change whose recompute answers OK with no reconcile queued, and whose reconcile then cannot be queued, gets an error from the
/// real Action.RecomputeAfter too, so it states the minimum days alone like a failed recompute, and no recompute failure is
/// logged. The seam stands in for both parts (see the class comment): nothing is recomputed and nothing is queued.
Method TestAChangeWhoseReconcileIsNotQueuedStatesTheMinimumDaysAlone()
{
    If '..Guard() Quit
    Do ..AssertMinimumDaysAlone("queueFail", "", 0)
}

/// Presses 21 to 14 through the settings area with the fault seam node set, and asserts that the change stays applied and states
/// the minimum days alone: that the KPI could be read before (so that a command that read the figures again would state the
/// stock pair), the answer, the setting, the entry and its one figure, the press record and the state version it moved to, the one
/// event-log line named by logged (when it is not empty), and, when queued is 1, a reconcile that was still queued and has run;
/// when queued is 0, that no recompute failure is logged.
Method AssertMinimumDaysAlone(node As %String, logged As %String, queued As %Boolean)
{
    Do $$$AssertNotEquals(..Units(), "?", "the shippable stock can be read, so that the comparisons below can fail")
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set header = ##class(OcuDocket.Test.Flow.ChangesTest).LastHeader()
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set ^OcuDocket.Test("minimumDays", node) = 1
    Set text = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.Settings", "Pressed", .httpStatus, .contentType, 21, 14, ..#Command)
    Kill ^OcuDocket.Test("minimumDays", node)
    Set sentence = "Minimum days: 21 " _ $Char(8594) _ " 14."
    Set data = {}.%FromJSON($Select(text = "": "{}", 1: text)).data
    Set got = $Extract(httpStatus, 1, 3) _ "|" _ $Select($IsObject(data): data.outcome _ "|" _ data.sentence _ "|" _ data.moved.%Size(), 1: "no answer")
    Do $$$AssertEquals(got, "200|applied|" _ $Translate(sentence, $Char(8594), "?") _ "|0", "the area answers 200 applied, with the minimum days alone and no figure moved (the capture's device writes the arrow as ?)")
    Do $$$AssertEquals(..Minimum(), "14", "the minimum days read 14: the change stays applied")
    Set entry = ..Newest()
    Do $$$AssertEquals(entry.result _ "|" _ entry.effect _ "|" _ entry.figures.%Size(), "done|" _ sentence _ "|1", "the entry is done, states the minimum days alone, and holds that one figure")
    Set first = entry.figures.%Get(0)
    Do $$$AssertEquals($Select($IsObject(first): first.before.text _ "|" _ first.after.text, 1: "no figure"), "21 days|14 days", "that figure is the minimum days from 21 to 14")
    Do $$$AssertEquals(entry.effect [ "Shippable stock", 0, "and its effect names no shippable stock")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT TOP 1 %ID FROM OcuDocket_Store.Press WHERE Command = ? ORDER BY %ID DESC", ..#Command)
    Do $$$AssertTrue(result.%Next(), "the area left a press record of the command")
    Set press = ##class(OcuDocket.Store.Press).%OpenId(result.%GetData(1))
    Do $$$AssertTrue($IsObject(press), "and it can be read")
    If $IsObject(press) {
        Do $$$AssertEquals(press.Outcome _ "|" _ press.Sentence _ "|" _ press.Moved, "applied|" _ sentence _ "|[]", "the press record is applied, holds the same sentence and moved no figure")
        Do $$$AssertTrue($Piece(press.StateVersion, "-", 2) > number, "and holds a state version past the one before the press: the command reported changed 1")
    }
    Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, "The KPI figures before the change of the minimum days could not be read"), 0, "the KPI figures before the change were read")
    If logged '= "" Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, logged), 1, "the event log names the failure once")
    If queued {
        Do $$$AssertTrue(##class(OcuDocket.Test.Flow.ChangesTest).SentSince(header, "OcuDocket.Flow.Reconcile") >= 1, "a reconcile was still queued")
        Do $$$AssertStatusOK(##class(OcuDocket.Test.Flow.RecomputeTest).Settle(header), "the reconcile has run")
    } Else {
        Do $$$AssertEquals(##class(OcuDocket.Test.Flow.RecomputeTest).Logged(mark, "The recompute after the command failed"), 0, "and no recompute failure is logged")
    }
}
}
