/// The base of an area of the API. A subclass declares its Prefix and its UrlMap; the router finds it by subclass query and
/// forwards every call under /v1/<Prefix> to it, so no list is edited when an area is added. An exception inside a
/// route answers internal, and a CodedError answers its code, through the error writer.
Class OcuDocket.Api.Area Extends %CSP.REST [ Abstract ]
{

Parameter UseSession = 0;

Parameter CONTENTTYPE = "application/json";

Parameter CHARSET = "utf-8";

Parameter HandleCorsRequest = 0;

/// The first path segments under /v1/ that this area serves.
Parameter Prefix As STRING;

/// The step that switches this area on (OcuDocket.Core.Config.StepNames). An area with no step is off: the router and the
/// features do not see it.
Parameter Step As STRING;

/// Whether the router loads the full context for this area (the manifest and the settings, which can fail) or holds only what
/// the install recorded (OcuDocket.Core.Context.Recorded, which cannot fail). Only 0 holds the recorded context; any other value,
/// an empty one included, loads the full context. Only the status area sets it to 0.
Parameter FullContext As BOOLEAN = 1;

/// The context of this request: the one the router loaded (the %ocuContext variable it holds for the request), else a fresh
/// one made for this call, which is never kept after the call (a direct call, as a test makes it): the recorded context when the
/// calling class's FullContext is 0, else a full load. A context that cannot be loaded answers internal.
ClassMethod Context() As OcuDocket.Core.Context
{
    If $IsObject($Get(%ocuContext)) Quit %ocuContext
    If ..#FullContext = 0 Quit ##class(OcuDocket.Core.Context).Recorded()
    Set sc = ##class(OcuDocket.Core.Context).Load(.context)
    If $$$ISERR(sc) Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    Quit context
}

/// Writes the envelope around the payload, once, after the payload is complete. The envelope takes its as-of date, dataset and
/// state version from the request's context, so the version is the one from before the route ran. The JSON goes straight to the current device, so an answer longer than the longest string is
/// written whole.
ClassMethod Reply(data As %DynamicAbstractObject) As %Status
{
    Set envelope = ##class(OcuDocket.Api.Envelope).Wrap(data, ..Context())
    Do envelope.%ToJSON()
    Quit $$$OK
}

/// The class that tells whether the instance is ready (its IsReady method): the one ready check.
Parameter SavedCopyClass = "OcuDocket.Core.SavedCopy";

/// The refusal that every press entry (an Approve, a Confirm and a change of the minimum days) makes right after changes-stopped
/// and before any other check: not-ready while the instance is not ready (SavedCopyClass, IsReady), else OK. A press that is not
/// ready writes no press record and sends no command.
ClassMethod NotReady() As %Status
{
    If '$ClassMethod(..#SavedCopyClass, "IsReady") Quit ##class(OcuDocket.Api.CodedError).%New("not-ready").AsStatus()
    Quit $$$OK
}

/// The body of the request as a JSON object. A body that is missing, is not JSON or is not an object answers invalid-request: the
/// status is the coded refusal, and body is empty. An area that takes a POST reads its body here and checks its keys itself.
ClassMethod Body(Output body As %DynamicObject) As %Status
{
    Set body = ""
    Try {
        Set content = %request.Content
        If $IsObject(content) && (content.Size > 0) {
            Do content.Rewind()
            Set parsed = {}.%FromJSON(content)
            If $IsObject(parsed) && parsed.%IsA("%Library.DynamicObject") Set body = parsed
        }
    } Catch {
        Set body = ""
    }
    If $IsObject(body) Quit $$$OK
    Set body = ""
    Quit ##class(OcuDocket.Api.CodedError).%New("invalid-request").AsStatus()
}

/// The longest uid that a press lock is taken for: a candidate uid is at most 50 characters (the MAXLEN of the CandidateUid of
/// Flow.Approve and Flow.Confirm), so a longer one names no candidate.
Parameter MostUid = 50;

/// Whether the body's amountShown is what a press may state: a string of a number with two places, or null. amount is the string,
/// and empty for null. The pattern has no sign: an option's or a job's amount is never negative (the item interface,
/// python/ocudocket/items.py, refuses a negative one at detect), so every amount the API serves passes it.
ClassMethod AmountShownOf(body As %DynamicObject, Output amount As %String) As %Boolean
{
    Set amount = ""
    Set type = body.%GetTypeOf("amountShown")
    If type = "null" Quit 1
    If (type = "string") && $Match(body.%Get("amountShown"), "^[0-9]+\.[0-9]{2}$") {
        Set amount = body.%Get("amountShown")
        Quit 1
    }
    Quit 0
}

/// The contract's PressAnswer of an applied or failed press record, made from the record alone: the outcome, the sentence, the
/// effect as stated and the figures that moved (a failed press has none), the sentence on what remains, the log entry (null when
/// none) and the state version the command moved to (the current one while the record holds none). remaining is a plain string,
/// empty when there is nothing to say.
ClassMethod PressAnswer(press As OcuDocket.Store.Press, remaining As %String) As %DynamicObject
{
    Set failed = (press.Outcome = "failed")
    Set answer = {}
    Do answer.%Set("outcome", press.Outcome, "string")
    Do answer.%Set("sentence", press.Sentence, "string")
    Do answer.%Set("effect", $Select(failed: [], 1: ..ArrayOf(press.StatedEffect)))
    Do answer.%Set("moved", $Select(failed: [], 1: ..ArrayOf(press.Moved)))
    Do answer.%Set("remaining", remaining, "string")
    If press.LogEntry = "" {
        Do answer.%Set("logEntry", "", "null")
    } Else {
        Do answer.%Set("logEntry", press.LogEntry, "string")
    }
    Do answer.%Set("stateVersion", $Select(press.StateVersion '= "": press.StateVersion, 1: ##class(OcuDocket.Core.StateVersion).Current()), "string")
    Quit answer
}

/// The JSON array in the text, or an empty array when the text is empty or is not an array.
ClassMethod ArrayOf(text As %String) As %DynamicArray [ Private ]
{
    Set array = []
    Try {
        Set parsed = {}.%FromJSON(text)
        If parsed.%IsA("%Library.DynamicArray") Set array = parsed
    } Catch {
        Set array = []
    }
    Quit array
}

/// The prefixes of the loaded areas, sorted.
ClassMethod Prefixes() As %DynamicArray
{
    Set prefixes = []
    Set iterator = ##class(OcuDocket.Core.Subclasses).ByPrefix("OcuDocket.Api.Area").%GetIterator()
    While iterator.%GetNext(.prefix) {
        Do prefixes.%Push(prefix)
    }
    Quit prefixes
}

/// The class of the area that serves the path: the longest prefix that matches whole segments of the path under /v1/.
/// The remainder is the rest of the path, or / when nothing is left. An empty string when no area serves the path.
ClassMethod Resolve(path As %String, Output remainder As %String) As %String
{
    Set remainder = "/", best = "", bestLength = -1
    If $Extract(path, 1, 4) '= "/v1/" Quit ""
    Set rest = $Extract(path, 5, *)
    Set iterator = ##class(OcuDocket.Core.Subclasses).ByPrefix("OcuDocket.Api.Area").%GetIterator()
    While iterator.%GetNext(.prefix, .class) {
        Set length = $Length(prefix)
        If ((rest = prefix) || ($Extract(rest, 1, length + 1) = (prefix _ "/"))) && (length > bestLength) {
            Set best = class, bestLength = length
            Set remainder = $Extract(rest, length + 1, *)
            If remainder = "" Set remainder = "/"
        }
    }
    Quit best
}

/// The answer of a route that the contract lists before a task epic fills it: it throws the coded error not-built (501) and
/// computes nothing.
ClassMethod NotBuilt() As %Status
{
    Throw ##class(OcuDocket.Api.CodedError).%New("not-built")
}

/// A route miss or a wrong method is not-found; anything else is internal. The raw status text is never written.
ClassMethod ReportHttpStatusCode(pHttpStatus, pSC As %Status = {$$$OK}) As %Status
{
    Quit ##class(OcuDocket.Api.ErrorWriter).WriteForHttpStatus(pHttpStatus)
}

ClassMethod Http405(pSupportedVerbs As %String = "") As %Status
{
    Quit ##class(OcuDocket.Api.ErrorWriter).WriteForHttpStatus(405)
}

}
