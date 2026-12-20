/// The decision log area (contract/log.json). GET /v1/log serves every entry of the log, newest first, in the envelope, with no
/// paging. An entry is served as Store.DecisionLog.Entries holds it, with what is worked out at the read: asOfText from the
/// formatter, byLine from the Log catalog, and, for an entry that was not done (failed or not put back), the catalog's failure
/// sentence for its effect, no figures and no decision. An entry that names its decision is served the uid of the product's issue
/// behind it (issueUid, right after decision), the one its stored copy holds, and every other entry null. The record that a plan
/// attached is served under record, as stored, only for an entry that has one.
Class OcuDocket.Api.Log Extends OcuDocket.Api.Area
{

Parameter Prefix = "log";

Parameter Step = "2a";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/" Method="GET" Call="List"/>
</Routes>
}

/// The call: every entry of the log, newest first, replied in the envelope.
ClassMethod List() As %Status
{
    Quit ..Reply(..Answer())
}

/// The entries as the data of the envelope.
ClassMethod Answer() As %DynamicArray
{
    Set data = []
    Set iterator = ##class(OcuDocket.Store.DecisionLog).Entries().%GetIterator()
    While iterator.%GetNext(.index, .entry) {
        Do data.%Push(..Shown(entry))
    }
    Quit data
}

/// The LogEntry of an entry of the store, its keys in the order of the contract.
ClassMethod Shown(entry As %DynamicObject) As %DynamicObject
{
    Set done = (entry.result = "done")
    Set shown = {}
    Do shown.%Set("id", entry.id, "string")
    Do shown.%Set("at", entry.at, "string")
    Do shown.%Set("asOf", entry.asOf, "string")
    Do shown.%Set("asOfText", ##class(OcuDocket.Text.Formatter).Date(entry.asOf), "string")
    Do shown.%Set("result", $Select(done: "done", 1: "not-done"), "string")
    Do shown.%Set("title", entry.title, "string")
    Do shown.%Set("choice", entry.choice, "string")
    If done {
        Do shown.%Set("effect", entry.effect, "string")
        Do shown.%Set("figures", entry.figures)
    } Else {
        Do shown.%Set("effect", ##class(OcuDocket.Text.Renderer).Render("log.failed." _ $Select(entry.result = "failed": "nothing-changed", 1: "not-put-back")), "string")
        Do shown.%Set("figures", [])
    }
    Set who = {}
    Do who.%Set("who", entry.who, "string")
    Do shown.%Set("byLine", ##class(OcuDocket.Text.Renderer).Render("log.by." _ $Case(entry.channel, "screen": "screen", "mcp": "mcp", : "api"), who), "string")
    If done && (entry.%GetTypeOf("decision") = "string") {
        Do shown.%Set("decision", entry.decision, "string")
        If entry.%GetTypeOf("issueUid") = "string" {
            Do shown.%Set("issueUid", entry.issueUid, "string")
        } Else {
            Do shown.%Set("issueUid", "", "null")
        }
    } Else {
        Do shown.%Set("decision", "", "null")
        Do shown.%Set("issueUid", "", "null")
    }
    If entry.%IsDefined("record") Do shown.%Set("record", entry.record)
    Quit shown
}

}
