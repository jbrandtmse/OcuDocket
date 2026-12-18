---
title: 'Story 12.5: Fix the hosted tier 2 red: the executor''s 172-row run inside its 5 s budget'
type: 'bugfix'
created: '2026-12-08'
status: 'done'
baseline_revision: '215ed8189bcdef304ec69e8583241ad044238da6'
baseline_commit: '215ed8189bcdef304ec69e8583241ad044238da6'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-3 L138-147, AD-11 L256-267, AD-22 L426-444, Conventions rows "Clock and context" L540 and "Step 2a calls and the press deadline" L547 only)'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-10-6-confirm-a-job-through-the-change-item.md (Verification "Setup" only: the fresh-tree and class-call recipes)'
warnings: [multiple-goals, oversized]
deferred:
  - summary: >-
      The executor journals the check-time record as a row's before-state, so a product-side cascade from a row on another uid (for example a line change that recomputes its order) could leave that before-state stale.
    evidence: |-
      Four review layers raised it. The reuse key is object and uid only; a purchase-order delete always reads again, and the put-back of a set compares and restores only the set's own fields. Not shown to occur: no test or measurement found a product cascade that changes a field a later row sets. It would be settled by a plan that sets a line and then the order's fields on a real stack, comparing the journaled before-state with a fresh read.
    location: >-
      src/OcuDocket/Flow/Executor.cls:WriteRow
    severity: medium (unverified)
  - summary: >-
      No automated test runs ci/tier.sh's failed-method and failed-assert SQL against a real instance; ci/tests/tier.test.sh uses a fake session.
    evidence: |-
      The queries were run by hand against s125 after seven mutated runs (all failed methods and asserts came back, one line per method and assert), but a column rename would pass tier.test.sh. A tier 2 script that runs a deliberately failing class on the stack would pin it.
    location: >-
      ci/tier.sh:246-248
    severity: low
---

<intent-contract>

## Intent

**Problem:** The feature branch's only red (hosted run 13, DW-458): `ExecutorTest:Test172SetsAreAppliedAndPutBackEachWithinTheBudget` read 5 clock seconds against its 5 s bound. A failing 172-row run makes about 686 HTTP calls, and the test times it on `Press.Seconds()`, a whole-second clock whose difference reads d for any true time between d-1 and d+1. A failed tier 2 run also names only the failing class, not the method and assertion.

**Approach:** Keep the 5 s bound. Time the run with a sub-second elapsed reading, `OcuDocket.Core.Clock.Ticks()` (AD-3 as amended 2026-12-08), reached through `Press.Since`, and assert `elapsed < 5.0`. Make the run cheaper: the executor uses the record its reference check already fetched as a row's journaled before-state, so it drops one GET per row. Pin the class under `docker update --cpus 0.6`. Unify `Action.PressedSeconds` with Press's instant-to-seconds conversion (DW-459). Make a tier 2 failure readable: `ci/tier.sh` prints each failed method and its assertion text, and the tier2 job uploads its log on failure with `timeout-minutes: 45`.

## Boundaries & Constraints

**Always:**
- The 5 s bound (`ExecutorTest.Seconds = 5`, Story 10.1) is unchanged. CI gets no allowance of its own, and no test retries.
- DW-441 stays as it is: after a failed call the executor re-reads row k through `Reread` and puts it back when it differs from its journaled before-state. Its tests stay green unchanged: the commit, rereadFail, field-by-field and unsent tests.
- A row's journaled before-state is the record as the product holds it just before that row's call. The record fetched in `Check` is reused only for the first row of the plan that touches that object and uid.
- `Press.Seconds`, `TimeLeft`, `Deadline`, `Client.Timeout` and `Reconcile.Budget` are unchanged. The press deadline is still counted in whole seconds from `Clock.Now()`.
- The sub-second reading is a duration only. It is never recorded, shown, compared with a stored instant or used in a figure.
- Constant SQL in any new query, with values passed as `?`. ASCII-only source.

**Never:**
- Raise the bound, add retries, push a `ci-check/` branch, or spend a hosted run.
- Edit `Flow/Lists.cls`, `_Check.rows` in `items.py`, `ci/clock.py`, `ci/tests/clock.test.sh`, `Product/DataApi.cls`, or any Flow class, engine module or contract file not named in Tasks. Read the clock (`$ZHorolog` or any other read) anywhere but `Core/Clock.cls`.
- Hold the service account's password or Authorization header beyond one `Client.Send` call. A kept-alive `%Net.HttpRequest` is not taken in this story (see Design Notes).
- Run a tier 2 or tier 3 class on slot A.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| 172 sets applied (DW-458) | `SetsOf(order,"cancelled")` through `Flow.Executor` | done; 172 lines read back cancelled; elapsed on `Press.Since` < 5.0, logged to 3 decimals | none |
| 172 sets, last row fails | `SetsOf(order,"closed")` through the fixture, call 172 fails unsent | failed; 172 lines read back cancelled, none closed; elapsed < 5.0 | put-back of rows 171 to 1 |
| Uid touched once | TenPlan applied with no failure, reads counted | o1, lot1 and l3 each read once (in the check); l1 read twice | none |
| Same uid set twice | plan [set l1 status a, set l1 status b], call 2 fails unsent | row 2's before-state is the re-read (status a). Reread finds it unchanged, so only row 1 is put back: calls are `set l1,set l1,set l1`, and every row reads back as before | none |
| Delete of an order | TenPlan row 5 (delete o2, which holds l2) | the order is read again just before its call, so its lines are current. Existing put-back tests stay green | as today |
| Capped CPU | stack IRIS container at `--cpus 0.6`, ExecutorTest run 5 times | 5 of 5 pass, with every elapsed reading < 5.0 | a red is an escalation, never a retry (Design Notes) |
| Tier 2 failing method | `ci/tier.sh 2`, a class with a failed assert | FAIL output names `<class>:<method>`, each failed assert's action and text, and the method's error text when no assert failed | exit 1 as today |

</intent-contract>

## Code Map

