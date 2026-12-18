---
title: "Changes the architecture requests upstream: OcuDocket"
status: final
created: 2026-11-30
updated: 2026-11-30
---

# Changes the architecture requests upstream: OcuDocket

`ARCHITECTURE-SPINE.md` differed from the PRD and the UX documents in the places listed here. The changes were applied to the PRD, to its addendum, to `EXPERIENCE.md`, to `DESIGN.md` and to the mockups on 2026-11-30, and this file stays as the record of what was asked. In nine rows the "Now reads" cell describes the earlier text loosely; the editors' notes in the PRD's folder (`update-notes-2026-11-30.md`) and in the UX folder (`.working/`) say what the text really said and what was done.

Each change names the decision behind it: an architecture decision (AD-n), a decision of 2026-11-30 (D-1 to D-4), a simplification (S-n) or a planning fix (P-n). The last two are in `simplifications.md`.

Section 3 is for whoever writes public text: the README, the listing, the video and the articles take their wording from the PRD.

Three changes are marked "(new)", because no ruling covered them when this list was written. The Contest Planner ruled yes on all three on 2026-11-30, the second with two conditions, which are in its row.

## 1. The PRD

### Requirements that go

| Requirement | Why |
| --- | --- |
| FR-2, Sam can work on either date | The as-of date is set at install (D-3). The Monday date's figures stay as a test on an install set to that date. |
| FR-45, Undo | No Undo (S-5). |
| FR-46, the assistant demonstration on the online demo | None (S-8). Section 6.4's cost and the owner's task of making a model key go with it. |

### Requirements that change

