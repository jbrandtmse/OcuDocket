---
title: "PRD: OcuDocket"
status: final
created: 2026-11-28
updated: 2026-11-30
---

# PRD: OcuDocket

## 0. Document Purpose

This document states what OcuDocket must do, for the owner, the Contest Planner, and the workflows that follow it: UX, architecture, and epics and stories. It builds on three inputs and does not repeat them:

- OcuDocket's product brief, in `_bmad-output/planning-artifacts/briefs/brief-OcuDocket-2026-11-28/`.
- The brief's addendum, in the same folder.
- The planning handoff, `docs/handoff/ocudocket-bmad-handoff.md`. Its sections 4 to 6 hold the platform facts, the data traps, and the rules for building on the product's issue flow.

How to read it:

- Section 3, the Glossary, fixes the vocabulary. Every later section uses those terms as defined. A definition there that states a calculation is a rule, as binding as a requirement.
- Section 4 groups the requirements by feature. Each requirement has a stable number (FR-1 to FR-48) and testable consequences. Numbers do not change once given, so a requirement added later, FR-48, sits out of numeric order, and the number of a removed requirement is not used again (section 4). Each feature names its build step from section 9. A consequence that arrives with a later build step says so.
- Where this document chose a default the owner has not reviewed, the text carries an `[ASSUMPTION A-n]` tag. Section 12 lists what the owner decided on 2026-11-28, what the owner approved from the Contest Planner's review the same day, what the owner decided in the UX work and from its open questions on 2026-11-28 and 2026-11-29, what the owner approved from the Contest Planner's review of the UX documents, what was decided on 2026-11-30 in the architecture work, and then every remaining assumption.
- Section 9 defines the build steps. Build steps 0, 1, and 2a must ship (section 9.1). The other build steps are planned: what is not complete with its tests at the feature freeze is cut, and section 9.2 gives the order in which planned work goes first. Read its table of build steps before section 4.
- Section 11 lists the open questions and who answers each.
- `addendum.md`, beside this file, holds the reference figures for the tests, the options of each decision with their numbers, and notes for the architecture and the UX work.

This document states capabilities. How they are built is the architecture's call, within the constraints in section 6. The architecture is in `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/`, and its decisions are numbered AD-1 to AD-28.

## 1. Vision

OcuDocket is a Monday-morning decision list for Sam, the warehouse manager in the scenario of the InterSystems Programming Contest: Holiday Rush Supply Chain. It finds the problems in the warehouse data and turns each one into a decision: what is at risk, the options, a recommended option with its reason and numbers, and a record of what Sam chose. When Sam approves an option, the data changes and the decision list updates.

The contest asks one question: "would Sam use this on a Monday morning in December?" A dashboard shows Sam what is wrong and leaves Sam to work out what to do. OcuDocket's bet is that the step after the chart is the one Sam needs: a short list of real choices, in order, each with numbers that can be checked and a plain statement of what the data cannot show. The vendor's product sheet calls that step "Human-in-the-loop decision support" and describes AI agents doing the analysis, while OcuDocket computes the analysis by stated rules and puts the options to Sam for approval. OcuDocket holds no AI model and needs no model, key, or sign-up.

A ranked list of decisions with options is an established pattern in large supply chain tools. OcuDocket differs in fit and in decision quality. It fits a small warehouse and a non-technical user, with nothing to configure. Its decisions have real numbers from the dataset, an action that visibly changes the data, and plain statements of doubt.

OcuDocket is built on the product's own features as documented: its issue records and issue flow, its analytics cubes, and its KPI framework. OcuDocket includes all four contest tasks and installs with one command. A Model Context Protocol (MCP) server lets an AI assistant read the same decision list and approve a decision.

### 1.1 What the data supports

The data does not support the scenario's three problems equally, and it holds a fourth that the scenario does not name. OcuDocket says so:

- Expiring stock is the dominant problem, by a wide margin in dollars.
- Late suppliers are real as a measurement and small as a cause. Apart from candy canes this week, no open sales order is at risk from a late supplier.
- The supply gap, the fourth problem, exists only against the demand forecast, which is about ten times the open sales orders.
- Humidity has no data behind it: no zones, no sensitivity flag, and no readings.

## 2. Target User

### 2.1 Jobs To Be Done

- **Sam:** "On Monday morning, tell me what needs my decision today, what each choice costs, and what you are not sure of, so I can decide and get on with the day."
- **Sam:** "Show me afterward what I decided, and when, so I can answer for it."
- **A juror or a member of the contest team:** "Let me install it exactly as the README says, see it work the first time, and check each of the four tasks without guessing. Once the screen is open, let me see the main features and make those checks in 5 minutes or less."
- **A visitor to the online demo:** "Let me in with one button, and let me see the point in two minutes."
- **A developer, or a person who uses an AI assistant:** "Let me read the same decisions from my own tool, through a contract I can rely on."
- **The owner:** to gain working experience with the product's issue flow, cubes, and KPIs by building on them directly.

The scenario does not say how Sam decides now.

### 2.2 Non-Users

- A purchasing or finance role. Sam decides everything, and no decision is passed to anyone else.
- An administrator who configures rules or thresholds before first use. OcuDocket works with its defaults.
- An analyst who wants to explore the data freely. The IRIS BI dashboards serve that need in passing. Sam's screen does not.

### 2.3 Key User Journeys

Sam is the scenario's own character. The other three names, and the details of Sam's morning, are illustration `[ASSUMPTION A-33]`. Figures are for the supplied dataset on the default as-of date.

- **UJ-1. Sam works the decision list on Monday morning.**
  Sam runs CrunchCo's one warehouse and is not technical. Sam opens Sam's screen on a tablet and signs in. The top line reads "Data as of Friday, December 11, 2026" and "5 decisions".

  Under "Today" there is one: Candy Canes (12 ct), 70 on hand, 86 needed for sales order lines already due. The recommended option is to pack first the sales order lines that earn the most per unit of Candy Canes (12 ct), and the decision lists the shipments on the way. Sam reads the reason and approves. A progress line shows for a few seconds. The decision leaves the decision list, and the pack list shows which sales order lines ship and which wait. [AMENDED 2026-12-12, Story 32.3, U-208/U-206]

  Sam then opens the largest decision: $415,894.50 is on order for ten parts that are already covered, and 172 purchase order lines worth $343,457.50 can still be stopped. The recommended option is to cancel them, and assumption notes say that the cover rests on the demand forecast and that nothing in the data says an order can be canceled. Sam approves and agrees to the amount. The decision's result says that the value on order for covered parts fell from $415,894.50 to $72,437.00.

  Next is the shipping rule: 64,569 units, 52.6% of stock on hand, are not expired but expire within 21 days, so they cannot ship. OcuDocket recommends keeping the 3-week rule and shows what 14, 7, and 0 days would save. Sam keeps it, and that choice is recorded too.

  All three are in the decision log with Sam's name and the time.

  **Edge case:** Sam presses Approve on the wrong option. Its amount is a large amount, so Sam's screen shows the option and its amount and waits. Sam does not agree, and nothing changes. Once Sam has agreed to an option, the decision stands until a reset.

- **UJ-2. Sam hears about the storm before the candy canes get sticky.**
  The weather forecast for the warehouse's location shows a humid period starting the next morning. A storm warning appears in the strip on Sam's screen. It says when the humid period starts and how long it lasts, and how much shippable stock of soft goods is exposed: 16,823 units of Cookies and Candy worth $91,446. It also says what it cannot tell. The weather forecast is for outdoor air, and the data has no reading from inside the warehouse. The data has no storage zones, so the storm warning cannot say which stock is where, and it cannot cost the options. Sam has the cookies wrapped. **Edge case:** if the weather source cannot be reached, Sam's screen shows the last good reading with its source and its time, and marks it as stale once it is 3 hours old. It never shows an error in place of the strip.

- **UJ-3. Jordan installs OcuDocket and checks the four tasks.**
  Jordan is on the expert jury and has a laptop with Docker and about fifteen minutes. Jordan follows the README from the top: one command. The command reports each check as it passes and ends by printing the address of Sam's screen. Jordan opens it, signs in with the account the README states, and sees the decision list with the as-of date, and the guide above it. A section of the README named for the four tasks gives one step for each: open the supplier performance KPI, call the next-expiring-lot API with the example given, see the humidity alert, which is the storm warning raised from the recorded sample of humidity data, and open the warehouse dashboard with its KPIs. With the guide on, each of the four is a task check on Sam's screen, one step away, which shows the README's answer beside the figure. Each one matches. Jordan then reads the bonus table. **Edge case:** a port the install wants is already in use on Jordan's laptop. The install uses a free one and prints the address it chose.

- **UJ-4. Alex completes one decision on the online demo.**
  Alex is a Developer Community member who follows the link on the Open Exchange listing. The online demo opens on a sign-in with one button, "Enter the demo". Alex presses it, and Sam's screen opens. The guide on Sam's screen starts with the demo script, four steps: open the decision the guide names, read the recommended option and its reason, approve it, and open the decision log. Alex does so in about two minutes and sees the decision list get shorter and a figure change. One line on Sam's screen says when the decision list starts fresh. **Edge case:** an earlier visitor has already decided everything. The guide says so in one line, gives the time the decision list starts fresh, and goes on to the four tasks. Alex can still open a settled decision from its decision log entry and read it.

- **UJ-5. Riley's assistant reads the decision list.**
  Riley is a developer who uses an AI assistant. Riley first runs the canned request from the README: one command, with no model. It starts the MCP server, lists its tools, calls one, and prints the decision list, which matches Sam's screen. Riley then connects an assistant and asks what needs deciding. The assistant reads the decision list and one decision in detail. When Riley asks it to approve an option, the MCP server requires the option and its amount to be stated first. The decision log shows that the choice came through the MCP server. **Edge case:** the decision was already approved on Sam's screen. The MCP server says so and returns the current decision list.

## 3. Glossary

Later sections, and the documents that follow this one, use these terms exactly.

**The setting**

- **The product** — InterSystems Supply Chain Orchestrator, Community Edition, in the container image the contest requires.
- **The Workbench tool** — the vendor's separate tool for configuring the product. OcuDocket never depends on it.
- **OcuDocket** — this application. It runs inside the product's instance, except for the MCP server.
- **Sam** — the warehouse manager at CrunchCo Distribution, and the one user of Sam's screen.
- **Sam's screen** — OcuDocket's one web screen.
- **One step** — said of reaching a part of Sam's screen: one tap or one press on a control, from Sam's screen as it opens unless another starting place is named. Scrolling to that control is not counted.
- **Supplied dataset** — the contest's data files for CrunchCo.
- **Second dataset** — a dataset OcuDocket generates in the same file layout as the supplied dataset.
- **Part** — something CrunchCo buys from a supplier and holds in stock, such as candy canes.
- **Basket** — something CrunchCo packs from parts and ships to stores.
- **Lot** — one inventory row: a part, a quantity, and an expiry date. The data has no lot numbers.
- **Sales order line** — a line of a store's order for a basket.
- **Purchase order line** — a line of CrunchCo's order to a supplier for a part.
- **Requested ship date, requested delivery date** — the dates the dataset marks as requested on an order or a shipment. OcuDocket treats them as the promise. It does not use the "committed" dates or the ETA field, which carry no information.

**Dates**

- **Snapshot date** — the date the dataset describes as "now". For the supplied dataset it is Friday, December 11, 2026.
- **As-of date** — the date OcuDocket treats as today, from the start of that day, for every figure computed from the dataset. It is set at install and defaults to the snapshot date.
- **Monday date** — the first Monday after the snapshot date. For the supplied dataset it is December 14, 2026.
- **Horizon** — the date through which OcuDocket compares supply with need. It is set with the dataset. For the supplied dataset it is January 31, 2027.
- **Demand forecast** — the dataset's plan of basket demand.
- **Weather forecast** — the hourly humidity forecast for the warehouse's location from the weather source.

**Stock and supply**

- **Stock on hand** — all lots, including expired stock.
- **Expired stock** — lots whose expiry date is before the as-of date.
- **Minimum days** — a lot can ship on a day only if its expiry date is later than that day plus the minimum days. The default is 21.
- **3-week rule** — the minimum days at its default of 21.
- **Shippable stock** — lots that are not expired and can ship under the minimum days on the as-of date.
- **On the way** — shipped by the supplier and not yet received.
- **On order** — on a purchase order line the supplier has not yet shipped.
- **Need** — for each basket and week, the larger of the demand forecast and the open sales orders, turned into parts through the bill of materials. Section 4.4 has the day-by-day rules.
- **Short part** — a part whose shippable stock, shipments on the way, and quantity on order do not cover need through the horizon.
- **Short day** — for a part, a day that ends with some of its need unmet (section 4.4).
- **Part short today** — a part whose shippable stock is less than the quantity needed by the sales order lines due on or before the as-of date.
- **Covered part** — a part whose shippable stock and shipments on the way cover need through the horizon without counting the quantity on order.
- **Order lead time** — the number of days within which 9 in 10 past purchase orders were delivered. In the supplied dataset that is 8 days.
- **Order-by date** — for a short part, the last day on which an order still arrives in time. It is worked from the first short day that an order placed on the as-of date can still prevent: the first short day on or after the as-of date plus the order lead time. The order-by date is that short day less the order lead time. An earlier short day sets no date, because ordering cannot prevent it.
- **Overdue shipment** — a supplier's shipment that has been on the way at least as long as the longest delivery on record. In the supplied dataset that is 7 days.
- **Estimated arrival** — for a shipment on the way, the ship date plus 3 days, or the as-of date if that is later. An overdue shipment has none.
- **Chased** — marked by Sam as followed up with the supplier, with the time.
- **On-time share** — a supplier's delivered shipments that arrived on or before the requested delivery date, as a share of its delivered shipments.
- **Unreliable supplier** — a supplier whose on-time share is below a set share (FR-33).

**Decisions**

