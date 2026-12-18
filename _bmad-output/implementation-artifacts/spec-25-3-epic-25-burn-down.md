---
title: 'Story 25.3: Epic 25 burn-down'
type: 'chore'
created: '2026-12-12'
status: 'done'
baseline_commit: '1ff3bd04d3f2790c328c84f543464e6a4bdd5d73'
baseline_revision: '1ff3bd04d3f2790c328c84f543464e6a4bdd5d73'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['multiple-goals', 'oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** No test shows that a move leaves every supplier's delivery record alone (DW-628), the README does not say what happens to lines already delivered (DW-629), and the decision plan tests and `ApproveTest` can leave an analysis that never ends, which turns tier 2 red by chance (DW-597).

**Approach:** Add the on-time tests to `MoveSuppliersPlanTest`, change one README sentence, and make the tests press a decision only when no analysis of its issue can be left behind. Test and README text only.

## Boundaries & Constraints

**Always:**
- On-time counts are read where the tile and the KPI read them: `OnTimeTest.Tile()` (the Kpi area) and `OnTimeTest.Values()` (the KPI gate), over `OcuDocketOnTime`. The product's own `SupplyShipmentCube` is read too, because it is the only shipment cube that the product's synchronization updates.
- The synchronization is the product's own task, `SC.Core.Tasks.SynchCube`, run before the baseline read and again after the Approve. Its status is asserted.
- Shipments and shipment lines are compared by `uid`, over every column (constant `SELECT *`).
- In `DecisionPlanCase`, a record is listed only once `Issues.AnalysisReady` answers 1 for its issue: the reconciler's own condition, called and not copied. A wait has a hard cap, and reaching it fails an assertion.
- Every change to a product row is put back by the test and read back.

**Never:**
- No product code change. No edit to a file in `held-files.txt`, or to `ShippingRuleCase`, `ListsCase`, `IssueKpiFixture`, `ReconcileTest` or any other test class not named in the tasks.
- If a count or a row moves, stop with the measurement. Never loosen the test or change the product to make it pass.
- No longer settle and no change to `ci/tier.sh`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| As supplied | `move-short`; `move-all` | Baseline counts equal `expected/` (`step-1-engine`). After the Approve: same tile, KPI values and product cube; 0 of 1,777 shipments and 0 of 2,786 shipment lines differ | No error |
| A changed order holds a delivered line | One shipment on the way, of an order the plan changes, is recorded as delivered before the baseline; each option | Its supplier's baseline count is one higher than supplied. After the Approve nothing moves | The arrival is put back to null |
| Press (`DecisionPlanCase`) | Any option | Analysis ready, then listed, then pressed; no analysis of the issue is left before the Approve | Cap reached: failed assertion |
| Second `Raise` in one test | Record already listed | Returns at once | No error |
| The product raised its own issue (`ApproveTest`) | It did so between the cube build and the SQL-made issue | That issue's analysis is ended before the press; the SQL-made issue keeps its status | Cap reached: failed assertion |
| The product raised none (the usual case) | `ApproveTest` | No wait | No error |

</intent-contract>

## Code Map

- `src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls` -- `Prepare`, `Press`, `Approve`, `Revert` (puts noted fields back, empty as null), `Noted`, `^||MoveSuppliersPlanBefore(object, uid, field)`. The class doc and the `CommandSource` doc say "a test record has none" (no issue): no longer true.
- `src/OcuDocket/Test/BI/OnTimeTest.cls` -- `Tile`, `Values`, `Engine`, `Suppliers`: class methods, reuse them. An Approve's recompute builds `OcuDocketOnTime` (AD-5); before the baseline call `..Recompute()`.
- `src/OcuDocket/Test/Flow/DecisionPlanCase.cls` -- `Press` calls `..Raise()`. `ShippingRuleCase.Raise` recomputes, which queues a reconcile, then calls `..ListNow(uid)` (defined in `ListsCase`). `..` finds an override in `DecisionPlanCase`, so only its subclasses change.
- `src/OcuDocket/Flow/Reconcile.cls` -- `StartAnalyses` records the `issueUid` and starts the analysis, for unlisted records only. `ListRecords` lists on `Issues.AnalysisReady`. `Closable` closes on `Issues.Settled`.
- `src/OcuDocket/Product/Issues.cls` -- `AnalysisReady`, `Settled`, `CloseOne` (public).
- `src/OcuDocket/Test/Flow/MoveSuppliersListTest.cls` -- `IssueOf(uid)`, reuse it. `Pass` is the sibling wait.
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls` -- `SendCommand`, `ClearIssues` (read only). `ClearIssues` deletes an issue that already reads closed without ending its analysis.
- `src/OcuDocket/Test/Flow/ApproveTest.cls:424,461,799,818` -- the four calls of `ReconcileTest.SqlIssue`, which builds the head cube and only then adds the issue.
- `docs/readme/39-move-suppliers.md` (last paragraph); `python/tests/test_readme_move_suppliers.py` (the phrase list of the last test).

## Tasks & Acceptance

**Execution:**
- [x] `src/OcuDocket/Test/Flow/DecisionPlanCase.cls` -- (DW-597)
  1. Override `ListNow(uid)`: send reconciles (`SendCommand`) until the record holds an `issueUid`, wait until `AnalysisReady`, then `##super(uid)`.
  2. Add a class method `EndAnalysis(issue)`: wait until `Issues.Settled`, `CloseOne`, then report an error if an uncompleted row of `OcuDocket_Product.Analysis` is left for the issue.
  3. Both waits share one capped loop (one check a second, at most 150). Between checks it runs the product's own `SC.Core.Tasks.CheckIssueAnalysisStatus`, the step of its minute task that moves a waiting analysis to `workflow`.
  4. `Press` asserts `AnalysisReady` of the record's issue right after `Raise`, and asserts `EndAnalysis` just before it returns the id.
  5. Update the class doc.
- [x] `src/OcuDocket/Test/Flow/ApproveTest.cls` -- (DW-597) Add one helper that calls `SqlIssue` and then `DecisionPlanCase.EndAnalysis` for each other issue of the fixture's KPI. Use it at the four call sites. Add the forced test (AC 4). Update the class doc.
- [x] `src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls` -- (DW-628, DW-597) Add one helper for the on-time check and four short test methods (two options, each from the two starts of the matrix). Add the forced press test (AC 3). Update the two docs named above.
- [x] `docs/readme/39-move-suppliers.md` -- (DW-629) Replace "Shipments already sent keep their supplier." with: "An order whose supplier changes may also hold lines that the earlier supplier has already shipped or delivered, and those shipments and deliveries stay recorded against that supplier."
- [x] `python/tests/test_readme_move_suppliers.py` -- Pin the new sentence in place of the old phrase.

- [x] [Lead] `src/OcuDocket/Test/Flow/DecisionPlanCase.cls` `Press` doc comment -- the test-shortcut statement of the Lead rulings.
- [x] [Lead] The pins of the product property (Lead rulings): record under Design Notes ("Product property") the test and assertion for (a) and for (b); add a test for (b) if none asserts it, at the lowest tier that makes the product's own call.
- [x] [Lead] Two open issues for one decision: record under Design Notes the answer and the guard; HALT `blocked` if production can hold two.

- [x] [Smoke] DW-597, third path (found by the lead's full tier 2 on the tree merged with Epic 24): a test that raises the decision without `Press` leaves its analysis running, because the clean-up (`IssueKpiFixture.ClearIssues`) deletes an issue it cannot close yet. Seen in `OrderShortPartsPlanTest.TestTheFullOrderAsksFirstWithItsAgreeText...`; `StopBuyingPlanTest.TestCancelAndDeferEachSet...` has the same shape. -- `src/OcuDocket/Test/Flow/DecisionPlanCase.cls` -- after every test and before the clean-up, end the analysis of the decision that the test raised (`EndAnalysis` of the issue its record holds), under the conditions of "Lead rulings, rework 1".
- [x] [Smoke] The forced test for it: a raise without a press, then the teardown, leaves no uncompleted analysis of that issue; without the new teardown it fails every time (Rule 19 mutation recorded). It stays in the suite.

**Acceptance Criteria:**
1. Given a stack with step 3 on and the product's synchronization run before and after, when `move-short` and, from the same start, `move-all` are approved, then each supplier's delivered and on-time counts, every shipment and every shipment line are unchanged.
2. Given the README part, when it says what Approve changes, then the new sentence is there once, the old one is gone, and `ci/readme.py check` passes.
3. Given a press in `MoveSuppliersPlanTest`, when the test then starts an analysis of the decision's issue if it has none (as the product's minute task does) and approves, then no analysis of that issue is left uncompleted. On the old order of calls this fails every time.
4. Given an open decision in `ApproveTest` that the head cube counts, when the product raises and analyzes its own issue before the SQL-made issue is added, then after the Approve no analysis of it is left uncompleted. Without the helper's wait this fails every time.
5. Given each class that extends `DecisionPlanCase`, and `ApproveTest`, when it runs, then it passes and the uncompleted-analysis count is not above its value before the class.

### Review Findings

Code review 2026-12-12 (full-opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, all complete). 40 raw findings from the layers and 1 from the review's own measurement, in 23 entries: high 0, medium 6, low 16, false 1.

- [x] [Review][Patch] medium: the forced `ApproveTest` test failed when the product's minute task had started the analysis first (the product then refuses the test's own start) [src/OcuDocket/Test/Flow/ApproveTest.cls:459] (blind, edge, gap)
- [x] [Review][Patch] medium: both forced tests read the count "after the Approve" before the reconcile that the Approve queues had run; they now settle it first [src/OcuDocket/Test/Flow/ApproveTest.cls, src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls] (blind, edge, gap)
- [x] [Review][Patch] medium: no assertion showed an uncompleted analysis before it was ended, so both forced tests could turn vacuous; both now assert a count above 0 first [same files] (gap)
- [x] [Review][Patch] medium: the tier 3 pin of "a real Approve leaves no unfinished analysis" never read the approved decision's own analysis; it now does, before and after the choice [src/OcuDocket/Test/Tier3/Flow/DecisionFlowTest.cls] (auditor)
- [x] [Review][Patch] medium: the "two open issues" answer cited guards that do not cover the product's own task; measured and rewritten under Design Notes (auditor)
- [x] [Review][Patch] low: the waits were capped in checks, and one check can wait 120 s for a reconcile; they are now capped in seconds too [src/OcuDocket/Test/Flow/DecisionPlanCase.cls] (blind, edge)
- [x] [Review][Patch] low: `EndAnalysis` could close an issue before its task's id was written; it now waits for the condition `MoveSuppliersListTest.Waits` [src/OcuDocket/Test/Flow/DecisionPlanCase.cls] (edge)
- [x] [Review][Patch] low: nothing showed that the product's synchronization moves its cube; the delivered start now asserts it, and the cube is read for every supplier [src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls] (blind, edge)
- [x] [Review][Patch] low: two comments said more than the code does (what `Uncompleted` counts; who closes the pressed issue) [src/OcuDocket/Test/Flow/DecisionPlanCase.cls, src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls] (blind, edge)
- [x] [Review][Patch] low: the shipment line half of AC 1 had never been seen red; mutation run and recorded (gap)
- [x] [Review][Patch] low: AC 5 had no `mutation:` line and the "old sentence is gone" half of AC 2 had not been seen red; both recorded (gap)
- [x] [Review][Patch] low: the notes on (a) named one test that does not pin the wait and gave a wrong reason for the plan tests (auditor)
- [x] [Review][Patch] low: the Ledger line contradicted the Lead rulings, and the Architecture line left out AD-8 (auditor)
- [x] [Review][Defer] medium: the product can close the one open issue of a decision that is still open, which loses the decision until a reset [src/OcuDocket/Flow/Reconcile.cls `ReconcileKind`] — deferred: pre-existing, outside the footprint; DW-632, `escalated`
- [x] [Review][Defer] low: `StopBuyingPlanTest`'s test of the failed settle write reads the record before the reconcile fails it, by time only — deferred: the class may not be edited here; DW-633, `wontfix-accepted`
- [x] [Review][Defer] low: the `CommandSource` comments of `StopBuyingPlanTest` and `ShortTodayPlanTest` are out of date — deferred: neither may be edited here; DW-634, `wontfix-accepted`

