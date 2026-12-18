/// Pins the parts of the press helper and of the press record that need no production: the channel of a press (screen or mcp
/// from the X-OcuDocket-Channel header, else API), that Run refuses every channel with changes-stopped while changes are stopped
/// (no press record, nothing sent), what Store.Press writes and ends, and that the press deadline is under the web gateway's
/// timeout in the instance's CSP.ini. It needs an instance whose web gateway keeps its CSP.ini under the install directory
/// (csp/bin), as a stack's does, and nothing else, and it deletes the press records it makes. Open, Await, Answer, Pending, Fill and Version are pinned here too. The press through the gate is
/// pinned in ChangesTest (a stack). Await's waits are timed with Core.Clock.Ticks (a duration), beside the whole-second start that
/// Await takes. A press record holds the largest effect a candidate may state (4 lines at the worked maxima, 1,005 characters), and
/// Begin refuses one over its 1024 characters. Pending matches by the id of one record: its command, its uid and an empty outcome
/// are each part of the match.
Class OcuDocket.Test.Flow.PressTest Extends %UnitTest.TestCase
{

/// Deletes every record the class's tests make, also when a test ended early.
Method OnAfterOneTest(testname As %String) As %Status
{
    Do ##class(%SQL.Statement).%ExecDirect(, "DELETE FROM OcuDocket_Store.Press WHERE Command IN ('OcuDocket.Test.Flow.ZzPurePress', 'OcuDocket.Test.Flow.ZzStoppedPress', 'OcuDocket.Test.Flow.ZzOtherPress') OR Command = 'OcuDocket.Flow.Refusal'")
    Quit $$$OK
}

/// The channel of a request that carries the header with the value, or of no request when hasRequest is 0.
ClassMethod ChannelOf(value As %String, hasRequest As %Boolean = 1) As %String
{
    New %request
    Kill %request
    If hasRequest {
        Set %request = ##class(%CSP.Request).%New()
        If value '= "" Do %request.InsertCgiEnv(##class(OcuDocket.Flow.Press).#ChannelHeader, value)
    }
    Quit ##class(OcuDocket.Flow.Press).Channel()
}

Method TestTheChannelIsScreenOrMcpFromTheHeaderElseApi()
{
    Do $$$AssertEquals(..ChannelOf("screen"), "screen", "the header screen gives screen")
    Do $$$AssertEquals(..ChannelOf("mcp"), "mcp", "the header mcp gives mcp")
    Do $$$AssertEquals(..ChannelOf("bogus"), "API", "any other value gives API")
    Do $$$AssertEquals(..ChannelOf("Screen"), "API", "a value is read as written: another case gives API")
    Do $$$AssertEquals(..ChannelOf("mcp "), "API", "so does a value with a trailing space")
    Do $$$AssertEquals(..ChannelOf(""), "API", "no header gives API")
    Do $$$AssertEquals(..ChannelOf("", 0), "API", "no request at all gives API")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Press).#ChannelHeader, "HTTP_X_OCUDOCKET_CHANNEL", "the header is the one the contract declares")
}

/// The smallest Server_Response_Timeout the web gateway's CSP.ini holds, or 0 when the file holds none.
ClassMethod GatewayTimeout() As %Integer
{
    Set file = ##class(%Stream.FileCharacter).%New()
    Set sc = file.LinkToFile($System.Util.InstallDirectory() _ "csp/bin/CSP.ini")
    Set smallest = 0
    If $$$ISERR(sc) Quit smallest
    While 'file.AtEnd {
        Set line = $ZStrip(file.ReadLine(), "<>W")
        If $Piece(line, "=", 1) '= "Server_Response_Timeout" Continue
        Set value = +$Piece(line, "=", 2)
        If (value > 0) && ((smallest = 0) || (value < smallest)) Set smallest = value
    }
    Quit smallest
}

