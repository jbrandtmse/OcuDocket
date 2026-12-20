# How OcuDocket is built

OcuDocket is a Monday-morning decision list for a warehouse manager, called Sam on this page. It runs inside InterSystems Supply Chain Orchestrator, called "the product" on this page. It uses each part of the product for the purpose that part was made for, and adds the one thing the product leaves to the developer who builds on it: the rules that turn warehouse data into a decision with options.

Every recommendation is computed from the data by stated rules. OcuDocket holds no AI model and needs no API key and no sign-up with an outside service. The vendor's product sheet describes "Human-in-the-loop decision support" in which AI agents do the analysis; OcuDocket's analysis is rule-based, and OcuDocket presents the options to Sam for approval.

The contest's dataset describes one day, December 11, 2026. OcuDocket computes every figure for one stated day, the as-of date, which is set at install. So everyone sees the same numbers, whichever day they open OcuDocket.

This page describes OcuDocket 1.0.2. It is updated at each release to match what shipped.

## The big picture

```mermaid
flowchart LR
  sam["Sam's screen<br/>(Angular, served by the instance)"]
  client["An MCP client<br/>(optional)"]
  weather["Weather source"]
  subgraph instance["One container: the product's instance"]
    api["OcuDocket's REST API"]
    rules["The rules<br/>(Python, inside the instance)"]
    subgraph product["Supply Chain Orchestrator"]
      data["Data model and data API"]
      bi["Analytics cubes and KPIs"]
      issues["Issues and the issue flow"]
      prod["Interoperability production"]
    end
  end
  sam --> api
  client --> mcp["OcuDocket's MCP server"] --> api
  api --> rules
  api --> bi
  api --> issues
  rules -. reads .-> data
  prod --> data
  prod --> weather
```

Everything inside the instance installs as one package with the InterSystems Package Manager, the screen included. The Docker install loads that same package, so both installs run the same code. One thing needs the Docker install: the reset.

The online demo runs the same container behind a proxy that lets through only requests for Sam's screen, OcuDocket's REST API, the IRIS BI dashboards, and the Superset report. A visitor enters with one button, which signs in with a shared demo account. The demo starts fresh 10 minutes after the last change, and no later than 30 minutes after the first. Once a day it is also installed again from scratch, which takes a few minutes.

## What each part of the product is used for

| The product's part | What OcuDocket does with it |
| --- | --- |
| Data model and data API | Every action Sam approves changes the data through the documented data API: place an order, cancel or defer order lines, move orders or lines to another supplier, mark shipments as chased, change the minimum shelf days, and set the quantity of expired lots to zero. The product's custom objects hold what the product has no field for, such as the minimum shelf days, the candidate decisions, and the humidity readings. |
| Analytics cubes | OcuDocket's own cubes. Those over the dataset are built for the as-of date, since a cube that reads the system clock would show a different number every day. |
| KPI framework | The KPIs on Sam's screen are defined in the product's framework over those cubes. For each kind of decision, job and warning, an issue KPI makes the product create one issue for each record of that kind when OcuDocket asks it to. |
| IRIS BI | A dashboard and its pivot tables over the same cubes. |
| Issues and the issue flow | Each decision is one of the product's issues. OcuDocket's analysis process writes the options and the recommended option, the product asks for a person's choice, and Sam's choice is sent through the product's documented decision call (the REST call that records a person's choice). |
| Interoperability production | It runs the analysis process and the weather feed, which brings in humidity readings and a forecast for the warehouse's location. One more production item applies every change, and it runs as a single process. So changes happen one at a time, and each one shows in the product's message trace. |
| Embedded Python | The rules, the weather feed's request, and the generator that produces a second dataset all run as Python inside the instance. |

## The life of a decision

```mermaid
sequenceDiagram
  participant R as The rules
  participant P as The product
  participant O as OcuDocket
  participant S as Sam
  R->>O: Candidates, each with options and a recommended option
  O->>P: One record for each candidate
  O->>P: Raise the KPI's issues (one for each record) and start their analysis
  P->>O: Run the analysis for this issue
  O->>P: Options and recommended option (saved directly, not by REST), a task for a person
  S->>O: Approve an option
  O->>P: The documented decision call
  P->>O: Resume with Sam's choice
  O->>P: The change, row by row, through the data API
  O->>O: Decision log entry
  O->>P: Wait until the issue has left the workflow status
  O->>O: Rules run again, cubes rebuilt
  O-->>S: The list is shorter and the figures have changed
  O->>P: Once the issue reads workflow action triggered, report the result of the workflow action
```

