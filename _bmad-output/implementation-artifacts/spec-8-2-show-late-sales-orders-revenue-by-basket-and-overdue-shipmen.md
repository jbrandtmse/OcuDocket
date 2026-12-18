---
title: 'Story 8.2: Show late sales orders, revenue by basket and overdue shipments as KPIs'
type: 'feature'
created: '2026-12-04'
status: 'done'
baseline_revision: '7f336c109ce134fb3cdcc1598fe7da77fb31c207'
baseline_commit: '7f336c109ce134fb3cdcc1598fe7da77fb31c207'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-8-context.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-8-1-show-expiring-and-expired-stock-as-kpis-over-ocudocket-s-own.md'
warnings: [oversized]
deferred:
  - summary: >-
      figures() raises KeyError when a dataset's tables lack the three sales tables (SalesOrder, SalesOrderLine, SalesShipmentLine), which would stop every step 1 figure for such a dataset.
    evidence: |-
      python/ocudocket/engine/figures.py _sales_figures reads the three tables through sales.py without a guard; the supplied dataset has them. Unverified for Epic 3's second dataset. What would settle it: a step 1 install of the second dataset on the integrated tree.
    location: >-
      python/ocudocket/engine/figures.py:_sales_figures
    severity: medium (unverified)
---

## Clarification (resolved 2026-12-04)

**Resolved.** C-1: orchestrator ruling (decide), option (a) granted; see Design Notes, "Orchestrator ruling C-1". C-2: applied by the lead as a Rule 5 tier-1 wording amendment (epics.md Story 8.2, AMENDED marker), checked by the orchestrator. The text below is the original question, kept for the record.

The plan is written below in full, but two points stopped it. C-1 needs a ruling before anything can be built. C-2 is a wording amendment to this epic's own story block.