Rejected:
- false: `EndAnalysis` on an issue with no analysis yet strands one (blind, edge, auditor). Measured: 5 of 5 such issues were closed, and the product's own analyze step then started no analysis on them.
- low: the README sentence covers fewer shipments than the old one (blind, edge). By design: the sentence is approved as worded (Lead rulings).
- low: AC 3's text still says the test starts an analysis if there is none (auditor, gap). The record is listed only with a ready analysis, so there is always one; "Decided in-stage" says so, and the AC's outcome is what the test asserts.
- low: another reconcile could run between the close and the Approve (edge). The fixture pauses the reconciler's timer, and a second `Raise` writes nothing and queues nothing.
- low: an issue the product inserts after `SqlIssueEnded` has read the others (edge). The added issue is there by then, and the product makes none for a record that has one.
- low: the wait for a ready analysis does not stop early on a spent issue (edge). It only delays a red by at most 150 s.
- low: a missing tile, or a tile with fewer rows, raises an error instead of a worded failure (edge). The test is red either way.

#### Code review, rework 1 (2026-12-12)

Re-review of the rework (full-opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, all complete) and of the lead's tier 2 limit edit. 31 raw findings from the layers and 1 from the review's own measurement, in 18 entries: high 0, medium 3, low 14, false 1. The two `[Smoke]` items are confirmed fixed.

