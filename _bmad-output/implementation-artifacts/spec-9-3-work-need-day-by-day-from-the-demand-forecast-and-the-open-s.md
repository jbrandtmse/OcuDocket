---
title: 'Story 9.3: Work need day by day from the demand forecast and the open sales orders'
type: 'feature'
created: '2026-12-05'
status: 'done'
baseline_revision: '5ff3086ac11555a954d420cf6d43a61319f02150'
baseline_commit: '5ff3086ac11555a954d420cf6d43a61319f02150'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-9-context.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-9-2-declare-ocucandidate-the-plug-in-interface-for-decisions-and.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Every step 2a and step 3 decision compares supply with need, and no engine function works need yet: the demand forecast and the bill of materials have no reader, the sales line reader carries no quantity, and the step 2a engine file holds no need figure (the December 14 file does not exist).

**Approach:** Add one engine module, `python/ocudocket/engine/need.py`, that works each basket's and each part's need day by day from the as-of date through the horizon by PRD section 4.4, taking the open sales order lines from Epic 8's one unshipped-line rule in `engine/sales.py`. The step 2a engine owner (`figures_2a.worked`) names the need figures, the step 2a files of both as-of dates hold them, and the agreement check of the two readers covers them.

## Boundaries & Constraints

**Always:**
- The rules of PRD section 4.4 and PRD addendum section 1, carried over as the data study ran them (AR-34): a forecast row is spread evenly over its period (its start date's date part, for its number of days); an unshipped line is needed on its order's requested ship date, or on the as-of date when that date is before it; weeks run Monday to Sunday, cut to the days from the as-of date through the horizon; for each basket and week the orders are needed on their days and the forecast's excess over them (week forecast minus week orders, when above 0) is spread over the week's days in proportion to each day's forecast; part need is basket need times the bill of materials' quantity.
- Open sales order lines come only from `sales.sales_orders`, `sales.sales_lines`, `sales.shipped_line_uids` and `sales.unshipped_lines` (AR-31, AD-4). The line quantity is added to `sales.sales_lines` in place.
- Units are exact (`fractions.Fraction`) inside the engine; a figure is rounded half up to a whole unit only where `figures_2a` names it. The engine reads no clock, file, network or environment value; the as-of date and the horizon are arguments; standard library only (AD-1, AD-3).
- Each table's columns are known in one place: `need.demand_forecast` (forecast), `need.bill_of_materials` (bill of materials), `sales.sales_lines` (lines); `tables.COLUMNS` maps the same columns for the instance reader.
- The need figures live only in `expected/supplied/<as-of>/step-2a-engine.json`; tests read them through `expected.read` and never restate them. Input facts of the dataset may be stated.
- `engine/figures.py` and `engine/figures_2a.py` are edited additively only (new lines and entries; nothing reordered or reformatted).

**Never:**
- A second unshipped-line rule, a second reader of the sales tables, or a second instance reader (AD-4, AD-21).
- Substitute parts: a bill of materials row marked alternate never adds need (AR-32).
- The supply simulation, short days, covered parts or expiry figures (Story 9.4), any kind, job, API call or screen.
- Stack, tier 2 or install runs on the dev slot; any edit to a contended path (`src/OcuDocket/Flow/**`, `src/OcuDocket/Api/Humidity*`, `python/ocudocket_io/weather*`, `data/**sample*`, `demo/**`).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Even spread | one forecast row of 70 over 7 days starting on the as-of date | 10 on each of the 7 days | none |
| Spread cut by the window | a 30-day row that started 5 days before the as-of date, or runs past the horizon | only its days inside as-of..horizon count, each quantity/30 | none |
| Past-due line | unshipped line, order requested 3 days before the as-of date | needed on the as-of date | none |
| Line past the horizon | unshipped line requested after the horizon | not in need | none |
| No requested date | unshipped line whose order has no requested ship date | needed on the as-of date (Decided in-stage) | none |
| Orders below forecast | week forecast 70 (days 0,10,20,40), orders 20 on one day | that day gets its orders plus 50 x its forecast share; week total 70 | none |
| Orders above forecast | week forecast 10, orders 30 | the orders on their days, no forecast added; week total 30 | none |
| Week of the as-of date | as-of date on a Friday | that week counts Friday to Sunday only, both forecast and orders | none |
| Shipped or closed | line of a closed order; line shipped by a shipment line above 0; line whose only shipment line is 0 | first two not needed; the third needed | none |
| Bill of materials | basket need 3 on a day; rows part A x2, part B x1, part C x5 alternate | A 6, B 3, C 0 that day | none |
| Bad forecast row | period 0 or not a whole number; quantity or start date not a number or a date | ValueError naming the row's uid | raised, never a ZeroDivisionError |
| Horizon before as-of, or empty | `need.need(tables, as_of, horizon)` | ValueError | raised; `figures_2a.worked` instead leaves every `need.` figure unworked |
| Reference, December 11 | supplied dataset, CSV reader | every `need.` figure of the December 11 file equals the worked one | a difference names the figure and the file |
| Reference, December 14 | supplied dataset, CSV reader | the forecast and open-order figures of the December 14 file | as above |
| Two readers | CSV reader against the instance's tables (tier 2), and against the inverted fake (tier 1) | `agreement.differences` reports no difference over the forecast, bill of materials and line cells and over every step 2a figure of both dates | a changed instance cell names the table, the header and the key, and a need figure with its date |

</intent-contract>

## Code Map

- `python/ocudocket/engine/sales.py` -- Epic 8's one unshipped-line rule. `sales_lines` (L53) gains `quantity` (Decimal via `_number`, header `Quantity`); `sales_orders` (L42) gives `requested` (date part or None); `unshipped_lines` (L72) is the only filter need uses. Module doc (L6) already names Story 9.3 as a caller.
- `python/ocudocket/engine/stock.py`, `deliveries.py` -- style siblings: module doc states purity, `<TABLE>` constants, readers named after the table that raise ValueError naming the row; dates as YYYY-MM-DD text; `stock.py` already uses `Fraction` for exact values.
- `python/ocudocket/engine/figures_2a.py` -- the `step-2a-engine` owner: `worked(tables, context, expected)` (L48) works the decision-order case from the file alone; need figures are added to it. `OWNER`, `STEP` unchanged.
- `python/ocudocket/engine/figures.py` -- `_money`, `_count`, `FIGURE_NAME` and the `<prefix>.<uid lowercase>` naming (L52, L69); read-only here.
- `python/ocudocket_io/tables.py` -- `COLUMNS` (L10): instance column -> CSV header for every table the engine reads. Measured on slot C (INFORMATION_SCHEMA, read-only, 2026-12-05): `SC_Data.DemandPlan` has `uid, productId, startDate, timeFrameDays, quantity`; `SC_Data.BOM` has `uid, productId, itemId, quantity, isAlternate`; `SC_Data.SalesOrderLine` has `quantity`. CSV headers: `demandPlan.csv` `ID,Product,Location,StartDate,PeriodLength,Quantity,QuantityUOM`; `bom.csv` `bomid,ProductId,ItemId,ParentItemId,Quantity,UnitOfMeasure,IsAlternate,SubstituteFor`; `salesOrderLines.csv` has `Quantity`. Which header the loader writes to which column is an inference until a loaded stack agrees (Tasks).
- `python/ocudocket_io/agreement.py` -- `differences` (seam `plugin`): compares mapped cells, then `figures.worked` over both readers for each date holding a `step-1-engine` file, with context `{"asOf"}`. Extend `_dates`/`_figures` to every engine of `expected.ENGINES`.
- `python/ocudocket_io/expected.py` -- `ENGINES` (L22), `compare_steps` (L131) already route the `step-2a-engine` file to `figures_2a.worked` with the caller's context; the install passes `Context.Plain()` (holds `horizon` from the manifest; `src/OcuDocket/Ops/Figures.cls` L90). No change.
- `data/supplied/manifest.json` -- `horizon` 2027-01-31, `snapshotDate` 2026-12-11; tests take the horizon from here, never restate it.
- `expected/supplied/2026-12-11/step-2a-engine.json` -- holds the decision-order case; need figures are added after it. `expected/supplied/2026-12-14/` has no step 2a file yet.
- `src/OcuDocket/Test/Rules/ReadersTest.cls` -- the tier 2 agreement check (calls `ocudocket_io.agreement:differences` through `Rules.Bridge`), run by `ci/tier.sh 2`.
- Tests that change with this story (shared surfaces): `python/tests/test_readers.py` `test_the_map_is_the_one_measured_on_an_instance` (L138, pins `COLUMNS`); `python/tests/test_engine_sales.py` `line_row` (L19, no `Quantity`); `python/tests/test_engine_deadlines.py` L115-L132 call `figures_2a.worked(None, None, <whole Dec 11 file>)`; `python/tests/test_expected.py` L387-L392 compares the shipped Dec 11 file with context `{"asOf"}` only; `python/tests/test_agreement.py` (dates, compared counts); `python/tests/test_reference_figures.py` `stated_figures` (L53, watches `step-1-engine` only); `python/tests/fake_instance.py` inverts `COLUMNS` (no change needed).
- `ci/seams.txt` -- seam `step-2a-items` (L395-396, `deadlines.group`/`groups`) receives the public signatures of `need.py`; `ci/signature.py check` pins them.
- Prototype (plan, scratchpad, not committed): the rules above, over the cached supplied CSV files with exact fractions and the order-level requested ship date, reproduced every figure of the AC on both dates after rounding half up (exact, no one-unit difference).

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/engine/sales.py` -- add `quantity` to each `sales_lines` item (`_number(row["Quantity"], "quantity of the sales order line", uid)`); doc updated -- the one line reader carries what need counts (Rule 2).
- `python/tests/test_engine_sales.py` -- `line_row` gains `quantity="1"`; add one test that a bad quantity raises naming the line -- keeps Epic 8's tests green and pins the new column.
- `python/ocudocket/engine/need.py` (new) -- public functions per Design Notes item 2: `demand_forecast`, `bill_of_materials`, `days`, `forecast_by_day`, `orders_by_day`, `basket_need`, `part_need`, `need`; module doc states the rules, purity and the shapes -- the one implementation of need (AD-4) that Story 9.4 calls.
- `python/ocudocket/engine/figures_2a.py` -- additively: when the given file names any `need.` figure and the context holds `asOf` and a non-empty `horizon`, add the need figures of Design Notes item 3 to the answer; otherwise add none; module doc extended -- the step 2a owner works the frozen need figures.
- `expected/supplied/2026-12-11/step-2a-engine.json` -- append the December 11 need figures (item 3) after the decision-order case; `expected/supplied/2026-12-14/step-2a-engine.json` (new) -- the December 14 figures (item 3) -- the only place the figures are stated.
- `python/ocudocket_io/tables.py` -- `COLUMNS` gains `SC_Data.DemandPlan` and `SC_Data.BOM` (the columns of item 4) and `"quantity": "Quantity"` for `SC_Data.SalesOrderLine`; first confirm each header-to-column pair on the throwaway stack (a `SELECT TOP 3` of those columns in an SC session against the CSV rows) and record it under Design Notes -- the instance reader gives need the same cells.
- `python/tests/test_readers.py` -- the pinned map gains the measured entries.
- `python/ocudocket_io/agreement.py` -- `_dates`/`_figures` work every engine of `expected.ENGINES` for each date whose folder holds that engine's file, with context `{"asOf", "horizon": manifest horizon}`; the answer gains `engines` = {owner: [dates compared]}; `dates` keeps its meaning; module doc updated -- the agreement covers need (AD-21).
- `src/OcuDocket/Test/Rules/ReadersTest.cls` -- assert `result.engines."step-2a-engine"` holds both dates; doc names the step 2a figures -- the tier 2 surface of the agreement AC.
- `python/tests/test_engine_need.py` (new) -- one test per I/O matrix row on hand-built tables, plus: the reference test working `figures_2a.worked` over the CSV reader (`dataset_cache`) with the manifest's horizon for both dates against the files via `expected.check`; a changed value in a copied file fails naming `step-2a-engine/<name>` and the file; `need.need` total over parts equals the sum of its days; worked twice gives equal answers -- pins every AC rule.
- `python/tests/test_agreement.py` -- `engines` holds both dates for both owners; a changed `SC_Data.DemandPlan` quantity and a changed `SC_Data.BOM` quantity on the fake instance each name the cell and a `need.` figure with its date.
- `python/tests/test_engine_deadlines.py` -- the three tests at L115-L132 work the decision-order names of the file only (filter `decision-order.`) -- they pin the case, not need.
- `python/tests/test_expected.py` -- L387-L392 passes the manifest's horizon in the context; add a test that a step 2a file naming a `need.` figure with no horizon in the context is a difference with no worked value naming that figure.
- `python/tests/test_reference_figures.py` -- `stated_figures` also watches the `need.` figures of both `step-2a-engine` files (the decision-order case stays unwatched: Story 9.4, epic context) -- "nothing else states them" is tested.
- `ci/seams.txt` -- add the `def` lines of `need.py`'s public functions to seam `step-2a-items`; `ci/signature.py check` passes with 36 seams.

**Acceptance Criteria:**
- Given the supplied dataset through the CSV reader and the manifest's horizon, when the tier 1 tests run as of December 11 and as of December 14, then every figure of `expected/supplied/<date>/step-2a-engine.json` (the need figures and the decision-order case) equals what `figures_2a.worked` gives, and no Python test or source file states a `need.` figure of either file.
- Given hand-built tables for each I/O matrix row, when `need.py` works need, then the result is the row's expected output, and a line that `sales.unshipped_lines` leaves out never adds need.
- Given a throwaway `ci/stack.sh` stack with the supplied dataset installed, when `OcuDocket.Test.Rules.ReadersTest` runs, then the readers agree with no difference and the step 2a figures of both dates were compared.
- Given `expected.compare_steps` with step 2a on and the install's context, when the December 11 file is compared over the tables, then it reports no difference.
- Given Epic 8's callers, when the full tier 1 suite runs, then `sales.*` figures and every existing test stay green.

### Review Findings

Code review 2026-12-05 (`bmad-code-review`, full mode, tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor, none failed). 38 raw findings; 15 entries after grouping (high 0, medium 3, low 12): 10 patch, 5 defer, 12 rejected entries (15 rows). Each entry: severity / fix-risk / footprint / spec-status.

- [x] [Review][Patch] `agreement.differences` lists under `engines` every date whose folder holds the file, not the dates whose figures were compared, so `ReadersTest`'s "the step 2a figures of both dates were compared" passes when neither reader works a need figure (Rule 19: two runs that both produce nothing) [python/ocudocket_io/agreement.py:68] -- medium / low (a list filled after the comparison) / in-story / clear (Tasks: `engines` = {owner: [dates compared]}). Sources: acceptance-auditor, verification-gap, blind-hunter, edge-case-hunter.
- [x] [Review][Patch] The "Week of the as-of date" test does not pin Monday-to-Sunday weeks: weeks grouped as 7-day blocks from the as-of date leave every hand-built test green (only the December 11 reference test goes red) [python/tests/test_engine_need.py:192] -- medium / low (test only) / in-story / clear (AC 2, matrix row). Source: verification-gap.
- [x] [Review][Patch] A `KeyError` from the tables reader's rows (a `COLUMNS` entry that drops a column the engine reads) escapes `agreement.differences`, losing the cell differences it found first (implement residual risk) [python/ocudocket_io/agreement.py:75] -- low / low / in-story / clear. Source: lead input (implement stage).
- [x] [Review][Patch] `need.bill_of_materials`' doc says an alternate flag other than 1 or 0 raises, but an empty flag (a NULL from the instance) reads as not alternate; doc corrected and the empty case pinned [python/ocudocket/engine/need.py:72] -- low / low / in-story / clear. Sources: acceptance-auditor, edge-case-hunter, blind-hunter.
- [x] [Review][Patch] `need.part_need` called on its own with no basket need gives each part an empty map, against the module's day-map rule (`need.need` fills the window); the doc now states what `part_need` promises [python/ocudocket/engine/need.py:162] -- low / low / in-story / clear (Design Notes 2: Story 9.4 calls `need.need`). Sources: acceptance-auditor, blind-hunter.
- [x] [Review][Patch] `figures_2a.py` docs make claims the code no longer keeps: "this module only reads the case" and `worked` giving "nothing for a name it does not know" (need gives every part and day) [python/ocudocket/engine/figures_2a.py:3] -- low / low / in-story / clear (Rule 14). Source: blind-hunter.
- [x] [Review][Patch] `figures_2a.py` changed two code lines in place (the import and `found = {}`) where the spec says additively only; made additive (`from ocudocket.engine import need` on its own line, `found.update(...)`); the replaced doc lines stay replaced (Rule 14) [python/ocudocket/engine/figures_2a.py:28] -- low / low / in-story / clear. Sources: acceptance-auditor, blind-hunter.
- [x] [Review][Patch] `test_the_second_date_holds_the_forecast_and_the_open_orders` asserts the December 14 file holds exactly two names, which goes red when Story 9.4 adds its December 14 figures; now a subset check, as the step 1 tests do [python/tests/test_engine_need.py:333] -- low / low / in-story / clear. Source: blind-hunter.
- [x] [Review][Patch] `test_the_total_over_the_parts_is_the_sum_of_its_days_...` checks that part need is basket need times the bill, not what its name says; renamed [python/tests/test_engine_need.py:261] -- low / low / in-story / clear. Source: blind-hunter.
- [x] [Review][Patch] AC 5's recorded mutation (`quantity` 0) leaves the Epic 8 `sales.*` tests green by design, so no `mutation:` line shows its pinning tests can fail; mutation applied and recorded under Verification (Rule 19 LOW, closed in pass) [_bmad-output spec ## Verification] -- low / low / in-story / clear. Source: verification-gap.
- [x] [Review][Defer] A dataset whose manifest has no `SC_Data.DemandPlan` or `SC_Data.BOM` makes `need` raise `KeyError`; with step 2a on, the install-tier `nobom` case (manifest without `LoadBOM`) would stop at the figure gate [python/ocudocket/engine/need.py:47] -- deferred: pre-existing root cause DW-177 (engine reads tables by key; "kept an error", routed to 21-1), occurrence appended -- medium / low / in-story / clear. Source: edge-case-hunter.
- [x] [Review][Defer] The stated-figure scan watches only figures of 4 or more digits, so 11 of the 15 need figures could be restated in a test unnoticed (AC 1 holds today: no Python or ObjectScript file states one; `contract/strip.json:88`'s "308" is a Story 9.1 pack-first example) [python/tests/test_reference_figures.py:66] -- deferred: DW-272 `wontfix-accepted` (the threshold is the step 1 rule, which leaves 81 small figures unwatched; lowering it flags ordinary numbers) -- low / med / in-story / clear. Sources: acceptance-auditor, verification-gap.
- [x] [Review][Defer] Architecture addendum E-129 still says `COLUMNS` holds exactly the Story 2.2 map and that no other step's engine file is read [addendum.md:247] -- deferred: DW-273 `wontfix-accepted` (a planning artifact this review may not edit; the lead may refresh the row) -- low / low / out-of-footprint / clear. Source: blind-hunter.
- [x] [Review][Defer] Rule 2: `need._day` is a fourth date-part parser beside `sales._requested` and `deliveries._date_part` (and stock's inline one); its reason (a required start date, a message naming the forecast row) is real but unstated [python/ocudocket/engine/need.py:33] -- deferred: DW-274 `wontfix-accepted` (one shared parser touches Epic 2's and Epic 8's readers and their messages: not a two-way door) -- low / med / in-story / clear. Source: reviewer (Rule 2 check).
- [x] [Review][Defer] Negative forecast, bill of materials and sales line quantities are accepted: a negative line in a week with no forecast raises `ZeroDivisionError` in `basket_need`, the others give negative need (implement residual risk) [python/ocudocket/engine/need.py:153] -- deferred: DW-275 `wontfix-theoretical` (the supplied minimums are 50, 1 and 1 and the dataset is fixed at install; real when a dataset can hold a quantity below 0) -- low / low / in-story / clear. Sources: edge-case-hunter (2).

Rule 2 judgment (lead input): `sales.sales_lines` gaining `quantity` in place is the extension Rule 2 prefers (one line reader; Epic 8's tests stay green with `line_row`'s default quantity); `figures_2a.worked` is extended rather than copied. Rule 3: no user-facing surface (engine and agreement only), exempt; the tier 2 `ReadersTest` ran on stacks s93 and qa93. Rule 6: AD-1, AD-3, AD-4, AD-21, AD-22 and AD-23 hold (acceptance-auditor and reviewer).

Rejected:
- `low` `sales.sales_lines` now requires a numeric `Quantity` for every line, so a blank quantity stops step 1's sales figures and widens Epic 8's irregular-row gap (acceptance-auditor, edge-case-hunter): spec-bound, `by-design` (Tasks order `_number(row["Quantity"], ...)` and a test that a bad quantity raises; the epic context says to extend `sales_lines`); no line of the dataset has an empty quantity, and the cube reads no quantity, so no second rule diverges.
- `false` a test reads `OrderLineId` directly (acceptance-auditor): test code building the wrong rule on purpose; the engine reads lines only through `sales.*`.
- `false` `ci/signature.py` edited outside the footprint list (acceptance-auditor): recorded in implement record (e) and the Auto Run footprint; not contended.
- `low` `need.days` accepts ISO basic and week forms (`20261214`), after which text comparisons misplace or `KeyError` (edge-case-hunter x2, blind-hunter): `Config.Record` refuses an as-of date not written YYYY-MM-DD and every manifest horizon is written so; a guard for an unreachable form; real when a manifest horizon in another ISO form reaches need.
- `low` a huge period raises `OverflowError` without the row (edge-case-hunter): loud, periods are 7 to 90.
- `low` two part uids that differ only in case make one figure name (edge-case-hunter): the 16 part uids are distinct lowercased.
- `low` a nested bill of materials row (`ParentItemId`) is counted as a direct part (edge-case-hunter): Design Notes 4 decides a one-level bill; no row has a parent.
- `low` a manifest without `horizon` makes the agreement raise `KeyError` (edge-case-hunter): loud; every manifest carries it.
- `low` the CSV-side `worked` call sits outside the `try` (edge-case-hunter): pre-existing shape; the CSV side reads the shipped dataset; loud.
- `low` the changed sales line quantity test names only the cell (blind-hunter): Tasks scope the need-figure assertion to the forecast and the bill; the line's effect on need is pinned by the reference and unshipped-rule tests.
- `low` `_units` rounds a negative half toward +infinity, not away from zero as `ROUND_HALF_UP` (blind-hunter): need is never negative on data the product holds (DW-275).
- `low` the "cannot be worked over the tables reader" text does not name the engine (blind-hunter): the error text in it names the failure, and two existing assertions read the text.

## Spec Change Log

## Review Triage Log

### 2026-12-05 — Review pass
- verdicts: 16 entries (findings of the layers that share a cause are grouped in one row) — high 0, medium 0, low 12, false 4, maybe-false 0
- findings:
  - `[low]` `patch` part_need gave every part an empty day map when no basket had need (blind hunter, edge-case hunter, verification-gap) — fixed in `need.need` (a part with an empty map gets the window's zeros) and pinned by `test_every_day_of_the_window_is_in_every_part_even_with_no_basket_need`; mutation: `need.need` without the zero fill -> that test red, restored.
  - `[false]` `reject` sales_lines now requires and parses Quantity for every caller (blind hunter) — the spec orders it ("the line quantity is added to sales.sales_lines in place"); the dataset and the tests carry the column.
  - `[low]` `reject` part uid case collision or a uid that makes no figure name (blind hunter, edge-case hunter) — no such uid in the data; the figure name raises loudly, never silently, for an invalid name; theoretical.
  - `[low]` `reject` negative quantities and the zero-total division they would allow (blind hunter, edge-case hunter x2) — a negative forecast, bill or order quantity is not in the data and not a state the product makes; theoretical.
  - `[low]` `reject` agreement CSV-side `worked` call outside the `try` (blind hunter, edge-case hunter, verification-gap) — pre-existing shape of step 1's call; the CSV side reads the shipped, loader-checked dataset; a raise is loud, not silent.
  - `[false]` `reject` bad or missing horizon gives no reason (blind hunter) — spec Design Note 5 decides it: unworked, a difference with no worked value, pinned by a test.
  - `[false]` `reject` expected files pin only some need figures (blind hunter) — the files hold only figures the PRD states (Design Note 3, spec-bound).
  - `[low]` `reject` `need.py` imports `sales._number`; locals shadow the module name (blind hunter) — Design Note 2 directs the import (Rule 2); the locals are function-scope and harmless.
  - `[low]` `reject` stale docstring wording, long lines, a test name (blind hunter) — cosmetic.
  - `[low]` `reject` manifest without `horizon` raises KeyError (edge-case hunter) — every supplied manifest carries it and the install reads it the same way.
  - `[low]` `reject` manifest horizon before an as-of folder date leaves both readers with no need figures (edge-case hunter) — not reachable with the supplied manifest; the engine's own check reports a figure with no worked value.
  - `[low]` `reject` OverflowError on a huge period; missing table keys; `tables` None with a context (edge-case hunter x3) — theoretical, loud failures.
  - `[false]` `reject` three-digit need figures not watched by the scan (verification-gap) — the scan's 4-digit threshold is the established convention for the step 1 figures too; widening it would flag ordinary test numbers.
  - `[low]` `reject` rows with no `mutation:` line (bad forecast row, horizon guard, no requested date, window cut, rounding, AC4 positive half, AC5) (verification-gap) — each has a pinning test that ran green; the AC-level pinning tests carry the recorded mutations; a mutation line per matrix row is not required by Rule 19 (one per AC).
  - `[low]` `reject` subset assertion on forecast periods can pass on an empty list (verification-gap) — the reference tests over the same rows fail on an empty forecast.
  - `[low]` `reject` intent-alignment auditor: readings A to D; the diff implements D; the tier 2 surface (`ReadersTest`) was run on stack s93 at implement and under `ci/tier.sh 2` (descriptive findings, no defect).

## Design Notes

1. **Governing ADs:** AD-1 (pure std-lib core), AD-3 (as-of and horizon from the one context, no clock), AD-4 (one implementation per quantity; reuse Epic 8's unshipped rule), AD-21 (figures only in `expected/`; two readers agree), AD-22 (tier 1 rules, tier 2 agreement on a stack), AD-23 (contract story pins its engine functions in a seam).
2. **Decided in-stage: the interface of `need.py`** (dates are YYYY-MM-DD text; units `Fraction`; every day map holds every day from as-of through horizon, 0 where nothing is needed; keys in first-seen table order):
   ```
   demand_forecast(tables) -> [{uid, basket, start, days:int, quantity:Decimal}]
   bill_of_materials(tables) -> [{uid, basket, part, quantity:Decimal, alternate:bool}]
   days(as_of, horizon) -> [day, ...]               # ValueError when horizon < as_of
   forecast_by_day(forecast, as_of, horizon) -> {basket: {day: Fraction}}
   orders_by_day(orders, unshipped, as_of, horizon) -> {basket: {day: Fraction}}
   basket_need(forecast_days, order_days, as_of, horizon) -> {basket: {day: Fraction}}
   part_need(baskets, bom) -> {part: {day: Fraction}}
   need(tables, as_of, horizon) -> {"days", "forecast", "orders", "baskets", "parts"}
   ```
   `need` reads the tables once and is the call Story 9.4 makes. Numbers parse through `sales._number` (imported, not copied: same message form, Rule 2). A period that is not a whole number above 0 raises before any division.
3. **Decided in-stage: the figure names** (owner `step-2a-engine`, integers rounded half up from the exact value): `need.forecast.baskets` (forecast from as-of through horizon), `need.open-orders.baskets` (units on unshipped lines needed from as-of through horizon), `need.<part uid lowercase>.units` (each part's need through horizon) and `need.<part uid lowercase>.<YYYY-MM-DD>` (each part's need on each day). The files hold only figures the PRD states: December 11 -- `need.forecast.baskets` 10152, `need.open-orders.baskets` 916, `need.part008.units` 18220 (Dark Chocolate Santas), `need.part004.units` 11243 (Gingerbread Cookies), `need.part008.2026-12-11` 432, `.2026-12-12` 305, `.2026-12-13` 308, `.2026-12-14` 346, `.2026-12-15` 354, `.2026-12-21` 248, `.2026-12-22` 286, `.2026-12-23` 360, `.2026-12-24` 353; December 14 -- `need.forecast.baskets` 9717, `need.open-orders.baskets` 916 (addendum 1.3: unshipped lines unchanged). These values are Story 9.3's AC; the plan's prototype reproduced each exactly.
4. **Decided in-stage: columns.** `SC_Data.DemandPlan`: `uid`->`ID`, `productId`->`Product`, `startDate`->`StartDate`, `timeFrameDays`->`PeriodLength`, `quantity`->`Quantity`. `SC_Data.BOM`: `uid`->`bomid`, `productId`->`ProductId`, `itemId`->`ItemId`, `quantity`->`Quantity`, `isAlternate`->`IsAlternate`. Column names measured on slot C; the pairing is confirmed on the stack before it is written (Tasks). Location, unit of measure and `ParentItemId` are not read (one location; one-level bill of materials on the data).
5. **Decided in-stage: edge rules with no row in the supplied data.** An unshipped line whose order has no requested ship date is needed on the as-of date (it is open and promised no later date). A bill of materials row with `IsAlternate` 1 adds no need (a substitute, AR-32). A line requested after the horizon is outside need. `figures_2a.worked` works need only when the file names a `need.` figure (so decision-order-only files and `worked(None, None, ...)` read no table) and leaves them unworked when the context has no horizon (a difference with no worked value, like a case missing an input), never an exception at install.
6. **Decided in-stage: rounding.** The one-unit allowance of PRD addendum section 1 is not used: the comparison stays `expected.same` (exact), because every AC figure was reproduced exactly at plan. If a figure differs by one unit at implement, record it here and escalate rather than add a tolerance.
7. **Decided in-stage: the seam.** `need.py`'s signatures join seam `step-2a-items` (Story 9.2's step 2a engine seam) instead of a new seam: smaller, and its existing mutant covers the seam; the seam count stays 36.
8. **Integration ACs.** In-story consumers with observable effects: `figures_2a.worked` and `expected.compare_steps` (the install's step comparison) compare the need figures; `agreement.differences` and its tier 2 surface `ReadersTest` compare need over both readers. **Consumes:** Story 8.2 (`engine/sales.py` unshipped rule), Story 9.2 (`figures_2a`, `expected.ENGINES`), Epic 1/2 (`tables`, `csv_files`, `agreement`, manifest). **Consumed-by:** Story 9.4 (`need.need` per part and day for the supply simulation, short days, covered parts, expiring stock); later the step 2a kinds (`stop-buying`, `shipping-rule`) and step 3 kinds (`order-short-parts`, its week-by-week block) through 9.4.
9. **Rule 2 (extend, don't copy).** `sales.sales_lines` is extended in place (no second line reader); `need.py` readers follow `stock.inventory_lots`/`sales.sales_orders`; parsing reuses `sales._number`; the figures follow `figures.worked` (named cases worked only when given); the tests reuse `dataset_cache`, `fake_instance.inverted_query`, `expected.read`/`check`; the agreement extends `_figures` for every engine rather than adding a second loop.
10. **Ledger and retro inputs.** Ledger inbox: none. A-11 (AD-7 partial paths): no command writes in this story, so no partial-path row. DW-121: no browser or install-tier case is added; the tier 2 time is recorded at implement.
11. **Footprint extensions** (outside `contract/**` and `python/ocudocket/engine/**`, none contended): `python/ocudocket_io/tables.py`, `python/ocudocket_io/agreement.py`, `expected/supplied/2026-12-11/step-2a-engine.json`, `expected/supplied/2026-12-14/step-2a-engine.json` (new), `src/OcuDocket/Test/Rules/ReadersTest.cls`, `ci/seams.txt`, `python/tests/{test_engine_need,test_engine_sales,test_readers,test_agreement,test_engine_deadlines,test_expected,test_reference_figures}.py`.

12. **Implement record.** (a) Column pairing confirmed on stack s93 (`SELECT TOP 3` in an SC session against the CSV rows): `DemandPlan` `ID`->uid, `Product`->productId, `StartDate`->startDate (text `2027-01-04 09:00:00`, as the CSV), `PeriodLength`->timeFrameDays, `Quantity`->quantity; `BOM` `bomid`->uid, `ProductId`, `ItemId`, `Quantity`, `IsAlternate`->isAlternate (`0`/`1` text, 39 rows, none alternate); `SalesOrderLine` `Quantity`->quantity (`1`). (b) Every figure of the AC was reproduced exactly (no one-unit difference); no tolerance added. (c) `need.py` keeps a part whose bill of materials rows are all alternate as a map of zeros; `figures_2a` then works its `need.<part>.units` 0. (d) Quantities of a week whose orders reach or pass its forecast carry no forecast share, and the forecast of a week is counted only inside the window (the as-of week from the as-of date). (e) `ci/signature.py` `SEAMS` gained the `need.py` `Py(...)` entry, because `ci/seams.txt` lines are checked against that table; this file is outside the spec's footprint list and the change is that one line. (f) `figures_2a.worked` takes `context` as any `Mapping` (the install passes `Context.Plain()`); a context that is not one leaves need unworked.

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-9` with `export TMPDIR=<this session's scratchpad>`; every call passes `timeout: 600000`; long runs write to `"$TMPDIR/<name>.log"` and print `rc=$?`. Fresh tree for stack runs: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-93-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"`. Unit class call (S = stack, C = class): `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")\n' | bash ci/stack.sh session --name S SC`. No stack, tier or test run on slot C; slot C is used only for read-only SQL and for loading and compiling `ReadersTest` (`server` `ocudocket-slot-c`, `namespace` `SC`, identity checked with `iris_server_info`).

**Commands:**
- (loop) `python3 -I ci/dataset.py fetch` once if the host cache is empty, then `bash ci/tests/python-unit.test.sh` -- expected: green (`test_engine_need`, `test_engine_sales`, `test_readers`, `test_agreement`, `test_engine_deadlines`, `test_expected`, `test_reference_figures`).
- (loop) `bash ci/static-checks.sh && python3 -I ci/steps.py check && python3 -I ci/signature.py check && bash ci/tests/clock.test.sh && bash ci/tests/layers.test.sh` -- expected: all PASS (AD-1 scan, clock scan, `PASS signature: 36 seams`).
- (loop) `bash ci/stack.sh up --name s93 --from "$D" > "$TMPDIR/s93.log" 2>&1; echo rc=$?` -- expected: rc=0; then the column pairing check of Tasks in an SC session of s93.
- (loop) Unit class `OcuDocket.Test.Rules.ReadersTest` on s93 -- expected: every method passes, the count equals its `Test` methods.
- (loop) `bash ci/stack.sh down --name s93` -- expected: this session's stack gone.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0; record its minutes against the cap.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done` -- expected: no RED line.
- (once) `for t in ci/tests/[n-z]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done` -- expected: no RED line.
- (once) `bash ci/static-checks.sh` -- expected: PASS.

**Mutations to record (Rule 19; apply, observe red, restore by copy or `git checkout --`, confirm `git status --short` and `git diff --stat` unchanged):**
- `forecast_by_day` dividing by 7 whatever the period -> `test_engine_need` (even spread, 30-day row) and the reference test red.
- `orders_by_day` keeping a past-due line on its own date -> past-due row and reference red.
- `basket_need` taking forecast plus orders instead of the larger -> orders-below/above rows and reference red.
- weeks starting on Sunday -> week row and the Santas daily figures red.
- `part_need` counting alternate rows -> bill of materials row red.
- `sales.shipped_line_uids` counting quantity 0 as shipped (`> 0` made `>= 0`) -> `need.open-orders.baskets` reference red (AR-31).
- `figures_2a.worked` without the horizon guard -> the no-horizon `test_expected` test red.
- a `need.` figure written into a test file -> `test_reference_figures` scan red.
- `COLUMNS` `SC_Data.DemandPlan` `quantity` mapped to `timeFrameDays` -> `ReadersTest` on s93 red; `agreement._figures` without the step 2a engine -> `test_agreement` `engines` test red.

**Shared surfaces:** `tables.COLUMNS` (`test_readers`, `fake_instance`, `test_agreement`, `ReadersTest`); the `sales_lines` item shape (`test_engine_sales`, `figures.py`); the step 2a engine file of December 11 (`test_engine_deadlines`, `test_expected`); the files under `expected/supplied/2026-12-14/` (`FigureGateTest` allows `step-2a-engine.json` already); `agreement.differences`' answer (`test_agreement`, `ReadersTest`); the seam lines of `step-2a-items` (`signature.test.sh`). Every test added or changed passes on a fresh environment, in either order.

### QA stage (Rule 19; each applied, observed red, restored by copy, `git status --short` and `git diff --stat` unchanged)

- (QA) `python/tests/test_engine_need.py`: added `test_a_week_cut_by_the_horizon_counts_only_its_days_inside_and_an_order_past_the_horizon_does_not_reduce_it` (matrix rows "Spread cut by the window" and "Line past the horizon" at basket level, horizon in mid-week).
- mutation: `need.orders_by_day` puts a line needed after the horizon on the horizon (`spread[min(day, horizon)] += ...`) -> the new test and `test_a_line_requested_after_the_horizon_is_not_in_need` red. (matrix rows 2 and 4)
- mutation: `figures_2a._units` floors instead of rounding half up -> `test_the_figures_are_whole_units_rounded_half_up_...`, `test_every_figure_of_each_file_equals_the_worked_one` (Dec 11), `test_a_changed_value_in_a_copied_file_...` and `test_expected` `test_the_shipped_step_2a_engine_file_reports_no_difference_when_2a_is_on` red. (AC 1)
- mutation: `agreement._figures` context without the horizon -> `test_agreement` `test_a_changed_forecast_quantity_...` and `test_a_changed_bill_of_materials_quantity_...` red. (AC 3, tier 1)
- mutation: a changed instance cell on the throwaway stack qa93 (`UPDATE SC_Data.DemandPlan SET quantity = quantity + 700` on one row, then restored to its recorded value) -> `OcuDocket.Test.Rules.ReadersTest` failed ("the readers agree"); green before and after the restore. (AC 3, tier 2)
- mutation: `figures_2a._need_figures` reads the context key `horizon-x` instead of `horizon` -> `test_expected` `test_a_step_2a_file_naming_a_need_figure_with_no_horizon_...` and `test_the_shipped_step_2a_engine_file_reports_no_difference_when_2a_is_on` red. (AC 4)
- mutation: `sales.sales_lines` gives `quantity` 0 -> 21 failures of the 528 tests across `test_engine_need`, `test_engine_sales` and `test_expected` (the Epic 8 `sales.*` figure tests stay green: they read the line value, not the quantity). (AC 5, the shared line reader)

### Code review stage (Rule 19; each applied, observed red, restored by copy, `git status --short` and `git diff --stat` unchanged)

- mutation: `sales.sales_lines` reads `value` from the `Quantity` column -> 5 of the 22 `test_engine_sales` tests (revenue by basket, the figures, the dataset's ordered revenue and total) and `test_reference_figures` `test_the_engine_equals_the_expected_file_of_each_date` (both dates) red. (AC 5: Epic 8's `sales.*` pins can fail)
- mutation: `need._weeks` groups the window into 7-day blocks from the as-of date -> `test_the_week_of_the_as_of_date_counts_from_the_as_of_date_only` (its new next-Monday order case) and the December 11 reference test red. (AC 2, matrix row "Week of the as-of date")
- mutation: `agreement._figures` lists every date with a file under `engines` -> `test_agreement` `test_a_date_whose_figures_neither_reader_works_is_not_listed_as_compared` red. (AC 3, "the step 2a figures of both dates were compared")
- mutation: `agreement._figures` catches no `KeyError` -> `test_agreement` `test_a_column_the_tables_reader_does_not_map_is_a_difference_not_an_error` errors with `KeyError: 'Quantity'`.
- mutation: `need._ALTERNATE` reads an empty flag as alternate -> `test_a_bill_of_materials_row_reads_its_part_quantity_and_alternate_flag` red.
- After the review patches: `bash ci/tests/python-unit.test.sh` green (530 tests); `ci/static-checks.sh`, `steps.py check`, `signature.py check` (36 seams), `clock.test.sh` and `layers.test.sh` green. `OcuDocket.Test.Rules.ReadersTest` on throwaway stack cr93 (a release tree of the patched working tree, torn down after): 1 method passed, both step 2a dates compared.

## Auto Run Result

Status: done
Blocking condition: none

Summary: `python/ocudocket/engine/need.py` works each basket's and part's need day by day from the as-of date through the horizon; `sales.sales_lines` carries the line quantity; `figures_2a.worked` names the need figures; both step 2a files hold them; `tables.COLUMNS` and the agreement check cover the forecast, bill of materials and line quantity and every step 2a figure of both dates.

Files changed: `python/ocudocket/engine/need.py` (new, the need rules), `python/ocudocket/engine/sales.py` (quantity), `python/ocudocket/engine/figures_2a.py` (need figures), `expected/supplied/2026-12-11/step-2a-engine.json` and `expected/supplied/2026-12-14/step-2a-engine.json` (new) (the figures), `python/ocudocket_io/tables.py` (columns), `python/ocudocket_io/agreement.py` (every engine, horizon), `src/OcuDocket/Test/Rules/ReadersTest.cls` (step 2a dates), `ci/seams.txt` and `ci/signature.py` (seam lines), `python/tests/{test_engine_need,test_engine_sales,test_readers,test_agreement,test_engine_deadlines,test_expected,test_reference_figures}.py`.

Footprint extensions (outside `contract/**` and `python/ocudocket/engine/**`, none contended): the paths of Design Notes item 11 plus `ci/signature.py` (one `SEAMS` line; `ci/seams.txt` is checked against it).

Review: 1 patch applied (low), 0 deferred, 15 rejected with their reasons in the Review Triage Log. Follow-up review recommended: false (no high, fewer than two medium patched).

Verification: tier 1 `bash ci/tests/python-unit.test.sh` green (527 tests after the patch); `ci/static-checks.sh`, `steps.py check`, `signature.py check` (36 seams), `clock.test.sh`, `layers.test.sh` green; column pairing and `ReadersTest` on throwaway stack s93 (torn down); `ci/tier.sh 2` rc=0 in 348 s (5.8 minutes against the 20-minute cap, no cap change); the `ci/tests` once-loops printed no RED. Mutations recorded below.

Residual risks: a part uid that is not a valid figure name raises (no such uid in the data); negative quantities are not rejected; the `COLUMNS` mutation shows red as a `KeyError` rather than a value difference.

### Implement record (Rule 19 mutations; each applied, observed red, restored, `git status --short` unchanged)

- `forecast_by_day` dividing by 7 whatever the period -> `test_engine_need` red (the 30-day row, the week and figure tests).
- `orders_by_day` keeping a past-due line on its own date -> past-due row and the reference tests red.
- `basket_need` taking forecast plus orders -> orders-below and orders-above rows and the reference test red.
- weeks starting on Sunday -> the Sunday/Monday week row, the as-of week row and the reference test red.
- `part_need` counting alternate rows -> the bill of materials row red.
- `sales.shipped_line_uids` counting quantity 0 as shipped (`> 0` made `>= 0`) -> the unshipped row, the zero-shipment dataset test and `need.open-orders.baskets` of the reference test red.
- `figures_2a` without the horizon guard -> the no-horizon `test_expected` test and `FiguresTest` red.
- a `need.` figure written into a test file -> `test_reference_figures` scan red (`test_no_source_file_states_a_figure_of_the_expected_files`).
- `COLUMNS` `SC_Data.DemandPlan` `quantity` mapped to the `PeriodLength` header (applied inside the s93 container, then restored) -> `ReadersTest` red (`KeyError: 'Quantity'` from the agreement check).
- `agreement._figures` without the step 2a engine -> the `engines` assertion and the two need-cell tests of `test_agreement` red.

Tier 2 (`ci/tier.sh 2 --from "$D"`, once): rc=0, 59 classes, 520 methods, 9 scripts, `tier_seconds=348` (5.8 minutes against the 20-minute cap of `ci.yml`, well under 75%; no cap change). `OcuDocket.Test.Rules.ReadersTest` on s93 alone: 1 method, passed, with both step 2a dates compared.
