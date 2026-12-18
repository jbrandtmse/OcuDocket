---
title: "Review of the spine's update of 2026-11-30: consistency"
status: final
created: 2026-11-30
reviewed: ARCHITECTURE-SPINE.md (updated 2026-11-30), upstream-changes.md
against: simplifications.md, simplifications-rulings-2026-11-30.md, addendum.md, prd.md, EXPERIENCE.md, DESIGN.md
---

# Review of the spine's update of 2026-11-30: consistency

**Verdict.** Every decision and ruling is carried, no removed mechanism survives as a rule, and every cited E-number says what the spine claims. The removals left eight holes that two lanes would fill differently, the spine has five real inconsistencies of its own, and `upstream-changes.md` has ten rows that misstate the PRD or leave the change unclear and misses about 25 places.

**How this was done.** By reading only. Nothing was run, no container was started and no document was edited. Where a finding rests on an inference and not on a text, it says so.

**Bullets are counted** from the first bullet under "Rule" of each AD, so "AD-12 b6" is the sixth bullet of AD-12.

**Severity.** High: two lanes will build different things, or the demo breaks. Medium: a lane has to guess. Low: wording, a stale citation, a harmless leftover.

## Part 1. Did every decision and ruling land?

| Item | Where it landed | Verdict |
| --- | --- | --- |
| D-1 The reset is a saved copy, restored | AD-12 b1 to b8; AD-10 b7; AD-14 b4, b5; AD-22 b4; AD-24 b3, b5; `reset.sh`; Deferred (the two intervals) | Landed. "The last change" is not defined (C-1) |
| D-2 One sign-in everywhere, by tokens | AD-16 b1 to b6, b8; AD-14 b6; AD-25 b2; AD-8 b6; Seams (the two applications, the sign-in screen) | Landed. The demo setting's parts have no owner (C-4); the login path is drawn under `/v1/` (C-3) |
| The ruling on the demo's sign-in (brake off on the demo only; no shipped account signs in; the release test) | AD-16 b7; AD-24 b7 | Landed |
| D-3 The as-of date is set at install | AD-3 b2; AD-12 b8; AD-17 b7; AD-21 b1, b2; AD-5 b5 | Landed. "Active as-of date" is a leftover word (L-4) |
| D-4 Each decision is raised once | AD-6 b4; AD-27 b5, b8; AD-7 b4 | Landed. A refused or failed Approve after the product's call is not closed off (R-1) |
| D-4, FR-10 in the same edit | AD-27 b8; upstream FR-10 row | Landed |
| S-1 Main consequence, with the two added tests | AD-22 b1, b2 | Landed. The ruling's "public-text check stays a release check" has nothing to carry: the spine never held one |
| S-2 A later step only adds | AD-14 b7, b8; API areas ("step 4 adds soft goods"); AD-23 b7 | Landed |
| S-2 condition: "humidity" in the line and in the product issue's title; task check 3 and the README name it "Task 3, humidity alerts: the storm warning" | The line: upstream FR-22, FR-26 row. The issue's title and the name: nowhere | Partly. Missing (U-1) |
| S-3 The guide, with its three changes | Spine: only AD-22 b2 (the two routes) and Seams (the guide strip). Upstream: FR-47 row, S4 row, SM-3 row | Upstream only, which fits. Four details are missing there (U-12) |
| S-4 One designed width | AD-18 b2 | Landed |
| S-5 No Undo; the Settings change stays | AD-11 b5; AD-10 b4 | Landed |
| S-5 conditions: the large-amount question stays; the README says there is no Undo | AD-10 b4, AD-18 b4; upstream section 3, row 1 | Landed |
| S-6 A sentence is one string | AD-15 b3 to b5 | Landed |
| S-7 A smaller second dataset, with its conditions | AD-21 b5; AD-12 b9; `python/ocudocket_tools/`; Deferred; "What can run side by side" | Landed. Whether the generator still runs inside the instance is not said (U-9) |
| S-8 No assistant demonstration | AD-25 b5; AD-24 b2 | Landed |
| S-9 Task checks compare with the expected answer only | AD-4 b6 | Landed. No signal is named for "an action has changed it" (R-3). The condition "must not read as a mismatch" is in neither file (U-13) |
| S-10 One refusal, a plain refresh | AD-10 b5; upstream UX "States for conflicts and failures" | Landed. Half of the condition is missing upstream (U-13) |
| S-11 One failure notice | Conventions, "Errors"; upstream section 5 row and UX row | Landed |
| S-12 One list behind each decision | AD-4 b5; AD-28 b1, b2; upstream section 3, row 3 | Landed |
| S-13 A job is confirmed whole | AD-19 b2, b4 | Landed. What the pack-first list now is, is not said (C-11) |
| S-14 Native controls | AD-18 b4; upstream UX "Keyboard and screen reader" | Landed |
| S-15 Task checks belong to the guide; FR-3 "with the guide on" | Upstream: section 3 "Task check", FR-3, FR-48, S9 and S10 rows, section 3 promises | Upstream only, which fits: no architectural rule follows |
| S-16 Follows the device | AD-18 b3 | Landed |
| S-17 A settled decision from one stored copy | AD-9 b5; AD-13 table | Landed |
| S-18 "Value on order for covered parts" is not a KPI | AD-4 b3; upstream SM-8 row and promises | Landed. The moved-figures rule was not adjusted (R-2) |
| S-19 The pack list with its log entry | AD-13 b3 and table; no pack-list object in the product-side table | Landed. AD-13's "Prevents" still says the opposite (L-2); the path to the log is unnamed (R-6) |
| S-20 Only the tokens are generated | AD-18 b5 | Landed |
| S-21 No paging | AD-14 b9 | Landed. Missing from the UX table (U-11) |
| S-21 Absolute times | AD-15 b5 | Landed. FR-30 and UJ-2 still promise an age (U-3) |
| S-21 The health view, in the idea's words | AD-20 b5; upstream FR-31 row | Landed. Missing from the UX table (U-10) |
| S-21 No container for the MCP server | AD-25 b3; upstream FR-44 row | Landed |
| S-21 No pre-check for a dashboard | AD-24 b3 | Landed. Missing from the UX table (U-11) |
| S-21 Chromium by program; hand checks with Safari on a Mac | AD-22 tiers and b5 | Landed |
| S-21 Sizes in rem | Conventions, "Screen" | Landed |
| S-21 Text at 200% checked on one view by hand | Nowhere | Missing. Add it to AD-22 b5 |
| S-21 Drop the extra states of task checks 2 and 3 | Nowhere | Missing (U-11) |
| S-21 Examples for the main calls | Upstream FR-41 row | Upstream only, which fits |
| P-1 The IPM package in step 0 | AD-17 b8; Seams (the IPM install job) | Landed. Four places in the PRD are not listed (U-5) |
| P-1 The health view's lane and the cut order | AD-23 b7; "What can run side by side" (after task 3) | Landed. The step switch cannot express it (C-2) |
| P-2 The guide's fallback | Upstream FR-47 row, by reference to S-3 | Upstream only, which fits |
| P-3 One-line banners | Upstream UX "Banner slot" | Upstream only. The measurement with a one-line banner and the failure notice's exemption are missing (U-13) |
| P-4 Windows, and `docker compose up -d` | AD-17 b6; Deferred; upstream FR-32 row | Landed |
| P-5 Two seams into the step 1 contract story | Seams: "longest delivery on record" and "the storm warning's settings" | Landed |
| P-6 Open question 3 | Upstream section 11 row | Landed |
| Section 4, the five things to keep | AD-19 b2; AD-10 b4; AD-12 b4 with AD-14 b4; AD-3 b2 with AD-21 b1; AD-16 b6 (E-63) | Landed |
| The rulings' request for the public promises | Upstream section 3: all seven named promises are there | Landed. Nine more are missing (U-14) |

