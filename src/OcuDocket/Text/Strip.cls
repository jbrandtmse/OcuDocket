/// The fixed words of the "To do and watch" strip on the home view: its title, the kind pills of a job, the pack-first list, a
/// warning and a recorded warning, the pill of a confirmed job, Confirm, the labels of a warning's start and of its source fields,
/// the sentence of a warning that could not be made ready, and the one pattern that joins a soft goods group's served figures. A
/// job's title, figures, sentence and failure, a warning's title and assumption, the soft goods sentence, and every group's name and
/// figures are the API's own words and are not here.
Class OcuDocket.Text.Strip Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "strip";

Parameter Step = "2a";

XData Entries [ MimeType = application/json ]
{
    {
        "strip.todo.title": "To do and watch",
        "strip.pill.job": "Job",
        "strip.pill.list": "List",
        "strip.pill.warning": "Warning",
        "strip.pill.recorded": "recorded",
        "strip.pill.confirmed": "confirmed",
        "strip.job.confirm": "Confirm",
        "strip.warning.starts": "Starts",
        "strip.warning.recorded-sample": "Recorded sample",
        "strip.warning.recorded": "Recorded",
        "strip.warning.sample": "This warning comes from a recorded sample and shows how a storm warning reads, not a storm ahead.",
        "strip.warning.weather-source": "Weather source",
        "strip.warning.failed": "This warning could not be made ready.",
        "strip.soft-goods.group": "{name}: {units}, {value}."
    }
}

}