- **Decision** — a real choice for Sam: a problem with two or more options. There are five kinds, defined in section 4.4.
- **Option** — one course of action in a decision, with its effect in money, units, and dates.
- **Leave-as-is option** — the option that changes nothing, with its consequence stated. [AMENDED 2026-12-11, Story 23.2, unattended ruling (veto U-195): a leave-as-is option changes no stock and never asks first; it may still keep a record and mark what it names, as short today's oldest first records its pack list and marks the late shipment as chased (FR-15)] [AMENDED 2026-12-12, Story 32.5, DW-607: every kind's leave-as-is option takes the same path as any option; it is applied only while the plug-in still returns its decision and its plan can be worked, otherwise it fails like any option and changes nothing; short today's oldest first marks as chased the shipments the overdue rule marks (Story 32.4)]
- **Recommended option** — the one option OcuDocket's rules select, shown with its reason.
- **Cautious option** — in a decision that rests on the demand forecast, an option that commits less in case the forecast is wrong.
- **Assumption note** — a plain sentence beside a number that says what the data cannot show or what was assumed.
- **Decision list** — the open decisions, in order. A failed decision stays in its place on it until a reset (FR-10).
- **Main number** — the one figure of a decision or a job whose rows Sam can open (FR-7). Each kind has one. For a job it is what Confirm acts on.
- **Deadline** — the date a decision must be made by. Each kind has its own rule (section 4.4).
- **Deadline group** — today, this week, or later, by the deadline.
- **Money at risk** — the dollar value a decision puts in play, used to order decisions inside a deadline group. Each kind has its own rule (section 4.4).
- **Amount** — the dollar effect of an option or a job: what it orders, cancels, defers, moves, saves, or removes. A leave-as-is option has none.
- **Large amount** — an amount at or above a set figure (FR-33).
- **Approve** — the act of choosing one option of a decision, on Sam's screen, through the MCP server, or through OcuDocket's REST API.
- **Action** — the change that an approved option, a confirmed job, or a change to the minimum days in the settings makes to the data held in the product's instance.
- **Settled** — said of a decision once an option is approved and nothing failed (FR-12). An option that leaves things as they are settles its decision too.
- **Failed** — said of a decision or a job whose action failed (FR-10), or that the product could not make ready to decide. It is not open and not settled. It stays where it was, marked as failed, until a reset.

**The strip and the record**

- **Strip** — the "to do and watch" part of Sam's screen. It holds jobs, warnings, and the pack-first list, apart from the decision list.
- **Job** — work with little to choose. It has one action.
- **Confirm** — Sam's act of completing a job, which applies its action.
- **Warning** — a condition to watch. It has no action.
- **Pack-first list** — the list in the strip of the lots to pack first this week. It has no Confirm.
- **Pack list** — the plan a "short today" decision produces: which sales order lines get the part and which wait.
- **Storm warning** — the warning raised for a humid period.
- **Humid period** — a run of consecutive hours in the weather forecast at or above the humidity threshold, at least as long as the shortest humid period set (FR-33). The default is 12 hours.
- **Humidity threshold** — the relative humidity that makes an hour humid (FR-33).
- **Soft goods** — the part categories treated as sensitive to humidity (FR-33).
- **Decision log** — OcuDocket's record of each approved decision, each confirmed job, and each change to the minimum days in the settings.
- **Channel** — where a decision log entry came from: Sam's screen, the MCP server, or the API, which is a call to OcuDocket's REST API from any other client.

**The platform**

- **Issue** — the product's record of a problem. The **issue flow** is the product's documented sequence from an issue through analysis, options, a person's choice, and an action.
- **KPI** — a measure defined in the product's KPI framework. A **cube** is one of the product's analytics cubes.
- **Production** — the product's running set of integration items. The **weather service** is the item OcuDocket adds to it to fetch the weather feed (FR-26).
- **Four tasks** — the four tasks the contest names: the supplier performance KPI, the next-expiring-lot API, humidity alerts, and the warehouse dashboard. With the guide on, Sam's screen shows them under the contest's own names (FR-48).
- **Task check** — the part of Sam's screen for one of the four tasks. It shows the task's figures with the README's expected answer beside them. It belongs to the guide and is hidden with it (FR-48).
- **Data feed** — a source that brings data into OcuDocket while it runs. There is one: the weather feed.
- **Recorded sample** — humidity readings and a weather forecast saved in the repository with the time they were recorded, for use without the weather source.
- **Health view** — the part of Sam's screen that shows the state of the weather feed.

**Running it**

- **Install** — the one command that takes a machine with Docker to a working Sam's screen.
- **IPM package** — OcuDocket packaged for the InterSystems Package Manager.
- **Reset** — returning OcuDocket to its state just after the install, on the install's as-of date, by restoring a copy of the instance saved at the end of the install (FR-34). After a reset the decision list is said to start fresh.
- **Online demo** — the public instance of OcuDocket.
- **Guide** — the route on Sam's screen for a juror or a visitor: Part 1, the demo script, and Part 2, one step for each of the four tasks. It is on by default and can be hidden (FR-47).
- **Demo script** — Part 1 of the guide: the four steps that take a person through one decision, or one job where no decision is open (FR-36, FR-47).
- **OcuDocket's REST API** — the web interface that Sam's screen and the MCP server both use.
- **MCP server** — OcuDocket's Model Context Protocol server. It runs outside the product's container.
- **Canned request** — one command that shows the MCP server working, with no model (FR-44).
- **Build step** — one of the steps in section 9, under the name its table gives.

## 4. Features

FR-2, FR-45, and FR-46 were removed on November 30, 2026. Their numbers are not reused.

### 4.1 The as-of date

**Description:** The supplied dataset is frozen at the snapshot date, and the product's shipped analytics use the clock, so their numbers change every day and differ for each juror. OcuDocket computes every figure from the dataset for an explicit as-of date, which is set at install, and shows that date. Weather data is the one exception: it describes the real present and carries its real time.

**Realizes:** UJ-1, UJ-3. **Build step:** 0.

#### FR-1: Every figure has an as-of date

Sam, or any caller of OcuDocket's REST API, can see the as-of date behind every figure computed from the dataset.

**Consequences (testable):**
- On a fresh install of the supplied dataset, every part of Sam's screen shows "Data as of Friday, December 11, 2026".
- The same install, run on two different calendar days, gives identical values for every figure computed from the dataset.
- Every response of OcuDocket's REST API states the as-of date it used. A KPI read serves the install's as-of date. The next-expiring-lot call accepts any date.
- The as-of date is set with one configuration value at install and no code change, and nothing on Sam's screen changes it. This is how the date moves if the organizers name another date as "today".
- For the supplied dataset, an install whose as-of date is set to the Monday date reproduces the December 14 figures in `addendum.md`, sections 1 to 3: for example 10 lots of expired stock holding 7,691 units, and 133 candy canes needed against 70 on hand.
- The README says, where it describes an install on a date after the snapshot date, that the dataset cannot know what arrived or shipped after the snapshot date.

### 4.2 Sam's screen and the decision list

**Description:** Sam gets one screen, in plain words and large type, that works on a tablet on its side and on a laptop. From the top it shows the as-of date, the guide while it is on, the decision list, the strip, and the warehouse KPIs. With the guide on, it also shows a way into each of the four tasks. Only real choices are on the decision list. The order is by deadline, then by money at risk, which follows the product's own measures of urgency and severity. Each decision shows its reason and its numbers, and states any assumption beside the number it affects.

**Realizes:** UJ-1, UJ-4. **Build step:** 0 for the shell of Sam's screen, 2a for the decision list.

#### FR-3: One screen for Sam

Sam can see what needs a decision today on one screen, without configuring anything.

**Consequences (testable):**
- Sam's screen is designed for a width of 1024 pixels and more. At 1024 by 768 pixels, a tablet on its side, the as-of date and the number of open decisions are visible without scrolling. With build step 2a complete, so is the first decision with its deadline, its money at risk, and its recommended option in one row. This is measured on a fresh decision list, with the guide on and with it hidden, and with a one-line notice showing at the top of Sam's screen. The notice for a failure and a row marked as failed are not counted, because neither is a state of the first view.
- Every install has a sign-in. On a local install Sam signs in with an account the install creates and the README states, and Sam's screen then opens on the decision list. On the online demo one button signs the visitor in (FR-36).
- A sign-in holds for one browser tab. Reloading the tab keeps Sam signed in and on the same view. A new tab asks for the sign-in again, and then opens the address it was asked for.
- The account's name and password can be changed with a configuration value at install `[ASSUMPTION A-38]`.
- Sam can sign out from Sam's screen on every install. Signing out returns to the sign-in.
- On a local install, a sign-in that ends by itself returns to the sign-in with a plain message.
- No text on Sam's screen uses an internal identifier: no issue number, no class name, and no part code without the part's name. The one exception is the full response of the next-expiring-lot call in task check 2 (FR-48).
- Sam's screen states in one line that Sam decides everything.
- With the guide on, each of the four tasks can be reached from Sam's screen in one step (with build step 1 complete). The step opens the task's task check (FR-48).

#### FR-4: The decision list holds only decisions, in order

Sam can read the open decisions grouped by deadline group, with the most money at risk first inside each group.

**Consequences (testable):**
- A decision is in "today" when its deadline is on or before the as-of date, in "this week" when its deadline is 1 to 7 days after the as-of date, and in "later" otherwise.
- Inside a deadline group, decisions are ordered by money at risk, largest first. Two decisions with the same money at risk are ordered by the earlier deadline.
- The deadline and the money at risk of each kind follow the table in section 4.4.
- Jobs and warnings never appear in the decision list.
- When a deadline group is empty, Sam's screen does not show it, except "today": when nothing is due today, Sam's screen says so.
- On a fresh install of the supplied dataset with build steps 0, 1, 2a, and 3 complete, the decision list holds exactly five decisions in this order. Today: short today (candy canes). This week: stop buying, order short parts, move suppliers, shipping rule. The dates and amounts behind this order are in `addendum.md`, section 4.
- With build steps 0 to 2a complete, the decision list holds two decisions, both under "this week": stop buying, then shipping rule.

#### FR-5: What a decision shows

Sam can read, for each decision, what is at risk, the deadline, every option with its effect, and the recommended option with its reason.

**Consequences (testable):**
- Every decision has at least two options and exactly one recommended option.
- The recommended option is selected by the rule for the decision's kind in section 4.4. It is not stored with the dataset.
- Every option states its effect in dollars and in units or lines, and a date where one applies.
- The reason for the recommended option is given in one or two sentences that include the numbers it rests on.
- Every decision includes a leave-as-is option, so that a deliberate "no" is recorded like any other choice.

#### FR-6: OcuDocket says what the data cannot tell it

Sam can see, beside each number that rests on an assumption, an assumption note in plain words.

**Consequences (testable):**
- Every decision that rests on the demand forecast says so and offers a cautious option; in "order short parts", "order nothing" is that option when the cautious order is left out (FR-16). [AMENDED 2026-12-12, Story 32.2, U-208]
- The assumption notes named for each decision in section 4.4 appear beside the numbers they affect, not in a footnote or in another part of Sam's screen.
- No option suggests a substitute part.

#### FR-7: The main number opens the rows behind it

Sam can open the rows behind the main number of each decision and each job `[ASSUMPTION A-35]`.

**Consequences (testable):**
- Each decision and each job has one list: the rows behind its main number (lots, sales order lines, purchase order lines, or shipments). The total comes first, and the rows add up to it. A row that a job's rule leaves out (FR-19) is marked as left out and is not in the total.
- The list shows all of its rows.
- A share shows beside it the two counts it is made of.
- The decision to order short parts also shows each short part's supply against need, week by week through the horizon.
- Rows are named in plain words (the part's name, the supplier's name, dates) and carry the as-of date.

### 4.3 Deciding

**Description:** Approve makes a real change, so the decision list visibly updates. Each decision goes through the product's issue flow: the product holds the issue, the options, and the recommended option, and the choice is recorded with the product's documented decision call. That call always takes about 5 seconds, so Sam's screen shows progress and never looks frozen.

**Realizes:** UJ-1, UJ-4, UJ-5. **Build step:** 2a.

#### FR-8: Approve applies the action

Sam can approve one option of a decision, and OcuDocket applies that option's action.

**Consequences (testable):**
- After a successful Approve, the decision leaves the decision list, and every figure on Sam's screen that the action affects shows its new value without a reload.
- Sam's screen then shows the decision's result: the option chosen and its stated effect, with each figure of that effect before and after. The decision log entry keeps the same result (FR-23).
- The product's issue for the decision is closed as decided, with the chosen option recorded.
- OcuDocket records the choice only through the product's documented decision call, and offers no other way to answer a decision.
- Every change to the product's data is made through the product's own data API and can be read back through it (section 6.1).
- A decision log entry exists for the choice (FR-23).

#### FR-9: A large amount asks first

Sam can see a large amount and agree to it before the action is applied.

**Consequences (testable):**
- When the approved option or the confirmed job has a large amount, Sam's screen shows its name and its amount and waits for Sam to agree.
- If Sam does not agree, nothing changes and nothing is logged.
- An option or a job without a large amount is applied with no second step. A leave-as-is option never asks.
- Only Approve and Confirm ask. A change Sam makes to the minimum days in the settings (FR-33) is applied at once.

#### FR-10: Progress, and a plain failure

Sam can see that an Approve is in progress, and what happened when it ends.

**Consequences (testable):**
- Sam's screen shows progress within 1 second of Approve. Within 10 seconds, in 9 cases out of 10, the decision has left the decision list and the affected figures show their new values `[ASSUMPTION A-25]`. [AMENDED 2026-12-13, owner decision U-245: the largest Approve, stop buying all lines (`stop-buying__all`, 172 lines), has its own bound: its result within 20 seconds, timed from agree to the result notice; basis (Story 3.5's rule): 0.33 CPU, 10 runs on c9b14232, max 15.436 s, median 13.70 s, x 1.25 rounded up to the next 5 s = 20 s (29.6% headroom); every other decision keeps 10 seconds in 9 cases out of 10]
- An action completes in full or leaves the data as it was. The tests of each action force a failure partway and check that no part of the change remains. The last consequence below covers the one case in which the data cannot be put back.
- If the action fails, Sam's screen says so in plain words, and the decision log records the failure. The decision stays on the decision list, marked as failed, until a reset. It cannot be approved again before then, and it is not counted among the open decisions. A job whose action fails stays in the strip in the same way, and cannot be confirmed again before a reset.
- If a failed action could not be put back, Sam's screen says that changes are stopped until a reset. Until then it offers no Approve and no Confirm, and OcuDocket takes no change through any channel.

#### FR-11: The decision list follows every action

Sam, and any other reader of the decision list, sees figures that reflect every action taken so far.