| Where | Now reads | Becomes | Why |
| --- | --- | --- | --- |
| Section 2.1; section 10, the jury's table, "Usability" | The online demo is used "with no sign-in" | One button signs in | D-2 |
| Section 3, "As-of date" | It defaults to the snapshot date, and one is active at a time | It is set at install and defaults to the snapshot date | D-3 |
| Section 3, "Monday date" | "and the other as-of date Sam can work on" | That clause goes | D-3 |
| Section 3, "Amount", "Large amount" | Also cover a change to the minimum days in Settings | Cover an option and a job only | S-5 |
| Section 3, "Undo", "Assistant demonstration" | Defined | Removed | S-5, S-8 |
| Section 3, "Reset" | Returning OcuDocket to its state just after the install, on either as-of date | Returning OcuDocket to its state just after the install, on the install's as-of date, by restoring a copy of the instance saved at the end of the install | D-1, D-3 |
| Section 3, "Channel" | Sam's screen or the MCP server | Sam's screen, the MCP server, or the API | AD-16 |
| Section 3, "Task check" | With the guide on it also shows the README's answer | It belongs to the guide and is hidden with it | S-15 |
| Section 3, "Pack-first list" | "the job that ..." | A list in the strip, with no Confirm | S-13 |
| Section 3, "Data feed" | "the weather feed and each data load" | The weather feed | S-21 |
| Section 3, "Decision log" | "and each Undo" | That clause goes | S-5 |
| UJ-1, edge case | Sam undoes a wrong approval | A large amount asks first; a decision stands until a reset | S-5 |
| UJ-1; FR-14, last consequence | Sam sees the value on order for covered parts fall | It shows in the decision's result and in its log entry, each with the figure before and after. There is no tile for it | S-18, AD-4 |
| UJ-2, edge case; FR-30 | Humidity data shows "its source and age"; a reading "says how old it is" | It shows its source and its time. A reading 3 hours old is marked stale | S-21, AD-15 |
| UJ-4 | No sign-in; the next reset's time; a link to the assistant; an offer to reset | One button, "Enter the demo"; one line saying when the list starts fresh; no assistant; no reset offer | D-1, D-2, S-8 |
| FR-1, third consequence | The KPI reads also accept an as-of date | A KPI read serves the install's as-of date. The next-expiring-lot call accepts any date. The Monday date's figures are reproduced on an install set to that date | AD-5, D-3 |
| FR-3 | A tablet on its side; sign-in on a local install only; signing out frees a license unit; a message when every unit is in use; each task one step away | 1024 pixels and wider; sign-in on every install; the sign-in takes no license unit, so those two sentences go; each task one step away with the guide on | S-4, D-2, AD-16, S-15 |
| FR-7 | Sam can open what is behind a figure: rows, the two figures of a share, a week-by-week table | Each decision and job has one list: the rows behind its main number, with the total first. A share shows its two counts. The week-by-week table is for "order short parts" | S-12, AD-28 |
| FR-9 | Also asks for an Undo and for a change in Settings | Asks on Approve and on Confirm | S-5 |
| FR-10, third consequence | After a failure the decision can be approved again | After a failure the decision stays on the list, marked as failed, until a reset | D-4 |
| FR-11 | A figure changed by any action is marked; a decision whose condition no longer holds leaves | The figures the person's own action moved are marked. A decision whose condition no longer holds still leaves | S-10, AD-27 |
| FR-11, fourth consequence; FR-13, last consequence | The list stays true after every action | A decision that has left, and whose condition returns, does not come back before a reset | D-4, AD-27 |
| FR-12 | Settled unless undone; the cautious order's remainder returns as a new decision | Settled until a reset. (new) The remaining shortfall is stated in the decision's result | D-4, S-5 |
| Section 4.4, second table | "Order short parts" returns after the cautious option | Settled | D-4 |
| Section 6.1 | Data the product has no field for (the minimum days, a pack list, a chased mark) is custom data in the product's data model | The minimum days and a chased mark are. A pack list is kept with its decision log entry. FR-15 and FR-34 stay true as written | S-19 |
| FR-18 | Two jobs with step 2a; the storm warning with step 4 | One job, the pack-first list and the storm warning with step 2a; the step `soft-goods` adds the soft goods figure | S-2, S-13 |
| FR-19 | Sam selects lots; the job stays while lots remain | Confirm removes every listed lot except the packaging lot, which stays listed with its note | S-13 |
| FR-20 | Sam confirms the pack-first list | It is a list, with no Confirm | S-13 |
| FR-21 | Sam marks selected shipments | Confirm marks every listed shipment | S-13 |
| FR-22, FR-26; section 7 | The humidity issue becomes the storm warning with step 4 | It is the storm warning from step 1. Its line and the product issue's title contain the word "humidity". Task check 3 and the README name it "Task 3, humidity alerts: the storm warning" | S-2 |
| FR-23 | Entries for an Undo; a settled decision as it stood | No Undo entries. A settled decision opens from one stored copy, without its rows | S-5, S-17 |
| FR-27 | "Value on order for covered parts" is a KPI | It is a figure of the "stop buying" decision | S-18 |
| FR-31 | The weather feed and each data load, errors by type | The weather service of the production: errors by type, total errors and total attempts, as a cube, a KPI and a place on the screen. It counts since the latest reset, not over the last 24 hours, and says since when. The README quotes and links idea DPI-I-772 | S-21, AD-20 |
| FR-32 | Windows through WSL 2 | The README says what the install was tested on, that Windows through WSL 2 is not tested, and gives `docker compose up -d` for a machine with no bash | P-4 |
| FR-33 | A change of the minimum days asks at a large amount and can be undone | It asks nothing and is logged | S-5 |
| FR-34 | One command; starts on the date it is given; a message while it runs | One command on a Docker install; the date is the install's. For the seconds it takes, the online demo shows a "starting fresh" page, and a local install shows the failure notice with "Try again" | D-1, D-3, AD-24 |
| FR-35 | After an IPM install the reset works | An IPM install on an instance OcuDocket did not start has no reset | D-1 |
| FR-36 | No sign-in on the demo | One button signs in with a shared account | D-2 |
| FR-37 | 30 minutes after the first action; a visitor's reset; the five-minute rule; warnings at 6 and 2 minutes | The list starts fresh 5 minutes after the last change and no later than 30 minutes after the first; nothing while unchanged; one line says so; one notice when it happens under an open browser. Once a day, at a quiet hour, the demo is also installed again from scratch, which takes a few minutes | D-1, AD-24 |
| FR-38 | A visitor reaches the assistant; after a restart the demo is in its state just after the install | No assistant. After a restart the demo is as it was, and starts fresh by FR-37's rule. No account the image ships can sign in | S-8, D-1, AD-16 |
| FR-38 | The online demo's passwords are not the defaults and are not in the repository | The shared account's password is public by design and is made at install. The others are not the defaults and are not in the repository | AD-16 |
| Section 4.9, description | The image's accounts, as the PRD described them | Public text follows the PRD's section 6.3 on the image's accounts | AD-8, AD-16 |
| FR-39 | One decision of each kind; expected values worked outside the rules | A whole dataset in the supplied layout from a seed and a snapshot date; its figures compared with a saved copy reviewed once. The generator still runs inside the instance. No story before the bonus is defined | S-7 |
| FR-41 | Calls for Undo, the date switch, a visitor's reset, the figures at the last reset, sign-out; sign-in only on a local install; a working example for every call | Those calls go. Every call needs a sign-in on every install. Sign-in, refresh and sign-out are the platform's own calls, beside the versioned path. Examples for the main calls, with the contract published for the rest | S-5, D-3, D-1, S-9, D-2, S-21 |
| FR-42 | The storm warning tool returns task 3's issue before step 4 | It returns the storm warning from step 1 | S-2 |
| FR-44 | An optional container for the MCP server | None | S-21 |
| FR-47, fourth, eighth and ninth consequences | A rule with cases for the decision the guide names; a route with a reset; the guide starting the visitor on the four tasks when a timed reset is under about 6 minutes away | The named item follows one fixed order. The second timed route starts on a used list. The ninth consequence goes | S-3, D-1 |
| FR-48 | Two forms; the figure at the last reset; the action that changed it | One form, with the guide on. It compares with the README's answer, and one sentence says when an action has changed the figure | S-15, S-9 |
| Section 4.9, heading; section 7, bonus table; section 9, table | The IPM package in "build step 3"; the health view in "build step 4"; step 6 with the assistant | The package and its install test are in step 0, with publication in the release procedure. The health view is its own lane. The MCP server is the last planned lane, with no assistant | P-1, S-8 |
| Section 4.13, description; section 6.3; section 11, question 6 | A model appears in the video and in the assistant demonstration | In the video only | S-8 |
| Section 5, "Tablet first" | Upright and on its side | 1024 pixels and wider | S-4 |
| Section 5, "Light and dark" | A control for System, Light or Dark | Follows the device. Both modes ship | S-16 |
| Section 5, "Never looks frozen or broken" | A plain statement for each failure | One notice with "Try again" | S-11 |
| Section 5, "Fits the license" | Each signed-in session uses one of the 8 | The sign-in takes none. A dashboard session takes one | AD-16 |
| Section 5, "Tested against the real thing" | Every consequence a program can check; both modes of sign-in; four browsers | The main consequence of each requirement, with a named set tested in full; one mode of sign-in; Chromium by program, the others by hand at the rehearsal | S-1, D-2, S-21 |
| Section 6.1 | The reset is not mentioned; every change goes through the data API | A dataset is loaded at install through the product's own loader. A reset restores a saved copy | AD-8, D-1 |
| Section 6.1 | Says that the product's core package is never changed, and names no setting that is | Add: two shipped settings are changed on every install, the poll interval of the product's queue item and IRIS BI turned on for the product's web application. The online demo also changes two security settings and the passwords of the accounts the image ships | AD-8, AD-16 |
| Section 7 | The minimum falls to 14 if step 3 is cut | That sentence goes: the package and its install test are in step 0 | P-1 |
| Section 8 | No redo, and no Undo out of order | No Undo. No switch of the as-of date on the screen. No assistant on the demo | S-5, D-3, S-8 |
| Section 9 | Step 2b; the health view in step 4; the order 3, 4, 5, 6 | No step 2b. The health view is its own lane after task 3. Planned work survives a cut in this order: the health view, the second dataset, step 3, the storm warning's soft goods figure, the back-test, the MCP server. The health view's target is to complete with step 2a, and the status of its idea is checked again before its story starts. The steps, in the spine's names, are in the table under "Build steps" below | S-5, D-3, P-1 |
| SM-3 | A second timed route with a reset | A second timed route that starts on a used list | S-3 |
| SM-8 | Every KPI is defined in the product's KPI framework | The task KPIs are | S-18 |
| Section 11, question 3 | The organizers have been asked | Another entrant asked, on November 27 | P-6 |
| Section 11, questions 1, 7 to 10, 12 to 15, 17, 18 | Open | Answered by the spine: 1 by AD-5; 7 by AD-6 and AD-27; 8 by AD-17 and AD-18; 9 by AD-16 and AD-24; 10 by AD-16; 12 is no longer needed (D-1); 13 by AD-6 and AD-20; 14 by AD-21; 15 by AD-16; 17 by AD-24; 18 by AD-10 and AD-12 | |
| Section 11, question 11 | Can the online demo also show the canned request's output? | No. The MCP server is not on the demo | AD-25, S-8 |
| Section 12, the index of assumptions | Its rows still carry what has gone: the reset offer and the guide's warning on the shared demo, the 2-minute warning, the timed reset's old rule, Undo, the date switch, the assistant, and the light and dark control (among them A-2, A-37, A-39 and A-40) | Each row follows the requirement it indexes: it changes or goes with it | D-1, D-3, S-5, S-8, S-16 |
| FR-2 and the addendum, on the reference figures | "An independent check of OcuDocket's rules" | The rules are the data study's Python. The checks are those of AD-21 | AD-21 |

