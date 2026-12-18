/// Pins the figure rule of the humidity KPI (OcuDocket.Product.HumidityFigures) and the cube generated for it, on an installed
/// instance of a stack: FigureOf names the member of each stored row (the newest current reading of a source is now, the hours of
/// its newest forecast fetch from the data hour on are ahead, every other row is other; a tie goes to the newest hour; the two
/// sources are apart), Reading finds the row of a member's value (the earliest hour for a peak), the install's declaration makes
/// the cube class once and a repeat compiles nothing and still lets the service account select the listing, the head cube's text
/// is unchanged, a feed command's recompute builds the cube with one fact for each row (the seeded sample's 80 rows
/// included), a held build reads the newest rows once (Hold, Release) and leaves nothing held, each fact's Figure member is
/// FigureOf of its row, a lookup that fails holds nothing and answers its error, a build whose hold fails builds nothing, and a
/// build that fails releases what it held (through the seam classes OcuDocket.Test.Product.SeamNoTableFigures, SeamHoldFailsCubes,
/// SeamBuildFailsCubes and SeamUnbuildableFigures). STACK ONLY, NEVER A DEVELOPMENT SLOT:
/// it switches step 1 on and runs the declarations (ReadingsFixture.StepOne, put back when the class ends) and writes and deletes
/// readings, feed events and humid period records. It runs only where an install has ended, and it needs a table that holds no row
/// of the weather source and no row of the recorded sample but the seed's own (the 80 records of step 1), so that the rows it
/// writes are the newest of the weather source and the newer of the sample's current rows. Each test removes what it wrote. No
/// test asks the real weather service, and none stores a forecast row of the recorded sample.
Class OcuDocket.Test.Product.HumidityFiguresTest Extends %UnitTest.TestCase
{

/// The uids of the rows the tests store start with this.
Parameter Prefix = "zz74-fig-";

/// Whether the class could prepare an instance whose install has ended.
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
    If ..Seeded() '= 1 Quit $$$OK
    Set ..ReadingMark = $ClassMethod(fixture, "Mark", "OcuHumidityReading")
    Set ..EventMark = $ClassMethod(fixture, "Mark", "OcuFeedEvent")
    Set ..PeriodMark = $ClassMethod(fixture, "Mark", "OcuHumidPeriod")
    Set ..Ready = 1
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    If ..Ready {
        Do ..Clean()
        Do ..Rebuild()
        Do ..Clean()
    }
    Do ##class(OcuDocket.Product.HumidityFigures).Release()
    Do ##class(OcuDocket.Test.Product.ReadingsFixture).Restore()
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Do ##class(OcuDocket.Product.HumidityFigures).Release()
    If ..Ready Do ..Clean()
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Do ##class(OcuDocket.Product.HumidityFigures).Release()
    If ..Ready Do ..Clean()
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare.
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

/// A recompute that writes nothing but its own event: a feed command of a failed attempt, sent through the gate. It builds the own
/// cubes, the humidity cube among them.
Method Rebuild()
{
    Set command = ##class(OcuDocket.Flow.Feed).%New()
    Set command.AttemptedAt = ##class(OcuDocket.Core.Clock).Now()
    Set command.Outcome = "no-answer"
    Set sc = ##class(OcuDocket.Flow.Gate).Send(command, .outcome, 120)
    Do $$$AssertStatusOK(sc, "the gate answers the feed command")
    Do $$$AssertEquals($Select($IsObject($Get(outcome)): outcome.Outcome, 1: "none"), "applied", "the change item applies it")
}

/// Stores a reading of the test.
Method Put(number As %Integer, source As %String, hour As %String, humidity As %Numeric, type As %String, dataTime As %String)
{
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).MakeReading(..#Prefix _ number, source, hour, humidity, type, dataTime), "reading " _ number _ " is stored")
}

/// The member of a row, as the cube's source expression names it.
ClassMethod Member(source As %String, type As %String, hour As %String, dataTime As %String) As %String
{
    Quit ##class(OcuDocket.Product.HumidityFigures).FigureOf(source, type, hour, dataTime)
}

/// 1 when no row of the weather source is stored and every row of the recorded sample is a seed record (its uid starts with
/// recorded-sample- and their number is the seed's), else 0.
ClassMethod Seeded() As %Boolean
{
    Set live = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading WHERE source = 'weather-source'")
    Do live.%Next()
    Set own = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading WHERE source = 'recorded-sample' AND uid LIKE 'recorded-sample-%'")
    Do own.%Next()
    Set all = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading WHERE source = 'recorded-sample'")
    Do all.%Next()
    Set records = ##class(OcuDocket.Ops.WeatherSampleSeed).Records()
    If '$IsObject(records) Quit 0
    Quit (+live.n = 0) && (+own.n = +all.n) && (+all.n = records.%Size())
}

/// The number of rows the humidity table holds.
ClassMethod Rows() As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading")
    Do result.%Next()
    Quit +result.n
}

