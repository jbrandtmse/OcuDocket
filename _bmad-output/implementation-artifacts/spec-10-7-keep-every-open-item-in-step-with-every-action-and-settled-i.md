---
title: 'Story 10.7: Keep every open item in step with every action, and settled items settled (part 1: the recompute, the reconcile and its bound)'
type: 'feature'
created: '2026-12-07'
status: 'done'
baseline_revision: 'e7cfc2a03e8aebac40c423123b6d179197c618aa'
baseline_commit: 'e7cfc2a03e8aebac40c423123b6d179197c618aa'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-3 L138-147, AD-6 L173-183, AD-7 L185-195, AD-10 L242-254, AD-22 L426-444, AD-27 L492-506, Conventions row "Step 2a calls and the press deadline" L547 only)'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-10-6-confirm-a-job-through-the-change-item.md (Verification only: the stack, class-call and fresh-tree recipes this spec reuses)'
warnings: [oversized, multiple-goals]
deferred:
  - summary: >-
      A kind that alone uses the whole budget starves the kinds after it, because each run walks the declarations in the same order.
    evidence: |-
      Run skips every kind from the first one reached after Spent answers 1, and the next reconcile starts at the first kind again.
      Not measured: no kind alone took more than 1 s on a healthy product (E-144), so this needs a slow kind to appear.
    location: >-
      src/OcuDocket/Flow/Reconcile.cls Run
    severity: medium (unverified)
  - summary: >-
      Records the budget left without an analysis keep ageing toward ReadyWithin, and FailRecords still runs for the kind.
    evidence: |-
      After StartAnalyses quits on a spent budget, ReconcileKind goes on to FailRecords, and IsFailing fails a record with no
      analysis once ReadyWithin (120 s) has passed since it was created. Under a slow product with a large backlog a record not
      reached could be failed with cause product. Settled by a run over a backlog older than 120 s with a spent budget.
    location: >-
      src/OcuDocket/Flow/Reconcile.cls ReconcileKind, IsFailing
    severity: medium (unverified)
---

# Story 10.7: Keep every open item in step with every action, and settled items settled (part 1)

<intent-contract>

## Intent

**Problem:** Nothing pins that an applied Approve or Confirm moves the figures of every *other* open decision and job, or that one action ending two candidates leaves nothing of either in the product: the test plug-ins' figures are constant and no two candidates share a row. The reconcile still lets one kind's exception stop every later kind and step 7 (DW-217, DW-254 residual), and any one kind's step 1 error stops every kind. It has no time bound, so a hung product costs kinds × 30 s on the one-job change item and presses queued behind it answer `no-outcome` (Epic 9 A-4, F-6). A kind that keeps failing logs a warning and an event-log error every 5 s tick (F-5).

**Approach:** Give the test plug-ins `zz-follow*` subjects whose amount follows rows the presses change, and `zz-shared*` decision subjects whose condition rests on one row an Approve deletes. Pin AC 1 over real HTTP in `ci/tier3/approve.test.sh` and `confirm.test.sh`, and AC 2 in `ApproveFlowTest`, which feeds addendum row E-144. In `Flow/Reconcile.cls`, catch errors per kind in step 1 and in steps 3 to 6. Leave the kinds not yet started to the next reconcile once a time budget is spent. Write a kind's warning at most once per 10 minutes while it keeps failing. This spec plans part 1 of a proposed split; see Design Notes "For classification".

## Boundaries & Constraints

**Always:**
- **One recompute per command.** Approve and Confirm keep their one `Action.RecomputeAfter` call. AC 1 is proven on the served figures, not by counting calls.
- **Errors per kind (DW-217).**
  - An error of one kind, returned or thrown, in step 1 or in steps 3 to 6 never stops another kind or step 7. That kind's error is a kind error, under the `KindError` text as today. The issues found for the other kinds are still closed.
  - A step 2 (cube build) error still stops the run, because every kind's raise needs the cubes.
  - At most one warning names a kind in one run.
- **Time budget.** `Parameter Budget = 8` (seconds), counted in whole seconds from `Core.Clock.Now()` as `Press.TimeLeft` counts.
  - Once the budget has passed since the run started, the run starts no further kind's steps 3 to 6 and no further `Issues.Analyze`.
  - What it leaves is no error and no warning. The reconciler's timer queues the next reconcile (records still waiting, `CloseDue`).
  - Steps 1, 2 and 7 always run.
- **Warning rate.** A kind's warning, and the run answering that kind's error, happen when the kind fails for the first time, and then at most once every `WarnEvery` = 600 seconds while it keeps failing.
  - A run in which the kind's steps succeed forgets it.
  - A suppressed repeat answers OK, so `Changes.Handle` logs no error for it. The writes stay, and the version moves as today.
  - The memory is the change item job's private global (the `Reconciler` schedule's pattern). It is emptied when the change item starts.
  - `KindError` stays a pure text-and-warning method. The rate decision is a separate pure rule.
- **Test-only plug-ins.**
  - `zz-follow*` and `zz-shared*` are test-only subjects in `CandidateKpiFixture`'s plug-in sources.
  - Every existing subject (`all`, `zz-tNN`, `zz-gone*`, `zz-break*`, `zz-noamount*`) detects and plans exactly as today.
- **Tier 3 setup.**
  - Tier 3 checks run only on `ci/stack.sh` stacks, never on slot B (load and compile only).
  - The tier 3 setup runs `LoadHeads` before a step 1 recompute.
  - Analyses are deleted before or with their issue.
- **DW-121.** The tier 3 `timeout-minutes` in `.github/workflows/ci.yml` goes up with a new named term, and `ci/tests/package-files.test.sh`'s pins stay in step.

