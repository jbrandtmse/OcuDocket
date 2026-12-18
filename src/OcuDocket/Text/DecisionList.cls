/// The fixed words of the decision list on the home view: the sentence beside the count, the two column labels of a deadline group,
/// the label of a row's recommended option, the two pills of a row, and the message that says no decision is left, one wording for
/// a local install, one for a local install with the guide hidden (it also serves an install with no saved copy, an IPM install,
/// which has no reset to point to) and one for the online demo. The count, the group names, the deadlines, the money and the
/// recommended options are the API's own words and are not here.
Class OcuDocket.Text.DecisionList Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "decision-list";

Parameter Step = "2a";

XData Entries [ MimeType = application/json ]
{
    {
        "decision-list.count.line": "You decide everything. Nothing changes until you say so.",
        "decision-list.column.deadline": "Deadline",
        "decision-list.column.money": "Money at risk",
        "decision-list.row.recommended": "Recommended option",
        "decision-list.pill.failed": "Failed",
        "decision-list.pill.next-step": "Next step",
        "decision-list.none-left.local": "No decision is left. Everything on the list has been decided. The README says how to reset.",
        "decision-list.none-left.local-hidden": "No decision is left. Everything on the list has been decided.",
        "decision-list.none-left.demo": "No decision is left. Everything on the list has been decided. The list starts fresh by itself, at the time shown at the top of this screen."
    }
}

}