- `src/OcuDocket/Core/Clock.cls` -- `Now()` L8-16 (instants, honors `^OcuDocket.Clock("testOffset")`). Class doc L1 says "The one clock read". Exempt from every `ci/clock.py` rule (`EXEMPT` L35), so `Ticks()` here needs no checker change. Granted (AD-3 option b).
- `src/OcuDocket/Test/Core/ClockTest.cls` -- `OnBeforeOneTest`/`OnAfterOneTest` L6-20 save and restore `^OcuDocket.Clock`; three `Test` methods (L31, L53, L61). Its own `SecondsOf` helper L23-27 stays (a Core test does not call Flow). Exempt in `ci/clock.py`. Granted.
- `src/OcuDocket/Flow/Press.cls` -- `TimeLeft` L83-87; `Seconds` L90-94 holds the instant-to-seconds arithmetic over `Clock.Now()`. No clock read of its own today; none after.
- `src/OcuDocket/Flow/Action.cls` -- `PressedSeconds` L193-202 repeats Press's arithmetic on `press.PressedAt` (DW-459). `AwaitAction` L170 (call at L174) is its one caller.
- `src/OcuDocket/Flow/Reconcile.cls` L470 `Elapsed(from,to)` -- a third copy of the instant arithmetic. Not granted: read-only here.
- `src/OcuDocket/Flow/Executor.cls` -- `Apply` L36-80 (Check, then WriteRow per row). `RowKChanged` L86-120 calls `Reread` L123-126 (the DW-441 seam the fixture overrides) and `Differs` L130-149. `Check` L152-160 / `CheckRow` L164-203 / `Exists` L208-219 GET each untouched uid and keep only `state(object,uid)`; the fetched `record` is dropped at L212. `MarkLinesGone` L223-231 GETs the order again. `WriteRow` L252-283 GETs again at L259 (the call to drop). `LinesOf` L286-298 GETs each line. Class doc L1-28 states the contract.
- `src/OcuDocket/Test/Flow/ExecutorFixture.cls` -- `Call` L14-27, `Reread` L30-34, `Garble` L37-45. ApproveTest, ConfirmTest and `ci/tier2/executor.test.sh` use it, so a new override passes through unchanged when no switch is set. Its hooks are `^OcuDocket.Test("executor",...)`, killed by ExecutorTest's `OnBeforeOneTest`/`OnAfterOneTest` L47-60.
- `src/OcuDocket/Test/Flow/ExecutorTest.cls` -- `Seconds` L17-19 (kept at 5). `TenPlan` L172-189 sets l1 at rows 3 and 10. `Build172` L582, `SetsOf` L604, `Test172...` L613-633 times on `Press.Seconds()`. `TestApplyIsTheExecutorsOnlyPublicMethod` L635: new executor methods must be Private, and the fixture adds no public method. 19 `Test` methods today.
- `src/OcuDocket/Test/Flow/PressTest.cls` -- `TestTheTimeLeftOfADeadline...` L129, `TestTheSecondsOfAPressFollowTheClock...` L138 (stay green unchanged).
- `src/OcuDocket/Product/Client.cls` -- `Send` L20-53 builds a new `%Net.HttpRequest` per call; `Port` L67. Changed only under Decided (4).
- `ci/tier.sh` -- `unit.cos` L230-245 prints `RES failed <case> <error>` per failed test case; the FAIL line L252-256 keeps the first 10 `RES failed` lines. Test: `ci/tests/tier.test.sh` (fake `ci/stack.sh session` around L156-198; `RES unit` stub at L173).
- `.github/workflows/ci.yml` -- tier2 job L52-92 (`timeout-minutes: 30` L56 with its comment L54-55; the step `bash ci/tier.sh 2` L92). The pinned `actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2` is at L174.
- `ci/tests/package-files.test.sh` -- header comment L30 and L39-43; tier2 timeout pin L434 (== 30); tier2 steps checks from L511 (every step after decide gated exactly by the decide gate; the run line exactly `bash ci/tier.sh 2`); the tier2 mutants near L634.
- `irislib/%UnitTest/Result/TestMethod.cls` (Name, Status, ErrorAction, ErrorDescription) and `TestAssert.cls` (Status 0 = failed, Action, Description; child of TestMethod): the source of the new failure lines.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Core/Clock.cls` -- add `ClassMethod Ticks() As %Numeric` = `Quit $ZHorolog`: seconds with fractions from an arbitrary start, for durations only (only the difference of two readings means anything; the test offset does not apply). Class doc: the clock reads of OcuDocket, `Now` for instants and `Ticks` for durations. -- AC 1, AD-3.
- `src/OcuDocket/Test/Core/ClockTest.cls` -- add `TestTicksCountSecondsWithFractions` (two `Ticks()` readings around `Hang 0.3`: the difference is >= 0.25 and < 1) and `TestTicksIgnoreTheTestOffset` (set `^OcuDocket.Clock("testOffset") = 86400` between two readings: the difference is >= 0 and < 1). Update the class doc. -- AC 1.
- `src/OcuDocket/Flow/Press.cls` -- add `Since(ticks As %Numeric) As %Numeric` = `##class(OcuDocket.Core.Clock).Ticks() - ticks` (the seconds with fractions since a `Ticks` reading). Add `SecondsOf(instant As %String) As %Integer`, the whole seconds since 1840-12-31 of an instant in the form of `Clock.Now()`; `Seconds()` becomes `..SecondsOf(##class(OcuDocket.Core.Clock).Now())`. No clock read in Press. -- AC 1, DW-459.
- `src/OcuDocket/Flow/Action.cls` -- `PressedSeconds` returns `##class(OcuDocket.Flow.Press).SecondsOf(press.PressedAt)` and drops its own arithmetic. -- DW-459.
- `src/OcuDocket/Flow/Executor.cls` -- keep each record `Exists` fetches in `records(object, uid)`, passed ByRef from `Check` to `WriteRow` (through `Apply`). Mark every object and uid a written row names in `touched(object, uid)` as `WriteRow` goes. In `WriteRow`, a set, or a delete of anything but a `PurchaseOrder`, uses `records(object, uid)` as its before-state when no earlier row touched that uid and the record is there; otherwise it reads the row through a new private `Read(path, uid, .record)`. A `PurchaseOrder` delete always reads (its before-state holds its lines, which rows on other uids change). `MarkLinesGone` uses the record `Exists` fetched when there is one. `Exists`, `LinesOf`, the `WriteRow` read and `Reread` (`Quit ..Read(path, uid, .record)`) all go through `Read`. Update the class doc. -- AC 2, DW-458; extends `Reread` (Rule 2).
- `src/OcuDocket/Test/Flow/ExecutorFixture.cls` -- override `Read` (Private). While `^OcuDocket.Test("executor","countReads")` is set, it appends `$ListBuild(path, uid)` to `^OcuDocket.Test("executor","reads",n)`; it always returns `##super(path, uid, .record)`. Update the class doc. -- AC 2 seam.
- `src/OcuDocket/Test/Flow/ExecutorTest.cls` -- (a) `Test172...`: take `start = ##class(OcuDocket.Core.Clock).Ticks()` before each run and `elapsed = ##class(OcuDocket.Flow.Press).Since(start)` after it; assert `elapsed < ..#Seconds`; log `172 sets applied in <s> s` and `172 sets failing on the last row, 171 put back, in <s> s` with `$FNumber(elapsed, "", 3)`. (b) Add `TestARowIsReadOnceUnlessAnEarlierRowOfThePlanTouchedItsUid`: TenPlan through the fixture with reads counted; o1, lot1 and l3 are read once and l1 twice. (c) Add `TestTheSecondSetOfAUidJournalsTheRowAsTheFirstSetLeftIt` (the matrix row "Same uid set twice"). (d) The doc of `Seconds` says the reading is a true time with fractions. -- AC 1, AC 2.
- `src/OcuDocket/Test/Flow/PressTest.cls` -- add `TestSinceCountsSecondsWithFractions` (`Since` of a `Ticks` reading taken before `Hang 0.3` is >= 0.25 and < 1) and `TestSecondsOfAnInstantIsItsWholeSecondsSince1840` (`SecondsOf("1841-01-01T00:00:01Z")` = 86401, and `SecondsOf(Clock.Now())` equals `Seconds()` to within 1). -- AC 1, DW-459.
- `ci/tier.sh` (+ `ci/tests/tier.test.sh`) -- in `unit.cos`, for each failed TestMethod in the run's range, print `RES method <case>:<method> <ErrorAction> <ErrorDescription>`, then one `RES assert <case>:<method> <Action> <Description>` per failed TestAssert (each text cut at 300 characters; constant SQL with `?`). On a unit-test FAIL, print every `RES method` and `RES assert` line after the FAIL line (not cut at 10). Update the header comment. In the test, a fake session that answers `RES unit 2 0 3 3 1` plus a method line and an assert line makes tier.sh exit 1 and print both lines. -- AC 4.
- `.github/workflows/ci.yml` (tier2 job only) + `ci/tests/package-files.test.sh` -- `timeout-minutes: 45`, with a comment that hosted run 13 took 1661 s for tier 2 (1049 s locally). The tier step gets `shell: bash` and the run line `bash ci/tier.sh 2 2>&1 | tee "$RUNNER_TEMP/tier2.log"`. Add a last step, `if: failure() && steps.decide.outputs.run == 'true'`, that uploads `${{ runner.temp }}/tier2.log` with the pinned `actions/upload-artifact` SHA of L174 (`name: tier2-log`, `if-no-files-found: warn`, `retention-days: 7`). The test pins timeout 45, `shell: bash` on the tier step, the new run line, and the upload step with its failure gate; it accepts that gate in the gated-steps check; the mutants become "tier2 back at 30 minutes" and "no upload on failure"; the header comment follows. -- AC 4.

