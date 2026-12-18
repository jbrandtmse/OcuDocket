---
title: 'Story 32.5: Give every kind''s leave-as-is option one path'
type: 'chore'
created: '2026-12-13'
status: 'done'
baseline_revision: '151444d7d2f9e8002cfbef381f4335b4bc82240a'
baseline_commit: '151444d7d2f9e8002cfbef381f4335b4bc82240a'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred:
  - summary: >-
      The per-kind "data unchanged" assertions after ApproveGone have not been seen red: the recorded mutation (the pre-23.2 settle) is caught by the shared failure shape first.
    evidence: |-
      A mutation that lets a gone leave-as-is apply its real plan and write data (outcome still failed) would show whether Differing, MinimumNow, the order and line counts and ChasedCount fail; for the four keep kinds the plan has no operations, so the assertions are expected to hold even then.
    location: >-
      src/OcuDocket/Test/Flow/{StopBuyingPlanTest,ShippingRulePlanTest,MoveSuppliersPlanTest,OrderShortPartsPlanTest,ShortTodayPlanTest}.cls
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** Since Story 23.2 (R-1, U-195), `OcuDocket.Flow.Approve.Recheck` asks the plug-in for the plan of every option, a leave-as-is included, so a leave-as-is whose decision the plug-in no longer returns, or whose plan cannot be worked, fails like any option (spec 23.2 Decided 10). Only short today pins that (`ShortTodayPlanTest` (h)); stop buying `keep`, shipping rule `keep-21`, move suppliers `keep` and order short parts `order-nothing` have no gone-decision test, and U-195's live wording still says other kinds "behave as before" (DW-607, Epic 23 retro F-1/A-1, owner ruling U-197).

**Approach:** No product code changes: the one path already holds in `Approve.cls` (label-based, no kind branch). Prove it for every kind with a tier 2 gone-decision case per kind, through one shared switch and one shared assertion helper in `DecisionPlanCase` (extend, never copy), and list the U-195 wording amendments for the lead.

## Boundaries & Constraints

