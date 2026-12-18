# OcuDocket: handoff to the BMAD planning sessions

From the Contest Planner, 2026-11-27. This is **input** to the BMAD analyst and PM (product brief, then PRD), and background for UX and architecture. The owner and the BMAD agents make the product calls; the Contest Planner reviews each planning document against the contest rules, the bonus map and the code-freeze dates before the next one starts.

Everything here is from the contest's published rules or from hands-on tests run on 2026-11-27. Where a number is quoted, the file that holds the evidence is named. Lines marked (recommendation) are the Planner's and can be overruled. Lines marked (open) need a decision in the brief or the PRD.

Research files, outside this repository, readable on this machine:

| What | Where |
| --- | --- |
| The rules, and what changed since the last contest | `~/git/contests/contest-50/announcement-diff.md` |
| The platform, tested hands-on | `~/git/contests/contest-50/sco-test/platform-findings-2026-11-27.md` |
| The product's issue flow, tested end to end, with working example classes | `~/git/contests/contest-50/sco-test/spike-issue-analysis/findings-2026-11-27.md` and `src/` beside it |
| The dataset: what it supports, with a worked decision list | `~/git/contests/contest-50/research/data-study-2026-11-27.md` and `data-study/` beside it |
| Bonus plan | `~/git/contests/contest-50/bonus-plan.md` |

Do not copy the exported `SC.*.cls` product sources from those folders into this repository: they carry the vendor's confidentiality header.

---

## 1. The contest in one page

- **Contest:** InterSystems Programming Contest: Holiday Rush Supply Chain.
- **Platform (required):** the InterSystems Supply Chain Orchestrator Community Edition image, `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`. Below, "the product" means Supply Chain Orchestrator (SCO).
- **The scenario:** Sam is the warehouse manager at CrunchCo Distribution, which buys parts (cookies, candy canes, chocolates, nuts) from suppliers, stores them in one warehouse, packs them into gift baskets and ships the baskets to stores. Three problems keep coming back: late suppliers, expiring stock, and humidity.
- **The data:** a supplied snapshot as of **Friday, December 11, 2026**, covering November 20, 2026 to January 31, 2027. Everything up to December 11 has happened; after that there are open orders and a demand forecast.
- **The judges' question:** "would Sam use this on a Monday morning in December?"
- **Judging criteria:** Complexity, Clarity of Instructions, Developer Experience, Applicability, Usability.
- **Four named tasks** (section 4). We build all four.
- **Dates:** the contest opens Mon Dec 7. **All code is frozen at Sun Dec 20, 2026, 11:59 pm Eastern (8:59 pm Pacific).** Voting is Dec 21-27; during voting only articles and a video may be added. There are no releases after the freeze, so the release, the install and the demo must be right the first time.
- **README rules:** English; a TL;DR at the top, identical on GitHub and on the Open Exchange listing; step-by-step install instructions that the contest team will run as written ("The application must successfully run when following the provided instructions"); a mandatory bonus table.
- **Bonuses** (definitions not yet published; names and points from the contest API): Community idea 4, Build Your Own Dataset 3, Business Intelligence Visualization 3, Embedded Python 3, Video 3, bugs in the product 2+1, Docker 2, IPM package 2, Online demo 2, first article 2, second article 1, survey 1. Total 29. The owner wants as many as possible.

## 2. What OcuDocket is

**One sentence:** OcuDocket is Sam's Monday-morning decision list: it finds the problems in the warehouse data, and for each one shows what is at risk, the options, a recommended option with its reason, and records Sam's choice.

**Who it is for:** a warehouse manager who is not technical. The screen uses plain words, large type, and works on a tablet.

**What it builds on:** the product's own core, by its documentation, is what happens after a problem is found: analysis, options, a recommendation, a human decision, an action. OcuDocket builds that part, using the product's own issue records and issue workflow, on top of all four tasks.

Update 2026-11-28: plan for strong decisions: real numbers from the dataset, an action that visibly changes the data, and plain statements of what the data cannot show.