## Part 2. Leftovers of what was removed

### 2.1 What still assumes something removed

**L-1 (medium). AD-24 b6, against AD-8 b4.** "The dashboard application has a short session timeout" was written for OcuDocket's own dashboards application. Dashboards now open under the product's `/csp/sc` (AD-24 b2, AD-16 b8), so this is a third change to a shipped setting, and AD-8 b4 says there are two.
Fix: AD-8 b4: "On the online demo a third is changed: the session timeout of `/csp/sc`." AD-24 b6: "The product's application `/csp/sc` has ..." Or drop the bullet.

**L-2 (low). AD-13, "Prevents".** It still reads "a change kept only in OcuDocket". AD-13 b3 keeps the pack list only in OcuDocket.
Fix: "a change to product data kept only in OcuDocket".

**L-3 (low). Front matter, `binds`.** `FR-1..FR-48` includes FR-2, FR-45 and FR-46, which `upstream-changes.md` removes.
Fix: `FR-1, FR-3..FR-44, FR-47, FR-48`.

**L-4 (low). AD-5 b5.** "The active as-of date" comes from the time when one of two dates was active. The upstream FR-1 row repeats it.
Fix: "the install's as-of date".

**L-5 (low). AD-13 b1.** It cites E-51, "Row IDs are not reset by a reload". Nothing reloads now, and a restore does bring row IDs back.
Fix: keep the rule, drop the citation.

