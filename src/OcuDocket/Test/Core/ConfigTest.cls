/// Pins OcuDocket.Core.Config: the owner-fixed defaults, the order of the install-time record over the environment over the
/// default, the record's validation (the as-of date, the steps, the demo setting, the restore intervals and the weather values),
/// the steps that are on and that no password is stored. The environment is replaced by a test double and the
/// record ^OcuDocket.Config is put back as it was after each test. Its tests record the default weather address (the real
/// service) in ^OcuDocket.Config, so the class runs only while the item OcuDocket Weather has no job.
Class OcuDocket.Test.Core.ConfigTest Extends %UnitTest.TestCase
{

/// Refuses the class while the item OcuDocket Weather has a job: a running item would fetch from the default address that its
/// tests record.
Method OnBeforeAllTests() As %Status
{
    Set item = $Parameter("OcuDocket.Ops.WeatherItem", "ItemName")
    If ##class(OcuDocket.Product.Production).IsItemRunning(item) Quit $$$ERROR($$$GeneralError, "ConfigTest records the default weather address in ^OcuDocket.Config, so it runs only while the item " _ item _ " has no job.")
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketTest, ^||OcuDocketSaved
    Merge ^||OcuDocketSaved = ^OcuDocket.Config
    Kill ^OcuDocket.Config
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Config
    Merge ^OcuDocket.Config = ^||OcuDocketSaved
    Kill ^||OcuDocketTest, ^||OcuDocketSaved
    Quit $$$OK
}

Method TestOwnerFixedDefaults()
{
    Do $$$AssertEquals($Parameter("OcuDocket.Core.Config", "DefaultAsOf"), "2026-12-11", "the default as-of date is Friday, December 11, 2026")
    Do $$$AssertEquals($Parameter("OcuDocket.Core.Config", "DefaultDataset"), "supplied", "the default dataset is the supplied one")
    Do $$$AssertEquals($Parameter("OcuDocket.Core.Config", "DefaultUser"), "sam", "the default account is sam")
    Do $$$AssertEquals($Parameter("OcuDocket.Core.Config", "DefaultPassword"), "ocudocket", "the default password")
}

Method TestDefaultsApplyWhenNothingIsSet()
{
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).AsOf(), "2026-12-11", "as-of date: the default")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).Dataset(), "supplied", "dataset: the default")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).UserName(), "sam", "account: the default")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).Password(), "ocudocket", "password: the default")
}

Method TestEnvironmentBeatsDefaultAndEmptyIsUnset()
{
    Set ^||OcuDocketTest("env", "OCUDOCKET_AS_OF") = "2031-02-03"
    Set ^||OcuDocketTest("env", "OCUDOCKET_USER") = ""
    Set ^||OcuDocketTest("env", "OCUDOCKET_PASSWORD") = "pw1"
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).AsOf(), "2031-02-03", "a configured as-of date is read before an install")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).UserName(), "sam", "an empty value is the default")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).Password(), "pw1", "a configured password is read")
}

/// The real Env: an unset variable gives the default, a set one gives its value.
Method TestEnvReadsTheProcessEnvironment()
{
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).Env("OCUDOCKET_TEST_NOT_SET_ANYWHERE", "fallback"), "fallback", "unset: the default")
    Set path = $SYSTEM.Util.GetEnviron("PATH")
    Do $$$AssertTrue(path '= "", "the test process has a PATH")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).Env("PATH", "fallback"), path, "set: its value")
}

Method TestRecordStoresTheInstallValuesAndTheyBeatTheEnvironment()
{
    Set ^||OcuDocketTest("env", "OCUDOCKET_AS_OF") = "2030-06-07"
    Set ^||OcuDocketTest("env", "OCUDOCKET_DATASET") = "second"
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ConfigEnv).Record(), "Record() accepts a calendar date")
    Do $$$AssertEquals($Get(^OcuDocket.Config("asOf")), "2030-06-07", "the as-of date is recorded")
    Do $$$AssertEquals($Get(^OcuDocket.Config("dataset")), "second", "the dataset is recorded")
    Set ^||OcuDocketTest("env", "OCUDOCKET_AS_OF") = "2040-01-01"
    Set ^||OcuDocketTest("env", "OCUDOCKET_DATASET") = "third"
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).AsOf(), "2030-06-07", "after the install the record wins over a changed environment")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).Dataset(), "second", "the recorded dataset wins too")
}

