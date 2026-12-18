/// Pins the change item and the gate on an installed instance of the install tier (a stack, never the dev slot): a command that
/// writes a setting sees it only after Context.Reload, the next command's own context already holds it, commands queued
/// together run one at a time in queue order, a command with no press leaves no press record and moves the state version,
/// Changes.Admits decides on the ready flag and the install order, and the install-time commands are listed in order. The press
/// helper is pinned through the gate too: the press record is written before the command runs and ended only by the change
/// item, a press is counted at its press time, a refused press returns its code and a failed one returns internal without its
/// text, and Who falls back to the installer's record. A failed command whose class keeps its writes (KeepsWrites 1) still moves
/// the state version and answers Changed 1, whether it returned an error or threw, and so does one that wrote and then met a coded
/// error (the product client's not-found), which fails with its code; one that does not keep its writes, and a refused one, move
/// nothing. A press whose command has not finished by its deadline, or whose command cannot be sent (the gate item disabled), answers
/// no-outcome within the deadline, and the first still ends applied. A press with no time left (deadline 0) sends neither the full-name lookup nor the command, and
/// one whose lookup waits behind a busy change item until its deadline has passed answers no-outcome in time and does not send its command. The test commands are made at run time and removed again. The instance's state ^OcuDocket.State is put back as
/// it was, minimum-days is written back through the change item, and ^OcuDocket.Test is killed, when the class has run. A started
/// item holds no memory of the reconcile's warnings (OnInit). The press timings are read with Core.Clock.Ticks (a duration, with
/// fractions) and printed with 3 decimals; a lower bound on a deadline that the product counts in whole seconds is the deadline
/// less 1.
Class OcuDocket.Test.Flow.ChangesTest Extends %UnitTest.TestCase
{

/// Writes minimum-days through the data API; with ReloadAfter it reloads the context first, and it is applied only when the
/// context then says the value it wrote.
XData SettingSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Command
    {
    Parameter Step = "@STEP@";
    Property Value As %String;
    Property ReloadAfter As %Boolean;
    Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
    {
        Set changed = 0
        Set path = ##class(OcuDocket.Product.DataApi).PathOf(##class(OcuDocket.Ops.OcuSettingObject).#ObjectName)
        Set changes = {}
        Do changes.%Set("settingValue", ..Value, "string")
        Set sc = ##class(OcuDocket.Product.DataApi).Update(path, "minimum-days", changes)
        If $$$ISERR(sc) Quit sc
        If ..ReloadAfter Set sc = context.Reload()
        If $$$ISERR(sc) Quit sc
        If context.Settings.%Get("minimum-days") '= ..Value Quit $$$ERROR($$$GeneralError, "The context does not say " _ ..Value _ ".")
        Quit $$$OK
    }
    }
}

/// Logs its number and how many commands run at the same moment, and takes a fifth of a second.
XData OrderSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Command
    {
    Parameter Step = "@STEP@";
    Property Number As %Integer;
    Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
    {
        Set changed = 0
        Set active = $Increment(^OcuDocket.Test("active"))
        If active > +$Get(^OcuDocket.Test("max")) Set ^OcuDocket.Test("max") = active
        Set ^OcuDocket.Test("order", $Increment(^OcuDocket.Test("seq"))) = ..Number
        Hang 0.2
        Set active = $Increment(^OcuDocket.Test("active"), -1)
        Do $Increment(^OcuDocket.Test("done"))
        Quit $$$OK
    }
    }
}

/// A command with no press that changes what a reader sees.
XData FeedSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Command
    {
    Parameter Step = "@STEP@";
    Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
    {
        Set changed = 1
        Quit $$$OK
    }
    }
}

/// A command marked for the install, with the order @ORDER@.
XData InstallSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Command
    {
    Parameter Step = "@STEP@";
    Parameter InstallOrder = @ORDER@;
    Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
    {
        Set changed = 0
        Quit $$$OK
    }
    }
}

/// A press command: it records what its press record holds while it runs, can take its time, and ends applied, refused with
/// not-open or failed with a text that must never reach a caller. It changes what a reader sees. Action is @ACTION@.
XData PressSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Command
    {
    Parameter Step = "@STEP@";
    Parameter Action = @ACTION@;
    Property Mode As %String;
    Property Pause As %Integer;
    Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
    {
        Set changed = 1
        Set record = ##class(OcuDocket.Store.Press).%OpenId(..PressId)
        If $IsObject(record) {
            Set ^OcuDocket.Test("probe", "found") = 1
            Set ^OcuDocket.Test("probe", "outcome") = record.Outcome
            Set ^OcuDocket.Test("probe", "endedAt") = record.EndedAt
            Set ^OcuDocket.Test("probe", "pressedAt") = record.PressedAt
            Set ^OcuDocket.Test("probe", "command") = record.Command
        }
        If ..Pause Hang ..Pause
        If ..Mode = "refuse" Quit ##class(OcuDocket.Api.CodedError).%New("not-open").AsStatus()
        If ..Mode = "fail" Quit $$$ERROR($$$GeneralError, "ZZ-CHANGE-FAILURE-TEXT")
        Quit $$$OK
    }
    }
}

/// A press helper with a deadline of 3 seconds.
XData ShortPressSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Press
    {
    Parameter Deadline = 3;
    }
}

/// A press helper with no time at all: its deadline is 0, so nothing is left for the full-name lookup or the send.
XData ZeroPressSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Press
    {
    Parameter Deadline = 0;
    }
}

/// A command with no press that ends in an error, a refusal, a coded not-found after a write or an exception, with KeepsWrites
/// @KEEPS@. It reports changed 1, except in the mode refuse, where it wrote nothing.
XData KeepsSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Command
    {
    Parameter Step = "@STEP@";
    Parameter KeepsWrites = @KEEPS@;
    Property Mode As %String;
    Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
    {
        Set changed = (..Mode '= "refuse")
        If ..Mode = "throw" Throw ##class(%Exception.General).%New("ZzChangeThrow", 5001, , "zz")
        If ..Mode = "refuse" Quit ##class(OcuDocket.Api.CodedError).%New("not-open").AsStatus()
        If ..Mode = "notfound" Quit ##class(OcuDocket.Product.Client).Failure("not-found")
        Quit $$$ERROR($$$GeneralError, "ZZ-CHANGE-KEEPS-FAILURE-TEXT")
    }
    }
}

/// A call command whose run ends in an error, as one does when its job does not start within StartWithin seconds.
XData UnmadeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.CompleteCall
    {
    Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
    {
        Set changed = 0
        Quit $$$ERROR($$$GeneralError, "ZZ-CHANGE-UNMADE-TEXT")
    }
    }
}