Method TestTheDeadlineIsAtLeastTenSecondsUnderTheWebGatewaysTimeout()
{
    Set timeout = ..GatewayTimeout()
    Do $$$AssertTrue(timeout > 0, "the gateway's CSP.ini holds a Server_Response_Timeout")
    Set deadline = ##class(OcuDocket.Flow.Press).#Deadline
    Do $$$AssertTrue(deadline > 0, "the press has a deadline")
    Do $$$AssertTrue(deadline + 10 <= timeout, "the deadline of " _ deadline _ " seconds is at least 10 seconds under the gateway's " _ timeout)
}

/// While changes are stopped, Run answers changes-stopped on each channel before it writes a record, and sends nothing.
Method TestRunRefusesEveryChannelWithChangesStoppedAndWritesNoRecord()
{
    Kill ^||PressStateSaved
    Merge ^||PressStateSaved = ^OcuDocket.State
    Kill ^OcuDocket.Test("stoppedPressRan")
    Set name = "OcuDocket.Test.Flow.ZzStoppedPress"
    Set sc = ##class(OcuDocket.Test.Core.ClassFixture).Create(name, ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "StoppedSource", name, "", "0"))
    Do $$$AssertStatusOK(sc, "the test command compiles")
    If $$$ISERR(sc) {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(name)
        Quit
    }
    Set command = $ClassMethod(name, "%New")
    Try {
        Do ##class(OcuDocket.Store.State).StopChanges()
        Set count = ..Records()
        For channel = "screen", "mcp", "" {
            New %request
            Kill %request
            Set %request = ##class(%CSP.Request).%New()
            If channel '= "" Do %request.InsertCgiEnv(##class(OcuDocket.Flow.Press).#ChannelHeader, channel)
            Set sc = ##class(OcuDocket.Flow.Press).Run(command, {"uid": "zz-press-stopped"}, "Zz effect", .press)
            Set shown = $Select(channel = "": "API", 1: channel)
            Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(sc), "changes-stopped", shown _ ": Run answers changes-stopped")
            Do $$$AssertEquals(press, "", shown _ ": there is no press record")
            Do $$$AssertEquals(command.PressId, "", shown _ ": the command was not sent (it holds no press id)")
        }
        Do $$$AssertEquals(..Records(), count, "no press record was written on any channel")
        Do $$$AssertEquals($Get(^OcuDocket.Test("stoppedPressRan")), "", "and the command did not run")
    } Catch ex {
        Do $$$AssertTrue(0, "the refusal raised " _ ex.DisplayString())
    }
    Kill ^OcuDocket.State
    Merge ^OcuDocket.State = ^||PressStateSaved
    Kill ^||PressStateSaved
    Kill ^OcuDocket.Test("stoppedPressRan")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(name)
}

/// A command that is never sent: while changes are stopped Run refuses before it is.
XData StoppedSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Flow.Command
    {
    Parameter Step = "@STEP@";
    Method Run(context As OcuDocket.Core.Context, Output changed As %Boolean) As %Status
    {
        Set changed = 0
        Set ^OcuDocket.Test("stoppedPressRan") = 1
        Quit $$$OK
    }
    }
}

/// The number of press records.
ClassMethod Records() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) FROM OcuDocket_Store.Press")
    Do result.%Next()
    Quit result.%GetData(1)
}