**Acceptance Criteria:**
- AC 1: Given the 172-row set plan applied, and in a second run put back after a forced failure on the last row, when each run is timed as `Press.Since` of a `Clock.Ticks()` reading taken before it, then each run's elapsed time is under 5.0 s, and `ExecutorTest.Seconds` is still 5.
- AC 2: Given a plan whose rows each name an object and a uid, when the executor writes a row, then it journals the record its check fetched, and it reads the row again only when an earlier row of the plan touched that uid, or when the row deletes an order. The matrix rows "Uid touched once" and "Same uid set twice" pass, and every existing ExecutorTest, ApproveTest and ConfirmTest method stays green.
- AC 3: Given the stack's IRIS container capped with `docker update --cpus 0.6`, when ExecutorTest runs 5 times in a row with no retries, then it passes all 5 times, and the spec records each run's two readings.
- AC 4: Given a tier 2 run with a failing method, when `ci/tier.sh` ends, then it prints each failed method with its assertion text. The tier2 job uploads `tier2.log` as an artifact on failure, and its `timeout-minutes` is 45, with 1661 s in the comment.
- AC 5: Given this story's end, when Verification runs, then a local result for ExecutorTest (class, runs, elapsed per run, CPU cap) and the tier 2 classes is recorded for the orchestrator, and no `ci-check/` branch is pushed.

### Review Findings

Code review 1 (2026-12-08, full-opus; blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor): 32 rows, 11 entries after grouping (high 0, medium 1, low 10), 11 rejected.

