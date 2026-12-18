# Reconcile: the PRD, its addendum and the handoff against the architecture spine

Date: 2026-11-29. Read-only pass. Nothing was run on an instance.

**Inputs:** `prd.md` (all), `addendum.md` (sections 6 and 8 in full, the rest skimmed), `docs/handoff/ocudocket-bmad-handoff.md` (sections 5 and 6, and the third column of section 4, which the addendum points to).
**Derived:** `ARCHITECTURE-SPINE.md` (AD-1 to AD-26, the ownership tables, the asks, Deferred).
**Also read:** the run folder's `.memlog.md`, only to tell "decided but not written into the spine" from "not decided". Where a finding rests on it, the text says "the working log".

**Verdict.** The spine carries the PRD's data rules, the all-or-nothing rule, the two sign-in settings, the demo's exposure and ten of the handoff's eleven section 5 rules. Five gaps would let a story meet the spine and still fail a must-ship requirement, and the asks list misses six places where the spine changes the PRD's wording.

Counts: 5 high, 11 medium, 21 low.

A requirement that is only a feature behavior is not listed. A gap here is a missing invariant, a dropped guardrail, a contradiction, an open question left open, or a build-step mismatch.

---

## 1. Open questions for the architecture (PRD section 11)

| # | Question | Where the spine answers | Status | Note |
| --- | --- | --- | --- | --- |
| 1 | How fast cubes and KPIs show a change | AD-5 | Answered | Own cubes, a full build after every change, about 0.2 s. See M1: a feed arrival is not a change. |
| 7 | One issue per decision, and how an undone decision returns | AD-6 | Answered | One candidate record per decision, one KPI per kind, a new record with a new uid on return. See H1: nothing stops a settled decision from returning. |
| 8 | How Sam's screen is served | AD-16, AD-17, AD-18 | Answered | Ask 5 cites AD-17 and AD-18. AD-16 holds the dispatch class. |
| 9 | How the dashboards open, and the license | AD-24 | Partly | The online demo is answered. The local install is not: "Sam's sign-in should carry over" has no decision. See M3. |
| 10 | Roles of the local account | AD-16 | Answered | The service account's two roles; Sam's account holds none. |
| 11 | The canned request's output on the demo | None | Silent | Ask 5 says it is under Deferred. No Deferred row names it. The working log leaves it to the assistant's epic. See L2. |
| 12 | Telling visitors apart | AD-16 | Answered | A server-issued cookie, stored hashed. |
| 13 | One issue for a humid period; hours already past | AD-6, AD-20, Deferred | Answered, and deferred with a reason | The mechanism is answered. "Hours already past" is deferred to step 1, task 3, with a revisit condition. |
| 14 | Recording the figures at install or reset; one source of expected answers | AD-21, AD-12 | Answered | One file under `expected/`; the reset records the baseline. See H3: the file is not keyed by build step. |
| 15 | How a session ends, and when its unit is freed | AD-16 | Partly | Sign-out and the "all units in use" answer are decided. How long an idle session lasts is not. See L1. |
| 16 | The recorded sample's values (owner, with the architecture) | Deferred | Deferred with a reason | Read from the sample itself; revisit when it is recorded in step 1. |
| 17 | What a visitor sees when the demo is stopped, full or not released | AD-24 | Answered | Busy page, maintenance page, password gate, served by the proxy. |
| 18 | An action in flight when a reset arrives | AD-10 | Answered | The change completes, the reset removes it, the screen says the choice was not kept. |

## 2. Points in addendum section 6