/// The number of rows of a table of the cube's class.
ClassMethod Count(table As %String) As %Integer
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM " _ table)
    Do result.%Next()
    Quit +result.n
}

Method TestTheNewestCurrentRowOfASourceIsNowAndTheOthersAreOther()
{
    If '..Guard() Quit
    Set live = "weather-source", recorded = "recorded-sample"
    Do ..Put(1, live, "2026-12-11T05:00:00Z", 70, "current", "2026-12-11T05:10:00Z")
    Do ..Put(2, live, "2026-12-11T07:00:00Z", 80, "current", "2026-12-11T07:10:00Z")
    Do ..Put(3, recorded, "2026-12-11T09:00:00Z", 60, "current", "2026-12-11T09:10:00Z")
    Do $$$AssertEquals(..Member(live, "current", "2026-12-11T07:00:00Z", "2026-12-11T07:10:00Z"), "live-now", "the live current row of the newest data time is live-now")
    Do $$$AssertEquals(..Member(live, "current", "2026-12-11T05:00:00Z", "2026-12-11T05:10:00Z"), "other", "an older current row is other")
    Do $$$AssertEquals(..Member(recorded, "current", "2026-12-11T09:00:00Z", "2026-12-11T09:10:00Z"), "recorded-now", "the recorded sample's current row is recorded-now whatever the live source holds")
    Do $$$AssertEquals(..Member("zz74-other", "current", "2026-12-11T09:00:00Z", "2026-12-11T09:10:00Z"), "other", "a row of another source is other")
    Do $$$AssertEquals(..Member(live, "forecast", "2026-12-11T07:00:00Z", "2026-12-11T07:10:00Z"), "other", "a source that holds only current rows holds no ahead")
    Do $$$AssertEquals(..Member(live, "other-type", "2026-12-11T07:00:00Z", "2026-12-11T07:10:00Z"), "other", "a row of another type is other")
}

Method TestATieOfTheNewestDataTimeGoesToTheNewestHour()
{
    If '..Guard() Quit
    Set live = "weather-source"
    Do ..Put(1, live, "2026-12-11T07:00:00Z", 70, "current", "2026-12-11T07:10:00Z")
    Do ..Put(2, live, "2026-12-11T08:00:00Z", 75, "current", "2026-12-11T07:10:00Z")
    Do $$$AssertEquals(..Member(live, "current", "2026-12-11T08:00:00Z", "2026-12-11T07:10:00Z"), "live-now", "the newest hour of the tie is live-now")
    Do $$$AssertEquals(..Member(live, "current", "2026-12-11T07:00:00Z", "2026-12-11T07:10:00Z"), "other", "the other row of the tie is other")
}