Method TestRecordRefusesAnInvalidDateAndWritesNothing()
{
    Set ^||OcuDocketTest("env", "OCUDOCKET_AS_OF") = "2026-02-30"
    Do $$$AssertStatusNotOK(##class(OcuDocket.Test.Core.ConfigEnv).Record(), "February 30 is refused")
    Do $$$AssertEquals($Data(^OcuDocket.Config), 0, "nothing was recorded")
    Set ^||OcuDocketTest("env", "OCUDOCKET_AS_OF") = "Dec 11 2026"
    Do $$$AssertStatusNotOK(##class(OcuDocket.Test.Core.ConfigEnv).Record(), "a date not written YYYY-MM-DD is refused")
}

Method TestDemoRestoreAndWeatherDefaults()
{
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).Demo(), 0, "the demo setting is off")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).FreshAfter(), 10, "the demo restores 10 minutes after the latest counting press")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).FreshCap(), 30, "and no later than 30 minutes after the first")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).WeatherMinutes(), 10, "the weather source is read every 10 minutes")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).WeatherSource(), "https://api.weather.gov", "and the weather source is the National Weather Service when none is set")
    Do $$$AssertEquals($Parameter("OcuDocket.Core.Config", "DefaultWeatherSource"), "https://api.weather.gov", "the weather source default is a parameter, the National Weather Service")
}

Method TestConfiguredDemoRestoreAndWeatherValuesAreRead()
{
    Set ^||OcuDocketTest("env", "OCUDOCKET_DEMO") = "1"
    Set ^||OcuDocketTest("env", "OCUDOCKET_FRESH_AFTER") = "7"
    Set ^||OcuDocketTest("env", "OCUDOCKET_FRESH_CAP") = "45"
    Set ^||OcuDocketTest("env", "OCUDOCKET_WEATHER_MINUTES") = "3"
    Set ^||OcuDocketTest("env", "OCUDOCKET_WEATHER_SOURCE") = "http://127.0.0.1:9/zz"
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).Demo(), 1, "demo: the configured value")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).FreshAfter(), 7, "fresh after: the configured value")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).FreshCap(), 45, "fresh cap: the configured value")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).WeatherMinutes(), 3, "weather minutes: the configured value")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).WeatherSource(), "http://127.0.0.1:9/zz", "weather source: the configured value")
}

Method TestRecordStoresTheDemoRestoreAndWeatherValuesAndTheyBeatTheEnvironment()
{
    Set ^||OcuDocketTest("env", "OCUDOCKET_DEMO") = "1"
    Set ^||OcuDocketTest("env", "OCUDOCKET_FRESH_AFTER") = "7"
    Set ^||OcuDocketTest("env", "OCUDOCKET_FRESH_CAP") = "45"
    Set ^||OcuDocketTest("env", "OCUDOCKET_WEATHER_MINUTES") = "3"
    Set ^||OcuDocketTest("env", "OCUDOCKET_WEATHER_SOURCE") = "https://example.test/weather"
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ConfigEnv).Record(), "Record() accepts them")
    Do $$$AssertEquals($Get(^OcuDocket.Config("demo")), 1, "demo is recorded")
    Do $$$AssertEquals($Get(^OcuDocket.Config("freshAfter")), 7, "freshAfter is recorded")
    Do $$$AssertEquals($Get(^OcuDocket.Config("freshCap")), 45, "freshCap is recorded")
    Do $$$AssertEquals($Get(^OcuDocket.Config("weatherMinutes")), 3, "weatherMinutes is recorded")
    Do $$$AssertEquals($Get(^OcuDocket.Config("weatherSource")), "https://example.test/weather", "weatherSource is recorded")
    Kill ^||OcuDocketTest("env")
    Set ^||OcuDocketTest("env", "OCUDOCKET_DEMO") = "0"
    Set ^||OcuDocketTest("env", "OCUDOCKET_FRESH_AFTER") = "9"
    Set ^||OcuDocketTest("env", "OCUDOCKET_FRESH_CAP") = "99"
    Set ^||OcuDocketTest("env", "OCUDOCKET_WEATHER_MINUTES") = "8"
    Set ^||OcuDocketTest("env", "OCUDOCKET_WEATHER_SOURCE") = "http://other.test/"
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).Demo(), 1, "demo: the record wins over a changed environment")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).FreshAfter(), 7, "fresh after: the record wins")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).FreshCap(), 45, "fresh cap: the record wins")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).WeatherMinutes(), 3, "weather minutes: the record wins")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).WeatherSource(), "https://example.test/weather", "weather source: the record wins")
}

