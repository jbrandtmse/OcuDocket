# Adversarial review of the update: ARCHITECTURE-SPINE.md

Reviewed on 2026-11-30: the spine as rewritten that day (753 lines), with `simplifications.md`, `addendum.md` (E-1 to E-67) and `upstream-changes.md`, against the PRD, EXPERIENCE.md and DESIGN.md. Read-only. Nothing was run on an instance. Findings of the first review (`review-adversary.md`) are not repeated, except where the rewrite reopened one, and those say so.

## Verdict

The rewrite removed whole mechanisms (generations, "getting ready", the rebuild, the gate), and most of what it removed took its holes with it. What it added is thinner than what it replaced in three places: what the saved copy holds and when it is taken, what a candidate's record does in each state it can stay in, and what the answer to a command and a task check can know now that nothing is recorded. I found 28 pairs of units that obey every AD and still collide. Four are close to certain and costly, and two of those sit on the guide's own route.

Method: each unit was given the spine, its three companion files, the PRD and the UX documents, and made the most natural choice the ADs allow.

| Severity | Meaning | Count |
| --- | --- | --- |
| Critical | Two real lanes hit it almost for certain. A wrong or lost result on the must-ship route, or work lost in every lane | 4 |
| High | Likely. A wrong behavior a juror can see, or rework across lanes | 6 |
| Medium | Likely merge conflicts, an owner missing, or an inconsistency a juror can see | 12 |
| Low | One lane decides, or cheap to fix late | 6 |

Holes are numbered in rank order: how likely two real lanes are to hit it, times what the collision costs.

## Where the rewrite left a shared thing without a fixed form

| Thing | Named in | Fixed by | First user | Gap |
| --- | --- | --- | --- | --- |
| What the saved copy holds, and when it is taken again | AD-12, AD-17 | Skeleton, once | Every lane's test loop; a step switched on; a release on the demo | 1 |
| The figure a decision moves that is not a KPI | AD-4, S-18 | Nobody | "Stop buying", the guide's named decision | 2 |
| "A change", for the two intervals | AD-12, AD-14 | Nobody | The status call (step 0), the feed command (step 1), the host check (2a) | 3 |
| "The recompute" | AD-10, AD-20, AD-27 | Nobody | The feed command, every command from a person | 4 |
| "An action has changed the figure" | AD-4 | Nobody | The four task checks (step 1) | 5 |
| A record in the states confirmed and failed | AD-19, AD-27 | Half | The strip, the job "Remove expired stock" | 6 |
| The one list of rows | AD-4, AD-28 | Step 2a contract story | Both kinds of 2a, on the same day | 7 |
| The demo setting inside the instance; the anonymous file | AD-14, AD-16 | Nobody by name | The sign-in screen, the online demo, the host check | 8 |
| The `Authorization` header | AD-16, AD-24 | Two owners | The screen's client, the proxy's gate | 9 |
| A token after a restore; the reset number a browser last saw | AD-16, AD-12 | Nobody | The shell, the restore notice, the guide | 10 |
| The names a step and a feature can take | AD-14, AD-23 | Nobody | The health view, the soft goods figure, every screen area | 13, 15 |
| "Listed" | AD-6, AD-7 | Nobody; read from the product each time | The install's wait, the list, the reconciler, Approve | 16 |

---

## Critical

### 1. Code loaded after the capture is undone by the next restore

- **Units:** any feature lane's test loop, and the skeleton's capture and restore. Also: a lane that switches a step on (AD-23); the online demo's story when a release lands on the demo's volume.
- **What each builds:**
  - The skeleton captures once, at the end of the first install, the whole durable folder (AD-12). That folder holds the data and also the compiled classes, the copied Python files, the accounts and the production's settings (E-52, E-58).
  - A lane changes a class, loads the package again on its own instance (the installer "is safe to repeat", AD-17), restarts for the Python files (AD-1), and runs a tier 2 or tier 3 test file, which "starts from a restore" (AD-22).
- **Clash:** the restore copies the saved copy over the live folder, so the test runs the code of the first install. Nothing fails. The lane's change is simply not there, and the test passes or fails for the wrong reason. The other legal build has the repeated install capture again: the copy is then taken from a used instance (settled decisions, a log, live readings), and every later restore returns that. A step switched on after the install has the same two outcomes: its custom objects, KPIs and candidates are reverted, or the copy is retaken from a used state. On the demo, a release loaded onto the existing volume is gone at the first restore, 5 minutes after the first press.
- **Slips past:** AD-12 ("then captures", with no word on a second time), AD-17 (safe to repeat; a version gate with no stated effect), AD-22, AD-23 (a step switched on "through its configuration"), AD-1.
- **Fix:**
  - AD-12, add: "The saved copy is taken once for each install, as its last step, and never on a later start. It holds the classes, the Python files, the accounts and every setting, so nothing is loaded, created or set on an instance after its capture, by any story or script, except as the next line allows."
  - AD-17, add: "`ci/stack.sh reload` is the only way new code or a newly switched step reaches an instance that has a saved copy: it restores, loads the package, runs the install from 'recomputes and writes' on, and captures again. The after-start command stops with a plain message when the package's version differs from the installed one and it was not started by that script. On the demo, a release is a new volume."