Method TestAheadIsTheNewestFetchsHoursFromTheDataHourOn()
{
    If '..Guard() Quit
    Set live = "weather-source"
    Do ..Put(1, live, "2026-12-11T06:00:00Z", 50, "forecast", "2026-12-11T06:30:00Z")
    Do ..Put(2, live, "2026-12-11T07:00:00Z", 51, "forecast", "2026-12-11T06:30:00Z")
    Do ..Put(3, live, "2026-12-11T08:00:00Z", 52, "forecast", "2026-12-11T06:30:00Z")
    Do ..Put(4, live, "2026-12-11T07:00:00Z", 60, "forecast", "2026-12-11T07:30:00Z")
    Do ..Put(5, live, "2026-12-11T08:00:00Z", 61, "forecast", "2026-12-11T07:30:00Z")
    Do ..Put(6, live, "2026-12-11T09:00:00Z", 62, "forecast", "2026-12-11T07:30:00Z")
    Set later = "2026-12-11T07:30:00Z", earlier = "2026-12-11T06:30:00Z"
    Do $$$AssertEquals(..Member(live, "forecast", "2026-12-11T07:00:00Z", later), "live-ahead", "the data hour of the newest fetch is ahead (the hour cut)")
    Do $$$AssertEquals(..Member(live, "forecast", "2026-12-11T09:00:00Z", later), "live-ahead", "a later hour of the newest fetch is ahead")
    Do $$$AssertEquals(..Member(live, "forecast", "2026-12-11T07:00:00Z", earlier), "other", "an hour of an earlier fetch is other")
    Do ..Put(7, live, "2026-12-11T06:00:00Z", 40, "forecast", later)
    Do $$$AssertEquals(..Member(live, "forecast", "2026-12-11T06:00:00Z", later), "other", "an hour of the newest fetch before the data hour is other")
    Do $$$AssertEquals(..Member("recorded-sample", "forecast", "2026-12-11T07:00:00Z", later), "other", "a fetch that is not the source's newest holds no ahead (the seeded sample's newest fetch is its own)")
}

Method TestAForecastOnlyFetchLeavesTheCurrentReadingAlone()
{
    If '..Guard() Quit
    Set live = "weather-source"
    Do ..Put(1, live, "2026-12-11T05:00:00Z", 70, "current", "2026-12-11T05:10:00Z")
    Do ..Put(2, live, "2026-12-11T08:00:00Z", 90, "forecast", "2026-12-11T08:10:00Z")
    Do $$$AssertEquals(..Member(live, "current", "2026-12-11T05:00:00Z", "2026-12-11T05:10:00Z"), "live-now", "the current row of the older fetch stays live-now")
    Do $$$AssertEquals(..Member(live, "forecast", "2026-12-11T08:00:00Z", "2026-12-11T08:10:00Z"), "live-ahead", "and the later forecast fetch is ahead")
}

Method TestReadingFindsTheRowOfAMembersValue()
{
    If '..Guard() Quit
    Set live = "weather-source", figures = "OcuDocket.Product.HumidityFigures"
    Do ..Put(1, live, "2026-12-11T05:00:00Z", 70, "current", "2026-12-11T05:10:00Z")
    Do ..Put(2, live, "2026-12-11T05:00:00Z", 88.5, "forecast", "2026-12-11T05:10:00Z")
    Do ..Put(3, live, "2026-12-11T06:00:00Z", 91.25, "forecast", "2026-12-11T05:10:00Z")
    Do ..Put(4, live, "2026-12-11T07:00:00Z", 91.25, "forecast", "2026-12-11T05:10:00Z")
    Do ..Put(5, live, "2026-12-11T04:00:00Z", 99, "forecast", "2026-12-11T05:10:00Z")
    Do $$$AssertTrue($ClassMethod(figures, "Reading", "live-now", "70", .now), "the now member's row is found")
    Do $$$AssertEquals(now.at _ "|" _ now.dataTime _ "|" _ now.source, "2026-12-11T05:00:00Z|2026-12-11T05:10:00Z|weather-source", "its hour, data time and source")
    Do $$$AssertTrue($ClassMethod(figures, "Reading", "live-ahead", "91.25", .peak), "the peak member's row is found")
    Do $$$AssertEquals(peak.at, "2026-12-11T06:00:00Z", "the earliest hour that holds the value")
    Do $$$AssertNotTrue($ClassMethod(figures, "Reading", "live-ahead", "99", .none), "a value only an hour before the data hour holds has no row")
    Do $$$AssertEquals(none, "", "and no reading")
    Do $$$AssertNotTrue($ClassMethod(figures, "Reading", "recorded-now", "70", .none), "a member of the other source has no row")
    Do $$$AssertNotTrue($ClassMethod(figures, "Reading", "other", "70", .none), "other has no row")
    Do $$$AssertNotTrue($ClassMethod(figures, "Reading", "live-now", "seventy", .none), "a value that is not a number has no row")
}