| Point | Where the spine carries it | Status |
| --- | --- | --- |
| The issue flow and its rules (handoff section 5) | AD-6 to AD-9, AD-19 | Carried. See section 3 below. |
| One issue per decision; a new record per decision period | AD-6 | Carried |
| No purchase order cube ships | AD-5 (own cubes only) | Carried |
| KPI values are rounded | AD-4 | Carried |
| One member key per KPI condition | None | Silent. The working log records that set and range conditions were tested and work, so the caution is superseded. One line would close it (L21). |
| The data model API only creates | AD-13 | Carried |
| The IRIS BI setting on the namespace's web application | None | Silent. See M3. |
| The image, the license, what the install must do | AD-12, AD-16, AD-17, AD-24 | Carried, except the predefined accounts (M7) and the report of each check (L7) |
| Data traps | None by name | No AD. They land in the rules core and in the cubes, and AD-21 catches a miss. See L19. |
| Packaging: IPM not preinstalled, Python packages, no Node.js | AD-1, AD-17, AD-25 | Carried. The package's contents omit the data (H4). |
| How Sam's screen is served | AD-16, AD-17, AD-18 | Carried |
| The MCP server: package, tools, where it runs | AD-25 | Carried. Its sign-in is not (M10). |
| Actions, Undo, all-or-nothing | AD-11 | Carried. A failed Undo and a delete with dependents are not named (L14). |
| The as-of date is an input to the reset | AD-12 | Carried |
| The reset removes everything an action added | AD-12 | Carried |
| The sign-in is a setting of the install; the MCP server carries the account | AD-16, AD-17 | First half carried. Second half silent (M10). |
| The assistant demonstration: beside OcuDocket, own folder, key, cap, switch | AD-25, Deferred | Carried. The four design points are deferred with the internals. |
| IRIS BI on the online demo | AD-24 | Carried |
| The weather forecast: one call, 72 hourly values | AD-20 | Carried |
| The test reference for the day-by-day rules | AD-21, ask 1 | Answered by changing the PRD: the study's script becomes the rules core. See L3. |
| Step 2a complete with no control, call or message for 2b | AD-14, the API areas table | Carried. See H3 for a half-merged step. |
| A humid period has a minimum length | AD-20 | Carried |
| Resets on the demo need visitors told apart | AD-16 | Carried |
| The install on Windows, PowerShell | Deferred | Deferred with a reason and a revisit condition |
| IRIS BI and the license; a fallback | AD-24 | Carried |
| IPM from build step 0 | AD-17 | Carried. No job tests the IPM path (H4). |
| The check from outside the server | AD-24 | Carried |
| Two modes of sign-in, and the jury's install not the less tested | AD-22 | Partly. Tier 3 names both. Which setting tier 2 and Browser use is not said (M6). |
| The API contract's additions | AD-14, the API areas table | Carried |
| The figures at install or reset, one place | AD-12, AD-21 | Carried |
| Light and dark; typefaces bundled | AD-18 | Carried |
| Signing out; idle session; all 8 in use | AD-16 | Partly (L1) |
| The timed reset starts at the first action | AD-24, `OcuDocket Demo Timer`, the `demo` area | Carried as a home. The rule itself is feature behavior. |
| The guide hidden | Not needed | Feature behavior |

## 3. Handoff section 5 rules

| # | Rule (each was a trap) | Carried by | Note |
| --- | --- | --- | --- |
| 1 | Bind the analysis to the record the product created for the run | **None** | Only AD-8's "Binds" line ("all of its rules are binding"). No rule states it. One item owns the analysis, which limits the risk. See L13. |
| 2 | After the decision arrives, do not load the issue or the impacted record through the helper; read by SQL | AD-9 | Carried. The recovery for a stuck issue (report the result again from another job) is in no AD; AD-7's "replaces" list does not name a stuck issue. See L13. |
| 3 | Decide only through `completeissueworkflow`, withdraw only through `closeissue`; no answer through the Workflow Inbox or in code | AD-8, AD-19 | The two calls are carried. The Inbox half is not stated: nothing says the workflow role has no users. See L13. |
| 4 | A re-run while a decision is pending resumes the process with "Cancelled"; it must stop | AD-9 | Carried |
| 5 | The product records no "who" or "when"; keep our own decision log | AD-9, AD-13 | Carried |
| 6 | The option record is small; keep the richer detail linked to the issue | AD-6, AD-15 | Carried. The detail of a settled decision has no stated home (M9). |
| 7 | One issue per KPI and record, once; plan the return; the reset deletes issues, analyses, waiting processes and tasks | AD-6, AD-12 | Carried |
| 8 | When a condition clears, clean up the analysis, the task and the waiting process | AD-7 | Carried: withdraw through `closeissue` first |
| 9 | Slow by default; a 1-second poll; the decision call takes 5 seconds | AD-8, AD-7, AD-9 | Carried. The on-demand task call is declined on purpose, which gives "getting ready" (asks 2 and 3). |
| 10 | The product's inventory prediction is unusable; compute supply against demand ourselves | Layer table, AD-1 | In substance. No AD forbids the adapter from calling it; PRD section 4.4 and section 8 do. See L13. |
| 11 | How many issues: a custom object with one record per candidate, or issues through the data API | AD-6 | Carried: the custom object, never the data API |

## 4. Handoff section 6 platform facts

