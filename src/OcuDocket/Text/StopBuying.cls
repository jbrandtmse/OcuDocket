/// The sentences of the stop buying decision (kind stop-buying, step 2a, AD-28: a kind story's catalog; OcuDocket.Flow.Shape,
/// OcuDocket.Product.Analysis and OcuDocket.Ops.CandidateKpiDeclaration look up <kind>.* here). It holds the decision's title and
/// the words of its rows link, its two facts, the notes beside the figures they affect (the forecast and expiry notes are notes of
/// the first fact, stop-buying.fact.on-order; the cancel and defer notes say that nothing in the data states an order can be
/// canceled or deferred, or at what cost, and the defer note's second sentence says that the deferred lines still arrive after the
/// horizon), the three options (cancel, defer and keep, each with its name, agree and progress texts and record text; cancel also
/// holds its short form, reason and result), the effect line, the column headings and the words of the units, and the three keys of
/// the product's issue (issue.name, issue.counted, issue.text). The press answer is the option's
/// own name, except for cancel, whose result sentence is the one option result in the catalog.
Class OcuDocket.Text.StopBuying Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "stop-buying";

Parameter Step = "2a";

XData Entries [ MimeType = application/json ]
{
    {
        "stop-buying.issue.name": {"text": "Stop buying decision issues: one for the open stop buying decision.", "allow": ["issue"]},
        "stop-buying.issue.counted": "Decision: stop buying parts that are already covered.",
        "stop-buying.issue.text": "Parts that are already covered still have purchase order lines that nothing has shipped. Stopping those lines keeps stock that is not needed through the horizon from arriving.",
        "stop-buying.decision.title": "Stop buying parts that are already covered",
        "stop-buying.rows.label": "See the lines",
        "stop-buying.rows.hide": "Hide the lines",
        "stop-buying.fact.on-order": "Value on order for {parts} that are already covered through {horizon}: {onOrderLines} for {onOrderUnits}.",
        "stop-buying.fact.stoppable": "{lines} ({units}, {value}) can still be stopped.",
        "stop-buying.note.forecast": "This rests on the demand forecast.",
        "stop-buying.note.expiry": "Received goods carry no expiry date in the data.",
        "stop-buying.note.cancel": "Nothing in the data says an order can be canceled, or at what cost.",
        "stop-buying.note.defer": "Nothing in the data says an order can be deferred, or at what cost. The deferred lines still arrive after {horizon}.",
        "stop-buying.note.keep": "{onOrder} arrives for parts that are already losing stock to expiry.",
        "stop-buying.option.cancel.name": "Cancel the {linesShort}",
        "stop-buying.option.cancel.agree": "Agree to cancel {linesShort} worth {value}",
        "stop-buying.option.cancel.progress": "Canceling {lines}\u2026",
        "stop-buying.option.cancel.result": "You canceled {lines}.",
        "stop-buying.option.cancel.record": "Cancel the {lines} ({units}). {value} less arrives.",
        "stop-buying.option.cancel.short": "Cancel {lines}",
        "stop-buying.option.cancel.reason": "These {parts} are covered through {horizon} by shippable stock and shipments on the way, without counting what is on order. They are seasonal and their stock is already expiring, so canceling the {lines} keeps {value} more from arriving.",
        "stop-buying.option.defer.name": "Defer the {linesShort} until after {horizon}",
        "stop-buying.option.defer.agree": "Agree to defer {linesShort} worth {value}",
        "stop-buying.option.defer.progress": "Deferring {lines}\u2026",
        "stop-buying.option.defer.record": "Defer the {lines} ({units}) until after {horizon}. Nothing is canceled.",
        "stop-buying.option.keep.name": "Keep everything on order",
        "stop-buying.option.keep.agree": "Approve",
        "stop-buying.option.keep.progress": "Recording your choice\u2026",
        "stop-buying.option.keep.record": "Keep everything on order. Nothing is stopped.",
        "stop-buying.effect.on-order": "Value on order for covered parts",
        "stop-buying.col.part": "Part",
        "stop-buying.col.supplier": "Supplier",
        "stop-buying.col.ship": "Requested ship date",
        "stop-buying.col.delivery": "Requested delivery date",
        "stop-buying.col.units": "Units",
        "stop-buying.col.value": "Value",
        "stop-buying.part.one": "part",
        "stop-buying.part.many": "parts",
        "stop-buying.line.one": "purchase order line",
        "stop-buying.line.many": "purchase order lines",
        "stop-buying.short-line.one": "line",
        "stop-buying.short-line.many": "lines",
        "stop-buying.unit.one": "unit",
        "stop-buying.unit.many": "units"
    }
}

}