**L-6 (low). AD-14 b5 and AD-3 b3.** The status call still states "the server's time". Its user was the countdown. Nothing counts from now any more (AD-15 b5).
Fix: drop the field, or name what reads it.

**L-7 (low). AD-19 b5.** "A warning from the recorded sample stays until a restore." It is in the saved copy, so it also stays after one.
Fix: "A warning from the recorded sample never closes."

**L-8 (low). `addendum.md`, section 4.** Two rows are superseded and section 5 does not say so: "What a reset keeps: readings from the weather source, feed events and press records" (AD-12 b4 and AD-20 b6 keep nothing), and "The wait for the minute task: show the decision as getting ready" (AD-6 b5).
Fix: add both to section 5.

Nothing else was found. Checked and clean: Undo (the journal serves the put-back only); the date switch; a reset command; the visitor's reset and the demo timer item (no such production item, E-59 is not cited); OcuDocket's own sign-in (E-14 to E-16 and E-19 are not cited); the visitor cookie; generations and the `ready` field (the head is `uid`, `kind`, `subject`, `state`, `issueUid` in AD-6, in the product-side table and in the Seams table); recorded figures and stamps; the part-figure table; the pack-list object; client press ids; typed sentence parts; paging; the assistant (no proxy path, no folder, no stack entry); the dashboards' own application and viewer role (two roles only).

### 2.2 The reverse: what a remaining rule needs and no longer has

**R-1 (high). AD-9 b1, AD-10 b3 and b5, AD-27. A refused Approve can leave a decision dead.**
- The API's only check before it calls the product is "already settled" (AD-9 b1). "The amount moved" is decided by the change item (AD-10 b3), which runs after `completeissueworkflow`.
- By then the product's issue is spent: it closes or moves to an error status (handoff, section 5). D-4 and E-45 say it is not raised again. Generations were what brought such a decision back.
- So one stale press, for example after another visitor changed the minimum days, ends the decision until a restore, and the spine does not say what state it is left in. No reconcile is queued either, because the refused command wrote no candidate.
- A failed or withdrawn candidate is also not refused by AD-9 b1: its state is not "settled".
- The product's behavior here is inferred from the handoff and E-40, not tested.

Fix: AD-9 b1: "The API refuses an Approve unless the head is open and the amount shown still holds, before it calls the product." AD-27: "An Approve that the change item refuses after the product was called leaves the candidate failed." AD-10 b5: name both.

**R-2 (high). AD-4 b3 against AD-4 b7. "Stop buying" now moves no figure.**
- The answer to a command lists "the KPI figures it moved", worked from KPI values (b7).
- "Value on order for covered parts" is no longer a KPI (b3). Canceling or deferring purchase order lines moves none of the KPIs in FR-27.
- So the guide's first decision, which S-3 puts first because it moves a figure, returns an empty list. EXPERIENCE's result notice and the guide's finish both state that figure before and after.

Fix: AD-4 b7: "The answer also carries the approved option's effect, before and after, from the candidate. For 'stop buying' that is the value on order for covered parts."

**R-3 (high). AD-4 b6. No signal for "an action has changed the figure".**
- The recorded figures and the stamps are gone, and b7 says nothing stores what moved.
- A task check then cannot tell a figure an action changed from a figure that is wrong. S-9's condition is that the first must not read as the second.

Fix: AD-4 b6: "The figure counts as changed when it differs from the expected answer and the decision log holds an applied entry. With an empty log, a difference is a mismatch."

