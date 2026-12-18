---
title: "Story 9.5: Keep reconciling decisions and jobs when an issue waits on its workflow or one kind fails"
type: 'bugfix'
created: '2026-12-05'
status: 'done'
baseline_revision: '702d1e2a3bf956fe0544089447c979a2d72a5761'
baseline_commit: '702d1e2a3bf956fe0544089447c979a2d72a5761'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/spec-9-2-declare-ocucandidate-the-plug-in-interface-for-decisions-and.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-3-retro-2026-12-05.md'
warnings: [oversized, multiple-goals]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Epic 3's reconciler has three gaps that become real with the first decision kind of step 2a. (1) DW-201: an open decision whose issue's analysis waits on its workflow task (status `workflow`) is never listed, because `Issues.AnalysisEnded` accepts only `completed`, so the 120 s rule fails it. (2) R-7: the timer's `Reconcile.CloseDue` queues a close only for an issue whose status is `open`, so a withdrawn decision whose issue moved to `workflow` while its analysis ran is never closed. (3) R-10: `Reconcile.Run` stops at the first `ReconcileKind` error, so one broken issue KPI stops listing and failing for every later kind.

**Approach:** One product read (`Issues`) treats an analysis waiting on its workflow task as ready to list (AD-7). The close-due check also accepts an issue in `workflow` whose latest analysis waits, and nothing else that is not `open`. `Run` reconciles every kind, logs each kind's error as a warning, still runs step 7, and answers the first kind's error. Each fix gets a tier 3 test on a throwaway stack, written red first.

## Boundaries & Constraints

**Always:**
- AD-7: `listedAt` is set once, when a decision's issue is first found waiting or a job's or warning's analysis has ended. One method in `OcuDocket.Product.Issues` reads that status. Only `OcuDocket.Flow.CandidateWriter` writes the head.
- AD-27: a candidate failed with the cause `product` stays failed.
- KeepsWrites stays 1. Writes made before an error stay, and the state version moves for them.
- Step 1 (the read in `Closing`) and step 2 (`BuildCubes`) errors still stop the run, as today.
- Only `Reconcile.cls` calls `Raise`, `Analyze` and `Close`, and only `Issues.cls` names the product's issue calls (`ci/tests/issue-calls.test.sh`).
- Tests run on a `ci/stack.sh` throwaway stack (AD-22, stack-only guard), never on the dev slot. A test deletes an issue's analyses before or with the issue (platform lead). Grants and the clock's test offset are restored on every path.
- `.claude/rules/iris-mcp-objectscript-pre-write.md` applies to every ObjectScript change.

**Never:**
- No work on the Epic 3 retro A-2 items R-1 and R-3 to R-6: a listed record whose issue later closes, an open record with no issue, a close the product keeps refusing, or step 7's refused close. Also not R-8, R-9, R-11, R-12, R-15 or R-19. Edit only `Run`, `Closing` (and the docs of `CloseDue`), `ListRecords` and `IsFailing` in `Reconcile.cls`, the `Issues` members named in Tasks, and doc comments in `Reconciler.cls`, so that a later merge of the A-2 story stays readable.
- No change to the install, `AfterInstall.WaitListed`, the shape, the contract, the spine or any contended path of common.md.
- No new product REST call, and no SQL write to the product's tables outside test fixtures.

## I/O & Edge-Case Matrix

The rows use `CandidateKpiFixture` (decision `zz-test-decision`, KPI `OcuZzTestDecision`) together with `IssueKpiFixture` (warning `zz-test-warning`, KPI `OcuZzTestWarning`). Issues are made by SQL (`ReconcileTest.SqlIssue`), so no analysis of the product runs. Both test KPIs are loaded, and `Subclasses.Loaded` orders them by class name, so `ZzDecisionKpi` comes before `ZzWarningKpi`.

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| DW-201: waiting decision listed | Open decision D holds issue I: status `workflow`, latest analysis `workflow`, created 200 s ago by the clock (test offset). No `listedAt`. | Reconcile `applied`, `Changed` 1. D's `listedAt` is an instant, D is `open`, and the version moves by 1. | none |
| DW-201: never failed afterward | The row above, then a reconcile at 300 s. | `applied`, `Changed` 0. D is still `open` and listed, and the version does not move. | none |
| R-7: waiting close is due | D is `withdrawn` and holds I (status `workflow`, analysis `workflow`). No open, unlisted record is anywhere. | `Reconcile.CloseDue()` = 1 and `Reconciler.Pending()` = 1. The same holds for D `failed` with the cause `product`. | none |
| R-7: not queued without end | As above, but I's status is `workflow action error`, then `workflow action triggered` (analysis `workflow`), then `workflow` with analysis `failed`. | `CloseDue()` = 0 and `Pending()` = 0 for each. | none |
| R-10 / AD-7 partial: error after a write | The decision listing's SELECT grant is revoked, so `kpiissues` fails for the decision kind. D is open, its issue `open` with analysis `completed`, recorded. Warning W1 has an issue `open` with analysis `completed`, recorded. Warning W2 has an issue `open` with analysis `failed`, recorded. | Outcome `failed`, `Changed` 1, version +1. W1 is listed. W2 is `failed` with the cause `product`, and step 7 closes its issue in this run (`closed`, not `noLongerValid`). D is not listed. The event log has an error (type 2) naming `zz-test-decision`. It has one warning (type 3) naming `zz-test-decision` and none naming `zz-test-warning`. | The kind's error is logged, and the run goes on. |
| R-10: every kind fails | Both cube listings' grants are revoked. W1 is as above. | Outcome `failed`, `Changed` 0, and the version does not move. The type 2 error names `zz-test-decision` (the first) and not `zz-test-warning`. There are two warnings, one naming each kind. | Grants restored in every path. |
| AD-7 partial: repeated after the error | After the error-after-write row, the grant is restored and the reconcile runs again. | `applied`, `Changed` 1, version +1. D is listed. W1's and W2's `lastUpdatedTime` are unchanged. | none |

</intent-contract>

## Code Map