Parameter Setting = "OcuDocket.Test.Flow.ZzChangeSetting";

/// The call command whose run fails.
Parameter Unmade = "OcuDocket.Test.Flow.ZzChangeUnmade";

/// The failing commands that keep their writes and that do not.
Parameter Keeps = "OcuDocket.Test.Flow.ZzChangeKeeps";

Parameter Loses = "OcuDocket.Test.Flow.ZzChangeLoses";

Parameter Order = "OcuDocket.Test.Flow.ZzChangeOrder";

Parameter Feed = "OcuDocket.Test.Flow.ZzChangeFeed";

/// The command of install order 1. Its name sorts after the one of order 2, so a list sorted by class name alone is out of order.
Parameter First = "OcuDocket.Test.Flow.ZzChangeInstallY";

/// The command of install order 2.
Parameter Second = "OcuDocket.Test.Flow.ZzChangeInstallX";

Parameter Press = "OcuDocket.Test.Flow.ZzChangePress";

Parameter ActionPress = "OcuDocket.Test.Flow.ZzChangeActionPress";

/// The press helper with a deadline of 3 seconds.
Parameter ShortPress = "OcuDocket.Test.Flow.ZzChangeShortPress";

/// The press helper with a deadline of 0 seconds.
Parameter ZeroPress = "OcuDocket.Test.Flow.ZzChangeZeroPress";

Property Original As %String;

/// 1 while the test has the gate item disabled.
Property GateOff As %Boolean;

Method OnBeforeAllTests() As %Status
{
    Kill ^||OcuDocketStateSaved
    Merge ^||OcuDocketStateSaved = ^OcuDocket.State
    Kill ^OcuDocket.Test
    Set sc = ##class(OcuDocket.Core.Context).ReadSettings(.settings)
    Do $$$AssertStatusOK(sc, "the settings are read")
    Set ..Original = $Select($$$ISOK(sc) && $IsObject($Get(settings)): settings.%Get("minimum-days"), 1: "")
    For name = ..#Setting, ..#Order, ..#Feed {
        Set xdata = $Select(name = ..#Setting: "SettingSource", name = ..#Order: "OrderSource", 1: "FeedSource")
        Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), xdata, name, "", "0")
        Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(name, text), name _ " compiles")
    }
    Set text = $Replace(##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "InstallSource", ..#First, "", "0"), "@ORDER@", 1)
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#First, text), "the command of install order 1 compiles")
    Set text = $Replace(##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "InstallSource", ..#Second, "", "0"), "@ORDER@", 2)
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#Second, text), "the command of install order 2 compiles")
    For name = ..#Press, ..#ActionPress {
        Set text = $Replace(##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "PressSource", name, "", "0"), "@ACTION@", (name = ..#ActionPress))
        Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(name, text), name _ " compiles")
    }
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "ShortPressSource", ..#ShortPress, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#ShortPress, text), ..#ShortPress _ " compiles")
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "ZeroPressSource", ..#ZeroPress, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#ZeroPress, text), ..#ZeroPress _ " compiles")
    For name = ..#Keeps, ..#Loses {
        Set text = $Replace(##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "KeepsSource", name, "", "0"), "@KEEPS@", (name = ..#Keeps))
        Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(name, text), name _ " compiles")
    }
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "UnmadeSource", ..#Unmade, "", "0")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ClassFixture).Create(..#Unmade, text), ..#Unmade _ " compiles")
    Quit $$$OK
}

/// Each test starts with no press counted and no action applied, and ends by deleting the press records its commands made.
Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.State("firstPressAt"), ^OcuDocket.State("latestPressAt"), ^OcuDocket.State("actionApplied")
    Kill ^OcuDocket.Test("probe")
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Set sc = $$$OK
    If ..GateOff {
        Set ..GateOff = 0
        Set item = $Parameter("OcuDocket.Ops.GateItem", "ItemName")
        If '##class(Ens.Director).IsItemEnabled(item) Set sc = ##class(Ens.Director).EnableConfigItem(item, 1, 1)
        For wait = 1:1:20 {
            If ##class(Ens.Director).IsItemEnabled(item) Quit
            Hang 0.5
        }
        If $$$ISERR(sc) || '##class(Ens.Director).IsItemEnabled(item) Set sc = $$$ERROR($$$GeneralError, "The gate item could not be enabled again.")
    }
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Command %STARTSWITH 'OcuDocket.Test.Flow.ZzChange'")
    Quit sc
}

/// Puts minimum-days back through the change item, with the setting command, and deletes the rows of the class's call commands (their
/// issues start zz-no-such-issue), before the commands are removed.
Method OnAfterAllTests() As %Status
{
    If ..Original '= "" {
        Set restore = $ClassMethod(..#Setting, "%New")
        Set restore.Value = ..Original, restore.ReloadAfter = 1
        Do ##class(OcuDocket.Flow.Gate).Send(restore, .outcome, 60)
    }
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Flow.CompleteCall WHERE IssueUid %STARTSWITH ?", "zz-no-such-issue")
    For name = ..#Setting, ..#Order, ..#Feed, ..#First, ..#Second, ..#Press, ..#ActionPress, ..#ShortPress, ..#ZeroPress, ..#Keeps, ..#Loses, ..#Unmade {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(name)
    }
    Kill ^OcuDocket.Test
    Kill ^OcuDocket.State
    Merge ^OcuDocket.State = ^||OcuDocketStateSaved
    Kill ^||OcuDocketStateSaved
    Quit $$$OK
}

/// The outcome of the command sent through the gate, or an empty string when none came.
Method Send(command As OcuDocket.Flow.Command) As OcuDocket.Flow.Outcome
{
    Set sc = ##class(OcuDocket.Flow.Gate).Send(command, .outcome, 60)
    Do $$$AssertStatusOK(sc, "the gate answers")
    Quit outcome
}

