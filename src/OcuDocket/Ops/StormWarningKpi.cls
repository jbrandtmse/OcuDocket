/// The storm warning's issue KPI: the raw KPI OcuStormWarning that raises the product's issue for each open or confirmed record of
/// the kind storm-warning of the humid periods (OcuDocket.Ops.OcuHumidPeriodObject), over the head cube that only the reconcile
/// builds. It is switched on together with OcuDocket.Ops.WeatherSampleSeed, so that the recorded period has its issue to list at
/// the install.
///
/// Replaced is the kind's "which warning replaced which" relation (U-120). A newer fetch of the same source can move a period's
/// start, so for one fetch an older record (open or confirmed, an older dataTime) and the new record cover some of the same hours.
/// The new record's issue text then says which start it replaces (storm-warning.issue.replaces).
///
/// Shown writes the highest humidity of the issue text as the screen shows it, a whole percent rounded down (U-128).
Class OcuDocket.Ops.StormWarningKpi Extends OcuDocket.Ops.IssueKpiDeclaration
{

Parameter Step = "1";

Parameter KindId = "storm-warning";

Parameter HeadObject = "OcuDocket.Ops.OcuHumidPeriodObject";

/// The parameters with the highest humidity written as the screen writes it, a whole percent rounded down without its sign
/// (Formatter.Humidity): a stored 95.6 reads "up to 95 percent". Every other parameter and the stored value stay as they are.
ClassMethod Shown(params As %DynamicObject) As %DynamicObject
{
    Set shown = {}.%FromJSON(params.%ToJSON())
    Set highest = shown.%Get("highest") _ ""
    If highest '= "" {
        Set text = ##class(OcuDocket.Text.Formatter).Humidity(highest)
        Do shown.%Set("highest", $Extract(text, 1, $Length(text) - 1))
    }
    Quit shown
}

/// The start of the live record of the same source that params replaces, or empty: the newest open or confirmed record of the
/// kind and the source whose dataTime is before params.dataTime and whose hours overlap those of params. params are the record's
/// attributes as text (kind, source, start, hours, dataTime).
ClassMethod Replaced(params As %DynamicObject) As %String
{
    Set result = ##class(%SQL.Statement).%ExecDirectNoPriv(, "SELECT ""start"", ""hours"" FROM SC_Data.OcuHumidPeriod WHERE kind = ? AND source = ? AND state IN ('open', 'confirmed') AND dataTime < ? ORDER BY dataTime DESC", params.%Get("kind"), params.%Get("source"), params.%Get("dataTime"))
    If result.%SQLCODE < 0 Quit ""
    Set last = ##class(OcuDocket.Store.State).AddMinutes(params.%Get("start"), +params.%Get("hours") * 60)
    Set found = ""
    While (found = "") && result.%Next() {
        Set start = result.%GetData(1)
        If (last ] start) && (##class(OcuDocket.Store.State).AddMinutes(start, +result.%GetData(2) * 60) ] params.%Get("start")) Set found = start
    }
    Quit found
}

}