- [x] [Review][Patch] (medium; blind+gap+edge) The tier2 "gated" check accepted the failure gate on every step after decide, so a setup step (the image pull, npm ci) gated `(failure() || cancelled())` would be skipped on a green run with the check green - only the last step may carry it now, with a mutant that puts it on the pull [ci/tests/package-files.test.sh:523]
- [x] [Review][Patch] (low; auditor+blind+edge) `ci/tier2/tier-failures.test.sh` was mode 644; every sibling is 755 [ci/tier2/tier-failures.test.sh]
- [x] [Review][Patch] (low; auditor) The probe's method-count query put the class name in the SQL text; it is a `?` now (U-130) [ci/tier2/tier-failures.test.sh:78]
- [x] [Review][Patch] (low; blind+edge) The probe's cleanup killed `^UnitTest.Result(n)` only and left its index entries in `^UnitTest.ResultI`; it deletes each run with `%UnitTest.Result.TestInstance.%DeleteId` now [ci/tier2/tier-failures.test.sh:35]
- [x] [Review][Patch] (low; gap) Nothing pinned "every RES method and RES assert line, not cut at 10": the fake failed session answers 11 methods now, and the case counts them after the FAIL line [ci/tests/tier.test.sh]
- [x] [Review][Patch] (low; blind) The `WriteRow` doc said "any other row reads the record first" (a create reads nothing), and the class doc did not name the product fact the reuse rests on [src/OcuDocket/Flow/Executor.cls:26,272]
- [x] [Review][Patch] (low; gap) AC 1's "ExecutorTest.Seconds is still 5" had no pin: `Test172...` asserts it [src/OcuDocket/Test/Flow/ExecutorTest.cls:613]
- [x] [Review][Patch] (low; blind+gap) The DW-473 test's part two cannot tell a reused before-state from a fresh read on this product (no cascade, and a recompute cascade would heal through the put-back), its recorded mutation is red under the always-read code too, and the "an order set leaves its lines" fact was measured but not pinned - part one now pins it, the test doc says what each part shows, and the mutation line is corrected [src/OcuDocket/Test/Flow/ExecutorTest.cls:684]
- [x] [Review][Patch] (low; edge) `TestSecondsOfAnInstantIsItsWholeSecondsSince1840` allowed 1 s between its two clock reads, unlike the stall-tolerant `Ticks` and `Since` tests - it allows 5 s now; the exact pin (86401) is unchanged [src/OcuDocket/Test/Flow/PressTest.cls:169]
- [x] [Review][Patch] (low; auditor) No green run of the new tier 2 script and of ExecutorTest at 22 methods was recorded after QA - both run on stack c125 and recorded under Verification [ci/tier2/tier-failures.test.sh]
- [x] [Review][Defer] (low, by-design; auditor+edge x3) A reused check-time before-state could be stale if a cascade from a row on another uid, or a writer outside the change item, changed the record between the check and the row's call (a set then answers not-found and stops changes; a delete's put-back recreates a check-time copy) [src/OcuDocket/Flow/Executor.cls:WriteRow] - deferred: AC 2 specifies the reuse; AD-11 makes the plan the only writer of business data after the install; QA measured no line/order cascade. Occurrence appended to DW-473 (this story owns it; adjudicated at `ledger_adjudicated`).

Rejected:
- (auditor) The upload gate differs from the Tasks text (`failure()` alone): the fix is a spec edit; the Review Triage Log records the change.
- (auditor) The `Ticks`/`Since` bounds differ from the Tasks text (`< 1`): spec edit; recorded in the Review Triage Log.
- (auditor, gap) The frontmatter `deferred:` list, the follow-up paragraph and "ExecutorTest 21" predate QA: spec edits; DW-473 and DW-474 close through the lead's ledger adjudication.
- (blind) The upload after a job timeout rests on `cancelled()`, unexercised: maybe-false, and low if true (the tier step tees its output into the job log anyway); a hosted run that times out would settle it.
- (blind) `Press.Since` has no product caller: spec-bound (the Approach and AC 1 name it).
- (blind) No test of the CR/LF translation and the 300-character cut: the code does both (`ci/tier.sh` unit.cos), AC 4 is pinned, and a pin needs a new probe method.
- (gap) The order-delete re-read is pinned only by a read count: `ReadsOf("o2") = 2` turns red under the natural mutation (reuse for an order delete); a behavioral test is more than a direct correction.
- (edge) Differently cased object names for one uid miss `touched`: every kind writes the canonical names, and `Check`'s `state` and the `PurchaseOrder` comparisons are case-sensitive already.
- (edge) A re-run of a failed tier2 job may refuse the duplicate artifact name: maybe-false, low if true (the log is in the step output); a re-run of a failed job would settle it.
- (edge) Unbounded `RES assert` lines: the spec asks for every line, not cut; a log only.
- (edge) Other copies of the instant-to-seconds arithmetic (Reconcile.Elapsed, Store.State, FeedRetention): pre-existing and outside this story's grant; `Press.SecondsOf`'s doc scopes "the one conversion" to the press deadline, which holds.

## Spec Change Log

- 2026-12-08 (lead): AD-3 ruled by the orchestrator (option b: `Core.Clock.Ticks()`); spine amended; status reset to draft for a re-plan.
- 2026-12-08 (plan, iteration 2): re-derived around the AD-3 ruling. The preserved intent block was brought in line with the ruling in two places only: Approach names `Core.Clock.Ticks()` reached through `Press.Since` (was "a sub-second elapsed reading in `Flow/Press.cls`"); Never drops `Core/Clock.cls` (now granted) and adds `ci/clock.py`, `ci/tests/clock.test.sh` and any clock read outside `Core/Clock.cls`. Tasks: `Ticks` moves to `Core/Clock.cls` with its pins in ClockTest; Press keeps `Since` and `SecondsOf` with no clock read; every `ci/clock.py` change is dropped. KEEP: the executor's record reuse, the tier.sh and ci.yml tasks and the Decided items (1)-(5) of iteration 1.

## Review Triage Log

### 2026-12-08 - Review pass
- verdicts: 17 rows from the four layers (blind 8, edge 11, verification-gap 8, intent-alignment descriptive; repeats of one claim share a row and name their layers) - high 0, medium 3, low 10, false 3, maybe-false 1
- findings:
  - `[medium]` `[patch]` (blind, edge x2, gap) The log upload is gated on `failure()`, which a job cancelled by `timeout-minutes` does not satisfy - the gate is now `(failure() || cancelled())`, pinned in `package-files.test.sh` with a mutant that fails when it is not.
  - `[low]` `[patch]` (blind) tier.sh comment says "whole" while the code cuts at 300 characters - the comment now says cut at 300.
  - `[medium]` `[patch]` (blind, edge, gap) The Ticks, Since and offset tests asserted `< 1` after a `Hang 0.3` and could fail on a stalled hosted runner - the upper bound is now 5 and the fraction test asks for a non-whole difference, so a whole-second reading fails every time (3 of 3 runs red).
  - `[low]` `[patch]` (gap) `TestTicksIgnoreTheTestOffset` and `Action.PressedSeconds` had no mutation line - both mutated, both red, lines added.
  - `[low]` `[patch]` (gap) No package-files mutants for `shell: bash` or for the upload gate - added, both red.
  - `[medium]` `[defer]` (blind, edge, gap, intent) A before-state taken from the check can be stale after a product-side cascade from a row on another uid - not shown to occur; deferred with what would settle it.
  - `[low]` `[defer]` (gap, intent) The failed-method SQL is not run against a real instance by any automated test - run by hand on s125 and recorded; deferred.
  - `[low]` `[reject]` (edge) `Since` of an empty reading, `SecondsOf` of an empty or bad instant - theoretical; `PressedSeconds` quits on an empty `PressedAt` before calling it, and `Seconds` already failed the same way.
  - `[low]` `[reject]` (edge) Unbounded `RES assert` lines for a method with many failed asserts - a log only, and each assert already costs a line today.
  - `[false]` `[reject]` (edge) The same object is held in `records` and nested in `before` - nothing mutates it after `Check`, and the journal serializes it.
  - `[low]` `[reject]` (edge) `MarkLinesGone` uses check-time `lineItems` - the pre-change code also read them at check time, before any row is written, so this change does not alter it.
  - `[low]` `[reject]` (blind) `DecisionLog.cls` still says "the one clock read" - outside this story's grant, and it means `Now`.
  - `[false]` `[reject]` (blind, gap) The `--cpus 0.6` pin and AC 3 have no repo artifact - the spec makes AC 3 a recorded procedure on a throwaway stack, not a CI step.
  - `[low]` `[reject]` (intent, gap) The test log shows a sub-second duration - the spec asks for `172 sets applied in <s> s` in the test log; the rule bars recording or showing it in product data.
  - `[low]` `[reject]` (gap) `Reconcile.Elapsed` and `Store/State.cls` repeat the instant arithmetic - outside the grant; left for a Flow-granted story.
  - `[maybe-false]` `[reject]` (intent, edge) A check-time record may be seconds older than the call - same root cause as the deferred cross-uid entry, with concurrent editors added; the executor already runs under the press lock, so no separate entry.
  - `[false]` `[reject]` (blind) The offset test cannot fail - mutation recorded above turns it red.