- `src/OcuDocket/Product/Issues.cls` -- `Waiting` = `workflow` (analysis status, L18), `Open`/`Closed`/`ActionError` (issue statuses, L21-L27), `Spent` (L77), `Settled` (L87, already accepts `Waiting`), `AnalysisEnded` (L119, `completed` only: DW-201), `Latest` (L127, private). Product issue statuses: `open, workflow, workflow action triggered, workflow action success, workflow action error, closed` (`irislib/SC/Core/Data/Internal/Issue.cls`, `status` VALUELIST). The analysis status `workflow` is in `irislib/SC/Core/Data/Internal/IssueAnalysis.cls`.
- `src/OcuDocket/Flow/Reconcile.cls`:
  - `Run` (L42-L55) stops at the first `ReconcileKind` error (R-10); `ReconcileKind` (L131) works one kind.
  - `CloseDue` (L72) calls `Closing(...,1,...)`, whose open filter is L100 (R-7). `Closable` (L120) requires `Settled`. `CloseIssues` (L59) logs a refused close with `$$$LOGWARNING` (L64), which is the pattern to follow.
  - `ListRecords` (L170) and `IsFailing` (L203) call `AnalysisEnded` (DW-201).
  - The header (L3-L28) and the `CloseDue`/`Closing` docs state the behavior that changes.
- `src/OcuDocket/Flow/Reconciler.cls` -- the `Pending` doc (L11-L14) and the class doc (L1-L5) describe `CloseDue` as "the open issue". Docs only.
- `src/OcuDocket/Flow/Changes.cls` L39-L48:
  - A run's error whose `CodedError.CodeOf` maps to an HTTP status is a refusal, and its `changed` is dropped (L55).
  - Any other error goes to `$$$LOGERROR` with its text (type 2).
  - `Client` errors carry `OcuDocket coded error: internal` or `not-found` (`Product/Client.cls` L1-L4), so two kinds' raw errors read the same.
- `src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls`:
  - Helpers bound to `IssueKpiFixture`: `SqlIssue` (L131), `Row` (L176), `Issues`, `Analyses`. Also `ReconcileOutcome` (L63), `ErrorsLogged` (L191), `Version`, `IsInstant`.
  - `TestAProductErrorFailsTheReconcileAndRecordsNothing` (L335) is the revoke and grant pattern: `REVOKE SELECT ON <cube class>_Listing`, then `Cubes.GrantListing`. It asserts `ErrorsLogged(mark, "OcuDocket coded error") >= 1`.
- `src/OcuDocket/Test/Tier3/Flow/FailTest.cls` -- the clock-offset pattern (`Passed` L242, `^OcuDocket.Clock("testOffset")`), `AssertFailed` (asserts `Pending()` = 0), and the DW-200 test (L185: issue `workflow` with analysis `failed` and no task; the product refuses its close, so it must stay not due). L347 asserts that no warning containing `a later reconcile tries again` was logged.
- `src/OcuDocket/Test/Tier3/Flow/WithdrawTest.cls`, `CandidateIssueTest.cls` -- tier 3 class shape (`Ready`, `Guard`, fixture `Load`/`Reset`/`Unload`).
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`:
  - `Uid` `zz-test-decision__zz-test_20261211`, `Record` (L351), `Attach`/`Detach`.
  - `Load`/`Reset`/`Unload` come from `IssueKpiFixture` (L148-L214). `LoadHeads` sets the steps to `0 1 2a`.
  - `IssueKpiFixture.Attach` (L163) compiles the warning KPI into an already loaded fixture.
  - `AddIssue`/`AddAnalysis` use `..#Object`/`..#KpiName`, so calling them on `CandidateKpiFixture` targets `OcuCandidate`/`OcuZzTestDecision`. `SetIssueColumn` is private; set an issue's status by SQL in the test, or with a new public `SetIssueStatus`.
- `src/OcuDocket/Test/Flow/ReconcilerTest.cls` (tier 2) -- pins `Pending` for open and unlisted records, and the 5 s timer. Regression only.
- `ci/tests/issue-calls.test.sh` -- the static pin on who calls the issue calls.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls` -- `SqlIssue` and `Row` take an optional last argument `fixture` (default `OcuDocket.Test.Product.IssueKpiFixture`). The existing callers do not change (Rule 2).
- `src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls` -- NEW tier 3 class (STACK ONLY guard, as `CandidateIssueTest`):
  - `OnBeforeAllTests` runs `CandidateKpiFixture.Load()`, then `IssueKpiFixture.Attach()`.
  - Each test runs both fixtures' `Reset` before and after itself.
  - `OnAfterAllTests` runs `IssueKpiFixture.Detach()`, then `CandidateKpiFixture.Unload()`.
  - One test per matrix row, or rows grouped by fix. The clock offset is killed, and grants are restored with `Cubes.GrantListing`, in every path.
  - Write it before the source changes, run it red on the stack, and record the red.
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls` -- only if needed: a public `SetIssueStatus(issueUid, status)` over the private `SetIssueColumn`.
- `src/OcuDocket/Product/Issues.cls`:
  - Rename `AnalysisEnded` to `AnalysisReady`. It answers 1 when the latest analysis is `completed` (`Ended`) or `workflow` (`Waiting`). It is AD-7's one read for listing.
  - Add `Parameter InWorkflow = "workflow"` (the issue status of an issue whose workflow task waits).
  - Add `WaitsOnWorkflow(issueUid) As %Boolean`: the issue's status is `InWorkflow` and its latest analysis is `Waiting`. That is the waiting issue `closeissue` closes and cleans (E-46).
  - Update the class docs.
- `src/OcuDocket/Flow/Reconcile.cls`:
  - `ListRecords` and `IsFailing` call `AnalysisReady`.
  - `Closing` with `open` 1 keeps an issue whose status is `Open`, or for which `WaitsOnWorkflow` holds. Nothing else is kept.
  - `Run` calls `ReconcileKind` for every declaration. A kind's error goes to `$$$LOGWARNING` with text that names the kind and its error. It must not contain `a later reconcile tries again`.
  - `Run` keeps the first kind's error as `$$$ERROR($$$GeneralError, "The reconcile of the kind <kind> failed: " _ <its text without the "ERROR #n: " prefix>)`. Step 7 (`CloseFailed`) runs whatever the kinds answered. The run answers the first kind's error, else step 7's.
  - Update the header (steps 5 and 6, and the first-error paragraph) and the docs of `CloseDue` and `Closing`.
