/// The sentences of the guide that every area shares. Screen side: the strip under the banner (its introduction, the time, the "Next"
/// line, "Open it" and "Hide guide"), the label of each of the two parts, the three words of a step's state, the two words of the header
/// switch, and the finish with its "Run again" button and the lines that follow the guide files' own finish lines.
Class OcuDocket.Text.Guide Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "guide";

Parameter Step = "1";

XData Entries [ MimeType = application/json ]
{
    {
        "guide.strip.intro": "You are Sam, a warehouse manager, on the morning of {date}. These are the decisions your data needs from you.",
        "guide.strip.time": "About 5 minutes",
        "guide.strip.next": "Next:",
        "guide.strip.open": "Open it",
        "guide.strip.hide": "Hide guide",
        "guide.part.try": "Try a decision \u00b7 about 2 minutes",
        "guide.part.tasks": "Check the four tasks \u00b7 about 3 minutes",
        "guide.state.done": "Done",
        "guide.state.current": "Current",
        "guide.state.upcoming": "Upcoming",
        "guide.switch.on": "On",
        "guide.switch.off": "Off",
        "guide.finish.again": "Run again",
        "guide.finish.part-two": "No decision was open to try on this visit. You checked the four tasks.",
        "guide.finish.checks": "Task checks: {n} of {total} match the README.",
        "guide.finish.checks-no-data": "Task checks: {n} of {total} match the README, and {none} with no data.",
        "guide.finish.other-data": "Task checks: {total} seen. This data has no README answers.",
        "guide.finish.rules": {"text": "Every recommendation here comes from stated rules, with no AI model.", "allow": ["AI"]},
        "guide.finish.more": "There is more under \"Other views\", below the decision list."
    }
}

}
