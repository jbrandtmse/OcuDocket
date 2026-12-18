/// The fixed sentences of the KPIs area that no KPI of its own gives. Server side: the figure of a share whose total is 0. Screen side:
/// the heading of the KPI grid, the words of a tile (its definition link, its changed pill and the form of a row's counts) and the
/// three terms of a KPI definition.
Class OcuDocket.Text.Kpis Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "kpis";

Parameter Step = "1";

XData Entries [ MimeType = application/json ]
{
    {
        "kpis.share.no-value": "No share: the total is 0.",
        "kpis.grid.heading": "Warehouse KPIs",
        "kpis.tile.definition": "Definition",
        "kpis.tile.changed": "Changed",
        "kpis.tile.counts": "({count} of {total})",
        "kpis.definition.counted": "What is counted",
        "kpis.definition.against": "Against which date",
        "kpis.definition.left-out": "What is left out"
    }
}

}
