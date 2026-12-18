# Second-pass check: ARCHITECTURE-SPINE.md (OcuDocket)

- **Date:** 2026-11-29. The spine as saved at 22:30 (742 lines). Line numbers below are from that copy.
- **Scope:** two questions only. Were the critical and high findings of the five first-round reports closed? Did the rewrite leave contradictions inside the spine?
- **Read:** the revised spine, `addendum.md`, the five reports in `reviews/`. The working log's last entry and two PRD lines (FR-18, FR-26) were looked up to confirm one item (S1).
- **Not done:** no style, wording or rationale review, no version check, nothing run on an instance, nothing edited except this file.

## Verdict

All 23 distinct critical and high findings (28 as counted by report) are closed, or deferred with a stated reason. None is open in full. Three are closed with a piece left, and the fixes brought 24 inconsistencies into the text. Eight of those would be met by lanes at the first fan-outs (S1 to S8). The other 16 are settled by one lane or are wrong cites, and each has a one-line fix.

## 1. The critical and high findings

"Left" names what remains and points to section 2.

| # | Finding | Reports | Status | Closed by, and what is left |
| --- | --- | --- | --- | --- |
| 1 | The shared engine has no owner; FR-25 has no home | Adversary C1, rubric H3 | Closed, one piece left | AD-4 bullet 1 (one function per quantity; a kind story adds none; the lot call and the pack-first list share one), AD-4 Binds (FR-25, FR-40), AD-23 bullet 2, the three engine rows of Seams. Left: the next-expiring lot is in no seam row, and AD-4 still says a task check reads a KPI value (S8) |
| 2 | A candidate has no identity and no life; a settled decision is raised again | Adversary C2, PRD H1 | Closed | AD-27; AD-6 bullet 1. Loose end: the subject of a humid period (S11) |
| 3 | The feed and the timed reconcile write outside the change item; the ready stamp moves no version | Adversary C3, rubric H2 | Closed | AD-10 bullets 1 and 6; AD-7 bullets 1 to 3; AD-20 bullet 2; AD-3 last bullet; AD-14 bullet 4. Loose end: who builds the candidate cubes (S6) |
| 4 | Two issue-raising records, fixed by two owners at two times | Adversary C4 | Closed | AD-6 bullets 2 and 4 (two objects, one head); product-side table (the three humidity objects: step 1 contract story); Seams "Issue seam for a warning"; API areas, Humidity row; AD-28. The fix made S1 |
| 5 | A KPI that rests on the rules has no route; cubes are built too early | Adversary C5 | Closed by another route | A Store table, `OcuDocket.Store.PartFigure`, not a custom object (AD-5 bullet 3, AD-27 bullet 2; owner: step 2a contract story). The order is fixed in AD-9's diagram, the seed diagram and AD-12 |
| 6 | The state version: who moves it, what a press compares, whether it repeats | Adversary H6 | Closed | AD-14 bullets 4 and 5; AD-10 bullet 3; `ready` on the head (AD-7, AD-27); Conventions "Ids" and the refusal "an earlier reset" |
| 7 | Commands other than Approve: press record, outcome, who refuses, who is calling | Adversary H7 | Closed, one piece re-opened | AD-10 bullets 1, 2 and 5; AD-16 bullet 3; AD-12 bullet 3; AD-2 "Command" row; Seams, skeleton rows. Re-opened: the visitors' table has another owner (S2) |
| 8 | A change plan knows only "set" | Adversary H8 | Closed | AD-11 bullets 1 and 2; AD-4 bullet 2; Seams "Executor and change journal" |
| 9 | No rule says a decision's payload is the same for every kind | Adversary H9 | Closed, one piece left | AD-28; AD-14 last bullet; AD-19 bullet 3. Left: expected answers and README text are by area, so kind lanes still share files (S3) |
| 10 | Clock times against AD-15 | Adversary H10, rubric H4, UX H-1 | Closed | AD-15 bullets 3 and 4; AD-3 bullet 3; Seams "Text" row; Conventions; ask 12. The fix made S7 |
| 11 | The product boundary cannot be checked; the diagram contradicts the rules | Rubric H1 | Closed | AD-1 bullet 3; the diagram's lead-in; the layer table (declaration base in Core; executor, reset and demo timer in Flow; a tools row). Left: AD-8 bullet 1 still reads "REST and nothing else" (S13) |
| 12 | How a dashboard opens on a local install; AD-8 miscounts the changed settings | Rubric H5 | Closed by another route | An application of OcuDocket's own, `/ocudocket/bi`, under `OcuDocket_Viewer` (AD-16 bullets 1 and 7); the product's applications and accounts stay as shipped (AD-8); the fallback is in the Confirm table. The owner is stated two ways (S4) |
| 13 | The evidence is only in a gitignored log | Rubric H6 | Closed | `addendum.md`, E-1 to E-51, listed as a companion and not ignored by git; AD-16 last bullet for the data model API. Left, low: the queue item and the loader are named by class nowhere (S24) |
| 14 | `@iris-mcp/shared` may not fit | Verify H1 | Deferred with a reason | Deferred row; Confirm row (step 6 contract story); the Stack names the MCP SDK as the base either way; AD-25 bullet 2; AD-16 bullet 5 |
| 15 | The service account cannot create custom objects | Verify H2 | Closed | AD-16 last bullet (E-22); Confirm row (skeleton) |
| 16 | The sign-in account with no role was never signed in | Verify H3 | Closed | AD-16 bullet 7 (`OcuDocket_User`); Confirm row (skeleton); E-20 |
| 17 | A KPI read cannot take an as-of date | PRD H2 | Closed | AD-5 last bullet; ask 5 |
| 18 | What makes a build step present, and how a step is cut | PRD H3 | Closed, one piece left | AD-23 bullet 4 (`release/steps`); AD-14 bullet 7. Left: expected answers are not keyed by what is switched on (S3); `storm-warning` names two steps (S1) |
| 19 | The package omits the data; no job tests the IPM path | PRD H4 | Closed | AD-17 bullets 1 and 2; AD-22, Install tier; Seams (the IPM install job); side by side (publication, step 3) |
| 20 | The recorded storm warning would close by the clock | PRD H5 | Closed | AD-3 last bullet; AD-19 last bullet |
| 21 | "Getting ready" is wider than the asks; how the screen learns "ready" | UX H-2 | Closed | AD-7 bullets 1, 5 and 6; AD-27 bullets 4 and 7; AD-17 bullet 4 (the ready marker); asks 2 and 3. Related: S5 |
| 22 | What the status call carries | UX H-3 | Closed | AD-14 bullet 6. The fix made S7 |
| 23 | Which figures an action changed | UX H-4 | Closed | AD-4 last bullet; the seed diagram; "Baseline figures and moved-figure stamps", step 1 contract story |

