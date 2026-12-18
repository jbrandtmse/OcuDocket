/// The fixed words of a press that the screen shares: the large-amount step's rule line and its "Go back" button, the words a
/// press shows after ten seconds, and the pieces of the notice that stands above the decision count after a press took effect. The
/// words that name the option, its amount, its agree button and its progress line are the API's own and are not here; the refusal
/// messages are `common.error.not-open` and `common.error.not-ready`. A press that gets no answer within the screen's limit of 65
/// seconds shows press.notice.no-answer-yet. A press answered 503 no-outcome (its command was not sent, or had not finished, when the
/// press deadline passed, so it may still be applied) shows press.notice.no-outcome, which says that the outcome is not known yet.
Class OcuDocket.Text.Press Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "press";

Parameter Step = "2a";

XData Entries [ MimeType = application/json ]
{
    {
        "press.step.rule": "Amounts of $10,000.00 or more ask first.",
        "press.step.back": "Go back",
        "press.progress.later": "Still working. This can take up to a minute.",
        "press.notice.done": "Done.",
        "press.notice.recorded": "Recorded.",
        "press.notice.effect": "{name}: {before} \u2192 {after}.",
        "press.notice.effect-spoken": "{name}: from {before} to {after}.",
        "press.notice.log": "See it in the decision log",
        "press.notice.no-answer-yet": "No answer from the server yet. Reload to see whether this went through.",
        "press.notice.no-outcome": "Not known yet. Your action has not finished, and it may still be applied. Wait before you press again."
    }
}

}