### Build steps

Section 9's table, its dates table and the "Where" column of section 7 use these names and this order. The names are the ones the build's step switch accepts (AD-23).

| Step | Contents | Was | Opens when |
| --- | --- | --- | --- |
| `0` | The skeleton: the repository with its tests and CI, the one-command install with its sign-in, the saved copy and the restore, the as-of date, the shell of Sam's screen, and the IPM package with its install test | Step 0, with the reset from 2a and the IPM package from 3 | First |
| `1` | The four tasks, each with its task check; the dashboards; the weather fetch; the storm warning from the recorded sample; Part 2 of the guide | Step 1, with the storm warning from 4 | Its contract story follows the skeleton |
| `2a` | Deciding end to end through the product's issue flow; the decision log; the shipping rule, stop buying, removing expired stock and the pack-first list; the settings; the online demo; Part 1 of the guide | Step 2a, less the reset | Its contract story follows the step 1 contract story |
| `health-view` | The health view | Part of step 4 | Task 3 has merged. Target: complete with `2a` |
| `second-dataset` | The second dataset and its generator | Part of step 5 | `2a` has merged and the bonus is defined |
| `3` | Short today, order short parts, move suppliers, and chasing overdue shipments | Step 3, less the IPM package | `2a` has merged |
| `soft-goods` | The storm warning's soft goods figure | Part of step 4 | `2a` has merged |
| `back-test` | The published back-test | Part of step 5 | `2a` has merged |
| The MCP server (it has no switch, because it runs outside the instance) | The MCP server with its canned request | Step 6, less the assistant | `2a` has merged |

