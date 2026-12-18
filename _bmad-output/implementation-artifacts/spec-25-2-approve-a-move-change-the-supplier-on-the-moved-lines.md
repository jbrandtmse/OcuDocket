---
title: 'Story 25.2: Approve a move: change the supplier on the moved lines'
type: 'feature'
created: '2026-12-11'
status: 'done'
baseline_revision: 'c8a142a78ab4dea0e9862b2997d4361f2169536f'
review_loop_iteration: 0
followup_review_recommended: true
baseline_commit: 'c8a142a78ab4dea0e9862b2997d4361f2169536f'
context:
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-1, AD-4, AD-7, AD-9, AD-10, AD-11, AD-13, AD-14, AD-15, AD-28; Conventions rows "Items of step 2a", "Press answer sentence", "Decision call path", "Settings" only)'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-25-1-raise-move-suppliers-with-the-unreliable-supplier-setting.md (Lead rulings, Measured, Decided in-stage, Decided in review only)'
warnings: ['oversized']
deferred:
  - summary: >-
      The tier 3 time budget in ci.yml, pinned by the held ci/tests/package-files.test.sh, has no entry for the 155-second move-suppliers script.
    evidence: |-
      Both files are held (Epic 18); the script runs by pattern in ci/tier.sh. The lead may need to raise the budget and the pin together.
    location: >-
      ci/tests/package-files.test.sh
    severity: low
  - summary: >-
      A press object read back in the same process after a save may be stale (MoveSuppliersPlanTest test g kills its own press object).
    evidence: |-
      Seen once in the implement stage; not reproduced outside the test. A fresh open of OcuDocket.Store.Press after the save would settle it.
    location: >-
      src/OcuDocket/Store/Press.cls
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** "Move suppliers" (Story 25.1) is raised with its three options, but the kind has no `plan`, so Sam's approved move changes nothing and the value on order with unreliable suppliers does not fall.

**Approach:** Add `plan` to `python/ocudocket/kinds/move_suppliers.py`. It puts each moved line with the engine's supplier choice by the two changes the data API was proven to make. A purchase order whose lines on order all move changes its supplier. A moved line whose order also holds a line that stays goes to an existing order of the chosen supplier and keeps its own requested dates. Add the answer sentence, the two "after" figures, the clearer option notes (DW-622), the README part, and tests at tiers 1, 2 and 3. The executor, the press path, the contract and the screen are used as they are.

## Boundaries & Constraints