| Group | Fact | Carried by | Note |
| --- | --- | --- | --- |
| The image | 8 concurrent users; anonymous REST takes none | AD-16, AD-24 | Carried |
| | Own web server; one namespace; the core package unchanged | AD-8, AD-17, conventions | Carried |
| | Ships empty | AD-12 | Carried |
| The installer | Clear the forced password change | **None** | The spine creates its own accounts and never says what happens to the predefined ones (M7) |
| | Load the data; fix the bill of materials; check row counts | AD-12 | Carried. The three fixes are detail. |
| | Build the cubes | AD-5, AD-12 | Carried, own cubes only |
| | Create the KPIs, custom objects, production items, web applications | AD-2, AD-17 | Carried |
| | Never hard-code host ports | AD-17 | Carried |
| | One command; timed on a clean machine | AD-18, the seams table | Carried. The x64 time is untested and owned by the skeleton's first story. |
| Time | Shipped cubes and helpers use the wall clock | AD-3, AD-5 | Carried |
| | Every query, cube and KPI uses an explicit as-of date, accepted as a parameter by the API | AD-3, AD-14 | **Partly.** A KPI read cannot take a date (H2). |
| | The default follows the organizers' answer | AD-3, AD-17 | Carried |
| Data traps | Six traps | None by name | L19 |
| Packaging | IPM installs everything inside the instance, the screen included | AD-17 | The data and the expected answers are missing from the list (H4) |
| | `pip install --target` works; plain `pip` does not | AD-1 | Carried, stricter: no pip at all |
| | No Node.js; the MCP server outside the container | AD-25 | Carried |
| | The second dataset loads with the same call | AD-12 | Carried |
| The online demo | No sign-in; a timer; the weather feed never breaks it | AD-16, AD-20, AD-24 | Carried |
| | Start from 4 GB and measure | Deferred | Deferred with a reason |

## 5. The five asks, checked against the PRD's wording

| Ask | Accurate? | Finding |
| --- | --- | --- |
| 1. FR-2 and FR-39: the reference figures are no longer an independent check | FR-2: yes. FR-39: no. | FR-39 says the generator's expected values are "worked outside OcuDocket's rules". AD-21(c) does exactly that, so nothing in FR-39 changes. The texts that do change and are not cited: addendum section 1 ("An independent check on both dates"), section 5.2 (A-14: "the independent check would be lost") and section 6 (the test reference). See L3. |
| 2. FR-34, FR-45, FR-2, FR-37: Approve is offered about a further minute later | Yes, for the four cited | Incomplete. The same minute touches FR-10, FR-12, FR-32, FR-43 and the timing in FR-47 and SM-3. See M4. |
| 3. EXPERIENCE and DESIGN: one new state | Outside this pair | Not checked here. |
| 4. FR-18: a job's Confirm does not use the decision call | Accurate as a statement | FR-18 requires only that a job is backed by an issue, so no wording in FR-18 changes. The nearer text is handoff section 9, question 11 (jobs through the flow). Reword the ask as a clarification. See L4. |
| 5. Section 11: the questions are answered | Mostly | Question 9 is half answered (M3). Question 15 is partly answered (L1). Question 11 is not under Deferred (L2). |

**Changes of PRD wording that the list does not hold:**

| PRD text | The spine | Gap |
| --- | --- | --- |
| FR-22: a storm warning from the recorded sample stays until a reset | AD-19: a warning's issue closes when its condition passes | H5 |
| FR-10: after a failed action "the decision stays on the decision list and can be approved again" | AD-6: it returns as a new record with a new uid, and waits for the stamp | M4 |
| Section 5: every checkable consequence has a test against a live instance, on every change | AD-22: a rule's test never starts an instance; tier 3 and Browser on merge | M6 |
| Section 9.2: step 6 "can be built beside steps 3 to 5" | The MCP server's lane opens after the step 2a contract story | M11 |
| FR-41: "On a local install every call needs the account's sign-in" | AD-16: sign-in and status are exempt | L5 |
| Section 6.1: "There is no direct write to the product's tables" | AD-8, AD-12: the reset deletes run-time records directly | L6 |

---

## 6. Gaps

Each gap gives the reference, what is missing or contradicted, and a line for the spine in its own style.

### High

#### H1. A settled decision is raised again by the next recompute

- **Reference:** FR-12. Also FR-13 (the recommended option is the leave-as-is option), FR-14 ("keep everything"), FR-17 (the recommended option moves 12 of 80 lines), FR-20 (a confirmed list stays, marked).
- **Missing:** AD-6 has the rules core return a candidate for everything "the data calls for". The flow after every change recomputes the candidates and reconciles. After a leave-as-is choice, or any option that leaves the condition true, the data still calls for the decision. Nothing carries "settled" into the recompute, and AD-1 limits the core's inputs to a dataset, a context and settings. A story built to AD-6 raises the shipping rule again seconds after Sam keeps 21 days.
- **Line for AD-6:** "A kind with a settled candidate gets no new candidate before a reset. The shell passes the settled kinds in with the context; the core reads no table for them. The only ways back are the three named here. A confirmed job that stays in the strip keeps its record, marked confirmed."
- **Line for AD-3:** add "the settled kinds" to what the context holds.

