/// The humidity area (contract/humidity.json). GET /v1/humidity answers the humidity readings: the weather source's reading of now
/// (live), the recorded sample's (recorded), the forecast peak of the source that is shown (peak) and whether the live reading is
/// stale. liveOff is true when the install recorded an empty weather source (Config.WeatherSource()): the live feed is switched off
/// and makes no call; it changes only what the screen says when there is no live reading. liveWarning is true when a storm warning
/// record of the weather source is open or confirmed, listed or not yet listed, or failed (Warnings). The figures are the values of the humidity KPI, read through the one KPI reader (OcuDocket.Product.KpiGate) in one read;
/// each reading's hour and data time are those of the stored row the figure came from (OcuDocket.Product.HumidityFigures.Reading).
/// The live reading is stale when its data is StaleSeconds old or more: the one clock read of the area. The warnings are the
/// storm warnings the product holds: each humid period record of the kind storm-warning that is listed (open or confirmed, with a
/// listedAt) or failed, as OcuDocket.Flow.Shape builds it (Warnings); a withdrawn, settled or not yet listed record is not served.
/// GET /v1/humidity/task-check answers task 3's check (TaskCheck): the recorded storm warning's three facts beside the README's
/// answers (expected/<dataset>/<as-of>/humidity.json), marked by OcuDocket.Api.Marks, with the latest live reading and the rule
/// that raises a warning.
Class OcuDocket.Api.Humidity Extends OcuDocket.Api.Area
{

Parameter Prefix = "humidity";

Parameter Step = "1";

/// The seconds of age at which the live reading is stale: 3 hours.
Parameter StaleSeconds = 10800;

/// The task that this area's check answers (the contract's getHumidityTaskCheck).
Parameter Task = 3;

/// The source of the recorded sample's warning, the one that task 3's rows come from.
Parameter RecordedSource = "recorded-sample";

/// The declaration of the humidity KPI.
Parameter Declaration = "OcuDocket.Ops.HumidityKpi";

/// The head object whose records are the warnings, and the kind of the records the area serves.
Parameter WarningObject = "OcuHumidPeriod";

Parameter WarningKind = "storm-warning";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
  <Route Url="/" Method="GET" Call="Read"/>
  <Route Url="/task-check" Method="GET" Call="GetTaskCheck"/>
</Routes>
}

/// The call: replies in the envelope with the humidity readings.
ClassMethod Read() As %Status
{
    Quit ..Reply(..Payload())
}

/// The task check: task 3's rows, the live reading and the rule, replied in the envelope.
ClassMethod GetTaskCheck() As %Status
{
    Quit ..Reply(..TaskCheck(..Context()))
}

/// The HumidityTaskCheck for the context: {check, live, rule}. The rows come from the recorded storm warning that the area lists
/// (RecordedOf), and, on a context that compares (Marks.Compared), each carries the README's answer from humidity.json beside it;
/// a context that compares whose file lacks one of the three figures answers internal. live is the reading that Payload serves as
/// live, read once with the warnings. data is the Payload to answer from (its live and warnings); left out, the call reads it.
/// Any other failure is thrown as it came.
ClassMethod TaskCheck(context As OcuDocket.Core.Context, data As %DynamicObject = "") As %DynamicObject
{
    If '$IsObject(data) Set data = ..Payload()
    Set recorded = ..RecordedOf(data.warnings)
    Set figures = ..ExpectedFigures(context)
    Set goods = {}
    If $IsObject(recorded) && $IsObject(recorded.softGoods) && ##class(OcuDocket.Api.Marks).Compared(context) {
        Set goods = ..ExpectedSoftGoods(context)
    }
    Set result = {}
    Do result.%Set("check", ##class(OcuDocket.Api.Marks).Check(..#Task, ..CheckRows(data.warnings, figures, goods), context))
    If data.%GetTypeOf("live") = "object" {
        Do result.%Set("live", data.live)
    } Else {
        Do result.%Set("live", "", "null")
    }
    Do result.%Set("rule", ..Rule(context))
    Quit result
}

/// The first warning of the list that is the recorded sample's and is open or confirmed, or an empty string when there is none (a
/// failed one is not a listed warning).
ClassMethod RecordedOf(warnings As %DynamicArray) As %DynamicObject
{
    Set found = ""
    Set iterator = warnings.%GetIterator()
    While iterator.%GetNext(.index, .warning) {
        If (warning.source = ..#RecordedSource) && ((warning.state = "open") || (warning.state = "confirmed")) {
            Set found = warning
            Quit
        }
    }
    Quit found
}

