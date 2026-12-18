---
title: "Story 17.7: Epic 17 burn-down"
type: 'bugfix'
created: '2026-12-10'
status: 'done'
baseline_revision: 'dcda12746f09c82f2cd7a2eb1613e8cf71937bf1'
baseline_commit: 'dcda12746f09c82f2cd7a2eb1613e8cf71937bf1'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-17-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [multiple-goals, oversized]
deferred:
  - summary: >-
      No test drives a CompleteCall whose job does not start (outcome failed) or a Pressed re-open that holds an applied record; only the not-ready refusal is pinned for EndUnmadeCall and the Pressed failed reply.
    evidence: |-
      Changes.Handle calls EndUnmadeCall for every CompleteCall outcome that is not applied; the job-not-started trigger (CompleteCall.Run, StartWithin) cannot be forced deterministically, and no test searched for it. Changing the condition to refused only, or dropping the applied half of the Pressed condition, leaves every test green.
    location: >-
      src/OcuDocket/Flow/Changes.cls:86, src/OcuDocket/Api/Decisions.cls:120
    severity: low
  - summary: >-
      Mutation lines still owed (Rule 19), not run for time: the never-overwrite guard of ChangesTest.TestACallCommandTheChangeItemRefusesLeavesAPressRecordThatHasAnOutcomeAsItIs, and the mirrored toHaveCount(1) change in humidity-task.spec.ts.
    evidence: |-
      The recorded mutations for AC 2 drop the whole EndUnmadeCall call or the Pressed line, and for AC 7 change the warehouse way only; the outcome guard (If record.Outcome '= "" Quit) and the humidity loop have no recorded red.
    location: >-
      src/OcuDocket/Flow/Changes.cls:EndUnmadeCall, web/browser/humidity-task.spec.ts:142
    severity: low
  - summary: >-
      The two stage settles add about 1 to 1.5 minutes each to a tier 3 run (3742 s locally, 12 classes, 76 methods, 8 scripts); the hosted tier 3 `timeout-minutes` term in the contended `ci.yml` and its pin in `ci/tests/package-files.test.sh` were not reviewed against the added time.
    evidence: |-
      The local run took about 62 minutes, and the repo's own rule doubles local time for the hosted runner. Whether the 127-minute budget still holds was not computed; a hosted run settles it. `ci.yml` is contended, so this pass could not move the term.
    location: >-
      .github/workflows/ci.yml:154, ci/tests/package-files.test.sh:469-478
    severity: medium (unverified)
  - summary: >-
      `MinimumDaysFlowTest.Stage` has the same shape as the two settled stages (stage, list, return with no settle) and `ci/tier3/minimum-days.test.sh` makes the same state-version check on its reads.
    evidence: |-
      Not measured: whether a record wiped by an earlier class can still be missing at that point. No red has been seen there.
    location: >-
      src/OcuDocket/Test/Tier3/Flow/MinimumDaysFlowTest.cls:Stage, ci/tier3/minimum-days.test.sh:134
    severity: low
---

<intent-contract>

## Intent

**Problem:** Epic 17 owns eight ledger entries that must end fixed or closed with evidence before the epic merges:
- DW-507: `Production.IsItemRunning` counts a waiting analysis as a job, so restarting OcuDocket Analysis fails after 60 s.
- DW-487: a CompleteCall that the change item refuses leaves its press record pending, so the press answers no-outcome and a later press is refused not-open.
- DW-484: the tier 3 minimum-days script and class stop when an earlier test left the recorded storm warning dead.
- DW-489: a first-run flake of `ApproveTest`.
- DW-502: the large-amount step has no origin guard on the read-only settled view.
- DW-536: `Reconcile.Records` holds four copies of the waiting rule and four of the issue table name.
- DW-311: a hosted `warehouse-task.spec.ts` red.
- DW-357: the press machinery has no shared home.

**Approach:** Each entry is fixed with a test that a named mutation turns red. Two are closed with measured evidence: DW-311, whose hosted run predates Story 17.0's fix, and DW-489 if the measured first runs stay green. The order is DW-507 first, then the list order, and DW-357 last as a separable block.

## Boundaries & Constraints

**Always:**
- **Grants.** Only these existing shared files may change:
  - `src/OcuDocket/Product/Production.cls` `IsItemRunning` (DW-507).
  - The press-record outcome in `src/OcuDocket/Flow/Changes.cls` (and `CompleteCall.cls`, doc comment only) (DW-487).
  - `src/OcuDocket/Flow/Reconcile.cls` `WaitingCondition`, `Records`, the two new Parameters and the class doc sentence on "the one definition" (DW-536).
- **Web.** `web/src/app/{decisions,strip,shell,settings}/**` are free paths.
- **Footprint extensions.** Report every other path the story edits, as listed under Design Notes.
- Constant SQL (U-130): SQL text is literals and same-class literal Parameters only. `python/tests/test_lots_source.py` stays green and unedited.
- Clock (AD-3): new timing uses `Core.Clock.Ticks()`. No new clock read in product code.
- ObjectScript: follow `.claude/rules/iris-mcp-objectscript-pre-write.md`.
- Tests: every test added or changed creates and removes its own state, and passes on a fresh stack in either order.
- Every tier 2 class still leaves 0 uncompleted analyses (`ci/tier.sh` gate).
- Each fix is demonstrated by its named mutation: back up to the scratchpad, observe red, restore with `cp` or by reloading the class, then check `git status --short` and `git diff --stat` are unchanged.

**Never:**
- Contended paths: `ci/install-tier.sh`, `ci/tests/install-tier-cli.test.sh`, `install.sh`, `ci/install-tier/lib.sh`, `ci/tests/addendum.test.sh`, `demo/**`, `.github/workflows/ci.yml`.
- Shared code outside the grants: any other existing `src/OcuDocket/Flow/**` class or method, `python/ocudocket/engine/**`, `contract/**`, `Core/Clock.cls`, `Product/{Client,Analysis}.cls` and `python/ocudocket_io/tables.py`. A need for any of them stops with `intent gap`, naming the file, method and change.
- `release/steps`, catalog strings, and new public text.
- The `ocu-approve-notice` selector.
- Rerunning a hosted job, or a rerun standing in for a fix.
- Editing `irislib/` or `irissys/`, or pasting their code.
- An unconditional restore in tier 3: it would move the tier 3 term pinned in contended `ci.yml`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| DW-507 restart while waiting | Shipping-rule decision raised; its analysis waits for its choice (uncompleted instance key under the item's `%Job` node) | `AfterInstall.StartAnalysis` returns OK, reports "STEP analysis restarted" within 30 s, and the item has a new job | Without the fix: error "did not start" after about 60 s |
| DW-507 real job only | Item stopped, only instance keys left | `IsItemRunning` = 0 | none |
| DW-487 refused call | Ready marker held away; press record written; CompleteCall sent | Command refused `not-open`; record `Outcome=failed`, `Code=""`, `EndedAt` set; no product call; no log entry; the API answers 200 `outcome: failed` within 10 s | none |
| DW-487 later press | After the case above, a second pending record and its CompleteCall row | `Analysis.NamedPress` answers 1, naming the second record | none |
| DW-487 record already ended | CompleteCall refused for a record that already holds an outcome | The record is unchanged | none |
| DW-487 applied call | Normal path | Unchanged: the record is ended by the Approve command | none |
| DW-536 fold | Each Records condition, on both tables | The same uids are selected as today (`ReconcileRecordsTest` unchanged) | Refusal by name unchanged |
| DW-484 dead warning | Recorded storm warning set `failed` (or withdrawn or settled) before the script or a tier 3 class | The stack is restored, then the script or class is green | Restore fails: FAIL naming the restore |
| DW-484 healthy warning | Warning listed or absent | No restore; the run is as today | none |
| DW-502 settled origin | `ApprovePress.asking()` set; `/log/decisions/<settled uid>` opened | No `ocu-large-amount-step`; the settled copy is drawn | none |
| DW-502 open origin (control) | The same state on `/decisions/<open uid>` | The step is drawn | none |
| DW-311 missing way | A way of task check 1 or 2 is not on the home view | The spec fails at that way's `toHaveCount(1)`, naming it | none |

</intent-contract>

## Code Map

**DW-507** (measured from code):
- `src/OcuDocket/Product/Production.cls`:
  - L163-168 `IsItemRunning` answers `+result.Next()` from `Ens.Util.Statistics:EnumerateJobStatus(name)`, so every row counts. The doc comment is at L162.
  - Callers: `StopItem` L120-139 polls once a second; `RestartItem` L148-160.
- `src/OcuDocket/Ops/AfterInstall.cls`: `StartItem` L192-211 calls `RestartItem(item, 60, …)`. `StartAnalysis` L142. The error text is `AnalysisMessage` "… did not start" (L30, L142-145).
- irislib facts (cite, do not paste):
  - `EnumerateJobStatus` walks the host monitor's `%Job` node (`^IRIS.Temp.EnsHostMonitor(ns,item,"%Job",key)`), with Job = `$Piece(key,":",2)`.
  - A real job's key is `sys:<pid>`, from `Ens.Job.Register`.
  - `Ens.Actor` registers an uncompleted BP instance under its bare id, so its Job column is empty.
  - `Ens.Director.RestartAutoAddedItem` filters the same way.
- Fix: return 1 only for a row whose `Job` is not empty. `AfterInstallTest.Jobs` (`src/OcuDocket/Test/Ops/AfterInstallTest.cls:187-202`) already filters this way. No `Quit` with a value inside `Try`.
- Test helpers:
  - `src/OcuDocket/Test/Api/ShippingRuleCase.cls`: `Raise()` L270, `Analyzing(kpi)` L230, `ClearDecision` L146, `ClearRaised` L187.
  - `AfterInstallTest.Jobs`/`AssertNewJob` L187-219.
  - `TestAnAnalysisItemThatRunsAlreadyIsRestarted` L233 (stays green).

**DW-487** (measured):
- `src/OcuDocket/Api/Decisions.cls` `Pressed`:
  - L96-125: `Press.Open`, then `CompleteCall` (`Target=id`), then `Gate.Send`.
  - L117-120: an outcome that is not applied answers `Press.Answer(record)`, which maps `""` to 503 no-outcome and `failed` to 500 internal (`Flow/Press.cls:70-79`).
  - L123-124: applied and failed answer 200 `PressAnswer`.
- `src/OcuDocket/Flow/Changes.cls`:
  - `Handle` L44-86: `'Admits(request, SavedCopy.IsReady())` gives refused `not-open`, and `CompleteCall` has `InstallOrder` 0.
  - `EndPress` L98-114 returns at once when `PressId=""`, which a CompleteCall always has.
- `src/OcuDocket/Flow/CompleteCall.cls:27-33` (`Run` jobs `DecisionsComplete.Run`).
- `src/OcuDocket/Flow/Refusal.cls:24-31` is the pattern: it ends a Target record and never overwrites an outcome.
- `Store/Press.cls` `End`/`Version`/`Pending` (L107-113). The doc L2-4 lists the writers of `End`.
- `Product/Analysis.cls:121` `NamedPress` counts pending targets. Read only.
- Tests:
  - `src/OcuDocket/Test/Api/DecisionsAreaTest.cls:518-550` `TestApproveAnswersAtOnceWhenTheChangeItemDoesNotRunTheCallCommand` pins today's bug (`503|no-outcome`, `Outcome ""`).
  - `src/OcuDocket/Test/Flow/ChangesTest.cls:436-457` holds the ready marker away (renames `SavedCopy.Folder()_"ready"`), and L457 pins that a Refusal's record stays pending.
  - `AnalysisTest.Planted`/`Called` plant pending records.
- Contract: `contract/decisions.json:1374-1410` allows an empty `sentence` and a null `logEntry`. Not edited.
- Screen: `web/src/app/decisions/approve-press.ts:125-127` shows `failed` as the failed press state. Unchanged.

**DW-536** (measured):
- `src/OcuDocket/Flow/Reconcile.cls`:
  - The class doc L29-30 says "the one definition".
  - `WaitingCondition()` L265-268 returns the literal; `IsWaiting` L271-274.
  - `Records()` L485-519 runs 8 `%ExecDirectNoPriv` literal statements. The waiting rule is copied at L494, L496, L504 and L506. `SC_Data.Issue` appears twice in each closing statement, at L498 and L508.
- `src/OcuDocket/Product/Issues.cls:18` `#IssueTable` = `"SC_Data.Issue"`. Its doc already says Records reads the table itself. Not edited.
- The constant rule, in `python/tests/test_lots_source.py`:
  - `constant()` (~L247) accepts literals joined by `_` and `..#Name` of a same-class literal Parameter.
  - The `PARAMETER` regex (~L194) has no `As TYPE`, so declare `Parameter X = "...";` with no type.
  - `ALLOWED["Flow/Reconcile.cls"] = 8`.
- Tests:
  - `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls`: L55 checks the literal. L296-321 reads method source through `%Dictionary.MethodDefinition` and counts 4 copies at L312-318.
  - `ReconcileRecordsTest.cls:91-112` is the runtime backstop. Unchanged.
- Consumers, unchanged: `Flow/Reconciler.cls:39`, `Ops/AfterInstall.cls:298`, and the tests `ReconcilerTest:313`, `ConfirmTest:168`. `ci/seams.txt` and `ci/signature.py` pin nothing in Reconcile.

**DW-484** (measured):
- `ci/tier3/minimum-days.test.sh:62-74` runs `MinimumDaysFlowTest.Stage()` first, with no restore.
- `src/OcuDocket/Test/Tier3/Flow/MinimumDaysFlowTest.cls` `Stage` L76-116 calls `CandidateKpiFixture.Load` at L87. That reaches `IssueKpiFixture.LoadHeads`/`ListRecorded` (`src/OcuDocket/Test/Product/IssueKpiFixture.cls:71-141`), which refuses a withdrawn, failed or settled warning (L126, L135).
- `IssueKpiFixture.RecordedState(.uid, .listedAt)` L147 reads the state.
- Precedent: `ci/tier2/settings.test.sh`:
  - `wait_status` L59-67.
  - The first restore L69-77.
  - `MinimumDaysTest.Quiet(.ran)`/`Wake(ran)` (`src/OcuDocket/Test/Flow/MinimumDaysTest.cls:106,121`), with a trap restore.
- The ledger's premise is corrected: no tier 3 script restores the tier stack today. Each restores its own stack (`listed$$`, …). Only "no earlier test leaves it dead" protects these runs.
- `ci/tier.sh`:
  - Tier 3 classes run sorted, one session each (L287-311), before the scripts.
  - The tier 3 term is pinned in `ci.yml:154`, and its equality in `ci/tests/package-files.test.sh:469-478`. Neither changes.
  - `ci/tests/tier.test.sh` pins `tier.sh`'s behavior.
- Restore cost: about 11 s, plus re-listing the recorded warning in about 40 s, paid only on the dead path.

**DW-489** (measured from history):
- `src/OcuDocket/Test/Flow/ApproveTest.cls`:
  - `OnBeforeAllTests` L135-156, `OnBeforeOneTest` L180-185, `OnAfterOneTest` L190-195, `Clean` L200-215.
  - `Clean` calls `RecomputeTest.Settle` (20 s; its status is dropped).
  - `TestALeaveAsIs…` L443-462; the recheck test with the unlisted case L475-506.
- Both named halves were fixed by 16.3 commits on this branch:
  - `98c3c29d`: `Clean` settles. The unlisted half.
  - `5a2a5620`: `ShippingRuleCase.SetMinimum` builds the shippable cube, pinned by `ShippingRuleTest.TestAWriteOfTheMinimumDaysBuildsTheShippableStockCubeAtTheDaysItHolds`. The leave-as-is half; spec-16-3 L589.
- No first-run red has been seen since; 17.3 measured 27/27. A reproduction needs the steps "1 2a" install, where the install lists the warning, so no recompute rebuilds the cube.

**DW-502** (measured from code):
- `web/src/app/decisions/decision-view.component.html:23-34`: `@if (press.asking(); as asking)` has no origin guard.
- `decision-view.component.ts`:
  - L87-88: 17.4's `carriedPress` is null for `settledOnly`.
  - `press.back()` runs on a uid change (L106-114), on stop (L115-117) and on destroy (L118-121).
- `decision-origin.ts:9-12`; `log/routes.ts:17-19` sets `settledOnly`.
- `approve-press.ts:50-104`: a root singleton; `asking` is set only by `approve()`.
- Not reachable in the app today: one outlet, and the old view's destroy clears `asking`. The guard is the UX rule "no asking step on a settled-only origin".
- Pins: `decision-detail-approve.spec.ts:137-170` (leave, stop, another uid); `log/settled-decision.spec.ts:398-450` (carried press only).

**DW-311** (measured from run 48419842525 and git):
- The hosted failure was `warehouse-task.spec.ts:119`: Next read "Check task 2…" for 30 s.
- That run's tree `47c96fa8` does not contain 17.0's fix `0ccd554a`. The tree's `task-steps.ts` has no `waysShown`/`stepDone`, and the same assertion is L121 at HEAD. There was no trace artifact.
- HEAD loops:
  - `web/browser/warehouse-task.spec.ts:107-120` still turns an unrendered way into a silent skip (`if ((await other.count()) === 0) continue;` L110).
  - `web/browser/humidity-task.spec.ts:139-152` does the same at L142.
- `web/browser/task-steps.ts:28-43` holds `waysShown`, `stepDone` and `complete`.
- `next-expiring.spec.ts:100-105` has the opt-in `OCD_SCREEN_CPU_RATE` CDP throttle.
- Modes: `--dashboards` runs `warehouse-task.spec.ts` (`ci/install-tier/dashboards.sh:89`, fresh and after a reset). `--offline` runs `humidity-task.spec.ts` (`ci/install-tier/offline.sh:214`).

**DW-357** (measured):
- The three root press services:
  - `decisions/approve-press.ts`: L50-168, with `refused` L30-32 and `stopped` L35-37.
  - `strip/confirm-press.ts`: L45-152.
  - `settings/settings-press.ts`: L40-105.
- Shared skeleton: `askingState`/`asking`, `pressed`, the epoch-gated `current`, `agree`/`back`/`clear`/`show`, the `send` prologue over `shell/press-lock.ts`, and `failed`, where `stopped` is handled before the epoch check, then `refused`, then no-answer. Settings has no asking step.
- Cross-area imports, production code:
  - `strip/confirm-press.ts:5-7`
  - `strip/confirm-notice.component.ts:3-5` (`ApproveNoticeComponent`, `decisionLogPath`, `HomeNoticeValue`)
  - `settings/settings-press.ts:4-5`
  - `settings/settings-panel.component.ts:4-6`
- Not free paths: `decision-count/decision-count.component.ts:3-5` and `log/decision-log.component.ts`, which import from `decisions/`.
- Conventions row "Shared screen components" (spine L573): the shell owns shared components and notices. No web gate polices area imports today.
- Baseline: `npx ng test` holds 347 tests across `decisions` 164, `strip` 92, `settings` 22, `log` 53, `shell/press-lock` 8 and `status-regions` 8 (log `<tmp>/claude-501/s/910604696282/scratchpad/e177plan/ngtest-verbose.log`).

## Tasks & Acceptance

**Execution (in this order):**

DW-507:
- [ ] `src/OcuDocket/Product/Production.cls` -- In `IsItemRunning`, loop over the rows and answer 1 only for a row with a non-empty `Job`. Correct its doc comment. -- DW-507
- [ ] `src/OcuDocket/Test/Ops/AnalysisRestartTest.cls` (new, extends `ShippingRuleCase`) -- One `Test…` method:
  - `Raise()`; poll `Analyzing` until the analysis waits.
  - Assert at least one uncompleted `OcuDocket_Product.Analysis` row.
  - Time `AfterInstall.StartAnalysis(.report)` with `Ticks()`. Assert the status is OK, `report` holds "STEP analysis restarted", the time is under 30 s, and there is a new job (reuse `AfterInstallTest.Jobs`).
  - Clean up with `ClearDecision`/`ClearRaised` so that 0 uncompleted analyses remain. -- DW-507

DW-487:
- [ ] `src/OcuDocket/Flow/Changes.cls` -- In `Handle`, after `EndPress`: when the request is a `CompleteCall` and its outcome is not `applied`, call a new private `EndUnmadeCall(request)`. It:
  - opens `request.Target` and does nothing when the record has no row or already holds an outcome (as `Refusal` does);
  - writes `Store.Press.Version(...)` and then `Store.Press.End(Target, "failed", "", .pressedAt)`;
  - adds no log entry and does not call `State.Counted`;
  - writes `$$$LOGWARNING`.
  
  Update the class docs of `Changes` (L10-11) and `CompleteCall` (L5), and the writer list in `Store/Press.cls` L2-4 (doc only). -- DW-487
- [ ] `src/OcuDocket/Api/Decisions.cls` -- `Pressed` L117-120: when the re-opened record's outcome is `failed` (or `applied`), answer `..Reply(..PressAnswer(press, ..RemainingOf(context)))`; otherwise answer `Press.Answer(record)`. Update the class doc L17-19. Confirm that `PressAnswer` handles a record with no log entry. -- DW-487
- [ ] `src/OcuDocket/Test/Api/DecisionsAreaTest.cls` -- Invert L518-550: expect 200, `outcome` `failed`, the record `failed`, an answer within 10 s, and the body valid against the contract. Then plant a second pending record and its CompleteCall row, and assert `Analysis.NamedPress` = 1, naming the second. Use a unique issue uid. -- DW-487
- [ ] `src/OcuDocket/Test/Flow/ChangesTest.cls` -- Two new `Test` methods. The first: with the ready marker held away, a CompleteCall whose `Target` is a pending record is refused `not-open`. The record ends `failed`, code `""`, with `EndedAt` set, and `SentSince` shows no product command. The second: a record that already has an outcome is unchanged. Keep L457 (Refusal stays pending) green. -- DW-487

DW-484:
- [ ] `ci/tier3/recorded-fresh.sh` (new, sourced, not a `.test.sh`) -- One function, `recorded_fresh <stack> <url> <scratch>`. It reads `IssueKpiFixture.RecordedState` in a session. When the state is withdrawn, failed or settled, it runs `ci/stack.sh restore` and waits for `/v1/status` 200 for up to 120 s (the `settings.test.sh` pattern). It prints one line naming what it did, and returns non-zero when the restore fails. -- DW-484
- [ ] `ci/tier3/minimum-days.test.sh` -- Source it and call it before step 0. FAIL with its line on non-zero. -- DW-484
- [ ] `ci/tier.sh` -- For tier 3 only, call `recorded_fresh` before each class session (L287-311). Update `ci/tests/tier.test.sh` if its fake stack asserts the session sequence. -- DW-484

DW-489:
- [ ] Diagnose on throwaway stacks (Verification, "DW-489 protocol"). If no first-run red appears in the 6 measured first runs, change no code. Record the evidence (the runs, commits `98c3c29d` and `5a2a5620`, and the negative-control mutation red) under Auto Run Result for adjudication. If a red appears, record the failing methods and assert texts. Fix at the cause in `ApproveTest.cls` (for example, `Clean` fails on a `Settle` give-up, or `OnBeforeAllTests` primes one recompute after `Load` and settles), and add the test that pins it, with a named mutation. -- DW-489

DW-536:
- [ ] `src/OcuDocket/Flow/Reconcile.cls`:
  - Add `Parameter WaitingSql = "state IN ('open', 'confirmed') AND (listedAt IS NULL OR listedAt = '')";` and `Parameter IssueTable = "SC_Data.Issue";`, both with no `As` type.
  - `WaitingCondition()` returns `..#WaitingSql`.
  - In `Records`, the 4 waiting statements use `_ ..#WaitingSql _`, and the 2 closing statements use `..#IssueTable` at each EXISTS.
  - Class doc L29-30: the one definition is `WaitingSql`, read through `WaitingCondition()`. -- DW-536
- [ ] `src/OcuDocket/Test/Flow/ReconcileRulesTest.cls` -- Replace the copy count (L312-318) with:
  - Records holds `..#WaitingSql` 4 times and the literal rule 0 times;
  - Records holds `..#IssueTable` 4 times and `SC_Data.Issue` 0 times;
  - "listedAt" (case-insensitive) appears exactly 8 times in Records (the select lists);
  - `$Parameter(Reconcile,"WaitingSql") = WaitingCondition()`;
  - `$Parameter(Reconcile,"IssueTable") = $Parameter("OcuDocket.Product.Issues","IssueTable")`. -- DW-536

DW-502:
- [ ] `web/src/app/decisions/decision-view.component.ts` + `.html` -- Add `stepAsking = computed(() => this.origin?.settledOnly ? null : this.press.asking())` (the 17.4 `carriedPress` pattern) and bind it at html L23. Extend the doc comment's settled-only sentence. -- DW-502
- [ ] `web/src/app/decisions/decision-detail-approve.spec.ts` -- Under "a press that asks first", add three cases:
  - (a) Open the step on `/decisions/<open uid>`, then navigate to `/log/decisions/<settled uid>` with `log` in the features. Expect the copy drawn, no step, `asking()` null, and no `approveDecision` call.
  - (b) With no view mounted, `TestBed.inject(ApprovePress).approve(<open example>, <asksFirst option>)`, then open `/log/decisions/<settled uid>`. Expect no `ocu-large-amount-step`, and the copy drawn.
  - (c) Positive control for (b): the same state on `/decisions/<open uid>` draws the step. -- DW-502

DW-311:
- [ ] `web/browser/warehouse-task.spec.ts` L110 and `web/browser/humidity-task.spec.ts` L142 -- Replace the silent `continue` with `await expect(other, '<the way> is on the home view').toHaveCount(1)`. Both specs install with these ways (confirm this on the stack first). Move the `OCD_SCREEN_CPU_RATE` opt-in throttle from `next-expiring.spec.ts:100-105` into one exported helper in `web/browser/task-steps.ts`. Use it in all three specs; it stays off unless the variable is set. -- DW-311

DW-357 (last; separable; the first to leave if the lead trims):
- [ ] `web/src/app/shell/press/` (new):
  - The shared press parts: `refused`, `stopped`, `PressView`, `HomeNoticeValue` and `decisionLogPath`.
  - The `ocu-approve-notice` component, moved from `decisions/` with its CSS. The selector is unchanged. `spoken.css` stays where `option-block` reads it, or moves with a re-export.
  - One base for the press skeleton (`pressed`/epoch/`current`/`show`/`failed`, in today's order: stopped, epoch, refused, no-answer), and one asking layer that `ApprovePress` and `ConfirmPress` extend. `SettingsPress` uses the base. -- DW-357
- [ ] `decisions/approve-press.ts`, `strip/confirm-press.ts`, `settings/settings-press.ts` -- Extend the base. Keep only what differs (outcome handling, block shapes, guide events). -- DW-357
- [ ] `decisions/{approve-press,home-notice,option-block.component,decision-log,approve-notice.component}.ts` -- Leave one-line re-exports, so `decision-count/`, `log/` and every spec stay unedited. Re-export the classes, never copy them, so the DI tokens stay the same. -- DW-357
- [ ] `strip/{confirm-press,confirm-notice.component}.ts`, `settings/{settings-press,settings-panel.component}.ts` -- Import from `../shell/press/`. -- DW-357
- [ ] `web/tools/area-imports.test.mjs` (new; picked up by `node --test tools/`) -- Fails, naming the file and line, when a non-spec, non-gallery file under `src/app/strip` or `src/app/settings` imports from `../decisions/`, or one under `src/app/shell` imports from an area folder. -- DW-357

**Acceptance Criteria:**
- AC 1 (DW-507): Given a decision whose analysis waits for its choice on a tier 2 stack, when `AfterInstall.StartAnalysis` restarts OcuDocket Analysis, then it reports "STEP analysis restarted" within 30 s with a new job. The class leaves 0 uncompleted analyses.
- AC 2 (DW-487): Given the change item refuses a CompleteCall (ready marker absent), when the Approve is pressed, then the API answers 200 with `outcome: failed` within 10 s. The press record is `failed`, and a later press finds exactly one pending candidate.
- AC 3 (DW-536): Given the folded `Reconcile`, when `ReconcileRulesTest`, `ReconcileRecordsTest` and `python/tests/test_lots_source.py` run, then all pass. The waiting rule and the issue table are each written once in `Reconcile.cls`, and the issue table equals `Issues.#IssueTable`.
- AC 4 (DW-484): Given the recorded storm warning set `failed` on a stack, when `ci/tier3/minimum-days.test.sh` runs, or `recorded_fresh` followed by `MinimumDaysFlowTest`, then each passes after one restore. With the warning listed, no restore happens.
- AC 5 (DW-489): Given 6 first runs of `ApproveTest` (fresh "1 2a" stack, 2 reloads; fresh default stack, 2 reloads), when each runs as the first class, then either all are green and the negative control is red, which is the evidence for closing, or every red found is fixed and pinned by a named mutation.
- AC 6 (DW-502): Given `ApprovePress.asking()` set, when a settled decision opens from the log, then no large-amount step is drawn. On an open origin the same state draws it.
- AC 7 (DW-311): Given the hardened loops, when `--dashboards` and `--offline` run on the release tree, then `warehouse-task.spec.ts` and `humidity-task.spec.ts` pass, fresh and after a reset. A missing way fails at the way, not 30 s later at the Next line.
- AC 8 (DW-357): Given the refactor, when the full `npx ng test`, `node --test tools/` and the gallery run, then every existing press spec passes unedited, the count is the baseline plus only the new cases, and no non-spec file in `strip/` or `settings/` imports from `../decisions/`.

### Review Findings

Code review 2026-12-10 (stage cr-1; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 4 of 4 ran). Rule 15 fields: severity | fix-risk | footprint | spec-status.

- [x] [Review][Patch] The once-before-the-first-class restore is not pinned: the fake tree holds one tier 3 class, so a restore before each class, or after it, also gives one restore; whether the classes still run after a restore is not checked either (medium | low: the case only | in-story | clear) [ci/tests/tier.test.sh:370-389]
- [x] [Review][Patch] `tier.test.sh` leaks one `http.server` process per run: `$!` is the subshell of the backgrounded `cd && python3` list, so the trap kills the subshell and not the server (8 orphans seen on this host) (medium | low | in-story | clear) [ci/tests/tier.test.sh:369]
- [x] [Review][Patch] `AnalysisRestartTest`'s waiting gate opens on any uncompleted analysis while the KPI has no issue yet (`Analyzing` answers 0 with no issue), so on a stack that holds another waiting analysis the restart can run before this decision's analysis exists (Rule 19 hermeticity) (medium | low | in-story | clear) [src/OcuDocket/Test/Ops/AnalysisRestartTest.cls:31]
- [x] [Review][Patch] `recorded-fresh.sh`'s header says it runs "before each tier 3 class" and finds "the stack.sh two folders up"; it runs once, before the first class, and the fallback is `ci/stack.sh`, one folder up (low | low | in-story | clear) [ci/tier3/recorded-fresh.sh:2-7]
- [x] [Review][Patch] After a failed restore `ci/tier.sh` still runs every tier 3 script on the stack it could not make fresh, and reports a second FAIL for the 0 methods; the weather check above it exits at once (low | low | in-story | clear) [ci/tier.sh:301-306]
- [x] [Review][Patch] `recorded_fresh`'s wait for the status call after a restore is not observed: the local server answers 200 from the first request, so a helper that does not wait stays green (low | low | in-story | clear) [ci/tier3/recorded-fresh.sh:30-42]
- [x] [Review][Patch] `EndUnmadeCall` does not count the press toward the restore instant (Design Notes 1), and no test asserts it: adding `State.Counted(pressedAt)` leaves every test green (low | low | in-story | clear) [src/OcuDocket/Test/Flow/ChangesTest.cls]
- [x] [Review][Patch] `ChangesTest` leaves the `OcuDocket_Flow.CompleteCall` rows of its call commands (issue `zz-no-such-issue...`); `DecisionsAreaTest` deletes its own (low | low | in-story | clear) [src/OcuDocket/Test/Flow/ChangesTest.cls:OnAfterAllTests]
- [x] [Review][Patch] `Decisions.Pressed` holds the "applied or failed answers PressAnswer, else Press.Answer" rule twice, in two forms; its not-applied copy's `applied` half has no test (DW-549 (b)) (low | low | in-story | clear) [src/OcuDocket/Api/Decisions.cls:118-127]
- [x] [Review][Patch] The headers of `warehouse-task.spec.ts` and `humidity-task.spec.ts` do not name `OCD_SCREEN_CPU_RATE`, which they now read through `throttleCpu` (low | low | in-story | clear) [web/browser/warehouse-task.spec.ts:25, web/browser/humidity-task.spec.ts:28]
- [x] [Review][Defer] DW-484's guard covers only `minimum-days.test.sh`: `MinimumDaysFlowTest` inside the tier 3 class loop (8th of 12, after `CandidateReconcileTest` and `FailTest`, which use the recorded fixture) and `approve.test.sh`/`confirm.test.sh` (which stage through `CandidateKpiFixture.Load`) still start from whatever an earlier tier 3 test left; the call before the first class cannot fire, because `ci/tier.sh` always brings up a fresh stack whose install listed the warning (medium, reachability unverified: no tier 3 run has shown it since the class loop was sorted | med | out-of-footprint for the two scripts | spec-bound for the class loop, lead constraint 5) [ci/tier.sh:297-306, ci/tier3/approve.test.sh:75, ci/tier3/confirm.test.sh:58] — deferred: `occurrence` on DW-484 for its adjudication; settled by a tier 3 run in which an earlier class leaves the warning dead
- [x] [Review][Defer] `ChangesTest.SendCallNotReady` repeats the hold-the-ready-marker-away block that `TestTheRefusalCommandIsRefusedWhileTheInstanceIsNotReadyAndIsNeverAnInstallCommand` holds inline, and the same block is in `ConfirmTest` and `DecisionsAreaTest` (Rule 2, weak reason) (low | med: unifying it rewrites four existing tests | in-story | clear) [src/OcuDocket/Test/Flow/ChangesTest.cls:481] — deferred: DW-551 `wontfix-accepted`, more than a two-way door
- [x] [Review][Defer] `AwaitWeather`'s guard and wait have no behavioral pin: tier 2 stacks run step 0 (no weather item), so `TestTheClassWaitsFor...` runs only the bound and the call-site check there, and inverting the guard stays green; the fix shows only on a steps "1 2a" first run (low | med | in-story | clear) [src/OcuDocket/Test/Flow/ApproveTest.cls:197-201] — deferred: DW-552 `wontfix-accepted`

Rejected (verdict, reason):
- false: the restore races the weather item's first feed (edge) — tier stacks run step 0 only (`release/steps` = `0`; `WeatherItem.Step` = 1), so no weather item runs there.
- false: `recorded_fresh` should read the state again after the restore (blind) — the saved copy is captured after the install's wait until every candidate is listed (AD-12), so a restore brings back a listed warning (inference).
- false: AC 7 is not demonstrated (auditor) — both hardened specs passed on a fresh step 1 stack and the warehouse red was observed (handoff 1); the `--dashboards`/`--offline` runs are the lead's smoke, as the Auto Run Result says.
- false: edits outside the grants (auditor, info) — `Api/Decisions.cls`, `Store/Press.cls` and the web files are listed footprint extensions, none is shared code, and the lead's constraint 6 covers the settled view.
- low: the 120 s give-up of the status wait is untested (blind) — needs a test-only knob and a case; the give-up prints its line and returns non-zero.
- low: `AwaitWeather` gives up silently after 90 s or a 20 s settle (blind, edge) — dev stacks with steps 1 and 2a only; failing the class instead would add a failure mode on a feed that never comes.
- low: `AwaitWeather` keys on `InstallEnded`, so after a `ci/stack.sh restore` an older feed may satisfy it (auditor, edge) — maybe-false: depends on whether the saved copy holds a feed header; dev stacks only.
- low: `Settle(0, ...)` counts stale queued headers from history (edge) — maybe-false; the same `Settle(0)` is the class's existing `Clean` pattern.
- low: `AwaitFeed` across local midnight (`Ticks` is `$ZHorolog`) loops until a feed (edge) — a 90 s window a day with no feed coming; `Core/Clock.cls` is shared code.
- low: `DecisionsAreaTest` reads `answer.data.outcome` on an error body, and `data.effect`/`data.moved` without a type check (edge) — the method is red either way (an error in place of an assertion).
- low: `ReconcileRulesTest.Count` loops forever on an empty needle (edge) — every needle is a non-empty literal or `WaitingCondition()`.
- low: `EndUnmadeCall` logs its warning after an `End` that errored (edge) — the error is logged on the line before; `End` fails only on a record it cannot open or save.
- low: a `Gate.Send` error leaves the record pending and answers no-outcome (edge, claim) — the existing no-outcome path for a call that never reached the change item; DW-487 covers a call the change item answered.
- low: the spec text still says 962 methods and a per-class restore, and the frontmatter `deferred` list predates QA (auditor) — spec text, not code; the Verification lines are corrected below, and DW-549/DW-550 hold the deferred items for the lead's adjudication.
- low: the `ApproveTest` call-site check was observed on slot C, not in a run (auditor) — the predicate was evaluated on the compiled `OnBeforeAllTests` and on `OnAfterAllTests` (1 and 0).
- not a finding: DW-357 not started (lead constraint 7); AD-12's "applied or failed" count against the uncounted unmade press (the lead's spec-gate ruling, and the owner-fixed "Nothing is restored while nothing has changed").

### Rework 1 (lead smoke, 2026-12-10)

- [x] [Smoke] DW-553 (HIGH, red twice in a full `ci/tier.sh 3`): `ci/tier3/approve.test.sh` check 4, "the reads carry 1796915047-129 and 1796915047-129, the answer 1796915047-128" — something moves the state version after the applied Approve answers. Red on 1c6ed398 (11:08Z) and again on the story tree with the review patches (lead run 2026-12-10T15:03Z-16:06Z, log `<tmp>/claude-501/s/423686950931/scratchpad/t3-17-7-run2.log`; approve.test.sh is the first script, after the 12 tier 3 classes; "recorded warning: none or unreadable, no restore"). It passes alone on a fresh stack from the same tree and passed in full tier 3 runs on f7a37b9c and after 17.3, so a tier 3 class (or a 17.7 change such as the refused-CompleteCall outcome, `IsItemRunning`, or the DW-484 restore path) leaves work that bumps the state after the answer. Diagnose by measurement (run the 12 classes then approve.test.sh on one throwaway stack, read what wrote the state version between the answer and the reads), fix the cause (never loosen the check), and pin it with a named, demonstrated mutation. The fix is proven by a full `bash ci/tier.sh 3` with every check green.
- [x] [Smoke] Report under `## Auto Run Result` what moved the state (the writer and the class or change that left it), the fix, and the full tier 3 result (classes, methods, scripts, seconds).

### Review Findings (rework 1 re-review)

Code review 2026-12-10 (stage cr-2, the rework `dcda1274..HEAD`; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 4 of 4 ran). Rule 15 fields: severity | fix-risk | footprint | spec-status.

Checklist: DW-553 is fixed. The check is unchanged (`ci/tier3/approve.test.sh:163`: both reads must carry the answer's version). The fix is in test staging only: `ReconcileTest.SettleCandidates`, called at the end of `ApproveFlowTest.Stage` and `ConfirmFlowTest.Stage`. No product or shared file changed. The proof on the final tree is the lead's re-smoke full tier 3.

- [x] [Review][Patch] `TestTheSettleOfTheCandidatesLeavesNothingForARecomputeToRaise` depends on the plug-in the method before it left planted. It sorts last in its class and `OnAfterOneTest` does not unplant, so in a class run its settle also writes and raises `zz-test-decision__all` (Rule 19 hermeticity) (medium | low: one line | in-story | clear) [src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls:637]
- [x] [Review][Patch] The same test wiped the real `pack-first-list__all` record at its end even when it had found it there. Tier 3 classes 2 to 4 (`CandidateIssueTest`, `CandidateReconcileTest`, `ConfirmFlowTest`) then started without it, the DW-553 precondition; before, the first class to wipe it was `DecisionFlowTest` (Rule 19 hermeticity) (medium | low: two lines | in-story | clear) [src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls:639,654]
- [x] [Review][Patch] `SettleCandidates`' doc said it waits until the timer "would queue none for a record that waits to be listed". `Reconciler.Immediate` covers open waiting records and due failures only, not confirmed waiting records or issue closes (low | low: doc | in-story | clear) [src/OcuDocket/Test/Tier3/Flow/ReconcileTest.cls:73-80]
- [x] [Review][Patch] Stale headers: the `ApproveFlowTest` class header did not name the new test, its wipe of a real record or its need for the supplied dataset; the headers of `approve.test.sh` and `confirm.test.sh` described the stage without its settle (low | low: doc | in-story | clear) [src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls:26, ci/tier3/approve.test.sh:8, ci/tier3/confirm.test.sh:8]
- [x] [Review][Patch] `ConfirmFlowTest.Stage`'s settle call had no mutation line, and the Approve one was a predicate read on slot C, not a red run (Rule 19, a LOW closed in this pass) (low | low | in-story | clear) [`## Verification`] — both were run on `e177c`; see "Mutations run in code review (rework 1 re-review)"
- [x] [Review][Defer] The settle adds tier 3 time against the hosted budget: `approve_stage_seconds` went from 65 to 122. 2 x 3742 s = 124.7 min, and x 2.1 (the top hosted factor in `ci.yml`'s comment) = 131.0 min, against `timeout-minutes: 131` (`ci.yml:154`; the frontmatter deferral's "127" is the install-probes job's figure). `ci.yml` is contended (medium | low | out-of-footprint | clear) [.github/workflows/ci.yml:154] — deferred: occurrence on DW-571 (routed, burndown) with these figures
- [x] [Review][Defer] The two call sites are pinned by a substring of the `Stage` body, so a commented-out or misplaced call stays green. The scripts' state-version checks run the settle only when an earlier class wiped the pack list's record: `approve.test.sh` after `PackFirstListFlowTest`, and `confirm.test.sh` never in tier 3 order, because `approve.test.sh` writes the record back first. A wipe before each stage would make both checks run it every time, but it adds about a minute per script to a budget at its limit (DW-571) (low | med | in-story | clear) [src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls:655-658] — deferred: DW-573 `wontfix-accepted`, reopen_if a state-version check of either script is red with both reads one version past the answer

Rejected (verdict, reason):
- false: the settle pushes the `--log` restage in `decision-log.spec.ts` past the 240 s session kill of `web/browser/stack.ts` (edge, auditor, gap). Measured on `e177c`, shaped like the `--log` stack (steps "0 1 2a", then `Stage(3, 1)`): after a `ci/stack.sh restore`, the restage took 88 s with the settle and 104 s without it. The stage's own work already writes and lists the pack list's record there (`pack found=1`, `Immediate()` 0 in both runs), so the settle has nothing to wait for. Earlier local restages took 69 to 126 s.
- low: the new test needs the supplied dataset and does not skip on another one (blind, edge, gap). Tier stacks install the supplied dataset. On another dataset the test fails, as `PackFirstListFlowTest`'s `Guard` does, and the class header now names the need. A skip would add a guard for a case no tier runs.
- low: `Stage` counts the listed records before the settle, not after (blind). The full tier 3 kept every staged decision open and listed. A settle that withdrew one would turn the presses that follow red at once. A re-count would add a loop to both stages.
- false: `Settle(0)` fails every stage on a stale reconcile header (edge, gap). An unprocessed Reconcile header means the change item's queue holds it, and that would hold the presses too. "No reconcile pending, of any age" is what the settle must establish before a press.
- low: when the gate's wait ends first, `ReconcileOutcome` answers OK with outcome none, so the loop runs on and the worst case is 40 x 125 s, not 200 s (edge). The loop is still bounded, and a change item that slow fails the stage's own listing loop first. A branch for it adds code for a failure that is already loud.
- low: an open unlisted record of a kind with no loaded declaration keeps `Immediate()` at 1, and the stage fails after its budget naming no record (edge). Theoretical: the fixtures purge their own kinds, and the product timer reads the same predicate. It would be real if a class unloaded a declaration and left an open unlisted record of its kind.
- low: the triage's "the error names the unlisted record" is wrong, since the message gives the seconds only (edge). This is spec text. Naming the record needs a query that `Immediate()` does not expose.
- false: the fix compensates at the stages instead of where the record is wiped (auditor). A stage that creates its own precondition is the hermetic shape Rule 19 asks for; the wiping classes clean up their own product state.
- reject: the diagnosis text conflicts with itself ("about half of the runs" against "every time"; blind, auditor). This is spec narrative, and the fix holds either way because it settles before every stage.
- reject: Design Notes' footprint list and the Files line do not name the three tier 3 test files (auditor). That is a spec edit; the lead lists them as footprint extensions.
- reject: the final tree has not run a full tier 3 (auditor). The lead's re-smoke runs full tier 2 and tier 3.
- not a finding: `MinimumDaysFlowTest.Stage` has the same shape (gap). That is DW-572, already filed.

## Spec Change Log

- 2026-12-10 (lead, rework 1): re-opened after the lead smoke; full tier 3 red again on approve.test.sh's state-version check (DW-553), so it is a story HIGH, not a flake. stop-buying.test.sh's own install took a second attempt in the same run while the lead ran six install-tier modes beside it (host load); it is re-judged in the re-smoke's full tier 3, run alone.

## Review Triage Log

### 2026-12-10 — Review pass
- verdicts: 36 findings — high 0, medium 4, low 7, false 5, maybe-false 0 (the rest are descriptive notes of the intent auditor, or findings counted as one row each below)
- findings:
  - `[medium]` `[patch]` blind: a restore between tier 3 classes would wipe the earlier classes' results from the instance and fail the verdict — `ci/tier.sh` read: `unit_verdict` reads `%UnitTest_Result` of the same instance after all classes, and `restore` returns the instance to its saved copy. Patched: `recorded_fresh` runs once before the first class (before `first` is read); `ci/tests/tier.test.sh` expectations moved to the tier-level line.
  - `[low]` `[reject]` blind: no two-class restore case in `tier.test.sh` — moot after the patch above (one restore, before any class).
  - `[low]` `[reject]` blind/edge: unreadable recorded state, hard-coded `sam:ocudocket`, `minimum-days.test.sh` failure branch untested, stale port, double failure reporting, port race of the local server — documented "no restore" behavior or test-only noise; `recorded_fresh` retries the status call for 120 s and the old behavior failed at the stage anyway.
  - `[low]` `[reject]` blind/edge: `EndUnmadeCall` may meet a late job that sends an Approve — rare (job started after StartWithin); the Approve then ends the record applied, so the stored outcome converges; the early API answer is the failed one the epic fixes.
  - `[false]` `[reject]` edge: `EndUnmadeCall` needs a lock — the change item runs one job, and the handler is serial; the record check and the end are one call of that job.
  - `[low]` `[reject]` edge: the warning is logged although `End` may have errored — the error is logged on the line before; diagnosis is unaffected.
  - `[low]` `[reject]` blind: long comment lines in `Decisions`, `Changes`, `Store/Press` — cosmetic.
  - `[low]` `[reject]` blind/edge: `DecisionsAreaTest` `answer.data.outcome` on an answer with no data, and its final DELETE not guaranteed — a failing run shows an error rather than an assertion; the test is green on the path pinned.
  - `[false]` `[reject]` blind/edge/gap: `AnalysisRestartTest` waiting gate may pass on another analysis — every tier 2 class starts at 0 uncompleted analyses (the `ci/tier.sh` gate), so `Uncompleted() > 0` after `Raise()` is this decision's analysis; no post-clear count is asserted because the tier gate owns AC 1's "0 left".
  - `[medium]` `[patch]` blind/edge: `AnalysisRestartTest` leaves state when `Raise()` fails — patched: `ClearDecision` on that path.
  - `[false]` `[reject]` edge: `AnalysisRestartTest` ClearDecision not in a Try — a thrown assert helper is a framework error; no state beyond the cleared decision.
  - `[medium]` `[patch]` gap/edge: the `AwaitWeather` call site in `OnBeforeAllTests` is unpinned — patched: a source assertion in `TestTheClassWaitsFor...` (MethodDefinition of `OnBeforeAllTests` holds `..AwaitWeather()`), mutation line recorded.
  - `[low]` `[reject]` blind: `AwaitWeather` timing and header-retention fragility, a long-running stack sees `FeedSeen` true at once — the wait covers only the first minute after an install, which is the flake's window; bounds 1.5 and 5 s are for a 2 s wait.
  - `[medium]` `[defer]` gap: the failed CompleteCall (job not started) and the `applied` half of `Pressed` have no test — cannot be forced deterministically; deferred (low).
  - `[low]` `[defer]` gap: three mutation lines missing (outcome guard, humidity loop; live cases and tier 2 gate now recorded) — the two owed ones need a stack and the lead's smoke; listed under `deferred`.
  - `[medium]` `[patch]` gap: the tier 2 case of `tier.test.sh` could pass with no tier 2 run — patched: it also requires a `DebugRunTestCase` session; its mutation is recorded.
  - `[low]` `[reject]` gap/blind: `tier.test.sh` is not self-contained (host python3, port race) — the repo's other cases already use host tools; see the port note above.
  - `[low]` `[reject]` gap/edge: `warehouse-task.spec.ts` `hasText` substring match for two ways — both specs pass on a fresh step-1 stack; a double match would be a product defect worth the red.
  - `[low]` `[reject]` edge: `stepAsking` draws `press.asking()` of another uid — unchanged behavior; one outlet, and the old view's destroy clears `asking` (spec: unreachable today).
  - `[low]` `[reject]` edge/claims: DW-357 not started — recorded in Design Notes as "not started: time", the lead routes it.
  - `[low]` `[reject]` edge: `EndUnmadeCall` could end the record twice with an Approve — see the late-job row.
  - Intent audit (descriptive; 7 divergence notes: files outside the grant list, API answer 503 to 200, DW-311/DW-489 changed in code, DW-487/DW-484/DW-489/DW-502/DW-536 tests at an internal surface): `[false]` `[reject]` — every file is a listed footprint extension in the spec; the 200 failed answer is the spec's decision 1; the DW-311 and DW-489 evidence is in Design Notes and Verification; the surfaces are the ones the spec's Verification names.


### 2026-12-10 — Review pass (rework 1, DW-553)
- verdicts: 20 findings — high 0, medium 2, low 16, false 1, maybe-false 1 (the intent auditor's descriptive notes are one row, rejected)
- findings:
  - `[medium]` `[patch]` blind/gap: the `SettleCandidates` calls in `ApproveFlowTest.Stage` and `ConfirmFlowTest.Stage` (the fix's site) are unpinned; the new test calls the helper directly — patched: two call-site source assertions (the `AwaitWeather` pattern), mutation line recorded; this also gives `ConfirmFlowTest.Stage` its pin.
  - `[low]` `[patch]` gap: the new test never asserts its precondition (the wiped record), so a `Wipe` that stops wiping makes it vacuous — patched: `Row().found = 0` before the settle.
  - `[low]` `[reject]` gap: the helper's error branches and the closing `Settle(0)` have no named mutation — they fail the stage loudly, and a mutation of each needs a stack run for a branch the full tier 3 already crosses.
  - `[medium]` `[defer]` blind/gap: the tier 3 CI time budget is not checked against the added 1 to 1.5 minutes per stage — `ci.yml` is contended; listed under `deferred` (medium, unverified).
  - `[low]` `[defer]` gap: `MinimumDaysFlowTest.Stage` has the same shape — not measured; listed under `deferred`.
  - `[low]` `[reject]` blind/edge: `SettleCandidates` ignores the reconcile's outcome and loops to the 200 s limit with a vague message — the error is still raised and names the unlisted record; a branch for the outcome adds code for a failure the stage already reports.
  - `[low]` `[reject]` blind: an extra `Hang 5` after the last poll — 5 s on a path that already failed.
  - `[low]` `[reject]` blind/edge: the new test ends with `Wipe`, leaving the record wiped for later classes — that is the state every class sequence leaves today and what the stages now settle; every later Approve or Confirm stage settles it.
  - `[low]` `[reject]` blind: the claim "with the fix the same precondition passes" rests on one run — the full tier 3 and the new test's method run both passed, and the cause is deterministic once the record is wiped (reproduction every time without the fix).
  - `[low]` `[reject]` blind: the spec text names a scratchpad log path — the Rework 1 item the lead wrote names the same kind of path; the path is in a tracked planning document, not code.
  - `[maybe-false]` `[reject]` blind/auditor: a first Approve on a real install with a missing candidate record shows the same 128 to 129 drift to a client — would need an install with a wiped record; the check is a tier 3 script on a staged stack, and the spec's Design Notes read AD-9/AD-10 as "the state moves once per change"; if real it would be low (the reads converge).
  - `[low]` `[reject]` edge: the settle passes when a candidate is failed with cause product (`Immediate()` is 0), then the press's recompute re-opens it — theoretical: the analysis is ready within `ReadyWithin` on the tier stack, and the new test asserts the row is listed.
  - `[low]` `[reject]` edge: `Immediate()` answers 0 when no head object is loaded or a table is unreadable — the stage lists its own heads first and fails on "only N of M listed"; the pack list row is asserted listed in the new test.
  - `[low]` `[reject]` edge: `Settle(0)` counts stale reconcile headers of earlier classes — the same `Settle(0)` is `Clean`'s existing pattern; the 20 s wait is the bound.
  - `[low]` `[reject]` edge: the closing `Wipe` of the new test races a late analysis or reconcile — the settle ended with `Settle(0)` and a listed row before the version read; nothing is queued at the `Wipe`.
  - `[low]` `[reject]` edge: the new test assumes the pack list's record is wiped and the only writer is the settle, mid-class — the test now asserts the wipe first; the class's other tests restore their own rows in `OnAfterOneTest`.
  - `[low]` `[reject]` edge/gap: the new test relies on the supplied dataset and the KPI — `Guard()` and the class's `OnBeforeAllTests` prepare the instance; the method passed alone on a fresh stack.
  - `[low]` `[reject]` edge: the worst-case stage time grows by about 3.5 minutes, unbounded in the scripts — the poll budget is a default parameter (40 polls, 200 s); a slow run ends in the helper's named error, not a hang.
  - `[low]` `[reject]` edge/claims: the spec's "no class leaves work running" and "a press moves the state once" are stated as guaranteed — the text is a measurement of this stack; the check is what keeps it honest.
  - Intent audit (descriptive; the fix is in test staging, the pin is at the class level, the product is unchanged): `[false]` `[reject]` — the diagnosis in the spec names the cause by measurement (a real candidate record that an earlier class wipes and the Approve's reconcile writes after its answer), so the product path bumps the state once per change as designed; the test is the place that must leave nothing for the first press to raise.

## Design Notes

**ADs:**
- AD-3: clock; durations with `Ticks()`.
- AD-7: the reconciler is the only issue caller; `listedAt`.
- AD-9 and AD-10: press record, outcomes and the change item.
- AD-12: restore.
- AD-22: tiers, and restore-first for clean state.
- AD-23: one owner per area; `ci/stack.sh` only.
- AD-15: no new text.
- The Conventions row "Shared screen components".

No AC contradicts an AD. The reading of AD-9/AD-10 for DW-487 is below.

**F-13:** The routed decision-sheet answers (DW-507, DW-487, DW-484, DW-489, DW-357) were checked against the ADs and the contended paths. No task edits a contended path. `ci/install-tier.sh` is only run.

**Decided in-stage:**
1. **DW-487, no log entry, not counted.**
   - AD-9 asks for a failed press "with a log entry" only after the product was called: the issue is spent and the candidate fails. Here the product was never called and the candidate stays open.
   - `Changes.Handle` already ends an uncoded failure `failed` with no entry, so AD-10's "failed, with the log entry" is read as "with the entry when there is one".
   - Nothing changed, so `State.Counted` is not called: the press does not hold off the demo reset.
   - The answer becomes the 200 `failed` that the epic context fixes for a failed press. This needs `Api/Decisions.cls`, which is not shared code and not contended (a footprint extension).
   - The lead may veto this reading at the spec gate.
2. **DW-484, conditional restore.** The AC's "start from a restore" is met as "never start from a dead recorded warning". An unconditional restore costs about 1 minute per run, twice on the hosted runner, and would move the tier 3 term pinned in contended `ci.yml`. One helper serves the script and the tier 3 class loop (Rule 2), because a class cannot restore its own stack from inside IRIS.
3. **DW-507, empty Job only.** The filter excludes the measured cause (bare instance ids). Ghost "Dead" rows from `MarkDeadJobs` are left as they are: they are unmeasured, and no failure has been seen.
4. **DW-536, two Parameters inside the grant.** The routed fix is "one Parameter each", so the Parameters and the doc sentence belong to the granted fold. `IssueTable` stays a literal in Reconcile because the constant rule refuses another class's parameter. A test pins it equal to `Issues.#IssueTable`; that is one definition per class, pinned.
5. **DW-502, guard added though unreachable today.** The UX rule says a settled-only origin shows no asking step. The guard follows 17.4's `carriedPress`. Test (b) creates the state by hand and says so.
6. **DW-311, closed as a pre-fix occurrence, plus hardening.** The root cause of the hosted red is already fixed on this branch by `0ccd554a`. Making the skip loud turns any future recurrence into a diagnosable red at its cause.

**Size (for the lead):** this is at the upper edge of one story. DW-357 is about 200-250 lines of web refactor, with its own gate and browser modes. If the lead trims, DW-357 is the first to leave; its tasks touch no file the other entries touch. Proposed order otherwise: DW-507, DW-487, DW-536, DW-484, DW-489, DW-502, DW-311, DW-357.

**Rule 2 (extend, don't copy):**
- `IsItemRunning` reuses `AfterInstallTest.Jobs`'s filter rule.
- `EndUnmadeCall` follows `Refusal`'s "never overwrite" rule.
- `recorded_fresh` is the one copy of `settings.test.sh`'s restore-and-wait for tier 3. `settings.test.sh` itself is unchanged: it always restores.
- `stepAsking` extends 17.4's `carriedPress` pattern.
- `shell/press/` removes the press skeleton copies.
- The CPU throttle moves into `task-steps.ts` as one copy.

**Integration (Rules 1/2):**
- New module: `shell/press/`. Its consumers in this story are `ApprovePress`, `ConfirmPress` and `SettingsPress`, and the decisions, strip, settings and gallery specs render through them (AC 8).
- `recorded_fresh` consumers: `minimum-days.test.sh` and `ci/tier.sh` (AC 4).
- Consumes: `PressLock`, `ShippingRuleCase`, `IssueKpiFixture.RecordedState`, `ci/stack.sh restore`.
- Consumed-by: Epic 22/23 press-bearing views (`shell/press/`); later tier 3 classes (`recorded_fresh`).

**Ledger inbox (Rule 17):** none declined.
- DW-507: AC 1 and its tasks.
- DW-487: AC 2.
- DW-536: AC 3.
- DW-484: AC 4.
- DW-489: AC 5.
- DW-502: AC 6.
- DW-311: AC 7.
- DW-357: AC 8.

**Footprint extensions (report):** outside `web/src/**/log/**`, not contended, not shared code:
- `src/OcuDocket/Api/Decisions.cls`
- `src/OcuDocket/Store/Press.cls` (doc only)
- `src/OcuDocket/Test/{Ops/AnalysisRestartTest,Api/DecisionsAreaTest,Flow/ChangesTest,Flow/ReconcileRulesTest}.cls`, and `Flow/ApproveTest.cls` only if DW-489 reproduces
- `ci/tier3/recorded-fresh.sh`, `ci/tier3/minimum-days.test.sh`, `ci/tier.sh`, `ci/tests/tier.test.sh`
- `web/browser/{warehouse-task,humidity-task,next-expiring}.spec.ts`, `web/browser/task-steps.ts`
- `web/tools/area-imports.test.mjs`
- `web/src/app/{decisions,strip,settings,shell}/**`, as listed

The granted shared files are `Product/Production.cls`, `Flow/Changes.cls`, `Flow/CompleteCall.cls` and `Flow/Reconcile.cls`.

**DW-357: not started: time.** The lead's hard stop (owner hold 2026-12-10T11:30Z) left no room for the press-base refactor, its gate and its browser modes after the other seven entries; no half-done code exists. DW-357's tasks and AC 8 are untouched, and no file they name was edited. The lead routes it.

**DW-489 diagnosis (17.7 handoff 1; the evidence is the runs, not the ledger's text):**
- The first run of `ApproveTest` on a fresh "1 2a" stack (before any code change) failed one method: `TestADecisionThatIsNotOpenOrIsNotADecisionIsRefusedAndNothingIsWritten`, assert "settled: the state version did not move". It was not one of the two halves that 16.3's commits `98c3c29d` and `5a2a5620` fixed.
- Cause: the weather item (steps "1 2a") makes its first attempt about 8 s after the install ends. The one `OcuDocket.Flow.Feed` it queues writes an event, moves the state version and queues a reconcile. The class starts right after the stack comes up, so a test that compares the version could run while the feed ran (message headers: a `Feed` header 3 s after the class began). The same window opens after a `reload`, which starts the weather item again. A stack with only step 0 has no weather item and no such window.
- Fix: `ApproveTest.AwaitWeather` (called at the end of `OnBeforeAllTests`) waits, when a weather source is set and the weather item runs, for a feed created at or after `Config.InstallEnded()` (`AwaitFeed`/`FeedSeen`, 90 s at most), then settles the feed and every reconcile (`RecomputeTest.Settle(0, ...)`). New test `TestTheClassWaitsForTheWeatherItemsFirstFeedBeforeItsFirstTest` (tier 2 roster 961 -> 962 with `AnalysisRestartTest` +1 and `ChangesTest` +2).
- First runs of `ApproveTest` (each the first class on its stack; e177 on `$S/t177`): "1 2a" fresh, before the fix: RED (above). "1 2a" after `reload`, before the fix: green, 27/27 (the feed landed before the first test that compares the version). After the fix: "1 2a" fresh 28/28 green, after `reload` 28/28 green twice; default steps fresh 28/28 green, after `reload` 28/28 green twice. Run times about 2 min each.
- Negative control of the ledger's second half (`ShippingRuleCase.SetMinimum` without `BuildShippable`, on a fresh "1 2a" stack): NOT red (28/28 green). With the fix the feed's recompute runs before the first test and builds the shippable cube, so the control no longer reaches the leave-as-is test. Recorded as measured; that half stays pinned by `ShippingRuleTest.TestAWriteOfTheMinimumDaysBuildsTheShippableStockCubeAtTheDaysItHolds`.
- A `1 2a` stack leaves one uncompleted analysis (the real stop-buying decision, raised by the feed's recompute and waiting for its choice) after `ApproveTest` and before it alike; the tier 2 gate judges a class by its own change, so this is not a leak of the class.

**DW-484 observation (healthy path):** on a "1 2a"-free default stack, `ci/tier3/minimum-days.test.sh` with the warning listed prints "recorded warning: listed, no restore" and passes (rc 0, 0 FAIL). On an e177 that had run the mutation reloads of `Production`/`Changes`/`Reconcile` in place and then the class `MinimumDaysFlowTest`, two later script runs failed with `internal` on the follower reads (the web processes of that stack, not the helper, which had answered "no restore"); a fresh stack passes. Not seen on a stack with no in-place recompile.

## Verification

**Setup:**
- `S` is the implementing session's scratchpad. Export `TMPDIR=$S`. No `rm` of computed paths.
- Each command is its own foreground call with `timeout: 600000`, and its output goes to `$S/<name>.log; echo rc=$?`. When the harness moves a call to the background, wait for its notice and start nothing stateful meanwhile.
- Release tree with the working tree:
  - `GIT_INDEX_FILE=$S/idx git read-tree HEAD && GIT_INDEX_FILE=$S/idx git add -A && T=$(GIT_INDEX_FILE=$S/idx git write-tree)`
  - `bash ci/release-tree.sh $S/t177 --ref "$T"`
- Throwaway stack: `OCD_STACK_CAP=8 bash ci/stack.sh up --name e177 --from $S/t177` (add `--env 'OCUDOCKET_STEPS=1 2a'` where stated). Use `bash ci/stack.sh reload|restore|info|down --name e177`. Run one stack at a time, and take it down before the full tiers.
- Running class C: `printf '%s\n' 'Set ^UnitTestRoot="/tmp/ocd-unit"' 'Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")' 'Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")' Halt | bash ci/stack.sh session --name e177 SC > $S/C.log 2>&1`. Read the totals as `ci/tier.sh`'s `unit.cos` does. After each class, read `SELECT COUNT(*) FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0` and expect 0.
- Slot C, compile only: `iris_server_info` on `ocudocket-slot-c` (2026.1, web 52862), then `iris_doc_load` and `iris_doc_compile` in `SC` for each changed class.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/clock.py check && bash ci/static-checks.sh` -- exit 0.
- (loop) `bash ci/tests/python-unit.test.sh > $S/py.log 2>&1; echo rc=$?` -- rc=0, including `test_lots_source.py`.
- (loop) Slot C compile of `Production`, `Changes`, `CompleteCall`, `Reconcile`, `Decisions`, `Store.Press` and the changed tests -- clean.
- (loop) On e177 (default steps), one class per call: `OcuDocket.Test.Ops.AnalysisRestartTest`, `OcuDocket.Test.Ops.AfterInstallTest`, `OcuDocket.Test.Product.ProductionTest`, `OcuDocket.Test.Flow.ChangesTest`, `OcuDocket.Test.Api.DecisionsAreaTest`, `OcuDocket.Test.Flow.ReconcileRulesTest`, `OcuDocket.Test.Flow.ReconcileRecordsTest`, `OcuDocket.Test.Product.AnalysisTest`, `OcuDocket.Test.Flow.ApproveTest` -- all green, 0 uncompleted after each. Then the same list reversed on a fresh e177.
- (loop) DW-484 on e177:
  1. Run `LoadHeads` in a session.
  2. `UPDATE SC_Data.OcuHumidPeriod SET state='failed' WHERE kind='storm-warning' AND source='recorded-sample'`.
  3. `OCD_TIER_STACK=e177 OCD_TIER_URL=<url from info> OCD_TIER_ROOT=$PWD bash ci/tier3/minimum-days.test.sh > $S/md.log 2>&1; echo rc=$?`. Expect rc=0, and the log names one restore.
  4. Set the warning failed again, source the helper, call `recorded_fresh`, then run class `OcuDocket.Test.Tier3.Flow.MinimumDaysFlowTest`. Expect it green.
  5. Run the script once more with the warning listed. Expect rc=0 and "no restore".
- (loop) DW-489 protocol, one class per call, each run as the first class:
  - Fresh e177 `--env 'OCUDOCKET_STEPS=1 2a'`: `ApproveTest`, then `reload`, `ApproveTest`, then `reload`, `ApproveTest`. Then `down`.
  - Fresh default e177: the same 3 first runs.
  - Record per run the failed methods and assert texts, and the run time.
  - Negative control: on a fresh "1 2a" e177, load a scratch `ShippingRuleCase` whose `SetMinimum` does not call `BuildShippable`. Expect `TestALeaveAsIs…` red on the first run. Reload the original class.
- (loop) `cd web && npx ng test --watch=false --include='src/app/decisions/**/*.spec.ts' > $S/u-dec.log 2>&1; echo rc=$?`, then the same for `strip`, `settings`, `shell` and `log` -- rc=0 each.
- (loop) `cd web && node --test tools/ > $S/tools.log 2>&1; echo rc=$?` and `cd web && npm run lint && npx ng build > $S/build.log 2>&1; echo rc=$?` -- rc=0.
- (once) `cd web && npx ng test --watch=false > $S/ngall.log 2>&1; echo rc=$?` -- rc=0. The total is the baseline (measure it first, before any web edit) plus only the new DW-502 cases.
- (once) `bash ci/tests/web.test.sh > $S/web-test.log 2>&1; echo rc=$?` and `bash ci/tests/tier.test.sh > $S/tiert.log 2>&1; echo rc=$?` -- rc=0.
- (once) Install tier on `$S/t177`, each its own call: `bash ci/install-tier.sh --tree $S/t177 --dashboards`, then `--offline`, then `--log`, then `--screen`, then `--decisions`, then `--settings`, each to its own log -- 0 FAIL each. `--screen`, `--decisions` and `--settings` are for DW-357 and DW-502.
- (once) Long: `bash ci/tier.sh 2 > $S/tier2.log 2>&1; echo rc=$? >> $S/tier2.log` (about 35 min). Expect `PASS tier 2: 99 classes, 963 methods, 17 scripts` (what `bash ci/tier.sh 2 --list` prints, after DW-489's pinning method and QA's `ChangesTest` case; corrected in code review) and rc=0. Then `bash ci/tier.sh 3 > $S/tier3.log 2>&1; echo rc=$? >> $S/tier3.log` (about 60 min): rc=0, `12 classes`, `8 scripts`. Poll the log tail with short calls.
- (once) `git diff --name-only HEAD` lists only the Tasks' and footprint paths. `docker compose ls -a | grep ocd-epic-17` is empty.

**Shared surfaces:**
- The tier 2 roster: 98 classes and 958 methods → 99 and 963 (`AnalysisRestartTest` +1, `ChangesTest` +3, `ApproveTest` +1).
- `AfterInstallTest` (the restart of OcuDocket Analysis).
- The `ci/tier.sh` tier 2 uncompleted-analysis gate (Story 17.5), and `ci/tier.sh` calling `recorded_fresh` once, before the first tier 3 class, with `ci/tests/tier.test.sh` pinning it.
- `ApproveTest`, the tier 3 minimum-days script and class.
- `DecisionsAreaTest`'s not-ready Approve case (inverted).
- `ChangesTest`'s Refusal-stays-pending pin.
- `ReconcileRulesTest`/`ReconcileRecordsTest`, and `test_lots_source.py` `ALLOWED`.
- `decision-log.spec.ts`/`settled-decision.spec.ts` (the read-only settled view).
- `warehouse-task.spec.ts`, `humidity-task.spec.ts`, `next-expiring.spec.ts` and `web/browser/task-steps.ts`.
- The press specs: `decisions/decision-detail-approve`, `decisions/press-deadline`, `strip/strip-confirm`, `strip/press-deadline`, `settings/settings-panel`, `log/settled-decision`, `shell/status-regions*`, and the gallery `components/{decision-detail,press-deadline,settings,strip}.spec.ts`.
- The web component spec total, and the `ocu-approve-notice` selector (unchanged).

No `expected/`, contract, menu, catalog or install-tier mode list changes. The tier 3 term in `ci.yml` is unchanged. Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19):** load a scratch copy over the stack's or slot's class, or `cp` a backup for web files; observe red; restore; check `git status --short` and `git diff --stat` unchanged. Record each as `mutation: <change> → <red test>`.
- AC 1: `IsItemRunning` body back to `Quit +result.Next()` → `AnalysisRestartTest` red ("did not start" after about 60 s).
- AC 2: drop the `EndUnmadeCall` call → the `ChangesTest` new method red (record `""`) and `DecisionsAreaTest` red (503 `no-outcome`, `NamedPress` 2). Revert `Pressed` L117-120 only → `DecisionsAreaTest` red (500 `internal`).
- AC 3: write the literal rule back at the L506 statement → `ReconcileRulesTest` red (count 3 against 4). Add `AND listedAt <> 'x'` after `..#WaitingSql` → red (listedAt 9 against 8). Set `Reconcile.#IssueTable` to `"SC_Data.Issues"` → the equality pin red.
- AC 4: `recorded_fresh` treats every state as fresh → `minimum-days.test.sh` red with "not staged: … is failed", and `MinimumDaysFlowTest` red after the helper.
- AC 5: the negative control above (`SetMinimum` without `BuildShippable`) → `TestALeaveAsIs…` red on a first run.
- AC 6: `stepAsking` reads `press.asking()` without the `settledOnly` check → case (b) red; (c) stays green. Delete `this.press.back()` on destroy → case (a) red.
- AC 7: delete `await waysShown(page);` in the warehouse loop and run `warehouse-task.spec.ts` on a step-1 stack (`ci/stack.sh up --name e177 --from $S/t177 --env 'OCUDOCKET_STEPS=1'`, with the `OCD_SCREEN_*` variables as `ci/install-tier/dashboards.sh:89` sets them) with `OCD_SCREEN_CPU_RATE=6`, 3 times → red at the way's `toHaveCount(1)`. If it stays green 3 of 3, record "not reproduced at rate 6", and use the product control instead: remove `guide.report(GUIDE_EVENT.taskTwoAnswered, …)` in `next-expiring-check.component.ts:91` → red at the Next line.
- AC 8: restore `import { refused, stopped } from '../decisions/approve-press'` in `strip/confirm-press.ts` → `area-imports.test.mjs` red, naming the file and line. Swap the `stopped`/epoch order in the base's `failed` → `strip-confirm.spec.ts` or `decision-detail-approve.spec.ts` red.

**Mutations run in handoff 1 (Rule 19; each restored, `git status --short` unchanged):**
- mutation: `Production.IsItemRunning` counts any row (`Set found = 1`, as `Quit +result.Next()`) -> `AnalysisRestartTest.TestAnAnalysisThatWaitsForItsChoiceDoesNotKeepTheItemFromRestarting` red ("did not start" after 60.19 s, no new job).
- mutation: `Changes.Handle` without the `EndUnmadeCall` call (change item restarted) -> `ChangesTest.TestACallCommandTheChangeItemRefusesEndsItsPressRecordFailedWithNoProductCall` red (record not failed, no end instant) and `DecisionsAreaTest.TestApproveAnswersFailedAtOnceWhenTheChangeItemDoesNotRunTheCallCommand` red (not 200 failed, `NamedPress` not 0 then 1).
- mutation: `Decisions.Pressed` without the failed/applied reply line -> `DecisionsAreaTest.TestApproveAnswersFailedAtOnceWhenTheChangeItemDoesNotRunTheCallCommand` red (not 200 failed).
- mutation: the 4th waiting statement of `Reconcile.Records` written with the literal rule -> `ReconcileRulesTest.TestTheFiveCallersUseTheOneWaitingRuleAndHoldNoListedAtCondition` red (4 `..#WaitingSql` expected, literal rule 0 expected, "listedAt" count).
- mutation: `AND listedAt <> 'x'` added after `..#WaitingSql` -> the same test red (listedAt count 10 against 8).
- mutation: `Reconcile.#IssueTable` = `"SC_Data.Issues"` -> the same test red (equality with `Issues.#IssueTable`).
- mutation: `recorded_fresh` treats every state as fresh (warning set failed, `minimum-days.test.sh` on e177) -> red "the stack was not staged: ... is failed", rc 1.
- mutation: the same change run against `ci/tests/tier.test.sh` -> 4 FAIL lines (withdrawn, failed and settled record 0 restores; the failed-restore case).
- mutation: `AwaitFeed` loop disabled (`While 0 &&`) -> `ApproveTest.TestTheClassWaitsForTheWeatherItemsFirstFeedBeforeItsFirstTest` red ("the wait lasts for the seconds given (.000112)").
- mutation: `stepAsking` without the `settledOnly` check -> `decision-detail-approve.spec.ts` case (b) red, (a) and (c) green. mutation: `this.press.back()` removed from the destroy hook -> case (a) and the existing "view is left with the step still open" test red.
- mutation: the warehouse loop without `await waysShown(page);` at `OCD_SCREEN_CPU_RATE=6`, 3 runs on a step-1 stack -> green 3 of 3: "not reproduced at rate 6" (the product control, removing `guide.report(taskTwoAnswered)`, needs a web rebuild and is left to the lead). Instead, mutation: the way's text changed to one that is not on the page -> `warehouse-task.spec.ts` red at the way's `toHaveCount(1)` ("the way "Supplier performance KPI" is on the home view", Expected 1, Received 0). Both hardened specs pass on a fresh step-1 stack, so both ways are on the home view.

**Mutations run in the review pass (Rule 19):**
- mutation: `recorded_fresh` restores for every state (`listed`, `open`, empty too) -> `ci/tests/tier.test.sh` red on the three "restores nothing" cases (listed, open, missing).
- mutation: the tier 3 gate in `ci/tier.sh` replaced by `if true` -> `ci/tests/tier.test.sh` red on "tier 2 reads the recorded warning or restores".
- mutation: `OnBeforeAllTests` of `ApproveTest` without the `..AwaitWeather()` call -> the call-site assertion of `TestTheClassWaitsForTheWeatherItemsFirstFeedBeforeItsFirstTest` is false (the same predicate read on `OnAfterAllTests`, which lacks the call, answers 0; read on the compiled `OnBeforeAllTests`, 1; checked on slot C, the class itself not run there).

**QA stage (re-run on stack `e177q`, default steps; test file changed (QA): `src/OcuDocket/Test/Flow/ChangesTest.cls`):**
- DW-550, a defect found and fixed in the pin: `TestACallCommandTheChangeItemRefusesLeavesAPressRecordThatHasAnOutcomeAsItIs` stayed green with the never-overwrite guard removed, because `before` still held the record object and a second `%OpenId` in the same process answers that same object, which the change item's job does not refresh. The test now sets `before = ""` after it reads `was`.
- mutation (QA): `Changes.EndUnmadeCall` without `|| (record.Outcome '= "")` (the guard removed, change item restarted) -> before the fix `ChangesTest` stayed green; after it `TestACallCommandTheChangeItemRefusesLeavesAPressRecordThatHasAnOutcomeAsItIs` red ("the record is unchanged").
- DW-549 (a), added: `TestACallCommandThatFailsWhenRunEndsItsPressRecordFailedWithNoCode`, with the generated `ZzChangeUnmade` (a CompleteCall whose Run returns an error, as when its job does not start). It stands in for the failed job start; the `Job ... ::StartWithin` line itself is not run by it.
- mutation (QA): `Changes.Handle` calls `EndUnmadeCall` only when `outcome = "refused"` (not `'= "applied"`) -> `TestACallCommandThatFailsWhenRunEndsItsPressRecordFailedWithNoCode` red (record not failed, no end instant); the not-ready test stays green.
- mutation (QA, DW-550) `web/browser/humidity-task.spec.ts` `toHaveCount(1)` in place of `continue`: (argued) it needs the install-tier `--offline` run (a fresh step 1 stack with its network cut). The line is the same construct as the warehouse spec's, whose red at `toHaveCount(1)` was observed in handoff 1 (the way's text changed to one not on the page); with a way text not on the page the humidity loop fails the same assertion at that line, where `continue` skipped it.
- DW-549 (b), not added: the Pressed re-open that holds an `applied` record (`Decisions.Pressed`, the `(press.Outcome = "failed") || (press.Outcome = "applied")` line) needs the record to be ended `applied` by an Approve between the press record's start and the refused CompleteCall's `EndUnmadeCall` (milliseconds). It would take a seam in `Pressed` (the call class read from a Parameter, so a test could send a call that ends the record applied first and is then refused) or a poller job in the test that wins that race. Both are more than 40 lines or change product source; the lead closes it with a probe.
- Runs on `e177q` (one class per call, ApproveTest first on the fresh stack): `ApproveTest` all passed; `AnalysisRestartTest` passed; `ChangesTest` 29 methods passed (28 before, plus case (a)); `DecisionsAreaTest` 23 passed; `ReconcileRulesTest` 18 passed; 0 uncompleted analyses after each; `bash ci/tests/tier.test.sh` rc 0. The tier 2 roster is now 99 classes and 963 methods (`ChangesTest` +1; the lead's `ci/tier.sh 2 --list` check is owed).

**Mutation run in rework 1 (Rule 19; DW-553; stack `e177r`, restored by `ci/stack.sh reload`, `git status --short` unchanged by it):**
- mutation: `ReconcileTest.SettleCandidates` without its recompute (the `Gate.Send` of `Recompute` replaced by an applied outcome, in place on the stack) -> `ApproveFlowTest.TestTheSettleOfTheCandidatesLeavesNothingForARecomputeToRaise` red (three asserts: the pack list's record is not written and listed, "a recompute after the settle writes nothing", "the state version did not move").
- reproduction without the fix: with the pack list's record wiped (`PackFirstListFlowTest.Wipe`, what that class leaves) `ci/tier3/approve.test.sh` on the unfixed tree fails check 4 every time ("the reads carry ...-129 and ...-129, the answer ...-128"); with the fix, the same precondition passes (`approve_fails=0`, reads and answer carry ...-26 after the stage's own moves). `confirm.test.sh` passes the same way.
- mutation (review pass): the `SettleCandidates` call removed from `ApproveFlowTest.Stage` (compiled on slot C, the working copy restored with `cp`) -> the call-site assertion of `TestTheSettleOfTheCandidatesLeavesNothingForARecomputeToRaise` is false (the predicate read on the compiled `Stage` answers 0, against 1 unmutated; read on `Plant` and `ConfirmFlowTest.Unstage`, which lack the call, 0). The method ran green on a fresh stack with the precondition assert (the pack list's record is wiped) and both call-site asserts: 1 test, 11 asserts passed, 53 s.

**Mutations run in code review (rework 1 re-review; Rule 19; stack `e177c` from the review's working tree, taken down after; the working tree was never mutated, `git status --short` unchanged by them):**
- mutation: in place on `e177c`, the `SettleCandidates` call of `ApproveFlowTest.Stage` replaced by `Set sc = 1` and that of `ConfirmFlowTest.Stage` by `Quit 1` (class text set and compiled in a session) -> `ApproveFlowTest.TestTheSettleOfTheCandidatesLeavesNothingForARecomputeToRaise` red on exactly its two call-site asserts ("...ApproveFlowTest.Stage settles the candidates", "...ConfirmFlowTest.Stage settles the candidates"; 12 of 14 asserts passed); the two classes reloaded from the working tree and compiled -> the method green, 14 of 14.
- Runs on `e177c`: the whole `ApproveFlowTest` class after a restore (the new test last, after a test that planted the plug-in): 5 of 5 methods, 167 of 167 asserts, 327 s, the pack list's record left listed (it was there before the test), 0 uncompleted analyses. The new method alone with the record wiped first: 14 of 14 asserts, the record left wiped, 0 uncompleted. `--log`-shaped staging (steps "0 1 2a", then `Stage(3, 1)`, as `ci/install-tier/log.sh` and the restage of `decision-log.spec.ts` do): after a `ci/stack.sh restore`, 88 s with the settle and 104 s without it (`Immediate()` 0 and the pack list's record written and listed in both).
- Also: slot C compile clean for `ApproveFlowTest` and `ReconcileTest`; `ci/static-checks.sh` rc 0; `ci/tests/python-unit.test.sh` rc 0 (1112; one earlier run was red on `test_agreement` while another worktree's dataset fetch held a `.part` file in the shared host cache, and green on the re-run).

**Mutations run in code review (Rule 19; each reverted, `git status --short` and `git diff --stat` unchanged; product mutations made on stack `e177r` only):**
- mutation: `ci/tier.sh` also calls `recorded_fresh` before each tier 3 class -> `ci/tests/tier.test.sh` red on the three dead-state cases (more than the one restore line `restored first=0 classes=0`).
- mutation: `recorded_fresh` returns at once after the restore, without waiting for the status call -> `ci/tests/tier.test.sh` red on the three dead-state cases (status at each class `down down`, the fake answers two seconds after the restore).
- mutation: `ci/tier.sh` goes on after a failed restore (no `exit 1`) -> `ci/tests/tier.test.sh` red on "a restore that fails fails tier 3 at once" (a `unit tests:` verdict is read).
- mutation: `Changes.EndUnmadeCall` also calls `State.Counted(pressedAt)` -> `ChangesTest.TestACallCommandTheChangeItemRefusesEndsItsPressRecordFailedWithNoProductCall` and `TestACallCommandThatFailsWhenRunEndsItsPressRecordFailedWithNoCode` red ("and the press is not counted toward the restore instant").
- mutation (AC 1, re-run after the gate was tied to the decision's waiting issue): `Production.IsItemRunning` counts every row -> `AnalysisRestartTest` red ("did not start", 60.29 s, no new job).
- `tier.test.sh` server: the old `(cd ... && python3 ... & echo $!)` left one `http.server` per run (8 orphans on this host); after `--directory`, four runs left none.

**Runs in code review:** slot C compile clean for `Api.Decisions`, `Test.Ops.AnalysisRestartTest`, `Test.Flow.ChangesTest`. On `e177r` (default steps, the working tree): `AnalysisRestartTest` 1/1, `ChangesTest` 29/29 (no `zz-no-such-issue` call row left), `DecisionsAreaTest` 23/23 (the unmade-call method's 16 asserts passed), 0 uncompleted analyses after each; `e177r` taken down. `ci/tests/tier.test.sh` rc 0 (66 PASS), `ci/static-checks.sh` rc 0, `ci/tests/python-unit.test.sh` rc 0 (1112), `npm run lint` rc 0, `npx ng test` 907/907, `test_lots_source.py` 15/15.

**Runs in handoff 1:** slot C compile clean for `Production`, `Changes`, `CompleteCall`, `Reconcile`, `Decisions`, `Store.Press`, `Api.Area` (a stale dependency on the slot), `ApproveTest`, `AnalysisRestartTest`, `ChangesTest`, `DecisionsAreaTest`, `ReconcileRulesTest`. On e177 (default steps), in this order and then reversed: `AnalysisRestartTest` 1/1, `AfterInstallTest` 15/15, `ProductionTest` 4/4, `ChangesTest` 28/28, `DecisionsAreaTest` 23/23, `ReconcileRulesTest` 18/18, `ReconcileRecordsTest` 2/2, `AnalysisTest` 15/15, `ApproveTest` 28/28: all green, 0 uncompleted after each (the "1 2a" case above aside). `ci/tests/tier.test.sh` rc 0 (66 PASS, with 8 new cases), `ci/tests/python-unit.test.sh` rc 0, the (loop) static checks rc 0, `npx ng test` 907/907, `node --test tools/` 288/288, `npm run lint` rc 0, `ci/tier.sh 2 --list`: 99 classes, 962 methods, 17 scripts; tier 3: 12 classes, 8 scripts. DW-484 on e177: script with the warning failed -> one restore, rc 0; `recorded_fresh` then `MinimumDaysFlowTest` 1/1 green; script with the warning listed -> "no restore", rc 0.

## Auto Run Result

Status: done
Blocking condition: none

Summary: DW-507 (`IsItemRunning` counts a row with a Job only), DW-487 (`EndUnmadeCall` ends the press record of an unmade CompleteCall failed; `Pressed` answers 200 failed), DW-536 (two Parameters, one waiting rule, one table name), DW-484 (`recorded_fresh`, sourced by `minimum-days.test.sh` and once by `ci/tier.sh` before the first tier 3 class), DW-489 (reproduced on a fresh "1 2a" first run; fixed with `ApproveTest.AwaitWeather`), DW-502 (`stepAsking`), DW-311 (loud `toHaveCount(1)`, shared `throttleCpu`) are done. DW-357 is not started: time.

Files: `Product/Production.cls`, `Flow/{Changes,CompleteCall,Reconcile}.cls`, `Api/Decisions.cls`, `Store/Press.cls` (doc), `Test/Ops/AnalysisRestartTest.cls` (new), `Test/Flow/{ApproveTest,ChangesTest,ReconcileRulesTest}.cls`, `Test/Api/DecisionsAreaTest.cls`, `ci/tier.sh`, `ci/tier3/recorded-fresh.sh` (new), `ci/tier3/minimum-days.test.sh`, `ci/tests/tier.test.sh`, `web/browser/{task-steps.ts,warehouse-task,humidity-task,next-expiring}.spec.ts`, `web/src/app/decisions/decision-view.component.{ts,html}`, `decision-detail-approve.spec.ts`. Footprint extensions beyond the grants are those listed under Design Notes.

Review: 4 patches applied (tier 3 restore once before the first class; `AnalysisRestartTest` cleans up on a failed raise; `ApproveTest` call-site pin; tier 2 case needs a run); 2 deferred (low); every other finding rejected with its reason in the triage log. Follow-up review: false.

Verification: static checks, python-unit (1112), `ci/tests/tier.test.sh` (66 PASS), `ng test` 907, `node --test tools/` 288, lint, the per-class runs on e177 in both orders, DW-489's six first runs (handoff 1). Owed to the lead's smoke: `ci/tier.sh 2` (expect 99 classes, 962 methods, 17 scripts), `ci/tier.sh 3`, the install-tier modes `--dashboards --offline --log --screen --decisions --settings`, `ng build` as its own run, `bash ci/tests/web.test.sh`, a rerun of `AnalysisRestartTest` and `ApproveTest` on a stack after the review patches (they compile clean on slot C), and the AC 7 product-control mutation.

Rework 1 (DW-553), what moved the state: the real job candidate `pack-first-list__all`. `PackFirstListFlowTest.Wipe` removes its record and issue, and none of the three classes after it (`ReconcileTest`, `WeatherWarningTest`, `WithdrawTest`) runs a recompute, so `approve.test.sh` starts with no such record while `Stage` lists only its own `zz-` records. The first recompute after the classes is the Approve's: it writes the record (inside the answer's version 128), and the reconcile the Approve queues starts its analysis, which writes its `issueUid` (`Reconcile.StartAnalyses`, changed 1) and moves the state to 129 within about 0.3 s of the answer, in the window of the two reads. Measured on `e177r` (12 classes, then the script, with a sampler that dumped the head rows and the outcome of each change message at each state change): the row is absent at 127 and appears at 129 with its `issueUid` and no `listedAt`, the listing following about 50 s later at the product's minute task. It fails in about half of the runs after the classes (the other runs found the record already there). No 17.7 product change is the cause: it is the first Approve after a class sequence that wipes a real candidate, and the story's classes order made it visible; no class "leaves work running".
Fix: `ReconcileTest.SettleCandidates` (a recompute through the gate, then reconciles every 5 s until `Reconciler.Immediate` answers 0, then `RecomputeTest.Settle`), called at the end of `ApproveFlowTest.Stage` and `ConfirmFlowTest.Stage`, so the first press raises nothing of its own. The check itself is unchanged. Pin: `ApproveFlowTest.TestTheSettleOfTheCandidatesLeavesNothingForARecomputeToRaise` (mutation line above). Tier 3 roster: 12 classes, 76 methods, 8 scripts (75 before).
Full `bash ci/tier.sh 3` on the working tree (log `<tmp>/claude-501/s/423686950931/scratchpad/t3-rework1.log`): PASS, `12 classes, 76 methods, 8 scripts`, `tier_seconds=3742`, rc=0, no FAIL line; `approve_stage_seconds=122` (the settle adds about 1 to 1.5 minutes to each stage); approve check 4 green (`1796930618-131` on the answer and both reads). Static checks, `ci/signature.py`, `ci/clock.py`, `ci/layers.py` rc=0.

Rework 1 review pass (DW-553): 2 patches applied (call-site assertions for both `Stage` settles, with a mutation line; the new test asserts its precondition), 2 deferred (the tier 3 hosted time budget, medium unverified; `MinimumDaysFlowTest.Stage`, low), every other finding rejected with its reason in the triage log. Patched counts: high 0, medium 1, low 1. Follow-up review: false (no high patched).

Rework 1 verification after the patches: the new method on a fresh stack (1 test, 11 asserts passed, 53 s; stack removed), slot C compile clean for `ReconcileTest`, `ApproveFlowTest`, `ConfirmFlowTest`; `ci/layers.py`, `ci/signature.py`, `ci/clock.py`, `ci/static-checks.sh` rc 0; `ci/tests/python-unit.test.sh` rc 0 (1112). The full tier 3 above ran on the tree before the two review patches; the patches change only the new test's assertions, so the lead's re-smoke full tier 3 and tier 2 stay the proof of the whole tree.
