/// Pins OcuDocket.Core.Context and its use in a request: what a load holds, the manifest as the source of the default as-of
/// date, one context for the whole request, and a clock that moves a day without moving the as-of date or a figure computed
/// from the dataset. It needs the installed dataset and the OcuSetting table, so it runs on a stack only. The area it needs is
/// made before the tests and deleted after them; ^OcuDocket.Config and ^OcuDocket.Clock are put back as they were after each test.
Class OcuDocket.Test.Core.ContextTest Extends %UnitTest.TestCase
{

XData AreaSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Api.Area
    {
    Parameter Prefix = "@PREFIX@";
    Parameter Step = "@STEP@";
    XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
    {
    <Routes>
      <Route Url="/same" Method="GET" Call="Same"/>
      <Route Url="/arrivals" Method="GET" Call="Arrivals"/>
      <Route Url="/plain" Method="GET" Call="Plain"/>
    </Routes>
    }
    ClassMethod Same() As %Status
    {
        Set first = ..Context(), second = ..Context()
        Quit ..Reply({"same":(first = second), "asOf":(first.AsOf)})
    }
    ClassMethod Plain() As %Status
    {
        Write {"plain":1}.%ToJSON()
        Quit $$$OK
    }
    ClassMethod Arrivals() As %Status
    {
        Set context = ..Context()
        Set before = $ZDate($ZDateH(context.AsOf, 3) + 1, 3)
        Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.SupplyShipment WHERE estimatedTimeOfArrival < ?", before)
        Do result.%Next()
        Quit ..Reply({"count":(+result.n)})
    }
    }
}

Parameter AreaClass = "OcuDocket.Test.Core.ContextProbeArea";

Parameter Prefix = "test-context";

Method OnBeforeAllTests() As %Status
{
    Set status = ##class(OcuDocket.Test.Core.ClassFixture).Create(..#AreaClass, ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "AreaSource", ..#AreaClass, ..#Prefix))
    Do $$$AssertStatusOK(status, "the test area compiles")
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#AreaClass)
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketSaved, ^||OcuDocketClockSaved, ^||OcuDocketTest
    Merge ^||OcuDocketSaved = ^OcuDocket.Config
    Merge ^||OcuDocketClockSaved = ^OcuDocket.Clock
    Kill ^OcuDocket.Clock
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Config, ^OcuDocket.Clock
    Merge ^OcuDocket.Config = ^||OcuDocketSaved
    Merge ^OcuDocket.Clock = ^||OcuDocketClockSaved
    Kill ^||OcuDocketSaved, ^||OcuDocketClockSaved, ^||OcuDocketTest
    Quit $$$OK
}

Method TestLoadHoldsTheDatasetTheAsOfDateTheHorizonAndTheSettings()
{
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Context).Load(.context), "Load()")
    Do $$$AssertEquals(context.Dataset, "supplied", "the dataset")
    Do $$$AssertEquals(context.AsOf, ##class(OcuDocket.Core.Config).AsOf(), "the as-of date is the install-time date")
    Do $$$AssertEquals(context.AsOf, $Get(^OcuDocket.Config("asOf")), "which is the recorded one")
    Do $$$AssertEquals(context.Horizon, "2027-01-31", "the horizon is the manifest's")
    Do $$$AssertEquals(context.Settings.%GetTypeOf("minimum-days"), "string", "minimum-days is a setting")
    Do $$$AssertEquals(context.Settings.%Get("minimum-days"), "21", "with its shipped value")
}