### 2. The guide's decision moves no KPI, so its result has no figure

- **Units:** the stop-buying kind story, the change item's list of moved figures (step 2a contract story), and Part 1 of the guide.
- **What each builds:**
  - The change item lists "the KPI figures it moved", by reading the KPI values before and after (AD-4, last bullet).
  - Stop buying moves "value on order for covered parts" from $415,894.50 to $72,437.00. Since S-18 that is "a figure of the 'stop buying' decision, not a KPI" (AD-4), and it has no tile. No task KPI counts purchase order lines on order, so for "cancel" and for "defer" the list is empty.
  - The kind story may add nothing to `contract/`, `OcuDocket.Api` or `web/` (AD-28), so it cannot put its figure into the answer.
  - The result notice and the guide's finish are worded around a figure before and after ("Done. Value on order for covered parts: $415,894.50 → $72,437.00."; "{Figure} went from {before} to {after}"), and `upstream-changes.md` keeps both.
- **Clash:** on the route every juror is sent down first, Approve answers with nothing that moved. The notice reads "Done. 1 decision left.", nothing on the home view is marked "Changed" except the count, and the finish has no figure to name. The fallback job "Remove expired stock" moves a KPI and works, so the defect shows only on the named decision. Closing it late means a change to the contract after the kinds have fanned out.
- **Slips past:** AD-4 (KPI figures only), AD-28 (a kind adds nothing to the contract), AD-10 (the press record holds the amount shown, not the effect), S-18.
- **Fix:**
  - AD-4, replace the last bullet: "The answer to a command carries two things. First, the effect of the chosen option or of the job, before and after, as the candidate stated it when the press was made; the press record holds it and the log entry keeps it. Second, the KPI figures the change moved, which the change item works by reading the KPI values before and after. The result notice and the guide's finish lead with the first. Nothing else stores either, and the screen never compares figures."
  - AD-10, second bullet: add "the stated effect" to what a press record holds.

### 3. "A change" is not defined, and a feed command makes the list due

- **Units:** the skeleton's status call (step 0), the weather story's feed command (step 1), and the online demo's host check (2a). Also: the settings story.
- **What each builds:**
  - The skeleton must state "when the list next starts fresh, or that nothing is due" in step 0, and "no later step adds a field" (AD-14). In step 0 the one thing that records a change is the change number, which the same bullet list calls by that name. So "nothing is due" is "the change number is what it was at the capture", and the times of the first and the latest move give the two intervals.
  - The weather story obeys AD-20: each attempt, good or failed, is a command that "moves the state version".
  - The host check obeys AD-12: it asks the status call and restores when the list is due.
- **Clash:** every fetch makes the list due, and the demo restores itself 5 minutes later with nobody there. If the weather service fetches when the production starts, as a polling service usually does, each restore starts the next one, and the demo is down for 7 seconds every 5 to 6 minutes for the whole week. EXPERIENCE names the four presses that started the old 30-minute timer, but it does not say where their times are kept in step 0, whether a refused or a failed press counts, or whether a press that is still running holds a restore back. Two smaller clashes ride along:
  1. "Both intervals are settings" (AD-12). A setting is a declared plug-in (AD-2), and the Settings view lists what is declared, so Sam's settings gain two rows that EXPERIENCE does not have, on a local install too.
  2. The status call works the instant on every install. On a local install nothing restores, so a header that shows the line whenever the call names a time promises a fresh list that never comes.
- **Slips past:** AD-12 ("the last change", "the first"), AD-14 (the status call; "change number"), AD-20, AD-3 (the status call may read the clock, but nothing says from which stored times).
- **Fix:**
  - AD-12, add: "For the two intervals a change is a press record, whatever its outcome, timed when it is written. A feed command and a reconcile are not changes, though both move the state version."
  - Tables, instance state: "The change number, the context, the times of the first and the latest press record since the copy, and the time of the first action applied since the copy | Skeleton". The press helper and the change item write them, and only a restore clears them.
  - AD-14, add: "The status call works 'when the list next starts fresh' from those two times and the two intervals, and only with the demo setting on. Otherwise it states that nothing is due. The host check restores when that instant is not later than the server's time in the same answer. It holds no interval and reads no clock of its own."
  - AD-12, replace "Both intervals are settings": "Both intervals are configuration values, in minutes (`OCUDOCKET_FRESH_AFTER`, `OCUDOCKET_FRESH_CAP`). They are not `OcuSetting` records and the Settings view does not show them."