Method TestRecordRecordsTheDefaultsWhenNothingIsSet()
{
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ConfigEnv).Record(), "Record()")
    Do $$$AssertEquals($Get(^OcuDocket.Config("demo")), 0, "demo: off")
    Do $$$AssertEquals($Get(^OcuDocket.Config("freshAfter")), 10, "freshAfter: 10")
    Do $$$AssertEquals($Get(^OcuDocket.Config("freshCap")), 30, "freshCap: 30")
    Do $$$AssertEquals($Get(^OcuDocket.Config("weatherMinutes")), 10, "weatherMinutes: 10")
    Do $$$AssertEquals($Data(^OcuDocket.Config("weatherSource")), 1, "weatherSource: recorded")
    Do $$$AssertEquals($Get(^OcuDocket.Config("weatherSource")), "https://api.weather.gov", "and it is the default, the National Weather Service")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).WeatherSource(), "https://api.weather.gov", "WeatherSource() answers the recorded default")
}

/// OCUDOCKET_WEATHER_SOURCE present with an empty value (the .env line OCUDOCKET_WEATHER_SOURCE=) is no source, not the default.
Method TestAWeatherSourcePresentAndEmptyIsRecordedEmptyAndMeansNoFetch()
{
    Set ^||OcuDocketTest("env", "OCUDOCKET_WEATHER_SOURCE") = ""
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).WeatherSource(), "", "before the install: present and empty is no source")
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ConfigEnv).Record(), "Record()")
    Do $$$AssertEquals($Data(^OcuDocket.Config("weatherSource")), 1, "weatherSource: recorded")
    Do $$$AssertEquals($Get(^OcuDocket.Config("weatherSource")), "", "and empty")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).WeatherSource(), "", "WeatherSource() answers empty")
    Kill ^||OcuDocketTest("env")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).WeatherSource(), "", "the empty record beats an environment that is absent again")
}

Method TestAWeatherSourceAbsentGivesTheDefaultBeforeTheInstall()
{
    Do $$$AssertEquals($Data(^OcuDocket.Config("weatherSource")), 0, "nothing is recorded")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).WeatherSource(), "https://api.weather.gov", "the environment's absent variable is the default")
    Set ^||OcuDocketTest("env", "OCUDOCKET_WEATHER_SOURCE") = "http://127.0.0.1:9/zz"
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).WeatherSource(), "http://127.0.0.1:9/zz", "a value is the value")
}

Method TestWhenThePresenceCannotBeReadRecordFailsAndNothingIsGuessed()
{
    Set ^||OcuDocketTest("isSetFails") = 1
    Set status = ##class(OcuDocket.Test.Core.ConfigEnv).Record()
    Do $$$AssertStatusNotOK(status, "Record() with an empty value and an unreadable environment")
    Do $$$AssertTrue($SYSTEM.Status.GetErrorText(status) [ "OCUDOCKET_WEATHER_SOURCE", "the message names the variable")
    Do $$$AssertTrue($SYSTEM.Status.GetErrorText(status) [ "Python", "the message names embedded Python")
    Do $$$AssertTrue($SYSTEM.Status.GetErrorText(status) [ "the environment cannot be read", "and the cause of the failure")
    Do $$$AssertEquals($Data(^OcuDocket.Config), 0, "nothing was recorded")
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).WeatherSource(), "", "WeatherSource() makes no fetch")
    Set ^||OcuDocketTest("env", "OCUDOCKET_WEATHER_SOURCE") = "https://example.test/weather"
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ConfigEnv).Record(), "a value needs no presence read")
}

