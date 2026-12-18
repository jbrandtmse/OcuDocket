/// Pins GET /v1/feeds (OcuDocket.Api.Feeds), the health view of the weather feed, on an installed instance of a stack, with feed
/// commands sent through the gate; nothing asks a weather service. Each state of the stored feed events (none, only good
/// attempts, good and failed ones) gives its answer: the figures are the values of the feed health KPI through the KPI gate, one
/// request to the reader for the call, each equal to the SQL count of OcuFeedEvent; the types are the failed outcomes that have
/// any, in the order of the feed command's outcomes, with the catalog's names; the one line of an empty state is the catalog's
/// sentence and the types are empty with it; with no attempt and the weather source recorded empty that line is the one that says
/// the feed is switched off, and with a source recorded it is today's. The instant it counts since is the latest restore, else the install, never later
/// than the oldest stored attempt (the pure rule and the live call). A KPI read that fails and a KPI whose cube class is not
/// compiled answer internal (test declarations made from an XData and removed after). With the step health-view off the router
/// serves no feeds area (not-found) and the status call's features lack feeds; with it on they hold it. The whole body through
/// the router is one JSON document (its content type is the web server's, pinned over HTTP by ci/tier2/feeds.test.sh). Sentences
/// are compared with the catalog's, and the switched-off line and today's no-attempt line also with their golden texts. STACK
/// ONLY, NEVER A DEVELOPMENT SLOT: it switches steps 0, 1 and
/// health-view on and runs the declarations (ReadingsFixture.StepOne, put back when the class ends), stops the weather item while
/// it runs (started again at the end when it ran), changes the step record in one test (put back), saves the recorded weather
/// source before each test and puts it back after (the tests of the no-attempt line set it), compiles two test
/// declarations and writes and deletes feed events, readings, humid period records and feed messages. It runs only where an
/// install has ended. Each test starts with no feed event stored (it removes every stored one, whoever wrote it) and removes what
/// it wrote.
Class OcuDocket.Test.Api.FeedsTest Extends %UnitTest.TestCase
{

/// The helper that holds the feed command, rows and clean-up of the weather tests.
Parameter Weather = "OcuDocket.Test.Flow.WeatherTest";

/// The sibling whose class methods the tests reuse (the clock, the instant shift, the event count and the message mark and
/// clean-up).
Parameter Sibling = "OcuDocket.Test.BI.FeedHealthTest";

/// The declarations of the production items a run stops and starts again: the reconciler, which ReadingsFixture.StepOne pauses,
/// and the weather item, which stores a feed event at each attempt (on a stack installed with step 1 and a weather source) while
/// the tests count the stored ones.
Parameter ReconcilerItem = "OcuDocket.Ops.ReconcilerItem";

Parameter WeatherItem = "OcuDocket.Ops.WeatherItem";

/// The steps the tests run under.
Parameter Steps = "0 1 health-view";

/// The test declaration of a feed health KPI whose cube class is not compiled.
Parameter Absent = "OcuDocket.Test.Api.ZzFeedsAbsent";

XData AbsentSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.FeedHealthKpi
    {
    Parameter Step = "@STEP@";
    Parameter CubeName = "OcuZzFeedAbsent";
    Parameter CubeClass = "OcuDocket.BI.OcuZzFeedAbsent";
    }
}

/// The test declaration of a feed health KPI whose cube class is compiled but whose KPI the product does not hold: its read fails.
Parameter Missing = "OcuDocket.Test.Api.ZzFeedsMissing";

XData MissingSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.FeedHealthKpi
    {
    Parameter Step = "@STEP@";
    Parameter HealthName = "OcuZzFeedMissing";
    }
}

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

/// Whether the weather item ran before the class stopped it.
Property WeatherRan As %Boolean [ InitialExpression = 0 ];

/// The marks of the readings, the humid period records and the message headers before the class ran, and of the feed events:
/// 0, since a state of the feed (no attempt, no error, errors) is the whole table, so every test starts with no stored feed
/// event, whatever another class left, and removes all it stored.
Property EventMark As %Integer;

Property ReadingMark As %Integer;

Property PeriodMark As %Integer;

