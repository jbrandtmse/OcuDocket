/// The sentences of the task checks that every area shares. Server side: the area classes that mark rows (OcuDocket.Api.Marks)
/// read the line for other data here. Screen side: the heading over the four ways into the tasks, the words of the task-check
/// view (its loading line and the two column headings of its table), and the three marks with the sentence under each. The mark
/// "changed" has two words: "checks.mark.changed" where the instance has a saved copy (a Docker install, which has a reset) and
/// "checks.mark.changed-no-reset" where it has none (an IPM install).
Class OcuDocket.Text.Checks Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "checks";

Parameter Step = "1";

XData Entries [ MimeType = application/json ]
{
    {
        "checks.task.other-data": "The README's answers are for the supplied dataset as of {date}. This screen is on other data, so nothing is compared.",
        "checks.task.no-data": "No data: this check has no rows to compare.",
        "checks.ways.heading": "The four tasks",
        "checks.view.loading": "Loading the check\u2026",
        "checks.table.readme": "README",
        "checks.table.now": "Now",
        "checks.mark.matches": "Matches the README",
        "checks.mark.matches-line": "This figure is the README's.",
        "checks.mark.changed": "Changed since the last reset",
        "checks.mark.changed-no-reset": "Changed since the install",
        "checks.mark.changed-line": "A decision, a job or a change in Settings has changed the data since the list was last fresh. The README's answer is for a fresh list.",
        "checks.mark.differs": "Differs from the README",
        "checks.mark.differs-line": "Nothing has changed the data, and this figure is not the README's."
    }
}

}