### 4. A recompute of some kinds withdraws the others for good

- **Units:** the weather story's feed command (step 1) and the candidate writer (step 1 contract story), once the step 2a contract story has added `OcuCandidate`. In the other direction: a command from a person and the storm warning.
- **What each builds:**
  - The writer "matches what `detect` returned to the records by uid", and "not returned and open" is withdrawn (AD-27). A withdrawn record "does not come back before a restore".
  - The feed command "works the humid periods" (AD-20). In step 1 the storm warning is the only kind, so the lane hands the writer what the warning's `detect` returned. Every test of step 1 passes.
- **Clash:** with step 2a merged, the first live fetch gives the writer a list with no decision and no job in it. Every open decision and job is withdrawn, the reconciler closes their issues, and the decision list is empty until a restore, on every install, about once an hour. No test of step 1 can see it, and a test of 2a sees it only if it runs a feed command with decisions open. The mirror image is as legal: a command from a person recomputes "the decisions" and skips the warnings, which the business data cannot change, and the first Approve withdraws the recorded storm warning. Task check 3 is then empty at step 7 of the guide, after the juror's own step 3.
- **Slips past:** AD-27 ("after each recompute", with no word on its scope), AD-20 ("works the humid periods"), AD-6 (`detect` is per module by AD-2, and "the candidates" as a whole by AD-6), the Seams table (the recompute is no seam and has no owner).
- **Fix:**
  - AD-27, add: "There is one recompute: one call of the bridge that runs `detect` of every loaded kind, job and warning over the dataset and the stored readings. Every command that recomputes calls it, a feed command included. The candidate writer takes its result and nothing else."
  - Seams, step 1 contract story, issue seam row: add "the recompute".

---

## High

### 5. A task check cannot know that an action changed a figure

- **Units:** the four task stories with the `task-check` seam (step 1), the commands of step 2a, and the skeleton's status call.
- **What each builds:** a task check "compares its figure now with the expected answer and nothing else. Where an action has changed the figure, one sentence says it has changed since the list was last fresh" (AD-4). Nothing records the figures at the last restore (S-9), and "nothing stores" the moved figures. Step 1 has no command from a person at all. So the lane must choose a signal:
  1. Any figure that differs from the expected answer reads as "changed". A real defect then reads as a change, on a fresh install too.
  2. A figure that differs reads as "changed" once the change number has moved. The first weather fetch moves it.
  3. A figure that differs reads as "changed" when the status call says a fresh list is due. A local install has no host check, and its status call may say that nothing is ever due (hole 3). Then, after the juror confirms "Remove expired stock", task check 4 says the expired stock differs from the README.
- **Clash:** three legal builds, three marks for one state, and the wrong one is shown to the juror whose own action caused it. S-9's condition ("must not read as a mismatch") fails under the third build. The three areas that serve a check (Kpi, Lots, Humidity) can each choose differently.
- **Slips past:** AD-4, AD-21 (it says who states the expected answers, not who states the mark), S-9.
- **Fix:**
  - AD-4, add: "A row of a task check has one of three marks, worked by the API: it matches the expected answer; it differs and an action has been applied since the copy (instance state), so it reads as changed since the list was last fresh; it differs and none has, so it reads as a mismatch. One class works the mark, and the Kpi, Lots and Humidity areas call it. The step 1 contract story builds all three marks."

### 6. A confirmed job is frozen while its condition lives on

- **Units:** the "Remove expired stock" job story, the candidate writer, and the Strip area.
- **What each builds:**
  - After Confirm the job's state is confirmed, and "its issue closes when its condition clears" (AD-19). The packaging lot "stays listed with its note and is not acted on", so `detect` goes on returning the job.
  - The writer obeys AD-27: "returned and … confirmed: nothing is written". AD-27 has no row at all for "not returned and confirmed" or "not returned and failed".
  - The Strip area takes a job's figures "from the candidate" (AD-6) and its rows "from the rules core" (AD-4).
- **Clash:** after the Confirm the strip shows the record as it last stood while open, "8 lots · 5,091 units", beside rows that hold one lot, and beside an expired stock KPI of 1,766 units. That is two values for one quantity on one screen, on the job the guide falls back to. The other legal builds: the Strip area hides a confirmed job, and the packaging lot's note is gone; or it works the figures itself at read time, against AD-6. For "Chase overdue shipments" the condition clears at the Confirm, the record is never touched again, and its issue never closes. A kind story also chooses whether its issue-raising KPI counts confirmed records, which decides whether the product closes a job's issue at the Confirm or never. A failed decision that stays on the list has the same frozen figures beside live rows.
- **Slips past:** AD-19, AD-27 (two missing rows), AD-6 against AD-4.
- **Fix:**
  - AD-27, replace the fifth bullet and add: "Returned and settled or withdrawn: nothing is written. Returned and confirmed: the record is updated in place like an open one and stays confirmed. Not returned and confirmed: withdrawn, and it leaves the strip. Failed, returned or not: nothing is written."
  - AD-19, add: "The strip lists open, confirmed and failed jobs, and only an open one has Confirm. A failed decision or job is served as it stood when it failed, without its rows. Every kind's issue-raising KPI counts its open and confirmed records; a kind story does not choose."

