/// Pins the router's forwarding by prefix and the error answers, with areas created at run time: OcuDocket.Test.Api.ProbeArea
/// (prefix test-probe: GET /echo replies, GET /boom throws, GET /refuse throws not-open, GET /odd throws an unlisted code,
/// GET /blank throws a coded error with no code) is made before the tests and deleted after them, and two more areas (one
/// whose prefix nests under it) are made and deleted inside the tests that need them; the area of a step that is off is
/// neither forwarded to nor a feature. The answers are
/// captured with a %request and a %response of the call's own. The install-time record ^OcuDocket.Config and the instance's
/// state ^OcuDocket.State are put back as they were after each test.
Class OcuDocket.Test.Api.AreaTest Extends %UnitTest.TestCase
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
      <Route Url="/echo" Method="GET" Call="Echo"/>
      <Route Url="/boom" Method="GET" Call="Boom"/>
      <Route Url="/refuse" Method="GET" Call="Refuse"/>
      <Route Url="/odd" Method="GET" Call="Odd"/>
      <Route Url="/blank" Method="GET" Call="Blank"/>
      <Route Url="/move" Method="GET" Call="Move"/>
    </Routes>
    }
    ClassMethod Move() As %Status
    {
        Do ##class(OcuDocket.Store.State).Moved()
        Quit ..Reply({"moved":1})
    }
    ClassMethod Echo() As %Status
    {
        Quit ..Reply({"remainder":"/echo"})
    }
    ClassMethod Boom() As %Status
    {
        Set x = 1 / 0
        Quit $$$OK
    }
    ClassMethod Refuse() As %Status
    {
        Throw ##class(OcuDocket.Api.CodedError).%New("not-open")
    }
    ClassMethod Odd() As %Status
    {
        Throw ##class(OcuDocket.Api.CodedError).%New("no-such-code")
    }
    ClassMethod Blank() As %Status
    {
        Throw ##class(OcuDocket.Api.CodedError).%New("")
    }
    }
}

Parameter ProbeClass = "OcuDocket.Test.Api.ProbeArea";

Parameter DeepClass = "OcuDocket.Test.Api.ProbeAreaDeep";

Method OnBeforeAllTests() As %Status
{
    Set status = ##class(OcuDocket.Test.Core.ClassFixture).Create(..#ProbeClass, ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "AreaSource", ..#ProbeClass, "test-probe"))
    Do $$$AssertStatusOK(status, "the probe area compiles")
    Quit $$$OK
}

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#ProbeClass)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove("OcuDocket.Test.Api.ProbeAreaGone")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#DeepClass)
    Quit $$$OK
}

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketSaved, ^||OcuDocketStateSaved
    Merge ^||OcuDocketSaved = ^OcuDocket.Config
    Merge ^||OcuDocketStateSaved = ^OcuDocket.State
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Config, ^OcuDocket.State
    Merge ^OcuDocket.Config = ^||OcuDocketSaved
    Merge ^OcuDocket.State = ^||OcuDocketStateSaved
    Kill ^||OcuDocketSaved, ^||OcuDocketStateSaved
    Quit $$$OK
}

