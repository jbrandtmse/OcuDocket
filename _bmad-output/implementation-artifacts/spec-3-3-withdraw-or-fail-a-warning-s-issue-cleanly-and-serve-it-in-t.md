---
title: "Story 3.3: Withdraw or fail a warning's issue cleanly, and serve it in the shared shape"
type: 'feature'
created: '2026-12-04'
status: 'done'
baseline_revision: '976c732c3a7dffd3811f1c063a45b442386d1bfe'
baseline_commit: '976c732c3a7dffd3811f1c063a45b442386d1bfe'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred:
  - summary: >-
      The issue of a record failed while its analysis still runs is closed only by a later reconcile, and nothing sends one.
    evidence: |-
      The product answers closeissue with a 500 while an analysis is running, so Reconcile.Closable leaves such an issue open. Reconciler.Pending counts only open unlisted records, so the timer stops once the record is failed, and the issue stays open until a recompute, an install or a restore sends a reconcile. FailTest sends that reconcile itself.
    location: >-
      src/OcuDocket/Flow/Reconcile.cls (Closable), src/OcuDocket/Flow/Reconciler.cls (Pending)
    severity: medium
  - summary: >-
      A close the product refuses for a reason other than "already closed" (for example an issue in the status workflow action error) stops step 1 on every reconcile.
    evidence: |-
      CloseOne forgives only an issue that reads closed afterwards, and the first error stops the run before the cube build, Raise and listing. Whether the product refuses an issue in workflow action error was not measured.
    location: >-
      src/OcuDocket/Product/Issues.cls:CloseOne, src/OcuDocket/Flow/Reconcile.cls:Run
    severity: medium (unverified)
  - summary: >-
      No test makes the real Reconcile fail after a write, and none exercises StartAnalyses skipping a spent issue or CloseIssues finding an issue by IssueOf for a record with an empty issueUid.
    evidence: |-
      ChangesTest pins the version rule with a synthetic KeepsWrites command, and RecomputeTest pins the real recompute. The three Reconcile paths run only in their normal order in WithdrawTest and FailTest, and an injected product error is costly in a tier 3 test.
    location: >-
      src/OcuDocket/Flow/Reconcile.cls
    severity: low
---

<intent-contract>

## Intent

