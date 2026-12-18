---
title: 'Leave out an order-short-parts cautious option that would order nothing'
type: 'bugfix'
created: '2026-12-12'
status: 'done'
baseline_revision: '09ea64801c42adc64f8e875270760be8f93bf161'
baseline_commit: '09ea64801c42adc64f8e875270760be8f93bf161'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** As of December 18 to 31 the order short parts decision still offers its cautious option although it orders 0 units for $0.00; approving it settles the decision as "You ordered what is needed through December 31..." and the decision is spent until a reset (DW-624).

**Approach:** The kind leaves the cautious option out of the item when it would order 0 units or the same units as the full order; "Order nothing" stays and then also carries the `cautious` label. When it is left out because no short day through the month end can be covered by an order placed on the as-of date, "Order nothing" carries one note that says so, with the engine's first coverable short day and the month end. A press for `cautious` is then refused at every layer and never settles the decision (owner answer U-208).

## Boundaries & Constraints

**Always:**
- Extend the kind's own option builder `_options` and `_worked` in `python/ocudocket/kinds/order_short_parts.py` and its catalog `OcuDocket.Text.OrderShortParts` (Rule 2). Option ids and product numbers stay fixed: `full-order` 1, `cautious` 2, `order-nothing` 3 (product numbers need not be contiguous: `items._Check.options` and `Shape.RecordTexts` accept 1 and 3).
- The rule is judged on totals: the cautious option is offered only when `0 < cautious units < full units`. Since each part's cautious quantity is never above its full quantity, this is the same as "part by part" (every part 0, or every part equal).
- The note's dates come from the rules core: `coverFrom` is the earliest `workedFrom` (`ordering.order_by_date`, engine) of the ordered parts; `through` is the kind's existing month end (`_through`, the same date the cautious option already names). No date is worked in the catalog, the API or the web.
- Exactly one option is recommended (PRD FR-5): full-order when its cost is less than the money at risk; otherwise cautious when it is offered; otherwise order-nothing (labels `recommended`, `cautious`, `leave-as-is`), served with its own new `.short` and `.reason` keys. PRD FR-5 needs exactly one recommended option.
- December 11 and December 14 keep three options and byte-identical figures (measured below: the cautious option orders 2,014 of 15,230 and 968 of 13,785 units). Never adjust data or `expected/` files; a moved figure is a HALT `blocked` with old and new values.
- New public text passes the public-text review (plain, US spelling, claims only what holds) and is recorded as veto items below.

**Never:**
- No edit to `contract/`, `OcuDocket.Api`, `web/`, `python/ocudocket/engine/**`, `Flow/Shape.cls`, `Flow/Approve.cls` (AD-28: a kind change adds nothing there; the existing API and Approve checks already refuse an option the stored item lacks).
- No edit to held files: `OrderShortPartsListTest.cls`, `OrderShortPartsPlanTest.cls`, `DecisionPlanCase.cls`, `ApproveTest.cls`, `python/tests/test_reference_figures.py`, `FigureGateTest.cls`, `ci/readme.py`, `Core/Config.cls`, planning artifacts. No new class subclasses a held class.
- No new `expected/` file (none for December 18 to 31): `FigureGateTest`'s pinned list is unchanged.
- No note in the "same units as full" case or the rounds-to-0 case (see Design Notes).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Friday and Monday unchanged | supplied, as-of 2026-12-11 and 2026-12-14 | Options full-order, cautious, order-nothing [1,2,3], labels as today, no option note; every figure equals `expected/supplied/<date>/order-short-parts.json` | none |
| Late December (DW-624) | supplied, every as-of 2026-12-18 .. 2026-12-31 | Options full-order [recommended], order-nothing [cautious, leave-as-is] with params `through` 2026-12-31 and `coverFrom` = earliest engine `workedFrom` (2027-01-01 on the 18th, 2027-01-03 on the 19th, 2027-01-04 on the 21st) and notes [`order-short-parts.note.no-cautious`]; no `cautious` option | none |
| Same units as full | fixture: `_through` returns the horizon, as-of 2026-12-11 | cautious left out; order-nothing labelled cautious; no note | none |
| Rounds to 0 with a coverable day in the month | fixture: a part's peak through the month end below half a unit | cautious left out; no note (its first coverable short day is not after the month end) | none |
| Costly and late | PO line values x10, as-of 2026-12-21 | full-order not recommended; order-nothing labels [recommended, cautious, leave-as-is], reason renders "The full order costs ..., not less than the ... it protects."; figure `recommended` = 3 | none |
| Kind plan of a left-out option | `plan(..., "cautious")` as-of 2026-12-21 | raises ValueError naming the option and the as-of date | caller's failed path; never an empty plan |
| Plug-in plan of a left-out option | `plugins.plan(..., "cautious")` as-of 2026-12-21 | raises PluginError before the kind's plan runs | as above |
| Press over the API (DW-624) | stack, as-of 2026-12-21, POST `/v1/decisions/order-short-parts__all/approve` `{"optionId":"cautious","amountShown":"0.00"}` | 400 `invalid-request`; no press record; record still open and listed; no purchase order or line created; no log entry | refused before the product is called |