Step 2b is gone (S-5, D-3). Step 7 stays unspecified.

Section 7's "Where" column becomes: the health view, `health-view`; the second dataset, `second-dataset`; the dashboards, `1`; Embedded Python, `1` and `second-dataset`; the Docker install, `0`; the IPM package, `0`, with publication in the release procedure; the online demo, `2a`. The rules themselves also run in Embedded Python from step `1` (AD-1), which the "What earns it" column can now say.

In the dates table, read `soft-goods` for step 4, `second-dataset` and `back-test` for step 5, and the MCP server for step 6, and drop the clause on step 2b. Its order no longer matches the cut order, because the health view and the second dataset now come before step `3`. The dates are cut again when the epics are sized, and the Contest Planner reviews them then.

## 2. The UX documents

| Surface or rule | Change | Why |
| --- | --- | --- |
| The sign-in (S1) | Shown on every install. On the demo it also offers one button, "Enter the demo". No "Every place in use" state. (new) The sign-in holds for one tab. A new tab asks again: the name and password on a local install, the one button on the demo. A reload of the tab keeps the sign-in and the view, and so does the return from the "starting fresh" page. After a sign-in, a new tab opens the address it was asked for | D-2, AD-16 |
| Header (S2) | No "Change date" link. No color mode control. No countdown: one plain line says when the list starts fresh. On a local install nothing is ever due, and the line does not show. "Sign out" on every install | D-3, S-16, D-1, D-2, AD-12 |
| The proxy's "starting fresh" page | It shows for the seconds of a restore and for the minutes of the daily install, so it has two forms. The form for the daily install says roughly how long it takes, so a juror waits and does not leave. Both return the visitor to the view they were on | AD-24 |
| Banner slot (S3) | One line at 1024 pixels wide. One notice when a restore happens under an open browser. No warning before one. The first-view rule is measured with a one-line banner showing, and the failure notice is exempt | P-3, D-1 |
| The guide (S4) | The eight steps, the "Next" line and its button. No pinned line, no reroute, no "More to try". The "Next step" marker shows in one place only, before the title of the item the guide names. The named item is the first open one in this order: `stop-buying`; the decisions of step 3 as they ship (`short-today`, `order-short-parts`, `move-suppliers`); `remove-expired-stock`; `chase-overdue-shipments`; `shipping-rule`. With nothing open, one line says that everything has been decided and gives the time the list starts fresh, and the guide goes on to the four tasks. On a local install nothing is ever due, so that line says that the README tells how to reset. Progress is kept in the browser, survives a restore, and ends with the browser session. One fixed sentence at the finish points to "Other views". The finish says what the visitor approved, and adds that the list has started fresh if a restore has happened since | S-3 |
| Opened decision (S11) | One list of rows. A failed decision stays, marked as failed, without its rows. It can fail two ways: the action failed, or the product did not make its issue ready. The guide's "Next" line loses its state "Not done. Approve it again." | S-12, D-4, AD-7, AD-27 |
| "To do and watch" (S7, S21) | No checkboxes. The pack-first list has no Confirm. The storm warning is there from step 2a | S-13, S-2 |
| Warehouse KPIs (S8) | No tile for the value on order for covered parts, so eight tiles. The on-time tile always lists six suppliers and does not narrow with step 3 | S-18, S-2 |
| The four tasks and the task checks (S9, S12 to S15) | Shown with the guide on only. One form. Compared with the README's answer. The sentence for a figure an action has changed must not read as a mismatch | S-15, S-9 |
| Task check 2 (S13) | Its states are: not run, running, answered. When no lot qualifies, the answer is the API's own sentence. A failed call shows the one failure notice. The extra line for a changed setting goes | S-21, S-11 |
| Task check 3 (S14) | No "being raised" state: the install waits until the issue is there | AD-7 |
| Task check 4 and the dashboard (S15, S25) | No "cannot be opened" state on the screen: when no license unit is free, the proxy's page says to try again in a minute. The line "It may ask you to sign in" stays only if the skeleton's test of the shared sign-in fails | S-21, AD-16, AD-24 |
| Other views (S10) | No link to an assistant. An entry for the dashboards | S-8, S-15 |
| Decision log (S16) | No Undo. A settled decision opens without its rows. All entries show, with no "Show older entries". (new) The "Your choice" pill goes: with one shared account, nothing tells one visitor's entries from another's. The guide's finish still says what this visitor approved | S-5, S-17, S-21, D-2 |
| Rows and the pack list (S20, S21, S23) | All rows show, with no "25 at a time" | S-21 |
| Settings (S17) | A change of the minimum days asks nothing | S-5 |
| Health view (S18) | The weather service only: errors by type, total errors, total attempts, and since when it counts, which is the latest reset and not the last 24 hours. It shows counts and no share. With no error, or no attempt yet, one line says so, and no empty table shows. No row for a data load, and no length of time counted from now. It arrives with its own lane, not with step 4 | S-21, P-1, AD-20 |
| Change the date (S19), the assistant demonstration (S26) | Removed | D-3, S-8 |
| Large-amount step (S24) | On Approve and Confirm only. A native dialog | S-5, S-14 |
| Upright tablet layout | Removed. Below 1024 pixels the page wraps, and one line says what the screen is made for | S-4 |
| Build-step states | A later step adds surfaces and never changes one that has shipped | S-2 |
| Online demo against local install | The differences: the one-button sign-in, the line about a fresh list, the name "Demo visitor", the "starting fresh" page during a restart, the proxy's page when no license unit is free for a dashboard, a sign-in that ends and comes back by itself on the demo, and the shared account's name and password beside the dashboard's link if a second sign-in is needed | D-1, D-2, AD-16, AD-24 |
| States for conflicts and failures | One refusal message. A refresh that does not move the reader and does not run while the large-amount question is open. One failure notice with "Try again". After a press with no answer, the notice points to the decision log. One progress line, reworded once after 10 seconds | S-10, S-11 |
| Changes stopped | One banner, in the warning tone, while an action could not be put back and no more changes are accepted (AD-11). Approve and Confirm do not show until a reset | AD-11, AD-14 |
| Text | Every clock time shows its date with its time, apart from the time the list starts fresh. A sentence is one string and never holds a clock time; figures that stand out are their own fields; dollars always show cents and dates the year, apart from a decision's deadline (section 4); clock times are absolute | S-6, AD-15 |
| Keyboard and screen reader | Native controls, a visible focus ring, a view takes focus on its title, result notices are announced. Text at 200% is checked by hand on one view | S-14, S-21 |
| DESIGN | No `theme-control`. No upright layout. No dotted underline inside sentences. Component entries are reference; only the tokens are generated. No web app manifest | S-16, S-4, S-6, S-20, AD-18 |