/// A value below one, written with no digit before the point, is a number: the reading of 0.5 is found by ".5". A point alone is
/// not, even when a reading of 0 (the value a point would stand for) is stored.
Method TestReadingFindsTheRowOfAValueBelowOneWrittenWithNoLeadingDigit()
{
    If '..Guard() Quit
    Set live = "weather-source", figures = "OcuDocket.Product.HumidityFigures"
    Do ..Put(1, live, "2026-12-11T05:00:00Z", 0.5, "current", "2026-12-11T05:10:00Z")
    Do $$$AssertTrue($ClassMethod(figures, "Reading", "live-now", ".5", .now), "the row of the current reading 0.5 is found by .5")
    Do $$$AssertEquals(now.at _ "|" _ now.dataTime _ "|" _ now.source, "2026-12-11T05:00:00Z|2026-12-11T05:10:00Z|weather-source", "its hour, data time and source")
    Do $$$AssertTrue($ClassMethod(figures, "Reading", "live-now", "0.5", .now), "and by 0.5")
    Do ..Put(2, live, "2026-12-11T06:00:00Z", 0, "current", "2026-12-11T06:10:00Z")
    Do $$$AssertTrue($ClassMethod(figures, "Reading", "live-now", "0", .zero), "the current reading of a later fetch, humidity 0, is found by 0")
    Do $$$AssertNotTrue($ClassMethod(figures, "Reading", "live-now", ".", .none), "a point alone is not a number, though a row of 0 is there")
}