Method TestReloadLoadsTheFieldsAgainInPlaceAndAFailedReloadLeavesThem()
{
    Do $$$AssertStatusOK(##class(OcuDocket.Core.Context).Load(.context), "Load()")
    Set loadedAsOf = context.AsOf
    Set ^OcuDocket.Config("asOf") = "2031-02-03"
    Do $$$AssertEquals(context.AsOf, loadedAsOf, "before the reload the context still holds the date it was loaded with")
    Do $$$AssertStatusOK(context.Reload(), "Reload()")
    Do $$$AssertEquals(context.AsOf, "2031-02-03", "after the reload it holds the date now recorded")
    Do $$$AssertEquals(context.Settings.%Get("minimum-days"), "21", "with its settings read again")
    Set ^OcuDocket.Config("dataset") = "no-such-dataset-zz"
    Do $$$AssertStatusNotOK(context.Reload(), "a reload that cannot read the manifest is an error status")
    Do $$$AssertEquals(context.Dataset, "supplied", "and leaves the dataset as it was")
    Do $$$AssertEquals(context.AsOf, "2031-02-03", "and the date as it was")
}

Method TestALoadThatCannotReadTheManifestIsAnError()
{
    Set ^OcuDocket.Config("dataset") = "no-such-dataset-zz"
    Set status = ##class(OcuDocket.Core.Context).Load(.context)
    Do $$$AssertStatusNotOK(status, "an unreadable manifest is an error status")
    Do $$$AssertEquals(context, "", "and no context is made")
}

/// With no recorded as-of date and none configured, the as-of date is the snapshotDate of the dataset's manifest.
Method TestTheDefaultAsOfDateIsTheManifestsSnapshotDate()
{
    Set id = "ocd-ctx-" _ $SYSTEM.Util.CreateGUID()
    Set folder = ##class(OcuDocket.Product.Dataset).Folder(id)
    Set made = ##class(%File).CreateDirectoryChain(folder)
    Do $$$AssertTrue(made, "the temporary dataset folder is made")
    Try {
        Set stream = ##class(%Stream.FileCharacter).%New()
        Do stream.LinkToFile(##class(OcuDocket.Product.Dataset).Folder("supplied") _ "manifest.json")
        Set manifest = {}.%FromJSON(stream)
        Set manifest.snapshotDate = "2026-12-14"
        Set copy = ##class(%Stream.FileCharacter).%New()
        Do copy.LinkToFile(folder _ "manifest.json")
        Do copy.Write(manifest.%ToJSON())
        Do $$$AssertStatusOK(copy.%Save(), "the copy of the manifest with another snapshotDate is written")
        Kill ^OcuDocket.Config("asOf"), ^OcuDocket.Config("dataset")
        Set ^||OcuDocketTest("env", "OCUDOCKET_DATASET") = id
        // Present and empty: Record() records no weather source, so the live record never holds the default address here.
        Set ^||OcuDocketTest("env", "OCUDOCKET_WEATHER_SOURCE") = ""
        Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).AsOf(), "2026-12-14", "the as-of date is the manifest's snapshotDate")
        Do $$$AssertStatusOK(##class(OcuDocket.Test.Core.ConfigEnv).Record(), "Record() accepts the dataset")
        Do $$$AssertEquals($Get(^OcuDocket.Config("asOf")), "2026-12-14", "and records the manifest's snapshotDate")
        Kill ^OcuDocket.Config("asOf"), ^OcuDocket.Config("dataset")
        Set ^||OcuDocketTest("env", "OCUDOCKET_AS_OF") = "2026-12-12"
        Do $$$AssertEquals(##class(OcuDocket.Test.Core.ConfigEnv).AsOf(), "2026-12-12", "a configured date beats the manifest")
    } Catch exception {
        Do $$$AssertStatusOK(exception.AsStatus(), "no exception")
    }
    Kill copy, stream
    Do ##class(%File).RemoveDirectoryTree(folder)
    Do $$$AssertNotTrue(##class(%File).DirectoryExists(folder), "the temporary folder is removed")
}

/// A context that cannot be loaded (the dataset has no manifest) is answered internal by the router, for any area that loads a full
/// context. The status call holds the recorded context only, so it still answers, with the recorded dataset and as-of date.
Method TestAContextThatCannotBeLoadedIsAnsweredInternalExceptForTheStatusCall()
{
    Set ^OcuDocket.Config("dataset") = "no-such-dataset-zz"
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/status", "GET", .httpStatus, .contentType)
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), "200", "the status call answers 200: " _ httpStatus)
    Set answer = {}.%FromJSON(body)
    Do $$$AssertEquals(answer.dataset, "no-such-dataset-zz", "with the recorded dataset")
    Do $$$AssertEquals(answer.asOf, ##class(OcuDocket.Core.Config).AsOf(), "and the recorded as-of date")
    Do $$$AssertEquals(answer.data.%Size(), 8, "and the eight fields of its payload")
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/" _ ..#Prefix _ "/same", "GET", .httpStatus, .contentType)
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), "500", "another area's status is 500: " _ httpStatus)
    Do $$$AssertEquals(body, {"code":"internal", "message":"OcuDocket could not load or do that."}.%ToJSON(), "the body is exactly the internal answer")
    Set thrownCode = ""
    Try {
        Set context = ##class(OcuDocket.Api.Area).Context()
    } Catch exception {
        Set thrownCode = exception.Code
    }
    Do $$$AssertEquals(thrownCode, "internal", "a direct call of Area.Context() throws the internal error")
}

/// The recorded context holds the recorded dataset and as-of date, no horizon, no settings and the state version, while a full
/// load of the same dataset fails.
Method TestARecordedContextHoldsOnlyWhatTheInstallRecorded()
{
    Set ^OcuDocket.Config("dataset") = "no-such-dataset-zz"
    Set ^OcuDocket.Config("asOf") = "2030-01-02"
    Set context = ##class(OcuDocket.Core.Context).Recorded()
    Do $$$AssertEquals(context.Dataset, "no-such-dataset-zz", "the recorded dataset")
    Do $$$AssertEquals(context.AsOf, "2030-01-02", "the recorded as-of date")
    Do $$$AssertEquals(context.Horizon, "", "no horizon")
    Do $$$AssertEquals(context.Settings.%ToJSON(), "{}", "no settings")
    Do $$$AssertEquals(context.StateVersion, ##class(OcuDocket.Core.StateVersion).Current(), "and the state version")
    Do $$$AssertStatusNotOK(##class(OcuDocket.Core.Context).Load(.loaded), "a full load of the same dataset fails")
}

/// The router itself, not the area, answers internal when the context cannot be loaded. A route that never asks for the
/// context (it writes its own answer) is still refused, so it fails if the router's check of the load is missing; the first
/// call, with a loadable dataset, shows that this route does answer when it runs.
Method TestTheRouterRefusesARouteThatNeverAsksForTheContextWhenTheLoadFails()
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/" _ ..#Prefix _ "/plain", "GET", .httpStatus, .contentType)
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), "200", "with a loadable dataset the route answers: " _ httpStatus)
    Do $$$AssertEquals(body, {"plain":1}.%ToJSON(), "with its own body")
    Set ^OcuDocket.Config("dataset") = "no-such-dataset-zz"
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/" _ ..#Prefix _ "/plain", "GET", .httpStatus, .contentType)
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), "500", "with an unreadable manifest the status is 500: " _ httpStatus)
    Do $$$AssertEquals(body, {"code":"internal", "message":"OcuDocket could not load or do that."}.%ToJSON(), "and the body is exactly the internal answer, not the route's")
}