No medium or low finding of the first round is reported here except where it is still a hole two lanes meet: the shared `expected/` file (adversary M11), now S3.

## 2. Contradictions in the revised spine

### Met by lanes at the first fan-outs

**S1. `storm-warning` is a step 1 plug-in and a step 4 feature.**
- Step 1: Seams l.656, product-side table l.600, AD-28 l.461, and AD-6 l.177 ("the strip [is] read from every object that carries the head").
- Step 4: AD-14 l.296 (the feature `storm-warning` is present when its step is on), AD-23 l.409 (a plug-in names one step; off means not loaded), side by side l.669.
- The warning module must load at step 1 for task 3's issue. So the feature is present from step 1, and the 2a strip lists the humid period. The PRD puts it in the strip from step 4 (FR-18, FR-26).
- Fix, AD-6 bullet 4: "…from every object that carries the head, for the kinds whose feature is present (AD-14)." AD-14 bullet 7, add: "A kind's module names the step that raises it. Its place in the list or the strip is a feature with a step of its own: `storm-warning` is raised from step 1 and listed from step 4."

**S2. The visitors have two owners.**
- AD-16 l.319 and l.322 (the gate builds the caller and stores the visitor's hash), Seams l.649 and l.650 (the caller and the gate: skeleton), AD-10 l.240 (the press record holds the caller).
- Tables l.621: "Demo state: the timer and the visitors | Step 2a, online demo".
- First users before that story merges: the skeleton's press records, tier 3 with sign-in off, and "Your choice" in the decision log's views, which runs beside the online demo.
- Fix, Tables: "Press records, visitors | Skeleton" and "Demo state: the timer | Step 2a, online demo".

**S3. Expected answers and README text are by area, and a kind is not an area.**
- AD-2 l.128 and l.129 (one file for each area), against AD-2 l.118 ("No story appends to a shared list").
- AD-28 l.463 (a kind story adds a module, a catalog class, a declaration class and tests), AD-21 l.376 (nothing else states an expected figure), AD-23 l.409 (an instance may switch on more steps).
- Every kind and job lane of 2a appends to the Decisions and Strip files, and an area's expected list differs by the steps that are on.
- Fix, AD-2: "Expected answers | One file for each dataset, as-of date and owner (an area or a kind)"; "README text | One file for each area and each kind". AD-28 bullet 3: add "an expected-answers file and a README file". AD-21, add: "A check reads the files of the plug-ins that are loaded."

**S4. `/ocudocket/bi` and `OcuDocket_Viewer`: the skeleton's or task 4's.**
- AD-16 l.317 ("Every install has the same three applications"), AD-17 l.331 (`module.xml` holds the three web applications), Seams l.646 (the install is the skeleton's), AD-23 l.408 (only the owner edits; a later change goes in a contract story).
- Product-side table l.611: "Step 1, task 4", a feature story. Side by side l.667 and l.668: the online demo, which passes `/ocudocket/bi` (AD-24), can start before task 4 merges.
- Fix, table l.611: "`OcuDocket_Viewer`, `/ocudocket/bi` | The dashboards' role and application | Skeleton creates both; step 1, task 4 owns the dashboards and the test in the Confirm table".

**S5. An Approve that is not ready cannot be refused inside the change item.**
- AD-10 l.243: every refusal, "not ready" and "already settled" among them, is decided inside the change item, and a check in the API is a courtesy.
- AD-9 l.208 and l.209 with its diagram: the API calls the product first, and the Approve command reaches the change item only when the product resumes the process. AD-7 l.189: not ready means the product's task is not yet waiting, so nothing is resumed.
- Fix, AD-10 bullet 5: "For an Approve, not ready and already settled are decided by the API from the head, before it calls the product, and written on the press record. Every other refusal is decided inside the change item."

**S6. Two rules for who builds the cubes over candidate records.**
- AD-7 l.186: the reconciler is "the only code that builds the cubes over candidate records".
- AD-5 l.165 (OcuDocket builds "its own cubes" in every change, in a feed message and in the reset), AD-12 l.265 ("builds the cubes"), seed diagram l.561 ("Build OcuDocket's cubes").
- Fix, AD-5 bullet 4: "…builds its own cubes, apart from the cubes over candidate records, which only the reconcile builds (AD-7)."

**S7. The status call reads the clock, and AD-3's list does not allow it.**
- AD-14 l.295: the status call states "the server's time".
- AD-3 l.141: a closed list of callers, and "A CI check fails on any other clock read".
- Fix, AD-3 bullet 3: add "the status call's server time" to the callers.

**S8. The next-expiring lot: no seam row, and a task check that is not a KPI.**
- AD-4 l.150: the lot call (step 1, task 2) and the pack-first list (a 2a job) use one engine function. AD-4 l.152: "A KPI tile and a task check read the product's KPI value".
- Seams l.654 names "stock, the can-ship rule, on-time share" for step 1. API areas l.631 gives Lots to "step 1, task 2". Side by side l.667 and l.668: the pack-first list can start before task 2 merges.
- Fix, Seams l.654: "Engine: stock, the can-ship rule, the next-expiring lot, on-time share | Step 1 contract story". AD-4 bullet 3: "A KPI tile reads the product's KPI value. A task check reads its declared baseline figure: a KPI value or, for task 2, the engine."

### Settled by one lane, but stated two ways

**S9. `OcuHumidityReading` has a second writer, and the reset does not clear what it loads.**
- Product-side table l.599: written by "The feed command".
- AD-12 l.265 (the reset loads the recorded sample; its list of what is cleared leaves the sample out), AD-12 l.267 (never loaded over existing rows), AD-20 l.367 (the sample is stored as `OcuHumidityReading`).
- Fix, table l.599: "The feed command; the reset (the recorded sample)". AD-12 bullet 2: add "the recorded sample's readings" to what is cleared.

**S10. The seed diagram gives every command a journal and a log entry.**
- Seed diagram l.555 to l.565, "Inside every command that changes data".
- AD-10 l.244 (a feed message and a reconcile have no log entry); AD-4 l.155 (figures that moved are stamped "with the log entry").
- Fix, diagram title: "Inside every command from a person". AD-4 last bullet, add: "A feed message stamps with its feed event. A reconcile stamps nothing." (Or "A feed message stamps nothing". One of the two must be written.)

**S11. The subject of a humid period is defined by itself.**
- AD-27 l.448: the subject is "the uid of the part or of the humid period", and the uid is kind, subject and generation.
- Product-side table l.600: `OcuHumidPeriod` is one record per humid period and carries the head, so its uid is the candidate's uid.
- Fix, AD-27 bullet 1: "…otherwise the uid of the part, or the humid period's source and start."

**S12. AD-23 gives the skeleton every seam.**
- AD-23 l.406: the skeleton "creates every seam in the table".
- Seams l.654 to l.660: seven rows are created by the step 1, 2a and 3 contract stories.
- Fix, AD-23 bullet 1: "It creates every seam the table gives it…".

**S13. AD-8 allows REST only, and three rules read by SQL.**
- AD-8 l.197: "For data, KPIs and the issue flow, OcuDocket uses the product's documented REST calls and nothing else".
- AD-1 l.110 (any layer may read a product table by SQL), AD-4 l.154, AD-9 l.210.
- Fix, AD-8 bullet 1: "For every write to data, KPIs and the issue flow…". Add: "Reads by SQL are AD-1's."

**S14. The reconciler is a command in a rule and a production item in a table.**
- AD-7 l.185: "The reconciler is a command (AD-10)… queued… by a timer".
- Product-side table l.606: `OcuDocket Reconciler`, a production item.
- Fix, table l.606: split the row; "`OcuDocket Reconciler` | Production item: the timer that queues the reconcile command".

**S15. A job "stays open", and a confirmed job is not open.**
- AD-19 l.356: "A job stays open while its condition holds".
- AD-27 l.450 and l.452: after Confirm the state is confirmed, and nothing is written while `detect` still returns it.
- Fix, AD-19 bullet 2: "An unconfirmed job stays open while its condition holds. After Confirm its state follows AD-27."

**S16. The step switch is in no seam row.**
- AD-23 l.409: every plug-in depends on `release/steps`, and "no story edits it".
- Seams l.646 to l.653: no skeleton row creates the file or the switch.
- Fix, Seams l.647: "Python packages, bridge, plug-in scan, the step switch and `release/steps` | Skeleton".

**S17. The diagram lacks an arrow from Ops to Text.**
- AD-2 l.132 (the installer creates KPI definitions), AD-21 l.376 (a KPI's definition text lives in the catalog), AD-6 l.178 (every issue shares its KPI's description), AD-15 l.310 (text in the product's issue records comes from the renderer).
- Diagram l.84 to l.86: `ops` may call `flow`, `product` and `store` only.
- Fix, diagram: add `ops --> text`. (Inferred from those four lines. Drop it if a KPI's description is not set at install.)

**S18. "Changes only through the change item", and two writes outside it.**
- Conventions l.480.
- AD-9 l.208 (the API writes the press record), AD-16 l.322 (the gate stores the visitor's hash).
- Fix, Conventions "State": "Changes only through the change item, apart from press records and visitors, which the API writes. Reads never change data."

**S19. The MCP server "signs in", and the assistant demonstration runs where there is no sign-in.**
- AD-25 l.432 (it signs in through the sign-in call), l.435 (the demonstration is on the demo host only).
- AD-16 l.318 and l.319 (sign-in off: no call needs it, and the channel is stated on the call).
- Fix, AD-25 bullet 2: "With sign-in on it signs in… With it off it states its channel on each call."

**S20. A custom attribute's name against the naming rule.**
- Conventions l.473: "Custom objects and attributes start with `Ocu`".
- Product-side table l.604: `ocuChasedTime`.
- Fix, Conventions: "Custom objects start with `Ocu`, custom attributes with `ocu`."

### Asks and cites

**S21. Ask 3 counts three new outcomes, and the spine makes four.**
- Ask 3, l.698: not ready, the amount moved, removed by a reset.
- AD-11 l.255: "failed and not restored, and no further command is accepted until a reset". That refusal is also missing from AD-10's list, l.243.
- Fix, ask 3: "…four more outcomes… and failed and not restored, with no command accepted until a reset (AD-11)". AD-10 bullet 5: add "a failed put-back (AD-11)".

**S22. Ask 12 cites AD-5 for a time AD-5 does not state.**
- Ask 12, l.707: "'Updating…' on a KPI tile lasts under a second (AD-5)". AD-5, l.157 to l.167, gives no time. E-32 does.
- Fix, ask 12: "(AD-5, E-32)".

**S23. Ask 13 rests on a decision no rule holds.**
- Ask 13, l.708: "No web app manifest". No AD and no Deferred row says so.
- Fix, AD-18 bullet 3, add: "There is no web app manifest."

**S24. The queue item and the loader have no name (left from rubric H6).**
- AD-8 l.199 ("the product's own loader") and l.200 ("the product's queue item"). The addendum (E-43, E-50) and the handoff name neither by class.
- Fix, AD-8: name each by class, and the setting by name.

## 3. Checked and found consistent

- **Cites.** Every E-number cited in the spine exists in `addendum.md` (E-1 to E-51, 51 rows). Every AD cited exists (AD-1 to AD-28). Every table and section cited exists: "Seams and their owners", "Structural Seed", the Confirm table, Deferred, addendum section 3.
- **Asks.** Asks 1, 2, 4 to 11 and 14 state what the rules now say. The open-question list of ask 14 matches the "answers PRD open question" lines of AD-5, AD-6, AD-10, AD-16 and AD-24, and Deferred names questions 11 and 16.
- **The diagram.** The arrows the rules need are there: the reset and the declaration base no longer need `flow --> ops`; `api --> product` for the decision call and KPI reads; `flow --> rules --> io` for the weather fetch; `bi --> store` for `PartFigure`; `rules --> tools` for the generator and the back-test. No arrow lets a cube reach the rules core (AD-5). S17 is the one gap.
- **Owners.** The three ownership tables and the rules agree on: the change item, the analysis item and its two halves, `OcuCandidate`, `OcuHumidPeriod`, `OcuFeedEvent`, `OcuSetting`, `OcuPackListLine`, `ocuChasedTime`, press records, the decision log, the journal, part figures, baseline figures and stamps, and the API areas `undo` and `as-of` as areas of their own. The candidate writer is the only writer of candidates and part figures in AD-27, AD-5, AD-20 and the table.
- **Order.** The pipeline is stated the same way in AD-9's diagram, the seed diagram and AD-12 (recompute and write, then cubes, then stamps or baseline, then the version, then a reconcile). Each seam of the side-by-side table is created before its first user, apart from S2, S4 and S8.
- **Names.** Classes, production items, roles, paths, areas and kind ids are the same in the rules, the conventions and the tables, apart from S14 and S20.
