---
title: 'Apply the chosen minimum days, or keep the 3-week rule'
type: 'feature'
created: '2026-12-07'
status: 'done'
baseline_revision: '2dac712b137490406f204a6831551bb2f7ed06c3'
baseline_commit: '2dac712b137490406f204a6831551bb2f7ed06c3'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-13-context.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-13-1-raise-the-shipping-rule-decision-with-what-each-minimum-days.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred:
  - summary: >-
      CLOSED by QA 2026-12-08 (DW-448, veto U-138): the check reads every loaded plug-in owner's expected file and has a test-only stand-in for its loaded branch. Was: the pack-first / eighth-KPI check finds its owners by two guessed ids (pack-first-list, eighth-kpi), so its loaded branch cannot fail until Epics 15 and 16 name their owners.
    evidence: |-
      Neither id exists in this tree, so only the not-loaded branch runs (asserted, as the AC requires); the loaded branch only checks the file exists and compares no 14-day name. Epics 15 and 16 have not merged.
    location: >-
      src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls TestWherePackFirstOrTheEighthKpiIsLoadedTheirExpectedFilesAreRead
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** The `shipping-rule` decision (Story 13.1) cannot be acted on. It has no `plan`, so approving a lower minimum days changes nothing. Approving keep has no answer sentence. Nothing pins that a settled decision stays settled when the minimum days goes back to 21.

**Approach:** Add `plan(tables, context, candidate, option)` to `python/ocudocket/kinds/shipping_rule.py`.
- A relax option returns ONE `set` row on the `OcuSetting` record `minimum-days`, holding the option's value as text. Epic 10's executor applies it like any plan.
- Keep returns no rows.
- Add the keep answer sentence (`shipping-rule.option.keep-21.result`) to the catalog.
- Pin with tests at tiers 1, 2 and 3:
  - the forced-failure put-back;
  - the context reload before the recompute;
  - shippable stock 53,123 → 70,248;
  - the keep answer;
  - settled stays settled until a reset.

## Boundaries & Constraints

**Always:**
- **The plan.**
  - `relax-<M>` returns `{"operations": [{"op": "set", "object": "OcuSetting", "uid": "minimum-days", "values": {"settingValue": "<M>"}}], "logRecord": None}`.
  - `keep-21` returns `{"operations": [], "logRecord": None}`.
  - The value is text: settings are text (AD-3, the Settings convention row).
  - The plan is worked when the command runs and never stored (AD-11). Only the executor applies it.
- **Context and engine.** Every figure comes from `expected/` and the engine. The shippable stock is `stock.shippable.21.units` and `stock.shippable.14.units` in `expected/supplied/2026-12-11/step-1-engine.json`. Tests copy no figure.
- **Reuse, never a second mechanism.**
  - The failure seam is the executor fixture `OcuDocket.Test.Flow.ExecutorFixture`.
  - The Approve seam is the test command pattern of `ApproveTest` (`XData CommandSource`).
  - Setting the minimum days back is `ShippingRuleTest.SetMinimum`, a test-only data API write (the Settings route is not built and is contended).
  - Settled-until-reset follows `ci/tier3/settled-reset.test.sh`.
  - The answer is `Shape.ResultSentence` plus `Lists.Remaining`. The screen's "Recorded." lead is `press.notice.recorded`.
- **Product facts.**
  - Read back every write to a product object.
  - Delete an issue's analyses before or with the issue.
  - Any issue comment is 512 characters or fewer.
  - Tier 2 and tier 3 run on ONE throwaway stack at a time, started with `ci/stack.sh` and torn down by the same session. Never slot B.

**Granted exception (orchestrator ruling 2026-12-08, Q1 option (b)):** in `src/OcuDocket/Flow/Approve.cls` ONLY: after the plan runs and before `RecomputeAfter(context)` (between L84 and L90), call `context.Reload()`; on failure log it with the existing `$$$LOGERROR` style and still run `RecomputeAfter` (which queues the reconcile), so that the recompute and `Figures(context, .after)` read the new minimum days. Pinned by `ShippingRulePlanTest.TestApprovingRelax14ReloadsTheContextBeforeItsRecompute`. `Flow/Action.cls` (held by Epic 12) and `Flow/Confirm.cls` stay untouched; no other Flow edit.
**Veto ruling U-138 (orchestrator, 2026-12-08, Q2):** the pack-first list (Epic 15) and the eighth KPI (Epic 16) state their 14-day values in their OWN `expected/` files under names that carry the minimum days (like `stock.shippable.14.units`). This story checks only the LOADED plug-ins, reading their owners from `expected/`, and pins the not-loaded branch with a test.

**Never:**
- Edit a contended path. This includes `src/OcuDocket/Flow/**` (see Blocking condition), `contract/**`, any existing `python/ocudocket/engine/**` module, `python/ocudocket/{plugins,items,candidates,plain,marks}.py`, `CandidateKpiDeclaration.cls`, `MinimumDaysSetting.cls`, `Api/Settings*`, `web/src/**/settings/**`, `Store/**`, and another epic's kind or job.
- Add an engine function, a second executor, a second failure seam, or a second answer builder.
- Add new public text beyond the quoted keep sentence and the README part's sentences.
- Store a plan.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Relax plan | Friday candidate, option `relax-14` / `relax-7` / `relax-0` | One set row on `OcuSetting` `minimum-days`, with `settingValue` "14" / "7" / "0" and `logRecord` None. `items.check_plan` accepts it. `plugins.plan` returns it | none |
| Keep plan | option `keep-21` | `{"operations": [], "logRecord": None}` | none |
| Unknown option | option `relax-3` | none | `plugins.plan` refuses it before the module (an option id not in the detail) |
| Forced failure (tier 2) | Plan rows applied through `ExecutorFixture.Apply`, a call failed partway (`^OcuDocket.Test("executor","fail",n)`) | Result failed; the put-back runs; `Context.ReadSettings` gives minimum-days "21" | the executor's own put-back |
| Approve relax-14 (tier 2/3) | Fresh list, decision open and listed, minimum days 21, amount shown = the served amount | Outcome applied. The recompute of the same command sees minimum-days "14". The engine's shippable stock for that context is `stock.shippable.14.units` (was `.21.units`). The setting reads "14" and stays "14" after a later recompute | none |
| Approve keep | Fresh list, `keep-21`, amount null | Outcome applied; nothing changes (the setting stays "21"). The answer `sentence` is "You kept the 3-week rule. Nothing was changed." and `remaining` is the decisions-left sentence. The screen leads with "Recorded." | none |
| Settled stays (tier 3) | Settled with 14, then the minimum days set back to "21" (test data API write) and a Recompute + Reconcile | `shipping-rule__all` stays settled: no new record, no new issue | none |
| Reset | `stack.sh restore` after the above | The decision is open and listed again. The minimum days is "21". Its money at risk is `supply.saves.0.value` (±1, ROUNDED) | none |
| Pack-first / eighth KPI | Neither loaded (this tree) | The check finds no such owner among the loaded plug-ins and compares nothing ("not loaded" branch, asserted) | none |

</intent-contract>

## Code Map

- `python/ocudocket/plugins.py` -- READ ONLY.
  - L10, L100-101: `plan(tables, context, candidate, option)` is optional.
  - L219: `acts = hasattr(module, "plan")`.
  - L251-270: `plugins.plan` checks the option id against the detail before calling the module.
- `python/ocudocket/items.py` -- READ ONLY. The plan shape is L40-44. `check_plan` is L484-532: op set/create/delete, non-empty object and uid, `values` of str/int/bool/None, no float.
- `python/ocudocket/kinds/shipping_rule.py` -- the kind.
  - `SETTING = "minimum-days"` (L38) and `LOWER` (L42).
  - `_options` (L123-160): option ids `keep-21` and `relax-<M>`.
  - `plan` goes between `detect` (L164) and `figures` (L217).
  - The module doc's line "plan is not defined here yet" (L26) is replaced.
- `python/ocudocket_io/recompute.py` -- READ ONLY. `plan(...)` (L71) is the bridge call that Approve makes. `run(...)` (L36) shows how the instance tables are read.
- `src/OcuDocket/Flow/Changes.cls` L52-53 -- READ ONLY. The context is loaded ONCE, before `request.Run(context, ...)`.
- `src/OcuDocket/Flow/Approve.cls` -- GRANTED for ONE edit (orchestrator 2026-12-08, Q1 (b)); otherwise read only.
  - `Recheck` L124-128 asks the plan with that context.
  - L81 runs `Execute`; L85-89 set `changed`, log, `RecordSettled`, `AwaitAction`.
  - L90 runs `RecomputeAfter(context)` with the same object. The reload goes on the line before it (after L89).
  - L93 runs `Figures(context, .after)` (it then reads the reloaded context too).
  - L88 and L97 are the existing `$$$LOGERROR("The ... of " _ uid _ ...: " _ $System.Status.GetErrorText(...))` style the reload's failure line copies.
  - L75: the effect of a leave-as-is option is `log.effect.nothing-changed`.
- `src/OcuDocket/Flow/Action.cls` L158 (`AwaitAction`, a ClassMethod, overridable in a test command) and L175-189 -- READ ONLY (Epic 12 holds it). `RecomputeAfter` → `Recompute` → `Flow.Recompute.Apply(context)` (`Recompute.cls:31-35`, `Arguments` L51-55, which pushes `context.Plain()`). A failed recompute still queues the reconcile.
- `src/OcuDocket/Flow/Confirm.cls` L83 -- READ ONLY, untouched (same `RecomputeAfter(context)`, no reload; out of scope by the ruling).
- `src/OcuDocket/Test/Core/ContextTest.cls` L89-102 -- the way to make `Reload()` fail: set `^OcuDocket.Config("dataset")` to an unknown dataset (the manifest cannot be read); the fields stay as they were.
- `src/OcuDocket/Test/Flow/ApproveTest.cls` L512-531 -- how a "the reconcile is still queued" assertion is made (`ChangesTest.LastHeader()` / `SentSince(base, "OcuDocket.Flow.Reconcile")`). ApproveTest is also the regression class for the Approve edit.
- `src/OcuDocket/Core/Context.cls` -- READ ONLY.
  - `Load` (L27-35) calls `Reload` once.
  - `Reload` (L53-76) re-reads `SC_Data.OcuSetting`. Its doc: "A command that writes a setting calls it before it continues".
  - `Plain` (L80-84) returns the stored `Settings` and reads nothing.
  - `ReadSettings` (L87-97).
  - No class under `src/OcuDocket/Flow/` calls `Reload()`.
- `src/OcuDocket/Flow/Executor.cls` -- READ ONLY.
  - `CheckRow` L87-126 (object regex L95, existence GET L131-142).
  - `WriteRow` L175-206 (before-state, journal, PATCH through `DataApi.Update`).
  - `PutBack` L253-276.
  - `OcuSetting`'s data API path is `ocusettings`. The field is `settingValue` (String).
- `src/OcuDocket/Test/Flow/ExecutorFixture.cls` -- the failure seam.
  - `"fail",n` fails call n unsent.
  - `"throw",n` throws.
  - Calls are logged at `^OcuDocket.Test("executor","calls",n)`.
  - Calls are counted across the apply and the put-back.
