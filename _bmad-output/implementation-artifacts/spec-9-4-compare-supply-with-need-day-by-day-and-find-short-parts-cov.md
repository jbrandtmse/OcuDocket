---
title: 'Story 9.4: Compare supply with need day by day, and find short parts, covered parts and stock that expires unused'
type: 'feature'
created: '2026-12-05'
status: 'done'
baseline_revision: '5c43c41aa39b176149584edc1c1e156f22f18564'
baseline_commit: '5c43c41aa39b176149584edc1c1e156f22f18564'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-9-context.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-9-3-work-need-day-by-day-from-the-demand-forecast-and-the-open-s.md'
warnings: [oversized]
deferred:
  - summary: >-
      ci/tests/addendum.test.sh fails because the spine's Conventions row 'Expected answers' holds 752 characters against the check's limit of 500.
    evidence: |-
      The check fails at the base commit 5c43c41 as well (the planner's allowance amendment to the row); this story edits no planning artifact. The lead shortens the row or changes the check's limit.
    location: >-
      _bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (Conventions row Expected answers), ci/tests/addendum.test.sh
    severity: medium
---

<intent-contract>

## Intent

**Problem:** Every step 2a and step 3 decision (stop buying, the shipping rule, the pack-first list, Settings' minimum days, order short parts) needs supply compared with need day by day, and no engine function does it: there is no reader of what is on order, no simulation, no short day, covered part or stock that expires unused, and the step 2a engine files hold none of these figures.

**Approach:** Add one engine module, `python/ocudocket/engine/supply.py`, that runs PRD section 4.4's day-by-day comparison per part over Story 9.3's `need.need`, Epic 2's lots and can-ship rule and the shipments on the way, plus a new on-order reader beside its siblings in `deliveries.py`; it gives short days, short and covered parts, the stock that expires unused at a minimum days, the savings and the shelf life left for stores. `figures_2a.worked` names these figures, both step 2a files hold the PRD's, the install's comparison allows the one-unit or one-dollar rounding difference the AC allows for the figures rounded from fractional units, and the two readers' agreement covers them.

## Boundaries & Constraints

**Always:**
- PRD section 4.4 and addendum section 1, as the data study ran them (AR-34), measured at plan (Design Notes 2): a shipment on the way and a quantity on order count on their requested delivery date, or on the as-of date when that date is before it or none is recorded, and not at all after the horizon; received goods carry no expiry and last through the horizon; each day, in order: add the day's deliveries, drop the lots that can no longer ship (`stock.can_ship` at the minimum days), then take the day's need plus the unmet need carried in, from the lots first-expiring-first (`stock._order`) and then from the received goods; the as-of day's need is packed on the as-of date; a day ending with need unmet is a short day and the unmet need carries forward.
- Quantity on order: a purchase order line of an order whose status is `Open` or `PartialShip`, its quantity less the quantity of the supply shipment lines that ship it, when above 0. Stock: lots of quantity above 0 not expired on the as-of date (a lot expiring on the as-of date is stock that cannot ship at any minimum days). Expires unused: the units of lots dropped from the as-of date through the horizon, valued at the part's one price (`stock.value_of`).
- Short part: a part with a short day. Covered part: a part with no short day when the quantity on order is left out. Saving at a minimum days: the stock that expires unused at the current minimum days less at that one. Shelf life left for stores: the minimum days less the longest warehouse-to-store delivery on record, 0 (none) when not above 0.
- One implementation per quantity (AD-4): need only from `need.need`; lots, prices, can-ship and expiry order only from `stock`; shipments only from `deliveries`; each table's columns known in one place. Units are exact (`Fraction`) and money `Decimal` inside the core; a figure is rounded only where `figures_2a` names it, money crossing as a two-place decimal string. No clock, file, network or environment read; standard library only (AD-1, AD-3). The minimum days is an argument (default `stock.DEFAULT_MINIMUM_DAYS`); figures are worked at the declared default (Conventions, DW-61).
- The figures live only in `expected/supplied/<as-of>/step-2a-engine.json` as the PRD states them; tests read them through `expected.read` and never restate them. `figures.py` and `figures_2a.py` are edited additively only.

**Never:**
- A second need, can-ship, unshipped-line or price rule, a second reader of a table's columns, or a second instance reader (AD-4, AD-21).
- A changed contract example (a product-facing number): if one must change, escalate.
- The figures of the decision kinds themselves (lines that can still be stopped, order-by dates, the pack-first list, money at risk), any kind, job, API call, screen or setting.
- A tolerance on the need figures of Story 9.3, on the readers' agreement or on any figure not rounded from fractional units.
- Stack, tier 2 or install runs on the dev slot; any edit to a contended path (`src/OcuDocket/Flow/**`, `src/OcuDocket/Api/Humidity*`, `python/ocudocket_io/weather*`, `data/**sample*`, `demo/**`).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Delivery dates | one shipment on the way requested on day 3; one past due; one with no requested date; an on-order line requested after the horizon | counted on day 3, on the as-of date, on the as-of date, and not at all | none |
| On order | lines of 100 shipped 30; fully shipped; on a `Closed` order; on a `PartialShip` order shipped 0 | 70; none; none; the whole line | none |
| Day order | a lot that can no longer ship on day d; a delivery on day d | the lot is dropped before d's need (its units expire unused); the delivery serves d's need | none |
| First-expiring-first | two lots, need below both, and goods received | the earlier-expiring lot is taken first; received goods last | none |
| Short and carry | stock 4, need 10 on the as-of date; delivery 20 and need 5 the next day | short 6 on the as-of date, packed that day; 0 the next day after taking 11 | none |
| Expiry edge | a lot expired before the as-of date; a lot expiring on it | first is not stock and not counted; second is dropped on the as-of date at any minimum days and counted | none |
| Expires unused | a lot unused that can no longer ship by the horizon; one still shippable after it; a lot used up | counted; not counted; not counted | none |
| Minimum days | the same tables at 21 and 14 | the saving at 14 is the expiring stock at 21 less at 14; a minimum days below 0 or not whole raises | ValueError from `stock.cutoff` |
| Covered and short | part covered without on order; part short only without on order; part short with it | covered; neither; short | none |
| Shelf life | minimum days 21, 14, 7, 0 and longest store delivery 4; no delivery on record | 17, 10, 3, 0 (none); None and no figure | none |
| Bad rows | an on-order line whose purchase order is missing; a requested delivery date or quantity that is not a date or a number; a sales shipment with no ship date | ValueError naming the line, order or shipment | raised |
| Reference | supplied dataset, CSV reader, December 11 and 14 | every `supply.` figure of each file equals the worked one, within one for the rounded names only | a difference names `step-2a-engine/<name>` and the file |
| Allowance | a copied file: a rounded figure off by 1, by 2; an exact figure (a count or a need figure) off by 1 | no difference; a difference; a difference | as above |
| No horizon | a step 2a file naming a `supply.` figure, context without a horizon | the figure is a difference with no worked value | never an exception |
| Two readers | CSV against the instance (tier 2) and the inverted fake (tier 1) | `agreement.differences` reports none, every `supply.` figure compared exactly; a changed purchase order, shipment line or sales shipment cell names the cell and a `supply.` figure with its date | none |

</intent-contract>

## Code Map

- `python/ocudocket/engine/need.py` -- `need(tables, as_of, horizon)` (L177): `days`, and `parts` {part: {day: Fraction}} over every day of the window, keys in bill of materials order. The only need input; `days` (L88) validates the window.
- `python/ocudocket/engine/stock.py` -- `inventory_lots` (L39), `unit_prices` (L66, exact Fraction prices; reads the purchase order line table for price only), `value_of` (L94), `cutoff`/`can_ship` (L105/115, raise on a bad minimum days), `_expired` (L120), `_order` (L165, expiry date, expiry text, uid), `DEFAULT_MINIMUM_DAYS` (L14), `ORDER_LINES` (L17). Reuse; no change.
- `python/ocudocket/engine/deliveries.py` -- `supply_shipments` (L35, lines `[{part, units}]`; gains `orderLine` from `OrderLineId` in place), `on_the_way` (L98), `longest_delivery_days` (L92, reads only `shipped`/`delivered`: reused for store deliveries), `_date_part` (L24). New readers go here.
- `python/ocudocket/engine/sales.py` -- `OPEN_STATUSES` (L18), `_number` (L21), and the reader pattern `sales_orders`/`sales_lines`/`shipped_line_uids`/`unshipped_lines` that the on-order readers mirror; gains `sales_shipments`.
- `python/ocudocket/engine/figures_2a.py` -- `worked` (L92), `_need_figures` (L70, the guard pattern: worked only when the file names the prefix and the context holds a valid window), `_units` (L61, half up), `NEED` (L57). Supply figures are added the same way.
- `python/ocudocket/engine/figures.py` -- `_money` (L31, two places, half up), `FIGURE_NAME` (L16). Read only.
- `python/ocudocket_io/expected.py` -- `check(found, worked)` (L101, signature pinned by seam `plugin`) and `ENGINES` (L23); the allowance goes inside `check`, which `compare_steps` (the install) and the tier 1 tests both call. `same` stays exact.
- `python/ocudocket_io/tables.py` -- `COLUMNS` (L10). Measured on slot C (INFORMATION_SCHEMA, read-only, 2026-12-05): `SC_Data.PurchaseOrder` has `uid, orderStatus, requestedDeliveryDate`; `SC_Data.PurchaseOrderLine` has `purchaseOrderId`; `SC_Data.SupplyShipmentLine` has `purchaseOrderLineId`; `SC_Data.SalesShipment` has `uid, actualShipDate, actualTimeOfArrival`. CSV headers: `purchaseOrders.csv` `ID,...,Status,...,RequestedDeliveryDate`; `purchaseOrderLines.csv` `ID,OrderId,...`; `supplyShipmentLines.csv` `...,OrderLineId,...`; `salesShipments.csv` `ID,...,ShipDate,ETA,DeliveryDate,...`. The pairing is confirmed on the stack at implement (Tasks).
- `python/ocudocket_io/agreement.py` -- `_figures` (L64) already works every engine of `expected.ENGINES` with `{"asOf", "horizon"}` and compares with `expected.same` (exact). No change expected; new mapped tables flow into `_cells`.
- `python/tests/test_reference_figures.py` -- `stated_figures` (L54) watches `need.` figures of step 2a; widened here (Design Notes 5).
- `src/OcuDocket/Test/Rules/ReadersTest.cls` -- tier 2 surface of the agreement (both step 2a dates compared).
- `ci/seams.txt` seam `step-2a-items` (L397-404, need.py) and `ci/signature.py` L304 (`Py(...)` for need.py) -- supply.py's public functions are added the same way (seam count stays 36).
- Tests that change with this story (shared surfaces): `python/tests/test_engine_deliveries.py` L57 (exact line dicts) and its row builders (no `OrderLineId`); `python/tests/test_readers.py` (pins `COLUMNS`); `python/tests/test_agreement.py` L165 (message "December 14's file holds need figures only"); `python/tests/test_expected.py` L389-404 (Dec 11 file with horizon; no-horizon need case); `python/tests/test_engine_need.py` (subset checks of both files; unaffected); `python/tests/fake_instance.py` (inverts `COLUMNS`; no change).
- Prototype (plan, scratchpad, not committed): the rules of Boundaries over the cached supplied CSV files reproduced every AC figure of both dates, every one exactly after rounding half up except these, each within one: December 11 expires unused at 14 days $541,537 (PRD 541,538), at 7 days 88,673 units (88,674), at 0 days $477,062 (477,063); savings at 14 days $31,661 (31,660), at 0 days $96,135 (96,134); December 14 expires unused at 7 days $514,250 (514,249); savings at 7 days $60,654 (60,655), at 0 days $95,514 (95,513). On-order counted as the line's whole quantity when nothing ships it (instead of quantity less shipped) gave 5,310/3,730 and 200 lines, so the remaining-quantity rule is the study's. All lines and shipments fall inside the window; four simulations take about 0.05 s.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/engine/deliveries.py` -- `supply_shipments` lines gain `orderLine` (`OrderLineId`) in place; add `purchase_orders(tables)` -> `[{uid, open, requested}]` (`ID`, `Status` in `sales.OPEN_STATUSES`, `RequestedDeliveryDate` date part or None), `purchase_order_lines(tables)` -> `[{uid, order, part, units}]` (`ID`, `OrderId`, `ProductId`, `Quantity` as Decimal), `on_order(orders, lines, shipments)` -> `[{uid, order, part, units, requested}]` (Boundaries; a line whose order is missing raises naming the line); module doc updated -- the one on-order reader (Rule 2: mirrors `sales.*`).
- `python/ocudocket/engine/sales.py` -- add `sales_shipments(tables)` -> `[{uid, shipped, delivered}]` (`ID`, `ShipDate` required, `DeliveryDate` or None, date parts) -- the one reader of the sales shipment table; `deliveries.longest_delivery_days` works the longest store delivery from it.
- `python/ocudocket/engine/supply.py` (new) -- the public functions of Design Notes 3; module doc states the rules, purity and shapes -- the one implementation of supply against need (AD-4).
- `python/ocudocket/engine/figures_2a.py` -- additively: `SUPPLY = "supply."`, the figures of Design Notes 4 worked only when the file names a `supply.` figure and the context holds a valid window (as need), at `stock.DEFAULT_MINIMUM_DAYS`; `ROUNDED` (Design Notes 4); module doc extended.
- `python/ocudocket_io/expected.py` -- `check` treats a figure of an engine owner whose name fullmatches that engine's `ROUNDED` as matching when both values are numbers at most 1 apart; `same` and `check`'s signature unchanged; module doc says so (Design Notes 6).
- `expected/supplied/2026-12-11/step-2a-engine.json`, `expected/supplied/2026-12-14/step-2a-engine.json` -- append the figures of Design Notes 4 with the PRD's values, after the existing ones -- the only place they are stated.
- `python/ocudocket_io/tables.py` -- `COLUMNS` gains `SC_Data.PurchaseOrder` {`uid`: `ID`, `orderStatus`: `Status`, `requestedDeliveryDate`: `RequestedDeliveryDate`}, `SC_Data.SalesShipment` {`uid`: `ID`, `actualShipDate`: `ShipDate`, `actualTimeOfArrival`: `DeliveryDate`}, `"purchaseOrderId": "OrderId"` on `SC_Data.PurchaseOrderLine` and `"purchaseOrderLineId": "OrderLineId"` on `SC_Data.SupplyShipmentLine`; first confirm each pairing on the throwaway stack (`SELECT TOP 3` in an SC session against the CSV rows) and record it under Design Notes.
- `python/tests/test_readers.py` -- the pinned map gains the measured entries.
- `src/OcuDocket/Test/Rules/ReadersTest.cls` -- doc names the purchase orders, the sales shipments and the supply figures; assertions unchanged.
- `python/tests/test_engine_supply.py` (new) -- one test per I/O matrix row on hand-built tables, plus the reference test (`figures_2a.worked` over the CSV reader with the manifest's horizon, both dates, through `expected.check`), the allowance rows on a copied file, and determinism (worked twice, equal).
- `python/tests/test_engine_deliveries.py` -- row builders gain `OrderLineId`; L57 expects `orderLine`; tests for the three new readers and the bad-row cases.
- `python/tests/test_engine_sales.py` -- tests for `sales_shipments`, including the longest store delivery from the dataset equals the file's `supply.store-delivery.longest-days`.
- `python/tests/test_agreement.py` -- a changed `SC_Data.PurchaseOrder` requested delivery date, a changed `SC_Data.SupplyShipmentLine` purchase order line id and a changed `SC_Data.SalesShipment` delivery date each name the cell and a `supply.` figure with its date; L165's message updated.
- `python/tests/test_expected.py` -- a step 2a file naming a `supply.` figure with no horizon is a difference with no worked value; `check` allows 1 on a rounded name of `step-2a-engine` and not on another name or another owner.
- `python/tests/test_reference_figures.py` -- `stated_figures` also watches the `supply.` figures with the example allowance of Design Notes 5; tests that the allowance holds no unused entry, that an allowed value in another file is reported, and that another watched figure in an allowed file is reported.
- `ci/seams.txt`, `ci/signature.py` -- supply.py's public `def` lines join seam `step-2a-items` and its `Py(...)` entry; `ci/signature.py check` passes with 36 seams.

**Acceptance Criteria:**
- Given the supplied dataset through the CSV reader and the manifest's horizon, when the tier 1 tests run as of December 11 and December 14, then `figures_2a.worked` gives every `supply.` figure of `expected/supplied/<date>/step-2a-engine.json` (exactly, or within one for a name `ROUNDED` holds), and no Python, ObjectScript or contract file states one outside the allowance of Design Notes 5.
- Given hand-built tables for each I/O matrix row, when `supply.py` compares supply with need, then the result is the row's expected output.
- Given `expected.compare_steps` with step 2a on and the install's context, when each date's file is compared over the tables, then it reports no difference; and a rounded figure off by 2, or an exact figure off by 1, is a difference naming the figure and the file.
- Given a throwaway `ci/stack.sh` stack with the supplied dataset installed, when `OcuDocket.Test.Rules.ReadersTest` runs, then the readers agree with no difference, every `supply.` figure compared exactly, and the step 2a figures of both dates were compared.
- Given Epic 2's, Epic 8's and Story 9.3's callers, when the full tier 1 suite runs, then every existing figure and test stays green.

### Review Findings

Code review 2026-12-05 (bmad-code-review, full, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 41 raw findings, 14 entries after grouping: 2 medium, 12 low; 11 patched, 3 deferred to the ledger, the rest rejected below.

- [x] [Review][Patch] (medium) A cancelled purchase order line stayed on order [python/ocudocket/engine/deliveries.py:on_order] -- "stop buying" cancels by setting a line's status to `Cancelled` (PRD FR-14, addendum section 8, Story 12.2), and the order stays open, so the value on order for covered parts would not fall. Decided in review: a line whose own status is `Cancelled` is not on order; every other line status (all `Active` in the supplied data) leaves the order-level rule as it was. `tables.COLUMNS` maps `SC_Data.PurchaseOrderLine.status` to `Status` (paired on throwaway stack cr94: `Active` on all 2,974 lines, as in the CSV); `purchase_order_lines` gives `cancelled`. No figure changes.
- [x] [Review][Patch] (low) Two more date-part parsers copied the shape (ledger DW-274's reopen probe) [python/ocudocket/engine/sales.py:_date_part] -- `sales._shipment_date` and the inline parse in `deliveries.purchase_orders` now use one `sales._date_part`; `sales._requested` and `deliveries._date_part` delegate to it. Every message is unchanged.
- [x] [Review][Patch] (low) `supply._shippable` repeated the shippable-stock filter, and the default minimum days was resolved inline [python/ocudocket/engine/supply.py:supply] -- now `stock.shippable_stock` per part and `stock._minimum`.
- [x] [Review][Patch] (low) The new public readers were not pinned [ci/seams.txt, ci/signature.py] -- `deliveries.purchase_orders`, `purchase_order_lines`, `on_order` and `sales.sales_shipments` join seam `step-2a-items` (36 seams, 503 lines).
- [x] [Review][Patch] (low) Stale docs [python/ocudocket_io/expected.py, python/ocudocket/marks.py, python/ocudocket_io/agreement.py] -- the module docs now state the rounding allowance of `check`, the one case where the install and a task check can differ, and that the readers' agreement stays exact.
- [x] [Review][Patch] (low) Rounding half up to a whole dollar was not pinned [python/tests/test_engine_supply.py] -- the case is now an exact $2.50, which half up makes $3.00 and half even $2.00.
- [x] [Review][Patch] (low) The short-and-covered test read only the file [python/tests/test_engine_supply.py] -- it now asks `supply.supply` that no short part is covered.
- [x] [Review][Patch] (low) The determinism test could pass on two empty runs [python/tests/test_engine_supply.py] -- it now asserts a `supply.` figure was worked.
- [x] [Review][Patch] (low) The "date or list" tests never passed a list [python/tests/test_expected.py, python/tests/test_engine_supply.py] -- both now change a part list.
- [x] [Review][Patch] (low) AC 3 went through `compare_steps` for December 11 only [python/tests/test_expected.py] -- both dates now, each comparing `supply.` figures.
- [x] [Review][Patch] (low) An empty text figure (no short part) would make the stated-figure scan match every line [python/tests/test_reference_figures.py:stated_figures] -- empty texts are not watched; test added.
- [x] [Review][Defer] (medium) Which value the product shows where the engine and the PRD differ by $1 (December 11 saves at 14 and 0 days) -- deferred: ledger DW-281, decision-pending (a product call for the decision sheet; kind plug-in files compare exactly, and the contract, UX copy and README quote the PRD).
- [x] [Review][Defer] (low) Two readers of `SC_Data.PurchaseOrderLine` (`stock.unit_prices`, `deliveries.purchase_order_lines`) [python/ocudocket/engine/deliveries.py:purchase_order_lines] -- deferred: ledger DW-282, wontfix-accepted (Rule 2: the reason in Design Notes 8 stands; no cell gives two answers today).
- [x] [Review][Defer] (low) `supply.supply` gives totals only for the covered parts' lines on order, and the window rule is private [python/ocudocket/engine/supply.py] -- deferred: ledger DW-283, wontfix-accepted.

Rejected:
- false: as-of in basic ISO form breaks the arrivals -- every caller passes YYYY-MM-DD (`expected.read`'s DATE check, the agreement's folder names), and the failure would be a loud KeyError.
- false: `supply.shelf-life-left.21` (17) is not stated by the PRD -- the epics' Story 9.4 AC states "17, 10 and 3 days and none".
- false: the spine row's date 2026-12-06 is in the future -- it is the UTC date.
- low, theoretical: negative or zero shipment line or need units, a shipment line whose part differs from its order line's, case-colliding or hyphenated part uids, a delivery before its ship date, a manifest without a table, a shipment line table without `OrderLineId` -- none occurs in the data (shipment line quantities from 13, no part mismatch); each fails loudly or is Epic 2's unchanged rule.
- low, spec-bound: a sub-unit unmet need is a short day whose rounded short is 0 (Boundaries); a sales shipment with no ship date raises (matrix row Bad rows); the shelf-life tests use 4 and 17, 10, 3, 0 as hand-built inputs (matrix row Shelf life); per-day `short` and `stock` are in `ROUNDED` (Design Notes 4 and the spine row "Rounded figures"; `first-short-day` and `short-every-day-from` stay exact and `ROUNDED_OFF` pins the names).
- low: `MINIMUM_DAYS` writes 21 beside `stock.DEFAULT_MINIMUM_DAYS` -- the figure names are the PRD's 21, 14, 7 and 0; a changed default fails loudly.
- low: more PRD figures could be in the files (covered parts' end-January range, the open and part-shipped split, the 2,014 cautious figure) -- the files' set meets the ACs; the split is pinned by the 212-line totals; the cautious figure belongs to the order-short-parts kind (Never).
- low: `figures_2a.ROUNDED` is not pinned -- a rename fails the reference tests loudly.
- spec edits: the stale frontmatter `deferred:` item and the QA record's "a lot expiring after the horizon" wording are spec text; not changed by review.

## Spec Change Log

## Review Triage Log

### 2026-12-05 — Review pass
- verdicts: 20 findings — high 0, medium 3, low 15, false 2, maybe-false 0
- findings:
  - `[medium]` `[patch]` A part with only on-order arrivals and no need, lot or shipment was neither short nor covered (Blind Hunter, Edge Case Hunter x2, Verification Gap) — `covered` now follows the with-order part set; new test `test_a_part_with_only_a_line_on_order_and_no_need_is_covered_and_its_line_counts`; mutation line recorded.
  - `[medium]` `[patch]` The reference test does not pin which names differ inside the allowance (Blind Hunter, Verification Gap) — new `ROUNDED_OFF` table of names (no values) per date in `test_engine_supply`; the pattern itself is Design Notes 4, spec-bound.
  - `[medium]` `[patch]` `test_the_default_minimum_days_is_21` could not tell 21 from 14 (Verification Gap) — the lot now expires 22 days out and the test asserts 8 at the default and 0 at 14.
  - `[low]` `[patch]` `expected.same` docstring claimed the install and task checks never differ although `check` allows one for rounded names (Blind Hunter) — reworded.
  - `[low]` `[patch]` `figures_2a.worked` docstring named need figures only (Blind Hunter) — updated.
  - `[low]` `[defer]` `ci/tests/addendum.test.sh` red from the spine row length, base commit too (Blind Hunter, implement record) — in the `deferred:` list for the lead.
  - `[low]` `[reject]` Date parsing in three places (Blind Hunter) — three one-line parses with each row's own message; unifying changes Epic 2's messages (Design Notes 8); not worth a change.
  - `[low]` `[reject]` Private helpers of `stock`, `sales`, `figures` used by new code (Blind Hunter) — spec-named reuse (Design Notes 8); a rename fails the unit tests.
  - `[low]` `[reject]` `supply.supply` run four times by `figures_2a` (Blind Hunter) — design decided (Design Notes 11), 0.05 s per run, no harm named.
  - `[low]` `[reject]` Two overlapping store-delivery tests (Blind Hunter) — different readers (sales vs the figure), both pass; no harm.
  - `[low]` `[reject]` Agreement tests lack a ShipDate and OrderId cell case (Blind Hunter) — the pairing is pinned in `test_readers` and on stack s94; the spec's three named cells are tested.
  - `[low]` `[reject]` Spec Auto Run Result stale (Blind Hunter) — written at finalize.
  - `[low]` `[reject]` Unpriced part raises from `stock.value_of` (Edge Case Hunter) — Epic 2's rule, loud failure on a case the data cannot reach.
  - `[low]` `[reject]` Delivery before ship date gives a negative longest delivery (Edge Case Hunter) — `longest_delivery_days` is Epic 2's and unchanged; not reachable in the data.
  - `[low]` `[reject]` Hyphenated part uid misses the `ROUNDED` pattern (Edge Case Hunter) — no such part uid in a dataset or a file; the figure names are the spec's.
  - `[low]` `[reject]` Unknown order status silently counts as closed (Edge Case Hunter) — the spec's rule (Open or PartialShip only), same as `sales.OPEN_STATUSES`.
  - `[low]` `[reject]` Shipment line with a dangling `orderLine` is ignored (Edge Case Hunter) — shipping a line not in the order table subtracts nothing; no harm in the data.
  - `[low]` `[reject]` Missing table mapping raises KeyError in `_supply_figures` (Edge Case Hunter) — `COLUMNS` maps every table the readers need; the same for `_need_figures`.
  - `[false]` `[reject]` ReadersTest result unverified (Edge Case Hunter claim) — it ran and passed on s94 and in the tier 2 run (implement record (j)).
  - `[false]` `[reject]` Determinism test could pass on empty output (Verification Gap other findings) — the reference test in the same class asserts the figures exist; low risk.
  - Intent Alignment Auditor: descriptive only; it reports the implemented reading as R1, R2 and the Python halves of R3 and R4, with no consumer wired (R6, excluded by the boundaries) and the stack evidence in the spec only; no divergence to fix.

## Design Notes

1. **Governing ADs:** AD-1 (pure std-lib core), AD-3 (as-of, horizon and minimum days are arguments; figures at the declared default), AD-4 (one implementation per quantity; reuse need, stock, deliveries, sales), AD-21 (figures only in `expected/`, check (a), readers agree), AD-22 (tier 1 rules, tier 2 agreement on a stack), AD-23 (the contract story pins its engine functions in a seam).
2. **Decided in-stage: the rules where the PRD is silent** (no row of the supplied data reaches them, except the first): on order is the line's quantity less what shipped (measured: the whole-line reading misses the PRD's figures); a shipment or order with no requested delivery date counts on the as-of date; deliveries after the horizon are left out, and so are they from the on-the-way, on-order and covered on-order figures (FR-14's deferral leaves the window); a part with a lot or a delivery but no bill of materials row is simulated with need 0; a purchase order status other than `Open` or `PartialShip` is not on order (so a later cancel by status takes a line off order).
3. **Decided in-stage: the interface of `supply.py`** (units `Fraction`, money `Decimal`, dates YYYY-MM-DD; day maps hold every day of the window):
   ```
   arrivals(shipments, on_order, as_of, horizon) -> {part: {day: Fraction}}
   simulate(lots, need_parts, arriving, as_of, horizon, minimum_days)
       -> {part: {"days": {day: {"need", "delivered", "stock", "short"}}, "shortDays": [day], "short", "expiresUnused"}}
   supply(tables, as_of, horizon, minimum_days=None)
       -> {"days", "parts": {part: {"stock", "onTheWay", "onOrder", ...simulate}}, "short": [part], "covered": [part],
           "coveredOnOrder": {"lines", "units", "value"}, "expiresUnused": {"units", "value"}}
   savings(expiring, current) -> {minimum: {"units", "value"}}        # expiring: {minimum: {"units", "value"}}
   shelf_life_left(minimum_days, longest_days) -> int or None
   ```
   `supply` reads the tables once and is the call later kinds make; `stock` per part is the lots that can ship on the as-of date; part lists are sorted by uid. Private helpers are free.
4. **Decided in-stage: the figure names** (owner `step-2a-engine`, at minimum days 21 unless named; units whole, half up; money two places): per part `supply.<part>.stock|on-the-way|on-order|short|first-short-day|short-every-day-from` (the last: the first day of the run of short days that ends on the horizon; a date figure is absent when there is none) and per day `supply.<part>.<YYYY-MM-DD>.delivered|stock|short`; `supply.short.parts`, `supply.covered.parts` (uids, sorted, one space); `supply.covered.on-order.lines|units|value`; `supply.expires-unused.<M>.units|value` for M 21, 14, 7, 0 and `supply.saves.<M>.units|value` for M 14, 7, 0 against 21, the `.value` rounded half up to a whole dollar and written with two places, as the PRD states them; `supply.store-delivery.longest-days`; `supply.shelf-life-left.<M>` (0 = none). `ROUNDED` = `^supply\.(expires-unused|saves)\.\d+\.(units|value)$|^supply\.[a-z0-9]+\.(short|\d{4}-\d{2}-\d{2}\.(short|stock))$`. The files hold only figures the PRD states: December 11 -- part008 and part004 `stock`, `on-the-way`, `on-order`, `short`, `first-short-day`, part008 `short-every-day-from`; part008's `delivered`, `stock`, `short` for December 11 to 15 and 21 to 24 (addendum 2.2's table) and `short` for December 16 to 20; `short.parts`, `covered.parts`, `covered.on-order.*`, every `expires-unused` and `saves` figure, `store-delivery.longest-days`, every `shelf-life-left`. December 14 -- `covered.on-order.*`, every `expires-unused` and `saves` figure (addendum 1.1 and 2.4), part008 and part004 `first-short-day` and `short`.
5. **Decided in-stage: reconciling the stated-figure scan.** The scan watches `need.` and `supply.` figures of step 2a; the decision-order case stays unwatched (its money belongs to the kinds of Epics 12 to 24). The contract examples and a few format and shape fixtures state four of this story's figures as examples of a shape, not as engine answers (Story 9.1's AC builds examples from the PRD's figures): `supply.covered.on-order.value` and `.units`, and `supply.saves.<14|7|0>.units|value`. They are kept and allowed by one explicit table in the test, `EXAMPLES = {<path>: (<figure name>, ...)}`, for exactly the files the widened scan reports: `contract/decisions.json`, `contract/settings.json`, `python/tests/test_items.py`, `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`, `src/OcuDocket/Test/Flow/ShapeTest.cls`, `src/OcuDocket/Test/Text/FormatterTest.cls`, `src/OcuDocket/Test/Text/RendererTest.cls`, `src/OcuDocket/Text/Formatter.cls`. A token is allowed only on a listed path and only when every watched figure of its value is listed for that path; an entry no line uses fails. No contract example changes (they already equal the files' values); any other hit is fixed by removing the figure, and a hit that would need a contract example changed is escalated.
6. **Decided in-stage: the one-unit or one-dollar allowance (AC, addendum section 1).** The files hold the PRD's figures; for names an engine declares in `ROUNDED`, `expected.check` (the install's comparison and the tests) allows a difference of at most 1; every other figure, Story 9.3's need figures and the readers' agreement stay exact. Spine note for the lead (Rule 20): this is a convention later engine owners may rely on (the "Expected answers" row).
7. **Integration ACs.** In-story consumers with observable effects: `figures_2a.worked` and `expected.compare_steps` (the install's step comparison) compare the supply figures; `agreement.differences` and `ReadersTest` compare them over both readers. **Consumes:** Story 9.3 (`need.need`), Epic 2 (`stock`, `deliveries`), Story 8.2 (`sales` pattern), Story 9.2 (`figures_2a`, `expected.ENGINES`), Epic 1/2 (`tables`, `csv_files`, `agreement`, manifest). **Consumed-by:** Story 12.1 (covered parts, value on order for covered parts), Story 13.1 (expires unused, savings, shelf life), Story 15.1 (the need that uses pack-first lots), Stories 16.1 and 16.2 (Settings' saves and shelf life), Story 24.1 (short parts, first short day, short by the horizon, the week-by-week block from `simulate`'s days).
8. **Rule 2 (extend, don't copy).** `supply_shipments` gains `orderLine` in place; the purchase order readers mirror `sales.sales_orders`/`sales_lines`/`unshipped_lines`; `sales_shipments` feeds the existing `deliveries.longest_delivery_days`; `supply.py` calls `stock.can_ship`, `stock._order`, `stock.value_of`, `need.need`; `figures_2a` follows `_need_figures`; the allowance lives in `expected.check`, not a second comparison. One recorded overlap: `stock.unit_prices` keeps reading the purchase order line table for price (its skip-before-read rule and messages are Epic 2's, pinned), while `deliveries.purchase_order_lines` reads it for what is on order; one shared reader would change Epic 2's messages (as DW-274).
9. **Ledger and retro inputs.** Ledger inbox: none. A-11: no command writes, so no partial-path row. DW-121: no browser or install-tier case. DW-272 (the scan's 4-digit threshold) stands; 3-digit supply figures are unwatched like step 1's.
10. **Footprint extensions** (outside `contract/**` and `python/ocudocket/engine/**`, none contended): `python/ocudocket_io/tables.py`, `python/ocudocket_io/expected.py`, `expected/supplied/2026-12-11/step-2a-engine.json`, `expected/supplied/2026-12-14/step-2a-engine.json`, `src/OcuDocket/Test/Rules/ReadersTest.cls`, `ci/seams.txt`, `ci/signature.py`, `python/tests/{test_engine_supply,test_engine_deliveries,test_engine_sales,test_readers,test_agreement,test_expected,test_reference_figures}.py`.
11. **Implement record.** (a) Column pairing confirmed on throwaway stack s94 (a `SELECT TOP 3` in an SC session against the CSV rows): `SC_Data.PurchaseOrder` `uid`->`ID`, `orderStatus`->`Status`, `requestedDeliveryDate`->`RequestedDeliveryDate` (`2027-01-01 00:00:00` for the row the CSV gives `2027-01-01`); `SC_Data.PurchaseOrderLine.purchaseOrderId`->`OrderId`; `SC_Data.SupplyShipmentLine.purchaseOrderLineId`->`OrderLineId` (the order line uid of the CSV row); `SC_Data.SalesShipment` `actualShipDate`->`ShipDate` and `actualTimeOfArrival`->`DeliveryDate` (not `ETA`). (b) Every `supply.` figure of both files was reproduced; the exact differences are the ones the plan prototype found (December 11: `expires-unused.14.value`, `expires-unused.7.units`, `expires-unused.0.value`, `saves.14.value`, `saves.0.value`; December 14: `expires-unused.7.value`, `saves.7.value`, `saves.0.value`), each within one and each a name `ROUNDED` holds; no other figure differs. (c) Per-day `stock` is the units of the lots still shippable after the day's packing plus the received goods left, and per-day `short` is the unmet need at the end of the day; both match addendum 2.2's table after rounding. (d) The values of `supply.short.parts` and `supply.covered.parts` are the part uids as the table holds them (`PART004 PART008`), sorted, one space; the figure names use the lowercase uid. (e) `supply.covered.on-order.value` is a two-place string of the exact value; `expires-unused` and `saves` values are rounded half up to a whole dollar and written with two places, as the files state them. (f) `supply.supply` is called once per minimum days of 21, 14, 7 and 0 by `figures_2a` (four simulations of the with-orders case and four of the covered check, about 0.25 s a call of `worked`); the part figures and the part lists are those at 21. (g) `simulate` leaves out a part whose only lot has no units; a part with no lot, delivery or need row is not simulated. `supply` values the expiring stock of parts with units left only, so a part with no price and nothing expiring needs none. (h) `ci/signature.py` gained one `Py(...)` entry for `supply.py` (the seam count stays 36). (i) The scan's `EXAMPLES` table holds exactly the figure names each listed file states (`test_every_example_entry_is_used_by_a_line`), and `stated_figures` gained two optional arguments (`examples`, `used`); a number on a listed path is left out only when every watched figure of its value is listed for that path.
(j) Verification at implement: `bash ci/tests/python-unit.test.sh` green (616 tests); `ci/static-checks.sh`, `steps.py check`, `signature.py check` (36 seams), `clock.test.sh` and `layers.test.sh` green; `OcuDocket.Test.Rules.ReadersTest` on throwaway stack s94: 1 method, passed (both step 2a dates compared), stack torn down; `ci/tier.sh 2 --from "$D"` rc=0, 59 classes, 520 methods, 9 scripts, `tier_seconds=341` (5.7 minutes against the 20-minute cap, no cap change); the `ci/tests` once-loops: no RED line in `[n-z]*`; in `[a-m]*` one RED, `ci/tests/addendum.test.sh` ("the Conventions row 'Expected answers' holds 752 characters of text, over 500"), which is the planner's spine amendment of the "Expected answers" row (commit bfc22f3) and not a file of this story: this story edits no planning artifact, and the lead must shorten that row or the check's limit.

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-9` with `export TMPDIR=<this session's scratchpad>`; every call passes `timeout: 600000`; long runs write to `"$TMPDIR/<name>.log"` and print `rc=$?`. Fresh tree for stack runs: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-94-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"`. Unit class call (S = stack, C = class): `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")\n' | bash ci/stack.sh session --name S SC`. No stack, tier or test run on slot C; slot C is used only for read-only SQL (`server` `ocudocket-slot-c`, `namespace` `SC`, identity checked with `iris_server_info`).

**Commands:**
- (loop) `python3 -I ci/dataset.py fetch` once if the host cache is empty, then `bash ci/tests/python-unit.test.sh` -- expected: green (`test_engine_supply`, `test_engine_deliveries`, `test_engine_sales`, `test_readers`, `test_agreement`, `test_expected`, `test_reference_figures`, `test_engine_need`, `test_engine_deadlines`).
- (loop) `bash ci/static-checks.sh && python3 -I ci/steps.py check && python3 -I ci/signature.py check && bash ci/tests/clock.test.sh && bash ci/tests/layers.test.sh` -- expected: all PASS (`PASS signature: 36 seams`).
- (loop) `bash ci/stack.sh up --name s94 --from "$D" > "$TMPDIR/s94.log" 2>&1; echo rc=$?` -- expected: rc=0; then the column pairing check of Tasks in an SC session of s94.
- (loop) Unit class `OcuDocket.Test.Rules.ReadersTest` on s94 -- expected: every method passes, the count equals its `Test` methods.
- (loop) `bash ci/stack.sh down --name s94` -- expected: this session's stack gone.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0; record its minutes against the cap.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done` -- expected: no RED line.
- (once) `for t in ci/tests/[n-z]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done` -- expected: no RED line.
- (once) `bash ci/static-checks.sh` -- expected: PASS.

**Mutations to record (Rule 19; apply, observe red, restore by copy or `git checkout --`, confirm `git status --short` and `git diff --stat` unchanged):**
- on order as the whole line when nothing ships it -> the reference test red (on-order and short figures) (AC 1).
- deliveries taken before lots (or a past-due delivery kept on its date) -> the day-order or delivery-dates row and the reference red (AC 2).
- lots dropped after the day's need is taken -> the day-order row and `expires-unused` reference red (AC 2).
- `check` allowance of 2 instead of 1, or applied to every name -> the allowance tests of `test_expected`/`test_engine_supply` red (AC 3).
- a `supply.` figure written into a test file, or an unused `EXAMPLES` entry -> `test_reference_figures` red (AC 1).
- `COLUMNS` `SC_Data.PurchaseOrder` `requestedDeliveryDate` mapped to another column -> `ReadersTest` on s94 red; `test_agreement` purchase order test red (AC 4).
- `supply_shipments` without `orderLine` filled from the row (all lines unshipped) -> Epic 2 deliveries tests or the reference red (AC 5).

**Shared surfaces:** `tables.COLUMNS` (`test_readers`, `fake_instance`, `test_agreement` counts, `ReadersTest`); the `supply_shipments` line shape (`test_engine_deliveries`, `figures.py`); both step 2a engine files (`test_engine_need`, `test_engine_deadlines`, `test_expected`, `test_agreement`, `test_reference_figures`, `FigureGateTest`); `expected.check`'s matching (`test_expected`, the install's figure gate); the stated-figure scan (`test_reference_figures`); the seam lines of `step-2a-items` (`signature.test.sh`). Every test added or changed passes on a fresh environment, in either order.

### Implement stage (Rule 19; each applied, observed red, restored by copy, `git status --short`, `git diff --stat` and the files' bytes unchanged)

- mutation: `deliveries.on_order` counts the whole line when nothing ships it (`units = line["units"]`) -> 16 tests red: `test_engine_deliveries` `OnOrderTest` (the 70-of-100 row, the fully shipped row, the over-shipped row, the several shipments row), `test_engine_supply` (`test_what_is_closed_or_fully_shipped_is_not_on_order`, `test_the_stock_and_the_on_the_way_and_on_order_units...`, `test_counting_the_whole_order_line_when_nothing_ships_it...`) and the reference tests of both dates. (AC 1)
- mutation: `supply._arrival_day` keeps a past-due delivery on its date (no clamp to the as-of date) -> 14 errors: the delivery-dates row and the reference tests of both dates. (AC 1, AC 2)
- mutation: `supply._simulate_part` adds the day's deliveries after the day's need is taken -> 14 red: `test_a_delivery_of_the_day_is_added_before_its_need_is_taken`, the day-order row, the short-and-carry row, the covered row, the short-every-day row and the reference tests. (AC 2)
- mutation: `supply._simulate_part` drops the lots that can no longer ship after the day's need is taken -> 11 red: `test_a_lot_that_can_no_longer_ship_on_a_day_is_dropped_before_that_days_need...`, `test_the_savings_follow_the_simulation_at_each_minimum_days` and the reference tests (the `expires-unused` and `saves` figures). (AC 2)
- mutation: `expected.check`'s allowance of 2 instead of 1 -> 8 errors in `test_expected` `CheckTest` (the one-away rows and the two-place decimal row) and `test_engine_supply` (the off-by-two rows). (AC 3)
- mutation: `expected.check` applies the allowance to every name (the `_rounded` guard removed) -> 19 red: `CheckTest` (`test_a_name_that_is_not_rounded_matches_exactly`, `test_the_allowance_is_only_for_the_engine_owner...`, the first-difference tests), `test_engine_supply` (`test_an_exact_figure_off_by_one_is_a_difference`) and `test_engine_need` (the changed need figure). (AC 3)
- mutation: an `EXAMPLES` entry no line uses (`supply.saves.14.value` added to `python/tests/test_items.py`) -> `test_every_example_entry_is_used_by_a_line` red. (AC 1)
- mutation: a `supply.` figure's number written into a new test file (`supply.expires-unused.21.units` in `python/tests/`) -> `test_no_source_file_states_a_figure_of_the_expected_files_outside_the_examples` red. (AC 1)
- mutation: `tables.COLUMNS` `SC_Data.PurchaseOrder` `requestedDeliveryDate` mapped to the `PlacedDate` header -> `test_agreement` (12 tests, among them `test_a_changed_purchase_order_requested_delivery_date_names_the_cell_and_a_supply_figure_with_its_date`) and `test_readers`' pinned map red; on throwaway stack s94 (applied to `/durable/iris/mgr/python/ocudocket_io/tables.py` inside the container, then restored by copy and `cmp`) `OcuDocket.Test.Rules.ReadersTest` failed ("the readers agree": `SC_Data.PurchaseOrder PlacedDate of ID=...` differs) and passed again after the restore. (AC 4)
- mutation: `deliveries.supply_shipments` fills `orderLine` with an empty text (every line unshipped) -> 13 red: `test_the_lines_of_each_shipment_are_decimal_units_in_table_order` (Epic 2's shape test), the on-order rows of `test_engine_supply` and the reference tests of both dates. (AC 5)

### Review pass (Rule 19; applied, observed red, restored by copy or `git checkout --`, tree byte-identical)

- mutation: `supply.supply` builds `covered` from the without-order run only (the on-order-only part left out) -> `test_a_part_with_only_a_line_on_order_and_no_need_is_covered_and_its_line_counts` red. (AC 2)
- mutation: `stock.DEFAULT_MINIMUM_DAYS` 21 -> 14 -> `test_the_default_minimum_days_is_21` red, with the reference tests and the savings and allowance tests of `test_engine_supply` (11 failures). (AC 1, AC 2)
- mutation: a figure moving into or out of the allowance (any `supply.` name in `ROUNDED` whose worked value changes by one) -> `test_the_names_a_file_rounds_are_the_only_ones_that_differ_and_they_are_these` red (shown by the minimum days mutation above). (AC 1, AC 3)

### QA stage (Rule 19; applied, observed red, restored by copy, `git status --short` identical before and after)

- (QA) test added: `python/tests/test_agreement.py` `test_a_rounded_figure_one_unit_apart_between_the_readers_is_still_a_difference` (one unit added to a part008 lot expiring after the horizon moves `supply.expires-unused.21.units`, a `ROUNDED` name, by exactly 1 between the readers; both dates must name it). Gap: nothing pinned that the readers' agreement stays exact for a name `ROUNDED` holds (the allowance is in `expected.check` only). (AC 3, AC 4)
- mutation: `agreement._figures` compares with `expected._matches` (the allowance) instead of `expected.same` -> the new test red (0 of 1 expected line for December 11); restored by copy. (AC 4)
- mutation: `figures_2a.ROUNDED` widened to `^supply[.].*` -> 10 red (`test_a_name_that_is_not_rounded_matches_exactly`, `test_an_exact_figure_off_by_one_is_a_difference`, `test_the_rounded_names_are_the_fractional_ones_and_no_other`); widened to `^(supply|need)[.].*` -> 14 red (the same plus the need names and `test_engine_need`'s changed-value test); widened to `.*` (every figure) -> 15 red. The allowance is exactly the names `ROUNDED` matches; the eight that differ today are pinned by `ROUNDED_OFF`. (AC 3)
- (QA) tier 2: `OcuDocket.Test.Rules.ReadersTest` on throwaway stack q94 (started and torn down by this session, from a tree of HEAD 79391d2): 1 method of 1, all assertions passed, both step 2a dates compared; stack down, no q94 container left.
- (QA) tier 1 after the QA test: `bash ci/tests/python-unit.test.sh` 618 tests green, `ci/static-checks.sh` PASS, `ci/tests/addendum.test.sh` PASS.

### Code review (Rule 19; applied, observed red, restored by copy and `cmp`, `git status --short` and `git diff --stat` identical before and after)

- mutation: `deliveries.on_order` counts a cancelled line (the `not line["cancelled"]` guard removed) -> 3 red: `test_a_cancelled_line_of_an_open_order_is_not_on_order_and_its_active_sibling_is`, `test_what_is_closed_cancelled_or_fully_shipped_is_not_on_order`, `test_a_cancelled_purchase_order_line_names_the_cell_and_the_covered_on_order_figures`. (AC 2, AC 4)
- mutation: `figures_2a._dollars` rounds half even (the `rounding=ROUND_HALF_UP` argument removed) -> `test_the_covered_value_is_a_two_place_string_and_the_expiring_value_is_rounded_to_a_whole_dollar_with_two_places` red. (AC 1)
- mutation: `supply.supply` lists every part as covered -> 12 red, among them `test_a_short_part_is_never_covered_and_the_files_savings_are_its_expiring_stock_at_21_less_at_each_minimum`. (AC 2)
- mutation: the stated-figure scan watches an empty text (the `value and` guard removed) -> `test_an_empty_text_figure_such_as_no_short_part_is_not_a_word_the_scan_looks_for` red. (AC 1)
- (review) tier 1 after the patches: `bash ci/tests/python-unit.test.sh` 620 tests green; `ci/static-checks.sh` rc=0; `signature.py check` 36 seams, 503 lines; `steps.py check`, `clock.test.sh`, `layers.test.sh`, `signature.test.sh`, `addendum.test.sh` pass.
- (review) tier 2: `OcuDocket.Test.Rules.ReadersTest` on throwaway stack cr94 (a tree of the working tree, started and torn down by this session): 1 method of 1, all assertions passed, both step 2a dates compared; an SC-session SELECT showed `SC_Data.PurchaseOrderLine.status` `Active` on all 2,974 lines, as the CSV's `Status`; stack down, no cr94 container left.


## Auto Run Result

Status: done
Blocking condition: none

Summary: `python/ocudocket/engine/supply.py` compares supply with need day by day (arrivals, simulate, supply, savings, shelf life), with the on-order and sales shipment readers beside their siblings; `figures_2a` works the `supply.` figures, both step 2a files hold the PRD's, `expected.check` allows one for the engine's `ROUNDED` names only, and the readers' agreement covers the new tables exactly.

Files changed: see Design Notes 10 and 11 (engine: `supply.py`, `deliveries.py`, `sales.py`, `figures_2a.py`; io: `expected.py`, `tables.py`; both `step-2a-engine.json`; `ReadersTest.cls` doc; tests `test_engine_supply` (new) and six changed; `ci/seams.txt`, `ci/signature.py`). Footprint extensions: those outside `contract/**` and `python/ocudocket/engine/**` listed in Design Notes 10; none contended.

Review: 3 medium and 2 low patched, 1 deferred (the addendum check's row length, on the base commit too), the rest rejected with the reasons in the triage log. Follow-up review recommended: false (no high patched; two mediums were test gaps, one a covered-rule gap with a test).

Verification: tier 1 `ci/tests/python-unit.test.sh` 617 tests green after the patches; at implement `static-checks`, `steps.py check`, `signature.py check` (36 seams), `clock` and `layers` tests green, `ReadersTest` on throwaway stack s94 passed, `ci/tier.sh 2` rc=0 (59 classes, 520 methods, 9 scripts); `ci/tests/[n-z]*` clean; `[a-m]*` red only on `addendum.test.sh` (deferred).

Residual risk: the allowance pattern `ROUNDED` is wider than the eight names that differ today; `ROUNDED_OFF` pins those names so a change is visible.