**Consequences (testable):**
- After any action, the figures of every open decision and job, and the KPIs on Sam's screen, are recomputed within the time FR-10 allows. For example, after the minimum days changes to 14, the pack-first list and shippable stock show their values for 14 days.
- The figures that a person's own action moved are marked on that person's screen for a short time: a soft background that fades over about two seconds, and a label in words, so that color is not the only signal. Where the device asks for reduced motion, the label shows without the fade. A figure that someone else's action moved shows its new value with no mark.
- If a decision was already approved from another session or through the MCP server, a second Approve is refused with a plain message, and the decision list refreshes.
- A decision, job, or warning whose condition no longer holds, after another action or by itself, leaves Sam's screen. Nothing is left waiting for it in the product.
- A decision, job, or warning that has left, and whose condition returns, does not come back before a reset. Each is raised once between resets.

#### FR-12: A settled decision stays settled

Sam can rely on a decision not coming back once an option is approved.

**Consequences (testable):**
- A settled decision does not return to the decision list before a reset, and Sam cannot take the choice back. This rule holds whichever option was approved, including the leave-as-is option.
- After the cautious option of "order short parts", the decision is settled like any other. Its result states the shortfall that remains, and no new decision is raised for it (with build step 3 complete).
- A second humid period, after the first has passed, raises a storm warning of its own.
- The README says plainly that there is no Undo, and that an approved decision stands until a reset.

### 4.4 The five decisions

**Description:** The supplied dataset gives five decisions. Each kind is defined by a condition in the data, and each recommended option by a rule, so the same rules run on another dataset in the same layout. The options of each with their worked numbers are in `addendum.md`, section 2.

**Realizes:** UJ-1. **Build step:** 2a for the shipping rule and stop buying, 3 for the other three.

| Kind | Raised when | Deadline | Money at risk |
| --- | --- | --- | --- |
| Shipping rule | Stock will expire unused by the horizon under the current minimum days, and a lower minimum days would save some of it | The first day after the as-of date on which a lot leaves shippable stock | The value of the stock that a minimum days of 0 would save |
| Stop buying | Covered parts have purchase order lines that can still be stopped (FR-14) | The earliest requested ship date among those lines | The value of those lines |
| Short today | A part is short today | The as-of date | The value of the sales order lines that wait under the leave-as-is option |
| Order short parts | One or more short parts exist | The earliest order-by date among the short parts | The forecast revenue not built if nothing is ordered |
| Move suppliers | Purchase order lines on order sit with an unreliable supplier | The earliest requested ship date, after the as-of date, among those lines | The value of those lines |

| Kind | Recommended option | After Approve |
| --- | --- | --- |
| Shipping rule | Keep the current minimum days. This is a fixed policy: the contest states the 3-week rule as given. | Settled. Sam can change the minimum days later in the settings (FR-33). |
| Stop buying | Cancel. This is a fixed policy: the parts are seasonal and their stock is already expiring. | Settled. |
| Short today | Pack by revenue per unit of the part when that ships more revenue than oldest first. Otherwise oldest first. | Settled for the as-of date. |
| Order short parts | The full order when it costs less than the forecast revenue it protects. Otherwise the cautious option, or "order nothing" when the cautious option is left out (FR-16). [AMENDED 2026-12-12, Story 32.2, U-208] | Settled. After the cautious option, the result states the shortfall that remains (FR-12). |
| Move suppliers | Move the lines for short parts, for parts short today and for any part that the lateness check finds newly short (a part that is not short now but would be if the unreliable suppliers delivered as late as the worst lateness on record), so the recommendation is the same whichever decision Sam approves first. This is a fixed policy: only those lines can add to a shortfall. [AMENDED 2026-12-13, Story 26.0, U-210] | Settled. |

Where a recommended option is a fixed policy, its reason and its numbers are still computed.

**How supply is compared with need.** These rules are OcuDocket's behavior, and the reference figures were worked with them. They work with the definitions under "Dates" and "Stock and supply" in section 3.

- The comparison runs day by day, from the as-of date through the horizon.
- A row of the demand forecast is spread evenly over the days of its period.
- An open sales order line is needed on its requested ship date. A line already past due is needed on the as-of date.
- Weeks run Monday to Sunday. For each basket and week, need is the larger of the demand forecast and the open sales orders. The sales orders are needed on their dates, and the part of the forecast above them is spread over the days of that week in proportion to the forecast for each day. The week that holds the as-of date counts only its days from the as-of date on.
- A shipment on the way, and a quantity on order, each count on the requested delivery date, or on the as-of date if that date has passed.
- Received goods carry no expiry date in the data and are treated as lasting through the horizon.
- Each day, in this order: deliveries are added, lots that can no longer ship are dropped, and then the day's need, with any need left unmet from earlier days, is taken from the stock that can ship, first-expiring-first. Stock can be packed on the as-of date.
- A day that ends with need unmet is a short day for the part, and the unmet need carries to the next day.
- Unit cost is one price per part, the same for every supplier. A basket's price is the value of its sales order line.
- The product's inventory prediction is not used.

#### FR-13: Keep or relax the shipping rule

Sam can choose the minimum days: keep the current value, or move to 14, 7, or 0 (pack until expiry).

**Consequences (testable):**
- The decision shows the stock that is not expired but expires within the current minimum days: for the supplied dataset, 54 lots holding 64,569 units, 52.6% of stock on hand.
- Each option shows the units and dollars it saves from expiring unused by the horizon. For the supplied dataset the figures are in `addendum.md`, section 2.4: 14 days saves 5,906 units worth $31,660.
- The recommended option is the leave-as-is option, which is also the cautious option: keep the current minimum days, 21 on a fresh install.
- Each lower option also shows the shelf life it leaves stores: the minimum days less the longest delivery to a store on record, which is 4 days in the supplied dataset. At 14 days that is 10 days.
- Assumption notes say that the savings rest on the demand forecast, that the contest states the 3-week rule as given, and that no minimum days saves the rest of the expiring stock.
- The action changes the minimum days. The new value stays until Sam changes it again. It does not end by itself after the peak weeks.
- After the action, shippable stock, the pack-first list, and every open decision that depends on the minimum days show their new values. For the supplied dataset, choosing 14 days takes shippable stock from 53,123 units to 70,248.
- A decision that has left does not come back before a reset, even when a later change to the minimum days brings its condition back (FR-11).

#### FR-14: Stop buying what is already covered

Sam can cancel, defer, or keep the purchase order lines for covered parts that can still be stopped.

**Consequences (testable):**
- A purchase order line can still be stopped when nothing on its purchase order has shipped and the line's requested ship date is after the as-of date.
- The decision names the covered parts, the total on order for them, and how much of it can still be stopped. For the supplied dataset: ten covered parts with 212 lines and $415,894.50 on order, of which 172 lines holding 48,640 units and $343,457.50 can still be stopped.
- The options are: cancel those lines (recommended), defer them to after the horizon (the cautious option), or keep everything (the leave-as-is option). The amount of the first two is the value of those lines.
- Assumption notes say that the cover rests on the demand forecast, that received goods carry no expiry date in the data, and that nothing in the data says an order can be canceled or deferred, or at what cost.
- The action of "cancel" takes those lines off order. The action of "defer" moves their requested ship and delivery dates to the first day after the horizon, and they no longer count as on order within the horizon. Either way, the value on order for covered parts falls by the option's amount. The decision's result and its decision log entry each state that value before and after: for the supplied dataset, $415,894.50 and $72,437.00.

#### FR-15: Short today

Sam can choose how to share a part that is short today among the sales order lines that need it.

**Consequences (testable):**
- For the supplied dataset the decision is for candy canes: 70 on hand, all of it shippable stock, and 86 needed by the sales order lines already due.
- The options are: pack first the sales order lines that earn the most revenue per unit of the part, or pack the oldest sales order lines first, which is the leave-as-is option. Each shows how many sales order lines ship, how many wait, and the revenue of each group. For the supplied dataset, 139 sales order lines are due. By revenue, 131 ship and 8 wait ($279.92). Oldest first, 129 ship and 10 wait ($499.90).
- The recommended option follows the rule in section 4.4.
- A sales order line ships whole or waits. Two lines with the same revenue per unit are ordered by the older requested ship date.
- The decision lists the shipments on the way that carry the part, with each one's estimated arrival, and says that ordering more cannot help today.
- The action records the pack list and marks as chased the listed shipments that are overdue (section 3, "Overdue shipment"), the same shipments the list flags as overdue. For the supplied dataset that is one shipment, of 440 candy canes, as of December 11, and four, of 1,047, as of December 14. [AMENDED 2026-12-12, Story 32.4, DW-608]
- The pack list can be opened from the decision log entry.
- On the pack list each sales order line shows whether it ships or waits, the store, the basket and its quantity, the requested ship date, the units of the part it needs, its revenue, and its revenue per unit of the part.
- OcuDocket does not record packing or shipping. The pack list is a plan, and stock on hand does not change.
- Neither option has an amount: a pack list orders, cancels, defers, moves, saves, and removes nothing. So a "short today" decision never asks for agreement (FR-9).

#### FR-16: Order short parts

Sam can order the short parts in full, order for a shorter period when that orders something and less than the full order, or order nothing. [AMENDED 2026-12-12, Story 32.2, U-208]

**Consequences (testable):**
- One decision covers all short parts and shows, for each part, its shortfall through the horizon, its order-by date, and the short day that date is worked from. For the supplied dataset the short parts are Dark Chocolate Santas and Gingerbread Cookies, and their order-by dates are December 14 and December 27. The figures are in `addendum.md`, section 2.2.
- A short day that comes too soon for any order to prevent is shown as a fact: how much is short, on which day, and for how long. An assumption note says that ordering cannot help, and names the deliveries that close the gap. For the supplied dataset, Dark Chocolate Santas are short by 212 on Monday, December 14, for one day, and the deliveries due on December 15 close it.
- The options are: order the full shortfall, order only what is needed through the end of the current month (the cautious option), or order nothing (the leave-as-is option). Each shows its cost. "Order nothing" shows the forecast revenue not built. The cautious option is left out when it would order 0 units or the same units as the full order; "order nothing" is then also the cautious option, and when no short day through the end of the month can be covered by an order placed on the as-of date, it carries one note that says so, with the first short day an order can cover. [AMENDED 2026-12-12, Story 32.2, U-208]
- The recommended option follows the rule in section 4.4.
- An assumption note says the shortfall exists only against the demand forecast, and shows the demand forecast beside the open sales orders: for the supplied dataset, 10,152 baskets forecast against 916 on open sales orders.
- Each order goes to the supplier with the highest on-time share. Two suppliers with the same on-time share are ordered by the larger number of delivered shipments. The decision names the supplier with its on-time share, and an assumption note says that in the data every supplier supplies every part at the same price.
- The action creates one purchase order for each part ordered. Its requested delivery date is the day before the short day the order-by date is worked from: for the supplied dataset, December 21 for Dark Chocolate Santas and January 3 for Gingerbread Cookies.
- Afterward each ordered part has no short day from that delivery date through the period ordered, and the new purchase order lines count as on order. A short day before the delivery date remains and is still shown.

#### FR-17: Move work between suppliers

Sam can move purchase order lines on order away from unreliable suppliers.

**Consequences (testable):**
- The decision names the unreliable suppliers with their records. For the supplied dataset: Golden Oven Bakery, on time for 186 of 292 deliveries, and Prairie Crunch Snacks, on time for 159 of 267.
- The options are: move the lines for short parts and for parts short today, move all lines on order with unreliable suppliers, or leave as is. Each shows the lines, units, and dollars moved, and the number of lines expected late. For the supplied dataset the first moves 12 lines worth $8,233 and the second 80 lines worth $131,166.50.
- The recommended option follows the rule in section 4.4.
- The number of lines expected late is worked line by line: one minus the on-time share of the supplier the line ends up with, added up and rounded.
- Assumption notes say that price and parts are identical across suppliers in the data, that nothing in the data says an order can be moved, and that the move only reduces a risk and closes no shortfall: even without it, the worst lateness on record creates no new short part.
- The action changes the supplier on the moved lines to the supplier FR-16 would choose. Afterward the value on order with unreliable suppliers falls by the option's amount.

### 4.5 The "to do and watch" strip

**Description:** Jobs, warnings, and the pack-first list sit apart from the decision list so the list stays short. Sam confirms a job, which applies its action and is logged. A warning has no action, and neither has the pack-first list.

**Realizes:** UJ-1, UJ-2. **Build step:** 2a for removing expired stock, the pack-first list, and the storm warning's place in the strip, 3 for chasing overdue shipments, `soft-goods` for the storm warning's soft goods figure.

#### FR-18: The strip

Sam can see the open jobs, the warnings, and the pack-first list in the strip, apart from the decision list.

**Consequences (testable):**
- Each job, each warning, and the pack-first list is backed by one of the product's issues.
- Each job shows what to do, how much is involved in units and dollars, and its one action.
- Confirm applies to a job's whole list. Sam does not choose rows.
- A confirmed job has a decision log entry.
- On a fresh install of the supplied dataset with build step 2a complete, the strip holds one job (remove expired stock), the pack-first list, and the storm warning from the recorded sample. Build step 3 adds a second job (chase overdue shipments). Build step `soft-goods` adds the soft goods figure to the storm warning and changes nothing else in the strip.

#### FR-19: Remove expired stock

Sam can confirm the removal of expired stock from stock on hand.

**Consequences (testable):**
- The job lists each lot of expired stock with its part, units, value, and expiry date. For the supplied dataset: 8 lots, 5,091 units, $24,600.50.
- A lot in the Packaging category is listed with an assumption note that packaging with an expiry date may be a data error. It is marked as left out, and Confirm does not remove it `[ASSUMPTION A-28]`.
- The job's figures, the total of its list (FR-7), and its amount state what Confirm removes: every listed lot except the packaging lot. For the supplied dataset: 7 lots, 3,325 units, $19,302.50.
- The action removes those lots. Afterward stock on hand and expired stock fall by the units removed. For the supplied dataset, expired stock falls from 5,091 units to 1,766.
- After Confirm, the job is marked as confirmed and cannot be confirmed again before a reset. While a packaging lot is left, the job stays in the strip and lists that lot with its note.

#### FR-20: The pack-first list

Sam can see which lots to pack first this week.