/// The real IsSet and WeatherSourceFromEnvironment over this process's environment: OCUDOCKET_WEATHER_SOURCE present and empty is
/// set and gives no source, absent is not set and gives the default. The variable is put back as it was.
Method TestIsSetReadsTheProcessEnvironmentAndTellsAbsentFromEmpty()
{
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).IsSet("PATH"), 1, "PATH is set")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).IsSet("OCUDOCKET_NO_SUCH_VARIABLE_ZZ"), 0, "an unset OCUDOCKET_ name is not set")
    Set environ = ##class(%SYS.Python).Import("os").environ, name = "OCUDOCKET_WEATHER_SOURCE"
    Set had = +environ."__contains__"(name), value = ""
    If had Set value = environ."__getitem__"(name)
    Try {
        Do environ."__setitem__"(name, "")
        Do $$$AssertEquals(##class(OcuDocket.Core.Config).IsSet(name), 1, "present and empty is set")
        Do $$$AssertStatusOK(##class(OcuDocket.Core.Config).WeatherSourceFromEnvironment(.source), "present and empty is read")
        Do $$$AssertEquals(source, "", "and gives no source")
        Do environ."__delitem__"(name)
        Do $$$AssertEquals(##class(OcuDocket.Core.Config).IsSet(name), 0, "absent is not set")
        Do $$$AssertStatusOK(##class(OcuDocket.Core.Config).WeatherSourceFromEnvironment(.source), "absent is read")
        Do $$$AssertEquals(source, $Parameter("OcuDocket.Core.Config", "DefaultWeatherSource"), "and gives the default")
    } Catch exception {
        Do $$$AssertStatusOK(exception.AsStatus(), "no exception")
    }
    If had {
        Do environ."__setitem__"(name, value)
    } ElseIf environ."__contains__"(name) {
        Do environ."__delitem__"(name)
    }
}

Method TestRecordRefusesAnInvalidValueNamesItAndWritesNothing()
{
    For pair = "OCUDOCKET_DEMO=yes", "OCUDOCKET_DEMO=2", "OCUDOCKET_DEMO=01", "OCUDOCKET_FRESH_AFTER=0", "OCUDOCKET_FRESH_AFTER=-5", "OCUDOCKET_FRESH_AFTER=1.5", "OCUDOCKET_FRESH_AFTER=five", "OCUDOCKET_FRESH_CAP=0", "OCUDOCKET_FRESH_CAP=30m", "OCUDOCKET_WEATHER_MINUTES=0", "OCUDOCKET_WEATHER_MINUTES=2.5", "OCUDOCKET_WEATHER_SOURCE=ftp://example.test/", "OCUDOCKET_WEATHER_SOURCE=example.test" {
        Kill ^||OcuDocketTest("env")
        Set name = $Piece(pair, "=", 1)
        Set ^||OcuDocketTest("env", name) = $Piece(pair, "=", 2, *)
        Set status = ##class(OcuDocket.Test.Core.ConfigEnv).Record()
        Do $$$AssertStatusNotOK(status, pair _ " is refused")
        Do $$$AssertTrue($SYSTEM.Status.GetErrorText(status) [ name, "the message names " _ name)
        Do $$$AssertEquals($Data(^OcuDocket.Config), 0, "nothing was recorded for " _ pair)
    }
}

Method TestWholeMinutesAndTheWeatherSourceFormsAreAccepted()
{
    Set ^||OcuDocketTest("env", "OCUDOCKET_FRESH_AFTER") = "1"
    Set ^||OcuDocketTest("env", "OCUDOCKET_FRESH_CAP") = "1440"
    Set ^||OcuDocketTest("env", "OCUDOCKET_WEATHER_SOURCE") = "HTTP://Example.test/x"
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ConfigEnv).Record(), "1 minute, a day and an upper-case scheme are valid")
}

/// With no manifest to read, the default as-of date is DefaultAsOf (the manifest's own date is pinned by ContextTest).
Method TestManifestAsOfIsDefaultAsOfWhenNoManifestCanBeRead()
{
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).ManifestAsOf("no-such-dataset-zz"), "2026-12-11", "no manifest: DefaultAsOf")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).ManifestAsOf("../escape"), "2026-12-11", "an id that is not a plain name: DefaultAsOf")
}