## Design Notes

**AD-3 ruled (orchestrator, 2026-12-08, option b; the lead applied the spine amendment):** the sub-second reading is `OcuDocket.Core.Clock.Ticks()`, beside `Now()`, in `src/OcuDocket/Core/Clock.cls` (already exempt in `ci/clock.py`, which stays UNCHANGED). `Ticks()` is for durations only, never an instant: nothing recorded, shown, compared with a stored time, or used in a figure. ExecutorTest asserts `elapsed < 5.0` on the difference of two `Ticks()` readings, reached through `Press` if the plan wants a helper there (e.g. `Press.Since(ticks)`), with no clock read in `Press.cls` itself. AD-3's Rule and the Conventions row 'Clock and context' now say the clock is read through two methods in `OcuDocket.Core.Clock` [AMENDED 2026-12-08, Story 12.5, orchestrator ruling (AD-3 option b)]. Grant: `src/OcuDocket/Core/Clock.cls` and `src/OcuDocket/Test/Core/ClockTest.cls` (add a `Ticks` test there). Re-plan accordingly: drop every `ci/clock.py` and `ci/tests/clock.test.sh` change and every `$ZHorolog` read in `Press.cls`.

**Governing ADs:** AD-3 (two clock reads in `OcuDocket.Core.Clock`; `Ticks` for durations only), AD-11 (one executor and journal: each row's before-state is journaled before its call), AD-22 (tier 2 applies plans through the executor directly; tiers in CI). Conventions rows "Clock and context" (amended 2026-12-08) and "Step 2a calls and the press deadline" (still counted in whole seconds from `Clock.Now()`).

**Ledger inbox:** DW-458 is addressed by AC 1 to AC 3 and AC 5 (the Clock, Press, Executor, fixture and ExecutorTest tasks). DW-459 is addressed by the Press and Action tasks and the PressTest `SecondsOf` pin.

**Integration / reuse (Rules 1, 2):** No new service. Consumed-by: `Clock.Ticks` is consumed by `Press.Since`, which ExecutorTest's `Test172...` reads (this story; AC 1 is the integration AC, on a real stack). `Press.SecondsOf` is consumed by `Press.Seconds` and by `Action.PressedSeconds`, that is by `AwaitAction`'s deadline cap, which ApproveTest's forcing test pins. Consumes: `OcuDocket.Product.DataApi` (Get, Update), `OcuDocket.Store.Journal`. `Read` extends the `Reread` seam rather than adding a second fixture switch path. `Reconcile.Elapsed` (L470) repeats the same instant arithmetic; Reconcile.cls is outside this story's grant, so it is left as is (inference: a later Flow-granted story can call `Press.SecondsOf`). ClockTest's own `SecondsOf` helper stays: a Core test does not call a Flow class.

**Decided in-stage:**
- (1) "Touched" means an earlier row of the plan names the same object and uid. A `PurchaseOrder` delete always re-reads, because rows on its lines (other uids) change its `lineItems`. This is the safe reading (tie-break 2), it costs nothing in the 172-set run, and it keeps `TestThePutBackOfADeletedOrderTriesEveryLine` meaningful.
- (2) DW-459: the one conversion is `Press.SecondsOf`, beside `Seconds`. Clock keeps only reads; Press owns the whole-second arithmetic of the press deadline.
- (3) Keep-alive declined. The ruling made it optional, and a held `%Net.HttpRequest` keeps the Authorization header across calls, which is credential handling (a veto-window item).
- (4) Contingency, decided now so that the stage never guesses: if a capped run reads 5.0 or more, the implement stage caches the instance's web port per process in `Client.Port` (`^||OcuDocket.Client("port")`, a non-secret value). Measured on slot A, uncapped, 200 calls each: `Port` costs 0.49 ms a call; a new request object costs 0.43 ms a call more than a reused one, against about 4.6 ms a product call (3.16 s / 686 calls, Story 10.1). The stage then measures again. If a run is still at 5.0 or more, it stops with `## Clarification Needed` and the readings, and never raises the bound.
- (5) The upload is the tier's own log through `tee`. The stack, and with it the `%UnitTest` result, is gone by the time the job fails.
- (6) The intent block's two lines that named the superseded `Press.cls` reading were aligned with the orchestrator's AD-3 ruling (Spec Change Log, iteration 2). The lead's validation gate should confirm the wording.
- (7) `Press.Since` is the one helper; ExecutorTest takes its start reading from `Clock.Ticks()` directly (a test may call Core.Clock: `ci/clock.py` rule (c) covers only `python/ocudocket`, Rules and BI). ClockTest pins `Ticks`, PressTest pins `Since`.

**Footprint extensions (report):** `src/OcuDocket/Core/Clock.cls`, `src/OcuDocket/Test/Core/ClockTest.cls` (AD-3 grant), `ci/tests/tier.test.sh`, `ci/tests/package-files.test.sh`, `src/OcuDocket/Test/Flow/{ExecutorTest,ExecutorFixture,PressTest}.cls`. None of them is contended.

## Verification

**Setup:**
- Every call exports `TMPDIR=<tmp>/claude-501/s/851417473519/scratchpad` (or the stage's own scratchpad).
- Fresh tree `D` (`ocd-125`), and the class call C on stack `s125`, as in spec 10.6's Verification "Setup". Only ONE throwaway stack at a time, and never slot A.
- Cap: `cid=$(docker ps -q --filter label=com.docker.compose.project=<project> --filter label=com.docker.compose.service=iris)`, where `<project>` is the `project=` line that `ci/stack.sh up` printed. Then `docker update --cpus 0.6 "$cid"` and `docker inspect -f '{{.HostConfig.NanoCpus}}' "$cid"`, which must read 600000000.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/clock.py check && python3 -I ci/catalogs.py check && python3 -I ci/contract.py check && python3 -I ci/steps.py check && bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `bash ci/tests/clock.test.sh && bash ci/tests/tier.test.sh && bash ci/tests/package-files.test.sh && bash ci/tests/executor-scope.test.sh` -- expected: rc=0 (clock.test.sh is unchanged and must stay green).
- (loop) `git diff --quiet -- ci/clock.py ci/tests/clock.test.sh && ! grep -nE '\$ZH' src/OcuDocket/Flow/Press.cls` -- expected: exit 0.
- (loop) `bash ci/tests/python-unit.test.sh > "$TMPDIR/py.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) Slot A, compile only: `iris_server_info` on `ocudocket-slot-a` (2026.1, web 52860), then `iris_doc_load` and `iris_doc_compile` in namespace `SC` for each changed class. Expected: clean.
- (loop) `bash ci/stack.sh up --name s125 --from "$D" > "$TMPDIR/s125.log" 2>&1; echo rc=$?` -- expected: rc=0, attempt=1.
- (loop) On `s125`, uncapped, one class per call: `OcuDocket.Test.Flow.ExecutorTest`, `OcuDocket.Test.Core.ClockTest`, `PressTest`, `ApproveTest`, `ConfirmTest`, `OcuDocket.Test.Api.DecisionsAreaTest` -- expected: each total equals its `Test` methods (ExecutorTest 21, ClockTest 5), with 0 failed. Record ExecutorTest's two readings.
- (loop) On `s125`: `OCD_TIER_STACK=s125 OCD_TIER_URL=<url> OCD_TIER_ROOT="$D" bash ci/tier2/executor.test.sh` -- expected: rc=0. Then `bash ci/stack.sh restore --name s125`.
- (loop) The AC 3 pin, for the orchestrator: cap the container (Setup), then run ExecutorTest 5 times, one call each, with no retries, each to `"$TMPDIR/ExecutorTest-<n>.log"`. `grep -E '172 sets|failed|passed' "$TMPDIR/ExecutorTest-<n>.log"`. Expected: 5 of 5 pass, and every reading is < 5.0. Record it as: `ExecutorTest @ --cpus 0.6: run n: applied <s> s, put back <s> s, <m>/<m> passed`.
- (once) Full tier 2 regression on a fresh `s125` (down, then up again, so that the cap is gone). For each class and script that `bash ci/tier.sh 2 --list` prints, one call each. Expected: every total equals its `Test` methods, 0 failed, scripts rc=0. Record a class count and the total minutes for the orchestrator.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then the same for `[n-z]*` -- expected: no RED line.
- (once) `bash ci/stack.sh down --name s125` -- expected: gone from `ci/stack.sh ls`.

**Shared surfaces:** `OcuDocket.Core.Clock`'s methods (ClockTest; every caller of `Now()`, which is unchanged); the executor class doc and its private method list (`TestApplyIsTheExecutorsOnlyPublicMethod`); `ExecutorFixture` (ApproveTest, ConfirmTest and `ci/tier2/executor.test.sh` use it); `Press`'s methods (PressTest; ChangesTest, StripAreaTest and DecisionsAreaTest call `Seconds`, which is unchanged); the tier2 job and its pins (`package-files.test.sh`); `ci/tier.sh`'s output lines (`tier.test.sh`). Every test added or changed passes on a fresh environment, in either order.

**Planned mutations (Rule 19).** For ObjectScript, load the mutated class over the stack's copy, then reload the original; for `ci/`, use a scratch copy. Never edit the tree.

| Mutation | Red test |
| --- | --- |
| `Hang 0.03` in `WriteRow` (AC 1) | ExecutorTest `Test172...` (elapsed >= 5.0) |
| `Ticks` answers whole seconds (`$ZHorolog\1`) (AC 1) | ClockTest `TestTicksCountSecondsWithFractions` |
| `Since` answers whole seconds (`\1`) (AC 1) | PressTest `TestSinceCountsSecondsWithFractions` |
| `WriteRow` always reuses the check's record (AC 2) | ExecutorTest `TestTheSecondSetOfAUidJournalsTheRowAsTheFirstSetLeftIt` |
| `WriteRow` always reads (AC 2) | ExecutorTest `TestARowIsReadOnceUnless...` |
| `SecondsOf` drops the time of day (DW-459) | PressTest `TestSecondsOfAnInstant...` |
| tier.sh without the `RES assert` lines (AC 4) | `tier.test.sh` new case |
| tier2 timeout back to 30, or no upload step (AC 4) | `package-files.test.sh` mutants |

**Recorded mutations (Rule 19).** Each was applied to a scratch copy (loaded over s125's class, or a scratch tree for `ci/`), observed red, and the original reloaded; the working tree was never edited.
- mutation: `Hang 0.03` after `Set touched(object, uid) = 1` in `WriteRow` -> ExecutorTest `Test172SetsAreAppliedAndPutBackEachWithinTheBudget` red (7.705 s and 9.265 s against 5 s).
- mutation: `Ticks` answers `$ZHorolog \ 1` -> ClockTest `TestTicksCountSecondsWithFractions` red (3 of 3 runs; the assertion needs a fraction, so a whole-second reading cannot pass by landing on 0 or 1).
- mutation: `Since` answers `(Ticks() - ticks) \ 1` -> PressTest `TestSinceCountsSecondsWithFractions` red.
- mutation: `Ticks` adds `^OcuDocket.Clock("testOffset")` -> ClockTest `TestTicksIgnoreTheTestOffset` red (readings 86400.00003 s apart).
- mutation: `Action.PressedSeconds` adds 100000 to `Press.SecondsOf(press.PressedAt)` -> ApproveTest `TestAnApproveQueuedBehindTheSlowestReconcileAnswersAppliedWithinThePressDeadlineWhenItsIssueNeverLeavesTheWorkflow` red.
- mutation: `WriteRow` reuses whenever the check fetched the record (`Set reuse = $Data(records(object, uid)) > 0`) -> ExecutorTest `TestTheSecondSetOfAUidJournalsTheRowAsTheFirstSetLeftIt` and `TestARowIsReadOnceUnlessAnEarlierRowOfThePlanTouchedItsUid` red.
- mutation: `WriteRow` always reads (`Set reuse = 0`) -> ExecutorTest `TestARowIsReadOnceUnlessAnEarlierRowOfThePlanTouchedItsUid` red; `Test172...` also red on the capped container (put-back 5.394 s).
- mutation: `SecondsOf` drops the time of day -> PressTest `TestSecondsOfAnInstantIsItsWholeSecondsSince1840` red (run on that method alone: with a constant `Seconds` the class's other tests wait for the second to change and never end).
- mutation: `ci/tier.sh` without its `RES method` and `RES assert` lines on a failed unit run -> `ci/tests/tier.test.sh` "a failed unit test through ci/tier.sh" red; a `While` block of the unit session spread over two lines -> `tier.test.sh` "the unit session asks for each failed method" red (a terminal session reads one line at a time; the first version of the loop did so and printed only the first failed method on a real instance).
- mutation: tier2 timeout back to 30, no upload step, the tier step without `shell: bash`, or an upload gated on `failure()` alone (a timeout cancels the job) -> `ci/tests/package-files.test.sh` tier2 mutants (inside the test), each red.

**Recorded readings (AC 3, AC 5).** Stack `s125` (project `ocd-epic-12-s125`), IRIS container capped with `docker update --cpus 0.6` (NanoCpus 600000000), ExecutorTest one call per run, no retries:
- ExecutorTest @ --cpus 0.6: run 1: applied 2.720 s, put back 3.989 s, 21/21 passed
- ExecutorTest @ --cpus 0.6: run 2: applied 4.248 s, put back 3.980 s, 21/21 passed
- ExecutorTest @ --cpus 0.6: run 3: applied 2.673 s, put back 3.911 s, 21/21 passed
- ExecutorTest @ --cpus 0.6: run 4: applied 2.681 s, put back 3.906 s, 21/21 passed
- ExecutorTest @ --cpus 0.6: run 5: applied 2.584 s, put back 3.831 s, 21/21 passed
- (runs 3 and 4 were first sent in one message by mistake and passed at 2.712/3.914 s and 2.701/4.107 s; both were then re-run alone as above.)
- Uncapped: ExecutorTest 21/21, applied 1.690 s, put back 2.403 s. ClockTest 5/5, PressTest 15/15, ApproveTest 19/19, ConfirmTest 19/19, DecisionsAreaTest 23/23, `ci/tier2/executor.test.sh` rc=0.
- Full tier 2 (once, after the last patch, fresh release tree, `ci/tier.sh 2 --from`): 85 classes, 850 methods, 14 scripts, 0 failed, rc=0, 1114 s in the tier (1120 s wall, about 18.7 minutes), against 1049 s locally for the merged tree before this story.
- Decided item (4) was not needed: every capped reading is under 5.0 s (the largest is 4.248 s), so `Client.Port` is not cached.

**QA additions (QA stage, stack `q125`, uncapped; the five capped runs were not repeated).**
- (QA) `src/OcuDocket/Test/Flow/ExecutorTest.cls`: `TestALineRowLeavesItsOrdersOwnFieldsSoTheOrderRowsBeforeStateIsNotStale` closes DW-473. Measured on `q125`: a set, a create and a delete of a purchase-order line leave the order's own fields (`orderStatus`, `orderValue`, `lastUpdatedTime`) as they were, and an order set leaves its lines as they were; only the order's nested `lineItems` change. The reused before-state is therefore not stale for any cascade the product makes today. Part one pins that fact with plain data API calls; part two runs [set line, create line, delete line, set order, set lot] through the fixture with call 5 failing and expects the calls and every row back as before. ExecutorTest is now 22 methods and passes 22/22 (applied 1.496 s, put back 2.206 s).
- (QA) `ci/tier2/tier-failures.test.sh`: closes DW-474. It makes the probe class `OcuDocket.QaProbe.FailureCase` on the tier's stack (one passing method, one failed assert, one raised error), runs it, then runs the queries cut out of `ci/tier.sh` itself (from `Do methods.%Next()` to the `RES unit` line) and expects the `RES method` lines of the two failed methods, the `RES assert` line with its action and text, no line for the passing method, and `RES unit 1 1 3 3 2`. It deletes the class and its results on exit. The tier-2 list is now 85 classes, 851 methods, 15 scripts.
- mutation: a simulated product cascade (a scratch copy of `Executor.Call` that also sets `zz-exec-o1`'s `orderValue` after every line set, loaded over `q125`'s class, then the original reloaded) -> ExecutorTest `TestALineRowLeavesItsOrdersOwnFieldsSoTheOrderRowsBeforeStateIsNotStale` red on "every row ... reads back as before"; the original passes again and the tree is unchanged. This shows that part two sees a cascade, not that it tells a reused before-state from a fresh read: the put-back's own `set l1` goes through `Call` too, so it is red under the always-read code as well. Part one is the pin (code review's mutation below).
- mutation: a scratch copy of `ci/tier.sh` whose assert query selects a column `Descript` instead of `Description` -> `ci/tier2/tier-failures.test.sh` red on "no RES assert line with the assert's action and text" (the fake-session `tier.test.sh` cannot see this).

**Code review 1 additions (stack `c125`, uncapped, from a fresh release tree of the working tree; torn down).**
- `ci/tier2/tier-failures.test.sh` rc=0 on a real instance, as QA left it and again after the review patches (run directly, mode 755): 7 PASS, `RES unit 1 1 3 3 2`. Before the patch its cleanup left an orphan index entry: `SELECT COUNT(*) FROM %UnitTest_Result.TestMethod WHERE Name = 'TestAssertFails'` answered 1 with the run gone; the patched run (`%DeleteId`) added none.
- ExecutorTest 22/22 before the review patches (applied 2.041 s, put back 2.614 s) and 22/22 after them (1.546 s, 2.338 s); PressTest 15/15 after the patch. The changed classes (Executor, ExecutorTest, PressTest) and the fixture compiled clean on `c125`.
- mutation: `Parameter Seconds = 10` in a scratch ExecutorTest loaded over `c125`'s class, then the original reloaded -> `Test172SetsAreAppliedAndPutBackEachWithinTheBudget` red on "the budget is 5 s".
- mutation: a scratch `OcuDocket.Product.DataApi` whose `Update` also PATCHes `zz-exec-o1`'s `orderValue` after a write of `zz-exec-l1`, and `zz-exec-l1`'s `status` after a write of `zz-exec-o1`, loaded over `c125`'s class, then the original reloaded -> `TestALineRowLeavesItsOrdersOwnFieldsSoTheOrderRowsBeforeStateIsNotStale` red on both part-one assertions ("leave the order's own fields as they were", "a set of the order leaves its lines as they were").
- mutation: a scratch copy of `ci/tier.sh` that pipes its `RES method`/`RES assert` lines through `head -n 10` -> `ci/tests/tier.test.sh` "a failed unit test ... (11, not cut at 10)" red.
- mutation: the image pull step gated `(failure() || cancelled())` -> `ci/tests/package-files.test.sh` mutant "tier2 with the failure gate on a step before the upload" (inside the test), red under the patched check.
- After the patches: `ci/tests/tier.test.sh` (46 PASS), `package-files.test.sh` (42 PASS), `executor-scope.test.sh`, `clock.test.sh`, `python-unit.test.sh` (883 tests) and `static-checks.sh` all rc=0; `ci/clock.py` and `ci/tests/clock.test.sh` unchanged; no `$ZH` in `Press.cls`.

## Auto Run Result

**Summary.** The 172-row run is timed with `Clock.Ticks()` through `Press.Since` and asserted under 5.0 s (bound unchanged, no retries). The executor journals the record its check fetched when no earlier row touched the uid (a purchase-order delete always reads again), which drops one GET per row; every product read goes through a new private `Read` (the fixture counts reads through it). `Press.SecondsOf` is the one instant-to-seconds conversion for `Press.Seconds` and `Action.PressedSeconds` (DW-459). `ci/tier.sh` prints each failed method and its failed asserts after the FAIL line; the tier2 job runs under `shell: bash`, tees `tier2.log`, uploads it when the job fails or is cancelled by its timeout, and has `timeout-minutes: 45`.

**Files changed.**
- `src/OcuDocket/Core/Clock.cls`: `Ticks()` (durations only).
- `src/OcuDocket/Flow/Press.cls`: `Since`, `SecondsOf`; `Seconds` calls `SecondsOf`.
- `src/OcuDocket/Flow/Action.cls`: `PressedSeconds` uses `Press.SecondsOf`.
- `src/OcuDocket/Flow/Executor.cls`: `Read` seam, `records` and `touched` through `Check` and `WriteRow`, `MarkLinesGone` reuses the order record.
- `src/OcuDocket/Test/Flow/ExecutorFixture.cls`, `ExecutorTest.cls`, `PressTest.cls`, `src/OcuDocket/Test/Core/ClockTest.cls`: read counting, two new Executor tests, `Ticks`, `Since` and `SecondsOf` pins, `Test172...` timed on `Ticks`.
- `ci/tier.sh`, `ci/tests/tier.test.sh`: failed-method and failed-assert lines (one terminal line per block), with a pin that no block spans lines.
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`: tier2 timeout 45, `shell: bash`, `tee`, upload step gated on `(failure() || cancelled())`, four mutants.

**Review.** Four layers (blind, edge-case, verification-gap, intent-alignment). Patches applied: 5 (medium 2: the upload gate for a timed-out job; the stall-intolerant `< 1` bound in the `Ticks` and `Since` tests; low 3: the tier.sh comment, the missing mutation lines for the offset test and `PressedSeconds`, the two missing package-files mutants). Deferred: 2 (the cross-uid before-state, medium unverified; no automated run of the failed-method SQL on a real instance, low), in the frontmatter `deferred:` list. Rejected: 9 rows, each with its reason in the Review Triage Log.

**Verification performed.** Loop checkers, `static-checks.sh`, `python-unit.test.sh` (883 tests), `clock.test.sh`, `tier.test.sh`, `package-files.test.sh`, `executor-scope.test.sh` all rc=0; `ci/clock.py` and `ci/tests/clock.test.sh` unchanged and no `$ZH` in `Press.cls`. On stack s125: ExecutorTest 21/21 (uncapped 1.690 s and 2.403 s), ClockTest 5/5, PressTest 15/15, ApproveTest 19/19, ConfirmTest 19/19, DecisionsAreaTest 23/23 and `ci/tier2/executor.test.sh` rc=0; the five capped runs are recorded under Verification (largest reading 4.248 s). ClockTest and PressTest were re-run after the review patch, and the mutations of `Ticks`, `Since` and the offset were re-observed red against the patched tests. Once-lines after the last patch: `ci/tier.sh 2 --from <fresh release tree>` rc=0, 85 classes, 850 methods, 14 scripts, 0 failed, 1114 s in the tier (1120 s wall); every `ci/tests/*.test.sh` a-m and n-z: no RED; my stacks (`s125`, `tier2`) are gone. The failed-method SQL was also run by hand on a real instance after seven mutated runs and printed every failed method and assert.

**Defect found by the real instance.** The first version of the failed-method loop spread a `While` over several lines; the session reads a terminal one line at a time and printed only the first failed method. It is one line now, pinned in `tier.test.sh`.

**Follow-up review recommended: true.** Two medium findings were patched. The unverified risks: the `cancelled()` upload gate is checked only by workflow text pins (no hosted run was spent), and the cross-uid before-state (deferred) has no test that plans a line change before a set of its order.

**Residual risks.** The largest capped reading is 4.248 s against the 5 s bound (the put-back runs read 3.8 to 4.0 s); a hosted runner slower than 0.6 CPUs could still read over it, and then the answer is the escalation in Decided item (4), never a higher bound. A scratch file `m1.cls` in the shared scratchpad `mut/` folder was overwritten with an empty file by a failed command of this run (an old mutation scratch, not repo content).

Status: done
Blocking condition: none