**Decisions already made by the owner (2026-11-27):**
- The decision list is the core. A storm warning from the humidity forecast and a pack-first plan for stock near expiry are two of its decision types. One what-if on the product's scenario analysis only if time allows.
- **No AI model.** Every recommendation is computed from the data by stated rules and shows its reason and its numbers. The product must work with no key and no sign-up.
- **An MCP server is in scope, and it is the first thing cut if time runs out (owner, 2026-11-28).** It lets AI assistants and other MCP clients read the decision list and record a decision. It holds no model and needs no key, so the "no AI model" decision stands for the product itself. It is demonstrated with a canned request and no model: a fixed call that shows the server answering.
- **A model may be used to demonstrate the MCP server, and for nothing else (owner, 2026-11-28):** "I'm actually okay if we want to include a LLM in the demo, it should just not be required to run the rest of the functionality." So an assistant driving the MCP server may appear in the video or a demo. The install, the four tasks, the decision list, the tests and the canned request must all work with no model and no key.
- One entry. The repository stays private until the release. An online demo. The name is OcuDocket.

**Decisions the owner made in the brief session (2026-11-28, recorded by the Analyst; where the brief and this handoff differ, the brief wins):**
- Only real choices are on the decision list. Jobs with little to choose and warnings sit in a separate "to do and watch" strip. In the table of section 3, items 1, 2, 3, 4 and 7 are decisions; items 5, 6, 8 and 9 are in the strip.
- The list is grouped by deadline (today, this week, later), with the most money at risk first inside each group.
- Sam decides everything. A large decision asks for a confirmation that shows the amount. There is no hand-off to a purchasing role.
- The target is a place in the top three of the Experts nomination.
- "Stop buying what is already covered" is built in step 2, not step 3 (section 7).

## 3. The Monday story, with the real numbers

This is the two-minute demo and the spine of the PRD. Numbers are from the data study (section 7 of that file); the ones marked "checked" were re-run by the Planner on the test instance.

Correction, 2026-11-28: the forward-looking figures in this table are for Monday, December 14, and the table did not say so. That applies to the six shipments with 1,737 candy canes and to "Order Dark Chocolate Santas by Fri Dec 18". The PRD's addendum, sections 1 to 4, gives every figure for December 11 and for December 14, and it wins where this table differs.

The screen opens with the data's date in view and a short ranked list. For the supplied data, the list the numbers support is:

| # | Decision | Sam's problem | What the data shows |
| --- | --- | --- | --- |
| 1 | **Candy canes: what to pack today, and which deliveries to chase** | Late suppliers | 70 candy canes on hand (checked). Order lines already due need more than that: 86 on Friday, 133 by Monday. Six shipments carrying 1,737 candy canes were due and had not arrived. Packing by value instead of oldest-first ships more revenue. |
| 2 | **Order Dark Chocolate Santas by Fri Dec 18** (and gingerbread cookies by Dec 29) | A supply gap against the forecast | The forecast needs far more than stock, deliveries on the way and open purchase orders cover. Santas run short from about Dec 25, and by January 31 the study puts the shortfall at about 9,500 to 10,200 units after open purchase orders. The whole forecast needs 19,660 Santas against 620 good units in stock and 1,898 on the way (checked). |
| 3 | **Stop buying what is already expiring** | Expiring stock | Ten parts are covered through January by stock that can still ship plus deliveries on the way, yet about $416,000 is still on order for them. |
| 4 | **Keep or relax the 3-week shipping rule for the peak weeks** | Expiring stock | 54 lots holding 64,569 units, 52.6% of all stock, expire within 21 days of the snapshot (checked). Each looser rule saves a stated amount of stock. |
| 5 | **Remove expired stock from pickable inventory** | Expiring stock | 8 lots, 5,091 units already expired on the snapshot date (checked). One of them is packaging, which may be a data error worth asking about. |
| 6 | **Chase shipments that have been on the road longer than any delivery on record** | Late suppliers | 18 shipments on the snapshot date had been in transit 7 days or more; no delivered shipment ever took longer than 7. |
| 7 | **Move open work away from the two unreliable suppliers** | Late suppliers | Two suppliers are late on 214 of 559 deliveries (38%); the other four on 72 of 1,108 (6.5%) (checked). Every supplier supplies every part at the same price. |
| 8 | **The pack-first list for the week** | Expiring stock | The lots that leave the shippable window this week, in the order to pack them. A work list, not a choice. |
| 9 | **Storm warning** | Humidity | Raised from the weather forecast. The data can only size the exposure: the soft goods still worth protecting. |