**Always:** One path: `Approve.Run`/`Recheck` stay kind-agnostic (the only leave-as-is branches are the label's: no amount check, and no executor call when the plan has neither operations nor a record). A gone leave-as-is press: outcome `failed`, changed 1, no executor call, candidate `failed` with cause `action`, exactly one new log entry, `failed`, with no record, the press record `failed` with the sentence `items.failed.decision-action`, and the kind's data unchanged. Gone tests switch with `^OcuDocket.Test("gone")`, kill it right after the Approve, and leave no uncompleted analysis (the teardown `EndRaised` must pass as written; no longer settle, no retry). Tier 2 only on one throwaway `ci/stack.sh` stack of this lane, never slot C. December 11 and 14 figures byte-identical. Constant SQL with `?` parameters.

**Never:** Change `src/OcuDocket/Flow/**`, `python/**`, any catalog under `OcuDocket.Text`, `contract/`, `OcuDocket.Api`, `web/`, `expected/`, the README parts, or any planning artifact (the lead applies the amendments below). Restore the old "Nothing was changed." settle for a gone decision. Make a leave-as-is ask first or carry an amount. Copy `DecisionPlanCase` or paste the gone `Recheck` body into each class. Edit a held file (`held-files.txt`; no file this story names is in it).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Gone, stop buying (DW-607) | record `stop-buying__all` pressed with `keep`; switch set: Recheck asks for subject `zz-gone` | shared failure shape; every stoppable line reads as before (`Differing` 0 against the cancel plan's canons; `Cancelled()` unchanged) | Approve fails, `"the plug-in no longer returns the decision"` |
| Gone, shipping rule (DW-607) | `shipping-rule__all` pressed with `keep-21`; switch set | shared failure shape; `MinimumNow()` still "21" | as above |
| Gone, move suppliers | `move-suppliers__all` pressed with `keep`; switch set | shared failure shape; no row of the move-short plan changed (`Differing` 0), SQL reads every line as before | as above |
| Gone, order short parts | `order-short-parts__all` pressed with `order-nothing`; switch set | shared failure shape; `AllCount` of PurchaseOrder and PurchaseOrderLine and `JournalRows()` unchanged | as above |
| Gone, short today (exists, (h)) | `short-today__PART001` pressed with `oldest-first`; switch set | shared failure shape; `ChasedCount()` 0 | as above |
| Not gone (regression) | each kind's existing leave-as-is Approve test, switch not set | unchanged: applied, settled, today's sentence (keep/keep-21/order-nothing: no executor, "Nothing was changed." entry; oldest-first: executor, record, chase) | none |

</intent-contract>

## Code Map

- `src/OcuDocket/Flow/Approve.cls` -- READ ONLY. `Run` :74-96 (`leaveAsIs` :77 by label; `nothing` :86 = leave-as-is and no record and no operation; executor skipped :92 only then); `Recheck` :136-163 (plan asked for every option :152-157; gone :158 `If 'answer.found Quit "the plug-in no longer returns the decision"`; amount skipped for leave-as-is only :159); `IsLeaveAsIs` :191 reads the label. No kind id appears in `src/OcuDocket/Flow` (grep of the five kinds' option and kind ids: none). Failed path `Fail` :123 -> `Action.Failed` (log effect `log.failed.nothing-changed` "The action failed. Nothing was changed.", press sentence `items.failed.decision-action`).
- `python/ocudocket_io/recompute.py:72-97` `plan` -- READ ONLY. `detect` runs first; a subject it no longer returns answers `found: False` before any kind's `plan` runs, so the kinds' in-plan leave-as-is shortcuts (`stop_buying.py:270`, `shipping_rule.py:225`, `order_short_parts.py:533`, `move_suppliers.py:461-464`, `short_today.py:350-354`) never decide the gone case.
- `src/OcuDocket/Test/Flow/DecisionPlanCase.cls` -- base of the five plan tests (extends `OcuDocket.Test.Api.ShippingRuleCase`; `Who` parameter :31; `Press` :56, `Approve` :240, `Row` :254, `Record` :260; teardown `EndRaised` :90 accepts a record failed with cause `action`). Gets the shared gone helpers and `Entries`/`Newest`.
- `src/OcuDocket/Test/Flow/ShortTodayPlanTest.cls` -- the pattern: XData `CommandSource` :71-102 (gone block :83-86 swaps the record's subject to `PART999`); test (h) `TestAnApproveOfOldestFirstWhoseDecisionThePlugInNoLongerReturnsFailsWithNoChase` :460-479; `Entries` :265, `Newest` :273 (copies); header :1-25; comment :69 (DW-634).
- `src/OcuDocket/Test/Flow/StopBuyingPlanTest.cls` -- XData :45-57 (no Recheck); keep tests :296, :321; helpers `Canons` :125, `Differing` :137, `Cancelled` :171, `Entries` :187 (copy); header :1-18; comment :43-44 (DW-634).
- `src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls` -- XData :57-88 (overrides `AwaitAction` calling `##super`, and `Recompute`); keep test :372; `MinimumNow` :269; no `Entries`/`Newest`; header :1-21; runs in a session of its own (plants a probe, restarts the change item).
- `src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls` -- XData :78-89; keep test :913 (`Prepare`, `Differing`, `Snapshot`, `Compared`, `Revert`, `Noted`); `Entries` :233, `Newest` :241 (copies); comment :76-77 is the DW-634 wording to copy.
- `src/OcuDocket/Test/Flow/OrderShortPartsPlanTest.cls` -- XData :79-90; order-nothing test :595 (`AllCount`, `JournalRows`); `Entries` :334, `Newest` :342 (copies); header :1-28; comment :77-78 (same stale words).
- `src/OcuDocket/Test/Flow/ApproveTest.cls:331,338` -- `Newest`/`Entries` of the whole log (different from the Who-filtered ones; leave as is). `:588` gone case for the test kind's `cancel` (pattern of the failure assertions).

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Test/Flow/DecisionPlanCase.cls` -- add (1) `ClassMethod GoneOf(record As %DynamicObject) As %DynamicObject`: while `^OcuDocket.Test("gone")` is set, a copy of the record whose `subject` is `zz-gone` (a subject no kind returns), else the record itself; (2) `ClassMethod Entries()` and `ClassMethod Newest()` moved here verbatim from the subclasses (Who-filtered count; `ApproveTest.Newest()`); (3) `Method ApproveGone(optionId As %String) As %Boolean`: `Press`, note `Entries()`, set the switch, `Approve`, kill the switch, then assert the shared failure shape (outcome `failed|1`; `^OcuDocket.Test("executor","calls")` empty; `Row(KindUid)` `failed|action`; entries +1; `Newest()` result `failed`, no `record`; `Record(id).Outcome` `failed` with sentence `items.failed.decision-action`); returns whether the outcome assertion held. Update the class header -- one gone helper for every kind (Rule 2).
- `src/OcuDocket/Test/Flow/ShortTodayPlanTest.cls` -- the XData gone block calls `GoneOf` (drop the `PART999` swap); test (h) uses `ApproveGone("oldest-first")` plus its own `ChasedCount()` 0; delete its `Entries`/`Newest` copies; fix comment :69 as MoveSuppliersPlanTest :76-77 words it (DW-634).
- `src/OcuDocket/Test/Flow/StopBuyingPlanTest.cls` -- XData gains a `Recheck` override that only passes `GoneOf(record)` to `##super`; new `TestAnApproveOfKeepWhoseDecisionThePlugInNoLongerReturnsFailsAndChangesNoLine` (canons of the cancel plan before; `ApproveGone("keep")`; `Differing` 0; `Cancelled()` unchanged); delete its `Entries` copy; header gains test (5); fix comment :43-44 (DW-634).
- `src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls` -- XData gains the same one-line `Recheck` override; new `TestAnApproveOfKeep21WhoseDecisionThePlugInNoLongerReturnsFailsAndTheRuleStays21` (`ApproveGone("keep-21")`; `MinimumNow()` "21"); header names it.
- `src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls` -- XData `Recheck` override; new `TestAnApproveOfKeepWhoseDecisionThePlugInNoLongerReturnsFailsAndMovesNothing` (as the keep test :913 for before/after: `Prepare`, `ApproveGone("keep")`, `Differing` 0, `Snapshot`/`Compared` unchanged, `Revert`, `Noted` 0); delete `Entries`/`Newest` copies; header names it.
- `src/OcuDocket/Test/Flow/OrderShortPartsPlanTest.cls` -- XData `Recheck` override; new `TestAnApproveOfOrderNothingWhoseDecisionThePlugInNoLongerReturnsFailsAndOrdersNothing` (`ApproveGone("order-nothing")`; order/line counts and `JournalRows()` unchanged); delete `Entries`/`Newest` copies; header names it; fix comment :77-78 (DW-634 wording).

- [ ] (DW-646, lead at spec gate) `src/OcuDocket/Test/Flow/OrderShortPartsLateTest.cls` repeats about 100 lines of `OrderShortPartsListTest.cls`'s raise, await and clean helpers (`OnBeforeAllTests`, `Restore`, `StateOf`, `IssueOf`, `Pass`, `Waits`, `AwaitTask`, `Features`, `Raise`, `Listed`), copied in Story 32.2 only because the sibling was held by Epic 25. Extract them once (a shared order-short-parts tier 2 base or helper class that both extend or call, Rule 2) so neither class carries the copy; both classes stay green with their own as-of dates (December 11 and December 21) and 0 unfinished analyses.

**Acceptance Criteria:**
- Given each kind's leave-as-is option (stop buying `keep`, shipping rule `keep-21`, short today `oldest-first`, move suppliers `keep`, order short parts `order-nothing`) pressed on a throwaway stack, when its decision is gone under the press (the plug-in no longer returns it) and Approve runs, then it fails like any option with the shared failure shape and the kind's data unchanged (DW-607, Decided 10 for every kind).
- Given `src/OcuDocket/Flow`, when searched for the five kinds' kind ids and leave-as-is option ids, then nothing is found, and `git diff --stat -- src/OcuDocket/Flow python` is empty (one path: the plug-in's `Recheck`, label-based).
- Given each kind's existing leave-as-is Approve test, when it runs on the same stack, then it passes unchanged (not gone: applied and settled as today; never asks first, no amount).
- Given the story ends, when `git diff --exit-code -- expected/` runs, then rc 0 (December 11 and 14 byte-identical).
- Given the five plan classes, when searched, then each of `Entries`/`Newest` is defined once (in `DecisionPlanCase`) and the gone switch's record swap exists once (`GoneOf`).

### Review Findings

Code review, 2026-12-13 (full: Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor). 32 raw findings; 7 entries kept (6 patched, 1 deferred), the rest rejected below. No high, no AD mismatch (AD-9, AD-11, AD-27, AD-28: test-only change, the gone press leaves the candidate failed with cause `action`). Rule 3: exempt (tests only, no user-facing surface).

- [x] [Review][Patch] `DecisionPlanCase`'s doc comments said `Newest` reads the presser's log (it reads the whole log), left the no-executor-call check out of the failure shape, and called zz-gone a subject no kind returns (CandidateKpiFixture's test job returns one) [src/OcuDocket/Test/Flow/DecisionPlanCase.cls:8-12,259-260] -- low, fix-risk low (comments only): corrected.
- [x] [Review][Patch] Tier 1 pin (d) counted only the literal `"zz-gone"`, so a second swap with another subject beside the `GoneOf` call (the pre-story `PART999` block) passed every pin, and it is AC 5's only pin [ci/tests/leave-as-is-one-path.test.sh:42,87-97,161] -- low, fix-risk low: no code line of the five plan tests may read the switch `^OcuDocket.Test("gone")` or set a record's subject; new mutant "a plan class swaps the subject itself".
- [x] [Review][Patch] Tier 1 pin (c) matched the gone line exactly, reason text and indent included, so a reword went red with a message that says a condition was added (over-pin) [ci/tests/leave-as-is-one-path.test.sh:41,79] -- low, fix-risk low: one code line must start `If 'answer.found Quit `.
- [x] [Review][Patch] The script's header and one mutant's name did not match what it does ("one mutant per rule", "Method Entries/Newest", "settles before the plug-in is asked") [ci/tests/leave-as-is-one-path.test.sh:2-16,152] -- low: text corrected.
- [x] [Review][Patch] `OrderShortPartsCase.Features` repeated `ShippingRuleCase.Features` byte for byte [src/OcuDocket/Test/Flow/OrderShortPartsCase.cls] -- low, fix-risk low: the override and its header mention removed; both classes use the inherited method.
- [x] [Review][Patch] The QA line in `## Verification` counted seven mutants; the script ran eight (nine now) [spec `## Verification`] -- low (Rule 19 tracking line): corrected.
- [x] [Review][Defer] The raise and wait helpers `OrderShortPartsCase` now holds once for its two classes (`Pass`, `AwaitTask`, `Waits`, `IssueOf`, `StateOf`) are still byte-identical to `MoveSuppliersListTest`'s and `ShortTodayListTest`'s; `OrderShortPartsPlanTest` keeps its own KPI note, `Restore` and `Clean`; `JournalRows` is copied in three plan tests [src/OcuDocket/Test/Flow/OrderShortPartsCase.cls] -- deferred: pre-existing cross-kind copy, the root cause of DW-621 (routed to 26-3, which moves them to one shared case class); occurrence appended. Medium, fix-risk med, outside this story.

Rejected:
- (Acceptance) `ApproveGone` has no Boolean return though the Tasks give one -- low: the first review removed the unused return; the fix is a spec edit.
- (Acceptance) `OrderShortPartsCase` holds `Listed`, which only the Late class calls -- low, spec-bound: the DW-646 Task names `Listed` among the helpers to extract and the Design Notes record it; a generic reader in the base harms nothing.
- (Acceptance, Edge) the Late marks are now killed in `Prepared`, after ListsCase's preparation has run `Clean` -- low: a stale mark needs a second run of the class in one process after its `OnBeforeAllTests` failed (the manager then skips `OnAfterAllTests`); `ci/tier.sh` and `ci/stack.sh session` give each class a process of its own; the fix adds an override. Rejected before (Blind 8, Edge 4).
- (Acceptance, Blind) `ApproveGone` pins less of the failed path than ApproveTest's gone case (effect text, `Moved`, `LogEntry`, the queued reconcile, the state version) -- low, spec-bound: the Always list fixes the shared shape; `Fail` is option-agnostic and `ApproveTest.TestARecheckThatFailsFailsTheDecisionAfterTheProductCallAndAppliesNothing` pins those five on the same gone line and `Fail`.
- (Acceptance, Verification) the QA script is untracked -- false: QA may not commit; the lead commits it with the story.
- (Acceptance, Verification) the DW-646 checkbox, the `deferred:` frontmatter and the residual risk are stale after QA -- the fix edits build-auto's sections; DW-694 is the lead's to adjudicate (QA saw the per-kind assertions red, `## Verification` QA lines).
- (Verification) AC 4 has no mutation line -- false: AC 4 is the command `git diff --exit-code -- expected/`, recorded n/a; no expected file changed.
- (Verification, Blind) "the same lines read" (move suppliers) and `JournalRows` (order short parts) cannot fail on the gone path -- low, by-design: the matrix and Tasks name them, as the sibling keep tests carry them; the kinds' pinning assertions (`Differing`, `Compared`, `AllCount`) were seen red.
- (Verification) ShortTodayPlanTest (h) asserts an absolute `ChasedCount()` of 0 -- low: the line predates the story; the class's `Clean` (`ClearChased`) sets that state around every test.
- (Edge) a Gate timeout kills the switch before a late Approve runs -- false: the outcome assertion goes red at once.
- (Edge) any other Recheck failure gives the same shape -- false: the AC 1 mutation, conditioned on `'answer.found`, turned all five red, so the gone line is the one reached. Rejected before.
- (Edge) the pressed option could lose its leave-as-is label -- low: the labels are the kinds' own, pinned by their tests and the AC 3 tests; the fix adds a guard.
- (Edge) `Press` returning an empty id gives INVALID OREF -- false: a loud failure. Rejected before.
- (Edge) the stop buying gone test lacks the sibling's "the plan names every line" guard -- low: the keep test in the same class asserts it on the same `PlanOf`, the dataset is owner-fixed, and QA saw "no line changed" red; the fix adds a guard.
- (Edge) a `Prepare` failure in the move suppliers gone test gives UNDEFINED -- false: loud, as in the sibling keep test.
- (Edge, Blind) pins (b) and (c) can be bypassed by a literal label compare or a check in `Action` -- low: the five tier 2 gone tests catch any leave-as-is shortcut (the AC 1 mutation is one); more literal pins add over-pin risk.
- (Blind) the five kinds are listed by hand; `ReraiseTest` and a later kind are not covered -- low: the ACs name the five kinds; Approve's path is label-based, so a later kind takes it; deriving the list from `python/ocudocket/kinds/` would turn another epic's merge red.
- (Blind) `OrderShortPartsCase` sets `Kind` but inherits `KindUid` "shipping-rule__all" -- low: predates the story in both classes; `Raise` is overridden; the one inherited `KindUid` use deletes `shipping-rule__all`, which `RealUids` removes anyway.

## Spec Change Log

## Review Triage Log

### 2026-12-13 - Review pass
- verdicts: 22 findings reported (Blind 8, Edge 6, Verification-gap 8; duplicate claims share a row, 16 rows) - high 0, medium 2, low 10, false 4, maybe-false 0
- findings:
  - `[low]` `[patch]` Blind 1 / Edge 1 / Verification-gap 3: the gone switch is not killed if the Approve raises, and the executor-call assertion relied on each subclass clearing `^OcuDocket.Test` - `ApproveGone` now kills `^OcuDocket.Test("executor","calls")` before the Approve and kills the switch in a Try/Catch.
  - `[low]` `[reject]` Blind 2: kind tests assert different side effects - each asserts what its own kind could change; the AC names the kind's data, not a common list; a wider list adds no failing case.
  - `[low]` `[patch]` Blind 3 / Edge 3 / Verification-gap other 1: `ApproveGone` returns a value no caller uses - the return and the unused `amount` output were removed.
  - `[low]` `[reject]` Blind 4: the one-line `Recheck` override is repeated in five XData blocks - the spec's Tasks ask for exactly that one-line override per class; a shared test-only Approve base is a larger change than the story's intent, and the record swap itself exists once (`GoneOf`).
  - `[low]` `[patch]` Blind 5: stale or misplaced comments - `OrderShortPartsLateTest.Clean` now names `Prepared`; the `ShortUid` comment in `OrderShortPartsListTest` is corrected. The long lines are cosmetic and rejected.
  - `[false]` `[reject]` Blind 6: XData comment claims rewritten - the old "a test record has none" wording was wrong (Press ends the analysis and closes the issue, as `DecisionPlanCase.Press` documents); the new wording is that.
  - `[false]` `[reject]` Blind 7: the base classes could be run as tests - the runner runs classes by the Test methods they hold; `DecisionPlanCase` has the same shape and `ci/tier.sh` counts Test methods from source.
  - `[false]` `[reject]` Blind 8 / Edge 4 / Verification-gap other 3 (rename): a stale marks value could survive - the marks are process-private and `Restore` kills them; each class runs in a session of its own.
  - `[low]` `[reject]` Edge 2: INVALID OREF if `Row` or `Record` finds nothing - the test fails either way, loudly, with the line named.
  - `[false]` `[reject]` Edge 5: the short today plug-in might raise on `zz-gone` - `ocudocket_io.recompute:plan` runs `detect` first and answers `found: False` for a subject it does not return, before any kind's plan runs (Code Map).
  - `[low]` `[reject]` Edge 6: the press sentence assertion holds on this path only - it is the path under test; `Fail` fills the one failure sentence.
  - `[medium]` `[patch]` Verification-gap 1: AC 3 has no `mutation:` line - a mutation of the found leave-as-is path was applied on a stack, observed red in `StopBuyingPlanTest`, restored and green; recorded in `## Verification`. AC 2, 4 and 5 are marked n/a.
  - `[medium]` `[defer]` Verification-gap 2: the per-kind "data unchanged" assertions have not been seen red - deferred (see `deferred:`); the shared failure shape is pinned by the AC 1 mutation.
  - `[low]` `[reject]` Verification-gap 4: the gone failure does not check why it failed - spec-bound (Decided in-stage and the matrix state the one shared shape; AD-9 gives every failure after the product call that shape).
  - `[low]` `[reject]` Verification-gap 5: the DW-646 extraction has no mutation - test infrastructure covered by the green runs of both classes and the 0 and 0 analysis counts; no AC pins it.
  - `[low]` `[reject]` Verification-gap other 2: long comment lines - cosmetic.
  - Intent-alignment audit: descriptive only, no finding. It names the reading implemented (test-only `Recheck` override with a doctored subject, the plug-in genuinely asked about a subject it does not return) and that nothing in the diff itself asserts "no kind branch" (the grep and diff commands do).

## Design Notes

**Leave-as-is paths, kind by kind (measured from source, tree d2426592).** Before Story 23.2: every kind's leave-as-is returned early in `Recheck` (`If ..IsLeaveAsIs(option) Quit ""`), so a gone decision settled with "Nothing was changed.". Today (since 23.2) and after this story, the same for all five: `Run` -> `Recheck` -> `Lists.Decision`, listed, option, press option -> `ocudocket_io.recompute:plan` (gone: fail; error: fail) -> no amount check (label) -> plan.

| Kind | Option (labels) | Plan when found | Path when found | Gone (before 23.2 / today / after) | Gone test (before / after) |
|---|---|---|---|---|---|
| stop buying | `keep` (leave-as-is) | no ops, no record | no executor, entry "Nothing was changed." | settled / fails / fails | none / `StopBuyingPlanTest` new |
| shipping rule | `keep-21` (recommended, cautious, leave-as-is) | no ops, no record | no executor, "You kept the 3-week rule. Nothing was changed." | settled / fails / fails | none / `ShippingRulePlanTest` new |
| short today | `oldest-first` (leave-as-is, can be recommended) | chase ops + pack-list record | executor, record, chase | settled / fails / fails | (h) / (h) on the shared helper |
| move suppliers | `keep` (leave-as-is, can be recommended) | no ops, no record | no executor, entry "Nothing was changed." | (kind added after 23.2) / fails / fails | none / `MoveSuppliersPlanTest` new |
| order short parts | `order-nothing` (leave-as-is; cautious when cautious is not offered; can be recommended) | no ops, no record | no executor, entry "Nothing was changed." | (kind added after 23.2) / fails / fails | none / `OrderShortPartsPlanTest` new |

**Decided in-stage:**
- No `Approve.cls` change: it holds no kind branch, so "one path" is already the code; the story is the proof plus the wording (epic context, "Approve flow").
- U-195's guarantee is not weakened: a gone leave-as-is still never asks first, has no amount, calls no executor and changes no data (its log entry says "The action failed. Nothing was changed."). Only its outcome is failed instead of settled, which is Decided 10 as the owner ruled it for every kind (U-197 A-1, option one); AD-9 rule 2 (a command that fails after the product call leaves the candidate failed, cause `action`).
- A test per kind, not only the two the epic names: the Planner's clause "a test per kind" covers move suppliers and order short parts (both free since Epic 25 merged).
- The gone case only, not "plan cannot be worked": the latter is the line above in `Recheck` (:157), the same failed path, and the 23.2 review rejected a separate test as option-agnostic.
- `Entries`/`Newest` move to the base: `ShippingRulePlanTest` needs them and four identical copies exist (Rule 2).
- Kinds' in-plan leave-as-is shortcuts stay: `detect` gates the plan over the same tables, so they never decide a gone press.

**Decided in-stage (implement, 2026-12-13):**
- DW-646: a new base `OcuDocket.Test.Flow.OrderShortPartsCase` (extends `OcuDocket.Test.Api.ShippingRuleCase`, no test method) now holds what `OrderShortPartsListTest` and `OrderShortPartsLateTest` both carried: the shared parameters (`Kind`, `OrderUid`, `Steps`, `QuietStopBuying`, `IssuePolls`, `TaskPolls`, `OtherKind`, `OtherUid`, `ShortKind`), `OnBeforeAllTests` (KPI note, preparation, declarations), `Restore`, `Clean` (the KPI's issues), `StateOf`, `IssueOf`, `Pass`, `Waits`, `AwaitTask`, `Features`, `Raise` and `Listed`. The one place the two differed (the Late class notes the newest press and log ids before the declarations run) is the hook `Prepared()`, which the Late class overrides; its `Restore` and `Clean` call `##super` and add their own. Each class keeps its own `OnBeforeOneTest` (the Late class quiets two short today decisions and no move suppliers decision; the List class quiets one and the move suppliers one), `RealUids`, and its own tests. The List class had no `Listed` method (its first test walks the served list inline for the object); `Listed` moved to the base from the Late class, and the List test is unchanged. `OrderShortPartsListTest` and `OrderShortPartsLateTest` were not in the held list at implement time (the list names no `Test/Flow` file), so the extraction edits both.
- The gone-test helpers sit in `DecisionPlanCase` as the Tasks say; each test-only command class passes `record` through `##class(OcuDocket.Test.Flow.DecisionPlanCase).GoneOf(record)` (the command class extends `OcuDocket.Flow.Approve`, not the test case, so it names the class).
- `ApproveGone` also asserts the press sentence `items.failed.decision-action`, which the short today test (h) did not assert before; it holds for that kind too.
- DW-634: the stale comment words ("a test record has none") are replaced in `StopBuyingPlanTest`, `ShortTodayPlanTest` and `OrderShortPartsPlanTest` with the move suppliers wording (the issue's analysis has ended before the press).
- Platform fact confirmed on the stack: the compiled method text of `OcuDocket.Flow.Approve.Recheck` in `%Dictionary.MethodDefinition` ends its lines with CR LF, so a mutation or restore that edits it in place must match `$Char(13,10)`, not `$Char(10)`.

**Needs planning change (the lead applies, marker `[AMENDED 2026-12-12, Story 32.5, DW-607]`):**
- `_bmad-output/planning-artifacts/prds/prd-OcuDocket-2026-11-28/prd.md:152` `... marks the late shipment as chased (FR-15)]` -> `... marks the late shipment as chased (FR-15)] [AMENDED 2026-12-12, Story 32.5, DW-607: every kind's leave-as-is option takes the same path as any option; it is applied only while the plug-in still returns its decision and its plan can be worked, otherwise it fails like any option and changes nothing; short today's oldest first marks as chased the shipments the overdue rule marks (Story 32.4)]`
- `_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/EXPERIENCE.md:679` ("Done, leave as is", middle cell) `... the next sentences say what it recorded and marked]` -> `... the next sentences say what it recorded and marked] [AMENDED 2026-12-12, Story 32.5, DW-607: a leave-as-is choice whose decision is gone, or whose plan cannot be worked, fails like any option and shows the "Failed" state]`
- `_bmad-output/planning-artifacts/epics.md:4160` (Story 10.5) `**Then** no data changes, the decision is settled and logged with the result "Recorded", and no amount is checked` -> `**Then** no stock changes, the decision is settled and logged with the result "Recorded", and no amount is checked; its plan is asked of the plug-in like any option's and applied only when it has operations or a record, and a leave-as-is whose decision the plug-in no longer returns, or whose plan cannot be worked, fails like any option [AMENDED 2026-12-12, Story 32.5, DW-607]`
- `_bmad-output/implementation-artifacts/spec-23-2-approve-short-today-record-the-pack-list-and-mark-the-late-s.md:59` `... so every other kind's leave-as-is behaves as before.` -> `... so every other kind's leave-as-is behaves as before. [AMENDED 2026-12-12, Story 32.5, DW-607: except when its decision is gone or its plan cannot be worked: then every kind's leave-as-is fails like any option (Decided 10)]`
- same spec `:298` (Decided 10) `... so their applied path is unchanged.` -> `... so their applied path is unchanged. [AMENDED 2026-12-12, Story 32.5, DW-607: accepted for every kind (U-197); each kind has a gone-decision test]`
- No live copy in the spine (no leave-as-is wording in its Conventions), the PRD addendum, the README parts (their "changes nothing" stays true) or the catalogs. Mockups untouched. Bookkeeping (not a planning text): `sprint-status.yaml` action item `epic-23-retro-item-162-a-1-...` -> done at this story's commit.

**Public text (veto item):** none. No catalog, README or press-answer sentence changes; a gone press answers with the existing `items.failed.decision-action`.

**Governing ADs:** AD-9 (a failed command after the product call leaves the candidate failed, cause `action`), AD-10 (one command, the press names what it rests on), AD-11 (no executor call, no data change on failure), AD-6/AD-7 (the gone case is one the reconciler would withdraw; the failed path queues a reconcile), AD-28 (no change to `contract/`, `OcuDocket.Api`, `web/`).

**Integration ACs:** no new service or module. Consumes: `OcuDocket.Flow.Approve` through the gate, `ocudocket_io.recompute:plan`, the executor fixture. Consumed-by: Story 26.3 (five-decision list test), Story 30.5 (release). Integration rows: the five gone cases run the real Approve on a stack.

**Ledger:** DW-607 is addressed by the matrix's five gone rows and AC 1 to AC 3; DW-634 (wontfix-accepted, reopen_if a story edits the classes) is closed by the comment fixes in Tasks.

**Footprint extensions:** `src/OcuDocket/Test/Flow/{DecisionPlanCase,ShortTodayPlanTest,StopBuyingPlanTest,ShippingRulePlanTest,MoveSuppliersPlanTest,OrderShortPartsPlanTest}.cls` (the story's tests; none held now).

## Verification

**Commands:**
- (loop) `grep -rnE '"(keep|keep-21|oldest-first|order-nothing|stop-buying|shipping-rule|short-today|move-suppliers|order-short-parts)"' src/OcuDocket/Flow` and `git diff --stat -- src/OcuDocket/Flow python expected` -- expected: no output for both.
- (loop) `grep -c 'Method Entries\|Method Newest\|Method GoneOf' src/OcuDocket/Test/Flow/{DecisionPlanCase,ShortTodayPlanTest,StopBuyingPlanTest,ShippingRulePlanTest,MoveSuppliersPlanTest,OrderShortPartsPlanTest}.cls` -- expected: 3 for DecisionPlanCase, 0 for the others.
- (loop) compile check only, no test run: load and compile the six classes on slot C (`server: "ocudocket-slot-c"`, `namespace: "SC"`) -- expected: no error.
- (loop) one throwaway stack, after `docker compose ls -a | grep ocd-epic-32` shows nothing (and after the lead's 32.1 proof stack is gone): `TMPDIR=<tmp>/claude-501/s/251290080426/scratchpad/e32 OCD_STACK_ROOT=<tmp>/claude-501/s/251290080426/scratchpad/e32 bash ci/stack.sh up --name e32v325 > <tmp>/claude-501/s/251290080426/scratchpad/e32/e32-v325-up.log 2>&1; echo rc=$?`, then one `ci/stack.sh session --name e32v325 SC` per class (`timeout: 600000`): `OcuDocket.Test.Flow.StopBuyingPlanTest`, `ShippingRulePlanTest`, `MoveSuppliersPlanTest`, `OrderShortPartsPlanTest`, `ShortTodayPlanTest` -- expected: every Test method passes (methods run = Test methods), the tier 2 uncompleted-analysis count unchanged per class.
- (once) on the same stack, the mutation (below), then the five classes again; restore and rerun one class green; then `bash ci/stack.sh down --name e32v325` -- expected: as recorded; `docker compose ls -a | grep ocd-epic-32` empty.
- (once) `bash ci/static-checks.sh` and `bash ci/tests/python-unit.test.sh` (two calls) -- expected: rc 0 (no Python changed).
- (once) `git diff --exit-code -- expected/` -- expected: rc 0.

**Shared surfaces:** `DecisionPlanCase` (helpers used by all five plan classes; `Entries`/`Newest` now inherited); the switch `^OcuDocket.Test("gone")` (killed by every class's `Clean`/`OnBeforeOneTest`); the tier 2 Test-method count (`ci/tier.sh 2` counts from source: four more). No expected file, catalog, contract or `ci/` list changes. Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Mutation to apply (Rule 19), one per AC:** AC 1: in the stack's `Approve.Recheck`, `If 'answer.found && ..IsLeaveAsIs(option) Set plan = {"operations": []} Quit ""` before the gone line (the pre-23.2 settle) -> the five gone tests red (outcome applied, settled); restore, green. AC 2: grep and diff commands (no mutation). AC 3: existing keep tests unchanged (no mutation). AC 4: `git diff --exit-code -- expected/`. AC 5: grep count (no mutation).

**Mutation lines (Rule 19), measured on the throwaway stack e32v325, 2026-12-13:**
- AC 1 (five gone tests): mutation: in the stack's `OcuDocket.Flow.Approve.Recheck`, inserted `If 'answer.found && ..IsLeaveAsIs(option) Set plan = {"operations": []} Quit ""` before the gone line (the pre-23.2 settle), then ran each gone test alone -> red in all five (`StopBuyingPlanTest.TestAnApproveOfKeepWhoseDecisionThePlugInNoLongerReturnsFailsAndChangesNoLine`, `ShippingRulePlanTest.TestAnApproveOfKeep21WhoseDecisionThePlugInNoLongerReturnsFailsAndTheRuleStays21`, `MoveSuppliersPlanTest.TestAnApproveOfKeepWhoseDecisionThePlugInNoLongerReturnsFailsAndMovesNothing`, `OrderShortPartsPlanTest.TestAnApproveOfOrderNothingWhoseDecisionThePlugInNoLongerReturnsFailsAndOrdersNothing`, `ShortTodayPlanTest.TestAnApproveOfOldestFirstWhoseDecisionThePlugInNoLongerReturnsFailsWithNoChase`: each fails "the Approve of the leave-as-is failed and changed 1" and, for stop buying, the candidate, entry and press assertions too); the method was restored and `StopBuyingPlanTest` rerun green (6 of 6). The tree was untouched (the mutation lived in the stack's compiled class only; `git status` shows no `src/OcuDocket/Flow` change).
- AC 2, AC 4, AC 5: n/a (static checks: grep, `git diff`, count commands; run again after the review patches: all empty, rc 0, 3 and 0).
- AC 3 (existing leave-as-is tests, not gone): mutation: in the stack's `OcuDocket.Flow.Approve.Recheck` (second stack e32v325b, after the review patches), `If 'answer.found Quit` became `If 'answer.found || ..IsLeaveAsIs(option) Quit` (a found leave-as-is fails) -> `StopBuyingPlanTest` red in `TestAnApproveOfKeepIsAppliedChangesNoLineSettlesTheRecordAndWritesOneEntry` and `TestAnApproveOfKeepWhoseSettleWriteFailsIsAppliedAndTheErrorIsInTheEventLog` (the Approve is not applied, the decision is not settled); restored, the class green again (6 of 6). A first mutation, `Set nothing = leaveAsIs && ...` made `Set nothing = 0`, left the keep tests green (the executor fixture records no call for an empty plan), so it is not evidence for any AC.

**Runs on e32v325 (one class per call, fresh stack, after the last code patch).** Uncompleted analyses before and after, then methods run and failed: `StopBuyingPlanTest` 0/0, 6 run, 0 failed; `ShippingRulePlanTest` 0/0, 8, 0; `ShortTodayPlanTest` 0/0, 8, 0; `MoveSuppliersPlanTest` 0/0, 16, 0; `OrderShortPartsPlanTest` 0/0, 9, 0; `ReraiseTest` (the other direct subclass of `DecisionPlanCase`) 0/0, 17, 0; `OrderShortPartsListTest` 0/0, 2, 0; `OrderShortPartsLateTest` 0/0, 3, 0. Methods run equal the Test methods of each class. `bash ci/static-checks.sh` rc 0. `git diff --exit-code -- expected/` rc 0. `git diff --stat -- src/OcuDocket/Flow python expected` empty. Compile check of the nine classes on slot C (SC): success.

**Runs after the review patches (second throwaway stack e32v325b, fresh, one class per call).** Uncompleted analyses before and after, methods run and failed: `StopBuyingPlanTest` 0/0, 6, 0; `ShippingRulePlanTest` 0/0, 8, 0; `ShortTodayPlanTest` 0/0, 8, 0; `MoveSuppliersPlanTest` 0/0, 16, 0; `OrderShortPartsPlanTest` 0/0, 9, 0; `ReraiseTest` 0/0, 17, 0; `OrderShortPartsListTest` 0/0, 2, 0; `OrderShortPartsLateTest` 0/0, 3, 0. The AC 3 mutation then ran on that stack (see above) and was restored (no `MUT` text left in the compiled `Approve`; `StopBuyingPlanTest` green again). `bash ci/static-checks.sh` rc 0; `bash ci/tests/python-unit.test.sh` rc 0 (1731 tests); `git diff --exit-code -- expected/` rc 0; `git diff --stat -- src/OcuDocket/Flow python` empty; greps as above. Both stacks are down; `docker compose ls -a | grep ocd-epic-32` is empty.

**QA stage (2026-12-13, one throwaway stack q325, one class or method per call; the stack's loaded `OcuDocket.Flow.Approve.Recheck` was mutated and the stack restored with `ci/stack.sh restore` after each, never the tree).**
- (QA) `ci/tests/leave-as-is-one-path.test.sh` (new, tier 1, hermetic; run by the static job's glob of `ci/tests/`): pins AC 2 (no kind id or option id of the five kinds in quotes under `src/OcuDocket/Flow/`; `Approve.cls` reads the leave-as-is label in exactly two places; the gone line of `Recheck` is unconditioned) and AC 5 (`Entries`, `Newest` and `GoneOf` defined once in `DecisionPlanCase`; `zz-gone` written once in it and the five plan tests; each plan class presses its leave-as-is through `ApproveGone` and passes the record through `GoneOf`). The repository passes and each of its eight mutants (on a temporary copy) goes red with the named pin (nine after the code review, below).
- mutation (AC 2, QA): in a temporary copy of the tree, `Approve.cls` gains `If option = "keep-21" Quit` -> `leave-as-is-one-path.test.sh` red "no Flow file names a kind or option id of the five kinds"; and the unconditioned gone line given a leave-as-is condition -> red "Recheck fails a decision the plug-in no longer returns, with no condition".
- mutation (AC 5, QA): a second `"zz-gone"` in `MoveSuppliersPlanTest`, and an `Entries` copy in `StopBuyingPlanTest`, in a temporary copy -> `leave-as-is-one-path.test.sh` red with the pins "the subject zz-gone is written once ..." and "only DecisionPlanCase defines Entries".
- mutation (AC 1, shared failure shape, QA): in the stack's `Approve.Recheck`, `If 'answer.found && ..IsLeaveAsIs(option) Set plan = {"operations": []} Quit ""` inserted before the gone line (the pre-23.2 settle) -> all five gone tests red at the shared assertions (outcome `failed|1`, candidate `failed|action`, failed entry with no record, press failure sentence); restored.
- mutation (AC 1, "data unchanged", DW-694, QA): in the stack's `Approve.Recheck`, the gone line became a block that, for the kind named by `record.kind`, works the plan of a data-changing option for the real subject (`$Piece(uid, "__", 2)`: stop buying `cancel`, shipping rule `relax-14`, move suppliers `move-short`, order short parts `full-order`, short today `oldest-first`), applies it through `..Execute`, kills `^OcuDocket.Test("executor","calls")`, and still returns "the plug-in no longer returns the decision". The shared failure shape stays green, so only the kind's own data assertions go red: `StopBuyingPlanTest` "no line changed" and "and no line reads Cancelled that did not"; `ShippingRulePlanTest` "the setting still reads 21"; `MoveSuppliersPlanTest` "no row of the plan changed" and "SQL reads every line as before"; `OrderShortPartsPlanTest` "no order or line was created"; `ShortTodayPlanTest` "no shipment is chased". Each run restored with `ci/stack.sh restore` (11 s); the marker was gone from the compiled `Recheck`. Not seen red by it: "the same lines read" (`MoveSuppliersPlanTest`: the plan moves lines, it creates none) and `JournalRows()` unchanged (`OrderShortPartsPlanTest`: the applied plan did not move the journal count at the check; the order and line counts carry that test).
- mutation (AC 1, executor not called, QA): the same block without the Kill of the executor calls -> `StopBuyingPlanTest` red at "keep: the executor was not called" besides the two data assertions.
- mutation (AC 3, QA): in the stack's `Approve.Recheck`, `If 'answer.found Quit` became `If 'answer.found || ..IsLeaveAsIs(option) Quit` (a found leave-as-is fails) -> the five existing leave-as-is Approve tests red (`StopBuyingPlanTest.TestAnApproveOfKeepIsAppliedChangesNoLineSettlesTheRecordAndWritesOneEntry`, `ShippingRulePlanTest.TestTheKeepAnswerIsTheQuotedSentenceAndNothingChanges`, `MoveSuppliersPlanTest.TestAnApproveOfKeepCallsNoExecutorAndSaysNothingWasChanged`, `OrderShortPartsPlanTest.TestAnApproveOfOrderNothingCallsNoExecutorChangesNoOrderAndKeepsItsEntry`, `ShortTodayPlanTest.TestAnApproveOfOldestFirstALeaveAsIsGoesThroughTheExecutorAndRecordsItsPackList`); restored.
- mutation (AC 4, QA): n/a: `git diff --exit-code -- expected/` is a command, not a test; the story changes no `expected/` file.
- Runs on q325 before any mutation (one class per call; uncompleted analyses before/after; methods run, failed): `StopBuyingPlanTest` 0/0, 6, 0; `ShippingRulePlanTest` 0/0, 8, 0; `ShortTodayPlanTest` 0/0, 8, 0; `MoveSuppliersPlanTest` 0/0, 16, 0; `OrderShortPartsPlanTest` 0/0, 9, 0. After the last restore `StopBuyingPlanTest` (6, 0) and `ShortTodayPlanTest` (8, 0) green again. `bash ci/static-checks.sh` rc 0 with the new file; `bash ci/tests/leave-as-is-one-path.test.sh` rc 0. The tree holds only the new file (`git status --short`); `docker compose ls -a | grep ocd-epic-32` is empty.

**Code review (2026-12-13, after the review patches).**
- mutation (AC 5, code review): in a temporary copy of `src/OcuDocket/`, `ShortTodayPlanTest`'s `Recheck` gained `If $Data(^OcuDocket.Test("gone")) Do record.%Set("subject", "PART999")` before its `##super` call (the pre-story swap, beside `GoneOf`) -> the QA version of the pins stayed green (rc 0); the patched pins go red "only DecisionPlanCase swaps the subject under the gone switch: ShortTodayPlanTest.cls:85". The script carries it as the mutant "a plan class swaps the subject itself".
- pin (c) no longer over-pins: the gone line's reason reworded in a temporary copy (`Quit "the plug-in does not return the decision now"`) -> the QA version went red "Recheck fails a decision the plug-in no longer returns, with no condition"; the patched version is green. The mutant "a gone leave-as-is passes the gone line" (a leave-as-is condition added to that line) still goes red.
- Runs: `bash ci/tests/leave-as-is-one-path.test.sh` rc 0 (the repository and its nine mutants). One fresh throwaway stack e32cr325 (attempt=1), one class per session; uncompleted analyses before/after/after the 90 s settle, then methods run of Test methods and failed: `OrderShortPartsListTest` 0/0/0, 2 of 2, 0; `OrderShortPartsLateTest` 0/0/0, 3 of 3, 0; `StopBuyingPlanTest` (runs the patched `DecisionPlanCase`, comments only) 0/0/0, 6 of 6, 0. The stack is down; `docker compose ls -a | grep ocd-epic-32` is empty. `bash ci/static-checks.sh` rc 0; `bash ci/tests/python-unit.test.sh` rc 0 (1731 tests); `git diff --stat 151444d7 -- src/OcuDocket/Flow python expected contract web` empty.

## Auto Run Result

Summary: every kind's leave-as-is has a gone-decision test through one shared switch (`DecisionPlanCase.GoneOf`) and one shared assertion helper (`ApproveGone`); no product code changed. The raise, wait and clean helpers that `OrderShortPartsLateTest` copied are now in `OrderShortPartsCase`, shared with `OrderShortPartsListTest` (DW-646).

Files changed (all under `src/OcuDocket/Test/Flow/`): `DecisionPlanCase.cls` (GoneOf, Entries, Newest, ApproveGone), `StopBuyingPlanTest.cls`, `ShippingRulePlanTest.cls`, `MoveSuppliersPlanTest.cls`, `OrderShortPartsPlanTest.cls` (a gone test and a `Recheck` override each; copies of Entries/Newest removed; DW-634 comments fixed), `ShortTodayPlanTest.cls` (test (h) on the shared helper), `OrderShortPartsCase.cls` (new base), `OrderShortPartsListTest.cls` and `OrderShortPartsLateTest.cls` (extend it).

Review: 22 findings from four layers; patches applied 4 groups (switch kill and executor reset, unused return, stale comments, AC 3 mutation line), deferred 1 (medium, unverified: the per-kind "data unchanged" assertions not seen red), rejected the rest with reasons in the triage log. Patched counts: medium 1, low 3. Follow-up review recommended: false.

Verification: see `## Verification` (both stacks, mutation lines, static checks, python unit, expected diff).

Residual risks: the data-unchanged half of AC 1 is pinned by assertions never seen red (deferred). Platform fact: `Approve.Recheck`'s method text in `%Dictionary.MethodDefinition` has CR LF line ends, so an in-place edit must match `$Char(13,10)` when it spans lines; a single-line text replace works. Footprint extensions: the six test classes named above plus `OrderShortPartsCase`, `OrderShortPartsListTest` and `OrderShortPartsLateTest` (all `src/OcuDocket/Test/Flow/`, none held).

Status: done
Blocking condition: none
