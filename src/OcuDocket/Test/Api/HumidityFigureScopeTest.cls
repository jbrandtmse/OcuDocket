/// Pins that one stored humidity reads one number everywhere it shows (U-128, AD-15): a stored 95.6, in a live reading, a forecast
/// hour and a listed storm warning, reads 95% with the value 95.6 in GET /v1/humidity (the live and peak readings, and the
/// warning's title and highest fact), in the humidity tile of GET /v1/kpis, in the live reading of GET /v1/humidity/task-check and
/// in the highest row of task check 3 (OcuDocket.Api.Humidity.CheckRows, on the warning as served, with its figure of the README's
/// answer), and no answer holds 96%. The test stores the readings of one fetch of the weather source an hour ago (current 95.6,
/// forecast 80, 95.6 and 70, so no humid period is raised), sends one feed command through the gate, which builds the cubes, and
/// only then writes one open record of the kind storm-warning of weather-source (highest 95.6) and lists it; no recompute runs
/// after that write, so nothing withdraws it. STACK ONLY, NEVER A DEVELOPMENT SLOT: IssueKpiFixture.Load pauses the reconciler
/// (so no reconcile fails the listed record, which has no issue), saves the install's record, switches step 1 on, compiles the
/// fixture's test warning kind (its catalog and declaration, which this class does not use) and runs the declarations; the class
/// turns the weather feed off, writes and deletes readings, feed events and humid period records by the marks it took, and puts
/// the weather setting back and unloads the fixture at the end, which puts the install's record back. It runs only where an
/// install has ended and stops at once on any other instance, before any change.
Class OcuDocket.Test.Api.HumidityFigureScopeTest Extends %UnitTest.TestCase
{

/// The uid of the readings the test stores start with this.
Parameter Prefix = "zz152-scope-";

/// The uid of the test's storm warning.
Parameter Uid = "storm-warning__zz152-scope";

/// The head object of the storm warning.
Parameter Object = "OcuHumidPeriod";

/// Whether the class could prepare the instance.
Property Ready As %Boolean [ InitialExpression = 0 ];

Property ReadingMark As %Integer;

Property EventMark As %Integer;

Property PeriodMark As %Integer;

Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Test.Product.IssueKpiFixture).Load()
    If $$$ISERR(sc) {
        Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Unload()
        Quit sc
    }
    Do ##class(OcuDocket.Test.Product.ReadingsFixture).SetWeather("", 10)
    Set fixture = "OcuDocket.Test.Product.ReadingsFixture"
    Set ..ReadingMark = $ClassMethod(fixture, "Mark", "OcuHumidityReading")
    Set ..EventMark = $ClassMethod(fixture, "Mark", "OcuFeedEvent")
    Set ..PeriodMark = $ClassMethod(fixture, "Mark", ..#Object)
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Kill ^OcuDocket.Clock("testOffset")
    If ..Ready {
        Do ..Clean()
        Do ..Rebuild()
        Do ..Clean()
    }
    Do ##class(OcuDocket.Test.Product.ReadingsFixture).PutWeatherBack()
    Do ##class(OcuDocket.Test.Product.IssueKpiFixture).Unload()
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
    If ..Ready Do ..Clean()
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// Removes the test's record by its uid, then the rows, the feed events and the humid period records written since the class began,
/// after the feed commands settled.
Method Clean()
{
    Set fixture = "OcuDocket.Test.Product.ReadingsFixture"
    Do ##class(OcuDocket.Test.Flow.RecomputeTest).Settle(0, "OcuDocket.Flow.Feed")
    Do ##class(OcuDocket.Product.DataApi).Delete(##class(OcuDocket.Product.DataApi).PathOf(..#Object), ..#Uid)
    Do $ClassMethod(fixture, "DeleteSince", "OcuFeedEvent", ..EventMark)
    Do $ClassMethod(fixture, "DeleteSince", "OcuHumidityReading", ..ReadingMark)
    Do $ClassMethod(fixture, "DeleteSince", ..#Object, ..PeriodMark)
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

/// Stores the reading of the test: number, hour and type as given, the source the weather source, the data time the fetch's.
Method Put(number As %Integer, hour As %String, humidity As %Numeric, type As %String, dataTime As %String)
{
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).MakeReading(..#Prefix _ number, "weather-source", hour, humidity, type, dataTime), "reading " _ number _ " is stored")
}

/// The body of a call through the router, which must answer 200.
Method Get(url As %String) As %String
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch(url, "GET", .status, .contentType)
    Do $$$AssertEquals($Extract(status, 1, 3), "200", url _ " answers 200: " _ status)
    Quit body
}

/// The figure is {text, value} with the text and the value given.
Method AssertFigure(figure As %DynamicObject, text As %String, value As %String, what As %String)
{
    If '$$$AssertTrue($IsObject(figure), what _ ": a figure is served") Quit
    Do $$$AssertEquals(figure.text, text, what _ " reads " _ text)
    Do $$$AssertEquals(figure.value, value, what _ " keeps the stored value " _ value)
}

/// One stored 95.6 reads 95% with the value 95.6 in every place it shows, and no answer holds 96%.
Method TestOneStoredHumidityReadsTheSameEverywhere()
{
    If '..Guard() Quit
    Set area = "OcuDocket.Test.Api.HumidityTest"
    Set dataTime = $ClassMethod(area, "Shift", ##class(OcuDocket.Core.Clock).Now(), -3600)
    Set from = $ClassMethod(area, "HourAt", dataTime, 0)
    Do ..Put(1, from, 95.6, "current", dataTime)
    Set forecast = $ListBuild(80, 95.6, 70)
    For i = 1:1:$ListLength(forecast) {
        Do ..Put(1 + i, $ClassMethod(area, "HourAt", dataTime, i - 1), $List(forecast, i), "forecast", dataTime)
    }
    Do ..Rebuild()
    Set uid = ..#Uid
    $$$ThrowOnError(##class(OcuDocket.Test.Product.IssueKpiFixture).Record(uid, "storm-warning", "open", "weather-source", "95.6"))
    $$$ThrowOnError(##class(OcuDocket.Flow.CandidateWriter).RecordListed(..#Object, uid, ##class(OcuDocket.Core.Clock).Now()))

    Set humidity = ..Get("/v1/humidity")
    Set data = {}.%FromJSON(humidity).data
    Do ..AssertFigure(data.live.humidity, "95%", "95.6", "live")
    Do ..AssertFigure(data.peak.humidity, "95%", "95.6", "peak")
    Set served = ""
    Set iterator = data.warnings.%GetIterator()
    While iterator.%GetNext(.index, .warning) {
        If (warning.source = "weather-source") && (warning.uid = uid) Set served = warning
    }
    If $$$AssertTrue($IsObject(served), "the test's storm warning is served by GET /v1/humidity") {
        Do $$$AssertEquals(served.title, "Storm warning: high humidity for 12 hours, up to 95%.", "the warning's title reads 95%")
        Do ..AssertFigure(served.facts.%Get(2).figure, "95%", "95.6", "the warning's highest fact")
    }

    Set tile = ""
    Set kpis = ..Get("/v1/kpis")
    Set iterator = {}.%FromJSON(kpis).data.%GetIterator()
    While iterator.%GetNext(.index, .kpi) {
        If kpi.id = "OcuHumidity" Set tile = kpi
    }
    If $$$AssertTrue($IsObject(tile), "the humidity tile is served") {
        Do ..AssertFigure(tile.figure, "95%", "95.6", "the tile's figure")
    }

    Set check = ..Get("/v1/humidity/task-check")
    Do ..AssertFigure({}.%FromJSON(check).data.live.humidity, "95%", "95.6", "task check 3's live reading")

    If $IsObject(served) {
        Set recorded = {}.%FromJSON(served.%ToJSON())
        Do recorded.%Set("source", "recorded-sample")
        Set rows = $ClassMethod("OcuDocket.Api.Humidity", "CheckRows", [(recorded)], {"humid-period.start": "2026-12-11T09:00:00Z", "humid-period.hours": 12, "humid-period.highest": "95.6"}, {})
        Set row = rows.%Get(2)
        Do ..AssertFigure(row.now, "95%", "95.6", "task check 3's highest row, now")
        Do ..AssertFigure(row.expected, "95%", "95.6", "the README's answer of the highest row")
        Set rowsText = rows.%ToJSON()
    } Else {
        Set rowsText = ""
    }

    Do $$$AssertTrue(humidity '[ "96%", "GET /v1/humidity holds no 96%")
    Do $$$AssertTrue(kpis '[ "96%", "GET /v1/kpis holds no 96%")
    Do $$$AssertTrue(check '[ "96%", "GET /v1/humidity/task-check holds no 96%")
    Do $$$AssertTrue(rowsText '[ "96%", "the rows of task check 3 hold no 96%")
}

}