- `src/OcuDocket/Flow/Reconciler.cls` -- doc comments only: the close that is due includes an issue in `workflow` whose analysis waits.

**Acceptance Criteria:**
- Given an open `OcuCandidate` decision whose issue's analysis waits on its workflow task, when the reconcile runs at 200 s and again at 300 s, then the decision is listed once and never failed (DW-201; matrix rows 1-2; `CandidateReconcileTest`).
- Given a withdrawn decision whose issue is in `workflow` with a waiting analysis, when the timer checks `Reconciler.Pending()`, then a close is due. An issue in `workflow action error`, in `workflow action triggered`, or in `workflow` with a failed analysis is not due (R-7; rows 3-4).
- Given two loaded issue KPIs whose first fails in `ReconcileKind`, when the reconcile runs, then the second kind's records are listed and failed, and step 7 closes their issues. The run answers the first kind's error, the version moves for the write, and each kind's error is logged as a warning. A repeated reconcile completes the rest without writing a record twice (R-10, A-11; rows 5-7).
- Given the existing tier 3 classes (`ReconcileTest`, `FailTest`, `WithdrawTest`, `CandidateIssueTest`) and tier 2 `ReconcilerTest`, when they run on the same stack, then all pass unchanged. This includes the 120 s failure of an analysis that does not end, and the DW-200 case staying not due.
- Integration AC: consumer `Reconciler.Pending` (the 5 s timer of Story 3.6) reads `Reconcile.CloseDue` and queues the close of a waiting withdrawn decision (row 3). Consumer `Changes.Handle` turns the run's first error into a failed outcome with KeepsWrites (row 5).

**Review patches (a fresh implement pass; each needs a test written red first on a `ci/stack.sh` stack, a `mutation:` line in Verification, and no source change unless the test shows a defect):**
1. `CandidateReconcileTest` -- a test that a step 1 error still stops the run: a withdrawn warning with no recorded issue, the warning listing's SELECT grant revoked so the issue lookup in `Closing` fails. Expected: outcome `failed`, no kind reconciled (a decision record is not listed, no per-kind warning), grants restored on every path. Mutation: remove the `If $$$ISERR(sc) Quit sc` line in `Run` -> that test red.
2. `CandidateReconcileTest` -- a test that the run answers the first kind's error when step 7's close is also refused: the decision kind fails (listing revoked); warning W2 has an issue in status `workflow` with a `failed` analysis, recorded (the DW-200 shape: the product refuses its close), so step 6 fails W2 and step 7's close fails. Expected: `failed`, the run's error names `zz-test-decision`. Mutation: `Run` answering `closed` before `first` -> that test red.
3. Mutation lines only (apply, observe red, restore with `cp`, confirm `git status --short` unchanged): `WaitsOnWorkflow` without its analysis condition -> the not-due test red (the DW-200 shape); `WaitsOnWorkflow` without its status condition -> the not-due test red; and for row 7 a mutation of the finished code that rewrites a listed or failed record in the repeated run (name it, observe the `lastUpdatedTime` assertion red). If no such mutation turns the assertion red, say so in Verification and strengthen the assertion.

### Review Findings

Code review (stage `code-review`, 2026-12-05, full tier, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 12 entries after grouping (0 high, 2 medium, 10 low) from 25 rows; 8 patched in this pass, 4 closed terminal in the ledger, 7 rejected.

- [x] [Review][Patch] (medium; verification-gap+blind-hunter) No test has a kind that fails after an earlier kind wrote: every failing kind was the decision kind, which runs first, so `Set changed = 0` or `Set toClose = []` in `Run`'s kind-error branch left the suite green (AD-7 partial path, A-11). Added `TestTheWritesOfAnEarlierKindStayWhenALaterKindFails` (decision kind lists one decision and fails a second, the warning kind's listing is revoked); both mutations now red [src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls]
- [x] [Review][Patch] (low; verification-gap) `KindError`'s removal of the inner `ERROR #n: ` prefix was not pinned. The test now compares the run's error text after its one prefix exactly [src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls]
- [x] [Review][Patch] (low; acceptance-auditor+blind-hunter) The class header said step 7's error is also "a general error that names the kind"; it is returned as the client gave it. Header corrected [src/OcuDocket/Flow/Reconcile.cls:26-31]
- [x] [Review][Patch] (low; blind-hunter) The header's step 1 said the timer queues a left issue "once the analysis has ended"; it now names the open issue whose analysis ended and the issue that waits on its workflow task (CloseDue) [src/OcuDocket/Flow/Reconcile.cls:7-11]
- [x] [Review][Patch] (low; acceptance-auditor+blind-hunter) `ReconcileTest.SqlIssue`'s doc listed only ended analysis statuses; it now names `workflow` with no task behind it [src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls:127-130]
- [x] [Review][Patch] (low; blind-hunter) `CandidateReconcileTest`'s class doc said "three paths" and did not name the compiled `ZzBrokenKpi` among its stack effects. Rewritten [src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls:1-14]
- [x] [Review][Patch] (low; blind-hunter) `AnalysisReady`'s doc said a decision is listed when "its issue" is first found waiting, while it reads the analysis only (`WaitsOnWorkflow` reads both). The doc now says it reads the analysis only and that `Spent` reads the issue's status [src/OcuDocket/Product/Issues.cls:121-124]
- [x] [Review][Patch] (low; verification-gap) The repeat test's label "nor was the second" claimed more than its assertion can see; relabeled to what it checks (still failed, write time unchanged) [src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls]
- [x] [Review][Defer] (medium, theoretical; verification-gap+blind-hunter+edge-case-hunter) The R-7 due close of a `workflow` issue whose analysis waits repeats every 5 s if the product refuses it: the product refused `closeissue` on the SQL-made task-less shape (red-first run above), while E-46 measured a real waiting issue closed in 5.0 s [src/OcuDocket/Flow/Reconcile.cls:124] — deferred: DW-255 `wontfix-theoretical` (real only if a real waiting issue loses its task; the loop itself is R-5, Epic 3 A-2, out of scope per Design Notes 3)
- [x] [Review][Defer] (low; lead residual risk) No tier 3 test lists a decision through an analysis the product itself left waiting on a real workflow task [src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls] — deferred: DW-252 `wontfix-accepted`, reopen_if a real decision kind's tier 3 Approve run finds it failed or unlisted while its analysis reads `workflow`
- [x] [Review][Defer] (low; lead residual risk) A refused step 7 close is not logged when a kind also failed [src/OcuDocket/Flow/Reconcile.cls:61-62] — deferred: DW-253 `wontfix-accepted` (the Never list keeps step 7's refused close, R-6, for Epic 3 A-2; the next reconcile's step 1 logs a refused close)
- [x] [Review][Defer] (low; acceptance-auditor + lead residual risk) A kind that raises an exception instead of returning a status still stops every later kind and step 7 [src/OcuDocket/Flow/Reconcile.cls:54-60] — deferred: DW-254 `wontfix-theoretical` (`Client.Send`, `Records` and `CandidateWriter` return statuses; `Changes.Handle` keeps the writes on an exception)

