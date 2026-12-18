/// The sentences of the shipping rule decision (kind shipping-rule, step 2a, AD-28: a kind story's catalog; OcuDocket.Flow.Shape,
/// OcuDocket.Product.Analysis and OcuDocket.Ops.CandidateKpiDeclaration look up <kind>.* here). It holds the decision's title and
/// the words of its rows link, its three facts, the notes beside the figures they affect (the expired-stock note,
/// shipping-rule.note.expired-apart, is a note of the first fact, shipping-rule.fact.expiring), the four options (keep-21,
/// relax-14, relax-7 and relax-0, each with its name, agree and progress texts and record text; the recommended one also holds
/// its short form and reason), the effect line, the column headings and the words of the units, and the three keys of the
/// product's issue (issue.name, issue.counted, issue.text). The keep option also holds the answer sentence
/// (shipping-rule.option.keep-21.result); a relax option has none, and its answer reads the option's name.
Class OcuDocket.Text.ShippingRule Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "shipping-rule";

Parameter Step = "2a";

XData Entries [ MimeType = application/json ]
{
    {
        "shipping-rule.issue.name": {"text": "Shipping rule decision issues: one for the open shipping rule decision.", "allow": ["issue"]},
        "shipping-rule.issue.counted": "Decision: keep or relax the 3-week shipping rule.",
        "shipping-rule.issue.text": "Stock will expire unused under the 3-week rule. A lower minimum days would save some of it.",
        "shipping-rule.decision.title": "Keep or relax the 3-week shipping rule",
        "shipping-rule.rows.label": "See the lots",
        "shipping-rule.rows.hide": "Hide the lots",
        "shipping-rule.fact.expiring": "{lots} holding {units} will expire within {minimumDays} and cannot ship.",
        "shipping-rule.fact.with-expired": "Counting the {expired} of expired stock too, {total} of stock on hand cannot ship.",
        "shipping-rule.fact.shelf-life": "The longest delivery to a store took {longest}, so {m14} leaves stores at least {left14}, {m7} leaves {left7}, and packing until expiry leaves none.",
        "shipping-rule.note.expired-apart": "Expired stock is not in this figure. It is shown separately.",
        "shipping-rule.note.saves": "Saves {units}, {amount}. Shelf life left for stores: {left}.",
        "shipping-rule.note.saves-none-left": "Saves {units}, {amount}. Shelf life left for stores: none.",
        "shipping-rule.note.saves-nothing": "Saves nothing. Shelf life left for stores: {left}.",
        "shipping-rule.note.rule-given": "The contest states the 3-week rule as given.",
        "shipping-rule.note.forecast": "The savings rest on the demand forecast.",
        "shipping-rule.note.whole-dollars": "Savings are rounded to the nearest dollar.",
        "shipping-rule.note.rest": "No minimum days saves the rest of the stock that expires unused: {rest} as of {asOf}.",
        "shipping-rule.option.keep-21.name": "Keep the 3-week rule",
        "shipping-rule.option.keep-21.agree": "Approve",
        "shipping-rule.option.keep-21.progress": "Recording your choice\u2026",
        "shipping-rule.option.keep-21.record": "Keep the 3-week rule.",
        "shipping-rule.option.keep-21.result": "You kept the 3-week rule. Nothing was changed.",
        "shipping-rule.option.keep-21.short": "Keep the 3-week rule",
        "shipping-rule.option.keep-21.reason": "OcuDocket recommends keeping {minimumDays}.",
        "shipping-rule.option.relax-14.name": "Relax to 14 days",
        "shipping-rule.option.relax-14.agree": "Agree to {minimumDays}: saves {amount}",
        "shipping-rule.option.relax-14.progress": "Changing the minimum days to {days}\u2026",
        "shipping-rule.option.relax-14.record": "Relax the minimum days to {minimumDays}.",
        "shipping-rule.option.relax-7.name": "Relax to 7 days",
        "shipping-rule.option.relax-7.agree": "Agree to {minimumDays}: saves {amount}",
        "shipping-rule.option.relax-7.progress": "Changing the minimum days to {days}\u2026",
        "shipping-rule.option.relax-7.record": "Relax the minimum days to {minimumDays}.",
        "shipping-rule.option.relax-0.name": "Pack until expiry",
        "shipping-rule.option.relax-0.agree": "Agree to {minimumDays}: saves {amount}",
        "shipping-rule.option.relax-0.progress": "Changing the minimum days to {days}\u2026",
        "shipping-rule.option.relax-0.record": "Relax the minimum days to {minimumDays}.",
        "shipping-rule.effect.minimum-days": "Minimum days",
        "shipping-rule.col.part": "Part",
        "shipping-rule.col.units": "Units",
        "shipping-rule.col.value": "Value",
        "shipping-rule.col.expiry": "Expiry date",
        "shipping-rule.lot.one": "lot",
        "shipping-rule.lot.many": "lots",
        "shipping-rule.unit.one": "unit",
        "shipping-rule.unit.many": "units",
        "shipping-rule.day.one": "day",
        "shipping-rule.day.many": "days"
    }
}

}
