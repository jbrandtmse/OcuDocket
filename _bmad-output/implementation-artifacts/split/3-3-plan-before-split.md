---
title: "Story 3.3: Withdraw or fail a warning's issue cleanly, and serve it in the shared shape"
type: 'feature'
created: '2026-12-04'
status: 'ready-for-dev'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['multiple-goals', 'oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** The reconcile of Story 3.2 never closes an issue and never fails a record. A withdrawn warning keeps its open product issue. A warning whose issue the product closes, whose analysis ends `failed` or `terminated`, or whose analysis never ends stays open and unlisted for good (DW-175). A reconcile that fails after it wrote a `listedAt` does not move the state version (DW-181). And no class turns a head record into the warning part of the `humidity` contract, so Epic 7's Humidity area, the strip and a settled decision's copy have nothing to serve from.

**Approach:**
- The reconcile closes, first and in parallel through `closeissue`, the open issue of every withdrawn record, and of every record failed with the cause `product`.
- After listing, it fails every open record whose issue the product spent (closed, or a failed or terminated analysis), or whose analysis has not ended 120 s after it was created. It fails the record through the writer, with cause `product`, then closes that record's issue.
- `IssueOf` chooses an issue by its status, not its row ID.
- A command that keeps the writes made before an error moves the state version when it fails after a write a reader can see.
- One shape class, `OcuDocket.Flow.Shape`, turns a head record into the contract's `Warning`. All its text comes through the renderer. Its soft goods block comes from a provider that a later step adds as a new file.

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
- **The shape** (`OcuDocket.Flow.Shape`, AD-28). It is the one class that builds the warning part:
  - `ClassMethod WarningOf(objectName, row As %DynamicObject, context As OcuDocket.Core.Context = "") As %DynamicObject`.
  - `ClassMethod Warning(objectName, uid, context = "", Output warning) As %Status`. It reads the row by SQL. It refuses an object that is not one of `AfterInstall.HeadObjects()`, and a uid with no row (code `not-found`).
  - The result:
    - the head `uid`, `kind`, `subject`, `state`; `issueUid` and `listedAt` as JSON null when empty; `cause` only when the state is `failed`;
    - `title`: `Render("<kind>.warning.title", {hours, highest})`;
    - `facts`, in order:
      - `start`, with `at` = the record's `start`;
      - `length`, with the figure `{text: Formatter.Count(hours, Render("<kind>.length.hour"), Render("<kind>.length.hours")), value: hours}`;
      - `highest`, with the figure `{text: Formatter.Humidity(highest), value: highest}`.
      Each fact's `name` is `Render("<kind>.<fact>.name")`. Its `notes` are `[Render("<kind>.<fact>.note")]` when the catalog holds that key, else `[]`.
    - `source` and `dataTime`, as stored;
    - `assumption`: `Render("<kind>.warning.assumption")`.
  - The fact list for `OcuHumidPeriod` lives in the class (an `XData WarningFacts`, keyed by object name).
  - `softGoods` is present only when the record is not `failed` and the one loaded subclass of `OcuDocket.Flow.SoftGoods` answers an object from `Block(objectName, row, context)`. When none is loaded it is absent. Two loaded subclasses are an error that names both.
  - A failed record is shaped from its row as stored: state, cause, no soft goods. A warning has no rows.
- `OcuDocket.Text.Renderer` gains `Has(key) As %Boolean`, using the same catalog lookup as `Template`.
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
| Not ready in 120 s | the analysis is held, so it does not end; reconciles with the clock moved on by 100 s, then by 125 s | At +100 s the record stays open. At +125 s it is `failed`, cause `product`, and its issue is closed. | none |
| Already closed | a withdrawn record whose issue is already `closed` | The reconcile is applied and the issue is unchanged (its `lastUpdatedTime` unchanged). | none |
| Fail after a write (DW-181) | a command with `KeepsWrites` 1 that sets `changed` 1 and then returns an error | Outcome `failed`, `Changed` 1, version +1. A failed press with `KeepsWrites` 0 still moves nothing (the existing `ChangesTest`). | logged as today |
| Shape: open | an open test warning (`recorded-sample`, start, 12 hours, highest 93) | The `Warning` of the contract. `issueUid` and `listedAt` are null, and there is no `cause` and no `softGoods`. The title, names, note and assumption are equal to their renders, and the figures are `{"12 hours","12"}` and `{"93%","93"}`. It validates against `contract/humidity.json#/components/schemas/Warning`. | none |
| Shape: failed | a record that is `failed` with cause `product`, with a soft goods provider loaded | Its state and cause; its facts as stored; no `softGoods`. It validates. | none |
| Shape: soft goods | an open record, with one test provider loaded | `softGoods` is the provider's block, and it validates. With the provider removed, it is absent. | none |
| Shape: refused | an object that is no head object, or a uid with no row | An error status. For the uid, the code is `not-found`. | refused |

</intent-contract>

## Code Map

- `src/OcuDocket/Flow/Reconcile.cls` (96 lines):
  - `Run` L22-32, `ReconcileKind` L35-44, `StartAnalyses` L47-59 (the `AnalyzedNow` race guard L55, L64-68), `ListRecords` L71-81 and `Records` L84-94 (`{uid, issue}`).
  - The class doc L1-14 says that closing and failing are not part of it; that changes.
- `src/OcuDocket/Product/Issues.cls`:
  - `Root` L8, `Raise` L15, `Analyze` L21;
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
- Text:
  - `src/OcuDocket/Text/Renderer.cls`: `Render` L8, `Template` L53-62 (the lookup `Has` shares), and parameters with a clock time are refused (L73).
  - `src/OcuDocket/Text/Formatter.cls`: `Number` L29, `Count` L38, `Humidity` L74, `Figure` L101.
  - `src/OcuDocket/Ops/KpiDeclaration.cls` L206-239 is the nearest pattern for figures built from catalog text.
- `src/OcuDocket/Ops/OcuHumidPeriodObject.cls` L24-39 holds the attributes: the head, `cause`, `source`, `start`, `hours` (Integer), `highest` (Numeric), `dataTime`. `CandidateGroups` is `warnings` (L22).
- The contract:
  - `contract/humidity.json`: `Warning` L167-240 (required: `uid, kind, subject, state, issueUid, listedAt, title, facts, source, dataTime, assumption`; no additional properties; `source` is `weather-source` or `recorded-sample`), `Fact` L241-263 (`name`, `notes`, an optional `figure` or `at`) and `SoftGoods` L264-303.
  - `contract/common.json`: `Figure` L189-202 and `Instant` L203-207.
- `ci/contract.py`: `bundle_contract` L262, `validate_node` L363, `validate_answer` L466 and `main` L490-529. `ci/tests/contract.test.sh` is its tier 1 test.
- `ci/tests/contract-step-one.test.sh` L104-122 pins `Api/Humidity.cls` as not built. Leave it alone.
- `ci/tests/issue-calls.test.sh`, rules (a) to (d): rule (b) gains `Issues).Close(`. `ci/tests/kpi-one-reader.test.sh` is the pattern for a new source pin.
- `ci/tier2/step-one.test.sh` L36-37 is the `session` helper with `RES` lines, and L140 runs `contract.py validate`. `ci/tier.sh` runs every `ci/tier2/*.test.sh` and every `Test/**/*Test.cls`.
- Tests:
  - `src/OcuDocket/Test/Product/IssueKpiFixture.cls`:
    - `CatalogSource` L24-38 (prefix `zz-test-warning`);
    - `Load`/`Unload`/`Reset`, which pause the reconciler and delete in the safe order;
    - `Record(uid, kind, state)` L240, with source `zz-test`, which the contract refuses;
    - `Unlist` L188 and `SetIssueColumn` L209.
  - `src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls`:
    - the helpers `Reconcile()` L54, `Issues()` L66 and `Analyses(issueUid)` L79;
    - `LatestStatus` L106, `Version` L122, `IsInstant` L128, and the polling `PollEvery`;
    - `TestAnOpenWarningIsRaisedAnalyzedWithNoTaskAndListedOnce` L133, which waits for `completed` and lists the warning.
  - `src/OcuDocket/Test/Flow/ChangesTest.cls` `PressSource` L88-110 and `TestAFailedPressAnswersInternal...` L385-396. `src/OcuDocket/Test/Core/ClassFixture.cls` compiles a class at run time.
  - `src/OcuDocket/Product/Production.cls`: `StopItem` L116, `StartItem` L106 and `IsItemRunning` L152. `Ops/AnalysisItem.cls` `ItemName` is `OcuDocket Analysis`.
- Product, read-only (`irislib`):
  - `SC.Core.Data.Internal.Issue` `status` holds `open`, `workflow`, `workflow action triggered`, `workflow action success`, `workflow action error` or `closed`.
  - `SC.Core.Data.Internal.IssueAnalysis` `status` holds `created`, `in progress`, `running custom bp`, `awaiting sam run`, `running sam`, `completed`, `workflow`, `terminated` or `failed`. Its `recordCreatedTime` is `$ZDATETIME($ZTIMESTAMP,3,1,3)` (UTC), from `SC.Core.Data.TimeStampedData`.
  - `SC.Core.API.KPI.IssueApiImpl.CloseIssue`; `scbiAPI.spec` `closeissue/{issueId}`, whose body is optional.
  - `%SYSTEM.WorkMgr` `Queue`, and `%SYSTEM.AbstractWorkMgr` `Sync`.
  - `Ens.BusinessProcess` `%IsCompleted`; `EnsLib.Workflow.TaskResponse` `TaskStatus`.
- Spike evidence (outside the repo, read-only), `~/git/contests/contest-50/sco-test/spike-architecture-2026-11-29/spike-a/logs/`:
  - `50-T5-warning.log` L30-42: `closeissue` on an open warning issue with no task gives 200 in 0.004 s. The issue is then `closed` and the analysis stays `completed`.
  - `42-T4-cleanup.log` L1-2: `closeissue` on a closed issue gives 400 "already closed". L11 shows the product's own close as `noLongerValid`.
  - Addendum E-45 (no raise while the closed issue exists) and E-46.

## Tasks & Acceptance

**Execution:**
1. `src/OcuDocket/Flow/Command.cls`: add `Parameter KeepsWrites As BOOLEAN = 0;`. Its doc says that 1 means the command keeps the writes made before an error, so a failed run that changed what a reader sees still moves the state version (AD-14).
2. `src/OcuDocket/Flow/Changes.cls` `Handle`: apply the version rule of the Boundaries (DW-181). Update the class doc.
3. `src/OcuDocket/Flow/Recompute.cls` and `Reconcile.cls`: set `Parameter KeepsWrites = 1;`.
4. `src/OcuDocket/Product/Issues.cls`: add `Close`, `CloseOne`, `StatusOf`, `Spent` and `AnalysisStarted`. Make `IssueOf` choose by status (DW-175). The class doc names the reconcile as the only caller of `Raise`, `Analyze` and `Close`.
5. `src/OcuDocket/Flow/CandidateWriter.cls`: add `RecordFailed`. The class doc names it among the reconcile's write methods.
6. `src/OcuDocket/Flow/Reconcile.cls`:
   - `Run` in the five steps of the Boundaries;
   - private `CloseIssues` (collect, then one `Issues.Close`) and `FailRecords`;
   - `StartAnalyses` skips `Analyze` for a spent issue;
   - `Parameter ReadyWithin = 120;` and the public pure `Elapsed(from, to)`.
   - Rewrite the class doc as the contract it now keeps.
7. `src/OcuDocket/Text/Renderer.cls`: add `Has(key)`.
8. `src/OcuDocket/Flow/SoftGoods.cls` (new, abstract, extends `%RegisteredObject`, with no `Step`): `ClassMethod Block(objectName As %String, row As %DynamicObject, context As OcuDocket.Core.Context) As %DynamicObject` returns `""`. The doc says a step adds a subclass with its `Step`, and the subclass gives the contract's `SoftGoods`.
9. `src/OcuDocket/Flow/Shape.cls` (new): `WarningOf`, `Warning`, `XData WarningFacts`, as the Boundaries say. The doc names its catalog keys: `<kind>.warning.title` (params `hours` and `highest`), `.warning.assumption`, `.start.name`, `.length.name`, `.length.hour`, `.length.hours`, `.highest.name`, and the optional `<kind>.<fact>.note`. It also names its consumers.
10. `src/OcuDocket/Test/Product/IssueKpiFixture.cls`:
    - add the shape's keys to `CatalogSource`, with a note only for `highest`;
    - `Record` takes an optional `source` (default `zz-test`);
    - add `SetAnalysisStatus(issueUid, status)`: the latest analysis, by SQL; for tests only.
11. `src/OcuDocket/Test/Flow/ShapeTest.cls` (new, tier 2, stack only; it stops where no install has ended; `Load`/`Unload` of the fixture):
    - the tests:
      - `TestAnOpenWarningIsShapedFromItsRecordWithEveryTextFromTheCatalog`
      - `TestAListedWarningCarriesItsIssueAndListedAt`
      - `TestAFailedWarningIsServedAsItStoodWithItsCauseAndNoSoftGoods`
      - `TestSoftGoodsArePresentOnlyWhenAProviderGivesThem` (a provider compiled with `ClassFixture` at step `1`, then removed)
      - `TestANonHeadObjectAndAMissingRecordAreRefused`
    - `ClassMethod Samples() As %DynamicObject`: the shaped `open`, `listed`, `failed` and `softGoods` warnings. It sets up and removes its own records and provider.
12. `ci/contract.py`: add `validate-schema <contract-file> <schema-name> <json-file> [root]`, which validates a value against `#/components/schemas/<name>` of the bundled contract, reusing `bundle_contract` and `validate_node`. Output and exit code are as in `validate`. `ci/tests/contract.test.sh` gets one passing case and one refused case.
13. `ci/tier2/warning-shape.test.sh` (new, with a header like `step-one.test.sh`):
    - a session prints `RES samples <json>` from `ShapeTest.Samples()`;
    - each sample is validated with `validate-schema contract/humidity.json Warning`;
    - a control (the open sample without `assumption`) is refused;
    - it prints `warning_shape_fails=<n>` and exits non-zero when n > 0.
14. `ci/tests/issue-calls.test.sh`: rule (b) adds `Issues).Close(`, and a new rule (e) says `Product/Issues.cls` holds no `ORDER BY %ID` (DW-175). Each gets one mutant. `ci/tests/warning-shape.test.sh` (new, tier 1, modeled on `issue-calls.test.sh`): no file under `src/OcuDocket/` outside `Test/` and `Flow/Shape.cls` holds `"assumption"` or `"softGoods"`. One mutant goes red.
15. `src/OcuDocket/Test/Flow/IssueKpiTest.cls` (beside `TestTheWriterRecordsTheIssueAndListsARecordOnce`): add `TestRecordFailedWritesOnlyAnOpenRecord` (open gives failed with the cause and `written` 1; withdrawn is left alone with `written` 0) and `TestElapsedCountsWholeSeconds` (`Reconcile.Elapsed`, also across a day boundary).
16. `src/OcuDocket/Test/Flow/ChangesTest.cls`: add `TestAFailedCommandThatKeepsItsWritesMovesTheStateVersion`, with a new XData command that has `KeepsWrites` 1, sets `changed` 1 and returns an error. Assert that `Recompute` and `Reconcile` have `KeepsWrites` 1 (DW-181).
17. `src/OcuDocket/Test/Tier3/Flow/WithdrawTest.cls` (new, tier 3; `IssueKpiFixture`; reconciles through `Gate.Send`; it reuses `ReconcileTest`'s helpers by calling them, not by copying them):
    - `TestTwoListedWarningsWithdrawnTogetherAreClosedFirstAndLeaveNothing` (rows Withdraw two and Already closed);
    - `TestAWithdrawnWarningReturnedAgainIsNotRaisedAgain` (row Returned again).
18. `src/OcuDocket/Test/Tier3/Flow/FailTest.cls` (new, tier 3):
    - `TestAWarningWhoseIssueIsClosedFailsAndIsNotRaisedAgain` (the test closes the issue with `Issues.Close`, standing in for the product);
    - `TestAWarningWhoseAnalysisEndsFailedFailsAndIsNotListed` (DW-175; `SetAnalysisStatus` once the analysis is `completed`, before any listing reconcile);
    - `TestAWarningNotReadyIn120SecondsFails`:
      - hold the analysis with `Production.StopItem("OcuDocket Analysis")` before the raise;
      - run reconciles with `^OcuDocket.Clock("testOffset")` at 100, then at 125;
      - kill the offset, start the item again, and wait until the issue's analyses have ended, in a cleanup that always runs.
    - The integration row: `Reconciler.Pending()` is 0 after a failure.

**Acceptance Criteria:**
- **Withdraw.** Given two listed test warnings that the writer withdraws, when the next reconcile runs, then it calls `closeissue` for both before the cube build. Afterwards each issue is closed, with a resolution other than the product's own `noLongerValid`. No analysis is left unended, no workflow task exists for it, and no `OcuDocket Analysis` process is incomplete (`WithdrawTest`, tier 3).
- **Not raised again.** Given that withdrawn warning, when the writer is given its subject again and a reconcile follows, then no record is written and no new issue or analysis appears before a restore (`WithdrawTest`).
- **Fail.** Given an open test warning whose issue the product closed, whose analysis ended `failed`, or whose analysis has not ended 120 s (by `Clock.Now()`) after it was created, when the reconcile runs, then the record is `failed` with cause `product`, written by `CandidateWriter`. Its issue is closed, the version moves, the timer stops, and a later return and reconcile raise nothing (`FailTest`, tier 3).
- **DW-175.** Given an analysis that ends other than `completed`, when the reconcile runs, then the record fails instead of staying unlisted. `IssueOf` prefers a not-closed issue and has no `%ID` ordering (`FailTest`; `issue-calls.test.sh` rule (e)).
- **DW-181.** Given a failed command with `KeepsWrites` 1 that changed what a reader sees, when the change item ends it, then the version moves. A failed press without it moves nothing (`ChangesTest`).
- **The shape.** Given the test warning open, listed, failed, and with a test soft goods provider, when `Shape.WarningOf` shapes it, then:
  - each result validates against the contract's `Warning` (`ci/tier2/warning-shape.test.sh`);
  - the semantics of the Shape rows hold (`ShapeTest`);
  - no other source file builds the block (`ci/tests/warning-shape.test.sh`).
- **Who calls what.** Given the source tree, when `issue-calls.test.sh`, `warning-shape.test.sh`, `contract.test.sh` and `ci/static-checks.sh` run, then each passes and each new mutant goes red.

## Spec Change Log

## Review Triage Log

## Design Notes

**Governing ADs:**
- AD-7: the reconciler's order (close first, in parallel), the 120 s, failure with cause `product`, and the only caller of `closeissue`.
- AD-3: the reconciler's clock read.
- AD-8: documented calls only.
- AD-6, AD-27: raised once; the writer is the one writer; the states and the cause.
- AD-28: the one shape class and the optional soft goods block.
- AD-15: text through the renderer; clock times as `Instant` fields; figures as `{text, value}`.
- AD-14: the version moves after every command that changed what a reader sees (DW-181).
- AD-13: no row-ID dependence (DW-175).
- AD-19: a warning's analysis has no task.
- AD-22: the tiers.
- AD-1: product calls only in `Product`.

No AC contradicts an AD. **AD-13 reading:** "no code depends on a row ID or a creation time" is about keys and choosing among rows, and `IssueOf` now obeys it. Measuring AD-7's 120 s from the analysis's `recordCreatedTime` keys nothing. That time is when `runissueanalysis`, or the product's minute task, made the analysis, and the epic context names it as the count's start.

**Integration ACs (Rule 1/2):**
- `OcuDocket.Flow.Reconciler.Pending()` (3.6) reads the failed record as not pending, so the timer stops (`FailTest`).
- `AfterInstall.WaitListed` (3.0) stops with `FailedMessage` on a failed row, as already pinned.
- **Shape: no consumers in this story.** The first consumer will be Story 7.2 (the Humidity area's warning call). Then Story 10.4 (the strip), Story 10.2 (a settled decision's copy) and Story 9.2 (it extends the shape to the full item).

**Consumed-by:**
- Story 7.2: `Shape.Warning`/`WarningOf` for `storm-warning`. Its catalog supplies the shape's keys, and its line "Storm warning: high humidity for {n} hours, up to {value}%." becomes `<kind>.warning.title` with `{hours}` and `{highest}`. Withdrawal and failure apply to it unchanged.
- Story 9.2: extends `Shape` with `OcuCandidate`'s facts, options and rows. Epic 9 also closes, or not, the issue of a record failed with cause `action`.
- Story 10.4 (strip) and Story 10.2 (decision copy): call `Shape`.
- The step `soft-goods` story: adds a `Flow.SoftGoods` subclass as a new file, and edits no step 1 file (AD-28).

**Consumes:** 3.2 (`Reconcile`, `Issues`, `IssueKpiFixture`, `ReconcileTest` helpers); 3.6 (`Reconciler`, `PauseReconciler`); 3.1 (`CandidateWriter`, the never-written rule for withdrawn and failed); 2.3 and 2.4 (`OcuHumidPeriod`, `Warning`); 1.12 (`Changes`, `Command`); the Text skeleton.

**Extend, don't copy (Rule 2):**
- The new `Issues` reads are siblings of `AnalysisEnded`, and share `Count` and one status query.
- `CloseOne`'s refusal tolerance mirrors `Reconcile.AnalyzedNow`.
- `RecordFailed` follows `RecordListed`.
- `Renderer.Has` reuses `Template`'s lookup. `Shape` builds figures with `Formatter.Figure`, `Count` and `Humidity`, as `KpiDeclaration` does.
- `validate-schema` reuses `contract.py`'s bundle and validator.
- `warning-shape.test.sh` copies `issue-calls.test.sh`'s shape. The tier 2 script copies `step-one.test.sh`'s `session` helper. Each test script keeps its own helpers, as the existing ones do.

**Decided in-stage:**
- **A failed record's issue is closed too** (cause `product` only). AD-7 does not say so. The story's purpose is "nothing left waiting in the product", and a record failed for an analysis that is stuck or failed would otherwise leave it waiting. The close is reversible, and `closeissue` stays the reconciler's alone.
- **DW-181 decision: yes, it moves.** AD-14 moves the version after every command that changed what a reader sees. The opt-in `KeepsWrites` keeps the skeleton's pinned "a failed press moves nothing", because an action is all-or-nothing (AD-11). The recompute has the same root cause, so it opts in too.
- **The withdrawal in the tests is made by `CandidateWriter.Write`** with the result of a recompute that returned nothing for the kind. Planting a plug-in means restarting the change item (`RecomputeTest`), and Story 3.1 pins recompute → writer.
- **"Product closed" is simulated with `closeissue` from the test,** and "analysis failed" with an SQL status write on a `completed` analysis (test only). The minute task does not touch an ended analysis (inference; if it does, the test sets the status before the product's next minute, and records it).
- **"Nothing waiting"** means:
  - the issue is `closed`;
  - every analysis of the issue is `completed`, `terminated` or `failed`, and has an empty `workflowId`;
  - no `EnsLib_Workflow.TaskResponse` row with an incomplete `TaskStatus` exists for it;
  - no `Ens.BusinessProcess` of `OcuDocket Analysis` has `%IsCompleted` = 0.
  The implement stage confirms the SQL names.
- **The shape class sits in `Flow`** (Epic 3's footprint). The spine's Structural Seed gives "the class that turns a head record into the shape" to this seam without a package. Its catalog keys and the soft goods seam are the convention later kind stories fill. The lead may record this in the spine (Rule 20).
- **Parallel closes** use `$System.WorkMgr`. For a warning each close takes about 0.004 s (E-46), so the parallelism cannot be seen here. Two withdrawals in one reconcile are pinned by their result. Epic 9's waiting decisions, about 5 s each, are where the gain shows.
- **Two tier 3 classes**, each well inside one 10-minute call (the listing wait is at most 150 s).

**Measure first (implement stage, on the stack; record under this section):**
- What `closeissue` leaves on a listed test warning (expected from the spike: the issue `closed`, the analysis `completed`, no task), and its `resolutionType`.
- What a held analysis reads after `StopItem` (inference: `running custom bp`). If holding the item makes the product fail the analysis, hold it another way: run the +125 s reconcile right after the raising reconcile, which is measured at 6 to 58 s before `completed`. Record the way used.
- Whether `WorkMgr` workers can run `CloseOne` (the credential read and the `%SYS` port read; inference: yes). The fallback is a loop, recorded as a finding.

**Split (if the implement pass runs long):**
- 3.3: tasks 1-7, the `issue-calls.test.sh` half of task 14, and tasks 15-18 (withdraw, fail, DW-175, DW-181).
- A new story: tasks 8-13 and the `warning-shape.test.sh` half of task 14 (the shape, its seam and its validation).

**Ledger inbox:**
- DW-175: tasks 4, 6, 14 and 18, and AC DW-175.
- DW-181: tasks 1-3 and 16, and AC DW-181.

**Platform leads:**
- Analyses are deleted before issues (the fixture).
- Every description is 128 characters or fewer (the fixture's long KPI texts are 3.2's deliberate cut tests and stay; the shape keys are short).
- ERROR #20005 is retried in `BuildCubes`.
- `GetKpiValue` and SAM are not used.

**Footprint extensions (none contended):** `src/OcuDocket/Product/Issues.cls`; `src/OcuDocket/Text/Renderer.cls`; `src/OcuDocket/Test/` (`Product/IssueKpiFixture`, `Flow/ShapeTest`, `Flow/IssueKpiTest`, `Flow/ChangesTest`, `Tier3/Flow/WithdrawTest`, `Tier3/Flow/FailTest`); `ci/contract.py`; `ci/tests/contract.test.sh`, `issue-calls.test.sh` and `warning-shape.test.sh`; `ci/tier2/warning-shape.test.sh`.

## Verification

Export `TMPDIR` as the session scratchpad. Make folders only with `mktemp -d "$TMPDIR/ocd-e3-33.XXXXXX"`, and never remove them (Rule 22). Build each after-tree from the working tree:
1. a scratchpad `GIT_INDEX_FILE`, then `git add -A` and `git write-tree`;
2. `bash ci/release-tree.sh "$(mktemp -d "$TMPDIR/ocd-e3-33.XXXXXX")/e3tree" --ref <tree>`.

Each run gets its own uniquely named folder (DW-165). Make one stateful call per foreground tool call, with `timeout: 600000`, and send its output to a scratchpad log. A run the harness moves to the background is waited for, never restarted. A stack session runs one class: `Set ^UnitTestRoot="/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`.

**Commands:**
- (loop) Tier 1. Each must exit 0, and the diff must print nothing:
  - `bash ci/tests/issue-calls.test.sh`
  - `bash ci/tests/warning-shape.test.sh`
  - `bash ci/tests/contract.test.sh`
  - `bash ci/tests/contract-step-one.test.sh`
  - `bash ci/static-checks.sh`
  - `python3 -I ci/signature.py print | diff - ci/seams.txt`
  - `bash ci/tests/catalogs.test.sh`
  - `bash -n ci/tier2/warning-shape.test.sh`
- (loop) Slot A: first `iris_server_info` (`server: "ocudocket-slot-a"`), which must report 2026.1 on port 1960. Then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of every new or changed class; each compiles clean. No test runs on slot A.
- (loop) Bring up the stack with `bash ci/stack.sh up --name s33 --from "$D" > "$TMPDIR/s33.log" 2>&1; echo rc=$?`. Then run one `ci/stack.sh session --name s33 SC` per class, in this order:
  1. `Flow.ShapeTest` (5/5);
  2. `Flow.ChangesTest` (all pass);
  3. `Tier3.Flow.WithdrawTest` (2/2);
  4. `Tier3.Flow.FailTest` (3/3);
  5. `Tier3.Flow.ReconcileTest` (6/6);
  6. `Flow.IssueKpiTest` (all pass, 2 more), `Flow.ReconcilerTest`, `Flow.RecomputeTest`, `Flow.ReconcileNothingDeclaredTest` (all pass);
  7. then `FailTest`, `WithdrawTest` and `ShapeTest` again, in reverse order (all pass).

  After each class, `IsItemRunning("OcuDocket Reconciler")` is 1 and `IsItemRunning("OcuDocket Analysis")` is 1.
- (loop) Run the script as `ci/tier.sh` runs it: `(cd "$D" && OCD_STACK_LANE=<lane> OCD_TIER_STACK=s33 OCD_TIER_URL=<url> OCD_TIER_ROOT="$D" bash ci/tier2/warning-shape.test.sh) > "$TMPDIR/shape.log" 2>&1; echo rc=$?`. It must give rc 0 and `warning_shape_fails=0`. Then `bash ci/stack.sh down --name s33`; `ci/stack.sh ls` lists no `s33`.
- (once) `bash ci/tier.sh 2 --from "$D2" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?`: PASS, with methods = the baseline + 5 (`ShapeTest`) + 2 (`IssueKpiTest`) + 1 (`ChangesTest`), plus the new script.
- (once) `bash ci/tier.sh 3 --from "$D3" > "$TMPDIR/tier3.log" 2>&1; echo rc=$?`: PASS, with tier 3 = the baseline + 5 methods. Record its minutes. When they exceed Story 3.6's measured 2.7 by more than 5 minutes, work out the tier3 cap again by 3.6's rule and record it.
- (once) Install tier, each on its own unique tree, with `rc 0` and `FAIL 0`: `bash ci/install-tier.sh --tree "$D4" --down`, and `--changes --down` (`$D5`).
- (once) `bash ci/tests/python-unit.test.sh`, `bash ci/tests/layers.test.sh`, `bash ci/tests/clock.test.sh` and `bash ci/tests/steps.test.sh`: each passes.

**Shared surfaces:**
- the reconcile's order and its writes (`ReconcileTest`, `listed-install.test.sh`);
- `Issues.IssueOf`'s choice;
- `Changes.Handle`'s version rule for `KeepsWrites` commands (`ChangesTest`);
- `IssueKpiFixture`'s catalog keys and `Record` signature;
- `issue-calls.test.sh` rule (b);
- the `OcuDocket Analysis` item, stopped and started by `FailTest`;
- the tier totals: tier 2 + 8 methods + 1 script; tier 3 + 5.

Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; to be applied on a throwaway stack or tree copy, observed red, restored byte-identical, and recorded as `mutation: ... -> red: ...`):**
- Withdraw:
  - `CloseIssues` moved after `BuildCubes` and `Raise` -> `WithdrawTest` (the resolution is `noLongerValid`);
  - `CloseIssues` skipped -> `WithdrawTest` (the issue is still open).
- Not raised again: the guard of `RecordFailed`, or the closed-first order of `IssueOf`, removed -> `WithdrawTest` or `FailTest`.
- Fail:
  - `Spent` always 0 -> `FailTest` (closed and failed);
  - `ReadyWithin` 1000 -> `FailTest` (120 s);
  - the second close removed -> `FailTest` (the issue is closed);
  - `Elapsed` off by a day -> `IssueKpiTest` (`TestElapsedCountsWholeSeconds`).
- DW-181: `Handle` zeroes `changed` for every failed outcome -> `ChangesTest` (the new test).
- Shape:
  - `assumption` dropped -> `warning-shape.test.sh` (tier 2) red;
  - `listedAt` written as `""` -> `ShapeTest` and the script;
  - soft goods kept for a failed record -> `ShapeTest`.
- Who calls what: each new tier 1 mutant goes red as built.

## Auto Run Result

Status: ready-for-dev
Blocking condition: none