1. **The rules find the candidates.** They take the data for the as-of date and return the candidates: every decision the data requires, each with its options, its recommended option, and the numbers that support each option.
2. **The product raises the issue.** OcuDocket writes each candidate as a record. OcuDocket then asks the product to raise the issues of a KPI over a cube of those records, and the product creates one issue for each decision, not one for each data row.
3. **The product asks for a choice.** Its production runs OcuDocket's analysis process, which writes the options and creates a task for a person. The product's own scheduled task then marks the issue as waiting for a person. The install waits for that, so the list is ready when the screen first opens.
4. **Sam approves.** The choice is sent through the product's documented decision call, whether it came from Sam's screen or from a Model Context Protocol (MCP) client. There is no other way to record a choice.
5. **A failed change puts every row back.** The rules turn the chosen option into a list of single-row changes. OcuDocket records each row's earlier state and then makes the change through the data API. If any call fails, OcuDocket puts back every row it changed, in reverse order, and logs the action as failed. This has one limit: a write that times out and that the product commits late can leave one row changed. If OcuDocket cannot put every row back, or cannot tell whether the failed row changed, the screen and the API accept no further change; on the Docker install a reset starts changes again.
6. **The list updates.** OcuDocket records in its decision log who decided, when, and the effect before and after; a decision stands until a reset. It waits until the issue has left the workflow status in the product (it goes on after a set time if the issue has not), runs the rules again and rebuilds its cubes, so every open decision and the KPIs of the contest's tasks reflect the change. Then, once the issue reads workflow action triggered, OcuDocket's analysis process reports the result of the workflow action to the product.

## Where a number comes from

Three things keep the numbers the same for everyone:

- **One as-of date.** Every figure computed from the dataset takes its date from one place, and none of them reads the system clock. Inside the instance, OcuDocket reads the current time in one place, and a build check fails on any other read. It is used by the weather feed and to tell whether its latest reading is recent, in the timestamps OcuDocket writes, for the time limits of its waits, and for the time the screen gives for when the demo's list next starts fresh.
- **One owner for each figure.** A KPI tile on Sam's screen shows the product's KPI. A decision shows what the rules computed. Where a KPI and the rules compute the same quantity, a test checks that they agree.
- **One place for expected answers.** The automated tests, the README, and the checks for the contest's four tasks on Sam's screen all read their expected figures from the same files.

## Design choices worth knowing

- **The rules know nothing about the product.** They take rows, a date, and settings, and return plain data. Every call to the product's classes and APIs, and every write to its tables, is made in one package, the adapter, and a build check fails on any other. Each quantity, such as shippable stock or the quantity needed, is calculated in one place, and the rules can be tested in seconds with no instance running.
- **Documented calls.** OcuDocket changes the product's data, KPIs, and issues, and reads its KPI values, through the product's documented REST calls. It changes two shipped settings: how often the production's queue is polled, and IRIS BI turned on for the product's web application. Three things have no REST call: loading a dataset at install, which uses the product's own loader; and, in OcuDocket's analysis process, saving the analysis record with its options, and reporting the result of the workflow action. The product's core package is never changed.
- **A reset restores a saved copy.** The install ends by saving a copy of the whole instance. A reset copies it back and restarts, which took about 7 seconds on a development machine when it was measured during design. So the state after a reset is the state just after the install, with every decision ready to approve.
- **One sign-in everywhere.** IRIS checks the password and issues a token, so OcuDocket has no sign-in code of its own on the server. The online demo is the same install with one more button, which signs in with a shared demo account. By design, on the demo the installer also changes two security settings and replaces passwords that the image ships with random ones. The aim is that only the shared demo account can sign in, and that no visitor can change its password.

## Install time

The installer waits for the instance in bounded steps. The table sets each bound, which `install.sh` adds up, against the time the hosted rehearsal measured on its two Docker runners: run 49778391326, December 16, 2026, with the records in `docs/rehearsal/49778391326/`. Times are whole seconds, read from the stamps in the records. The first row runs from the start of the install to the first of OcuDocket's items starting. The step lines carry no stamp, so one measured cell covers the five rows from the second to the sixth: from that first start to the request for the saved copy.

| Wait | Bound | x86_64 | aarch64 |
|---|---|---|---|
| The package load, with the language server's Ready inside it (Ready answered after 1 s) | 300 s | 87 s | 86 s |
| Five item starts, 2 x (60 s + 80 s) each | 1,400 s | 28 s for these five rows together | 29 s together |
| The weather item's stop, 2 x 240 s | 480 s | (above) | (above) |
| The installer's own production update, up to three tries | 302 s | (above) | (above) |
| Two install-time commands | 1,200 s | (above) | (above) |
| The wait until every candidate is listed | 600 s | (above) | (above) |
| The capture restart | 120 s | 11 s | 15 s |
| All the installer's waits | 4,402 s | 126 s | 130 s |

`./install.sh` took 158 s on x86_64 and 163 s on aarch64 in all, with the images present. The installer's whole wait is 4,402 s. The install tier's limit for the decision list is 300 s, and the list was complete 159 s and 166 s after the command started. The other 32 s and 33 s fall outside the installer's stamps: before it began (the image build, the container's creation and the instance's start) and after it was ready, until `./install.sh` returned. The records do not separate the two. This is one run on each runner, not the longest of many.

## The MCP server (optional)

Through the MCP server, a person who uses an AI assistant or any other MCP client can read the decision list and approve a decision. The server wraps OcuDocket's REST API and holds no model: a client brings its own. It runs outside the product's container, so the package does not install it. We found no MCP server for Supply Chain Orchestrator as of November 28, 2026.

## How the work is organized

OcuDocket is planned and built with the BMAD Method, with Claude Code agents doing the development. The architecture is shaped so that several parts can be built at the same time: each decision kind, KPI, and API area is a set of new files behind a fixed interface, and the interfaces are built first.
