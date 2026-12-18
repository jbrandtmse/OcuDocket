---
title: 'Story 12.0: Epics 10, 11 and 20 deferred cleanup (part 1: the press deadline, the executor''s failing row, the reconcile and the feed-health count)'
type: 'bugfix'
created: '2026-12-07'
status: 'done'
baseline_revision: 'e72519a97d55e0a2cae59a23eb5fa35d311b6c4f'
baseline_commit: 'e72519a97d55e0a2cae59a23eb5fa35d311b6c4f'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-3 L138-147, AD-5 L162-172, AD-7 L185-195, AD-9 L210-240, AD-10 L242-254, AD-11 L256-267, AD-22 L426-444, Conventions rows "Step 2a calls and the press deadline" L547 and "Reconcile bounds" L551 only)'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-10-6-confirm-a-job-through-the-change-item.md (Verification "Setup" only: the fresh-tree and class-call recipes this spec reuses)'
warnings: [multiple-goals, oversized]
deferred:
  - summary: >-
      Action.PressedSeconds repeats the instant-to-seconds conversion of Press.Seconds, because Flow/Press.cls is outside this story's Flow grant and Seconds takes no instant.
    evidence: |-
      Press.Seconds reads the clock; PressedSeconds converts a record's PressedAt with the same $ZDateTimeH arithmetic. A change to one leaves the other, and the deadline cap, out of step with Press.Await.
    location: >-
      src/OcuDocket/Flow/Action.cls PressedSeconds; src/OcuDocket/Flow/Press.cls Seconds
    severity: low
  - summary: >-
      Only the second Apply call site of Feed.Run (after the prune) is pinned by a test; the first site (after a failed write of the readings) builds the cubes through the same Feed.Recompute but no test reaches it.
    evidence: |-
      FeedHealthTest.TestAFeedCommandWhoseBridgeCallFailsStillCountsItsEvent sends a good feed whose writes succeed. A failing WriteReadings together with a failing bridge call needs a DataApi write-failure seam, and reverting the first site to a bare Apply call leaves every test green.
    location: >-
      src/OcuDocket/Flow/Feed.cls Run (first call site)
    severity: low
  - summary: >-
      Reconcile.Ready() delegating to SavedCopy.IsReady() is asserted only where both read 1; no test runs the real Ready() on a not-ready instance.
    evidence: |-
      ReconcileRulesTest compares Ready() with IsReady() on an installed instance and CandidateReconcileTest overrides Ready() to 0. A Ready() that always answers 1 passes both. Closing it needs a fixture that fakes the ready marker or the install outcome.
    location: >-
      src/OcuDocket/Flow/Reconcile.cls Ready
    severity: low
  - summary: >-
      The spine row "Reconcile bounds" still reads "inferred, Story 12.0 measures it as E-146" although addendum row E-146 now holds the measurement.
    evidence: |-
      The row is the lead's (spine edits are outside this story). E-146 records 41.03 s against the 43 s sum with Budget 5.
    location: >-
      _bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md Conventions row "Reconcile bounds"
    severity: low
---

<intent-contract>

## Intent

**Problem:** Before stop buying's 172-line cancel (Story 12.2) is pressed, four Flow paths are unsafe in their worst case. An Approve queued behind a reconcile can answer `no-outcome` because `AwaitAction`'s 20 s wait comes on top of the queue (8 + 30 + 20 = 58 s against the 45 s deadline). A data API call that the product commits and then answers with an error leaves row k changed after a "failed: nothing was changed". The reconcile forgets a kind its budget cut, reports a queue it did not make, and hides the installer's own Reconcile error for 600 s. A feed command whose bridge call fails is missing from the feed-health cube.

**Approach:** Cap `AwaitAction` by the press's own deadline, lower the reconcile budget from 8 s to 5 s so the normal worst case never needs the cap, put `ActionWithin` into the deadline pin, and force the worst case in tier 2 and tier 3. Re-read row k after a failed call and put it back when it differs. Carry the cut kind to the next run, give `Recompute.Apply` a real `queued` output, rate-limit warnings only once the instance is ready, and build the own cubes in `Feed.Run` when its recompute fails. Each fix gets a test that forces its case. This spec plans part 1 of a proposed split (AC 1 to AC 6 of `epics.md` Story 12.0). See Design Notes "For classification".

## Boundaries & Constraints

**Always:**
- Edit among Flow classes only `Flow/{Action,Executor,Reconcile,Recompute,Feed}.cls` (orchestrator Flow grant, 2026-12-08). Keep `Product.FeedRetention.Prune` and `PruneForecasts` in `Feed.cls`, and keep Epic 10's reconcile rules (a time budget, rotation, per-kind isolation, the warning rate). The budget's value changes only as For classification 3 rules.
- Read every instant through `OcuDocket.Core.Clock` (AD-3). For the press's seconds, reuse `Flow.Press.Seconds`, `TimeLeft` and `Deadline`; do not copy them.
- An `AwaitAction` that is cut short keeps today's degraded branch: it logs a warning, and the Approve goes on and writes its outcome.
- The executor stays the only code that writes a plan (AD-11). Row k's re-read goes through `Product.DataApi` and makes no SQL read of a product table.
- Constant SQL text with `?` parameters only (U-130). Add no `^OcuDocket.Test` read to any non-test class. Test seams are overridable methods or parameters that a `Test/**` subclass overrides (the `Executor` parameter and `ExecutorFixture` pattern).
- Every throwaway-stack check runs on ONE stack, `s120`, started and taken down by the implement stage. Never on a dev slot. Slot A (`ocudocket-slot-a`, namespace `SC`) is used only to load and compile.

**Never:**
- Edit `Flow/Press.cls`, `Approve.cls`, `Confirm.cls`, `Changes.cls`, `CompleteCall.cls`, `Gate*.cls`, `Reconciler.cls`, any `python/ocudocket/engine/**` or `contract/**` file, or any contended path. If a fix turns out to need one, stop with `## Clarification Needed`.
- Change `Client.Timeout` (30) or `Press.Deadline` (45). Change `Reconcile.Budget` to anything but 5 s. Make the Budget change at all unless the lead's ruling on For classification 3 allows it. If the measured sum does not fit, stop (Design Notes, Decided (a)).
- Change the Store press record's storage. Make AC 7 or AC 8 changes (proposed part 2). Make the timer queue closes of `workflow action triggered` or `workflow action error` issues (DW-216).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| DW-440 worst case, tier 2 | Reconcile fixture holds the change item for `Budget + Client.Timeout` s; then a press record; the Approve's issue stays `workflow` | `Press.Await` sees `applied` less than `Deadline` s after the record's write | The wait is cut at the press deadline minus `OutsideWait`; a warning is logged |
| DW-440 worst case, tier 3 | The same reconcile fixture queued; then an Approve over HTTP as `sam` | 200 `applied` within 45 s; its wait ends when the status moves, not cut; `approve_queued_seconds=` printed | A `no-outcome` 503 fails check 5 |
| Approve not queued | The issue moves at about 5 s (E-40) | Unchanged: the wait ends when the status leaves `workflow` | none |
| DW-441 commit then error, row k = 1 to 10 | `ExecutorFixture` sends call k, then answers an error | Calls: rows 1..k, the put-back of k, then k-1..1; every row reads back as before; `failed`; journal cleared | none |
| Call k fails unsent | Existing `fail` switch | Calls exactly as today (`TenCalls`); row k is re-read but not put back | none |
| Re-read of row k fails | Commit then error, and the re-read errors (not `not-found`) | `not-put-back`; changes stopped; journal kept | Safe default: state unknown |
| AC 3 cut inside a kind | A run whose budget is spent inside `StartAnalyses` of kind K (K not first) | The next run starts with K | none |
| AC 3 queue fails | `Apply` writes a record, and its queue of the reconcile fails | `changed` 1, `queued` 0, the queue error is answered | none |
| DW-436 not ready | `Ready()` is 0, and a kind fails twice within 600 s | Both runs warn and answer the kind's error | none |
| DW-436 ready | `Ready()` is 1 | Unchanged: one warning per 600 s, and a repeat answers OK | none |
| DW-442 bridge fails | A good feed command; the bridge restart is refused | The command answers the bridge error; `OcuDocketFeedHealth` counts its event | A build error is added after the bridge error |