/// Asserts that the body is exactly the error shape of the code, with the catalog's message, and holds no raw error text.
Method AssertErrorAnswer(body As %String, httpStatus As %String, contentType As %String, code As %String, status As %Integer, label As %String)
{
    Set expected = {"code":(code), "message":(##class(OcuDocket.Text.Renderer).Render("common.error." _ code))}.%ToJSON()
    Do $$$AssertEquals(body, expected, label _ ": the body is exactly {code, message}")
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), status, label _ ": the HTTP status is " _ status _ ": " _ httpStatus)
    Do $$$AssertEquals(contentType, "application/json", label _ ": the content type is JSON")
    For word = "ERROR", "#", "<", "OcuDocket.", "ProbeArea", "^" {
        Do $$$AssertTrue(body '[ word, label _ ": the body holds no " _ word)
    }
}

Method TestResolveMatchesWholeSegmentsByLongestPrefix()
{
    Set class = ##class(OcuDocket.Api.Area).Resolve("/v1/test-probe/echo", .remainder)
    Do $$$AssertEquals(class, ..#ProbeClass, "the prefix names the probe area")
    Do $$$AssertEquals(remainder, "/echo", "with the rest of the path")
    Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/v1/test-probe", .remainder), ..#ProbeClass, "the prefix alone names it")
    Do $$$AssertEquals(remainder, "/", "with / as the rest")
    Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/v1/status/x", .remainder), "OcuDocket.Api.Status", "the status area serves its prefix")
    Do $$$AssertEquals(remainder, "/x", "with the rest")
    Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/v1/test-probex/echo", .remainder), "", "a prefix is matched in whole segments")
    Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/v1/no-such-area", .remainder), "", "no area serves an unknown prefix")
    Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/v1", .remainder), "", "/v1 is served by no area")
    Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/v1/", .remainder), "", "nor is /v1/")
    Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/test-probe/echo", .remainder), "", "nor a path outside /v1/")
    Set status = ##class(OcuDocket.Test.Core.ClassFixture).Create(..#DeepClass, ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "AreaSource", ..#DeepClass, "test-probe/deep"))
    Do $$$AssertStatusOK(status, "an area whose prefix nests under the probe's compiles")
    Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/v1/test-probe/deep/echo", .remainder), ..#DeepClass, "the longer prefix wins")
    Do $$$AssertEquals(remainder, "/echo", "with the rest after the longer prefix")
    Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/v1/test-probe/echo", .remainder), ..#ProbeClass, "the shorter prefix keeps its other paths")
    Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/v1/test-probe/deeper", .remainder), ..#ProbeClass, "a nested prefix is matched in whole segments too")
    Do $$$AssertEquals(remainder, "/deeper", "with the rest after the shorter prefix")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#DeepClass)
}

Method TestACallIsForwardedByPrefixAndAnswersAnEnvelope()
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/test-probe/echo", "GET", .httpStatus, .contentType)
    Do $$$AssertNotEquals($Extract(httpStatus, 1, 3), "500", "the status is not an error: " _ httpStatus)
    Set answer = {}.%FromJSON(body)
    Do $$$AssertEquals(answer.data.remainder, "/echo", "the area answered")
    Do $$$AssertEquals(answer.asOf, ##class(OcuDocket.Core.Config).AsOf(), "inside the envelope")
    Do $$$AssertTrue(answer.%IsDefined("asOfText"), "with its display text")
}

/// A route that moves the state version while it builds its payload still answers the version from before it ran: the context
/// is made first and holds the version. The instance's state ^OcuDocket.State is put back after the test (OnAfterOneTest).
Method TestTheEnvelopeSaysTheVersionFromBeforeTheRouteRan()
{
    Set before = ##class(OcuDocket.Core.StateVersion).Current()
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/test-probe/move", "GET", .httpStatus, .contentType)
    Set after = ##class(OcuDocket.Core.StateVersion).Current()
    Set answer = {}.%FromJSON(body)
    Do $$$AssertNotEquals(after, before, "the route moved the state version")
    Do $$$AssertEquals(answer.stateVersion, before, "the envelope says the version from before the route ran")
}

Method TestFeaturesListTheAreaWhileItExists()
{
    Set features = ##class(OcuDocket.Api.Status).Get().features
    Set listed = ""
    Set iterator = features.%GetIterator()
    While iterator.%GetNext(.index, .value) {
        Set listed = listed _ "," _ value
    }
    Do $$$AssertTrue(listed [ ",test-probe", "the probe area is a feature: " _ listed)
    Do $$$AssertTrue(listed [ ",status", "and so is the status area")
    Set name = "OcuDocket.Test.Api.ProbeAreaGone"
    Set status = ##class(OcuDocket.Test.Core.ClassFixture).Create(name, ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "AreaSource", name, "test-gone"))
    Do $$$AssertStatusOK(status, "a second area compiles")
    Do $$$AssertTrue(##class(OcuDocket.Api.Status).Get().features.%ToJSON() [ "test-gone", "and is listed at once, with no list edited")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(name)
    Do $$$AssertTrue(##class(OcuDocket.Api.Status).Get().features.%ToJSON() '[ "test-gone", "and is not listed after it is deleted")
}

Method TestAnAreaWhoseStepIsOffIsNeitherForwardedNorListed()
{
    Set name = "OcuDocket.Test.Api.ProbeAreaGone"
    Set status = ##class(OcuDocket.Test.Core.ClassFixture).Create(name, ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "AreaSource", name, "test-off", "back-test"))
    Do $$$AssertStatusOK(status, "an area of a step that is off compiles")
    Set ^OcuDocket.Config("steps") = "0"
    Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/v1/test-off/echo", .remainder), "", "no area serves its prefix")
    Do $$$AssertTrue(##class(OcuDocket.Api.Status).Get().features.%ToJSON() '[ "test-off", "and it is not a feature")
    Set ^OcuDocket.Config("steps") = "0 back-test"
    Do $$$AssertEquals(##class(OcuDocket.Api.Area).Resolve("/v1/test-off/echo", .remainder), name, "with its step recorded as on, the area serves its prefix")
    Do $$$AssertTrue(##class(OcuDocket.Api.Status).Get().features.%ToJSON() [ "test-off", "and it is a feature")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(name)
}

Method TestAnExceptionInARouteAnswersInternal()
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/test-probe/boom", "GET", .httpStatus, .contentType)
    Do ..AssertErrorAnswer(body, httpStatus, contentType, "internal", 500, "boom")
}

Method TestACodedRefusalAnswersItsCode()
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/test-probe/refuse", "GET", .httpStatus, .contentType)
    Do ..AssertErrorAnswer(body, httpStatus, contentType, "not-open", 409, "refuse")
}

Method TestACodedErrorWithNoCodeAnswersInternal()
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/test-probe/blank", "GET", .httpStatus, .contentType)
    Do ..AssertErrorAnswer(body, httpStatus, contentType, "internal", 500, "blank")
}

/// An answer longer than the longest string is written whole (AD-14: every row, no paging).
Method TestAReplyLongerThanTheLongestStringIsWrittenWhole()
{
    Set rows = [], row = $Translate($Justify("", 100), " ", "x")
    For i = 1:1:(($SYSTEM.SYS.MaxLocalLength() \ 100) + 1000) {
        Do rows.%Push(row)
    }
    Set path = ##class(%File).TempFilename("json"), old = $IO, status = "", thrown = ""
    Open path:"NWS":5
    If '$Test {
        Do $$$AssertTrue(0, "the capture file opened")
        Quit
    }
    Use path
    Try {
        Set status = ##class(OcuDocket.Api.Area).Reply(rows)
    } Catch exception {
        Set thrown = exception
    }
    Use old
    Close path
    Set size = ##class(%File).GetFileSize(path)
    Do ##class(%File).Delete(path)
    Do $$$AssertTrue('$IsObject(thrown), "Reply does not fail")
    Do $$$AssertStatusOK(status, "and returns OK")
    Do $$$AssertTrue(size > $SYSTEM.SYS.MaxLocalLength(), "the whole envelope is written: " _ size _ " bytes")
}

Method TestAnUnlistedCodeAnswersInternal()
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/test-probe/odd", "GET", .httpStatus, .contentType)
    Do ..AssertErrorAnswer(body, httpStatus, contentType, "internal", 500, "odd")
}

Method TestAPathOrMethodNoAreaServesAnswersNotFound()
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1", "GET", .httpStatus, .contentType)
    Do ..AssertErrorAnswer(body, httpStatus, contentType, "not-found", 404, "/v1")
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/no-such-area", "GET", .httpStatus, .contentType)
    Do ..AssertErrorAnswer(body, httpStatus, contentType, "not-found", 404, "/v1/no-such-area")
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/status", "POST", .httpStatus, .contentType)
    Do ..AssertErrorAnswer(body, httpStatus, contentType, "not-found", 404, "POST /v1/status")
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/test-probe/no-such-route", "GET", .httpStatus, .contentType)
    Do ..AssertErrorAnswer(body, httpStatus, contentType, "not-found", 404, "a route the area lacks")
}

}
