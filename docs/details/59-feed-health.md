## Data feed health

[Back to the README](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)

The weather feed fetches the forecast on a schedule, and a failed fetch never breaks the screen. "Data feed health" shows how the feed is doing, so that Sam can tell whether a humidity reading that looks out of date comes from a feed that is failing. It needs the step `health-view`.

To open it, go to the home view and choose "Data feed health" under "Other views". It is the last entry there, after "Dashboards", and it is the same with the guide on or hidden.

The view is one container with one row for the weather feed. The row shows:

- the feed's name, "Weather feed";
- "Counting since": the date and time from which the counts run, in your browser's time zone;
- "Attempts": how many times the feed has tried to fetch the forecast, good or failed;
- "Errors": how many of those attempts failed;
- then one count for each type of error that has any: "No answer", "Connection refused" and "Answer that could not be read".

The readings stand side by side and wrap onto more lines where the window is narrow. They are counts and one time. The view shows no share, no percentage and no length of time, so it reads right with one attempt as with a thousand. With no attempt yet, or with no failed attempt, one line says so ("No attempt has been made yet." or "No attempt has failed.") in the place of the counts by type, and no empty table shows. With the weather source set empty and no attempt stored, that line is "The live weather feed is switched off."

It counts the attempts stored since the latest reset, or since the install when there has been no reset, and "Counting since" shows when that was (the time of the oldest stored attempt, if one is older). It follows the feed: each attempt moves the counts on the screen in place, with no reload.

![Data feed health with failed attempts: the attempts, the errors and a count for each type of error](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/feed-health-errors.png?raw=true)

This picture is from a test install whose `.env` held the line `OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid`. That address never resolves, so each attempt failed with "No answer".

- What is counted: <!-- definition: step-health-view-engine feeds.kpi.counted -->Every attempt of the weather feed that is stored, and how many of them failed, by how each failed.<!-- /definition -->
- Against what: <!-- definition: step-health-view-engine feeds.kpi.against -->Nothing: these are plain counts, not a share of a total.<!-- /definition -->
- What is left out: <!-- definition: step-health-view-engine feeds.kpi.left-out -->An attempt whose weather stations all failed to answer is recorded as good, so it is not counted as failed.<!-- /definition -->

The view is built for the idea "Add an "error stats" visualizer (graph, dashboard or KPI) to production interface" (DPI-I-772) on the InterSystems Ideas portal: https://ideas.intersystems.com/ideas/DPI-I-772.