## 3. Public promises that change

| Was | Is |
| --- | --- |
| Sam can undo the most recent action | There is no Undo. An approved decision stands until a reset. The minimum days can still be changed in Settings |
| Sam can work on Friday's date or Monday's | One date, set at install. The default is Friday, December 11, 2026. The Monday figures come from an install set to that date |
| Every number can be checked | The main number of every decision opens the rows behind it |
| Works on a tablet upright and on its side | Designed for a tablet on its side and a laptop |
| The online demo needs no sign-in | One button, "Enter the demo", signs in with a shared demo account |
| A visitor can ask an AI assistant on the demo | No assistant on the demo. A model appears in the video only, and the README gives the steps to connect an MCP client |
| The demo resets 30 minutes after the first action, and a visitor can reset it | The demo starts fresh 5 minutes after the last change, and no later than 30 minutes after the first. Once a day it is also installed again from scratch, which takes a few minutes |
| The demo warns 2 minutes before a reset and shows a countdown | No warning. One line gives the time |
| Every KPI is defined in the product's KPI framework | The KPIs of the contest's tasks are |
| Nine warehouse KPIs | Eight. The value on order for covered parts is in the "stop buying" decision |
| The reference figures are an independent check | The figures are checked three ways: against frozen figures, cube against rules, and against a reviewed copy for the second dataset |
| A task check is one step away | With the guide on |
| A control for light and dark | The screen follows the device |
| The second dataset raises every kind of decision | A whole second dataset, made from a seed |
| The health view covers the weather feed and the data loads | It covers the weather service, in the words of idea DPI-I-772 |
| Humidity data shows how old it is | It shows its time |
| Installs on Windows through WSL 2 | Not tested on Windows |
| The reset works after an IPM install | A reset needs the Docker install |
| After the cautious order, the rest comes back as a new decision | The remaining shortfall is stated; the decision is settled |
| After a failure, approve again | After a failure the decision is marked as failed until a reset |
| A pack list is product data | A pack list is kept with its decision log entry |
| Sam chooses which expired lots to remove and which shipments to mark, and confirms the pack-first list | Confirm applies to the whole list, less the packaging lot. The pack-first list is a list |
| The MCP server can run as an optional container, with no Node.js | It runs on the person's machine, with Node.js |
| Every API call has a working example | The main calls have one, and the contract is published for the rest |
| Every consequence has an automated test, in both modes of sign-in and four browsers | The main consequence of each requirement; one mode of sign-in; Chromium by program, Safari and Firefox by hand |
| Each signed-in session uses one of the 8 license units, with a message when all are in use | The sign-in takes none. A dashboard session takes one |
| A change of the minimum days in Settings asks first at a large amount | It asks nothing and is logged |