Rejected:
- `low` (acceptance-auditor) `KindError` and the `FailRecords` doc line sit outside the methods the Never list names: Design Notes 13 records `KindError`; the doc line keeps `FailRecords` true after the `IsFailing` change; the A-2 work has no branch to merge against yet.
- `false` (acceptance-auditor) Tests pin event-log text against AD-22: AD-22's "sentence" is a product sentence served to people (AD-15); the event log is not one, and Tasks fixes the message's form.
- `low` (acceptance-auditor) No test drives a step 2 (`BuildCubes`) error: it shares the pinned `If $$$ISERR(sc) Quit sc` with step 1, and its own line is unchanged by this story.
- `reject: edits the spec` (acceptance-auditor, verification-gap, blind-hunter) Tasks' review patch 1 text and the tier run figures in Verification and Auto Run Result disagree: the fix edits the spec under review; Verification already records why the step 1 test uses `ZzBrokenKpi`.
- `low` (edge-case-hunter) Step 7's `not-found` with no kind error still makes the run a refusal: reachable only if an issue vanishes between `Closable` and the close; R-1 stays with Epic 3 A-2 and the Never list.
- `low` (edge-case-hunter) An issue in `workflow` whose analysis is `completed`, `terminated` or absent is not due: unchanged from before this story, any reconcile's step 1 closes it, and the product's answer for those shapes is unmeasured.
- `false` (edge-case-hunter) `KindError` called with an OK status returns an error: `Run` calls it only after `$$$ISERR(kindSC)`.

## Spec Change Log

## Review Triage Log

### 2026-12-05 - Review pass
- verdicts: 19 findings - high 0, medium 2, low 17, false 0, maybe-false 0
- findings:
  - `[low]` `reject` Blind: AnalysisReady has no kind check but docs speak of decisions - Design Notes 2 decides a kind-agnostic read (AD-19: jobs and warnings never wait); the AnalysisReady doc states it. Adding a kind parameter adds public surface for a case that cannot occur.
  - `[low]` `reject` Blind, Edge: step 7's error is dropped (not logged) when a kind failed - the spec says the run answers the first kind's error; an issue step 7 leaves is closed by a later reconcile's step 1 (Reconcile header), so nothing is lost. A log line would need its own test.
  - `[low]` `reject` Blind, Edge: KindError copies the CodedError text format by string surgery - pinned by `TestTheErrorOfAKindIsAGeneralErrorThatNamesTheKindAndCarriesNoCode` and the KindError mutation; it is the smallest fix of the Design Note 4 flaw, recorded in Design Notes 13.
  - `[low]` `reject` Blind, Edge: KindError strips only the first error code's prefix - kinds' errors come from the product client as single-code statuses; a multi-error status would only leave an extra prefix in a log text. Fix is more than a direct correction.
  - `[low]` `reject` Blind, Edge: Closing re-reads the status in WaitsOnWorkflow - one extra indexed read per withdrawn or failed record on a 5 s tick; the race between the two reads is harmless (the close is refused or accepted by the product).
  - `[low]` `reject` Blind: InWorkflow and Waiting hold the same string - the spec names both parameters; each names its own status (issue, analysis) and WaitsOnWorkflow's test pins the pair.
  - `[low]` `reject` Blind: spec's Auto Run Result still says ready-for-dev - rewritten at finalize.
  - `[low]` `reject` Blind: no test of a waiting decision whose workflow action then fails - Spent runs before the waiting check in ListRecords and IsFailing, and Spent's action-error branch is pinned by existing tier 3 classes.
  - `[low]` `reject` Edge: an exception thrown by ReconcileKind is not caught - unchanged behavior (the Command base owns the exception path); only a returned status is in scope.
  - `[low]` `reject` Edge: with the product unreachable every kind now waits its timeout and logs a warning - this is the lead's ruling (every kind is reconciled after an error); the number of loaded kinds is small.
  - `[low]` `reject` Edge: KindError and the FailRecords doc are outside the methods the spec names - a new adjacent method and a doc line; they do not touch the A-2 methods and a later merge stays a plain union.
  - `[low]` `reject` Intent: the type-2 count asserted is >= 1, not exactly 1 - the matrix says "has an error (type 2) naming the kind"; the count of others is pinned by the warning counts.
  - `[low]` `reject` Gap: IsFailing's AnalysisReady swap is an equivalent mutant - a ready record reaching IsFailing is already listed or spent; the change keeps the one read in the product class (AD-7).
  - `[low]` `reject` Gap: 300 s half of the waiting test does not exercise the new read - it pins that the listed decision is never failed; the 200 s half pins the read.
  - `[low]` `reject` Gap: the kind order (decision first) is assumed - a changed order turns the row tests red visibly; not vacuous.
  - `[low]` `reject` Gap: the negative log assertion alone is weak - it is paired with positive log assertions in the same methods.
  - `[low]` `reject` Intent: end-to-end real product path not exercised (SQL-made analysis) - Design Notes 11 measured the stand-in (140 s unchanged); the product's own waiting analysis needs a real workflow task, out of tier 3 reach in this story.
  - `[medium]` `patch` Gap: no test that a step 1 error still stops the run (`If $$$ISERR(sc) Quit sc` removable unseen) - patch: new test and mutation line (Tasks, review patch 1).
  - `[medium]` `patch` Gap: no test of kind-error against step 7's error precedence ("first kind's error, else step 7's"), and no mutation lines for the WaitsOnWorkflow analysis condition and the repeat's no-rewrite - patch: tests and mutation lines (Tasks, review patches 2 and 3).

