/// Pins the storm warning plug-in (python/ocudocket/warnings/storm_warning.py) over stored readings: the recompute's one Python call,
/// ocudocket_io.recompute:run, is called through the bridge with the loaded context and the readings object, and the candidates it
/// returns are read. STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches step 1 on, runs the declarations and writes and deletes
/// records of the readings object (uids zz-storm-*, source weather-source). It runs only where an install has ended and stops at
/// once on any other instance, before any change. It writes no candidate record and queues no reconcile: it makes the bridge
/// call only. The install's record ^OcuDocket.Config is put back and the reconciler resumed when the class ends; the settings
/// records that the declarations created stay.
Class OcuDocket.Test.Rules.StormWarningTest Extends %UnitTest.TestCase
{

/// The kind of the plug-in.
Parameter Kind = "storm-warning";

/// The dataTime the test readings carry: the forecast's "now".
Parameter DataTime = "2026-12-11T05:30:00Z";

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

/// Puts the install's record back and resumes the reconciler first, so that the install is as it was even where the readings
/// object cannot be read, then removes the test readings. It asserts both, and answers an error status for either failure, which
/// the manager reports against the class.
Method OnAfterAllTests() As %Status
{
    Set restored = ##class(OcuDocket.Test.Product.ReadingsFixture).Restore()
    Do $$$AssertStatusOK(restored, "the install's record is put back and the reconciler resumed")
    Set left = 0
    If ..Ready {
        Try {
            Set left = ..DeleteReadings()
        } Catch {
            Set left = -1
        }
        Do $$$AssertEquals(left, 0, "no test reading remains")
    }
    If $$$ISERR(restored) Quit restored
    If left '= 0 Quit $$$ERROR($$$GeneralError, "Test readings remain (" _ left _ "), or the readings object cannot be read (-1).")
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready Do ..DeleteReadings()
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do ..DeleteReadings()
    Quit $$$OK
}

/// Stops a test that runs on an instance the class could not prepare, or whose stored state would make the results below
/// another's: a reading of the source weather-source that is not the test's own, or settings other than the defaults the expected
/// candidates assume (threshold 90, shortest period 12, look-ahead 48).
Method Guard() As %Boolean
{
    If '$$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it") Quit 0
    If '$$$AssertEquals(..OtherRows("weather-source"), 0, "no reading of the source weather-source is stored but the test's own, so the counts below are the test's") Quit 0
    Set context = ..LoadedContext()
    If '$IsObject(context) Quit 0
    Set settings = context.Plain().settings
    Set held = settings.%Get("humidity-threshold") _ " " _ settings.%Get("shortest-humid-period") _ " " _ settings.%Get("storm-look-ahead")
    Quit $$$AssertEquals(held, "90 12 48", "the stored settings are the defaults the expected candidates assume")
}

/// How many readings of the source are stored that are not the test's own (uids zz-storm-*), or an empty string when the readings
/// object cannot be read.
ClassMethod OtherRows(source As %String) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading WHERE source = ? AND uid NOT LIKE 'zz-storm-%'", source)
    If 'result.%Next() Quit ""
    Quit result.n
}

/// Deletes every test reading (uid zz-storm-*) through the data API and answers how many remain, or -1 when the readings object
/// cannot be read.
ClassMethod DeleteReadings() As %Integer
{
    Quit ##class(OcuDocket.Test.Product.ReadingsFixture).DeleteWhere("OcuHumidityReading", "uid LIKE 'zz-storm-%'")
}

/// A stored reading of the source weather-source: hour, humidity and type, forecast of the dataTime of the test.
ClassMethod MakeReading(number As %Integer, hour As %String, humidity As %Numeric, type As %String = "forecast") As %Status
{
    Quit ##class(OcuDocket.Test.Product.ReadingsFixture).MakeReading("zz-storm-" _ number, "weather-source", hour, humidity, type, ..#DataTime)
}