### 7. "The rows its action changes" is not one list

- **Units:** the shipping-rule kind story and the stop-buying kind story (two lanes, the same day), and the decision view of the step 2a contract story. Later: "move suppliers" and "short today".
- **What each builds:** "each decision and job has one list of rows: the rows its action changes, total first" (AD-4, AD-28). An option has no rows of its own. Stop buying fits: both acting options change the same 172 lines. The shipping rule does not: its action changes one setting, and its main number is 54 lots that no option changes. "Move suppliers" changes 12 lines under one option and 80 under another. The two options of "short today" split the same 139 lines differently.
- **Clash:** the shipping-rule lane sends the one setting row, or the 54 lots, or nothing because the recommended option changes nothing. The view shows one list with one total and cannot say which option it belongs to. S-12's own condition, "the main number of every decision opens the rows behind it", fails for the shipping rule under two of the three builds. A kind story may not add a block (AD-28), so each of these is closed by reopening the contract.
- **Slips past:** AD-4, AD-28, S-12 (its text and its condition name two different lists).
- **Fix:**
  - AD-28, replace "one list of rows, the rows the action changes": "one list of rows: the rows behind the decision's main number, which the kind's module names, total first, and the total is that number. For a job it is the rows Confirm acts on, with the rows its rule leaves out marked. A row carries the ids of the options that change it, and none where no option does. The view marks the rows of the selected option. What an option changes outside this list, such as a setting, is stated in its effect."
  - AD-4, fifth bullet: the same wording.

### 8. The demo setting's half inside the instance has no owner

- **Units:** the skeleton (the installer, the sign-in screen, the two applications) and the online demo's story. Also: the host check, the scheduled CI job, the release test.
- **What each builds:** AD-16 says that the install with the demo setting on "adds a shared account", sets two system settings and leaves no shipped account able to sign in, and AD-24 gives the dashboard application a short session timeout. The Seams table gives the skeleton "the two applications with token sign-in" and "the sign-in screen", and names none of these. The side-by-side table gives "the online demo" to a lane of 2a, whose home is `demo/`. So:
  - The skeleton builds the sign-in screen and an anonymous file that says the demo sign-in is off.
  - The demo lane needs the account, the button, the system settings and the timeout. Only the owner may edit the installer and the sign-in screen (AD-23), and an account is not a kind of declaration (AD-2). So it adds them from `demo/`: a script that runs against the started instance, and the anonymous file served by the proxy.
- **Clash:** everything set after the capture goes back with the first restore (E-58): the shared account, the password rule and the timeout are gone 5 minutes after the first press, and "Enter the demo" answers 401 for every visitor. A file served by the proxy is absent from every test, because CI has no proxy. The file's name and shape are in no contract, so the button, the host check and the CI job each guess them. "Its account" does not say whether the file carries the password, and without it the button cannot sign in.
- **Slips past:** AD-16 (says what, not who), AD-24, AD-14 (the file has no name and no shape), AD-2 (no declaration for an account or a system setting), the Seams and side-by-side tables.
- **Fix:**
  - Seams, skeleton, sign-in row: add "the demo setting inside the instance: the shared account, the anonymous file, the one button, the two system settings, the shipped accounts, the dashboard application's session timeout".
  - AD-24, add: "The online demo's story owns `demo/` and nothing inside the instance, and sets nothing on a running instance. What the demo needs there is the installer's, under the demo setting, before the capture."
  - AD-14, replace the anonymous file's bullet: "Before sign-in the screen reads `/ocudocket/sign-in.json`, which the installer writes: `demo`, true or false, and, when true, the `name` and the `password` of the shared account. That password is public by design, and the two system settings of AD-16 are what protect the account. The host check, the release test and the scheduled job read the same file."

### 9. The gate and the token both want the Authorization header

