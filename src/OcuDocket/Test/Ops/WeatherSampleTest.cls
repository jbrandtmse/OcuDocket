/// Pins the recorded weather sample as the install loads it: with step 1 on, OcuDocket.Ops.WeatherSampleSeed holds the 80 rows of
/// the real file data/weather-sample-readings.json (source recorded-sample, every dataTime the recorded time) once, and the
/// recompute's Python call (ocudocket_io.recompute:run) over those rows returns the one storm warning that
/// expected/supplied/<as-of>/humidity.json states (owner humidity, read through ocudocket_io.expected:read; no value of it is
/// restated here), and none when the shortest humid period is one hour longer. STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches
/// step 1 on and runs the declarations, which seed the sample and (through IssueKpiFixture.ListRecorded) list its warning. It
/// runs only where an install has ended and stops at once on any other instance, before any change. Beyond that shared baseline
/// (which, on a stack whose warning is not listed yet, sends one recompute and the reconciles that list it), it stores and deletes
/// no row of the sample and no record, writes no candidate record and queues no reconcile: its tests make the bridge call only. The install's
/// record ^OcuDocket.Config is put back and the reconciler resumed when the class ends.
Class OcuDocket.Test.Ops.WeatherSampleTest Extends %UnitTest.TestCase
{

/// The seed declaration under test.
Parameter Seed = "OcuDocket.Ops.WeatherSampleSeed";

/// The source of the sample's rows.
Parameter Source = "recorded-sample";

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

/// On an instance whose install has ended: pauses the reconciler, saves the install's record, switches steps 0 and 1 on and runs the
/// declarations. On any other instance it touches nothing. A failure puts everything back before it answers.
Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).StepOne()
    If $$$ISERR(sc) Quit sc
    Set ..Ready = 1
    Quit $$$OK
}

/// Puts the install's record back and resumes the reconciler; the class stored nothing else. The manager reports an error status
/// against the class.
Method OnAfterAllTests() As %Status
{
    Set restored = ##class(OcuDocket.Test.Product.ReadingsFixture).Restore()
    Do $$$AssertStatusOK(restored, "the install's record is put back and the reconciler resumed")
    Quit restored
}

/// Stops a test that runs on an instance the class could not prepare, or whose stored state would make the results below another's:
/// the seeded sample (the seed's count of rows of its source is the number of the file's records), or settings other than the
/// defaults the expected period assumes (threshold 90, shortest period 12, look-ahead 48).
Method Guard() As %Boolean
{
    If '$$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it") Quit 0
    Set records = ##class(OcuDocket.Ops.WeatherSampleSeed).Records()
    If '$$$AssertTrue($IsObject(records), "the real seed file is read as a JSON array of records") Quit 0
    If '$$$AssertEquals(##class(OcuDocket.Ops.WeatherSampleSeed).Count(), records.%Size(), "the sample is seeded: the seed's rows are the file's records") Quit 0
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).LoadedContext(.context)
    If '$$$AssertStatusOK(sc, "the context loads") Quit 0
    Set settings = context.Plain().settings
    Set held = settings.%Get("humidity-threshold") _ " " _ settings.%Get("shortest-humid-period") _ " " _ settings.%Get("storm-look-ahead")
    Quit $$$AssertEquals(held, "90 12 48", "the stored settings are the defaults the expected period assumes")
}

/// The figures of expected/supplied/<as-of>/humidity.json for the install's dataset and as-of date (ReadingsFixture.Stated), as an
/// object of figure name to value, after checking that the file is read; an empty object when it is not.
Method Stated() As %DynamicObject
{
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).Stated(.figures), "the Humidity area's expected figures of the install's as-of date are read")
    Quit figures
}

/// The recompute's candidates of the kind storm-warning and the source recorded-sample for the context, as an array (statuses
/// asserted).
Method Candidates(context As OcuDocket.Core.Context) As %DynamicArray
{
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).Candidates(context, "storm-warning", ..#Source, .found)
    Do $$$AssertStatusOK(sc, "the recompute's Python call runs")
    Quit found
}

/// The install's seed holds the real file's rows once, with the real source and the recorded time: Count() counts the file's 80
/// records, each carries the time that humidity.json states, no other row has that source, and a second Apply() is OK and creates
/// nothing.
Method TestTheSeededSampleHoldsTheFileOnceWithItsSourceAndTime()
{
    If '..Guard() Quit
    Set figures = ..Stated()
    Set records = ##class(OcuDocket.Ops.WeatherSampleSeed).Records()
    Do $$$AssertEquals(records.%Size(), 80, "the file holds 80 records")
    Do $$$AssertEquals(##class(OcuDocket.Ops.WeatherSampleSeed).Count(), 80, "the seed holds 80 rows")
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading WHERE source = ? AND dataTime = ?", ..#Source, figures.%Get("sample.recorded-at"))
    Do result.%Next()
    Do $$$AssertEquals(+result.n, 80, "80 rows carry the source recorded-sample and the recorded time of humidity.json")
    Do $$$AssertStatusOK(##class(OcuDocket.Ops.WeatherSampleSeed).Apply(), "a second Apply is OK")
    Do $$$AssertEquals(##class(OcuDocket.Ops.WeatherSampleSeed).Count(), 80, "and it creates nothing")
}

/// Integration: the seeded rows go through the recompute's Python call, which returns the one storm warning of source
/// recorded-sample whose start, length, highest humidity and time are the four figures of humidity.json, and none when the shortest
/// humid period is one hour longer.
Method TestTheRecomputeGivesTheOneRecordedStormWarningOfTheExpectedFile()
{
    If '..Guard() Quit
    Set figures = ..Stated()
    Do $$$AssertEquals(##class(OcuDocket.Ops.WeatherSampleSeed).Count(), 80, "the sample's 80 rows are stored")
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).LoadedContext(.context)
    Do $$$AssertStatusOK(sc, "the context loads")
    Set found = ..Candidates(context)
    Do $$$AssertEquals(found.%Size(), 1, "one storm warning of the recorded sample is returned")
    If found.%Size() = 1 {
        Set fields = found.%Get(0).fields
        Do $$$AssertEquals(fields.start, figures.%Get("humid-period.start"), "its start is the one humidity.json states")
        Do $$$AssertEquals(fields.hours, figures.%Get("humid-period.hours"), "its length is the one humidity.json states")
        Do $$$AssertEquals(fields.highest, figures.%Get("humid-period.highest"), "its highest humidity is the one humidity.json states")
        Do $$$AssertEquals(fields.dataTime, figures.%Get("sample.recorded-at"), "its time is the recorded time humidity.json states")
    }
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).SettingsWith("shortest-humid-period", (figures.%Get("humid-period.hours") + 1) _ "", .settings)
    Do $$$AssertStatusOK(sc, "the settings load")
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).ContextWith(settings, .longer)
    Do $$$AssertStatusOK(sc, "the context with a shortest period one hour longer is made")
    If $$$ISOK(sc) Do $$$AssertEquals(..Candidates(longer).%Size(), 0, "the period is no humid period when the shortest is one hour longer")
}

}
