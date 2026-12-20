---
status: final
stepsCompleted: [1, 2, 3, 4]
inputDocuments:
  - _bmad-output/planning-artifacts/prds/prd-OcuDocket-2026-11-28/prd.md
  - _bmad-output/planning-artifacts/prds/prd-OcuDocket-2026-11-28/addendum.md
  - _bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md
  - _bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md
  - _bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/simplifications.md
  - _bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/upstream-changes.md
  - _bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md
  - _bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/EXPERIENCE.md
  - docs/handoff/ocudocket-bmad-handoff.md
  - docs/architecture.md
---

# OcuDocket - Epic Breakdown

## Overview

This document provides the complete epic and story breakdown for OcuDocket, decomposing the requirements from the PRD, UX Design if it exists, and Architecture requirements into implementable stories.

The breakdown is organized for parallel development: wherever the architecture allows two lanes to run side by side (ARCHITECTURE-SPINE AD-23, "What can run side by side"), the work sits in separate epics, even where that makes more epics.

Requirement numbers are the PRD's own (FR-1 to FR-48). FR-2, FR-45 and FR-46 were removed from the PRD on 2026-11-30 and are not used. Each requirement names its PRD build step in brackets.

## Requirements Inventory

### Functional Requirements

**4.1 The as-of date**

FR-1: Every figure computed from the dataset states the as-of date behind it: the screen shows "Data as of Friday, December 11, 2026" on a fresh install of the supplied dataset; every REST response states its as-of date; the same install gives identical figures on two calendar days; the as-of date is one install configuration value and nothing on the screen changes it; an install set to the Monday date reproduces the December 14 figures of the PRD addendum sections 1 to 3; the README carries the note about installs on a date after the snapshot date. [Step 0]

**4.2 Sam's screen and the decision list**

FR-3: One screen for Sam, nothing to configure: at 1024x768 the as-of date and the number of open decisions are visible without scrolling (and, with step 2a, the first decision row with deadline, money at risk and recommended option), with the guide on or hidden and a one-line notice showing; every install has a sign-in (local: account created by the install and stated in the README; demo: one button); a sign-in holds for one browser tab, a reload keeps it and the view, a new tab asks again and then opens the requested address; account name and password are install configuration values; sign-out returns to the sign-in; a sign-in that ends by itself returns to the sign-in with a plain message; no internal identifiers on screen except the full task 2 response; one line states that Sam decides everything; with the guide on, each of the four tasks is one step away. [Step 0 shell; 2a decision row; 1 task access]

FR-4: The decision list holds only decisions, grouped by deadline group (today: deadline on or before the as-of date; this week: 1 to 7 days after; later), ordered by money at risk then earlier deadline; jobs and warnings never appear; empty groups are hidden except "today", which says nothing is due; with steps 0 to 2a the list holds two decisions under "this week" (stop buying, shipping rule); with steps 0, 1, 2a and 3 it holds exactly five in the PRD's stated order. [Step 2a]

FR-5: Each decision shows what is at risk, the deadline, every option with its effect in dollars and units or lines (and a date where one applies), at least two options including a leave-as-is option, and exactly one recommended option selected by the kind's rule (never stored with the dataset), with a one-or-two-sentence reason that includes its numbers. [Step 2a]

FR-6: Assumption notes in plain words sit beside the numbers they affect (not in a footnote); every forecast-based decision says so and offers a cautious option (in order short parts, order nothing when the cautious order is left out) [AMENDED 2026-12-12, Story 32.2, U-208]; no option suggests a substitute part. [Step 2a]

FR-7: The main number of each decision and job opens the rows behind it: total first, rows add up to it, excluded rows marked and outside the total; all rows shown; a share shows its two counts; "order short parts" also shows each short part's supply against need week by week through the horizon; rows use plain names and carry the as-of date. [Step 2a]

**4.3 Deciding**

FR-8: Approve applies the option's action: the decision leaves the list and every affected figure shows its new value without a reload; the screen shows the result (option chosen, stated effect with each figure before and after), kept in the decision log entry; the product's issue is closed as decided through the documented decision call only; every data change goes through the product's data API and can be read back. [Step 2a]

FR-9: A large amount asks first: Approve or Confirm with a large amount shows the name and amount and waits for agreement; declining changes and logs nothing; no second step without a large amount; a leave-as-is option never asks; a change to the minimum days never asks. [Step 2a]

FR-10: Progress and a plain failure: progress within 1 second of Approve; within 10 seconds in 9 of 10 cases the decision has left and figures are updated [AMENDED 2026-12-13, owner decision U-245: the largest Approve, stop buying all lines (`stop-buying__all`, 172 lines), has its own bound: its result within 20 seconds, timed from agree to the result notice; basis (Story 3.5's rule): 0.33 CPU, 10 runs on c9b14232, max 15.436 s, median 13.70 s, x 1.25 rounded up to the next 5 s = 20 s (29.6% headroom); every other decision keeps 10 seconds in 9 cases out of 10]; an action completes in full or leaves the data as it was (tested by forcing a failure partway); a failed action is stated in plain words and logged, the decision stays on the list marked failed until a reset, cannot be approved again and is not counted as open (same for a failed job in the strip); if a failed action cannot be put back, the screen says changes are stopped until a reset, offers no Approve or Confirm, and no channel accepts a change. [Step 2a]

FR-11: The decision list follows every action: all open decisions, jobs and screen KPIs are recomputed within FR-10's time (e.g. minimum days to 14 updates the pack-first list and shippable stock); figures moved by the person's own action are marked briefly (soft background fading over about 2 s plus a word label; label only under reduced motion), others' changes unmarked; a second Approve of an already-approved decision is refused with a plain message and the list refreshes; an item whose condition no longer holds leaves the screen with nothing left waiting in the product; an item that left does not come back before a reset (raised once between resets). [Step 2a]

FR-12: A settled decision stays settled until a reset, whichever option was approved (leave-as-is included); after the cautious "order short parts" option, the result states the remaining shortfall and no new decision is raised (step 3); a second humid period raises its own storm warning; the README says there is no Undo. [Step 2a; 3 for the cautious-order clause]

**4.4 The five decisions**

FR-13: Shipping rule decision (keep or relax the minimum days: keep, 14, 7 or 0): shows 54 lots, 64,569 units, 52.6% of stock on hand not expired but expiring within the current minimum days; each option shows units and dollars saved by the horizon (14 days saves 5,906 units worth $31,661 [AMENDED 2026-12-08, owner answer U-134: the engine's figure, as the screen shows it]) and the shelf life left for stores (minimum days less the longest delivery to a store, 4 days); recommended and cautious option is keep (21 on a fresh install); assumption notes on the forecast, the contest's 3-week rule and the unsaved remainder; the action changes the minimum days, which stays until changed; afterward shippable stock, the pack-first list and dependent decisions update (14 days: shippable stock 53,123 to 70,248); a decision that left does not come back. Deadline: first day after the as-of date on which a lot leaves shippable stock; money at risk: value a minimum days of 0 would save. [Step 2a]

FR-14: Stop buying decision: a line can still be stopped when nothing on its purchase order has shipped and its requested ship date is after the as-of date; names the covered parts, total on order and stoppable amount (10 parts, 212 lines, $415,894.50 on order; 172 lines, 48,640 units, $343,457.50 stoppable); options cancel (recommended), defer to after the horizon (cautious), keep (leave-as-is), the first two with the lines' value as amount; assumption notes on forecast cover, received goods without expiry, and no data saying orders can be canceled or deferred; cancel takes the lines off order, defer moves requested ship and delivery dates to the day after the horizon; result and log state the value on order for covered parts before and after ($415,894.50 to $72,437.00). Deadline: earliest requested ship date among those lines; money at risk: their value. [Step 2a]

FR-15: Short today decision (candy canes: 70 on hand, 86 needed by lines already due; 139 lines due): options pack by revenue per unit of the part (131 ship, 8 wait, $279.92) or oldest first, the leave-as-is option (129 ship, 10 wait, $499.90); recommended by the section 4.4 rule; a line ships whole or waits, ties by older requested ship date; lists shipments on the way with estimated arrival and says ordering cannot help today; the action records the pack list and marks as chased the listed shipments that are overdue, the same ones its rows flag (one shipment of 440 candy canes as of December 11; four, of 1,047, as of December 14) [AMENDED 2026-12-12, Story 32.4, DW-608]; the pack list opens from the log entry and shows for each line ships/waits, store, basket and quantity, requested ship date, units of the part, revenue, revenue per unit; no packing is recorded and stock does not change; no amount, so it never asks. Deadline: the as-of date; money at risk: value of lines that wait under leave-as-is. [Step 3]

FR-16: Order short parts decision: one decision covers all short parts, each with shortfall through the horizon, order-by date and the short day it is worked from (Dark Chocolate Santas, December 14; Gingerbread Cookies, December 27); a short day too soon to prevent is shown as a fact with a note naming the closing deliveries (Santas short 212 on December 14 for one day, closed by December 15 deliveries); options full shortfall, through the end of the current month (cautious, left out when it would order 0 units or the same units as the full order, with a note when no short day in the month can be covered), order nothing (leave-as-is, and cautious when the cautious order is left out, showing forecast revenue not built), each with cost [AMENDED 2026-12-12, Story 32.2, U-208]; recommended by the 4.4 rule; note that the shortfall exists only against the forecast (10,152 baskets forecast vs 916 on open orders); each order goes to the supplier with the highest on-time share (ties by more delivered shipments), named with its share, with a note on identical prices; the action creates one purchase order per part with requested delivery the day before the short day (December 21 and January 3); afterward no short day from that delivery through the period ordered. Deadline: earliest order-by date; money at risk: forecast revenue not built if nothing is ordered. [Step 3]

FR-17: Move suppliers decision: names unreliable suppliers with records (Golden Oven Bakery 186 of 292; Prairie Crunch Snacks 159 of 267); options move lines for short parts and parts short today (recommended; 12 lines, $8,233), move all lines with unreliable suppliers (80 lines, $131,166.50), leave as is; each shows lines, units, dollars moved and lines expected late (sum of one minus the receiving supplier's on-time share, rounded); assumption notes on identical price and parts, no data saying orders can move, and that the move closes no shortfall; the action changes the supplier to the one FR-16 would choose; value on order with unreliable suppliers falls by the amount. Deadline: earliest requested ship date after the as-of date among those lines; money at risk: their value. [Step 3]

**4.5 The "to do and watch" strip**

FR-18: The strip shows open jobs, warnings and the pack-first list apart from the decision list; each is backed by one of the product's issues; each job shows what to do, units and dollars, and its one action; Confirm applies to the whole list (no row selection); a confirmed job has a log entry; with step 2a the strip holds remove expired stock, the pack-first list and the storm warning from the recorded sample; step 3 adds chase overdue shipments; step soft-goods adds only the soft goods figure. [Step 2a]

FR-19: Remove expired stock job: lists each expired lot with part, units, value, expiry date (8 lots, 5,091 units, $24,600.50); a Packaging-category lot is listed with a data-error note, marked left out and not removed; the job's figures, list total and amount state what Confirm removes (7 lots, 3,325 units, $19,302.50); the action removes those lots and expired stock falls to 1,766 units; after Confirm the job is confirmed and cannot be confirmed again, and stays in the strip while the packaging lot remains. [Step 2a]

FR-20: Pack-first list: the lots whose last day to ship under the minimum days is the as-of date or one of the next 6 days, in order of that day, with part, units and value (5 lots, 4,457 units); uses the same rule as the next-expiring-lot API (the first lot of a part on the list is what the API returns with the current minimum days); says how many units this week's need is expected to use; no Confirm, no action, no stock change, no log entry. [Step 2a]

FR-21: Chase overdue shipments job: lists each overdue shipment with supplier, parts, units, value, days on the way (18 shipments, 9,507 units, $50,882.50), those carrying a short part or a part short today first; every shipment on the way shows its estimated arrival, an overdue one shows "at least as long as the longest delivery on record" [AMENDED 2026-12-13, Story 26.3, U-240 A-1 (DW-653): was "longer than any delivery on record"]; the action marks every listed shipment chased with the time, chased shipments show that wherever listed and leave the job's list; the job leaves the strip when none is left unchased; no amount, so it never asks. [Step 3]

FR-22: Storm warning: one per humid period starting within 48 hours of the forecast's time (runs shorter than the shortest humid period raise none); shows start (a real date and time), length and highest forecast humidity; it is the humid period's issue from step 1 (task check 3) and sits in the strip from step 2a; its screen line and the product issue's title contain "humidity"; with step soft-goods it also shows shippable stock of soft goods on the as-of date in units and dollars by category, claiming nothing more; it shows the source (weather source or recorded sample) and time of its data; an assumption note says the forecast is for outdoor air; a live warning leaves when its period has passed or the forecast drops it and does not come back with the same start before a reset; the recorded-sample warning never leaves and is back after a reset. [Step 1; 2a for the strip; soft-goods for the figure]

**4.6 The decision log**

FR-23: The decision log lists every approved decision, confirmed job and change to the minimum days, newest first; each entry holds clock time, as-of date, who decided (signed-in user; "Demo visitor" on the demo; the configured account through MCP), channel, decision or job, option chosen, stated effect with figures before and after, and success or failure; a settled decision opens from the copy kept with its entry (figures, options, notes as approved, chosen option marked, no rows, no Approve); entries are kept until a reset. [Step 2a]

**4.7 The four contest tasks**

FR-24: Task 1, supplier performance: each supplier's on-time share as a KPI over a cube bringing in purchase orders and supplier shipments; delivered shipments only, against the requested delivery date; shows delivered count, on-time count and share to one decimal computed from the counts (Golden Oven Bakery 186 of 292, 63.7%; Ribbon & Box Packaging 262 of 269, 97.4%; full table in PRD addendum 1.2); the definition is shown with the KPI. [Step 1]

FR-25: Task 2, next-expiring-lot API: takes a part and optionally an as-of date and a minimum days; needs a sign-in (address alone in a browser gets 401; the README example carries the account and runs as one command); without a minimum days it uses 21 and, if the current setting differs, also states the setting; returns the lot's quantity, expiry date and the product's inventory-row identifier, plus the as-of date and minimum days used; never returns a zero-quantity lot (candy canes return 10 units expiring in 2028); when no lot qualifies, says why with counts of lots skipped as expired, too soon or empty; unknown part and invalid date get clear errors. [Step 1]

FR-26: Task 3, humidity alerts: readings and the forecast for the warehouse's location arrive on a schedule through the product's integration and are stored in the product's data model; the fetch and parsing run in Embedded Python inside the instance; a KPI over a cube of that data makes the product raise one issue per humid period, before it starts; with the recorded sample loaded, its issue is raised within 2 minutes and with no network call; task check 3 also shows the latest live reading with its time, or says the source has not answered yet; the issue is shown as the storm warning, named "Task 3, humidity alerts: the storm warning" in task check 3 and the README. [Step 1]

FR-27: Task 4, warehouse KPIs beneath the decision list, each defined in the product's KPI framework over a cube: with step 1, share of stock expiring within 3 weeks, expired stock, late sales orders, revenue by basket, on-time share by supplier, overdue shipments, humidity now with forecast peak; step 2a adds shippable stock under the current minimum days (eight); reference values 52.6%, 8 lots and 5,091 units, 94 late sales orders (definition shown, another reading gives 113), 18 overdue shipments, baskets totaling $361,968.39; counts leave out sales shipment lines of quantity 0; README values hold on a fresh install and after a reset. [Step 1; 2a for the eighth KPI]

FR-28: Every KPI shows its definition one step away (what is counted, against which date, what is left out); the README states the same definitions and expected values. [Step 1]

FR-29: IRIS BI dashboards and pivots over the same cubes open from Sam's screen: at least one dashboard shows supplier, expiry and sales figures that agree with the screen's KPIs; they open on a fresh install with no manual setup (a sign-in between takes the same account and the README says so); the way in is on the screen with the guide on and hidden; no run-time dependence on the Workbench tool. [Step 1]

FR-48: A task check for each of the four tasks, one step away with the guide on, opened by each Part 2 guide step; ways in, guide steps and titles use the contest's names ("Supplier performance KPI", "Next-expiring lot API", "Humidity alerts", "Warehouse dashboard"; task check 3 titled "Task 3, humidity alerts: the storm warning"), shown only with the guide on; with the guide hidden no contest wording shows, while KPIs with definitions, the storm warning and the dashboards link remain; each check shows the README's expected answer beside the figure and says in words whether it matches; a figure that differs after an action since the last fresh list gets one "changed since" sentence that does not read as a mismatch; all comparisons match on a fresh install and after a reset; on other data the check shows figures and compares nothing, with one line saying why; task check 2 makes the real call with the README's example, shows the answer in words, gives the address as copyable text (never a link) with the 401 note, and the full response one step away (with the inventory-row identifier); on the demo it shows the full command with the shared account if such a call holds a license unit only briefly. [Step 1]
FR-49: The FIRST stretch (Epic 31): it starts in the first lane that is free while the Contest Planner confirms margin, ahead of any other stretch; it never displaces a merge condition or the release path, and if the margin goes negative it pauses first: Tableau Desktop Free Edition on the owner's Mac connects live by JDBC to a local SCO stack and opens a workbook in which Sam picks a supplier, sees that supplier's late shipments and the orders at stake, and decides whom to call; "late" is worked from the same date fields as the on-time KPI; the workbook reads through a read-only IRIS SQL user. The build supplies named SQL views (supplier, late shipments, orders at stake), the workbook file in the repository and the README evidence; the Tableau steps on the Mac are the Contest Planner's to arrange, and nothing in the plan needs the owner's time before then. The Superset service already built (Stories 8.5, 8.6, 18.10) stays a product feature, and no text calls it the BI bonus; no new Superset build work. [AMENDED 2026-12-09, FR-49, owner decision relayed by the Contest Planner ("Make BI the first stretch for OcuDocket"); replaces: "A STRETCH, scheduled last (after Epics 12-29 and the rest of Epic 30, and before the release runs only if the Contest Planner confirms margin then)"] [AMENDED 2026-12-08, FR-49, owner decision relayed by the Contest Planner ("We would go with Tableau, but only do the BI work if we have time. I've got a busy week this week."); replaces: "An external BI tool, Apache Superset, connects to the SCO data and opens a prebuilt interactive report on a fresh Docker install and on the online demo: Sam picks a supplier with a native filter, sees that supplier's late shipments, and decides whom to call; "late" is worked from the same date fields as the on-time KPI; the report reads through a read-only IRIS SQL user; Superset's secret key is generated at install and never committed."] [AMENDED 2026-12-04, correct course for the published BI bonus, orchestrator ruling U-64]

**4.8 Data feeds and their health**

FR-30: The weather feed never breaks the screen: failed fetches are retried and the last good reading stays with its time; each humidity figure shows the date and time of its data (never an age), and live figures 3 hours old or more are marked stale; the install loads the recorded sample (one humid period of at least 12 hours at 90% or more), which is back after a reset; the recorded sample is read against its recorded time and labeled as recorded; live readings are stored beside it with their real time, raise their own issues and never replace it; with the network disconnected every part of the screen loads with no error. [Step 1]

FR-31: The health view for the weather service of the production: errors by type (no answer, refused connection, unreadable answer), total errors and total attempts, counted since the install or latest reset and saying since when; built as a cube, a KPI and a part of Sam's screen, implementing Ideas Portal idea DPI-I-772, which the README quotes and links. [Step health-view]

**4.9 Install, settings, and reset**

FR-32: One command to a working screen: needs nothing beyond Docker and the repository; loads the supplied dataset with the bill of materials, checks every load's row counts and reports each check, stopping with a plain message naming a failed check; compares the reference figures before reporting ready and stops if one differs; uses a free port if one is taken and prints the address; creates Sam's account and prints its name; with the image present, the screen and complete decision list work within 5 minutes; the README's install steps are what an automated test runs word for word; runs on macOS and Linux, Apple Silicon and x64, rehearsed on clean machines; the README names what it was tested on, says WSL 2 is untested, and gives `docker compose up -d` and the default address for machines without bash. [Step 0]

FR-33: Settings Sam can see, each with its current value beside the figures it affects: minimum days (21), soft goods categories (Cookies and Candy), humidity threshold (90%), shortest humid period (12 hours), storm look-ahead (48 hours), large amount ($10,000), unreliable-supplier share (75%); Sam can change only the minimum days on the screen, at any time, with no question and with a log entry; the others are set at install; a changed setting affects every dependent figure and a reset restores install values; each setting appears with the build step that brings the figures it affects. [Step 2a]

FR-34: Reset with one command on a Docker install: the install ends by saving a copy of the instance and a reset restores it; afterward dataset, list, strip, settings and every figure match a fresh install and the log is empty; the as-of date is kept; everything actions added is gone; nothing is left waiting in the product; the screen is usable within 60 seconds; during the reset the demo shows a "starting fresh" page and a local install shows the failure notice with "Try again"; the README gives the command. [Step 0]

FR-35: The IPM package: the README gives the command that installs IPM first and the one command that installs the package; it installs everything inside the instance, the screen included; it loads what is missing and replaces and deletes nothing (empty instance: loads the dataset; dataset present: leaves it; only the bill of materials missing: loads it); any other state stops with a plain message saying to install on a clean instance, installing nothing; it then compares the reference figures and stops the same way if one differs; afterward the screen, guide, four tasks and list work as after the Docker install; an IPM install has no reset and the README says so; the package and its three-case install test (clean, dataset without BOM, other data) arrive with step 0 and run on every change; the README's IPM section explains all of this and says the MCP server is not installed by the package; publication is in the release procedure. [Step 0]

**4.10 The online demo**

FR-36: A public demo with a one-button sign-in: reachable only with a password until the release; opens on a sign-in with one button, "Enter the demo", signing in with a shared account, then the screen with the guide; Part 1 of the guide is the demo script (open the named decision, read the recommendation, approve it, including agreeing to a large amount where needed, open the log); at the rehearsal a newcomer completes it in 3 minutes or less and can say what was recommended, why, and one thing the data could not show. [Step 2a]

FR-37: The demo resets itself: 10 minutes after the last change and no later than 30 minutes after the first change following the install or a reset (a change is an Approve, a Confirm or a minimum-days change, succeeded or failed; a refused one is not); no reset is due while nothing has changed; one line says when the list starts fresh (a time, not a countdown) or that nothing is due, and does not show on a local install; nothing warns before a reset and visitors cannot start one; a visitor with the screen open across a reset sees one plain line with no button that goes away at their next change; once a day at a quiet hour the demo is installed again from scratch, showing the "starting fresh" page meanwhile. [Step 2a] [AMENDED 2026-12-16, owner decision epic-30-demo-reset: 5 -> 10 minutes; Story 30.2]

FR-38: The demo exposes only Sam's screen, the REST API and the IRIS BI dashboards for viewing: no administration pages, Workbench tool, free query or cube changes; the shared account's password is public by design and made at install, other passwords are not defaults and not in the repository; no account the image ships can sign in; after a crash or restart it comes back by itself and starts fresh by FR-37's rule; an outside check tells the owner when it does not answer; measured before release with 10 concurrent visitors (some on a dashboard) within the license and 4 GB, an eleventh still gets the screen; if dashboards use up the license, the screen still opens and a visitor without a dashboard sees a plain message. [Step 2a]

**4.11 The second dataset and the back-test**

FR-39: A second dataset and its generator (no work before the bonus is defined): an Embedded Python generator inside the instance makes a whole dataset in the supplied layout from a seed and a snapshot date, deterministically; one generated dataset is in the repository, passes the install's row-count checks and gives a decision list; tests compare its figures with a saved copy a person reviewed once; the install loads it through the same path, chosen by one configuration value, and the screen shows its snapshot date; the README says how to generate and install one, with a one-line different-seed example; an automated check also shows each of the five kinds lists a decision or states its own no-decision reason on it, and no call answers 500. [AMENDED 2026-12-13, owner (via the Contest Planner), reversing U-238: the full FR-39 scope is restored; the reviewed expected answers and the figure comparison for the second dataset are delivered fix-forward by Story 21.5; U-242, U-243 and DW-705 stand] [Step second-dataset]

FR-40: The published back-test measures three arrival estimates against actual delivery over all delivered shipments as mean absolute error in days: ship date plus 3 days, the ETA field, the requested delivery date (1,667 shipments: 1.43, 2.09, 2.19 days); the result is in the README and reproducible with one command. [Step back-test]

**4.12 OcuDocket's REST API**

FR-41: One documented contract: calls for the decision list, one decision (open, settled or failed), Approve, the strip, Confirm, the decision log, KPIs with definitions, settings, the next-expiring-lot call, and when the list next starts fresh; plus the rows behind a main number, the pack list, task check comparisons, the health view, a minimum-days change and which build steps are present, each arriving with its build step; every call needs a sign-in on every install (sign-in, refresh, sign-out are the platform's own calls, named in the contract); the main calls are documented in the README or a linked document with a working example, and the contract is published machine-readable and covers every call; every error has one shape (plain message and a testable code), except the platform's bare 401; Sam's screen uses no call outside the contract. [Step 0 sign-in; 1 and 2a calls]

**4.13 The MCP server**

FR-42: An MCP client can read the decision list, one decision with options, reasons and numbers, the next-expiring lot for a part, the on-time share by supplier, and the storm warning (with the soft goods figure once that step is complete); for the same as-of date each tool returns what Sam's screen shows. [Step MCP]

FR-43: An MCP client can approve an option only when the request names the option and repeats its amount (or states it has none); the choice goes through the same call as the screen's Approve with the same result; the log entry shows the MCP server as channel; an Approve of a decision already approved elsewhere is refused with a plain message and the current decision list. [Step MCP]

FR-44: The canned request: one command, no model, starts the MCP server, lists its tools, calls the decision-list tool and prints the answer, which matches the screen; the same command runs as an automated test; the server runs on the person's machine and needs Node.js; the install does not start it; it signs in with the configured account and works with the account the install creates; the README gives the steps to connect an MCP client. [Step MCP]

**4.14 The guide**

FR-47: The guide is on by default on every install (demo, local, IPM); a switch hides and shows it and the browser remembers the choice; hidden, nothing of it shows (task checks and contest wording included) and the rest of the screen is unchanged; Part 1 is the demo script (step 2a), Part 2 one step per task, carrying the contest's names and opening the task check (step 1); it names the first open item in the fixed order stop buying, short today, order short parts, move suppliers (as step 3 brings them), remove expired stock, chase overdue shipments, shipping rule last, and where that item is a job the person confirms it; a step completes from what the person did, never from pressing a guide control; the guide's button only opens a part of the screen and never approves, confirms or agrees; it opens with one sentence putting the person in Sam's place on the as-of date and finishes saying once that recommendations come from stated rules with no AI model; at the rehearsal a newcomer finishes the whole guide in 5 minutes or less on a clean route and 7 minutes or less starting on a used list; when nothing is open it says so in one line with the time the list starts fresh (or, on a local install, that the README tells how to reset) and moves to Part 2. [Step 1 for Part 2; 2a for Part 1]

### NonFunctional Requirements

NFR-1: Same answer everywhere: every figure computed from the dataset is identical on every machine and every day for the same dataset, as-of date and settings; weather data is the only exception and carries its source and time; checked against the frozen reference figures in the PRD addendum, cubes against the rules on a live instance, and the second dataset against a once-reviewed copy. (PRD §5)

NFR-2: No model, no key: install, screen, four tasks, tests and canned request run with no AI model and no API key; automated tests run with none configured. (PRD §5)

NFR-3: Works without the weather source: once installed, every part of the screen loads with no network; only fresh weather readings are missing. (PRD §5)

NFR-4: Tablet first: designed for widths of 1024 px and more (tablet on its side 1024x768, by touch, and laptop); narrower windows wrap with one line saying what the screen is made for; sentences and figures at least 18 px, short labels at least 16 px; touch targets at least 44 px except links inside sentences; text contrast meets WCAG 2.1 AA; works in current Safari, Chrome, Edge and Firefox. (PRD §5, A-30)

NFR-5: Light and dark: the screen follows the device setting with no control of its own; both modes ship and every visual target holds in both. (PRD §5)

NFR-6: Plain language: English only, plain words, the glossary vocabulary, no internal identifiers beyond the FR-3 exception; every date shows its year and the header gives the as-of date in full, except a decision's deadline, which reads "Today, December 11" for the as-of date and weekday-month-day otherwise; every clock time shows its date, except the time the list starts fresh. (PRD §5)

NFR-7: Never looks frozen or broken: every wait over 1 second shows progress; no raw error ever shows; anything that could not be loaded or done gets the one failure notice with plain words and "Try again", which reloads what the notice stands for and never repeats an Approve, Confirm or setting change. (PRD §5)

NFR-8: Speed: the decision list is visible within 3 seconds of opening the screen; Approve progress within 1 s and result within 10 s in 9 of 10 cases (FR-10) [AMENDED 2026-12-13, owner decision U-245: the largest Approve, stop buying all lines (`stop-buying__all`, 172 lines), has its own bound: its result within 20 seconds, timed from agree to the result notice; basis (Story 3.5's rule): 0.33 CPU, 10 runs on c9b14232, max 15.436 s, median 13.70 s, x 1.25 rounded up to the next 5 s = 20 s (29.6% headroom); every other decision keeps 10 seconds in 9 cases out of 10]; install within 5 minutes with the image present (FR-32); reset usable within 60 s (FR-34); task 3's issue within 2 minutes of loading the recorded sample (FR-26). (PRD §5, A-25)

NFR-9: Fits the license and a small server: the online demo stays within the Community Edition limit of 8 concurrent users on a 4 GB server, measured as FR-38 says; a sign-in to the screen takes no license unit, an open dashboard takes one. (PRD §5)

NFR-10: Tested against the real thing: each requirement has an automated test of its main consequence against a live instance of the required image, run on every change; tested in full: the reference figures, each action with its all-or-nothing rule, the README's install, and the guide's route (also starting on a used list and across a reset with a browser open); one mode of sign-in, so the jury's install and the demo are tested the same way; browser tests in Chromium; Safari (Mac, iPad) and Firefox by hand at the rehearsal; timing, clean-machine rehearsal, README wording and visual targets checked by rehearsal or reading. (PRD §5)

NFR-11: Platform constraints: the required image is `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`; one supply chain namespace, OcuDocket's classes in their own packages, the product's core package never changed; two shipped settings change on every install (the queue's poll interval, IRIS BI on the product's web application) and the demo also changes two security settings and the shipped accounts' passwords; behavior of deployed-without-source classes is confirmed on a running instance before a story relies on it; decisions only through the documented decision call and withdrawals only through the documented close call (handoff section 5 rules are binding); every action changes product data only through the documented data API, with no direct table writes and no product change kept only in OcuDocket; dataset load (the product's loader) and reset (restore) are the only exceptions; the minimum days and chased marks are custom data in the product's data model, a pack list is kept with its log entry; OcuDocket checks supplier, part and purchase order exist before writing. (PRD §6.1)

NFR-12: Contest constraints: one entry; code freeze Sunday, December 20, 2026, 11:59 PM Eastern, with no releases after it (only articles and video during voting, December 21 to 27); the contest team runs the install as the README states; the four tasks use the product features the contest names (cube and business KPI for tasks 1 and 4, a dashboard for task 4, inventory data and a REST API for task 2, data integration, a business KPI and issue management for task 3). (PRD §6.2)

NFR-13: Public text: the repository becomes public at release, so every committed file is public text; InterSystems reference source is never committed, quoted or pasted (cite class and method names); no other entry or entrant is named and OcuDocket is never called the only entry with a decision step; OcuDocket is never said to contain a model (a model appears only in the video's MCP demonstration); the MCP server is never called the first ("we found none as of November 28, 2026"); shipped accounts are never called blocked; two fixed wordings ("the main number of every decision opens the rows behind it"; "the KPIs of the contest's tasks"); "Human-in-the-loop decision support" is quoted only with the statement that the analysis is rule-based; the build method is stated as the BMAD Method with Claude Code as the development agents; the brief addendum's cautions apply; no text says how a shipped account or the image can be attacked; US spelling. (PRD §6.3)

NFR-14: Cost: the owner approves the price of the demo server before any money is spent. (PRD §6.4)

NFR-15: Schedule and cut line: build steps 0, 1 and 2a, the Docker install, the IPM package with its install test, the README with TL;DR and bonus table, the guide, the self-resetting online demo, automated tests against a live instance and a clean-machine release rehearsal must ship; each other build step is complete on its own with its tests and leaves OcuDocket releasable, and what is not complete at the feature freeze (Thursday, December 17, 8 PM Pacific [AMENDED 2026-12-10, owner decision relayed by the Contest Planner: the feature freeze moves from Wednesday, December 16, to Thursday, December 17, 8 PM Pacific; the release goes on the owner's word]) is cut; planned work is prioritized health-view, second-dataset, 3, soft-goods, back-test, MCP server; a later build step adds to the screen and never changes the wording, content or layout of a shipped part; target dates: steps 0 and 1 about December 6, first decision kind and password-gated demo about December 9, step 2a December 10, public release on the owner's word, on a weekday if everything is complete and green, otherwise Saturday, December 19, with Sunday, December 20, in reserve. (PRD §9)

NFR-16: Contest deliverables (README): English, with a TL;DR identical on GitHub and the Open Exchange listing; step-by-step install tested as written, with Sam's account; a four-tasks section with one step and one expected answer each (task 3 named "Task 3, humidity alerts: the storm warning"); what the data supports and does not (PRD §1.1); the bonus table with a link or repository place for each claim; a first-person "Why I built this" from the owner; no changelog (release notes are the changelog); and what FR-1, FR-12, FR-25, FR-26, FR-31, FR-32, FR-34, FR-35, FR-39, FR-40, FR-41 and FR-44 require of the README. (PRD §7)

### Additional Requirements

These come from the architecture spine and its companions (addendum E-n, simplifications D-n, S-n and P-n, upstream changes), the handoff and docs/architecture.md. Scope changes from the 2026-11-30 decisions are already applied in the PRD and UX documents, so they are not repeated here. There is no external starter template: the skeleton epic lays down the spine's source tree (AR-1) as its first work.

#### Repository, layout and conventions

- AR-1: The repository follows the spine's source tree exactly: `module.xml`, `docker-compose.yml`, thin `Dockerfile`, `install.sh` (wrapper only), `reset.sh`, `.env.example`, `docker/` (before-start and after-start commands, health check, pinned IPM release file), `src/OcuDocket/` (Core, Rules, Product, Store, Flow, Api, Text, BI, Ops, Test), `python/ocudocket/` (`engine/`, `kinds/`, `jobs/`, `warnings/`), `python/ocudocket_io/`, `python/ocudocket_tools/`, `python/tests/`, `contract/`, `data/`, `expected/`, `release/steps`, `web/`, `mcp/`, `demo/`, `docs/readme/`, `ci/`. [Source: spine §Source tree; AD-23] [Build step: 0] [Area: install]
- AR-2: ObjectScript classes are `OcuDocket.<Layer>.<Name>`, one class per file under `src/OcuDocket/`; tests are `OcuDocket.Test.<Layer>`. Nothing goes in a `%`, `SC`, `Ens` or `EnsLib` package, and nothing is added to, loaded from or committed out of the gitignored reference folders. A product class is cited by name, never quoted. [Source: CLAUDE.md; spine §Consistency; PRD §6.3] [Build step: 0] [Area: CI/test]
- AR-3: Product-side names: custom objects start `Ocu`, custom attributes `ocu`, KPIs `Ocu<Name>`, cubes `OcuDocket<Subject>`, production items `OcuDocket <Name>`, roles `OcuDocket_<Name>`. Kind ids are fixed: `shipping-rule`, `stop-buying`, `short-today`, `order-short-parts`, `move-suppliers`, `remove-expired-stock`, `pack-first-list`, `chase-overdue-shipments`, `storm-warning` (underscored in module names). A custom object or attribute is permanent once created (the data model API only creates), so its name must be right the first time and a shape change needs a fresh instance; creating one that already exists is untested and must be confirmed by the skeleton. [Source: spine §Consistency; AD-13; handoff §4; PRD addendum §8; spine §Confirm] [Build step: 0] [Area: product-adapter]
- AR-4: Layer crossings are enforced: `ocudocket` uses the Python standard library only, imports nothing from `iris`, reads no clock, file, network or environment value; only `OcuDocket.Rules` imports the Python packages; only `OcuDocket.Product` calls an `SC` class or a product REST API or writes a product table (a cube in `OcuDocket.BI` may name a product data class as source; any layer may read a product table by SQL). A CI check scans imports, class references and SQL writes and fails on a violation. [Source: AD-1] [Build step: 0] [Area: CI/test]
- AR-5: Nothing is installed with pip at install or run time. Embedded Python is 3.12.3; Python outside the core may use what the image ships (`requests` 2.33.0, `sqlite3`). After the Python packages change on an instance it is restarted; nothing reloads a module in a running process, because a loaded module keeps the old code. [Source: AD-1; E-25; E-28] [Build step: 0] [Area: rules-core]
- AR-6: Every plug-in is new files found by convention, never an edit to a shared list: kind/job/warning = one module exposing `KIND`, `STEP`, `detect` and (when it acts) `plan`; KPI, cube, custom object, production item, role, setting = a declaration class (subclass of `OcuDocket.Core.Declaration`) in `OcuDocket.Ops`, plus a cube class in `OcuDocket.BI`; command = subclass of `OcuDocket.Flow.Command`; API area = subclass of `OcuDocket.Api.Area` with its path prefix; catalog = subclass of `OcuDocket.Text.Catalog`; screen area = one folder under `web/src/app/` with routes file, home-view slot, feature and `guide` file; expected answers = one file per dataset, as-of date and owner under `expected/`; README text = one file per area/kind under `docs/readme/`. No story edits `README.md`. [Source: AD-2] [Build step: 0] [Area: install]
- AR-7: The installer runs declarations by type in this order: roles, custom objects and attributes, production items, cubes, KPI definitions, settings; within a type, by name. [Source: AD-2] [Build step: 0] [Area: install]
- AR-8: Step switch: every plug-in names its step in `STEP`, one of `0`, `1`, `2a`, `health-view`, `second-dataset`, `3`, `soft-goods`, `back-test`; the scan fails on any other name. `release/steps` lists switched-on steps and no story edits it. A plug-in of a switched-off step is not loaded; an instance can switch on more steps through configuration (how lanes and tests run unreleased steps). [Source: AD-23] [Build step: 0] [Area: CI/test]
- AR-9: Pinned stack: image `2026.1-1.7.3`; IPM 0.10.10 as a pinned release file loaded offline; Angular and CDK 22.3.0; TypeScript 6.0.3; Vitest 5.1.2; Node.js 26 LTS (build, CI and `mcp/` only); Playwright 1.65.1; OpenAPI 3.1; Inter and Montserrat (the mockups' three font files, OFL 1.1, bundled); Lucide 1.84.0 inlined; `@modelcontextprotocol/server` 2.4.0; Caddy 2.11.9; Docker Compose 5.x; Python 3.12 with `unittest` only for tier 1. [Source: spine §Stack] [Build step: 0] [Area: install]
- AR-10: Configuration reaches the code only as `OCUDOCKET_` environment values read by one class in `OcuDocket.Core` (package defaults on the IPM path): the dataset, the as-of date, the account, the demo setting, and the two restore intervals `OCUDOCKET_FRESH_AFTER` and `OCUDOCKET_FRESH_CAP` (minutes; not `OcuSetting` records, not shown in Settings). Secrets live only in the host's `.env`, never committed. Generated files are never committed; line endings are LF. [Source: AD-10 conventions; AD-12; AD-17; spine §Consistency] [Build step: 0] [Area: install]

#### Install (Docker and IPM)

- AR-11: `module.xml` is the one IPM package: the classes, the two web applications (with their authentication settings, application roles and session settings), copies of the screen's built bundle, of the Python packages, of `data/` and of `expected/`, and installer calls after the compile and activate phases. The Docker path loads the pinned IPM file offline (about 12 s) and then the package in the container's after-start command (`--after`); the IPM path loads the same package; both run the same installer. [Source: AD-17; E-1; E-6; E-7] [Build step: 0] [Area: install]
- AR-12: Installer ordering traps: the compile-phase installer call must create the roles before the package manager creates the applications that name them; a repeated load does not delete a class removed from source or a stale copied file, so the installer removes stale copied files; nothing is started in the production until the package manager's transaction has ended; an installer step that stops inside that transaction must leave nothing installed (untested, skeleton confirms). [Source: AD-17; E-8; E-9; spine §Confirm] [Build step: 0] [Area: install]
- AR-13: Installer steps, both paths: run every declaration; load the dataset, the bill of materials and the recorded weather sample, checking row counts against the dataset's manifest (the BOM loader reports success even when every row is rejected); set the context and default settings; compare the `expected/` figures for the install's dataset and as-of date with what the rules core works from the loaded tables, stopping with a plain message that names the first differing figure; once the production is up, send the first recompute and reconcile as commands; wait until every candidate is listed. Each check is reported as it passes; a failure stops with a message naming the check. [Source: AD-12; FR-32; handoff §6] [Build step: 0] [Area: install]
- AR-14: The dataset is loaded at install through the product's own loader (`SC.Core.Util.DataLoader`, `LoadData` for the 16 main files in 2.2 to 3.3 s, `LoadBOM` for the bill of materials in 0.1 s), the only exception to documented REST calls, in one method of `OcuDocket.Product`. The BOM file needs three fixes before it loads: a lowercase file name, headers without spaces, YES/NO as 1/0. Three loads gave identical row counts (30,938). [Source: AD-8; E-49; E-50; handoff §6] [Build step: 0] [Area: data]
- AR-15: The installer is safe to repeat and loads only what is missing, replacing and deleting nothing: the dataset's main tables are either all empty (load them) or all at the manifest's row counts (leave them); the BOM is loaded when it alone is missing (the state the product's own loader leaves); any other state stops the install; then the same figure comparison runs. An instance holding other data with no files to compare stops. A setting that already has a record is left. [Source: AD-12; AD-17; upstream-changes §4] [Build step: 0] [Area: install]
- AR-16: Row IDs are not reset by a reload and a recreated row gets a new creation time, so everything keys on the product's `uid`; no code depends on a row ID or a creation time. [Source: E-51; AD-13; PRD addendum §8] [Build step: 0] [Area: data]
- AR-17: Every install changes exactly two shipped settings: `CallInterval` of the production item `Queue Issue Analysis` set to 1 second (owned by the step 1 contract story), and IRIS BI turned on for the product's web application `/csp/sc` (owned by the skeleton). The product's production class and core package are never edited; OcuDocket's items are added through the production's configuration. [Source: AD-8; E-43; E-67; PRD §6.1] [Build step: 0, 1] [Area: product-adapter]
- AR-18: `install.sh` holds no install logic: it checks Docker, picks a free host port once and pins it in `.env` (a random published port changes on restart), starts the stack, waits for ready, and prints the address with its trailing slash (the address without it answers 404) and the account name. The compose file also starts without `.env` on a default port, so `docker compose up -d` works on a machine with no bash. No host port is hard-coded. [Source: AD-17; E-2; E-12; FR-32; P-4] [Build step: 0] [Area: install]
- AR-19: Install time budget: with the image present, Sam's screen works and the decision list is complete within 5 minutes of the command starting. Measured: first REST answer 3.0 to 4.6 s after `docker run`; setup from nothing 18.2 s; the install also waits for the product's once-a-minute task (ready after 22 to 58 s at a 1 s poll). The README states the image size and download time from the rehearsal. The x64 Linux install and its time are untested and are the skeleton's first story to confirm. [Source: FR-32; E-3; E-5; E-43; spine §Confirm] [Build step: 0] [Area: install]
- AR-20: Ready means every decision can be approved (every candidate listed), not that the screen loads. One method in `OcuDocket.Core` answers "ready": on the Docker path the ready marker exists (in the volume's sibling folder); on the IPM path the installer has ended. The container health check reads the marker. [Source: AD-17; AD-7; addendum §4] [Build step: 0] [Area: install]
- AR-21: The after-start command writes nothing to standard error. On a volume with a saved copy it loads nothing and refuses a differing package version with a plain message; with the flag `capture` present it installs nothing and writes no marker; it writes the ready marker last on every start that finds a saved copy. [Source: AD-17] [Build step: 0] [Area: install]
- AR-22: Volume and restart: the instance keeps its data in a durable folder (`ISC_DATA_DIRECTORY`) on one volume whose root belongs to the instance's user; a new volume taking its ownership from the folder the image creates is untested (skeleton confirms). Restart policy is `unless-stopped` (`on-failure` does not bring it back, because the exit code is 0). Where the package's copied files and Python packages land on an instance with a durable folder, and a container re-created on the same volume, are untested (skeleton confirms). [Source: AD-12; AD-17; E-57; E-59; addendum §3] [Build step: 0] [Area: install]

#### Saved copy and restore (the reset)

- AR-23: The reset is a restore of a saved copy (D-1). A sibling folder on the same volume holds the saved copy with its capture time, the flag, the reset number with the time of the latest restore, and a log. Capture: when the installer has finished, the after-start command writes the flag `capture` and signals process 1 to stop; the restart policy brings the container back; the before-start command (`--before`) copies the whole durable folder (copying only the `SC` database can leave an instance that refuses to start) while IRIS is stopped. The copy is taken once per install, only after every candidate is listed. [Source: AD-12; E-52; E-53; E-59] [Build step: 0] [Area: install]
- AR-24: The before-start command, on every start, removes the ready marker, then acts on the flag: `capture` copies durable to saved and writes the capture time and the first reset number (that time in seconds); `restore` copies saved over durable, adds one to the reset number and writes its time; no flag copies nothing (first start included). It removes the flag only after the copy, copies under a temporary name and renames when complete, leaves the earlier folder and the flag when a copy fails and logs the failure, writes nothing to standard error and always exits 0 (either makes the container exit). [Source: AD-12; E-54; E-57] [Build step: 0] [Area: install]
- AR-25: A restore is the flag `restore` then a restart; `reset.sh` is the only writer of that flag, and nothing inside the instance starts a restore. The reset number lives outside the saved copy and never repeats, also across the demo's daily installs. The dataset and the as-of date are part of the saved copy; another dataset or date is another install. An IPM install on an instance OcuDocket did not start has no restore. [Source: AD-12; AD-14; D-1; FR-35] [Build step: 0] [Area: install]
- AR-26: Nothing is loaded, created or set on an instance after its capture, by any story or script, except `ci/stack.sh reload`: restore, load the package, restart, run the whole installer, capture again; no ready marker between that restore and the start after the new capture, so the weather service makes no fetch and no command runs early. On the demo a release is a new volume. [Source: AD-12; AD-17] [Build step: 0] [Area: CI/test]
- AR-27: Restore budget and behavior: Sam's screen usable within 60 s of the reset starting (measured: API answers 5.5 to 7.2 s after the trigger); a restored decision can be approved at the first press with no wait (10 of 10); no issue changed and no new error in the 130 s after a restore from a copy up to 11 minutes old. During a restore the local install shows the failure notice with "Try again"; the demo shows the "starting fresh" page. After a reset everything an action added is gone and the decision log is empty. Untested and assigned to the skeleton: restore time on a CI runner, the capture with no host script, a token issued before a restore used after it, and a saved copy 36 hours old (what the product's two daily tasks do to it). [Source: FR-34; E-54 to E-56; spine §Confirm] [Build step: 0] [Area: install]

#### As-of date, context, clock and data traps

- AR-28: The as-of date is set at install and nowhere else (D-3); default Friday 2026-12-11 (the snapshot date); the Monday 2026-12-14 figures are reproduced by an install set to that date. No on-screen switch. The dataset, the as-of date, the horizon and the settings load once per request or command into one context that is passed down; a command that writes a setting reloads the context before it recomputes. "As of" means today from the start of the day. [Source: D-3; AD-3; PRD addendum §1, §5.2 A-1] [Build step: 0] [Area: rules-core]
- AR-29: The clock is read through one method in `OcuDocket.Core`; its only callers are the feeds (fetch time, stale mark), the reconciler (its 120 s and `listedAt`), every recorded timestamp (log entry, press record, feed event, chased mark) and the status call's server time. A CI check fails on any other clock read. Nothing computed from the dataset uses the clock; the rules core never receives it. For weather rules, "now" is the time of the newest stored forecast of that source. [Source: AD-3] [Build step: 0] [Area: CI/test]
- AR-30: No OcuDocket KPI or dashboard uses a shipped cube: three shipped-cube levels read the wall clock (inventory expiration status, actual vs requested/committed delivery on both shipment cubes, the issue cube's average open time). [Source: E-36; AD-5] [Build step: 1] [Area: product-adapter]
- AR-31: Counting rules: the 380 sales shipment lines of quantity 0 are ignored everywhere; a sales order line is unshipped when its order is open or part-shipped and it has no shipment line above 0; a lot with quantity 0 is not stock (every cube, KPI and rule leaves it out); a lot whose expiry date is the as-of date is not expired and cannot ship at any minimum days. [Source: PRD addendum §1; AD-4; handoff §6] [Build step: 1] [Area: rules-core]
- AR-32: Data traps: the requested date is the promise (against the committed date every supplier looks equally late, and the ETA field carries no information); group supplier lateness by ship or requested date, never delivery week; the supplier-to-part table is empty and every supplier ships every part at one price; the forecast and open orders cannot be reconciled (use the larger per basket and week; periods are 7, 30 and 90 days); planning counts a shipment on its requested delivery date while the shown estimate is ship date plus 3 days; there are no substitute parts (39 BOM rows) and no option may suggest one; received goods carry no expiry; the product's own inventory prediction is unusable; task 1 counts delivered shipments only (the shipped cube buckets in-transit as "Early"). [Source: handoff §3, §4, §6; PRD addendum §1.2, §5.2 A-14] [Build step: 1] [Area: data]
- AR-33: A dataset is a folder under `data/` with a manifest (name, snapshot date, horizon, files, row counts); the recorded weather sample lives under `data/` too. [Source: AD-12; spine §Source tree] [Build step: 0] [Area: data]

#### Rules core and engine

- AR-34: The rules are the data study's Python, carried over unchanged. Every quantity that the PRD glossary or §4.4 defines is one function in `ocudocket/engine/`; kinds, jobs, tools and API calls take it from there and a kind story adds none. The next-expiring-lot call and the pack-first list use the same engine function. [Source: AD-1; AD-4; addendum §4; PRD addendum §6] [Build step: 1, 2a] [Area: rules-core]
- AR-35: Engine functions are owned by contract stories: step 1 (stock, the can-ship rule, the next-expiring lot, on-time share, longest delivery on record, and the storm warning's 48-hour look-ahead, both moved up by P-5); step 2a (supply against need day by day, cover, short parts); step 3 (order lead time, order-by date, supplier choice). [Source: spine §Seams; P-5] [Build step: 1, 2a, 3] [Area: rules-core]
- AR-36: `detect` returns every decision, job and warning the data calls for now and knows nothing of what was settled. `plan` returns an ordered change plan of single-row operations (set, create, delete), computed when the command runs and never stored; a created row's uid is worked from the candidate uid and its place in the plan; an order and its lines are separate rows, order first; the token `@now` is replaced by the log entry's time; `plan` may also return a record for the log entry (such as a pack list). [Source: AD-6; AD-11] [Build step: 2a] [Area: rules-core]
- AR-37: A candidate's uid is its kind id and its subject joined by two underscores; the subject is `all` for a one-candidate kind, otherwise the part's uid, or the humid period's source and start. [Source: AD-27] [Build step: 1, 2a] [Area: rules-core]
- AR-38: The rules core returns message keys and numbers, never prose; money is decimal inside the core and a decimal string across every boundary, never a float. [Source: AD-15] [Build step: 0] [Area: rules-core]
- AR-39: The rules core runs over both dataset readers in `ocudocket_io` (the CSV files and the instance's tables), and the two must agree. A Python full simulation runs in about 0.05 s and reading 7,161 rows into Python takes 0.04 s, so a recompute per command is affordable. [Source: AD-21; E-26; E-27] [Build step: 0, 1] [Area: CI/test]

#### Product adapter, issue flow and change item

- AR-40: For every write to data, KPIs and the issue flow, and for reading a KPI value, only documented REST calls are used: the data API, the data model API, KPI definitions and values, `kpiissues`, `runissueanalysis`, `completeissueworkflow`, `closeissue`. No product task class or service is called directly (calling the product's scheduled task early changed nothing anyway). Most `SC.*` utility, process and REST classes are deployed without source: behavior not in the test record is confirmed on a running instance before a story relies on it. [Source: AD-8; E-44; PRD §6.1; CLAUDE.md] [Build step: 0] [Area: product-adapter]
- AR-41: OcuDocket calls the product as one service account that is not the superuser, holding `SC_SC_API_CRUD`, `SC_SC_API_Analytics` and select rights on OcuDocket's cubes' listing tables (needed for `kpiissues`); it holds `SC_SC_API_Datamodel_Admin` only while the installer runs (without it the data model API answers 403). Its password is generated at install and never in the repository. Loopback calls take 4 to 8 ms and hold no license unit. The data model API with the third role is untested (skeleton confirms). [Source: AD-16; E-21 to E-23; spine §Confirm] [Build step: 0] [Area: security]
- AR-42: Data API behavior the executor must handle: no call changes several rows (a change with nested line changes is refused; creating an order with nested lines works); it checks no references, so the executor checks that every referenced supplier, part and order exists; an order's value is not recomputed when a line is deleted, so values are worked from lines; sending a field with no value clears it (needed to put back an empty field). A single change takes 5 to 9 ms; 172 cancels took 1.1 s and their put-back 1.0 s. [Source: PRD addendum §8; AD-11] [Build step: 2a] [Area: product-adapter]
- AR-43: Every action's change and its reverse were proven on the data API: create/delete a purchase order (with lines); set a line's status to "Cancelled" and back; change an order's requested dates; change an order's supplier or move a line between orders; set a lot's quantity to 0 or delete and recreate it with the same uid; write a shipment's notes or a custom chased-time attribute; create a custom object record. If the API cannot make a change, the option is redesigned or dropped (no direct table write, no OcuDocket-only change). [Source: PRD addendum §8, §5.1] [Build step: 2a, 3] [Area: product-adapter]
- AR-44: Executor and change journal: the executor is the only code that applies a plan, and after the installer's load a plan is the only way to change business data, `OcuSetting` or `ocuChasedTime`. Per row it checks references, records the before-state in the change journal, then calls the data API. If a call fails it puts back every changed row in reverse order and logs the action as failed. If putting back fails, the action is logged as failed, no further command is accepted until a restore, the status call says changes are stopped, and the screen shows one banner and no Approve or Confirm. Each action has a test that forces a failure partway and checks nothing remains. There is no Undo; the journal serves the put-back only. [Source: AD-11; FR-10; S-5] [Build step: 2a] [Area: product-adapter]
- AR-45: The change item is the production item `OcuDocket Changes` with one job. Everything that changes state while the instance runs is a command (a message class extending `OcuDocket.Flow.Command`, with its own `Run`) sent to it; nothing outside it writes a reading, a candidate or a setting, builds a cube or applies a plan. There is one recompute (one bridge call running `detect` of every loaded kind, job and warning over the dataset and stored readings). After each command from a person: execute with the journal, log entry, recompute and write candidates, build OcuDocket's cubes, list the figures that moved, new state version with the outcome on the press record, queue a reconcile if a candidate was written or withdrawn. A restore is not a command. [Source: AD-10; spine §Inside every command] [Build step: 0] [Area: product-adapter]
- AR-46: Press records: one helper writes a press record before anything else (who: the account's full name, else its name; channel from the `X-OcuDocket-Channel` header, `screen` or `mcp`, anything else logged as "API"; the command; what it rests on, the candidate uid and amount shown or the old setting value; the stated effect). The change item writes the outcome (applied or failed with the log entry, or refused with a code), and the API answers from the press record. A press on anything not open is refused with one code. Feeds and reconciles are not presses. [Source: AD-10; AD-16; addendum §4 "API" channel] [Build step: 0] [Area: REST]
- AR-47: Issues are raised only by the product's KPI: candidates are records of two custom objects, `OcuCandidate` (decisions and jobs) and `OcuHumidPeriod` (storm warning), each starting with the head `uid`, `kind`, `subject`, `state`, `issueUid`, `listedAt`. One issue-raising KPI per kind over a cube of those records counts the kind's open and confirmed records. OcuDocket never creates an issue through the data API. The product does not refresh a cube over a custom object, so it must be built before each `kpiissues` call (0.02 to 0.04 s). A KPI-raised issue carries the record's type and uid; every issue of one KPI shares the KPI's description. [Source: AD-6; E-37 to E-39] [Build step: 1, 2a] [Area: product-adapter]
- AR-48: The reconciler (a command, queued after every command that wrote or withdrew a candidate, and every 5 s by the `OcuDocket Reconciler` timer while an open candidate has no `listedAt`) is the only caller of `kpiissues`, `runissueanalysis` and `closeissue`, and the only builder of the candidate cubes. Order: withdraw each withdrawn candidate's issue through `closeissue` (in parallel; about 5 s for a waiting issue, and it cleans the analysis, task and waiting process that the product's own close leaves behind); build the candidate cubes; `kpiissues`; `runissueanalysis` per new issue; record `issueUid`. It sets `listedAt` once (decision: issue first seen waiting; job or warning: analysis ended). After 120 s, or when the product fails or closes an open candidate's issue, the candidate fails with cause `product`. Two withdrawals in one reconcile are untested (step 2a contract story confirms). [Source: AD-7; E-46; E-47; spine §Confirm] [Build step: 1] [Area: product-adapter]
- AR-49: The analysis process (`OcuDocket Analysis`) follows the handoff's binding rules: bind the analysis to the record the product created for the run; read what it needs by SQL and never load the issue or impacted record through the product's helper after the decision arrives; wait until the issue shows "workflow action triggered" before reporting the action's result (close at about 5.1 s instead of 5 or 10 s); stop when a re-run resumes it with "Cancelled"; apply a choice only by sending the Approve command to the change item. A decision is taken only through `completeissueworkflow` and withdrawn only through `closeissue`; no Workflow Inbox and no task completion in code. Its decision half (with `OcuDocket Workflow`) belongs to the step 2a contract story. [Source: AD-9; handoff §5; E-40] [Build step: 1, 2a] [Area: product-adapter]
- AR-50: The product's issue and option records are small (option: cost, time and 512 characters of text; issue fields cut at 128, 64 and 512 characters). Text written there comes from the same renderer, cut to those sizes, and gives clock times in UTC saying so. Richer detail stays in OcuDocket's own data. The product does not record who decided or when, so OcuDocket keeps its own decision log. [Source: AD-15; handoff §5] [Build step: 2a] [Area: product-adapter]
- AR-51: The candidate writer (one class in `OcuDocket.Flow`, run inside the change item after each recompute) is the only writer of candidate records. States: open, settled, confirmed, withdrawn, failed (cause `action` or `product`). Returned and new: written open; returned and open/confirmed: updated in place; not returned and open/confirmed: withdrawn; settled, withdrawn or failed: never written again before a restore (D-4; the product raises one issue per KPI and record once). The pack-first list is returned on every recompute, also with no rows, so it is never withdrawn. A failed item stays listed, marked failed, served from its record without rows. [Source: AD-27; D-4; E-45] [Build step: 1, 2a] [Area: product-adapter]
- AR-52: Approve: before calling the product, the API refuses unless the head is open and listed and the amount shown still holds; then it writes the press record and calls `completeissueworkflow`. If the change item refuses or fails after the product was called, the candidate becomes failed with cause `action` and the press is logged as failed. Every Approve and Confirm carries the amount on every channel. The screen asks first at $10,000 or more (A-20), on Approve and Confirm only, as a native dialog; a change to the minimum days asks nothing and is logged. [Source: AD-9; AD-10; FR-9; FR-33; PRD addendum §5.3; S-5; S-14] [Build step: 2a] [Area: REST]
- AR-53: Decision call timing: `completeissueworkflow` always returns after about 5 s. The screen shows progress within 1 s of Approve and, in 9 of 10 cases, the decision has left the list with new figures within 10 s. Two simultaneous presses on two issues closed correctly; more than two is untested (step 2a confirms). [Source: FR-10; E-40; E-41; spine §Confirm] [Build step: 2a] [Area: screen]
- AR-54: Jobs: the job's issue is raised by the product's KPI with an analysis and no workflow task; Confirm is a command to the change item and never uses `completeissueworkflow`; Confirm applies to the whole list, and an excluded row (the packaging lot) stays listed with its note and is not acted on; after Confirm the state is confirmed. The pack-first list is a job with no `plan` and no Confirm. Warnings: an issue with an analysis, no options and no action; it closes when its condition passes by the weather "now", so a warning from the recorded sample never closes. [Source: AD-19; S-13; E-47] [Build step: 2a] [Area: product-adapter]
- AR-55: The settled decision's log entry keeps the decision as the API served it (figures, options, notes, no rows); a settled decision is served from that copy and never worked out again. A pack list is kept with its log entry, not as product records. [Source: AD-9; AD-13; S-17; S-19] [Build step: 2a] [Area: REST]

#### Cubes and KPIs

- AR-56: Every OcuDocket KPI is in the product's KPI framework over a cube in `OcuDocket.BI`. As-of-dependent levels are worked at build time from the context through source expressions (a level computed at query time goes stale). OcuDocket builds its own cubes with a full build in every command that recomputes (0.03 to 0.09 s per cube; four cubes 0.2 s), because the product's tasks do not maintain them and synchronize fails on a purchase-order-line cube (change tracking is off). One method in `OcuDocket.Product` builds cubes and only the change item calls it (the reconciler builds the candidate cubes). A cube never calls the rules core. [Source: AD-5; E-29 to E-33] [Build step: 1] [Area: product-adapter]
- AR-57: KPI read rules: a KPI read serves the install's as-of date only; a read takes 0.007 s. A share is worked from the KPI's two raw values; the product's rounded-up percentage is never shown and no KPI is defined as a percentage; a zero denominator answers a 500 and must be handled. KPI listings answer a 500 for KPIs on purchase order lines, so rows always come from the rules core, never from KPI listings. One class in `OcuDocket.Product` reads a KPI's raw figures, called by the Kpi area and the change item. [Source: AD-4; AD-5; E-34; E-35] [Build step: 1] [Area: product-adapter]
- AR-58: Task 1 needs OcuDocket's own purchase-order-based cube (none ships, although the documentation lists one); a KPI condition takes one member key (sets untested); the definitions of every KPI are shown and matter ("late sales orders" is 94 or 113 depending on definition). "Value on order for covered parts" is a figure of the "stop buying" decision, not a KPI; there are eight warehouse KPI tiles. [Source: handoff §4; S-18; FR-28] [Build step: 1] [Area: product-adapter]

#### OcuDocket's own data

- AR-59: Ownership of stored things: `OcuDocket.Store` instance state (change number, context, times of the first and the latest counting press since the saved copy, whether an action has been applied since) and press records are the skeleton's; the decision log (with each settled decision's copy and pack list) and the change journal are the step 2a contract story's. Product custom data: `OcuSetting` (skeleton; written by installer and executor), `OcuHumidityReading`, `OcuHumidPeriod`, `OcuFeedEvent` (step 1 contract story), `OcuCandidate` (step 2a contract story), attribute `ocuChasedTime` on supplier shipments (step 3 contract story). Production items: `OcuDocket Changes` (skeleton), `OcuDocket Analysis` and `OcuDocket Reconciler` (step 1 contract), `OcuDocket Workflow` (step 2a contract), `OcuDocket Weather` (step 1, task 3). Roles `OcuDocket_App`, `OcuDocket_User` (skeleton). [Source: spine §Structural Seed tables; AD-13] [Build step: 0, 1, 2a, 3] [Area: product-adapter]
- AR-60: Settings: Sam can change the minimum days only (soft goods and the humidity threshold are visible, not editable; A-26). A change is a command, asks nothing, has a decision log entry and counts as a change for the demo's restore timing. The minimum days and the chased mark are custom data in the product's data model. [Source: PRD addendum §5.3; FR-33; S-5; S-19; FR-37] [Build step: 2a] [Area: REST]

#### REST API contract

- AR-61: The contract is written before both sides: `contract/` holds one OpenAPI 3.1 file per area and one common file, bundled for publication. A call is added to the contract before it is built on either side. The common file declares the platform's three sign-in calls as documented (the refresh call's `grant_type` included) and the channel header. The screen's and the MCP server's types are generated from the contract, and neither calls the API except through the generated client. Error codes that a UX state depends on are listed once in `contract/`. [Source: AD-14] [Build step: 0] [Area: REST]
- AR-62: Base path `/ocudocket/api/v1`, kebab-case paths, camelCase fields. Every response is an envelope with the as-of date, the dataset and the state version, payload under `data`. Every error is `code` plus plain `message` from the catalog, written by one error writer; no raw error reaches a caller. No paging: a call returns all rows. Dates `YYYY-MM-DD`; instants ISO 8601 UTC with `Z`; money as decimal strings with two places; units and lines as integers. [Source: AD-14; spine §Consistency; S-21] [Build step: 0] [Area: REST]
- AR-63: API areas and owners: `status` (Core, skeleton); `kpis` (Kpi, step 1 contract); `lots/next-expiring` (Lots, step 1 contract, filled by task 2); `humidity` with its warning (Humidity, step 1 contract, filled by task 3); `decisions` and `log` (Decisions, step 2a contract); `strip` (Strip, step 2a contract); `settings` (Settings, step 2a); `feeds` (Feeds, the health view's lane). Each area is one class extending `OcuDocket.Api.Area`; the router forwards by prefix. [Source: spine §API areas; AD-2] [Build step: 0, 1, 2a, health-view] [Area: REST]
- AR-64: The status call is fixed by the skeleton and no later step adds a field: the state version (reset number plus change number, compared for equality only; moves at the end of every command that changed what a reader sees); the saved copy's time; the number and time of the latest restore; the instant the list next starts fresh, or that nothing is due (worked from the two intervals and the first and latest counting press since the saved copy); whether changes are stopped; the server's time; the features present (path prefixes of loaded areas, ids of loaded kinds/jobs/warnings, and `soft-goods`). [Source: AD-14; AD-12] [Build step: 0] [Area: REST]
- AR-65: The installer writes `/ocudocket/sign-in.json`: `demo` true or false and, when true, the shared account's `name` and `password`. The screen reads it before sign-in; the demo's host check, release test and scheduled CI job read the same file. [Source: AD-14; AD-16] [Build step: 0] [Area: REST]
- AR-66: The next-expiring-lot call (task 2) takes an item, accepts any as-of date and a minimum days that defaults to 21 always (the contest's rule), says in its response when the current setting differs, uses the engine's can-ship function, and returns its own sentence when no lot qualifies. Its parameters, fields and the dashboard's name are owned by the step 1 contract story. The README's and the contract's examples use HTTP Basic so each runs as one command; on the demo, task check 2 shows the full command with the shared account only if such a call holds a license unit for no more than a moment (to be confirmed). [Source: FR-25; PRD addendum §5.2 A-13; AD-5; AD-16; spine §Deferred, §Confirm; upstream-changes §4] [Build step: 1] [Area: REST]
- AR-67: The server writes every sentence and formats every number: `OcuDocket.Text` holds the catalogs, one renderer and one formatter; keys are `<area or kind>.<thing>.<part>`. A sentence is one plain string with no clock time; a figure that stands out is its own field with display text and raw value; a clock time is its own field (UTC instant). Dollars always show cents and dates always show the year, except the decision deadline's short form ("Today, December 11"; else weekday, month, day). The screen's fixed strings are generated from the same catalogs. [Source: AD-15; S-6; upstream-changes §4] [Build step: 0] [Area: REST]
- AR-68: One shape for every decision, job and warning (AD-28): the head; facts (each a figure with notes); options (fixed id that is a name, a fixed number for the product, labels, effect before and after, amount or none, reason, notes); one list of rows behind the main number, total first, each row carrying the ids of the options that change it. Extra blocks: the two counts beside a share; the week-by-week table (`order-short-parts` only); the pack list (added by the step 3 contract story); the soft goods block, optional from step 1. One class turns a head record into the shape. The step 1 contract story fixes the warning part, the step 2a contract story the rest. A kind story adds nothing to `contract/`, `OcuDocket.Api` or `web/`. [Source: AD-28; S-12] [Build step: 1, 2a] [Area: REST]
- AR-69: A command's answer carries the effect of the chosen option or job before and after (as the candidate stated it at the press) and the KPI figures the command moved (read before and after by the change item). The screen never compares figures. [Source: AD-4] [Build step: 2a] [Area: REST]
- AR-70: A task check row carries one of three marks, worked by one class that the Kpi, Lots and Humidity areas call: matches the expected answer; differs and an action has been applied since the saved copy (reads as changed since the list was last fresh, never as a mismatch); differs and none has (mismatch). Task checks compare only on the supplied dataset at the default as-of date; otherwise the API says nothing is compared. [Source: AD-4; AD-21; S-9] [Build step: 1] [Area: REST]
- AR-71: Main API calls have working examples; the contract is published for the rest. [Source: S-21; FR-41] [Build step: release] [Area: docs]

#### Sign-in, roles and security setup

- AR-72: Every install has the same two web applications. `/ocudocket/` serves the screen's files through a REST dispatch class and is always anonymous (correct content types, OcuDocket's own cache headers, the index for any path; the platform's own file serving gives a wrong font type and 404 on deep links); its application role needs read access to the `SC` database. `/ocudocket/api` uses password authentication with the platform's tokens turned on and no server session (a dispatch class parameter), and carries a resource that only `OcuDocket_User` holds. Static files take no license unit. [Source: AD-16; E-10; E-11; E-13; E-61] [Build step: 0] [Area: security]
- AR-73: Sign-in, refresh and sign-out are the platform's own calls at `/ocudocket/api/login`, `/refresh` and `/logout`; OcuDocket writes none of them and no class overrides the platform's login step; the web gateway's account is left as shipped. A refused sign-in or missing token is a bare 401 with an empty body. A token sign-in takes no license unit. HTTP Basic is also accepted on that application. Untested, for the skeleton: the token application declared in the package manifest (it was created in code in the spike) and a refused sign-in in a real browser (the app's own message, no browser dialog). [Source: AD-16; E-61 to E-63; E-66; spine §Confirm] [Build step: 0] [Area: security]
- AR-74: Roles: `OcuDocket_User` (the account's one role; also holds the portal resource dashboards need) and `OcuDocket_App` (the API application's role granting what the API needs); neither is a product role. A local install creates one account from the install configuration holding `OcuDocket_User`, and `install.sh` prints its name. On a local install the accounts the image ships are left as shipped. [Source: AD-16; AD-8; FR-32] [Build step: 0] [Area: security]
- AR-75: Demo setting (done by the installer before the capture, and by nothing else): create a shared account with full name "Demo visitor" and a generated password, written into `sign-in.json` (public by design); give every account the image ships, apart from the web gateway's, a long random password that is not kept; apply the two demo security settings named in AD-16 (the wrong-password lockout setting, and a password rule that refuses a change for the shared account and every shipped account). Every installer run under the demo setting lifts the rule first and sets it last, a reload included. Untested and assigned to the skeleton: the rule and random passwords against every shipped account, and a reload with the rule on. Public text never calls the shipped accounts blocked and never explains why these settings exist. [Source: AD-16; E-64; E-65; simplifications §5; PRD §6.3] [Build step: 0] [Area: security]
- AR-76: Dashboards open under the product's own `/csp/sc` application with IRIS BI turned on; `OcuDocket_User` holds the portal resource; task 4 adds dashboards and edits no role or application. A viewer-only user reaches the BI user portal and dashboard viewer and gets 403 on the Analyzer, the Architect, the production configuration and the system pages. A dashboard session takes one license unit per account and address; with all 8 units held a page sign-in answers 403. If the sign-in-group test passes (no license unit, no refused call, one client's sign-out leaving others signed in, with a shared account), the API application joins the portal sign-in group and a dashboard opens with no second sign-in; otherwise the dashboard asks once more and the demo shows the shared credentials beside its link. The skeleton decides once and tells the Contest Planner. [Source: AD-16; E-24; E-67; E-70; spine §Confirm] [Build step: 0, 1] [Area: security]
- AR-77: Refused requests write audit records (1,048 for the gateway account and 436 failed sign-ins in one spike); the demo's host check watches the volume's free space. [Source: E-73; spine §Deferred] [Build step: 2a] [Area: demo-host]

#### Sam's screen

- AR-78: Angular with the CDK, no component kit; components hand-built and named as EXPERIENCE and DESIGN name them; hash routes; a view's address carries only the uid of what it shows; selectors start `ocu-`; sizes in rem; no string outside the catalog; the screen never parses a sentence, formats a number or date, adds amounts, or sets HTML from the API. One designed layout at 1024 px and wider (narrower wraps with one line); follows the device's light or dark setting with no control; native controls with a visible focus ring; a view takes focus on its title; result notices announced. Fonts, icons and scripts are bundled with license texts; nothing loads from another site; no web app manifest. [Source: AD-18; AD-15; S-4; S-14; S-16; spine §Consistency] [Build step: 0] [Area: screen]
- AR-79: Four generators run before every build and fail it on drift: tokens (color, type, spacing, radius only) from the DESIGN front matter; strings from the catalogs; API types from the contract; routes and home-view slots (and guide steps) from the area folders. Their outputs and the built bundle are never committed on the build branch; the release tree carries the bundle. Node is needed for build and CI only. [Source: AD-18; S-20] [Build step: 0] [Area: screen]
- AR-80: Shell rules: on a 401 from any call but sign-in, refresh once; refused again, read `sign-in.json` and, on the demo, sign in with the shared account and repeat the call once, else show the sign-in screen. No area handles a 401. Tokens live in the tab's storage, shared with no other tab, and concurrent refused calls share one refresh (a refresh token used twice ends the whole sign-in). A reload and the return from the "starting fresh" page keep the sign-in and the view; after a sign-in the tab opens the address it asked for. A tab with no token shows the sign-in screen and calls nothing but `sign-in.json`. [Source: AD-16; E-68; upstream-changes §2; simplifications §5] [Build step: 0] [Area: screen]
- AR-81: The shell stores the last-seen reset number beside the tokens and compares it after every sign-in and status answer; a different number shows the restore notice once (one line, no button, gone at the next change). When the state version moves, the shell refetches the open view in place without moving the reader, and never while the large-amount dialog is open; no area refetches by itself. Absent features have their routes and slots dropped at run time (absent, never disabled). [Source: AD-14; S-10; upstream-changes §4] [Build step: 0] [Area: screen]
- AR-82: Screen budgets: the decision list visible within 3 s of opening (A-25); every wait over 1 s shows progress; one progress line, reworded once after 10 s; one failure notice with "Try again", which never repeats an Approve, Confirm or setting change; after a press with no answer it points to the decision log. Body text at least 18 px, labels at least 16 px, touch targets at least 44 px, WCAG 2.1 AA contrast in both modes. The first view at 1024 by 768 answers "what needs me today" without scrolling, measured on a fresh list with no banner and with the one-line restore notice (the failure notice and failed rows exempt). Banners are one line. [Source: PRD §5; FR-3; FR-10; S-11; P-3; upstream-changes §4] [Build step: 0] [Area: screen]
- AR-83: The header shows the as-of date in full, "Sign out" on every install, and one line saying when the list starts fresh (not on a local install; time alone, no countdown, no warning before). Every clock time shows its date with its time via the shell's one helper, except that line. [Source: AD-15; FR-37; upstream-changes §2] [Build step: 0] [Area: screen]
- AR-84: The guide: eight steps, the "Next" line and its button (opens a view, never approves); the "Next step" marker before the title of the item the guide names; the named item is the first open one in the fixed order `stop-buying`, `short-today`, `order-short-parts`, `move-suppliers` (as they ship), `remove-expired-stock`, `chase-overdue-shipments`, `shipping-rule`, as a list in the guide's configuration. With nothing open, one line gives the time the list starts fresh (on a local install, that the README tells how to reset) and the guide goes on to the four tasks. Progress is kept in the browser for the session and survives a restore. One fixed finish sentence points to "Other views". Steps 5 to 8, the four ways into the tasks and the task check titles use the contest's names; task check 3 is "Task 3, humidity alerts: the storm warning". Task checks show with the guide on only. Each guide step is a `guide` file in its screen area's folder. [Source: S-3; S-15; AD-18; AD-2; upstream-changes §2, §4] [Build step: 1, 2a] [Area: screen]
- AR-85: A later step adds surfaces and never changes the wording, content or layout of one already shipped (S-2). The humid period is the storm warning from step 1, its row is in the strip as soon as the strip exists (2a), and `soft-goods` adds only the soft goods figure. [Source: S-2; AD-14] [Build step: 1, 2a, soft-goods] [Area: screen]

#### Weather feed, storm warning and health view

- AR-86: The weather service `OcuDocket Weather` runs in the product's production; the fetch and its parsing run in Embedded Python (`requests`), retry, and never raise a failure past the service (about a third of calls failed from the test machine). No key, no sign-up. Each attempt, good or failed, is one command that stores the readings and an `OcuFeedEvent`, recomputes, builds the cubes and moves the state version. No fetch until the instance is ready, one at once when it is, then every 10 minutes (configuration). The saved copy therefore holds the recorded sample and no live reading or feed event. Readings are `OcuHumidityReading` records with source (weather source or recorded sample) and time; live readings never replace the recorded sample. The forecast call, its failure rate and its terms against a 10-minute fetch are untested (task 3 confirms). [Source: AD-20; handoff §4; PRD addendum §6; spine §Confirm] [Build step: 1] [Area: product-adapter]
- AR-87: Storm warning rules: default 90% relative humidity or more for at least 12 hours in a row, one issue per run, never per hour; 48-hour look-ahead (step 1 contract story); warehouse coordinates 40.264070, -76.795410; default soft goods Cookies and Candy; a reading 3 hours old is marked stale (task 3's mark on the humidity tile); the line and the product issue's title contain "humidity"; it says the forecast is for outdoor air and the data has no reading inside the warehouse; a figure from the recorded sample must not read as today's weather. The recorded sample is required because live weather may show no warning for weeks. Task 3 proposes the rule for a humid period already under way, implemented once in the storm warning's module. [Source: PRD addendum §5.4, §6, §7; AD-3; AD-20; S-2; P-5; spine §Deferred] [Build step: 1] [Area: rules-core]
- AR-88: Health view ("Data feed health", lane `health-view`): the weather service only; errors by type, total errors and total attempts, as a cube, a KPI and a place on Sam's screen; counts since the latest restore and says so; counts, no share, so it reads right with one attempt; with no error or no attempt, one line and no empty table. The feed-health cube has no as-of levels and counts every stored feed event. The README quotes and links idea DPI-I-772; the idea's status is checked again before the story starts. [Source: AD-20; AD-5; S-21; P-1; spine §Deferred] [Build step: health-view] [Area: screen]

#### Online demo host

- AR-89: `demo/` holds the compose overlay, the Caddyfile, the proxy's pages and the host check, and nothing inside the instance; what the demo needs inside the instance is the installer's, under the demo setting, before the capture. Caddy stands in front with automatic TLS; the instance is on an internal network and publishes no port. The proxy passes only `/ocudocket/`, `/ocudocket/api` and the dashboard viewer under `/csp/sc` with the resources it needs; every other path answers 404 (no administration pages, no Workbench, no free query, no cube change). [Source: AD-24; FR-38] [Build step: 2a] [Area: demo-host]
- AR-90: Proxy pages: during a restart, a "starting fresh" page served at the requested address with no redirect, retrying and reloading that address; a second form during the daily install that says roughly how long it takes. API paths pass the error status through with no page. A 403 from the viewer's paths serves a page saying to try again in a minute. Until the release, a gate page of the proxy's own sets a cookie (not HTTP Basic; the `Authorization` header passes untouched), and an API path without the gate cookie answers 403, so a 401 always comes from the platform. The gate cookie with the token sign-in in a browser, and what proxy and screen see during a restart, are untested (step 2a demo story confirms). [Source: AD-24; spine §Confirm] [Build step: 2a] [Area: demo-host]
- AR-91: The host check runs each minute from the host through the proxy's network: it reads the status call and runs `reset.sh` when the "starts fresh" instant is not later than the server time in the same answer (it holds no interval and reads no clock of its own); it starts the container when stopped; once a day, at or after a configured hour, when nothing is due or in place of a due restore, it installs again on a new volume, keeps the earlier volume until the new one is ready, and falls back to it when the install stops or is late. Restore rule: 5 minutes after the latest press, no later than 30 minutes after the first, counting presses applied or failed (not refused, not feeds or reconciles); nothing due while nothing has changed. [Source: AD-12; AD-14; AD-24; D-1; FR-37] [Build step: 2a] [Area: demo-host]
- AR-92: The demo's release test tries, from outside and on every proxied path, to sign in as each account the image ships with its shipped password and to change its password; every attempt must be refused; it also checks on the host, read-only, that none of those passwords changed. A scheduled CI job calls the demo from outside, signs in with `sign-in.json`, reads the status call, the four task checks and the decision list, and alerts the owner when the demo does not answer, a task check row is a mismatch, the open-decision count differs from `expected/` while nothing is due, or the saved copy is over 36 hours old. [Source: AD-24; FR-38; simplifications §5] [Build step: 2a] [Area: demo-host]
- AR-93: Demo capacity: a 4 GB server (the container held 1.95 GB idle; the product reached 2.3 GB under load); 10 visitors at once, some opening a dashboard, stay within the 8 license units and 4 GB, and an eleventh still gets Sam's screen. The test of 10 and 30 dashboard sessions through the proxy records whether sessions from the proxy's one address share a unit and how long a unit stays held. Server size, provider and price wait for the owner's approval when the demo story starts; the daily install hour is named in the release procedure. [Source: FR-38; E-5; handoff §6; spine §Deferred, §Confirm] [Build step: 2a] [Area: demo-host]

#### MCP server

- AR-94: The MCP server is a Node package in `mcp/` over stdio, new code built directly on `@modelcontextprotocol/server` 2.4.0; it uses and changes none of the owner's existing MCP servers (not `@iris-mcp/shared`). Six tools, each wrapping one contract call (today's decisions; one decision with options, reasons and numbers; the next lot to pack; supplier on-time figures; the storm warning; Approve, which carries the amount), with no rule and no wording of its own. It signs in with the platform's token call using the account in its configuration, sends `X-OcuDocket-Channel: mcp`, and signs in again once on a 401. It is not in the install or the IPM package and has no container; it runs on a person's machine with Node.js. The canned request is one script in `mcp/` that the automated test also runs, with no model and no key. [Source: AD-25; FR-42 to FR-44; PRD addendum §5.1, §6] [Build step: mcp] [Area: MCP]

#### CI, tests and expected answers

- AR-95: Test tiers: tier 1 (no instance: rules core with `unittest`, generators, component tests; every story, seconds); tier 2 (an instance, no issue flow: adapter, executor and journal, API reads, cross-route checks; stories touching them; a test of a rule never starts an instance, tier 2 applies a plan through the executor directly); tier 3 (instance and issue flow: one Approve per decision kind, one Confirm per job; on merge); browser (Playwright in Chromium, by area; on merge); install (bare container; on merge). Each requirement has an automated test of its main consequence, naming a state, not its sentence, except Fixed wording. Tested in full: the reference figures, each action with its all-or-nothing rule, the README's install, and the guide's route including from a used list and across a restore with a browser open. A test needing a clean state starts from a restore (about 7 s). [Source: AD-22; S-1] [Build step: 0] [Area: CI/test]
- AR-96: `ci/stack.sh` is the only way a lane or test starts a stack and caps how many start at once on one machine; each lane has its own instance; the compose project is named after the worktree and the wrapper picks a free port; no machine-wide lock; fixed test ports stay below the ephemeral range. The README's install is the one exception. CI runner choice (hosted or self-hosted, how many) is deferred until the skeleton's CI jobs have run times. [Source: AD-23; spine §Deferred] [Build step: 0] [Area: CI/test]
- AR-97: Install tier on every merge: the README's install from the release tree, word for word, timed on x64 Linux; the IPM install from a local artifact on a clean container (must pass on every merge by the end of 2a); the IPM install on an instance holding other data, which must stop; the IPM install on an instance holding the dataset without the bill of materials, which must succeed with every figure agreeing; a restore; a restore and a capture whose copy fails. The Docker and IPM install jobs end with the same check: sign in, read the status call and, once present, one task figure and the open-decision count, compared with `expected/`. From the first story CI assembles the release tree. [Source: AD-17; AD-18; AD-22; P-1; simplifications §5] [Build step: 0] [Area: CI/test]
- AR-98: CI static checks: the AD-1 scan (imports, class references, SQL writes), the clock-read check, the step-name scan, the generators' drift checks, and a signature test that pins the skeleton's seams. [Source: AD-1; AD-3; AD-18; AD-23] [Build step: 0] [Area: CI/test]
- AR-99: Expected answers live only under `expected/` (one file per dataset, as-of date and owner), for the snapshot date and the Monday date; tests, the README check and the task checks read them, and nothing else states an expected figure. A check reads the files of loaded plug-ins only. A KPI's definition text lives in the catalog and the README check compares the README with it. Three checks: (a) the rules core reproduces the PRD addendum's frozen figures; (b) every quantity both a cube and the rules core compute agrees on a live instance; (c) the second dataset's figures match its reviewed files. [Source: AD-21; PRD addendum §1] [Build step: 0, 1] [Area: CI/test]
- AR-100: Hand checks at the rehearsal: Safari on a Mac and on an iPad, Firefox, and text at 200% on one view; the clean-machine rehearsal on macOS and on Linux; the README names what the install was tested on and says Windows through WSL 2 is not tested. [Source: AD-22; FR-32; P-4; S-21] [Build step: release] [Area: CI/test]
- AR-101: The install, Sam's screen, the four tasks, the tests and the canned request run with no AI model and no API key; the tests run with none configured. [Source: PRD §5; handoff §2] [Build step: 0] [Area: CI/test]
- AR-102: Every item in the spine's "Confirm on a running instance" table is checked by the story named there (most by the skeleton), and its result is added to the architecture addendum; stories never append as-built detail to the spine. [Source: spine §Confirm; AD-26] [Build step: 0 (most), 1, 2a] [Area: docs]

#### Planned lanes: second dataset and back-test

- AR-103: Second dataset (lane `second-dataset`, opens when 2a has merged and the bonus is defined; no story starts before): a generator in `python/ocudocket_tools/`, run inside the instance in Embedded Python, writes a whole dataset in the supplied layout from a seed and a snapshot date; one generated dataset is in the repository, installs with one setting, passes the row-count checks and shows a decision list; its figures are compared with its `expected/` files, reviewed once by a person; each of the five kinds lists a decision or states its own no-decision reason on it, and no call answers 500; the README has one line to make another from a different seed [AMENDED 2026-12-13, owner (via the Contest Planner), reversing U-238: the full FR-39 scope is restored; the reviewed expected answers and the figure comparison for the second dataset are delivered fix-forward by Story 21.5; U-242, U-243 and DW-705 stand]. [Source: S-7; FR-39; AD-21; spine §Deferred] [Build step: second-dataset] [Area: data]
- AR-104: The published back-test (lane `back-test`) of the arrival estimate on the 1,667 delivered shipments lives in `python/ocudocket_tools/` and reproduces the PRD addendum's table (ship date plus 3 days: mean absolute error 1.43 days). [Source: FR-40; PRD addendum §1.2] [Build step: back-test] [Area: data]

#### README and public text

- AR-105: `README.md` is assembled by the release from `docs/readme/` files (one per area or kind); it has a TL;DR identical with the listing, step-by-step install that an automated test runs word for word, and the mandatory bonus table. It says plainly there is no Undo; quotes and links DPI-I-772; names what the install was tested on; gives `docker compose up -d` and the default address for a machine with no bash; gives the steps to connect an MCP client; notes what changes on an install set to a later date; never says "every KPI" (use "the KPIs of the contest's tasks"); and uses "the main number of every decision opens the rows behind it". [Source: AD-2; handoff §1; simplifications §5 conditions; upstream-changes §3; PRD §6.3] [Build step: release] [Area: docs]
- AR-106: Public-text rules for every committed file: no product source quoted; no other entrant named; OcuDocket never said to contain a model; the MCP server never called the first ("we found none as of November 28, 2026"); the image's accounts never called blocked; what OcuDocket leaves untouched is stated no more strongly than "the product's core package is never changed"; no detail of the security weaknesses behind AD-16. [Source: PRD §6.3; upstream-changes §3; addendum E-64, E-65] [Build step: all] [Area: docs]

### UX Design Requirements

These come from the UX design contract: DESIGN.md (visual identity and tokens) and EXPERIENCE.md (structure, behavior, states, accessibility, journeys). S-numbers are EXPERIENCE's section numbers. The key-screen mockups in the UX folder draw many of them.

#### Tokens & theming

UX-DR1: Build a token generator that emits the screen's color, typography, spacing and radius tokens from the `DESIGN.md` front matter before every build. It must accept 6- and 8-digit hex, px and em values, fail the build when the generated output and the front matter drift, and never commit its output. Component entries in the front matter are reference only and are not generated. [Source: DESIGN intro "What is built from this document"; DESIGN Open items > For the architecture 1; AD-18] [Build step: 0] [Screen/area: shared]

UX-DR2: Implement the 24 mode color tokens with their `-dark` twins exactly as the front matter gives them: canvas, surface, sunken, header, line, line-strong, ink, ink-muted, action, action-hover, on-action, action-ink, action-soft, highlight, focus, orange, orange-ink, success-ink, success-soft, warning-ink, warning-soft, neutral-soft, scrim (#10284066 / #050D15B3), shadow (#1028403D / #00000080). Every color on the screen comes from a token, and no hex value is hard-coded in a component. [Source: DESIGN front matter colors; DESIGN §Colors; DESIGN Do's and Don'ts] [Build step: 0] [Screen/area: shared]

UX-DR3: Brand colors: `brand-orange` (#E04B2D, the same in both modes) colors only "Docket" in the wordmark. `brand-navy`, `brand-teal` and `brand-offwhite` are reference values only and must not appear anywhere in the interface. [Source: DESIGN §Colors Rules "Brand colors"; DESIGN Do's and Don'ts] [Build step: 0] [Screen/area: shared]

UX-DR4: Light and dark themes: the screen follows the device's `prefers-color-scheme` and has no theme control. The old stylesheet's `.theme-control` must not be built; `data-theme` exists only for the mockups. Both modes ship, light is the main mode, and every component and every state is checked in both. [Source: DESIGN §Family, voice, color modes; EXPERIENCE §Foundation "Color modes"; EXPERIENCE §State Patterns "Color mode"; STYLESHEET "READ THIS FIRST"] [Build step: 0] [Screen/area: shared]

UX-DR5: Color meaning rules: teal (action, action-hover, action-ink, action-soft, highlight, focus) marks only what can be pressed, what is in progress or just changed, and the guide's current step and "Next step" pill, never a heading, figure or decoration. Orange-red (orange, orange-ink) marks only a deadline that is today, never an error, warning, money, the recommended option, a pill or emphasis. The palette has no red: a failure or refusal uses the warning pair plus a triangle and a sentence, and every quiet-state color comes with its word. [Source: DESIGN §Colors Rules; EXPERIENCE §Interaction Primitives "What can be pressed"] [Build step: 0] [Screen/area: shared]

UX-DR6: Implement the 10 typography tokens: wordmark (Montserrat 24/32 700), display-lg (Montserrat 32/40 700), display (Montserrat 24/32 700), figure-lg (Inter 40/48 600), figure (Inter 24/32 600), title (Inter 20/28 600), body-strong (Inter 18/26 600), body (Inter 18/26 400), label (Inter 16/20 600) and code (system monospace 18/26 400). The three Montserrat tokens and figure-lg carry letter-spacing -0.01em. [Source: DESIGN front matter typography; DESIGN §Typography table] [Build step: 0] [Screen/area: shared]

UX-DR7: Bundle exactly three font files with their license texts: Inter Regular, Inter SemiBold and Montserrat Bold (no ExtraBold). Never load fonts from a network, use the fallback stacks given for Inter, Montserrat and monospace, and preload Montserrat Bold so the wordmark never renders in a fallback face. [Source: DESIGN §Typography; DESIGN §The logo "wordmark"; DESIGN Open items > For the architecture 3] [Build step: 0] [Screen/area: shared]

UX-DR8: Typography rules: sentences and figures are at least 18 px, and short labels and pills are 16 px (`label` never sets a sentence). A sentence is one string in one weight with no bold figure inside it. A figure that must stand out is its own field, in body-strong or the component's figure token, placed before its sentence. Text is sentence case with no all-caps words, and secondary text is body in ink-muted. [Source: DESIGN §Typography bullets; EXPERIENCE §Voice and Tone Rules] [Build step: 0] [Screen/area: shared]

UX-DR9: Use tabular numerals only for figures (money, counts, shares, dates and times in columns and readouts), never in running text. Right-align money and counts in columns. Links are always underlined with a solid line in action-ink, and nothing else is underlined. [Source: DESIGN §Typography bullets] [Build step: 0] [Screen/area: shared]

UX-DR10: Build all sizes in rem so they follow the browser's text size, treating each token's px value as its size at 16 px root. Every height given for a bar, row, pill or control is a minimum (min-height), so larger text is never clipped. [Source: DESIGN §Typography "Sizes follow the browser's text size"; DESIGN Open items > For the architecture 2] [Build step: 0] [Screen/area: shared]

UX-DR11: Spacing scale tokens on a base of 4: 2, 4, 6, 8, 10, 12, 16, 20, 24, 28, 32 and 36 px, where 2, 6 and 10 are optical steps. [Source: DESIGN front matter spacing; DESIGN §Layout & Spacing "Scale"] [Build step: 0] [Screen/area: shared]

UX-DR12: Region and column tokens: gutter 24, section-gap 36, view-gap 20, content-max 1120, header-height 64, row-height 48, row-min-height 68, entry-height 56, note-column 348, deadline-column 264, money-column 144, kind-column 116, dialog-width 600. [Source: DESIGN front matter spacing "Regions and columns"] [Build step: 0] [Screen/area: shared]

UX-DR13: Control, icon and border tokens: touch-min 44, control-lg 48, mark 36, icon-sm 18, icon-md 20, icon-lg 24. Border widths are hairline 1 (dividers and containers), control-border 1.5 (buttons, task-way, view-entry, fields, segments), emphasis-border 2 (selected or chosen option, discs, radios), note-edge 3 and state-bar 4 (today bar, notice edge). The focus ring is 3 wide at a 2 offset. [Source: DESIGN front matter spacing; DESIGN §Shapes "Border widths"] [Build step: 0] [Screen/area: shared]

UX-DR14: Radius tokens and their uses. sm 6: assumption-note, result-notice, progress-line, kpi-definition, raw text, changed highlight. md 8: buttons, task-way, view-entry, fields, segments. lg 12: containers, panels, option-block, todo-strip, KPI grid. xl 16: the large-amount-step box. full: pills, guide switch, progress track, discs, radios. Buttons are always rectangles, never pills, and rows inside a container have square corners because the container clips them. [Source: DESIGN front matter rounded; DESIGN §Shapes] [Build step: 0] [Screen/area: shared]

UX-DR15: Keep the screen flat. Depth comes from three tones (canvas is the screen, surface holds content, sunken holds what stands apart) and from lines (line divides, line-strong bounds a control). Only `large-amount-step` has a shadow and a scrim. Hover and press change only the fill (action-soft or action-hover), with no lift, glow, blur or gradient, and the sticky header has a bottom line and no shadow. [Source: DESIGN §Elevation & Depth] [Build step: 0] [Screen/area: shared]

UX-DR16: Only two things animate. The progress-line spinner turns once per 1 s and its 42% bar segment travels the track once per 1.6 s. The changed-figure highlight fill fades to none over 2 s with ease-out. Under `prefers-reduced-motion`, the spinner and bar stand still, the highlight shows no fill and no fade (pill only), and scroll-into-view jumps instead of animating; nothing else moves (no hover lift, shimmer, layout motion or celebration). [Source: DESIGN §Motion; EXPERIENCE §Interaction Primitives "What moves"] [Build step: 0] [Screen/area: shared]

UX-DR17: Icons: one Lucide outline set (24-unit grid, 2 px stroke, round caps and joins), inlined in the page and drawn in currentColor. The set is limited to clock, check, triangle-alert, loader-circle, info, chevron-right, chevron-left and external-link. [Source: DESIGN §Icons; DESIGN Open items > For the architecture 3] [Build step: 0] [Screen/area: shared]

UX-DR18: Logo mark: show the eye alone with no navy square and no radius, `OcuDocket-Mark-light.png` in light mode and `OcuDocket-Mark-dark.png` in dark mode. It is 36 px high, about 56 wide, never smaller, and its image alt text is empty. Keep clear space of at least 20 px left and right and 12 px above and below. Never recolor, crop, stretch, rotate, outline or animate it, and never show the full logo or the tagline on screen. [Source: DESIGN §The logo; DESIGN Do's and Don'ts] [Build step: 0] [Screen/area: shared]

UX-DR19: Wordmark: typeset "OcuDocket" in the `wordmark` token, "Ocu" in ink and "Docket" in brand-orange in both modes, with no space between the two parts so a screen reader reads one word. No other words may be set in the wordmark's two tones. [Source: DESIGN §The logo "wordmark", "home link", "Misuse"] [Build step: 0] [Screen/area: shared]

UX-DR20: Browser chrome assets: the page links `apple-touch-icon.png` (180) and the favicons (`favicon.ico` 16/32/48, `favicon-32.png`, `favicon-16.png`) itself, because there is no web app manifest. The tab title is the name followed by the tagline "Decision list for Supply Chain Orchestrator". `favicon.ico` must be rebuilt from the two favicon PNGs because two of its frames carry faulty mask data, and the instance serves all of these files. [Source: DESIGN §The logo file table; DESIGN Open items > For the architecture 4, 5; EXPERIENCE §Foundation "Visual identity"] [Build step: 0] [Screen/area: shared]

#### Shared components

UX-DR21: Mockup hygiene: build from the two documents, not from `mockups/ocudocket.css`. The following must not be built: theme control, header date switch, Undo and the "undone" entry, the "Your choice" pill, checkboxes or selection in a job, paging ("Show 25 more", "Show older entries"), the pinned guide line, "More to try" in the finish, the busy banner, the upright layout under 1024 with `data-label` cells, the assistant link, the reset countdown and reset offer, dotted underlines and bold figures in sentences, a "Next step" marker before buttons or links, a disabled button-secondary, "Updating…" in a KPI tile, "At the last reset" in task checks, a large-amount step for Settings, and per-feed rows or a "stale" pill in the health view. [Source: STYLESHEET "READ THIS FIRST"; DESIGN intro "The mockups"] [Build step: —] [Screen/area: shared]

UX-DR22: `status-pill`: a borderless full-radius pill, at least 28 high, with its word in `label` and an optional icon-sm before the word. It is never a control and never uses orange. Five tones: neutral (neutral-soft/ink: Job, List, Cautious option, Leave as is, Changed, Left out, recorded, "Changed since the last reset"); recommended (ink/surface: Recommended option); success (success-soft/success-ink, some with a check: Done, Chosen, chased, confirmed, "Matches the README"); warning with a triangle (warning-soft/warning-ink: Warning, Not done, Failed, stale, "Differs from the README"); guide (action/on-action: Next step). [Source: DESIGN §Marks, controls and sign-in, tones table; EXPERIENCE §Frame and controls `status-pill`] [Build step: 0] [Screen/area: shared]

UX-DR23: `button-primary`: a native button with action fill and border (1.5), an on-action label in body-strong, radius md, at least 44 high and 20 px side padding. States: hover and press (action-hover); large (48 high, 28 padding: Approve, both large-amount-step buttons, sign-in buttons); focused; replaced by a progress-line; unavailable (neutral-soft fill, muted label, reason in words beside it), which is used only by "Change to {n} days". Labels are verbs: Approve, Agree…, Open it, Sign in (local), Enter the demo, Run the example, Change to {n} days. [Source: DESIGN §Marks, controls and sign-in `button-primary`; EXPERIENCE §Frame and controls `button-primary`] [Build step: 0] [Screen/area: shared]

UX-DR24: `button-secondary`: an outlined rectangle with the same size, radius and type as button-primary. Neutral tone (default): line-strong border, ink label, no fill. Action tone (`button-secondary-action`, Confirm only): action border, action-ink label, surface fill. Hover is action-soft, and large matches button-primary-large. It has no disabled state. Used for Hide guide, Go back, Run again, Try again, Close, Copy the address, Copy the command, Sign in (demo) and Confirm; where two buttons sit together, the one that changes nothing comes first in reading order. [Source: DESIGN §Marks, controls and sign-in `button-secondary`; EXPERIENCE §Frame and controls `button-secondary`; STYLESHEET gone list] [Build step: 0] [Screen/area: shared]

UX-DR25: `figure-link` (the link style): action-ink, body-strong, solid underline with a 3 px offset, and an optional icon-md with a 4 px gap. Standing alone it has a touch target at least 44 high; inside a sentence it keeps its line height. Every other link uses this style (back-link, links in notices, the skip link, and the KPI "Definition" link at `label` size). As the link to the rows behind a figure it is named for what it opens ("See the lines", "See the lots", "See the shipments", and in order short parts "See supply against need by week"), toggles to "Hide the …", and has the states closed and open. [Source: DESIGN §Marks, controls and sign-in `figure-link`; EXPERIENCE §An opened decision `figure-link`] [Build step: 0] [Screen/area: shared]

UX-DR26: `back-link`: the link style with a chevron-left before its words. It is the first element of every view, pulled 6 px up and left so its chevron aligns with the title edge. It reads "Decision list" for views opened from home and "Decision log" for a decision opened from its log-entry, and returns to that place as the reader left it. It still works while an action runs; the action continues and its result shows on the home view. [Source: DESIGN §Marks, controls and sign-in `back-link`; EXPERIENCE §Frame and controls `back-link`] [Build step: 0] [Screen/area: shared]

UX-DR27: `progress-line`: a sunken box with a line border and radius sm. It holds a loader-circle spinner in action-ink, one body-strong line saying what is being done with its count, and under it an action-soft track with a traveling action bar. It never fills and never shows a percentage. It appears within 1 s of a press in the place of the button, and it changes its words once after 10 s (for decisions, "Still working. This can take up to a minute."). It also stands where awaited content will be for a wait no button started, for example "Loading the decision list…". [Source: DESIGN §After an action `progress-line`; EXPERIENCE §Asking, progress and results; EXPERIENCE §State Patterns intro] [Build step: 0] [Screen/area: shared] [AMENDED 2026-12-16, Story 30.18, newcomer finding B7]

UX-DR28: `result-notice`: a band with a 4 px left edge, an icon-lg, an optional lead word in body-strong, then body sentences and links in the link style. It has a success tone (success-soft, success-ink, check; lead "Done" or "Recorded") and a warning tone (`result-notice-warning`: warning-soft, warning-ink, triangle). It is announced to assistive technology without taking focus. It stays until the next action starts, a reset or a reload, and never leaves on a timer. Its links are "See it in the decision log" first, then "See the pack list" where there is one. [Source: DESIGN §After an action `result-notice`; EXPERIENCE §Asking, progress and results; EXPERIENCE §Accessibility Floor "Announcements"] [Build step: 0] [Screen/area: shared]

UX-DR29: The failure notice is one pattern for everything that could not be loaded or done. It is a warning-tone result-notice with no lead word, the sentence "OcuDocket could not load or do that." and a button-secondary "Try again" under it. After a press that got no answer it adds "The decision log shows whether your action was applied." and the link "Open the decision log". "Try again" reloads what the notice stands for and never repeats an Approve, Confirm or settings change. The notice stands where the missing content or pressed button would be (under the header on a failed first load), is not a banner, and is not held to one line. [Source: DESIGN §After an action "The failure notice"; EXPERIENCE §Asking, progress and results "The two messages"; EXPERIENCE §Voice and Tone "A failure has one notice"] [Build step: 0] [Screen/area: shared]

UX-DR30: The refusal message has one wording for every refused press: lead "Not applied." then "Something changed before your press arrived, so your press changed nothing. This screen is up to date now." It covers presses on something approved, confirmed, failed, gone or changed elsewhere, or an amount that no longer holds. After a refused Approve, the home view reloads with the notice above decision-count. After a refused Confirm or Settings change, the notice stands where the button was (or where the row was, if the job left the strip), and the row or panel shows as it now stands. [Source: EXPERIENCE §Asking, progress and results "The two messages", placement table] [Build step: 2a] [Screen/area: shared]

UX-DR31: Progress and notice placement. The progress-line replaces the button that started the action, at the width of the block that held it; the notice then takes the progress-line's place, and after a failure the notice stands where the button was. A failed Approve or Confirm does not get its button back. By holder: option-block (action row, but a successful or refused Approve shows the notice above decision-count); job-row (the progress-line takes the whole action line, and the notice stands above the restored action line, or alone in the strip in the row's place if the job left the strip); settings-panel (the changed row); sign-in and task-check (the pressed button's place). [Source: DESIGN §After an action "Where progress-line and result-notice stand"] [Build step: 0] [Screen/area: shared]

UX-DR32: The changed-figure highlight is shared behavior, not tied to one screen. A figure moved by the reader's own action gets a `highlight` fill (radius sm, extending 6 px horizontally and 2 px vertically without moving the text) that fades over 2 s, plus a neutral "Changed" pill after the figure or its unit words, wrapping to the next line if needed. The pill stays until the next action or for 10 s, whichever is later. It applies to the KPI figures that the action response lists as moved (AD-4) and to decision-count after the reader's own Approve; never to figures moved by someone else, and never inside a notice. With reduced motion only the pill shows. [Source: DESIGN §After an action "The changed-figure highlight"; EXPERIENCE §The changed-figure highlight] [Build step: 1] [Screen/area: shared (home, KPIs)]

UX-DR33: `large-amount-step`: a native `<dialog>` over a scrim backdrop, holding a centered surface box 600 wide with radius xl and the one shadow (offset-y 12, blur 32), padded 24/28. It holds the status-pill(s), the option or job name in title, the amount in figure-lg, the muted line "Amounts of {setting value} or more ask first.", then large "Go back" (button-secondary) and the large agree button (button-primary), 12 apart. It opens only from Approve or Confirm when the amount is at or above the Large amount setting: never for leave-as-is, below the threshold, short today, chasing or Settings, never stacked and never on its own. [Source: DESIGN §Opened decision `large-amount-step`; EXPERIENCE §Asking, progress and results] [Build step: 2a] [Screen/area: shared (opened decision, job-row)]

UX-DR34: Large-amount step behavior. "Go back" or Escape closes it with no change and no log entry, and a click outside does nothing. The agree button closes it and starts the action. Focus moves into the dialog on open and back to the opening button on close, and live reloads pause while it is open. Agree labels: "Agree to cancel 172 lines worth $343,457.50" and "Agree to defer 172 lines worth $343,457.50" (order and move keep their form); "Agree to 14 days: saves $31,661.00" for a lower shipping-rule option; "Agree to remove $19,302.50" for the job. It never uses "Confirm", "OK" or "Cancel". [Source: EXPERIENCE §Asking, progress and results name/agree table; EXPERIENCE §Words that carry an action; EXPERIENCE §Where focus goes] [Build step: 2a] [Screen/area: shared] [AMENDED 2026-12-08, owner answer U-134: the engine's figures as the screen shows them] [AMENDED 2026-12-16, Story 30.18, newcomer finding B2]

UX-DR35: `assumption-note`: a sunken box with a line border, a 3 px line-strong left edge and radius sm, padded 12/16 and 348 wide. It holds the label "Assumption note" and one or two body sentences. It must stand directly beside the line it affects, in the note column of the same block and adjacent in reading order; never as a footnote, behind a tap, at the end of a view, or by marking a word. [Source: DESIGN §Opened decision `assumption-note`; DESIGN §Grids; EXPERIENCE §An opened decision `assumption-note`] [Build step: 2a] [Screen/area: shared (decision, job, warning)]

UX-DR36: `figure-rows`: a real HTML table with header cells in a container. Above it sits a muted line "Data as of {date}", then a canvas head row of label headings; rows are in body, with money and counts right-aligned. The total row comes first, in body-strong under a line-strong rule. Every row shows (no paging), rows hold no controls, and a row's own note takes a row directly under it at note-column width. A row left out by rule stands last, outside the total, with a "Left out" pill after its first cell's words and its note under it. A share shows its two counts side by side in figure, each under its label. The table opens in place, with "Loading…" or the failure notice as its in-place states. [Source: DESIGN §Opened decision `figure-rows`; EXPERIENCE §An opened decision `figure-rows`; EXPERIENCE §The sign-in (S1) and in-place content (S20)] [Build step: 2a] [Screen/area: shared (decision, job)]

UX-DR37: `banner`: a full-width band with a line below, an icon-lg and one body sentence, worded to fit on one line at 1024. Neutral tone: neutral-soft with a muted info icon. Warning tone (`banner-warning`): warning-soft with a warning-ink triangle and an optional lead word in warning-ink body-strong. A closable banner ends with a right-aligned button-secondary "Close". Only one banner shows at a time, and it pushes the page down rather than covering it. [Source: DESIGN §Header and guide `banner`; EXPERIENCE §Frame and controls `banner`] [Build step: 0] [Screen/area: shared (frame)]

UX-DR38: "Next step" marker: a guide-tone status-pill reading "Next step", placed 8 px before the title of the guide's named item on its home-view row (a decision-row at the start of line one, or a job-row after the kind pill). It shows only while one of guide steps 1 to 3 is current and the guide is on, never inside an open view and never before a button or link. On "Stop buying parts that are already covered" the title wraps, and the row grows from 93 to 121. [Source: DESIGN §Header and guide "The Next step marker"; EXPERIENCE §Mechanics "The Next step marker"] [Build step: 2a] [Screen/area: home]

UX-DR39: Empty-state pattern: one body sentence in ink-muted inside the container it belongs to, with no illustration and no icon. It is used for Today with nothing due, the empty log, and the health view with no attempts or errors. [Source: DESIGN §Views, laptop width, long text and empty states] [Build step: 0] [Screen/area: shared]

UX-DR40: Clock-time field pattern: a clock time is always its own field, with its label on one line and the date and time on the next, never inside a sentence. Use one format: long date with year, 12-hour time, and the zone short name in the browser's zone, as in "Wednesday, November 25, 2026, 5:00 AM EST". The only exception is the "List starts fresh" time, which shows the time and zone alone. A field wraps in narrow columns and is never squeezed into a fixed width. [Source: DESIGN §Typography "A clock time shows its date"; EXPERIENCE §Number, date and time formats] [Build step: 0] [Screen/area: shared]

#### Screens/views

##### Frame and shell (S2, S3)

UX-DR41: Frame layout, top to bottom: `app-header` (sticky at the top of the window on every view), the banner slot, `guide-strip` (scrolls with the page, only while the guide is on), then the main column with 24 px above and 32 px below. Regions are divided by 1 px lines, not gutters, and the header, guide strip and main column share the 24 px gutter. [Source: DESIGN §Layout & Spacing "Regions"; EXPERIENCE §How the one screen is organized] [Build step: 0] [Screen/area: frame]

UX-DR42: `app-header`: header background with a line below, one row 64 high and 24 px side padding. Left side: the home link (mark and wordmark, 10 px gap), a 36-high divider, and the as-of readout ("Data as of" label over the full date with year, in body-strong; text, not a control). Right side: the Guide switch, a divider, `demo-reset-info` on the demo only, and "Sign out". Gaps are 20 and close to 16 before anything wraps; a wrapped header keeps 12 px bottom padding, hides nothing, and never moves the as-of date into a menu. [Source: DESIGN §Header and guide `app-header`; EXPERIENCE §Frame and controls `app-header`; EXPERIENCE §State Patterns "The as-of date"] [Build step: 0] [Screen/area: frame]

UX-DR43: Guide switch in the header: a native control showing its word "Guide", a 52×30 track with a 24 knob, and its state in words in body-strong muted ("On" or "Off"). On: action track, knob at the right. Off: line-strong track, knob at the left. It shares one state with "Hide guide" in the strip and is present on every install. [Source: DESIGN §Header and guide `app-header`; EXPERIENCE §The switch that hides the guide] [Build step: 0] [Screen/area: frame]

UX-DR44: Home link: the mark and wordmark form one link with the accessible name "OcuDocket, home"; pressing it opens the home view scrolled to the top. Both show immediately in their own face. [Source: EXPERIENCE §Frame and controls, header parts table; DESIGN §The logo "home link"] [Build step: 0] [Screen/area: frame]

UX-DR45: "Sign out": a standalone link last in the header on every install, at the body size with a touch target at least 44 high. A press ends this tab's sign-in at once with no confirmation and shows the sign-in with the success notice "You signed out.". [Source: DESIGN §Header and guide `app-header`; EXPERIENCE §Frame and controls header parts; EXPERIENCE §State Patterns "Signed out"] [Build step: 0] [Screen/area: frame]

UX-DR46: `demo-reset-info` (demo only): a text-only readout styled like the as-of readout. It shows the label "List starts fresh" over the server-given time with its zone and no date (for example "10:19 AM EST"), or "Not due" while nothing has changed since the list was last fresh. It has no icon, no countdown and no color change as the time nears, the time moves later with each change (capped at 30 minutes after the first), and it is absent on local installs. [Source: DESIGN §Header and guide `demo-reset-info`; EXPERIENCE §Frame and controls `demo-reset-info`; EXPERIENCE §State Patterns "The next reset"] [Build step: 0] [Screen/area: frame]

UX-DR47: Banner slot messages, where a lower number wins. (1) Warning tone, lead "Changes stopped." then "An action could not be completed or put back. A reset starts changes again.", with no Close, shown while changes are stopped. (2) Neutral: "The list has started fresh. Earlier decisions and the decision log are cleared.", with no Close, shown once in a tab that had the screen open across one or more resets (never on a tab's first open) and cleared at the reader's next change. (3) Neutral: "That page is not available now. This is the decision list.", with Close. No banner warns before a reset or reports changes made elsewhere. [Source: EXPERIENCE §The banner slot (S3); DESIGN §Header and guide `banner`] [Build step: 0] [Screen/area: frame]

UX-DR48: View model: a view takes over the main column under the frame, one at a time; it is not a dialog, drawer or expanding row. It starts with a back-link and a display-lg title, with blocks 20 px apart, opens scrolled to the top, and moves focus to its title. Every view has its own address so that Back and reload work. Back-link and browser Back return home at the reader's previous scroll position; the home link returns home at the top. [Source: DESIGN §Views, laptop width, long text and empty states; EXPERIENCE §How the one screen is organized; EXPERIENCE §Interaction Primitives "Ways back"; EXPERIENCE §Where focus goes] [Build step: 0] [Screen/area: frame]

UX-DR49: Install-mode differences driven by one flag (demo or local). The demo has "Enter the demo" on sign-in, demo-reset-info in the header, "Demo visitor" as who decided, silent re-sign-in when a session ends, the full command in task check 2 (conditional), its own "nothing open" and "no decision left" wordings, and the dashboard password line. Local shows the README account line on sign-in, no reset line, the account's full name in the log, and a return to sign-in when the session ends. An IPM install behaves as local but has no reset. [Source: EXPERIENCE §Online Demo and Local Install] [Build step: 0] [Screen/area: shared]

##### Sign-in (S1)

UX-DR50: `sign-in` layout: a column centered on canvas holding one 440-wide container with 24 px padding. At the top are the mark (light or dark by mode) and the wordmark as in the header; below them the title "Sign in to OcuDocket" in display, a "Name" field and a "Password" field, then "Sign in", large and full width. A field is a label above a surface box with a 1.5 line-strong border, 48 high, radius md, 16 px padding and body text. The show-password control sits at the field's right end, as tall as the field, in the link style. [Source: DESIGN §Marks, controls and sign-in `sign-in`; EXPERIENCE §Frame and controls `sign-in`] [Build step: 0] [Screen/area: sign-in]

UX-DR51: Sign-in variants. Local: "Sign in" is the single button-primary, with the muted line "Use the account from the README." under it. Demo: "Enter the demo" (fixed) is a large full-width button-primary and the first control under the title, with the line "This is the shared online demo. One button signs you in as "Demo visitor"."; "Sign in" under the fields becomes a button-secondary, and the README line is hidden. [Source: DESIGN `sign-in` bullets; EXPERIENCE §The sign-in (S1) "Sign-in, online demo"] [Build step: 0] [Screen/area: sign-in]

UX-DR52: Sign-in states. Empty. Checking: progress-line "Signing in…" in the button's place. Wrong name or password: warning notice "That name or password is not right. Check the account in the README and try again." (first sentence only on the demo), with the name kept. No answer: the failure notice. Session ended (local): warning notice "Your session ended. Sign in again. Nothing was changed.", dropping the last sentence if an action was running. Signed out: success notice "You signed out.". The sign-in has no guide and no header controls, and a good sign-in opens the address originally requested (home by default). [Source: EXPERIENCE §The sign-in (S1) state table; DESIGN `sign-in` bullets] [Build step: 0] [Screen/area: sign-in]

UX-DR53: Session lifetime. A reload keeps the sign-in and the open view, while a new tab asks again (name and password locally, the one button on the demo). When a session ends, the demo signs in again silently and a local install returns to sign-in. Each tab has its own sign-in, and a sign-in takes no license unit. [Source: EXPERIENCE §Frame and controls "How long a sign-in holds"; EXPERIENCE §Responsive & Platform "More than one tab"] [Build step: 0] [Screen/area: sign-in]

##### Guide strip (S4)

UX-DR54: `guide-strip` layout: a sunken band with a line below, padded 12 vertically, and a region landmark named "Guide". It holds the introduction line ("You are Sam, a warehouse manager, on the morning of {as-of date}. These are the decisions your data needs from you.", two lines at 1024), then row one: the tag "Guide" in body-strong; "About 5 minutes" muted at every step; a line-strong rule; the "Next:" label muted with its words in body-strong (max 408 px, about 45 characters, 11 px above and below); "Open it" (button-primary) at steps 4 to 8 only; and "Hide guide" (button-secondary) at the far right. Then come the two parts, each a label over its steps. The strip must measure 271 high at step 1 and 245 at steps 2 to 8. [Source: DESIGN §Header and guide "The parts of guide-strip"; DESIGN §Measured at 1024; EXPERIENCE §What the guide strip holds] [Build step: 1] [Screen/area: guide]

UX-DR55: `guide-step`: a 26 px disc and the step's words, joined to the next step by an 8×2 line-strong dash, inside an ordered list with each step's state in words for screen readers. Upcoming: line-strong ring, number and words muted. Current (`guide-step-current`): action disc, number in on-action, words in body-strong. Done (`guide-step-done`): success-soft disc, success-ink ring, a check in place of the number, words muted. The labels of steps 4 to 8 are links (action-ink underline at the step's weight, with a touch target extended 9 px above and below) that open the same view as the button; the labels of steps 1 to 3 are not controls. [Source: DESIGN §Header and guide `guide-step`; EXPERIENCE §Mechanics "The step labels"] [Build step: 1] [Screen/area: guide]

UX-DR56: The eight steps. Part 1, "Try a decision · about 2 minutes": 1 "Open the largest decision", 2 "Read the recommended option", 3 "Approve it", 4 "Open the decision log". Part 2, "Check the four tasks · about 3 minutes": 5 "Supplier performance KPI", 6 "Next-expiring lot API", 7 "Humidity alerts", 8 "Warehouse dashboard". Each has the "Next" line, button and done condition from the table: for example, step 1 is done when a decision-detail or job rows are open, or Confirm is pressed on a closed job, which completes steps 1 and 2; step 6 is done when the example call has answered; and step 6's line becomes "Run the example." once the check is open. The current step is the first step not done. [Source: EXPERIENCE §The eight steps] [Build step: 1 (Part 2), 2a (Part 1)] [Screen/area: guide]

UX-DR57: The guide's named item comes from an ordered configuration list (AD-18), not from rule logic: (1) stop-buying, (2) short-today, order-short-parts, move-suppliers (build step 3), (3) remove-expired-stock, (4) chase-overdue-shipments (build step 3), (5) shipping-rule. Only items still open (approvable or confirmable) are named; settled, confirmed and failed items and the pack-first list are skipped. Step 1's "Next" line reads "Open the largest decision: Stop buying parts that are already covered." for place 1, and "Open the next decision: {title}." or "Open the next job: {title}." for later places. [Source: EXPERIENCE §The eight steps, order table] [Build step: 2a] [Screen/area: guide]

UX-DR58: Guide mechanics. Steps complete from real state seen in API answers, never from presses on guide controls, and the guide keeps nothing on the server. Part 1 runs in order, while Part 2 steps are independent and may complete before Part 1. A step latches done until "Run again" or the end of the browser session, and a reset does not clear it. The guide never approves, confirms, agrees, changes a selection or navigates on its own; its button only opens views ("Open it"), and there is no button at steps 1 to 3 or inside task check 2. [Source: EXPERIENCE §Mechanics] [Build step: 1] [Screen/area: guide]

UX-DR59: Other "Next" line states. While the dialog is open, an action is running, or after a failure, refusal or no answer, the line is unchanged. If the named item is no longer open, the line moves to the next item and the marker follows it. If nothing is open on the demo: "Everything has been decided." plus the field "List starts fresh" and the time, with "Open it" going to the first task check not yet done. If nothing is open on a local install: "Everything has been decided. The README says how to reset.". After a fresh list the guide stays on its step and the named item returns to stop-buying. While changes are stopped the line is unchanged and steps 2 and 3 wait. These two "nothing open" lines may wrap to two lines. [Source: EXPERIENCE §Other states of the "Next" line; EXPERIENCE §On the shared online demo] [Build step: 2a] [Screen/area: guide]

UX-DR60: Finish state (`guide-strip-finish`): shown when all eight steps are done, or when Part 2 is done and nothing is open. It replaces the intro line, the "Next" line and both parts. Row one holds "Guide", a success "Done" pill with a check, and button-secondary "Run again" (clears guide progress only, changes no data) and "Hide guide". Then, 8 px below, one body paragraph with: the "what was seen" sentence (decision, leave-as-is, job and no-figure variants, or "No decision was open to try on this visit. You checked the four tasks."); "The list has started fresh since then." where applicable; "Task checks: {n} of 4 match the README." or the other-data variant; "Every recommendation here comes from stated rules, with no AI model."; and "There is more under "Other views", below the decision list.". The state must measure 185 high at 1024. [Source: EXPERIENCE §The finish state; DESIGN "The parts of guide-strip" finish row] [Build step: 1] [Screen/area: guide]

UX-DR61: Hiding the guide. When off, the strip, intro line and marker disappear, the header reads "Guide Off", and all judge-only content goes with them: the four task-ways with their heading and the four task checks, so no contest wording remains. KPI tiles, definitions, the storm warning, Dashboards and demo-reset-info stay. The hidden flag persists in localStorage for that browser and address. Steps done, and what was approved or confirmed with its figures, persist in sessionStorage across reloads and end with the session. Steps keep tracking while the guide is hidden, and a reset clears nothing of the guide's. [Source: EXPERIENCE §The switch that hides the guide] [Build step: 1] [Screen/area: guide]

UX-DR62: The guide is on by default on every install (demo, Docker, IPM) and never shows on the sign-in. Part 2 arrives with build step 1 and Part 1 with 2a, and the route and wording are identical in every build state. [Source: EXPERIENCE §The Guide intro; EXPERIENCE §Surfaces S4; EXPERIENCE §Build-Step States "The guide"] [Build step: 1, 2a] [Screen/area: guide]

##### Home view (S5 to S10)

UX-DR63: Home view order in the main column: decision-count, the decision list, todo-strip ("To do and watch"), the "Warehouse KPIs" kpi-tile grid, the four task-ways (guide on only), and the view-entries ("Other views"). A section title sits 36 below the preceding section and 12 above its content. "To do and watch" sits below the list, never beside it, so the list keeps full width. [Source: DESIGN §Layout & Spacing "Regions"; EXPERIENCE §Surfaces, in the fixed order] [Build step: 0] [Screen/area: home]

UX-DR64: `decision-count`: the count in display-lg with, on the same baseline, the muted sentence "You decide everything. Nothing changes until you say so.", 20 px below. Wordings are "{n} decisions", "1 decision" and "No decisions"; it counts open decisions only, with failed decisions excluded. It updates without a reload after any action here or elsewhere, and takes the changed-figure highlight (`decision-count-changed`) after the reader's own Approve. [Source: DESIGN §Decision list `decision-count`; EXPERIENCE §The decision list `decision-count`] [Build step: 0 (shell), 2a (count)] [Screen/area: home]

UX-DR65: `deadline-group`: a canvas heading row, at least 48 high with a line below, on the decision-row grid. It shows the group name in body-strong ("Today", "This week" or "Later", fixed) and the column labels "Deadline" and "Money at risk" (the second right-aligned). "Today" always shows, with an icon-md clock: orange when something is due (`deadline-group-today`), muted when nothing is (`-today-empty`). With nothing due it shows the empty line "Nothing is due today. {n} decisions are due this week." (the second sentence is dropped if none is due this week). "This week" and "Later" are hidden when empty, and the client never sorts; the API's order is used. [Source: DESIGN §Decision list `deadline-group`; EXPERIENCE §The decision list `deadline-group`; EXPERIENCE §State Patterns "Nothing due today"] [Build step: 2a] [Screen/area: home]

UX-DR66: `decision-row`: one row of two text lines on the grid 1fr · 264 · 144 · 28 (chevron), padded 16/20/12. Line one: the title in title, the deadline short form in body on one line, and the money at risk in title, right-aligned. Line two: the label and the recommended option's short form in body, wrapping and never truncated. An action-ink chevron-right is centered across both lines. The whole row is one native target that opens the decision. States: hover (action-soft); due today (4 px orange left bar, deadline "Today, December 11" in orange-ink body-strong); with the marker; failed ("Failed" warning pill before the title, still opens, not counted). [Source: DESIGN §Decision list `decision-row`; DESIGN §Grids; EXPERIENCE §The decision list `decision-row`] [Build step: 2a] [Screen/area: home]

UX-DR67: Short forms of the recommended option shown on line two: "Pack first the orders that earn the most per unit of Candy Canes (12 ct): 131 lines ship, 8 wait"; "Cancel 172 purchase order lines"; "Order the full shortfall: $55,322.50"; "Move 12 lines: $8,233.00"; "Keep the 3-week rule". Each is a verb and its object, with the amount or counts appended only where the row's money at risk does not already give them. [Source: EXPERIENCE §The decision list short-form table] [Build step: 2a (stop-buying, shipping-rule), 3 (others)] [Screen/area: home] [AMENDED 2026-12-12, Story 32.3, U-208/U-206]

UX-DR68: Decision list content states. Fresh, full plan: "5 decisions", with 1 in Today and 4 in This week. Fresh, must-ship: "2 decisions", Today's empty line, and This week with stop-buying then shipping-rule. After an Approve: the notice above the count, the row gone, the count highlighted. No decision left: "No decisions", then locally "No decision is left. Everything on the list has been decided. The README says how to reset." (the last sentence is dropped with the guide hidden) and on the demo "No decision is left. Everything on the list has been decided. The list starts fresh by itself, at the time shown at the top of this screen.". [Source: EXPERIENCE §The decision count and the decision list (S5, S6)] [Build step: 2a, 3] [Screen/area: home]

##### "To do and watch" (S7, S21)

UX-DR69: `todo-strip`: the fixed section title "To do and watch" in display, then one container. Rows come in a fixed order: the "Remove expired stock" job, the pack-first list, the "Chase overdue shipments" job (build step 3), then warnings, live before recorded. Job and warning rows share a first column for the kind pill. The strip is always present below the list, and an error never takes its place. [Source: DESIGN §To do and watch `todo-strip`; EXPERIENCE §"To do and watch" `todo-strip`] [Build step: 2a] [Screen/area: home]

UX-DR70: `job-row`, closed. Line one on the grid kind 116 · 1fr · figures 372: a "Job" pill, the title in body-strong, and the figures (for example "7 lots · 3,325 units · $19,302.50"). Line two, the action line (at least 44 high): on the left an optional muted left-out sentence ("1 packaging lot is left out.") followed by a figure-link; on the right "Confirm" in button-secondary-action. Pressing the row or its link opens `figure-rows` in place under the action line, with no container of its own. [Source: DESIGN §To do and watch `job-row`; EXPERIENCE §"To do and watch" `job-row`] [Build step: 2a] [Screen/area: home]

UX-DR71: `job-row` states. Left out by rule. Risky action (the large-amount step). In progress (the progress-line fills the action line: "Removing 7 lots…" or "Marking 18 shipments as chased…"). Done (a notice in the row naming the job). Confirmed (a "confirmed" success pill in Confirm's place while the condition still holds). Left the strip (the notice alone, in the row's place, until the next action). Failed (a "Failed" pill in Confirm's place, a sentence in place of the figure-link, and the row no longer opens). Conflict (the refusal message in the row, with the row as it now stands). Changes stopped (no Confirm and nothing in its place). With the marker. [Source: DESIGN `job-row` bullets; EXPERIENCE §State Patterns "To do and watch"] [Build step: 2a] [Screen/area: home]

UX-DR72: Confirm rules. Confirm acts on the job's whole list whether its rows are open or not, and a large amount opens the large-amount step. Remove expired stock: 8 lots listed, the packaging lot left out by rule with its note "Packaging with an expiry date may be a data error."; after Confirm, expired stock goes 5,091 → 1,766 units, the job stays as "confirmed", and its figures and total read 0 lots, 0 units, $0.00. Chase overdue shipments: shipments carrying a short part come first and name the part; after Confirm, each is marked "chased" with its date and time everywhere, and the job leaves the strip. Done notices: "Done. You confirmed "Remove expired stock". Expired stock: 5,091 units → 1,766 units." and "Done. You confirmed "Chase overdue shipments". 18 shipments are marked as chased.". [Source: EXPERIENCE §"To do and watch" Confirm tables; EXPERIENCE §State Patterns "Done"] [Build step: 2a, 3 (chase)] [Screen/area: home]

UX-DR73: Pack-first list row: drawn as a job-row with a "List" pill in place of the kind pill, the title "Pack these lots first this week", figures ("5 lots · 4,457 units · $28,178.00"), the muted sentence "This week's need is expected to use 308 of these units.", and "See the lots". It has no Confirm and nothing in its place, and only the states closed and open. With no lot to pack, the figures read "0 lots", the row stays, and the sentence is hidden. [Source: DESIGN `job-row` "The pack-first list"; EXPERIENCE §State Patterns "The pack-first list"] [Build step: 2a] [Screen/area: home]

UX-DR74: `warning-row`: no button and no chevron, on the grid kind · 1fr · note 348. The first column holds a "Warning" pill with a triangle and, under it, a "recorded" pill for the recorded sample. The title row says "Storm warning: high humidity for {n} hours, up to {value}%." in body-strong. Under it, in order: the field "Starts" over the date and time; with soft-goods, "16,823 units of Cookies and Candy worth $91,446.00 are exposed." and "Cookies: 12,783 units, $67,451.00. Candy: 4,040 units, $23,995.00."; then the muted source field ("Weather source", or "Recorded sample" with "Recorded", over the date and time). The note column holds the assumption note "The forecast is for outdoor air. The data has no reading from inside the warehouse.". [Source: DESIGN §To do and watch `warning-row`; EXPERIENCE §State Patterns "Storm warning, live; recorded"] [Build step: 2a, soft-goods] [Screen/area: home]

UX-DR75: `warning-row` states. Live: real times; it appears without a reload and leaves when the humid period passes or the forecast drops it, and does not return before a reset if it comes back with the same start. Recorded: never leaves and never says "today", "tomorrow" or "now". Both at once. Failed: a "Failed" pill under the other pills and "This warning could not be made ready." under the title, staying until a reset. Weather source unreachable: the row is unchanged. No humid period: no live row and no placeholder. Before soft-goods: no soft-goods figure. [Source: EXPERIENCE §"To do and watch" `warning-row`; EXPERIENCE §State Patterns rows] [Build step: 2a, soft-goods] [Screen/area: home]

##### Warehouse KPIs (S8, S22)

UX-DR76: KPI grid: one container (surface, line between cells, radius lg) of three equal columns under the heading "Warehouse KPIs". The on-time tile spans two columns, and the last tile in a row, like the last tile of the grid, widens to the row's end, so no cell is ever empty with 7 tiles (build step 1) or 8 (2a). A row is as tall as its tallest tile. Order follows the record mock, with shippable stock after expired stock, and the value on order for covered parts has no tile. [Source: DESIGN §Grids "kpi-tile grid"; EXPERIENCE §KPIs and the four tasks `kpi-tile`] [Build step: 1, 2a] [Screen/area: home]

UX-DR77: `kpi-tile` content: the name muted; the value in figure with its unit words in body on the same line; then, muted, whichever applies (a one-line definition on late sales orders and on-time share, the setting line, or the humidity peak and source fields); and the "Definition" link at label size at the bottom. Multi-value tiles use rows (name, value, count). There is never a chart, gauge or trend mark, and date-and-time fields wrap, growing the row. [Source: DESIGN §KPIs, tasks and entries `kpi-tile` bullets] [Build step: 1] [Screen/area: home]

UX-DR78: `kpi-tile` states. Loading: one progress-line in place of the whole grid. Figure. Changed (`kpi-tile-changed`): the highlight and "Changed" pill, which takes the next line when needed. Definition open: the kpi-definition inside the tile under its link, growing the row. Failed: the failure notice in place of the grid. Figures update without a reload after an action. [Source: DESIGN `kpi-tile` bullets; EXPERIENCE §KPIs `kpi-tile`; EXPERIENCE §State Patterns "A view cannot load"] [Build step: 1] [Screen/area: home]

UX-DR79: Tile wordings. "Shippable stock": "53,123 units", with the muted line "Minimum days: 21" (2a). "On-time share by supplier": six rows ("North Pole Confections 94.4% (287 of 304)"; "Golden Oven Bakery 63.7% (186 of 292)"; "Cocoa Ridge Chocolatiers 89.5% (247 of 276)"; "Harvest Hollow Nut Co. 92.7% (240 of 259)"; "Prairie Crunch Snacks 59.6% (159 of 267)"; "Ribbon & Box Packaging 97.4% (262 of 269)"), with "Delivered shipments only, against the requested delivery date.", no setting line, never "unreliable", and unchanged at every step. "Late sales orders": "94", with "Not fully shipped, with a requested ship date before the as-of date.". Revenue by basket shows its total, and its definition lists each basket. [Source: EXPERIENCE §KPIs "Rules for single tiles", "The words of four tiles"] [Build step: 1, 2a] [Screen/area: home]

UX-DR80: Humidity tile states. Live (reading under 3 hours old): "{value}%" plus "now", "Forecast peak: {value}%", the "Peak" field, and the "Weather source" field. Stale (3 hours or older): "Last reading: {value}%", the "Weather source" field, a "stale" warning pill after the value, and no "now". No live reading yet: "The weather source has not answered yet.", then "Recorded sample: {value}%" with a "recorded" pill and the "Recorded" field. "Now" appears only for a live reading under 3 hours old. [Source: EXPERIENCE §State Patterns "Warehouse KPIs" humidity rows; DESIGN `kpi-tile` bullets] [Build step: 1] [Screen/area: home] [AMENDED 2026-12-06, owner answer U-93, Story 7.11: in all three states the time field reads "Weather data from", then the date and time, in place of "Weather source" and "Recorded".]

UX-DR81: `kpi-definition`: a canvas box with a line border, radius sm and no line-strong edge, so it does not read as an assumption note. It shows the KPI name in body-strong and three terms as labels beside their text ("What is counted", "Against which date", "What is left out"), stacking the term above the text in a one-column tile. It opens in place inside the tile under "Definition" and closes with the same control. No definition is open on arrival on the home view. Its in-place states are loading and failure, and its texts are the README's words. [Source: DESIGN §KPIs, tasks and entries `kpi-definition`; EXPERIENCE §KPIs `kpi-definition`; EXPERIENCE §State Patterns "Definition open"] [Build step: 1] [Screen/area: home]

##### The four tasks and Other views (S9, S10)

UX-DR82: `task-way`: four native links or buttons in two equal columns under the label "The four tasks": "Supplier performance KPI", "Next-expiring lot API", "Humidity alerts" and "Warehouse dashboard". Each has a surface fill, a 1.5 line-strong border, radius md, a minimum height of 56, a body-strong name and an action-ink chevron, with action-soft on hover. One press opens its task check. They show only with the guide on, and with it hidden they and their heading leave no space. [Source: DESIGN §KPIs, tasks and entries `task-way`; EXPERIENCE §KPIs `task-way`; EXPERIENCE §State Patterns "The four tasks"] [Build step: 1] [Screen/area: home]

UX-DR83: `view-entry`: task-way styling, in two columns under the label heading "Other views", 36 px below the preceding content, in the order "Decision log", "Settings", "Dashboards", "Data feed health". "Dashboards" opens the named IRIS BI dashboard in a new tab, with external-link in place of the chevron and the muted "Opens in a new tab." after its name, plus the dashboard-account line under it if needed. Entries show with the guide on or off, and each appears with its build step: Dashboards at 1, Log and Settings at 2a, Data feed health at health-view. [Source: DESIGN §KPIs, tasks and entries `view-entry`; EXPERIENCE §The record, the settings and the feeds `view-entry`; EXPERIENCE §State Patterns "Other views"] [Build step: 1, 2a, health-view] [Screen/area: home]

##### Opened decision (S11, S20, S24)

UX-DR84: `decision-detail` layout: a view with the back-link "Decision list", the title in display-lg 16 px above the panel, and a container panel (24 px side padding) holding, in order: a top row with money at risk (label over figure-lg) and, in the 348 note column, the deadline (label over the figure-token short form); then fact rows divided by lines (an optional body-strong figure field, a body sentence, and its assumption note beside it); the figure-link to the rows behind the main number; then a display section title and the option-blocks, 12 apart. A fact with both a note and a link keeps the note beside it and puts the link on its own line. The recommended option is selected on arrival, and the guide strip stays above. [Source: DESIGN §Opened decision `decision-detail`; EXPERIENCE §An opened decision] [Build step: 2a] [Screen/area: opened decision]

UX-DR85: `decision-detail` states. Loading: back-link and title at once, then "Loading the decision…". Open. Due today (`decision-detail-today`): orange clock and orange-ink date. Changed elsewhere while open: reloads in place with no message, becoming read-only or failed, or returning home with banner 3 if the decision has left the list. Changes stopped: reads as before, with no Approve in any option and nothing in its place. Failed: [UX-DR87]. Read-only: [UX-DR86]. [Source: DESIGN `decision-detail` bullets; EXPERIENCE §State Patterns "An opened decision (S11)"] [Build step: 2a] [Screen/area: opened decision]

UX-DR86: Read-only decision, opened from a log-entry via "See the decision": the stored copy as approved (AD-9), with the back-link "Decision log", no rows, no figure-link, no radios (`option-block-read-only`: no radio column, line border) and no Approve. Under the title, muted: "Approved by {who}: {option name}." beside the field "Approved" over the date and time. The chosen block (`option-block-chosen`) has a 2 px success-ink border and a success "Chosen" pill with a check before its label. [Source: DESIGN `decision-detail` "Read-only", `option-block` bullets; EXPERIENCE §State Patterns "Read-only"; EXPERIENCE §An opened decision three rules] [Build step: 2a] [Screen/area: opened decision]

UX-DR87: Failed decision: it stays on the list until a reset, opens in the read-only look with no option chosen, no rows and no link, and shows a "Failed" pill plus one sentence under the title: "This decision failed when it was approved. It cannot be approved again before the next reset." or "This decision could not be made ready. It cannot be approved before the next reset.". After the reader's own failed Approve, the failure notice shows where Approve was. [Source: DESIGN `decision-detail` "Failed"; EXPERIENCE §State Patterns "Failed"] [Build step: 2a] [Screen/area: opened decision]

UX-DR88: `option-block`: a native radio inside a fieldset or radio group, in a block with a surface fill, a line-strong border and radius lg, padded 20/20/24, on the grid radio 28 · 1fr · note 348. Its head holds the status-pills (Recommended option, Cautious option, Leave as is) and the name in title. Below, each term is a label in a 72 px column beside its text: the effect (with each changed figure's before → after) and, for the recommended option, the reason. Its assumption note sits beside the head. Every block shows its effect and notes whether or not it is selected. Order: recommended first, then the API's order, with leave-as-is last unless it is recommended. [Source: DESIGN §Opened decision `option-block`; DESIGN §Grids; EXPERIENCE §An opened decision `option-block`] [Build step: 2a] [Screen/area: opened decision]

UX-DR89: `option-block` states. Selected (`option-block-selected`): a 2 px action border and an action ring and dot on the radio, with no content shift, and a large button-primary "Approve" in the block's action row that moves with the selection. Not selected. In progress (a progress-line in the action row). Failed. Changes stopped (no Approve and nothing in its place). Read-only and chosen. Selecting an option changes no data. [Source: DESIGN `option-block` bullets; EXPERIENCE §An opened decision `option-block`; EXPERIENCE §Interaction Primitives "Select, then act"] [Build step: 2a] [Screen/area: opened decision]

UX-DR90: Approve flow. Press Approve. If the amount is at or above the setting, the large-amount step opens. A progress-line then appears in the action row within 1 s ("Canceling 172 purchase order lines…", or "Recording your choice…" for leave-as-is), and changes once after 10 s. On success, the home view returns by itself at the top with the notice above decision-count, the row gone, the count highlighted and the moved KPIs highlighted. On failure, the failure notice shows where Approve was and the decision becomes Failed. With no answer, the failure notice includes the log pointer. On refusal, the home view reloads with the refusal message. [Source: EXPERIENCE §State Patterns "An opened decision" rows; DESIGN §After an action placement] [Build step: 2a] [Screen/area: opened decision → home]

UX-DR91: Approve result wordings. "Done. You canceled 172 purchase order lines. Value on order for covered parts: $415,894.50 → $72,437.00. 4 decisions left." "Recorded. You kept the 3-week rule. Nothing was changed. 4 decisions left." Short today: "Done. You chose to pack first the orders that earn the most per candy cane. The pack list is recorded: 131 lines ship, 8 wait. 1 overdue shipment is marked as chased. 4 decisions left.", with both links. Cautious order: "Done. You ordered what is needed through {date}. The remaining shortfall is {amount}. {figure}: {before} → {after}. {n} decisions left." The general form is "Done. {what was chosen}. {figure}: {before} → {after}. {n} decisions left.". [Source: EXPERIENCE §State Patterns S5/S6 "After an Approve" and S11 "Done" rows] [Build step: 2a, 3] [Screen/area: home] [AMENDED 2026-12-11, Story 24.2, runner ruling (veto U-202): the remaining-shortfall sentence comes before the effect line, which the shared notice renders (AD-15, AD-28); same sentences; {amount} is in units] [AMENDED 2026-12-16, Story 30.18, newcomer finding A6]

UX-DR92: Per-kind placements. Shipping rule: the three lower options state what each saves and the shelf life it leaves, in the same order and words, for line-by-line comparison. Order short parts: the supplier note beside the supplier name ("in the data every supplier supplies every part at the same price"); the short day that no order can prevent shown as a fact apart from the options with no orange, deadline or urgency; and a second figure-link "See supply against need by week" opening the week-by-week table as its own block. Rows show an estimated arrival for shipments on the way, the fixed "at least as long as the longest delivery on record" for overdue ones [AMENDED 2026-12-13, Story 26.3, U-240 A-1 (DW-653): was "longer than any delivery on record"], and "chased" with date and time. [Source: EXPERIENCE §An opened decision placements table; EXPERIENCE `figure-rows`; DESIGN `figure-rows` bullets] [Build step: 2a, 3] [Screen/area: opened decision]

##### Task checks (S12 to S15) and dashboard link (S25)

UX-DR93: `task-check` view: back-link, then the title "Task 1: Supplier performance KPI", "Task 2: Next-expiring lot API", "Task 3, humidity alerts: the storm warning" (fixed) or "Task 4: Warehouse dashboard". Next comes one line on what the contest asks (four given wordings), then a table in a container with a canvas head row on the grid 1fr · 264 · 264. Each check has two lines: what is checked, with the README's answer and the figure now in body-strong; then the mark pill with its body sentence. It exists only with the guide on, in one form. Loading: "Loading the check…". [Source: DESIGN §KPIs, tasks and entries `task-check`; EXPERIENCE §KPIs `task-check`; EXPERIENCE §The task checks state table] [Build step: 1] [Screen/area: task checks]

UX-DR94: The three task-check marks, computed by the server. "Matches the README" (success with a check): "This figure is the README's.". "Changed since the last reset" (neutral, no icon, no warning color): "A decision, a job or a change in Settings has changed the data since the list was last fresh. The README's answer is for a fresh list.". "Differs from the README" (warning with a triangle): "Nothing has changed the data, and this figure is not the README's.". A task counts as matching when none of its rows is "Differs". [Source: EXPERIENCE §The task checks marks table; DESIGN `task-check` bullets] [Build step: 1] [Screen/area: task checks]

UX-DR95: Task check "Other data" state: on any dataset other than the supplied one at the default as-of date, one muted line above the table replaces all marks: "The README's answers are for the supplied dataset as of Friday, December 11, 2026. This screen is on other data, so nothing is compared.". [Source: EXPERIENCE §The task checks "Other data"; DESIGN `task-check` "Other data"] [Build step: 1 (second-dataset)] [Screen/area: task checks]

UX-DR96: Task check 1: one row per supplier (six) comparing delivered count, on-time count and on-time share, with the on-time KPI definition shown open under the rows without a tap. [Source: EXPERIENCE §KPIs task-check table, step 5] [Build step: 1] [Screen/area: task checks]

UX-DR97: Task check 2, in order: the request line ("The example asks for the next-expiring lot of Candy Canes (12 ct). It gives no minimum days, so the call uses 21, as the contest states the rule."); the call's address as code text in a sunken box (never a link) with "Copy the address", which reads "Copied" after copying; the muted line "Opened by itself in a browser, this address is refused with status 401, because the call needs the account. The README has the full command."; "Run the example" (button-primary, which stays after the run); the progress line "Calling the next-expiring-lot API…"; the answer "Lot of 10 units, expires {date}. As-of date used: Friday, December 11, 2026. Minimum days used: 21." or "No lot qualifies. Skipped: {n} expired, {n} too soon to ship, {n} empty."; the one row with its mark; and "Show the full response" / "Hide the full response", which shows the raw JSON in a code box. A failed call shows the failure notice, and the button stays. [Source: EXPERIENCE §KPIs task-check tables; EXPERIENCE §State Patterns "Task 2"; DESIGN `task-check` bullets] [Build step: 1] [Screen/area: task checks] [AMENDED 2026-12-13, Story 33.5, DW-670, U-223: the dataset's part name]

UX-DR98: Task check 2 on the demo: show the full command with the shared account in place of the bare address, with "Copy the command" and the line "This is the full command, with the demo's shared account. Opened by itself in a browser, the address is refused with status 401, because the call needs the account.". This applies only if the license-unit test passes; otherwise the demo shows the local variant. The full command takes three lines in a 112-high box. [Source: EXPERIENCE §KPIs "Task check 2 on the online demo"; DESIGN §Measured at 1024] [Build step: 1] [Screen/area: task checks]

UX-DR99: Task check 3: above the rows, the "recorded" pill and the sample's source line. Then rows "Humid period starts", "Humid period lasts" and "Highest forecast humidity", plus "Cookies and Candy exposed" with soft-goods. Under them: "Raised by the rule: {value}% or more for {n} hours in a row." and the field "Raised" over the date and time; from 2a, the link "See it in To do and watch". Below: the latest live reading with its time, or "The weather source has not answered yet. The check above does not need it.", or "The live forecast has no humid period in the next 48 hours: no 12 hours in a row at 90% or more.". [Source: EXPERIENCE §KPIs task-check table, step 7; EXPERIENCE §State Patterns "Task 3"] [Build step: 1, 2a, soft-goods] [Screen/area: task checks] [AMENDED 2026-12-16, Story 30.18, newcomer finding A1]

UX-DR100: Task check 4: the README's KPI figures, with a "Definition" link under each row's mark and the late-sales-orders definition open on arrival. Under the rows sits a standalone 44-high link, "Open the dashboard "{name}"", which opens a new tab, with the muted sentence "The dashboard shows these figures as charts. This screen checks them against the README.". Only if the dashboard needs its own sign-in, the line "It may ask you to sign in. Use the account {name}." appears (the demo variant adds the password), and it is mirrored under the Dashboards entry. There is no pre-check and no error state for an unopenable dashboard. [Source: EXPERIENCE §KPIs task-check table, step 8; EXPERIENCE §State Patterns "Task 4, the dashboard"; DESIGN `task-check` bullets] [Build step: 1] [Screen/area: task checks] [AMENDED 2026-12-16, Story 30.18, newcomer finding A2]

##### Decision log (S16) and pack list (S23)

UX-DR101: `decision-log` view: the back-link and title, the muted line "Times are in your time zone ({zone}).", then one container of log-entries with no head row, newest first, with every entry shown and no paging. States: Loading ("Loading the decision log…"); Empty ("Nothing is on record yet. Each decision you approve and each job you confirm is listed here with its date and time."); Entries; After a reset (empty). It reloads by itself when something changes. [Source: DESIGN §Log, settings and health `decision-log`; EXPERIENCE §The record `decision-log`; EXPERIENCE §State Patterns S16] [Build step: 2a] [Screen/area: decision log]

UX-DR102: `log-entry`: at least 68 high, on the grid 264 · 1fr. Column 1: the entry's date and time in body-strong (two lines), over the label "Data as of {date}". Column 2: a result pill ("Done" success or "Not done" warning) and the title in body-strong; the option chosen in body; then, muted, its effect with before → after figures and "By {who}. Channel: Sam's screen." (or "MCP server" or "API"); then standalone links ("See the decision" on decision entries, "See the pack list" on short-today entries). [Source: DESIGN §Log, settings and health `log-entry`; EXPERIENCE §The record `log-entry`, parts table] [Build step: 2a] [Screen/area: decision log]

UX-DR103: Log-entry kinds. Approved decision: title, option name, and the effect as stated at the time. Confirmed job: "Confirmed: 7 lots" or "Confirmed: 18 shipments", with the job's notice minus its lead word and job-naming sentence. Settings change: "Minimum days", "Change to 14 days", "Minimum days: 21 → 14. Shippable stock: 53,123 units → 70,248 units.". Failed action: "Not done", "The action failed. Nothing was changed." or "The action failed and could not be put back.", and no "See the decision". Who decided is "Demo visitor" on the demo, the account's full name locally, or the MCP account for MCP and API calls. [Source: EXPERIENCE §The record log-entry kinds table; EXPERIENCE §State Patterns S16 rows] [Build step: 2a, MCP server] [Screen/area: decision log]

UX-DR104: `pack-list`: opens in place under its log-entry, as one container with two groups ("Ship: 131 lines" and "Wait: 8 lines"). Each group has a canvas heading row with its name in body-strong and its count and revenue muted. Rows have seven fields with their headings from the API: "Store", "Basket", "Quantity", "Requested ship date", "Candy Canes (12 ct) needed", "Revenue", "Revenue per unit of Candy Canes (12 ct)"; all lines show, in the order the approved option packs them. It ends with "This is a plan. Stock on hand does not change.". On screen each row stacks with no head row: the first cell in body-strong, then each other cell after its heading as a label (the list's slot in the decision log is at most 750 px wide at any window width, and the seven columns need about 1,553 px; measured in Chromium at 1024, 1280 and 1440 px, Story 33.5). Printed, the list is a table with its head row on every page (Story 23.3). [AMENDED 2026-12-13, Story 33.5, DW-601, U-193] Groups are told apart by words, not color, and the in-place states are loading and failure. [Source: DESIGN §Log, settings and health `pack-list`; EXPERIENCE §The record `pack-list`; EXPERIENCE §State Patterns "Pack list open"] [Build step: 3] [Screen/area: decision log]

##### Settings (S17)

UX-DR105: `settings-panel` view: the back-link and title, then one container with one row per setting (at least 68 high). Each row has the name in body-strong over a muted line on what it affects, and the value in title at the right; a setting that cannot change has no control and no chevron. The rows, in PRD order, are "Minimum days" ("21 days"), "Soft goods categories" ("Cookies and Candy", soft-goods), "Humidity threshold" ("90% relative humidity"), "Shortest humid period" ("12 hours in a row"), "How far ahead a storm warning looks" ("48 hours"), "Large amount" ("$10,000.00"), and "On-time share below which a supplier is unreliable" ("75%", build step 3), each with its given affects line. The six fixed settings read "Set at install". [Source: DESIGN §Log, settings and health `settings-panel`; EXPERIENCE §The record settings tables] [Build step: 2a, 3, soft-goods] [Screen/area: settings]

UX-DR106: Minimum-days control: four equal segments (21, 14, 7, and 0 "pack until expiry") in one box 48 high, with a 1.5 line-strong border around and between them, built as a native radio group. The chosen segment has an action fill and on-action body-strong text after a check; the others are surface with ink text. Under each segment, "Saves" and "Shelf life left for stores" read: 21 "Nothing"/"17 days"; 14 "5,906 units, $31,661.00"/"10 days"; 7 "11,689 units, $61,855.00"/"3 days"; 0 "18,129 units, $96,135.00"/"None". A button-primary "Change to {n} days" follows; it is unavailable, with "Choose another value." beside it, while the chosen value is the current one, and a press asks no question. [Source: DESIGN `settings-panel` bullets; EXPERIENCE §The record "The minimum days" table] [Build step: 2a] [Screen/area: settings] [AMENDED 2026-12-08, owner answer U-134: the engine's figures as the screen shows them]

UX-DR107: Settings states. Loading. Changing: a progress-line in the row, "Changing the minimum days to 14…". Changed: the notice "Done. Minimum days: 21 → 14. Shippable stock: 53,123 units → 70,248 units.", plus a new log-entry and highlighted KPIs on home. Failed: the failure notice in the panel, with the value unchanged. Refused: the refusal message, with the current value shown. Changes stopped: the minimum days shows only its value, with no control and no button. [Source: EXPERIENCE §State Patterns S17; EXPERIENCE §The record "The minimum days"] [Build step: 2a] [Screen/area: settings]

##### Data feed health (S18)

UX-DR108: `health-view`: the back-link and title "Data feed health", then one container with one row: "Weather feed" in body-strong, then readings side by side as label over body value, wrapping as needed. The readings are "Counting since" (date and time, since the latest reset or the install), "Attempts", "Errors", then one count per error type that has any ("No answer", "Connection refused", "Answer that could not be read"). It shows counts only, with no share or duration. Empty lines: "No attempt has been made yet." or "No attempt has failed.", with no empty table. States: loading, and reloading on change. [Source: DESIGN §Log, settings and health `health-view`; EXPERIENCE §The record `health-view`; EXPERIENCE §State Patterns "Health view"] [Build step: health-view] [Screen/area: health view]

##### Online-demo proxy pages (outside the screen)

UX-DR109: Proxy pages (working default): plain static pages with a sign-in-width column centered on canvas, the mark (by mode) and wordmark, a display heading, and one or two body sentences. A gate page uses the sign-in field and a large button-primary. They follow device mode, load nothing external, and hold their own copies of the marks and fonts, with token values copied by hand. Pages: "Starting fresh" short form ("The demo is starting fresh. This takes a few seconds. This page goes on by itself.", auto-retrying to the requested address); long form ("The demo is being installed again from scratch, as it is once a day. This takes about {n} minutes. Stay on this page: it goes on by itself."); dashboards busy ("The dashboards are busy. Try again in a minute. The KPIs on Sam's screen show the same figures."); and the gate page. [Source: DESIGN §Marks, controls and sign-in "The proxy's pages"; EXPERIENCE §Online Demo and Local Install page table] [Build step: — (demo hosting, AD-24)] [Screen/area: proxy pages]

#### States & interaction patterns

UX-DR110: First load: the header renders at once, then "Loading the decision list…" stands where the list will be, and the list must appear within 3 s. There are no skeleton placeholders. [Source: EXPERIENCE §State Patterns "First load"; EXPERIENCE §Inspiration "Not taken"] [Build step: 0] [Screen/area: home]

UX-DR111: First load failed: the header plus the failure notice at the top of the main column, never a raw error code. [Source: EXPERIENCE §State Patterns "First load failed"] [Build step: 0] [Screen/area: frame]

UX-DR112: Live updates: while the screen is visible it checks for changes at least every 5 s, and once when the reader returns to it; on a change it reloads the open view in place. This must never move focus or scroll position, never close in-place content, and must pause while the large-amount step is open. Changes made elsewhere appear unmarked, with no message or banner. [Source: EXPERIENCE §Foundation "Data"; EXPERIENCE §State Patterns "Live"; EXPERIENCE §Interaction Primitives "Live updates"; AD-14] [Build step: 0] [Screen/area: shared]

UX-DR113: OcuDocket cannot be reached: after two consecutive checks get no answer, show the failure notice above the main column, keep the last figures, keep checking, and remove the notice when an answer returns. A local install shows the same notice for the seconds a reset takes. [Source: EXPERIENCE §State Patterns "OcuDocket cannot be reached"; EXPERIENCE §Online Demo and Local Install "While the instance restarts"] [Build step: 0] [Screen/area: frame]

UX-DR114: Reset under an open screen: when OcuDocket answers again, the tab is on the same view, reloaded, and banner 2 shows once; on the demo it is still signed in, and on a local install it shows the sign-in first ("Your session ended. Sign in again. Nothing was changed.") [AMENDED 2026-12-02, Story 1.8, unattended ruling U-22: a restore ends the old tokens (addendum E-114)]. An action in flight is dropped whole; its press got no answer, so the failure notice points to the now-empty log. [Source: EXPERIENCE §State Patterns "A reset under an open screen"] [Build step: 0] [Screen/area: frame]

UX-DR115: Stale or invalid addresses (reload, Back or a saved link). A settled decision opens read-only. A decision that has left the list, a view a reset emptied, a task check while the guide is hidden, or a view whose build step is absent opens the home view with banner 3, "That page is not available now. This is the decision list.". [Source: EXPERIENCE §State Patterns "An address that no longer leads anywhere"] [Build step: 0] [Screen/area: frame]

UX-DR116: "Changes stopped" mode, driven by the server flag (AD-11): while it holds, banner 1 shows on every install with no Close. Approve, Confirm, and the minimum-days control and button are removed with nothing in their place, while views and rows still open and read. It ends only with a reset, which happens automatically on the demo at the shown time. [Source: EXPERIENCE §The banner slot; EXPERIENCE §State Patterns rows "Changes stopped"; EXPERIENCE §Online Demo and Local Install] [Build step: 2a] [Screen/area: shared]

UX-DR117: Failed items: a failed decision, job or warning stays in place until a reset with a "Failed" warning pill and one sentence saying which of two failure kinds it was. A failed decision is not counted and opens without rows or Approve; a failed job does not open. The color is never the only signal. [Source: EXPERIENCE §State Patterns "Failed" rows; DESIGN `decision-row`, `job-row`, `warning-row`; AD-27] [Build step: 2a] [Screen/area: home, opened decision]

UX-DR118: Build-step absence rule: a surface or control from a build step that is not built is absent, with no disabled control, no "coming soon" message and no empty space. A later step adds surfaces and never changes the wording, content or layout of one that has shipped. [Source: EXPERIENCE §State Patterns "A feature that is not built yet"; EXPERIENCE §Build-Step States intro] [Build step: all] [Screen/area: shared]

UX-DR119: Server-action buttons: the button is replaced by a progress-line within 1 s, so it cannot be pressed twice. The result appears in place, and the rest of the screen keeps working during the action. [Source: EXPERIENCE §Interaction Primitives "Server actions"; EXPERIENCE §Asking, progress and results `progress-line`] [Build step: 0] [Screen/area: shared]

UX-DR120: In-place content: it opens directly under the control that opened it, pushes the rest down, and closes only with the same control. Several can be open at once. Its states are "Loading…" and the failure notice (rows, KPI definitions, pack list, full response). [Source: EXPERIENCE §How the one screen is organized "In place"; EXPERIENCE §Interaction Primitives "In place"; EXPERIENCE §State Patterns S20] [Build step: 0] [Screen/area: shared]

UX-DR121: Safe navigation: opening a decision, a job, rows or a view never changes data, and selecting an option changes nothing. Data changes only on Approve, Confirm, an agree button and "Change to {n} days". [Source: EXPERIENCE §Interaction Primitives "Opening is safe", "Select, then act"] [Build step: 0] [Screen/area: shared]

UX-DR122: Overlay rule: the large-amount step is the only overlay. Nothing opens over it, it never opens by itself, there is never a second overlay, and no amount below the Large amount setting gets an "Are you sure?" question. [Source: EXPERIENCE §Interaction Primitives "One overlay", "Never" list] [Build step: 2a] [Screen/area: shared]

UX-DR123: Hover and gestures: hover only changes a control's look and reveals nothing that touch cannot reach. Nothing requires a swipe, long press, drag, pinch or double tap, and the page scrolls as one with no nested scroll regions. [Source: EXPERIENCE §Interaction Primitives "Pointer and hover", "Gestures and scrolling"] [Build step: 0] [Screen/area: shared]

UX-DR124: Never-list, to enforce in review and tests: information only in a timed message; progress that pretends to measure; celebration effects or sounds; a chart on Sam's screen; reasons, numbers or notes truncated or hidden; a view changing by itself, except the return home after the reader's own Approve or a refusal, a view whose content is gone, and a local session ending. [Source: EXPERIENCE §Interaction Primitives "Never" list] [Build step: all] [Screen/area: shared]

#### Accessibility

UX-DR125: Contrast at WCAG 2.1 AA in both modes: 4.5:1 for text, and 3:1 for large text, control boundaries and meaningful marks, for every pairing in the DESIGN contrast tables. Add automated checks, especially for the pairs nearest the floor: line-strong on neutral-soft in dark (3.06) and orange-ink on action-soft in dark (4.61). [Source: DESIGN §Contrast; EXPERIENCE §Accessibility Floor "The PRD's targets"] [Build step: 0] [Screen/area: shared]

UX-DR126: Focus ring: 3 px in `focus`, 2 px outside the control, visible on keyboard focus on every control in both modes. On rows inside a clipping container, the ring is drawn inside the row's edge so it is not cut. [Source: DESIGN §Shapes "Focus"; EXPERIENCE §Accessibility Floor "Focus"] [Build step: 0] [Screen/area: shared]

UX-DR127: Native controls only: button, link, radio, field and `<dialog>`, so that every action works by keyboard alone in reading order. Only the dialog traps focus. The mockups' role-radio blocks and in-place-drawn dialog are superseded. [Source: DESIGN §Family "Native controls"; EXPERIENCE §Accessibility Floor "Keyboard"; EXPERIENCE §Where the mockups differ] [Build step: 0] [Screen/area: shared]

UX-DR128: Keyboard map. Tab and Shift+Tab move in the order header, banner, guide strip, main column, and the first stop is the skip link "Skip to the decision list", shown at the header's left end on focus. Enter and Space press the focused control or open the focused decision-row. Arrow keys move among a decision's options, which form one Tab stop with Approve as the next. Escape closes only the large-amount step. [Source: EXPERIENCE §Interaction Primitives "Keys"; DESIGN `app-header` skip link] [Build step: 0, 2a] [Screen/area: shared]

UX-DR129: Focus management: when a view opens, focus moves to its title. The dialog uses native behavior (into the dialog on open, back to the opener on close). For everything else (first load, sign-in, ways back, action end, in-place opening, banners, changing figures), focus is not moved. After first load, focus is at the top, so a screen reader reads the header with the as-of date and then the guide intro. [Source: EXPERIENCE §Where focus goes] [Build step: 0] [Screen/area: shared]

UX-DR130: Structure and semantics: landmarks for the header, the guide strip (named "Guide") and main. Each view has one title, then headings in order. `figure-rows` and `pack-list` are real tables with header cells, options are a radio group, and guide steps are ordered lists with each state in words. An assumption note is adjacent to its line in DOM order, and the document is marked `lang="en"`. [Source: EXPERIENCE §Accessibility Floor "Structure", "Orientation and language"] [Build step: 0] [Screen/area: shared]

UX-DR131: Accessible names: controls are named by their visible words. The home link is "OcuDocket, home", the mark's alt is empty, and the two-part wordmark reads as one word. A before → after arrow is read "from … to …". [Source: EXPERIENCE §Accessibility Floor "Names"; DESIGN §The logo "home link"] [Build step: 0] [Screen/area: shared]

UX-DR132: Announcements: every result-notice, including the failure notice and the refusal message, is announced (for example through a live region) without taking focus. [Source: EXPERIENCE §Accessibility Floor "Announcements"] [Build step: 0] [Screen/area: shared]

UX-DR133: Text at 200%: no loss of content or function; rows wrap, fixed heights act as minimums, and nothing is cut. This is checked by hand on one view at the rehearsal. [Source: EXPERIENCE §Accessibility Floor "Text size"; DESIGN §Typography; AD-22] [Build step: 0] [Screen/area: shared]

UX-DR134: Reduced motion: the progress-line mark stands still, "Changed" shows with no fill or fade, scrolling jumps, and no state depends on movement. [Source: EXPERIENCE §Accessibility Floor "Reduced motion"; DESIGN §Motion] [Build step: 0] [Screen/area: shared]

UX-DR135: Color is never the only signal: "Today" has its word and a clock, every state has a word, a changed figure has its "Changed" pill, links are underlined, and a selected option has a radio mark as well as its border. [Source: EXPERIENCE §Accessibility Floor "Color"; DESIGN Do's and Don'ts] [Build step: 0] [Screen/area: shared]

UX-DR136: Touch targets are at least 44×44 for every control, standalone link ("See the decision", the dashboard link, "Definition", figure-link), button and "Sign out". Inline links in sentences are exempt. A decision-row and an option-block are each pressed as a whole, and a job-row's link and Confirm are separate full-size targets. [Source: DESIGN §Layout & Spacing "Touch targets"; EXPERIENCE §Interaction Primitives "Tap or click", "A row is one target"] [Build step: 0] [Screen/area: shared]

UX-DR137: No time limits on any step, and orientation is never locked. The demo's automatic reset time is always visible in the header once one is due, and the guide's progress outlasts the reset. [Source: EXPERIENCE §Accessibility Floor "Time", "Orientation and language"] [Build step: 0] [Screen/area: shared]

#### Responsive & platform

UX-DR138: One layout for windows 1024 px wide and wider (a tablet on its side, or a laptop). Wider windows center the header content, guide strip content and main column at a maximum of 1120 px including gutters, while the header and guide backgrounds run full width; nothing rearranges into more columns. [Source: DESIGN §Views, laptop width; EXPERIENCE §Responsive & Platform] [Build step: 0] [Screen/area: shared]

UX-DR139: Under 1024 px there is no second layout. The page wraps, rows take more lines, and nothing is hidden or cut. One muted body line shows above decision-count: "This screen is designed for a tablet on its side or a laptop. In a narrower window it wraps.". [Source: DESIGN §Views "Narrower than 1024"; EXPERIENCE §State Patterns "Narrower than 1024 pixels"; EXPERIENCE §Responsive & Platform] [Build step: 0] [Screen/area: home]

UX-DR140: First-view rule at 1024×768 with the guide on, at step 1: the as-of date, the decision count, and the first decision row (deadline, money at risk, recommended option) are visible without scrolling, in both the full plan and the must-ship state. An automated test runs on a fresh list twice, with no banner and with banner 2. Measured budgets: the first decision ends at 561 in the full plan and 696 in must-ship with no banner, and at 612 and 747 with the 51-high banner. The failure notice and failed rows are exempt. [Source: DESIGN §The first view rule; DESIGN §Measured at 1024; EXPERIENCE §Responsive & Platform 1024 row] [Build step: 0, 1, 2a] [Screen/area: home]

UX-DR141: Height-budget guards. The guide strip keeps a constant height: "Next" lines stay at about 45 characters on one line, except step 1's line and the two "nothing open" lines. Banners stay one line at 1024. Any new row above the decision list requires the first-view budget to be measured again. Longer messages go to a banner or notice, never to the strip. [Source: DESIGN Do's and Don'ts; EXPERIENCE §Mechanics "The Next line"] [Build step: 1, 2a] [Screen/area: home, guide]

UX-DR142: Long text always wraps and is never truncated with an ellipsis. Grid rows grow with their content, and deadline short forms are designed to stay on one line in the 264 column. [Source: DESIGN §Views "Long text wraps"; DESIGN §Measured at 1024 widths; PRD SM-C2] [Build step: 0] [Screen/area: shared]

UX-DR143: Browser support: current Safari, Chrome, Edge and Firefox. Input is touch-first, with full pointer and keyboard parity. Favicons are checked by program in Chromium and by hand in Safari and Firefox at the rehearsal. [Source: EXPERIENCE §Responsive & Platform "Platform"; DESIGN Open items > For the architecture 4] [Build step: 0] [Screen/area: shared]

UX-DR144: Self-contained assets: every part loads when only the instance can be reached. Fonts, icons, scripts, marks and favicons are bundled and served by the instance, nothing comes from another site, and there is no web app manifest. [Source: EXPERIENCE §Foundation "Network"; DESIGN Open items > For the architecture 3, 5] [Build step: 0] [Screen/area: shared]

UX-DR145: Rotation and reload keep the open view, the reader's place, the sign-in and the guide's progress. Multiple tabs each reload by themselves on changes. Print is not designed, and the phone layout and printable briefing belong to build step 7. [Source: EXPERIENCE §Responsive & Platform "Rotation and reload", "Print"; EXPERIENCE §Foundation "Scope"] [Build step: 0] [Screen/area: shared]

#### Content & copy rules

UX-DR146: String catalog: every sentence, and every number's formatting, comes from one keyed server catalog, and the screen's fixed strings come from the same catalog, so a word is the same everywhere. The UI is English only, and the README and task checks read one set of expected answers (AD-21). [Source: EXPERIENCE §Foundation "Language and public text"; EXPERIENCE §Open items > For the architecture 5; AD-15] [Build step: 0] [Screen/area: shared]

UX-DR147: Voice rules: number first, cause second, choice third; plain short sentences with one fact each; address the reader as "you"; state doubt plainly in assumption notes; a state is always a word; no exclamation marks, emoji or hype ("smart", "powerful", "insight"); no urgency words ("hurry", "urgent", "act now") outside deadlines. Say "Nothing was changed." only when it is known to be true. [Source: EXPERIENCE §Voice and Tone Rules; DESIGN §Family "Voice"] [Build step: 0] [Screen/area: shared]

UX-DR148: Action vocabulary. Approve chooses a decision option. Confirm completes a job. Agree is used only in the large-amount step. "Go back" leaves it, and "Cancel" is never a button label. "Try again" only reloads. "Enter the demo" is demo sign-in only. Say "starts fresh" or "reset", never "restore". The item kinds are decision, job and warning, and the pack-first list is a list, not a job. [Source: EXPERIENCE §Words that carry an action] [Build step: 0] [Screen/area: shared]

UX-DR149: Banned words. Never use card, ticket, "Are you sure?", OK, oops, successfully, please, substitute, write off, pickable, in transit or store order. "Alert" appears only in "Humidity alerts", "dashboard" only for the IRIS BI dashboard and task 4, "issue" only in task check 3, "AI" only in the finish's rules statement, and "error" only in health-view counts and the packaging note. Recorded data never gets today, tomorrow or now. [Source: EXPERIENCE §Words never used] [Build step: 0] [Screen/area: shared]

UX-DR150: On-screen titles. Decisions: "{Part} are short today" (for example "Candy Canes (12 ct) are short today"), "Stop buying parts that are already covered", "Order the parts that will run short", "Move orders away from unreliable suppliers", "Keep or relax the 3-week shipping rule". Jobs and list: "Remove expired stock", "Chase overdue shipments", "Pack these lots first this week". Labels: "Recommended option", "Cautious option", "Leave as is", "Assumption note", "Data feed health". [Source: EXPERIENCE §On-screen titles] [Build step: 2a, 3] [Screen/area: shared] [AMENDED 2026-12-12, Story 32.3, U-208/U-206]

UX-DR151: Number formats: dollars always with cents ($96,135.00 [AMENDED 2026-12-08, owner answer U-134: the engine's figure, as the screen shows it]); units and counts with thousands separators and a singular noun for 1 ("1 lot"); shares to one decimal with their two counts ("63.7% (186 of 292)"); humidity in whole percent, rounded down everywhere [AMENDED 2026-12-08, owner ruling U-128 under the owner's delegation]; lengths of time as digits plus a word ("for 14 hours"), never counted from now; and before → after written with an arrow. [Source: EXPERIENCE §Number, date and time formats] [Build step: 0] [Screen/area: shared]

UX-DR152: Date formats. Dates use the long US form with the year always shown ("Friday, December 11, 2026"). The one exception is a decision's deadline, which uses a short form with no year in both the row and the opened decision: "Today, December 11" for the as-of date, otherwise "Sunday, December 13". The header's as-of date is always in full with its year, and weather times are real times, never the as-of date. [Source: EXPERIENCE §Number, date and time formats; AD-15] [Build step: 0] [Screen/area: shared]

UX-DR153: Identifier and data honesty rules: no issue numbers, class names, or part codes without the part's name (the only exception is task check 2's full response). Recorded-sample figures are labeled "recorded" with their time. The screen never says OcuDocket holds a model. [Source: EXPERIENCE §Voice and Tone Rules; EXPERIENCE §Foundation "Language and public text"] [Build step: 0] [Screen/area: shared]

UX-DR154: Fixed strings, which sources quote and which must match exactly: "Data as of Friday, December 11, 2026"; "5 decisions" (fresh full plan); "Today", "This week", "Later"; "To do and watch"; "Try again"; "Enter the demo"; "Demo visitor"; "pack until expiry"; "at least as long as the longest delivery on record" [AMENDED 2026-12-13, Story 26.3, U-240 A-1 (DW-653): was "longer than any delivery on record"]; "stale"; "Task 3, humidity alerts: the storm warning". All other wording in EXPERIENCE.md is a working default, to be sourced from the catalog. [Source: EXPERIENCE §How to read "Fixed"; the Fixed marks throughout EXPERIENCE] [Build step: 0, 2a] [Screen/area: shared]

#### Journeys

UX-DR155: UJ-1 "Sam works the decision list on Monday morning" (local, full plan, guide off). Steps: sign in; read the as-of date and "5 decisions" without scrolling; open "Candy Canes (12 ct) are short today" and Approve (no dialog); notice with the pack list and "4 decisions"; open the pack list in the log; open stop-buying and its rows (172 lines, $343,457.50); Approve and agree; climax notice "…3 decisions left." with the count changed; keep the 3-week rule ("Recorded…"); Confirm "Remove expired stock" (5,091 → 1,766, KPIs changed, job "confirmed"); open the log. Failure paths: Approve fails (marked Failed, not counted); wrong option (the large-amount step is the only guard). Use as an E2E scenario; steps 2 to 5 need build step 3. [Source: EXPERIENCE §Key Flows UJ-1] [Build step: 2a, 3] [Screen/area: journey] [AMENDED 2026-12-12, Story 32.3, U-208/U-206]

UX-DR156: UJ-2 "Storm warning": a live warning-row appears without a reload above the recorded one, with when, how long, the exposed soft goods and the note, and no action. Failure path: the weather source is unreachable, so the humidity tile shows its last reading, then "stale" after 3 hours, and the health view shows attempts, errors and errors by type. [Source: EXPERIENCE §Key Flows UJ-2] [Build step: 2a, soft-goods, health-view] [Screen/area: journey]

UX-DR157: UJ-3 "Jordan installs and checks the four tasks" (local, guide on): one press per task-way. Run the example in task check 2 and compare with the README command. Task check 3 shows the recorded warning. Task check 4 shows its figures, a definition and the dashboard tab. Every row reads "Matches the README", and steps 5 to 8 show as done. Failure paths: "Changed since the last reset" still counts; "Differs" is shown, not hidden; the dashboard-account line appears if needed. [Source: EXPERIENCE §Key Flows UJ-3] [Build step: 1] [Screen/area: journey]

UX-DR158: UJ-4 "Alex completes one decision on the demo": "Enter the demo", then the header shows "Not due", the guide is at step 1 and the marker is on stop-buying. Steps 1 to 3 run with the large-amount step; the climax is about 5 s later; the header then shows the reset time; "Open it" leads to the log entry "By Demo visitor". Failure paths: everything already decided; another visitor approves first (refusal, and the guide moves on); a reset mid-route (banner once, still signed in); arriving during the daily install (proxy long-form page). [Source: EXPERIENCE §Key Flows UJ-4] [Build step: 2a] [Screen/area: journey]

UX-DR159: UJ-5 "Riley's assistant": an approval made through the MCP server makes the row vanish and the count drop on Sam's screen without a reload and with no message, and the log shows "Channel: MCP server" with the MCP account. Reverse case: an open decision turns read-only at the next check, and a press made before that check is refused. [Source: EXPERIENCE §Key Flows UJ-5] [Build step: 2a + MCP server] [Screen/area: journey]

UX-DR160: The judge's route, with a time budget totaling 4:15 plus 0:45 reserve. Arrive 0:15, step 1 0:15, step 2 0:45, step 3 0:25 (climax at 1:40), step 4 0:20, step 5 0:25, step 6 0:30, step 7 0:25, step 8 0:40, finish 0:15; Part 1 with arrival is 2:00. The rehearsal times the clean route (5 minutes or less) and a used-list route (7 minutes or less), and checks an opened decision and a task check at laptop height. Failure paths: used list, nothing open, a reset on the route, Approve failed or refused, and a "Changed" mark. [Source: EXPERIENCE §Key Flows "The judge's route"] [Build step: 1, 2a] [Screen/area: journey]

UX-DR161: "Sam returns to 21 days": Settings, choose 21, press "Change to 21 days" with no question; progress "Changing the minimum days to 21…"; the notice "Done. Minimum days: 14 → 21. Shippable stock: 70,248 units → 53,123 units."; the home shippable-stock tile marked "Changed" and the pack-first list updated; a new log entry. Failure paths: the change fails (still 14), or someone changed it first (refusal and the current value). [Source: EXPERIENCE §Key Flows "Sam returns to 21 days"] [Build step: 2a] [Screen/area: journey]

### FR Coverage Map

| FR | Epic(s) | What |
| --- | --- | --- |
| FR-1 | 1 | As-of date on every figure, set at install |
| FR-3 | 1, 4, 11 | Shell and sign-in (1); tasks one step away (4); first decision row in the first view (11) |
| FR-4 | 11 (9, 26) | Grouped, ordered decision list; five-decision order tested once Epics 23 to 25 merge |
| FR-5 | 11 (9) | What a decision shows |
| FR-6 | 11 (9) | Assumption notes beside numbers |
| FR-7 | 11 (9) | Rows behind the main number |
| FR-8 | 10 | Approve applies the action |
| FR-9 | 10, 11 | Large amount asks first (server, dialog) |
| FR-10 | 10, 11 | All or nothing, progress, plain failure |
| FR-11 | 10, 11, 3, 16 | Figures follow every action; raised once between resets |
| FR-12 | 10, 24 | Settled stays settled; remaining shortfall after cautious order |
| FR-13 | 13 | Shipping rule decision |
| FR-14 | 12 | Stop buying decision |
| FR-15 | 23 | Short today decision and pack list |
| FR-16 | 24 | Order short parts decision |
| FR-17 | 25 | Move suppliers decision |
| FR-18 | 11 | The strip |
| FR-19 | 14 | Remove expired stock job |
| FR-20 | 15 | Pack-first list |
| FR-21 | 26 | Chase overdue shipments job |
| FR-22 | 7, 11, 27 | Storm warning (7); in the strip (11); soft goods figure and its setting (27) |
| FR-23 | 10, 17 | Log entries and copies (10); log views (17) |
| FR-24 | 5 | Task 1 |
| FR-25 | 6 | Task 2 |
| FR-26 | 7 | Task 3 |
| FR-27 | 8, 5, 7, 16 | Step 1 KPIs: expiry, expired, late sales orders, revenue by basket, overdue shipments (8); on-time share (5); humidity (7); eighth KPI (16) |
| FR-28 | 4, 8 | Definition one step away |
| FR-29 | 8 | IRIS BI dashboards |
| FR-30 | 7 | Weather feed never breaks the screen |
| FR-31 | 20 | Health view |
| FR-32 | 1 | One-command install |
| FR-33 | 16 | Settings |
| FR-34 | 1 | Reset |
| FR-35 | 1 | IPM package |
| FR-36 | 18, 19 | Demo host and entry (18); demo script (19) |
| FR-37 | 18 (1) | Self-reset; the status call and header line are Epic 1's |
| FR-38 | 18 (1) | Exposure and uptime; the demo setting inside the instance is Epic 1's |
| FR-39 | 21 | Second dataset |
| FR-40 | 28 | Back-test |
| FR-41 | 1, 2, 9 | Contract: sign-in and status (1); step 1 calls (2); step 2a calls (9); later calls with their epics |
| FR-42 | 29 | MCP read tools |
| FR-43 | 29 | MCP Approve |
| FR-44 | 29 | Canned request |
| FR-47 | 4, 5 to 8, 19 | Switch and frame (4); task steps (5 to 8); Part 1 and finish (19) |
| FR-48 | 4, 5 to 8 | Task-check mechanics (4); one check per task (5 to 8) |

The NFRs, the additional requirements (AR-n) and the UX design requirements (UX-DR-n) are assigned to stories in step 3. Cross-cutting ones (NFR-1 to NFR-13) become acceptance criteria in every epic they touch.

## Epic List

### How the epics run in parallel

The epics follow the architecture's lanes (AD-23): one skeleton lane, then for each build step a small contract epic that merges first, then one epic per lane. Two owner decisions of 2026-11-30 shape this list:

- The skeleton stays one epic and one lane, as AD-23 states it.
- The build step 2a contract work is split into three epics: a small contract epic (Epic 9) that merges first, then the server side (Epic 10) and the screen side (Epic 11) in parallel. The step 1 contract work follows the same pattern (Epics 2, 3, 4). Ownership of the seams that the spine gives to "the step 1 contract story" and "the step 2a contract story" is divided among those epics as each epic below states, and no other epic edits them.

Gate epics (2, 9, 22) carry little user value of their own. They exist so that the epics after them can be built side by side, and each is kept as small as its contract allows.

"Opens after" names the epics that must be merged before an epic starts. Epics with the same "opens after" can run as separate lanes. Each lane has its own instance (AD-23).

"Step 2a complete" means Epics 12 to 17 are merged, as the diagram below shows. It does not wait for Epic 18 (the online demo host) or Epic 19 (the guide's Part 1). An epic that also needs those names them.

```mermaid
flowchart LR
  E1[1 Skeleton] --> E2[2 Step 1 contract]
  E1 --> E18[18 Online demo host]
  E2 --> E3[3 Issues for warnings]
  E2 --> E4[4 Tiles, task checks, guide frame]
  E2 --> E6[6 Task 2 API]
  E4 --> E5[5 Task 1]
  E4 --> E6
  E3 --> E7[7 Task 3 humidity]
  E4 --> E7
  E4 --> E8[8 Task 4 KPIs, dashboards]
  E5 -. story 8.3 .-> E8
  E3 --> E9[9 Step 2a contract]
  E9 --> E10[10 Approve and Confirm]
  E9 --> E11[11 Decision list and strip]
  E10 --> K2a[12 to 17: kinds, jobs, Settings, log views]
  E11 --> K2a
  K2a --> E19[19 Guide Part 1]
  E7 --> E20[20 Health view]
  K2a --> P[21 to 29: planned work]
  P --> E30[30 Release]
  E19 --> E30
```

### Ownership rulings (owner-approved, 2026-11-30)

These settle what the story writers found the ownership table left open. They hold for every story.

**Changes to the epic list**

- O-1. The humidity KPI ("humidity now with the forecast peak") and its cube are Epic 7's (Story 7.4), not Epic 8's. Epic 8 owns the other step 1 warehouse KPIs except the on-time share. The grid of seven is complete when Epics 5, 7 and 8 have merged.
- O-2. The on-time share KPI and its cube are Epic 5's alone. Epic 8 reuses them and does not redefine them. Story 8.3, the dashboards, also waits for Epic 5, because the dashboard shows supplier figures.
- O-3. Epic 19 opens after all of Epics 12 to 17. Its full route needs the shipping rule, the pack-first list and Settings too.
- O-4. The soft goods categories setting is declared by Epic 27, with `STEP = "soft-goods"`. Epic 2 does not declare it.
- O-5. "Part short today" is an engine function of Epic 22 (Story 22.1). The overdue-shipment rule is Epic 2's (Story 2.2), and Epic 22 does not add it again.

**Epic 1 provides what later epics plug into**

- O-6. A seed-record declaration type: a declaration that names a file under `data/` and a custom object. The installer loads it after custom objects, only when its records are missing. Epic 7 adds the recorded sample's seed declaration, and nothing edits the installer.
- O-7. Install-time commands: the command base class carries a convention (for example a class parameter) that marks a command for the installer's first run. Epic 3 marks the recompute and the reconcile with it.
- O-8. The areas generator also collects each area's `guide` file into a generated list. Epic 4's guide strip reads that list.
- O-9. The header has a slot for the guide switch. Epic 4 fills it.
- O-10. The configuration class reads the weather fetch interval and the weather source's address as `OCUDOCKET_` values. Tests point the address at a stand-in.
- O-11. The bridge `OcuDocket.Rules` has an entry point for a tool in `ocudocket_tools` (the generator, the back-test).
- O-12. CI finds tests by folder convention, `mcp/` included, in a job with Node.
- O-13. The decision count and the line "You decide everything" are Epic 11's (`decision-count`). Epic 1 leaves their slot. FR-3's line therefore arrives with step 2a.
- O-14. The README's "tested on", image size and download time are in a `docs/readme/` file of Epic 30's own. Epic 1's install file does not state them.
- O-15. Story 1.1 stays as written, with a thin capture and restore so it can measure the restore time on the CI runner. Story 1.3 hardens it.

**Contract epics and shared files**

- O-16. A contract epic (2, 9, 22) may add error codes to Epic 1's list of codes in `contract/`, and may edit other owned files it names in its story, as AD-23 allows. Story 9.2 extends Epic 3's shape class. Story 22.2 extends Epic 1's instance dataset reader to read `ocuChasedTime`.
- O-17. Epic 9 adds `contract/` files for `decisions`, `log`, `strip` and `settings`, and declares the "Large amount" setting (Story 9.2), which the server's "asks first" flag needs.
- O-18. Epic 9 fixes the shape of a log entry in the contract. Epic 10 creates the decision log table and the change journal table.
- O-19. Epic 9's engine also holds the deadline group and the order of decisions, the stock that expires unused under a given minimum days, and the longest delivery to a store with the shelf life it leaves. No kind adds an engine function.
- O-20. Epic 10's log store and `Decisions` area keep and serve a record attached to a log entry (a pack list) as an opaque block under the contract. Epic 22 adds the block's shape and the component that shows it, and edits no Epic 10 file.
- O-21. The two Confirm-table items of the step 2a contract ("two withdrawals in one reconcile", "more than two presses at once") are checked in Stories 10.7 and 10.5, which have the test-only kind and job.

**Screen components**

- O-22. Epic 4's `kpi-tile` has a "changed" state as an input (UX-DR78). Epic 11 owns the screen-wide record of the figures a person's own action moved, which sets that state on any view.
- O-23. Epic 4's guide finish renders its lines from the guide files and the recorded results. Epic 19's guide files supply Part 1's lines, and Epic 19 edits no Epic 4 file.
- O-24. Views report guide step events through Epic 4's guide frame (for example: decision open, Approve applied, Confirm applied, log open, task check loaded, task 2 call answered). Epics 11 and 17 send their events, so Epic 19 adds guide files only.
- O-25. Epic 11 owns `decision-detail` and `option-block` with their read-only, chosen and failed states, including a settled decision opened from its own address. Epic 17 owns the route from a log entry into that view, with the back-link "Decision log".
- O-26. The optional soft goods block is rendered when present by Epic 7 (task check 3) and by Epic 11 (`warning-row` in the strip). Epic 27 adds no file under `web/`.
- O-27. Epic 11's `figure-rows` renders a row's clock-time field (a chased mark) through the shell's one clock helper.

**Tasks, kinds and checks**

- O-28. The task-check comparisons for tasks 1 and 4 are served by the `Kpi` area's generic serving (Story 4.1), driven by the KPI declarations and the `expected/` files. Epics 5 and 8 add no route.
- O-29. `OcuFeedEvent` records the attempt's outcome: good, no answer, refused connection, or an answer that could not be read (Story 2.3).
- O-30. The expected number of open decisions, and the five-decision order, are worked from the loaded kinds' `expected/` files. No file states the order itself.
- O-31. Epic 28 has its own `expected/` file for the back-test's figures.
- O-32. The back-test's "ship date plus 3 days" (with no as-of clamp) is the back-test's own measure, kept in its module. It is not the glossary's estimated arrival, and it does not wait for step 3.
- O-33. Switching steps on in `release/steps` is a step of the release procedure (Story 30.5), not of a story.
- O-34. Epic 7 includes the seed declaration that loads the recorded sample (O-6), records the sample's values and the rule for a humid period already under way, and reports both for the PRD.
- O-35. Epic 18's scheduled job reads the open-decision count from the loaded kinds' `expected/` files (O-30).
- O-36. Epic 20 counts errors by the outcome types of O-29.

### Phase 0: build step 0 (must ship)

#### Epic 1: One command to a signed-in Sam's screen

A juror runs one command on a machine with Docker, sees each install check pass, signs in with the printed account, and sees Sam's screen with the as-of date. The person running it can reset it to the state just after the install with one command, or install it into a running instance with the InterSystems Package Manager. Every seam the later epics build on exists with its final name and one thin working example, pinned by a signature test, and CI runs the fast test tiers on every change and the issue-flow, browser and install tiers on merge (AD-22).
**FRs covered:** FR-1, FR-3 (shell, sign-in, sign-out, tab rules, plain text), FR-32, FR-34, FR-35, FR-41 (sign-in, envelope, errors, status call, contract layout)
**Opens after:** nothing. **Lane:** one (AD-23, owner decision).

### Phase 1: build step 1, the four contest tasks (must ship)

#### Epic 2: Step 1 contract: the shapes and engine the four tasks share (gate)

The API contract gains the calls for KPIs, the next-expiring lot and humidity, with the warning part of the shared item shape (AD-28). The custom objects for humidity readings, humid periods and feed events are declared. The step 1 engine functions exist with tier 1 tests against the frozen reference figures: stock, the can-ship rule, the next-expiring lot, on-time share, longest delivery on record and the 48-hour look-ahead. The expected-answers layout is in place.
**FRs covered:** foundations of FR-24 to FR-27 and FR-30; FR-41 (step 1 calls)
**Opens after:** Epic 1.

#### Epic 3: Warnings raised and withdrawn as the product's own issues

A warning that OcuDocket detects becomes an issue in the product, raised by the product's KPI, analyzed by the product, and withdrawn when its condition passes, with nothing left behind. This epic owns the candidate head, the one recompute, the candidate writer, the reconciler and its timer, the analysis item with no task, the queue's poll interval, and the class that turns a head record into the shared shape.
**FRs covered:** FR-11 and FR-22 foundations (raised once between resets, withdrawn cleanly); NFR-11 (documented calls only)
**Opens after:** Epic 2. Runs beside Epics 4 and 6.

#### Epic 4: KPI tiles, task checks and the guide's frame

Sam's screen shows warehouse KPI tiles with their definitions one step away. With the guide on, a juror sees the guide strip, the four ways into the tasks under the contest's names, and a task check that puts the README's expected answer beside each figure with a match, changed or mismatch mark. A switch hides the guide and every contest word with it. This epic owns the KPI plug-in, the one reader of KPI figures, `kpi-tile`, `kpi-definition`, `task-check` with its three marks, the guide strip with its switch and the collection of guide steps.
**FRs covered:** FR-3 (tasks one step away), FR-28 (definition mechanism), FR-47 (switch, frame, Part 2 collection), FR-48 (task-check mechanics)
**Opens after:** Epic 2. Runs beside Epics 3 and 6.

#### Epic 5: Task 1, supplier performance KPI

Sam, or a juror, sees each supplier's on-time share as a KPI over OcuDocket's own cube, with its counts, its definition and task check 1 matching the README.
**FRs covered:** FR-24; FR-48 (task check 1); FR-47 (guide step 5)
**Opens after:** Epic 4.

#### Epic 6: Task 2, the next-expiring-lot API

A caller asks OcuDocket's REST API for the lot of a part that expires next, skipping expired stock and lots too soon to ship, and gets the lot or a reason. Task check 2 makes the real call and shows the copyable command.
**FRs covered:** FR-25; FR-48 (task check 2); FR-47 (guide step 6)
**Opens after:** Epic 2 for the API call; its task check story needs Epic 4.

#### Epic 7: Task 3, humidity alerts and the storm warning

OcuDocket takes in the weather forecast through the product's production, in Embedded Python, and the product raises one issue for each humid period, shown as the storm warning with its source and time. The recorded sample makes task 3 work with no network, and a failed weather source never breaks the screen.
**FRs covered:** FR-26, FR-30, FR-22 (without the soft goods figure), FR-27 (the humidity KPI); FR-48 (task check 3); FR-47 (guide step 7)
**Opens after:** Epics 3 and 4.

#### Epic 8: Task 4, the warehouse KPIs and IRIS BI dashboards

Sam sees the warehouse KPIs beneath the decision list, each defined in the product's KPI framework over a cube, and opens IRIS BI dashboards whose figures agree with them. This epic owns five of the seven step 1 KPIs; the on-time share is Epic 5's and the humidity KPI Epic 7's (O-1, O-2).
**FRs covered:** FR-27 (five of the seven step 1 KPIs), FR-28, FR-29; FR-48 (task check 4); FR-47 (guide step 8)
**Opens after:** Epic 4. Story 8.3, the dashboards, also waits for Epic 5 (O-2).

### Phase 2a: build step 2a, deciding on expiring stock (must ship)

#### Epic 9: Step 2a contract: decisions, jobs and the decision log (gate)

The API contract gains the decision list, one decision, Approve, the strip, Confirm and the decision log, with the rest of the shared item shape (AD-28). `OcuCandidate` and the "Large amount" setting are declared, the log entry's shape is fixed in the contract (Epic 10 creates the tables, O-18), and the day-by-day engine (supply against need, cover, short parts) passes its tier 1 tests against the frozen figures.
**FRs covered:** foundations of FR-4 to FR-7, FR-13, FR-14, FR-18, FR-23; FR-41 (step 2a calls)
**Opens after:** Epic 3. Runs beside Epics 5 to 8.

#### Epic 10: Approve and Confirm, applied all or nothing and logged

An Approve or a Confirm from any channel goes through the product's issue flow or the change item, applies its action through the data API in full or not at all, refuses a press on anything no longer open, and leaves a decision log entry with who, when, the channel and the effect before and after. This epic owns the executor and the change journal, the decision half of the analysis process, the workflow item, press handling for Approve and Confirm, and the decision log store with its copy of each settled decision.
**FRs covered:** FR-8, FR-9 (server side), FR-10, FR-11, FR-12, FR-23 (entries and copies)
**Opens after:** Epic 9. Runs beside Epic 11.

#### Epic 11: Sam's decision list, the opened decision and the strip

Sam sees the open decisions grouped by deadline and ordered by money at risk, opens one to read its options, recommended option, reason and assumption notes, opens the rows behind its main number, approves with progress and a plain result, and agrees first to a large amount. The "to do and watch" strip shows jobs and warnings apart from the list, with the storm warning in it. Built against the contract with fixtures. This epic owns the decision and strip components, the large-amount dialog, `figure-rows`, `assumption-note` and the changed-figure mark.
**FRs covered:** FR-3 (first decision row in the first view), FR-4, FR-5, FR-6, FR-7, FR-9 (dialog), FR-10 (progress, failure, changes stopped), FR-11 (marks, refusal), FR-18, FR-22 (its place in the strip)
**Opens after:** Epic 9. Runs beside Epic 10.

#### Epic 12: The "stop buying" decision

Sam cancels, defers or keeps the purchase order lines for parts already covered, and sees the value on order for covered parts fall from $415,894.50 to $72,437.00.
**FRs covered:** FR-14
**Opens after:** Epics 10 and 11.

#### Epic 13: The shipping rule decision

Sam keeps the 3-week rule or relaxes it to 14, 7 or 0 days, seeing what each saves and the shelf life it leaves stores.
**FRs covered:** FR-13
**Opens after:** Epics 10 and 11.

#### Epic 14: The "remove expired stock" job

Sam confirms the removal of expired stock, with the packaging lot left out and explained.
**FRs covered:** FR-19
**Opens after:** Epics 10 and 11.

#### Epic 15: The pack-first list

Sam sees which lots to pack first this week, by the same rule as the next-expiring-lot API.
**FRs covered:** FR-20
**Opens after:** Epics 10 and 11.

#### Epic 16: Settings, and shippable stock as the eighth KPI

Sam sees every setting that changes a figure beside the figures it affects, changes the minimum days at any time with no question and a log entry, and sees shippable stock under the current minimum days as the eighth warehouse KPI.
**FRs covered:** FR-33; FR-27 (eighth KPI); FR-11 (figures follow a settings change)
**Opens after:** Epics 10 and 11.

#### Epic 17: The decision log views

Sam reads every approved decision, confirmed job and settings change, newest first, and opens a settled decision read-only from the copy kept with its entry.
**FRs covered:** FR-23 (views)
**Opens after:** Epics 10 and 11.

#### Epic 18: The online demo host

A visitor reaches the online demo over TLS, behind a password gate until the release, and sees only Sam's screen, the API and the dashboard viewer. The demo restores itself when the list is due to start fresh, comes back by itself after a crash, installs again once a day, and a scheduled check tells the owner when it is down or wrong. The one-button sign-in and the shipped accounts are the skeleton's installer work under the demo setting (Epic 1). This epic owns `demo/` and nothing inside the instance.
**FRs covered:** FR-36 (gate, one-button entry through the proxy), FR-37, FR-38
**Opens after:** Epic 1. It needs only the status call and the demo setting, so it can start in phase 1, while must-ship lanes keep first claim on runners. Its 10-visitor measurement and dashboard license test wait for Epic 8, and its route checks for Epic 12. The owner approves the server's price before it is bought.

#### Epic 19: The guide's Part 1, the demo script

A juror or visitor follows the demo script: open the decision the guide names, read its recommendation, approve it, and open the decision log, then moves on to the four tasks and finishes the whole guide in 5 minutes or less.
**FRs covered:** FR-47 (Part 1, named-item order, finish), FR-36 (demo script)
**Opens after:** Epics 12 to 17 (O-3).

### Planned work, cut from the end if time runs out (PRD section 9.2 order)

#### Epic 20: Data feed health view

A person running OcuDocket sees how the weather feed is doing: errors by type, total errors and total attempts since the latest reset, built as a cube, a KPI and a place on Sam's screen (Ideas Portal idea DPI-I-772).
**FRs covered:** FR-31
**Opens after:** Epic 7. Target: complete with step 2a. The idea's status is checked again before it starts.

#### Epic 21: The second dataset and its generator

A person installing OcuDocket chooses a generated second dataset with one setting and sees a decision list for it, showing the decisions come from rules.
**FRs covered:** FR-39
**Opens after:** Epics 12 to 19 (step 2a complete, and Epics 18 and 19) and the bonus definition published.

#### Epic 22: Step 3 contract: order lead time, order-by date, supplier choice (gate)

The engine gains the order lead time, the order-by date, the supplier choice, the estimated arrival and "part short today" (O-5); the contract gains the pack-list block; the `ocuChasedTime` attribute is declared.
**FRs covered:** foundations of FR-15 to FR-17, FR-21
**Opens after:** Epics 12 to 17 (step 2a complete).

#### Epic 23: The "short today" decision and the pack list

Sam shares a part that is short today among the sales order lines that need it, and opens the resulting pack list from the decision log.
**FRs covered:** FR-15
**Opens after:** Epic 22.

#### Epic 24: The "order short parts" decision

Sam orders the short parts in full, for a shorter period (when that orders something and less than the full order), or not at all [AMENDED 2026-12-12, Story 32.2, U-208], and sees the week-by-week supply against need.
**FRs covered:** FR-16; FR-12 (remaining shortfall after the cautious option)
**Opens after:** Epic 22.

#### Epic 25: The "move suppliers" decision

Sam moves purchase order lines away from unreliable suppliers.
**FRs covered:** FR-17
**Opens after:** Epic 22.

#### Epic 26: The "chase overdue shipments" job

Sam sees the overdue shipments and marks them as chased, and every shipment on the way shows its estimated arrival.
**FRs covered:** FR-21
**Opens after:** Epic 22. The full five-decision order of FR-4 is tested when Epics 23 to 25 have merged.

##

## Epic 27: The storm warning's soft goods figure

The storm warning also shows the shippable stock of soft goods exposed, in units and dollars by category. The soft goods categories setting arrives with it (O-4).
**FRs covered:** FR-22 (soft goods figure)
**Opens after:** Epics 12 to 17 (step 2a complete).

#### Epic 28: The published back-test

A reader sees how well the estimated arrival performs against the delivery record, reproducible with one command.
**FRs covered:** FR-40
**Opens after:** Epics 12 to 17 (step 2a complete).

#### Epic 29: The MCP server and the canned request

A developer reads the decision list and approves a decision from an MCP client, and runs one command with no model that shows it working.
**FRs covered:** FR-42, FR-43, FR-44
**Opens after:** Epics 12 to 17 (step 2a complete). It depends only on the contract and a running stack, so it takes nothing from Epics 20 to 28.

### Release

#### Epic 30: Release: the README, the rehearsal and the listing

A juror reads a README that installs as written, finds one step and one expected answer for each of the four tasks and the bonus table, and the entry is released on time with the IPM package published and a clean-machine rehearsal behind it. Each earlier epic writes its own `docs/readme/` file; this epic assembles and checks them and adds the parts that belong to the whole entry.
**FRs covered:** NFR-16, NFR-15 (release procedure), README parts of FR-1, FR-12, FR-25, FR-26, FR-31, FR-32, FR-34, FR-35, FR-39, FR-40, FR-41, FR-44
**Opens after:** Epic 19 for the must-ship release; it takes in whatever planned epics have merged by the feature freeze.

### Stretch

#### Epic 31: The Tableau workbook (the BI stretch)

Sam opens a Tableau workbook from the repository against a local install, picks a supplier, sees that supplier's late shipments and the orders they hold up, and decides whom to call. The build supplies three named read-only SQL views, a read-only SQL account and the workbook file; the Tableau Desktop steps on the Mac are the Contest Planner's.
**FRs covered:** FR-49
**Opens after:** Epic 8 (the on-time KPI and the Superset read-only account it sits beside). The first stretch: it starts in the first free lane while the Contest Planner confirms margin, ahead of any other stretch; it never displaces a merge condition or the release path, and it pauses first if the margin goes negative. [AMENDED 2026-12-09, Epic 31 added, owner decision relayed by the Contest Planner ("Make BI the first stretch for OcuDocket"); placement, number and lane are the orchestrator's]

## Epic 1: One command to a signed-in Sam's screen

A juror runs one command on a machine with Docker, sees each install check pass, signs in with the printed account, and sees Sam's screen with the as-of date. The person running it can reset it to the state just after the install with one command, or install it into a running instance with the InterSystems Package Manager. Every seam the later epics build on exists with its final name and one thin working example, pinned by a signature test, and CI runs the fast test tiers on every change and the issue-flow, browser and install tiers on merge (AD-22).

### Story 1.1: Install OcuDocket with one command and read its status call, run by CI from the release tree

As a developer building OcuDocket,
I want the repository tree, the one IPM package, the compose file, `install.sh`, a thin capture and restore, an instance that answers the status call, and a CI pipeline that runs the README's install from the release tree on every merge,
So that every later story lands on an install path and a pipeline that already work end to end, and the x64 Linux install time and the restore time on the CI runner are known before any lane opens.

**Requirements:** FR-32, FR-34 (thin), FR-41 (sign-in, status), AR-1, AR-2, AR-9, AR-11, AR-12, AR-18, AR-19, AR-21, AR-22, AR-23, AR-25, AR-72, AR-73, AR-74, AR-97, AR-101, AR-102, AR-105 (assembly); NFR-2, NFR-8, NFR-10, NFR-11, NFR-12, NFR-13

**Acceptance Criteria:**

**Given** a clone of the repository
**When** its tree is listed
**Then** it holds the spine's source tree: `module.xml`, `docker-compose.yml`, `Dockerfile`, `install.sh`, `reset.sh`, `.env.example`, `docker/`, `src/OcuDocket/` with the folders Core, Rules, Product, Store, Flow, Api, Text, BI, Ops and Test, `python/ocudocket/` with `engine/`, `kinds/`, `jobs/` and `warnings/`, `python/ocudocket_io/`, `python/ocudocket_tools/`, `python/tests/`, `contract/`, `data/`, `expected/`, `release/steps`, `web/`, `mcp/`, `demo/`, `docs/readme/` and `ci/`
**And** `release/steps` lists the step `0`
**And** line endings are LF, and `.env`, generated files, `irislib/` and `irissys/` are ignored by git
**And** no class of ours is in a `%`, `SC`, `Ens` or `EnsLib` package, and nothing is added to or loaded from the reference folders

**Given** a machine with Docker, the required image (`containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`) present and no `.env`
**When** the person runs `./install.sh`
**Then** it checks that Docker runs (and stops with a plain message when it does not), picks a free host port once and pins it in `.env`, starts the stack, waits for ready, and prints the address of Sam's screen with its trailing slash and the name of the account
**And** `install.sh` holds no install logic: everything inside the instance is done by the package's installer

**Given** the default host port is already taken
**When** `./install.sh` runs
**Then** it does not fail: it uses another free port and prints that address
**And** no host port is hard-coded anywhere except the compose file's default for a start with no `.env`

**Given** a machine with no bash and no `.env`
**When** the person runs `docker compose up -d`
**Then** the stack starts on the default port and answers at the default address

**Given** the compose file
**When** it is read
**Then** it has one service on the required image and one volume, whose durable folder (`ISC_DATA_DIRECTORY`) and sibling folder both live on that volume, and the restart policy is `unless-stopped`
**And** the `Dockerfile` is thin: it copies the package and the pinned IPM 0.10.10 release file and makes the volume's root

**Given** the container's first start
**When** the after-start command (`--after`) runs
**Then** it loads the pinned IPM release file offline, then loads the package from `module.xml` into the `SC` namespace, which runs the installer
**And** the installer call after the compile phase creates the roles `OcuDocket_User` and `OcuDocket_App` before the package manager creates the application `/ocudocket/api` that names them
**And** `/ocudocket/api` uses password authentication with the platform's tokens turned on and no server session (a dispatch class parameter), and carries a resource that only `OcuDocket_User` holds
**And** the installer creates Sam's account from the install's configuration values (`OCUDOCKET_` prefix; name and password, with defaults this story fixes and the README states), holding the one role `OcuDocket_User`

**Given** an installed instance
**When** a client signs in with the platform's call at `/ocudocket/api/login` and calls `GET /ocudocket/api/v1/status` with the access token
**Then** the answer is an envelope stating the as-of date (default `2026-12-11`, from one configuration value), the dataset and the state version, with the payload under `data`
**And** the payload states the state version, the time the saved copy was taken, the number and time of the latest restore, and the server's time, read through the one clock method in `OcuDocket.Core`
**And** the same call with no token answers a bare 401 with an empty body, and the same call with HTTP Basic credentials answers 200

**Given** the first start on a new volume, with no saved copy
**When** the installer has finished
**Then** the after-start command writes the flag `capture` and signals process 1 to stop, the restart policy brings the container back, and the before-start command (`--before`) copies the whole durable folder into the sibling folder and writes the capture time and the first reset number (that time in seconds)
**And** the after-start command then writes the ready marker, and the container's health check reports healthy only once the marker exists

**Given** a running install
**When** the person runs `./reset.sh`
**Then** it writes the flag `restore` and restarts the container, the before-start command copies the saved copy over the durable folder, adds one to the reset number and writes its time, and the status call shows the new number
**And** something created after the capture (a test account, as in E-58) is gone after the restore

**Given** a merge (the install tier runs on merge, AD-22; where PRD FR-35 says "on every change", the spine's tiers apply)
**When** CI runs
**Then** a release-tree job assembles the release tree, including `README.md` assembled from the files under `docs/readme/`, and an install-tier job on an x64 Linux runner runs every command of the README's install section, in order and unchanged, from that tree
**And** the install time is measured from the command's start to ready with the image present, and the job fails over 5 minutes
**And** the job ends with the install check: sign in, read the status call, and compare its as-of date with the configured one
**And** the job then runs `./reset.sh`, measures the time until the status call answers again, and fails over 60 seconds
**And** no AI model and no API key are configured in CI

**Given** the Confirm table of the spine
**When** this story ends
**Then** the architecture addendum records: the x64 Linux install and its time; the restore time on the CI runner; the capture started by the after-start command with no host script, and the first start with no saved copy; and the token application declared in the package's manifest
**And** the run times of the CI jobs are given to the Contest Planner for the deferred runner choice

**Given** the README files under `docs/readme/`
**When** this story ends
**Then** the install file gives the one command, the address and the account, says that Windows through WSL 2 is not tested, and gives `docker compose up -d` and the default address for a machine with no bash
**And** the install file does not state what the install was tested on, the image's size or its download time, which are in a `docs/readme/` file of Epic 30's own
**And** a reset file gives `./reset.sh` as the reset command
**And** neither holds an absolute path from a machine, and both use US spelling

### Story 1.2: Plain words and one error shape: the text catalogs, the contract layout, the router and the envelope

As a developer building OcuDocket,
I want the API contract's layout with its common file and list of codes, the router with the area base class, the envelope, the one error writer, and the text catalog base with its renderer and formatter,
So that every later area writes its calls into one contract and every sentence and figure comes from one place, in one shape.

**Requirements:** FR-1, FR-41, AR-38, AR-50, AR-61, AR-62, AR-63, AR-64, AR-67, AD-14, AD-15; NFR-6, NFR-13; UX-DR146, UX-DR149, UX-DR151, UX-DR152, UX-DR153, UX-DR154

**Acceptance Criteria:**

**Given** the folder `contract/`
**When** it is read
**Then** it holds one OpenAPI 3.1 file for each area and one common file
**And** the common file declares the platform's three sign-in calls as the platform documents them (`/ocudocket/api/login`, `/refresh` with its `grant_type`, `/logout`), the channel header `X-OcuDocket-Channel` with the values `screen` and `mcp`, the envelope, and the error shape (`code` and plain `message`)
**And** one list in `contract/` holds the error codes that a state of the screen depends on, among them the one code for a press on anything that is not open

**Given** the status area's contract file
**When** it is read
**Then** it declares every field of AD-14's status call: the state version, the saved copy's time, the number and time of the latest restore, the instant the list next starts fresh or that nothing is due, whether changes are stopped, the server's time, and the features present (area path prefixes, kind, job and warning ids, `soft-goods`)
**And** no later epic adds a field to it

**Given** a change to `contract/`
**When** CI runs
**Then** the files are linted, bundled into one machine-readable file for publication, and checked for kebab-case paths and camelCase fields

**Given** a class extending `OcuDocket.Api.Area` with its path prefix
**When** a call arrives under `/ocudocket/api/v1`
**Then** the router finds the area by subclass query and forwards by prefix, so a new area is one new class and no shared list is edited (proven with a test-only area, tier 2)
**And** a path that no area serves answers the error shape with a code, never a raw error

**Given** any OcuDocket call
**When** it answers
**Then** the answer is an envelope with the as-of date (raw `YYYY-MM-DD` and its display text from the formatter), the dataset and the state version, and the payload under `data`, with every row and no paging
**And** the status call fills every field from the seams that exist now, truthfully: nothing due (no press exists yet), changes not stopped, and the features listing the loaded areas' prefixes

**Given** an error raised inside an area
**When** the call answers
**Then** the one error writer answers a stable `code` and a plain `message` from the catalog, and no raw error, stack or internal identifier reaches the caller
**And** a refused sign-in or a missing token stays the platform's bare 401, the one exception

**Given** `OcuDocket.Text.Catalog` and a subclass for an area or kind
**When** a key `<area or kind>.<thing>.<part>` is rendered
**Then** the renderer returns one plain string with no clock time in it, and a figure that must stand out is its own field carrying its display text and its raw value
**And** catalog entries are held in a form a build can read from the source files without an instance, so the screen's strings generator can read them

**Given** the formatter
**When** tier 2 tests format values
**Then** dollars always show cents with thousands separators (`$96,135.00` [AMENDED 2026-12-08, owner answer U-134: the engine's figure, as the screen shows it]); units and counts have thousands separators and a singular noun for 1 (`1 lot`); a share shows one decimal with its two counts (`63.7% (186 of 292)`); humidity shows whole percent; a date shows the long US form with its year (`Friday, December 11, 2026`); a deadline shows its short form (`Today, December 11` for the as-of date, otherwise `Sunday, December 13`); a before-and-after pair uses an arrow
**And** money is a decimal string across every boundary, never a float

**Given** text written to the product's issue and option records
**When** the renderer writes it
**Then** it is cut to the product's field sizes (128, 64 and 512 characters) and gives any clock time in UTC, saying so

**Given** every catalog entry
**When** a tier 1 check runs
**Then** it fails on a word that UX-DR149 bans, with the exceptions it lists, and on an exclamation mark
**And** the fixed strings the shell needs are entries spelled exactly as fixed: "Data as of {date}", "Try again", "Enter the demo", "Demo visitor"

**Given** the README files under `docs/readme/`
**When** this story ends
**Then** an API file says that every call needs a sign-in on every install, names the platform's three sign-in calls, gives a working one-command example of the status call with HTTP Basic, and says where the published contract is

### Story 1.3: Restores and stacks that are safe to repeat: the hardened capture and restore, the ready marker and `ci/stack.sh`

As a developer building OcuDocket,
I want the before-start and after-start commands hardened, one ready check, and `ci/stack.sh` as the only way a lane or a test starts, restores or reloads an instance,
So that every lane has its own instance that returns to the installed state in seconds, and a failed copy never leaves an instance that will not start.

**Requirements:** FR-34, AR-20, AR-21, AR-22, AR-23, AR-24, AR-25, AR-26, AR-27, AR-96, AR-102, AD-7, AD-12, AD-17, AD-23; NFR-8

**Acceptance Criteria:**

**Given** any start of the container
**When** the before-start command runs
**Then** it first removes the ready marker, then acts on the flag: `capture` copies the durable folder to the saved copy and writes the capture time and the first reset number; `restore` copies the saved copy over the durable folder, adds one to the reset number and writes its time; no flag copies nothing
**And** every copy is made under a temporary name and renamed when complete, and the flag is removed only after the copy
**And** it writes nothing to standard error and always exits 0

**Given** a capture or a restore whose copy is forced to fail (install tier)
**When** the container starts
**Then** the earlier folder and the flag stay, the failure is written to the log in the sibling folder, and the container still starts

**Given** the after-start command
**When** it starts on a volume that has a saved copy
**Then** it loads nothing, refuses a package version that differs from the installed one with a plain message, and writes the ready marker last
**And** with the flag `capture` still present it installs nothing and writes no marker
**And** it writes nothing to standard error

**Given** the one method in `OcuDocket.Core` that answers "ready"
**When** it is called
**Then** on the Docker path it answers whether the ready marker exists, and on the IPM path whether the installer has ended
**And** the container's health check reads the marker

**Given** a saved copy
**When** it is restored any number of times, and when the demo's daily install later captures a new volume
**Then** the reset number never repeats: it starts at the capture time in seconds, lives outside the saved copy, and grows by one per restore

**Given** a running install and `./reset.sh`
**When** the reset runs
**Then** the status call answers within 60 seconds of the reset starting, the as-of date is unchanged, and what was created after the capture is gone
**And** `reset.sh` is the only writer of the flag `restore`, and nothing inside the instance starts a restore

**Given** `ci/stack.sh`
**When** a lane or a test starts a stack
**Then** the compose project is named after the worktree, the wrapper picks a free port, it caps how many stacks start at once on one machine with no machine-wide lock, and fixed test ports stay below the ephemeral range
**And** it can start, stop and restore a stack, and a test that needs a clean state starts from a restore
**And** when an install stops naming a check, `ci/stack.sh` starts again on a new volume

**Given** a stack with a saved copy and changed source
**When** `ci/stack.sh reload` runs
**Then** it restores, loads the package, restarts the instance, runs the whole installer, and captures again, and the status call shows the new capture time
**And** no ready marker is written between that restore and the start after the new capture

**Given** the Confirm table of the spine
**When** this story ends
**Then** the architecture addendum records: a new volume taking its ownership from the folder the image creates; a container re-created on the same volume keeping its durable folder, saved copy and reset number; a token issued before a restore, used after it; and a saved copy 36 hours old (and the oldest one reachable before the release for a local install), with what the product's two daily tasks do to it
**And** the 36-hour run is started by this story and its result is added when it ends, and the Contest Planner is told if it fails

**Given** the README's reset file under `docs/readme/`
**When** this story ends
**Then** it says that a reset restores the copy saved at the end of the install, keeps the as-of date, clears everything since, makes the screen usable again within 60 seconds, and that for those seconds the screen shows the failure notice with "Try again"
- DW-2: A failed capture or restore keeps its flag and after-start writes neither the ready marker nor a failed message, so install.sh and reset.sh wait out their limit with no reason (ledger; routed by harvest 2026-11-30)

### Story 1.4: Sam's screen built by four generators and served by the instance

As a developer building OcuDocket,
I want the Angular app under `web/`, its four generators, and the anonymous `/ocudocket/` application serving the built bundle,
So that every later screen area is one folder the build finds, using tokens, strings and API types that cannot drift from their sources.

**Requirements:** FR-41 (no call outside the contract), AR-9, AR-11, AR-72, AR-78, AR-79, AD-14, AD-18; UX-DR1, UX-DR146

**Acceptance Criteria:**

**Given** `web/`
**When** it is built
**Then** it is Angular 22.3.0 with the CDK and no component kit, TypeScript 6.0.3, Vitest 5.1.2 for component tests and Playwright 1.65.1 for browser tests, built with Node.js 26 LTS, which is needed for build and CI only
**And** routes are hash routes, a view's address carries only the uid of what it shows, and selectors start with `ocu-`

**Given** a build
**When** the four generators run before it
**Then** the tokens generator emits the color, typography, spacing and radius tokens from the `DESIGN.md` front matter, accepting 6- and 8-digit hex, px and em values, and does not generate the front matter's component entries
**And** the strings generator emits the screen's fixed strings from the `OcuDocket.Text` catalogs
**And** the types generator emits the API types and the one client from `contract/`
**And** the areas generator collects, from each folder under `web/src/app/`, its routes file, the home-view slot it fills and the feature it needs
**And** the areas generator also collects each area's `guide` file into a generated list, which Epic 4's guide strip reads, so no epic edits the generator to add a guide step
**And** each generator fails the build when its output and its source drift

**Given** a test-only area folder under `web/src/app/`
**When** the app is built
**Then** its route, its slot and its `guide` file are found with no shared list edited (tier 1)

**Given** the screen's source
**When** a tier 1 check runs
**Then** it fails on any call to the API that is not through the generated client, and on any string in a template or component that is not from the generated strings

**Given** the repository
**When** CI checks what is tracked
**Then** no generator output and no built bundle is committed, and the release-tree job builds the bundle and carries it in the release tree

**Given** the package
**When** it installs
**Then** `module.xml` copies the built bundle into the instance, and the anonymous application `/ocudocket/` serves it through a REST dispatch class whose application role has read access to the `SC` database
**And** every file is served with its correct content type (font files included) and OcuDocket's own cache headers, and any deep path answers the index (tier 2)
**And** static files take no license unit (tier 2)

**Given** the README's install from the release tree
**When** the install-tier job runs it
**Then** the printed address, with its trailing slash, opens the built screen in Chromium

**Given** a package installed on an instance with a durable folder
**When** the container is re-created and the instance is restored
**Then** the architecture addendum records where the screen's bundle lands and that it survives both [AMENDED 2026-12-01, moved from Story 1.10, unattended ruling U-8]

### Story 1.5: The screen's look: tokens, light and dark, fonts, icons and the logo

As Sam,
I want the screen to follow my device's light or dark setting, in large, calm type, with the OcuDocket mark and name, and with nothing loaded from another site,
So that I can read it on a tablet in the warehouse or on a laptop, and it works where only OcuDocket can be reached.

**Requirements:** NFR-4, NFR-5, AR-78; UX-DR2 to UX-DR21, UX-DR125, UX-DR126, UX-DR134, UX-DR135, UX-DR143, UX-DR144

**Acceptance Criteria:**

**Given** the generated tokens
**When** the screen renders
**Then** the 24 mode color tokens and their `-dark` twins are applied exactly as the front matter gives them, and the screen follows `prefers-color-scheme` with no theme control (no `.theme-control`, and `data-theme` is not built)
**And** a tier 1 check fails on any hex value in a component or stylesheet outside the generated tokens

**Given** the brand colors
**When** the screen is checked
**Then** `brand-orange` colors only "Docket" in the wordmark, and `brand-navy`, `brand-teal` and `brand-offwhite` appear nowhere in the interface

**Given** the typography tokens
**When** text renders
**Then** the ten tokens (wordmark, display-lg, display, figure-lg, figure, title, body-strong, body, label, code) have the sizes, line heights and weights of the front matter, with letter-spacing -0.01em on the three Montserrat tokens and figure-lg
**And** all sizes are in rem from a 16 px root, and every height given for a bar, row, pill or control is a minimum height

**Given** the fonts
**When** the bundle is built
**Then** exactly three font files are bundled with their OFL 1.1 license texts (Inter Regular, Inter SemiBold, Montserrat Bold), the fallback stacks are as DESIGN gives them, and Montserrat Bold is preloaded so the wordmark never renders in a fallback face

**Given** the spacing, region, control, border and radius tokens
**When** components use them
**Then** they come only from the generated tokens, the focus ring is 3 px in `focus` at a 2 px offset and drawn inside a row's edge where a container clips it, and the screen is flat: no shadow, lift, glow, blur or gradient anywhere, and hover and press change only the fill

**Given** motion
**When** `prefers-reduced-motion` is set
**Then** nothing moves: the only two animations DESIGN allows (the progress-line's mark and the changed-figure fade) stand still or show no fill

**Given** the icons
**When** the bundle is built
**Then** only clock, check, triangle-alert, loader-circle, info, chevron-right, chevron-left and external-link from Lucide 1.84.0 are inlined, outline, in `currentColor`

**Given** the logo files in the repository's `logo/web/`
**When** the screen shows the mark
**Then** it shows `OcuDocket-Mark-light.png` in light mode and `OcuDocket-Mark-dark.png` in dark mode, 36 px high, with empty alt text and its clear space, never recolored, cropped or animated, and never the full logo or the tagline
**And** the wordmark is "OcuDocket" in the wordmark token, "Ocu" in ink and "Docket" in brand-orange, with no space, so a screen reader reads one word

**Given** the page
**When** it loads
**Then** it links `apple-touch-icon.png` and the favicons (`favicon.ico` 16/32/48, `favicon-32.png`, `favicon-16.png`) itself, `favicon.ico` is rebuilt from the two favicon PNGs, there is no web app manifest, and the tab title is the name followed by the tagline "Decision list for Supply Chain Orchestrator"
**And** a browser test in Chromium checks the favicons by program and finds no request to any host but the instance

**Given** every pairing in DESIGN's contrast tables
**When** the automated contrast check runs in both modes
**Then** text meets 4.5:1, and large text, control boundaries and meaningful marks meet 3:1, including line-strong on neutral-soft in dark (3.06) and orange-ink on action-soft in dark (4.61)

**Given** the mockups' stylesheet
**When** the look is built
**Then** it is built from `DESIGN.md` and `EXPERIENCE.md`, not from `mockups/ocudocket.css`, and nothing on UX-DR21's list is built

### Story 1.6: The shared components the shell owns

As a developer building OcuDocket,
I want one status pill, one pair of buttons, one link style, one back link, one progress line, one result notice with the failure notice, one banner, one empty-state line, one clock-time helper and one way to open content in place,
So that every later area uses the same parts with the same words and states, and no area makes its own.

**Requirements:** NFR-4, NFR-6, NFR-7, AR-82, AD-15; UX-DR22 to UX-DR29, UX-DR31, UX-DR37, UX-DR39, UX-DR40, UX-DR119, UX-DR120, UX-DR121, UX-DR123, UX-DR124, UX-DR127, UX-DR131, UX-DR132, UX-DR136, UX-DR142, UX-DR147, UX-DR148

**Acceptance Criteria:**

**Given** `status-pill`
**When** component tests render each tone (tier 1)
**Then** the tones neutral, recommended, success (with an optional check), warning (with a triangle) and guide render as UX-DR22 gives them, at least 28 high, with the word in `label`, never as a control and never in orange

**Given** `button-primary` and `button-secondary`
**When** component tests render them
**Then** each is a native button at least 44 high (48 when large), radius md, with the states UX-DR23 and UX-DR24 give
**And** the unavailable state, with its reason in words beside it, exists on `button-primary` only, and `button-secondary` has no disabled state
**And** where two buttons sit together, the one that changes nothing comes first in reading order

**Given** `figure-link` and `back-link`
**When** they render
**Then** every link has the link style (action-ink, body-strong, solid underline with a 3 px offset), and nothing else is underlined
**And** a standalone link has a touch target at least 44 high, and a link inside a sentence keeps its line height
**And** `figure-link` has the states closed and open with the words its caller passes from the catalog, and `back-link` has a chevron-left and is pulled 6 px up and left so its chevron aligns with the title

**Given** `progress-line`
**When** an action or a wait starts
**Then** it stands in the place of the button that started it within 1 second, so that button cannot be pressed twice, or where the awaited content will be
**And** it shows a spinner, one body-strong line with its count and a traveling bar, never fills and never shows a percentage, and changes its words once after 10 seconds to the second line its caller passes

**Given** `result-notice`
**When** it shows in the success or the warning tone
**Then** it is announced to assistive technology through a live region without taking focus, and it stays until the next action starts, a reset or a reload, never leaving on a timer

**Given** the failure notice
**When** something could not be loaded or done
**Then** it is a warning `result-notice` with no lead word, the sentence "OcuDocket could not load or do that." and a `button-secondary` "Try again"
**And** "Try again" repeats only the read the notice stands for, which its caller passes, and the component accepts no Approve, Confirm or settings change to repeat
**And** a variant for a press that got no answer adds "The decision log shows whether your action was applied." and the link "Open the decision log"
**And** it stands where the missing content or the pressed button would be, and is not held to one line

**Given** `banner`
**When** it renders
**Then** it is a full-width band with a line below, an icon-lg and one body sentence, in the neutral tone or the warning tone with an optional lead word, optionally ending with a right-aligned `button-secondary` "Close", and it pushes the page down rather than covering it

**Given** the empty-state line
**When** a container has nothing to show
**Then** it shows one body sentence in ink-muted inside that container, with no icon and no illustration

**Given** the clock-time helper
**When** it shows an instant from the API (tier 1, with a fixed time zone)
**Then** it shows the label on one line and the date with the time on the next, in the browser's time zone, in one form ("Wednesday, November 25, 2026, 5:00 AM EST"), and never inside a sentence
**And** its one other form, the time with its zone alone ("10:19 AM EST"), is used only for the time the list starts fresh
**And** it is the only place on the screen that formats a date or a time

**Given** content that opens in place
**When** its control is pressed
**Then** it opens directly under that control, pushes the rest down, closes only with the same control, may be open beside other such content, and shows "Loading…" or the failure notice while it loads or when it fails

**Given** every shared component
**When** tier 1 checks run
**Then** every word comes from the generated strings, long text wraps and is never cut with an ellipsis, hover changes only the look and reveals nothing touch cannot reach, nothing needs a gesture, and no region scrolls inside another
**And** each component's states are checked in light and in dark
- DW-38: Pin the rendered sizes of `ocu-icon`'s size classes now that a component uses it (ledger; routed by harvest 2026-12-02)

### Story 1.7: Sign in with the platform's tokens, stay signed in for one tab, and sign out

As Sam,
I want to sign in with the account the README gives, stay signed in when I reload my tab, be asked again in a new tab, and sign out when I am done,
So that the screen is mine in this tab, a reload never loses my place, and an ended session tells me plainly what happened.

**Requirements:** FR-3 (sign-in, tab rules, sign-out, configured account), FR-36 (the one-button screen), FR-41, AR-65, AR-73, AR-74, AR-80, AR-102, AD-14, AD-16; NFR-7, NFR-9; UX-DR45 (behavior), UX-DR49, UX-DR50 to UX-DR53, UX-DR154

**Acceptance Criteria:**

**Given** a local install
**When** the installer runs
**Then** it writes `/ocudocket/sign-in.json` with `demo` false (the demo setting's `true` form, with the shared account's `name` and `password`, arrives in Story 1.13)
**And** the screen reads that file before sign-in

**Given** a tab that holds no token
**When** it opens any address of the screen
**Then** it shows the sign-in and calls nothing but `sign-in.json` (browser test, checked on the network log)

**Given** the sign-in on a local install
**When** it renders
**Then** it is a column centered on canvas with one 440-wide container: the mark (by mode) and the wordmark, the title "Sign in to OcuDocket", a "Name" field and a "Password" field (each a label above a 48-high box) with a show-password control in the link style at the password field's right end, a large full-width `button-primary` "Sign in", and the muted line "Use the account from the README."
**And** it has no guide and no header controls

**Given** `sign-in.json` says `demo` true (component test with a fixture, tier 1)
**When** the sign-in renders
**Then** "Enter the demo" is a large full-width `button-primary` and the first control under the title, with the line "This is the shared online demo. One button signs you in as "Demo visitor".", "Sign in" under the fields is a `button-secondary`, and the README line is hidden
**And** pressing "Enter the demo" signs in with the name and password from `sign-in.json`

**Given** the sign-in
**When** a sign-in is checking, refused, or gets no answer
**Then** a `progress-line` "Signing in…" stands in the button's place; a refusal shows the warning notice "That name or password is not right. Check the account in the README and try again." (its first sentence alone on the demo) and keeps the name; no answer shows the failure notice

**Given** a refused sign-in in Chromium
**When** the browser test presses "Sign in" with a wrong password
**Then** the app's own message shows and no browser dialog appears
**And** the result is recorded in the architecture addendum (Safari and Firefox are checked by hand at the rehearsal)

**Given** the sign-in
**When** it signs in
**Then** it uses only the platform's calls: a POST of the name and password as JSON to `/ocudocket/api/login`, the refresh call with the refresh token and its `grant_type` as the contract declares, and `/ocudocket/api/logout`
**And** OcuDocket writes no sign-in call of its own and no class overrides the platform's login step

**Given** a good sign-in
**When** the tab had asked for an address
**Then** the screen opens that address, and the home view when none was asked for

**Given** a signed-in tab
**When** the reader reloads it
**Then** it is still signed in and on the same view, because the tokens live in the tab's storage
**And** a new tab shares no token, shows the sign-in, and after a sign-in opens the address it was asked for

**Given** a 401 from any call but the sign-in (browser and tier 1 tests)
**When** the shell receives it
**Then** it refreshes once, and calls refused together share one refresh (three calls refused at once cause exactly one refresh call)
**And** refused again, it reads `sign-in.json`: on the demo it signs in with the shared account and repeats the call once; on a local install it shows the sign-in with "Your session ended. Sign in again. Nothing was changed.", leaving out the last sentence when an action was running
**And** no area handles a 401: a tier 1 check finds 401 handling only in the shell

**Given** a signed-in tab
**When** the reader presses "Sign out"
**Then** the tab's sign-in ends at once with no question (the logout call, then the tokens are cleared), and the sign-in shows with the success notice "You signed out."

**Given** an install whose configured account name and password differ from the defaults
**When** the browser test signs in
**Then** the configured account works and the default does not

**Given** 20 token sign-ins
**When** a tier 2 test reads the license units in use
**Then** the number is unchanged
- DW-32: The screen's answers (`OcuDocket.Api.ScreenFiles`) carry a Content-Security-Policy, frame-ancestors (or X-Frame-Options DENY) and a Referrer-Policy header, pinned by a test, before the token is held in script memory (ledger; routed by harvest 2026-12-01)

### Story 1.8: The app frame: a header with the as-of date, the banner slot, views and the shell's shared states

As Sam,
I want one steady frame that always shows the as-of date of the figures, keeps up with changes by itself, and tells me plainly when OcuDocket cannot be reached or the list has started fresh,
So that I always know what data I am looking at, and nothing on the screen ever looks frozen or broken.

**Requirements:** FR-1, FR-3 (shell), FR-34 (screen during a reset), FR-37 (header line), AR-81, AR-82, AR-83, AD-14, AD-15, AD-18; NFR-4, NFR-6, NFR-7, NFR-8; UX-DR41, UX-DR42, UX-DR44, UX-DR45, UX-DR46, UX-DR47, UX-DR48, UX-DR49, UX-DR63, UX-DR110 to UX-DR116, UX-DR118, UX-DR121, UX-DR128, UX-DR129, UX-DR130, UX-DR137 to UX-DR142, UX-DR145, UX-DR154

**Acceptance Criteria:**

**Given** a signed-in tab
**When** the frame renders
**Then** it shows, top to bottom: `app-header`, sticky at the top of the window on every view; the banner slot; the slot for the guide strip (filled by Epic 4); then the main column, with 24 px above and 32 px below
**And** regions are divided by 1 px lines, and at widths over 1024 px the header content, guide strip content and main column are centered at most 1120 px wide while the header background runs full width

**Given** `app-header`
**When** it renders at 1024 px
**Then** it is one row at least 64 high with a line below and no shadow: on the left the home link (mark and wordmark, accessible name "OcuDocket, home"), a 36-high divider and the as-of readout, "Data as of" over the full date with its year in body-strong, as text with no control; on the right a slot for the Guide switch (filled by Epic 4), a divider, `demo-reset-info` on the demo only, and "Sign out" last, a standalone link at body size with a touch target at least 44 high
**And** when the header wraps it hides nothing and never moves the as-of date into a menu

**Given** a fresh install of the supplied dataset
**When** the home view opens
**Then** the header reads "Data as of Friday, December 11, 2026", from the display text the envelope carries
**And** an install whose as-of date is set to the Monday date reads "Data as of Monday, December 14, 2026" with no note about it (browser test on a stack started by `ci/stack.sh` with that configuration value)

**Given** the home link
**When** it is pressed
**Then** the home view opens scrolled to the top

**Given** `demo-reset-info` (component tests with contract fixtures, tier 1)
**When** `sign-in.json` says `demo` true
**Then** it shows "List starts fresh" over the server-given instant as a time with its zone alone (for example "10:19 AM EST"), or over "Not due" when the status call says nothing is due, with no icon, no countdown and no color change as the time nears
**And** on a local install it is absent

**Given** the banner slot
**When** more than one banner applies
**Then** one shows at a time, the lower number winning, each one line at 1024 px: (1) the warning banner with the lead "Changes stopped." and "An action could not be completed or put back. A reset starts changes again.", with no "Close", while the status call says changes are stopped; (2) "The list has started fresh. Earlier decisions and the decision log are cleared.", with no "Close"; (3) "That page is not available now. This is the decision list.", with "Close"
**And** no banner warns before a reset or reports a change made elsewhere

**Given** the reset number kept beside the tokens in the tab's storage
**When** a sign-in or a status answer carries a reset number
**Then** with no number stored the shell stores it and shows nothing; with a different number it shows banner 2 once, whatever number of resets lie between
**And** banner 2 goes away when the reader's next press starts, through a shell hook the pressing areas call

**Given** the status call says changes are stopped
**When** any view renders
**Then** the shell exposes that flag to the areas so they remove Approve, Confirm and the settings control with nothing in their place, and views and rows still open

**Given** a view (proven with a test-only view)
**When** it opens
**Then** it takes over the main column under the frame, one at a time, starting with a `back-link` and a display-lg title, opens scrolled to the top, and moves focus to its title
**And** it has its own address, so Back and a reload work; the back-link and the browser's Back return home at the reader's earlier scroll position

**Given** the home view
**When** it renders
**Then** its slots stand in the fixed order: decision count, decision list, "To do and watch", "Warehouse KPIs", the four task-ways (guide on only), and "Other views", each filled by its area folder
**And** the decision count slot is left for Epic 11's `decision-count` with its line "You decide everything", so FR-3's count and line arrive with step 2a and this epic builds neither
**And** a slot, route or view whose feature the status call does not list is dropped at run time, leaving no disabled control, no "coming soon" and no empty space

**Given** the first load
**When** the screen opens
**Then** the header shows at once and a `progress-line` "Loading the decision list…" stands where the list will be, with no skeleton placeholders
**And** if the first load fails, the header shows with the failure notice at the top of the main column, and never a raw error or code

**Given** the screen is visible
**When** time passes
**Then** the shell reads the status call at least every 5 seconds and once when the reader returns to the tab, and when the state version moves it reloads the open view in place, moving neither focus nor the scroll position and closing nothing open in place
**And** no reload happens while a dialog holds the shell's pause, a hook the large-amount step will use
**And** no area reloads by itself, and a change made elsewhere shows unmarked, with no message

**Given** two status checks in a row get no answer
**When** the shell sees that
**Then** the failure notice shows above the main column, the last figures stay, the shell keeps checking, and the notice goes when an answer returns

**Given** a local install with the screen open
**When** `./reset.sh` runs (browser test)
**Then** for the seconds the reset takes the screen shows the failure notice with "Try again"; afterward, on the demo the tab is still signed in (it signs in again by itself), and on a local install the sign-in shows with "Your session ended. Sign in again. Nothing was changed."; after that sign-in the same view opens, reloaded, with banner 2 once [AMENDED 2026-12-02, Story 1.8, unattended ruling U-22: a restore ends the old tokens (addendum E-114)]

**Given** an address that no longer leads anywhere (a view whose feature is absent, or one a reset emptied)
**When** it is opened by a reload, Back or a saved link
**Then** the home view opens with banner 3

**Given** a window narrower than 1024 px
**When** the home view renders
**Then** the page wraps and hides or cuts nothing, and one muted line above the decision count slot reads "This screen is designed for a tablet on its side or a laptop. In a narrower window it wraps."

**Given** a fresh install at 1024 by 768 pixels
**When** the first-view browser test runs twice, with no banner and with banner 2
**Then** the as-of date is visible without scrolling both times, and the test file is the shell's own, so later areas add their first-view checks in files of their own

**Given** a keyboard
**When** the reader presses Tab from the top
**Then** the first stop is the link "Skip to the decision list", shown at the header's left end on focus, and focus then moves through header, banner, guide strip and main column in reading order
**And** the page has landmarks for the header, the guide strip (named "Guide") and the main column, one title per view with headings in order, and `lang="en"`
**And** focus is not moved by the first load, a sign-in, a way back, a banner or a changing figure

**Given** a reload or a turned tablet
**When** the view reloads
**Then** it keeps the open view, the reader's place and the sign-in, nothing has a time limit, orientation is never locked, and two open tabs each reload by themselves on a change
- DW-41: After a sign-in, an address no route matches throws NG04002 and resets the hash to #/; give the router a not-found route (ledger; routed by cr 2026-12-02)

### Story 1.9: The supplied dataset loads with checked row counts, and the IPM install handles all three cases

As the person running OcuDocket,
I want the install to load the supplied dataset and its bill of materials, show each row-count check as it passes, and stop with a plain message naming any check that fails, whether I install with Docker or with the InterSystems Package Manager into my own instance,
So that I never get a screen built on half-loaded or different data.

**Requirements:** FR-32, FR-35, AR-12, AR-13, AR-14, AR-15, AR-16, AR-33, AR-97, AR-102, AD-8, AD-12, AD-17; NFR-11

**Acceptance Criteria:**

**Given** the folder `data/`
**When** it is read
**Then** the supplied dataset is one folder holding its 17 files and a manifest with the dataset's name, snapshot date (2026-12-11), horizon, files and row counts
**And** the bill of materials carries its three fixes (a lowercase file name, headers without spaces, YES and NO as 1 and 0), and this story records whether the committed copy carries them or the load applies them

**Given** an instance whose main tables are all empty
**When** the installer loads the dataset
**Then** one method in `OcuDocket.Product` loads the 16 main files with the product's loader (`SC.Core.Util.DataLoader`, `LoadData`) and the bill of materials with `LoadBOM`, the only exception to documented calls
**And** after each load it counts every table's rows against the manifest (the spike loads gave 30,938 rows each time), so a bill of materials whose loader reported success with every row rejected fails its check
**And** `install.sh` shows each check as it passes, from the installer's report

**Given** a test dataset whose manifest differs by one row for one table
**When** the install runs
**Then** it stops with a plain message that names that table's check, and reports no later check

**Given** an instance whose main tables all hold the manifest's row counts
**When** the installer runs
**Then** with the bill of materials present it loads nothing; with the bill of materials alone missing (the state the product's own loader leaves) it loads the bill of materials only
**And** it replaces and deletes no row, and a repeated run passes the same checks

**Given** an instance in any other state (a table partly loaded, or other row counts)
**When** the installer runs
**Then** it stops with a plain message saying to install on a clean instance of the required image, and installs nothing

**Given** the install tier on every merge
**When** the IPM install job runs the README's IPM commands (install the package manager first, then the one command for the package) from a local artifact
**Then** on a clean container of the required image the install succeeds and ends with the same check as the Docker install job
**And** on a container whose dataset was loaded with the product's own loader and has no bill of materials, the install loads the bill of materials and succeeds with every row count agreeing
**And** on a container that holds other data, the install stops with the message and leaves nothing of OcuDocket installed

**Given** the package
**When** it installs on the IPM path
**Then** `module.xml` carries copies of `data/` and `expected/` with the classes, so the IPM install needs nothing beyond the package
**And** the IPM path has no saved copy and no reset, and "ready" there means the installer has ended

**Given** the Confirm table of the spine
**When** this story ends
**Then** the architecture addendum records an IPM install on an instance whose dataset the product's own loader loaded, with no bill of materials, and whether an installer step that stops inside the package manager's transaction leaves nothing installed

**Given** the README's IPM file under `docs/readme/`
**When** this story ends
**Then** it gives the command that installs the package manager first and the one command that installs the package; says what the install loads and what it leaves, the states in which it stops, that it compares the reference figures, and what the stop message says; says that an IPM install has no reset and that the way to start again is to install on a clean instance; and says that the MCP server is a separate, optional piece the package does not install

### Story 1.10: The Python packages, the bridge, and plug-ins found by convention behind the step switch

As a developer building OcuDocket,
I want the Python packages' skeleton, both dataset readers, the one bridge, the plug-in scan, the step switch and the AD-1 and step-name scans,
So that an engine function, a kind, a job or a warning is a new file the scan finds, a step that is off is not loaded, and no layer can cross into another unnoticed.

**Requirements:** AR-4, AR-5, AR-6, AR-8, AR-12 (stale files), AR-22 (Confirm), AR-38, AR-39, AR-64 (features), AR-98, AR-102, AD-1, AD-2, AD-14, AD-23; NFR-2

**Acceptance Criteria:**

**Given** `python/`
**When** it is read
**Then** it holds `ocudocket/` with `engine/`, `kinds/`, `jobs/` and `warnings/`, `ocudocket_io/`, `ocudocket_tools/` and `tests/`, for Python 3.12 with `unittest` only for tier 1
**And** nothing is installed with pip at install or at run time

**Given** the dataset readers in `ocudocket_io`
**When** the CSV reader reads the supplied dataset's folder by its manifest (tier 1) and the tables reader reads the instance's tables by SQL (tier 2)
**Then** both return every manifest table at its manifest row count, in the same structure
**And** the full check that the rules core agrees over both readers is Epic 2's

**Given** `OcuDocket.Rules`
**When** ObjectScript calls the rules core
**Then** it goes through this one bridge, which is the only ObjectScript that imports the Python packages, and gets plain data back, money as decimal strings and messages as keys (tier 2, with a test-only entry point)

**Given** a tool in `ocudocket_tools` (later the dataset generator and the back-test)
**When** it is run inside the instance
**Then** `OcuDocket.Rules` has one entry point that runs a named tool with its arguments in Embedded Python, so a later epic adds a tool as a new module and edits no bridge file (tier 2, proven with a test-only tool)

**Given** a module under `kinds/`, `jobs/` or `warnings/` exposing `KIND`, `STEP`, `detect` and, where it acts, `plan`
**When** the plug-in scan runs
**Then** it is found with no shared list edited, and a module that breaks this contract stops the scan with a message naming it (proven with a test-only plug-in kept out of the release tree)

**Given** the step switch
**When** a plug-in names its step (Python `STEP`, or a class parameter on an ObjectScript plug-in such as an API area or a declaration)
**Then** a plug-in whose step is not in `release/steps`, or in the steps an instance switches on through its configuration, is not loaded
**And** the step-name scan in CI fails on any step name other than `0`, `1`, `2a`, `health-view`, `second-dataset`, `3`, `soft-goods` and `back-test`, in a plug-in or in `release/steps`

**Given** the status call
**When** it lists the features present
**Then** it lists the path prefixes of the loaded API areas, the ids of the loaded kinds, jobs and warnings, and `soft-goods` when that step's module is loaded

**Given** the AD-1 scan in CI, run against fixtures that break each rule
**When** it scans the source
**Then** it fails when `ocudocket` imports anything outside the standard library or reads a clock, file, network or environment value; when any ObjectScript class but `OcuDocket.Rules` imports the Python packages; when any class outside `OcuDocket.Product` calls an `SC` class or a product REST API or writes a product table by SQL (a cube in `OcuDocket.BI` may name a product data class as its source); and when any code reloads a Python module in a running process

**Given** a module removed from the source
**When** `ci/stack.sh reload` runs
**Then** the installer removes the stale copied file, and the scan no longer finds the module after the restart

**Given** the Confirm table of the spine
**When** this story ends
**Then** the architecture addendum records where the package's copied files (the Python packages, `data/` and `expected/`; the screen's bundle is recorded by Story 1.4) [AMENDED 2026-12-01, Story 1.10, unattended ruling U-8: the bundle half moved to Story 1.4] land on an instance with a durable folder, and that they survive a re-created container and a restore

### Story 1.11: The product adapter: one service account, the data API client, declarations in order, `OcuSetting` and the cube build

As a developer building OcuDocket,
I want a service account with the least rights, one client for the product's data API, the declaration base class with the installer's order, `OcuSetting` with its minimum-days record, the one cube-build method and the way into the dashboards,
So that every later epic declares its roles, custom objects, production items, cubes, KPIs and settings as one class each, and reaches the product only through one adapter.

**Requirements:** FR-29 (the way in), AR-3, AR-6, AR-7, AR-17, AR-40, AR-41, AR-56 (build method), AR-59, AR-74, AR-76, AR-102, AD-2, AD-5, AD-8, AD-13, AD-16; NFR-11

**Acceptance Criteria:**

**Given** subclasses of `OcuDocket.Core.Declaration`
**When** the installer runs them
**Then** it finds them by subclass query and runs them by type in the order roles, custom objects and attributes, seed records, production items, cubes, KPI definitions, settings, and by name within a type (tier 2, proven with test-only declarations of several types)
**And** the roles `OcuDocket_User` and `OcuDocket_App` are now role declarations, still created before the applications that name them

**Given** the installer
**When** it creates the service account
**Then** the account is not the superuser, holds `SC_SC_API_CRUD` and `SC_SC_API_Analytics` (and the select rights on OcuDocket's cubes' listing tables that cube declarations grant), and holds `SC_SC_API_Datamodel_Admin` only while the installer runs
**And** after the install a call to the data model API as the service account answers 403 (tier 2)
**And** its password is generated at install and is in no file of the repository

**Given** the data API client in `OcuDocket.Product`
**When** it reads a lot by its uid and writes a custom record (tier 2)
**Then** it uses only the product's documented REST calls over loopback as the service account, takes no license unit with three callers at once, keys on the product's `uid` only, and turns any product error into an OcuDocket error code, never a raw error

**Given** the custom object declaration type
**When** the installer runs `OcuSetting`'s declaration
**Then** it creates the custom object through the data model API with the fields this story fixes, and writes the minimum days record, 21, through the data API
**And** a repeated install creates only what is missing and leaves a setting that already has a record as it is

**Given** the seed-record declaration type, a declaration that names a file under `data/` and a custom object
**When** the installer runs it
**Then** it loads the file's records into that object through the data API after the custom objects are created, only when the object's records are missing, and checks their row count
**And** a repeated install loads nothing, and the records are part of the saved copy
**And** a later epic adds seed records by adding a declaration of this type, with no edit to the installer (tier 2, proven with a test-only seed declaration and file)

**Given** the production item declaration type
**When** a declaration names an item
**Then** the item is added through the production's configuration, and the product's production class and core package are never edited

**Given** the one cube-build method in `OcuDocket.Product`
**When** a test builds a test-only cube under `OcuDocket.Test` (tier 2)
**Then** it makes a full build, and a KPI definition type exists in the installer's order for Epic 4's KPI declarations

**Given** an installed instance
**When** the installer has run
**Then** IRIS BI is turned on for the product's web application `/csp/sc`, the one shipped setting this epic changes, and `OcuDocket_User` holds the portal's resource the dashboards need
**And** an account holding `OcuDocket_User` reaches the IRIS BI user portal and the dashboard viewer, and gets 403 on the Analyzer, the Architect, the production configuration and the system pages (tier 2)

**Given** the Confirm table of the spine
**When** this story ends
**Then** the architecture addendum records the service account calling the data model API with its third role, and creating a custom object or attribute that already exists, and the installer handles the recorded behavior so that a repeated run passes

### Story 1.12: One command at a time: the context, the clock, the change item's groundwork (configuration, clock scan, instance state, state version)

As a developer building OcuDocket,
I want the configuration class, the context, the one clock method with its scan, the instance state and the state version [AMENDED 2026-12-02, split into Stories 1.12 and 1.17, unattended ruling (decide, product default 4)],
So that every later action, feed and reconcile changes state the same way, one at a time, against one context, and every reader sees when something changed.

**Requirements:** FR-1, FR-37 (the status call's instant), AR-10, AR-28, AR-29, AR-45, AR-46, AR-59, AR-64, AR-98 (clock scan), AD-3, AD-7, AD-10, AD-12, AD-14, AD-16

**Acceptance Criteria:**

**Given** the one configuration class in `OcuDocket.Core`
**When** an install starts with `OCUDOCKET_` values (dataset, as-of date, account, demo setting, `OCUDOCKET_FRESH_AFTER`, `OCUDOCKET_FRESH_CAP`, extra steps, the weather fetch interval and the weather source's address) or, on the IPM path, with the package's defaults
**Then** it is the only class that reads them, and the default as-of date is the dataset's snapshot date
**And** the weather fetch interval defaults to 10 minutes, and a test stack points the weather source's address at a stand-in by its configuration value alone

**Given** a request or a command
**When** it starts
**Then** the dataset, the as-of date, the horizon (from the manifest) and the settings (from `OcuSetting`) are loaded once into one context that is passed down, and the envelope's as-of date comes from it

**Given** the clock
**When** the clock scan runs in CI
**Then** it fails on any read of the clock, in ObjectScript or Python, other than through the one method in `OcuDocket.Core`, and on any call of that method from `ocudocket`, `OcuDocket.Rules` or `OcuDocket.BI`

**Given** one install
**When** a tier 2 test moves the clock method's reading forward by a day
**Then** the envelope's as-of date and a test-only figure worked from the dataset are identical before and after

**Given** the instance state in `OcuDocket.Store`
**When** its change number moves (here by a test hook; Story 1.17's commands move it when one ends that changed what a reader can see)
**Then** the state version (the reset number and the change number, compared for equality only) moves with it in the status call [AMENDED 2026-12-02, split into Stories 1.12 and 1.17, unattended ruling (decide, product default 4)]

**Given** the instance state's flag that changes are stopped
**When** it is set (by Epic 10's executor; here by a test hook)
**Then** the status call says changes are stopped, and a restore clears it

- DW-30: Make `ci/stack.sh session` keep its whole output in a UTF-8 locale on macOS (run its `tr` under `LC_ALL=C`) (ledger; routed by adjudication 2026-12-01)

### Story 1.17: One command at a time: the change item, the command base, press records and the install-time commands

As a developer building OcuDocket,
I want the change item `OcuDocket Changes` with the command base class, the press helper with its records, the demo's restore instant and the installer's install-time commands, on Story 1.12's context, clock and instance state [AMENDED 2026-12-02, split into Stories 1.12 and 1.17, unattended ruling (decide, product default 4)],
So that every later action, feed and reconcile changes state the same way, one at a time, and every reader sees when something changed.

**Requirements:** FR-1, FR-37 (the status call's instant), AR-28, AR-29, AR-45, AR-46, AR-59, AR-64, AD-7, AD-10, AD-12, AD-14, AD-16; consumes Story 1.12

**Acceptance Criteria:**

**Given** a test-only command that writes a setting
**When** it runs
**Then** it reloads the context before it continues

**Given** the production item `OcuDocket Changes`, added by its declaration
**When** the installer runs
**Then** the item has one job and is started only after the package manager's transaction has ended
**And** a command is a class extending `OcuDocket.Flow.Command` with its own `Run`, found by subclass query, and test-only commands sent at once run one at a time in the order they were queued (tier 2)

**Given** a press (a test-only command from a person)
**When** the API receives it
**Then** one helper writes a press record before anything else: who (the account's full name, else its name), the channel from `X-OcuDocket-Channel` (`screen` or `mcp`, and "API" for any other value or none), the command, what it rests on (a candidate's uid and the amount shown, or the old setting value) and the stated effect
**And** the change item writes the outcome on that record (applied, failed with its log entry, or refused with a code), and the API answers from the record
**And** a press on anything not open is refused with the one code from `contract/`
**And** a feed command and a reconcile have no press record

**Given** the demo setting on and the two intervals
**When** test-only presses end applied, failed or refused (tier 2)
**Then** the status call's instant is the earlier of the latest counting press plus `OCUDOCKET_FRESH_AFTER` and the first counting press plus `OCUDOCKET_FRESH_CAP`, counting only presses applied or failed since the saved copy
**And** with no counting press it says nothing is due, and with the demo setting off nothing is ever due

**Given** the installer's last steps
**When** the production is up and the package manager's transaction has ended
**Then** the installer sends, for its first run, every command marked by the install-time convention this story fixes on the command base (for example a class parameter), and waits until every candidate is listed, reading `listedAt` from every object the declarations name as carrying the head
**And** Epic 3 marks the recompute and the reconcile with that convention, so no later epic edits the installer (tier 2, proven with test-only marked commands)
**And** when a candidate fails it stops naming the check and says to start again on a new volume
**And** with no such command or object declared yet, the step passes at once and says so in the report

**Given** the instance state
**When** an action is applied (here, a test-only press applied)
**Then** it records that an action has been applied since the saved copy, for the task checks' marks

**Given** a command that ends having changed what a reader can see
**When** it ends
**Then** the instance state's change number moves, and so does the state version in the status call

### Story 1.13: The demo setting inside the instance, and what a sign-in costs in license units

As a visitor to the online demo,
I want one button that signs me in as "Demo visitor", while no account the image ships can get in,
So that I reach Sam's screen with no account of my own, and the shared instance stays usable for everyone.

**Requirements:** FR-36 (the one button), FR-38 (inside the instance), AR-65, AR-66 (Confirm), AR-75, AR-76 (sign-in group), AR-102, AD-16; NFR-9, NFR-13; UX-DR49, UX-DR51

**Acceptance Criteria:**

**Given** the demo setting, one configuration value, off by default
**When** an install runs with it on
**Then** before the capture the installer creates a shared account whose full name is "Demo visitor", with a password it generates and the one role `OcuDocket_User`, and writes `sign-in.json` with `demo` true and that account's `name` and `password`, which are public by design
**And** it gives every account the image ships, apart from the web gateway's, a long random password that it does not keep
**And** it turns off the limit on wrong passwords, and last turns on the password rule that refuses a change for the shared account and every account the image ships
**And** every installer run under the demo setting, a reload included, lifts the rule first and sets it again last

**Given** a local install (the demo setting off)
**When** it has installed
**Then** the accounts the image ships are left as shipped, no shared account exists, and `sign-in.json` says `demo` false

**Given** a stack with the demo setting on (browser test)
**When** a visitor presses "Enter the demo"
**Then** the tab signs in with the shared account and opens the home view with `demo-reset-info` in the header reading "Not due"
**And** a test-only press records "Demo visitor" as who decided
**And** when the tab's sign-in ends, the screen signs in again by itself from `sign-in.json` and repeats the call once

**Given** the Confirm table of the spine
**When** the installer's demo setting is tried against every account the image ships, and a reload runs with the rule on
**Then** the architecture addendum records whether every account the image ships was covered and whether the reload passed, stating only what the installer does and keeping any detail of how an account could be reached outside the repository

**Given** the platform's portal sign-in group
**When** the sign-in group test runs with the shared account (token sign-ins from several clients, then one client's sign-out)
**Then** it records whether the sign-ins take no license unit, whether any call is refused, and whether one client's sign-out leaves the others signed in
**And** if all three hold, the API application joins the sign-in group in `module.xml` and a dashboard opens with no second sign-in; otherwise the dashboard asks for the same account once more
**And** the result goes into the addendum and to the Contest Planner, because the README's step for task 4 depends on it

**Given** a call with HTTP Basic credentials on `/ocudocket/api`
**When** a tier 2 test reads the license units during and after such calls
**Then** the addendum records the units it takes and for how long
**And** if it holds a unit for more than a moment, the Contest Planner is told, so the demo's task check 2 does not show the full command (the proxy part of this check is Epic 18's)

**Given** any file of the repository
**When** it is read
**Then** no generated password is in it, no text calls the shipped accounts blocked, and no text says why the two demo security settings exist
- DW-25: Give the three-callers license-unit test a positive control that shows its sampler can see a rise (ledger; routed by harvest 2026-12-01)
- DW-47: flake: the 20-token-sign-in license row read peak 2 once and peak 1 on an unchanged rerun; settle or attribute the extra unit before sampling (ledger; routed by smoke 2026-12-02)

### Story 1.16: The install fetches the supplied dataset from its pinned upstream commit and checks every file's hash

[INSERTED 2026-12-01, fix-forward for owner decision U-7 (veto on Story 1.9's committed dataset reversed); runs before Story 1.14]

As the person installing OcuDocket,
I want the install to fetch the contest's 17 CSV files from their pinned upstream commit and check each file before loading it,
So that the repository and the IPM package carry no copy of the contest's data files.

**Requirements:** owner decision U-7; AD-8, AD-12, AD-13

**Acceptance Criteria:**

**Given** a fresh install with internet access to github.com
**When** the installer reaches the dataset step
**Then** it fetches each of the 17 CSV files from `github.com/isc-chlangle/sc-developer-contest-setup` at commit `90f15b90705043aab2cd79092db925acc3604a62` (raw file URLs), checks each file's SHA-256 against `data/supplied/manifest.json` before loading, and loads only after every file matches

**Given** a fetch that fails, or a file whose SHA-256 differs from the manifest
**When** the installer reaches the dataset step
**Then** it stops with a plain message naming the file, loads nothing, and has no fallback copy

**Given** the upstream `bom.csv` with its original header
**When** the loader loads the bill of materials
**Then** the header fix that Story 1.9 applied to the committed file is applied by the loader instead

**Given** the repository and the IPM package
**When** they are built
**Then** they hold no CSV file of the dataset (`git rm` by literal path); `data/supplied/manifest.json` and the upstream `LICENSE` stay, and the manifest records each file's SHA-256

**Given** the test stacks
**When** they install repeatedly
**Then** they may use a cached copy of the fetched files kept outside git, checked by the same SHA-256s

**Given** the README
**When** a reader follows the install
**Then** it states that the install needs internet access to github.com; the U-7 public text (the messages, the CHECK lines, the README IPM part) is kept

### Story 1.14: The install compares the reference figures before it reports ready, and the README is checked against the same answers

As a juror,
I want the install to stop with a plain message naming any figure that differs from the README's expected answers, and the README's figures and definitions to be checked against the same answers,
So that what the README promises is what my install shows.

**Requirements:** FR-32, FR-35, AR-13, AR-15, AR-99, AR-105, AD-12, AD-21; NFR-1, NFR-16

**Acceptance Criteria:**

**Given** an install of a dataset at an as-of date
**When** the dataset and the settings are loaded and the context is set
**Then** the installer has the rules core work, from the loaded tables through the bridge, every figure named in the `expected/` files for that dataset and as-of date (by AD-2's path pattern: dataset, as-of date, owner), reading only the files of the loaded plug-ins
**And** it reports each comparison as it passes

**Given** an `expected/` file with one value changed (a test-only plug-in with its own expected file; the reference figures themselves arrive with Epic 2)
**When** the install runs on either path
**Then** it stops before ready and before any capture, with a plain message that names the first figure that differs and says to install on a clean instance of the required image, and nothing of OcuDocket stays installed

**Given** an instance that held business data before the install and has no `expected/` files for its dataset and as-of date
**When** the IPM install runs
**Then** it stops with the same message

**Given** the README assembled from `docs/readme/`
**When** the README check runs in CI
**Then** it compares every expected figure the README states with the `expected/` files and every KPI definition it states with the catalog, for the loaded plug-ins, and fails naming the first difference (proven with a test-only README file, catalog entry and expected file)
**And** nothing but the files under `expected/` states an expected figure
- DW-20: Reword docs/readme/40-ipm.md so it claims only what the product does (the failed-check message, the already-loaded wording, the shared account) (ledger; routed by adjudication 2026-12-01)
- DW-49: Pin the Docker path's RESULT FAILED line for a failing step after the install (docker/after-start.cos) (ledger; routed by harvest 2026-12-02)

### Story 1.15: The status call is complete, every test tier runs, and the signature test pins the seams

As a developer building OcuDocket,
I want the status call checked against its contract in full, every test tier running in CI, every Confirm result on record, and a signature test that fails when a seam of the skeleton changes,
So that the lanes that open after the skeleton build on seams that cannot move under them.

**Requirements:** FR-41, AR-64, AR-95, AR-97, AR-98, AR-101, AR-102, AD-14, AD-22, AD-23; NFR-2, NFR-10

**Acceptance Criteria:**

**Given** an installed instance
**When** a tier 2 test reads the status call
**Then** the answer validates against the status contract file with every field filled from its real seam: the state version, the saved copy's time, the number and time of the latest restore, the instant the list starts fresh or that nothing is due, whether changes are stopped, the server's time, and the features present

**Given** the signature test
**When** a skeleton seam's name or signature changes
**Then** CI fails naming the seam: `OcuDocket.Core.Declaration` and its types and order, `OcuDocket.Flow.Command` and its install-time convention, the press helper, `OcuDocket.Api.Area`, the envelope, the error shape and the status schema, `OcuDocket.Text.Catalog` with the renderer and the formatter, the bridge's entry points, the plug-in module contract (`KIND`, `STEP`, `detect`, `plan`), the ready check, the clock method, the context, the data API client, the cube-build method, the shape of `sign-in.json`, the area folder convention under `web/src/app/`, and the shell's hooks (the pause, the next-press hook, the changes-stopped flag)

**Given** CI
**When** a change is pushed
**Then** tier 1 (the rules core with `unittest`, the generators, component tests) and the static checks (the AD-1 scan, the clock scan, the step-name scan, the generators' drift checks, the signature test) run on every change, and tier 2 runs on every change that touches the instance's code
**And** on merge, tier 3, the browser tests in Chromium and the install tier run: the README's install from the release tree timed on x64 Linux, the IPM install's three cases, a restore, and a restore and a capture whose copy fails
**And** the tier 3 job runs whatever tier 3 tests exist and reports their number, which is zero until Epic 3
**And** CI finds each tier's tests by folder convention, so a later epic adds tests with no edit to a CI job; tests under `mcp/` are found the same way and run in a job with Node (proven with a test-only test under `mcp/`)
**And** CI runs with no AI model and no API key configured

**Given** the spine's Confirm table
**When** this story ends
**Then** every item it assigns to the skeleton has its result in the architecture addendum, and the spine holds no as-built detail
**And** the run time of each CI job is given to the Contest Planner for the runner decision
- DW-57: Pin the cleanup when a first demo install fails after the shared account exists (Installer.Install error path, DemoSetting.Remove, and the password rule cleared again) with a run that goes red without it (ledger; routed by harvest 2026-12-02)

## Epic 2: Step 1 contract: the shapes and engine the four tasks share (gate)

The API contract gains the calls for KPIs, the next-expiring lot and humidity, with the warning part of the shared item shape (AD-28). The custom objects for humidity readings, humid periods and feed events are declared. The step 1 engine functions exist with tier 1 tests against the frozen reference figures: stock, the can-ship rule, the next-expiring lot, on-time share, longest delivery on record and the 48-hour look-ahead. The expected-answers layout is in place.

### Story 2.0: Epic 1 Deferred Cleanup

Epic 1's start-of-epic triage (retrospective `epic-1-retro-2026-12-03.md`, action item A-10, finding R-20): the install's repeat and rerun cases, which Epic 18's demo host and a juror's rerun take. Split at insertion into Stories 2.0, 2.5 and 2.6 (unattended ruling, decide, product default 4); this part runs first.

As a developer building OcuDocket,
I want a repeated or retried install to gate, fetch, load and compare the same dataset, to keep the accounts and the sign-in file consistent, and `install.sh` to report only the current run,
So that a repeat install, a rerun of the README's command and the demo host's install say what is true and change nothing already right.

**Requirements:** FR-1, NFR-1, AD-12, AD-16; retrospective action item A-10 (R-1, R-2, R-3, R-11, R-12) and R-20; consumes Stories 1.9, 1.11, 1.13, 1.14

**Acceptance Criteria:**

**Given** an instance installed with one dataset and a repeat install, or a retry, with a different `OCUDOCKET_DATASET`
**When** the installer runs
**Then** the configuration is recorded before the dataset gate runs, so the gate, the fetch, the load and the figure comparison all use the same dataset (R-1)
**And** an install-tier or tier 2 case pins it, failing when the gate reads the previously recorded dataset

**Given** a dataset whose manifest has no bill-of-materials entry and an empty instance
**When** the installer decides whether the instance already holds data
**Then** the decision rests on the table counts, not on the load plan's name, so an empty instance is never read as holding data (R-2), pinned by a test

**Given** a repeat install that fails at a later step (the figure comparison, a declaration or the load)
**When** it stops
**Then** `sign-in.json` and the accounts' passwords still agree with each other: the sign-in file is written after the install ends, or restored on a failed repeat (R-3)
**And** a repeat that succeeds changes no password that was already right, or the story records, with a test, why a new password is the only safe choice and the screen still signs in after a reload

**Given** a `failed` marker left by an earlier install and a new run of `install.sh`
**When** `install.sh` waits for the result
**Then** it accepts the marker only when it is newer than this run's start, as `reset.sh` does (R-11), pinned by the hermetic `install.sh` test with a stale marker

**Given** the demo setting is on
**When** `install.sh` prints its closing lines
**Then** it prints the demo line, never a local account name or the README password (R-12)

**Given** `install.sh`'s wait ceiling
**When** the installer's own waits (an install-time command, the candidate wait) can each take up to their own limit
**Then** the ceiling is derived from or documented against those limits, so `install.sh` does not give up while the installer is still inside its own waits (R-20)

**Given** the changes of this story
**When** the install tier and tier 2 run on a throwaway stack
**Then** the default install, the demo install and the IPM clean install still pass, and every new case runs on the throwaway stack only

- DW-73: R-20: install.sh's wait ceiling (600 s) is unrelated to the installer's own waits (ledger; routed by x0 2026-12-03)

### Story 2.5: Epic 1 deferred cleanup, part 2: the status call stands alone, and the small fixes

Split from Story 2.0 at insertion (unattended ruling, decide, product default 4). Retrospective action items A-11 (R-7) and A-14 (the low findings R-8, R-13, R-14, R-16, R-18, R-19 that are small enough to fix now).

As a developer building OcuDocket,
I want the status call to answer without the full context load and without a per-call plug-in scan, and the small review findings of Epic 1 fixed,
So that one broken plug-in file or a missing manifest copy cannot put every screen into the no-answer state, and the readers agree.

**Requirements:** FR-37, NFR-1, AD-1, AD-14; retrospective action items A-11 (R-7) and A-14; consumes Stories 1.2, 1.8, 1.10, 1.15

**Acceptance Criteria:**

**Given** a broken plug-in file, or a missing manifest copy, on an installed instance
**When** the screen's heartbeat calls the status call
**Then** the status call still answers with its envelope (for example from features recorded at install, or a scan whose failure is reported in its own field), and other areas keep the one error shape (R-7)
**And** a tier 2 test pins it with a broken plug-in file, on a throwaway stack

**Given** the bridge after new plug-in files are copied by a repeat install
**When** a long-lived process invokes a plug-in again
**Then** it never runs a module imported before the copy: it answers a plain error asking for the instance to be restarted, and nothing reloads a module (AD-1) (R-8) [AMENDED 2026-12-03, Story 2.5 plan, unattended ruling (decide, comply with AD-1): was "it runs the new code, not a module imported before the copy"]

**Given** the two manifest readers (`Dataset.IsEntry` and `manifest.py`)
**When** each reads the same entry names and row counts
**Then** they accept and refuse the same values, a boolean row count included, pinned by one table of cases both readers' tests use (R-13)

**Given** a request for a screen file that does not exist (a data file such as `sign-in.json`, or a script chunk)
**When** the screen files are served
**Then** it is answered 404, and only a route-like path without a file extension falls back to `index.html` (R-14)

**Given** the dataset fetch writing verified files into `load/`
**When** a newer manifest no longer lists a file
**Then** that file does not survive in `load/` (R-16)

**Given** a plug-in name the plug-in scan lists
**When** the figure reader applies its owner rule to it
**Then** both apply one naming rule, so a name the scan accepts is never refused by the figure reader (R-18)

**Given** an area answer
**When** the envelope is built
**Then** the state version is read before the payload is built, so a payload is never labelled with a newer version than the one it was read at (R-19)

- DW-66: R-8: the bridge reuses already-imported plug-in modules after a repeat install (ledger; routed by x0 2026-12-03)
- DW-67: R-13: two manifest readers disagree (ledger; routed by x0 2026-12-03)
- DW-68: R-14: any missing screen file is answered with index.html and 200 (ledger; routed by x0 2026-12-03)
- DW-70: R-16: the dataset fetch never clears load/ (ledger; routed by x0 2026-12-03)
- DW-71: R-18: a plug-in name can pass the scan and fail the figure reader (ledger; routed by x0 2026-12-03)
- DW-72: R-19: the envelope's state version is read after the payload is built (ledger; routed by x0 2026-12-03)

### Story 2.6: Epic 1 deferred cleanup, part 3: the install tier and the installer in smaller files

Split from Story 2.0 at insertion (unattended ruling, decide, product default 4). Retrospective action items A-5 and A-6. A move-only refactor: no behavior changes.

As a developer building OcuDocket,
I want `ci/install-tier.sh` split into one file per case with one shared helper file, and the figure comparison and the after-install sequence moved out of `OcuDocket.Ops.Installer`,
So that later epics add an install-tier case or an install step to a small file, not to a 4,000-line script or a 700-line class.

**Requirements:** NFR-1, AD-12, AD-22; retrospective action items A-5 and A-6; consumes Stories 1.1 to 1.17

**Acceptance Criteria:**

**Given** `ci/install-tier.sh`
**When** this story splits it
**Then** each case is its own file sourcing one shared helper file, and `ci/install-tier.sh` keeps its command line (every existing flag still selects the same case), so CI, the README and the stage prompts need no change
**And** every case passes before and after the split on a throwaway stack, with the same PASS count

**Given** `ci/static-checks.sh`
**When** it runs
**Then** it fails when a script under `ci/` grows past a stated line limit, with a message naming the file and the limit (A-5), demonstrated with one over-limit file

**Given** `OcuDocket.Ops.Installer`
**When** this story moves the figure comparison and the after-install command sequence into their own classes under `OcuDocket.Ops`
**Then** `Install` keeps the install's step order, the pinned seams in `ci/seams.txt` keep their signatures (or the signature file records the move), and the default, demo and IPM installs still pass

### Story 2.1: Work stock, the can-ship rule and the next-expiring lot in the engine, checked against the frozen figures

As a developer building OcuDocket,
I want the step 1 stock quantities and the next-expiring-lot rule as engine functions, checked by a reference-figure harness that reads `expected/`,
So that tasks 2 and 4 and the pack-first list take each quantity from one implementation that reproduces the PRD addendum.

**Requirements:** FR-1, FR-25 (rule), FR-27 (stock figures), NFR-1, NFR-2, AR-31, AR-34, AR-35, AR-38, AR-99, AD-1, AD-3, AD-4, AD-21

**Acceptance Criteria:**

**Given** the `expected/` folder from the skeleton
**When** this story adds its files
**Then** expected answers follow one path pattern, one file for each dataset, as-of date and owner (AD-2, AD-21), and this story's owner is the step 1 engine
**And** it adds the files for the supplied dataset at the snapshot date (2026-12-11) and at the Monday date (2026-12-14)
**And** no test, catalog entry or other file states an expected figure; each test reads it from `expected/`

**Given** the supplied dataset read by the CSV reader in `ocudocket_io` and a context with the as-of date 2026-12-11 and minimum days 21
**When** the tier 1 reference-figure harness (check a) runs the engine's stock functions in `python/ocudocket/engine/`
**Then** stock on hand, expired stock, stock not expired and expiring within 21 days (with its share of units worked from its two counts), and shippable stock equal the figures in `expected/` (PRD addendum §1.1: 122,783 units in 119 lots; 8 lots, 5,091 units, $24,600.50; 54 lots, 64,569 units, $344,561.00, 52.6%; 57 lots, 53,123 units, $322,296.75)
**And** shippable stock at minimum days 14 equals the `expected/` figure (70,248 units), and the shares of units expiring within 7, 14, 21 and 30 days equal theirs (17.7%, 38.6%, 52.6%, 59.3%)
**And** with the as-of date 2026-12-14 the same functions give the Monday figures in `expected/` (10 lots, 7,691 units, $34,520.50 expired; 55 lots, 65,426 units, 53.3%; shippable 54 lots, 49,666 units, $302,596.25) [AMENDED 2026-12-03, Story 2.1 plan, the addendum's reproduce-or-correct rule: the quantity-0 Candy Canes row is not stock, so 119 lots on hand and 57 and 54 shippable lots; the study said 120, 58 and 55]
**And** a figure that differs fails the harness with a message naming the figure and its `expected/` file; where the addendum's figure is rounded from fractional units, the story follows the addendum's "reproduce or correct" rule and records any one-unit or one-dollar difference in the story record

**Given** a lot with a quantity of 0, and a lot whose expiry date is the as-of date
**When** the stock functions and the can-ship rule run
**Then** the lot of quantity 0 is not stock in any function
**And** the lot expiring on the as-of date is not expired stock and cannot ship at any minimum days, 0 included
**And** the can-ship rule lets a lot ship on a day only if its expiry date is later than that day plus the minimum days, tested on both sides of the boundary

**Given** the part Candy Canes, the as-of date 2026-12-11 and no minimum days
**When** the next-expiring-lot function runs
**Then** it uses minimum days 21 and returns the lot in `expected/`: 10 units, expiring in 2028, with the product's `uid` of the inventory row, the as-of date used and the minimum days used
**And** it never returns a lot of quantity 0
**And** for a part, date and minimum days where no lot qualifies (the case and its counts are recorded in `expected/`), it returns no lot and the counts of lots skipped as expired, as too soon to ship and as empty
**And** it is the one function the pack-first list will use (AD-4); no second implementation exists

**Given** the engine code of this story
**When** CI runs its static checks
**Then** the engine imports the Python standard library only, reads no clock, file, network or environment value, keeps money as `Decimal`, and returns message keys and numbers, never prose
**And** the AD-1 scan and the clock-read check pass, and the tier 1 tests run in seconds with no instance, no model and no key

- DW-61: A repeat IPM install after a settings command stops on the figure comparison: CompareFigures works figures from the current settings, expected/ holds the default-settings answers (ledger; routed by merge_gate 2026-12-02)
- DW-63: AD-26 spine hygiene: the Conventions rows Epic 1 added (Commands and presses, Clock and context, Datasets/Dataset files, Expected answers, Declarations, Screen build and serving, Screen security headers, Sign-in and session, Demo setting, App frame) carry as-built detail that belongs in the addendum; and the Confirm table still holds rows that now have results in addendum section 6 (ledger; routed by burndown 2026-12-02)
- DW-85: Tier 2 runs every test class in one IRIS session, so the first bridge call fixes that process's Python stamp for every later class; a class that reinstalls or restamps must not leave later classes refused (ledger; routed by cr 2026-12-03)
- [AMENDED 2026-12-03, split at Story 2.1's plan, unattended ruling (decide, product default 4): DW-35, DW-58 and DW-59 moved to Story 2.7, which runs right after this story]

### Story 2.7: Epic 1 decision-sheet items: US spelling in the license tooling, the planning records' wording, and the demo setting's local name

Split from Story 2.1 (unattended ruling, decide, product default 4): the three Epic 1 decision-sheet items routed to Story 2.1 by veto U-36, none of which is engine work. It runs right after Story 2.1.

As a developer building OcuDocket,
I want the license tooling named in US spelling, the older planning records and the handoff worded at AR-106's level, and the demo setting's password rule given an empty local name,
So that every committed file follows the owner-fixed US spelling, no record claims more about the demo's security settings than AR-106 does, and no shipped or leftover account keeps a known password under the demo setting.

**Requirements:** NFR-1, AR-106, AD-16; veto U-36 items (1), (3) and (4); consumes Stories 1.4, 1.13

**Acceptance Criteria:**

**Given** the committed names that use the British spelling "licence"
**When** this story renames them
**Then** `web/licence-exceptions.json` and its key, `web/tools/licences.mjs`, the npm script and its output prefix use "license", every caller and CI step follows, and no committed file outside `_bmad-output/` still uses "licence" in a name, key or command (DW-35)

**Given** the older planning records and `docs/handoff/ocudocket-bmad-handoff.md` named in DW-58
**When** this story rewords them
**Then** they state no more about why the demo's two security settings exist, and no longer call the shipped accounts blocked, than AR-106 does; the spine's AD-16 Prevents line is left for the owner (U-36)

**Given** the demo setting is on
**When** `DemoSetting.Secure` and `Listed` apply the password rule
**Then** they pass an empty local name, so `OCUDOCKET_USER` naming a shipped account, or a `sam` left by a local install, is covered by the rule (DW-59), pinned by a test on a throwaway stack

- DW-35: Committed names use the British spelling licence (web/licence-exceptions.json and its licence key, web/tools/licences.mjs, the npm script licences and its output prefix) against the owner-fixed US spelling (ledger; routed by merge_gate 2026-12-02)
- DW-58: Older planning text and the handoff still say why the demo's two security settings exist or call the shipped accounts blocked (AC 9 'any file of the repository') (ledger; routed by merge_gate 2026-12-02)
- DW-59: Under the demo setting Secure and Listed still leave out the local account's name, so OCUDOCKET_USER naming a shipped account, or a sam left by a local install, keeps a known password off the rule (ledger; routed by merge_gate 2026-12-02)

### Story 2.2: Work on-time share, longest delivery on record and the 48-hour look-ahead, and prove both readers agree

As a developer building OcuDocket,
I want the supplier and weather quantities of step 1 as engine functions, and a check that the rules core gives the same figures over the CSV files and over the instance's tables,
So that tasks 1, 3 and 4 share one implementation of each, and a figure never depends on where the data was read from.

**Requirements:** FR-22 (rule), FR-24 (rule), FR-26 (rule), FR-27 (overdue shipments), NFR-1, AR-32, AR-35, AR-39, AR-87, AD-3, AD-4, AD-21, P-5

**Acceptance Criteria:**

**Given** the supplied dataset
**When** the engine's on-time share function runs
**Then** it counts delivered shipments only, against the requested delivery date, and never the committed date or the ETA field; shipments on the way are not counted
**And** for each of the six suppliers the delivered count, the on-time count and the share to one decimal worked from the two counts equal `expected/` (PRD addendum §1.2: North Pole Confections 287 of 304, 94.4%; Golden Oven Bakery 186 of 292, 63.7%; Cocoa Ridge Chocolatiers 247 of 276, 89.5%; Harvest Hollow Nut Co. 240 of 259, 92.7%; Prairie Crunch Snacks 159 of 267, 59.6%; Ribbon & Box Packaging 262 of 269, 97.4%)

**Given** the supplied dataset and the as-of date 2026-12-11
**When** the engine's longest-delivery-on-record function and the overdue-shipment rule built on it run
**Then** the longest delivery on record is 7 days, from `expected/`
**And** shipments on the way and overdue shipments (on the way at least as long as the longest delivery on record) equal `expected/` (110 shipments, 48,855 units, $271,233; 18 shipments, 9,507 units, $50,882.50), and at 2026-12-14 the overdue figure is the Monday one (41 shipments, 20,884 units, $117,745)
**And** the overdue rule sits here because a step 1 KPI needs it, so the step 3 contract epic does not add it again

**Given** hourly humidity values of one source, the time of that source's newest stored forecast as "now", and the humidity threshold, shortest humid period and look-ahead from the context's settings
**When** the engine's humid-period function runs
**Then** it returns one humid period for each run of consecutive hours at or above the threshold that lasts at least the shortest humid period and starts within the look-ahead of "now", with its start, its length in hours and its highest humidity
**And** a run shorter than the shortest humid period returns nothing, and a run of 12 humid hours returns one period, never one per hour
**And** a run that has already started at "now" is returned marked as under way; the rule for it is the storm warning module's (Story 7.1), not this function's
**And** "now" is an input; the function never reads the clock
**And** tier 1 tests cover a run of exactly 12 hours, one of 11, one at 89%, one starting exactly at the 48-hour edge and two runs in one forecast

**Given** a tier 2 instance with the supplied dataset loaded by the skeleton's install
**When** the rules core runs over the tables reader and over the CSV reader of `ocudocket_io`
**Then** every figure of Stories 2.1 and 2.2 is the same from both readers (AD-21)
**And** the check runs on every story that touches the readers or the engine

- DW-94: The install does not compare the step-1-engine expected file yet (step 1 off; table column names differ from the CSV files); once the tables reader agrees, the install compares the engine's figures whose step is on, or the story records why not (ledger; routed by spec_gate 2026-12-03)
- DW-101: ci/readme.py knows only plug-in owners: a README marker naming step-1-engine would fail and an unmarked step 1 figure would pass unchecked; teach it engine owners (ledger; routed by cr 2026-12-03)

### Story 2.3: Declare the humidity readings, humid periods and feed events, and the storm warning's settings

As a developer building OcuDocket,
I want `OcuHumidityReading`, `OcuHumidPeriod` and `OcuFeedEvent` declared with their final shapes, and the storm warning's settings declared with their install values,
So that the task 3 lane and the issue seam can write and read them without ever changing a permanent custom object.

**Requirements:** FR-30 (foundation), FR-33 (storm warning settings), NFR-11, AR-3, AR-7, AR-59, AD-2, AD-6, AD-13, AD-20

**Acceptance Criteria:**

**Given** a clean instance
**When** the installer runs the declarations of this story
**Then** the custom objects `OcuHumidityReading`, `OcuHumidPeriod` and `OcuFeedEvent` exist, created through the product's data model API by declaration classes in `OcuDocket.Ops`, in the installer's order (custom objects after roles, before production items)
**And** their names are exactly these, because a custom object is permanent once created

**Given** the declaration of `OcuHumidPeriod`
**When** its shape is read back from the product
**Then** the declaration lists the head of AD-6 first, in order: `uid` (the record's key, built by the writer, AD-27), `kind`, `subject`, `state`, `issueUid`, `listedAt`, followed by the failure cause (`action` or `product`), and the shape read back from the product holds every declared attribute with its declared type [AMENDED 2026-12-03, Story 2.3 plan, unattended ruling (decide): measured on a throwaway stack, the product lists attributes alphabetically and keeps no declared order, so order is checked on the declaration; was "it starts with the head of AD-6, in order"]
**And** it holds the humid period's source, start, length in hours, highest humidity and the time of the data it was worked from
**And** the story decides whether the optional soft goods block is stored on the record or worked when the warning is read, and fixes the shape so that step `soft-goods` adds no field; the decision is written in the declaration's documentation

**Given** the declarations of `OcuHumidityReading` and `OcuFeedEvent`
**When** their shapes are read back
**Then** a reading holds its source (weather source or recorded sample), the hour it describes, its relative humidity, whether it is a current reading or a forecast hour, and the time of its data (the fetch time, or the recorded time for the recorded sample)
**And** a feed event holds the attempt's time and its outcome: good, no answer, refused connection, or an answer that could not be read

**Given** the `OcuSetting` object from the skeleton
**When** the installer runs this story's settings declaration
**Then** records exist for the humidity threshold (90% relative humidity), the shortest humid period (12 hours) and the storm warning's look-ahead (48 hours), each set at install and not changeable on the screen
**And** a repeated install leaves a setting that already has a record as it is
**And** this story declares no soft goods categories record; Epic 27 declares it with `STEP = "soft-goods"`

**Given** an instance already holding these objects and records
**When** the installer runs again, on the Docker path and on the IPM path
**Then** nothing is created twice and nothing is replaced, relying on the skeleton's recorded result for creating a custom object that already exists
**And** a tier 2 test reads the three objects and the three setting records back through the data API, and the install tier's IPM clean install creates them too

### Story 2.8: CI runs green on GitHub-hosted runners

A fix-forward story (owner instruction U-41, item 1): the first GitHub Actions run (run 1 on branch `ci-check/run-1`) had two red jobs. Charted next in order (unattended ruling, veto, `reason=fix_forward`).

As a developer building OcuDocket,
I want every CI job to pass on GitHub-hosted runners,
So that CI is evidence for the epics' "CI runs the fast tiers on every change and the rest on merge" criterion, not a construction.

**Requirements:** NFR-1, AD-22, AD-23; owner instruction U-41 item 1; consumes Stories 1.1, 1.15, 2.6

**Acceptance Criteria:**

**Given** `.github/workflows/ci.yml`
**When** a branch named `ci-check/<anything>` is pushed
**Then** the workflow runs on it: the push trigger is exactly `main` and `ci-check/**`, `pull_request` stays `main` only and `workflow_dispatch` stays
**And** `ci/tests/package-files.test.sh` requires exactly those two push branches (run 1's `static` job failed on the old `[main]` assertion)

**Given** the `install` job's cases from the README, run in the job's order on a GitHub-hosted runner
**When** the case before "capture failure" (a custom stack whose `OCUDOCKET_USER` names a product account) has run
**Then** "capture failure" reaches its planned obstacle instead of stopping on "The account SuperUser already exists and is not an OcuDocket account": the cause of the leak is found on a fresh stack in both orders and fixed in the test or the installer, so every case creates and removes the state it asserts on (Rule 19)

**Given** the `tier3` job
**When** it runs
**Then** it runs whatever tier 3 tests exist and its log shows how many ran; when the source lists tier 3 tests and the run ran fewer or none, the job fails; with no tier 3 test (until Epic 3) it prints `PASS tier 3: 0 tests` [AMENDED 2026-12-03, Story 2.8 plan, unattended ruling (decide): run 1's 9 s was the designed zero-count path; was "a job that ran none fails"]

**Given** this story's commit
**When** the epic head is pushed to a new branch `ci-check/epic2-run-<n>` (never `main`; no branch is deleted)
**Then** every job is green on that exact head, read with `CI status`; each run's id, result and job minutes are recorded; at most 10 runs in all (run 1 counts), after which the state goes to the owner

### Story 2.9: A later install completes partly written seed records, and a refusal says what remains

A fix-forward story (owner ruling U-34 on DW-27, with the retrospective's R-17): Story 2.6, which carried the install's re-run fixes (A-10), is done. AD-12's order stands; the wider U-10 limit is accepted. Epic 18 installs the demo with this.

As a developer building OcuDocket,
I want a later install to finish a partly written set of seed records, and a refused install to say what it left and how to finish,
So that an install stopped after its declarations never blocks every later install.

**Requirements:** FR-1, NFR-1, AD-12; owner ruling U-34 (DW-27), retrospective finding R-17; consumes Stories 1.11, 1.14, 2.0, 2.6

**Acceptance Criteria:**

**Given** a seed declaration that stopped partway, so that some of its records exist
**When** a later install runs
**Then** it completes the set instead of stopping, when every record already there is one the declaration would have written, with the same value [AMENDED 2026-12-03, Story 2.9, owner ruling U-34]
**And** any other state (a record the declaration would not write, or one with a different value) still stops the install, as today

**Given** an install refused after the declarations ran
**When** it reports the refusal
**Then** the message says what remains (the service account, the settings object and its records) and that running the install again completes it, or, on Docker, to start on a new volume [AMENDED 2026-12-03, Story 2.9, owner ruling U-34]

- DW-27: A first install refused after the declarations ran can leave ocudocket_service, SC.Data.OcuSetting and its records; owner ruling U-34: the wider limit is accepted, AD-12's order stands, and a later install completes a partly written set (ledger; routed by owner 2026-12-03)

### Story 2.10: The next-expiring-lot answer lists its cutoff and every lot it skipped

A fix-forward story (owner instruction U-41, items 2 and 3): Story 2.1, which built the next-expiring-lot function and the `expected/` files, is done. The contract part of item 3 is in Story 2.4.

As a developer building OcuDocket,
I want the next-expiring-lot function to give its cutoff date and each lot of the part it skipped, with the reason, and `expected/` to record them,
So that Task 2's answer shows why a lot was or was not chosen, not only counts.

**Requirements:** FR-25, AD-4, AD-21; owner instruction U-41 items 2 and 3; consumes Story 2.1

**Acceptance Criteria:**

**Given** a part, an as-of date and a minimum days
**When** the next-expiring-lot function runs
**Then** its answer states the cutoff date (the as-of date plus the minimum days) and lists each lot of that part it skipped, with its expiry date, quantity and reason (expired, too soon to ship, or empty), whether or not a lot qualifies, beside the counts it already gives [AMENDED 2026-12-03, Story 2.10, owner instruction U-41]
**And** `expected/` records the cutoff and the skipped lots for the Candy Canes example and for the no-lot case

**Given** the as-of date 2026-12-11 and minimum days 21
**When** the function runs for a part with a lot expiring on the cutoff date (January 1, 2027)
**Then** that lot is too soon to ship, and `expected/` records this boundary example for the parts whose lots expire that day (to be checked against the supplied data: PART004 70 units, PART007 2,900, PART011 410) [AMENDED 2026-12-03, Story 2.10, owner instruction U-41]

**Given** the stock figures in `expected/`
**When** the expiring-within-21-days share is recorded
**Then** the share with expired stock included is recorded beside it, worked from its two counts (expired units plus units expiring within 21 days, over stock on hand) [AMENDED 2026-12-03, Story 2.10, owner instruction U-41]

### Story 2.4: Write the step 1 calls into the contract, with the warning's part of the shared shape

As a developer building OcuDocket,
I want the `kpis`, `lots/next-expiring` and `humidity` calls written into `contract/` before either side builds them, with their area classes routed,
So that the screen, the task lanes and later the MCP server build against one agreed shape.

**Requirements:** FR-41 (step 1 calls), FR-25, FR-48, AR-61, AR-62, AR-63, AR-66, AR-67, AR-68, AR-70, AD-14, AD-15, AD-28

**Acceptance Criteria:**

**Given** the skeleton's `contract/` layout and common file
**When** this story adds one OpenAPI 3.1 file each for `kpis`, `lots/next-expiring` and `humidity`
**Then** each call is under `/ocudocket/api/v1`, with kebab-case paths, camelCase fields, the envelope (as-of date, dataset, state version, payload under `data`), the one error shape, no paging, money as decimal strings with two places, dates as `YYYY-MM-DD` and instants as ISO 8601 UTC with `Z`
**And** the bundled contract validates, and the screen's generated API types regenerate from it with no drift (tier 1)

**Given** the `kpis` file
**When** it is read
**Then** it describes the list of loaded KPIs, each with its name, its figure as its own field with display text and raw value, its unit words, an optional setting line, optional rows (name, value, the two counts), and its definition in three terms (what is counted, against which date, what is left out)
**And** it describes the task check comparisons for the KPI-based checks: each row with what is checked, the README's answer, the figure now and one mark (matches, changed since the list was last fresh, differs), or, on other data, the one line that nothing is compared

**Given** the `lots/next-expiring` file
**When** it is read
**Then** the call takes a part, and optionally an as-of date and a minimum days, and returns the lot's quantity, expiry date and the product's `uid` of the inventory row, the as-of date and minimum days used, the current setting where it differs from the minimum days used, or, when no lot qualifies, the API's own sentence with the counts of lots skipped as expired, too soon to ship and empty
**And** every answer, whether or not a lot qualifies, also states the cutoff date (the as-of date plus the minimum days) and lists each lot of that part it skipped, with its expiry date, quantity and reason (expired, too soon to ship, or empty), as Story 2.10's engine answer gives them [AMENDED 2026-12-03, Story 2.4, owner instruction U-41]
**And** an unknown part and an invalid date each have a stable code, which this story adds to Epic 1's list of codes in `contract/`, naming that file in its record as AD-23 allows a contract epic
**And** its example uses HTTP Basic with the account, so it runs as one command
**And** it describes task check 2's row with its mark

**Given** the `humidity` file
**When** it is read
**Then** it describes the humidity figures: the latest live reading with its time, the forecast peak with its time, whether the live figures are stale, the recorded sample's figure with its recorded time, and the source of each
**And** it describes the warning part of the AD-28 shape: the head; facts, each a figure with its notes; the source and the time of the data as clock-time fields; the assumption note; and the optional soft goods block
**And** it declares the two-counts block (a share beside its two counts) once, for every later item to use
**And** it describes task check 3's rows and the latest live reading or its absence

**Given** the skeleton's `OcuDocket.Api.Area`
**When** this story adds the classes `Kpi`, `Lots` and `Humidity` with the prefixes `kpis`, `lots/next-expiring` and `humidity`, each naming step `1`
**Then** the router forwards each prefix, every route matches the contract, and the status call's features list the three prefixes only when step `1` is switched on
**And** until a task epic fills a route, it answers with the one error shape and a listed code, never a raw error and never a figure
**And** every call without a sign-in gets the platform's bare 401 (tier 2)

**Given** the call's parameter and field names and the dashboard's name
**When** the screen or the README needs them
**Then** they come from catalog entries in one class extending `OcuDocket.Text.Catalog`, so the README and the screen agree

- DW-99: Pin the step 1 engine's public functions (Stories 2.1 and 2.2) in ci/seams.txt with the contract calls (ledger; routed by lead 2026-12-03)

## Epic 3: Warnings raised and withdrawn as the product's own issues

A warning that OcuDocket detects becomes an issue in the product, raised by the product's KPI, analyzed by the product, and withdrawn when its condition passes, with nothing left behind. This epic owns the candidate head, the one recompute, the candidate writer, the reconciler and its timer, the analysis item with no task, the queue's poll interval, and the class that turns a head record into the shared shape.

### Story 3.0: Epic 2 Deferred Cleanup

Epic 3's start-of-epic triage (retrospectives `epic-1-retro-2026-12-03.md` action item A-12, finding R-9, and `epic-2-retro-2026-12-04.md` action item A-7, finding R-3): when the install counts as ready, and what the step after the install waits for, settled before Story 3.1 adds the first install-time command. Split at insertion into Stories 3.0, 3.4 and 3.5 (unattended ruling, decide, product default 4); this part runs first.

As a developer building OcuDocket,
I want the IPM path to report ready only on the same terms as the Docker path, and the step after the install to judge only the candidates this install wrote,
So that the first install-time command cannot leave an instance that says it is ready before its after-install step has run, and a repeat install is not stopped by a candidate that failed in an earlier life of the instance.

**Requirements:** FR-1, NFR-1, AD-12, AD-17, AD-22, AD-27; retrospective action items Epic 1 A-12 (R-9) and Epic 2 A-7 (R-3); consumes Stories 1.3, 1.17, 2.3, 2.6

**Acceptance Criteria:**

**Given** an install on the IPM path (no sibling folder) whose after-install step has not yet finished, or has failed
**When** anything asks whether the instance is ready (the saved-copy readiness check, the status call)
**Then** the answer is the same as on the Docker path for the same moment: not ready until the step after the install has ended, and failed when it failed (Epic 1 R-9)
**And** a test pins the gap, failing when ready is read from the install's end alone

**Given** a head-object row in the state `failed`, or open with no `listedAt`, that was written before this install started (an earlier install whose step after the install passed, a restore of an older saved copy) [AMENDED 2026-12-04, Story 3.0, unattended ruling: an install that stopped on a failed candidate still stops its repeat on that volume, as AD-7 requires]
**When** the step after the install waits for candidates to be listed
**Then** it judges only rows written since this install started, so the older row neither stops the install nor makes it wait (Epic 2 R-3)
**And** a test with an older failed row and an older unlisted row pins it, failing when every row is counted

**Given** a row written during this install that fails, or is still not listed when the wait runs out
**When** the step after the install judges it
**Then** the install stops with the existing plain messages, as today, pinned by the existing tests

**Given** the changes of this story
**When** the install tier and tier 2 run on a throwaway stack
**Then** the default install, the demo install and the IPM clean install still pass, and every new case runs on the throwaway stack only

### Story 3.4: Epic 2 deferred cleanup, part 2: a stale Python process is refused, and a repeat in the same process is not

Epic 3's start-of-epic triage, part 2 (retrospective `epic-2-retro-2026-12-04.md` action item A-6, findings R-1 and R-2; ledger DW-84, re-owned here from Story 3.1 by the same ruling). Runs before Story 3.1, the first story whose commands call the bridge on every recompute.

As a developer building OcuDocket,
I want the bridge's freshness check to recognize exactly the processes that hold old modules,
So that a repeat install in the same terminal works, and a process that loaded OcuDocket's Python before an upgrade, or before a rolled-back repeat, is refused with the restart text instead of running old code.

**Requirements:** FR-1, AD-1, AD-12, AD-17; retrospective action item Epic 2 A-6 (R-1, R-2); ledger DW-84; consumes Stories 2.0, 2.5, 2.9

**Acceptance Criteria:**

**Given** an IRIS process that already called the bridge, and a second install run in that same process with the same files on disk
**When** the second install calls the bridge
**Then** the call is not refused; the install proceeds as a fresh one would (R-1, DW-84)
**And** a test runs two installs in one process and pins it

**Given** a process that imported OcuDocket's Python package before the freshness mark existed, or before files on disk changed (an upgrade, a repeat whose transaction rolled back while the copied files stayed)
**When** it calls the bridge
**Then** it is refused with the existing restart text, naming no plug-in (R-2)
**And** a test pins each case, failing when the stale process is let through

**Given** the decision recorded with DW-84 (the mark is a digest of the copied files, checked at call time)
**When** the story is planned
**Then** the plan follows it, or records under Design Notes why another mark meets these criteria, consistent with AD-1

- DW-84: A repeat install in a process that already used the bridge is refused with the restart text (under PluginMessage when the plan loads nothing) (ledger; routed by burndown 2026-12-04; re-owned to Story 3.4 by x0 2026-12-04)

### Story 3.1: Recompute every loaded warning in the change item and write its candidates

As a developer building OcuDocket,
I want one recompute inside `OcuDocket Changes` and one candidate writer that keeps each candidate's head record in step with what `detect` returns,
So that every warning, and later every decision and job, is written open once, updated in place, withdrawn when its condition passes, and never written again before a reset.

**Requirements:** FR-11 (raised once between resets), FR-22 (foundation), AR-36, AR-37, AR-45, AR-51, AD-6, AD-10, AD-27

**Acceptance Criteria:**

**Given** a test-only warning plug-in, kept with the tests and loaded only by the test configuration (no release switches it on), exposing `KIND`, `STEP` and `detect`, whose candidates are `OcuHumidPeriod` records under its own kind id
**When** a command that recomputes runs in `OcuDocket Changes`
**Then** the recompute is one bridge call through `OcuDocket.Rules` that runs `detect` of every loaded kind, job and warning over the dataset and the stored readings
**And** a plug-in of a step that is switched off is not run
**And** the recompute command carries the skeleton's install-time mark on the command base (Story 1.12), so the installer sends it on its first run with no edit to the installer

**Given** the result of that one recompute
**When** the candidate writer (one class in `OcuDocket.Flow`) matches it by `uid`
**Then** a returned candidate with no record is written open, with the `uid` `<kind id>__<subject>`
**And** a returned candidate that is open or confirmed is updated in place and keeps its state and `issueUid`
**And** an open or confirmed candidate that was not returned becomes withdrawn
**And** a settled, withdrawn or failed candidate is never written again before a restore, returned or not
**And** state, `issueUid` and `listedAt` are set only through the writer, and only through the product's data API from `OcuDocket.Product` (the AD-1 scan passes)

**Given** a recompute that wrote or withdrew a candidate
**When** the command ends
**Then** the change item has built OcuDocket's own cubes (not the candidate cubes), queued one reconcile, and moved the state version
**And** a recompute that changed nothing a reader sees leaves the state version as it was

**Given** a tier 2 instance with the test plug-in switched on
**When** three commands run in turn, with the plug-in returning its subject, then not returning it, then returning it again
**Then** the record reads open, then withdrawn, then still withdrawn
**And** a tier 1 test covers the `uid` rule and the writer's match table

### Story 3.2: Raise a warning's issue through the product's KPI and list it

As a developer building OcuDocket,
I want an issue-raising KPI pattern a kind reuses, the reconciler, and the analysis item that ends a warning's analysis with no task,
So that every open warning becomes one product issue raised by the product's own KPI, and is listed only once its analysis has ended.

Split 2026-12-04 into Stories 3.2 and 3.6 (unattended ruling, decide, product default 4): the reconciler's timer and the tier 3 install case moved, unchanged, to Story 3.6, planned next.

**Requirements:** FR-22, FR-26 (foundation), NFR-8, NFR-11, AR-17, AR-41, AR-47, AR-48, AR-49, AR-50, AD-6, AD-7, AD-8, AD-15, AD-19

**Acceptance Criteria:**

**Given** the issue-raising KPI pattern, a declaration a kind subclasses with its kind id and its head object
**When** a kind's declaration uses it
**Then** the installer creates one KPI `Ocu<Name>` over a cube in `OcuDocket.BI` of that object's head records, counting the kind's open and confirmed records; the kind chooses nothing else
**And** the service account gets select rights on that cube's listing table, which `kpiissues` needs
**And** OcuDocket never creates an issue through the data API

**Given** any install
**When** the installer's declarations run
**Then** `CallInterval` of the shipped production item `Queue Issue Analysis` is 1 second, set through the production's configuration, and the product's production class and core package are not edited
**And** the production items `OcuDocket Analysis` and `OcuDocket Reconciler` are added through the production's configuration

**Given** an open candidate with no `issueUid`
**When** the reconcile command runs
**Then** in order it builds the candidate cubes, calls `kpiissues`, calls `runissueanalysis` for each new issue, and has the candidate writer record `issueUid`
**And** the product's issue carries the record's type and `uid`, and its title and text come from the catalog through the renderer, cut to the product's field sizes (128, 64 and 512 characters), with any clock time in UTC saying so
**And** the reconciler is the only caller of `kpiissues`, `runissueanalysis` and `closeissue` and the only builder of the candidate cubes
**And** the reconcile command carries the skeleton's install-time mark (Story 1.12), so the installer sends it after the recompute on its first run with no edit to the installer

**Given** a warning's issue under analysis
**When** `OcuDocket Analysis` runs it
**Then** it binds its analysis to the record the product created for the run, reads what it needs by SQL, and ends the analysis with no options and no workflow task
**And** at the next reconcile one method in `OcuDocket.Product` reads that the analysis ended, the writer sets `listedAt` once, and that run moves the state version

### Story 3.6: Queue a reconcile until every open warning is listed, and report the install ready only once the test warning is listed

As a developer building OcuDocket,
I want the reconciler's timer and an install that waits for its test warning to be listed,
So that a raised warning is listed without anyone running the reconcile command, and an install is ready only when the whole path from recompute to listing works.

Split 2026-12-04 from Story 3.2 (unattended ruling, decide, product default 4): these two acceptance criteria are Story 3.2's last two, unchanged. Needs Story 3.2's reconcile command and analysis item.

**Requirements:** FR-22, NFR-8, NFR-11, AR-48, AR-49, AR-50, AD-7, AD-8, AD-19

**Acceptance Criteria:**

**Given** an open candidate with no `listedAt`
**When** time passes
**Then** the `OcuDocket Reconciler` timer queues a reconcile every 5 seconds, and stops queuing when no open candidate lacks `listedAt`

**Given** an install with the test warning switched on
**When** the installer sends its first recompute and reconcile
**Then** the install reports ready only after the test warning is listed (tier 3, on merge)
**And** the test finds exactly one product issue for the record, an ended analysis with no task, and `listedAt` set within 2 minutes
- DW-176: The installer's UpdateProduction call has no test that goes red when it is dropped, and OcuDocket Analysis's refusals are untested (ledger; routed by harvest 2026-12-04)

### Story 3.3: Withdraw or fail a warning's issue cleanly, and serve it in the shared shape

As a developer building OcuDocket,
I want withdrawn warnings closed through `closeissue`, warnings the product cannot make ready marked failed, and one class that turns any head record into the AD-28 shape,
So that nothing is left waiting in the product, a failed warning stays visible until a reset, and every area serves warnings the same way.

Split 2026-12-04 into Stories 3.3 and 3.7 (unattended ruling, decide, product default 4): the shape class's acceptance criterion moved, unchanged, to Story 3.7, planned next. This story keeps the withdrawal, the failure and the ledger items below.

**Requirements:** FR-10 (failed), FR-11, FR-22, NFR-11, AR-48, AR-51, AR-54, AR-68, AD-3, AD-7, AD-8, AD-19, AD-27, AD-28

**Acceptance Criteria:**

**Given** a listed test warning whose condition no longer holds after a recompute
**When** the next reconcile runs
**Then** it first calls `closeissue` for each withdrawn candidate, in parallel, before anything else
**And** afterwards the product holds no open issue, analysis, workflow task or waiting process for it (tier 3)

**Given** that withdrawn warning
**When** a later recompute returns its subject again
**Then** no new record and no new issue appear before a restore

**Given** an open candidate whose issue the product has not made ready 120 seconds after `runissueanalysis`, or whose issue the product failed or closed
**When** the reconciler next runs
**Then** the candidate becomes failed with the cause `product`, through the writer, and is not raised again before a restore
**And** the 120 seconds are read through the one clock method in `OcuDocket.Core`, as AD-3 allows the reconciler

- DW-175: An analysis that ends in a status other than completed leaves its record unlisted; IssueOf can bind a product-closed issue to a reopened record (ledger; routed by harvest 2026-12-04)
- DW-181: A reconcile that fails after it wrote a listedAt never moves the state version for that listing (ledger; routed by cr 2026-12-04)

### Story 3.7: Serve a warning's head record in the shared shape

As a developer building OcuDocket,
I want one class that turns any head record into the AD-28 shape,
So that every area serves warnings the same way.

Split 2026-12-04 from Story 3.3 (unattended ruling, decide, product default 4): this acceptance criterion is Story 3.3's last one, unchanged. Needs Story 3.3's failed state (a failed record is served as it stood when it failed).

**Requirements:** AD-28, AD-19, AR-54, NFR-11 (from Story 3.3)

**Acceptance Criteria:**

**Given** any record that carries the head
**When** the one shape class turns it into the AD-28 warning part
**Then** the result holds the head, the facts as figures with display text and raw value, their notes, the source and the time of the data as clock-time fields, and the assumption note, all text from the catalog through the renderer
**And** the optional soft goods block is absent when nothing provides it
**And** a failed record is served as it stood when it failed, with its state, its cause and no rows
**And** a tier 2 test validates the test warning's shape against the warning part of the `humidity` contract file
**And** no other class builds this shape; the Humidity area, the strip and a settled decision's copy all use it

### Story 3.5: Epic 2 deferred cleanup, part 3: small engine fixes, the CI time limits and the records of the hosted runs

Epic 3's start-of-epic triage, part 3 (retrospective `epic-2-retro-2026-12-04.md` action items A-2, A-3 and A-9: findings F-2, F-4, F-12, R-5, R-6, R-8, R-13; ledger DW-121, re-owned here from Story 30.3 by the same ruling). Runs last in the epic; nothing in Stories 3.1 to 3.3 depends on it.

As a developer building OcuDocket,
I want the engine's small boundary defects fixed while they are cheap, CI's time limits raised before the next hosted run, and the planning records to say what the hosted runs measured,
So that a second dataset does not round money the wrong way, a bad row names itself, and the records stop saying no workflow has run.

**Requirements:** AD-4, AD-21, AD-22; retrospective action items Epic 2 A-2, A-3, A-9

**Acceptance Criteria:**

**Given** the default minimum days (F-2)
**When** the engine, the figure comparison and the setting declaration each need it
**Then** the value has one source, or a tier 1 test fails when the three disagree, and the figure comparison's `found` case uses a file's own minimum days when it gives one

**Given** an order line whose value does not divide evenly by its quantity (R-5)
**When** the engine works a unit price times units
**Then** it multiplies before it divides, so value 0.11 over quantity 6 for three units gives 0.06, pinned by a tier 1 test

**Given** an order line with an empty quantity or value (R-6)
**When** the engine reads it
**Then** it stops with a message that names the row, pinned by a test

**Given** a plug-in module whose id would equal the engine owner's id (R-8)
**When** plug-ins are found
**Then** the name rule refuses it, pinned by a test

**Given** the input functions the figure comparison calls through the bridge by name (R-13)
**When** the static check reads `ci/seams.txt`
**Then** each of them, and `agreement.differences`, is pinned, so a rename fails the static check

**Given** the hosted CI workflow (A-3, DW-121, F-12)
**When** its jobs run
**Then** the `static`, `install-probes` and `install-refusals` time limits leave at least the headroom the install job got in Story 2.8, measured against run 47199467924's job minutes

**Given** the addendum and the spine (A-2, F-4)
**When** a reader looks for what hosted CI measured
**Then** they name the hosted runs 2, 3 and Epic 2's final run with their ids and per-job minutes, and no longer say that no workflow has run

- DW-121: A slow Chromium package mirror, which cancelled run 2's install job, would also push static, install-probes and install-refusals past their caps (ledger; routed by burndown 2026-12-04; re-owned to Story 3.5 by x0 2026-12-04)
- DW-127: F-2: the default minimum days lives in three places with no test tying them (ledger; routed by x0 2026-12-04)
- DW-128: R-5: unit prices divide before multiplying, so half-cent cases round down (ledger; routed by x0 2026-12-04)
- DW-129: R-6: an empty order-line quantity or value fails without naming the row (ledger; routed by x0 2026-12-04)
- DW-130: R-8: a plug-in module can take the engine owner's id (ledger; routed by x0 2026-12-04)
- DW-131: R-13: the bridge-called input functions are not pinned in ci/seams.txt (ledger; routed by x0 2026-12-04)

## Epic 4: KPI tiles, task checks and the guide's frame

Sam's screen shows warehouse KPI tiles with their definitions one step away. With the guide on, a juror sees the guide strip, the four ways into the tasks under the contest's names, and a task check that puts the README's expected answer beside each figure with a match, changed or mismatch mark. A switch hides the guide and every contest word with it. This epic owns the KPI plug-in, the one reader of KPI figures, `kpi-tile`, `kpi-definition`, `task-check` with its three marks, the guide strip with its switch and the collection of guide steps.

### Story 4.1: Serve KPI tiles and task-check marks from the product's KPI framework

As a developer building OcuDocket,
I want a KPI plug-in declaration, the one reader of KPI raw figures, the generic serving of the `Kpi` area and the one class that marks a task check row,
So that each task lane adds a KPI or a task check by adding a declaration and an `expected/` file, with no route of its own.

**Requirements:** FR-28, FR-48 (marks), AR-56, AR-57, AR-70, AD-4, AD-5, AD-21

**Acceptance Criteria:**

**Given** the KPI plug-in declaration type, a subclass of `OcuDocket.Core.Declaration`
**When** a declaration names its KPI `Ocu<Name>`, its cube in `OcuDocket.BI`, its catalog keys (name, unit words, the one-line definition where there is one, the three definition terms) and its place in the grid
**Then** the installer creates the KPI definition through the product's documented KPI calls, in the KPI-definitions place of the declaration order
**And** no KPI is defined as a percentage

**Given** the one reader of KPI raw figures in `OcuDocket.Product`
**When** the `Kpi` area or the change item reads a KPI
**Then** it gets the KPI's raw values for the install's as-of date only, through the product's documented KPI value call
**And** a share is worked by OcuDocket from its two raw values and formatted by `OcuDocket.Text` to one decimal; the product's rounded percentage is never served
**And** a zero denominator, which the product answers with a 500, is handled by the reader and never reaches a caller as a raw error
**And** nothing else in OcuDocket reads a KPI value

**Given** a test-only KPI over a test-only cube, both loaded only by the test configuration
**When** `GET /ocudocket/api/v1/kpis` is called
**Then** it lists every loaded KPI in grid order, each with its figure as display text and raw value, its unit words, its optional setting line and rows, and its definition, as the `kpis` contract describes
**And** the figure equals the test cube's value (tier 2)

**Given** the task-check mark class, called by the `Kpi`, `Lots` and `Humidity` areas
**When** it marks a row on the supplied dataset at the default as-of date
**Then** a figure equal to its `expected/` answer is "matches"
**And** a differing figure is "changed since the list was last fresh" when the instance state says an action has been applied since the saved copy, and "differs" when none has
**And** on any other dataset or as-of date it compares nothing and returns the one line that says so
**And** a task counts as matching when none of its rows is "differs"
**And** a tier 1 test covers every case, and no other class works a mark

**Given** a task check whose rows are KPI figures
**When** a task epic adds its KPI declarations and its `expected/` file
**Then** the `Kpi` area's task check call serves the task's rows with their marks from those alone, so tasks 1 and 4 add no route

### Story 4.2: Show the warehouse KPIs as tiles with their definitions one step away

As Sam,
I want the warehouse KPIs as tiles under the decision list, each with its definition one tap away,
So that I see the figures I care about and how each is counted, without a chart and without leaving the screen.

**Requirements:** FR-27 (the grid), FR-28, NFR-4, NFR-5, NFR-7, UX-DR76, UX-DR77, UX-DR78, UX-DR81, UX-DR118, UX-DR120, UX-DR136

**Acceptance Criteria:**

**Given** the home view with step 1 on
**When** it loads
**Then** the heading "Warehouse KPIs" and the `kpi-tile` grid fill the KPI slot of the home view, below the decision list and "To do and watch", with the guide on and with it hidden
**And** the grid is one container of three equal columns; a tile declared wide spans two columns; the last tile of a row, like the last tile of the grid, widens to the row's end, so no cell is empty with 7 or 8 tiles; a row is as tall as its tallest tile

**Given** a `kpi-tile`
**When** it shows its figure
**Then** it shows the name muted, the figure in the figure token with its unit words in body on the same line, then the muted line that applies (one-line definition or setting line), and "Definition" at label size at the bottom
**And** a multi-value KPI shows rows (name, value, count)
**And** there is never a chart, gauge or trend mark, and clock-time fields wrap and grow the row
**And** every string and figure comes from the API or the generated catalog strings; the tile formats no number

**Given** `kpi-tile`'s "changed" state (UX-DR78)
**When** a caller sets it as an input on a tile (component test, tier 1)
**Then** the tile's figure shows the changed look and the "Changed" pill, and the tile keeps no record of its own of which figures moved
**And** the screen-wide record of the figures a person's own action moved is Epic 11's, which sets this state on any view with no edit to this epic's files

**Given** the tiles are loading, or the `kpis` call fails
**When** the home view shows the grid's place
**Then** one `progress-line` stands in place of the whole grid while loading
**And** on failure the failure notice with "Try again" stands in place of the grid, and "Try again" reloads the grid only
**And** when the state version moves, the shell's refetch updates the figures in place without moving the reader

**Given** a tile's "Definition" link
**When** the reader presses it
**Then** the `kpi-definition` opens in place inside the tile under its link, growing the row: a canvas box with a line border and radius sm, the KPI name in body-strong, and the terms "What is counted", "Against which date" and "What is left out" beside their text (stacked in a one-column tile)
**And** the same control closes it; no definition is open on arrival; its in-place states are loading and the failure notice

**Given** the test-only KPI from Story 4.1
**When** the component tests (Vitest) and the browser test (Playwright, Chromium) run
**Then** a definition is one step from the home view, "Definition" has a touch target of at least 44 px, both color modes meet the contrast targets, and a tile with no KPI of its feature loaded is absent, not disabled

### Story 4.3: Open a task check from the four ways into the tasks, and find Other views

As a juror,
I want the four contest tasks listed under their contest names, each opening its task check in one press, and the other views listed below,
So that I can check each task against the README's answer without searching the screen.

**Requirements:** FR-3 (tasks one step away), FR-48 (mechanics), FR-47, UX-DR82, UX-DR83, UX-DR93, UX-DR94, UX-DR95, UX-DR115, UX-DR129

**Acceptance Criteria:**

**Given** the guide is on and task areas are present
**When** the home view loads
**Then** the label "The four tasks" and one `task-way` for each present task show in two equal columns, generated from the task areas' `guide` files, each a native link with a surface fill, a 1.5 line-strong border, radius md, a minimum height of 56, its name in body-strong and an action-ink chevron
**And** one press on a `task-way` opens its task check (one step, FR-3)
**And** with the guide hidden the label and the four ways leave no space, and a task check's address opens the home view with the banner "That page is not available now. This is the decision list."

**Given** a task check opens
**When** it loads
**Then** it is a view with the back-link "Decision list", its title in display-lg (focus moves to it), the one line on what the contest asks, and a table in a container with a canvas head row on the grid 1fr · 264 · 264
**And** each row has two lines: what is checked, with the README's answer and the figure now in body-strong; then the mark as a `status-pill` with its sentence
**And** the marks read "Matches the README" (success, with a check) "This figure is the README's.", "Changed since the last reset" (neutral, no icon) "A decision, a job or a change in Settings has changed the data since the list was last fresh. The README's answer is for a fresh list.", and "Differs from the README" (warning, with a triangle) "Nothing has changed the data, and this figure is not the README's."
**And** on other data one muted line above the table replaces every mark: "The README's answers are for the supplied dataset as of Friday, December 11, 2026. This screen is on other data, so nothing is compared."
**And** while loading it shows "Loading the check…", and a failed load shows the failure notice

**Given** the home view
**When** it loads, with the guide on or hidden
**Then** the label heading "Other views" stands 36 px below the preceding content, with each present `view-entry` in two columns in the order "Decision log", "Settings", "Dashboards", "Data feed health"
**And** each entry appears with its build step from its area folder, and an absent one leaves no space
**And** an entry that opens a new tab shows the external-link icon in place of the chevron and the muted "Opens in a new tab." after its name, with room for an account line under it

**Given** a test-only task area with a `guide` file and fixture answers in each mark state, and a test-only entry
**When** the browser test runs in Chromium
**Then** each task check is one press from the home view, each mark shows its words and pill, keyboard alone reaches and opens each `task-way`, and the guide-hidden case leaves no contest wording from these components

### Story 4.4: Follow Part 2 of the guide, hide it with one switch, and reach the finish

As a juror,
I want a guide strip that names my next step, opens the view for it, marks each step done from what I actually did, and hides with one switch,
So that I can check the four tasks in a few minutes, and Sam can use the screen with no contest wording on it.

**Requirements:** FR-47 (switch, frame, Part 2, finish), FR-48 (hidden), FR-3, NFR-4, UX-DR43, UX-DR54, UX-DR55, UX-DR56, UX-DR58, UX-DR60, UX-DR61, UX-DR62, UX-DR140, UX-DR141

**Acceptance Criteria:**

**Given** any install (online demo, Docker, IPM) opened for the first time in a browser
**When** the home view loads after sign-in
**Then** the guide is on; the `guide-strip` (a sunken band with a line below and the region landmark "Guide") shows the introduction line "You are Sam, a warehouse manager, on the morning of {as-of date}. These are the decisions your data needs from you." with the as-of date from the API
**And** row one holds "Guide", "About 5 minutes", a line-strong rule, "Next:" with its line, "Open it" (button-primary) at steps 4 to 8 only, and "Hide guide" (button-secondary)
**And** the guide never shows on the sign-in

**Given** the guide's steps
**When** the screen is built
**Then** the guide strip reads its steps from the list of `guide` files (number, label, "Next" line, the view its button opens, the event that completes it) that the skeleton's areas generator collects (Story 1.4), and a step whose area is absent is absent
**And** Part 2 shows under the label "Check the four tasks · about 3 minutes" as an ordered list of `guide-step`s, each with its state in words for a screen reader: upcoming, current (`guide-step-current`) or done (`guide-step-done`)
**And** the labels of steps 4 to 8 are links that open the same view as the button, and the labels of steps 1 to 3 are not controls

**Given** the guide on its route
**When** the reader does what a step asks
**Then** the step is done because of real state seen in API answers, never because a guide control was pressed, and the guide keeps nothing on the server
**And** the current step is the first step not done; Part 2's steps are independent and may complete in any order
**And** a done step stays done until "Run again" or the end of the browser session (kept in `sessionStorage`), and a reset clears nothing of the guide's
**And** "Open it" only opens a view; the guide never approves, confirms, agrees, changes a selection or moves the reader by itself

**Given** the guide frame's one way for a view to report a step event
**When** a view reports one (a decision open, Approve applied, Confirm applied, the decision log open, a task check loaded, task 2's example call answered, and the Approve pressed, Confirm pressed and job rows opened events Epic 11's views also send)
**Then** the frame completes the step whose `guide` file names that event, and records what a step's finish line needs from it (an applied action's title and its first figure before and after)
**And** the views of later epics (Epics 5 to 8, 11 and 17) send their events through it with no edit to this epic's files, so Epic 19 adds `guide` files only (tier 1, proven with a test-only view and `guide` file)

**Given** the "Guide" switch in the header (in the slot the shell's `app-header` leaves for it, Story 1.8) and "Hide guide" in the strip
**When** the reader turns the guide off with either
**Then** both show the one state, the header reads "Guide" with "Off", and the choice is kept in `localStorage` for that browser and address
**And** the strip, the introduction line, the four `task-way`s with their heading and the task checks are gone, and no contest wording shows anywhere (a browser test scans the page for the four contest names, "Task", "README" and "contest")
**And** the KPI tiles with their definitions, the "Dashboards" entry and the demo's "List starts fresh" line stay
**And** steps keep tracking while the guide is hidden

**Given** Part 2 done and nothing in the guide's order open, or all eight steps done
**When** the strip updates
**Then** the finish (`guide-strip-finish`) replaces the introduction line, the "Next" line and both parts: row one holds "Guide", a success "Done" pill with a check, "Run again" and "Hide guide"; then one paragraph with the what-was-seen sentence (with step 1 alone: "No decision was open to try on this visit. You checked the four tasks."), "Task checks: {n} of 4 match the README." (or the other-data variant "Task checks: 4 seen. This data has no README answers."), "Every recommendation here comes from stated rules, with no AI model." and "There is more under "Other views", below the decision list."
**And** "Run again" clears the guide's progress only and changes no data
**And** the finish renders its lines from the `guide` files and the recorded results, so Epic 19's `guide` files supply Part 1's lines (the what-was-seen sentence for an applied action) with no edit to this epic's files (tier 1, proven with a test-only `guide` file that supplies a finish line)

**Given** a window 1024 by 768
**When** the browser test measures the strip
**Then** it is 245 px high with a Part 2 step current and 185 px in the finish, each "Next" line of Part 2 stays on one line, and the first-view rule is measured again with the strip on (the as-of date visible without scrolling; the decision count arrives with Epic 11 and Story 11.1 measures it, O-13)

- DW-146: A task check view already open when the guide turns off stays open (contest words on screen with the guide hidden) until the guide frame closes it (ledger; routed by harvest 2026-12-04)

## Epic 5: Task 1, supplier performance KPI

Sam, or a juror, sees each supplier's on-time share as a KPI over OcuDocket's own cube, with its counts, its definition and task check 1 matching the README.

### Story 5.0: Epic 4 Deferred Cleanup

Epic 4's start-of-epic triage (retrospective `epic-4-retro-2026-12-04.md`, action items A-2 and A-3, findings F-1 and F-3, ledger entry DW-121): the guide-file seam must fail loudly before Story 5.2 adds the first lane guide file, and the CI jobs that run the browser specs need room before Epic 5 adds more of them.

As a developer building OcuDocket,
I want every guide step a lane supplies checked once, by one rule, at build time, and the hosted CI jobs that carry the browser specs given time to finish,
So that a lane's malformed guide file stops the build instead of putting contest words on screen with no switch, and a hosted run is not cancelled by its own time limit.

**Requirements:** FR-47, NFR-16, AD-15, AD-22; retrospective action items A-2 (F-1, DW-121) and A-3 (F-3)

**Acceptance Criteria:**

**Given** the guide steps the area folders supply (`web/src/app/guide/steps.ts`)
**When** the four ways, the strip, the header switch's presence and the finish count are worked
**Then** all four are built from the one well-formed list (the strip steps, carrying `task` and `opens` where a step has them), so a step either shows everywhere it belongs or nowhere (A-3, F-3)
**And** a unit test pins it with a step that the old way filter accepted and the strip filter dropped: it no longer shows as a way

**Given** a guide file whose step is not well-formed (a missing or unknown `event`, a step number outside 1 to 8, no `next`, no `id`)
**When** the screen's generators run (`web/tools/gen-areas.mjs`, or a node check run by the same test command)
**Then** the build fails, naming the area folder and the field, instead of dropping the step without a word (A-3, F-3)
**And** a node test pins the failure with one malformed and one well-formed guide file

**Given** `.github/workflows/ci.yml`
**When** a hosted run carries Epic 4's and Epic 5's browser specs and gallery build
**Then** the `static`, `install-probes` and `install-refusals` time limits leave room for a slow Chromium package mirror (DW-121: run 2 measured 8.25 minutes for that step; `install-probes` took 17m46s of its 20 minutes before Epic 4 added three browser specs), or `--screen` runs in its own job with its own limit (A-2, F-1)
**And** the change is recorded with the measurements it rests on, and no other job changes
- DW-121: A slow Chromium package mirror, which cancelled run 2's install job, would also push static, install-probes and install-refusals past their caps (ledger; routed by x0 2026-12-04)

### Story 5.1: Count each supplier's on-time deliveries in a KPI over OcuDocket's own cube

As Sam,
I want each supplier's on-time share with its two counts on a tile, worked by a KPI over OcuDocket's own cube,
So that I know which suppliers deliver on time, counted the way the definition says.

**Requirements:** FR-24, FR-27 (on-time tile), FR-28, NFR-1, NFR-12, AR-30, AR-32, AR-56, AR-57, AR-58, AD-4, AD-5, AD-21, UX-DR79

**Acceptance Criteria:**

**Given** no shipped cube brings in purchase orders with supplier shipments
**When** this story adds its cube `OcuDocket<Subject>` in `OcuDocket.BI` over purchase orders and supplier shipments, and its KPI declaration (`Ocu<Name>`) in `OcuDocket.Ops`
**Then** the cube counts delivered shipments only, on time when delivered on or before the requested delivery date; shipments on the way are not counted, and no level reads the wall clock
**And** the KPI gives each supplier's delivered and on-time counts as raw values, within the product's limit of one member key per KPI condition (how the six suppliers are expressed is the story's choice, recorded in its declaration)
**And** the cube is declared as a cube declaration, so the change item's cube build picks it up (that it rebuilds it in every recompute is Story 5.3's criterion) [AMENDED 2026-12-04, Story 5.1 split, orchestrator ruling]
**And** this cube and KPI are this epic's alone; Epic 8 reuses them for its dashboard and redefines neither

**Given** a stack installed with the supplied dataset, with the cube built by the test itself through `Product.Cubes.Build` (no production command builds a cube on this branch until Epic 3's recompute merges; the fresh-install case is Story 5.3's) [AMENDED 2026-12-04, Story 5.1 split, orchestrator ruling]
**When** `GET /ocudocket/api/v1/kpis` is called
**Then** the on-time tile's six rows equal `expected/` for this task (PRD addendum §1.2), each share worked by OcuDocket from the two counts to one decimal
**And** check (b) asserts on a live instance that the cube's counts equal the engine's on-time share (Story 2.2) for every supplier (tier 2)

**Given** the tile on the home view
**When** it shows
**Then** it reads "On-time share by supplier", with six rows of the form "Golden Oven Bakery 63.7% (186 of 292)", the muted line "Delivered shipments only, against the requested delivery date.", and "Definition"
**And** it spans two columns at its place in the grid (after overdue shipments, before revenue by basket), has no setting line, never says "unreliable", and is the same at every build step
**And** its definition's three terms come from this task's catalog class, the one place the README check compares with

**And** the criteria that need a production cube build (rebuilt in every recompute, the six rows on a fresh install, the Monday figures) moved to Story 5.3 [AMENDED 2026-12-04, Story 5.1 split, orchestrator ruling]
- DW-158: Story 4.1's tests assume no other Step 1 KPI declaration is loaded; a real declaration turns KpiAreaTest or ci/tier2/kpis.test.sh red on the id list (ledger; routed by x0 2026-12-04)

### Story 5.2: Check task 1 against the README from guide step 5

As a juror,
I want guide step 5 to open task check 1, which sets each supplier's figures beside the README's,
So that I can confirm task 1 in one step and read the KPI's definition beside it.

**Requirements:** FR-24, FR-47 (step 5), FR-48 (task check 1), FR-28, NFR-16, UX-DR56, UX-DR93, UX-DR94, UX-DR96

**Acceptance Criteria:**

**Given** this task's area folder under `web/src/app/` (name left to the story) with its routes file and `guide` file
**When** the screen is built
**Then** guide step 5 reads "Supplier performance KPI", its "Next" line is "Check task 1: supplier performance KPI.", its "Open it" opens task check 1, and it is done when task check 1 is open and has loaded
**And** the `task-way` "Supplier performance KPI" appears under "The four tasks"

**Given** task check 1 opens
**When** it loads
**Then** its title is "Task 1: Supplier performance KPI" and its line is "The contest asks for each supplier's on-time share, as a KPI over a cube that brings in purchase orders and supplier shipments."
**And** it has one row for each of the six suppliers, comparing the delivered count, the on-time count and the on-time share with the README's answer from `expected/`, each with its mark from the `Kpi` area's task check call
**And** the on-time KPI's definition shows open under the rows, without a tap

**Given** a fresh install, and the same install just after a reset
**When** the browser test (Chromium) and a tier 2 API test read task check 1
**Then** every row reads "Matches the README"
**And** an install on other data shows the figures and the one other-data line, and no mark

**Given** the guide hidden
**When** the home view shows
**Then** task check 1, its way in and its step are gone, and the on-time tile stays

**Given** this task's README file under `docs/readme/`
**When** the release assembles the README and the README check runs
**Then** the file gives one step and the expected answer for task 1 (the six suppliers' counts and shares) and the KPI's definition in the catalog's words
**And** the README check finds its figures equal to `expected/` and its definition equal to the catalog

### Story 5.3: Show the on-time figures on a fresh install, rebuilt by every recompute

Split from Story 5.1 (orchestrator ruling, decide, 2026-12-04): the criteria that need a production cube build. No production command builds a cube until Epic 3's recompute (Story 3.1, `OcuDocket.Flow.Recompute`) merges, so this story waits on Epic 3 and runs after Epic 5 integrates it forward. Story 5.2 runs after this story.

As Sam,
I want the on-time tile's figures there on a fresh install and after every recompute, for the install's own as-of date,
So that the tile shows what the definition counts without any step of mine.

**Requirements:** FR-24, FR-27 (on-time tile), FR-28, AD-4, AD-5, AD-21; consumes Story 5.1 (the cube, its cube and KPI declarations) and Epic 3's Story 3.1 (the recompute's cube build)

**Acceptance Criteria:**

**Given** Story 5.1's cube declaration
**When** the change item recomputes
**Then** its cube build rebuilds the on-time cube in every recompute, with no build call of this story's own

**Given** a fresh install of the supplied dataset
**When** `GET /ocudocket/api/v1/kpis` is called
**Then** the on-time tile's six rows equal `expected/` for this task (PRD addendum §1.2), each share worked by OcuDocket from the two counts to one decimal, with no test building the cube itself

**Given** an install set to the Monday date
**When** the tile shows
**Then** its figures are worked for that date by the same cube and KPI, and an `expected/` file for the Monday date holds them

## Epic 6: Task 2, the next-expiring-lot API

A caller asks OcuDocket's REST API for the lot of a part that expires next, skipping expired stock and lots too soon to ship, and gets the lot or a reason. Task check 2 makes the real call and shows the copyable command.

### Story 6.1: Answer the next-expiring-lot call with the lot or the reason none qualifies

As a developer calling OcuDocket's REST API,
I want to ask for the next lot of a part to expire that can still ship, and get its quantity, expiry date and inventory-row identifier, or the reason no lot qualifies,
So that I can act on that lot from my own client with one signed-in call.

**Requirements:** FR-25, FR-41, NFR-1, NFR-12, NFR-16, AR-66, AD-4, AD-5, AD-14, AD-16

**Acceptance Criteria:**

**Given** a fresh install of the supplied dataset and a signed-in caller
**When** the caller asks `GET /ocudocket/api/v1/lots/next-expiring` for Candy Canes with no as-of date and no minimum days
**Then** the `Lots` area answers, through the engine's next-expiring-lot function (Story 2.1), with the lot in `expected/`: 10 units, expiring in 2028, the product's `uid` of its inventory row, the as-of date used (2026-12-11) and the minimum days used (21)
**And** the answer validates against the `lots/next-expiring` contract file, and its sentence comes from this area's catalog class

**Given** no minimum days in the request and a current minimum days setting other than 21
**When** the call is answered
**Then** it still uses 21 and also states the current setting
**And** this is tested with a context whose minimum days is 14, without changing the instance

**Given** an as-of date and a minimum days in the request
**When** the call is answered
**Then** it uses both, for any as-of date, and states them in the answer

**Given** any request, whether a lot qualifies or not [AMENDED 2026-12-03, Story 6.1, owner instruction U-41]
**When** the call is answered
**Then** the answer states the cutoff date (the as-of date plus the minimum days) and lists each lot of that part it skipped, with its expiry date, quantity and reason (expired, too soon to ship, or empty), not only the counts
**And** the list validates against the `lots/next-expiring` contract file and equals the engine function's answer and `expected/` (Story 2.1)

**Given** a request for which no lot qualifies (the case recorded in `expected/` by Story 2.1)
**When** the call is answered
**Then** it returns no lot and the API's own sentence with the counts of lots skipped as expired, as too soon to ship and as empty
**And** a lot of quantity 0 is never returned

**Given** an unknown part, or an invalid date
**When** the call is made
**Then** it answers with the one error shape, a stable code from the list of codes and a plain message, never an empty answer

**Given** the call's address opened in a browser with no sign-in
**When** the request arrives
**Then** the platform answers with a bare 401
**And** the same call with HTTP Basic and the install's account runs as one command and returns the `expected/` answer (tier 2)

**Given** this task's README file under `docs/readme/`
**When** the README check runs
**Then** it gives the call as one command with the account the install creates, its expected answer from `expected/`, that 21 is used when no minimum days is given and the current setting is stated when it differs, and that the address alone is refused with 401
**And** CI runs that command against a fresh stack and compares the answer with `expected/`
**And** the README names a worked boundary example from the supplied data, by product name: with as-of date 2026-12-11 and minimum days 21 the cutoff is January 1, 2027, so a lot expiring that day is too soon to ship; three lots do (the lots of PART004 with 70 units, PART007 with 2,900 and PART011 with 410), and the README check compares the products, quantities and reasons with `expected/` [AMENDED 2026-12-03, Story 6.1, owner instruction U-41]

### Story 6.2: Run the example call from task check 2 at guide step 6

As a juror,
I want task check 2 to make the real next-expiring-lot call with the README's example, show the answer in words and give me the address to copy,
So that I can see task 2 work on the screen and run the same call myself.

**Requirements:** FR-25, FR-47 (step 6), FR-48 (task check 2), FR-3 (the one identifier exception), UX-DR56, UX-DR93, UX-DR94, UX-DR97, UX-DR98

**Acceptance Criteria:**

**Given** this task's area folder under `web/src/app/` with its routes file and `guide` file
**When** the screen is built
**Then** guide step 6 reads "Next-expiring lot API", its "Next" line is "Check task 2: next-expiring lot API." and, once the check is open, "Run the example." with no button
**And** its "Open it" opens task check 2, and the step is done when the example call has returned and its answer is showing

**Given** task check 2 opens on a local install
**When** it loads
**Then** under the title "Task 2: Next-expiring lot API" and the contest line it shows, in order: "The example asks for the next-expiring lot of Candy Canes (12 ct). It gives no minimum days, so the call uses 21, as the contest states the rule."; the call's address as code text in a sunken box, never a link, with "Copy the address", which reads "Copied" after copying; "Opened by itself in a browser, this address is refused with status 401, because the call needs the account. The README has the full command."; and "Run the example" [AMENDED 2026-12-13, Story 33.5, DW-670, U-223: the dataset's part name]

**Given** the reader presses "Run the example"
**When** the call runs
**Then** the progress line "Calling the next-expiring-lot API…" shows within 1 second, the button stays after the run, and the answer shows in the API's words ("Lot of 10 units, expires {date}. As-of date used: Friday, December 11, 2026. Minimum days used: 21." or the no-lot sentence)
**And** the one row shows with its mark from the `Lots` area through the task-check mark class, reading "Matches the README" on a fresh install and after a reset
**And** "Show the full response" opens the raw JSON in a code box in place, with the inventory-row `uid` (the one identifier exception of FR-3), and then reads "Hide the full response"
**And** a failed call shows the failure notice, and "Run the example" stays

**Given** the online demo
**When** task check 2 loads
**Then** if the skeleton's recorded test found that an HTTP Basic call holds a license unit for no more than a moment, the box shows the full command with the shared account from `sign-in.json` on three lines (112 px high), with "Copy the command" and "This is the full command, with the demo's shared account. Opened by itself in a browser, the address is refused with status 401, because the call needs the account."
**And** otherwise the demo shows the local variant

**Given** the guide hidden
**When** the home view shows
**Then** task check 2, its way in and its step are gone, and no screen shows an internal identifier

**Given** the skeleton's recorded test found that a call carrying a name and password holds a license unit for more than a moment
**When** this story writes its README file under `docs/readme/`
**Then** the README's step for task 2 gives no command with the demo's shared account, and points to that account in another way: it says the demo's sign-in shows the shared account and that a local install uses the account the install prints (FR-48)
**And** when the test found the opposite, the README's step gives the full command for a local install with the README's account, as Story 6.1 states

## Epic 7: Task 3, humidity alerts and the storm warning

OcuDocket takes in the weather forecast through the product's production, in Embedded Python, and the product raises one issue for each humid period, shown as the storm warning with its source and time. The recorded sample makes task 3 work with no network, and a failed weather source never breaks the screen.

### Story 7.0: Epic 3 Deferred Cleanup

Epic 7's start-of-epic triage (retrospective `epic-3-retro-2026-12-05.md` action items A-2, A-3 and A-5, findings R-1 to R-6, R-8, R-12, R-15, R-17 and F-3): the reconcile's edge paths fixed, each with a red-first test, before Story 7.2 raises the storm warning through it.

As a developer building OcuDocket,
I want the reconcile and its 5-second timer to handle a product 404, a spent issue, a missing or vanished issue and a refused close without stalling or looping,
So that the storm warning Story 7.2 raises is listed, failed or closed on the rules AD-7 and AD-27 state, and never leaves the timer queuing work every 5 seconds forever.

**Requirements:** FR-26, NFR-8, AD-7, AD-14, AD-19, AD-27; retrospective action items Epic 3 A-2 (R-1, R-3, R-4, R-5, R-6), A-3 (R-2) and A-5 (R-17), findings F-3, R-8, R-12 and R-15; consumes Stories 3.2, 3.3, 3.6 and 3.7

**Acceptance Criteria:**

**Given** a command that keeps its writes (a recompute or a reconcile that wrote a `listedAt`, failed a record or wrote a candidate)
**When** a product call then answers 404
**Then** the state version still moves, and the command's outcome names the 404 without reading as a plain refusal that stops an install (R-1)

**Given** an open, listed warning record whose product issue the product has closed or failed
**When** the 5-second timer next runs
**Then** it queues a reconcile and the record is failed, with no unrelated command needed (R-3)

**Given** an open record that never gets an `issueUid`, or whose `issueUid` names an issue the product no longer holds
**When** `ReadyWithin` has passed
**Then** the record is failed, the timer stops queuing reconciles for it, and an install's listed wait does not run to its limit on it (R-4)

**Given** a close that the product keeps refusing
**When** the timer runs
**Then** the refused close backs off instead of queuing a reconcile every 5 seconds (R-5), and step 7 of the reconcile treats a refused close as step 1 does, so it never fails the whole reconcile (R-6)

**Given** recording an `issueUid`
**When** the reconcile writes it
**Then** the state version moves, so a reader that caches by version (AD-14) sees the `issueUid` the shape serves (R-2; decided at triage: the version moves, `issueUid` stays in the served head)

**Given** the four code paths that ask whether a record is waiting to be listed (the timer, the reconcile's listing and failing steps, and the install's listed wait)
**When** this story ends
**Then** they call one predicate in `Flow`, with tests on its edges (F-3), and the timer's idle query no longer re-reads records whose issue is already closed (R-12)

**Given** a product read in `Product/Issues.cls` that meets an SQL error
**When** `Latest` or `StatusOf` runs
**Then** the error is reported, never read as "none", so `Settled` does not answer 1 on an unreadable table (R-15)

**Given** a record failed by the 120-second rule whose analysis never ends
**When** the story measures it on a throwaway stack
**Then** the measured behavior is pinned with a test, or the residual is filed in the ledger with the measurement (R-8)

**Given** `InstallerTest.TestAfterInstallRunsItsPartsInOrder`
**When** it runs
**Then** it also pins `UpdateProduction`, `StartAnalysis` and `StartReconciler` in their order in `AfterInstall.Run` (R-17)
- DW-204 to DW-214: the items above, one ledger entry each: R-1 DW-204, R-2 DW-205, R-3 DW-206, R-4 DW-207, R-5 DW-208, R-6 DW-209, F-3 DW-210, R-12 DW-211, R-15 DW-212, R-8 DW-213, R-17 DW-214 (ledger; routed by x0 2026-12-05)

### Story 7.6: The storm warning module, and the rule for a humid period under way

[ADDED 2026-12-05, split from Story 7.1, unattended ruling (decide, product default 4): the module and the rule are built and tested on fixture readings while the recorded sample waits on the owner's answer U-82.]

As a juror,
I want a storm warning module that finds each humid period by a stated rule,
So that task 3's storm warning rests on one tested rule, whichever weather data feeds it.

**Requirements:** FR-22, FR-26, FR-30, NFR-1, AR-13, AR-33, AD-2, AD-3, AD-20, AD-27, PRD open question 13; Epic 2 retrospective action item A-5

**Acceptance Criteria:**

**Given** a humid period already under way at the forecast's time (PRD open question 13)
**When** the story fixes the rule (whether humid hours already past count toward the shortest humid period)
**Then** the rule is implemented once, in the storm warning module, with tier 1 tests on both sides of it
**And** the rule is written in the module's documentation and the architecture addendum, and sent to the Contest Planner for the PRD's record

**Given** the module `python/ocudocket/warnings/storm_warning.py`
**When** the plug-in scan loads it
**Then** it exposes `KIND = "storm-warning"`, `STEP = "1"` and `detect`, and no `plan`
**And** `detect` works the humid periods of each source from the stored readings through the engine's humid-period function (Story 2.2), with "now" as the newest stored forecast time of that source: the recorded time for the recorded sample
**And** each period's subject is its source and its start, so its `uid` is `storm-warning__<subject>`
**And** it fills the optional soft goods block only when the scan finds the soft goods engine function, so with step 1 there is no block
**And** it returns message keys and numbers only

**Given** the module `python/ocudocket/warnings/storm_warning.py`
**When** the plug-in scan loads it
**Then** it exposes `KIND = "storm-warning"`, `STEP = "1"` and `detect`, and no `plan`
**And** `detect` works the humid periods of each source from the stored readings through the engine's humid-period function (Story 2.2), with "now" as the newest stored forecast time of that source: the recorded time for the recorded sample
**And** each period's subject is its source and its start, so its `uid` is `storm-warning__<subject>`
**And** it fills the optional soft goods block only when the scan finds the soft goods engine function, so with step 1 there is no block
**And** it returns message keys and numbers only

**Given** the stored settings and `OcuHumidityReading` records
**When** `detect` reads them
**Then** they are converted to the inputs the engine's humid-period function takes in one place, with a tier 2 test over stored records (Epic 2 retro A-5)

**Given** live-shaped fixture series (no recorded sample, no network)
**When** tier 1 tests run `detect`
**Then** one humid period gives one warning with its start, length and highest humidity, a second humid period with another start gives its own warning, and a run shorter than the shortest humid period gives none
**And** with no stored readings at all, `detect` gives no warning, so an install with step 1 on raises nothing before Story 7.1 seeds the sample
- DW-215: A plug-in id of 33 to 47 characters passes the name rule, but the product refuses the head record (kind maxLength 32) (ledger; routed by x0 2026-12-05)

### Story 7.7: Epic 7 gap-fill: install-tier lanes, a second-attempt install, and the tier 3 cap

[ADDED 2026-12-05, gap-fill, unattended ruling (decide; doctrine U10, gates.gap_fill: burndown): chartered from closable ledger entries owned by this epic while Story 7.1 waits for a weather service forecast that holds one humid period (U-85). DW-165, DW-192 and DW-193 were routed to Story 7.2; they touch only CI tooling.]

As a developer building OcuDocket,
I want two lanes' install-tier runs not to tear each other down, a stack whose install needed a second attempt to say so, and the tier 3 job's time limit set from the hosted run's own minutes,
So that a local or CI check that passes means what it says.

**Requirements:** NFR-1, AD-22, AD-23; ledger DW-165, DW-192, DW-193

**Acceptance Criteria:**

**Given** two worktrees running the README-install cases of `ci/install-tier` at the same time
**When** both build their trees in folders of the same name
**Then** neither run's containers are torn down by the other: the compose project and the host port no longer depend only on the tree folder's name and a pinned port (DW-165)

**Given** `ci/stack.sh up`
**When** an install fails on its first attempt and passes on its second
**Then** the command says so in its output, and a check that installs through it (`ci/tier3/listed-install.test.sh`, the tier stacks) can see and fail on a first-attempt failure (DW-192)

**Given** the tier 3 job's time limit in `.github/workflows/ci.yml`
**When** this story sets it
**Then** it rests on the hosted job's measured minutes (the last hosted run: tier 3 took 12.6 of its 29 minutes), by the rule Story 3.5 uses, and the check that compares the two passes (DW-193)
- DW-165: Two lanes running the README-install cases of ci/install-tier at once tear down each other's container (ledger; routed by gap-fill 2026-12-05)
- DW-192: ci/stack.sh up prints nothing when an install passes on its second attempt (ledger; routed by gap-fill 2026-12-05)
- DW-193: The tier3 job cap rests on the Mac's time, not on the hosted job's minutes (ledger; routed by gap-fill 2026-12-05)

### Story 7.8: The weather service reader, the recording tool and the sample's seed declaration

[ADDED 2026-12-05, split from Story 7.1, unattended ruling (decide, product default 4; U-85): no National Weather Service forecast read on 2026-12-05 holds a 12-hour humid period, so the recording waits (deadline 2026-12-09T12:00Z) while the code that reads the service, records the sample and seeds it is built and tested on fixture answers. Story 7.1 keeps the recording itself and everything that needs the committed files; Story 7.3 reuses this reader for the live feed.]

As a developer building OcuDocket,
I want one reader of the National Weather Service answers, a recording tool that writes the sample only when the forecast holds exactly one humid period, and the sample's seed declaration,
So that the sample can be recorded the moment the weather allows, and the live feed reads the service the same way.

**Requirements:** FR-22, FR-26, FR-30, NFR-3, AR-13, AD-2, AD-3, AD-17, AD-20, AD-21; owner answer U-82 (B)

**Acceptance Criteria:**

**Given** fixture answers shaped like the National Weather Service API's gridpoint forecast (`relativeHumidity.values`, ISO 8601 `validTime/duration` intervals, hours before the fetch included) and a station's latest observation
**When** `python/ocudocket_io/weather.py` reads them
**Then** it gives the forecast's hourly humidity, the current reading and the stored reading rows (source, hour, humidity, type, data time), in one place Story 7.3 reuses for the live feed, with tier 1 tests on every interval and gap rule
**And** the User-Agent it names is generic (`OcuDocket (weather sample)`), never a person's name or contact detail, and a tier 1 test fails otherwise

**Given** `ci/weather.py` (a host tool, not in the package, never run on the demo host)
**When** it runs `probe` or `record` against fixture answers in its tests (no automated test calls the real service)
**Then** `probe` prints each humid period the default settings find and writes nothing, and `record` writes the sample files only when there is exactly one humid period, and writes nothing otherwise

**Given** the seed-record declaration `OcuDocket.Ops.WeatherSampleSeed` for `OcuHumidityReading`
**When** the installer runs its declarations with step 1 on
**Then** the declaration does not run yet (abstract, no step), so an install with step 1 on raises no storm warning before Story 7.2 adds its issue KPI, and its row count counts only `recorded-sample` rows, so live readings never stop a repeat install
- DW-249: StormWarningTest copies LotsTest.LoadedContext and ContextWith and RecomputeTest.MakeReading and DeleteWhere, as the spec directed (ledger; routed by cr 2026-12-05)

### Story 7.1: Record the weather sample, and fix its values and the rule for a humid period under way

[AMENDED 2026-12-05, Story 7.1, unattended ruling: split; the module and the rule moved to Story 7.6 while U-82 waits] This story records the sample, fixes its values in `expected/` and seeds it; it consumes Story 7.6's storm warning module and rule. [AMENDED 2026-12-05, unattended ruling: split again (U-85); the reader, the recording tool and the seed declaration moved to Story 7.8, built before the recording.]

As a juror,
I want a recorded weather sample with one humid period in it, and a storm warning module that finds that period by a stated rule,
So that task 3 shows its storm warning on any day, with no network and with known values.

**Requirements:** FR-22, FR-26, FR-30, NFR-1, NFR-3, AR-13, AR-33, AR-37, AR-87, AD-2, AD-3, AD-20, AD-21, AD-27, PRD open questions 13 and 16, spine "Deferred"

**Acceptance Criteria:**

**Given** the US National Weather Service API (api.weather.gov, public domain) [AMENDED 2026-12-05, owner answer U-82 (B)], asked for the warehouse coordinates 40.264070, -76.795410
**When** the sample is recorded
**Then** `data/` holds the source's answer as it came (the current reading and the hourly forecast), with the time it was recorded, and nothing edits its values by hand
**And** under the default settings it holds exactly one humid period of at least 12 hours at 90% relative humidity or more (FR-30)
**And** if no forecast while the story runs holds such a period, the story puts the choice of source data to the owner as one decision with options and a recommendation, and records the choice
**And** [AMENDED 2026-12-05, owner answer U-82 (B)] the committed sample carries a source line (National Weather Service, public domain, the gridpoint, the fetch time in UTC), `THIRD-PARTY-NOTICES.md` names it, the request's User-Agent names the application generically (for example `OcuDocket (weather sample)`) and never carries a person's name or contact detail, the recording window is picked from the NWS hourly relative-humidity forecast so the sample holds exactly one humid period, the spec records which forecast was used, and the recording fetch runs from this machine or CI, never from the demo host

**Given** the recorded sample
**When** the story fixes its values (PRD open question 16)
**Then** the humid period's start (a real date and time), its length in hours, its highest humidity and the time the sample was recorded are worked by the rules core from the sample and written to this task's `expected/` file, the one place that states them (AD-21)
**And** the story reports the values to the Contest Planner for the PRD's record

**Given** the recorded sample
**When** tier 1 tests run `detect` (Story 7.6's module) over it
**Then** the sample gives exactly one humid period with the values in `expected/`

**Given** this story's seed-record declaration (the skeleton's type, Story 1.11), naming the sample's file under `data/` and `OcuHumidityReading`
**When** the installer runs it on a clean install
**Then** the sample's readings are stored as `OcuHumidityReading` records with the source "recorded sample" and the recorded time, their row count is checked, and they are loaded only when missing
**And** they are part of the saved copy, so they are back after a reset
**And** this story edits no installer file
- DW-248: The Story 7.1 draft spec still lists Story 7.6 work as new: storm_warning.py, KIND_LENGTH, the DW-215 rows and the two renamed no-plug-in tests (ledger; routed by cr 2026-12-05)
- DW-256: The seed-off order test and the seed-class name pin are weak until the real sample file exists (ledger; routed by harvest 2026-12-05)

### Story 7.2: Raise the recorded storm warning as the product's issue

As a juror,
I want the humid period in the recorded sample raised as one product issue by the product's KPI, and served as the storm warning,
So that task 3's issue exists from the end of the install, with no network call.

**Requirements:** FR-22, FR-26, FR-30, NFR-3, NFR-8, NFR-11, NFR-12, AR-47, AR-54, AR-85, AD-6, AD-7, AD-19, AD-28, S-2

**Acceptance Criteria:**

**Given** the storm warning's declaration class, which reuses the issue-raising KPI pattern of Story 3.2 for the kind `storm-warning` over `OcuHumidPeriod`, and its catalog class
**When** the installer runs
**Then** one issue-raising KPI exists for the storm warning over a cube of its records, built only by the reconciler
**And** the product issue's title contains the word "humidity", and the screen line reads "Storm warning: high humidity for {n} hours, up to {value}%."

**Given** a clean install with the recorded sample and the network disconnected
**When** the installer sends its first recompute and reconcile
**Then** one `OcuHumidPeriod` record for the recorded period is open, the product has raised one issue for it through the KPI, its analysis ended with no options and no workflow task, and `listedAt` is set
**And** the install reports ready only after that, and the issue was listed within 2 minutes of the sample's load, as the install log shows (install tier)
**And** no network call was made

**Given** the `Humidity` area
**When** its warning call is read
**Then** it serves the storm warning through the shape class of Story 3.7 [AMENDED 2026-12-05, Story 7.x, orchestrator: the shape class moved from Story 3.3 to 3.7 in Epic 3's split], as the `humidity` contract's warning part: start as a clock-time field, length, highest humidity, the source "Recorded sample" with its recorded time, and the assumption note "The forecast is for outdoor air. The data has no reading from inside the warehouse."
**And** it carries no soft goods block, and no text calls recorded data today, tomorrow or now

**Given** the recorded storm warning
**When** later recomputes run, and when a reset restores the saved copy
**Then** it is never withdrawn, because its "now" is its recorded time
**And** after a reset it is there and listed at once (tier 3)

**Given** the product does not make the warning's issue ready
**When** the reconciler marks it failed
**Then** the `Humidity` area serves it marked failed with the sentence "This warning could not be made ready.", until a reset
- [AMENDED 2026-12-05, Story 7.1 plan, unattended ruling] Story 7.1 ships `OcuDocket.Ops.WeatherSampleSeed` abstract with no step, so an install with step 1 on does not seed the sample before the storm warning has its issue KPI; this story removes `Abstract` and sets `Step = "1"` on it together with the KPI declaration, so the recorded sample is seeded and listed in one install. It also reverses Story 7.8's `WeatherSampleSeedTest` test that the installer never runs the seed.
- DW-257: A partly written recorded-sample seed plus a live reading may make SeedDeclaration.Inspect (unfiltered by source) stop a repeat install (ledger; routed by harvest 2026-12-05)
- DW-260: routed from Story 7.3 review (storm-warning test fixture would delete the product storm KPI and records once 7.2 loads its declaration) (ledger; routed by cr 2026-12-05)
- DW-261: routed from Story 7.3 review (WeatherTest would leave product issues behind once 7.2 loads the storm KPI) (ledger; routed by cr 2026-12-05)
- DW-265: StormWarningTest.Candidates keeps its own copy of the bridge call ReadingsFixture.Candidates holds (ledger; routed 2026-12-05)
- DW-266: The expected-file owner name humidity is pinned only by FigureGateTest's file-list assertion until the storm warning is a listed plug-in (ledger; routed 2026-12-05)
- DW-268: Once this story seeds the sample at install, both WeatherSampleTest tests fail their guard; turn the class around (ledger; routed 2026-12-05)
- DW-243: Two lock-retry loops build a cube: Flow.Recompute.BuildCubes and BI.BuildCubes.Build; Recompute's per-cube build should call BI.BuildCubes.Build (ledger; routed by merge_gate 2026-12-05)
- DW-287: A failed cube build stops warning candidates in Recompute.Apply (Epic 8 retro, first item; owner condition U-92, priority before Epic 18's demo work) (ledger; routed by merge_gate 2026-12-06)

### Story 7.3: Take in live humidity through the weather service, without ever breaking the screen

As Sam,
I want the weather forecast for the warehouse fetched on a schedule, retried when the source fails, and turned into its own storm warnings,
So that I hear about a humid period before it starts, and a failing source never breaks the screen.

**Requirements:** FR-22 (live warnings), FR-26, FR-30, NFR-2, NFR-3, AR-5, AR-29, AR-86, AD-1, AD-3, AD-10, AD-20, AD-27, spine "Confirm" (the forecast call)

**Acceptance Criteria:**

**Given** the production item `OcuDocket Weather`, added through the production's configuration by a declaration
**When** the instance is ready
**Then** it makes no fetch before the ready check in `OcuDocket.Core` says ready, one fetch at once when it does, then one every 10 minutes
**And** the fetch interval and the weather source's address are the `OCUDOCKET_` values the skeleton's configuration class reads (Story 1.12); this story adds no configuration value
**And** the request and the parsing of the answer run in Embedded Python in `ocudocket_io` with the `requests` the image ships, with no key and no pip install
**And** [AMENDED 2026-12-05, owner answer U-82 (B)] the weather source is the US National Weather Service API (api.weather.gov), with a User-Agent that names the application generically and never a person's name or contact detail
**And** the saved copy therefore holds no live reading and no feed event

**Given** a fetch attempt, good or failed
**When** it ends
**Then** it is one feed command to `OcuDocket Changes`: it stores the readings as `OcuHumidityReading` records with the source "weather source" and the fetch time, stores one `OcuFeedEvent` with the time and the outcome (good, no answer, refused connection, or an answer that could not be read), recomputes, builds OcuDocket's cubes and moves the state version
**And** it has no press record and no log entry
**And** the fetch time is read through the one clock method in `OcuDocket.Core`, and the clock-read check passes

**Given** the source fails
**When** the service handles the failure
**Then** it retries, the failure never raises past the service, and the last good readings stay with their time
**And** [AMENDED 2026-12-05, owner answer U-82 (B)] a 403, 429 or 5xx answer is retried once; then the screen falls back to the recorded sample, and the tile says which it shows (live or recorded) and its time
**And** live readings never remove or replace the recorded sample

**Given** a live forecast that holds a humid period starting within 48 hours
**When** the feed command recomputes
**Then** the period gets its own storm warning and its own issue, with the source "Weather source" and the fetch time
**And** when the period has passed or a later forecast drops it, the warning is withdrawn and its issue closed
**And** if a later forecast brings back a period with the same start, no warning returns before a reset; a period with another start is a new warning (tier 3)

**Given** the tests
**When** they run the service
**Then** a stand-in source in the test stack, reached by pointing the weather source's address at it, answers good, no answer, refused and unreadable in turn, and no automated test calls the real source (tier 2)

**Given** the real weather source
**When** the story runs the forecast call over a working session
**Then** the story records the call, its failure rate and whether its terms allow a fetch every 10 minutes in the architecture addendum, and tells the Contest Planner if they do not
- DW-247: A live humid period under way is seen from each fetch first hour, so its start and uid move at each later fetch and it drops before it has passed (ledger; routed by cr 2026-12-05)

### Story 7.4: Show humidity on its tile with its source and time, live, stale or recorded

As Sam,
I want the humidity tile to show the latest reading and the forecast peak with their source and time, marked stale when old, and the recorded sample's figure when no live reading has come,
So that I always know how current the humidity figure is and never mistake recorded data for today's weather.

**Requirements:** FR-27 (humidity KPI), FR-28, FR-30, NFR-3, NFR-6, AR-29, AD-3, AD-4, AD-5, AD-15, AD-20, UX-DR40, UX-DR80, UX-DR151

**Acceptance Criteria:**

**Given** this story's cube `OcuDocket<Subject>` over `OcuHumidityReading` and its KPI declaration `Ocu<Name>` (humidity now with the forecast peak)
**When** a feed command or any recompute runs
**Then** the change item's cube build rebuilds the cube, no shipped cube is used, and the tile's figure is the KPI's value read by the one reader of Story 4.1
**And** this KPI and its cube are this epic's, not Epic 8's, so the grid of seven step 1 KPIs is complete when Epics 5, 7 and 8 have merged

**Given** the `Humidity` area
**When** the humidity figures are read
**Then** each figure carries its source and the time of its data as a clock-time field, never an age
**And** the live figures are marked stale when the newest live reading is 3 hours old or more, worked with the one clock method as AD-3 allows the feeds
**And** with no live reading, the area says so and serves the recorded sample's figure with its recorded time

**Given** the humidity tile, last in the grid and taking the whole of its row
**When** the newest live reading is under 3 hours old
**Then** it shows "{value}%" with "now", "Forecast peak: {value}%", the "Peak" field over its date and time, and the "Weather source" field over the reading's date and time
[AMENDED 2026-12-06, owner answer U-93, Story 7.11: the "Weather source" field in this and the stale criterion below, and the "Recorded" field, now read "Weather data from".]

**Given** the newest live reading is 3 hours old or more
**When** the tile shows
**Then** it shows "Last reading: {value}%", the "Weather source" field and a warning "stale" pill after the value, and no "now"

**Given** no live reading yet
**When** the tile shows
**Then** it shows "The weather source has not answered yet.", then "Recorded sample: {value}%" with a "recorded" pill and the "Recorded" field over the recorded date and time
**And** "now" never appears for a recorded figure

**Given** the tile's "Definition"
**When** the reader opens it
**Then** the three terms of this KPI's definition show, from this story's catalog class

**Given** a stack with its outbound network cut
**When** the browser test (Chromium) opens the screen
**Then** every part of the screen loads with no error, and the tile shows the no-live-reading state
**And** component tests cover the three states in both color modes

**Given** this epic's README file under `docs/readme/`
**When** this story ends
**Then** it states the humidity KPI's definition (what is counted, against which time, what is left out) in the catalog's words, and the README check (Story 1.14) compares the two (FR-28)
- DW-291: The humidity tile always says in words which reading it shows (live, live but stale, or recorded) with its time, and a test covers each of the three; the weather install stop message follows the public-text rules (owner condition U-87; ledger; routed by merge_gate 2026-12-06)

### Story 7.5: Check task 3 from guide step 7, and describe it in the README

As a juror,
I want guide step 7 to open task check 3, which shows the storm warning raised from the recorded sample beside the README's answer,
So that I can confirm task 3 in one step and see live data arriving too.

**Requirements:** FR-22, FR-26, FR-47 (step 7), FR-48 (task check 3), NFR-16, UX-DR56, UX-DR93, UX-DR94, UX-DR99

**Acceptance Criteria:**

**Given** this task's area folder under `web/src/app/` with its routes file and `guide` file
**When** the screen is built
**Then** guide step 7 reads "Humidity alerts", its "Next" line is "Check task 3: humidity alerts.", its "Open it" opens task check 3, and it is done when task check 3 is open and the storm warning raised from the recorded sample has loaded

**Given** task check 3 opens
**When** it loads
**Then** its title is "Task 3, humidity alerts: the storm warning" and its line is "The contest asks for humidity data taken in from a weather source, and an issue raised when humidity is high."
**And** above the rows stand the "recorded" pill and the sample's source line
**And** the rows "Humid period starts", "Humid period lasts" and "Highest forecast humidity" compare the warning's figures with the README's answers from `expected/`, each with its mark from the `Humidity` area through the task-check mark class
**And** under them stand "Raised by the rule: {value}% or more for {n} hours in a row." with the settings' values, and the field "Raised" over its date and time
**And** when the warning carries the soft goods block, a fourth row "Cookies and Candy exposed" shows, so step `soft-goods` edits no step 1 file
**And** when the strip's feature is present, the link "See it in To do and watch" shows; with step 1 alone it is absent

**Given** the live weather
**When** task check 3 shows its last part
**Then** it shows the latest live reading with its time, or "The weather source has not answered yet. The check above does not need it.", or "The live forecast has no humid period in the next 48 hours: no 12 hours in a row at 90% or more." [AMENDED 2026-12-16, Story 30.18, newcomer finding A1]

**Given** a fresh install, and the same install just after a reset
**When** the browser test (Chromium) and a tier 2 API test read task check 3
**Then** every row reads "Matches the README"

**Given** the guide hidden
**When** the home view shows
**Then** task check 3, its way in and its step are gone, and "Humidity alerts" shows nowhere

**Given** this task's README file under `docs/readme/`
**When** the README check runs
**Then** the file names the task "Task 3, humidity alerts: the storm warning", gives one step and the expected answer from `expected/`, says the check runs on the recorded sample, which is labeled as recorded, and says the check also shows the latest live reading
**And** the README check finds its figures equal to `expected/`
- DW-224: No tier-1 assertion that the product name and minimum days in lots.task.request and lots.task.checked equal the found case in expected/ (ledger; routed by x0 2026-12-05)
- DW-225: The tier-1 task 2 README check does not cover the command path, port and -u, and docs/ is not in ci/instance-changed.sh paths (ledger; routed by x0 2026-12-05)
- [AMENDED 2026-12-05, Story 7.1 plan, unattended ruling] `ci/readme.py` refuses the expected-file owner `humidity` today; this story widens that rule for task 3's README markers.
- DW-267: ci/readme.py rejects a README marker whose owner is humidity (ledger; routed 2026-12-05)

### Story 7.9: Epic 7 burn-down

[ADDED 2026-12-06, burn-down gate, unattended ruling (decide): chartered from the six story-closable ledger entries left after Epic 7's stories; two of them are visible on the demo's screen or in the product's analysis text, and two are unverified defects best measured where the code was built.]

As a developer building OcuDocket,
I want the storm warning's texts and task check 3's column to read right, and the unverified edge cases of the warning pipeline measured and either pinned or closed,
So that Epic 7 closes with nothing on its screens that contradicts its own rules and no open question about its installs.

**Requirements:** FR-26, FR-30, NFR-3, AD-7, AD-15, AD-17, AD-20, AD-27; ledger DW-218, DW-219, DW-277, DW-315, DW-316, DW-327

**Acceptance Criteria:**

**Given** the storm warning's issue text in the product's analysis
**When** it renders its source and data time
**Then** it shows the source's display name ("Recorded sample" or "Weather source") and a formatted date and time, never the raw id or an ISO instant (DW-316)

**Given** task check 3's rows of the recorded warning
**When** the table heads its compared column
**Then** the column never reads "Now" over recorded data (AD-20; Story 7.4's rule that "now" never appears for a recorded figure), and the other task checks keep their heading (DW-327)

**Given** the three unverified or plausible cases DW-315 (two product issues for the recorded warning on a restored stack), DW-277 (a humidity KPI read during a full cube build) and DW-218 / DW-219 (a repeat install stopped by an earlier-life warning; an IPM upgrade with changed Python files)
**When** the story measures each on a throwaway stack
**Then** each real one is fixed with a red-first test, and each that does not reproduce is closed in the ledger with the measurement and a reopen_if probe
- DW-218: A repeat install can be stopped by a warning from the instance's earlier life failed by the reconciler during the wait (ledger; routed by burndown 2026-12-06)
- DW-219: An IPM upgrade with changed Python files leaves the instance not ready (ledger; routed by burndown 2026-12-06)
- DW-277: A read of OcuHumidity while a recompute runs its full cube build may answer no value (ledger; routed by burndown 2026-12-06)
- DW-315: The recorded storm warning once held two open product issues on a restored stack (ledger; routed by burndown 2026-12-06)
- DW-316: storm-warning.issue.text renders the raw source id and an ISO instant (ledger; routed by burndown 2026-12-06)
- DW-327: Task check 3 heads the recorded warning's rows with the shared table's 'Now' column (ledger; routed by burndown 2026-12-06)

### Story 7.10: The live weather feed reads the National Weather Service on a default install

[ADDED 2026-12-06, fix-forward from Epic 7's retrospective (epic-7-retro-2026-12-06.md, HIGH finding, action items A-1 and A-2), unattended ruling (decide): Story 7.3's first acceptance criterion and AD-20 hold only when the weather source's address is set, and its default is empty, so a default install with step 1 on never takes in live humidity.]

As Sam,
I want a default install with step 1 on to read the National Weather Service forecast without any setting,
So that the live humidity, the live storm warnings and the tile's live state work as Story 7.3 and the README say.

**Requirements:** FR-22, FR-26, NFR-2, NFR-3, AD-3, AD-20; owner answer U-82 (B); retrospective action items Epic 7 A-1, A-2

**Acceptance Criteria:**

**Given** a default install (no `OCUDOCKET_WEATHER_SOURCE` set) with step 1 on
**When** the instance is ready
**Then** the weather item fetches the National Weather Service forecast for the warehouse (the default address is `https://api.weather.gov`, listed in `.env.example` with a one-line comment), and an empty address set on purpose still means no fetch
**And** every automated test, tier stack and CI stack points the address at the stand-in source or the `.invalid` address, and a check fails if any of them would reach the real service

**Given** a fetch whose first nearby station is refused, does not answer or answers something that cannot be read
**When** the feed reads the current reading
**Then** it moves on to the next station and keeps the good forecast, with a test for each failure (A-2)

### Story 7.11: The owner's conditions on Epic 7's weather text and checks

[ADDED 2026-12-06, owner answers U-93, U-96, U-97 and U-101 (delegated, relayed by the Contest Planner): each kept a ruling Epic 7 made, with conditions. The stories they target (7.4, 7.2, 7.5 and the integrate-forward) are committed and reviewed, so the conditions land here as acceptance criteria.]

As Sam,
I want the humidity tile, the warning texts, the README's task 3 part and the task check to say plainly what they show,
So that I can read the weather data's time and source without guessing, and nothing on screen is an unexplained blank.

**Requirements:** FR-22, FR-26, NFR-12; AD-20; owner answers U-93, U-96, U-97, U-101

**Acceptance Criteria:**

**Given** the humidity tile shows a reading (live, stale or recorded)
**When** Sam reads it
**Then** it states the data time in words, for example "Weather data from 3:00 pm", with a test for each state (U-93)
**And** the README's humidity terms follow the public-text rules (U-93)

**Given** the allow list of reads Epic 7 added under U-56
**When** the static checks run
**Then** the allow list stays exact, by file and by count, and a test fails if an allow-listed call takes anything but constant SQL text (U-96)

**Given** a storm warning whose write failed
**When** its sentence is shown
**Then** it may say what Sam can do next when there is a next step, and every catalog text follows the public-text rules (U-97)

**Given** the README's task 3 part
**When** a reader opens it
**Then** it says where the recorded weather sample came from (the National Weather Service forecast for the warehouse's gridpoint) and when it was recorded, and follows the public-text rules (U-101)

**Given** the task check for task 3 with no recorded warning listed
**When** Sam opens it
**Then** it says so in words rather than showing an empty table without explanation, with a test (U-101)

## Epic 8: Task 4, the warehouse KPIs and IRIS BI dashboards

Sam sees the warehouse KPIs beneath the decision list, each defined in the product's KPI framework over a cube, and opens IRIS BI dashboards whose figures agree with them. This epic owns five of the seven step 1 KPIs; the on-time share is Epic 5's and the humidity KPI Epic 7's (O-1, O-2).

### Story 8.1: Show expiring and expired stock as KPIs over OcuDocket's own inventory cube

As Sam,
I want the share of stock expiring within 3 weeks and the expired stock as KPI tiles,
So that I see at a glance how much stock is running out of time and how much has already expired.

**Requirements:** FR-1, FR-27, FR-28, NFR-1, AR-30, AR-31, AR-56, AR-57, AD-3, AD-4, AD-5, AD-21

**Acceptance Criteria:**

**Given** this story's cube `OcuDocket<Subject>` in `OcuDocket.BI` over the product's inventory
**When** the change item builds it
**Then** its as-of-dependent levels are worked at build time from the context through source expressions, never at query time and never from the wall clock
**And** a lot of quantity 0 is left out, and a lot expiring on the as-of date is not expired
**And** no shipped cube is used

**Given** the KPI declarations of this story
**When** `GET /ocudocket/api/v1/kpis` is called on a fresh install
**Then** "Stock expiring within 3 weeks" serves its two raw values and the share worked from them, equal to `expected/` (64,569 of 122,783 units, 52.6%), shown as "52.6%" with its unit words
**And** "Expired stock" equals `expected/` (8 lots, 5,091 units), shown as "8 lots · 5,091 units"
**And** check (b) asserts on a live instance that both equal the engine's stock functions (Story 2.1) (tier 2)
**And** the two tiles take the first two places of the grid

**Given** the "Stock expiring within 3 weeks" tile, its "Definition" and its README text [AMENDED 2026-12-03, Story 8.1, owner instruction U-41]
**When** a reader sees the share
**Then** each says that expired stock is not in this figure and is shown separately, and that counting both the share is 56.7% ((5,091 + 64,569) / 122,783), in words that follow the UX vocabulary rules
**And** the 56.7% and its two counts come from `expected/`, and the README check compares them

**Given** an install set to the Monday date
**When** the tiles show
**Then** their figures equal the Monday `expected/` file (10 lots, 7,691 units; 53.3%)
**And** the same install gives the same figures on two calendar days

**Given** each tile's "Definition"
**When** the reader opens it
**Then** its three terms come from this epic's catalog class, the one place the README check compares with

### Story 8.2: Show late sales orders, revenue by basket and overdue shipments as KPIs

As Sam,
I want late sales orders, revenue by basket and overdue shipments as KPI tiles with their definitions,
So that I see how the sales side and the deliveries stand, counted the way each definition says.

**Requirements:** FR-27, FR-28, NFR-1, AR-31, AR-32, AR-56, AR-57, AR-58, AD-4, AD-5, AD-21, UX-DR79

**Acceptance Criteria:**

**Given** this story's cubes in `OcuDocket.BI` over sales orders and lines and over supplier shipments, and its KPI declarations
**When** the change item builds them
**Then** the 380 sales shipment lines of quantity 0 are left out of every count, and a sales order line is unshipped when its order is open or part-shipped and it has no shipment line above 0
**And** rows never come from KPI listings

**Given** a fresh install
**When** `GET /ocudocket/api/v1/kpis` is called
**Then** "Late sales orders" (sales orders not fully shipped, with a requested ship date before the as-of date) equals `expected/` (94), with the muted line "Not fully shipped, with a requested ship date before the as-of date."
**And** "Revenue by basket" (the value of sales order lines ordered, by basket) shows its total equal to `expected/` ($361,968.39), and its definition lists each basket; the story works the per-basket figures, records them in `expected/`, and a test asserts they add up to the total
**And** "Overdue shipments" (on the way at least as long as the longest delivery on record) equals `expected/` (18)
**And** the overdue level is worked by the cube at build time from the context and the delivery record, without calling the rules core, and check (b) asserts it agrees with the engine's overdue rule (Story 2.2) (tier 2)

**Given** an install set to the Monday date
**When** the tiles show
**Then** late sales orders and overdue shipments equal the Monday `expected/` file (134; 41)

**Given** the grid
**When** these tiles show
**Then** late sales orders and overdue shipments follow expired stock in the grid's order (overdue shipments opening the second row, beside the on-time tile), and revenue by basket follows the on-time tile [AMENDED 2026-12-04, Story 8.2, runner Rule 5 wording amendment: grid places 3, 4, 6 by orchestrator ruling; the old clause cannot hold under Story 4.2's span rule]
**And** each "Definition" opens its three terms from this epic's catalog class

### Story 8.3: Open IRIS BI dashboards whose figures agree with the tiles

As Sam,
I want to open IRIS BI dashboards and pivots over the same cubes from my screen,
So that I can explore the figures as charts and see they agree with the tiles.

**Requirements:** FR-29, NFR-9, NFR-12, AR-76, AD-5, AD-16, UX-DR83, spine "Confirm" (a dashboard rendering in a browser)

**Acceptance Criteria:**

**Given** this story waits for Epic 5 to be merged, because the dashboard shows supplier figures
**When** this story's dashboards and pivots are added in `OcuDocket.BI` over OcuDocket's own cubes
**Then** the supplier figures come from Epic 5's on-time cube, which this epic reuses and does not redefine, and no second on-time cube or KPI exists

**Given** this story's dashboards and pivots
**When** a fresh install has ended
**Then** at least one dashboard, named by the step 1 contract's catalog entry, shows supplier, expiry and sales figures, and opens with no manual setup
**And** its figures for the as-of date equal the KPI figures on the screen, asserted by a tier 2 test that reads the dashboard's pivots
**And** nothing depends on the Workbench tool

**Given** a signed-in account holding `OcuDocket_User`
**When** it opens the dashboard under `/csp/sc` with IRIS BI turned on (the skeleton's setting)
**Then** the dashboard opens, and the Analyzer, the Architect, the production configuration and the system pages answer 403
**And** this epic edits no role and no web application

**Given** this epic's area folder under `web/src/app/`
**When** the home view loads, with the guide on or hidden
**Then** the "Dashboards" `view-entry` shows in Other views, opens the named dashboard in a new tab, carries the external-link icon and "Opens in a new tab."
**And** only if the skeleton's sign-in group test failed, the line "It may ask you to sign in. Use the account {name}." stands under it, and on the online demo "It may ask you to sign in. Use the account {name} with the password {password}." from `sign-in.json`

**Given** a dashboard named in a real browser (Playwright, Chromium)
**When** the story runs the check the spine assigns to task 4
**Then** the dashboard renders, the license units its session takes are recorded, and the result is added to the architecture addendum

**Given** a reset
**When** the screen is usable again
**Then** the dashboards open as on a fresh install

- DW-55: A page session's license unit is taken away by a token or Basic call for the same account from the same address; whether a dashboard's page session keeps working after that is untested (E-122) (ledger; routed by burndown 2026-12-02)

**Given** the read-only production item that reads KPI values (Story 4.1, ruling U-54) [AMENDED 2026-12-05, Story 8.3, owner condition U-54 under delegation]
**When** it receives any request other than the fixed KPI read
**Then** it refuses it, a test shows the refusal, and the real HTTP test as `sam` of `GET /v1/kpis` stays in the suite as a regression test

### Story 8.4: Check task 4 from guide step 8, and describe the KPIs in the README

As a juror,
I want guide step 8 to open task check 4, which sets the warehouse KPI figures beside the README's and links to the dashboard,
So that I can confirm task 4 in one step and open the dashboard from there.

**Requirements:** FR-27, FR-28, FR-29, FR-47 (step 8), FR-48 (task check 4), NFR-16, UX-DR56, UX-DR93, UX-DR94, UX-DR100

**Acceptance Criteria:**

**Given** this task's guide file in this epic's area folder
**When** the screen is built
**Then** guide step 8 reads "Warehouse dashboard", its "Next" line is "Check task 4: warehouse dashboard.", its "Open it" opens task check 4, and it is done when task check 4 is open and its figures have loaded

**Given** task check 4 opens
**When** it loads
**Then** its title is "Task 4: Warehouse dashboard" and its line is "The contest asks for the warehouse KPIs, each defined over a cube, and a dashboard over the same cubes."
**And** its rows compare the README's KPI figures from `expected/` (52.6%; 8 lots and 5,091 units; 94; 18; $361,968.39) with the figures now, each with its mark from the `Kpi` area's task check call and a "Definition" link under the mark
**And** the definition of late sales orders is open on arrival
**And** under the rows stands the 44 px link "Open the dashboard "{name}"", opening a new tab, with the muted sentence "The dashboard shows these figures as charts. This screen checks them against the README.", and the account line of Story 8.3 only when it applies; there is no pre-check of the dashboard [AMENDED 2026-12-16, Story 30.18, newcomer finding A2]

**Given** a fresh install, and the same install just after a reset
**When** the browser test (Chromium) and a tier 2 API test read task check 4
**Then** every row reads "Matches the README"

**Given** the guide hidden
**When** the home view shows
**Then** task check 4, its way in and its step are gone, and the tiles with their definitions and the "Dashboards" entry stay

**Given** this epic's README file under `docs/readme/`
**When** the README check runs
**Then** it gives one step and the expected answers for task 4, each KPI's definition in the catalog's words, that another reading of late sales orders gives 113, how the dashboards open (and, when a sign-in stands between, that it takes the same account), and it calls them "the KPIs of the contest's tasks", never "every KPI"
**And** the README check finds its figures equal to `expected/` and its definitions equal to the catalog
- DW-162: web/browser/next-expiring.spec.ts test 1 and its run test hold only while guide step 6 is the only task step; the merge that adds step 5 (Story 5.2) or step 8 (Story 8.4) turns them red (ledger; routed by merge_gate 2026-12-04)

**Given** the next-expiring-lot call's SQL (Story 6.1, ruling U-56) and task check 2's demo command (Story 6.2, ruling U-63) [AMENDED 2026-12-05, Story 8.4, owner conditions U-56, U-63 under delegation]
**When** the story's checks run
**Then** the SQL text is a constant with only the part id and dates bound, and a test sends a hostile part id (a quote, a semicolon, a percent sign) and gets the unknown-part 404 with no SQL error; any new `%ExecDirectNoPriv` read gets its own veto item (U-56)
**And** the demo command shows only the published low-privilege shared demo account the README lists, never the generated instance account, and a test checks the name shown (U-63)

- DW-162: In `web/browser/next-expiring.spec.ts`, two tests pass only while guide step 6 is the only task step; make step 6 current before reading the strip (ledger; routed by merge_gate 2026-12-04)
- DW-178: The revenue Definition's basket lines run together into one paragraph on screen (the definition component ignores line feeds) (ledger; routed by cr 2026-12-04)
- DW-179: Revenue by basket CheckRows keys basket rows by the product name while `expected/` keys them by lower-case product uid, so task check 4 finds no basket figure once Task is set (ledger; routed by cr 2026-12-04)
- DW-180: The other reading of late sales orders (113) has no figure in `expected/`, so the README cannot state it behind a marker; adding it touches the contended `python/ocudocket/engine/figures.py` and needs an orchestrator ruling (ledger; routed by cr 2026-12-04)

### Story 8.5: Run Superset in the Docker install, connected to the SCO data

As a juror with a Docker install,
I want Apache Superset to start with the stack and connect to the SCO data with no manual setup,
So that I can open the BI report the README names.

**Requirements:** FR-49 as worded before its 2026-12-08 amendment (the Superset service: a product feature, never called the BI bonus) [AMENDED 2026-12-04, correct course for the published BI bonus, orchestrator ruling U-64] [AMENDED 2026-12-08, owner BI decision relayed by the Contest Planner: Tableau is the BI route, as a stretch]

**Acceptance Criteria:**

**Given** the Docker install
**When** the README's one launch command runs
**Then** it starts `apache/superset:6.1.0` (Apache-2.0, pinned by digest) beside the instance, on the stack's network, with its port on localhost only

**Given** Superset's IRIS connection
**When** Superset loads its database engines
**Then** it connects with `sqlalchemy-iris==0.18.1` (MIT; 0.19 and 0.20 fail under Superset's SQLAlchemy 1.4, measured) and OcuDocket's own IRIS engine spec (about 20 lines, registered through the `superset.db_engine_specs` entry point; the community `superset-iris` package does not load on 6.1)
**And** `superset_config.py` maps `iris` to sqlglot's Teradata dialect (`SQLGLOT_DIALECTS_EXTENSIONS`)
**And** the spec's time-grain expressions are tested

**Given** the installer
**When** it sets up the report's connection
**Then** the connection uses a read-only IRIS SQL user the installer creates, with SELECT on exactly the tables the report reads; never SuperUser, never the service account

**Given** the install's secrets
**When** the install runs
**Then** `SUPERSET_SECRET_KEY` and every Superset password are generated at install, kept only in the install's env files, never committed and never printed

**Given** a fresh Docker install
**When** a test makes a real chart-data request through Superset's REST API
**Then** it gets the expected rows

**Given** the measured platform traps
**When** a ranked chart runs
**Then** it sorts before TOP is applied (IRIS 2026.1 fails a grouped query with both ORDER BY and LIMIT n, SQLCODE -400; the same query with TOP n works), and a test checks the executed SQL
**And** "late" comes from the date fields the on-time KPI uses, because `hoursDelayed` is empty in the contest data

**Given** the story's new dependencies
**When** they are added
**Then** each is pinned exactly and its license recorded in THIRD-PARTY-NOTICES.md (Apache-2.0 and MIT are allowed)

### Story 8.6: Build the interactive supplier report as code, opened on a fresh install

As Sam,
I want a Superset dashboard where I pick a supplier and see its late shipments,
So that I can decide whom to call.

**Requirements:** FR-49 as worded before its 2026-12-08 amendment (the Superset service: a product feature, never called the BI bonus) [AMENDED 2026-12-04, correct course for the published BI bonus, orchestrator ruling U-64] [AMENDED 2026-12-08, owner BI decision relayed by the Contest Planner: Tableau is the BI route, as a stretch]

**Acceptance Criteria:**

**Given** the dashboard, its datasets and charts exported as a bundle in the repository
**When** Superset starts on a fresh Docker install
**Then** the bundle is imported (`superset import-dashboards` or the REST import), and the dashboard opens with no manual step

**Given** the dashboard
**When** Sam picks a supplier with its native filter
**Then** the filter drives a late-shipment chart and a table of that supplier's late shipments (order, expected and actual dates, days late)
**And** a ranked chart of suppliers by late shipments sorts correctly before TOP is applied

**Given** the same as-of date
**When** a check compares the dashboard's figures
**Then** they agree with `expected/` and with the on-time KPI (Story 5.x)

**Given** a reviewer
**When** they open the dashboard
**Then** they open it read-only, with a documented demo login or a read-only role, and no reviewer account can change a chart, a dataset or a connection

**Given** the README (Story 30.1) and the demo (Story 18.10)
**When** this story ends
**Then** it records how to open the report and which decision it supports

**Given** the public text on the dashboard
**When** a reader sees it
**Then** it follows the UX vocabulary rules and US spelling

- DW-187: Time-range filters on a datetime column are unproven for the IRIS engine spec (no convert_dttm or epoch_to_dttm); the report's filters must prove or add them (ledger; routed by harvest 2026-12-04)
- DW-191: Build the report on SQL (virtual) datasets: a physical dataset reads dictionary classes the read-only account may not read (ledger; routed by harvest 2026-12-04)

## Epic 9: Step 2a contract: decisions, jobs and the decision log (gate)

The API contract gains the decision list, one decision, Approve, the strip, Confirm and the decision log, with the rest of the shared item shape (AD-28). `OcuCandidate` and the "Large amount" setting are declared, the log entry's shape is fixed in the contract (Epic 10 creates the tables, O-18), and the day-by-day engine (supply against need, cover, short parts) passes its tier 1 tests against the frozen figures.

### Story 9.1: Add the step 2a calls and the rest of the item shape to the API contract

As a developer building OcuDocket,
I want the decision, strip, log and settings calls of build step 2a written into `contract/` with the full item shape before either side builds them,
So that the server lane (Epic 10), the screen lane (Epic 11) and the later kind lanes build against one shape and never guess each other's fields.

**Requirements:** FR-41 (step 2a calls), FR-4, FR-5, FR-6, FR-7, FR-9, FR-18, FR-23, FR-33; AR-61, AR-62, AR-68, AR-69, AR-55; AD-14, AD-15, AD-28; UX-DR30

**Acceptance Criteria:**

**Given** the `contract/` layout, common file and list of codes from Epic 1
**When** this story merges
**Then** `contract/` holds one OpenAPI 3.1 file each for the `decisions`, `log` and `strip` areas, and one for `settings`, under `/ocudocket/api/v1`, with kebab-case paths and camelCase fields
**And** every response is the envelope of the common file (as-of date, dataset, state version, payload under `data`), and every call declares the platform's sign-in as its security

**Given** the `decisions` file
**When** a developer reads it
**Then** it declares the decision list, one decision (open, settled or failed), the rows behind a decision's main number, and Approve
**And** the decision list holds the deadline groups in API order (each with its name, its decisions and, for "Today", its empty-group sentence), the count of open decisions, and the "no decision left" sentence, and each row holds the head's uid and state, the title, the deadline as a raw date plus its short-form display text, a due-today flag, the money at risk as a figure, and the recommended option's short form

**Given** the item shape of AD-28, whose warning part Epic 2 fixed
**When** this story adds the rest
**Then** a decision or job carries: facts, each an optional figure (display text and raw value), a sentence and its assumption notes; options, each with a fixed id that is a name, a fixed number for the product, its labels (recommended, cautious, leave as is), its name, its effect as a list of figures before and after, its amount or none, an "asks first" flag, the agree-button label and the progress-line text the screen shows, its reason (recommended option only) and its notes; and a link to one list of rows behind the main number, with that link's label
**And** the rows call returns the as-of date, the total row first, every row with its fields as display text and raw value, the ids of the options that change it (or none), and rows a rule leaves out marked, last and outside the total, each with its note
**And** the two extra blocks exist: the two counts beside a share, and the week-by-week table of supply against need (used by `order-short-parts` only, with build step 3)
**And** the pack list is not declared here (Epic 22 adds it)

**Given** a settled decision
**When** its shape is declared
**Then** it is the copy kept with its log entry (figures, options and notes as approved, no rows and no rows link) plus the chosen option's id, who approved it, the channel and the approval instant (ISO 8601 UTC)
**And** a failed decision carries its cause (`action` or `product`) and its one failure sentence, and no rows link

**Given** the `strip` file
**When** a developer reads it
**Then** it declares the strip (jobs open, confirmed or failed; the pack-first list; warnings, in the server's fixed order) and Confirm, where a job carries a figures display line, its left-out sentence where one applies, its rows link, its amount or none and the "asks first" flag, and the pack-first list carries no Confirm
**And** a warning uses the warning part Epic 2 fixed, unchanged

**Given** Approve and Confirm
**When** their requests and answers are declared
**Then** Approve carries the decision's uid, the option's id and the amount shown (or states that the option has none), and Confirm the job's uid and the amount shown
**And** every Approve, Confirm and minimum-days change answers with the outcome (applied, failed or refused with a code), the result sentence, the effect before and after as the candidate stated it at the press, the ids of the KPI figures the command moved with their new display values, the remaining-decisions sentence, a reference to the log entry, and the new state version

**Given** the `log` and `settings` files
**When** a developer reads them
**Then** the log call returns every entry newest first with no paging: clock time (instant), as-of date, result (done or not done), title, the option chosen or what was confirmed or changed, the effect sentence with figures before and after, the "By {who}. Channel: {channel}." line, and whether the entry opens a settled decision
**And** the settings call returns every loaded setting with its name, its value display, its "affects" line and whether it can be changed, and for the minimum days its four values with "Saves" and "Shelf life left for stores"; the minimum-days change carries the old value and the new value

**Given** the list of codes owned by Epic 1
**When** this story adds the codes step 2a states depend on
**Then** it adds one code for every refused press (approved, confirmed, failed or gone elsewhere, or an amount or old value that no longer holds), one for changes stopped, and one for an item that is not found, editing that file as AD-23 allows and naming it in the story record
**And** the refusal code maps to the one refusal message of UX-DR30 in the catalog

**Given** each call of this story
**When** the contract is bundled
**Then** each call has at least one example built from the PRD's must-ship reference figures (for example the decision list with "2 decisions" under "This week", stop buying then the shipping rule; the job "7 lots · 3,325 units · $19,302.50"), which Epic 11 uses as its fixtures
**And** the contract bundle, the API-type generator and its drift check (Epic 1) pass, and the generated types compile in `web/` and, standalone with no Angular code, as `mcp/` will use them [AMENDED 2026-12-05, Story 9.1, unattended ruling: `mcp/` holds no package until Epic 29 (AR-94), so the compile is measured standalone now; Epic 29 compiles them in its own package]

### Story 9.2: Declare `OcuCandidate`, the plug-in interface for decisions and jobs, and their issue-raising KPI

As a developer building OcuDocket,
I want `OcuCandidate`, the module interface a decision kind or job implements, the issue-raising KPI pattern each one reuses, and the shape class extended to the full item shape,
So that each kind and job of step 2a and step 3 adds files only, and Epics 10 and 11 can start at once.

**Requirements:** AR-36, AR-37, AR-47, AR-50, AR-51, AR-68; AD-2, AD-6, AD-11, AD-13, AD-15, AD-23, AD-27, AD-28; FR-4, FR-5, FR-9

**Acceptance Criteria:**

**Given** the declaration base `OcuDocket.Core.Declaration` and the candidate head handling of Epic 3
**When** this story merges
**Then** a declaration class in `OcuDocket.Ops` declares the custom object `OcuCandidate`, starting with the head `uid`, `kind`, `subject`, `state`, `issueUid`, `listedAt`, followed by the failed cause and the fields this story fixes once (a custom object is permanent; a later shape change needs a fresh instance)
**And** the installer creates it in AR-7's order on a clean instance, and a repeated installer run leaves it as it is (tier 2)

**Given** the issue-raising KPI pattern of Epic 3 for a warning
**When** this story adds the pattern for decisions and jobs
**Then** a kind or job subclasses one declaration (`OcuDocket.Ops.CandidateKpiDeclaration`) that, given its kind id, declares a KPI counting that kind's open and confirmed records over the one head cube `OcuDocket.BI.OcuCandidateHeads`, filtered by the kind (one head cube for each head object, built by the reconcile only) [AMENDED 2026-12-07, Story 9.2, orchestrator task A-7 (U-98): reconciled with the as-built design in the spine row "Items of step 2a"; the text said a cube per kind]
**And** a tier 3 test with a test declaration shows that, once the reconciler has built the cube, `kpiissues` raises one issue for each open record, and none again for the same record while its closed issue exists [AMENDED 2026-12-05, Story 9.2, unattended ruling: tier 3, not tier 2, because AD-22 keeps the issue flow out of tier 2, as Story 3.2 did]

**Given** the rules core
**When** a decision kind or job module is written for step 2a or later
**Then** it exposes `KIND`, `STEP` and `detect`, and `plan` where it acts, and `detect` returns candidates carrying their subject (`all`, a part's uid, or the source and start of a humid period), message keys and numbers only, the facts, the options with their fixed ids and product numbers, the deadline, the money at risk and the main number with its rows
**And** `plan` returns an ordered list of single-row operations (set, create, delete) on one object each, where a created row's uid is worked from the candidate's uid and its place in the plan, an order comes before its lines, `@now` stands for the log entry's time, and an optional record for the log entry (such as a pack list)
**And** a tier 1 test with a stub kind and a stub job checks the interface, and the plug-in scan (Epic 1) finds them with no shared list edited

**Given** the deadline group and the decision order of PRD section 4.4 and FR-4
**When** they are added as one function in `ocudocket/engine/`
**Then** a deadline on or before the as-of date is "today", 1 to 7 days after is "this week", and any later date is "later", and inside a group decisions are ordered by money at risk, largest first, then by the earlier deadline
**And** a tier 1 test fed the five deadlines and amounts of PRD addendum section 4 (from `expected/`) gives "Today": short today; "This week": stop buying, order short parts, move suppliers, shipping rule; and the two of build step 2a give "This week": stop buying, then the shipping rule

**Given** the one class (owned by Epic 3) that turns a head record into the item shape
**When** this story extends it to the full shape of Story 9.1, naming that file in its record as AD-23 allows
**Then** a record of `OcuCandidate` comes out with its facts, options, rows link, two-counts block and week-by-week block, all text from the renderer and all figures from the formatter, with a decision's deadline in its short form
**And** each option and job with an amount at or above the large amount carries "asks first", and a leave-as-is option or an option with no amount never does
**And** the text written to the product's issue and option records comes from the same renderer, cut to 128, 64 and 512 characters, with any clock time in UTC and saying so

**Given** FR-33's large amount of $10,000 and the server's "asks first" flag that needs it
**When** this story declares it
**Then** an `OcuSetting` record "Large amount" with the value 10,000.00 is declared, naming build step `2a` as the step that brings its figures, and a repeated installer run leaves an existing record

**Given** the AD-1 scan and the signature test
**When** CI runs on this story
**Then** both pass, and the engine function imports nothing outside the Python standard library

### Story 9.3: Work need day by day from the demand forecast and the open sales orders

As a developer building OcuDocket,
I want one engine function that works each part's need day by day from the as-of date through the horizon,
So that every decision and job of step 2a and step 3 compares supply with the same need.

**Requirements:** PRD section 4.4 ("How supply is compared with need"); AR-31, AR-32, AR-34, AR-35, AR-39, AR-99; AD-1, AD-4, AD-21; NFR-1

**Acceptance Criteria:**

**Given** a dataset, a context (as-of date, horizon, settings) and the engine of Epic 2
**When** need is worked
**Then** a row of the demand forecast is spread evenly over the days of its period (7, 30 or 90 days), and an open sales order line is needed on its requested ship date, or on the as-of date if that date has passed
**And** weeks run Monday to Sunday; for each basket and week, need is the larger of the demand forecast and the open sales orders, the sales orders are needed on their dates, the part of the forecast above them is spread over that week's days in proportion to each day's forecast, and the week holding the as-of date counts only its days from the as-of date on
**And** basket need becomes part need through the bill of materials

**Given** the counting rules of PRD addendum section 1
**When** open sales order lines are found
**Then** a line is unshipped when its sales order is open or part-shipped and it has no shipment line above 0, and the 380 sales shipment lines of quantity 0 are ignored

**Given** the supplied dataset as of Friday, December 11, 2026
**When** the tier 1 tests run (no instance)
**Then** they reproduce, from `expected/`: a demand forecast of 10,152 baskets from the as-of date to the horizon against 916 baskets on open sales orders; Dark Chocolate Santas need of 18,220 and Gingerbread Cookies need of 11,243 through the horizon; and the Santas' daily need of 432, 305, 308, 346 and 354 on December 11 to 15, and 248, 286, 360 and 353 on December 21 to 24
**And** as of Monday, December 14 the forecast to the horizon is 9,717 baskets
**And** a difference of one unit from rounding fractional units is not an error, as PRD addendum section 1 allows, only for a figure whose name matches its engine owner's `ROUNDED` pattern; need figures, and the two readers' agreement, compare exactly [AMENDED 2026-12-07, Story 9.3, orchestrator task A-7 (U-98): reconciled with the spine's "Rounded figures" Conventions row]

**Given** the two dataset readers of `ocudocket_io`
**When** the tier 2 agreement check runs
**Then** need worked over the CSV files equals need worked over the instance's tables

**Given** `expected/`
**When** this story adds its figures
**Then** they sit in one file per dataset, as-of date and owner (the step 2a engine), for both dates, and nothing else in the story states them

### Story 9.4: Compare supply with need day by day, and find short parts, covered parts and stock that expires unused

As a developer building OcuDocket,
I want the day-by-day supply-against-need simulation, with short days, short parts, covered parts and the stock that expires unused under a minimum days, as engine functions,
So that "stop buying", the shipping rule, the pack-first list, Settings and the step 3 kinds take every such quantity from one place.

**Requirements:** PRD section 4.4; FR-13, FR-14, FR-20, FR-33; AR-34, AR-35, AR-99; AD-1, AD-4, AD-21; NFR-1

**Acceptance Criteria:**

**Given** need from Story 9.3, stock and the can-ship rule from Epic 2
**When** supply is compared with need day by day from the as-of date through the horizon
**Then** a shipment on the way and a quantity on order each count on the requested delivery date, or on the as-of date if that date has passed, and received goods are treated as lasting through the horizon
**And** each day, in this order, deliveries are added, lots that can no longer ship are dropped, and the day's need with any unmet need from earlier days is taken from the stock that can ship, first-expiring-first, with stock packable on the as-of date
**And** a day that ends with need unmet is a short day for the part, and the unmet need carries to the next day

**Given** the supplied dataset as of December 11, 2026
**When** the tier 1 tests run
**Then** they reproduce, from `expected/`, PRD addendum section 2.2's day-by-day table for Dark Chocolate Santas: short 212 on Monday, December 14 for one day, closed by the December 15 deliveries; short 121 on December 22; short every day from December 24; 10,570 short by the horizon
**And** Gingerbread Cookies are first short on January 4 and 4,660 short by the horizon, the supply figures are 380, 1,898 and 5,372 for Santas and 233, 2,541 and 3,809 for Gingerbread Cookies, and these two are the only short parts
**And** the covered parts are exactly the ten of section 2.3 (Peppermint Bark to Granola Bars), with 212 purchase order lines and $415,894.50 on order

**Given** a minimum days of 21, 14, 7 or 0
**When** the stock that expires unused by the horizon is worked
**Then** it is 100,363 units ($573,197), 94,457 ($541,537), 88,673 ($511,343) and 82,233 ($477,062) as of December 11, and the section 1.1 figures as of December 14, from `expected/` [AMENDED 2026-12-08, Story 9.4, owner answer U-134 (veto U-139): the engine's own figures, as the screen shows them; were 541,538, 88,674 and 477,063, hand-worked]
**And** what a lower minimum days saves against the current one is the difference (14 days: 5,906 units, $31,661; 7: 11,689, $61,855; 0: 18,129, $96,135) [AMENDED 2026-12-08, owner answer U-134: the engine's figures as the screen shows them]
**And** the shelf life left for stores is the minimum days less the longest delivery from the warehouse to a store on record (4 days), so 17, 10 and 3 days and none

**Given** the Monday date
**When** the same functions run as of December 14
**Then** the Santas' first short day is December 26 and the Gingerbread Cookies' January 6, and the 14-day saving is 5,776 units and $31,636, as `expected/` holds them

**Given** unit and dollar figures rounded from fractional units
**When** a test compares them
**Then** a difference of one unit or one dollar is not an error, and money stays decimal inside the core and crosses every boundary as a decimal string

**Given** the two dataset readers
**When** the tier 2 agreement check runs
**Then** the results over the CSV files and over the instance's tables are equal

### Story 9.5: Keep reconciling decisions and jobs when an issue waits on its workflow or one kind fails

As a developer building OcuDocket,
I want the reconciler of Epic 3 to treat a decision or job whose issue waits on its workflow task as listed, to close an issue in a workflow status, and to keep listing and failing the other kinds when one kind's reconcile fails,
So that the first decision kinds of step 2a are listed, withdrawn and failed as AD-6 and AD-27 state, and one broken KPI never starves the others.

**Requirements:** AD-6, AD-7, AD-27; FR-4, FR-9 [Split from Story 9.2 on 2026-12-05, unattended ruling (decide): the three reconcile gaps that become real with the first decision kind]

**Acceptance Criteria:**

**Given** an open `OcuCandidate` record whose issue's analysis waits on its workflow task
**When** the reconciler runs, including after the 120 s rule of Epic 3
**Then** the record is listed and never failed on the 120 s rule (DW-201)

**Given** a withdrawn record whose issue moved to a workflow status while its analysis ran
**When** the timer of Story 3.6 checks for closes that are due
**Then** it queues the close, and an issue in a status the product cannot close is not queued again without end (Epic 3 retrospective R-7)

**Given** two loaded issue KPIs, the first of which fails in its kind's reconcile
**When** the reconcile runs
**Then** the second kind's records are still listed and failed as due, the run answers the first error, and each kind's error is logged (Epic 3 retrospective R-10)
**And** an error in step 1 (the read of the issues to close) or step 2 (the cube build) still stops the run before any kind is reconciled [AMENDED 2026-12-07, Story 9.5, orchestrator task A-7 (U-98): the as-built limit of "one broken KPI never starves the others", recorded in spec-9-5]
**And** each case has a test written red first, on a throwaway stack
- DW-201: IsFailing would fail a decision that waits on its workflow task for 120 s unlisted (AnalysisEnded accepts only completed) (ledger; routed by burndown 2026-12-05; moved from Story 9.2 by the split)

## Epic 10: Approve and Confirm, applied all or nothing and logged

An Approve or a Confirm from any channel goes through the product's issue flow or the change item, applies its action through the data API in full or not at all, refuses a press on anything no longer open, and leaves a decision log entry with who, when, the channel and the effect before and after. This epic owns the executor and the change journal, the decision half of the analysis process, the workflow item, press handling for Approve and Confirm, and the decision log store with its copy of each settled decision.

### Story 10.0: Epic 9 Deferred Cleanup

Epic 10's start-of-epic triage (retrospective `epic-9-retro-2026-12-06.md`, action items A-3 and A-5; the unclaimed "next X.0" items of `epic-5-retro-2026-12-05.md` (A-2) and `epic-8-retro-2026-12-05.md` (A-1); `epic-2-retro-2026-12-04.md` A-8, owned by the Epic 10 lead; and an owner condition the orchestrator routed to this epic): the candidate detail, the reconciler's count of kinds, the install's repeat path and the step 1 KPI reads must hold before Epic 10's executor writes product rows and its kinds raise decisions.

As a developer building OcuDocket,
I want the seams Epic 10 builds on pinned or fixed first,
So that the first action that changes product rows, and the first kind plug-in, meet a candidate writer, a reconciler and an install that behave as the spine says.

**Requirements:** AD-2, AD-6, AD-7, AD-12, AD-21, AD-22; retrospective action items E9 A-3 (F-4), E9 A-5 (F-3, F-9), E8 A-1 (finding 1); owner condition U-81; E5 A-2 and E2 A-8 split to Story 10.8 (DW-287, U-92, moved to Epic 7 by the orchestrator 2026-12-06)

**Acceptance Criteria:**

**Given** an `OcuCandidate` item's detail JSON
**When** it is written
**Then** it holds only message keys and typed numbers, never free text from a request or the product, and an item whose detail would pass the measured length is refused with a stated cause, never cut
**And** a test writes an item at the limit and one over it
- DW-286: OcuCandidate's detail JSON holds only message keys and typed numbers, never free text from a request or the product; an item whose detail would pass the measured length is refused with a stated cause, never cut; a test writes an item at the limit and one over it (owner condition U-81; routed by the orchestrator 2026-12-06)

**Given** a kinds or jobs plug-in whose `CandidateKpiDeclaration` is not loaded
**When** the reconciler counts pending candidates
**Then** the plug-in is paired with its declaration (a check that fails, naming the plug-in, when a plug-in has no declaration), so a reconcile is never queued every tick for a kind nothing reconciles; `src/OcuDocket/Flow/Reconciler.cls` is not edited while Epic 7 holds it (E9 A-3, F-4)

**Given** the stated-figure scan of `python/tests/test_reference_figures.py` and the contract's examples
**When** it runs
**Then** its part rule reads the step 2a owner's expected files too, and the contract examples' engine figures are tied to `expected/` (or `decision-order.*` is watched) instead of an allow-list, so a drift between a contract example and the engine fails a test (E9 A-5, F-3, F-9)

**Given** the four Epic 8 cube declarations and `InventoryTest.TestTheInstallBuildsTheCubesOnceThroughTheRecompute`
**When** the tests run
**Then** a tier 2 test kills each Epic 8 cube, sends one `OcuDocket.Flow.Recompute` through the gate and checks each cube's fact count against its source rows, a tier 1 check pins each declaration's `Step`, `OverCandidates` and `CubeClass`, and the comments that call `BI.BuildCubes.Build` the install-time command are corrected (E8 A-1, finding 1)

### Story 10.1: Apply a change plan all or nothing through the executor and its journal

As a developer building OcuDocket,
I want one executor that applies a change plan row by row through the product's data API and puts every row back when a call fails,
So that every action of every kind is all or nothing without writing its own rollback.

**Requirements:** FR-8, FR-10; NFR-11; AR-42, AR-43, AR-44; AD-8, AD-11, AD-13

**Acceptance Criteria:**

**Given** a plan of set, create and delete rows and the data API client of `OcuDocket.Product` (Epic 1)
**When** the executor in `OcuDocket.Flow` applies it
**Then** for each row it checks that every referenced supplier, part and order exists, records the row's before-state in the change journal (a table in `OcuDocket.Store` that this story owns), and then makes one data API call
**And** `@now` is replaced by the log entry's time, and values are worked from lines, never from an order's stored value

**Given** a row that references a supplier, part or order that does not exist
**When** the executor reaches the reference check
**Then** it changes no row and reports the action as failed (tier 2)

**Given** a plan of each operation type (set, create, delete) on purchase orders, purchase order lines and lots
**When** a tier 2 test forces the data API call of row k to fail
**Then** the executor puts back row k when it re-reads differently from its journaled before-state (a call that the product committed and then answered with an error), then rows k-1 to 1 in reverse order [AMENDED 2026-12-08, Story 12.0, orchestrator ruling (Flow grant); DW-441] (a set back to its old values, sending a field with no value where it was empty; a create deleted; a delete created again with the same uid) and reports the action as failed
**And** every changed row then reads back through the data API equal to its state before the plan

**Given** a forced failure of the put-back itself
**When** the executor cannot put a row back
**Then** it reports the action as failed and not put back, sets the changes-stopped state that the status call (Epic 1) reports, and from then every command from a person is refused on every channel with the changes-stopped code until a restore
**And** after a restore the status call no longer says changes are stopped (tier 2, with a restore)

**Given** a plan of 172 set rows like the stop-buying cancel
**When** the executor applies it and, in a second run, puts it back after a forced failure on the last row
**Then** each completes within the FR-10 budget (the data API test measured 1.1 s and 1.0 s)

**Given** the journal
**When** an action completes, fails or is put back
**Then** the journal is used for the put-back only, and no call, command or screen offers Undo
**And** the AD-1 scan passes: only `OcuDocket.Product` calls the data API
- DW-241: A created uid (candidate uid plus __<place>) can exceed the uid length of the object a plan creates: items.created_uid adds up to 3 characters to a candidate uid of up to 50, and the target objects' limit is not known (ledger; routed by merge_gate 2026-12-06)

### Story 10.2: Keep the decision log, with the copy of each settled decision

As a developer (an API caller),
I want every approved decision, confirmed job and change to the minimum days recorded in OcuDocket's own decision log and readable through the log call,
So that who decided, when, through which channel and with what effect is on record, since the product records none of it.

**Requirements:** FR-23 (entries and copies), FR-10 (failure logged); AR-50, AR-55, AR-59; AD-9, AD-13, AD-16; UX-DR103

**Acceptance Criteria:**

**Given** `OcuDocket.Store`
**When** this story merges
**Then** the decision log table holds, per entry: the clock time (from the one clock method), the as-of date, who decided, the channel, the decision, job or setting by its title, the option chosen or what was confirmed or changed, the stated effect with each figure before and after, the result (done, failed, or failed and not put back), the copy of a settled decision, and room for a record from the plan such as a pack list
**And** one class writes it, and only the change item calls that class

**Given** a settled decision
**When** its entry is written
**Then** the copy is the decision as the API served it (figures, options, notes) without its rows, and the chosen option is marked

**Given** a record attached to a log entry by a plan (such as a pack list)
**When** the entry is written and later read through the log call or with its settled decision
**Then** the log store keeps the record and the `Decisions` area serves it unchanged, as an opaque block under the contract, without reading its fields (tier 2, with a test-only record)
**And** Epic 22 adds the block's shape and the component that shows it, and edits no file of this epic

**Given** the `Log` API area class (extending `OcuDocket.Api.Area`, prefix `log`), created by this story with the log call of the contract [AMENDED 2026-12-06, Story 10.2 spec gate, DW-226: `contract/log.json` serves `/v1/log`, and AD-14 gives each area one prefix; was "the `Decisions` API area class"]
**When** a signed-in caller reads the decision log
**Then** every entry comes back newest first, with no paging, in the envelope
**And** the line reads "By {who}. Channel: Sam's screen.", "By {who}. Channel: MCP server." or "By {who}. Channel: API.", where who is the account's full name, else its name, so "Demo visitor" on the online demo
**And** a failed entry reads "Not done" with "The action failed. Nothing was changed." or "The action failed and could not be put back.", and opens no decision
**And** a settings entry reads "Minimum days", "Change to 14 days" and "Minimum days: 21 → 14. Shippable stock: 53,123 units → 70,248 units." for that change (wording from the catalog)

**Given** entries written by a tier 2 test through the writer
**When** the instance is restored
**Then** the log is empty, and a call without a sign-in gets the platform's bare 401
- DW-226: Story 10.2's AC puts the log call in the Decisions area class, but contract/log.json (Story 9.1) serves the log at /v1/log, which needs its own area with the prefix log (AD-14: features are area prefixes) (ledger; routed by merge_gate 2026-12-06)

### Story 10.3: Raise each decision through the product's issue flow, ready to decide

As a developer building OcuDocket,
I want the decision half of `OcuDocket Analysis` and the `OcuDocket Workflow` item, proven with a test-only decision kind and job,
So that every decision becomes a product issue with its options and waits for a choice, and every job's issue is analyzed with no task, by the handoff's binding rules.

**Requirements:** FR-8, FR-18; NFR-11; AR-40, AR-47, AR-49, AR-50, AR-54; AD-6, AD-7, AD-8, AD-9, AD-19

**Acceptance Criteria:**

**Given** a test-only decision kind and a test-only job, loaded only by the test configuration (as Epic 3's test-only warning) and switched on by no release, whose plans set, create and delete rows and whose job leaves one row out by rule
**When** their candidates are written and the reconciler runs
**Then** the product's issue-raising KPI raises one issue for each, and `runissueanalysis` starts the analysis

**Given** a decision's analysis
**When** `OcuDocket Analysis` runs its decision half
**Then** it binds its analysis to the record the product created for the run, reads the candidate by SQL, writes the options with the recommended one marked (text from the renderer cut to the product's sizes), and creates the decision task through `OcuDocket Workflow`
**And** the reconciler sets `listedAt` once, when it first finds the issue waiting, and the state version moves (tier 3)

**Given** a job's analysis
**When** it runs
**Then** it ends with no workflow task, through Epic 3's half, and the job is listed when the analysis has ended

**Given** a waiting decision issue
**When** `completeissueworkflow` resumes the process with an option
**Then** the process applies the choice only by sending the Approve command to `OcuDocket Changes`, never loads the issue or impacted record through the product's helper, and reports the action's result only after the issue shows "workflow action triggered" (the issue closes about 5.1 s after the press)

**Given** a re-run that resumes the process with "Cancelled" while a choice is pending
**When** the process sees it
**Then** it stops and applies nothing

**Given** the product does not make a decision ready within 120 s of `runissueanalysis`
**When** the reconciler checks it
**Then** the candidate becomes failed with the cause `product` and is not raised again before a restore

**Given** the code of this story
**When** a review and the AD-1 scan look at it
**Then** decisions are taken only through `completeissueworkflow`, nothing completes a task in code or uses the Workflow Inbox, and no product task class or service is called directly

[AMENDED 2026-12-06, Story 10.3, owner ruling U-103] The process reports the workflow action's result through `SC.Core.Util.IssueUtil.WorkflowActionStatus`, called only from `OcuDocket.Product.Analysis` (AD-8's amended second exception), under three conditions (product defect, public tracker issue #24):

**Given** a decision that has arrived through `completeissueworkflow`
**When** the process applies it and reports the result
**Then** between the decision's arrival and the `WorkflowActionStatus` call it opens no `SC.Data.Issue` (no `%OpenId`, `uidIndexOpen` or similar) and does not call `context.getImpactedObject()`; what the action needs was read before the workflow call (kept in the process or its context) or is read with SQL

**Given** the `%Status` the `WorkflowActionStatus` call returns
**When** it is a failure
**Then** it is written to the engine log and shown, never discarded or swallowed

**Given** a running instance (a `ci/stack.sh` stack, Rule 21)
**When** a decision is taken through `completeissueworkflow`
**Then** a test shows the issue ends `closed`

**Given** the code of this story
**When** the static check runs
**Then** it passes only when `src/OcuDocket/Product/Analysis.cls` is the one class that names `IssueUtil` and it calls only `WorkflowActionStatus`, and it fails on an issue open or a `getImpactedObject` call in the post-decision path

### Story 10.4: Serve the decision list, one decision, its rows and the strip

As a developer (an API caller),
I want the read calls of the `decisions` and `strip` areas to serve every listed decision, job and warning in the contract's shape,
So that Sam's screen and any other client read the same list, decision and strip.

**Requirements:** FR-4, FR-5, FR-7, FR-18, FR-23, FR-41; NFR-1, NFR-8; AR-51, AR-55, AR-63, AR-68; AD-4, AD-6, AD-9, AD-14, AD-27, AD-28

**Acceptance Criteria:**

**Given** the test-only kind and job of Story 10.3, listed
**When** a signed-in caller reads the decision list
**Then** it holds the listed open decisions and the failed ones, of kinds whose feature is present, grouped and ordered by the engine's deadline-group function, with failed decisions marked and left out of the count of open decisions
**And** jobs and warnings never appear in it, and a candidate with no `listedAt` is not served

**Given** a decision's uid
**When** a caller reads one decision
**Then** an open decision comes from the shape class with its facts, options, notes and recommended option, a settled one from the copy kept with its log entry and never worked out again, and a failed one from its record as it stood, without rows, with the sentence for its cause
**And** a uid that is unknown or withdrawn answers the not-found code

**Given** a decision or job with a main number
**When** a caller reads its rows
**Then** they are worked at read time from the rules core (never from KPI listings), with the as-of date, the total row first, each kind's rows matching its own expected answers, and any row the rule leaves out last, marked, with its note [AMENDED 2026-12-08, Story 10.4, merge-gate decision on DW-402: no sum check for every kind; reopen if a kind's rows fail to sum]
**And** a settled or failed item has no rows call

**Given** the `Strip` area class created by this story
**When** a caller reads the strip
**Then** it lists, in this fixed order, `remove-expired-stock`, `pack-first-list`, `chase-overdue-shipments` (once a plug-in for it is loaded), then warnings from every object carrying the head (including `OcuHumidPeriod`), live before recorded
**And** a job is served open, confirmed or failed, and only an open job carries Confirm

**Given** the decision list and the strip
**When** they are read on a fresh instance of the test configuration
**Then** each answers within the budget that lets the screen show the list within 3 s, and a read changes no data (tier 2)

**Given** the README parts under `docs/readme/`
**When** this story adds its file for these calls
**Then** it documents the decision list, one decision, the strip and the decision log, each with a working one-command example using HTTP Basic, and points to the published contract for the rest
- DW-242: Shape.LinkOf encodes '/' in a uid as %2F in the rows link; whether the REST route reads %2F as one path segment is not measured (no route serves it yet) (ledger; routed by merge_gate 2026-12-06)
- 11.3 contract field: serve the optional hideLabel on RowsLink and WeekTable (ruling U-102)

### Story 10.5: Approve a decision, applied all or nothing and logged

As Sam,
I want an Approve, from any channel, to apply the chosen option's action in full or not at all and to leave a log entry,
So that a decision I approve changes the data exactly as stated, and a failure never leaves half a change.

**Requirements:** FR-8, FR-9 (server side), FR-10, FR-11, FR-23; AR-46, AR-52, AR-53, AR-69; AD-4, AD-9, AD-10, AD-11, AD-16, AD-27

**Acceptance Criteria:**

**Given** an open, listed decision and an Approve naming its uid, the option's id and the amount shown
**When** the `Decisions` area receives it
**Then** before calling the product it checks that the head is open and listed and that the amount still holds, and refuses otherwise with the one refusal code and no press record
**And** while changes are stopped it refuses with the changes-stopped code

**Given** the check passes
**When** the press is handled
**Then** the press helper (Epic 1) writes the press record (who, channel from `X-OcuDocket-Channel`, the command, the uid, the amount shown, the stated effect), and the area calls `completeissueworkflow` with the option's product number

**Given** the Approve command in `OcuDocket Changes`
**When** it runs
**Then** it checks again, gets the plan from the kind's `plan` at that moment, applies it through the executor, writes the log entry with the decision's copy, sets the candidate settled before the one recompute, builds the cubes, reads the KPI figures before and after through the one KPI reader, moves the state version, writes the outcome on the press record and queues a reconcile
**And** the API answers from the press record: applied, the result sentence, the effect before and after as stated at the press, the moved KPI figures, the remaining-decisions sentence and the log entry's reference

**Given** a leave-as-is option
**When** it is approved
**Then** no stock changes, the decision is settled and logged with the result "Recorded", and no amount is checked; its plan is asked of the plug-in like any option's and applied only when it has operations or a record, and a leave-as-is whose decision the plug-in no longer returns, or whose plan cannot be worked, fails like any option [AMENDED 2026-12-12, Story 32.5, DW-607]

**Given** the product's issue
**When** an Approve has been applied
**Then** the issue reads back closed as decided with the chosen option

**Given** a tier 3 test of the test-only kind that forces a data API failure partway
**When** it approves
**Then** no part of the change remains, the press and the log entry say "Not done", the candidate is failed with the cause `action`, the decision stays listed as failed and is not counted, and a second Approve of it is refused

**Given** a decision already approved from another session or channel
**When** a second Approve arrives
**Then** it is refused with the one refusal code, nothing changes and nothing is logged

**Given** ten Approves of the test-only kind on fresh lists
**When** their times are measured (tier 3)
**Then** in at least 9 of 10 the answer with the new state version comes within 10 s of the press (`completeissueworkflow` returns after about 5 s)
**And** more than two presses on different decisions at the same moment all close correctly, and the result is added to the architecture addendum as the spine's Confirm table asks

[AMENDED 2026-12-06, Story 10.5, owner ruling U-118] The Approve's product call is made inside the production (about 6 s per Approve):

**Given** an Approve pressed on the real screen against the real API
**When** it runs to its answer
**Then** the screen's progress line shows for the whole Approve, measured on the real screens, and the 65 s press limit (U-104) still holds [AMENDED 2026-12-08, owner answer U-131: met in Epic 10 except the browser measurement, which is DW-419 in Story 17.1]

- DW-344: A command that writes the decision log inside its own transaction loses the failure entry when it rolls back; write the failed or not-put-back entry after the rollback (ledger; routed by harvest 2026-12-06)
- DW-347: An applied action whose log entry Write refuses goes unlogged; the Approve command must not leave an applied change without its entry (ledger; routed by cr 2026-12-06)

### Story 10.6: Confirm a job through the change item

As Sam,
I want Confirm to apply a job's action to its whole list, in full or not at all, with a log entry,
So that a job is done in one press and its left-out rows are untouched.

**Requirements:** FR-9 (server side), FR-10, FR-18, FR-23; AR-52, AR-54; AD-10, AD-11, AD-19, AD-27

**Acceptance Criteria:**

**Given** an open, listed job and a Confirm naming its uid and the amount shown
**When** the `Strip` area receives it
**Then** it refuses with the one refusal code a job that is not open (confirmed, failed or gone) or whose amount no longer holds, and with the changes-stopped code while changes are stopped
**And** otherwise it writes the press record and sends the Confirm command to `OcuDocket Changes`, and never calls `completeissueworkflow`

**Given** the Confirm command
**When** it runs
**Then** it applies the job's plan to the job's whole list through the executor, leaves every row the job's rule leaves out untouched, writes the log entry ("Confirmed: {n} {rows}" with the job's effect before and after), sets the job confirmed before the recompute, builds the cubes, lists the KPI figures moved and moves the state version
**And** the answer carries the outcome, the result sentence and the moved figures

**Given** a confirmed job whose condition still holds
**When** the recompute returns it
**Then** it stays in the strip, updated in place, confirmed and with no Confirm, and a second Confirm is refused

**Given** a confirmed job whose condition no longer holds
**When** the recompute does not return it
**Then** it is withdrawn and its issue closed by the reconciler with nothing left waiting in the product

**Given** a job with no `plan` (the pack-first list)
**When** a Confirm names it
**Then** it is refused, because it has no Confirm

**Given** a tier 3 test of the test-only job that forces a failure partway
**When** it confirms
**Then** no part of the change remains, the entry says "Not done", and the job stays in the strip as failed, cannot be confirmed again and does not open its rows
- DW-307: A job with no plan can be served asksFirst without confirm (E9 F-16) (ledger; routed by x0 2026-12-06)

### Story 10.7: Keep every open item in step with every action, and settled items settled

As Sam,
I want every open decision and job to show figures that follow every action, and an item that has left or been settled to stay gone until a reset,
So that the list I read is always current and a choice never comes back to be made twice.

Split by its plan into 10.7, 10.9 and 10.10 (lead ruling 2026-12-07, product default: smaller is better): AC 3, AC 4, DW-429, DW-430 and DW-431 moved to Story 10.9; DW-363 and DW-419 moved to Story 10.10, which left Epic 10 for Story 17.1 [AMENDED 2026-12-07, U-130].

**Requirements:** FR-11, FR-12; AR-48, AR-51; AD-6, AD-7, AD-10, AD-27; NFR-10

**Acceptance Criteria:**

**Given** an applied Approve or Confirm [AMENDED 2026-12-07, Story 10.7, orchestrator ruling U-126: the minimum-days part moved to Story 16.2]
**When** its command finishes
**Then** every open decision and job of every loaded kind has been recomputed by the one recompute in that command, and a read after the new state version serves their new figures (tier 3, with the test-only kind and job)

**Given** an action that makes the conditions of two open candidates false
**When** the following reconcile runs
**Then** both are withdrawn, their issues closed through `closeissue`, and no issue, analysis, task or waiting process of theirs is left in the product
**And** this "two withdrawals in one reconcile" result is added to the architecture addendum

- DW-217: One kind's reconcile error stops every later kind (Flow/Reconcile.cls; Epic 3 retro R-10, with Epic 20 Story 20.0's DW-254 residual as an occurrence) (ledger; re-owned by orchestrator 2026-12-06 from the done Story 9.2)

### Story 10.8: Epic 9 deferred cleanup, part 2: the on-time members and the repeat install

Split from Story 10.0 by its plan (product default: smaller is better): the two items that need their own throwaway stacks, a measurement of the product's expanded KPI read and an install-tier case.

As a developer building OcuDocket,
I want the on-time rows keyed by member and the repeat install's stop over changed rows pinned,
So that two suppliers sharing a name never merge, and a repeat install after an applied action behaves as the spine says.

**Requirements:** AD-12, AD-21, AD-22; retrospective action items E5 A-2 (findings 2, 3; E8 finding 9), E2 A-8 (R-4); DW-121

**Acceptance Criteria:**

**Given** the step 1 on-time KPI read (`Ops/OnTimeKpi`, `Ops/KpiDeclaration.Members`)
**When** a supplier has deliveries and none on time, or two suppliers share a name
**Then** the expanded read is measured on a throwaway stack first, and the rows come from the total's members keyed by member key, not by name, pinned by a test (E5 A-2, findings 2 and 3; E8 finding 9)

**Given** an instance where an applied action has changed product rows since the install, with the main tables still at the manifest's counts
**When** the installer runs again
**Then** it makes the spine's comparison and stops with the plain figure message, changing nothing, as the spine's compare rule says (decided by the Epic 10 lead: no change to what a repeat install promises), pinned by a test (E2 A-8, R-4)

### Story 10.9: Settled items stay settled until a reset, the README says there is no Undo, and the issue flow's comment is capped

Split from Story 10.7 by its plan (lead ruling 2026-12-07, product default: smaller is better).

As Sam,
I want an item that has left or been settled to stay gone until a reset, and to be told plainly that there is no Undo,
So that a choice never comes back to be made twice and I know an approved decision stands.

**Requirements:** FR-11, FR-34; AR-48; AD-12, AD-27

**Acceptance Criteria:**

**Given** a decision that was settled (by any option, leave-as-is included), withdrawn or failed, or a job that was confirmed, withdrawn or failed [AMENDED 2026-12-07, Story 10.7 lead, orchestrator check of tracker #9, DW-430]
**When** a later action makes its kind's condition true again
**Then** it does not come back before a restore, and after a restore it is back as on a fresh install

**Given** the README parts under `docs/readme/`
**When** this story adds its file
**Then** it says plainly that there is no Undo and that an approved decision stands until a reset
- DW-429: A test shows a settled, withdrawn or failed decision and a confirmed, withdrawn or failed job back open and listed, with its capture-time issue, after reset.sh (FR-34, AD-12), at unit or tier level with the test-only kind and job; the browser case is DW-422 (ledger; routed by orchestrator 2026-12-07)
- DW-430: The 'does not come back before a restore, back after a restore' AC covers jobs as well as decisions (ledger; routed by orchestrator 2026-12-07)
- DW-431: The completeissueworkflow call caps its comment at 512 characters, pinned by a test; on an error answer the issue state is re-read and an applied decision is treated as success (ledger; routed by orchestrator 2026-12-07)
- DW-406: Flow/Feed.cls class doc step 4: the prune runs only after successful writes and keeps feed events; name Story 20.5's PruneForecasts (ledger; routed by orchestrator 2026-12-07 after Epic 20 merged)

## Epic 11: Sam's decision list, the opened decision and the strip

Sam sees the open decisions grouped by deadline and ordered by money at risk, opens one to read its options, recommended option, reason and assumption notes, opens the rows behind its main number, approves with progress and a plain result, and agrees first to a large amount. The "to do and watch" strip shows jobs and warnings apart from the list, with the storm warning in it. Built against the contract with fixtures. This epic owns the decision and strip components, the large-amount dialog, `figure-rows`, `assumption-note` and the changed-figure mark.

### Story 11.1: Show the decision list on the home view

As Sam,
I want the home view to show how many decisions are open and each one in its deadline group, with its deadline, money at risk and recommended option,
So that I can see what needs me today without scrolling or opening anything.

**Requirements:** FR-3 (the decision count and the line "You decide everything", first decision row in the first view), FR-4, FR-10 (failed not counted); NFR-4, NFR-6, NFR-8; AR-78, AR-82; UX-DR38 (slot), UX-DR63, UX-DR64, UX-DR65, UX-DR66, UX-DR67, UX-DR68, UX-DR110, UX-DR117, UX-DR136, UX-DR140, UX-DR141, UX-DR142, UX-DR150, UX-DR154

**Acceptance Criteria:**

**Given** a screen area folder under `web/src/app/` for the decision list, filling the home-view slot that Epic 1 placed for it, with API answers from fixtures generated from the contract's examples
**When** the home view opens
**Then** "Loading the decision list…" stands where the list will be, then `decision-count` shows "2 decisions" in display-lg with "You decide everything. Nothing changes until you say so." on its baseline
**And** "1 decision" and "No decisions" are the other wordings, and the count is the API's count of open decisions, so a failed decision is not counted
**And** `decision-count` and its line are this epic's, filling the slot the skeleton left for them (Story 1.8)

**Given** the must-ship fixture
**When** the list renders
**Then** "Today" shows with a muted clock and "Nothing is due today. 2 decisions are due this week.", and "This week" holds "Stop buying parts that are already covered" then "Keep or relax the 3-week shipping rule", in the API's order with no sorting on the screen
**And** "Later" is hidden while empty, and the "Deadline" and "Money at risk" column labels sit in each group's heading row

**Given** a `decision-row`
**When** it renders
**Then** line one holds the title, the deadline short form (for example "Sunday, December 13") and the money at risk ("$343,457.50"), line two the recommended option's short form ("Cancel 172 purchase order lines"), wrapping and never cut, with a chevron centered across both lines
**And** the whole row is one native control that opens the decision, at least 44 px high, opened by Enter or Space
**And** a row due today has the 4 px orange bar and "Today, December 11" in orange-ink, with the clock in "Today" orange, and a failed row carries the "Failed" pill before its title and still opens

**Given** a row named by the guide
**When** the guide's state names that row's uid
**Then** the row's marker slot shows the "Next step" pill 8 px before the title, and shows nothing otherwise (the slot is this story's; which uid is named is Epic 19's)

**Given** the fixtures with no open decision
**When** the list renders on a local install
**Then** it reads "No decisions" and "No decision is left. Everything on the list has been decided. The README says how to reset.", the last sentence dropped with the guide hidden
**And** on the online demo it reads "No decision is left. Everything on the list has been decided. The list starts fresh by itself, at the time shown at the top of this screen."

**Given** a browser test at 1024 by 768 with the guide on at step 1 and with it hidden
**When** the must-ship and the full-plan fixtures load, with no banner and with the one-line restore banner
**Then** the as-of date, the count and the first decision row (deadline, money at risk, recommended option) are visible without scrolling in every case, and with the guide on at step 1 the first decision ends within 696 and 747 px (must-ship) and 561 and 612 px (full plan) [AMENDED 2026-12-06, Story 11.1, unattended ruling (Rule 5 tier 1): the measured window is UX-DR140's, stated for the guide on at step 1; with the guide hidden the row sits higher and only "visible without scrolling" applies]

**Given** the list cannot be loaded
**When** the call fails
**Then** the failure notice with "Try again" stands in the list's place, and "Try again" loads the list again

**Given** tier 1 component tests and the browser tier
**When** they run in light and in dark
**Then** the component tests cover every state above, and the browser tests check contrast of the row's pairs at WCAG 2.1 AA and the 44 px targets

### Story 11.2: Open a decision to read its facts, options, reason and assumption notes

As Sam,
I want to open a decision and read what is at risk, the deadline, every option with its effect, and the recommended option with its reason, each assumption note beside the line it affects,
So that I know what each choice does before I choose one.

**Requirements:** FR-5, FR-6, FR-10 (failed, changes stopped), FR-11 (changed elsewhere); NFR-6; AR-78, AR-81; UX-DR26, UX-DR35, UX-DR48, UX-DR84, UX-DR85, UX-DR86, UX-DR87, UX-DR88, UX-DR89, UX-DR92, UX-DR115, UX-DR116, UX-DR121, UX-DR127, UX-DR128, UX-DR129, UX-DR130, UX-DR131, UX-DR135

**Acceptance Criteria:**

**Given** a decision row on the home view
**When** Sam presses it
**Then** the decision view opens at an address that carries only the decision's uid, with the back-link "Decision list" and the title at once, then "Loading the decision…" until the answer, scrolled to the top with focus on the title
**And** the back-link and the browser's Back return home at Sam's previous scroll position, and a reload keeps the view

**Given** an open decision from the fixtures
**When** it renders
**Then** the panel holds money at risk (label over figure-lg) and, in the 348 px note column, the deadline in its short form; then the fact rows, each with its optional figure field, its sentence and its assumption note beside it in the note column and next in reading order; then the rows link on its own line; then the options
**And** a decision due today shows the orange clock and orange-ink date

**Given** the options
**When** they render as `option-block`s in one native radio group
**Then** the recommended option comes first, then the API's order with the leave-as-is option last unless it is recommended; each shows its pills, its name, its effect with each figure before → after (read as "from … to …"), its notes beside the head, and for the recommended option its reason
**And** the recommended option is selected on arrival, with a 2 px action border, and Approve (large button-primary) sits in its action row
**And** arrow keys move the selection, Tab moves to Approve, every block shows its effect and notes whether or not selected, and selecting changes no data

**Given** a decision that is failed, or settled when its address is opened from the list (a reload, Back or a saved address)
**When** it renders
**Then** a failed decision shows in the read-only look with a "Failed" pill and its one sentence ("This decision failed when it was approved. It cannot be approved again before the next reset." or "This decision could not be made ready. It cannot be approved before the next reset."), no option chosen, no rows link and no Approve
**And** a settled decision shows read-only from its copy: no radios, no rows link, no Approve, the chosen block with a success border and a "Chosen" pill, and under the title "Approved by {who}: {option name}." beside the "Approved" field over its date and time
**And** these read-only, chosen and failed states belong to this epic's `decision-detail` and `option-block`, so Epic 17 opens a settled decision from a log entry with no edit to them

**Given** the decision view is open
**When** the state version moves
**Then** the shell's refetch reloads it in place with no message and without moving focus or scroll, turning it read-only or failed as the answer says
**And** when the decision has left the list, the home view opens with banner 3 "That page is not available now. This is the decision list."

**Given** the status call says changes are stopped
**When** a decision is open
**Then** it reads as before with no Approve in any option and nothing in Approve's place

**Given** a decision view is opened
**When** the guide frame (Epic 4) listens for step events
**Then** this view reports "decision open" through the guide frame, so that Epic 19 adds guide files only

**Given** tier 1 component tests and browser tests with fixtures
**When** they run in light and dark
**Then** every state above is covered, assumption notes are adjacent to their lines in DOM order, and no number or date is formatted on the screen

### Story 11.3: Open the rows behind a main number in place

As Sam,
I want to open the rows behind a decision's or a job's main number where I am reading,
So that I can see that the rows add up to the figure the screen states.

**Requirements:** FR-7; NFR-6; UX-DR25, UX-DR36, UX-DR92, UX-DR120, UX-DR123, UX-DR130, UX-DR142

**Acceptance Criteria:**

**Given** an open decision or a job with a rows link
**When** Sam presses the `figure-link` (named by the API, for example "See the lines" or "See the lots")
**Then** `figure-rows` opens in place under the line that holds the link, pushing the rest down, and the link reads "Hide the lines"; pressing it again closes them
**And** "Loading…" or the failure notice with "Try again" are its in-place states, and several in-place blocks can be open at once

**Given** the rows answer
**When** the table renders
**Then** it is a real table with header cells, under the muted line "Data as of {date}", with the total row first in body-strong under a line-strong rule, money and counts right-aligned, every row shown with no paging and no control in a row
**And** a row's own note takes a row directly under it at the note column's width, and a row left out by rule stands last, outside the total, with a "Left out" pill after its first cell's words and its note under it

**Given** a share in the answer
**When** it renders
**Then** its two counts stand side by side in the figure token, each under its label, and it has no link of its own

**Given** a decision whose answer has the week-by-week block
**When** it renders
**Then** a second figure-link, "See supply against need by week", opens the week-by-week table as a block of its own (used with build step 3; this story renders it from fixtures only)

**Given** a shipment row
**When** it shows an estimated arrival, "longer than any delivery on record" or "chased" with a date and time
**Then** the words come from the API unchanged, and `figure-rows` renders the row's clock-time field (such as the chased mark's time) through the shell's one clock helper, so the step 3 epics edit no file of this epic

**Given** tier 1 component tests and browser tests with fixtures
**When** they run
**Then** they cover closed, open, loading and failed, the left-out row and the two counts, and the page scrolls as one with no nested scroll region

### Story 11.4: Approve with a large-amount step, progress and a plain result

As Sam,
I want Approve to ask first at a large amount, show progress at once, and then show the result with what changed,
So that I never wonder whether my press worked, and a wrong press of a large amount has one guard.

**Requirements:** FR-8 (screen), FR-9 (dialog), FR-10, FR-11 (marks, refusal); NFR-7; AR-52, AR-53, AR-81, AR-82; UX-DR27, UX-DR28, UX-DR29, UX-DR30, UX-DR31, UX-DR32, UX-DR33, UX-DR34, UX-DR90, UX-DR91, UX-DR119, UX-DR122, UX-DR124, UX-DR132, UX-DR134, UX-DR148

**Acceptance Criteria:**

**Given** a selected option whose answer says "asks first"
**When** Sam presses Approve
**Then** `large-amount-step` opens as a native `<dialog>` over the scrim: the option's pills and name in title, the amount in figure-lg, "Amounts of $10,000.00 or more ask first.", then large "Go back" and the agree button with the API's label, for example "Agree to cancel 172 lines worth $343,457.50" [AMENDED 2026-12-16, Story 30.18, newcomer finding B2]
**And** focus moves into the dialog and back to Approve on close, a click outside does nothing, nothing opens over it, and the shell's refetch waits while it is open

**Given** the large-amount step is open
**When** Sam presses "Go back" or Escape
**Then** it closes and no call is made, so nothing changes and nothing is logged

**Given** an option without "asks first", a leave-as-is option, or the agree button pressed
**When** the Approve call is sent with the option's id and the amount shown
**Then** a `progress-line` replaces Approve within 1 s with the API's words ("Canceling 172 purchase order lines…", or "Recording your choice…" for leave-as-is), changes once after 10 s to "Still working. This can take up to a minute.", and cannot be pressed twice [AMENDED 2026-12-16, Story 30.18, newcomer finding B7]
**And** the back-link still works, and the action goes on

**Given** the answer is applied
**When** it arrives
**Then** the home view returns by itself at the top with the success `result-notice` above `decision-count` (lead "Done" or "Recorded", the API's sentence, the link "See it in the decision log"), the row is gone, and the count changes without a reload
**And** the notice is announced without taking focus and stays until the next action, a reset or a reload

**Given** the changed-figure mark this epic owns
**When** an answer to Sam's own action lists moved figures
**Then** this epic's one screen-wide record of the figures Sam's own action moved holds them, and from it `decision-count` and each moved KPI figure (by setting the `kpi-tile` "changed" input of Epic 4, with no edit to Epic 4's files) get the highlight fill fading over 2 s and a "Changed" pill that stays until the next action or 10 s, whichever is later
**And** the record sets the mark on any view that shows a moved figure, so any later action's answer (a Confirm, a minimum-days change) is marked through it with no record of its own
**And** under reduced motion only the pill shows; figures moved by someone else's action and figures inside a notice are never marked

**Given** the answer is failed
**When** it arrives
**Then** the failure notice stands where Approve was, Approve does not come back, and on the next load the decision shows as failed

**Given** no answer arrives
**When** the call times out or the connection drops
**Then** the failure notice adds "The decision log shows whether your action was applied." and the link "Open the decision log", and "Try again" reloads the view and never repeats the Approve

**Given** the answer is refused
**When** it arrives
**Then** the home view reloads with the refusal message "Not applied. Something changed before your press arrived, so your press changed nothing. This screen is up to date now." above `decision-count`

**Given** the guide frame's step events
**When** Approve is pressed and when its answer arrives applied
**Then** this flow reports "Approve pressed" and "Approve applied" through Epic 4's guide frame, with the result's title and its first figure before and after, which the guide keeps for its finish

**Given** tier 1 component tests and browser tests with the API answered from fixtures
**When** they run
**Then** they cover asks first, went back, in progress, 10 seconds, done, recorded, failed, no answer and refused, and no screen code compares or formats an amount
- DW-337: The opened decision scrolls the page sideways at 320 px (page 453 px wide): option blocks, the deadline field and the 348 px note column do not reflow (ledger; routed by harvest 2026-12-06)

### Story 11.5: Show jobs, the pack-first list and the storm warning in "To do and watch"

As Sam,
I want the jobs, the pack-first list and the warnings in their own strip below the decision list,
So that the list holds only real choices and I still see the work to do and the conditions to watch.

**Requirements:** FR-18, FR-22 (its place in the strip); NFR-3; AR-54, AR-85; UX-DR38 (slot), UX-DR69, UX-DR70, UX-DR71 (closed, open, left out, failed), UX-DR73, UX-DR74, UX-DR75, UX-DR117, UX-DR118, UX-DR136, UX-DR149

**Acceptance Criteria:**

**Given** a screen area folder under `web/src/app/` for the strip, filling its home-view slot, with fixtures from the contract
**When** the home view loads
**Then** the section title "To do and watch" and one container sit below the decision list, never beside it, with the rows in the API's order
**And** the strip is always present: if its call fails, the failure notice stands inside the container and the title stays

**Given** a job in the must-ship fixture
**When** its `job-row` renders closed
**Then** line one holds the "Job" pill, the title "Remove expired stock" and the figures "7 lots · 3,325 units · $19,302.50"; the action line holds the muted "1 packaging lot is left out." then "See the lots" on the left and Confirm (button-secondary-action) on the right
**And** pressing the row or its link opens `figure-rows` in place under the action line, with no container of its own

**Given** the pack-first list
**When** its row renders
**Then** it is drawn as a job-row with the "List" pill, the title "Pack these lots first this week", the figures "5 lots · 4,457 units · $28,178.00", "This week's need is expected to use 308 of these units." and "See the lots", with no Confirm and nothing in its place
**And** with no lot to pack it reads "0 lots", stays, and hides the sentence

**Given** the storm warning from the recorded sample
**When** its `warning-row` renders
**Then** the first column holds the "Warning" pill with a triangle and a "recorded" pill under it; the title reads "Storm warning: high humidity for {n} hours, up to {value}%."; then the "Starts" field, the muted "Recorded sample" field with its date and time; and in the note column "The forecast is for outdoor air. The data has no reading from inside the warehouse."
**And** it has no button and no chevron, and never says "today", "tomorrow" or "now"
**And** a live warning shows above the recorded one with the "Weather source" field, and appears and leaves with the shell's refetch

**Given** a warning whose answer carries the optional soft goods block
**When** it renders
**Then** "16,823 units of Cookies and Candy worth $91,446.00 are exposed." and "Cookies: 12,783 units, $67,451.00. Candy: 4,040 units, $23,995.00." stand after "Starts", so that build step `soft-goods` adds no file under `web/`; without the block nothing stands in its place

**Given** a failed job or a failed warning in the fixtures
**When** it renders
**Then** a job shows the "Failed" pill in Confirm's place and its one sentence in place of the link, and does not open; a warning shows the "Failed" pill under its other pills and "This warning could not be made ready." under its title, keeping its start, source and note

**Given** the guide names a job
**When** the guide's state names its uid
**Then** the job-row's marker slot shows the "Next step" pill after the kind pill

**Given** the guide frame's step events
**When** a job's rows are opened
**Then** this area reports "job rows opened" through Epic 4's guide frame

**Given** tier 1 component tests and browser tests with fixtures
**When** they run in light and dark
**Then** they cover each row's states above, and a strip with no live humid period shows no placeholder
- DW-339: `ocu-figure-rows` cannot yet serve a job row unchanged: pressing the row cannot open it, its bordered container is always drawn, and its table sits under its link rather than under the whole action line (ledger; routed by cr 2026-12-06)

### Story 11.6: Confirm a job in its row, with progress and its result

As Sam,
I want to confirm a job from its row, agreeing first to a large amount, and see the result in the row,
So that I can finish a piece of work in one place and see what it changed.

**Requirements:** FR-9 (dialog), FR-10, FR-11, FR-18; UX-DR31, UX-DR33, UX-DR34, UX-DR71, UX-DR72, UX-DR116, UX-DR119, UX-DR132

**Acceptance Criteria:**

**Given** an open job whose answer says "asks first"
**When** Sam presses Confirm, with its rows open or closed
**Then** `large-amount-step` opens with the "Job" pill, the job's title, the amount and the agree label from the API, "Agree to remove $19,302.50", and "Go back" or Escape closes it with no call

**Given** the Confirm call is sent with the job's uid and the amount shown
**When** it is in progress
**Then** a `progress-line` fills the whole action line within 1 s with the API's words ("Removing 7 lots…"), and changes once after 10 s

**Given** the answer is applied and the job's condition still holds
**When** it arrives
**Then** the success notice stands in the row above the restored action line ("Done. You confirmed "Remove expired stock". Expired stock: 5,091 units → 1,766 units."), a "confirmed" pill stands in Confirm's place, the row's figures read as the API now gives them, and the KPI figures the answer lists as moved get the changed-figure mark

**Given** the answer is applied and the job has left the strip
**When** the strip reloads
**Then** the notice stands alone in the place the row had until the next action starts

**Given** the answer is failed, refused or missing
**When** it arrives
**Then** a failure shows the failure notice in the row and the "Failed" pill in Confirm's place; a refusal shows the refusal message in the row with the row as it now stands (or alone in the row's place if the job left); no answer adds the decision-log pointer; and Confirm never comes back after a failure

**Given** the status call says changes are stopped
**When** the strip renders
**Then** no job has Confirm and nothing stands in its place, and rows still open and read

**Given** the guide frame's step events
**When** Confirm is pressed and when its answer arrives applied
**Then** this area reports "Confirm pressed" (with whether the job's rows were open) and "Confirm applied" through Epic 4's guide frame, with the job's title and its first figure before and after

**Given** tier 1 component tests and browser tests with fixtures
**When** they run
**Then** they cover asks first, went back, in progress, done, confirmed, left the strip, failed, refused, no answer and changes stopped
- DW-345: A press in flight is not visible to the other actions: an action started during an Approve moves `ChangedFigures.epoch` and the Approve answer is dropped with no notice, mark or guide event; plan how Confirm and Approve exclude each other (ledger; routed by cr 2026-12-06)

## Epic 12: The "stop buying" decision

Sam cancels, defers or keeps the purchase order lines for parts already covered, and sees the value on order for covered parts fall from $415,894.50 to $72,437.00.

Story 12.3 moved to Epic 17 after 17.3 (U-155, 2026-12-09).

### Story 12.0: Epics 10, 11 and 20 Deferred Cleanup

Epic 12's start-of-epic triage for the dispatch batch of Epics 12 to 15 (retrospectives `epic-10-retro-2026-12-07.md` action items A-2 to A-5, `epic-20-retro-2026-12-07.md` A-2, and `epic-11-retro-2026-12-06.md`; the ledger; owner answer U-131, routed by the orchestrator under its Flow grant of 2026-12-08): the press deadline in the worst case, the executor's put-back of the failing row, the reconcile's carried-over kind, warning rate and workflow-status issues, the feed-health count when the bridge fails, the press record's lengths, and the untested failure branches of Approve and Confirm. The CI checks and the web spec split are Story 12.3; the press record lengths and the Approve and Confirm failure branches are Story 12.4.

As a developer building OcuDocket,
I want the Approve, Confirm and reconcile paths made safe in their worst cases before the first real kind is pressed,
So that stop buying's 172-line cancel meets a press that answers inside its deadline and an executor that puts back every row it changed.

**Requirements:** AD-7, AD-9, AD-10, AD-11, AD-21, AD-22; retrospective action items E10 A-2 (F-2, F-3, F-16), E10 A-3 (F-4), E10 A-4 (F-7), E10 A-5 (F-8 to F-12), E20 A-2 (F-3, F-7); owner answer U-131; orchestrator Flow grant 2026-12-08 (`src/OcuDocket/Flow/{Reconcile,Action,Executor,Lists,Recompute,Feed}.cls`)

**Acceptance Criteria:**

**Given** an Approve queued behind a reconcile that uses its whole budget and a product call that runs to its timeout
**When** the press runs
**Then** it answers inside the 45 s press deadline (50 s since Story 33.6 [AMENDED 2026-12-13, Story 33.6, Planner ruling under delegation: DW-676]): `Action.ActionWithin` is part of the press-deadline pin, the worst case is measured on a throwaway stack, and the sum is brought under the deadline (move `AwaitAction` out of the change item's job, shorten `ActionWithin`, or amend the spine row "Reconcile bounds" to the measured sum), with a test that forces the case (E10 A-2, F-2, F-16; owner answer U-131)
- DW-440: the press deadline holds in the worst case (reconcile budget + 30 s product call + 20 s ActionWithin can reach 58 s against 45 s): ActionWithin in the pin, a measured Approve behind a reconcile, the fix, a forcing test (ledger; routed by orchestrator 2026-12-08, Flow grant, owner answer U-131)

**Given** a data API call that the product commits and then answers with an error
**When** the executor puts the plan back
**Then** it re-reads row k and puts it back when it differs from its journaled before-state, then puts back rows k-1 to 1 as before, and every row reads back as before the plan (a tier 2 fixture whose call writes and then errors) (E10 A-3, F-4; owner answer U-131)
- DW-441: the executor re-reads row k after a failed call and puts it back when it differs from its journaled before-state, with a tier 2 fixture that writes then errors (ledger; routed by orchestrator 2026-12-08, Flow grant, owner answer U-131)

**Given** a reconcile whose budget cuts a kind inside `StartAnalyses`
**When** the next reconcile runs
**Then** that kind is its first kind (`ReconcileKind` returns the cut), and `Recompute.Apply` answers a real `queued` output when it queues a reconcile, each with a test (E10 A-2, F-3)

**Given** a kind that fails in the reconcile the install queues
**When** the installer's own Reconcile command runs within 600 s
**Then** it answers the error: the per-kind warning rate limit starts only once `SavedCopy.IsReady()`, and the spine Conventions row "Reconcile bounds" says so
- DW-436: The reconcile's warning rate can hide the installer's own Reconcile error inside its first 600 s: rate-limit only once SavedCopy.IsReady(), and amend the spine row 'Reconcile bounds' (Fix Pack sized) (ledger; routed by merge_gate 2026-12-08; moved from Story 12.1 by the Epic 12 lead 2026-12-08: same file as DW-440)

**Given** a decision issue the product has moved to a workflow status
**When** the record behind it has ended and the timer checks for issues to close
**Then** `CloseDue` queues it like an open issue, with a test [AMENDED 2026-12-08, Story 12.0, lead ruling: met by Story 10.7 for the one workflow status the product closes (`Issues.WaitsOnWorkflow`), pinned by `CandidateReconcileTest`; the statuses the product refuses to close stay unqueued, by that test]
- DW-216: CloseDue signals only for issues whose status is open; an issue moved to a workflow status is never queued by the timer (ledger; routed by x0 2026-12-08)

**Given** a feed command whose `Recompute.Apply` bridge call fails
**When** the feed-health cube is read
**Then** the command's events still count (the own cubes are built before the bridge result decides, or the health cube is built from `Feed.Run`), with a failing-bridge test; Epic 20's `Product.FeedRetention.Prune` call and `PruneForecasts` in `Feed.cls` stay (E20 A-2, F-3, F-7)
- DW-442: Feed health: a feed command's events do not count in the feed-health cube when Recompute.Apply's bridge call fails (ledger; routed by x0 2026-12-08)

**Given** the press record lengths (E10 A-4, F-7) and the failure branches of Approve and Confirm (E10 A-5, F-8 to F-12)
**When** Story 12.0 was planned
**Then** both moved to Story 12.4 [AMENDED 2026-12-08, Story 12.0, lead ruling (split, product default: smaller is better)]; the `Lists.Listed` guard moved to Story 12.3 (DW-443) because `Flow/Lists.cls` is Epic 14's (orchestrator, 2026-12-08)

### Story 12.1: Raise "stop buying" with its covered parts, options and notes

As Sam,
I want a decision that names the covered parts and the purchase order lines that can still be stopped, with cancel, defer and keep options,
So that I can stop paying for stock that is already expiring before it arrives.

**Requirements:** FR-14, FR-5, FR-6, FR-7, FR-4; AR-34, AR-36, AR-37, AR-68; AD-2, AD-4, AD-15, AD-21, AD-28; UX-DR67, UX-DR150

**Acceptance Criteria:**

**Given** a module `python/ocudocket/kinds/stop_buying.py` with `KIND = "stop-buying"` and `STEP = "2a"`, a catalog class, and a declaration class in `OcuDocket.Ops` reusing Epic 9's issue-raising KPI pattern
**When** `detect` runs on the supplied dataset as of December 11, 2026
**Then** it returns one candidate with the uid `stop-buying__all` while covered parts have purchase order lines that can still be stopped, using the engine's covered parts (Epic 9) and adding no engine function
**And** a line can still be stopped when nothing on its purchase order has shipped and its requested ship date is after the as-of date

**Given** that candidate (tier 1, figures from `expected/`)
**When** its facts are read
**Then** they name the ten covered parts, the 212 lines and $415,894.50 on order for them, and the 172 lines, 48,640 units and $343,457.50 that can still be stopped
**And** the title is "Stop buying parts that are already covered", the deadline is Sunday, December 13 (the earliest requested ship date among those lines), and the money at risk is $343,457.50

**Given** its options
**When** they are read
**Then** they are cancel those lines (recommended, with its reason computed with its numbers), defer them to the first day after the horizon (cautious), and keep everything (leave as is, no amount), with the amount of cancel and defer $343,457.50, so both ask first
**And** each states its effect with value on order for covered parts before and after ($415,894.50 → $72,437.00 for cancel and defer), and the recommended option's short form is "Cancel 172 purchase order lines"

**Given** the decision's notes
**When** they are read
**Then** assumption notes say that the cover rests on the demand forecast, that received goods carry no expiry date in the data, and that nothing in the data says an order can be canceled or deferred, or at what cost, each beside the fact it affects
**And** no option suggests a substitute part

**Given** the rows behind the main number
**When** they are read
**Then** they are the 172 purchase order lines with part, supplier and dates in plain names, the total row first adding up to $343,457.50, each row carrying the ids of cancel and defer

**Given** the Monday date
**When** the tier 1 test runs as of December 14
**Then** it gives 166 lines, 46,640 units and $329,175, leaving $86,719.50, from `expected/`

**Given** a fresh install with build step 2a switched on
**When** the tier 2 cross-route check reads the decision list
**Then** "stop buying" is listed first under "This week" with the figures above, and its `expected/` file is the only place a test reads them

**Given** `docs/readme/`
**When** this story adds the kind's file
**Then** it describes the decision, its rule and its figures for the supplied dataset in plain words, and the README check finds them equal to `expected/`
- DW-424: An issue KPI on a cube with no <listing> stops SC_MasterTask before it ends analyses (tracker #39): refuse it in IssueKpiDeclaration.Check, with a tier 2 test over every loaded issue KPI (ledger; routed by orchestrator 2026-12-07, tracker #39-#50 check)
- DW-436: moved to Story 12.0 by the Epic 12 lead, 2026-12-08 (same file as DW-440; the Flow grant covers both)

### Story 12.2: Cancel or defer the lines that can still be stopped

As Sam,
I want approving cancel or defer to take those lines off order, or move them past the horizon, all or nothing,
So that the value on order for covered parts falls by the amount I agreed to.

**Requirements:** FR-14, FR-8, FR-10, FR-12; NFR-10, NFR-11; AR-42, AR-43, AR-44; AD-9, AD-11, AD-22

**Acceptance Criteria:**

**Given** the cancel option
**When** `plan` runs
**Then** it returns one set row per line, setting the line's status to `Cancelled`, the change the data API test of PRD addendum section 8 proved

**Given** the defer option
**When** `plan` runs
**Then** it returns set rows that move the lines' requested ship and delivery dates to the first day after the horizon, on whichever rows carry those dates, as the data API test proved, so they no longer count as on order within the horizon
**And** the defer is read line by line: the engine's on-order value (`python/ocudocket/engine/deliveries.py` `on_order`) reads each order line's own requested date where it has one, so a deferred line leaves the value on order for covered parts while the order's other lines stay [AMENDED 2026-12-08, Story 12.1 plan, orchestrator ruling: Epic 9 retro A-2 (c) moved from Story 12.1; grant for `engine/deliveries.py` and the order-line date columns in both readers after Epic 14 merges]

**Given** the keep option
**When** it is approved
**Then** `plan` returns no rows, and the decision is settled and logged

**Given** a tier 2 test that applies each plan through the executor and forces a failure partway
**When** the put-back finishes
**Then** every line reads back as before through the data API

**Given** a tier 3 test on a fresh list
**When** cancel is approved with its amount through the issue flow
**Then** the answer says "Done. You canceled 172 purchase order lines. Value on order for covered parts: $415,894.50 → $72,437.00." followed by the remaining-decisions sentence, the log entry keeps the same effect, the product's issue is closed as decided, and the decision does not come back before a reset

**Given** "stop buying" has been canceled
**When** the task checks (Epics 5 to 8) are read
**Then** every checked figure is as it was and still reads "Matches the README"

**Given** a reset after the Approve
**When** the list is read
**Then** "stop buying" is open again with its fresh figures and the lines are on order again

**Given** Approve and Confirm after their apply, once Epic 13 has merged
**When** `CandidateWriter.RecordSettled` (Approve) or `RecordConfirmed` (Confirm) fails
**Then** each command ends as the spine says, with a test in each, through a one-line test seam in `Flow/Approve.cls` and one in `Flow/Confirm.cls` [AMENDED 2026-12-08, moved from Story 12.4 by orchestrator ruling (E10 A-5); the seam is granted after Epic 13 merges]
- DW-485: the 4-line effect cap counts lines only; press a 4-line effect at the maxima through Decisions.Pressed, or add a text-length rule in items.py (not _Check.rows) (ledger; routed by harvest 2026-12-08, Story 12.4)
- DW-478: Approve.cls's class doc still describes the oldest-pending press match after Story 12.4's DW-412 (b) (Analysis.Decided names the press id); fix it with the granted one-line seam (ledger; routed by runner 2026-12-09, after Epic 13 merged)
- DW-514: setting a two-price part aside (Story 12.7) can make another part's line on the same order stoppable (measured 2026-12-11: PART005 -> a PART007 line, PART008 -> a PART009 line); keep every other part's figures unchanged, e.g. read the order's own status (Open) in kinds/stop_buying.py; an Epic 12 merge-condition residual of DW-494 (ledger; routed by cr 2026-12-09)

### Story 12.4: Epics 10 and 20 deferred cleanup, part 2: the press record lengths and the failure branches of Approve and Confirm

Split from Story 12.0 by its plan, ruled by the Epic 12 lead (product default: smaller is better). Planned right after Story 12.1 and before Story 12.2, so the first real kind is pressed with the length cap in place. Edits `Flow/Action.cls` under the Flow grant of 2026-12-08 (a split child of Story 12.0); `Flow/Lists.cls` is Epic 14's, so the `Lists.Listed` guard is Story 12.3's. In `python/ocudocket/items.py`, `_Check.rows` is Story 13.1's: change other functions only.

As a developer building OcuDocket,
I want the press record to hold the largest effect a decision kind can produce, and every failure branch of Approve and Confirm tested,
So that stop buying's 172-line cancel is recorded whole and a failure after the apply ends the way the spine says.

**Requirements:** AD-9, AD-10, AD-11, AD-22; retrospective action items E10 A-4 (F-7), E10 A-5 (F-8, F-9, F-11, F-12)

**Acceptance Criteria:**

**Given** the largest served effect, sentence and moved list a decision kind of Epics 12 to 15 can produce (stop buying's 172-line cancel worked from Stories 12.1 and 12.2; the others worked from their stories' figures, labelled as inference)
**When** a press record keeps them
**Then** the served effect is capped in `python/ocudocket/items.py` at a length the press record holds, with a test at the limit and one over it, and the Store press record's storage is unchanged (E10 A-4, F-7)

**Given** Approve and Confirm after their apply
**When** `Log`, `RecordSettled` or `RecordConfirmed`, or `Fill` fails, the executor answers `refused`, or `AwaitAction` takes either degraded branch
**Then** each case has a test in both commands (except the failed `RecordSettled` / `RecordConfirmed` write, moved to Story 12.2 [AMENDED 2026-12-08, Story 12.4, orchestrator ruling: needs a one-line seam in `Flow/Approve.cls` and `Flow/Confirm.cls` after Epic 13 merges]); `Action.Failed` strips the coded-error marker as `KindError` does; the sign of option and job amounts is the same in `items.MONEY` and `Area.AmountShownOf`; and `Product.Analysis.Report`'s status poll runs inside a Try (E10 A-5, F-8, F-9, F-11, F-12)

**Given** a press record looked up by `Flow/Action.cls` `PressOf` or `Store/Press.cls` `Pending`
**When** two records could match
**Then** `Product/Analysis.cls` `Decided` names the press: it finds the `CompleteCall` whose `Target` is a press record `Pending` accepts for that command and uid (selected by pending state, never by a message or row ID; more than one candidate refuses `not-open`) and puts that press id on the command; `PressOf` then matches by id, as Confirm does, with a test that forces the wrong match today [AMENDED 2026-12-08, Story 12.4, orchestrator ruling (DW-412 b); supersedes Story 10.5's ruling 2] [AMENDED 2026-12-08, orchestrator ruling: DW-412 moved from Story 16.3; `Store/Press.cls` added to the grant]
- DW-412: match a press record by its PressId as Confirm does, in Action.PressOf and Store.Press.Pending, with a forcing test (ledger; routed by orchestrator 2026-12-08, moved from Story 16.3)

**Given** every test that times a deadline or a bound with the whole-second clock (`Press.Seconds()`, `$Horolog` seconds, or a difference of `Clock.Now` readings) under `src/OcuDocket/Test/**`, `ci/tier2/*` and `ci/tier3/*`
**When** this story ends
**Then** each one measures with `OcuDocket.Core.Clock.Ticks()` (AD-3 as amended 2026-12-08), starting with `ChangesTest` (from line 564), whose two hosted failures (run 48119192669) are diagnosed first and the cause recorded in the spec; the spec lists every test changed; a test class another open epic holds is escalated, not edited; and the `humidity-task.test.sh` hosted failure (a recorded storm warning left `failed`) is shown to be a cascade from `ChangesTest` or `ExecutorTest`, or filed as its own ledger entry owned by `burndown` [AMENDED 2026-12-08, orchestrator ruling (Planner): condition of Epic 14's merge]
- DW-479: hosted tier 2 run 48119192669 failed ChangesTest (2 methods) and humidity-task.test.sh; diagnose, move whole-second deadline timings to Core.Clock.Ticks across the tests, and file humidity-task on its own if it is no cascade (ledger; routed by orchestrator 2026-12-08)

### Story 12.5: Fix the hosted tier 2 red: the executor's 172-row run inside its 5 s budget

The feature branch's only red (hosted run 13, run 47984513045, at 75e6eadd): `OcuDocket.Test.Flow.ExecutorTest:Test172SetsAreAppliedAndPutBackEachWithinTheBudget` failed at `ExecutorTest.cls:555` ("5 clock seconds, under 5"), inherited from Epic 10's Story 10.1. An orchestrator lane reproduced it with the IRIS container capped at 0.6 to 0.75 CPU. The cause is timing: about 686 HTTP calls per failed run, measured on a whole-second clock that reads d for any true time between d-1 and d+1 (diagnosis: `.worktrees/.coordination/run13-diagnosis.md`, outside the repository). Routed by the orchestrator, Planner's ruling under the owner's delegation, 2026-12-08; planned right after Story 12.0 (it edits the executor Story 12.0 changes). Grant (orchestrator, 2026-12-08, until Epic 12 merges): `Flow/Press.cls`, `Product/Client.cls`, `ci/clock.py`, `ci/tier.sh` and the tier2 job of `.github/workflows/ci.yml`, besides Story 12.0's Flow grant for `Flow/Executor.cls`.

As a developer building OcuDocket,
I want the executor's 172-row run measured honestly and made cheaper, and a tier 2 failure readable from the CI log,
So that the feature branch goes green without raising the 5 s bound Story 10.1 fixed, and the next red names its failing method.

**Requirements:** AD-3, AD-11, AD-22; Story 10.1's 5 s bound (kept); Planner ruling 2026-12-08 (run 13)

**Acceptance Criteria:**

**Given** the 172-row set plan applied, and in a second run put back after a forced failure on the last row
**When** each run's time is read
**Then** it is read through a sub-second elapsed reading added to the sanctioned clock seam (`Flow/Press.cls`, allowed by `ci/clock.py`), and each run's elapsed time is under 5.0 s; the 5 s bound is unchanged

**Given** a plan whose rows each name an object and uid
**When** the executor writes a row
**Then** it uses the record its reference check already fetched as the row's journaled before-state, and re-reads only when an earlier row of the same plan touched that uid (`TenPlan` sets `l1` twice), with a test for that case; optionally one `%Net.HttpRequest` is kept alive across a run in `Product/Client.cls`

**Given** the stack's IRIS container capped with `docker update --cpus 0.6`
**When** `ExecutorTest` runs repeatedly (no retries)
**Then** it passes every time, and the spec records the readings

**Given** a tier 2 run with a failing method
**When** `ci/tier.sh` ends
**Then** it prints each failed method with its assertion text, from `%UnitTest_Result` TestMethod and TestAssert; the tier2 job of `.github/workflows/ci.yml` uploads the unit-test result or the runner's log as an artifact on failure; and its `timeout-minutes` is 45, with the hosted figure (1661 s, run 13) in the comment

**Given** this story's end
**When** the lead runs tier 2 locally on the merged tree
**Then** the result is recorded for the orchestrator; no `ci-check/` branch is pushed (whether a hosted run proves the fix is a later decision)
- DW-458: Hosted run 13 tier 2 red: ExecutorTest:Test172SetsAreAppliedAndPutBackEachWithinTheBudget read 5 clock seconds against its 5 s bound (ledger; routed by orchestrator 2026-12-08, run 47984513045)
- DW-459: Action.PressedSeconds repeats Press.Seconds' instant-to-seconds conversion: unify it with the sub-second reading in Press.cls (ledger; routed by harvest 2026-12-08, Story 12.0)

### Story 12.6: Fix forward the integrated tier 2 red: Epic 13's ShippingRulePlanTest on Epic 12's Approve

The integrated tree's only tier 2 red (local `bash ci/tier.sh 2` at Story 12.1's finalize, 2026-12-09): `OcuDocket.Test.Flow.ShippingRulePlanTest` (Epic 13) fails, and `OcuDocket.Test.Ops.AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted` fails after it in the same run. First red: the integrate-forward of Epic 13 (83584053). Cause, as far as measured: the test's generated command (`XData CommandSource`) overrides `AwaitAction` as a `ClassMethod`, which Story 12.0 made an instance `Method` (ERROR #5477, the class does not compile); with that one word fixed (tree 35669e61, HEAD 330a7e0e without Story 12.1) the class compiles and still fails 24 asserts, `TestAReloadThatFailsIsLoggedAndTheRecomputeAndReconcileStillRun` among them; `AfterInstallTest` passes alone. Fix-forward story, one per root cause (runner ruling, veto item, 2026-12-09). Footprint extension: `src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls` (Epic 13 merged; not contended); any change to Epic 12's own Flow code stays inside the Flow grant Story 12.0 used.

As a developer building OcuDocket,
I want Epic 13's shipping rule tests to run on Epic 12's Approve as they ran on the feature branch,
So that Epic 12 merges on a green tier 2 and no later run inherits the red.

**Requirements:** AD-9, AD-11, AD-22; Story 12.0's AwaitAction (kept); Epic 13's ShippingRulePlanTest intent (kept)

**Acceptance Criteria:**

**Given** the integrated tree
**When** `OcuDocket.Test.Flow.ShippingRulePlanTest` runs on a fresh stack, forward and reversed with its neighbors
**Then** it compiles (its command overrides `AwaitAction` with the signature `Flow/Action.cls` now has) and every one of its methods passes, each failure's cause named in the spec and fixed where it lies (the test's seam or Epic 12's code), without weakening any assertion of Epic 13 or Story 12.0

**Given** a `ShippingRulePlanTest` method that fails or aborts partway
**When** the class ends
**Then** the dataset setting and every other global it changed are as they were before it, so a class that runs after it (`AfterInstallTest`) is not disturbed

**Given** this story's end
**When** the lead runs `bash ci/tier.sh 2` on the story's tree
**Then** it ends with 0 failed methods and every script rc=0

### Story 12.7: Keep the step 2a recompute going when a part has two unit prices

Split from Story 12.2 by the runner (orchestrator ruling 2026-12-09: DW-494 is an Epic 12 merge condition and the critical path; a split is decide). The owner's condition (U-149, from Epic 13's retrospective F-3): `stock.unit_prices` raises when one part has two unit prices (or a lot has no price), and `plugins.detect` does not isolate it, so one bad part stops every kind at step 2a. Grant (orchestrator, 2026-12-09, F-13 checked, uncontended): `python/ocudocket/engine/stock.py` and `python/ocudocket/engine/plugins.py`.

As Sam,
I want one part with two unit prices to be named and skipped, not to stop every decision,
So that the other decisions of step 2a are still raised.

**Requirements:** AD-4, AD-9; owner condition U-149 (F-3)

**Acceptance Criteria:**

**Given** the supplied tables plus one purchase order or stock line of one part at a second unit price
**When** the step 2a recompute runs
**Then** every kind and job still runs and raises what it raised before for the other parts, and the part with two prices is named (in the recompute's result or log), not silently dropped; a tier 1 test over the supplied tables plus that one line pins it

**Given** a lot with no price
**When** the step 2a recompute runs
**Then** the same holds: the part is named and the recompute goes on

**Given** the one-price rule this story relies on
**When** Story 24.2 (the second dataset) is planned
**Then** the rule (each part has one unit price in a dataset) is stated for it, as a note the orchestrator routes to Story 24.2, never an edit of Epic 24's block
- DW-494: Step 2a recompute stops every kind when one part has two unit prices (or a lot has no price); owner (U-149): name the part and go on; pin with a tier 1 test over the supplied tables plus one line at a second price; tell Story 24.2 the one-price rule (ledger; routed by orchestrator 2026-12-09, moved to Story 12.7 by the split)

### Story 12.8: Epic 12 burn-down

The burn-down gate's charter (Rule 17): the Epic 12 ledger entries a story can close now. DW-509 has two occurrences, so the gate charters this story. The test helpers that Stories 12.6 and 12.2 copied get one home in new test classes of this epic (not in Epic 16's files), and the not-listed diagnostic prints what it needs.

As the team,
I want each copied test helper to live in one place and a not-listed failure to say why,
So that a fix to a helper reaches every class that uses it and a red run can be diagnosed from its log.

**Requirements:** Rule 2 (extend, don't copy); AD-22 (hermetic tests)

**Acceptance Criteria:**

**Given** the copied helpers
**When** this story ends
**Then** each exists once, in a new test class of this epic, used by every class that copied it; no file Epic 16 also edits is changed; every class keeps its `Test` count and assertions and passes on a fresh stack in either order, and tier 2 stays green
- DW-509: PackFirstListTest.QuietReal and StopBuyingPlanTest.QuietOther copy the withdrawn-record shell of CandidateKpiFixture.QuietKinds: one fixture method that quiets a real kind by uid and kind, in a new class (ledger; routed by burndown 2026-12-09)
- DW-518: StopBuyingPlanTest copies ShippingRulePlanTest's Press, Approve and PlanOf verbatim: one shared helper both use (ledger; routed by burndown 2026-12-09)
- DW-481: when a recorded storm warning is not listed, IssueKpiFixture.NotListed prints the record's cause, issue status and latest analysis, so a hosted red can be diagnosed from its log (ledger; routed by burndown 2026-12-09)

## Epic 13: The shipping rule decision

Sam keeps the 3-week rule or relaxes it to 14, 7 or 0 days, seeing what each saves and the shelf life it leaves stores.

### Story 13.1: Raise the shipping rule decision with what each minimum days saves

As Sam,
I want a decision that shows the stock expiring within the current minimum days and what 14, 7 or 0 days would save, with the shelf life each leaves stores,
So that I can weigh relaxing the 3-week rule against the stock it saves.

**Requirements:** FR-13, FR-5, FR-6, FR-7, FR-4; AR-34, AR-36, AR-68; AD-2, AD-4, AD-21, AD-28; UX-DR67, UX-DR92, UX-DR150

**Acceptance Criteria:**

**Given** a module `python/ocudocket/kinds/shipping_rule.py` with `KIND = "shipping-rule"` and `STEP = "2a"`, a catalog class and a declaration class reusing Epic 9's pattern
**When** `detect` runs on the supplied dataset as of December 11, 2026 with the minimum days at 21
**Then** it returns the candidate `shipping-rule__all` while stock will expire unused by the horizon and a lower minimum days would save some, using the engine functions of Epics 2 and 9 and adding none

**Given** that candidate (tier 1, figures from `expected/`)
**When** its facts are read
**Then** it shows 54 lots holding 64,569 units, 52.6% of stock on hand, not expired but expiring within the current minimum days
**And** it says that expired stock is not in this figure and is shown separately, and that counting both the share is 56.7% ((5,091 + 64,569) / 122,783), with both counts from `expected/` [AMENDED 2026-12-03, Story 13.1, owner instruction U-41]
**And** the title is "Keep or relax the 3-week shipping rule", the deadline is Saturday, December 12 (the first day after the as-of date on which a lot leaves shippable stock), and the money at risk is $96,135.00, the value a minimum days of 0 would save [AMENDED 2026-12-08, Story 13.1, U-134 condition: the engine's figures as the screen shows them; was "$96,134.00"]

**Given** its options
**When** they are read
**Then** keep the current minimum days (21) is recommended, cautious and leave-as-is at once, with no amount, its reason computed with its numbers, and its short form "Keep the 3-week rule"
**And** 14 days saves 5,906 units worth $31,661.00 and leaves stores 10 days; 7 days saves 11,689 units, $61,855.00 and leaves 3 days; 0 days ("pack until expiry") saves 18,129 units, $96,135.00 and leaves none, each in the same order and words so they compare line by line [AMENDED 2026-12-08, Story 13.1, U-134 condition: the engine's figures as the screen shows them; was "$31,660.00" and "$96,134.00"]
**And** each lower option's amount is what it saves, so each asks first, with the agree label "Agree to 14 days: saves $31,661.00" and likewise [AMENDED 2026-12-08, Story 13.1, U-134 condition: the engine's figures as the screen shows them; was "Agree to 14 days: saves $31,660.00"]

**Given** its notes
**When** they are read
**Then** assumption notes say that the savings rest on the demand forecast, that the contest states the 3-week rule as given, and that no minimum days saves the rest of the expiring stock ($477,062.00 as of December 11) [AMENDED 2026-12-08, Story 13.1, U-134 condition: the engine's figures as the screen shows them; was "$477,063.00"]

**Given** the rows behind its main number
**When** they are read
**Then** they are the lots the module names as its main number, with part, units, value and expiry date, total first

**Given** the Monday date
**When** the tier 1 test runs as of December 14
**Then** it gives 55 lots, 65,426 units, 53.3%, and 14 days saving 5,776 units and $31,636, from `expected/`

**Given** `docs/readme/`
**When** this story adds the kind's file
**Then** it describes the decision and its figures, and the README check finds them equal to `expected/`
- DW-281: Which value the product shows where the engine and the PRD differ by one dollar: saves at 14 and 0 days as of Dec 11 work to 31,661 and 96,135 against the PRD 31,660 and 96,134 (ledger; routed by merge_gate 2026-12-06)

**Given** the two savings the PRD states one dollar off the engine (DW-281) [AMENDED 2026-12-06, Story 13.1, owner condition U-100 under delegation]
**When** the README or the screen shows them
**Then** it is clear they are whole dollars, and a test checks that the expected files declare those savings names in `ROUNDED`

### Story 13.2: Apply the chosen minimum days, or keep the 3-week rule

As Sam,
I want approving a lower minimum days to change it for every figure that depends on it, and keeping the rule to change nothing,
So that the shipping rule I choose is the one every figure uses until I change it again.

**Requirements:** FR-13, FR-8, FR-10, FR-11, FR-12; NFR-10; AR-44, AR-60; AD-3, AD-11, AD-27; UX-DR91

**Acceptance Criteria:**

**Given** a lower option
**When** `plan` runs
**Then** it returns one set row on the `OcuSetting` record of the minimum days with the option's value, applied by the executor like any other plan

**Given** a tier 2 test that forces the set to fail
**When** the executor puts it back
**Then** the minimum days reads back as 21

**Given** a tier 3 test on a fresh list
**When** the 14-day option is approved with its amount
**Then** the command reloads the context before its recompute, the minimum days is 14 and stays 14 until changed again, and the rules core's shippable stock goes from 53,123 to 70,248 units (from `expected/`)
**And** where the pack-first list (Epic 15) and the eighth KPI (Epic 16) are loaded, they show their 14-day values in the same command, a check that reads the `expected/` files of loaded plug-ins only

**Given** the keep option
**When** it is approved
**Then** nothing changes, and the answer reads "Recorded. You kept the 3-week rule. Nothing was changed." followed by the remaining-decisions sentence

**Given** the decision was settled with 14 days
**When** the minimum days is later set back to 21 (through Settings or a test plan) and its condition holds again
**Then** the shipping rule decision does not come back before a reset

## Epic 14: The "remove expired stock" job

Sam confirms the removal of expired stock, with the packaging lot left out and explained.

### Story 14.1: List expired stock, leave the packaging lot out, and remove the rest on Confirm

As Sam,
I want a job that lists every lot of expired stock, leaves the packaging lot out with its note, and removes the rest when I confirm,
So that expired stock leaves stock on hand in one press, and a likely data error is not acted on.

**Requirements:** FR-19, FR-18, FR-7, FR-9, FR-10; NFR-10, NFR-11; AR-43, AR-54; AD-2, AD-11, AD-19, AD-21, AD-27, AD-28; UX-DR72

**Acceptance Criteria:**

**Given** a module `python/ocudocket/jobs/remove_expired_stock.py` with `KIND = "remove-expired-stock"` and `STEP = "2a"`, a catalog class and a declaration class reusing Epic 9's pattern
**When** `detect` runs on the supplied dataset as of December 11, 2026
**Then** it returns the job `remove-expired-stock__all` listing the 8 expired lots (5,091 units, $24,600.50), each with part, units, value and expiry date

**Given** the Gift Basket & Wrap Set lot (Packaging, 1,766 units, $5,298.00)
**When** the rows are read
**Then** it is marked left out, last and outside the total, with the note "Packaging with an expiry date may be a data error."
**And** the job's figures, its total row and its amount are 7 lots, 3,325 units, $19,302.50, so Confirm asks first with "Agree to remove $19,302.50", and the row's sentence is "1 packaging lot is left out."

**Given** `plan`
**When** it runs
**Then** it returns one row per lot Confirm removes and none for the packaging lot, using one of the two lot changes the data API test proved (quantity set to 0, or delete), which this story chooses and records

**Given** a tier 2 test that forces a failure partway
**When** the executor puts back
**Then** every lot reads back as before

**Given** a tier 3 test on a fresh list
**When** the job is confirmed with its amount
**Then** expired stock falls from 5,091 to 1,766 units, the answer reads "Done. You confirmed "Remove expired stock". Expired stock: 5,091 units → 1,766 units.", and the log entry reads "Confirmed: 7 lots" with that effect
**And** the job stays in the strip, confirmed, with no Confirm, listing the packaging lot with its note, its figures reading 0 lots, 0 units and $0.00, and a second Confirm is refused

**Given** the job has been confirmed
**When** task check 4 is read
**Then** the expired-stock row reads "Changed since the last reset", not "Differs from the README"

**Given** the Monday date
**When** the tier 1 test runs as of December 14
**Then** it lists 10 lots (7,691 units, $34,520.50) and removes 9 lots, 5,925 units, $29,222.50, from `expected/`

**Given** `docs/readme/`
**When** this story adds the job's file
**Then** it describes the job, the left-out packaging lot and its figures, and the README check finds them equal to `expected/`

## Epic 15: The pack-first list

Sam sees which lots to pack first this week, by the same rule as the next-expiring-lot API.

### Story 15.1: List the lots to pack first this week, by the next-expiring-lot rule

As Sam,
I want a list of the lots that leave shippable stock this week, in the order they leave it, with how much of them this week's need will use,
So that the team packs the stock that would otherwise be lost first.

**Requirements:** FR-20, FR-18, FR-7, FR-11; AR-34, AR-51, AR-54; AD-4, AD-19, AD-21, AD-27

**Acceptance Criteria:**

**Given** a module `python/ocudocket/jobs/pack_first_list.py` with `KIND = "pack-first-list"`, `STEP = "2a"`, `detect` and no `plan`, a catalog class and a declaration class reusing Epic 9's pattern
**When** `detect` runs on the supplied dataset as of December 11, 2026
**Then** it returns `pack-first-list__all` holding the lots whose last day to ship under the minimum days is the as-of date or one of the next 6 days, in order of that day, each with part, units, value and that day: 5 lots, 4,457 units, $28,178.00, from `expected/`
**And** it says this week's need is expected to use 308 of these units, worked from the engine's need (Epic 9)

**Given** any part on the list
**When** a tier 1 test compares the list with the engine's next-expiring-lot function at the current minimum days
**Then** the first lot of that part on the list is the lot that function returns, because both use the same can-ship function and the list adds no rule of its own

**Given** a recompute where no lot qualifies
**When** `detect` runs
**Then** it still returns the list, with no rows, so it is never withdrawn, and the strip shows "0 lots"

**Given** the list in the strip
**When** a caller reads it or tries to Confirm it
**Then** it has no Confirm, a Confirm naming it is refused, it changes no stock and it has no log entry
**And** it is backed by one product issue, raised by its KPI, with an analysis and no task

**Given** the minimum days set to 14 by a plan applied in a tier 2 test
**When** the list is read
**Then** it holds the 14-day lots, figures this story works from the rules core and records in `expected/` once reviewed

**Given** the Monday date
**When** the tier 1 test runs as of December 14
**Then** it holds 14 lots, 12,897 units, $86,743.00, with 3,424 units used by this week's need, from `expected/`

**Given** `docs/readme/`
**When** this story adds its file
**Then** it describes the list and its rule, says it uses the same rule as the next-expiring-lot API, and the README check finds its figures equal to `expected/`

### Story 15.2: Show humidity rounded down on every screen

[AMENDED 2026-12-08, owner ruling U-128 under the owner's delegation] Inserted by the orchestrator on owner answer U-128 (DW-423): one stored humidity reading shows one number everywhere.

As Sam,
I want every humidity figure rounded down to a whole percent wherever it shows,
So that one reading never shows two different numbers and a threshold is never shown as met when it is not.

**Requirements:** AD-15 [AMENDED 2026-12-08, U-128], UX-DR151, FR-27, FR-28, FR-30; owner answers U-111 and U-128

**Acceptance Criteria:**

**Given** the formatter's humidity formats in `OcuDocket.Text` (Story 20.4 added the rounded-down form beside a "{n}% or more" rule; the others round half up)
**When** this story changes them
**Then** every humidity percentage the server formats is rounded down to a whole percent, through one formatter method, and no humidity format rounds half up
**And** every other percentage (shares, on-time) keeps rounding half up

**Given** one stored humidity reading of 95.6
**When** a test reads every place that shows it: the storm warning's title and facts, the humidity tile, task check 3's rows, the humidity KPI's served figure, the README's answer row and the MCP answer where one exists
**Then** each shows 95%, and the test fails if any shows 96%
**And** `expected/` and the README text are updated where a figure changes, and the stated-figure scan passes

**Given** the spine's AD-15 and the UX humidity row
**When** the story is done
**Then** they read "rounded down everywhere" (already amended by the orchestrator) and DW-423 is closed with this story's evidence
- DW-423: AD-15 and the UX humidity row recorded U-111 only beside a rule; the owner ruled humidity rounds down everywhere (U-128) (ledger; routed by owner ruling U-128 2026-12-08)

## Epic 16: Settings, and shippable stock as the eighth KPI

Sam sees every setting that changes a figure beside the figures it affects, changes the minimum days at any time with no question and a log entry, and sees shippable stock under the current minimum days as the eighth warehouse KPI.

### Story 16.1: Add shippable stock under the current minimum days as the eighth KPI

As Sam,
I want a "Shippable stock" tile showing the stock that can ship under the current minimum days, with the minimum days beside it,
So that I see at once what the shipping rule leaves me to ship.

**Requirements:** FR-27 (eighth KPI), FR-28, FR-33 (value beside the figures it affects), FR-1; NFR-1; AR-56, AR-57, AR-99; AD-4, AD-5, AD-21; UX-DR76, UX-DR77, UX-DR79

**Acceptance Criteria:**

**Given** a cube class `OcuDocket<Subject>` in `OcuDocket.BI` over the product's lot data, whose as-of and minimum-days levels are worked at build time from the context, and a declaration class in `OcuDocket.Ops` for its KPI `Ocu<Name>` naming `STEP = "2a"`
**When** an instance installs with build step 2a switched on
**Then** the KPI exists in the product's KPI framework, defined as a count of units (not a percentage), and the change item rebuilds its cube in every command that recomputes

**Given** the supplied dataset as of December 11, 2026 and the minimum days at 21
**When** the KPI is read through the one KPI reader
**Then** it is 53,123 units (57 lots [AMENDED 2026-12-08, Story 16.1, DW-93: measured by the engine; the 58th lot was the quantity-0 Candy Canes row]), lots of quantity 0 left out, and as of December 14 it is 49,666 units, all from `expected/`
**And** a tier 2 check (b) shows the cube's figure equal to the rules core's shippable stock

**Given** the minimum days set to 14 by a plan applied in a tier 2 test
**When** the cube has been rebuilt in that command
**Then** the KPI reads 70,248 units, equal to the rules core

**Given** the KPI grid of Epic 4
**When** the home view loads with build step 2a on
**Then** the tile "Shippable stock" reads "53,123 units" with the muted line "Minimum days: 21" and the "Definition" link, placed at grid place 8, the last tile [AMENDED 2026-12-08, Story 16.1: the spine's KPI grid places row and orchestrator ruling 2026-12-04; "after expired stock" read as right after], and the grid of 8 tiles has no empty cell, all through the KPI plug-in's convention with no edit to Epic 4's files
**And** its definition reads what is counted (lots not expired that can ship under the current minimum days), against which date (the as-of date), and what is left out (expired lots, lots that expire within the minimum days, lots of quantity 0), from the catalog

**Given** `docs/readme/`
**When** this story adds its file
**Then** it states the KPI's definition and its expected value for the supplied dataset, and the README check finds them equal to the catalog and `expected/`
- DW-93: Story 16.1's AC states shippable stock as 53,123 units (58 lots) with lots of quantity 0 left out; measured 57 lots (the quantity-0 Candy Canes row was counted by the study) (ledger; routed by burndown 2026-12-04)
- DW-284: The KPI reader item refuses every message that is not a KPI read of the exact shape, with each refusal tested, and never reads the loaded declarations; if OcuDocket's KPI names share a fixed prefix (Ocu), it also refuses a read whose KPI name lacks it, as a tested constant check (else the story says why not) (ledger; routed by merge_gate 2026-12-06)
- DW-285: A compared task check with no rows reads as no data, not as matching (Story 8.4 made it a mismatch; the owner asks for 'no data') before the release (ledger; routed by merge_gate 2026-12-06)
- DW-171: The product's KPI definitions label both on-time raw counts 'On-time share by supplier' and describe OcuOnTimeDelivered by the on-time cutoff rule (ledger; routed by merge_gate 2026-12-06)
- 14-day figures [AMENDED 2026-12-08, Story 16.1, orchestrator ruling (veto), for Story 13.2's same-command check; AMENDED again 2026-12-08, Story 16.1, unattended ruling (veto): the figure already exists]: the eighth KPI's value at 14 days is the engine's `stock.shippable.14.units` (70,248) in `expected/supplied/2026-12-11/step-1-engine.json`, a name that carries the minimum days, so Story 13.2's check of the 14-day values in the same command can compare it; no second `expected/` file restates it (AD-21)

### Story 16.2: Serve the settings and change the minimum days with one command

As a developer (an API caller),
I want to read every setting with its value and change the minimum days through the API, logged and asking nothing,
So that Sam's screen and any other client see one set of settings and can move the shipping rule back and forth.

**Requirements:** FR-33, FR-11, FR-23; AR-46, AR-60, AR-63; AD-3, AD-10, AD-11, AD-12; UX-DR103

**Acceptance Criteria:**

**Given** the `Settings` API area class (extending `OcuDocket.Api.Area`) per the contract of Story 9.1
**When** a signed-in caller reads the settings on a must-ship install
**Then** it returns every loaded setting record whose build step is switched on, in the PRD's order: "Minimum days" ("21 days"), "Humidity threshold" ("90% relative humidity"), "Shortest humid period" ("12 hours in a row"), "How far ahead a storm warning looks" ("48 hours") and "Large amount" ("$10,000.00"), each with its "affects" line and "Set at install" for every one but the minimum days
**And** a setting whose step is off is not listed (soft goods categories before `soft-goods`, the unreliable share before build step 3), so a later step adds rows without changing these

**Given** the minimum days
**When** its row is read
**Then** it carries the four values 21, 14, 7 and 0 ("pack until expiry"), each with "Saves" and "Shelf life left for stores" from the engine (Epic 9): "Nothing" and "17 days"; "5,906 units, $31,661.00" and "10 days"; "11,689 units, $61,855.00" and "3 days"; "18,129 units, $96,135.00" and "None" [AMENDED 2026-12-08, Story 16.2, owner answer U-134: the engine's figures as the screen shows them ($31,661.00 at 14 days, was $31,660.00; $96,135.00 at 0 days, was $96,134.00); a judge never sees two figures for one saving]

**Given** a minimum-days change naming the old value and the new value
**When** the API receives it
**Then** it writes the press record (with the old value as what the press rests on) and sends the minimum-days command (a class extending `OcuDocket.Flow.Command`) to `OcuDocket Changes`, and never asks for agreement whatever the change moves
**And** the command refuses with the one refusal code when the old value no longer holds, and with the changes-stopped code while changes are stopped

**Given** the command runs
**When** it applies the change
**Then** it applies a one-row set plan on the `OcuSetting` record through the executor, reloads the context, recomputes, rebuilds the cubes, lists the KPI figures moved, writes the log entry "Minimum days", "Change to 14 days", "Minimum days: 21 → 14. Shippable stock: 53,123 units → 70,248 units.", and moves the state version
**And** the press counts as a change for the demo's restore timing, applied or failed
**And** its one recompute has recomputed every open decision and job of every loaded kind, and a read after the new state version serves their new figures (moved from Story 10.7 AC 1; pinned like the follower check of `ci/tier3/approve.test.sh`) [AMENDED 2026-12-07, Story 16.2, orchestrator ruling (veto): Epic 10 cannot press a command Epic 16 adds]

**Given** a tier 2 test that forces the set to fail
**When** the executor puts it back
**Then** the minimum days reads 21, the answer is failed, and the log entry says "Not done"

**Given** a reset after a change
**When** the settings are read
**Then** every setting has its install value
- DW-418: A failed Approve writes its candidate but queues no reconcile (AD-7): queue the reconcile on the failed path as Confirm does (ledger; routed by merge_gate 2026-12-08) [MOVED 2026-12-08 to Story 16.3: Epic 13 had not merged when Story 16.2 closed (lead ruling under orchestrator ruling (c))]

### Story 16.3: Show the settings and change the minimum days on Sam's screen

As Sam,
I want a Settings view that lists every setting with what it affects, and lets me change the minimum days with one press and no question,
So that I can return to the 3-week rule, or relax it, at any time.

**Requirements:** FR-33, FR-9 (no question for the minimum days), FR-11; UX-DR83, UX-DR105, UX-DR106, UX-DR107, UX-DR116, UX-DR161, UX-DR21

**Acceptance Criteria:**

**Given** a screen area folder under `web/src/app/` for Settings
**When** the home view loads with build step 2a on
**Then** "Settings" appears under "Other views" after "Decision log", with the guide on or off, by the area convention

**Given** Sam opens "Settings"
**When** the `settings-panel` loads
**Then** the back-link and title show, then one container with one row per setting from the API (at least 68 px high): the name in body-strong over its muted "affects" line, and the value in title at the right; the fixed settings read "Set at install" with no control and no chevron

**Given** the minimum days row
**When** it renders
**Then** it holds four equal segments (21, 14, 7 and 0 "pack until expiry") as one native radio group 48 px high, the current one filled with action and a check, each with its "Saves" and "Shelf life left for stores" under it, then "Change to {n} days"
**And** while the chosen value is the current one, the button is unavailable with "Choose another value." beside it, and choosing alone changes nothing

**Given** Sam chooses 14 and presses "Change to 14 days"
**When** the change is sent
**Then** no large-amount step opens, a `progress-line` "Changing the minimum days to 14…" stands in the row within 1 s, and then the notice "Done. Minimum days: 21 → 14. Shippable stock: 53,123 units → 70,248 units." stands in the row
**And** on the home view the shippable stock tile carries the changed-figure mark of Epic 11, and the decision log has a new entry

**Given** the change fails, is refused or gets no answer
**When** the answer arrives
**Then** a failure shows the failure notice in the panel with the value unchanged; a refusal shows the refusal message with the current value; no answer adds the decision-log pointer; and "Try again" never repeats the change

**Given** the status call says changes are stopped
**When** Settings is open
**Then** the minimum days shows its value like the other settings, with no control and no button

**Given** a browser test on a running stack (the journey "Sam returns to 21 days")
**When** the minimum days is changed from 21 to 14 and back to 21
**Then** the notices, the tile's mark, the pack-first list's values (where loaded) and the two log entries are as above, in light and dark
- DW-353: Sam's screen minimum-days change holds the shell's PressLock (web/src/app/shell/press-lock.ts) like Approve and Confirm, so no two presses are in flight and no answer is dropped (ledger; routed by merge_gate 2026-12-06)
- DW-370: A press with no answer 65 s after it was sent (past the gateway's 60 s) releases PressLock, brings back Approve and Confirm, and shows 'No answer from the server yet. Reload to see whether this went through.' where the other outcome notices show; the press is never re-sent by itself; a test with a stub that never answers shows the release and the notice [owner ruling U-104, A-5] (ledger; routed by merge_gate 2026-12-06)
- DW-371: Each role=status host stays in the page from the first render and only its text changes, for Epic 11's notices and the shell's existing ones [owner ruling U-104, A-4] (ledger; routed by merge_gate 2026-12-06)
- DW-456: Story 16.1's browser spec `web/browser/shippable-stock.spec.ts` runs in no CI path: add an install-tier case that installs with steps 1 and 2a and runs it together with this story's journey "Sam returns to 21 days" (one fresh install) (ledger; routed by cr 2026-12-08)
- DW-418: A failed Approve writes its candidate but queues no reconcile (AD-7): queue it on the failed path as Confirm does, in `Flow/Approve.cls`, only after Epic 13 has merged (integrate forward first; orchestrator ruling (c)) (ledger; moved from Story 16.2 2026-12-08)
- DW-470: `contract/settings.json`'s `listSettings` example shows the id `storm-warning-lookahead` (served `storm-look-ahead`) and saves $31,660.00 and $96,134.00 (served $31,661.00 and $96,135.00, owner answer U-134); EXPERIENCE and UX-DR106 keep the old figures: align them (a contract edit needs the orchestrator's grant) (ledger; routed by cr 2026-12-08)

### Story 16.4: Refuse any minimum days other than 21, 14, 7 and 0

As Sam (and any API caller),
I want the minimum days to take only the four values the screen offers,
So that the Settings view always shows the stored value as the current one, with a way to change it.

**Requirements:** FR-33, FR-13; AD-10, AD-12; Epic 16 retrospective action item A-2 [ADDED 2026-12-09, Planner ruling U-150 (A-2: the minimum days take only 21, 14, 7 and 0), scope ruling U-153 (veto): the stored setting only]

**Acceptance Criteria:**

**Given** a minimum-days change through `PUT /v1/settings/minimum-days` whose new value is not 21, 14, 7 or 0 (for example 10, 9999 or -1)
**When** the API receives it
**Then** it answers 400 `invalid-minimum-days` with a plain message that names the four values, writes no press record, sends no command, and the stored minimum days, the cubes and the state version are unchanged
**And** the minimum-days command (`OcuDocket.Flow.MinimumDays`) refuses the same values the same way when one reaches it by another path, changing nothing

**Given** a change to 21, 14, 7 or 0
**When** the API receives it
**Then** it behaves exactly as Story 16.2 states (no change to the applied, refused, failed or changes-stopped paths)

**Given** the lots call's what-if `minimumDays` query parameter
**When** it is called with any whole number of 0 or more
**Then** it answers as before: this story leaves that call, `contract/lots.json`, `docs/readme/52-lots.md` and the `expected/` value 41 unchanged, and adds no `enum` to `contract/settings.json` (U-153)

**Given** the Settings view after any change the API accepts
**When** it loads
**Then** the stored minimum days is one of the four and its segment is the current one, so the screen can always change it back

### Story 16.5: Keep the full tier 2 green on the tree merged with Epic 15

As the team (the release gate),
I want Epic 16's tests to leave the instance as they found it on the tree that also holds Epic 15's pack-first list,
So that the full tier 2 passes on the merged tree and Epic 16 can merge.

**Requirements:** AD-12, AD-22 [ADDED 2026-12-09, fix-forward at Epic 16's integrate-forward (unattended ruling, veto window): after merging the feature branch with Epic 15, the full `ci/tier.sh 2` failed one `OcuDocket.Test.Ops.AfterInstallTest` method twice on one stack; tier 3 passed]

**Acceptance Criteria:**

**Given** the tree merged with the feature branch (Epics 1-11, 13, 14, 15 and 20)
**When** the full `ci/tier.sh 2` runs on one stack, as CI runs it
**Then** every class and script passes, `OcuDocket.Test.Ops.AfterInstallTest` included, and the cause of its failure is named with evidence in the spec (which method, which earlier class left what behind)
**And** the fix is in the test that leaves the state behind (Epic 16's own tests and fixtures first); a product class changes only if the cause is a product defect, which the spec then states

**Given** the classes the fix changes
**When** each runs alone on a fresh stack, forward and reversed with `AfterInstallTest`
**Then** each passes

## Epic 17: The decision log views

Sam reads every approved decision, confirmed job and settings change, newest first, and opens a settled decision read-only from the copy kept with its entry.

### Story 17.0: Epic 14 Deferred Cleanup

Epic 17's start-of-epic triage (retrospective `epic-14-retro-2026-12-08.md`, the ledger and the open action items): the two flakes that failed hosted runs on the feature branch are fixed at their cause, so that the release can show one hosted run that is fully green with no known-flake exceptions (the Contest Planner's ruling, 2026-12-08). Each is diagnosed from the hosted run's logs and artifacts first; no rerun stands in for a fix.

As a developer building OcuDocket,
I want the next-expiring browser test's step 6 check and the IPM install's "step after the install" check made deterministic,
So that a hosted run is green on the product's behavior, not on the runner's timing.

**Requirements:** AD-22, AD-23; retrospective `epic-14-retro-2026-12-08.md` (triage only, see the spec's Design Notes); ledger DW-311, DW-469

**Acceptance Criteria:**

**Given** hosted runs 47603023325 and 48119192669 (job install-probes), where `web/browser/next-expiring.spec.ts` (the run test: step 6 reads "done") did not find the guide strip's status pill within 5 s
**When** the failure is diagnosed from those runs' logs and artifacts (the Playwright trace, screenshot or error context, where the run kept them)
**Then** the cause is named in the spec with its evidence, and the test waits on the state it asserts (the strip's own readiness, or the step's state change) instead of a fixed short timeout, without weakening what it checks
**And** the fix is shown by a mutation that turns the test red, and the spec passes on a throwaway stack in both orders and under a CPU cap that slows the stack (DW-311)

**Given** hosted run 48101797741 (job ipm-install), where `ci/install-tier/ipm.sh`'s clean case "the step after the install" failed with `RES after passed|0` because IPM's transaction ended before the background job's first poll
**When** the check is rewritten
**Then** it asserts what the product guarantees (the step after the install ran after IPM's transaction ended and passed, and OcuDocket Changes has one job) and counts the job's polls only when the transaction outlasted one poll interval, so a fast runner passes and a job that ran inside the transaction still fails
**And** the fix is shown by a mutation that turns the check red, and `ci/install-tier/ipm.sh` passes locally (DW-469)

**Given** the Epic 14 retrospective's action items A-1 to A-3, the ledger and the open action items in `sprint-status.yaml`
**When** this story is planned
**Then** its Design Notes carry the triage table (item, source, disposition), and no product code outside the two tests and their helpers changes
- DW-311: flake: web/browser/next-expiring.spec.ts step 6 reads done did not find the strip's status pill within 5 s on a hosted runner (ledger; routed by x0 2026-12-08)
- DW-469: flake: ci/install-tier/ipm.sh clean 'the step after the install' requires a poll while IPM's transaction was open (ledger; routed by x0 2026-12-08)

### Story 17.1: Read the decision log

As Sam,
I want a decision log view listing every approved decision, confirmed job and settings change, newest first, with who, when, the channel and the effect,
So that I can see every choice made on this list, by me or anyone else.

[AMENDED 2026-12-08, Story 17.1 split by the orchestrator's ruling (A, logged at feature 7d67555a, decide): the constant-SQL acceptance criterion and DW-363 moved to Story 17.3]

**Requirements:** FR-23 (views); NFR-6; UX-DR83, UX-DR101, UX-DR102, UX-DR103, UX-DR39, UX-DR40, UX-DR112

**Acceptance Criteria:**

**Given** a screen area folder under `web/src/app/` for the decision log
**When** the home view loads with build step 2a on
**Then** "Decision log" is the first entry under "Other views", with the guide on or off, by the area convention

**Given** Sam opens it on a fresh list
**When** the log loads
**Then** "Loading the decision log…" shows, then the back-link and title, the muted line "Times are in your time zone ({zone}).", and the empty line "Nothing is on record yet. Each decision you approve and each job you confirm is listed here with its date and time."

**Given** entries from the API
**When** they render
**Then** one container holds every `log-entry`, newest first, with no paging and no head row: column one the date and time in body-strong (from the shell's clock helper) over "Data as of {date}"; column two the "Done" or "Not done" pill and the title, the option chosen, then muted the effect with before → after and "By {who}. Channel: Sam's screen." (or "MCP server" or "API")
**And** a decision's entry carries the standalone link "See the decision", a failed entry carries none, and each entry leaves an empty slot where Epic 22's "See the pack list" and `pack-list` will go

**Given** the log is open
**When** the state version moves (an Approve elsewhere, or a reset)
**Then** the shell's refetch reloads it in place, and after a reset it is empty

**Given** the guide frame's step events
**When** the decision log view opens
**Then** this area reports "log open" through Epic 4's guide frame, so that Epic 19 adds guide files only

**Given** a browser test on a running stack with the test-only kind and job of Epic 10 switched on
**When** a decision is approved, a job confirmed and the minimum days changed
**Then** the log shows the three entries newest first with the account's full name and "Channel: Sam's screen.", in light and dark

**Given** the decision list printed from a browser [AMENDED 2026-12-07, owner addition relayed by the Contest Planner ("Yes, add both and send the check"), orchestrator placement]
**When** its print stylesheet applies
**Then** it prints with no navigation, guide strip or buttons, black on white, with the as-of date, the dataset and the page number on every page, no row split across pages, and money and counts kept right-aligned
**And** a browser test prints the decision list to PDF and checks that its rows and the header line are present
**And** no new public text is added, except "Page {n} of {m}" if the browser cannot number the pages itself

**Given** an Approve pressed on the real screens against the real API on a throwaway stack [AMENDED 2026-12-07, Story 17.1, moved from Story 10.10 by the Contest Planner's ruling under the owner's delegation (veto)]
**When** it runs (about 6 s)
**Then** the screen's progress line shows for the whole press, measured by a browser case, and the 65 s press limit stays (owner ruling U-118's condition)
- DW-419: U-118 condition: the screen's progress line shows for the whole Approve, measured on the real screens against the real API (ledger; routed by owner ruling U-118 2026-12-07; moved from Story 10.10 2026-12-07)

### Story 17.2: Open a settled decision read-only from its log entry

As Sam,
I want "See the decision" to open the decision as it stood when it was approved,
So that I can read what was chosen and why, even after the list has moved on.

**Requirements:** FR-23, FR-12; AR-55; AD-9; UX-DR86, UX-DR26, UX-DR48, UX-DR158 (settled decision on the demo)

**Acceptance Criteria:**

**Given** a decision's log entry
**When** Sam presses "See the decision"
**Then** the decision view of Epic 11 opens, unchanged, from the copy kept with the entry, at an address carrying the decision's uid and the log as its origin, with the back-link "Decision log"
**And** it shows the figures, options and notes as approved, the chosen block with the "Chosen" pill, "Approved by {who}: {option name}." with the "Approved" field, and no rows, no rows link, no radios and no Approve
**And** this story adds only the route from the log entry into that view and its back-link "Decision log"; `decision-detail` and `option-block`, with their read-only, chosen and failed states, are Epic 11's and this story edits none of their files

**Given** the read-only decision is open
**When** Sam presses the back-link or the browser's Back
**Then** the decision log returns at the place Sam left it

**Given** the list has no open decision left
**When** Sam opens the log on the online demo
**Then** every settled decision still opens read-only from its entry

**Given** the address of a read-only decision after a reset
**When** it is reloaded
**Then** the home view opens with banner 3, because the log is empty

**Given** a browser test on a running stack
**When** a test-only decision is approved and opened from its entry
**Then** the read-only view matches the approved copy, with no Approve

### Story 17.3: Constant SQL text for the seven allow-listed reads

[Split from Story 17.1 on 2026-12-08 by the orchestrator's ruling (A, logged at feature 7d67555a, decide). It runs after Epic 12 merges: the lead merges the feature branch in first, and the orchestrator then grants `Product/Analysis.cls` `KindOf`, `Flow/Reconcile.cls` `Records` and its callers, `Flow/Shape.cls` `ReadRow` (never `JobOf`, which is Epic 15's) and `Flow/CandidateWriter.cls`.]

As a developer building OcuDocket,
I want the seven reads that still take non-constant SQL text to take constant text,
So that no caller, old or new, can pass SQL text to a read, and the source test proves it.

**Requirements:** NFR-6; owner rulings U-96, U-108, U-130

**Acceptance Criteria:**

**Given** the seven allow-listed reads that still take non-constant SQL text (the frozen NOT_CONSTANT list in `python/tests/test_lots_source.py`: Issues.Count, Analysis.KindOf, Reconcile.Records, Shape.ReadRow, CandidateWriter.Held, RecordListed and WriteOpen) [AMENDED 2026-12-07, Story 17.1 (split to Story 17.3 on 2026-12-08), moved from Story 10.10 by the Contest Planner's ruling under the owner's delegation (veto)]
**When** the source test runs
**Then** every one takes constant SQL text, and the test fails on any non-constant text, a new caller included
**And** the NOT_CONSTANT list is empty

- DW-363: U-96 read against the owner's words: the seven allow-listed reads take constant SQL text, and the test fails on any non-constant text (ledger; routed by merge_gate 2026-12-06, veto U-108; moved from Story 10.10 2026-12-07; split to Story 17.3 2026-12-08)
- DW-493: Story 17.1 browser step (e): the minimum-days change as the third log entry, first in the list, after Epic 16's merge (ledger; routed by harvest 2026-12-08, orchestrator ruling A item 3)

### Story 17.4: Fix the settled view's carried press and make the log browser steps independent

[Inserted 2026-12-09 by the orchestrator's ruling (decided early at the Contest Planner's request), from Story 17.2's review: DW-499 and DW-500. The DW-499 fix is granted ONLY in `web/src/app/decisions/decision-view.component.ts` (the `carriedPress` computed); no other `web/src/app/decisions/**` file is edited (Epic 16 is editing them).]

As Sam,
I want a decision opened read-only from its log entry to show no failure notice from an earlier press, and the log's browser steps to stand on their own,
So that the settled view shows only what was approved, and the log's tests prove it on any stack in any order.

**Requirements:** FR-23; AD-9; UX-DR86; Rule 19

**Acceptance Criteria:**

**Given** a press of Approve on a decision that got no answer and is still carried by the root press
**When** Sam opens that decision read-only from its log entry (an origin that allows only a settled answer)
**Then** the view shows no carried press: no failure notice, no "Try again" and no progress line from that press
**And** the fix is made only in `decision-view.component.ts`'s `carriedPress`; the decision view opened from the decision list still shows the press it carries, as before

**Given** the browser steps of `web/browser/decision-log.spec.ts` that open the settled decision and that reload its address after a reset
**When** either runs alone on a fresh stack, or the file runs in full
**Then** each sets up its own settled decision and leaves the stack as it found it, and the reset runs last
**And** any change to Story 17.1's pinned entry counts is made in this story and its reason is recorded in the spec, with DW-419's measurement still taken on the real screens against the real API

- DW-499: A no-answer press that ApprovePress still carries shows its failure notice and Try again on the read-only settled view; the notice's Decision log link leads there through the log entry (ledger; routed by orchestrator 2026-12-09, decided early at the Planner's request; grant: decision-view.component.ts carriedPress only)
- DW-500: Browser tests (i) and (j) of decision-log.spec.ts rely on the earlier serial tests' Approve and Confirm, and (j) leaves its stack reset with the step list rewritten (ledger; routed by orchestrator 2026-12-09, decided early at the Planner's request)

### Story 17.5: Epics 10, 11 and 20 clean-up: CI checks and the web spec split

[Moved 2026-12-09 from Epic 12 (Story 12.3) into Epic 17 after Story 17.3 by the owner's answer U-155, relayed by the orchestrator; renumbered as Epic 17's next story, body kept. Epic 16's three edited role assertions in `decision-detail.spec.ts` are kept as merged. DW-443, DW-476 and DW-510 re-owned to this story at insert. Split 2026-12-10 by the Epic 17 lead (decide, product default: smaller is better): the web spec split and DW-476 moved to Story 17.6, this story keeps the CI checks, DW-443 and DW-510.]

Split from Story 12.0 by the Epic 12 lead (product default: smaller is better): the start-of-epic triage items that touch only `ci/` and the web specs, so Story 12.0 stays on the Flow, executor and press paths.

As a developer building OcuDocket,
I want the install-tier and README checks to test what Epic 20 changed, and the two largest web specs split before Epics 16 and 17 add to them,
So that a regression in the feed count after a restore, the humidity rounding or the step order fails a check, and later stories add tests to files of one concern.

**Requirements:** AD-15, AD-22; retrospective action items E20 A-3 (F-5, F-6, F-9, F-11), E11 A-3, E10 A-5 (F-10, the `Lists.Listed` guard, after Epic 14 merges)

**Acceptance Criteria:**

**Given** the offline install-tier case after its restore
**When** it reads `/v1/feeds`
**Then** it asserts that `countingSince` equals `restoredAt` and that attempts count only events after the restore (E20 A-3, F-5)

**Given** `ci/readme.py`
**When** it compares the humid-period highest
**Then** it rounds down, as AD-15 and owner answer U-128 say, with a case where 89.58 reads 89% (E20 A-3, F-6)

**Given** a build that switches on step `health-view` without step 1
**When** the install or the static checks run
**Then** it is refused, or a static check fails, naming both steps (E20 A-3, F-9)

**Given** `ci/linux-static.sh`
**When** it reuses its Chromium cache and copies the tree
**Then** the cache is keyed to the lock file and to a complete install, and only the files git tracks plus unignored new files are copied (E20 A-3, F-11)

- DW-443: Lists.Listed parses an item's detail JSON without a guard (Epic 10 retro A-5, F-10): after Epic 14 merges, integrate forward first, then guard it with a test (ledger; routed by x0 2026-12-08; orchestrator 2026-12-08)
- DW-510: a tier 2 check that a class leaves no uncompleted OcuDocket_Product.Analysis row (order-independent; today only AfterInstallTest notices, through DW-507) (ledger; routed by cr 2026-12-09)

### Story 17.6: Split the two largest web specs and keep the status region from the first render

[Split 2026-12-10 from Story 17.5 (Epic 12's Story 12.3, moved by U-155) by the Epic 17 lead (decide, product default: smaller is better): the web spec split (E11 A-3) and DW-476, which the split unblocks. Epic 16's three edited role assertions in `decision-detail.spec.ts` are kept as merged.]

As a developer building OcuDocket,
I want the two largest web specs split by concern, and the in-place region and the todo strip's container in the page from the first render,
So that later stories add tests to files of one concern, and a failure that follows a ready state is announced in a region that was already there.

**Requirements:** retrospective action item E11 A-3; DW-371 (Epic 16's status regions)

**Acceptance Criteria:**

**Given** `web/src/app/decisions/decision-detail.spec.ts` and `web/src/app/strip/strip.spec.ts`
**When** this story ends
**Then** each is split by concern into specs that run in the default suite with the same cases and counts, and the `ChangedFigures` provider factory lives in the app's config, `web/src/app/shell/app.config.ts`, not in the shell's changed-figures service file (E11 A-3) [AMENDED 2026-12-10, Story 17.6 plan: path made exact; the app has one config, in `shell/`; intent unchanged]

- DW-476: DW-371 residual: the in-place region and the todo strip's container are created with their failure notice when a failure follows a ready state, so the region is not in the page from the first render there (ledger; routed by orchestrator 2026-12-09 with U-155)

### Story 17.7: Epic 17 burn-down

[Chartered 2026-12-10 by the Epic 17 runner at the burn-down gate (Rule 17): the story-closable ledger entries owned by `burndown` or by Epic 17's story keys, by priority (severity, occurrences, lowest fix-risk), within `burndown_story_max`. DW-507 first, by the Epic 12 decision sheet. Shared-code grants come from the decision sheets that routed each entry here: `Product/Production.cls` `IsItemRunning` (DW-507), `Flow/Changes.cls` / `Flow/CompleteCall.cls` press-record outcome (DW-487), `Flow/Reconcile.cls` `WaitingCondition` and `Records` (DW-536, ruling A's Reconcile grant).]

As a developer building OcuDocket,
I want the deferred findings this epic owns fixed or closed with evidence,
So that Epic 17 merges with no open work of its own, and the tests the release depends on pass on any stack in any order.

**Requirements:** Rule 17 (burn-down); AD-3, AD-7, AD-9, AD-23

**Acceptance Criteria:**

**Given** each ledger entry below
**When** this story ends
**Then** it is fixed, with a test that fails without the fix (a named, demonstrated mutation), or closed with evidence at the story's adjudication

- DW-507: Production.IsItemRunning counts an uncompleted process instance of a business process item as a job, so restarting OcuDocket Analysis while a decision's analysis waits for its choice fails after 60 s; count only real jobs (ledger; routed by the Epic 12 decision sheet 2026-12-09, charter first)
- DW-487: a press record whose CompleteCall never made the product call stays pending, so a later press is refused not-open and the first answers no-outcome; give a refused CompleteCall's press record the outcome failed (ledger; routed by the Epic 12 decision sheet 2026-12-09)
- DW-484: ci/tier3/minimum-days.test.sh and MinimumDaysFlowTest stop when an earlier tier 3 test left the recorded storm warning failed, withdrawn or settled; start them from a restore (ledger; routed by the Epic 16 decision sheet 2026-12-09)
- DW-489: flake: the first run of OcuDocket.Test.Flow.ApproveTest after a stack up or reload fails one or two unrelated methods; diagnose and fix the warm-up (ledger; routed by the Epic 16 decision sheet 2026-12-09)
- DW-502: a press still waiting at the large-amount step may be drawn on the read-only settled view (decision-view.component.html press.asking() for every origin); verify, then show no asking step on an origin that allows only a settled answer (ledger; harvest 17.4)
- DW-536: Reconcile.Records holds copies of WaitingCondition()'s text and of the issue table name; fold them into one Parameter each, pinned by the existing tests (ledger; cr 17.3)
- DW-311: flake occurrence in hosted run 48419842525 (install-probes --dashboards): web/browser/warehouse-task.spec.ts:119, the strip's Next line still asked for task 2 after task check 2 opened; diagnose from that run's logs and artifacts, then make the step wait on the state it needs (ledger; occurrence 2026-12-09)
- DW-357: the press machinery Approve, Confirm and the settings press share has no shared home; give it one (ledger; routed by the Epic 16 decision sheet 2026-12-09)

### Story 17.8: Keep the log's way-back tests green on a loaded runner

[Chartered 2026-12-11 by the Epic 17 runner as a fix-forward (doctrine U5, veto item): the epic's hosted check `ci-check/epic17-run-1` (run 48681773968) was red in the `static` job on Epic 17's own spec. A test fix within Epic 17's footprint (`web/src/app/log/**`, and `web/src/app/shell/scroll-keeper.ts` if the cause is there, which Story 17.2 rewrote).]

As a developer building OcuDocket,
I want the decision log's way-back tests to pass on any runner, loaded or not,
So that the release's hosted run can be fully green and no later lane meets a red it did not cause.

**Requirements:** AD-15, AD-23 (tests pass on a fresh environment, in either order)

**Acceptance Criteria:**

**Given** the full `npm test` of `web/`
**When** it runs on a host whose CPU is loaded (reproduced with `docker run --cpus=1 node:26.13.1-bookworm-slim` running the full `npx ng test --watch=false`, where the four tests time out at 5000 ms)
**Then** every test of `web/src/app/log/settled-decision.spec.ts` passes, because what the tests wait on is settled by the test itself (no wait that depends on wall-clock speed), and the cause is named in the spec
**And** the tests still fail when the behavior they pin is broken (a named, demonstrated mutation for each of the four)

- DW-589: web/src/app/log/settled-decision.spec.ts WAY BACK: four tests time out at 5000 ms in the full npm test on a loaded runner (hosted run 48681773968, job static); reproduced in docker --cpus=1 (ledger; fix-forward 2026-12-11)

## Epic 18: The online demo host

A visitor reaches the online demo over TLS, behind a password gate until the release, and sees only Sam's screen, the API and the dashboard viewer. The demo restores itself when the list is due to start fresh, comes back by itself after a crash, installs again once a day, and a scheduled check tells the owner when it is down or wrong. The one-button sign-in and the shipped accounts are the skeleton's installer work under the demo setting (Epic 1). This epic owns `demo/` and nothing inside the instance.

### Story 18.1: Put the proxy in front, with its allow-list and the password gate

As a visitor to the online demo,
I want to reach the demo only over TLS, behind a password until the release, and only on the paths a visitor needs,
So that nothing of the product's administration is reachable and the demo stays private until it is released.

**Requirements:** FR-36 (gate), FR-38 (exposure), AR-89, AR-90, AD-24, UX-DR109 (gate page), NFR-13

**Acceptance Criteria:**

**Given** Epic 1 is merged and `demo/` holds a compose overlay and a Caddyfile on Caddy 2.11.9
**When** the overlay starts the stack with the demo setting on
**Then** Caddy stands in front with automatic TLS for the demo's address, `demo.ocudocket.com`, the instance sits on an internal network, and the instance publishes no port on the host
**And** the overlay changes nothing inside the instance: everything the demo needs there is the installer's work under the demo setting, done before the capture (AD-16, AD-24)

**Given** the stack runs behind the proxy
**When** a request asks for `/ocudocket/`, `/ocudocket/api` or one of the dashboard viewer's paths under `/csp/sc` with the resources it needs
**Then** the proxy passes it
**And** a request for any other path (the product's administration pages, the Workbench tool, the Analyzer, the Architect, a free query, a cube change, the system pages) answers 404 from the proxy

**Given** the demo is up behind the proxy [AMENDED 2026-12-01, Story 18.1, owner ruling U-9]
**When** a check from outside asks for `/csp/sys/` and for Management Portal pages, the Interoperability pages among them, with and without the gate cookie and signed in as the shared demo account
**Then** every such request answers 404 from the proxy: the online demo never serves `/csp/sys` or any Management Portal page publicly
**And** the check is part of the demo's checks and runs again before the gate is turned off
**And** under `/csp/sc` the allow-list passes only the IRIS BI user portal and dashboard viewer paths the dashboards need, so no EnsPortal page, the Analyzer or the Architect is reachable through the proxy [AMENDED 2026-12-02, Story 18.1, owner ruling U-17]

**Given** the viewer's paths are written into the allow-list
**When** the story fixes them
**Then** it records which paths and resources the viewer needs and why each is passed, and leaves the check that a real dashboard renders through the allow-list to Story 18.8 (spine "Confirm" table)

**Given** the gate is on, by one value in the demo's configuration so that the release procedure can turn it off with no code change
**When** a browser without the gate cookie asks for any proxied page
**Then** the proxy serves its own gate page: a sign-in-width column centered on canvas, the mark by mode and the wordmark, a display heading, the sign-in field and a large `button-primary`, following the device's light or dark mode and loading nothing external (UX-DR109)
**And** the right password sets the gate cookie and returns the browser to the address it asked for; a wrong password sets nothing
**And** the gate is not HTTP Basic, and the proxy passes the `Authorization` header through untouched

**Given** the gate is on
**When** an API path is called without the gate cookie
**Then** the proxy answers 403, so that a 401 always comes from the platform (AD-24)

**Given** the gate cookie and the token sign-in are used together in a real browser
**When** a visitor passes the gate, presses "Enter the demo" and uses Sam's screen
**Then** the sign-in, a reload and a new tab behave as on a local install with the demo setting on (FR-3, AR-80)
**And** this result, which the spine lists as not yet tested, is recorded in the architecture addendum

**Given** the instance sits on an internal network [AMENDED 2026-12-02, Story 18.1, orchestrator ruling U-30: demo-host brief]
**When** it makes an outbound call
**Then** its only way out is an allow-list gateway that passes the weather source's forecast call and refuses every other destination, and a test shows both

**Given** TLS ends at the proxy, so the instance sees plain HTTP
**When** a POST arrives through the proxy with the demo's `https://` origin on any path the proxy passes that accepts POSTs, `/ocudocket/api` and the IRIS BI user portal and dashboard viewer paths under `/csp/sc` among them
**Then** the proxy rewrites that exact `Origin` to its `http://` form on those paths, and a test makes a real POST to the API and a real dashboard request (opening a dashboard and the requests it sends) through the proxy, and sees neither refused as a wrong origin [AMENDED 2026-12-02, Story 18.1, owner ruling U-30]
**And** if a dashboard path is measured to need no rewrite, the story records that measurement instead

**Given** the gate page
**When** a browser loads it
**Then** it carries `Cache-Control: no-cache`

**Given** a signed-in user asks through the proxy for the platform's own password-change page, in any encoding or letter case
**When** the proxy receives the request
**Then** it refuses it, after reading the request body, as a second layer beside the installer's password rule (U-27)

**Given** the gate password and every other secret of the demo
**When** the story is merged
**Then** they live only in the demo host's `.env`, never in the repository, and `demo/` holds an example file with no values (AR-10)
**And** the proxy's pages hold their own copies of the mark files and the font files, with the token values copied by hand (DESIGN "The proxy's pages")

### Story 18.2: Get the owner's approval of the server's price, then bring the demo up behind its gate

As the owner,
I want to approve the demo server's size, provider and price before anything is bought,
So that no money is spent without my say and the demo runs on a server sized for the license and 4 GB.

**Requirements:** NFR-14, NFR-9, FR-36, FR-38 (comes back after a restart), AR-93, AD-24, spine "Deferred" (server size, provider and price)

**Acceptance Criteria:**

**Given** Story 18.1 is merged and no server has been bought
**When** the story starts
**Then** it puts to the owner one proposal with the server's size (at least 4 GB of memory; the container held 1.95 GB idle and the product reached 2.3 GB under load), the provider, the monthly price and the price through the end of voting, with a recommendation and at least one alternative
**And** nothing is bought, rented or signed up for until the owner has approved the price in writing, and the approval is recorded with the story

**Given** the owner has approved
**When** the server is set up
**Then** it runs Docker Compose 5.x, the required image, and the stack from `demo/` with the demo setting on, installed by the same install as a local install (AD-12, AD-17)
**And** the demo answers only through the proxy, with the gate on

**Given** the owner approved the price in writing before this story started [AMENDED 2026-12-02, Story 18.2, orchestrator ruling U-30: demo-host brief]
**When** the story starts
**Then** it records that approval (inbox U-28, corrected in U-29: 8 GB of memory, 48 USD a month, by resizing the server that already exists) in place of a new proposal
**And** at the purchase step it parks and the resize is done outside the run; no agent spends money or holds the provider's token

**Given** the server's public address is known
**When** the story reaches the DNS step
**Then** it prompts the owner to add the DNS record for `demo` on `ocudocket.com`, pointing at that address; this is the owner's step, and the story does not carry it out
**And** the DNS records for `demo`, `@` and `www` on `ocudocket.com` already point at the server, so the story records that and prompts no one [AMENDED 2026-12-02, Story 18.2, orchestrator ruling U-30: demo-host brief]
**And** Caddy is started for `demo.ocudocket.com` only once the record resolves, because automatic TLS cannot issue a certificate before then, and the demo then answers at `https://demo.ocudocket.com/` with a valid certificate

**Given** the demo is up
**When** a visitor passes the gate and presses "Enter the demo"
**Then** Sam's screen opens with the guide on, signed in as "Demo visitor" (FR-36)

**Given** the demo is running
**When** the server restarts, or the container stops with a crash
**Then** the demo comes back by itself with no one acting, through the restart policy `unless-stopped` and the Docker service starting with the server (AR-22, FR-38)
**And** the story records the time from the restart to a working Sam's screen
- DW-77: Record the demo host's Docker Engine version at deploy; if it is older than 26.0, add a check that outside names do not resolve from the instance's internal network (ledger; routed by cr 2026-12-03)
- DW-100: At the first deploy, run the live re-checks: time the daily install on the demo server and set {n} from it (moved from Story 18.5 by U-44), re-check the restart seconds (18.3), install the host check's cron line and record the server's free space, cron and docker group (18.4) (ledger; routed by spec_gate 2026-12-03)

### Story 18.3: Serve the "starting fresh" pages and the dashboards-busy page

As a visitor to the online demo,
I want a plain page that says what is happening when the demo restarts or the dashboards are full,
So that the demo never looks broken and I return to where I was by myself.

**Requirements:** FR-34 (the demo's "starting fresh" page), FR-37, FR-38 (dashboards used up), AR-90, AD-24, UX-DR109, UX-DR114

**Acceptance Criteria:**

**Given** the instance behind the proxy is restarting
**When** a browser asks for a page under `/ocudocket/`
**Then** the proxy serves the short "starting fresh" page at the address that was asked for, with no redirect: "The demo is starting fresh. This takes a few seconds. This page goes on by itself." (working default, UX-DR109)
**And** the page tries again by itself and reloads that same address once the instance answers, so the tab returns to the view it was on, still signed in (the tab's tokens are untouched)

**Given** a marker on the host, fixed by this story, says a daily install is running (the daily install sets it once it exists; this story's test sets it by hand)
**When** a browser asks for a page under `/ocudocket/`
**Then** the proxy serves the long form: "The demo is being installed again from scratch, as it is once a day. This takes about {n} minutes. Stay on this page: it goes on by itself.", with {n} taken from the demo's configuration and set from the install time measured on the demo server
**And** it goes on by itself in the same way as the short form

**Given** the instance is restarting
**When** an API path under `/ocudocket/api` is called
**Then** the proxy passes the error status through and serves no page, so the screen shows its failure notice and tries again (AD-24, UX-DR113)

**Given** a dashboard viewer path answers 403 because no license unit is free (E-70)
**When** the proxy receives that answer
**Then** it serves the page "The dashboards are busy. Try again in a minute. The KPIs on Sam's screen show the same figures."
**And** a 403 on any path outside the viewer's paths is passed through unchanged

**Given** the "starting fresh" pages and the dashboards-busy page [AMENDED 2026-12-02, Story 18.3, orchestrator ruling U-30: demo-host brief]
**When** a browser loads one
**Then** it carries `Cache-Control: no-store`, so no browser keeps it after the demo is back

**Given** the three pages
**When** they are opened in light and in dark mode
**Then** each is a sign-in-width column centered on canvas with the mark by mode, the wordmark, a display heading and one or two body sentences, loads nothing external, and keeps to the vocabulary rules of UX-DR148 and UX-DR149 (for example no "please", no "oops", and "starting fresh", never "restore")

**Given** a browser has Sam's screen open on the demo and a restore happens
**When** the story watches the seconds of the restart from the proxy and from the screen
**Then** it records what each sees (the spine's "Confirm" item for the online demo) in the architecture addendum
**And** after the restart the tab is still signed in on the same view, and the banner "The list has started fresh. Earlier decisions and the decision log are cleared." shows once (Epic 1's shell, UX-DR114)

### Story 18.4: Run the host check: restore when due, start when stopped

As a visitor to the online demo,
I want the decision list to start fresh by itself a few minutes after the last change,
So that I am not left with nothing to decide, and nobody has to reset the demo by hand.

**Requirements:** FR-37, FR-38 (comes back and starts fresh), AR-91, AR-77, AD-12, AD-14, AD-24, UX-DR137

**Acceptance Criteria:**

**Given** the host check in `demo/` runs each minute from the host through the proxy's own network
**When** it reads `/ocudocket/sign-in.json` and signs in with the shared account, then reads the status call
**Then** it runs `reset.sh` when the instant the list next starts fresh is not later than the server's time in the same answer
**And** it holds no interval and reads no clock of its own (AD-14)

**Given** nothing has changed since the install or the latest restore
**When** the host check runs
**Then** the status call says nothing is due and no restore happens

**Given** an Approve, a Confirm or a minimum-days change has been applied or has failed
**When** 10 minutes pass after the latest such press (`OCUDOCKET_FRESH_AFTER`), or 30 minutes after the first (`OCUDOCKET_FRESH_CAP`), whichever comes first [AMENDED 2026-12-16, owner decision epic-30-demo-reset: 5 -> 10 minutes; Story 30.2]
**Then** the host check runs a restore within its next run, and afterward the status call shows a new reset number and nothing due
**And** a refused press, a feed command and a reconcile never make a restore due (tested by a press that is refused, and by waiting through feed commands with nothing pressed)

**Given** the container has stopped
**When** the host check runs
**Then** it starts the container, and the demo starts fresh by FR-37's rule (a restore is due if a counting press was made since the saved copy)

**Given** refused requests write audit records on the demo (E-73)
**When** the host check runs
**Then** it also reads the volume's free space and alerts the owner when it falls below a threshold the story sets and records

**Given** a restore or a start has just run [AMENDED 2026-12-02, Story 18.4, orchestrator ruling U-30: demo-host brief]
**When** the host check sees the demo answer again
**Then** it checks that the product's scheduled task and OcuDocket's timers are running and not suspended and that the heartbeat moves, and alerts the owner otherwise

**Given** the host check and every other host tool in `demo/`
**When** they run
**Then** they run as the host's deploy user, never under `sudo`, and every file they write stays owned by that user

**Given** the host check
**When** its behavior is tested
**Then** a test runs it against a local stack with the demo setting on and short intervals set through `OCUDOCKET_FRESH_AFTER` and `OCUDOCKET_FRESH_CAP`, and checks restore-when-due, nothing-when-not-due and start-when-stopped
**And** the host check writes a log line for each action it takes, with the time, and writes nothing that reveals a password

**Given** a visitor on the online demo
**When** they use every page and call the proxy passes
**Then** nothing offers or performs a reset: `reset.sh` on the host is the only writer of the restore flag, and no page, API call or dashboard path writes it or reaches the host check (FR-37)
**And** the test checks that calls other than a press leave the reset number and the "starts fresh" time unchanged, and that a press only sets that time by FR-37's rule

### Story 18.5: Install the demo again once a day on a new volume

As a visitor to the online demo,
I want the demo installed again from scratch once a day at a quiet hour,
So that its saved copy is never much more than a day old and the product's own daily tasks never age it.

**Requirements:** FR-37 (daily install), AR-91, AR-25 (reset number never repeats), AD-12, AD-24, UX-DR109 (long form)

**Acceptance Criteria:**

**Given** the demo's configuration names an hour for the daily install (the release procedure names its value, Epic 30)
**When** the host check runs at or after that hour and finds nothing due, or a restore due
**Then** it installs again on a new volume, in place of that restore, and only once that day

**Given** the daily install is running
**When** a visitor opens the demo
**Then** the host check has set Story 18.3's daily-install marker, so the proxy serves the long form of the "starting fresh" page, and it clears the marker when the install ends
**And** the earlier volume is kept until the new one is ready

**Given** the new install becomes ready
**When** the host check switches to it
**Then** the demo serves from the new volume, the status call shows a reset number that is later than any before (it starts at the capture's time, AR-25), and the earlier volume is removed only after the switch

**Given** the new install stops with a failed check, or is not ready within a time the story sets
**When** the host check sees it
**Then** it goes back to the earlier volume, the demo answers as before, and the owner is alerted

**Given** the demo's instance has no route to GitHub [AMENDED 2026-12-02, Story 18.5, orchestrator ruling U-30: demo-host brief]
**When** the daily install loads the supplied dataset
**Then** it reads a copy on the host, fetched once at the pinned commit and checked against the manifest's SHA-256, and still checks each file before loading (U-7, U-26); on the demo this replaces the install's fetch from github.com
**And** after the switch the host check runs Story 18.4's check of the scheduled task, the timers and the heartbeat

**Given** the daily install on the demo server
**When** the story times it
**Then** the measured time sets {n} in the long form's wording, and the time is recorded with the story
- DW-80: The daily install's host check removes the daily-install marker on every exit path (success, failure, timeout, roll-back), with a test for each (ledger; routed by harvest 2026-12-03)
- DW-90: A host-check run hung on a docker call alerts instead of skipping silently (a timeout or a lock-age alert), including the calls the 18.4 review added (ledger; routed by harvest 2026-12-03, widened by cr)
- DW-91: A restore that keeps failing backs off instead of restarting the instance every minute (ledger; routed by harvest 2026-12-03)
- DW-92: A start whose status read timed out still gets its post-check on a later run (a pending marker), as the 18.4 review widened it (ledger; routed by harvest 2026-12-03)

### Story 18.6: Tell the owner from outside when the demo is down

As the owner,
I want a check outside the server that tells me when the online demo does not answer or its saved copy is too old,
So that I learn of a broken demo before a juror does.

**Requirements:** FR-38 (outside check), AR-92, AD-24

**Acceptance Criteria:**

**Given** a scheduled job in the repository's CI, owned by this epic
**When** it runs on its schedule
**Then** it calls the demo from outside, passes the gate while the gate is on, reads `/ocudocket/sign-in.json`, signs in with the shared account and reads the status call

**Given** the demo does not answer, or the sign-in or the status call fails
**When** the job runs
**Then** it alerts the owner, by the means the story fixes and records

**Given** the status call answers
**When** the time the saved copy was taken is more than 36 hours before the server's time in the same answer
**Then** the job alerts the owner

**Given** the weather source fails silently [AMENDED 2026-12-02, Story 18.6, orchestrator ruling U-30: demo-host brief]
**When** the job runs
**Then** it alerts the owner when the newest good weather reading is older than a limit the story sets and records, or when the gateway has logged a run of non-200 answers from the weather source

**Given** the job's secrets (the gate password)
**When** the job is committed
**Then** they are CI secrets, never in the repository, and the job's output prints no password
- DW-88: Pick the owner's alert channel and make the host check's alerts (demo/log/alerts.log) reach it too (ledger; routed by spec_gate 2026-12-03)

### Story 18.7: Prove from outside that no account the image ships can get in

As the owner,
I want a release test that tries every account the image ships against the demo and finds each refused,
So that the demo's shared account is the only way in.

**Requirements:** FR-38 (no shipped account signs in; passwords), AR-92, AR-75, AD-16, AD-24, NFR-13

**Acceptance Criteria:**

**Given** the demo is up behind the proxy (Story 18.2)
**When** the release test runs from outside
**Then** on every path the proxy passes (`/ocudocket/`, `/ocudocket/api`, the viewer's paths) it tries to sign in as each account the image ships, with its shipped password, and to change that account's password
**And** every attempt is refused

**Given** the same test
**When** it runs on the demo's host, reading only
**Then** it checks that no password of those accounts has changed since the install

**Given** the shared account
**When** a visitor tries to change its password
**Then** the change is refused (AD-16)
**And** the release test also asks from outside for the platform's password-change page, in more than one encoding and letter case, and each request is refused by the proxy [AMENDED 2026-12-02, Story 18.7, orchestrator ruling U-30: demo-host brief]

**Given** the test is committed to a public repository
**When** its code, comments and messages are read
**Then** they state only what is checked (each shipped account is refused) and explain no weakness of an account or of the image (NFR-13, AR-75, AR-106)
**And** no shipped account is called "blocked"

**Given** the demo is up behind the proxy [AMENDED 2026-12-02, Story 18.7, owner ruling U-17]
**When** the release test asks from outside, signed in as the shared demo account and not signed in, for every EnsPortal page, the Analyzer, the Architect and paths under `/csp/sys`
**Then** each answers 404 or 403 through the proxy, while the IRIS BI user portal and dashboard viewer paths the dashboards need still open

**Given** the release procedure (Epic 30)
**When** a release is prepared
**Then** this test runs against the demo's new volume and must pass before the gate is turned off
- DW-74: Probe whether the dashboard viewer's broker path accepts a free MDX query from the shared demo account; if it does, escalate (ledger; routed by spec_gate 2026-12-03)

### Story 18.8: Measure 10 visitors and the dashboards' license on the demo

As the owner,
I want the demo measured with 10 visitors at once, some on a dashboard,
So that I know it stays within the 8 license units and 4 GB and an eleventh visitor still gets Sam's screen.

**Requirements:** FR-38 (measured before release; dashboards use up the license), NFR-9, AR-93, AR-66, AR-76, spine "Confirm" table (dashboards through the proxy; HTTP Basic through the proxy)

**Acceptance Criteria:**

**Given** this story waits for Epic 8 (the IRIS BI dashboards) to be merged and deployed to the demo
**When** a dashboard is opened through the proxy's allow-list in a browser
**Then** it renders with its figures, and the allow-list is corrected here if a resource the viewer needs was missing (Story 18.1)

**Given** 10 visitors at once on the demo, some of whom open a dashboard
**When** they use Sam's screen and the dashboards
**Then** the instance stays within its license units and the container within 4 GB of memory, measured and recorded
**And** an eleventh visitor still gets Sam's screen, because a token sign-in takes no license unit (NFR-9)

**Given** 10 and then 30 dashboard sessions opened through the proxy
**When** the units in use are read
**Then** the story records whether sessions that reach the instance from the proxy's one address share a unit and up to how many, and how long a unit stays held after a session ends

**Given** every license unit is held by dashboards
**When** another visitor opens a dashboard
**Then** that visitor gets the dashboards-busy page (Story 18.3), and Sam's screen still opens for the next visitor

**Given** a call with HTTP Basic on the API application, made through the proxy
**When** its license use is measured
**Then** the story records how many units it takes and for how long
**And** the result is given to the Contest Planner, because task check 2 on the demo shows the full command only if such a call holds a unit no more than a moment (AR-66, UX-DR98)

**Given** these results
**When** the story is done
**Then** each is added to the architecture addendum (AR-102), and a result outside the limits is raised to the owner before the release
- DW-97: Count the host check's sessions (the post-check's IRIS sessions, up to about 30 in the heartbeat wait) and its per-minute token call from the proxy's address in the license-unit measurement and the scheduled outside job's sign-in every 15 minutes (ledger; routed by cr 2026-12-03, widened by harvest)
- DW-114: Add the path that puts new code onto the running demo on a new volume (the 18.2 deploy refuses different code on a running demo) (ledger; routed by spec_gate 2026-12-03)
- DW-170: flake: install tier's license-control row (ci/install-tier/lib.sh) failed once with 'the sampler did not see the control's unit' (baseline 1, read 3, an unattributed '00' holder), then passed 83 of 83 on an unchanged rerun (ledger; routed by harvest 2026-12-04)
- DW-251: Dashboard sessions' license units are unexplained: about six sam sign-ins from one address exhausted the license (viewer 503), E-132 saw no sam unit, E-120 saw one; AD-16 says one unit per account and address (ledger; routed by merge_gate 2026-12-05)
- DW-269: Two Epic 18 test scripts exceed the 1000-line limit for scripts under ci/ (demo-host-check.test.sh 1679 lines, demo-deploy.test.sh 1002): split each under the limit (ledger; routed by integrate 2026-12-05)
- DW-228: The demo host's proxy must not time out a request before the IRIS web gateway's Server_Response_Timeout of 60 s (Story 9.1's press deadline of 45 s rests on it; 50 s since Story 33.6 [AMENDED 2026-12-13, Story 33.6, Planner ruling under delegation: DW-676], still 10 s under the 60 s) (ledger of Epic 9; routed by harvest 2026-12-05)

### Story 18.9: Check the demo route from outside, and alert on wrong figures

As a visitor to the online demo,
I want the demo script to work end to end on the real demo, across a reset with my browser open,
So that what I see is what a juror sees, and the owner hears when the demo shows wrong figures.

**Requirements:** FR-36, FR-37, FR-38, AR-92, AD-24, UX-DR158 (UJ-4), UX-DR114, UX-DR137, spine "Confirm" table (more than two presses at once)

**Acceptance Criteria:**

**Given** this story waits for Epic 12 (the "stop buying" decision) and for Epics 5 to 8 (the four task checks) to be merged and deployed to the demo
**When** a Playwright route check in Chromium passes the gate and presses "Enter the demo"
**Then** Sam's screen opens with the guide on, the header shows "List starts fresh" over "Not due", and the guide's marker sits on "Stop buying parts that are already covered"
**And** the check opens it, approves the recommended option, agrees in the large-amount step, and sees the decision leave the list with the count marked "Changed"
**And** the header then shows the time the list starts fresh (a time with its zone, no date, no countdown), and the decision log's new entry reads "By Demo visitor. Channel: Sam's screen."

**Given** the route check keeps its browser open after its press
**When** the host check restores the demo at the due time
**Then** a reload during the restart shows the short "starting fresh" page and returns to the same view, still signed in
**And** the open tab then shows the banner "The list has started fresh. Earlier decisions and the decision log are cleared." once, the header shows "Not due", and the decision list matches `expected/` again

**Given** two browsers signed in on the demo with the same decision open
**When** both press Approve
**Then** one is applied and the other gets the one refusal message, and the second browser's guide names the next open item

**Given** more than two presses at the same moment on the demo
**When** they are made
**Then** each is applied, failed or refused with no data left half-changed, and the result is recorded in the architecture addendum (spine "Confirm" table)

**Given** the scheduled job of Story 18.6
**When** it runs after this story
**Then** it also reads the four task checks and the decision list
**And** it alerts the owner when a task-check row is marked as a mismatch, or when the status call says nothing is due and the number of open decisions differs from the expected number, which the job works from the loaded kinds' `expected/` files, since no file states the count itself (AD-21)
- DW-125: Extend the outside check (demo/outside-check.py) to alert when the newest good weather reading is older than a limit the story sets and records (moved from Story 18.6 by U-49) (ledger; routed by harvest 2026-12-03)

**Given** the demo's secrets and its outside checks [AMENDED 2026-12-05, Story 18.9, owner conditions U-46, U-49, U-58 under delegation]
**When** the story's checks run
**Then** a check searches the deploy output, the host check's log, the CI logs it can read and every committed file, and finds neither the generated instance password nor any gate secret (U-46)
**And** the scheduled outside job never prints the gate password (masked and never echoed), its `outside.json` holds only counts and times (no host names, addresses, paths or account names), and a test shows 404 without the gate cookie both before and after the gate opens (U-49)
**And** the live release test of Story 18.7 runs only against the gated demo or a throwaway stack; nothing committed says how a shipped account could be taken over (names, check names, PASS or FAIL and counts only); a sign-in or password change that succeeds fails the run, is undone by `./reset.sh`, and is reported to the owner through the Contest Planner, never described in a public log (U-58)
- DW-320: A deploy config that drops DEMO_WEATHER_SERVICE (or empties OCUDOCKET_STEPS) sends nothing, so the host keeps the earlier value: send the name even when empty before switching the weather to nws (ledger; routed by harvest 2026-12-06)
- DW-188: Turning Superset on after a plain first install (COMPOSE_PROFILES=bi, run ./install.sh again) may leave ocudocket_bi uncreated: create it when Superset is first enabled on an existing install, or refuse with a plain line (install.sh is contended with Epic 7; ledger; routed by spec_gate 2026-12-06)
  [HELD 2026-12-08, orchestrator: held_BI_stretch; not built in Story 18.9; the ledger re-owned it to Story 18.10]

**Given** Epic 12's run-13 executor fix merged into the feature branch and deployed to the demo [AMENDED 2026-12-08, Story 18.9, orchestrator ruling U-137]
**When** the 172-row apply and the failed run with its put-back (the 172-set case of the executor's tests) run on the demo's stack
**Then** each elapsed time is recorded in the story's spec, and each is under 5 s
- DW-445: On the demo stack, after Epic 12's run-13 executor fix merges: run the 172-row apply and the failed run with its put-back and record the elapsed time; each must be under 5 s (ledger; routed by orchestrator 2026-12-08)

**Given** the demo's weather setting and its gateway [AMENDED 2026-12-09, Story 18.9, owner ruling U-82 under delegation]
**When** the story deploys the demo
**Then** the demo reads its weather from the National Weather Service API as Epic 7 built the feed, the gateway passes only the endpoints that feed calls with a generic User-Agent and refuses everything else, the deploy sends `DEMO_WEATHER_SERVICE` even when empty (DW-320), and the change is mirrored in the host's deploy notes outside the repository

### Story 18.10: Serve the Superset report read-only on the demo

As a juror on the online demo,
I want to open the Superset report behind the same TLS proxy and gate as the rest of the demo,
So that I can try the interactive BI report without installing anything.

**Requirements:** FR-49 as worded before its 2026-12-08 amendment (the Superset service: a product feature, never called the BI bonus), FR-38 (exposure), AD-24, NFR-13 [AMENDED 2026-12-04, correct course for the published BI bonus, orchestrator ruling U-64] [AMENDED 2026-12-08, owner BI decision relayed by the Contest Planner: Tableau is the BI route, as a stretch]

**Acceptance Criteria:**

**Given** Stories 8.5 and 8.6 are merged and the demo's stack includes Superset
**When** a visitor passes the gate
**Then** the proxy passes the Superset report's paths and nothing else of Superset: its admin, SQL Lab, database, dataset and user pages answer 404 or 403 through the proxy, and the outside check (Story 18.6) proves it
**And** the report opens read-only with a documented demo login or a read-only public role, and no Superset account can change a chart, a dataset or a database connection

**Given** the demo host's memory
**When** Superset runs beside the instance
**Then** the story measures the host's headroom with Superset idle and while the report is used, and records it

**Given** every Superset secret on the demo
**When** the story is merged
**Then** each lives only in the demo host's mode-600 env files, never in the repository

**Given** the demo's Superset [AMENDED 2026-12-05, Story 18.10, owner condition U-70 under delegation]
**When** a visitor reaches it
**Then** the visitor has only a read-only role with SQL Lab off, and the Superset admin password is never published
- DW-185: The iris service's env_file also passes SUPERSET_SECRET_KEY and SUPERSET_ADMIN_PASSWORD into the instance container's environment, where nothing reads them (ledger; routed by merge_gate 2026-12-05)
- DW-190: Story 18.10's DemoSetting.Secure must exempt ocudocket_bi, or it randomizes the read-only account's password and the demo's Superset connection fails (ledger; routed by merge_gate 2026-12-05)
- DW-319: ./install.sh pins COMPOSE_PROFILES=bi on a first run; Story 18.8's deploy-host.sh writes an empty COMPOSE_PROFILES line so a first deploy starts the proxy: replace it when Superset joins the demo overlay (ledger; routed by harvest 2026-12-06)
- DW-290: Owner conditions U-88, U-89, U-91: the Public role has no SQL Lab, dataset or database pages, other dashboard, table export or write; local installs bind Superset to 127.0.0.1; on the demo the outside check proves an anonymous visitor reaches only this report (SQL Lab, the API list endpoints and another dashboard id answer 403 or 404); the BI role has SELECT on SC_Data.SupplyShipmentLine and its other two tables only, pinned by a grants test; one test per refusal shows 403 for a caller not signed in, and one shows the report's own charts and filter still answer (ledger; routed by merge_gate 2026-12-06)
- DW-354: U-95 (owner, delegated): mask the instance's internal addresses (any container or private address) in the output of demo/units.sh and demo/capacity-test.py; the license hold and the 30-session measurement refuse to run inside the daily install hour and prove the units are back afterwards (ledger; routed by lead 2026-12-06)
- DW-362: U-95 fix-forward: mask the instance and container addresses already pushed in addendum rows E-120, E-122 and E-132 and the matching needle in ci/tests/addendum.test.sh (only those rows and that needle), and in the merged specs spec-1-13-* and spec-8-3-*; keep the invented test fixtures (ledger; routed by lead 2026-12-06)


### Story 18.11: Epic 18 burn-down

The burn-down gate's charter (Rule 17): the Epic 18 ledger entries a story can close now. The open entries outnumber the ledger cap (8), so the gate charters this story. The orchestrator ruled DW-393, DW-394, DW-395, DW-332 and DW-333 on 2026-12-06 (the Contest Planner's recommendations); Story 18.9 declined all nine for its size.

As the owner,
I want the demo's proxy, its update and its outside checks to close the gaps the earlier Epic 18 reviews left open,
So that the demo refuses what it should, survives a dropped session, and says plainly what it measured.

**Requirements:** AD-24 (the online demo); the owner's U-37 limits for any live step (gate on, the Coming soon page at `/`, no sudo, no spending, no DNS change, no other server)

**Acceptance Criteria:**

**Given** the chartered entries
**When** this story ends
**Then** each is closed by a test that fails before the fix, or declined with its reason in the spec; nothing outside `demo/`, `ci/tests/demo-*` and Epic 18's addendum rows changes; and the deploy to the gated demo and its outside check pass again
- DW-393: a passed Superset chart-data call is accepted only when its chart id and form data match one of the report's own saved chart queries; any other query on that dataset, a column-only one included, is refused (404 at the proxy, as for the blocked areas, or through Superset's role, whichever is smaller); a test sends a column-only query and expects the refusal, and the outside check gains that line (ledger; orchestrator ruling 2026-12-06, routed by burndown 2026-12-10)
- DW-394: each hash pattern of the proxy's Superset static pass is anchored to a fixed directory and a fixed file stem with only the build hash variable; no pattern matches across directories or takes an open extension; a test asks for an unlisted file in the same directory and expects 404 (ledger; orchestrator ruling 2026-12-06, routed by burndown 2026-12-10)
- DW-395: every passed POST path gets a 10 s body-read time limit and a body size cap sized to the report's largest real request; a test with a slow body expects it to be cut off (ledger; orchestrator ruling 2026-12-06, routed by burndown 2026-12-10)
- DW-332: an update notices a changed dataset by its checksum and reloads it (ledger; orchestrator ruling 2026-12-06, routed by burndown 2026-12-10)
- DW-333: an update survives a dropped ssh session: it runs detached on the host and logs to a file, and the next run resumes it or reports it unfinished (ledger; orchestrator ruling 2026-12-06, routed by burndown 2026-12-10)
- DW-81: for about 0.6 s of each restart a page under /ocudocket/ gets the instance's own 500, not the short starting-fresh page: count an upstream 500 on a page path as restarting (an API path keeps it) (ledger; routed by burndown 2026-12-10)
- DW-95: keep the host check's Bearer token off every command line inside the proxy container, or scope Story 18.4's AC 7 to the docker command with the reason (ledger; routed by burndown 2026-12-10)
- DW-74: settle whether the dashboard viewer's broker path accepts a free MDX query from the shared demo account, with a probe whose detail stays out of the public tree; refuse it at the proxy if it does (ledger; routed by burndown 2026-12-10)
- DW-82: the demo's Docker tests (`demo/tests/*.test.sh` with their Chromium specs) run in no CI workflow: give them a recorded local run the release procedure names, or a CI job, whichever fits the hosted-run budget (ledger; routed by burndown 2026-12-10)

## Epic 19: The guide's Part 1, the demo script

A juror or visitor follows the demo script: open the decision the guide names, read its recommendation, approve it, and open the decision log, then moves on to the four tasks and finishes the whole guide in 5 minutes or less.

### Story 19.1: Add Part 1's four steps and the item the guide names

As a visitor to the online demo,
I want the guide to name one open item, mark its row, and take me through opening it, reading its recommendation, approving it and opening the decision log,
So that I complete one real decision in about two minutes without being told where to press.

**Requirements:** FR-47 (Part 1, named-item order), FR-36 (demo script); AR-84; AD-2, AD-18; UX-DR38, UX-DR55, UX-DR56, UX-DR57, UX-DR58, UX-DR62, UX-DR141

**Acceptance Criteria:**

**Given** Epics 12 to 17 are merged (the full route needs the shipping rule, the pack-first list and Settings too), with the guide frame of Epic 4 and the step events of Epics 11 and 17
**When** this story adds one `guide` file for each of steps 1 to 4 (new files only, in the screen area folders AD-2 places them in) and the guide's named-item order as one configuration list
**Then** Part 1, "Try a decision · about 2 minutes", shows its four steps: 1 "Open the largest decision", 2 "Read the recommended option", 3 "Approve it", 4 "Open the decision log", with no edit to another epic's files [AMENDED 2026-12-12, Story 19.1, unattended ruling U-213 (veto window): except three narrow edits to merged frame files: the strip publishes its one load as a root `StripAnswer` (`web/src/app/strip/todo-strip.component.ts`), the guide strip's row wraps (`web/src/app/guide/guide-strip.component.css`, DW-346) and the print stylesheet hides the "Next step" pill (`web/src/styles/print.css`, DW-492)]

**Given** the named-item order `stop-buying`, `short-today`, `order-short-parts`, `move-suppliers`, `remove-expired-stock`, `chase-overdue-shipments`, `shipping-rule`
**When** the guide picks its item
**Then** it names the first item in that order that is open (approvable or confirmable) and loaded, skipping settled, confirmed and failed items and the pack-first list, and a kind not yet built is simply absent
**And** the "Next step" marker shows on that item's row through Epic 11's slot while one of steps 1 to 3 is current and the guide is on, and nowhere inside an open view

**Given** a fresh must-ship list
**When** the home view first loads with the guide on
**Then** step 1 is current and its "Next" line reads "Open the largest decision: Stop buying parts that are already covered." (two lines at 1024), and the marker is on that row
**And** for a later place it reads "Open the next decision: {title}." or "Open the next job: Remove expired stock."

**Given** the steps' done conditions
**When** the step events arrive
**Then** step 1 is done when a decision is open, a job's rows are open, or Confirm is pressed in a job whose rows are closed (which completes steps 1 and 2 together); step 2 when Approve or Confirm is pressed; step 3 when that Approve or Confirm is applied, whatever option; step 4 when the decision log is open after step 3
**And** step 2 reads "Read the reason and the notes, then approve." ("Read the reason, then approve." with no note; "Read what it will do, then confirm." for a job), step 3 "Approve it." or "Confirm it.", and step 4 "Open the decision log." with "Open it", which only opens the log

**Given** the guide's buttons and labels
**When** any is pressed
**Then** none approves, confirms, agrees, changes a selection or moves the reader except by opening the view asked for; steps 1 to 3 have no button and their labels are not controls; step 4's label opens the decision log

**Given** the named item is no longer open while one of steps 1 to 3 is current
**When** the next answer shows it settled elsewhere, failed or gone
**Then** the line names the next open item and the marker moves to its row, while during the large-amount step, an action in progress or after a failure, refusal or no answer the line is unchanged

**Given** changes are stopped
**When** the guide renders
**Then** the line of the current step is unchanged, steps 2 and 3 wait, and steps 5 to 8 still open their checks

**Given** tier 1 tests of the guide files and the order list
**When** they run
**Then** they cover each place in the order, the job wordings and each done condition, and the strip keeps its measured height with every "Next" line but step 1's within about 45 characters
- DW-346: Epic 4's guide strip fits a 320 px page with the guide on (today its Next line is 327 px and its push button 367 px, so the opened decision scrolls sideways at 320 px in the default setup) (ledger; routed by merge_gate 2026-12-06)
- DW-447: The guide quotes the engine's figures as the screen shows them, never a hand-worked PRD figure ($31,661 and $96,135, U-134) (ledger; routed by orchestrator 2026-12-08)
- DW-492: The print stylesheet hides the guide's "Next step" pill on a decision or job row, now that the guide marks a row on the real home view (ledger; routed by spec_gate 2026-12-12)

### Story 19.2: Go on to the four tasks when nothing is open, and finish with what was seen

As a juror,
I want the guide to tell me when nothing is open, take me on to the four tasks, and end by restating what I did,
So that the route never stalls and its finish tells me what the demo showed.

**Requirements:** FR-47 (nothing open, finish), FR-36; AR-84; UX-DR59, UX-DR60, UX-DR61, UX-DR62

**Acceptance Criteria:**

**Given** nothing in the guide's order is open on the online demo
**When** the guide renders
**Then** the "Next" line reads "Everything has been decided." with the field "List starts fresh" and the time from the status call, there is no marker, and "Open it" opens the first task check not yet done

**Given** nothing in the order is open on a local install
**When** the guide renders
**Then** the "Next" line reads "Everything has been decided. The README says how to reset."

**Given** nothing is open
**When** the reader works through steps 5 to 8
**Then** steps 1 to 4 stay as they were, the current step is the first of Part 2 not done, and if an item opens again Part 1 goes on from the step it had reached

**Given** the list has started fresh during the route
**When** the guide renders
**Then** it stays on its step, the named item is "stop buying" again if one of steps 1 to 3 is current, and nothing of the guide's progress is cleared

**Given** all eight steps are done, or Part 2 is done with nothing open
**When** the finish shows (Epic 4's finish state)
**Then** its "what was seen" sentence comes from Part 1's recorded result: "You approved "{title}". {Figure} went from {before} to {after}. The choice is in the decision log."; "You approved "{title}" and kept things as they are. The choice is in the decision log."; "You confirmed "{title}". {Figure} went from {before} to {after}. It is in the decision log."; the result's own sentence where it names no figure; or "No decision was open to try on this visit. You checked the four tasks."
**And** after a fresh list since that Approve or Confirm the log sentence gives way to "The list has started fresh since then.", and the finish says once "Every recommendation here comes from stated rules, with no AI model."

**Given** Part 1's catalog entries and guide files
**When** the finish needs them
**Then** this story adds them as new files only, and Epic 4's finish renders Part 1's lines from these `guide` files and the recorded results; this story edits no Epic 4 file

**Given** tier 1 tests
**When** they run
**Then** they cover both "nothing open" lines, the resume of Part 1, every finish variant and the fresh-list sentence

### Story 19.3: Test the whole guide route in a browser, clean and from a used list

As a juror,
I want the guide's whole route tested end to end on a real stack, on a fresh list and on a list another visitor has used,
So that the route I follow works as the README promises, whatever state I find it in.

**Requirements:** FR-47, FR-36, FR-3, FR-8, FR-9, FR-19; NFR-10; AR-95; AD-22; UX-DR155, UX-DR158, UX-DR160

**Acceptance Criteria:**

**Given** a stack started by `ci/stack.sh` with build step 2a switched on, starting from a restore, and the browser tier (Playwright, Chromium) at 1024 by 768
**When** the clean-route test signs in and follows the guide
**Then** it reads the as-of date, "2 decisions" and the first row without scrolling; opens the marked "Stop buying parts that are already covered"; approves, agrees to "Agree to cancel 172 lines worth $343,457.50", sees the progress line within 1 s and the home view within 20 s of agreeing [AMENDED 2026-12-13, owner decision U-245; replaces: "the home view within 10 s"; the largest Approve, stop buying all lines (`stop-buying__all`, 172 lines), has its own bound: its result within 20 seconds, timed from agree to the result notice; basis (Story 3.5's rule): 0.33 CPU, 10 runs on c9b14232, max 15.436 s, median 13.70 s, x 1.25 rounded up to the next 5 s = 20 s (29.6% headroom); every other decision keeps 10 seconds in 9 cases out of 10] with "Done. You canceled 172 purchase order lines. Value on order for covered parts: $415,894.50 → $72,437.00." and the count marked "Changed"; presses "Open it" and finds the new entry first [AMENDED 2026-12-16, Story 30.18, newcomer finding B2]
**And** it then opens task checks 1 to 4 through "Open it", runs the example in task check 2, sees every row "Matches the README", and reaches the finish with the approved decision, its figure before and after, "Task checks: 4 of 4 match the README." and the rules statement

**Given** a used list, where another session has already approved "stop buying"
**When** the used-list test follows the guide
**Then** step 1 names "Open the next job: Remove expired stock.", the marker sits on the job's row, Confirm opens the large-amount step with "Agree to remove $19,302.50", and the done notice shows "Expired stock: 5,091 units → 1,766 units."
**And** in task check 4 the expired-stock row reads "Changed since the last reset" and the task still counts as matching, and the finish uses the job's sentence

**Given** the guide is hidden during either route
**When** the test hides and shows it with the header switch
**Then** no guide or contest wording shows while hidden, the steps keep tracking, and the route goes on from the same step when shown again

**Given** each route test
**When** it finishes
**Then** it records its duration in the test output, for the rehearsal's 5-minute (clean) and 7-minute (used list) targets, which the release rehearsal times by hand
- DW-648: Run `web/browser/guide-part1.spec.ts` (Story 19.1's stack spec) in an install tier on a stack started with steps `1 2a` (likely `ci/install-tier/settings.sh`), with this story's route specs; today no CI path runs it (ledger; routed by cr 2026-12-12)

### Story 19.4: Test the route across a reset with a browser open, with nothing open, and on the demo setting

As a visitor to the online demo,
I want the route to hold when the list starts fresh under my open screen, when everything is already decided, and on the demo's one-button sign-in,
So that the demo script works for every visitor, at any moment.

**Requirements:** FR-47, FR-36, FR-37 (screen side), FR-34; NFR-10; AR-81, AR-95; AD-12, AD-14, AD-22; UX-DR114, UX-DR158, UX-DR160

**Acceptance Criteria:**

**Given** a browser on the route after its Approve, on a running stack
**When** the test runs `reset.sh` with the browser open
**Then** during the restart the screen shows the failure notice with "Try again"; once OcuDocket answers, on the demo the tab is still signed in (it signs in again by itself), and on a local install the sign-in shows with "Your session ended. Sign in again. Nothing was changed."; after that sign-in the tab is on the same view, reloaded, and banner 2 "The list has started fresh. Earlier decisions and the decision log are cleared." shows once and goes at the next change [AMENDED 2026-12-13, Story 19.4, Rule 5 tier 1 under ruling U-22 (DW-45): a restore ends the old tokens on a local install (addendum E-114)]
**And** the guide stays on its step with its done steps kept, "stop buying" is open and named again, and the finish says "The list has started fresh since then."

**Given** a list where every item in the guide's order has been approved or confirmed
**When** the test follows the guide on a local install
**Then** the "Next" line reads "Everything has been decided. The README says how to reset.", "Open it" opens the first task check not done, and after Part 2 the finish reads "No decision was open to try on this visit. You checked the four tasks."

**Given** a stack installed with the demo setting on
**When** the test opens the sign-in and presses "Enter the demo"
**Then** the header shows "List starts fresh" over "Not due", the guide is at step 1 with the marker on "stop buying"; after the Approve the header gives a time; "Open it" shows the entry "By Demo visitor. Channel: Sam's screen."
**And** with nothing open the "Next" line reads "Everything has been decided." with the "List starts fresh" field

**Given** another session approves the named decision while the route is at step 2
**When** the test presses Approve
**Then** the home view reloads with the refusal message, and the guide names the next open item

**Given** an install on which decisions have been approved and a job confirmed, with an Approve still waiting in the product's issue flow
**When** `reset.sh` runs and the screen is usable again
**Then** nothing from before the reset is left waiting in the product: the product's issues, analyses and workflow records hold exactly what they held at the capture, and every decision, job and warning is listed and ready as on a fresh install (FR-34)
**And** the decision log is empty and the reset number has moved by one

- DW-45: Story 19.4's criterion 'once OcuDocket answers, the tab is still signed in on the same view' after reset.sh on a local stack cannot hold: a restore ends the old tokens (addendum E-114); amend it to the demo/local split ruled for Story 1.8 (U-22) (ledger; routed by lead 2026-12-02)
- DW-422: A settled, withdrawn or failed decision or job, and a product-failed recorded storm warning, is back open and listed with its capture-time issue after reset.sh; end-to-end across a reset is untested beyond listed-install check iii (ledger; routed by orchestrator 2026-12-07, tracker #9 check)
- DW-415: Observe 'To do and watch is unchanged' across a failed weather attempt in a cut-network browser case with steps 1 and 2a on (Story 20.3's feed-health spec runs only on --offline, where the strip is absent) (ledger; routed by merge_gate 2026-12-07)
- DW-654: Story 19.2's nothing-open stack spec copies helpers from Epic 17's spec; extend a shared browser helper when 19.4 adds its reset specs (ledger; routed by cr 2026-12-13)
- DW-660: Story 19.1's `guide-part1.spec.ts` starts from whatever state the tier left (no reset of its own); give it its own reset at start with DW-654's shared helper (ledger; routed by harvest 2026-12-13)

## Epic 20: Data feed health view

A person running OcuDocket sees how the weather feed is doing: errors by type, total errors and total attempts since the latest reset, built as a cube, a KPI and a place on Sam's screen (Ideas Portal idea DPI-I-772).

### Story 20.0: Epic 7 Deferred Cleanup

Epic 20's start-of-epic triage (retrospective `epic-7-retro-2026-12-06-run2.md` action items B-1, B-4 and B-5, the first run's `epic-7-retro-2026-12-06.md` action items A-3 and A-6, and ledger entry DW-254): the guard that keeps the shipped install's weather setting absent, the cube lock matched by status code with a test under a held lock, the restart wait sized against the weather attempt's worst case, and a fix pack of low findings, before Story 20.1 adds a cube that every feed command builds.

As a developer building OcuDocket,
I want the install's weather setting guarded, the cube-build lock retry matched by status code, the after-install restart wait sized for the weather item, and the small Epic 7 findings fixed,
So that the feed-health cube Story 20.1 adds is built through a lock retry that cannot miss, and the Epic 7 fixes cannot be undone with every check green.

**Requirements:** AD-5, AD-7, AD-20, AD-21, AD-22, AD-23; retrospective action items Epic 7 run 2 B-1 (R2-2), B-4 (R2-3), B-5 (R2-10, R2-11, R2-13), Epic 7 run 1 A-3 (findings 4 and 5) and A-6 (finding 11); ledger DW-254

**Acceptance Criteria:**

**Given** the shipped install files (`docker-compose.yml`'s iris service, the `Dockerfile`, and the files under `docker/`)
**When** `ci/tests/package-files.test.sh` runs
**Then** it fails on any `environment` entry of the iris service that names `OCUDOCKET_WEATHER_SOURCE`, and on any Dockerfile `ENV` or `docker/` line that sets it, a placeholder or an empty value included, and the failure is shown red by mutation (B-1, R2-2; DW-372)

**Given** a cube build that meets the cube's build lock
**When** `OcuDocket.BI.BuildCubes.Build` decides whether to retry
**Then** it matches the lock error by its status code, not by its text, and a tier 2 test holds a declared own cube's lock while `Recompute.BuildCubes(0)` runs and shows the retry, then the build once the lock is released (A-3, finding 4; DW-373); `src/OcuDocket/Flow/**` is not edited (contended): the test calls the Flow method, it does not change it

**Given** the after-install restart of a running weather item (`AfterInstall.StartItem`, `RestartItem` with `ChangesWait`)
**When** the weather attempt in flight is at its worst case (about 225 seconds: five requests of 45 seconds with their one retry; measure or restate it from `weather_feed.py` and `Flow/Weather.cls`, read only)
**Then** the stop wait used for the weather item is sized against that worst case, or the restart is bounded so an upgrade landing on a slow attempt does not stop on the weather message, and `ci/tests/install-sh.test.sh` budgets the restart's waits within the install's wait ceiling (B-4, R2-3, A-3 finding 5; DW-373); DW-341's serialization and re-enable stay with Story 30.3

**Given** `OcuDocket.Product.Issues`
**When** its header list and `IssuesTest`'s unreadable-table loop are read
**Then** both include `WaitsOnWorkflow`; a read that raises on an unreadable table is turned into a returned error where that can be done inside `Product/Issues.cls` without changing a `Flow` caller, otherwise the story records why under its Design Notes (DW-254)

**Given** the Epic 7 low findings kept as a fix pack
**When** this story ends
**Then** the header comment of `src/OcuDocket/Text/Humidity.cls` states the split as built (the tile's "Weather data from" and the check's "Recorded" label for the same data time) (R2-10; DW-374); the British-spelling lint in `ci/catalogs.py` also covers the British forms of optimize, customize, authorize, finalize, recognize, prioritize and summarize and the past tense "greyed", with a test (R2-11; DW-375); `Config.IsSet`'s failure when embedded Python cannot load names Python, not only `OCUDOCKET_WEATHER_SOURCE` (R2-13; DW-376); and the number pattern in `Product/HumidityFigures.cls` accepts a canonical value below 1 such as `.5`, with a test (finding 11; DW-377)

### Story 20.1: Count the weather feed's attempts and errors in a cube and a KPI

As the person running OcuDocket,
I want the weather feed's attempts and errors counted in the product's own cube and KPI,
So that the feed's health is measured by the product's features and can be shown anywhere.

**Requirements:** FR-31, AD-5, AD-20, AR-56, AR-57, AR-88, NFR-11

**Acceptance Criteria:**

**Given** Epic 7 is merged
**When** the story starts
**Then** the status of Ideas Portal idea DPI-I-772 is checked again before any work, and the story continues only if it is still a Community Opportunity
**And** if it is not, the story stops and the owner and the Contest Planner are told, with what the idea's page now says

**Given** the `OcuFeedEvent` records that the feed command writes (Epic 7), one per attempt, good or failed
**When** the feed-health cube is declared in `OcuDocket.BI` (named by the `OcuDocket<Subject>` convention) with its declaration class in `OcuDocket.Ops`
**Then** it counts every stored feed event, with no as-of levels, and splits failed attempts by the outcome types `OcuFeedEvent` records (Story 2.3): no answer, a refused connection, an answer that could not be read
**And** OcuDocket's one cube-build method builds it in every command that recomputes, a feed command included (AD-5)

**Given** the cube
**When** a KPI named by the `Ocu<Name>` convention is declared over it in the product's KPI framework
**Then** its raw figures give the attempts, the errors and the errors of each type as counts, with no percentage and no share (AD-4)
**And** the KPI is read only through the one reader of KPI raw figures in `OcuDocket.Product`

**Given** a fresh install or a restore
**When** the KPI is read before any fetch
**Then** it reads 0 attempts and 0 errors, because the saved copy holds no feed event (AD-20)

**Given** a tier 2 test that sends feed commands with good and failed attempts of each type
**When** the KPI is read
**Then** each count equals the number of `OcuFeedEvent` records of that outcome read by SQL
**And** the declarations name `STEP = "health-view"`, so with that step switched off nothing of this story is loaded
- DW-259: [AMENDED 2026-12-06, Story 20.1, orchestrator ruling U-113: every feed event is kept, so AD-20, FR-31 and Story 20.2's "counting since the latest restore" stand; only feed messages and weather-source readings are pruned] Feed messages and weather-source humidity readings older than 14 days are pruned on a schedule, and the humidity cube build's newest-reading lookup runs once per source and type per build instead of once per fact [AMENDED 2026-12-06, Story 20.1, unattended ruling (decide, U7 step 1): no documented call adds an index (AD-8), so the lookup is reshaped instead] (a never-reset install grows by about 144 events, 170 readings and 2 MB of feed messages a day, and the build time grows with the square of the rows) (ledger; routed by merge_gate 2026-12-06)

**Given** the prune of DW-259 (owner ruling U-107, 2026-12-06: keep, prune at 14 days; narrowed by orchestrator ruling U-113: feed events are kept)
**When** it runs on an install left running past 14 days
**Then** the recorded sample's readings and the storm warning that task check 3 uses are never pruned, whatever their age, so task check 3 still works
**And** a test with rows aged 15 days shows the prune and shows task check 3 still passing [ADDED 2026-12-06, Story 20.1, owner ruling U-107]

**Given** a throwaway stack with the supplied dataset and the feed at a stand-in source
**When** feed commands run before and after this story's cube and prune
**Then** each feed command's cube build time is measured and recorded in the spec, with its growth over a day of attempts (Epic 7 retrospective action item A-4, finding 6; DW-378) [ADDED 2026-12-06, Epic 20 retro review]

### Story 20.2: Serve the health view through the `Feeds` API area

As a developer (an API or MCP caller),
I want one documented call that returns the weather feed's health,
So that Sam's screen and any other client read the same counts.

**Requirements:** FR-31, FR-41 (the health view call), AR-61, AR-62, AR-63, AD-14, AD-15, AD-20

**Acceptance Criteria:**

**Given** Story 20.1 is merged
**When** the contract file for the `feeds` area is added to `contract/` before either side is built
**Then** it declares `/ocudocket/api/v1/feeds`, returning the envelope with, under `data`, the feed's plain name, the instant counting started (an ISO 8601 UTC instant), the attempts, the errors, and one count for each error type that has any, each a figure with its display text and raw value
**And** it declares the one-line states for no attempt yet and for no error, as sentences from the catalog

**Given** the `OcuDocket.Api.Feeds` area class, extending `OcuDocket.Api.Area` with the prefix `feeds`
**When** a signed-in caller calls it
**Then** it answers from the KPI through the one KPI reader, and "counting since" is the time of the latest restore, or of the install where there has been none
**And** every sentence comes from the area's catalog class (a subclass of `OcuDocket.Text.Catalog`), and every error has the one shape of `code` and `message`

**Given** no attempt has been made
**When** the call answers
**Then** it gives the sentence "No attempt has been made yet." and no counts by type

**Given** attempts have been made and none failed
**When** the call answers
**Then** it gives the attempts and "No attempt has failed." and no counts by type

**Given** a call with no sign-in
**When** it reaches `/ocudocket/api/v1/feeds`
**Then** the platform answers a bare 401

**Given** the step `health-view` is switched on
**When** the status call answers
**Then** its features list includes the `feeds` path prefix, and with the step off the area is not loaded and the call answers as an unknown path
**And** tier 2 tests cover each state above against a live instance

### Story 20.3: Show "Data feed health" on Sam's screen

As the person running OcuDocket,
I want to open "Data feed health" from Other views and read the weather feed's attempts and errors,
So that I can tell whether stale humidity figures come from a failing feed.

**Requirements:** FR-31, UX-DR108, UX-DR83, UX-DR39, UX-DR156 (UJ-2 failure path), UX-DR118, NFR-4, NFR-5, NFR-16 (README part of FR-31)

**Acceptance Criteria:**

**Given** Story 20.2 is merged
**When** a screen area folder for the health view is added under `web/src/app/` (its name is the story's), with its routes file and its home-view slot
**Then** the generators collect its route and its `view-entry` "Data feed health", which shows last under "Other views", after "Dashboards", with the guide on or off
**And** it calls nothing outside the generated client

**Given** the `feeds` path prefix is absent from the status call's features
**When** the home view shows
**Then** "Data feed health" is absent, with no disabled entry and no empty space (UX-DR118)

**Given** the view opens
**When** it has loaded
**Then** it shows the back-link "Decision list", the title "Data feed health" in display-lg, and one container with one row: "Weather feed" in body-strong, then readings side by side as labels over values: "Counting since" over the date and time (by the shell's clock helper), "Attempts", "Errors", then "No answer", "Connection refused" and "Answer that could not be read" for each type that has any
**And** it shows counts only, no share and no duration, and the readings wrap where the row is narrow

**Given** no attempt yet, or no error
**When** the view shows
**Then** one empty-state line in ink-muted takes the place of the counts by type ("No attempt has been made yet." or "No attempt has failed."), and no empty table shows (UX-DR39)

**Given** the view is open
**When** the state version moves after a feed command
**Then** the shell refetches it in place and the counts update without a reload
**And** while it loads, a `progress-line` stands where the row will be, and a failed load shows the failure notice with "Try again"

**Given** a stack whose weather source cannot be reached (the story records how the test makes it unreachable)
**When** a browser test in Chromium waits for two attempts
**Then** "To do and watch" is unchanged, the humidity tile keeps its last reading with its source and time, and the health view shows the attempts, the errors and the errors of the matching type (UJ-2 failure path)

**Given** the view in light and dark mode at 1024 px and at 200% text
**When** component tests and the browser test run
**Then** text is at least 18 px for values and 16 px for labels, contrast meets WCAG 2.1 AA in both modes, and nothing is cut

**Given** the README text for the health view
**When** its file is added under `docs/readme/`
**Then** it says what the health view counts and since when, quotes idea DPI-I-772 and links to it (FR-31), and the README check passes
- DW-366: The install-probes timeout budget does not count the --screen case's new decision-list.spec.ts (feature-added); measure screen_seconds and add a budget line (ledger; routed by x0 2026-12-06)
- DW-368: web/src/app/shell/changed-figures.spec.ts:87 'draws the fill again for a figure that a second answer moves while it is still marked' timed out at 5000 ms on the hosted runner in runs 47688561112 and 47694364685 and passes locally: make its wait (or the component's timing, web/src/app/shell/changed-figures.ts) deterministic on a slow machine, not only a longer timeout (ledger; routed by orchestrator 2026-12-06)
  - Condition 1: run changed-figures.spec.ts in the Linux Playwright container with the CPU throttled, or at least 20 times in a row: it passes every time, and fails with the old wait (the mutation); record it in the spec's Verification and the cycle log [ADDED 2026-12-06, orchestrator ruling]
  - Condition 2: before Epic 20's completion contract, the whole static job runs locally in the Linux container (the same steps as ci.yml's static job), with its result and minutes reported (only one hosted run is left for feature work) [ADDED 2026-12-06, orchestrator ruling]

### Story 20.4: Epic 7 warning fixes: two-fetch withdrawal and round-down humidity

[ADDED 2026-12-07, fix-forward story, orchestrator ruling on owner answers U-110 and U-111 (both under the owner's delegation)] [AMENDED 2026-12-07, Story 20.4, orchestrator ruling (C) with (A), veto item U-120: this story is U-111's round-down only; U-110's two-fetch withdrawal moved to Story 20.5] Humidity figures shown beside a "{n}% or more" rule are rounded down so the figure agrees with the rule.

As the person running OcuDocket,
I want humidity figures that never read as meeting a rule they do not meet,
So that the tile, task check 3 and the README agree with the rule they sit beside.

**Requirements:** FR-22, FR-26, FR-30; owner answer U-111

**Acceptance Criteria:**

**Given** a humidity figure shown beside a "{n}% or more" rule (the humidity tile, task check 3, and the README's answer row)
**When** the figure is not a whole percent
**Then** it is rounded down to a whole percent, so 89.58 shows as 89%, and a test pins it in each of the three places (U-111)
**And** task check 3 keeps passing, and the recorded sample's warning is unchanged (FR-30)
- DW-390: A recorded reading under the threshold reads as the threshold: 89.58 is served as 90% next to the rule 90% or more (ledger; owner reversed veto U-111; routed by orchestrator 2026-12-07)

### Story 20.5: Withdraw a live storm warning only after two good fetches in a row no longer hold it

[ADDED 2026-12-07, split from Story 20.4, orchestrator ruling (C) with (A), veto item U-120, on owner answer U-110 (under the owner's delegation)] A live storm warning survives one dropping forecast: the stored readings keep the previous good fetch's forecast rows, so the storm warning's module can see that the previous fetch held the period.

As the person running OcuDocket,
I want a live storm warning to stay until two good forecasts in a row no longer hold its humid period,
So that one changed or odd forecast cannot drop task 3's warning until a reset.

**Requirements:** FR-22 [AMENDED 2026-12-06, Story 20.4, owner ruling U-110], FR-26, FR-30, AD-1, AD-3, AD-27; owner answer U-110; orchestrator ruling U-120

**Acceptance Criteria:**

**Given** the weather feed's good fetches
**When** their forecast rows are stored
**Then** the stored readings keep the previous good fetch's forecast rows beside the newest ones, and `OcuDocket.Product.FeedRetention` bounds them: it keeps the forecast rows of the newest two good fetches and, for each past hour, the newest row that holds it; every other weather-source forecast row is pruned (U-120)
**And** no `src/OcuDocket/Flow/**` class is edited beyond what an orchestrator ruling grants, AD-27 and AD-1 stand as written, and the recorded sample's readings are never pruned (U-107)

**Given** a live storm warning from the weather source that is open or confirmed
**When** one good fetch no longer holds its humid period
**Then** the warning is not withdrawn
**And** when the next good fetch holds the humid period with the same start again, the warning is still the same open or confirmed record, and a test shows exactly this sequence (one dropping fetch, then one that shows the period again) (U-110)

**Given** a live storm warning
**When** two good fetches in a row no longer hold its humid period
**Then** it is withdrawn, as before, and once withdrawn it does not come back before a reset (AD-27); a humid period that has passed is withdrawn as before; the recorded sample's warning never leaves (FR-30)

**Given** the consequences the ruling states
**When** they are tested
**Then** only good fetches count toward "two in a row" (a failed attempt stores no forecast, so it neither drops nor keeps a warning), and a fetch that moves a period's start makes a new warning (FR-22), so for one fetch both the old and the new warning are live

[AMENDED 2026-12-07, Story 20.5, owner ruling U-120: the ruling is kept under the owner's delegation, with no AD change, on this condition]
**Given** the one fetch in which both an old warning and the new warning that replaces it (a fetch that moved the period's start) are live
**When** the home tile, task check 3 and the issue list show them
**Then** the home tile and task check 3 refer only to the newest warning
**And** the issue list labels the two so a reader can tell which replaced which, and a test covers a fetch that moves a period's start through all three places (U-120)
- DW-389: A live storm warning that one fetch drops is withdrawn and never comes back before a reset (ledger; owner reversed veto U-110; routed by orchestrator 2026-12-07)
- DW-400: WeatherTest.TestTheDeclarationsLeaveTheWeatherItemInTheProductionDisabled fails when the whole class runs (an earlier test leaves the item with a job) (ledger; routed by spec_gate 2026-12-07)

## Epic 21: The second dataset and its generator

A person installing OcuDocket chooses a generated second dataset with one setting and sees a decision list for it, showing the decisions come from rules.

### Story 21.1: Generate a whole dataset from a seed and a snapshot date

As a developer building OcuDocket,
I want a generator that writes a whole dataset in the supplied layout from a seed and a snapshot date, the same every time,
So that OcuDocket can show its decisions come from rules on data it was not fitted to.

**Requirements:** FR-39, SM-C3, AR-103, AR-5, AR-33, AD-1, AD-12, NFR-2

**Acceptance Criteria:**

**Given** Epics 12 to 19 are merged (step 2a complete, and Epics 18 and 19)
**When** the story starts
**Then** no work begins until the "Build Your Own Dataset" bonus is defined, and FR-39 has been re-read against that definition (SM-C3)
**And** if the definition asks for something FR-39 does not, or makes part of FR-39 unnecessary, the story stops and the difference is put to the owner with options and a recommendation, before any code is written

**Given** the generator in `python/ocudocket_tools/`
**When** it is given a seed and a snapshot date
**Then** it writes a folder with every file of the supplied dataset's layout (the 16 main files and the bill of materials, with the same file names and headers) and a manifest with the dataset's name, snapshot date, horizon, files and row counts (AR-33)
**And** it uses the Python standard library and what the image ships only, and nothing is installed with pip (AR-5)

**Given** the same seed and snapshot date
**When** the generator runs twice
**Then** the two folders are identical byte for byte, and a different seed gives different files (tier 1 test)

**Given** the generator
**When** it runs inside the instance
**Then** it runs in the instance's Embedded Python, reached through the `OcuDocket.Rules` bridge's entry point for a tool in `ocudocket_tools` (Story 1.10), and one command from the host starts it with a seed and a snapshot date
**And** this story edits no bridge file

**Given** a generated dataset
**When** the rules core is run over it through the CSV reader in `ocudocket_io` (tier 1)
**Then** it reads with no error, and detect returns at least one decision, so a decision list exists for it
- DW-177: figures() raises KeyError when a dataset lacks the SalesOrder, SalesOrderLine or SalesShipmentLine tables, stopping every step 1 figure for that dataset (second dataset, Epic 21, unverified) (ledger; routed by merge_gate 2026-12-05)

### Story 21.2: Commit one generated dataset with its manifest

As a juror,
I want one generated dataset in the repository that installs as input to OcuDocket,
So that I can see OcuDocket's decisions come from rules on data other than the supplied dataset.

**Requirements:** FR-39, AR-103, AD-21 [AMENDED 2026-12-13, U-238 (owner option B via the Contest Planner): the bonus is "Create your own dataset and use it as input to your application"; the second dataset has no reviewed expected answers, and its install skips the figure comparison only because it has no expected/ folder]

**Acceptance Criteria:**

**Given** Story 21.1 is merged
**When** one dataset is generated with a seed and snapshot date the story chooses and records
**Then** it is committed as a folder under `data/` with its manifest, with LF line endings
**And** no `expected/` files are written for it, and nothing in the repository says its figures were checked or reviewed [AMENDED 2026-12-13, U-238]

**Given** the committed dataset
**When** the rules core runs over its CSV files (tier 1)
**Then** it reads with no error and detect returns at least one decision
- DW-602: Before the dataset is committed, check it for a part that is short today and has two purchase prices (two distinct unit prices on its purchase order lines above quantity 0). Record the result in DW-602. If one exists, reopen DW-602 and bring it to the owner; never change the plug-in contract to fit it (ledger; reopen condition of owner answer U-198; planned by merge_gate 2026-12-11)
- U-209: The two accepted limits of the "move suppliers" plan are covered: a purchase order line that has no requested date of its own on an order that has none either, and a split line that is already part shipped. Either the generated dataset never produces them, or the plan handles them, with a test (condition 3 of owner answer U-209; planned by the orchestrator 2026-12-12)
- Epic 32 retro A-4 (U-240): stays on 21.2 under U-238: test_part_names runs on the generated parts [AMENDED 2026-12-13, Planner ruling]

**Restored criteria** [AMENDED 2026-12-13, owner (via the Contest Planner), reversing U-238: the full FR-39 scope is restored; the reviewed expected answers and the figure comparison for the second dataset are delivered fix-forward by Story 21.5; U-242, U-243 and DW-705 stand]:

**Given** the committed dataset (regenerated after the DW-705 fix)
**When** the rules core works its figures over the CSV files
**Then** they are written to its `expected/` files, one per owner as the layout requires (each loaded kind and area that has figures, for that dataset and its default as-of date), and nothing else in the repository states them

**Given** those `expected/` files
**When** a person reviews them once
**Then** the owner (or the person the owner names) records the review with the story, and the files are not regenerated afterward without a new review (S-7); public text may say the second dataset's figures are checked only once the review is recorded (this replaces the U-238 criterion "no `expected/` files are written for it")

**Given** the dataset and its reviewed files
**When** the tier 1 test runs
**Then** the rules core reproduces every figure in them exactly (check c)
**And** the rules core run over the CSV files and over the loaded tables agree (Epic 2's agreement check, on this dataset)

### Story 21.3: Install with the second dataset by one setting

As a person installing OcuDocket,
I want to choose the second dataset with one configuration value at install,
So that I see a decision list and its snapshot date for data the rules were not fitted to.

**Requirements:** FR-39, FR-32 (row-count checks), FR-48 (other data), AR-13, AR-15, AR-25, AD-12, AD-17, UX-DR95, NFR-16 (README part of FR-39) [AMENDED 2026-12-13, U-238 (owner option B via the Contest Planner): the bonus is "Create your own dataset and use it as input to your application"; the second dataset has no reviewed expected answers, and its install skips the figure comparison only because it has no expected/ folder]

**Acceptance Criteria:**

**Given** Story 21.2 is merged
**When** a Docker install is started with the `OCUDOCKET_` dataset value naming the second dataset
**Then** the installer loads it through the same path as the supplied dataset, with no change to code, and reports each row-count check against its manifest as it passes
**And** the figure comparison is skipped only because the dataset has no `expected/` folder, and the install says so in one plain line; a dataset that has an `expected/` folder is still compared [AMENDED 2026-12-13, U-238]

**Given** the install has finished
**When** Sam signs in
**Then** the header shows "Data as of" with the second dataset's snapshot date in full, and the decision list shows its decisions with that dataset's titles and figures

**Given** the four task checks with the guide on
**When** they open on the second dataset
**Then** each shows its figures and compares nothing, with the one muted line "The README's answers are for the supplied dataset as of Friday, December 11, 2026. This screen is on other data, so nothing is compared." (UX-DR95)

**Given** the second dataset
**When** a reset is run
**Then** the decision list starts fresh on the same dataset and as-of date, because both are part of the saved copy (AR-25)

**Given** an install tier test
**When** it installs the second dataset on a bare container
**Then** it checks the row counts, the install's one line that the figure comparison is skipped, the snapshot date in the status envelope, and that the decision list is not empty
**And** on that install each of the five kinds either lists at least one decision or states its own no-decision reason, and no call answers 500 [AMENDED 2026-12-13, U-238]
**And** the generator itself runs inside the instance in that test and its output for the committed seed equals the committed folder

**Given** the README text for the second dataset
**When** its file is added under `docs/readme/`
**Then** it says how to generate a dataset and how to install with it, and gives one line that makes another dataset from a different seed (FR-39), and the README check passes
**And** it claims only that the second dataset installs by one setting and yields its own decision list from the same rules, and never that its figures are checked or reviewed [AMENDED 2026-12-13, U-238]
- DW-137: Next-expiring call: an asOf before 1840-12-31 answers 500 internal when a lot qualifies (Formatter.Date refuses it), though the spec, AD-5 and the README say any date (ledger; routed by merge_gate 2026-12-04)
- DW-166: Next-expiring call reads the whole inventory table: one row of ANY part with no expiry or a non-numeric quantity makes every next-expiring call and task check 2 answer 500 internal (ledger; routed by retro 2026-12-04)
- DW-167: On data without the README's part, guide step 6 never completes: the view's raw next-expiring call answers 404 unknown-part, so the check is never read and taskTwoAnswered is never reported (Lots.NowOf maps the same case to the no-lot row) (ledger; routed by retro 2026-12-04)

**Restored criteria** [AMENDED 2026-12-13, owner (via the Contest Planner), reversing U-238: the full FR-39 scope is restored; the reviewed expected answers and the figure comparison for the second dataset are delivered fix-forward by Story 21.5; U-242, U-243 and DW-705 stand]:
- the figure comparison on an install of the second dataset uses that dataset's `expected/` files and passes (the skip line stays for a generated dataset without an `expected/` folder for its as-of date); the install-tier test checks it
- the generator runs inside the instance in the install-tier test and its output for the committed seed equals the committed folder (already delivered by Story 21.3)

### Story 21.4: Epic 21 retro fixes

As a person installing OcuDocket with the second dataset,
I want the install, its checks and the README part to say and do exactly what the product does on that dataset,
So that the second dataset works as written and its checks cannot pass for the wrong reason.

**Requirements:** FR-39 (as amended by U-238), AD-12, AD-21 (as amended for U-238) [ADDED 2026-12-13, Epic 21 headless retrospective, lead charter before the merge]

**Acceptance Criteria:**

**Given** the findings of `epic-21-retro-2026-12-13.md`
**When** the story is done
**Then** each finding below is fixed with a test that was seen red first, or closed in the ledger with its reason
- R-1: the README part says what the decision list on the second dataset needs (the steps the release switches on), and a test pins the part against `release/steps` and the install-tier case's settings
- R-2: the README's other-seed example writes outside `data/`, and the image, the guards and the README agree on which generated folders ship
- R-3: one definition of a generated dataset (`dataset_fetch.generated()`), used by `ci/dataset.py` for routing and by the instance, as strict as the manifest loader
- R-5 and R-15: only a generated dataset skips the figure comparison, with the plain line; a sourced (supplied) dataset behaves exactly as before Epic 21 [AMENDED 2026-12-13, lead, from 21.4's plan: before Epic 21 only an instance that already held data stopped]
- R-6: the skip line has its own prefix, not `CHECK` (the install documents `CHECK` lines as passed checks)
- R-7: the install-tier case compares the instance's decision list on `second` with the rules core's list on `data/second` (the same decision ids)
- R-10, R-17: the README part's install pointer and its scope are true for `second` (no github.com fetch or SHA-256 check for it; Docker install only)
- R-11, R-12, R-13, R-14: a failed copy of a generated file has its own message; the in-instance block can run twice; a failed generator run leaves no mixed folder; a dot-file in a dataset folder is ignored

### Story 21.5: Restore the second dataset's reviewed expected answers and its figure comparison

As a juror,
I want the second dataset's figures in the repository, reviewed once by a person, and the install to compare against them,
So that the tests prove OcuDocket's figures on data other than the supplied dataset.

**Requirements:** FR-39, NFR-1, AR-99 (check c), AD-21 (check c, original text), S-7 [AMENDED 2026-12-13, owner (via the Contest Planner), reversing U-238: the full FR-39 scope is restored; the reviewed expected answers and the figure comparison for the second dataset are delivered fix-forward by Story 21.5; U-242, U-243 and DW-705 stand]

**Acceptance Criteria:**

**Given** `data/second` as committed after the DW-705 fix (seed 1, 2026-12-11)
**When** the rules core works its figures over its CSV files
**Then** they are written to `expected/second/2026-12-11/` (or the layout's path for that dataset), one file per owner as the layout requires, and nothing else in the repository states them
**And** the tier 1 test reproduces every figure in them exactly (check c), and the rules core over the CSV files and over the loaded tables agree on this dataset (Epic 2's agreement check)

**Given** an install of the second dataset (the `--second` install-tier case)
**When** the install compares figures
**Then** it uses those files and passes, with the CHECK lines as for the supplied dataset, and no skip line

**Given** the expected files
**When** the story's code is reviewed and committed
**Then** a short review sheet (each expected figure, the rule behind it, how to check it on the screen) is in `_bmad-output/implementation-artifacts/review-sheet-second-dataset.md`, the owner's review is recorded with this story, and the files are not regenerated afterward without a new review (S-7)
**And** the README part and any other public text say the second dataset's figures are checked only after the review is recorded

### Story 21.6: Epic 21 burn-down: the second dataset's expected answers after Epic 26

As a juror,
I want the second dataset's expected files and review sheet to cover every figure owner on the merged product,
So that the owner reviews the second dataset's figures once, on the code that ships.

**Requirements:** FR-39, AR-99 (check c), AD-21 (check c), S-7 [Epic 21 burn-down, chartered 2026-12-14 by the lead; waits for Epic 26's merge (orchestrator ruling 2026-12-14, option A)]

**Acceptance Criteria:**

**Given** the feature head with Epic 26 merged (the `chase-overdue-shipments` job and its `move_suppliers.py` change) integrated forward into this epic
**When** the lead runs `second_expected files` and `second_expected sheet`
**Then** `expected/second/2026-12-11/` holds a file for every owner the install compares for the `--second` steps, the S-7 pin table and `FigureSkipTest`'s file list match them, `second_expected compare` reports every figure matching (198 + 7), and the `--second` install-tier case passes with one figure line per figure and the in-instance agreement
**And** a new owner whose figures are all 0 or empty on `data/second` gets rule-group spot rows that show from the CSV files why nothing is listed
**And** [AMENDED 2026-12-14, orchestrator re-dispatch, S-7 in progress] the ten files already with the owner stay byte-identical to their S-7 pins, and the main review sheet `_bmad-output/implementation-artifacts/review-sheet-second-dataset.md` stays byte-identical (it is with the owner); the new owner's figures go on a SEPARATE short delta sheet, `_bmad-output/implementation-artifacts/review-sheet-second-dataset-delta-chase.md`, in the same format (the rule's one line, 2-3 spot figures each with its screen or REST place and CSV row keys, why nothing is listed where a figure is 0 or empty, and the one compare command, which shows every figure matching); merging the two sheets is for after S-7, only if the owner asks

- DW-740: After the Epic 26 merge the second dataset's review sheet needs a GROUPS entry for chase-overdue-shipments before second_expected sheet runs, plus PINS and FigureSkipTest's file names (ledger; routed by burndown 2026-12-14)

### Story 21.7: Say that the second dataset's figures were checked, now that S-7 is recorded

As a juror,
I want the README's second-dataset part to say how its expected figures were checked,
So that the claim is true, recorded and worded exactly as the review allows.

**Requirements:** FR-39, AD-21 (check c), S-7 [fix-forward story, chartered 2026-12-14 by the lead after S-7 was recorded: approved by the Contest Planner on the owner's explicit instruction, both sheets (main at a678ddda, chase delta at 22189351); wording per the orchestrator's condition 1; veto-window ruling for public text]

**Acceptance Criteria:**

**Given** S-7 is recorded in the specs of Stories 21.5 and 21.6
**When** a reader opens `docs/readme/12-second-dataset.md`
**Then** after its sentence about `expected/second/2026-12-11/` it says exactly "Its expected figures were checked against the CSV files: most by an independent recompute, and the week-by-week simulation's results by a review." [AMENDED 2026-12-15, owner answer U-257: scoped, the simulation's results were reviewed, not recomputed], and no text says "by hand"
**And** the NoClaim tier 1 test keeps its intent with the claim now true and recorded: a line that says the second (or generated) dataset's figures were checked or reviewed is allowed only in the README's own text (its parts under `docs/readme/` and the assembled `README.md`, where Story 30.1's Bonus Table may use the same words) and only in the recorded wording [AMENDED 2026-12-14, lead spec gate]; any other such line, and any line that says the second dataset's figures were checked by hand, fails the test
**And** the Bonus Table (Story 30.1's) is not edited by this story; `ci/readme.py check` and the README tests pass

### Story 21.8: Keep both approved review sheets as the owner approved them

As a juror,
I want the second dataset's two approved review sheets to stay exactly as approved,
So that the recorded review (S-7) still describes the files and sheets the release ships.

**Requirements:** FR-39, AD-21 (check c), S-7 [Epic 21 retro fixes, chartered 2026-12-14 by the lead from the whole-epic retrospective `epic-21-retro-2026-12-14.md`, findings E21R-1 to E21R-4 and the E21R-9 docstring line]

**Acceptance Criteria:**

**Given** S-7 approved the main sheet (as at a678ddda) and the chase delta sheet (as at 22189351)
**When** `second_expected sheet` or `sheet delta` runs against the checkout
**Then** neither approved sheet is rewritten: the delta sheet's bytes are pinned like the main sheet's, the writer refuses to change either existing approved sheet, and the test that asserted `sheet delta` rewrites the delta sheet now asserts the refusal (E21R-1)
**And** the helper's docstring, the regeneration recipe and the test names describe S-7 as recorded: the approved owners' `PINS` entries and both sheets change only with a recorded new review; a new owner gets its own sheet and review and the recipe names every pin that must change; a dropped owner's file is removed with `git rm` (E21R-2, E21R-3, E21R-4)
**And** NoClaim's docstring states that the planning and tooling folders are exempt (E21R-9)
**And** no expected file, no `PINS` value and neither sheet's bytes change

## Epic 22: Step 3 contract: order lead time, order-by date, supplier choice (gate)

The engine gains the order lead time, the order-by date, the supplier choice, the estimated arrival and "part short today" (O-5); the contract gains the pack-list block; the `ocuChasedTime` attribute is declared.

### Story 22.1: Add the step 3 engine functions

As a developer building OcuDocket,
I want the order lead time, the order-by date, the supplier choice, the estimated arrival and "part short today" each as one engine function, tested against the frozen figures,
So that the three step 3 decisions and the chase job take every shared quantity from one place.

**Requirements:** AR-34, AR-35, AD-1, AD-4, AR-99 (check a), FR-15, FR-16, FR-17, FR-21, NFR-1

**Acceptance Criteria:**

**Given** Epics 12 to 17 are merged (step 2a complete)
**When** the functions are added under `python/ocudocket/engine/`
**Then** there is one function for each of: the order lead time, the order-by date of a short part (with the short day it is worked from), the supplier choice, the estimated arrival of a shipment on the way, and "part short today"
**And** the overdue-shipment rule is Epic 2's (Story 2.2); this story uses it and adds no second one

**Given** the supplied dataset
**When** the tier 1 tests run with `unittest`
**Then** the order lead time is 8 days; the supplier choice is Ribbon & Box Packaging (97.4%), with ties ordered by the larger number of delivered shipments
**And** the order-by dates are December 14 for Dark Chocolate Santas (worked from the short day of December 22) and December 27 for Gingerbread Cookies (worked from January 4) as of December 11, and December 18 and December 29 as of December 14
**And** an earlier short day that ordering cannot prevent sets no date (the Santas' short day of December 14)
**And** a shipment that is overdue by Epic 2's rule has no estimated arrival

**Given** "part short today", a part whose shippable stock is less than the quantity needed by the sales order lines due on or before the as-of date
**When** the tier 1 tests run on the supplied dataset
**Then** as of December 11 it finds candy canes alone, with 70 shippable against 86 needed by the 139 lines due, and as of December 14 it finds candy canes with 133 needed by the 202 lines due, from `expected/`
**And** the "short today" decision, the order of the chase job's list and the move-suppliers options take it from this function, and no kind adds it again

**Given** a shipment on the way
**When** its estimated arrival is worked
**Then** it is the ship date plus 3 days, or the as-of date if that is later

**Given** these figures
**When** they are written under `expected/` for both dates, in files of the step 3 engine's own
**Then** Epic 2's reference-figure harness (check a) reads and reproduces them, and nothing else states them

**Given** the engine
**When** the AD-1 scan runs
**Then** the new functions import nothing from `iris` and read no clock, file, network or environment value
- DW-513: An order line the engine cannot read (no quantity or no value) still stops every step 2a plug-in that reads prices; set it aside and name it, as Story 12.7 does for a two-price part (with retro item E12 A-4) (ledger; routed by merge_gate 2026-12-09)

### Story 22.2: Add the pack-list block to the contract and declare `ocuChasedTime`

As a developer building OcuDocket,
I want the pack-list block in the shared shape and the chased mark declared on supplier shipments,
So that the step 3 kinds and job can fill and set them without touching the contract or the instance's shapes.

**Requirements:** AD-28, AD-13, AD-23, AR-68, AR-3, AR-55, FR-15, FR-21, FR-41 (the pack list call), NFR-11

**Acceptance Criteria:**

**Given** Story 22.1 is merged
**When** the pack-list block is added to the AD-28 shape in `contract/` (the story lists every owned contract file it edits, as AD-23 allows a contract story)
**Then** a settled decision's log entry and its result can carry a pack list: two groups (ship and wait), each with its name, count and revenue, and each sales order line with ships or waits, store, basket, quantity, requested ship date, units of the part it needs, revenue and revenue per unit, in the order the approved option packs them
**And** money is a decimal string with two places, units and lines integers, dates `YYYY-MM-DD`, and every displayed figure carries its display text from the formatter

**Given** a row of a decision or job that lists a shipment on the way
**When** the contract describes it
**Then** it can carry the estimated arrival (a date), the fixed text "longer than any delivery on record" for an overdue shipment, and the chased mark with its time as its own field (an ISO 8601 UTC instant), never inside a sentence (AD-15)
**And** Epic 11's `figure-rows` renders that clock-time field through the shell's one clock helper, so this epic edits no file of Epic 11

**Given** the attribute `ocuChasedTime` on supplier shipments
**When** its declaration class is added in `OcuDocket.Ops` (custom objects and attributes run second in the installer's order)
**Then** the installer creates it through the data model API, with the name exactly `ocuChasedTime`, and a repeated install leaves it as it is
**And** after the installer's load, only the executor writes it (AD-11)

**Given** the instance dataset reader in `ocudocket_io` (Epic 1's)
**When** this contract story edits it, listing that file as an owned file it edits (AD-23)
**Then** the reader gives the rules core each shipment's chased time, and the CSV reader gives none
**And** on a fresh install the two readers still agree

**Given** the contract changes
**When** the generators run
**Then** the screen's API types are generated with no drift, and a tier 2 test reads a log entry with a pack list written by a test-only plan through the executor
**And** Epic 10's log store and `Decisions` area keep and serve the pack list as an opaque block under the contract, so this story adds the block's shape and edits no Epic 10 file except one call in `Flow/Action.cls` `EntryOf` that renders the pack list's display text once, through a new `OcuDocket.Text.PackList` and the one formatter, before storage [AMENDED 2026-12-10, Story 22.2, orchestrator ruling (veto U-178)]
**And** the optional `record` is in the contract's `LogEntry` and `SettledDecision` (not `PressAnswer`; the result notice links to the log entry), and `ci/tier2/log.test.sh` validates a served `record` instead of deleting it [AMENDED 2026-12-10, Story 22.2, orchestrator ruling (veto U-180)]

**Given** the step 2a contract's row shape [AMENDED 2026-12-06, Story 22.2, orchestrator ruling for Story 11.3 (veto)]
**When** this story records the time of a "chased" mark on a row
**Then** it serves it as the row's optional `chasedAt` (a UTC instant) that Story 11.3 added to `Row` in `contract/decisions.json`, so the screen's figure-rows show it with no Epic 11 file changed
- DW-425: CustomObjectDeclaration.Apply never creates a non-Ocu object; a not-found product object such as SupplyShipment would take over its built-in data API path (tracker #47) (ledger; routed by orchestrator 2026-12-07, tracker #39-#50 check)
- DW-426: A PATCH of supply shipments' ocuChasedTime reads back by GET and SQL, and a misspelled field is detected, since the data API may drop unknown fields with a 201 (tracker #50) (ledger; routed by orchestrator 2026-12-07, tracker #39-#50 check)
- E16 B-2: `contract/codes.json`'s `invalid-minimum-days` description also covers a minimum days other than 21, 14, 7 and 0 (contract wording only; the user-facing sentence stays as the owner's veto U-157 leaves it) (action item; routed by Epic 22 retro review 2026-12-10)
- E13 F-6/F-8/F-10 (labels part): [MOVED 2026-12-10 to Story 22.3, orchestrator ruling (veto U-180): the fix needs the Epic 17-held `web/src/app/decisions/decision-detail.spec.ts`]

### Story 22.3: Build the pack-list display

As Sam,
I want to open a recorded pack list and see which sales order lines ship and which wait,
So that I can pack by the plan I approved.

**Requirements:** FR-15 (the pack list on screen), UX-DR104, UX-DR28 (the notice's link), UX-DR102 ("See the pack list"), UX-DR36, NFR-4, NFR-5, NFR-6

**Acceptance Criteria:**

**Given** Story 22.2 is merged
**When** the `pack-list` component is built under `web/` against the contract, with fixtures
**Then** it opens in place under its `log-entry`, in the pack-list slot Epic 17 left, as one container with two groups ("Ship: 131 lines" and "Wait: 8 lines" for the fixture of the supplied dataset), each with a canvas heading row: its name in body-strong, its count and revenue muted
**And** each row has seven fields with their headings from the API ("Store", "Basket", "Quantity", "Requested ship date", "Candy Canes (12 ct) needed", "Revenue", "Revenue per unit of Candy Canes (12 ct)"), every line shows with no paging, money and counts right-aligned in tabular numerals [AMENDED 2026-12-12, Story 32.3, U-208/U-206]
**And** it ends with "This is a plan. Stock on hand does not change."

**Given** the list's slot in the decision log, at most 750 px wide at any window width (measured, Story 33.5)
**When** the component lays out on screen
**Then** each row stacks with no head row: the first cell in body-strong, then each other cell after its heading as a label; printed, the list is a table with its head row (Story 23.3) [AMENDED 2026-12-13, Story 33.5, DW-601, U-193]

**Given** the result notice after an Approve that recorded a pack list
**When** it shows "See the pack list" after "See it in the decision log"
**Then** pressing it opens the decision log at the new entry with its pack list open

**Given** the pack list is loading or fails to load
**When** it opens
**Then** "Loading…" or the failure notice with "Try again" stands in its place

**Given** the component
**When** component tests run (tier 1) in light and dark mode
**Then** the groups are told apart by words and not by color, contrast meets WCAG 2.1 AA, and the component sets no HTML from the API, formats no number and adds no amount
- E13 F-6/F-8/F-10 (labels part): the `keep-21` option example in `contract/decisions.json` carries the labels the server serves for it (the Epic 13 retro reports recommended, cautious, leave-as-is; confirm on the supplied dataset), so the contract example matches the served shape (action item; routed by Epic 22 retro review 2026-12-10), together with the pills and tones it changes in `web/src/app/decisions/decision-detail.spec.ts` (L464-465: chosen, recommended, `decision-detail.option.cautious`, leave-as-is; tones success, recommended, neutral, neutral) once Epic 17 has merged [MOVED 2026-12-10 from Story 22.2, orchestrator ruling (veto U-180)]
- The settled decision's read serves the entry's `record` (the pack list) under the key `record` when the entry has one (`Flow/Lists.cls` `Settled`, held by Epic 17 until its merge), as the Conventions row "Log entry record" says; Story 22.2 added the key to the contract's `SettledDecision` [MOVED 2026-12-10 from Story 22.2, orchestrator ruling (veto U-180)]
- DW-569: a row cell can carry a catalog key that the formatter renders, so a kind that lists an overdue shipment on the way states "longer than any delivery on record" from the catalog, never as free text from the rules core (`Flow/Shape.cls` `FigureOf`, held by Epic 17 until its merge; AD-15) (ledger; routed by harvest 2026-12-10)

## Epic 23: The "short today" decision and the pack list

Sam shares a part that is short today among the sales order lines that need it, and opens the resulting pack list from the decision log.

### Story 23.1: Raise "short today" with its two packing options

As Sam,
I want a decision when a part is short today, showing how each way of packing shares it out,
So that I choose which sales order lines ship today and which wait.

**Requirements:** FR-15, FR-5, FR-6, FR-7, AR-36, AR-37, AD-2, AD-4, AD-28, UX-DR67, UX-DR150, UX-DR92

**Acceptance Criteria:**

**Given** Epic 22 is merged
**When** the module `python/ocudocket/kinds/short_today.py` is added with `KIND = "short-today"` and `STEP = "3"`
**Then** `detect` returns one candidate for each part short today, with the uid `short-today__<part uid>`, and nothing when no part is short today
**And** it takes every shared quantity (stock, the can-ship rule, "part short today", the estimated arrival) from the engine and adds no engine function (AD-4)

**Given** the supplied dataset as of December 11
**When** `detect` runs (tier 1)
**Then** it returns one decision for candy canes: 70 on hand, all shippable, 86 needed by the sales order lines already due, 139 lines due
**And** its deadline is the as-of date and its money at risk is $499.90, the value of the lines that wait under the leave-as-is option

**Given** the decision's options
**When** they are worked
**Then** "pack by revenue per unit of Candy Canes (12 ct)" ships 131 lines ($6,733.69) and makes 8 wait ($279.92), and "pack the oldest first", the leave-as-is option, ships 129 ($6,513.71) and makes 10 wait ($499.90) [AMENDED 2026-12-12, Story 32.3, U-208/U-206]
**And** a line ships whole or waits, and two lines with the same revenue per unit are ordered by the older requested ship date
**And** the recommended option is packing by revenue per unit when it ships more revenue than oldest first, otherwise oldest first, with a reason that includes its numbers ($219.98 more revenue shipped)
**And** neither option has an amount

**Given** the decision's facts
**When** they are worked
**Then** it lists the shipments on the way that carry the part, each with its estimated arrival, or "longer than any delivery on record" for an overdue one (ten shipments with 2,448 candy canes as of December 11), and says that ordering more cannot help today

**Given** the Monday date
**When** the tier 1 test runs as of December 14
**Then** it reproduces 133 needed, 202 lines due, 170 ship ($8,898.30) and 32 wait ($1,119.68) by revenue, and 166 ship and 36 wait ($1,789.64) oldest first

**Given** the kind's other files
**When** they are added
**Then** a catalog class gives every sentence and label (the title "Candy Canes (12 ct) are short today", the short form "Pack first the orders that earn the most per unit of Candy Canes (12 ct): 131 lines ship, 8 wait"), a declaration class in `OcuDocket.Ops` declares its issue-raising KPI by Epic 9's pattern, and its `expected/` files hold its figures for both dates [AMENDED 2026-12-12, Story 32.3, U-208/U-206]
**And** the story adds nothing to `contract/`, `OcuDocket.Api` or `web/` (AD-28)
- DW-420: After short-today__<part> is settled, a second part short today must raise a new decision with its own issue (new uid; E-45, tracker #9); no test yet (ledger; routed by orchestrator 2026-12-07, tracker #9 check)

### Story 23.2: Approve "short today": record the pack list and mark the late shipment chased

As Sam,
I want my approval to record the pack list and mark the late shipment as chased,
So that I can pack by the plan and the supplier is followed up, with stock left as it is.

**Requirements:** FR-15, FR-8, FR-9, FR-10, FR-23, AR-36, AR-43, AR-44, AD-11, AD-13, UX-DR91, UX-DR104, UX-DR155 (steps 3 to 5), NFR-10, NFR-11

**Acceptance Criteria:**

**Given** Story 23.1 is merged
**When** `plan` is called for the recommended option
**Then** it returns a record for the log entry, the pack list (every due sales order line with ships or waits, store, basket and quantity, requested ship date, units of the part, revenue, revenue per unit, in packing order), and one set operation of `ocuChasedTime` to `@now` for each listed shipment the engine's overdue rule marks, the same shipments its rows flag as overdue [AMENDED 2026-12-12, Story 32.4, DW-608]
**And** for the supplied dataset that is one shipment, of 440 candy canes, as of December 11, and four, of 1,047, as of December 14 [AMENDED 2026-12-12, Story 32.4, DW-608]
**And** the plan changes no lot, so stock on hand does not change

**Given** the leave-as-is option
**When** it is approved
**Then** its pack list (oldest first) is recorded the same way, and the same overdue shipments are marked as chased [AMENDED 2026-12-12, Story 32.4, DW-608]

**Given** a tier 2 test that applies the plan through the executor
**When** a failure is forced partway
**Then** every changed row is put back, no chased mark remains, no pack list is kept, and the action is logged as failed

**Given** a tier 3 test on a stack with step `3` switched on through configuration
**When** the recommended option is approved through `completeissueworkflow`
**Then** no large-amount step is asked for, the decision leaves the list, the shipment shows as chased with its time, and the result reads "Done. You chose to pack first the orders that earn the most per unit of Candy Canes (12 ct). The pack list is recorded: 131 lines ship, 8 wait. 1 overdue shipment is marked as chased. 4 decisions left." with "See it in the decision log" and "See the pack list" (the count follows the decisions open at the time) [AMENDED 2026-12-12, Story 32.3, U-208/U-206] [AMENDED 2026-12-16, Story 30.18, newcomer finding A6]
**And** the log entry keeps the pack list and opens it with "See the pack list"

**Given** the decision was approved
**When** the recompute runs again
**Then** the candidate is settled and is not raised again before a reset (AD-27)

**Given** the README text for this kind
**When** its file is added under `docs/readme/`
**Then** it describes the decision, its options and the pack list with the figures `expected/` gives, says the pack list is a plan that changes no stock, and the README check passes

- DW-570: No test drives Approve or Confirm with a malformed pack list in the plan's record (failed entry with no record, nothing applied); PackListTest covers only the renderer (ledger; routed by spec_gate 2026-12-11)

### Story 23.3: Print the pack list

As Sam,
I want to print the pack list from the decision log,
So that I can pack from paper.

**Requirements:** FR-15, UX-DR104 (the print AC split from Story 23.2 [AMENDED 2026-12-11, Story 23.2 plan, runner ruling (decide: split, U5 Rule 5 tier-2)])

**Acceptance Criteria:**

**Given** Story 22.3 is merged (the pack list display); this story does not depend on Story 23.2 and stages its log entry the way `PackListEntryTest` does
**When** the print stylesheet is extended
**Then** the criteria below hold, moved verbatim from Story 23.2

**Given** the pack list printed from a browser [AMENDED 2026-12-07, owner addition relayed by the Contest Planner ("Yes, add both and send the check"), orchestrator placement]
**When** the decision list's print stylesheet (Story 17.1) is extended to the pack list
**Then** it prints with no navigation, guide strip or buttons, black on white, with the as-of date, the dataset and the page number on every page, no row split across pages, and money and counts kept right-aligned
**And** a browser test prints the pack list to PDF and checks that its rows and the header line are present
**And** no new public text is added, except "Page {n} of {m}" if the browser cannot number the pages itself

## Epic 24: The "order short parts" decision

Sam orders the short parts in full, for a shorter period (when that orders something and less than the full order), or not at all [AMENDED 2026-12-12, Story 32.2, U-208], and sees the week-by-week supply against need.

### Story 24.1: Raise "order short parts" with its options, facts and week-by-week table

As Sam,
I want one decision for every short part, with its order-by date and its shortfall week by week,
So that I order in time and see how much rests on the forecast.

**Requirements:** FR-16, FR-5, FR-6, FR-7, AD-4, AD-28, AR-36, AR-37, UX-DR67, UX-DR92, UX-DR150

**Acceptance Criteria:**

**Given** Epic 22 is merged
**When** the module `python/ocudocket/kinds/order_short_parts.py` is added with `KIND = "order-short-parts"` and `STEP = "3"`
**Then** `detect` returns one candidate, uid `order-short-parts__all`, while one or more short parts exist, and none otherwise
**And** it takes supply against need, short parts, the order lead time, the order-by date and the supplier choice from the engine and adds none

**Given** the supplied dataset as of December 11 (tier 1)
**When** the decision is worked
**Then** it names Dark Chocolate Santas (order-by date December 14, worked from the short day of December 22; 10,570 short by the horizon) and Gingerbread Cookies (December 27, from January 4; 4,660 short)
**And** its deadline is December 14, the earliest order-by date, and its money at risk is $145,311.08, the forecast revenue not built if nothing is ordered [AMENDED 2026-12-11, Story 24.1, owner answer U-200: the engine's whole-unit Santas shortfall of 10,570 gives 2,642.5 trays x $54.99; was $145,315.20]

**Given** the Santas' short day of December 14
**When** the decision shows its facts
**Then** it is a fact apart from the options: short by 212 on Monday, December 14, for one day, with an assumption note that ordering cannot help and that the deliveries due on December 15 close it

**Given** the options
**When** they are worked
**Then** "order the full shortfall" costs $55,322.50 ($34,352.50 for Santas, $20,970.00 for Gingerbread Cookies); the cautious option orders only what is needed through the end of the current month, and is left out when that is 0 units or the full order's units [AMENDED 2026-12-12, Story 32.2, U-208] (the Santas' unmet need at the end of December 31, about 2,014, and no Gingerbread Cookies); "order nothing", the leave-as-is option, shows 2,643 Office Party Sharing Trays not built, $145,311.08 [AMENDED 2026-12-11, Story 24.1, owner answer U-200: the engine's whole-unit Santas shortfall of 10,570 gives 2,642.5 trays x $54.99; was $145,315.20]
**And** the recommended option is the full order when it costs less than the forecast revenue it protects, otherwise the cautious option, or "order nothing" when the cautious option is left out [AMENDED 2026-12-12, Story 32.2, U-208], with a reason that includes its numbers
**And** the cautious option's figures, which the addendum says the tests establish, are recorded in `expected/` and, where they differ from the addendum's "about" figures by more than one unit or one dollar, the story records why

**Given** the decision's notes
**When** they show
**Then** one says the shortfall exists only against the demand forecast, with 10,152 baskets forecast against 916 on open sales orders
**And** the supplier, Ribbon & Box Packaging with its on-time share of 97.4%, has beside it the note that in the data every supplier supplies every part at the same price
**And** no option suggests a substitute part

**Given** the week-by-week block of the shape
**When** the decision is served
**Then** it holds each short part's supply against need week by week through the horizon, and its rows behind the main number add up to the total

**Given** the Monday date
**When** the tier 1 test runs as of December 14
**Then** it reproduces order-by dates December 18 and December 29 and the full order of $50,128.47 (within one dollar, as the addendum notes)

**Given** the kind's other files
**When** they are added
**Then** a catalog class gives the title "Order the parts that will run short" and the short form "Order the full shortfall: $55,322.50", a declaration class declares its issue-raising KPI, and its `expected/` files hold both dates
**And** the story adds nothing to `contract/`, `OcuDocket.Api` or `web/`

**Given** the cautious option, when it is offered [AMENDED 2026-12-12, Story 32.2, U-208]
**When** it shows
**Then** it states its cost in dollars beside its quantity (the Santas' unmet need through December 31 at the part's unit cost, about $6,545 by the addendum), as every option states its effect in dollars (FR-5, FR-16)
**And** that cost is recorded in this kind's `expected/` file with the option's other figures

### Story 24.2: Approve an order: create the purchase orders, or state the shortfall left

As Sam,
I want my approved order to create one purchase order for each part, delivered the day before the short day,
So that the shortfall is covered through the period I chose and I see what is left.

**Requirements:** FR-16, FR-12 (remaining shortfall), FR-8, FR-9, FR-10, AR-36, AR-42, AR-43, AR-44, AD-11, AD-27, UX-DR34, UX-DR91

**Acceptance Criteria:**

**Given** Story 24.1 is merged
**When** `plan` is called for the full order
**Then** it creates one purchase order for each part, the order before its line, with the supplier from the engine's supplier choice and a requested delivery date the day before the short day the order-by date is worked from: December 21 for Dark Chocolate Santas and January 3 for Gingerbread Cookies
**And** the created rows' uids are worked from the candidate uid and their place in the plan, and the executor checks that the supplier and the part exist before writing

**Given** the full order has been applied (tier 2)
**When** the rules core runs again
**Then** each ordered part has no short day from its delivery date through the horizon, the new lines count as on order, and a short day before the delivery date remains and is still shown

**Given** the cautious option
**When** it is approved
**Then** it orders through the end of the current month, the result states the remaining shortfall ("Done. You ordered what is needed through {date}. The remaining shortfall is {amount}. {figure}: {before} → {after}. {n} decisions left."), and no new decision is raised before a reset although parts are still short (FR-12, AD-27) [AMENDED 2026-12-11, Story 24.2, runner ruling (veto U-202): the remaining-shortfall sentence comes before the effect line, which the shared notice renders (AD-15, AD-28); same sentences; {amount} is in units]

**Given** "order nothing"
**When** it is approved
**Then** nothing changes in the data, the decision is settled, and its log entry is kept

**Given** the full order's amount of $55,322.50, at or above the large amount
**When** it is approved on the screen
**Then** the large-amount step names the option and asks "Agree to order $55,322.50"; "Go back" changes and logs nothing

**Given** a tier 2 test that forces a failure partway through the plan
**When** the executor applies it
**Then** every created order and line is deleted again in reverse order, nothing remains, and the action is logged as failed

**Given** a tier 3 test on a stack with step `3` switched on
**When** the recommended option is approved through `completeissueworkflow`
**Then** the decision leaves the list and the log entry states the option and the effect before and after

**Given** the README text for this kind
**When** its file is added under `docs/readme/`
**Then** it describes the decision, its options and the forecast note with the figures `expected/` gives, and the README check passes
- DW-427: Read back every purchase order and line created, since the data API may drop unknown fields with a 201 (tracker #50) (ledger; routed by orchestrator 2026-12-07, tracker #39-#50 check)
- DW-517: In a dataset every purchase order line of one part above quantity 0 has the same exact unit price, every part with a lot above quantity 0 has such a line, and a line 24.2 creates carries its part's unit price (ledger; routed from Story 12.7, DW-494; planned by merge_gate 2026-12-11)
- DW-610: A short part with no unit price (no lot on hand and no purchase order line) raises a bare KeyError in order_short_parts._worked; decide and pin what it does, with E13 F-3 (ledger; routed by harvest 2026-12-11)
- DW-611: The full order is the shortfall carried at the horizon, not its peak from the worked-from day; if a later delivery lowers the shortfall the order leaves short days after it arrives: decide the order size with this story's no-short-day-after-delivery check (ledger; routed by cr 2026-12-12)


### Story 24.3: Epic 24 burn-down

The burn-down charter (Rule 17), chartered at Epic 24's burn-down gate (2026-12-12) for the owner's conditions on the veto items U-201 and U-203 (answers relayed by the Contest Planner, 2026-12-12), which arrived after Stories 24.1 and 24.2 were reviewed; a decision does not re-open a reviewed story.

As Sam,
I want the order short parts decision to name the data's own parts, baskets and suppliers, and the executor to refuse a malformed figure before it calls the product,
So that what I read is the data's words and a bad figure never reaches the product.

**Requirements:** FR-16, AD-11, AD-13, AD-15 [ADDED 2026-12-12, burn-down story; owner answers U-201, U-203]

**Acceptance Criteria:**

**Given** the catalog `OcuDocket.Text.OrderShortParts` and the supplied dataset
**When** a tier 1 test compares them
**Then** every supplier, part and basket name the catalog holds is the dataset's own name, title-cased only and never reworded, and the kind's new texts pass the public-text review (plain US English, Sam's voice)

**Given** a plan operation whose value for a property the product declares numeric is a string that is not a decimal number
**When** the executor applies it
**Then** the row is refused before any call to the product, nothing is sent, every earlier write of the plan is put back, and the action is logged failed, with a test and a demonstrated mutation; a decimal string is still sent as a number and a non-numeric property keeps its string

**Given** the handoff's platform facts (`docs/handoff/ocudocket-bmad-handoff.md`)
**When** the entry is added beside the existing ones
**Then** it records that the product's data API answers "internal" to a decimal string for a purchase order's `orderValue` and a line's `value` and takes a JSON number (measured in Story 24.2), as evidence only: nothing is filed
- DW-617: U-201 condition: the catalog's supplier, part and basket names are the dataset's own, title-cased only, with a test; the public-text review (ledger; routed by burndown 2026-12-12)
- DW-618: U-203 condition (1): a malformed decimal for a numeric property is refused before the call, never sent, with a test (ledger; routed by burndown 2026-12-12)
- DW-619: U-203 condition (2): the handoff platform-facts entry (ledger; routed by burndown 2026-12-12)

## Epic 25: The "move suppliers" decision

Sam moves purchase order lines away from unreliable suppliers.

### Story 25.1: Raise "move suppliers" with the unreliable-supplier setting

As Sam,
I want a decision that names the unreliable suppliers and what moving their lines would change,
So that I can cut the risk of late deliveries for the parts that need them.

**Requirements:** FR-17, FR-33 (unreliable share), AD-2, AD-4, AD-28, AR-36, AR-37, UX-DR67, UX-DR105, UX-DR150

**Acceptance Criteria:**

**Given** Epic 22 is merged
**When** this epic declares the setting "On-time share below which a supplier is unreliable" as an `OcuSetting` record with its declaration class in `OcuDocket.Ops`, default 75%, naming step `3`
**Then** the installer creates it, a repeated install leaves its record, and the Settings view lists it as "75%" with "Set at install" and its affects line only when step `3` is on (UX-DR105, FR-33)

**Given** the module `python/ocudocket/kinds/move_suppliers.py` with `KIND = "move-suppliers"` and `STEP = "3"`
**When** `detect` runs over the supplied dataset (tier 1)
**Then** it returns one candidate, uid `move-suppliers__all`, naming Golden Oven Bakery (186 of 292 on time) and Prairie Crunch Snacks (159 of 267), the suppliers below the setting
**And** its deadline is December 12, the earliest requested ship date after the as-of date among those lines, and its money at risk is $131,166.50, their value
**And** it takes on-time share, short parts, "part short today" and the supplier choice from the engine and adds no engine function (AD-4)

**Given** the options
**When** they are worked
**Then** "move the lines for short parts and parts short today" (recommended) moves 12 lines, 2,302 units, $8,233.00; "move all lines" moves 80 lines, 20,668 units, $131,166.50 (about 2 expected late); "leave as is" moves nothing (about 30 expected late) [AMENDED 2026-12-12, Story 25.1, owner answer U-204: every moved line goes to the supplier FR-16 would choose (the engine's supplier choice, SUP-0006, on time for 262 of 269), so 80 x 7/269 = 2.08; was about 5]
**And** the lines expected late are worked line by line as one minus the on-time share of the supplier the line ends up with, added up and rounded, and the figure for the recommended option, which the addendum does not give, is established by the test and recorded in `expected/`

**Given** the decision's notes
**When** they show
**Then** they say price and parts are identical across suppliers in the data, nothing in the data says an order can be moved, and the move only reduces a risk and closes no shortfall: even without the move, the worst lateness on record creates no new short part
**And** the on-time tile and its wording are unchanged by this kind: the word "unreliable" appears in the decision only (UX-DR79)

**Given** the kind's other files
**When** they are added
**Then** a catalog class gives the title "Move orders away from unreliable suppliers" and the short form "Move 12 lines: $8,233.00", a declaration class declares its issue-raising KPI, and its `expected/` files hold its figures (the same on both dates, as the addendum says)
**And** the story adds nothing to `contract/`, `OcuDocket.Api` or `web/`

### Story 25.2: Approve a move: change the supplier on the moved lines

As Sam,
I want my approved move to put the lines with the supplier that the order decision would choose,
So that the value on order with unreliable suppliers falls by the amount I approved.

**Requirements:** FR-17, FR-8, FR-9, FR-10, AR-42, AR-43, AR-44, AD-11, UX-DR34

**Acceptance Criteria:**

**Given** Story 25.1 is merged
**When** `plan` is called for an option that moves lines
**Then** it changes the supplier on the moved lines to the engine's supplier choice (the supplier FR-16 would choose), through the changes the data API was proven to make (an order's supplier, or a line moved between orders), with every referenced supplier, part and order checked first

**Given** the recommended option has been applied (tier 2)
**When** the figures are read again
**Then** the value on order with unreliable suppliers has fallen by $8,233.00, and the moved lines' values are worked from lines (AD-11)

**Given** "move all lines", whose amount of $131,166.50 is at or above the large amount
**When** it is approved on the screen
**Then** the large-amount step asks "Agree to move $131,166.50"; the recommended option, at $8,233.00, asks nothing

**Given** a tier 2 test that forces a failure partway
**When** the executor applies the plan
**Then** every moved line is put back with its original supplier and order, and the action is logged as failed

**Given** a tier 3 test on a stack with step `3` switched on
**When** the recommended option is approved through `completeissueworkflow`
**Then** the decision leaves the list, and the result and the log entry state the value on order with unreliable suppliers before and after

**Given** the README text for this kind
**When** its file is added under `docs/readme/`
**Then** it describes the decision, its options and its notes with the figures `expected/` gives, and the README check passes

- DW-622: the option notes state the expected-late count out of all the lines on order (for example "About 26 of all 80 lines expected late"), so the recommended option's 26 cannot read as counting only the 12 moved lines (ledger; routed by adjudication 2026-12-12)

### Story 25.3: Epic 25 burn-down

The burn-down charter (Rule 17), chartered on 2026-12-12 for the owner's conditions on the veto item U-209 and the DW-597 fix the Contest Planner granted to this epic. Both arrived after Story 25.2 was reviewed; a decision does not re-open a reviewed story.

As Sam,
I want proof that moving orders rewrites no supplier's delivery record, and a README that says so,
So that I can trust the on-time figures after I approve a move.

**Requirements:** FR-17, FR-33, AD-11, AD-13, AD-22 [ADDED 2026-12-12, burn-down story; owner answer U-209, Planner grant for DW-597]

**Acceptance Criteria:**

**Given** a stack with step `3` on (tier 2) and the product's cube synchronization run before and after
**When** "move the lines for short parts and parts short today" is applied, and, from the same start, "move all lines" is applied
**Then** each supplier's delivered and on-time counts are unchanged after each, and so is every shipment and every shipment line
**And** if anything moves, the story stops with the measurement; the test is not loosened and nothing is changed to make it pass

**Given** the README part for this kind
**When** it says what Approve changes
**Then** one plain sentence says that an order whose supplier changes may also hold lines the earlier supplier already delivered, and that those deliveries stay recorded against that supplier

**Given** the tier 2 test base `OcuDocket.Test.Flow.DecisionPlanCase`
**When** its `Press` raises and lists a decision
**Then** it lists the record only once the issue's analysis waits for its choice, the condition the reconciler uses, proved by a test that fails on the old order of calls; a longer settle or a retry is not a fix
**And** the same holds for `OcuDocket.Test.Flow.ApproveTest` if its own way of listing and pressing has the same fault, with the same kind of proof (Planner addition, 2026-12-12)
**And** DW-597 states which recorded occurrences the fix covers (`ApproveTest`, which has its own `Press`; `StopBuyingPlanTest`; `MoveSuppliersPlanTest`), and is closed only when the fix covers all of them

- DW-628: U-209 condition (1): the on-time, shipment and shipment line proof on a stack (ledger; routed by burndown 2026-12-12)
- DW-629: U-209 condition (2): the README sentence (ledger; routed by burndown 2026-12-12)
- DW-597: the test base lists a decision before its analysis waits (ledger; Planner grant 2026-12-12)
- DW-631: `ApproveTest`: the product's own extra issue closed while its analysis runs, with a forced test (ledger; Planner ruling 2026-12-12)

## Epic 26: The "chase overdue shipments" job

Sam sees the overdue shipments and marks them as chased, and every shipment on the way shows its estimated arrival.

### Story 26.0: Epic 25 Deferred Cleanup

As Sam,
I want the move-suppliers recommendation to give the same answer whichever step 3 decision I approve first,
So that approving the full order short parts order first never leaves a part with unreliable suppliers that the lateness check finds short.

Inserted 2026-12-12 at Epic 25's merge gate (orchestrator, owner answer U-210 option A through the Contest Planner, inbox 2026-12-12T09:07:36Z#638). It runs first in Epic 26, before Story 26.3 writes Epic 24 retro A-2's tests, so those tests pin the settled behavior. The epic's retro review may add other Epic 25 items here.

**Requirements:** PRD 4.4 (amended), U-204, U-210

**Acceptance Criteria:**

**Given** the move-suppliers recommended option
**When** it is built
**Then** it moves the lines of parts that are short now and the lines of any part the lateness check finds newly short, so the recommendation is the same whichever decision Sam approves first
**And** PRD 4.4's policy wording is amended to say that, with AMENDED markers on every live copy; mockups untouched

**Given** the fresh-install figures for December 11 and December 14
**When** the story ends
**Then** they are byte-identical, and the reason there still reads word for word as approved under U-204; if either changes, it goes to the Planner

**Given** the state after the full order short parts order
**When** the move-suppliers reason is shown
**Then** it names the part that is not short now and says what the lateness check found, with units and date from the engine, never typed (public-text review; a veto item with the wording)

**Given** both orders of approval
**When** the tests run
**Then** both end with the same lines moved and the same value left with the unreliable suppliers, and after the recommended move the lateness check finds no newly short part, on both dates and in both orders
**And** if the check still finds one after the move in any tested state, the story stops and it goes to the Planner
- DW-627: After the order short parts decision's full order is approved first, the recommended move drops from 12 lines to 4 and leaves the Gingerbread Cookies lines with unreliable suppliers (ledger; owner U-210 option A, routed by merge_gate 2026-12-12)

### Story 26.1: List the overdue shipments as a job

As Sam,
I want a job that lists every overdue shipment, those carrying short parts first,
So that I know which suppliers to chase.

**Requirements:** FR-21, FR-18, FR-7, AD-19, AD-28, AR-36, UX-DR72, UX-DR150, UX-DR92

**Acceptance Criteria:**

**Given** Epic 22 is merged
**When** the module `python/ocudocket/jobs/chase_overdue_shipments.py` is added with `KIND = "chase-overdue-shipments"` and `STEP = "3"`
**Then** `detect` returns one job, uid `chase-overdue-shipments__all`, while at least one overdue shipment is not chased, and nothing otherwise
**And** it takes the overdue rule (Epic 2's), the estimated arrival, short parts and "part short today" from the engine and adds none

**Given** the supplied dataset as of December 11 (tier 1)
**When** the job is worked
**Then** it lists 18 shipments, 9,507 units, $50,882.50, each with supplier, parts, units, value and days on the way
**And** the four that carry a short part or a part short today come first and name the part: 440 candy canes, 310 and 400 Gingerbread Cookies, and 110 Dark Chocolate Santas
**And** each shows "at least as long as the longest delivery on record" in place of an estimated arrival [AMENDED 2026-12-13, Story 26.3, U-240 A-1 (DW-653): was "longer than any delivery on record"]

**Given** the Monday date
**When** the tier 1 test runs as of December 14
**Then** it lists 41 shipments, 20,884 units, $117,745

**Given** a shipment already chased
**When** the job is worked
**Then** that shipment leaves the job's list

**Given** the job has no amount
**When** it is served
**Then** its options state no amount, and Confirm never opens the large-amount step whatever the shipments' value (FR-9)

**Given** the job's other files
**When** they are added
**Then** a catalog class gives the title "Chase overdue shipments" and its figures line, a declaration class declares its issue-raising KPI by Epic 9's pattern for jobs, and its `expected/` files hold both dates
**And** the story adds nothing to `contract/`, `OcuDocket.Api` or `web/`

### Story 26.2: Confirm the chase: mark every listed shipment as chased

As Sam,
I want one Confirm to mark every listed shipment as chased, with the time,
So that the job is done and each shipment shows it was followed up.

**Requirements:** FR-21, FR-18, FR-23, AD-11, AD-19, AD-27, AR-44, AR-54, UX-DR71, UX-DR72, UX-DR103

**Acceptance Criteria:**

**Given** Story 26.1 is merged
**When** `plan` is called
**Then** it sets `ocuChasedTime` to `@now` on every listed shipment, and on nothing else

**Given** a tier 3 test on a stack with step `3` switched on
**When** the job is confirmed
**Then** no large-amount step is asked for, the progress line reads "Marking 18 shipments as chased…", and the notice reads "Done. You confirmed "Chase overdue shipments". 18 shipments are marked as chased."
**And** every shipment shows "chased" with its date and time wherever it is listed, the job leaves the strip because no overdue shipment is left unchased, and the notice stands alone in the row's place until the next action
**And** the log entry reads "Confirmed: 18 shipments"

**Given** the "short today" decision has been approved first and marked one shipment of 440 candy canes as chased (Epic 23 merged)
**When** the job is read
**Then** it lists 17 shipments, and that shipment's chased mark holds the instant of short today's decision log entry, which the settled decision serves as its approval time [AMENDED 2026-12-13, Story 26.2, runner ruling under U7 (AD-15, AD-9, AD-28), veto U-231; was: "that shipment shows as chased with its time in the short today decision's facts"]

**Given** a tier 2 test that forces a failure partway
**When** the executor applies the plan
**Then** no chased mark remains, and the action is logged as failed

**Given** the README text for this job
**When** its file is added under `docs/readme/`
**Then** it describes the job and the estimated arrival with the figures `expected/` gives, and the README check passes
- DW-669: Story 26.2 names ocuChasedTime in jobs/chase_overdue_shipments.py, so pin (e) of ci/tests/contract-step-3.test.sh must list the module or tier 1 goes red (ledger; routed by cr 2026-12-13)

### Story 26.3: Test the full five-decision list and the Monday journey

As a juror,
I want the full plan to show exactly five decisions in the stated order, and Sam's Monday morning to work end to end,
So that step 3 is proven as a whole, not kind by kind.

**Requirements:** FR-4, FR-18, FR-47 (named-item order with step 3), UX-DR68, UX-DR57, UX-DR155 (UJ-1), NFR-10

**Acceptance Criteria:**

**Given** this story waits for Epics 23, 24 and 25 to be merged as well as Stories 26.1 and 26.2
**When** a fresh install of the supplied dataset runs with steps `0`, `1`, `2a` and `3` switched on
**Then** the decision list holds exactly five decisions: "Today" holds short today ($499.90); "This week" holds stop buying ($343,457.50), order short parts ($145,311.08), move suppliers ($131,166.50) and the shipping rule ($96,135.00), in that order [AMENDED 2026-12-11, owner answer U-200: order short parts $145,311.08, was $145,315.20; orchestrator grant to Epic 24] [AMENDED 2026-12-08, owner answer U-134: the engine's figures as the screen shows them]
**And** the expected order is worked in the test from the five kinds' `expected/` files (deadline and money at risk) by FR-4's grouping and ordering rule, so the test reads no stated order (the engine's own `decision-order` answers in `step-2a-engine.json` are not read) [AMENDED 2026-12-13, Story 26.3 plan: was "so no file states the order itself"; the engine file states the order since Story 9.2] (AD-21)
**And** the count reads "5 decisions"

**Given** the same install
**When** the strip is read
**Then** it holds "Remove expired stock", the pack-first list, "Chase overdue shipments" and the storm warning from the recorded sample, in the strip's fixed order

**Given** the guide on the full plan
**When** the home view opens
**Then** the guide still names "Stop buying parts that are already covered" first, and after it is settled names short today, order short parts, move suppliers, remove expired stock, chase overdue shipments and the shipping rule, in that order, skipping what is not open (UX-DR57)

**Given** a browser test in Chromium on that install, with the guide off
**When** it walks UJ-1: sign in; read "Data as of Friday, December 11, 2026" and "5 decisions" without scrolling at 1024x768; approve short today with no dialog; open the pack list from the log; open stop buying and its 172 lines ($343,457.50); approve and agree; keep the 3-week rule; confirm "Remove expired stock" (5,091 → 1,766 units); open the log
**Then** each step shows what UX-DR155 states, the count goes 5, 4, 3, 2 with the "Changed" mark after each own Approve, and the log lists every choice newest first with the account's full name and "Channel: Sam's screen."

**Given** the full UJ-1 journey has run on that install, with "order short parts" approved (purchase orders created), "short today" approved (a pack list recorded and a shipment chased) and the chase job confirmed
**When** `reset.sh` runs
**Then** everything an action added is gone: the purchase orders the action created, the pack list, and every chased mark, and the figures of every kind match their `expected/` files for a fresh install (FR-34)
**And** the decision list again holds the five decisions in the order this story checks
- Epic 23 retro A-3: a browser test for the stacked short-today pack list's empty value [AMENDED 2026-12-13, Planner audit]
- DW-653 (U-240 A-1): reword the overdue cell to the engine's rule: catalog key short-today.row.overdue = 'At least as long as the longest delivery on record' (catalog, contract/decisions.json, FR-21 AMENDED 2026-12-13 U-240), done FIRST in this story, at Epic 26's re-dispatch (26.0 is already done), before 26.3 pins it, together with docs/readme/56-chase-overdue-shipments.md:13 'candy canes' -> the dataset name (U-223) [AMENDED 2026-12-13, Planner ruling]
- Epic 32 retro A-11 (U-240), R-10: a browser test presses an option the item no longer offers from a screen opened before it was left out, and the screen shows its failure notice with "Try again" (which reloads the decision without the left-out option), never a silent failure [AMENDED 2026-12-13, lead ruling at 26.3 spec validation: reading A, today's notice is pinned] [AMENDED 2026-12-13, split from the A-11 bullet by the Epic 26 runner]


### Story 26.4: Test the step 3 decisions across each other's approvals

As a juror,
I want each step 3 decision tested after the others are approved, in both orders where the order matters,
So that the settled behaviors hold when Sam works the list in any order, not only one kind at a time.

**Requirements:** FR-12, FR-15, FR-16, FR-17, FR-34, NFR-10 [ADDED 2026-12-13: split from Story 26.3 by the Epic 26 runner (unattended ruling, decide: a sibling planned next in the same epic, limits.split_children)]

**Acceptance Criteria:**

**Given** the step 3 tier 2 list tests (short today, order short parts, move suppliers, chase overdue shipments)
**When** they are written
**Then** they extend one shared test base for the helpers they repeat (Pass, Waits, AwaitTask, Figures, StateOf, IssueOf, Records), and no list test copies them (DW-621)

**Given** a fresh install with steps `0`, `1`, `2a` and `3` on
**When** "order short parts" and "move suppliers" are approved in either order, with the rows each creates applied
**Then** both orders end with the same lines moved, the same value left with the unreliable suppliers, and no part the lateness check finds newly short (Epic 25 retro A-2; owner answer U-210)
**And** in the full-order-first state, the move-suppliers reason served through the real `OcuDocket.Flow.Shape` names the newly short part, its units and its day from the engine (DW-655)

**Given** the full order is approved
**When** every other decision is read
**Then** each keeps its figures, on December 11 and December 14 (Epic 24 retro A-2 (a))
**And** the README's and `OrderShortPartsListTest`'s "short by" figures are read from `supply.partNNN.short` in `step-2a-engine.json` (Epic 24 retro A-2 (b))
**And** one executor test has the product itself refuse a well-formed value partway, and the rows written before it are put back (Epic 24 retro A-2 (c))

**Given** short today as of December 14 on a stack
**When** it is approved
**Then** exactly the four overdue shipments carry the chase mark (Epic 32 retro A-11, R-8; owner answer U-217)

**Given** an as-of date between December 18 and 31
**When** "Order nothing" is approved in the late shape, labeled recommended, cautious and leave-as-is as the item labels it, including its gone-decision path
**Then** nothing is ordered and the decision settles as Order nothing (Epic 32 retro A-11, R-9; owner answers U-208, U-212)

**Given** the shipped Story 32.1 code on a throwaway stack
**When** `ReraiseRace.Run` runs once
**Then** the closes met, re-raised and `failed_product` are recorded beside the implement-stage figures (Epic 32 retro A-9)
- DW-655: The move-suppliers reason in the full-order-first state (Story 26.0's reason.newly-short, its part, units and day) is served through the real OcuDocket.Flow.Shape on a stack (ledger; routed by harvest 2026-12-13) [MOVED 2026-12-13 from Story 26.3, split by the Epic 26 runner (unattended ruling, decide: siblings planned next in the same epic)]
- DW-621: MoveSuppliersListTest copies ShortTodayListTest's Pass, Waits, AwaitTask, Figures, StateOf, IssueOf and Records: extend one shared base instead (ledger; routed by Epic 25 burn-down, bullet by merge_gate 2026-12-12) [MOVED 2026-12-13 from Story 26.3, split by the Epic 26 runner (unattended ruling, decide: siblings planned next in the same epic)]
- Epic 24 retro A-2 (U-208): its tests are written here, after Story 26.0 settles DW-627 and on a head that holds Epic 32 (graph story_waits 26-3: epic-32) [MOVED 2026-12-13 from Story 26.3, split by the Epic 26 runner (unattended ruling, decide: siblings planned next in the same epic)]
- Owner answers U-197, U-208 and U-210 (inbox): this story's tests pin the behaviors they settled [AMENDED 2026-12-13, Planner audit] [MOVED 2026-12-13 from Story 26.3, split by the Epic 26 runner (unattended ruling, decide: siblings planned next in the same epic)]
- Epic 32 retro A-9 (U-240): run `ReraiseRace.Run` once on the shipped 32.1 code on a throwaway stack and record closes met, re-raised and failed_product beside the implement-stage figures [AMENDED 2026-12-13, Planner ruling] [MOVED 2026-12-13 from Story 26.3, split by the Epic 26 runner (unattended ruling, decide: siblings planned next in the same epic)]
- Epic 32 retro A-11 (U-240): approve short today as of December 14 on a stack and check exactly the four overdue shipments carry the chase mark (R-8); approve "Order nothing" in the late-December shape, labeled recommended, cautious and leave-as-is, per the retro's A-11 text [AMENDED 2026-12-13, Planner ruling] [MOVED 2026-12-13 from Story 26.3, split by the Epic 26 runner (unattended ruling, decide: siblings planned next in the same epic)]
- Epic 25 retro A-2: test order short parts and move suppliers together in both orders of approval, with the created rows applied, once DW-621's shared case class is made [MOVED 2026-12-13 from Story 26.3, split by the Epic 26 runner (unattended ruling, decide: siblings planned next in the same epic)]

## Epic 27: The storm warning's soft goods figure

The storm warning also shows the shippable stock of soft goods exposed, in units and dollars by category. The soft goods categories setting arrives with it (O-4).

### Story 27.1: Work the shippable stock of soft goods by category

As Sam,
I want the shippable stock of soft goods on the as-of date, by category,
So that a storm warning says how much stock the humid period puts at risk.

**Requirements:** FR-22 (soft goods figure), FR-33 (soft goods categories), AD-4, AD-28, AR-85, AR-99, NFR-1

**Acceptance Criteria:**

**Given** Epics 12 to 17 are merged (step 2a complete)
**When** one engine function is added in its own module under `python/ocudocket/engine/`, naming `STEP = "soft-goods"`
**Then** it returns the shippable stock of each soft goods category on the as-of date in units and dollars, and their total, taking stock and the can-ship rule from the engine's existing functions
**And** it claims nothing more: no place in the warehouse and no cost of an option

**Given** the supplied dataset and the default categories Cookies and Candy
**When** the tier 1 test runs
**Then** as of December 11 it gives Cookies 12,783 units, $67,451.00; Candy 4,040 units, $23,995.00; together 16,823 units, $91,446.00
**And** as of December 14 it gives Cookies 12,690 units, $67,032.50; Candy 2,480 units, $14,635.00; together 15,170 units, $81,667.50

**Given** this epic's settings declaration class in `OcuDocket.Ops`, naming `STEP = "soft-goods"`
**When** the installer runs with step `soft-goods` switched on
**Then** an `OcuSetting` record "Soft goods categories" exists with the value Cookies and Candy, set at install and not changeable on the screen, and a repeated install leaves its record as it is
**And** with the step off the declaration is not loaded and no such record is created; no other epic declares this setting

**Given** the soft goods categories
**When** the function reads them
**Then** it reads them from the context's settings, as the "Soft goods categories" setting gives them, and a change of categories at install changes the figure

**Given** these figures
**When** they are written to this step's `expected/` files for both dates
**Then** the reference-figure harness reads and reproduces them, and nothing else states them

**Given** the step `soft-goods` is switched off
**When** the plug-in scan runs
**Then** the module is not loaded, the storm warning's module finds no function, and the warning carries no soft goods block

- DW-246: The storm warning soft goods hook and the OcuDocket.Flow.SoftGoods seam of Story 3.7 disagree on the chain, on two providers and on the soft-goods feature (ledger; routed by cr 2026-12-05)

### Story 27.2: Show the soft goods figure in the storm warning and task check 3

As Sam,
I want the storm warning to say how much soft goods stock is exposed, by category,
So that I know what to protect, with nothing else about the warning changed.

**Requirements:** FR-22, FR-42 (storm warning with the figure), AD-14, AD-28, AR-85, UX-DR74, UX-DR75, UX-DR99, UX-DR105, UX-DR156 (UJ-2), UX-DR118, NFR-16

**Acceptance Criteria:**

**Given** Story 27.1 is merged and step `soft-goods` is switched on through configuration
**When** the storm warning is served by the `humidity` and `strip` calls
**Then** it carries the optional soft goods block that the step 1 contract already holds, filled by the storm warning's module from the engine function
**And** the status call lists `soft-goods` among the features

**Given** this epic's catalog entries
**When** the block is rendered by the server
**Then** the sentences read "16,823 units of Cookies and Candy worth $91,446.00 are exposed." and "Cookies: 12,783 units, $67,451.00. Candy: 4,040 units, $23,995.00."

**Given** a browser test in Chromium with the step on
**When** "To do and watch" shows the recorded storm warning
**Then** the `warning-row` shows, in order, the "Starts" field, the two soft goods sentences, and the source field, with the assumption note "The forecast is for outdoor air. The data has no reading from inside the warehouse." beside them, and no button (UJ-2)
**And** task check 3 shows its fourth row, "Cookies and Candy exposed", marked "Matches the README" against this step's `expected/` file

**Given** the step is switched off
**When** the same views show
**Then** they are exactly as in step 2a: no soft goods sentence, no fourth row in task check 3, and no empty space (UX-DR118, AR-85)

**Given** the settings
**When** the Settings view lists them with the step on
**Then** "Soft goods categories" reads "Cookies and Candy" with "Set at install" and its affects line, and with the step off it is absent (FR-33, UX-DR105)

**Given** the story's change set
**When** it is reviewed
**Then** it edits no file of step 1 or step 2a and adds no file under `web/`, because Epic 7 (task check 3) and Epic 11 (`warning-row`) already render the block when present: this epic adds the engine module, its settings declaration, its catalog class, its `expected/` files, its `docs/readme/` file and its tests

**Given** the README text for this step
**When** its file is added under `docs/readme/`
**Then** it says what the soft goods figure shows and that it names no place in the warehouse and costs no option, with the figures `expected/` gives, and the README check passes

## Epic 28: The published back-test

A reader sees how well the estimated arrival performs against the delivery record, reproducible with one command.

### Story 28.1: Publish the back-test of the arrival estimates

As a juror,
I want to see how three arrival estimates compare with actual deliveries, and reproduce it with one command,
So that I can trust the estimated arrival OcuDocket shows.

**Requirements:** FR-40, AR-104, AD-1, AD-21, NFR-1, NFR-2, NFR-16 (README part of FR-40)

**Acceptance Criteria:**

**Given** Epics 12 to 17 are merged (step 2a complete)
**When** the back-test is added in `python/ocudocket_tools/`
**Then** it measures three estimates against the actual delivery date over all delivered shipments, as mean absolute error in days: the ship date plus 3 days, the ETA field, and the requested delivery date
**And** it reads the dataset through `ocudocket_io` and depends on no step 3 file, so it runs whether or not step 3 shipped
**And** "the ship date plus 3 days", with no as-of clamp, is the back-test's own measure, kept in its module; it is not the engine's estimated arrival and does not wait for step 3

**Given** the supplied dataset
**When** the tier 1 test runs
**Then** it counts 1,667 delivered shipments and gives 1.43, 2.09 and 2.19 days, to two decimals

**Given** these figures
**When** they are written to an `expected/` file of the back-test's own
**Then** the test and the README check read them there, and nothing else states them

**Given** a person with Docker and the repository
**When** they run the one command the README gives
**Then** it prints the three estimates with their mean absolute errors and the number of shipments, needing nothing beyond what the install needs
**And** the command runs the back-test inside the instance through the `OcuDocket.Rules` bridge's entry point for a tool (Story 1.10), and this story edits no bridge file

**Given** the README text for the back-test
**When** its file is added under `docs/readme/`
**Then** it gives the result table and the one command, and the README check passes

## Epic 29: The MCP server and the canned request

A developer reads the decision list and approves a decision from an MCP client, and runs one command with no model that shows it working.

### Story 29.1: Read Sam's decisions and the task figures through MCP tools

As a developer (an API or MCP caller),
I want MCP tools that read the decision list, one decision, the next-expiring lot, the on-time share by supplier and the storm warning,
So that my own tool sees exactly what Sam's screen shows.

**Requirements:** FR-42, AD-14, AD-16, AD-25, AR-94, AR-61, NFR-2, NFR-13

**Acceptance Criteria:**

**Given** Epics 12 to 17 are merged (step 2a complete)
**When** the Node package in `mcp/` is built on `@modelcontextprotocol/server` 2.4.0 over stdio, for Node.js 26 LTS
**Then** it is new code that uses no code of the owner's existing MCP servers, and its client is generated from `contract/` (the same contract as the screen's), so it calls the API through that client only

**Given** the account in its configuration (name and password, from the person's environment, never committed)
**When** the server starts
**Then** it signs in with the platform's token call, sends `X-OcuDocket-Channel: mcp` on each call, and on a 401 signs in again once

**Given** the five read tools
**When** a client calls them
**Then** each wraps one contract call: the decision list; one decision with its options, reasons and numbers; the next-expiring lot for a part; the on-time share by supplier; the storm warning, which carries the soft goods block when the API serves one
**And** each returns the API's sentences and display figures, with no rule and no wording of its own

**Given** a running stack of the supplied dataset
**When** an automated test calls each read tool and the API call the screen uses for the same thing
**Then** the decisions, their order and their figures are the same, for the same as-of date

**Given** an unknown part or an invalid date for the next-expiring-lot tool
**When** the tool is called
**Then** it returns the API's plain error message and code

**Given** the package
**When** the install or the IPM package is built
**Then** neither includes nor starts the MCP server

### Story 29.2: Approve a decision through MCP, naming the option and its amount

As a developer (an API or MCP caller),
I want to approve a decision only by naming the option and repeating its amount,
So that an assistant cannot approve the wrong thing by accident.

**Requirements:** FR-43, FR-23, AD-9, AD-10, AD-16, AR-46, AR-52, UX-DR103, UX-DR159 (UJ-5)

**Acceptance Criteria:**

**Given** Story 29.1 is merged
**When** the Approve tool is called without an option, or without the amount, or with an amount that differs from the option's
**Then** it applies nothing and says which part is missing or wrong
**And** for an option with no amount, the request must name the option and state that it has none

**Given** a request that names the option and repeats its amount
**When** the tool is called
**Then** it calls the same Approve call as Sam's screen, carrying the amount, and returns the same result the screen gets
**And** the log entry reads "Channel: MCP server", with the configured account's full name as who decided

**Given** a decision already approved elsewhere
**When** the tool tries to approve it
**Then** the API's refusal is returned as a plain message, and the tool returns the current decision list with it

**Given** a tier 3 test with Sam's screen open in Chromium
**When** a decision is approved through the tool
**Then** on the screen, with no reload, the row is gone and the count is one lower, with no message and no "Changed" mark (UJ-5)
**And** a decision open on the screen turns read-only at the next check, and an Approve pressed before that check is refused with the one refusal message

### Story 29.3: Run the canned request with one command and no model

As a developer (an API or MCP caller),
I want one command that starts the MCP server, lists its tools and prints the decision list,
So that I see it working before I connect an assistant.

**Requirements:** FR-44, NFR-2, NFR-13, AD-25, AR-94, AR-101, NFR-16 (README part of FR-44)

**Acceptance Criteria:**

**Given** Story 29.2 is merged
**When** the canned request, one script in `mcp/`, is run with one command
**Then** it starts the MCP server, lists its tools, calls the decision-list tool and prints the answer
**And** it uses no model and no API key

**Given** a fresh install with the account the install creates
**When** the canned request runs with that account in its configuration
**Then** the printed decisions match Sam's screen: the same decisions, in the same order, with the same figures, for the same as-of date

**Given** the automated tests
**When** they run
**Then** the same script runs as a test against a running stack, with no model and no key configured, and checks the printed list against the decision-list call
**And** CI finds the test under `mcp/` by Epic 1's folder convention and runs it in Epic 1's job with Node, so this epic adds no CI job

**Given** the README text for the MCP server
**When** its file is added under `docs/readme/`
**Then** it gives the canned request's command, says the MCP server runs on the person's own machine and needs Node.js, that the install does not start it and the IPM package does not install it, and gives the steps to connect an MCP client
**And** it never calls the MCP server the first ("we found none as of November 28, 2026" where a comparison is made), never says OcuDocket contains a model, and the README check passes

- DW-563: The MCP server starts only after npm ci and node tools/generate.mjs, and the generator needs python3 and ci/contract.py (ledger; routed by cr 2026-12-10)

### Story 29.4: Epic 29 burn-down

The burn-down charter (Rule 17), chartered after Epic 29's headless retrospective by the owner's answer U-186 (2026-12-10): DW-579 must be closed before Story 30.2 checks the assembled README, inside Epic 29 and without a held file. The retrospective's small MCP fixes (its action item 4) ride along, since this is the next story that touches `mcp/`.

As a developer (an API or MCP caller),
I want the README's MCP commands to be run by a test exactly as a person runs them,
So that the command the README gives is known to work, not only to be written down.

**Requirements:** FR-44, AD-25, AD-22, NFR-16 [ADDED 2026-12-10, burn-down story after the retrospective; owner answer U-186]

**Acceptance Criteria:**

**Given** a fresh install of the supplied dataset on the stack the tier 3 MCP test already installs
**When** the test takes the two `ci-run` blocks of `docs/readme/45-mcp.md` (`mcp-packages`, then `mcp-canned`) and runs them in one shell, in order, from the repository's folder of a copy of the tree, changing only the address and the account to the stack's ones
**Then** both blocks exit 0, and the printed decision list is the same as the decision-list call, so a README block that stops working turns the test red
**And** no held file is changed

- DW-579: The README part docs/readme/45-mcp.md tags its two command blocks ci-run: mcp-packages and mcp-canned, but no check ever runs them (ledger; routed by burndown 2026-12-10, U-186: close before 30.2)
- Retro action item 4 (epic-29-retro-2026-12-10.md, findings 3, 5, 6, 7): a plain stderr line instead of a raw stack trace when `node src/server.ts` starts without `generated/`; the stdout password check in `mcp/test/stack/reads.mjs` narrowed so a legitimate `/ocudocket/` in an answer cannot fail it; the header of `ci/tier3/mcp-reads.test.sh` names the canned request; the `mcp/package.json` description names the approve tool

## Epic 30: Release: the README, the rehearsal and the listing

A juror reads a README that installs as written, finds one step and one expected answer for each of the four tasks and the bonus table, and the entry is released on time with the IPM package published and a clean-machine rehearsal behind it. Each earlier epic writes its own `docs/readme/` file; this epic assembles and checks them and adds the parts that belong to the whole entry.

### Story 30.1: Write the README's whole-entry parts

As a juror,
I want a README that opens with a short summary, says what the data supports, and shows every bonus claim with where to find it,
So that I understand the entry and can check each claim.

**Requirements:** NFR-16, NFR-13, AR-105, AR-106, PRD §7, PRD §1.1 [SPLIT 2026-12-15, Contest Planner (delegation): early start piece 4]: the parts that touch no file Epic 33 or Epic 21 holds or can still change moved to Story 30.11, which runs now: the TL;DR, the Bonus Table and "Why I built this" placed word for word from the owner-approved snapshot (the Build Your Own Dataset row's text included), "A reviewer's three-minute tour" and "Five minutes as Sam" (with the due-date sentence's tour half and the "lead with what OcuDocket does" order), the published-bonus-definition parts in clear files (the Docker part's warehouse task, the IPM part's check, the community idea part, the BI part), the SCO-only notice in `10-install.md` and `40-ipm.md` (owner, `epic-30-version-sco` (2)), DW-495, DW-754, Epic 13 retro item 5, DW-446's figure rule for every figure the new parts state, and the public-text rules. This story keeps: the 1.0.0 version pin and its pinning test (its files are on Epic 33's or Epic 21's diff), the due-date sentence in `docs/readme/38-short-today.md` and DW-778, the Build Your Own Dataset row's proof check against Epic 21's part 12 (`12-second-dataset.md`: command, seed, setting), DW-755, DW-768's planning amendment, DW-777, any edit to `ci/readme.py`, the four-tasks table's links into the tour (the table is Story 30.2's), the online demo's sign-in (a release step), and the optional Tableau screenshot; it runs after Epic 33 merges [SPLIT 2026-12-15, Contest Planner (delegation): re-dispatch after Epic 33's merge: the due-date sentence in `38-short-today.md`, DW-778, DW-755 and the Planner's wording rulings on DW-794 and U-263 moved to Story 30.13, which runs now; this story keeps the 1.0.0 version pin, the Build Your Own Dataset and Embedded Python rows and their proof check (DW-790), DW-446, DW-768, DW-777, `ci/readme.py` and the rest above, and runs after Epic 21 merges] [AMENDED 2026-12-15, Contest Planner's ruling on Story 30.11's plan (N3, N4), relayed by the orchestrator: this story also places the Build Your Own Dataset and Embedded Python rows themselves, word for word from the snapshot, at Epic 21's merge; their proofs name Epic 21's paths and `OcuDocket.Ops.Generator`]

**Acceptance Criteria:**

**Given** Epic 19 is merged
**When** the whole-entry parts are added as files under `docs/readme/`
**Then** the README has a TL;DR at the top, the same text that the Open Exchange listing carries, word for word
**And** the section on what the data supports and what it does not is Story 30.6's file [MOVED 2026-12-14 to Story 30.6, Contest Planner (delegation): early start of Epic 30, wording only]
**And** the bonus table keeps the contest's posted template header, three columns, `Bonus Title | Proof | Added`, and lists ONLY the bonuses completed at the time, in the template's order (Build Your Own Dataset; Business Intelligence Visualization; Embedded Python; Docker Container Usage; IPM Package Deployment; Online Demo; Implement an InterSystems Community Idea; Find a Bug in Supply Chain Orchestrator; Complete the Survey; First Article on Developer Community; Second Article on Developer Community; Video), each with its proof and a `+`; there is no blank, placeholder or after-release row, and an unclaimed bonus has no row (this also replaces the BI part's "the Business Intelligence Visualization row keeps Proof and Added empty" below). The rows at release: Build Your Own Dataset (its "checked" sentence is the owner's U-257 wording: "Its expected figures were checked against the CSV files: most by an independent recompute, and the week-by-week simulation's results by a review.", never "by hand" and never the retired S-7 phrase) [AMENDED 2026-12-16, lead (DW-787): U-257 replaced the S-7 wording], Business Intelligence Visualization (Tableau), Embedded Python, Docker Container Usage, IPM Package Deployment (listed once the package is published with the Open Exchange listing), Online Demo (once the demo serves the release), Implement an InterSystems Community Idea, Find a Bug in Supply Chain Orchestrator; the survey, both articles and the video are added later as README-only changes, which the Contest Planner arranges. Only what has shipped is claimed, and the table says each line is subject to the published definitions; a test pins "the template's titles in order, each listed row claimed, none blank", never a row count [AMENDED 2026-12-14, owner rule via the Planner: "We shouldn't include bonuses in README that actually haven't been completed. We'll add them incrementally as we complete them." and, for IPM, "List only completed rows, but for IPM it will be listed when the Open Exchange listing is listed so it can be included."; replaces the 2026-12-08 text: "exactly the contest's posted template shape: three columns, `Bonus Title | Proof | Added`, and these 12 rows in this order: ... Video. Proof holds the links or evidence, Added holds a `+` for each claimed bonus, and an unclaimed row stays with Proof and Added empty"]
**And** the README gives the online demo's address, `https://demo.ocudocket.com/`, and the listing carries the same address

**Given** the README's top, right after the TL;DR [AMENDED 2026-12-07, owner addition relayed by the Contest Planner ("Yes, add both and send the check"), orchestrator placement]
**When** the judge's tour parts are added under `docs/readme/`
**Then** a short section "A reviewer's three-minute tour" gives numbered steps, each with a direct link into the live demo (the gate credentials as the README already gives them) and the same steps for a local install, covering the decision list, one decision opened, Approve, the four task checks, and a BI step only if the Tableau stretch (FR-49) has shipped [AMENDED 2026-12-08, Story 30.1, owner decision relayed by the Contest Planner ("We would go with Tableau, but only do the BI work if we have time. I've got a busy week this week."); replaces: "the four task checks and the Superset report"]
**And** a short section "Five minutes as Sam" tells the Monday story in plain steps, from opening the screen to approving the first decision and seeing the figures move
**And** every step matches the real screens, checked in the rehearsal (Story 30.3), and each task in the four-tasks table links to its place in the tour

**Given** the published bonus definitions (2026-12-04) [AMENDED 2026-12-04, correct course for the published BI bonus, orchestrator ruling U-64]
**When** the README is assembled
**Then** its Docker part gives the launch commands and then says to try a warehouse task, naming one
**And** its IPM part explains how a reviewer verifies that the installation succeeded
**And** its online demo part gives the URL and any demo credentials a reviewer needs (the gate comes off at release, the owner's step)
**And** its community idea part shows how the idea helps Sam manage the warehouse
**And** its BI part is written only if the Tableau stretch (FR-49) has shipped: the named SQL views, the workbook file in the repository, how a reviewer opens it in Tableau Desktop against a local install, and the decision it helps Sam make; until then no README, tour or bonus text claims the BI bonus, the Business Intelligence Visualization row keeps Proof and Added empty, and any Superset text describes a product feature, never the BI bonus [AMENDED 2026-12-08, Story 30.1, owner decision relayed by the Contest Planner ("We would go with Tableau, but only do the BI work if we have time. I've got a busy week this week."); replaces: "its BI part names Apache Superset, how to open the report on a Docker install and on the demo, and the decision it helps Sam make (FR-49)" and its HELD note of 2026-12-08]

**Given** the TL;DR, the bonus table's claims and the listing text
**When** the story places them
**Then** they are the Contest Planner's text, supplied to match the bonus plan and placed as written; the story does not draft them
**And** the story runs its checks on them: every claim's link or place exists in the release tree, every claimed bonus has shipped, the TL;DR in the README and in the listing text are identical, and the public-text rules below hold

**Given** "Why I built this"
**When** the README is assembled
**Then** it holds the owner's own first-person text, supplied by the owner and placed as written; the story does not draft it

**Given** the README
**When** it is assembled
**Then** it has no changelog (release notes are the changelog), and is in English with US spelling

**Given** every whole-entry part
**When** it is read against the public-text rules
**Then** no other entry or entrant is named, OcuDocket is never called the only entry with a decision step nor said to contain a model, "Human-in-the-loop decision support" is quoted only in a sentence that says the analysis is rule-based, the build method is stated as the BMAD Method with Claude Code as the development agents, and no InterSystems source is quoted
**And** it never says "every KPI" (it says "the KPIs of the contest's tasks") and uses "the main number of every decision opens the rows behind it" where it states that rule
- DW-446: Every README, listing and TL;DR figure equals the engine's as the screen shows it, never a hand-worked PRD figure ($31,661 and $96,135, U-134); a check fails on a differing figure (ledger; routed by orchestrator 2026-12-08)
- DW-495: The shipping-rule README part (docs/readme/55-shipping-rule.md:34) is cut back to the figures that follow the minimum days, and no README sentence claims more than a test pins (owner, U-149 F-4) (ledger; routed by orchestrator 2026-12-09) [MOVED 2026-12-15 to Story 30.11, split ruling]
- Story 30.1 brief (Contest Planner 2026-12-12, recorded at Epic 25's merge gate): the first README screen and the first tour steps state, as facts a judge can check in the demo (no comparison, no other entry named): Approve changes orders and suppliers through the product data API, all or nothing, and a failure puts everything back; "Every decision is logged with its effect before and after, and stands until a reset." beside "a failed action puts everything back and a reset restores the supplied data" (no Undo, PRD FR-12); the cautious option and its stated reason (the claim is about the demo dates only); the published back-test; the MCP server and its canned request
- Due-date sentence (Contest Planner 2026-12-12): one sentence in the judges' tour and one in docs/readme/38-short-today.md: an order counts as due on the date the store requested, with the reason from the PRD glossary and addendum 2.26 in plain words; no typed figure, no other figure or entry; a veto item with the exact words when the story writes them
- Lead with what OcuDocket does (Contest Planner, 2026-12-13): the README's first screen and the judges' tour's first minute lead with, in this order: (1) Approve changes all or nothing, a failed action puts every row back, and a failed put-back stops changes until a reset; (2) every decision is logged with its effect before and after; (3) every forecast decision has a cautious option; (4) the published back-test; (5) the MCP server; (6) five decision kinds on one list. Plain claims only: no "only" or "first", no comparison with other entries; each claim points to where a judge can see it; nothing implies an Undo (there is none)
- Epic 13 retro item 5: the side-by-side shipping-rule figures that differ by 1 unit or $1 are aligned, or the README says why [AMENDED 2026-12-13, Planner audit] [MOVED 2026-12-15 to Story 30.11, split ruling]
- Bonus Table, Build Your Own Dataset row: its proof names the generator, the seed and the one setting (Story 21.3's README part gives the exact command, seed and setting name); the public text may say the second dataset's figures are checked only once the owner's one-time review (S-7) is recorded [AMENDED 2026-12-13, owner decision reversing U-238]
- DW-754: docs/architecture.md:40 says the demo proxy passes only Sam's screen, the API and the BI dashboards, leaving out the Superset report (AD-24) (ledger; routed by spec_gate 2026-12-14) [MOVED 2026-12-15 to Story 30.11, split ruling]
- DW-755: The what-the-data-supports part (Story 30.6, docs/readme/50-what-the-data-supports.md) leaves out PRD 1.1's forecast-to-open-sales-orders ratio and the candy-canes-this-week clause (engine figure or date-derived): add them behind expected markers once Story 33.8 has merged, or leave them out (ledger; routed by spec_gate 2026-12-14) [MOVED 2026-12-15 to Story 30.13, split ruling]
- DW-768: EXPERIENCE.md, DESIGN.md and the PRD are amended to the texts Stories 30.7 and 30.10 ship (the IPM banner and refusal, the switched-off weather lines), after Epic 33 merges and before Story 30.5's release run; a planning amendment, not story code (ledger; routed by merge_gate 2026-12-14, Contest Planner's early ruling)
- DW-778: docs/readme/38-short-today.md:22 gains the clause that a shipment already chased keeps the time it was first chased and the approval does not count it (Story 30.9's behavior; the exact words are in spec-30-9's Design Notes; markers and figures unchanged) (ledger; routed by spec_gate 2026-12-14, the file is held by Epic 33) [MOVED 2026-12-15 to Story 30.13, split ruling]
- DW-790: At Epic 21's merge, place the Build Your Own Dataset and Embedded Python Bonus Table rows word for word from the owner-approved snapshot and remove both titles from NOT_YET_PLACED in python/tests/test_readme_whole_entry.py (ledger; routed by harvest 2026-12-15)
- DW-718: README part 12-second-dataset.md does not say OCUDOCKET_DATASET is read at the first install only, or how an installed instance changes to the second dataset (ledger; routed by merge_gate 2026-12-16)

### Story 30.2: Check that the assembled README carries every required part

As a juror,
I want the README to answer every question the requirements put to it,
So that I can install, check the four tasks and use the API without guessing.

**Requirements:** NFR-16, README parts of FR-1, FR-12, FR-25, FR-26, FR-31, FR-32, FR-34, FR-35, FR-39, FR-40, FR-41, FR-44, AR-71, AR-105, AD-21

**Acceptance Criteria:**

**Given** the README assembled by Epic 1's assembly from `docs/readme/`
**When** the story reads it against each required part
**Then** it finds: the note on installs set to a date after the snapshot date (FR-1); "there is no Undo" (FR-12); the task 2 example as one command with the account (FR-25); "Task 3, humidity alerts: the storm warning" (FR-26); idea DPI-I-772 quoted and linked (FR-31, when shipped); the install steps, the account, what it was tested on, that Windows through WSL 2 is not tested, and `docker compose up -d` with the default address (FR-32); the reset command (FR-34); the IPM section with what it loads, where it stops, the comparison, the message, no reset, and that the MCP server is not installed by it (FR-35); how to generate and install a second dataset (FR-39, when shipped); the back-test result and command (FR-40, when shipped); the main calls with working examples and a link to the published machine-readable contract (FR-41); the steps to connect an MCP client (FR-44, when shipped)
**And** a four-tasks section with one step and one expected answer for each

**Given** a required part is missing from another epic's file
**When** the check finds it
**Then** the story raises it as a defect against that file's owning epic and does not write it into a whole-entry file

**Given** a part for a build step that was cut at the feature freeze
**When** the README is assembled
**Then** nothing of that step appears, its bonus row included

**Given** the README check (Epic 1's)
**When** it runs on the release tree
**Then** every figure and KPI definition in the README matches `expected/` and the catalog, and every working example in the README runs against a fresh install and gives the stated answer
- DW-288: README: the 113 late-orders sentence stays behind its expected marker and names the as-of date it counts from; the demo sentence names only the shared account, never its password or the gate password (ledger; routed by merge_gate 2026-12-06)
- DW-637: ci/tests/shippable-readme.test.sh states reference figures as mutant text (m-units, m-lots, m-fourteen), against AD-21 (ledger; routed by Epic 27, U-214)
- DW-138: docs/readme/52-lots.md:20 "accepts any date" is reworded, unless Story 21.3 ships DW-137's fix first [AMENDED 2026-12-13, Planner audit]
- Epic 23 retro A-5: the expected markers on docs/readme/38-short-today.md [AMENDED 2026-12-13, Planner audit]
- DW-808: docs/readme/38-short-today.md:22's "that is 1 shipment" can read as counting the already-chased shipment: say "the approval marks 1 shipment" (markers and figures unchanged) (ledger; routed by Story 30.13's review 2026-12-16, veto U-270)
- DW-526: docs/readme/56-chase-overdue-shipments.md:11 says Confirm writes "all together or not at all" and names no late-commit limit (U-166): state the limit as part 36 does (ledger; occurrence from Story 30.13's review 2026-12-16)
- DW-814: docs/readme/53-humidity.md, after the recorded-time sentence, says word for word (U-273, pinned as a whole sentence): "Its humid period starts on Sunday evening, December 6, in US time zones (02:00 UTC on Monday, December 7), before the data's as-of date, so the warning shows how a storm warning reads, not a storm ahead." (ledger; [AMENDED 2026-12-16, U-273 at=2026-12-16T11:07:50Z#841])
- Newcomer finding B3 (2026-12-16; U-273): docs/readme/39-move-suppliers.md gains ONE plain sentence with the true cause: approving "Stop buying parts that are already covered" lowers this decision's money at risk (state the figure from a run) [AMENDED 2026-12-16, Planner U-278 option A: no figure; the sentence names the Cancel option; no new expected/ key]
- The demo's restore [AMENDED 2026-12-16, owner decision epic-30-demo-reset (option 3, 'Lets move to 10 and also mention it in the README.'); supersedes the option-2 ruling]: `src/OcuDocket/Core/Config.cls` `DefaultFreshAfter` moves from 5 to 10 with its pins (red first); the README says, word for word: "On the online demo, the list starts fresh 10 minutes after the last change; the header shows when." The 10 is written from ONE value (one place plus its pin); every README, spine and EXPERIENCE text that says 5 minutes for the demo reset says 10 (the 30-minute cap is unchanged); OCUDOCKET_FRESH_AFTER stays the override and no host setting changes (the candidate carries the default)
- U-275 (Contest Planner, 2026-12-16, KEEP as built): the label "Value on order" sits directly beside the dollar value it names ($415,894.50 on the stop-buying page); this story checks it at a 768 px tall window
- DW-819: on other data, task check 4 shows "This screen checks them against the README." beside "This screen is on other data, so nothing is compared.": show the dashboard line's second sentence only when the check compares (no new words) (ledger; Story 30.18's review 2026-12-16)
- DW-381: the humidity check's no-period line also shows while a live storm warning has failed or is detected but not yet listed: show it only when there is no live storm warning in any state (ledger; Story 30.18's review 2026-12-16)

### Story 30.3: Rehearse the install on clean machines, and check the browsers by hand

As a juror,
I want the README's install rehearsed on clean macOS and Linux machines, and the screen checked in Safari and Firefox,
So that it works the first time on my machine and in my browser.

**Requirements:** FR-32, FR-35, NFR-4, NFR-5, NFR-10, AR-100, UX-DR133, UX-DR143, UX-DR157 (UJ-3), SM-2 [AMENDED 2026-12-15, owner via the Contest Planner (`epic-30-owner-steps-answers` (1), `epic-30-owner-morning`): "Both on GitHub, no Mac." The clean-machine rehearsal runs on a GitHub-hosted ubuntu x64 runner, word for word from the README on a clean checkout of the release tree; arm64 only if a hosted arm64 Linux runner is available to this private repository at standard minutes (otherwise skipped, and the record says so; never bought); no owner Mac rehearsal; Apple Silicon is covered only by the build's local runs and is never called a clean-machine test; the IPM path runs on one hosted runner on a clean instance of the required image; the README's "tested on" line states exactly what ran clean. The hand browser checks run on the gated demo with the candidate release from Dec 16 08:00 PT, the owner's; everything automated runs first] [SPLIT 2026-12-16, Contest Planner (delegation): re-dispatch after Epic 33's merge, item 7: the automated clean-machine rehearsal, DW-781, DW-656 and DW-792 moved to Story 30.15, which runs now; this story keeps the owner's hand browser checks and the rest]

**Acceptance Criteria:**

**Given** the release tree of the candidate release
**When** the README's install is run word for word on a clean macOS machine and on a clean Linux machine (one Apple Silicon, one x64 between them)
**Then** each reaches a working Sam's screen with a complete decision list within 5 minutes of the command starting, with the image present
**And** the story records each machine by name, the image's size and how long its download took, and writes them to a `docs/readme/` file of this epic's own, as the README's "tested on" part; Epic 1's install file does not state them

**Given** each clean machine
**When** Jordan's journey is followed (UJ-3): one command, the printed address and account, sign in, the four task checks from the task-ways
**Then** every task-check row reads "Matches the README", task check 2's example answers a lot of 10 units expiring in 2028 and the README's command in a terminal gives the same lot, and the guide's steps 5 to 8 show as done

**Given** the same machines
**When** the reset command and, on one of them, the IPM path on a clean instance of the required image are run as the README states
**Then** the reset gives a usable screen within 60 seconds, and the IPM install gives the same screen, guide, four tasks and decision list

**Given** Sam's screen
**When** it is checked by hand in Safari on a Mac, in Safari on an iPad held on its side, and in Firefox, in light and in dark mode
**Then** sign-in, the decision list, an opened decision with its large-amount step, a task check and the guide work as in Chromium, and the favicons show in Safari and Firefox (UX-DR143)

**Given** one view
**When** the browser's text is set to 200%
**Then** no content or function is lost: rows wrap, fixed heights act as minimums, and nothing is cut (UX-DR133)

**Given** any check fails
**When** the story records it
**Then** it is raised as a defect to the owning epic before the release, and the rehearsal is repeated for what it affected
- DW-341: AfterInstall's restart of live items survives a job busy past the 10 s production update (the item is enabled again, not left saved disabled) and two after-install runs are serialized; exercised by the repeat-install rehearsal (ledger; routed by merge_gate 2026-12-06)
- DW-386: run the no-bash path from a clean clone with no .env [AMENDED 2026-12-13, Planner audit]
- Epic 8 retro A-4: install.sh's Superset wait goes from 300 s to match its 600 s health check [AMENDED 2026-12-13, Planner audit]
- DW-574: the Firefox hand check includes the demo's BI dashboards and portal [AMENDED 2026-12-13, Planner audit]
- DW-640: one run with a non-English browser language on the demo dashboards; if they break, the demo proxy sends English for the BI paths only [AMENDED 2026-12-13, Planner audit]
- DW-598, DW-134: the home view's KPI tiles load on both the Docker and IPM installs with the release steps on [AMENDED 2026-12-13, Planner audit]
- U-127 / Epic 20 retro A-4: the weather fetch's total-time limit (low risk) [AMENDED 2026-12-13, Planner audit]
- DW-732: ci/install-tier/log.sh checks that the decision log stack is gone before it starts the full-plan stack (a settings.sh-style removal check after log_cleanup; skip the block unless no project is left) (ledger; routed by merge_gate 2026-12-14, Contest Planner)
- DW-748: one ReraiseRace measurement on this story's rehearsal stack, its result recorded, no fix in this run; 0 closes again goes to the post-contest list with the evidence (ledger; routed by merge_gate 2026-12-14, Contest Planner)
- DW-789: Tour steps 2-3 and "Five minutes as Sam" assume stop-buying__all is still open; the rehearsal decides whether a one-line note (reset, or the demo's reset) is wanted (ledger; routed by harvest 2026-12-15)
- DW-781: The cause of the fast LOAD DATA -219 (External Language Server could not be started) in a fresh install is unknown: several -219s inside one 241 s attempt, each fast, while a start that cannot succeed takes about 60 s (ledger; routed by merge_gate 2026-12-15) [MOVED 2026-12-16 to Story 30.15, split ruling]
- DW-772: A fresh item start's worst case is about 141 s under director lock contention, above install.sh's 120 s per start (AfterInstall.StartItem: 60 s ChangesWait + one update in flight + the director's 30 s needed-update lock and 10 s active-production lock) (ledger; routed by merge_gate 2026-12-15)
- DW-792: The Docker RESULT line keeps the give-up message's RemainsMessage whole only for a last answer up to about 65 characters at the state's 350 cap; {cause} is uncapped (ledger; routed by merge_gate 2026-12-15) [MOVED 2026-12-16 to Story 30.15, split ruling]
- DW-782: IRIS logs 'Skipped rolling back N update(s)' after the install's rolled-back loads (the rows did roll back) (ledger; routed by merge_gate 2026-12-15)
- DW-776: flake: Epic 19's guide-route-clean.spec.ts whole-route test failed once locally at guide-route.ts:299 ('Cannot read properties of undefined (reading find)'): the task-checks answer had no data (ledger; routed by merge_gate 2026-12-15)
- DW-656: flake: demo/tests/capacity.test.sh busy failed once (the hold command did not print HELD; screen-when-full and units-back had no control) while tier 1 and other lanes' stacks ran; it passed 14/14 alone (ledger; routed by merge_gate 2026-12-15) [MOVED 2026-12-16 to Story 30.15, split ruling]
- DW-719: install the second dataset with the release's step list and Superset on (ledger; routed by merge_gate 2026-12-16, Epic 21's decision sheet)
- DW-815: web/browser/full-plan.spec.ts GONE OPTION's eight 30 s waits have no measured basis (Story 3.5's rule: per-wait times at 0.3 CPU locally and on a hosted run; U-256 (2)) (ledger; routed by Story 30.16 2026-12-16)
- [AMENDED 2026-12-16, OWNER DECISION via the Contest Planner, note `epic-30-hand-checks-waived`: "Skip the browser checklist."] The owner's hand browser checks (Safari on a Mac, an iPad, Firefox, light and dark, text at 200%, DW-574, DW-640) are WAIVED, never recorded as a pass; DW-574 and DW-640 are open known limits, not checked by hand; Story 30.19 pins that no README, release-note or listing text says OcuDocket was checked in Safari, on an iPad or in Firefox
- [AMENDED 2026-12-16, lead triage for the orchestrator] Bullets dispositioned: verified by 30.5's release run (DW-341 install-probes --repeat; DW-775, DW-776 flake watch); closed with a probe (DW-134, DW-719, DW-733, DW-748, DW-782, DW-815; DW-598 resolved by rehearsal 49778391326; U-265's reword already in the tree; U-127's weather total-time limit accepted as low risk); folded into 30.19 (DW-789). Open, before 30.5, awaiting the orchestrator's ruling: Epic 8 retro A-4 (install.sh's Superset wait 300 s against its 600 s health check), DW-772 (the per-start 120 s against a 141 s worst case), DW-732 (log.sh stack check), DW-386 (one no-bash check from a clean clone with no .env)
- [AMENDED 2026-12-17, orchestrator ruling] Group A (Epic 8 A-4, DW-772, DW-732, DW-386) moved to Story 30.20 (split inside Epic 30); with group A moved, every bullet of this story is dispositioned and the story closes

### Story 30.4: Time newcomers on the demo script and the whole guide

As the owner,
I want people who have never seen OcuDocket timed on the demo script and on the whole guide,
So that I know a juror sees the point within the time the requirements set.

**Requirements:** FR-36, FR-47, SM-3, UX-DR160, UX-DR158, spine "Deferred" (the two restore intervals) [AMENDED 2026-12-15, owner via the Contest Planner (`epic-30-owner-steps-answers` (2)): "Fresh AI agents." The newcomers are two fresh browser agents the Planner runs on Wednesday morning against two clean candidate stacks on the build Mac at localhost, in the demo profile with "Enter the demo" (never the gated public demo): one clean route, one used route with "stop buying" already approved; the run brings both stacks up at hand-off on the dev slots the orchestrator assigns and gives the Planner each address, the printed sign-in and how to reset each]

**Acceptance Criteria:**

**Given** the online demo with the candidate release, and a person who has not seen OcuDocket
**When** they press "Enter the demo" and follow Part 1 of the guide
**Then** they complete the demo script in 3 minutes or less, counted from the first view of Sam's screen
**And** afterward they can say what was recommended, why, and one thing the data could not show

**Given** the same person on a clean route
**When** they follow the whole guide to its finish
**Then** they finish in 5 minutes or less; and on a route that starts on a used list, where "stop buying" was already approved, a second newcomer finishes in 7 minutes or less

**Given** each run
**When** it is timed
**Then** the times are recorded against the judge's route budget (arrive 0:15, step 1 0:15, step 2 0:45, step 3 0:25, step 4 0:20, steps 5 to 8 0:25, 0:30, 0:25, 0:40, finish 0:15), and an opened decision and a task check are looked at at a laptop's window height

**Given** the restore intervals of 5 and 30 minutes
**When** the rehearsal shows whether a visitor meets a reset mid-route
**Then** the values in the demo's configuration (`OCUDOCKET_FRESH_AFTER`, `OCUDOCKET_FRESH_CAP`) are confirmed or changed, the first never above 10 minutes, and the result is recorded

**Given** a time over its target
**When** the story records it
**Then** the cause is raised to the owner with options before the release
- DW-527: re-run Story 18.9's route and race specs on the demo with OCD_DEMO_GUIDE=named, now that Story 19.1's guide marker and next-item naming exist (ledger; routed by the orchestrator 2026-12-13)

### Story 30.5: Release: freeze, publish the IPM package, write the release notes and go public

As a juror,
I want the entry released on time from a tested tree, with the IPM package published and release notes,
So that what I install and read is exactly what was rehearsed.

**Requirements:** NFR-15, NFR-12, FR-35 (publication), NFR-16, AR-97, AD-23, AD-24, SM-5

**Acceptance Criteria:**

**Given** the release procedure, a document the story writes
**When** it is followed
**Then** it states, in order: the feature freeze on Thursday, December 17, 2026, at 8 PM Pacific [AMENDED 2026-12-10, owner decision relayed by the Contest Planner: the feature freeze moves from Wednesday, December 16, to Thursday, December 17, 8 PM Pacific; the release goes on the owner's word], after which any build step not complete with its tests is cut; switching on in `release/steps` only the steps complete at the freeze; assembling the release tree and running every install tier job on it; the rehearsals (Stories 30.3 and 30.4); the demo's new volume from the release tree, its release test (Story 18.7) and then the gate turned off by its configuration value; the hour of the demo's daily install; the IPM publication through the Open Exchange listing (the owner's action); the release notes; submitting the listing (the owner's action); the contest application (the owner's action); and making the repository public (the owner's action)
**And** at each step marked as the owner's, the procedure prompts the owner with what to do and what has been checked, and waits; the story prepares and checks these steps and carries out none of them
**And** it names the public release as the owner's call (a weekday if everything is complete and green, otherwise Saturday, December 19, with Sunday, December 20, in reserve) and the code freeze on Sunday, December 20, 2026, at 11:59 PM Eastern, after which nothing is released

**Given** the release tree
**When** the owner has published the IPM package through the Open Exchange listing, as the procedure prompts
**Then** a test installs the published package with the README's IPM commands on a clean container of the required image and ends with the same check as the IPM install job

**Given** the release notes
**When** they are written
**Then** they list what the release contains by build step, are the entry's changelog, and follow the public-text rules (NFR-13)

**Given** the Open Exchange listing
**When** its text, supplied by the Contest Planner, is prepared for the owner to submit
**Then** its TL;DR is identical to the README's, word for word, and it carries the demo's address

**Given** the repository is about to go public
**When** the procedure's last check runs
**Then** no file, in the tree or anywhere in the git history, holds InterSystems reference source, a secret, an absolute path from a machine, or a description of how a shipped account or the image could be attacked, and `irislib/` and `irissys/` are in neither the tree nor the history
**And** the procedure then hands over to the Contest Planner's pre-flip list, which is kept outside the repository and run by the Planner; the procedure names that hand-over and does not copy the list
- DW-36: The public default branch is the release tree that CI assembles and checks (`ci/release-tree.sh`); nothing lands on `main` except as the release step the owner approves each time, and no workflow pushes to `main` by itself (ledger; routed by owner ruling U-35 2026-12-03)
- DW-115: Switching step 1 on in release/steps turns the step 0 install-tier checks red (they expect one setting record and custom=2) (ledger; routed by burndown 2026-12-04)

**Given** the release tree ships with only step 0 switched on [AMENDED 2026-12-05, Story 30.5, owner note U-55 under delegation]
**When** a release is prepared
**Then** the release switches step 1 on before the README's task commands are said to answer, and the release runbook names that step
- DW-361: With step 1 in release/steps, tier stacks run OcuDocket Weather: stop the weather item around ConfigTest and WeatherTest, or keep tier stacks at step 0, so tier 2 runs green (ledger; routed by merge_gate 2026-12-06)
- DW-392: InventoryTest.TestUnreadyRemovesOnlyTheDefinitionsThatReadyCreated passes when it runs before any step 1 class after a restore (Declaration.Run(5, 6) needs SC.Data.OcuHumidPeriod) (ledger; planned by merge_gate 2026-12-11)
- DW-528: Hosted CI runs the Tableau install-tier case (ci/install-tier.sh --tableau): .github/workflows/ci.yml gets a --tableau mode and its package-files pin (ledger; planned by merge_gate 2026-12-11)
- Note (Contest Planner, 2026-12-08): a hosted release run of ci.yml bills about 205 minutes (8 parallel jobs, each rounded up), so two release runs need about 410. The owner's GitHub account is on the Free plan (2,000 Linux minutes a month for private repositories); December was at about 1,725 minutes before run 13, so a release run may not start unless the owner sets a budget. That is the owner's decision; never start a hosted run without it.
- Release procedure (Contest Planner, 2026-12-13): the launch deploy sets `DEMO_INSTALL_HOUR=6` on the demo host (06:00 UTC: 1 am US Eastern, 7 am Central European, 10 pm Pacific), so the daily install runs and the outside check stops alerting saved-copy (DW-645, action item epic-18-retro-item-144). DW-120 (switching on demo-check.yml on main) and DW-575 (history before going public) stay on the owner's release-day list
- DW-111: the IPM "unchecked" install-tier case is step-aware [AMENDED 2026-12-13, Planner audit]
- DW-552: the timing guard gets a real test once step 1 is on [AMENDED 2026-12-13, Planner audit]
- U-177 / Epic 28 retro #1: the release names the steps switched on explicitly, back-test and soft goods included [AMENDED 2026-12-13, Planner audit]
- U-215 / Epic 18 retro A-4 / DW-554: `bash demo/tests/all.sh` runs on the release tree before the demo goes public [AMENDED 2026-12-13, Planner audit]
- One fully green hosted release run, no waivers, is this story's own acceptance criterion [AMENDED 2026-12-13, Planner audit]
- The owner's plan (2026-12-10): release privately first, go public Dec 17-19; the visibility flip is the owner's act [AMENDED 2026-12-13, Planner audit]
- The last check before going public: (1) DW-143: demo/release-test.py's docstring and addendum E-119, E-156 and E-228 state only the result (no shipped account can sign in from outside), never where a shipped account's password is defined or kept (owner rule: no committed file describes how a shipped account could be taken over); (2) unattended-inbox-snapshot.md is removed from the tree (home paths, loopback addresses); (3) DW-575 stays on the owner's list [AMENDED 2026-12-13, Planner audit]
- Optional one-liners: Epic 10 retro A-7 (spine arrows), Epic 17 retro A-3 [AMENDED 2026-12-13, Planner audit]
- Demo timing (Contest Planner, 2026-12-13, U-245): once the demo runs the release tree, the Planner times the 172-line stop-buying Approve once on the demo as a visitor (agree to the result notice) and records it beside U-245's basis (the demo running at this date predates e83fb8f1, so its Approve path is not comparable)
- DW-763: a tier 2 guard catches a class that leaves the change item's job holding Python files no longer on disk (a per-class change-item bridge check in ci/tier.sh, under Epic 33 A-2); if it does not fit, the post-contest list (ledger; routed by merge_gate 2026-12-14, Contest Planner)
- DW-783: the IPM install check shows that a failed Approve or Confirm on an install with no saved copy writes the -no-reset failure sentence (Story 30.10's Approve.cls:127, Confirm.cls:111 wiring, pinned only at Shape.FailureKey because ApproveTest and ConfirmTest are held); run it with the DW-751, 752, 753 and 765-767 checks on the same clean IPM install (ledger; routed by harvest 2026-12-15) [resolved 2026-12-15 by Story 30.10's review: Approve and Confirm take a ShapeClass parameter and NoResetPressTest pins the IPM sentence on a stack; the IPM install check still shows it end to end with the others]
- DW-788: Place the IPM Package Deployment and Online Demo Bonus Table rows word for word, resolve their after-release markers, remove both titles from NOT_YET_PLACED in python/tests/test_readme_whole_entry.py, and re-check the TL;DR's demo sentence, the gate and the tour's demo links (ledger; routed by harvest 2026-12-15)
- DW-774: flake (hosted only): MinimumDaysTest's cleanup gave up after 40 checks with an OcuShippingRule issue still being analyzed (ShippingRuleCase.ClearKpi), and the tier's DW-510 check found 1 uncompleted analysis (shipping-rule__all) on ci-check/epic33-run-2 (ledger; routed by merge_gate 2026-12-15)
- DW-773: Timing data: stop-buying's time outside the press wait on hosted runners (Epic 33 retro A-1; E-146): 11.164 s on run 2 against 5.760 s on run 1 and about 3.7 s locally (ledger; routed by merge_gate 2026-12-15)
- DW-757: No test shows that a press reaching its deadline while queued behind a long change-item run (a reconcile with a recovery, up to 80 s under a product hang) answers no-outcome and changes nothing; ChangesTest TestAPressWithNoOutcomeByItsDeadlineAnswersNoOutcomeAndMayStillApply shows a queued command may still apply after its no-outcome answer (ledger; routed by merge_gate 2026-12-15) [MOVED 2026-12-15 to Story 30.12]
- DW-722: Two ci/dataset.py fetch runs into one host cache at the same moment can remove each other's in-flight load/ .part file (DW-578's mechanism between two fetches), so a python-unit run fails at the dataset fetch (ledger; routed by merge_gate 2026-12-15)
- DW-749: Planning text for Story 33.5's measured pack-list layout and the Lots dataset name still to apply in files held by Epic 34: DESIGN.md lines 836 and 1047 (pack-list rows), EXPERIENCE.md:745 and mockup key-task-checks.html lines 247, 307, 317 (Candy Canes (12 ct)) (ledger; routed by merge_gate 2026-12-15)
- DW-724: refuse OCUDOCKET_DATASET=second in demo/deploy.sh, before the candidate deploy (ledger; routed by merge_gate 2026-12-16, Epic 21's decision sheet) [MOVED 2026-12-16 to Story 30.13]
- DW-799: flake: BridgeTest.RecycleWebJobs answered 'No web gateway is registered, and web jobs exist' early in a local tier 3 run; watch it on the release run (ledger; routed 2026-12-16, Epic 21's decision sheet)
- DW-800: ci.yml's time bases: the tier 3 term for Story 30.12's approve.test.sh time, the install-probes term for Story 30.14's --log browser spec, and the tier 2 split basis measured 2026-12-15 (P1 1373 s, P2 1195 s, U 67 s: limit 63 within 72) (ledger; routed by the lead 2026-12-16)
- release/steps names `1 2a health-view 3 soft-goods back-test`, the list the demo runs (the Planner's deploy of 2026-12-16, U-177: named explicitly; second-dataset left out because only the generator reads it); a difference is reported with its reason (orchestrator 2026-12-16)
- The release run adds the arm64 install job (`ubuntu-24.04-arm`); it counts like every other job: fully green, no waivers (Contest Planner ruling 2026-12-16, dispatch note epic-30-arm64-release). Spend no hosted run beyond what the plan needs
- Story 30.17 hook (2026-12-16, lead, from 30.17's plan): add to `docs/details/41-tested-on.md` [AMENDED 2026-12-17: the file moved in Story 30.19] the release run's id and its two green install jobs (x64 and arm64), with that run's records committed under `docs/rehearsal/<id>/` (`ci/tests/tested-on.test.sh` refuses a run id without its records folder)
- [AMENDED 2026-12-17, Contest Planner ruling DW-36 (publish the contract bundle on main); Story 30.22 did the tree and check part] Publishing main includes `contract/ocudocket-api.json`: commit it (`git add -f`, or drop `.gitignore` line 43), and settle `ci/static-checks.sh` line 92 (and lines 95-96 for a tracked `web/dist`) plus the `static-checks.test.sh` case "the contract bundle no longer ignored", which all assume the bundle stays ignored, before the push to main runs `ci.yml`; then confirm the README's main-branch link to the bundle resolves
- [AMENDED 2026-12-17, orchestrator GO for the release run, logged 13:4xZ] Order: (1) the DW-36 remainder lands before the hosted run, red first, so the run checks the tree main will get (the bundle tracked: `git add -f` or the `.gitignore` line dropped, the choice recorded; `ci/static-checks.sh` line 92 and lines 95-96 and the `static-checks.test.sh` case settled); (2) ONE hosted release run of ci.yml on a new `ci-check/` branch, the arm64 install job included, fully green with no waivers; a disk reading of 96% or more is reported before going on; any red stops the story and goes to the orchestrator with a diagnosis before any rerun; no hosted run beyond this one; (3) the rest of the story (procedure, release notes, the tested-on hook with the run's records, the last-check items, DW-788 where it can be done before release); (4) every owner step (push to main, tag, GitHub release, IPM and Open Exchange publication, the demo gate, visibility, confirming the README's main-branch link to the bundle after the push to main) is prepared with what to do and what was checked, and left to the owner

### Story 30.6: Make the wording corrections in the install, Superset, MCP and architecture parts

As a juror,
I want the install, Superset, MCP and architecture texts to say exactly what the product does, and a part that says what the data supports,
So that nothing I read promises more than I can check.

**Requirements:** NFR-13, NFR-16, PRD §1.1 [ADDED 2026-12-14, Contest Planner (delegation): split from Stories 30.1 and 30.5 so that Epic 30 can start early; wording only; no figure that Story 33.8 could change; an item that turns out to need a figure moves back to the later stories]

**Acceptance Criteria:**

**Given** the README parts under `docs/readme/` and `docs/architecture.md`
**When** the corrections below are made
**Then** each item is done as written, in plain US English, naming no other entry or entrant, and states no figure (a figure an item would need moves to Story 30.1 or 30.5)
**And** a new `docs/readme/` file of this epic holds a section on what the data supports and what it does not, with the four points of PRD section 1.1
**And** the statement of the all-or-nothing guarantee (DW-526) says the true thing: a failed action puts every row back, and each decision is logged with its effect before and after and stands until a reset; it names the one limit, and it never says "undo"
**And** the online demo paragraph (U-235) names exactly what the demo switches off, and nothing more
- DW-147: On the IPM path presses are refused not-open until the background step after the install records passed, and a failed step shows only in ^OcuDocket.Config; docs/readme/40-ipm.md says to sign in right after the install (ledger; routed by merge_gate 2026-12-05)
- Epic 7 retro B-2 (accepted 2026-12-06): the README's install parts (docs/readme/10-install.md, 40-ipm.md) say the live feed calls the National Weather Service every 10 minutes by default, and how to turn it off (today only .env.example says it) [AMENDED 2026-12-13, Planner audit]
- DW-289: README Superset part: only what opens and what decision it supports; no figure that is not behind an expected marker (ledger; routed by merge_gate 2026-12-06)
- DW-577: Seven wording corrections to the MCP README part (docs/readme/45-mcp.md, including its line G) are applied (ledger; routed by merge_gate 2026-12-11)
- DW-526: The README's and docs' statement of Epic 10's all-or-nothing guarantee names its one limit plainly (a write that times out and that the product commits late can leave one row changed); no public text claims an unconditional all-or-nothing guarantee (ledger; routed by merge_gate 2026-12-09, owner condition U-166)
- DW-365: docs/architecture.md says loading a dataset is the only thing with no REST call, and its decision diagram leaves out the wait for 'workflow action triggered' and the report: fix the text (ledger; routed by merge_gate 2026-12-08)
- Online demo paragraph (owner via the Contest Planner, U-235, 2026-12-13): the README's text that introduces the online demo says in plain words what is switched off there: in the BI portal, search and a pivot's sorting and paging; in Superset, Refresh dashboard (reload the page instead); and that a local install has all of it. No tour step, guide step or screenshot uses a switched-off control. No figure in seconds for an Approve is stated for the online demo (U-234)

### Story 30.7: Make the IPM banner and the weather tile say what is true

As a juror who installed OcuDocket through IPM, or who switched the weather feed off as the README says,
I want the changes-stopped banner and the live weather tile to tell me what is actually the case and what to do,
So that the screen never tells me to run a reset I do not have, or to wait for a feed I switched off.

**Requirements:** NFR-13, FR-35, FR-26 [ADDED 2026-12-14, Contest Planner (owner's delegate): split from the Epic 30 decision sheet (DW-752, DW-753, found by Story 30.6's spec gate); product text only; runs now, ahead of Stories 30.1-30.5]

**Acceptance Criteria:**

**Given** changes have stopped (an action could not be completed or put back)
**When** the banner and the changes-stopped refusal text are shown on an IPM install
**Then** they do not say that a reset starts changes again (the IPM install has no reset); they say what to do instead, as `docs/readme/40-ipm.md` does (install again on a clean instance)
**And** on a Docker install the text keeps its reset sentence as it is today

**Given** the weather source is set empty (the README's off switch)
**When** the live weather tile, and the task check's line about the live feed, are shown
**Then** they say the live feed is switched off, not that the weather source has not answered yet
**And** with a source set, the tile and the task line read as they do today

**Given** each fix
**When** its pinning test is written
**Then** the test is shown red on today's text before the fix (Rule 19), states no figure, and the new text follows the public-text rules (plain US English, no other entry or entrant named, never "undo")
- DW-752: On the IPM path a failed put-back stops changes for good, but the banner says A reset starts changes again, and the IPM install has no reset (ledger; routed by the Contest Planner 2026-12-14)
- DW-753: With the weather source set empty (the README's off switch), the live weather tile reads The weather source has not answered yet, for good (ledger; routed by the Contest Planner 2026-12-14)

### Story 30.8: Give a press refused before the install finishes its own reason

As a juror who installed OcuDocket through IPM,
I want a press I make before the install's background step has finished to say so plainly,
So that I wait for the install instead of thinking something changed under me.

**Requirements:** NFR-13, FR-35 [ADDED 2026-12-14, Contest Planner (owner's delegate): split from the Epic 30 decision sheet (DW-751, found by Story 30.6's spec gate); waits for Epic 33's merge (it needs `contract/codes.json` as Epic 33 leaves it, and Story 33.10 edits Ops/AfterInstall.cls's readiness); runs ahead of the IPM install check in Story 30.2 or 30.5] [SPLIT 2026-12-14, split ruling (Contest Planner's re-dispatch): the Planner's early rulings routed DW-765, DW-766 and DW-767 here; DW-751's files (`contract/codes.json`, `src/OcuDocket/Ops/AfterInstall.cls`) still overlap Epic 33's open branch, so those three moved to Story 30.10, which runs now, and DW-751 stays here and waits for Epic 33]

**Acceptance Criteria:**

**Given** an IPM install whose background step after the install has not yet passed (SavedCopy.IsReady() is false)
**When** a press arrives (Approve, Confirm, or a settings change)
**Then** it is refused with a refusal code of its own, distinct from `not-open`, recorded in `contract/codes.json`, and changes nothing
**And** the code's public text says plainly that OcuDocket is still finishing its install, and what to do: wait, or check IsReady()

**Given** the install's background step has passed
**When** the same presses arrive
**Then** they answer as they do today

**Given** the fix
**When** its pinning test is written
**Then** the test is shown red on today's answer before the fix (Rule 19), and the IPM install check in Story 30.2 or 30.5 verifies DW-751, DW-752 and DW-753 on one clean IPM install
- DW-751: Before the IPM after-install step passes, Approve answers a generic failure and Confirm/settings answer not-open, whose text (Something changed before your press arrived) gives the wrong reason (ledger; routed by the Contest Planner 2026-12-14)

### Story 30.9: Keep the first chased instant and leave chased shipments out of short today

As Sam, who confirmed the chase job before approving a short today decision,
I want short today to leave the shipments I already chased alone,
So that each chased time stays the time I chased it, and the count says only what is newly chased.

**Requirements:** FR-21, NFR-13 [ADDED 2026-12-14, Contest Planner (owner's delegate), U-254: from Epic 26's retrospective (F-1, DW-764) and its F-8; runs after Epic 26's merge, red first; if it would change any expected figure it waits for Epic 21's merge and the figure goes to the Contest Planner before it lands]

**Acceptance Criteria:**

**Given** a shipment of the part that is already chased (the chase job's Confirm recorded its chased instant)
**When** a later short today Approve runs, whichever option
**Then** it does not mark that shipment again: its chased instant stays the first one
**And** short today's plan and its count (the option sentence and the result: "N shipments are marked as chased") leave already-chased shipments out, so the count names only shipments newly marked

**Given** the fix
**When** its tests are written
**Then** a tier 1 test on marked tables pins it and is shown red on today's code first (Rule 19), and one tier 3 step runs the chase-first order (the chase job's Confirm, then a short today Approve) and checks the instant and the count

**Given** the overdue cell's text ("at least as long as the longest delivery on record")
**When** it is shown in short today's rows, in the chase job's rows and in the contract example
**Then** it is cased the same way as its list's other cells, in both lists and in the contract example, and the tier 3 check compares it exactly, not lowercased (Epic 26 retro F-8)

**Given** the supplied dataset and the second dataset
**When** the fix lands
**Then** no expected figure changes on a fresh install; if one would, the story stops, waits for Epic 21's merge, and the exact figures go to the Contest Planner before they land (the second dataset's figures were reviewed under S-7)
- DW-764: A short today Approve after the chase job's Confirm re-marks already chased shipments: it overwrites the chased instant and its option and result count them as newly chased (ledger; routed by the Contest Planner 2026-12-14, U-254)

### Story 30.10: Make the remaining IPM reset sentences and the feed health view say what is true

As a juror who installed OcuDocket through IPM, or who switched the weather feed off as the README says,
I want every sentence that names a reset, and the feed health view, to say what is true on my install,
So that no screen sends me to a reset I do not have, or to wait for a feed I switched off.

**Requirements:** NFR-13, FR-35, FR-26 [ADDED 2026-12-14, split from Story 30.8 (split ruling): the Contest Planner's early rulings (owner's delegate) on DW-765, DW-766 and DW-767; DW-751 stays in Story 30.8, whose files overlap Epic 33's open branch; this story runs now, red first, and the IPM install check in Story 30.2 or 30.5 verifies it on the same clean IPM install]

**Acceptance Criteria:**

**Given** changes have stopped on an IPM install (an install with no saved copy)
**When** the banner is shown
**Then** it is one line: "An action could not be completed or put back. Install again on a clean instance." (DW-766); the changes-stopped refusal text may stay longer

**Given** an install with no saved copy (IPM)
**When** any other text that names a reset is shown (the failed-action texts in Items.cls, the changed mark in Checks.cls, the local empty-list and guide texts, and any other the plan finds)
**Then** it says to install again on a clean instance, or says nothing about a reset (DW-765)
**And** on a Docker install every such text reads as it does today

**Given** the weather source is set empty (the README's off switch)
**When** the feed health view shows the weather feed's line
**Then** it says "The live weather feed is switched off." (DW-767), the same words as the tile; with a source set, it reads as today

**Given** each fix
**When** its pinning test is written
**Then** the test is shown red on today's text before the fix (Rule 19), states no figure, and the new text follows the public-text rules (plain US English, no other entry or entrant named, never "undo")
- DW-765: Other catalog sentences still name a reset on an install with no saved copy (IPM): items.failed.* (Items.cls), checks.mark.changed (Checks.cls), and decision-list.none-left.local, guide-part-one.nothing.local (ledger; routed by merge_gate 2026-12-14, Contest Planner's early ruling)
- DW-766: The IPM changes-stopped banner wraps to two lines at 1024 px; it becomes the one line "An action could not be completed or put back. Install again on a clean instance." (ledger; routed by merge_gate 2026-12-14, Contest Planner's early ruling)
- DW-767: With the weather source set empty, the feed health view's line reads No attempt has been made yet. for good; it says "The live weather feed is switched off." (ledger; routed by merge_gate 2026-12-14, Contest Planner's early ruling)

### Story 30.11: Write the README's whole-entry parts that need neither Epic 33 nor Epic 21

As a juror,
I want the README to open with a short summary, a three-minute tour and Sam's Monday in five minutes, and to show every completed bonus with where to find it,
So that I understand the entry and can check each claim before Epics 33 and 21 have merged.

**Requirements:** NFR-16, NFR-13, AR-105, AR-106, PRD §7 [SPLIT 2026-12-15, Contest Planner (delegation): early start piece 4]: split from Story 30.1; its files are new whole-entry parts under `docs/readme/` and the clear parts `10-install.md`, `40-ipm.md`, `55-shipping-rule.md`, `16-tableau.md`, `59-feed-health.md` and `docs/architecture.md`, none on OCD-epic33's or OCD-epic21's diff (overlap check 2026-12-15); nothing that needs Epic 33's install fix or Epic 21's part 12 is written here; an AC that turns out to need a held file goes back to Story 30.1

**Acceptance Criteria:**

**Given** the owner-approved texts (the Contest Planner's snapshot of 2026-12-14, replaced 2026-12-15 for the dataset row, `epic-30-texts`)
**When** the whole-entry parts are added as new files under `docs/readme/`, named so that the release tree's name-order assembly puts the TL;DR first and the tour right after it
**Then** the TL;DR, the Bonus Table and "Why I built this" are placed word for word: never drafted or reworded; only the `[AFTER release]` markers are left for the release (the zpm registry line once the package name is published, the demo's sign-in once the gate comes off), and they are not shown as bracketed text in the README
**And** the Bonus Table keeps the header `Bonus Title | Proof | Added`, lists only completed bonuses in the template's order, each with its proof and a `+`, with no blank, placeholder or after-release row, and has no Status column; a test pins "the template's titles in order, each listed row claimed, none blank", never a row count (Story 30.1's amended AC, `epic-30-bonus-table`)
**And** the Build Your Own Dataset row's text is the snapshot's, its E21R-6 sentence included ("Its expected figures were checked against the CSV files: most by an independent recompute, and the week-by-week simulation's results by a review."), never "by hand" and never the retired S-7 wording (U-257; DW-787's residual for this story) [AMENDED 2026-12-15, split ruling: replaces Story 30.1's "S-7 wording: 'checked against the CSV files by an independent recompute and a review'"]; checking its proof against Epic 21's part 12 stays in Story 30.1 [AMENDED 2026-12-15, Contest Planner's ruling (N3, N4): this AC and the Embedded Python row go back to Story 30.1, placed at Epic 21's merge; this story places the Business Intelligence Visualization, Docker Container Usage, Implement an InterSystems Community Idea and Find a Bug rows; the TL;DR is the replaced snapshot's ("plus three warehouse jobs", sha256 prefix dcec1603260e3bcc)]
**And** the IPM Package Deployment and Online Demo rows, which the owner's rule lists only once the package is published with the listing and the demo serves the release, are not placed now: their snapshot text is recorded word for word for Story 30.5's release step (a `DW-n` routed to 30.5); the TL;DR's and the rows' `[AFTER release]` re-checks are 30.5's too

**Given** the README's top, right after the TL;DR
**When** the judge's tour parts are added
**Then** "A reviewer's three-minute tour" gives numbered steps, each with a direct link into the live demo and the same steps for a local install, covering the decision list, one decision opened, Approve, the four task checks, and the Tableau BI step (Epic 31 has shipped)
**And** "Five minutes as Sam" tells the Monday story in plain steps, from opening the screen to approving the first decision and seeing the figures move
**And** both are written against the real screens on the current tree (each step is checked again in Story 30.3's rehearsal)
**And** the first screen and the tour's first minute lead with, in this order: (1) Approve changes all or nothing, a failed action puts every row back, and a failed put-back stops changes until a reset; (2) every decision is logged with its effect before and after; (3) every forecast decision has a cautious option; (4) the published back-test; (5) the MCP server; (6) five decision kinds on one list; plain claims only, each pointing to where a judge can see it, nothing implying an Undo (Story 30.1 brief of 2026-12-12 and "lead with what OcuDocket does" of 2026-12-13)
**And** the tour holds the due-date sentence's tour half: an order counts as due on the date the store requested, with the reason from the PRD glossary and addendum 2.26 in plain words; no typed figure; a veto item records the exact words (the half in `38-short-today.md` stays in Story 30.1)

**Given** the published bonus definitions (2026-12-04) and the owner's SCO notice (`epic-30-version-sco` (2))
**When** the clear install and bonus parts are checked
**Then** `docs/readme/10-install.md` starts "OcuDocket runs only on InterSystems Supply Chain Orchestrator." (the image name kept) and its Docker part, after the launch commands, says to try a warehouse task, naming one
**And** `docs/readme/40-ipm.md`'s first paragraph says "It does not install on plain InterSystems IRIS.", true as the code makes it (the story cites where), and the part still explains how a reviewer verifies that the installation succeeded
**And** the community idea part shows how the idea helps Sam manage the warehouse, and the BI part names the SQL views, the workbook file, how to open it in Tableau Desktop against a local install and the decision it helps Sam make (each added only where missing)

**Given** every whole-entry part and every part this story edits
**When** it is read against the public-text rules
**Then** no other entry or entrant is named, OcuDocket is never called the only entry with a decision step nor said to contain a model, "Human-in-the-loop decision support" is quoted only in a sentence that says the analysis is rule-based, the build method is stated as the BMAD Method with Claude Code as the development agents where it is stated, no InterSystems source is quoted, it never says "every KPI" (it says "the KPIs of the contest's tasks") and uses "the main number of every decision opens the rows behind it" where it states that rule, there is no changelog, and the English uses US spelling
**And** every figure the new parts state equals the engine's figure as the screen shows it, behind an expected marker where `ci/readme.py` reads it (DW-446's rule, for this story's parts; the entry stays with Story 30.1 for the rest of the README)
**And** the story's README checks (claims, links, the public-text rules) are shown failing before the parts exist (red first), and live in files that neither Epic 33 nor Epic 21 holds (not `ci/static-checks.sh`, not `ci/readme.py`)
- DW-495: The shipping-rule README part (docs/readme/55-shipping-rule.md:34) is cut back to the figures that follow the minimum days, and no README sentence claims more than a test pins (owner, U-149 F-4) (ledger; routed by orchestrator 2026-12-09; moved from Story 30.1 by the split ruling 2026-12-15)
- DW-754: docs/architecture.md:40 says the demo proxy passes only Sam's screen, the API and the BI dashboards, leaving out the Superset report (AD-24) (ledger; routed by spec_gate 2026-12-14; moved from Story 30.1 by the split ruling 2026-12-15)
- Epic 13 retro item 5: the side-by-side shipping-rule figures that differ by 1 unit or $1 are aligned, or the README says why (moved from Story 30.1 by the split ruling 2026-12-15)

### Story 30.12: Answer the queued Approve within its deadline, and show the true result after a late apply

As a juror who presses Approve while OcuDocket is still busy,
I want my Approve answered with its real outcome inside the press deadline, and the screen to show what actually happened if the change lands after an answer,
So that I never read a decision as failed and put back when it was applied.

**Requirements:** NFR-13, FR-12, FR-35, AD-3 [ADDED 2026-12-15, Contest Planner (owner's delegate), U-264 (`epic-30-dw682-blocker`): Epic 33's merge made DW-682 an Epic 30 RELEASE BLOCKER; this one story runs ahead of Story 30.5, and 30.5's release run gets no waiver; the REJECTED Epic 33 retrospective verdict stays on record and its A-9 is adopted here]

**Acceptance Criteria:**

**Given** the hosted tier 3 sequence that answered 503 no-outcome (run-4, run 49626004643: the queued Approve run straight after the slow-reconcile case, which logged Analysis error 885; the Approve answered 503 no-outcome at 49.44 s and then applied at 57.72 s; runs 2 and 3 applied at 42.84 s and 41.70 s against the 50 s press deadline)
**When** the story's red-first test runs on the unfixed tree
**Then** it reproduces the hosted 503 as it happened: the queued Approve run straight after the slow-reconcile case, shown red before the fix (Rule 19; Epic 33 retro A-9), and green after it

**Given** the fix
**When** a queued Approve waits behind a slow change-item run
**Then** it is answered within its deadline with its outcome, and the cause is fixed where it lies, not by the deadline alone: raising the 50 s press deadline is not a fix by itself, and any change to a deadline carries a measured basis written down (Story 3.5's rule) and keeps 50 s plus Run's parts under the 60 s gateway (U-253 A-7 pin)

**Given** a press answered 503 no-outcome whose decision applies later
**When** the screen shows that answer, and again once the decision settles
**Then** the screen never reads as failed and put back (the README promises that a failed action puts everything back); it says the outcome is not known yet, and once the decision settles it shows the true result (applied, or failed and put back); a test pins both screens [MOVED 2026-12-15 to Story 30.14, split ruling: Story 30.12's plan found the cause and the screen share no file]

**Given** the story's measurements
**When** they are recorded
**Then** DW-773 keeps its limit and its run-to-run swing (7.677 s on run-3, 17.284 s on run-4) is written in the story's notes; the tier 3 disk reading is reported to the orchestrator before Story 30.5's run if it reaches 96%
- DW-682: The queued Approve answered 503 no-outcome at 49.44 s on ci-check/epic33-run-4 and applied at 57.72 s (Analysis error 885 in the slow case before it); a release blocker (U-264) (ledger; routed by merge_gate 2026-12-15, re-owned to this story)
- DW-757: No test shows that a press reaching its deadline while queued behind a long change-item run answers no-outcome and changes nothing, or applies and says so; ChangesTest shows a queued command may still apply after its no-outcome answer (ledger; routed by Epic 33's burn-down to Story 30.5, re-owned to this story 2026-12-15)

### Story 30.13: Apply the README wording rulings and the short-today sentences that need only Epic 33

As a juror,
I want the README's limit sentence, the tour's due-date sentence and the short-today part to say exactly what the product does,
So that every sentence I check holds.

**Requirements:** NFR-16, NFR-13, PRD §7 [SPLIT 2026-12-15, Contest Planner (delegation): re-dispatch after Epic 33's merge (`epic-30-after-33`, `epic-30-dw794-u262-u263`, `epic-30-u258-u259`)]: split from Story 30.1; the files it edits (`docs/readme/36-no-undo.md`, `02-tour.md`, `38-short-today.md`, `50-what-the-data-supports.md`) are on no open epic's diff once Epic 33 has merged (overlap check 2026-12-15 against OCD-epic21); nothing Epic 21 owns is written here; an AC that turns out to need a file Epic 21 holds goes back to Story 30.1

**Acceptance Criteria:**

**Given** the Contest Planner's ruling on DW-794 (`epic-30-dw794-u262-u263`, option a)
**When** the limit sentence is read in `docs/readme/36-no-undo.md` and the tour
**Then** it says a late-committed write "can leave one row changed" (the listing's Approve bullet carries the same words in the snapshot), and `docs/readme/39-move-suppliers.md` keeps "one order or line", which is true there
**And** the tour's due-date sentence ends at "...and does not use the dataset's committed dates." (U-263's one cut: "which carry no information" is dropped)

**Given** `docs/readme/38-short-today.md`
**When** this story edits it
**Then** it holds the due-date sentence's README half: one sentence saying an order counts as due on the date the store requested, with the reason from the PRD glossary and addendum 2.26 in plain words, no typed figure, matching the tour's sentence (a veto item records the exact words)
**And** line 22 carries DW-778's exact words from spec-30-9's Design Notes: a shipment already chased keeps the time it was first chased and the approval does not count it (markers and figures unchanged); Story 30.2's claims check finds line 22 with the chase-first clause (U-258)

**Given** DW-755 and Story 33.8 merged
**When** the what-the-data-supports part is checked
**Then** PRD 1.1's forecast-to-open-sales-orders ratio and the candy-canes-this-week clause are added behind expected markers as the engine's figures, or left out with the reason in the story's notes

**Given** every sentence this story writes
**When** it is read against the public-text rules
**Then** it claims only what the product does (DW-446's figure rule; the rules of Story 30.1's last ACs), and the story's checks are shown failing before the edits (red first)
- DW-794: Approve's limit sentence says a late-committed write can leave one order or line changed (36-no-undo.md:9, the tour's first lead bullet), but two kinds write other rows: "one row" by the Planner's ruling (ledger; decided by the owner via the Planner 2026-12-15)
- DW-778: docs/readme/38-short-today.md:22 gains the clause that a shipment already chased keeps the time it was first chased and the approval does not count it (exact words in spec-30-9's Design Notes) (ledger; routed by spec_gate 2026-12-14; moved from Story 30.1 by the split ruling 2026-12-15)
- DW-755: The what-the-data-supports part leaves out PRD 1.1's forecast-to-open-sales-orders ratio and the candy-canes-this-week clause: add them behind expected markers now that Story 33.8 has merged, or leave them out (ledger; routed by spec_gate 2026-12-14; moved from Story 30.1 by the split ruling 2026-12-15)

**Given** the demo host's deploy (DW-724, wanted before the candidate's demo deploy) [AMENDED 2026-12-16, lead: moved from Story 30.5, Epic 21's decision sheet routing]
**When** its config sets `OCUDOCKET_DATASET=second`
**Then** `demo/deploy.sh` refuses it up front with a plain line (the demo's dataset step reads only the supplied dataset's upstream), pinned by a test, red first
- DW-724: The demo host accepts OCUDOCKET_DATASET=second (demo/deploy.sh) but demo/dataset.py refuses a generated manifest and reads upstream/, so a demo set to the second dataset would fail its daily install (ledger; routed by merge_gate 2026-12-16 to Story 30.5; moved to this story by the lead 2026-12-16)

### Story 30.14: Show a press with no known outcome as not known yet, then its true result

As a juror whose press was answered "no outcome",
I want the screen to say the outcome is not known yet, and then show what really happened once the decision settles,
So that I never read a decision as failed and put back when it was applied.

**Requirements:** NFR-13, FR-12, AD-14 [SPLIT 2026-12-15, Story 30.12's plan (Contest Planner's U-264 condition 4): the screen half of the DW-682 release blocker; it runs ahead of Story 30.5, whose release run gets no waiver]

**Acceptance Criteria:**

**Given** a press (Approve, Confirm, a minimum-days change) answered 503 `no-outcome`
**When** the screen shows that answer
**Then** it never reads as failed and put back (the README promises that a failed action puts everything back; today every non-refusal error, 503 `no-outcome` included, shows "OcuDocket could not load or do that."): it says the outcome is not known yet

**Given** the same press, whose decision applies later (measured on Story 30.12's stack: the late apply came about 20 s after the 503)
**When** the decision settles (AD-14's refetch on a version move)
**Then** the screen shows the true result: applied, or failed and put back; a web spec pins both screens and a browser spec under `web/browser/` shows them on a stack
**And** any new screen text is recorded with its evidence (a veto item)
- DW-757: the screen half: after a no-outcome answer a late apply is shown as applied, never as failed (the server half is pinned by Story 30.12's tier 3 check 6) (ledger; split from Story 30.12 2026-12-15)

### Story 30.15: Rehearse the README install on a clean hosted runner

As a juror,
I want the README's install rehearsed word for word on a clean machine, with its times measured,
So that it works the first time on my machine and the README says exactly what ran clean.

**Requirements:** FR-32, FR-35, NFR-4, NFR-5, NFR-10, AR-100, SM-2 [SPLIT 2026-12-15, Contest Planner (delegation): re-dispatch after Epic 33's merge, item 7; the automated parts of Story 30.3 run now, the owner's hand browser checks wait for Dec 16 08:00 PT (`epic-30-owner-morning`)] [owner via the Contest Planner (`epic-30-owner-steps-answers` (1)): "Both on GitHub, no Mac."]

[SPLIT 2026-12-16, lead: the README "tested on" part and the budget table (the ACs that need the hosted run's records) moved to Story 30.17; this story builds the rehearsal and runs it]

**Acceptance Criteria:**

**Given** a clean checkout of the release tree (the tree `ci/release-tree.sh` assembles, as a juror receives it) on a GitHub-hosted ubuntu x64 runner
**When** the README's install is run word for word (`./install.sh`, then sign-in as the README states)
**Then** the run records: command start to a complete decision list (target 5 minutes or less), the image's size and how long its download took, and the README's reset reaching a usable screen (target 60 seconds or less)
**And** Jordan's journey (UJ-3) runs through the automated checks as far as they reach on that runner: the printed address and account, sign in, the four task checks reading "Matches the README", task check 2's lot, the guide's steps 5 to 8

**Given** the IPM path
**When** it runs on one hosted runner, on a clean instance of the required image, as `docs/readme/40-ipm.md` states it
**Then** the IPM install gives the same screen, guide, four tasks and decision list, and the run records its time

**Given** an arm64 Linux runner: GitHub's standard `ubuntu-24.04-arm` runner is available to private repositories at standard minutes (GitHub changelog 2026-01-29; docs: 2 vCPU, 8 GB, 14 GB SSD in private repositories), so nothing is bought
**When** the same rehearsal runs on it (if the required image has no arm64 build, or the runner cannot run it, the record says so and the arm64 run is skipped)
**Then** it records the same times as the x64 run

**Given** the results
**When** they are written up
**Then** a `docs/readme/` part of this epic's own gives the README's "tested on" line, stating exactly what ran clean (the runner image, the CPU kind, the times); Apple Silicon is covered only by the build's local runs and is never called a clean-machine test
**And** one install-time budget table sums every bounded wait on the install path against install.sh's 3060 s and the install tier's 300 s (five item starts at up to about 141 s each, Ready at up to about 210 s, the package load), measured on the rehearsal (Epic 33 retro A-11; DW-772, DW-791)
**And** a failure is raised as a defect to the owning story before the release, and the rehearsal repeats what it affected
- DW-781: The cause of the fast LOAD DATA -219 in a fresh install is unknown: the rehearsal's installs print the -219 count and the language server's state (ledger; routed by merge_gate 2026-12-15; moved from Story 30.3 by the split ruling)
- DW-656: flake: demo/tests/capacity.test.sh busy failed once under load: re-run it alone and under load in the rehearsal; flake only unless it fails alone (ledger; routed by merge_gate 2026-12-15; moved from Story 30.3 by the split ruling)
- DW-792: The Docker RESULT line keeps the give-up message whole only up to about 65 characters: decide the cut with the install texts in the rehearsal (ledger; routed by merge_gate 2026-12-15; moved from Story 30.3 by the split ruling)

### Story 30.16: Apply the Planner's answers on the not-ready and no-outcome texts, part 12 and the install's give-up line

As a juror,
I want every refusal and answer, on the screen, the API and the MCP server, to say what is true and what I can do,
So that I am never told to run a command I cannot run, or that a press failed when it may still apply.

**Requirements:** NFR-13, FR-12, FR-35 [ADDED 2026-12-16, Contest Planner (owner's delegate) answers U-266, U-267, U-268, U-269, U-265 and U-256, relayed by the orchestrator: one small Epic 30 story before Story 30.5]

**Acceptance Criteria:**

**Given** the not-ready refusal (`common.error.not-ready`, U-266 (1) and (3))
**When** a press is refused while OcuDocket is not ready
**Then** the sentence ends after "Wait, then press again." and names no command a demo visitor cannot run
**And** the README's install part gives the readiness check (`Write ##class(OcuDocket.Core.SavedCopy).IsReady()` in the SC namespace) with its 1/0 meaning, plus one sentence: if it keeps printing 0, the install did not finish, and the IPM part's remedy applies (install again on a clean instance); every pin of the old words follows the new ones

**Given** a press answered 503 `no-outcome` on the API or the MCP channel (U-268 (4), DW-805)
**When** the answer's message is read
**Then** it does not read as failed: `common.error.no-outcome` is "Not known yet. The action has not finished, and it may still be applied." (the screen's not-known-yet meaning), the contract text and `contract/codes.json` agree, and a test pins it red first

**Given** `docs/readme/12-second-dataset.md` (U-267, U-269 (2) reversed)
**When** the README is assembled
**Then** right after the `.env` code block it carries, word for word: "The install reads this setting only the first time. An instance that is already installed keeps its dataset: to change it, run `docker compose down -v`, which deletes the instance and all its data, then run `./install.sh` again." (replacing Story 30.1's shorter line), and the README part tests pin each whole sentence

**Given** the install's give-up text (U-265, with DW-792)
**When** it is read
**Then** "When it gave up, its Java process ..." reads "When the installer stopped waiting, its Java process ...", the RESULT line's cap (2000, Story 30.15) is re-checked with the longer words, and every pin that quotes it is updated

**Given** Epic 26's test of the release-after order (U-256 at its conditions)
**When** this story checks it
**Then** the test still asserts the gone-option failure notice before Try again is pressed, its three 30 s waits carry their basis next to them (Story 3.5's rule: measured locally at 0.3 CPU and on a hosted run) or a DW to Story 30.3 records it, and the ruling is recorded in the test's comments
- DW-813: ci/tests/addendum.test.sh has no pin for E-131's 2000-character amendment and its header still says the cut is 1000 (ledger; routed by Story 30.15's adjudication 2026-12-16)
- U-271 (2026-12-16): the RESULT line's worst-case message is pinned at its full length under the 2000-character cut (the remedy survives whole)

### Story 30.17: Write the README's "tested on" part and the install-time budget from the hosted rehearsal

As a juror,
I want the README to say exactly what ran clean and how long it took,
So that I know what to expect on my machine.

**Requirements:** FR-32, NFR-4, NFR-5, SM-2 [SPLIT 2026-12-16, lead: Story 30.15's pass 2, which needs the hosted rehearsal run between the passes; Story 30.15 builds and runs the rehearsal, this story writes from its records]

**Acceptance Criteria:**

**Given** the committed records of Story 30.15's hosted rehearsal run (x64, arm64, IPM)
**When** this story writes them up
**Then** a `docs/readme/` part of this epic's own gives the README's "tested on" line, stating exactly what ran clean (the runner images, the CPU kinds, the times), never calling Apple Silicon a clean-machine test, and a test pins every figure in it against the records
**And** one install-time budget table (Epic 33 retro A-11; DW-772, DW-791) sums every bounded wait on the install path against install.sh's 3060 s and the install tier's 300 s, measured on the rehearsal
**And** each failed row of a record is raised as a defect to its owning story before the release
- The tested-on part names x64 and arm64 only if both install jobs are green in Story 30.5's release run, with that run's id (Contest Planner ruling 2026-12-16, epic-30-arm64-release); until then it states the rehearsal's records only
- DW-656 (Contest Planner ruling 2026-12-16, epic-30-capacity-dw656, option 1, no hosted rerun): `demo/capacity-test.py` prints the hold command's own lines when the hold fails (tier 1 test, red first if it can be); then ONE run of `demo/tests/capacity.test.sh busy`, alone and with NO Docker CPU or memory limit (standing owner rule), on a throwaway stack, only after the orchestrator says the newcomer timings are done; it must not move Story 30.5's go (else stop at the evidence and use the known-limit wording). The README makes no hosted capacity claim: it cites only the demo host's measured figures with their date. DW-656's verdict states the numbers: local with other stacks 1 fail; local alone 14/14; hosted alone 1/1 fail; and the new local result. A hold-path defect a demo visitor could hit (the screen when full, units back) is reported to the orchestrator before Story 30.5

### Story 30.18: Make the screen's words true where the newcomers stumbled

As a juror,
I want each label on the screen to say what the screen shows,
So that I am not stopped by a word that reads the wrong way.

**Requirements:** NFR-13, FR-27 [ADDED 2026-12-16, lead: the newcomer timings of 2026-12-16 (Contest Planner's agents, findings A1, A2, A3, A5, A6, B1, B2, B7), triaged by the lead; public text, veto]

**Acceptance Criteria:**

**Given** the screen's catalog
**When** a newcomer reads it
**Then** these keys read, word for word (placeholders as now):
- `guide-part-one.open.label`: "Open a decision" (A5: on a used copy the step opens the next decision in the designed order, not the largest)
- `warehouse.task.dashboard-line`: "The dashboard shows these figures as charts. This screen checks them against the README." (A2: the page has no decision)
- `short-today.chased.one` / `.many`: "overdue shipment is" / "overdue shipments are" ("1 overdue shipment is marked as chased.", A6)
- `stop-buying.fact.on-order`: labeled as the value on order for the parts already covered through the horizon (B1: the unlabeled $415,894.50)
- `stop-buying.option.cancel.agree` / `defer.agree`: "Agree to cancel {linesShort} worth {value}" / "Agree to defer {linesShort} worth {value}" (B2: "cancel" read as dismiss)
- `stop-buying.note.defer` gains "The deferred lines still arrive after {horizon}." (A3: Defer's effect equals Cancel's within the horizon, by design)
- `press.progress.later`: "Still working. This can take up to a minute." (B7: an Approve takes 7 to 15 s, measured)
- `humidity.task.no-period`: "The live forecast has no humid period in the next 48 hours: no {hours} in a row at {threshold} or more." (A1: beside "Forecast peak: 96%")
**And** every pin, contract example and UX document line that quotes an old text follows the new one, red first

### Story 30.19: Make the README a two-minute read, with the detail in linked docs

As a juror,
I want the README to show what OcuDocket does in two minutes, with screenshots, and the detail one link away,
So that I can judge it without reading 13,000 words.

**Requirements:** NFR-16, FR-32 (README parts), AD-21, AD-23 [ADDED 2026-12-16, OWNER DECISION via the Contest Planner ("Yes, plan a README pass, but lets get it into the release." / on the plan: "go ahead"), brief `collateral/readme-pass-brief-2026-12-16.md`, dispatch note `epic-30-readme-pass`; inserted inside Epic 30 before Story 30.5, like a split story]

**Acceptance Criteria:**

**Given** the release tree's README.md (assembled by `ci/release-tree.sh`)
**When** it is measured with `wc -w`
**Then** it has about 4,500 words (from 12,963), and it keeps, in this order: 01-tldr, 03-five-minutes-as-sam, 04-why-i-built-this and 05-bonus-table word for word (owner-approved; 05 with the U-278 change); three screenshots right under the TL;DR at `docs/images/decision-list.png`, `docs/images/decision-options.png` and `docs/images/decision-log.png`, each with plain alt text; 02-tour cut from 634 to about 350 words with its numbered steps; a new short section "The four tasks" (one line per contest task saying where it lives: on-time KPI, next-lot API, humidity issue, warehouse dashboard; each linking its detail doc; the lot API's ci-run command block moved here from 52-lots unchanged); then 09-online-demo, 10-install, 40-ipm, 20-reset, 30-api, 35-decisions, 36-no-undo, 45-mcp, 70-back-test and 12-second-dataset
**And** every ci-run block stays in README.md word for word, so the install tier runs the same commands

**Given** the trimmed tour
**When** it replaces the "all or nothing" bullet
**Then** it says in plain words that if a write fails, OcuDocket puts back what it already changed (one limit, stated under "No Undo"); the trimmed tour is new public text: it goes to the owner through the Planner as a veto item with its exact text

**Given** the parts that move
**When** the README is assembled
**Then** the decision details (37-remove-expired-stock, 37-stop-buying, 38-short-today, 39-move-suppliers, 39-order-short-parts), what the data supports (50 to 60: on-time, lots, humidity, pack first, shipping rule, chasing shipments, soft goods, warehouse KPIs, feed health, shippable stock), and 15-superset, 16-tableau and 41-tested-on each live in their own doc under `docs/`, linked from a "More detail" list in the README, not deleted; the Bonus Table's BI row links straight to the Tableau doc; the U-277 "Tested on" text (and Story 30.5's release run id) lives in the tested-on doc
**And** links work on GitHub and on the Open Exchange page (which shows the README from GitHub, where relative links do not resolve): absolute links to the repository's main branch, checked after the repository goes public

**Given** the screenshots
**When** the Planner supplies them from the next candidate on the demo
**Then** they are committed at those paths before Story 30.5, never as placeholders; a test asserts the three files exist (red until they land), and the release tree does not ship without them

**Given** the README assembly, static checks and the tests that read `docs/readme/` parts
**When** the parts move
**Then** `ci/release-tree.sh`, the static checks and every test that reads a part follow the new paths; every pinned sentence and every wording test is kept and green; a check removed to make it pass is named in the story record
- No new claims, figures or features; moved text stays word for word apart from headings and a one-line link back to the README
- Public text rules: they/them, plain US English, no rival named, no "only" or "first" claims, never Undo as a feature, no class names or ids the owner has not already allowed in the README
- Owner decision 2026-12-16 ("Skip the browser checklist.", note `epic-30-hand-checks-waived`): a test pins that no README, release-note or listing text in the repository says OcuDocket was checked in Safari, on an iPad or in Firefox
- DW-789 (folded 2026-12-16, lead, README-only): the trimmed tour decides whether it needs one line that the shared demo may already have "stop buying" approved (it starts fresh 10 minutes after the last change), as part of the tour's veto text
- DW-827 (folded from Story 30.2's review): `.env.example:15` says Tableau reads three SQL views; it says two of the three, as the Bonus Table row does (U-278)
- DW-828 (folded from Story 30.2's review): `10-install.md` says `.env.example` lists every value with its default, while five values are missing from it: make the sentence true (list them in `.env.example`, or narrow the sentence)
- DW-829 (folded from Story 30.2's review): `docs/handoff/ocudocket-bmad-handoff.md:40,42` compares OcuDocket with other contest entries; every committed file is public and names no other entry: reword it without the comparison

### Story 30.20: Give the install's waits a measured basis before the release

As a juror,
I want the install to wait as long as the parts it starts can need,
So that a slow machine does not end my install early.

**Requirements:** FR-32, NFR-4, NFR-5 [ADDED 2026-12-17, orchestrator ruling (approved as one small story): Story 30.3's open install items (lead triage group A), split out of Story 30.3 inside Epic 30; runs after Story 30.19 and before Story 30.5]

**Acceptance Criteria:**

**Given** the install path
**When** each bounded wait is set
**Then** every wait this story changes has a measured basis written down (Story 3.5's rule), red first where a test can show the old value, and the install-time budget table in `docs/architecture.md` (Story 30.17) and install.sh's 3060 s sum stay true
- Epic 8 retro A-4: install.sh's Superset wait goes from 300 s to match its 600 s health check (ledger-less; routed by the orchestrator 2026-12-17 from Story 30.3)
- DW-772: A fresh item start's worst case is about 141 s under director lock contention, above install.sh's 120 s per start (AfterInstall.StartItem: 60 s ChangesWait + one update in flight + the director's 30 s needed-update lock and 10 s active-production lock) (ledger; routed by the orchestrator 2026-12-17 from Story 30.3)
- DW-732: ci/install-tier/log.sh checks that the decision log stack is gone before it starts the full-plan stack (a settings.sh-style removal check after log_cleanup; skip the block unless no project is left) (ledger; routed by the orchestrator 2026-12-17 from Story 30.3)
- DW-386: run the no-bash path (`docker compose up -d`) from a clean clone with no .env, once, on a throwaway stack, and record the result; a failure is fixed here if small, else reported (ledger; routed by the orchestrator 2026-12-17 from Story 30.3)

### Story 30.21: Make the minimum-days cleanup wait for its analysis instead of giving up

As the owner,
I want the release run's tier 2 to be green on its own merits,
So that a hosted run is never red because a test's cleanup stopped waiting too early.

**Requirements:** NFR-5 [ADDED 2026-12-17, orchestrator ruling on DW-774 (option B, no job rerun): one small fix story inside Epic 30, before Story 30.5; its hosted proof is the release run]

**Acceptance Criteria:**

**Given** a test whose cleanup finds an OcuShippingRule issue still being analyzed (`ShippingRuleCase.ClearKpi`, MinimumDaysTest)
**When** the cleanup runs on a slow hosted runner
**Then** it waits until the analysis reaches its workflow task or ends (a bounded wait with a measured basis, Story 3.5's rule), instead of giving up after 40 checks, and the tier's check finds no uncompleted analysis after it
**And** the give-up state of hosted run 49971485792 (tier 2 part 2, 2026-12-17T04:08:51Z) is reproduced red first where it can be, in a tier 1 or tier 2 test; where it cannot be reproduced locally, the spec says why and names what the release run proves
- [AMENDED 2026-12-17, Contest Planner (upholds B)] If the analysis never reaches its workflow task, the cleanup's wait fails with a clear message naming the analysis and its last state, so a hang reads as a hang and not as a timeout guess; a test pins the message
- DW-774: flake (hosted only): MinimumDaysTest's cleanup gave up after 40 checks with an OcuShippingRule issue still being analyzed (ShippingRuleCase.ClearKpi), and the tier's DW-510 check found 1 uncompleted analysis (shipping-rule__all); recurred on ci-check/epic30-candidate-3 (run 49971485792) (ledger; routed by the orchestrator 2026-12-17)

### Story 30.22: Apply the Planner's last release rulings: the log's figure lines, the lots page, the published contract and the install ceiling

As a juror,
I want every link and screen line in the release to be true,
So that nothing I follow from the README is broken or doubled.

**Requirements:** FR-41, NFR-16, NFR-5 [ADDED 2026-12-17, Contest Planner rulings under the owner's delegation (DW-838, DW-839, DW-36, DW-835: ADOPT), relayed by the orchestrator: one small story inside Epic 30, after Story 30.21 and before Story 30.5]

**Acceptance Criteria:**

**Given** the four rulings
**When** this story lands
**Then** each holds, red first where a behavior changes, and every pin that quotes an old value follows the new one
- DW-838 (ADOPT): `docs/details/52-lots.md` gains the pointer sentence to "The four tasks" in the README, and "Its `data` gives" becomes "The `data` of its answer gives" (QA's wording, kept in Story 30.19's Review Findings); pinned
- DW-839 (ADOPT): the decision log shows the figure line for decision entries only; a spec pins that a job entry (and a minimum-days change) shows no figure line and a decision entry does; the approval screenshot is unchanged
- DW-36 (partial, ADOPT): `contract/ocudocket-api.json` is in the release tree (published on main with the release), so the absolute main-branch link in `30-api.md` works; a release-tree check refuses a tree without it; `30-api.md:12` "(OpenAPI 3.1) in this folder" becomes "(OpenAPI 3.1) in this repository"; what Story 30.5 must still do (gitignore or release procedure) is named in the spec
- DW-835 (ADOPT): install.sh's container wait rises to about 4,180 s (the weather restart's lock wait and AfterInstall.Run's own production update counted), with its basis, its header, the budget table in `docs/architecture.md` and every pin following [AMENDED 2026-12-17, Story 30.23, U-287 KEEP: the ceiling is now 4,402 s, Run's production update counted as up to three tries (302 s)]

## Epic 31: The Tableau workbook (the BI stretch)

Sam opens a Tableau workbook from the repository against a local install, picks a supplier, sees that supplier's late shipments and the orders they hold up, and decides whom to call. The build supplies three named read-only SQL views, a read-only SQL account and the workbook file; the Tableau Desktop steps on the Mac (connecting, checking that the workbook opens and filters, screenshots and a short clip) are the Contest Planner's, and nothing here needs the owner's time. The first stretch: it starts in the first free lane while the Contest Planner confirms margin, ahead of any other stretch; it never displaces a merge condition or the release path, and it pauses first if the margin goes negative. The Superset service already built (Stories 8.5, 8.6, 18.10) stays a product feature: this epic changes nothing in it, and no text calls it the BI bonus. [AMENDED 2026-12-09, Epic 31 added, owner decision relayed by the Contest Planner ("Make BI the first stretch for OcuDocket"; earlier: "We would go with Tableau, but only do the BI work if we have time. I've got a busy week this week." and "I think we commit the workbook anyway."); placement, number and lane are the orchestrator's]

### Story 30.23: Make the after-install production update try again when the production refuses it

As a juror installing OcuDocket,
I want the install's production update to wait out a busy job instead of failing on the first refusal,
So that an install on a loaded machine finishes, and the release run is green without a waiver.

**Requirements:** NFR-12, NFR-16 [ADDED 2026-12-17, orchestrator charter after the release run 50121572341 went red in tier 2 part 1 (DW-341, its third hosted occurrence); option A, precedent U-173 (DW-170 rule: a flake that failed two hosted runs is fixed, not waived); inside Epic 30, before Story 30.5 resumes]

**Acceptance Criteria:**

**Given** the Contest Planner's requirements (ruling A, 2026-12-17T18:40Z, under the owner's delegation; they supersede the first charter's "UpdateWait as the bound")
**When** `AfterInstall.UpdateProduction` applies the production's configuration
**Then** (1) it retries only `<Ens>ErrJobNotStopped`; any other error returns at once
**And** (2) the total wait is bounded and stated (for example, a longer UpdateProduction timeout plus at most 2 retries, about 60 s in all at most), written down with its basis (Story 3.5's rule) and checked against every pin that names these waits
**And** (3) a red-first test forces the stop error through a stand-in; then the item still updates when its setting changed, and not otherwise
**And** (4) each retry logs one line saying what it retried
- Red first: a test forces a refusal (a job that does not stop within the update's timeout) and fails on the current code; then passes
- `AfterInstallTest:TestTheProductionIsUpdatedWhenAnItemSettingChangedAndNotOtherwise` and every caller of `UpdateProduction` (AfterInstall.Run included) keep passing; install.sh's container ceiling (4,180 s) and its terms still hold, or follow with their basis [AMENDED 2026-12-17, U-287 KEEP (Contest Planner, owner delegation): the ceiling follows to 4,402 s; every text that states it follows in this story, no stale 4,180 in public text; the job count per epic-30-per-job-bound is recorded in the spec]
- DW-341 (ledger): this story owns it; the release run is its hosted proof

### Story 30.24: Take in the published 1.0.1 changes and move the version to 1.0.2

As the build team,
I want the build branch to carry what was published as 1.0.1 and to say 1.0.2 everywhere the version is stated,
So that the next release tree keeps the published changes and ships as 1.0.2.

**Requirements:** NFR-16 [ADDED 2026-12-19, fix-forward for 1.0.2: the Contest Planner's judge-fixes brief (IN FORCE on the owner's go, 2026-12-19), relayed by the orchestrator; inside Epic 30, before Story 30.5's 1.0.2 release steps; nothing is pushed in this run]

**Acceptance Criteria:**

**Given** the two published commits on `main` that the build branch lacks (`8594acf`: the IPM Package Deployment and Online Demo rows in `docs/readme/05-bonus-table.md` and `README.md`, and `python/tests/test_readme_whole_entry.py` with `NOT_YET_PLACED = []`, two `PLACED_ROWS` entries and the changed reds; `d6ab4ab`, tag `v1.0.1`: version 1.0.1 in `module.xml`, the contract files, the `mcp/` and `web/` package files and locks, `mcp/src/server.ts`, the pins in `ci/tests/package-version.test.sh`, `ci/tests/package-files.test.sh` and `mcp/test/server-version.test.mjs`, and "What changed in 1.0.1" in `docs/release/notes.md`)
**When** this story lands
**Then** `git diff v1.0.0 v1.0.1` is applied to the build branch, leaving out `web/dist/` and `contract/ocudocket-api.json` (the release tree generates them)
**And** the version is 1.0.2 in every place 1.0.1 now is, with every pin moved the same way (the package-version mutant moves one past the new version)
**And** `docs/release/notes.md` keeps "What changed in 1.0.1" as published; the 1.0.2 notes are Story 30.27's (the owner-approved README pass)
**And** the release tree of the new head, compared with `v1.0.1` (`git diff v1.0.1 <release tree>`), differs only by the version move; tier 1, `ci/static-checks.sh` and the package and README checks pass

### Story 30.25: Make the home view, a decision's page, the confirm step and the log readable on a phone

As a voter opening the demo on a phone,
I want the decision list, the KPI tiles, a decision's page, the confirm step and the decision log to read and work at 390 px wide,
So that I do not close the demo because titles stand one letter per line and the money is off screen.

**Requirements:** NFR-16 [ADDED 2026-12-19, fix-forward for 1.0.2: judge-fixes brief item A1, never dropped; evidence: the mock judging of 1.0.1 (community voter, finding 1, with phone screenshots at 390 px)]

**Acceptance Criteria:**

**Given** the web client at 390 px wide (and at 600 px)
**When** a visitor opens the home view, a decision's page, the confirm step and the decision log
**Then** each is readable and usable with no sideways scrolling: decision titles wrap by word, the money column stays on screen, KPI tiles do not break words mid-word
**And** the layout at 768 px and above is unchanged (a check pins it)
- Red first: a test that FAILS on today's layout at 390 px by measuring what the judge saw (a decision title's rendered height, or the row's shape), not only an overflow check (the earlier narrow check looked for sideways scrolling and passed)
- No screen text changes in this story; only layout

### Story 30.26: Name the product's issue behind each decision, and say what OcuDocket is on the sign-in card

As an expert judge,
I want a decision's page and its log entry to name the Supply Chain Orchestrator issue behind it, and the sign-in card to say what OcuDocket is,
So that I can see the integration with the product on the screen.

**Requirements:** FR-41, NFR-16 [ADDED 2026-12-19, fix-forward for 1.0.2: judge-fixes brief item A2; evidence: the mock judging of 1.0.1 (expert C2, head-to-head C1 and C2, community voter finding 12)]

**Acceptance Criteria:**

**Given** a decision raised from the product's issue (the API already returns `issueUid`)
**When** a visitor opens the decision's page, or its entry in the decision log
**Then** one line names the product's issue behind it (the issue's id) and, in one plain sentence, says what the code does for that decision kind: that Supply Chain Orchestrator raised it, that its analysis holds these options, and that Approve answers its workflow task, saying only what the code does for that kind
**And** the sign-in card carries one line that says what OcuDocket is
- Every sentence goes through the screen catalog; the proposed sentences go to the Contest Planner (veto window) before the candidate is handed over
- Red first: tests pin the line on the page and the log entry for each decision kind, and the sign-in card line; no sentence implies an Undo

### Story 30.27: Place the owner-approved README pass of December 19

As a judge reading the README,
I want the approved README pass placed word for word,
So that the top of the README shows what the entry does with Supply Chain Orchestrator, how it was built and how it was tested.

**Requirements:** NFR-16 [ADDED 2026-12-19, fix-forward for 1.0.2: the owner-approved README pass (drafts as amended by the Planner's rulings, approved by the owner 2026-12-19)]

**Acceptance Criteria:**

**Given** the approved drafts, amended by the Planner's rulings (place of "How it uses Supply Chain Orchestrator", the TL;DR without "No Undo", the word limit raised to fit, the three test counts filled in from the 1.0.2 candidate with the command that counts each)
**When** this story lands
**Then** every draft is placed word for word in its named place, with the README check and the pinned-text tests moved red first
**And** the picture file names the drafts assume are kept (or the new names are reported to the Planner)
**And** if Story 30.26 changed what a decision's page shows, the README's sentences about that page are checked against it
**And** `python3 ci/readme.py check`, the README tests and `ci/static-checks.test.sh` pass; the 1.0.2 release notes are placed
- DW-855: Release notes: no test pins the intro version or the published 'What changed in 1.0.1' section; the upgrade bullet names only a 1.0.0 volume though 1.0.2 refuses a 1.0.1 volume too (ledger; routed by harvest 2026-12-19)
- DW-857: `docs/details/41-tested-on.md:13` says release run 50167149289 installed the release tree with this release's steps; no hosted run is planned for 1.0.2, so after 30.25-30.32 it is false: a 1.0.2 run's id or wording the Contest Planner approves (ledger; routed by cr 2026-12-19)
- DW-866: the feed-health picture needs a sentence saying the install's weather source never resolves (ledger; routed by cr 2026-12-20)
- DW-867: the linked pictures and the Tableau sha have no committed signature, size or sha check (ledger; routed by cr 2026-12-20)
- The Bonus Table gains the row "| First Article on Developer Community | [From issue to decision: what happens after Supply Chain Orchestrator raises an issue](https://community.intersystems.com/post/issue-decision-what-happens-after-supply-chain-orchestrator-raises-issue) | + |" word for word, right after the "Complete the Survey" row, with the pinned rows moved red first [ADDED 2026-12-20, the Contest Planner relayed by the orchestrator: the first article is published]
- The Bonus Table gains the row "| Complete the Survey | The contest survey was completed on December 19, 2026, with this entry's Open Exchange link. | + |" word for word, after "Find a Bug in Supply Chain Orchestrator" and before the article rows (unless the table's test fixes another order), with the pinned rows in `python/tests/test_readme_whole_entry.py` moved red first [ADDED 2026-12-19, owner's standing rule relayed by the orchestrator: the survey was submitted on 2026-12-19]

### Story 30.28: Make the IRIS BI dashboard's charts read honestly

As a judge opening the IRIS BI dashboard,
I want each chart to compare like with like,
So that a total bar does not flatten the others and two units do not share one axis.

**Requirements:** NFR-16 [ADDED 2026-12-19, fix-forward for 1.0.2: judge-fixes brief item A3; evidence: the mock judging of 1.0.1 (expert C3, community voter finding 5, head-to-head C3)]

**Acceptance Criteria:**

**Given** the dashboard's charts "Stock expiring within 3 weeks", "Revenue by basket", "Expired stock" and "On-time share by supplier"
**When** a visitor opens the dashboard
**Then** the first two do not plot the total ("All stock", "All baskets") as one more bar; "Expired stock" shows lots and units apart
**And** "On-time share by supplier" shows the share as a percentage only if the product's pivot can do it honestly (never reintroducing the rounding defect the README describes for task 1); otherwise the chart says what it shows
**And** the demo's switched-off controls stay switched off
- Red first: a test pins each change

### Story 30.29: Use plainer header words, explain the recorded storm warning and keep amounts on one line

As a first-time visitor,
I want the header's state words, the recorded storm warning and the amounts in "See the lines" to read plainly,
So that nothing looks stale, faked or broken.

**Requirements:** NFR-16 [ADDED 2026-12-19, fix-forward for 1.0.2: judge-fixes brief item A4; evidence: the mock judging of 1.0.1 (community voter findings 4, 6 and 10)]

**Acceptance Criteria:**

**Given** the header label "List starts fresh / Not due", the storm warning marked "recorded", and "See the lines" at 1366 px
**When** this story lands
**Then** both header states use plainer words; the recorded warning carries one sentence saying the live forecast has no humid period now, so a recorded sample is shown [AMENDED 2026-12-19, code review HIGH, unattended ruling U-299 (veto): the forecast clause can be false (a humid period 48 to 72 hours out, or a stale reading), so the row says in every state that the warning comes from a recorded sample and shows how a storm warning reads, not a storm ahead]; amounts in "See the lines" do not break across two lines at 1366 px
**And** every place the old words appear (the README's "The online demo" part, the video script's quotes, tests) is listed, and the repository's copies follow
- The proposed sentences go to the Contest Planner (veto window) before the candidate is handed over; red first
- [AMENDED 2026-12-19, spec gate, Rule 5 tier 1] The demo's header shows "Demo resets" over the reset time, or over "10 minutes after a change" while nothing has changed since the last reset; these words replace UX-DR46's "List starts fresh" and "Not due" in 1.0.2 (subject to the Contest Planner's veto)

### Story 30.30: Bring the architecture page to what 1.0.2 ships

As an expert judge following the README's link,
I want `docs/architecture.md` to describe what 1.0.2 ships,
So that the page is not dated and "not released".

**Requirements:** NFR-16 [ADDED 2026-12-19, fix-forward for 1.0.2: judge-fixes brief item A6 (second in the drop order); evidence: the mock judging of 1.0.1 (expert T1, head-to-head T1)]

**Acceptance Criteria:**

**Given** `docs/architecture.md`
**When** this story lands
**Then** line 9's dated, "not released" sentence is gone; the table of what each part of the product is used for and the sequence diagram match what 1.0.2 ships, each claim checked against the code
- Every pin of the page follows; no sentence implies an Undo

### Story 30.31: Take the README's pictures from a local stack of the candidate

As a judge,
I want pictures of the product's own side of the integration,
So that I can see the issue, the production, the data write and the feed health that the README describes.

**Requirements:** NFR-16 [ADDED 2026-12-19, fix-forward for 1.0.2: judge-fixes brief item A7; evidence: the mock judging of 1.0.1 (expert T1, T3, T4, head-to-head T4 to T6)]

**Acceptance Criteria:**

**Given** a local throwaway stack of the candidate
**When** this story lands
**Then** under `docs/images/`: a decision as the product's own issue (its options and its workflow task); the production with OcuDocket's items; one purchase order line before and after an Approve, read from the product's own data API; "Data feed health" with failed attempts counted by type (a weather source that does not answer); the decision page and log entry with the new issue line; the home view at 390 px
**And** the file names are the ones the README drafts assume (or new names are reported); each picture's alt text goes to the Contest Planner (veto window)
**And** no picture shows a password, a key, an absolute machine path or another entry
- The Tableau picture is the Contest Planner's, not this story's

### Story 31.1: Name the three read-only SQL views and the account that reads only them

As Sam, working in Tableau,
I want named SQL views of the suppliers, their late shipments and the orders those shipments hold up, read through an account that can read nothing else,
So that the workbook shows the same lateness the on-time KPI shows and cannot change any data.

**Requirements:** FR-49, NFR-13

**Acceptance Criteria:**

**Given** an install
**When** it finishes
**Then** three named SQL views exist in OcuDocket's own package (never a `%`, `SC`, `Ens` or `EnsLib` package): the suppliers; the late shipments (supplier, shipment, expected and actual dates, days late); and the orders at stake (the orders that the late shipments hold up)
**And** each view is defined in a class under `src/OcuDocket/`, with constant SQL text only

**Given** the same as-of date
**When** the late-shipments view is read
**Then** "late" is worked from the same date fields and the same as-of date as the on-time KPI (Story 5.x), never from `hoursDelayed` (empty in the contest data)
**And** a test checks, for that as-of date, that each supplier's count of late shipments agrees with the on-time KPI's figures and with `expected/`

**Given** the orders-at-stake view
**When** its rule is written
**Then** it reuses the rules the engine already has (the unshipped-line rule, AR-31) as written down in the spec, never a second, different rule (AD-4)
**And** a test checks its rows against the engine's result for the same as-of date

**Given** the installer
**When** it sets up the views' reader
**Then** it creates a read-only IRIS SQL account with SELECT on exactly the three views (and only what they need to resolve); never SuperUser, never the service account
**And** its password is generated at install, kept only in the install's env files, never committed and never printed
**And** a test, as that account through the stack's superserver port on localhost, reads each view, and IRIS refuses an INSERT, an UPDATE, a DELETE and a read of a table outside the views

**Given** Story 8.5's Superset account and the Superset install-tier checks
**When** this story ends
**Then** they are unchanged and still pass

**Given** a grouped or ranked query on the views
**When** it runs on IRIS 2026.1
**Then** it uses TOP n rather than ORDER BY with LIMIT n (SQLCODE -400 trap, Story 8.5)

### Story 31.2: Put the Tableau workbook file in the repository

As Sam,
I want a Tableau workbook in which I pick a supplier and see its late shipments and the orders at stake,
So that I can decide whom to call.

**Requirements:** FR-49, NFR-13

**Acceptance Criteria:**

**Given** the repository
**When** its BI folder is listed
**Then** it holds one Tableau workbook file (`.twb`, plain XML: no extract, no packaged data) that connects through "Other Databases (JDBC)" with the URL `jdbc:IRIS://127.0.0.1:<port>/SC`, the dialect Tableau Desktop itself writes for a generic JDBC connection (`genericjdbc`; choosing SQL92 changed nothing in the check) and the read-only account of Story 31.1 [AMENDED 2026-12-10, Story 31.3, Contest Planner's check answer U-169]
**And** the file stores no password, no host other than 127.0.0.1 and no absolute path from a machine

**Given** the workbook
**When** Sam picks one supplier with its filter
**Then** the filter drives a table of that supplier's late shipments (shipment, expected and actual dates, days late) and a table of the orders at stake, both on one dashboard
**And** its titles and labels follow the UX vocabulary rules and US spelling

**Given** the workbook file
**When** a test parses it
**Then** it is well-formed XML, reads only the three views, applies the supplier filter to both tables, and holds no credential, host address or absolute path

**Given** the same as-of date
**When** a test runs the queries the workbook's tables imply against the views
**Then** it gets the rows `expected/` holds

**Given** the story's last step
**When** the workbook is ready for the Contest Planner's check in Tableau Desktop
**Then** one local stack is left running for it, and an inbox item tells the Planner the stack's name, its superserver port on localhost and where the read-only account's password is kept on this machine (never the password itself)

### Story 31.3: Fix what the Tableau check finds, and write the BI evidence for the README

As a juror,
I want the README's BI part to show a workbook that has been opened and filtered in Tableau Desktop,
So that I can check the BI claim myself against a local install.

**Requirements:** FR-49, NFR-13, Story 30.1 (BI part)

**Acceptance Criteria:**

**Given** the Contest Planner's answer to Story 31.2's inbox item
**When** it reports a fault in the workbook or the views
**Then** the fault is fixed, tested, and the check is asked for again on a running stack

**Given** the Planner's answer that the workbook opens and filters
**When** this story ends
**Then** the epic's own `docs/readme/` part states the three views, the workbook's path, how a reviewer opens it in Tableau Desktop against a local install (the JDBC driver, the URL, the dialect, the account) and the decision it helps Sam make, for Story 30.1 to assemble
**And** it names only our own workbook, no other entry, and never calls the Superset service the BI bonus
**And** the screenshots and the clip are the Planner's; only those the Planner hands over are stored in the repository

**Given** the stack left running for the check
**When** the story ends
**Then** it is torn down
- DW-534: The workbook names the driver `genericjdbc` in its connection customization; if Tableau Desktop ignores it, each table collapses to one row (ordinal GROUP BY on IRIS): the Planner's check settles it, and the fix names the real driver or adjusts the customization (ledger; routed by cr 2026-12-10)

## Epic 32: Release readiness: settle the decisions before the tests pin them

Before Story 26.3 and Story 21.2 write the tests that pin the five-decision list and the second dataset's expected answers, the open decision behaviors the owner has ruled on are settled in the product: a decision whose only open issue the product closes is raised again, the step 3 decisions offer only choices that do something and name each part the same way, short today chases exactly the shipments the engine calls overdue, every kind's leave-as-is option takes one path, and a Confirm result is announced where a screen reader hears it. Added 2026-12-12 by the orchestrator on the Contest Planner's approved resume plan (delegation; release readiness, before Story 30.5). Every story keeps the fresh-install figures for December 11 and December 14 byte-identical unless its own acceptance criteria say otherwise; a figure that moves goes to the Planner.

### Story 32.1: Raise a decision again when the product closes its only open issue

As Sam,
I want a decision that is still open to stay on my list when the product closes its only open issue underneath it,
So that a choice I have not made never disappears until a reset.

**Requirements:** FR-12, AD-7 (amended for the re-raise only) [AMENDED 2026-12-13, Story 32.1, owner U-221 (delegation): the AD-7 Rule is amended for the narrow re-raise (at most 3, no press, not withdrawn); the change ruled out stays out (only the product raising issues)], NFR-15

**Acceptance Criteria:**

**Given** an open decision whose one open issue the product closes without a press (the reconcile's `kpiissues` call and the product's minute task working the same KPI at the same moment)
**When** the next reconcile reads it
**Then** the decision is raised again, never settled and never withdrawn; after a bounded number of tries it shows a visible state instead, and the operator record names what happened
**And** a forced test closes the issue under the decision and checks the re-raise and the record

**Given** the analysis the product's close leaves waiting
**When** the decision is raised again
**Then** that analysis is ended too (its class, test and count logged), so no tier leaves an unfinished analysis

**Given** the first fix (re-raise) fails its measurement
**When** the second is tried (no raise while the product's minute task runs)
**Then** it is measured the same way; if both fail, the story stops and goes to the Planner
**And** an AD-7 change that lets only the product raise issues is off the table [AMENDED 2026-12-13, Story 32.1, owner U-221 (delegation): the AD-7 Rule is amended for the narrow re-raise (at most 3, no press, not withdrawn); the change ruled out stays out (only the product raising issues)], and the pool size of the product item "Run Issue Analysis" is never raised (public tracker issue 59: above 1, analyses started together share one workflow id)

**Given** the story ends
**When** its record is written
**Then** it leaves a reproduction that uses documented calls only (filing it upstream is the owner's), and the link to DW-481 is stated as an inference
- DW-632: The product can close the one open issue of a decision that is still open; the next reconcile then fails the decision with the cause product and it is not raised again before a reset (ledger; routed by the Planner's resume plan 2026-12-12; conditions in the cycle log, planner_ruling 2026-12-12T14:12:05Z; the entry is on OCD-epic25 until Epic 25 merges)

### Story 32.2: Leave out an order-short-parts cautious option that would order nothing

As Sam,
I want the order short parts decision to offer its cautious option only when it orders something the full order does not,
So that I never approve "an order" of 0 units that spends the decision.

**Requirements:** FR-12, U-208 (DW-624)

**Acceptance Criteria:**

**Given** an as-of date on which the cautious option would order 0 units, or the same units as the full order
**When** the decision is built
**Then** the cautious option is left out; "Order nothing" stays, so Sam still has a cautious choice
**And** when it is left out because nothing ordered now can arrive by the month end, one plain sentence says so, with its dates from the engine (public-text review; it claims only what holds)

**Given** an as-of date between December 18 and 31
**When** the test runs
**Then** the option is absent, the note is present, and no press can settle the decision as an order of 0 units

**Given** the fresh-install figures for December 11 and December 14
**When** the story ends
**Then** they are byte-identical; if one moves, it goes to the Planner
**And** every live copy that says the cautious option is always offered (PRD, epics, UX, spec, README part) is amended with a marker; mockups are untouched
- DW-624: Order short parts as of December 18 to 31: the cautious option orders 0 units for $0.00, yet it is offered and approving it settles as an order (ledger; routed by U-208 2026-12-12)

### Story 32.3: Name each part by its dataset name in short today

As Sam,
I want short today and order short parts to name a part the same way,
So that "Candy Canes (12 ct)" is never called "candy cane" when one unit is a pack.

**Requirements:** U-201, U-206, U-208 (DW-625)

**Acceptance Criteria:**

**Given** short today's catalog, its pack list on screen and in print, its README part and its tests
**When** they name a part
**Then** each uses the part's dataset name exactly, units included, no case change, the plural ending only on singular count nouns (U-201)
**And** one naming helper serves both kinds if that crosses no held file and no AD-28 line; otherwise two catalogs stay and a test checks that both name every part the same way

**Given** U-196's per-part headings
**When** they take the dataset name
**Then** the heading wording goes into a veto item (a heading with a unit in it may read badly)

**Given** the story ends
**When** other public text still words a part its own way
**Then** it is listed, not fixed, and the list goes to the Planner
- DW-625: The two step 3 decisions name the same part differently (ledger; routed by U-208 2026-12-12)

### Story 32.4: Chase the shipments the engine's overdue rule marks

As Sam,
I want short today's chase to name the same shipments its rows flag as overdue,
So that "3 chased" and "4 overdue" never disagree on the same screen.

**Requirements:** AD-4, FR-15, Story 23.2

**Acceptance Criteria:**

**Given** short today on December 14
**When** it lists and chases overdue shipments
**Then** it chases exactly the shipments the engine's overdue rule marks (AD-4), never a second rule based on the requested delivery date
**And** Story 23.2's acceptance criteria (and FR-15, if its words differ) are reconciled with a marker, and a test checks rows and chase name the same shipments
- DW-608: Short today chases shipments past their requested delivery date while its rows flag the engine-overdue ones (ledger; routed by the Planner's resume plan 2026-12-12)

### Story 32.5: Give every kind's leave-as-is option one path

As Sam,
I want "leave it as is" to behave the same in every decision,
So that a decision gone from under me is handled the same way whatever its kind.

**Requirements:** U-195, Story 23.2 (R-1)

**Acceptance Criteria:**

**Given** every kind's leave-as-is option
**When** it is chosen
**Then** it takes one path (the plug-in's `Recheck`) and accepts Decided 10 for every kind
**And** U-195's wording is amended to match, with a marker
**And** StopBuyingPlanTest and ShippingRulePlanTest gain gone-decision cases
- DW-607: Every kind's leave-as-is option now depends on the plug-in: one path for every option (ledger; routed by the Planner's resume plan 2026-12-12)
- DW-646: OrderShortPartsLateTest repeats about 100 lines of OrderShortPartsListTest's raise, await and clean helpers (ledger; routed by spec_gate 2026-12-13)

### Story 32.6: Announce a Confirm result through the strip's existing live region

As a screen-reader user,
I want a Confirm result to be announced even when its job has left the todo strip,
So that I hear what happened.

**Requirements:** U-192, UX-DR (accessibility)

**Acceptance Criteria:**

**Given** a Confirm result for a job that has left the strip
**When** it is announced
**Then** it goes through the strip's existing live region, never a region inserted at the moment of the announcement
**And** a browser test checks that the result is announced
- DW-547: The todo strip's orphan Confirm notice is created together with its own live region (ledger; owner answer U-192: "keep", release readiness)

## Epic 33: Release readiness: test timing and CI

The release run (Story 30.5) needs one fully green hosted run with no flake exceptions. Each timing fragility, flake and CI limit the ledger names is FIXED, not waived: a timing fix removes the wall-clock fragility, or sets a budget from measured hosted data with the basis written in the test (a bare limit raise is not a fix); an FR or NFR limit change goes to the Planner with data. Added 2026-12-12 by the orchestrator on the Contest Planner's approved resume plan (delegation). Every entry closes before Epic 30 plans, proven by a full local tier run, then once hosted at this epic's `ci-check` run.

### Story 33.1: Take the wall-clock fragility out of the timed tests

As the maintainer,
I want the timed tests to pass on a slow hosted runner for the right reason,
So that a 2 vCPU runner never turns a correct apply into a red.

**Requirements:** NFR-15, release-readiness rule (2026-12-10)

**Acceptance Criteria:**

**Given** ExecutorTest's 172-row apply and failed run with its put-back, and ApproveTest's outside-the-wait bound
**When** they are timed
**Then** each either measures without wall-clock fragility, or its budget comes from measured hosted data with the basis in the test
**And** each is shown at 0.6 CPU locally and then once hosted
- DW-445: the 172-row apply and put-back must each be under 5 s on the demo host (ledger)
- DW-580: ApproveTest spent 3.831 s outside its 3 s wait on a hosted 2 vCPU runner (ledger)

### Story 33.2: Close the unfinished-analysis and reconcile flakes in tier 2

As the maintainer,
I want tier 2 to leave no analysis unfinished and to list every head object within its reconciles,
So that a full tier 2 run is green every time.

**Requirements:** NFR-15

**Acceptance Criteria:**

**Given** what is left of DW-597 after Epic 25 (its five-run proof), and DW-599 and DW-600
**When** each is fixed at its cause
**Then** a forced test reproduces each before the fix and passes after it, and five full tier 2 runs at 0.6 CPU show none of them
**And** the classes Story 25.3 did not cover are recorded on DW-600
- DW-597: tier 2's per-class unfinished-analysis check (what Epic 25 leaves open) (ledger)
- DW-599: ConfirmTest OnBeforeAllTests: head objects still wait to be listed after 60 reconciles (ledger)
- DW-600: AnalysisRestartTest: the analysis of the issue waits for its choice (ledger)

### Story 33.3: Close the install and python-unit flakes

As the maintainer,
I want the install tier and the Python unit tests to pass on their first attempt,
So that the release run needs no rerun.

**Requirements:** NFR-15, U-173

**Acceptance Criteria:**

**Given** the install tier's license-control row, the dataset-cache readers, the shipping-rule tier 3 install and the web job that answers 500 after a test stage
**When** each is fixed at its cause
**Then** a forced test reproduces each where it can, and the fixed test passes on its first attempt in a full local run and once hosted
**And** a cause that cannot be found is recorded with what was measured, and goes to the Planner before any waiver
- DW-170: install tier's license-control row failed once (unit held after sign-out) (ledger; U-173: fixed before the 30.5 release run)
- DW-578: python-unit dataset-cache tests fail while another lane fills the shared host dataset cache (the python-unit flake) (ledger) [moved to Story 33.7 2026-12-13, split, Epic 33 runner]
- DW-596: shipping-rule tier 3 own-stack install passed only on its second attempt (ledger)
- DW-503: a web job that answered a signed-in call before a test stage then answers GET /v1/decisions with 500 for good (ledger) [moved to Story 33.7 2026-12-13, split, Epic 33 runner]
- DW-596 condition (Planner 2026-12-13): a second-attempt install prints the first attempt's cause, every time
- DW-469: the ci/install-tier/ipm.sh flake (ledger; routed by Epic 18's decision sheet 2026-12-13)
- DW-668: flake: web/browser/pack-list.spec.ts:175 (light mode, print to PDF) failed in install-probes with 'unexpected end of file' (ledger; routed by Epic 27's runner, merge_gate 2026-12-13)
- DW-588: No CI job runs web/browser/soft-goods.spec.ts: wire it into one install-tier case; local-only coverage is not accepted for the release run (ledger; owner U-214)
- DW-311: flake: web/browser/next-expiring.spec.ts:255 did not find ocu-guide-strip (ruled 'fix before Epic 30'; moved from Story 30.3) [AMENDED 2026-12-13, Planner audit]
- DW-388: reopens: ci/install-tier/lib.sh is at 989 of its 1000-line cap and this story adds to it: split or trim it first [AMENDED 2026-12-13, Planner audit]

### Story 33.4: Split tier 2 and re-base the CI time limits

As the maintainer,
I want tier 2 split so its time limit has headroom again, and every CI limit to carry its basis,
So that a slow runner never times a green suite out.

**Requirements:** Story 3.5's time-limit rule

**Acceptance Criteria:**

**Given** the tier 2 CI job, now at its 109-minute limit
**When** it is split (for example by class list, two stacks)
**Then** each part's limit is re-based by Story 3.5's rule, counting the 8.25-minute download allowance, with the arithmetic in the workflow comment and its pin
**And** `ci/tier.sh` prints the plan tests' teardown lines (class, test, count) into the run log
**And** the tier 3 job's limit gains a term for `ci/tier3/mcp-reads.test.sh`, which installs its own stack
- DW-635: The tier 2 CI job is at its time limit: split it (ledger; the entry is on OCD-epic25 until Epic 25 merges)
- DW-636: The tier 2 run log never shows what the plan tests' teardown ended (ledger; the entry is on OCD-epic25 until Epic 25 merges)
- DW-562: The tier 3 CI job's time limit has no term for ci/tier3/mcp-reads.test.sh (ledger)
- Epic 18's `demo-tier1` job (Planner 2026-12-13, run 49051474980): Epic 33 owns and integrates it; the split keeps one check that every ci/tests/*.test.sh runs in exactly one job, and the release's green hosted run includes demo-tier1
- DW-508: MinimumDaysTest's 40-poll wait: its trigger (tier 2 over 30 minutes) is met [AMENDED 2026-12-13, Planner audit]
- DW-663: U-236 A-3 (Epic 19 retro): a term for Epic 19's specs in the install-probes limit, basis from hosted minutes (Story 3.5's rule) [AMENDED 2026-12-13, Planner audit]
- DW-313, DW-490: state the basis of the static and install-probes limits (Story 11.1's gallery tests; Epic 17's terms) [AMENDED 2026-12-13, Planner audit]

### Story 33.5: Measure the pack list in the real log

As Sam,
I want the pack list to show as its spec says at the widths I use,
So that the log never hides a column.

**Requirements:** UX-DR104, Story 22.3 AC 1, U-193

**Acceptance Criteria:**

**Given** the pack list's slot in the real log at 1280 and 1440 px
**When** it is measured in a browser
**Then** if the seven-column table does not show at 1440, UX-DR104 and Story 22.3 AC 1 are reconciled to the stacked layout (spec text only), and a browser smoke check pins the layout that shows
- DW-601: Pack-list layout in the real log (Epic 22 retro A-1, U-193) (ledger)
- DW-670: Served public text names parts by dataset name (U-223): Lots.cls lots.task.request and lots.task.checked say 'Candy Canes (12 ct)'; README 39-order-short-parts.md line 25 by dataset name; README 38-short-today.md line 3 reads '70 units can ship'; contract examples and screen-test fixtures change only where a changed text or test needs it (ledger; owner U-223, routed by the orchestrator 2026-12-13)

### Story 33.6: Find the queued Approve's late answer and make room in the deadline sum

As the maintainer,
I want the queued Approve in tier 3 to answer inside its deadline on a hosted runner, with every second of its path explained,
So that `approve.test.sh` check 5 is green in the release run without loosening it.

Inserted 2026-12-13 by the orchestrator on the Contest Planner's ruling on Epic 18's run 2 (49071062353; delegation). It holds the one shortage DW-580, DW-676 and DW-682 share: the 1 s that 5+30+5+OutsideWait leaves under `Press.Deadline` 45. Story 33.1's `OutsideWait` 4 (U-227) fixes DW-580 only; it adds no time to the queued press, and Epic 33 is not done while check 5 has about 0.15 s of not-cut margin or an unexplained 503.

**Requirements:** NFR-15, AD-7, the spine's Reconcile bounds row, U-227

**Acceptance Criteria:**

**Given** check 5 of `ci/tier3/approve.test.sh` (the queued Approve)
**When** it runs
**Then** it prints when the issue left the workflow, the seconds before and after the wait for the queued press, and what the change item's queue held when the slow reconcile was queued
**And** tier 3 keeps its stack log as an artifact on failure, as tier 2 does

**Given** the nine hosted runs' `approve_queued_seconds` (41.6 to 42.8 s answered 200; run 49071062353 44.791 s answered 503 no-outcome on an otherwise normal-speed runner) and the one Approve of the ten that took 32.6 to 33.6 s about 56 s after they began
**When** the story diagnoses them
**Then** it states where the extra 2 s went (status leaving the workflow late, or the work after the wait running long), what the 33 s Approve is, and whether it can overlap check 5's recompute

**Given** the diagnosis
**When** it finds a fault
**Then** the fault is fixed at its cause; a 503 stays a failure and the check is never loosened
**And** when it finds no fault but the path needs more room on hosted, the room comes from the sum, not from `OutsideWait`: the expected direction is `Press.Deadline` 45 to 50 [AMENDED 2026-12-13, Story 33.6, Planner ruling under delegation: DW-676] (made in Story 33.6 for DW-676; DW-682 stays open) (at least 10 s under the gateway's 60 s; PressLock's 65 s stands), and its size (files, pinned 45s, public text, the demo host's proxy timeouts) goes to the Planner BEFORE the change is made

**Given** the release condition
**When** Epic 33 closes
**Then** check 5 has real not-cut margin, no 503 is unexplained, and the release run's fully green hosted run includes `approve.test.sh`
- DW-682: tier 3 approve.test.sh check 5: the queued Approve answered 503 no-outcome at 44.791 s on hosted run 49071062353 (ledger; escalated; Planner ruling 2026-12-13; the entry is on OCD-epic18 until it merges)
- DW-676: OutsideWait 4 leaves the queued Approve's not-cut promise about 0.15 s of margin (ledger; filed by Story 33.1's review on OCD-epic33)
- Epic 12 retro A-1: measure a real-kind Approve's time outside its wait against the new margin [AMENDED 2026-12-13, Planner audit]
- DW-688: the stale "5 s" comment in ApproveTest [AMENDED 2026-12-13, Planner audit]
- The E-146 addendum sentence goes in after Epic 32 merges [AMENDED 2026-12-13, Planner audit]

### Story 33.7: Close the python-unit dataset-cache flake and the web job's 500

As the maintainer,
I want the Python unit tests and the web jobs that answered before a test stage to pass on their first attempt,
So that the release run needs no rerun.

Split from Story 33.3 on 2026-12-13 by the Epic 33 runner (unattended ruling, decide: a split into a sibling planned next in the same epic, within `limits.split_children`), on 33.3's plan: both causes were found there (see `spec-33-3-close-the-install-and-python-unit-flakes.md`, Design Notes, "Proposed split").

**Requirements:** NFR-15, U-173

**Acceptance Criteria:**

**Given** the python-unit dataset-cache readers and the web job that answers 500 after a test stage
**When** each is fixed at its cause
**Then** a forced test reproduces each, and the fixed test passes on its first attempt in a full local run and once hosted
**And** a cause that cannot be found is recorded with what was measured, and goes to the Planner before any waiver
- DW-578: python-unit dataset-cache tests fail while another lane fills the shared host dataset cache (the python-unit flake) (ledger; split from 33.3)
- DW-503: a web job that answered a signed-in call before a test stage then answers GET /v1/decisions with 500 for good (ledger; split from 33.3)

### Story 33.8: Fix the delivered-shipment cube check that turned red with the calendar

As the maintainer,
I want the tier 2 test that checks the product's shipment cube after one shipment is recorded as delivered to pass on any wall-clock date, with its meaning kept,
So that the full suite stays green on every morning up to judging and the release run needs no waiver.

Inserted on 2026-12-14 by the Epic 33 runner as a fix-forward story (orchestrator routing, veto U-249, policy 948777f8; U-249 confirmed with conditions by the owner's delegate, the Contest Planner, at=2026-12-14T02:24:23Z#771). Since about 2026-12-14T00:00Z, `OcuDocket.Test.Flow.MoveSuppliersPlanTest:TestAnApproveOfMoveShortLeavesAShipmentAlreadyDeliveredWithTheEarlierSupplier` is red on every lane's full suite at the assert "the product's synchronization took the delivered shipment into its cube" (`OnTimeCase`); 3 of 3 on a fresh stack, forward and reversed (runner 35); the class is unchanged since Epic 32 and passed hosted run 49128825016 at 2026-12-13T16:31Z. Suspected (inference, untested): a dependence on today's date.

**Requirements:** NFR-15, U-249

**Acceptance Criteria:**

**Given** the red test on a fresh stack with the host date as it is today
**When** the story runs it before any change
**Then** the red is shown, and the story shows whether the fault is in the product (a count or window taken against today's date rather than the as-of date) or only in the test (U-249 (a))
**And** a product fault is fixed in product code as a product bug, with its red shown first; a test fault is fixed in the test; no assert is weakened into one that cannot fail (Rule 19: the fixed assert goes red under a named mutation)
**And** the fixed test passes on any wall-clock date: shown with today's date and with at least one other date the calendar will cross (for example the clock seam or a date shifted past December 20 and past January 31), never by raising the pool size of "Run Issue Analysis"
**And** the demo dataset is checked for the same effect, and the result is recorded in the spec (U-249 (a))
**And** the specs, the seed data and the `expected/` files are searched for fixed dates the calendar will cross between now and the end of January 2027 (feature freeze Dec 17, code freeze Dec 20, judging after); each one is listed in the spec with whether it flips a result, and every one that flips a result is fixed in this story (U-249 (b))
**And** the waiver U-249 covers only this one test while it is also red on the feature head, and ends when this story merges; the release's hosted run carries no waiver (U-249 (c))

### Story 33.9: Epic 33 burn-down

As the maintainer,
I want the small test defects Epic 33's own stories left behind closed at their cause,
So that the release run starts from tests that report what failed and do not depend on a clock they do not own.

Chartered on 2026-12-14 by the Epic 33 runner at the burn-down gate (Rule 17): three ledger entries owned by `burndown` or by Epic 33's stories, plus Epic 12 retro action A-1. The other open entries are set aside for the decision sheet (DW-264, DW-656, DW-682, DW-728) or re-owned to Story 30.5 (DW-596, DW-722, DW-737).

**Requirements:** NFR-15

**Acceptance Criteria:**

**Given** each entry below
**When** it is fixed at its cause, in test or CI code only
**Then** a test pins it with a named mutation seen red (Rule 19), and no limit is raised and no assert is weakened
- DW-688: ApproveTest outside-the-wait doc comment still says the deadline sum's room 'is 5 s' beside the changed 50 - 5 - 30 - 5 = 10 (ledger; routed by burndown 2026-12-14)
- DW-703: DataApiTest.TestThreeCallersTakeNoMoreLicenseUnits judges its control by LUConsumed() = before + 1 exactly, a total that holds Grace units expiring on their own clock (ledger; routed by burndown 2026-12-14)
- DW-711: CandidateKpiFixture.Unplant / RecomputeTest.Unplant status dropped by callers that use Do, so a failed web-job recycle during an unplant shows only as later 500s (ledger; routed by burndown 2026-12-14)
- Epic 12 retro A-1 (action item epic-12-retro-item-123): `ci/tier3/stop-buying.test.sh` prints the seconds a real-kind Approve spends outside its wait, and the story records them against the E-146 margin (44 s sum under the 50 s deadline) in its spec for the lead to add to the addendum (action_items; burn-down 2026-12-14)

### Story 33.10: Fix the first-attempt install failures the epic's hosted run captured

As the maintainer,
I want the two first-attempt install failures that Epic 33's hosted run captured fixed at their causes,
So that the release run installs every stack on its first attempt.

Inserted on 2026-12-14 by the Epic 33 runner as a fix-forward story (Contest Planner ruling under delegation, option (a), on hosted run 49233777049 at 6bf04144: two first-attempt install failures of DW-596's class, their causes captured by Story 33.3's instrumentation; U-241: a cause in the product install is a release blocker). (1) install-probes `--on-time`, Monday as-of date, fresh step 1 install: "the change item OcuDocket Changes did not start" (`OcuDocket.Ops.AfterInstall.StartItem`, `ChangesWait` 60 s; `Production.StartItem`'s status is dropped). (2) tier3 `stop-buying.test.sh` own-stack install: "SC_Data.Carrier (carriers.csv) holds 0 rows after the load" with the runner's disk at 95.5% full and 490 journal updates skipped in the rollback.

**Requirements:** NFR-15, U-241

**Acceptance Criteria:**

**Given** AfterInstall.StartItem's stop when an item does not start
**When** the stop is reported
**Then** the message carries `Production.StartItem`'s status text and the elapsed seconds (Planner condition 1)
**And** the Monday-date fresh install (`ci/install-tier.sh --on-time`) is reproduced and the start is fixed at its cause; the 60 s `ChangesWait` is not simply lengthened, and if a longer wait is the right fix its measured basis is written down by Story 3.5's rule
**And** if the cause cannot be found or reproduced locally, the story stops with the evidence before any fix is chosen (it goes to the Planner)

**Given** the tier3 CI job's own-stack scripts
**When** each installs its stack
**Then** the job frees disk between its own-stack scripts and prints `df` before each install (Planner condition 2)
**And** a pinning test with a demonstrated mutation (Rule 19) shows that a load that leaves a table at 0 rows always fails the install loudly and never passes with an empty table

**Given** the fixes
**When** Epic 33 runs its one second hosted run (`ci-check/epic33-run-2`) on its final head, only once this story is done and green locally
**Then** the contract reports every job (name, result, minutes), each Linux spec Epic 35 touched by name (guide Part 1 specs; guide-route specs incl. `guide-route-bound.spec.ts`), and DW-707's guide-route result; a red comes back as a clarification before any third run (Planner condition 3)

### Story 33.11: Fix the minimum-days cleanup that left an analysis on the hosted run

As the maintainer,
I want the cleanup of MinimumDaysTest that left a shipping-rule analysis running on Epic 33's second hosted run fixed at its cause,
So that tier 2 part 2 is green on the release run.

Inserted on 2026-12-14 by the Epic 33 runner as a fix-forward story (Contest Planner ruling under delegation, option (a), on hosted run 49329748866 at bd9d69e9: tier2 (2) red in `OcuDocket.Test.Flow.MinimumDaysTest`'s cleanup: `ShippingRuleCase.ClearKpi` gave up after 40 checks with an OcuShippingRule issue still being analyzed, and the tier's DW-510 check found 1 uncompleted analysis left (CandidateUid shipping-rule__all); the same class passed locally on the same head and in run 1). Epic 34 has merged, so `MinimumDaysTest` is in this story's footprint.

**Requirements:** NFR-15

**Acceptance Criteria:**

**Given** MinimumDaysTest's cleanup failure
**When** the story starts
**Then** it is reproduced first, in a part-2 order at 0.6 CPU, before anything changes, and fixed at its cause in `ShippingRuleCase.ClearKpi`/`ClearRaised` or in `MinimumDaysTest`
**And** the 40-check wait is not simply raised: if the cause is slow hosted analysis (the DW-341 family), a longer wait is allowed only under Story 3.5's rule, with measured hosted and local times and its basis written beside the number
**And** "still analyzing" stays distinguishable from "stuck"; a stuck analysis is a product defect and stops the story for the Planner
**And** the tier's DW-510 uncompleted-analysis check keeps running unchanged

**Given** `web/browser/guide-route-bound.spec.ts`
**When** the hosted run runs
**Then** an existing hosted job runs it (no new job), and the run reports it by name (DW-709 condition)

**Given** `npm run gallery` and `npm test`
**When** they run in a hosted job
**Then** if a reporter flag or a configuration line is enough, each prints every spec by name; otherwise nothing is built and each suite's hosted test count is recorded beside a local count on the same head, with a local by-name list

### Story 33.12: Start the external language server before the install's loads, and fail loudly on -219

As the maintainer,
I want the install to make sure the External Language Server is running before its first LOAD DATA, and to name and retry a load that the server's absence breaks,
So that an install never stops, or passes, on a table the loader silently left empty.

Inserted on 2026-12-14 by the Epic 33 runner as a fix-forward story (Contest Planner ruling under delegation, option (a), with the fix-forward limit overridden once for this cause only): the local tier 3 on a3b48f33 failed `short-today.test.sh`'s first install with "SC_Data.Carrier (carriers.csv) holds 0 rows after the load"; Story 33.10's evidence showed LOAD DATA `sqlcode=-219` ("External Language Server required by this query could not be started") on several files, the loader returning OK with 0 rows, and our row check catching it. U-241: a cause in the product install is a release blocker.

**Requirements:** NFR-15, U-241

**Acceptance Criteria:**

**Given** the External Language Server forced down
**When** the install's LOAD DATA runs
**Then** the red is shown first: -219, 0 rows and an OK status from the loader, with our row check catching it; and what was running when it happened locally (stacks, host memory, the server's start time) is recorded as the basis for any wait
**And** hosted run 49233777049's log is searched for -219 if still available, and the answer is recorded either way

**Given** the Docker install path and the IPM install path
**When** the install reaches its first LOAD DATA
**Then** the External Language Server is started and answering first, in both paths
**And** -219 is a named failure with a bounded retry whose wait and count are measured, with the basis written (Story 3.5's rule)
**And** 0 rows is never accepted silently; the row check stays

**Given** a failed load
**When** the attempt evidence prints LOAD DATA's errors
**Then** it prints the whole block's count plus at least the first and last errors, not only the newest 5

**Given** the fix
**When** the gates run
**Then** local tier 2 (both parts) and tier 3 are green on the final head, then ONE `ci-check/epic33-run-3` runs; nothing beyond this cause enters the story (a DW instead)

### Story 33.13: Give the External Language Server a start and a time budget, and show its state when it gives up

As the maintainer,
I want the install to start the External Language Server and wait for it on a measured time budget, and to print the server's own state when it gives up,
So that a fast server failure no longer stops a first install that a short wait would have carried.

Inserted on 2026-12-15 by the Epic 33 runner as a fix-forward story (Contest Planner ruling under delegation, option (a), the fix-forward limit overridden a second and last time, for the fast %Java Server failure only, DW-781): on hosted run 49472103351 the install-probes `--offline` first install stopped at Story 33.12's check, "%Java Server ... did not answer after 3 tries in 35 s. Its last answer was: Remote Gateway Error: Connection cannot be established" (each try about 5 s); the second attempt installed cleanly.

**Requirements:** NFR-15, U-241

**Acceptance Criteria:**

**Given** `OcuDocket.Ops.LanguageServer.Ready`
**When** it tries the server
**Then** the spec shows whether each try re-issues the server's start or only probes it; if the server is never asked to start, or the start is issued once before IRIS is ready, that is fixed first (issue the start, then wait for an answer); what the server's log says on a fast failure is recorded
**And** the red is shown first locally with a forced fast failure

**Given** the wait
**When** it is set
**Then** it is a time budget, not a count, with its basis written beside it by Story 3.5's rule: measured local start times (cold and warm, at 0.6 CPU) and the hosted run-3 numbers (3 tries in 35 s, about 5 s each); about 200 s only if the measurements support it, and under the install tier's 300 s package-load limit

**Given** a give-up
**When** the install stops
**Then** it prints the server's own state: whether the Java process runs, the server log's tail and the last answer

**Given** the fix
**When** local gates are green
**Then** ONE `ci-check/epic33-run-4` runs and reports by name every step run 3 skipped (`--on-time` through `--settings`, Epic 35's guide specs, `guide-route-bound.spec.ts`, DW-776); any red comes back as a clarification, and there is no third override

## Epic 34: Release readiness: small fixes

Three small fixes the Planner's audit of the completed epics found with no home: a minimum-days change that could report stale figures after a failed recompute, notices that a screen reader may not announce, and two Epic 19 retrospective items on phone screens and empty press answers. Added 2026-12-13 by the orchestrator on the Contest Planner's approval (delegation). Scope is exactly these three stories; nothing joins without the Planner's answer. Merge target: Monday, December 14, evening Pacific, so Epic 30 is not pushed; if it threatens Epic 30's start, the Planner cuts scope (34.2 first).

### Story 34.1: Check the recompute's status before a minimum-days change states its figures

As Sam, on the demo or a local install,
I want a minimum-days change never to say "applied" with stale shippable figures,
So that the figures I read after the change are the ones the change produced.

**Requirements:** FR-10, AD-10, Epic 16 retro item 1

**Acceptance Criteria:**

**Given** `OcuDocket.Flow.MinimumDays` (it calls `RecomputeAfter(context)` and drops its status, line 87)
**When** the recompute after a change fails
**Then** either the result states no figures, or the change fails with everything put back: the story picks whichever is smaller and writes its basis in the spec
**And** a red-first test forces the recompute's failure and shows the chosen behavior (no stale figure stated, or the change put back)
- DW-691: MinimumDays drops RecomputeAfter's status (src/OcuDocket/Flow/MinimumDays.cls:87), Epic 16 retro item 1 (ledger; Planner audit 2026-12-13)

### Story 34.2: List the notices inserted with their text already in their live region, and fix the cheap ones

As a screen-reader user,
I want every notice, failure notice and progress line announced,
So that I hear what happened without looking.

**Requirements:** DW-40, U-192 (the pattern Story 32.6 fixed for the strip's Confirm notice)

**Acceptance Criteria:**

**Given** every notice, failure notice and progress line the screen inserts
**When** the story lists them
**Then** each one inserted with its text already in its `role=status` host is listed (component, file, how it is inserted) in the spec
**And** only the cheap ones get Story 32.6's fix (announce through a region already in the page), each with a browser test that the text is announced; the rest stay listed with the reason
**And** the README makes no screen-reader claim
- DW-40: A notice, failure notice or progress line inserted with its text already in its role=status host may not be announced by a screen reader (ledger; reopened by the Planner audit 2026-12-13)
- DW-696: the banners in root.component.html are in no live region: they join this story's list, cheap fixes only, after Story 32.6's `quiet` input lands (ledger; on OCD-epic34 until it merges) [AMENDED 2026-12-13, Planner ruling]

### Story 34.3: Keep the header from covering a phone's screen, and guard the press answers

As a visitor on a phone, and as Sam after a press,
I want the header to wrap and scroll away on a narrow screen, and an empty press answer to show the no-answer notice,
So that the marked row stays reachable and a blank answer never looks like success.

**Requirements:** U-236 (Epic 19 retro A-1, A-2), FE-7 (Story 19.4's readStatus guard)

**Acceptance Criteria:**

**Given** a screen narrower than about 600 px
**When** the app header renders
**Then** it wraps and is not sticky; a browser test at 320x700 and 375x700 shows the marked row can be clicked and the header is not sticky
**And** nothing changes at 1024 px and wider

**Given** the Approve and Confirm presses' answer read
**When** the answer is an empty 2xx
**Then** the no-answer notice shows, guarded as FE-7 guards readStatus, with a red-first test; a measurement is done only if it costs less than the guard
- DW-652: below about 600 px the header covers a phone's screen (Epic 19 retro A-1; ledger; arrives with Epic 19's merge)
- DW-683: guard the Approve and Confirm presses' answer read (Epic 19 retro A-2; ledger; arrives with Epic 19's merge)

### Story 34.4: Handle a failed recompute after Approve and Confirm, and guard the settings press's answer

As Sam,
I want Approve and Confirm never to state stale figures after a failed recompute, and an empty settings answer never to throw,
So that what I read after a press is what the press produced.

Added 2026-12-13 by the orchestrator on the Contest Planner's ruling (delegation): on the core press path, so it goes FIRST when Epic 34 resumes after Epic 32 merges; it is never cut.

**Requirements:** FR-10, AD-10, Story 34.1 (the same handling), Story 34.3 (the guard helper)

**Acceptance Criteria:**

**Given** an Approve or a Confirm whose recompute afterwards fails
**When** the result is shown
**Then** it is handled exactly as Story 34.1 handles a minimum-days change: the press stays applied and the result never states stale figures, with a red-first test
**And** the wording never suggests the action failed or was put back, because it was applied (public-text review)

**Given** `web/src/app/settings/settings-press.ts` (or wherever the settings press reads its answer)
**When** the answer is an empty 2xx
**Then** it uses Story 34.3's guard helper and shows the no-answer notice, with a red-first test
- DW-692: Approve and Confirm drop a failed recompute's status the same way MinimumDays did (ledger; on OCD-epic34 until it merges)
- DW-698: settings-press.ts reads its answer without Story 34.3's guard (ledger; on OCD-epic34 until it merges)

### Story 34.5: Bound the re-raise recovery and its pending press (Epic 32 retro A-10)

As the maintainer,
I want Story 32.1's re-raise recovery to have tests and bounds for the cases its review left open,
So that a recovery path that fails safe also ends, says what it did, and fits its time limits.

Added 2026-12-13 on the owner's answer U-240 through the Contest Planner (Epic 32 retro A-10 and A-3). Red-first; footprint check against the live epics before the plan. It is the FIRST cut if Epic 30 is at risk.

**Requirements:** AD-7 (amended under U-221), the spine row "Reconcile bounds", U-240

**Acceptance Criteria:**

**Given** the Epic 32 retrospective's R-1 to R-4 (`_bmad-output/implementation-artifacts/epic-32-retro-2026-12-13.md`)
**When** the story is done
**Then** R-1: a test covers an analysis still running past 120 s; R-3: a listed re-raised record whose analysis never becomes ready has a bound; R-4: a pending press has an age limit; R-2: their messages are worded and reviewed; each red-first

**Given** DW-684 (the recovery's four product calls against the Reconcile bounds)
**When** the story measures them
**Then** the spine's Conventions row "Reconcile bounds" names the recovery's four calls with each call's own timeout and the worst-case sum, with the basis written
**And** if that sum can exceed what the reconcile run or the press lock allows, a Spent check goes before each recovery call (small, red-first); there is no resumable recovery
- DW-684: the re-raise recovery's four product calls against the Reconcile bounds (ledger; Epic 32 retro F-4; on OCD-epic32 until it merges)
- Epic 32 retro A-10: R-1, R-2, R-3, R-4 (U-240)

## Epic 35: Linux guide specs

Two reds that Epic 19's specs brought to the feature head, found by Epic 32's hosted run (49128825016) because Epic 19 merged on local gates and its specs had never run on a hosted runner. Added 2026-12-13 by the orchestrator on the Contest Planner's approval (delegation), moved out of Epic 33 so the unknown starts in parallel. Cause first: no timeout or bound is changed before the cause is measured. If a measurement shows a real step of 30 s or more in product code, it goes to the Planner at once (a judge-visible defect). Merge on local gates plus the Linux container runs; the fix is named in Epic 33's hosted run.

### Story 35.1: Find why the guide's Part 1 specs time out in a Linux browser, and fix the cause

As a judge on Linux,
I want the guide's Part 1 steps to behave as they do on macOS,
So that what the specs check is what I see.

**Requirements:** Story 19.1, NFR-15, U-244

**Acceptance Criteria:**

**Given** `web/components/guide-part1.spec.ts` lines 121, 184 and 200, which hit Playwright's 30 s timeout on Linux in static's `web.test.sh` gallery and pass 9 of 9 in 3.1 s on macOS
**When** the story measures them in the Linux container static uses (no IRIS stack is needed)
**Then** it states whether the guide's Part 1 steps really take over 30 s in a Linux browser, and where the time goes
**And** the cause is fixed (a spec, a helper or product code), never the timeout; the three tests pass in the Linux container and on macOS, and static's gallery fits its 45-minute limit
**And** a real step of 30 s or more in product code goes to the Planner at once
- DW-708: Epic 19's guide-part1.spec.ts lines 121, 184, 200 time out at 30 s on Linux in static's gallery, and static is cancelled at 45 min (run 49128825016); macOS passes; fix at the cause, static's limit stays 45 (ledger; moved from Story 33.3 by the Planner 2026-12-13)

### Story 35.2: Find why the guide-route specs miss the Approve notice on a hosted runner, and fix the cause

As a judge,
I want the guide route's Approve to show its result notice as the specs expect,
So that install-probes is green for the right reason.

**Requirements:** Story 19.3, NFR-15, U-244

**Acceptance Criteria:**

**Given** `guide-route-clean`, `-reset` and `-demo .spec.ts`, which fail at `guide-route.ts:415` on a hosted runner because the Approve result notice for `stop-buying__all` does not appear within the 10 s bound (the Approve itself took 8,323 ms on that run)
**When** the story measures the wait
**Then** it states whether the 10 s notice wait counts the Approve itself, and where the time goes
**And** the cause is fixed (the spec's wait, a helper or product code), never a bare bound raise; the three specs pass on an install-probes stack, and a real step of 30 s or more in product code goes to the Planner at once
- DW-707: Epic 19's guide-route specs miss the 10 s Approve-notice bound on a hosted runner (install-probes, run 49128825016) (ledger; moved from Story 33.1 by the Planner 2026-12-13)