Method TestASettingIsSeenAfterAReloadAndNotBefore()
{
    Do $$$AssertNotEquals(..Original, "14", "the stack does not hold 14 before A writes it")
    Set a = $ClassMethod(..#Setting, "%New")
    Set a.Value = 14, a.ReloadAfter = 1
    Do $$$AssertEquals(..Send(a).Outcome, "applied", "A writes 14 and reloads: its context says 14")
    Set b = $ClassMethod(..#Setting, "%New")
    Set b.Value = 15, b.ReloadAfter = 0
    Set outcome = ..Send(b)
    Do $$$AssertEquals(outcome.Outcome, "failed", "B writes 15 and does not reload: its context still says 14")
    Do $$$AssertEquals(outcome.Code, "", "a failure carries no code")
    Set d = $ClassMethod(..#Setting, "%New")
    Set d.Value = 15, d.ReloadAfter = 0
    Do $$$AssertEquals(..Send(d).Outcome, "applied", "D does not reload either, yet its own context, loaded for it, already says 15")
    Set c = $ClassMethod(..#Setting, "%New")
    Set c.Value = 21, c.ReloadAfter = 1
    Do $$$AssertEquals(..Send(c).Outcome, "applied", "C writes 21 back and reloads")
}

Method TestCommandsQueuedTogetherRunOneAtATimeInQueueOrder()
{
    Kill ^OcuDocket.Test
    For number = 1:1:5 {
        Set command = $ClassMethod(..#Order, "%New")
        Set command.Number = number
        Do $$$AssertStatusOK(##class(OcuDocket.Flow.Gate).Queue(command), "command " _ number _ " is queued")
    }
    For tries = 1:1:240 {
        If +$Get(^OcuDocket.Test("done")) = 5 Quit
        Hang 0.5
    }
    Do $$$AssertEquals(+$Get(^OcuDocket.Test("done")), 5, "all five ran")
    Set order = ""
    For i = 1:1:5 {
        Set order = order _ $Get(^OcuDocket.Test("order", i))
    }
    Do $$$AssertEquals(order, "12345", "in queue order")
    Do $$$AssertEquals(+$Get(^OcuDocket.Test("max")), 1, "and never two at the same moment")
}

Method TestACommandWithNoPressLeavesNoPressRecordAndMovesTheStateVersion()
{
    Set rows = ..PressRows()
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set outcome = ..Send($ClassMethod(..#Feed, "%New"))
    Do $$$AssertEquals(outcome.Outcome, "applied", "the feed is applied")
    Do $$$AssertEquals(outcome.Changed, 1, "and says it changed what a reader sees")
    Do $$$AssertEquals(..PressRows(), rows, "no press record is written")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "the change number moved by one")
}

/// How many press records there are.
ClassMethod PressRows() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM OcuDocket_Store.Press")
    Do result.%Next()
    Quit +result.%GetData(1)
}

/// The refusal command of a press whose product call the product refused (OcuDocket.Flow.Refusal), sent through the gate for the
/// press record id with the issue uid. The outcome of the command itself is returned.
Method Refuse(id As %String, issueUid As %String) As OcuDocket.Flow.Outcome
{
    Set refusal = ##class(OcuDocket.Flow.Refusal).%New()
    Set refusal.Target = id, refusal.IssueUid = issueUid
    Quit ..Send(refusal)
}

/// A press record as the area writes it for an Approve, with no outcome.
ClassMethod Pending(Output id As %String)
{
    Do ##class(OcuDocket.Store.Press).Begin("zz-chg-who", "screen", "OcuDocket.Test.Flow.ZzChangeRefused", "{""uid"":""zz-chg-1""}", "[]", .id)
}

Method TestTheRefusalCommandEndsAPendingRecordRefusedAndNothingElse()
{
    Do ..Pending(.id)
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set outcome = ..Refuse(id, "zz-no-such-issue")
    Do $$$AssertEquals(outcome.Outcome, "applied", "the refusal command's own outcome is applied")
    Do $$$AssertEquals(outcome.Changed _ "|" _ outcome.Code, "0|", "it changed nothing")
    Set record = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(record.Outcome _ "|" _ record.Code, "refused|not-open", "the record is ended refused, not-open for an issue that is not in the workflow")
    Do $$$AssertTrue(record.EndedAt '= "", "with the instant it ended")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "the state version did not move")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), "", "the press is not counted")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ActionApplied(), 0, "and no action is recorded")
    Do $$$AssertEquals(record.StateVersion, "", "the refusal command has no press of its own: it wrote no version")
}

Method TestTheRefusalCommandLeavesARecordThatHasAnOutcomeAsItIs()
{
    Do ..Pending(.id)
    Do ##class(OcuDocket.Store.Press).End(id, "applied", "", .pressedAt)
    Set before = ##class(OcuDocket.Store.Press).%OpenId(id).EndedAt
    Set outcome = ..Refuse(id, "zz-no-such-issue")
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed, "applied|0", "the command is applied and changes nothing")
    Set record = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(record.Outcome _ "|" _ record.Code _ "|" _ record.EndedAt, "applied||" _ before, "the record keeps its outcome, its code and its end")
}

Method TestTheRefusalCommandOfARecordThatIsNotThereFailsAndChangesNothing()
{
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set outcome = ..Refuse("999999999", "zz-no-such-issue")
    Do $$$AssertEquals(outcome.Outcome, "failed", "a Target that names no record fails the command")
    Do $$$AssertEquals(outcome.Code _ "|" _ outcome.Changed, "|0", "with no code and nothing changed")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "the state version did not move")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), "", "and nothing is counted")
}

Method TestTheCallCommandStartsAJobAtOnceAndWritesNothingItself()
{
    Do ..Pending(.id)
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set call = ##class(OcuDocket.Flow.CompleteCall).%New()
    Set call.Target = id, call.IssueUid = "zz-no-such-issue-left0", call.OptionNumber = 1, call.Left = 0
    Set base = ..LastHeader(), mark = ..LastLog()
    Set outcome = ..Send(call)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Changed _ "|" _ outcome.Code, "applied|0|", "the command is applied at once and changes nothing")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "the state version did not move")
    Do $$$AssertTrue(..WaitForTheJob(base, mark, "zz-no-such-issue-left0"), "the job refused by the product has logged its warning or sent a refusal within 10 seconds")
    // The warning is logged before the job decides on the refusal, so a refusal it sent would follow it: watch for 2 seconds more.
    For wait = 1:1:10 {
        If ..SentSince(base, "OcuDocket.Flow.Refusal") > 0 Quit
        Hang 0.2
    }
    Do $$$AssertEquals(..SentSince(base, "OcuDocket.Flow.Refusal"), 0, "the job, which has no time left, sent no refusal")
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(id).Outcome, "", "and ended nothing")
    Do $$$AssertEquals(+$Parameter("OcuDocket.Flow.CompleteCall", "InstallOrder"), 0, "it is never an install command")
}