**R-4 (medium). AD-6 b5, AD-7 b5, AD-12 b2, AD-17 b4. "Listed" is defined for a decision only.**
- The head's `ready` field went. A decision is listed "once the product has marked its issue as waiting". A job and a warning have no workflow task (AD-19 b1, b5), so by E-47 they should never get that mark (an inference), and no rule says when they are listed.
- The install waits "until every decision is listed". In build step 1 there are only warnings, so the saved copy can be captured before task 3's issue has its analysis.

Fix: AD-6 b5: "A job or a warning is listed once its analysis has ended." AD-7 b5, AD-12 b2, AD-17 b4 and the diagram: "every decision, job and warning".

**R-5 (medium). AD-20 b6 with AD-12 b4. The health view starts over at every restore.**
- The earlier choice kept feed events and live readings across a reset (addendum, section 4). A restore now takes both back to the install.
- On the demo that is as often as every 5 minutes after a visitor acts. The health view (4 bonus points) then shows the attempts since the restore, and the humidity figures show a reading as old as the saved copy until the next fetch.

Fix: AD-20: "The health view says since when it counts: the latest restore. The weather service fetches once when it starts."

**R-6 (low). AD-13 b3, AD-11 b1, AD-9 b5. The pack list has no path to the log.**
A plan holds rows of product objects only, and the log entry keeps the decision "without its rows". Nothing says how the pack list leaves the rules core or who writes it. It is also not one of AD-28's blocks.
Fix: AD-11: "`plan` may also return a record for the log entry. The change item writes it with the entry." AD-28 b2: add the pack list as a block of the step 3 contract story.

**R-7 (medium). AD-12 b6 and AD-24 b1, b5. The host check cannot reach the status call as written.**
The status call is on the API application, which needs a token (AD-16 b1). No account is named for the host check. The instance also publishes no port (AD-24 b1), and the demo diagram draws the check going straight to it.
Fix: AD-12 b6: "The host check asks from inside the container, as the demo's shared account."

**R-8 (medium, an inference). AD-24 b4 against AD-16 b1. The password gate and the token may need the same header.**
The gate was kept from the design in which the screen held a session. A call now carries a token (E-61). If the gate is HTTP Basic, the two share the `Authorization` header: the browser can send only one, and "does not pass the gate's credentials on" would strip the token.
Fix: AD-24 b4: "The gate is not HTTP Basic." Add to the Confirm table: "The gate and the token sign-in together, in a browser | Step 2a, online demo".

## Part 3. Internal consistency of the spine

**C-1 (high). "Change" means two things: AD-10 b1 against AD-12 b6 and AD-14 b5.**
- In AD-10 every command is a change, a feed command and a reconcile included ("Its queue is the order of changes"). AD-5 b3 and AD-7 b1 use "change" for a person's command only.
- AD-12 b6 restores "5 minutes after the last change". If a fetch counts, the demo restores after every fetch, forever.
- Not said either: where the two times are read from, whether a failed or refused press counts, and that nothing is due with the demo setting off.
- AD-12 b6 calls the two intervals "settings". AD-17 b7's list of configuration values does not hold them, and a "setting" in AD-2 is an `OcuSetting` record.

Fix: AD-12 b6: "A change here is a press record whose outcome is applied or failed. A feed command and a reconcile are not. With the demo setting off, nothing is due." AD-17 b7: add the two intervals.

**C-2 (high). AD-23 b4 against AD-23 b7.**
A plug-in "names its build step" and `release/steps` switches steps. The cut order is by lane, and three lanes are not steps: the health view has no step, the soft goods figure is what is left of step 4, and the second dataset and the back-test are both step 5 and are ranked second and fifth. A half-merged soft goods figure would be switched on with the health view.
Fix: AD-23 b4: "Each plug-in names its lane. `release/steps` lists the lanes that are switched on: 0, 1, 2a, the health view, the second dataset, 3, soft goods, the back-test."

**C-3 (medium). "API areas and their owners" against AD-16 b1, b2 and E-61.**
The block puts `login, refresh, logout` under `/ocudocket/api/v1/`. They are the platform's, on the application, so they sit at `/ocudocket/api/`. They are also not in the contract, while AD-14 b1 lets neither client call the API except through the generated client.
Fix: move the line above `/ocudocket/api/v1/`. AD-14 b1: "The contract describes the platform's three calls as well."

