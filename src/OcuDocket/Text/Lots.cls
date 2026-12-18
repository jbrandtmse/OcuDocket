/// The sentences of the next-expiring-lot call (contract/lots.json): the answer when a lot qualifies, the answer when none does,
/// and the nouns the units are counted in. It also holds the texts of task check 2 (lots.task.*): the title, the contest and request
/// lines, the copy controls, the 401 line, the command of the online demo, the run control and its progress line, the full
/// response's controls, and the check's row texts. The guide's step 6 texts are lots.guide.*.
Class OcuDocket.Text.Lots Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "lots";

Parameter Step = "1";

XData Entries [ MimeType = application/json ]
{
    {
        "lots.next-expiring.found": "Lot of {units}, expires {expiry}. As-of date used: {asOf}. Minimum days used: {minimumDays}.",
        "lots.next-expiring.none": "No lot qualifies. Skipped: {expired} expired, {tooSoon} too soon to ship, {empty} empty.",
        "lots.next-expiring.unit": "unit",
        "lots.next-expiring.units": "units",
        "lots.task.title": "Task 2: Next-expiring lot API",
        "lots.task.contest": "The contest asks for an API that returns the in-stock lot of a part that expires next, skipping expired stock and lots that expire too soon to ship.",
        "lots.task.request": "The example asks for the next-expiring lot of Candy Canes (12 ct). It gives no minimum days, so the call uses 21, as the contest states the rule.",
        "lots.task.copy-address": "Copy the address",
        "lots.task.copied": "Copied",
        "lots.task.refused": "Opened by itself in a browser, this address is refused with status 401, because the call needs the account. The README has the full command.",
        "lots.task.copy-command": "Copy the command",
        "lots.task.command-line": "This is the full command, with the demo's shared account. Opened by itself in a browser, the address is refused with status 401, because the call needs the account.",
        "lots.task.command": "curl -s -u \"{name}:{password}\" \"{address}\"",
        "lots.task.run": "Run the example",
        "lots.task.calling": "Calling the next-expiring-lot API\u2026",
        "lots.task.show": "Show the full response",
        "lots.task.hide": "Hide the full response",
        "lots.task.heading": "The example call",
        "lots.task.checked": "Next-expiring lot of Candy Canes (12 ct)",
        "lots.task.lot": "{units}, expires {expiry}",
        "lots.task.no-lot": "No lot qualifies.",
        "lots.guide.label": "Next-expiring lot API",
        "lots.guide.next": "Check task 2: next-expiring lot API.",
        "lots.guide.run": "Run the example."
    }
}

}