**Consequences (testable):**
- The list holds the lots whose last day to ship under the minimum days is the as-of date or one of the next 6 days, in order of that day, with part, units, and value. For the supplied dataset on the default as-of date the list is in `addendum.md`, section 3: 5 lots holding 4,457 units.
- The list uses the same rule as the next-expiring-lot API (FR-25): for any part, the first lot of that part on the list is the lot the API returns when called with the current minimum days.
- The list says how many of its units this week's need is expected to use.
- The pack-first list is a list and nothing more. It has no Confirm and no action, it changes no stock, and it has no decision log entry.

#### FR-21: Chase overdue shipments

Sam can see the overdue shipments and mark them as chased.

**Consequences (testable):**
- The job lists each overdue shipment with its supplier, parts, units, value, and days on the way. For the supplied dataset: 18 shipments, 9,507 units, $50,882.50.
- Overdue shipments that carry a short part, or a part short today, are listed first.
- Wherever OcuDocket shows a shipment on the way, it shows its estimated arrival. An overdue shipment shows "at least as long as the longest delivery on record" in its place, the overdue rule itself (see Overdue shipment). [AMENDED 2026-12-13, Story 26.3, U-240 A-1 (DW-653): was "longer than any delivery on record"]
- The action marks every listed shipment as chased. A chased shipment shows as chased, with the time, wherever it is listed, and leaves the job's list. The job leaves the strip when no overdue shipment is left unchased.
- The job has no amount, because marking a shipment as chased orders, cancels, defers, moves, saves, and removes nothing. So it never asks for agreement (FR-9), whatever the value of the shipments.

#### FR-22: The storm warning

Sam can see a storm warning for each humid period in the weather forecast.

**Consequences (testable):**
- There is one storm warning for each humid period that starts within 48 hours of the time of the weather forecast, not one for each reading. A run of humid hours shorter than the shortest humid period raises none.
- The storm warning shows when the humid period starts, how long it lasts, and its highest forecast humidity. The start is a real date and time, not a time on the as-of date.
- The humid period's issue is the storm warning from build step 1 on, where task check 3 shows it (FR-26). It is in the strip from build step 2a on. Its line on Sam's screen and the title of the product's issue both contain the word "humidity", so that a juror finds task 3 under the contest's name.
- With build step `soft-goods` complete, it also shows the shippable stock of soft goods on the as-of date, in units and dollars by category, and claims nothing more: it names no place in the warehouse and costs no option. That build step adds this figure and changes nothing else about the storm warning.
- It shows where its humidity data came from, the weather source or the recorded sample, and the time of that data.
- An assumption note says that the weather forecast is for outdoor air, and that the data has no reading from inside the warehouse.
- A storm warning from the weather source leaves the strip when its humid period has passed or two good weather fetches in a row no longer hold it, so one changed or odd forecast cannot drop it [AMENDED 2026-12-06, Story 20.4, owner ruling U-110; AMENDED 2026-12-07, built by Story 20.5 (split from 20.4, U-120): "two good fetches", a failed attempt counts for neither]. If a later weather forecast holds a humid period with the same start again, its storm warning does not come back before a reset (FR-11). A humid period with another start is a new storm warning. A storm warning from the recorded sample does not leave the strip, and it is there again after a reset (FR-30).

### 4.6 The decision log

**Description:** The product does not record who decided or when. OcuDocket keeps its own record.

**Realizes:** UJ-1, UJ-4, UJ-5. **Build step:** 2a.

#### FR-23: Every choice is on record

Sam can read the decision log: every approved decision, every confirmed job, and every change to the minimum days in the settings, newest first.

**Consequences (testable):**
- Each entry holds: the clock time, the as-of date, who decided, the channel, the decision or job, the option chosen, the option's stated effect at the time with its figures before and after, and whether the action succeeded.
- "Who decided" is the signed-in user on a local install. On the online demo it is "Demo visitor" `[ASSUMPTION A-38]`. Through the MCP server it is the account in the MCP server's configuration.
- The entry of a failed action says that it failed.
- A change Sam makes to the minimum days in the settings has an entry too.
- A settled decision can be opened from its decision log entry. It is shown from one copy kept with the entry: its figures, its options, and its assumption notes as they stood when its option was approved, with the chosen option marked. The copy does not hold the rows behind its main number (FR-7), and the decision cannot be approved from there.
- The decision log keeps its entries until a reset.

### 4.7 The four contest tasks

**Description:** All four tasks are required content. With the guide on, each has a task check on Sam's screen (FR-48). Each uses the product features the contest names for it, in the product's own way, and each answer is correct for the snapshot date with its definition shown.

**Realizes:** UJ-3. **Build step:** 1.

#### FR-24: Task 1, on-time delivery by supplier

Sam can see each supplier's on-time share, as a KPI over a cube that brings in purchase orders and supplier shipments.

**Consequences (testable):**
- The KPI counts delivered shipments only, against the requested delivery date.
- For each supplier it shows the delivered count, the on-time count, and the on-time share to one decimal place, computed from the counts.
- For the supplied dataset the values match `addendum.md`, section 1.2: for example Golden Oven Bakery 186 of 292 (63.7%), and Ribbon & Box Packaging 262 of 269 (97.4%).
- The definition is shown with the KPI.

#### FR-25: Task 2, the next-expiring-lot API

A caller can ask OcuDocket's REST API for the in-stock lot of a part that expires next, skipping expired stock and lots that expire too soon to ship.

**Consequences (testable):**
- The request takes the part. It also takes an as-of date and a minimum days, each optional.
- The call needs a sign-in, like every call (FR-41). Its address opened by itself in a browser is refused, with status 401. The README's example carries the account's name and password, so it runs as one command.
- When the minimum days is not given, 21 is used, as the contest states the rule, whatever the current setting. When the minimum days is not given and the current setting is not 21, the response also states the current setting.
- The response gives the lot's quantity and expiry date, and the product's identifier of the inventory row, so that a caller can act on the lot it was given. It states the as-of date and the minimum days it used.
- A lot with a quantity of 0 is never returned. For the supplied dataset, candy canes return a lot of 10 units that expires in 2028.
- When no lot qualifies, the response says so and says why: how many lots were skipped as expired, as too soon to ship, or as empty.
- An unknown part and an invalid date each get a clear error, not an empty answer.

#### FR-26: Task 3, humidity alerts

OcuDocket takes in humidity readings and the weather forecast for the warehouse's location from a weather source, and the product raises an issue when humidity is high.

**Consequences (testable):**
- Readings and the weather forecast arrive on a schedule through the product's own integration and are stored in the product's data model. The request to the weather source, and the parsing of its answer, run in Embedded Python inside the product's instance.
- A KPI over a cube of that data raises one issue for each humid period, and the product creates it.
- The weather forecast is used, not only the current reading, so the issue is raised before the humid period starts.
- With the recorded sample loaded, the issue for its humid period is raised within 2 minutes of the recorded sample being loaded and with no network call `[ASSUMPTION A-25]`. The README's step for task 3, and task check 3 (FR-48), run on the recorded sample.
- Task check 3 also shows the latest reading from the weather source with its time, so that a juror sees data arriving and not only a saved file. If the weather source has not answered yet, the task check says so. If the install recorded no weather source, the task check says that the live weather feed is switched off, and that the check does not need it. [AMENDED 2026-12-16, lead (DW-768): the shipped texts of Stories 30.7, 30.8, 30.10 and 30.14]
- The issue is shown as the storm warning (FR-22) from this build step on: in task check 3, and in the strip once build step 2a is complete. Task check 3 and the README name it "Task 3, humidity alerts: the storm warning". Until build step `soft-goods` is complete, it has no figure for soft goods.

#### FR-27: Task 4, the warehouse KPIs

Sam can see, beneath the decision list, the KPIs Sam cares about most, each defined in the product's KPI framework over a cube.

**Consequences (testable):**
- With build step 1 complete the KPIs are: the share of stock expiring within 3 weeks, expired stock, late sales orders, revenue by basket, the on-time share by supplier, overdue shipments, and humidity now with the forecast peak. With build step 2a complete, shippable stock under the current minimum days joins them, which makes eight `[ASSUMPTION A-27]`. The value on order for covered parts is not a KPI: it is a figure of the "stop buying" decision (FR-14).
- For the supplied dataset on the default as-of date: 52.6% of stock on hand is not expired and expires within 21 days, expired stock is 8 lots holding 5,091 units, late sales orders are 94, and there are 18 overdue shipments.
- Late sales orders are sales orders not fully shipped whose requested ship date is before the as-of date. The definition is shown, because another reading gives 113.
- Revenue by basket is the value of sales order lines ordered, by basket. For the supplied dataset the baskets add up to $361,968.39.
- Counts of shipments and sales order lines leave out the sales shipment lines of quantity 0.
- The README's expected values hold on a fresh install and just after a reset.

#### FR-28: Every KPI shows its definition

Sam, or a juror, can read how any KPI is counted, in plain words, from the KPI itself.

**Consequences (testable):**
- Each KPI on Sam's screen has its definition one step away: what is counted, against which date, and what is left out.
- The README states the same definitions and the expected values for the supplied dataset.

#### FR-29: IRIS BI dashboards and pivots

Sam, or a juror, can open IRIS BI dashboards and pivot tables over the same cubes from Sam's screen.

**Consequences (testable):**
- At least one dashboard shows the supplier, expiry, and sales figures, and its values agree with the KPIs on Sam's screen for the as-of date.
- The dashboards open on a fresh install with no manual setup. If a sign-in stands between Sam's screen and the dashboards, it takes the same account, and the README says so.
- The way to the dashboards is on Sam's screen with the guide on and with it hidden.
- OcuDocket does not depend on the Workbench tool at run time and never exposes it.

#### FR-48: A task check for each of the four tasks

A juror can check each of the four tasks on Sam's screen against the answer the README states.

**Consequences (testable):**
- Each of the four tasks has a task check, one step from Sam's screen with the guide on (FR-3). Each step of Part 2 of the guide opens one (FR-47).
- The four ways into the tasks, the four task steps of the guide, and the titles of the task checks use the contest's own names for the tasks: "Supplier performance KPI", "Next-expiring lot API", "Humidity alerts", and "Warehouse dashboard". The one exception is the title of task check 3, which is "Task 3, humidity alerts: the storm warning" (FR-26). These words show only with the guide on.
- The task checks belong to the guide. With the guide hidden, the four ways in and the task checks do not show, and no text on Sam's screen names the contest, the README, or a task by its number. Sam keeps the warehouse KPIs with their definitions, the storm warning, and the way to the IRIS BI dashboards.
- A task check shows the README's expected answer beside the figure on Sam's screen, and says in words whether the figure matches. What is compared for each task is what FR-24 to FR-29 state for the supplied dataset.
- Where a figure differs from the README's answer and an action has been applied since the install or the last reset, one sentence says that the figure has changed since the decision list was last fresh. That sentence does not read as a mismatch, so the task checks hold on an online demo that other visitors have used.
- On a fresh install of the supplied dataset on the default as-of date, and just after a reset, every comparison in every task check is a match.
- On other data, such as the second dataset (FR-39) or an install set to the Monday date (FR-1), a task check shows its figures and compares nothing. It says in one line that the README's expected answers are for the supplied dataset on the default as-of date.
- Task check 2 makes the real next-expiring-lot call with the README's example (FR-25) and shows the answer in plain words. It gives the call's address as text to copy, and never as a link. The line beside it says that the address opened by itself in a browser is refused, with status 401, because the call needs the account, and that the README has the full command. The full response is one step away.
- On the online demo, where the shared account is public by design (FR-38), task check 2 shows the full command with the account in the address's place, ready to copy. This holds only if a call that carries a name and password holds a license unit for no more than a moment, which is not yet tested. If it does not hold, task check 2 shows no command with the account, and the README points to the account in another way.
- That full response is shown as OcuDocket's REST API sent it, with the product's identifier of the inventory row (FR-25). It is the one exception to FR-3's rule on internal identifiers.

### 4.8 Data feeds and their health

**Description:** The weather source failed on about a third of calls in testing. Sam must know when humidity data is stale, and the online demo must never look broken because of it. Weather data runs on real time while every other figure runs on the as-of date, so each humidity figure is labeled with its source and its time.

**Realizes:** UJ-2. **Build step:** 1 for FR-30, `health-view` for FR-31.

#### FR-30: The weather feed never breaks Sam's screen

Sam can always see humidity data with its source and its time, whether or not the weather source answers.

**Consequences (testable):**
- A failed fetch is retried, and Sam's screen keeps showing the last good reading with its time.
- Each humidity figure shows the date and the time of its data (section 5). None shows an age as a length of time. When the last good reading from the weather source is 3 hours old or more, the figures from the weather source are marked as stale `[ASSUMPTION A-36]`.
- The install loads the recorded sample, and it is there again after a reset. It contains one humid period under the default settings, at least 12 hours in a row at 90% relative humidity or more, so task 3's issue is present from the start with no network call.
- The recorded sample is read against the time it was recorded, not against the clock. Every figure from it is labeled as recorded, with that time.
- Readings from the weather source are stored beside the recorded sample and labeled with their real time. They raise their own issues and never remove or replace the one from the recorded sample.
- With the network disconnected, every part of Sam's screen loads with no error.

#### FR-31: The health view

A person running OcuDocket can see how the weather feed is doing: its errors by type, against its total errors and its total attempts.

**Consequences (testable):**
- The health view covers the weather service of the product's production, which fetches the weather feed (FR-26). It shows the errors by type, the total errors, and the total attempts. The types are: no answer, a refused connection, and an answer that could not be read `[ASSUMPTION A-36]`.
- It counts from the install or the latest reset, not over a rolling period, and it says since when it counts.
- It is built as a cube, a KPI, and a part of Sam's screen. Built this way, it implements Ideas Portal idea DPI-I-772. The README quotes the idea and links to it.

### 4.9 Install, settings, and reset

**Description:** The contest team runs the install as written, and there are no releases after the code freeze. The product's image ships empty, so the install does everything.

**Realizes:** UJ-3. **Build step:** 0 for the install, the reset, and the IPM package with its install test, 2a for the settings. The IPM package is published in the release procedure.

#### FR-32: One command to a working screen

A person with Docker can go from the repository to a working Sam's screen with one command and no manual step.