/// The rows of the check, from the warnings of the list (Warnings): the recorded warning's start, length and highest facts, each
/// named as the shape served it (the highest row's figures rounded down to a whole percent), and a fourth row when it carries a
/// soft goods block. No recorded warning gives no row. figures is humidity.json's figures and goods the figures of
/// soft-goods.json, each empty when nothing is compared; a row has an expected value only for a figure that is there. It reads no
/// table and no clock.
ClassMethod CheckRows(warnings As %DynamicArray, figures As %DynamicObject, goods As %DynamicObject) As %DynamicArray
{
    Set rows = []
    Set warning = ..RecordedOf(warnings)
    If '$IsObject(warning) Quit rows
    Set facts = warning.facts
    Set start = {"checked":(facts.%Get(0).name), "now":(facts.%Get(0).at)}
    If figures.%IsDefined("humid-period.start") Do start.%Set("expected", figures.%Get("humid-period.start"))
    Set hours = {"checked":(facts.%Get(1).name), "now":(facts.%Get(1).figure)}
    If figures.%IsDefined("humid-period.hours") {
        Set count = figures.%Get("humid-period.hours")
        Do hours.%Set("expected", ##class(OcuDocket.Text.Formatter).Figure(..HoursText(count), count _ ""))
    }
    Set top = facts.%Get(2).figure.value
    Set highest = {"checked":(facts.%Get(2).name), "now":(##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Formatter).Humidity(top), top))}
    If figures.%IsDefined("humid-period.highest") {
        Set level = figures.%Get("humid-period.highest")
        Do highest.%Set("expected", ##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Formatter).Humidity(level), level _ ""))
    }
    Do rows.%Push(start)
    Do rows.%Push(hours)
    Do rows.%Push(highest)
    If $IsObject(warning.softGoods) {
        Set block = warning.softGoods
        Set row = {"checked":(..GroupsText(block.groups)), "now":(..ExposedFigure(block.units.value, block.value.value))}
        If goods.%IsDefined("soft-goods.units") && goods.%IsDefined("soft-goods.value") {
            Do row.%Set("expected", ..ExposedFigure(goods.%Get("soft-goods.units"), goods.%Get("soft-goods.value")))
        }
        Do rows.%Push(row)
    }
    Quit rows
}

/// A count of hours as the shape writes it, "12 hours": the length of a humid period, and the rule's hours and look-ahead.
ClassMethod HoursText(count As %String) As %String
{
    Quit ##class(OcuDocket.Text.Formatter).Count(count, ##class(OcuDocket.Text.Renderer).Render("storm-warning.length.one"), ##class(OcuDocket.Text.Renderer).Render("storm-warning.length.many"))
}

/// The label of the soft goods row: the group names joined with a comma and, before the last, the word and, then the catalog's
/// "exposed" sentence.
ClassMethod GroupsText(groups As %DynamicArray) As %String [ Private ]
{
    Set names = ""
    Set size = groups.%Size()
    For i = 0:1:size - 1 {
        Set names = names _ $Select(i = 0: "", i = (size - 1): " " _ ##class(OcuDocket.Text.Renderer).Render("humidity.task.and") _ " ", 1: ", ") _ groups.%Get(i).name
    }
    Quit ##class(OcuDocket.Text.Renderer).Render("humidity.task.soft-goods", {"groups":(names)})
}

/// The figure of the soft goods row: the units and the value as the catalog writes them, and "<units>|<value>" as its value, so
/// that both count in the comparison.
ClassMethod ExposedFigure(units As %String, value As %String) As %DynamicObject [ Private ]
{
    Set money = ##class(OcuDocket.Text.Formatter).MoneyFigure(value)
    Set count = ##class(OcuDocket.Text.Formatter).Count(units, ##class(OcuDocket.Text.Renderer).Render("humidity.task.unit"), ##class(OcuDocket.Text.Renderer).Render("humidity.task.units"))
    Quit ##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Renderer).Render("humidity.task.exposed", {"units":(count), "value":(money.text)}), (units _ "") _ "|" _ money.value)
}

/// The README's figures of humidity.json for the context when it compares, else an empty object. A file that is not there, or
/// that lacks one of the three figures the rows use, answers internal.
ClassMethod ExpectedFigures(context As OcuDocket.Core.Context) As %DynamicObject [ Private ]
{
    If '##class(OcuDocket.Api.Marks).Compared(context) Quit {}
    Quit ..RequireFigures(##class(OcuDocket.Api.Marks).Expected(["humidity"], context).%Get("humidity"))
}

/// The figures of humidity.json as read, when they hold the three figures the rows use (humid-period.start, humid-period.hours
/// and humid-period.highest); anything else, a missing file included (an empty string), answers internal.
ClassMethod RequireFigures(found As %DynamicObject) As %DynamicObject
{
    If '$IsObject(found) Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    For name = "humid-period.start", "humid-period.hours", "humid-period.highest" {
        If 'found.%IsDefined(name) Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    }
    Quit found
}

/// The figures of soft-goods.json for the context, or an empty object when the file is not there.
ClassMethod ExpectedSoftGoods(context As OcuDocket.Core.Context) As %DynamicObject [ Private ]
{
    Set found = ##class(OcuDocket.Api.Marks).Expected(["soft-goods"], context).%Get("soft-goods")
    Quit $Select($IsObject(found): found, 1: {})
}

/// The rule that raises a warning: the humidity threshold, the shortest humid period and the storm look-ahead, each the value of
/// its setting in the context, or the setting declaration's default when the context has no record of it.
ClassMethod Rule(context As OcuDocket.Core.Context) As %DynamicObject
{
    Set threshold = ..SettingOf(context, "OcuDocket.Ops.HumidityThresholdSetting")
    Set hours = ..SettingOf(context, "OcuDocket.Ops.ShortestHumidPeriodSetting")
    Set lookAhead = ..SettingOf(context, "OcuDocket.Ops.StormLookAheadSetting")
    Quit {"threshold":(##class(OcuDocket.Text.Formatter).Figure(##class(OcuDocket.Text.Formatter).Humidity(threshold), threshold)), "hours":(##class(OcuDocket.Text.Formatter).Figure(..HoursText(hours), hours)), "lookAhead":(##class(OcuDocket.Text.Formatter).Figure(..HoursText(lookAhead), lookAhead))}
}

/// The text of a setting in the context: its record's value, else the Default of its declaration.
ClassMethod SettingOf(context As OcuDocket.Core.Context, declaration As %String) As %String [ Private ]
{
    Set key = $Parameter(declaration, "Key")
    Set settings = $Select($IsObject(context.Settings): context.Settings, 1: {})
    If settings.%IsDefined(key) && (settings.%Get(key) '= "") Quit settings.%Get(key) _ ""
    Quit $Parameter(declaration, "Default") _ ""
}

/// The data of the call, for the declaration of a humidity KPI. A KPI that has no value, or whose cube class is not compiled
/// (the declaration reads nothing), gives null readings and no stale mark; it never fails the call. liveOff (a boolean) is whether
/// the weather source is empty, whatever the readings are. liveWarning (a boolean) is whether the weather source holds a storm
/// warning in any state that counts: open or confirmed, listed or not, or failed (Warnings reads it with the warnings). A KPI read that fails
/// answers internal, and so does a warning the area cannot serve (Warnings): the whole call, readings included.
ClassMethod Payload(declaration As %String = {..#Declaration}) As %DynamicObject
{
    Set values = ""
    Set reads = $ClassMethod(declaration, "Reads")
    If reads.%Size() > 0 {
        Set sc = ##class(OcuDocket.Product.KpiGate).Read(reads, .values)
        If $$$ISERR(sc) Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    }
    Set figures = $ClassMethod(declaration, "Values", values)
    Set live = ..ReadingOf($Parameter("OcuDocket.Product.HumidityFigures", "LiveNow"), figures, declaration)
    Set recorded = ..ReadingOf($Parameter("OcuDocket.Product.HumidityFigures", "RecordedNow"), figures, declaration)
    Set ahead = $Select($IsObject(live): $Parameter("OcuDocket.Product.HumidityFigures", "LiveAhead"), 1: $Parameter("OcuDocket.Product.HumidityFigures", "RecordedAhead"))
    Set peak = ..ReadingOf(ahead, figures, declaration)
    Set stale = 0
    If $IsObject(live) Set stale = ..IsStale(live.dataTime, ##class(OcuDocket.Core.Clock).Now())
    Set data = {}
    Do ..Put(data, "live", live)
    Do ..Put(data, "peak", peak)
    Do ..Put(data, "recorded", recorded)
    Do data.%Set("stale", stale, "boolean")
    Do data.%Set("liveOff", ##class(OcuDocket.Core.Config).WeatherSource() = "", "boolean")
    Set warnings = ..Warnings(.liveWarning)
    Do data.%Set("liveWarning", liveWarning, "boolean")
    Do data.%Set("warnings", warnings)
    Quit data
}

/// The warnings of the area: every record of the kind (WarningKind) in the table of the head object (WarningObject) that is open
/// or confirmed with a listedAt, or failed, ordered by its start and then its uid, each as Flow.Shape.Warning builds it. A record
/// waiting to be listed is the reconcile's one rule (OcuDocket.Flow.Reconcile.IsWaiting: open or confirmed, listedAt NULL or
/// empty). The one read also sets liveWarning (by reference): whether any record of the kind whose source is the weather source
/// (HumidityFigures LiveSource) is open, confirmed or failed, listed or not, which the served warnings alone cannot say (a detected
/// warning that is not yet listed is not served). The SQL text is constant: literals and the class parameter WarningObject, resolved when the
/// class compiles, never an argument; the kind (WarningKind) is a bound value. A table that does not exist (SQLCODE -30) gives
/// none and liveWarning false. Any other SQL error, and any warning the shape refuses, answers internal.
ClassMethod Warnings(ByRef liveWarning As %Boolean) As %DynamicArray
{
    Set warnings = [], liveWarning = 0
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT uid, source, state, listedAt FROM SC_Data." _ ..#WarningObject _ " WHERE kind = ? AND state IN ('open', 'confirmed', 'failed') ORDER BY ""start"", uid", ..#WarningKind)
    If result.%SQLCODE = -30 Quit warnings
    If result.%SQLCODE < 0 Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    Set uids = [], liveSource = $Parameter("OcuDocket.Product.HumidityFigures", "LiveSource")
    While result.%Next() {
        If result.%Get("source") = liveSource Set liveWarning = 1
        If '##class(OcuDocket.Flow.Reconcile).IsWaiting(result.%Get("state"), result.%Get("listedAt")) Do uids.%Push(result.%Get("uid"))
    }
    If result.%SQLCODE < 0 Throw ##class(OcuDocket.Api.CodedError).%New("internal")
    Set context = ..Context()
    Set iterator = uids.%GetIterator()
    While iterator.%GetNext(.index, .uid) {
        Set sc = ##class(OcuDocket.Flow.Shape).Warning(..#WarningObject, uid, context, .warning)
        If $$$ISERR(sc) Throw ##class(OcuDocket.Api.CodedError).%New("internal")
        Do warnings.%Push(warning)
    }
    Quit warnings
}

/// Whether data of the first instant is stale at the second: StaleSeconds old or more. It reads no clock.
ClassMethod IsStale(dataTime As %String, now As %String) As %Boolean
{
    Quit ##class(OcuDocket.Flow.Reconcile).Elapsed(dataTime, now) >= ..#StaleSeconds
}

/// Sets the key of the data to the reading, or to JSON null when there is none.
ClassMethod Put(data As %DynamicObject, key As %String, reading As %DynamicObject) [ Private ]
{
    If $IsObject(reading) {
        Do data.%Set(key, reading)
    } Else {
        Do data.%Set(key, "", "null")
    }
}

/// The reading of a member: {humidity, at, source, dataTime} from the member's figure (the declaration's Humidity, as the tile's)
/// and the row it came from, or an empty string when the member has no value or no row is found.
ClassMethod ReadingOf(member As %String, figures As %DynamicObject, declaration As %String) As %DynamicObject [ Private ]
{
    If 'figures.%IsDefined(member) Quit ""
    Set raw = figures.%Get(member)
    If '##class(OcuDocket.Product.HumidityFigures).Reading(member, raw, .row) Quit ""
    Quit {"humidity":($ClassMethod(declaration, "Humidity", raw)), "at":(row.at), "source":(row.source), "dataTime":(row.dataTime)}
}

}
