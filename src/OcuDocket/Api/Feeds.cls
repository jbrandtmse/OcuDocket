/// The feeds area (contract/feeds.json). GET /v1/feeds answers the health of the weather feed: its plain name, since when it
/// counts, its attempts, its errors and the errors by type (FeedHealth). The figures are the values of the feed health KPI
/// (OcuDocket.Ops.FeedHealthKpi), read through the one KPI reader (OcuDocket.Product.KpiGate) in one read and worked by the KPI's
/// declaration (Counts); they are counts, never a share, and the area keeps none of them: each call reads afresh. The feed
/// counts since the latest restore, else since the install (Since): the one is the saved copy's restore time
/// (OcuDocket.Core.SavedCopy.RestoredAt) and the other the instant the installer ended (OcuDocket.Core.Config.InstallEnded); with
/// neither recorded the call answers internal. That instant is never later than the oldest stored attempt (FirstAttempt), since
/// the counts hold every stored attempt. With no attempt, or with no error, the types are empty and emptyLine holds the
/// catalog's one line for that state (with no attempt and the weather source recorded empty, the line that says the feed is switched
/// off), else it is null. Every sentence is the catalog's (OcuDocket.Text.Feeds). A KPI read that
/// fails, a KPI whose cube class is not compiled and a missing instant answer internal. The area is on with the step health-view.
Class OcuDocket.Api.Feeds Extends OcuDocket.Api.Area
{

Parameter Prefix = "feeds";

Parameter Step = "health-view";

/// The declaration of the feed health KPI.
Parameter Declaration = "OcuDocket.Ops.FeedHealthKpi";

/// The object of a feed event: the value of OcuDocket.Flow.Feed's EventObject.
Parameter EventObject = "OcuFeedEvent";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/" Method="GET" Call="Read"/>
</Routes>
}

/// The call: replies in the envelope with the health of the weather feed.
ClassMethod Read() As %Status
{
    Quit ..Reply(..Payload())
}

/// The data of the call, for the declaration of the feed health KPI: one read of its values through the KPI gate, worked by
/// the declaration (Counts), the instant that the feed counts since, and whether the weather source is recorded empty
/// (Config.WeatherSource(), Shape's liveOff). A KPI whose cube class is not compiled (Applied), a KPI
/// read that fails, a failed read of the oldest attempt and a missing instant answer internal.
ClassMethod Payload(declaration As %String = {..#Declaration}) As %DynamicObject
{
    If '$ClassMethod(declaration, "Applied") Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    Set values = ""
    Set sc = ##class(OcuDocket.Product.KpiGate).Read($ClassMethod(declaration, "Reads"), .values)
    If $$$ISERR(sc) Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    Set counts = $ClassMethod(declaration, "Counts", values)
    Set since = ..Since(##class(OcuDocket.Core.SavedCopy).RestoredAt(), ##class(OcuDocket.Core.Config).InstallEnded(), ..FirstAttempt())
    Quit ..Shape(counts, since, declaration, ##class(OcuDocket.Core.Config).WeatherSource() = "")
}

/// The instant that the feed counts since: the latest restore when there has been one, else the install, but never later than
/// firstAttempt, the oldest stored attempt: the counts hold every stored attempt, and after a repeat install with no restore the
/// earlier install's attempts are still stored. With neither a restore nor an install recorded the call answers internal. The
/// instants are compared as text, each of the form YYYY-MM-DDTHH:MM:SSZ. It reads no table and no clock.
ClassMethod Since(restoredAt As %String, installEnded As %String, firstAttempt As %String = "") As %String
{
    Set since = $Select(restoredAt '= "": restoredAt, 1: installEnded)
    If since = "" Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    If (firstAttempt '= "") && (since ] firstAttempt) Quit firstAttempt
    Quit since
}

/// The instant of the oldest stored attempt of the feed (the attemptedAt of the oldest feed event, the table of EventObject),
/// or empty when none is stored. The API account holds no SQL privilege on the table, so the statement skips the
/// privilege check, as Api.Lots does. A failed read answers internal.
ClassMethod FirstAttempt() As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT MIN(%EXACT(attemptedAt)) AS oldest FROM SC_Data." _ ..#EventObject)
    If result.%SQLCODE < 0 Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    Set oldest = ""
    If result.%Next() Set oldest = result.%Get("oldest")
    If result.%SQLCODE < 0 Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    Quit oldest
}

/// The FeedHealth of the counts (the object of the declaration's Counts: attempts, errors and the count of each failed outcome
/// that has any, each a numeric string) and the instant it counts since; the types follow the order of the declaration's Failed.
/// liveOff says that the weather source is recorded empty, so the feed makes no call: with no attempt stored the line is then
/// feeds.line.no-attempt-off in place of feeds.line.no-attempt; stored attempts are shown as they are. It reads no table and no clock.
ClassMethod Shape(counts As %DynamicObject, since As %String, declaration As %String = {..#Declaration}, liveOff As %Boolean = 0) As %DynamicObject
{
    Set failed = $ClassMethod(declaration, "Failed")
    Set types = []
    Set emptyLine = ""
    If counts.attempts = 0 {
        Set emptyLine = ##class(OcuDocket.Text.Renderer).Render($Select(liveOff: "feeds.line.no-attempt-off", 1: "feeds.line.no-attempt"))
    } ElseIf counts.errors = 0 {
        Set emptyLine = ##class(OcuDocket.Text.Renderer).Render("feeds.line.no-error")
    } Else {
        For i = 1:1:$ListLength(failed) {
            Set outcome = $List(failed, i)
            Set count = counts.types.%Get(outcome)
            If count > 0 {
                Do types.%Push({"type":(outcome), "name":(##class(OcuDocket.Text.Renderer).Render("feeds.type." _ outcome)), "count":(..Count(count))})
            }
        }
    }
    Set data = {}
    Do data.%Set("name", ##class(OcuDocket.Text.Renderer).Render("feeds.weather.name"))
    Do data.%Set("countingSince", since)
    Do data.%Set("attempts", ..Count(counts.attempts))
    Do data.%Set("errors", ..Count(counts.errors))
    Do data.%Set("types", types)
    If emptyLine = "" {
        Do data.%Set("emptyLine", "", "null")
    } Else {
        Do data.%Set("emptyLine", emptyLine)
    }
    Quit data
}

/// A count as a figure: its text with thousands separators and the count itself as its value.
ClassMethod Count(count As %String) As %DynamicObject [ Private ]
{
    Quit ##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Formatter).Number(count), count _ "")
}

}
