/// The sentences of the shippable-stock KPI (OcuDocket.Ops.ShippableStockKpi), which build step 2a adds: its name, its unit word,
/// the muted line under it that names the current minimum days, and the three terms of its definition.
Class OcuDocket.Text.Shippable Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "shippable";

Parameter Step = "2a";

XData Entries [ MimeType = application/json ]
{
    {
        "shippable.kpi.name": "Shippable stock",
        "shippable.kpi.units": "units",
        "shippable.kpi.line": "Minimum days: {minimum-days}",
        "shippable.kpi.counted": "Units on hand in lots that are not expired and can ship under the current minimum days.",
        "shippable.kpi.against": "The as-of date.",
        "shippable.kpi.left-out": "Expired lots, lots that expire within the minimum days, and lots of quantity 0."
    }
}

}