/// Through the router the area reads the one context of the request twice and gets the same object; called directly, outside
/// a request, each call loads its own, which nothing keeps.
Method TestOneContextForTheWholeRequest()
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/" _ ..#Prefix _ "/same", "GET", .httpStatus, .contentType)
    Set answer = {}.%FromJSON(body)
    Do $$$AssertEquals(answer.data.same, 1, "both reads are the same object")
    Do $$$AssertEquals(answer.asOf, answer.data.asOf, "the envelope's asOf is the context's")
    Do $$$AssertEquals(answer.asOf, ##class(OcuDocket.Core.Config).AsOf(), "which is the as-of date")
    Set direct = ##class(OcuDocket.Test.Api.Capture).Call(..#AreaClass, "Same", .httpStatus, .contentType)
    Set answer = {}.%FromJSON(direct)
    Do $$$AssertEquals(answer.data.same, 0, "outside a request each call loads its own context")
}

/// The clock moves a day. The envelope's as-of date and a figure computed from the dataset at the context's as-of date stay
/// the same, and the status call's server time moves, which is the positive control.
Method TestAClockThatMovesADayMovesNeitherTheAsOfDateNorAFigure()
{
    Set statusBefore = {}.%FromJSON(##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/status", "GET", .httpStatus, .contentType))
    Set figureBefore = {}.%FromJSON(##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/" _ ..#Prefix _ "/arrivals", "GET", .httpStatus, .contentType))
    Set ^OcuDocket.Clock("testOffset") = 86400
    Set statusAfter = {}.%FromJSON(##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/status", "GET", .httpStatus, .contentType))
    Set figureAfter = {}.%FromJSON(##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/" _ ..#Prefix _ "/arrivals", "GET", .httpStatus, .contentType))
    Kill ^OcuDocket.Clock("testOffset")
    Set moved = ##class(OcuDocket.Test.Core.ClockTest).SecondsOf(statusAfter.data.serverTime) - ##class(OcuDocket.Test.Core.ClockTest).SecondsOf(statusBefore.data.serverTime)
    Do $$$AssertTrue(moved >= 86399, "the server time moved by at least 86,399 s: " _ moved)
    Do $$$AssertEquals(statusAfter.asOf, statusBefore.asOf, "the status envelope's as-of date is the same")
    Do $$$AssertEquals(figureAfter.asOf, figureBefore.asOf, "the figure's envelope as-of date is the same")
    Do $$$AssertEquals(figureAfter.asOf, ##class(OcuDocket.Core.Config).AsOf(), "and is the as-of date")
    Do $$$AssertTrue(figureBefore.data.count > 0, "the figure was computed and counts shipments: " _ figureBefore.data.count)
    Do $$$AssertEquals(figureAfter.data.count, figureBefore.data.count, "and is the same")
}


/// Plain() is the four fields as plain data, with the settings as an object of uid to text, and an empty object while none is loaded.
Method TestPlainHoldsTheFourFieldsAsPlainData()
{
    Set context = ##class(OcuDocket.Core.Context).%New()
    Set context.Dataset = "probe"
    Set context.AsOf = "2026-12-11"
    Set context.Horizon = "2027-01-31"
    Set context.Settings = {"minimum-days":"21"}
    Set plain = context.Plain()
    Do $$$AssertEquals(plain.dataset, "probe", "the dataset")
    Do $$$AssertEquals(plain.asOf, "2026-12-11", "the as-of date")
    Do $$$AssertEquals(plain.horizon, "2027-01-31", "the horizon")
    Do $$$AssertEquals(plain.settings."minimum-days", "21", "a setting, by its uid")
    Do $$$AssertEquals(plain.%GetTypeOf("settings"), "object", "the settings are an object")
    Do $$$AssertEquals(plain.%ToJSON(), "{""dataset"":""probe"",""asOf"":""2026-12-11"",""horizon"":""2027-01-31"",""settings"":{""minimum-days"":""21""}}", "in this order")
    Set empty = ##class(OcuDocket.Core.Context).%New().Plain()
    Do $$$AssertEquals(empty.settings.%ToJSON(), "{}", "an empty context has an empty object of settings")
}

}
