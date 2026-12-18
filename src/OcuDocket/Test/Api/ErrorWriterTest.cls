/// Pins OcuDocket.Api.ErrorWriter: for each listed code the HTTP status, JSON, and exactly {code, message} with the
/// catalog's message of the writer's MessageKey (so the instance's own saved copy, which picks the changes-stopped sentence,
/// does not decide the result; StoppedTextTest pins that pick); an unlisted code answers internal; a platform status maps to not-found or internal; a code table
/// that cannot be read answers internal; and the fixed fallback body is the internal message.
Class OcuDocket.Test.Api.ErrorWriterTest Extends %UnitTest.TestCase
{

XData WriterSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Api.ErrorWriter
    {
    XData Codes [ MimeType = application/json ]
    {
        {
            "test-no-entry": 409,
            "internal": 500
        }
    }
    }
}

XData ThrowingWriterSource [ MimeType = text/plain ]
{
    Class @NAME@ Extends OcuDocket.Api.ErrorWriter
    {
    ClassMethod StatusOf(code As %String) As %Integer
    {
        Throw ##class(%Exception.General).%New("OcuDocket.Test", 5001, , "the code table cannot be read")
    }
    }
}

Parameter TestClass = "OcuDocket.Test.Api.ProbeWriter";

Parameter ThrowingClass = "OcuDocket.Test.Api.ProbeWriterThrows";

Method OnAfterAllTests() As %Status
{
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#TestClass)
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#ThrowingClass)
    Quit $$$OK
}

Method TestEachListedCode()
{
    Set expected = {"not-found":404, "not-open":409, "changes-stopped":409, "not-ready":409, "unknown-part":404, "invalid-date":400, "invalid-minimum-days":400, "not-built":501, "internal":500, "no-outcome":503, "invalid-request":400}
    Set iterator = expected.%GetIterator()
    While iterator.%GetNext(.code, .status) {
        Set body = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.ErrorWriter", "Write", .httpStatus, .contentType, code)
        Do $$$AssertEquals(body, {"code":(code), "message":(##class(OcuDocket.Text.Renderer).Render(##class(OcuDocket.Api.ErrorWriter).MessageKey(code)))}.%ToJSON(), code _ ": exactly code and message")
        Do $$$AssertEquals($Extract(httpStatus, 1, 3), status, code _ ": the status is " _ status _ ": " _ httpStatus)
        Do $$$AssertEquals(contentType, "application/json", code _ ": JSON")
    }
}

/// The two codes of Story 9.1 answer their fixed public wording, word for word (TestEachListedCode compares with the catalog).
Method TestTheNoOutcomeAndInvalidRequestAnswersCarryTheirFixedWording()
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.ErrorWriter", "Write", .httpStatus, .contentType, "no-outcome")
    Do $$$AssertEquals(httpStatus, "503 Service Unavailable", "no-outcome: the full status line")
    Do $$$AssertEquals(body, {"code":"no-outcome", "message":"Not known yet. The action has not finished, and it may still be applied."}.%ToJSON(), "no-outcome: the not-known-yet message")
    Set body = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.ErrorWriter", "Write", .httpStatus, .contentType, "invalid-request")
    Do $$$AssertEquals(httpStatus, "400 Bad Request", "invalid-request: the full status line")
    Do $$$AssertEquals(body, {"code":"invalid-request", "message":"OcuDocket cannot read that request. Its fields do not match the published contract."}.%ToJSON(), "invalid-request: its fixed wording")
}

Method TestAnUnlistedCodeAnswersInternal()
{
    Set body = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.ErrorWriter", "Write", .httpStatus, .contentType, "no-such-code")
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), "500", "the status is 500")
    Do $$$AssertEquals(body, {"code":"internal", "message":"OcuDocket could not load or do that."}.%ToJSON(), "the body is the internal answer")
}

Method TestAPlatformStatusMapsToACode()
{
    For httpStatus = 404, 405 {
        Set body = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.ErrorWriter", "WriteForHttpStatus", .status, .contentType, httpStatus)
        Do $$$AssertEquals($Extract(status, 1, 3), "404", httpStatus _ " is answered as 404")
        Do $$$AssertEquals({}.%FromJSON(body).code, "not-found", httpStatus _ " is not-found")
    }
    For httpStatus = 403, 500 {
        Set body = ##class(OcuDocket.Test.Api.Capture).Call("OcuDocket.Api.ErrorWriter", "WriteForHttpStatus", .status, .contentType, httpStatus)
        Do $$$AssertEquals($Extract(status, 1, 3), "500", httpStatus _ " is answered as 500")
        Do $$$AssertEquals({}.%FromJSON(body).code, "internal", httpStatus _ " is internal")
    }
}

Method TestACodeWithNoCatalogEntryAnswersTheFixedInternalBody()
{
    Set status = ##class(OcuDocket.Test.Core.ClassFixture).Create(..#TestClass, ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "WriterSource", ..#TestClass, ""))
    Do $$$AssertStatusOK(status, "a writer with a code that has no catalog entry compiles")
    Do $$$AssertEquals($ClassMethod(..#TestClass, "StatusOf", "test-no-entry"), 409, "the code is listed")
    Set body = ##class(OcuDocket.Test.Api.Capture).Call(..#TestClass, "Write", .httpStatus, .contentType, "test-no-entry")
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), "500", "the status is 500")
    Do $$$AssertEquals(body, ##class(OcuDocket.Api.ErrorWriter).#FallbackBody, "the body is the fixed internal body")
    Do $$$AssertEquals(contentType, "application/json", "JSON")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#TestClass)
}

Method TestACodeTableThatCannotBeReadAnswersInternal()
{
    Set status = ##class(OcuDocket.Test.Core.ClassFixture).Create(..#ThrowingClass, ##class(OcuDocket.Test.Core.ClassFixture).Source($ClassName(), "ThrowingWriterSource", ..#ThrowingClass, ""))
    Do $$$AssertStatusOK(status, "a writer whose code table cannot be read compiles")
    Set body = ##class(OcuDocket.Test.Api.Capture).Call(..#ThrowingClass, "Write", .httpStatus, .contentType, "not-found")
    Do $$$AssertEquals($Extract(httpStatus, 1, 3), "500", "the status is 500, not the listed 404")
    Do $$$AssertEquals(body, {"code":"internal", "message":(##class(OcuDocket.Text.Renderer).Render("common.error.internal"))}.%ToJSON(), "the body is the internal answer")
    Do ##class(OcuDocket.Test.Core.ClassFixture).Remove(..#ThrowingClass)
}

Method TestTheFallbackBodyIsTheInternalAnswer()
{
    Do $$$AssertEquals(##class(OcuDocket.Api.ErrorWriter).#FallbackBody, {"code":"internal", "message":(##class(OcuDocket.Text.Renderer).Render("common.error.internal"))}.%ToJSON(), "the fixed text equals the catalog's")
}

}
