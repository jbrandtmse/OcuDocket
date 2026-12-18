/// Pins OcuDocket.Ops.WeatherSampleSeed, the seed declaration of the recorded weather sample: it runs with step 1 (the installer's
/// declarations of step 1 list it beside OcuDocket.Ops.StormWarningKpi, those of step 0 alone list neither, and the sample's rows
/// are stored), and it seeds a readings file by the seed type's Apply once, counting and inspecting only the rows of its own
/// Source, so a live reading stored later never stops a repeat install, and a seed written in part is completed beside a row of
/// another source.
/// It also pins the helper it uses, ReadingsFixture: Restore puts the install's record and the reconciler back, StepOne refuses a
/// second call before Restore, and SettingsWith sets the key it is given.
/// The seed is probed through a class made at run time that extends it with the Source zz-recorded, the File
/// zz-weather-sample-test.json and no Step (so it stays unlisted). STACK ONLY, NEVER A DEVELOPMENT SLOT: it switches step 1 on and runs the declarations
/// (ReadingsFixture.StepOne, put back when the class ends), writes that file under the package's data/ folder and deletes it again,
/// and stores and deletes readings (uids zz-wseed-*). It runs only where an install has ended and stops at once on any other
/// instance, before any change. Each test removes its rows and asserts that none remain.
Class OcuDocket.Test.Ops.WeatherSampleSeedTest Extends %UnitTest.TestCase
{

/// Extends the declaration under test and changes only what the test must: the source it counts, the file it reads, and an empty
/// step, so that no install runs the probe whatever step the seed names.
XData ProbeSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Ops.WeatherSampleSeed
    {
    Parameter Step = "";
    Parameter Source = "zz-recorded";
    Parameter File = "zz-weather-sample-test.json";
    }
}

/// The declaration under test.
Parameter Seed = "OcuDocket.Ops.WeatherSampleSeed";

/// The probe class.
Parameter Probe = "OcuDocket.Test.Ops.ZzWeatherSampleSeed";

/// The uids of the rows the tests store start with this.
Parameter Prefix = "zz-wseed-";

/// Whether the class could prepare an instance whose install has ended.
Property Ready As %Boolean [ InitialExpression = 0 ];

/// The install's record (ConfigText) as it was before StepOne.
Property ConfigBefore As %String(MAXLEN = "");

/// The open pauses of the reconciler (IssueKpiFixture.Paused) before StepOne.
Property PausedBefore As %Integer;

/// On an instance whose install has ended: notes the install's record, switches step 1 on and runs the declarations, and compiles
/// the probe. On any other instance it touches nothing. A failure puts everything back before it answers.
Method OnBeforeAllTests() As %Status
{
    Set ..Ready = 0
    If ##class(OcuDocket.Core.Config).InstallEnded() = "" Quit $$$OK
    Set ..ConfigBefore = ..ConfigText()
    Set ..PausedBefore = ##class(OcuDocket.Test.Product.IssueKpiFixture).Paused()
    Set sc = ##class(OcuDocket.Test.Product.ReadingsFixture).StepOne()
    If $$$ISERR(sc) Quit sc
    Set text = ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "ProbeSource", ..#Probe, "", "")
    Set sc = ##class(OcuDocket.Test.Core.ClassFixture).Create(..#Probe, text)
    If $$$ISERR(sc) {
        Do ##class(OcuDocket.Test.Product.ReadingsFixture).Restore()
        Do ..TearDown()
        Quit sc
    }
    Set ..Ready = 1
    Quit $$$OK
}

/// Puts the install's record back and resumes the reconciler first, then removes the probe, the test file and the test rows. It
/// asserts both, and answers an error status for either failure, which the manager reports against the class.
Method OnAfterAllTests() As %Status
{
    Set restored = ##class(OcuDocket.Test.Product.ReadingsFixture).Restore()
    Do $$$AssertStatusOK(restored, "the install's record is put back and the reconciler resumed")
    Set left = 0
    If ..Ready {
        Set left = ..TearDown()
        Do $$$AssertEquals(left, 0, "no test reading remains")
    }
    If $$$ISERR(restored) Quit restored
    If left '= 0 Quit $$$ERROR($$$GeneralError, "Test readings remain (" _ left _ "), or the readings object cannot be read (-1).")
    Quit $$$OK
}

