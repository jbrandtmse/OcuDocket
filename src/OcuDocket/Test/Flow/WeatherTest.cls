/// Pins the weather service (OcuDocket.Flow.Weather) and the feed command (OcuDocket.Flow.Feed) on an installed instance of a
/// stack, over real HTTP to a stand-in of the National Weather Service (OcuDocket.Test.Flow.WeatherStandIn); nothing asks the
/// real service. Due is pinned without the item, DueNow with a ready state the test sets (WeatherReadiness), and Build for a
/// failing bridge and for answers that are not the weather feed's. Each attempt is made by Weather.Attempt against the stand-in
/// and sent to the change item through the gate: good, no answer (the stand-in holds the connection), refused (nothing listens),
/// unreadable, 403, 429, 503 twice and 503 then good, with the number of times each request was asked, the User-Agent and Accept headers, the
/// stored readings (kept with their values and time through a failed attempt; a refetch keeps both fetches' forecast rows, each
/// named by its fetch (U-120), and updates the current row in place; no row of another source touched), the feed events, the state version and the press table. A feed row of another source is refused
/// before anything is written, and a feed is refused while the instance is not ready (Changes.Admits). A period under way across
/// two feeds keeps its warning record (DW-247). The recorded sample is the seed's (80 rows, step 1): the tests store no
/// recorded-sample row, and a clean-up removes only the weather source's records, issues and analyses. Three tests start the item OcuDocket Weather with one minute between reads: one measures the first attempt and the second, one
/// that the item makes no attempt while an install is under way or the address is empty (the install's start instant is put back),
/// and one that the item records an attempt that did not end good and logs its warning. STACK
/// ONLY, NEVER A DEVELOPMENT SLOT: it switches step 1 on and runs the declarations (ReadingsFixture.StepOne, put back when the
/// class ends), starts a process (the stand-in), sets the weather source's address and minutes in ^OcuDocket.Config (put back),
/// starts and stops the item, and writes and deletes readings, feed events and humid period records. It runs only where an
/// install has ended and stops at once on any other instance, before any change. Each test removes what it wrote.
Class OcuDocket.Test.Flow.WeatherTest Extends %UnitTest.TestCase
{

/// The path of each request the stand-in holds, as the service asks them.
Parameter Forecast = "/gridpoints/CTP/109,38";

Parameter Stations = "/gridpoints/CTP/109,38/stations";

Parameter Observation = "/stations/KCXY/observations/latest";

/// The uid of a feed row of the recorded sample that a test sends to see it refused starts with this.
Parameter Prefix = "zz-wsample-";

/// The item under test.
Parameter Item = "OcuDocket Weather";

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

/// The marks of the feed events, the readings and the humid period records before the class ran.
Property EventMark As %Integer;

Property ReadingMark As %Integer;

Property PeriodMark As %Integer;

/// The open pauses of the reconciler before StepOne.
Property PausedBefore As %Integer;

/// The recorded storm warning (IssueKpiFixture.RecordedLine) and the issues and analyses of the storm warning KPI that are not
/// its own (Strangers), as the class found them after StepOne.
Property RecordedBefore As %String;

Property StrangersBefore As %String;

/// On an instance whose install has ended: switches step 1 on and runs the declarations, takes the marks, notes the recorded
/// storm warning and the other issues of its KPI, and starts the stand-in. On any other instance it touches nothing. A failure
/// puts everything back before it answers.
Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set ..PausedBefore = ##class(OcuDocket.Test.Product.IssueKpiFixture).Paused()
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).StepOne()
    If $$$ISERR(sc) Quit sc
    Set fixture = "OcuDocket.Test.Product.ReadingsFixture"
    Set ..EventMark = $ClassMethod(fixture, "Mark", "OcuFeedEvent")
    Set ..ReadingMark = $ClassMethod(fixture, "Mark", "OcuHumidityReading")
    Set ..PeriodMark = $ClassMethod(fixture, "Mark", "OcuHumidPeriod")
    Set ..RecordedBefore = ##class(OcuDocket.Test.Product.IssueKpiFixture).RecordedLine()
    Set ..StrangersBefore = ..Strangers($Piece(..RecordedBefore, "|", 1))
    Set sc = ##class(OcuDocket.Test.Flow.WeatherStandIn).Start()
    If $$$ISERR(sc) {
        Do ..TearDown()
        Quit sc
    }
    Set ..Ready = 1
    Quit $$$OK
}

/// Tears down, then checks what the clean-up must leave: the recorded storm warning still listed, with the same uid, issueUid and
/// listedAt and its issue and analyses as the class found them, and the storm warning KPI holding no more issues and analyses of
/// other records than before the class. The weather-source records the tests wrote and the issues the reconcile raised for them
/// are gone, so a class that runs after this one meets the install's baseline. The manager does not log an assertion made here,
/// so a failure is the error status the manager reports against the class.
Method OnAfterAllTests() As %Status
{
    Do ..TearDown()
    If '..Ready Quit $$$OK
    Set state = ##class(OcuDocket.Test.Product.IssueKpiFixture).RecordedState(.uid, .listedAt)
    If state '= "listed" Quit $$$ERROR($$$GeneralError, "After the clean-up the recorded storm warning " _ uid _ " is " _ state _ ", not listed.")
    Set recorded = ##class(OcuDocket.Test.Product.IssueKpiFixture).RecordedLine()
    If recorded '= ..RecordedBefore Quit $$$ERROR($$$GeneralError, "After the clean-up the recorded storm warning reads " _ recorded _ ", not " _ ..RecordedBefore _ " (uid|issueUid|listedAt|issues|open|analyses).")
    Set strangers = ..Strangers(uid)
    If strangers '= ..StrangersBefore Quit $$$ERROR($$$GeneralError, "After the clean-up the storm warning KPI holds issues and analyses of another record than the recorded warning's (issues|analyses): " _ strangers _ ", not " _ ..StrangersBefore _ " as before the class.")
    Quit $$$OK
}

/// The number of the issues of the KPI OcuStormWarning that are not the issue of the record uid, and of their analyses, as
/// "issues|analyses". An issue whose record is gone has no impactedObjectId, and counts as another's.
ClassMethod Strangers(uid As %String) As %String
{
    Set name = ##class(OcuDocket.Ops.StormWarningKpi).KpiNameOf()
    Set issues = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.Issue WHERE triggerObjectId = ? AND COALESCE(impactedObjectId, '') <> ?", name, uid)
    Do issues.%Next()
    Set analyses = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Core_Data_Internal.IssueAnalysis WHERE issueId IN (SELECT %ID FROM SC_Data.Issue WHERE triggerObjectId = ? AND COALESCE(impactedObjectId, '') <> ?)", name, uid)
    Do analyses.%Next()
    Quit +issues.n _ "|" _ +analyses.n
}

/// Stops the item and the stand-in, removes what the tests wrote, puts the address and the install's record back.
Method TearDown()
{
    Set fixture = "OcuDocket.Test.Product.ReadingsFixture"
    If ##class(OcuDocket.Product.Production).IsItemRunning(..#Item) Do ##class(OcuDocket.Product.Production).StopItem(..#Item)
    Do ##class(OcuDocket.Test.Flow.WeatherStandIn).Stop()
    Do ..Clean()
    Do ..InstallStartedBack()
    Do $ClassMethod(fixture, "PutWeatherBack")
    Do $ClassMethod(fixture, "Restore")
}