**C-4 (medium). "Seams and their owners" has no owner for the demo setting.**
The anonymous file (AD-14 b6), the one-button sign-in, the shared account, the two system settings and the lock on shipped accounts (AD-16 b6, b7) are in files the skeleton owns: the installer, the static application and the sign-in screen. The online demo is a lane with no contract story, so by AD-23 b3 it may not edit them. The two shipped settings of AD-8 b4 have no owner either.
Fix: add to the skeleton's rows: "the anonymous file, the one-button demo sign-in, the demo setting's account and system settings". Give `CallInterval` to the step 1 contract story and IRIS BI on `/csp/sc` to the skeleton.

**C-5 (medium). The install order is stated two ways: AD-12 b2 against AD-27 b2, AD-10 b1 and AD-17 b2 to b4.**
- AD-12 b2 has the install "recompute and write" and build the cubes. AD-27 b2 has the candidate writer run inside the change item, and the product-side table names no other writer of a candidate. AD-17 b3 starts nothing in the production until the package manager's transaction has ended.
- AD-12 b2 ends "the install" with the capture. AD-17 b2 says both paths end in the same installer, and AD-12 b7 says an IPM install has no restore. The capture needs IRIS stopped, so it cannot be the installer's.

Fix: AD-12 b2: "The installer's steps, on both paths, end with the wait. The first recompute and write run as a command once the production is up. The capture and the ready marker are the after-start command's, on the Docker path only."

**C-6 (low). The next-expiring-lot call has two owners.** "API areas": "step 1, task 2". Deferred: "Owned by step 1, tasks 2 and 4", revisited at the "Step 1 contract story". AD-23 b2: the contract story adds the step's API calls.
Fix: "lots/next-expiring | Lots | step 1 contract story; task 2 fills it". Deferred: "Owned by the step 1 contract story".

**C-7 (low). AD-3 b2 against AD-5 b5.** "The as-of date is set at install and nowhere else", and "the next-expiring-lot call takes any date".
Fix: AD-3 b2: "... apart from the date a caller gives the next-expiring-lot call (AD-5)."

**C-8 (low). "Saved copy" names two things.** AD-12: the copy of the instance. AD-21 b5: the reviewed figures of the second dataset, which by AD-21 b1 are files under `expected/`.
Fix: AD-21 b5: "... compared with its files under `expected/`, which a person has reviewed once".

**C-9 (low). AD-23 b6 against AD-17 b6 and AD-18 b8.** "`ci/stack.sh` is the only way a stack starts", and `install.sh` starts the stack, also in CI.
Fix: "... the only way a lane or a test starts a stack. The README's install is the one exception."

**C-10 (low). AD-16, "Binds".** It claims to answer open question 12, how the demo tells visitors apart. Nothing does. D-1 removed the need.
Fix: drop 12 there, and write "12: no longer needed (D-1)" in the upstream row.

**C-11 (low). AD-19 b4. What the pack-first list is.** It has a kind id and no action. Nothing says whether it is still a candidate with an issue (FR-18) or a plain read. Tier 3 asks for "one Confirm for each job".
Fix: AD-19 b4: "It is a job with no `plan`: it has a candidate and an issue, and no Confirm."

**C-12 (low). AD-27 b8.** It covers a decision whose action failed. A job whose Confirm failed has no rule.
Fix: "After a failed action the decision or job stays ..."

**C-13 (low). AD-14 b5 against AD-12 b1.** The status call states the time of the latest restore. The sibling folder holds the reset number and no time.
Fix: AD-12 b4: "... adds one to the reset number and writes the time beside it".

**C-14 (low). AD-13, table.** "The executor only" writes business data. The installer's load also does (AD-8 b3).
Fix: "The installer's load, then the executor only".

**C-15 (low). Three names for one thing.** "`--before` command" (AD-12 b4), "before-start command" (Seams, diagrams, source tree), "the hook" (AD-12 b1).
Fix: "before-start command" everywhere, with `--before` named once.

**C-16 (low). The layer of a declaration class is not given.** Ops runs every declaration (AD-17 b3). If one sits in `OcuDocket.BI`, the diagram has no arrow from Ops to BI.
Fix: AD-2: "A declaration class sits in `OcuDocket.Core` ..." or add the arrow.

