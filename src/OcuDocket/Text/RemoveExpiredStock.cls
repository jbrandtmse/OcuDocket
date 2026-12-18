/// The sentences of the job remove-expired-stock (step 2a, AD-28: a job's catalog; OcuDocket.Flow.Shape and OcuDocket.Product.Analysis
/// look up remove-expired-stock.* here). Server side: the issue's name, title and analysis text (issue.name, issue.counted,
/// issue.text), the job's title, figures, sentence, agree, progress and confirmed texts, the names of the columns, the note of the
/// left-out lot, the name of the effect line and the words of the lot, unit and left-out counts. The sentence states the left-out
/// count, whose words carry the verb so that the sentence agrees with the count ("1 packaging lot is left out.", "2 packaging lots
/// are left out."). The job has no job.result: the answer's sentence is the shared one that names the job's title.
Class OcuDocket.Text.RemoveExpiredStock Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "remove-expired-stock";

Parameter Step = "2a";

XData Entries [ MimeType = application/json ]
{
    {
        "remove-expired-stock.issue.name": {"text": "Expired stock issues: the job that removes expired lots from stock, one issue while it is open or confirmed.", "allow": ["issue"]},
        "remove-expired-stock.issue.counted": "Expired lots are in stock on hand.",
        "remove-expired-stock.issue.text": "Expired lots are in stock on hand. Confirm sets each one's quantity to 0 and leaves every packaging lot out.",
        "remove-expired-stock.job.title": "Remove expired stock",
        "remove-expired-stock.job.figures": "{lots} \u00b7 {units} \u00b7 {amount}",
        "remove-expired-stock.job.sentence": "{leftOut} left out.",
        "remove-expired-stock.job.agree": "Agree to remove {amount}",
        "remove-expired-stock.job.progress": "Removing {lots}\u2026",
        "remove-expired-stock.job.confirmed": "Confirmed: {lots}",
        "remove-expired-stock.rows.label": "See the lots",
        "remove-expired-stock.rows.hide": "Hide the lots",
        "remove-expired-stock.col.part": "Part",
        "remove-expired-stock.col.expired": "Expired on",
        "remove-expired-stock.col.units": "Units",
        "remove-expired-stock.col.value": "Value",
        "remove-expired-stock.note.packaging": {"text": "Packaging with an expiry date may be a data error.", "allow": ["error"]},
        "remove-expired-stock.effect.units": "Expired stock",
        "remove-expired-stock.lot.one": "lot",
        "remove-expired-stock.lot.many": "lots",
        "remove-expired-stock.unit.one": "unit",
        "remove-expired-stock.unit.many": "units",
        "remove-expired-stock.left-out.one": "packaging lot is",
        "remove-expired-stock.left-out.many": "packaging lots are"
    }
}

}