**Consequences (testable):**
- The command needs no account, key, or sign-up, and nothing beyond Docker and the repository.
- It loads the supplied dataset, including the bill of materials, and checks the row counts of every load. It reports each check as it passes. A failed check stops the install with a plain message that names the check.
- Before it reports ready on the supplied dataset and the default as-of date, it compares the reference figures with what OcuDocket works from the loaded data, as the IPM package does (FR-35). If one differs, the install stops with a plain message.
- It does not fail because a port is in use. It uses a free port and prints the address of Sam's screen.
- It creates the account Sam signs in with (FR-3), and prints its name beside the address.
- With the image already on the machine, Sam's screen works within 5 minutes of the command starting, and the decision list is complete within that time. The README states the size of the image and how long the download took at the rehearsal.
- The README's install steps are the steps an automated test runs, word for word.
- The command runs on macOS and Linux, on Apple Silicon and on Intel or AMD processors. It is rehearsed on a clean machine with macOS and on one with Linux before the release.
- The README says what the install was tested on, by name, and says that Windows through WSL 2 is not tested. For a machine with no bash it gives `docker compose up -d` and the default address.

#### FR-33: Settings Sam can see

Sam can see every setting that changes a figure, with its current value, beside the figures it affects.

| Setting | Default |
| --- | --- |
| Minimum days | 21 |
| Soft goods categories | Cookies and Candy `[ASSUMPTION A-22]` |
| Humidity threshold | 90% relative humidity |
| Shortest humid period | 12 hours in a row |
| How far ahead a storm warning looks | 48 hours `[ASSUMPTION A-23]` |
| Large amount | $10,000 `[ASSUMPTION A-20]` |
| On-time share below which a supplier is unreliable | 75% `[ASSUMPTION A-21]` |

**Consequences (testable):**
- Sam's screen shows each setting in the table with its current value.
- Sam can change the minimum days on Sam's screen at any time, which is how Sam returns to 21 days. The change asks nothing, whatever it saves, and has a decision log entry (FR-23). The other settings are set at install `[ASSUMPTION A-26]`.
- A changed setting takes effect on every figure that depends on it, and a reset returns every setting to its value just after the install.
- Each setting appears with the build step that brings the figures it affects.

#### FR-34: Reset

A person running OcuDocket on a Docker install can return it to its state just after the install with one command.

**Consequences (testable):**
- The install ends by saving a copy of the instance, and a reset restores that copy. The README gives the command.
- After a reset, the dataset, the decision list, the strip, the settings, and every figure match a fresh install, and the decision log is empty.
- A reset keeps the install's as-of date. Another date is another install.
- Everything an action added is gone: purchase orders created, pack lists, and chased marks.
- Nothing from before the reset is left waiting in the product: no issue, no analysis, and no pending choice.
- Sam's screen is usable again within 60 seconds of the reset starting `[ASSUMPTION A-25]`. For the seconds a reset takes, the online demo shows a "starting fresh" page, and a local install shows the failure notice with "Try again" (section 5).

#### FR-35: The IPM package

A person with a running instance of the required image can install OcuDocket with the InterSystems Package Manager.

**Consequences (testable):**
- The README gives the command that installs the InterSystems Package Manager first, because the image does not include it, and then the one command that installs the IPM package.
- The IPM package installs everything that runs inside the product's instance, including Sam's screen.
- The install loads what is missing, and replaces and deletes nothing. If the instance holds no supply chain data, it loads the supplied dataset, as on a clean install.
- If the instance already holds the supplied dataset, the install leaves it as it is. If the bill of materials alone is missing, it loads the bill of materials. That is the state of an instance after the dataset was loaded with the product's own loader, which leaves the bill of materials out.
- In any other state, such as a table that is partly loaded or has another number of rows, the install stops with a plain message and installs nothing.
- Then the install compares the reference figures for the supplied dataset on the default as-of date with what OcuDocket works from the data in the instance. If one differs, it stops with the same message and installs nothing. Sam's screen therefore never shows task checks that cannot match.
- The message says to install on a clean instance of the required image.
- Afterward Sam's screen, the guide, the four tasks, and the decision list work as they do after the install.
- An IPM install on an instance that OcuDocket's install did not start has no reset, because a reset needs the Docker install (FR-34). The README says that an install from the IPM package has no reset, and that the way to start again there is to install again on a clean instance.
- The IPM package and its install test arrive with build step 0. The test has three cases on every change. On a clean container of the required image the install succeeds, and the test ends with the same check as the test of the Docker install. On a container that holds the supplied dataset with no bill of materials the install succeeds. On a container whose data differs the install stops with the message. The package is published in the release procedure.
- The README says all of this in its section on the IPM package: what the install loads and what it leaves, the states in which it stops, the comparison, and what the message says.
- The README says, where it claims the IPM bonus, that the MCP server is a separate, optional piece that the IPM package does not install.

### 4.10 The online demo

**Description:** Jurors and voters meet OcuDocket here first, and voting runs for a week with no releases. Visitors share one instance, so the online demo resets by itself.

**Realizes:** UJ-4. **Build step:** 2a.

#### FR-36: A public demo with a one-button sign-in

A visitor can open the online demo and complete one decision by following the demo script.

**Consequences (testable):**
- Until the release, the online demo can be reached only with a password.
- The online demo opens on a sign-in with one button, "Enter the demo", which signs the visitor in with a shared account. Sam's screen then opens and shows the guide (FR-47). Part 1 of the guide is the demo script: open the decision the guide names, read the recommended option, approve it, and open the decision log. Where the recommended option of that decision has a large amount, the demo script includes agreeing to it.
- At the release rehearsal, a person who has not seen OcuDocket before completes the demo script in 3 minutes or less, against a target of about two, and can then say what was recommended, why, and one thing the data could not show `[ASSUMPTION A-34]`. The same rehearsal times the whole guide (FR-47).

#### FR-37: The demo resets itself

A visitor can see when the decision list starts fresh, and is not left for long with nothing to decide.

**Consequences (testable):**
- The online demo resets by itself, so that the decision list starts fresh: 10 minutes after the last change, and no later than 30 minutes after the first change that follows the install or a reset `[ASSUMPTION A-18]`. A change is an Approve, a Confirm, or a change to the minimum days in the settings, whether its action succeeded or failed. One that is refused (FR-11) is not a change. [AMENDED 2026-12-16, owner decision epic-30-demo-reset: 5 -> 10 minutes; Story 30.2]
- While nothing has changed since the install or the last reset, no reset is due and none happens.
- One line on Sam's screen says when the decision list starts fresh. Once a change has made a reset due, the line gives its time, and it is not a countdown. Until then it says that nothing is due. On a local install no reset is ever due, and the line does not show.
- Nothing warns a visitor before a reset, and a visitor cannot start one.
- A visitor who has Sam's screen open across a reset sees one plain message that the decision list has started fresh. The message is one line with no button, and it goes away at the visitor's next change.
- Once a day, at a quiet hour, the online demo is also installed again from scratch. That takes a few minutes, and for that time a visitor sees the "starting fresh" page (FR-34).

#### FR-38: The demo stays up and exposes only what a visitor needs

A visitor can reach Sam's screen, OcuDocket's REST API, and the IRIS BI dashboards for viewing, and nothing else.

**Consequences (testable):**
- A visitor cannot reach the product's administration pages, the Workbench tool, or any way to run a free query or change a cube.
- The shared account's password is public by design and is made at install. The other passwords the online demo sets are not the defaults and are not in the repository.
- No account that the product's image ships can sign in to the online demo.
- After a crash or a restart of its server, the online demo comes back by itself as it was, and starts fresh by FR-37's rule.
- A check outside the server tells the owner when the online demo does not answer.
- Before the release, the online demo is measured with 10 visitors at once, some of whom open an IRIS BI dashboard. It stays within the license and within 4 GB of memory, and an eleventh visitor still gets Sam's screen `[ASSUMPTION A-34]`.
- If visitors who open dashboards use up the license, Sam's screen still opens for the next visitor, and a visitor who cannot get a dashboard sees a plain message.

### 4.11 The second dataset and the back-test

**Description:** A second dataset shows that the decisions come from rules, not from numbers fitted to one file. The back-test shows how good the estimated arrival is.

**Realizes:** UJ-3 in passing: a juror can install with the second dataset. **Build step:** `second-dataset` for FR-39, `back-test` for FR-40.

#### FR-39: A second dataset and its generator

A person installing OcuDocket can choose a second dataset in place of the supplied dataset. No work on this requirement starts before the bonus is defined (SM-C3).

**Consequences (testable):**
- A generator produces the second dataset: a whole dataset in the same file layout as the supplied dataset. Its inputs are a seed and a snapshot date, and the same inputs give the same files `[ASSUMPTION A-29]`.
- The generator runs in Embedded Python inside the product's instance.
- One generated dataset is in the repository. It passes the install's row-count checks (FR-32), and Sam's screen shows a decision list for it.
- The tests compare OcuDocket's figures for the second dataset with a saved copy of those figures, which a person has reviewed once. An automated check on the second dataset also shows each of the five kinds either lists at least one decision or states its own no-decision reason, and no call answers 500. [AMENDED 2026-12-13, owner (via the Contest Planner), reversing U-238: the full FR-39 scope is restored; the reviewed expected answers and the figure comparison for the second dataset are delivered fix-forward by Story 21.5; U-242, U-243 and DW-705 stand]
- The install loads the second dataset through the same path, chosen with one configuration value at install, with no change to code, and Sam's screen shows the second dataset's snapshot date.
- The README says how to generate a dataset and how to install with it. One line of it makes another dataset from a different seed.

#### FR-40: The published back-test

A reader can see how well the estimated arrival performs against the delivery record.

**Consequences (testable):**
- The back-test measures three estimates against the actual delivery date over all delivered shipments, as mean absolute error in days: the ship date plus 3 days, the ETA field, and the requested delivery date. For the supplied dataset, on 1,667 shipments: 1.43 days, 2.09 days, and 2.19 days.
- The result is in the README and can be reproduced with one command.

### 4.12 OcuDocket's REST API

**Description:** Sam's screen and the MCP server use one web interface, so a developer can rely on it too. The contest's task 2 is one call in it.

**Realizes:** UJ-5. **Build step:** 0 for the sign-in, 1 for the next-expiring-lot call and the KPIs, 2a for the rest. A call that serves a later build step arrives with that step.

#### FR-41: One documented contract

A developer can read everything Sam's screen shows, and do everything it does, through OcuDocket's REST API.

**Consequences (testable):**
- The calls are: the decision list, one decision with its options (open, settled, or failed), Approve, the strip, Confirm for a job, the decision log, the KPIs with their definitions, the settings, and the next-expiring-lot call (FR-25). The calls also state when the decision list next starts fresh, or that nothing is due (FR-37).
- The calls also cover: the rows behind the main number of a decision or a job (FR-7), the pack list (FR-15), what a task check compares and how the comparison stands (FR-48), the health view (FR-31), a change to the minimum days in the settings (FR-33), and which build steps are present. Each arrives with the build step that brings the requirement named beside it.
- Every call needs a sign-in, on every install (FR-3). Sign-in, refresh, and sign-out are the platform's own calls. They sit beside the paths of OcuDocket's own calls, and the contract names them.
- The main calls are documented in the README or a document it links to, each with a working example. The contract is published in a machine-readable form and covers every call `[ASSUMPTION A-31]`.
- Every error that OcuDocket's REST API writes has the same shape: a plain message and a code a program can test. A refused sign-in or a missing token is the one exception: the platform answers it itself, with status 401 and no message.
- Sam's screen uses no call that is not in the contract.

### 4.13 The MCP server

**Description:** The MCP server offers the same decisions through OcuDocket's REST API. It holds no model. A client brings its own. The MCP server runs outside the product's container (section 6.1), on the person's own machine, so the IPM package cannot install it. It is not on the online demo. A model appears with it in the video only (section 6.3). It earns no bonus points and does not by itself answer the jury's question about Sam.

**Realizes:** UJ-5. **Build step:** the MCP server's own, the last of the planned build steps and the first to be cut (section 9.2).

#### FR-42: Read the decisions from an MCP client

An MCP client can read what Sam's screen shows.

**Consequences (testable):**
- The tools are: the decision list, one decision (with its options, reasons, and numbers), the next-expiring lot for a part (FR-25), the on-time share by supplier, and the storm warning. The last returns the storm warning as FR-22 defines it, with the soft goods figure once build step `soft-goods` is complete.
- For the same as-of date, each tool returns the same decisions and figures as Sam's screen.

#### FR-43: Approve a decision from an MCP client

An MCP client can approve an option of a decision, when the request states the option and its amount.

**Consequences (testable):**
- The tool applies no action unless the request names the option and repeats its amount. For an option that has no amount, such as a leave-as-is option or an option of a "short today" decision, the request names the option and states that it has no amount.
- The choice goes through the same call as an Approve on Sam's screen, with the same result.
- The decision log entry shows the MCP server as its channel.
- An Approve of a decision already approved elsewhere is refused with a plain message, and the tool returns the current decision list.

#### FR-44: The canned request

A person can see the MCP server working with one command and no model.

**Consequences (testable):**
- The command starts the MCP server, lists its tools, calls the tool for the decision list, and prints the answer.
- The printed decisions match Sam's screen.
- The same command runs as an automated test.
- The MCP server runs on the person's own machine and needs Node.js there. The install does not start it.
- The MCP server signs in with the account in its configuration, and the canned request works with the account the install creates (FR-3).
- The README gives the steps to connect an MCP client to the MCP server.

### 4.14 The guide

**Description:** Sam's screen is written for Sam and tuned for the contest's jurors and voters, who should see the main features and check the four tasks in 5 minutes or less. The guide is a short route on Sam's screen: the demo script first, then one step for each of the four tasks. It moves on from what the person following it actually did. It is there for the juror and the visitor. Sam hides it with one switch, and nothing of it shows then.

**Realizes:** UJ-3, UJ-4. **Build step:** 1 for Part 2, 2a for Part 1.

#### FR-47: The guide

A juror, or a visitor to the online demo, can follow the guide on Sam's screen from the first view to its finish: approve one decision and see the data change, then check each of the four tasks.