**C-17 (low). "Confirm on a running instance" misses one combination.** Spike D ran no tokens and spike E ran no restore. AD-22 b2 tests a restore under an open browser.
Fix: add "A token issued before a restore, used after it | Skeleton".

**Checked and clean.**
- Every cited E-number against `addendum.md`: E-1, E-2, E-5 to E-10, E-12, E-21, E-22, E-25, E-28 to E-38, E-40, E-43, E-45 to E-47, E-52 to E-55, E-57, E-58, E-61 to E-65 and E-67 each say what the spine claims. E-51 is the one stale citation (L-5).
- Every cited D- and S-number, every AD cross-reference, and every named table and section exist and say what is claimed, apart from C-10.
- "Seams and their owners" against "What can run side by side": no seam is created after its first user. The two seams of P-5 are in the step 1 contract story.
- The "may call" diagram against the rules: no arrow is missing or surplus, apart from C-16.
- Owners in the product-side table, the tables' table, the API areas and the Seams table agree, apart from C-6.
- The order listed, capture, ready is the same in AD-7 b5, AD-12 b2, AD-17 b4 and the diagram.

## Part 4. `upstream-changes.md`

### 4.1 Rows sampled against the PRD

Twenty-six rows of the PRD table were read against the PRD's text and against the spine and the rulings.

**Right on both sides (16):** section 3 "As-of date"; section 3 "Channel"; section 3 "Task check"; UJ-1; UJ-4; FR-1; FR-7; FR-9; FR-10; FR-19; FR-21; FR-33; FR-37; FR-38; section 7; section 11, question 3.

**Wrong or unclear (10):**

| | Row | What is wrong | Fix |
| --- | --- | --- | --- |
| W-1 | FR-15, FR-20, FR-21, section 6.1 | FR-20 is the pack-first list, not the pack list. Only section 6.1 says a pack list is custom data | "Section 6.1; FR-15, FR-34" |
| W-2 | Section 3, "Settled" | The entry reads "said of a decision once an option is approved (FR-12)". "Unless undone" is FR-12's, which has its own row | Drop the row |
| W-3 | Section 3, "Reset" | The entry ends "on either as-of date". "The same" keeps that | "..., on the install's as-of date, by restoring ..." |
| W-4 | FR-3 | FR-3 names the tablet on its side only. "Upright" is in section 5, which has its own row | Drop "and upright" |
| W-5 | FR-11 | "Now reads" names the decision that leaves. "The rest stays" does not say whether it still leaves. It does (AD-27 b6) | "A decision whose condition no longer holds still leaves" |
| W-6 | FR-12 | "The remaining shortfall is stated in the decision's result" is in neither the spine nor the rulings | Keep it, and mark it as a new UX rule |
| W-7 | FR-27 | The on-time tile narrowing with step 3 is EXPERIENCE's rule, not FR-27's | Move it to the UX table, where it already is |
| W-8 | FR-34 | The "starting fresh" page is the demo proxy's (AD-24 b3). A local install has none | "On the demo a 'starting fresh' page; on a local install the failure notice" |
| W-9 | FR-47 | The pinned line, "More to try" and the progress rules are EXPERIENCE's. What FR-47 states and loses is its fourth consequence, the rule for the named decision, and the "route with a reset" in its eighth | Name those two |
| W-10 | Section 11, questions "1, 7 to 15, 17, 18" | Question 11 is in the range and has no answer | "11: no. The MCP server is not on the demo (AD-25)" |

### 4.2 What the spine contradicts and the file does not list

**In the PRD**