/// Stores the readings of a humid period of 12 hours from 09:00 on 2026-12-11 (the hours 09:00 to 20:00, the highest 93.5), one dry
/// hour on each side, and one current reading. Answers the number of rows stored.
Method StoreRun() As %Integer
{
    Set stored = 0
    Set number = 0
    For hour = 8:1:21 {
        Set number = number + 1
        Set humidity = $Select((hour < 9) || (hour > 20): 80, hour = 12: 93.5, 1: 90 + (hour # 3))
        Set sc = ..MakeReading(number, "2026-12-11T" _ $Select(hour < 10: "0", 1: "") _ hour _ ":00:00Z", humidity)
        Do $$$AssertStatusOK(sc, "the forecast reading of hour " _ hour _ " is stored")
        If $$$ISOK(sc) Set stored = stored + 1
    }
    Set sc = ..MakeReading(number + 1, "2026-12-11T05:00:00Z", 99, "current")
    Do $$$AssertStatusOK(sc, "the current reading is stored")
    If $$$ISOK(sc) Set stored = stored + 1
    Quit stored
}

/// The context of the install, loaded.
Method LoadedContext() As OcuDocket.Core.Context
{
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).LoadedContext(.context)
    Do $$$AssertStatusOK(sc, "the context loads")
    Quit context
}

/// A context of the install's dataset and as-of date whose settings are the loaded ones with the setting key set to the text.
Method ContextWith(key As %String, text As %String) As OcuDocket.Core.Context
{
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).SettingsWith(key, text, .settings)
    Do $$$AssertStatusOK(sc, "the settings load")
    If $$$ISOK(sc) Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).ContextWith(settings, .context)
    Do $$$AssertStatusOK(sc, "the context is made")
    Quit $Get(context)
}

/// The candidates of the kind that the recompute's Python call returns for the context, as an array, through
/// ReadingsFixture.Candidates (the one copy of the call): those of the source (weather-source by default), or of every source
/// when source is empty. The recorded sample, seeded with step 1, gives candidates of its own source, which the default leaves
/// out.
Method Candidates(context As OcuDocket.Core.Context, source As %String = "weather-source") As %DynamicArray
{
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).Candidates(context, ..#Kind, source, .found)
    Do $$$AssertStatusOK(sc, "the recompute's Python call runs")
    Quit found
}

Method TestStoredReadingsGiveTheOneStormWarningConvertedFromText()
{
    If '..Guard() Quit
    Do $$$AssertEquals(..StoreRun(), 15, "the 14 forecast readings and the current reading are stored")
    Set found = ..Candidates(..LoadedContext())
    Do $$$AssertEquals(found.%Size(), 1, "one storm warning candidate is returned")
    If found.%Size() = 1 {
        Set candidate = found.%Get(0)
        Do $$$AssertEquals(candidate.uid, "storm-warning__weather-source_20261211T0900Z", "its uid is the kind and the subject")
        Do $$$AssertEquals(candidate.subject, "weather-source_20261211T0900Z", "its subject is the source and the start")
        Do $$$AssertEquals(candidate.fields.source, "weather-source", "its source")
        Do $$$AssertEquals(candidate.fields.start, "2026-12-11T09:00:00Z", "its start is the first humid hour")
        Do $$$AssertEquals(candidate.fields.hours, 12, "its length is 12 hours")
        Do $$$AssertEquals(candidate.fields.highest, "93.5", "its highest humidity keeps its decimals, as text")
        Do $$$AssertEquals(candidate.fields.dataTime, ..#DataTime, "its dataTime is the forecast's time")
    }
    Do $$$AssertEquals(..DeleteReadings(), 0, "every test reading is deleted")
}

Method TestAShortestPeriodOneHourLongerThanTheRunGivesNone()
{
    If '..Guard() Quit
    Do $$$AssertEquals(..StoreRun(), 15, "the readings are stored")
    Set found = ..Candidates(..ContextWith("shortest-humid-period", "13"))
    Do $$$AssertEquals(found.%Size(), 0, "a 12-hour run is no humid period when the shortest is 13 hours")
    Set found = ..Candidates(..ContextWith("shortest-humid-period", "12"))
    Do $$$AssertEquals(found.%Size(), 1, "and it is one when the shortest is 12 hours")
    Do $$$AssertEquals(..DeleteReadings(), 0, "every test reading is deleted")
}

/// With no forecast reading of the worked source, the plug-in gives no warning: a current reading alone gives none. (That no
/// forecast row reads no setting is pinned by the tier 1 test_storm_warning; the seeded sample's forecast rows are always stored
/// here.)
Method TestNoReadingOfAWorkedSourceGivesNone()
{
    If '..Guard() Quit
    Set found = ..Candidates(..LoadedContext())
    Do $$$AssertEquals(found.%Size(), 0, "no weather-source reading is stored, so no warning of that source")
    Do $$$AssertStatusOK(..MakeReading(1, "2026-12-11T09:00:00Z", 95, "current"), "a current reading is stored")
    Set found = ..Candidates(..LoadedContext())
    Do $$$AssertEquals(found.%Size(), 0, "a current reading alone gives no warning")
    Do $$$AssertEquals(..DeleteReadings(), 0, "every test reading is deleted")
}

}