**Consequences (testable):**
- The guide is on by default on every install: the online demo, a local install, and an install from the IPM package.
- A switch on Sam's screen hides the guide and shows it again, and the browser remembers the choice. With the guide hidden, nothing of the guide shows, the task checks included, and no contest wording shows (FR-48). The rest of Sam's screen is unchanged.
- The guide has two parts. Part 1 is the demo script (FR-36), and it arrives with build step 2a. Part 2 has one step for each of the four tasks, and it arrives with build step 1. Each step of Part 2 carries the contest's own name for its task and opens that task's task check (FR-48).
- The guide names the item that the demo script opens: the first open one in a fixed order. The order is: "stop buying" (FR-14). Then "short today", "order short parts", and "move suppliers", once build step 3 brings them. Then the job "remove expired stock". Then the job "chase overdue shipments". The shipping rule is last, because its recommended option changes nothing. So while "stop buying" is open, the demo script is the same route whichever build steps are complete. Where the named item is a job, the person confirms it in place of approving.
- A step of the guide is done because of what the person following it did on Sam's screen, never because a control of the guide was pressed.
- The guide's button opens a part of Sam's screen, such as the decision log or a task check, and does nothing else. The guide never approves, confirms, or agrees to anything. Only the person's own Approve, Confirm, or agreement changes the data.
- With the guide on, the guide opens with one sentence that tells the person they are in Sam's place, on the morning of the as-of date, and that the decision list holds the decisions the data needs from Sam. The guide's finish says once that every recommendation comes from stated rules, with no AI model. Both follow section 6.3.
- At the release rehearsal, a person who has not seen OcuDocket before follows the whole guide in 5 minutes or less. The time is counted from the first view of Sam's screen, which follows the sign-in on every install. The rehearsal times a clean route and one route that starts on a used list, where another visitor has already approved "stop buying". The 5 minutes or less is for the clean route, and the route that starts on a used list takes 7 minutes or less. The install keeps its own target (FR-32).
- When nothing is open to try, the guide says in one line that everything has been decided and gives the time the decision list starts fresh, and it goes on to Part 2. On a local install, where no reset is ever due, that line says that the README tells how to reset (FR-34).

## 5. Cross-Cutting NFRs

- **Same answer everywhere.** Every figure computed from the dataset is the same on every machine and every day, for the same dataset, as-of date, and settings. Weather data is the one exception, and it carries its source and its time. The figures are checked three ways: against the frozen reference figures in `addendum.md`, the cubes against the rules on a live instance, and, for the second dataset, against a copy that a person has reviewed once (FR-39).
- **No model, no key.** The install, Sam's screen, the four tasks, the tests, and the canned request run with no AI model and no API key. The automated tests run with none configured.
- **Works without the weather source.** Once OcuDocket is installed, every part of Sam's screen loads with no network. Only fresh readings from the weather source are missing.
- **Tablet first.** Sam's screen is designed for a width of 1024 pixels and more: it works by touch on a tablet on its side (1024 by 768 pixels), and on a laptop. On a narrower screen the page wraps, and one line says what Sam's screen is made for. Body text, meaning sentences and figures, is at least 18 pixels, and short labels are at least 16 pixels. Touch targets are at least 44 pixels, and text contrast meets WCAG 2.1 AA. The one exception to the touch target is a link inside a sentence, which keeps the height of its line of text. Sam's screen works in current Safari, Chrome, Edge, and Firefox `[ASSUMPTION A-30]`.
- **Light and dark.** Sam's screen follows the device's light or dark setting, and has no control of its own for it. Both modes ship, and every visual target in this section holds in both.
- **Plain language.** English only. Plain words, no internal identifiers beyond the one exception in FR-3, and the vocabulary of section 3 everywhere on Sam's screen. A date on Sam's screen shows its year, and the header gives the as-of date in full (FR-1). The one exception is a decision's deadline, in its row of the decision list and in the opened decision, which has a short form of its own with no year: the as-of date reads "Today, December 11", and any other date reads as weekday, month, and day, as in "Sunday, December 13". Every clock time on Sam's screen shows its date with its time, except the time the decision list starts fresh (FR-37), which shows as a time alone.
- **Never looks frozen or broken.** Every wait longer than 1 second shows progress. Sam's screen never shows a raw error. Anything that could not be loaded or done gets the same notice, the failure notice: plain words, and "Try again". "Try again" loads again what the notice stands for. It never repeats an Approve, a Confirm, or a change to a setting (FR-10).
- **Speed.** The decision list is visible within 3 seconds of opening Sam's screen `[ASSUMPTION A-25]`. The targets for Approve, the install, and the reset are in FR-10, FR-32, and FR-34.
- **Fits the license and a small server.** The online demo stays within the Community Edition limit of 8 concurrent users and runs on a server with 4 GB of memory, measured as FR-38 says. A sign-in to Sam's screen takes none of the 8. An open IRIS BI dashboard takes one.
- **Tested against the real thing.** Each requirement has an automated test of its main consequence, against a live instance of the required image, and the tests run on every change. Four things are tested in full: the reference figures, each action with its all-or-nothing rule (FR-10), the README's install, and the guide's route, also when it starts on a used list and when a reset happens with a browser open. There is one mode of sign-in, so the install the jury runs and the online demo are tested the same way. The automated browser tests run in Chromium. Safari on a Mac and on an iPad, and Firefox, are checked by hand at the rehearsal. The other consequences are checked by rehearsal or by reading, among them a person's timing (FR-36, FR-47), the rehearsal on a clean machine (FR-32), wording in the README, and the visual targets above, in light and in dark.

## 6. Constraints and Guardrails

### 6.1 Platform

- The required image is `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`.
- The product supports one supply chain namespace. OcuDocket's classes sit beside the product's in their own packages. The product's core package is never changed.
- OcuDocket changes two shipped settings on every install: how often the production's queue is polled, and IRIS BI turned on for the product's web application. The online demo also changes two security settings and the passwords of the accounts the image ships. Public text that describes what OcuDocket leaves untouched must not say more than "the product's core package is never changed".
- The product ships most of its classes without source. Behavior that is not in the handoff's test record is confirmed on a running instance before a story relies on it.
- Decisions are taken only through the product's documented decision call and withdrawn only through its documented close call. The rules in the handoff, section 5, are binding.
- The image has no Node.js, so the MCP server runs outside the product's container. The MCP server is new code, built directly on the MCP SDK. The owner's existing MCP servers are not used and not changed, so the handoff's plan to build on them does not apply.
- Every action changes the product's data only through the product's documented data API. There is no direct write to the product's tables, and no change to the product's data is kept only in OcuDocket. If the API cannot make a change, the option is redesigned or dropped. The test of 2026-11-28 found no such case (`addendum.md`, section 8).
- Two things are not actions and do not go through the data API. A dataset is loaded at install through the product's own loader. A reset restores the copy of the instance saved at the end of the install (FR-34).
- Data the product has no field for is held in one of two places. The minimum days and a chased mark are custom data in the product's data model, created and changed through the same API. A pack list is kept with its decision log entry.
- The product's data API checks no references, so OcuDocket checks that the supplier, the part, and the purchase order exist before it writes.

### 6.2 Contest

- One entry. All code is frozen on Sunday, December 20, 2026, at 11:59 PM Eastern Time. There are no releases after it. Only articles and a video may be added during voting, December 21 to 27.
- The contest team runs the install as the README states it.
- The four tasks use the product features the contest names: an analytics cube and a business KPI for tasks 1 and 4, a dashboard for task 4, inventory data and a REST API for task 2, and data integration, a business KPI, and issue management for task 3.

### 6.3 Public text

The repository stays private until the release and becomes public then, so everything in it is public text.

- InterSystems source exported for reference is never committed, quoted, or pasted. A class or method is cited by name.
- No other contest entry or entrant is named, and OcuDocket is never said to be the only entry with a decision step.
- OcuDocket is never said to contain a model. A model appears only in a demonstration of the MCP server, and only in the video.
- The MCP server is never called the first. The wording is "we found none as of November 28, 2026".
- The accounts that the product's image ships are never called blocked.
- Two wordings are fixed. For FR-7: "the main number of every decision opens the rows behind it". For SM-8: "the KPIs of the contest's tasks". Neither is widened to all figures or to all KPIs.
- When "Human-in-the-loop decision support" is quoted, the same sentence says that OcuDocket's analysis is rule-based.
- The build method is stated as the BMAD Method, with Claude Code as the development agents.
- The other cautions are in the brief's addendum, under "Cautions for anything we publish". They apply to the README, the listing, the articles, and the video.

### 6.4 Cost

- The owner approves the price of the demo server before any money is spent.

## 7. Contest Deliverables

These are requirements on the release, not on Sam's screen. The things the owner must do are few and are batched.

**The README**

- English, with a TL;DR at the top that is identical on GitHub and on the Open Exchange listing.
- Step-by-step install instructions, tested as written (FR-32), with the account Sam signs in with.
- A section for the four tasks: one step and one expected answer for each (FR-24 to FR-29). The task checks on Sam's screen show the same expected answers (FR-48). The section names task 3 "Task 3, humidity alerts: the storm warning" (FR-26).
- What the data supports and what it does not: the four points in section 1.1.
- The bonus table below, with a link or a place in the repository for each claim.
- A short first-person "Why I built this" from the owner.
- No changelog. Release notes are the changelog.
- What FR-1, FR-12, FR-25, FR-26, FR-31, FR-32, FR-34, FR-35, FR-39, FR-40, FR-41, and FR-44 require of the README, under the rules of section 6.3.
- The vendor's wording to reuse, the comparable products, and the contest facts are in the brief's addendum.

**The bonus table.** No bonus definition is published yet, so each line is subject to its definition.

| Bonus | Points | What earns it | Where |
| --- | --- | --- | --- |
| Implement a Community Idea | 4 | The health view, idea DPI-I-772 | FR-31, build step `health-view` |
| Build Your Own Dataset | 3 | The second dataset and its generator | FR-39, build step `second-dataset` |
| Business Intelligence Visualization | 3 | IRIS BI dashboards and pivots | FR-29, build step `1` |
| Embedded Python | 3 | OcuDocket's rules, the weather fetch, and the generator | FR-26 and FR-39, build steps `1` and `second-dataset` |
| Video | 3 | A video of five minutes or less showing what Sam does on a Monday morning | The owner |
| Bugs in the product | 2 + 1 | Two reports filed on 2026-11-27, not yet confirmed | Done |
| Docker | 2 | The one-command install | FR-32, build step `0` |
| IPM package | 2 | The IPM package | FR-35, build step `0`, with publication in the release procedure |
| Online demo | 2 | The online demo | FR-36, build step `2a` |
| First article | 2 | An article on OcuDocket | The owner |
| Second article | 1 | A second article on a new topic. The MCP server is the planned topic if it ships. | The owner |
| Survey | 1 | The contest survey | The owner |

The total is 29. The brief's minimum of 16 counts Docker, the IPM package, the online demo, Embedded Python, the video, the two articles, and the survey.

## 8. Non-Goals

- **No AI model or chat inside OcuDocket,** and nothing that needs a model to work. There is no assistant on the online demo.
- **No hand-off to another role.** No purchasing approval, no second user, and no roles or permissions.
- **No substitute parts.** The bill of materials has none.
- **No Undo.** An approved decision stands until a reset (FR-12). The minimum days can still be changed in the settings (FR-33).
- **No switch of the as-of date on Sam's screen.** The as-of date is set at install (FR-1).
- **No record of packing, shipping, or receiving.** OcuDocket plans and decides. It does not run the floor `[ASSUMPTION A-32]`.
- **No forecast of its own.** OcuDocket uses the dataset's demand forecast and says how far to trust it.
- **No use of the product's inventory prediction,** which does not work for this data.
- **No costing of storm options.** The storm warning sizes the exposure and stops there.
- **No messages outside Sam's screen.** No email, text message, or push notification `[ASSUMPTION A-32]`.
- **No dependence on the Workbench tool** at run time.
- **No live connection to a business system.** The data is the dataset that was loaded.
- **No second warehouse** and no language other than English.

## 9. Scope and the Cut Line

The public release goes on the owner's word: on a weekday if everything is complete and green, otherwise on Saturday, December 19, with Sunday, December 20, in reserve. The feature freeze is Thursday, December 17, at 8 PM Pacific, and the code freeze is Sunday, December 20, at 11:59 PM Eastern (8:59 PM Pacific) [AMENDED 2026-12-10, owner decision relayed by the Contest Planner: the feature freeze moves from Wednesday, December 16, to Thursday, December 17, 8 PM Pacific; the release goes on the owner's word]. Each build step is complete on its own, with its tests, and leaves OcuDocket releasable. What is not complete with its tests at the feature freeze is cut. The order in section 9.2 decides which work goes first when lanes compete for runners. A later build step adds to Sam's screen and never changes the wording, the content, or the layout of a part that has already shipped. With only build steps 0 and 1, OcuDocket is already a complete entry. Build step 2a starts with expiring stock because it is the dominant problem in the data.

The first column gives each build step its name. The MCP server has no such name, because it runs outside the product's instance.

| Build step | Contents | Requirements | Opens when |
| --- | --- | --- | --- |
| `0` | The skeleton: the repository with tests that run on every change, the one-command install with its sign-in, the saved copy and the reset, the as-of date, the shell of Sam's screen, and the IPM package with its install test | FR-1, FR-3, FR-32, FR-34, FR-35, and FR-41 for the sign-in | First |
| `1` | The four tasks, each with its task check, with IRIS BI dashboards, and with Embedded Python in the rules and in the weather fetch. The storm warning from the recorded sample. Part 2 of the guide. | FR-24 to FR-30, FR-48, FR-22 without the soft goods figure, FR-47 for Part 2, and FR-41 for the calls of this step | Build step `0` is complete |
| `2a` | Deciding (section 4.3), end to end through the product's issue flow, and the decision log, on expiring stock: the shipping rule, stop buying, removing expired stock, and the pack-first list. The settings, the online demo, and Part 1 of the guide. | FR-4 to FR-14, FR-18 to FR-20, FR-23, FR-33, FR-36 to FR-38, FR-41, FR-47 | The first story of build step `1` is complete |
| `health-view` | The health view | FR-31 | Task 3 (FR-26) is complete. The target is to complete it with build step `2a` |
| `second-dataset` | The second dataset and its generator | FR-39 | Build step `2a` is complete and the bonus is defined |
| `3` | The other supply decisions: short today, order short parts, move suppliers, and chasing overdue shipments | FR-15 to FR-17, FR-21 | Build step `2a` is complete |
| `soft-goods` | The storm warning's soft goods figure | FR-22 for that figure | Build step `2a` is complete |
| `back-test` | The published back-test | FR-40 | Build step `2a` is complete |
| The MCP server | The MCP server with its canned request | FR-42 to FR-44 | Build step `2a` is complete |
| 7 | Only if time allows: one what-if on the product's scenario analysis, a printable Monday briefing, and a phone layout | Not specified here | Not planned |