- `src/OcuDocket/Test/Flow/ExecutorTest.cls` -- the pattern for applying a plan directly. `Apply(class, plan, .result, .cause)` is L151-154. The `Kill ^OcuDocket.Test("executor")` hooks are L46-59. The example is L319-342.
- `src/OcuDocket/Test/Flow/ApproveTest.cls` L30-90 -- the pattern for a test-only Approve command.
  - `XData CommandSource` has `Parameter Executor = ExecutorFixture`. Its `Recompute` override records what was true when the recompute ran.
  - It is compiled through `OcuDocket.Test.Core.ClassFixture`, followed by `RestartItem` on the change item.
  - The keep answer is asserted at L313.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` -- the worked kind with a plan.
  - Its `plan` is L406-420. `keep` returns `{"operations": [], "logRecord": None}`.
  - Its `.result` keys are L78-93.
  - It plants Python files at test time (`Plant`/`Unplant` L715-743 through `Test.Rules.BridgeTest.WriteFile`).
- `src/OcuDocket/Flow/Shape.cls` L363-395 (`ResultSentence`, which uses `.result` when `Renderer.Has` finds it, else `.name`) -- READ ONLY.
- `src/OcuDocket/Flow/Lists.cls` L160-170 (`Remaining`: `decisions.left.*`) and `Api/Decisions.cls` L129-139 (`RemainingOf` → the answer's `remaining`) -- READ ONLY.
- `web/src/app/decisions/approve-press.ts` L131 -- READ ONLY. The lead is `recorded` for a leave-as-is option: `press.notice.recorded` = "Recorded." (`Text/Press.cls:19`). It is drawn by `approve-notice.component.html` L3-10, and the web spec already covers it (`decision-detail.spec.ts` `answer('recorded')`).
- `src/OcuDocket/Text/ShippingRule.cls` -- the kind's catalog. L7 says "Story 13.2 adds the answer sentences of the options". The keys are L35-52.
- `src/OcuDocket/Test/Api/ShippingRuleTest.cls` -- the tier 2 class, extended (Rule 2).
  - It extends `ListsCase`.
  - `SetMinimum(value, .was)` (L72-86) writes through the data API and reads back.
  - `Raise()` (L127-137) does a load, `Recompute.Apply` and `CandidateWriter.Records`.
  - `OnBeforeOneTest` sets steps `0 1 2a` and minimum 21.
- `src/OcuDocket/Test/Flow/RecomputeTest.cls` L606-661 -- the pattern for "a settled record is never written" (it sets the state through `DataApi.Update`).
- `ci/tier3/settled-reset.test.sh` -- the pattern for an own stack with `release/steps` `0 1 2a` (L83-95).
  - Helpers: `get`, `post`, `validate`, `snapshot`, `await_states`, `gate Recompute|Reconcile` (L236-240).
  - The restore is `stack.sh restore` (L390). The status poll is L392-399.
- `ci/tier3/approve.test.sh` -- the press over HTTP: `POST /v1/decisions/<uid>/approve` with `{"optionId","amountShown"}`, as sam with the header `X-OcuDocket-Channel: screen`. The answer is validated with `ci/contract.py validate contract/decisions.json approveDecision 200`.
- `ci/tier.sh` L97-100 -- tier scripts are the glob `ci/tier3/*.test.sh`. A new script needs no other edit.
- `.github/workflows/ci.yml` L94-127 -- job `tier3`, `timeout-minutes: 101`, with the DW-121 budget comments.
- `OcuDocket.Rules.Bridge.Plugins(.list)` (`Bridge.cls:44`), `ocudocket_io.expected:owners` (`expected.py:144`) and `:read` (L78) -- the loaded owners and their files (the pattern is `Ops/Figures.cls` `CheckFigures` L43-58).
- `python/tests/test_shipping_rule.py` L81, L83 -- these assert `acts` is false and that there is no `plan`. Both flip. `python/tests/test_shipping_rule_catalog.py` L57 (`keys_of`), L102-103 and L112 -- add `result` to the option parts.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Flow/Approve.cls` -- the ONE granted edit, on the line before `Do ..RecomputeAfter(context)` (L90), nothing else in the file:
  - `Set reload = context.Reload()`;
  - `If $$$ISERR(reload) $$$LOGERROR("The context could not be reloaded after the Approve of " _ uid _ ": " _ $System.Status.GetErrorText(reload))`;
  - `RecomputeAfter(context)` runs either way (so the reconcile is still queued). In the class doc's step 5 (L24-29), change "recomputes once" to "reloads the context (Context.Reload, AD-3: a reload that fails is logged and the recompute still runs), recomputes once". Rationale: AD-3 "a command that writes a setting reloads the context before it recomputes"; `Figures(context, .after)` then reads it too.
- `python/ocudocket/kinds/shipping_rule.py` -- add `plan`.
  - For `relax-<M>` (M in `LOWER`), one set row on object `"OcuSetting"`, uid `SETTING`, with `{"settingValue": str(M)}`.
  - For `keep-<default>`, no rows.
  - Any other id raises `ValueError` naming it (defense; `plugins.plan` refuses first).
  - Replace the module doc's "plan is not defined here yet" with the plan rule.
- `src/OcuDocket/Text/ShippingRule.cls` -- add `"shipping-rule.option.keep-21.result": "You kept the 3-week rule. Nothing was changed."` (quoted from UX EXPERIENCE L679 and UX-DR91, without the screen's lead and the remaining sentence). Relax options get no `.result` (Decided in-stage 2). Update the class doc (L7).
- `python/tests/test_shipping_rule.py` -- flip L81 and L83: `acts` is true and `plan` exists.
- `python/tests/test_shipping_rule_catalog.py` -- `keys_of` and the placeholder test take `result`. Add a case: the keep result renders the quoted sentence, holds no placeholder, and is ≤ the measured 46 characters.
- `python/tests/test_shipping_rule_plan.py` -- NEW, tier 1, supplied dataset, Friday. It covers:
  - matrix rows Relax plan, Keep plan and Unknown option, through `plugins.plan` with the scan listing the kind and through `items.check_plan`;
  - each value is text and never an int;
  - the row's object and uid equal the setting the context is read from (`SETTING`);
  - with a context whose minimum-days is the plan row's value for `relax-14`, `stock.shippable_stock` gives `stock.shippable.14.units`, and with the default "21" `stock.shippable.21.units`. Both are read from `expected/` through `expected.read`, and no figure is copied.
- `src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls` -- NEW, tier 2. It loads the kind as `ShippingRuleTest` does and restores everything it changed. Methods:
  - `TestTheRelaxPlanIsOneSetRowThatTheExecutorAccepts`: `ocudocket_io.recompute:plan` on the instance gives one row whose object is `OcuSettingObject.#ObjectName` and whose uid is `MinimumDaysSetting.#Key`. The executor applies it, and `Context.ReadSettings` reads "14". The test puts 21 back and reads it back.
  - `TestAForcedFailurePartwayPutsTheMinimumDaysBackTo21`: the kind's plan plus a second set row (the `large-amount` setting at its own current value). `ExecutorFixture` fails call 2. The result is failed, the call log shows the put-back of call 1, and minimum-days reads "21". A second case fails call 1 (the single-row plan): it is never sent and still reads "21".
  - `TestApprovingRelax14ReloadsTheContextBeforeItsRecompute`: a test-only Approve command compiled from an `XData CommandSource` (ApproveTest's pattern) whose `Recompute` override records `context.Plain().settings."minimum-days"`. It also records the engine's shippable units for that context, through a test-only Python probe planted the way `CandidateKpiFixture.Plant` plants (a function that reads the tables as `recompute:run` does and returns `stock.shippable_stock(..., int(minimum-days))["units"]`). Approve `relax-14` with its amount. Asserts:
    - the record is settled;
    - the recorded minimum-days is "14";
    - the recorded units equal `stock.shippable.14.units`, and before the press `.21.units` (via `expected:read`).
  - `TestAReloadThatFailsIsLoggedAndTheRecomputeAndReconcileStillRun`: the same test command also overrides the ClassMethod `AwaitAction` (it runs just before the reload) to set `^OcuDocket.Config("dataset")` to an unknown dataset when `^OcuDocket.Test("shipping-rule","reloadFail")` is set (ContextTest's way to fail `Reload`), then `##super`. The `Recompute` override puts the saved dataset config back FIRST (so the recompute and the queued reconcile run on a valid config), then records. Approve `relax-14`. Asserts: outcome `applied|1`; the `Recompute` override still ran and recorded minimum-days "21" (the failed reload left the context as it was); a reconcile was sent (`ChangesTest.SentSince`, ApproveTest L524's assertion); the setting reads "14". `OnAfterOneTest` also restores the dataset config, and the test puts 21 back, read back.
  - `TestTheKeepAnswerIsTheQuotedSentenceAndNothingChanges`: Approve `keep-21` (amount null). The press record's sentence equals the rendered `.result`. The setting still reads "21". The plan held no row (no journal run).
  - `TestWherePackFirstOrTheEighthKpiIsLoadedTheirExpectedFilesAreRead`: the loaded owners come from `Bridge.Plugins` and `expected:owners`. Today neither `pack-first-list` nor an eighth-KPI owner is found, so the test asserts the not-loaded branch (nothing compared). The loaded branch reads `<owner>.json` through `expected:read` and compares that owner's minimum-days-carrying 14-day names (veto ruling U-138).
- `src/OcuDocket/Test/Api/ShippingRuleTest.cls` -- add `TestASettledDecisionIsNotRaisedAgainWhenTheMinimumDaysIsBackAt21`:
  1. Raise the decision.
  2. Set it settled (DataApi, the `RecomputeTest` L627 pattern), set 14, then set 21 with `SetMinimum`.
  3. `Raise` again.
  4. Assert the record is still settled, its `detail` is unchanged, and there is exactly one record for the kind.
  5. Restore.
- `ci/tier3/shipping-rule.test.sh` -- NEW, tier 3. It runs on its own stack with `release/steps` `0 1 2a`, following settled-reset's own-stack pattern. Locally it must run with ONE stack and only `OCD_TIER_ROOT` set; it must not need the tier stack (read `ci/stack.sh` for `up --from`). It is taken down by its trap. Steps, all over HTTP as sam (screen channel), each answer validated against the contract:
  1. The decision is open and listed after install.
  2. The minimum days (session read) is "21". The engine units for the loaded context are `stock.shippable.21.units` (the probe).
  3. Approve `relax-14` with the served amount: 200 `applied`. The setting reads "14". The units are `.14.units`.
  4. Recompute + Reconcile through the gate: still "14", still settled.
  5. `SetMinimum(21)` in a session, then Recompute + Reconcile: the record is still settled, the kind has one record, and the product holds no new issue (snapshot before and after).
  6. `stack.sh restore`, then the status poll: the decision is open and listed. The minimum days is "21". `moneyAtRisk.value` is within 1 of `supply.saves.0.value`.
  7. Approve `keep-21` (amount null): 200 `applied`, `sentence` = the rendered `.result`, `remaining` non-empty and equal to `GET /v1/decisions`' count sentence. The setting is "21".
  8. Print `shipping_rule_seconds=` and `shipping_rule_fails=`.
- `.github/workflows/ci.yml` -- raise `tier3` `timeout-minutes` (101) by twice the measured local seconds of the new script, rounded up to whole minutes, with a comment in the file's DW-121 style that states the measurement.
- `docs/readme/55-shipping-rule.md` -- add a short paragraph:
  - approving a lower minimum days changes the setting for every figure;
  - shippable stock goes from `<!-- expected: supplied/2026-12-11/step-1-engine/stock.shippable.21.units -->` 53,123 to `<!-- expected: supplied/2026-12-11/step-1-engine/stock.shippable.14.units -->` 70,248 units;
  - keeping changes nothing;
  - a settled decision stays until a reset;
  - Settings is the way back.
  `ci/readme.py check` must pass.

**Acceptance Criteria:**
- Given a lower option, when `plan` runs, then it returns one set row on the `OcuSetting` record `minimum-days` with the option's value, and the executor applies it like any other plan (tier 1 `test_shipping_rule_plan`; tier 2 `TestTheRelaxPlanIsOneSetRowThatTheExecutorAccepts`).
- Given a tier 2 test that forces the set to fail partway, when the executor puts it back, then the minimum days reads back as 21 (`TestAForcedFailurePartwayPutsTheMinimumDaysBackTo21`).
- Given a fresh list, when the 14-day option is approved with its amount, then:
  - the same command reloads its context before its recompute, so that recompute sees minimum days 14 (tier 2 `TestApprovingRelax14ReloadsTheContextBeforeItsRecompute`; the granted `Flow/Approve.cls` edit);
  - the setting is 14 and stays 14 after a later recompute (tier 3 steps 3-4);
  - the rules core's shippable stock goes from `stock.shippable.21.units` to `.14.units` (53,123 → 70,248, from `expected/`; tier 2 and tier 3).
  - Consumer: `Flow.Approve` through `POST /v1/decisions/shipping-rule__all/approve`.
- Given an Approve whose context reload fails after the plan is applied, when the command continues, then the failure is logged, the outcome stays applied, and the recompute still runs and the reconcile is still queued (tier 2 `TestAReloadThatFailsIsLoggedAndTheRecomputeAndReconcileStillRun`).
- Given the existing Approve tests, when they run after the edit, then all pass unchanged (tier 2 `OcuDocket.Test.Flow.ApproveTest`, regression).
- Given the pack-first list or the eighth KPI is not loaded, when the check runs, then it compares nothing for them (the not-loaded branch, asserted). Where one is loaded, it reads that owner's `expected/` file only.
- Given the keep option, when it is approved, then nothing changes, and the answer serves the sentence "You kept the 3-week rule. Nothing was changed." with the remaining-decisions sentence. The screen leads with "Recorded." (tier 3 step 7; tier 2 keep method).
- Given the decision was settled with 14 days, when the minimum days is set back to 21 (a test data API write) and its condition holds again, then it does not come back before a reset: no new record and no new issue. A reset brings it back open with its fresh figures (tier 2 `ShippingRuleTest` method; tier 3 steps 5-6).

- [x] [Smoke] Epic 10's tier 3 `ci/tier3/approve.test.sh` (check 4: the follower decision's and job's figures move by 1000.00 after the Approve) and `OcuDocket.Test.Tier3.Flow.ApproveFlowTest` (`TestAnApproveThatEndsTwoDecisionsWithdrawsBothAndLeavesNothingInTheProduct`: decisions 2 and 3 withdrawn by the Approve's recompute, 10 assertions) PASS at feature `28e13636` and FAIL from Story 13.1 on (`08508117` and this story's tree alike: the same 10 failures; the Approve.cls reload is not the cause). Cause (lead, tier 1 reproduction): `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` switches steps `0 1 2a`, so the shipping-rule kind's `detect` runs in every recompute of those tests; the fixture's planted purchase order lines (`MakeRows` / the job's lines: quantity 5, value 40) give their product (the first `SC_Data.Product` uid) a second unit price, so `stock.unit_prices` raises ValueError ("the part ... has two prices") and the plug-in scan stops the whole recompute. Fix the FIXTURE's planted lines so they keep the dataset's one-price-per-part invariant (each planted line's value = its quantity times the product's existing price read from the data, or another way that keeps every assertion of Epic 10's tests true), without weakening what those tests assert. Do NOT swallow the engine's error in the kind (the plug-in contract wants a breach to stop the scan), and do NOT edit `python/ocudocket/engine/**`. Lines the fixture breaks on purpose (`zz-break`, quantity "not-a-number") stay as they are: check that the tests using them still pass with step 2a on. Run on ONE throwaway stack, one class per call: every tier 2 and tier 3 class that uses `CandidateKpiFixture` (grep for it; e.g. ApproveTest, ConfirmTest, CandidateKpiTest, ListsRowsTest, ShapeTest, DecisionLogTest, DecisionsAreaTest, CandidateDeclarationsTest, ShippingRulePlanTest, and Tier3 ApproveFlowTest, ConfirmFlowTest, DecisionFlowTest, DecisionStopTest, CandidateIssueTest, CandidateReconcileTest, ReconcileTest), then `ci/tier3/approve.test.sh`, `ci/tier3/confirm.test.sh` and `ci/tier3/settled-reset.test.sh` (each with `OCD_TIER_STACK`/`OCD_TIER_URL`/`OCD_TIER_ROOT` set, or through `ci/tier.sh 3` if that is shorter): all green. Record each result in the spec. Footprint extension: `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` (Epic 10's test fixture).

- [x] [CI] `bash ci/tests/package-files.test.sh` FAILS on the epic head (lead's final suite, 2026-12-08): the static check of `.github/workflows/ci.yml` pins the tier3 job's `timeout-minutes` by a rule of named terms (`tier3_cap` 32 + `tier3_storm` 6 + `tier3_decisions` 14 + `tier3_approve` 10 + `tier3_confirm` 8 + `tier3_keepstep` 4 + `tier3_settled` 7 + `tier3_merged` 20 = 101), and three workflow mutants (`tier3 back at 20 minutes`, `back at 29 minutes`, `back at 81 minutes`) edit the exact text `rounded up to 20: 81 + 20 = 101.\n    timeout-minutes: 101\n`. This story raised the job to 108 with a new comment block (`ci/tier3/shipping-rule.test.sh`, twice 205 s rounded up to 7). Update `ci/tests/package-files.test.sh` ONLY: add the term `tier3_shipping = 7` with a comment in the file's style citing Story 13.2's measurement, include it in the rule and its failure message, update the header comment's tier3 sum, and point the three mutants at the new text (`... rounded up to 7: 101 + 7 = 108.\n    timeout-minutes: 108\n`), keeping what each mutant proves (back at 20, below the rule, and without the newest term — 101). Do not change `ci.yml`. Pin it: `bash ci/tests/package-files.test.sh` passes, and each changed mutant still fails its copy of the workflow (the script reports PASS for it); then `bash ci/static-checks.sh` and `bash ci/tests/python-unit.test.sh`.

### Review Findings

Code review cr-1, 2026-12-08: full review, four layers (blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor) over `git diff 08508117` with `_bmad-output/` left out. 40 rows, 21 entries: high 0, medium 6, low 15; 10 rejected.

- [x] [Review][Patch] (med) The tier3 timeout comes from the 141 s run, and its comment says three presses and leaves out the script's own tree build. QA measured 205 s, so the timeout should be 101 + 7 = 108 [.github/workflows/ci.yml:127]
- [x] [Review][Patch] (med) ShippingRulePlanTest teardown has two faults. Unprepare runs only when Ready, so a setup that throws leaves the planted files, and the change item then refuses Python in later classes. It also runs before the base Clean, which kills four `^OcuDocket.State` nodes after they were put back [ShippingRulePlanTest.cls OnAfterAllTests, Unprepare]
- [x] [Review][Patch] (med) The tier 3 script fails under `ci/tier.sh 3 --from DIR`: an assembled tree has no `.git`, so the run ends with "FAIL tree" [ci/tier3/shipping-rule.test.sh:80]
- [x] [Review][Patch] (med) Rule 2: `Calls()` repeats `ExecutorTest.Calls`, and `Row()` and `Record()` repeat ApproveTest's. `Approve()` is kept as it is: ApproveTest's is an instance method on ApproveTest's own command and writes its own test node [ShippingRulePlanTest.cls]
- [x] [Review][Patch] (low) Step 6 accepts a money at risk within 1 of `supply.saves.0.value`. Since U-134 the file holds the engine's own figure, so the check should be exact [ci/tier3/shipping-rule.test.sh:289]
- [x] [Review][Patch] (low) The header says every answer is validated against the contract, but `list-1` and `list-2` were not validated [ci/tier3/shipping-rule.test.sh:280,310]
- [x] [Review][Patch] (low) In `units()`, a failed `Context.Load` writes no RES line, so the error text is lost [ci/tier3/shipping-rule.test.sh:139]
- [x] [Review][Patch] (low) The last keep check prints only the minimum days, not the record, when it fails [ci/tier3/shipping-rule.test.sh:333]
- [x] [Review][Patch] (low) The down check passes when the listing fails, because `stack.sh ls` exits 0 with no header [ci/tier3/shipping-rule.test.sh:336]
- [x] [Review][Patch] (low) The reload-failure test's dataset assertion compares the node with itself, since `Config.Dataset()` reads the same node [ShippingRulePlanTest.cls TestAReloadThatFails...]
- [x] [Review][Patch] (low) Doc comments name ShippingRuleTest where the base class is ShippingRuleCase, and ShippingRuleTest's header says each test sends one recompute [ShippingRulePlanTest.cls; ShippingRuleTest.cls:6]
- [x] [Review][Patch] (low) The keep test says "the plan held no row", but a leave-as-is Approve never asks for a plan [ShippingRulePlanTest.cls TestTheKeepAnswer...]
- [x] [Review][Patch] (low) The tier 2 settled test's `issueUid` assertion cannot see a new issue, because no reconcile is sent after the settle, and it may race the reconcile that Raise queued. Tier 3 step 5 is the pin [ShippingRuleTest.cls TestASettledDecision...]
- [x] [Review][Patch] (low) The tier 1 "refused before the module" test also passes when the module refuses, because `plugins.plan` wraps the module's ValueError [python/tests/test_shipping_rule_plan.py:43]
- [x] [Review][Patch] (low) The README says "so the screen already shows the new value", but nothing in this tree shows it. What the tests pin is the reload [docs/readme/55-shipping-rule.md:34]
- [x] [Review][Patch] (low) The relax answer is compared with the literal "Relax to 14 days" instead of the rendered option name (AD-22) [ShippingRulePlanTest.cls TestApprovingRelax14...]
- [x] [Review][Patch] (low) Rule 19: the Approve regression AC (ApproveTest) has no `mutation:` line [## Verification]
- [x] [Review][Defer] (med, unverified) The loaded-plug-in 14-day check reads only owners that are plug-in ids. An eighth KPI built as a cube and a declaration class would be skipped [ShippingRulePlanTest.cls Fourteen]. Deferred: DW-452, routed to 16.1, which settles it through 16.1's expected owner
- [x] [Review][Defer] (med) U-134 has not reached other stories' planning text: epics.md 9.4, 16.2, 26.3, UX-DR34 and UX-DR106 still quote $31,660.00 and $96,134.00 [epics.md]. Deferred: DW-453, escalated to the orchestrator (other epics' blocks)
- [x] [Review][Defer] (low) `Flow/Confirm.cls` recomputes without a reload [Confirm.cls:83]. Deferred: DW-454, wontfix-theoretical, because no job plan writes a setting (ruling Q1 (b))
- [x] [Review][Defer] (low) The Approve reload was not re-run through `ci/tier3/approve.test.sh` or ApproveFlowTest [Approve.cls:91]. Deferred: DW-455, wontfix-accepted with a reopen_if on the merge CI run

Rejected:
- README "Settings is the way back" (blind, edge): spec-bound. The Tasks require the sentence (from the epic AC), and Settings is Epic 16 in the same release. `36-no-undo.md` speaks of decisions, not the setting.
- `96134` in `test_items.py:260` and `RendererTest.cls:41` (blind, auditor): low. They are format and validation inputs, not a stated saving, and the lead's U-134 edit untied them from `expected/`.
- `Row()` reaches the concatenating `SqlRow` (blind, vgap): false. It adds no new statement; the helper exists and gets literal arguments only (U-130).
- A failed reload recomputes on the old settings (edge): by-design, per ruling Q1 (b), "log it and still run RecomputeAfter".
- A keep after a data write leaves an answer that is no longer true (edge): false. After the install, no product path writes `OcuSetting` without a recompute (AD-10/AD-11), and at a lower value the record is withdrawn, so the press is refused not-open.
- The Press helper dereferences a missing option (edge): low. A test that errors still fails, and the fix would add guards (rejected as Edge 5 before).
- The spec does not list the U-134 files as footprint extensions (auditor): the fix edits the spec. It is reported to the lead.
- A tier 2 relax test with no mutation line of its own, and the "Recorded." lead (vgap): false. Each AC has a recorded mutation, and the lead is covered by the existing `decision-detail.spec.ts`.
- The tier 1 kind check keeps its ROUNDED allowance (vgap): low. `test_engine_supply` pins `ROUNDED_OFF` empty, the kind passes the engine's values straight through, and `expected.check` is shared.

Code review cr-2 (rework re-review, 2026-12-08): full review, four layers (blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor) over `git diff 81b1ac02`, with the cycle log and sprint status left out. 32 rows, 6 entries: high 0, medium 2, low 4; 13 rejected. Checklist: the `[Smoke]` item is fixed. `ci/tier3/approve.test.sh` check 4 and `ApproveFlowTest` (4 of 4) pass, both on the final code.

- [x] [Review][Patch] (med) `ci/tier3/approve.test.sh` and `ci/tier3/confirm.test.sh` leave the minimum days at 14. `Stage` calls the fixture's `Load`, which holds 14. `Unstage` runs from the script's trap in another session and called only `Detach`, never `ReleaseMinimum`. Measured on the pre-patch code: `confirm.test.sh` passed (`confirm_fails=0`) and left minimum-days at 14 with `^OcuDocketCandidateMinimum=21`. Both `Unstage` methods now call `ReleaseMinimum` [ApproveFlowTest.cls Unstage; ConfirmFlowTest.cls Unstage]
- [x] [Review][Patch] (med) Rule 2: `CandidateKpiFixture.WriteMinimum` repeated `ShippingRuleCase.SetMinimum`: the same data API update of `settingValue`, the same read-back and the same error text. `HoldMinimum` and `ReleaseMinimum` now call `ShippingRuleCase.SetMinimum`, and `WriteMinimum` is gone [CandidateKpiFixture.cls]
- [x] [Review][Patch] (low) Rule 19: two mutation lines were stale. The price mutation was observed before the hold existed. The "created line at 5 and 40" mutation was called equivalent for a wrong reason: `stock.unit_prices` reads lines on a canceled order. Measured at tier 1: the created line raises "two prices" at 21 and gives `[]` at 14. Both lines are corrected in place, and they name `ci/tier3/settled-reset.test.sh` steps 3 and 5 as the checks that pin them (inference: not run under the mutation) [## Rework 1, Mutations]
- [x] [Review][Patch] (low) The docs left out the hold. The class doc and the STACK ONLY note did not say the fixture writes minimum-days, and did not name `^OcuDocketCandidateMinimum`. `HeldMinimum` did not say that the `Attach` path holds nothing. The `HoldMinimum` doc named the wrong branch for "no record". The header of `ci/tier2/decisions.test.sh` did not mention the hold or the put-back [CandidateKpiFixture.cls; ci/tier2/decisions.test.sh:5]
- [x] [Review][Patch] (low) The membership assertion of the two changed reconcile tests hard-coded `zz-test-decision`, while the sibling test reads `$Parameter(..#Decision, "Kind")` [CandidateReconcileTest.cls:470,767]
- [x] [Review][Defer] (low) No class or script reads the minimum days back after its last unload, so a caller that skips `ReleaseMinimum` leaves 14 silently (this review found two) [CandidateKpiFixture.cls ReleaseMinimum]. Deferred: DW-475, wontfix-accepted, with a `reopen_if` on a tier stack that reads other than 21 after its last class or script

Rejected (cr-2):
- `PriceOf` hides an SQL error behind 5 and 40 (blind): low. The statement is constant and correct now. The fix adds an error branch, and a fallback still surfaces as "two prices" in settled-reset.
- The Rework 1 "Changes" bullet still calls the note process-private (blind, vgap, auditor): its fix edits the spec under review. The code and the review-patch bullet below it say instance global.
- The triage headline counts of the rework's self-review do not add up (blind, auditor): their fix edits the spec under review.
- Fixture users were not re-run after the hold and put-back patch (blind, auditor): false. On the final code, cr-2 ran every fixture user except DecisionLogTest and the ListsCase family, which do not hold: ApproveTest 17/17, ConfirmTest 19/19, CandidateKpiTest 4/4, ApproveFlowTest 4/4, ConfirmFlowTest 3/3, DecisionFlowTest 5/5, DecisionStopTest 3/3, CandidateIssueTest 1/1, CandidateReconcileTest 17/17, `approve.test.sh` and `confirm.test.sh`. All are green, and the setting reads 21 with no note after each.
- `ci/install-tier/decisions.sh` now runs at 14 and was not re-run (blind, auditor): low. Nothing in it or in `web/browser/decisions-api.spec.ts` reads the shipping-rule decision or the minimum days, its stack is removed, and CI's install-probes job runs it at merge.
- A stale note writes back over a minimum days that was set on purpose (edge): low. It needs a crashed holder and then a deliberate change before the next unload, on a throwaway stack, and the guard adds a branch.
- The `decisions.test.sh` cleanup's put-back failure is silent (edge): low. Its failure needs the data API to fail on a throwaway stack. DW-475 covers the missing read-back.
- `approve.test.sh` check 4 has no mutation line of its own (vgap): Rule 19 asks for one demonstrated mutation per AC. The `[Smoke]` item's is "no hold → ApproveFlowTest red", which the rework measured.
- A held class's recompute withdraws an open real `shipping-rule__all`, and the put-back does not bring it back (auditor): low. Tier stacks run step 0 outside the fixtures, and `ShippingRuleCase.Clean` deletes the record.
- DecisionFlowTest fails after the tier 2 shipping-rule classes on one stack (auditor): it is outside the rework's range and not HIGH, so it is not filed here (cr-rework rule). The Rework 1 block records it.
- The rework edited files beyond the `[Smoke]` item's grant (auditor): false. Rule 11 allows a path that no contended epic owns when it is reported, and the spec lists every one.

Code review cr-3 (rework re-review, 2026-12-08): full review, four layers (blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor) over `git diff 2dac712b`. 9 rows, 4 entries: high 0, medium 0, low 4; 2 rejected. Checklist: the `[CI]` item is fixed. The tier3 rule sums to 108 (32 + 6 + 14 + 10 + 8 + 4 + 7 + 20 + 7) with the named Story 13.2 term `tier3_shipping = 7`, in the condition and the failure message. The three tier3 mutants (back at 20; back at 29, under the rule; back at 101, without the newest term) each edit `rounded up to 7: 101 + 7 = 108.` and report PASS. `ci.yml` is unchanged by the rework, and the header comment says 108 and lists the mutants as 20, 29 or 101.

- [x] [Review][Patch] (low) The new term's comment read its workload list as a description of the stack place, and left out the reconciles and the status poll that the ci.yml tier3 comment counts [ci/tests/package-files.test.sh:459]
- [x] [Review][Patch] (low) The new term's comment line ran to 144 characters, against its neighbors' 133 [ci/tests/package-files.test.sh:460]
- [x] [Review][Patch] (low) Rule 19: the `[CI]` record showed no tier3 mutant going red (its second "mutation" bullet is the passing run), and it sat in the Rework 1 section, not `## Verification`. Observed: dropping `+ tier3_shipping` from the rule's condition turns the workflow case and the "back at 101" mutant red. The line is now in `## Verification`; the block's heading is left as it is, since moving it edits the spec under review [## Verification]
- [x] [Review][Defer] (low) Story 14.1, already on the feature branch (525ba1d2, 62c761e6), raised the tier3 job to 106 (`tier3_expired = 5`, mutants 20, 29, 81 and 101) on the same ci.yml and package-files.test.sh lines this rework edits, so the next merge conflicts there. The merged rule is 113 with both terms, one comment block chained from the other, and the mutants aimed at the merged text [ci.yml:127; ci/tests/package-files.test.sh:459]. Deferred: DW-480, wontfix-accepted, with a reopen_if on the merged tree's package-files.test.sh

Rejected (cr-3):
- The rework-2 triage headline counts do not match its rows (blind): false. 1 low, 1 false and the "4 more rows" make the six bullets.
- The spec still says tier3 101 to 106 in the implement-stage run results and Implementation Notes (blind): low. Those lines record the implement stage as it was, and cr-1's patch entry records 108. They are outside the rework's range, and the fix edits the spec under review.

## Spec Change Log

- 2026-12-08, lead (rework 2, trigger ci): the lead's final full suite found `ci/tests/package-files.test.sh` red (the tier3 timeout raise of this story is not in the test's rule or mutants); one `[CI]` item added; status reopened to in-progress.

- 2026-12-08, lead (rework 1, trigger smoke): the lead smoke found Epic 10's tier 3 Approve checks red since Story 13.1 (the shipping-rule kind meets the test fixture's two-priced planted lines with step 2a on); one `[Smoke]` item added under Tasks & Acceptance; status reopened to in-progress.

- 2026-12-08, lead (re-plan 1): plan round 1 HALTed on an intent gap (no context reload between the executor's write and the recompute). Orchestrator rulings: Q1 (b) grants the one `Flow/Approve.cls` reload; Q2 veto U-138 (loaded plug-ins only; Epics 15/16 name their 14-day figures). Status reset to draft for re-plan on the spec path.

## Review Triage Log

### 2026-12-08 - Review pass (rework 2, ci)
- verdicts: 6 findings - high 0, medium 0, low 1, false 1, maybe-false 0 (4 more rows are low or descriptive and rejected below)
- findings:
  - `[low]` `[patch]` Blind Hunter and Edge Case Hunter: the new run-results line says the static-checks and python-unit results are "below", and nothing below records them - the line was rewritten with both results (static-checks rc=0; python-unit rc=0, 951 tests), run after the edit.
  - `[low]` `[reject]` Blind Hunter: the mutants' fail-without-fix check is not recorded - the Run results and mutation lines record that each mutant reports PASS and that the edit asserts the text occurs once, so a mutant aimed at the wrong text reports red; the verification-gap layer confirmed it.
  - `[low]` `[reject]` Blind Hunter: the mutants hard-code the arithmetic text, so the next added term breaks them again - the [CI] item directs exactly this form, and the next story that adds a term must update the file by design; a derived text would be a new mechanism.
  - `[low]` `[reject]` Blind Hunter: the sum of terms is written out by hand in several places - the file's existing style, which the item says to keep; a single array is a refactor beyond a 15-line maintenance edit.
  - `[false]` `[reject]` verification-gap: no findings; its two notes (mutation lines sit in the Rework section, the 81 mutant retired for 101) match the spec's own practice and the item's wording.
  - `[low]` `[reject]` Intent Alignment Auditor (descriptive): the intent lives at the product surface and this diff at the CI-config surface - the item is a CI maintenance edit by the lead's instruction; no divergence to act on.

### 2026-12-08 - Review pass (rework 1, smoke)
- verdicts: 39 findings - high 0, medium 2, low 5, false 13, maybe-false 0 (low and false: 19 rows rejected below)
- findings:
  - Blind 1 `[false]` `[reject]` the plan reads rows by `uid` not `ID` - the engine's own tables key rows by `ID`, `Quantity`, `Value` and `ProductId` (engine `stock.py` and `deliveries.py` read them so); the tests ran green with the filter in force.
  - Blind 2 `[low]` `[reject]` a null or empty quantity or value in a dataset line raises in the plan - the engine validates every line first and the dataset holds none; theoretical for a test plug-in.
  - Blind 3 `[medium]` `[patch]` a hold that partly succeeds, or a restore that fails, leaves 14 with no note - patched: the note is made before the write and kept when the put-back fails (see Rework 1 block).
  - Blind 4 `[low]` `[reject]` the weakened reconcile tests - the helper `AssertKindErrors` asserts the first failing kind's error, no error for a later one and one warning for each; the same helper pins the sibling tests.
  - Blind 5 `[low]` `[reject]` no test of `PriceOf` - the tests that plant lines are the test of it (ApproveFlowTest red when it falls back, recorded mutation).
  - Blind 6 `[low]` `[reject]` the "(21)" in a comment and a long comment line - cosmetic.
  - Edge 1-2 `[low]` `[reject]` null value, missing `ProductId` and a no-whole-line fall-through in the plan - the dataset's lines are validated and whole; theoretical.
  - Edge 3-4 `[low]` `[reject]` `PriceOf` falls back to 5 and 40 on a SQL error or a zero value - theoretical; the dataset's lines are priced.
  - Edge 5 `[false]` `[reject]` `PriceOf` and the plan may pick different lines - both take a dataset line, and the dataset keeps one price per part, which is the invariant the fix needs.
  - Edge 6-8, 10 `[medium]` `[patch]` partial write, a second load losing the note, a failed load, an unchecked restore - patched with Blind 3 (the note is not killed by a second load, because a held setting is not the default, and is kept when the write back fails).
  - Edge 9 `[low]` `[reject]` a hold that fails returns OK - by design: a stack with no record loads as before; a count assertion shows a missing hold at once.
  - Edge 11, 14 `[low]` `[patch]` the decision kind is not asserted to be in `Failing` - patched: both tests assert it.
  - Edge 12-13 `[low]` `[reject]` an empty `Failing` or a kind id that is a substring of another's error - the declarations are loaded, and the ids differ.
  - Gap 1 `[medium]` `[patch]` the tier 2 decisions script loads the heads in one session and cleans up in another, leaving 14 - patched with the instance global and a `ReleaseMinimum` call in the cleanup, with a mutation observed.
  - Gap 2 `[low]` `[reject]` a failed hold is silent - same as Edge 9.
  - Gap 3 `[low]` `[reject]` the plan's created-line price has no mutation - the 5 and 40 mutation was applied: equivalent (the line is on the canceled order), recorded in the Rework 1 block.
  - Gap 4 `[low]` `[patch]` the first changed reconcile test has no mutation line - patched: mutation applied and recorded.
  - Gap other 1 `[false]` `[reject]` `DecisionFlowTest` after the shipping-rule classes on one stack - pre-existing; tier 3 has its own stack in CI (recorded in the Rework 1 block).
  - Gap other 2 `[low]` `[patch]` `HoldMinimum` re-entrancy - patched with Blind 3.
  - Gap other 3 `[low]` `[reject]` `PriceOf` depends on the dataset - the fixture needs the dataset anyway (`First("Product")`).
  - Intent 1-5 `[false]` `[reject]` the auditor's divergences are descriptive: the hold of 14 and the reconcile test edits are the two further causes the Rework 1 block records, and the pass keeps every assertion of the tests it changed.

### 2026-12-07 - Review pass
- verdicts: 35 findings - high 0, medium 2, low 21, false 12, maybe-false 0
- findings:
  - Blind 1 `[false]` `[reject]` stale Auto Run Result - finalize rewrites it.
  - Blind 2 `[low]` `[reject]` Unprepare restores ^OcuDocket.State wholesale - test-only, runs on a throwaway stack, each class in its own session; not worth more lines.
  - Blind 3 `[false]` `[reject]` Unprepare skipped when WriteFile fails - the failure branch calls Unprepare before it quits.
  - Blind 4 `[low]` `[reject]` tier 3 leaves its scratch folder - same as ci/tier3/settled-reset.test.sh; Rule 22 forbids a computed removal.
  - Blind 5 `[low]` `[reject]` tier 3 hard-codes dataset and as-of - the sibling script does the same.
  - Blind 6 `[low]` `[reject]` fixed sleep 5 before the step 5 snapshot - gates are synchronous; the pause only lets the issue write land; the snapshot also asserts the kind record.
  - Blind 7 `[medium]` `[defer]` pack-first / eighth-KPI check passes on guessed owner ids - deferred (see frontmatter); the spec accepts the not-loaded branch today.
  - Blind 8 `[low]` `[reject]` Approve tested end to end only for relax-14 - relax-7 and relax-0 take the same code path; the plan rows are pinned at tier 1.
  - Blind 9 `[low]` `[patch]` catalog length test circular and reads keep by position - keep now picked by id; the length bound is the AC's measured 46.
  - Blind 10 `[low]` `[patch]` README date style differs - "Friday, December 11, 2026" now.
  - Blind 11 `[low]` `[patch]` OnAfterOneTest doc comment overstated - corrected to name the base class clean.
  - Edge 1 `[low]` `[patch]` tier 3 step 2 compares two empty strings - a guard fails the step when an expected figure cannot be read.
  - Edge 2 `[low]` `[reject]` scratch folder not removed - see Blind 4.
  - Edge 3 `[false]` `[reject]` failed reload leaves a stale context - the ruling says log it and still recompute; by design, pinned by the failed-reload test.
  - Edge 4 `[low]` `[reject]` Unprepare whole-global restore - see Blind 2.
  - Edge 5 `[low]` `[reject]` Press helper dereferences an empty option - a test that errors on a missing option still fails.
  - Edge 6 `[low]` `[reject]` RestoreDataset against the Dataset() default - the install sets the node; a failure would be visible.
  - Edge 7 `[low]` `[reject]` no timeout around stack.sh session - same as the sibling tier 3 scripts; the job timeout bounds it.
  - Edge 8 `[low]` `[patch]` await_state dead helper - removed.
  - Edge 9 `[low]` `[reject]` "Recorded." lead not asserted in tiers 2 and 3 - the web spec decision-detail.spec.ts covers the lead; the API answer carries the sentence.
  - VGap 1 `[medium]` `[defer]` pack-first / eighth-KPI check cannot fail - same entry as Blind 7.
  - VGap 2 `[low]` `[reject]` tier 3 steps 3-6 and the tier 2 relax test have no own mutation - the bar is one demonstrated mutation per AC; each AC has one pinning test with a recorded mutation.
  - VGap 3 `[low]` `[reject]` helper assertion on support.context - the row's object and uid assertions are real; ReadSettings covers the context key at tier 2.
  - VGap 4 `[low]` `[reject]` tier 3 readiness (sleep, dead helper, snapshot after up) - sleep see Blind 6; helper removed; up waits for the install.
  - VGap 5 `[low]` `[reject]` Clean after Unprepare re-kills four state nodes - they are test-made nodes; restoring them is not needed on a throwaway stack.
  - VGap 6 `[low]` `[reject]` Kill ^OcuDocket.Test wipes the global - each class runs in its own session on its own stack.
  - VGap 7 `[low]` `[reject]` no startup cleanup of a stale probe file - Unprepare removes it at the end; a stack is thrown away.
  - Intent 1-9 `[false]` `[reject]` descriptive divergences (reload seen through the context and probe not Figures(.after); tier 2 not over REST; keep plan reached by direct call since a leave-as-is Approve calls no plan; forced failure on a two-row plan; failed reload simulated by config; settled set by data API write; vacuous pack-first branch (see Blind 7); extra footprint (base class, tier 3 script, CI timeout, all reported); no direct no-plan-stored assertion) - each is the spec's own stated design or Decided in-stage, not a defect.

## Design Notes

**Orchestrator rulings 2026-12-08 (resolve the plan's round-1 intent gap):**
- Q1 (b), decided: `src/OcuDocket/Flow/Approve.cls` is GRANTED to this story for the one `context.Reload()` after the plan and before `RecomputeAfter(context)`, its failure logged with the existing error line and the reconcile still queued. Not `Flow/Action.cls` (Epic 12 is editing it now); `Confirm` stays as is (a job whose plan writes a setting would need the same reload; left for later). The lead lists `Approve.cls` under footprint_extensions ("grant 2026-12-08").
- Q2, veto U-138: Epics 15 and 16 state their 14-day values in their own `expected/` files under minimum-days-carrying names; the orchestrator added the note to Story 16.1 and told Epic 15's runner. This story reads loaded owners only and pins the not-loaded branch.

**Context reload: the round-1 finding, now fixed by the grant.** The intent contract's Never line "`src/OcuDocket/Flow/**` (see Blocking condition)" is read with its own Granted exception paragraph: the one `Approve.cls` reload is allowed, every other Flow edit is not. Before the grant:
- `Flow/Changes.cls:52-53` loads one `Context` and passes it to `request.Run`.
- `Flow/Approve.cls` passes that same object to `Recheck` (L124, the plan), `Execute` (L81, the write), `RecomputeAfter` (L90) and `Figures` (L93).
- `Action.RecomputeAfter` (`Action.cls:175-189`) → `Recompute.Apply` → `Arguments` → `context.Plain()` (`Context.cls:80-84`) returns the `Settings` read at load.
- Only `Context.Reload()` (L53-76) re-reads `OcuSetting`, and nothing in `Flow/` calls it.
- So after the executor set 14, the recompute still read "21", and the dependent figures (FR-11, AD-3) were worked from the stale 21 until the next command's load. The reload on the line before L90 closes it for Approve. `Confirm` keeps no reload (ruling: a job whose plan writes a setting needs the same, later).
- Decided in-stage (7): the reload runs for every Approve, leave-as-is too (it costs one settings read and keeps the line unconditional and simple; a keep changes no setting, so it reads the same values).

**Governing ADs:**
- AD-3: one context; a command that writes a setting reloads the context before it recomputes.
- AD-9: the order of events; a settled decision is served from its copy.
- AD-10: one command at a time; the one recompute.
- AD-11: plan rows set, create and delete; only the executor applies them; the put-back is in reverse.
- AD-21: `expected/` only; a check reads the loaded plug-ins' files.
- AD-22: tiers 1, 2 and 3; a tier 2 test applies a plan through the executor directly.
- AD-27: settled is never rewritten and does not come back before a restore.
- AD-28: the option's effect states what it changes outside the rows.
- AD-12: a restore returns the install state.

**Decided in-stage:**
- **(1) The plan's value is text.** "14" not 14, because `settingValue` is a String and `detect` requires text (`shipping_rule._minimum`).
- **(2) Only keep gets a `.result`.** The relax answer uses the option's name ("Relax to 14 days", "Pack until expiry"). The convention row "Press answer sentence" allows this, and it adds no new public text (tie-break 5). Kept quoted text: the keep sentence.
- **(3) The setting goes back to 21 through `ShippingRuleTest.SetMinimum`.** It is a test-only data API write, and it is what the 13.1 tests already do. The Settings route is contended and not built. A test-only plan through the gate (`ChangesTest` `SettingSource`) is the alternative; `SetMinimum` is smaller.
- **(4) The forced failure is partway.** It is a two-row plan with call 2 failed, so a real put-back of the sent set is observed. With a one-row plan and call 1 failed, nothing is sent and nothing is put back, which proves little alone.
- **(5) Shippable stock on an instance.** No product route serves the shippable stock under the current setting. `figures.figures` names it by minimum days and reads no setting. So the tests work it from the command's own context through a test-only planted probe, which is the `CandidateKpiFixture.Plant` pattern: not product code, and no engine function.
- **(6) The tier 3 script has its own stack.** A restore must not hit the shared tier stack (settled-reset's reason). It must run alone with one stack, given host memory.

**Epic 10 retro A-4 (measured, character counts):**
- The longest effect sentence is the relax log effect, the option name "Pack until expiry", 17. Keep's is "Nothing was changed.", 20. The option effect line is "Minimum days" (12), "21 days" → "14 days" (7 each).
- The longest progress text is "Changing the minimum days to 14…", 32. Keep's is "Recording your choice…", 22.
- The longest answer: the API sentence "You kept the 3-week rule. Nothing was changed." is 46. On screen, "Recorded. You kept the 3-week rule. Nothing was changed. 4 decisions left." is 74. A relax answer is "Done. Pack until expiry. 4 decisions left.", 42.

**Extend, don't copy (Rule 2):**
- `plan` follows `CandidateKpiFixture`'s plan (the keep shape is the same).
- The tier 2 Approve seam extends ApproveTest's `CommandSource` pattern.
- The failure seam is `ExecutorFixture` as is.
- The settled check extends `ShippingRuleTest` with its helpers.
- The tier 3 script copies settled-reset's helpers inline, because the tier scripts share no library (`ci/tier3` has no lib). The copy is the tier's own convention.

**Integration ACs:** the Approve AC (consumer `Flow.Approve` through `POST /v1/decisions/shipping-rule__all/approve`, which produces the setting 14 and the shippable stock 70,248; tier 3).
- **Consumes:** Story 13.1 (the kind, catalog and expected file); Epic 10 (executor, Approve, decision log, `ExecutorFixture`, settled-reset); Story 11.x (the answer notice).
- **Consumed-by:**
  - Epic 15 (the pack-first list shows its 14-day values in the same command);
  - Epic 16 (Settings, the way back; the eighth KPI);
  - Epic 19 (the guide's route approves keep).

**Ledger:** no entries in this story's inbox.

**Footprint extensions:** `src/OcuDocket/Flow/Approve.cls` (grant 2026-12-08, the one reload); `.github/workflows/ci.yml` (the tier 3 timeout, DW-121); `src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls` (named for the kind). `ci/tier3/shipping-rule.test.sh` is new (report it). Rework 1 (smoke): `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` and `src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls` (Epic 10's test fixture and one of its tier 3 classes) and `ci/tier2/decisions.test.sh` (its tier 2 script).

## Verification

**Commands:** from the worktree root. Each runs in its own foreground call with `timeout: 600000`. `SCRATCH` is the session scratchpad.
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 python3.12 -B -m unittest tests.test_shipping_rule tests.test_shipping_rule_catalog tests.test_shipping_rule_plan tests.test_shipping_rule_readme -v` -- expected: all pass.
- (loop) `python3 -I ci/catalogs.py check && python3 -I ci/steps.py check && python3 -I ci/readme.py check` -- expected: PASS.
- (loop) Tier 2, on ONE throwaway stack:
  1. `TMPDIR=$SCRATCH bash ci/stack.sh up --name e13s132 > "$SCRATCH/e13s132.log" 2>&1; echo rc=$?`.
  2. Run `OcuDocket.Test.Flow.ShippingRulePlanTest`, then `OcuDocket.Test.Api.ShippingRuleTest`, then `OcuDocket.Test.Flow.ApproveTest` (regression for the Approve edit), then `OcuDocket.Test.Core.ContextTest`, each in its own `ci/stack.sh session --name e13s132 SC` call through `%UnitTest.Manager.DebugRunTestCase`. Expected: the full `Test` method count and 0 failures.
  3. `bash ci/stack.sh down --name e13s132`.
- (once) Tier 3: `OCD_TIER_ROOT=$PWD TMPDIR=$SCRATCH bash ci/tier3/shipping-rule.test.sh > "$SCRATCH/e13t132.log" 2>&1; echo rc=$?`. Expected: rc=0, `shipping_rule_fails=0`; record `shipping_rule_seconds`. Then check that `docker compose ls -a | grep ocd-epic-13` shows none of ours.
- (once) `bash ci/tests/python-unit.test.sh` -- rc=0.
- (once) `bash ci/static-checks.sh` -- rc=0.
- Mutations to apply (Rule 19), each reverted from a copy:
  - the plan value as int → `test_shipping_rule_plan` red;
  - keep returning the relax row → the keep-plan case and tier 2 keep red;
  - remove the reload line in `Approve.cls` → `TestApprovingRelax14ReloadsTheContextBeforeItsRecompute` red;
  - make a failed reload skip `RecomputeAfter` (`If $$$ISERR(reload) Quit ...`) → `TestAReloadThatFailsIsLoggedAndTheRecomputeAndReconcileStillRun` red;
  - the put-back fixture node removed → the forced-failure test red;
  - writer allowed to rewrite settled (in a test copy only) → the settled test red;
  - the `.result` text changed → the catalog test and tier 3 step 7 red.

**Mutations applied (Rule 19, implement stage 2026-12-07; each reverted from a copy or by loading the repository file again, `git status --short` as before):**
- mutation (plan value as int): `{"settingValue": lower}` instead of `str(lower)` in `plan` -> `test_shipping_rule_plan` red (`test_a_relax_option_is_one_set_row_on_the_minimum_days_setting_with_its_value_as_text` for 14, 7 and 0, and `test_the_row_names_the_setting_the_context_is_read_from`).
- mutation (keep returns the relax row): `keep-21` returns the relax-14 row -> `test_shipping_rule_plan.test_keep_is_no_row_and_no_log_record` red, and on a stack `ShippingRulePlanTest.TestTheKeepAnswerIsTheQuotedSentenceAndNothingChanges` red ("the plan of keeping holds no row and no log record"). The Approve of a leave-as-is option makes no plan call, so the tier 2 test asks the instance for the keep plan itself.
- mutation (reload line removed): the two reload lines of `Flow/Approve.cls` removed (a copy loaded on the stack) -> `TestApprovingRelax14ReloadsTheContextBeforeItsRecompute` red (recorded minimum days "21", units not the 14-day figure) and `TestAReloadThatFailsIsLoggedAndTheRecomputeAndReconcileStillRun` red (no log line).
- mutation (failed reload skips the recompute): `If $$$ISERR(reload) Quit $$$OK` in place of the log line -> `TestAReloadThatFailsIsLoggedAndTheRecomputeAndReconcileStillRun` red (the recompute did not run, no reconcile, no log line).
- mutation (forced failure removed): the `fail` node of call 2 not set -> `TestAForcedFailurePartwayPutsTheMinimumDaysBackTo21` red (status, result, the call list and the minimum days). Also mutation (put-back does nothing): `PutBack` of a copy of `Flow/Executor.cls` quits at once, loaded on the stack only -> the same test red (the call list and "the minimum days reads 21 again").
- mutation (settled rewritten): `LIVE` of a copy of `python/ocudocket/candidates.py` on the stack widened with "settled" (the repository file untouched) -> `ShippingRuleTest.TestASettledDecisionIsNotRaisedAgainWhenTheMinimumDaysIsBackAt21` red ("it is still settled").
- mutation (`.result` text changed): "You kept the rule. Nothing changed." -> `test_shipping_rule_catalog.test_the_keep_result_is_the_quoted_sentence_with_no_placeholder_and_fits_the_measured_length` red; on a stack `TestTheKeepAnswerIsTheQuotedSentenceAndNothingChanges` red ("which is the quoted sentence"); `ci/tier3/shipping-rule.test.sh` step 7 red ("keep: the answer reads ..."). The script compares the served sentence with the catalog and with the quoted literal, since a mutated catalog alone would change both sides of the first comparison.

**Run results (implement stage):**
- Loop: `tests.test_shipping_rule tests.test_shipping_rule_catalog tests.test_shipping_rule_plan tests.test_shipping_rule_readme` 58 tests OK; `ci/catalogs.py`, `ci/steps.py`, `ci/readme.py check` pass (readme with steps 0, 1 and 2a on is read by `test_shipping_rule_readme`).
- Tier 2 on one throwaway stack (`ocd-epic-13-e13s132`, torn down; `docker compose ls -a | grep ocd-epic-13` empty), each class in its own session: `ShippingRulePlanTest` 6 of 6, `ShippingRuleTest` 6 of 6 (5 and the new settled method), `ApproveTest` 17 of 17, `ContextTest` 10 of 10; 0 failures.
- Tier 3: `OCD_TIER_ROOT=$PWD TMPDIR=$SCRATCH bash ci/tier3/shipping-rule.test.sh` rc=0, `shipping_rule_fails=0`, `shipping_rule_seconds=141` (install 91 s, restore and status poll 12 s). `.github/workflows/ci.yml` tier3 `timeout-minutes` 101 to 106 (twice 141 s is 4.7 min, rounded up to 5), with the DW-121 style comment.
- `bash ci/tests/python-unit.test.sh` rc=0 (951 tests); `bash ci/static-checks.sh` rc=0.

**Shared surfaces:**
- The shipping-rule detail's `acts` (now true).
- The kind's catalog keys (one `.result` added).
- `Flow.Approve`'s order of events (a reload before the recompute): `ApproveTest` and `ci/tier3/approve.test.sh` assert on it; ApproveTest runs in the loop.
- `^OcuDocket.Config("dataset")` (the reload-failure test changes it and must restore it).
- `OcuSetting` `minimum-days` (tests write it and must put it back, read back).
- The tier 3 script list (glob) and its timeout.
- The README markers.

Every test added or changed passes on a fresh environment, in either order. Tier 2 and tier 3 run only on throwaway stacks, never slot B.

**Mutations observed (code review cr-1, 2026-12-08; the repository files untouched, `git status --short` as before):**
- mutation (Approve regression AC): in a copy of `Flow/Approve.cls` loaded on the stack, `Do ..RecomputeAfter(context)` became `If $$$ISERR(reload) Do ..RecomputeAfter(context)` -> `ApproveTest` red, 2 of 17. `TestTheCandidateIsSettledAndTheEntryWrittenBeforeTheOneRecompute` failed on "the candidate was settled when the recompute ran" and "and the entry was written". `TestARecomputeOrAKpiReadThatFailsAfterTheApplyLeavesTheOutcomeApplied` failed on "a reconcile is still queued when the recompute failed". The original was loaded again afterwards.
- mutation (Unknown option row, changed test): `plugins._option_ids` widened in memory to let `relax-3` through -> `test_shipping_rule_plan.test_an_option_that_the_detail_does_not_list_is_refused_before_the_module` red (the module's refusal reads "plan failed").

**Run results (code review cr-1, after the patches):**
- Tier 1: the four shipping-rule modules ran 58 tests, OK. `bash ci/tests/python-unit.test.sh` rc=0 (951 tests). `bash ci/static-checks.sh` rc=0.
- Tier 2 ran on one throwaway stack, `ocd-epic-13-e13r132`, which was then taken down, with one class per session. `ShippingRulePlanTest` passed 7 of 7, with no probe, stand-in, figure file, command class or test node left after the class. `ShippingRuleTest` passed 6 of 6.
- Tier 3: `ci/tier3/shipping-rule.test.sh` passed with rc=0 and `shipping_rule_fails=0` in both modes: 138 s from the working tree (install 87 s), and 147 s from an assembled tree as `ci/tier.sh 3 --from` gives it (install 102 s). Money at risk is exactly 96135.00, which is `supply.saves.0.value`. `docker compose ls -a | grep ocd-epic-13` shows nothing.

**Mutation observed (code review cr-3, the `[CI]` item, 2026-12-08; reverted from a copy in the scratchpad, `cmp` equal, `git status --short` as before):**
- mutation (the tier3 rule without Story 13.2's term): ` + tier3_shipping` dropped from the `unless` condition of the tier3 rule in `ci/tests/package-files.test.sh`, the failure message left as it was -> the script exits 1 with two cases red, 36 PASS: the workflow case (`ci.yml`'s 108 against the rule's 101) and `workflow mutant tier3 back at 101 minutes, without the term of Story 13.2's shipping-rule script` ("the check still passes").

**Run results (code review cr-3, after its comment patch; no stack started):** `bash ci/tests/package-files.test.sh` rc=0 (38 PASS, no FAIL); `bash ci/static-checks.sh` rc=0; `bash ci/tests/python-unit.test.sh` rc=0 (951 tests).

## QA (2026-12-08)

**Tests added or changed (QA):**
- `src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls` (QA) -- DW-448 closed (owner ruling U-138). The two guessed owner ids are gone. `Fourteen` reads the plug-ins that are on (`Bridge.Plugins`), the owners (`ocudocket_io.expected:owners`), each loaded owner's file (`expected:read`) and lists every name that carries `.14.`. It compares them with what those plug-ins work out (`expected:compare_steps`, the declared defaults as the install does), and a name that did not match is the difference. A test-only stand-in plug-in (XData `StandInSource`, module `ocudocket/kinds/zz_shipping_standin.py`, STEP `zz-standin`, planted with the probe before any Python call, removed with it) states `standin.shippable.14.units` (the engine's units under 14 days), and its expected file is written and removed by the test. Two methods: `TestWherePackFirstOrTheEighthKpiIsLoadedTheirExpectedFilesAreRead` (not loaded: the stand-in's file is there and wrong, its step is off, nothing of it is compared, no difference) and `TestALoadedPlugInsFourteenDayNamesAreComparedAndAWrongValueIsRed` (step on: the name is compared and matches the file written from `stock.shippable.14.units` of expected/; a value one too high is the difference). The class now holds 7 Test methods.

**Mutations observed (QA; each reverted by loading the repository file again or `cp` from the scratchpad, `git status --short` as before):**
- mutation: the reload lines removed from `Flow/Approve.cls` (a copy loaded on the stack) -> `ShippingRulePlanTest.TestApprovingRelax14ReloadsTheContextBeforeItsRecompute` red (minimum days seen, shippable units) and `TestAReloadThatFailsIs...` red.
- mutation: `If $$$ISERR(reload) Quit $$$OK` in its place -> `TestAReloadThatFailsIsLoggedAndTheRecomputeAndReconcileStillRun` red (recompute, reconcile, log).
- mutation: `Executor.PutBack` quits at once (copy on the stack) -> `TestAForcedFailurePartwayPutsTheMinimumDaysBackTo21` red (calls, "reads 21 again").
- mutation: `LIVE` of `candidates.py` widened with "settled" (the instance's copy; the repository file untouched) -> `ShippingRuleTest.TestASettledDecisionIsNotRaisedAgainWhenTheMinimumDaysIsBackAt21` red ("it is still settled").
- mutation: `settingValue` as int, and `+1` -> `tests.test_shipping_rule_plan` red (text value x3, setting row, and `test_the_shippable_stock_under_the_plans_value_is_the_engines_figure_of_expected` for the +1 form).
- mutation: keep returns the relax-14 row -> `test_keep_is_no_row_and_no_log_record` red.
- mutation: ".result" text changed -> `test_shipping_rule_catalog` keep-result test red.
- mutation (DW-448 loaded): `Fourteen` stops before the comparison -> `TestALoadedPlugInsFourteenDayNamesAreComparedAndAWrongValueIsRed` red ("the wrong value is the difference").
- mutation (DW-448 not loaded): the stand-in's step switched on in the not-loaded method -> `TestWherePackFirstOrTheEighthKpiIsLoadedTheirExpectedFilesAreRead` red (three assertions).
- mutation (tier 3, one run on a scratch clone, three mutations): `LIVE` widened with "settled", `moneyAtRisk` taken from `max(LOWER)`, `Api/Decisions.RemainingOf` returning "" -> `ci/tier3/shipping-rule.test.sh` red at "stays" and "settled" (the record became withdrawn), "reset" (money at risk 31661.00, not within 1 of 96135.00) and "keep" (remaining empty). The repository tree was not touched.

**Run results (QA, one throwaway stack `e13q132`, torn down; one class per call):** `ShippingRulePlanTest` 7 of 7, `ShippingRuleTest` 6 of 6, `ApproveTest` 17 of 17, `Test.Text.FormatterTest` 14 of 14 (U-134), 0 failures. U-134: `ci/readme.py check` and `tests.test_shipping_rule_readme` pass with step 2a on; web `ng test --watch=false --include src/app/decisions/decisions.spec.ts` 35 of 35 (a bare `npx vitest run` of the file cannot start: no Angular test environment, 35 failed to set up); the browser spec `web/components/decision-list.spec.ts` through `playwright.gallery.config.ts` on the gallery build (`ng build --configuration gallery`) 54 of 54.
Tier 3 after the QA changes: `ci/tier3/shipping-rule.test.sh` rc=0, `shipping_rule_fails=0`, `shipping_rule_seconds=205` (install 154 s, queued behind the host's stack cap; reset 11 s). `bash ci/static-checks.sh` rc=0 and `bash ci/tests/python-unit.test.sh` rc=0 (951 tests).

## Rework 1 (smoke, 2026-12-08)

**Cause, found in three layers (measured on one throwaway stack):** the lead's two-price cause was the first of three. With steps `0 1 2a` on, the real `shipping-rule` kind runs in every recompute and reconcile of the tests that load `CandidateKpiFixture`.
1. Price: `MakeRows` and `MakeJobRows` planted lines of quantity 5 and value 40 for the first product (`PART001`, whose dataset lines all price it at 2.5), so `stock.unit_prices` raised "the part PART001 has two prices, 2.5 and 8" and the plug-in scan stopped the recompute. The plan of the option `cancel` also created a line with no quantity or value, which the engine refuses ("has a quantity or a value that is not valid").
2. Real decision and issue: with minimum days 21 the real kind raises its decision, issue and analysis beside the test kinds, so the global "no analysis or workflow task waits" assertions of `ApproveFlowTest` (2 of the 10) counted the real kind's analysis.
3. Reconcile order: the real kind shares the decision cube, so with that cube's listing revoked its error comes first. Two Epic 10 tests named the test kind as the first failing kind.

**Changes (footprint extensions, none contended; the engine and the kind are untouched):**
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`:
  - `PriceOf` gives the quantity and value of a dataset line of the product (not a `zz-` line), and `MakeRows` and `MakeJobRows` plant their lines with it, so the part keeps its one price (5 and 40 only when the product has no line).
  - The `cancel` plan's created line takes the product, whole quantity and whole value of a dataset line (the data API refuses numbers as text, so the values are integers).
  - `LoadHeads` holds the minimum days at 14 first (`HoldMinimum`: only when the setting holds the default, read back) and `UnloadHeads` puts it back (`ReleaseMinimum`), so the real kind has no condition (its `detect` returns nothing unless the minimum days is 21) and the test kinds' issue, analysis and task counts are the only ones. The noted value is process-private, like the saved install record: a session that loads and a later session that unloads would leave 14 (throwaway stacks only).
- `src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls`: `TestAKindThatFailsAfterAnotherKindWroteStopsNoOtherKind` and `TestTheRunAnswersTheFirstKindsErrorWhenTheCloseOfStepSevenIsRefused` name the first failing kind with the class's own `Failing(..#DecisionCube)` and `AssertKindErrors`, as the sibling tests already do for "a product kind over the same listing". Nothing asserted is dropped: the first kind's error is logged, each later failing kind has one warning and no error, the warning kind is untouched.

**Mutations observed (Rule 19, one throwaway stack; the repository files untouched except by the edits above):**
- mutation (price): `PriceOf` fell back to 5 and 40, observed before the hold of 14 existed -> `ApproveFlowTest.TestAnApproveThatEndsTwoDecisionsWithdrawsBothAndLeavesNothingInTheProduct` red, 10 assertions (the recompute answered "the part PART001 has two prices, 2.5 and 8"). With the hold, no class that loads through `Load` or `LoadHeads` meets this any more: at minimum days 14, `shipping_rule.detect` returns before it reads a price. Code review cr-2 measured this at tier 1 over the supplied tables: a two-priced part raises at 21 and gives `[]` at 14. The check that pins `PriceOf` is now `ci/tier3/settled-reset.test.sh` step 3: `MakeRows` at 21 with no hold, then "the recompute and reconcile are applied". This is inference: cr-2 did not run it under the mutation, because settled-reset needs a second stack beside the tier stack.
- mutation (create without price): the plan's created line with no quantity -> a recompute after it answers "the order line ... has a quantity or a value that is not valid" (a probe on the stack); the Approve of `cancel` was applied but failed with text values (`TestAnApprovedDecisionIsApplied...` red, outcome failed).
- mutation (no hold): `HoldMinimum` not run (the stack before the hold was added) -> `ApproveFlowTest` red on "no analysis process of the analysis item and no workflow task waits" and "and no workflow task is incomplete"; the open issue was `shipping-rule__all`.
- mutation (`CandidateReconcileTest`): in a copy loaded on the stack, `Failing(..#DecisionCube)` became `Failing(..#WarningCube)` in `TestTheRunAnswersTheFirstKindsErrorWhenTheCloseOfStepSevenIsRefused` -> that test red (17 ran, 1 failed). Before the edit, both tests were red on the real kind's error coming first.

**Run results (one throwaway stack `e13s132r`, torn down; `docker compose ls -a | grep ocd-epic-13` shows none; every class in its own call, on a restored stack where noted):**
- Tier 2 (all pass, 0 failures, ran = Test methods): `ApproveTest` 17 of 17, `ConfirmTest` 19 of 19, `CandidateKpiTest` 4 of 4, `ListsRowsTest` 6 of 6, `ShapeTest` 30 of 30, `DecisionLogTest` 12 of 12, `DecisionsAreaTest` 23 of 23, `CandidateDeclarationsTest` 7 of 7, `StripAreaTest` 14 of 14, `ShippingRulePlanTest` 7 of 7, `ShippingRuleTest` 6 of 6.
- Tier 3 classes: `ApproveFlowTest` 4 of 4, `ConfirmFlowTest` 3 of 3, `DecisionFlowTest` 5 of 5 (on a restored stack; after the tier 2 shipping-rule classes on the same stack it left one incomplete workflow task from them and failed "no task and no analysis process waits", which CI does not meet: tier 3 has its own stack), `DecisionStopTest` 3 of 3, `CandidateIssueTest` 1 of 1, `CandidateReconcileTest` 17 of 17 (after the edit; 2 failed before it), `ReconcileTest` 8 of 8.
- Scripts (`OCD_TIER_STACK`, `OCD_TIER_URL`, `OCD_TIER_ROOT` set on the stack): `ci/tier3/approve.test.sh` approve_fails=0 (check 4 passes: 346457.50 to 345457.50 and 22302.50 to 21302.50; one Approve 6.1 s), `ci/tier3/confirm.test.sh` confirm_fails=0 (45 s).
- `ci/tier3/settled-reset.test.sh` (run by the lead's pass beside the tier stack `e13s132r`, `OCD_TIER_STACK`, `OCD_TIER_URL` and `OCD_TIER_ROOT` set): `settled_fails=0`, `settled_reset_seconds=11`, every check PASS (it starts its own stack, taken down by the script).
- `bash ci/tests/python-unit.test.sh` rc=0 (951 tests, 70 s). `bash ci/static-checks.sh` rc=0 (7 s).

**Review of rework 1 (four layers over the diff since `81b1ac02`), patches applied in this pass:**
- `CandidateKpiFixture.HoldMinimum` and `ReleaseMinimum` keep the value to put back in the instance global `^OcuDocketCandidateMinimum` instead of a process-private node, so a script's cleanup puts the minimum days back from another session; the note is made before the write, a failed write puts the value back at once, and a failed put-back keeps the note. `ci/tier2/decisions.test.sh` cleanup now calls `ReleaseMinimum` (a footprint extension: Epic 10's tier 2 script, which loads the fixture's heads in one session and cleans up in another).
- `CandidateReconcileTest`: both changed tests also assert that the test decision kind is among the kinds that fail.

**Mutations (Rule 19, after the patches; one throwaway stack `e13s132r`, torn down):**
- mutation (cleanup does not release): `ci/tier2/decisions.test.sh` without the `ReleaseMinimum` line (a copy in the scratchpad) -> after the script the setting reads 14 with the note kept (read in a session of the stack; the script itself has no assertion on it); the repository script leaves 21 and no note.
- mutation (first changed reconcile test): `..Failing(..#DecisionCube)` became `..Failing(..#WarningCube)` in `TestAKindThatFailsAfterAnotherKindWroteStopsNoOtherKind` (a copy compiled on the stack) -> that test red (17 ran, 1 failed).
- mutation (plan's created line at 5 and 40): the `cancel` plan's `created.update(...)` with `quantity=5, value=40` (the fixture's XData changed on the stack) -> `ApproveTest` 17 of 17 and `ApproveFlowTest` 4 of 4 stay green. This is not an equivalent mutation (code review cr-2). `stock.unit_prices` reads every purchase order line, whatever its order's status, and `ocudocket_io.tables` reads the table unfiltered. Measured at tier 1 over the supplied tables: a created line at 5 and 40 on a canceled order raises "the part PART011 has two prices, 6.25 and 8" in `unit_prices`, and in `shipping_rule.detect` at 21; at 14 it gives `[]`. The two classes stay green only because they hold the minimum days at 14, so the real kind reads no price there. The check that pins the created line's quantity and value is `ci/tier3/settled-reset.test.sh` step 5: "again: a recompute through the gate is applied", after the Approve of `cancel` at 21 with no hold. This is inference: cr-2 did not run it under the mutation, because it needs a second stack.

**Run results after the patches (stack `e13s132r`):** `CandidateReconcileTest` 17 of 17, `ApproveTest` 17 of 17, `ApproveFlowTest` 4 of 4, `ci/tier2/decisions.test.sh` decisions_fails=0 and the setting back at 21 with no note, `bash ci/static-checks.sh` rc=0, `bash ci/tests/python-unit.test.sh` rc=0 (951 tests). `docker compose ls -a | grep ocd-epic-13` shows none.

**Footprint extensions added by the review:** `ci/tier2/decisions.test.sh`.

**Mutations observed (code review cr-2, 2026-12-08; one throwaway stack `e13r132b`, torn down):**
- mutation (`Unstage` without `ReleaseMinimum`): `ci/tier3/confirm.test.sh` ran on the stack as installed from the pre-patch tree. It passed (`confirm_fails=0`), and afterwards the setting read 14 with `^OcuDocketCandidateMinimum=21`. With the patched classes compiled on the same stack, `confirm.test.sh` and `approve.test.sh` each left 21 and no note. No script asserts on the setting itself (DW-475).
- The price lines are corrected in the "Mutations observed" block above. The tier 1 probe, a scratch script over the supplied tables, showed that a line on a canceled order is priced. A two-priced part raises in `stock.unit_prices` and in `shipping_rule.detect` at 21, and `detect` gives `[]` at 14.

**Run results (code review cr-2, after the patches; stack `e13r132b` from the tree, the patched classes compiled on it, one class or script per session):**
- `ci/tier3/confirm.test.sh` `confirm_fails=0`. `ci/tier3/approve.test.sh` `approve_fails=0`: check 4 passes (346457.50 to 345457.50 and 22302.50 to 21302.50).
- `CandidateReconcileTest` 17 of 17, `ApproveFlowTest` 4 of 4, `ConfirmFlowTest` 3 of 3, `DecisionStopTest` 3 of 3, `CandidateIssueTest` 1 of 1, `DecisionFlowTest` 5 of 5, `CandidateKpiTest` 4 of 4, `ConfirmTest` 19 of 19, `ApproveTest` 17 of 17. After each one, the setting read 21 with no note.
- `bash ci/static-checks.sh` rc=0. `bash ci/tests/python-unit.test.sh` rc=0 (951 tests). `docker compose ls -a | grep ocd-epic-13` shows none.

**Footprint extensions added by code review cr-2:** `src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls` and `src/OcuDocket/Test/Tier3/Flow/ConfirmFlowTest.cls` (Epic 10's tier 3 classes; their `Unstage`). Neither is contended.

**Mutations applied ([CI] item, rework 2, 2026-12-08; each reverted from a copy, `git status --short` as before):**
- mutation (new term wrong): `tier3_shipping = 6` in `ci/tests/package-files.test.sh` (copy kept in the scratchpad, restored with `cp`, `cmp` equal) -> the script exits 1 with the workflow case red (`tier3 timeout: 108` against the rule's 107).
- mutation (the three timeout mutants point at the new text): `tier3 back at 20 minutes`, `back at 29 minutes` and `back at 101 minutes` (the last is the workflow without the newest term) each edit `rounded up to 7: 101 + 7 = 108.` and `timeout-minutes: 108` of a copy of the workflow, and the script reports PASS for each (the check names `tier3 timeout: 20`, `29` and `101`); the edit asserts the text occurs once, so a mutant aimed at the old text would report "the edit itself failed".
- Run results: `bash ci/tests/package-files.test.sh` rc=0 (38 PASS, no FAIL); `bash ci/static-checks.sh` rc=0; `bash ci/tests/python-unit.test.sh` rc=0 (951 tests).

## Implementation Notes (implement stage, 2026-12-07)

**Decided in-stage (implement):**
- **(8) The tier 2 base is a new class, `OcuDocket.Test.Api.ShippingRuleCase`.** `ci/tier.sh` counts the `Test` methods of each `*Test` class file and compares the count with the methods that ran. A `ShippingRulePlanTest` that extended `ShippingRuleTest` would also run its 6 inherited methods and fail that count. The preparation, `SetMinimum`, `Raise`, `Clean`, `Restore`, `Recompute` and the other helpers moved unchanged from `ShippingRuleTest` into the base (named `...Case`, so not a tier class, as `ListsCase` is); `ShippingRuleTest` now extends it and keeps its `Test` methods and `Position`.
- **(9) The forced failure's second row is a second set of `minimum-days` (value "7"), not `large-amount`.** The tier 2 stack installs `release/steps` 0, which holds no `large-amount` row (step 2a), so a set on it is refused by the executor's check before any write. Row 2 is made to fail, and row 1 (14) is put back: the final read is "21", which also proves the reverse order.
- **(10) Tier 2's keep test asks the instance for the keep plan.** The Approve of a leave-as-is option makes no plan call (`Approve.Recheck`), so only a direct `ocudocket_io.recompute:plan` call pins "keep returns no row" on an instance.
- **(11) Tier 3 assembles its own tree.** `ci/tier3/shipping-rule.test.sh` needs only `OCD_TIER_ROOT`: it builds a release tree from the working tree (a temporary git index in the scratch folder, `git add -A`, `ci/release-tree.sh --ref`), sets `release/steps` to 0, 1 and 2a, and plants the probe, whose text it extracts from the XData `ProbeSource` of `ShippingRulePlanTest` (one source). It reads the quoted figures from `expected/` and the keep sentence and the decisions-left sentences from `ci/catalogs.py dump`; `remaining` is compared with the sentence the count of `GET /v1/decisions` gives.
- **(12) The pack-first and eighth-KPI owners (superseded by the QA stage: no id is named any more, see the QA section).** The test named them `pack-first-list` and `eighth-kpi` (inference: Epics 15 and 16 have not merged, so the real ids are unknown). When one is loaded, the test reads its `expected/` file and asserts it exists; it does not compare the 14-day names (nothing to compare with until those kinds exist). The not-loaded branch, the only one reachable now, is asserted. Story 15 or 16 must set the two names and extend the loaded branch.
- **(13) `ShippingRulePlanTest` plants the probe before any other Python call in its process.** A process that called Python before a package file appeared refuses every later call (Bridge digest), so the class writes the file first in `OnBeforeAllTests`, restarts the change item, and removes the file and restarts the item again at the end. Each tier class already runs in a session of its own (`ci/tier.sh`). The tier 2 job's `timeout-minutes` is not changed (the class adds about 20 s).

**Measured (Epic 10 retro A-4):** no figure differs from the planned ones. The longest effect sentence this kind serves is the relax log effect, the option name "Pack until expiry" (17 characters); keep's is "Nothing was changed." (20). The longest answer sentence is keep's, "You kept the 3-week rule. Nothing was changed." (46, pinned by `test_shipping_rule_catalog`).

**Paths outside the footprint (report to the lead):** `src/OcuDocket/Flow/Approve.cls` (the granted reload, one block plus the class doc's step 5); `.github/workflows/ci.yml` (tier3 timeout 101 to 106); `ci/tier3/shipping-rule.test.sh` (new); `src/OcuDocket/Test/Api/ShippingRuleCase.cls` (new, named for the kind; `ShippingRuleTest` was edited to extend it). No contended path was edited.

**Residual risks:**
- `ShippingRulePlanTest` must run in a session of its own (it plants a file, and a Python call made earlier in the same process would be refused); `ci/tier.sh` runs each class that way.
- The loaded branch of the pack-first and eighth-KPI check is pinned with a test-only stand-in (QA section); Epics 15 and 16 need only state their 14-day names in their own `expected/` files.
- `Confirm` keeps no reload (ruling): a job whose plan writes a setting would need the same.

## Auto Run Result

Status: done
Blocking condition: none

**Summary (rework 1, smoke).** The `[Smoke]` item is fixed in Epic 10's test fixture and one tier 3 class; the engine, the kind, `Flow/**`, `contract/**` and the shared plug-in modules are untouched (details and measurements in the Rework 1 block).

**Files changed.**
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`: planted lines keep one price per part (`PriceOf`), the `cancel` plan's created line carries a dataset quantity and value, and the fixture holds the minimum days at 14 while loaded (`HoldMinimum`, `ReleaseMinimum`) so the real shipping-rule kind adds no decision or issue.
- `src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls`: two tests name the first failing kind through the class's own `Failing` and `AssertKindErrors`, and assert the test decision kind is among them.
- `ci/tier2/decisions.test.sh`: the cleanup puts the minimum days back.

**Review.** 39 findings from four layers: 3 entries patched (the hold and put-back of the minimum days across sessions, the cleanup of the tier 2 decisions script, the decision kind asserted in the two changed tests plus the first test's mutation line), the rest rejected with their reasons in the Review Triage Log; none deferred. Patched counts by verdict: medium 2, low 3, high 0. Follow-up review recommended: false.

**Verification.** `ci/tier3/settled-reset.test.sh` settled_fails=0; tier 2 and tier 3 classes and the scripts of the item, one stack at a time, all green (the Rework 1 block lists each count); after the patches `CandidateReconcileTest` 17 of 17, `ApproveTest` 17 of 17, `ApproveFlowTest` 4 of 4, `ci/tier2/decisions.test.sh` decisions_fails=0 with the setting back at 21; `bash ci/static-checks.sh` rc=0; `bash ci/tests/python-unit.test.sh` rc=0 (951 tests). No stack of ours is left (`docker compose ls -a | grep ocd-epic-13` empty).

**Residual risks.** Any other epic's tier 3 test that asserts a global count of issues, analyses or workflow tasks will meet the real kinds the same way (Epic 12's kinds once they land). `DecisionFlowTest` can fail when run after the tier 2 shipping-rule classes on one stack; CI gives tier 3 its own stack.

**Summary (rework 2, ci).** The `[CI]` item is done: `ci/tests/package-files.test.sh` gains the term `tier3_shipping = 7` (Story 13.2's `ci/tier3/shipping-rule.test.sh`, twice 205 s rounded up), in the tier3 rule, its failure message and the header sum (101 to 108); the three tier3 mutants (20, 29, 101) edit the new text and each still fails its copy of the workflow. `.github/workflows/ci.yml` and every other file are untouched; no stack was started.

**Review.** 6 findings from four layers: 1 patched (the run-results line now records the static-checks and python-unit results), 5 rejected with their reasons in the Review Triage Log; none deferred. Patched counts by verdict: high 0, medium 0, low 1. Follow-up review recommended: false.

**Verification.** `bash ci/tests/package-files.test.sh` rc=0 (38 PASS, no FAIL); `bash ci/static-checks.sh` rc=0; `bash ci/tests/python-unit.test.sh` rc=0 (951 tests). Mutation (new term 6) red, restored.

**Residual risks.** The next story that adds a tier3 term must update the three mutants' text again.