**Never:**
- **Contended paths.** Do not edit `Flow/Feed.cls`, `web/**` (`web/src/**/decision*/**` and `web/src/**/strip/**` are contended), `Api/Feeds*`, `Api/Humidity*`, `demo/**`, `data/**sample*` or `contract/**`.
- **No new SQL.** Add no `%ExecDirectNoPriv` or `&sql` read, so `test_lots_source.py` stays unchanged.
- **Product calls.** Change no product call's path or timeout (`Client.Timeout` stays 30). Add no product call.
- **Not in this part.** Do not touch the AC 3, AC 4, DW-363, DW-419, DW-429, DW-430 or DW-431 work (the siblings').
- **Stored data.** Add no persisted global or table for the reconcile's memory.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| AC 1: Approve keeps others in step | Staged: decisions incl. `zz-follow1`, job `zz-follow1`. Rows `zz-test-pol-1`, `zz-test-lot-1`, `-2` present. HTTP Approve `cancel` of `zz-test-decision__all`. | 200 applied with `stateVersion` V. Then `GET /v1/decisions/zz-test-decision__zz-follow1` and `GET /v1/strip` validate against the contract and carry envelope `stateVersion` V. The follower decision's and job's `amount.value` are the new figures (one row fewer). | — |
| AC 1: Confirm keeps others in step | The same followers. HTTP Confirm of `zz-test-job__zz-test_all` (its plan deletes `zz-test-lot-1`, `-2`). | 200 applied with V. The follower decision and job read at V with the new figures (two rows fewer). | — |
| AC 2: two withdrawals in one reconcile | Listed decisions `all`, `zz-shared1`, `zz-shared2`, the two shared ones waiting on their tasks. Approve `cancel` of `all` deletes `zz-test-pol-1`. | The Approve's recompute withdraws both shared records. The queued reconcile closes both issues through `closeissue`: status `closed`, resolution not `noLongerValid`. No analysis unended or in workflow, no incomplete workflow task, no `OcuDocket_Product.Analysis` waiting. The time from the press to both closed is recorded (E-144). | — |
| DW-217: a kind throws | A test-only issue KPI declaration whose steps raise an exception (e.g. its `KpiNameOf` throws), loaded beside the test decision and warning kinds | The other kinds are reconciled (listed) and step 7 runs. One warning names the throwing kind. The run answers its kind error (outcome failed, `Changed` as written). | Warning, then one event-log error |
| DW-217: a kind's step 1 fails | `ZzBrokenKpi` (missing head table), the test as it stands inverted | The decision and the warnings are listed. One warning names the broken kind, and the run answers its kind error. | As above |
| A-4: budget spent | A test command extending `Reconcile` with `Budget = 0`, sent through the gate, with waiting records of two kinds | Steps 1, 2 and 7 run, and no kind is started. Outcome applied, no warning, nothing listed. The next plain reconcile lists them. | — |
| F-5: repeated kind failure | The same kind fails in two runs within 600 s, in one change item job | The first run warns and answers the error. The second writes no warning and answers OK. A run in which the kind succeeds, or 600 s later, warns again. | — |
| AD-7 partial: error after a write | A kind fails after an earlier kind wrote | The earlier writes stay and the version moves (`KeepsWrites`), as `TestTheWritesOfAnEarlierKindStayWhenALaterKindFails` pins | — |
| AD-7 partial: stopped or repeated install | The install's reconcile (InstallOrder 2) leaves kinds past the budget | The install's wait still completes, because the timer queues reconciles while a record waits. A repeated install sends a reconcile that changes nothing already listed. | — |
| F-6: a press behind a reconcile | A healthy product | The reconcile ends within about `Budget` plus one kind's calls, so a queued Approve (about 6 s) answers within 45 s | `no-outcome` stays the answer past 45 s |

</intent-contract>

## Code Map

- `src/OcuDocket/Flow/Reconcile.cls`:
  - Header L3-41 states the step 1/2 stop and the error rules; it must be restated.
  - `Run` L56-80 (no Try per kind; `first` error); `KindError` L85-94 (logs and returns).
  - `CloseIssues` L98 and `Closing` L173-191 (`While $$$ISOK(sc)` over declarations stops at the first kind).
  - `CloseDue` L121 (the timer's reader of `Closing`).
  - `ReconcileKind` L230-240 and `StartAnalyses` L244-257 (the `Issues.Analyze` call L251).
  - `CloseFailed` L206; `Elapsed` L329 (whole seconds between two `Clock.Now()` instants, reuse it); `Records` L338 (the one SQL read, unchanged).
- `src/OcuDocket/Flow/Reconciler.cls` L101-126 -- the pattern for the memory: `OnInit` kills `^||OcuDocketReconciler`, and the schedule (`Next`, `Hold`) is pure and pinned in `ReconcileRulesTest`.
- `src/OcuDocket/Flow/Changes.cls` -- `Handle` L34-76:
  - an uncoded error from `Run` is outcome failed with one `$$$LOGERROR` (L55-57), and an exception is caught L61-63;
  - it has no `OnInit` yet.
- `src/OcuDocket/Product/Issues.cls` -- which calls throw and which make HTTP calls:
  - `StatusOf` L94, `Held` L106, `Spent` L143, `Settled` L153, `AnalysisStarted` L161, `AnalysisReady` L189 and `WaitsOnWorkflow` L198 throw on an unreadable table (`RaiseIfUnreadable` L136);
  - `IssueOf` L171 returns a status;
  - the HTTP calls are `Raise` L49, `Analyze` L55 and `Close` L70.
- `src/OcuDocket/Product/Client.cls` L12 -- `Timeout` 30 per HTTP call, and `Send` never throws. `src/OcuDocket/Flow/Press.cls` L13 has `Deadline` 45, and `TimeLeft` L83.
- `src/OcuDocket/Core/Clock.cls` `Now()`, with `^OcuDocket.Clock("testOffset")` for tests. `ci/clock.py` forbids every other clock read under `src/`.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`:
  - `XData DecisionPlugin` L362-395 (detect L374; `cancel` deletes `zz-test-pol-1`) and `XData JobPlugin` L404-440 (the `line()` helper, the `zz-gone` rule L420);
  - `MakeRows` L445 and `MakeJobRows` L484;
  - `Plant(subjects)` L627 passes `subjects` to the decision only, and `PlantJob(subjects)` L637.
- `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls` -- `Stage(count)` L257, `Facts` L303, `Unstage` L323, `Raise` L159, `Guard`, and the tests L344-420.
- `src/OcuDocket/Test/Tier3/Flow/ConfirmFlowTest.cls` -- `Stage()` L254, `Facts` L284 and `Unstage` L302. The withdrawn-job check L372-395 (`DecisionFlowTest.Analyses`, `IncompleteTasks`) is the "nothing waiting" pattern for candidates.
- `src/OcuDocket/Test/Tier3/Flow/WithdrawTest.cls` L96-140 -- two warnings closed by `closeissue` (status, `resolutionType`, analysis `completed`, empty `workflowId`). `ReconcileTest.Waiting` L93-108 reads the warning KPI only.
- `src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls`:
  - `BrokenSource` L46-63 and `ReconcileRevoked` L137-162;
  - `TestAnErrorInStepOneStopsTheRunBeforeAnyKind` L389-408, to invert;
  - the `KindError` text test L439-457 calls `KindError` directly and expects exactly one warning;
  - the kind-error tests L323, L353, L414, L459 and L481, and `AssertKindErrors` L198-208.
- `src/OcuDocket/Test/Tier3/Flow/FailTest.cls` L208, L213 and L356 -- counts of "a later reconcile tries again" warnings (the step 7 close warning, not rate-limited).
- `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls` -- tier 2 pure rules (`IsFailing` L53-108, `Next`/`Hold` L123-150): the home of the new rule tests.
- `ci/tier3/approve.test.sh` -- `session` L34, `uid` L51, stage L54-68, press helper after L70, contract validation (`approveDecision`) L114; HTTP as `sam` with the channel header. `ci/tier3/confirm.test.sh` -- the press L67, validation (`confirmJob`) L100.
- `OcuDocket.Core.StateVersion.Current`, and the envelope's `stateVersion` (`Api/Envelope.cls` L14). Figures are served from the stored `detail` (`Flow/Shape.ItemOf` L307, `Flow/Lists`).
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- last row E-143 at L261, then `## 3. Not tested` L263. `ci/tests/addendum.test.sh` pins the order and that no number repeats.
- `.github/workflows/ci.yml` L95-114 -- tier 3 `timeout-minutes: 70` with the terms comment. `ci/tests/package-files.test.sh` L24, L288-300 and L470-472 -- the sum of terms, `tier3_confirm = 8`, and the mutant labels.
- `ci/tier.sh` L63-68 -- a new `Test/Tier3/**Test.cls` is found with no edit.
- `python/tests/test_lots_source.py` L28 and L198 -- `Reconcile.cls` count 1, and `Records` in `NOT_CONSTANT`. Both stay unchanged.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Flow/Reconcile.cls`:
  - `Run`: run each kind's steps 3 to 6 inside its own Try/Catch. An exception becomes that kind's error, so later kinds and step 7 still run (DW-217, DW-254).
  - `Closing`: collect per kind. A kind whose records read, `IssueOf` or `Closable` fails or throws is skipped and its error is returned to `Run` as that kind's error; the other kinds' issues are still collected and closed. `CloseDue` keeps "a failing kind counts as none" per kind.
  - Budget: add `Parameter Budget = 8`. `Run` notes the start (`Clock.Now()`) and checks the new pure rule `Spent(started, now)` (`Elapsed >= Budget`) before each kind's steps 3 to 6, and `StartAnalyses` checks it before each `Analyze`. A spent budget ends the kind loop quietly, and step 7 runs.
  - Warning rate: add `Parameter WarnEvery = 600` and the pure rule `Warns(kind, now, ByRef memory) As %Boolean`. It answers 1 when the kind has no memory, or when its last warning is `WarnEvery` or more seconds old, and records `now`. Add `Forget(kind, ByRef memory)` for a kind whose steps succeeded.
  - `Run` keeps the memory in `^||OcuDocketReconcile`. It writes a kind's warning (through `KindError`) and lets that kind's error be the run's answer only when `Warns` is 1.
  - Restate the class doc: per-kind errors in step 1 and steps 3 to 6, the budget, and the warning rate.
- `src/OcuDocket/Flow/Changes.cls`:
  - add `OnInit` that kills `^||OcuDocketReconcile` and returns `$$$OK`, so a started item warns at once;
  - add one sentence to the class doc.
- `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls`:
  - tier 2 tests of `Spent`: under, at and over the budget, and across midnight;
  - tier 2 tests of `Warns` and `Forget`: first time 1; again at +599 s 0; at +600 s 1; after `Forget` 1; two kinds independent.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`:
  - decision and job plug-ins: a subject that starts with `zz-follow` has `amount` = its item's amount plus 1000.00 for each present line among `zz-test-pol-1`, `zz-test-lot-1` and `zz-test-lot-2`, read from `SC_Data.PurchaseOrderLine` `ID` as the `zz-gone` rule reads;
  - decision plug-in: a subject that starts with `zz-shared` is returned only while `zz-test-pol-1` is present;
  - let `Plant` pass subjects to the job plug-in too (a second argument, default empty);
  - update the XData doc comments.
- `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls`:
  - `Stage(count, followers)`: when `followers` is 1, stage the `zz-follow1` decision and the `zz-follow1` job too, with the job rows (`MakeJobRows`), and wait until they are listed. `Facts` gains the follower amounts.
  - new `TestAnApproveThatEndsTwoDecisionsWithdrawsBothAndLeavesNothingInTheProduct` covers the AC 2 row. It records `two_withdrawals_seconds=` in the test log for E-144.
- `src/OcuDocket/Test/Tier3/Flow/ConfirmFlowTest.cls` -- `Stage(followers)`: the same followers, a decision included (`Plant`, not `PlantJob`, when `followers` is 1).
- `ci/tier3/approve.test.sh` -- stage with followers. After check 1's applied Approve:
  - check 4: `GET /v1/decisions/<zz-follow1 uid>` and `GET /v1/strip`, as `sam`;
  - validate each against the contract's read operations;
  - assert envelope `stateVersion` = the press answer's;
  - assert the follower decision's and job's `amount.value` are one line fewer (1000.00 less) than before the press.
  - Update the header.
- `ci/tier3/confirm.test.sh` -- the same check after the applied Confirm, with two lines fewer. Update the header.
- `src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls`:
  - invert L389-408 to the DW-217 step 1 row;
  - add the throwing-kind test (a test-only declaration compiled as `BrokenSource` is), the budget test (a `Budget = 0` command class compiled for the test and sent through the gate) and the F-5 test;
  - restart the change item before each test that counts warnings, so the memory starts empty;
  - keep the `KindError` text test as is.
- `src/OcuDocket/Test/Tier3/Flow/FailTest.cls`, `ReconcileTest.cls` -- update only the assertions the warning rate or the step 1 change breaks (search `The reconcile of the kind`, outcomes after a repeated failing reconcile).
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- add `| E-144 |` after L261: two withdrawals in one reconcile. Give the date, the stack, both issues closed through `closeissue` with nothing waiting, the measured seconds, and the healthy reconcile time per kind measured on that run. Then run `ci/tests/addendum.test.sh`.
- `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh` -- add the term `tier3_keepstep` (4 minutes: the new tier 3 methods and the follower staging), raise the timeout to 74, and update the comment and mutant label (DW-121).

**Acceptance Criteria:**
- Given an applied Approve or Confirm on a tier 3 stack, when its command finishes, then a read at the new state version over HTTP serves the new figures of every other open decision and job of both test kinds (AC 1, minus the minimum-days change: see Design Notes).
- Given one Approve that makes two open decisions' conditions false, when the following reconcile runs, then both are withdrawn and their issues closed through `closeissue`, with no issue, analysis, task or waiting process of theirs left, and addendum E-144 records it (AC 2).
- Given a kind that throws, or fails in step 1, when a reconcile runs, then every other kind is reconciled and step 7 runs (DW-217).
- Given a reconcile, when its budget is spent, then it starts no more kinds or analyses and answers without error; and given a kind that keeps failing, then its warning and the run's error appear at most once per 600 s (A-4: F-5, F-6).
- `python3 -I ci/clock.py check`, `ci/layers.py`, `ci/steps.py` and `bash ci/static-checks.sh` pass, and `test_lots_source.py` is unchanged and green.

### Review Findings

Code review 2026-12-07 (full-opus tier; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; stack `r107`, torn down). 37 raw findings (36 from the layers, 1 from the reviewer's Rule 2 check), grouped into 16 entries: high 0, medium 6, low 10; 10 rejected.

- [x] [Review][Decision] The warning rate can suppress the install's own Reconcile error (medium; acceptance-auditor + edge-case-hunter) — `Recompute.Apply` (InstallOrder 1) queues a reconcile that runs first in the change item's job, so a kind failing in both answers `applied` to the installer's `Reconcile` (InstallOrder 2) within 600 s; the install then stops only at `WaitListed` (up to 600 s later), or passes when the failing kind has no records. Ruling (e)'s premise ("the outcome is read only by tests and the event log") does not hold. The fix amends ruling (e) and the spine row "Reconcile bounds", so it is not the reviewer's: resolved as `decision-pending` DW-436 (owner burndown, decision sheet; recommended: rate-limit only once `SavedCopy.IsReady()`).
- [x] [Review][Patch] DW-434: a kind that alone took the budget starved every later kind, each run starting at the first declaration (medium; edge-case-hunter + ledger) [src/OcuDocket/Flow/Reconcile.cls Run, Order] — a run now takes the kinds from the first kind the run before it left (`Order`, memory `^||OcuDocketReconcile("from")`; warnings moved under `("warned")`); pinned by `ReconcileRulesTest.TestARunStartsWithTheFirstKindTheRunBeforeItLeft` and `CandidateReconcileTest.TestARunWhoseBudgetIsSpentAfterAKindLeavesTheRestToTheNextRunWhichStartsWithThem`.
- [x] [Review][Patch] DW-435: a budget cut in `StartAnalyses` quit the whole loop and the kind's `FailRecords` then failed records whose issue the product holds unanalyzed, after `ReadyWithin` from their creation (AD-7 gives the product 120 s from `runissueanalysis`) (medium; blind-hunter + edge-case-hunter + ledger) [src/OcuDocket/Flow/Reconcile.cls StartAnalyses, ReconcileKind, FailRecords] — the cut skips only the `Analyze` call (`Continue`, `cut` 1), later records whose issue is analyzed still get their issueUid, and `FailRecords` (new optional `cut`) fails no record without an issueUid in a cut run; pinned by `TestARunWhoseBudgetIsSpentWhileAKindRunsStartsNoAnalysis` (decision 200 s old by the clock stays open).
- [x] [Review][Patch] The run-wide budget after a kind had run was unpinned: every budget test overrode `Spent` or set `Budget = 0` (medium; verification-gap) [src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls] — the new rotation test's command (`ZzOneKindReconcile`) moves the clock by `Budget` after each kind and keeps the real `Spent`.
- [x] [Review][Patch] The warning rate was pinned only for a returned step 3 to 6 error, not for a step 1 failure (medium; verification-gap) [CandidateReconcileTest.TestAnErrorInStepOneOfOneKindStopsNoOtherKind] — a repeat in the same job now asserts `applied` and no warning.
- [x] [Review][Patch] The throwing kind threw on its third `KpiNameOf` call of the job, and `ZzSpentInAnalysesReconcile` left `^||ZzInKind` set when its kind threw (low; verification-gap + edge-case-hunter) [CandidateReconcileTest XData ThrowingSource, InKindSource, SpentInAnalysesSource] — the kind throws while `ZzInKindReconcile` marks a kind's steps 3 to 6, and both commands clear the mark in a Catch.
- [x] [Review][Patch] The F-5 test's "again" arm checked only the decision kind and its healthy arm could not fail for the reason it names (low; blind-hunter + verification-gap) [CandidateReconcileTest.TestAKindThatKeepsFailingWarnsOnceInSixHundredSeconds] — no warning of any kind on the repeat; the healthy run lists the decision.
- [x] [Review][Patch] The class doc, `Budget` and the F-6 test claimed the run ends within the budget plus one kind's calls (low; blind-hunter + acceptance-auditor + edge-case-hunter) [Reconcile.cls header, Budget; ReconcileRulesTest] — they now say the budget bounds only what a run starts (steps 1, 2 and 7 and a call in flight are outside it).
- [x] [Review][Patch] The step 1 throw test's doc claimed listing, failing and step 7 it does not assert (low; blind-hunter + acceptance-auditor + verification-gap) [CandidateReconcileTest] — doc corrected; the returned-error test pins the other kinds' steps.
- [x] [Review][Patch] Doc errors: "two more" declarations (three), confirm.test.sh's check "4" with no check 3 (now 3), "their amounts" in both script headers (only the zz-follow1 records follow), "lines of the lines" in `FollowItem` (low; blind-hunter + acceptance-auditor).
- [x] [Review][Patch] The AC 2 test's `Waiting` message named analyses it does not read (the decision KPI's) (low; blind-hunter) [ApproveFlowTest] — message corrected; each decision's analysis is asserted directly.
- [x] [Review][Patch] E-144 timed only the listing reconcile, not the one that raises and starts analyses (low; blind-hunter) [ApproveFlowTest, addendum E-144] — `raise_seconds=` logged; measured `raise_seconds=0` on `r107` and E-144 updated.
- [x] [Review][Patch] The addendum's "Not tested" list still listed two withdrawals in one reconcile and had no row for the hung-product bound (low; blind-hunter) [addendum section 3].
- [x] [Review][Patch] The CI timing comments cited three CandidateReconcileTest methods and staging times that did not show the increase (low; blind-hunter) [.github/workflows/ci.yml, ci/tests/package-files.test.sh] — six methods, the class of 17 in 31 s, the staging's +16 s and +18 s; the 74-minute pins unchanged.
- [x] [Review][Defer] The budget bounds only kind starts and `Analyze`: steps 1 and 2 count toward it and step 7's close and a call in flight are outside it, so a hung product can take a run to about 68 s (medium; edge-case-hunter) [Reconcile.cls Run] — deferred: `by-design` DW-437 (spec: "Steps 1, 2 and 7 always run"; spine row "Reconcile bounds"); docs now say so.
- [x] [Review][Defer] `ci/tier3/confirm.test.sh` copies `approve.test.sh`'s `get` and `followers` helpers (low; reviewer, Rule 2) — deferred: `wontfix-accepted` DW-438 (the scripts are self-contained by Story 10.6's pattern; reopen_if a third script reads the followers or a shared helper appears).

QA's hermeticity question (a failed `CandidateReconcileTest` test reddening a later one): not reproduced. The warning memory is the change item job's private global, and `OnBeforeOneTest` restarts the item before every test; `Restore` clears the clock offset, the compiled classes and the grants. The one in-test leak found (`^||ZzInKind` left set when a kind throws under `ZzSpentInAnalysesReconcile`) is patched above. An open issue made by SQL with no analysis was not analyzed by the product's minute task within 150 s (measured on `r107`), so the spent-in-analyses test does not race it. With `Warns` mutated to always 1, one class run reddened only the F-5 test and the step 1 repeat arm, and every later test passed; the patched class passed twice (17/17, 30 s and 31 s).

Rejected:
- blind-hunter: `Spent` and `Issues.Spent` read alike — low: a rename across the tests and mutation lines for no named harm.
- blind-hunter: a budget cut leaves no trace — low: DW-434 and DW-435 are now patched and pinned; the records left waiting are visible to the timer and in `listedAt`.
- blind-hunter: check 4 drops the reads' HTTP status — low: a non-200 body fails the 200 schema validation and the figure check; only the failure text is less direct.
- blind-hunter: the F-6 test's 6 s for an Approve is below the measured 6.09 s — false at the test's whole seconds (8 + 30 + 6.09 is still under 45).
- verification-gap: the spent-in-analyses test's "no analysis" and "does not hold the issue" cannot fail by removing the guard — low: the guard is pinned by the run's outcome (mutation line kept); the test now also pins DW-435.
- verification-gap: "its budget is 0" asserts the test's own XData — low: a fixture sanity check, not a pin.
- verification-gap: AC 1's Confirm half has no `RecomputeAfter` mutation and AC 5 none at all — false: Rule 19 asks one demonstrated mutation per AC (AC 1 has two), and AC 5 is a gate.
- edge-case-hunter: `Warns` with a clock that steps back stays suppressed — low: the product clock has no offset, the tests restart the item before each test, and the fix adds a guard (the implement triage's reason stands).
- edge-case-hunter: a kind's new error cause is hidden for up to 600 s — spec-bound: the rate is per kind (ruling, spine row "Reconcile bounds").
- edge-case-hunter: an empty analyses list raises `<INVALID OREF>` in the AC 2 test — low: the test fails either way.

## Spec Change Log

## Review Triage Log

### 2026-12-07 -- Review pass
- verdicts: 33 findings -- high 0, medium 5, low 22, false 2, maybe-false 4
- findings:
  - `[low]` `[reject]` Intent: AC 1 is pinned on one follower decision and one follower job, not on every open item -- the Approach names the `zz-follow*` subjects as the sample; the plug-in's amount follows the changed rows, so a skipped recompute shows.
  - `[medium]` `[patch]` Intent: the mid-run case of the budget (a kind started, then the budget spent) is untested -- patched with `TestARunWhoseBudgetIsSpentWhileAKindRunsStartsNoAnalysis` (same root cause as the next two rows).
  - `[low]` `[reject]` Intent: only kinds and analyses are bounded, not step 1, step 2 or a started call -- the spec's Budget bounds exactly these; the worst case is labelled inference in E-144.
  - `[low]` `[reject]` Intent: a suppressed repeat answers applied -- the spec's decision (e).
  - `[low]` `[reject]` Intent: the follower reads must equal the press answer's state version, which a queued reconcile could move -- every staged item is listed before the press, so the reconcile writes nothing in that window; the check passed on the stack.
  - `[low]` `[reject]` Intent: AC 2 is pinned through an in-process dispatch -- the spec names ApproveFlowTest.
  - `[medium]` `[patch]` Blind: the budget guard inside `StartAnalyses` is never exercised -- patched, mutation line recorded.
  - `[maybe-false]` `[defer]` Blind: a fixed kind order lets a slow early kind starve later ones -- deferred (settled by a slow kind on a real run).
  - `[low]` `[reject]` Blind: one record whose `IssueOf` fails freezes its kind -- before this story it stopped every kind; the fix adds a branch for a case no test or run reached.
  - `[low]` `[reject]` Blind: the closeissue check is `NotEquals noLongerValid` -- the spec's matrix row states exactly that; the measured `manual` is in E-144.
  - `[low]` `[reject]` Blind: ZzThrowingKpi depends on the number of `KpiNameOf` calls -- the new step 1 test pins the other path; the mutation of the Try per kind went red.
  - `[low]` `[reject]` Blind: the state-version equality can race the queued reconcile -- see the Intent row above.
  - `[low]` `[reject]` Blind: `Warns` has no guard for a clock stepping back -- theoretical; the clock is `Core.Clock` and a test offset moves forward.
  - `[low]` `[reject]` Blind: confirm script lacks the diagnostic and copies two helpers -- cosmetic.
  - `[low]` `[patch]` Blind: the class doc says steps 1, 2 and 7 always run while a step 2 error stops the run -- reworded: the budget never leaves them.
  - `[false]` `[reject]` Blind: the spec's Auto Run Result is stale -- finalize writes it.
  - `[medium]` `[patch]` Verification gap: the `StartAnalyses` guard is unpinned -- same root cause as the Intent and Blind rows; patched.
  - `[medium]` `[patch]` Verification gap: a throw in step 1 is unpinned and the throwing test cannot tell which step threw -- patched with a declaration that throws at every `KpiNameOf` call (`TestAKindThatThrowsInStepOneStopsNoOtherKindAndTheCloseOfAnotherKindStaysDue`).
  - `[medium]` `[patch]` Verification gap: `CloseDue` with one failing kind and one healthy kind has no test -- patched in the same test.
  - `[low]` `[patch]` Verification gap: `Changes.OnInit` is not pinned -- patched with `ChangesTest.TestAStartedItemForgetsTheReconcilesWarnings`.
  - `[maybe-false]` `[defer]` Verification gap (other): FailRecords still runs after the budget cut, so a record not reached can age into a failure -- deferred.
  - `[low]` `[reject]` Verification gap (other): step 7 under a spent budget is not asserted -- step 7 is after the loop and runs in the same method; no path skips it.
  - `[low]` `[reject]` Verification gap (other): no mutation line for `Forget` -- the F-5 test's healthy arm goes red without it; a fourth line adds nothing.
  - `[low]` `[reject]` Edge: the budget is not checked before `Raise`, `ListRecords` or the first call of a kind -- the spec bounds kinds and `Analyze`.
  - `[maybe-false]` `[defer]` Edge: FailRecords after the budget cut -- same root cause as the deferred row above.
  - `[low]` `[reject]` Edge: Forget, Warns or KindError could throw on an empty KindId -- a declaration without a KindId does not load.
  - `[maybe-false]` `[defer]` Edge: fixed kind order -- same root cause as the starvation row.
  - `[low]` `[reject]` Edge: Warns and a clock stepping back -- see the Blind row.
  - `[low]` `[reject]` Edge: one record's `IssueOf` failure discards its kind's issues -- see the Blind row.
  - `[low]` `[reject]` Edge: the test reads `analysis.status` of an empty list -- the test fails either way; it only changes the failure text.
  - `[false]` `[reject]` Edge: a kind whose step 1 failed still answers its error after the budget is spent -- the spec's quiet end is for kinds not started; a step 1 error is an error of that kind in step 1, which always runs.
  - `[low]` `[reject]` Edge: "leaves nothing in the product" while issues and analyses stay closed or ended -- the spec's matrix row says closed and ended, and E-144 records it.
  - `[low]` `[reject]` Edge: the spec says Facts gains the follower amounts, the diff adds `Followers` -- the same information is printed on failure.

## Design Notes

**Lead rulings at spec validation (2026-12-07):** 1 decided: split as proposed (epics.md now holds Stories 10.9 and 10.10; DW-429, DW-430, DW-431 re-owned to 10.9, DW-363 and DW-419 to 10.10). 2 is cross-epic (an AC for Epic 16's Story 16.2): sent to the orchestrator; this spec plans AC 1 for Approve and Confirm either way. Decided-in-stage (d), (e), (f): kept, recorded as the spine Conventions row "Reconcile bounds" (Rule 20).

**For classification (veto window; the lead rules at spec validation):**
1. **Split Story 10.7** (product default 4; the prompt's size rule). This spec is part 1. Both siblings are planned next in Epic 10, before its burn-down:
   - **10.7 (this spec):** "Keep every open item in step with every action, and the reconcile bounded". It takes AC 1 (Approve and Confirm), AC 2 with addendum E-144, DW-217 and Epic 9 A-4 (F-5, F-6).
   - **10.9:** "Settled items stay settled until a reset, the README says there is no Undo, and the issue flow's comment is capped". It takes AC 3 (decisions and jobs, DW-430), DW-429 (unit or tier level with the test-only kind and job, after `reset.sh`), AC 4 (`docs/readme/`) and DW-431 (`Issues.Complete` 512-character cap with a test, and the re-read on an error answer).
   - **10.10:** "Constant SQL text for the seven older reads, and the Approve's progress line measured on the real screens". It takes DW-363 (veto U-108) and DW-419 (the U-118 condition, a browser case on a throwaway stack).
   - Why: four ACs and six ledger entries span the reconcile, a `reset.sh` install-tier case, a browser measurement and seven SQL rewrites. That is not one implement pass.
   - Recommended: split. The alternative is one story with three times the verification.
2. **AC 1's "minimum-days change" goes to Story 16.2.** The minimum-days command does not exist until Epic 16, which depends on Epic 10, so no Epic 10 test can press it.
   - Proposed AC for 16.2: "Given an applied minimum-days change, when its command finishes, then its one recompute has recomputed every open decision and job of every loaded kind, and a read after the new state version serves their new figures (Story 10.7 AC 1; the follower check of `ci/tier3/approve.test.sh`)."
   - This adds an AC to another epic's not-yet-planned story, so the orchestrator applies it.
   - Recommended: route. The alternative, a stub command in Epic 10, is a second way to change a setting.

**Decided in-stage:**
- (a) **AC 1 is pinned on the served figures over HTTP** (surface-anchored), not on a count of recompute calls. The one recompute is already structural (`Action.RecomputeAfter`, AD-10).
- (b) **Followers are test-only subjects.** Real kinds arrive as plug-ins in Epics 12 to 15. The figures move by 1000.00 per line, so a one-line and a two-line change are told apart.
- (c) **AC 2 uses decisions** waiting on their workflow tasks, the case where something could be left waiting. ConfirmFlowTest already pins one withdrawn job closed with nothing waiting.
- (d) **The budget is 8 s.** With one product call's timeout (30 s) and an Approve (about 6 s, E-143), 8 + 30 + 6 = 44 s stays under the 45 s deadline (inference: no hung product was measured). A healthy kind's time is measured into E-144. If it alone exceeds 8 s, the implement stage records it and keeps 8: the kind is still reached first by the next reconcile. Leaving kinds is safe because the timer re-queues while anything waits (AD-7).
- (e) **The rate-limited repeat answers OK.** `Changes.Handle` logs every error a command answers, so rate-limiting the warning alone would leave about 17k event-log errors a day. A reconcile has no press, so the outcome is read only by tests and the event log.
- (f) **The memory is process-private** in the change item's one job, as the `Reconciler` does. A restore restarts the instance, so nothing is stored or captured.
- (g) **Step 2 still stops the run**: no kind can raise without its cube (AD-7 order).

**Ledger inbox:**
- DW-217 is addressed by the `Run`/`Closing` tasks and the matrix rows "DW-217: a kind throws" and "a kind's step 1 fails".
- Declined DW-363: moved by the proposed split to Story 10.10 (constant SQL in `Flow/Shape` and `Flow/CandidateWriter`; fix-risk high).
- Declined DW-419: moved by the proposed split to Story 10.10 (a browser case on the real screens).
- Declined DW-429: moved by the proposed split to Story 10.9 (with AC 3, a `reset.sh` case).
- Declined DW-430: moved by the proposed split to Story 10.9 (AC 3 covers jobs).
- Declined DW-431: moved by the proposed split to Story 10.9 (`Issues.Complete` cap and re-read).
- Epic 9 A-4 (F-5, F-6) is addressed by the budget and warning-rate tasks.

**Governing ADs:**
- AD-3: the budget and the warning rate are counted from `Clock.Now()`.
- AD-6: candidates are the truth.
- AD-7: the reconciler's order, a timer that re-queues, and `closeissue` for withdrawals.
- AD-10: one recompute per command, and one job, which is why the bound is needed.
- AD-22: tiers 2 and 3.
- AD-27: returned and open means updated in place; not returned means withdrawn.
- No AC contradicts an AD.

**Rule 2 (extend, don't copy):**
- `Spent` reuses `Elapsed`, and `Warns` and `Forget` follow `Reconciler.Next`/`Hold`, which are pure rules over a private memory.
- The new tier 3 method extends ApproveFlowTest's Stage and Raise, the follower check extends the two scripts, and the throwing kind follows `BrokenSource`.

**Integration ACs:** no new service. The consumer is the API's read routes: `approve.test.sh` and `confirm.test.sh` read the followers over real HTTP.
- **Consumes:** 10.5 and 10.6's commands; Epic 9's recompute, writer and reconciler.
- **Consumed-by:** Epics 12 to 15 (every kind is kept in step by the same recompute and reconcile), Story 16.2 (if veto item 2 is accepted), and Stories 10.9 and 10.10.

**Rule 20 note for the lead:** the budget (8 s) and the warning rate (600 s) are numeric invariants that later kinds rely on. They are a candidate for a sentence in the Conventions row "Step 2a calls and the press deadline".

**Footprint:** `Flow/**`, `Test/**`, `ci/` checks. Extensions to report: the addendum (a planning artifact), `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh`. Not touched: `Flow/Feed.cls`, `Product/**`, `contract/**`, `web/**`, `docs/**`, and every contended path.

## Verification

**Setup:**
- Every call exports `TMPDIR` as the session scratchpad.
- Destructive checks run only on a throwaway stack `s107` (and on `ci/tier.sh` stacks), never on slot B.
- Build the fresh tree `D` and make class calls exactly as spec 10.6's Verification "Setup" does, with the name `s107` and the tree `ocd-107`.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/clock.py check && python3 -I ci/catalogs.py check && python3 -I ci/contract.py check && python3 -I ci/steps.py check && bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `bash ci/tests/python-unit.test.sh > "$TMPDIR/py.log" 2>&1; echo rc=$?` -- expected: rc=0 (`test_lots_source` unchanged and green).
- (loop) Slot B, compile only -- `iris_server_info` (`ocudocket-slot-b`: 2026.1, web 52861), then `iris_doc_load` and `iris_doc_compile` (namespace `SC`) of each changed class. Expected: clean.
- (loop) `bash ci/stack.sh up --name s107 --from "$D" > "$TMPDIR/s107.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) On `s107`, one class per call: `OcuDocket.Test.Flow.ReconcileRulesTest`, `OcuDocket.Test.Flow.ChangesTest`, `OcuDocket.Test.Flow.ReconcilerTest` -- expected: the total equals the `Test` methods, 0 failed.
- (loop) On `s107`, one class per call, waiting for each: `OcuDocket.Test.Tier3.Flow.CandidateReconcileTest`, `ApproveFlowTest`, `ConfirmFlowTest`, `ReconcileTest`, `FailTest`, `WithdrawTest` -- expected: 0 failed. Record each class's minutes and `two_withdrawals_seconds=`.
- (loop) `OCD_TIER_STACK=s107 OCD_TIER_URL=<url> OCD_TIER_ROOT="$D" bash ci/tier3/approve.test.sh > "$TMPDIR/approve.log" 2>&1; echo rc=$?`, then the same for `confirm.test.sh` -- expected: rc=0, with check 4 passing. `<url>` is the URL `ci/stack.sh up` printed.
- (loop) `bash ci/stack.sh down --name s107` -- expected: gone from `ci/stack.sh ls`.
- (loop) `bash ci/tests/package-files.test.sh && bash ci/tests/addendum.test.sh && bash ci/tests/static-checks.test.sh` -- expected: rc=0.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0. It may move to the background; wait for it.
- (once) `bash ci/tier.sh 3 --from "$D" > "$TMPDIR/tier3.log" 2>&1; echo rc=$?` -- expected: rc=0. Record the minutes against the new timeout. Wait for it.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then `[n-z]*` -- expected: no RED line.

**Shared surfaces:**
- The test plug-in sources and `Plant`'s signature (DecisionFlowTest's detected uids, StripAreaTest, ShapeTest, ListsCase).
- `ApproveFlowTest.Stage` and `ConfirmFlowTest.Stage` signatures (`approve.test.sh`, `confirm.test.sh`).
- The reconcile's warnings and outcomes after a repeated failure, and the step 1 behavior (CandidateReconcileTest, FailTest, ReconcileTest).
- `Changes` lifecycle (`OnInit`).
- The addendum's row order (`addendum.test.sh`).
- The tier 3 timeout pins (`package-files.test.sh`).

Every test added or changed passes on a fresh environment, in either order.

**Planned mutations (Rule 19)** (apply on `s107` or a copy, observe red, revert, and check that `git status --short` is unchanged):

| Mutation | Red test |
| --- | --- |
| The follower's amount is constant again (AC 1) | `approve.test.sh` and `confirm.test.sh` check 4 |
| `RecomputeAfter` skipped in `Approve` (AC 1) | `approve.test.sh` check 4 |
| Step 1 skips withdrawn records (AC 2) | ApproveFlowTest (two withdrawals: issues not closed) |
| The Try per kind removed in `Run` (DW-217) | CandidateReconcileTest (throwing kind) |
| `Closing` stops at the first failing kind again (DW-217) | CandidateReconcileTest (step 1 row) |
| `Spent` always 0 (A-4) | ReconcileRulesTest; CandidateReconcileTest (budget) |
| `Warns` always 1 (F-5) | ReconcileRulesTest; CandidateReconcileTest (F-5) |
| A suppressed repeat still answers the kind error (F-5) | CandidateReconcileTest (F-5: outcome) |

**Mutation results (Rule 19), run on stack `s107` by loading the mutated class over the stack's copy (`docker cp` and `$System.OBJ.Load`), then reloading the original; the tree was never edited, `git status --short` unchanged:**

- mutation: the follower's amount is constant (`lines = len(FOLLOWED)` in both plug-ins of `CandidateKpiFixture`) -- red: `ci/tier3/approve.test.sh` and `ci/tier3/confirm.test.sh` check 4 ("the follower figures were 346457.50 and 22302.50, and are 346457.50 and 22302.50"). Reverted, green (`approve_fails=0`, `confirm_fails=0`).
- mutation: `RecomputeAfter` skipped in `Approve.Run` -- red: `approve.test.sh` check 4 (same text).
- mutation: step 1 skips withdrawn records (`ClosingRecords` keeps only the failed-with-cause-product part) -- red: `ApproveFlowTest.TestAnApproveThatEndsTwoDecisionsWithdrawsBothAndLeavesNothingInTheProduct` (resolution `noLongerValid`, the analyses still `workflow`, a task and an analysis waiting).
- mutation: the Try per kind removed in `Reconcile.Run` -- red: `CandidateReconcileTest.TestAKindThatThrowsInItsStepsThreeToSixStopsNoOtherKindAndNotStepSeven` (the run's error no longer names the kind; the other kinds' records are not listed).
- mutation: `Closing` stops at the first failing kind and answers its error (the old behavior) -- red: `CandidateReconcileTest.TestAnErrorInStepOneOfOneKindStopsNoOtherKind` (nothing listed, changed 0, no warning names the broken kind).
- mutation: `Spent` always 0 -- red: `ReconcileRulesTest.TestARunIsSpentAfterItsBudgetOfEightWholeSeconds` and `CandidateReconcileTest.TestARunWhoseBudgetIsSpentStartsNoKindAndAnswersWithoutError`.
- mutation: `Warns` always 1 (the 600-second test removed) -- red: `ReconcileRulesTest.TestAFailingKindWarnsTheFirstTimeAndThenOnceEveryTenMinutes` and `CandidateReconcileTest.TestAKindThatKeepsFailingWarnsOnceInSixHundredSeconds`.
- mutation: a suppressed repeat still answers the kind error (`first` set whether or not `Warns` answered 1) -- red: `CandidateReconcileTest.TestAKindThatKeepsFailingWarnsOnceInSixHundredSeconds` ("again: the repeat answers OK").
- mutation (review pass): the `Spent` guard before `Issues.Analyze` in `StartAnalyses` removed -- red: `CandidateReconcileTest.TestARunWhoseBudgetIsSpentWhileAKindRunsStartsNoAnalysis` (the run fails on the product's refusal of the analysis); restored, green.
- mutation (review pass): the Try/Catch around `ClosingKind` in `Closing` replaced by a rethrow -- red: `CandidateReconcileTest.TestAKindThatThrowsInStepOneStopsNoOtherKindAndTheCloseOfAnotherKindStaysDue` (CloseDue, warnings and the closed issue); restored, green.
- mutation (review pass): `CloseDue` answers none when any kind failed (the old whole-run rule) -- red: the same test (CloseDue and Pending are 0, not 1); restored, green.
- mutation (review pass): `Changes.OnInit` without its `Kill` -- red: `ChangesTest.TestAStartedItemForgetsTheReconcilesWarnings`; restored, green. Each mutated class was loaded over the stack's copy and the original loaded again; the tree was never edited.

**QA pass (QA, 2026-12-07; stack `q107`, torn down; each mutation loaded over the stack's copy and the original loaded again; the tree was never edited by a mutation):**

- (QA) `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls` gains `TestTheBudgetPlusOneProductCallAndAnApproveFitsUnderThePressDeadline` (F-6: `Budget` + `Client.Timeout` + 6 s of an Approve stays under `Press.Deadline`).
- (QA) `src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls`: `TestARunWhoseBudgetIsSpentStartsNoKindAndAnswersWithoutError` gains the AD-7 assertion that `Reconciler.Immediate()` is 1 after the spent run (the records left waiting keep the timer queuing the next reconcile, so an install's wait completes).
- mutation: `Budget` 8 raised to 20 (F-6) → `ReconcileRulesTest.TestTheBudgetPlusOneProductCallAndAnApproveFitsUnderThePressDeadline` red (also `TestARunIsSpentAfterItsBudgetOfEightWholeSeconds`); restored, 15/15 green.
- mutation: `Reconciler.Immediate` answers 0 (AD-7 install wait) → `CandidateReconcileTest.TestARunWhoseBudgetIsSpentStartsNoKindAndAnswersWithoutError` red; restored, green.
- Reds re-observed on `q107` for the patch-pass tests no review layer had read: the `Spent` guard before `Analyze` removed → `TestARunWhoseBudgetIsSpentWhileAKindRunsStartsNoAnalysis` red; `Closing`'s catch rethrows → `TestAKindThatThrowsInStepOneStopsNoOtherKindAndTheCloseOfAnotherKindStaysDue` red (CloseDue, Pending, warnings, closed issue); `Changes.OnInit` without its `Kill` → `ChangesTest.TestAStartedItemForgetsTheReconcilesWarnings` red; the `Warns` 600-second test removed → `TestAKindThatKeepsFailingWarnsOnceInSixHundredSeconds` red. Each restored and green: `ReconcileRulesTest` 15/15, `CandidateReconcileTest` 16/16, `ChangesTest` 26/26; `bash ci/static-checks.sh` rc 0.
- Note: with the `Warns` mutation the first full-class run also reddened `TestAKindThatThrowsInStepOne...` (CloseDue, Pending) and a second run `TestARunWhoseBudgetIsSpentWhileAKindRunsStartsNoAnalysis` (the decision holds the issue), while each passed alone in a fresh session after the failed F-5 test. No green run showed it (three green runs of the class); a failed test can leave state the next test reads (inference: a queued reconcile from an earlier failing run).

**Implementation notes (recorded at implement):**

- `ci/stack.sh session --name s107` names the project from the folder that holds the script. A script run with `OCD_TIER_ROOT="$D"` (the fresh tree `ocd-107`) looks for the stack `ocd-ocd-107-s107`, so `ci/tier3/*.test.sh` was run with `OCD_TIER_ROOT` set to the worktree (`ci/tier.sh` passes the worktree itself).
- The two-withdrawals test measured: `two_withdrawals_seconds=11`, `reconcile_seconds=0 kinds=3` (whole seconds). The withdrawn decisions' issues closed with resolution `manual` and their analyses ended `terminated` with the workflow's task complete (their `workflowId` is not emptied by `closeissue`), so the test asserts an ended analysis, no incomplete task and no waiting process, not an empty `workflowId`.
- The item validator (`ocudocket.items`) requires the total row's cell at the main column to equal the item's main money, so the follower plug-ins raise that cell with the amount (`CandidateKpiFixture.FollowItem` does the same for the records `Stage` writes).
- The throwing kind of `CandidateReconcileTest` throws from the third call of its `KpiNameOf` in the change item's job (step 1 calls it twice), because a check of the stack for `ReconcileKind` did not fire.
- Measured minutes on `s107`: ReconcileRulesTest under 1 s (14 methods), ChangesTest 28 s (25), ReconcilerTest 106 s (8), CandidateReconcileTest 25 s (14), ApproveFlowTest 205 s (4), ConfirmFlowTest 161 s (3), ReconcileTest 41 s (8), FailTest 266 s (14), WithdrawTest 87 s (4); `approve.test.sh` staged in 44 s, `confirm.test.sh` in 61 s (`confirm_seconds=1.45`, `approve_one_seconds=6.09`).
- Once-lines after the last change: `ci/tier.sh 2` 82 classes, 780 methods, 13 scripts, 814 s, green; `ci/tier.sh 3` 10 classes, 60 methods, 3 scripts, 1944 s (32.4 min; 1884 s before this story), green; the `ci/tests` sweep `[a-m]` and `[n-z]`: no RED line; `package-files`, `addendum` and `static-checks` tests rc 0. The new term `tier3_keepstep` (4 minutes) and the timeout 74 rest on about 2 minutes measured locally (the staging added 16 s and 18 s, the new ApproveFlowTest method 66 s, CandidateReconcileTest 25 s), doubled for the hosted runner (inference). Slot B was used for load and compile only. No stack of this session is left up.

**Code review pass (2026-12-07; stack `r107` from the working tree, torn down; each mutation is a copy of `Reconcile.cls` in the session scratchpad loaded over the stack's class and the original loaded again; the tree was never edited by a mutation):**

- Re-run green on `r107` after the review's patches: `ReconcileRulesTest` 16/16, `CandidateReconcileTest` 17/17 twice (30 s and 31 s), `ReconcileTest` 8/8 (54 s), `ChangesTest` 26/26 (27 s), `ApproveFlowTest` 4/4 (211 s; `raise_seconds=0 analyses=3`, `reconcile_seconds=0 kinds=3`, `two_withdrawals_seconds=11`), `FailTest` 14/14 (231 s). The approve and confirm scripts changed in comments only (`bash -n` clean).
- mutation (review): `Order` ignores the kind the run before left (`start` always 1) → red: `CandidateReconcileTest.TestARunWhoseBudgetIsSpentAfterAKindLeavesTheRestToTheNextRunWhichStartsWithThem` (runs 2 to 4: the decision kind at place 2 and the warning kind at place 4 never run) and `ReconcileRulesTest.TestARunStartsWithTheFirstKindTheRunBeforeItLeft`; restored, green.
- mutation (review): the kind loop's budget check counted from each kind's own instant (`Spent(Now(), Now())`) → red: the same `CandidateReconcileTest` method (run 1 reached every kind); restored, green.
- mutation (review): `FailRecords` fails records without an issueUid after a cut again (its `cut` skip removed) → red: `CandidateReconcileTest.TestARunWhoseBudgetIsSpentWhileAKindRunsStartsNoAnalysis` ("nor is it failed 200 s after it was written"); restored, green.
- mutation (review): a step 1 failure answered through `KindError` without `Warns` → red: `CandidateReconcileTest.TestAnErrorInStepOneOfOneKindStopsNoOtherKind` (the repeat answers failed and warns again); restored, green.
- mutation (review): the Try per kind removed in `Run`, re-observed after the throwing kind moved to `ZzInKindReconcile` → red: `CandidateReconcileTest.TestAKindThatThrowsInItsStepsThreeToSixStopsNoOtherKindAndNotStepSeven`; restored, green.
- Hermeticity check (review): with `Warns` always 1, one class run reddened only `TestAKindThatKeepsFailingWarnsOnceInSixHundredSeconds` and `TestAnErrorInStepOneOfOneKindStopsNoOtherKind`'s repeat arm; every later test passed. An open issue made by SQL with no analysis got no analysis from the product's minute task in 150 s.
- Confirm's follower check is numbered 3 in `ci/tier3/confirm.test.sh` since this pass (it was 4 above).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Part 1 of Story 10.7 is implemented. `Flow/Reconcile.cls` catches an error or exception per kind in step 1 (`Closing`) and in steps 3 to 6 (`Run`), so no kind stops another or step 7 (a step 2 error still stops the run). A run has an 8 s budget (`Spent`): once spent it starts no further kind and no further `Analyze`, and answers without error. A kind's warning, and the run's answer for its error, happen once per 600 s (`Warns`, `Forget`), with the memory in the change item job's private global, emptied by the new `Changes.OnInit`. The test plug-ins gain `zz-follow*` and `zz-shared*` subjects. AC 1 is pinned over HTTP in `approve.test.sh` and `confirm.test.sh` (check 4), AC 2 in `ApproveFlowTest` (addendum row E-144, `two_withdrawals_seconds=11`). The tier 3 timeout is 74 minutes (DW-121, term `tier3_keepstep`).

**Files changed.** `src/OcuDocket/Flow/Reconcile.cls` (per-kind errors, budget, warning rate), `Flow/Changes.cls` (`OnInit`), `Test/Product/CandidateKpiFixture.cls` (follow and shared subjects), `Test/Flow/ReconcileRulesTest.cls` and `Test/Flow/ChangesTest.cls` (tier 2 rules, `OnInit`), `Test/Tier3/Flow/ApproveFlowTest.cls`, `ConfirmFlowTest.cls`, `CandidateReconcileTest.cls`, `ReconcileTest.cls`, `ci/tier3/approve.test.sh`, `ci/tier3/confirm.test.sh`, `ci/tests/package-files.test.sh`, `.github/workflows/ci.yml`, and the addendum (row E-144). Footprint extensions: the addendum, `ci.yml`, `package-files.test.sh`. No contended path touched.

**Review.** 33 findings from four layers: high 0, medium 5, low 22, false 2, maybe-false 4. Patched (this pass): the unpinned `StartAnalyses` budget guard (new test), the unpinned step 1 throw and the `CloseDue` with one failing kind (one new test), the `OnInit` pin (new tier 2 test), and a class doc sentence. Deferred (2, in the frontmatter): kind starvation by a fixed order, and records the budget left unreached ageing toward `ReadyWithin`. Every rejected finding and its reason is in the Review Triage Log. Patched entries by verdict: medium 3, low 2.

**Verification.** Static checks, layers, signature, clock, catalogs, contract and steps checks: rc 0. Python unit tests: rc 0 (implement pass). Slot B compile of the changed classes: clean. On stack `s107`: all classes of the verification list green at implement; after the patches `ChangesTest` 26/26 and `CandidateReconcileTest` 16/16. `ci/tier.sh 2`: 82 classes, 781 methods, 13 scripts, 848 s, green. `ci/tier.sh 3`: 10 classes, 62 methods, 3 scripts, 1936 s (32.3 min), green. `ci/tests` sweep `[a-m]` and `[n-z]`: no RED line. `package-files`, `addendum` and `static-checks` tests: rc 0. Twelve mutations demonstrated red and reverted (eight at implement, four in review; `git status --short` showed only the intended changes). No stack of this run is left up.

**Follow-up review recommended: true.** Unverified risk: the three new `CandidateReconcileTest` methods and the `ChangesTest` method were written in the patch pass and no layer has read them; the budget test overrides the private `ReconcileKind` of `Reconcile` in a compiled test class.

**Residual risks.** The budget bound under a hung product (8 + 30 + 6 s) is inference, not measured. The `tier3_keepstep` term and the 74-minute timeout rest on local timings (inference for the hosted runner). A kind that alone uses the whole budget starves later kinds (deferred).
