/// The words of the decision list that the API writes: the count's nouns, the names of the three deadline groups, the line
/// of an empty Today group and the sentence on the decisions left after an Approve. The screen's own fixed words of the list are in OcuDocket.Text.DecisionList.
Class OcuDocket.Text.Decisions Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "decisions";

Parameter Step = "2a";

XData Entries [ MimeType = application/json ]
{
    {
        "decisions.count.one": "decision",
        "decisions.count.many": "decisions",
        "decisions.count.none": "No decisions",
        "decisions.left.one": "1 decision left.",
        "decisions.left.many": "{n} decisions left.",
        "decisions.left.none": "No decision is left.",
        "decisions.group.today": "Today",
        "decisions.group.this-week": "This week",
        "decisions.group.later": "Later",
        "decisions.today.none": "Nothing is due today.",
        "decisions.today.week-one": "Nothing is due today. 1 decision is due this week.",
        "decisions.today.week-many": "Nothing is due today. {count} decisions are due this week."
    }
}

}
