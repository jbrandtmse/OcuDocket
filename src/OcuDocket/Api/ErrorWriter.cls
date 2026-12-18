/// The one writer of an error answer: the HTTP status the code lists, and the body {code, message} with the message
/// rendered from the catalog. The message is the catalog entry common.error.<code> (MessageKey), except for changes-stopped on an
/// instance with no saved copy (an IPM install, which has no reset): its message is common.stopped.no-reset, which names no reset.
/// No raw error, stack, status text or class name is ever written.
Class OcuDocket.Api.ErrorWriter Extends %RegisteredObject
{

/// The HTTP status of each code in contract/codes.json. ci/contract.py check fails when the two differ.
XData Codes [ MimeType = application/json ]
{
    {
        "not-found": 404,
        "not-open": 409,
        "changes-stopped": 409,
        "not-ready": 409,
        "unknown-part": 404,
        "invalid-date": 400,
        "invalid-minimum-days": 400,
        "not-built": 501,
        "internal": 500,
        "no-outcome": 503,
        "invalid-request": 400
    }
}

/// The body of the internal answer when the catalog cannot be read.
Parameter FallbackBody = "{""code"":""internal"",""message"":""OcuDocket could not load or do that.""}";

/// The class that tells whether the instance has a saved copy (its CapturedAt method).
Parameter SavedCopyClass = "OcuDocket.Core.SavedCopy";

/// The catalog key of the message for the code: common.error.<code>, except common.stopped.no-reset for changes-stopped when the
/// instance has no saved copy (no capture time), because only a saved copy gives a reset.
ClassMethod MessageKey(code As %String) As %String
{
    If (code = "changes-stopped") && ($ClassMethod(..#SavedCopyClass, "CapturedAt") = "") Quit "common.stopped.no-reset"
    Quit "common.error." _ code
}

/// Answers with the code: its status, JSON, and {code, message}. An unknown code, or a failure while the body is made,
/// answers internal.
ClassMethod Write(code As %String = "internal") As %Status
{
    Set body = "", status = 0
    Try {
        Set status = ..StatusOf(code)
    } Catch {
        Set status = 0
    }
    If status = 0 {
        Set code = "internal", status = 500
    }
    Try {
        Set body = {"code":(code), "message":(##class(OcuDocket.Text.Renderer).Render(..MessageKey(code)))}.%ToJSON()
    } Catch {
        Set body = ""
    }
    If body = "" {
        Set status = 500, body = ..#FallbackBody
    }
    Set %response.Status = $Case(status, 400: "400 Bad Request", 404: "404 Not Found", 409: "409 Conflict", 501: "501 Not Implemented", 503: "503 Service Unavailable", : "500 Internal Server Error")
    Set %response.ContentType = "application/json"
    Write body
    Quit $$$OK
}

/// Answers a status the platform reports: 404 and 405 are not-found, anything else is internal.
ClassMethod WriteForHttpStatus(httpStatus As %String) As %Status
{
    Quit ..Write($Case($Extract(httpStatus, 1, 3), 404: "not-found", 405: "not-found", : "internal"))
}

/// The HTTP status the list gives the code, or 0 for a code it does not hold.
ClassMethod StatusOf(code As %String) As %Integer
{
    Set xdata = ##class(%Dictionary.CompiledXData).%OpenId($ClassName() _ "||Codes")
    If '$IsObject(xdata) Quit 0
    Set codes = {}.%FromJSON(xdata.Data)
    Quit $Select(codes.%IsDefined(code): codes.%Get(code), 1: 0)
}

}
