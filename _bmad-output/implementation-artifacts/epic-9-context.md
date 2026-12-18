# Epic 9 Context: Step 2a contract: decisions, jobs and the decision log (gate)

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Epic 9 is the gate for build step 2a. It fixes what the server lane (Epic 10), the screen lane (Epic 11) and every later kind, job, Settings and log lane build against, so those lanes can run side by side without guessing each other's shapes. Already done: the step 2a calls and the full item shape in `contract/` (9.1); `OcuCandidate`, the plug-in interface for decision kinds and jobs, their issue-raising KPI and the "Large amount" setting (9.2); and the reconcile fixes for the first decision kinds (9.5). What is left is the day-by-day engine: need (9.3), then supply against need, short parts, covered parts and stock that expires unused (9.4). Both are tested at tier 1 against the frozen reference figures. Every step 2a and step 3 decision takes these quantities from one place. The epic has little user value of its own and is kept as small as its contract allows.

## Stories

- Story 9.1: Add the step 2a calls and the rest of the item shape to the API contract (done)
- Story 9.2: Declare `OcuCandidate`, the plug-in interface for decisions and jobs, and their issue-raising KPI (done)
- Story 9.3: Work need day by day from the demand forecast and the open sales orders (next; Epic 8 is now merged in)
- Story 9.4: Compare supply with need day by day, and find short parts, covered parts and stock that expires unused (after 9.3)
- Story 9.5: Keep reconciling decisions and jobs when an issue waits on its workflow or one kind fails (done)

## Requirements & Constraints

- **Need (9.3).**
  - A demand forecast row is spread evenly over its period of 7, 30 or 90 days.
  - An open sales order line is needed on its requested ship date, or on the as-of date if that date is past.
  - Weeks run Monday to Sunday. For each basket and week, need is the larger of forecast and open orders. The orders are needed on their own dates. The forecast's excess over them is spread across the week's days in proportion to each day's forecast. The week holding the as-of date counts only from the as-of date on.
  - Basket need becomes part need through the bill of materials. There are no substitute parts.
  - A line is unshipped when its order is open or part-shipped and no shipment line above 0 ships it. The 380 shipment lines of quantity 0 count nowhere.
- **Supply against need (9.4).**
  - Shipments on the way and quantities on order count on their requested delivery date, or on the as-of date if that date is past. The shown estimate (ship date plus 3 days) is not used for planning.
  - Received goods carry no expiry and last through the horizon.
  - Each day, in order: add the deliveries, drop the lots that can no longer ship, then take the day's need plus any unmet need carried in, first-expiring-first. Stock is packable on the as-of date.
  - A day that ends with unmet need is a short day, and the shortfall carries forward.
  - Stock that expires unused is worked under a minimum days of 21, 14, 7 or 0. A saving is the difference from the current minimum days.
  - Shelf life left for stores is the minimum days less the longest store delivery on record.
- **Frozen figures.**
  - Expected figures live only under `expected/<dataset>/<as-of>/step-2a-engine.json`, for December 11 and December 14, 2026. The December 14 file does not exist yet, and 9.3 creates it.
  - The owner `step-2a-engine` is worked by `engine/figures_2a.py`. 9.3 and 9.4 add their figure names to its `worked`, so the install's step comparison keeps step 2a installable.
  - Tests read the figures from those files and never restate them. Epic 8's review removed tests that stated figures. An input fact of the dataset, such as the 380 zero-quantity lines, may be stated.
  - A difference of one unit or one dollar, from rounding fractional units, is not an error.
- **Two readers agree.** Tier 2 runs the same functions over the CSV files and over the instance's tables, and the results must be equal. Today the instance reader's column map carries no sales line quantity. Where 9.3 needs a column, extend the one reader. Do not add a second.
- **Same answer everywhere.** A figure is identical on every machine and every day for the same dataset, as-of date and settings.

## Technical Decisions

- **One implementation per quantity (AD-4).**
  - Every quantity is one function in `python/ocudocket/engine/`. Kinds, jobs, tools and API calls take it from there, and no kind story adds one.
  - The unshipped-line rule already exists, from Epic 8 Story 8.2, in `engine/sales.py`: `sales_orders`, `sales_lines`, `shipped_line_uids` and `unshipped_lines`. Each of these is the one place that knows its table's columns. 9.3 reuses them and writes no second rule. Extend `sales_lines` there if 9.3 needs each line's quantity.
  - The can-ship rule, lots, prices and the next-expiring lot live in `engine/stock.py`, from Epic 2. Shipments and the longest delivery on record live in `engine/deliveries.py`. Build on them.
  - The rules are the data study's Python, carried over unchanged. Reproducing the frozen figures proves exactly that, and nothing more.
- **Engine purity.**
  - Standard library only, checked by the AD-1 scan (`ci/layers.py`).
  - No clock, file, network or environment, checked by `ci/clock.py`. The as-of date is always an argument.
  - Results are plain data, never prose.
  - Money is a Decimal inside and a two-place decimal string across every boundary. A float is refused.
  - A full simulation runs in about 0.05 s, so working it once per command is affordable.
- **Epic 8 irregular rows.** Epic 8's retrospective found that the engine raises on an irregular row, while the cubes classify the same row quietly. This is latent on the supplied data. Keep one rule for each irregular row in both places, and do not widen the gap.
- **Delivered by 9.2, consumed later.**
  - `items.py`: the typed values, `fields` and `check_plan`.
  - `plugins.detect` and `plugins.plan`.
  - `engine/deadlines.py`: `group` and `groups`. Today first, then this week, then later; within a group, ordered by money at risk, then deadline, then uid.
  - `OcuCandidate`, with one canonical-JSON `detail` of at most 32000 characters.
  - `OcuDocket.Flow.Shape`, which provides `Item`, `DecisionRowOf`, `RowsOf`, `RecordTexts` and `asksFirst` at or above `large-amount`, default 10000.00.
  - 9.3 and 9.4 change none of these.
- **Checks on every story.**
  - The AD-1 scan and the signature test.
  - `ci/catalogs.py check` and `ci/steps.py check`.
  - Python tier 1 tests use `unittest` only, on 3.12.

## Cross-Story Dependencies

- **9.3 is unblocked.** Epic 8 merged, and its `engine/sales.py` came in with the integrate-forward merge. The orchestrator ruling to wait rather than write a second rule (AD-4) is now satisfied.
- **9.4 consumes 9.3's need.** Both build on Epic 2's stock rules, can-ship rule, deliveries and two dataset readers.
- **Forward risk for 9.4.** The examples in `contract/decisions.json` and `contract/settings.json` already state figures that 9.4 will freeze: the minimum-days savings in units and dollars, and $415,894.50 on order. The decision-order case in `step-2a-engine.json` holds 343457.50 and 96134.00. Today the stated-figure scan watches only the step 1 engine's file. If 9.4 widens the scan to its own file, it must reconcile those examples in the same story.
- **Downstream.**
  - Epics 10 and 11 open when this epic merges.
  - The step 2a kinds (`stop-buying`, `shipping-rule`), the pack-first list, Settings' minimum days and the step 3 kinds (short parts, order-by date) take short days, covered parts and the expiring-unused figures from 9.4's functions.
  - The week-by-week block of the item shape, used by `order-short-parts` at build step 3, is fed by the same simulation.
- **Open at epic close.** DW-230 (AD-3's clock caller list) is escalated to the decision sheet. It does not block 9.3 or 9.4.
