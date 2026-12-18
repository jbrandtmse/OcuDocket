/// Pins GET /v1/humidity (OcuDocket.Api.Humidity) and the humidity tile of GET /v1/kpis on an installed instance of a stack, with
/// live readings the tests write themselves (no weather service is asked) and the recorded sample the install seeds (step 1: the
/// 80 rows of data/weather-sample-readings.json, read here through WeatherSampleSeed.Records; no test stores a row of the
/// recorded sample): the live, peak, stale, recorded and warning parts in the envelope for each state of the stored rows (live
/// beside the sample, the sample alone, two fetches, a fetch with no current reading, a failed feed after a good one), each figure equal to the value the KPI reader gives for its member, the stale mark at the edge of 3 hours
/// (the pure rule at the second, the call by the clock's test offset), the tile of the KPIs call with its figure and its three
/// definition terms, a reading rounded down to a whole percent on the call, on the tile and in the live
/// reading of task check 3 (GET /v1/humidity/task-check, DW-390), a KPI whose cube class is not compiled applies with no definition, and a KPI whose cube class is not compiled
/// or that the product gives no value never fails a call. STACK ONLY,
/// NEVER A DEVELOPMENT SLOT: it switches step 1 on and runs the declarations (ReadingsFixture.StepOne, put back when the class
/// ends), writes and deletes readings, feed events and humid period records, compiles one test declaration and sets the clock's test
/// offset (killed after each test). It runs only where an install has ended. Each test removes what it wrote.
Class OcuDocket.Test.Api.HumidityTest Extends %UnitTest.TestCase
{

/// The uids of the readings the tests store start with this.
Parameter Prefix = "zz74-api-";

/// The test declaration of a humidity KPI whose cube class is not compiled.
Parameter Absent = "OcuDocket.Test.Api.ZzHumidityAbsent";

XData AbsentSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.HumidityKpi
    {
    Parameter Step = "@STEP@";
    Parameter KpiName = "OcuZzHumidity";
    Parameter CubeName = "OcuZzHumidityAbsent";
    Parameter CubeClass = "OcuDocket.BI.OcuZzHumidityAbsent";
    }
}

/// The test declaration of a humidity KPI whose cube class is compiled but whose KPI the product does not hold: its read fails.
Parameter Missing = "OcuDocket.Test.Api.ZzHumidityMissing";

XData MissingSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.HumidityKpi
    {
    Parameter Step = "@STEP@";
    Parameter KpiName = "OcuZzHumidityMissing";
    }
}

Property Ready As %Boolean [ InitialExpression = 0 ];

Property ReadingMark As %Integer;

Property EventMark As %Integer;

Property PeriodMark As %Integer;

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).StepOne()
    If $$$ISERR(sc) Quit sc
    Set fixture = "OcuDocket.Test.Product.ReadingsFixture"
    Set ..ReadingMark = $ClassMethod(fixture, "Mark", "OcuHumidityReading")
    Set ..EventMark = $ClassMethod(fixture, "Mark", "OcuFeedEvent")
    Set ..PeriodMark = $ClassMethod(fixture, "Mark", "OcuHumidPeriod")
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Kill ^OcuDocket.Clock("testOffset")
    If ..Ready {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Absent)
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Missing)
        Do ..Clean()
        Do ..Rebuild()
        Do ..Clean()
    }
    Do ##class(OcuDocket.Test.Product.ReadingsFixture).Restore()
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Clock("testOffset")
    If ..Ready Do ..Clean()
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Clock("testOffset")
    If ..Ready {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Absent)
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Missing)
        Do ..Clean()
    }
    Quit $$$OK
}

Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// Removes the rows, the feed events and the humid period records written since the class began, after the feed commands settled.
Method Clean()
{
    Set fixture = "OcuDocket.Test.Product.ReadingsFixture"
    Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(0, "OcuDocket.Flow.Feed")
    Do $ClassMethod(fixture, "DeleteSince", "OcuFeedEvent", ..EventMark)
    Do $ClassMethod(fixture, "DeleteSince", "OcuHumidityReading", ..ReadingMark)
    Do $ClassMethod(fixture, "DeleteSince", "OcuHumidPeriod", ..PeriodMark)
}

