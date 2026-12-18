/// The sentences of the settings area (OcuDocket.Api.Settings), which build step 2a adds: for each setting its name, the line on
/// what it affects and, where the value needs words around it, the template of its value; the unit words the values and the
/// choices of the minimum days are written with; the words of a choice's saves and shelf life; and the words of a setting that
/// cannot be changed; and the fixed words of the screen's Settings view: its title, the labels under each choice of the minimum
/// days, the reason beside the button while the chosen value is the current one, and the progress line of the change. The
/// loading line is shell.in-place.loading and the button is log.setting.choice. A later step's setting adds its own keys here,
/// named settings.<key>.name, .affects and .value.
Class OcuDocket.Text.Settings Extends OcuDocket.Text.Catalog
{

Parameter Prefix = "settings";

Parameter Step = "2a";

XData Entries [ MimeType = application/json ]
{
    {
        "settings.minimum-days.name": "Minimum days",
        "settings.minimum-days.affects": "Shippable stock, the pack-first list, and every decision that depends on the minimum days",
        "settings.minimum-days.until-expiry": "{days} (pack until expiry)",
        "settings.humidity-threshold.name": "Humidity threshold",
        "settings.humidity-threshold.affects": "The hours that count as humid",
        "settings.humidity-threshold.value": "{value} relative humidity",
        "settings.shortest-humid-period.name": "Shortest humid period",
        "settings.shortest-humid-period.affects": "How long a humid period must last",
        "settings.shortest-humid-period.value": "{value} in a row",
        "settings.storm-look-ahead.name": "How far ahead a storm warning looks",
        "settings.storm-look-ahead.affects": "How soon a humid period must start to raise a storm warning",
        "settings.large-amount.name": "Large amount",
        "settings.large-amount.affects": "The amounts that ask first",
        "settings.unit.day": "day",
        "settings.unit.days": "days",
        "settings.unit.hour": "hour",
        "settings.unit.hours": "hours",
        "settings.unit.unit": "unit",
        "settings.unit.units": "units",
        "settings.choice.saves": "{units}, {money}",
        "settings.choice.nothing": "Nothing",
        "settings.choice.none": "None",
        "settings.row.fixed": "Set at install",
        "settings.view.title": "Settings",
        "settings.panel.saves": "Saves",
        "settings.panel.shelf-life": "Shelf life left for stores",
        "settings.panel.same": "Choose another value.",
        "settings.panel.changing": "Changing the minimum days to {days}\u2026"
    }
}

}
