/// The KPI of shippable stock (place 8 of the grid), which build step 2a adds: the units on hand in lots that are not expired
/// and can ship under the current minimum days. It is one raw KPI, OcuShippableUnits, a count of units and never a percentage,
/// over the cube OcuDocketShippableStock (OcuDocket.BI.ShippableStock), whose level Shipping.Status is worked at build time from
/// the as-of date and the minimum days. The muted line under the figure names the current minimum days of the settings; the
/// figure is the cube's last build, which every command that recomputes makes after it changes a setting. The KPI holds no rows
/// and no task.
Class OcuDocket.Ops.ShippableStockKpi Extends OcuDocket.Ops.KpiDeclaration
{

Parameter Step = "2a";

Parameter KpiName = "OcuShippableUnits";

Parameter CubeName = "OcuDocketShippableStock";

Parameter Measure = "Units";

Parameter Conditions = "[Shipping].[H1].[Status].&[Shippable]";

Parameter CatalogKeys = "shippable.kpi";

Parameter GridPlace = 8;

Parameter ExpectedOwner = "step-1-engine";

Parameter ExpectedFigure = "stock.shippable.21.units";

/// The contract's Kpi as every KPI declaration answers it, with the line filled from the minimum days of the settings, or from
/// the setting's default when the settings hold none: the list never fails on a missing placeholder.
ClassMethod Answer(values As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicObject
{
    Set key = $Parameter("OcuDocket.Ops.MinimumDaysSetting", "Key")
    Set settings = $Select($IsObject(context.Settings): {}.%FromJSON(context.Settings.%ToJSON()), 1: {})
    If settings.%Get(key) = "" Do settings.%Set(key, $Parameter("OcuDocket.Ops.MinimumDaysSetting", "Default"), "string")
    Set held = ##class(OcuDocket.Core.Context).%New()
    Set held.Dataset = context.Dataset
    Set held.AsOf = context.AsOf
    Set held.Horizon = context.Horizon
    Set held.StateVersion = context.StateVersion
    Set held.Settings = settings
    Quit ##super(values, held)
}

}
