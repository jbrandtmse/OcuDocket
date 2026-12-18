---
title: 'Fix the delivered-shipment cube check that turned red with the calendar'
type: 'bugfix'
created: '2026-12-14'
status: 'done'
baseline_revision: '1ef239f8352028aaf26f41a8b2062392bf0d0839'
baseline_commit: '1ef239f8352028aaf26f41a8b2062392bf0d0839'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Since about 2026-12-14T01:00Z, `OcuDocket.Test.Flow.MoveSuppliersPlanTest:TestAnApproveOfMoveShortLeavesAShipmentAlreadyDeliveredWithTheEarlierSupplier` fails at "the product's synchronization took the delivered shipment into its cube" (`OnTimeCase`). The test reads the product's shipped `SupplyShipmentCube` level `[actualVsRequestedDelivery].[H1].[status]`. For a shipment with no arrival, that level's source expression (`SC.Core.Util.CubeUtil.getHoursLateWithDefaultActual`) measures lateness against the wall clock. The shipment `DeliverOne` picks for move-short is due at 2026-12-14 09:00:00, so from 01:00Z to 17:00Z that day it reads OnTime both before its delivery (now is within 8 hours of the due time) and after it (arrival = due time, 0 hours). The cube text then does not change. The fault is in the TEST: OcuDocket code reads no wall clock here, and the product's behavior is not ours to change.

**Approach:** `ProductCube` reads only cube cells that have no wall clock in them. Those are each supplier's shipments on the way and delivered (`[actualTimeOfArrival].[H1].[value]`: a null replacement and a range on the stored arrival), and each supplier's delivered shipments by `actualVsRequestedDelivery` status (two stored times). The delivered check then states exactly which cells move: for the delivered shipment's supplier, one fewer on the way, one more delivered and one more delivered on time, with every other cell the same. A scratch harness shows the fixed class green on today's date and at emulated instants past December 20 and past January 31. It emulates a later date by shifting the due times of the shipments on the way, so that "now minus due time" is what the later date would give.

## Boundaries & Constraints

**Always:**
- Edit only `src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls` (`ProductCube`, a new helper beside it, `OnTimeCase`'s delivered assert, and the class header's item (i)). The test keeps its meaning (DW-628): an Approve of either option leaves every supplier's delivery record in the product's own cube as it was, and the product's synchronization takes the delivered shipment into that cube.
- Every cube cell the test compares must be free of the wall clock: no level whose source expression reads the current time for a row the test compares (`getHoursLateWithDefaultActual` with a null arrival). The test reads no clock (AD-3; `ci/clock.py check` passes).
- Constant MDX and SQL text, with values passed as parameters where SQL takes any (U-130). A supplier name comes from `SC_Data.Supplier` by uid. On the stack it equals the cube's `supplier.name` label (measured for all 6 suppliers).
- Record the red first. The live red (below) is this plan's evidence. The implement stage reproduces it on the baseline through the harness at the emulated instant 2026-12-14T09:00Z before it changes the class.
- Use one throwaway stack (`ci/stack.sh up --name e33-8<x>`, `OCD_STACK_CAP=8` if the cap refuses), taken down when its work is done. Every shift the harness makes is put back and read back before the stack goes down.

**Never:**
- Change product code, the SC product, `ProductTasks`, the dataset, `demo/**` or a held file. Never raise the pool size of "Run Issue Analysis".
- Weaken the assert into one that cannot fail, drop it, or make it conditional on the date. Never pick the shipment, or skip the check, by reading the clock.
- Commit the harness. It reads the wall clock and writes product rows: it is a scratchpad script (`e33-8-*.cos`), run only on the throwaway stack.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Delivered check, any date | move-short (shipment `a91f55ee…`, SUP-0005 Prairie Crunch Snacks, due 2026-12-14 09:00) or move-all (`3b54a2d2…`, SUP-0005, due 2026-12-16 09:00) delivered at its due time, then Synch | `cubeBefore` equals `cubeSupplied` with that supplier's InTransit cell minus 1, Delivered plus 1 and Delivered-OnTime plus 1. All other cells are equal, on today and at every emulated instant | A cube that cannot be read gives an empty text, and the assert fails, naming the cells |
| Reads as before after the Approve | Approve of the option, Recompute, Synch | `ProductCube()` equals `cubeBefore`, deterministically: no on-the-way row can cross a ±8 h boundary between the two reads | none |
| Not delivered (the two siblings) | delivered = 0 | Unchanged behavior: no cube-change assert; the before and after texts are equal | none |
| Old code at the emulated instant 2026-12-16T09:00Z | baseline class, harness shift | The move-all delivered test is red and the move-short delivered test is green. This shows the harness reaches the wall-clock level | Harness puts every due time back and reads it back |

</intent-contract>

## Code Map

