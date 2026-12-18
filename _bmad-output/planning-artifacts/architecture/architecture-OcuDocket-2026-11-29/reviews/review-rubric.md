# Rubric review: ARCHITECTURE-SPINE.md (OcuDocket, 2026-11-29)

## Verdict

Not ready to hand to parallel lanes yet: the spine decides most of what its altitude owns and most of its rules can be checked, but six high findings (none critical) leave real divergence points open, chiefly a product-boundary rule that its own decisions and diagram break, writers that bypass the one-writer rule, a shared rules engine with no owner, and tested evidence that exists only in a gitignored log.

## How this review was made

- Read in full: the spine, its working log (`.memlog.md`), the PRD, the handoff, the PRD addendum sections 6 and 8, and the "For the architecture" lists, the surface table, the format table and the build-step states of `EXPERIENCE.md` and `DESIGN.md`.
- Ran the project's own linter (`.claude/skills/bmad-architecture/scripts/lint_spine.py`): 0 findings.
- Parsed all five mermaid diagrams with the local mermaid CLI 12.2.0: all five render, none is empty.
- Checked by script: every AD cited anywhere exists (AD-1 to AD-26), and which FR numbers appear in a Binds line.
- Not done: no version was checked on the web (another reviewer does that), nothing was run on an instance, and the other files in `reviews/` were not read.

Line numbers are those of the spine as it stood at 22:00 on 2026-11-29.

## The nine checklist points

| # | Point | Result |
| --- | --- | --- |
| 1 | Fixes the real divergence points, misses none | Partial |
| 2 | Every Rule is enforceable and prevents its divergence | Partial |
| 3 | Nothing under Deferred lets two units diverge | Pass, with two notes |
| 4 | Named technology has a version | Pass, with flags |
| 5 | Does not contradict the repository, the PRD or CLAUDE.md | Partial |
| 6 | Covers PRD section 4 and section 5 | Partial |
| 7 | Every owned dimension is decided, deferred or open | Partial |
| 8 | Lean, valid diagrams, no placeholders | Pass, with minor notes |
| 9 | Internally consistent | Partial |

### 1. Divergence points: partial

What it fixes well: one executor and one journal (AD-11), one change item (AD-10), reset as the only initializer (AD-12), candidates and one reconciler (AD-6, AD-7), one contract and one envelope (AD-14), one renderer (AD-15), one gate (AD-16), one package for both install paths (AD-17), tiers that keep rule tests off the instance (AD-22), and named permanent objects (lines 537 to 555).

What it misses (each is a finding below):

- Writers that are not a person's command: the weather feed, the timed reconcile, and the product's own "ready" stamp (H2).
- The shared rule functions in `ocudocket/engine/`, which every kind, job and the next-expiring-lot call need, have no owner and no rule (H3).
- Clock times: AD-15 gives them to the server, EXPERIENCE gives them to the browser's time zone, and four or more lanes show one (H4).
- How a dashboard opens on a local install, and who owns the viewer role (H5).
- A KPI that only the rules core can work (M2), a candidate whose figures move (M5), the home view's slots, the README and the expected-answers file as shared files (M8).

### 2. Enforceable rules: partial

Checkable as written: AD-2, AD-5, AD-6, AD-8 (apart from its count of exceptions), AD-9, AD-11, AD-12, AD-13, AD-17, AD-19, AD-20, AD-21, AD-24, AD-25, AD-26.

Not checkable as written:

- AD-1, line 109 and line 111: "No other code names a product class", with a CI check on class references. Every cube in `OcuDocket.BI` names a product class as its source, and "product class" is not defined (H1).
- AD-3, line 136: the list of three clock readers leaves out readers the PRD requires, so the CI check would fail correct code (M3).
- AD-10, line 231: a command carries "the state version", and is refused when "the figures it rests on have moved". A global version cannot tell which figures moved (M4).
- AD-14, line 280: "The state version changes whenever anything a reader can see has changed" binds a change the product makes by itself, the "ready" stamp (H2).
- AD-16, line 306: "The channel ... is set by the server from the client that called" names no way to tell the clients apart (L1).
- AD-18, line 327: "fail it on drift", when the outputs are never committed, has nothing to drift from (L2).
- AD-22, line 371: "Every story that touches them" is a judgment, not a check (M16).

### 3. Deferred: pass, with two notes

No row lets two lanes diverge on its own. Two notes:

- "The shapes of the custom objects" (line 653) is safe only if the owner of each shape is one story. The owner column at lines 542 to 546 names a task for some and a contract story for others (M6).
- Line 628 says open question 11 is under Deferred. No Deferred row names it (M16).