Property HeaderMark As %Integer;

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set fixture = "OcuDocket.Test.Product.ReadingsFixture"
    Set sc = $ClassMethod(fixture, "StepOne")
    If $$$ISERR(sc) Quit sc
    Set ^OcuDocket.Config("steps") = ..#Steps
    Set sc = ##class(OcuDocket.Ops.Installer).RunDeclarations()
    If $$$ISOK(sc) Set sc = ..StopWeather(.ran)
    Set ..WeatherRan = +$Get(ran)
    If $$$ISERR(sc) {
        Do ..StartAgain(..WeatherRan)
        Do $ClassMethod(fixture, "Restore")
        Quit sc
    }
    Set ..EventMark = 0
    Set ..ReadingMark = $ClassMethod(fixture, "Mark", "OcuHumidityReading")
    Set ..PeriodMark = $ClassMethod(fixture, "Mark", "OcuHumidPeriod")
    Set ..HeaderMark = $ClassMethod(..#Sibling, "HeaderTop")
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    If ..Ready {
        Do ..Seams()
        Do ..Clean()
    }
    Do ##class(OcuDocket.Test.Product.ReadingsFixture).Restore()
    Do ..StartAgain(..WeatherRan)
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketTest("weatherSource")
    If $Data(^OcuDocket.Config("weatherSource"))#2 Set ^||OcuDocketTest("weatherSource") = ^OcuDocket.Config("weatherSource")
    If ..Ready {
        Set ^OcuDocket.Config("steps") = ..#Steps
        Do ..Clean()
    }
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If $Data(^||OcuDocketTest("weatherSource"))#2 {
        Set ^OcuDocket.Config("weatherSource") = ^||OcuDocketTest("weatherSource")
    } Else {
        Kill ^OcuDocket.Config("weatherSource")
    }
    Kill ^||OcuDocketTest("weatherSource")
    If ..Ready {
        Set ^OcuDocket.Config("steps") = ..#Steps
        Do ..Seams()
        Do ..Clean()
    }
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// Removes the two test declarations.
Method Seams()
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Absent)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Missing)
}

/// Removes every stored feed event and what a test wrote: see CleanAfter, for the marks this class took.
Method Clean()
{
    Do ..CleanAfter(..EventMark, ..ReadingMark, ..PeriodMark, ..HeaderMark)
}

/// Whether the item of the declaration runs.
ClassMethod Runs(declaration As %String) As %Boolean
{
    Quit ##class(OcuDocket.Product.Production).IsItemRunning($Parameter(declaration, "ItemName"))
}

