/// The sentences of the job chase-overdue-shipments (step 3, AD-28: a job's catalog; OcuDocket.Flow.Shape and
/// OcuDocket.Product.Analysis look up chase-overdue-shipments.* here). Server side: the issue's name, title and analysis text
/// (issue.name, issue.counted, issue.text), the job's title and figures line (job.title, job.figures), the label of its rows link, the
/// words of its columns and of its counts, and the fixed words of the arrival cell of an overdue shipment (row.overdue, which the
/// rows serve in place of an estimated arrival). The job has a Confirm that marks every listed shipment as chased, so it holds its
/// agree, progress, confirmed and result texts; the result sentence states the count of shipments whose words carry the verb, so
/// that it agrees with the count ("1 shipment is marked as chased.", "18 shipments are marked as chased."). The screen puts its
/// "Done." in front of that sentence.
Class OcuDocket.Text.ChaseOverdueShipments Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "chase-overdue-shipments";

Parameter Step = "3";

XData Entries [ MimeType = application/json ]
{
    {
        "chase-overdue-shipments.issue.name": {"text": "Overdue shipment issues: the job that lists the overdue shipments to chase, one issue while it is open or confirmed.", "allow": ["issue"]},
        "chase-overdue-shipments.issue.counted": "Overdue shipments are not chased yet.",
        "chase-overdue-shipments.issue.text": "Shipments have been on the way at least as long as the longest delivery on record and are not marked as chased. The job lists them, those that carry a short part or a part short today first. Confirm marks each one as chased, with the time.",
        "chase-overdue-shipments.job.title": "Chase overdue shipments",
        "chase-overdue-shipments.job.figures": "{shipments} \u00b7 {units} \u00b7 {value}",
        "chase-overdue-shipments.job.agree": "Agree to mark {shipments} as chased",
        "chase-overdue-shipments.job.progress": "Marking {shipments} as chased\u2026",
        "chase-overdue-shipments.job.confirmed": "Confirmed: {shipments}",
        "chase-overdue-shipments.job.result": "You confirmed \"Chase overdue shipments\". {chased} marked as chased.",
        "chase-overdue-shipments.rows.label": "See the shipments",
        "chase-overdue-shipments.rows.hide": "Hide the shipments",
        "chase-overdue-shipments.row.overdue": "At least as long as the longest delivery on record",
        "chase-overdue-shipments.col.supplier": "Supplier",
        "chase-overdue-shipments.col.short-part": "Short part",
        "chase-overdue-shipments.col.short-units": "Short part units",
        "chase-overdue-shipments.col.parts": "Parts",
        "chase-overdue-shipments.col.units": "Units",
        "chase-overdue-shipments.col.value": "Value",
        "chase-overdue-shipments.col.days": "Days on the way",
        "chase-overdue-shipments.col.arrival": "Estimated arrival",
        "chase-overdue-shipments.shipment.one": "shipment",
        "chase-overdue-shipments.shipment.many": "shipments",
        "chase-overdue-shipments.chased.one": "shipment is",
        "chase-overdue-shipments.chased.many": "shipments are",
        "chase-overdue-shipments.unit.one": "unit",
        "chase-overdue-shipments.unit.many": "units",
        "chase-overdue-shipments.part.one": "part",
        "chase-overdue-shipments.part.many": "parts"
    }
}

}