### 4. Versions: pass, with flags for the web check

Every Stack row has a version. To verify or pin:

- TypeScript `6.0.3` (line 447). The working log records 7.0.2 as the version checked on the npm registry on 2026-11-29, and 6.0.3 appears nowhere in it. Likely Angular's peer range, but unrecorded.
- Docker Compose "2.24 or later" (line 452) is a floor with no source in the log.
- Named in a rule, with no version or no Stack row: OpenAPI (line 276), the runner of the screen's component tests (line 370), the ObjectScript test framework behind tiers 2 and 3, and the CI system ("the repository's CI", line 400).
- An outside provider with no name: the weather source (lines 346, 463). Neither the spine, the PRD nor the handoff names it or its address.

### 5. No contradiction with what exists: partial

Holds: the source location (`src/OcuDocket/`, line 422) matches CLAUDE.md; nothing is placed in `irislib/` or `irissys/`; product classes are cited by name only (line 434); `.env` handling matches `.gitignore`; decisions go only through the documented decision call and close call (PRD section 6.1).

Contradictions not listed under "Asks of the upstream documents":

- PRD FR-1: "the KPI reads also accept an as-of date". AD-4 and AD-5 serve KPIs from cubes built for the one active date (M1).
- EXPERIENCE, "Number, date and time formats": clock times are in the browser's time zone. AD-15, line 289, has the server produce every displayed time (H4).
- Handoff section 4 and the working log: IRIS BI needs a setting changed on the product's own web application. AD-8 is titled "one changed setting" (H5).
- PRD FR-41: "On a local install every call needs the account's sign-in." AD-16, line 301, exempts the status call (M16).
- PRD section 5: "the tests run on every change." AD-22 runs tier 3 and the browser tests on merge only (M16).

### 6. Coverage of the PRD: partial

- All 14 feature areas of section 4 have a row in the map (lines 603 to 618).
- FR-25 and FR-40 appear in no Binds line and nowhere else in the spine. FR-25 also has no stated owner for its calculation (H3). The back-test's home, `python/ocudocket_tools/`, is in the source tree only.
- FR-29: the cubes are bound (AD-5), but how a dashboard opens on a local install is not decided (H5).
- FR-27 at step 2a: "the value on order for covered parts" has no route to a cube (M2).
- Section 5: each of the ten requirements can be traced to an AD, but the map has no rows for them, and "No model, no key" is bound by no AD (L11).

### 7. Dimensions: partial

| Dimension | State |
| --- | --- |
| Deployment and environments | Decided for the local install, the IPM path, the lanes and the demo's shape (AD-17, AD-23, AD-24). Silent: how a build reaches the demo server, and the branch and release model (M12) |
| Infrastructure and provider | Demo server and CI runners deferred. Weather source unnamed (point 4) |
| Monitoring | Decided (line 400) |
| Restart | Decided for the demo (line 398). Silent for a local install (M12) |
| Upgrade | Decided: version gate, fresh instance for a changed shape (lines 268, 316) |
| Backup | Implied by "No durable volume" (line 319), never stated (M12) |
| Secrets | Partly decided (lines 304, 432). Silent: where the generated password is kept in the instance, and the predefined accounts (M12) |
| Security | Decided: gate, roles, proxy allow-list. Silent: the host port's bind address, cookie attributes (M12, L13) |
| Data ownership | Decided (AD-13), with the writers of custom data unnamed (M9) |
| Error handling | Decided for an action and a feed. Silent: a failure after the journal, a failed reset, where a raw error is logged (L15, M12) |
| Testing | Decided (AD-21, AD-22) |
| Parallel work | Decided (AD-2, AD-23), with the gaps of H3, M6, M7 and M8 |

### 8. Lean: pass, with minor notes

- No template comment, no placeholder, no empty section. All five diagrams are valid.
- The two added sections ("Asks of the upstream documents", "Confirm on a running instance") earn their place.
- Rationale and measurements sit inside a few rules (L8).
- The capability map restates nothing from the PRD.

### 9. Internal consistency: partial

- Every AD cited exists. The three ownership tables agree on the change item, the analysis and reconciler items, the baseline figures, the decision log, the journal, the press records and the demo state, and they follow the PRD's build steps (with the reset and the IPM load moved forward to step 0, which is deliberate).
- The "may call" diagram and the layer table contradict AD-1, AD-2, AD-5 and AD-10 (H1).
- AD-2, line 126, has a generator that collects routes. AD-18, line 327, and line 585 say there are three generators and name three others (M8).
- AD-10, line 230: the change item is the only caller of the executor. AD-22, line 375: a tier 2 test calls it directly (L4).
- AD-8, line 189: "the only exceptions" to REST calls, while AD-5 (cube builds), AD-8's last bullet (production configuration) and AD-9 (SQL reads of the issue) are three more non-REST paths (H1).
- The owner columns mix "who declares the shape" with "who builds the feature" (M6).