One statement is new and replaces nothing. OcuDocket changes two shipped settings on every install: how often the production's queue is polled, and IRIS BI turned on for the product's web application. The online demo also changes two security settings and the passwords of the accounts the image ships. Public text that describes what OcuDocket leaves untouched must not say more than "the product's core package is never changed".

## 4. Asked after the update, 2026-11-30

The Contest Planner reviewed the updated PRD and UX documents and ruled on these. Each is applied to the PRD, to `EXPERIENCE.md`, to `DESIGN.md`, to the mockups and to the spine, as far as it touches them.

| What | Becomes | Where | Why |
| --- | --- | --- | --- |
| A decision's deadline | A short date form with no year, in its row and in the opened decision: "Today, December 11" for the as-of date, and weekday, month and day for any other date. Every other date keeps its year | PRD section 5; EXPERIENCE formats, `decision-row`, `decision-detail`; DESIGN | AD-15 |
| The first-view rule | Measured on a fresh list, once with no banner and once with the notice shown after a reset. The failure notice and a row marked as failed are not counted | FR-3; EXPERIENCE; DESIGN | P-3 |
| The notice shown after a reset | One line with no button. It goes away at the reader's next change | FR-37; EXPERIENCE and DESIGN, `banner` | AD-14 |
| The four tasks' names | The guide's steps 5 to 8 with their "Next" lines, the four ways into the tasks and the task checks' titles use the contest's own names: "Supplier performance KPI", "Next-expiring lot API", "Humidity alerts", "Warehouse dashboard". Task check 3 keeps "Task 3, humidity alerts: the storm warning" | FR-47, FR-48; EXPERIENCE; the mockups | S-2 |
| Task check 2 | The call's address is text and never a link. A line says that opened by itself in a browser it is refused with status 401. On the online demo the full command with the shared account stands in the address's place, if a call that carries a name and password holds a license unit for no more than a moment | FR-25, FR-48; EXPERIENCE and DESIGN, `task-check` | AD-16 |
| The IPM install on an instance that already holds data | It loads what is missing and replaces and deletes nothing. The main tables are all empty and are loaded, or all at the dataset's row counts and are left. The bill of materials is loaded when it alone is missing. Any other state stops the install. Then the install compares its figures and stops if one differs. The Docker install makes the same comparison | FR-35, FR-32 | AD-12 |
| The health view's name on the screen | "Data feed health", which fits one feed or several | EXPERIENCE; the mockups | S-21 |
| Section 9 | What is not complete with its tests at the feature freeze is cut; the order of section 9.2 decides which work goes first when lanes compete. Step `1` names Embedded Python in the rules as well as in the weather fetch. The dates table gives the health view's target | PRD section 9 | P-1 |

Also decided while the documents were updated, and accepted by the Contest Planner: the task 2 call carries the account; every clock time shows its date, apart from the time the list starts fresh; one banner when changes are stopped; the note for an install on a later date moves to the README; a storm warning that returns does not come back before a reset; "Chase overdue shipments" leaves the strip with its Confirm; every result names what was chosen or confirmed, with its effect before and after.