</intent-contract>

## Code Map

- `src/OcuDocket/Flow/Action.cls` -- `ActionWithin` L27; `AwaitAction` L152-171 (a ClassMethod; its only caller is `..AwaitAction(...)` at `Approve.cls:89`, called from the instance `Run`, so Approve needs no change); `RecomputeAfter` L175-190; `Recompute` L193-197, which passes `.queued` as `Apply`'s `changed` (F-16).
- `src/OcuDocket/Flow/Approve.cls:46-102` -- read only. Order: `PressOf`, `Read`, `Recheck`, `Execute`, `Log`, `RecordSettled`, `AwaitAction`, `RecomputeAfter`, `Figures`, `Fill`. `Changes.Handle`/`EndPress` writes the outcome (`Changes.cls:44-114`).
- `src/OcuDocket/Flow/Press.cls` -- read only. `Deadline` L13; `Open` L35 starts the clock (`started = Seconds()`); `Await` L52-65; `TimeLeft` L83; `Seconds` L90. `FindFullName` and `CompleteCall` (`Api/Decisions.cls:110-121`) both queue on the change item, so over HTTP they too wait behind a running reconcile.
- `src/OcuDocket/Store/Press.cls` -- `PressedAt` (Clock form). `Command.PressId` (`Flow/Command.cls:26`) names the record.
- `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls:124-133` -- the deadline pin, `budget + timeout + 6 < deadline` today. L112-122 pin `Budget = 8` and `Spent`. L135-165 pin `Warns` and `Forget`.
- `src/OcuDocket/Test/Flow/ApproveTest.cls` -- tier 2, stack only. `ZzApproveCommand` (L35-70) with `Executor = ExecutorFixture` and switches `^OcuDocket.Test("approve", …)`. Its records hold no `issueUid` today.
- `src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls:133` `SqlIssue` -- makes a product issue by SQL in any status. Reuse it for an issue that stays `workflow`.
- `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls` (`Stage`/`Unstage`) and `ci/tier3/approve.test.sh` -- 14 staged decisions, checks 1 to 4, `approve_fails=`.
- `src/OcuDocket/Flow/Executor.cls` -- `Apply` L32-70 (failure at L62-64 calls `PutBack(run, place, ...)`); `WriteRow` L175-207 (journal, then `Call`); `Call` L240; `PutBack` L253 (`Journal.Rows(run, below)`: places < below, in reverse); `PutBackRow` L280; class doc L12 "puts rows k-1 to 1 back".
- `src/OcuDocket/Store/Journal.cls:48` `Rows(run, below)`; L23-25: the before-state shapes (set `{record, fields}`, create empty, delete `{record, lines?}`).
- `src/OcuDocket/Product/DataApi.cls:10` `Get` -- an unknown uid is the coded `not-found` (`Client.cls:43`; `Api.CodedError.CodeOf`).
- `src/OcuDocket/Test/Flow/ExecutorFixture.cls` -- switches `fail`, `throw`, `garble` per call number. `ExecutorTest.cls`: `TenPlan` L171, `TenCalls` L190, `Snapshot` L141. The model test is `TestWhenTheCallOfRowKFailsTheRowsBeforeItArePutBackInReverseOrder` (L319).
- `src/OcuDocket/Flow/Reconcile.cls` -- class doc L45-58; `Budget` L77; `Run` L82-133 (`next` set only at L105-107; memory `^||OcuDocketReconcile` L128-130; `Warns` call L117); `Warns` L158; `CloseDue` L204-221; `ClosingKind` L290-303; `ReconcileKind` L343-354 (local `cut` L348); `StartAnalyses` L360-372.
- `src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls` -- XData `InKindSource` L104, `OneKindSource` L124, `SpentInAnalysesSource` L155 (these override `ReconcileKind` with today's 4-argument signature), `NoBudgetSource` L179. Model tests: L612 (cut inside a kind), L677 (rotation), L711 (warning rate). DW-216 is pinned at L408-446.
- `src/OcuDocket/Flow/Recompute.cls:32-46` `Apply` -- the bridge error quits at L37 before `BuildOwnCubes` at L38. The queue is at L42-43. Callers: `Recompute.Run` L25, `Action.Recompute`, `Feed.Run` L62 and L67.
- `src/OcuDocket/Test/Flow/RecomputeTest.cls` -- `TestABridgeErrorChangesNothing` L667 (asserts no cube built: keep it), L709, L726, `Reconciles(mark)`, and the bridge restart refusal through `OcuDocket.Test.Rules.BridgeTest.ChangeFile/UnchangeFile` (L744-763). Planted plug-ins: send through the gate, not in-process (header L4-5).
- `src/OcuDocket/Flow/Feed.cls:51-70` `Run`; class doc steps 4 and 5 (L11-16; step 4 already names `PruneForecasts`).
- `src/OcuDocket/Test/BI/FeedHealthTest.cls:297` `TestTheFeedCommandsOwnRecomputeBuildsTheCube`, with the helpers `Send`, `Facts` and `Events`.
- `src/OcuDocket/Core/SavedCopy.cls:42` `IsReady` (pinned in `ci/seams.txt:417`). It reads 0 during an install's `SendInstallCommands` (`Ops/AfterInstall.cls:241`).
- `src/OcuDocket/Test/Core/ClassFixture` -- compiles the XData fixtures.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- E-40 (L96), E-143 (L261). The last row is E-145; the new measurement is E-146.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Flow/Action.cls` -- DW-440: make `AwaitAction` an instance method with the same argument. Its wait ends at the earliest of: the status leaves `workflow`; `ActionWithin` s after the wait began; or the press record's deadline minus `OutsideWait`. The record is the one `..PressId` names, `PressedAt` in seconds as `Press.Seconds` works them, and `Press.TimeLeft` gives the time left against `##class(OcuDocket.Flow.Press).#Deadline`. With no record, there is no deadline cap. Add `Parameter OutsideWait`, the seconds an Approve spends outside its wait (before and after it): the value measured by the tier 2 forcing test plus 2, rounded up, and at least 3. A cut wait logs the existing warning, naming the deadline. Update the class doc and `AwaitAction`'s doc. -- A product that never moves the status cannot push the outcome past the deadline, and AD-9's order stays.
- `src/OcuDocket/Flow/Reconcile.cls` -- DW-440, only if the lead's ruling on For classification 3 allows it: `Budget` = 5. Update its doc to name the pin. -- The normal worst case then fits without cutting a wait.
- `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls` -- DW-440: `TestARunIsSpentAfterItsBudgetOf…` pins 5 (renamed, with the instants at 4 and 5 s). Rewrite the deadline pin (L124-133). It reads `Reconcile.Budget`, `Client.Timeout`, `Action.ActionWithin`, `Action.OutsideWait` and `Press.Deadline`, and asserts (a) `Budget + Timeout + 5 + OutsideWait < Deadline`, where 5 is the decision call (a literal citing E-40), and (b) `ActionWithin + OutsideWait < Deadline`. Fix the header comment. -- AC: ActionWithin is in the pin.
- `src/OcuDocket/Test/Flow/ApproveTest.cls` -- DW-440 forcing test, tier 2. Queue a Reconcile fixture whose `Run` hangs `Budget + Client.Timeout` s, reading the parameters. Do not move the test clock offset: `Press.Seconds` reads it too. Then open the press record and send the Approve. The record's `issueUid` is a `SqlIssue` in status `workflow` that nothing moves. Assert `applied` from `Press.Await` within `Deadline`, and log the seconds the Approve spent outside its wait (the measurement for `OutsideWait`). Remove the fixture and the issue in teardown. -- Forces the 58 s case.
- `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls`, `ci/tier3/approve.test.sh` -- DW-440 measurement, tier 3. `Stage` writes a 15th decision, and a new class method queues the same slow-reconcile fixture. Check 5: queue it, press Approve on decision 15 over HTTP as `sam` (screen channel, `curl -m 70`), and expect 200 `applied` within 45 s, with no "still reads workflow" warning for its issue (the wait was not cut). Print `approve_queued_seconds=`. Update the header and the counts. -- The surface Sam sees.
- `src/OcuDocket/Flow/Executor.cls` -- DW-441: after a failed row k whose journal row exists, re-read row k through an overridable private `Reread(path, uid, .record)` (`DataApi.Get`). It differs from its before-state when: for a set, a sent field's value differs (absent and null count as equal); for a create, the record exists; for a delete, the record is gone (`not-found`). When it differs, put back rows k to 1 in reverse order; otherwise k-1 to 1, as today. A re-read that fails otherwise ends `not-put-back`, stops changes and keeps the journal. Rewrite the class doc ("rows k-1 to 1"). -- AD-11: every row it changed is put back.
- `src/OcuDocket/Test/Flow/ExecutorFixture.cls` -- add the switch `^OcuDocket.Test("executor","commit",n)`, which sends call n and then answers an error, and the switch `^OcuDocket.Test("executor","rereadFail")`, which fails `Reread`. Update the doc. -- The tier 2 fixture that writes and then errors.
- `src/OcuDocket/Test/Flow/ExecutorTest.cls` -- DW-441: (1) for `failAt` 1 to 10 with `commit`, the calls are rows 1..k, then `back(k)`, then k-1..1, the snapshot is unchanged, the journal is cleared and changes are not stopped (extend `TenCalls` with an "and k" flag). (2) The existing `fail` test stays green unchanged. (3) `commit` plus `rereadFail` ends `not-put-back` with changes stopped. -- Pins AC 2.
- `src/OcuDocket/Flow/Reconcile.cls` -- AC 3 (F-2): `ReconcileKind` gains `Output cut` from `StartAnalyses`, and `Run` sets `next = kind` when `cut` and `next` is empty. DW-436: `Warns(kind, now, .memory, ready = 1)` records `now` and answers 1 when `'ready`. `Run` passes a new overridable class method `Ready()` (`SavedCopy.IsReady()`). Update the class doc. DW-216: no change.
- `src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls` -- give the three `ReconcileKind` XData overrides the 5-argument signature. Add: (a) AC 3, a `SpentInAnalyses` run cuts kind K (not first), and the next plain reconcile handles K first (modeled on L677); (b) DW-436, a fixture with `Ready()` 0, a failing kind run twice within 600 s, and both answers carry the kind's error. -- Tier 3: needs a real `Raise`.
- `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls` -- DW-436: `Warns` with `ready` 0 answers 1 on a repeat within 600 s; with 1 it is unchanged.
- `src/OcuDocket/Flow/Recompute.cls` -- AC 3: `Apply(context, Output changed, Output queued)`. `queued` is 1 only when the queue succeeded, through a new overridable class method `QueueReconcile()`. Doc. -- A real queued output.
- `src/OcuDocket/Flow/Action.cls` -- AC 3 (F-16): `Recompute` passes `Apply`'s new `queued` output, not `changed`. -- `RecomputeAfter` then queues the fallback reconcile when the queue failed.
- `src/OcuDocket/Test/Flow/RecomputeTest.cls` -- AC 3: a planted write gives `queued` 1. A subclass whose `QueueReconcile` fails gives `changed` 1, `queued` 0 and the queue's error. Both go through the gate.
- `src/OcuDocket/Flow/Feed.cls` -- DW-442: at both `Apply` call sites, when `Apply` answers an error, call `Recompute.BuildOwnCubes()`. The answer stays `Apply`'s error, with a build error added after it. Reword step 5 of the doc. Keep `Prune` and `PruneForecasts`.
- `src/OcuDocket/Test/BI/FeedHealthTest.cls` -- DW-442: a good feed command whose bridge restart is refused (`BridgeTest.ChangeFile`, undone in teardown) answers the bridge error, and `Facts`/`Events` count its event.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- add row E-146: the tier 2 and tier 3 forcing measurements (seconds, the time outside the wait, the stack, the date). This is a footprint extension.

**Acceptance Criteria:**
- Given an Approve queued behind a reconcile that holds the change item for `Budget + Client.Timeout` s, when it is pressed over HTTP, then it answers 200 `applied` within 45 s and its wait is not cut. When its issue also stays `workflow`, `Press.Await` still reads `applied` within `Deadline`. `ActionWithin` is in the pin (DW-440).
- Given a call that the product commits and then answers with an error at any row k of a ten-row plan, when the executor puts the plan back, then row k and rows k-1 to 1 are put back in reverse order and every row reads back as before (DW-441).
- Given a run cut inside `StartAnalyses` of kind K, when the next reconcile runs, then K is its first kind. `Recompute.Apply` answers `queued` 1 only when its queue succeeded.
- Given an instance that is not ready (install), when a failing kind's reconcile runs twice within 600 s, then each run answers the kind's error (DW-436).
- Given a decision issue in `workflow` whose analysis waits on its task, of an ended record, when the timer checks, then `CloseDue` queues its close. This is pinned today by `CandidateReconcileTest` L408-426, with L431-446 for the statuses the product refuses to close (DW-216).
- Given a feed command whose bridge call fails, when the feed-health cube is read, then the command's event counts, and `Prune` and `PruneForecasts` stay (DW-442).

### Review Findings

Code review 1 (2026-12-08; four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 30 rows, 8 entries: high 0, med 3, low 5). Decision-needed: none.

- [x] [Review][Patch] (med, fix-risk low) FeedHealthTest's two bridge tests put `ocudocket/plain.py` back only inline, so a raise between `ChangeFile` and `UnchangeFile` leaves every later bridge call refused (Rule 19) -- `OnAfterOneTest` now calls `BridgeTest.UnchangeFile` first [src/OcuDocket/Test/BI/FeedHealthTest.cls OnAfterOneTest]
- [x] [Review][Patch] (med, fix-risk low) The outside-wait measurement started behind the reconcile the test before it queued (Rule 19), and tier 3 check 5 queued its slow reconcile behind check 3's reconciles -- ApproveTest settles the reconciles a test queued before the next test (`Mark`, `RecomputeTest.Settle`); `Stage` saves a header mark and `QueueSlowReconcile` settles before it queues [src/OcuDocket/Test/Flow/ApproveTest.cls OnBeforeOneTest/OnAfterOneTest; src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls Stage, QueueSlowReconcile]
- [x] [Review][Patch] (low) `approve.test.sh` header: check 3 named "the last three decisions" (12 to 14 now), check 5 left out its 30 s lower bound and settle check, and the printed values were incomplete [ci/tier3/approve.test.sh:1-27]
- [x] [Review][Patch] (low) `AwaitAction`'s doc claimed the cap keeps the answer inside the deadline "whatever the product does"; the cap bounds the wait only [src/OcuDocket/Flow/Action.cls AwaitAction doc]
- [x] [Review][Patch] (low) The `Differs` test claimed "a value of another type" but no case had one -- added `"1"` against `1` [src/OcuDocket/Test/Flow/ExecutorTest.cls TestTheComparisonOfARowReadAgainWorksFieldByField]
- [x] [Review][Patch] (low) ReconcileRulesTest's header did not name the `Ready` test or the process state it changes and puts back [src/OcuDocket/Test/Flow/ReconcileRulesTest.cls header]
- [x] [Review][Patch] (low) Reconcile's class doc said a kind that alone takes the budget "starves no other"; AC 3 makes a kind cut inside its analyses first while it is cut -- the doc now states the exception and its bound [src/OcuDocket/Flow/Reconcile.cls class doc]
- [x] [Review][Defer] (low) The cut-kind rule can keep one kind first over several runs [src/OcuDocket/Flow/Reconcile.cls Run] -- deferred: DW-464 `by-design` (AC 3, spine row "Reconcile bounds"; bounded by the product's minute task)
- [x] [Review][Defer] (med, fix-risk high) A write that times out and that the product commits after the re-read of row k leaves row k changed alone [src/OcuDocket/Flow/Executor.cls RowKChanged] -- deferred: DW-463 `escalated owner=burndown` (needs a Client timeout marker and a stop-changes policy; inference)

Rejected (18 rows; the other 12 rows are grouped into the entries above):
- false: `ExecutorCompare` could live in `ExecutorFixture` -- `TestApplyIsTheExecutorsOnlyPublicMethod` pins that the fixture adds no public method.
- false: QA ran on `qa122`, not `s120` -- the one-stack rule binds the implement stage; QA ran one throwaway stack and took it down.
- low: `PressedSeconds` copies `Press.Seconds` -- already DW-459 (routed to Story 12.5, which holds `Press.cls`).
- low (7 rows, all four layers): the spec's `deferred:` list and triage rows predate QA's DW-460/DW-461 tests and the lead's spine edit -- the fix edits the spec under review; the ledger entries are the live record (DW-462 resolved; DW-460/DW-461 for this story's adjudication).
- low: `OutsideWait` was measured by a separate tier 2 test, not the forcing test -- the forcing test's wait is cut by design; tier 3 check 5 confirms the sum (41.03 s).
- low: the "slowest reconcile" is Budget plus one call, the hung-product case -- the pin names its terms and its uncounted parts as inference; a slow-answering product ends in AD-10's `no-outcome` answer.
- low: tier 2 `ApproveTest` calls `Tier3.Flow.ReconcileTest.SqlIssue` and tier 3 compiles `ApproveTest`'s XData -- the spec directs both reuses; one package holds both tiers.
- low: `Feed.Run`'s first site drops the recompute's status -- the failed write's error is the answer, as before; logging it adds a branch for a double failure.
- low: `Feed.Recompute` queues no fallback reconcile when the queue fails -- the queue fails only when the gate does, and the reconciler timer re-queues while a record is unlisted.
- low: the cut test assumes no kind before the decision kind holds an unanalyzed waiting record -- a fresh stack's install lists every record, and the test would fail loudly, not pass falsely.
- low: `Action.Recompute` passing `queued` has no test -- needs a recompute seam in Action. reopen_if: an Approve whose recompute wrote but could not queue answers with no reconcile queued.
- low (reviewer, Rule 2): `CandidateReconcileTest.Reconcile(command)` repeats `ReconcileTest.ReconcileOutcome`'s five lines -- boilerplate matching the class's own inline sends.

## Spec Change Log

- 2026-12-08 (lead, spec validation): the three "For classification" items ruled (split to Story 12.4; DW-216 met by Story 10.7; Budget 5 s, veto U-135); `Flow/Lists.cls` removed from this story (Epic 14, orchestrator); status set to ready-for-dev; retro triage table appended under Design Notes.

## Review Triage Log

### 2026-12-08 -- Review pass
- verdicts: 29 findings -- high 0, medium 2, low 26, false 0, maybe-false 1
- findings:
  - `[medium]` `[patch]` blind-hunter: `Executor.Differs` compares an object or array field by reference, so any nested value reads as changed -- patched: the type and nested-content branches come first; ExecutorCompare helper and `TestTheComparisonOfARowReadAgainWorksFieldByField` pin it (mutation recorded).
  - `[low]` `[reject]` blind-hunter: a create that failed because its uid existed is read as changed -- the spec defines a create as changed when the record exists; a plan's create uids are the plan's own.
  - `[low]` `[reject]` blind-hunter: `Feed.Recompute` can build the cubes twice after a write or queue error -- the spec's decision (c) puts the build after any Apply error; a second build is harmless.
  - `[low]` `[reject]` blind-hunter: `OutsideWait` rests on one whole-second sample, and pin (b) is slack -- the spec fixes the value as the measurement plus 2 and asks for pin (b); the addendum names the real-kind recompute as Story 12.2's measurement.
  - `[low]` `[reject]` blind-hunter: the `seconds < outside` assertion of the outside-wait test can read 3 s on a loaded host -- it needs a 2 s excess over the measured 1 s; the test ran green in two full tiers.
  - `[low]` `[reject]` blind-hunter: the cut wait leaves the E-46 hazard untested -- the spec keeps today's degraded branch for a cut wait (warning, Approve goes on).
  - `[low]` `[reject]` blind-hunter: nothing tests that `Action.Recompute` passes `queued` through -- the wiring is one argument; pinning it needs a new seam in Action. reopen_if: the chain Approve to RecomputeAfter to a failed queue is observed answering with no reconcile queued.
  - `[low]` `[patch]` blind-hunter: tier 3 check 5 has no lower bound, so it passes without the slow reconcile having delayed the Approve -- patched: the answer must take 30 to 45 s.
  - `[low]` `[patch]` blind-hunter: test hygiene in ApproveTest and ApproveFlowTest -- patched the one real defect (`slowEnd` read without `$Get`); the unused `slowStart`, the unused `record` and the leftover test global on a throwaway stack are harmless.
  - `[low]` `[defer]` blind-hunter: `Action.PressedSeconds` repeats `Press.Seconds`' conversion -- Press.cls is outside the Flow grant; deferred.
  - `[low]` `[reject]` blind-hunter: addendum E-144 names the old budget of 8 -- E-144 records a measurement made when the budget was 8.
  - `[medium]` `[patch]` edge-case-hunter: the same `Differs` reference comparison -- same root cause as the first row; patched.
  - `[low]` `[reject]` edge-case-hunter: an unparseable `PressedAt` skips the status wait -- the store writes the instant itself; no path writes another form.
  - `[low]` `[reject]` edge-case-hunter: the cap may run up to 1 s late against `Press.Await` because the record is written after the clock starts -- covered by the 2 s margin in `OutsideWait`.
  - `[low]` `[reject]` edge-case-hunter: the second build in `Feed.Recompute` after a write error -- same root cause as the third blind-hunter row.
  - `[maybe-false]` `[reject]` edge-case-hunter: `Apply` throwing instead of answering skips the build -- `Apply` quits with the bridge's status, and a throw is not shown to occur; only a LOW if true.
  - `[low]` `[reject]` edge-case-hunter: a purchase-order delete that lost only its lines reads as unchanged -- needs a partial product failure no one showed; the fix walks every journaled line.
  - `[low]` `[reject]` edge-case-hunter: check 5 sits about 1 s from the cut point -- the margin is the spec's sum (43 s against the 45 s deadline) and measured 41.03 s.
  - `[low]` `[reject]` edge-case-hunter: the outside-wait test can be flaky on a whole-second clock -- same as the fifth blind-hunter row.
  - `[low]` `[patch]` edge-case-hunter: `slowEnd` undefined raises instead of failing the assertion -- patched with `$Get`.
  - `[low]` `[reject]` edge-case-hunter: `UnchangeFile` after the send is not in a Catch -- the sibling bridge tests of RecomputeTest do the same.
  - `[low]` `[patch]` edge-case-hunter: the addendum says the uncapped sum is 58 s with a budget of 5 -- patched to 55 s, 58 s at the earlier budget of 8.
  - `[low]` `[defer]` edge-case-hunter: the spine row still says "inferred" after E-146 -- the spine is the lead's.
  - `[low]` `[reject]` edge-case-hunter: a permanently not-ready instance warns on every run -- DW-436's ruled behavior.
  - `[low]` `[reject]` verification-gap: `Action.Recompute` to `RecomputeAfter` fallback has no test -- same as the seventh blind-hunter row.
  - `[low]` `[defer]` verification-gap: the first `Feed.Run` call site is unpinned -- the double fault needs a write-failure seam; deferred.
  - `[low]` `[defer]` verification-gap: `Ready()` is asserted only where it cannot differ -- deferred; a fixture that fakes the install outcome is needed.
  - `[low]` `[reject]` verification-gap: the unsent-failure executor test asserts no status -- it cannot fail spuriously and the `fail` loop test covers the status.
  - `[low]` `[reject]` intent-alignment: the diff implements the mechanism reading; tier 3 reaches the press only for the queued Approve -- descriptive; no divergence from the spec's tasks.

## Design Notes

**For classification (lead). This plan HALTs `blocked` with `intent gap` on these three items.**
1. **Split Story 12.0** (product default 4, and the lead's size rule). All eight ACs in one spec would be about twice this one: eight Flow, Api, Product and Python areas, two owner-flagged forcing tests on a stack, and about 18 new failure-branch tests. Recommended: this spec stays Story 12.0 = AC 1 to AC 6 (the press, the executor, the reconcile, the recompute and the feed: the 12.2 prerequisites that U-131 names, plus DW-436, DW-216 and DW-442 in the same files). A new Story **12.4 "Epics 10 and 20 deferred cleanup, part 2: the press record lengths and the failure branches of Approve and Confirm"** takes AC 7 (E10 A-4, F-7: the cap in `items.py` with its worked numbers) and AC 8 (E10 A-5, F-8 to F-12), planned right after 12.0 and before 12.2. It needs the Flow grant for `Action.cls` and `Lists.cls` extended to 12.4 (orchestrator). Alternatives: one story; or three ways (12.0 = DW-440 + DW-441; 12.4 = AC 3 to AC 6; 12.5 = AC 7 + AC 8).
2. **DW-216 is already met.** Story 10.7 made `CloseDue` queue the one workflow status the product closes (`workflow` with an analysis waiting on its task: `Issues.WaitsOnWorkflow`, `Reconcile.cls:204-210`), pinned by `CandidateReconcileTest` L408-426. For `workflow action triggered`, `workflow action error` and `workflow` with an ended analysis, the product refuses the close (handoff L115; R-7). A test pins that the timer never queues them (L431-446). Read literally ("queues it like an open issue" for every workflow status), the AC would invert that test and queue closes without end. Recommended: mark the AC met by those tests (`resolved-by` at this story's adjudication), with no code. The alternative is to name a further status, with evidence that the product closes it.
3. **DW-440: the cap alone keeps the deadline but can leave an issue stuck.** Over HTTP, the press's name lookup and `CompleteCall` queue on the change item, so a press made while a reconcile runs reaches the product only when the reconcile ends (8 + 30 = 38 s). The product moves the status about 5 s after that (E-40), at about 43 s. A cap at the press deadline then cuts the wait before the status moves. E-143 (fact 2) and the handoff (L115) say a reconcile that closes the issue first makes the process time out, and the issue can stay "action triggered", which the product refuses to close (an AD-7 leftover). Recommended: the cap (for a product that never moves the status) plus `Reconcile.Budget` lowered from 8 s to 5 s, so the normal worst case is 5 + 30 + 5 + `OutsideWait` (3) = 43 s and the wait is not cut. This changes a number in the "Reconcile bounds" row, which the Flow grant says to keep, and the AC lists "amend the spine row" as one option. The orchestrator rules. Alternatives: the cap alone (accepts the stuck-issue risk in that worst case); or no cap and a longer deadline (out of reach: the gateway's 60 s and the 10 s margin).

**Architecture decisions:** AD-3 (instants through the clock), AD-5 (own cubes in every command that recomputes: DW-442 builds after the failed recompute), AD-7, AD-9 (the process still waits for `triggered`, and `AwaitAction` stays in the job), AD-10 (one job, the press deadline), AD-11 (put back every changed row), AD-22. Conventions rows "Step 2a calls and the press deadline" (unchanged) and "Reconcile bounds" (amended, below).

**Decided in-stage:**
- (a) DW-440: the cap on `AwaitAction`, with `Budget` 5 subject to For classification 3. The alternatives were rejected on the investigation's evidence. Moving the wait out of the job breaks AD-9's queue order (E-143 fact 2) unless a new guard is added to the reconcile. Shortening `ActionWithin` below the 5.0 to 5.2 s status change (E-40) would cut every wait. Lowering `Budget` alone cannot hold off a product that never moves the status. The terms other than E-40 and E-143 are inference until E-146. If the measured time outside the wait makes pin (a) fail at `Budget` 5 (more than 2 s measured, so `OutsideWait` above 4), stop with `## Clarification Needed` naming the measured terms. `OutsideWait` is measured with the test kind: Story 12.2's tier 3 Approve shows a real kind's recompute.
- (b) DW-441: a re-read that fails stops changes, because the state of row k is unknown (product default 2).
- (c) DW-442: the build goes in `Feed.Run`, not in `Apply`, so `TestABridgeErrorChangesNothing` and the other commands keep the rule "nothing is built after a bridge error".
- (d) DW-436: the IPM repeat-install edge (an earlier `passed` record makes `IsReady` 1) stays rate-limited. This is accepted as written in DW-436's fix (inference: only a repeat IPM install with a failing kind reaches it).


**Lead rulings on "For classification" (2026-12-08, spec validation; unattended run, policy 7fb552cf):**
1. Split: decided as recommended. Story 12.4 (part 2) takes AC 7 and AC 8, planned after Story 12.1 and before Story 12.2; as a split child of Story 12.0 it holds the Flow grant for `Action.cls`. `Flow/Lists.cls` moved to Epic 14 (orchestrator, 2026-12-08), so the `Lists.Listed` guard is DW-443, routed to Story 12.3 (after Epic 14 merges). This story edits only `Flow/{Action,Executor,Reconcile,Recompute,Feed}.cls` among Flow classes; it never edits `Flow/Lists.cls` or the `_Check.rows` function of `python/ocudocket/items.py` (Story 13.1's, orchestrator 2026-12-08).
2. DW-216: decided as recommended: met by Story 10.7's `CandidateReconcileTest` pins (L408-426 queue the one workflow status the product closes; L431-446 keep the refused ones unqueued); no code; `resolved-by` at this story's adjudication. The `epics.md` AC carries the [AMENDED] marker.
3. DW-440: ruled veto (inbox U-135): the cap on `AwaitAction` plus `Reconcile.Budget` lowered from 8 s to 5 s. The lead applied the spine amendment to "Reconcile bounds" now (Rule 20 light path; `addendum.test.sh` and `lint_spine.py` pass), worded "inferred, Story 12.0 measures it as E-146": the implement stage records the measured sum as addendum row E-146 and, if the measured sum does not fit under 45 s with `Budget` 5, HALTs `intent gap` with the numbers.

**Spine amendment for the lead (Rule 20 light path, then `ci/tests/addendum.test.sh`).** In "Reconcile bounds", if ruled, replace "`Budget` = 8 s" with "`Budget` = 5 s". Replace "(8 + one product call's 30 s + an Approve's ~6 s stays under the 45 s press deadline; inferred)" with "(5 + one product call's 30 s + the decision call's 5 s + `Action.OutsideWait` stays under the 45 s press deadline, and `Action.AwaitAction` ends by the press deadline less `OutsideWait`; measured E-146)". After "a suppressed repeat answers OK", add "; the rate applies only once `SavedCopy.IsReady()`, so an install's reconcile answers every kind error". Add "A kind the budget cut inside its analyses is the next run's first kind."

**Integration ACs:** no new service or module; each change extends an existing Flow class. Consumes: `Flow.Press` (`Seconds`, `TimeLeft`, `Deadline`), `Store.Press.PressedAt`, `Product.DataApi.Get`, `Core.SavedCopy.IsReady`, `Recompute.BuildOwnCubes`. Consumed-by: Story 12.2 (the 172-line cancel through the executor and the press) and the kinds of Epics 13 to 15.

**Extend, don't copy:** the forcing fixtures follow `CandidateReconcileTest`'s XData pattern through `ClassFixture`; the executor switches extend `ExecutorFixture`; `Reread` uses `DataApi.Get` as `WriteRow` does; the deadline arithmetic reuses `Press.Seconds` and `TimeLeft`; the issue that stays `workflow` reuses `ReconcileTest.SqlIssue`.

**Ledger inbox:** DW-440 is AC 1 (the Action, pin, ApproveTest and approve.test.sh tasks). DW-441 is AC 2 (the Executor tasks). DW-436 is the Reconcile and ReconcileRulesTest tasks. DW-442 is the Feed and FeedHealthTest tasks. DW-216 is AC 5, met by existing tests (For classification 2). None is declined. E10 A-4 and A-5 are not ledger entries. Both move to the proposed Story 12.4.

**Footprint extension planned:** `addendum.md` (E-146). Everything else is inside the named paths or the Flow grant.

### Story X.0 triage (Epics 10, 11 and 20, start of Epic 12 for the batch of Epics 12-15; lead, 2026-12-08)

Covers the Epic 10 retrospective (`epic-10-retro-2026-12-07.md`), the Epic 11 retrospective (`epic-11-retro-2026-12-06.md`), the Epic 20 retrospective (`epic-20-retro-2026-12-07.md`), the ledger (entries owned by `burndown` or a merged story) and the open `action_items` addressed to this epic or to "the next X.0 lead". Flow edits under the orchestrator's grant of 2026-12-08.

| Item (DW-n where applicable) | Source | Disposition |
|---|---|---|
| E10 A-2 (F-2, F-16): press deadline worst case (DW-440, owner answer U-131) | retro, ledger (orchestrator) | own:12-0 |
| E10 A-2 (F-3): a cut kind is the next run's first kind; Recompute.Apply `queued` | retro | own:12-0 |
| E10 A-3 (F-4): executor re-reads row k (DW-441, owner answer U-131); Story 10.1 AC amended | retro, ledger (orchestrator) | own:12-0 |
| E10 A-4 (F-7): press record lengths | retro | own:12-4 (split from 12.0, lead ruling) |
| E10 A-5 (F-8, F-9, F-11, F-12): failure-branch tests, coded-error marker, amount sign, Analysis.Report Try | retro | own:12-4 (split from 12.0, lead ruling) |
| E10 A-5 (F-10): Lists.Listed guard (DW-443) | retro | own:12-3, after Epic 14 merges (Flow/Lists.cls moved to Epic 14, orchestrator 2026-12-08) |
| E10 A-1, A-6, A-7 | retro | orchestrator's (not this epic) |
| E10 A-8: owner condition after review goes to an unplanned story; mark the AC moved | retro | process lesson, applied by the lead (common.md) |
| E11 A-1 (PressView home), A-2 (first real-server run) | retro | orchestrator's (Story 16.3 / 19.3) |
| E11 A-3: split the two web specs; ChangedFigures provider to app.config.ts | retro | own:12-3 (split from 12.0) |
| E11 A-4, A-5 | retro | owner's (screen-reader check; client-side press limit) |
| E20 A-2 (F-3, F-7): feed-health count when the bridge fails (DW-442) | retro | own:12-0 |
| E20 A-3 (F-5, F-6, F-9, F-11): CI fix pack | retro | own:12-3 (split from 12.0) |
| E20 A-1, A-5, A-6 | retro | orchestrator's; A-4 is Story 30.3's |
| E9 A-2: stop buying's cover rule and line-level defer | action_items | Story 12.1's plan (dispatch brief) |
| E9 A-4 (bound reconcile time) | action_items | own:12-0 (with DW-440) |
| DW-216: CloseDue and workflow-status issues (owner was merged Story 9.2) | ledger | own:12-0; met by Story 10.7's tests (lead ruling at spec validation), resolved-by at this story's adjudication |
| DW-436: reconcile warning rate before SavedCopy.IsReady() | ledger | own:12-0 (moved from 12.1: same file) |
| DW-424: issue KPI cube needs a listing | ledger | kept: Story 12.1 |
| DW-230 (U-99), DW-264 (U-94) | ledger | skipped: waiting on the owner (note=inbox) |
| DW-338 (U-132) | ledger | decided by the owner and applied by the orchestrator (AD-10, AD-11 amended); arrived with the integrate-forward |
| Open action items of Epics 1 to 8 | action_items | triaged by earlier X.0 stories (2.0 to 10.0, 20.0); owners unchanged |

## Verification

**Setup:**
- Every call exports `TMPDIR` as the session scratchpad.
- The fresh tree `D` (as `ocd-120`) and the class calls follow spec 10.6's Verification "Setup", with the stack name `s120`. Only ONE throwaway stack at a time; never a dev slot.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/clock.py check && python3 -I ci/catalogs.py check && python3 -I ci/contract.py check && python3 -I ci/steps.py check && bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `bash ci/tests/python-unit.test.sh > "$TMPDIR/py.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) Slot A, compile only: first `iris_server_info` (`ocudocket-slot-a`: 2026.1, web 52860), then `iris_doc_load` and `iris_doc_compile` (namespace `SC`) of each changed class. Expected: clean.
- (loop) `bash ci/stack.sh up --name s120 --from "$D" > "$TMPDIR/s120.log" 2>&1; echo rc=$?` -- expected: rc=0, attempt=1.
- (loop) On `s120`, one class per call: `OcuDocket.Test.Flow.ReconcileRulesTest`, `ExecutorTest`, `ApproveTest`, `ConfirmTest`, `RecomputeTest`, `ChangesTest`, `PressTest`, `OcuDocket.Test.BI.FeedHealthTest` -- expected: the total equals the `Test` methods, 0 failed. Record the ApproveTest forcing seconds.
- (loop) On `s120`, one class per call: `OcuDocket.Test.Tier3.Flow.CandidateReconcileTest`, `ApproveFlowTest`, `DecisionFlowTest`, `ConfirmFlowTest` -- expected: 0 failed.
- (loop) `OCD_TIER_STACK=s120 OCD_TIER_URL=<url> OCD_TIER_ROOT="$D" bash ci/tier3/approve.test.sh > "$TMPDIR/approve.log" 2>&1; echo rc=$?`, then the same for `confirm.test.sh` -- expected: rc=0, with check 5 at most 45 s.
- (loop) `bash ci/tests/addendum.test.sh && bash ci/tests/package-files.test.sh && bash ci/tests/static-checks.test.sh` -- expected: rc=0.
- (once) Full regression on `s120`, after `bash ci/stack.sh restore --name s120`: one call for each class and each script that `bash ci/tier.sh 2 --list` prints, then a restore, then the same for `bash ci/tier.sh 3 --list` (scripts with the `OCD_TIER_*` variables) -- expected: every total equals its `Test` methods, 0 failed, scripts rc=0.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then the same for `[n-z]*` -- expected: no RED line.
- (once) `bash ci/stack.sh down --name s120` -- expected: gone from `ci/stack.sh ls`.

**Shared surfaces:**
- the press-deadline pin;
- `ReconcileKind`'s signature (the XData overrides in `CandidateReconcileTest`);
- `Recompute.Apply`'s outputs (its callers);
- `AwaitAction`, now an instance method;
- `ApproveFlowTest.Stage` (15 decisions; `approve.test.sh`);
- `TenCalls`;
- the executor class doc;
- the "Reconcile bounds" row and the addendum's row order (`addendum.test.sh`).

Every test added or changed passes on a fresh environment, in either order.

**Planned mutations (Rule 19).** Apply each on `s120` by loading the mutated class over the stack's copy, then reload the original. Never edit the tree.

| Mutation | Red test |
| --- | --- |
| `AwaitAction` without the deadline cap (AC 1) | ApproveTest forcing test |
| The pin's `ActionWithin` raised to 45 (AC 1) | ReconcileRulesTest pin (b) |
| `Budget` back to 8 (AC 1) | ReconcileRulesTest pins (a) and the budget pin; approve.test.sh check 5 (the wait is cut) |
| Row k never re-read (AC 2) | ExecutorTest commit test |
| A failed re-read treated as "same" (AC 2) | ExecutorTest rereadFail test |
| `cut` ignored in `Run` (AC 3) | CandidateReconcileTest cut test |
| `queued = written` again (AC 3) | RecomputeTest queue-fail test |
| `ready` ignored in `Warns` (DW-436) | ReconcileRulesTest; CandidateReconcileTest not-ready test |
| No build after a failed `Apply` in `Feed.Run` (DW-442) | FeedHealthTest bridge test |
| `ClosingKind` counts `workflow action triggered` as due (DW-216) | CandidateReconcileTest L431 |

**Mutations observed (Rule 19; 2026-12-08, stack `s120`, the mutated class loaded over the stack's copy, the original reloaded after, `git status --short` and `git diff --stat` unchanged).**

- mutation: `AwaitAction` without the deadline cap (`pressed` forced empty) -- red: ApproveTest `TestAnApproveQueuedBehindTheSlowestReconcileAnswersAppliedWithinThePressDeadlineWhenItsIssueNeverLeavesTheWorkflow` (no outcome 45 s after the write; no cut warning).
- mutation: `Action.ActionWithin` raised to 45 -- red: ReconcileRulesTest pin (b) in `TestTheBudgetAProductCallTheDecisionCallAndTheTimeOutsideTheWaitFitUnderThePressDeadline`.
- mutation: `Reconcile.Budget` back to 8 -- red: ReconcileRulesTest `TestARunIsSpentAfterItsBudgetOfFiveWholeSeconds` and pin (a); `ci/tier3/approve.test.sh` check 5 (the queued Approve answered after 42.26 s with its wait cut).
- mutation: `Executor.Differs` compares a nested object or array by reference before its text (the order of the two branches swapped) -- red: ExecutorTest `TestTheComparisonOfARowReadAgainWorksFieldByField` (equal nested values read as different).
- mutation: row k never re-read (`RowKChanged` quits before the re-read) -- red: ExecutorTest `TestACallTheProductCommittedBeforeItAnsweredAnErrorIsPutBackWithTheRowsBeforeIt` (rows 1 to 10 differ except where the put-back of the rows before k restores them).
- mutation: a failed re-read treated as "same" (`RowKChanged` answers 1) -- red: ExecutorTest `TestARowThatCannotBeReadAgainAfterItsCallFailedStopsChangesAndKeepsTheJournal`.
- mutation: `cut` ignored in `Reconcile.Run` -- red: CandidateReconcileTest `TestAKindWhoseAnalysesTheBudgetCutIsTheNextRunsFirstKind`.
- mutation: `queued = written` again in `Recompute.Apply` -- red: RecomputeTest `TestARecomputeWhoseQueueOfTheReconcileFailsAnswersChangedOneAndQueuedZero`.
- mutation: `ready` ignored in `Reconcile.Warns` -- red: ReconcileRulesTest `TestAKindThatFailsBeforeTheInstanceIsReadyWarnsOnEveryRun` and CandidateReconcileTest `TestAKindThatKeepsFailingBeforeTheInstanceIsReadyIsAnsweredOnEveryRun`.
- mutation: no build after a failed `Apply` in `Feed.Run` -- red: FeedHealthTest `TestAFeedCommandWhoseBridgeCallFailsStillCountsItsEvent`.
- mutation: `ClosingKind` counts `workflow action triggered` as due -- red: CandidateReconcileTest `TestTheCloseOfAnIssueThatDoesNotWaitOnItsWorkflowIsNotDue`.

**Measured (2026-12-08, `s120`):** tier 2 classes, one per call: ExecutorTest 18 of 18, ReconcileRulesTest 17 of 17, RecomputeTest 14 of 14, FeedHealthTest 17 of 17, ApproveTest 19 of 19 (`approve_total_seconds=42`, `approve_after_cut_seconds=0`, `approve_outside_seconds=1`), ConfirmTest 19 of 19, ChangesTest 26 of 26, PressTest 13 of 13. Tier 3 classes: CandidateReconcileTest 19 of 19, ApproveFlowTest 4 of 4, DecisionFlowTest 5 of 5, ConfirmFlowTest 3 of 3. `approve.test.sh` rc=0 (`approve_queued_seconds=41.03`), `confirm.test.sh` rc=0. The sum is recorded as addendum row E-146.

**QA stage additions (QA, 2026-12-08; run on the throwaway stack `qa122`, torn down after: ReconcileRulesTest 18 of 18, FeedHealthTest 18 of 18, one class per call).**

- (QA) `src/OcuDocket/Test/BI/FeedHealthTest.cls` `TestAFeedCommandWhoseReadingsWriteAndBridgeCallBothFailStillCountsItsEvent` (DW-460, first `Feed.Run` call site): green. mutation: the first call site in `Feed.Run` reverted to a bare `Recompute.Apply` call -> `TestAFeedCommandWhoseReadingsWriteAndBridgeCallBothFailStillCountsItsEvent` red ("and the cube counts it", "and the KPI counts it"); no other test of the class went red; reverted, green again.
- (QA) `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls` `TestTheRealReadyOfAReconcileAnswersZeroWhileTheInstallHasNotPassedAndOneOnceItHas` (DW-461, the real `Reconcile.Ready()` on a not-ready instance): green. mutation: `Reconcile.Ready()` always answering 1 -> `TestTheRealReadyOfAReconcileAnswersZeroWhileTheInstallHasNotPassedAndOneOnceItHas` red (three "Ready is 0" assertions); no other test of the class went red; reverted, green again.
- (QA) The mutations were compiled into the stack's instance from copies in the session scratchpad; the working tree was not touched (`git status --short` identical before and after).

**Code review additions (2026-12-08, throwaway stack `ocd-epic-12-cr120` from a fresh release tree of the patched working tree, taken down after; one class per call).** FeedHealthTest 18 of 18, ApproveTest 19 of 19 (`approve_total_seconds=43`, `approve_after_cut_seconds=1`, `approve_outside_seconds=1`), ExecutorTest 19 of 19, ReconcileRulesTest 18 of 18; after a restore, `ci/tier3/approve.test.sh` rc=0 (`approve_queued_seconds=41.04`, check 5 not cut). `ci/static-checks.sh` rc=0, `ci/tests/python-unit.test.sh` rc=0 (883 tests).

- (review) mutation: `Executor.Differs` without its `oldType '= newType` branch -> ExecutorTest `TestTheComparisonOfARowReadAgainWorksFieldByField` red ("a value of another type differs, also when its text is the same"); the original reloaded, green again; the stack's copy only, the working tree untouched.

## Auto Run Result

Implemented Story 12.0 part 1 (AC 1 to AC 6).

- DW-440: `Action.AwaitAction` is an instance method whose wait ends at the earliest of the status leaving `workflow`, `ActionWithin` seconds, and the press deadline less the new `Action.OutsideWait` (3). `Reconcile.Budget` is 5. The deadline pin reads all five terms. Measured as addendum row E-146: tier 2 forcing test answers `applied` at 42 s with the wait cut; tier 3 check 5 answers 200 `applied` in 41.03 s with the wait not cut; the sum 43 s fits under 45 s.
- DW-441: the executor re-reads row k (`Reread`, `RowKChanged`, `Differs`) and puts back rows k to 1 when it changed; a failed re-read ends `not-put-back`.
- AC 3: a cut kind is the next run's first kind; `Recompute.Apply` has a real `queued` output (`QueueReconcile`), and `Action.Recompute` passes it.
- DW-436: `Warns` rate-limits only when `Ready()`.
- DW-442: `Feed.Run` builds the own cubes after a failed `Apply`.
- DW-216: no code; met by Story 10.7's tests (mutation observed).

Files changed: `src/OcuDocket/Flow/{Action,Executor,Feed,Recompute,Reconcile}.cls`; tests `Test/Flow/{ApproveTest,ExecutorFixture,ExecutorTest,ExecutorCompare (new),RecomputeTest,ReconcileRulesTest}.cls`, `Test/BI/FeedHealthTest.cls`, `Test/Tier3/Flow/{ApproveFlowTest,CandidateReconcileTest}.cls`; `ci/tier3/approve.test.sh`; addendum row E-146. Footprint extensions: the addendum (planned); everything else is inside the named paths and the Flow grant.

Review: 4 layers, 29 findings: high 0, medium 2 (one root cause), low 26, maybe-false 1. Patches: `Differs` nested compare with its test and mutation, `slowEnd` read with `$Get`, a 30 s lower bound on check 5, the E-146 sum wording. Deferred: 4 LOW items (see `deferred:`). Rejected: the rest, each with its reason in the triage log. Follow-up review recommended: false (one medium entry patched, no high).

Verification: slot A compile clean for every changed class; `ci/*.py` checks and `ci/static-checks.sh` rc=0; `python-unit.test.sh` rc=0 (883 tests); `addendum.test.sh`, `package-files.test.sh`, `static-checks.test.sh` rc=0; on stack `s120`, ExecutorTest 19 of 19, ApproveTest 19 of 19, `approve.test.sh` rc=0 with check 5 and the lower bound; (once) full regression on a fresh release tree: tier 2 `PASS tier 2: 85 classes, 842 methods, 14 scripts`, tier 3 `PASS tier 3: 10 classes, 72 methods, 4 scripts`; `ci/tests/[a-m]*` and `[n-z]*` no RED line. Stacks down.

Residual risks: `OutsideWait` rests on the test kind's short recompute (Story 12.2's tier 3 Approve shows a real kind's); the tier 2 forcing test adds about 45 s and `approve.test.sh` about 1.5 min to CI.

Status: done
Blocking condition: none
