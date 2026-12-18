---
title: "Story 30.21: Make the minimum-days cleanup wait for its analysis instead of giving up"
type: 'bugfix'
created: '2026-12-17'
status: 'done'
baseline_revision: '6a73a61da33da750aba2a2af519ef63d3dc7e2f2'
baseline_commit: '6a73a61da33da750aba2a2af519ef63d3dc7e2f2'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred:
  - summary: >-
      The branch of ClearKpi that leaves the issues in place when EndClosedUnder returns an error (an EndAnalysis failure or an unreadable issue list) has no test.
    evidence: |-
      Read all 21 Test methods: the give-up tests reach only the not-quiet path and test (a) only the successful end. Making the end fail on a stack costs a forced failure of the product's close. A pure decision method, tested as QuietState is, would pin it.
    location: >-
      src/OcuDocket/Test/Api/ShippingRuleCase.cls ClearKpi, EndClosedUnder
    severity: low
---

<intent-contract>

## Intent

**Problem:** On hosted run 49971485792 (tier 2 part 2), MinimumDaysTest's class cleanup (`ShippingRuleCase.ClearRaised` → `ClearKind` → `ClearKpi`) gave up after 40 checks. Then `IssueKpiFixture.ClearIssues` deleted the OcuShippingRule issue while its analysis process was still waiting, so the tier's DW-510 check found 1 uncompleted analysis (`shipping-rule__all`) (DW-774). The give-up recorded this state: `stuck (issue closed, analysis 1 workflow, task 525, first seen 117 s and last changed 117 s before the last check)`. The analysis had already reached its workflow task, but the product had closed its issue. `ClearKpi`'s check (`Analyzing`, through `Issues.WaitsOnWorkflow`) treats an analysis as at its task only when the issue reads `workflow`. So the wait could never end, and no longer wait would have helped.

**Approach:** `ClearKpi` waits until each analysis of the KPI ends or reaches its workflow task. That now includes an issue the product closed under its waiting analysis. It ends such an analysis with the teardown's own reopen (`DecisionPlanCase.EndAnalysis(issue, 1)`) before it clears. If the bound is reached, the cleanup fails with a hang message that names each analysis (issue uid, candidate uid) and its last state, and it leaves the KPI's issues in place: it never deletes an issue under a running analysis. Red first: a tier 2 test forces the hosted state.

## Boundaries & Constraints

