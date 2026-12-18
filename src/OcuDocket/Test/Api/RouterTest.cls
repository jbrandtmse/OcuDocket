/// Pins OcuDocket.Api.Router: no server session, JSON in UTF-8, no static route, a call forwarded to the status area that
/// answers the enveloped payload, a path no area serves answered not-found, and a failure while the answer is built
/// answered internal with no raw text. The answers are captured with a %request and a %response of the call's own. The
/// install-time record ^OcuDocket.Config is put back as it was after each test.
Class OcuDocket.Test.Api.RouterTest Extends %UnitTest.TestCase
{

Method OnBeforeOneTest(testname As %String) As %Status
{
    Kill ^||OcuDocketSaved
    Merge ^||OcuDocketSaved = ^OcuDocket.Config
    Quit $$$OK
}

Method OnAfterOneTest(testname As %String) As %Status
{
    Kill ^OcuDocket.Config
    Merge ^OcuDocket.Config = ^||OcuDocketSaved
    Kill ^||OcuDocketSaved
    Quit $$$OK
}

Method TestParameters()
{
    Do $$$AssertEquals($Parameter("OcuDocket.Api.Router", "UseSession"), 0, "no server session")
    Do $$$AssertEquals($Parameter("OcuDocket.Api.Router", "CONTENTTYPE"), "application/json", "JSON")
    Do $$$AssertEquals($Parameter("OcuDocket.Api.Router", "CHARSET"), "utf-8", "UTF-8")
    Do $$$AssertEquals($Parameter("OcuDocket.Api.Router", "HandleCorsRequest"), 0, "no CORS")
}

Method TestThereIsNoStaticRoute()
{
    Set stream = ##class(%Dictionary.XDataDefinition).%OpenId("OcuDocket.Api.Router||UrlMap").Data
    Set text = stream.Read(stream.Size)
    Do $$$AssertEquals($Length(text, "<Route "), 1, "the router holds no route: areas are found by prefix")
}

Method TestTheStatusCallIsForwardedToItsArea()
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/status", "GET", .httpStatus, .contentType)
    Do $$$AssertNotEquals($Extract(httpStatus, 1, 3), "500", "the status is not an error: " _ httpStatus)
    Set answer = {}.%FromJSON(body)
    Do $$$AssertEquals(answer.asOf, ##class(OcuDocket.Core.Config).AsOf(), "the body is the envelope: asOf")
    Do $$$AssertEquals(answer.data.stateVersion, answer.stateVersion, "and its data is the status payload")
    Do $$$AssertTrue(answer.data.serverTime ? 4N1"-"2N1"-"2N1"T"2N1":"2N1":"2N1"Z", "with a server time")
}

Method TestAPathNoAreaServesIsNotFound()
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/no-such-area", "GET", .httpStatus, .contentType)
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), "404", "the status is 404")
    Do $$$AssertEquals(body, {"code":"not-found", "message":"OcuDocket has no such call or item."}.%ToJSON(), "the body is exactly the not-found answer")
}

/// A failure the platform reports for the router itself (Page calls Http500 when the dispatch returns an error status) is
/// answered internal, with none of the error's own text.
Method TestAFailureOfTheRouterItselfIsAnsweredInternal()
{
    Set marker = "MARKER-" _ $Job
    Set error = ##class(%Exception.General).%New("OcuDocket.Test", 5001, , marker)
    Set body = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.Router", "Http500", .httpStatus, .contentType, error)
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), "500", "the status is 500: " _ httpStatus)
    Do $$$AssertEquals(body, {"code":"internal", "message":"OcuDocket could not load or do that."}.%ToJSON(), "the body is exactly the internal answer")
    Do $$$AssertTrue(body '[ marker, "and holds none of the error's text")
}

/// A failure while the answer is built: an as-of record that is not a date, so the envelope's display text cannot be made.
/// The answer is internal and holds no raw error.
Method TestAFailureWhileTheAnswerIsBuiltIsInternal()
{
    Set ^OcuDocket.Config("asOf") = "not-a-date"
    Set body = ##class(OcuDocket.Test.Api.Capture).Dispatch("/v1/status", "GET", .httpStatus, .contentType)
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), "500", "the status is 500: " _ httpStatus)
    Do $$$AssertEquals(body, {"code":"internal", "message":"OcuDocket could not load or do that."}.%ToJSON(), "and the body is exactly the internal answer")
}

}