Method TestTheJobOfTheCallCommandSendsARefusalWhenTheProductRefusesTheCall()
{
    Do ..Pending(.id)
    Set call = ##class(OcuDocket.Flow.CompleteCall).%New()
    Set call.Target = id, call.IssueUid = "zz-no-such-issue", call.OptionNumber = 1, call.Left = 30
    Set outcome = ..Send(call)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the command is applied")
    For wait = 1:1:60 {
        If ##class(OcuDocket.Store.Press).%OpenId(id).Outcome '= "" Quit
        Hang 0.5
    }
    Set record = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(record.Outcome _ "|" _ record.Code, "refused|not-open", "the job's refusal command ended the record refused, not-open for an issue the product does not hold")
}

Method TestTheRefusalCommandIsRefusedWhileTheInstanceIsNotReadyAndIsNeverAnInstallCommand()
{
    Do $$$AssertEquals(##class(OcuDocket.Flow.Changes).Admits("OcuDocket.Flow.Refusal", 0), 0, "not ready: it is not admitted")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Changes).Admits("OcuDocket.Flow.Refusal", 1), 1, "ready: it is")
    Do $$$AssertEquals(+$Parameter("OcuDocket.Flow.Refusal", "InstallOrder"), 0, "its InstallOrder is 0, so no install sends it")
    Set listed = 0
    Set iterator = ##class(OcuDocket.Ops.AfterInstall).InstallCommands().%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If name = "OcuDocket.Flow.Refusal" Set listed = 1
    }
    Do $$$AssertEquals(listed, 0, "and the install's list does not hold it")
    Do ..Pending(.id)
    Set folder = ##class(OcuDocket.Core.SavedCopy).Folder()
    Set ready = folder _ "ready", held = folder _ "ready-held-by-test"
    If '##class(%File).Exists(ready) {
        Do $$$AssertTrue(0, "the stack's ready marker is there")
        Quit
    }
    Set moved = ##class(%File).Rename(ready, held)
    Set outcome = ""
    If moved {
        Try {
            Set outcome = ..Refuse(id, "zz-no-such-issue")
        } Catch exception {
            Do $$$AssertEquals(exception.DisplayString(), "", "the gate answers without an error")
        }
        Do ##class(%File).Rename(held, ready)
    }
    Do $$$AssertTrue(moved && ##class(%File).Exists(ready), "the ready marker was held away and is back")
    If $IsObject(outcome) {
        Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code, "refused|not-ready", "not ready: the command is refused with not-ready")
    } Else {
        Do $$$AssertTrue(0, "the refused command was answered")
    }
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(id).Outcome, "", "and the record still has no outcome")
}

/// Sends the call command for the record with the stack's ready marker held away, and answers the outcome (empty when the marker
/// was not there or the send raised an error, which the test asserts on).
Method SendCallNotReady(id As %String, issue As %String) As OcuDocket.Flow.Outcome [ Private ]
{
    Set folder = ##class(OcuDocket.Core.SavedCopy).Folder()
    Set ready = folder _ "ready", held = folder _ "ready-held-by-test"
    If '##class(%File).Exists(ready) {
        Do $$$AssertTrue(0, "the stack's ready marker is there")
        Quit ""
    }
    Set call = ##class(OcuDocket.Flow.CompleteCall).%New()
    Set call.Target = id, call.IssueUid = issue, call.OptionNumber = 1, call.Left = 30
    Set moved = ##class(%File).Rename(ready, held)
    Set outcome = ""
    If moved {
        Try {
            Set outcome = ..Send(call)
        } Catch exception {
            Do $$$AssertEquals(exception.DisplayString(), "", "the gate answers without an error")
        }
        Do ##class(%File).Rename(held, ready)
    }
    Do $$$AssertTrue(moved && ##class(%File).Exists(ready), "the ready marker was held away and is back")
    Quit outcome
}

/// A call command that the change item refuses (the instance is not ready) made no product call, so no Approve will end its press
/// record: the change item ends the record failed, with no code and no log entry, at an instant, and the product is not called.
Method TestACallCommandTheChangeItemRefusesEndsItsPressRecordFailedWithNoProductCall()
{
    Do ..Pending(.id)
    Set base = ..LastHeader()
    Set outcome = ..SendCallNotReady(id, "zz-no-such-issue")
    If '$IsObject(outcome) {
        Do $$$AssertTrue(0, "the call command was answered")
        Quit
    }
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code, "refused|not-ready", "not ready: the command is refused with not-ready")
    Set record = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(record.Outcome _ "|" _ record.Code _ "|" _ record.LogEntry, "failed||", "its press record ended failed, with no code and no log entry")
    Do $$$AssertNotEquals(record.EndedAt, "", "at an instant")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), "", "and the press is not counted toward the restore instant")
    Do $$$AssertEquals(..SentSince(base, "OcuDocket.Flow.Refusal") + ..SentSince(base, "OcuDocket.Flow.Approve"), 0, "and no product call was made: no refusal and no Approve")
}

/// A call command that the change item refuses never overwrites an outcome the record holds already.
Method TestACallCommandTheChangeItemRefusesLeavesAPressRecordThatHasAnOutcomeAsItIs()
{
    Do ..Pending(.id)
    Do $$$AssertStatusOK(##class(OcuDocket.Store.Press).End(id, "applied", "", .pressedAt), "the record ends applied")
    Set before = ##class(OcuDocket.Store.Press).%OpenId(id)
    Set was = before.Outcome _ "|" _ before.Code _ "|" _ before.EndedAt _ "|" _ before.StateVersion
    // Close the object: a second open of the same id in this process answers the same object, which a write by the change item's job does not refresh.
    Set before = ""
    Set outcome = ..SendCallNotReady(id, "zz-no-such-issue")
    If '$IsObject(outcome) {
        Do $$$AssertTrue(0, "the call command was answered")
        Quit
    }
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code, "refused|not-ready", "not ready: the command is refused with not-ready")
    Set after = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(after.Outcome _ "|" _ after.Code _ "|" _ after.EndedAt _ "|" _ after.StateVersion, was, "the record is unchanged")
}

/// A call command that is admitted but ends in an error (its job did not start) made no product call either: the record ends failed.
Method TestACallCommandThatFailsWhenRunEndsItsPressRecordFailedWithNoCode()
{
    Do ..Pending(.id)
    Set call = $ClassMethod(..#Unmade, "%New")
    Set call.Target = id, call.IssueUid = "zz-no-such-issue", call.OptionNumber = 1, call.Left = 30
    Set outcome = ..Send(call)
    If '$IsObject(outcome) {
        Do $$$AssertTrue(0, "the call command was answered")
        Quit
    }
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code, "failed|", "the command failed, and a failure carries no code")
    Set record = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(record.Outcome _ "|" _ record.Code _ "|" _ record.LogEntry, "failed||", "its press record ended failed, with no code and no log entry")
    Do $$$AssertNotEquals(record.EndedAt, "", "at an instant")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), "", "and the press is not counted toward the restore instant")
}