/// Removes the test file and the test rows, then the probe (the file's path is the probe's own parameter, so the probe goes
/// last), and answers how many test rows remain (-1 when the table cannot be read or the probe's file cannot be named).
ClassMethod TearDown() As %Integer
{
    Set left = -1
    Try {
        Set left = ..Clear()
    } Catch {
        Set left = -1
    }
    Try {
        Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#Probe)
    } Catch {
        Set left = -1
    }
    Quit left
}

/// The install's record, ^OcuDocket.Config, as one text: every node and its value.
ClassMethod ConfigText() As %String
{
    Set text = $Get(^OcuDocket.Config)
    Set node = "^OcuDocket.Config"
    For {
        Set node = $Query(@node)
        Quit:node=""
        Set text = text _ $Char(10) _ node _ "=" _ @node
    }
    Quit text
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    If ..Ready Do ..Clear()
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    If ..Ready Do ..Clear()
    Quit $$$OK
}

/// Deletes the test file and every test row, and answers how many test rows remain (-1 when the table cannot be read).
ClassMethod Clear() As %Integer
{
    Do ##class(%File).Delete(..FilePath())
    Quit ##class(OcuDocket.Test.Product.ReadingsFixture).DeleteWhere("OcuHumidityReading", "uid LIKE '" _ ..#Prefix _ "%'")
}

/// The path of the probe's file below the package's data/ folder.
ClassMethod FilePath() As %String
{
    Quit ##class(OcuDocket.Core.Config).PackageFolder() _ "data/" _ $Parameter(..#Probe, "File")
}

/// Stops a test that runs on an instance the class could not prepare.
Method Guard() As %Boolean
{
    Quit $$$AssertTrue(..Ready, "an install has ended on this instance and the class prepared it")
}

