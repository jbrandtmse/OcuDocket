/// The sentences of the on-time KPI (OcuDocket.Ops.OnTimeKpi): its name, the muted line under it, its units and the three terms
/// of its definition, and the name and description of each of its two raw KPIs in the product; and the words of task check 1 and of its step of the guide: the view's title and the line under it, the
/// step's label and its "Next" line.
Class OcuDocket.Text.OnTime Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "ontime";

Parameter Step = "1";

XData Entries [ MimeType = application/json ]
{
    {
        "ontime.kpi.name": "On-time share by supplier",
        "ontime.kpi.line": "Delivered shipments only, against the requested delivery date.",
        "ontime.kpi.units": "of delivered shipments",
        "ontime.kpi.counted": "Each supplier's delivered shipments, and of those the ones delivered on time. The share is the on-time count divided by the delivered count.",
        "ontime.kpi.against": "The requested delivery date of each shipment, by calendar date: delivered on or before it is on time. The quantity delivered is not checked, and the committed date and the estimated arrival are not used.",
        "ontime.kpi.left-out": "Shipments still on the way. Every delivery recorded counts, whatever its date: the as-of date does not change these counts.",
        "ontime.kpi.count-name": "On-time deliveries by supplier",
        "ontime.kpi.count-counted": "Each supplier's delivered shipments that were delivered on or before their requested delivery date, by calendar date.",
        "ontime.kpi.total-name": "Delivered shipments by supplier",
        "ontime.kpi.total-counted": "Each supplier's delivered shipments.",
        "ontime.task.title": "Task 1: Supplier performance KPI",
        "ontime.task.asks": "The contest asks for each supplier's on-time share, as a KPI over a cube that brings in purchase orders and supplier shipments.",
        "ontime.guide.label": "Supplier performance KPI",
        "ontime.guide.next": "Check task 1: supplier performance KPI."
    }
}

}