## Design Notes

1. **Governing ADs:**
   - AD-6: one issue KPI per kind, and listing is `listedAt`.
   - AD-7: the reconciler's order, `listedAt` on "first found waiting" for a decision, the 120 s rule, the one status read in `OcuDocket.Product`, and E-46 (`closeissue` cleans a waiting issue).
   - AD-10: one command; the gate's outcome.
   - AD-19: a job's or warning's analysis has no workflow task.
   - AD-22: tier 3, stack only.
   - AD-27: failed with the cause `product`, and never raised again.
2. **Decided in-stage: one ready read for every kind.** `AnalysisReady` accepts `workflow` for jobs and warnings too. Their analyses never wait on a task (AD-19), so the outcome differs only for decisions, which is what AD-7 states. The rename keeps the name true. Its only callers are `ListRecords` and `IsFailing`.
3. **Decided in-stage: which non-open issue is due for a close.** The only addition is an issue in `workflow` whose latest analysis is `workflow`. That is the waiting issue `closeissue` closes in about 5 s (E-46). The other statuses (`workflow action triggered`, which the product refuses to close per the handoff, `workflow action error` and `workflow action success`) and the DW-200 shape (`workflow` with a failed analysis, measured refused) stay not due. So they are never queued without end. A waiting issue whose close the product still refuses would repeat every 5 s. That is R-5, owned by the Epic 3 A-2 fix story, not this one.
4. **Decided in-stage: the run's error.** The run's error names the first failing kind, so "the run answers the first error" is observable: two kinds' raw `Client` errors read the same, `OcuDocket coded error: internal`. The error is a general error, so the outcome is `failed` and never `refused`. Before, a `not-found` coded error from one kind would turn the whole reconcile into a refusal and drop the version move for the other kinds' writes (`Changes.cls` L42-L55). Its text keeps the kind's text, so `ReconcileTest`'s "OcuDocket coded error" assertion holds.
5. **Decided in-stage: step 7 after a kind error.** Records failed by later kinds have their issues closed in the same run (row 5), so a failed record leaves nothing waiting. A step 7 error is the run's error only when no kind failed.
6. **A-11 (AD-7 partial paths).** "Error after a write" is row 5, and "repeated" is row 7. A stopped install does not apply, because no install step changes. The install's `WaitListed` reads `listedAt`, which DW-201 now sets for a waiting decision.
7. **Ledger and retro inputs.** DW-201 is addressed (rows 1-2). Epic 3 R-7 (rows 3-4) and R-10 (rows 5-6) are addressed. Epic 1 A-13 (press deadline) is not in this story. DW-121 adds no browser or install case. The tier 3 run is measured, and `ci.yml` is raised only if tier 3 exceeds 75% of its 29-minute cap.
8. **Rule 2.** The new class follows `CandidateIssueTest` and `FailTest`, and reuses `ReconcileTest`'s helpers, which are extended with a `fixture` argument rather than copied. Two fixtures are loaded together, as `ShapeTest` does (Story 9.2 item 16). `WaitsOnWorkflow` reuses `StatusOf` and `Latest`.
9. **Integration.** Consumes: Story 9.2 (`OcuCandidate`, `CandidateKpiFixture`, `CandidateKpiDeclaration`), Story 3.2/3.3/3.6 (reconcile, `Pending`), Story 3.2 (`IssueKpiFixture`). Consumed-by: Epics 10 and 12-17, whose decisions and jobs are listed, withdrawn and failed through this reconcile (10.2's Approve check reads `listedAt`), and the Epic 3 A-2 fix story, which edits the same methods next.
10. **Footprint extensions (outside `contract/**`, `python/ocudocket/engine/**`), none contended:**
    - Epic 3's `src/OcuDocket/Flow/Reconcile.cls`, `Flow/Reconciler.cls` (docs) and `Product/Issues.cls`. 9.2 assigned them to this story.
    - `src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls`, the new `CandidateReconcileTest.cls`, and possibly `src/OcuDocket/Test/Product/IssueKpiFixture.cls`.
    - No spine change: AD-7 already states the behavior.
11. **Inference to measure on the stack.** The product's minute task is assumed to leave a SQL-made analysis in `workflow`, with no task behind it, unchanged for the length of a test. FailTest's DW-200 issue (`workflow` with `failed`) is the precedent. If the task changes it, keep the test's window short and record what was measured here.
12. **Measured (implement): item 11's assumption.** On the throwaway stack s95 (never the slot) a decision record with an issue made by SQL in the status `workflow`, holding one analysis of the status `workflow` (no task behind it), was read every 20 seconds for 140 seconds, which spans at least two ticks of the product's minute task. The issue stayed `workflow` and the analysis stayed `workflow`, and the count of analyses stayed 1. So a SQL-made waiting analysis holds for the length of a test, and the tests of this story need no short window. The clock's test offset (not the real clock) makes the analysis 200 s and 300 s old.
13. **Decided in-stage (implement).**
    - **The run's error carries no client code.** `Changes.Handle` reads `CodedError.CodeOf(sc)` from the status text. A kind's error from the product client reads `OcuDocket coded error: not-found` or `: internal`, and putting that text into the run's error unchanged would make a `not-found` of one kind a refusal of the whole run, which drops the state version's move for the writes of the other kinds (Epic 3 R-1's cause). `Reconcile.KindError` therefore writes the kind's text with the colon after `OcuDocket coded error` dropped (`OcuDocket coded error not-found`). The text still holds `OcuDocket coded error`, which `ReconcileTest` and `FailTest` count. `KindError` is a public class method so that `CandidateReconcileTest` can pin this with a `not-found` and an `internal` status; no kind of the stack raises a client `not-found` (a removed KPI answers `internal`).
    - **Test fixture.** `IssueKpiFixture.SetIssueStatus(issueUid, status)` is added (public, over the private `SetIssueColumn`), as the Tasks allow.
    - **Footprint extensions (Rule 11), none contended:** `src/OcuDocket/Flow/Reconcile.cls`, `Flow/Reconciler.cls` (docs), `Product/Issues.cls`, `Test/Product/IssueKpiFixture.cls`, `Test/Tier3/Flow/ReconcileTest.cls` and the new `Test/Tier3/Flow/CandidateReconcileTest.cls`.

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-9` with `export TMPDIR=<session scratchpad>`. Every call passes `timeout: 600000`, with one test class per call, and long runs log to `"$TMPDIR/<name>.log"` and print `rc=$?`.

Fresh tree: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-95-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"`.

Class call (S = stack, C = class): `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")\n' | bash ci/stack.sh session --name S SC`. Expected for each class: every method passes, and the count equals the class's `Test` methods.

**Commands:**
- (loop) `bash ci/static-checks.sh && bash ci/tests/issue-calls.test.sh && python3 -I ci/signature.py check` -- expected: PASS.
- (loop) Slot C compile only: `iris_server_info` (server `ocudocket-slot-c`, IRIS 2026.1), then `iris_doc_load`/`iris_doc_compile` (namespace `SC`) of each changed class -- expected: compiles clean. No test runs on the slot.
- (loop) `bash ci/stack.sh up --name s95 --from "$D" > "$TMPDIR/s95.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) On s95, one class per call: `OcuDocket.Test.Tier3.Flow.CandidateReconcileTest`, `OcuDocket.Test.Tier3.Flow.FailTest`, `OcuDocket.Test.Tier3.Flow.ReconcileTest`, `OcuDocket.Test.Tier3.Flow.WithdrawTest`, `OcuDocket.Test.Tier3.Flow.CandidateIssueTest`, `OcuDocket.Test.Flow.ReconcilerTest`, `OcuDocket.Test.Flow.ReconcileNothingDeclaredTest` -- expected: all pass.
- (loop) `bash ci/stack.sh down --name s95` -- expected: this session's stack is gone.
- (once) `bash ci/tier.sh 3 --from "$D" > "$TMPDIR/tier3.log" 2>&1; echo rc=$?` -- expected: rc=0. Record the seconds against the 1740 s cap (DW-121).
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then the same for `[n-z]*` -- expected: no RED line.

**Red first (Rule 19).** Run the new class before the source change and record its reds:
- `mutation: Issues.AnalysisReady as AnalysisEnded was (completed only) -> CandidateReconcileTest DW-201 rows red (record failed at 200 s)`
- `mutation: Closing open filter as it was (status open only) -> R-7 row red (CloseDue 0)`
- `mutation: Run stopping at the first kind error -> R-10 row 5 red (W1 not listed)`

Then record these mutations of the finished code:
- `Closing` also keeping `workflow action error` -> row 4 red.
- `Run` answering the last kind's error -> row 6 red.
- No per-kind warning -> rows 5 and 6 red.
- Step 7 skipped after a kind error -> row 5 red (W2's issue still open).

Restore with `cp` or `git checkout --`, then confirm that `git status --short` is unchanged.

**Shared surfaces:**
- `ReconcileTest.SqlIssue` and `Row` (used by `FailTest` and `WithdrawTest`): the new argument is optional.
- The event log's warning texts (`FailTest` counts `a later reconcile tries again`).
- The type 2 error text of a failed reconcile (`ReconcileTest`, `FailTest` count `OcuDocket coded error`).
- `Reconciler.Pending` (`ReconcilerTest`, `FailTest.AssertFailed`).
- The steps and loaded issue KPIs the two fixtures switch on.

Every test added or changed passes on a fresh environment, in either order.

**Red first (Rule 19), observed on the throwaway stack s95 with the new class `CandidateReconcileTest` written and the source unchanged (7 tests, all red; `TestTheErrorOfAKindIsAGeneralErrorThatNamesTheKindAndCarriesNoCode` was added after and is covered by the `KindError` mutation below):**
- mutation: `Issues.AnalysisReady` as `AnalysisEnded` was (completed only) -> red: `TestADecisionWhoseIssueWaitsOnItsWorkflowIsListedAndNeverFailedForItsAge` (200 s: the reconcile is not applied, the decision is not open and not listed: the record failed at 200 s and step 7's refused close failed the run).
- mutation: `Closing` open filter as it was (status open only) -> red: `TestTheCloseOfAWithdrawnDecisionWhoseIssueWaitsOnItsWorkflowIsDue`, `TestTheCloseOfAFailedDecisionWhoseIssueWaitsOnItsWorkflowIsDue` and the control step of `TestTheCloseOfAnIssueThatDoesNotWaitOnItsWorkflowIsNotDue` (`CloseDue` 0, `Pending` 0).
- mutation: `Run` stopping at the first kind error (the source as it was) -> red: `TestAKindThatFailsAfterAnotherKindWroteStopsNoOtherKind` (Changed 0, version not moved, W1 not listed, W2 not failed, W2's issue open, no warning naming the decision kind), `TestEveryKindThatFailsIsLoggedAndTheRunAnswersTheFirstError` (no warning for either kind, the error does not name the kind) and `TestARepeatedReconcileDoesTheRestAfterAKindFailed` (W1 and W2 written by the repeat).

**Mutations of the finished code (`Reconcile.cls` copied to the scratchpad, mutated, the stack reloaded with `ci/stack.sh reload`, `CandidateReconcileTest` run; restored by `cp`, compared equal, `git status --short` unchanged):**
- mutation: `Closing` also keeping `workflow action error` -> red: `TestTheCloseOfAnIssueThatDoesNotWaitOnItsWorkflowIsNotDue` (workflow action error: `CloseDue` and `Pending` are 1, not 0).
- mutation: `Run` answering the last kind's error (`first` always overwritten) -> red: `TestEveryKindThatFailsIsLoggedAndTheRunAnswersTheFirstError` (the error names the warning kind, not the decision kind).
- mutation: no per-kind warning (`$$$LOGWARNING` removed from `KindError`) -> red: `TestAKindThatFailsAfterAnotherKindWroteStopsNoOtherKind`, `TestEveryKindThatFailsIsLoggedAndTheRunAnswersTheFirstError` and `TestTheErrorOfAKindIsAGeneralErrorThatNamesTheKindAndCarriesNoCode`.
- mutation: step 7 skipped after a kind error -> red: `TestAKindThatFailsAfterAnotherKindWroteStopsNoOtherKind` (the second warning's issue is not closed in this run).
- mutation: `KindError` keeping the colon of `OcuDocket coded error: ` -> red: `TestTheErrorOfAKindIsAGeneralErrorThatNamesTheKindAndCarriesNoCode` (the run's error carries the code, for `not-found` and `internal`).

**Runs on s95 after the change (one class per call):** `CandidateReconcileTest` 8 of 8 (all pass; 10 of 10 after the review patches), `FailTest` 8 of 8, `ReconcileTest` 6 of 6, `WithdrawTest` 3 of 3, `CandidateIssueTest` 1 of 1, `Flow.ReconcilerTest` 6 of 6, `ReconcileNothingDeclaredTest` 1 of 1. `ci/static-checks.sh`, `ci/tests/issue-calls.test.sh` and `ci/signature.py check` (36 seams) pass; every `ci/tests/*.test.sh` sweep (`[a-m]*` and `[n-z]*`) has no RED line. Slot C was used for compiling only (`Reconcile.cls` was loaded with `allowStorageRegeneration` because the slot's older compile held a Storage block that the source file never has; the compiler regenerated it).

**Review patches (throwaway stack s95r, `CandidateReconcileTest` written after the finished code, so each new test is shown red by a mutation; one class per call, the stack reloaded with `ci/stack.sh reload` after each mutation, the file restored by `cp` from a scratchpad backup and compared with `shasum -c`, `git status --short` and `git diff --stat` unchanged):**
- New tests: `TestAnErrorInStepOneStopsTheRunBeforeAnyKind` and `TestTheRunAnswersTheFirstKindsErrorWhenTheCloseOfStepSevenIsRefused`. The step 1 test cannot use a revoked listing grant: `Closing` reads the records and `Issues.IssueOf` with `%ExecDirectNoPriv`, and no step before the kinds calls the product's `kpiissues`. So the test compiles a third issue KPI declaration (`OcuDocket.Test.Product.ZzBrokenKpi`, removed in `Restore` on every path) whose head object is the test class, with an `ObjectName` of a table that does not exist, so `Closing` cannot read that kind's records (SQLCODE -30).
- mutation: `Run` without the `If $$$ISERR(sc) Quit sc` after step 2 (the line before `Set toClose = []`) -> red: `TestAnErrorInStepOneStopsTheRunBeforeAnyKind` only (Changed 1 not 0, the state version moved, the decision and the first warning listed, the second warning failed, per-kind warnings logged, no error naming the missing table).
- mutation: `Run` answering `closed` before `first` (`$Select($$$ISERR(closed): closed, 1: first)`) -> red: `TestTheRunAnswersTheFirstKindsErrorWhenTheCloseOfStepSevenIsRefused` only ("the error of the run is the decision kind's").
- mutation: `Issues.WaitsOnWorkflow` without its analysis condition (`Quit 1` after the status check) -> red: `TestTheCloseOfAnIssueThatDoesNotWaitOnItsWorkflowIsNotDue` only (workflow with a failed analysis: `CloseDue` and `Pending` are 1, not 0; the DW-200 shape).
- mutation: `Issues.WaitsOnWorkflow` without its status condition (the `StatusOf` line removed) -> red: `TestTheCloseOfAnIssueThatDoesNotWaitOnItsWorkflowIsNotDue` only (workflow action error and workflow action triggered: `CloseDue` and `Pending` are 1, not 0).
- mutation: the repeated run rewriting a listed record (`ListRecords` without `listedAt IS NULL OR listedAt = ''` and `CandidateWriter.RecordListed` without its read-and-quit guard, so a listed record is written again) -> first not red for `TestARepeatedReconcileDoesTheRestAfterAKindFailed`: the whole test ran in 0.35 s, so the rewrite carried the same `listedAt` second and the product writes nothing for a value that is the same (its `lastUpdatedTime` stayed). The assertion was strengthened: the repeated reconcile now runs with the clock's test offset at 30 s (killed on every path), so a rewrite gets another instant, and it compares `listedAt` with `lastUpdatedTime` of the first warning, and the state with `lastUpdatedTime` of the second. With that, the same mutation is red: `TestARepeatedReconcileDoesTheRestAfterAKindFailed` ("the first warning was not written again"); `TestADecisionWhoseIssueWaitsOnItsWorkflowIsListedAndNeverFailedForItsAge` (300 s) is red too. A rewrite of the failed record (second warning) with the same values is invisible by design: the product writes nothing for it and no assertion can show it; the writer's open-state guard and `FailRecords`' open filter are what keep it.
- Run on s95r after the mutations were restored and the stack reloaded: `CandidateReconcileTest` 10 of 10 (all pass; 10 `Test` methods). The stack was taken down with `ci/stack.sh down --name s95r`.

**Measured tier runs (DW-121), from a fresh tree:** `ci/tier.sh 3` PASS, 5 classes, 26 methods, 1 script, 538 s against the cap of 29 minutes (1740 s; 31%). `ci/tier.sh 2` PASS, 49 classes, 433 methods, 5 scripts, 302 s against 20 minutes (1200 s; 25%). Both are under 75% of their caps, so `.github/workflows/ci.yml` is not edited.

**QA re-run (QA stage, throwaway stack qa95, one class per call, tree restored by `cp` and `shasum -c` after each mutation, `git status --short` unchanged, stack taken down):** `CandidateReconcileTest` 10 of 10, `ReconcileTest` 6 of 6, `FailTest` 8 of 8, `WithdrawTest` 3 of 3 pass on the finished code. Each mutation below was applied, the stack reloaded with `ci/stack.sh reload`, `CandidateReconcileTest` run, and the file restored.
- mutation (QA): `Issues.AnalysisReady` accepting only `completed` -> red: `TestADecisionWhoseIssueWaitsOnItsWorkflowIsListedAndNeverFailedForItsAge` (DW-201: 200 s not applied, not open, not listed; 300 s not open).
- mutation (QA): `Closing` without the `WaitsOnWorkflow` term -> red: `TestTheCloseOfAWithdrawnDecisionWhoseIssueWaitsOnItsWorkflowIsDue`, `TestTheCloseOfAFailedDecisionWhoseIssueWaitsOnItsWorkflowIsDue`, `TestTheCloseOfAnIssueThatDoesNotWaitOnItsWorkflowIsNotDue` (R-7: `CloseDue` and `Pending` 0).
- mutation (QA): `Closing` also keeping an issue in `workflow action error` -> red: `TestTheCloseOfAnIssueThatDoesNotWaitOnItsWorkflowIsNotDue` only (R-7, not queued without end).
- mutation (QA): `Run` loop stopping at the first kind's error -> red: `TestAKindThatFailsAfterAnotherKindWroteStopsNoOtherKind`, `TestARepeatedReconcileDoesTheRestAfterAKindFailed`, `TestEveryKindThatFailsIsLoggedAndTheRunAnswersTheFirstError`, `TestTheRunAnswersTheFirstKindsErrorWhenTheCloseOfStepSevenIsRefused` (R-10).
- mutation (QA): `KindError` without `$$$LOGWARNING` -> red: `TestAKindThatFailsAfterAnotherKindWroteStopsNoOtherKind`, `TestEveryKindThatFailsIsLoggedAndTheRunAnswersTheFirstError`, `TestTheErrorOfAKindIsAGeneralErrorThatNamesTheKindAndCarriesNoCode` (R-10, each kind's error is logged).
- QA gap review: every AC has a pinning test with a mutation line. No test file was added or changed in QA. Not covered, by decision: a step 7 error after a kind error is not logged (no AC requires it); a kind that throws instead of returning a status still stops the run (unchanged behavior); no real product-created waiting analysis (no deterministic way without a workflow task).

**Code review re-run (throwaway stack `ocd-epic-9-cr95` from the working tree, one class per call, mutated with `perl` in place, the stack reloaded with `ci/stack.sh reload`, the file restored by `cp` from a scratchpad backup and checked with `shasum -c`, `git status --short` and `git diff --stat` unchanged, the stack taken down):** `CandidateReconcileTest` 11 of 11 (11 `Test` methods) and `ReconcileTest` 6 of 6 pass on the reviewed code. Slot C was used for compiling only (`Reconcile.cls` again with `allowStorageRegeneration`). `ci/static-checks.sh`, `ci/signature.py check` and `ci/tests/issue-calls.test.sh` pass.
- mutation (CR): `Run` setting `changed` to 0 after a kind's error (`Set changed = 0` after `KindError`) -> red: `TestTheWritesOfAnEarlierKindStayWhenALaterKindFails` only (Changed 0, the state version not moved); the ten earlier tests stay green under it.
- mutation (CR): `Run` dropping the issues gathered before a kind's error (`Set toClose = []` after `KindError`) -> red: `TestTheWritesOfAnEarlierKindStayWhenALaterKindFails` only (the second decision's issue is not closed in this run).
- mutation (CR): `KindError` without its `ERROR #n: ` prefix strip (applied in the same reload as the `changed` mutation; they turn different tests red) -> red: `TestTheErrorOfAKindIsAGeneralErrorThatNamesTheKindAndCarriesNoCode` only (the run's error reads `... failed: ERROR #5001: OcuDocket coded error not-found`).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** DW-201: `Issues.AnalysisReady` (renamed from `AnalysisEnded`) lists a decision whose analysis waits on its workflow task, so the 120 s rule no longer fails it. R-7: `Closing` with `open` 1 also keeps an issue for which the new `Issues.WaitsOnWorkflow` holds, so a waiting withdrawn or product-failed decision's close is due. R-10: `Reconcile.Run` reconciles every kind, logs each kind's error as a warning naming the kind, runs step 7, and answers the first kind's error (else step 7's) as a general error. A new public helper `Reconcile.KindError` builds that error and drops the colon after `OcuDocket coded error`, so one kind's `not-found` cannot turn the whole run into a refusal (Design Notes 13).

**Files changed.**
- `src/OcuDocket/Product/Issues.cls`: `AnalysisReady`, `InWorkflow`, `WaitsOnWorkflow`.
- `src/OcuDocket/Flow/Reconcile.cls`: `Run`, `KindError`, `Closing`, `ListRecords`, `IsFailing`, docs.
- `src/OcuDocket/Flow/Reconciler.cls`: doc comment only.
- `src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls`: new, 10 tests.
- `src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls`: optional `fixture` argument on `SqlIssue` and `Row`.
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls`: public `SetIssueStatus`.
- Footprint extensions (none contended): the Epic 3 classes `Flow/Reconcile.cls`, `Flow/Reconciler.cls`, `Product/Issues.cls`, and the test files above.

**Review.** Four layers, 19 findings: 2 medium patched, 17 low rejected with reasons in the Review Triage Log. Patches: a test that a step 1 error still stops the run, a test that the run answers the first kind's error when step 7's close is refused, mutation lines for the `WaitsOnWorkflow` conditions, and a stronger repeat-run assertion (clock offset 30 s). No source change from the review. Follow-up review: not recommended (no high, 2 medium patched, test-only).

**Verification.** `ci/static-checks.sh`, `ci/tests/issue-calls.test.sh`, `ci/signature.py check`: PASS. All `ci/tests/*.test.sh`: no RED. Tier 3 from a fresh tree: rc=0, 5 classes, 28 methods, 473 s of the 1740 s cap (under 75%, so `ci.yml` is unchanged). Tier 2 ran green before the review patches (49 classes, 433 methods, 302 s); the patches changed only a tier 3 test class, so it was not re-run. Each class passed on a throwaway stack, one class per call. Slot C was used for compiling only.

**Residual risks.** A real product-created waiting analysis is not exercised (SQL-made stand-in, measured stable for 140 s, Design Notes 11/12). A step 7 error after a kind error is not logged (a later reconcile's step 1 retries the close). A kind that throws instead of returning a status still stops the run, as before.
