/// The sentences of the weather feed's health: the KPI's (OcuDocket.Ops.FeedHealthKpi): its name, its units and the three terms of
/// its definition; and the feeds area's (OcuDocket.Api.Feeds): the feed's plain name, the name of each type of error and the three
/// one-line states that take the place of the types (no attempt, no attempt while the weather source is recorded empty, no error);
/// and the screen's own words for its view (the title that is also the "Other views" entry, the loading line and the three labels of
/// the readings, `feeds.view.*`). The catalog is on with the step health-view, as the KPI, the area and the view are.
Class OcuDocket.Text.Feeds Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "feeds";

Parameter Step = "health-view";

XData Entries [ MimeType = application/json ]
{
    {
        "feeds.kpi.name": "Weather feed attempts",
        "feeds.kpi.units": "attempts",
        "feeds.kpi.counted": "Every attempt of the weather feed that is stored, and how many of them failed, by how each failed.",
        "feeds.kpi.against": "Nothing: these are plain counts, not a share of a total.",
        "feeds.kpi.left-out": "An attempt whose weather stations all failed to answer is recorded as good, so it is not counted as failed.",
        "feeds.weather.name": "Weather feed",
        "feeds.type.no-answer": "No answer",
        "feeds.type.refused-connection": "Connection refused",
        "feeds.type.unreadable-answer": "Answer that could not be read",
        "feeds.line.no-attempt": "No attempt has been made yet.",
        "feeds.line.no-attempt-off": "The live weather feed is switched off.",
        "feeds.line.no-error": "No attempt has failed.",
        "feeds.view.title": "Data feed health",
        "feeds.view.loading": "Loading the data feed health\u2026",
        "feeds.view.counting-since": "Counting since",
        "feeds.view.attempts": "Attempts",
        "feeds.view.errors": {"text": "Errors", "allow": ["error"]}
    }
}

}