**C-1 (blocking; contended path `python/ocudocket/engine/**`).** The AC asks for late sales orders (94; Monday 134) and revenue by basket ($361,968.39, plus every basket's figure) to "equal `expected/`", with the per-basket figures "recorded in `expected/`". No rules-core function works either quantity today. `python/ocudocket/engine/` has `stock`, `deliveries` and `weather`, and nothing in `python/` reads a sales table. A figure in `expected/` that the engine does not work cannot be recorded without breaking things:
- In `step-1-engine.json`, `ocudocket_io.expected.check` finds the figure "not worked" (`worked` None). `OcuDocket.Ops.Figures` then stops every step 1 install on the supplied data (`FigureStop`, `NotWorkedDetail`). The addendum's §1 says "the install compares them too … and stops if one differs".
- Under a new owner (for example `warehouse.json`), `ci/readme.py` fails every README marker of that owner as "no plug-in". Story 8.4 has to put the 94 and the total in the README behind markers. AD-21 check (a) (the rules core reproduces the addendum's figures, §1.3 holds the 94 and the 134) would also have no implementation.
- AD-4 says every quantity has one implementation, and the cube cannot be that implementation, because AD-21 check (b) compares the cube with the rules core.

So the story needs these changes in the contended engine path (owned by Epic 2, done, and by Epics 9 and 22 in `_bmad/custom/epic-dependencies.yaml`; neither is running now, and Epic 9 waits for Epic 3):
- a new pure module `python/ocudocket/engine/sales.py`, with the sales tables' rows, the unshipped-line rule (AR-31), late sales orders and ordered revenue by basket;
- additions to `python/ocudocket/engine/figures.py`: `sales.late-orders`, `sales.revenue.ordered` and `sales.revenue.ordered.<basket uid in lower case>`;
- a tier 1 test `python/tests/test_engine_sales.py`.

Outside the contended list, it also needs `COLUMNS` entries in `python/ocudocket_io/tables.py`, the matching agreement in `ocudocket_io/agreement.py` and its test, and the figures added to `expected/supplied/{2026-12-11,2026-12-14}/step-1-engine.json`.

Story 9.3 later owns "need" in the engine and must reuse this unshipped-line rule rather than write a second one (AD-4).

- **Recommended:** grant Story 8.2 the three engine files above. It is the only route that keeps AD-4, AD-21 (a)/(b), the install comparison and `ci/readme.py` intact.
- **Alternatives:**
  - (b) Route the two sales engine functions to an Epic 2 follow-up story or to Story 9.3, and park 8.2's late-sales and revenue tiles until it merges. Overdue shipments could go ahead alone.
  - (c) Amend AD-21 and the Expected answers convention so that a KPI-only owner is compared against the cube. This is an AD amendment, and it is not recommended.

**C-2 (AC wording; this epic's own story block).** The AC's "(overdue shipments widening to the end of its row)" cannot hold at the ruled grid places with the span rule of Story 4.2 (`web/src/app/kpi/grid-spans.ts`: 3 columns, and a tile widens only when the next one does not fit):
- With Epic 5's wide on-time tile at place 5, the rows read [expiring, expired, late sales orders], then [overdue shipments (1 cell), on-time (2 cells)], then [revenue by basket, humidity, shippable]. Overdue shipments does not widen.
- Without Epic 5 (today's tree), the second row is [overdue shipments, revenue by basket (2 cells, the last tile)].

The clause dates from Story 8.1's earlier assumption that shippable stock held place 3. That put late sales orders and overdue shipments in row 2, so on-time did not fit after them.
- **Recommended (Rule 5 apply-and-report, intent unchanged):** amend the clause to "(overdue shipments opening the second row, beside the on-time tile)", and pin the order with `GridPlace` 3, 4 and 6, as this spec does.
- No other epic's place changes, as the orchestrator ruled.

<intent-contract>

## Intent

**Problem:** Task 4 still lacks three of this epic's five step 1 warehouse KPIs: late sales orders, revenue by basket and overdue shipments. No cube over the sales or supplier-shipment tables exists in `OcuDocket.BI`, and the rules core works overdue shipments but not the two sales quantities.

**Approach:**
- The rules core gains one function each for late sales orders and ordered revenue by basket (C-1), with their figures in `step-1-engine.json` for both dates.
- Three cubes are added in `OcuDocket.BI`, each with its as-of-dependent level worked at build time:
  - sales orders, with a Late level;
  - sales order lines, with revenue and a Basket level;
  - supplier shipments, with an Overdue level worked from the context and the longest delivery on record.
- Three cube and three KPI declarations are added, and this epic's catalog gains their words.
- Everything is served through the existing `Api.Kpi` → `KpiGate` → `KpiReaderItem` → `Product.Kpis` path and built by `OcuDocket.BI.BuildCubes`. Check (b) proves each cube figure equal to the engine's.

## Boundaries & Constraints

**Always:**
- Counting rules (addendum §1, AR-31):
  - A sales order line is unshipped when its order is open or part-shipped and it has no sales shipment line of quantity above 0. The 380 shipment lines of quantity 0 count nowhere.
  - A sales order is late when it has an unshipped line and its requested ship date (date part) is before the as-of date. An order due on the as-of date is not late, which is why the other reading gives 113.
  - Revenue by basket is the sum of `value` of every sales order line, by the line's product (the basket), whether shipped or not.
  - A supplier shipment is overdue when it has no delivery date, and the as-of date minus its ship date (in whole days) is at least the longest delivery on record. That is the most days from ship date to delivery date over the delivered shipments, as in `deliveries.overdue_shipments`. With nothing delivered, nothing is overdue.
- Dates compare by their first 10 characters. The as-of date comes only from `OcuDocket.Core.Context.Recorded().AsOf`. No cube reads the clock or calls the rules core (AD-3, AD-5). The longest delivery is worked from `SC_Data.SupplyShipment` once per build, never carried over from an earlier build.
- Every KPI is raw (`valueType: raw`) and read only through `KpiReaderItem` (U-54).
- Money is a two-place decimal string (`Format = "money"`, `Formatter.MoneyFigure`).
- Grid places: late sales orders 3, overdue shipments 4 and revenue by basket 6 (orchestrator ruling).
- Every sentence comes from `OcuDocket.Text.Warehouse` and every figure from `OcuDocket.Text.Formatter`. A catalog entry holds no figure literal (`ci/readme.py`).
- The late sales orders tile carries the line (`.line` → `setting`) "Not fully shipped, with a requested ship date before the as-of date."
- The revenue tile shows the total with no `rows`, so it stays one cell. Its "Definition" lists each basket with its figure, worked from the live expanded read.
- Expected figures are read only from `expected/<dataset>/<as-of>/step-1-engine.json` (through `Rules.Bridge` in ObjectScript). The per-basket figures sum exactly to `sales.revenue.ordered`.
- Basket names and SQL GROUP BY on a string use `%EXACT` (platform lead: the default collation upper-cases). A timestamp is compared by its date text, never as a string against a PosixTime column.

**Never:**
- Use a shipped cube, a percentage KPI, KPI listings or `kpiissues`.
- Edit `contract/**`, `Api/Kpi.cls`, `Product/Kpis.cls`, `Product/Cubes.cls`, `Ops/KpiDeclaration.cls`, `Ops/CubeDeclaration.cls`, `Flow/**`, `Store/**`, `web/src/**`, `release/steps`, `ci/seams.txt`, anything `*ontime*`, or any engine file C-1 does not grant.
- Set `Task` (that is Story 8.4's), change A-5, or move another epic's grid place.
- Add a browser or install-tier case.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Fresh install, default date | Step 1 on, supplied data, as-of 2026-12-11 | `GET /v1/kpis` ids in order: `OcuExpiringUnits`, `OcuExpiredUnits`, `OcuLateSalesOrders` (figure "94", setting the muted line), `OcuOverdueShipments` ("18"), `OcuOrderedRevenue` (figure text "$361,968.39", value "361968.39", no `rows`, `definition.counted` naming every basket with its figure) | No error expected |
| Monday install | `OCUDOCKET_AS_OF=2026-12-14` | Late 134, overdue 41, revenue unchanged; all equal the Monday file | No error expected |
| Order due on the as-of date | Unshipped order whose requested ship date = as-of | Not late | — |
| Shipment line of quantity 0 | An order whose only shipment line has quantity 0 | Its line is unshipped; the line counts toward late, not toward shipped | — |
| Order fully shipped | Every line has a shipment line > 0, or the status is neither open nor part-shipped | Never late | — |
| Exactly the longest delivery | On the way for `longest` days / `longest − 1` days | Overdue / not overdue | — |
| Built, not queried | As-of changed in Config without a rebuild | Values unchanged; a rebuild through the command follows the new date | — |
| Basket sum | Per-basket figures of the file | Sum = `sales.revenue.ordered`, to the cent | Test fails naming the difference |
| Nothing delivered | No shipment with a delivery date | Overdue level holds no `Overdue` member; the KPI reads 0 (the product answers 0 for a member with no facts, DW-164) | — |

</intent-contract>

## Code Map

- `python/ocudocket/engine/deliveries.py` -- the overdue rule (`supply_shipments`, `longest_delivery_days`, `overdue_shipments`). Check (b) for overdue compares the cube with it. Not edited.
- `python/ocudocket/engine/figures.py` -- `figures()` / `_delivery_figures`. `shipments.overdue.shipments` exists (18 / 41). The sales figures join here (C-1).
- `python/ocudocket_io/tables.py:11` -- `COLUMNS` maps instance columns to CSV headers. The sales tables need entries (C-1), and `agreement.py` proves that the CSV and instance readers agree.
- `python/ocudocket_io/expected.py:107` -- `check`: a figure the engine does not work is a difference. `compare_steps` is the route for check (b) (8.1 Design Note 16).
- `expected/supplied/2026-12-11/step-1-engine.json`, `.../2026-12-14/...` -- add the sales figures. They have no sales figure today.
- `src/OcuDocket/Ops/Figures.cls:93` -- the install stops on a difference or on a figure that is not worked.
- `ci/readme.py:178` -- the owner of a marker must be a plug-in or `step-<n>-engine`.
- `src/OcuDocket/BI/Inventory.cls` -- the model cube: `sourceExpression="%cube.<Method>(%source.<field>)"`, the as-of from `Context.Recorded()`, dates by `$Extract(x,1,10)` and `$ZDateH(...,3,...,-1)`.
- `src/OcuDocket/BI/BuildCubes.cls` -- builds every loaded `CubeDeclaration`. New cubes need only their declarations (Rule 2: no new build path).
- `irislib/%DeepSee/CubeDefinition.cls:2115` -- `%OnBuildCube` (before the build) is a candidate place to work the longest delivery once per build. Confirm it on slot C.
- `src/OcuDocket/Ops/KpiDeclaration.cls` -- the parameters, `Format = "money"`, `DimensionName`/`DimensionLevel` (expanded read), `.line` → `setting`, `Members`, `Slug`. The base `Answer` adds `rows` when a dimension is set, so the revenue declaration overrides `Answer`.
- `src/OcuDocket/Ops/ExpiringStockKpi.cls`, `ExpiredStockKpi.cls` -- the precedents for overriding `Reads`/`Answer` and appending live figures to a definition term.
- `src/OcuDocket/Text/Warehouse.cls` -- this epic's catalog. Add the `warehouse.late`, `warehouse.overdue` and `warehouse.revenue` keys.
- `src/OcuDocket/Test/BI/DeclaredKpis.cls` -- `Ready`/`Unready`. `Names` reads `KpiName`, `TotalKpiName` and `LotsKpiName`. The new declarations need no change to it.
- `src/OcuDocket/Test/BI/InventoryTest.cls` -- the model for tier 2 (steps "0 1", `Ready`, `KpiGate.Read`, `compare_steps`, the build-time test, file figures through `Rules.Bridge` `ocudocket_io.expected:read`).
- `ci/tier2/stock-kpis.test.sh` -- the model HTTP test. It asserts that the first two ids are the stock KPIs, and the new tiles take places 3, 4 and 6 after them.
- `docs/readme/58-warehouse-kpis.md` -- Story 8.4 extends it with these KPIs. This story does not edit it.
- `irislib/SC/Core/Data/Order.cls`, `OrderLine.cls`, `SalesShipmentLine.cls`, `Shipment.cls` -- `orderStatus`, `requestedShipDate`, line `value`/`productId`/`salesOrderId`, shipment line `quantityShipped`/`salesOrderLineId`, supplier shipment `actualShipDate`/`actualTimeOfArrival`.
- `web/src/app/kpi/grid-spans.ts` -- the span rule. A tile with `rows` is wide (C-2).

## Tasks & Acceptance

**Execution (after the C-1 ruling):**
- `python/ocudocket/engine/sales.py` -- NEW, pure. Holds the sales rows from `tables`, `unshipped_lines`, `late_sales_orders(orders, as_of)` and `ordered_revenue_by_basket(lines)` (Decimal). It reads no clock and has one place that knows the columns.
- `python/ocudocket/engine/figures.py` -- adds `sales.late-orders`, `sales.revenue.ordered` (money) and `sales.revenue.ordered.<basket uid lower>`.
- `python/ocudocket_io/tables.py`, `python/ocudocket_io/agreement.py` -- add the `COLUMNS` entries for `SalesOrder`, `SalesOrderLine` and `SalesShipmentLine`, and keep the agreement green.
- `python/tests/test_engine_sales.py` -- NEW tier 1 test over the dataset cache. It covers 94, 134, 113 with `<=`, the ordered total, the baskets' sum equal to the total, and the boundaries of the matrix.
- `expected/supplied/2026-12-11/step-1-engine.json`, `.../2026-12-14/step-1-engine.json` -- add the figures that the engine works (the baskets and the total are the same on both dates). `python/tests/test_expected.py` stays green.
- `src/OcuDocket/BI/SalesOrders.cls` -- NEW cube `OcuDocketSalesOrders` over `SC.Data.SalesOrder`, count measure `Orders`, dimension `Late`/`H1`/`Status` (`Late`, `NotLate`) from `%cube.LateStatus(...)`, which works the unshipped rule by SQL over lines and shipment lines.
- `src/OcuDocket/BI/SalesLines.cls` -- NEW cube `OcuDocketSalesLines` over `SC.Data.SalesOrderLine`, measure `Revenue` (SUM of `value`), dimension `Basket` (the line's product, labelled with the product's name).
- `src/OcuDocket/BI/SupplyShipments.cls` -- NEW cube `OcuDocketSupplyShipments` over `SC.Data.SupplyShipment`, count measure `Shipments`, dimension `Overdue`/`H1`/`Status` (`Delivered`, `OnTheWay`, `Overdue`) from `%cube.OverdueStatus(ship, delivered)`, with `LongestDeliveryDays()` worked once per build.
- `src/OcuDocket/Ops/SalesOrdersCube.cls`, `SalesLinesCube.cls`, `SupplyShipmentsCube.cls` -- NEW `CubeDeclaration`s, `Step "1"`.
- `src/OcuDocket/Ops/LateSalesOrdersKpi.cls` -- NEW: `OcuLateSalesOrders`, `Orders`, `[Late].[H1].[Status].&[Late]`, `GridPlace 3`, `ExpectedFigure "sales.late-orders"`, catalog `warehouse.late` with `.line`.
- `src/OcuDocket/Ops/OverdueShipmentsKpi.cls` -- NEW: `OcuOverdueShipments`, `Shipments`, `[Overdue].[H1].[Status].&[Overdue]`, `GridPlace 4`, `ExpectedFigure "shipments.overdue.shipments"`.
- `src/OcuDocket/Ops/RevenueByBasketKpi.cls` -- NEW: `OcuOrderedRevenue`, `Revenue`, `Format "money"`, dimension `Basket`, `GridPlace 6`, `ExpectedFigure "sales.revenue.ordered"`. `Answer` gives no `rows`, and `definition.counted` = `.counted` + one rendered line per basket (name and money).
- `src/OcuDocket/Text/Warehouse.cls` -- add `.name`, `.units`, `.counted`, `.against` and `.left-out` for `late`, `overdue` and `revenue`, plus `warehouse.late.line` and the revenue basket line `{basket}: {revenue}`. No figure literals.
- `src/OcuDocket/Test/BI/SalesAndShipmentsTest.cls` -- NEW tier 2 class (modelled on `InventoryTest`):
  - the boundaries of `LateStatus`/`OverdueStatus` with explicit dates;
  - check (b): the overdue, late and revenue raw values through `KpiGate.Read`, and each basket member, equal the engine's figures from `compare_steps`;
  - the baskets add up to the total;
  - the list order 1, 2, 3, 4, 6;
  - build-time behavior: no change without a rebuild, the Monday figures after a rebuild, then the date restored.
- `ci/tier2/stock-kpis.test.sh` -- extend: ids 3 to 5 are late, overdue and revenue; figures equal the envelope's file; the late tile's setting is the line; revenue has no `rows`, and its counted term names every basket of the file.

**Acceptance Criteria:**
- Given the three cubes and the six declarations, when the change item builds them through `BuildCubes`, then:
  - quantity-0 shipment lines count nowhere;
  - the unshipped and late rules hold at their boundaries;
  - overdue is worked at build time from the context and the delivery record;
  - `ci/clock.py` and `ci/layers.py` pass, and no rows come from KPI listings.
- Given a fresh step 1 install, when `sam` calls `GET /v1/kpis`, then:
  - the figures are 94, 18 and $361,968.39 at places 3, 4 and 6, equal to `step-1-engine.json`;
  - check (b) on that instance shows all three, and every basket, equal to the engine (tier 2).
- Given the per-basket figures in `expected/`, when the tier 1 and tier 2 tests run, then they add up exactly to the total.
- Given an install at 2026-12-14, when the tiles show, then late sales orders reads 134 and overdue shipments 41, equal to the Monday file.
- Given each new tile's "Definition", when it is opened, then its three terms come from `OcuDocket.Text.Warehouse`, and the revenue definition lists each basket.

### Review Findings

Code review 2026-12-04 (epic-cycle code-review stage; full review, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 50 raw findings, 15 entries after grouping, 26 rejected). Fields: severity, fix-risk, footprint, spec-status.

- [x] [Review][Patch] **HIGH (AD-21, Rule 6).** QA's tests stated the expected figures 94, 18, 134 and 41 outside `expected/` ("whatever the file says"), against AD-21's "nothing else states an expected figure"; the module's own docstring said they are not stated there [python/tests/test_engine_sales.py, ci/tier2/stock-kpis.test.sh] -- fix-risk low (test-only deletion), in-story, clear. Removed `test_the_reference_files_hold_the_figures_that_the_acceptance_criteria_state` and the stated block (and its header clause) of `stock-kpis.test.sh`. A changed reference figure still goes red through check (a) (mutation lines under Verification). The 380 stays: it is a fact of the input dataset that the AC states, not an answer of `expected/`. The 113 is routed (DW-180).
- [x] [Review][Patch] **MED (Rule 2).** The new `OcuDocket.BI.Dates` repeated the date-part and as-of steps that `Inventory.ExpiryStatus` still did inline [src/OcuDocket/BI/Inventory.cls:27, src/OcuDocket/BI/Dates.cls] -- fix-risk low, in-epic file of the same footprint, clear. `ExpiryStatus` now calls `Dates.Days` and `Dates.AsOfDays` (same answers: an empty or unreadable date is None).
- [x] [Review][Patch] **MED (Rule 2).** `SalesAndShipmentsTest` copied `InventoryTest`'s whole lifecycle (Home, Friday, Monday, OnBeforeAllTests with Ready, OnAfterAllTests with Unready, OnAfterOneTest, PutBackAsOf, Other) [src/OcuDocket/Test/BI/SalesAndShipmentsTest.cls, src/OcuDocket/Test/BI/InventoryTest.cls] -- fix-risk med (test lifecycle; run on a stack), in-story, clear. New `OcuDocket.Test.BI.StepOneCase` (not `*Test`, so `ci/tier.sh` does not run it) holds it; both classes extend it.
- [x] [Review][Patch] **MED (Rule 19).** The "Nothing delivered" row was pinned on `Longer`'s default, which the build never used: `WorkLongest` started from its own literal [src/OcuDocket/BI/SupplyShipments.cls:47] -- fix-risk low, in-story, clear. `WorkLongest` now starts from `..Longer()`, so the pinned start value is the build's.
- [x] [Review][Patch] **LOW.** The late sales orders tile read "94 orders"; UX-DR79 and EXPERIENCE ("The words of four tiles") give "94" with no unit words [src/OcuDocket/Text/Warehouse.cls] -- `warehouse.late.units` is now empty (as `ExpiredStockKpi` answers ""); `test_sales_kpi_sources` pins it.
- [x] [Review][Patch] **LOW.** The SQL oracle `SqlLate` compared status and uids under the default (upper-case) collation while the cube compares exactly [src/OcuDocket/Test/BI/SalesAndShipmentsTest.cls:SqlLate] -- now `%EXACT`.
- [x] [Review][Patch] **LOW.** `stock-kpis.test.sh` formatted money through `float` -- now `Decimal`; its checker comment moved above the checker and names its four arguments.
- [x] [Review][Patch] **LOW.** `test_the_cubes_read_the_as_of_date_only_through_the_context` checked only that `Dates.cls` holds "Recorded()" [python/tests/test_sales_kpi_sources.py] -- renamed `..._through_the_dates_class_and_the_context`; it now asserts `SalesOrders`, `SupplyShipments` and `Inventory` call `Dates.AsOfDays` and read neither `Recorded()` nor `OcuDocket.Config`.
- [x] [Review][Patch] **LOW (Rule 19).** The revenue part of `TestTheDefinitionTermsAreTheWarehouseCatalogEntries` passed with no basket at all, and errored when the read failed -- it now asserts the basket read answers more than one basket first.
- [x] [Review][Patch] **LOW.** `TestTheOverdueLevelAtItsBoundaries` said "on the install's recorded date when none is given" for a call that passes `..Home` -- message corrected.
- [x] [Review][Patch] **LOW (Rule 19).** No `mutation:` line for the `ci/layers.py` bullet of AC 1, the cube's `OpenStatuses` parameter or the cubes' as-of route through `Dates` -- closed in this pass (Verification).
- [x] [Review][Defer] **MED.** The revenue Definition's basket lines (joined by line feeds) run together into one paragraph on screen: `kpi-definition` renders `counted` with default white-space [web/src/app/kpi/kpi-definition.component.html:6] -- deferred: out of footprint (the spec's Never list forbids `web/src/**`; Epic 4's component) -- DW-178, routed to Story 8.4 (pin it in 8.4's browser test).
- [x] [Review][Defer] **MED.** `CheckRows` of the revenue KPI keys basket rows by `Slug(product name)` while `expected/` keys them by lower-case uid, so task check 4 finds no basket figure once `Task` is set [src/OcuDocket/Ops/RevenueByBasketKpi.cls] -- deferred: Design Note 3 hands it to 8.4, which decides the rows of its check -- DW-179, routed to Story 8.4.
- [x] [Review][Defer] **MED.** The other reading of late sales orders (113) has no figure in `expected/`, so Story 8.4's README cannot state it behind a marker, and `test_engine_sales` states it as a literal (spec-bound here) -- deferred: an engine figure touches the contended `figures.py` beyond C-1's named entries -- DW-180, routed to Story 8.4.
- [x] [Review][Defer] **MED (DW-177, decided per Rule 15).** `figures()` raises `KeyError` when a dataset lacks a sales table (QA measured it); kept an error: `stock` and `deliveries` index their tables the same way, a guard that left the figures out would only move the stop to the install's "not worked" check or show the cube's 0 against no engine figure, and Story 21.1's AC already requires every file of the supplied layout and a rules-core run "with no error" -- DW-177 routed to `21-1-generate-a-whole-dataset-from-a-seed-and-a-snapshot-date`. The frontmatter `deferred:` item is this entry.

Rejected (26):
- `[low]` `figures.py` import line and docstring changed rather than appended -- needed to call the module; a conflict at integrate-forward is a one-line resolve, no user harm.
- `[low]` `test_sales_kpi_sources` repeats `ci/clock.py`/`kpi-one-reader` patterns -- it also pins `kpiissues`, drill-through and listing-table words that `kpi-one-reader.test.sh` does not; the clock part is redundant, not wrong.
- `[low]` no singular unit word ("1 shipments") -- no install date of the supplied data reaches 1; the fix adds a one/many branch.
- `[false]` a product name like "Mix 1:10" makes the renderer refuse the whole list -- none of the 24 supplied product names matches a clock pattern; a loud failure on unshown input (A-5 class).
- `[low]` `figures.py` module docstring not mentioning sales -- doc nit in a contended file; kept minimal per C-1.
- Edge Case Hunter `[low]`/`[false]`, each on data the supplied dataset does not hold or on a failure path that is already red: sub-cent line values; uids differing in case; empty or spaced ProductId; NULL OrderId; NULL Value or Quantity; an empty line uid in `SalesOrders.Work`; unchecked `%ExecDirect` SQLCODE; outside-build calls during a build; the as-of date changing during a build (set at install only); a build process dying mid-build; equal product names; a product missing from the product table in `stock-kpis.test.sh`; non-UTF-8 names; negative money; `Ready()` failing after the step list is set; `$ZDateH` without its error value in the longest-delivery test; the stale 999 when a build skips its after-hook; `Raw` "?" reaching `Scaled`; `RawValues` turning "?" into 0; an empty product name; the source test's parameter regex stopping at a semicolon (no such parameter).

## Spec Change Log

- 2026-12-04, lead: C-1 resolved by orchestrator ruling (option (a), engine `sales.py` new and additive `figures.py` entries granted); recorded under Design Notes; status reset blocked -> ready-for-dev (the plan already assumed the recommended answer).

- 2026-12-04, lead (C-2, Rule 5 tier 1, apply-and-report): epics.md Story 8.2 AC, original "(overdue shipments widening to the end of its row)", amended "(overdue shipments opening the second row, beside the on-time tile)" with an [AMENDED 2026-12-04, Story 8.2 ...] marker. Why: the orchestrator ruled grid places 3, 4, 5 (Epic 5 wide), 6; under Story 4.2's span rule overdue shipments at 4 never widens. C-1 (contended engine path) is with the orchestrator.

## Review Triage Log

### 2026-12-04 — Review pass
- verdicts: 43 findings — high 0, medium 1, low 32, false 9, maybe-false 1
- findings:
  - Blind Hunter
    - `[low]` `[reject]` engine raises on a dirty sales row while the cube answers NotLate (figures.py `_sales_figures`) -- loud failure on a row that nothing shows the dataset to hold; the same contract as the stock and delivery tables.
    - `[low]` `[reject]` baskets rounded one by one can miss the rounded total by a cent -- the `Value` column holds two places in the supplied data, and the tests pin the sum to the cent.
    - `[low]` `[reject]` basket level keyed by product name, so equal names would merge -- names are unique in the data and the live-table test asserts the member count; a fix is a schema change of the cube.
    - `[low]` `[patch]` tier 2 basket check passes when only the figure ends a line (stock-kpis.test.sh) -- patched: compare the full line (name and figure), one line for each basket.
    - `[low]` `[reject]` the test of the 113 reading states a literal -- the spec's own AC states 113 (spec-bound).
    - `[low]` `[reject]` `_same_cell` midnight tolerance is not limited to date columns -- it needs a 10-character value that equals another value plus " 00:00:00", which only a date does.
    - `[low]` `[reject]` `SqlLate` oracle counts an empty date as late -- the supplied data has no empty date, and the oracle is a test of the cube on that data.
    - `[low]` `[reject]` global scratch state shared between processes -- builds run only through the one change item; an overlapping caller is not shown.
    - `[low]` `[reject]` names and comments drifted (file name still says stock, "OnBuildCube") -- cosmetic.
  - Edge Case Hunter
    - `[low]` `[reject]` engine raises on an unparseable requested date -- same as the first Blind Hunter row.
    - `[low]` `[reject]` engine raises on an empty value or quantity -- the engine's tables reader gives text for present rows; an empty number is not in the data and failing loudly is the stated behavior of the module.
    - `[low]` `[reject]` engine raises on an orphan line -- same; the dataset's lines all have orders (test pins it).
    - `[low]` `[reject]` empty ProductId makes the engine raise and the cube a None basket -- not in the data.
    - `[low]` `[reject]` two uids differing in case collide as figure names -- the uid set is fixed by the dataset.
    - `[low]` `[reject]` baskets vs total by a cent -- same as the second Blind Hunter row.
    - `[maybe-false]` `[defer]` `figures()` raises KeyError when a dataset's tables lack the three sales tables (Epic 3's second dataset) -- would settle it: an install of the second dataset at step 1 on the epic-3 integration; deferred as medium (unverified).
    - `[low]` `[reject]` `%ExecDirect` SQLCODE not checked in `Work` -- the build user has SELECT, and the tests read the figures the build worked; a failing query is not shown to be reachable.
    - `[low]` `[reject]` concurrent `Waiting` and `Kill` of the worked set -- same as the Blind Hunter row on shared state.
    - `[low]` `[reject]` per-fact full scans outside a build -- the cubes are built only through `BuildCubes`, where `%OnBuildCube` works the set once.
    - `[low]` `[reject]` `$Data` of 10 after an interrupted `Work` -- `Work` sets the top node last on purpose and a build kills it after.
    - `[low]` `[reject]` unreadable as-of date reads as NotLate -- the same behavior as the Story 8.1 sibling, and the context always records a date.
    - `[low]` `[reject]` equal names merge baskets -- same as the third Blind Hunter row.
    - `[low]` `[reject]` `CheckRows` of the revenue KPI would build keys from names -- Story 8.4 sets `Task` and aligns it (Design Notes, decision 3); nothing reads it now.
    - `[low]` `[reject]` `_same_cell` is not limited to date columns -- same as the sixth Blind Hunter row.
    - `[low]` `[reject]` `OnBeforeAllTests` may leave steps on -- `OnAfterAllTests` is the 8.1 pattern and the failure path is not shown.
    - `[low]` `[reject]` stale 999 stays when a build throws -- test-only, and the next build kills it.
    - `[low]` `[reject]` `RawValues` turns a "?" into 0 -- the check against the file would still differ for a non-zero reference.
    - `[false]` `[reject]` the spec lists `late_sales_orders(orders, as_of)` -- the task list sketches that signature; the code takes the unshipped lines too, which AR-31 and Story 9.3 need; no claim in the product depends on the sketch.
  - Verification Gap Reviewer
    - `[medium]` `[patch]` the "Nothing delivered" matrix row is pinned by no test (`WorkLongest` never runs on a table without a delivery) -- patched: `Longer` extracted from `WorkLongest` and a test of it.
    - `[low]` `[patch]` some ACs have no `mutation:` line (grid places 4 and 6, revenue measure and money format, the Conditions and Definition terms of late and overdue, the Python `> 0` and open-status rules, the Monday figures) -- closed in-pass by the patch task, lines in `## Verification`.
    - `[low]` `[reject]` the last `AssertNotEquals` of the late oracle test is implied by the two before it -- harmless redundancy.
    - `[low]` `[reject]` the nothing-late test asserts only that the revenue tile is an object -- the revenue figure is pinned by the check (b) and tile tests.
    - `[low]` `[patch]` `test_every_line_has_its_order_and_the_revenue_is_the_sum_of_every_line` does not assert what its name says -- patched: renamed to what it pins.
    - `[low]` `[reject]` tier 2 basket check weak -- same as the Blind Hunter row, patched there.
    - `[low]` `[reject]` stale 999 stays when a build throws -- same as the Edge Case Hunter row.
    - `[false]` `[reject]` test-run order dependence -- every test that rebuilds calls `Restore` (verified in the diff); an observation, not a defect.
    - `[false]` `[reject]` two methods skip on a non-supplied dataset -- the compare of totals is in the Verification lines (12 of 12 ran).
  - Intent Alignment Auditor
    - `[false]` `[reject]` no HTTP case for both dates -- `k82` (2026-12-11) and `k82m` (2026-12-14) ran `stock-kpis.test.sh` over HTTP as sam (Results above).
    - `[false]` `[reject]` `BuildCubes` discovery and the listing-table grant unverified -- the tier 2 runs as sam read the three cubes through the KPI reader after `BuildCubes`.
    - `[false]` `[reject]` check (b) runs through test helpers -- the helpers call the same `compare_steps` the install's comparison uses; Design Note 16 of Story 8.1.
    - `[false]` `[reject]` date arithmetic of the cubes against `deliveries.py` -- check (b) equals 18 and 41 on the live tables.
    - `[false]` `[reject]` revenue lines by name against the file's uids -- named in Design Notes, decision 3; the live-table test maps them.
    - `[false]` `[reject]` `agreement.py` and `Test.BI.Reference` outside the stated approach -- the first is forced by the instance's midnight dates and listed under the footprint, the second is Rule 2 (shared helper).

## Review patch tasks (fresh handoff, 2026-12-04)

- `src/OcuDocket/BI/SupplyShipments.cls` -- extract the per-row step of `WorkLongest` into a public `Longer(longest, shipped, arrived)` that returns the new longest ("none" when either date is empty or unreadable, the days of the pair when it is the first or the longest); `WorkLongest` calls it; no other behavior changes.
- `src/OcuDocket/Test/BI/SalesAndShipmentsTest.cls` -- add `TestNothingDeliveredLeavesNothingOverdue` over `Longer` (no delivery date keeps "none"; a pair sets it; a shorter pair keeps the longer; an unreadable date is skipped) and over `OverdueStatus` with "none". It must fail when "none" is replaced by 0 as the start value. Update the count of `Test` methods in the spec's results.
- `ci/tier2/stock-kpis.test.sh` -- the revenue counted term: compare each line in full (the basket's name and its money figure from the file), one line for each basket of the file, no extra line. The basket's name comes from the live product table the same way the OcuDocket test does, or from the tile's own lines paired with the uid order of the file by figure; keep the check falsifiable (a changed name or figure goes red).
- `python/tests/test_engine_sales.py` -- rename `test_every_line_has_its_order_and_the_revenue_is_the_sum_of_every_line` to what it asserts (the revenue total equals the sum of every line).
- `## Verification` -- add the missing `mutation:` lines: grid places 4 and 6, the revenue measure (`aggregate`) and `Format`, the `Conditions` of late and overdue, the catalog terms of late and overdue, the Python `quantity > 0` filter, `OPEN_STATUSES`, basket grouping, `Longer`'s start value, and the Monday figures (134 and 41) on `k82m`. Apply each, observe red, revert; the tree is byte-identical after each (use `cp` to a backup under the scratchpad and `git checkout --`, never `rm`).

## Design Notes

**Orchestrator ruling C-1 (2026-12-04, decide):** option (a) is granted. Story 8.2 may add the new pure module `python/ocudocket/engine/sales.py` (the unshipped-line rule, AR-31; late sales orders; ordered revenue by basket) and the additive entries in `python/ocudocket/engine/figures.py` (`sales.late-orders`, `sales.revenue.ordered`, `sales.revenue.ordered.<basket>`). Touch only what 8.2 needs in `figures.py` (Epic 3 also changes it lightly; a plain union is expected at integrate-forward). Story 9.3 reuses this unshipped-line rule. No other file under `python/ocudocket/engine/**` is granted. `python/tests/test_engine_sales.py` is outside the contended list.

**Governing ADs:**
- AD-1: only `Product` calls the product, and `BI` names `sourceClass`.
- AD-2: rank 5 cube, then rank 6 KPI.
- AD-3: the as-of date from the context; no clock.
- AD-4: one implementation per quantity; raw KPIs; quantity 0 left out.
- AD-5: own cubes, build-time levels, built only by the change item.
- AD-15: the server writes every sentence and figure.
- AD-21: `expected/` is the single source, check (a) and check (b).
- AD-22, AD-23: tiers, stacks and the step switch.

Conventions: KPI read path, Shares from raw KPIs, Expected answers, Catalogs, Clock and context, Declarations, Step switch, Stacks.

**Decided in-stage:**
1. **Three cubes, not one.** The late count is per order and revenue is per line, and a raw KPI reads one cube's measure. Overdue shipments gets its own supplier-shipment cube, because Epic 5 owns the on-time cube (`*ontime*`). Story 8.3's dashboards may read both.
2. **KPI names:** `OcuLateSalesOrders`, `OcuOverdueShipments`, `OcuOrderedRevenue`.
3. **Per-basket figure keys use the basket's uid in lower case.** This follows the engine's `on-time.<supplier uid>` precedent and keeps names FIGURE_NAME-safe. Story 8.4 aligns `CheckRows` (member label → key) when it sets `Task`.
4. **The revenue tile has no `rows`.** UX-DR79 says the total shows on the tile and the baskets in its definition, and `rows` would make the tile wide. The baskets go in the counted term, worked live, as 8.1 put the U-41 sentence in the expiring tile's left-out term.
5. **DW-121.** No browser or install-tier case is added, so the `install-probes` and `static` timeouts are unchanged. A-8: record one `GET /v1/kpis` time with five real KPIs.
6. **The README is not edited.** Story 8.4 describes these KPIs and their figures in `58-warehouse-kpis.md`.

**Decided in-stage (implement, 2026-12-04):**
7. **Statuses.** The engine's open statuses are `Open` and `PartialShip`, the two the supplied data holds. They are read exactly, and a line of any other order status is never unshipped.
8. **Unshipped-line rule in the engine.** `sales.unshipped_lines(orders, lines, shipped)` is the one place that works AR-31, and `shipped_line_uids` is the one place that reads the shipment line table. Story 9.3 reuses both. An order line whose order is missing raises `ValueError`.
9. **The cubes work the rule once for each build.** `SalesOrders.%OnBuildCube` works the set of orders with an unshipped line (three plain scans, no per-order query) into `^IRIS.Temp.OcuDocketBI("SalesOrders")`, and `SupplyShipments.%OnBuildCube` works the longest delivery into `^IRIS.Temp.OcuDocketBI("SupplyShipments")`. `%OnAfterBuildCube` kills both, so a call outside a build reads the tables and nothing is carried over (a global in IRISTEMP, not a process-private one, because a build may fan out to worker jobs). The shared date arithmetic is `OcuDocket.BI.Dates`.
10. **Level members.** The late level has `Late` and `NotLate`, the overdue level `Delivered`, `OnTheWay` and `Overdue`, and the basket level the product's name (the cube holds no uid, so Story 8.4 maps a label to its figure key through the product table). A shipment with no readable ship date is never overdue.
11. **The date cell of the sales order table.** The instance writes the date-only requested ship date as `2026-12-24 00:00:00`. `ocudocket_io.agreement` therefore treats a date and the same date at midnight as one value (any other time of day is a difference), pinned in `test_agreement.py`. `ocudocket_io/agreement.py` and `python/tests/test_readers.py` (the pinned `COLUMNS` map) are footprint extensions.
12. **Shared test helpers (Rule 2).** `Test.BI.Reference` holds `FileFigures`, `Worked` and `Tile`, which `InventoryTest` now delegates to, and the raw readers `Raw` and `Members`. `test_engine_stock.table_rows` gained the three empty sales tables, because `figures()` now reads them.
13. **F-12.** `KpiAreaTest`, `StepOneAreasTest`, `kpis.test.sh` and `step-one.test.sh` pin only their own fixture ids (`OcuZzKpi*`) or the envelope, so they stayed green with the five real KPIs and needed no change. `stock-kpis.test.sh` now looks for the five ids in grid order by id (so Epic 5's tile at place 5 does not break it) and checks the new figures.
14. **The revenue "Definition".** The counted term is the catalog's sentence and then one line for each basket (`{basket}: {revenue}`, separated by a line feed), worked from the live expanded read. The README is not touched.
15. **DW-121.** No browser or install-tier case is added, so `.github/workflows/ci.yml` is unchanged.

**Decided in-stage (review patch, 2026-12-04):**
16. **`Longer(longest, shipped, arrived)`.** "none" is the start value and the default of `longest`. A pair with an empty or unreadable date returns `longest` as it was, so "none" stays "none" when nothing was delivered and a worked longest is never lost. The first readable pair, or one longer than the longest, sets it (a delivery on the day of shipping gives 0, not "none").
17. **Basket names in `stock-kpis.test.sh`.** The tile's basket name comes from the live `SC_Data.Product` table (one session query, `uid|name` lines), keyed by the lower-case uid as the file's figure names are, with the uid itself when the table holds no name (as `SalesLines.BasketName` does). The counted term's lines after the sentence must equal, sorted, the file's `name: money` lines, one for each basket and no extra.

**Extend, don't copy (Rule 2):** the cubes follow `Inventory`'s pattern; the declarations extend `KpiDeclaration`/`CubeDeclaration`; builds go through `BuildCubes`; tests reuse `DeclaredKpis` and the `InventoryTest` helpers (factor a shared helper rather than copy `FileFigures`/`Worked`); tier 2 extends `stock-kpis.test.sh`.

**Integration (Rules 1, 2):** the consumer `OcuDocket.Api.Kpi` (`GET /v1/kpis`) reads the three cubes through `KpiReaderItem` and serves the three tiles. The screen's `kpi` area renders them with no edit.

Consumes:
- 8.1: `BuildCubes`, `Warehouse`, `DeclaredKpis`, `stock-kpis.test.sh`
- 4.1/4.2: the read path and the tiles
- 2.2: the overdue rule and the figures

Consumed-by:
- 8.3: dashboards over these cubes
- 8.4: `Task = 4`, `CheckRows` and the README
- 9.3: the engine's unshipped-line rule (C-1)

**Footprint extensions** (outside `src/OcuDocket/BI/**`):
- `src/OcuDocket/Ops/*` (the six new declarations), `src/OcuDocket/Text/Warehouse.cls`, `src/OcuDocket/Test/BI/*`
- `ci/tier2/stock-kpis.test.sh`
- `expected/supplied/*/step-1-engine.json`
- `python/ocudocket_io/tables.py`, `agreement.py`, `python/tests/*`
- granted by orchestrator ruling C-1 (contended path): `python/ocudocket/engine/sales.py` (new), `python/ocudocket/engine/figures.py` (additive entries only)

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-8` with `TMPDIR` set to the session scratchpad.
- `D` is a tree from `ci/release-tree.sh` (8.1 Design Note 20).
- Slot C is for loading and compiling only. Runtime tests run on throwaway stacks this session starts and takes down, one at a time.
- `U` is 8.1's unit-test line.

**Shared surfaces:**
- the `/v1/kpis` id list and order (`KpiAreaTest`, `StepOneAreasTest`, `kpis.test.sh`, `step-one.test.sh`, `stock-kpis.test.sh`, `web/browser/kpi-tiles.spec.ts`);
- the figures of `step-1-engine.json` (`test_expected.py`, the install comparison);
- `python/ocudocket_io/tables.py` `COLUMNS` (`test_agreement.py`).

Every test added or changed passes on a fresh environment, in either order.

**Commands:**
- (loop) `bash ci/tests/python-unit.test.sh` -- expected: PASS, with `test_engine_sales`, `test_expected`, `test_agreement` and `test_reference_figures` among the tests run.
- (loop) `bash ci/tests/readme.test.sh` and `bash ci/tests/warehouse-readme.test.sh` -- expected: exit 0 (the new figures of `step-1-engine.json` must not collide with any README or catalog number).
- (loop) `bash ci/static-checks.sh && python3 -I ci/catalogs.py check && python3 -I ci/layers.py check && python3 -I ci/clock.py check` -- expected: green.
- (loop) `bash ci/stack.sh up --name k82 --from "$D" --env OCUDOCKET_STEPS=1 > "$TMPDIR/k82.log" 2>&1; echo rc=$?` -- expected: rc=0, `BuildCubes applied`, and the install's figure comparison passes with the sales figures.
- (loop) `U` on `k82`, one call per class: `OcuDocket.Test.BI.SalesAndShipmentsTest`, `InventoryTest`, `Api.KpiAreaTest`, `Api.StepOneAreasTest` -- expected: all pass, with counts equal to the `Test` methods.
- (loop) `stock-kpis.test.sh`, `kpis.test.sh` and `step-one.test.sh` on `k82`, one call each (8.1's line) -- expected: 0 fails; record `kpis_seconds`.
- (loop) `bash ci/stack.sh down --name k82` -- then the same `up`, `stock-kpis.test.sh` and `down` on `k82m` with `--env OCUDOCKET_AS_OF=2026-12-14` -- expected: 134 and 41, 0 fails, gone.
- (once) `bash ci/tests/python-unit.test.sh` and `bash ci/static-checks.sh` on the final tree -- expected: green.

**Results (implement stage, 2026-12-04; stacks `k82` (as-of 2026-12-11), `k82m` (as-of 2026-12-14) and the `ci/tier.sh 2` stack, each taken down; run with `OCD_STACK_LANE=epic-8` and `OCD_TIER_ROOT` a release tree):**
- `ci/stack.sh up --name k82 --from "$D" --env OCUDOCKET_STEPS=1`: rc=0, and `GET /v1/kpis` lists the five tiles: 52.6%, 8 lots and 5,091 units, 94, 18 and $361,968.39 (value 361968.39, no `rows`, eight basket lines in the counted term). On `k82m`: 53.3%, 10 lots and 7,691 units, 134, 41 and the same revenue. The install's figure comparison passed with the sales figures in both files.
- `SalesAndShipmentsTest`: 12 of 12 `Test` methods pass on `k82` and on `k82m` (implement stage); 13 of 13 after the review patch (`TestNothingDeliveredLeavesNothingOverdue` added), on `k82p`. `InventoryTest` 16 of 16 on both, `KpiAreaTest` 18 of 18 and `StepOneAreasTest` 6 of 6 on `k82`, and `ReadersTest` (the agreement of the two readers over the three new tables) passes in the tier 2 run.
- `stock-kpis.test.sh`: `stock_kpis_fails=0` on `k82` and on `k82m` (against the 2026-12-14 file). `kpis.test.sh`: `kpis_fails=0`. `step-one.test.sh`: `step_one_fails=0`.
- **A-8/F-10, `GET /ocudocket/api/v1/kpis` time with the five real KPIs:** `kpis_seconds=0.074319` on `k82` (step 1 install; three further calls 0.057 to 0.059 s), `0.186128` on `k82m`, `0.069045` on the step 0 tier 2 stack after `Ready`. The first call after the install took 0.19 s.
- `ci/tier.sh 2 --from "$D"`: rc=0, `tier 2: 43 classes, 368 methods, 4 scripts`, `tier_seconds=141`, on a step 0 install (the `Ready` path).
- `ci/tests/python-unit.test.sh`: 274 tests pass (`test_engine_sales` 19, `test_expected`, `test_agreement` 9, `test_reference_figures` and `test_readers` among them). `readme.test.sh`, `warehouse-readme.test.sh`, `catalogs.test.sh` and `addendum.test.sh` pass. `ci/static-checks.sh`, `catalogs.py`, `layers.py` and `clock.py` are green.
- No browser or install-tier case was added, so `.github/workflows/ci.yml` is unchanged (DW-121).
- **Review patch pass (2026-12-04; stacks `k82p` (2026-12-11) and `k82pm` (2026-12-14) from a release tree of a temporary index, both taken down; slot C only loaded and compiled `SupplyShipments` and `SalesAndShipmentsTest`, which compiled clean):** `ci/tests/python-unit.test.sh` 274 tests pass; `static-checks.sh`, `catalogs.py`, `layers.py` and `clock.py` green. On `k82p`: `SalesAndShipmentsTest` 13 of 13, `InventoryTest` 16 of 16, `stock-kpis.test.sh` `stock_kpis_fails=0` (`kpis_seconds=0.069563`), `kpis.test.sh` `kpis_fails=0`, `step-one.test.sh` `step_one_fails=0`. On `k82pm`: `stock-kpis.test.sh` `stock_kpis_fails=0` (late 134, overdue 41, `kpis_seconds=0.186890`).

**Mutation lines (Rule 19; the ObjectScript ones were each loaded as a scratch copy into `k82`'s compiled class, observed red, the working-tree class loaded back and the three cubes rebuilt; the working tree was never touched, and `git status --short` showed only the story's files):**
- mutation: `LateStatus` with `'<` changed to `>` (an order due on the as-of date is late) -- `TestTheLateLevelAtItsBoundaries`, the SQL oracle test, the build-time test and check (b) red.
- mutation: the `quantityShipped > 0` clause removed from the shipment line scan in `SalesOrders.Work` -- `TestTheLateCountEqualsAnSqlOracleAndTheLinesOfQuantityZeroCountNowhere` (three assertions), check (b) and the reference-file test red.
- mutation: `OverdueStatus` with `'<` changed to `>` (on the way for exactly the longest delivery is not overdue) -- `TestTheOverdueLevelAtItsBoundaries`, the build-time test, check (b) and the reference-file test red.
- mutation: `SupplyShipments.%OnBuildCube` keeping a longest delivery that is already there -- `TestTheLongestDeliveryIsWorkedForEachBuild` red, with check (b) and the reference-file test.
- mutation: `Answer` removed from `RevenueByBasketKpi` (the base class adds `rows`, and the counted term has no basket lines) -- `TestTheDefinitionTermsAreTheWarehouseCatalogEntries` and the reference-file test red.
- mutation: `LateSalesOrdersKpi.GridPlace` 3 changed to 7 -- `TestTheFiveTilesAreInGridOrderBesideAnyOther` red (order and places).
- mutation: `$Horolog` read in `SalesOrders.LateStatus` (scratch copy of the tree) -- `ci/clock.py` red (`SalesOrders.cls:39 reads the clock`).
- mutation: `<` changed to `<=` in `sales.late_sales_orders` -- `test_engine_sales` red (5 failures: 113 against 94 and the boundary tests); put back and compared with a copy.
- mutation: in a scratch root, `sales.late-orders` of the 2026-12-11 file changed to 95 and one basket figure by a cent -- `stock-kpis.test.sh` red (three findings: the late figure, the basket line and the sum of the baskets).
- mutation (review patch): the start value of `SupplyShipments.Longer` (the default of `longest`) changed from "none" to 0 -- `TestNothingDeliveredLeavesNothingOverdue` red (three assertions: before any shipment, a shipment with no delivery date, and the OnTheWay answer); the rest of the class green.
- mutation (review patch): `OverdueShipmentsKpi.GridPlace` 4 changed to 2 -- `TestTheFiveTilesAreInGridOrderBesideAnyOther` red (order and places).
- mutation (review patch): `RevenueByBasketKpi.GridPlace` 6 changed to 7 -- `TestTheFiveTilesAreInGridOrderBesideAnyOther` red (the places 1, 2, 3, 4 and 6).
- mutation (review patch): the `Revenue` measure of `SalesLines` changed from `aggregate="SUM"` to `"MAX"` (cube built again) -- `TestTheBasketsAddUpToTheTotalToTheCent`, the raw values and each basket against the engine (check (b)) and `TestLevelsAreWorkedAtBuildTimeFromTheRecordedAsOfDate` red (4 of 13).
- mutation (review patch): `RevenueByBasketKpi.Format` "money" changed to "count" -- `TestTheTilesEqualTheReferenceFileOfTheAsOfDate` (the revenue figure and its money form) and `TestTheDefinitionTermsAreTheWarehouseCatalogEntries` (every basket line) red.
- mutation (review patch): `LateSalesOrdersKpi.Conditions` `&[Late]` changed to `&[NotLate]` -- `TestTheRawValuesAndEachBasketEqualTheEnginesFiguresOverTheLiveTables`, `TestTheTilesEqualTheReferenceFileOfTheAsOfDate`, `TestLevelsAreWorkedAtBuildTimeFromTheRecordedAsOfDate` and `TestWithNothingLateAndNothingOverdueTheTilesStillAnswer` red (4 of 13).
- mutation (review patch): `OverdueShipmentsKpi.Conditions` `&[Overdue]` changed to `&[OnTheWay]` -- the same four tests red (4 of 13).
- mutation (review patch): `LateSalesOrdersKpi.CatalogKeys` `warehouse.late` changed to `warehouse.overdue` (the terms come from the wrong entry) -- `TestTheDefinitionTermsAreTheWarehouseCatalogEntries` (name, against, left-out and counted) and `TestTheTilesEqualTheReferenceFileOfTheAsOfDate` (the muted line, the unit word) red.
- mutation (review patch): `OverdueShipmentsKpi.CatalogKeys` `warehouse.overdue` changed to `warehouse.late` -- `TestTheDefinitionTermsAreTheWarehouseCatalogEntries` and `TestTheTilesEqualTheReferenceFileOfTheAsOfDate` (the tile gains the late line) red.
- mutation (review patch): `quantity > 0` changed to `>= 0` in `sales.shipped_line_uids` -- `test_engine_sales` red (5 failures: the quantity 0 tests, 94 and 134 against the file, and 113).
- mutation (review patch): `OPEN_STATUSES` changed to `("Open",)` in `sales.py` -- `test_engine_sales` red (6 failures, among them both dates against the file and the order-status test).
- mutation (review patch): basket grouping in `sales.ordered_revenue_by_basket` changed from the line's basket to the line's order -- `test_engine_sales` red (3 failures and 1 error: the basket sum, the lowercase uid figures, the figure-name test and the baskets against the total).
- mutation (review patch): in a scratch root, the basket key `sales.revenue.ordered.prod001` of the 2026-12-11 file renamed (so no product name matches it) -- `stock-kpis.test.sh` red on the full-line comparison of the revenue counted term.
- mutation (review patch): in a scratch root, `sales.revenue.ordered.prod002` of the 2026-12-11 file changed by a cent -- `stock-kpis.test.sh` red (the basket lines, and the baskets against the total).
- mutation (review patch): in a scratch root, `sales.late-orders` 134 -> 135 and `shipments.overdue.shipments` 41 -> 42 of the 2026-12-14 file, against `k82pm` -- `stock-kpis.test.sh` red on both figures (the Monday figures are pinned).
- The ObjectScript mutations were scratch copies (in the session scratchpad) copied into the running `k82p` container and loaded, then the working-tree class loaded back (and the cube built again for the cube mutation); the working tree was not edited for them, and `git status --short` and a hash of `git diff` were unchanged after each. The Python mutations edited the file, with a `cp` backup restored after each, and the hash was unchanged too. After all of them `SalesAndShipmentsTest` ran 13 of 13 again.
- `WorkLongest` starts from `..Longer()` (code review), so the start value the build uses is `Longer`'s default, which the review-patch mutation above pins; the matrix row "Nothing delivered" is pinned through `Longer` and `OverdueStatus`.
- Not pinned separately: the 2 s pause between lock retries (DW-168, unchanged from 8.1).

**QA stage (2026-12-04; stacks `qa82` (as-of 2026-12-11) and `qa82m` (2026-12-14), both taken down; run from the stack's release tree with `OCD_STACK_LANE=epic-8`):**
- Files added or changed by QA: `python/tests/test_sales_kpi_sources.py` (QA, new, 9 tests), `python/tests/test_engine_sales.py` (QA, 3 tests added: 22 now), `ci/tier2/stock-kpis.test.sh` (QA, the criteria's own figures and the Warehouse catalog's words added to the checker).
- Gaps closed: the count of 380 shipment lines of quantity 0 was pinned only as "more than 0"; the figures 94, 134, 18 and 41 and the eight baskets were pinned only against the file; a negative quantity and a zero beside a positive quantity had no case; the source of the six declarations (grid places 3, 4 and 6, step, catalog keys, expected figures, no `Task`, no listing, drill-through or clock) and the Warehouse entries of the three tiles (five entries each, the muted line's sentence) had no static pin; `stock-kpis.test.sh` did not compare the new tiles' name, unit words and three terms with the catalog.
- Results: `ci/tests/python-unit.test.sh` 286 tests pass (274 before QA, plus 12). `ci/static-checks.sh`, `readme.test.sh`, `warehouse-readme.test.sh` and `kpi-one-reader.test.sh` pass. On `qa82`: `SalesAndShipmentsTest` 13 of 13, `stock-kpis.test.sh` `stock_kpis_fails=0` (`kpis_seconds=0.187`). On `qa82m`: `stock_kpis_fails=0` (`kpis_seconds=0.261`).
- mutation (QA): `sales.shipped_line_uids` `> 0` changed to `>= 0` -- `test_the_dataset_holds_380_shipment_lines_of_quantity_0_and_counting_them_as_shipped_would_change_the_late_count` red (with five more in `test_engine_sales`).
- mutation (QA): the same line changed to `!= 0` (a negative quantity ships) -- `test_a_negative_quantity_ships_nothing_and_a_zero_beside_a_positive_quantity_does_not_unship_the_line` red, and only it.
- mutation (QA, re-observed in code review after the AD-21 removal of the test that stated the figures): `sales.late-orders` of the 2026-12-11 file 94 -> 95 -- `test_reference_figures.test_the_engine_equals_the_expected_file_of_each_date`, `test_engine_sales.test_the_late_sales_orders_equal_the_file_of_each_date` and the 380 test red.
- mutation (QA, re-observed in code review): `shipments.overdue.shipments` of the 2026-12-14 file 41 -> 42 -- `test_reference_figures.test_the_engine_equals_the_expected_file_of_each_date` and `test_a_changed_value_fails_naming_the_figure_and_the_file` red.
- mutation (QA): `OverdueShipmentsKpi.GridPlace` 4 -> 2 and `RevenueByBasketKpi.GridPlace` 6 -> 5 -- `test_the_grid_places_of_the_five_warehouse_tiles_are_1_2_3_4_and_6` and `test_each_kpi_declares_...` red.
- mutation (QA): `LateSalesOrdersKpi.CatalogKeys` `warehouse.late` -> `warehouse.overdue` -- `test_each_kpi_declares_...` red. `ExpectedFigure` of the overdue KPI repointed -- the same test red. `Parameter Task = 4` added to the late KPI -- the same test red. `RevenueByBasketKpi.Format` "money" -> "count" -- `test_the_revenue_kpi_is_money_over_the_basket_level_...` red.
- mutation (QA): `warehouse.late.line` reworded -- `test_the_late_sales_orders_muted_line_is_the_sentence_of_the_story` red; `warehouse.revenue.against` renamed -- `test_each_new_tile_has_the_name_unit_and_three_definition_terms_in_the_warehouse_catalog` red.
- mutation (QA, rows never come from KPI listings): `kpiissues` written into `RevenueByBasketKpi` -- `test_no_kpi_or_cube_class_of_the_story_reads_a_listing_a_drill_through_or_the_clock` red; `GetKpiListing` appended to `RevenueByBasketKpi.cls` -- `ci/tests/kpi-one-reader.test.sh` red ("no file calls a KPI listing: src/OcuDocket/Ops/RevenueByBasketKpi.cls"); `$Horolog` in `SalesOrders.LateStatus` -- the same Python test red.
- mutation (QA, in the stack's tree copy, never the working tree; its two stated-figure cases went with the stated block in code review, AD-21): `warehouse.late.line`, `warehouse.late.name`, `warehouse.overdue.against` and `warehouse.revenue.left-out` edited in the copy's catalog -- each red with its own finding.
- Each mutation was applied to a backup-restored file, and a hash of `git diff` plus the untracked files was identical afterwards; `mutations_demonstrated` counted in the QA report.
- DW-177 probe (measured, Python only, no product change): `figures.figures()` over the supplied tables with `SC_Data.SalesOrder`, `SC_Data.SalesOrderLine` and `SC_Data.SalesShipmentLine` all absent raises `KeyError: 'SC_Data.SalesOrder'`; with any one of the three absent it raises `KeyError` naming that table. With the three tables present and empty, `figures()` answers `sales.late-orders` 0 and `sales.revenue.ordered` "0.00" and no basket figure. So the item is confirmed: a dataset without the tables stops every step 1 figure, not only the sales ones.

**Code review (2026-12-04; stack `k82cr` from the working tree, `OCUDOCKET_STEPS=1`, as-of 2026-12-11, taken down; slot C loaded and compiled the seven changed classes only, clean):**
- `ci/tests/python-unit.test.sh` 285 tests pass (286 before, less the removed AD-21 test). `ci/static-checks.sh`, `catalogs.py`, `layers.py`, `clock.py`, `kpi-one-reader.test.sh`, `readme.test.sh`, `warehouse-readme.test.sh`, `catalogs.test.sh` and `tier.test.sh` pass.
- On `k82cr`: the install passed (figure comparison included); `SalesAndShipmentsTest` 13 of 13 and `InventoryTest` 16 of 16 (both on `StepOneCase` now); `stock-kpis.test.sh` `stock_kpis_fails=0` (`kpis_seconds=0.072794`). `GET /v1/kpis` gives the late tile "94" with empty unit words.
- mutation (code review): `import os` added to `python/ocudocket/engine/sales.py` -- `ci/layers.py check` red ("AD-1 (a) ... sales.py:11 imports os"; the AC 1 `layers.py` bullet).
- mutation (code review): `SalesOrders.OpenStatuses` "Open,PartialShip" -> "Open" (scratch copy loaded into `k82cr`) -- `SalesAndShipmentsTest` red in 5 of 13: `TestTheLateLevelAtItsBoundaries`, the SQL oracle test, check (b) raw values, the tiles against the file and the build-time test.
- mutation (code review): `Dates.AsOfDays` with an empty as-of set to a fixed "2026-12-11" instead of the context's `Recorded().AsOf` (scratch copy into `k82cr`) -- `SalesAndShipmentsTest` red in 3 (the build-time test, the SQL oracle test at 2026-12-01 and 2026-12-14, the nothing-late test) and `InventoryTest` red in 3 (`TestLevelsAreWorkedAtBuildTimeFromTheRecordedAsOfDate`, `TestTheCubeFollowsTheBoundariesOverTheLiveLots`, the no-expired test), which also shows `Inventory` now reads its dates through `Dates`.
- mutation (code review): `SalesOrders.LateStatus` reading `Config.AsOf()` instead of `Dates.AsOfDays` -- `test_sales_kpi_sources.test_the_cubes_read_the_as_of_date_only_through_the_dates_class_and_the_context` red (cube=SalesOrders).
- mutation (code review): `warehouse.late.units` "" -> "orders" -- `test_sales_kpi_sources.test_each_new_tile_has_the_name_unit_and_three_definition_terms_in_the_warehouse_catalog` red (key `warehouse.late.units`).
- Each file-level mutation was restored from a scratchpad copy and a hash of `git diff` was unchanged; after the two ObjectScript mutants the working-tree classes were loaded back, the four cubes rebuilt on 2026-12-11, and `SalesAndShipmentsTest` 13 of 13 and `InventoryTest` 16 of 16 ran green again.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Late sales orders (94; Monday 134), overdue shipments (18; 41) and ordered revenue by basket ($361,968.39, eight baskets) are served as KPIs at grid places 3, 4 and 6 through the existing `Api.Kpi` -> `KpiGate` -> `KpiReaderItem` path, over three new build-time cubes. The rules core gained `sales.py` and the sales figures (orchestrator ruling C-1), and `step-1-engine.json` carries them for both dates. `kpis_seconds` with five real KPIs: 0.07 s on the Friday stack, 0.19 s on the Monday stack (Verification, Results).

**Files changed.**
- Cubes: `src/OcuDocket/BI/{SalesOrders,SalesLines,SupplyShipments,Dates}.cls`; declarations `src/OcuDocket/Ops/{SalesOrdersCube,SalesLinesCube,SupplyShipmentsCube,LateSalesOrdersKpi,OverdueShipmentsKpi,RevenueByBasketKpi}.cls`; catalog `src/OcuDocket/Text/Warehouse.cls`.
- Rules core and readers: `python/ocudocket/engine/sales.py` (new), `figures.py` (additive), `python/ocudocket_io/{tables,agreement}.py`, `expected/supplied/{2026-12-11,2026-12-14}/step-1-engine.json`.
- Tests: `src/OcuDocket/Test/BI/{SalesAndShipmentsTest,Reference}.cls`, `InventoryTest.cls` (shared helpers), `ci/tier2/stock-kpis.test.sh`, `python/tests/{test_engine_sales,test_agreement,test_engine_stock,test_readers}.py`.
- Outside `src/OcuDocket/BI/**`: all of the above except the four BI classes (footprint extensions, Design Notes).

**Review (one pass, 43 findings: medium 1, low 32, false 9, maybe-false 1).**
- Patches applied (fresh handoff): the unpinned "Nothing delivered" row (`Longer` extracted from `WorkLongest`, `TestNothingDeliveredLeavesNothingOverdue`; medium), the tier 2 basket check now compares each line in full, one renamed test, and 15 missing `mutation:` lines (all red).
- Deferred: 1 (the sales tables missing in another dataset, medium, unverified), in the frontmatter `deferred:` list.
- Rejected with reasons: all other findings, one row each in the Review Triage Log.

**Verification.** `ci/tests/python-unit.test.sh` (274 tests) and `ci/static-checks.sh` green on the final tree; `catalogs.py`, `layers.py`, `clock.py` green. On throwaway stacks (all taken down): `SalesAndShipmentsTest` 13 of 13, `InventoryTest` 16 of 16, `stock-kpis`, `kpis` and `step-one` tier 2 scripts 0 fails on the Friday install; `stock-kpis.test.sh` 0 fails on the Monday install (134 and 41). No browser or install-tier case added, so `ci.yml` is unchanged (DW-121).

**Follow-up review recommended:** false (one medium patched, no high).

**Residual risks.** `figures()` now needs the three sales tables (deferred item); Story 8.4 must map basket labels (product names) to per-basket figure keys (lower-case uid) when it sets `Task`; `WorkLongest`'s own "none" start literal is pinned only through `Longer`.
