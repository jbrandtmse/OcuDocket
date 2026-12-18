/// The sentences of the pack-first list (job pack-first-list, AD-28: a kind story's catalog; OcuDocket.Flow.Shape and
/// OcuDocket.Product.Analysis look up <kind>.* here). Server side: the issue's name, title and analysis text (issue.name,
/// issue.counted, issue.text), the strip row of the list (job.title, job.figures, and job.sentence, which is served only when the
/// list holds a lot, since only then does it have its {used} parameter), the label of its rows link and the words of its columns
/// and of its counts. The list has no Confirm, so it has no agree, progress or confirmed text.
Class OcuDocket.Text.PackFirstList Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "pack-first-list";

Parameter Step = "2a";

XData Entries [ MimeType = application/json ]
{
    {
        "pack-first-list.issue.name": {"text": "Pack-first list issues: the list of lots to pack first this week, one issue.", "allow": ["issue"]},
        "pack-first-list.issue.counted": "Some lots leave shippable stock this week: pack them first.",
        "pack-first-list.issue.text": "The pack-first list names the lots whose last day to ship under the minimum days falls this week. It is a list to work from and changes no stock.",
        "pack-first-list.job.title": "Pack these lots first this week",
        "pack-first-list.job.figures": "{lots} \u00b7 {units} \u00b7 {value}",
        "pack-first-list.job.sentence": "This week's need is expected to use {used} of these units.",
        "pack-first-list.rows.label": "See the lots",
        "pack-first-list.rows.hide": "Hide the lots",
        "pack-first-list.col.part": "Part",
        "pack-first-list.col.last-day": "Last day to ship",
        "pack-first-list.col.units": "Units",
        "pack-first-list.col.value": "Value",
        "pack-first-list.lots.one": "lot",
        "pack-first-list.lots.many": "lots",
        "pack-first-list.units.one": "unit",
        "pack-first-list.units.many": "units"
    }
}

}
