/// The dispatch class of the /ocudocket/api application. Sign-in, refresh and sign-out are the platform's own calls and are
/// answered before this class runs. Every other call under /v1/ is forwarded to the area whose prefix matches
/// (OcuDocket.Api.Area); anything no area serves is answered not-found through the error writer. There is no server session.
Class OcuDocket.Api.Router Extends %CSP.REST
{

Parameter UseSession = 0;

Parameter CONTENTTYPE = "application/json";

Parameter CHARSET = "utf-8";

Parameter HandleCorsRequest = 0;

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
</Routes>
}

/// Forwards the call to its area with the rest of the path, and answers for it when it fails. Every call is answered
/// here, so no route of this class is ever run. One context is loaded for the call, after its area is found, and held in
/// the %ocuContext variable for the length of the call (OcuDocket.Api.Area.Context); a context that cannot be loaded answers
/// internal. An area whose FullContext parameter is 0 (the status area) holds the recorded context instead
/// (OcuDocket.Core.Context.Recorded), which queries no table and, once an install recorded the as-of date, reads no manifest, and
/// so cannot fail.
ClassMethod OnPreDispatch(pUrl As %String, pMethod As %String, ByRef pContinue As %Boolean) As %Status
{
    Set pContinue = 0
    Set area = ##class(OcuDocket.Api.Area).Resolve(pUrl, .remainder)
    If area = "" Quit ##class(OcuDocket.Api.ErrorWriter).Write("not-found")
    New %ocuContext
    If $Parameter(area, "FullContext") '= 0 {
        Set loaded = ##class(OcuDocket.Core.Context).Load(.context)
        If $$$ISERR(loaded) Quit ##class(OcuDocket.Api.ErrorWriter).Write("internal")
    } Else {
        Set context = ##class(OcuDocket.Core.Context).Recorded()
    }
    Set %ocuContext = context
    Set code = ""
    Try {
        Set status = $ClassMethod(area, "DispatchRequest", remainder, pMethod)
        If $$$ISERR(status) {
            Set code = ##class(OcuDocket.Api.CodedError).CodeOf(status)
            If code = "" Set code = "internal"
        }
    } Catch exception {
        Set code = "internal"
        If exception.%IsA("OcuDocket.Api.CodedError") && (exception.Code '= "") Set code = exception.Code
    }
    If code '= "" Quit ##class(OcuDocket.Api.ErrorWriter).Write(code)
    Quit $$$OK
}

/// A status the platform reports for this class is answered through the error writer.
ClassMethod ReportHttpStatusCode(pHttpStatus, pSC As %Status = {$$$OK}) As %Status
{
    Quit ##class(OcuDocket.Api.ErrorWriter).WriteForHttpStatus(pHttpStatus)
}

ClassMethod Http405(pSupportedVerbs As %String = "") As %Status
{
    Quit ##class(OcuDocket.Api.ErrorWriter).WriteForHttpStatus(405)
}

}
