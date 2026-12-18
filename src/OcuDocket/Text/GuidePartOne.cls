/// The words of the guide's Part 1, "Try a decision": the label and the "Next" line of each of its four steps. Step 1 names the
/// item to open (the largest decision, the next decision or the next job, with its served title in {title}), step 2 says what to
/// read there (the reason and the notes, the reason alone, or what a job will do), step 3 says to approve or to confirm, and step 4
/// opens the decision log. None of these lines carries a figure. Three more lines stand in for the "Next" line when nothing in the
/// order is open: on the online demo, on a local install, and on an install with no saved copy, an IPM install ("nothing.demo",
/// "nothing.local", "nothing.local-no-reset"). The finish sentences restate what was
/// seen ("finish.*"): an approved decision, a leave-as-is choice, a confirmed job, or, where the result names no figure, the result's
/// own sentence: after "You approved" for a decision, and alone for a job, whose served sentence already names the job; then the
/// sentence that says the choice is in the decision log or, after a fresh list, that the list has started fresh. Their figures,
/// titles and sentences are filled in as the screen showed them.
Class OcuDocket.Text.GuidePartOne Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "guide-part-one";

Parameter Step = "2a";

XData Entries [ MimeType = application/json ]
{
    {
        "guide-part-one.open.label": "Open a decision",
        "guide-part-one.open.first": "Open the largest decision: Stop buying parts that are already covered.",
        "guide-part-one.open.decision": "Open the next decision: {title}.",
        "guide-part-one.open.job": "Open the next job: {title}.",
        "guide-part-one.read.label": "Read the recommended option",
        "guide-part-one.read.notes": "Read the reason and the notes, then approve.",
        "guide-part-one.read.reason": "Read the reason, then approve.",
        "guide-part-one.read.job": "Read what it will do, then confirm.",
        "guide-part-one.approve.label": "Approve it",
        "guide-part-one.approve.approve": "Approve it.",
        "guide-part-one.approve.confirm": "Confirm it.",
        "guide-part-one.log.label": "Open the decision log",
        "guide-part-one.log.next": "Open the decision log.",
        "guide-part-one.nothing.demo": "Everything has been decided.",
        "guide-part-one.nothing.local": "Everything has been decided. The README says how to reset.",
        "guide-part-one.nothing.local-no-reset": "Everything has been decided.",
        "guide-part-one.finish.approved": "You approved \"{title}\". {figure} went from {before} to {after}.",
        "guide-part-one.finish.kept": "You approved \"{title}\" and kept things as they are.",
        "guide-part-one.finish.approved-said": "You approved \"{title}\". {sentence}",
        "guide-part-one.finish.confirmed": "You confirmed \"{title}\". {figure} went from {before} to {after}.",
        "guide-part-one.finish.confirmed-said": "{sentence}",
        "guide-part-one.finish.log-choice": "The choice is in the decision log.",
        "guide-part-one.finish.log-job": "It is in the decision log.",
        "guide-part-one.finish.fresh": "The list has started fresh since then."
    }
}

}