**Always:**
- Red first: the forced closed-under-analysis test and the pinned hang message are both shown failing on the current `ShippingRuleCase` before the fix, and the hosted give-up signature (`stuck (issue closed, analysis 1 workflow, task <n>`) is recorded from that red run.
- The bound keeps a written measured basis (Story 3.5's rule) under `## Verification`. It gives what was measured locally (uncapped, alone, on one throwaway stack) and on hosted run 49971485792, and it labels the rest "(inference)".
- Every caller of `ClearKpi` gets the fix through it: `ClearDecision`, `ClearKind` and `ClearRaised`, and with them `ShippingRuleCase.OnAfterAllTests`, MinimumDaysTest, ShippableStockTest, PackFirstListTest, AnalysisRestartTest, ChaseOverdueShipmentsCase and tier 3's MinimumDaysFlowTest. There is no second copy of the wait.
- One throwaway stack of this worktree at a time. `docker compose ls -a | grep ocd-epic-30` is empty before each `up` and when the stage returns. Stacks come down with `ci/stack.sh down --name <literal>`. Never use `rm` on a computed path (Rule 22).

**Never:**
- Never raise the pool size of the product item "Run Issue Analysis" (public tracker issue 59). Never set a Docker CPU or memory limit (owner rule).
- No hosted run and no push. Story 30.5's release run is the hosted proof.
- No change to product code (`src/OcuDocket/Product/**`, `src/OcuDocket/Flow/**`), to `ci/tier.sh`'s DW-510 check, or to `IssueKpiFixture.ClearIssues`. No README, docs or public text.
- No change to `DecisionPlanCase.EndAnalysis`, `AwaitUntil` or `Checks`, which are a different capped wait.

## I/O & Edge-Case Matrix

| Scenario | Input / State (`IssueStateOf`: issue\|run\|status\|task) | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Hosted state (DW-774) | `closed\|1\|workflow\|<task>`, the product closed the issue under its waiting analysis | Quiet at the first check. `EndAnalysis(issue, 1)` ends the analysis, then `ClearIssues`. Status OK. 0 uncompleted analyses of the issue. No issue of the KPI left | Today: the give-up `stuck (issue closed, analysis 1 workflow, task <n>, ...)` and 1 uncompleted. An `EndAnalysis` error goes into the status, and the issues are left in place |
| At its task | `workflow\|1\|workflow\|<task>` | Quiet. `ClearIssues` closes it (`CloseOne`), as today | none |
| Ended | status `completed`, `failed` or `terminated` | Quiet, then cleared | none |
| Closed under a running analysis | `closed\|1\|running custom bp\|none` | Not quiet. Each check runs `CheckStatus` until the analysis reaches its task or ends, then as above | at the bound: Hang row |
| Not ready yet | no analysis, task id not written, issue `unreadable` or `workflow action triggered` | Not quiet (as today) | at the bound: Hang row |
| Hang | an issue still not quiet at the last of `polls` checks | Error with the hang message (exact text in Tasks). The KPI's issues are left in place. The caller's record deletion is unchanged | Unreadable issues: error as today, issues left in place |

</intent-contract>

## Code Map

- `src/OcuDocket/Test/Api/ShippingRuleCase.cls:210-260` -- `ClearPolls = 40`. `ClearKpi`'s loop: Settle, `Analyzing`, `Track`, `TallyCheck(CheckStatus())`, `Hang 3`. After the loop it always runs `ClearIssues` (line 258). Its doc (224-234) says "The clearing is made in every case", which changes.
- `ShippingRuleCase.cls:323-346` -- `Analyzing`: an issue is quiet when `Issues.WaitsOnWorkflow(uid) && IssueKpiFixture.HoldsTask(uid)` (issue status must be `workflow`), or its latest analysis is `completed`/`failed`/`terminated`. `states(uid)=IssueStateOf(uid)` for the others. `IssueStateOf` (351-362) gives the four-piece state.
- `ShippingRuleCase.cls:386-433` -- `Verdict` (`stuck`/`still analyzing`), `GiveUpClauses`, `Clause(uid, first, last, seen, changed, moved)`, `GiveUp(kpi, polls, clauses, master, errors, calls, first)`: the current give-up text.
- `src/OcuDocket/Test/Flow/DecisionPlanCase.cls:163-192` -- `EndAnalysis(issue, reopen, .open, .reopened)`. With reopen 1, on `ClosedUnderAnalysis`, it calls `Issues.EndLeft` (status `workflow` written back through the data API, then `closeissue`) and waits until `Uncompleted(issue)=0` (`AwaitUntil`, at most `Checks` 150 s). `ClosedUnderAnalysis(issue)`: closed, latest analysis `workflow`, `HoldsTask`. `Uncompleted` (238): `OcuDocket_Product.Analysis` rows with `%IsCompleted = 0`, the rows that tier 2 counts. Reuse; do not edit.
- `src/OcuDocket/Product/Issues.cls:26-46,369-374` -- `Ended`, `EndedBad`, `Waiting`, `InWorkflow`, `Closed`, `Triggered`; `WaitsOnWorkflow` requires the issue status `workflow`. Read only.
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls:483-488,516-529,534-558` -- `AddIssue(trigger, uid, recordUid, status)` writes `impactedObjectId = recordUid`: the issue's candidate uid, the same as a product-raised issue's (line 218 maps a record uid to its issue by `impactedObjectId`). `ClearIssues` closes only `WaitsOnWorkflow` issues and deletes the rest, analyses included. `HoldsTask`. `SetIssueStatus` (463). Read only.
- `src/OcuDocket/Test/Api/ShippingRuleTest.cls:191-313` -- five give-up tests. Each asserts "the issue was cleared all the same" after the give-up, and `TestAGiveUpNamesAStuckIssueWithItsState` (279) pins the old first sentence and `zz-stuck-issue: stuck (issue open, analysis none, task none`. `:340-375` -- `TestTrackKeepsEachIssuesFirstStateAgesAndMovement` (exact clause and clauses text) and `TestVerdictTellsStillAnalyzingFromStuck`. `:504-519` -- `TestTheTeardownReportsAnIssueClosedUnderItsWaitingAnalysis`: the setup that forces the hosted state (Recompute, `ListNow`, `AwaitUntil("settled")` and `Waits`, then `SetIssueStatus(issue, closed)`). Copy its setup. `:1-24` class doc ("Six more pin ClearKpi's give-up message"). 19 Test methods now.
- Callers (no edit): `Test/Flow/MinimumDaysTest.cls:171,345`, `Test/BI/ShippableStockTest.cls:233`, `Test/Flow/PackFirstListTest.cls:64,102`, `Test/Ops/AnalysisRestartTest.cls:66,87`, `Test/Flow/ChaseOverdueShipmentsCase.cls:64`, `Test/Tier3/Flow/MinimumDaysFlowTest.cls:145`. Only `ShippingRuleCase.cls` and `ShippingRuleTest.cls` pin the give-up words (grep of `src ci python`).
- `ci/tier.sh:58-64,237-294,385` -- the DW-510 count query and the class run line `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete")` (a 4th argument runs one method). It prints `RES timing` for a LogMessage with `_seconds=`. Read only.
- `<tmp>/claude-501/s/521833193175/scratchpad/e30-cand3-t2b.log:347,360-361,369` -- hosted evidence (read only): the DW-510 FAIL; `AnalysisRestartTest` `wait_seconds=5.224039` and `3.128941` (an analysis reaching its choice on that runner); the give-up text quoted in Intent.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Test/Api/ShippingRuleTest.cls` -- RED FIRST (DW-774). Add the following, and run them on the current `ShippingRuleCase` (Verification) before the next task:
  - (a) `TestClearDecisionEndsAnAnalysisWhoseIssueTheProductClosedUnderIt`: `If '..Guard() Quit`. Take `mark = ChangesTest.LastHeader()` and a start instant (`Clock.Ticks`). Copy the setup of `TestTheTeardownReportsAnIssueClosedUnderItsWaitingAnalysis` up to `SetIssueStatus(issue, closed)`. Log `analysis_to_task_seconds=<s>`, from the start to the wait answering 1 (`$$$LogMessage`). Run `sc = ..ClearDecision(mark, 2)` and log `clear_seconds=`. Assert `sc` OK, with the error text in the message. Then `DecisionPlanCase.AwaitUntil("ended", "", issue)`. Assert `Uncompleted(issue) = 0` and that no issue of `ShippingRuleKpi.KpiNameOf()` is left (COUNT on `SC_Data.Issue`).
  - (b) `TestQuietStateCountsAnAnalysisAtItsTaskOrEndedAsQuiet`, a pure test with no Guard and no stack state. `..QuietState(state)` answers 1 for `workflow|1|workflow|7`, `closed|1|workflow|525` (the hosted state), `closed|1|completed|525`, `open|1|failed|none` and `open|1|terminated|none`. It answers 0 for `open|none|none|none`, `open|1|running custom bp|none`, `closed|1|running custom bp|none`, `workflow|1|workflow|none`, `unreadable|1|workflow|7` and `workflow action triggered|1|workflow|7`.
  - Rename `TestAGiveUpNamesAStuckIssueWithItsState` to `TestAGiveUpNamesAHungAnalysisWithItsDecisionAndState`. With 2 checks and the `zz-stuck-*` issue, it asserts the whole text of `$System.Status.GetOneStatusText(sc)`. Take `n = $Piece($Piece(text, "first seen ", 2), " s", 1)`, assert `n >= 3`, and assert the text equals `An analysis of the KPI zz-kpi-stuck neither ended nor reached its workflow task within 2 checks, so the cleanup left the KPI's issues in place. zz-stuck-issue of the decision zz-stuck-record: hangs (issue open, analysis none, task none, first seen <n> s and last changed <n> s before the last check). The product's master task: running.` Then assert `..Analyzing(kpi)` is still 1 (left in place), run `IssueKpiFixture.ClearIssues(kpi)`, and assert it is 0.
  - The other four give-up tests (191, 213, 238, 300): replace "cleared all the same" with "left in place" (`Analyzing` still 1 after the give-up), then remove their issues with `IssueKpiFixture.ClearIssues(<kpi>)` and assert they are gone. `stuck` becomes `hangs` in their asserted fragments.
  - `TestTrackKeeps...`: `Clause` gains the decision argument. Expected texts become `zz-b of the decision none: still analyzing (...)`, and `zz-a of the decision none: hangs (...)` in the clauses (the uids have no issue, so `DecisionOf` answers none). Rename `TestVerdictTellsStillAnalyzingFromStuck` to `TestVerdictTellsAHangFromAnAnalysisStillMoving` and change `stuck` to `hangs`.
  - Update the class doc: two more tests, and the give-up tests' new behavior. The class goes from 19 to 21 Test methods.
- `src/OcuDocket/Test/Api/ShippingRuleCase.cls` -- the fix:
  - (1) Add `ClassMethod QuietState(state As %String) As %Boolean`, the decision over `IssueStateOf`'s four pieces. It answers 1 when the analysis status is `Issues.#Ended` or in `#EndedBad`, or when the status is `#Waiting`, the task is not `none` and the issue is `#InWorkflow` or `#Closed`. Otherwise 0.
  - (2) `Analyzing` computes `IssueStateOf(uid)` for every issue and counts it as analyzing when `'QuietState(state)`. The `states` output is unchanged.
  - (3) `ClearKpi`: once quiet, run `DecisionPlanCase.EndAnalysis(uid, 1, .open, .reopened)` for each issue of the KPI that is `DecisionPlanCase.ClosedUnderAnalysis`, and add its error to `sc`. Then `ClearIssues`, only when quiet and every end was OK. Otherwise leave the issues in place.
  - (4) Add `ClassMethod DecisionOf(uid As %String) As %String`: the issue's `impactedObjectId`, or `none` when it is empty or cannot be read.
  - (5) `Verdict` answers `hangs` for an unchanged state. `Clause(uid, decision, first, last, seen, changed, moved)` gives `<uid> of the decision <decision>: <verdict> (issue <s>, analysis <a>, task <t>, first seen <n> s and last changed <m> s before the last check).`, and `GiveUpClauses` passes `..DecisionOf(uid)`.
  - (6) `GiveUp`'s first sentence becomes `An analysis of the KPI <kpi> neither ended nor reached its workflow task within <polls> checks, so the cleanup left the KPI's issues in place.` The master-task and status-check sentences are unchanged.
  - (7) Rewrite the docs of `ClearKpi`, `Analyzing`, `Verdict`, `Clause`, `GiveUp` and `ClearPolls` as contracts: the bound, and that a cleanup never deletes an issue under a running analysis. Name `ClearDecision`, `ClearKind` and `ClearRaised` as callers that share it. `ClearPolls` stays 40 (Design Notes, decision 2).
- Measurement (no file; results go under `## Verification`). The `RES timing` / logged `analysis_to_task_seconds=` and `clear_seconds=` from the green runs, and the hosted figures from the evidence log. Each is labeled measured or (inference).

**Acceptance Criteria:**
- Given an OcuShippingRule issue that the product closed while its analysis waited on its task (the hosted state), when `ClearDecision` runs, then it answers OK and no uncompleted analysis of the issue and no issue of the KPI is left. On the current code it answered the give-up `stuck (issue closed, analysis 1 workflow, task <n>, ...)` and left 1 uncompleted analysis.
- Given an analysis that neither ends nor reaches its task within the checks, when `ClearKpi` gives up, then its status text is exactly the hang message above (issue uid, candidate uid, last state, verdict `hangs`), and the KPI's issues are still there afterwards.
- Given the 13 tier 2 part 2 classes that share the cleanup (ShippingRuleTest, MinimumDaysTest and the eleven others in Verification), when each runs alone on one throwaway stack in tier 2 part 2's order, then every one passes and the uncompleted-analysis count after each equals the count before it.
- Given the bound, when `## Verification` is read, then it states the measured local and hosted figures and labels the rest (inference).

### Review Findings

Code review 1 (2026-12-17, full tier, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 33 raw findings, 12 entries after grouping).

- [x] [Review][Patch] (medium) A give-up leaves the KPI's issues in place, but in every ShippingRuleCase subclass the class teardown (ListsCase.OnAfterAllTests, then Clean, which runs IssueKpiFixture.ClearIssues on the shipping-rule and stop-buying KPIs and the subclass's own KPI) deletes them right afterwards, and so does the next such class's OnBeforeAllTests. The docs of ClearKpi, ClearRaised and OnAfterAllTests now say where the guarantee holds and where the teardown still deletes. The behavior itself is ledgered as DW-847 (LOW, wontfix-accepted). The spec's Residual risks line ("leaves its issue for the next class's cleanup") holds for MinimumDaysTest and the other direct callers, not for the subclasses. Fix-risk low (docs only). [src/OcuDocket/Test/Api/ShippingRuleCase.cls:200-260]
- [x] [Review][Patch] (medium, Rule 19) The DW-846 test replaced the whole of EndClosedUnder with the double, so the real EndClosedUnder's carrying of an end's error into the status was unpinned: `Do` in place of `Set sc = $$$ADDSC(sc, ...)` kept every test green. The end of one issue now goes through EndOneClosedUnder, which the double overrides. The test's issue reads closed under a waiting analysis with a task written, so the error has to pass through EndClosedUnder. Fix-risk low (a one-line seam; test code). [src/OcuDocket/Test/Api/ShippingRuleCase.cls EndClosedUnder; ShippingRuleEndFails.cls; ShippingRuleTest.cls TestClearKpiLeavesTheIssuesInPlaceWhenTheEndOfAnAnalysisFails]
- [x] [Review][Patch] (low) Test (a) logged `analysis_to_task_seconds=` even when the wait failed, against Task (a) ("to the wait answering 1"), and tier.sh prints it as a `RES timing` figure. It is now logged only when the wait answered 1. Fix-risk low. [src/OcuDocket/Test/Api/ShippingRuleTest.cls TestClearDecisionEndsAnAnalysisWhoseIssueTheProductClosedUnderIt]
- [x] [Review][Patch] (low, Rule 19 hermeticity) The DW-846 test removed its zz issue only through the real ClearKpi succeeding, and no teardown clears that trigger, so a single failure would have made every later run on the stack fail at AddIssue. It now clears the trigger first and removes its issue with ClearIssues. Fix-risk low. [ShippingRuleTest.cls same test]
- [x] [Review][Patch] (low) The ClearDecision doc said nothing of a give-up, and "the record is deleted whatever it is" was unclear. The ClearPolls doc called 40 checks the bound of every sharing cleanup, but ClearRaised allows 40 per kind, and it called EndClosedUnder's two capped waits one cap. Fix-risk low (docs). [ShippingRuleCase.cls ClearPolls, ClearDecision]
- [x] [Review][Patch] (low) Verification said the method count went 19 → 21 (it is 22 since QA), and the AC4 ratio said 22 times against "at least 120 s" (22 holds for the 117 s hosted wait; 120 s gives 23). Fix-risk low (tracking text). [this spec, ## Verification]
- [x] [Review][Patch] (low, Rule 19) AC3 had no `mutation:` line. It is written under Verification from a mutation observed on stack e30-21x. Fix-risk low.
- [x] [Review][Defer] (low) EndClosedUnder ends the DW-774 state without a trace: a class method cannot LogMessage, and tier.sh collects only LogMessage of test methods. So a green release run cannot tell "the state recurred and was ended" from "it never recurred". Test (a) runs on the release run and shows that the end works on a hosted runner. [ShippingRuleCase.cls EndClosedUnder] — deferred: DW-848, wontfix-accepted, not a two-way door (it needs a new reporting channel).

**Rejected (with reasons):**
- (edge) A hung analysis that a give-up leaves makes EndRunning wait 150 s per later test and every later ClearRaised wait 120 s, so part 2 could reach its 72-minute limit before the summary lines print. This is low; the fix would undo Design Notes decision (1), so it edits the spec. Note for the lead: on a genuine hang of a KPI that the next class's Clean does not name (such as the pack-first list's), a release run could time out before it prints the hang message. The shipping-rule KPI's leftover is deleted by the next subclass's OnBeforeAllTests Clean, so it stops there.
- (edge) Race: the product closes a second, workflow-status issue of the same KPI during the first issue's EndAnalysis (about 5 to 10 s), and ClearIssues then deletes it under its process. This is low and theoretical. It needs two issues of one KPI, one closed under its analysis and one at workflow, and a product close inside that window. It would become real with a release-run DW-510 line that names a second issue of the same KPI after a closed-under end.
- (verification-gap) Test (a)'s "no issue of the KPI is left" can race the product's minute task, which raises an issue for a record that the cubes still count (BuildCandidateCubes doc) in the under-1-s window between ClearIssues and the COUNT. This is low (inference: under 1 percent per run; nine green runs so far). The assert's wording is AC1's own, so the fix edits the spec. Note for the lead: if it ever goes red on the release run, holding the minute task around ClearDecision in test (a) removes the window.
- (edge) QuietState counts an analysis that waits with its task written as not quiet while its issue reads `workflow action triggered`, action error or open, and the give-up then says the task was not reached. This is spec-bound: the Matrix row says "Not ready yet ... (as today)", and the message is pinned.
- (edge) Verdict says `hangs` for an issue that was seen only once (first seen at the last poll). This is spec-bound (Task (5): `hangs` for an unchanged state), and the clause's "first seen 0 s" shows it.
- (edge, claim) "An analysis ... hangs" is said of an issue with no analysis. The text is pinned word for word by Task (5) and (6).
- (edge) The zz give-up tests have no Try. This is low and theoretical: asserts do not throw, and no step between AddIssue and ClearIssues raises on a fresh stack.
- (blind) QuietState reads only the latest analysis's task, while the old check used HoldsTask over any run, so a re-raised issue whose new run has no task yet now waits. This is low and safer: every state QuietState counts as quiet is one that ClearIssues closes or ClosedUnderAnalysis ends. The "as today" in the Matrix is spec text.
- (blind) The callers' docs (MinimumDaysFlowTest.Unstage, ci/tier3/minimum-days.test.sh, PackFirstListTest.OnAfterAllTests) do not name the new failure cause. This is low; the Code Map says the callers get no edit, and "still being analyzed" still names the common cause.
- (blind) ShippingRuleTest's assert message "cleared all the same" on the quiet path is cosmetic, and the line is not changed by this story.
- (verification-gap) AC4 has no pinning test. This is false: AC4 is a recorded measurement, as Verification says.
- (verification-gap) TestTrackKeeps... now reads SC_Data.Issue through DecisionOf for `zz-a`/`zz-b`. This is low: no code makes those uids, and a read failure also answers `none`.
- (acceptance-auditor) The spec's `deferred:` frontmatter, its Auto Run Result ("21 Test methods") and DW-846's `open` trailer predate QA. These are spec and ledger edits, outside this pass. Note for the lead's adjudication: DW-846 is resolved by QA's test as patched here (it now drives the real EndClosedUnder).
- (acceptance-auditor) ShippingRuleEndFails.cls is not named as a footprint extension and is uncommitted. This is process: it is a new test double under src/OcuDocket/Test/Api (not held or contended), reported in the closing summary for the lead's commit, which must take it together with ShippingRuleTest.cls.
- (acceptance-auditor, info) The spec keeps the 40-check give-up, unlike the epic context's wording. Design Notes decision (2) records why.

## Spec Change Log

## Review Triage Log

### 2026-12-17 -- Review pass
- verdicts: 20 findings -- high 0, medium 3, low 14, false 3, maybe-false 0
- findings:
  - `[medium]` `[reject]` (blind) a give-up leaves an orphan issue while ClearDecision and ClearKind still delete the record, so a later class waits again -- the intent says the issues are left in place and the Matrix says the caller's record deletion is unchanged (Design Notes decision 1); the fix would edit the spec.
  - `[false]` `[reject]` (blind) QuietState is narrower than the old test -- the old test also required the issue to read workflow (WaitsOnWorkflow); `Waiting` and `InWorkflow` are both "workflow", so no state became unquiet except by the closed case widening it.
  - `[low]` `[patch]` (blind) the ClearPolls doc says the wait is bounded by the checks, but EndClosedUnder runs after them with its own cap -- ClearPolls doc now names it.
  - `[low]` `[defer]` (blind) the failure paths of EndClosedUnder have no test -- same root cause as the verification-gap finding below; deferred.
  - `[low]` `[reject]` (blind) the exact-text assert depends on no settle error coming first -- the spec pins the whole text with GetOneStatusText; a settle error would be a real failure of the class and the run passed four times; the fix edits the spec.
  - `[low]` `[patch]` (blind) docs of ClearRaised and ClearKind still describe the old clearing -- both docs now say the issues of a KPI that gave up are left in place; the Tier 3 and PackFirstListTest lines the finding cites speak of settings and records, not issues, and are outside the footprint.
  - `[medium]` `[reject]` (edge) same orphan-issue claim as the first blind finding -- the same by-design reason.
  - `[low]` `[patch]` (edge) ClosedUnderAnalysis could raise inside EndClosedUnder with no Try -- EndClosedUnder now wraps its read and ends in Try/Catch and adds the exception to the status.
  - `[low]` `[reject]` (edge) an issue raised meanwhile could be cleared after EndClosedUnder -- needs a new raise of the same KPI during the cleanup; theoretical, and the fix adds a second wait.
  - `[low]` `[reject]` (edge) a fetch failure mid-loop gives a partial list -- same pattern as every other query of the class; theoretical.
  - `[low]` `[patch]` (edge) QuietState doc says an unreadable issue is not quiet but an ended analysis counts quiet whatever the issue reads -- the doc now limits that clause to an analysis that waits (the Matrix row and the code agree).
  - `[low]` `[reject]` (edge) same exact-text brittleness as the blind finding -- same reason.
  - `[false]` `[reject]` (edge) stale docs in MinimumDaysFlowTest and PackFirstListTest -- "everything else is put back" and "put back after each test" speak of records and settings, not issues.
  - `[low]` `[reject]` (edge) the give-up tests do not wrap in Try -- a throw ends the test as a failure; the class teardown (ClearRaised) then clears what remains.
  - `[low]` `[reject]` (edge) the "never deletes under a running analysis" claim does not hold for an issue at workflow, which ClearIssues closes without waiting -- that path is unchanged ("as today" in the Matrix); the claim in the docs is about a KPI that is not quiet and a closed-under issue.
  - `[low]` `[defer]` (verification-gap) the branch that leaves the issues in place when EndClosedUnder fails is unpinned -- forcing a failure of the product's close is costly; recorded in `deferred`.
  - `[low]` `[reject]` (verification-gap) AC3 is checked by reading `RES open` lines -- the spec's own check; both numbers are recorded in Verification, and Story 30.5's release run is the hosted proof.
  - `[false]` `[reject]` (verification-gap, other) the "left in place" assert is true for a read failure too -- the next assert after ClearIssues fails then, so the pair is sound.
  - `[low]` `[reject]` (verification-gap, other) the wait loop never rechecks after the last pause -- pre-existing; an analysis that moves in the last 3 s is reported as hanging, which the 40-check bound makes rare.
  - `[medium]` `[reject]` (verification-gap, other) the callers delete the record after a give-up, so the issue stays without its record -- same by-design reason as the first finding.
- intent-alignment: no findings (a description: the diff implements the reading at the cleanup surface; the hosted state is forced by the test, as the spec says; the release run proves it hosted).

## Design Notes

**Finding (for the lead):** the hosted give-up was not a slow analysis. Its state was unchanged from the first check to the last (117 s): the analysis was at its workflow task (task 525), and the product had closed the issue. That is the DW-632 signature, which `DecisionPlanCase.ClosedUnderAnalysis` already names and the teardown already ends. A longer wait would not have helped. The fix counts that state as "reached its workflow task", which is the AC's own wording, and ends it as the teardown does. How the issue came to be closed is not known. It may be the product's minute task working the KPI while `ClearRaised` rebuilds the candidate cubes for the kinds before it (inference).

**Governing ADs:** AD-7: the reconciler alone calls `closeissue` and writes an issue's status in product code. This test cleanup reaches `Issues.EndLeft` through `DecisionPlanCase.EndAnalysis`, as the class teardown (`EndRunning`) and `IssueKpiFixture.ClearIssues` (`Issues.CloseOne`) already do in test code, so this is no new crossing. AD-8: only documented calls (data API, `closeissue`). AD-22: tier 2 tests run on a stack. AD-23: `ci/stack.sh` throwaway stacks, one per lane. Rule 21: slot C is not used, because the stack's install compiles the changed classes.

**Integration ACs:** no service is introduced. Consumes: `DecisionPlanCase.EndAnalysis`, `ClosedUnderAnalysis`, `CheckStatus`, `Uncompleted`; `Issues` parameters; `IssueKpiFixture.ClearIssues`, `HoldsTask`, `LatestAnalysis`. Consumed-by: every `ShippingRuleCase` subclass's `OnAfterAllTests` (`ClearRaised`), MinimumDaysTest, ShippableStockTest, PackFirstListTest, AnalysisRestartTest, ChaseOverdueShipmentsCase, tier 3 MinimumDaysFlowTest, and Story 30.5's release run (where DW-774 reopens on any recurrence).

**Rule 2 (extend):** `QuietState` takes the place of `Analyzing`'s inline condition and is not a second decision. The end step reuses `DecisionPlanCase.EndAnalysis(…, 1)` and `ClosedUnderAnalysis` rather than copying `EndLeft`'s call. The new test (a) copies the setup lines of `TestTheTeardownReportsAnIssueClosedUnderItsWaitingAnalysis` (about 6 lines). A shared helper is not worth it for two tests two days before freeze.

**Decided in-stage:**
- (1) "Never deletes the issue while its analysis runs" (prompt item 2) applies to the hang path too. A give-up now leaves the KPI's issues in place instead of clearing them, because an analysis deleted while its process waits blocks the product's later analyses (`ClearIssues`' doc). The five give-up tests change from "cleared all the same" to "left in place", and each removes its own issues.
- (2) The bound stays 40 checks, `Hang 3` between them. Each check also runs Settle (at most 20 s) and the status check, so the wait is at least 120 s. Basis: on run 49971485792, an analysis reached its choice in 5.2 s and 3.1 s (`AnalysisRestartTest` `wait_seconds`), and 40 checks took at least 117 s there, so the bound is about 22 times the hosted figure. Whether a slower hosted analysis still fits inside it is (inference). The implement stage adds the local `analysis_to_task_seconds=`. The release run prints the hosted one through the new test's `RES timing` line.
- (3) The candidate uid is the issue's `impactedObjectId`. It can be read even after the caller deleted the record, and it is `none` when there is none.
- (4) Verdict word `stuck` → `hangs`, so that a hang reads as a hang (the Planner's criterion). `still analyzing` stays for a state that moved.

**Red first and what the release run proves:** the real race was not reproduced locally (Story 33.11: 9 of 9 local samples passed). Test (a) forces its end state through the setup the teardown test already uses, so it reproduces the hosted give-up signature and the 1 uncompleted analysis on the current code. The release run (Story 30.5) proves that MinimumDaysTest's cleanup passes on a hosted runner with no DW-510 line, and it prints the hosted `analysis_to_task_seconds=`.

**Ledger inbox:** DW-774: Tasks (`ShippingRuleCase.cls`, `ShippingRuleTest.cls`) and ACs 1-3.

**Footprint extensions (for the lead):** `src/OcuDocket/Test/Api/ShippingRuleCase.cls` and `src/OcuDocket/Test/Api/ShippingRuleTest.cls`. Neither is held or contended, and both are test code. **Public text:** none.

## Verification

Throwaway environment: `SCR=<tmp>/claude-501/s/521833193175/scratchpad; export TMPDIR=$SCR OCD_STACK_ROOT=$SCR/e30-21-stacks`. First check that `docker compose ls -a | grep ocd-epic-30` prints nothing. One stack at a time. A run over about 180 s moves to the background: wait for its notice, and do not start a second one. `RUN(<stack>, <class>[, <method>])` means: `printf '%s\n' '<count line>' 'Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete"[, "<method>"])' '<count line>' 'Halt' | bash ci/stack.sh session --name <stack> SC > $SCR/e30-21-<short>.log 2>&1; echo rc=$?`, where `<count line>` is `Set r=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS n FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0") Do r.%Next() Write "RES open ",r.n,!`. One RUN per tool call (timeout 600000).

**Commands:**
- Red first (once, before the fix): `bash ci/stack.sh up --name e30-21r > $SCR/e30-21r-up.log 2>&1; echo rc=$?` (the new tests on the current `ShippingRuleCase`; the class does not compile until `QuietState`/`DecisionOf` exist, so add those two as stubs that answer the current behavior: `QuietState` gives `Analyzing`'s current rule over the state text (ended, or issue `workflow` with analysis `workflow` and a task), and `DecisionOf` gives `""`; `Clause` takes the extra argument and ignores it). Then `RUN(e30-21r, OcuDocket.Test.Api.ShippingRuleTest, TestClearDecisionEndsAnAnalysisWhoseIssueTheProductClosedUnderIt)` -- expected FAIL: the status names `stuck (issue closed, analysis 1 workflow, task <n>` and the uncompleted assert fails. Record both lines. Then `RUN(e30-21r, …, TestAGiveUpNamesAHungAnalysisWithItsDecisionAndState)` -- expected FAIL on the old first sentence. Then `bash ci/stack.sh down --name e30-21r`, so the deleted-under-analysis leftover goes with it.
- `bash ci/stack.sh up --name e30-21 > $SCR/e30-21-up.log 2>&1; echo rc=$?` after the fix (`reload --name e30-21` for each later code change) -- `attempt=1`, so the classes compiled.
- `RUN(e30-21, OcuDocket.Test.Api.ShippingRuleTest)` (loop) -- 21 of 21 pass, `RES open` before = after, `analysis_to_task_seconds=` and `clear_seconds=` in the log.
- In tier 2 part 2's order, each alone (once): `RUN(e30-21, …)` for ShippableStockTest, ChaseOverdueShipmentsListTest, MinimumDaysTest, MoveSuppliersPlanTest, OrderAndMoveTest, OrderShortPartsListTest, PackFirstListTest, ReraiseTest, ShippingRulePlanTest, ShortTodayListTest, StopBuyingPlanTest, AnalysisRestartTest (full names from `ci/tier.sh 2 --list --part 2`) -- each passes, `RES open` before = after. Then `bash ci/stack.sh down --name e30-21`, and `docker compose ls -a | grep ocd-epic-30` prints nothing.
- `bash ci/tests/python-unit.test.sh > $SCR/e30-21-unit.log 2>&1; grep -E 'FAIL:|ERROR:' $SCR/e30-21-unit.log` (once) -- no match.
- `bash ci/static-checks.sh` (once) -- exit 0.
- `bash ci/tests/static-checks.test.sh > $SCR/e30-21-static-test.log 2>&1; echo rc=$?` (once, last; 15 to 30 minutes) -- rc=0.
- Not run here: tier 3's MinimumDaysFlowTest (it needs a stack with the issue flow). Its OK path through `ClearDecision` is unchanged, and the release run covers it.

Shared surfaces: ClearKpi's give-up text and the `hangs`/`still analyzing` words (ShippingRuleTest only); ClearKpi's clearing on a give-up (now left in place; only ShippingRuleTest's give-up tests depend on it); ShippingRuleTest's method count (19 → 22: two from the implement stage, one from QA; ci/tier.sh compares the instance's count with the source's, and tier 2 part 2 now lists 70 classes and 649 methods against 646 on run 49971485792); `IssueKpiFixture.AddAnalysis` gains an optional fourth argument (task, empty by default, so its 29 existing calls are unchanged). Every test added or changed passes on a fresh environment, in either order.

Mutations (one per AC; each applied on stack e30-21, observed red, and reverted):
- mutation: `QuietState` without `#Closed` -> test (b) red on `closed|1|workflow|525 is quiet`, and test (a) red (the give-up text, "no uncompleted analysis" and "no issue of the KPI is left" fail).
- mutation: `ClearKpi` without the `EndClosedUnder` step -> test (a) red ("no uncompleted analysis of the issue is left" and "no issue of the KPI is left"; `RES open` ended at 1).
- mutation: `ClearIssues` run after a give-up -> the hang test's "the issue was left in place" assert red (and the other four give-up tests' same assert).
- mutation: `Verdict` answering `stuck` -> the hang test's whole-text assert red.
- AC4 (basis): a recorded measurement, not an assert. No mutation.
- mutation (QA, DW-846; re-observed by code review on stack e30-21x against the changed test): `ClearKpi` runs `ClearIssues` whatever `EndClosedUnder` answered (the `ISOK(ended)` guard removed) -> `TestClearKpiLeavesTheIssuesInPlaceWhenTheEndOfAnAnalysisFails` red on "the issue was left in place" only; reverted by copy, tree byte-identical.
- mutation (code review, DW-846, the Matrix error path of AC1): `EndClosedUnder` throws away the end's status (`Do ..EndOneClosedUnder(...)` in place of `Set sc = $$$ADDSC(sc, ...)`) -> `TestClearKpiLeavesTheIssuesInPlaceWhenTheEndOfAnAnalysisFails` red on "the clearing answers the error of the end", "and it names that error" and "the issue was left in place" (stack e30-21x); reverted by copy, tree byte-identical.
- mutation (AC3, code review on stack e30-21x): `ClearKpi` without the `EndClosedUnder` step (`Set ended = $$$OK`) -> `RUN(e30-21x, ShippingRuleTest, TestClearDecisionEndsAnAnalysisWhoseIssueTheProductClosedUnderIt)` read `RES open 0` before and `RES open 1` after (the count AC3 compares; the test is red too). Reverted by copy, tree byte-identical. A mutation that skips `ClearIssues` on the quiet path (QA, tried on OrderAndMoveTest) did not turn it red there: that class leaves only completed analyses, so `RES open` stays 0.

**QA (DW-846):** new test double `src/OcuDocket/Test/Api/ShippingRuleEndFails.cls` (QA, not a test class: its name does not end in Test; `EndClosedUnder` answers an error) and new test `TestClearKpiLeavesTheIssuesInPlaceWhenTheEndOfAnAnalysisFails` in `ShippingRuleTest` (QA; 22 Test methods now). It runs `ClearKpi` through the double over an issue with a completed analysis (quiet at the first check): the status carries the end's error, the issue is still there, and `ClearKpi` of `ShippingRuleCase` then removes it. Run on stack e30-21q: `ShippingRuleTest` 22 of 22 pass, `RES open` 0 before and after, `analysis_to_task_seconds=2.257`, `clear_seconds=5.071`.

**Code review 1 (F-14; stack e30-21x, `attempt=1`, torn down; after the review patches):** the double now overrides `EndOneClosedUnder` (the end of one issue, which `EndClosedUnder` calls), and the DW-846 test's issue reads closed under a waiting analysis with a task written (`IssueKpiFixture.AddAnalysis` with its new task argument), so the end's error passes through the real `EndClosedUnder`. `ShippingRuleTest`: 22 of 22 pass, `RES open` 0 before and 0 after, `analysis_to_task_seconds=2.255`, `clear_seconds=5.071`. `IssuesTest` (an `AddAnalysis` caller, for the fixture's new argument): 18 of 18 pass, `RES open` 0 before and after. Tier 1 `bash ci/tests/python-unit.test.sh`: pass (2097 tests, no `FAIL:` or `ERROR:`). `bash ci/static-checks.sh`: exit 0 (a first draft that wrote the task by SQL from `Test/Api` was refused by `ci/layers.py` AD-1 (c), hence the fixture argument).

**Red first (run on stack e30-21r, the current ShippingRuleCase plus the two stubs, `RES open` 0 before):**
- red-first: `TestClearDecisionEndsAnAnalysisWhoseIssueTheProductClosedUnderIt` FAILED. The status read `An issue of the KPI OcuShippingRule was still being analyzed after 2 checks, so the cleanup deleted it before its analysis had ended or reached its workflow task. C5781911-F9FA-11F1-89E4-A6B9754D564C: stuck (issue closed, analysis 1 workflow, task 38, first seen 3 s and last changed 3 s before the last check). The product's master task: running.` The asserts "no uncompleted analysis of the issue is left" and "no issue of the KPI is left" failed, and `RES open` was 1 after it.
- red-first: `TestAGiveUpNamesAHungAnalysisWithItsDecisionAndState` FAILED on the old first sentence ("the whole text of the give-up", "the issue was left in place"). `RES open` was 1 before and after (the leftover of the first run on the same stack).

**Green results (stack e30-21, `attempt=1`, after the last patch):**
- `ShippingRuleTest`: 21 of 21 pass, `RES open` 0 before and 0 after (run five times in all).
- The twelve other classes of part 2, each alone in part 2's order, each passes, `RES open` 0 before and 0 after: ShippableStockTest 10, ChaseOverdueShipmentsListTest 3, MinimumDaysTest 16, MoveSuppliersPlanTest 16, OrderAndMoveTest 2, OrderShortPartsListTest 2, PackFirstListTest 5, ReraiseTest 27, ShippingRulePlanTest 8, ShortTodayListTest 3, StopBuyingPlanTest 6, AnalysisRestartTest 2 test methods. (The run was made twice: once before the review patches and once after them, both green.)
- Tier 1 `bash ci/tests/python-unit.test.sh`: pass (2097 tests, no `FAIL:` or `ERROR:`). `bash ci/static-checks.sh`: exit 0.

**Measured basis of the bound (Story 3.5's rule):**
- Measured locally (uncapped, alone, one throwaway stack): `analysis_to_task_seconds=` 2.255, 2.245, 2.258, 2.264 (green runs) and 4.787 (red run); `clear_seconds=` 5.074, 5.044, 5.071, 5.075 (green) and 6.118 (red). `AnalysisRestartTest` `wait_seconds=` 4.31 and 2.25 (first pass), 3.32 and 2.25 (second pass).
- Measured on hosted run 49971485792 (from the evidence log): `AnalysisRestartTest` `wait_seconds=` 5.224039 and 3.128941; the 40 checks of the give-up took at least 117 s.
- The bound of 40 checks (at least 120 s; the hosted give-up's 40 checks took at least 117 s) is about 22 times the slowest hosted figure of 5.2 s (117 / 5.224; 120 / 5.224 is 23). That a slower hosted analysis still fits inside it is (inference). The release run (Story 30.5) prints the hosted `analysis_to_task_seconds=` through the new test.

## Auto Run Result

Status: done
Blocking condition: none

**Summary:** `ClearKpi` now counts an analysis at its workflow task under a closed issue (the DW-774 hosted state) as quiet, ends it with the teardown's own reopen (`EndClosedUnder` through `DecisionPlanCase.EndAnalysis(issue, 1)`), then clears. When the bound is reached it leaves the KPI's issues in place and fails with the hang message. Hang message as printed by the new test: `An analysis of the KPI zz-kpi-stuck neither ended nor reached its workflow task within 2 checks, so the cleanup left the KPI's issues in place. zz-stuck-issue of the decision zz-stuck-record: hangs (issue open, analysis none, task none, first seen <n> s and last changed <n> s before the last check). The product's master task: running.`

**Files changed:**
- `src/OcuDocket/Test/Api/ShippingRuleCase.cls`: `QuietState`, `DecisionOf`, `EndClosedUnder`; `Analyzing`, `ClearKpi`, `Verdict`, `Clause`, `GiveUp` and the docs of the shared cleanup (footprint extension, test code, neither held nor contended).
- `src/OcuDocket/Test/Api/ShippingRuleTest.cls`: two new tests (21 Test methods now), two renamed, the five give-up tests assert "left in place" and remove their own issues (footprint extension, test code).

**Review:** 20 findings: 4 patched (ClearPolls, ClearRaised and ClearKind docs, `EndClosedUnder` Try/Catch, QuietState doc), 2 deferred (one root cause, in `deferred`), 14 rejected with reasons in the Review Triage Log. Follow-up review recommended: false (no high, no two mediums patched).

**Verification performed:** red first, green and measured figures as listed under `## Verification`; ShippingRuleTest 21 of 21 (five runs), the twelve other part 2 classes pass each alone with `RES open` 0 before and after (run before and after the review patches), tier 1 pass, `bash ci/static-checks.sh` exit 0. `bash ci/tests/static-checks.test.sh` rc=0.

**Residual risks:** the real race was not reproduced locally; Story 30.5's hosted release run proves it. A subclass that hangs now leaves its issue for the next class's cleanup instead of deleting it under its analysis (Design Notes decision 1). Public text: none.
