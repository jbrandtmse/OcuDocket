# Epic 16 Context: Settings, and shippable stock as the eighth KPI

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Sam sees every setting that changes a figure beside the figures it affects, changes the minimum days at any time with no question and a decision-log entry, and sees shippable stock under the current minimum days as the eighth warehouse KPI. This lets Sam move the shipping rule back and forth (21 to 14 and back), with the KPI tile, the pack-first list and the log following each change. The KPI and its cube, the `Settings` API area with the minimum-days command, the Settings screen and the four-value domain for the stored minimum days are built. The remaining story is a fix-forward found when Epic 16 was integrated forward: on the tree merged with the feature branch (which holds Epic 15's pack-first list), the full tier 2 failed one `OcuDocket.Test.Ops.AfterInstallTest` method, deterministically, twice on one stack, while tier 3 passed. Epic 16 cannot merge until the full tier 2 is green on that tree.

## Stories

- Story 16.1: Add shippable stock under the current minimum days as the eighth KPI (done)
- Story 16.2: Serve the settings and change the minimum days with one command (done)
- Story 16.3: Show the settings and change the minimum days on Sam's screen (done)
- Story 16.4: Refuse any minimum days other than 21, 14, 7 and 0 (done)
- Story 16.5: Keep the full tier 2 green on the tree merged with Epic 15 (next)

## Requirements & Constraints

- **Full tier 2 green on the merged tree.** On the tree merged with the feature branch (Epics 1-11, 13, 14, 15 and 20), `ci/tier.sh 2` run in full on one stack, as CI runs it, passes every class and script, `AfterInstallTest` included.
- **Name the cause with evidence.** The spec records which `AfterInstallTest` method fails, and which earlier class left what state behind.
- **Fix where the state is left.** Fix the test that leaves state behind, Epic 16's own tests and fixtures first. A product class changes only if the cause is a product defect, and the spec then says so.
- **Order-independent proof.** Each class the fix changes passes alone on a fresh stack, both forward and reversed with `AfterInstallTest`.
- **Earlier behavior holds.** The minimum days stores only 21, 14, 7 and 0 (other values answer 400 `invalid-minimum-days`, changing nothing); a reset restores every setting to its install value (21 days); shippable stock is 53,123 units at 21 days and 70,248 at 14. Expected figures live only in `expected/`; tests read them, never restate them.

## Technical Decisions

- **State begins at install and returns by restore.** Nothing is loaded, created or set on an instance after its capture except through `ci/stack.sh reload`. A test file that needs a clean state starts from a restore; a test that changes state puts it back before the next class runs.
- **Tiers and stacks.** Tier 2 is every `OcuDocket.Test.*Test` outside `OcuDocket.Test.Tier3.` plus every `ci/tier2/*.test.sh`, run through `ci/tier.sh 2`, which starts and takes down its own stack. Tests start instances only through `ci/stack.sh` (never a dev slot or port 52773; at most 4 stacks). A tier 2 test applies a plan through the executor directly.
- **One command at a time.** Every state change is an `OcuDocket.Flow.Command` sent to `OcuDocket Changes`; a recompute can queue a reconcile that withdraws or raises a decision and moves the state version again shortly after.
- **Known leftover pattern in this epic.** Earlier full runs showed `AfterInstallTest` failing after an Epic 16 class left the product's analysis running on a real shipping-rule decision (the clear-decision helper in `ShippingRuleCase` gave up silently; it now returns a `%Status`, DW-505). A recompute's queued reconcile withdrawing Epic 13's real decision also moved the state version a second time (DW-506). An earlier local red on the Epic 15 tree passed in hosted CI and was judged load-dependent; this one repeated on one stack, so treat it as real.

## Cross-Story Dependencies

- **Within the epic.** Story 16.5 touches tests and fixtures of Stories 16.1 to 16.4 (for example `MinimumDaysTest`, `ShippingRuleCase`, `MinimumDaysFlowTest`); it changes no screen file and no contract.
- **Other epics.** The merged tree carries Epic 13's shipping-rule decision and Epic 15's pack-first list, whose figures follow the minimum days; `AfterInstallTest` (Epics 1, 3 and 7) checks the production's restarts after install. Epic 17's decision log views show the settings-change entry.