**[AMENDED 2026-12-04, Epic 3 runner, unattended ruling (decide, product default 4): split. The shape class (`OcuDocket.Flow.Shape`, the soft goods seam, `Renderer.Has`, its tier 2 contract validation and its tier 1 one-builder check) and the four `Shape:` matrix rows moved, unchanged, to Story 3.7 (`3-7-serve-a-warning-s-head-record-in-the-shared-shape`). This story keeps withdraw, fail, `IssueOf`, DW-175 and DW-181, and builds no part of the shape. The full pre-split plan is kept at `_bmad-output/implementation-artifacts/split/3-3-plan-before-split.md` for Story 3.7's plan.]**

**Problem:** The reconcile of Story 3.2 never closes an issue and never fails a record. A withdrawn warning keeps its open product issue. A warning whose issue the product closes, whose analysis ends `failed` or `terminated`, or whose analysis never ends stays open and unlisted for good (DW-175). A reconcile that fails after it wrote a `listedAt` does not move the state version (DW-181).

**Approach:**
- The reconcile closes, first and in parallel through `closeissue`, the open issue of every withdrawn record, and of every record failed with the cause `product`.
- After listing, it fails every open record whose issue the product spent (closed, or a failed or terminated analysis), or whose analysis has not ended 120 s after it was created. It fails the record through the writer, with cause `product`, then closes that record's issue.
- `IssueOf` chooses an issue by its status, not its row ID.
- A command that keeps the writes made before an error moves the state version when it fails after a write a reader can see.

## Boundaries & Constraints

**Always:**
- **The reconcile's order** (`OcuDocket.Flow.Reconcile.Run`, AD-7):
  1. **Close.** Over every loaded issue KPI declaration, collect the issue of each record that is `withdrawn`, or `failed` with cause `product`, whose issue is not `closed`. The issue is the record's `issueUid`, or when it is empty, `Issues.IssueOf`. Then call `Issues.Close(list)` once, before any other product call and before the cube build.
  2. `Recompute.BuildCubes(1)`.
  3. For each kind: `Raise`, `StartAnalyses`, `ListRecords`, as today. `StartAnalyses` does not call `Analyze` for a spent issue; it records the `issueUid` only.
  4. **Fail**, for each kind: each `open` record with an `issueUid` is failed when either:
     - `Issues.Spent(issueUid)` is 1; or
     - it has no `listedAt`, its latest analysis has not ended, and `Elapsed(Issues.AnalysisStarted(issueUid), Clock.Now())` is at least `ReadyWithin` (120).
     A failed record sets `changed` to 1.
  5. **Close again.** `Issues.Close` of the issues of the records step 4 failed, when they are not closed.
  The first error stops the run. The writes made before it stay.
- **Product calls only in `OcuDocket.Product.Issues`:**
  - `Close(issueUids As %DynamicArray) As %Status` closes each issue in parallel: one `$System.WorkMgr` unit per uid, running `CloseOne`. `Sync` returns the first error. An empty list makes no call.
  - `CloseOne(issueUid) As %Status`: `POST scbi/v1/closeissue/<uid>` with `{}`. A refused call is no error when the issue reads `closed` afterwards (the product answers 400 for an issue that is already closed, spike log 42).
  - `StatusOf(issueUid) As %String`: the issue's status by SQL, or `""` when there is no such issue.
  - `Spent(issueUid) As %Boolean`: 1 when the issue is `closed` or `workflow action error`, or when its latest analysis (highest `runSequence`) is `failed` or `terminated`.
  - `AnalysisStarted(issueUid) As %String`: the latest analysis's `recordCreatedTime` (product UTC), as an instant in `Clock.Now()`'s form `YYYY-MM-DDTHH:MM:SSZ`. `""` when the issue has no analysis.
  - `IssueOf` takes a not-`closed` issue before a `closed` one, then the lowest `uid`. It never orders by `%ID` (AD-13, DW-175).
- **The writer** (`CandidateWriter.RecordFailed(objectName, uid, cause, Output written) As %Status`): it PATCHes `{state:"failed", cause}` through `DataApi.Update`, and only when the row reads `open` by SQL; otherwise `written` is 0 and nothing is written. The reconciler fails a record only through it (AD-27).
- **The clock.** `Reconcile` reads the clock only through `Clock.Now()` (AD-3). `Reconcile.Elapsed(from, to) As %Integer` is pure: the whole seconds from one instant to another.
- **The state version (DW-181).** `OcuDocket.Flow.Command` gains `Parameter KeepsWrites As BOOLEAN = 0`. `Recompute` and `Reconcile` set it to 1. In `Changes.Handle`:
  - a `failed` outcome of a command with `KeepsWrites` 1 keeps the `changed` its `Run` reported, also through the exception path, so the version moves and `Outcome.Changed` is 1;
  - every other non-applied outcome is as today: `changed` 0, the version does not move.
- Every issue-KPI description is 128 characters or fewer. A test that deletes product issues deletes their analyses first (`IssueKpiFixture` order). Tests that write open records hold the reconciler's pause (`IssueKpiFixture.Load`/`Unload`, or `PauseReconciler`/`ResumeReconciler`) on every path.
- Destructive, tier 2 and tier 3 checks run only on throwaway stacks from `ci/stack.sh`. Every release tree goes in a uniquely named folder (DW-165).

**Never:**
- No product call outside `Product/Issues.cls`, and no caller of `Issues.Close`, `Raise` or `Analyze` outside `Flow/Reconcile.cls` (tests apart). No issue created or deleted through the data API, and no product task or service class called.
- No issue closed for a record failed with cause `action`: that is Epic 9's. No change to confirmed records: DW-174 is accepted.
- No wiring of the Humidity area, the strip or the decision copy. `Api/Humidity.cls` stays not built (`contract-step-one.test.sh` pins it). No edit of `contract/`, `ci/seams.txt`, `release/steps`, `src/OcuDocket/BI/**` or any other contended path. No committed test plug-in.
- No clock read outside `Core/Clock.cls`. No dependence on a row ID.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Withdraw two | two listed test warnings, each with one open issue and a `completed` analysis; the writer withdraws both (`CandidateWriter.Write` with the kind ran and nothing returned) | One reconcile: both issues are `closed` by `closeissue`, so their `resolutionType` is not the product's own `noLongerValid`. Each issue's analyses are ended. No workflow task, and no incomplete `OcuDocket Analysis` process. The records stay `withdrawn`, and the version does not move (`changed` 0). | none |
| Returned again | that withdrawn warning; `Write` returns its subject again; then a reconcile | No record is written (still `withdrawn`, `lastUpdatedTime` unchanged). The KPI still has exactly the one closed issue for the record, and no new analysis. | none |
| Product closed | an open, unlisted test warning whose issue is closed | The next reconcile fails it: `failed`, cause `product`, outcome applied, `changed` 1, version +1. `Reconciler.Pending()` is 0. A later `Write` returning it, and a reconcile, add no record write and no issue. | none |
| Analysis failed (DW-175) | the issue's latest analysis ends `failed` before the record is listed | The next reconcile fails the record (cause `product`) and does not list it. Then the issue is `closed`. | none |
| Not ready in 120 s | the analysis is held, so it does not end; reconciles with the clock moved on by 100 s, then by 125 s | At +100 s the record stays open. At +125 s it is `failed`, cause `product`, and its issue is closed. | none [AMENDED 2026-12-05, code review, Rule 5: the product refuses `closeissue` while the analysis runs, so the issue is closed by the reconcile the timer queues once the analysis ends (DW-198), not at +125 s] |
| Already closed | a withdrawn record whose issue is already `closed` | The reconcile is applied and the issue is unchanged (its `lastUpdatedTime` unchanged). | none |
| Fail after a write (DW-181) | a command with `KeepsWrites` 1 that sets `changed` 1 and then returns an error | Outcome `failed`, `Changed` 1, version +1. A failed press with `KeepsWrites` 0 still moves nothing (the existing `ChangesTest`). | logged as today |

</intent-contract>

## Code Map

- `src/OcuDocket/Flow/Reconcile.cls` (96 lines):
  - `Run` L22-32, `ReconcileKind` L35-44, `StartAnalyses` L47-59 (the `AnalyzedNow` race guard L55, L64-68), `ListRecords` L71-81 and `Records` L84-94 (`{uid, issue}`).
  - The class doc L1-14 says that closing and failing are not part of it; that changes.
- `src/OcuDocket/Product/Issues.cls`:
  - `Root` L8, `Ended` L11, `Raise` L15, `Analyze` L21;
  - `IssueOf` L28-39, which uses `ORDER BY %ID DESC` (DW-175);
  - `AnalysisEnded` L42-47, the sibling query for `Spent` and `AnalysisStarted`;
  - `Count` L50.
- `src/OcuDocket/Product/Client.cls` `Send(method, path, body, .reply, .httpCode)` L20: a non-2xx answer is an `internal` status, and `httpCode` says which.
- `src/OcuDocket/Flow/CandidateWriter.cls`: `RecordIssue` L171-174 and `RecordListed` L178-187 (read by SQL, then PATCH). `RecordFailed` is their sibling. The class doc L6-7 names the reconcile's write methods.
- `src/OcuDocket/Flow/Changes.cls` `Handle` L27-64: L49-50 (the Catch zeroes `changed`) and L53 (`If outcome '= "applied" Set changed = 0`). `src/OcuDocket/Flow/Command.cls`: parameters L10-18. `ci/seams.txt` L37-43 pins only named members, so a new parameter needs no seams edit.
- `src/OcuDocket/Flow/Recompute.cls`: `BuildCubes(over)`. Its writer keeps writes made before an error (`CandidateWriter.Write` doc L15-18).
- `src/OcuDocket/Core/Clock.cls` `Now()` L8-16: `^OcuDocket.Clock("testOffset")` moves it in whole seconds, for tests only.
- `src/OcuDocket/Core/Subclasses.cls` `Loaded(base)` L32: the loaded subclasses (their step is on). `Ops/AfterInstall.cls`: `HeadObjects()`, `CountRows`, and `WaitListed`, which stops with `FailedMessage` (L37) on a failed row.
- `src/OcuDocket/Flow/Reconciler.cls` `Pending()`: it counts open records only, so a failed record stops the ticks.
- `ci/tests/issue-calls.test.sh`, rules (a) to (d): rule (b) gains `Issues).Close(`; a new rule (e) pins DW-175. `ci/tests/contract-step-one.test.sh` L104-122 pins `Api/Humidity.cls` as not built: leave it alone.
- `ci/tier.sh` runs every `ci/tier2/*.test.sh` and every `Test/**/*Test.cls`.
- Tests:
  - `src/OcuDocket/Test/Product/IssueKpiFixture.cls`: `Load`/`Unload`/`Reset` (pause the reconciler, delete analyses before issues); `Record(uid, kind, state)` L240; `Unlist` L188 and `SetIssueColumn` L209 (the pattern for `SetAnalysisStatus`).
  - `src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls`: the helpers `Reconcile()` L54, `Issues()` L66 and `Analyses(issueUid)` L79; `LatestStatus` L106, `Version` L122, `IsInstant` L128, and the polling `PollEvery`; `TestAnOpenWarningIsRaisedAnalyzedWithNoTaskAndListedOnce` L133, which waits for `completed` and lists the warning.
  - `src/OcuDocket/Test/Flow/ChangesTest.cls`: `PressSource` L90-110, compiled at run time through `OcuDocket.Test.Core.ClassFixture` (L145-182); `TestAFailedPressAnswersInternal...` L385-396.
  - `src/OcuDocket/Test/Flow/IssueKpiTest.cls`: `TestTheWriterRecordsTheIssueAndListsARecordOnce`, beside which the new unit tests go.
  - `src/OcuDocket/Product/Production.cls`: `StopItem` L116, `StartItem` L106 and `IsItemRunning` L152. `Ops/AnalysisItem.cls` `ItemName` is `OcuDocket Analysis`.
- Product, read-only (`irislib`):
  - `SC.Core.Data.Internal.Issue` `status` holds `open`, `workflow`, `workflow action triggered`, `workflow action success`, `workflow action error` or `closed`.
  - `SC.Core.Data.Internal.IssueAnalysis` `status` holds `created`, `in progress`, `running custom bp`, `awaiting sam run`, `running sam`, `completed`, `workflow`, `terminated` or `failed`. Its `recordCreatedTime` is UTC with milliseconds, from `SC.Core.Data.TimeStampedData`.
  - `SC.Core.API.KPI.IssueApiImpl.CloseIssue`; `scbiAPI.spec` `closeissue/{issueId}`, whose body is optional.
  - `%SYSTEM.WorkMgr` `Queue`, and `%SYSTEM.AbstractWorkMgr` `Sync`.
  - `Ens.BusinessProcess` `%IsCompleted`; `EnsLib.Workflow.TaskResponse` `TaskStatus`.
- Spike evidence (outside the repo, read-only), `~/git/contests/contest-50/sco-test/spike-architecture-2026-11-29/spike-a/logs/`:
  - `50-T5-warning.log` L30-42: `closeissue` on an open warning issue with no task gives 200 in 0.004 s. The issue is then `closed` and the analysis stays `completed`.
  - `42-T4-cleanup.log` L1-2: `closeissue` on a closed issue gives 400 "already closed". L11 shows the product's own close as `noLongerValid`.
  - Addendum E-45 (no raise while the closed issue exists) and E-46.

## Tasks & Acceptance

**Execution:**
1. `src/OcuDocket/Flow/Command.cls`: add `Parameter KeepsWrites As BOOLEAN = 0;`. Its doc says that 1 means the command keeps the writes made before an error, so a failed run that changed what a reader sees still moves the state version (AD-14; DW-181).
2. `src/OcuDocket/Flow/Changes.cls` `Handle`: apply the version rule of the Boundaries, on the return path and the exception path (DW-181). Update the class doc.
3. `src/OcuDocket/Flow/Recompute.cls`: set `Parameter KeepsWrites = 1;` (DW-181).
4. `src/OcuDocket/Product/Issues.cls`: add `Close`, `CloseOne`, `StatusOf`, `Spent` and `AnalysisStarted` as the Boundaries say. Make `IssueOf` choose by status, then lowest `uid`, with no `%ID` ordering (DW-175). The class doc names the reconcile as the only caller of `Raise`, `Analyze` and `Close`.
5. `src/OcuDocket/Flow/CandidateWriter.cls`: add `RecordFailed`. The class doc names it among the reconcile's write methods.
6. `src/OcuDocket/Flow/Reconcile.cls`:
   - `Run` in the five steps of the Boundaries; `Parameter KeepsWrites = 1;` (DW-181);
   - private `CloseIssues` (collect, then one `Issues.Close`) and `FailRecords` (DW-175: a spent or never-ready analysis fails the record);
   - `StartAnalyses` skips `Analyze` for a spent issue;
   - `Parameter ReadyWithin = 120;` and the public pure `Elapsed(from, to)`.
   - Rewrite the class doc as the contract it now keeps.
7. `src/OcuDocket/Test/Product/IssueKpiFixture.cls`: add `SetAnalysisStatus(issueUid, status)`, which sets the latest analysis's status by SQL, for tests only (modeled on `SetIssueColumn`).
8. `ci/tests/issue-calls.test.sh`: rule (b) adds `Issues).Close(`; a new rule (e) says `Product/Issues.cls` holds no `ORDER BY %ID` (DW-175). Each gets one mutant that goes red.
9. `src/OcuDocket/Test/Flow/IssueKpiTest.cls`: add `TestRecordFailedWritesOnlyAnOpenRecord` (open gives `failed` with the cause and `written` 1; withdrawn is left alone with `written` 0) and `TestElapsedCountsWholeSeconds` (`Reconcile.Elapsed`, also across a day boundary).
10. `src/OcuDocket/Test/Flow/ChangesTest.cls`: add `TestAFailedCommandThatKeepsItsWritesMovesTheStateVersion`, with a new XData command (compiled through `ClassFixture` like `PressSource`) that has `KeepsWrites` 1, sets `changed` 1 and returns an error. Assert that `Recompute` and `Reconcile` have `KeepsWrites` 1 (DW-181).
11. `src/OcuDocket/Test/Tier3/Flow/WithdrawTest.cls` (new, tier 3; `IssueKpiFixture`; reconciles through `Gate.Send`; it calls `ReconcileTest`'s helpers rather than copying them):
    - `TestTwoListedWarningsWithdrawnTogetherAreClosedFirstAndLeaveNothing` (rows Withdraw two and Already closed);
    - `TestAWithdrawnWarningReturnedAgainIsNotRaisedAgain` (row Returned again).
12. `src/OcuDocket/Test/Tier3/Flow/FailTest.cls` (new, tier 3):
    - `TestAWarningWhoseIssueIsClosedFailsAndIsNotRaisedAgain` (the test closes the issue with `Issues.Close`, standing in for the product; row Product closed);
    - `TestAWarningWhoseAnalysisEndsFailedFailsAndIsNotListed` (DW-175; `SetAnalysisStatus` once the analysis is `completed`, before any listing reconcile);
    - `TestAWarningNotReadyIn120SecondsFails`: hold the analysis with `Production.StopItem("OcuDocket Analysis")` before the raise; run reconciles with `^OcuDocket.Clock("testOffset")` at 100, then at 125; in a cleanup that always runs, kill the offset, start the item again, and wait until the issue's analyses have ended.
    - The integration row: `Reconciler.Pending()` is 0 after a failure.

**Acceptance Criteria:**
- **Withdraw.** Given two listed test warnings that the writer withdraws, when the next reconcile runs, then it calls `closeissue` for both before the cube build. Afterwards each issue is closed, with a resolution other than the product's own `noLongerValid`. No analysis is left unended, no workflow task exists for it, and no `OcuDocket Analysis` process is incomplete (`WithdrawTest`, tier 3).
- **Not raised again.** Given that withdrawn warning, when the writer is given its subject again and a reconcile follows, then no record is written and no new issue or analysis appears before a restore (`WithdrawTest`).
- **Fail.** Given an open test warning whose issue the product closed, whose analysis ended `failed`, or whose analysis has not ended 120 s (by `Clock.Now()`) after it was created, when the reconcile runs, then the record is `failed` with cause `product`, written by `CandidateWriter`. Its issue is closed, the version moves, the timer stops (`Reconciler.Pending()` is 0), and a later return and reconcile raise nothing (`FailTest`, tier 3).
- **DW-175.** Given an analysis that ends other than `completed`, when the reconcile runs, then the record fails instead of staying unlisted. `IssueOf` prefers a not-closed issue and has no `%ID` ordering (`FailTest`; `issue-calls.test.sh` rule (e)).
- **DW-181.** Given a failed command with `KeepsWrites` 1 that changed what a reader sees, when the change item ends it, then the version moves and `Outcome.Changed` is 1. A failed press without it moves nothing (`ChangesTest`).
- **Who calls what.** Given the source tree, when `issue-calls.test.sh` and `ci/static-checks.sh` run, then each passes and each new mutant goes red.

### Review Findings

Code review 2026-12-04 (full, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 47 raw findings, 19 entries after grouping, 15 rejected). No high finding.

- [x] [Review][Patch] (med) A close left while an analysis runs had nothing to retry it: `Reconciler.Pending` counted only open unlisted records (DW-198; also a warning withdrawn while its analysis runs, and the closes step 7 skips after a later error) [src/OcuDocket/Flow/Reconcile.cls:CloseDue, src/OcuDocket/Flow/Reconciler.cls:Pending] — `Reconcile.CloseDue` (an open issue, settled, of a withdrawn or product-failed record) and `Pending` counts it, so the timer queues a reconcile once the analysis has ended and goes quiet when the close lands.
- [x] [Review][Patch] (med) A close refused in step 1 stopped every later reconcile (DW-199) [src/OcuDocket/Flow/Reconcile.cls:CloseIssues] — a failed close in step 1 goes to the event log as a warning and the run goes on; step 7 still fails its run. Measured: the next raise then has the product close the issue itself (`noLongerValid`).
- [x] [Review][Patch] (med) `Issues.Settled` blocked the close of an issue whose analysis waits on its workflow task, which `closeissue` cleans (E-46; Epic 9's withdrawn decisions) [src/OcuDocket/Product/Issues.cls:Settled] — `Waiting` ("workflow") is settled.
- [x] [Review][Patch] (med) The Never rule "no issue closed for a record failed with cause `action`" had no pin [src/OcuDocket/Test/Tier3/Flow/FailTest.cls] — `TestTheIssuesOfAnActionFailureAndOfAnIssueThatIsGoneAreLeftAlone`.
- [x] [Review][Patch] (med) Step 1's close of a product-failed record's issue was indistinguishable from the raise's own close [FailTest] — the due-close test asserts the resolution is not `noLongerValid`.
- [x] [Review][Patch] (med) `IsFailing`'s listed guard was not pinned on its own [FailTest:TestAListedWarningNeverFailsForItsAge] — a second, running analysis is added before the +300 s reconcile.
- [x] [Review][Patch] (med) A withdrawn record holding the uid of an issue the product no longer has made step 1 call `closeissue` (404) on every reconcile [src/OcuDocket/Flow/Reconcile.cls:Closable] — an issue with no status is not closable.
- [x] [Review][Patch] (low) `issue-calls.test.sh` rule (b) missed `Issues).CloseOne(` and named no close in its text; rule (e) missed `%ID` as a tie-break [ci/tests/issue-calls.test.sh] — both widened, one mutant each.
- [x] [Review][Patch] (low) `ReconcileTest.Waiting` read 0 when a count query failed; `WaitEnded` took the latest analysis by row ID; `ErrorsLogged` counted errors only [src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls] — -1 on a failed read; highest run sequence; a type argument.
- [x] [Review][Patch] (low) `Recompute.Apply`'s doc did not say that the version moves for its kept writes only under `KeepsWrites` 1 [src/OcuDocket/Flow/Recompute.cls:Apply].
- [x] [Review][Patch] (low) Doc comments that disagreed with the code (step numbers, `AddIssue`'s trigger, the `Closed`/`ActionError` parameters, `IssueKpiTest`'s header and its empty-close claim) and lines past the file width [Issues.cls, FailTest.cls, IssueKpiFixture.cls, IssueKpiTest.cls, ChangesTest.cls, ReconcilerTest.cls].
- [x] [Review][Patch] (low) `FailTest.OnAfterAllTests` restored the analysis item on an instance the class did not prepare [FailTest] — only when `Ready`.
- [x] [Review][Patch] (low) The age path did not check "a later return and reconcile raise nothing" [FailTest:TestAWarningNotReadyIn120SecondsFails] — `AssertNotRaisedAgain` at its end.
- [x] [Review][Defer] (low) `IsFailing` would fail a decision that waits on its workflow task for more than 120 s unlisted [src/OcuDocket/Flow/Reconcile.cls:IsFailing] — deferred: theoretical for warnings (AD-19); real when a decision kind is declared, whose story lists a waiting decision (AD-7). DW-201, wontfix-theoretical.
- [x] [Review][Defer] (low) `WithdrawTest` and `FailTest` copy `ReconcileTest`'s lifecycle hooks (Rule 2) [src/OcuDocket/Test/Tier3/Flow/*.cls] — deferred: thin delegations to `IssueKpiFixture`; the project shares no `TestCase` base (DW-48, occurrence).
- [x] [Review][Defer] (med, unverified) A record holding an issue with no analysis row would never fail or list [src/OcuDocket/Flow/Reconcile.cls:IsFailing] — deferred: theoretical; settled if `runissueanalysis` answered 200 and no analysis row appeared (measured: the row reads `created` right after the raising reconcile). DW-202, wontfix-theoretical.

Rejected:
- `false` The tier3 cap of 29 was sized before QA's four methods, so it may be too low (acceptance-auditor, blind-hunter, verification-gap): measured, tier 3 with 17 methods took 468 s (7.8 min) on the Mac, and by Story 3.5's rule 29 holds up to 10.25 min.
- `false` Tests make product issues by SQL beyond the spec (acceptance-auditor): tests are exempt ("tests apart"), and Design Notes record `AddIssue`, `AddAnalysis` and `SqlIssue`.
- `low` The Not-ready row's "its issue is closed" at +125 s is unmet and not amended (acceptance-auditor): the fix edits the spec; the departure is measured and recorded, and the issue is now closed by the reconcile the timer queues once the analysis ends.
- `low` Spec text out of date (Shared surfaces, the 2/2 and 3/3 counts, deferred item 3) (acceptance-auditor, verification-gap): edits the spec; the counts are WithdrawTest 3, FailTest 8, tier 3 17 methods; DW-200 is closed in the ledger.
- `low` Failing runs per kind between raises (acceptance-auditor): identical with one kind; a later kind's error leaves its failed records' issues to the timer's next reconcile.
- `low` "Before the cube build" is not tested (acceptance-auditor): closing before the build or before the raise is not observably different.
- `low` No tier 1 rule for `cause` or `state` writes (blind-hunter): rule (d) on those keys would flag Story 3.7's serving of a record's state and cause.
- `low` `ChangesTest`'s new version deltas hold no reconciler pause (verification-gap): the class's existing version tests share it; on an installed stack every candidate is listed and no close is due.
- `low` The +100 s check needs the reconcile to reach the fail step within 20 s (verification-gap, edge-case-hunter): before it come one cube build (at most three tries, 2 s apart) and one `kpiissues` call for one warning.
- `low` A `KeepsWrites` command whose later error is a 404 ends refused and moves nothing (edge-case-hunter): the spec keeps changed 0 for every outcome but failed (QA pins it); a 404 after a write needs a product row to vanish under a running command, and step 1 no longer closes a missing issue.
- `low` `IssueOf` should demote `workflow action error`, and the lowest uid may not be the newest (edge-case-hunter): the spec sets the order; one record has one issue at a time (E-45).
- `low` A settled record's open issue is not closed in step 1 (edge-case-hunter): a settled decision's issue is ended by `completeissueworkflow` (AD-8).
- `low` Step 1's reads grow with withdrawn and failed records (edge-case-hunter): a handful between resets, each read by uid.
- `low` `RecordFailed` reads a fetch error as no row (edge-case-hunter): the same as `RecordListed`; a fetch error on a one-row read by uid is theoretical.

## Spec Change Log

- 2026-12-05 (lead, Rule 5 tier 1): matrix row "Not ready in 120 s" amended to what the product does: the close of a failed record's issue waits for its analysis to end (DW-198).

- 2026-12-04 (lead): split per the plan's own split line; the shape part moved to Story 3.7; status reset to draft for a re-plan of the remainder.
- 2026-12-04 (implement): `closeissue` is refused by the product (500) while an analysis runs, so the Not-ready row closes its issue at the reconcile after the analysis ended (Design Notes, Measured); added `Issues.Settled`; open-spent records are not listed.
- 2026-12-04 (plan, re-plan): re-derived around the trimmed intent block. Removed every shape task, AC, note, verification line and file (`Flow/Shape.cls`, `Flow/SoftGoods.cls`, `Renderer.Has`, `ShapeTest`, `ci/contract.py validate-schema`, `ci/tier2/warning-shape.test.sh`, `ci/tests/warning-shape.test.sh`, the fixture's shape catalog keys and `Record`'s `source` argument). Tasks renumbered 1-12. `multiple-goals` dropped: the split resolved it.

## Review Triage Log

### 2026-12-04 — Review pass
- verdicts: 24 findings — high 0, medium 4, low 11, false 7, maybe-false 2 (4 layers: blind-hunter, edge-case-hunter, verification-gap, intent-alignment; findings the layers reported twice are one row with both names)
- findings:
  - `[medium]` `[patch]` Recompute's `KeepsWrites 1` has no effect: `Apply` sets `changed` only after the error quit (verification-gap; edge-case-hunter's refused-outcome claim is the same area) — `Apply` now sets `changed` right after the writer; `RecomputeTest` expects Changed 1 and version +1; mutation recorded.
  - `[medium]` `[patch]` The 120 s `>=` in `IsFailing` is pinned only by two assertions that restate the comparison in the test (verification-gap) — added the pure `Reconcile.Overdue`, used by `IsFailing`, and the test calls it at 119 and 120 and across a day boundary; mutation recorded.
  - `[medium]` `[patch]` `terminated`, the latest analysis by run sequence and `Settled` on a running analysis are never run (verification-gap) — `IssueKpiFixture.AddAnalysis` and the cases in `IssueKpiTest`; two mutations recorded.
  - `[medium]` `[defer]` The issue of a record failed while its analysis runs is closed only by a later reconcile and nothing sends one (intent-alignment, verification-gap, edge-case-hunter's "claim" rows) — the product refuses closeissue (500) while an analysis runs (measured); `Pending()` is 0 after a failure by the AC; deferred, and it is the one place the Not-ready row's "issue closed at +125 s" is not met.
  - `[low]` `[patch]` The tier 3 hold test depends on how long the stack took: offsets of 100 and 125 s plus the real seconds since the analysis was created (blind-hunter, verification-gap) — `FailTest` now sets each offset as the target minus the real seconds passed.
  - `[low]` `[patch]` `IssueOf`'s doc says "the newest issue" (blind-hunter, edge-case-hunter) — the doc now states the real rule.
  - `[low]` `[patch]` `ReconcileTest.Waiting` doc says "for the KPI's issues" though two counts are instance-wide (blind-hunter, edge-case-hunter, verification-gap) — the doc says so and names the quiet-stack assumption.
  - `[low]` `[patch]` The `ChangesTest` header line runs past the file's width (blind-hunter) — rewrapped.
  - `[low]` `[patch]` Tier 3 now takes 9.3 min on the Mac (the spec's rule: work out the cap again when it is over 2.7 + 5) — cap 29 in `ci.yml` and `package-files.test.sh` with its mutant.
  - `[low]` `[defer]` Step 1's close of an issue the product refuses for a reason other than "already closed" stops every reconcile (blind-hunter, edge-case-hunter) — whether the product refuses `workflow action error` was not measured; deferred, unverified.
  - `[low]` `[defer]` No test makes the real Reconcile fail after a write; `StartAnalyses` skipping a spent issue, `CloseIssues` finding an issue by `IssueOf`, and `IsFailing` on a listed open record are not exercised (verification-gap) — the mechanism is pinned with a synthetic command and the real recompute; deferred.
  - `[low]` `[reject]` Rule 19: the returned-again AC has no mutation in `WithdrawTest` or `FailTest` (verification-gap) — `CloseIssues` skipped goes red only in the first test, because the product's own minute task closes the issue in the second; that test pins Story 3.1's candidate match and E-45, noted under Verification.
  - `[low]` `[reject]` `Restore()` starts the item but does not wait for it (verification-gap) — the next test waits for `completed` with a poll, and the 120 s test waits for `IsItemRunning`.
  - `[false]` `[reject]` A refused outcome drops the kept writes (blind-hunter, edge-case-hunter) — `Client.Send` answers a non-2xx call as an internal status, so the reconcile fails with outcome failed, never refused.
  - `[false]` `[reject]` A record with an issue and no analysis never fails (blind-hunter, edge-case-hunter, verification-gap's `none` status) — the issueUid is recorded only after `Analyze` succeeded or an analysis existed, so an issue with no analysis and no refusal cannot be recorded.
  - `[false]` `[reject]` Step 1 re-reads every withdrawn or failed record on every reconcile, so cost grows without bound (blind-hunter, edge-case-hunter) — the demo holds a handful of warnings; each costs three small SQL reads.
  - `[false]` `[reject]` `Elapsed` and `AnalysisStarted` are unguarded against a malformed instant (blind-hunter, edge-case-hunter) — `AnalysisStarted` answers empty for no analysis and `IsFailing` quits first; the format was measured.
  - `[false]` `[reject]` `Close` hides a queue error, empty or duplicate uids (blind-hunter, edge-case-hunter) — `Close` returns the first queue error and the callers build the list from non-empty uids of one query each.
  - `[false]` `[reject]` `RecordFailed` accepts any cause (blind-hunter, edge-case-hunter) — its only caller passes `product`, and the data API's own value list refuses another.
  - `[low]` `[reject]` `IssueOf` should demote `workflow action error` too, and `Settled`'s read failure answers 1 (edge-case-hunter, blind-hunter) — the spec says not-closed before closed; an unreadable table fails the SQL earlier.
  - `[maybe-false]` `[reject]` The `issue-calls` rule (e) matches only the literal `ORDER BY %ID` (blind-hunter, edge-case-hunter) — a second spelling would need a deliberate change to the one chosen query; below the bar for a wider regex.
  - `[maybe-false]` `[reject]` "Spent" is broader than the spec text (`workflow action error`, intent-alignment) — the spec's Boundaries name it.
  - `[low]` `[reject]` Test header text "switches step 1 on" and "^OcuDocket.Config is put back" (blind-hunter) — the fixture's `Load` and `Unload` do both; the header names the fixture's effect.
  - `[false]` `[reject]` The `Closable` skip of a closed issue and `CloseOne`'s tolerance have no mutation (verification-gap) — a close of a closed issue changes nothing, so no observable mutation exists.


## Design Notes

**Governing ADs:**
- AD-7: the reconciler's order (close first, in parallel), the 120 s from `runissueanalysis`, failure with cause `product`, not raised again, and the only caller of `closeissue`.
- AD-3: the reconciler's clock read (its 120 s) goes through `Clock.Now()`.
- AD-8: documented product calls only.
- AD-6, AD-27: raised once; the writer is the one writer; the states and the cause.
- AD-14: the version moves after every command that changed what a reader sees (DW-181).
- AD-13: no row-ID dependence (DW-175).
- AD-19: a warning's analysis has no task.
- AD-22: the tiers.
- AD-1: product calls only in `Product`.

No AC contradicts an AD.

**Lead rulings (recorded, not re-opened):**
1. **The 120 s count** is measured from the latest analysis's `recordCreatedTime` against `Clock.Now()`. AD-13's "no code depends on a row ID or a creation time" is read as being about keys and choosing among rows; measuring a duration from that time keys nothing and chooses nothing (veto ruling, inbox U-73).
2. **The split** (decide, product default 4): the shape class and everything that belongs to it moved, unchanged, to Story 3.7 (`3-7-serve-a-warning-s-head-record-in-the-shared-shape`), which builds the shape on this story's failed state (a failed record is served as it stood). This story builds no part of the shape. The pre-split plan is at `_bmad-output/implementation-artifacts/split/3-3-plan-before-split.md` for 3.7's plan.
   The title still names the shape because it is the `epics.md` heading and the sprint key; retitling is the lead's call, not this plan's.

**Integration ACs (Rule 1/2):** this story introduces no new service; it extends the reconcile, `Issues`, the writer and the change item.
- `OcuDocket.Flow.Reconciler.Pending()` (3.6) reads the failed record as not pending, so the timer stops (`FailTest`).
- `AfterInstall.WaitListed` (3.0) stops with `FailedMessage` on a failed row, as already pinned.

**Consumed-by:**
- Story 3.7: serves a failed record (state `failed`, cause `product`) as it stood when it failed.
- Story 7.2: withdrawal and failure apply to `storm-warning` unchanged.
- Story 9.2 / Epic 9: closes, or not, the issue of a record failed with cause `action`; reuses `Issues.Close` and `KeepsWrites` where they fit.

**Consumes:** 3.2 (`Reconcile`, `Issues`, `IssueKpiFixture`, `ReconcileTest` helpers); 3.6 (`Reconciler`, `PauseReconciler`); 3.1 (`CandidateWriter`, the never-written rule for withdrawn and failed); 1.12 (`Changes`, `Command`).

**Extend, don't copy (Rule 2):**
- The new `Issues` reads are siblings of `AnalysisEnded`, and share `Count` and one status query.
- `CloseOne`'s refusal tolerance mirrors `Reconcile.AnalyzedNow`.
- `RecordFailed` follows `RecordListed`; `SetAnalysisStatus` follows `SetIssueColumn`.
- `WithdrawTest` and `FailTest` call `ReconcileTest`'s helpers; they do not copy them.

**Decided in-stage:**
- **A failed record's issue is closed too** (cause `product` only). AD-7 does not say so. The story's purpose is "nothing left waiting in the product", and a record failed for an analysis that is stuck or failed would otherwise leave it waiting. The close is reversible, and `closeissue` stays the reconciler's alone.
- **DW-181 decision: yes, it moves.** AD-14 moves the version after every command that changed what a reader sees. The opt-in `KeepsWrites` keeps the skeleton's pinned "a failed press moves nothing", because an action is all-or-nothing (AD-11). The recompute has the same root cause, so it opts in too.
- **The withdrawal in the tests is made by `CandidateWriter.Write`** with the result of a recompute that returned nothing for the kind. Planting a plug-in means restarting the change item (`RecomputeTest`), and Story 3.1 pins recompute to writer.
- **"Product closed" is simulated with `closeissue` from the test,** and "analysis failed" with an SQL status write on a `completed` analysis (test only). The minute task does not touch an ended analysis (inference; if it does, the test sets the status before the product's next minute, and records it).
- **"Nothing waiting"** means: the issue is `closed`; every analysis of the issue is `completed`, `terminated` or `failed`, and has an empty `workflowId`; no `EnsLib_Workflow.TaskResponse` row with an incomplete `TaskStatus` exists for it; no `Ens.BusinessProcess` of `OcuDocket Analysis` has `%IsCompleted` = 0. The implement stage confirms the SQL names.
- **Parallel closes** use `$System.WorkMgr`. For a warning each close takes about 0.004 s (E-46), so the parallelism cannot be seen here. Two withdrawals in one reconcile are pinned by their result. Epic 9's waiting decisions, about 5 s each, are where the gain shows.
- **Two tier 3 classes**, each well inside one 10-minute call (the listing wait is at most 150 s).

- **Decided in-stage (implement):**
  - **The Not-ready row closes later.** At +125 s the record is `failed` with cause `product` and the reconcile is applied; the issue is closed by the next reconcile after the held analysis ended (`FailTest` asserts it after the item runs again), not at +125 s, because `closeissue` is refused by the product while the analysis runs (measured above). `Issues.Settled` is the added public read.
  - **An open record whose issue is spent is not listed.** `ListRecords` skips an open record whose `Issues.Spent` is 1, so a record whose issue the product closed after the analysis completed is failed unlisted. A confirmed record is listed as before (DW-174).
  - **`Records` also reads `state` and `listedAt`** (as `state` and `listed`) so the fail step reads the row after the list step wrote it, and the key `listedAt` stays in `CandidateWriter` (issue-calls rule d).
  - **`IssueOf`'s order is pinned by `IssueKpiTest`,** with issues made by SQL (`IssueKpiFixture.AddIssue`, a trigger no KPI has): the product raises no second issue for a record while one exists (E-45), so a tier 3 class cannot reach two issues of one record. `IssueKpiTest` also reads `StatusOf`, `Spent`, `AnalysisStarted` and `Settled` there.
  - **`ReconcileTest` gains class-method helpers** (`ReconcileOutcome`, `WaitEnded`, `Waiting`, `WriteRan`, `Candidate`) and `Row` reads `cause`; its `Reconcile()` calls `ReconcileOutcome`. `WithdrawTest` and `FailTest` call them.
  - **The recompute keeps its `changed` on a write error.** `Recompute.Apply` set `changed` only after the error quit, so `KeepsWrites 1` changed nothing for it. It now sets `changed` right after the writer, and `RecomputeTest` TestAWriteErrorAfterAWriteStillQueuesTheReconcile expects `Changed` 1 and the version +1 (it expected the old no-move).
- **`Reconcile.Overdue(from, to)`** is the pure 120 s comparison that `IsFailing` uses, so a unit test pins the boundary. `FailTest` sets its clock offsets from the real seconds that passed since the analysis was created, so the 100 s and 125 s checks do not depend on how long the stack took.
- **`IssueKpiFixture.AddAnalysis`** makes an analysis by SQL, for the `Spent` and `Settled` cases (failed then completed, terminated, running).
- **The tier 3 hold test cleans up three ways:** the test method kills the offset and starts the item after its `Try`, `OnAfterOneTest` does it again (`Restore`), and `OnAfterAllTests` too.

**Measure first (implement stage, on the stack; record under this section):**
- What `closeissue` leaves on a listed test warning (expected from the spike: the issue `closed`, the analysis `completed`, no task), and its `resolutionType`.
- What a held analysis reads after `StopItem` (inference: `running custom bp`). If holding the item makes the product fail the analysis, hold it another way: run the +125 s reconcile right after the raising reconcile, which is measured at 6 to 58 s before `completed`. Record the way used.
- Whether `WorkMgr` workers can run `CloseOne` (the credential read and the `%SYS` port read; inference: yes). The fallback is a loop, recorded as a finding.

**Measured on a throwaway stack (implement stage, 2026-12-04):**
- `closeissue` on a listed test warning (analysis `completed`): 200; the issue is `closed`, `resolutionType` is `manual` (not the product's `noLongerValid`), `closeTime` is set, the analysis stays `completed` with an empty `workflowId`, and no workflow task exists. `closeissue` on an issue that is closed already: refused, the issue unchanged, so `CloseOne` answers OK.
- A held analysis (`StopItem("OcuDocket Analysis")` before the raise) reads `created` for the first seconds, then `running custom bp`, and stays there (60 s watched). Holding the item does not make the product fail it, so the way the spec names is used. Restarting the item lets it end `completed` about 15 s later.
- **`closeissue` while the analysis is `running custom bp` answers 500** (the product's own `CloseIssue` raises `<UNDEFINED>` on `statusCode`), and the issue stays open. A reconcile that closed such an issue failed on every run and stopped the whole reconcile. Decision: `Reconcile` closes an issue only when `Issues.Settled(issueUid)` is 1 (no analysis, or the latest ended `completed`, `failed` or `terminated`); an issue whose analysis is still running is left to a later reconcile, because step 1 runs again for every failed or withdrawn record.
- `WorkMgr` workers run `CloseOne` (the credential read and the port read work in a worker): `Issues.Close` closed the issue through `$SYSTEM.WorkMgr`, no fallback loop needed.
- `recordCreatedTime` reads `YYYY-MM-DD HH:MM:SS.mmm` (UTC), which `AnalysisStarted` cuts to the second and writes as `YYYY-MM-DDTHH:MM:SSZ`.
- SQL names for "nothing waiting": `EnsLib_Workflow.TaskResponse` column `TaskStatus_IsComplete`, and `OcuDocket_Product.Analysis` column `%IsCompleted` (the analysis item's own persistent table, empty after a run).
- The product's minute task did not touch an analysis whose status the test set to `failed`.

**Ledger inbox:**
- DW-175: tasks 4, 6, 8 and 12, and AC DW-175.
- DW-181: tasks 1, 2, 3, 6 and 10, and AC DW-181.

**Platform leads:** analyses are deleted before issues (the fixture); every issue-KPI description is 128 characters or fewer (the fixture's long KPI texts are 3.2's deliberate cut tests and stay); ERROR #20005 is retried in `BuildCubes`; `GetKpiValue` and SAM are not used.

**Footprint extensions (none contended):** `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh` (the tier3 cap, 22 to 29: tier 3 now takes 9.3 min on the Mac, so by 3.5's rule the slow case is 17.55 min and the cap is the greater of 35/24.5 times it and 10.5 min more, rounded up); `src/OcuDocket/Test/Flow/RecomputeTest.cls`, `Test/Tier3/Flow/ReconcileTest.cls`; `src/OcuDocket/Product/Issues.cls`; `src/OcuDocket/Test/Product/IssueKpiFixture.cls`, `Test/Flow/IssueKpiTest.cls`, `Test/Flow/ChangesTest.cls`, `Test/Tier3/Flow/WithdrawTest.cls`, `Test/Tier3/Flow/FailTest.cls`; `ci/tests/issue-calls.test.sh`.

## Verification

Export `TMPDIR` as the session scratchpad. Make folders only with `mktemp -d "$TMPDIR/ocd-e3-33.XXXXXX"`, and never remove them (Rule 22). Build each after-tree from the working tree:
1. a scratchpad `GIT_INDEX_FILE`, then `git add -A` and `git write-tree`;
2. `bash ci/release-tree.sh "$(mktemp -d "$TMPDIR/ocd-e3-33.XXXXXX")/e3tree" --ref <tree>`.

Each run gets its own uniquely named folder (DW-165). Make one stateful call per foreground tool call, with `timeout: 600000`, and send its output to a scratchpad log. A run the harness moves to the background is waited for, never restarted. A stack session runs one class: `Set ^UnitTestRoot="/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`.

**Commands:**
- (loop) Tier 1. Each must exit 0, and the diff must print nothing:
  - `bash ci/tests/issue-calls.test.sh`
  - `bash ci/tests/contract-step-one.test.sh`
  - `bash ci/static-checks.sh`
  - `python3 -I ci/signature.py print | diff - ci/seams.txt`
- (loop) Slot A: first `iris_server_info` (`server: "ocudocket-slot-a"`), which must report 2026.1 on port 1960. Then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of every new or changed class; each compiles clean. No test runs on slot A.
- (loop) Bring up the stack with `bash ci/stack.sh up --name s33 --from "$D" > "$TMPDIR/s33.log" 2>&1; echo rc=$?`. Then run one `ci/stack.sh session --name s33 SC` per class, in this order:
  1. `Flow.ChangesTest` (all pass, 1 more);
  2. `Flow.IssueKpiTest` (all pass, 3 more: the implement stage added `TestIssueOfPrefersAnIssueThatIsNotClosedAndTheReadsAnswerByUid`);
  3. `Tier3.Flow.WithdrawTest` (2/2);
  4. `Tier3.Flow.FailTest` (3/3);
  5. `Tier3.Flow.ReconcileTest` (6/6);
  6. `Flow.ReconcilerTest`, `Flow.RecomputeTest`, `Flow.ReconcileNothingDeclaredTest`, one per call (all pass);
  7. then `FailTest` and `WithdrawTest` again, in reverse order (all pass).

  After each class, `IsItemRunning("OcuDocket Reconciler")` is 1 and `IsItemRunning("OcuDocket Analysis")` is 1. Then `bash ci/stack.sh down --name s33`; `ci/stack.sh ls` lists no `s33`.
- (once) `bash ci/tier.sh 2 --from "$D2" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?`: PASS, with methods = the baseline + 3 (`IssueKpiTest`) + 1 (`ChangesTest`).
- (once) `bash ci/tier.sh 3 --from "$D3" > "$TMPDIR/tier3.log" 2>&1; echo rc=$?`: PASS, with tier 3 = the baseline + 5 methods (measured: 11 methods in 3 classes, 557 s; the cap is 29 now). Record its minutes. When they exceed Story 3.6's measured 2.7 by more than 5 minutes, work out the tier3 cap again by 3.6's rule and record it.
- (once) Install tier, each on its own unique tree, with `rc 0` and `FAIL 0`: `bash ci/install-tier.sh --tree "$D4" --down`, and `--changes --down` (`$D5`).
- (once) `bash ci/tests/python-unit.test.sh`, `bash ci/tests/layers.test.sh`, `bash ci/tests/clock.test.sh` and `bash ci/tests/steps.test.sh`: each passes.

**Shared surfaces:**
- the reconcile's order and its writes (`ReconcileTest`, `listed-install.test.sh`);
- `Issues.IssueOf`'s choice;
- `Changes.Handle`'s version rule for `KeepsWrites` commands (`ChangesTest`);
- `IssueKpiFixture` (adds `SetAnalysisStatus`; existing helpers unchanged);
- `issue-calls.test.sh` rule (b) and the new rule (e);
- the `OcuDocket Analysis` item, stopped and started by `FailTest`;
- the tier totals: tier 2 + 3 methods; tier 3 + 5.

Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; to be applied on a throwaway stack or tree copy, observed red, restored byte-identical, and recorded as `mutation: ... -> red: ...`):**
- Withdraw: `CloseIssues` moved after `BuildCubes` and `Raise` -> `WithdrawTest` (the resolution is `noLongerValid`); `CloseIssues` skipped -> `WithdrawTest` (the issue is still open).
- Not raised again: the guard of `RecordFailed`, or the closed-first order of `IssueOf`, removed -> `WithdrawTest` or `FailTest`.
- Fail: `Spent` always 0 -> `FailTest` (closed and failed); `ReadyWithin` 1000 -> `FailTest` (120 s); the second close removed -> `FailTest` (the issue is closed); `Elapsed` off by a day -> `IssueKpiTest` (`TestElapsedCountsWholeSeconds`).
- DW-175: `IssueOf` ordered by `%ID DESC` again -> `issue-calls.test.sh` rule (e).
- DW-181: `Handle` zeroes `changed` for every failed outcome -> `ChangesTest` (the new test).
- Who calls what: each new tier 1 mutant goes red as built.

**Recorded mutations (implement stage; each applied to the one class on a throwaway stack, observed red, the class loaded again from the working tree):**
- mutation: `CloseIssues` skipped in `Run` -> red: `WithdrawTest` TestTwoListedWarningsWithdrawnTogetherAreClosedFirstAndLeaveNothing (the resolution is `noLongerValid`).
- mutation: `CloseIssues` moved after the kinds' loop (after `BuildCubes` and `Raise`) -> red: the same test, the same assertion.
- mutation: `Spent` always 0 -> red: `FailTest` TestAWarningWhoseIssueIsClosedFailsAndIsNotRaisedAgain and TestAWarningWhoseAnalysisEndsFailedFailsAndIsNotListed.
- mutation: `ReadyWithin` 1000 -> red: `FailTest` TestAWarningNotReadyIn120SecondsFails (the +125 s record stays open).
- mutation: the second close (`CloseFailed` in `Run`) removed -> red: `FailTest` TestAWarningWhoseAnalysisEndsFailedFailsAndIsNotListed (the issue is closed).
- mutation: `Settled` always 1 -> red: `FailTest` TestAWarningNotReadyIn120SecondsFails (the +125 s reconcile fails on the product's refusal).
- mutation: `Elapsed` adds a day -> red: `IssueKpiTest` TestElapsedCountsWholeSeconds.
- mutation: the guard of `RecordFailed` removed -> red: `IssueKpiTest` TestRecordFailedWritesOnlyAnOpenRecord.
- mutation: `IssueOf` ordered by `%ID DESC` again -> red: `IssueKpiTest` TestIssueOfPrefersAnIssueThatIsNotClosedAndTheReadsAnswerByUid; and `issue-calls.test.sh` rule (e) as built.
- mutation: `IssueOf` ordered by `uid` only (the closed-first order removed) -> red: the same `IssueKpiTest` test.
- mutation: `Handle` zeroes `changed` for every failed outcome -> red: `ChangesTest` TestAFailedCommandThatKeepsItsWritesMovesTheStateVersion (after the change item was restarted to load it).
- mutation: `Overdue` compares with `>` instead of `>=` -> red: `IssueKpiTest` TestElapsedCountsWholeSeconds (120 seconds are overdue).
- mutation: `EndedBad` without `terminated` -> red: `IssueKpiTest` TestIssueOfPrefersAnIssueThatIsNotClosedAndTheReadsAnswerByUid.
- mutation: `Latest` ordered by `runSequence ASC` -> red: the same `IssueKpiTest` test.
- mutation: `Recompute.Apply` keeps no `changed` on a write error -> red: `RecomputeTest` TestAWriteErrorAfterAWriteStillQueuesTheReconcile (the version moved once; DW-181 for the recompute; the change item restarted to load it).
- `CloseIssues` skipped (above) turns red only `WithdrawTest` TestTwoListedWarnings...; in the returned-again test the product's own minute task closes the issue, so that test pins the 3.1 candidate match (a returned subject is not written again) and the product's no-raise-while-closed rule (E-45), not this story's code. Its mutation belongs to Story 3.1.

**QA stage (2026-12-04). Test files created or changed (QA):** `src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls` (helper `SqlIssue`), `src/OcuDocket/Test/Tier3/Flow/FailTest.cls` (3 new methods; the not-raised-again check counts the issue's own analyses), `src/OcuDocket/Test/Tier3/Flow/WithdrawTest.cls` (1 new method; the returned-again test asserts the resolution and counts the issue's own analyses), `src/OcuDocket/Test/Flow/ChangesTest.cls` (`TestARefusedCommandThatKeepsItsWritesMovesNothing`, mode `refuse` in `KeepsSource`). No product code changed. Tier 3 gains 4 methods (15 in 3 classes), tier 2 gains 1.

**QA mutations (each applied to one class on a throwaway stack, observed red, the class loaded again from the working tree; the repo files were never mutated, `git status --short` and `git diff --stat` are identical before and after):**
- mutation: `CandidateWriter.Held` reads only open and confirmed rows (a withdrawn row is invisible to the match, so a returned subject is created again) -> red: `WithdrawTest` TestAWithdrawnWarningReturnedAgainIsNotRaisedAgain ("again: the writer is given the subject again", the create is refused). This is the returned-again AC's own mutation.
- mutation: `CloseIssues` skipped -> red: all three `WithdrawTest` methods, among them TestAWithdrawnWarningReturnedAgainIsNotRaisedAgain (the issue is closed by the product's own `noLongerValid`; the test now asserts the resolution right after the withdrawing reconcile).
- mutation: `CloseOne` forgives no refusal -> red: `WithdrawTest` TestTwoListedWarningsWithdrawnTogetherAreClosedFirstAndLeaveNothing ("a refused close of an issue that is closed is no error"; row Already closed).
- mutation: `CloseIssues` does not look up an issue by `IssueOf` for a record with an empty `issueUid` -> red: `WithdrawTest` TestAWithdrawnWarningThatHoldsNoIssueUidHasItsIssueFoundAndClosed (DW-200).
- mutation: `StartAnalyses` calls `Analyze` for a spent issue -> red: `FailTest` TestAnIssueSpentBeforeItsAnalysisStartsIsRecordedNotAnalyzedAndFailsTheRecord (the product refuses the analysis of a closed issue, so the reconcile fails; DW-200).
- mutation: `Reconcile.KeepsWrites` 0 -> red: `FailTest` TestAReconcileThatFailsAfterItWroteKeepsTheWriteAndMovesTheStateVersion (Changed 0, the version did not move; DW-200, DW-181 for the real command).
- mutation: `IsFailing` without its listed and analysis-ended guards -> red: `FailTest` TestAListedWarningNeverFailsForItsAge (a listed open warning fails 300 s later).
- mutation: `Changes.Handle` keeps `changed` for a refused outcome of a `KeepsWrites` command -> red: `ChangesTest` TestARefusedCommandThatKeepsItsWritesMovesNothing (the change item restarted to load it).
- mutation: `issue-calls.test.sh` mutants for `Issues).Close(` outside `Reconcile.cls` and `ORDER BY %ID` in `Issues.cls` -> red as built (`issue_calls_fails=0`).

**Code review mutations (2026-12-04; each a scratch copy loaded into the reviewer's throwaway stack only, the one method run and observed red, the working-tree class loaded again; the repository files were never mutated):**
- mutation: `Reconciler.Pending` without its `Reconcile.CloseDue` line -> red: `FailTest` TestTheIssueOfAWarningFailedWhileItsAnalysisRanIsClosedOnceTheAnalysisEnds ("ended: the timer has the close of the issue pending"; DW-198).
- mutation: `CloseIssues` returns the error of `Issues.Close` again -> red: `FailTest` TestAReconcileThatFailsAfterItWroteKeepsTheWriteAndMovesTheStateVersion ("again: a close refused in step 1 stops nothing", the warning and the product's own close; DW-199).
- mutation: `Closing` reads `state = 'failed'` without `cause = 'product'` -> red: `FailTest` TestTheIssuesOfAnActionFailureAndOfAnIssueThatIsGoneAreLeftAlone (the timer has the close pending; the issue closed `manual`).
- mutation: `Closable` without its `status = ""` test -> red: the same test ("it tried no close the product refused").
- mutation: `Closing` reads `state = 'withdrawn'` only -> red: `FailTest` TestTheIssueOfAWarningFailedWhileItsAnalysisRanIsClosedOnceTheAnalysisEnds (nothing pending; the issue closed `noLongerValid` by the raise).
- mutation: `IsFailing` without `If record.listed '= "" Quit 0` alone -> red: `FailTest` TestAListedWarningNeverFailsForItsAge (the listed warning failed at +300 s).
- mutation: `Issues.Settled` without `Waiting` -> red: `IssueKpiTest` TestIssueOfPrefersAnIssueThatIsNotClosedAndTheReadsAnswerByUid ("and the product can close it (E-46)").
- mutation: `issue-calls.test.sh` mutants "another class closes one issue" (`Issues).CloseOne(` outside `Reconcile.cls`) and "the row ID breaks a tie" (`ORDER BY uid, %ID`) -> red as built (`issue_calls_fails=0`).

**Code review runs (2026-12-04, stack `cr33x` from the patched tree, one class per call, down afterwards):** `IssueKpiTest` 12/12, `FailTest` 8/8 (177 s), `ReconcilerTest` 6/6, `WithdrawTest` 3/3, `ReconcileTest` 6/6, then `FailTest` again after `WithdrawTest` and `ReconcileTest` (reverse order) 8/8, `ReconcileNothingDeclaredTest` 1/1, `RecomputeTest` 9/9; the reconciler and analysis items running afterwards. Tier 1: `issue-calls`, `contract-step-one`, `static-checks`, `clock`, `layers` rc 0; the seams diff is empty. Tier 3 (`ci/tier.sh 3` on its own stack, from a tree of the patched working tree): PASS, 3 classes, 17 methods and `listed-install.test.sh`, 468 s (7.8 min, `tier_seconds=462`). By Story 3.5's rule the slow case is 7.8 + 8.25 = 16.05 min and the cap the greater of 35/24.5 x 16.05 = 22.9 and 16.05 + 10.5 = 26.55, rounded up to 27; the cap of 29, worked out from the earlier 9.3 min, is the larger and stays.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The reconcile now closes the issue of every withdrawn record and of every record failed with cause `product` (in parallel, through `closeissue`, before the cube build), fails every open record whose issue is spent or whose analysis has not ended 120 s after it was created, and closes that record's issue. `IssueOf` chooses by status then uid (DW-175). `Command.KeepsWrites` moves the state version for a failed command that kept its writes; `Recompute` and `Reconcile` opt in (DW-181), and `Recompute.Apply` now reports `changed` for a write error after a write.

**Files changed.**
- `src/OcuDocket/Flow/{Command,Changes,Recompute,Reconcile,CandidateWriter}.cls`: `KeepsWrites`, the version rule, the reconcile's order and `Overdue`/`Elapsed`, `RecordFailed`.
- `src/OcuDocket/Product/Issues.cls`: `Close`, `CloseOne`, `StatusOf`, `Spent`, `Settled`, `AnalysisStarted`, `IssueOf`.
- `src/OcuDocket/Test/**`: `ChangesTest`, `IssueKpiTest`, `RecomputeTest`, `IssueKpiFixture` (`SetAnalysisStatus`, `AddIssue`, `AddAnalysis`, `RemoveIssues`), `ReconcileTest` helpers, new `WithdrawTest` (2) and `FailTest` (3).
- `ci/tests/issue-calls.test.sh`: rule (b) adds `Close`, new rule (e); `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh`: tier3 cap 29.

**Departures from the spec (recorded in Design Notes).** The product refuses `closeissue` while an analysis runs (500), so the Not-ready row's issue is closed by the reconcile after the analysis ended, not at +125 s (deferred item 1: nothing sends that reconcile). An open record whose issue is spent is not listed. A third `IssueKpiTest` method was added, so tier 2 is the baseline + 3 + 1.

**Review.** 4 layers, 24 findings: patches applied 8 (3 medium, 5 low, incl. the tier 3 cap), deferred 3 (1 medium, 1 low-unverified-medium, 1 low; see frontmatter), rejected 13 with their reasons in the triage log. No high finding. Follow-up review recommended: false (patched mediums: 3 — the recompute `changed` fix, `Overdue`, the analysis cases; each pinned by a recorded mutation). Note: the Recompute fix changed the expectation of `RecomputeTest.TestAWriteErrorAfterAWriteStillQueuesTheReconcile` (now Changed 1 and version +1); the lead may want the veto window on that DW-181 reading.

**Verification (all on the final tree).** Tier 1: `issue-calls`, `contract-step-one`, `static-checks`, `package-files`, `python-unit`, `layers`, `clock`, `steps` rc 0; the seams diff is empty. Slot A: every changed class compiles clean. Stack: `ChangesTest`, `IssueKpiTest`, `RecomputeTest`, `WithdrawTest`, `FailTest` pass, the reconciler and analysis items running after each. Tier 2: PASS, 45 classes, 380 methods. Tier 3: PASS, 11 methods in 3 classes, 557 s (cap raised to 29). Install tier `--down` and `--changes --down`: all checks passed, FAIL 0. Seven mutations observed red and restored (listed under Recorded mutations). Every stack I started is down.

**Residual risks.** The deferred items; the closed-issue wait described above; the tier 3 time is now 9.3 min.
