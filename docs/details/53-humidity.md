## Task 3, humidity alerts: the storm warning

[Back to the README](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)

The contest asks for humidity data taken in from a weather source, and an issue raised when humidity is high. OcuDocket reads the forecast of the US National Weather Service for the warehouse, and the product's own KPI raises one issue for each humid period: the storm warning. Step 1 also loads a recorded sample of the same source, labeled "recorded" on the screen, and its storm warning is raised at install with no network call.

With the guide on, open "Humidity alerts" under "The four tasks" on the home view. Task check 3 sets the storm warning raised from the recorded sample beside these answers:

- Humid period starts: Monday, December 7, 2026, 02:00 UTC.
- Humid period lasts: <!-- expected: supplied/2026-12-11/humidity/humid-period.hours -->12 hours.
- Highest forecast humidity: <!-- expected: supplied/2026-12-11/humidity/humid-period.highest -->100%.

The recorded sample comes from the US National Weather Service: its forecast for the warehouse's gridpoint, CTP/109,38 (the square of the service's forecast grid that holds the warehouse's coordinates), and the latest reading of the nearby station KCXY. The sample was recorded on Saturday, December 5, 2026, 18:31 UTC. Its humid period starts on Sunday evening, December 6, in US time zones (02:00 UTC on Monday, December 7), before the data's as-of date, so the warning shows how a storm warning reads, not a storm ahead. The forecast in it had been updated at 18:21 UTC that day. The check runs on the sample, so it needs no network. The screen shows the humid period's start and the time the sample was recorded in your browser's time zone. Under the rows, task check 3 also shows the latest live reading from the weather source with its time, or says that the source has not answered yet, or, when the weather source is set empty, that the live feed is switched off.

## The humidity KPI

The last tile of the home view, on a row of its own, shows the humidity of the air outside: its figure with its source and the time of its data, live, stale or recorded. Its definition says:

What is counted:

<!-- definition: storm-warning humidity.kpi.counted -->The relative humidity of the newest reading from the weather source, and the highest relative humidity its newest forecast gives for the hours from the time of its data on. With no reading from the weather source, the same two figures of the recorded sample.<!-- /definition -->

Against which date:

<!-- definition: storm-warning humidity.kpi.against -->The time of the data, shown with each figure: the time of the newest fetch from the weather source, or the time the sample was recorded. The figures from the weather source are marked stale when their data is 3 hours old or more.<!-- /definition -->

What is left out:

<!-- definition: storm-warning humidity.kpi.left-out -->Forecast hours before the time of the data and those of earlier forecasts, and the air inside the warehouse: the data is for outdoor air.<!-- /definition -->
