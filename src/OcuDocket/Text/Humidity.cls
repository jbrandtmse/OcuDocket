/// The sentences of the humidity KPI, of its tile and of task check 3 (contract/humidity.json). Server side: the KPI's name,
/// units and the three terms of its definition, and the figure it shows when there is no reading; the texts of the check's fourth
/// row, which the soft goods block gives (humidity.task.soft-goods, .and, .exposed, .unit and .units). Screen side: the words of
/// the tile in its three states (the weather source's reading and its forecast peak, the same reading gone stale, and the
/// recorded sample alone) and the labels of its fields (the tile labels the data's time "Weather data from", humidity.tile.data-from, in all
/// three states; task check 3 labels the same time "Recorded", humidity.tile.recorded-at); the title, the contest's line, the heading, the rule line and the labels of task check 3, the sentence for a
/// check with no recorded warning listed, the next step under a failed warning (a reset, where the instance has a saved copy),
/// and the words of its live part; the guide step's label and its Next line. The tile and task check 3 each have two sentences for
/// no live reading: "has not answered yet" (humidity.tile.no-live, humidity.task.no-live) where a weather source is set, and
/// "switched off" (humidity.tile.no-live-off, humidity.task.no-live-off) where the install recorded an empty source.
Class OcuDocket.Text.Humidity Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "humidity";

Parameter Step = "1";

XData Entries [ MimeType = application/json ]
{
    {
        "humidity.kpi.name": "Humidity",
        "humidity.kpi.units": "relative humidity",
        "humidity.kpi.no-value": "No reading yet.",
        "humidity.kpi.counted": "The relative humidity of the newest reading from the weather source, and the highest relative humidity its newest forecast gives for the hours from the time of its data on. With no reading from the weather source, the same two figures of the recorded sample.",
        "humidity.kpi.against": "The time of the data, shown with each figure: the time of the newest fetch from the weather source, or the time the sample was recorded. The figures from the weather source are marked stale when their data is 3 hours old or more.",
        "humidity.kpi.left-out": "Forecast hours before the time of the data and those of earlier forecasts, and the air inside the warehouse: the data is for outdoor air.",
        "humidity.tile.now": "now",
        "humidity.tile.forecast-peak": "Forecast peak: {value}",
        "humidity.tile.peak": "Peak",
        "humidity.tile.data-from": "Weather data from",
        "humidity.tile.last-reading": "Last reading: {value}",
        "humidity.tile.stale": "stale",
        "humidity.tile.no-live": "The weather source has not answered yet.",
        "humidity.tile.no-live-off": "The live weather feed is switched off.",
        "humidity.tile.recorded-sample": "Recorded sample: {value}",
        "humidity.tile.recorded": "recorded",
        "humidity.tile.recorded-at": "Recorded",
        "humidity.task.title": "Task 3, humidity alerts: the storm warning",
        "humidity.task.asks": {"text": "The contest asks for humidity data taken in from a weather source, and an issue raised when humidity is high.", "allow": ["issue"]},
        "humidity.task.heading": "Storm warning",
        "humidity.task.rule": "Raised by the rule: {threshold} or more for {hours} in a row.",
        "humidity.task.raised": "Raised",
        "humidity.task.strip-link": "See it in To do and watch",
        "humidity.task.no-live": "The weather source has not answered yet. The check above does not need it.",
        "humidity.task.no-live-off": "The live weather feed is switched off. The check above does not need it.",
        "humidity.task.none-listed": "No storm warning from the recorded sample is listed, so the check has nothing to set beside the README's answers.",
        "humidity.task.failed-next": "A reset makes it ready again.",
        "humidity.task.no-period": "The live forecast has no humid period in the next {lookAhead}: no {hours} in a row at {threshold} or more.",
        "humidity.task.soft-goods": "{groups} exposed",
        "humidity.task.and": "and",
        "humidity.task.exposed": "{units} worth {value}",
        "humidity.task.unit": "unit",
        "humidity.task.units": "units",
        "humidity.guide.label": "Humidity alerts",
        "humidity.guide.next": "Check task 3: humidity alerts."
    }
}

}
