---
name: OcuDocket
status: final
sources:
  - ../../prds/prd-OcuDocket-2026-11-28/prd.md
  - ../../prds/prd-OcuDocket-2026-11-28/addendum.md
  - ../../briefs/brief-OcuDocket-2026-11-28/brief.md
  - ../../briefs/brief-OcuDocket-2026-11-28/addendum.md
  - ../../../../docs/handoff/ocudocket-bmad-handoff.md
  - ../../architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md
  - ../../architecture/architecture-OcuDocket-2026-11-29/simplifications.md
updated: 2026-11-30
---

# OcuDocket: Experience Spine

How OcuDocket works: what is on Sam's screen and in what order, what each part does, the states it can be in, and the routes people take through it. [`DESIGN.md`](DESIGN.md) says how it looks. The two documents share one set of component and token names. The key screens are drawn at full size in [the key-screen mockups](mockups/index.html).

## How to read this document

| Mark | Meaning |
| --- | --- |
| "PRD FR-9", "PRD-Add §7" | A requirement or section of the PRD or of its addendum. Requirements are cited, not repeated. |
| "(owner)" | A decision or ruling of the owner on 2026-11-28, 2026-11-29 or 2026-11-30. Those of the first two days are recorded in `.memlog.md`. Those of 2026-11-30 are D-1 to D-4 in the architecture's [`simplifications.md`](../../architecture/architecture-OcuDocket-2026-11-29/simplifications.md). |
| "(Contest Planner)" | A ruling of the Contest Planner on 2026-11-30, made under the owner's delegation. The rulings are in section 5 of the same `simplifications.md`, and the owner can overrule any of them. |
| "AD-7" | A decision of the architecture, by its number in [`ARCHITECTURE-SPINE.md`](../../architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md). |
| "see For the architecture, item n" | A point that the architecture had to settle, with what it settled. All of them are listed under [For the architecture](#for-the-architecture). |
| "record mock, section n" | A numbered section of the record mock, [mockups/direction-ocu-family.html](mockups/direction-ocu-family.html), which keeps the look as first picked. |
| "→ Mockups:" | Links to the key-screen mockups that draw what the section describes, each with the mockup's section number. The four files have short names: Home ([key-home.html](mockups/key-home.html)), Decision ([key-decision.html](mockups/key-decision.html)), Tasks ([key-task-checks.html](mockups/key-task-checks.html)) and To do ([key-todo-settings.html](mockups/key-todo-settings.html)). |
| A dashed outline, in a mockup | A stand-in for a value or a text that no source gives yet. See [Open items](#open-items). |
| S1 to S26 | The numbers of the surfaces, from [Surfaces, in the fixed order](#surfaces-in-the-fixed-order). The headings of [State Patterns](#state-patterns) carry them. |
| No mark | Decided, or accepted by the owner as a working default. The working defaults that were not ruled on singly are listed under [Open items](#open-items). |
| **Fixed** | On-screen wording that a source quotes. All other wording is a working default. |
| Quotation marks inside a quoted string | They are part of the string and show on the screen. |
| `{colors.orange}` | Braces around a name with a dot: a token defined in `DESIGN.md`. |
| `{time}`, `{n}`, `{title}` | Braces around a name without a dot: a value filled in when the screen runs. |
| `decision-row` | A component. `DESIGN.md` gives its look; [Component Patterns](#component-patterns) gives its behavior. |
| A state's name | Its label in the first column of a table under [State Patterns](#state-patterns). Both documents use it word for word. |
| The reader; the judge; Sam | The reader is whoever is at the screen. The judge is a contest juror or voter who follows the guide. "Sam" is used only where Sam in particular is meant. |
| The product | Supply Chain Orchestrator, as in the PRD. OcuDocket is never called the product here. |
| The full plan; the must-ship state | Build steps 0, 1, 2a, `health-view`, 3 and `soft-goods`, which are the steps that add to Sam's screen; build steps 0, 1 and 2a (PRD §9.1). The steps carry the names of the build's step switch (AD-23). |
| The snapshot date | The date the dataset describes, and the default as-of date: for the supplied dataset, Friday, December 11, 2026. The as-of date is set at install, and the screen has no control for it (PRD §3; owner). |
| Touch target | The area that a finger or a pointer can press (PRD §5). |
| The main column | The part of the screen under the frame. The home view fills it, and an open view takes it over. |
| Frame, home view, view, in place | Words of this document, defined under [Information Architecture](#information-architecture). They never appear on screen. |

### Where the mockups differ

The key-screen mockups supersede the record mock where the two differ. The four key-screen mockups were drawn again on 2026-11-30, to this document as it stands. Their shared stylesheet, `mockups/ocudocket.css`, is that of 2026-11-29: it still holds rules for things that have gone, and each mockup carries a short `<style>` block of the rules it lacks. `mockups/STYLESHEET.md` lists at its top what in the stylesheet must not be built. A section of a mockup keeps its number, and a section that is no longer drawn leaves its number unused.

The mockups differ from this document, or go beyond it, in the points that follow. Where a mockup goes beyond this document, what it draws is not decided. `DESIGN.md` lists the differences in look, at its top, under "Superseded here".

| The key-screen mockups | This document |
| --- | --- |
| Where this document gives no wording, a mockup composes it from the PRD's terms, and its caption says so: the option names and effects, the reason and most of the notes of the opened decision (Decision, section 1); the first column headings of the task checks, and "Hide the definition" (Tasks); the line of the live reading in task check 3 (Tasks, section 5) | Gives none of that wording, and it is not decided |
| The options of a decision are blocks with the role of a radio button, and the large-amount step is drawn open in place, because the pages run no script (Decision, sections 1 and 2; To do, section 3) | Every control is a native control, and the large-amount step is a native dialog. See [Accessibility Floor](#accessibility-floor) |

Not drawn in any key-screen mockup, and so specified in words only. `DESIGN.md` lists the same things by their look, under its Gaps:

- The header of a local install, and a header that wraps.
- The banner for changes that are stopped, the banner for an address that no longer leads anywhere, and a first view with a banner above it.
- The failure notice, in every place it can show: "First load failed", "OcuDocket cannot be reached", "No answer", "A view cannot load", "Settings, failed" and a sign-in with no answer. No loading state is drawn either.
- In the guide: step 1's line when it names another item, the two lines for nothing open, the "Next step" marker on a `job-row`, and the finish state after a job, after a leave-as-is choice, for Part 2 alone and after a fresh list.
- "A failed decision", in the list and opened; a failed job and a failed warning.
- "Changes stopped", for an opened decision, a job and Settings.
- "No decision left", on either install; the refusal message on the home view, after "Conflict: refused"; "Changed elsewhere while open".
- A decision due today, opened; the rows behind a decision's main number, with a share's two counts and the week-by-week table.
- The pack-first list and "Chase overdue shipments" opened; the pack-first list with no lot; the result of a job that has left the strip with its Confirm; "Storm warning, live".
- The KPI grid before build step 2a, with seven tiles; a tile that is loading; "Definition open" in a tile; "Humidity, a reading 3 hours old or older"; "Humidity, no live reading yet".
- In the task checks: "Differs from the README"; "Other data"; task check 2 while it runs, with no lot that qualifies and with a call that fails; the line shown while the weather source has not answered; the line shown when the install recorded no weather source ("The live weather feed is switched off."); the line about the dashboard's account. [AMENDED 2026-12-16, lead (DW-768): the shipped texts of Stories 30.7, 30.8, 30.10 and 30.14]
- "Pack list open"; the empty decision log; the entry of an action that could not be put back; "Through the MCP server".
- "Settings: changing", and the health view with no attempt yet and with no errors.
- The sign-in on a local install, and the sign-in's messages: "Sign-in: checking; wrong name or password; no answer", "The session ended (local install)" and "Signed out".
- A `button-primary` that is unavailable.
- "Narrower than 1024 pixels"; hover and focus; a window wider than 1024 pixels.

## Foundation

| Topic | Decision | Source |
| --- | --- | --- |
| Surface | One web screen, Sam's screen, with a sign-in before it on every install. | PRD §3, FR-3; owner |
| Form factor | One layout, for a window 1024 pixels wide or wider: a tablet on its side, by touch, and a laptop, where the same layout sits centered. In a narrower window the page wraps. | Owner; PRD §5; Contest Planner |
| Who it is for | Sam is the user the screen is written for. The contest judges are the audience it is tuned for: they see the main features and run the tests in 5 minutes or less, by following the guide. | Owner |
| The test for anything made for the judge | The jury's question, "would Sam use this on a Monday morning in December?" So what exists only for the judge belongs to the guide, and goes when the guide is hidden. | PRD §1 |
| "The tests" | The demo script plus the four contest tasks, as one route on the screen. | Owner |
| UI system | None. Components are hand-built from the `DESIGN.md` tokens, in Angular with its CDK and no component kit (AD-18). | Owner |
| Visual identity | `DESIGN.md`. The logo is the owner's ([imports/logo.md](imports/logo.md)). The browser tab's title is the name followed by the logo's tagline, "Decision list for Supply Chain Orchestrator". The tagline is not shown on the screen itself. On the screen the mark is the eye alone, in a light and a dark version (owner). `DESIGN.md` gives the title's form, the icons and the mark's two files. | Owner |
| Color modes | The screen follows the device's light or dark setting, and has no control for it. Every surface and state works in both. | Owner; Contest Planner |
| Main design case | The full plan. The must-ship state is a named state of every surface that a later build step adds to; see [Build-Step States](#build-step-states). | Owner |
| Data | The screen reads and acts only through OcuDocket's REST API. It checks for changes at least once every 5 seconds while it is in view, and once when the reader returns to it. When something has changed, it loads the open view again, in place (AD-14). | PRD FR-41; owner |
| Network | Every part loads when only the instance can be reached. Fonts, icons and scripts are bundled, and nothing comes from another site. | PRD FR-30; owner |
| Language and public text | English only. Every string on the screen is public text: OcuDocket is never said to contain a model. The server writes every sentence and formats every number from one keyed catalog, so that a word is the same everywhere (AD-15; see [For the architecture](#for-the-architecture), item 5). | PRD §5, §6.3 |
| Scope | Sam's screen and everything on it, the sign-in included. Out: the pages that the online demo's proxy serves (what they say is under [Online Demo and Local Install](#online-demo-and-local-install)), the README, the install's terminal output, the Open Exchange listing, the video, the printable Monday briefing and the phone layout (PRD build step 7). | Owner |
| Conflicts | This document and `DESIGN.md` win where a mockup or an import disagrees with them. The known differences are under [Where the mockups differ](#where-the-mockups-differ). | |

## Information Architecture

### How the one screen is organized

| Kind of place | What it is | How the reader leaves it |
| --- | --- | --- |
| Frame | Present on every view: the `app-header`, the banner slot, and the `guide-strip` while the guide is on. The header stays at the top of the window while the page scrolls, so the as-of date is always in sight (PRD FR-1). [AMENDED 2026-12-13, owner ruling U-236, Story 34.3: below about 600 px the header wraps and scrolls with the page, so it never covers a phone's screen] The guide strip scrolls with the page (owner). | It is never left. |
| Home view | The decision list and everything below it, in the fixed order of the table that follows. Sam's screen opens here (PRD FR-3). | By opening a view. |
| View | A place that takes over the main column under the frame (owner). One is open at a time. Every view opens scrolled to the top (owner). | Its `back-link`, the browser's Back button, or the home link in the header. After the first two, the home view returns at the place the reader left it. The home link opens it at the top. |
| In place | Content that opens directly under the control that opened it and pushes the rest down. | The same control closes it. |
| Over the screen | The `large-amount-step`, and nothing else. | "Go back", or the Escape key. |

"One step" (PRD §3, FR-3, FR-28) means one tap from the home view, or from another place where one is named. Scrolling is not a step (owner).

### Surfaces, in the fixed order

→ Mockups: [the first view at 1024 by 768](mockups/key-home.html), section 1; [the whole home view in this order](mockups/key-home.html), section 2.

| # | Surface | Holds | Reached from, and the way back | Components | Arrives with build step |
| --- | --- | --- | --- | --- | --- |
| S1 | Sign-in | Mark and wordmark, a name field, a password field, one button; on the online demo, also the button "Enter the demo" | Opening the address in a tab that is not signed in; a session that ended; "Sign out". A good sign-in opens the address the tab was asked for, which is the home view unless another was asked for | `sign-in` | Step 0 (PRD FR-3, FR-36) |
| S2 | Header | The home link (mark and wordmark); "Data as of {date}"; the Guide switch; on the online demo, the line that says when the list starts fresh; "Sign out" | Always present | `app-header`, `demo-reset-info` | Step 0 (PRD FR-3, FR-37) |
| S3 | Banner slot | One full-width message at a time, under the header, one line long at 1024 pixels wide | Appears by itself. "Close", or it clears by itself | `banner` | Step 0 (PRD FR-34, FR-37) |
| S4 | Guide strip | The judge's route: an introduction line, two parts, eight steps, the "Next" line with its button, the finish state | On by default on every install (owner). "Hide guide", or the Guide switch | `guide-strip`, `guide-step` | Part 2: build step 1. Part 1: build step 2a |
| S5 | Decision count | The number of open decisions and the line that says who decides | Top of the home view | `decision-count` | Step 0; the count with 2a (PRD FR-3) |
| S6 | Decision list | The open decisions under "Today", "This week" and "Later" | Home view, first region | `deadline-group`, `decision-row` | Step 2a (PRD FR-4) |
| S7 | "To do and watch" | The jobs and the pack-first list, then the warnings | Home view, below the decision list | `todo-strip`, `job-row`, `warning-row` | One job, the pack-first list and the storm warning: 2a. The second job: 3. The storm warning's soft goods figure: `soft-goods` (PRD FR-18) |
| S8 | Warehouse KPIs | Eight KPIs, each with its definition one step away | Home view, below "To do and watch" | `kpi-tile` | Seven: step 1. Shippable stock: 2a (PRD FR-27) |
| S9 | The four tasks | Four ways in, under the heading "The four tasks". Shown with the guide on only (Contest Planner) | Home view, below the KPIs | `task-way` | Step 1 (PRD FR-3) |
| S10 | Other views | Under the heading "Other views", the ways to the decision log, the settings, the dashboards and the health of the data feed | Home view, last region | `view-entry` | Dashboards: 1. Log and Settings: 2a. Data feed health: `health-view` |
| S11 | Opened decision | What is at risk, the deadline, the options with their effects, the recommended option's reason, assumption notes, the rows behind the main number, Approve. Read-only when opened from the decision log | A `decision-row`; "See the decision" in a `log-entry`. Back: the `back-link`; after a good Approve the home view returns by itself | `decision-detail`, `option-block`, `assumption-note`, `figure-link` | Step 2a (PRD FR-5 to FR-8) |
| S12 to S15 | Task checks 1 to 4 | For one contest task each: the README's expected answer beside the figure on the screen, with a mark. Shown with the guide on only, in one form (PRD FR-48; Contest Planner) | Its `task-way`; the guide's button; the guide's step label. Back: the `back-link` | `task-check` | Step 1 (PRD FR-24 to FR-29) |
| S16 | Decision log | Every approved decision, every confirmed job and every change of the minimum days, newest first; a way to open each settled decision | "Decision log" in Other views; the link in a `result-notice`; the guide's button; the guide's step label. Back: the `back-link` | `decision-log`, `log-entry` | Step 2a (PRD FR-23) |
| S17 | Settings | The seven settings with their values; the minimum days can be changed | "Settings" in Other views. Back: the `back-link` | `settings-panel` | Step 2a (PRD FR-33) |
| S18 | Health view | The attempts and the errors of the weather feed | "Data feed health" in Other views. Back: the `back-link` | `health-view` | `health-view` (PRD FR-31) |
| S20 | What is behind a figure | The rows behind the main number of a decision or a job, with the total first; in "order short parts", also the week-by-week table | A `figure-link` in a decision or a job. In place | `figure-rows` | Step 2a (PRD FR-7) |
| S21 | Opened job | The job's rows: those Confirm acts on, and any that the job's rule leaves out, marked "Left out" | A `job-row`. In place | `job-row`, `figure-rows` | Step 2a; chasing: 3 (PRD FR-19 to FR-21) |
| S22 | KPI definition | What is counted, against which date, what is left out | "Definition" on a `kpi-tile`. In place | `kpi-definition` | Step 1 (PRD FR-28) |
| S23 | Pack list | Which sales order lines ship and which wait | Its `log-entry`; the link in its `result-notice`. In place | `pack-list` | Step 3 (PRD FR-15) |
| S24 | Large-amount step | The name of what is about to happen, its amount, one button to agree, one to go back | Approve or Confirm, when the amount is large (PRD FR-9) | `large-amount-step` | Step 2a |
| S25 | IRIS BI dashboard (outside Sam's screen) | The product's own page | "Dashboards" in Other views; the named link in task check 4. A new browser tab | Link only | Step 1 (PRD FR-29) |

Every surface is reached by at least one [Key Flow](#key-flows). The numbers S19 and S26 are not in use and are not given to another surface.

## The Guide

The guide is the judge's route on Sam's screen (PRD §4.14, FR-47; owner). It carries the PRD's demo script, then the four contest tasks, and a step counts as done only when the reader has actually done it. It is on by default on every install: the online demo, a local Docker install and an install from the IPM package (owner). It is not shown on the sign-in.

### What the guide strip holds

→ Mockups: [the guide strip at step 1](mockups/key-home.html), section 1.

| Part | Content |
| --- | --- |
| Introduction line | "You are Sam, a warehouse manager, on the morning of {as-of date}. These are the decisions your data needs from you." (owner; working wording). It is the first line of the guide strip at every step. The finish state does not carry it. |
| Label line | "Guide"; "About 5 minutes", which stays at every step; "Next:" and its line; the button, when the step has one; "Hide guide" |
| Part 1 | "Try a decision · about 2 minutes". Steps 1 to 4: the PRD's demo script (PRD FR-36) |
| Part 2 | "Check the four tasks · about 3 minutes". Steps 5 to 8, one for each contest task (PRD FR-24 to FR-29) |
| The steps | Each step shows its number, its label and its state: done, current or upcoming. The state is also in words for a screen reader. |
| Finish state | Takes the place of everything but the label line. See [The finish state](#the-finish-state) |

The time budget for each step, which stands behind "About 5 minutes", "about 2 minutes" and "about 3 minutes", is in [The judge's route](#the-judges-route-jordan-follows-the-guide-from-the-first-view-to-the-finish).

### The eight steps

The current step is the first step that is not done.

→ Mockups, the marker: [before the named decision's title](mockups/key-home.html), section 1.

| # | Step label | "Next" line | Button | Done when |
| --- | --- | --- | --- | --- |
| 1 | Open a decision | "Open the largest decision: {title}." | None | A `decision-detail` is open, or the rows of a job are open, or Confirm is pressed in a job whose rows are closed. Confirm needs no open rows, so that press completes steps 1 and 2 together. The guide points at the item it names; anything the reader opens counts [AMENDED 2026-12-16, Story 30.18, newcomer finding A5] |
| 2 | Read the recommended option | "Read the reason and the notes, then approve." Where the decision has no assumption note: "Read the reason, then approve." Where the named item is a job: "Read what it will do, then confirm." | None | Approve is pressed in the open decision, or Confirm in the job |
| 3 | Approve it | "Approve it." Where the named item is a job: "Confirm it." | None | The Approve or the Confirm made from this screen is applied. Any option counts |
| 4 | Open the decision log | "Open the decision log." | "Open it": the decision log opens | The `decision-log` is open after step 3 is done. It shows the `log-entry` of that Approve or Confirm, unless the list has started fresh in between |
| 5 | Supplier performance KPI | "Check task 1: supplier performance KPI." | "Open it": task check 1 opens | Task check 1 is open and has loaded |
| 6 | Next-expiring lot API | "Check task 2: next-expiring lot API." Once the check is open: "Run the example." | "Open it": task check 2 opens. None once it is open | The example call has returned and its answer is showing |
| 7 | Humidity alerts | "Check task 3: humidity alerts." | "Open it": task check 3 opens | Task check 3 is open and the storm warning raised from the recorded sample has loaded |
| 8 | Warehouse dashboard | "Check task 4: warehouse dashboard." | "Open it": task check 4 opens | Task check 4 is open and its figures have loaded. Opening the dashboard is offered there and is not needed |

Steps 5 to 8, the four ways into the tasks and the titles of the task checks carry the contest's own names for its tasks: "Supplier performance KPI", "Next-expiring lot API", "Humidity alerts" and "Warehouse dashboard" (PRD FR-48; Contest Planner). These words show with the guide on only. What Sam sees with the guide hidden keeps its own names: the on-time tile, the storm warning in the strip, and "Warehouse KPIs" over the tiles.

Each of steps 5 to 8 lands on a `task-check`: the README's expected answer beside the figure on the screen, marked in words (owner). Its parts are under [KPIs and the four tasks](#kpis-and-the-four-tasks), and its marks and states under [The task checks (S12 to S15) and the dashboard (S25)](#the-task-checks-s12-to-s15-and-the-dashboard-s25). The automated tests check that approving "stop buying", which the guide names on a fresh list, leaves every checked figure as it was.

Which item the guide names (Contest Planner). It is the first open item in one fixed order, which puts first the items that move a figure. The order is a list in the guide's configuration, not a rule with cases (AD-18). An item is open while it can still be approved or confirmed: a settled decision, a confirmed job, a failed item and the pack-first list are never named.

| Place | Item | Step 1's "Next" line |
| --- | --- | --- |
| 1 | The decision "Stop buying parts that are already covered" (`stop-buying`). It is open on a fresh list in every build state, so Part 1 is the same route before and after build step 3 | "Open the largest decision: Stop buying parts that are already covered." |
| 2 | The decisions of build step 3, as they ship: `short-today`, then `order-short-parts`, then `move-suppliers` | "Open the next decision: {title}." |
| 3 | The job "Remove expired stock" (`remove-expired-stock`) | "Open the next job: Remove expired stock." |
| 4 | The job "Chase overdue shipments" (`chase-overdue-shipments`), with build step 3 | "Open the next job: Chase overdue shipments." |
| 5 | The decision "Keep or relax the 3-week shipping rule" (`shipping-rule`). It is last because its recommended option changes nothing: its result is "Recorded. … Nothing was changed.", and the finish says so | "Open the next decision: Keep or relax the 3-week shipping rule." |

With nothing in this order open, Part 1 cannot be done, and the guide goes on to the four tasks; see [Other states of the "Next" line](#other-states-of-the-next-line).

### Mechanics

| Rule | Detail |
| --- | --- |
| Real state | A step is done because of what is true on the screen or on the server, never because a control of the guide was pressed. The guide reads the same API answers as the rest of the screen and keeps nothing on the server. |
| The first load | The guide strip appears with the home view: the introduction line, step 1 current, and the marker on the row of the named item. |
| A step completes | Its state changes, and so does the "Next" line. |
| The button | It opens views and never approves (owner). At steps 4 to 8 it reads "Open it" and opens the step's view directly, from wherever the reader is. At steps 1 to 3, and inside task check 2, there is no button: what to press is in the place the reader is already at. |
| The step labels | The labels of steps 4 to 8 open the same views as the button, at any time (owner): step 4's label opens the decision log, and the labels of steps 5 to 8 open their task checks. The labels of steps 1 to 3 are not controls. |
| What the guide never does | It never approves, confirms or agrees to anything, never changes a selection, and never moves the reader except by opening a view the reader asked for. Only the reader's own tap changes the data (owner). |
| The "Next step" marker | A `status-pill` reading "Next step" before the title of the named item's row on the home view: a `decision-row` or a `job-row`. It shows there and nowhere else (Contest Planner), while one of steps 1 to 3 is current and the guide is on. Inside an open view no marker shows. |
| The "Next" line | Held to about 45 characters, so that it stays on one line and the guide strip does not change height. Step 1's line and the two lines for nothing open are the stated exceptions (owner): step 1's line keeps the wording "Open the largest decision: Stop buying parts that are already covered.", about 70 characters, and at 1024 pixels wide it wraps to two lines. It has no button beside it, and `DESIGN.md` counts its second line in the first view rule. A longer message goes to a `banner` or a `result-notice`, never to the guide strip. |
| Order | Part 1 runs in order, with the one exception that step 1 gives: a Confirm pressed in a closed job completes steps 1 and 2 together. Part 2's steps are independent: each is marked done whenever its condition is met, in any order, even before Part 1. |
| Latching | A step that is done stays done until "Run again", or until the browser session ends. A reset does not clear it (Contest Planner). [The switch that hides the guide](#the-switch-that-hides-the-guide) says what is remembered. |

### Other states of the "Next" line

| When | "Next" line | Marker and button |
| --- | --- | --- |
| The large-amount step is open; an action is running; an action failed, was refused or got no answer | Unchanged. The message is in the `large-amount-step`, the `progress-line` or the `result-notice` | Unchanged, until the next row applies |
| The named item is no longer open, and one of steps 1 to 3 is current: it was settled elsewhere, it failed, or it left the list | The line of the current step. At step 1 it names the next open item in the order | The marker moves to that item's row |
| Nothing in the order is open, on the online demo | "Everything has been decided." Then, as a field of its own, the label "List starts fresh" and the time | No marker. "Open it": the first task check not yet done |
| Nothing in the order is open, on a local install | "Everything has been decided. The README says how to reset." | The same |
| The list has started fresh | The line of the current step: the guide stays on its step (Contest Planner). If one of steps 1 to 3 is current, the named item is "stop buying" again | The marker on its row. The `banner` says once what happened |
| Changes are stopped | The line of the current step. No Approve and no Confirm show, so steps 2 and 3 wait for a reset; the labels of steps 5 to 8 still open the four task checks | Unchanged. The `banner` says why |

With nothing open, steps 1 to 4 stay as they are, and the current step is the first step of Part 2 that is not done. When an item is open again, Part 1 goes on from the step it had reached. The two lines for nothing open may wrap to a second line, as step 1's line does.

### On the shared online demo

The online demo is one instance that all visitors share, behind one shared account (PRD FR-36, FR-37; owner). Its list starts fresh by itself: 10 minutes after the last change, and no later than 30 minutes after the first change made to a fresh list (PRD FR-37; owner). A change is an Approve, a Confirm, or a change of the minimum days in Settings, whether its action succeeded or failed. A press that is refused is not a change (PRD FR-37; AD-12). While nobody has changed anything, nothing is due. No visitor can ask for a fresh list or hold one back, and nothing warns before it. What the screen shows is under [Online Demo and Local Install](#online-demo-and-local-install), and how the task checks read on a demo that others have used is under [The task checks (S12 to S15) and the dashboard (S25)](#the-task-checks-s12-to-s15-and-the-dashboard-s25). The guide's own rules: [AMENDED 2026-12-16, owner decision epic-30-demo-reset: 5 -> 10 minutes; Story 30.2]

| Effect | What the guide does |
| --- | --- |
| The visitor arrives on a list that others have used | It names the first open item in its order, so Part 1 still moves a figure wherever one can be moved |
| Nothing in the order is open | The "Next" line says so and gives the time the list starts fresh, and the guide goes on to the four tasks. If nothing opens again before Part 2 is done, the finish shows for Part 2 alone |
| The list starts fresh while the visitor is on the route | The guide stays on its step, and a `banner` says once what happened. A careful reader will meet this: the list starts fresh 10 minutes after the visitor's own last change, which is when that reader is in the four tasks [AMENDED 2026-12-16, owner decision epic-30-demo-reset: 5 -> 10 minutes; Story 30.2] |

### The finish state

It shows when all eight steps are done, or when Part 2 is done and nothing in the guide's order is open to try (owner).

→ Mockups: [the finish state on the home view](mockups/key-task-checks.html), section 6.

| Part | Content |
| --- | --- |
| Label line | "Guide"; "Done"; "Hide guide" |
| What was seen | After a decision: "You approved "{title}". {Figure} went from {before} to {after}. The choice is in the decision log." After a leave-as-is choice: "You approved "{title}" and kept things as they are. The choice is in the decision log." After a job: "You confirmed "{title}". {Figure} went from {before} to {after}. It is in the decision log." Where the result names no figure before and after, the second sentence is the result's own sentence on its effect: "You approved "Candy canes are short today". The pack list is recorded: 131 lines ship, 8 wait. The choice is in the decision log."; "You confirmed "Chase overdue shipments". 18 shipments are marked as chased. It is in the decision log." Where the result names more than one figure, the finish gives the first. For Part 2 alone: "No decision was open to try on this visit. You checked the four tasks." |
| After a fresh list | If the list has started fresh since that Approve or Confirm, the sentence about the decision log gives way to this one (Contest Planner): "The list has started fresh since then." |
| Task checks | "Task checks: {n} of 4 match the README." On other data: "Task checks: 4 seen. This data has no README answers." |
| The rules statement | "Every recommendation here comes from stated rules, with no AI model." (owner). Said once, here. |
| Other views | One fixed sentence, the same at every build step (Contest Planner): "There is more under "Other views", below the decision list." |
| Run again | A `button-secondary`. It clears the guide's progress and changes no data. |

### The switch that hides the guide

→ Mockups: [the home view with the guide hidden](mockups/key-home.html), section 7.

| Rule | Detail |
| --- | --- |
| Two controls, one state | The "Guide" switch in the `app-header` and "Hide guide" in the guide strip. The switch is in the header on every install. |
| Off | The guide strip, the introduction line and the marker are gone, and the header switch reads "Guide Off". Everything that exists for the judge goes with the guide (PRD FR-48; Contest Planner): the four `task-way`s with their heading, and the four task checks. No contest wording shows anywhere on the screen. Nothing else changes: the KPI tiles with their definitions, the storm warning, the "Dashboards" entry in Other views and, on the online demo, the line that says when the list starts fresh all stay. |
| What is remembered | Whether the guide is hidden (owner): it is kept in the browser's own storage, for that browser on that address, and survives a reload and a later visit. Which steps are done, and what the reader approved or confirmed on the route, with its figures as the screen gave them (Contest Planner): these are kept in the browser for the browser session, survive a reload, and end with the session. While the guide is hidden, the steps keep following what the reader does. |
| A reset | It clears nothing of the guide's (Contest Planner). Every step that was done stays done, and the guide stays on its step. The finish then says that the list has started fresh; see [The finish state](#the-finish-state). |

## Voice and Tone

Microcopy. The brand's voice is in `DESIGN.md`.

### Rules

| Rule | Detail |
| --- | --- |
| Numbers first, cause second, choice third | The figure comes before why, and why before what to do. A figure that must stand out is a field of its own, and its sentence follows it: "$415,894.50", then "On order for 10 parts that are already covered through January 31, 2027." |
| Plain, short sentences | One fact to a sentence. |
| "You" | The screen addresses its reader as "you", never by name. The guide's introduction line is the one place that says who "you" is. |
| Doubt is stated plainly | An assumption note says what the data cannot show (PRD FR-6). |
| A failure has one notice | Whatever could not be loaded or done, one notice says so and offers "Try again" (PRD §5; Contest Planner). After a press that got no answer, it also points to the decision log. "Nothing was changed." is said only when it is known to be true. A press answered "no outcome" (its deadline passed before its outcome was known) shows its own notice instead, never the failure notice. [AMENDED 2026-12-16, lead (DW-768): the shipped texts of Stories 30.7, 30.8, 30.10 and 30.14] |
| A refusal has one message | A press on something that is no longer open is refused in the same words, whatever it was and whoever got there first (PRD FR-11; Contest Planner). |
| A state is a word | "Done", "Not done", "Failed", "Changed", "stale", "recorded". Never a color or a mark alone. |
| A sentence is one plain string | Nothing inside a sentence is set apart: no bold figure and no underlined word. A figure that must stand out is a field of its own (AD-15; Contest Planner). |
| A clock time is never inside a sentence | It is a field of its own, under its label, as in "List starts fresh" over the time. Nothing shows a length of time counted from now: the screen gives the time itself, and the reader does the rest (AD-15; Contest Planner). |
| Recorded data never reads as now | A figure from the recorded sample is labeled "recorded" with its time, and takes no relative time word (PRD-Add §7). |
| No urgency outside a deadline | No "hurry", "urgent" or "act now". A short day that no order can prevent is stated as a fact (PRD-Add §7). |
| No internal identifiers | No issue number, class name, or part code without the part's name (PRD FR-3). The one exception is the full response in task check 2 (owner). |
| No hype | No exclamation marks, no emoji, no "smart", "powerful" or "insight". |

### Words that carry an action

The PRD's glossary (PRD §3) is used exactly, everywhere on Sam's screen (PRD §5). The words that carry an action:

| Word | Used for | Never used for |
| --- | --- | --- |
| Approve | Choosing one option of a decision | A job; the large-amount step |
| Confirm | Completing a job | A decision; the large-amount step (PRD §3) |
| Agree | The large-amount step: "Agree to cancel 172 lines worth $343,457.50" | Anything else [AMENDED 2026-12-16, Story 30.18, newcomer finding B2] |
| Go back | Leaving the large-amount step with nothing changed | "Cancel" is never a button label, because options here cancel orders |
| Try again | The one button of the failure notice. It loads again | Repeating a press: it never approves, confirms or changes a setting |
| Enter the demo | The one button that signs a visitor in on the online demo (owner) | A local install |
| reset; "starts fresh" | A reset returns OcuDocket to its state just after the install (PRD §3). The screen tells the reader that the list starts fresh, or has started fresh | "Restore", which is the architecture's word for how a reset is done |
| decision, job, warning | The three kinds of item (PRD-Add §7). The pack-first list is a list in "To do and watch", not a job (PRD §3) | Each other |
| "To do and watch" | The title of the part that holds the jobs, the pack-first list and the warnings (PRD §3) | |

### On-screen titles

On-screen titles are plain sentences. The PRD's kind names stay as document vocabulary.

| PRD term | On screen |
| --- | --- |
| Short today | "{Part} are short today" ({Part} is the part's dataset name; "is" for a mass noun), for example "Candy Canes (12 ct) are short today" | [AMENDED 2026-12-12, Story 32.3, U-208/U-206]
| Stop buying | "Stop buying parts that are already covered" |
| Order short parts | "Order the parts that will run short" |
| Move suppliers | "Move orders away from unreliable suppliers" |
| Shipping rule | "Keep or relax the 3-week shipping rule" |
| The two jobs and the pack-first list | "Remove expired stock"; "Chase overdue shipments"; "Pack these lots first this week" |
| Recommended, cautious and leave-as-is option | "Recommended option"; "Cautious option"; "Leave as is" |
| Assumption note | "Assumption note", as the label on each note |
| Health view | "Data feed health" |
| As-of date | The date itself, in full, with its year |

### Words never used

| Never | Because |
| --- | --- |
| card, ticket | The PRD says "decision" and "a part of Sam's screen" |
| alert | Except in "Humidity alerts", the contest's name for task 3: in the guide's step 7, the third way into the tasks and the title of task check 3 |
| dashboard, for Sam's screen | Sam's screen is a decision list (PRD §1). The word names only the IRIS BI dashboard, and, with the guide on, the contest's task 4, "Warehouse dashboard" |
| issue | The product's record, not Sam's word. It appears only in task check 3, where the contest task is about raising one |
| AI, smart, intelligent | OcuDocket holds no model (PRD §6.3). "AI" appears in one place only: the finish's rules statement, which says no AI model takes part |
| write off, pickable, in transit, store order | The PRD says "remove", "shippable", "on the way", "sales order" |
| "Are you sure?", OK | A question names what will happen; a button names its verb |
| error, as the name of a failed action; oops, successfully, please | A failure is described; a success is "Done". "Error" appears in two places only: the health view's counts, under "Errors", and the packaging lot's note, "Packaging with an expiry date may be a data error." |
| today, tomorrow, now, for recorded data | PRD-Add §7 |
| substitute | No option suggests a substitute part (PRD FR-6) |

### Number, date and time formats

| Kind | Format | Example |
| --- | --- | --- |
| Dollars | Always with cents, whole-dollar amounts too (AD-15) | $343,457.50; $96,135.00 [AMENDED 2026-12-08, owner answer U-134: the engine's figure, as the screen shows it]; $415,894.50 → $72,437.00 |
| Units and counts | Thousands separators, and the noun, singular for 1 | 48,640 units; 172 purchase order lines; 1 lot |
| Shares | One decimal place (PRD FR-24), with the two counts beside it | 63.7% (186 of 292) |
| Humidity | Whole percent, rounded down everywhere [AMENDED 2026-12-08, owner ruling U-128 under the owner's delegation] | 90% (a stored 95.6 reads 95%) |
| Dates | Weekday, month, day and year in long US form. The year always shows (AD-15). The one exception is a decision's deadline, in the next row | Friday, December 11, 2026; Sunday, December 13, 2026 |
| A decision's deadline | A short form of its own, with no year, wherever the deadline shows: in the decision's row (PRD §5; AD-15) and in the opened decision (Contest Planner). The as-of date reads "Today," then the month and the day. Any other date reads as weekday, month and day. It is one format for one field, made to stay on one line at 1024 pixels wide. The header carries the as-of date in full, with its year, on every view. Every other date that an opened decision shows keeps its year: a delivery date, an expiry date, a date in a row of its list | Today, December 11; Sunday, December 13 |
| Clock times | A field of its own: its label on one line, and the date and time on the next, because side by side the two do not fit their column. One form everywhere: the date as above, then the time, 12-hour, in the browser's time zone, followed by the zone's short name (AD-15). The one exception is the time the list starts fresh, in the header and in the guide's "Next" line: it shows the time and the zone alone, because it is never more than 30 minutes away. In the "Next" line its label and the time stand on the line itself | Wednesday, November 25, 2026, 5:00 AM EST; "List starts fresh" over 10:19 AM EST |
| Lengths of time | A whole number in digits, then the unit as a word. Never a length counted from now | for 14 hours; about 5 seconds; 12 hours in a row |
| Before and after | Two figures joined by an arrow, read aloud as "from … to …" | $415,894.50 → $72,437.00 |
| Weather | A real date and time, never the as-of date (PRD FR-22) | |

### Write this, not that

| Write | Not |
| --- | --- |
| "5 decisions" | "You have 5 open items" |
| "Nothing is due today. 2 decisions are due this week." | "No urgent items" |
| "This rests on the demand forecast." | "Forecast-based (see note 3)" |
| "Canceling 172 purchase order lines…" | "Processing, please wait" |
| "OcuDocket could not load or do that.", with "Try again" | "Error 500" |
| "Agree to cancel 172 lines worth $343,457.50" | "Confirm" or "OK" [AMENDED 2026-12-16, Story 30.18, newcomer finding B2] |

## Component Patterns

Behavior only. The look of each component is in `DESIGN.md`. The last column names each state by its label under [State Patterns](#state-patterns), word for word; the wording of each state, and the mockups that draw it, are there. A state listed after "Own:" has no row there and belongs to the component alone. Where focus goes after each event is under [Where focus goes](#where-focus-goes).

### Frame and controls

| Component | Shows | The reader can, and what happens next | States |
| --- | --- | --- | --- |
| `app-header` | The home link; the as-of readout; the Guide switch with its state in words; on the online demo, `demo-reset-info`; "Sign out", last. The table after this one gives the home link, the as-of readout and "Sign out" | The header stays at the top of the window on every view, except below about 600 px, where it wraps and scrolls with the page [AMENDED 2026-12-13, owner ruling U-236, Story 34.3]. When the row is too narrow it wraps to a second row before it hides anything, and the as-of date never moves into a menu | First load; The as-of date; The next reset (online demo). Own: local install |
| `demo-reset-info` | In the header of the online demo, one plain line, as a readout: the label "List starts fresh" over the time, which shows with its zone and without a date (PRD FR-37; owner; AD-15). The time is the one the server gives (AD-14), and it moves later with each change, up to 30 minutes after the first. While nothing has changed since the list was last fresh, nothing is due, and the value reads "Not due" | Nothing. It is plain text: the time, and nothing to press. On a local install nothing is ever due, and the line does not show | The next reset (online demo). Own: nothing due; absent on a local install |
| `sign-in` | The mark and wordmark as the home link shows them, "Sign in to OcuDocket", a Name field, a Password field with a way to show it, and "Sign in". On a local install, also "Use the account from the README." On the online demo, above the fields, one more button, "Enter the demo", with one line that says what it does (PRD FR-36; owner). There "Enter the demo" is the one `button-primary`, and "Sign in" is a `button-secondary`. On a local install "Sign in" is the `button-primary` | Fill both fields and press "Sign in" or Enter; or, on the online demo, press "Enter the demo". Good: the address the tab was asked for opens, which is the home view unless another was asked for. Not good: a message under the fields, and the name is kept. It has no guide and no header controls, and it follows the device's light or dark setting, in its mark too. The second table after this one says how long a sign-in holds | Sign-in, empty; Sign-in: checking; wrong name or password; no answer; The session ended (local install); Signed out; Sign-in, online demo |
| `banner` | One full-width message under the header, in words, one line long at 1024 pixels wide, with "Close" where it can be closed | A banner pushes the page down and never covers it. One shows at a time. When two apply, the order of [the banner table](#the-banner-slot-s3) decides | The messages of that table |
| `status-pill` | One to five words naming a kind or a state: Job, List, Warning, Recommended option, Cautious option, Leave as is, Done, Not done, Failed, Changed, Next step, Chosen, Left out, chased, confirmed, stale, recorded, and the three marks of a `task-check` | Nothing. A pill is never a control. A kind or a state is never shown by color alone. `{colors.orange}` is never used for a pill | One for each label |
| `button-primary` | A verb: Approve, the agree button of the large-amount step, Open it, Sign in on a local install, Enter the demo, Run the example, Change to {n} days | One press, one action. A press that calls the server replaces the button with a `progress-line` within 1 second (PRD FR-10), so it cannot be pressed twice | Own: ready; focused; pressed; replaced by progress; unavailable, with the reason in words beside it. Only "Change to {n} days" is ever unavailable, while the chosen value is the current one |
| `button-secondary` | Hide guide, Go back, Run again, Try again, Close, Copy the address, Copy the command, and Sign in on the online demo; and, in its action tone, Confirm | One press. Of these only Confirm changes data, and it follows the rules of Approve. Where two buttons sit together, the one that changes nothing comes first in reading order | Own: ready; focused; pressed; replaced by progress |
| `back-link` | The name of the place it returns to, with a mark pointing back: "Decision list" for a view opened from the home view (owner); "Decision log" for a decision opened from its `log-entry`. The first thing in every view | Returns to that place as the reader left it. The browser's Back does the same. It works while an action runs: the action goes on, and its result shows on the home view | One state |

Three parts of the `app-header`:

| Part | Shows | The reader can |
| --- | --- | --- |
| The home link | The mark and the two-tone wordmark as one link, with the accessible name "OcuDocket, home" and the wordmark read as one word ([imports/logo.md](imports/logo.md)). The mark is the eye alone, with no square behind it: its light version in light mode and its dark version in dark mode (owner). The mark and the wordmark show immediately, in the wordmark's own face | Tap it: the home view opens at the top |
| The as-of readout | "Data as of {date}", as a readout: "Data as of" over the date, with its year. It is text, not a control: the as-of date is set at install (PRD §3; owner) | Nothing |
| "Sign out" | On every install, last in the header: the words "Sign out", a link that stands alone (PRD FR-3; owner) | Tap it: the sign-in of this tab ends at once, with no question, because signing out changes no data. The `sign-in` opens with "You signed out." |

How long a sign-in holds (AD-16; Contest Planner). A sign-in takes no license unit, so none is ever refused for want of one:

| Case | What happens |
| --- | --- |
| A reload of the tab | The sign-in and the open view are kept. |
| A new tab | It asks again: for the name and password on a local install, for the one button on the online demo. After the sign-in it opens the address it was asked for. |
| The "starting fresh" page of the online demo | When the page gives way, the tab is back on the view it was on, still signed in. |
| A session that ends | On a local install the `sign-in` returns, with its message. On the online demo the screen signs in again by itself, and the reader sees nothing of it. |

### The guide strip and its steps

Both are specified under [The Guide](#the-guide). Each cell names the place.

| Component | Shows | The reader can, and what happens next | States |
| --- | --- | --- | --- |
| `guide-strip` | [What the guide strip holds](#what-the-guide-strip-holds) | [Mechanics](#mechanics); [The finish state](#the-finish-state); [The switch that hides the guide](#the-switch-that-hides-the-guide) | [The eight steps](#the-eight-steps); [Other states of the "Next" line](#other-states-of-the-next-line); [The finish state](#the-finish-state); hidden |
| `guide-step` | "The steps", under [What the guide strip holds](#what-the-guide-strip-holds); [The eight steps](#the-eight-steps) | "The step labels", under [Mechanics](#mechanics) | Done; current; upcoming |

### The decision list

| Component | Shows | The reader can, and what happens next | States |
| --- | --- | --- | --- |
| `decision-count` | "{n} decisions" and the line "You decide everything. Nothing changes until you say so." (PRD FR-3; record mock, section 3). The number counts the open decisions: a failed decision stays on the list and is not counted (PRD FR-10) | Nothing. The count changes without a reload after every action, here or elsewhere. After the reader's own Approve it carries [the changed-figure highlight](#the-changed-figure-highlight) | First load; Fresh, full plan; Fresh, must-ship; After an Approve; A failed decision; No decision left, local install; No decision left, online demo. Own: "1 decision" |
| `deadline-group` | A heading, **fixed:** "Today", "This week" or "Later" (PRD FR-4), with the column labels "Deadline" and "Money at risk" | Nothing. "Today" is always shown; with nothing due it holds one line that says so. The others are hidden when empty (PRD FR-4). The order comes from the API; the screen does not sort. Only "Today" is marked with `{colors.orange}`, always with its word and a clock mark as well | Nothing due today. Own: with decisions; hidden |
| `decision-row` | One row of two text lines (owner): the title, the deadline in its short form with no year (Contest Planner), and the money at risk; then the recommended option. A mark that the row opens. A failed decision carries the "Failed" pill before its title | Tap anywhere on the row: the decision opens. The whole row is one target. The recommended option's line is a short form; where it does not fit one line it wraps, and it is never cut (PRD SM-C2) | A failed decision. Own: default; due today; with the marker |

The short form of each recommended option, with the supplied dataset's figures (PRD-Add §2). Each is a verb and its object. A colon and the option's amount, or its effect in counts, follow where the option has one that the row's money at risk does not already give:

| Decision | Short form |
| --- | --- |
| "Candy Canes (12 ct) are short today" | "Pack first the orders that earn the most per unit of Candy Canes (12 ct): 131 lines ship, 8 wait" [AMENDED 2026-12-12, Story 32.3, U-208/U-206] |
| "Stop buying parts that are already covered" | "Cancel 172 purchase order lines" |
| "Order the parts that will run short" | "Order the full shortfall: $55,322.50" |
| "Move orders away from unreliable suppliers" | "Move 12 lines: $8,233.00" |
| "Keep or relax the 3-week shipping rule" | "Keep the 3-week rule" |

### An opened decision

A decision opens as the record mock shows (owner; record mock, sections 5 and 6): its own view, which takes over the main column, with the "Decision list" `back-link`, the recommended option selected on arrival, and Approve inside the selected option. The guide strip stays above it.

| Component | Shows | The reader can, and what happens next | States |
| --- | --- | --- | --- |
| `decision-detail` | In the PRD's order of importance (PRD-Add §7): the title; the money at risk and the deadline, in the short form it has in its row (Contest Planner); the facts behind what is at risk, each with its `assumption-note`; the `figure-link` to the rows behind the main number; the options, the recommended one first. The table that follows gives three rules for this content | Read, open the rows, select an option, Approve. Opening and selecting change nothing | Loading; Open; Risky action: a large amount; Went back; In progress; In progress, 10 seconds; Done; Failed; No answer; Conflict: refused; Changed elsewhere while open; Changes stopped; Read-only. Own: another option selected |
| `option-block` | Every label that applies, as `status-pill`s; the name; the effect (PRD FR-5), which, where the option changes a figure, names that figure with its value before and after; its assumption notes; for the recommended option, the reason (PRD FR-5) | Tap the block to select it. Approve sits in the selected block and moves with the selection. Every block shows its effect and its notes whether or not it is selected (PRD SM-C2). Order: the recommended option first, then the API's order, with the leave-as-is option last unless it is the recommended one | In progress; Failed; Changes stopped; Read-only. Own: selected; not selected |
| `assumption-note` | The label "Assumption note" and one or two plain sentences (PRD FR-6) | Nothing. Its place is its behavior: beside the line it affects, in the same block. Never at the end of a view, behind a tap, or in another part of the screen (PRD FR-6) | One state |
| `figure-link` | A link named for what it opens: "See the lines", "See the lots", "See the shipments"; and, in "order short parts" alone, "See supply against need by week" | Tap: `figure-rows` open in place under the line that holds the link. Tap again ("Hide the lines"): they close. Each decision and each job has one, to the rows behind its main number (PRD FR-7; Contest Planner). "Order short parts" has a second, which opens the week-by-week table as a block of its own. A share needs none, because its two counts stand beside it | In-place content, loading or failed. Own: closed; open |
| `figure-rows` | The rows behind the main number of a decision or a job, with the total line first, so that the rows add up to that number (PRD FR-7; AD-28). The main number is the one figure of a decision or a job whose rows the reader can open (PRD §3). In plain words, with "Data as of {date}". In a job they are the rows Confirm acts on, which the total line counts, and any row that the job's rule leaves out, which stands last and carries the "Left out" pill and its note. In "order short parts" the week-by-week table of supply against need is a second block. A shipment on the way shows its estimated arrival; an overdue one shows, **fixed:** "at least as long as the longest delivery on record" [AMENDED 2026-12-13, Story 26.3, U-240 A-1 (DW-653): was "longer than any delivery on record"]; a chased one shows "chased" with the date and time (PRD FR-21). The list does not mark which option changes a row | Read. All the rows show at once. A settled decision and a failed one show no rows | In-place content, loading or failed. Own: rows |

Three rules for the content of a `decision-detail`:

| Case | Rule |
| --- | --- |
| A fact with both a note and a link | The note stays beside the fact, and the link sits on a line of its own under the fact's text. |
| A fact that no option can change, such as the short day that no order can prevent | It sits with what is at risk, apart from the options, with its own note, and never with `{colors.orange}`, a deadline or a word of urgency. |
| A decision opened from a `log-entry` | It is read-only: the same view, from the copy stored when it was approved, with its figures, its options and its notes as they stood, and without its rows (owner; AD-9). No Approve, the chosen option marked "Chosen", a line saying who approved it, and the date and time of the approval under its label. |

The content of each kind of decision is in PRD FR-13 to FR-17. Three placements are added here (PRD-Add §7):

| Kind | Placement |
| --- | --- |
| Shipping rule | The three lower options show, in the same order and the same words, what each saves and the shelf life it leaves for stores, so that they can be compared line by line. |
| Order short parts | Beside the supplier's name, the note that in the data every supplier supplies every part at the same price. That is why an order for chocolate goes to a packaging supplier, and the note must say so. |
| Order short parts | The short day that no order can prevent is a fact apart from the options. |

### Asking, progress and results

These three serve decisions, jobs, Settings, the sign-in and content that cannot be loaded alike.

| Component | Shows | The reader can, and what happens next | States |
| --- | --- | --- | --- |
| `large-amount-step` | The name of what is about to happen, with its labels; its amount; "Amounts of {the setting's value} or more ask first."; "Go back"; and the agree button. The table that follows gives the name and the agree button's label | Reached from a decision's Approve and from a job's Confirm, and from nothing else (PRD FR-9; Contest Planner). It is a native dialog (AD-18). "Go back" or Escape: it closes, nothing changes, and nothing is logged (PRD FR-9). The agree button: it closes and the action starts. A tap outside does nothing. It never opens for a leave-as-is option or for an amount below the setting. While it is open, the screen loads nothing again behind it (AD-14) | Risky action: a large amount; Went back; the "Risky action" row of a job. Never stacked, and never by itself |

The name the `large-amount-step` shows, and its agree button's label:

| Reached from | The name, with its labels | The agree button |
| --- | --- | --- |
| Approve | The option's labels, as pills, and its name | "Agree to cancel 172 lines worth $343,457.50", and "Agree to defer 172 lines worth $343,457.50"; the order and move labels keep their form. For a lower shipping rule option: "Agree to 14 days: saves $31,661.00" [AMENDED 2026-12-08, owner answer U-134: the engine's figures as the screen shows them] [AMENDED 2026-12-16, Story 30.18, newcomer finding B2] |
| Confirm | The "Job" pill and the job's title | "Agree to remove {the value of the lots Confirm removes}": "Agree to remove $19,302.50" on a fresh list |

A "short today" option and chasing shipments have no amount, so neither asks (PRD FR-15, FR-21; owner). A change of the minimum days in Settings asks nothing, whatever it moves (PRD FR-33; Contest Planner). An approved decision stands until a reset, and nothing on the screen takes an approval back, so this step is the one guard against a wrong press (Contest Planner).

| Component | Shows | The reader can, and what happens next | States |
| --- | --- | --- | --- |
| `progress-line` | One line that says what is being done, with its count, and a moving mark | Nothing to press. It appears within 1 second (PRD FR-10), where the pressed button was: in the selected option, in a `job-row`, under the Settings control, on the sign-in. It never shows a percentage or a bar that fills. After 10 seconds its words change once, and not again (Contest Planner). The rest of the screen still works | In progress; In progress, 10 seconds |
| `result-notice` | After an action that worked: a lead word, "Done" or "Recorded", then the option chosen or the job confirmed, and its stated effect, with each figure of that effect before and after (PRD FR-8; AD-4; PRD-Add §7; record mock, section 6), with its links, "See it in the decision log" first and "See the pack list" after it where there is one. After a refusal: the lead word "Not applied" and the one refusal message. After anything that could not be loaded or done: the failure notice, with "Try again" | Follow its links, or press "Try again". The two tables that follow say where a notice shows and how long it stays, and give the two messages | One for each lead word; the failure notice |

Where a `result-notice` shows, and how long it stays:

| Case | The notice |
| --- | --- |
| After a good Approve | The home view returns by itself, at the top, with the notice above the `decision-count`. |
| After a Confirm or a Settings change | It shows where the button was: in the row or the panel. Where the job has left the strip with its Confirm, it stands in the place the row had. |
| After a refusal | After a refused Approve the home view shows, loaded again, with the notice above the `decision-count`. After a refused Confirm, or a refused change in Settings, the notice shows where the button was, and the row or the panel shows as it now stands. Where the job has left the strip, the notice stands in the place the row had. |
| Something could not be loaded or done | The failure notice stands where the missing content or the pressed button would be. When the first load fails, it stands under the header. |
| How long it stays | Until the next action starts, or until a reset or a reload. It never leaves on a timer. |

The two messages that serve every case (Contest Planner):

| Message | Words | Serves |
| --- | --- | --- |
| The refusal message | "Not applied. Something changed before your press arrived, so your press changed nothing. This screen is up to date now." | Every press on something that is no longer as the reader saw it: a decision approved elsewhere first, one that has left the list or has failed, a job confirmed elsewhere first, an amount that no longer holds, a setting changed elsewhere first (PRD FR-11; AD-10) |
| The not-ready message | "Not applied. OcuDocket has not finished its install or its restart, so your press changed nothing. Wait, then press again. To see whether it has finished, run Write ##class(OcuDocket.Core.SavedCopy).IsReady() in the SC namespace: it prints 1 once it has, and 0 while it has not." | A press while the instance is not ready (code `not-ready`, Story 30.8) [AMENDED 2026-12-16, lead (DW-768): the shipped texts of Stories 30.7, 30.8, 30.10 and 30.14] |
| The not-known-yet notice | "Not known yet. Your action has not finished, and it may still be applied. Wait before you press again.", then, where the decision log is listed, "The decision log shows whether your action was applied." and "Open the decision log" | A press answered `no-outcome`; once the item settles the screen shows the true result and drops the notice (Story 30.14) [AMENDED 2026-12-16, lead (DW-768): the shipped texts of Stories 30.7, 30.8, 30.10 and 30.14] |
| The failure notice | "OcuDocket could not load or do that.", with the button, **fixed:** "Try again". After a press that got no answer, one more sentence and a link: "The decision log shows whether your action was applied."; "Open the decision log" | Everything that could not be loaded or done: the first load, a view, the rows behind a main number, a KPI figure, the example call of task check 2, a sign-in with no answer, an action that failed, a press with no answer, and a screen that cannot reach OcuDocket (PRD §5) |

"Try again" loads again what the notice stands for: the view, the content, or the view the press was made from. It never repeats an Approve, a Confirm or a change to a setting (PRD §5, FR-10). Where the press had failed, the decision or the job then shows as failed.

#### The changed-figure highlight

Each figure that the reader's own action moved gets a background of `{colors.highlight}` that fades to none over about 2 seconds, and a `status-pill` reading "Changed" that stays until the next action or for 10 seconds, whichever is later (owner). With reduced motion there is no fill and no fade, only the pill. The answer to an action lists the KPI figures it moved (AD-4), and the highlight applies where one of them stands on the screen, in its `kpi-tile`. The `decision-count` carries it after the reader's own Approve. A figure that someone else's action moved changes in place and is not marked (PRD FR-11; Contest Planner). The figures inside the notice's own sentence are not highlighted, because the notice already gives them before and after.

### "To do and watch"

| Component | Shows | The reader can, and what happens next | States |
| --- | --- | --- | --- |
| `todo-strip` | **Fixed:** the title "To do and watch" (PRD §3). In this order: the job "Remove expired stock", the pack-first list, the job "Chase overdue shipments". Then the warnings, a live one before a recorded one | Nothing itself. It is always present below the decision list, and an error never stands in its place (PRD UJ-2) | Fresh (full plan; must-ship) |
| `job-row` | Closed: the "Job" pill, the title, the figures (PRD FR-18), the sentence on what is left out where the job's rule leaves a row out, a `figure-link`, and Confirm. Open: `figure-rows`, in place. The pack-first list is drawn as a `job-row` too, with the "List" pill, one sentence on this week's need, and no Confirm (PRD FR-20; AD-19) | Tap the row or its link to open it. Confirm acts on the job's whole list, whether or not the rows are open (PRD FR-19, FR-21; Contest Planner). The first table that follows gives the rules of Confirm, and the second what each row lists | Left out by rule; Risky action; In progress; Done; Confirmed; The pack-first list; Failed; Conflict; Changes stopped. Own: closed; open; with the marker |
| `warning-row` | A "Warning" pill and what PRD FR-22 asks for, in the order and words of the storm warning row under [State Patterns](#to-do-and-watch-s7-s21) | Nothing. A warning has no action and no button (PRD §3). A live warning gives the real date and time. It leaves when its humid period has passed or the forecast no longer holds it, and one whose humid period returns with the same start does not come back before a reset (PRD FR-11, FR-22). One from the recorded sample carries the "recorded" pill, gives the sample's own dates and times, never says "today", "tomorrow" or "now" (PRD-Add §7), and never leaves, because the sample's time does not pass (AD-19) | Storm warning, live; recorded; The weather source cannot be reached; No humid period; Failed. Own: both at once; without the soft goods figure, before build step `soft-goods` |

Confirm in a `job-row`:

| Case | What happens |
| --- | --- |
| The figures | A job's figures, the total line of its list and its amount state what Confirm acts on (PRD FR-19). "Remove expired stock" lists 8 lots (5,091 units, $24,600.50) and reads "7 lots · 3,325 units · $19,302.50", because the lot of packaging is left out by rule. |
| What is left out | One sentence in the row says so: "1 packaging lot is left out." The lot stays in the list, with the "Left out" pill and its assumption note, outside the total line, and Confirm does not touch it (PRD FR-19; AD-19). |
| A large amount | Confirm opens the `large-amount-step` (PRD FR-9). |
| After the press | A `progress-line` in place of the action line, then a `result-notice` inside the row. A job whose condition still holds then stays in the strip with the "confirmed" pill and no Confirm (AD-19). A job whose condition no longer holds leaves the strip with its Confirm (AD-27). Its notice then stands in the strip, in the place the row had, until the next action starts. |

What each row lists, and what follows a Confirm:

| Row | Its list | After Confirm |
| --- | --- | --- |
| Remove expired stock (PRD FR-19) | Every expired lot: 8 lots on a fresh list. A lot in the Packaging category is left out by rule. It carries the "Left out" pill, and its assumption note directly under its row: "Packaging with an expiry date may be a data error." | Every listed lot is removed except the lot of packaging, which stays listed with its note. Expired stock falls from 5,091 units to 1,766. The job is marked "confirmed". Its figures then read "0 lots", and the total line of its list reads "0 lots", 0 units and $0.00 |
| Pack these lots first this week (PRD FR-20) | The lots to pack first. It is a list to work from, with nothing to confirm. Its row says how many of its units this week's need is expected to use | It has no Confirm, and nothing is logged for it |
| Chase overdue shipments (PRD FR-21) | Every overdue shipment. Those that carry a short part or a part short today come first, and say which part | Every listed shipment is marked "chased", with the date and time, wherever it is listed, and leaves the job's list. No overdue shipment is then left unchased, so the job leaves the strip with its Confirm (PRD FR-21; AD-27) |

A confirmed job stays in the strip until a reset, or until its condition no longer holds, when it leaves by itself (AD-27).

### KPIs and the four tasks

| Component | Shows | The reader can, and what happens next | States |
| --- | --- | --- | --- |
| `kpi-tile` | The KPI's name, its figure with its unit words, the setting it depends on where there is one, and "Definition". Eight tiles (PRD FR-27), in the record mock's order (section 4), with shippable stock added after expired stock. The value on order for covered parts has no tile: it is a figure of the "stop buying" decision (PRD FR-27; Contest Planner) | Tap "Definition". A tile holds figures and no chart. After an action its figure changes without a reload (PRD FR-8), and where the reader's own action moved it, it carries [the changed-figure highlight](#the-changed-figure-highlight). The first two tables that follow give the rules for single tiles and the words of four tiles | Humidity, live; Humidity, a reading 3 hours old or older; Humidity, no live reading yet. Own: loading; figure; changed |
| `kpi-definition` | What is counted, against which date, and what is left out (PRD FR-28), in the README's words | Close it with the control that opened it. On the home view no definition is open on arrival: every one is one tap away, and the two the PRD wants shown have their line in the tile. In a task check those two are open on arrival: the on-time share's under the rows of task check 1, and that of late sales orders under its row in task check 4 | Definition open; In-place content, loading or failed. Own: closed |
| `task-way` | The contest's own name for one of its tasks: "Supplier performance KPI", "Next-expiring lot API", "Humidity alerts", "Warehouse dashboard" (Contest Planner). The heading over the four reads "The four tasks" | Tap: its `task-check` opens. One step from the home view (PRD FR-3). Present with the guide on only: with the guide hidden, the four and their heading are gone (Contest Planner) | The four tasks. Own: default; gone with the guide |
| `task-check` | Its title, "Task {n}: {name}", with the contest's own name for the task: "Task 1: Supplier performance KPI", "Task 2: Next-expiring lot API" and "Task 4: Warehouse dashboard". For task 3 it reads, **fixed:** "Task 3, humidity alerts: the storm warning" (Contest Planner); one line on what the contest task asks; then the rows, each with the README's answer, the figure on the screen and its mark; and what the last two tables that follow give for each check | Read, and in task checks 2, 3 and 4 use the controls that the last table gives. A task check exists with the guide on only, and in one form (PRD FR-48; Contest Planner). The README's wording stays inside the checks | Loading; the three marks; Other data; Task 2: not run; running; answered; Task 3, raised; Task 3, the live reading; Task 4, the dashboard |

Rules for single tiles:

| Tile | Rule |
| --- | --- |
| Late sales orders (PRD FR-27) and the on-time share (PRD FR-24) | These are the two tiles whose definition the PRD wants shown. Each also carries one muted line of definition, always visible. |
| The on-time share | The tile lists all six suppliers, each with its on-time share and its two counts (owner), so it is taller than its neighbors. It is the same at every build step: it has no setting line and nowhere says "unreliable" (Contest Planner). Task check 1 lists the same six. |
| Revenue by basket | The tile shows the total, and its definition shows each basket. |
| Humidity | The tile shows the latest reading from the weather source with its source and its time, and the forecast peak with its time. It says "now" only for a live reading less than 3 hours old. A reading 3 hours old or older carries the "stale" pill, from build step 1 (PRD FR-30; AD-20). With no live reading the tile says so and shows the recorded sample's figure, labeled "recorded" (PRD FR-30). |

The words of four tiles, with the supplied dataset's figures (PRD FR-27; PRD-Add §1):

| Tile's name | Figure, with its unit words | Muted lines under it |
| --- | --- | --- |
| "Shippable stock" | "53,123 units" | The setting: "Minimum days: 21" |
| "Humidity". The PRD's "humidity now" is not the name, because the tile also holds an older or a recorded figure | "{value}%", followed by "now" where the rule for the humidity tile allows it | "Forecast peak: {value}%", then the label "Peak" over its date and time. Then the label "Weather source" over the date and time of the reading. The other states are under [State Patterns](#state-patterns) |
| "On-time share by supplier" | Six rows: "North Pole Confections 94.4% (287 of 304)"; "Golden Oven Bakery 63.7% (186 of 292)"; "Cocoa Ridge Chocolatiers 89.5% (247 of 276)"; "Harvest Hollow Nut Co. 92.7% (240 of 259)"; "Prairie Crunch Snacks 59.6% (159 of 267)"; "Ribbon & Box Packaging 97.4% (262 of 269)" (PRD-Add §1.2) | The definition line: "Delivered shipments only, against the requested delivery date." |
| "Late sales orders" | "94" | The definition line: "Not fully shipped, with a requested ship date before the as-of date." |

What each `task-check` holds. Guide steps 5 to 8 open the four checks, and the README and the checks draw their expected answers from one place (AD-21; see [For the architecture](#for-the-architecture), item 5):

| Step | Check | Its one line on what the contest task asks | What is compared | Also there |
| --- | --- | --- | --- | --- |
| 5 | Task check 1 | "The contest asks for each supplier's on-time share, as a KPI over a cube that brings in purchase orders and supplier shipments." | Each supplier's delivered count, on-time count and on-time share (PRD FR-24; PRD-Add §1.2) | Under the rows, the KPI's definition, shown without a tap |
| 6 | Task check 2 | "The contest asks for an API that returns the in-stock lot of a part that expires next, skipping expired stock and lots that expire too soon to ship." | The answer of the example call, for Candy Canes (PRD FR-25) | In this order under the line: the request in plain words; the call's address, as text to copy and never as a link, with "Copy the address"; one line that says that the address opened by itself in a browser is refused, with status 401, because the call needs the account, and that the README has the full command (PRD FR-25, FR-48; Contest Planner); on the online demo, the full command in the address's place, on the condition that the paragraph after the next table gives; "Run the example", which makes the real call and stays after it; the answer in plain words; the one row with its mark; "Show the full response". The full response is the one stated exception to PRD FR-3's "no internal identifiers" (owner) |
| 7 | Task check 3 | "The contest asks for humidity data taken in from a weather source, and an issue raised when humidity is high." | The storm warning raised from the recorded sample (PRD FR-26, FR-30), in three rows: "Humid period starts", "Humid period lasts" and "Highest forecast humidity". With build step `soft-goods` a fourth row gives the soft goods exposed: "Cookies and Candy exposed" (PRD FR-22) | Above the rows, the "recorded" pill and the sample's source line. Under them, the rule that raised the issue, with the settings' values, and the date and time it was raised. From build step 2a, the link to its row in "To do and watch". Below, the latest reading from the weather source with its time |
| 8 | Task check 4 | "The contest asks for the warehouse KPIs, each defined over a cube, and a dashboard over the same cubes." | The KPI figures the README states (PRD FR-27) | Under each row's mark, its "Definition" link (PRD FR-28). The definition of late sales orders is open on arrival (PRD FR-27). Under the rows, a link, which carries the dashboard's name, to the one IRIS BI dashboard whose figures agree with these KPIs (PRD FR-29) |

What the reader can do in a `task-check`:

| Check | The reader can |
| --- | --- |
| Task check 2 | "Copy the address" copies the call's address, and its label then reads "Copied". The address is text, not a link, so a tap on it opens nothing. On the online demo the button reads "Copy the command" and copies the full command. "Run the example" makes the real call and shows the answer in plain words. "Show the full response" opens what the API sent, in place, and then reads "Hide the full response". |
| Task check 3, from build step 2a | "See it in To do and watch". |
| Task check 4 | The dashboard's link opens a new browser tab. If the dashboard asks for a sign-in of its own, one line beside the link says which account to use; see [The task checks (S12 to S15) and the dashboard (S25)](#the-task-checks-s12-to-s15-and-the-dashboard-s25). |

Task check 2 on the online demo (PRD FR-48; Contest Planner). The shared account is public by design, so there the check shows the full command with that account, ready to copy, in place of the bare address. This rests on one condition, a test that has not been run yet: a call that carries a name and a password must hold a license unit for no more than a moment. If the test fails, the online demo shows the bare address and its line, as a local install does.

### The record, the settings and the feeds

| Component | Shows | The reader can, and what happens next | States |
| --- | --- | --- | --- |
| `view-entry` | A name: "Decision log", "Settings", "Dashboards", "Data feed health", in that order, under the heading "Other views". "Dashboards" adds the words "Opens in a new tab." If the dashboard has to ask for a sign-in of its own, the line about its account stands under the entry too, in the words task check 4 gives. | Tap: the view opens. "Dashboards" opens the named IRIS BI dashboard in a new browser tab instead, as its link in task check 4 does (PRD FR-29; Contest Planner). Present with the guide on or off | Other views ("Data feed health" absent before build step `health-view`). Own: default |
| `decision-log` | Its title; "Times are in your time zone ({zone}).", with the short name the clock times carry, as in "(EST)"; all the entries, newest first (PRD FR-23) | Read, open a pack list, open a settled decision. It loads again by itself when something has changed | Loading; Empty; Entries; After a reset |
| `log-entry` | What PRD FR-23 asks for: the date and time of the entry; "Data as of {date}"; the decision or job by its title; the option chosen; its effect as stated at the time, with its figures before and after; who decided and the channel; the result. The first two tables that follow give its parts and its words for each kind of entry | Follow one of its links. The first table that follows gives them | Entries; A failed action; Through the MCP server. Own: an approved decision; a confirmed job; a change in Settings |
| `pack-list` | Two groups, "Ship" and "Wait", each with its count of sales order lines and its revenue, then the lines in the order the approved option packs them, and "This is a plan. Stock on hand does not change." (PRD FR-15). A line shows eight fields (owner): whether it ships or waits, which its group says; the store; the basket; its quantity; the requested ship date; the units of the part it needs; its revenue; and its revenue per unit of the part. A pack list is kept with its `log-entry` (AD-13) | It opens in place under its `log-entry`. All its lines show | Pack list open; In-place content, loading or failed. Own: closed |
| `settings-panel` | The seven settings of PRD FR-33, each with its value and one line on the figures it affects. Six say "Set at install". The minimum days has a control with four values. The last two tables that follow give each row's words and the rules of the minimum days | Choose a value, then press "Change to {n} days". Choosing alone does nothing, and the press asks nothing (PRD FR-33; Contest Planner). Each setting's value is also shown beside the figures it affects (PRD FR-33) | Settings, values (fewer settings before build steps 3 and `soft-goods`); Settings: changing; changed; Settings, failed; Changes stopped. Own: loading |
| `health-view` | For the weather feed, under its plain name "Weather feed", what PRD FR-31 asks for, as labels over values: since when it counts, the attempts, the errors, and the errors by type. It counts since the latest reset, or since the install where there has been none, and says so (AD-20). It shows counts and no share | Read only. It loads again by itself when something has changed. With no error, or no attempt yet, one line says so, and no empty table shows. For Sam it comes down to the one "stale" pill beside the humidity figures (PRD FR-30). Anyone who taps "Data feed health" can read the rest | Health view (no attempt yet; no errors; with errors). Own: loading; absent before build step `health-view` |

The parts of a `log-entry`:

| Part | Detail |
| --- | --- |
| Who decided and the channel | One line: "By {who}. Channel: Sam's screen.", "By {who}. Channel: MCP server." or "By {who}. Channel: API." (PRD §3; AD-16) |
| The result | A pill: "Done" or "Not done". |
| "See the decision" | On a decision's entry. It opens the settled decision read-only, without its rows (owner; AD-9). The entry of a failed action has no such link: a failed decision opens from its row on the list. |
| "See the pack list" | On a "short today" entry. |

What a `log-entry` says for each kind of entry:

| Entry of | Title | In the place of the option chosen | Effect |
| --- | --- | --- | --- |
| An approved decision | The decision's title | The option's name | The option's effect, as stated at the time |
| A confirmed job | The job's title | What was confirmed: "Confirmed: 7 lots"; "Confirmed: 18 shipments" | The job's `result-notice`, without its lead word and without the sentence that names the job |
| A change in Settings | "Minimum days" | "Change to 14 days" | "Minimum days: 21 → 14. Shippable stock: 53,123 units → 70,248 units." |

What each row of the `settings-panel` says, in the PRD's order (PRD FR-33):

| Setting's name | Value, as shown | The line on what it affects |
| --- | --- | --- |
| "Minimum days" | "21 days" | "Shippable stock, the pack-first list, and every decision that depends on the minimum days" |
| "Soft goods categories" | "Cookies and Candy" | "The soft goods a storm warning counts" |
| "Humidity threshold" | "90% relative humidity" | "The hours that count as humid" |
| "Shortest humid period" | "12 hours in a row" | "How long a humid period must last" |
| "How far ahead a storm warning looks" | "48 hours" | "How soon a humid period must start to raise a storm warning" |
| "Large amount" | "$10,000.00" | "The amounts that ask first" |
| "On-time share below which a supplier is unreliable" | "75%" | "The suppliers that count as unreliable" |

A setting arrives with the build step that brings its figures, and its line is the same at every step: the unreliable share comes with build step 3, and the soft goods categories with `soft-goods`.

The minimum days in the `settings-panel`:

| Topic | Rule |
| --- | --- |
| The control | Four values: 21, 14, 7 and 0. The value 0 also carries the words, **fixed:** "pack until expiry" (PRD FR-13). Each value shows what it saves and the shelf life it leaves for stores, as the shipping rule decision shows them, under the labels "Saves" and "Shelf life left for stores". While the chosen value is the current one, the button is unavailable, with "Choose another value." beside it. |
| The four values | Under "Saves" and "Shelf life left for stores", the four values read: 21: "Nothing" and "17 days"; 14: "5,906 units, $31,661.00" and "10 days"; 7: "11,689 units, $61,855.00" and "3 days"; 0: "18,129 units, $96,135.00" and "None" (PRD-Add §2.4). The 17 days is PRD FR-13's own rule applied to 21: the minimum days less the 4 days of the longest delivery to a store. The PRD states the shelf life for the lower values only. [AMENDED 2026-12-08, owner answer U-134: the engine's figures as the screen shows them] |
| No question | The change asks nothing, whatever it moves, and it is logged (PRD FR-33; Contest Planner). It is also the way back from a relaxed shipping rule: a settled decision stands until a reset, and here Sam can return to 21 days at any time. |
| After the press | The `progress-line`, a `result-notice` and a new `log-entry` (PRD FR-23). |
| A change made elsewhere first | The press is refused with the one refusal message, and the panel shows the value as it now is (AD-10). |

## State Patterns

Every surface, and each state it can be in, with its wording. The first column of each table is the state's name. A `progress-line` shows for any wait longer than 1 second (PRD §5).

### The whole screen and the header (S2)

→ Mockups: [the header on the online demo](mockups/key-home.html), section 1, and [with the time the list starts fresh](mockups/key-decision.html), section 4; dark mode on [the first view](mockups/key-home.html), section 6, [an opened decision](mockups/key-decision.html), section 9, [a task check](mockups/key-task-checks.html), section 8, and [Settings](mockups/key-todo-settings.html), section 11.

| State | What the reader sees | Wording |
| --- | --- | --- |
| First load | The header at once, then the decision list within 3 seconds (PRD §5) | "Loading the decision list…" |
| First load failed | The header, and the failure notice. Never a raw error (PRD §5) | "OcuDocket could not load or do that."; "Try again" |
| Live | When something has changed, the open view is loaded again, in place (AD-14). This never moves focus or the scroll position, never closes what the reader has open, and waits while the large-amount step is open (Contest Planner). A figure that the reader's own action moved carries [the changed-figure highlight](#the-changed-figure-highlight). A change made elsewhere is not marked and raises no message | |
| OcuDocket cannot be reached | After two checks in a row get no answer: the failure notice, above the main column. The last figures stay, and the screen keeps checking. When an answer comes, the notice goes. On a local install this is also what the reader sees for the seconds a reset takes (PRD FR-34) | The failure notice |
| A reset under an open screen | When OcuDocket answers again, the tab is on the same view, loaded again, and the `banner` says once what happened (PRD FR-37; AD-14). On the demo it is signed in as before (it signs in again by itself); on a local install a restore ends the old tokens, so the sign-in shows first ("Your session ended. Sign in again. Nothing was changed.") and the same view opens after it (AD-16) [AMENDED 2026-12-02, Story 1.8, unattended ruling U-22: a restore ends the old tokens (addendum E-114)]. An action that was running is dropped whole (AD-12): its press got no answer, so the failure notice pointed to the decision log, which is now empty | See the banner table |
| An address that no longer leads anywhere | A reload, Back or a saved address can point at a decision that is settled, a decision that has left the list, a view a reset emptied, a task check while the guide is hidden, or a view whose build step is absent. A settled decision opens read-only. Anything else opens the home view with a `banner` | See the banner table |
| A feature that is not built yet | Nothing: no control, no message, no empty space, no disabled control (PRD §9; AD-14) | |
| The as-of date | **Fixed** (PRD FR-1). It is text, with no control. An install set to a later date shows that date and no note about it: the README carries the note (PRD FR-1) | "Data as of Friday, December 11, 2026" |
| The next reset (online demo) | The line that `demo-reset-info` gives. The list starts fresh 10 minutes after the last change, and no later than 30 minutes after the first. Until a change is made, nothing is due. A press whose action failed is a change, and a refused press is not (PRD FR-37; owner) | "List starts fresh" over "10:19 AM EST"; "List starts fresh" over "Not due" [AMENDED 2026-12-16, owner decision epic-30-demo-reset: 5 -> 10 minutes; Story 30.2] |
| Narrower than 1024 pixels | The page wraps and hides nothing. One line above the decision count | "This screen is designed for a tablet on its side or a laptop. In a narrower window it wraps." |
| Color mode | Every state exists in light and in dark. The screen follows the device, and has no control for it (owner; Contest Planner) | |

### The banner slot (S3)

One banner shows at a time, and each is one line long at 1024 pixels wide (Contest Planner). A lower number wins. The first view rule is measured on a fresh list, with a one-line banner showing: the notice of order 2, which is the banner a fresh list carries. The failure notice is not a banner and is exempt, because a failure is not the first view. A row marked "Failed" is exempt for the same reason (Contest Planner).

→ Mockups: [the banner after a reset](mockups/key-todo-settings.html), section 9.

| Order | Message | When | "Close" |
| --- | --- | --- | --- |
| 1 | The lead word "Changes stopped.", as a field of its own, then: "An action could not be completed or put back. A reset starts changes again." On an install with no saved copy (IPM), the sentence is "An action could not be completed or put back. Install again on a clean instance." [AMENDED 2026-12-16, lead (DW-768): the shipped texts of Stories 30.7, 30.8, 30.10 and 30.14] | Changes are stopped: an action failed and could not be put back, so OcuDocket accepts no further change until a reset (AD-11). The banner shows on every install for as long as that holds, in the warning tone (`banner-warning` in `DESIGN.md`). While it shows, no Approve and no Confirm show, and Settings cannot be changed | No |
| 2 | "The list has started fresh. Earlier decisions and the decision log are cleared." | This tab had the screen open before a reset and sees it again after one. It shows once, however many resets lie between, and never in a tab that opens the screen for the first time. On the online demo and on a local install alike (PRD FR-34, FR-37; AD-14). It has no "Close", and it goes away by itself at the reader's next change (Contest Planner) | No |
| 3 | "That page is not available now. This is the decision list." | An address that no longer leads anywhere | Yes |

Nothing warns before the list starts fresh, and no banner tells of a change made elsewhere: such a change appears in place (owner; Contest Planner).

### The guide strip (S4)

Every state of the guide strip is under [The Guide](#the-guide): the steps, the other states of the "Next" line, the finish state and the switch that hides the guide.

### The decision count and the decision list (S5, S6)

→ Mockups: [fresh, full plan](mockups/key-home.html), section 1; [fresh, must-ship](mockups/key-home.html), section 3; [after an Approve](mockups/key-decision.html), section 4.

| State | What the reader sees | Wording |
| --- | --- | --- |
| Fresh, full plan | The count; "Today" with one decision; "This week" with four (PRD FR-4) | **Fixed:** "5 decisions" (PRD UJ-1) |
| Fresh, must-ship | The count; "Today" with one line; "This week" with two decisions (PRD FR-4). The line leads the reader to them (PRD-Add §7) | "2 decisions"; "Nothing is due today. 2 decisions are due this week." |
| Nothing due today | "Today" stays, with one line. When nothing is due this week either, the second sentence is left out | "Nothing is due today. {n} decisions are due this week." |
| After an Approve | The `result-notice`; the row is gone; the count is one lower and marked "Changed"; the figures the action moved are new (PRD FR-8) | "Done. {what was chosen}. {figure}: {before} → {after}. {n} decisions left." |
| A failed decision | It stays in its place on the list until a reset, with the "Failed" pill before its title. It opens without its rows and without Approve, and it is not counted (PRD FR-10; owner; AD-27) | "Failed" |
| No decision left, local install | The count, and one message. There is no reset button on a local install. The message points to the README and promises no command, because an install through the package manager into an instance that OcuDocket did not start has no reset (PRD FR-34, FR-35). With the guide hidden the last sentence is left out | "No decisions"; "No decision is left. Everything on the list has been decided. The README says how to reset." |
| No decision left, online demo | The count, and one message. The time is in the header (PRD FR-37) | "No decisions"; "No decision is left. Everything on the list has been decided. The list starts fresh by itself, at the time shown at the top of this screen." |

### An opened decision (S11) and the large-amount step (S24)

→ Mockups: [the decision opened](mockups/key-decision.html), section 1; [the large-amount step](mockups/key-decision.html), section 2; [the progress line where Approve was](mockups/key-decision.html), section 3; [the home view after Approve](mockups/key-decision.html), section 4; [a settled decision, read-only](mockups/key-decision.html), section 7.

| State | What the reader sees | Wording |
| --- | --- | --- |
| Loading | The `back-link` and the title at once | "Loading the decision…" |
| Open | The recommended option selected, with Approve in it | "Approve" |
| Risky action: a large amount | After Approve, the `large-amount-step` (PRD FR-9). On the guide's route it is part of the first Approve | "Amounts of $10,000.00 or more ask first."; "Go back"; "Agree to cancel 172 lines worth $343,457.50" [AMENDED 2026-12-16, Story 30.18, newcomer finding B2] |
| Went back | The step closes. Nothing changed and nothing was logged (PRD FR-9) | |
| In progress | The `progress-line` where Approve was (PRD FR-10) | "Canceling 172 purchase order lines…" For a leave-as-is choice: "Recording your choice…" |
| In progress, 10 seconds | The line changes once, and not again (Contest Planner) | "Still working. This can take up to a minute." [AMENDED 2026-12-16, Story 30.18, newcomer finding B7] |
| Done | The home view, with the `result-notice`, the count marked "Changed", and any KPI figure the action moved highlighted. The value on order for covered parts has no tile: it shows in this notice and in the `log-entry`, each with the figure before and after (PRD FR-14; AD-4) | "Done. You canceled 172 purchase order lines. Value on order for covered parts: $415,894.50 → $72,437.00. 4 decisions left." |
| Done, leave as is | The same, with nothing changed in the data. The choice is on record (PRD FR-5) [AMENDED 2026-12-11, Epic 23 decision sheet, DW-604, unattended ruling (veto U-199): a leave-as-is option whose plan keeps a record or marks something, as short today's oldest first records its pack list and marks the late shipment chased (FR-15, U-195), still leads with "Recorded."; the next sentences say what it recorded and marked] [AMENDED 2026-12-12, Story 32.5, DW-607: a leave-as-is choice whose decision is gone, or whose plan cannot be worked, fails like any option and shows the "Failed" state] | "Recorded. You kept the 3-week rule. Nothing was changed. 4 decisions left." |
| Done, short today | The notice names the option, and carries both links, the decision log first (PRD FR-8, FR-15) | "Done. You chose to pack first the orders that earn the most per unit of Candy Canes (12 ct). The pack list is recorded: 131 lines ship, 8 wait. 1 overdue shipment is marked as chased. 4 decisions left." [AMENDED 2026-12-12, Story 32.3, U-208/U-206] [AMENDED 2026-12-16, Story 30.18, newcomer finding A6] |
| Done, the cautious order | After the cautious option of "order short parts" the decision is settled, and it does not return before a reset. The notice names the option and states the shortfall that remains (PRD FR-8, FR-12; owner) | "Done. You ordered what is needed through {date}. The remaining shortfall is {amount}. {figure}: {before} → {after}. {n} decisions left." [AMENDED 2026-12-11, Story 24.2, runner ruling (veto U-202): the remaining-shortfall sentence comes before the effect line, which the shared notice renders (AD-15, AD-28); same sentences; {amount} is in units] |
| Failed | A decision can fail in two ways: the action failed after an Approve, or the product did not make the decision's issue ready (AD-7, AD-9). Either way it stays on the list until a reset, marked "Failed", and opens without its rows and without Approve, with one sentence under its title that says which of the two it was (PRD FR-10; owner; AD-27). After the reader's own Approve the failure notice shows where Approve was, and the decision log records the failure | "Failed"; "This decision failed when it was approved. It cannot be approved again before the next reset."; "This decision could not be made ready. It cannot be approved before the next reset." |
| No answer | The screen does not claim an outcome it does not know. The failure notice shows where the button was, and points to the decision log; a press answered `no-outcome` shows the not-known-yet notice instead, then the true result once the item settles [AMENDED 2026-12-16, lead (DW-768): the shipped texts of Stories 30.7, 30.8, 30.10 and 30.14]. This holds for Approve, Confirm and a Settings change alike (Contest Planner) | "OcuDocket could not load or do that. The decision log shows whether your action was applied."; "Open the decision log"; "Try again" |
| Conflict: refused | The decision was no longer as the reader saw it when the press arrived: approved elsewhere first, gone from the list, failed, or with an amount that no longer held (PRD FR-11; AD-9, AD-10). The home view shows, loaded again, with the one refusal message | "Not applied. Something changed before your press arrived, so your press changed nothing. This screen is up to date now." |
| Changed elsewhere while open | At the next check the view is loaded again in place, with no message (Contest Planner). A decision approved elsewhere then shows as read-only, and one that failed shows as failed. One that has left the list gives way to the home view, with the banner for an address that no longer leads anywhere | |
| Changes stopped | While the banner for it shows, the decision opens and reads as before, and no option holds Approve (AD-11). Nothing stands in Approve's place: the banner says why | See the banner table |
| Read-only | Opened from its `log-entry`: the stored copy, without its rows; no Approve; the chosen option marked; and at the top one line, with the date and time of the approval under its label (owner; AD-9) | "Chosen"; "Approved by {who}: {option name}."; "Approved", then the date and time |

### "To do and watch" (S7, S21)

→ Mockups: ["To do and watch" on a fresh install](mockups/key-todo-settings.html), section 1; [a job opened](mockups/key-todo-settings.html), section 2; [its large-amount step](mockups/key-todo-settings.html), section 3; [the job in progress, done, and as it then stands](mockups/key-todo-settings.html), section 4; [a refused Confirm](mockups/key-todo-settings.html), section 5.

| State | What the reader sees | Wording |
| --- | --- | --- |
| Fresh | Full plan: two jobs, the pack-first list and the storm warning. Must-ship: one job, the pack-first list and the storm warning from the recorded sample (PRD FR-18). The figures of each row (PRD-Add §1.1, §1.2, §3) | "7 lots · 3,325 units · $19,302.50"; "5 lots · 4,457 units · $28,178.00"; "18 shipments · 9,507 units · $50,882.50" |
| Left out by rule | The row's sentence, and in the opened list the pill on the lot that is left out. The job lists 8 lots (5,091 units, $24,600.50). Its figures, its total line and its amount state what Confirm removes: those 8 less the packaging lot (1,766 units, $5,298.00), which is 7 lots, 3,325 units, $19,302.50 (PRD FR-19) | "1 packaging lot is left out."; "Left out" |
| Risky action | A job with a large amount opens the `large-amount-step` (PRD FR-9) | "Agree to remove $19,302.50" |
| In progress | The `progress-line` in the row | "Removing 7 lots…"; "Marking 18 shipments as chased…" |
| Done | A `result-notice` in the row, or in the place the row had where the job has left the strip with its Confirm. It names the job, so it reads the same with no row around it (PRD FR-8). The job's figures and the KPI figures it moved are new, and those KPI figures are marked "Changed" | "Done. You confirmed "Remove expired stock". Expired stock: 5,091 units → 1,766 units."; "Done. You confirmed "Chase overdue shipments". 18 shipments are marked as chased." |
| Confirmed | After its Confirm a job whose condition still holds stays in the strip, with the pill and no Confirm, until a reset or until its condition no longer holds (AD-19, AD-27). "Remove expired stock" stays while the lot of packaging is left. "Chase overdue shipments" leaves the strip with its Confirm, so it never shows this state (PRD FR-21) | "confirmed" |
| The pack-first list | The "List" pill, the title, the figures, the `figure-link`, and one sentence on how many of its units this week's need is expected to use. It has no Confirm, and no state but closed and open (PRD FR-20; Contest Planner). With no lot to pack first, its figures read "0 lots", the row stays, and the sentence on this week's need does not show | "List"; "Pack these lots first this week"; "5 lots · 4,457 units · $28,178.00"; "This week's need is expected to use 308 of these units."; "See the lots" |
| Failed | The Confirm failed, or the product did not make the job's issue ready. The job stays in the strip until a reset, with the "Failed" pill where Confirm was and one sentence in the row, and it does not open (PRD FR-10; AD-19, AD-27). After the reader's own Confirm the failure notice shows in the row. A warning whose issue was not made ready stays in the strip too, until a reset. It keeps its line, its start, its source and its assumption note, and carries the "Failed" pill under its other pills and one sentence under its title | "Failed"; "This job failed when it was confirmed. It cannot be confirmed again before the next reset."; "This job could not be made ready. It cannot be confirmed before the next reset."; "This warning could not be made ready." |
| Conflict | The job was no longer open when the press arrived: confirmed elsewhere first, or gone. The one refusal message shows in the row, and under it the row as it now stands. Where the job has left the strip, the message stands in the place the row had | The refusal message |
| Changes stopped | While the banner for it shows, no job has Confirm. The rows open and read as before (AD-11) | See the banner table |
| Storm warning, live; recorded | The "Warning" pill, and for the recorded sample the "recorded" pill too; the line, which carries the word "humidity" (Contest Planner); the start of the humid period, as a time under its label; with build step `soft-goods`, the sentence whose figure is the shippable stock of soft goods on the as-of date, and one line by category; the source, with its time under its label; the assumption note (PRD FR-22, FR-30; PRD-Add §1.4) | "Storm warning: high humidity for {n} hours, up to {value}%."; "Starts", then the date and time; "16,823 units of Cookies and Candy worth $91,446.00 are exposed."; "Cookies: 12,783 units, $67,451.00. Candy: 4,040 units, $23,995.00."; "Weather source", then the date and time; "Recorded sample", and "Recorded", then the date and time; "Assumption note: The forecast is for outdoor air. The data has no reading from inside the warehouse." |
| The weather source cannot be reached | "To do and watch" is unchanged. Humidity figures keep the last good reading with its source and its time (PRD FR-30). When the reading is 3 hours old or older, the pill, from build step 1 (PRD FR-30; AD-20) | **Fixed:** "stale" |
| No humid period | No live warning row, and nothing stands in for it. The warning from the recorded sample stays (AD-19) | |

### Warehouse KPIs (S8, S22), the four tasks (S9) and Other views (S10)

→ Mockups: [the tiles, the four ways in and Other views](mockups/key-home.html), section 2; [a tile after an action, marked "Changed"](mockups/key-decision.html), section 5.

| State | What the reader sees | Wording |
| --- | --- | --- |
| Humidity, live | A live reading less than 3 hours old: the reading, the forecast peak with its time, and the source with the reading's time | "{value}%", "now"; "Forecast peak: {value}%"; "Peak", then the date and time; "Weather source", then the date and time |
| Humidity, a reading 3 hours old or older | No "now". The reading with its source and its time, and the "stale" pill, from build step 1 (PRD FR-30; AD-20) | "Last reading: {value}%"; "Weather source", then the date and time; "stale" |
| Humidity, no live reading yet | A line, and the recorded sample's figure with the "recorded" pill | "The weather source has not answered yet."; "Recorded sample: {value}%"; "Recorded", then the date and time |
| Definition open | Three lines, in place | "What is counted"; "Against which date"; "What is left out" |
| The four tasks | With the guide on: the heading and the four ways in. With the guide hidden: nothing, and no empty space (Contest Planner) | "The four tasks"; "Supplier performance KPI"; "Next-expiring lot API"; "Humidity alerts"; "Warehouse dashboard" |
| Other views | The heading, and under it "Dashboards" from build step 1; "Decision log" and "Settings" with 2a; "Data feed health" with `health-view` | "Other views"; "Decision log"; "Settings"; "Dashboards"; "Opens in a new tab."; "Data feed health" |
| A view cannot load | The failure notice, in the view. The same holds for a part of the home view, such as the KPI tiles | The failure notice |

[AMENDED 2026-12-06, owner answer U-93, Story 7.11: in the three humidity rows of the table above, the time field reads "Weather data from", then the date and time, in place of "Weather source" and "Recorded".]

### The task checks (S12 to S15) and the dashboard (S25)

→ Mockups: [task check 1](mockups/key-task-checks.html), section 1; [task check 2 before the run](mockups/key-task-checks.html), section 2, and [after it, with the full response](mockups/key-task-checks.html), section 3; [task check 3](mockups/key-task-checks.html), section 5; [task check 4, with two rows that an action has changed](mockups/key-task-checks.html), section 4.

The checks compare the figure on the screen with the README's expected answer, and with nothing else (PRD FR-48; Contest Planner). They show with the guide on only, and in one form. Each row shows what is checked, the README's answer and the figure now, and then one mark, as a `status-pill` and a sentence. The server works the mark (AD-4):

| Mark | When | Sentence |
| --- | --- | --- |
| "Matches the README" | The figure equals the README's answer | "This figure is the README's." |
| "Changed since the last reset" | The figure differs, and an action has been applied since the list was last fresh | "A decision, a job or a change in Settings has changed the data since the list was last fresh. The README's answer is for a fresh list." |
| "Differs from the README" | The figure differs, and no action has been applied since the list was last fresh | "Nothing has changed the data, and this figure is not the README's." |

The sentence under "Changed since the last reset" must not read as a mismatch (Contest Planner): it gives the reason and names no fault. A task counts as matching when none of its rows reads "Differs from the README", so a "Changed" row still counts.

The other states of a task check:

| State | What the reader sees | Wording |
| --- | --- | --- |
| Loading | | "Loading the check…" |
| Other data | On any data but the supplied dataset on the default as-of date, one line replaces all marks, and nothing is compared (PRD FR-48; AD-21) | "The README's answers are for the supplied dataset as of Friday, December 11, 2026. This screen is on other data, so nothing is compared." |
| Task 2: not run; running; answered | The request in plain words, the address with its line, or on the online demo the full command with its line, and the buttons; then the answer in plain words. When no lot qualifies, the answer is the API's own sentence, in the same place (PRD FR-25; Contest Planner). A call that fails shows the failure notice, and the button stays | "The example asks for the next-expiring lot of Candy Canes (12 ct). It gives no minimum days, so the call uses 21, as the contest states the rule."; "Copy the address"; "Opened by itself in a browser, this address is refused with status 401, because the call needs the account. The README has the full command."; on the online demo, "Copy the command" and "This is the full command, with the demo's shared account. Opened by itself in a browser, the address is refused with status 401, because the call needs the account."; "Run the example"; "Calling the next-expiring-lot API…"; "Lot of 10 units, expires {date}. As-of date used: Friday, December 11, 2026. Minimum days used: 21."; "No lot qualifies. Skipped: {n} expired, {n} too soon to ship, {n} empty." |
| Task 3, raised | The storm warning from the recorded sample is there as soon as the install has ended, because the install waits for it (AD-7). The check shows it, the rule that raised it, and the date and time it was raised. Before build step `soft-goods`: its humidity figures and no soft goods figure (PRD FR-26). From build step 2a: the link to its row | "Raised by the rule: {value}% or more for {n} hours in a row."; "Raised", then the date and time; "See it in To do and watch" |
| Task 3, the live reading | Under the storm warning: the latest reading with its source and its time, or a line | "The weather source has not answered yet. The check above does not need it."; "The live forecast has no humid period in the next 48 hours: no 12 hours in a row at 90% or more." [AMENDED 2026-12-16, Story 30.18, newcomer finding A1] |
| Task 4, the dashboard | A link named for the one dashboard, with one sentence on what it is (PRD FR-29). It opens in a new tab under the account that is signed in. One more line shows only if the dashboard has to ask for a sign-in of its own, which a test settles when the skeleton is built (AD-16). It then stands under the "Dashboards" entry in Other views too. On the online demo that line also gives the shared account's password | "Open the dashboard "{name}""; "The dashboard shows these figures as charts. This screen checks them against the README."; only in that case: "It may ask you to sign in. Use the account {name}."; on the online demo, "It may ask you to sign in. Use the account {name} with the password {password}." [AMENDED 2026-12-16, Story 30.18, newcomer finding A2] |

The screen has no state for a dashboard that cannot be opened, and does not check before the press. On the online demo, when no license unit is free for a dashboard, a page of the proxy's says to try again in a minute (PRD FR-38; AD-24); see [Online Demo and Local Install](#online-demo-and-local-install).

### The decision log (S16) and the pack list (S23)

→ Mockups: [the decision log](mockups/key-decision.html), section 6; [the entry of a failed action](mockups/key-decision.html), section 6b; [the entry of a Settings change](mockups/key-todo-settings.html), section 7c.

| State | What the reader sees | Wording |
| --- | --- | --- |
| Loading | | "Loading the decision log…" |
| Empty | One message | "Nothing is on record yet. Each decision you approve and each job you confirm is listed here with its date and time." |
| Entries | Newest first, all of them. On the online demo who decided is **fixed:** "Demo visitor" (PRD FR-23), on every visitor's entries, because all visitors share one account (owner) | "By Demo visitor. Channel: Sam's screen." |
| A failed action | The pill and a line (PRD FR-23). The decision or the job it belongs to stays where it was, marked "Failed". Where the action could not be put back either, the line says so, and does not say that nothing was changed (AD-11) | "Not done"; "The action failed. Nothing was changed."; "The action failed and could not be put back." |
| Through the MCP server | Who decided is the account in the MCP server's configuration, and the channel is in words (PRD FR-23). A call that names no channel is logged the same way, as "API" (AD-16) | "By {account}. Channel: MCP server."; "By {account}. Channel: API." |
| After a reset | Empty again (PRD FR-34) | |
| Pack list open | The two groups, in place, with all their lines, each line with its fields under these column labels (PRD FR-15; owner) | "Ship: 131 lines"; "Wait: 8 lines"; "Store"; "Basket"; "Quantity"; "Requested ship date"; "Candy Canes (12 ct) needed"; "Revenue"; "Revenue per unit of Candy Canes (12 ct)"; "This is a plan. Stock on hand does not change." [AMENDED 2026-12-12, Story 32.3, U-208/U-206] |

### Settings (S17) and the health view (S18)

→ Mockups: [Settings](mockups/key-todo-settings.html), section 6; [the change of the minimum days: its notice and its entry](mockups/key-todo-settings.html), section 7; [Data feed health](mockups/key-todo-settings.html), section 8.

| State | What the reader sees | Wording |
| --- | --- | --- |
| Settings, values | Seven rows in the full plan. Each setting appears with the build step that brings its figures (PRD FR-33) | "Set at install" |
| Settings: changing; changed | The press asks nothing (Contest Planner). The `progress-line`; then a `result-notice`, a new `log-entry` and the KPI figures the change moved highlighted (PRD FR-13, FR-23, FR-33) | "Changing the minimum days to 14…"; "Done. Minimum days: 21 → 14. Shippable stock: 53,123 units → 70,248 units." |
| Settings, failed | The failure notice, in the panel. The value stays as it was | The failure notice |
| Changes stopped | While the banner for it shows, the minimum days shows its value as the other settings do, with no control and no button (AD-11) | See the banner table |
| Health view | One block, "Weather feed", as labels over values (PRD FR-31; AD-20): since when it counts; the attempts; the errors; then each type of error that has any. With no attempt yet, or with no error, one line takes the place of the types, and no empty table shows | Labels: "Counting since", then the date and time; "Attempts"; "Errors"; then "No answer", "Connection refused" and "Answer that could not be read". Values: counts. Lines: "No attempt has been made yet."; "No attempt has failed." |

### The sign-in (S1) and in-place content (S20)

→ Mockups: [the sign-in on the online demo](mockups/key-home.html), section 8.

| State | What the reader sees | Wording |
| --- | --- | --- |
| Sign-in, empty | Two fields and the button | "Sign in to OcuDocket"; "Name"; "Password"; "Sign in"; on a local install, "Use the account from the README." |
| Sign-in: checking; wrong name or password; no answer | The `progress-line`; a message under the fields; or the failure notice. On the online demo the message is its first sentence alone | "Signing in…"; "That name or password is not right. Check the account in the README and try again."; the failure notice |
| The session ended (local install) | The sign-in, with a message (PRD FR-3; owner). The last sentence is left out when an action was running, because its outcome is then not known. On the online demo the screen signs in again by itself, and this state does not show (AD-16) | "Your session ended. Sign in again. Nothing was changed." |
| Signed out | The sign-in, with a message (PRD FR-3; owner) | "You signed out." |
| Sign-in, online demo | Above the fields, the one button and its line (PRD FR-36; owner). It is the one `button-primary` here, and "Sign in" under the fields is a `button-secondary`. A press signs this tab in with the shared account, whose name in the decision log is "Demo visitor". The line about the README's account does not show | **Fixed:** "Enter the demo"; "This is the shared online demo. One button signs you in as "Demo visitor"." |
| In-place content, loading or failed | The rows behind a main number, a KPI definition and a pack list alike | "Loading…"; the failure notice |

## Interaction Primitives

| Primitive | Rule |
| --- | --- |
| Tap or click | One tap does one thing. Every control is at least 44 pixels in each direction (PRD §5). A link that stands alone ("See the decision", the dashboard's link, "Definition", a `figure-link`) has a touch target at least 44 pixels high. A link inside a sentence is exempt, and keeps the height of its line of text (owner). |
| Opening is safe | Opening a decision, a job, the rows behind a main number or a view never changes data. Data changes only on Approve, Confirm, the agree button and "Change to {n} days". |
| Select, then act | Selecting an option changes nothing by itself. |
| A row is one target | A `decision-row` is one target from edge to edge. Where a row holds a link or a button of its own, as a `job-row` does, each is a separate target of full size. |
| In place | Content opens under the control that opened it and stays until that control closes it. Several can be open at once. |
| One overlay | The `large-amount-step`, a native dialog, is the only thing that sits over the screen. Nothing opens over it, and it never opens by itself. |
| Ways back | Out of a view: the three ways that [How the one screen is organized](#how-the-one-screen-is-organized) gives. Out of the overlay: "Go back", or the Escape key. Every view has an address of its own, so Back and a reload work. |
| Server actions | The button gives way to a `progress-line` within 1 second (PRD FR-10) and cannot be pressed twice. The result appears in place. |
| Live updates | A change from elsewhere appears in place: the open view is loaded again. This never moves focus, never moves the scroll position, never closes what the reader has open, and waits while the large-amount step is open (Contest Planner). |
| What moves | Two things: the mark of the `progress-line`, and the fade of [the changed-figure highlight](#the-changed-figure-highlight) (owner). With reduced motion the mark stands still, and the highlight has no fill and no fade. |
| What can be pressed | Teal means action (owner): `{colors.action}` and `{colors.action-ink}` mark what can be pressed and what is being done. Two things that cannot be pressed also take teal, because they say where to act: the current `guide-step` and the "Next step" marker. Every link is underlined. |
| Pointer and hover | Hover changes only the look of a control. Nothing appears on hover that touch cannot reach. |
| Gestures and scrolling | Nothing needs a swipe, a long press, a drag, a pinch or a double tap. The page scrolls as one, and no region scrolls inside another. |

Keys:

| Key | What it does |
| --- | --- |
| Tab, Shift+Tab | Move through the controls in reading order: header, banner, guide strip, main column. The first stop is a link, "Skip to the decision list". |
| Enter, Space | Press the focused control. Open the focused `decision-row`. |
| Arrow keys | Move the selection among the options of an opened decision, as in any group of radio buttons. The group is one Tab stop, and Approve is the next. |
| Escape | Leave the large-amount step, as "Go back" does. Nothing else. |

Never, anywhere on Sam's screen:

- Information that exists only in a message that leaves on a timer.
- A second overlay.
- "Are you sure?" on an amount below the large amount (PRD-Add §5.3).
- A disabled control that stands for a feature not yet built.
- A control that appears only on hover.
- Progress that pretends to measure; celebration effects; sounds.
- A view that changes by itself. The three exceptions: the return to the home view after the reader's own Approve or after a refusal, a view whose content is no longer there, and a session that ends on a local install.
- A reason, a number or an assumption note cut short or hidden to save space or time (PRD SM-C2).
- A chart. Sam's screen shows figures and their definitions; charts are in the IRIS BI dashboard.

## Accessibility Floor

Behavior only. Contrast pairs and sizes are in `DESIGN.md`. This is a floor for this release, not a full audit: the PRD's three targets (PRD §5) and the rules that follow.

| Area | Rule |
| --- | --- |
| The PRD's targets | Sentences and figures at least 18 pixels (owner), touch targets at least 44 pixels except a link inside a sentence (owner), text contrast at WCAG 2.1 AA (PRD §5). They hold in both color modes. |
| Keyboard | Every control is a native control (AD-18; Contest Planner), so every action can be reached and done by keyboard alone, in reading order. Nothing traps focus except the large-amount step, a native dialog, which holds it until it closes. |
| Focus | A focus ring is always visible, on every control, in both modes (`{colors.focus}`). |
| Color | Never the only signal. "Today" has its word and a clock mark as well as `{colors.orange}`. Every state has a word; a changed figure has "Changed" as well as its fade. Links are underlined. A selected option has a mark as well as its border. |
| Names | A control is named by its visible words. The home link, whose content is the mark and the wordmark, is named "OcuDocket, home". The arrow in a before-and-after pair is read "from … to …". |
| Structure | Landmarks for the header, the guide strip (named "Guide") and the main column. One title for each view, then headings in order. `figure-rows` are real tables with header cells. The options are a group of radio buttons. The guide's steps are ordered lists, and each step has its state in words. An assumption note stands directly beside the line it affects, so a screen reader reads them together. |
| Announcements | A `result-notice` is announced, the failure notice included (Contest Planner). Nothing that is announced takes focus. |
| Text size | Sizes are set in rem and follow the browser's text size, and text can be set to 200% with no loss of content or function. Every fixed height in `DESIGN.md` is then a minimum. Rows wrap, and nothing is cut. Text at 200% is checked by hand, on one view (Contest Planner). |
| Reduced motion | The `progress-line`'s mark is still, and "Changed" shows with no fill and no fade. No state depends on movement. |
| Time | No step has a time limit. On the online demo the list starts fresh by itself: once a change has made it due, its time is in the header, and the guide's progress outlasts it. |
| Orientation and language | Orientation is never locked. Marked as English. |

### Where focus goes

| Event | Focus goes to |
| --- | --- |
| A view opens | The view's title (Contest Planner) |
| The large-amount step opens, and closes | Where a native dialog puts it: into the step when it opens, and back to the button that opened it when it closes |
| Anything else: the first load, a good sign-in, a way back, an action that ends, rows that open in place, a banner, a figure that changes | The screen does not move it. It stays where the browser leaves it. After the first load that is the top of the page, so a screen reader reads the header, with the as-of date, and the guide's introduction line first, and the first Tab stop is the link "Skip to the decision list" (owner) |

## Responsive & Platform

| Window | Behavior |
| --- | --- |
| 1024 by 768 pixels, tablet on its side. The reference | Without scrolling, the reader sees the as-of date, the number of open decisions, and the first decision as one row with its deadline, its money at risk and its recommended option (PRD FR-3; owner). This holds with the guide strip on (record mock, section 3). It is measured on a fresh list, with a one-line `banner` showing: the notice that the list has started fresh. The automated first-view test runs on a fresh list twice, with no banner and with that notice (Contest Planner). In the must-ship state the "Today" line and the first row of "This week" take that place. "To do and watch" sits below the decision list, not beside it (owner). The failure notice and a row marked "Failed" are exempt from this rule: neither is a first-view state (Contest Planner). |
| Wider than 1024 pixels, a laptop | The same layout, centered, with a maximum content width that `DESIGN.md` sets. Nothing rearranges into more columns. |
| Narrower than 1024 pixels | Not designed: there is one layout (Contest Planner). The page wraps and hides nothing, and one line says what the screen is designed for. A tablet held upright and a phone both fall here. The phone layout is build step 7 (PRD §9). |

Platform:

| Platform topic | Rule |
| --- | --- |
| Browsers | Current Safari, Chrome, Edge and Firefox (PRD §5). |
| Input | Touch first. A pointer and a keyboard do everything touch does. |
| Rotation and reload | Turning the tablet keeps the open view and the reader's place. A reload returns to the same view, still signed in, and keeps the guide's progress. |
| More than one tab or session | Each loads again by itself when something has changed. Each tab has its own sign-in (AD-16). A sign-in takes no license unit; a dashboard session takes one (PRD §5; AD-16). |
| Print | Not designed. The printable Monday briefing is build step 7. |

## Online Demo and Local Install

The same screen, with these differences (PRD FR-36 to FR-38; owner). An install from the IPM package behaves as a local install, with one exception: on an instance that OcuDocket did not start there is no reset (PRD FR-35). The guide is on by default on all of them (owner).

| Topic | Online demo | Local install |
| --- | --- | --- |
| Sign-in | The `sign-in`, with one more button, **fixed:** "Enter the demo", which signs the tab in with a shared account (PRD FR-36; owner) | One account, made by the install and stated in the README (PRD FR-3). The `sign-in` comes first, and carries no guide |
| Who decided, in the decision log | **Fixed:** "Demo visitor" (PRD FR-23), on every visitor's entries | The signed-in account's full name, or its name where it has none (AD-16) |
| The line about a fresh list, in the header | "List starts fresh", with the time once a change has made one due: 10 minutes after the last change, and no later than 30 minutes after the first. Until then, "Not due" (PRD FR-37; owner) | Not shown: nothing is ever due. On a Docker install a reset is one command (PRD FR-34) [AMENDED 2026-12-16, owner decision epic-30-demo-reset: 5 -> 10 minutes; Story 30.2] |
| When the list has started fresh under an open screen | The `banner`, once. The tab stays signed in and on its view, and the guide stays on its step | The same, after a reset |
| While the instance restarts | For a tab that loads or reloads then: the proxy's "starting fresh" page, in place of Sam's screen. For a screen that is open: the failure notice, until OcuDocket answers | The failure notice, with "Try again", for the seconds a reset takes (PRD FR-34) |
| No decision left | The message, which points to the time in the header. A settled decision still opens read-only from its `log-entry` (owner) | The message, which points to the README. No reset button |
| A change made elsewhere | It appears in place, with no banner and no mark (Contest Planner) | The same |
| Changes stopped | The `banner`, with no Approve and no Confirm. A press whose action failed counts as a change, so a fresh start is already due: the list starts fresh by itself, at the time in the header, and this state clears with it (PRD FR-37; AD-11, AD-12; Contest Planner) | The same `banner`. Nothing ends it but a reset, and the README says how to reset |
| A session that ends | The screen signs in again by itself (AD-16) | Returns to the `sign-in` with a message |
| Signing out | "Sign out" in the header. The `sign-in` returns, with its one button | "Sign out" in the header (PRD FR-3; owner) |
| Task check 2 | The full command with the shared account, ready to copy, on the condition given under [KPIs and the four tasks](#kpis-and-the-four-tasks) (Contest Planner) | The call's address, as text to copy, and the line that points to the README's full command (PRD FR-25, FR-48) |
| The IRIS BI dashboard | Viewing only (PRD FR-38). When no license unit is free for a dashboard, a page of the proxy's says to try again in a minute (AD-24) | Opens under the signed-in account (PRD FR-29) |

The pages of the online demo's proxy are not parts of Sam's screen: the proxy serves them when the instance cannot (AD-24). Once a day, at a quiet hour, the online demo is installed again from scratch, which takes a few minutes, so the "starting fresh" page has two forms. Their wording here is a working default:

| Page | Shows | Says | Then |
| --- | --- | --- | --- |
| "Starting fresh", short form | For the seconds of a reset | "The demo is starting fresh. This takes a few seconds. This page goes on by itself." | It tries again by itself, at the address that was asked for, so the tab returns to the view it was on, still signed in |
| "Starting fresh", long form | For the minutes of the daily install | "The demo is being installed again from scratch, as it is once a day. This takes about {n} minutes. Stay on this page: it goes on by itself." | The same. It says roughly how long the install takes, so that a juror waits and does not leave (Contest Planner) |
| No dashboard free | A dashboard is opened while no license unit is free for one | "The dashboards are busy. Try again in a minute. The KPIs on Sam's screen show the same figures." | The visitor closes the tab, or tries again |

## Build-Step States

The screen is complete at every column. A control or surface from a later build step is absent, never shown disabled and never announced (PRD §9; AD-14). A later build step adds surfaces, and never changes the wording, the content or the layout of one that has shipped (Contest Planner). So each column lists only what its step adds, and an empty cell means that the step adds nothing there. The steps carry the names of the build's step switch (AD-23).

→ Mockups: [the first view in the must-ship state](mockups/key-home.html), section 3. The other mockups draw the full plan.

| Surface | Must-ship: steps 0, 1, 2a | With `health-view` | With 3 | With `soft-goods` |
| --- | --- | --- | --- | --- |
| Sign-in | The `sign-in`; on the online demo, "Enter the demo" | | | |
| Header | The as-of date, as text; the Guide switch; "Sign out"; on the online demo, the line that says when the list starts fresh | | | |
| Decision count | "2 decisions" | | "5 decisions" | |
| Decision list | "Today": "Nothing is due today. 2 decisions are due this week." "This week": stop buying, then the shipping rule (PRD FR-4) | | "Today": short today. "This week": stop buying, order short parts, move suppliers, shipping rule | |
| Opened decision | Two kinds, each with the rows behind its main number | | Five kinds; shipments on the way; the fact apart from the options; the week-by-week table | |
| Large-amount step | Stop buying; the lower shipping rule options; remove expired stock | | The full order; moving all lines | |
| "To do and watch" | One job, the pack-first list, and the storm warning without its soft goods figure (PRD FR-18) | | The second job, chasing overdue shipments, with its "chased" marks | The storm warning's soft goods figure and its line by category |
| Warehouse KPIs | Eight tiles. The on-time tile lists all six suppliers (owner). Humidity with its source and its time, and the "stale" pill | | | |
| The four tasks | All four, with the guide on. The check of the third, "Humidity alerts", has no soft goods figure (PRD FR-26) | | | Task check 3 gains its fourth row, the soft goods exposed |
| Other views | Decision log; Settings; Dashboards | Data feed health | | |
| Decision log | Entries; "See the decision" | | "See the pack list" | |
| Settings | Minimum days, large amount, humidity threshold, shortest humid period, how far ahead a storm warning looks | | The unreliable share | The soft goods categories |
| The guide | Step 1 names "Stop buying parts that are already covered", and step 3 includes the large-amount step: the same route, with the same wording, in every build state (owner) | | "5 decisions" on arrival; the named decision is the second row; three more decisions and one more job in the guide's order | |

Build steps `second-dataset` and `back-test` add no surface, and neither does the MCP server: an entry made through it reads "Channel: MCP server". With the second dataset installed, the titles and figures are that dataset's, and the task checks show their line for other data.

## Inspiration & Anti-patterns

The owner offered two earlier products, OcuTalon and OcuPilot, as sources of ideas, not as models to match (`.memlog.md`).

Taken:

- **From OcuTalon, the guide:** a strip under the header that carries a short route, advances only on real state, never presses a deciding button for the reader, can be hidden by a header switch, and ends in a finish that restates the run.
- **From OcuTalon, the voice and the conduct:** numbers first, cause second, choice third; "Nothing was changed." where it is true; live content never moves focus; nothing only in a message that leaves on a timer; absent, not disabled.
- **From OcuPilot, the sign-in:** the app's own sign-in screen on every install, with one button for the shared account on the online demo (owner).
- **From OcuPilot, a highlight on what an action changed** (owner).
- **From both, the exact change shown before it is made:** the option's stated effect, the line under the decision count, and the large-amount step.

Not taken:

| Idea | Why not |
| --- | --- |
| OcuTalon's splash page | The sign-in is the first thing a visitor sees, and one button passes it (PRD FR-36). The guide's introduction line says what the screen is (owner). |
| A one-press scenario and simulated devices | OcuDocket's data already holds the problems. Nothing is staged. |
| A session of one's own for each visitor | The online demo is one shared instance behind one shared account (PRD FR-37; owner). Its list starts fresh by itself. |
| Sixteen "other things to try"; onward links in the finish | The finish holds one fixed sentence that points to "Other views" (Contest Planner). The README and the listing carry the links. |
| A guide button that only points at a control in view | No button at steps 1 to 3 (owner). OcuTalon removed such a button after the owner's walk-through. |
| A context pill, "Online demo" | The sign-in's one button and the header's line about a fresh list already say that this is the shared demo. |
| OcuTalon's color mode control | The screen follows the device's light or dark setting, and both modes ship (Contest Planner). |
| Trace links to the platform; a cost on each decision | Visitors are kept off the product's pages (PRD FR-38), and there is no model to cost. Task check 2's full response and the dashboard are the nearest views of the platform. |
| Motionless skeleton placeholders on first load | One line says what is loading, and the list is due within 3 seconds. |
| Example prompts, suggested prompts, a second account | No chat and no roles on Sam's screen (PRD §8). |
| Both products' density; OcuPilot's shell | The PRD's floor is 18-pixel text and 44-pixel touch targets, and Sam has one screen. |

Three other looks were rendered and not chosen: quiet-paper, control-room and warm-tactile (`.memlog.md`). One behavioral point follows from the choice: orange-red means only that a deadline is today. It is not used for a warning or for the recommended option.

The sources also name things to avoid, and each has its rule above: a dashboard-first screen (PRD §1); a long list of equal rows (PRD §4.5, SM-C1); an assumption note in a footnote (PRD FR-6); anything that looks frozen, or a raw error (PRD §5); an error in place of "To do and watch" (PRD UJ-2); a model or a chat inside OcuDocket, and messages outside the screen (PRD §8). Two more are items of the "Never" list under [Interaction Primitives](#interaction-primitives): a question on an amount below the large amount, and a reason or a number cut short or hidden.

## Key Flows

The first five carry the PRD's names, and the PRD holds the story of each. The steps here walk the surfaces of this document.

### UJ-1. Sam works the decision list on Monday morning.

Sam, the warehouse manager at CrunchCo Distribution, on Monday morning, with a tablet on its side. A local install, the full plan. The guide is off: Sam turned it off once, and the browser remembers.

1. Sam opens the address, signs in at the `sign-in`, and the home view opens.
2. Without scrolling, Sam reads "Data as of Friday, December 11, 2026" and "5 decisions" ([the home view with the guide hidden](mockups/key-home.html), section 7, which draws the online demo's header). Under "Today" there is one `decision-row`: "Candy canes are short today", its deadline marked as today, its money at risk of $499.90, and the recommended option.
3. Sam taps the row. The `decision-detail` shows 70 candy canes on hand and 86 needed, the shipments on the way with their estimated arrivals, and the fact that ordering more cannot help today. The recommended `option-block` is selected.
4. Sam reads the reason and taps Approve. The amount is not large, so nothing asks. A `progress-line` shows for about 7 to 15 seconds. [AMENDED 2026-12-16, Story 30.18, newcomer finding B7: measured, spec-35-2]
5. The home view returns with a `result-notice`: it names the option Sam chose, and says that the pack list is recorded, 131 lines ship and 8 wait. The count reads "4 decisions". Sam taps "See the pack list": the decision log opens at the new `log-entry`, with the `pack-list` open under it.
6. Sam goes back and opens "Stop buying parts that are already covered", reads the assumption notes beside the lines they affect, taps "See the lines", and sees that the `figure-rows` add up to 172 lines and $343,457.50.
7. Sam taps Approve. The `large-amount-step` names the option and its amount. Sam taps "Agree to cancel 172 lines worth $343,457.50". [AMENDED 2026-12-16, Story 30.18, newcomer finding B2]
8. **Climax:** the home view returns, one row shorter, with "Done. You canceled 172 purchase order lines. Value on order for covered parts: $415,894.50 → $72,437.00. 3 decisions left." The count shows its new value, marked "Changed", with no reload. The decision left the list and a number moved, because Sam said so.
9. Sam opens "Keep or relax the 3-week shipping rule", compares what the three lower options save and the shelf life each leaves for stores, keeps the rule, and taps Approve. A leave-as-is option never asks. The notice reads "Recorded. You kept the 3-week rule. Nothing was changed."
10. In "To do and watch" the `job-row` "Remove expired stock" reads "7 lots · 3,325 units · $19,302.50" and says that 1 packaging lot is left out. Sam taps Confirm and agrees to remove $19,302.50. Expired stock falls from 5,091 units to 1,766, the KPI tiles the removal moved are marked "Changed", and the job stays in the strip, marked "confirmed" ([the job from its list to its result](mockups/key-todo-settings.html), sections 2 to 4). (The PRD's journey text has no job; PRD §4.5 names UJ-1 as a journey that "To do and watch" serves.)
11. Sam taps "Decision log". Every choice is there, newest first, with its date and time, the as-of date, Sam's account name, the channel, the option, and its effect as stated at the time.

Failure paths:

- **An Approve fails.** The failure notice shows where Approve was. The decision stays on the list, marked "Failed", is no longer counted among the open decisions, and cannot be approved again before a reset. The decision log records the failure (PRD FR-10).
- **Sam approves the wrong option** (the PRD's edge case). A large amount asks first, and that question is the one guard: a decision stands until a reset (owner; Contest Planner). A relaxed shipping rule is the one choice Sam can take back, in Settings.

Build steps: steps 2 to 5 of this flow need build step 3; the rest need 2a. In the must-ship state the walk begins at step 6, under "Nothing is due today. 2 decisions are due this week."

### UJ-2. Sam hears about the storm before the candy canes get sticky.

Sam, on a working morning, with the screen open on the tablet. Build step `soft-goods`.

1. The weather forecast for the warehouse now holds a humid period that starts the next morning. With no reload, a `warning-row` appears in "To do and watch", above the one from the recorded sample. It moves nothing on the screen.
2. Sam scrolls to "To do and watch". The row carries the "Warning" pill and reads "Storm warning: high humidity for 14 hours, up to 93%.", with the real date and time the humid period starts after the label "Starts".
3. Sam reads how much is exposed, 16,823 units of Cookies and Candy worth $91,446.00, by category, and beside it the assumption note: the forecast is for outdoor air, and the data has no reading from inside the warehouse.
4. Sam looks for something to press. There is nothing: a warning has no action.
5. **Climax:** in one row Sam has when, how long, how much stock, and what the screen cannot tell. Sam has the cookies wrapped, away from the screen. When the humid period has passed, the row leaves by itself.

Failure path:

- **The weather source cannot be reached** (the PRD's edge case). "To do and watch" stays as it was. The humidity `kpi-tile` shows the last good reading with its source and its time, and, once that reading is 3 hours old, the "stale" pill. Sam, or whoever runs OcuDocket, taps "Data feed health" and reads in the `health-view` how many attempts the weather feed has made, how many of them failed, and the errors of each type.

Build steps: the warning row needs 2a, and its soft goods figure `soft-goods`. "Data feed health" needs `health-view`.

### UJ-3. Jordan installs OcuDocket and checks the four tasks.

Jordan, on the expert jury, with a laptop, Docker and about fifteen minutes. A local install.

1. Jordan runs the README's one command. It ends by printing the address of Sam's screen and the account's name.
2. Jordan opens the address, signs in at the `sign-in`, and sees the decision list with the as-of date above it and the guide on.
3. The README's section for the four tasks gives one step each, and on the screen each is one tap on a `task-way`. "Supplier performance KPI": task check 1 shows each supplier's counts and share beside the README's figures.
4. "Next-expiring lot API": Jordan presses "Run the example" and reads the lot of 10 units that expires in 2028. Under the address, one line says that the address opened by itself is refused, because the call needs the account, and that the README has the full command. Jordan runs that command in a terminal and gets the same lot.
5. "Humidity alerts": task check 3, under the title "Task 3, humidity alerts: the storm warning", shows the storm warning raised from the recorded sample, the rule that raised it and the time, and under it the latest reading from the weather source.
6. "Warehouse dashboard": the figures beside the README's. Jordan opens a `kpi-definition`, then the named IRIS BI dashboard in a new tab, under the same account.
7. **Climax:** four checks, and on every row "Matches the README". Jordan did not have to guess at anything. The guide's steps 5 to 8 show as done.
8. Jordan reads the bonus table in the README.

Failure paths:

- **A row does not match.** "Changed since the last reset" says that a decision, a job or a change in Settings has changed the data, and still counts as a match. "Differs from the README" is a defect, and the screen does not hide it.
- **A port is in use** (the PRD's edge case). The install picks a free one and prints the address. Nothing on the screen changes.
- **The dashboard asks for a sign-in of its own.** This happens only if the shared sign-in could not be built (AD-16). One line beside the link then names the account to use.

Build steps: 1 for the four checks.

### UJ-4. Alex completes one decision on the online demo.

Alex, a Developer Community member, follows the link on the Open Exchange listing. The online demo.

1. The `sign-in` opens. Alex presses "Enter the demo", and Sam's screen opens. The header shows the as-of date and, under "List starts fresh", "Not due". The `guide-strip` opens with its introduction line, step 1 is current, and the marker sits on "Stop buying parts that are already covered".
2. Alex taps the marked row (step 1), reads the recommended option, its reason and the notes (step 2), taps Approve, and agrees to the amount in the `large-amount-step` (step 3).
3. **Climax:** after about 7 to 15 seconds [AMENDED 2026-12-16, Story 30.18, newcomer finding B7] the list is one row shorter. The `result-notice` names what Alex chose and the figure that changed, before and after, and the count is marked "Changed". The header now gives the time the list starts fresh.
4. Alex presses "Open it" (step 4). The decision log shows the entry, by "Demo visitor". About two minutes have passed.

Failure paths:

- **An earlier visitor has decided everything** (the PRD's edge case). The decision list says so. The "Next" line gives the time the list starts fresh and takes Alex on to the four tasks. Alex can still open a settled decision from the decision log, read-only.
- **Another visitor approves the same decision first.** Alex's Approve is refused with the one refusal message, the home view shows, loaded again, and the guide names the next open item.
- **The list starts fresh while Alex is on the screen.** A `banner` says so, once. Alex stays signed in and on the same view, and the guide stays on its step.
- **Alex arrives during the daily install.** The proxy's "starting fresh" page says roughly how long the install takes, and goes on to the sign-in by itself.

Build steps: 2a.

### UJ-5. Riley's assistant reads the decision list.

Riley, a developer who uses an AI assistant, on Riley's own machine, with Sam's screen open in a browser beside the terminal. A local install, with the MCP server.

1. Riley runs the canned request. It prints the decision list. Riley compares it with Sam's screen: the same decisions, in the same order, with the same figures, for the same as-of date.
2. Riley connects an assistant and asks what needs deciding, away from Sam's screen.
3. Riley asks the assistant to approve an option. The MCP server asks for the option and its amount to be stated first.
4. **Climax:** on Sam's screen, with no reload, the row is gone and the count is one lower. No message says so: a change made elsewhere appears in place. Riley opens the decision log: the `log-entry` shows "Channel: MCP server" and the MCP server's account as who decided.

Failure paths:

- **The decision was already approved on Sam's screen** (the PRD's edge case). The MCP server says so to the assistant. Sam's screen does not change.
- **The reverse.** Riley has the decision open on Sam's screen when the assistant approves it. At the next check the view shows the decision read-only, with the chosen option marked and no Approve. If Riley presses Approve before that, the press is refused with the one refusal message.

Build steps: the MCP server, on top of 2a.

### The judge's route. Jordan follows the guide from the first view to the finish.

Jordan, a juror with little time for each entry, on the online demo, on a laptop. Jordan presses "Enter the demo", and the clock starts at the first view of Sam's screen (owner). The route is the same in every build state. This table is also the guide's time budget.

| Step | Budget (min:sec) | Finished at (min:sec) | Jordan does | Jordan sees |
| --- | --- | --- | --- | --- |
| Arrive | 0:15 | 0:15 | Reads the introduction line and the "Next" line | [The home view](mockups/key-home.html), section 1. The marker on "Stop buying parts that are already covered" |
| 1 | 0:15 | 0:30 | Taps the marked row | [The `decision-detail`](mockups/key-decision.html), section 1. "Next: Read the reason and the notes, then approve." |
| 2 | 0:45 | 1:15 | Reads what is at risk, the recommended option, its reason and the notes | The recommended option, selected, with Approve in it |
| 3 | 0:25 | 1:40 | Taps Approve, then "Agree to cancel 172 lines worth $343,457.50" | [The large-amount step](mockups/key-decision.html), section 2; the `progress-line` for about 7 to 15 seconds [AMENDED 2026-12-16, Story 30.18, newcomer finding B7: measured, spec-35-2], section 3; then the home view, the `result-notice`, and the count marked "Changed", section 4 [AMENDED 2026-12-16, Story 30.18, newcomer finding B2] |
| 4 | 0:20 | 2:00 | Presses "Open it", or the link in the notice | [The decision log](mockups/key-decision.html), section 6, with the new entry first. The mockup draws one later entry above it, of a job confirmed after the Approve |
| 5 | 0:25 | 2:25 | Presses "Open it" | [Task check 1](mockups/key-task-checks.html), section 1: six rows, each "Matches the README" |
| 6 | 0:30 | 2:55 | Presses "Open it", then "Run the example" | [The example's answer](mockups/key-task-checks.html), section 3: a lot of 10 units that expires in 2028, beside the README's answer |
| 7 | 0:25 | 3:20 | Presses "Open it" | [Task check 3](mockups/key-task-checks.html), section 5: the storm warning from the recorded sample, the rule that raised it, and the latest live reading |
| 8 | 0:40 | 4:00 | Presses "Open it", then opens the named dashboard | [Task check 4](mockups/key-task-checks.html), section 4: the KPI figures, which all match on the clean route; the dashboard in a new tab. The mockup draws two of them as changed, after a Confirm of "Remove expired stock" that the clean route does not make |
| Finish | 0:15 | 4:15 | Reads the finish state | [The finish state](mockups/key-task-checks.html), section 6: what was approved, the figure that moved, "Task checks: 4 of 4 match the README.", the rules statement, and the sentence that points to "Other views" |

The total is 4:15, with 0:45 in reserve, and it is the same on a local install, where the clock starts after the sign-in. If the dashboard has to ask for a sign-in of its own (AD-16), that adds about 0:15 to step 8. Part 1 with the arrival is 2:00, within the PRD's 3 minutes for the demo script (PRD FR-36). The reserve covers a decision call that takes the full 10 seconds (PRD FR-10). The rehearsal times the clean route, which takes 5 minutes or less, and one route that starts on a used list, which takes 7 minutes or less (PRD FR-47, SM-3; Contest Planner). It also looks at an opened decision and a task check at a laptop's window height.

**Climax:** at 1:40. Jordan presses two buttons and, within 10 seconds, sees a decision leave the list and a number change, with the old and new values named and the count marked "Changed". The second beat is the finish at 4:15, which restates the run with its own figures and says that the recommendations come from stated rules.

Failure paths:

- **The list has been used.** Another visitor has approved "stop buying". The guide names the first open item in its order, and the route goes on from there. This is the second route that the rehearsal times.
- **Nothing is open.** The "Next" line says that everything has been decided, gives the time the list starts fresh, and takes Jordan on to the four tasks. If nothing opens again before Part 2 is done, the finish shows for Part 2 alone.
- **The list starts fresh on the route.** That comes 10 minutes after Jordan's own last change, so a careful reader meets it in the four tasks. For a few seconds a press brings the failure notice, and "Try again" works once OcuDocket answers. Then a `banner` says once that the list has started fresh. Jordan stays signed in and on the same view, the guide stays on its step, and the finish says that the list has started fresh since the Approve. [AMENDED 2026-12-16, owner decision epic-30-demo-reset: 5 -> 10 minutes; Story 30.2]
- **The Approve fails or is refused.** The failure notice or the refusal message says so. The decision is then marked "Failed", or is no longer open, and the guide names the next open item.
- **A check shows "Changed since the last reset".** The step completes, and the task still counts as a match.

Build steps: 2a for Part 1, 1 for Part 2.

### Sam returns to 21 days.

Sam, some days after relaxing the shipping rule to 14 days, wants the 3-week rule back (PRD FR-33). A local install. The approved decision stands until a reset, so Settings is the way back.

1. Sam taps "Settings" in Other views. The `settings-panel` lists the seven settings. The minimum days reads 14, and each of its four values shows what it saves and the shelf life it leaves for stores ([Settings, drawn for the change from 21 to 14](mockups/key-todo-settings.html), sections 6 and 7).
2. Sam chooses 21. Nothing changes yet. Sam presses "Change to 21 days". Nothing asks, whatever the change moves (PRD FR-33).
3. A `progress-line` reads "Changing the minimum days to 21…".
4. **Climax:** the `result-notice` in the panel reads "Done. Minimum days: 14 → 21. Shippable stock: 70,248 units → 53,123 units." On the home view the shippable stock tile shows its 21-day value, marked "Changed", and the pack-first list shows its 21-day lots. Sam got the rule back in one place, with one press.
5. The decision log has a new entry for the change.

Failure paths:

- **The change fails.** The failure notice shows in the panel, and the minimum days is still 14.
- **Someone else changed it first.** The press is refused with the one refusal message, and the panel shows the value as it now is.

Build steps: 2a.

## Open items

### Working defaults not ruled on singly

The owner accepted the small defaults as a group on 2026-11-28 and can change any of them through an update.

- **Settings.** The minimum days is one of four values, chosen first and then applied with its button; each setting's value is also shown beside the figures it affects; which settings show before build steps 3 and `soft-goods`.
- **Small interpretations stated as rules.** The order in which banners win; the order of the options; the screen does not sort; no reset button on a local install; anyone can read the health view.
- **Details added to carry out the rulings and review fixes of round 1.** The back link of a read-only decision; savings and shelf life beside each Settings value; an address that no longer leads anywhere; the line under 1024 pixels.

Added on 2026-11-29, after the key-screen mockups were drawn. These are the facilitator's decisions under the owner's rulings, and the owner has not ruled on them singly. Each is named here and stated at the place that follows its name:

- **Clock times.** [Number, date and time formats](#number-date-and-time-formats).
- **KPI definitions on the home view.** `kpi-tile` and `kpi-definition`, under [KPIs and the four tasks](#kpis-and-the-four-tasks).
- **The health view as labels over values, as `DESIGN.md` draws it.** `health-view`, under [The record, the settings and the feeds](#the-record-the-settings-and-the-feeds).
- **A fact with a note and a link.** `decision-detail`, under [An opened decision](#an-opened-decision).
- **"About 5 minutes" at every step.** [What the guide strip holds](#what-the-guide-strip-holds).
- **Wording supplied after the mockups.** The short forms of the five recommended options; the words of four KPI tiles; the storm warning's lines; the packaging lot's note; the four lines on what the contest asks and the order of task check 2; "Copy the address"; a `log-entry`'s line for who decided and the channel, and its words for a job and a Settings change; the names in the large-amount step; the seven settings' lines; the health view's labels.
- **The shelf life at 21 days.** `settings-panel`, under [The record, the settings and the feeds](#the-record-the-settings-and-the-feeds).

Added on 2026-11-29, with the PRD update. The owner decided what the PRD now states; these are the facilitator's details under those decisions, and the owner has not ruled on them singly:

- **"Sign out" and its words.** `app-header`, under [Frame and controls](#frame-and-controls): it asks no question. Its messages are under [The sign-in (S1) and in-place content (S20)](#the-sign-in-s1-and-in-place-content-s20).
- **The pack list's column labels and the order of its lines.** `pack-list`, under [The record, the settings and the feeds](#the-record-the-settings-and-the-feeds).

Added on 2026-11-30, with the architecture. The owner and the Contest Planner decided what the architecture fixes; these are the details written under those decisions, and neither has ruled on them singly. All the wording they name is a working default:

- **The two messages that serve every refusal and every failure, where each shows, and what "Try again" does.** `result-notice`, under [Asking, progress and results](#asking-progress-and-results).
- **The words that name what was chosen or confirmed in a result,** and where the notice of a job stands once the job has left the strip. `result-notice`, under [Asking, progress and results](#asking-progress-and-results); [An opened decision (S11) and the large-amount step (S24)](#an-opened-decision-s11-and-the-large-amount-step-s24).
- **"Change to {n} days" while the chosen value is the current one:** unavailable, and its words. `settings-panel`, under [The record, the settings and the feeds](#the-record-the-settings-and-the-feeds).
- **The line in the header of the online demo, and "Not due".** `demo-reset-info`, under [Frame and controls](#frame-and-controls).
- **The banner after a reset.** [The banner slot (S3)](#the-banner-slot-s3).
- **The sign-in on the online demo:** where "Enter the demo" stands, and its line. `sign-in`, under [Frame and controls](#frame-and-controls).
- **The guide with a job as its named item, and with nothing open.** [The eight steps](#the-eight-steps); [Other states of the "Next" line](#other-states-of-the-next-line).
- **The finish's sentences** for a job, for a result that names no figure before and after, for a list that has started fresh, and for "Other views". [The finish state](#the-finish-state).
- **A failed decision, job or warning:** the "Failed" pill and its sentences. [An opened decision (S11) and the large-amount step (S24)](#an-opened-decision-s11-and-the-large-amount-step-s24); ["To do and watch" (S7, S21)](#to-do-and-watch-s7-s21).
- **The pack-first list as a `job-row` with the "List" pill, and the words of its sentence on this week's need; the "Left out" pill on a row that a job's rule leaves out, and its place at the end of the list; a confirmed job that stays in the strip while its condition holds, with its figures and its total line.** `job-row`, under ["To do and watch"](#to-do-and-watch).
- **A decision that changes elsewhere while it is open.** [An opened decision (S11) and the large-amount step (S24)](#an-opened-decision-s11-and-the-large-amount-step-s24).
- **The sentences under the three marks of a task check, and the rule for a task that counts as matching.** [The task checks (S12 to S15) and the dashboard (S25)](#the-task-checks-s12-to-s15-and-the-dashboard-s25).
- **The "Dashboards" entry, and the heading "Other views" over the entries.** `view-entry`, under [The record, the settings and the feeds](#the-record-the-settings-and-the-feeds).
- **Task check 2's line under the address, and on the online demo the full command, its button and its line.** `task-check`, under [KPIs and the four tasks](#kpis-and-the-four-tasks); its words are under [The task checks (S12 to S15) and the dashboard (S25)](#the-task-checks-s12-to-s15-and-the-dashboard-s25).
- **The health view's labels and its two lines,** and that it gives no time of a last good reading: the humidity tile gives that. `health-view`, under [The record, the settings and the feeds](#the-record-the-settings-and-the-feeds).
- **The storm warning's line and the humidity tile's labels,** with each time as a field under its label. `warning-row` and `kpi-tile`.
- **What the pages of the online demo's proxy say.** [Online Demo and Local Install](#online-demo-and-local-install).
- **The banner for changes that are stopped, what goes while it shows, the line of a failed action that could not be put back, and that the entry of a failed action has no "See the decision".** [The banner slot (S3)](#the-banner-slot-s3); [The decision log (S16) and the pack list (S23)](#the-decision-log-s16-and-the-pack-list-s23).

### For the architecture

The architecture has settled every point that this document left to it. Each item says what was settled, and names the decision.

1. **The API contract (PRD FR-41).** One contract, written before the screen and the server are built, holds every call the screen makes, and a call returns all its rows (AD-14). Sign-in, refresh and sign-out are the platform's own calls (AD-16).
2. **What the screen learns before a press.** Nothing: the screen asks nothing before a press. No visitor can ask for a reset or set the date (owner), and when no dashboard can be opened, the proxy's page says so (AD-24).
3. **How soon KPIs follow an action.** OcuDocket builds its own cubes inside every action (AD-5), and the answer to the action carries the KPI figures it moved (AD-4). No tile waits for its figure.
4. **An action in flight when a reset arrives** is dropped in full, because a reset replaces everything since the saved copy (AD-10, AD-12).
5. **One source for each thing said twice.** The server writes every sentence from one catalog, and the screen's fixed strings come from the same one (AD-15). The tests, the README check and the task checks read one set of expected answers (AD-21).
6. **The sign-in uses the account the installer makes.** The installer makes the account, and the screen signs in with it through the platform's tokens (AD-16). A dashboard opens under the same account, with no second sign-in if the test made with the skeleton passes (AD-16).
7. **A plain page for a demo that is stopped, full or not yet released.** The online demo's proxy serves them: the "starting fresh" page in its two forms, the page shown when no license unit is free for a dashboard, and a gate page until the release (AD-24).
8. **The address and the response format of the next-expiring-lot call, and the dashboard's name.** The call's path is `/ocudocket/api/v1/lots/next-expiring` (AD-14). Its parameters, its response format and the dashboard's name belong to the contract story of build step 1, and the name is a catalog entry, so the README and the screen agree (AD-14, AD-15). Until then task checks 2 and 4 hold stand-ins for them in the mockups.
9. **What the health view lists.** The weather feed only: its attempts and its errors (AD-20).
10. **How a session ends.** A sign-in holds for one tab and takes no license unit, so no place has to be freed and no sign-in is refused for want of one. When a sign-in can no longer be renewed, a local install shows the `sign-in`, and the online demo signs in again by itself (AD-16).

### Gaps

Nothing was invented for these. Each names who can close it.

1. **The recorded sample's values.** No source gives its humid period's start, length or peak, or the time it was recorded. Task check 3's expected answer and the figures of the recorded storm warning wait for them. Who can close it: the owner, with the architecture, when the sample is recorded in build step 1 (PRD §11, question 16).
2. **Signing out.** Closed on 2026-11-29: Sam can sign out (PRD FR-3; owner). See `app-header` and `sign-in`.
3. **Figures not yet worked** (PRD-Add §1.3, §2.2, §2.5): the cautious order, the lines expected late for the first "move suppliers" option, revenue by basket. Examples here use only worked figures. Who can close it: the automated tests, at build time.
4. **The pack list's row.** Closed on 2026-11-29: eight fields (PRD FR-15; owner). See `pack-list`.
5. **The device.** No source says which tablet, or in what light it is used. A window narrower than 1024 pixels is not designed, and the phone layout and printing are build step 7. Who can close it: the owner.
6. **The expired lots' values and expiry dates.** The sources list the eight lots by part and units, and give one value, $5,298.00 (PRD-Add §1.1, §3). Who can close it: the data, at build time.
7. **The texts of the KPI definitions** beyond what the PRD states for late sales orders and the on-time share. They are to be the README's words. Who can close it: the PRD (FR-28).
8. **How long the daily install of the online demo takes.** The long form of the "starting fresh" page states it, and no source gives it. Who can close it: the rehearsal, which times the install on the demo's server.

### Changes this document asks of the PRD

Nothing is left to ask. The PRD, as updated on 2026-11-30, holds every change that this document asked of it, and the two agree.