/// Whether the reconciler and the weather item run, as <reconciler>|<weather>, 1 or 0 each: what StartAgain takes, for
/// ci/tier2/feeds.test.sh, which prepares the stack in one session and cleans up in another, where ReadingsFixture.Restore
/// cannot resume the reconciler that ReadingsFixture.StepOne paused (the pause is kept in the first session's process-private
/// globals).
ClassMethod Running() As %String
{
    Quit ..Runs(..#ReconcilerItem) _ "|" _ ..Runs(..#WeatherItem)
}

/// Stops the weather item when it runs, so that no attempt is stored while the tests count the stored ones; ran is whether it
/// ran.
ClassMethod StopWeather(Output ran As %Boolean) As %Status
{
    Set ran = ..Runs(..#WeatherItem)
    If 'ran Quit $$$OK
    Quit ##class(OcuDocket.Product.Production).StopItem($Parameter(..#WeatherItem, "ItemName"))
}

/// Starts again each item that ran before a run stopped it and does not run now: the weather item when weather is 1, the
/// reconciler when reconciler is 1; then waits up to 30 seconds until each of them runs.
ClassMethod StartAgain(weather As %Boolean, reconciler As %Boolean = 0) As %Status
{
    Set sc = $$$OK
    If weather && '..Runs(..#WeatherItem) Set sc = ##class(OcuDocket.Product.Production).StartItem($Parameter(..#WeatherItem, "ItemName"))
    If reconciler && '..Runs(..#ReconcilerItem) Set sc = $$$ADDSC(sc, ##class(OcuDocket.Product.Production).StartItem($Parameter(..#ReconcilerItem, "ItemName")))
    For tries = 1:1:30 {
        If ('weather || ..Runs(..#WeatherItem)) && ('reconciler || ..Runs(..#ReconcilerItem)) Quit
        Hang 1
    }
    Quit sc
}

/// The marks of the feed events (always 0: all of them), the readings, the humid period records and the message headers, as
/// <events>|<readings>|<periods>|<headers>, for a caller that cleans up with CleanAfter in another process
/// (ci/tier2/feeds.test.sh).
ClassMethod Marks() As %String
{
    Set fixture = "OcuDocket.Test.Product.ReadingsFixture"
    Quit "0|" _ $ClassMethod(fixture, "Mark", "OcuHumidityReading") _ "|" _ $ClassMethod(fixture, "Mark", "OcuHumidPeriod") _ "|" _ $ClassMethod(..#Sibling, "HeaderTop")
}

/// Removes the feed events, the readings and the humid period records of the weather source written after the marks (an event
/// mark of 0 is every stored event), the feed messages and their replies written after the header mark, then builds the own
/// cubes again without them.
ClassMethod CleanAfter(eventMark As %Integer, readingMark As %Integer, periodMark As %Integer, headerMark As %Integer)
{
    Do $ClassMethod(..#Weather, "CleanSince", eventMark, readingMark, periodMark)
    Do $ClassMethod(..#Sibling, "DeleteMessagesAfter", headerMark)
    Do ##class(OcuDocket.Flow.Recompute).BuildCubes(0)
}

/// Sends a feed command of the outcome at the instant (no rows) through the gate and asserts that the change item applied it.
Method Send(outcome As %String, instant As %String)
{
    Set command = $ClassMethod(..#Weather, "Feed", instant, outcome, [])
    Set sc = ##class(OcuDocket.Flow.Gate).Send(command, .reply, 120)
    Do $$$AssertStatusOK(sc, "the gate answers the " _ outcome _ " feed command")
    Do $$$AssertEquals($Select($IsObject($Get(reply)): reply.Outcome, 1: "none"), "applied", "the change item applies the " _ outcome _ " feed command")
}

/// Sends the feed commands of the outcomes, a good one and then each of the others, as many as the counts say, at instants that
/// differ by a second: counts is a list of outcome and count pairs, as $ListBuild("good", 1, "no-answer", 2).
Method SendAll(counts As %List)
{
    Set base = $ClassMethod(..#Sibling, "Now")
    Set n = 0
    For i = 1:2:$ListLength(counts) {
        For j = 1:1:$List(counts, i + 1) {
            Set n = n + 1
            Do ..Send($List(counts, i), $ClassMethod(..#Sibling, "Shift", base, -n))
        }
    }
}

/// The requests that the production holds for the KPI reader item.
ClassMethod ReaderMessages() As %Integer
{
    Quit ##class(OcuDocket.Test.Api.KpiAreaTest).ReaderMessages()
}

/// The text of a catalog entry.
ClassMethod Say(key As %String) As %String
{
    Quit ##class(OcuDocket.Text.Renderer).Render(key)
}

/// The figure of a count as the area writes it.
ClassMethod Count(count As %Integer) As %String
{
    Quit {"text":(##class(OcuDocket.Text.Formatter).Number(count)), "value":(count _ "")}.%ToJSON()
}

/// The envelope of the call GET /v1/feeds through the router, and its status, content type and body.
ClassMethod Envelope(Output httpStatus As %String, Output contentType As %String, Output body As %String) As %DynamicObject
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/feeds", "GET", .httpStatus, .contentType)
    Quit {}.%FromJSON(body)
}

/// The features of the status call through the router, one per line.
ClassMethod Features() As %String
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/status", "GET", .httpStatus, .contentType)
    Set text = ""
    Set iterator = {}.%FromJSON(body).data.features.%GetIterator()
    While iterator.%GetNext(.index, .feature) {
        Set text = text _ feature _ $Char(10)
    }
    Quit $Char(10) _ text
}

/// Asserts the data's fixed parts: the name, the count figures of the SQL counts and the number of fields.
Method AssertCounts(data As %DynamicObject, attempts As %Integer, errors As %Integer)
{
    Do $$$AssertEquals(data.name, ..Say("feeds.weather.name"), "the feed has its catalog name")
    Do $$$AssertEquals(data.attempts.%ToJSON(), ..Count(attempts), "the attempts are the number of stored events")
    Do $$$AssertEquals(data.errors.%ToJSON(), ..Count(errors), "the errors are the number of events that failed")
    Do $$$AssertEquals(data.%Size(), 6, "the data has six fields")
}

Method TestNoAttemptYetServesZerosAndTheLine()
{
    If '..Guard() Quit
    Do $$$AssertEquals($ClassMethod(..#Sibling, "Events"), 0, "no feed event is stored")
    Set ^OcuDocket.Config("weatherSource") = "https://weather-source.invalid"
    Set data = ##class(OcuDocket.Api.Feeds).Payload()
    Do ..AssertCounts(data, 0, 0)
    Do $$$AssertEquals(data.types.%ToJSON(), "[]", "no type is listed")
    Do $$$AssertEquals(data.emptyLine, ..Say("feeds.line.no-attempt"), "the line says that no attempt has been made")
}

/// The pure rule of the empty line: no attempt gives the off line when the weather source is recorded empty and today's line when
/// it is not; attempts that all succeeded give the no-error line whatever the source.
Method TestTheShapeGivesTheOffLineOnlyWhereNoAttemptIsStoredAndTheSourceIsOff()
{
    Set none = {"attempts":0, "errors":0, "types":{}}
    Set data = ##class(OcuDocket.Api.Feeds).Shape(none, "2026-12-11T14:00:00Z", , 1)
    Do $$$AssertEquals(data.emptyLine, ..Say("feeds.line.no-attempt-off"), "no attempt and the source off: the off line")
    Do $$$AssertEquals(data.emptyLine, "The live weather feed is switched off.", "which is the golden text")
    Set data = ##class(OcuDocket.Api.Feeds).Shape(none, "2026-12-11T14:00:00Z", , 0)
    Do $$$AssertEquals(data.emptyLine, ..Say("feeds.line.no-attempt"), "no attempt and a source: today's line")
    Set data = ##class(OcuDocket.Api.Feeds).Shape(none, "2026-12-11T14:00:00Z")
    Do $$$AssertEquals(data.emptyLine, ..Say("feeds.line.no-attempt"), "the source is on unless the caller says it is off")
    Set earlier = {"attempts":3, "errors":0, "types":{}}
    Set data = ##class(OcuDocket.Api.Feeds).Shape(earlier, "2026-12-11T14:00:00Z", , 1)
    Do $$$AssertEquals(data.emptyLine, ..Say("feeds.line.no-error"), "attempts stored, none failed, the source off: the no-error line as today")
}

/// The call: with the weather source recorded empty and no attempt stored the line is the off line, with a source it is today's.
Method TestTheCallServesTheOffLineWhenTheWeatherSourceIsRecordedEmptyAndNoAttemptIsStored()
{
    If '..Guard() Quit
    Do $$$AssertEquals($ClassMethod(..#Sibling, "Events"), 0, "no feed event is stored")
    Set ^OcuDocket.Config("weatherSource") = ""
    Set data = ##class(OcuDocket.Api.Feeds).Payload()
    Do $$$AssertEquals(data.emptyLine, ..Say("feeds.line.no-attempt-off"), "an empty source and no attempt: the line says the feed is switched off")
    Do $$$AssertEquals(data.emptyLine, "The live weather feed is switched off.", "which is the golden text")
    Set ^OcuDocket.Config("weatherSource") = "https://weather-source.invalid"
    Set data = ##class(OcuDocket.Api.Feeds).Payload()
    Do $$$AssertEquals(data.emptyLine, ..Say("feeds.line.no-attempt"), "a source and no attempt: today's line")
}

/// The same through the router, as a reader of GET /v1/feeds gets it (QA): the saved record is put back by OnAfterOneTest.
Method TestTheRoutedGetServesTheOffLineOnlyWhereTheSourceIsRecordedEmpty()
{
    If '..Guard() Quit
    Do $$$AssertEquals($ClassMethod(..#Sibling, "Events"), 0, "no feed event is stored")
    Set ^OcuDocket.Config("weatherSource") = ""
    Set envelope = ..Envelope(.httpStatus, .contentType, .body)
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), 200, "the call answers 200: " _ httpStatus)
    Do $$$AssertEquals(envelope.data.emptyLine, "The live weather feed is switched off.", "an empty source and no attempt: the routed answer is the off line")
    Set ^OcuDocket.Config("weatherSource") = "https://weather-source.invalid"
    Set envelope = ..Envelope(.httpStatus, .contentType, .body)
    Do $$$AssertEquals(envelope.data.emptyLine, ..Say("feeds.line.no-attempt"), "a source and no attempt: the routed answer is today's line")
    Do $$$AssertEquals(envelope.data.emptyLine, "No attempt has been made yet.", "which reads as it always did")
}

Method TestAttemptsThatAllSucceededServeTheNoErrorLine()
{
    If '..Guard() Quit
    Do ..SendAll($ListBuild("good", 2))
    Set events = $ClassMethod(..#Sibling, "Events")
    Do $$$AssertEquals(events, 2, "two feed events are stored")
    Set data = ##class(OcuDocket.Api.Feeds).Payload()
    Do ..AssertCounts(data, events, 0)
    Do $$$AssertEquals(data.types.%ToJSON(), "[]", "no type is listed")
    Do $$$AssertEquals(data.emptyLine, ..Say("feeds.line.no-error"), "the line says that no attempt has failed")
}

Method TestFailedAttemptsServeTheirTypesInTheOrderOfTheOutcomes()
{
    If '..Guard() Quit
    Do ..SendAll($ListBuild("good", 1, "unreadable-answer", 1, "no-answer", 2))
    Set before = ..ReaderMessages()
    Set data = ##class(OcuDocket.Api.Feeds).Payload()
    Do $$$AssertEquals(..ReaderMessages() - before, 1, "the call sent one request to the reader")
    Set events = $ClassMethod(..#Sibling, "Events")
    Do $$$AssertEquals(events, 4, "four feed events are stored")
    Do ..AssertCounts(data, events, 3)
    Do $$$AssertTrue(data.%GetTypeOf("emptyLine") = "null", "there is no line")
    Set expected = [{"type":"no-answer", "name":(..Say("feeds.type.no-answer")), "count":{"text":"2", "value":"2"}}, {"type":"unreadable-answer", "name":(..Say("feeds.type.unreadable-answer")), "count":{"text":"1", "value":"1"}}]
    Do $$$AssertEquals(data.types.%ToJSON(), expected.%ToJSON(), "the types are the failed outcomes that have any, in the order of the outcomes, with the catalog's names")
    Set sc = ##class(OcuDocket.Product.KpiGate).Read(##class(OcuDocket.Ops.FeedHealthKpi).Reads(), .values)
    Do $$$AssertStatusOK(sc, "the KPI gate reads the feed health KPI")
    Set counts = ##class(OcuDocket.Ops.FeedHealthKpi).Counts(values)
    Do $$$AssertEquals(data.attempts.value, counts.attempts, "the attempts are the KPI's")
    Do $$$AssertEquals(data.errors.value, counts.errors, "the errors are the KPI's")
    Do $$$AssertEquals(data.types.%Get(0).count.value, counts.types."no-answer", "the first type's count is the KPI's")
    Do $$$AssertEquals(data.types.%Get(1).count.value, counts.types."unreadable-answer", "the second type's count is the KPI's")
    Do $$$AssertEquals(data.types.%Get(0).count.value, $ClassMethod(..#Sibling, "Events", "no-answer") _ "", "and the SQL count of no-answer events")
    Do $$$AssertEquals(data.types.%Get(1).count.value, $ClassMethod(..#Sibling, "Events", "unreadable-answer") _ "", "and the SQL count of unreadable-answer events")
}

Method TestEveryFailedTypeIsListedWithItsCountAndGroupedNumbers()
{
    Set data = ##class(OcuDocket.Api.Feeds).Shape({"attempts":"1500", "errors":"1203", "types":{"no-answer":"1000", "refused-connection":"3", "unreadable-answer":"200"}}, "T0")
    Do $$$AssertEquals(data.attempts.%ToJSON(), {"text":"1,500", "value":"1500"}.%ToJSON(), "the attempts have grouped digits and a raw value")
    Do $$$AssertEquals(data.types.%Size(), 3, "the three types are listed")
    Do $$$AssertEquals(data.types.%Get(0).type _ "|" _ data.types.%Get(1).type _ "|" _ data.types.%Get(2).type, "no-answer|refused-connection|unreadable-answer", "in the order of the outcomes")
    Do $$$AssertEquals(data.types.%Get(0).count.text, "1,000", "a count has grouped digits")
    Do $$$AssertEquals(data.types.%Get(1).name, ..Say("feeds.type.refused-connection"), "and the catalog's name")
    Set data = ##class(OcuDocket.Api.Feeds).Shape({"attempts":"5", "errors":"2", "types":{"no-answer":"0", "unreadable-answer":"2"}}, "T0")
    Do $$$AssertEquals(data.types.%Size(), 1, "a type with no count is not listed")
}

Method TestCountingSinceIsTheLatestRestoreElseTheInstall()
{
    Do $$$AssertEquals(##class(OcuDocket.Api.Feeds).Since("T1", "T0"), "T1", "a restore wins")
    Do $$$AssertEquals(##class(OcuDocket.Api.Feeds).Since("", "T0"), "T0", "with no restore the install counts")
    Set code = ""
    Try {
        Do ##class(OcuDocket.Api.Feeds).Since("", "")
    } Catch exception {
        Set code = ##class(OcuDocket.Api.CodedError).CodeOf(exception.AsStatus())
    }
    Do $$$AssertEquals(code, "internal", "with neither recorded the call answers internal")
    Do $$$AssertEquals(##class(OcuDocket.Api.Feeds).Since("2026-12-02T08:00:00Z", "2026-12-01T08:00:00Z", "2026-12-02T09:00:00Z"), "2026-12-02T08:00:00Z", "an attempt after the restore leaves it")
    Do $$$AssertEquals(##class(OcuDocket.Api.Feeds).Since("", "2026-12-01T08:00:00Z", "2026-11-30T08:00:00Z"), "2026-11-30T08:00:00Z", "an attempt stored before the install is counted, so the counts start from it")
    Set code = ""
    Try {
        Do ##class(OcuDocket.Api.Feeds).Since("", "", "2026-11-30T08:00:00Z")
    } Catch exception {
        Set code = ##class(OcuDocket.Api.CodedError).CodeOf(exception.AsStatus())
    }
    Do $$$AssertEquals(code, "internal", "a stored attempt alone is no instant either")
    If '..Guard() Quit
    Set restored = ##class(OcuDocket.Core.SavedCopy).RestoredAt()
    Set expected = $Select(restored '= "": restored, 1: ##class(OcuDocket.Core.Config).InstallEnded())
    Do $$$AssertEquals(##class(OcuDocket.Api.Feeds).Payload().countingSince, expected, "the live call counts since the latest restore, else the install")
}

/// An attempt stored before the latest restore, or before the install where there has been none (an earlier install's attempts
/// stay stored after a repeat install with no restore), is counted, so the live call counts since that attempt.
Method TestAnAttemptOlderThanTheInstantMovesCountingSinceBack()
{
    If '..Guard() Quit
    Set base = ##class(OcuDocket.Api.Feeds).Since(##class(OcuDocket.Core.SavedCopy).RestoredAt(), ##class(OcuDocket.Core.Config).InstallEnded())
    Set older = $ClassMethod(..#Sibling, "Shift", base, -3600)
    Do ..Send("no-answer", older)
    Set data = ##class(OcuDocket.Api.Feeds).Payload()
    Do ..AssertCounts(data, 1, 1)
    Do $$$AssertEquals(data.countingSince, older, "the call counts since the oldest stored attempt, which its counts hold")
}

/// With a restore time recorded in the saved copy's folder the live call counts since it, not since the install; the file is
/// put back as it was (or removed) when the test ends. Where the instance has no such folder (the IPM path) nothing is asserted.
Method TestTheLiveCallCountsSinceTheRecordedRestoreTime()
{
    If '..Guard() Return
    Set folder = ##class(OcuDocket.Core.SavedCopy).Folder()
    If (folder = "") || '##class(%File).DirectoryExists(folder) {
        Do $$$LogMessage("no saved copy folder on this instance: skipped")
        Return
    }
    Set path = folder _ "restore-time"
    Set before = ##class(OcuDocket.Core.SavedCopy).RestoredAt()
    Set existed = ##class(%File).Exists(path)
    Set recorded = "2026-12-01T11:30:00Z"
    Set since = ""
    Try {
        Do ..PutRestoreTime(path, recorded)
        Set since = ##class(OcuDocket.Api.Feeds).Payload().countingSince
    } Catch exception {
        Do $$$AssertStatusOK(exception.AsStatus(), "the restore time is written and the call answers")
    }
    If existed {
        Do ..PutRestoreTime(path, before)
    } Else {
        Do ##class(%File).Delete(path)
    }
    Do $$$AssertEquals(since, recorded, "the live call counts since the recorded restore time")
    Do $$$AssertNotEquals(since, ##class(OcuDocket.Core.Config).InstallEnded(), "and not since the install")
    Do $$$AssertEquals(##class(OcuDocket.Core.SavedCopy).RestoredAt(), before, "the restore time is as it was")
}

/// Writes the one line of a restore time file.
ClassMethod PutRestoreTime(path As %String, line As %String)
{
    If ##class(%File).Exists(path) Do ##class(%File).Delete(path)
    Set stream = ##class(%Stream.FileCharacter).%New()
    Do stream.LinkToFile(path)
    Do stream.WriteLine(line)
    Set sc = stream.%Save()
    If $$$ISERR(sc) Throw ##class(%Exception.StatusException).CreateFromStatus(sc)
}

Method TestAKpiReadThatFailsAnswersInternal()
{
    If '..Guard() Quit
    Set declaration = ..#Missing
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", declaration, $ClassMethod(fixture, "Source", $ClassName(), "MissingSource", declaration, "", "")), "the test declaration compiles")
    Do $$$AssertEquals($ClassMethod(declaration, "Applied"), 1, "its cube class is compiled, so it reads")
    Set code = ""
    Try {
        Do ##class(OcuDocket.Api.Feeds).Payload(declaration)
    } Catch exception {
        Set code = ##class(OcuDocket.Api.CodedError).CodeOf(exception.AsStatus())
    }
    Do $$$AssertEquals(code, "internal", "a KPI read that fails answers internal and never zero counts")
}

Method TestAKpiWhoseCubeClassIsNotCompiledAnswersInternal()
{
    If '..Guard() Quit
    Set declaration = ..#Absent
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", declaration, $ClassMethod(fixture, "Source", $ClassName(), "AbsentSource", declaration, "", "")), "the test declaration compiles")
    Do $$$AssertEquals($ClassMethod(declaration, "Applied"), 0, "its cube class is not compiled")
    Set code = ""
    Try {
        Do ##class(OcuDocket.Api.Feeds).Payload(declaration)
    } Catch exception {
        Set code = ##class(OcuDocket.Api.CodedError).CodeOf(exception.AsStatus())
    }
    Do $$$AssertEquals(code, "internal", "no attempt is claimed: the call answers internal")
}

Method TestWithTheStepOffTheRouterServesNoFeedsAreaAndNoFeature()
{
    If '..Guard() Quit
    Set failure = ""
    Try {
        Set ^OcuDocket.Config("steps") = "0 1"
        Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/v1/feeds", .remainder), "", "no area serves /v1/feeds")
        Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/feeds", "GET", .httpStatus, .contentType)
        Do $$$AssertEquals($Extract(httpStatus, 1, 3), 404, "the call answers 404: " _ httpStatus)
        Do $$$AssertEquals(body, {"code":"not-found", "message":(..Say("common.error.not-found"))}.%ToJSON(), "with the not-found error")
        Do $$$AssertTrue(..Features() '[ (($Char(10)) _ "feeds" _ ($Char(10))), "the status call's features lack feeds")
    } Catch exception {
        Set failure = exception
    }
    Set ^OcuDocket.Config("steps") = ..#Steps
    If $IsObject(failure) Throw failure
}

Method TestWithTheStepOnTheStatusCallListsFeeds()
{
    If '..Guard() Quit
    Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/v1/feeds", .remainder), "OcuDocket.Api.Feeds", "the area serves /v1/feeds")
    Do $$$AssertTrue(..Features() [ (($Char(10)) _ "feeds" _ ($Char(10))), "the status call's features hold feeds")
}

Method TestTheWholeBodyIsOneJsonDocument()
{
    If '..Guard() Quit
    Do ..SendAll($ListBuild("good", 1, "no-answer", 1))
    Set envelope = ..Envelope(.httpStatus, .contentType, .body)
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), 200, "the call answers 200: " _ httpStatus)
    Do $$$AssertEquals($Extract(body, 1), "{", "the body starts with {")
    Do $$$AssertEquals($Extract(body, *), "}", "the body ends with }")
    Do $$$AssertTrue($IsObject(envelope), "the whole body parses as one document")
    Do $$$AssertEquals(envelope.data.name, ..Say("feeds.weather.name"), "and holds the feed's data")
    Do $$$AssertEquals(envelope.data.errors.value, "1", "with its errors")
    Do $$$AssertEquals(body, envelope.%ToJSON(), "and nothing else: the body is the document's own text")
}

}