/// Writes the probe's file: three reading records of the source zz-recorded.
Method WriteFile() As %Status
{
    Set records = []
    For number = 1:1:3 {
        Do records.%Push({"uid": (..#Prefix _ number), "source": "zz-recorded", "readingHour": ("2026-12-11T0" _ (4 + number) _ ":00:00Z"), "humidity": (90 + number + 0.5), "readingType": "forecast", "dataTime": "2026-12-11T05:30:00Z"})
    }
    Set folder = ##class(%File).GetDirectory(..FilePath())
    Do ##class(%File).CreateDirectoryChain(folder)
    Set stream = ##class(%Stream.FileCharacter).%New()
    Set sc = stream.LinkToFile(..FilePath())
    If $$$ISOK(sc) Set sc = stream.Write(records.%ToJSON())
    If $$$ISOK(sc) Set sc = stream.%Save()
    Quit sc
}

/// The number of rows of the readings object, and of its rows of the source.
ClassMethod Total(source As %String = "") As %Integer
{
    If source = "" Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading")
    If source '= "" Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuHumidityReading WHERE source = ?", source)
    Do result.%Next()
    Quit +result.n
}

/// Whether the class name is in the array of names.
ClassMethod Listed(names As %DynamicArray, class As %String) As %Boolean
{
    Set found = 0
    Set iterator = names.%GetIterator()
    While iterator.%GetNext(.index, .name) {
        If name = class Set found = 1
    }
    Quit found
}

/// The seed is not abstract and sets Step 1. With step 1 on the installer's ordered declarations (ranks 1 to 7) list the seed and
/// the storm warning's issue KPI, with step 0 alone neither, and the probe, which sets no step, is listed under neither. The
/// sample's rows are stored: as many as the file holds.
Method TestTheSeedRunsWithStepOneBesideTheStormWarningsIssueKpi()
{
    If '..Guard() Quit
    Set kpi = "OcuDocket.Ops.StormWarningKpi"
    Do $$$AssertEquals($Parameter(..#Seed, "Step"), "1", "the seed sets step 1")
    Do $$$AssertNotTrue(##class(%Dictionary.CompiledClass).%OpenId(..#Seed).Abstract, "the seed is not abstract")
    Set saved = $Get(^OcuDocket.Config("steps"))
    Set had = $Data(^OcuDocket.Config("steps"))
    Set stepOne = 0, seedListed = 0, kpiListed = 0, probeListed = 1
    Set zeroSeed = 1, zeroKpi = 1, zeroProbe = 1
    Try {
        Set ^OcuDocket.Config("steps") = "0 1"
        Set ordered = ##class(OcuDocket.Core.Declaration).Ordered(1, 7)
        Set stepOne = ..Listed(ordered, "OcuDocket.Ops.HumidityThresholdSetting")
        Set seedListed = ..Listed(ordered, ..#Seed)
        Set kpiListed = ..Listed(ordered, kpi)
        Set probeListed = ..Listed(ordered, ..#Probe)
        Set ^OcuDocket.Config("steps") = "0"
        Set ordered = ##class(OcuDocket.Core.Declaration).Ordered(1, 7)
        Set zeroSeed = ..Listed(ordered, ..#Seed)
        Set zeroKpi = ..Listed(ordered, kpi)
        Set zeroProbe = ..Listed(ordered, ..#Probe)
    } Catch {
        Set stepOne = -1
    }
    If had { Set ^OcuDocket.Config("steps") = saved } Else { Kill ^OcuDocket.Config("steps") }
    Do $$$AssertEquals($Get(^OcuDocket.Config("steps")), saved, "the step list is put back")
    Do $$$AssertEquals(stepOne, 1, "with step 1 on, the installer's declarations list a step 1 declaration (HumidityThresholdSetting)")
    Do $$$AssertEquals(seedListed, 1, "step 1 on lists the seed")
    Do $$$AssertEquals(kpiListed, 1, "and the storm warning's issue KPI")
    Do $$$AssertEquals(probeListed, 0, "and the probe, which sets no step, is not listed")
    Do $$$AssertEquals(zeroSeed, 0, "step 0 alone does not list the seed")
    Do $$$AssertEquals(zeroKpi, 0, "nor the storm warning's issue KPI")
    Do $$$AssertEquals(zeroProbe, 0, "nor the probe")
    Set records = ##class(OcuDocket.Ops.WeatherSampleSeed).Records()
    Do $$$AssertTrue($IsObject(records), "the real seed file is read")
    If $IsObject(records) Do $$$AssertEquals(..Total("recorded-sample"), records.%Size(), "the sample's rows are stored: as many as the file holds")
}

/// The seed type's Apply stores the file's records once and creates nothing when it runs again.
Method TestAFileOfRecordsIsSeededOnce()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..WriteFile(), "the test file is written")
    Do $$$AssertEquals($ClassMethod(..#Probe, "Count"), 0, "no row of the probe's source is stored")
    Set total = ..Total()
    Do $$$AssertStatusOK($ClassMethod(..#Probe, "Apply"), "Apply stores the file's records")
    Do $$$AssertEquals($ClassMethod(..#Probe, "Count"), 3, "the probe counts the 3 records")
    Do $$$AssertEquals(..Total(), total + 3, "the readings object holds 3 more rows")
    Do $$$AssertStatusOK($ClassMethod(..#Probe, "Apply"), "a second Apply is OK")
    Do $$$AssertEquals($ClassMethod(..#Probe, "Count"), 3, "it created nothing")
    Do $$$AssertEquals(..Total(), total + 3, "and the table's total is as it was")
    Do $$$AssertEquals(..Clear(), 0, "every test row is deleted and the file is gone")
    Do $$$AssertNotTrue(##class(%File).Exists(..FilePath()), "the test file is deleted")
}

/// A live reading of another source, stored after the seed, does not stop a repeat Apply: the probe counts only its own source.
Method TestALiveReadingNeverStopsARepeatApply()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..WriteFile(), "the test file is written")
    Do $$$AssertStatusOK($ClassMethod(..#Probe, "Apply"), "Apply stores the file's records")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).MakeReading(..#Prefix _ "live", "weather-source", "2026-12-11T09:00:00Z", 95), "a live reading is stored")
    Set total = ..Total()
    Do $$$AssertStatusOK($ClassMethod(..#Probe, "Apply"), "a repeat Apply is OK")
    Do $$$AssertEquals(..Total(), total, "the table's total is unchanged")
    Do $$$AssertEquals($ClassMethod(..#Probe, "Count"), 3, "the probe still counts 3")
    Do $$$AssertEquals(..Clear(), 0, "every test row is deleted")
    Do $$$AssertNotTrue(##class(%File).Exists(..FilePath()), "the test file is deleted")
}

/// DW-257: a seed written in part beside a row of another source is completed. The probe's file of 3 records is applied, one of
/// its rows is deleted, a row of the source weather-source is stored, and Apply then answers OK and holds the 3 again: Inspect
/// compares only the rows of the probe's own source.
Method TestAPartlyWrittenSeedBesideARowOfAnotherSourceIsCompleted()
{
    If '..Guard() Quit
    Do $$$AssertStatusOK(..WriteFile(), "the test file is written")
    Do $$$AssertStatusOK($ClassMethod(..#Probe, "Apply"), "Apply stores the file's 3 records")
    Do $$$AssertEquals(##class(OcuDocket.Test.Product.ReadingsFixture).DeleteWhere("OcuHumidityReading", "uid = '" _ ..#Prefix _ "2'"), 0, "one of the seed's rows is deleted")
    Do $$$AssertEquals($ClassMethod(..#Probe, "Count"), 2, "the probe counts 2 rows")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).MakeReading(..#Prefix _ "live-1", "weather-source", "2026-12-11T09:00:00Z", 95), "a row of another source is stored")
    Do $$$AssertStatusOK($ClassMethod(..#Probe, "Apply"), "Apply completes the missing row and is OK")
    Do $$$AssertEquals($ClassMethod(..#Probe, "Count"), 3, "the probe counts 3 rows again")
    Do $$$AssertEquals(..Clear(), 0, "every test row is deleted and none remains")
    Do $$$AssertNotTrue(##class(%File).Exists(..FilePath()), "the test file is deleted")
}

/// Restore puts ^OcuDocket.Config back as it was before StepOne (a node the test adds goes with the switched record) and closes
/// the reconciler's pause, does nothing when it runs again, and StepOne then switches step 1 on again for the rest of the class
/// and refuses a second call before Restore, with the record unchanged.
Method TestRestorePutsTheInstallsRecordAndTheReconcilerBack()
{
    If '..Guard() Quit
    Set ^OcuDocket.Config("zz-wseed-marker") = 1
    Do $$$AssertTrue(##class(OcuDocket.Test.Product.IssueKpiFixture).Paused() > ..PausedBefore, "StepOne holds a pause of the reconciler")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).Restore(), "Restore is OK")
    Do $$$AssertEquals($Data(^OcuDocket.Config("zz-wseed-marker")), 0, "the node added after StepOne is gone")
    Do $$$AssertEquals(..ConfigText(), ..ConfigBefore, "the install's record is what it was before StepOne")
    Do $$$AssertEquals(##class(OcuDocket.Test.Product.IssueKpiFixture).Paused(), ..PausedBefore, "the pause of the reconciler is closed")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).Restore(), "a second Restore does nothing")
    Do $$$AssertEquals(..ConfigText(), ..ConfigBefore, "and the record is as it was")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).StepOne(), "StepOne switches step 1 on again")
    Do $$$AssertTrue(##class(OcuDocket.Core.Config).IsOn("1"), "step 1 is on")
    Set switched = ..ConfigText()
    Do $$$AssertStatusNotOK(##class(OcuDocket.Test.Product.ReadingsFixture).StepOne(), "a second StepOne before Restore is refused")
    Do $$$AssertEquals(..ConfigText(), switched, "the refusal changed nothing")
    Do $$$AssertEquals(##class(OcuDocket.Test.Product.IssueKpiFixture).Paused(), ..PausedBefore + 1, "and it paused the reconciler no more than once")
}

/// SettingsWith answers the loaded settings with the key set to the text, as an object of the caller's own: the other keys are the
/// loaded ones, and the loaded settings are not changed.
Method TestSettingsWithSetsTheKeyItIsGiven()
{
    If '..Guard() Quit
    Set key = "shortest-humid-period"
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).LoadedContext(.loaded), "the context loads")
    Set was = loaded.Plain().settings.%Get(key)
    Set threshold = loaded.Plain().settings.%Get("humidity-threshold")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).SettingsWith(key, "7", .settings), "the settings load")
    Do $$$AssertEquals(settings.%Get(key), "7", "the key is set to the text")
    Do $$$AssertEquals(settings.%Get("humidity-threshold"), threshold, "another key is the loaded one")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Product.ReadingsFixture).LoadedContext(.again), "the context loads again")
    Do $$$AssertEquals(again.Plain().settings.%Get(key), was, "the loaded settings are not changed")
    Do $$$AssertNotEquals(was, "7", "the loaded value is not the one set, so the test tells them apart")
}

}