#### H2. A KPI read cannot take an as-of date

- **Reference:** FR-1, third consequence ("The next-expiring-lot call and the KPI reads also accept an as-of date"). Handoff section 6, "Time", second bullet. Build steps 0 and 1.
- **Missing:** AD-5 builds each cube for the one active as-of date. AD-4 makes the product's KPI the only owner of a tile's figure. A KPI read that names another date has no route. A rebuild would change what every other reader sees, against "Reads never change data".
- **Line for AD-5 (recommended):** "A KPI read takes an as-of date only when it is the active one. Another date answers the error `as-of-not-active`. The next-expiring-lot call takes any date, because it reads the rules core." Add FR-1 to the asks.
- **Or:** "A KPI read for another date is answered by the rules core, never by a rebuild." This needs every KPI to have a second route under AD-21(b).

#### H3. Nothing says what makes a build step "present", or how a step is cut

- **Reference:** PRD section 9 ("Each build step is complete on its own"; "A build step that is not complete with its tests is cut"; "Cuts come from the end"), section 9.2, FR-4 (two decisions with step 2a, five with step 3), FR-18 (the strip's count by step), FR-27 (the KPI set by step), addendum section 6 on step 2b.
- **Missing:** AD-2 finds plug-ins by scan. AD-23 lets a step's lanes merge one at a time. AD-14 has the status call list the steps present, and does not say how that list is worked. So one merged kind of step 3 shows on the decision list while the step is incomplete, and a lane of step 4 can merge before step 3 is whole. No rule gives the way to cut a half-merged step at the feature freeze. AD-21 keys the expected answers by dataset and date only, yet the expected list, strip and KPI set differ by step.
- **Line for AD-14 or AD-23:** "Each plug-in names its build step. One file lists the released steps. Only the release owner edits it, when a step's last lane has merged with its tests. The scans, the status call, the generators and the expected-answer checks ignore a plug-in whose step is not listed. Cutting a step is leaving it off the list. A step is listed only when every step before it is, except 2b and 6 (PRD section 9.2)."
- **Or:** "A step's lanes merge into the step's own branch. The step reaches the main branch whole, with its tests."
- **Line for AD-21:** "Expected answers are keyed by kind and by KPI, so a check covers what is present."

#### H4. The package's contents omit the data, and no job tests the IPM path

- **Reference:** FR-35 ("installs everything that runs inside the product's instance ... on an instance with no data loaded"; afterward the four tasks, the decision list and the reset work). Handoff section 6, "Packaging and extras". FR-30 (the recorded sample loads at install and reset). FR-48 (task checks read the expected answers). Addendum section 6: IPM from build step 0, "right by construction".
- **Missing:** AD-17 lists what `module.xml` holds: the classes, the two applications, the screen's bundle, the Python packages and the installer calls. It leaves out `data/` (the supplied dataset with the bill of materials, the second dataset, the recorded sample) and `expected/`. The reset and the task checks read both. If the Dockerfile copies them outside the package, the two installs differ, which AD-17 exists to prevent. No CI job installs the IPM way (no hook, no environment values, package defaults only), and FR-35 has no lane under "What can run side by side". The working log records a lesson that a production cannot start inside the package manager's transaction, while AD-10 makes the first reset a message to a production item.
- **Line for AD-17:** "The package also carries `data/` and `expected/`. The reset reads them from where the package put them, on both paths. From the skeleton on, a CI job installs the package the IPM way into a bare container of the required image, with no hook and no environment values, and runs tier 2 against it. The first reset runs after the package manager's transaction has ended."
- **Line for the side-by-side table:** add "publishing the IPM package" to the lanes of step 3.

#### H5. The recorded storm warning would close by the clock

- **Reference:** FR-22, last consequence. FR-30, third and fourth consequences. FR-26 (the README's step and task check 3 run on the recorded sample). Build step 1.
- **Contradiction:** AD-19 says a warning's issue "closes when its condition passes", for every warning. AD-20 stores each reading with its real time. Read together, the recorded sample's humid period is in the past, and the reconciler withdraws its issue. FR-22 says a storm warning from the recorded sample stays until a reset. FR-30 says the sample is read against the time it was recorded, not against the clock. AD-20's "Prevents" names the risk; no rule states the answer.
- **Line for AD-20:** "'Now' for the recorded sample is the time it was recorded, held with the sample. Its humid period never passes; only a reset removes its record and its issue. 'Now' for live readings is the clock, read by the weather feed and passed to the rules core."
- **Line for AD-19:** add "except the recorded sample's (AD-20)".

### Medium

#### M1. A feed arrival is not a change, so nothing rebuilds its cubes or orders it against changes

- **Reference:** FR-27 (the KPI "humidity now with the forecast peak", step 1). FR-26 (one live issue per humid period). FR-31 (the health view as a cube and a KPI). FR-30.
- **Missing:** AD-5 rebuilds cubes after a change, at reset and when the minimum days change. AD-10's list of changes holds no feed arrival. AD-20 does not say who writes the `OcuHumidPeriod` records or when. So the humidity KPI and the health KPI go stale between changes, a new live humid period waits for the reconciler's timer, and the weather service can write, build and reconcile while the change item does the same.
- **Line for AD-20:** "A feed arrival is a message to the change item. It stores the readings and the feed event, works the humid periods, rebuilds the feed's cubes, reconciles and moves the state version. It is a change, not an action: it does not start the demo's timer or count for the five-minute rule."

#### M2. More than three things must read the clock

- **Reference:** FR-31 (errors over the last 24 hours; stale after 3 hours). UJ-2 and FR-30 (the last good reading "says how old it is"). FR-37 (acted in the last five minutes; when the offer returns). FR-22 (a live humid period that has passed).
- **Missing:** AD-3 allows three readers and fails the build on any other. The health view's window, the stale label, the five-minute rule and a live warning's passing each need the real time.
- **Line for AD-3:** "Real time is read through one clock class in `OcuDocket.Core`. Its callers are the feeds and their health view, the timestamps of the log and of feed events, and the demo's timer and five-minute rule. Nothing that computes from the dataset may call it. The CI check allows these callers only."

#### M3. How the dashboards open on a local install is undecided

- **Reference:** PRD open question 9 ("On a local install, Sam's sign-in should carry over to them"). FR-29 (step 1: the dashboards open on a fresh install with no manual setup). Handoff section 4, task 4 (the IRIS BI setting on the namespace's web application).
- **Missing:** AD-24 decides the online demo only, and arrives with step 2a. FR-29 is step 1 and local. AD-16 says the account Sam signs in with holds no role of its own, so that account cannot open a dashboard, and nothing says which account can. The viewer is served by an application outside AD-16's "same two applications". Turning on IRIS BI there is a change to a shipped setting that AD-8 does not list. A dashboard session takes a license unit on a local install too.
- **Line for AD-16:** "Dashboards open the same way on every install: under the viewer-only role of AD-24, with no second sign-in. The installer turns on the IRIS BI setting of the product's own web application. With the poll interval, these are the only two changes to shipped configuration. Step 1, task 4 owns the viewer path; the online demo adds only the proxy rule."
- **If the untested "no sign-in" path fails in step 1:** "The README gives the dashboard's sign-in (FR-29), and that account holds the viewer-only role and nothing else."

#### M4. Ask 2 is incomplete: the "getting ready" minute touches more requirements

- **Reference:** FR-10 (a failed action: "the decision stays on the decision list and can be approved again"). FR-12 (the remainder appears as a new decision). FR-32 (the ask says "after an install" and does not cite it). FR-43 (an Approve from the MCP server of a decision that is getting ready). FR-47 and SM-3 (the route with a reset in 7 minutes was sized on a 60-second reset; addendum section 5.6).
- **Contradiction not listed:** by AD-6 a failed decision does not stay: a new record with a new uid replaces it, and Approve returns about a minute later.
- **Line for the asks, item 2:** add FR-10, FR-12, FR-32, FR-43, FR-47 and SM-3.
- **Line for AD-7:** "An Approve of a decision that is getting ready is refused with the code `not-ready-yet`, on every channel."

#### M5. When an open decision's figures move, the product's option records go stale

- **Reference:** PRD section 4.3, description ("the product holds the issue, the options, and the recommended option"). FR-11. SM-8. AD-15's own "Prevents".
- **Missing:** AD-6 takes a decision's figures and options from the candidate, and every change recomputes the candidates. The option records in the product were written when the analysis ran. No rule says whether the reconciler runs the analysis again when the figures or the recommended option move (cost: another minute of "getting ready" after each such action) or leaves the product's records as raised.
- **Line for AD-7 (recommended):** "The product's option records hold the options as raised and are not rewritten. The candidate holds the figures now. Option numbers are fixed per kind." Add PRD section 4.3 to the asks.
- **Or:** "When an open candidate's recommended option changes, the reconciler runs its analysis again."

#### M6. AD-22 narrows "Tested against the real thing", and the ask is not listed

- **Reference:** PRD section 5, last item. Section 9.1. Addendum section 6 ("The install the jury runs must not be the less tested of the two").
- **Contradiction:** the PRD wants every consequence a program can check tested against a live instance, on every change. AD-22 says a rule's test never starts an instance, tier 3 is a small fixed set, and tier 3 and Browser run on merge. Also, only tier 3 names both sign-in settings; no rule says which one tier 2 and Browser use.
- **Line for AD-22:** "Tier 2 and Browser run with sign-in on, the jury's setting. Tier 3 and one Browser pass also run with it off."
- **Line for the asks:** "PRD section 5. A rule's consequence is tested with no instance. The live instance proves the same figure once, through the API read (tier 2) and AD-21. Tier 3 and Browser run on merge."

#### M7. The predefined accounts

- **Reference:** Handoff section 6, "What the installer must do", first bullet. FR-38 ("The online demo's passwords are not the defaults"). PRD open question 10.
- **Missing:** the spine creates a service account and Sam's account, and never says what happens to the predefined accounts. A story that follows the handoff clears the forced password change, which makes the default passwords work, on the demo too. The working log notes that the service account cannot reach the data model API, so some installer calls need another identity, and nothing says which.
- **Line for AD-17:** "The installer leaves every predefined account as the image ships it. A call the service account cannot make runs in-process as the installing user, never over HTTP with a predefined account's password."

#### M8. Which action changed a figure has no owner

- **Reference:** FR-48, fourth consequence (the task check "shows the figure now beside it and names the action that changed it"). FR-11 (each figure an action changed is marked).
- **Missing:** the task checks are built in step 1 and the actions in steps 2a and 3. The flow after every change has no step that records which figures moved. Each action's lane would attribute a change its own way, or not at all.
- **Line for AD-10:** "After each change, the change item compares every baseline figure before and after, and records which moved against the log entry. The task checks and the marks on changed figures read that record."

#### M9. A settled decision "as it stood" has no home

- **Reference:** FR-23, fifth consequence. Handoff section 5, rule 6.
- **Missing:** AD-6 keeps the old candidate as history, the flow recomputes candidates after every change, and AD-13's three homes name no snapshot. A story could rebuild a settled decision from today's data.
- **Line for AD-6:** "At Approve the candidate record is frozen with its figures and options as shown. A closed candidate is never recomputed. The log entry opens it."

#### M10. The MCP server's sign-in, its channel, and the amount rule

- **Reference:** FR-44 (the MCP server signs in with the account in its configuration). FR-23 and FR-43 (the channel). Addendum section 6, "The sign-in". FR-43 against FR-9 (the MCP server always repeats the amount; the screen asks only at a large amount).
- **Missing:** AD-25 does not say how the MCP server signs in or when its session ends. AD-16 has the server set the channel "from the client that called" and names nothing that tells the two clients apart. AD-25 says the MCP server holds no rule, so the API must apply FR-43's rule, by a channel it cannot yet know.
- **Line for AD-25:** "The MCP server signs in through the contract's sign-in call with the account in its configuration, states its channel there, holds one session and signs out when it stops. A session's channel never changes."
- **Line for AD-9:** "Every Approve carries the option's amount, on every channel, and the API refuses one that does not match. Below the large amount the screen sends it without asking."

#### M11. The MCP server's lane opens too early

- **Reference:** PRD section 9.2 ("It can be built beside steps 3 to 5"). Section 9, dates (go or no-go on December 13). SM-C3. Handoff section 7.
- **Mismatch:** "What can run side by side" puts the MCP server among the lanes that open after the step 2a contract story, beside the must-ship features.
- **Line:** move "the MCP server" to the "Step 2a" row, and add under the table: "A lane of a planned step never takes a runner or an instance that a must-ship lane is waiting for."

### Low

| # | Reference | What is missing or contradicted | Line for the spine |
| --- | --- | --- | --- |
| L1 | Open question 15; FR-3 | How long an idle session lasts is not fixed. The same value bounds the sessions that tests and the canned request leave behind. | AD-16: "An idle session ends after the application's timeout, which the installer sets. The next call answers `session-ended`." Add to the confirm table: many sign-ins by one account with no sign-out. |
| L2 | Open question 11; ask 5 | Ask 5 says question 11 is under Deferred. No row names it. | Deferred, the assistant's row: "and whether the demo shows the canned request's output (PRD open question 11)". |
| L3 | Ask 1; addendum sections 1, 5.2, 6 | FR-39 is cited but does not change. Three addendum texts change and are not cited. | Ask 1: drop FR-39 as a change, note that AD-21(c) meets it, and add the three addendum places. |
| L4 | Ask 4; FR-18 | FR-18 does not require the decision call for a job. | Ask 4: "FR-18, as a clarification: a job is backed by an issue and its Confirm goes through the change item." |
| L5 | FR-41, third consequence | "Every call needs the account's sign-in" against AD-16's two exempt calls. | Asks: "FR-41. The sign-in and status calls answer with no session on every install." |
| L6 | PRD section 6.1, sixth bullet | "No direct write to the product's tables" against the reset's direct delete. The handoff prescribes the delete; the PRD's sentence has no exception. | Asks: "Section 6.1. The reset removes the product's run-time records by direct delete (AD-8). The rule holds for every action." |
| L7 | FR-32, second consequence | "Reports each check as it passes" and "a failed check stops the install with a plain message that names the check". The hook writes nothing to standard error and the wrapper holds no logic, so the checks have no way out. Only a ready marker exists. | AD-17: "The installer writes one line per passed check to a progress file, and a failed marker that names the check. `install.sh` prints the lines as they appear and stops at the failed marker." |
| L8 | FR-33 ("The other settings are set at install"); FR-39 ("one configuration value"); section 3 (the horizon "is set with the dataset") | AD-17's configuration list omits the six install-time settings. AD-3 makes the dataset and the default as-of date two values, while FR-39 chooses a dataset with one. | AD-17: "Each dataset folder carries a manifest: its snapshot date, Monday date and horizon. The default as-of date is the manifest's snapshot date unless a configuration value overrides it. The install-time settings of FR-33 are configuration values too." |
| L9 | FR-13 ("stays until Sam changes it again"); FR-23 | What a restart does on a local install is not said. AD-24 has the demo's start hook end in a reset; the working log words that for every install. | AD-17: "On a restart with the same version the hook installs nothing and keeps the state. Only the demo setting ends every start in a reset." |
| L10 | FR-34 ("says that a reset is in progress"); FR-37 (a visitor who had the screen open across a reset) | No rule covers a read during a reset, or how the screen tells a reset from another change. | AD-14: "The status call states the instance's state (ready, resetting) and a reset count. While resetting, every other call answers one stable code." |
| L11 | FR-39 (the generator runs in Embedded Python inside the instance; expected values worked outside the rules) | `python/ocudocket_tools/` is in the source tree and not in the layer table. Nothing says who calls it, whether the package carries it, or that it may not import the rules core. | AD-1: "`ocudocket_tools` is called through `OcuDocket.Rules`, ships in the package, and imports nothing from `ocudocket`." |
| L12 | FR-32 ("from the repository ... nothing beyond Docker and the repository") | "The release tree" is not defined against the repository a juror clones. "Generated files: never committed" pulls the other way for the bundle. | AD-18: "The release tree is the default branch of the public repository. CI commits the built bundle there and nowhere else." |
| L13 | Handoff section 5, rules 1, 2, 3 and 10 | Four halves are carried by reference only. | AD-9: "The process fills the analysis record the product created for the run." AD-7: "It clears an issue stuck in 'workflow action triggered' by reporting the result again." The table row for `OcuDocket Workflow`: "its role has no users". AD-1: "The adapter never calls the product's inventory prediction." |
| L14 | Addendum section 8; FR-45, last consequence | The executor checks the references a row makes, not the rows that refer to it (the API deleted a line that a shipment line refers to). A failed Undo is not named. | AD-11: "A delete is refused when another row refers to the row. An Undo is applied with a journal of its own, so a failed Undo is put back the same way." |
| L15 | PRD section 5, "No model, no key"; section 6.3; glossary ("It is not part of OcuDocket") | No rule says the tests of `assistant/` run with no key. The layer table lists the assistant demonstration among OcuDocket's layers. | AD-25: "Every automated test, the assistant's included, runs with no key and a stubbed model. `assistant/` is not part of OcuDocket." |
| L16 | FR-43, last consequence | The tool "returns the current decision list" after a refusal, against "each tool wraps one call of the contract". | AD-25: "except Approve, which follows a refusal with the decision-list call". |
| L17 | FR-10 and FR-45 (the tests of each action); FR-39; FR-34 | Per-action failure and Undo tests would be written lane by lane. The second dataset's lane opens after step 2a but needs step 3's kinds. FR-34's person-facing reset command and its "in progress" state have no lane in step 2a. | AD-22: "The forced-failure test and the Undo test are each one tier 2 test that runs over every kind the scan finds." Side-by-side table: add "the reset command" to the step 2a lanes, and mark the second dataset as "after step 3's kinds". |
| L18 | Handoff section 5, flow item 2; FR-24 | Internal: AD-1 says no code outside `OcuDocket.Product` names a product class, yet the analysis process in `Flow` and a cube's source in `BI` must. The CI check would fail them. | AD-1: "The check allows a superclass or message class of a production item in `Flow`, and the source class of a cube in `BI`." |
| L19 | Handoff section 6, "Data traps"; FR-27 (lines of quantity 0 left out) | No AD names where a data trap is handled. AD-4 gives two routes, so each trap is handled twice. | AD-4: "A dataset trap is handled once in the readers of `ocudocket_io` and once in the cube that needs it. AD-21's file holds the figure that proves both." |
| L20 | FR-34 (everything an action added is gone); AD-2 | AD-2 has no row for what a reset clears or what the baseline records, so a later step's table or custom object joins the reset by editing it. | AD-2 table: "What a reset clears and what the baseline records: declared in the owning area's declaration class." |
| L21 | Handoff section 4, task 1 (one member key per KPI condition) | Superseded by a test the working log records; the spine says nothing either way. | AD-5: "A KPI condition may use a set or a range; this was tested." |

---

## 7. Build steps: the spine's ownership tables against PRD section 9

Every row of "Product-side things", "API areas" and "Seams" was compared with the PRD's table. All match except these.

| Item | PRD section 9 | The spine | Finding |
| --- | --- | --- | --- |
| The MCP server | Step 6, beside steps 3 to 5 | A lane after the step 2a contract story | Mismatch (M11) |
| The IPM package (FR-35) | Step 3 | From step 0 (AD-17); no lane in step 3 | No owner for publishing or for a test of the IPM path (H4) |
| The reset (FR-34) | Step 2a | The skeleton (AD-12) | Earlier by design. The person-facing command and its "in progress" state have no lane in step 2a (L17). |
| `OcuSetting` | Settings in step 2a | The skeleton | Earlier by design: a seam. The settings surface is step 2a, which matches. |
| The second dataset (FR-39) | Step 5 | A lane after step 2a | It needs step 3's three kinds to raise "one decision of each of the five kinds" (L17) |
| The dashboards (FR-29) | Step 1 | Step 1, task 4; the only decision on how they open is AD-24, step 2a | Owner of the viewer path is split (M3) |
| Contract stories | Not a PRD matter | AD-23: every later step opens with one. The side-by-side table shows them for steps 1 and 2a only. | Internal: say whether steps 2b to 6 open with a contract story (for `undo` and `as-of`, `OcuPackListLine`, `ocuChasedTime`, `feeds`). |
| A half-merged step | "Complete on its own"; cut whole | Lanes merge one at a time; plug-ins are found by scan | H3 |

Requirements with no owner in the spine, by design: FR-46's internals (Deferred), step 5's "polish from a full walk of the guide", and the README.

## 8. Checked and found covered

- **PRD section 6.1, where data may live and how it changes:** AD-11 and AD-13. The one exception is the reset's direct delete (L6).
- **All-or-nothing actions:** AD-11, with tier 2 applying a plan through the executor (AD-22).
- **FR-10's 10 seconds:** AD-9 (the call returns after about 5 seconds) and AD-5 (0.2 seconds for the cubes).
- **FR-26's two minutes:** AD-12 ends the reset in a reconcile, and AD-7 raises the issue then. A warning has no workflow task, so it does not wait for the stamp.
- **FR-32's five minutes:** AD-17 and AD-18. The x64 time is untested and owned by the skeleton's first story.
- **FR-34's 60 seconds:** AD-12 (6 to 9 seconds), with ask 2 for the further minute.
- **The two sign-in settings:** AD-16, AD-17, AD-22 (see M6 for the tiers).
- **What the online demo exposes:** AD-24.
- **No network, and bundled typefaces:** AD-18 and AD-20.
- **A later step's surface is absent, never disabled:** AD-14 (see H3 for how "present" is worked).
- **Step 2a complete without Undo or the date switch:** the API areas table puts `undo` and `as-of` in step 2b, and the journal that Undo replays arrives with step 2a.
- **PRD section 8, the non-goals:** the spine makes none easier to break. Two notes: the assistant demonstration sits in the layer table (L15), and the roles in AD-16 and AD-24 are technical ones, not roles for people.
- **Counter-metrics:** SM-C3 is touched by M11. SM-C4 is supported by AD-18 (CI installs the release tree from the first story).
- **PRD section 6.3, public text:** carried by the conventions table. **Section 6.4, cost:** the server's price is deferred to the owner; the daily cap, the key and the switch are in AD-25.