Method TestRecordNeverStoresThePassword()
{
    Set ^||OcuDocketTest("env", "OCUDOCKET_PASSWORD") = "never-stored-pw"
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ConfigEnv).Record(), "Record()")
    Set found = 0, key = ""
    For {
        Set key = $Order(^OcuDocket.Config(key))
        Quit:key=""
        If (key [ "password") || (^OcuDocket.Config(key) [ "never-stored-pw") Set found = 1
    }
    Do $$$AssertEquals(found, 0, "no node of the record holds the password")
}

Method TestInstallEndedIsEmptyUntilRecorded()
{
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).InstallEnded(), "", "no record: empty")
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Config).RecordInstallEnded(), "RecordInstallEnded()")
    Set ended = ##class(OcuDocket.Core.Config).InstallEnded()
    Do $$$AssertTrue(ended ? 4N1"-"2N1"-"2N1"T"2N1":"2N1":"2N1"Z", "the record is ISO 8601 UTC with Z: " _ ended)
    Do $$$AssertEquals($Get(^OcuDocket.Config("installEnded")), ended, "it is kept in the install-time record")
}

Method TestInstallStartedIsEmptyUntilRecorded()
{
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).InstallStarted(), "", "no record: empty")
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Config).RecordInstallStarted(), "RecordInstallStarted()")
    Set started = ##class(OcuDocket.Core.Config).InstallStarted()
    Do $$$AssertTrue(started ? 4N1"-"2N1"-"2N1"T"2N1":"2N1":"2N1"Z", "the record is ISO 8601 UTC with Z: " _ started)
    Do $$$AssertEquals($Get(^OcuDocket.Config("installStarted")), started, "it is kept in the install-time record")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).InstallEnded(), "", "the end of the install is not recorded with it")
}

/// The start moves only once the install that ended last has a passed step after it, so a repeat of a stopped install still
/// judges that install's rows (AD-7).
Method TestInstallStartedStaysUntilTheStepAfterAnInstallHasPassed()
{
    Set earlier = "2026-12-01T09:00:00Z", ended = "2026-12-01T10:00:00Z"
    Set ^OcuDocket.Config("installStarted") = earlier
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Config).RecordInstallStarted(), "RecordInstallStarted() with no install that has ended")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).InstallStarted(), earlier, "an install that has not ended: the earlier start stays")
    Set ^OcuDocket.Config("installEnded") = ended, ^OcuDocket.Config("afterInstall") = "failed", ^OcuDocket.Config("afterInstall", "for") = ended
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Config).RecordInstallStarted(), "RecordInstallStarted() after a failed step")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).InstallStarted(), earlier, "the step after the install that ended last failed: the earlier start stays, so the repeat still judges that install's rows")
    Set ^OcuDocket.Config("afterInstall") = "passed", ^OcuDocket.Config("afterInstall", "for") = "2026-11-30T10:00:00Z"
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Config).RecordInstallStarted(), "RecordInstallStarted() with a passed step for an earlier install")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).InstallStarted(), earlier, "a passed step for an earlier install only: the earlier start stays")
    Set ^OcuDocket.Config("afterInstall", "for") = ended
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Config).RecordInstallStarted(), "RecordInstallStarted() after a passed step")
    Set started = ##class(OcuDocket.Core.Config).InstallStarted()
    Do $$$AssertNotEquals(started, earlier, "the step after the install that ended last passed: the start moves to this install")
    Do $$$AssertTrue(started ? 4N1"-"2N1"-"2N1"T"2N1":"2N1":"2N1"Z", "and it is ISO 8601 UTC with Z: " _ started)
}

Method TestAfterInstallOutcomeBelongsToTheInstallThatEnded()
{
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).AfterInstallOutcome(), "", "no install and no record: empty")
    Set ^OcuDocket.Config("afterInstall") = "passed"
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).AfterInstallOutcome(), "", "a record with no for and no install that has ended: empty")
    Set ^OcuDocket.Config("afterInstall") = "passed", ^OcuDocket.Config("afterInstall", "for") = "2026-12-01T10:00:00Z"
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).AfterInstallOutcome(), "", "a record with no install that has ended: empty")
    Set ^OcuDocket.Config("installEnded") = "2026-12-02T10:00:00Z"
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).AfterInstallOutcome(), "", "a record for another instant: empty")
    Set ^OcuDocket.Config("afterInstall", "for") = "2026-12-02T10:00:00Z"
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).AfterInstallOutcome(), "passed", "a passed record for the install that ended: passed")
    Set ^OcuDocket.Config("afterInstall") = "failed"
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).AfterInstallOutcome(), "failed", "a failed record for the install that ended: failed")
    Set ^OcuDocket.Config("afterInstall") = "running"
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).AfterInstallOutcome(), "", "any other value: empty")
    Kill ^OcuDocket.Config("afterInstall")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).AfterInstallOutcome(), "", "no record for the install that ended: empty")
}