**Dates**

| Date | What |
| --- | --- |
| About December 6 | Build steps `0` and `1` complete |
| About December 9 | The first kind of decision works, and the online demo is up behind its password |
| December 10 | Build step `2a` complete. Target for build step `health-view`: complete with it |
| December 11 | Last day to start build step `3` |
| December 11 to 12 | Build step `3` complete |
| December 12 | Last day to start build step `soft-goods` |
| December 13 | Build step `soft-goods` complete. Go or no-go on the MCP server. |
| December 14 | Last day to start build steps `second-dataset` and `back-test` |
| December 15 | Build steps `second-dataset` and `back-test` complete. The MCP server complete, or cut. |
| December 16 | Internal target for the README, the rehearsals and the newcomer timing (Stories 30.1 to 30.4) [AMENDED 2026-12-10, owner decision relayed by the Contest Planner: the feature freeze moves from Wednesday, December 16, to Thursday, December 17, 8 PM Pacific; the release goes on the owner's word] |
| December 17, 8 PM Pacific | Feature freeze. A build step that is not complete with its tests is cut. The day after the internal target is margin for build step `3` and for one fully green release run, not new scope. |
| On the owner's word | The public release, the listing, and the contest application: on a weekday if everything is complete and green, otherwise Saturday, December 19 |
| December 20 | In reserve; the code freeze is 11:59 PM Eastern (8:59 PM Pacific) |

The dates from December 10 to December 15 are the Contest Planner's, and the owner approved them on 2026-11-28. The Contest Planner notes that building may start before December 7, so the real limit is how soon the UX work, the architecture, and the epics are done. The dates are cut again when the epics are sized, and the Contest Planner reviews them then, because their order does not match the order in which planned work survives a cut (section 9.2).

### 9.1 Must ship

- Build steps 0, 1, and 2a.
- The Docker install, the IPM package with its install test, and the README with its TL;DR and its bonus table.
- The guide, and the online demo, which resets by itself (FR-37).
- Automated tests against a live instance of the required image, and a release rehearsal on a clean machine.

### 9.2 Planned, and cut from the end if time runs out

- When lanes compete for runners, planned work goes first in this order: the health view (`health-view`), the second dataset (`second-dataset`), build step `3`, the storm warning's soft goods figure (`soft-goods`), the back-test (`back-test`), and the MCP server.
- The health view opens when task 3 (FR-26) is complete, ahead of the other planned work. Its target is to complete with build step 2a. It is not in the must-ship set (SM-C3). The status of idea DPI-I-772 is checked again before work on it starts.
- The second dataset opens when build step 2a is complete and its bonus is defined (FR-39).
- The MCP server depends on OcuDocket's REST API from build steps 0, 1, and 2a, and on nothing later. It can be built beside the other planned work as long as it takes nothing from it. If it is complete by December 15, it ships even if an earlier step was cut.
- What is not complete with its tests at the feature freeze is cut, wherever it stands in that order.

### 9.3 Not specified here

- The three items of build step 7. Each needs its own short specification before work on it starts.
- The what-if worked in testing, but it needs five kinds of artifact for each template and reaches the issue in a thin form (handoff, section 8).

## 10. Success Metrics

**Primary**

- **SM-1: A place in the top three of the Experts nomination.** The jury scores five criteria. The table below shows what serves each.
- **SM-2: The install works as written.** On a clean machine, the README's one command reaches a working Sam's screen within 5 minutes with the image present, at the release rehearsal and in the automated test. Validates FR-32.
- **SM-3: A stranger completes one decision and understands it, and finishes the guide in time.** At the release rehearsal, a person who has not seen OcuDocket follows the demo script on the online demo, completes one decision in 3 minutes or less, and can say what was recommended, why, and one thing the data could not show. The same person follows the whole guide, the demo script and then the four tasks, in 5 minutes or less, counted from the first view of Sam's screen. The rehearsal times a clean route and one route that starts on a used list, which takes 7 minutes or less. Validates FR-3 to FR-10, FR-23, FR-36, FR-47, FR-48.
- **SM-4: The four tasks are right.** Every reference figure for the four tasks is reproduced by an automated test on the default as-of date, and each KPI shows its definition. Validates FR-24 to FR-29 and FR-48.
- **SM-5: The must-ship set is released on time.** Build steps 0, 1, and 2a, the README, and the online demo are public by December 18, 2026. Validates section 9.1.

| The jury's criterion | What serves it |
| --- | --- |
| Complexity | The product's issue flow end to end, cubes, KPIs, a custom data object, IRIS BI, Embedded Python, and the MCP server |
| Clarity of Instructions | The README: the TL;DR, install steps tested as written, a step for each of the four tasks with its expected answer, and the bonus table |
| Developer Experience | The one-command install, the reset, the documented contract of OcuDocket's REST API, the generator, the canned request, and tests against a live instance |
| Applicability | Decisions with real numbers that change the data, the decision log, and plain statements of what the data cannot show |
| Usability | Sam's screen: plain words, a tablet, nothing to configure, and a guide that takes a juror through one decision and the four tasks in 5 minutes or less, with a one-button sign-in on the online demo |

**Secondary**

- **SM-6: Bonus points.** The target is all 29 and the minimum is 16 (section 7), subject to definitions not yet published.
- **SM-7: No model, no key.** The automated tests pass with no model and no key configured (section 5). If the MCP server ships, the canned request returns the same decisions Sam's screen shows (FR-44).
- **SM-8: Built on the product.** Every decision, job, and warning on Sam's screen is backed by one of the product's issues, every decision goes through the product's issue flow, every action changes the product's data only through the product's data API, and the KPIs of the contest's tasks are defined in the product's KPI framework over a cube. This is how the owner's working experience with the product is measured. Validates FR-8, FR-18, FR-24, FR-27.

**Counter-metrics (do not optimize)**

- **SM-C1: The number of decisions on the decision list.** More is not better. Only real choices belong there. Counterbalances SM-3.
- **SM-C2: Time to complete a decision.** It must not be shortened by hiding the reason, the numbers, or an assumption note. Counterbalances SM-3.
- **SM-C3: Bonus points at the cost of the must-ship set.** No bonus work delays build steps 0, 1, and 2a. A requirement that serves only a bonus (FR-39) is re-read against the published definition before work on it starts. Counterbalances SM-6. [AMENDED 2026-12-13, U-238: FR-39 was re-read against "Create your own dataset and use it as input to your application" and trimmed to what that asks plus an automated decision check; no reviewed expected answers] [AMENDED 2026-12-13, owner (via the Contest Planner), reversing U-238: the full FR-39 scope is restored; the reviewed expected answers and the figure comparison for the second dataset are delivered fix-forward by Story 21.5; U-242, U-243 and DW-705 stand]
- **SM-C4: Build steps completed.** A later step is never started at the cost of the install working as written. Counterbalances SM-5.

## 11. Open Questions

1. **How fast do the product's cubes and KPIs show a change made through its data API?** Answered by the architecture (AD-5): OcuDocket's KPIs sit on cubes of its own, and OcuDocket builds those cubes again as part of every action. So a KPI shows a change within the time FR-10 allows, and does not wait for the product's scheduled task.
2. **Is a public demo allowed under the Community Edition license?** Answered on 2026-11-29: yes. Contest staff wrote in the comments on the contest announcement that hosting an online demo of a contest entry is fine. The limit of 8 concurrent users still applies (section 5).
3. **Which date is "today"?** Another entrant asked the organizers on November 27, 2026, and they have not answered. If they name a date, the default as-of date changes to it (FR-1). Until then the snapshot date stands.
4. **How are the bonuses defined?** In particular "Build Your Own Dataset" and "Business Intelligence Visualization". FR-29 and FR-39 are re-read when the definitions are published.
5. **Is a recorded feed acceptable for task 3?** The organizers have not said. OcuDocket takes in data from the weather source and also loads the recorded sample, labeled (FR-30). If a recorded feed is not acceptable, the recorded sample stays for the tests only.
6. **May a model be used in a demonstration?** The organizers have been asked in public and have not answered. A model appears in the video only (section 6.3), and the video is planned against their answer if one comes. OcuDocket itself holds no model either way.
7. **How does the product raise one issue per decision, not one per data row?** Answered by the architecture (AD-6, AD-27): OcuDocket keeps one record for each decision, job, and warning, and the product's KPI raises one issue for each record. Each is raised once between resets, so no decision has to come back as an issue (FR-11, FR-12).
8. **How is Sam's screen served?** Answered by the architecture (AD-17, AD-18): as files that the instance serves, with no extra container. One package holds them, so the IPM package installs Sam's screen (FR-35), and the install loads OcuDocket through the package manager from build step 0.
9. **How do the IRIS BI dashboards open, and what happens when they use up the license?** Answered by the architecture (AD-16, AD-24): a dashboard opens under the product's own application with the same account as Sam's screen. An open dashboard takes a license unit, and the sign-in to Sam's screen takes none (section 5). On the online demo a visitor reaches the dashboard viewer and nothing else of the product (FR-38). When no unit is free, the visitor sees a page that says to try again in a minute, and Sam's screen still opens.
10. **Which roles does the account for a local install need?** Answered by the architecture (AD-16): one role of OcuDocket's own. OcuDocket itself calls the product through a separate account that is not the superuser.
11. **Can the online demo also show the canned request's output?** Answered on 2026-11-30: no. The MCP server is not on the online demo (section 4.13).
12. **How does the online demo tell one visitor from another?** No longer needed. No rule of FR-37 depends on which visitor acted, and every visitor signs in with the same shared account (FR-36).
13. **How is a humid period raised as one issue?** Answered by the architecture (AD-6, AD-20): OcuDocket works out each humid period of at least 12 hours from the stored readings and keeps one record for it, and the product's KPI raises one issue for that record (FR-22, FR-26). One point is still open: whether humid hours already past count toward the 12. The work on task 3 proposes the rule, and this document then records it.
14. **Where do the README and the task checks get their expected answers?** Answered by the architecture (AD-21): from one set of files in the repository, which the tests read too. No figure is recorded at an install or a reset (FR-48).
15. **How does a sign-in on a local install end, and does it hold a license unit?** Answered by the architecture (AD-16): a sign-in to Sam's screen takes no license unit, so there is none to free (section 5). Sam can sign out, and a sign-in that ends by itself returns to the sign-in (FR-3).
16. **What are the recorded sample's values?** They are the start, the length, and the highest humidity of its humid period, and the time it was recorded. FR-30 fixes only one humid period of at least 12 hours at 90% relative humidity or more. The values are set when the recorded sample is recorded, in build step 1. Until then the UX documents state none. Task check 3's expected answer, the README's answer for task 3, and the wording of the recorded storm warning wait for them, and all three take them from the recorded sample itself. For the owner, with the architecture.
17. **What does a visitor see when the online demo is stopped, full, or not yet released?** Answered by the architecture (AD-24): a page that the demo server serves by itself. While the instance restarts, it is the "starting fresh" page, which retries by itself and returns the visitor to the view they were on. When no license unit is free for a dashboard, a page says to try again in a minute. Until the release, a page asks for the password (FR-36).
18. **What happens to an action that is in flight when a reset arrives?** Answered by the architecture (AD-10, AD-12): the reset replaces everything since the saved copy, an action in flight included. The visitor then sees the message that the decision list has started fresh (FR-37).

## 12. Decisions and Assumptions Index

**Decided by the owner on 2026-11-28.** The owner was walked through the first six rows of the table below one at a time, and "changed" marks where the owner overruled the draft. The owner accepted the other eight as written. Each was an assumption in the draft, and its tag is retired. A-24 was dropped with the shipping rule's earlier recommendation. The rows of that day that a decision of 2026-11-30 replaced are in the last table of decisions below, in its "Was" column. What was turned down, and why, is in `addendum.md`, section 5.

| Topic | Decision | Where | Was |
| --- | --- | --- | --- |
| The shipping rule's recommended option | Keep 21 days, and offer the lower values with their savings. | §4.4, FR-13 | A-9, changed |
| A relaxed shipping rule | It stays until Sam changes it. | FR-13 | A-12 |
| The strip | Jobs and warnings are backed by the product's issues. | FR-18 | A-4 |
| Weather | The recorded sample is loaded at install, beside live readings, and is there again after a reset. | FR-30 | A-15 |
| The MCP server's shape | Six tools, including Approve. | FR-42 to FR-44 | A-16 |
| When the product's data API cannot make a change | The option is redesigned or dropped. | §6.1 | A-7, changed |
| What "as of" a date means | Today, from the start of the day. | §3 | A-1 |
| The leave-as-is option | Every decision has one. | FR-5 | A-6 |
| The order of the decision list | The deadline and money at risk rules. | FR-4, §4.4 | A-8 |
| The other recommended options | The rules in section 4.4, and the supplier with the highest on-time share. | §4.4, FR-16 | A-9 |
| Short parts | One decision covers them all. | FR-16 | A-10 |
| Short today | Two packing orders, a pack list, and chased marks. | FR-15 | A-11 |
| The default of the next-expiring-lot API | 21 days, whatever the setting. | FR-25 | A-13 |
| Arrivals | Planning uses the requested delivery date. The estimate shown is the ship date plus 3 days. | §4.4, §3 | A-14 |

**Approved by the owner on 2026-11-28, from the Contest Planner's review.** The Contest Planner reviewed the committed PRD and the owner approved its recommendations as a whole. The Contest Planner's dates for the build steps are in section 9. What was turned down, and the evidence, is in `addendum.md`, section 5.4.

| Topic | Decision | Where | Was |
| --- | --- | --- | --- |
| The order-by date | It is worked from the first short day that an order placed on the as-of date can still prevent. An earlier short day is shown as a fact. | §3, FR-16 | The first short day less 8 days |
| The December 11 figures | The forward-looking figures were re-run from December 11 with the data study's scripts, and adopted. | `addendum.md`, sections 1 to 4 | Worked a day late, and left to build step 2 |
| The day-by-day rules | The rules of the data study's simulation are stated as OcuDocket's rules. | §4.4 | Not stated |
| The storm warning's default | 90% relative humidity or more for at least 12 hours in a row. Both numbers are visible settings. | §3, FR-22, FR-30, FR-33 | A-23: 80%, with any run of hours |
| Five smaller points | Dashboards in the 10-visitor measurement, the live reading shown for task 3, and the inventory row's identifier. Two more are notes for the architecture. | FR-25, FR-26, FR-38, `addendum.md` section 6 | Not stated |

**Decided by the owner on 2026-11-28 and 2026-11-29, in the UX work.** The owner made these rulings while the UX documents were written, after this document was finished. The record is the UX folder's `.memlog.md`. What was turned down is in `addendum.md`, section 5.5.

| Topic | Decision | Where | Was |
| --- | --- | --- | --- |
| The guide | A guide on Sam's screen carries the demo script and then the four tasks. It is on by default on every install and can be hidden. | FR-47, FR-36 | A demo script on the online demo only, and the steps for the four tasks in the README |
| The decision the demo script opens | The decision the guide names: "stop buying" while it is open, whichever build steps are complete. | FR-47, FR-36 | The first decision |
| What the guide may do | Its button opens a part of Sam's screen. It never approves, confirms, or agrees. | FR-47 | Not stated |
| The juror's time | The whole guide in 5 minutes or less, from the first view of Sam's screen. The rehearsal times two routes. | FR-47, SM-3 | 3 minutes or less for the demo script only |
| The guide's first and last words | One sentence says whose place the person is in. The finish says that recommendations come from stated rules, with no AI model. | FR-47 | Not stated |
| Task checks | Each of the four tasks has one. It compares the figure on Sam's screen with the README's expected answer. | FR-48 | Not stated |
| Internal identifiers | One exception: the full response in task check 2. | FR-3, FR-48, §5 | No exception |
| A decision on the decision list | One row, which may hold two lines of text. | FR-3 | "In one line" |
| Text sizes | Sentences and figures at least 18 pixels. Short labels at least 16 pixels. | §5 | Part of A-30: "Body text is at least 18 pixels" |
| Touch targets | At least 44 pixels. The one exception is a link inside a sentence, which keeps the height of its line of text. Ruled on 2026-11-29. | §5 | Part of A-30: "touch targets are at least 44 pixels" |
| The shared online demo | It stays one instance, and a settled decision can be read from the decision log. | FR-37, FR-23 | The time of the next timed reset only |
| A changed figure | It is marked for a short time, in color and in words. | FR-11 | Not stated |
| The form factor | Tablet first, as written. | §5 | Unchanged |

**Decided by the owner on 2026-11-29, from the open questions of the UX work.** The UX work left questions the owner had not ruled on. The owner answered these one at a time. Those deferred then are questions 16 to 18 of section 11. The architecture has since answered 17 and 18. What was turned down is in `addendum.md`, section 5.6.

| Topic | Decision | Where | Was |
| --- | --- | --- | --- |
| "Short today" | Its options have no amount, so the decision never asks. | FR-15 | Not stated |
| The job that changes no stock | Chasing overdue shipments has no amount, so it never asks. | FR-21 | Not stated |
| Signing out | Sam can sign out. A sign-in that ends by itself gets a plain message. | FR-3, §11 | A sign-in and no sign-out |
| What counts as a change on the online demo | A change to the minimum days in the settings counts, with Approve and Confirm. | FR-37 | Approve and Confirm only |
| Task checks on other data | They show their figures, say what the README's answers are for, and compare nothing. | FR-48 | Not stated |
| The API contract's list | It names the other calls Sam's screen needs. | FR-41 | Calls implied by other requirements were left out |
| "One step" | One tap or one press, with scrolling not counted. | §3 | Not defined |
| The pack list's fields | Eight fields for each sales order line: all that the packing rule uses. | FR-15 | Not stated |

**Approved by the owner on 2026-11-29, from the Contest Planner's review of the UX documents.** The Contest Planner reviewed the UX documents and this document's update, and the owner approved two of its recommendations. The third row is a fact the review reported. What was turned down is in `addendum.md`, section 5.7.

| Topic | Decision | Where | Was |
| --- | --- | --- | --- |
| Sam's screen with the guide hidden | No contest wording shows. | FR-48, FR-47 | The task checks were the same with the guide on or hidden |
| The timed reset | While nothing has changed since the install or the last reset, no reset is due. | FR-37, FR-41 | A-18: every 30 minutes, on the clock |
| A public demo | The organizers said on 2026-11-29 that an online demo is fine. | §11, question 2 | A-18: public unless the organizers say no |

**Decided on 2026-11-30, in the architecture work.** The architecture work listed the requirements whose cost to build and test was out of proportion to what they bought, each with a simpler form. The owner decided the first four rows and the last. The Contest Planner ruled on the others under the owner's delegation, and the owner can overrule any of them. Each row replaces what its last column says, including the rows that are no longer in the tables above. What each row gives up is in `simplifications.md`, in the architecture folder.

| Topic | Decision | Where | Was |
| --- | --- | --- | --- |
| The reset | It restores a copy of the instance saved at the end of the install, so it needs the Docker install. On the online demo it comes 10 minutes after the last change and no later than 30 minutes after the first. A visitor cannot start one, and nothing warns before one. | §3, FR-34, FR-35, FR-37 | A rebuild in place, which also worked after an IPM install. On the online demo: 30 minutes after the first action, a reset a visitor could ask for, and a message 2 minutes before [AMENDED 2026-12-16, owner decision epic-30-demo-reset: 5 -> 10 minutes; Story 30.2] |
| Sign-in | Every install has one. The online demo signs in with one button and a shared account. | FR-3, FR-36, FR-41 | A-3: on a local install only |
| The as-of date | It is set at install, and nothing on Sam's screen changes it. The Monday date's figures are reproduced on an install set to that date. | §3, FR-1 | A-2 and A-40: Sam could switch between the snapshot date and the Monday date |
| How often a decision is raised | Once between resets. A decision whose action failed stays on the decision list, marked as failed. | FR-10 to FR-12 | A failed decision could be approved again, and the cautious order's remainder came back as a new decision |
| After Approve | A decision stands until a reset. There is no Undo. After the cautious order, the result states the shortfall that remains. | FR-12, §4.4, §8 | A-5 and A-37: Sam could undo the most recent action |
| A change to the minimum days in the settings | It asks nothing and is logged. | FR-9, FR-33 | It asked first at a large amount, by an amount of its own |
| Where a model appears | In the video only. The online demo has no assistant. | §6.3, §8 | A-17 and A-39: also on the online demo |
| The sign-in and browser tabs | A sign-in holds for one browser tab. Reloading the tab keeps it, and a new tab asks again. | FR-3 | Not stated |
| The first view with a notice | The first-view rule is measured on a fresh decision list, with a one-line notice showing. The notice for a failure and a row marked as failed are not counted. | FR-3 | Not stated |
| The channels | A third channel, the API, for a call to OcuDocket's REST API from any other client. | §3 | Sam's screen and the MCP server |
| The online demo's daily install | Once a day, at a quiet hour, the online demo is installed again from scratch. | FR-37 | Not stated |
| An action that could not be put back | Sam's screen says that changes are stopped until a reset. | FR-10 | Not stated |
| Clock times | Every clock time shows its date with its time, apart from the time the decision list starts fresh. | §5 | Not stated |
| The note for a date after the snapshot date | The README carries it, where it describes an install on a later date. Sam's screen does not. | FR-1 | An assumption note on Sam's screen on the Monday date |
| The designed width | 1024 pixels and wider: a tablet on its side and a laptop. | FR-3, §5 | Also a tablet held upright |
| Light and dark | Sam's screen follows the device and has no control for it. | §5 | A control on Sam's screen |
| Task checks and the guide | The task checks belong to the guide and are hidden with it. Where an action has changed a figure, one sentence says so. | §3, FR-3, FR-48 | A plain view for Sam with the guide hidden, and a comparison with the figure recorded at the last install or reset |
| The item the guide names | The first open one in a fixed order. | FR-47 | A rule with cases |
| The second timed route | A route that starts on a used list, in 7 minutes or less. | FR-47, SM-3 | A route with a reset |
| What opens behind a number | The rows behind the main number of each decision and job. | FR-7 | The rows behind every count and sum |
| Jobs | Confirm applies to a job's whole list. The pack-first list is a list, with no Confirm. | FR-18 to FR-21 | Sam selected lots and shipments, and confirmed the pack-first list |
| The storm warning | The humid period's issue is the storm warning from build step 1. A later build step adds to Sam's screen and never changes a part that has shipped. | FR-22, FR-26, §9 | A humidity issue that became the storm warning with a later build step |
| A settled decision in the decision log | It opens from one copy kept with its entry, without its rows. | FR-23 | As it stood, with its rows |
| The warehouse KPIs | Eight. The value on order for covered parts is a figure of the "stop buying" decision. | FR-14, FR-27, SM-8 | Nine, with that value among them |
| A pack list | It is kept with its decision log entry. | §6.1 | Custom data in the product's data model |
| The second dataset | A whole dataset from a seed and a snapshot date. Its figures are compared with a copy that a person has reviewed once. [AMENDED 2026-12-13, owner (via the Contest Planner), reversing U-238: the full FR-39 scope is restored; the reviewed expected answers and the figure comparison for the second dataset are delivered fix-forward by Story 21.5; U-242, U-243 and DW-705 stand] | FR-39 | At least one decision of each kind, with expected values worked outside OcuDocket's rules |
| The health view | It covers the weather service and counts from the latest reset. | §3, FR-31 | The weather feed and each data load, over 24 hours |
| Smaller points | A time shows as a time. A failure gets one notice with "Try again". The figures marked are those the person's own action moved. The main calls of OcuDocket's REST API have a working example. The MCP server has no container. | FR-30, §5, FR-11, FR-41, FR-44 | An age beside a time, a statement for each failure, a mark on every changed figure, an example for every call, and an optional container |
| The tests | The main consequence of each requirement, with a named set tested in full. Chromium by program, and the other browsers by hand. | §5 | Every consequence a program can check, in both modes of sign-in |
| Where the install runs | macOS and Linux, in 5 minutes with the image present. Windows through WSL 2 is not tested, and the README says so. | FR-32 | A-19: also Windows through WSL 2 |
| The build steps | No build step 2b. The reset and the IPM package with its install test are in build step 0. The health view and the second dataset come first among the planned work. | §7, §9 | Build step 2b, and build steps 3 to 6 cut from the end |
| A decision's deadline, in its row and in the opened decision | A short date form of its own, with no year: "Today, December 11" for the as-of date, and weekday, month, and day for any other date. Everywhere else a date shows its year. | §5 | Not stated |
| Task check 2 and the task 2 call | The call's address is text to copy, never a link. The line beside it says that the address alone is refused, with status 401. On the online demo, task check 2 shows the full command with the shared account, if such a call holds a license unit for no more than a moment. | FR-25, FR-48 | An address to copy |
| The four tasks' names on Sam's screen | The contest's own names, for the guide's four task steps, the four ways into the tasks, and the titles of the task checks. Task check 3 keeps its title. They show only with the guide on. | FR-47, FR-48 | Not stated |
| The IPM package and the data in the instance | The install loads what is missing, and replaces and deletes nothing. It then compares the reference figures. In any state it cannot complete, or if a figure differs, it stops with a plain message and installs nothing. The Docker install makes the same comparison. | FR-35, FR-32 | An instance with no data loaded |
| The MCP server's code | New code, built directly on the MCP SDK. The owner's existing MCP servers are not used and not changed. | §6.1 | The handoff planned it on the owner's own framework |

**Defaults that can change later.** These are the assumptions that remain, each tagged in the text. The owner has not reviewed them one by one. Any of them can change without changing the design.

| Tag | Where | Assumption |
| --- | --- | --- |
| A-18 | FR-37 | The online demo resets 10 minutes after the last change, and no later than 30 minutes after the first. [AMENDED 2026-12-16, owner decision epic-30-demo-reset: 5 -> 10 minutes; Story 30.2] |
| A-20 | FR-33 | A large amount is $10,000 or more, for decisions and jobs alike. |
| A-21 | FR-33 | An unreliable supplier has an on-time share below 75%. |
| A-22 | FR-33 | Soft goods default to the Cookies and Candy categories. |
| A-23 | FR-33 | A storm warning looks 48 hours ahead. |
| A-25 | FR-10, FR-26, FR-34, §5 | The speed targets: progress within 1 second and the result within 10 seconds of an Approve, the decision list within 3 seconds, a reset within 60 seconds, and task 3's issue within 2 minutes. [AMENDED 2026-12-13, owner decision U-245: the largest Approve, stop buying all lines (`stop-buying__all`, 172 lines), has its own bound: its result within 20 seconds, timed from agree to the result notice; basis (Story 3.5's rule): 0.33 CPU, 10 runs on c9b14232, max 15.436 s, median 13.70 s, x 1.25 rounded up to the next 5 s = 20 s (29.6% headroom); every other decision keeps 10 seconds in 9 cases out of 10] |
| A-26 | FR-33 | Only the minimum days can be changed on Sam's screen. The other settings are set at install. |
| A-27 | FR-27 | The set of warehouse KPIs, late sales orders counted by the requested ship date, and revenue by basket as ordered revenue. |
| A-28 | FR-19 | An expired lot of packaging is listed with its note, and Confirm does not remove it. |
| A-29 | FR-39 | The second dataset is a whole dataset from a generator, made from a seed and a snapshot date. |
| A-30 | §5 | The tablet, browser, and accessibility targets. |
| A-31 | FR-41 | The contract of OcuDocket's REST API is published in a machine-readable form. |
| A-32 | §8 | Two non-goals this document added: no messages outside Sam's screen, and no record of packing, shipping, or receiving. |
| A-33 | §2.3 | The names Jordan, Alex, and Riley, and the details of Sam's morning, are illustration. |
| A-34 | FR-36, FR-38 | The online demo's checks: the demo script passes at 3 minutes or less with one person, the online demo is measured with 10 visitors at once, and a check outside the server tells the owner when it is down. |
| A-35 | FR-7 | What opens behind a number: the rows behind the main number of a decision or a job, the two counts beside a share, and the weekly supply against need for "order short parts". |
| A-36 | FR-30, FR-31 | A weather reading is stale after 3 hours, and the health view counts errors in three types. |
| A-38 | FR-3, FR-23 | The account's name and password are stated in the README and can be changed at install. The online demo logs "Demo visitor". |