Method TestTheDeclarationMakesTheCubeClassOnceAndListsTheListing()
{
    If '..Guard() Quit
    Set declaration = "OcuDocket.Ops.OcuHumidityReadingCube"
    Set class = $Parameter(declaration, "CubeClass")
    Do $$$AssertStatusOK($ClassMethod(declaration, "Apply"), "the declaration applies")
    Do $$$AssertTrue(##class(%Dictionary.CompiledClass).%ExistsId(class), "the cube class " _ class _ " is compiled")
    Do $$$AssertEquals($ClassMethod(class, "%GetCubeName"), "OcuDocketHumidity", "its cube is OcuDocketHumidity")
    Do $$$AssertTrue($Piece(class, ".", 1, 2) = "OcuDocket.BI", "it is a class of OcuDocket.BI")
    Set stamp = ##class(%RoutineMgr).TS(class _ ".cls")
    Do $$$AssertStatusOK($ClassMethod(declaration, "Apply"), "a repeat passes")
    Do $$$AssertEquals(##class(%RoutineMgr).TS(class _ ".cls"), stamp, "and compiles nothing again")
    Do ##class(OcuDocket.Product.Client).Credentials(.user, .password)
    Do $$$AssertTrue($SYSTEM.SQL.Security.CheckPrivilege(user, 1, $Translate(class, ".", "_") _ ".Listing", "s"), "the service account may select the listing table")
}

Method TestTheHeadCubeTextIsUnchangedForTheHumidPeriodCube()
{
    If '..Guard() Quit
    Set cubes = "OcuDocket.Product.Cubes"
    Set declaration = "OcuDocket.Ops.OcuHumidPeriodCube"
    Set class = $Parameter(declaration, "CubeClass")
    Set object = $Parameter($Parameter(declaration, "HeadObject"), "ObjectName")
    Set text = $ClassMethod(cubes, "HeadCubeText", class, object)
    Do $$$AssertEquals(text, $ClassMethod(cubes, "HeadCubeText", class, object, "HeadCubeSource"), "the head cube is the default template")
    Do $$$AssertTrue(text [ "name=""Counted""", "the head cube holds its Counted dimension")
    Do $$$AssertNotTrue(text [ "HumidityFigures", "and nothing of the humidity cube")
    Do $$$AssertTrue($ClassMethod(cubes, "HeadCubeText", $Parameter("OcuDocket.Ops.OcuHumidityReadingCube", "CubeClass"), "OcuHumidityReading", "HumidityCubeSource") [ "HumidityFigures", "the humidity template holds the figure rule")
    Do $$$AssertStatusOK($ClassMethod(declaration, "Apply"), "the humid period declaration applies")
    Set stamp = ##class(%RoutineMgr).TS(class _ ".cls")
    Do $$$AssertStatusOK($ClassMethod(cubes, "MakeHeadCube", class, object), "MakeHeadCube passes over the generated class")
    Do $$$AssertEquals(##class(%RoutineMgr).TS(class _ ".cls"), stamp, "and compiles nothing")
    Do $$$AssertStatusNotOK($ClassMethod(cubes, "MakeCube", "OcuDocket.Test.ZzNotBi", "HeadCubeSource", object), "a class outside OcuDocket.BI is refused")
}

Method TestAFeedRecomputeBuildsTheCubeWithOneFactForEachRow()
{
    If '..Guard() Quit
    Set live = "weather-source", weather = "OcuDocket.Test.Flow.WeatherTest"
    Do $$$AssertStatusOK($ClassMethod("OcuDocket.Ops.OcuHumidityReadingCube", "Apply"), "the declaration applies")
    Set class = $Parameter("OcuDocket.Ops.OcuHumidityReadingCube", "CubeClass")
    Set schema = $Translate(class, ".", "_")
    // The weather source's rows are an hour old at the clock, so that the feed command's prune (older than 14 days) keeps them.
    Set hour = $ClassMethod(weather, "Shift", $Extract(##class(OcuDocket.Core.Clock).Now(), 1, 13) _ ":00:00Z", -3600)
    Set fetched = $ClassMethod(weather, "Shift", hour, 600)
    Do ..Put(1, live, hour, 70, "current", fetched)
    Do ..Put(2, live, hour, 80, "forecast", fetched)
    Do ..Put(3, live, $ClassMethod(weather, "Shift", hour, 3600), 90, "forecast", fetched)
    Do ..Put(4, "recorded-sample", "2026-12-11T05:00:00Z", 60, "current", "2026-12-11T01:00:00Z")
    Do ..Rebuild()
    Do $$$AssertEquals(..Count(schema _ ".Fact"), ..Rows(), "the cube holds one fact for each row the table holds, the seeded sample's included")
    Do $$$AssertEquals(..Rows(), 4 + ##class(OcuDocket.Ops.WeatherSampleSeed).Records().%Size(), "and the table holds the 4 rows of the test and the seeded sample's")
}

/// The member of each fact of the humidity cube, as an object of the source row's ID to the member's name: the fact table's Figure
/// column (the one that is not the source's) joined to its star table.
ClassMethod Members(schema As %String) As %DynamicObject
{
    Set found = {}
    Set columns = ##class(%SQL.Statement).%ExecDirect(, "SELECT COLUMN_NAME FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = ? AND TABLE_NAME = 'Fact' AND COLUMN_NAME LIKE 'Dx%' AND COLUMN_NAME <> 'Dxsource'", schema)
    If 'columns.%Next() Quit found
    Set column = columns.%GetData(1)
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT f.""%sourceId"" AS sid, s." _ column _ " AS member FROM " _ schema _ ".Fact f JOIN " _ schema _ ".Star" _ $Extract(column, 3, *) _ " s ON f." _ column _ " = s.ID")
    While result.%Next() {
        Do found.%Set(result.%Get("sid"), result.%Get("member"))
    }
    Quit found
}

/// A held build looks the newest rows up once: a row stored after Hold is not the newest while the hold lasts, and is once
/// Release has run.
Method TestAHeldBuildReadsTheNewestRowsOnce()
{
    If '..Guard() Quit
    Set live = "weather-source", figures = "OcuDocket.Product.HumidityFigures"
    Do ..Put(1, live, "2026-12-11T07:00:00Z", 70, "current", "2026-12-11T07:10:00Z")
    Try {
        Do $$$AssertStatusOK($ClassMethod(figures, "Hold"), "the newest rows are held")
        Do ..Put(2, live, "2026-12-11T08:00:00Z", 80, "current", "2026-12-11T08:10:00Z")
        Do $$$AssertEquals(..Member(live, "current", "2026-12-11T07:00:00Z", "2026-12-11T07:10:00Z"), "live-now", "the held row is still the source's reading of now")
        Do $$$AssertEquals(..Member(live, "current", "2026-12-11T08:00:00Z", "2026-12-11T08:10:00Z"), "other", "the row stored after the hold is not looked up again")
    } Catch exception {
        Do $$$AssertEquals(exception.DisplayString(), "", "no exception while the newest rows are held")
    }
    Do $ClassMethod(figures, "Release")
    Do $$$AssertEquals($Data(^||OcuDocket.HumidityNewest), 0, "Release holds nothing")
    Do $$$AssertEquals(..Member(live, "current", "2026-12-11T08:00:00Z", "2026-12-11T08:10:00Z"), "live-now", "after Release the newer row is the reading of now")
    Do $$$AssertEquals(..Member(live, "current", "2026-12-11T07:00:00Z", "2026-12-11T07:10:00Z"), "other", "and the older row is other")
}

/// The one build method holds the newest rows for the humidity cube and lets go of them on every path, and each fact of the cube
/// carries the member FigureOf gives its row.
Method TestTheHumidityBuildReleasesWhatItHeld()
{
    If '..Guard() Quit
    Set live = "weather-source", figures = "OcuDocket.Product.HumidityFigures"
    Do $$$AssertStatusOK($ClassMethod("OcuDocket.Ops.OcuHumidityReadingCube", "Apply"), "the declaration applies")
    Set schema = $Translate($Parameter("OcuDocket.Ops.OcuHumidityReadingCube", "CubeClass"), ".", "_")
    Do ..Put(1, live, "2026-12-11T05:00:00Z", 70, "current", "2026-12-11T05:10:00Z")
    Do ..Put(2, live, "2026-12-11T07:00:00Z", 75, "current", "2026-12-11T07:10:00Z")
    Do ..Put(3, live, "2026-12-11T07:00:00Z", 80, "forecast", "2026-12-11T07:10:00Z")
    Do ..Put(4, live, "2026-12-11T09:00:00Z", 90, "forecast", "2026-12-11T07:10:00Z")
    Do ..Put(5, live, "2026-12-11T05:00:00Z", 60, "forecast", "2026-12-11T05:10:00Z")
    Do ..Put(6, "recorded-sample", "2026-12-11T05:00:00Z", 60, "current", "2026-12-11T01:00:00Z")
    // A stale answer left held is replaced by the build's own lookup: a build that held nothing would read this one.
    Set ^||OcuDocket.HumidityNewest(live, "current") = $ListBuild(1, "1999-01-01T00:00:00Z", "1999-01-01T00:00:00Z")
    Set ^||OcuDocket.HumidityNewest(live, "forecast") = $ListBuild(1, "1999-01-01T00:00:00Z", "")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Cubes).Build($Parameter(figures, "Cube")), "the build of the humidity cube answers OK")
    Do $$$AssertEquals($Data(^||OcuDocket.HumidityNewest), 0, "nothing stays held after the build")
    Set members = ..Members(schema)
    Do $$$AssertEquals(members.%Size(), ..Rows(), "the cube holds one fact for each row")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT %ID AS id, source, readingType, readingHour, dataTime FROM SC_Data.OcuHumidityReading")
    Set wrong = 0, seen = 0
    While result.%Next() {
        Set seen = seen + 1
        Set expected = ..Member(result.%Get("source"), result.%Get("readingType"), result.%Get("readingHour"), result.%Get("dataTime"))
        If members.%Get(result.%Get("id")) '= expected Set wrong = wrong + 1
    }
    Do $$$AssertEquals(wrong, 0, "each fact's Figure member is FigureOf of its row, " _ seen _ " rows compared")
}

/// A lookup that fails holds nothing and answers an error that names it, and no earlier answer stays held.
Method TestAFailedLookupHoldsNothingAndAnswersTheError()
{
    If '..Guard() Quit
    Set seam = "OcuDocket.Test.Product.SeamNoTableFigures"
    Set ^||OcuDocket.HumidityNewest("weather-source", "current") = $ListBuild(1, "1999-01-01T00:00:00Z", "1999-01-01T00:00:00Z")
    Set sc = $ClassMethod(seam, "Hold")
    Do $$$AssertStatusNotOK(sc, "Hold answers the error of the lookup")
    Do $$$AssertTrue($System.Status.GetErrorText(sc) [ "cannot be looked up", "the error names the lookup")
    Do $$$AssertEquals($Data(^||OcuDocket.HumidityNewest), 0, "nothing is held, and the earlier answer is gone")
}

/// A build whose hold fails answers the hold's error and builds nothing: the cube keeps the facts it had.
Method TestABuildWhoseLookupFailsAnswersTheErrorAndBuildsNothing()
{
    If '..Guard() Quit
    Set live = "weather-source", cube = ##class(OcuDocket.Product.HumidityFigures).#Cube
    Do $$$AssertStatusOK($ClassMethod("OcuDocket.Ops.OcuHumidityReadingCube", "Apply"), "the declaration applies")
    Set schema = $Translate($Parameter("OcuDocket.Ops.OcuHumidityReadingCube", "CubeClass"), ".", "_")
    Do ..Put(1, live, "2026-12-11T05:00:00Z", 70, "current", "2026-12-11T05:10:00Z")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Cubes).Build(cube), "the build of the cube answers OK")
    Set facts = ..Count(schema _ ".Fact")
    Do ..Put(2, live, "2026-12-11T06:00:00Z", 80, "current", "2026-12-11T06:10:00Z")
    Set sc = ##class(OcuDocket.Test.Product.SeamHoldFailsCubes).Build(cube)
    Do $$$AssertStatusNotOK(sc, "the build answers the error of the lookup")
    Do $$$AssertTrue($System.Status.GetErrorText(sc) [ "cannot be looked up", "and the error names the lookup")
    Do $$$AssertEquals(..Count(schema _ ".Fact"), facts, "and the cube was not built: it holds the facts it had")
    Do $$$AssertEquals($Data(^||OcuDocket.HumidityNewest), 0, "and nothing is held")
    Do $$$AssertStatusOK(##class(OcuDocket.Product.Cubes).Build(cube), "the build of the product builds it")
    Do $$$AssertEquals(..Count(schema _ ".Fact"), facts + 1, "and the cube catches up")
}

/// A build that fails after the hold lets go of what it held.
Method TestABuildThatFailsStillReleasesWhatItHeld()
{
    If '..Guard() Quit
    Kill ^||OcuDocket.Test.Released
    Set sc = ##class(OcuDocket.Test.Product.SeamBuildFailsCubes).Build($Parameter("OcuDocket.Test.Product.SeamUnbuildableFigures", "Cube"))
    Do $$$AssertStatusNotOK(sc, "the build answers the error of the cube")
    Do $$$AssertEquals($Get(^||OcuDocket.Test.Released), 1, "Release ran once")
    Do $$$AssertEquals($Data(^||OcuDocket.HumidityNewest), 0, "and nothing stays held")
    Kill ^||OcuDocket.Test.Released
}

}
