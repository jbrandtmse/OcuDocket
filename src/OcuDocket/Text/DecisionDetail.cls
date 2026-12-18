/// The fixed words of an opened decision: the loading line, the label of the panel that says what is at risk, the title over the
/// options, the pills and the terms of an option, the label of the Approve button, the two forms of an effect line (as drawn and as
/// read aloud), the heading of an assumption note and the two pieces of the approval of a settled decision. The title, the deadline,
/// the figures, the facts, the notes, the option names and reasons, the rows link, the failure sentence and the name of whoever
/// approved are the API's own words and are not here.
Class OcuDocket.Text.DecisionDetail Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "decision-detail";

Parameter Step = "2a";

XData Entries [ MimeType = application/json ]
{
    {
        "decision-detail.view.loading": "Loading the decision\u2026",
        "decision-detail.panel.label": "What is at risk",
        "decision-detail.options.title": "Options",
        "decision-detail.option.cautious": "Cautious option",
        "decision-detail.option.leave-as-is": "Leave as is",
        "decision-detail.option.chosen": "Chosen",
        "decision-detail.option.effect": "Effect",
        "decision-detail.option.reason": "Reason",
        "decision-detail.option.approve": "Approve",
        "decision-detail.effect.shown": "{name}: {before} \u2192 {after}",
        "decision-detail.effect.spoken": "{name}: from {before} to {after}",
        "decision-detail.note.heading": "Assumption note",
        "decision-detail.approved.line": "Approved by {who}: {option}.",
        "decision-detail.approved.label": "Approved"
    }
}

}