Method TestRecordInstallEndedLeavesTheOtherValues()
{
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ConfigEnv).Record(), "Record()")
    Do ##class(OcuDocket.Core.Config).RecordInstallEnded()
    Do $$$AssertEquals($Get(^OcuDocket.Config("asOf")), "2026-12-11", "the as-of date is untouched")
    Do $$$AssertEquals($Get(^OcuDocket.Config("dataset")), "supplied", "the dataset is untouched")
}

Method TestTheEightStepNames()
{
    Do $$$AssertEquals($Parameter("OcuDocket.Core.Config", "StepNames"), "0 1 2a health-view second-dataset 3 soft-goods back-test", "the eight names a step can have")
}

Method TestPackageFolderIsTheManagerDirectorysOcudocketFolder()
{
    Set folder = ##class(OcuDocket.Core.Config).PackageFolder()
    Do $$$AssertEquals(folder, ##class(%File).NormalizeDirectory($SYSTEM.Util.ManagerDirectory() _ "ocudocket"), "the manager directory plus ocudocket/")
    Do $$$AssertEquals(##class(OcuDocket.Product.Dataset).Root(), folder, "the dataset's root is the same folder")
}

Method TestStepZeroIsAlwaysOnAndTheRestComeFromTheReleaseFileAndTheEnvironment()
{
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).Steps(), "0", "nothing set: step 0 alone")
    Set ^||OcuDocketTest("release") = "0" _ $Char(10) _ "soft-goods" _ $Char(13, 10)
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).Steps(), "0 soft-goods", "the lines of release/steps follow 0")
    Set ^||OcuDocketTest("env", "OCUDOCKET_STEPS") = "back-test,3 soft-goods, 2a"
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).Steps(), "0 soft-goods back-test 3 2a", "OCUDOCKET_STEPS splits on commas and spaces, each name once, in order")
}

Method TestStepListIsTheStepsThatAreOnAsAnArray()
{
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).StepList().%ToJSON(), "[""0""]", "nothing set: step 0 alone")
    Set ^||OcuDocketTest("release") = "0" _ $Char(10) _ "1" _ $Char(13, 10)
    Set ^||OcuDocketTest("env", "OCUDOCKET_STEPS") = "back-test,3 1"
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).StepList().%ToJSON(), "[""0"",""1"",""back-test"",""3""]", "the names of Steps, in order")
}