| | Where | Now reads | Becomes | Why |
| --- | --- | --- | --- | --- |
| U-1 | FR-22, FR-26, section 7 | (the S-2 condition) | The product issue's title contains "humidity". Task check 3 and the README name it "Task 3, humidity alerts: the storm warning" | S-2 |
| U-2 | Section 2.1; section 10, the jury's table, "Usability" | "with no sign-in" on the online demo | One button | D-2 |
| U-3 | FR-30; UJ-2, edge case | Humidity data "with its source and age"; "says how old it is" | With its source and its time; a reading 3 hours old is marked stale | S-21, AD-15 b5 |
| U-4 | Section 6.3; section 4.13, description; section 11, question 6 | A model appears in the video and in the assistant demonstration | In the video only | S-8 |
| U-5 | Section 7, bonus table; section 4.9, heading; section 9, table | The health view "build step 4"; the IPM package "build step 3"; step 6 with the assistant | Its own lane; step 0, with publication in the release procedure; step 6 is the MCP server | P-1, S-8 |
| U-6 | FR-11, fourth consequence; FR-13, last consequence | The list stays true after every action | A decision that left and whose condition returns does not come back before a reset | AD-27 b5, D-4 |
| U-7 | FR-14, last consequence; UJ-1 | Sam sees the value on order for covered parts fall | Where it shows, with no tile: the result and the log entry | S-18, see R-2 |
| U-8 | Section 3: "Monday date", "Pack-first list", "Data feed", "Decision log" | "the other as-of date Sam can work on"; "the job that ..."; "and each data load"; "and each Undo" | Each without that clause | D-3, S-13, S-21, S-5 |
| U-9 | FR-39, second consequence; section 7, "Embedded Python" | The generator runs inside the instance | Say whether it stays: S-7 lists it under "Now" | S-7 |

**In the UX documents**

| | Surface or rule | Change | Why |
| --- | --- | --- | --- |
| U-10 | Health view (S18) | The weather service only: errors by type, total errors, total attempts. No row for a data load, no "{n} min ago". It arrives with its own lane, not step 4 | S-21, P-1 |
| U-11 | Lists and task checks | No "Show older entries" in the log, no "25 at a time" in rows or the pack list. Task check 3 has no "being raised" state (AD-7 b5). Task check 4 has no "cannot be opened" state. Which "extra states" of task check 2 go | S-21 |
| U-12 | The guide (S4) | The order itself, not only a reference to it. With nothing open, one line gives the time the list starts fresh. The finish adds that the list has started fresh after a restore. Progress ends with the browser session | S-3 |
| U-13 | Conditions | The S-9 sentence must not read as a mismatch. No reload while the large-amount question is open. The first-view rule is measured with a one-line banner, and the failure notice is exempt. Below 1024 pixels one line says what the screen is made for. Text at 200% is checked by hand on one view | S-9, S-10, P-3, S-4, S-21 |
| | The sign-in (S1) and the dashboard (S25) | No "Every place in use" state. No "It may ask you to sign in" beside the dashboard's link | AD-16 b6, b8 |
| | The decision log (S16) | Say whether the "Your choice" pill goes. Nothing tells visitors apart now | D-2 |
| | Opened decision (S11) row | It removes a "getting ready" state. Neither UX document has one | Drop the clause |

### 4.3 Public promises that change: what the list misses

All seven promises the rulings name are in section 3. These are missing.

| | Was | Is |
| --- | --- | --- |
| U-14a | Sam chooses which expired lots to remove and which shipments to mark; Sam confirms the pack-first list | Confirm applies to the whole list, less the packaging lot. The pack-first list is a list |
| U-14b | The MCP server can run as an optional container, with no Node.js | It runs on the person's machine, with Node.js |
| U-14c | Every API call has a working example | The main calls have one; the contract is published for the rest |
| U-14d | Every consequence has an automated test; both modes of sign-in; four browsers | The main consequence of each requirement; one mode; Chromium by program, Safari and Firefox by hand |
| U-14e | Each signed-in session uses one of the 8 license units; a message when all are in use | The sign-in takes none. A dashboard session takes one |
| U-14f | A change of the minimum days in Settings asks first at a large amount | It asks nothing and is logged |
| U-14g | Nine warehouse KPIs | Eight. The value on order for covered parts is in the "stop buying" decision |
| U-14h | The demo warns 2 minutes before a reset and shows a countdown | No warning. One line gives the time |
| U-14i | Humidity data shows how old it is | It shows its time |

One row is incomplete: "The demo starts fresh 5 minutes after the last change" leaves out "and no later than 30 minutes after the first".

## Counts

| Part | High | Medium | Low |
| --- | --- | --- | --- |
| 2.1 Leftovers (L-1 to L-8) | 0 | 1 | 7 |
| 2.2 The reverse (R-1 to R-8) | 3 | 4 | 1 |
| 3 Consistency (C-1 to C-17) | 2 | 3 | 12 |

Part 4 is not graded: 10 rows wrong or unclear (W-1 to W-10); 9 places in the PRD and 7 in the UX documents not listed (U-1 to U-13 and three unnumbered rows); 9 public promises missing and one incomplete (U-14).