- [x] [Review][Patch] medium: the status write-back sat in the wait that `Press` and `ApproveTest` share, so a press hid an issue the product had closed under an open decision (DW-632), which failed the press before the rework. Only the teardown may write the status back now, a press of such a decision fails, and the teardown fails the test with an error that says the product closed the issue when no Approve had decided the record. A new forced test pins both [src/OcuDocket/Test/Flow/DecisionPlanCase.cls, src/OcuDocket/Test/Flow/OrderShortPartsPlanTest.cls] (blind, edge, gap)
- [x] [Review][Patch] low: the teardown logged "ended N" for analyses it could not end, and counted before its wait [src/OcuDocket/Test/Flow/DecisionPlanCase.cls `EndRaised`] (blind, edge, auditor)
- [x] [Review][Patch] low: a candidate record that could not be read made the teardown answer OK, against its own comment [same] (blind, edge, auditor)
- [x] [Review][Patch] low: a refused status write was dropped and reported as an analysis "still running" [same, `EndAnalysis`] (blind)
- [x] [Review][Patch] low: `ProductTasks.Reopen` repeated `IssueKpiFixture.SetIssueStatus`; removed, so `ProductTasks.cls` is as before the rework [src/OcuDocket/Test/Product/ProductTasks.cls] (blind, auditor)
- [x] [Review][Patch] low: the class comment left out `OrderShortPartsPlanTest` and gave the old cause (an analysis not yet waiting when the clean-up runs), which was inference and was not what was measured [src/OcuDocket/Test/Flow/DecisionPlanCase.cls] (blind, auditor)
- [x] [Review][Patch] low: AC 5's recorded mutation no longer goes red, because the teardown ends what a press leaves; confirmed on a stack and replaced under Verification (gap)
- [x] [Review][Patch] low: the notes said every subclass settles its reconciles before the teardown; two do not. Corrected under Design Notes; no code change, as no test of the two approves without `Press` (blind, edge, gap, auditor)
- [x] [Review][Defer] medium: the teardown's log line never shows in a tier 2 run log, because `ci/tier.sh` keeps only a class's `RES` lines; the ruling's purpose ("shows in the run log") is met only when a class is run by hand [ci/tier.sh `session`] (gap, auditor), deferred: this story's intent forbids a change to `ci/tier.sh`; DW-636, `escalated`
- [x] [Review][Defer] medium: the product's close of an open decision's issue also leaves the analysis, its task and its process waiting, in production (review's own measurement), deferred: DW-632 owns it; measurement added there

Rejected:
- low: no test shows that the teardown leaves another decision's analysis alone (gap). It reads one issue uid from one record; a second live analysis would add tier time at the limit (DW-635).
- low: the `ci.yml` comment leaves out tier 3's 8.25 min "because this job installs no Chromium", while tier 3 keeps that term for its npm packages and image (blind, auditor). The sentence is true and the 63 min it starts from hold this job's own downloads; with the term the rule would give 121. The value is the Planner's grant. For the lead.
- low: the limit's figures predate this rework, and the old comment's "raise it again past N s" is gone (blind, edge). The two forced tests add about half a minute locally (inference), and DW-635 splits the tier.
- low: the forced test rests on the product's close under a waiting analysis (gap). On purpose: a product fix turns it red at its precondition.
- low: a record with no `issueUid` whose issue the product is already analyzing is not covered (edge). The ruling names the record's `issueUid`; `ci/tier.sh`'s count still shows such a leftover.
- low: with a stuck product every teardown waits to its cap (edge). Each one is a red test that says so.
- low: the run table of the implement stage was not measured on its patched source (auditor). All five classes and `ApproveTest` ran on the final source here (Verification).
- false: an `issueUid` with no analysis yet would be closed and analyzed later (edge). The reconcile records the uid only after it started the analysis, and round 1 measured 5 of 5 such issues closed with no later analysis.

## Spec Change Log

- 2026-12-12 (lead): re-opened, rework 1 (trigger: smoke, the merged full tier 2): DW-597's third path; two [Smoke] tasks.

- 2026-12-12 (lead): Planner ruling option A applied (DW-597, DW-631); three [Lead] tasks added.

## Review Triage Log

### 2026-12-12 — Review pass
- verdicts: the layers reported 8 (blind hunter), 14 (edge case hunter), 3 plus 5 notes (verification gap) and a descriptive audit (intent alignment); grouped by root cause into the 11 rows below: high 0, medium 3, low 7, false 1; 4 patched, 7 rejected
- findings:
  - `[medium]` `[patch]` forced press test (AC 3) has dead branches and re-asserts what Press ensured (blind, edge, gap, intent) — the branches removed; the test asserts an analysis existed and that none is uncompleted before and after; both mutations observed red
  - `[medium]` `[patch]` `Uncompleted` returns 0 when its SQL fails (edge, gap) — returns -1 on SQLCODE below 0
  - `[low]` `[patch]` `ApproveTest.SqlIssueEnded` reads the other issues with no SQLCODE check (blind, edge) — returns an error status on SQLCODE below 0
  - `[low]` `[patch]` `ProductTasks` header names `SC.Core.Tasks.MasterTask`, the class is `SC.Tasks.MasterTask` (blind) — comment corrected
  - `[medium]` `[reject]` Press ends the analysis through EndAnalysis only by close, so no tier 2 test covers the real press (blind, intent) — the Lead ruling names it a test shortcut and the Press doc says so; the real press is pinned by tier 3 `DecisionFlowTest`
  - `[low]` `[reject]` `IssueOf` of `MoveSuppliersListTest` used from the shared base (blind, intent) — the spec names it for reuse (Reuse, Rule 2)
  - `[low]` `[reject]` `OnTimeCase` quits before Revert after a failed `DeliverOne`, and leaves the snapshot global (blind, edge, gap) — the class clean-up puts noted rows back and `Kill` of a process-private global is harmless
  - `[low]` `[reject]` shipment counts 1777 and 2786 hard-coded (blind, edge, gap) — the matrix states them as the supplied dataset's figures; a different count is a halt, not a tolerance
  - `[low]` `[reject]` `CountsOff` uid case and tile row order (blind, edge) — read from the same suppliers list, green in 8 runs; no reachable mismatch shown
  - `[low]` `[reject]` `DeliverOne` arrival format, volatile columns in `SELECT *`, concurrent minute-task status check, repeated reconcile sends in the wait, `CheckStatus` unused status, `Fill` kind default, README sentence wording, tier.sh as the only catcher of the EndAnalysis removal in sibling classes (blind, edge, gap) — no failure shown in 14 runs; the README sentence is the owner-approved text; the sibling catch is the designed DW-510 count
  - `[false]` `[reject]` Press continues when the issue is empty (edge) — the ready assertion fails first, so the test is red

### 2026-12-12 — Review pass (rework 1)
- verdicts: 28 findings (blind 6, edge case 12, verification gap 7, intent alignment 3 divergences) — high 0, medium 0, low 22, false 3, maybe-false 3; 5 rows patched (one root cause counted once), 0 deferred, rest rejected
- findings:
  - `[low]` `[patch]` `ProductTasks.Reopen` drops its SQL result and returns nothing; the class doc says each step never raises (blind 1, edge 1 and 11, gap 6) — `Reopen` returns a status (error on SQLCODE below 0), `Reached` quits not-settled on an error, the doc states it
  - `[low]` `[patch]` `Reopen` has no recorded mutant (gap 1) — mutant run on a fresh stack, seen red, `mutation:` line written
  - `[low]` `[patch]` the forced test passes a name that is not its own, and a literal "closed" (blind 5, edge 8) — the real method name and `Issues.#Closed`
  - `[low]` `[reject]` `Reopen` is a write inside a polling check (blind 2) — both docs state it; moving it is a restructure with no harm named
  - `[low]` `[reject]` the forced test covers one path; a second teardown call, no-op paths, task and process not asserted (blind 3, gap 4, edge 9) — the other paths are not reachable in the product's flow; the second teardown finds no issue and was green in 5 runs; the count of uncompleted analyses is the product's own observable
  - `[low]` `[reject]` only the issue of `KindUid` is ended; a second issue of the trigger is not (blind 4, edge 6, gap 2) — the lead's ruling, and the product holds one open issue per decision (Design Notes)
  - `[low]` `[reject]` no log line for a reopen, a log line when the end failed, the test name in the log (blind 6, edge 5) — the line for an ended analysis marks the case, and a failed end is the teardown's error status next to it
  - `[false]` `[reject]` a queued reconcile closes the reopened issue again (edge 3) — each subclass settles its reconciles before `##super` reaches the teardown, and the forced test settles first
  - `[maybe-false]` `[reject]` a reopen races a close in flight (edge 2); a slow-starting analysis the count misses (edge 7); the reconcile header not yet written after `Settle` (gap 7) — each would be a low at most; no run showed it (12 green runs)
  - `[low]` `[reject]` `IssueOf` returns empty on an unreadable table (edge 4) — nothing to end, and the tier count catches a leftover
  - `[low]` `[reject]` the forced test's preconditions pin the product's current close under an analysis (edge 10, gap 5) — it is a forced test of that fault; a product fix turns it red at its precondition on purpose
  - `[false]` `[reject]` a failed `OnAfterOneTest` status does not fail the test (edge 12) — the mutant run shows the test reported failed with the error
  - `[low]` `[reject]` the other four chains reach the teardown by inheritance with no test (gap 3, intent 1) — the `ci/tier.sh` count is the backstop; the log line appeared for a test that never calls the hook
  - `[false]` `[reject]` `ApproveTest` gets no teardown (intent 2) — the lead's ruling keeps it out
  - `[low]` `[reject]` `Reopen` is a product row write not put back and read back (intent 3) — the row is the test's own issue, deleted by `ClearIssues` right after

## Design Notes

**Lead rulings, rework 1 (2026-12-12; Contest Planner by delegation; binding):**
- The teardown ends ONLY the analysis of the decision that test raised, found by its issue (the `issueUid` of the record `KindUid`), never every analysis on the instance.
- It lives in `DecisionPlanCase` only. `ApproveTest` and tier 3 `DecisionFlowTest` keep asserting "no unfinished analysis" on the real path and get no such teardown.
- It logs what it ended: the class, the test and the count, in the unit-test output, so a test that starts leaving analyses shows in the run log. Nothing to end logs nothing, or a count of 0, at your choice.
- A teardown whose wait reaches its cap is an error status of the test, never silent.
- Every subclass's own `OnAfterOneTest` must reach it (they call `##super`; `ShippingRulePlanTest` restores the dataset first: check the order).
- DW-632 (the product can close an open decision's issue) is not this story's: no production change. In a test run it is recognized only by the full signature: the record failed with the cause `product`, its issue closed, and no press. Record each on DW-632 with its second of the minute and re-run that class once; anything else is a real failure.
- The tier 2 limit (109 minutes, with its pin) is the lead's own edit in the same review; the split is DW-635.

**Lead rulings (2026-12-12; Contest Planner by delegation, option A; binding, do not re-open):**
- Both test changes are allowed, tests only: `DecisionPlanCase.Press` waits, lists, then closes the issue; `ApproveTest` ends the product's own extra issue before the press. The README sentence is approved as worded.
- **`Press`'s doc comment says plainly that this is a test shortcut:** it closes the issue itself, as the reconciler does for a withdrawn decision, and the real press is tested elsewhere, so the plan tests do not cover the workflow.
- **The product property must be pinned:** (a) name the tests that still exercise Approve's wait for the issue to leave the workflow (`AwaitAction`); (b) name the test that shows a real Approve (the product's own call) leaves no unfinished analysis. If no test pins (b), this story adds one. Candidates to read: `ApproveTest`, tier 3 `ApproveFlowTest` and `DecisionFlowTest`, `ci/tier3/*.test.sh`. A mention of the wait is not a pin: name the assertion.
- **The forced tests stay in the suite.**
- **`ApproveTest`'s fault is its own ledger entry, DW-631,** closed by its forced test; the link to the hosted occurrence rests on timing. DW-597 closes later, on the lead's five-run proof at 0.6 CPU for every `DecisionPlanCase` class.
- **Can production code ever hold two open issues for one decision?** Answer it in this spec with the guard cited (file and method). If it can, HALT `blocked`: that is a product fault, and a test fix must not cover it.
- The classes under "Not covered" are recorded on DW-600; no work on them.

**Rework 1: the cause as measured, and the teardown (2026-12-12; one throwaway stack, `s253r1`, capped at 0.6 CPU, installed first attempt, taken down after).**
- **The leak, shown.** `OrderShortPartsPlanTest` before the teardown: the uncompleted count (`OcuDocket_Product.Analysis`, `%IsCompleted = 0`) rose from 0 to 1 in the first run, and by one in each of five more runs of its single test `TestTheFullOrderAsksFirst...`. The leftover row named `order-short-parts__all`, and its issue row was deleted, as the lead saw.
- **The cause is not the one the task names, for this test.** Read at the start of the teardown, the issue of that record already read **closed** and its latest analysis still read `workflow`, with its task held (3 of 3 probes, each run on this test). So `ClearIssues` did not skip a close it could not make: there was nothing left to close. The test writes its own press record (no `Press`) and its Approve fails; the reconcile that the failed Approve queues calls the product's `kpiissues`, which closes the issue of a record that no longer counts and leaves the analysis, its task and its process running (E-46). Waiting did not end it (40 s). `closeissue` on the closed issue did not end it either.
- **What ends it.** With the issue's status written back to `workflow` by SQL, the product's `closeissue` ended it: the analysis read `terminated` and the count fell to 0, after about 5 s. The teardown does exactly that (`IssueKpiFixture.SetIssueStatus`, then `Issues.CloseOne`), on the issue of the test only, which `ClearIssues` deletes right after. `Press` and `ApproveTest` never do it (`EndAnalysis`'s `reopen` is 0 for them).
- **The task's variant** (a raise that leaves an issue the clean-up cannot close yet) is covered by the same wait: `EndAnalysis` waits until the issue waits on its task (`MoveSuppliersListTest.Waits`) while the product's own status check runs between checks. It was not seen to leak here: in `StopBuyingPlanTest` the issue of `TestCancelAndDeferEachSet...` read `workflow` with its analysis at the teardown, which `ClearIssues` closes properly (count 0 after with the teardown removed). The state "issue open, analysis workflow" does not occur in the product's flow, and the product's status check does not repair it (150 checks without a change), so no forced test is built on it.
- **The teardown.** `DecisionPlanCase.OnAfterOneTest` calls `EndRaised`, then `##super`. Every subclass's own `OnAfterOneTest` ends with `##super` (`MoveSuppliersPlanTest`, `ShippingRulePlanTest`, `ShortTodayPlanTest`, `OrderShortPartsPlanTest`), after its own settling or restoring and before `ListsCase.OnAfterOneTest`, which runs `Clean`; `StopBuyingPlanTest` has none and inherits it. `StopBuyingPlanTest` and `ShippingRulePlanTest` do not settle their reconciles first; none of their tests approves without `Press`, so no reconcile is queued there that could close an issue under the teardown, and one that did would end in the cap's error (inference). It ends only the analysis of the issue that `KindUid`'s record holds and only when the product holds that issue. It logs `class test: ended N uncompleted analysis(es) of the issue <uid> (the record is <state>)`, or `could not end N`, when N is above 0, and nothing otherwise. Its waits end in an error status at the cap (150 checks or 150 s), which the manager reports as a failed `OnAfterOneTest`.
- **Logged in the runs.** `OrderShortPartsPlanTest`: one line for `TestAFailedApproveWithoutAPress` and one for `TestTheFullOrderAsksFirst...`, every run. `StopBuyingPlanTest`: one line for `TestCancelAndDeferEachSet...`, every run. `MoveSuppliersPlanTest`, `ShippingRulePlanTest`, `ShortTodayPlanTest`: none (their `Press` ends the analysis).
- **Layers.** The one write of an issue's status is `Test.Product.IssueKpiFixture.SetIssueStatus`, which was there already (`ci/layers.py`, AD-1 c, lets only the Product layers name the product's tables). `ProductTasks` is as it was before the rework.

| Class (final source, stack at 0.6 CPU) | Runs | Total, failed | Seconds | Uncompleted before, after |
| --- | --- | --- | --- | --- |
| `OrderShortPartsPlanTest` | 3 | 7, 0 each | 136, 90, 91 | 0, 0 each |
| `StopBuyingPlanTest` | 3 | 5, 0 each | 77, 77, 76 | 0, 0 each |
| `MoveSuppliersPlanTest` | 1 | 15, 0 | 227 | 0, 0 |
| `ShippingRulePlanTest` | 1 | 7, 0 | 52 | 0, 0 |
| `ShortTodayPlanTest` | 1 | 8, 0 | 96 | 0, 0 |

An earlier source (the same teardown, `Reopen` still in `DecisionPlanCase`) ran the same classes on a first stack: `OrderShortPartsPlanTest` 7 of 7 three times (157, 110, 108 s), `StopBuyingPlanTest` 5 of 5 three times (82, 78, 78 s), `MoveSuppliersPlanTest` 15 of 15 (230 s), `ShippingRulePlanTest` 7 (51 s), `ShortTodayPlanTest` 8 (97 s), all with the count 0 then 0. No DW-632 signature was met in any run.

**Product property, rework 1: can production leave an analysis behind, as the test did? (Code review, 2026-12-12.)** Measured on a throwaway stack with steps 0, 1, 2a and 3 on (`cr2s`), on the decisions the install raised, with the product's own Approve and no test subclass.

**After a failed press: no, because a real press makes the product's call first.** `completeissueworkflow` takes the task and resumes the analysis process, and that process sends the Approve and ends by itself when the Approve has answered, whatever the answer. The test's Approve is sent by the test, with a press record written by hand and no such call, so the task is never taken and the process keeps waiting.
- **Why the record stops counting:** its state. The KPI counts records that are open or confirmed; `Action.Failed` sets `failed`. The cause does not enter the count. It matters for our own close only: `Reconcile` steps 1 and 7 close the issue (`closeissue`, which ends a waiting analysis) of a withdrawn record or one failed with the cause `product`, not of one failed with the cause `action`. That issue is left to the product's own close (`kpiissues`), which ends no waiting analysis; after a real press none waits.
- **The decision and its issue after a failed press:** the record is `failed` with the cause `action`, with one failed log entry, and is not raised again before a reset; the issue goes from `workflow` to `workflow action triggered`, `workflow action error` and `closed`.
- **Who sends an Approve:** only `Product.Analysis.Decided`, after the product resumed it (`Api.Decisions` builds one for the press record and does not send it).

| Case | Uncompleted before, after | What ended it |
| --- | --- | --- |
| A press of `stop-buying__all` over HTTP, after a purchase order line's value changed with no recompute since: "the amount of the option is now 293562.50, not the 343457.50 shown" | 1, 0 | The process itself, 5.2 s after the task was taken; the press answered 200 `failed` in 5.4 s |
| The executor refuses a row of the plan (`ApproveFlowTest`, `zz-break`, through the area and the product's call) | 1, 0 | The process itself |
| A press of `order-short-parts__all` with another amount, with the Approve's wait for the issue cut at once (`ActionWithin` 0 on the stack's copy), so that the reconcile closed the issue under the process | 1, 0 | The process itself, 32 s after the task was taken, with its logged timeout (E-143) |
| `shipping-rule__all` withdrawn while its analysis waited | 1, 0 | Our `closeissue` (step 1) |
| A decision withdrawn while its analysis ran (the analysis item held back) | 1, 0 | The product closed the issue; its minute task then set the issue back to `workflow`, and the reconciler's timer closed it, about a minute after the item ran again |

A failed read-back was read in the code, not measured: the executor's `failed` and `not-put-back` results take the same path as a refused row (`Approve.Fail`).

**The same leftover does occur in production in one case, which is not a press: DW-632.** When the product closes the issue of a decision that is still open, its analysis, task and process are left waiting for good. Forced on `move-suppliers__all` (the record kept from the KPI for one `kpiissues` call, then open again): the issue read `closed`, the reconciler failed the record with the cause `product` 4 s later, and the uncompleted analysis was still there when the watch ended, 148 s after that. None of our steps reads a closed issue again. DW-632 owns the fault and its ruling stands; the measurement is added there, because its fix must also end that analysis, and `closeissue` cannot once the issue reads closed.

**Pinned by:** `ApproveFlowTest.TestAPlanTheDataApiRefusesLeavesNoRowFailsTheDecisionAndSpendsItsIssue` (tier 3: one uncompleted analysis of the issue before the real failed press, none after it), beside `DecisionFlowTest` for the applied one. The teardown does not hide the fault: an issue closed under the waiting analysis of a record that is neither `settled` nor failed with the cause `action` fails the test, in the press and in the teardown (`OrderShortPartsPlanTest.TestAnIssueTheProductClosedUnderAnOpenDecisionFailsThePressAndTheTeardown`).

**Measured (plan stage, 2026-12-12)** on one throwaway stack, `ocd-epic-25-p253`, first-attempt install, taken down after. **Nothing moved, so there is no halt.**

| Supplier | On time / delivered: before and after both options |
| --- | --- |
| SUP-0001 | 287 / 304 |
| SUP-0002 | 186 / 292 |
| SUP-0003 | 247 / 276 |
| SUP-0004 | 240 / 259 |
| SUP-0005 | 159 / 267 |
| SUP-0006 | 262 / 269 |

- 0 of 1,777 shipments (59 columns) and 0 of 2,786 shipment lines (14 columns) differ, `lastUpdatedTime` included. The tile, the KPI values and the product's cube are the same.
- `SynchCube` synchronizes five shipped cubes, `SupplyShipmentCube` among them, and none of ours. It did pick up a hand-changed shipment, so the check is real.
- **For the lead and the owner:** in the supplied data no changed order holds a *delivered* line. The orders that change supplier hold 5 (`move-short`) and 18 (`move-all`) shipments, all still on the way. As supplied, a wrong change to those shipments would show in the rows but not in the counts. Hence the second start, with one of them delivered (SUP-0002 187 / 293): nothing moved there either. When the shipments were then given the new supplier by hand, the rows (5 and 18), the tile, the KPI and the product's cube all differed.
- The README sentence therefore says "shipped or delivered". It covers the owner's words and the old sentence, and it is true of the supplied data.

**DW-597: the granted fix is needed but is not enough.** 25.2's diagnosis holds for the old order. But when the press settles a record whose analysis *waits*, the product closes the issue and still leaves the analysis, its task and its process (addendum E-46). With only the wait added, a `StopBuyingPlanTest` press that settles its record left one each time (3 of 3), and the one run of `ShippingRulePlanTest` left one. Closing again and the product's clean-up tasks did not end it. `closeissue` on an issue that still waits does end it, in 5 s, so `Press` does that last. In a real press the product's own call resumes the process, so the product is not affected. The change stays inside `DecisionPlanCase`; the lead can still route it to release readiness.

Prototype of wait, list, close (every test method of the four classes passed and no analysis was left; one clean-up failure is under Known limits):

| Class | Seconds before | Seconds after |
| --- | --- | --- |
| `StopBuyingPlanTest` | 36 | about 70 |
| `ShippingRulePlanTest` | 29 | 48 |
| `ShortTodayPlanTest` | 61 | 95 |
| `MoveSuppliersPlanTest` | 53 | 102 |

That is about 2.5 minutes more locally. The four on-time tests add about 1 minute (inference). A hosted runner may take twice as long (inference), against about 29 minutes of room. Without the early status check, each press waits for the minute task, up to a minute (21 presses).

**`ApproveTest` has a different fault with the same end.** It writes its record already listed and never waits on a real issue. `SqlIssue` builds the cube while the record is open, then adds the issue. If the product's minute task runs in between, it raises and analyzes an issue of its own, and the reconcile after the Approve closes that issue while its analysis runs.
- Forced on the stack: 3 of 3 left an analysis; with the wait and close, 0 of 2.
- The hosted orphan fits: the time inside its issue uid is 02:10:00.35 UTC, just after a minute boundary and about a minute before the class ended (worked back from the 90 s settle), which is where these four tests run.
- Seven unforced runs, one of them on a slowed container and two with the product's tasks looping, did not hit the window.

**Product property (Lead rulings; rewritten by the code review, which read each assertion and its query).**

(a) **Approve's wait for the issue to leave the workflow** (`Flow/Action.cls`, `AwaitAction`, called by `Approve.Action` and `Approve.Fail`) is still tested by:
  - Tier 2 `ApproveTest` (its `ZzApproveCommand` overrides no wait; each record holds a SQL-made issue, through `SqlIssueEnded`):
    - `TestAnApproveWhoseIssueStillReadsWorkflowWaitsActionWithinWarnsAndStaysApplied`: "the wait ended after ActionWithin, not before" (the measured seconds are at least `ActionWithin`) and "one warning says the issue still reads workflow" (the event log, one row).
    - `TestAnApproveQueuedBehindTheSlowestReconcileAnswersAppliedWithinThePressDeadlineWhenItsIssueNeverLeavesTheWorkflow`: "the cut wait is logged as a warning that names the deadline".
    - `TestAnApproveWhoseStatusReadThrowsWarnsAndStaysApplied`: "one warning says the status could not be read", which only `AwaitAction` writes.
  - Tier 3 `DecisionFlowTest.TestAChoiceThroughTheProductClosesTheIssueAndSettlesTheDecision`: "it read the status workflow action triggered at once, within 2 polls", the wait against the product's own status change.
  - Not a pin: `ApproveTest.TestAnApproveWhoseIssueHasLeftTheWorkflowSpendsLessThanOutsideWaitSecondsOutsideItsWait` asserts an upper bound only and would pass with no wait.
  - The plan tests lost nothing here: `MoveSuppliersPlanTest`, `StopBuyingPlanTest` and `ShortTodayPlanTest` replace `AwaitAction` with an empty method and did so before this story. `ShippingRulePlanTest` calls the real one, whose issue `Press` has now closed, so it returns at once.

(b) **A real Approve leaves no unfinished analysis** is pinned at tier 3 by `DecisionFlowTest.TestAChoiceThroughTheProductClosesTheIssueAndSettlesTheDecision`. The test posts the Approve to the decisions area, which calls the product's `completeissueworkflow`.
  - Before this review it asserted `ReconcileTest.Waiting()` = 0. That counts, on the whole instance, the workflow tasks that are not complete and the rows of `OcuDocket_Product.Analysis` with `%IsCompleted = 0`. Its third count, the product's own analyses, reads the warning kind's KPI only, so it never saw this decision's.
  - The review added assertions read by the decision's own issue: "the real Approve leaves no analysis of the decision's issue uncompleted" (`DecisionPlanCase.Uncompleted`: rows of `OcuDocket_Product.Analysis` for the issue with `%IsCompleted = 0`; the test asserts 1 before the choice and 0 after it) and "the product's analysis of the decision's issue has ended" (`SC_Core_Data_Internal.IssueAnalysis`, `completed`). Mutation under Verification.
  - `ApproveFlowTest.TestAnApproveThatEndsTwoDecisionsWithdrawsBothAndLeavesNothingInTheProduct` asserts the same instance counts for three decisions, and the product's analysis status of the two withdrawn ones.

**Two open issues for one decision: no, because the product makes an issue only for a record that has none, and our only raise is serialized.** Measured by the review on a throwaway stack (`cr253`), because the product's code is deployed and cannot be read.
- **What each side checks.** Our one raise is `Reconcile.ReconcileKind` -> `Issues.Raise` (`kpiissues`), in the change item, which runs one job (`Ops/ChangesItem.cls`, pool size 1). It checks nothing itself. The product's minute task raises through its own step (`SC.Core.Tasks.UpdateKPIIssue`) in another process, so the two are not serialized with each other. The product checks on both paths (its answer counts `newIssue` and `existIssue`), but no unique index backs the check (`SC.Core.Data.Internal.Issue` has `uidIndex` only), so the "no" for the same instant rests on the measurement, not on a lock we can cite.
- **Back to back,** our raise then the task, and the task then our raise, for an open record not yet raised: one issue each time.
- **From two processes,** our `kpiissues` call and the product's task started together, 0 to 39 ms apart: 7,440 records not yet raised, 0 with two open issues. Through the real reconcile command with the task at a random moment beside it: 250 records, 0 with two.
- **What our code does if it ever found two:** `Issues.IssueOf` returns one (not closed first, then the lowest uid); `Reconcile.StartAnalyses` records that one on the record. Steps 1 and 7 close only the recorded issue. Nothing of ours would close the other: the product closes it at the first raise after the record stops counting, and leaves its analysis, task and process behind (E-46).

**Found by the same measurement, and not covered by any test fix: the product can close the one open issue of a decision that is still open.** When our raise and the product's minute task work the same KPI at the same moment, each can read a short or empty list of the KPI's records (they share one listing in `^IRIS.Temp.DeepSee.Listing`; the cause is an inference, the effect is measured), and it then closes, as `noLongerValid`, every open issue that is missing from its list.
- Two processes, 100 open records a round: 62 rounds, 1,539 of 6,200 records had their issue closed while still open. Ten a round: 41 of 1,000. One record whose issue was already open: 1 of 300.
- **The real path** (one new open decision, one reconcile of the change item, the product's task once within 0.25 s of its start): 1 of 250. The next reconcile failed that decision with the cause `product` (AD-7, `FailRecords`), and it is not raised again before a reset. With no task beside it: 0 of 60.
- The task runs once a minute, so a given reconcile meets it seldom (inference: about 2 in 100,000 for each kind on this machine, more on a slower one). It fits DW-481's two sightings (a listed record failed, its issue closed) and could stop an install, whose wait ends when a record is failed (inference).
- It is the product's fault and reaches our production code (`Flow/Reconcile.cls`, `Product/Issues.cls`), outside this story's footprint. Filed as DW-632, `escalated`, for the Planner.
- Options, none measured: (1) the reconcile leaves raising to the product's minute task, so that one process works the KPIs (listing can take up to a minute longer, and AD-7 changes); (2) the reconcile does not raise while the product's task runs (narrows the window, does not close it); (3) accept it, and report it to the product. The review would measure (1) first.
- Any test class that raises a decision can meet it: its record then reads failed with the cause `product`, or its wait for a ready analysis reaches the cap.

**Measured for 25.3 (this run).** The classes ran one per call on throwaway stacks of the working tree; "before" is a stack of `HEAD` (the tree before this story's source changes), same class order. Seconds are the class run only. The uncompleted count (`OcuDocket_Product.Analysis`, `%IsCompleted = 0`) was read before and after each class by the class's own session: 0 before and 0 after in every run below, on both sides.

| Class (order 1) | Test methods | Seconds before | Seconds after |
| --- | --- | --- | --- |
| `MoveSuppliersPlanTest` (first, fresh stack) | 10 before, 15 after | 102 | 251, 227 |
| `StopBuyingPlanTest` | 5 | 70 | 71, 71 |
| `ShippingRulePlanTest` | 7 | 60 | 48, 48 |
| `ShortTodayPlanTest` | 8 | 64 | 94, 96 |
| `ApproveTest` | 28 before, 29 after | 122 | 137, 137 |

Order 2 on a fresh stack: `ApproveTest` first, 217 s, 29 of 29 pass, count 0 then 0; `MoveSuppliersPlanTest` then, 194 s, 15 of 15 pass, count 0 then 0. Every run passed with 0 failed. The two figures of an "after" cell are the first stack (source before the last refactor of two product-task calls into `Test.Product.ProductTasks`) and the final source on a second fresh stack. The five new methods in `MoveSuppliersPlanTest` cost about 2 minutes together (the four on-time tests about 20 to 25 s each once the stack is warm, a few more on a fresh stack); the old 102 s of a fresh stack includes the first-use cost that the warm classes after it do not pay. Nothing moved: no supplier's counts, no shipment and no shipment line differed in any run (1,777 shipments and 2,786 shipment lines compared before and after each Approve).

After the review patches (a fresh stack each; the siblings `StopBuyingPlanTest`, `ShippingRulePlanTest` and `ShortTodayPlanTest` were not re-run, as the patches touch only `Uncompleted`'s unreadable-table answer for them): `MoveSuppliersPlanTest` 15 of 15 pass in 217 s, count 0 then 0; `ApproveTest` all pass in 168 s, count 0 then 0.

**What the on-time tests read.** Tile (`OnTimeTest.Tile`), KPI values (`OnTimeTest.Values`) and the product's `SupplyShipmentCube` (MDX over the supplier name and the state against the requested arrival, 18 cells), the product's own `SC.Core.Tasks.SynchCube` run before the baseline and again after the Approve (status asserted; it is reached through `Test.Product.ProductTasks`, because only the Product layers may name the product's classes, AD-1 c). The baseline counts are asserted equal to `expected/` (`OnTimeTest.Engine`), plus one on time and one delivered for the supplier of the shipment given an arrival in the delivered start.

**Occurrences covered:**
- `ApproveTest` (hosted 48693836998): the `ApproveTest` task.
- `StopBuyingPlanTest` (hosted 48747915265): `DecisionPlanCase`. Its issue was raised at 09:15:58.96, just before a minute boundary.
- `MoveSuppliersPlanTest` (local, 1 of 5): `DecisionPlanCase`.
- The 25.2 run noted on DW-507: `ShortTodayPlanTest` by `DecisionPlanCase` and `ApproveTest` by its own task (inference: no times were kept).

**Who the base change reaches:** `StopBuyingPlanTest`, `ShippingRulePlanTest`, `ShortTodayPlanTest` (held, not edited) and `MoveSuppliersPlanTest`. For each, the pressed record now names a closed issue, so `Approve.AwaitAction` returns at once. Epic 24's `OrderShortPartsPlanTest` extends this base on the feature head (d7cb3265), so it inherits the change at the integrate-forward: run it then, with the count read before and after.

**Known limits:**
- With its issue closed, a record that an Approve leaves open (`StopBuyingPlanTest`, the failed settle write) is failed by the next reconcile about a second later. The test reads the state before that and passed in every run.
- One `StopBuyingPlanTest` run failed in `OnAfterAllTests`: `ClearRaised` met an issue of the kind that never ended. Likely cause (inference): the minute task raised it from a cube not yet rebuilt after the last clean-up, the case `BuildCandidateCubes` describes. The window exists on the unchanged code too. If it recurs, record it; do not fix it here.

**Not covered** (no edit planned):
- `ShippingRuleTest`, `StopBuyingListTest`, `QuietStopBuyingTest`: they list through `ShippingRuleCase.Raise` before the analysis waits. They never press, but a clean-up can still delete an issue whose analysis has just started.
- `AnalysisRestartTest`: it lists first, then waits for the analysis itself, and never presses.
- `MoveSuppliersListTest`, `ShortTodayListTest`: they already wait (`Pass`).
- `ConfirmTest`, `PackFirstListTest`: a job's analysis has no task and ends by itself.
- `MinimumDaysTest`: its press changes a setting and lists nothing; `ClearRaised` clears what it raised.
- Tier 3 `FailTest`, `WithdrawTest`, `DecisionStopTest`, `CandidateReconcileTest`: they use `SqlIssue` with the same window. Tier 3 does not count analyses.

**Ledger:** DW-628 (AC 1), DW-629 (AC 2) and DW-631 (AC 4) are addressed. DW-597 (AC 3 and 5) stays open until the lead's five-run proof at 0.6 CPU (Lead rulings).

**Architecture:** AD-5 (our cubes, full build), AD-7 (`AnalysisReady` lists a decision), AD-11 and AD-13 (only purchase orders and lines are written; keys are `uid`s), AD-22 (tier 2, throwaway stack). AD-8 (no product task class is called) binds the product code and still holds there; the tests alone call two of the product's tasks, through `Test.Product.ProductTasks`, as the "Always" list and task 1.3 ask.

**Reuse (Rule 2):** the `ListNow` override extends `ListsCase.ListNow`. It does not call `MoveSuppliersListTest.Pass`, which recomputes again, uses its own condition and polls every 3 seconds. `ApproveTest` calls `DecisionPlanCase.EndAnalysis` and keeps no copy.

**New file:** `src/OcuDocket/Test/Product/ProductTasks.cls` (tests only) holds the two calls of the product's minute-task steps (`Synch`, `CheckAnalysis`), because `ci/layers.py` (AD-1 c) lets only `src/OcuDocket/Product/` and `src/OcuDocket/Test/Product/` name a product class. `DecisionPlanCase.CheckStatus` and `MoveSuppliersPlanTest.Synch` call it.

**Integration (Rule 1):** no service or module is introduced. Consumes: Story 25.2's plan and test class, Epic 2's on-time KPI. Consumed-by: every class on `DecisionPlanCase`, and Story 26.3.

**Decided in-stage (implement, review pass 1):** the forced press test no longer carries the "start an analysis if the issue has none" branches: after `Press` the issue is always analyzed and ended, so those branches could not run. The test asserts that an analysis is uncompleted before the press, that none is after the press and none after the Approve and its reconcile (code review). `Uncompleted` answers -1 for an unreadable table, so no assertion on 0 passes over it.

**Needs held-file grant:** none. **Needs planning change:** none.

## Verification

Run from the working directory, each command in one foreground call with `timeout: 600000`, with `TMPDIR` and `OCD_STACK_ROOT` set to the session scratchpad. **Throwaway environment:** one `ci/stack.sh` stack at a time, started only when `docker compose ls -a | grep ocd-epic-25` shows nothing. Never the dev slot.

**Commands:**
- (loop) `cd python && python3.12 -B -m unittest tests.test_readme_move_suppliers` -- expected: OK.
- (loop) `python3 -I ci/readme.py check` -- expected: exit 0.
- (once) `bash ci/tests/python-unit.test.sh > "$TMPDIR/pyunit.log" 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' "$TMPDIR/pyunit.log"` -- expected: rc=0 and no line.
- (once) `bash ci/static-checks.sh` -- expected: rc 0.
- (once) `git diff --stat -- python/ocudocket python/ocudocket_io contract web expected ci src/OcuDocket ':!src/OcuDocket/Test'` -- expected: empty.
- (once) `bash ci/stack.sh up --name s253`, then one class per call through `ci/stack.sh session --name s253 SC`, run as `ci/tier.sh` runs it. Create `/tmp/ocd-unit/OcuDocket/Test` in the container first. Read the uncompleted-analysis count before and after each class (up to 90 s to settle).
  - `OcuDocket.Test.Flow.MoveSuppliersPlanTest` first, alone on the fresh stack; then `StopBuyingPlanTest`, `ShippingRulePlanTest`, `ShortTodayPlanTest`, `ApproveTest` (all in `OcuDocket.Test.Flow`).
  - Then `down`, and on a second fresh stack: `ApproveTest` first, then `MoveSuppliersPlanTest`. Then `down`.
  - Expected: each total equals its `Test` methods with 0 failed, and no count rises.

**Rework 1 (2026-12-12, lead; applies to the two open `[Smoke]` tasks only).** Evidence from the lead's full tier 2 on the tree merged with Epic 24: the leftover's issue (46268DAC..., `order-short-parts__all`) was none of the four pressed ones; its issue row was already deleted; `OrderShortPartsPlanTest.TestTheFullOrderAsksFirst...` raises without `Press`. Each subclass's `OnAfterOneTest` settles its reconciles, then `##super` reaches `ListsCase.OnAfterOneTest`, then `Clean`, then `IssueKpiFixture.ClearIssues`, which closes an issue only when it waits on its workflow task and deletes it in any case. **Confirm this cause yourself on a stack before fixing it** (read the code, and show the leftover count rising on a class that raises without a press); record the confirmed cause under Design Notes. Scope: tests only; the one source file is `src/OcuDocket/Test/Flow/DecisionPlanCase.cls`, plus the class that holds the forced test (choose the one where it fails every time; `OrderShortPartsPlanTest` is free to edit: Epic 24 is merged). Do not touch `ci.yml` or its pin. Held files (Epics 18 and 27) stay untouched.
- Verification on ONE throwaway stack at a time (`ci/stack.sh`, name it `s253r1`; start it only when `docker compose ls -a | grep ocd-epic-25` is empty; `TMPDIR` and `OCD_STACK_ROOT` set to the session scratchpad): `OrderShortPartsPlanTest` and `StopBuyingPlanTest` three times each, then `MoveSuppliersPlanTest`, `ShippingRulePlanTest` and `ShortTodayPlanTest` once each, one class per call, the uncompleted-analysis count before and after each (settle up to 90 s) and the teardown's log line of what it ended. To make the old fault likelier while diagnosing, you may cap your own stack's container with `docker update --cpus 0.6 <container>` after its install. Record each class's total, failed count and seconds. Take the stack `down` before you return (`docker compose ls -a | grep ocd-epic-25` empty).
- DW-632 signature, when met in a run: the record failed with the cause `product`, its issue closed, and no press. Record each (class, test, second of the minute) in the spec and re-run that class once; anything else is a real failure.
- The forced test: a raise without a press, then the teardown, leaves no uncompleted analysis of that issue; without the new teardown it fails every time. Record its mutation (the teardown removed, seen red) here as a `mutation:` line.
- `mutation:` (Rework 1, the teardown) the `OnAfterOneTest` override removed from `DecisionPlanCase` (a copy loaded into the stack). Seen red, 3 of 3 runs (one on the first stack, two on the second): `OrderShortPartsPlanTest.TestAFailedApproveWithoutAPressLeavesNoAnalysisOfTheDecisionsIssueUncompletedAfterTheTeardown`, on "no analysis of the decision's issue is uncompleted after the teardown" only (the Approve fails, the issue reads closed and one analysis is uncompleted before the teardown, as the earlier assertions show); the count rose by one each run. The repository's class loaded back, and the test ran green in every run after. Without `Reopen` the same test reaches the cap: with the issue closed under its waiting analysis, 40 s of waiting and a second `closeissue` ended nothing (measured, not run as a mutant).
- `mutation:` (Rework 1, the reopen, implement stage's source) the status write removed (a copy loaded into a fresh stack, `s253r1v`). Seen red: `TestAFailedApproveWithoutAPressLeavesNoAnalysisOfTheDecisionsIssueUncompletedAfterTheTeardown` ("the teardown ends it" with "still running after 150 checks", and "no analysis ... uncompleted after the teardown") and `TestTheFullOrderAsksFirst...` (the teardown's error); 2 uncompleted left. The repository's class loaded back: 7 of 7 green, count 2 before and 2 after (the mutant's leftovers).
- **Code review, rework 1 (2026-12-12), on the final source.** One class per call, the uncompleted count 0 before and 0 after each, 0 failed. Fresh stack at 0.6 CPU (`cr2t`): `OrderShortPartsPlanTest` 8 of 8 (167 s, first class), `StopBuyingPlanTest` 5 (77 s), `ShippingRulePlanTest` 7 (50 s), `ShortTodayPlanTest` 8 (96 s), `ApproveTest` 29 (141 s), `MoveSuppliersPlanTest` 15 (227 s). Second fresh stack (`cr2u`, no cap), other order: tier 3 `ApproveFlowTest` 5 of 5 (305 s), `StopBuyingPlanTest` 5 (50 s), `OrderShortPartsPlanTest` 8 (77 s). No DW-632 signature in any run other than the forced one. Mutations, each on the stack's copy and put back:
  - `mutation:` the `OnAfterOneTest` override removed. Seen red: `TestAFailedApproveWithoutAPress...`, on "no analysis of the decision's issue is uncompleted after the teardown" alone; the count rose from 0 to 1.
  - `mutation:` the status is not written back (`SetIssueStatus`). Seen red: the same test, on "left uncompleted after 150 checks" and the count; the log line reads "could not end 1".
  - `mutation:` the error for an issue closed under an undecided record removed from `EndRaised`. Seen red: `TestAnIssueTheProductClosedUnderAnOpenDecision...`, on "the teardown answers an error that says so".
  - `mutation:` `EndAnalysis` writes the status back by default. Seen red: the same test, on "what a press calls answers an error" and the two assertions after it.
  - `mutation:` `Product.Analysis.Approved` leaves a timer running, so the process never ends. Seen red: the tier 3 failed press, on "a failed Approve leaves no analysis of the decision's issue uncompleted" alone.
  - `ci/tests/package-files.test.sh` rc 0 with the limit at 109; the limit's arithmetic holds (63 x 35/24.5 = 90.0; 3269 - 2619 - 90 = 560 s, 9.3 min, twice that rounded up 19), and the edit changed only the comment, the value, the pin and the pin's mutant.

**Shared surfaces:** the `Press` and `ListNow` of every class on `DecisionPlanCase` (named above); the README part's pinned phrases. No list, roster or schema changes.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Mutations to record (Rule 19),** on the stack's own copy, each put back (the tree is byte-identical afterward: `git status --short` lists only this story's files, and the stack's copy was compared with `cmp`):
- AC 1: `mutation:` the plan of `move-suppliers` also sets the new supplier on the shipments of each order it changes (the stack's `kinds/move_suppliers.py`, the change item restarted). Seen red: all four on-time tests. From the supplied start: "the product's shipment cube reads as before" and "no shipment differs, in any column" (the tile and the KPI values do not move, because no changed order holds a delivered line). From the delivered start (both options): "the tile reads as before", "the on-time KPI values read as before", "the product's shipment cube reads as before", "every supplier's counts are still the baseline's" and "no shipment differs, in any column". Put back: the file compared identical with the repository's, and `TestAnApproveOfMoveAllLeavesAShipmentAlreadyDeliveredWithTheEarlierSupplier` ran green after.
- AC 2: `mutation:` "already shipped or delivered" becomes "already shipped and delivered" in the README part. Seen red: `test_the_part_says_once_that_shipped_and_delivered_lines_stay_with_the_earlier_supplier` and `test_the_part_states_the_rule_the_options_and_what_approve_changes` (2 failures of 11). Put back from a copy; `cmp` identical; 11 of 11 green.
- AC 3: `mutation:` the `ListNow` override removed from `DecisionPlanCase` (a copy loaded into the stack). Seen red: `MoveSuppliersPlanTest.TestAPressLeavesNoAnalysisOfTheDecisionsIssueUncompletedAfterTheApprove` (the "analysis ... is ready when the record is pressed" and "the decision has an issue" assertions) and `TestAnApproveOfKeepCallsNoExecutorAndSaysNothingWasChanged` (the ready assertion; every press fails it). Separately `mutation:` the `EndAnalysis` line removed from `Press` (a copy loaded into the stack): the forced test goes red on "no analysis of the decision's issue is uncompleted before the Approve" and "... is left uncompleted after the Approve", and the count after the test is 1 (seen again after the review patch); in `StopBuyingPlanTest` the same removal passed all 5 methods and the count rose from 1 to 2 (only `ci/tier.sh`'s count catches it there). Put back by loading the repository's class; the forced test ran green after.
- AC 4: `mutation:` the ending of the other issues dropped from `ApproveTest.SqlIssueEnded` (a copy loaded into the stack). Seen red: `TestTheAnalysisOfAnIssueTheProductRaisedBeforeTheSqlIssueIsEndedBeforeThePress` ("no analysis of the product's issue is uncompleted before the press" and "after the Approve"; the count rose by 1). Put back; 2 of 2 green afterward, 14 to 15 s each.

The forced tests stay in the suite: `MoveSuppliersPlanTest.TestAPressLeavesNoAnalysisOfTheDecisionsIssueUncompletedAfterTheApprove` (AC 3), `ApproveTest.TestTheAnalysisOfAnIssueTheProductRaisedBeforeTheSqlIssueIsEndedBeforeThePress` (AC 4), and the four on-time tests (AC 1).

**Code review (2026-12-12), on the patched source.** Two fresh throwaway stacks, one class per call, the uncompleted-analysis count read before and after each: 0 then 0, 0 failed. First stack: `MoveSuppliersPlanTest` 15 of 15 (239 s), `ApproveTest` 29 of 29 (135 s). Second stack: `StopBuyingPlanTest` 5 (92 s), `ShippingRulePlanTest` 7 (47 s), `ShortTodayPlanTest` 8 (91 s), `ApproveTest` 29 (136 s), `MoveSuppliersPlanTest` 15 (198 s), tier 3 `DecisionFlowTest` 5 of 5 (211 s). Mutations, each on the stack's copy and put back:
- AC 1, lines: `mutation:` the plan also sets another order on one shipment line of an order it changes (the stack's `kinds/move_suppliers.py`). Seen red: `TestAnApproveOfMoveShortLeavesEverySuppliersDeliveryRecordAlone`, on "no shipment line differs, in any column" alone.
- AC 1, the product's cube: `mutation:` `ProductTasks.Synch` runs nothing. Seen red: `TestAnApproveOfMoveShortLeavesAShipmentAlreadyDeliveredWithTheEarlierSupplier`, on "the product's synchronization took the delivered shipment into its cube".
- AC 2, the old sentence: `mutation:` the old sentence put back beside the new one. Seen red: `test_the_part_says_once_that_shipped_and_delivered_lines_stay_with_the_earlier_supplier`.
- AC 3: `mutation:` the `ListNow` override removed. Seen red: the forced press test, on "an analysis of the decision's issue is uncompleted before the press" and the ready assertion (the record is listed with no issue, so every time). `mutation:` `EndAnalysis` removed from `Press`. Seen red: the same test, on the counts after the press and after the Approve and its reconcile.
- AC 4: `mutation:` the ending dropped from `SqlIssueEnded`. Seen red: the forced `ApproveTest` test, on the counts before the press and after the Approve and its reconcile.
- AC 5: pinned by `ci/tier.sh`'s count for each class. `mutation:` the `OnAfterOneTest` override removed from `DecisionPlanCase`. Seen: the count rose from 0 to 1 across `OrderShortPartsPlanTest`'s forced test, which `open_check` fails (`ci/tier.sh` itself was not run). `EndAnalysis` removed from `Press` no longer raises the count, because the teardown ends what the press leaves (`StopBuyingPlanTest`: 5 of 5 pass, count 1 then 1, three teardown lines in the class's output); only `MoveSuppliersPlanTest`'s forced press test is red for it.
- Product property (b): `mutation:` `Product.Analysis.Approved` leaves a timer running, so the process never completes. Seen red: `DecisionFlowTest.TestAChoiceThroughTheProductClosesTheIssueAndSettlesTheDecision`, on "the real Approve leaves no analysis of the decision's issue uncompleted" and "no task and no analysis process waits".

**QA (stage qa 1, 2026-12-12; no test file created, none changed).** On one throwaway stack (`q253`, first-attempt install, taken down after), one class per call, the uncompleted-analysis count read before and after each (settle up to 90 s), all 0 then 0, 0 failed: `StopBuyingPlanTest` 5 of 5 (125 s, first class on the fresh stack), `ShippingRulePlanTest` 7 of 7 (46 s), `ShortTodayPlanTest` 8 of 8 (97 s), `MoveSuppliersPlanTest` 15 of 15 (201 s), `ApproveTest` 29 of 29 (137 s). Tier 1: `test_readme_move_suppliers` 11 OK; `ci/readme.py check` exit 0. Nothing moved: no supplier count, shipment or shipment line differed.
- mutation (QA, AC 2): "already shipped or delivered" became "already shipped and delivered" in the README part → `test_the_part_says_once_that_shipped_and_delivered_lines_stay_with_the_earlier_supplier` and `test_the_part_states_the_rule_the_options_and_what_approve_changes` red; restored from a copy, `cmp` identical, 11 of 11 green.
- mutation (QA, AC 3): the `EndAnalysis` line removed from `DecisionPlanCase.Press` (a copy loaded into the stack) → `MoveSuppliersPlanTest.TestAPressLeavesNoAnalysisOfTheDecisionsIssueUncompletedAfterTheApprove` red on "no analysis of the decision's issue is uncompleted before the Approve" and "... left uncompleted after the Approve"; the repository's class loaded back, green.
- mutation (QA, AC 4): the ending of the other issues dropped from `ApproveTest.SqlIssueEnded` (a copy loaded into the stack) → `ApproveTest.TestTheAnalysisOfAnIssueTheProductRaisedBeforeTheSqlIssueIsEndedBeforeThePress` red on "before the press" and "after the Approve"; the repository's class loaded back, green.
- AC 1 (QA): the implement stage's recorded mutation stands (not re-run: no source touching it changed in the review patches); the four on-time test names exist and ran green.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Tests and README text only; the product-code diff is empty. DW-628: four on-time tests in `MoveSuppliersPlanTest` (two options, each from the supplied start and from a start with one shipment of a changed order recorded as delivered) read the tile, the KPI values and the product's `SupplyShipmentCube` around the product's own `SynchCube`, and compare every shipment (1,777) and shipment line (2,786) by uid. Nothing moved. DW-629: the README sentence replaced and pinned. DW-597 and DW-631: `DecisionPlanCase` lists a record only once `Issues.AnalysisReady` and `Press` ends the analysis (a test shortcut, stated in its doc); `ApproveTest` ends the product's own extra issue before the press; two forced tests stay in the suite.

**Product property.** (a), (b) and the two-issues question are answered under Design Notes, as rewritten by the code review; the implement stage added no test, the review added assertions to `DecisionFlowTest`.

**Files changed.** `docs/readme/39-move-suppliers.md` (the sentence), `python/tests/test_readme_move_suppliers.py` (pin), `src/OcuDocket/Test/Flow/DecisionPlanCase.cls`, `src/OcuDocket/Test/Flow/ApproveTest.cls`, `src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls`, new `src/OcuDocket/Test/Product/ProductTasks.cls` (the product's task calls, which `ci/layers.py` lets only the Product layers name; a footprint extension, tests only), this spec.

**Review.** Patches applied: 4 (forced press test made non-vacuous, `Uncompleted` and `SqlIssueEnded` SQL error paths, a class name in a comment). Deferred: none. Rejected: 7, each with its reason in the triage log. Follow-up review recommended: false (no high; patched 2 medium).

**Verification.** `test_readme_move_suppliers` OK (11); `ci/readme.py check` exit 0; python-unit rc 0 (1,593 tests); `ci/static-checks.sh` rc 0; the product-code diff is empty; `MoveSuppliersPlanTest` 15 of 15, `StopBuyingPlanTest` 5, `ShippingRulePlanTest` 7, `ShortTodayPlanTest` 8, `ApproveTest` 29 (order 1), `ApproveTest` then `MoveSuppliersPlanTest` (order 2), the uncompleted count 0 then 0 in every run; mutations seen red for AC 1 to 4.

**Residual risks.** DW-597 closes only on the lead's five-run proof at 0.6 CPU. `MoveSuppliersPlanTest` grows from about 102 s to about 200 to 250 s. A simultaneous `kpiissues` call and product minute task made no second issue in 7,690 tries, but can close the only one of an open decision (DW-632).

### Rework 1 pass (2026-12-12)

Status: done
Blocking condition: none

**Summary.** The two [Smoke] tasks, tests only. `DecisionPlanCase.OnAfterOneTest` ends, before the clean-up, the analysis of the issue the record `KindUid` holds (`EndRaised`, logged, a capped wait is an error status); `ProductTasks.Reopen` writes the workflow status back on an issue that reads closed under a waiting analysis, so the product's close ends it. The measured cause differs from the lead's: the issue was already closed (the failed Approve's reconcile closes it under the analysis), see Design Notes "Rework 1". The forced test is `OrderShortPartsPlanTest.TestAFailedApproveWithoutAPressLeavesNoAnalysisOfTheDecisionsIssueUncompletedAfterTheTeardown`.

**Files changed.** `src/OcuDocket/Test/Flow/DecisionPlanCase.cls`, `src/OcuDocket/Test/Flow/OrderShortPartsPlanTest.cls`, `src/OcuDocket/Test/Product/ProductTasks.cls`, this spec.

**Review.** Patches applied: 3 roots (the `Reopen` status, the forced test's name and constant, a recorded `Reopen` mutant); deferred: none; rejected: the rest, each with its reason in the triage log. Follow-up review recommended: false (no high patched).

**Verification.** Implement stage, 0.6 CPU stack: `OrderShortPartsPlanTest` 7 of 7 x3 (136, 90, 91 s), `StopBuyingPlanTest` 5 of 5 x3 (77, 77, 76 s), `MoveSuppliersPlanTest` 15 (227 s), `ShippingRulePlanTest` 7 (52 s), `ShortTodayPlanTest` 8 (96 s); count 0 then 0 in every run. After the review patches, a fresh stack: `OrderShortPartsPlanTest` 7 of 7 (about 130 s) and `StopBuyingPlanTest` 5 of 5, count 0 then 0; the teardown logged one ended analysis each for `TestAFailedApproveWithoutAPress...`, `TestTheFullOrderAsksFirst...` and `TestCancelAndDeferEachSet...`. `ci/static-checks.sh` rc 0; python-unit rc 0; `test_readme_move_suppliers` OK; `ci/readme.py check` exit 0; the product-code diff is empty. DW-632 signature: none met.

**Residual risks.** DW-597 closes on the lead's five-run proof. The forced test's preconditions pin the product's current close under a running analysis (E-46): a product fix turns it red there.
