# Epic 12 Context: The "stop buying" decision

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Epic 12 delivers the first real decision kind of build step 2a. Ten parts are already covered, yet 172 purchase order lines for them can still be stopped. Sam cancels them (recommended), defers them past the horizon (cautious) or keeps everything, and sees the value on order for covered parts fall from $415,894.50 to $72,437.00. The product work is done. The Flow, executor and press paths are safe in their worst cases (12.0, 12.4, 12.5). The decision is raised (12.1) and applied all or nothing (12.2). The inherited tier 2 red is fixed (12.6), and the step 2a recompute sets aside a part with two unit prices (12.7). One story is left, the burn-down (12.8). It gives each test helper that was copied between classes a single home, and it makes a not-listed failure say why in the CI log. "Stop buying" is the first item the guide and the demo script open, and Epic 12 must merge on a green tier 2.

## Stories

- Story 12.0: Epics 10, 11 and 20 deferred cleanup (done)
- Story 12.1: Raise "stop buying" with its covered parts, options and notes (done)
- Story 12.2: Cancel or defer the lines that can still be stopped (done)
- Story 12.4: Press record lengths and the failure branches of Approve and Confirm (done)
- Story 12.5: Fix the hosted tier 2 red: the executor's 172-row run inside its 5 s budget (done)
- Story 12.6: Fix forward the integrated tier 2 red: Epic 13's ShippingRulePlanTest on Epic 12's Approve (done)
- Story 12.7: Keep the step 2a recompute going when a part has two unit prices (done)
- Story 12.8: Epic 12 burn-down

Story 12.3 has moved to Epic 17, after Story 17.3 (owner answer U-155). It is not Epic 12 work.

## Requirements & Constraints

- **Burn-down scope (12.8).** Close these ledger entries:
  - **DW-509.** `PackFirstListTest.QuietReal` and `StopBuyingPlanTest.QuietOther` each copy the withdrawn-record shell of `CandidateKpiFixture.QuietKinds`: the record shell, the detail JSON, and the delete followed by a create. Replace the copies with one fixture method that quiets a real kind by uid and kind.
  - **DW-518.** `StopBuyingPlanTest` copies `Press`, `Approve` and `PlanOf` from `ShippingRulePlanTest`. In the copy, `PlanOf` takes the kind. Replace both with one shared helper.
  - **DW-481.** When a recorded storm warning is not listed, `IssueKpiFixture.NotListed` must print the record's cause, the issue's status and the latest analysis, so that a red hosted run can be diagnosed from its log.
- **Extend, don't copy.** Each copied helper ends up in exactly one place: a new test class of this epic, used by every class that copied it.
- **Keep the tests as they are.** Every class keeps its number of `Test` methods and all of its assertions. Do not weaken any assertion that belongs to another epic.
- **Tier 2 stays green in any order.** When a class ends, passed or failed, it leaves these as it found them: `^OcuDocket.Config`, `^OcuDocket.State`, `^OcuDocket.Test`, the dataset setting, and the analysis item's process instances. Each touched class passes on a fresh stack, run forward and reversed with its neighbors. The story ends with `bash ci/tier.sh 2` at 0 failed methods and every script at rc=0.
- **Stacks and CI.** Tests run only on throwaway stacks from `ci/stack.sh`, one at a time, and each stack is torn down before the stage returns. Never use a dev slot. No story pushes a `ci-check/` branch.

## Technical Decisions

- **Name of the new helper class.** Tier 2 runs every class named `OcuDocket.Test.*Test` outside `OcuDocket.Test.Tier3`. Give a helper class a name that does not end in `Test` (for example `...Fixture` or `...Case`). Only methods whose names start with `Test` run.
- **Files Epic 16 also edits: do not change them.** Epic 16 is open and edits the same tests. Its branch changes `ShippingRuleCase`, `ShippingRuleTest`, `ApproveTest`, `RecomputeTest`, `CandidateKpiFixture`, `KpiReaderTest` and `PackFirstListTest`, among others. Because `ShippingRuleCase` is an Epic 16 file, the ledger's suggested home for DW-518 is out of bounds, and the new class replaces it.
- **Open point: `PackFirstListTest` is contended.** Epic 16's Story 16.5 rewrote the clean-up in `PackFirstListTest` to use `ShippingRuleCase.ClearRaised`/`ClearKpi`. DW-509 still names `QuietReal` in that file. The plan must say how it removes that copy without editing an Epic 16 file, or raise the conflict for a ruling. Report every edit outside the footprint.
- **Quieting real kinds.** Every step 2a recompute raises the real `stop-buying__all` beside the other kinds. Suppose a class triggers one and then deletes the record while the decision's analysis is still waiting on workflow. That analysis is left uncompleted, `Production.IsItemRunning` counts it as a job, and `AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted` goes red (DW-507, escalated, not granted). To prevent this, a class writes a withdrawn record for each real kind it does not assert on. Never quiet a kind in a class that asserts on it (`StopBuyingListTest`). `QuietStopBuyingTest` pins the quiet record.
- **Test seams that drive Approve.** `Action.AwaitAction` is an instance `Method`, so a test command that overrides it must use that signature. `PressOf` matches only by the command's `PressId`. A test's Approve must therefore send the id that `Press` returned. Without that id, the Approve is refused with `not-open`.
- **Clock.** No test may time a deadline or a bound with whole-second readings. Use `OcuDocket.Core.Clock.Ticks()`, and `ci/clock.py check` fails on any other clock read.

## Cross-Story Dependencies

- **12.8 builds on 12.2 and 12.6.** Story 12.6 made the quiet opt-ins and `QuietReal`. Story 12.2 made `StopBuyingPlanTest`, with `QuietOther` and the copied Press/Approve/PlanOf.
- **Other epics.**
  - Epics 13, 14 and 15 have merged. Epic 16 is still open, and once it merges, its helpers may move again.
  - Epic 17 waits for Epic 12, and it now holds Story 12.3's work, including DW-443 and DW-510.
  - Epic 18's route checks need "stop buying" deployed.
- **Escalated or routed elsewhere, out of 12.8's scope:**
  - DW-507, DW-513 and DW-487 are escalated or on the decision sheet.
  - DW-517 is a note routed to Story 24.2.
  - DW-516 reopens only if a story edits its two job files.