Method TestAnInstanceThatIsNotReadyAdmitsOnlyInstallTimeCommands()
{
    Do $$$AssertEquals(##class(OcuDocket.Flow.Changes).Admits(..#Feed, 0), 0, "not ready: a command of install order 0 is not admitted")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Changes).Admits(..#First, 0), 1, "not ready: a command of install order 1 is")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Changes).Admits(..#Second, 0), 1, "and one of install order 2")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Changes).Admits(..#Feed, 1), 1, "ready: a command of install order 0 is admitted")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Changes).Admits(..#First, 1), 1, "ready: so is one of install order 1")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Changes).Admits($ClassMethod(..#Feed, "%New"), 0), 0, "a command object is judged by its class")
}

/// Holds the stack's ready marker away while the change item is asked for a command of install order 0 and one of install order 1;
/// the marker is put back before the answers are judged.
Method TestAnInstanceThatIsNotReadyRefusesACommandThatIsNotMarkedForTheInstall()
{
    Set folder = ##class(OcuDocket.Core.SavedCopy).Folder()
    Set ready = folder _ "ready", held = folder _ "ready-held-by-test"
    Do $$$AssertTrue((folder '= "") && ##class(%File).Exists(ready), "the stack's ready marker is there")
    If '##class(%File).Exists(ready) Quit
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set moved = ##class(%File).Rename(ready, held)
    Set feed = "", marked = ""
    If moved {
        Try {
            Set feed = ..Send($ClassMethod(..#Feed, "%New"))
            Set marked = ..Send($ClassMethod(..#First, "%New"))
        } Catch exception {
            Do $$$AssertEquals(exception.DisplayString(), "", "the gate answers without an error")
        }
        Do ##class(%File).Rename(held, ready)
    }
    Do $$$AssertTrue(moved, "the ready marker was held away")
    Do $$$AssertTrue(##class(%File).Exists(ready), "and is back")
    If $IsObject(feed) {
        Do $$$AssertEquals(feed.Outcome, "refused", "not ready: the command of install order 0 is refused")
        Do $$$AssertEquals(feed.Code, "not-ready", "with not-ready")
        Do $$$AssertEquals(feed.Changed, 0, "and changed nothing")
    } Else {
        Do $$$AssertTrue(0, "the refused command was answered")
    }
    If $IsObject(marked) {
        Do $$$AssertEquals(marked.Outcome, "applied", "not ready: the command of install order 1 is run")
    } Else {
        Do $$$AssertTrue(0, "the install-time command was answered")
    }
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "the change number did not move")
}

Method TestInstallCommandsListsTheMarkedOnesInOrder()
{
    Set commands = ##class(OcuDocket.Ops.AfterInstall).InstallCommands()
    Set first = 0, second = 0, feed = 0
    Set iterator = commands.%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If name = ..#First Set first = index + 1
        If name = ..#Second Set second = index + 1
        If name = ..#Feed Set feed = index + 1
    }
    Do $$$AssertTrue(first > 0, "the command of order 1 is listed")
    Do $$$AssertTrue(second > first, "the command of order 2 follows it")
    Do $$$AssertEquals(feed, 0, "a command of order 0 is not listed")
}

/// Presses a press command through the press helper; the press record is in press.
Method PressIt(class As %String, mode As %String, pause As %Integer = 0, Output press As OcuDocket.Store.Press) As %Status
{
    Set command = $ClassMethod(class, "%New")
    Set command.Mode = mode, command.Pause = pause
    Quit ##class(OcuDocket.Flow.Press).Run(command, {"uid":"zz-chg-1","amountShown":"5"}, "Zz stated effect", .press)
}

Method TestAPressRecordExistsBeforeItsCommandRunsAndOnlyTheChangeItemEndsIt()
{
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set sc = ..PressIt(..#Press, "ok", 0, .press)
    Do $$$AssertStatusOK(sc, "an applied press is OK")
    Do $$$AssertEquals($Get(^OcuDocket.Test("probe", "found")), 1, "the command found its press record by its PressId")
    Do $$$AssertEquals($Get(^OcuDocket.Test("probe", "command")), ..#Press, "which already named the command")
    Do $$$AssertEquals($Get(^OcuDocket.Test("probe", "outcome")), "", "and had no outcome yet: the press helper does not write one")
    Do $$$AssertEquals($Get(^OcuDocket.Test("probe", "endedAt")), "", "nor an end")
    Do $$$AssertTrue($Get(^OcuDocket.Test("probe", "pressedAt")) '= "", "but it had its press time")
    Do $$$AssertEquals(press.Outcome, "applied", "the change item then ended it applied")
    Do $$$AssertEquals(press.Code, "", "with no code")
    Do $$$AssertTrue(press.EndedAt '= "", "and the instant it ended")
    Do $$$AssertTrue('(press.PressedAt ] press.EndedAt), "which is not before the press time")
    Do $$$AssertEquals(press.Command, ..#Press, "the record names the command")
    Do $$$AssertEquals(press.RestsOn, "{""uid"":""zz-chg-1"",""amountShown"":""5""}", "what it rests on")
    Do $$$AssertEquals(press.StatedEffect, "Zz stated effect", "the stated effect")
    Do $$$AssertEquals(press.Channel, "API", "a press outside a request has the channel API")
    Do $$$AssertEquals(press.LogEntry, "", "and no log entry")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "an applied press that changed what a reader sees moved the change number")
    Do $$$AssertEquals(press.StateVersion, ##class(OcuDocket.Core.StateVersion).Current(), "and the record holds the state version the command moved to")
}

/// Presses a press command through the press helper of the 3-second deadline; the press record is in press.
Method ShortPressIt(mode As %String, pause As %Integer = 0, Output press As OcuDocket.Store.Press) As %Status
{
    Set command = $ClassMethod(..#Press, "%New")
    Set command.Mode = mode, command.Pause = pause
    Quit $ClassMethod(..#ShortPress, "Run", command, {"uid":"zz-chg-1","amountShown":"5"}, "Zz stated effect", .press)
}

/// A press whose command is still running when the deadline passes answers no-outcome within the deadline plus 2 seconds, with
/// its record still open; the change item then ends the record applied, and the press is counted at its press time.
Method TestAPressWithNoOutcomeByItsDeadlineAnswersNoOutcomeAndMayStillApply()
{
    Set ticks = ##class(OcuDocket.Core.Clock).Ticks()
    Set sc = ..ShortPressIt("ok", 8, .press)
    Set elapsed = ##class(OcuDocket.Flow.Press).Since(ticks)
    Do $$$AssertStatusNotOK(sc, "a press that has not finished by its deadline is an error status")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "no-outcome", "with the code no-outcome")
    Do $$$AssertTrue(elapsed <= 5, "Run answered within the deadline plus 2 seconds: " _ $FNumber(elapsed, "", 3) _ " s")
    Do $$$AssertTrue(elapsed >= 2, "and not before its own deadline of 3 seconds (the product counts it in whole seconds, so at least 2): " _ $FNumber(elapsed, "", 3) _ " s")
    Do $$$AssertTrue($IsObject(press), "the press record is answered")
    If '$IsObject(press) Quit
    Set id = press.%Id(), pressedAt = press.PressedAt
    Do $$$AssertEquals(press.Outcome, "", "the record had no outcome yet when Run answered")
    Set press = ""
    Set outcome = ""
    For tries = 1:1:60 {
        Set outcome = ##class(OcuDocket.Store.Press).%OpenId(id).Outcome
        If outcome '= "" Quit
        Hang 0.5
    }
    Do $$$AssertEquals(outcome, "applied", "within 30 seconds the change item ended the press applied")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), pressedAt, "and it is counted at its press time")
}

/// With the gate item disabled the command cannot be sent: Run answers no-outcome within the deadline, the record has no
/// outcome, the command never runs and the press is not counted. The gate item is enabled again after the test.
Method TestAPressWhoseCommandCannotBeSentAnswersNoOutcomeAndChangesNothing()
{
    Set ..GateOff = 1
    Set sc = ##class(Ens.Director).EnableConfigItem($Parameter("OcuDocket.Ops.GateItem", "ItemName"), 0, 1)
    Do $$$AssertStatusOK(sc, "the gate item is disabled")
    Set ticks = ##class(OcuDocket.Core.Clock).Ticks()
    Set sc = ..ShortPressIt("ok", 0, .press)
    Set elapsed = ##class(OcuDocket.Flow.Press).Since(ticks)
    Do $$$AssertStatusNotOK(sc, "a press that cannot be sent is an error status")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "no-outcome", "with the code no-outcome")
    Do $$$AssertTrue(elapsed <= 5, "Run answered within the deadline plus 2 seconds: " _ $FNumber(elapsed, "", 3) _ " s")
    Do $$$AssertTrue($IsObject(press), "the press record is answered")
    If $IsObject(press) {
        Do $$$AssertEquals(press.Outcome, "", "the record has no outcome")
        Do $$$AssertEquals(press.Command, ..#Press, "and it names the command")
    }
    Hang 3
    Do $$$AssertEquals($Get(^OcuDocket.Test("probe", "found")), "", "the command never ran")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), "", "and the press is not counted")
}

/// The id of the newest message header, 0 when there is none.
ClassMethod LastHeader() As %Integer
{
    Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(ID) FROM Ens.MessageHeader")
    Do rs.%Next()
    Quit +rs.%GetData(1)
}

/// The id of the newest row of the event log.
ClassMethod LastLog() As %Integer
{
    Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT MAX(ID) FROM Ens_Util.Log")
    Do rs.%Next()
    Quit +rs.%GetData(1)
}

/// Waits up to 10 seconds until the job of the call command for the issue has run its call: a refusal was sent after the header
/// base, or the event log holds, after the row mark, a text that names the issue (the warning of a call the product refused).
ClassMethod WaitForTheJob(base As %Integer, mark As %Integer, issueUid As %String) As %Boolean
{
    Set seen = 0
    For wait = 1:1:50 {
        Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM Ens_Util.Log WHERE ID > ? AND Text [ ?", mark, issueUid)
        Do rs.%Next()
        If (+rs.%GetData(1) > 0) || (..SentSince(base, "OcuDocket.Flow.Refusal") > 0) Set seen = 1 Quit
        Hang 0.2
    }
    Quit seen
}

/// The number of messages after the header base whose body is of the class.
ClassMethod SentSince(base As %Integer, class As %String) As %Integer
{
    Set rs = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM Ens.MessageHeader WHERE ID > ? AND MessageBodyClassName = ?", base, class)
    Do rs.%Next()
    Quit +rs.%GetData(1)
}

/// A press whose deadline is used up (Deadline 0) sends nothing: not the full-name lookup (FindFullName's guard) and not the
/// command (Run's guard). Run answers no-outcome at once, the record exists with no outcome, neither the lookup nor the command
/// reaches the change item (no message of their class is sent) or runs, the record's Who comes from the installer's record, and
/// the press is not counted. A send with no time left would queue both, and the command would run.
Method TestAPressWithNoTimeLeftSendsNeitherTheLookupNorTheCommand()
{
    Set account = $USERNAME
    Set old = ##class(OcuDocket.Core.Config).FullName(account)
    Set base = ..LastHeader()
    Set command = $ClassMethod(..#Press, "%New")
    Set command.Mode = "ok", command.Pause = 0
    Set ticks = ##class(OcuDocket.Core.Clock).Ticks()
    Set press = ""
    Try {
        Do ##class(OcuDocket.Core.Config).RecordFullName(account, "Zz Recorded Name")
        Set sc = $ClassMethod(..#ZeroPress, "Run", command, {"uid":"zz-chg-1","amountShown":"5"}, "Zz stated effect", .press)
    } Catch exception {
        Set sc = $$$ERROR($$$GeneralError, exception.DisplayString())
    }
    Set elapsed = ##class(OcuDocket.Flow.Press).Since(ticks)
    Do ##class(OcuDocket.Core.Config).RecordFullName(account, old)
    Do $$$AssertStatusNotOK(sc, "a press with no time left is an error status")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "no-outcome", "with the code no-outcome")
    Do $$$AssertTrue(elapsed <= 2, "Run answered at once: " _ $FNumber(elapsed, "", 3) _ " s")
    Do $$$AssertTrue($IsObject(press), "the press record is answered")
    If $IsObject(press) {
        Do $$$AssertEquals(press.Outcome, "", "the record has no outcome")
        Do $$$AssertEquals(press.Command, ..#Press, "and it names the command")
        Do $$$AssertEquals(press.Who, "Zz Recorded Name", "and Who is the full name the installer recorded, found without the lookup")
    }
    Hang 3
    Do $$$AssertEquals(..SentSince(base, "OcuDocket.Flow.FullNameLookup"), 0, "the full-name lookup was never sent")
    Do $$$AssertEquals(..SentSince(base, ..#Press), 0, "the command was never sent")
    Do $$$AssertEquals($Get(^OcuDocket.Test("probe", "found")), "", "the command never ran")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), "", "and the press is not counted")
    Set outcome = ..Send($ClassMethod(..#Feed, "%New"))
    Do $$$AssertEquals($Select($IsObject(outcome): outcome.Outcome, 1: ""), "applied", "the gate itself is up: a command sent through it is applied")
    Do $$$AssertEquals(..SentSince(base, ..#Feed), 1, "and its message is seen, so the counts above can see a send")
}

/// A press whose full-name lookup waits behind a busy change item until its deadline has passed answers no-outcome within the
/// deadline plus 2 seconds and does not send its command: the lookup waits no longer than the time left, and the time left is
/// taken again after the lookup. The busy command and the late lookup are drained before the test ends.
Method TestAPressWhoseLookupUsesUpItsDeadlineAnswersNoOutcomeAndSendsNoCommand()
{
    Set base = ..LastHeader()
    Set busy = $ClassMethod(..#Press, "%New")
    Set busy.Mode = "ok", busy.Pause = 6
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Gate).Queue(busy), "a command that keeps the change item busy for 6 seconds is queued")
    Set ticks = ##class(OcuDocket.Core.Clock).Ticks()
    Set sc = ..ShortPressIt("ok", 0, .press)
    Set elapsed = ##class(OcuDocket.Flow.Press).Since(ticks)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "no-outcome", "a press whose lookup used up its deadline answers no-outcome")
    Do $$$AssertTrue(elapsed <= 5, "Run answered within the deadline plus 2 seconds: " _ $FNumber(elapsed, "", 3) _ " s")
    Do $$$AssertTrue(elapsed >= 2, "after the lookup had waited for its deadline of 3 seconds (the product counts it in whole seconds, so at least 2): " _ $FNumber(elapsed, "", 3) _ " s")
    Set id = $Select($IsObject(press): press.%Id(), 1: "")
    Set press = ""
    Set outcome = ..Send($ClassMethod(..#Feed, "%New"))
    Do $$$AssertEquals($Select($IsObject(outcome): outcome.Outcome, 1: ""), "applied", "the change item answers again once the busy command and the lookup have run")
    Do $$$AssertEquals(..SentSince(base, "OcuDocket.Flow.FullNameLookup"), 1, "the full-name lookup was sent")
    Do $$$AssertEquals(..SentSince(base, ..#Press), 1, "and the press's own command never was: the one command sent is the busy one")
    Set record = $Select(id = "": "", 1: ##class(OcuDocket.Store.Press).%OpenId(id))
    Do $$$AssertEquals($Select($IsObject(record): record.Outcome, 1: "no record"), "", "the press record exists and has no outcome")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), "", "and the press is not counted")
}

Method TestAPressIsCountedAtItsPressTimeAndNotAtItsEnd()
{
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), "", "no press is counted")
    Set sc = ..PressIt(..#Press, "ok", 2, .press)
    Do $$$AssertStatusOK(sc, "the press is applied")
    Do $$$AssertTrue(press.EndedAt ] press.PressedAt, "it took long enough to end after it was pressed")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), press.PressedAt, "the first counted time is the press time")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).LatestPressAt(), press.PressedAt, "and so is the latest")
}

Method TestAnApplicationOfAnActionIsRecordedAndOfAnythingElseIsNot()
{
    Do $$$AssertStatusOK(..PressIt(..#Press, "ok", 0, .press), "an applied press of a command that is not an action")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ActionApplied(), 0, "records no action")
    Do $$$AssertStatusNotOK(..PressIt(..#ActionPress, "refuse", 0, .press), "a refused press of an action")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ActionApplied(), 0, "records none")
    Do $$$AssertStatusNotOK(..PressIt(..#ActionPress, "fail", 0, .press), "a failed press of an action")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ActionApplied(), 0, "records none either")
    Do $$$AssertStatusOK(..PressIt(..#ActionPress, "ok", 0, .press), "an applied press of an action")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ActionApplied(), 1, "records that an action was applied")
}

Method TestARefusedPressReturnsItsCodeAndIsNeitherCountedNorMovesTheStateVersion()
{
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set sc = ..PressIt(..#Press, "refuse", 0, .press)
    Do $$$AssertStatusNotOK(sc, "a refused press is an error status")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "not-open", "which carries the code the command refused with")
    Do $$$AssertEquals(press.Outcome, "refused", "the record says refused")
    Do $$$AssertEquals(press.Code, "not-open", "with the code")
    Do $$$AssertTrue(press.EndedAt '= "", "and is ended")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "the command said it changed something, but a refused press moves nothing")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), "", "and is not counted")
}

Method TestAFailedPressAnswersInternalWithNoFailureTextIsCountedAndMovesNothing()
{
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set sc = ..PressIt(..#Press, "fail", 0, .press)
    Do $$$AssertStatusNotOK(sc, "a failed press is an error status")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "internal", "with the code internal")
    Do $$$AssertEquals($System.Status.GetErrorText(sc) [ "ZZ-CHANGE-FAILURE-TEXT", 0, "and none of the command's text")
    Do $$$AssertEquals(press.Outcome, "failed", "the record says failed")
    Do $$$AssertEquals(press.Code, "", "with no code")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "a failed press moves nothing, whatever the command said")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).FirstPressAt(), press.PressedAt, "but it is counted")
}

/// DW-181: a failed command of a class whose KeepsWrites is 1 keeps what it changed, so the version moves and the outcome says
/// Changed 1, whether the run returned an error or threw; a failed command that does not keep its writes moves nothing.
Method TestAFailedCommandThatKeepsItsWritesMovesTheStateVersion()
{
    Do $$$AssertEquals(+$Parameter("OcuDocket.Flow.Command", "KeepsWrites"), 0, "a command does not keep its writes unless it says so")
    Do $$$AssertEquals(+$Parameter("OcuDocket.Flow.Recompute", "KeepsWrites"), 1, "the recompute keeps its writes")
    Do $$$AssertEquals(+$Parameter("OcuDocket.Flow.Reconcile", "KeepsWrites"), 1, "the reconcile keeps its writes")
    For mode = "fail", "throw" {
        Set number = ##class(OcuDocket.Store.State).ChangeNumber()
        Set command = $ClassMethod(..#Keeps, "%New")
        Set command.Mode = mode
        Set outcome = ..Send(command)
        Do $$$AssertEquals(outcome.Outcome, "failed", mode _ ": a command that keeps its writes fails")
        Do $$$AssertEquals(outcome.Changed, 1, mode _ ": and its outcome says that it changed what a reader sees")
        Do $$$AssertEquals(outcome.Code, "", mode _ ": with no code")
        Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, mode _ ": and the state version moved by one")
        Set number = ##class(OcuDocket.Store.State).ChangeNumber()
        Set command = $ClassMethod(..#Loses, "%New")
        Set command.Mode = mode
        Set outcome = ..Send(command)
        Do $$$AssertEquals(outcome.Outcome, "failed", mode _ ": a command that does not keep its writes fails")
        Do $$$AssertEquals(outcome.Changed, 0, mode _ ": and its outcome says that it changed nothing")
        Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, mode _ ": and the state version did not move")
    }
}

/// A command that keeps its writes and ends with a coded error before it wrote anything (changed 0) is refused: it changed
/// nothing a reader sees, so its version does not move and its outcome says Changed 0.
Method TestARefusedCommandThatKeepsItsWritesMovesNothing()
{
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set command = $ClassMethod(..#Keeps, "%New")
    Set command.Mode = "refuse"
    Set outcome = ..Send(command)
    Do $$$AssertEquals(outcome.Outcome, "refused", "a command that keeps its writes and ends with a known code before it wrote is refused")
    Do $$$AssertEquals(outcome.Code, "not-open", "with its code")
    Do $$$AssertEquals(outcome.Changed, 0, "and its outcome says that it changed nothing")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "and the state version did not move")
}

/// DW-204: a coded error after a write. A command whose class keeps its writes, that reported changed 1 and then returned the
/// product client's coded not-found, fails with that code, Changed 1, the version moved by one and the error in the event log; the
/// same error from a command that does not keep its writes is a refusal that changed nothing.
Method TestACodedErrorAfterAWriteFailsKeepsItsCodeAndMovesTheStateVersion()
{
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set mark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Set command = $ClassMethod(..#Keeps, "%New")
    Set command.Mode = "notfound"
    Set outcome = ..Send(command)
    Do $$$AssertEquals(outcome.Outcome, "failed", "kept: a command that wrote and then met a coded error fails")
    Do $$$AssertEquals(outcome.Code, "not-found", "kept: with the code")
    Do $$$AssertEquals(outcome.Changed, 1, "kept: its outcome says that it changed what a reader sees")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number + 1, "kept: and the state version moved by one")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens_Util.Log WHERE ID > ? AND Type = 2 AND Text [ 'OcuDocket coded error: not-found'", mark)
    Do result.%Next()
    Do $$$AssertEquals(result.n, 1, "kept: the error is in the event log, once")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set command = $ClassMethod(..#Keeps, "%New")
    Set command.Mode = "refuse"
    Set outcome = ..Send(command)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "refused|not-open|0", "before a write: a coded error is a refusal with Changed 0")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "before a write: and the state version did not move")
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set command = $ClassMethod(..#Loses, "%New")
    Set command.Mode = "notfound"
    Set outcome = ..Send(command)
    Do $$$AssertEquals(outcome.Outcome _ "|" _ outcome.Code _ "|" _ outcome.Changed, "refused|not-found|0", "not kept: a command that does not keep its writes is refused, with Changed 0")
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "not kept: and the state version did not move")
}

/// With the stack's ready marker held away the change item cannot answer the name lookup or run the command, so Who is the
/// full name the installer recorded for the account, and with none recorded, the account's name. The marker and the record are
/// put back before the answers are judged.
Method TestWhoFallsBackToTheInstallersRecordAndThenToTheAccountName()
{
    Set account = $USERNAME
    Set folder = ##class(OcuDocket.Core.SavedCopy).Folder()
    Set ready = folder _ "ready", held = folder _ "ready-held-by-test"
    Do $$$AssertTrue((folder '= "") && ##class(%File).Exists(ready), "the stack's ready marker is there")
    If (account = "") || '##class(%File).Exists(ready) Quit
    Set old = ##class(OcuDocket.Core.Config).FullName(account)
    Set number = ##class(OcuDocket.Store.State).ChangeNumber()
    Set moved = ##class(%File).Rename(ready, held)
    Set with = "", without = "", scWith = "", scWithout = ""
    If moved {
        Try {
            Do ##class(OcuDocket.Core.Config).RecordFullName(account, "Zz Recorded Name")
            Set scWith = ..PressIt(..#Press, "ok", 0, .with)
            Do ##class(OcuDocket.Core.Config).RecordFullName(account, "")
            Set scWithout = ..PressIt(..#Press, "ok", 0, .without)
        } Catch exception {
            Do $$$AssertEquals(exception.DisplayString(), "", "the press helper answers without an error")
        }
        Do ##class(%File).Rename(held, ready)
    }
    Do ##class(OcuDocket.Core.Config).RecordFullName(account, old)
    Do $$$AssertTrue(moved, "the ready marker was held away")
    Do $$$AssertTrue(##class(%File).Exists(ready), "and is back")
    If $IsObject(with) && $IsObject(without) {
        Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(scWith), "not-ready", "not ready: the press is refused with not-ready")
        Do $$$AssertEquals(with.Outcome, "refused", "the record says refused")
        Do $$$AssertEquals(with.Who, "Zz Recorded Name", "and Who is the full name the installer recorded")
        Do $$$AssertEquals(without.Who, account, "with no record, Who is the account's name")
        Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(scWithout), "not-ready", "and the press is refused again")
    } Else {
        Do $$$AssertTrue(0, "both presses were answered")
    }
    Do $$$AssertEquals(##class(OcuDocket.Store.State).ChangeNumber(), number, "a press that is not open moves nothing")
}

/// A started change item starts the reconcile's memory empty (Changes.OnInit): the next failure of a kind warns at once, and the
/// next run takes the kinds in their own order.
Method TestAStartedItemForgetsTheReconcilesWarnings()
{
    Set ^||OcuDocketReconcile("warned", "zz-test-kind") = "2026-12-11T00:00:00Z", ^||OcuDocketReconcile("from") = "zz-test-kind"
    Set host = ##class(OcuDocket.Flow.Changes).%New($Parameter("OcuDocket.Ops.ChangesItem", "ItemName"))
    Do $$$AssertStatusOK(host.OnInit(), "the item starts")
    Do $$$AssertEquals($Data(^||OcuDocketReconcile), 0, "and its memory of the warnings and of the next run's first kind is empty")
}

}
