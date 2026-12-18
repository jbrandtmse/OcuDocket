---
title: 'Story 16.5: Keep the full tier 2 green on the tree merged with Epic 15'
type: 'bugfix'
created: '2026-12-09'
status: 'done'
baseline_revision: 'a2c910c42478e4c2139f59728ebab1cf2ab89130'
baseline_commit: 'a2c910c42478e4c2139f59728ebab1cf2ab89130'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-16-context.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** On the tree merged with the feature branch (merge `7e3b46ca`, which brought Epic 15's pack-first list, plus `ef5b18d6`), the full `ci/tier.sh 2` failed one method of `OcuDocket.Test.Ops.AfterInstallTest`, twice, on one stack each (`tier_seconds=1467` and `1401`). The other 91 classes and all 16 scripts passed, and so did the full tier 3. Before the merge, Epic 16's full tier 2 passed twice. The tier runner names only the class, so we do not yet know which method failed or which earlier class left the state behind. Epic 16 cannot merge while this is red (lead's ruling, veto item U-158).

**Approach:** Diagnose first, with evidence. Reproduce the failure on ONE throwaway stack with the tier's install, running the tier 2 classes in tier order (or a bisected subset) one class per call. After each suspect class, read what it left behind. This names the failing method and the class that leaves the state. Then fix it in the test that leaves the state, Epic 16's own tests and fixtures first. The fix is proven when the same sequence goes green on a fresh stack, and when each changed class passes alone with `AfterInstallTest`, in both orders.

**Working hypothesis (to confirm, not a fact):** This is the Story 16.3 S-3 pattern (a class's own press left an analysis running, so `AfterInstall.StartAnalysis` could not restart `OcuDocket Analysis`), now with Epic 15's pack-first list. A recompute with step 2a on now also writes the open record `pack-first-list__all`. The reconcile lists that record, and the product raises its issue and analyzes it (`Ops.PackFirstListKpi`: "an analysis and no task"). `ShippingRuleCase.ClearDecision` clears only the shipping rule KPI. Epic 16's step 2a classes (`MinimumDaysTest`, `SettingsAreaTest`, `ShippableStockTest`) may therefore leave the pack-first issue's analysis running. Or Epic 15's `PackFirstListTest.Wipe`, the next class after `MinimumDaysTest`, may delete that issue under a running analysis. `Wipe` settles the reconciles but does not wait for the analysis to end, and deleting an issue while its analysis is still `created` blocks every later analysis (measured platform fact). Other candidates: `AfterInstallTest:TestAReconcilerThatRunsAlreadyIsRestarted` or another restart method; Epic 15's `ConfirmTest` or `ShapeTest` changes; the DW-341 restart mechanism (a job busy past the 10 s production update).

## Boundaries & Constraints

**Always:**
- Diagnose before any edit (Task 1). Each claimed cause names: the failing method and its failed assertion text, read from `%UnitTest_Result`; the class after which the leftover first appears; and the leftover itself (KPI, issue uid, analysis status, open process). The finding is recorded in `## Design Notes` → "Diagnosis".
- The fix is test code first: Epic 16's own tests and fixtures (`MinimumDaysTest`, `SettingsAreaTest`, `ShippableStockTest`, `ShippingRuleCase.ClearDecision`, `ci/tier2/settings.test.sh`). Edit Epic 15's tests (`PackFirstListTest`, `ConfirmTest`, `ShapeTest`) or `AfterInstallTest` only when the diagnosis puts the cause there, and record that as a footprint extension.
- Clear an issue the same way `ClearDecision` does: settle the reconciles, wait until no issue of the KPI is being analyzed (`ShippingRuleCase.Analyzing`), then `IssueKpiFixture.ClearIssues` (analyses before or with the issue, never after), then delete the record. When the wait gives up, return a `%Status` error and have the caller report it (DW-505's rule).
- Keep `ShippingRuleCase.cls` edits small and additive (Epic 12 edits its header, a `QuietStopBuying` parameter, `OnBeforeOneTest` and `Clean`). Leave `ClearDecision`'s signature, status texts and behavior unchanged.
- Use one throwaway stack at a time, named `e165*`, with `OCD_STACK_CAP=8 OCD_STACK_LANE=epic-16b TMPDIR=<tmp>/claude-501/s/910604696282/scratchpad`. Tear down every stack this stage started. Slot E (`ocudocket-slot-e`, namespace `SC`) is for load and compile only.
- Constant SQL only (U-130): any new statement is constant text with `?` parameters.
- Every test added or changed passes on a fresh stack, in either order.

**Never:**
- Edit a product class, unless the cause is a product defect in Epic 16's own `src/OcuDocket/Api/Settings*` or `src/OcuDocket/Flow/MinimumDays.cls`. Any other product defect HALTs as an `intent gap` that names the class, the method and the defect.
- Edit an existing engine module, a contract file, a contended path (`python/ocudocket/jobs/pack_first*` included), or a Flow class other than `Flow/MinimumDays.cls`. Epic 12 holds `Flow/{Reconcile,Action,Executor,Recompute,Feed,Press}.cls` and `Product/Client.cls`, Epic 13 holds `Flow/Approve.cls`, and Epic 15 holds `JobOf` in `Flow/Shape.cls`.
- Weaken or delete an `AfterInstallTest` assertion, lengthen its waits to absorb a leftover, or skip a method. The fix removes the leftover; it does not hide it.
- Add a test that asserts a deadline on the whole-second `Press.Seconds()` (AD-3, as amended on Epic 12's branch).
- Add a full-tier `(once)` line. The lead runs the full `ci/tier.sh 2` afterwards.
- Run `rm` on a computed path, or hide one inside `sh -c`, `bash -c` or `docker exec` (Rule 22, U-152).
- Change the earlier behavior: the minimum days store only 21, 14, 7 and 0; a reset returns 21; shippable stock is 53,123 at 21 days and 70,248 at 14, read from `expected/`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Repro, before the fix | Fresh `e165` step 0 stack from the tree; the tier 2 classes in tier order up to and including `AfterInstallTest` (or the bisected subset that is red) | `AfterInstallTest` red. The failing method and its assertion are named; the probe shows the leftover after the class that left it | No red after the full ordered prefix: run it once more on a fresh stack. Green both times → HALT (see Design Notes, outcome C) |
| Repro, after the fix | The same sequence on a fresh stack, with the fix | Every class green, `AfterInstallTest` included. After the class that left the state, the probe shows no issue being analyzed and no open `OcuDocket.Product.Analysis` process | Red → back to Task 1 |
| Changed class forward | Fresh stack: changed class C, then `AfterInstallTest` | Both green, totals equal their Test counts | -- |
| Changed class reversed | Fresh stack: `AfterInstallTest`, then C | Both green | -- |
| Clear helper gives up | An issue of the KPI is still being analyzed after the last poll | `%Status` error naming the KPI; the clearing still runs; the caller reports it (the class fails at `OnAfterAllTests`, not a later class) | Pinned (Task 4) |

</intent-contract>

## Code Map

- `ci/tier.sh` -- the order and the install. It runs `ci/stack.sh up --name tier2` (step 0, `--from` the tree) :140, then each tier 2 class from `find src/OcuDocket/Test -name '*Test.cls' | sort` :93 (outside `Tier3`), re-sorted by name :207, one `DebugRunTestCase("OcuDocket/Test", <class>, "/nodelete")` per IRIS session :224-231, and prints only `RES failed <class> <error>` :240-255. `AfterInstallTest` is class 58 of 92. Before it run, among others, 17 `Api.SettingsAreaTest`, 18 `Api.ShippingRuleTest`, 29 `BI.ShippableStockTest`, 39 `Flow.ApproveTest`, 40 `CandidateKpiTest`, 42 `ConfirmTest`, 47 `MinimumDaysTest`, 48 `PackFirstListTest`, 50 `RecomputeTest` and 55 `ShapeTest`. Print the exact order with `bash ci/tier.sh 2 --list` and do not hand-copy the list above.
- Logs of the red: `<tmp>/claude-501/s/910604696282/scratchpad/e16-final-tier2.log` and `e16-final-tier2b.log`. Line 4 is `RES failed OcuDocket.Test.Ops.AfterInstallTest There are failed TestMethods`; there is no method name.
- `src/OcuDocket/Test/Ops/AfterInstallTest.cls` (Epics 1, 3 and 7) -- the restart methods :211-255 assert `IsItemRunning`, `StartX` OK, the `STEP x restarted` line and a new job (`AssertNewJob` :205, `Jobs` :187). In S-3, `TestAnAnalysisItemThatRunsAlreadyIsRestarted` :233 was the method that failed ("the analysis item OcuDocket Analysis did not start", `Ops.AfterInstall.AnalysisMessage` :30, `StartAnalysis` :142 → `StartItem`).
- `src/OcuDocket/Test/Api/ShippingRuleCase.cls` -- `ClearDecision(mark, polls)` :129-152: for each poll, `RecomputeTest.Settle(mark)`, then `Analyzing(kpi, .read)` :155 (already takes the KPI name), then Hang 3; then `IssueKpiFixture.ClearIssues(kpi)`, then `DataApi.Delete(PathOf(Object), KindUid)`; a `%Status` when it gave up. `ClearPolls` = 40. `Clean` :179 (Epic 12 changes it). Callers: `MinimumDaysTest.OnAfterAllTests` :152 and `TestAChangeTo14…` :326; `ShippingRuleTest.TestClearDecisionAnswersAnError…` :181-195; `Tier3/Flow/MinimumDaysFlowTest.Unstage` :144; `ci/tier3/minimum-days.test.sh` :16.
- `src/OcuDocket/Test/Flow/MinimumDaysTest.cls` -- `OnBeforeAllTests` :76 switches steps 0, 1 and 2a on through `CandidateKpiFixture.LoadHeads` (runs every declaration, which declares `PackFirstListKpi` too). `Quiet` :106, `Settle` :127. `OnAfterAllTests` :145-162 runs `Put(Original)`, then `ClearDecision(+..Mark)`, then `TearDown`, `UnloadHeads` and `Wake`. It clears no pack-first issue or record.
- `src/OcuDocket/Test/Api/SettingsAreaTest.cls` and `src/OcuDocket/Test/BI/ShippableStockTest.cls` -- Epic 16 classes that run with steps "0 1 2a" (`Parameter Steps`), and SettingsAreaTest also presses. Their cleanup clears no issue of any KPI. They are suspects if the probe finds a leftover after them.
- `src/OcuDocket/Test/Flow/PackFirstListTest.cls` (Epic 15) -- `Wipe` :78-83 runs `RecomputeTest.Settle(0)`, then `ClearIssues(PackFirstListKpi.KpiNameOf())`, then `ReadingsFixture.DeleteWhere(Object, "kind = 'pack-first-list'")` (`Object` = `OcuCandidate`, `ListsCase` :14). It does not wait for the analysis to end. `Prepare` (each test, before and after) and `OnAfterAllTests` call it.
- `src/OcuDocket/Ops/PackFirstListKpi.cls` -- step 2a, kind `pack-first-list`, the issue KPI over the head cube; "its issue has an analysis and no task".
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls` -- `ClearIssues(trigger)` :435 (closes the issues whose analysis waits on a workflow task, then deletes the scenarios, the analyses, then the issues), `LatestAnalysis` :453, `HoldsTask` :472, `UnloadHeads` :193 (puts `^OcuDocket.Config` back and does not remove declared KPIs).
- `src/OcuDocket/Test/Flow/RecomputeTest.cls` -- `Settle(mark) As %Status` (call it, do not edit it; Epic 12 edits this file). `ChangesTest.LastHeader()` gives a mark.
- Open processes: `SELECT COUNT(*) FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0` (as `Tier3/Flow/ReconcileTest.cls:105` reads it).
- The failed method and its assertion: `%UnitTest_Result.TestMethod` (`Name`, `Status` 0 = failed, `ErrorDescription`, parent `TestCase`) and `%UnitTest_Result.TestAssert` (`Status`, `Action`, `Description`, parent `TestMethod`).
- Epic 12's parallel answer to the same leftover for the stop buying decision (on `OCD-epic12`, not this tree): `ShippingRuleCase.QuietStopBuying` with `CandidateKpiFixture.QuietKinds()` writes a withdrawn record before each test, so that a recompute raises no issue. Read it with `git show OCD-epic12:src/OcuDocket/Test/Api/ShippingRuleCase.cls`; do not merge or copy it.

## Tasks & Acceptance

**Execution:**
1. **Diagnose (no source edit yet).** Write the scratchpad files `probe.cos` and `failed.cos` (contents in Design Notes, "Diagnosis tools"). Start `e165` (Verification, setup). Run, one class per call:
   - (a) Targeted: `MinimumDaysTest`, probe, `PackFirstListTest`, probe, `AfterInstallTest`, then `failed.cos`.
   - (b) If (a) is green: tear down, start a fresh `e165`, and run the tier 2 classes in `ci/tier.sh 2 --list` order up to and including `AfterInstallTest`. Probe after each of 17, 18, 29, 39, 40, 42, 47, 48, 50 and 55, and after any class whose probe output differs from the one before. Then run `failed.cos`.
   - (c) Once red: bisect to the smallest set of earlier classes that keeps it red, on a fresh stack for each try. Show a control: the same set without the suspect class is green.
   - Record in `## Design Notes` → "Diagnosis": the method, the assertion text, the leftover with the probe lines before and after the suspect class, the control, and which outcome (A, B or C below) applies. Leave `e165` down at the end.
2. **Fix (outcome A: an Epic 16 class leaves an issue of a step 2a KPI other than the shipping rule being analyzed or listed).**
   - `src/OcuDocket/Test/Api/ShippingRuleCase.cls`: move `ClearDecision`'s wait-and-clear loop, unchanged, into a new `ClassMethod ClearKpi(kpi As %String, mark As %Integer = 0, polls As %Integer = {..#ClearPolls}) As %Status`. It does the settle, the `Analyzing(kpi)` wait, the give-up status and `ClearIssues(kpi)`. `ClearDecision` then calls `ClearKpi` with the shipping rule KPI, deletes its record, and returns the same status. Its signature and texts do not change.
   - In the class the diagnosis names (expected: `MinimumDaysTest.OnAfterAllTests`, before `TearDown`/`UnloadHeads`), add the clear of the pack-first list: `ClearKpi(PackFirstListKpi.KpiNameOf(), +..Mark)`, then delete the `pack-first-list` record of `OcuCandidate`, the same delete as `PackFirstListTest.Wipe`. Add its status to the class's status. Apply the same change in every other Epic 16 class whose probe showed the leftover. Update the class header doc and `OnAfterAllTests` doc.
3. **Fix (outcome B: the cause is in an Epic 15 test, for example `PackFirstListTest.Wipe` deleting the issue under a running analysis).** In that test, wait as `ClearKpi` does before `ClearIssues` (call `ShippingRuleCase.ClearKpi`; do not copy its loop). Have `OnAfterAllTests` report the status. Record the footprint extension. If the cause is in `AfterInstallTest` itself, make the smallest change that removes its own dependence on order, keep every assertion, and record it.
4. **Pin the clear** -- `src/OcuDocket/Test/Api/ShippingRuleTest.cls`, additive: one new Test method beside `TestClearDecisionAnswersAnError…`, for `ClearKpi` with the pack-first KPI. With nothing raised it answers OK. With an issue that `IssueKpiFixture.AddIssue` made with no analysis yet (which counts as being analyzed) and `polls` 1, it answers an error that names the KPI and says "still being analyzed", and the issue is gone. Follow the existing test's pattern (:181-195), including `Guard` and `Clean`. Skip this task in outcome C.
5. Outcome C (the red does not reproduce on one stack after two full ordered prefixes, or the cause is a product defect outside `Api/Settings*` and `Flow/MinimumDays.cls`, or it is DW-341's restart race): make no source edit. Write the evidence into "Diagnosis" and HALT `blocked`. Use `intent gap` for a product defect, naming the class, the method and the defect. Use `## Clarification Needed` for a red that does not reproduce, with the run outputs. A docker hang or HTTP 401 ends with `## Clarification Needed` starting `TOOLING: docker hang` or `TOOLING: api-401`.

**Acceptance Criteria:**
- Given the merged tree, when the diagnosis runs, then the spec names the failing `AfterInstallTest` method with its assertion text, and the earlier class with what it left behind, backed by the probe before and after that class and by a green control run without it.
- Given the fix, when the repro sequence that was red runs again on a fresh `e165*` stack, then every class is green, `AfterInstallTest` included. The probe after the class that left the state shows 0 issues of the cleared KPIs and 0 open `OcuDocket.Product.Analysis` processes.
- Given each class the fix changes, when it runs alone on a fresh stack before `AfterInstallTest` and, on another fresh stack, after it, then both classes pass with totals equal to their Test counts.
- Given the clear helper, when an issue of the KPI is still being analyzed after its last poll, then it answers an error naming the KPI, and the class that called it fails at its own cleanup, not in a later class.
- Given the earlier behavior, when `SettingsAreaTest`, `MinimumDaysTest` and `ShippingRuleTest` run, then they pass unchanged apart from the additions above. The lead's full `ci/tier.sh 2` on the merged tree is the release gate for AC 1 of the epic.

### Review Findings

Code review 1 (2026-12-09, full-opus, four layers: blind hunter, edge case hunter, verification gap, acceptance auditor; plus the review stage's own runtime checks on fresh `e165r` stacks). 46 raw findings; 11 entries survive triage: 0 high, 5 medium (all patched), 6 low (4 patched, 2 `wontfix-accepted`).

- [x] [Review][Patch] **[med] `ClearRaised` named three kinds by hand** (blind+edge+auditor). `OCD-epic12` adds a fourth step 2a candidate kind (`StopBuyingKpi`, kind `stop-buying`), and Epic 12 keeps it quiet only in its own classes. After that merge, the recomputes of `MinimumDaysTest` and `ShippableStockTest` would leave its issue being analyzed. `ClearRaised` now clears every compiled subclass of `Ops.CandidateKpiDeclaration` outside the test package (whatever steps are on), each through the new `ShippingRuleCase.ClearKind`. `ReadingsFixture.DeleteWhere` takes `args...`, so the kind goes in as a `?` (U-130), and existing calls are unchanged. `PackFirstListTest.Wipe` calls `ClearKind`, which ends the copy of its two lines in `ClearRaised` (Rule 2). Fix-risk med (cleanup path; verified on a stack).
- [x] [Review][Patch] **[med] Stale cubes over the candidate records** (review stage, runtime). Deleting a candidate record leaves the cube over the candidate records counting it until the next build. The product's issue task (`SC.Tasks.MasterTask`, every minute: `UpdateKPIIssue`, `AnalyzeAllNewIssues`) then raises an issue for the record and starts its analysis. `OcuDocket Analysis` stops with `ErrBPTerminated` ("The record  of OcuCandidate cannot be read"), and the issue reads as still being analyzed. Observed on a fresh stack: `ShippingRuleTest` failed at `OnAfterAllTests` ("OcuShippingRule ... still being analyzed after 40 checks"), and the quiet check of `TestClearKpi...` failed; the event log showed the terminated analyses each minute. The per-test `ShippingRuleCase.Clean` (pre-existing) leaves the same stale cube. Fix: `ClearKind` builds the cubes over the candidate records again after it deletes the kind's records, and `ClearRaised` builds them first (`ShippingRuleCase.BuildCandidateCubes`, which calls `Recompute.BuildCubes(1)`, as `PackFirstListTest.OnAfterAllTests` already did). Fix-risk med.
- [x] [Review][Patch] **[med] `PackFirstListTest.Prepare` dropped `Wipe`'s status** (blind+edge+auditor; AC 4, DW-505). A clearing that gave up between tests went unreported. `Prepare` now returns it, and `OnAfterOneTest` reports it, so the test that raised the issue fails. `OnBeforeOneTest` keeps `Do ..Prepare()`, for two reasons: it clears what an earlier test or class left, and that line is in Epic 12's `OnBeforeOneTest` hunk. Fix-risk low.
- [x] [Review][Patch] **[med] The two new `ShippingRuleTest` methods were not self-contained** (blind+edge+verification-gap+auditor). `TestClearKpi...` deleted the pack-first issues of earlier tests with no wait and kept their record. `TestClearRaised...` discarded its setup clear's status and never checked that records are deleted. Now `TestClearKpi...` first asserts that `ClearRaised()` is OK, then runs `Clean`, before it takes its mark. `TestClearRaised...` runs its own recompute and asserts that a record of each of the three kinds was written. It then asserts that `ClearRaised()` answers OK and leaves no record of them and no issue of their KPIs. Fix-risk low.
- [x] [Review][Patch] **[med] `ShippableStockTest` run first on a fresh stack failed `TestTheKpiFollowsTheMinimumDaysSetByAnExecutorPlan`** (implement stage's report, confirmed here; Rule 19 hermeticity; AC 3). Its gate recompute failed: `Table 'SC_DATA.OCUHUMIDITYREADING' not found` (`OcuDocket Changes` log). The step 1 readings object exists only after another class has run the declarations (DW-392's family). `OnBeforeAllTests` now runs `Ops.Installer.RunDeclarations` after `StepOneCase`'s preparation, where an install has ended, as `WarehouseCubesRecomputeTest` and `OnTimeRecomputeTest` do. Fix-risk med. DW-392 gets an occurrence.
- [x] [Review][Patch] **[low] The Epic 12 merge conflicted in this story's `ShippingRuleCase` hunk** (review stage; `git merge-tree HEAD origin/OCD-epic12`). The new `OnAfterAllTests` sat right before the `OnBeforeOneTest` doc line that Epic 12 rewrites. It is moved below `Restore`, and `ShippingRuleCase.cls`, `ShippingRuleTest.cls`, `ReadingsFixture.cls`, `ShippableStockTest.cls` and `MinimumDaysTest.cls` now merge clean. `PackFirstListTest.cls` keeps two conflicts with Epic 12's `QuietReal` hunks, on the same lines: the header's last sentence, and the `Wipe` line after `BuildCubes(1)` in `OnAfterAllTests`. To resolve them, keep both sides: Epic 12's sentence and then this story's; then `Set sc = $$$ADDSC(sc, ..Wipe())`, `Do ..UnquietReal()` and `Set sc = $$$ADDSC(sc, ...ClearRaised())`.
- [x] [Review][Patch] **[low] `ShippableStockTest.OnAfterAllTests` ran `ClearRaised` on any instance** (blind+edge). Both hooks now act only where an install has ended.
- [x] [Review][Patch] **[low] Stale docs** (blind+edge+auditor). Fixed: the `MinimumDaysTest` STACK ONLY clause, the `ShippableStockTest` header, and the `PackFirstListTest` header and `Wipe` doc, which claimed the clear always came after the analysis stopped. Rejected: the `ShippingRuleCase` and `ShippingRuleTest` header lines, which Epic 12 rewrites (a new conflict). Their `OnAfterAllTests` and `ClearRaised` docs state the contract.
- [x] [Review][Patch] **[low] Mutation lines missing** (verification-gap+auditor; Rule 19). The `ShippingRuleCase` hook, AC 4's "the class fails at its own cleanup", and `ClearRaised`'s record deletion had none. Demonstrated in this pass and recorded under Verification.
- [x] [Review][Defer] **[low] `ShippingRuleCase.Clean` (pre-existing) clears the shipping rule's issues after each test with no wait** (verification-gap+edge+blind). Epic 12 rewrites `Clean`, so an edit here conflicts. The class end now builds the cubes first and waits, and the probes after the class show 0 open analysis processes. Filed as DW-520 `wontfix-accepted`, reopen if a probe after `ShippingRuleTest` or `ShippingRulePlanTest` shows an open `OcuDocket.Product.Analysis` process.
- [x] [Review][Defer] **[low] `Tier3/Flow/MinimumDaysFlowTest.Unstage` and `Flow.ConfirmTest` do not clear the other candidate kinds** (blind+edge). Neither runs before `AfterInstallTest` in tier 2 with a leftover the probes saw, and tier 3 is green. Filed as DW-521 `wontfix-accepted`, reopen if a tier 3 run, or a tier 2 probe after `ConfirmTest`, shows an issue of a candidate KPI still being analyzed.
- Rejected, with reasons:
  - **Mark 0 makes a stuck reconcile fail the cleanup.** `Settle(0)` waits for every reconcile, which is the safer default for a cleanup. No stuck header appeared in any prefix or order run, and class marks would add state to three classes.
  - **polls of 0 or less.** No caller passes it.
  - **`Hang 3` after the last poll.** The loop was moved unchanged, as the spec requires.
  - **Waits of two minutes or more per stuck KPI.** That is the give-up path, by design.
  - **An issue raised between `ClearIssues` and the record delete.** This is the spec's order; the rebuild above narrows it.
  - **`DeleteWhere`'s result goes unchecked.** `TestClearRaised` now pins the deletion.
  - **A throw skips `##super()`.** No path throws; `BuildCandidateCubes` catches.
  - **`Write` throws in `PackFirstListTest.OnAfterAllTests`.** Pre-existing, and it fails loudly.
  - **The install's own 2a records would be deleted.** Tier 2 stacks install step 0. This would only matter if these classes ran on a step 2a install.
  - **The product analyzes an issue made by `AddIssue`.** Its analysis stops at once, and the tests clear it.
  - **AC 3's order checks were chained.** `ShippableStockTest` now ran alone in both orders, and the lead's full tier 2 is the gate.
  - **Two layers' claims that the Epic 12 merge was clean.** False: `git merge-tree` reported conflicts, which became the merge-conflict entry above.


**Rework iteration 1 (lead, 2026-12-09; trigger: CI red; scope: this item only):**
- [x] [CI] tier2: the hosted job was cancelled at its 30-minute `timeout-minutes` with the unit-test classes still running (run 48360929027 on `ci-check/epic16-run-2`, https://github.com/jbrandtmse/OcuDocket/actions/runs/48360929027; the job started 17:23:01Z, the classes began 17:26:47Z, cancel 17:53:14Z). The full `ci/tier.sh 2` now takes 1913 s locally on `e85809b3` (31.9 min; it was 1401 to 1467 s on the merged tree before this story's end-of-class clears). Raise the tier2 job's `timeout-minutes` in `.github/workflows/ci.yml` with its comment updated to the new measurement (the existing rule: about 1.7 times the local time, rounded up; 60 is the expected value), and update every pin of it in `ci/tests/package-files.test.sh` (the header comment's "tier2 30 …", the `bad << "tier2 timeout"` check, and the "tier2 back at 20 minutes" mutant's anchor), so `bash ci/tests/package-files.test.sh` passes and its tier2 mutant still goes red. Optionally (only if it is small and safe) shorten the time the new clears add; do not weaken any assertion.

Code review 2 (rework iteration 1, 2026-12-09, full-opus, four layers: blind hunter, edge case hunter, verification gap, acceptance auditor; diff `a2c910c4..HEAD`). Checklist item `[CI] tier2 timeout`: confirmed fixed. 60 follows the rule (1.7 times the 1913 s local tier 2, plus the hosted minutes before the tier starts, rounded up to 5 minutes). The hosted ratios on record (about 1.6 on run 47984513045, about 1.1 on run 48167596118) put this tree's hosted job at about 52 minutes at most (inference). All three pins moved: `bash ci/tests/package-files.test.sh` rc=0, and the mutant `tier2 back at 20 minutes` goes red on `tier2 timeout: 20`. Nothing else in the workflow changed. 10 raw findings; 3 entries survive triage: 0 high, 1 medium (escalated), 2 low (patched).

- [x] [Review][Patch] **[low] The cap's comment counts the stack start twice and names no source for 1.7** (acceptance auditor+blind hunter) [.github/workflows/ci.yml:54]. `ci/tier.sh` starts its clock before `ci/stack.sh up`, so the 1913 s already holds the stack start. The 3.8 min (job start to the first test class) counted the hosted stack start (134 s) a second time. Now the comment adds only the 1.5 min that run 48360929027 spent before `ci/tier.sh 2` started (54.2 + 1.5 = 55.7, still rounded up to 60). It cites hosted run 47984513045 (1661 s against 1049 s locally, about 1.6) as the measurement under the 1.7, and gives the re-raise point as about 2060 s ((60 - 1.5) / 1.7 minutes). The header of `ci/tests/package-files.test.sh` says the same. Comment-only: the pin (`== 60`) and the mutant's anchor are unchanged. Fix-risk low.
- [x] [Review][Patch] **[low] DW-250's reopen probe fired (tier2 cancelled at its timeout on run 48360929027) with no ledger line** (blind hunter) [_bmad-output/implementation-artifacts/deferred-work.md DW-250]. Appended `occurrence=16-5-...` with the note "reopen_if fired ... raised it to 60, basis in ci.yml". The lead adjudicates the status. Fix-risk low.
- [x] [Review][Defer] **[med] The tier2 block of `ci.yml` is Epic 12's (orchestrator ruling 2026-12-08T05:39, `run_13_fix_owner`), and `OCD-epic12` sets it to 45** (blind hunter) [.github/workflows/ci.yml:54, ci/tests/package-files.test.sh:30,434,660] -- deferred: escalated as DW-525 (owner burndown, for the merge gate; out-of-footprint, fix-risk low). `git merge-tree HEAD OCD-epic12` conflicts in both files. They already conflicted on the tier3 lines at `a2c910c4`, and this rework adds the tier2 hunk. Merge recipe:
  - Keep `timeout-minutes: 60` and this story's comment. 45 is below this tree's need: 1913 s at run 13's 1.6 is about 50 min, plus 1.5 min.
  - Keep all of Epic 12's tier2 step changes: `shell: bash`, the `tee` to `$RUNNER_TEMP/tier2.log`, and the `Upload the tier 2 log` step, with their checks and mutants.
  - In the header, keep "tier2 60 (…)" and Epic 12's step text.
  - Keep one timeout check, `== 60`, and one timeout mutant: this story's, anchored on `timeout-minutes: 60\n    steps:\n`. Epic 12's `tier2 back at 30 minutes` anchors on its 45 comment and would fail as "the edit itself failed".
  - Then re-measure the full local tier 2 against the comment's 2060 s trigger before the next hosted run, since Epic 12 adds tier 2 classes.
- Rejected, with reasons:
  - **[low] The rework's Review Triage Log is inconsistent** (edge case hunter+acceptance auditor+blind hunter). The tally says "low 2" against the Auto Run Result's "3 patched", and the header item is tagged `[reject]` though its reason says it was fixed. The fix would edit the spec under review. The code is right: the header states the re-raise point.
  - **[low] The mutant's new anchor no longer requires the comment** (acceptance auditor). This was chosen on purpose in the rework's self-review. No other job's comment is pinned, and a comment check would add a guard for drift nobody has met. The value stays pinned (`== 60`).
  - **[low] About 70 s of headroom before the re-raise point, with Epic 12's tier 2 classes coming** (blind hunter). The lead set 60 as the expected value, and sizing for Epic 12's unmeasured additions would be a guess. With the corrected term the headroom is about 150 s. DW-525's recipe re-measures after that merge.
  - **[low] The cycle log's `dev_complete` line for the rework lacks `loc_added`/`loc_removed`** (blind hunter). The cycle log is the lead's, and the review stage writes no cycle-log entry. The values for `bb4aca72` are 7 and 6 (`git diff --stat a2c910c4 bb4aca72`, source files).

## Spec Change Log

- 2026-12-09 (lead): rework iteration 1 opened, trigger CI (tier2 job timeout on run 48360929027). Status set to in-progress.

## Review Triage Log

### 2026-12-09 -- Review pass
- verdicts: 32 findings -- high 0, medium 3, low 24, false 5, maybe-false 0
- findings:
  - Blind hunter
    - `[low]` `[reject]` ShippableStockTest.OnAfterAllTests has no Ready guard -- StepOneCase already switches steps and declares KPIs unconditionally and the clearing removes only records of kinds the class's own recomputes wrote; a guard adds a state flag the class does not have.
    - `[low]` `[reject]` PackFirstListTest.Wipe waits per test and Prepare drops its status -- ClearKpi returns on the first poll when quiet (the old Wipe settled once too); the wait is Task 3 of the spec; the class end reports the status.
    - `[low]` `[reject]` OnAfterAllTests clears the pack-first KPI three times -- each later call returns on its first poll; deleting a call risks the cube rebuild's leftover.
    - `[medium]` `[patch]` ClearRaised has no test of its own -- added ShippingRuleTest.TestClearRaisedAnswersAnErrorNamingEveryKpiWhoseIssueIsStillBeingAnalyzed and a polls parameter on ClearRaised; mutation recorded.
    - `[low]` `[reject]` Tier 3 teardowns still use ClearDecision -- no tier 3 class runs before AfterInstallTest and the tier 3 run is green; reopen if a tier 3 stack shows a leftover.
    - `[low]` `[patch]` MinimumDaysTest class header names ClearDecision and the OnAfterAllTests comment wraps badly -- header and comment corrected. The mid-class ClearDecision at the 14-day test is correct (the end of the class clears the rest).
    - `[low]` `[reject]` Helpers sit in ShippingRuleCase -- the spec names ShippingRuleCase.ClearKpi; moving them adds churn on a file Epic 12 edits.
    - `[false]` `[reject]` Mark 0 makes Settle wait for old headers -- the previous Wipe settled with mark 0 and every run in the prefix was green.
    - `[low]` `[patch]` Long doc comment lines in ShippingRuleTest and MinimumDaysTest -- rewrapped.
  - Edge case hunter
    - `[low]` `[reject]` ShippableStockTest unguarded ClearRaised -- same as the first blind finding.
    - `[low]` `[reject]` A throw in ClearRaised skips ##super() in ShippableStockTest -- the clearing helpers are the ones the classes already call without a Try; no throwing path shown.
    - `[low]` `[reject]` Same for ShippingRuleCase.OnAfterAllTests -- same reason.
    - `[false]` `[reject]` Mark 0 in ShippingRuleCase.OnAfterAllTests makes Settle fail on a stale header -- the prefix and both order checks ran it green with mark 0.
    - `[low]` `[reject]` The last DeleteWhere is not settled -- the next class's own setup settles; the old Wipe did the same.
    - `[low]` `[reject]` DeleteWhere's -1 is ignored -- the old Wipe ignored it too.
    - `[low]` `[reject]` Prepare drops Wipe's status -- same as the second blind finding.
    - `[low]` `[reject]` Wipe polls up to 40 times per test -- same as the second blind finding.
    - `[low]` `[reject]` Pack-first KPI cleared three times -- same as the third blind finding.
    - `[low]` `[reject]` A swallowed BuildCubes error or a throw skips the rest of OnAfterAllTests -- the empty Catch is the existing code.
    - `[false]` `[reject]` MinimumDaysTest line 326 clears only the shipping rule -- mid-class; the end of the class runs ClearRaised and the class is green.
    - `[false]` `[reject]` SettingsAreaTest may leave a leftover -- the probe after class 17 on the ordered prefix shows none.
    - `[low]` `[reject]` Epic 12 merge conflict on ShippingRuleCase -- the edit is additive and the spec lists it as an expected extension.
  - Verification gap
    - `[medium]` `[patch]` No test pins what ClearRaised leaves -- the new ShippingRuleTest method pins the three KPIs' issues cleared and named; the hooks are pinned by the prefix and the ApproveTest mutation.
    - `[medium]` `[patch]` ClearRaised's status aggregation is untested and it takes no polls -- polls parameter added; the new test and its mutation (status overwritten) pin the aggregation.
    - `[low]` `[patch]` Hooks and ACs without a mutation line -- lines added for the ShippableStockTest hook and the aggregation; the ShippingRuleCase hook and MinimumDaysTest swap are recorded as not demonstrated, with a reopen condition.
    - `[low]` `[reject]` The ClearKpi test omits Clean -- it clears the KPI's issues itself and passes in both orders.
    - `[low]` `[reject]` The race-dependent pair proves the fix only by timing -- inherent to the failure; the lead's full tier 2 is the gate.
    - `[low]` `[reject]` ShippableStockTest hook unguarded -- same as the first blind finding.
    - `[low]` `[reject]` No committed test stops another class from leaving the same state -- would need an AfterInstallTest change the spec forbids.
    - `[low]` `[reject]` Wipe's wait per Prepare -- same as the second blind finding.
    - `[false]` `[reject]` ShippingRuleCase doc comments -- the reviewer found no defect.
    - `[low]` `[patch]` MinimumDaysTest header drift -- corrected (see the sixth blind finding).
  - Intent alignment: descriptive report, no defect findings. It notes the proof lives at stack level and the unit pin is status-level; both are in Verification.

### 2026-12-09 -- Review pass (rework iteration 1)
- verdicts: 11 findings -- high 0, medium 0, low 2, false 0, maybe-false 0 (9 restate the same two points or describe the diff without a defect)
- findings:
  - Blind hunter
    - `[low]` `[patch]` Raise-again trigger of 2100 s did not match the stated rule ((60 - 3.8) / 1.7 min = about 1980 s) -- comment in `ci.yml` and the header in `package-files.test.sh` now say about 1980 s and the 58.0 min sum.
    - `[low]` `[reject]` The cap is an estimate with about 2 min of headroom and no hosted measurement -- the rule and 60 are the lead's expected value; only a hosted run can measure it.
    - `[low]` `[reject]` The clears' added time is not shortened -- the item makes it optional and the lead's scope is this item only.
    - `[low]` `[patch]` The mutant anchored on a number inside the comment -- anchored on the unique `timeout-minutes: 60` line followed by `steps:`.
    - `[low]` `[reject]` Tier 2's cap is a bare `== 60`, not recomputed as tier 3's is -- the item asks for the pins as they are; a recomputed rule adds a constant nobody else reads.
    - `[low]` `[reject]` The header drops the re-raise trigger -- header now carries the 1980 s limit.
  - Edge case hunter
    - `[low]` `[patch]` Trigger 2100 s against the 1983 s limit -- same as the first blind finding.
    - `[low]` `[reject]` Headroom is 3 to 6 percent -- same as the second blind finding.
    - `[low]` `[patch]` Mutant anchor on a comment number -- same as the fourth blind finding.
  - Verification gap: no gap; the pin can fail and the mutant harness reports a failed edit. Its other findings (sizing figures not checked, hosted fit only a hosted run can confirm, no check on the trigger) -- `[low]` `[reject]` comment text and hosted timing are not testable locally.
  - Intent alignment: descriptive report. It reads the diff as the literal pin edit that lands on the expected 60; the optional shortening is not done.

## Design Notes

**Diagnosis tools (scratchpad files, written by the implement stage):**
- `probe.cos`: one IRIS `SC` session that prints `RES` lines:
  - per `triggerObjectId` in `SC_Data.Issue`, the issue count and each latest analysis status (`IssueKpiFixture.LatestAnalysis`);
  - `SELECT COUNT(*) FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0`;
  - the queue count of `OcuDocket Analysis` (`Ens.Queue.GetCount`) and its jobs (`AfterInstallTest.Jobs`);
  - `IsItemRunning` of `OcuDocket Analysis`, `OcuDocket Changes`, the KPI reader and the reconciler;
  - the open `OcuCandidate` records by kind;
  - `^OcuDocket.Config("steps")`.
- `failed.cos`: for test instances after a mark, each failed `TestMethod` (`TestCase.Name`, `Name`, `ErrorDescription`) and each failed `TestAssert` (`Action`, `Description`).
- Both are constant SQL and read only.
- A class run is `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")\n' | bash ci/stack.sh session --name e165 SC > "$SCRATCH/run-<class>.out" 2>&1`.
- A probe is `bash ci/stack.sh session --name e165 SC < "$SCRATCH/probe.cos"`.

**Diagnosis (recorded by the implement stage; outcome B, with a second leftover in Epic 16 and Epic 13 classes):**
- Method and assertion (read from `%UnitTest_Result`, three reproductions on fresh `e165*` stacks): `OcuDocket.Test.Ops.AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted`, assert `AssertStatusOK` "starting it again passes" => `ERROR #5001: OcuDocket was not installed: the analysis item OcuDocket Analysis did not start.` (and the dependent `AssertEquals` "and says that it was restarted"). The other 14 methods pass. This is the Story 16.3 S-3 signature.
- Leftover and the class that leaves it: `OcuDocket.Test.Flow.PackFirstListTest` (Epic 15). Probe on a fresh stack right after the class alone: an `OcuShippingRule` issue with its analysis `running` (later `workflow`, waiting on a task), an `OcuRemoveExpiredStock` issue `running`, 1 open `OcuDocket.Product.Analysis` process, open `OcuCandidate` records `SHIPPING-RULE` and `REMOVE-EXPIRED-STOCK`. Before the class the probe showed no issue and 0 open processes. `PackFirstListTest.Wipe` and `OnAfterAllTests` cleared only the pack-first list's issue; every recompute of the class writes the records of all step 2a kinds, a reconcile lists them, and the product analyzes them.
- Control (suspect class removed): the targeted sequence `MinimumDaysTest` -> `PackFirstListTest` -> `AfterInstallTest` is red, and so is `PackFirstListTest` -> `AfterInstallTest` alone, with no Epic 16 class before it. `AfterInstallTest` on a fresh stack, and after the fixed classes (below), is green 15 of 15. The working hypothesis (Epic 16's `MinimumDaysTest` leaves the pack-first issue) is not what the evidence shows: after `MinimumDaysTest` the pack-first issue's analysis is `completed` and no process is open, and `PackFirstListTest.Wipe` deleted it without a failure.
- The red is a race between the leftover analysis and the restart: the same pair of classes with `PackFirstListTest.OnAfterAllTests` only lacking the new `ClearRaised` call (the `Wipe` wait kept) stayed green once, because the analyses had already reached their workflow wait when `AfterInstallTest` started. The class with its whole fix reverted (HEAD version) is red again (mutation 1 below).
- Second leftover found by the ordered prefix (tier order, 1 to 58) on the unfixed tree: after `Api.ShippingRuleTest` (18) and `BI.ShippableStockTest` (29) the probe shows pack-first, shipping rule and remove-expired issues whose analyses are `running`, with records open; `Flow.ApproveTest` (39) then fails `TestAFailureInTheMiddleOfThePlanPutsEveryRowBackAndKeepsTheFailedEntry` ("second: the state version did not move"). Reproduced twice on a fresh stack as `ShippingRuleTest`, `ShippableStockTest`, `ApproveTest`; `ApproveTest` alone is green 17 of 17, and the same three classes on the unchanged HEAD tree are red too, so this is not caused by this story's edits. After `Flow.ShippingRulePlanTest` (56) the probe also shows pack-first and remove-expired issues with running analyses. These are Epic 16 and Epic 13 classes that were not clearing the kinds their recomputes raised.
- Outcome: B for `PackFirstListTest`, and A (the same fix) for `ShippingRuleCase` (so `ShippingRuleTest` and `ShippingRulePlanTest`), `ShippableStockTest` and `MinimumDaysTest`. No product class changed.
- Observed and not changed: `BI.ShippableStockTest` run first on a fresh stack fails `TestTheKpiFollowsTheMinimumDaysSetByAnExecutorPlan` ("the recompute sent through the gate ends applied" and the three assertions that follow), twice; it passes after `Api.ShippingRuleTest` and in tier order. The class and its first-recompute dependence are Story 16.1's and not part of this red.

**Outcomes (the evidence selects one; no other reading is planned):** A, the leftover comes from an Epic 16 class: Task 2 (and Task 4). B, the leftover comes from an Epic 15 test or `AfterInstallTest`: Task 3 (and Task 4). C, it does not reproduce, or it is a product defect outside Epic 16's own classes: Task 5, HALT.

**Decided in-stage:**
1. **Extend, don't copy (Rule 2).** `ClearKpi` is `ClearDecision`'s existing loop, moved, not a sibling copy; `ClearDecision` becomes a caller. `Analyzing` already takes the KPI. Epic 12's hunks in `ShippingRuleCase.cls` (header, `QuietStopBuying`, `OnBeforeOneTest`, `Clean`) do not touch `ClearDecision`, so the move does not overlap them. Epic 12's `QuietKinds` approach (keep the kind from being raised at all) was not chosen: it lives on an unmerged branch, and the clear-after pattern is the one this epic's classes already use.
2. **The repro uses the tier's own install.** `ci/stack.sh up` with `--from` a fresh tree built from the working tree, step 0, as `ci/tier.sh` does. It never uses `--demo` or slot E.
3. **Two full ordered prefixes before calling it non-reproducible.** The lead's red repeated on one stack twice, so a single green prefix is not enough evidence to stop.
4. **One clear helper, applied where the leftover shows.** `ShippingRuleCase.ClearKpi(kpi, mark, polls)` is `ClearDecision`'s loop moved (signature, texts and behavior of `ClearDecision` unchanged; it now calls `ClearKpi` and deletes the record). `ShippingRuleCase.ClearRaised(mark)` clears the three step 2a kinds a recompute raises (shipping rule, pack-first list, remove-expired-stock: `ClearKpi`, then the record) and is called from `PackFirstListTest.OnAfterAllTests`, `MinimumDaysTest.OnAfterAllTests` (instead of `ClearDecision`), a new `ShippableStockTest.OnAfterAllTests`, and a new `ShippingRuleCase.OnAfterAllTests` (which covers `ShippingRuleTest` and `ShippingRulePlanTest`, the only two subclasses), each before the class puts its fixtures back. `PackFirstListTest.Wipe` now waits through `ClearKpi` and returns its status, which `OnAfterAllTests` reports.
5. **Epic 12's `QuietStopBuying` approach was not used** (as in decision 1): the clear-after pattern is the one this epic's classes already use. `SettingsAreaTest` is not changed: its probe shows no leftover.

**ADs:** AD-12 (state begins at install; a test that changes state puts it back before the next class runs), AD-22 (tiers; tests run on `ci/stack.sh` stacks, never a slot), AD-10 (one command at a time; a recompute queues the reconcile that raises the issue), AD-3 (no deadline on `Press.Seconds()`). No AC contradicts an AD.

**Integration ACs:** no service or module is introduced. The consumer of the fix is `AfterInstallTest`, which restarts the analysis item after the classes that ran before it. It is exercised on a real stack by the repro and the order checks.

**Consumes:** `ShippingRuleCase.Analyzing`, `IssueKpiFixture.ClearIssues`, `RecomputeTest.Settle`, `Ops.PackFirstListKpi.KpiNameOf`, `ReadingsFixture.DeleteWhere`.

**Consumed-by:** the lead's full `ci/tier.sh 2` at Epic 16's merge gate; `MinimumDaysFlowTest` (tier 3) through `ClearDecision`.

**Ledger inbox:** none for this story. Related, not owned: DW-505 (the clear helper's status), DW-506, DW-341 (the restart race, routed to 30-3). Known and not this story's: one `ExecutorTest` timing method on hosted runners (Epic 12), DW-489, DW-465.

**Footprint extensions (expected):** `src/OcuDocket/Test/Api/ShippingRuleCase.cls` and `src/OcuDocket/Test/Api/ShippingRuleTest.cls` (Epic 12 edits both; additive). In outcome B, the Epic 15 test file the diagnosis names. Taken: `src/OcuDocket/Test/Flow/PackFirstListTest.cls` (Epic 15), `src/OcuDocket/Test/BI/ShippableStockTest.cls` and `src/OcuDocket/Test/Flow/MinimumDaysTest.cls` (Epic 16); `ShippingRulePlanTest` is covered through `ShippingRuleCase` with no edit.

## Verification

**Setup:**
- `SCRATCH=<tmp>/claude-501/s/910604696282/scratchpad`; export `TMPDIR="$SCRATCH" OCD_STACK_CAP=8 OCD_STACK_LANE=epic-16b` for every `ci/` call.
- Fresh tree `D`: `idx=$(mktemp -u "$SCRATCH/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$SCRATCH/ocd.XXXXXX")/ocd-165; bash ci/release-tree.sh --ref "$t" "$D"`. Build it again after each source change.
- Stack: `bash ci/stack.sh up --name e165 --from "$D" > "$SCRATCH/e165-up.log" 2>&1; echo rc=$?`. Expected: rc=0, a `url=` line and `attempt=1`. A run past about 180 s moves to the background; wait for it and never start a second stack.
- One class or probe per call, never two runner calls in one message, `timeout: 600000`.

**Commands:**
- (loop) Slot E: `iris_server_info` on `ocudocket-slot-e` reports 2026.1 and port 52865. Then `iris_doc_load` and `iris_doc_compile` (namespace `SC`) of every changed class. Expected: clean.
- (loop) `bash ci/static-checks.sh && bash ci/tests/python-unit.test.sh`. Expected: green.
- (loop) The repro sequence from Task 1 that was red, on a fresh `e165` from the fixed `D`: each class with its own session call, the probe after the class that left the state, then `failed.cos`. Expected: every class green, totals equal to the Test counts, the probe shows 0 issues of the cleared KPIs and 0 open analysis processes, and `failed.cos` prints no line.
- (loop) For each changed test class C (at least `MinimumDaysTest` and `ShippingRuleTest` in outcome A), on a fresh `e165f`: C, then `AfterInstallTest`. On a fresh `e165r`: `AfterInstallTest`, then C. Expected: all green both orders; `AfterInstallTest` 15 of 15.
- (loop) If `ClearDecision` changed: on a fresh step 0 stack `e165t`, `OcuDocket.Test.Tier3.Flow.MinimumDaysFlowTest`, then `OCD_TIER_STACK=e165t OCD_TIER_URL=<url> OCD_TIER_ROOT="$D" bash ci/tier3/minimum-days.test.sh > "$SCRATCH/t3.log" 2>&1; echo rc=$?`. Expected: 1 of 1, rc=0, `minimum_days_fails=0`, no cleanup FAIL line.
- (loop) `bash ci/stack.sh down --name <each e165* stack this stage started>`. Expected: removed. Also run it after a failure, before returning.

No full-tier line: the lead runs the full `ci/tier.sh 2` afterwards.

**Shared surfaces:** the issues, analyses and open `OcuCandidate` records of step 2a KPIs (the pack-first list and the shipping rule) that later classes and `AfterInstallTest` depend on; the `OcuDocket Analysis` item's process state. Every test added or changed passes on a fresh environment, in either order. Destructive checks run only on throwaway `e165*` stacks, never on slot E.

**Mutations to record (Rule 19; apply as a scratchpad copy loaded into the stack, observe red, load the repository file back, and confirm `git status --short` and `git diff --stat` are unchanged):**
- The new clear call removed from the class that left the state (outcome A) or the wait removed from the Epic 15 helper (outcome B) → the repro sequence's `AfterInstallTest` red again (the fix pin).
- `ClearKpi` returning `$$$OK` without its give-up branch → the new `ShippingRuleTest` method red.

**Mutations recorded (Rule 19; applied to a copy of the assembled tree in the scratchpad and started as a fresh stack; the repository was not touched, `git status --short` shows only the intended edits):**
- mutation: `PackFirstListTest.cls` restored to its HEAD version (the `Wipe` wait and the `ClearRaised` call both removed) -> on a fresh stack `PackFirstListTest` then `AfterInstallTest` is red again (`TestAnAnalysisItemThatRunsAlreadyIsRestarted`, "the analysis item OcuDocket Analysis did not start", 14 of 15; probe: shipping rule issue `workflow`, 1 open process). With only the `ClearRaised` line removed the pair stayed green once (a race, see Diagnosis), so the pin is the class's whole fix.
- mutation: `ClearKpi`'s give-up branch disabled (`If 0 && 'quiet ...`) -> `ShippingRuleTest` red on `TestClearKpiAnswersAnErrorNamingThePackFirstListWhenItsIssueIsStillBeingAnalyzedAndOkWhenNothingIs` and on the existing `TestClearDecisionAnswersAnErrorWhenAnIssueIsStillBeingAnalyzedAndOkWhenNothingIs` (7 passed, 2 failed).
- mutation (superseded by code review 1, which changed `ClearRaised` into a loop over the candidate kinds; the line for the loop is below): `ClearRaised`'s last clearing overwrote the status instead of adding it -> `TestClearRaised...` red ("and the error names the KPI 1" and "... 2").
- mutation: `ShippableStockTest.OnAfterAllTests` calls no clearing (`Set sc = $$$OK`) -> after `ShippingRuleTest` and `ShippableStockTest`, `ApproveTest` is red on `TestAFailureInTheMiddleOfThePlanPutsEveryRowBackAndKeepsTheFailedEntry` ("second: the state version did not move"). Same scratchpad copy and stack as the line above.
- not demonstrated by a mutation of its own: `MinimumDaysTest`'s swap of `ClearDecision` for `ClearRaised`. It is belt and braces: the probe after class 47 shows no leftover either way, and since code review 1 `ClearRaised` also covers a candidate kind a later story adds (Epic 12's stop buying decision). Reopen if a fresh-stack prefix is red after the class. The `ShippingRuleCase.OnAfterAllTests` hook now has its own mutation (code review 1, below).

**Mutations recorded by code review 1** (each applied as a scratchpad copy of `ShippingRuleCase.cls` or `ShippableStockTest.cls`, copied into the throwaway stack's container and compiled there with its subclasses, then the repository version loaded back; the repository files were not touched):
- mutation: `ShippingRuleCase.ClearKind` deletes no record (its `DeleteWhere` line removed) -> `ShippingRuleTest` red on `TestClearRaisedAnswersAnErrorNamingEveryKpiWhoseIssueIsStillBeingAnalyzed` ("no record of shipping-rule is left", "... pack-first-list ...", "... remove-expired-stock ..."); the other 9 methods green.
- mutation: `ShippingRuleCase.OnAfterAllTests` calls no `ClearRaised` (the hook's line removed) -> the probe after `ShippingRuleTest` (AC 2's measure) shows an `OcuPackFirstList` and an `OcuRemoveExpiredStock` issue with their analyses `running custom bp`, and their records still open; with the hook, the same probe shows none (stack A, after `ShippingRuleTest` and `PackFirstListTest`).
- mutation: `ClearRaised`'s loop overwrites the status instead of adding it (`Set sc = ..ClearKind(class, mark, polls)`; same run as the line above) -> `ShippingRuleTest` red on `TestClearRaised...` ("and the error names the KPI 2" and "... 3": only the last kind is named).
- mutation: `ShippingRuleCase.ClearPolls` = 0, so every clearing gives up at once -> `ShippableStockTest` passes 10 of 10 and the class fails at its own `OnAfterAllTests` (`LogStateStatus ... OnAfterAllTests: ... OcuPackFirstList was still being analyzed after 0 checks ...`; AC 4, "the class that called it fails at its own cleanup"). Control: the same mutation with `ShippableStockTest.OnAfterAllTests` returning `##super()` alone -> the class passes, with no cleanup error. The status that the hook passes on is therefore what makes the class fail.
- mutation (the hermeticity fix): `ShippableStockTest` without its `OnBeforeAllTests` (the HEAD version) -> run first on a fresh stack, `TestTheKpiFollowsTheMinimumDaysSetByAnExecutorPlan` red ("the recompute sent through the gate ends applied" and three more), with `ERROR #5001: ocudocket_io.recompute:run failed: SQLError: Table 'SC_DATA.OCUHUMIDITYREADING' not found` in the `OcuDocket Changes` log; with it, 10 of 10.
- mutation (the cube build, observed before the fix): `ClearRaised` and `ClearKind` with no `BuildCandidateCubes` -> `ShippingRuleTest` 9 of 10 and red at its own cleanup. The quiet check of `TestClearKpi...` found a pack-first issue, and `OnAfterAllTests` gave up after 40 checks on `OcuShippingRule`. The event log showed `ErrBPTerminated: ... The record  of OcuCandidate cannot be read` from `OcuDocket Analysis` at hh:mm:01-03 each minute. With the build, 10 of 10.

**Mutation recorded by rework iteration 1** (scratchpad backup of `.github/workflows/ci.yml`, restored with `cp`; `git diff --stat` identical before and after):
- mutation: the tier2 job's `timeout-minutes` set back to 30 -> `bash ci/tests/package-files.test.sh` red on `tier2 timeout: 30`. The committed mutant `tier2 back at 20 minutes` (anchored on the unique `timeout-minutes: 60` line followed by `steps:`) goes red on `tier2 timeout: 20`.
- Re-demonstrated by code review 2 on the patched tree (comment-only patch): the cap set back to 30, then `bash ci/tests/package-files.test.sh` rc=1, red on `tier2 timeout: 30`. Restored with `cp`; `git diff --stat` identical. Code review 2 results: `package-files.test.sh` rc=0 (46 PASS, 0 FAIL), `static-checks.sh` rc=0 (45 PASS), `python-unit.test.sh` rc=0 (1002 tests). No stack was started.

**Results (rework iteration 1):** `bash ci/tests/package-files.test.sh` rc=0, 0 FAIL; `bash ci/static-checks.sh` rc=0, 0 FAIL; `bash ci/tests/python-unit.test.sh` 1002 tests green. No stack was started.

**Results (code review 1):** all runs on throwaway stacks `e165r`, one at a time, one class per call, from trees built from the working tree. On the HEAD tree, `ShippableStockTest` run first: 9 of 10 (the defect above). Stack A, patched (the cube build loaded into the stack's container before its third class): `ShippableStockTest` first 10 of 10, then `AfterInstallTest` 15 of 15, `ShippingRuleTest` 10 of 10, `PackFirstListTest` 5 of 5, a probe with 0 issues of the candidate KPIs and 0 open analysis processes, and `AfterInstallTest` 15 of 15. The mutations above then ran on stack A, each followed by the repository version and a `ClearRaised` to clean up. Stack B, fresh from the final tree: `AfterInstallTest` 15 of 15, then `ShippableStockTest` 10 of 10, `MinimumDaysTest` 13 of 13, `ShippingRulePlanTest` 7 of 7, a probe (only the storm warning issue, `completed`; 0 open analysis processes; no candidate record), and `AfterInstallTest` 15 of 15. The changed classes loaded and compiled clean on slot E (`SC`). `ci/static-checks.sh` green. `ci/tests/python-unit.test.sh` 1002 green on its second run; the first run failed one dataset-cache test while another lane rewrote the shared host cache (`~/.cache/ocudocket/dataset/.../load`, 07:57). Every `e165r` stack is removed.

**Results (this stage):** the ordered prefix `ci/tier.sh 2 --list` classes 1 to 58 on a fresh stack: every class green, `AfterInstallTest` 15 of 15, and the probes after 18, 29, 47, 48, 50, 55, 56 and 57 show 0 issues of the three kinds and 0 open analysis processes (the unfixed tree: `ApproveTest` red at 39 and `AfterInstallTest` red at 58 on two runs of the prefix). Each changed class forward (`ShippingRulePlanTest`, `ShippingRuleTest`, `ShippableStockTest`, `MinimumDaysTest`, `PackFirstListTest`, each followed by `AfterInstallTest`) on one fresh stack and reversed (`AfterInstallTest` first, then the five) on another: all green, totals equal the Test counts (7, 9, 10, 13, 5 and 15). `MinimumDaysFlowTest` 1 of 1 and `ci/tier3/minimum-days.test.sh` rc=0, `minimum_days_fails=0`. `ci/static-checks.sh` and `ci/tests/python-unit.test.sh` (1002 tests) green. Slot E: the five changed classes loaded and compiled clean in `SC`. Observed, unattributed: on the reversed stack (`AfterInstallTest` first), the probe after the last class showed 1 open analysis process with only the install's completed storm warning issue left, and every later class was green. Stacks `e165*` all removed.

**Results (review patches):** after the patches, on a fresh stack: `ShippingRuleTest` 10 of 10 (the new `TestClearRaised...` included), then `ShippableStockTest` 10, `ApproveTest` 17 and `AfterInstallTest` 15 of 15, all green. `ci/static-checks.sh` and `ci/tests/python-unit.test.sh` green. The changed classes loaded and compiled clean on slot E. The two review mutations ran on a scratchpad copy on a fresh stack and went red as recorded. Stacks `e165*` removed.

## Auto Run Result

Status: done
Blocking condition: none

**Summary:** The `AfterInstallTest` red was a race: an Epic 15 class (`PackFirstListTest`) left the shipping rule and remove-expired-stock issues being analyzed, so `OcuDocket Analysis` could not be restarted (`TestAnAnalysisItemThatRunsAlreadyIsRestarted`). `ShippingRuleTest`, `ShippableStockTest` and `ShippingRulePlanTest` left the same state and made `ApproveTest` red. The fix is test code only: `ShippingRuleCase.ClearKpi` (`ClearDecision`'s loop, moved) and `ClearRaised` (all three step 2a kinds), called from the class endings that raised them. Diagnosis, controls and outcome (B, with A) are under Design Notes. No product class, engine module or `AfterInstallTest` changed.

**Files changed:**
- `src/OcuDocket/Test/Api/ShippingRuleCase.cls`: `ClearKpi`, `ClearRaised(mark, polls)`, `OnAfterAllTests`; `ClearDecision` calls `ClearKpi` with the same signature and texts.
- `src/OcuDocket/Test/Api/ShippingRuleTest.cls`: two tests, for `ClearKpi` and `ClearRaised` give-up statuses.
- `src/OcuDocket/Test/Flow/PackFirstListTest.cls` (Epic 15, footprint extension): `Wipe` waits through `ClearKpi` and returns its status; `OnAfterAllTests` reports it and clears all kinds.
- `src/OcuDocket/Test/BI/ShippableStockTest.cls`, `src/OcuDocket/Test/Flow/MinimumDaysTest.cls`: end-of-class `ClearRaised`.
- This spec.

**Review:** 32 findings: patches applied 3 entries (ClearRaised test and polls parameter, doc and wrap fixes, mutation lines), deferred 0, rejected 29 with reasons in the Review Triage Log. Follow-up review recommended: false (one medium entry patched, no high).

**Verification:** ordered prefix (classes 1 to 58) green with `AfterInstallTest` 15 of 15; each changed class forward and reversed with `AfterInstallTest`; after the patches, `ShippingRuleTest` 10, `ShippableStockTest` 10, `ApproveTest` 17, `AfterInstallTest` 15 on a fresh stack; `MinimumDaysFlowTest` and `ci/tier3/minimum-days.test.sh` green; `ci/static-checks.sh` and `ci/tests/python-unit.test.sh` (1002 tests) green; slot E compile clean. Mutations recorded under Verification.

**Residual risks:** the leftover is timing dependent, so the lead's full `ci/tier.sh 2` remains the gate. `ShippableStockTest` run first on a fresh stack fails one method (Story 16.1's, unchanged here). The `ShippingRuleCase.OnAfterAllTests` hook and `MinimumDaysTest`'s swap have no mutation of their own (reason in Verification).

**Rework iteration 1 (CI tier2 timeout):**

Status: done
Blocking condition: none

**Summary:** The hosted tier2 job's `timeout-minutes` is raised from 30 to 60 in `.github/workflows/ci.yml`, with the comment giving the 1913 s local measurement, the 1.7 factor, 3.8 min of hosted setup and the 1980 s limit at which it is raised again. `ci/tests/package-files.test.sh` pins it in its header comment, in the `tier2 timeout` check and in the `tier2 back at 20 minutes` mutant (now anchored on the unique `timeout-minutes: 60` line). No other job's timeout, no test class and no product class changed; the clears were not shortened.

**Review:** 11 findings, 3 patched entries (all low: the trigger figure, the header, the mutant anchor), 0 deferred, rest rejected with reasons in the Review Triage Log. Follow-up review recommended: false (no high patched).

**Verification:** `package-files.test.sh` rc=0, `static-checks.sh` rc=0, `python-unit.test.sh` 1002 green; direct mutation (cap back at 30) red. The hosted run is the only measure of whether 60 is enough.
