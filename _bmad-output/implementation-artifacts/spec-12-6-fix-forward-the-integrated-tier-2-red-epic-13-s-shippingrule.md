---
title: 'Story 12.6: Fix forward the integrated tier 2 red: Epic 13''s ShippingRulePlanTest on Epic 12''s Approve'
type: 'bugfix'
created: '2026-12-08'
status: 'done'
baseline_revision: '62e2543c52e054c3dc5fd74da2c51a897096b130'
baseline_commit: '62e2543c52e054c3dc5fd74da2c51a897096b130'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-9 L210-240, AD-10 L242-254, AD-11 L256-267, AD-22 L426-444, AD-27 L492-506 only)'
warnings: [oversized]
deferred:
  - summary: >-
      Production.IsItemRunning counts an uncompleted process instance of a business process item as a job, so a restart of OcuDocket Analysis while a decision's analysis waits for its choice fails after 60 s.
    evidence: |-
      Measured on s126 (plan stage): the six orphaned stop-buying analyses (OcuDocket_Product.Analysis, %IsCompleted 0) kept their instance ids under the host monitor's %Job node of OcuDocket Analysis beside the real job key; EnumerateJobStatus lists them, so StopItem waited its 60 s and AfterInstall.StartAnalysis answered "did not start". (inference) The same happens to an install over a running instance whose demo holds a decision waiting for its choice. Not this story's grant (Product/Production.cls).
    location: >-
      src/OcuDocket/Product/Production.cls:IsItemRunning
    severity: medium (unverified on the install path)
---

<intent-contract>

## Intent

**Problem:** On the integrated tree `OcuDocket.Test.Flow.ShippingRulePlanTest` (Epic 13) does not compile its generated command, and once that compiles its three Approve tests fail. `AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted` then fails in the same tier 2 run. So Epic 12 cannot merge on a green tier 2.

**Approach:** Fix each of the four measured causes where it lies. All four are in the tests' seams, none in Epic 12's Flow code: the command's `AwaitAction` signature, the press id the test's Approve must name, the real stop buying decision that the shipping rule classes leave half-analyzed, and the `^OcuDocket.State` put-back. Weaken no assertion. Then prove the class, its neighbors and the whole tier 2 green on fresh stacks.

## Boundaries & Constraints

**Always:**
- Every assertion of Epic 13's `ShippingRulePlanTest` and `ShippingRuleTest`, and of Story 12.0's `AwaitAction` and Story 12.4's `PressOf`, stays as it is: same expected values, same count of `Test` methods (7 and 6).
- `Flow/Action.cls` keeps `AwaitAction` as an instance `Method` with its deadline cap, and `PressOf` keeps refusing a command with no `PressId` (`not-open`).
- A class that ends, passed or failed, leaves `^OcuDocket.Config`, `^OcuDocket.State`, `^OcuDocket.Test`, the minimum days and the analysis item's process instances as it found them.
- Tier 2 and every destructive check run on a throwaway stack from `ci/stack.sh` named `s126` (one at a time, torn down before the stage returns), and `ci/tier.sh`'s own `tier2`. Slot A is used only to compile.
- ASCII-only source. Comments state the contract, never this story's history.

**Never:**
- Edit any `src/OcuDocket/Flow/**` class. No Flow cause was found, so the Flow grant is not used. Never edit `Product/**`, `ci/**`, `python/**`, `contract/**`, `Flow/Approve.cls`, `Flow/Confirm.cls`, `Flow/Lists.cls`, `_Check.rows`, `ci/clock.py`, or the contended paths.
- Quiet the stop buying decision in a class that asserts on it (`StopBuyingListTest`). Change `ShippingRuleCase.Clean`'s `RealUids`.
- Retry a test, push a `ci-check/` branch, or run a tier 2 class on slot A.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Command compiles | `OnBeforeAllTests` builds `ZzShippingCommand` from `CommandSource` | it compiles; 7 of 7 methods run | an ERROR #5477 is a red case |
| Approve names its press | `Press("relax-14")` returns id; `Approve("relax-14", id)` | outcome `applied|1`; setting 14; decision settled; press applied | none |
| Reload fails | `reloadFail` set; `Approve("relax-14", id)` | applied; recompute saw 21; reconcile queued; one log line; dataset record back to `supplied` | the class restores the record after the test too |
| Keep | `Approve("keep-21", id)` | applied; the quoted sentence; no executor call; logged with its copy | none |
| Shipping rule class ends | `ShippingRuleTest` or `ShippingRulePlanTest` on a fresh stack | 0 uncompleted `OcuDocket_Product.Analysis` rows; the analysis item's host monitor holds only its real job key | none |
| Stop buying asserted on | `StopBuyingListTest` (QuietStopBuying 0) | 3 of 3 pass; the kind is raised as before | none |
| Empty state at class start | `^OcuDocket.State` has no node; run `ShippingRulePlanTest` | `^OcuDocket.State` still has no node after the class | none |
| Next class | `AfterInstallTest` right after `ShippingRulePlanTest` | 15 of 15 pass, the analysis restart included | none |

</intent-contract>

## Code Map