/// A recompute that writes only its own event: a feed command of a failed attempt, sent through the gate. It builds the own cubes.
Method Rebuild()
{
    Set command = ##class(OcuDocket.Flow.Feed).%New()
    Set command.AttemptedAt = ##class(OcuDocket.Core.Clock).Now()
    Set command.Outcome = "no-answer"
    Set sc = ##class(OcuDocket.Flow.Gate).Send(command, .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers the feed command")
    Do $$$AssertEquals($Select($IsObject($Get(outcome)): outcome.Outcome, 1: "none"), "applied", "the change item applies it")
}

/// The instant that many seconds after the instant.
ClassMethod Shift(instant As %String, seconds As %Integer) As %String
{
    Set h = $ZDateTimeH($Translate($Extract(instant, 1, 19), "T", " "), 3)
    Set total = ($Piece(h, ",", 1) * 86400) + $Piece(h, ",", 2) + seconds
    Quit $Translate($ZDateTime((total \ 86400) _ "," _ (total # 86400), 3, 1), " ", "T") _ "Z"
}

/// The hour of the instant, that many hours on.
ClassMethod HourAt(instant As %String, offset As %Integer) As %String
{
    Quit ..Shift($Extract(instant, 1, 13) _ ":00:00Z", offset * 3600)
}

/// Stores a reading of the test.
Method Put(number As %Integer, source As %String, hour As %String, humidity As %Numeric, type As %String, dataTime As %String)
{
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).MakeReading(..#Prefix _ number, source, hour, humidity, type, dataTime), "reading " _ number _ " is stored")
}

/// Stores the current reading and the forecast hours of one fetch of a source from the fetch's hour: the current reading of the
/// humidity, and one forecast row for each of the humidities. The uids start at the number.
Method Fetch(number As %Integer, source As %String, dataTime As %String, current As %String, forecast As %List)
{
    Set from = ..HourAt(dataTime, 0)
    If current '= "" Do ..Put(number, source, from, current, "current", dataTime)
    For i = 1:1:$ListLength(forecast) {
        Do ..Put(number + i, source, ..HourAt(dataTime, i - 1), $List(forecast, i), "forecast", dataTime)
    }
}

/// The envelope of the call GET /v1/humidity through the router, and its status in httpStatus.
ClassMethod Envelope(Output httpStatus As %String) As %DynamicObject
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/humidity", "GET", .httpStatus, .contentType)
    Quit {}.%FromJSON(body)
}

/// The tile of the humidity KPI in the call GET /v1/kpis, or an empty string.
ClassMethod Tile(id As %String = "OcuHumidity", Output httpStatus As %String) As %DynamicObject
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/kpis", "GET", .httpStatus, .contentType)
    Set iterator = {}.%FromJSON(body).data.%GetIterator()
    While iterator.%GetNext(.index, .kpi) {
        If kpi.id = id Quit
    }
    Quit $Select($IsObject($Get(kpi)) && (kpi.id = id): kpi, 1: "")
}

/// The value of each member that the KPI reader gives: an object of member name to value.
ClassMethod KpiValues() As %DynamicObject
{
    Set declaration = "OcuDocket.Ops.HumidityKpi"
    Set sc = ##class(OcuDocket.Product.KpiGate).Read($ClassMethod(declaration, "Reads"), .values)
    If $$$ISERR(sc) Quit {}
    Quit $ClassMethod(declaration, "Values", values)
}

/// The reading in one line: its figure text and value, hour, data time and source.
ClassMethod Line(reading As %DynamicObject) As %String
{
    If '$IsObject(reading) Quit "null"
    Quit reading.humidity.text _ "|" _ reading.humidity.value _ "|" _ reading.at _ "|" _ reading.dataTime _ "|" _ reading.source
}

/// The JSON shape of a reading as contract/humidity.json's Reading gives it: four keys; humidity a figure of two keys, its text and
/// value strings; at, dataTime and source strings.
Parameter ReadingShape = "4|2|string|string|string|string|string";

/// The JSON shape of a reading, written as ReadingShape is, or "null".
ClassMethod Shape(reading As %DynamicObject) As %String
{
    If '$IsObject(reading) Quit "null"
    Set figure = reading.humidity
    If '$IsObject(figure) Quit reading.%Size() _ "|" _ reading.%GetTypeOf("humidity")
    Quit reading.%Size() _ "|" _ figure.%Size() _ "|" _ figure.%GetTypeOf("text") _ "|" _ figure.%GetTypeOf("value") _ "|" _ reading.%GetTypeOf("at") _ "|" _ reading.%GetTypeOf("dataTime") _ "|" _ reading.%GetTypeOf("source")
}

/// How many storm warnings of the source the call serves.
ClassMethod WarningsOf(source As %String) As %Integer
{
    Set count = 0
    Set iterator = ..Envelope().data.warnings.%GetIterator()
    While iterator.%GetNext(.index, .warning) {
        If (warning.source = source) && (warning.kind = "storm-warning") Set count = count + 1
    }
    Quit count
}

/// The call's data in one line, to compare two answers.
ClassMethod Whole(data As %DynamicObject) As %String
{
    Quit ..Line(data.live) _ " ## " _ ..Line(data.peak) _ " ## " _ ..Line(data.recorded) _ " ## " _ data.stale
}

/// The sample's current reading, as the seed's file holds it (an object), or an empty string when it holds none.
ClassMethod SampleCurrent() As %DynamicObject
{
    Set found = ""
    Set records = ##class(OcuDocket.Ops.WeatherSampleSeed).Records()
    If '$IsObject(records) Quit ""
    Set iterator = records.%GetIterator()
    While iterator.%GetNext(.index, .record) {
        If record.readingType = "current" Set found = record
    }
    Quit found
}

/// The earliest hour of the sample's forecast rows, from the hour of its current reading's data time on, whose humidity is the
/// value (as numbers), or an empty string when there is none.
ClassMethod SamplePeakAt(value As %String) As %String
{
    Set found = ""
    Set current = ..SampleCurrent()
    Set records = ##class(OcuDocket.Ops.WeatherSampleSeed).Records()
    If '$IsObject(current) || '$IsObject(records) Quit ""
    Set from = $Extract(current.dataTime, 1, 13) _ ":00:00Z"
    Set iterator = records.%GetIterator()
    While iterator.%GetNext(.index, .record) {
        If (record.readingType = "forecast") && (record.dataTime = current.dataTime) && (record.readingHour ] from || (record.readingHour = from)) && (+record.humidity = +value) {
            If (found = "") || (found ] record.readingHour) Set found = record.readingHour
        }
    }
    Quit found
}