- **Units:** the screen's API client (skeleton) and the proxy's gate (the online demo's story). Also: the MCP server and the scheduled CI job, through the gate.
- **What each builds:** a call carries the platform's access token in the `Authorization` header (E-61), and "the client decides on the status alone" (AD-16). The proxy "holds a password gate" and "does not pass the gate's credentials on to the instance" (AD-24). The plain build of that is HTTP Basic at the proxy, with the header removed on the way in.
- **Clash:** a request has one `Authorization` header. A call that carries the token fails the gate, which answers 401 with a Basic challenge. The screen reads that 401 as "signed out" and returns to the sign-in, the browser may show its own dialog, and a proxy that strips the header strips the token too. It fails only while the gate is up, which is from about December 9 to the release: the days of the rehearsal and of the Planner's walk.
- **Slips past:** AD-24 against AD-16.
- **Fix:**
  - AD-24, replace the gate's bullet: "Until the release, the proxy holds a gate: a page of its own that sets a cookie. It is not HTTP Basic. The `Authorization` header belongs to the platform's token, and the proxy passes it through untouched. On an API path a missing gate cookie answers 403, so a 401 always comes from the platform."

### 10. A token across a restore, and who answers a 401

- **Units:** the shell's handling of a 401 (skeleton), the restore notice, and the guide's route across a restore (AD-22). Also: every test file that starts from a restore.
- **What each builds:** E-61 says tokens "survive an instance restart". A restore is more than a restart: it puts back the system's own databases as they were at the capture, with whatever the platform keeps there to sign, refresh and refuse tokens. No spike used a token across a restore. The shell obeys AD-16: on a 401 it shows the sign-in screen. The restore notice reads the reset number from the status call, which needs a token.
- **Clash:** if a token issued after the capture is refused after a restore, the first poll gets a 401 before any call can report the new reset number. A local reader lands on the sign-in with "Your session ended", a demo visitor is put out in the middle of the guide, and the one notice that would explain it is never shown. The route "across a restore with a browser open" is in the set tested in full, so this is found in the last days. A test that keeps its token across its own restore fails the same way.
- **Slips past:** AD-16 ("decides on the status alone", with no word on what it decides), AD-12, AD-14 (who keeps the reset number last seen), AD-22.
- **Fix:**
  - "Confirm on a running instance", add: "A token issued before a restore, used after it; one client of the shared account signing out while others are signed in | Skeleton".
  - AD-16, add: "On a 401 from any call but the sign-in, the shell refreshes once. Refused again, it reads the anonymous file: with the demo sign-in on, it signs in with the shared account and repeats the call once; otherwise it shows the sign-in screen. No area handles a 401."
  - AD-14, add: "The shell keeps the reset number it last saw in the browser's storage, and compares it after every sign-in and every status answer. A different number shows the restore notice once. The notice is the skeleton's."

---

## Medium

### 11. Failed has two causes, and an install can capture one

- **Units:** the reconciler (step 1 contract story), the Decisions area (step 2a contract story), and the skeleton's install.
- **What each builds:** a candidate becomes failed "when the product fails, times out or closes the issue" (AD-7), and also after a failed action (AD-27). No time limit is given. The product's own task ran 22 s after the dispatch in one run and 57.5 s in another (E-43). The Decisions area words a failed decision as a failed action, from its log entry. The install waits "until every decision is listed".
- **Clash:** a reconciler with a limit of 30 or 60 seconds marks decisions failed on a slow runner during the install. The install then waits forever, because a failed decision is never listed, or it counts failed as final and captures a copy in which every restore brings back a failed decision. The list shows "the action failed" for a decision nobody approved, with no log entry behind it. An Approve of a failed decision is not "already settled" (AD-9), so it goes to the product.
- **Slips past:** AD-7, AD-27, AD-9, AD-12.
- **Fix:**
  - AD-7, add: "The reconciler gives the product 120 seconds from `runissueanalysis` before it marks a candidate failed. The install stops, with the check named, when any candidate is failed, and never captures one."
  - AD-27, add: "A failed record keeps its cause beside the head: `action` or `product`. The API has one sentence for each. A press on anything that is not open is refused with the one code of AD-10."

### 12. The weather service fetches before the capture

- **Units:** the skeleton's install order, the weather service (step 1, task 3), and the health view's tests.
- **What each builds:** the production's items start when the package manager's transaction ends (AD-17). The install then waits up to a minute for the product's task, and captures. The weather service obeys AD-20 and fetches on its schedule from the moment it starts.
- **Clash:** whether the saved copy holds a live reading, a failed attempt or neither depends on the network during that minute, and the source failed on a third of its calls. After every restore the "latest reading from the weather source" is the one from the day of the install, a live storm warning from that day can return, and the health view's counts start from whatever was caught. A test that starts from a restore and counts attempts passes on one install and fails on the next.
- **Slips past:** AD-12 (the order), AD-20 ("the next fetch fills it again"), AD-17.
- **Fix:**
  - AD-20, add: "The weather service makes no fetch before the ready marker of the current start, and makes one as soon as the marker is written. So the saved copy holds the recorded sample, no live reading and no feed event."

### 13. The switch has six lanes and four step numbers

- **Units:** the health view's lane and the lane of the storm warning's soft goods figure. Also: the second dataset and the back-test.
- **What each builds:** each plug-in "names its build step", and `release/steps` lists the steps that are on (AD-23). The planned lanes survive a cut one by one, in six places. The PRD's numbers put the health view and the soft goods figure in step 4, and the second dataset and the back-test in step 5. Both lanes of a pair write the PRD's number.
- **Clash:** switching on step 4 to release the health view loads the half-merged soft goods figure, which is the "half-merged step in a release" that AD-23 exists to prevent.
- **Slips past:** AD-23, AD-14.
- **Fix:**
  - AD-23, add: "The steps that can be switched are `0`, `1`, `2a`, `health-view`, `second-dataset`, `3`, `soft-goods` and `back-test`. `STEP` and `release/steps` take these names and no other, and the scan fails on an unknown one."

### 14. The soft goods figure has no form the switch can turn off

- **Units:** the storm warning's module with the Humidity area (step 1), and the soft goods lane.
- **What each builds:** "step 4 adds only its soft goods figure" (AD-14). The figure is a fact inside the storm warning, whose module is a step 1 plug-in with one owner, and whose record has a shape that "needs a fresh instance" to change. AD-2 has no kind of plug-in that adds a fact to another kind's candidate.
- **Clash:** the lane edits the step 1 module, and the figure can no longer be switched off; or it adds a second module with the same `KIND`, and one uid has two candidates; or it adds a kind of its own, and the strip has two rows for one humid period.
- **Slips past:** AD-14, AD-2, AD-23, AD-28.
- **Fix:**
  - AD-28, add: "The warning's part of the shape holds the soft goods block as optional from the step 1 contract story on. The storm warning's module fills it from one engine function when the scan finds that function. The step `soft-goods` adds the function, its two settings, its catalog entries and its expected answers, and edits no file of step 1."

### 15. A feature has no fixed name, and the bundle no rule

- **Units:** the skeleton's status call and step switch, and every later screen area.
- **What each builds:** "a feature is named by the plug-in that brings it" (AD-14). A surface is brought by several plug-ins: an API area, a screen folder, a declaration, sometimes a kind. The status call lists one set of names, and a screen area guards its routes and slots by another. The generator collects every merged folder into the bundle (AD-18), and nothing says whether a step that is off is left out at build time or hidden at run time.
- **Clash:** a slot waits for `health-view` while the status call lists `feeds`, so the surface never shows; or the generator leaves a folder out at build time, and an instance that switches the step on through its configuration has the API and no screen.
- **Slips past:** AD-14, AD-18, AD-23.
- **Fix:**
  - AD-14, add: "The features the status call lists are the path prefixes of the loaded API areas and the ids of the loaded kinds, jobs and warnings, and `soft-goods`. A screen area's routes file names the one feature it needs. The bundle carries every merged area, and the shell drops the routes and slots of an absent feature at run time."

### 16. "Listed" is worked in four places and moves no version

Reopened by the rewrite: the first review's H6 was closed by a `ready` flag on the head, and the rewrite removed the flag.

- **Units:** the reconciler (step 1), the decision list (2a), the skeleton's install wait, and the Approve check.
- **What each builds:** a decision is listed "once the product has marked its issue as waiting" (AD-6). The head has no field for it, so each unit reads the product's table at the moment it needs to know, with its own query. The mark is made by the product's task, not by a command, so no command "changed what a reader can see" and the version stays (AD-14). The reconcile that the timer queues every 5 seconds has no step that looks for the mark (AD-7). Nothing says when a job or a warning is listed, since neither ever waits.
- **Clash:** a decision that arises while the instance runs ("short today" for another part after the minimum days go back up) appears only when something else moves the version, because the screen refetches on the version. Four queries stand for one fact. A test of the list passes at the install, where the wait hides it.
- **Slips past:** AD-6, AD-7, AD-14, AD-27.
- **Fix:**
  - AD-6, the head becomes: "`uid`, `kind`, `subject`, `state`, `issueUid`, `listedAt`."
  - AD-7, add: "The reconciler writes `listedAt` once, through the candidate writer, when it first finds a decision's issue waiting, or a job's or a warning's issue raised. One method in `OcuDocket.Product` reads that status. That run moves the state version. The list, the strip, the install's wait and the Approve check read `listedAt` and never the product's tables."

### 17. The storm warning has two servers

- **Units:** the Humidity area (step 1) and the Strip area (step 2a contract story). Also: the MCP server's storm warning tool.
- **What each builds:** the Humidity area serves "humidity (and its warning)" from step 1. From 2a the strip is "read from every object that carries the head", so the Strip area serves the same warning from the same record with code of its own.
- **Clash:** two classes turn one record into the shape of AD-28. Each decides which states it shows and, later, whether the soft goods block is there. Task check 3 and the strip can then disagree about one warning, and the MCP tool, which wraps one of the two calls, disagrees with the other.
- **Slips past:** AD-6, AD-28, the API areas table.
- **Fix:**
  - AD-28, add: "One class turns a record that carries the head into the shape. The Humidity area's warning, the strip, the decision list and a settled decision's copy all come from it. The step 1 contract story creates it, and the step 2a contract story extends it."

### 18. Who decided is the account's name, and the demo's must read "Demo visitor"

- **Units:** the press helper (skeleton), the installer's shared account, and the decision log's views.
- **What each builds:** "who decided is the signed-in account's name" (AD-16), which inside a call is the user name (E-61). The shared account's "name reads 'Demo visitor'", which is fixed wording in the UX. The installer lane picks a user name and gives the account that full name.
- **Clash:** the log reads "By demo." or whatever user name the installer's lane chose. The fix is made in the press helper by one lane or in the log's area by another, and the MCP server's entry then differs from the screen's.
- **Slips past:** AD-16.
- **Fix:**
  - AD-16, replace "Who decided is the signed-in account's name": "Who decided is the account's full name where it has one, and otherwise its name. The press helper reads it once and stores it on the press record. The shared account's full name is 'Demo visitor'."

### 19. A clock time inside a sentence

Reopened by the rewrite: the first review's H10 was closed by named slots, and S-6 removed them.

- **Units:** the storm warning and the humidity tile (step 1), the decision log's views (2a), and the skeleton's restore notice.
- **What each builds:** "a sentence is one plain string", and "a clock time is its own field", shown by the screen's helper (AD-15). EXPERIENCE's wording has times inside sentences: "a humid period from {date and time}, for {n} hours", "Approved at {time} by {who}", "Raised at {time} by the rule", "The online demo was reset at {time}". The screen may not parse a sentence and holds no string outside the catalog.
- **Clash:** one lane writes the time into the string in UTC, another sends the sentence in two halves around a field, a third drops the time from the sentence and shows it beside a label. One screen shows all three.
- **Slips past:** AD-15.
- **Fix:**
  - AD-15, add: "A sentence never holds a clock time. Where EXPERIENCE's wording has one inside a sentence, the server sends the sentence without it and the instant as a field beside it, and the screen shows it after a label from the catalog. The start of a humid period and the time of a reading are clock times. The text written to the product's records gives them in UTC and says so."

### 20. The dashboards' way in is a change to three things the skeleton owns

- **Units:** task 4 with the dashboards (step 1) and the skeleton.
- **What each builds:** a dashboard opens with no second sign-in when the API application is in the portal's sign-in group, IRIS BI is on for `/csp/sc`, and the account holds the portal's resource (E-67). The account "holds one role, `OcuDocket_User`" (AD-16). The role and both applications are the skeleton's, and no row of the Seams table names the group, the IRIS BI setting or the resource.
- **Clash:** task 4 is a feature story and may not edit the role or the application (AD-23). It grants the account a second role, against AD-16, or it edits the skeleton's files. The online demo, which may start before task 4 merges, builds its allow-list on a path that is not yet there.
- **Slips past:** AD-16, AD-8 ("changed on every install", by nobody named), AD-23.
- **Fix:**
  - Seams, skeleton, API row: add "the sign-in group on the API application, IRIS BI on `/csp/sc`, the portal's resource in `OcuDocket_User`". Add to AD-16: "Task 4 adds dashboards and edits no role and no application."

### 21. Withdrawn by a change of the minimum days, and a list with no rows

- **Units:** the settings story and the candidate writer. Also: the pack-first list's module.
- **What each builds:** the settings story builds the way "Sam returns to 21 days", and tests that every figure follows (FR-33). The writer withdraws an open candidate that is not returned, and it "does not come back before a restore" (AD-27).
- **Clash:** at 0 days no lower value saves anything, so the shipping rule decision is withdrawn. Back at 21 it is returned again and stays withdrawn. After 21, 0, 21 the list differs from a fresh install although nothing was decided, and the settings test either expects that or fails. A job's lane also chooses what "not returned" means for a list that is empty for now: the pack-first list at a value that leaves it no lots is gone until a restore.
- **Slips past:** AD-27, AD-19.
- **Fix:**
  - AD-27, add: "Not returned means that the kind's condition is false. The pack-first list is returned on every recompute, also with no rows, so it is never withdrawn. A decision that a change of the minimum days withdraws does not return when the value returns; the expected answers of the Settings area state the list after such a change."

### 22. Part 1 of the guide owns nothing

- **Units:** Part 1 of the guide (a lane of 2a) and the guide strip (step 1 contract story).
- **What each builds:** the step 1 contract story owns the guide strip and builds Part 2. Part 1 adds four steps, the named item and the finish to the same component. AD-2 has a convention for routes and for home-view slots, and none for a guide step.
- **Clash:** a feature lane edits a component that another story owns, which AD-23 allows only to a contract story. Or it builds a second strip above the first.
- **Slips past:** AD-2, AD-23.
- **Fix:**
  - AD-2, table, add a row: "Guide step | A `guide` file in the screen area's folder: the step's number, its label, its 'Next' line, the view its button opens and the event that completes it | The routes generator". Add to the step 1 seam row: "the collection of guide steps". Part 1 then adds a folder and edits nothing.

---

## Low

### 23. How a client states its channel

- **Units:** the press helper (skeleton) and the contract's command calls (step 2a contract story, the settings story, the MCP server).
- **Clash:** "a client states its channel on each call" (AD-16), with no word on how: a header or a field, and under which name and values. One owner reads it, but three stories write calls that must carry it.
- **Fix:** AD-16, add: "The channel is the header `X-OcuDocket-Channel`, with the value `screen` or `mcp`, declared once in the contract's common file by the skeleton. Only the press helper reads it. Any other value, or none, is logged as 'API'."

### 24. Settled or withdrawn: the order inside a command

- **Units:** the Approve command (step 2a contract story) and the candidate writer (step 1 contract story).
- **Clash:** after "cancel", `detect` no longer returns "stop buying". If the writer's match runs while the record is still open, it is withdrawn, and the queued reconcile calls `closeissue` on an issue that the product is closing as decided (E-40, E-46).
- **Fix:** AD-27, add: "A command sets settled, confirmed or failed on its candidate before the recompute, so the writer's match never finds it open."

### 25. The flag has two writers, and two parts of the screen have no owner

- **Units:** `reset.sh` (skeleton) and the host check (`demo/`); the restore notice and the line that says when the list starts fresh.
- **Clash:** both scripts write the flag and restart, each with its own path, name of the copy and compose project. The notice and the line are in no row of the Seams table.
- **Fix:** AD-12, add: "`reset.sh` is the only writer of the flag, and the host check calls it." Seams, skeleton, screen row: add "the restore notice, the line on when the list starts fresh".

### 26. The platform's three calls are not under `/v1`

- **Units:** the sign-in screen (skeleton) and the MCP server.
- **Clash:** the API areas tree puts `login`, `refresh` and `logout` under `/ocudocket/api/v1/`. The platform answers them at the application's own path, `/ocudocket/api/login` (E-61). A client written from the tree gets a 401 or a 404.
- **Fix:** API areas: move the three to `/ocudocket/api/`. AD-14, add: "The contract's common file declares the platform's three calls, so both generated clients carry them."

### 27. The "stale" pill is a later step's change to a shipped tile

- **Units:** the humidity tile (step 1) and the health view's lane.
- **Clash:** EXPERIENCE adds the pill to the humidity tile "with build step 4". A later step may not change a shipped surface (AD-14), so the health view's lane cannot add it, and the step 1 lanes do not build it.
- **Fix:** AD-20, add: "The 'stale' mark on the humidity tile is task 3's, from step 1."

### 28. A KPI figure needs one reader below the API

- **Units:** the Kpi area (step 1 contract story) and the change item's list of moved figures (step 2a contract story).
- **Clash:** the natural home of "read the KPI, work its share, format it" is the Kpi area's class. The change item is in `OcuDocket.Flow`, which may not call `OcuDocket.Api`, so it works the same figures again, and a tile and a notice can round one share differently.
- **Fix:** AD-4, add: "One class in `OcuDocket.Product` reads a KPI's raw figures with their kinds. The Kpi area and the change item both call it, and both format through `OcuDocket.Text`."

---

## Checked and not reported

These looked like holes and are closed by the spine as written, or belong to one lane:

- A restore while a command is in flight: AD-10's last bullet and S-11's notice cover it, and the saved copy replaces whatever was half done.
- Ids across a restore: the press records, the log and the journal go back with the copy, and nothing outside the copy refers to them except the reset number.
- The reset number: one writer (the before-start command) and one reader (the status call), both the skeleton's.
- A second humid period after the first has passed: its subject holds its start (AD-27), so it is a new record and a new issue.
- Who refuses an Approve, and Confirm without the product's call: AD-9, AD-10 and AD-19, all built by the step 2a contract story.
- A tile and a task check reading one figure from two places: both go through the Kpi area, and check (b) of AD-21 covers the engine's copy.
- The MCP server after a restore or an expired token: it signs in again with its own account, and it is one lane.
- The order of the list and of the options, and which item the guide names: EXPERIENCE and S-3's ruling fix them.
- A lot of quantity 0, the three plan operations, `@now`, expected answers by owner: closed in the previous version and not reopened.
