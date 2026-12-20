/// The sentences of the decision log (step 2a): the by-line of an entry for each channel, the words of a result, the two failure
/// sentences an entry that was not done is served with, the line of an effect that a job states, and the three texts of a change
/// of the minimum days. A before and after pair in a sentence is one parameter written by Formatter.Change, so no text here holds
/// the arrow. The decision log view's own words are the log.view keys (its title, the loading line, the time zone line and the empty
/// sentence) and log.entry.decision, the link of an entry to its decision.
/// log.entry.issue names the product's issue behind the decision an entry names, with the issue's uid as the placeholder issue.
Class OcuDocket.Text.Log Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "log";

Parameter Step = "2a";

XData Entries [ MimeType = application/json ]
{
    {
        "log.by.screen": "By {who}. Channel: Sam's screen.",
        "log.by.mcp": "By {who}. Channel: MCP server.",
        "log.by.api": "By {who}. Channel: API.",
        "log.result.done": "Done",
        "log.result.not-done": "Not done",
        "log.effect.line": "{name}: {change}.",
        "log.effect.nothing-changed": "Nothing was changed.",
        "log.failed.nothing-changed": "The action failed. Nothing was changed.",
        "log.failed.not-put-back": "The action failed and could not be put back.",
        "log.setting.title": "Minimum days",
        "log.setting.choice": "Change to {days} days",
        "log.setting.effect": "Minimum days: {days}. Shippable stock: {stock}.",
        "log.view.title": "Decision log",
        "log.view.loading": "Loading the decision log\u2026",
        "log.view.zone": "Times are in your time zone ({zone}).",
        "log.view.empty": "Nothing is on record yet. Each decision you approve and each job you confirm is listed here with its date and time.",
        "log.entry.issue": {"text": "Supply Chain Orchestrator raised this decision as issue {issue}, and this Approve answered its workflow task.", "allow": ["issue"]},
        "log.entry.decision": "See the decision"
    }
}

}