</intent-contract>

## Code Map

- `python/ocudocket/kinds/order_short_parts.py` -- the kind. `_worked` (:205-294) builds `parts`, `full`, `cautious`, `recommended`; `_recommended` (:199); `_options` (:419-455) always lists three today; `plan` (:495-515) accepts `cautious` on any date (returns an empty plan when every part's cautious is 0, the DW-624 settle); `figures` (:524-565) puts `recommended` 1|2 and the `cautious.*` and per-part `.cautious`/`.cautious-cost` figures. Module doc (:1-70) states the three options and must be updated (contract, not history).
- `python/ocudocket/engine/ordering.py:67-78` `order_by_date` -- READ ONLY: `workedFrom` = first short day on or after as-of + lead days; the note's `coverFrom`.
- `src/OcuDocket/Text/OrderShortParts.cls` -- the catalog; add `note.no-cautious`, `option.order-nothing.short`, `option.order-nothing.reason`; update the class doc (it says "the three options"). Not in the epic footprint list, not held: footprint extension.
- `python/ocudocket/items.py:339-381` `_Check.options` -- READ ONLY: needs >=1 option, unique ids and product numbers, exactly one `recommended`; per-option `notes` slot (:90, :376).
- `src/OcuDocket/Flow/Shape.cls` -- READ ONLY: `OptionsOf` (:700-722) renders option `notes` with the option's params merged with the item's (`NotesOf` :798); a `recommended` option needs `<kind>.option.<id>.reason`, and the list row uses `.short` (:486). `RecordTexts` (:534-556) writes one product scenario per stored option.
- `src/OcuDocket/Api/Decisions.cls:97-102` `Pressed` -- READ ONLY: `OptionOf` on the stored item; an id it lacks answers `invalid-request` before any press record or product call.
- `src/OcuDocket/Flow/Approve.cls:136-163` `Recheck` -- READ ONLY: "the decision has no option" and `ocudocket_io.recompute:plan` errors take the failed path (not reachable from the screen once the item lacks the option).
- `python/ocudocket/plugins.py:276-314` -- READ ONLY: `plan` checks the option against `_option_ids` of the fresh `detect`, raising `PluginError`.
- `python/tests/test_order_short_parts.py` -- tier 1 (not held): `FridayTest`/`MondayTest` (`DATES`), `EdgeTest`, `PlanTest`; `changed()` fixture; `test_a_full_order_that_costs_at_least_the_money_at_risk_recommends_the_cautious_option` (:397) is the costly fixture to reuse at 2026-12-21.
- `python/tests/test_order_short_parts_catalog.py:180` -- the exact catalog key set (`wanted`) and placeholder scope (:194); add the late and costly-late items' keys.
- `python/tests/test_readme_order_short_parts.py:86-102` -- pins the README part's phrases; add the new sentence's phrase.
- `docs/readme/39-order-short-parts.md` -- "### The options" (:9-15): add the sentence below.
- `src/OcuDocket/Test/Flow/OrderShortPartsListTest.cls` -- READ ONLY (held by Epic 25): the pattern for a tier 2 class on the real kind (`Extends OcuDocket.Test.Api.ShippingRuleCase`, `Steps = "0 1 2a 3"`, `QuietStopBuying`, `Raise`, `Pass`/`AwaitTask`, `Clean`). `OcuDocket.Test.Api.ListsCase` sets `^OcuDocket.Config("asOf")` from `Parameter AsOf` and puts it back; `Capture.Dispatch(url, "POST", .status, .type, body, channel)` presses through the router (as `DecisionsAreaTest.cls:312`).
- `expected/supplied/2026-12-11/order-short-parts.json`, `expected/supplied/2026-12-14/order-short-parts.json` -- READ ONLY; must stay byte-identical.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/kinds/order_short_parts.py` -- in `_worked`, add to `cautious` `offered` (`0 < units < full units`) and, when not offered and every ordered part's `workedFrom` is after `through`, `coverFrom` (earliest `workedFrom` of the ordered parts), else None; `_recommended` takes whether cautious is offered and returns full-order, cautious or order-nothing; `_options` leaves the cautious option out when not offered, gives order-nothing the `cautious` label then (label order `recommended`, `cautious`, `leave-as-is`), and, when `coverFrom` is set, params `through` and `coverFrom` (`items.date`) and notes `[order-short-parts.note.no-cautious]`; `plan` raises ValueError naming the option and the as-of date when `cautious` is asked and not offered; `figures` puts `recommended` 1, 2 or 3 and leaves out every `cautious.*` and per-part `.cautious`/`.cautious-cost` figure when the option is not offered; update the module doc -- the DW-624 fix (U-208).
- `src/OcuDocket/Text/OrderShortParts.cls` -- add the three entries of Design Notes; update the class doc -- catalog-only strings (AD-15).
- `python/tests/test_order_short_parts.py` -- new class `LateDecemberTest` (and fixture tests) for every matrix row at tier 1: for each as-of 2026-12-18..31 the option ids, labels, recommended, the note key and its two date params (`coverFrom` checked against the engine's `ordering.order_by_date`, and after `through` on every one of those days); `plan` and `plugins.plan` refuse `cautious`; the figures name no cautious figure; same-units, rounds-to-0 and costly-late fixtures; Friday and Monday keep three options and no option note -- DW-624 and condition 2.
- `python/tests/test_order_short_parts_catalog.py` -- add the late item (2026-12-21) and the costly-late item to `wanted` and the placeholder scope; assert the rendered note equals the Design Notes words with the dates of the 21st and the order-nothing reason renders with its figures -- exact key set.
- `docs/readme/39-order-short-parts.md` -- add the README sentence of Design Notes after the "Order nothing" bullet; `python/tests/test_readme_order_short_parts.py` -- add its phrase to the pinned list -- condition 4 (README part).
- `src/OcuDocket/Test/Flow/OrderShortPartsLateTest.cls` (new) -- tier 2 on a stack: `Extends OcuDocket.Test.Api.ShippingRuleCase`, `Parameter AsOf = "2026-12-21"`, steps 0 1 2a 3, the other real decisions quiet, removes what it writes, waits on the issue's workflow task like the sibling. Test 1: one recompute and reconcile raise `order-short-parts__all` with an issue; the served decision has options `full-order`, `order-nothing` only, order-nothing labels `cautious|leave-as-is` and one note equal to the catalog text rendered with 2026-12-31 and the engine's `coverFrom` (read through `Rules.Bridge`), and no cautious. Test 2: POST approve `{"optionId":"cautious","amountShown":"0.00"}` through `Capture.Dispatch` answers 400 `invalid-request`; no `OcuDocket_Store.Press` row for the uid; the record is still open and listed; no `PurchaseOrder`/`PurchaseOrderLine` row whose uid starts with the candidate's created-uid prefix; no log entry for the uid -- condition 2, "no press can settle" where the press happens.

**Acceptance Criteria:**
- Given the supplied dataset as of any day from December 18 to 31, 2026, when the decision is built, then it offers "Order the full shortfall" and "Order nothing" only, "Order nothing" is labelled cautious and leave-as-is, and its one note reads the Design Notes sentence with December 31, 2026 and the engine's first coverable short day (tier 1, and tier 2 as served).
- Given an as-of date on which the cautious option would order the same units as the full order, or would round to 0 units while a short day in the month can be covered, when the decision is built, then the cautious option is left out and no note is shown.
- Given the decision as of December 21, 2026 on a stack, when `cautious` is pressed through the API with amount "0.00", then the API answers 400 `invalid-request`, writes no press record, creates no order, writes no log entry, and the decision stays open and listed; and the kind's `plan` and `plugins.plan` refuse `cautious` for that date.
- Given a late-December as-of date on which the full order costs at least the money at risk, when the decision is built, then "Order nothing" is the one recommended option, with its reason and short form from the catalog, and the figure `recommended` is 3.
- Given the fresh-install figures for December 11 and December 14, when the story ends, then `expected/` is unchanged (`git diff --exit-code -- expected/`) and every figure test of both dates passes; a moved figure is a HALT `blocked` to the Planner.
- Given the README part, when `ci/readme.py` checks it with step 3 on, then every marker still matches and the new sentence is present (pinned).
- Given the Needs-planning-change list below, when the lead applies it, then every live copy that says the cautious option is always offered carries the amendment marker; mockups are untouched (lead's task, not the implement stage's).

### Review Findings

Code review 2026-12-12 (full review, four layers: Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor; diff `09ea6480..HEAD`, `_bmad-output/` left out). 35 raw findings: 15 entries after grouping (high 0, medium 4, low 11) and 7 rejected. 14 patched in this pass, 1 routed (DW-646).

- [x] [Review][Patch] [med] The tier 2 class did not quiet the short today decision of PART004, which the recompute raises as of December 21 but not December 11; its issue and analysis stayed open across both tests (copied December 11 list; E12 A-7) [src/OcuDocket/Test/Flow/OrderShortPartsLateTest.cls:41,60,80] -- `ShortUids` quiets PART001 and PART004 in `OnBeforeOneTest`; `RealUids` lists PART004. Fix-risk low. (blind-hunter+edge-case-hunter+verification-gap)
- [x] [Review][Patch] [med] The press and log assertions compared with 0, which depends on state the class did not create, and nothing removed the press records and log entries a press writes (Rule 19 hermeticity) [src/OcuDocket/Test/Flow/OrderShortPartsLateTest.cls:65,110,300] -- test 2 compares before and after only; test 1's "the raise wrote no press record" (it could not fail) is gone; `Clean` removes the decision's press records and log entries newer than marks taken in `OnBeforeAllTests`, and the press nodes. Fix-risk low. (verification-gap+edge-case-hunter+blind-hunter)
- [x] [Review][Patch] [med] No test pressed an option through the product while the options are numbered 1 and 3 (a first for any kind; `completeissueworkflow` is deployed without source) [src/OcuDocket/Test/Flow/OrderShortPartsLateTest.cls:319] -- new third test: as of December 21, order-nothing keeps product number 3, the POST answers 200 applied, the record is settled and no longer listed, one log entry, no order or line, the queued reconcile settled. Fix-risk med. (blind-hunter+verification-gap)
- [x] [Review][Defer] [med] Rule 2: `OrderShortPartsLateTest` repeats about 100 lines of `OrderShortPartsListTest`'s raise, await and clean helpers [src/OcuDocket/Test/Flow/OrderShortPartsLateTest.cls; src/OcuDocket/Test/Flow/OrderShortPartsListTest.cls] -- deferred: the copy is forced (the sibling is held by Epic 25; no class may subclass a held one) and its reason is sound; routed owner=burndown as DW-646 (extract one base both classes extend once Epic 25 merges). Fix-risk low. (reviewer)
- [x] [Review][Patch] [low] Doc comments misstated when the no-cautious note is shown: the catalog class doc said order-nothing carries it whenever the cautious option is left out; the module doc said never in the same-units case [src/OcuDocket/Text/OrderShortParts.cls:6-9; python/ocudocket/kinds/order_short_parts.py:20-22] -- both now state the rule `_cover_from` applies. (acceptance-auditor+edge-case-hunter+blind-hunter)
- [x] [Review][Patch] [low] `plan`'s docstring did not list the new refusal of a cautious option that is not offered [python/ocudocket/kinds/order_short_parts.py:529] (acceptance-auditor+blind-hunter)
- [x] [Review][Patch] [low] British spelling "labelled" in the new class's doc and an assertion message [src/OcuDocket/Test/Flow/OrderShortPartsLateTest.cls:5,284] -- "labeled". (acceptance-auditor)
- [x] [Review][Patch] [low] The tier 1 helper `cover_from` took every short part, not the priced parts the kind can order [python/tests/test_order_short_parts.py:853] -- filters on `stock.unit_prices`. (acceptance-auditor+edge-case-hunter+blind-hunter)
- [x] [Review][Patch] [low] The tier 2 count helpers read a failed SQL statement as 0 [src/OcuDocket/Test/Flow/OrderShortPartsLateTest.cls:218,228] -- they throw the SQL error. (acceptance-auditor+edge-case-hunter)
- [x] [Review][Patch] [low] `_cover_from`'s strict "after the month end" was not tested at the month end itself [python/tests/test_order_short_parts.py:964] -- one assertion added; mutation recorded under Verification. (verification-gap)
- [x] [Review][Patch] [low] AC 3's "creates no order" clause cannot fail on this dataset (the cautious plan is empty even if a press were accepted) -- recorded under Verification; AC 3's pin is the 400, the press record and the open state. (verification-gap)
- [x] [Review][Patch] [low] `EdgeTest` repeated the new `costly_data()` fixture inline [python/tests/test_order_short_parts.py:398] -- it calls `costly_data()`. (blind-hunter)
- [x] [Review][Patch] [low] `EdgeTest`'s basket-words fixture held a cautious option offered with 0 units, a state the rule cannot produce [python/tests/test_order_short_parts.py:471] -- 1 of 2 units. (verification-gap)
- [x] [Review][Patch] [low] U-130: two statements built their table name by concatenation [src/OcuDocket/Test/Flow/OrderShortPartsLateTest.cls:110,249] -- each picks one of two constant statements. (reviewer)
- [x] [Review][Patch] [low] `## Verification` lost the `Shared surfaces:` line at the finalize commit, and AC 2's "left out" clause had no mutation line -- restored and recorded (Rule 19). (reviewer+verification-gap)

**Rejected:**
- `false` (edge-case-hunter) cautious offered when an ordered part's worked-from day is the day after the month end and the month end is short: the rule is U-208's (0 < units < full units) and in that case the cautious order orders the need carried at the month end, which is something.
- `false` (blind-hunter) `order-short-parts.issue.text` names the month-end order: the sentence says which choices decide the revenue not built, not which options are offered; on December 18 to 31 the month-end order and ordering nothing are the same 0 units, so it still holds.
- `low` (blind-hunter) the per-part `.cautious` and `cautious.through` figures are left out while `fact.part` still says "{cautious} of them by {through}": the spec's Design Notes rule that no figure names an option the decision does not offer; the served sentence ("0 of them by ...") is true, and no expected file exists for those dates. The fix would edit the spec.
- `low` (blind-hunter) the product numbers are written in `_options` and again in `figures`: the spec fixes them (1, 2, 3) and tests pin both; a shared mapping adds indirection for no reachable failure.
- `low` (acceptance-auditor) the tier 2 class holds 2027-01-04 as a constant where the task said "read through Rules.Bridge", and the Spec Change Log does not record it: the tier 1 test pins the day to the engine for all 14 late days and test 1 checks that a served fact names the same day; recording it is a spec edit (the lead's).
- `low` (acceptance-auditor) the spec's Review Triage Log was truncated by the implement finalize commit 285aca68 (1 of 21 rows): the fix edits the spec under review; reported to the lead.
- `false` (acceptance-auditor) AC 7 has no amendment markers yet: the planning-text list is the lead's task after this review (spec AC 7, the stage prompt).

## Spec Change Log

## Review Triage Log

### 2026-12-12 - Review pass
- verdicts: 21 rows - high 0, medium 1, low 16, false 4 (the rows below carry each verdict); routes: patch 5, reject 16, defer 0
- findings:
  - `[low]` `patch` Blind Hunter: spec body `Status:` line still `ready-for-dev` - rewritten at finalize in `## Auto Run Result

Status: done
Blocking condition: none

Summary: the order short parts kind leaves out its cautious option when it would order 0 units or the full order's units; "Order nothing" then carries the cautious label and, when no short day through the month end can be covered, one note naming the month end and the first coverable short day (DW-624, U-208). `plan` refuses a left-out cautious option; the API and plug-in refuse it by its absence from the stored item.

Files changed: `python/ocudocket/kinds/order_short_parts.py` (offered rule, `_cover_from`, `_recommended`, `_options`, `plan`, `figures`, module doc); `src/OcuDocket/Text/OrderShortParts.cls` (note and order-nothing short and reason, class doc); `docs/readme/39-order-short-parts.md` (the spec's sentence); `python/tests/test_order_short_parts.py`, `python/tests/test_order_short_parts_catalog.py`, `python/tests/test_readme_order_short_parts.py` (tier 1 and catalog pins); `src/OcuDocket/Test/Flow/OrderShortPartsLateTest.cls` (new, tier 2, 2 tests).

Review: 21 findings reported; 5 patched (stale status line, `any` vs `all` test, absolute press count, December 15 to 17 test, doc wrapping), 0 deferred, 16 rejected with reasons in the triage log. Patched by verdict: medium 1, low 4. Follow-up review recommended: false.

Verification: see the implementation run record and its review-pass additions (loop lines OK, python-unit 1544 tests rc=0, static checks rc=0, stack tier 2 classes and tier 3 script green, no ocd-epic-32 project left). `expected/` unchanged.

Residual risks: the tier 2 test holds the first coverable short day as a constant (recorded deviation); the lead applies the planning-text list and files the public-text veto items.

## Design Notes

**Measured on the merged code (tier 1, `_worked` over the supplied dataset, feature head b0c2deba plus bookkeeping):** December 11: cautious 2,014 units ($6,545.50) against full 15,230 ($55,322.50); December 14: cautious 968 ($3,146.00) against full 13,785 ($50,127.50). Neither is 0 nor equal, so the rule leaves both dates' option sets and figures unchanged (no HALT). December 15 to 17: cautious 619, 259 and 11 units (offered). December 18 to 31: cautious 0 on every day, full order recommended on every day (full cost below the money at risk). On every day from December 18 to 31 no part is short on any day through December 31 (both parts' first short day is January 1, 2027 or later), and the lead time is 8 days, so on December 18 to 23 an order placed that day could still arrive by December 31.

**Decided in-stage:**
- "Part by part or in total": the rule is judged on totals (`0 < cautious units < full units`); because each part's cautious quantity is at most its full quantity, total 0 means every part 0 and total equal means every part equal, so the two readings select the same days.
- The note's cause. The owner's words were "nothing ordered now can arrive by the month end". The measurement shows that on December 18 to 23 an order placed that day can arrive before December 31; the true cause on every late-December day is that no short day through December 31 can be covered by an order placed that day. The public-text rule ("the text claims only what holds") governs, so the note says that, with the engine's first coverable short day. It is shown exactly when the cautious option is left out and every ordered part's `workedFrom` is after the month end. In the "same units as the full order" case and the rounds-to-0 case nothing is shown: the full order already orders those units, or the shortfall in the month is below half a unit. The lead may route this wording to the Planner as part of the veto item.
- Where the note shows: on "Order nothing" (the per-option `notes` slot the shape already serves and the screen already renders), in place of the left-out option; no new block (AD-28).
- "Order nothing" takes the `cautious` label when the cautious option is left out, so FR-6 ("offers a cautious option") still holds and Sam still has a cautious choice (U-208). Precedent: the shipping rule's leave-as-is option is also its cautious option (PRD FR-13, prd.md:397).
- Recommended fallback: when the cautious option is left out and the full order costs at least the money at risk, "Order nothing" is recommended (PRD FR-5, prd.md:268, needs exactly one recommended option; the full order's reason would be false). Not reachable on the supplied dataset; pinned by the costly-late fixture.
- Figures: when the cautious option is left out, no `cautious.*` or per-part `.cautious`/`.cautious-cost` figure is named (no figure names an option the decision does not offer); `recommended` is 3 when order-nothing is recommended. No expected file exists for those dates.
- The tier 2 class copies the sibling's raise/await/clean pattern instead of subclassing it, because `OrderShortPartsListTest` is held by Epic 25 and its `Test` methods pin December 11 (Rule 2: copy with this reason; unify at the Epic 32 burn-down once Epic 25 merges).
- Tier choice: the option set and the note at tier 1 (every late-December day) and tier 2 (as served, one day); the press at tier 2 through the router (the API's own check), no new tier 3 script (the refusal happens before the product is called, so a stack-level router press proves it).

**Public text (veto item):**
- `order-short-parts.note.no-cautious` = "An order placed today covers no short day through {through}; the first short day it can cover is {coverFrom}."
- `order-short-parts.option.order-nothing.short` = "Order nothing"
- `order-short-parts.option.order-nothing.reason` = "The full order costs {fullCost}, not less than the {atRisk} of forecast revenue it protects."
- README part sentence (after the "Order nothing" bullet in `docs/readme/39-order-short-parts.md`): "The cautious order is offered only when it orders something and less than the full order; otherwise "Order nothing" is the cautious choice. As of any day from December 18 to 31, 2026, no part is short on a day through December 31 that an order placed that day can cover, so the decision offers the full order and "Order nothing", which says so with the first short day an order can cover."

**Needs planning change (the lead applies each, with the marker `[AMENDED 2026-12-12, Story 32.2, U-208]`):**
- `_bmad-output/planning-artifacts/prds/prd-OcuDocket-2026-11-28/prd.md:279` (FR-6) "Every decision that rests on the demand forecast says so and offers a cautious option." -> "Every decision that rests on the demand forecast says so and offers a cautious option; in "order short parts", "order nothing" is that option when the cautious order is left out (FR-16). [AMENDED 2026-12-12, Story 32.2, U-208]"
- `prd.md:372` (section 4.4, Order short parts) "The full order when it costs less than the forecast revenue it protects. Otherwise the cautious option." -> "The full order when it costs less than the forecast revenue it protects. Otherwise the cautious option, or "order nothing" when the cautious option is left out (FR-16). [AMENDED 2026-12-12, Story 32.2, U-208]"
- `prd.md:433` (FR-16) "Sam can order the short parts in full, order for a shorter period, or order nothing." -> "Sam can order the short parts in full, order for a shorter period when that orders something and less than the full order, or order nothing. [AMENDED 2026-12-12, Story 32.2, U-208]"
- `prd.md:438` (FR-16) "The options are: order the full shortfall, order only what is needed through the end of the current month (the cautious option), or order nothing (the leave-as-is option)." -> add after it: "The cautious option is left out when it would order 0 units or the same units as the full order; "order nothing" is then also the cautious option, and when no short day through the end of the month can be covered by an order placed on the as-of date, it carries one note that says so, with the first short day an order can cover. [AMENDED 2026-12-12, Story 32.2, U-208]"
- `_bmad-output/planning-artifacts/epics.md:43` (FR-6) "every forecast-based decision says so and offers a cautious option" -> "every forecast-based decision says so and offers a cautious option (in order short parts, order nothing when the cautious order is left out) [AMENDED 2026-12-12, Story 32.2, U-208]"
- `epics.md:67` (FR-16) "options full shortfall, through the end of the current month (cautious), order nothing (leave-as-is, showing forecast revenue not built), each with cost" -> "options full shortfall, through the end of the current month (cautious, left out when it would order 0 units or the same units as the full order, with a note when no short day in the month can be covered), order nothing (leave-as-is, and cautious when the cautious order is left out, showing forecast revenue not built), each with cost [AMENDED 2026-12-12, Story 32.2, U-208]"
- `epics.md:1008` and `epics.md:6605` (Epic 24) "Sam orders the short parts in full, for a shorter period, or not at all" -> "Sam orders the short parts in full, for a shorter period (when that orders something and less than the full order), or not at all [AMENDED 2026-12-12, Story 32.2, U-208]"
- `epics.md:6633` (Story 24.1) "the cautious option orders only what is needed through the end of the current month" -> "the cautious option orders only what is needed through the end of the current month, and is left out when that is 0 units or the full order's units [AMENDED 2026-12-12, Story 32.2, U-208]"
- `epics.md:6634` (Story 24.1) "otherwise the cautious option, with a reason that includes its numbers" -> "otherwise the cautious option, or "order nothing" when the cautious option is left out, with a reason that includes its numbers [AMENDED 2026-12-12, Story 32.2, U-208]"
- `epics.md:6656` (Story 24.1) "**Given** the cautious option" -> "**Given** the cautious option, when it is offered [AMENDED 2026-12-12, Story 32.2, U-208]"
- `_bmad-output/implementation-artifacts/spec-24-1-raise-order-short-parts-with-its-options-facts-and-week-by-w.md:237` "The cautious option is always offered, even when it orders 0 units (amount "0.00")" -> "The cautious option is offered only when it orders more than 0 units and fewer than the full order; otherwise "order nothing" carries the cautious label [AMENDED 2026-12-12, Story 32.2, U-208]"
- `spec-24-1-...md:128` (review disposition quoting "the cautious option is always offered, even when it orders 0 units") -> append " [AMENDED 2026-12-12, Story 32.2, U-208: no longer offered at 0 units]"
- `spec-24-1-...md:219` (fixed option list) and `:313` (Summary, "with the full, cautious and leave-as-is options") -> append " [AMENDED 2026-12-12, Story 32.2, U-208: the cautious option is left out when it would order 0 units or the full order's units]"
- `_bmad-output/implementation-artifacts/spec-24-2-approve-an-order-create-the-purchase-orders-or-state-the-sho.md:134` "A cautious option of 0 units can be offered (edge)" and `:160` "not reachable on the supplied dates" -> append " [AMENDED 2026-12-12, Story 32.2, U-208: a cautious option of 0 units is never offered; it is reached as of December 18 to 31]"
- UX: `EXPERIENCE.md` and `DESIGN.md` only describe the cautious label (EXPERIENCE.md:307, :365, :681; DESIGN.md:1081); none says it is always offered, so no change. Mockups untouched.

**Governing ADs:** AD-1 (the as-of date is an input; the kind reads no clock), AD-4 (the engine owns `workedFrom` and the order lead time; the kind adds no quantity), AD-6 (the decision's options come from the candidate; the product's option records are the options as raised), AD-9 (the API refuses an Approve whose option the item lacks, before the product is called), AD-15 (the note is a catalog key with parameters; the screen formats nothing), AD-28 (one shape: the per-option notes slot; nothing added to `contract/`, `OcuDocket.Api` or `web/`).

**Integration ACs:** no new service or module. Consumes: `ocudocket.engine.ordering.order_by_date` and `supply.supply` (rules core), `Flow.Shape.OptionsOf` (renders the option note), `Api.Decisions.Pressed` (refuses the left-out option), `plugins.plan`. Consumed-by: Story 26.3 (the five-decision list test) and Story 21.2 (the second dataset's expected answers) pin this option set. The integration row is the tier 2 press over the router.

**Ledger:** DW-624 is addressed by the Late December, Kind plan, Plug-in plan and Press rows and AC 1 and 3.

**Footprint extensions:** `src/OcuDocket/Text/OrderShortParts.cls`, `python/tests/test_order_short_parts*.py`, `python/tests/test_readme_order_short_parts.py`, `docs/readme/39-order-short-parts.md` (matches `docs/readme/*short*`), new `src/OcuDocket/Test/Flow/OrderShortPartsLateTest.cls`.

## Verification

(QA stage, 2026-12-12. No test file was created: every acceptance criterion and matrix row already had a pinning test. Test files of the story: `python/tests/test_order_short_parts.py`, `python/tests/test_order_short_parts_catalog.py`, `python/tests/test_readme_order_short_parts.py`, `src/OcuDocket/Test/Flow/OrderShortPartsLateTest.cls`.)

**Commands (run on the final tree, all green):**
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 python3.12 -B -m unittest tests.test_order_short_parts tests.test_order_short_parts_catalog tests.test_readme_order_short_parts tests.test_plugins tests.test_items` -- OK, 238 tests.
- (loop) `git diff --exit-code -- expected/` -- rc 0.
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 python3.12 -B -m unittest tests.test_reference_figures` -- OK, 25 tests.
- (once) `python3 ci/readme.py check` -- no FAIL line.
- (once) one throwaway stack (`ci/stack.sh up --name q322`, torn down): `OrderShortPartsLateTest` 2 of 2, `OrderShortPartsListTest` 2 of 2, `OrderShortPartsPlanTest` 6 of 6, `OcuDocket.Test.Ops.FigureGateTest` 3 of 3.
- (review, once) after the review's patches, the class alone on a fresh throwaway stack (`ci/stack.sh up --name c322`, and again on `c322b` after a comment-only edit; each torn down): `OcuDocket.Test.Flow.OrderShortPartsLateTest` 3 of 3, uncompleted analyses 0 before and 0 after, and no press record, log entry or quieted short today record of the decision left behind; `bash ci/tests/python-unit.test.sh` rc 0 (1544 tests); `bash ci/static-checks.sh` rc 0.

**Shared surfaces:** the kind's item on December 18 to 31 (option set, labels, option notes, recommended; `test_order_short_parts.py`, the new tier 2 class); the catalog's exact key set (`test_order_short_parts_catalog.py`, `ci/catalogs.py`); the README part's pinned phrases and markers (`test_readme_order_short_parts.py`, `ci/readme.py`); the kind's figures (`expected/supplied/2026-12-11|14/` unchanged, `test_reference_figures.py`, `FigureGateTest` list unchanged); the tier 2 class count (`ci/tier.sh` lists from source). Standing criterion: every test added or changed passes on a fresh environment, in either order. (Restored verbatim from 09ea6480 by the review: the finalize commit dropped it.)

**Mutations (Rule 19), one per AC, each applied, observed red, reverted with `git checkout -- <file>`, tree confirmed unchanged by `git status --short`:**
- AC 1 (late days: options, labels, note): mutation: order-nothing never takes the `cautious` label (`"labels": []` in `_options`) -> `LateDecemberTest.test_every_day_from_december_18_to_31_offers_the_full_order_and_order_nothing_with_the_note` (all 14 days), the same-units, rounds-to-0 and costly-late tests red (17 failures).
- AC 1 (catalog): mutation: the note's `{through}` replaced by `{coverFrom}` in `OcuDocket.Text.OrderShortParts` -> `test_order_short_parts_catalog.test_the_late_decision_says_why_it_leaves_out_the_cautious_option_and_order_nothing_states_its_reason` red.
- AC 1 and 3 (as served, on a stack): mutation: `cautious["offered"] = True` in `_worked`, stack reloaded -> `OrderShortPartsLateTest` both tests red (14 failed asserts: two options, no cautious option, one note, the 400 `invalid-request`, no press record, no log entry, still open).
- AC 2 (left out when it orders the full order's units; review): mutation: `cautious["offered"] = 0 < cautious["units"]` (the full-units bound dropped) -> `LateDecemberTest.test_a_cautious_option_that_orders_the_same_units_as_the_full_order_is_left_out_with_no_note` red.
- AC 2 (no note when the first coverable day is the month end itself; review): mutation: `_cover_from` compares `day >= through` -> `LateDecemberTest.test_the_cover_from_day_is_given_only_when_every_ordered_part_is_worked_from_after_the_month_end` red.
- AC 2 (same units or rounds to 0: left out, no note): mutation: `_cover_from` drops its "every ordered part after through" check -> `test_a_cautious_option_that_orders_the_same_units_as_the_full_order_is_left_out_with_no_note`, `test_a_cautious_option_that_rounds_to_no_unit_while_a_short_day_in_the_month_can_be_covered_is_left_out_with_no_note` and `test_the_cover_from_day_is_given_only_when_every_ordered_part_is_worked_from_after_the_month_end` red.
- AC 3 (as pressed; review note): the "creates no order" clause cannot fail on the supplied dataset (the cautious plan of December 21 is empty, so even an accepted press would create nothing); AC 3's pin is the 400, the unchanged press count and the open, listed record (the stack mutation above). `OrderShortPartsLateTest.TestTheProductTakesOrderNothingNumberedThreeOfTheTwoOptionsAndSettlesTheDecision` (review) is integration evidence that the product takes option 3 of the options 1 and 3; it pins no AC, so it carries no mutation line.
- AC 3 (kind plan refuses): mutation: the `plan` check of an unoffered `cautious` removed -> `LateDecemberTest.test_the_kind_plan_refuses_the_cautious_option_naming_it_and_the_date` red.
- AC 3 (plug-in plan refuses): mutation: `plugins.plan` stops checking the option against the stored option ids (`elif False:`) -> `LateDecemberTest.test_the_plug_in_plan_refuses_the_cautious_option_before_the_kind_plan_runs` red.
- AC 4 (costly late: order-nothing recommended, figure 3): mutation: `_recommended` returns `CAUTIOUS` whatever `offered` is -> `LateDecemberTest.test_a_full_order_that_costs_at_least_the_money_at_risk_makes_order_nothing_the_one_recommended_option` and `EdgeTest.test_the_recommendation_is_the_full_order_only_when_it_costs_less_than_the_money_at_risk` red.
- AC 5 (December 11 and 14 unchanged): mutation: `_through` returns the horizon -> `FridayTest` and `MondayTest.test_every_figure_of_the_kind_equals_the_expected_file` (both dates) and the option and effect tests of both dates red. `tests.test_reference_figures` stays green under this mutation: that harness does not read this kind's figure file, so the pin of AC 5 is the kind's own figure test plus `git diff --exit-code -- expected/`.
- AC 6 (README sentence): mutation: the sentence removed from `docs/readme/39-order-short-parts.md` -> `test_readme_order_short_parts.test_the_part_states_the_rule_the_options_the_forecast_and_what_approve_creates` red (both pinned phrases).
- AC 7 (planning-text amendments): the lead's task; no test.

## Auto Run Result

Status: done
Blocking condition: none

(Lead note 2026-12-12: the implement finalize commit 285aca68 dropped this heading, `## Design Notes` and `## Verification`; Design Notes restored verbatim from 09ea6480, Verification rewritten by QA.)
