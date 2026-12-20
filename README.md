# OcuDocket

## TL;DR

On the contest's data, the largest decision on Sam's list is "Stop buying parts that are already covered": <!-- expected: supplied/2026-12-11/stop-buying/stop-buying.stoppable.value -->$343,457.50 at risk, deadline Sunday, December 13, 2026. Sam approves the recommended option, and OcuDocket cancels <!-- expected: supplied/2026-12-11/stop-buying/stop-buying.stoppable.lines -->172 purchase order lines in Supply Chain Orchestrator's own data. The value on order for covered parts goes from <!-- expected: supplied/2026-12-11/step-2a-engine/supply.covered.on-order.value -->$415,894.50 to <!-- expected: supplied/2026-12-11/stop-buying/stop-buying.after.value -->$72,437.00, and the decision log keeps both figures.

OcuDocket is a decision list for Sam, the warehouse manager in the Holiday Rush scenario, built on InterSystems Supply Chain Orchestrator. Each decision is one of the product's issues, and Approve goes through the product's workflow and its data API, so the real change is made in the product's data. If a change fails, OcuDocket puts back what it already changed. Every decision is logged with its effect before and after. The recommendations come from stated rules, run as Embedded Python inside IRIS, with no AI model: five kinds of decisions, each with its figures, options and deadline, plus three warehouse jobs and a storm warning.

It installs with one command in Docker or with IPM, and it has an online demo at https://demo.ocudocket.com/.

![The decision list: the open decisions grouped by deadline under Today and This week, each with its deadline, money at risk and recommended option](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/decision-list.png?raw=true)