- `src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls` -- the only file changed. L1-27 is the class header; its item (i) describes the product cube check. L568-573 is `Synch` (wraps `Test.Product.ProductTasks.Synch` = `SC.Core.Tasks.SynchCube.OnTask`, in process). L575-594 is `ProductCube`, which now reads `[actualVsRequestedDelivery].[H1].[status]` x `[supplier].[H1].[name]` (the wall-clock level). L596-608 is `LabelText` (reuse). L681-701 is `DeliverOne`: it picks the first plan `PurchaseOrder` row's on-the-way shipment (`ORDER BY s.uid`) and writes arrival = due time through `Product.DataApi.Update`. L714-759 is `OnTimeCase`, with the delivered assert at L731, `cubeSupplied` at L721 and the after-Approve compare at L745. L771-779 are the two delivered tests.
- `irislib/SC/Core/Analytics/Cube/SupplyShipmentCube.cls` (read-only, has source) -- the levels. `actualVsRequestedDelivery.status` = `getHoursLateWithDefaultActual(requested, actual)`, ranges `(,-8)` Early, `[-8,8]` OnTime, `(8,)` Late. `actualTimeOfArrival.value` = the stored arrival, null replacement `InTransit`, range `(-100000,)` Delivered. Neither uses the clock for a delivered row, and the second never does.
- `irislib/SC/Core/Util/CubeUtil.cls` (deployed stub; doc comment only) -- `getHoursLateWithDefaultActual`: when the arrival is missing, it uses the current time. Measured on stack `e33-8a` at 03:32Z: `("2026-12-11 00:00:00","")` gave 75.54 (now minus due time, in hours); `("2026-12-11 00:00:00","2026-12-13 00:00:00")` gave 48; `(R, R)` gave 0.
- `src/OcuDocket/Test/Product/ProductTasks.cls` L12-20 (`Synch`) -- reuse unchanged. The product's `SC.Tasks.MasterTask` also runs `SynchCube` every minute, so a "skip Synch" mutation is not deterministic. Use the mutation under Verification.
- `src/OcuDocket/Test/Flow/DecisionPlanCase.cls` L44-53 (`PlanOf`) -- the harness calls it to name each option's shipment (it needs `^OcuDocket.Config("steps")="0 1 2a 3"`, put back after).
- Measured on `e33-8a` (dataset as installed): 1,777 supply shipments, 110 on the way, due 2026-12-02 .. 2026-12-20 (all at 09:00:00). Delivered and on-the-way counts by supplier (SUP-0001..6): 304/13, 292/21, 276/20, 259/23, 267/18, 269/15. The supplier x `actualTimeOfArrival.value` query and the supplier x status query with `WHERE [actualTimeOfArrival].[H1].[value].&[Delivered]` both prepare and run, and their counts agree with SQL (for example SUP-0003: 276 delivered = 202 Early + 45 OnTime + 29 Late; 20 in transit). Shifting the due time of all 110 on-the-way shipments by -49 days left both plans byte-identical (move-short 12 rows, move-all 50 rows); put back and read back, 0 differing.

## Tasks & Acceptance