## Plain-language pass

Sentences a developer new to the project could not act on, and terms never defined:

| Where | Problem |
| --- | --- |
| Line 329 | "the build branch" and "the release tree" are never defined: which branch, made by what (M12) |
| Line 327 | "fail it on drift": drift between what and what (L2) |
| Line 386 | "the wrapper": `install.sh` or `ci/stack.sh` (L14) |
| Lines 108, 316 | "the installed version stamp", "a version gate": what is compared with what |
| Line 383 | "A signature test pins the seams": what it asserts |
| Throughout | "lane" is used eleven times and never defined |
| Lines 251, 265 | "baseline figures": the PRD says "the figures recorded at the last install or reset" |
| Line 356 | "the README check": not defined |
| Line 187 | "The shipped queue item": the item and its setting are named only in the working log |
| Line 189 | "the product's own loader utility": named only in the working log |
| Line 395 | "an internal network": may be read as a network with no way out (M13) |
| Line 654 | "They are read from the sample file itself, by AD-21's one file": two sources in one sentence |
| Line 388 | "below the ephemeral range": no number |
| Line 281 | "lists which build steps are present": no rule for how a step makes itself known (L6) |

Rules that rest on knowledge only in the working log: see H6.

## Findings

### Critical

None.

### High

**H1. The product boundary cannot be checked, and the diagram contradicts the decisions.**

- Location: AD-1, lines 109 and 111; the layer table, lines 31 to 46; the diagram, lines 50 to 98; AD-2, lines 122 to 123; AD-4, line 147; AD-5, line 155; AD-8, line 189; AD-9, line 200; AD-10, line 230.
- What is wrong:
  - "No other code names a product class" (line 109), but every cube in `OcuDocket.BI` has a product class as its source (AD-5), and custom objects become classes in the product's package. The CI check of line 111 would fail every cube.
  - "Product class" is not defined. The adapter is said to own "its cube builds, its production configuration" (line 36), which are platform classes, while every class of ours must use `%` classes.
  - SQL reads of the product's tables are neither allowed nor forbidden. AD-4 ("SQL in the owning area"), AD-9 (the process "reads what it needs by SQL") and the instance reader in `ocudocket_io` all depend on them. The diagram has no edge from `io` or `bi` to the product.
  - AD-10 makes the change item (Flow) the only caller of the reset (Ops). The diagram has `ops --> flow` only, so that call is "a defect" by line 48.
  - Declarations are "Subclasses of `OcuDocket.Ops.Declaration`" in "the owning area". No area has an edge to Ops; `bi` has an edge to `core` only.
  - The executor is in no layer. The demo timer is a production item but sits in Ops, while Flow is "what runs in the product's production". `python/ocudocket_tools/` is in the source tree and in no layer.
  - AD-8 calls its two cases "the only exceptions", but cube builds, the production's configuration and the SQL read of the issue are also not REST calls.
- Fix:
  - AD-1, replace bullet 3: "A product class is a class in the `SC` package. Only `OcuDocket.Product` calls one, calls the product's REST APIs, changes the production's configuration or builds a cube. A cube's definition in `OcuDocket.BI` may name a product class as its source, and nothing else there may."
  - AD-1, add: "The product's tables are read by SQL in four places only: the instance reader in `ocudocket_io`, a cube's definition, the analysis process's read of its own issue (AD-9), and an API area's rows (AD-4)."
  - AD-8, bullet 2: "For every write to data, KPIs and the issue flow ..."; bullet 3: "Two writes have no REST call ...".
  - Layer table: move the declaration base class to `OcuDocket.Core`; put the executor and the demo timer in the Flow row; add a row "Tools, `python/ocudocket_tools/`: the dataset generator and the back-test; the generator never imports `ocudocket` (AD-21)".
  - Diagram: add `flow --> ops`, and dashed "reads" edges `io -.-> sco` and `bi -.-> sco`.

**H2. Three writers bypass "one change at a time": the feed, the timed reconcile, and the product's "ready" stamp.**