/// Saves the install's start instant (^OcuDocket.Config("installStarted"), as set or as not set) for InstallStartedBack, which
/// OnAfterOneTest and TearDown also run. A second call before InstallStartedBack keeps the first save.
ClassMethod InstallStartedSave()
{
    If $Data(^||OcuDocketWeatherInstall) Quit
    Set ^||OcuDocketWeatherInstall = $Data(^OcuDocket.Config("installStarted"))
    Set ^||OcuDocketWeatherInstall("value") = $Get(^OcuDocket.Config("installStarted"))
}

/// Puts the install's start instant back as InstallStartedSave saved it. Nothing happens when none is saved.
ClassMethod InstallStartedBack()
{
    If '$Data(^||OcuDocketWeatherInstall) Quit
    If ^||OcuDocketWeatherInstall {
        Set ^OcuDocket.Config("installStarted") = ^||OcuDocketWeatherInstall("value")
    } Else {
        Kill ^OcuDocket.Config("installStarted")
    }
    Kill ^||OcuDocketWeatherInstall
}

/// Removes the feed events, the weather-source and zz-wsample readings, and the humid period records of the weather source that
/// were written since the class began, then builds the head cube again without them and removes the product's issues and their
/// analyses for those records (StormKpiFixture.PurgeIssues: the weather source's only, analyses first, so the recorded sample's
/// warning, its issue and the KPI stay). It first waits until no feed command and no reconcile is still queued or running
/// (RecomputeTest.Settle): a running item's feed writes its event before its readings, so a test that stops at the event would
/// otherwise leave readings written after the removal, and a reconcile that a recompute queued would otherwise raise an issue for
/// a record that is gone.
Method Clean()
{
    Do ..CleanSince(..EventMark, ..ReadingMark, ..PeriodMark)
}