**Always:**
- `plan(tables, context, candidate, option)` moves exactly the lines `detect` showed for the option (`_worked(...)["moves"][option]`), to the same supplier (`_worked(...)["chosen"]`). It returns `{"operations": [...], "logRecord": None}`, and every operation is a `set`.
- **Whole order:** when every line on order of a purchase order moves, the plan holds one `set PurchaseOrder <uid> {"supplierId": <chosen>}`. Lines of that order that are not on order (already shipped, or cancelled) do not count.
- **Split order:** when a line on order of the same purchase order stays, each moved line of it gets one `set PurchaseOrderLine <uid> {"purchaseOrderId": <target>, "requestedShipDate": <d>, "requestedDeliveryDate": <d>}`. The dates are the line's own where it records one, else its order's, written as the date part plus `stop_buying.MIDNIGHT`. A date that neither records is left out. No other field is sent.
- **Target order of a split line:** an order of the chosen supplier that holds a line on order and has the same status as the line's present order. Among them, the one whose requested delivery date is the fewest days from the line's requested delivery date, then the earlier such date, then the lower uid. Orders that this plan itself turns over to the chosen supplier are not targets.
- Order of the operations: the order rows first, then the line rows, each group in `_in_row_order` of its first moved line. The same tables give the same plan.
- **References checked before any write.** In `plan` (ValueError naming the uid, so the press fails with no call): the option is known, the decision is still raised, the chosen supplier is in the supplier table, every moved line's part is in the product table, and every split line has a target order. In the executor's `Check` (before the first call): each row's own uid exists, and each `supplierId` and `purchaseOrderId` names an existing row. In `Approve.Recheck`: the decision is still returned and the option's amount is still the amount shown.
- **Rollback (AD-11, AD-13):** on any failure the executor puts back, in reverse order and from the journal, every changed order's supplier and every moved line's order and two dates (a date that was empty goes back to null). The action is logged as failed.
- **Read-back (#50: the product can answer 201 or 200 and drop a field):** the tier 2 test reads back every row the plan sets, by GET through the data API and by SQL, and compares every sent value.
- Values are worked from lines by the engine (AD-11). An order's `orderValue` is neither read nor written.
- `keep` has no operation and no record, so "Nothing was changed." stays (U-195).
- Public text comes from the kind's catalog (AD-15). Constant SQL only (U-130). US spellings.

**Never:**
- No `create` and no `delete` in the plan, and no new operation kind. No edit to `Flow/Executor.cls`, `Flow/Approve.cls` or `Flow/Shape.cls`, and no edit under `python/ocudocket/engine/`, `contract/`, `src/OcuDocket/Api/` or `web/`.
- Never change the supplier of an order that holds a line on order the option does not move.
- Do not edit a file in `held-files.txt`; this story needs none. Never edit Epic 24's files.
- Do not change an AC figure, or any data, to fit a measurement.
- No write to the dev slot or a shared runtime: tests write only on a throwaway stack that `ci/stack.sh` starts.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Recommended option | supplied, 2026-12-11 and 2026-12-14, `move-short` | 12 `set` rows: 6 orders, then 6 lines. Applied, the value on order with unreliable suppliers is 122933.50 (131166.50 less 8233.00), with 68 lines left | No error |
| Move all | `move-all` | 50 `set` rows, all orders. Applied, `detect` returns `[]`: 0.00 left | No error |
| Nothing else changes | either plan applied | Every purchase order line of the dataset keeps its part, quantity, status, value, line number and effective requested ship and delivery dates (its own, else its order's). Every line on order that the option does not move keeps its supplier and its order | No error |
| Leave as is | `keep` | No operation, no record; the entry says "Nothing was changed." | No error |
| Cancelled or shipped line in the order | the only other lines of an order are cancelled or fully shipped | The order is whole: its supplier changes | No error |
| After "stop buying: cancel" | that plan applied first | The value still falls by exactly the option's amount, and no target is an order with no line on order | No error |
| Line with its own dates | a split line that records its own requested dates | It keeps them, not its order's | No error |
| No target order | the chosen supplier has no order of that status with a line on order | No plan | ValueError naming the line; the press fails, no call |
| Missing reference | a moved line's part is not in the product table, or the chosen supplier is not in the supplier table | No plan | ValueError naming the uid; the press fails, no call |
| Unknown option, or no longer raised | `plan(..., "x")`; tables with no candidate | No plan | ValueError |
| Amount changed since the decision was raised | a press with another amount shown | Failed, no executor call, no row changed | Failed entry; candidate failed, cause `action` |
| Failure partway | call 9 of 12 fails; and call 9 commits, then answers an error | Every row reads as before by GET and SQL, and the journal is as it was | Failed entry; candidate failed, cause `action`; changes not stopped |
| DW-622 | the option notes rendered | "About 26 of all 80 lines expected late.", and the same form for 2 and for 30 | No error |

</intent-contract>

## Code Map

- `python/ocudocket/kinds/move_suppliers.py` -- `_worked` (L195: `lines` with `order`, `supplier`, `ship`, `requested`; `moves`; `chosen`), `_in_row_order`, `_option` (params, effect before and after), `figures`, module doc. It has no `plan` yet. `plugins.detect` sets `acts` from `hasattr(module, "plan")`, so the stored detail's `acts` becomes true; only `Confirm` reads it.
- `python/ocudocket/kinds/stop_buying.py:55,267` -- `MIDNIGHT` and `plan`: the sibling for purchase order line writes (a `set` on `PurchaseOrderLine`). `_orders` gives `supplier`, `ship` and `status`.
- `python/ocudocket/engine/deliveries.py` -- `on_order` (over every supplier, for the targets), `purchase_orders` (`requested` date), `purchase_order_lines`. `ORDER_LINES` rows may lack `RequestShipDate` and `RequestedDeliveryDate` (`ocudocket_io/tables.py` `OPTIONAL`).
- `python/ocudocket/items.py:529` `check_plan`; `python/ocudocket/plugins.py:281` `plan`; `python/ocudocket_io/recompute.py` `plan` -- returns `found`, the option's `amount` and the plan. After an apply, the `amount` of `move-all` is the value still on order with unreliable suppliers.
- `src/OcuDocket/Flow/Executor.cls` (HELD, read only) -- `CheckRow` refs (`supplierId`, `productId`, `purchaseOrderId`), `WriteRow`, `PutBack`, `OldValues` (null for an absent field).
- `src/OcuDocket/Flow/Approve.cls` -- `Recheck` (amount, plan); figures come from the press's stated effect. `Flow/Shape.cls` `ResultSentence` renders `<kind>.option.<id>.result` with the option's params over the item's.
- `src/OcuDocket/Text/MoveSuppliers.cls` -- the catalog; it has no `.result` keys.
- `src/OcuDocket/Test/Flow/DecisionPlanCase.cls` -- `PlanOf`, `Press`, `Approve`, `Row`, `Record`, `Calls`. `StopBuyingPlanTest.cls` (fault loop, `Canons`, `Differing`, state handling) and `ShortTodayPlanTest.cls` (step 3 steps, KPI and command class handling, `OnAfterOneTest` settle; HELD, read only) are the models.
- `src/OcuDocket/Test/Flow/ExecutorFixture.cls` (HELD, read only) -- switches `fail` and `commit` by call number. `ExecutorTest.Canon(object, uid)` gives one record as the data API serves it.
- `src/OcuDocket/Test/Flow/MoveSuppliersListTest.cls` -- `Figures`, `Figure`, `Text`, `Dollars`; `QuietUids` and `RealUids`.
- `ci/tier3/short-today.test.sh`, and `origin/OCD-epic24:ci/tier3/order-short-parts.test.sh` (read only, `git show`; the closer model: amount, agree label, effect line) -- the tier 3 siblings. `ci/tier.sh` finds scripts by pattern, so there is no list to edit.
- `docs/readme/38-short-today.md`, `python/tests/test_readme_short_today.py`, `ci/readme.py` (HELD, no edit needed: the owner is the plug-in id), `ci/release-tree.sh:45` (name order).
- `python/tests/test_move_suppliers.py` (`tables`, `context`, `figures_of`, `changed`; the list of owned figure names in `test_no_figure_of_the_kind_is_a_figure_another_file_owns`), `python/tests/test_move_suppliers_catalog.py` (L52 key walk, L191 to L213 agree and note pins).
- Product model (read only): `SC.Core.Data.PurchaseOrder.supplierId`; `SC.Core.Data.PurchaseOrderLine.purchaseOrderId` (a checked foreign key); `SC.Core.Data.OrderLine` `lineNumber`, `requestedShipDate`, `requestedDeliveryDate`. A line has no supplier of its own.

## Tasks & Acceptance

**Execution:**
- [x] `python/ocudocket/kinds/move_suppliers.py` -- add `plan` with private helpers for the split between whole and split orders, the target order and the line's dates, by the Boundaries. Carry what `plan` needs out of `_worked` (for example every line on order) instead of working it twice. Add the option param `allLines` (`items.count` of all the lines) to all three options. Add `move-short.after` and `move-all.after` to `figures` from the one place that works the effect line's "after". Update the module doc.
- [x] `expected/supplied/2026-12-11/move-suppliers.json`, `expected/supplied/2026-12-14/move-suppliers.json` -- add `move-suppliers.move-short.after` "122933.50" and `move-suppliers.move-all.after` "0.00" (both dates), checked against the measured table.
- [x] `src/OcuDocket/Text/MoveSuppliers.cls` -- add `option.move-short.result` and `option.move-all.result`, reword the three option notes (DW-622; texts under Decided in-stage 6), and update the class doc.
- [x] `python/tests/test_move_suppliers_plan.py` -- new. It applies a plan to the tables (a test helper that maps the data API names to the reader's columns) and covers every matrix row that needs no instance, on both dates. It pins: the fall by the amount; nothing else changed, over every line of the dataset; the whole and split rule; each step of the target rule; the order of the operations; the refusals; `items.check_plan` accepts each plan; the other kinds' money at risk and deadline are the same after either plan; and the fall also holds at the settings 60 and 90 and after the stop buying cancel plan.
- [x] `python/tests/test_move_suppliers.py`, `python/tests/test_move_suppliers_catalog.py` -- update the owned figure names, the new param, the notes and the `.result` keys. Pin each `.result` and note rendered with the figures of `expected/`.
- [x] `src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls` -- new tier 2 class, `Extends OcuDocket.Test.Flow.DecisionPlanCase`, steps `0 1 2a 3`, `QuietUids` as in `MoveSuppliersListTest`, with a test-only Approve subclass that names the two fixtures and does not wait for a product issue. Every row a test changes is put back by the test and read back, and again by the class's own clean-up from the before-records. Its tests:
  - (a) The plan of each option, asked of the instance: the operations of the Boundaries. `move-short` leaves no order with a moved and a staying line under a changed supplier.
  - (b) Approve of `move-short` is applied. Every sent value reads back by GET and by SQL. Over every purchase order line (one constant SQL snapshot before and after), only the suppliers and orders the plan names changed, and the parts, quantities, statuses, values, line numbers and effective dates did not. `PlanOf("move-all")` then gives the amount `move-short.after`. The entry is done, with the result sentence and the effect line before and after. The candidate is settled and stays settled after a recompute.
  - (c) Approve of `move-short` with call 9 failing, and again with call 9 committed and then answered with an error: every row of the plan reads as before by GET and SQL, the snapshot is equal, the journal is as it was, changes are not stopped, the entry is failed and the candidate is failed with cause `action`.
  - (d) The `move-all` plan through the executor fixture with a fault at its middle row and at its last row: all 50 orders read as before.
  - (e) The served decision: `move-all` has `asksFirst` true and `agreeLabel` "Agree to move $131,166.50" (the amount from `expected/`), and `move-short` has `asksFirst` false. Approve of `move-all` is applied, and `PlanOf` then answers not found.
  - (f) Approve of `keep` calls no executor and says nothing was changed.
  - (g) A press whose amount shown differs fails with no executor call and no changed row.
- [x] `src/OcuDocket/Test/Flow/MoveSuppliersListTest.cls` -- in test (a), assert the served note of `move-short` with the count out of all lines (DW-622).
- [x] `ci/tier3/move-suppliers.test.sh` -- new, modeled on the two siblings. It starts and removes its own stack with `OCUDOCKET_STEPS=1 2a 3` and reads every figure from `expected/`. Its checks:
  1. install on the first attempt; the decision is open and listed;
  2. `move-all` asks first with its agree label, and `move-short` does not;
  3. Approve of `move-short` with its served amount answers 200 applied;
  4. the sentence, the one effect line before and after, the remaining sentence and the joined notice;
  5. the decision has left `GET /v1/decisions`, reads settled, its issue closed (the product's `completeissueworkflow` ran), with one done entry on the screen channel;
  6. SQL before and after: every order whose supplier changed, and every line whose order changed, is now with the chosen supplier;
  7. `GET /v1/log` holds one entry with the sentence and the same effect line;
  8. after a recompute and a reconcile it is still settled, and the product holds no new issue.
  - It prints `move_suppliers_seconds=` and `move_suppliers_fails=`, and validates every answer against the contract.
- [x] `docs/readme/39-move-suppliers.md` -- new: the decision, the rule and its setting, the three options, the assumption notes and what Approve changes (Decided in-stage 7), for December 11 and 14, every figure behind an `expected:` marker.
- [x] `python/tests/test_readme_move_suppliers.py` -- new, modeled on `test_readme_short_today.py`.

**Acceptance Criteria:**
- Given the supplied dataset on either date, when `plan` is called for `move-short` or `move-all` (tier 1), then every operation is a `set` of an order's supplier or of a line's order (with the line's own dates), every moved line ends with the engine's supplier choice, and no other line on order changes supplier.
- Given a moved line whose part, supplier or order does not exist, when the press is made, then it fails before the first data call and no row changes (part and supplier: tier 1 refusals of `plan`; order and supplier rows: the executor's `Check`, which `ExecutorTest` pins for these fields and this story's plans pass through).
- Given the recommended option applied on a stack (tier 2), when the instance reads the figures again, then the value on order with unreliable suppliers is 122933.50, which is 8233.00 less than 131166.50, worked from lines.
- Given the decision as the API serves it to the screen, when `move-all` is read, then it asks first with "Agree to move $131,166.50", and `move-short` asks nothing. The large-amount step shows these served fields (Epic 10; `web/` is unchanged).
- Given a failure forced partway (tier 2), when the executor applies the plan, then every moved line has its original supplier, order and dates by GET and by SQL, and the action is logged as failed.
- Given a tier 3 stack with step 3 on, when the recommended option is approved over HTTP (the API makes the `completeissueworkflow` call), then the decision leaves the list, and the answer and the log entry both state "Value on order with unreliable suppliers" from $131,166.50 to $122,933.50.
- Given `docs/readme/39-move-suppliers.md`, when `ci/readme.py check` runs with step 3 on, then every marker matches and none is skipped, and the text names the decision, its three options and its three notes.
- Given the option notes (DW-622), when they are rendered, then each states the expected-late count out of all the lines on order.
- Given a press of this kind (Integration, Rule 1), when the change item runs it, then the executor, the log store, the reconciler and the decision list each consume this plan on a real instance: tier 2 (b) and tier 3 checks 3 to 8.

### Review Findings

Code review 1, 2026-12-12 (blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; full mode). 38 rows, 17 entries after grouping: 0 high, 9 medium, 8 low; 9 rows rejected. No decision is open.

- [x] [Review][Patch] The README claimed that a failed change is always put back; the owner's condition U-166 (DW-526) allows no unconditional claim. It now names the one limit, in DW-526's words, and the test pins it (medium, acceptance-auditor) [docs/readme/39-move-suppliers.md:29]
- [x] [Review][Patch] The target rule could lose its nearness, its uid tie-break or its undated case with every test green (medium, verification-gap+blind-hunter) [python/tests/test_move_suppliers_plan.py]
- [x] [Review][Patch] No test pinned the executor's reference check for a `set` row, though AC 2 rests on it: `ExecutorTest` covers `create` only. New tier 2 test (h) (medium, verification-gap) [src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls]
- [x] [Review][Patch] No test pressed a decision whose plan is refused. New tier 2 test (g), second case (medium, verification-gap) [src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls]
- [x] [Review][Patch] After "stop buying: defer", 41 of the decision's 80 rows still showed the order's old requested ship date, while `plan` used the line's own. `_worked` now reads the line's own date, else its order's, for the rows, the deadline and the plan; no figure of `expected/` changes (medium, blind-hunter) [python/ocudocket/kinds/move_suppliers.py:_worked]
- [x] [Review][Patch] The put-back of a line's own dates was not asserted by SQL: the snapshot compares effective dates, and the read-back that could see it was called and not asserted (medium, acceptance-auditor+blind-hunter+verification-gap) [src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls]
- [x] [Review][Patch] The README counted the 26 late lines out of "all the lines on order" (343); it is out of the decision's 80 (medium, blind-hunter) [docs/readme/39-move-suppliers.md:11]
- [x] [Review][Patch] DW-626 is test-side: test (g) held the press object, and `%OpenId` answers with the object in memory. The product clears its reference before each read. The reason now stands beside `Kill press` (low, blind-hunter+verification-gap) [src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls]
- [x] [Review][Patch] The README's supplier names and the setting's default were tied to nothing; the names are definition markers now, checked against `expected/` (low, acceptance-auditor+blind-hunter) [docs/readme/39-move-suppliers.md:3]
- [x] [Review][Patch] "Leave as is (leave as is)" in the README (low, blind-hunter) [docs/readme/39-move-suppliers.md:13]
- [x] [Review][Patch] The turned-over exclusion of `_targets` could never take effect (the tables still give a turned-over order its old supplier); parameter removed, the property stays tested (low, blind-hunter+verification-gap) [python/ocudocket/kinds/move_suppliers.py:_targets]
- [x] [Review][Patch] The committed-call fault test did not pin its number of calls (low, verification-gap) [src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls]
- [x] [Review][Patch] AC 6, AC 9 and the matrix row "no longer raised" had no mutation line; recorded under Verification (low, verification-gap)
- [x] [Review][Patch] Stage labels ("QA") in the comments of the tier 3 script (low, review) [ci/tier3/move-suppliers.test.sh]
- [x] [Review][Defer] `MoveSuppliersPlanTest` can leave one uncompleted analysis (1 of 5 runs on a clean stack), which the tier 2 per-class check fails on (medium, review) [src/OcuDocket/Test/Flow/DecisionPlanCase.cls:Press] - deferred: DW-597's root cause, shared by every class on this base and reserved for the release-readiness story; diagnosis under Verification
- [x] [Review][Defer] The class repeats `ShortTodayPlanTest`'s state and KPI handling (medium, review) - deferred: that class is held; occurrence on DW-621
- [x] [Review][Defer] An order that also holds a line on order for a part set aside by the one-price rule reads as whole, so that hidden line changes supplier too (low, edge-case-hunter) [python/ocudocket/plugins.py:_set_aside] - deferred: no part of the supplied data is set aside; occurrence on DW-602 (wontfix-accepted, with its reopen condition)

Rejected:
- `low` acceptance-auditor: tier 2 (a) does not itself test "an order with a staying line keeps its supplier". The row counts, tier 1 and the amount in (b) go red for such a plan.
- `low` edge-case-hunter: the supplier choice can change while the amount stays equal. Decided in-stage 5 (every command that changes data recomputes the open decisions).
- `low` edge-case-hunter: a detail stored before this change has no `allLines`. Step 3 has never been on in a release, so no such record exists.
- `low` edge-case-hunter: prices with fractions of a cent could shift "after" by a cent. No price of the data has one.
- `low` edge-case-hunter: a requested date with a time of day is written as midnight. The Boundaries fix the date part, and no date of the data has a time.
- `low` blind-hunter: the README does not state the deadline. Its content is ruled (U-209), and the AC names the decision, its options and its notes.
- `false` blind-hunter and verification-gap (two rows): the QA change to the tier 3 script is uncommitted. QA may not commit; the lead commits it with this review.
- `low` blind-hunter: the counts in the Auto Run Result differ from the triage log. The fix is an edit of the spec under review.

## Spec Change Log

- 2026-12-12 (lead): Decided in-stage 1 to 8 confirmed (veto U-209).

## Review Triage Log

### 2026-12-12 — Review pass
- verdicts: 32 findings — high 0, medium 4, low 28, false 0, maybe-false 0
- findings:
  - `[low]` `[defer]` BH1 tier 3 time budget in ci.yml and the held package-files pin lack the 155 s script — Held files, not editable here; noted under Needs planning change for the lead; deferred item recorded.
  - `[low]` `[reject]` BH2 spec Auto Run Result stale — Finalize rewrites it.
  - `[low]` `[patch]` BH3 mutation record gaps (ordering, near-date, abs, fallback) — Ordering and supplier-check mutations run and recorded; the date-fallback and abs lines are pinned by tests and unreachable in the supplied data (not worth more).
  - `[medium]` `[patch]` BH4 `_line_dates` parses every line, an unrelated bad date refuses the press — `_line_dates(tables, uids)` reads only the split lines; new test with a bad date on an unrelated line; mutation recorded.
  - `[low]` `[reject]` BH5a assertRegex weak on a line uid — Cosmetic; the exact uid is compared in the sibling assertions.
  - `[low]` `[reject]` BH5b no-target test passes on any line uid substring — The test builds a single split line, so only that uid can appear.
  - `[low]` `[patch]` BH5c `applied` helper replaces T on every value — Replacement now only for the requested date fields.
  - `[low]` `[reject]` BH6 tier 3 row check weaker than its header — Tier 2 (b) holds the lower and upper bounds and the unchanged rows; tier 3 pins the press path.
  - `[low]` `[reject]` BH7 tier 3 `told` string writes the plural — The recommended option moves 12 lines on both dates; no singular case exists in the data.
  - `[low]` `[reject]` BH8 README omits the reworded notes and the large amount — The AC asks that the text names the three notes; it does.
  - `[medium]` `[defer]` BH9 stale Press object read after a save in the product — Pre-existing platform behavior (maybe-false for this story); the test kills its own object; recorded as deferred.
  - `[low]` `[reject]` BH10 private helpers of sibling modules; no-target outcome — Spec Design Notes name the siblings to reuse; the no-target refusal is a matrix row and fails the press with no call.
  - `[medium]` `[patch]` EH1 unrelated bad line date refuses any press — Same root cause as BH4; patched.
  - `[low]` `[reject]` EH2 engine reads ship date at order level only; the line's written ship date has no effect — By design: Boundaries and Measured (Dates) require the line's dates; engine figures were measured equal.
  - `[low]` `[reject]` EH3 no date on line and order: the line takes the target's — Known limit accepted in Design Notes; no such order exists in the data.
  - `[low]` `[reject]` EH4 whole-order supplier change also changes shipped and cancelled lines — Decided in-stage 2; on-time counts read the shipment's supplier and do not move.
  - `[low]` `[reject]` EH5 all split lines may pick one target order — The target rule is fixed by the Boundaries; no cap is specified.
  - `[low]` `[reject]` EH6 tier 3 cleanup leaves the release tree in TMPDIR — Siblings behave the same; the scratch folder is the caller's TMPDIR.
  - `[low]` `[reject]` EH7 tier 3 no url from `stack info` — Every following check fails at once; no wrong green is possible.
  - `[low]` `[reject]` EH8 tier 3 empty expected figure — An empty figure fails the comparison; no wrong green.
  - `[low]` `[reject]` EH9 tier 3 decision_listed helper crash reads as absent — The same script checks that the decision was listed before the press, so a crashed helper fails there.
  - `[low]` `[reject]` EH10 test helper `effective` mirrors plan's ship-date rule — Pinned by the written values of the line row tests and the tier 2 read-back.
  - `[low]` `[reject]` EH11 README claim on dates vs engine reading — Same as EH2; measured equal on the supplied data.
  - `[low]` `[reject]` EH12 the invariant on other kinds holds only on the supplied data — The test states the supplied data; the AC does not claim a general invariant.
  - `[medium]` `[patch]` VG1 turned-over exclusion test cannot fail — The test now calls `_targets` directly with a turned order; mutation recorded and observed red.
  - `[low]` `[patch]` VG2 ACs without a mutation line (tier 2 (b) figure, tier 3 checks, supplier check, ordering) — Tier 1 supplier-check and ordering mutations and the tier 2 (b) ignore-the-split mutation run and recorded; tier 3 checks 2 and 4 already carry theirs.
  - `[low]` `[reject]` VG3 same-tables determinism test is weak in one loop — The reversed-table comparison pins the claim.
  - `[low]` `[reject]` VG4 `fall_holds` may skip silently — Probed non-vacuous at 60 and 90 on the supplied data.
  - `[low]` `[defer]` VG5 tier 3 script time budget — Same root cause as BH1.
  - `[low]` `[patch]` VG6 `applied` helper replaces T on ids — Same as BH5c.
  - `[low]` `[reject]` VG7 test (g) hard-codes 8233.01 — The wrong amount is meant to differ; it is falsifiable.
  - `[low]` `[reject]` IA1 tier 3 does not re-measure the value after the press — Tier 2 (b) reads the value from the instance (`PlanOf(move-all)` equals move-short.after); the AC names the answer and the log entry for tier 3.

## Design Notes

**Lead rulings (2026-12-12; do not re-open):** Decided in-stage 1 to 8 are kept as planned (inbox veto U-209 for the owner: the order's supplier changes when every line still on order moves, otherwise the line goes to an existing order of the new supplier; new public text and README content). Expected figures `move-short.after` and `move-all.after` are approved additions to `expected/`. The addendum section 8 note is the lead's to route after Epic 24 merges; do not edit the addendum.

**Measured (plan stage), 2026-12-11.** Tier 1 through the CSV reader with `move_suppliers._worked`. Then one throwaway stack (`ocd-epic-25-p252`, first-attempt install, taken down after), where the real executor applied both plans. Scripts, not committed: `<tmp>/claude-501/s/654372888519/scratchpad/e25p2/split.py`, `plan.py`, `edge.py`, `session.txt` and `session2.txt` in the same folder. **Every AC figure holds.**

| Figure | `move-short` | `move-all` |
| --- | --- | --- |
| Lines, units, value (both dates) | 12, 2,302, 8233.00 | 80, 20,668, 131166.50 |
| Value on order with unreliable suppliers after (both dates) | 122933.50 | 0.00 |
| Orders holding a moved line | 12 | 50 |
| Wholly moved (every line on order moves) | 6 | 50 |
| Split (a line on order stays) | 6 orders, one moved line each | 0 |
| If the supplier were changed on all 12 orders instead | 22 lines, 20888.00 moved: **wrong** | n/a |
| Wholly moved orders that also hold a line no longer on order | 3 | 12 |
| Moved lines already part shipped | 2, both on wholly moved orders | 6 |
| Operations; executor time on the stack | 12; 0.16 s | 50; 0.48 s |
| Fault on the stack | call 9: failed, 17 calls, 0 rows differ after | call 50: failed, 99 calls, 0 rows differ after |

- **Read-back on the stack.** After `move-short`, all 12 rows read back by GET and by SQL with every sent value. Nothing else in the 12 records changed. The instance's own recompute gave 122933.50. Putting the rows back by hand restored every one, the two dates absent again. After `move-all` the instance raises no move suppliers decision.
- **What the product asks of a moved line.** Nothing beyond an order that exists. It kept the line's uid and `lineNumber`, so the target order can hold two lines numbered 10. It accepted that and listed all of them. The line leaves the old order's list and joins the new one's.
- **Dates.** A line with no date of its own takes its order's, and no split line has an open order of the chosen supplier with the same two dates. So the plan writes the dates on the line. With them, the engine's lines on order (part, units, requested delivery date) are the same before and after both plans.
- **Other decisions.** Shipping rule and short today are identical after either plan. Stop buying is identical after `move-short`. After `move-all` its figures, deadline and lines are the same, and only the supplier cell differs, on 41 of its rows (correct: those lines have a new supplier).
- **Robustness.** At the settings 60, 75, 90, 94 and 97, on both dates, alone and after "stop buying" cancel or defer, the value falls by exactly the option's amount and every split line finds a target (on the supplied data as it stands: 27 open orders of SUP-0006 with a line on order).
- Every purchase order ships to one location (`LOC-WARE-001`), and no part breaks the one-price rule, so no line is hidden from the plan.

**Decided in-stage** (the lead can veto any):
1. **A split line goes to an existing order of the chosen supplier, not to a new one.** The AC names two proven changes: an order's supplier, or a line moved between orders. These alone give the AC's result, so there is no intent gap. Creating an order for each split line (6 more rows, proven for FR-16) was rejected: the AC does not name it, it needs values the plan would have to invent (placed date, order value), and it adds orders Sam never approved. Sam sees the same thing either way, because no screen text names or numbers a purchase order.
2. **"Whole" looks at the lines on order.** Three of the six changed orders also hold lines that the old supplier has already shipped, so those orders name the new supplier afterward. The shipments keep their own supplier, and the on-time cube and `on_time_share` read the shipment's supplier, so the on-time counts do not move. The stricter reading (every line of the order must move) would move nine lines between orders for no gain in any figure.
3. **The target has the same status as the present order.** An open order with nothing shipped therefore never receives a part-shipped line, which would take its other lines out of "stop buying".
4. **The target holds a line on order.** This avoids adding a line to an order whose other lines "stop buying" has cancelled.
5. **"Changed since the decision was raised"** is checked by what the press rests on: the decision is still returned and the amount is the amount shown (`Approve.Recheck`, AD-10). Every command that changes data recomputes the open decisions, so a changed supplier choice also reaches the served text before a press.
6. **Public text (veto window):**
   - `option.move-short.result` and `option.move-all.result`: "You moved {lines}: {units}, {value}. {to} is now the supplier." The sentence with the supplier starts with it, so the fallback "A supplier" reads correctly. The value before and after is the effect line the answer and the entry already carry, so the sentence does not repeat it.
   - `note.move-short` and `note.move-all`: "{to} gets {lines} ({units}, {value}). About {late} of all {allLines} expected late."
   - `note.keep`: "Nothing moves. About {late} of all {allLines} expected late."
   - `keep` gets no `.result`: its answer is its name and "Nothing was changed.", as stop buying's `keep`.
7. **README content on Approve (veto window):** an order whose lines on order all move changes its supplier; a line whose order also holds a line that stays moves to an order that supplier already has, and keeps its requested dates; a failure puts every line back and is logged as failed; shipments already sent keep their supplier. The number of orders is not stated, because `expected/` does not hold it. File name `39-move-suppliers.md`: it sorts just before Epic 24's `39-order-short-parts.md`, and neither part refers to the other.
8. **Two new figures** (`move-short.after`, `move-all.after`), so that the README and the tests read the "after" value from `expected/` and do not type it. Sibling: `stop-buying.after.value`.

**Known limits (accepted):** when a line and its order both lack a requested date, a split line would take the target's; no such order exists in the data. A split line that is already part shipped would leave its shipment line naming the old order; none exists in the data.

**Implement notes (2026-12-12):**
- `plan` answers `keep` with an empty plan only when the decision is still raised: a press of any option after the decision has gone is a ValueError ("no longer raised"), and so is an option the decision does not offer (move-short with no line for a short part).
- An order or a line with no requested delivery date sorts after every order with one when the nearest target is chosen; the supplied data has none.
- The chosen supplier is always a row of the supplier table (the engine chooses among that table's rows), so the plan's supplier check is reached in tier 1 through `_checked` and not through the tables.
- A split line's dates: its own requested ship date where the line records one, else its order's; its delivery date is the engine's (`on_order` `requested`), which is the line's own, else its order's.
- The tier 2 class kills its press object after it saves a changed record: the process otherwise reads that stale object back from `OcuDocket.Store.Press` when it opens the same id (the change item ended the record in another process).
- Needs planning change (for the lead): the tier 3 job's minute budget in `ci.yml`, pinned by `ci/tests/package-files.test.sh` (both held), has no entry for this script (155 s); not edited.

**Needs held-file grant:** none.

**At the merge with Epic 24 (the lead's union, no edit now):** add `order-short-parts__all` to `QuietUids` and `RealUids` of `MoveSuppliersPlanTest` and `MoveSuppliersListTest`, and `move-suppliers__all` to Epic 24's equivalents. Epic 24's executor changes (numeric properties, read-back of creates) do not touch these plans: they send strings, in `set` rows only.

**Needs planning change:** none required. For the lead to route to the PRD addendum, section 8 (held): moving a line to an order that already holds the same `lineNumber`, together with setting the line's two requested dates in the same call, works and reverses exactly.

**Ledger (Rule 17):** DW-622 is addressed: the matrix row "DW-622", its AC, Decided in-stage 6, and the catalog, tier 1 and tier 2 tasks.

**Architecture decisions (Rule 6):** AD-1 (`plan` is pure); AD-4 (engine quantities only, no engine function); AD-7 (a settled decision is not raised again); AD-9 and AD-10 (recheck, press record, change item); AD-11 (one row for each operation, executor only, reverse-order put-back, values from lines); AD-13 (keys are `uid`s, writes through the data API); AD-14 and AD-28 (nothing in the contract, the API or the screen); AD-15 (catalog text, date and id strings only in the plan). No AC contradicts an AD.

**Extend, don't copy (Rule 2):** `plan` follows `stop_buying.plan` and reuses its `MIDNIGHT`, `_orders` and `_ship_day`. `MoveSuppliersPlanTest` extends `DecisionPlanCase` and calls `MoveSuppliersListTest` for its figures and `ExecutorTest.Canon` for records. Its state and KPI handling repeats `ShortTodayPlanTest`'s, because that class is held and cannot be made the shared home now (the same reason as DW-621). The tier 3 script repeats the siblings' helpers, as each of those scripts does.

**Integration (Rules 1, 2):**
- Consumes: Story 25.1 (`_worked`, catalog, `expected/`); Epic 22 (`supplier_choice`, `on_order`); Epic 10 (executor, journal, Approve, log, large-amount step); Epic 9 and 11 (Shape, decision screens).
- Consumed-by: Epic 26 (the five-decision step 3 journey); the README assembly; the online demo's presses (Epic 18) once step 3 is on there.

## Verification

All commands run from the working directory, each in one foreground call with `timeout: 600000`. `TMPDIR` and `OCD_STACK_ROOT` are set to the session scratchpad. **Throwaway environment for every data write:** the `ci/stack.sh` stacks below, one at a time, started only after `docker compose ls -a | grep ocd-epic-25` shows nothing. Never the dev slot.

**Commands:**
- (loop) `cd python && python3.12 -B -m unittest tests.test_move_suppliers tests.test_move_suppliers_plan tests.test_move_suppliers_catalog tests.test_readme_move_suppliers tests.test_plugins tests.test_items tests.test_recompute_plan tests.test_stop_buying tests.test_reference_figures` -- expected: OK.
- (loop) `python3 -I ci/catalogs.py check && python3 -I ci/steps.py check && python3 -I ci/readme.py check` -- expected: exit 0, no FAIL.
- (once) `bash ci/tests/python-unit.test.sh > "$TMPDIR/pyunit.log" 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' "$TMPDIR/pyunit.log"` -- expected: rc=0 and no line. A DW-578 flake is noted, not fixed.
- (once) `bash ci/static-checks.sh` -- expected: rc 0.
- (once) `git diff --stat -- contract web src/OcuDocket/Api src/OcuDocket/Flow python/ocudocket/engine release/steps` -- expected: empty.
- (once) One stack: `bash ci/stack.sh up --name s252` (add `OCD_STACK_CAP=8` to that one call only if it refuses at the cap). One class per call through `ci/stack.sh session --name s252`, namespace `SC`, run as `ci/tier.sh` runs it (`^UnitTestRoot`, `%UnitTest.Manager.DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete")`). Read the uncompleted-analysis count before and after each class (up to 90 s to settle). In this order:
  - `OcuDocket.Test.Flow.MoveSuppliersPlanTest` alone on the fresh stack (E16 B-1), then `OcuDocket.Test.Flow.MoveSuppliersListTest`;
  - the shared surfaces: `OcuDocket.Test.Flow.ShortTodayListTest`, `OcuDocket.Test.Flow.ShortTodayPlanTest`, `OcuDocket.Test.Flow.StopBuyingPlanTest`, `OcuDocket.Test.Flow.ExecutorTest`, `OcuDocket.Test.Flow.ApproveTest`, `OcuDocket.Test.Ops.FigureGateTest` (F-15), `OcuDocket.Test.Tier3.Flow.CandidateReconcileTest`;
  - then, one per call, with `OCD_TIER_STACK=s252 OCD_TIER_URL=<url from ci/stack.sh info> OCD_TIER_ROOT=$PWD`: `bash ci/tier3/approve.test.sh`, `bash ci/tier3/confirm.test.sh`.
  - Expected: each total equals its Test methods with 0 failed, each script exits 0, and no class leaves the count above its before value. Then `bash ci/stack.sh down --name s252`.
- (once) With no other stack of this worktree up: `OCD_TIER_ROOT=$PWD bash ci/tier3/move-suppliers.test.sh > "$TMPDIR/t3-ms.log" 2>&1; echo rc=$?` -- expected: rc=0, `move_suppliers_fails=0`. Afterwards `docker compose ls -a | grep ocd-epic-25` is empty.
- `ci/tier3/settled-reset.test.sh` runs in the lead's full tier 3: it needs the tier stack and a second one at the same time, which the one-stack rule forbids here, and it runs with step 3 off.

**Manual checks (lead smoke, on a throwaway stack with step 3 on):** open the decision on the screen. "Move all lines" opens the large-amount step with "Agree to move $131,166.50", and "Go back" changes nothing. Approving the recommended option asks nothing and shows the notice with both values.

**Shared surfaces:** the kind's stored detail (`acts`, the param `allLines`) and its served notes (`test_move_suppliers`, `test_move_suppliers_catalog`, `MoveSuppliersListTest`); the figure names of `move-suppliers.json` (`test_reference_figures`, `FigureGateTest`, the README check; the file list is unchanged); the catalog lint and dump (`ci/catalogs.py`); the plug-in scan (`test_plugins`, `ci/steps.py`, `CandidateReconcileTest`); the purchase orders and lines that `StopBuyingPlanTest` and `ExecutorTest` read, each put back by this story's class; the approve, confirm and settled-reset scripts; the tier 3 script list and the `docs/readme/` order (both by pattern). No browser test lists this decision.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Mutations to record (Rule 19), at least one per AC, during implement** (apply, observe red, restore with `git checkout -- <file>` or a copy, confirm `git status --short` unchanged):
- Change the supplier on every order that holds a moved line (ignore the split): the tier 1 fall test goes red (the fall is 20888.00), and so does tier 2 (b).
- Leave the two dates out of a line row: the "nothing else changes" test goes red.
- Count every line of the order for "whole", in place of the lines on order: the shipped and cancelled line case goes red.
- Choose the target by uid alone; drop the same-status condition; drop the line-on-order condition: each target test goes red.
- Drop the part check: the missing-part test goes red.
- Misspell `purchaseOrderId` as `purchaseOrder` in the plan: the tier 2 read-back goes red.
- Skip the put-back in `Executor.Apply` (the stack's own copy only): tier 2 (c) and (d) go red.
- Skip the amount check in `Approve.Recheck` (the stack's own copy only): tier 2 (g) goes red.
- Set `move-all`'s amount below the large amount: tier 2 (e) and tier 3 check 2 go red.
- Change a word of `.result`: the catalog test and tier 3 check 4 go red.
- Change a README figure: the README test goes red.
- Drop "of all {allLines}" from a note: the catalog test goes red.

**Mutations recorded (Rule 19, implement stage):** each applied to the working tree (or the stack's own copy), observed red, restored from a copy in the scratchpad, and the file's checksum read again equal.
- mutation: change the supplier on every order that holds a moved line (`if on_order[...] <= moves` replaced by `if True`): tier 1 `test_applied_the_value_on_order_with_unreliable_suppliers_falls_by_the_amount_of_the_option`, `test_every_moved_line_ends_with_the_supplier_choice...` and 8 more go red (the fall is 20888.00, `test_changing_the_supplier_on_every_order...` pins the figure); tier 2 (b) also goes red on the stack (the plan sends 12 values, and the amount is not move-short.after).
- mutation: leave the two dates out of a line row (`if day is not None` replaced by `if False`): tier 1 `test_nothing_else_changes_over_every_line_of_the_dataset` and `test_a_line_with_no_date_of_its_own_gets_its_orders_dates_written_on_it` go red.
- mutation: count every line of the order for "whole" (every row of the line table added to the order's lines): tier 1 `test_an_order_whose_lines_on_order_all_move_is_whole_though_it_holds_a_line_that_is_no_longer_on_order` and 13 more go red.
- mutation: choose the target by uid alone: `test_the_target_is_the_order_whose_requested_delivery_date_is_the_fewest_days_from_the_lines`, `test_with_two_orders_the_same_days_away_the_earlier_date_wins` and `test_with_two_orders_on_the_same_date_the_lower_uid_wins` go red. Drop the same-status condition: `test_an_order_with_another_status_is_not_a_target`, `test_a_target_is_an_order_of_the_chosen_supplier...` and `test_a_split_line_with_no_target_order_has_no_plan_naming_the_line` go red. Drop the line-on-order condition: `test_an_order_with_no_line_on_order_is_not_a_target` and `test_the_fall_holds_after_the_stop_buying_cancel_plan` go red.
- mutation: drop the part check: `test_a_moved_lines_part_that_the_product_table_lacks_has_no_plan_naming_the_part_and_the_line` goes red.
- mutation: misspell `purchaseOrderId` as `purchaseOrder` in the plan: on a reloaded stack `MoveSuppliersPlanTest` goes red in 7 of its 8 tests (read-back, the plan's values, the put-back).
- mutation: skip the put-back in `Executor.Apply` (the stack's own copy, `If known Set known = 1`): `MoveSuppliersPlanTest` (c) both tests and (d) go red (3 of 8); the stack was reloaded after it.
- mutation: skip the amount check in `Approve.Recheck` (the stack's own copy): (g) goes red (1 of 8); the stack was reloaded after it.
- mutation: set move-all's amount below the large amount (the setting large-amount written as 200000.00 through the data API on the stack, put back and read back as 10000.00): (e) goes red on "move-all asks first, with its agree label" (1 of 8). Tier 3 check 2 goes red the same way with the default of `LargeAmountSetting` changed in the tree for one run: `FAIL asks first: ... move-all reads ... asksFirst False`.
- mutation: change a word of `.result` ("is now the supplier." to "is the supplier now."): tier 1 `test_the_result_sentence_of_each_move_option_says_what_was_moved_and_who_is_now_the_supplier` goes red (3 subtests), and tier 3 check 4 goes red (`FAIL answer: ... the sentence is 'You moved 12 lines: ... is the supplier now.'`).
- mutation: change a README figure ("$122,933.50 on order" to "$122,933.51 on order"): `test_with_step_3_on_readme_py_reads_every_marker_of_the_part_and_each_matches_with_none_skipped` goes red.
- mutation: drop " of all {allLines}" from the notes: `test_each_note_states_the_expected_late_count_out_of_all_the_lines_on_order`, `test_the_three_notes_of_the_item_are_the_quoted_words...` and `test_every_placeholder_is_a_parameter_in_scope...` go red.
- mutation: drop the supplier condition of `_targets` (`order["supplier"] == worked["chosen"]`; it also keeps out every order the plan turns over): `test_no_target_is_an_order_that_the_plan_turns_over` and 10 more go red.
- mutation: read every line's own ship date, not only those of the unreliable suppliers' lines (`if row["ID"] in uids` dropped): `test_a_date_that_an_unrelated_line_cannot_be_read_from_does_not_refuse_the_plan` goes red.
- mutation: skip the supplier-table check in `_checked`: `test_a_chosen_supplier_that_the_supplier_table_lacks_has_no_plan_naming_the_supplier` goes red.
- mutation: reverse the operations (lines before orders): `test_the_order_rows_come_first_then_the_line_rows_each_in_the_row_order_of_the_first_moved_line` and `test_every_operation_is_a_set_and_the_recommended_plan_is_6_order_rows_then_6_line_rows` go red.

**Mutations recorded (Rule 19, QA stage 1):** each applied to the working tree, observed red, restored with `git checkout -- <file>`, the checksum read again equal and `git status --short` unchanged.
- mutation: `move-all` plan skips the last whole order (`whole = whole[:-1]` for `move-all`) → tier 1 `test_the_move_all_plan_changes_the_supplier_of_each_order_and_nothing_else` and `test_applied_the_value_on_order_with_unreliable_suppliers_falls_by_the_amount_of_the_option` (0.00 left) go red.
- mutation: `keep` returns one operation → tier 1 `test_keep_has_no_operation_and_no_record` goes red.
- mutation: drop the option check (`if False:`) → tier 1 `test_an_unknown_option_and_a_decision_that_is_no_longer_raised_have_no_plan` goes red.
- mutation: a line takes its order's ship date, not its own (`own[...] or` dropped in `_worked`) → tier 1 `test_a_split_line_that_records_its_own_dates_keeps_them_and_a_date_that_neither_records_is_left_out` and `test_after_the_stop_buying_defer_plan_the_rows_and_the_plan_hold_the_ship_dates_the_lines_then_record` go red.
- mutation: ignore the split (`if on_order[...] <= moves` replaced by `if True`), run through `ci/tier3/move-suppliers.test.sh` → tier 3 check 6 (`rows: no line changed its order`) and the new check 6b (`value: read again it is '110278.50', not 122933.50`) go red, so AC 2 holds at tier 3 as well as in tier 2 (b).
- mutation: the decision log entry stores no figures (`Flow/Approve.cls`, the `EntryOf` call given `[]`; restored by `git checkout`) → tier 3 check 7 (`log: ... the entry's figures read [] ...`) goes red alone; the answer, the record and the list checks stay green (AC 6: the log entry states the value before and after).

**Mutations recorded (Rule 19, code review 1):** the Python and README ones on a copy of the tree in the scratchpad, the ObjectScript ones in the throwaway stack's own copy, each put back; the working tree was never mutated.
- mutation: `_near` without `abs`, and `_near` by the earliest date alone → `test_the_target_is_the_order_whose_requested_delivery_date_is_the_fewest_days_from_the_lines` goes red for each.
- mutation: `_near` without the uid → `test_the_same_rows_in_another_order_give_the_same_plan` goes red.
- mutation: an undated order first, and no guard for a missing date → `test_an_order_or_a_line_with_no_requested_delivery_date_comes_after_every_dated_one` goes red for each; a date written for a line that has none → that test and the own-dates test go red.
- mutation: a decision that is no longer raised gives an empty plan → `test_an_unknown_option_and_a_decision_that_is_no_longer_raised_have_no_plan` goes red (matrix row "no longer raised").
- mutation: `Executor.CheckRow` checks references of a `create` only → tier 2 (h) `TestARowOfThePlanThatNamesNoSupplierOrOrderIsRefusedBeforeAnyCall` goes red alone (AC 2); the product itself then accepts an order of a supplier that does not exist.
- mutation: `Approve.Recheck` goes on after a plan that cannot be worked → tier 2 (g) `TestAPressWhosePlanIsRefusedFailsWithNoExecutorCallAndNoChangedRow` goes red alone.
- mutation: `Executor.OldValues` leaves out a field that was empty → both tests of tier 2 (c) go red on "no sent supplier, order or date is left on a row" (AC 5); the SQL snapshot of the effective dates stays green.
- mutation: `Approve.Run` does not settle the candidate → tier 2 (b), (e) and (f) go red, (b) also on "the decision stays settled" (AC 6, AC 9).
- mutation: test (g) without `Kill press` → "the press is failed" goes red (DW-626's cause).
- mutation: the README without the limit of the put-back, with a changed supplier name, with another supplier, and a changed default share → `test_readme_move_suppliers` goes red for each.

**DW-597, diagnosed (code review 1).** `DecisionPlanCase.Press` lists the record before its issue's analysis waits. When the product's minute task starts the analysis in the one to two seconds before the press settles the record, the product closes the issue while the analysis is in "running custom bp", and that process waits for good. With `Issues.Analyze` called at that moment on the stack, each of the 6 press tests leaves one. A wait at the clean-up does not help: the issue reads closed already. A wait for the workflow task before the press does, at up to a minute for each test. A real press cannot meet it, because the reconciler lists a decision only when its analysis waits.

**Code review 1, run on the final tree:** python-unit rc=0 (1592 tests); static-checks rc=0; the protected-path diff is empty. `MoveSuppliersPlanTest` 10 of 10, alone and first on each of two fresh stacks, and `MoveSuppliersListTest` 3 of 3 on both. On the first stack, after the mutations were put back, also `StopBuyingPlanTest` 5 of 5 after them; the orders' suppliers and statuses then read as supplied, and no line holds a date of its own. Tier 3 `move-suppliers.test.sh` rc=0, `move_suppliers_seconds=144`, `move_suppliers_fails=0`. Every stack was taken down.

**QA stage 1 (QA):** `ci/tier3/move-suppliers.test.sh` gained check 6b (the instance works `move-all`'s amount again from the lines after the press: it is `move-short.after` of `expected/` and equals the money at risk less the value of `move-short`) and check 7 now compares the log entry's own figures with the money at risk and `move-short.after` of `expected/` (before, it compared them only with the answer's). No test class or tier 1 test was added: every AC and matrix row already had a pinning test. Run on the final tree: (loop) 356 tests OK; static-checks rc=0; tier 3 rc=0, `move_suppliers_seconds=120`, `move_suppliers_fails=0`; on one stack `q252` (taken down): `MoveSuppliersPlanTest` 8 of 8, `MoveSuppliersListTest` 3 of 3, `FigureGateTest` 3 of 3 (F-15); `test_reference_figures` is in the loop. DW-626 not seen in this run.

**Run at implement (results):** (loop) 354 tests OK; catalogs, steps and readme checks exit 0; python-unit 1585 tests rc=0; static-checks rc=0; the protected-path diff is empty. One stack `s252`: `MoveSuppliersPlanTest` 8 of 8, `MoveSuppliersListTest` 3 of 3, `ShortTodayListTest` 3 of 3, `ShortTodayPlanTest` 8 of 8, `StopBuyingPlanTest` 5 of 5, `ExecutorTest` 22 of 22, `ApproveTest` 28 of 28, `FigureGateTest` 3 of 3, `CandidateReconcileTest` 19 of 19; `approve.test.sh` approve_fails=0, `confirm.test.sh` confirm_fails=0; the stack was taken down. Tier 3: `move-suppliers.test.sh` rc=0, move_suppliers_seconds=155, move_suppliers_fails=0. `ShortTodayPlanTest` and `ApproveTest` each left one uncompleted analysis (their own candidates, `short-today__PART001` and `zz-test-decision__all`) that did not settle in over 90 s; this story's two classes left none (DW-507).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `move_suppliers.plan` now changes the supplier on the moved lines: one `set PurchaseOrder` for each order whose lines on order all move, and one `set PurchaseOrderLine` (new order, own dates) for each moved line of a split order, to an existing order of the chosen supplier. Added the `allLines` param, the `move-short.after` and `move-all.after` figures, the `.result` sentences and the DW-622 notes, the README part, and tests at tiers 1, 2 and 3.

**Files.** `python/ocudocket/kinds/move_suppliers.py` (plan, helpers, figures); `expected/supplied/2026-12-11|14/move-suppliers.json` (two figures); `src/OcuDocket/Text/MoveSuppliers.cls` (results, notes); `python/tests/test_move_suppliers_plan.py`, `test_readme_move_suppliers.py` (new), `test_move_suppliers.py`, `test_move_suppliers_catalog.py`; `src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls` (new), `MoveSuppliersListTest.cls`; `ci/tier3/move-suppliers.test.sh`; `docs/readme/39-move-suppliers.md`.

**Review.** 32 findings: 2 patched entries at medium (the unrelated-line date read in `_line_dates`, the unfalsifiable turned-over test), 3 low patches (helper `applied`, mutation lines), 2 deferred (the tier 3 time budget in held files; a possibly stale press object), 25 rejected with reasons in the triage log. Follow-up review recommended: true, because two medium entries were patched on a first pass; the unverified risk is that the narrowed `_line_dates` is pinned at tier 1 only.

**Verification.** (loop) 354 tests OK, catalogs, steps, readme checks exit 0, re-run after the patches in the changed files (`test_move_suppliers_plan` 62 OK). (once) python-unit rc=0; static-checks rc=0; protected-path diff empty. Tier 2 on one stack `s252`: `MoveSuppliersPlanTest` and `MoveSuppliersListTest` All PASSED after the patches; the ignore-the-split mutation turned tier 2 (b) red on a reloaded stack and was restored (checksum equal). The other tier 2 classes and `approve`/`confirm` scripts ran green in the implement pass (no ObjectScript changed since). Tier 3 `move-suppliers.test.sh` rc=0, `move_suppliers_seconds=151`, `move_suppliers_fails=0`. No stack is left up.

**Residual risks.** DW-507 (uncompleted analyses left by the held `ShortTodayPlanTest` and `ApproveTest` in the implement pass, not confirmed against a baseline). The tier 3 time budget in held files (see `deferred`).