Method TestIsOn()
{
    Set ^||OcuDocketTest("env", "OCUDOCKET_STEPS") = "back-test"
    Do $$$AssertTrue(##class(OcuDocket.Test.Core.ConfigEnv).IsOn("0"), "step 0 is on")
    Do $$$AssertTrue(##class(OcuDocket.Test.Core.ConfigEnv).IsOn("back-test"), "a configured step is on")
    Do $$$AssertNotTrue(##class(OcuDocket.Test.Core.ConfigEnv).IsOn("soft-goods"), "another step is off")
    Do $$$AssertNotTrue(##class(OcuDocket.Test.Core.ConfigEnv).IsOn("back"), "a part of a name is off")
    Do $$$AssertNotTrue(##class(OcuDocket.Test.Core.ConfigEnv).IsOn(""), "an empty step is off")
    Do $$$AssertTrue(##class(OcuDocket.Core.Config).IsOn("3", "0 3"), "a step in the list given is on")
    Do $$$AssertNotTrue(##class(OcuDocket.Core.Config).IsOn("3", "0 2a"), "a step not in the list given is off")
}

Method TestRecordRecordsTheStepsAndTheRecordBeatsTheLiveValue()
{
    Set ^||OcuDocketTest("env", "OCUDOCKET_STEPS") = "back-test"
    Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ConfigEnv).Record(), "Record() accepts a step that exists")
    Do $$$AssertEquals($Get(^OcuDocket.Config("steps")), "0 back-test", "the steps are recorded")
    Set ^||OcuDocketTest("env", "OCUDOCKET_STEPS") = "soft-goods"
    Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).Steps(), "0 back-test", "the record wins over a changed environment")
    Do $$$AssertTrue(##class(OcuDocket.Core.Config).IsOn("back-test"), "and is what IsOn reads")
    Do $$$AssertNotTrue(##class(OcuDocket.Core.Config).IsOn("soft-goods"), "a step that is not recorded is off")
}

Method TestRecordRefusesAStepThatDoesNotExistAndWritesNothing()
{
    Set ^||OcuDocketTest("env", "OCUDOCKET_STEPS") = "back-test bogus"
    Set status = ##class(OcuDocket.Test.Core.ConfigEnv).Record()
    Do $$$AssertStatusNotOK(status, "a name outside the eight is refused")
    Do $$$AssertTrue($SYSTEM.Status.GetErrorText(status) [ "bogus", "the message names it")
    Do $$$AssertEquals($Data(^OcuDocket.Config), 0, "nothing was recorded")
    Set ^||OcuDocketTest("env", "OCUDOCKET_STEPS") = ""
    Set ^||OcuDocketTest("release") = "9"
    Do $$$AssertTrue($SYSTEM.Status.GetErrorText(##class(OcuDocket.Test.Core.ConfigEnv).Record()) [ "9", "a name in release/steps is checked too")
}

Method TestIsDate()
{
    Do $$$AssertTrue(##class(OcuDocket.Core.Config).IsDate("2026-12-11"), "an ordinary date")
    Do $$$AssertTrue(##class(OcuDocket.Core.Config).IsDate("2028-02-29"), "a leap day")
    Do $$$AssertNotTrue(##class(OcuDocket.Core.Config).IsDate("2026-02-29"), "February 29 of a common year")
    Do $$$AssertNotTrue(##class(OcuDocket.Core.Config).IsDate("2026-13-01"), "month 13")
    Do $$$AssertNotTrue(##class(OcuDocket.Core.Config).IsDate("2026-1-1"), "no zero padding")
    Do $$$AssertNotTrue(##class(OcuDocket.Core.Config).IsDate("2026/12/11"), "slashes")
    Do $$$AssertNotTrue(##class(OcuDocket.Core.Config).IsDate(""), "empty")
}

Method TestAFullNameRecordWinsAndWithNoneTheNameIsEmpty()
{
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).FullName("ocdzzperson"), "", "with no record the full name is empty")
    Do ##class(OcuDocket.Core.Config).RecordFullName("ocdzzperson", "Sam")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).FullName("ocdzzperson"), "Sam", "the recorded full name is read")
    Do ##class(OcuDocket.Core.Config).RecordFullName("ocdzzperson", "Demo visitor")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).FullName("ocdzzperson"), "Demo visitor", "a later record replaces it")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).FullName("ocdzzother"), "", "another account has none")
    Do ##class(OcuDocket.Core.Config).RecordFullName("ocdzzperson", "")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).FullName("ocdzzperson"), "", "an empty full name takes the record away")
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).FullName(""), "", "an empty account has none")
}

Method TestPluginFeaturesReadAndWriteAndTheEmptyDefault()
{
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).PluginFeatures().%ToJSON(), "[]", "with no record, an empty list")
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures(["zz-one", "soft-goods"])
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).PluginFeatures().%ToJSON(), "[""zz-one"",""soft-goods""]", "the recorded list comes back as it was written")
    Do ##class(OcuDocket.Core.Config).RecordPluginFeatures([])
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).PluginFeatures().%ToJSON(), "[]", "an empty list can be recorded")
    Set ^OcuDocket.Config("pluginFeatures") = "{not json"
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).PluginFeatures().%ToJSON(), "[]", "text that is not JSON reads as an empty list")
    Set ^OcuDocket.Config("pluginFeatures") = "{""a"":1}"
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).PluginFeatures().%ToJSON(), "[]", "JSON that is not a list reads as an empty list")
    Set ^OcuDocket.Config("pluginFeatures") = "[""zz-one"",null,{},[],"""",3,""soft-goods""]"
    Do $$$AssertEquals(##class(OcuDocket.Core.Config).PluginFeatures().%ToJSON(), "[""zz-one"",""soft-goods""]", "only the non-empty text entries are kept")
}

}