- Location: AD-10, line 229 ("Every state-changing command"); AD-7, lines 176 and 180; AD-20, lines 346 to 349; AD-5, line 157; AD-14, line 280; Conventions, line 431 ("Changes only through the change item").
- What is wrong:
  - AD-10 binds a person's commands only. The weather service stores readings and feed events, the rules core then writes humid periods, and the reconciler also runs "on a timer" in its own item. Nothing says these queue through `OcuDocket Changes`. A reading that lands during a reset, or a timed reconcile that runs while a reset has deleted the issues, is the interleaving AD-10 exists to prevent.
  - AD-5 rebuilds cubes "after every change, at reset, and when the minimum days change". A feed's arrival is not in the list, yet the humidity KPI and the humid-period KPI sit on cubes.
  - The screen refetches only when the state version moves (line 280). A decision becomes ready when the product's own task stamps its issue (line 180). No rule says who moves the version then, so a screen can show "getting ready" until something unrelated happens.
  - Line 431 is already broken by AD-9 (the API writes the press record) and AD-16 (the visitor's hash).
- Fix, AD-10, add:
  - "A feed's arrival and the timed reconcile are messages to `OcuDocket Changes` too. The weather service fetches and parses, then sends its readings. The item stores them with the feed event, recomputes, rebuilds the cubes, reconciles and moves the state version. `OcuDocket Reconciler` only sends the timed message."
  - "The reconciler records on each candidate whether its issue is ready, and moves the state version when that changes. The API reads readiness from the candidate, never from the issue."
- Fix, line 431: "Business data, custom data, the decision log, the journal and the baseline figures change only inside the change item. Outside it the API writes press records and visitor records, and nothing else."
- Fix, AD-5, line 157: add "and after a feed's arrival". State the timed reconcile's period.

**H3. The shared rule functions have no owner, and FR-25 has no home.**

- Location: source tree, line 523 (`engine/`, its only mention); layer table, line 33; AD-2, line 121; AD-4, lines 144 to 148; Seams, lines 577 to 590; "What can run side by side", line 598; map row 4.7, line 611; Asks, line 624.
- What is wrong:
  - After the step 2a contract story, "each decision kind; each job" runs as its own lane. Stop buying needs cover, the shipping rule needs the day-by-day comparison, and the pack-first list needs the last day to ship. No seam row creates `engine/`, and no rule says a kind must call it. Two lanes will each write the comparison, which is the first divergence AD-1 names.
  - Line 624 says the rules core "is the data study's Python". That script is outside the repository, and no story brings it in.
  - FR-25 (the next-expiring-lot call) and FR-40 (the back-test) are in no Binds line. AD-4 says a task check reads "the product's KPI value", which is not true of task check 2. PRD FR-20 requires the pack-first list and the call to use one rule; task 2 is a step 1 lane and the pack-first list a step 2a lane, and AD-4 lets "SQL in the owning area" serve rows.
- Fix, AD-4, add: "A quantity the PRD's glossary defines is worked once, in `ocudocket/engine/`. A kind, job or warning module calls the engine and never works such a quantity itself. The next-expiring-lot call and the pack-first list call one engine function." Add FR-25 to its Binds, and FR-40 to AD-21's.
- Fix, Seams, add three rows:
  - "Engine: lots by day, shippable stock, the last day to ship, the next-expiring lot | Step 1 contract story"
  - "Engine: supply against need day by day, cover and short days, ported from the data study's script | Step 2a contract story"
  - "Engine: the order-by date, the supplier an order goes to, estimated arrival | Step 3 contract story"
- Fix, map row 4.7: add `ocudocket/engine/` and AD-1.

**H4. AD-15 contradicts the UX rule for clock times.**

- Location: AD-15, lines 289 to 290; Conventions, line 428; EXPERIENCE, "Number, date and time formats" (clock times "in the browser's time zone, followed by the zone's short name"; lengths of time such as "in 12 min").
- What is wrong: the server "produces every displayed figure, date and time", and the screen "never formats a number or a date". The server does not know the browser's time zone, and a length of time such as "in 12 min" goes stale between refetches. The decision log, the header's next reset, the humidity reading and the health view all show one, in four lanes. The conflict is not under "Asks of the upstream documents", so "this spine wins" and each lane will solve it its own way.
- Fix, AD-15, add: "One exception: a clock time and a length of time. The API carries the ISO value. One screen function, built in the skeleton, writes it in the browser's time zone in the form EXPERIENCE states. No other screen code formats a value." (The other way is to ask EXPERIENCE for one fixed zone. Put it to the owner as one decision.)

**H5. How a dashboard opens is decided for the demo only, and AD-8 miscounts the changed settings.**

- Location: AD-24, line 399; AD-16, line 305; AD-8, title and line 187; product-side table, lines 539 to 555; "What can run side by side", lines 597 to 598.
- What is wrong:
  - PRD open question 9 has two halves. AD-24 answers the demo half. For a local install EXPERIENCE says "It may ask you to sign in. Use the account {name}", and AD-16 says the account Sam signs in with "holds no role of its own", so that account cannot open the viewer. Which account opens it is not decided.
  - The viewer-only role has no name and no owner. Roles are in no ownership table, although AD-2 lists them as plug-ins. Two lanes touch the path: "task 4 with the dashboards" (step 1) and "the online demo" (step 2a).
  - The handoff (section 4) and the working log say IRIS BI needs a setting changed on the product's own web application. AD-8 says the poll interval is "one changed setting". Clearing the forced password change (handoff section 6) is a third change to something shipped.
- Fix:
  - AD-8: title "Documented calls only, and three changed settings"; list them: the poll interval, IRIS BI enabled on the product's web application, the forced password change cleared.
  - AD-16, add: "One role, `OcuDocket_Viewer`, opens the dashboard viewer and nothing else. Owner: step 1, task 4. On a local install the account Sam signs in with holds that role and no other, and the dashboard asks for that account." Change line 305 to match. (The other way is a second, viewer-only account named in the README. One decision for the owner.)
  - Add a row for roles to the product-side table: `OcuDocket_App` and the service account's role, skeleton; `OcuDocket_Viewer`, step 1, task 4.

**H6. The evidence the rules rest on is only in a gitignored log and a session scratchpad.**

- Location: line 25; front matter, `sources` and `companions: []`; AD-5, AD-7, AD-8 (lines 187, 189), AD-9, AD-12, AD-16 (lines 302, 304), AD-17; "Confirm on a running instance", lines 630 to 643.
- What is wrong:
  - `.memlog.md` is in `.gitignore`, so it is in no worktree and no lane can read it. The log says the spike files are "kept in the session scratchpad", which a cleanup removes. PRD section 6.1 and CLAUDE.md both say that behavior not in the handoff's test record is confirmed on a running instance before a story relies on it. So each lane must re-test what spikes A, B and C already settled, or rely on it unseen.
  - Facts a lane needs and cannot find: the name of the shipped queue item and its setting; the loader utility; how a sign-in learns that every license unit is in use; that the platform's own file serving gives fonts the wrong type and fails a deep link, which is why the screen needs a dispatch class; that a Python name with an underscore must be quoted from ObjectScript (the spine names `ocudocket_io` and `ocudocket_tools`); that a production cannot start inside the package manager's transaction (which bears on AD-10 with AD-17: the install's first reset must be a message to a running item); the 60-second stop grace; that `closeissue` on a waiting issue takes 5 seconds.
  - One recorded fact contradicts a rule: the service account with the two roles of line 304 "cannot reach the data model API", yet AD-1 has the adapter call the product as that account, and AD-13 has the installer create custom objects through that API.
- Fix:
  - Write the tested facts of the three spikes to a committed file (for example `docs/handoff/ocudocket-architecture-findings.md`, with no product source), list it under `sources`, and cite it from the ADs above.
  - Name in the spine, by name only: the shipped queue item and its setting (AD-8), and the loader utility's class (AD-8).
  - AD-16, add: "The installer's calls to the data model API run as {the account or role that the skeleton proves}." Add to "Confirm on a running instance": "Which account reaches the data model API | Skeleton".

### Medium

**M1. FR-1's "KPI reads also accept an as-of date" has no answer.**

- Location: AD-4, line 144; AD-5, line 156.
- What is wrong: cubes are built for the one active date. A KPI read for another date would need a rebuild (a read that changes state, against line 431) or a second route (against AD-4).
- Fix, AD-5, add: "A KPI read serves the active as-of date only. A request for another date gets a stated error. The next-expiring-lot call takes any date." Add FR-1's third consequence to the asks.

**M2. A KPI that needs the rules core has no route to a cube.**

- Location: AD-4, lines 144 to 145; product-side table, lines 541 to 546; line 598.
- What is wrong: PRD FR-27 adds "the value on order for covered parts" at step 2a, as a KPI over a cube (SM-8). Cover comes from the day-by-day comparison, which a cube cannot run; `bi` may call `core` only; no named record holds cover by part; and AD-13 says a custom object's name "comes from this spine". The two step 2a KPIs are also in no lane.
- Fix: add one home for rule results that a cube reads, written at recompute. Either a table in `OcuDocket.Store` (not permanent, recommended) or a named custom object (for example `OcuPartCover`). Owner: step 2a contract story. Add "the two KPIs of step 2a" to line 598.

**M3. The list of clock readers is incomplete.**

- Location: AD-3, line 136; AD-5, Prevents, line 153.
- What is wrong: the PRD also needs a real time for the baseline figures (FR-41), a chased mark (FR-21), press and visitor records (FR-37), a stale feed and the 24-hour count (FR-31), and a humid period that has passed (FR-22). The health view's cube must work from real time, which AD-5 says it prevents.
- Fix, replace line 136: "The clock is read through one method in `OcuDocket.Core`. Its callers are the feeds (fetch time, a stale feed, a humid period that has passed, the 24-hour count), every time OcuDocket records (log, press, visitor, feed event, baseline, chased mark) and the demo's timer. The rules core gets a real time only as an input. Nothing computed from the dataset uses it. A CI check fails on any other clock read." AD-5, add: "The feed-health cube is the one cube that works from real time."

**M4. The stale-command check mixes a global version with one decision's figures.**

- Location: AD-10, line 231; AD-9, line 198.
- What is wrong: on the shared demo the state version moves with every visitor's action and every reading. A check on the version would refuse most presses; a check on "the figures it rests on" needs more than a version.
- Fix, replace line 231: "Each command names its candidate's uid and carries the figures' fingerprint the API gave, with the amount agreed. The item refuses it when that candidate is no longer open or the fingerprint differs. A moved state version alone refuses nothing."

**M5. A candidate whose figures move is not covered.**

- Location: AD-6, lines 165 to 169; AD-19, line 338.
- What is wrong: AD-6 covers a candidate that returns. It does not say what happens when another action changes an open candidate's figures (PRD FR-11), or when a job has rows left after a Confirm (FR-19). Each kind's lane will choose between updating the record and making a new one, and a new one costs up to a minute of "getting ready".
- Fix, AD-6, add: "While a candidate stays open, a change in its figures updates the same record and its issue stays. A new record is made only for a candidate that returns after it was settled, undone or failed."

**M6. "Owner" is not defined, and the owner columns disagree in kind.**

- Location: AD-23, line 385; product-side table, lines 542 to 546; AD-13, line 268; EXPERIENCE, "Build-Step States".
- What is wrong:
  - AD-13 and AD-23 give a shape to a contract story. The table gives the humidity objects and `OcuFeedEvent` to "Step 1, task 3" and the step 3 objects to "Step 3", while the warning's issue seam (line 588) is the step 1 contract story's and needs `OcuHumidPeriod`.
  - Later steps change earlier surfaces (the on-time tile at step 3, the third task at step 4, `as-of` in the Core area at step 2b). Nothing says whether a later epic may edit an owned thing.
  - No owner for: the visitor cookie, the job half of the analysis process and Confirm, the roles.
- Fix, AD-23, add: "Only the owning epic's stories edit an owned thing. A later step that changes one does so in its own contract story, which lists the owned files it edits." In the table, write "Step 1 contract story" for the three humidity and feed objects and "Step 3 contract story" for `OcuPackListLine` and `ocuChasedTime`. Add the visitor cookie to line 583 and "the job half, Confirm" to line 590.

**M7. "What can run side by side" leaves the order of contract stories open.**

- Location: lines 594 to 599; AD-23, line 384.
- What is wrong: no row says when the step 2a contract story may start. AD-23 gives every later step a contract story, but none is shown for steps 2b, 3, 4, 5 or 6, and step 3's two kinds and its job share `ocuChasedTime` and the supplier rule. The assistant demonstration and the publication of the IPM package are in no row.
- Fix: add "the step 2a contract story" to the second row; replace the last row with one row per step, each led by its contract story; add "the assistant demonstration, after the MCP server and the online demo".

**M8. Three shared files have no "add a file" rule, and the generators are miscounted.**

- Location: AD-2, lines 119 to 127; AD-18, line 327; AD-21, line 356; line 585.
- What is wrong:
  - The README: every step adds to it (PRD section 7, FR-41), and the working log itself lists it among the shared files that need a rule.
  - `expected/`: "One file per dataset and as-of date" is a file every kind's lane appends to, against AD-2.
  - The home view: EXPERIENCE fixes one page with surfaces S5 to S10 in order. A routes file does not place a surface on it, so every area edits the home view.
  - AD-2 has a generator that collects routes; AD-18 and line 585 count three generators and name three others.
- Fix, AD-2 table, add: "README section | one file per area under `docs/readme/`, assembled by a generator"; "Expected answers | one file per dataset, date and area"; "Home-view surface | a slot the skeleton declares for each of S5 to S10, filled from the area's folder". AD-18 and line 585: "Four generators", with the routes.

**M9. Custom data has no named writer, and a plan has no create or delete.**

- Location: AD-13, line 264; AD-11, line 239.
- What is wrong: "Through the data API" names no writer, so `OcuSetting` or a chased mark could be written outside the journal and escape Undo. A plan row has "new values" only, while FR-16 creates purchase orders and an Undo of a create is a delete.
- Fix: add a "Written by" column to the product-side table: `OcuSetting`, `OcuPackListLine`, `ocuChasedTime`: the executor; `OcuCandidate`, `OcuHumidPeriod`: the recompute; `OcuHumidityReading`, `OcuFeedEvent`: the feed's message. Line 239: "each a create, a change or a delete of one row. The plan gives a created row its uid."

**M10. The reset's stated order builds cubes before the recorded sample is loaded.**

- Location: AD-12, lines 251 and 253.
- What is wrong: the order is binding ("in order"), and the baseline figures are recorded at its end, so the humidity KPI would be recorded empty. The "6 to 9 s" was measured with the shipped cubes, which AD-5 no longer builds.
- Fix: move "loads the recorded sample" before "builds the cubes". Drop line 253 or restate it without the shipped cubes.

**M11. A withdrawal inside a change can break FR-10.**

- Location: AD-7, lines 176 and 178.
- What is wrong: the reconciler runs "inside every change" and withdraws through `closeissue`, which took 5.0 s on a waiting issue (working log, spike A). One Approve that clears two other candidates then holds the one-job queue for 10 s or more.
- Fix, AD-7, add: "A withdrawal is its own message to `OcuDocket Changes`, queued behind the change that caused it. The change's log entry and its state version do not wait for it."

**M12. Parts of the operational envelope are silent.**

- Location: AD-17, lines 317 and 319; AD-18, line 329; AD-24; Conventions, lines 430 and 432; Deferred.
- What is wrong and fix, one line each:
  - Branches: "build branch" and "release tree" are undefined. Fix, AD-18: "Lanes merge into {branch}. The release tree is that branch with the built bundle, made by one CI job as {branch or tag}. The public default branch is the release tree."
  - Deploying to the demo server is neither decided nor deferred. Fix: one Deferred row, or "one script in `demo/`".
  - The host port's bind address is not stated, and the product's own pages share that port. Fix, AD-17: "The stack publishes one port, on the loopback address unless a configuration value says otherwise."
  - The predefined accounts. Fix, AD-16: "The installer gives every predefined account a generated password. No default password remains."
  - Line 432 says secrets are "only in `.env` on the host", but the service account's password is generated inside the instance, and the IPM path has no `.env`. Fix: say where it is kept.
  - Restart of a local install. Fix, AD-17: "A restart keeps state. With the demo setting on, every start ends in a reset."
  - Backup. Fix, AD-17: "Nothing is backed up. Removing the container removes the decision log."
  - Logging. Fix, Conventions: "The raw error goes to the production's event log with its code."

**M13. "Internal network" may cut off the weather source on the demo.**

- Location: AD-24, line 395; demo diagram, lines 483 to 499.
- What is wrong: a network with no way out would stop the weather fetch, and AD-20 hides the failure. The demo diagram has no edge to the weather source, unlike the local one.
- Fix: "The instance publishes no port. It keeps outbound access for the weather source." Add the weather source and its edge to the demo diagram.

**M14. Line 25 claims more than the working log records.**

- Location: line 25; Consistency Conventions, lines 420 to 434; names in the Structural Seed.
- What is wrong: "Every decision here was made by the owner on 2026-11-29 or follows from a test." The log's ten decisions (D1 to D10) do not hold the API conventions (base path, casing, envelope fields), the kind ids, the product-side name patterns, the production items' names, `OcuDocket_App`, the `ocu-` prefix, the date forms, or the folder names `contract/`, `expected/`, `ocudocket_io` and `ocudocket_tools`.
- Fix: put the conventions table and the names to the owner as one group and record the answer, or reword line 25: "The decisions are the owner's, of 2026-11-29. The conventions and names are the architect's, under them."

**M15. AD-17's list of what the package holds leaves out the data.**

- Location: AD-17, line 313.
- What is wrong: PRD FR-35 needs the IPM path to work "on an instance with no data loaded". The list has no datasets, no recorded sample, no expected-answers files and no `ocudocket_tools`. A Docker path that mounts them and an IPM path that cannot would be the divergence AD-17 names.
- Fix: add "the datasets, the recorded sample and the expected-answers files" to line 313, and "the tools package" beside the Python packages.

**M16. "Asks of the upstream documents" is incomplete.**

- Location: lines 620 to 628; Deferred.
- What is wrong: the list leaves out changes the spine makes. Fix: add each.
  - FR-41: the status call needs no sign-in (line 301).
  - FR-10 and FR-12: after a failed action, and for a remainder, the decision can be approved within about a further minute (AD-6, line 168).
  - FR-36, FR-47 and EXPERIENCE's guide: what the guide says while the decision it names is getting ready.
  - PRD section 5: "the tests run on every change" against tiers that run on merge (AD-22). Also replace "Every story that touches them" (line 371) with a path rule.
  - FR-1 (M1) and the clock times (H4), whichever way they are decided.
  - Name open question 11 in the Deferred row for the assistant demonstration.

### Low

- **L1. AD-16, line 306.** No way is named for the server to tell the MCP server from the screen. Fix: "A client names its kind once, at sign-in or, with sign-in off, in a header the generated client sets. The contract fixes the names. No call's body carries a channel."
- **L2. AD-18, line 327.** "Fail it on drift" has no meaning when outputs are never committed, and the path the token generator reads (a planning folder) is not fixed. Fix: "The build fails when the screen uses a token, a string key or an API type that its source does not define." Name the path of the DESIGN front matter.
- **L3. Undefined terms.** See the plain-language table. Fix: one line each for lane, signature test, version stamp, version gate, baseline figures, the README check.
- **L4. AD-10, line 230, against AD-22, line 375.** Fix: "the only caller of the executor, apart from tier 2 tests".
- **L5. AD-14, line 277, against AD-18, line 327.** "Generated client" or "API types"? The generators live in `web/`, and `mcp/` needs the same output. Fix: say which, and move that generator to `contract/`.
- **L6. AD-14, line 281.** No rule for how a build step makes itself known to the status call. Fix: "Each step's declaration states its build step. The status call collects them."
- **L7. Stack.** See point 4: TypeScript 6.0.3 against the log's 7.0.2, the Compose floor, OpenAPI, the component test runner, the ObjectScript test framework, the CI system, the weather source.
- **L8. Lean.** Rationale or measurements inside rules: AD-2 Prevents (line 116), AD-8 (line 187, the parenthesis), AD-5 (line 157, "about 0.2 s"), AD-12 (line 253), AD-26 Prevents (line 415). Fix: move them to the findings file of H6.
- **L9. API areas, lines 559 to 573.** The block has no column heads; an area is named "Core" like a layer; no area is named for the pack list or for "whether a dashboard can be opened" (line 399). UX items 8 and 9 (the dashboard's name, how many data loads the health view lists) are neither decided nor deferred.
- **L10. Conventions.** Line 422 omits `EnsLib`, which CLAUDE.md names. Line 423 names one Python package of three. Line 127 says tests sit "beside the layer", line 422 says `OcuDocket.Test.<Layer>`. No row for the screen's data pattern (who polls, how an area holds its data) or for the ObjectScript error idiom.
- **L11. Capability map.** No rows for PRD section 5. "No model, no key" is bound by no AD. Fix: ten rows, and one bullet in AD-25: "Nothing in the package, the screen or `mcp/` holds a model or a key."
- **L12. Dataset facts.** Where a dataset states its snapshot date and horizon is not said, and the generator (step 5) must write the same. The settings "set at install" (PRD FR-33) are not in AD-17's list of configuration values (line 318).
- **L13. AD-16.** No test walks every route of the contract without a session. Cookie attributes are not stated. Fix: "A test calls every route in the contract with no session and expects the 401. Cookies are HttpOnly and SameSite."
- **L14. AD-23, lines 386 to 387.** "No machine-wide lock" beside a cap on starts; "`ci/stack.sh` is the only way a stack starts" beside a CI job that runs `install.sh` word for word. Fix: "`ci/stack.sh` calls `install.sh`. In a lane and in CI nothing else starts a stack."
- **L15. Failures after the journal.** Not covered: a cube build or a reconcile that fails after the log entry says done, and a reset that fails after the data is cleared. Fix: one bullet in AD-11 and one in AD-12.
- **L16. AD-25.** How the MCP server signs in on a local install (the sign-in call and a session, or not), how a person gets it (the repository or a registry), and the proxy's path for the assistant are not stated. Fix: one bullet each, or one Deferred row.

## Count

| Severity | Findings |
| --- | --- |
| Critical | 0 |
| High | 6 |
| Medium | 16 |
| Low | 16 |