- `src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls` -- Epic 13's class, 7 `Test` methods. `CommandSource` L51-82: `ClassMethod AwaitAction` L57 (cause 1). `OnBeforeAllTests` L122-149 copies `^OcuDocket.State` into `^||ShippingPlanState` L125-126. `Unprepare` L162-177 puts it back only `If $Data(^||ShippingPlanState)` L171 (cause 4). `OnBeforeOneTest` L194-198. `RestoreDataset` L227-237. `Press` L289-303 returns the press id. `Approve(optionId)` L306-317 sets no `PressId` L309 (cause 2). Callers: L379, L401, L423. Class doc L1-18, Approve doc L305.
- `src/OcuDocket/Test/Api/ShippingRuleCase.cls` -- base of `ShippingRuleTest`, `ShippingRulePlanTest` and `StopBuyingListTest`. Parameters L13-31. `OnBeforeOneTest` L56-65 sets steps and minimum days. `Clean` L116-125 deletes `RealUids` (`shipping-rule__all stop-buying__all`) and clears both KPIs' issues. Class doc L1-9.
- `src/OcuDocket/Test/Api/ShippingRuleTest.cls` -- Epic 13's, 6 `Test` methods, each `Raise`s (recompute plus listing). None asserts on stop buying: `Records` is always filtered to kind `shipping-rule`.
- `src/OcuDocket/Test/Flow/StopBuyingListTest.cls` -- 12.1's, extends ShippingRuleCase and asserts on the real stop buying decision. Unchanged. Measured: a base-wide quiet turns 3 of 3 red.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` L836-851 -- `QuietKinds` writes a withdrawn `stop-buying__all` record, so the candidate writer writes nothing for the kind (AD-27). It is a no-op when `OcuDocket.Ops.StopBuyingKpi` is not loaded. `UnquietKinds` deletes it. Reuse it as is, read-only.
- `src/OcuDocket/Test/Flow/ApproveTest.cls` L262-275 -- `Approve(uid, optionId, id)` sets `command.PressId = id`: the pattern to follow (Rule 2).
- `src/OcuDocket/Flow/Action.cls` -- read-only. `PressOf` L49-62: an empty `PressId` is refused `not-open` (Story 12.4, 1e77426c, DW-412). `AwaitAction` L168-187 is an instance `Method` (Story 12.0, 56b9a9cb).
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls` L443-456 -- read-only. `ClearIssues` closes an issue only when it already waits on workflow and holds a task, then deletes the analyses and the issue. An analysis still starting is left running with no issue.
- `src/OcuDocket/Product/Production.cls` -- read-only. `IsItemRunning` L163-168 is true for any host-monitor job key, the instance id of an uncompleted process included. `StopItem` L120-139.
- `src/OcuDocket/Ops/AfterInstall.cls` -- read-only. `StartItem` L192-211 and `AnalysisMessage` L30 produce "the analysis item OcuDocket Analysis did not start".
- `src/OcuDocket/Test/Ops/AfterInstallTest.cls` L233-242 -- read-only. `TestAnAnalysisItemThatRunsAlreadyIsRestarted`, 15 `Test` methods.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Test/Api/ShippingRuleCase.cls` -- add `Parameter QuietStopBuying As BOOLEAN = 0;`, with a doc line: whether each test keeps the real stop buying decision quiet. In `OnBeforeOneTest`, inside `If ..Ready`, after `SetMinimum`: when `..#QuietStopBuying`, `Set sc = ##class(OcuDocket.Test.Product.CandidateKpiFixture).QuietKinds()` and `If $$$ISERR(sc) Quit sc`. `Clean` already removes the record after each test. Update the class doc. -- cause 3, AC 2; extends `QuietKinds` (Rule 2).
- `src/OcuDocket/Test/Api/ShippingRuleTest.cls` -- add `Parameter QuietStopBuying As BOOLEAN = 1;`. The class doc says the stop buying decision is kept quiet, because the class asserts on the shipping rule only. -- cause 3.
- `src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls` -- (a) `CommandSource`: `Method AwaitAction(issueUid As %String)`, body unchanged. (b) `Approve(optionId As %String, id As %String)` sets `command.PressId = id`, as the analysis process does. The three callers pass the id that `Press` returned. (c) `Parameter QuietStopBuying As BOOLEAN = 1;`. (d) `OnBeforeAllTests` sets `^||ShippingPlanStateTaken = 1` after the copy. `Unprepare` restores when `$Get(^||ShippingPlanStateTaken)` (kill, then merge, even when the copy is empty) and kills both nodes. (e) Update the class doc and the docs of `Approve`, `OnBeforeAllTests` and `Unprepare`. -- causes 1, 2, 4; AC 1, AC 2.