Method TestTheTimeLeftOfADeadlineCountsDownToZeroAndNoFurther()
{
    Set started = ##class(OcuDocket.Flow.Press).Seconds()
    Set left = ##class(OcuDocket.Flow.Press).TimeLeft(started, 10)
    Do $$$AssertTrue((left >= 9) && (left <= 10), "a press that has just started has its whole deadline left, got " _ left)
    Do $$$AssertEquals(##class(OcuDocket.Flow.Press).TimeLeft(started - 10, 10), 0, "a deadline that has just passed leaves 0")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Press).TimeLeft(started - 100, 10), 0, "a deadline long past leaves 0, never less")
}

Method TestTheSecondsOfAPressFollowTheClockInWholeSecondsAcrossDays()
{
    Set had = $Data(^OcuDocket.Clock("testOffset")), saved = $Get(^OcuDocket.Clock("testOffset"))
    Try {
        Set ^OcuDocket.Clock("testOffset") = 0
        Set before = ##class(OcuDocket.Flow.Press).Seconds()
        Set ^OcuDocket.Clock("testOffset") = 200000
        Set after = ##class(OcuDocket.Flow.Press).Seconds()
    } Catch ex {
        Do $$$AssertTrue(0, "reading the seconds raised " _ ex.DisplayString())
    }
    If had {
        Set ^OcuDocket.Clock("testOffset") = saved
    } Else {
        Kill ^OcuDocket.Clock("testOffset")
    }
    Do $$$AssertTrue(($Get(after) - $Get(before) >= 200000) && ($Get(after) - $Get(before) <= 200001), "an offset of 200000 seconds moves the seconds by 200000, got " _ ($Get(after) - $Get(before)))
}

Method TestSinceCountsSecondsWithFractions()
{
    Set ticks = ##class(OcuDocket.Core.Clock).Ticks()
    Hang 0.3
    Set since = ##class(OcuDocket.Flow.Press).Since(ticks)
    Do $$$AssertTrue((since >= 0.25) && (since < 5) && ((since # 1) '= 0), "Since counts the 0.3 s of a Hang in seconds with a fraction, got " _ since)
}

Method TestSecondsOfAnInstantIsItsWholeSecondsSince1840()
{
    Do $$$AssertEquals(##class(OcuDocket.Flow.Press).SecondsOf("1841-01-01T00:00:01Z"), 86401, "1841-01-01T00:00:01Z is day 1 and 1 s (86401 s)")
    Set difference = ##class(OcuDocket.Flow.Press).SecondsOf(##class(OcuDocket.Core.Clock).Now()) - ##class(OcuDocket.Flow.Press).Seconds()
    Do $$$AssertTrue((difference >= -5) && (difference <= 0), "the seconds of the clock's instant are Seconds, read up to 5 s later on a stalled runner, got " _ difference)
}

Method TestBeginWritesAnOpenRecordWithTheInstantOfThePress()
{
    Set sc = ##class(OcuDocket.Store.Press).Begin("zz-press-pure", "mcp", "OcuDocket.Test.Flow.ZzPurePress", "{""oldValue"":""14""}", "Zz effect", .id)
    Do $$$AssertStatusOK(sc, "Begin saves the record")
    Do $$$AssertTrue(id '= "", "and returns its id")
    Set record = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertTrue($IsObject(record), "the record can be opened by that id")
    If $IsObject(record) {
        Do $$$AssertEquals(record.Who, "zz-press-pure", "who")
        Do $$$AssertEquals(record.Channel, "mcp", "the channel")
        Do $$$AssertEquals(record.Command, "OcuDocket.Test.Flow.ZzPurePress", "the command")
        Do $$$AssertEquals(record.RestsOn, "{""oldValue"":""14""}", "what it rests on")
        Do $$$AssertEquals(record.StatedEffect, "Zz effect", "the stated effect")
        Do $$$AssertTrue(record.PressedAt?4N1"-"2N1"-"2N1"T"2N1":"2N1":"2N1"Z", "the instant of the press is ISO 8601 UTC with a Z")
        Do $$$AssertEquals(record.Outcome _ "|" _ record.Code _ "|" _ record.LogEntry _ "|" _ record.EndedAt, "|||", "the outcome, the code, the log entry and the end are empty until the change item ends it")
    }
    Do ..Forget(id)
}

Method TestEndWritesTheOutcomeAndTheEndAndAnswersThePressInstant()
{
    Do ##class(OcuDocket.Store.Press).Begin("zz-press-pure", "API", "OcuDocket.Test.Flow.ZzPurePress", "{}", "", .id)
    Set sc = ##class(OcuDocket.Store.Press).End(id, "refused", "not-open", .pressedAt)
    Do $$$AssertStatusOK(sc, "End saves the record")
    Set record = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(record.Outcome, "refused", "the outcome")
    Do $$$AssertEquals(record.Code, "not-open", "the code of a refusal")
    Do $$$AssertTrue(record.EndedAt '= "", "the instant it ended")
    Do $$$AssertEquals(pressedAt, record.PressedAt, "the instant of the press is answered, not the end")
    Do $$$AssertEquals(record.LogEntry, "", "the log entry stays empty until step 2a")
    Do ##class(OcuDocket.Store.Press).End(id, "applied", "", .again)
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(id).Code, "", "an applied end carries no code")
    Do ..Forget(id)
    Do $$$AssertStatusNotOK(##class(OcuDocket.Store.Press).End(id, "applied", "", .none), "ending a record that is not there is an error")
    Do $$$AssertEquals(none, "", "with no press instant")
}

Method TestSetWhoReplacesOnlyTheName()
{
    Do ##class(OcuDocket.Store.Press).Begin("zz-press-pure", "screen", "OcuDocket.Test.Flow.ZzPurePress", "{}", "effect", .id)
    Do $$$AssertStatusOK(##class(OcuDocket.Store.Press).SetWho(id, "Zz Full Name"), "SetWho saves")
    Set record = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(record.Who _ "|" _ record.Channel _ "|" _ record.StatedEffect _ "|" _ record.Outcome, "Zz Full Name|screen|effect|", "only the name changed, and the record is still open")
    Do ..Forget(id)
    Do $$$AssertStatusNotOK(##class(OcuDocket.Store.Press).SetWho(id, "x"), "a record that is not there is an error")
}

/// The record of a press made as the press helper makes it, with the command and the uid it rests on.
ClassMethod Make(command As %String, uid As %String) As %String
{
    Do ##class(OcuDocket.Store.Press).Begin("zz-press-pure", "API", command, {"uid": (uid), "optionId": "cancel", "amountShown": "5.00"}.%ToJSON(), "[]", .id)
    Quit id
}

Method TestOpenWritesTheRecordAndNamesItOnTheCommandAndRefusesWhileChangesAreStopped()
{
    Set command = ##class(OcuDocket.Flow.Refusal).%New()
    Set count = ..Records()
    Set sc = ##class(OcuDocket.Flow.Press).Open(command, {"uid": "zz-press-open"}, "[]", .id, .started)
    Do $$$AssertStatusOK(sc, "Open succeeds")
    Do $$$AssertEquals(..Records(), count + 1, "it wrote one record")
    Do $$$AssertEquals(command.PressId, id, "and set the command's PressId")
    Set record = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(record.Command _ "|" _ record.RestsOn _ "|" _ record.StatedEffect _ "|" _ record.Outcome, "OcuDocket.Flow.Refusal|{""uid"":""zz-press-open""}|[]|", "the record holds the command, what it rests on and the effect, and no outcome")
    Do $$$AssertTrue(started > 0, "started is the seconds of the write")
    Do ##class(OcuDocket.Store.Press).%DeleteId(id)
    Kill ^||PressStateSaved
    Merge ^||PressStateSaved = ^OcuDocket.State
    Try {
        Do ##class(OcuDocket.Store.State).StopChanges()
        Set count = ..Records()
        Set stopped = ##class(OcuDocket.Flow.Press).Open(##class(OcuDocket.Flow.Refusal).%New(), {"uid": "zz-press-open"}, "[]", .none, .never)
        Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(stopped), "changes-stopped", "while changes are stopped Open answers changes-stopped")
        Do $$$AssertEquals(..Records(), count, "and writes no record")
    } Catch ex {
        Do $$$AssertTrue(0, "Open while stopped raised " _ ex.DisplayString())
    }
    Kill ^OcuDocket.State
    Merge ^OcuDocket.State = ^||PressStateSaved
    Kill ^||PressStateSaved
}

Method TestAwaitReturnsAtOnceWithAnOutcomeAndOtherwiseWaitsOutTheDeadline()
{
    Set id = ..Make("OcuDocket.Test.Flow.ZzPurePress", "zz-press-await")
    Set now = ##class(OcuDocket.Flow.Press).Seconds()
    Set sc = ##class(OcuDocket.Flow.Press).Await(id, now - 100, .press)
    Do $$$AssertStatusOK(sc, "a record is read")
    Do $$$AssertEquals(press.Outcome, "", "a record with no outcome after its deadline is returned as it is")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(##class(OcuDocket.Flow.Press).Answer(press)), "no-outcome", "which answers no-outcome")
    Set start = ##class(OcuDocket.Flow.Press).Seconds()
    Set ticks = ##class(OcuDocket.Core.Clock).Ticks()
    Set sc = ##class(OcuDocket.Flow.Press).Await(id, start - ##class(OcuDocket.Flow.Press).#Deadline + 2, .press)
    Set waited = ##class(OcuDocket.Flow.Press).Since(ticks)
    Do $$$AssertTrue((waited >= 1) && (waited <= 4), "a record with about 2 seconds left is waited for (the product counts whole seconds, so at least 1), not longer: " _ $FNumber(waited, "", 3) _ " s")
    Do ##class(OcuDocket.Store.Press).End(id, "applied", "", .pressedAt)
    Set start = ##class(OcuDocket.Flow.Press).Seconds()
    Set ticks = ##class(OcuDocket.Core.Clock).Ticks()
    Set sc = ##class(OcuDocket.Flow.Press).Await(id, start, .press)
    Do $$$AssertEquals(press.Outcome, "applied", "a record with an outcome is returned")
    Set waited = ##class(OcuDocket.Flow.Press).Since(ticks)
    Do $$$AssertTrue(waited <= 1, "at once: " _ $FNumber(waited, "", 3) _ " s")
    Do $$$AssertStatusNotOK(##class(OcuDocket.Flow.Press).Await("999999999", start, .none), "a record that is not there is an error")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(##class(OcuDocket.Flow.Press).Answer(none)), "internal", "and answers internal")
    Do ..Forget(id)
}

Method TestAnswerMapsTheRecordToItsStatus()
{
    Set id = ..Make("OcuDocket.Test.Flow.ZzPurePress", "zz-press-answer")
    Do ##class(OcuDocket.Store.Press).End(id, "applied", "", .pressedAt)
    Do $$$AssertStatusOK(##class(OcuDocket.Flow.Press).Answer(##class(OcuDocket.Store.Press).%OpenId(id)), "applied is OK")
    Do ##class(OcuDocket.Store.Press).End(id, "refused", "not-open", .pressedAt)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(##class(OcuDocket.Flow.Press).Answer(##class(OcuDocket.Store.Press).%OpenId(id))), "not-open", "refused is its code")
    Do ##class(OcuDocket.Store.Press).End(id, "failed", "", .pressedAt)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(##class(OcuDocket.Flow.Press).Answer(##class(OcuDocket.Store.Press).%OpenId(id))), "internal", "failed is internal")
    Do ##class(OcuDocket.Store.Press).End(id, "refused", "no-such-code", .pressedAt)
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(##class(OcuDocket.Flow.Press).Answer(##class(OcuDocket.Store.Press).%OpenId(id))), "internal", "a refusal with a code the contract does not list is internal")
    Do ..Forget(id)
}

Method TestPendingIsTrueOnlyForTheRecordNamedWhenItIsOfTheCommandAndTheUidWithNoOutcome()
{
    Set command = "OcuDocket.Test.Flow.ZzPurePress"
    Set first = ..Make(command, "zz-press-pending")
    Set second = ..Make(command, "zz-press-pending")
    Set other = ..Make("OcuDocket.Test.Flow.ZzOtherPress", "zz-press-pending")
    Set elsewhere = ..Make(command, "zz-press-pending-other")
    Set blank = ..Make(command, "")
    Do $$$AssertTrue(##class(OcuDocket.Store.Press).Pending(command, "zz-press-pending", first), "the first record matches")
    Do $$$AssertTrue(##class(OcuDocket.Store.Press).Pending(command, "zz-press-pending", second), "and so does the second: the id names the record, not the oldest")
    Do $$$AssertNotTrue(##class(OcuDocket.Store.Press).Pending(command, "zz-press-pending", other), "a record of another command is not a match")
    Do $$$AssertTrue(##class(OcuDocket.Store.Press).Pending("OcuDocket.Test.Flow.ZzOtherPress", "zz-press-pending", other), "the command is part of the match")
    Do $$$AssertNotTrue(##class(OcuDocket.Store.Press).Pending(command, "zz-press-pending", elsewhere), "a record that rests on another uid is not a match")
    Do $$$AssertTrue(##class(OcuDocket.Store.Press).Pending(command, "zz-press-pending-other", elsewhere), "the uid is part of the match")
    Do ##class(OcuDocket.Store.Press).End(first, "refused", "not-open", .pressedAt)
    Do $$$AssertNotTrue(##class(OcuDocket.Store.Press).Pending(command, "zz-press-pending", first), "a refused record is not a match")
    Do ##class(OcuDocket.Store.Press).End(second, "applied", "", .pressedAt)
    Do $$$AssertNotTrue(##class(OcuDocket.Store.Press).Pending(command, "zz-press-pending", second), "an applied record is not a match")
    Do $$$AssertNotTrue(##class(OcuDocket.Store.Press).Pending(command, "zz-press-pending", "999999999"), "an id with no record is not a match")
    Do $$$AssertNotTrue(##class(OcuDocket.Store.Press).Pending(command, "zz-press-pending", ""), "an empty id matches nothing")
    Do $$$AssertNotTrue(##class(OcuDocket.Store.Press).Pending(command, "", blank), "an empty uid matches nothing, not even a record that rests on no uid")
    Do $$$AssertNotTrue(##class(OcuDocket.Store.Press).Pending("", "zz-press-pending-other", elsewhere), "an empty command matches nothing")
    For each = first, second, other, elsewhere, blank {
        Do ..Forget(each)
    }
}

/// QA, DW-747 (R-4): Pending gives in pressedAt the record's PressedAt when it answers 1, and empty for every record it refuses.
Method TestPendingGivesThePressedAtOfTheRecordItAcceptsAndNothingForOneItRefuses()
{
    Set command = "OcuDocket.Test.Flow.ZzPurePress", uid = "zz-press-pressed-at", at = "2026-12-11T10:00:00Z"
    Set id = ..Make(command, uid)
    Set update = ##class(%SQL.Statement).%ExecDirect(, "UPDATE OcuDocket_Store.Press SET PressedAt = ? WHERE %ID = ?", at, id)
    Do $$$AssertTrue(update.%SQLCODE >= 0, "the record was pressed at " _ at)
    Set pressedAt = "stale"
    Do $$$AssertTrue(##class(OcuDocket.Store.Press).Pending(command, uid, id, .pressedAt), "the record is pending")
    Do $$$AssertEquals(pressedAt, at, "pressedAt is the record's PressedAt")
    Set pressedAt = "stale"
    Do $$$AssertTrue(##class(OcuDocket.Store.Press).Pending(command, uid, id), "a call without the output is as before")
    Set pressedAt = "stale"
    Do $$$AssertNotTrue(##class(OcuDocket.Store.Press).Pending(command, "zz-press-pressed-at-other", id, .pressedAt), "a record that rests on another uid is not a match")
    Do $$$AssertEquals(pressedAt, "", "and pressedAt is empty")
    Set pressedAt = "stale"
    Do $$$AssertNotTrue(##class(OcuDocket.Store.Press).Pending("OcuDocket.Test.Flow.ZzOtherPress", uid, id, .pressedAt), "a record of another command is not a match")
    Do $$$AssertEquals(pressedAt, "", "and pressedAt is empty")
    Set pressedAt = "stale"
    Do $$$AssertNotTrue(##class(OcuDocket.Store.Press).Pending(command, uid, "", .pressedAt), "an empty id matches nothing")
    Do $$$AssertEquals(pressedAt, "", "and pressedAt is empty")
    Do ##class(OcuDocket.Store.Press).End(id, "applied", "", .ended)
    Set pressedAt = "stale"
    Do $$$AssertNotTrue(##class(OcuDocket.Store.Press).Pending(command, uid, id, .pressedAt), "a record with an outcome is not a match")
    Do $$$AssertEquals(pressedAt, "", "and pressedAt is empty")
    Do ..Forget(id)
}

/// AC 1 (DW-412 neighbor, E10 A-4): the largest effect a candidate may state, 4 lines at the worked maxima (name 80, text 32,
/// value 16: 250 characters a line, 1,005 with the brackets and commas), fits the record's StatedEffect of 1024 characters, and a
/// longer one is refused by Begin.
Method TestARecordHoldsTheLargestEffectACandidateMayStateAndRefusesOneThatIsLonger()
{
    Set name = $Translate($Justify("", 80), " ", "n"), text = $Translate($Justify("", 32), " ", "t"), value = $Translate($Justify("", 16), " ", "9")
    Set line = {"name": (name), "before": {"text": (text), "value": (value)}, "after": {"text": (text), "value": (value)}}
    Set lines = []
    For place = 1:1:4 {
        Do lines.%Push(line)
    }
    Set stated = lines.%ToJSON()
    Do $$$AssertEquals($Length(stated), 1005, "the worked maximum is 1,005 characters, under the 1024 of the property")
    Set sc = ##class(OcuDocket.Store.Press).Begin("zz-press-pure", "API", "OcuDocket.Test.Flow.ZzPurePress", "{}", stated, .id)
    Do $$$AssertStatusOK(sc, "a record holding it saves")
    Do $$$AssertEquals(##class(OcuDocket.Store.Press).%OpenId(id).StatedEffect, stated, "and keeps it whole")
    Do ..Forget(id)
    Set count = ..Records()
    Set sc = ##class(OcuDocket.Store.Press).Begin("zz-press-pure", "API", "OcuDocket.Test.Flow.ZzPurePress", "{}", stated _ $Translate($Justify("", 20), " ", "x"), .none)
    Do $$$AssertEquals($Length(stated) + 20, 1025, "an effect of 1,025 characters")
    Do $$$AssertStatusNotOK(sc, "is refused by Begin")
    Do $$$AssertEquals(..Records(), count, "and no record is written")
}

Method TestFillAndVersionWriteOnlyTheirOwnFields()
{
    Set id = ..Make("OcuDocket.Test.Flow.ZzPurePress", "zz-press-fill")
    Do $$$AssertStatusOK(##class(OcuDocket.Store.Press).Fill(id, "log-0007", "You canceled 3 lines.", "[{""id"":""k""}]"), "Fill saves")
    Do $$$AssertStatusOK(##class(OcuDocket.Store.Press).Version(id, "1-9"), "Version saves")
    Set record = ##class(OcuDocket.Store.Press).%OpenId(id)
    Do $$$AssertEquals(record.LogEntry _ "|" _ record.Sentence _ "|" _ record.Moved _ "|" _ record.StateVersion, "log-0007|You canceled 3 lines.|[{""id"":""k""}]|1-9", "the fields are written")
    Do $$$AssertEquals(record.Outcome _ "|" _ record.Code _ "|" _ record.EndedAt, "||", "and the record has no outcome: only End writes one")
    Do ..Forget(id)
    Do $$$AssertStatusNotOK(##class(OcuDocket.Store.Press).Fill(id, "", "", ""), "Fill of a record that is not there is an error")
    Do $$$AssertStatusNotOK(##class(OcuDocket.Store.Press).Version(id, "1-1"), "and so is Version")
}

/// Deletes the record the test made.
ClassMethod Forget(id As %String)
{
    If id '= "" Do ##class(OcuDocket.Store.Press).%DeleteId(id)
}

}