What the story must be honest about (the kit's author knows this data):
- **Expiring stock is the dominant problem in the data**, by a wide margin in dollars.
- **Late suppliers are real as a measurement and small as a cause.** Lateness is at most 6 days and every part comes from all six suppliers. Apart from candy canes this week, no open store order is at risk from a late supplier.
- **The supply gap exists only against the forecast.** The forecast is about ten times the firm order book. Each forecast-based decision must say so, and offer a cautious option.
- **Humidity has no data behind it:** no zones, no sensitivity flag, no readings. Only the warehouse's coordinates and product categories. Which categories count as soft goods is our reading of the scenario, and should be a visible setting.
- **There are no substitute parts** in the bill of materials (39 rows, no alternates; checked). No option may suggest one.
- Several assumptions sit under the numbers: received goods carry no expiry date in the data; the snapshot cannot know what arrived after Friday; nothing says whether a purchase order can be canceled or moved. The screen should state the assumption beside the number it affects.

**What Approve does (decided by the owner, 2026-11-28).** Each decision's action is a real change to the product's data, so the list visibly changes after Sam decides: place a purchase order (the gap closes), cancel or defer order lines, move lines to another supplier, write off expired lots, change the shipping-rule setting, mark a shipment as chased. The decision is logged with who and when. The demo's reset restores the data.

## 4. The four contest tasks

All four are required content. Each names product features to use; use them the product's way so the product's own team recognizes the work.

| Task (the contest's words) | What to build | Platform facts from the test |
| --- | --- | --- |
| **1. Supplier Performance KPI.** "a KPI for on-time delivery by supplier, using purchase orders and supply shipments". Features: Analytics Cube, Business KPI. | An on-time-delivery KPI by supplier, defined in the product's KPI framework over an analytics cube. | The shipped supply-shipment cube already has supplier and delivery-status levels; a late-rate KPI by supplier worked in minutes. No purchase-order cube ships although the documentation lists one, so a cube that brings in purchase orders is ours to add (recommendation: add it, since the task says "using purchase orders and supply shipments"). The KPI API returns whole percentages rounded up, with the raw counts beside them: compute our own ratio from the counts. By the Workbench's own reference a KPI condition takes one member key only (we did not test sets). In-transit shipments are bucketed "Early" by the shipped cube; filter to delivered. |
| **2. Next-Expiring Lot API.** "an API that takes an item and returns the in-stock lot that expires next, skipping expired lots or lots expiring too soon to ship (i.e. within the next 3 weeks)". Features: SCO inventory data, IRIS REST API. | A REST endpoint with a documented contract. Inputs: the item; the as-of date and the minimum days as stated parameters with defaults. | The data has no lot numbers: a lot is an inventory row. An own REST class in the product's namespace worked. The decision list's pack-first plan should call the same logic. |
| **3. Humidity Alerts.** "ingest humidity data for the warehouse location from a weather source, and create an issue when humidity is high". Features: Data Integration, Business KPI, Issue Management. | Humidity readings stored as a custom data object created through the product's data model API; a polling service in the product's own production; a cube and an issue-raising KPI on it; the product raises the issue. Use the **forecast**, not only the current reading: the task says Sam should hear "before the candy canes get sticky". | Tested end to end. A free weather source that needs no key returned readings for the warehouse coordinates, but about a third of calls failed from the test machine: retries, a stored last reading with its time, and a recorded sample for offline runs and the demo reset are needed. Python's HTTP client was the more reliable one (this is a real job for Embedded Python). The data model API is create-only: a custom object cannot be renamed or deleted afterwards. |
| **4. Warehouse Dashboard.** "a dashboard with the KPIs you think Sam cares about most, such as % expiring inventory, # of late sales orders, total revenue by product, and the above functionality". Features: Analytics Cube, Business KPI, Dashboard. | Sam's one screen: the decision list on top, the KPIs and detail views beneath. Plus IRIS BI dashboards and pivots over the same cubes, opened from the screen (the likely "Business Intelligence Visualization" bonus). | "Dashboard" is not a product feature: in the contest's vocabulary it is a page of the separate Workbench tool. We do not depend on the Workbench at run time, and never expose it (it gives its access token to any visitor). IRIS BI's web pages need one setting enabled on the namespace's web application. |

KPI values on the snapshot date, under stated definitions, are in the data study (section "KPI values"). The definitions matter and must be shown: for example "late sales orders" is 94 under one reading and 113 under another.

## 5. How the product's issue flow works, and the rules for building on it

Tested end to end, and re-run by the Planner. Working example classes are in the spike's `src/` folder (`C50Spike.BP.PlainWorkflow.cls` is the simplest complete one). They are examples to learn from, not code to ship.

**The flow**
1. A KPI marked as issue-raising makes the product create one issue per matching record. The product's task runs every minute.
2. The product's production runs our analysis process for each issue. The process writes a severity, an urgency, a cause, an impact, a recommendation, and the options. Each option has a number, a name, a description, a cost effect, a time effect, a feasibility flag and a "recommended" flag.
3. To ask for a human decision, the process sends a task through IRIS workflow. The product then puts the issue in its `workflow` status.
4. Sam's choice is one documented REST call, `completeissueworkflow`, with the option's number. The process resumes, runs the action, and reports success or failure. The issue closes, or moves to an error status.
5. A process written in plain ObjectScript is enough; no graphical process editor is needed.
6. A screen can drive everything a user does through documented REST calls: list issues, read one with its options, start an analysis, record the choice, close by hand. Writing the analysis itself is server-side code.

**Rules (each was a trap in the test)**
- Bind the analysis to the record the product created for the run. The documentation's tutorial process saves nothing and clears the issue's severity. The one-line fix is in the spike findings.
- After the decision arrives, do not load the issue object or the impacted record through the documented helper before reporting the action's result. Doing so leaves the issue stuck in "action triggered": the product then refuses to close it or to take the decision again. Read what the action needs with SQL, or keep it from before the wait. If an issue does get stuck, reporting the result again from another job closes it, and re-running the analysis puts it back to waiting for a decision (both tested).
- Take the decision only through `completeissueworkflow`, and withdraw only through `closeissue`. Do not let anyone answer the task another way: not in the IRIS Workflow Inbox, and not by completing the task in code. Tested 2026-11-28 with the task completed in code: for option A, our process's report of the result failed with an error, and the product closed the issue by itself within 20 seconds, so our code and the product disagreed about what happened. For a canceled task, the issue stayed waiting with a terminated analysis until it was closed by hand.
- If an analysis is re-run while a decision is pending, the waiting process resumes with the action "Cancelled". It must stop.
- The product does not record who decided, or when. Keep our own decision log.
- The option record is small: cost, time and 512 characters of text. Keep the richer detail (the order lines, lots and dollars affected) in our own tables, linked to the issue.
- The product raises one issue per KPI and record, once. A condition that returns on the same record does not raise a new issue. Plan how a decision can come back (for example, a new record per decision period), and make the reset delete issues, analyses, waiting processes and workflow tasks. The measured reset took under a second.
- When a condition clears, the product closes the issue but leaves its analysis, its workflow task and the waiting process behind. Clean them up.
- It is slow by default: the production polls every 30 seconds and takes one analysis per poll, and the status is stamped once a minute. Four analyses took 139 seconds. With the poll interval set to 1 second and one product task called on demand, an analysis completed in 1.6 seconds. The decision call itself always takes 5 seconds: the screen must show progress and never look frozen.
- The product's own inventory prediction is unusable for this data. Compute supply against demand ourselves.
- **How many issues (open, for architecture).** A KPI on shipments or inventory rows raises one issue per row, which is dozens to hundreds. The decision list wants a handful of decisions. One product-native way to get one issue per decision is a custom data object with one record per candidate decision, a cube and an issue-raising KPI on it. Another is to create issues through the data API and start the analysis by REST. Both worked in the tests.

## 6. Platform facts the architecture must plan for

**The image**
- Pulls with no sign-in; published for Apple Silicon and Intel; about 6.5 GB unpacked; starts in about 10 seconds; idles at about 1.5 GB of memory.
- Community license: 8 concurrent users, expiry 2027-09-15. Anonymous REST calls used none of the 8 in the test.
- The image has its own web server on port 52773, so a separate web gateway container is optional. One namespace (`SC`) holds the product; our classes compile into it beside the product's. Do not change the product's core package. Only one supply chain namespace is supported.
- It ships empty: no data, no KPIs, no screens. The product has no end-user interface of its own.

**What the installer must do, with no manual step** (the contest's starter kit took about 30 minutes to reach a first screen, and that screen was an error)
- Clear the forced password change on every predefined account (until then every REST call returns 401).
- Load the contest data. One built-in call loads 16 of the 17 files in about 4 seconds. The bill of materials file needs three fixes first: a lowercase file name, headers without spaces, and YES/NO turned into 1/0. The bill-of-materials loader reports success even when every row is rejected, so verify row counts after each load.
- Build the cubes (about 6 seconds); they are empty until built once.
- Create the KPIs, the custom objects, our production items and the web applications.
- Never hard-code host ports that may be taken; the kit's script hard-codes 1972, 52773 and 3000.
- Target: one command; a first working screen within minutes of the image being present, timed with a stopwatch on a clean machine before the release.

**Time**
- The product's shipped cubes and helper functions use the wall clock. The data is frozen at December 11, 2026. Numbers computed with the wall clock change every day and will differ for each judge.
- **Every OcuDocket query, cube and KPI must use an explicit as-of date**, shown on every screen and accepted as a parameter by the API.
- (decided by the owner, 2026-11-28) The as-of date defaults to the snapshot date, Friday December 11, 2026, so the four tasks' answers match what the kit's author computed; with the decision list able to show the following Monday (December 14), where several numbers differ (10 expired lots instead of 8; 133 candy canes needed instead of 86). The organizers have been asked in public whether December 11 is "today" and have not answered yet (checked 2026-11-28). If they name a date, the default changes to it.

**Data traps** (all in the data study)
- 380 sales shipment lines have quantity 0. Exclude them from every count of shipments and unshipped lines.
- The "requested" date is the promise. Against the "committed" date every supplier looks equally late, and the ETA field carries no information.
- Group supplier lateness by ship date or requested date. Grouped by delivery week, the last week falsely shows both poor suppliers getting worse.
- The supplier-to-part table is empty; every supplier ships every part.
- The demand forecast and the open orders cannot be reconciled; the study used the larger of the two per basket and week. Its periods are 7, 30 and 90 days, not all weekly.
- The best simple estimate of a shipment's arrival is its ship date plus 3 days (mean error 1.43 days on 1,667 delivered shipments, against 2.09 for the ETA field). This is a ready-made, honest back-test to publish.

**The product's data API**
- The data API answers a coded error `internal`, naming no field, when a purchase order's `orderValue` or a purchase order line's `value` is sent as a decimal string such as "20970.00", and takes the same value sent as a JSON number (measured 2026-12-12 on a throwaway stack, Story 24.2). OcuDocket's plans carry money as decimal strings (AD-15), so the executor sends a decimal string as a number for a property the product declares numeric and refuses any other string for such a property before the call.

**Packaging and extras**
- IPM is not preinstalled; it installs and works. The IPM package must install everything that runs inside the product's instance, including the screen. The MCP server is a separate, optional piece installed through npm, and the README must say so where it claims the IPM bonus.
- Embedded Python 3.12 is present. `pip install --target` into the instance's Python folder works; a plain `pip install` does not.
- The image has no Node.js (checked 2026-11-28: no `node`, `npm` or `npx`). The MCP server is planned on the owner's own framework, the npm package `@iris-mcp/shared` (version 1.3.0, MIT license), which needs Node.js 22.17 or later and talks over stdio only. So the MCP server runs outside the product's container, and IPM cannot install it.
- The second dataset (the "Build Your Own Dataset" bonus): the built-in loader's CSV headers are known, so a generated dataset with the same headers loads with the same call.

**The online demo**
- No sign-in for visitors. It resets on a timer. The weather feed must never make it look broken.
- Start from a 4 GB server (the product reached 2.3 GB under load in the test) and measure.

## 7. Build order, which is also the cut line

Cuts come from the end, never the middle. Each step is complete on its own, with tests, and leaves the product releasable.

| Step | Contents |
| --- | --- |
| 0 | The repository, CI, and the one-command install: credentials, data including the bill of materials, cubes, the as-of date, the screen's shell |
| 1 | **The four tasks**, done as in section 4, with IRIS BI dashboards and Embedded Python in the weather fetch. This step alone is a complete entry. |
| 2 | **The decision flow, end to end, on expiring stock**: the shipping-rule choice and stopping purchases of parts already covered (the two real choices), plus removing expired stock and the pack-first list (jobs in the strip). Expiry comes first because it is the strongest problem in the data. Issue, analysis, options, recommendation, Sam's decision, the action, the decision log. This step needs supply compared against demand, because cover is measured against the forecast. |
| 3 | **The other supply decisions**: candy canes today; order the short parts by a date; chase overdue shipments; move work from the two unreliable suppliers. The IPM package. |
| 4 | **The storm warning** from the humidity forecast, sized by the exposed soft goods. The data-feed health view (the Ideas Portal idea, section 8). |
| 5 | The second dataset and its generator; the published back-test; polish from a full walk of the demo |
| 6 | **The MCP server** (owner decision 2026-11-28; the first step to cut): a few tools over OcuDocket's own REST API, and a canned request that shows it working with no model |
| 7 | If time allows: one what-if on the product's scenario analysis; a printable Monday briefing; a phone layout |

(recommendation) Step 6 depends only on the REST API from steps 1 and 2. It can be built on a free lane beside steps 3 to 5, as long as it never takes a runner from them. It earns no bonus points, which is why it sits after the second dataset.

(recommendation) Step 2 starts with expiry, not supplier lateness, which is a change from the first plan: the data study showed expiry carries most of the dollars and the cleanest logic.

(decided by the owner, 2026-11-28) "Stop buying what is already covered" moved from step 3 into step 2, so the smallest release shows two real decisions. It is the largest decision in money ($415,894.50 on order, of which $343,457.50 on 172 lines can still be canceled as of Friday, December 11, and $329,175 on 166 lines as of Monday, December 14). Its conclusion holds even if the forecast is too high, because the cover is measured against the forecast. The card must state two things the data cannot show: received goods carry no expiry date, and nothing says an order can be canceled.

Dates the plan must meet: steps 0-1 by about Dec 6; the first decision type by about Dec 9, with the demo server up behind a gate; feature freeze Dec 16; release rehearsal on a clean machine and the README final Dec 16-17; the public release, the listing and the contest application Dec 17-18; Dec 19-20 in reserve. The owner's time is limited by contract work, so owner actions should be few and batched.

## 8. Requirements by priority

**Must** (the entry or the demo fails without it)
- The one-command install on the required image, with no manual step, working exactly as the README says.
- The four tasks (section 4).
- The explicit as-of date everywhere.
- Sam's screen: the decision list, with at least the expiry decisions working end to end through the product's issue flow, and the decision log.
- Docker install; the README with the TL;DR and the bonus table.
- The online demo with a short step script on the page, no sign-in, a timed reset.
- Tests against a live instance of the required image, and a clean-machine install rehearsal before the release.

**Should** (expected by the judges, planned)
- All the decision types in section 3.
- IRIS BI dashboards and pivots over the cubes.
- Embedded Python doing real work (the weather fetch; the dataset generator).
- The IPM package, installing the screen as well.
- The data-feed health view: errors by type and the time of the last good reading for the weather feed and the data loads, as a cube, a KPI and a card. This implements Ideas Portal idea DPI-I-772 ("Add an 'error stats' visualizer (graph, dashboard or KPI) to production interface"). It also answers a real need: the weather source fails often, and Sam must know when the humidity data is stale.
- The second dataset and its generator.
- The back-test of the arrival estimate, published.
- A short first-person "Why I built this" from the owner, in the README.
- The MCP server: last on this list and the first cut (section 7, step 6). (recommendation) Five or six tools that wrap OcuDocket's own REST API, so the screen and the MCP server share one contract: today's decisions; one decision with its options, reasons and numbers; the next lot to pack; supplier on-time figures; the storm warning; record a decision. Recording a decision goes through the same product call as the screen (section 5) and asks for confirmation first. Depend on the published `@iris-mcp/shared` package and do not copy the suite's code; leave out its instance-side classes (`needsCustomRest` off). The canned request (start the server, list the tools, call one, print the answer) is one command in the README, the proof in the video, and the automated test.

**Could** (if time allows)
- One what-if on the product's scenario analysis. It works and returned correct numbers in the test, but needs five kinds of artifact per template and reaches the issue in a thin form.
- A printable Monday briefing.
- A phone layout.

**Won't** (not in this contest)
- Any AI model or chat inside the product, or anything that needs a model to work. The MCP server holds no model; a client brings its own. A model may appear only in a demonstration of the MCP server (section 2, owner decisions).
- Any dependence on the Workbench at run time.
- Substitute-part options (the data has none).

## 9. Questions for the brief and the PRD

1. (decided by the owner, 2026-11-28) The default as-of date is the snapshot date, Friday December 11, 2026, and the list can also show Monday, December 14 (section 6, "Time").
2. (decided by the owner, 2026-11-28) Approve makes real changes through the product's data API, so the list visibly updates, and the demo's timed reset restores the data (section 3). Still for the PRD: exactly what each action changes.
3. (open) How Sam signs in on a local install, and that the demo needs no sign-in. Recommendation: the simplest thing that keeps the install to one command.
4. (open) How the screen is served. Recommendation: static files served by the instance's own web server, with no extra container, so the IPM package can install the screen and the install stays short.
5. (decided by the owner, 2026-11-28) Each forecast-based decision offers a cautious option (for example, "order for December only"), and states the assumption on the card.
6. (open) One issue per decision: which of the two mechanisms in section 5.
7. (open) Which product categories count as humidity-sensitive, and that it is a visible setting.
8. (open) Where the MCP server runs. Recommendation: one package, usable two ways: on the user's machine through `npx`, and as a small Node.js container in an optional compose profile, so the default install is not slowed and a judge can run the canned request with nothing else installed.
9. (open) Whether the canned request can also be run from the online demo page. Recommendation: only if it costs under half a day; otherwise the README command and the video carry it.
10. (open) Where a model appears in the demonstration of the MCP server. Recommendation: in the video only, with an assistant on the presenter's own machine asking for today's decisions. Keep the public online demo free of any model: it has no sign-in, so a model there costs money per visitor and can fail on a key or a limit.
11. (open) Whether items in the "to do and watch" strip go through the product's issue flow. Recommendation: jobs yes, logged, with one action to confirm; the storm warning as an issue with no options.

## 10. Public text

The repository becomes public at the release, so anything written into it is public text:
- Name no other contest entry or entrant, here or anywhere in the repository.
- The build method is the BMAD Method, with Claude Code as the development agents.
- Plain language; no internal identifiers in user-facing text.
- The README has no changelog; release notes are the changelog.