- `src/OcuDocket/Test/Flow/PackFirstListTest.cls` -- [Ruling, implement round 1] cause 5: make the class leave 0 uncompleted `OcuDocket_Product.Analysis` rows of the real decisions (`shipping-rule__all`, `stop-buying__all`) when it ends. Prefer the measured pattern of cause 3 (keep the real decisions quiet while its settings plan runs, through `CandidateKpiFixture.QuietKinds` and the class's own minimum-days put-back) over clearing issues in `Wipe` (a clear before the analysis waits on workflow orphans it, cause 3). Its own `Test` count and assertions stay as they are. -- AC 2, AC 3.

**Acceptance Criteria:**
- AC 1: Given the integrated tree, when `ShippingRulePlanTest` runs on a fresh stack forward and reversed with its neighbors (`ShippingRuleTest`, `ShapeTest`, `StopBuyingListTest`, `AfterInstallTest`), then it compiles and 7 of 7 methods pass, and every neighbor passes its full count (6, 31, 3, 15). Each failure's cause is named in Design Notes. No assertion of Epic 13, Story 12.0 or Story 12.4 is weakened.
- AC 2: Given `ShippingRulePlanTest` (or `ShippingRuleTest`) has run, passed or not, when the class ends, then the snapshot (Verification "Snapshot") is identical to the one taken before it: `^OcuDocket.Config`, `^OcuDocket.State`, `^OcuDocket.Test`, the minimum days, 0 uncompleted analyses and only the real job key of OcuDocket Analysis. And `AfterInstallTest` run right after it passes 15 of 15.
- AC 3: Given this story's end, when `bash ci/tier.sh 2` runs on the story's tree, then it ends `PASS tier 2` with 0 failed methods, the method count equal to the source's, and every script rc=0.

### Review Findings

Code review 1 (2026-12-09; full tier, four layers on opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor): 33 rows (AA1-9, BH1-9, VG1-6, ECH1-9), 10 entries after grouping (high 0, medium 5, low 4, maybe-false 1); 1 decision resolved, 5 patched, 4 deferred, 9 rows rejected outright. Rules: 3 exempt (test seams only, no user-facing surface); 1 no service introduced; 6 AD-9, AD-10 (each Approve names its `PressId`), AD-11, AD-22 (destructive runs on throwaway stacks), AD-27 (a withdrawn record is written by test fixtures only, as `CandidateKpiFixture.QuietKinds` already does) match, no violation; 8 `QuietStopBuyingTest` is discovered (`tier.sh 2 --list`: 91 classes, 900 methods). Assertions of `ShippingRulePlanTest` (82 in 7 methods), `ShippingRuleTest` (65 in 6) and `PackFirstListTest` (42 in 5) are unchanged against `62e2543c`.

- [x] [Review][Decision] AC 2 as written is not met for `ShippingRuleTest`: it leaves `^OcuDocket.State("changeNumber")` raised, and the spec held two positions on rolling the counter back (AA2, AA3, AA8b, BH2, VG5, ECH8) -- resolved: a Rule 5 tier-1 clarification of AC 2 in the Spec Change Log (the spec's own Verification and I/O matrix already define `ShippingRuleTest`'s end as the analyses and the job key); `QuietStopBuyingTest`'s class doc no longer says the class puts everything back.
- [x] [Review][Patch] AC 3 had no tier 2 run on the final tree: the PASS (90 classes, 897 methods) predates QA's `QuietStopBuyingTest` (AA1, BH1, VG3, ECH7) [Verification] -- one `bash ci/tier.sh 2` on the reviewed tree, result in Verification.
- [x] [Review][Patch] `TestCleanTakesTheQuietRecordAway` passed when no quiet record had been written (QA's `QuietStopBuying = 0` mutation left it green; Rule 19) (BH4, VG4, ECH2) [src/OcuDocket/Test/Flow/QuietStopBuyingTest.cls:44] -- precondition assertion before `Clean`; the mutation now turns 3 of 3 red.
- [x] [Review][Patch] `QuietStopBuyingTest` details (AA7 wording, AA8a, BH5b-c, ECH3 hermeticity): `StopUid` repeated the fixture's `QuietUid` and its doc named a kind it did not declare; the base's doc ("a class that asserts on that decision leaves it 0") read as forbidding this class; test 2 asserted and cleaned while the reconcile its recompute queued could still run [src/OcuDocket/Test/Flow/QuietStopBuyingTest.cls:16, :33; src/OcuDocket/Test/Api/ShippingRuleCase.cls:32] -- `StopRecord` reads `CandidateKpiFixture`'s `QuietUid`; test 2 settles its reconcile (`RecomputeTest.HeaderMark`/`Settle`, as `PackFirstListTest.Recompute` does) before it asserts; the base doc says "asserts on the decision as raised (StopBuyingListTest)".
- [x] [Review][Patch] Verification out of date (AA4, BH6a, BH7a): the loop command's "only the three test classes", the slot A compile list, Shared surfaces without the quiet `shipping-rule__all` record, the AC 3 `mutation:` line read as observed in a tier run [Verification] -- updated.
- [x] [Review][Patch] `PackFirstListTest`'s STACK ONLY sentence did not name the records `QuietReal` writes and deletes (BH7b) [src/OcuDocket/Test/Flow/PackFirstListTest.cls:7] -- named.
- [x] [Review][Defer] No order-independent committed check that a class leaves no uncompleted analysis: the quiet opt-ins and `PackFirstListTest.QuietReal` are observed only by `AfterInstallTest`, through DW-507's `IsItemRunning`, and a later class's `Clean` can mask a regression of one half of `QuietReal` (BH3, BH5a, VG1, VG2) [src/OcuDocket/Test/Ops/AfterInstallTest.cls:233] -- deferred: DW-510 `routed owner=12-3-epics-10-11-and-20-clean-up-ci-checks-and-the-web-spec-split` (in-epic: a tier 2 check; this story's classes are count-frozen or kept minimal by the lead); fix-risk med.
- [x] [Review][Defer] Rule 2 forced copy: `PackFirstListTest.QuietReal` repeats `CandidateKpiFixture.QuietKinds`'s withdrawn-record shell for `shipping-rule__all` (lead question; BH7c "extended, not copied" no longer holds) [src/OcuDocket/Test/Flow/PackFirstListTest.cls:99] -- deferred: DW-509 `routed owner=burndown` (the fixture is also edited on Epic 16's unmerged branch; no later Epic 12 story touches it); fix-risk low.
- [x] [Review][Defer] Epic 16's `ShippingRuleCase.ClearDecision` (wait until no issue is analyzed, then clear) is a second workaround for DW-507's root cause in the same base class (AA9, BH9) -- deferred: DW-507 `occurrence` and trailer note, for whoever resolves it.
- [x] [Review][Defer] (maybe-false; medium if true) `ShippingRuleCase.Raise` queues the reconcile before `ListNow`, so a reconcile that runs first could list the shipping rule and raise its issue, and `Clean` could orphan its analysis (ECH3) [src/OcuDocket/Test/Api/ShippingRuleCase.cls:140] -- deferred: DW-507 note, unverified; measured 0 uncompleted analyses after `ShippingRuleTest` (forward, reversed, tier 2) and after `QuietStopBuyingTest` (q126, r126 twice); settles with repeated runs of those classes counting uncompleted analyses.

Rejected:
- AA5 `false`: the frontmatter `status` is build-auto's machine state, not the review state (sprint-status holds `review`); the Triage Log date is cosmetic.
- AA6 `low`: QA's stack was named `q126`, not `s126`; it was one throwaway stack, torn down, with no overlap; the name has no effect.
- AA7 (rest) `low`: `QuietStopBuyingTest` is a new file, not on the contended list; Epic 16's `ShippingRuleCase` changes reach it as they reach the other subclasses. Its reversed-order run is now measured (Verification).
- BH6b, ECH9 `low`: the cycle-log mutation counts (5, 7, +8) and `dev_complete` line counts are the lead's bookkeeping; the spec's `mutation:` lines are the record.
- BH7d `low`: Design Notes "Footprint extensions" and "Integration / reuse" and the Auto Run Result's "Files changed" are not review-editable; the footprint (four changed test classes, one added) is reported in the review's closing summary.
- BH8 `low`: DW-507's body (footprint written as a path, a 147-character note) cannot be rewritten in an append-only ledger; reported to the lead.
- VG6 `low`: a throw from `PackFirstListTest.Write` in `OnAfterAllTests` skips `UnquietReal` (and the existing `Wipe` and `##super`), but the next `ShippingRuleCase` class's `Clean` deletes both records; the fix adds a Try for a failure that already breaks the class's own put-back.
- ECH1 `false`: `src/OcuDocket/Ops/StopBuyingKpi.cls` is in the tree, so `QuietKinds` always writes the record on a stack of this tree; a loud failure without it is correct.
- ECH4 `low`: `QuietReal` deleting an open real record that holds an analysis needs such a record at class start; the 44 classes before it leave none (measured, round 1); a guard would add state handling never demonstrated.
- ECH5 `maybe-false` (low if true): a command queued by the last Approve moving `changeNumber` after `Unprepare`'s put-back; snapshots 2/3 and 4/5 were identical forward and reversed.
- ECH6 `low`, spec-bound: `Unprepare`'s kill-then-merge (even when empty) is task (d); a restore of the saved copy also brings the change number back, and the reset number keeps the state version unique (AD-14).

## Spec Change Log

- Implement round 1 halted `intent gap`: the (once) tier 2 failed on a fifth cause, `PackFirstListTest` (Epic 15) orphaning two analyses. Lead ruling (decide, clarification round 1 of 3): add `src/OcuDocket/Test/Flow/PackFirstListTest.cls` to this story (merged Epic 15 test, under the `src/OcuDocket/Test/**` grant, not contended). Re-run the (once) tier 2 after the fix.
- Code review 1 (2026-12-09), Rule 5 tier-1 clarification of AC 2, apply and report (the lead asked the review to rule; the frozen intent block is not edited). For `ShippingRuleTest`, and likewise for `PackFirstListTest` and `QuietStopBuyingTest` under the Always line "A class that ends ... leaves ... `^OcuDocket.State` ... as it found them", the snapshot identity covers `^OcuDocket.Config`, `^OcuDocket.Test`, the minimum days, 0 uncompleted analyses, the job key of OcuDocket Analysis, and `^OcuDocket.State` except its node `changeNumber`. The change item moves that node at the end of every command that changed what a reader sees (`Store.State.Moved`, AD-14), as in most tier 2 classes; this story changes nothing in how these classes send commands, the counter is none of the five causes, and `AfterInstallTest` right after them passes 15 of 15. `ShippingRulePlanTest` keeps the full identity, `changeNumber` included (cause 4, task (d)). Original wording: "Given `ShippingRulePlanTest` (or `ShippingRuleTest`) has run, passed or not, when the class ends, then the snapshot ... is identical to the one taken before it: `^OcuDocket.Config`, `^OcuDocket.State`, ...". Why a clarification and not a fix: the spec's own Verification diffs only the snapshots around `ShippingRulePlanTest` and expects only the analyses and the job key after `ShippingRuleTest` (I/O matrix row "Shipping rule class ends"), so this restates the AC as the spec measures it; a fix would copy `ShippingRulePlanTest`'s put-back (Rule 2) into `ShippingRuleTest` or `ShippingRuleCase`, files Epic 16 also edits and the lead keeps minimal. QA's reason ("rolling a counter back below numbers already handed out") is not the reason: a restore of the saved copy brings the change number back by design, and the reset number keeps the state version unique (AD-14).

## Review Triage Log

### 2026-12-08 -- Review pass
- verdicts: 20 findings -- high 0, medium 0, low 15, false 3, maybe-false 2
- findings:
  - `[false]` `[reject]` Intent audit: the diff prevents the half-analysis (quiet record) instead of completing it -- the Approach and Design Notes decided 3 and the lead's ruling name the quiet record; the Boundaries only forbid it in a class that asserts on stop buying.
  - `[low]` `[reject]` PackFirstListTest.QuietReal repeats the withdrawn shell of CandidateKpiFixture.QuietKinds -- the fixture is on Epic 16's list (ruling: shared fixtures HALT), QuietKinds covers stop buying only; the copy is forced and its reason goes in the commit message.
  - `[low]` `[reject]` PackFirstListTest removes its quiet records only in OnAfterAllTests -- each test rewrites them first (delete then create), and a class aborted mid-run leaves them only on a throwaway stack.
  - `[low]` `[reject]` No assertion observes that the quiet records work (blind hunter) -- AC 2 is pinned by the Snapshot recipe and AfterInstallTest right after (Design Notes decision 4); the recorded mutations go red there.
  - `[false]` `[reject]` Other ListsCase classes (StripAreaTest, DecisionsAreaTest, ListsRowsTest) may orphan analyses too -- measured in round 1: the 44 classes before PackFirstListTest leave 0.
  - `[low]` `[reject]` A failed QuietKinds returns before ##super in ShippingRuleCase.OnBeforeOneTest -- the spec's own shape (`If $$$ISERR(sc) Quit sc`); the test then fails loudly with that status.
  - `[false]` `[reject]` AwaitAction Method change is not mentioned in comments -- Rule 14: comments state the contract, never history.
  - `[low]` `[reject]` No assertion observes the quiet records (verification-gap) -- same root cause as row 4: AfterInstallTest is the committed downstream observer in tier 2; a test method cannot observe its class's end (decision 4).
  - `[low]` `[reject]` ^OcuDocket.State put-back has no committed check -- by design (decision 4: ci/** not granted); pinned by the Snapshot mutation line.
  - `[low]` `[patch]` AC 3 has no mutation line -- patched: a `mutation:` line for AC 3 added to Verification.
  - `[low]` `[reject]` QuietReal deletes a pre-existing shipping-rule record -- the class runs on throwaway stacks only (class doc) and ShippingRuleCase.Clean does the same for RealUids.
  - `[low]` `[reject]` Duplicate of row 2 (shell JSON and deadline copy).
  - `[maybe-false]` `[reject]` Prepare runs before QuietReal, so the settings plan may raise a real decision first -- measured: the class leaves 0 uncompleted analyses with the current order; a one-time raise would be low.
  - `[low]` `[reject]` QuietReal's reply is never read -- harmless.
  - `[low]` `[reject]` Delete of the pre-existing record unchecked -- repeat of row 11; a failed delete makes Create fail loudly.
  - `[low]` `[reject]` Delete failure drops its status -- same as row 15.
  - `[low]` `[reject]` UnquietReal not in OnAfterOneTest -- repeat of row 3.
  - `[low]` `[reject]` QuietKinds failure skips ##super -- repeat of row 6.
  - `[low]` `[reject]` Press id undefined when Begin fails -- Press is Epic 13's unchanged method; the failed Begin is asserted there and the test fails loudly.
  - `[maybe-false]` `[reject]` OnAfterAllTests skips UnquietReal when Ready is 0 -- would be low at most; Ready 0 means the class changed nothing.

## Design Notes

**Ruling (lead, implement round 1, decide):** cause 5, `PackFirstListTest` -- its settings plan runs a step 2a recompute that raises the real shipping rule and stop buying decisions; `Wipe` clears only the pack-first list, so two analyses are orphaned and `AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted` fails in tier 2 (measured by the implement stage: 44 earlier classes leave 0, this class leaves 2). The file is added to the story. If the re-run tier 2 shows another merged test class orphaning analyses the same way, the same fix applies to it in this pass (record each in this list), EXCEPT a file Epic 16 also edits (`SettingsAreaTest`, `ShippingRuleCase`, `ShippingRuleTest`, `OnTimeTest`, `ShippableStockTest`, `StepOneCase`, `ApproveTest`, `MinimumDaysTest`, `CandidateKpiFixture`, `KpiReaderTest`, `ApproveFlowTest`, `MinimumDaysFlowTest`; the first two already in this story stay minimal) -- such a file, or a fix in a shared fixture (`ListsCase`, `IssueKpiFixture`), HALTs as an intent gap. `Production.IsItemRunning` stays out (not granted). The three-class diff of round 1 is in the tree, uncommitted, on purpose: it is this story's own unreviewed work; keep it, and review and commit it with the rest.

**Causes, measured on stack `s126` (plan stage, HEAD d81dd9ed, release tree of HEAD; one class per session):**
1. **ERROR #5477, the command does not compile.** `CommandSource` overrides `AwaitAction` as a `ClassMethod`. Story 12.0 (56b9a9cb) made it an instance `Method` that reads `..PressedSeconds()` and `..IssueStatus()`. `OnBeforeAllTests` fails, and 0 of 7 methods run. This is the test's seam: it assumed the old signature, so the fix is the one word.
2. **The Approve is refused `not-open`.** Story 12.4 (1e77426c, DW-412, AD-10: "the change item ends the press that was made") matches a press only by the command's `PressId`. The test's `Approve(optionId)` sends none. With cause 1 fixed, measured: `TestApprovingRelax14...` failed 9 asserts, `TestAReloadThatFails...` failed 6 ("the Approve stays applied", "the recompute still ran ...", "a reconcile was queued", "the failure is logged once", "the setting reads 14", "the decision is settled"), and `TestTheKeepAnswer...` failed 5 and ended in `<INVALID OREF>` at `copy.chosenOption`. 4 methods passed. (The lead's count of 24 was taken on tree 35669e61, before Story 12.1.) Passing the id that `Press` returned, as `ApproveTest.Approve` does, makes all 7 pass. No Epic 12 guarantee is broken.
3. **AfterInstallTest knock-on: orphaned stop buying analyses.** Story 12.1 makes every step 2a recompute raise `stop-buying__all` beside the shipping rule. In `ShippingRuleTest` and `ShippingRulePlanTest` the reconcile lists it, the product raises its issue, and an OcuDocket Analysis process starts. `ShippingRuleCase.Clean` then deletes the record and the issue before that analysis waits on workflow, so `ClearIssues` does not close it, and the process never completes. Its instance id stays a job key of the analysis item, `Production.IsItemRunning` stays 1 after the stop, `StopItem` waits 60 s, and `AfterInstall.StartAnalysis` answers "did not start". Measured: after `ShippingRulePlanTest` (causes 1 and 2 fixed) there were 6 uncompleted analyses, all `stop-buying__all`, and `AfterInstallTest` failed exactly that method. After `ShippingRuleTest` there were 2. With the quiet record there were 0, and `AfterInstallTest` passed 15 of 15. In Story 12.1's tier run `ShippingRulePlanTest` aborted at cause 1, so the orphans there came from `ShippingRuleTest`, which runs earlier in the tier. The lead's inference (a broken dataset setting) did not hold: the dataset record is never changed before cause 1 aborts the class, and a dataset snapshot after the fixed class was unchanged.
4. **`^OcuDocket.State` is not put back when it was empty.** `Unprepare` restores only `If $Data(^||ShippingPlanState)`. On a fresh stack, `^OcuDocket.State("changeNumber")=7` was left behind. With the taken flag, the snapshot was identical (tested with an empty State and with a non-empty one).

**Governing ADs:** AD-10 (a press is named by the command's `PressId`; one command at a time), AD-9 (the analysis process waits for the choice; a close resumes it Cancelled), AD-11 (tier 2 applies a plan through the executor; `ExecutorFixture`), AD-22 (tier 2 on a stack; hermetic tests), AD-27 (the writer writes nothing for a withdrawn record: the quiet record).

**Integration / reuse (Rules 1, 2):** No new service or module. `QuietStopBuying` is a test-base switch. Consumed-by: `ShippingRuleCase.OnBeforeOneTest`, for `ShippingRuleTest` and `ShippingRulePlanTest` (this story). Its integration observable is AC 2, measured on a real stack: `AfterInstallTest` passes right after them. Consumes: `CandidateKpiFixture.QuietKinds` (extended, not copied), `OcuDocket.Flow.Gate` with the real `Flow.Approve`, `ExecutorFixture`. `Approve(optionId, id)` follows `ApproveTest.Approve(uid, optionId, id)`. It is not unified with it, because `ApproveTest` also records the uid in its own `^OcuDocket.Test("approve")` node.

**Ledger inbox:** none owned by this story.

**Decided in-stage:**
- (1) The quiet is opt-in (`QuietStopBuying` 0 in the base), so `StopBuyingListTest` stays unchanged. Measured: a base-wide quiet turned its 3 methods red.
- (2) The quiet goes in `OnBeforeOneTest`, so it is written again after every `Clean`, which deletes `RealUids`. `Clean` stays as it is.
- (3) The fix of `Production.IsItemRunning` (a waiting analysis looks like a job) is outside the grant. It is recorded in `deferred:` for the lead to route.
- (4) AC 2 is pinned by the Snapshot recipe and by `AfterInstallTest` right after, not by a committed script: `ci/**` is not granted, and a test method cannot observe its own class's end.
- (5) The full `ci/tier.sh 2` is one call, with its output in a log and short foreground polls for the exit line, as the lead directs. It cannot be split, because the tier's totals come from one run.

**Footprint extensions (report):** `src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls`, `src/OcuDocket/Test/Api/ShippingRuleCase.cls`, `src/OcuDocket/Test/Api/ShippingRuleTest.cls` (Epic 13's merged test files, under the `src/OcuDocket/Test/**` grant; none contended). No Flow class is edited.

## Verification

**Setup:**
- Every call exports `TMPDIR=<stage scratchpad>`. Fresh tree: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-126; bash ci/release-tree.sh --ref "$t" "$D"`.
- Stack: `OCD_STACK_CAP=8 bash ci/stack.sh up --name s126 --from "$D" > "$TMPDIR/s126-up.log" 2>&1; echo rc=$?`. Expect rc=0 and attempt=1. Down with `bash ci/stack.sh down --name s126`. One stack at a time.
- Class call C: `printf '%s\n' 'Set ^UnitTestRoot="/tmp/ocd-unit"' 'Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")' 'Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")' Halt | bash ci/stack.sh session --name s126 SC > "$TMPDIR/C.log" 2>&1`. Read the totals and the failed asserts from `%UnitTest_Result` of the last instance, as `ci/tier.sh`'s `unit.cos` does. A call over about 180 s is moved to the background: wait for its notice, and never start a second one.
- Snapshot N: pipe these lines to `bash ci/stack.sh session --name s126 SC`, keep what lies between `SNAP begin` and `SNAP end` in `$TMPDIR/snap-N.txt`, and compare two snapshots with `diff`:
  - `ZWrite ^OcuDocket.Config,^OcuDocket.State,^OcuDocket.Test`
  - the minimum days (`Core.Context.ReadSettings`)
  - `SELECT COUNT(*) FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0`
  - each key of `^IRIS.Temp.EnsHostMonitor("SC","OcuDocket Analysis","%Job",*)`, with a `sys:<pid>` key written as `sys`.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/clock.py check && bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `git diff --quiet -- src/OcuDocket/Flow src/OcuDocket/Product ci python contract && git status --short` -- expected: exit 0, and only the story's test classes are changed: the four named in Tasks, and QA's added `QuietStopBuyingTest`.
- (loop) Slot A, compile only: `iris_server_info` on `ocudocket-slot-a` (2026.1, web 52860), then `iris_doc_load` and `iris_doc_compile` in namespace `SC` for the changed classes (`ShippingRuleCase`, `ShippingRuleTest`, `ShippingRulePlanTest`, `PackFirstListTest`, `QuietStopBuyingTest`), plus `OcuDocket.Test.Flow.StopBuyingListTest` (a subclass of the changed base). Expected: clean.
- (loop) Forward, on a fresh `s126`, one class per call: Snapshot 0, `OcuDocket.Test.Api.ShippingRuleTest`, Snapshot 1, `OcuDocket.Test.Flow.ShapeTest`, Snapshot 2, `OcuDocket.Test.Flow.ShippingRulePlanTest`, Snapshot 3, `OcuDocket.Test.Flow.StopBuyingListTest`, then `OcuDocket.Test.Ops.AfterInstallTest`. Expected: 6/6, 31/31, 7/7, 3/3 and 15/15 passed. `diff snap-2 snap-3` is empty. Snapshots 1 to 3 show 0 uncompleted analyses and only the `sys` job key.
- (loop) Reversed, on a new fresh `s126` (down, then up): `AfterInstallTest`, `StopBuyingListTest`, Snapshot 4, `ShippingRulePlanTest`, Snapshot 5, `ShapeTest`, `ShippingRuleTest`, then `AfterInstallTest` again. Expected: every class passes its full count, `diff snap-4 snap-5` is empty, and the last `AfterInstallTest` is 15/15. Then `bash ci/stack.sh down --name s126`.
- (once) `bash ci/tier.sh 2 > "$TMPDIR/tier2.log" 2>&1; echo "rc=$?" >> "$TMPDIR/tier2.log"`, with `s126` down first. It ran 1265 s locally, so it moves to the background: wait for its notice, or poll `tail -n 3 "$TMPDIR/tier2.log"` with short foreground calls until the `rc=` line appears. Expected: `PASS tier 2: 91 classes, 900 methods, 15 scripts` with QA's class (90 and 897 before it; or the counts that `bash ci/tier.sh 2 --list` prints), and `rc=0`.
- (once) `bash ci/tests/python-unit.test.sh > "$TMPDIR/py.log" 2>&1; echo rc=$?` -- expected: rc=0 (unchanged; no Python is touched).
- (once) `bash ci/stack.sh ls` -- expected: no `ocd-epic-12-s126` and no `ocd-epic-12-tier2` project left.

**Shared surfaces:** `ShippingRuleCase`'s per-test preparation (`ShippingRuleTest`, `ShippingRulePlanTest`, `StopBuyingListTest`, `QuietStopBuyingTest` extend it); the `stop-buying__all` record (`QuietKinds` writes it, `ShippingRuleCase.Clean` and `UnquietKinds` delete it); the withdrawn `shipping-rule__all` record (`PackFirstListTest.QuietReal` writes it, `UnquietReal` and `ShippingRuleCase.Clean` delete it); `^OcuDocket.State`; the process instances of the OcuDocket Analysis item (`AfterInstallTest`). Every test added or changed passes on a fresh environment, in either order.

**Planned mutations (Rule 19).** Load a scratch copy over the stack's class, observe, reload the original. Never edit the tree.

| Mutation | Red |
| --- | --- |
| `CommandSource` back to `ClassMethod AwaitAction` (AC 1) | `ShippingRulePlanTest` case: OnBeforeAllTests ERROR #5477, 0 of 7 methods ran |
| `Approve` sets no `PressId` (AC 1) | `TestApprovingRelax14...`, `TestAReloadThatFails...`, `TestTheKeepAnswer...` ("the Approve is applied") |
| `ShippingRulePlanTest` with `QuietStopBuying = 0` (AC 2) | Snapshot after: uncompleted analyses > 0; `AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted` red right after (measured in the plan stage: 6 orphans, red) |
| `Unprepare` back to `If $Data(^||ShippingPlanState)`, run after `Kill ^OcuDocket.State` (AC 2) | Snapshot diff: `^OcuDocket.State("changeNumber")` left (measured: 7) |
| `StopBuyingListTest` with `QuietStopBuying = 1` (opt-in is load-bearing) | `StopBuyingListTest` 3 of 3 red (measured) |

mutation: `CommandSource` back to `ClassMethod AwaitAction`, scratch copy loaded over `ShippingRulePlanTest` on s126 -> red: the case fails with ERROR #5477 (keyword 'ClassMethod' must be '0'), 0 of 7 methods ran; original reloaded.
mutation: `Approve` sets no `PressId` -> red: 3 of 7 methods fail (`TestApprovingRelax14...` 9 asserts, `TestAReloadThatFails...` 6 asserts, `TestTheKeepAnswer...` 5 asserts and `<INVALID OREF>`); original reloaded.
mutation: `ShippingRulePlanTest` with `QuietStopBuying = 0` -> red: the class passes 7 of 7, Snapshot after shows 3 uncompleted analyses and the job keys 101, 103, 105 beside `sys`, and `AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted` fails right after ("the analysis item OcuDocket Analysis did not start"); original reloaded.
mutation: `Unprepare` back to `If $Data(^||ShippingPlanState)`, run after `Kill ^OcuDocket.State` -> red: Snapshot after shows `^OcuDocket.State("changeNumber")=3` left; the original leaves no node; original reloaded.
mutation: `StopBuyingListTest` with `QuietStopBuying = 1` -> red: 3 of 3 methods fail; original reloaded.
mutation: `PackFirstListTest.QuietReal` without its shipping rule record (stop buying only), scratch copy loaded over the class on s126 -> red: the class passes 5 of 5, Snapshot after shows 1 uncompleted analysis and a job key beside `sys`; original reloaded, tree byte-identical.
mutation: `PackFirstListTest.OnBeforeOneTest` without the `QuietReal` call -> red: 5 of 5 pass, Snapshot after shows uncompleted analyses and job keys 50 and 62 beside `sys`, and `AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted` fails right after ("the analysis item OcuDocket Analysis did not start"); original reloaded, tree byte-identical.
mutation: AC 3 (the integrated tier 2) -> `PackFirstListTest.OnBeforeOneTest` without the `QuietReal` call (the line above): the class still passes, and `AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted` fails right after, the one method that made tier 2 red. (inference: observed at class level, `PackFirstListTest` then `AfterInstallTest`; no full tier 2 was run with the mutation.)

(QA) `src/OcuDocket/Test/Flow/QuietStopBuyingTest.cls` (3 `Test` methods): pins `ShippingRuleCase.QuietStopBuying` directly (AC 2's quiet record): the withdrawn `stop-buying__all` record stands before the test, one recompute leaves it withdrawn while the shipping rule is raised, and `Clean` takes it away. Discovered by tier 2 as `OcuDocket.Test.*Test` (tier 2 lists 91 classes). On a fresh stack q126: 3 of 3 pass; snapshot (Config, State, Test, minimum days, uncompleted analyses, job keys) identical before and after except the counter `^OcuDocket.State("changeNumber")`; 0 uncompleted analyses and only the `sys` job key; `AfterInstallTest` 15 of 15 right after and `StopBuyingListTest` 3 of 3.
mutation (QA): `QuietStopBuying = 0` in `QuietStopBuyingTest` (parameter default changed on the stack, tree untouched) -> `TestTheQuietRecordStandsBeforeTheTestAsAWithdrawnStopBuyingRecord` (not-found) and `TestARecomputeRaisesTheShippingRuleAndLeavesStopBuyingWithdrawn` red, 2 of 3 failed; parameter put back, class recompiled, 3 of 3.
mutation (QA): `ShippingRuleCase.RealUids` without `stop-buying__all` (parameter default changed on the stack, tree untouched) -> `TestCleanTakesTheQuietRecordAway` red, 1 of 3 failed; parameter put back, class recompiled.
(QA) Measured, not an AC failure: `ShippingRuleTest` and the new class leave `^OcuDocket.State("changeNumber")` raised (a monotonic counter every gate command increments); AC 2's "snapshot identical" holds for `ShippingRulePlanTest` (put back by its taken flag) and for the analyses, minimum days and job key of the other classes. `PackFirstListTest` the same; no fix, because rolling a counter back below numbers already handed out is not hermeticity.
(Review 1) The AC 2 counter is settled by a clarification in the Spec Change Log, which also replaces the reason above. Patches: `QuietStopBuyingTest` (precondition before `Clean`, test 2 settles its reconcile, `StopRecord` reads the fixture's `QuietUid`, class doc), doc lines in `ShippingRuleCase` and `PackFirstListTest`. Slot A: load and compile of the three changed classes and of `StopBuyingListTest`, `ShippingRuleTest`, `ShippingRulePlanTest`, clean. On a fresh stack r126 (from the working tree, attempt 1): Snapshot 0, `QuietStopBuyingTest` 3/3, Snapshot 1 (identical except `^OcuDocket.State("changeNumber")=4`, a node the class found absent; 0 uncompleted analyses, job key `sys` only), `AfterInstallTest` 15/15, `StopBuyingListTest` 3/3; reversed: Snapshot 2, `QuietStopBuyingTest` 3/3 after `StopBuyingListTest`, Snapshot 3 (`diff` empty, 0 uncompleted, `sys` only), `AfterInstallTest` 15/15. r126 down.
mutation (review): `QuietStopBuying = 0` in `QuietStopBuyingTest` (parameter default changed on r126, tree untouched) -> 3 of 3 red, `TestCleanTakesTheQuietRecordAway` at its new precondition ("the stop buying record stands before Clean": not-found); parameter put back and recompiled on the stack; tree byte-identical (`git status --short`, `git diff --stat` unchanged).
(Review 1) AC 3 on the reviewed tree (the patches above and QA's class included): `OCD_STACK_CAP=8 bash ci/tier.sh 2` ended `PASS tier 2: 91 classes, 900 methods, 15 scripts`, rc=0 (`tier_seconds=1257`); its stack is gone (`ci/stack.sh ls`). F-14 after the patches: `bash ci/static-checks.sh` rc=0; `bash ci/tests/python-unit.test.sh` rc=0 (1053 tests).

## Auto Run Result

Status: done
Blocking condition: none

Summary: five test-seam causes fixed, no Flow, Product, ci, python or contract file touched. (1) the generated command overrides `AwaitAction` as an instance `Method`; (2) `Approve(optionId, id)` names the press id `Press` returned; (3) `ShippingRuleCase` gains the opt-in parameter `QuietStopBuying` (1 in `ShippingRuleTest` and `ShippingRulePlanTest`) that writes the withdrawn `stop-buying__all` record through `CandidateKpiFixture.QuietKinds`; (4) `ShippingRulePlanTest` restores `^OcuDocket.State` through a taken flag even when it was empty; (5) `PackFirstListTest` keeps both real step 2a decisions quiet per test (`QuietReal`, with its own withdrawn `shipping-rule__all` record because `QuietKinds` covers stop buying only and the fixture is on Epic 16's list) and removes them after the class.

Files changed:
- `src/OcuDocket/Test/Api/ShippingRuleCase.cls`: `QuietStopBuying` parameter and its guarded call.
- `src/OcuDocket/Test/Api/ShippingRuleTest.cls`: `QuietStopBuying = 1`.
- `src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls`: causes 1, 2, 4 and the quiet parameter.
- `src/OcuDocket/Test/Flow/PackFirstListTest.cls`: cause 5 (`QuietReal`, `UnquietReal`, two parameters).

Review: 20 findings from four layers (high 0, medium 0, low 15, false 3, maybe-false 2). Patches applied: 1 (the AC 3 `mutation:` line). Deferred: none new (the `IsItemRunning` item stays in `deferred:`). Rejected: 19, each with its reason in the Review Triage Log. Follow-up review recommended: false.

Verification: `layers.py`, `signature.py`, `clock.py` check and `static-checks.sh` rc=0; no Flow/Product/ci/python/contract change; slot A compile clean; on fresh `s126` forward and reversed, `ShippingRuleTest` 6/6, `ShapeTest` 31/31, `ShippingRulePlanTest` 7/7, `StopBuyingListTest` 3/3, `PackFirstListTest` 5/5, `AfterInstallTest` 15/15, snapshots identical with 0 uncompleted analyses; seven mutations red; `bash ci/tier.sh 2` ended `PASS tier 2: 90 classes, 897 methods, 15 scripts` (rc=0); `bash ci/tests/python-unit.test.sh` rc=0 (1053 tests); `bash ci/stack.sh ls` shows none of my stacks.

Residual risks: `PackFirstListTest` leaves `^OcuDocket.State("changeNumber")` raised (its commands go through the gate); no committed assertion observes the quiet records directly (AfterInstallTest in tier 2 is the observer); a root fix is `Production.IsItemRunning` (deferred, not granted).
