/// The sentences of the storm warning (kind storm-warning, AD-28: a kind story's catalog; OcuDocket.Flow.Shape and
/// OcuDocket.Product.Analysis look up <kind>.* here). Server side: the issue's name and title (issue.name, issue.counted), the
/// text of its analysis (issue.text, and issue.replaces, the sentence added when the warning replaces an older one whose start a
/// newer forecast moved), and the texts of the warning that the Humidity area serves through the shape (the title,
/// the assumption, the fact names and the length's unit). Screen side: the sentence of a warning the product never made ready
/// (warning.failed). Both sides: the labels of a warning's source (source.recorded-sample, source.weather-source), which the screen
/// shows and the analysis text writes for its {source} (OcuDocket.Ops.IssueKpiDeclaration.Text). The kind's texts never say
/// today, tomorrow or now.
Class OcuDocket.Text.StormWarning Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "storm-warning";

Parameter Step = "1";

XData Entries [ MimeType = application/json ]
{
    {
        "storm-warning.issue.name": {"text": "Storm warning issues: a forecast humid period that is open or confirmed, one issue for each.", "allow": ["issue"]},
        "storm-warning.issue.counted": "Storm warning: high humidity is forecast at the warehouse.",
        "storm-warning.issue.text": "High humidity is forecast from {start}, for {hours} hours, up to {highest} percent. The data is from {source}, of {dataTime}. The forecast is for outdoor air. The data has no reading from inside the warehouse.",
        "storm-warning.issue.replaces": "This warning replaces the storm warning for the humid period from {replaced}: a newer forecast moved the period's start.",
        "storm-warning.warning.title": "Storm warning: high humidity for {length}, up to {highest}.",
        "storm-warning.warning.assumption": "The forecast is for outdoor air. The data has no reading from inside the warehouse.",
        "storm-warning.warning.failed": "This warning could not be made ready.",
        "storm-warning.start.name": "Humid period starts",
        "storm-warning.length.name": "Humid period lasts",
        "storm-warning.length.one": "hour",
        "storm-warning.length.many": "hours",
        "storm-warning.highest.name": "Highest forecast humidity",
        "storm-warning.source.recorded-sample": "Recorded sample",
        "storm-warning.source.weather-source": "Weather source"
    }
}

}