/// Asserts that the reading is the sample's current reading: its source, hour and data time are the file's, its figure's value is
/// the KPI's value of recorded-now (which is the file's humidity) and its text is the formatter's rounded down form of that value.
Method AssertSampleCurrent(reading As %DynamicObject, values As %DynamicObject)
{
    Set current = ..SampleCurrent()
    If '$$$AssertTrue($IsObject(current) && $IsObject(reading), "the sample has a current reading and the call serves one") Quit
    Do $$$AssertEquals(reading.source, "recorded-sample", "recorded: its source")
    Do $$$AssertEquals(reading.at, current.readingHour, "recorded: the hour of the sample's current row")
    Do $$$AssertEquals(reading.dataTime, current.dataTime, "recorded: the time the sample was recorded")
    Do $$$AssertEquals(reading.humidity.value, values.%Get("recorded-now"), "recorded: the figure's value is the KPI's value of recorded-now")
    Do $$$AssertEquals(+reading.humidity.value, +current.humidity, "recorded: and it is the sample's humidity")
    Do $$$AssertEquals(reading.humidity.text, ##class(OcuDocket.Text.Formatter).Humidity(reading.humidity.value), "recorded: the figure's text is the formatter's, rounded down")
    Do $$$AssertEquals(reading.humidity.text, "89%", "recorded: the sample's 89.58 reads 89%, under the rule's 90%")
    Do $$$AssertEquals(..Shape(reading), ..#ReadingShape, "recorded: the contract's four keys, the figure's text and value strings")
}

/// Asserts that the peak is the sample's: the KPI's value of recorded-ahead, at the earliest hour of the sample's forecast rows
/// that holds it, from the sample's data time, of the source recorded-sample.
Method AssertSamplePeak(peak As %DynamicObject, values As %DynamicObject)
{
    Set current = ..SampleCurrent()
    If '$$$AssertTrue($IsObject(current) && $IsObject(peak), "the sample has a current reading and the call serves a peak") Quit
    Do $$$AssertEquals(peak.source, "recorded-sample", "peak: of the sample")
    Do $$$AssertEquals(peak.humidity.value, values.%Get("recorded-ahead"), "peak: the figure's value is the KPI's value of recorded-ahead")
    Do $$$AssertNotEquals(..SamplePeakAt(peak.humidity.value), "", "peak: the sample's forecast rows hold that value")
    Do $$$AssertEquals(peak.at, ..SamplePeakAt(peak.humidity.value), "peak: at the earliest hour that holds it")
    Do $$$AssertEquals(peak.dataTime, current.dataTime, "peak: the time the sample was recorded")
}

/// The stand of a live fetch an hour ago and its rows, for several tests: the data time and the stored values. The current
/// reading is 87 and the forecast hours from the data hour on are 80, 85, 92.5, 92.5 and 70, so the peak is 92.5 at the third hour.
/// The uids of its rows are the test's prefix and the numbers from the one given.
Method LiveRows(number As %Integer = 1) As %String
{
    Set dataTime = ..Shift(##class(OcuDocket.Core.Clock).Now(), -3600)
    Do ..Fetch(number, "weather-source", dataTime, 87, $ListBuild(80, 85, 92.5, 92.5, 70))
    Quit dataTime
}

Method TestALiveReadingShowsItsFiguresItsPeakAndNoStaleMark()
{
    If '..Guard() Quit
    Set liveWarnings = ..WarningsOf("weather-source")
    Set dataTime = ..LiveRows()
    Do ..Rebuild()
    Set envelope = ..Envelope(.status)
    Set data = envelope.data
    Do $$$AssertEquals($Extract(status, 1, 3), "200", "the status is 200: " _ status)
    Do $$$AssertTrue(envelope.%IsDefined("asOf") && envelope.%IsDefined("dataset") && envelope.%IsDefined("stateVersion"), "the envelope's fields")
    Do $$$AssertEquals(data.live.humidity.text, "87%", "live: the figure's text is the whole percent")
    Do $$$AssertEquals(data.live.source, "weather-source", "live: the source")
    Do $$$AssertEquals(data.live.at, ..HourAt(dataTime, 0), "live: the hour of the row")
    Do $$$AssertEquals(data.live.dataTime, dataTime, "live: the data time of the row")
    Do $$$AssertEquals(data.peak.humidity.text, "92%", "peak: 92.5 is written 92%")
    Do $$$AssertEquals(data.peak.at, ..HourAt(dataTime, 2), "peak: the earliest hour that holds the value")
    Do $$$AssertEquals(data.peak.dataTime, dataTime, "peak: the data time of the fetch")
    Do $$$AssertEquals(data.peak.source, "weather-source", "peak: the source shown")
    Set values = ..KpiValues()
    Do ..AssertSampleCurrent(data.recorded, values)
    Do $$$AssertEquals(data.stale, 0, "an hour old data is not stale")
    Do $$$AssertEquals(..WarningsOf("recorded-sample"), 1, "the warnings hold the one recorded storm warning")
    Do $$$AssertEquals(..WarningsOf("weather-source"), liveWarnings, "and the test's live rows add none of the weather source")
    Do $$$AssertEquals(data.%Size() _ "|" _ data.%GetTypeOf("stale"), "7|boolean", "the data holds the contract's seven keys, stale a JSON boolean")
    Do $$$AssertEquals(data.%GetTypeOf("liveOff"), "boolean", "liveOff is a JSON boolean")
    Do $$$AssertEquals(data.%GetTypeOf("liveWarning"), "boolean", "liveWarning is a JSON boolean")
    Do $$$AssertEquals(..Shape(data.live), ..#ReadingShape, "live: the contract's four keys, the figure's text and value strings")
    Do $$$AssertEquals(..Shape(data.peak), ..#ReadingShape, "peak: the same shape")
    Do $$$AssertEquals(data.live.humidity.value, values.%Get("live-now"), "the live figure's value is the KPI's value of live-now")
    Do $$$AssertEquals(data.peak.humidity.value, values.%Get("live-ahead"), "the peak's value is the KPI's value of live-ahead")
    Do $$$AssertEquals(+values.%Get("live-now"), 87, "the KPI holds 87 for live-now")
    Do $$$AssertEquals(+values.%Get("live-ahead"), 92.5, "and 92.5 (a decimal) for live-ahead")
    Set tile = ..Tile(, .tileStatus)
    Do $$$AssertEquals($Extract(tileStatus, 1, 3), "200", "the KPIs call answers 200")
    Do $$$AssertEquals(tile.figure.text, data.live.humidity.text, "the tile's figure is the live figure")
    Do $$$AssertEquals(tile.figure.value, data.live.humidity.value, "and its value")
    Do $$$AssertEquals(tile.figure.%GetTypeOf("value"), "string", "the tile's figure value is a JSON string")
    Do $$$AssertEquals(tile.units, ##class(OcuDocket.Text.Renderer).Render("humidity.kpi.units"), "the tile's units are the catalog's")
    Do $$$AssertEquals(tile.%IsDefined("rows"), 0, "the tile has no rows")
    Do $$$AssertEquals(tile.definition.counted _ "|" _ tile.definition.against _ "|" _ tile.definition.leftOut, ##class(OcuDocket.Text.Renderer).Render("humidity.kpi.counted") _ "|" _ ##class(OcuDocket.Text.Renderer).Render("humidity.kpi.against") _ "|" _ ##class(OcuDocket.Text.Renderer).Render("humidity.kpi.left-out"), "the three definition terms are the catalog's")
}

/// DW-390: a reading under the rule's threshold never reads as meeting it. A live fetch of 89.58 with a 92.5 peak reads 89% and 92%
/// on the call, on the tile of the KPIs call and under the rule of task check 3, whose threshold reads 90%; the stored values stay.
Method TestAReadingUnderTheThresholdIsRoundedDownOnTheTileAndUnderTheRule()
{
    If '..Guard() Quit
    Set dataTime = ..Shift(##class(OcuDocket.Core.Clock).Now(), -3600)
    Do ..Fetch(1, "weather-source", dataTime, 89.58, $ListBuild(80, 89.58, 92.5, 70))
    Do ..Rebuild()
    Set data = ..Envelope(.status).data
    Do $$$AssertEquals($Extract(status, 1, 3), "200", "the status is 200: " _ status)
    Do $$$AssertEquals(data.live.humidity.text, "89%", "live: 89.58 reads 89%")
    Do $$$AssertEquals(+data.live.humidity.value, 89.58, "live: the value is the stored one")
    Do $$$AssertEquals(data.peak.humidity.text, "92%", "peak: 92.5 reads 92%")
    Set tile = ..Tile(, .tileStatus)
    Do $$$AssertEquals($Extract(tileStatus, 1, 3), "200", "the KPIs call answers 200")
    Do $$$AssertEquals(tile.figure.text, "89%", "the tile's figure reads 89%")
    Do $$$AssertEquals(tile.figure.text, data.live.humidity.text, "and equals the live reading's text")
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/humidity/task-check", "GET", .checkStatus, .contentType)
    Do $$$AssertEquals($Extract(checkStatus, 1, 3), "200", "task check 3 answers 200: " _ checkStatus)
    Set check = {}.%FromJSON(body).data
    Do $$$AssertEquals(check.live.humidity.text, "89%", "task check 3: the live reading reads 89%")
    Do $$$AssertEquals(check.rule.threshold.text, "90%", "beside the rule's 90%")
}

Method TestTheStaleRuleChangesAtThreeHoursToTheSecond()
{
    Set area = "OcuDocket.Api.Humidity"
    Set data = "2026-12-11T05:30:00Z"
    Do $$$AssertEquals($ClassMethod(area, "IsStale", data, "2026-12-11T08:30:00Z"), 1, "3 hours 0 seconds is stale")
    Do $$$AssertEquals($ClassMethod(area, "IsStale", data, "2026-12-11T08:29:59Z"), 0, "2 hours 59 minutes 59 seconds is not")
    Do $$$AssertEquals($ClassMethod(area, "IsStale", data, "2026-12-11T05:30:00Z"), 0, "no time at all is not")
    Do $$$AssertEquals($Parameter(area, "StaleSeconds"), 10800, "3 hours are 10800 seconds")
}

Method TestTheCallTurnsStaleWhenTheClockPassesThreeHours()
{
    If '..Guard() Quit
    Set dataTime = ..LiveRows()
    Do ..Rebuild()
    Set elapsed = ##class(OcuDocket.Flow.Reconcile).Elapsed(dataTime, ##class(OcuDocket.Core.Clock).Now())
    Set ^OcuDocket.Clock("testOffset") = 10800 - 20 - elapsed
    Set before = ..Envelope()
    Set ^OcuDocket.Clock("testOffset") = 10800 + 20 - elapsed
    Set after = ..Envelope()
    Kill ^OcuDocket.Clock("testOffset")
    Do $$$AssertEquals(before.data.stale, 0, "20 seconds short of 3 hours: not stale")
    Do $$$AssertEquals(after.data.stale, 1, "20 seconds past 3 hours: stale")
    Do $$$AssertEquals(after.data.live.humidity.text, "87%", "a stale reading keeps its figure")
    Do $$$AssertEquals(after.data.live.dataTime, dataTime, "and its time")
    Do $$$AssertEquals(after.data.peak.source, "weather-source", "the peak is still of the weather source")
}

Method TestWithOnlyTheRecordedSampleLiveIsNullAndTheRecordedFiguresShow()
{
    If '..Guard() Quit
    Do ..Rebuild()
    Set data = ..Envelope().data
    Set values = ..KpiValues()
    Do $$$AssertEquals(data.%GetTypeOf("live"), "null", "live is null")
    Do $$$AssertEquals(data.stale, 0, "stale is false")
    Do ..AssertSampleCurrent(data.recorded, values)
    Do ..AssertSamplePeak(data.peak, values)
    Set tile = ..Tile()
    Do $$$AssertEquals(tile.figure.text, data.recorded.humidity.text, "the tile's figure is the sample's when no live reading exists")
}

Method TestLiveAndRecordedBothShowAndTheRecordedRowsStayAsTheyAre()
{
    If '..Guard() Quit
    Do ..Rebuild()
    Set alone = ..Line(..Envelope().data.recorded)
    Do $$$AssertNotEquals(alone, "null", "the recorded reading is there before the live rows are")
    Set dataTime = ..LiveRows(10)
    Do ..Rebuild()
    Set data = ..Envelope().data
    Do $$$AssertEquals(data.live.humidity.text, "87%", "live shows")
    Do $$$AssertEquals(..Line(data.recorded), alone, "the recorded reading is what it was")
    Do ..AssertSampleCurrent(data.recorded, ..KpiValues())
    Do $$$AssertEquals(data.peak.source, "weather-source", "the peak is the live source's")
    Do $$$AssertEquals(..Tile().figure.text, "87%", "the tile shows the live state")
}

Method TestWithNoLiveReadingLiveIsNullAndTheSampleShows()
{
    If '..Guard() Quit
    Do ..Rebuild()
    Set envelope = ..Envelope(.status)
    Do $$$AssertEquals($Extract(status, 1, 3), "200", "the status is 200: " _ status)
    Do $$$AssertEquals(envelope.data.%GetTypeOf("live"), "null", "live is null")
    Do $$$AssertEquals(envelope.data.%GetTypeOf("recorded"), "object", "recorded is the sample's reading")
    Do $$$AssertEquals(envelope.data.%GetTypeOf("peak"), "object", "and so is the peak")
    Do $$$AssertEquals(envelope.data.stale, 0, "stale is false")
    Set tile = ..Tile(, .tileStatus)
    Do $$$AssertEquals($Extract(tileStatus, 1, 3), "200", "the KPIs call answers 200")
    Do $$$AssertEquals(tile.figure.text, envelope.data.recorded.humidity.text, "the tile's figure is the sample's current figure, not the no-value text")
    Do $$$AssertEquals(tile.figure.value, envelope.data.recorded.humidity.value, "with the sample's value")
}

Method TestTheNewestFetchGivesTheLiveReadingAndThePeak()
{
    If '..Guard() Quit
    Set now = ##class(OcuDocket.Core.Clock).Now()
    Set first = ..Shift(now, -7200), second = ..Shift(now, -3600)
    Do ..Fetch(1, "weather-source", first, 60, $ListBuild(99, 99, 99, 99, 99, 99))
    Do ..Fetch(20, "weather-source", second, 87, $ListBuild(80, 90, 85))
    Do ..Rebuild()
    Set data = ..Envelope().data
    Do $$$AssertEquals(data.live.humidity.text, "87%", "live is of the second fetch")
    Do $$$AssertEquals(data.live.dataTime, second, "with its time")
    Do $$$AssertEquals(data.peak.humidity.text, "90%", "the peak is of the second fetch's hours only, not the first's 99")
    Do $$$AssertEquals(data.peak.dataTime, second, "with its time")
    Do $$$AssertEquals(data.peak.at, ..HourAt(second, 1), "at its hour")
}

Method TestAFetchWithNoCurrentReadingLeavesTheEarlierLiveReading()
{
    If '..Guard() Quit
    Set now = ##class(OcuDocket.Core.Clock).Now()
    Set first = ..Shift(now, -7200), second = ..Shift(now, -3600)
    Do ..Fetch(1, "weather-source", first, 60, $ListBuild(61, 62))
    Do ..Fetch(20, "weather-source", second, "", $ListBuild(70, 75, 72))
    Do ..Rebuild()
    Set data = ..Envelope().data
    Do $$$AssertEquals(data.live.humidity.text, "60%", "live keeps the first fetch's current reading")
    Do $$$AssertEquals(data.live.dataTime, first, "with the first fetch's time")
    Do $$$AssertEquals(data.peak.humidity.text, "75%", "the peak is of the second fetch")
    Do $$$AssertEquals(data.peak.dataTime, second, "with its time")
}

Method TestAFailedFeedLeavesTheLastGoodReadingUntilItIsStale()
{
    If '..Guard() Quit
    Set dataTime = ..LiveRows()
    Do ..Rebuild()
    Set good = ..Whole(..Envelope().data)
    Do ..Rebuild()
    Set data = ..Envelope().data
    Do $$$AssertEquals(..Whole(data), good, "a failed feed after a good one changes no reading")
    Set elapsed = ##class(OcuDocket.Flow.Reconcile).Elapsed(dataTime, ##class(OcuDocket.Core.Clock).Now())
    Set ^OcuDocket.Clock("testOffset") = 10800 + 20 - elapsed
    Set late = ..Envelope().data
    Kill ^OcuDocket.Clock("testOffset")
    Do $$$AssertEquals(late.stale, 1, "3 hours on, the same reading is stale")
    Do $$$AssertEquals(..Line(late.live), ..Line(data.live), "with the same figure and time")
}

Method TestAKpiWhoseCubeClassIsNotCompiledGivesNoValueAndNoFailure()
{
    If '..Guard() Quit
    Set declaration = ..#Absent
    Do $$$AssertEquals(##class(%Dictionary.CompiledClass).%ExistsId($Parameter("OcuDocket.Ops.HumidityKpi", "CubeClass")), 1, "the real cube class is compiled")
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", declaration, $ClassMethod(fixture, "Source", $ClassName(), "AbsentSource", declaration, "", "1")), "the test declaration compiles")
    Do $$$AssertEquals($ClassMethod(declaration, "Applied"), 0, "its cube class is not compiled")
    Do $$$AssertEquals($ClassMethod(declaration, "Reads").%Size(), 0, "it reads nothing")
    Set data = ##class(OcuDocket.Api.Humidity).Payload(declaration)
    For key = "live", "peak", "recorded" {
        Do $$$AssertEquals(data.%GetTypeOf(key), "null", key _ " is null")
    }
    Do $$$AssertEquals(data.stale, 0, "stale is false")
    Set tile = ..Tile("OcuZzHumidity", .status)
    Do $$$AssertEquals($Extract(status, 1, 3), "200", "the KPIs call answers 200, not internal: " _ status)
    Do $$$AssertTrue($IsObject(tile), "the tile is listed")
    Do $$$AssertEquals(tile.figure.text, ##class(OcuDocket.Text.Renderer).Render("humidity.kpi.no-value"), "with the no-value figure")
    Do $$$AssertEquals(tile.figure.value, "", "and no value")
}

/// The KPI declarations are applied without the head objects' declarations (Test.Product.KpiFixture.Declared, which the tier 2
/// scripts of the KPIs run on a step 0 install switched to step 1), so the humidity cube class may not be compiled yet: the
/// humidity KPI must then apply with no definition, not stop every KPI declaration after it.
Method TestAKpiWhoseCubeClassIsNotCompiledAppliesWithNoDefinition()
{
    If '..Guard() Quit
    Set declaration = ..#Absent
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", declaration, $ClassMethod(fixture, "Source", $ClassName(), "AbsentSource", declaration, "", "1")), "the test declaration compiles")
    Do $$$AssertEquals($ClassMethod(declaration, "Applied"), 0, "its cube class is not compiled")
    Set sc = $ClassMethod(declaration, "Apply")
    Do $$$AssertStatusOK(sc, "it applies before its cube class is compiled: " _ $Select($$$ISERR(sc): $SYSTEM.Status.GetOneStatusText(sc), 1: "ok"))
    Set held = ##class(OcuDocket.Product.Kpis).Get("OcuZzHumidity")
    Do $$$AssertEquals(##class(OcuDocket.Api.CodedError).CodeOf(held), "not-found", "and the product holds no definition of it")
    Do ##class(OcuDocket.Product.Kpis).Remove("OcuZzHumidity")
    Set sc = $ClassMethod("OcuDocket.Ops.HumidityKpi", "Apply")
    Do $$$AssertStatusOK(sc, "the real humidity KPI, whose cube class is compiled, applies: " _ $Select($$$ISERR(sc): $SYSTEM.Status.GetOneStatusText(sc), 1: "ok"))
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Kpis).Get("OcuHumidity"), "and the product holds its definition")
}

Method TestAKpiReadThatFailsAnswersInternal()
{
    If '..Guard() Quit
    Set declaration = ..#Missing
    Set fixture = "OcuDocket.Test.Core.ClassFixture"
    Do $$$AssertStatusOK($ClassMethod(fixture, "Create", declaration, $ClassMethod(fixture, "Source", $ClassName(), "MissingSource", declaration, "", "1")), "the test declaration compiles")
    Do $$$AssertEquals($ClassMethod(declaration, "Applied"), 1, "its cube class is compiled, so it reads")
    Set code = ""
    Try {
        Do ##class(OcuDocket.Api.Humidity).Payload(declaration)
    } Catch exception {
        Set code = ##class(OcuDocket.Api.CodedError).CodeOf(exception.AsStatus())
    }
    Do $$$AssertEquals(code, "internal", "a KPI read that fails answers internal and never null readings")
}

Method TestTheHumidityTileIsPlaceSevenOfTheGrid()
{
    Do $$$AssertEquals($Parameter("OcuDocket.Ops.HumidityKpi", "GridPlace"), 7, "the humidity tile is the seventh and last tile of the step 1 grid")
}

Method TestAKpiThatTheProductAnswersWithNoValueGivesNoValueAndNoFailure()
{
    Set declaration = "OcuDocket.Ops.HumidityKpi"
    Set values = {"OcuHumidity|Figure": {"noValue": true}}
    Do $$$AssertEquals($ClassMethod(declaration, "Values", values).%ToJSON(), "{}", "no member has a value")
    Set kpi = $ClassMethod(declaration, "Answer", values, "")
    Do $$$AssertEquals(kpi.figure.text, ##class(OcuDocket.Text.Renderer).Render("humidity.kpi.no-value"), "the figure is the no-value text")
    Do $$$AssertEquals(kpi.figure.value, "", "with no value")
    Set values = {"OcuHumidity|Figure": []}
    Do $$$AssertEquals($ClassMethod(declaration, "Answer", values, "").figure.value, "", "an empty list gives the same")
    Set values = {"OcuHumidity|Figure": [{"label": "", "value": "0"}]}
    Do $$$AssertEquals($ClassMethod(declaration, "Values", values).%ToJSON(), "{}", "so does the one entry with no label and the value 0 that the product answers for a cube with no fact")
    Do $$$AssertEquals($ClassMethod(declaration, "Answer", values, "").figure.text, ##class(OcuDocket.Text.Renderer).Render("humidity.kpi.no-value"), "and its figure is the no-value text")
    Do $$$AssertEquals($ClassMethod(declaration, "Answer", "", "").figure.value, "", "so does nothing read")
    Set values = {"OcuHumidity|Figure": [{"label": "recorded-now", "value": "63.4"}, {"label": "live-now", "value": "87"}]}
    Do $$$AssertEquals($ClassMethod(declaration, "Answer", values, "").figure.text, "87%", "the live member wins over the recorded one")
    Set values = {"OcuHumidity|Figure": [{"label": "recorded-now", "value": "63.4"}]}
    Do $$$AssertEquals($ClassMethod(declaration, "Answer", values, "").figure.text, "63%", "the recorded member shows without a live one")
}

}