/// What Clean does, for the marks it is given (ReadingsFixture.Mark of OcuFeedEvent, OcuHumidityReading and OcuHumidPeriod), so a
/// test of another class whose weather item finished an attempt removes what that attempt wrote.
ClassMethod CleanSince(eventMark As %Integer, readingMark As %Integer, periodMark As %Integer)
{
    Set fixture = "OcuDocket.Test.Product.ReadingsFixture"
    Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(0, "OcuDocket.Flow.Feed")
    Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(0)
    Do $ClassMethod(fixture, "DeleteSince", "OcuFeedEvent", eventMark)
    Do $ClassMethod(fixture, "DeleteSince", "OcuHumidityReading", readingMark, "source = 'weather-source' OR uid LIKE '" _ ..#Prefix _ "%'")
    Do $ClassMethod(fixture, "DeleteSince", "OcuHumidPeriod", periodMark, "source = 'weather-source'")
    Try {
        Do ##class(OcuDocket.Flow.Recompute).BuildCubes(1)
    } Catch {
    }
    Do ##class(OcuDocket.Test.Product.StormKpiFixture).PurgeIssues()
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready {
        Do ..Clean()
        Do ##class(OcuDocket.Test.Flow.WeatherStandIn).ClearPathModes()
        Do ##class(OcuDocket.Test.Flow.WeatherStandIn).SetMode("good")
        Do ##class(OcuDocket.Test.Flow.WeatherStandIn).Forget()
    }
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do ..Clean()
    Do ..InstallStartedBack()
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// The instant of the clock, to the second.
ClassMethod Now() As %String
{
    Quit ##class(OcuDocket.Core.Clock).Now()
}

/// The whole seconds from the instant to the clock now.
ClassMethod Seconds(from As %String) As %Integer
{
    Quit ##class(OcuDocket.Flow.Reconcile).Elapsed(from, ..Now())
}

/// The instant that many seconds after the instant.
ClassMethod Shift(instant As %String, seconds As %Integer) As %String
{
    Set h = $ZDateTimeH($Translate($Extract(instant, 1, 19), "T", " "), 3)
    Set total = ($Piece(h, ",", 1) * 86400) + $Piece(h, ",", 2) + seconds
    Quit $Translate($ZDateTime((total \ 86400) _ "," _ (total # 86400), 3, 1), " ", "T") _ "Z"
}

/// The hour (minutes and seconds 0) of the instant's hour, that many hours after it.
ClassMethod HourAt(now As %String, offset As %Integer) As %String
{
    Quit ..Shift($Extract(now, 1, 13) _ ":00:00Z", offset * 3600)
}

/// The instant as the service writes one, with an offset.
ClassMethod Offset(instant As %String) As %String
{
    Quit $Extract(instant, 1, 19) _ "+00:00"
}

/// A forecast answer of count hourly intervals from the first hour, all of the humidity.
ClassMethod ForecastBody(first As %String, count As %Integer, humidity As %Numeric) As %String
{
    Set values = []
    For i = 0:1:count - 1 {
        Do values.%Push({"validTime": (..Offset(..Shift(first, i * 3600)) _ "/PT1H"), "value": (humidity)})
    }
    Quit {"properties": {"updateTime": (..Offset(first)), "relativeHumidity": {"uom": "wmoUnit:percent", "values": (values)}}}.%ToJSON()
}

/// An answer that lists the stations.
ClassMethod StationsBody() As %String
{
    Quit {"features": [{"properties": {"stationIdentifier": "KCXY"}}]}.%ToJSON()
}

/// An observation of the humidity at the instant.
ClassMethod ObservationBody(instant As %String, humidity As %Numeric) As %String
{
    Quit {"properties": {"timestamp": (..Offset(instant)), "relativeHumidity": {"unitCode": "wmoUnit:percent", "value": (humidity)}}}.%ToJSON()
}

/// Gives the stand-in the answers of a forecast from the first hour, 100 hours of the humidity, and a current reading of the
/// humidity at the observation instant.
ClassMethod Serve(first As %String, humidity As %Numeric, observed As %String, current As %Numeric)
{
    Set standIn = "OcuDocket.Test.Flow.WeatherStandIn"
    Do $ClassMethod(standIn, "SetBody", "forecast", ..ForecastBody(first, 100, humidity))
    Do $ClassMethod(standIn, "SetBody", "stations", ..StationsBody())
    Do $ClassMethod(standIn, "SetBody", "obs-KCXY", ..ObservationBody(observed, current))
}

/// One attempt at the address at the instant, sent through the gate: the feed command and its outcome, and the gate's status.
Method Attempt(address As %String, attemptedAt As %String, Output outcome As OcuDocket.Flow.Outcome, timeout As %Numeric = 5) As OcuDocket.Flow.Feed
{
    Set sc = ##class(OcuDocket.Flow.Weather).Attempt(address, attemptedAt, timeout, 0, .command)
    Do $$$AssertStatusOK(sc, "the attempt at " _ address _ " answers OK")
    Do $$$AssertEquals(command.AttemptedAt, attemptedAt, "the command holds the instant of the attempt")
    Set sc = ##class(OcuDocket.Flow.Gate).Send(command, .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers")
    Do $$$AssertEquals($Select($IsObject($Get(outcome)): outcome.Outcome, 1: "none"), "applied", "the change item applies the feed command")
    Quit command
}

/// The feed events written since the class began, as an array of {attemptedAt, outcome}.
Method Events() As %DynamicArray
{
    Set found = []
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT attemptedAt, outcome FROM SC_Data.OcuFeedEvent WHERE %ID > ? ORDER BY %ID", ..EventMark)
    While result.%Next() {
        Do found.%Push({"attemptedAt": (result.%Get("attemptedAt")), "outcome": (result.%Get("outcome"))})
    }
    Quit found
}

/// The outcome and the instant of the event at the index of the events, as outcome|instant, or none when there is no such event.
ClassMethod Described(events As %DynamicArray, index As %Integer) As %String
{
    If index >= events.%Size() Quit "none"
    Quit events.%Get(index).outcome _ "|" _ events.%Get(index).attemptedAt
}

/// The stored rows of the source, one line each (uid|readingHour|humidity|readingType|dataTime) in uid order, joined by newlines.
ClassMethod Snapshot(source As %String) As %String
{
    Set text = ""
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT uid, readingHour, humidity, readingType, dataTime FROM SC_Data.OcuHumidityReading WHERE source = ? ORDER BY uid", source)
    While result.%Next() {
        Set text = text _ result.%Get("uid") _ "|" _ result.%Get("readingHour") _ "|" _ result.%Get("humidity") _ "|" _ result.%Get("readingType") _ "|" _ result.%Get("dataTime") _ $Char(10)
    }
    Quit text
}

/// The number of rows of the source.
ClassMethod Rows(source As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading WHERE source = ?", source)
    Do result.%Next()
    Quit +result.n
}

/// The number of rows the press table holds.
ClassMethod Presses() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM OcuDocket_Store.Press")
    Do result.%Next()
    Quit +result.n
}

/// The feed rows of hourly forecast readings of the humidity from the first hour, as the service's reader gives them (the uid
/// names the fetch, FetchUid).
ClassMethod Humid(first As %String, count As %Integer, humidity As %Numeric, dataTime As %String) As %DynamicArray
{
    Set rows = []
    For i = 0:1:count - 1 {
        Set hour = ..Shift(first, i * 3600)
        Do rows.%Push({"uid": (..FetchUid(dataTime, hour)), "source": "weather-source", "readingHour": (hour), "humidity": (humidity _ ".00"), "readingType": "forecast", "dataTime": (dataTime)})
    }
    Quit rows
}

/// A feed command of the instant, the outcome and the rows.
ClassMethod Feed(attemptedAt As %String, outcome As %String, rows As %DynamicArray) As OcuDocket.Flow.Feed
{
    Set command = ##class(OcuDocket.Flow.Feed).%New()
    Set command.AttemptedAt = attemptedAt
    Set command.Outcome = outcome
    Do command.Rows.Write(rows.%ToJSON())
    Quit command
}

/// The row of the humid period record with the uid, as {found, state, start, hours, dataTime, source}.
ClassMethod Period(uid As %String) As %DynamicObject
{
    Quit ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("OcuHumidPeriod", "state, start, hours, dataTime, source", uid)
}

/// The number of humid period records of the weather source.
ClassMethod Periods() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidPeriod WHERE source = 'weather-source'")
    Do result.%Next()
    Quit +result.n
}

Method TestDueIsOneOnlyWhenTheAddressIsSetTheInstanceIsReadyNoInstallRunsAndTheMinutesHavePassed()
{
    Set due = "OcuDocket.Flow.Weather"
    Set now = "2026-12-11T12:00:00Z"
    Set source = "https://example.invalid"
    Do $$$AssertEquals($ClassMethod(due, "Due", source, 1, 0, "", now, 10), 1, "ready, no install, no earlier attempt: due at once")
    Do $$$AssertEquals($ClassMethod(due, "Due", source, 0, 0, "", now, 10), 0, "not ready: not due")
    Do $$$AssertEquals($ClassMethod(due, "Due", source, 1, 1, "", now, 10), 0, "an install under way: not due")
    Do $$$AssertEquals($ClassMethod(due, "Due", "", 1, 0, "", now, 10), 0, "no address: not due")
    Do $$$AssertEquals($ClassMethod(due, "Due", source, 1, 0, "2026-12-11T11:50:01Z", now, 10), 0, "9 minutes 59 seconds after the last start: not due")
    Do $$$AssertEquals($ClassMethod(due, "Due", source, 1, 0, "2026-12-11T11:50:00Z", now, 10), 1, "10 minutes after the last start: due")
    Do $$$AssertEquals($ClassMethod(due, "Due", source, 1, 0, "2026-12-11T10:00:00Z", now, 10), 1, "long after: due")
    Do $$$AssertEquals($ClassMethod(due, "Due", source, 1, 0, "2026-12-11T12:00:30Z", now, 10), 0, "a last start after now: not due")
    Do $$$AssertEquals($ClassMethod(due, "Due", source, 0, 1, "2026-12-11T10:00:00Z", now, 10), 0, "not ready and installing: not due")
}

Method TestAFeedIsRefusedWhileTheInstanceIsNotReadyAndRunsWhenItIs()
{
    Do $$$AssertEquals(##class(OcuDocket.Flow.Changes).Admits("OcuDocket.Flow.Feed", 0), 0, "the change item refuses a feed that is not install-time while the instance is not ready")
    Do $$$AssertEquals(##class(OcuDocket.Flow.Changes).Admits(##class(OcuDocket.Flow.Feed).%New(), 1), 1, "and runs it when the instance is ready")
    Do $$$AssertEquals($Parameter("OcuDocket.Flow.Feed", "InstallOrder"), 0, "the feed is not an install-time command")
    Do $$$AssertEquals($Parameter("OcuDocket.Flow.Feed", "KeepsWrites"), 1, "it keeps its writes")
}

Method TestAGoodAttemptStoresTheEventAndTheReadingsAndMovesTheVersion()
{
    If '..Guard() Quit
    Set standIn = "OcuDocket.Test.Flow.WeatherStandIn"
    Set now = ..Now(), first = ..HourAt(now, -2), observed = ..Shift(now, -3000)
    Do ..Serve(first, 50, observed, 88)
    Set version = ##class(OcuDocket.Store.State).ChangeNumber(), presses = ..Presses()
    Set command = ..Attempt($ClassMethod(standIn, "Address"), now, .outcome)
    Do $$$AssertEquals(command.Outcome, "good", "the attempt is good")
    Do $$$AssertEquals(outcome.Changed, 1, "the feed changed what a reader sees")
    Do $$$AssertTrue(##class(OcuDocket.Store.State).ChangeNumber() > version, "the state version moved")
    Do $$$AssertEquals(..Presses(), presses, "no press record was written")
    Set events = ..Events()
    Do $$$AssertEquals(events.%Size(), 1, "one feed event")
    Do $$$AssertEquals(..Described(events, 0), "good|" _ now, "with the outcome good and the instant of the attempt")
    Do $$$AssertEquals(..Rows("weather-source"), 76, "76 readings: the current one and 75 forecast hours from the first hour to the fetch plus 72 hours")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS total, MIN(dataTime) AS lowTime, MAX(dataTime) AS highTime, MIN(readingHour) AS firstHour, MAX(readingHour) AS lastHour FROM SC_Data.OcuHumidityReading WHERE source = 'weather-source' AND readingType = 'forecast'")
    Do result.%Next()
    Do $$$AssertEquals(result.total _ "|" _ result.lowTime _ "|" _ result.highTime, "75|" _ now _ "|" _ now, "every forecast row holds the fetch time")
    Do $$$AssertEquals(result.firstHour _ "|" _ result.lastHour, first _ "|" _ ..HourAt(now, 72), "from the first hour the answer holds to the last hour within 72 hours of the fetch")
    Set current = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("OcuHumidityReading", "readingHour, humidity, dataTime, source", "weather-source-current-" _ $Extract(observed, 1, 4) _ $Extract(observed, 6, 7) _ $Extract(observed, 9, 10) _ "T" _ $Extract(observed, 12, 13) _ $Extract(observed, 15, 16) _ "Z")
    Do $$$AssertEquals(current.readingHour _ "|" _ +current.humidity _ "|" _ current.dataTime, observed _ "|88|" _ now, "the current row holds the observation's own time, its humidity and the fetch time")
    Do $$$AssertEquals($ClassMethod(standIn, "Count", ..#Forecast) _ $ClassMethod(standIn, "Count", ..#Stations) _ $ClassMethod(standIn, "Count", ..#Observation), 111, "each request was asked once")
}

Method TestEveryRequestCarriesTheUserAgentAndTheAcceptHeader()
{
    If '..Guard() Quit
    Set standIn = "OcuDocket.Test.Flow.WeatherStandIn"
    Set now = ..Now()
    Do ..Serve(..HourAt(now, -2), 50, ..Shift(now, -3000), 88)
    Do ..Attempt($ClassMethod(standIn, "Address"), now, .outcome)
    Set requests = $ClassMethod(standIn, "Requests")
    Do $$$AssertEquals(requests.%Size(), 3, "three requests")
    Set iterator = requests.%GetIterator()
    While iterator.%GetNext(.index, .request) {
        Do $$$AssertEquals(request.agent, "OcuDocket (weather feed)", "request " _ request.path _ " carries the generic User-Agent")
        Do $$$AssertEquals(request.accept, "application/geo+json", "and Accept")
    }
}

Method TestARefetchKeepsBothFetchesForecastRowsAndUpdatesTheCurrentRowInPlace()
{
    If '..Guard() Quit
    Set standIn = "OcuDocket.Test.Flow.WeatherStandIn"
    Set now = ..Now(), first = ..HourAt(now, -2), observed = ..Shift(now, -3000)
    Do ..Serve(first, 50, observed, 88)
    Do ..Attempt($ClassMethod(standIn, "Address"), now, .outcome)
    Do $$$AssertEquals(..Rows("weather-source"), 76, "the first fetch stores 76 rows")
    Set later = ..Shift(now, 3600)
    Do ..Serve(..Shift(first, 3600), 60, observed, 70)
    Do ..Attempt($ClassMethod(standIn, "Address"), later, .outcome)
    Do $$$AssertEquals(..Rows("weather-source"), 151, "the second fetch adds its own 75 forecast rows and no more current row: 151 rows")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(DISTINCT uid) AS n FROM SC_Data.OcuHumidityReading WHERE source = 'weather-source'")
    Do result.%Next()
    Do $$$AssertEquals(+result.n, 151, "each uid once")
    Set shared = ..Shift(first, 3600)
    Set old = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("OcuHumidityReading", "humidity, dataTime", ..FetchUid(now, first))
    Set one = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("OcuHumidityReading", "humidity, dataTime", ..FetchUid(now, shared))
    Set two = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("OcuHumidityReading", "humidity, dataTime", ..FetchUid(later, shared))
    Set new = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("OcuHumidityReading", "humidity, dataTime", ..FetchUid(later, ..HourAt(now, 73)))
    Do $$$AssertEquals(+old.humidity _ "|" _ old.dataTime, "50|" _ now, "the hour before the second fetch's first hour keeps its first fetch")
    Do $$$AssertEquals(+one.humidity _ "|" _ one.dataTime, "50|" _ now, "an hour both fetches hold keeps the first fetch's value")
    Do $$$AssertEquals(+two.humidity _ "|" _ two.dataTime, "60|" _ later, "and has the second fetch's value in a row of its own")
    Do $$$AssertEquals(+new.humidity _ "|" _ new.dataTime, "60|" _ later, "the new hour is created")
    Set current = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("OcuHumidityReading", "humidity, dataTime", "weather-source-current-" _ ..Compact(observed))
    Do $$$AssertEquals(+current.humidity _ "|" _ current.dataTime, "70|" _ later, "the current row is updated in place: its humidity and the later fetch time")
    Set events = ..Events()
    Do $$$AssertEquals(events.%Size(), 2, "two feed events")
}

/// The uid of a forecast row of the live feed (weather.records(named=True)): <source>-<YYYYMMDDTHHMMSSZ of the fetch>-<YYYYMMDDTHHMMZ of the
/// hour>.
ClassMethod FetchUid(fetch As %String, hour As %String) As %String
{
    Quit "weather-source-" _ $Extract(fetch, 1, 4) _ $Extract(fetch, 6, 7) _ $Extract(fetch, 9, 10) _ "T" _ $Extract(fetch, 12, 13) _ $Extract(fetch, 15, 16) _ $Extract(fetch, 18, 19) _ "Z-" _ ..Compact(hour)
}

/// The uid form of an hour: YYYYMMDDTHHMMZ.
ClassMethod Compact(instant As %String) As %String
{
    Quit $Extract(instant, 1, 4) _ $Extract(instant, 6, 7) _ $Extract(instant, 9, 10) _ "T" _ $Extract(instant, 12, 13) _ $Extract(instant, 15, 16) _ "Z"
}

/// One failed attempt against the stand-in in the mode, after a good attempt that stored the readings: the failed attempt's event
/// has the outcome, the readings are as the good attempt left them, and the failing request was asked tries times.
Method FailedAttempt(mode As %String, outcome As %String, tries As %Integer, Output asked As %Integer)
{
    Set standIn = "OcuDocket.Test.Flow.WeatherStandIn"
    Set now = ..Now()
    Do ..Serve(..HourAt(now, -2), 50, ..Shift(now, -3000), 88)
    Do ..Attempt($ClassMethod(standIn, "Address"), now, .good)
    Set before = ..Snapshot("weather-source")
    Do $$$AssertEquals(..Rows("weather-source"), 76, mode _ ": the good attempt stored its readings")
    Set version = ##class(OcuDocket.Store.State).ChangeNumber(), presses = ..Presses()
    Do $ClassMethod(standIn, "Forget")
    Do $ClassMethod(standIn, "SetMode", mode)
    Set later = ..Shift(now, 600)
    Set command = ..Attempt($ClassMethod(standIn, "Address"), later, .failed, 1)
    Do $$$AssertEquals(command.Outcome, outcome, mode _ ": the attempt is " _ outcome)
    Set asked = $ClassMethod(standIn, "Count", ..#Forecast)
    Do $$$AssertEquals(asked, tries, mode _ ": the failing request was asked " _ tries _ " times")
    Do $$$AssertEquals($ClassMethod(standIn, "Count", ..#Stations), 0, mode _ ": and no later request was asked")
    Set events = ..Events()
    Do $$$AssertEquals(events.%Size(), 2, mode _ ": the failed attempt has its event")
    Do $$$AssertEquals(..Described(events, 1), outcome _ "|" _ later, mode _ ": with its outcome and its instant")
    Do $$$AssertEquals(..Snapshot("weather-source"), before, mode _ ": every stored reading keeps its value and its time")
    Do $$$AssertTrue(##class(OcuDocket.Store.State).ChangeNumber() > version, mode _ ": the state version moved for the event")
    Do $$$AssertEquals(..Presses(), presses, mode _ ": no press record")
}

Method TestAnAnswerThatNeverComesIsNoAnswerAndAskedTwice()
{
    If '..Guard() Quit
    Do ..FailedAttempt("hold", "no-answer", 2, .asked)
}

Method TestA403IsRefusedConnectionAndAskedExactlyTwice()
{
    If '..Guard() Quit
    Do ..FailedAttempt("403", "refused-connection", 2, .asked)
}

Method TestA429IsRefusedConnectionAndAskedExactlyTwice()
{
    If '..Guard() Quit
    Do ..FailedAttempt("429", "refused-connection", 2, .asked)
}

Method TestA503ThatRepeatsIsNoAnswerAndAskedExactlyTwice()
{
    If '..Guard() Quit
    Do ..FailedAttempt("503", "no-answer", 2, .asked)
}

Method TestAnUnreadableAnswerIsAskedOnceAndNotTriedAgain()
{
    If '..Guard() Quit
    Do ..FailedAttempt("unreadable", "unreadable-answer", 1, .asked)
}

Method TestA404IsAnUnreadableAnswerAskedOnce()
{
    If '..Guard() Quit
    Do ..FailedAttempt("404", "unreadable-answer", 1, .asked)
}

Method TestA503ThenA200IsGoodAndTheRequestIsAskedTwice()
{
    If '..Guard() Quit
    Set standIn = "OcuDocket.Test.Flow.WeatherStandIn"
    Set now = ..Now()
    Do ..Serve(..HourAt(now, -2), 50, ..Shift(now, -3000), 88)
    Do $ClassMethod(standIn, "SetMode", "503-then-good")
    Set command = ..Attempt($ClassMethod(standIn, "Address"), now, .outcome, 5)
    Do $$$AssertEquals(command.Outcome, "good", "the retry answered")
    Do $$$AssertEquals($ClassMethod(standIn, "Count", ..#Forecast), 2, "the forecast request was asked twice")
    Do $$$AssertEquals(..Rows("weather-source"), 76, "and the readings are stored")
}

Method TestNothingThatListensIsRefusedConnection()
{
    If '..Guard() Quit
    Set now = ..Now()
    Set command = ..Attempt($Parameter("OcuDocket.Test.Flow.WeatherStandIn", "Refused"), now, .outcome)
    Do $$$AssertEquals(command.Outcome, "refused-connection", "the attempt is refused-connection")
    Set events = ..Events()
    Do $$$AssertEquals(events.%Size() _ "|" _ ..Described(events, 0), "1|refused-connection|" _ now, "one event with that outcome and instant")
    Do $$$AssertEquals(..Rows("weather-source"), 0, "no reading")
}

Method TestNoStationHumidityGivesAGoodAttemptWithForecastRowsOnly()
{
    If '..Guard() Quit
    Set standIn = "OcuDocket.Test.Flow.WeatherStandIn"
    Set now = ..Now()
    Do ..Serve(..HourAt(now, -2), 50, ..Shift(now, -3000), 88)
    Do $ClassMethod(standIn, "SetBody", "obs-KCXY", "{""properties"": {""timestamp"": """ _ ..Offset(now) _ """, ""relativeHumidity"": {""unitCode"": ""wmoUnit:percent"", ""value"": null}}}")
    Set command = ..Attempt($ClassMethod(standIn, "Address"), now, .outcome)
    Do $$$AssertEquals(command.Outcome, "good", "the attempt is good")
    Do $$$AssertEquals(..Rows("weather-source"), 75, "75 forecast rows")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading WHERE source = 'weather-source' AND readingType = 'current'")
    Do result.%Next()
    Do $$$AssertEquals(+result.n, 0, "and no current row")
}

/// One attempt over a station list of KCXY then KMDT, where the first station fails as the mode says (a per-name mode of the
/// stand-in, or a body that is not JSON for "not-json"): the attempt is good, the forecast rows are stored, the one current row
/// is KMDT's reading, KCXY was asked tries times and KMDT once, and the feed event is good.
Method StationFailure(mode As %String, tries As %Integer)
{
    Set standIn = "OcuDocket.Test.Flow.WeatherStandIn"
    Set now = ..Now()
    Set observed = ..Shift(now, -3000)
    Do ..Serve(..HourAt(now, -2), 50, ..Shift(now, -6000), 88)
    Do $ClassMethod(standIn, "SetBody", "stations", {"features": [{"properties": {"stationIdentifier": "KCXY"}}, {"properties": {"stationIdentifier": "KMDT"}}]}.%ToJSON())
    Do $ClassMethod(standIn, "SetBody", "obs-KMDT", ..ObservationBody(observed, 77))
    If mode = "not-json" {
        Do $ClassMethod(standIn, "SetBody", "obs-KCXY", "this is not json")
    } Else {
        Do $ClassMethod(standIn, "SetPathMode", "obs-KCXY", mode)
    }
    Set command = ..Attempt($ClassMethod(standIn, "Address"), now, .outcome, 5)
    Do $$$AssertEquals(command.Outcome, "good", mode _ ": the attempt is good, the first station's failure is passed over")
    Do $$$AssertEquals($ClassMethod(standIn, "Count", ..#Observation), tries, mode _ ": the first station was asked " _ tries _ " times")
    Do $$$AssertEquals($ClassMethod(standIn, "Count", "/stations/KMDT/observations/latest"), 1, mode _ ": the second station was asked once")
    Do $$$AssertEquals(..Rows("weather-source"), 76, mode _ ": the forecast rows and the one current row are stored")
    Set current = ##class(OcuDocket.Test.Ops.StepOneDeclarationsTest).SqlRow("OcuHumidityReading", "humidity, dataTime", "weather-source-current-" _ ..Compact(observed))
    Do $$$AssertEquals(+current.humidity _ "|" _ current.dataTime, "77|" _ now, mode _ ": the current row is the second station's reading")
    Set events = ..Events()
    Do $$$AssertEquals(events.%Size() _ "|" _ ..Described(events, 0), "1|good|" _ now, mode _ ": one good event")
}

Method TestARefusedFirstStationIsPassedOverAndTheSecondGivesTheCurrentRow()
{
    If '..Guard() Quit
    Do ..StationFailure("403", 2)
}

Method TestAFirstStationThatDoesNotAnswerIsPassedOverAndTheSecondGivesTheCurrentRow()
{
    If '..Guard() Quit
    Do ..StationFailure("hold", 2)
}

Method TestAFirstStationWhoseAnswerIsNotJsonIsPassedOverAndTheSecondGivesTheCurrentRow()
{
    If '..Guard() Quit
    Do ..StationFailure("not-json", 1)
}

/// DueNow reads the address, the ready state, the install's record and the minutes of the instance. The ready state comes from
/// WeatherReadiness, which answers what the test sets; the address, the minutes and the install's start are the instance's
/// own record, put back at the end.
Method TestDueNowFollowsTheAddressTheReadyStateTheInstallAndTheMinutes()
{
    If '..Guard() Quit
    Set due = "OcuDocket.Test.Flow.WeatherReadiness"
    Set fixture = "OcuDocket.Test.Product.ReadingsFixture"
    Set now = "2026-12-11T12:00:00Z", address = "https://example.invalid"
    Do ..InstallStartedSave()
    Set ^OcuDocket.Config("installStarted") = "0001-01-01T00:00:00Z"
    Set ^||OcuDocketWeatherReady = 1
    Do $ClassMethod(fixture, "SetWeather", address, 10)
    Do $$$AssertEquals($ClassMethod(due, "DueNow", "", now), 1, "an address, ready, no install under way, no earlier attempt: due")
    Do $$$AssertEquals($ClassMethod(due, "DueNow", "2026-12-11T11:50:01Z", now), 0, "9 minutes 59 seconds after the last start, with 10 minutes: not due")
    Do $$$AssertEquals($ClassMethod(due, "DueNow", "2026-12-11T11:50:00Z", now), 1, "10 minutes after the last start: due")
    Set ^||OcuDocketWeatherReady = 0
    Do $$$AssertEquals($ClassMethod(due, "DueNow", "", now), 0, "not ready: not due")
    Set ^||OcuDocketWeatherReady = 1
    Set ^OcuDocket.Config("installStarted") = "9999-12-31T23:59:59Z"
    Do $$$AssertEquals($ClassMethod(due, "DueNow", "", now), 0, "an install under way (started after the install ended): not due")
    Set ^OcuDocket.Config("installStarted") = "0001-01-01T00:00:00Z"
    Do $ClassMethod(fixture, "SetWeather", "", 10)
    Do $$$AssertEquals($ClassMethod(due, "DueNow", "", now), 0, "an empty address: not due")
    Do $ClassMethod(fixture, "SetWeather", address, 0)
    Do $$$AssertEquals($ClassMethod(due, "DueNow", "2026-12-11T11:59:55Z", now), 0, "minutes 0 count as 1: 5 seconds after the last start is not due")
    Do $$$AssertEquals($ClassMethod(due, "DueNow", "2026-12-11T11:58:59Z", now), 1, "and 61 seconds after it is due")
    Kill ^||OcuDocketWeatherReady
    Do ..InstallStartedBack()
    Do $ClassMethod(fixture, "PutWeatherBack")
}

/// Weather.Attempt over the real bridge: a good attempt has no detail, a refused connection gives its outcome and the text of the
/// failure, and neither writes anything.
Method TestAnAttemptGivesTheFailureTextOfANotGoodOutcomeAndNoneWhenGood()
{
    If '..Guard() Quit
    Set standIn = "OcuDocket.Test.Flow.WeatherStandIn"
    Set now = ..Now()
    Do ..Serve(..HourAt(now, -2), 50, ..Shift(now, -3000), 88)
    Set sc = ##class(OcuDocket.Flow.Weather).Attempt($ClassMethod(standIn, "Address"), now, 5, 0, .command, .detail)
    Do $$$AssertStatusOK(sc, "a good attempt answers OK")
    Do $$$AssertEquals(command.Outcome _ "|" _ detail, "good|", "it is good and has no detail")
    Set sc = ##class(OcuDocket.Flow.Weather).Attempt($Parameter(standIn, "Refused"), now, 5, 0, .command, .detail)
    Do $$$AssertStatusOK(sc, "a refused connection answers OK too")
    Do $$$AssertEquals(command.Outcome, "refused-connection", "its outcome is refused-connection")
    Do $$$AssertTrue(detail [ "refused", "and the detail says so: " _ detail)
    Do $$$AssertEquals(command.Rows.Size, 0, "it holds no rows")
    Do $$$AssertEquals(..Events().%Size(), 0, "and Attempt wrote no event")
}

/// A bridge that fails (a function the module does not have) is a no-answer command with no rows, the bridge's error and its text.
Method TestAFailingBridgeGivesANoAnswerCommandTheErrorAndItsText()
{
    Set now = ..Now()
    Set bridged = ##class(OcuDocket.Rules.Bridge).Call("ocudocket_io.weather_feed:nothing", [], .result)
    Do $$$AssertStatusNotOK(bridged, "the bridge refuses a function the module does not have")
    Set sc = ##class(OcuDocket.Flow.Weather).Build(bridged, result, now, .command, .detail)
    Do $$$AssertStatusNotOK(sc, "the command is built and the status is the bridge's error")
    Do $$$AssertEquals(command.Outcome _ "|" _ command.AttemptedAt _ "|" _ command.Rows.Size, "no-answer|" _ now _ "|0", "a no-answer command of the instant with no rows")
    Do $$$AssertEquals(detail, $System.Status.GetOneStatusText(bridged), "the detail is the bridge's text")
    Do $$$AssertTrue(detail '= "", "and it is not empty")
}

/// An answer of the bridge that is not what ocudocket_io.weather_feed.fetch gives is a no-answer command with the error status.
Method TestAMalformedBridgeResultGivesANoAnswerCommandAndTheError()
{
    Set now = ..Now()
    Set results = ["text", 42, [], {}, {"outcome": "excellent"}, {"outcome": "good"}, {"outcome": "good", "rows": "no"}, {"outcome": "good,no-answer"}, {"outcome": 7}]
    Set iterator = results.%GetIterator()
    While iterator.%GetNext(.index, .result) {
        Set sc = ##class(OcuDocket.Flow.Weather).Build($$$OK, result, now, .command, .detail)
        Do $$$AssertStatusNotOK(sc, "malformed result " _ index _ " is an error")
        Do $$$AssertEquals(command.Outcome _ "|" _ command.Rows.Size, "no-answer|0", "result " _ index _ " gives a no-answer command with no rows")
        Do $$$AssertTrue(detail '= "", "result " _ index _ " has its text")
    }
    Set sc = ##class(OcuDocket.Flow.Weather).Build($$$OK, "", now, .command, .detail)
    Do $$$AssertStatusNotOK(sc, "an empty result (the function returned nothing) is an error")
    Set sc = ##class(OcuDocket.Flow.Weather).Build($$$OK, {"outcome": "unreadable-answer", "rows": [], "detail": "not json"}, now, .command, .detail)
    Do $$$AssertStatusOK(sc, "a failed outcome of the four is no error")
    Do $$$AssertEquals(command.Outcome _ "|" _ command.Rows.Size _ "|" _ detail, "unreadable-answer|0|not json", "it keeps its outcome and its text")
    Set sc = ##class(OcuDocket.Flow.Weather).Build($$$OK, {"outcome": "good", "rows": [{"uid": "x"}], "detail": ""}, now, .command, .detail)
    Do $$$AssertStatusOK(sc, "a good outcome with a rows array is no error")
    Do command.Rows.Rewind()
    Do $$$AssertEquals(command.Outcome _ "|" _ command.Rows.Read(1000) _ "|" _ detail, "good|[{""uid"":""x""}]|", "it holds the rows and no detail")
}

Method TestTheRecordedSampleIsKeptByGoodAndFailedAttempts()
{
    If '..Guard() Quit
    Set standIn = "OcuDocket.Test.Flow.WeatherStandIn"
    Set now = ..Now()
    Set sample = ..Snapshot("recorded-sample")
    Set rows = ..Rows("recorded-sample")
    Do $$$AssertEquals(rows, ##class(OcuDocket.Ops.WeatherSampleSeed).Records().%Size(), "the seeded sample's rows are stored")
    Do ..Serve(..HourAt(now, -2), 50, ..Shift(now, -3000), 88)
    Do ..Attempt($ClassMethod(standIn, "Address"), now, .outcome)
    Do $$$AssertEquals(..Snapshot("recorded-sample"), sample, "a good attempt leaves the sample byte for byte")
    For mode = "403", "503", "unreadable" {
        Do $ClassMethod(standIn, "SetMode", mode)
        Do ..Attempt($ClassMethod(standIn, "Address"), ..Shift(now, 600), .outcome, 1)
        Do $$$AssertEquals(..Snapshot("recorded-sample"), sample, mode _ ": a failed attempt leaves the sample")
    }
    Do $$$AssertEquals(..Rows("recorded-sample"), rows, "the count of the sample's rows is the same")
}

Method TestAFeedRowOfAnotherSourceIsRefusedBeforeAnythingIsWritten()
{
    If '..Guard() Quit
    Set now = ..Now()
    Set sample = ..Snapshot("recorded-sample")
    Set rows = ..Humid(..HourAt(now, -1), 3, 50, now)
    Do rows.%Push({"uid": (..#Prefix _ "1"), "source": "recorded-sample", "readingHour": (..HourAt(now, 0)), "humidity": "12.00", "readingType": "forecast", "dataTime": (now)})
    Set sc = ##class(OcuDocket.Flow.Gate).Send(..Feed(now, "good", rows), .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers")
    Do $$$AssertEquals(outcome.Outcome, "failed", "the feed with a row of another source ends failed")
    Do $$$AssertEquals(..Events().%Size(), 0, "no event is written")
    Do $$$AssertEquals(..Rows("weather-source"), 0, "no reading is written")
    Do $$$AssertEquals(..Snapshot("recorded-sample"), sample, "and the recorded sample is as it was")
}

Method TestAFeedWithAnUnknownOutcomeOrAnInstantOfAnotherFormIsRefused()
{
    If '..Guard() Quit
    Set now = ..Now()
    Set sc = ##class(OcuDocket.Flow.Gate).Send(..Feed(now, "excellent", []), .outcome, 120)
    Do $$$AssertEquals(outcome.Outcome, "failed", "an outcome that is none of the four ends failed")
    Set sc = ##class(OcuDocket.Flow.Gate).Send(..Feed(now, "good,no-answer", []), .outcome, 120)
    Do $$$AssertEquals(outcome.Outcome, "failed", "two outcomes of the list in one text end failed")
    Set rows = ..Humid(..HourAt(now, 0), 1, 50, now)
    Do rows.%Get(0).%Set("readingType", "current,forecast")
    Set sc = ##class(OcuDocket.Flow.Gate).Send(..Feed(now, "good", rows), .outcome, 120)
    Do $$$AssertEquals(outcome.Outcome, "failed", "a row of two reading types in one text ends failed")
    Set sc = ##class(OcuDocket.Flow.Gate).Send(..Feed("yesterday", "no-answer", []), .outcome, 120)
    Do $$$AssertEquals(outcome.Outcome, "failed", "an instant of another form ends failed")
    Set rows = ..Humid(..HourAt(now, 0), 1, 50, now)
    Do rows.%Get(0).%Set("uid", "zz-wfeed-forecast-1")
    Set sc = ##class(OcuDocket.Flow.Gate).Send(..Feed(now, "good", rows), .outcome, 120)
    Do $$$AssertEquals(outcome.Outcome, "failed", "a row whose uid does not start with the source ends failed")
    Set sc = ##class(OcuDocket.Flow.Gate).Send(..Feed(now, "good", ..Humid(..HourAt(now, 0), 1, 50, ..Shift(now, -60))), .outcome, 120)
    Do $$$AssertEquals(outcome.Outcome, "failed", "a row whose dataTime is not the instant of the attempt ends failed")
    Do $$$AssertEquals(..Events().%Size(), 0, "no event is written")
    Do $$$AssertEquals(..Rows("weather-source"), 0, "and no reading")
}

Method TestAPeriodUnderWayKeepsItsWarningRecordWhenALaterFetchStartsAfterItsStart()
{
    If '..Guard() Quit
    Set now = ..Now(), zero = ..HourAt(now, 0)
    Set first = ..Shift(zero, -8 * 3600 + 600), second = ..Shift(zero, 600)
    Set start = ..Shift(zero, -10 * 3600)
    Set uid = "storm-warning__weather-source_" _ ..Compact(start)
    Set sc = ##class(OcuDocket.Flow.Gate).Send(..Feed(first, "good", ..Humid(start, 13, 95, first)), .outcome, 120)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the first feed is applied")
    Set one = ..Period(uid)
    Do $$$AssertEquals(one.found, 1, "the first fetch's period has its record")
    Do $$$AssertEquals(one.state _ "|" _ one.start _ "|" _ one.hours _ "|" _ one.source, "open|" _ start _ "|13|weather-source", "open, from its first hour, 13 hours")
    Set sc = ##class(OcuDocket.Flow.Gate).Send(..Feed(second, "good", ..Humid(..Shift(zero, -6 * 3600), 10, 95, second)), .outcome, 120)
    Do $$$AssertEquals(outcome.Outcome, "applied", "the later feed, whose first hour is after the period's start, is applied")
    Set two = ..Period(uid)
    Do $$$AssertEquals(two.state _ "|" _ two.start _ "|" _ two.hours, "open|" _ start _ "|14", "the same record stays open from the same start, now 14 hours")
    Do $$$AssertEquals(two.dataTime, second, "with the later fetch's time")
    Do $$$AssertEquals(..Periods(), 1, "and no other record of the source was written")
}

/// A feed whose write of the readings fails keeps its event and the rows written before the failure, runs the recompute on them,
/// and ends failed: the same uid twice in one command makes its second create fail.
Method TestARecomputeStillRunsWhenTheFeedsWriteOfTheReadingsFails()
{
    If '..Guard() Quit
    Set now = ..Now(), zero = ..HourAt(now, 0)
    Set start = ..Shift(zero, -10 * 3600)
    Set uid = "storm-warning__weather-source_" _ ..Compact(start)
    Set rows = ..Humid(start, 13, 95, now)
    Do rows.%Push(rows.%Get(0))
    Set version = ##class(OcuDocket.Store.State).ChangeNumber()
    Set sc = ##class(OcuDocket.Flow.Gate).Send(..Feed(now, "good", rows), .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers")
    Do $$$AssertEquals(outcome.Outcome, "failed", "a write that fails ends the command failed")
    Do $$$AssertEquals(..Events().%Size(), 1, "the event is kept")
    Do $$$AssertEquals(..Rows("weather-source"), 13, "and so are the rows written before the failure")
    Do $$$AssertTrue(##class(OcuDocket.Store.State).ChangeNumber() > version, "the state version moved")
    Set period = ..Period(uid)
    Do $$$AssertEquals(period.found _ "|" _ period.state _ "|" _ period.hours, "1|open|13", "the recompute ran: the humid period has its open record")
}

/// The item is taken out of the production first, so the declarations add it here and the test does not read an item an earlier
/// test left. The test sets up the state it asserts on: an item that has a job, whatever an earlier test of the class or a
/// restore left, is stopped (and so disabled) first, so the class passes whole, in either order (DW-400).
Method TestTheDeclarationsLeaveTheWeatherItemInTheProductionDisabled()
{
    If '..Guard() Quit
    If ##class(OcuDocket.Product.Production).IsItemRunning(..#Item) Do $$$AssertStatusOK(##class(OcuDocket.Product.Production).StopItem(..#Item), "an item that has a job is stopped before the test reads it")
    Set item = "OcuDocket.Ops.WeatherItem"
    Do $$$AssertEquals($Parameter(item, "ItemName") _ "|" _ $Parameter(item, "ItemClass") _ "|" _ $Parameter(item, "Step"), ..#Item _ "|OcuDocket.Flow.Weather|1", "the declaration names the item, its class and step 1")
    Do $$$AssertEquals(##class(OcuDocket.Product.Production).IsItemRunning(..#Item), 0, "the item has no job before the test")
    Do ##class(OcuDocket.Test.Product.ProductionTest).RemoveItem(..#Item)
    Do $$$AssertNotTrue(##class(OcuDocket.Product.Production).HasItem(..#Item), "the item is out of the production before the declarations run")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.Installer).RunDeclarations(), "the declarations run")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Production).UpdateIfNeeded(), "and the running production takes its configuration")
    Do $$$AssertTrue(##class(OcuDocket.Product.Production).HasItem(..#Item, .enabled), "the production holds the item after the declarations ran")
    Do $$$AssertEquals(+$Get(enabled), 0, "disabled: the installer starts it after the wait for the candidates")
    Do $$$AssertEquals(##class(OcuDocket.Product.Production).IsItemRunning(..#Item), 0, "and it has no job")
}

Method TestTheRunningItemFetchesAtOnceAndThenAfterTheMinutes()
{
    If '..Guard() Quit
    Set standIn = "OcuDocket.Test.Flow.WeatherStandIn"
    Set now = ..Now()
    Do ..Serve(..HourAt(now, -2), 50, ..Shift(now, -3000), 88)
    Do ##class(OcuDocket.Test.Product.ReadingsFixture).SetWeather($ClassMethod(standIn, "Address"), 1)
    Do $$$AssertEquals(##class(OcuDocket.Product.Production).IsItemRunning(..#Item), 0, "the item is not running before the test")
    Set before = ..Now()
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Production).StartItem(..#Item), "the item starts")
    Set first = 0
    For tries = 1:1:100 {
        If ..Events().%Size() > 0 Set first = 1 Quit
        Hang 0.2
    }
    Do $$$AssertTrue(first, "one event appears within 20 seconds of the item's start")
    Set described = ..Described(..Events(), 0)
    Set firstAt = $Piece(described, "|", 2)
    Set seconds = $Select(firstAt = "": 999, 1: ##class(OcuDocket.Flow.Reconcile).Elapsed(before, firstAt))
    Do $$$AssertTrue(seconds < 20, "the first attempt began " _ seconds _ " seconds after the item's start")
    Do $$$AssertEquals($Piece(described, "|"), "good", "and it is good")
    If (firstAt '= "") && (..Seconds(firstAt) < 40) Hang 40 - ..Seconds(firstAt)
    Do $$$AssertEquals(..Events().%Size(), 1, "and no second one 40 seconds after the first began")
    Set second = 0
    For tries = 1:1:110 {
        If ..Events().%Size() > 1 Set second = 1 Quit
        Hang 1
    }
    Do $$$AssertTrue(second, "a second one appears after the minute")
    Set secondAt = $Piece(..Described(..Events(), 1), "|", 2)
    Set gap = $Select((firstAt = "") || (secondAt = ""): 0, 1: ##class(OcuDocket.Flow.Reconcile).Elapsed(firstAt, secondAt))
    Do $$$AssertTrue(gap >= 60, "the second attempt began " _ gap _ " seconds after the first")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Production).StopItem(..#Item), "the item stops")
    Do ##class(OcuDocket.Test.Product.ReadingsFixture).PutWeatherBack()
}

/// The item itself, not DueNow alone, makes no attempt while an install is under way or the address is empty, and fetches at
/// once when both are put right (the item keeps no memory of an attempt it did not make).
Method TestTheRunningItemMakesNoAttemptWhileAnInstallIsUnderWayOrTheAddressIsEmpty()
{
    If '..Guard() Quit
    Set standIn = "OcuDocket.Test.Flow.WeatherStandIn", fixture = "OcuDocket.Test.Product.ReadingsFixture"
    Set now = ..Now()
    Do ..Serve(..HourAt(now, -2), 50, ..Shift(now, -3000), 88)
    Do ..InstallStartedSave()
    Try {
        // An install under way: its start sorts after its end.
        Set ^OcuDocket.Config("installStarted") = "9999-12-31T23:59:59Z"
        Do $ClassMethod(fixture, "SetWeather", $ClassMethod(standIn, "Address"), 1)
        Do $$$AssertEquals(##class(OcuDocket.Product.Production).IsItemRunning(..#Item), 0, "the item is not running before the test")
        Do $$$AssertStatusOK(##class(OcuDocket.Product.Production).StartItem(..#Item), "the item starts")
        Hang 12
        Do $$$AssertEquals(..Events().%Size(), 0, "an install under way: no feed event after 12 seconds (two ticks and more)")
        Do $$$AssertEquals($ClassMethod(standIn, "Count", ..#Forecast), 0, "and no request was made")
        // An empty address, then an install that has ended (in this order, so no tick sees the address with no install).
        Do $ClassMethod(fixture, "SetWeather", "", 1)
        Do ..InstallStartedBack()
        Hang 12
        Do $$$AssertEquals(..Events().%Size(), 0, "an empty address: no feed event after 12 seconds")
        // Both put right: the item fetches at once.
        Do $ClassMethod(fixture, "SetWeather", $ClassMethod(standIn, "Address"), 1)
        Set found = 0
        For tries = 1:1:100 {
            If ..Events().%Size() > 0 Set found = 1 Quit
            Hang 0.2
        }
        Do $$$AssertTrue(found, "an address and no install under way: one event appears within 20 seconds")
        Do $$$AssertEquals(..Described(..Events(), 0) [ "good|", 1, "and it is good")
    } Catch exception {
        Do $$$AssertEquals(exception.DisplayString(), "", "the test ran without an error")
    }
    If ##class(OcuDocket.Product.Production).IsItemRunning(..#Item) Do $$$AssertStatusOK(##class(OcuDocket.Product.Production).StopItem(..#Item), "the item stops")
    Do ..InstallStartedBack()
    Do $ClassMethod(fixture, "PutWeatherBack")
}

/// The item itself sends the command of an attempt that did not end good, and logs a warning with the instant, the outcome and the
/// failure text: nothing listens at the address, so the attempt ends refused-connection.
Method TestTheRunningItemRecordsAnAttemptThatDidNotEndGoodAndLogsItsWarning()
{
    If '..Guard() Quit
    Set fixture = "OcuDocket.Test.Product.ReadingsFixture", refused = $Parameter("OcuDocket.Test.Flow.WeatherStandIn", "Refused")
    Set logMark = ##class(OcuDocket.Test.Flow.RecomputeTest).LogMark()
    Do $ClassMethod(fixture, "SetWeather", refused, 1)
    Do $$$AssertEquals(##class(OcuDocket.Product.Production).IsItemRunning(..#Item), 0, "the item is not running before the test")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Production).StartItem(..#Item), "the item starts")
    Set found = 0
    For tries = 1:1:150 {
        If ..Events().%Size() > 0 Set found = 1 Quit
        Hang 0.2
    }
    Do $$$AssertTrue(found, "one event appears within 30 seconds of the item's start")
    Set described = ..Described(..Events(), 0), attemptedAt = $Piece(described, "|", 2)
    Do $$$AssertEquals($Piece(described, "|"), "refused-connection", "the item's attempt at an address where nothing listens has its event, refused-connection")
    Do $$$AssertEquals(..Rows("weather-source"), 0, "and stores no reading")
    Set text = "The weather attempt at " _ attemptedAt _ " ended refused-connection: " _ refused _ ..#Forecast _ ": connection refused"
    Do $$$AssertEquals(..Warned(logMark, text), 1, "the item logged one warning with the instant, the outcome and the failure text")
    If ##class(OcuDocket.Product.Production).IsItemRunning(..#Item) Do $$$AssertStatusOK(##class(OcuDocket.Product.Production).StopItem(..#Item), "the item stops")
    Do $ClassMethod(fixture, "PutWeatherBack")
}

/// How many warnings of the item the event log holds after the mark (RecomputeTest.LogMark) that contain the text, character for
/// character.
ClassMethod Warned(mark As %Integer, text As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM Ens_Util.Log WHERE ID > ? AND ConfigName = ? AND Type = 3 AND Text [ ?", mark, ..#Item, text)
    Do result.%Next()
    Quit +result.n
}

}