**Execution:**
- [ ] Scratchpad `e33-8-harness.cos` (not committed) -- write the date harness. For an emulated instant E, it computes Δ = E − now (seconds, from `$ZTIMESTAMP` in the scratch session), notes every on-the-way shipment's `requestedTimeOfArrival`, writes each as R − Δ through `OcuDocket.Product.DataApi.Update`, runs `ProductTasks.Synch()`, and prints both the old-level text (the baseline `ProductCube` query) and the new `ProductCube()` text. It then puts every due time back and reads back 0 differing. -- It emulates a later wall clock, because only on-the-way rows call the clock and they see now − R.
- [ ] Baseline (before any edit), on a fresh stack -- (1) run the class alone and record the result at the wall-clock time (red only between 01:00Z and 17:00Z on 2026-12-14). (2) Through the harness, run the two delivered test methods (`DebugRunTestCase`'s 4th argument) at E = 2026-12-14T09:00Z (move-short red), at E = 2026-12-16T09:00Z (move-all red, move-short green), and at E = 2026-12-21T09:00Z and E = 2027-02-01T09:00Z (both green, old code). -- The red is shown first, and the harness is shown to reach the level.
- [ ] `src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls` -- `ProductCube(Output suppliers)` returns one text made of two parts, in cube order. The first is cells `<supplier>/<InTransit|Delivered>=<n>;` from supplier x `[actualTimeOfArrival].[H1].[value].Members`. `suppliers` is the row count of this query. The second is cells `<supplier>/Delivered.<Early|OnTime|Late>=<n>;` from supplier x `[actualVsRequestedDelivery].[H1].[status].Members` `WHERE [actualTimeOfArrival].[H1].[value].&[Delivered]`. It returns an empty text if either query fails. Add `ClassMethod Bumped(text As %String, name As %String) As %String`: the text with `<name>/InTransit` minus 1, `<name>/Delivered` plus 1 and `<name>/Delivered.OnTime` plus 1 (an empty cell counts as 0, and a cell missing from the text is an empty string, never an error). In `OnTimeCase`, after `DeliverOne`, read the supplier's name by constant SQL (`SELECT name FROM SC_Data.Supplier WHERE uid = ?`) and replace L731 with `Do $$$AssertEquals(cubeBefore, ..Bumped(cubeSupplied, name), "the product's synchronization took the delivered shipment into its cube: one fewer on the way, one more delivered, on time, for " _ name)`. Rewrite header item (i) and the `ProductCube` doc comment to say which levels are read and why (no wall clock in any compared cell). -- This removes the wall clock and makes the assert exact, so it is still falsifiable.
- [ ] Fixed class, fresh stack -- run the class alone at today's wall clock (16 of 16 pass). Then use the harness at E = 2026-12-14T09:00Z, 2026-12-16T09:00Z, 2026-12-21T09:00Z and 2027-02-01T09:00Z. At each E: the new `ProductCube()` text is byte-identical to today's text, and the old-level text differs from it at least once. With the shift in place, run the four `OnTimeCase` tests by name; all four must pass at each E. Also run the whole class once under the 2027-02-01 shift. A test outside the four that is red only under the shift is recorded with its assert and is not this story's to fix: the shift changes the due times its inputs read, and the unshifted run is the one that must be 16 of 16. -- This is the any-date proof.
- [ ] Fixed-date list (Design Notes, U-249 (b)) -- no file changes: no listed date flips a result outside this test (see the list).

**Acceptance Criteria:**
- Given the baseline class on a fresh stack, when it runs at a wall-clock time between 2026-12-14T01:00Z and 17:00Z (or at the harness instant 2026-12-14T09:00Z), then `TestAnApproveOfMoveShortLeavesAShipmentAlreadyDeliveredWithTheEarlierSupplier` fails at "the product's synchronization took the delivered shipment into its cube", and that is the only failure.
- Given the fixed class on a fresh stack, when it runs alone at today's wall clock and with the harness at 2026-12-14T09:00Z, 2026-12-16T09:00Z, 2026-12-21T09:00Z and 2027-02-01T09:00Z, then all 16 tests pass at today's wall clock. At each emulated instant the four `OnTimeCase` tests (both delivered tests and both not-delivered tests) pass, and the new `ProductCube()` text is the same at all of them.
- Given the fixed delivered assert, when `DeliverOne` is mutated to record the arrival as the due time plus 2 days, then the delivered assert goes red (Delivered.Late moves instead of Delivered.OnTime). After the revert, `git status --short` and `git diff --stat` are as before.
- Given the harness, when it ends, then every on-the-way shipment's due time reads as it did before (0 differing), and `docker compose ls -a | grep ocd-epic-33` is empty when the stage returns.

### Review Findings

Code review 1 (2026-12-14, full-opus: Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor, plus the stage's own check). 15 rows, 5 entries after grouping, all low; 10 rejected.

- [x] [Review][Patch] A red of the delivered assert logs neither cube text: `AssertEqualsViaMacro` adds the values only when no description is given, so a red shows the sentence alone, and a missing cell (`Bumped` empty) looks like a wrong cell (blind-hunter+acceptance-auditor) [src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls:778] — fix-risk low (logs on a red only)
- [x] [Review][Patch] The `OnTimeCase` doc comment does not state the exact product-cube change it now asserts (blind-hunter) [src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls:752] — fix-risk low (comment only)
- [x] [Review][Patch] `ProductCube` never checks the second query's row count, and `%DeepSee.ResultSet.%GetRowCount` answers 1 for an empty axis, so a delivered-by-status part with no supplier rows still passes the non-empty asserts and the "reads as before" compare covers nothing of it in the two not-delivered tests (edge-case-hunter+verification-gap) [src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls:590] — fix-risk low (one condition in the existing guard)
- [x] [Review][Patch] AC4's pin (the harness read-back) has no `mutation:` line: nothing shows the read-back can report a differing row (verification-gap; Rule 19, closed in this pass) [spec ## Verification] — fix-risk low (scratch harness on the throwaway stack, nothing committed)
- [x] [Review][Patch] AC2's committed pin is not recorded: the AC2 `mutation:` line rests on the baseline class and the harness, not on the fixed class's delivered assert, which should go red on any date if the `WHERE ...&[Delivered]` slicer is dropped (code-review stage; Rule 19, closed in this pass) [spec ## Verification] — fix-risk low (mutation, revert, one line)

Rejected:
- blind-hunter (no check that the product cube reads as supplied after the put-back): low. The row is read back (`ArrivalOf` = ""), the next delivered test runs `Synch` before it reads `cubeSupplied`, and the product's `MasterTask` synchronizes every minute. A put-back that the synchronization never picks up is unlikely, and the fix adds an assert.
- edge-case-hunter (`NON EMPTY` could drop the OnTime column or the InTransit column after the delivery, a false red): false. That happens only if the column is empty for every supplier. On the pinned dataset (`Guard`), SUP-0005 has 18 shipments on the way and every supplier has delivered on-time shipments. The failure would be a loud red, not a silent pass.
- acceptance-auditor (three helpers where the spec says "a new helper"; nothing records it): false, no named harm. `CubeCells` is the old `ProductCube` body taken out so that both queries can use it (extend, not copy), and `Bump` is part of `Bumped`. The fix would be a spec edit.
- acceptance-auditor (no committed pin for the any-date property; with the slicer dropped, the test would be green outside a ±8 h window): false. With the slicer dropped, the delivered shipment's row leaves its on-the-way status cell, and `Bumped` does not expect that, so both delivered tests go red on every date. Shown by the AC2 mutation recorded under Verification.
- acceptance-auditor (the cause statement says the status is measured "now", but DeepSee works out a source expression when it builds or synchronizes a fact): low. No code impact, and the fix is a spec edit. On a fresh stack the cube is built minutes before the test, so the red windows stand as stated.
- acceptance-auditor (the after-Approve compare is not shown red with the new cells): false. It compares the same `ProductCube` text, and the delivered assert shows that text moves by exactly three cells for one delivery. `Moved("shipment")` still checks every shipment column.
- acceptance-auditor (a red does not name the cells; AC3's "Delivered.Late" is inferred): merged into the first patch entry. AC3's cell follows from the measured `getHoursLateWithDefaultActual(D, D+48h)` = 48, which is Late.
- acceptance-auditor (two pieces of evidence are not written in the spec: AC4's empty `docker compose ls`, and move-short green at the 2026-12-16 instant): low, and the fix is a spec edit. The scratch log `e33-8-base-1216.log` shows move-short passed at 2026-12-16.
- acceptance-auditor (the U-249 (b) search left out the product source trees): false. The auditor's own spot check of those trees found two in-range dates (`Core/Config.cls` `DefaultAsOf`, a display-only instant in the web gallery), and neither flips.

## Spec Change Log

## Review Triage Log

### 2026-12-14 — Review pass
- verdicts: 22 findings (Blind Hunter 8, Edge Case Hunter 9, Verification Gap 5; the Intent Alignment Auditor reported none) — high 0, medium 4, low 18, false 0, maybe-false 0; rows below group findings by root cause (one entry patched as medium, with its three members; the other rows are low)
- findings:
  - `[medium]` `[patch]` Blind Hunter 1, Blind Hunter 2, Verification Gap 1 and Edge Case 3 (one root cause): an unreadable or empty cube text makes `cubeBefore` and `Bumped(cubeSupplied, name)` both empty, so the delivered assert and the "reads as before" assert pass vacuously — verified at `OnTimeCase` (the only guard, the `read` count, comes from the first query only). Patched: `OnTimeCase` now asserts `cubeSupplied '= ""` (delivered branch) and `cubeBefore '= ""` (every case), so both sides cannot be empty. Fresh-stack rerun: 16 of 16 pass.
  - `[low]` `[patch]` Blind Hunter 4, Edge Case 4 and Edge Case 5 (one root cause): the supplier-name lookup is not checked, so an empty name shows only as a mismatch. Patched: `OnTimeCase` asserts `name '= ""` after the lookup (one line).
  - `[low]` `[reject]` Blind Hunter 3, Edge Case 1 and Edge Case 2: `NON EMPTY` could drop a supplier's `Delivered.OnTime` row or a whole column, so `Bumped` returns an empty text. The dataset is pinned and every supplier has delivered on-time and in-transit cells (counts measured in Design Notes); a change would fail the assert loudly, not pass; a fix means inserting cells in cube order, which adds more than a direct correction.
  - `[low]` `[reject]` Blind Hunter 5 and Edge Case 7: the on-time status assumes `DeliverOne` records the arrival equal to the requested time. That is its contract in this class, and the mutation (due time plus 2 days) shows a change goes red at the assert.
  - `[low]` `[reject]` Blind Hunter 6, Edge Case 6 and Verification Gap other finding 3: a supplier name with `;`, `=` or `/`, or two suppliers with one name, would make cell keys ambiguous. The six supplier names are measured as distinct plain names; unreachable on the supplied dataset.
  - `[low]` `[reject]` Blind Hunter 7: `Bump` and `Bumped` have no direct test. Both run in both delivered tests, and the mutation reaches them; a helper test adds a test class method for edges that cannot occur on the pinned data.
  - `[low]` `[reject]` Blind Hunter 8: the `rows` output of the second `CubeCells` call is unused. It is a required output argument of the helper; harmless.
  - `[low]` `[reject]` Verification Gap 2: AC2 (any date) and AC4 (put back) are shown by the scratchpad harness, not by a committed test. The harness reads the wall clock and writes product rows, so the spec forbids committing it; the baseline red at the emulated instants is the mutation for AC2 (recorded under Verification). No second committed test is in scope.
  - `[low]` `[reject]` Verification Gap other findings 1 and 2 (the one mutation touches the OnTime to Late path; the post-Approve assert no longer sees wall-clock cells): the first is reasoning only, with the three cells asserted in one string; the second is the intended reduction, the clock-free cells.
  - `[low]` `[reject]` Edge Case 8 (spec claim: a missing cell is an empty string) and Edge Case 9 (zero rows read as a failed query): the first matches the code (`Bump` returns an empty text); the second is closed by the non-empty asserts above.
  - `[low]` `[reject]` Intent Alignment Auditor (descriptive, no finding): reading A implemented, none diverges; it notes the any-date evidence is the scratch harness and the live-cube facts are measured, not in the diff. No action.

## Design Notes

**Finding (ruling line for the lead): TEST.** Measured on throwaway stack `ocd-epic-33-e33-8a` (container clock UTC, `$ZTIMEZONE` 0). At 2026-12-14T03:28Z the class gave 15 passed, 1 failed: the target test, at `AssertTrue:the product's synchronization took the delivered shipment into its cube (failed)`. The move-all twin and both not-delivered tests passed. `PlanOf` with steps 0 1 2a 3 names move-short's shipment `a91f55ee-528e-43a5-9dfc-97b445ea05e6` (order `9c2e279b…`, SUP-0005, due 2026-12-14 09:00:00; at 03:32Z `getHoursLateWithDefaultActual(R,"")` = -5.44, so OnTime) and move-all's shipment `3b54a2d2-bdb7-4da8-80a7-f3e90a260794` (order `338e6dbc…`, SUP-0005, due 2026-12-16 09:00:00; -53.44, so Early). Delivery at the due time gives 0, which is OnTime. So the cube changes unless the shipment already reads OnTime before delivery, which happens when |now − due| ≤ 8 h. Red windows: move-short 2026-12-14 01:00Z–17:00Z; move-all 2026-12-16 01:00Z–17:00Z (inference from the measured function and the fixed plan: the same shipment, the same 8-hour rule). Outside them the old test is green: before a window, Early becomes OnTime; after it, Late becomes OnTime. The dependence is in the shipped SC cube (AD-5 records that shipped cubes read the wall clock), and no OcuDocket product code reads that cube (`grep` of `src`, `python`, `web/src` outside `Test/`: no hit). OcuDocket's own on-time figures (`CountsOff`, the tile and the KPI values) passed. So the fault is only in the test's choice of level, and it is fixed in the test.

**Lead notes (not tasks):** (1) U-249 (c): the waiver covers only the move-short test while it is red on the feature head, and ends when this story merges. The move-all twin `TestAnApproveOfMoveAllLeavesAShipmentAlreadyDeliveredWithTheEarlierSupplier` will go red the same way on the feature head on 2026-12-16 between 01:00Z and 17:00Z if this story has not merged by then (inference, from the measured due time). (2) The move-short red clears by itself after 2026-12-14T17:00Z, so a live red is available only until then. The harness reproduces it at any time.

**U-249 (a), demo dataset:** the demo installs the same supplied dataset (`demo/dataset.py`, pinned manifest), so it has the same data effect. The product's `SupplyShipmentCube` (and `SalesShipmentCube`, the same helper) reads each of the 110 on-the-way supply shipments by the wall clock. After 2026-12-20T17:00Z every one of them reads Late, permanently. Nothing the demo shows uses those levels. OcuDocket's screens, KPIs and dashboards are on OcuDocket's own cubes, built from the as-of date (AD-5). The Superset report `superset/report/datasets/SCO_data/late_supplier_shipments_1.yaml` counts only delivered shipments, by stored actual against stored requested date, with no clock. `demo/tests/browser/broker-query.spec.mjs` reads only `[IssueCube]` `%COUNT`. `demo/check-exposure.sh` lets through only the screen, its API, the dashboard viewer and Superset, not the product's own analyzer (inference from its allow-list). The dashboard viewer's broker is reachable, but `demo/caddy/broker-states.caddy` admits only the request states recorded from the dashboards. A visitor's own MDX on a product cube should therefore answer 404 (inference from that file's header, not measured). No demo change is needed.

**U-249 (b), fixed dates crossed between 2026-12-14 and 2027-01-31.** I searched `web/browser/**`, `src/OcuDocket/Test/**`, `python/tests/**`, `ci/**` (tests and install tier), `data/**`, `demo/**`, `expected/**` and the supplied dataset, for ISO dates, compact forms, horolog values and `Date.UTC`. There are 28 usages; **1 flips** (row 1, fixed by this story). A date compared only with the as-of date, another fixed date or a value passed in does not flip. `OcuDocket.Core.Clock.Now()` has a seam (`^OcuDocket.Clock("testOffset")`; `InventoryTest` L311-328 proves figures are the same 1 and 40 days on), but the product's helper reads the system time, so the seam cannot reach row 1. The `expected/supplied/<date>/` folder is chosen by `Config.AsOf()`, never by the wall clock.

| # | Where | Dates | Compared with | Flips? |
|---|---|---|---|---|
| 1 | `Test/Flow/MoveSuppliersPlanTest.cls` `DeliverOne`/`OnTimeCase`/`ProductCube` | the due times of shipments on the way, 12-14 09:00 (move-short) and 12-16 09:00 (move-all) | wall clock, through `SupplyShipmentCube.actualVsRequestedDelivery` | **yes**: 12-14 and 12-16, each from 01:00Z to 17:00Z. L745's "reads as before" can also flake if a boundary for any on-the-way row falls between its two reads, until 12-20T17:00Z. This story fixes both. |
| 2 | `Test/BI/OnTimeTest.cls:125` | 12-31, 2027-01-01 | fixed dates (pure `OcuDocket.BI.OnTime`) | no |
| 3 | `Test/BI/OnTimeMembers.cls:33` | actual 12-14T09:00Z | the requested date (the actual is set) | no |
| 4 | `Test/BI/FeedHealthTest.cls:749-753` | 12-15, 12-20, 2027-01-10 | `Cutoff` arithmetic | no |
| 5 | `Test/BI/InventoryTest.cls:67-68` | 2027-01-01/02 | as-of | no |
| 6 | `Test/BI/StepOneCase.cls:14` | 12-14 | as-of parameter | no |
| 7 | `Test/Flow/IssueKpiTest.cls:397` | 12-31/01-01 | fixed date (`Elapsed`) | no |
| 8 | `Test/Flow/OrderShortPartsLateTest.cls:20-27` | as-of 12-21 .. 2027-01-04 | as-of (the engine reads no clock) | no |
| 9 | `Test/Store/StateTest.cls:102-103` | 12-31T23:58:30Z .. 01-01 | fixed date | no |
| 10 | `Test/Flow/ExecutorTest.cls:675,683` | 12-14T00:00:00Z | string equality | no |
| 11 | `Test/Api/DecisionsAreaTest.cls` (9 lines) | 12-14 .. 12-25 deadlines | as-of (`Flow/Shape.cls:666`) | no |
| 12 | `Test/Api/ListsCase.cls:175` | 12-25 | as-of | no |
| 13 | `Test/Core/ContextTest.cls` 84, 123-134, 238-246 | snapshot 12-14, horizon 2027-01-31 | read-back values | no |
| 14 | `KpiAreaTest:401,428`, `HumidityTaskCheckTest:176`, `OnTimeCheckTest:274` | 12-14 | as-of | no |
| 15 | `Test/Flow/ShortTodayChaseTest.cls:15` | 12-14 | as-of context | no |
| 16 | `PackListTest` (8), `FormatterTest:144`, `ShapeTest:543` | 12-14 | formatter output | no |
| 17 | `Test/Rules/ReadersTest.cls:38,41` | 12-11, 12-14 | expected-folder names | no |
| 18 | `Test/Product/CandidateKpiFixture.cls:289` | week 12-14 | static fixture | no |
| 19 | `python/tests/test_order_short_parts.py`, `test_engine_*` (about 130 lines) | many | as-of (pure engine; `ci/clock.py`) | no |
| 20 | `DATES = ("2026-12-11","2026-12-14")` in about 25 python tests | 12-14 | as-of loop | no |
| 21 | `test_expected.py`, `test_agreement.py`, `test_backtest.py` | 12-14 and later | file contents | no |
| 22 | `test_weather.py:253,297`, `test_weather_feed.py:79,81` | 12-14T12:00Z | parser input | no |
| 23 | `ci/tests/stack-sh.test.sh` (19) | `OCUDOCKET_AS_OF=2026-12-14` | `.env` text | no |
| 24 | `ci/tests/readme.test.sh:156-157`, `soft-goods-readme.test.sh:79`, `demo-outside-figures.test.sh:156-157,252` | 12-14 | as-of folders | no |
| 25 | `ci/install-tier/default.sh:599-683`, `on-time.sh:4,138`, `lib.sh:727-728` | 12-14/12-15 | the install's as-of | no |
| 26 | `expected/supplied/2026-12-11/*`, `expected/supplied/2026-12-14/*` (about 110 strings) | through January 2027 | engine figures at the as-of | no |
| 27 | `data/supplied/manifest.json` | horizon 2027-01-31 | engine horizon | no |
| 28 | supplied dataset (not committed): 110 supply and 270 sales shipments on the way, 102 inventory expiries in range | 12-02 .. 12-21, expiries into 2027 | wall clock only through product cube levels that only row 1 reads | no |

There are no in-range dates in `web/browser/**` (it compares only `asOf === '2026-12-11'`), `demo/**`, `ci/tier2/**` or `ci/tier3/**`. Every wall-clock read found in test code is relative (now plus or minus seconds) or a duration, and none is compared with an in-range fixed date. Product wall-clock levels that no test reads: `SupplyShipmentCube.actualVsCommittedDelivery`, the `SalesShipmentCube` delivery levels, `IssueCube.averageOpenTime` and `ProductInventoryCube.expirationStatus`.

**Decided in-stage:** (1) Read clock-free levels instead of picking a shipment whose due time is far from today, because that pick would depend on the date the test runs. (2) The exact cell assert (`Bumped`) instead of `'=`: it is still clock-free, falsifiable by a deterministic mutation, and pins which shipment moved. (3) The other-date proof is the due-time shift harness. The container shares the Docker VM's clock (`docker` cannot set a per-container clock, and setting the VM clock would move every other lane's stacks), and the product helper reads the system time, not `Core.Clock`. A shift by Δ of the due time is exactly a shift by Δ of "now" for every row that calls the clock. Measured: a 49-day shift leaves both plans unchanged.

**Governing ADs:** AD-1 (the test reads the product's cube by MDX and runs its task only through `Test.Product.ProductTasks`; no product write outside `Product.DataApi`), AD-3 (no clock read in the test; the harness's read stays in the scratchpad), AD-5 (the shipped cubes read the wall clock; no OcuDocket KPI uses them, which is why this is a test fault), AD-22 and AD-23 (tier 2 on a `ci/stack.sh` throwaway stack).

**Reuse (Rule 2):** extends `ProductCube` and reuses `LabelText`, `Synch` and `DeliverOne` in the same class. `Bumped` has no sibling. No consumers in this story (test-only change); `Consumes:` `SC.Core.Analytics.Cube.SupplyShipmentCube` (read) and `Test.Product.ProductTasks.Synch`. `Consumed-by:` none.

**Ledger (Rule 17):** `LEDGER slice 33-8-…` is empty, so no owned entry. DW-628 (what this test pins) is unchanged in meaning.

**Held files:** none needed. `MoveSuppliersPlanTest.cls` is not in `held-files.txt`.

## Verification

Throwaway environment: `SCR=<tmp>/claude-501/s/808540221120/scratchpad; export TMPDIR=$SCR OCD_STACK_ROOT=$SCR`. Check that `docker compose ls -a | grep ocd-epic-33` is empty, then run `OCD_STACK_CAP=8 bash ci/stack.sh up --name e33-8b`. Run a class through `bash ci/stack.sh session --name e33-8b SC` with the lines `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Set ^UnitTestRoot = "/tmp/ocd-unit"` and `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","OcuDocket.Test.Flow.MoveSuppliersPlanTest","/nodelete")`. The class takes about 4 minutes, so write its output to `$SCR/e33-8-*.log`. Use `ci/stack.sh reload --name e33-8b` to load the edited class. Take the stack down with `bash ci/stack.sh down --name e33-8b`.

**Commands:**
- `MoveSuppliersPlanTest` alone on the fresh stack (loop) -- expected: 16 tests, 0 failed.
- Harness at E = 2026-12-14T09:00Z, 2026-12-16T09:00Z, 2026-12-21T09:00Z, 2027-02-01T09:00Z, one instant per call, with the four `OnTimeCase` test methods by name under each shift (loop) -- expected: 4 of 4 at each E; the new `ProductCube()` text is identical across E; the due times read back with 0 differing.
- Harness at E = 2027-02-01T09:00Z with the whole class (once) -- expected: the four `OnTimeCase` tests pass; any other red is recorded with its assert (see Tasks).
- `python3 -I ci/clock.py check` (loop) -- expected: every rule PASS.
- `bash ci/static-checks.sh` (once) -- expected: PASS.
- `OcuDocket.Test.BI.OnTimeTest` alone on the same stack (once) -- expected: 0 failed (the on-time figures this class compares against).

mutation: `DeliverOne` records the arrival as the due time + 2 days → `TestAnApproveOfMoveShortLeavesAShipmentAlreadyDeliveredWithTheEarlierSupplier` red at the delivered assert. Revert, then `git status --short` and `git diff --stat` are as before.
Observed (implement stage, before the two non-empty asserts were added): red in both delivered tests at "AssertEquals:the product's synchronization took the delivered shipment into its cube: one fewer on the way, one more delivered, on time, for Prairie Crunch Snacks (failed)"; the file restored byte-identical (same sha1 before and after).

mutation (AC2, any date): `ProductCube` reads the wall-clock level `[actualVsRequestedDelivery].[H1].[status]` for every shipment (the baseline class) → move-short red at "the product's synchronization took the delivered shipment into its cube" at the live wall clock 2026-12-14T03:42Z and under the harness at 2026-12-14T09:00Z, move-all red under the harness at 2026-12-16T09:00Z, both green at 2026-12-21 and 2027-02-01 (the baseline harness runs). The fixed class is green at every one of those instants. AC4 (due times put back) is shown by the harness's read-back (110 rows, 0 differing at each instant); the harness is a scratchpad script, so AC4 has no committed pinning test.

(QA) Fresh stack `e33-8q` (one stack, taken down; no test file created or changed by QA): the unmutated class alone gave All PASSED, 18 `passed` lines (16 methods + class + suite). Then, one class method per call, the file restored byte-identical after each (sha1 `79fc890788e4f75eb7194d227dbb7bd2b47b1de9` before and after; `git status --short` and `git diff --stat` empty):

mutation (QA, the two non-empty cube asserts): `ProductCube` ends with `Quit ""` instead of `Quit arrivals _ delivered` → `TestAnApproveOfMoveShortLeavesAShipmentAlreadyDeliveredWithTheEarlierSupplier` red at exactly two asserts, "the product's shipment cube is read before the delivery" (`cubeSupplied '= ""`) and "the product's shipment cube text is read" (`cubeBefore '= ""`). The delivered assert ("took the delivered shipment into its cube") and "the product's shipment cube reads as before" PASSED under this mutation (both sides empty), so the two non-empty asserts are the only guard against a vacuous pass and are falsifiable.

mutation (QA, the supplier-name assert): the name lookup passes `bumped _ "x"` as the uid → same test red at "the supplier of the delivered shipment has a name" and at the delivered assert (the cell keys no longer match).

(QA) No test file added: every AC already has a pinning test whose red was observed (AC1 and AC2 by the baseline runs at the live clock and the harness; AC3 by the due time + 2 days mutation; AC4 by the harness read-back, not committable).

(Code review 1) Fresh stack `e33-8r`, with the review patches: the class alone gave All PASSED, 18 `passed` lines (16 methods + class + suite), 2026-12-14T04:41:54Z–04:45:09Z, inside the old move-short red window. Each mutation was loaded into the stack from a scratch copy, so the tree file never changed (sha1 `05fc449937095066f68dd07613e51d6de9f83a2f` before and after). The stack was taken down, and `docker compose ls -a | grep ocd-epic-33` came back empty. `bash ci/tests/python-unit.test.sh` PASS (1777 tests). `bash ci/static-checks.sh` rc 0 (45 PASS).

mutation (AC2, committed pin): the second `ProductCube` query without `WHERE [actualTimeOfArrival].[H1].[value].&[Delivered]` → red at the delivered assert on both sides of the ±8 h window. At the live clock (04:46Z, the shipment already OnTime while on the way), `TestAnApproveOfMoveShortLeavesAShipmentAlreadyDeliveredWithTheEarlierSupplier` was red and only `Prairie Crunch Snacks/Delivered.OnTime` differed (34 read, 35 expected). Under the harness at 2027-02-01T09:00Z (the shipment Late while on the way), both delivered tests were red and only `Delivered.Late` differed (125 read, 126 expected). The new log line printed both texts.

mutation (AC4, the harness read-back): `Shift^E33H` at 2027-02-01T09:00Z, then `ReadBack^E33H` with no `PutBack` → `READBACK rows=110 differing=110`. After `PutBack`, `rows=110 differing=0`.

mutation (review patch, the second part's row count): the second query's rows axis replaced by `NON EMPTY FILTER([supplier].[H1].[name].Members, MEASURES.[%COUNT] < 0)` → `CubeCells` answers rows=1 and the text `/Delivered.=;`. `ProductCube` answers an empty text, and `TestAnApproveOfMoveShortLeavesEverySuppliersDeliveryRecordAlone` is red at "the product's shipment cube text is read".

Shared surfaces: none (`ProductCube` and `Bumped` are used only in this class; no list, menu, roster, schema or count changes). Standing criterion: every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Summary: the delivered-shipment check of `MoveSuppliersPlanTest` now reads only product cube cells that hold no wall clock (supplier by arrival value, and delivered shipments by status), and asserts exactly which cells move: one fewer on the way, one more delivered and one more delivered on time for the delivered shipment's supplier. The fault was in the test; no product code changed.

Files changed:
- `src/OcuDocket/Test/Flow/MoveSuppliersPlanTest.cls`: `ProductCube` rewritten over two clock-free queries; new `CubeCells`, `Bumped` and `Bump`; `OnTimeCase` reads the supplier name, asserts the exact cell change and (review patch) that the name and both cube texts are not empty; header item (i) rewritten.
- the spec (this file): triage log, verification record, result.

Evidence (verbatim lines are in the stage's closing report):
- Red first, unchanged class, live wall clock 2026-12-14T03:42Z: 16 methods, 15 passed, 1 failed: `AssertTrue:the product's synchronization took the delivered shipment into its cube (failed)` in `TestAnApproveOfMoveShortLeavesAShipmentAlreadyDeliveredWithTheEarlierSupplier`; the only failure.
- Fixed class, fresh stack, live wall clock: All PASSED, 16 of 16 (implement stage 03:52Z; lead run 04:07Z; lead rerun after the review patch 04:14Z, 18 `passed` lines = 16 methods + class + suite).
- Harness (due-time shift, scratchpad, not committed): four `OnTimeCase` tests green at 2026-12-14T09:00Z, 2026-12-16T09:00Z, 2026-12-21T09:00Z and 2027-02-01T09:00Z; the new `ProductCube()` text had one md5 (`4e56e14432b4f5a7af360934d643b964`) at today and at all four instants; the old-level text differed at 12-16, 12-21 and 02-01 (not at 12-14, a shift of about 5 h); every due time read back, 0 differing of 110; the whole class at 2027-02-01T09:00Z: 16 of 16. Baseline class under the harness: move-short red at 12-14, move-all red at 12-16, both green at 12-21 and 02-01.
- Mutation (Rule 19): arrival recorded as the due time plus 2 days → red at the delivered assert in both delivered tests; restored byte-identical.
- `python3 -I ci/clock.py check` pass (3 of 3); `bash ci/static-checks.sh` rc 0 (45 PASS, no other line, run before and after the patch); `OcuDocket.Test.BI.OnTimeTest` 11 of 11 (implement stage).

Review: 22 findings from four layers; patches applied: 2 entries (non-empty cube text asserts, medium; supplier-name assert, low); deferred: none; rejected: the rest, each with its reason in the triage log.
Follow-up review recommended: false (one medium entry patched; no high).
Residual risks: the any-date proof rests on the due-time shift harness (the product helper reads the system clock, so no committed test can move it); `Bumped` fails loudly, not silently, if a supplier lacked a delivered or on-time cell, which the pinned dataset does not do. No footprint extension: only `src/OcuDocket/Test/**`.

Status: done
Blocking condition: none