![One decision: the money at risk, the deadline and the facts behind them, with its options and the recommended option's reason](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/decision-options.png?raw=true)

![The decision log: each approved decision with its effect before and after](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/decision-log.png?raw=true)

## How it uses Supply Chain Orchestrator

The rules and the screen are OcuDocket's own. The issues, their analysis, the workflow, the KPI framework and the data are Supply Chain Orchestrator's. [How OcuDocket is built](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/architecture.md) has the diagram of a decision's life.

| What OcuDocket does | Supply Chain Orchestrator feature | Where in the code |
| --- | --- | --- |
| Records for the decisions, jobs and warnings that the rules find, and for the weather readings and the settings | Data model: five custom objects and one custom attribute, made through the data model API | [`CustomObjectDeclaration.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/CustomObjectDeclaration.cls), [`DataModel.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/DataModel.cls) |
| One issue for each decision, job and warning | Issue management: nine issue KPIs (KPIs that generate issues), each over a cube of those records | [`IssueKpiDeclaration.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/IssueKpiDeclaration.cls), [`Issues.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Issues.cls) |
| A decision's options and its recommended option | Issue analysis: a business process writes the root cause, an action scenario for each option and the recommendation | [`Analysis.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Analysis.cls) |
| The wait for Sam, and Approve | Workflow: the process sends a workflow task, and the product's decision call (`completeissueworkflow`) resumes it with the option Sam chose | [`WorkflowItem.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/WorkflowItem.cls), [`Issues.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Issues.cls) |
| The change, row by row; if a row fails, the rows already changed are put back (one limit is stated under "No Undo") | Data API: one call for each record | [`Executor.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Flow/Executor.cls), [`DataApi.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/DataApi.cls) |
| Task 1: the on-time share of each supplier | Analytics Cube and Business KPI: OcuDocket's own cube and two KPIs, defined and read through the KPI API | [`OnTime.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/BI/OnTime.cls), [`OnTimeKpi.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/OnTimeKpi.cls), [`Kpis.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Kpis.cls) |
| Task 2: the next-expiring lot | SCO inventory data behind an IRIS REST API | [`Lots.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Api/Lots.cls) |
| Task 3: humidity readings in, an issue out | Data Integration, Business KPI and Issue Management: a business service of the production fetches the forecast, the readings are kept in a custom object, and an issue KPI raises one issue for each humid period | [`Weather.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Flow/Weather.cls), [`StormWarningKpi.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/StormWarningKpi.cls) |
| Task 4: the warehouse KPIs and the dashboard | Analytics Cube, Business KPI and Dashboard: KPIs over OcuDocket's own cubes, shown as tiles and on an IRIS BI dashboard | [`KpiDeclaration.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Ops/KpiDeclaration.cls), [`Dashboards.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/BI/Dashboards.cls) |
| Where it runs | Interoperability production: eight items added to the product's own production. One of them, a single job, applies the changes one at a time | [`Production.cls`](https://github.com/jbrandtmse/OcuDocket/blob/main/src/OcuDocket/Product/Production.cls) |

The online demo does not serve the product's own pages, so these pictures are from a local install:

![One decision as Supply Chain Orchestrator holds it: the issue, its options and the workflow task that waits for a choice](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/sco-issue-options.png?raw=true)

![The product's interoperability production with OcuDocket's items](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/sco-production-items.png?raw=true)

![One purchase order line in the product's data before an approval and after it](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/sco-order-line-before-after.png?raw=true)

## Five minutes as Sam

Sam manages the warehouse. On a Monday morning in December, Sam opens OcuDocket, on the demo at https://demo.ocudocket.com/ocudocket/ or on a local install at http://localhost:52773/ocudocket/, to see what needs deciding.

1. Sam signs in. The header shows the date the data is as of: a Friday, the day the contest's data was taken. OcuDocket works the list for that day, whichever day Sam opens it. The guide says what to do next: "Open the largest decision: Stop buying parts that are already covered."
2. Sam opens the decision marked "Next step" on the list. The decision says how much money is at risk and by when, and "See the lines" lists the purchase order lines that can still be stopped. The recommended option cancels them; the cautious option defers them until after the horizon.
3. Sam reads the reason, presses "Approve" on the recommended option and agrees to the amount. The change is not instant, and the screen shows its progress.
4. Back on the home view, OcuDocket says "Done." with the value on order for the covered parts before and after, and the decision count shows "Changed": one decision fewer is open.
5. Sam opens "See it in the decision log". The entry says what Sam chose, with its effect before and after. There is no Undo: the decision stands until a reset.
6. Then one warehouse task: under "The four tasks", Sam opens "Warehouse dashboard" (https://demo.ocudocket.com/ocudocket/#/warehouse-dashboard, local: http://localhost:52773/ocudocket/#/warehouse-dashboard). Task check 4 sets this README's figure for each KPI of task 4 beside its figure now and marks any that changed since the last reset.

## Why I built this

The contest asks a simple question: would Sam use this on a Monday morning in December? I didn't think another dashboard would answer it. By Monday, Sam already knows something is wrong. What Sam needs is to know what to do about it, why, and by when.

Supply Chain Orchestrator already has the machinery for that part: it raises issues, analyzes them and runs a workflow toward a decision. I wanted to build on it. OcuDocket turns the warehouse's data into a short list of decisions, each with its figures, its options and a deadline, and every recommendation shows the numbers and the reason behind it.

I also wanted Approve to mean something. When Sam approves, OcuDocket makes the real change in the product's data. If a change fails, it puts back what it already changed, and every decision is logged with its effect before and after. There is no Undo, so the log matters.

I chose stated rules over an AI model on purpose. A warehouse manager should be able to read why a recommendation was made and check it against the data. The rules run as Embedded Python inside IRIS, and the install needs no key or sign-up.

## How this was built

I built OcuDocket with Claude Code agents, working to the BMAD Method. A brief, a requirements document, a UX design and an architecture came before any code. Then the work went story by story, and each story was specified, built, reviewed and tested before the next.

The idea, the product decisions and the final review are mine. The agents wrote most of the code and the tests.

The working records are in this repository on purpose, so that you can see how it was made:

- `_bmad-output/planning-artifacts/`: the brief, the requirements, the UX design, the architecture and the epics. They are planning documents for a contest entry, and they say so plainly, goals included.
- `_bmad-output/implementation-artifacts/`: a specification for each story with its review findings, the logs of each run, and the ledger of deferred work, with what was accepted and left as it is.
- `docs/handoff/`: the hand-over document the build started from.
- `_bmad/`, `.claude/` and `CLAUDE.md`: the method's settings and the rules the agents worked under.

None of this is part of the product. The Docker image and the IPM package do not contain these folders.

## How it was tested

[![Online demo check](https://github.com/jbrandtmse/OcuDocket/actions/workflows/demo-check.yml/badge.svg)](https://github.com/jbrandtmse/OcuDocket/actions/workflows/demo-check.yml)

The repository holds 1,329 ObjectScript test methods, 1,972 Python tests and 1,491 tests of the screen. Before the release, this README's install commands were run as written on clean GitHub-hosted runners, with Docker on Linux x86_64 and arm64 and with IPM on x86_64, and on each runner the four task checks matched this README's figures: see [Tested on](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/41-tested-on.md) and the records in [`docs/rehearsal/`](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/rehearsal/). This badge is a scheduled check that asks the online demo for its sign-in, its status and its four task checks. GitHub starts it every few hours.

## Bonus Table

Each row is subject to the contest's published bonus definitions.

| Bonus Title | Proof | Added |
| --- | --- | --- |
| Build Your Own Dataset | OcuDocket adds tables of its own to the product's data model and works from them: five custom objects (`OcuCandidate`, `OcuHumidPeriod`, `OcuHumidityReading`, `OcuFeedEvent` and `OcuSetting`) and one new column, `ocuChasedTime`, on the product's `SupplyShipment`. Its own data for the new table `OcuHumidityReading` is `data/weather-sample-readings.json`: 80 humidity readings recorded from the US National Weather Service, which the install loads. The storm warning labeled "recorded" on Sam's screen is raised from those rows, and the job "Chase overdue shipments" writes and reads the new column. There is also a second dataset in `data/second/`, made by OcuDocket's own dataset generator (`python/ocudocket_tools/generator.py`): the supplied catalog with its own orders, stock, shipments, demand, prices and dates. It installs with `OCUDOCKET_DATASET=second` (see "A second dataset"). | + |
| Business Intelligence Visualization | A Tableau Desktop workbook, `bi/tableau/OcuDocket.twb`, with the dashboard "Late shipments and the sales orders they hold up". Sam picks a supplier and sees its late shipments and the sales orders they hold up, to decide which supplier to call. It reads two of OcuDocket's three read-only SQL views over a read-only account (see "[Tableau](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/16-tableau.md)"). [This picture](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/tableau-late-shipments.png) shows the dashboard with a supplier picked. | + |
| Embedded Python | OcuDocket's rules (every decision, job and warning) are Python packages in `python/` that IRIS runs as Embedded Python through `OcuDocket.Rules.Bridge`. So do the weather feed and the dataset generator (`##class(OcuDocket.Ops.Generator).Run`). | + |
| Docker Container Usage | `./install.sh` (or `docker compose up -d`) runs OcuDocket on the required Supply Chain Orchestrator Community Edition image. "Five minutes as Sam" walks one warehouse task after the install. | + |
| IPM Package Deployment | `zpm "install ocudocket"` installs the package published with the Open Exchange listing from the community package registry, in place of the `zpm "load /tmp/ocudocket"` line of "Install into your own instance with IPM". If the package manager has no repository yet, run `zpm "repo -r -n registry -url https://pm.community.intersystems.com/"` first. To verify the install: `Write ##class(OcuDocket.Core.SavedCopy).IsReady()` prints 1, and the install prints a `CHECK` line for each of the 17 tables and each reference figure (see "Install into your own instance with IPM"). | + |
| Online Demo | https://demo.ocudocket.com/: press "Enter the demo" on its sign-in page; no account or password is needed. Some controls are switched off on the demo and listed under "The online demo". | + |
| Implement an InterSystems Community Idea | "[Data feed health](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/59-feed-health.md)" implements the idea DPI-I-772, "Add an "error stats" visualizer (graph, dashboard or KPI) to production interface": https://ideas.intersystems.com/ideas/DPI-I-772. The interface is OcuDocket's weather feed, a business service of the product's interoperability production, and the view is a KPI of the product's KPI framework over a cube of the feed's attempts. It counts the attempts and the errors by type, so Sam can tell whether a humidity reading that looks old comes from a failing feed. [This picture](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/feed-health-errors.png) shows the view with failed attempts by type. | + |
| Find a Bug in Supply Chain Orchestrator | https://github.com/intersystems-community/sco-bug-reports/issues/7 and https://github.com/intersystems-community/sco-bug-reports/issues/8 | + |
| Complete the Survey | The contest survey was completed on December 19, 2026, with this entry's Open Exchange link. | + |
| First Article on Developer Community | [From issue to decision: what happens after Supply Chain Orchestrator raises an issue](https://community.intersystems.com/post/issue-decision-what-happens-after-supply-chain-orchestrator-raises-issue) | + |
| Second Article on Developer Community | [Three arrival dates, one delivery record: the back-test behind OcuDocket's estimated arrival](https://community.intersystems.com/post/three-arrival-dates-one-delivery-record-back-test-behind-ocudockets-estimated-arrival) | + |

## A reviewer's three-minute tour

What OcuDocket does, and where to see it:

- Approve makes the real change in the product's data. If a write fails, OcuDocket puts back what it already changed (one limit is stated under "No Undo"). Step 3 approves a decision.
- Every decision is logged with its effect before and after, and it stands until a reset: there is no Undo. Step 4 opens the log.
- A decision that rests on the demand forecast says so and offers a "Cautious option". Step 2 opens one.
- The back-test of the arrival estimates is published: see the section "The back-test of the arrival estimates".
- An optional MCP server lets an MCP client read the list and approve a decision: see the section "MCP server".
- Five kinds of decisions sit on one list, grouped by deadline. Step 1 opens it.

The steps work on the online demo (press "Enter the demo") and on a local install (the account `sam`, the password `ocudocket`, and the port that `./install.sh` printed).

1. **The decision list.** Open https://demo.ocudocket.com/ocudocket/ (local: http://localhost:52773/ocudocket/): the open decisions sit under "Today", "This week" and "Later". When a part is short today, its decision is which of the lines due now ship whole and which wait: an order counts as due on the date the store requested, because OcuDocket takes the requested dates as the promise to the store and does not use the dataset's committed dates.
2. **One decision.** Open https://demo.ocudocket.com/ocudocket/#/decisions/stop-buying__all (local: http://localhost:52773/ocudocket/#/decisions/stop-buying__all), the decision the guide calls the largest. The main number of every decision opens the rows behind it: here "See the lines" opens the purchase order lines. The options include a "Cautious option", and the recommended option gives its reason. On the demo, if someone has already approved it, it is back once the list starts fresh (see "The online demo").
3. **Approve.** Press "Approve" on the recommended option and agree to the amount. This is not instant: the product's decision call takes about five seconds, and then OcuDocket writes each line through the product's data API and works the list again. After ten seconds the screen says "Still working. This can take up to a minute." The home view says "Done." with the value on order for the covered parts before and after, and the decision count shows "Changed".
4. **The decision log.** Open https://demo.ocudocket.com/ocudocket/#/log (local: http://localhost:52773/ocudocket/#/log): the approval is the newest entry, with its effect before and after.
5. **The four task checks.** With the guide on, each task check sets the README's figures beside the figures now and marks each row "Matches the README", "Changed since the last reset" or "Differs from the README". The section "The four tasks" links all four.
6. **Tableau.** On a local install with Tableau turned on, open `bi/tableau/OcuDocket.twb` in Tableau Desktop for the dashboard "Late shipments and the sales orders they hold up". See [Tableau](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/16-tableau.md).

## The four tasks

With the guide on, each contest task has a task check under "The four tasks" on the home view, and each task has its own page with the figures it checks:

- **Task 1, the on-time KPI.** Each supplier's on-time share comes from two raw KPIs of the product's KPI framework: its delivered shipments, and those delivered on time. OcuDocket works the share from the two counts, because the product's percentage KPI rounds its value up to a whole percent. Task check: "Supplier performance KPI", https://demo.ocudocket.com/ocudocket/#/supplier-kpi (local: http://localhost:52773/ocudocket/#/supplier-kpi). Page: [Task 1: the supplier performance KPI](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/51-on-time.md).
- **Task 2, the next-lot API.** `GET /ocudocket/api/v1/lots/next-expiring` answers with the lot of a part that expires next and can still ship. Task check: "Next-expiring lot API", https://demo.ocudocket.com/ocudocket/#/next-expiring-lot (local: http://localhost:52773/ocudocket/#/next-expiring-lot). Page: [Task 2: the next-expiring-lot API](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/52-lots.md).
- **Task 3, the humidity issue.** OcuDocket reads the weather forecast for the warehouse, and the product's own KPI raises one issue for each humid period: the storm warning. It is a warning and not a decision: the data has no storage zones, no flag for goods that humidity harms and no reading from inside the warehouse, so the warning states how much soft goods stock is exposed and offers no option. Task check: "Humidity alerts", https://demo.ocudocket.com/ocudocket/#/humidity-alerts (local: http://localhost:52773/ocudocket/#/humidity-alerts). Page: [Task 3, humidity alerts: the storm warning](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/53-humidity.md).
- **Task 4, the warehouse dashboard.** The warehouse KPIs, each defined over a cube, are tiles under the decision list. Task check: "Warehouse dashboard", https://demo.ocudocket.com/ocudocket/#/warehouse-dashboard (local: http://localhost:52773/ocudocket/#/warehouse-dashboard). Page: [Warehouse KPIs](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/58-warehouse-kpis.md).

This command asks for Candy Canes (12 ct), part `PART001`:

<!-- ci-run: api-next-expiring -->
```sh
curl -s -u sam:ocudocket "http://localhost:52773/ocudocket/api/v1/lots/next-expiring?part=PART001"
```

If `./install.sh` printed another port, use that port here and in the other commands of this README.

## The online demo

On the online demo, `https://demo.ocudocket.com/`, some controls are switched off. In the IRIS BI portal, search is off, and so are a pivot's sorting and paging. In Superset, Refresh dashboard is off: reload the page instead. A local install has all of them.

On the online demo, the list starts fresh 10 minutes after the last change; the header shows when.

## Install

OcuDocket runs only on InterSystems Supply Chain Orchestrator. You need Docker with Docker Compose, and a free host port. The install uses the Supply Chain Orchestrator Community Edition image `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`; Docker fetches it on the first install when it is not already there. The install needs internet access to github.com: it fetches the supplied dataset's 17 files from the contest's GitHub repository at a pinned commit (from github.com and raw.githubusercontent.com), and checks each file's SHA-256 against the dataset's manifest before it loads anything.

Get the repository:

```text
git clone https://github.com/jbrandtmse/OcuDocket.git
cd OcuDocket
```

Then run this in the repository's folder:

<!-- ci-run: install -->
```sh
./install.sh
```

The script checks that Docker runs, picks a free host port once (52773, or the next free one) and pins it in `.env`, starts OcuDocket, waits until it is healthy and prints the address, for example `http://localhost:52773/ocudocket/`. The first start restarts the container once, on purpose; the script keeps waiting.

With the images already there, the command took between 2 min 18 s and 3 min 7 s in four installs on clean GitHub-hosted runners, on Linux x86_64 and arm64 ([the records of those installs](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/41-tested-on.md)).

`./install.sh` also builds and starts Apache Superset, on a second host port, after it has started OcuDocket. If Superset cannot be built or does not become healthy, the script still prints OcuDocket's address and OcuDocket runs, but the script ends with exit code 1. To install without Superset, put the line `COMPOSE_PROFILES=` in `.env` before the first install. See [Superset](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/15-superset.md).

Sign in with the account `sam` and the password `ocudocket`. To use another account name, password, as-of date or port, create a file named `.env` in the repository's folder before you install, with the lines you want to change:

```text
OCUDOCKET_USER=sam
OCUDOCKET_PASSWORD=ocudocket
OCUDOCKET_AS_OF=2026-12-11
#OCUDOCKET_WEB_PORT=52773
```

`.env.example` lists these values and more that you can set. The as-of date is set at install only; the default is Friday, December 11, 2026.

An install with a later as-of date works from the same data: the dataset cannot know what arrived or shipped after its snapshot date, Friday, December 11, 2026.

OcuDocket's live weather feed asks the US National Weather Service for the warehouse's forecast and latest readings every 10 minutes by default. To install without it, put the line `OCUDOCKET_WEATHER_SOURCE=` in `.env` before you install; the feed then makes no call.

Windows through WSL 2 is not tested.

### With no bash

Where there is no bash, run this in the repository's folder:

<!-- ci-run: no-bash -->
```sh
docker compose up -d
```

When `docker compose ps` shows the container as healthy, open `http://localhost:52773/ocudocket/`. This path uses port 52773 and does not pick another one.

### Try a warehouse task

Once you are signed in, try a warehouse task: with the guide on, open "Warehouse dashboard" under "The four tasks" on the home view. Task check 4 sets this README's figure for each KPI of task 4 beside its figure now. "Five minutes as Sam" walks the same task after a decision.

## Install into your own instance with IPM

If you run your own instance of the Supply Chain Orchestrator Community Edition image `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`, you can install OcuDocket into it with the InterSystems Package Manager (IPM) instead of Docker Compose. Use a clean instance of that image. It does not install on plain InterSystems IRIS.

### From the package registry

In the `SC` namespace of an instance that has the package manager, one line installs the package published with the Open Exchange listing:

```text
zpm "install ocudocket"
```

If the package manager has no repository yet, run `zpm "repo -r -n registry -url https://pm.community.intersystems.com/"` first. If the instance has no package manager, do the copy and the two `%SYS` lines of "From this folder" first, then run the line above in place of `zpm "load /tmp/ocudocket"`. What the install does then is the same both ways, and "What the install does" below describes it.

### From this folder

Copy this folder to `/tmp/ocudocket` on the machine that runs the instance. If the instance runs in a container, the folder must be visible inside it at that path.

Open a terminal session in the `%SYS` namespace and run the next two lines. They load the package manager from this folder and map it into the `SC` namespace:

<!-- ci-run: ipm-manager -->
```objectscript
Do $SYSTEM.OBJ.Load("/tmp/ocudocket/docker/ipm/zpm-0.10.10.xml", "ck-d")
Do ##class(%IPM.Main).Shell("enable -map -ns SC -q")
```

Then open a terminal session in the `SC` namespace and run:

<!-- ci-run: ipm-package -->
```objectscript
zpm "load /tmp/ocudocket"
```

### What the install does

The install needs internet access to github.com: it fetches the dataset's files at a pinned commit and checks each file's SHA-256 before it loads anything.

The install loads the supplied dataset and the bill of materials, and checks every row count against the dataset's manifest. The terminal shows one line starting with `CHECK` for each of the 17 tables that matches. It compares the reference figures before it reports done: it works out each figure that the files under `expected/` give for the dataset and the as-of date, and the terminal shows one more line starting with `CHECK` for each figure that matches.

On an instance that already holds the supplied dataset, or its main tables without the bill of materials, it loads only what is missing and replaces or deletes nothing. For example, if the product's own loader filled the main tables but not the bill of materials, it loads the bill of materials only.

Any other state stops the install with this message, and nothing is installed:

> This instance already holds data other than the supplied dataset, so OcuDocket was not installed. Install OcuDocket on a clean instance of the required image, containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3.

The message names the first table that does not match. A table that differs from the manifest after the load also stops the install, with a message that names the table, its file and both row counts.

If a file cannot be fetched, or differs from the manifest, the install stops with a message that names the file, and nothing is installed.

A figure that differs from the files under `expected/` stops the install with a message that names the first figure that differs and says to install on a clean instance of the required image. An instance that held data before the install, with no reference figures to compare it with, stops in the same way.

The install ends before OcuDocket is ready: one last step runs in the background after `zpm` returns, and until it has passed, every press is refused and changes nothing. To see whether it has passed, run `Write ##class(OcuDocket.Core.SavedCopy).IsReady()` in the `SC` namespace: it prints 1 once it has, and 0 while it has not. If it keeps printing 0, the install did not finish: install again on a clean instance of the image. `zw ^OcuDocket.Config("afterInstall")` shows `passed` or `failed` and the step's lines; after a failed step, install again on a clean instance of the image. Once it has passed, open `/ocudocket/` on the instance's web server, for example `http://localhost:52773/ocudocket/`, and sign in with the account `sam` and the password `ocudocket`.

Once OcuDocket is ready, its live weather feed asks the US National Weather Service for the warehouse's forecast and latest readings every 10 minutes by default. The install reads the weather source from the environment variable `OCUDOCKET_WEATHER_SOURCE` of the session that runs `zpm`; with that variable set to an empty value, the feed makes no call.

The IPM install has no saved copy and no reset. To start again, install on a clean instance of the image.

The MCP server is a separate, optional piece that this package does not install.

## Reset

To return OcuDocket to its just-installed state, run this in the repository's folder:

<!-- ci-run: reset -->
```sh
./reset.sh
```

A reset puts back the copy saved at the end of the install. It keeps the as-of date and clears everything done since: an account created after the install is gone, and so is every change made on the screen.

It restarts the container, waits until OcuDocket is healthy and prints one line. The screen is usable again within 60 seconds. For those seconds the screen shows the failure notice with "Try again".

If the reset cannot be done, for example because the volume is full, the script prints the reason and stops with exit code 1.

## API

Every call needs a sign-in, on every install. Sign in with the platform's own calls: `POST /ocudocket/api/login` (a name and a password), `POST /ocudocket/api/refresh` (with `grant_type` set to `refresh_token`) and `POST /ocudocket/api/logout`. HTTP Basic also works.

This call reads the status of your instance:

<!-- ci-run: api-status -->
```sh
curl -s -u sam:ocudocket http://localhost:52773/ocudocket/api/v1/status
```

The published contract is [`contract/ocudocket-api.json`](https://github.com/jbrandtmse/OcuDocket/blob/main/contract/ocudocket-api.json) (OpenAPI 3.1) in this repository.

## The decision list, the strip and the decision log

These calls read what OcuDocket lists. They change nothing, and each one needs the account the install creates. The published contract, `contract/ocudocket-api.json`, holds every field and every error.

The decision list gives the open decisions grouped by deadline, with the count of the open ones and the failed ones marked:

<!-- ci-run: api-decisions -->
```sh
curl -s -u sam:ocudocket "http://localhost:52773/ocudocket/api/v1/decisions"
```

One decision is read by the `uid` its row in the list carries. The uid below is the first kind's; use a uid from your list:

<!-- ci-run: api-decision -->
```sh
curl -s -u sam:ocudocket "http://localhost:52773/ocudocket/api/v1/decisions/stop-buying__all"
```

A uid that is not on the list gets the error `not-found`.

The strip gives the jobs, then the warnings, in a fixed order:

<!-- ci-run: api-strip -->
```sh
curl -s -u sam:ocudocket "http://localhost:52773/ocudocket/api/v1/strip"
```

The decision log gives every decision that was made, newest first:

<!-- ci-run: api-log -->
```sh
curl -s -u sam:ocudocket "http://localhost:52773/ocudocket/api/v1/log"
```

The rows behind a decision's or a job's main number open from the `rows.path` the decision or the job carries (`/v1/decisions/{uid}/rows` or `/v1/strip/{uid}/rows`). The rows are worked when that path is read, with the as-of date they were worked for.

## No Undo

There is no Undo. An approved decision stands until a reset.

No call, command or screen of OcuDocket takes an action back. A decision you approved, including one you chose to leave as it is, and a job you confirmed stay as they are. So does a decision or a job that was withdrawn because the data no longer called for it, or that failed. None of them comes back to be decided again, even when the data calls for it again later.

A reset is the only way back: `./reset.sh` (see "Reset") puts back the copy saved at the end of the install, with every decision and job as it was then.

Approve has one limit: a write that times out and that the product commits late can leave one row changed.

## MCP server

OcuDocket has an optional MCP server, so that an MCP client can read the decision list and approve a decision. Its six tools are the decision list, one decision, the next-expiring lot for a part, the on-time share by supplier, the storm warning, and Approve. Each tool calls OcuDocket's API, so the client gets the same decisions, order and figures as Sam's screen. The tools that read return the API's answer as JSON, except that the on-time share tool keeps only the on-time share by supplier. The Approve tool applies nothing unless the request names one of the decision's options and repeats its amount (null for an option with no amount); when OcuDocket refuses the press because the decision is no longer open, the tool also returns the current decision list.

The MCP server runs on your own machine and needs Node.js 26 and Python 3 there. The install does not start it, and the IPM package does not install it. It signs in to a running install of OcuDocket with an account of that install, which it reads from three environment variables:

- `OCUDOCKET_MCP_URL`: the address of the install, for example `http://localhost:52773`.
- `OCUDOCKET_MCP_USER`: the account's name, for example `sam`.
- `OCUDOCKET_MCP_PASSWORD`: the account's password, for example `ocudocket`.

### The canned request

The canned request shows the MCP server working with one command, with no AI model and no API key. It starts the MCP server, lists its tools, calls the decision-list tool and prints the answer.

Install the MCP server's packages once, in the repository's folder:

<!-- ci-run: mcp-packages -->
```sh
cd mcp
npm ci
```

Then run the canned request in the `mcp` folder, with OcuDocket installed and running:

<!-- ci-run: mcp-canned -->
```sh
OCUDOCKET_MCP_URL=http://localhost:52773 OCUDOCKET_MCP_USER=sam OCUDOCKET_MCP_PASSWORD=ocudocket node canned-request.mjs
```

If your install uses another port, account or password, use yours.

It prints `tools/list` and the names of the six tools, then `tools/call list_decisions` and the decision list in JSON, as the API serves it: the same decisions, in the same order, with the same figures and the same as-of date as Sam's screen.

Each run also brings the API client that the MCP server uses up to date with the contract in `contract/`; that step needs Python 3. If the packages are not installed, the command says so and stops.

### Connect an MCP client

1. Install the packages and run the canned request once, as above. This writes the API client that the MCP server needs. Run `npm ci` and the canned request again after you update the repository.
2. In your MCP client, add a server that the client starts over stdio, with:
   - the command `node`;
   - one argument: the full path of `mcp/src/server.ts` in the repository's folder;
   - the three environment variables above, with the address and the account of your install.
3. Start the client again. It lists the six tools of the MCP server.

Keep the password in your client's own configuration on your machine, and do not commit it.

## For developers

- **Layout.** `src/OcuDocket/` holds the ObjectScript classes, `python/` the rules, `web/` the Angular screen, `mcp/` the MCP server, `contract/` the API contract and `ci/` the checks. [How OcuDocket is built](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/architecture.md) explains the design.
- **Tests.** The project's CI runs the Python tests with `bash ci/tests/python-unit.test.sh` (no instance; Python 3.12), the ObjectScript tests with `bash ci/tier.sh 2` and `bash ci/tier.sh 3` (each starts a test instance in Docker), the MCP server's tests with `bash ci/mcp-tests.sh` and the screen's tests with `npm test` in `web/`.
- **A decision kind** is a set of new files, found by convention: a Python module in `python/ocudocket/kinds/` that states `STEP`, `KIND`, `detect`, `plan` and `figures`; its issue KPI, a class of a few lines that extends `OcuDocket.Ops.CandidateKpiDeclaration`; its words, a class that extends `OcuDocket.Text.Catalog`; and its expected figures under `expected/`.

## The back-test of the arrival estimates

The back-test compares three arrival estimates with the actual delivery date over every delivered supplier shipment in the supplied dataset, as the mean absolute error in days.

| Estimate | Mean absolute error in days |
| --- | --- |
| Ship date plus 3 days | <!-- expected: supplied/2026-12-11/backtest/backtest.ship-date-plus-3 -->1.43 |
| ETA field | <!-- expected: supplied/2026-12-11/backtest/backtest.eta -->2.09 |
| Requested delivery date | <!-- expected: supplied/2026-12-11/backtest/backtest.requested -->2.19 |

The table covers <!-- expected: supplied/2026-12-11/backtest/backtest.delivered -->1,667 delivered shipments.

To run it after the install, run this in the repository's folder:

<!-- ci-run: backtest -->
```sh
docker compose exec -T iris iris session IRIS -U SC '##class(OcuDocket.Ops.Backtest).Run()'
```

It prints the number of shipments and the mean absolute error of each estimate.

## A second dataset

The repository holds a second dataset in `data/second/`. The dataset generator made it from seed `1` with the snapshot date `2026-12-11`. It has the same catalog of parts, baskets, recipes and suppliers as the supplied dataset, with its own orders, stock, shipments, demand, prices and dates. Its figures, worked by the same rules, are in `expected/second/2026-12-11/`. Its expected figures were checked against the CSV files: most by an independent recompute, and the week-by-week simulation's results by a review.

### Install with it

The second dataset installs by one setting. Put this line in a file named `.env` in the repository's folder before the first install:

```text
OCUDOCKET_DATASET=second
```

The install reads this setting only the first time. An instance that is already installed keeps its dataset: to change it, run `docker compose down -v`, which deletes the instance and all its data, then run `./install.sh` again.

This setting is for the Docker install. The IPM install in the IPM part loads the supplied dataset.

Then run `./install.sh` as in the install part. With this dataset the install fetches no dataset file from github.com and checks no SHA-256: it copies the 17 files of `data/second/` from the dataset's own folder. It prints a row-count line for each of its files. Then, as for the supplied dataset, it compares each figure of the steps switched on in `release/steps` with the figure in `expected/second/2026-12-11/`, prints one line for each figure that matches, and stops the install at the first figure that differs.

The as-of date is the dataset's snapshot date, Friday, December 11, 2026. What the screen shows on it depends on the steps that `release/steps` switches on: the decision list shows the decisions that the same rules give on it for the decision kinds of steps `2a` and `3`, and the task checks of step `1` show their figures and compare nothing, because the README's answers are for the supplied dataset.

### Generate a dataset on the host

To make the second dataset again, run this in the repository's folder with Python 3.12:

<!-- ci-run: generate-dataset -->
```sh
cd python && python3.12 -B -c 'from ocudocket_tools import generator; print(generator.main(["1", "2026-12-11", "../data/second"]))'
```

The folder it writes is byte for byte the one in `data/second/`. For another seed, change the seed and the folder in the same command, and keep the folder outside `data/`: the image carries the files of `data/second/` only.

<!-- ci-run: generate-another-dataset -->
```sh
cd python && python3.12 -B -c 'from ocudocket_tools import generator; print(generator.main(["2", "2026-12-11", "../generated-2"]))'
```

### Generate a dataset in the instance

After an install, run this in the repository's folder:

<!-- ci-run: generate-in-instance -->
```sh
docker compose exec -T iris iris session IRIS -U SC '##class(OcuDocket.Ops.Generator).Run("1","2026-12-11")'
docker compose cp iris:/tmp/ocudocket-generated/1-2026-12-11/. generated-1
```

The first line prints the folder the instance wrote and the number of rows in each file. The second copies the files of that folder out of the container into `generated-1`, which is then byte for byte `data/second/`; run again, it writes the same files over them.

## More detail

Each of these sections has its own page.

The decision details:

- [Remove expired stock](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/37-remove-expired-stock.md)
- [Stop buying parts that are already covered](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/37-stop-buying.md)
- [Short today: pack the lines due now](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/38-short-today.md)
- [Move suppliers: move late-prone orders to the supplier most often on time](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/39-move-suppliers.md)
- [Order short parts: order what will run short](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/39-order-short-parts.md)

What the data supports:

- [What the data supports](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/50-what-the-data-supports.md)
- [Task 1: the supplier performance KPI](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/51-on-time.md)
- [Task 2: the next-expiring-lot API](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/52-lots.md)
- [Task 3, humidity alerts: the storm warning](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/53-humidity.md)
- [The pack-first list](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/54-pack-first.md)
- [The shipping rule decision](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/55-shipping-rule.md)
- [Chase overdue shipments](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/56-chase-overdue-shipments.md)
- [The storm warning's soft goods figure](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/56-soft-goods.md)
- [Warehouse KPIs](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/58-warehouse-kpis.md)
- [Data feed health](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/59-feed-health.md)
- [Shippable stock](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/60-shippable-stock.md)

Superset, Tableau and where the install was tested:

- [Superset](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/15-superset.md)
- [Tableau](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/16-tableau.md)
- [Tested on](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/41-tested-on.md)
