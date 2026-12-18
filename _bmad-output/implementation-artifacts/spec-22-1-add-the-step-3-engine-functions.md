---
title: 'Story 22.1: Add the step 3 engine functions'
type: 'feature'
created: '2026-12-10'
status: 'done'
baseline_revision: '31bc5aed8dadb333768beede360eddb5ec5d9aaa'
baseline_commit: '31bc5aed8dadb333768beede360eddb5ec5d9aaa'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-1 L106-115, AD-4 L149-160, AD-21 L414-424, AD-22 L426-444, AD-23 L446-457 only)'
  - '{project-root}/_bmad-output/planning-artifacts/prds/prd-OcuDocket-2026-11-28/prd.md (glossary L138-145; FR-15 to FR-17 L415-455; FR-21 L495-503 only)'
  - '{project-root}/_bmad-output/planning-artifacts/prds/prd-OcuDocket-2026-11-28/addendum.md (L129, L178-237 only)'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** The three step 3 decisions and the chase job (Epics 23 to 26) need the order lead time, the order-by date, the supplier choice, the estimated arrival and "part short today", and none of them exists in `python/ocudocket/engine/`, so each kind would work its own. Separately (DW-513 with retro item E12 A-4), one order line the engine cannot read (no quantity, no value) or a line at a negative unit price still stops every step 2a plug-in that reads prices, because Story 12.7's set-aside names only a part with two prices or none.

**Approach:** Add one pure engine function per step 3 quantity, built on the existing engine (Epic 2's overdue rule, `on_time_share`, `supply.supply`'s short days, `need`'s day of the as-of date, `stock.shippable_stock`), plus a step 3 figures module whose `expected/` files (owner `step-3-engine`, both dates) the reference-figure harness reproduces; and extend `stock.unpriced_parts` so the plug-ins' set-aside also names and removes a part with an unreadable order line or a negative unit price.

## Boundaries & Constraints

**Always:**
- AD-1: the new and changed engine code imports only the standard library, nothing from `iris`, and reads no clock, file, network or environment value; the as-of date, the horizon and the minimum days are arguments. Dates are `YYYY-MM-DD` text, units exact (`Fraction`/`Decimal`), results plain data (ids, numbers, dates, dict keys), never prose.
- AD-4: one function per quantity, built on the existing engine function it extends (Design Notes, "Extend, don't copy"); Epic 2's overdue-shipment rule stays the one rule (`overdue_shipments` asks the new `is_overdue`, behavior unchanged).
- AD-21: the frozen figures are stated only in `expected/supplied/<as-of>/step-3-engine.json`; tests read them through `ocudocket_io.expected.read`, never restate them; no step 3 figure restates a figure another `expected/` file states (the chosen supplier's share stays `on-time.sup-0006.share` of `step-1-engine.json`).
- Every figure the AC lists is measured by the engine from the supplied dataset; if the engine measures a different value, stop (see Never).
- Module-level `STEP = "3"` and `OWNER = "step-3-engine"` in the figures module, as `figures_2a` has them.

**Never:**
- Change a figure the AC states (8 days; SUP-0006 at 97.4%; the order-by dates and the days they are worked from; 70/86/139 and 70/133/202): if the engine measures another value, set the spec `blocked` with `intent gap` naming the figure, the measured value and how it was worked.
- Edit a held or contended file (`.coordination/epic-17-held-files.txt`, `epic-18-held-files.txt`; `ci/steps.py`, `ci/tier.sh`, `ci/tests/package-files.test.sh`, `release/steps`, `contract/**` this story); if the work needs one, stop with `intent gap: held file` naming it.
- Add a kind, a job, a contract field, an API call or a screen change; change what a kind does ("short today", the chase order and the move options take the functions in Epics 23-26).
- Make the step 1 or step 2a figures, or `unit_prices` itself, tolerant of a bad row: only the plug-ins' set-aside (`plugins._set_aside` via `unpriced_parts`) leaves a part out; `figures` stays strict.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Lead time | supplied tables | `order_lead_time` = `order-lead-time.days` of the file (8), the same both dates | none |
| Lead time, nothing delivered | no delivered shipment | `None` | none |
| Lead time, missing placed date | a delivered shipment whose purchase order has no placed date | - | `ValueError` naming the order |
| Supplier choice | supplied shares | `supplier-choice.supplier` (SUP-0006); its share is `on-time.sup-0006.share` of the step 1 file | none |
| Supplier tie | two suppliers at one share | the one with more delivered shipments; then the smaller uid | none |
| No delivery on record | every share `None` | `None` | none |
| Order-by, earlier short day | short days [Dec 14, Dec 22, ...], as of Dec 11, lead 8 | `orderBy` Dec 14, `workedFrom` Dec 22, `tooSoon` [Dec 14] (the file's figures) | none |
| Order-by, none preventable | every short day before as-of + lead, or none | `orderBy` and `workedFrom` `None`, `tooSoon` lists them | none |
| Order-by on the as-of date | first short day = as-of + lead | `orderBy` = as-of | none |
| Estimated arrival | on the way, ship + 3 >= as-of | ship date + 3 days | none |
| Estimated arrival, clamped | on the way, ship + 3 < as-of, not overdue | the as-of date | none |
| Estimated arrival, overdue | on the way >= longest delivery days (Epic 2's rule) | `None` | none |
| Estimated arrival, delivered | shipment with a delivery date | - | `ValueError` naming the shipment |
| Short today | supplied tables, Dec 11 / Dec 14 | parts [PART001], shippable 70, needed 86 / 133, lines due 139 / 202 (the file's figures) | none |
| Short today, none | shippable >= needed for every part | parts `[]`, lines due still listed | none |
| DW-513: unreadable line | supplied tables + one order line of a stocked part with an empty quantity or value | `plugins.unpriced` names the part, reason `unreadable-line`; `detect` for steps 0, 1, 2a equals detect over the tables without that part's rows; `recompute.run`'s `skipped` names it | `figures`/`unit_prices` over the same tables still raise naming the line |
| DW-513: negative price | supplied tables + one line of quantity above 0 and a negative value | named with reason `negative-price`, set aside as above | `unit_prices` raises naming the line |

</intent-contract>

## Code Map

- `python/ocudocket/engine/deliveries.py` -- `supply_shipments` L38 (lines carry `orderLine`), `purchase_orders` L74, `purchase_order_lines` L89 (line -> `order`), `on_time_share` L135 (supplier choice input), `overdue_shipments` L165 (Epic 2's rule: days on the way >= longest days; `None` longest = none overdue), `on_the_way` L160. Owned file (Epic 1/2), edited here (AD-23).
- `python/ocudocket/engine/supply.py` -- `supply(tables, as_of, horizon, minimum_days)` L124: `parts[p]["shortDays"]`, `short` list; the order-by date's input. Read-only.
- `python/ocudocket/engine/need.py` -- `orders_by_day` L119 (a line requested on/before the as-of date or with none is needed on the as-of date), `part_need` L163, `bill_of_materials` L65. Read-only; short today's "lines due" is the as-of day of `orders_by_day(..., as_of, as_of)`.
- `python/ocudocket/engine/stock.py` -- `shippable_stock` L198, `_line_price` L69 (the one reading of an order line's price), `unit_prices` L85, `unpriced_parts` L106 (today: `unread` parts excluded, so DW-513's refusal stays). Owned file, edited here.
- `python/ocudocket/engine/sales.py` -- `sales_orders`, `sales_lines`, `unshipped_lines`, `shipped_line_uids`, `_date_part`. Read-only.
- `python/ocudocket/engine/figures_2a.py` -- sibling figures module: `OWNER`, `STEP`, `worked(tables, context, expected)`, window check via `need.days`, `_units` rounding. Pattern for `figures_3.py`.
- `python/ocudocket/plugins.py` -- `unpriced` L165 / `_set_aside` L171: removes lots, order lines and their supply shipment lines of every named part; unchanged except its doc's reason list.
- `python/ocudocket_io/expected.py` -- `ENGINES` L24: the harness (check a, install gate `compare_steps`, `agreement`) works each engine owner's file through it; add the step 3 module. Owned file.
- `python/ocudocket_io/tables.py` -- `COLUMNS["SC_Data.PurchaseOrder"]` L20: add `orderPlacedDate` -> `PlacedDate` (property in `irislib/SC/Core/Data/Order.cls`; CSV header `PlacedDate`). Owned file (Epic 1); the instance's value is unconfirmed until ReadersTest runs on the stack.
- `src/OcuDocket/Flow/Lists.cls` -- `TableRows`, the constant `SC_Data.PurchaseOrder` statement (L330): add `orderPlacedDate` to its column list. Held by Epic 17; narrow grant (orchestrator ruling 2026-12-10, below). Nothing else in the class changes.
- `python/ocudocket_io/agreement.py` -- `_figures` L68 iterates `expected.ENGINES`; no edit, its result gains `engines["step-3-engine"]`.
- `python/tests/test_reference_figures.py` -- check a over the supplied CSV tables; `stated_figures` L222 and `parts_named_by_the_files` L40 cover owners 1 and 2a only.
- `python/tests/test_agreement.py` L30, L263 -- pin `found["engines"]` exactly; `python/tests/test_readers.py` L138 -- pins `tables.COLUMNS` exactly.
- `python/tests/test_unpriced_part.py` -- Story 12.7's set-aside tests (oracle: detect over the tables with the part's rows removed); pattern for the DW-513 test.
- `src/OcuDocket/Test/Ops/FigureGateTest.cls` L26-49 -- pins the package's expected files of the as-of date by name ("A later file has to be named here").
- `src/OcuDocket/Test/Rules/ReadersTest.cls` L34-37 -- tier 2 agreement over the instance; asserts step 2a's two dates.
- `ci/signature.py` L258-264, L303-308 / `ci/seams.txt` -- pinned engine seams (`Py(...)` selectors).
- `ci/layers.py` -- AD-1 scan (rule a) over `python/ocudocket`; run by `ci/static-checks.sh`.
- Dataset: `python/tests/dataset_cache.py` (`load_folder()`, host cache); manifest horizon `2027-01-31`.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/engine/deliveries.py` -- add `placed_dates(tables)` -> `{order uid: YYYY-MM-DD or None}` from `PlacedDate` (date part; a text that is not a date raises naming the order; the module doc names it as the purchase order table's second reader); add `is_overdue(shipment, as_of, longest_days)` and make `overdue_shipments` use it (behavior unchanged); add `estimated_arrival(shipment, as_of, longest_days)` = `None` when `is_overdue`, else the later of ship date + `ESTIMATE_DAYS` (3) and `as_of`; a delivered shipment raises `ValueError` naming it.
- `python/ocudocket/engine/ordering.py` (new) -- `order_lead_time(shipments, orders_placed, order_lines)`: over each delivered shipment and each purchase order its lines ship (line -> `order` of `purchase_order_lines`), days = delivery date - placed date; the smallest whole N with at least 9 in 10 of them (`count * 10 >= 9 * total`) at N or fewer; `None` with none; a delivered shipment whose order has no placed date, or whose line ships an unknown order line, raises naming it. `supplier_choice(shares)` (shares as `on_time_share` gives them): the uid with the highest share, ties by more delivered, then smaller uid; suppliers with share `None` skipped; `None` when none. `order_by_date(short_days, as_of, lead_days)` -> `{orderBy, workedFrom, tooSoon}`: `workedFrom` = first short day on or after as-of + lead, `orderBy` = `workedFrom` - lead, `tooSoon` = the short days before as-of + lead in order; `None`s when no short day qualifies. Module doc per the engine's other modules.
- `python/ocudocket/engine/today.py` (new) -- `parts_short_today(tables, as_of, minimum_days=None)` -> `{asOf, lines, parts}`: `lines` = the unshipped sales order lines (sales.*) that `need.orders_by_day(orders, unshipped, as_of, as_of)` puts on the as-of date, in table order; for each part of the non-alternate bill of materials, each due line's units of the part (line quantity x BOM quantity), `needed` their sum; `parts` = `[{part, shippable, needed, lines: [{line, units}]}]` sorted by part, only where `stock.shippable_stock` of the part's lots at `minimum_days` is below `needed`.
- `python/ocudocket/engine/figures_3.py` (new) -- `OWNER = "step-3-engine"`, `STEP = "3"`, `worked(tables, context, expected)`: `order-lead-time.days`, `supplier-choice.supplier`, `short-today.lines` (count), `short-today.parts` (space-separated uids, `""` when none), `short-today.<part lc>.shippable|needed` (whole units, half up as `figures_2a._units`); and, only when `context` holds an as-of date and a horizon not before it (`need.days`), `order-by.<part lc>.date|worked-from` and `order-by.<part lc>.too-soon` (space-separated days, left out when none) for each part of `supply.supply(...)["short"]` at the default minimum days. No `ROUNDED` pattern (every figure exact).
- `expected/supplied/2026-12-11/step-3-engine.json`, `expected/supplied/2026-12-14/step-3-engine.json` (new) -- `{"figures": {...}}` with every name above for the supplied dataset, values as the engine works them; confirm each equals the AC's figure before writing (a different value: stop, see Never).
- `python/ocudocket/engine/stock.py` -- `unit_prices` (via `_line_price`) also raises naming the line for a line of quantity above 0 whose value is below 0; `unpriced_parts` names a part with an order line it cannot read (`unreadable-line`) or at a negative price (`negative-price`), each part once, reason precedence `unreadable-line`, `negative-price`, `two-prices`, `no-price`; a part with an unreadable lot and no unreadable/negative line stays unnamed (Design Notes). Doc strings updated. `python/ocudocket/plugins.py` -- `unpriced` doc lists the four reasons.
- `python/ocudocket_io/expected.py` -- add `figures_3` to `ENGINES`; module doc names step 3. `python/ocudocket_io/tables.py` -- map `orderPlacedDate` to `PlacedDate` for `SC_Data.PurchaseOrder`.
- `src/OcuDocket/Flow/Lists.cls` `TableRows` -- add `orderPlacedDate` to the constant `SC_Data.PurchaseOrder` statement, paired with the `tables.py` mapping, so both readers give the same columns (U-130: the statement stays constant text). ONLY this statement's column list changes: not `Rows`, not `Listed`, not any other statement (the grant's bound). Proven by `ReadersTest` and `agreement.differences` on the throwaway stack.
- `python/tests/test_engine_ordering.py` (new) -- tier 1 for every I/O row of the lead time, supplier choice, order-by date, estimated arrival and short today (synthetic tables for edges; the supplied dataset through `csv_files.read` + `dataset_cache` for the AC figures, values read from the step-3-engine files); on the supplied dataset both dates: every overdue shipment (`overdue_shipments`) has `None` and every other on-the-way shipment the later of ship + 3 and as-of; short today's `needed` equals `need.part_need(need.orders_by_day(..., as_of, as_of), bom)[part][as_of]`.
- `python/tests/test_unreadable_order_line.py` (new) -- DW-513 / E12 A-4 rows of the matrix, both dates, steps `["0", "1", "2a"]`, oracle as `test_unpriced_part.py` (reuse its helpers by import, do not copy).
- `python/tests/test_reference_figures.py` -- add: the step-3-engine file of each date equals `figures_3.worked` over the supplied tables with the manifest horizon (`expected.check`); `stated_figures` and `parts_named_by_the_files` also read the step-3-engine owner (every figure watched); a changed step 3 value fails naming the figure and the file.
- `python/tests/test_agreement.py`, `python/tests/test_readers.py` -- update the exact pins: `engines` gains `"step-3-engine": DATES`; `COLUMNS` gains the placed date.
- `src/OcuDocket/Test/Ops/FigureGateTest.cls` -- name `step-3-engine.json` in the pinned list and its doc (nine files). `src/OcuDocket/Test/Rules/ReadersTest.cls` -- also assert `engines."step-3-engine"` holds both dates; doc names the step 3 file and the placed date.
- `ci/signature.py`, `ci/seams.txt` -- add seam `step-3-engine`: `ordering.py` Py(`order_lead_time`, `supplier_choice`, `order_by_date`), `today.py` Py(`parts_short_today`), `figures_3.py` Py(`worked`, `OWNER`, `STEP`), `deliveries.py` Py(`placed_dates`, `is_overdue`, `estimated_arrival`); regenerate the lines with `python3 -I ci/signature.py print` and add only the new ones.

**Acceptance Criteria:**
- Given Epics 12 to 16 merged (the owner relaxed Epic 17 on 2026-12-10), when `tests.test_engine_ordering` runs, then `python/ocudocket/engine/` has exactly one function for each of the order lead time, the order-by date (with the short day it is worked from), the supplier choice, the estimated arrival and part short today, and the overdue test inside `estimated_arrival` is `deliveries.is_overdue`, the function `overdue_shipments` uses (no second overdue rule).
- Given the supplied dataset, when `python3 -m unittest tests.test_reference_figures` runs, then the step-3-engine file of Dec 11 and of Dec 14 is reproduced exactly by `figures_3.worked`, and those files are the only place the figures are stated (`stated_figures` finds no other source line).
- Given the install's harness (integration), when `ocudocket_io.agreement.differences` runs over the supplied CSV files and an instance's tables (ReadersTest on a throwaway stack), then it reports no difference and `engines["step-3-engine"]` lists both dates; and with step 3 switched off, `FigureGateTest` passes with the nine named files.
- Given `ci/static-checks.sh`, when it runs, then the AD-1 scan (`ci/layers.py`) and the signature check pass with the new modules.
- Given DW-513 / E12 A-4, when one unreadable order line or one negative-price line is added to the supplied tables, then the step 2a plug-ins still run and return the oracle's candidates and the part is named, while the step 1 figures still refuse.

### Review Findings

Code review 1 (2026-12-10), full mode: blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor, all on the session model (full-opus). 28 raw rows; 8 entries kept (high 0, medium 3, low 5), all patched; 13 entries rejected (appendix). Rule 3: exempt (engine functions and tier 2 readers, no user-facing surface). Footprint extensions from the patches (not held, not contended): `python/ocudocket/jobs/remove_expired_stock.py` (`_reads` and two docs) and `python/ocudocket_io/agreement.py` (docs only).

- [x] [Review][Patch] (medium; fix-risk low: the job keeps a row the engine reads, as its doc says) The remove-expired-stock job now drops a negative-value order line without a word: `_readable` judges a line by `stock.unit_prices`, which now refuses a negative price, so the job's `figures` and `_worked` value the part at its other price instead of refusing (spec Never: the step 2a figures stay strict; `_readable`'s doc: the engine's refusals of the rows it reads stand) [python/ocudocket/jobs/remove_expired_stock.py:50]
- [x] [Review][Patch] (medium; fix-risk low: one test row) The lead time's "an order once for each shipment" rule has no test that can fail: dropping the `if order not in shipped` guard leaves every test green (Rule 19) [python/ocudocket/engine/ordering.py:45]
- [x] [Review][Patch] (medium; fix-risk low: one assertion) "Each part once" is not pinned for a stocked part whose only order line is negative: dropping `negative` from the `none -=` line names the part twice and every test stays green (Rule 19) [python/ocudocket/engine/stock.py:153]
- [x] [Review][Patch] (low) The docs that name the engines of `expected.ENGINES` still say step 1 and step 2a only (`agreement.py` module doc and `differences`; `expected.py`'s module doc does not name step 3, as the task asked) [python/ocudocket_io/agreement.py:7]
- [x] [Review][Patch] (low) `purchase_orders`' doc still says it is the one place that knows the purchase order table's columns; `placed_dates` reads one too [python/ocudocket/engine/deliveries.py:82]
- [x] [Review][Patch] (low) The supplied-dataset order-by test reads `given[name + "date"]`, so a short part with no order-by date (the file leaves the figure out) gives a KeyError instead of a comparison [python/tests/test_engine_ordering.py:177]
- [x] [Review][Patch] (low) `test_the_synthetic_needed_units_equal_the_part_need_of_the_as_of_day` loops over the short parts without asserting there are some, so it passes with nothing compared (Rule 19) [python/tests/test_engine_ordering.py:359]
- [x] [Review][Patch] (low) The synthetic "earlier short day" order-by row uses the Dec 11 file's own figures (short days Dec 14 / Dec 22, as of Dec 11), which the module doc says are never restated there (AD-21) [python/tests/test_engine_ordering.py:142]

Rejected:
- edge-case-hunter: a readable lot and a bad order line that both have a blank ProductId name "" as no-price, which hides the line's refusal - low: two corrupt rows in two tables, and the fix adds guards.
- edge-case-hunter: an order line table with no Quantity or Value column sets every part aside - low: both readers always map these columns, and `skipped` names every part, so nothing is silent.
- edge-case-hunter + blind-hunter: `order_lead_time` counts a delivery dated before its order was placed (negative days) - low: no dataset has one (supplied minimum 0), a few such rows move the 9-in-10 point by at most as many ranks, and the fix adds a guard; real if a dataset (Epic 21's generator) dates deliveries before placing.
- edge-case-hunter: `order_by_date` raises OverflowError past `date.max` - low: lead days come from `order_lead_time` over real dates.
- edge-case-hunter: a negative sales line or bill-of-materials quantity makes `lines` sum to less than `needed` - low: corrupt quantities, and the fix adds a branch.
- edge-case-hunter: two unshipped lines with one uid share one due verdict in `due_lines` - false: line uids are the tables' row ids, unique in both readers.
- edge-case-hunter: two part uids that differ only in case overwrite each other's figures - low: no such uids, and the fix adds a guard.
- edge-case-hunter: `overdue_shipments` no longer parses a bad as-of date when nothing is on the way - low: its one caller (`figures.worked`) reads the as-of date through the stock functions first.
- blind-hunter: the implement stage's triage log counts do not add up (30 rows against 31) - its fix edits the spec under review.
- blind-hunter: the step 3 file cannot state "no too-soon day", so `expected.check` would not see an extra one - spec-bound: the task says the figure is left out when none, and the tier 1 test compares the absence (`given.get(..., "")`).
- acceptance-auditor: step 3 figures equal step 2a figures (first short days; the order-short-parts deadline) - false: the first short day and the day an order-by date is worked from are two quantities, and the decision-order deadline is a stated input of step 2a's ordering case, not a worked figure.
- acceptance-auditor: the lead time is counted per delivered shipment, the glossary says per purchase order - spec-bound: Decided in-stage 1, accepted at the spec gate.
- acceptance-auditor: the supplier choice ranks the share rounded to one place - spec-bound ("shares as on_time_share gives them"), the share shown on the decision; no effect on the supplied dataset (97.4 against 94.4).

## Spec Change Log

- 2026-12-10 (lead, spec gate): Orchestrator ruling (decide), narrow grant on the Epic 17-held `src/OcuDocket/Flow/Lists.cls`, method `TableRows` only: this story adds `orderPlacedDate` to the `SC_Data.PurchaseOrder` statement (Story 22.2 adds `ocuChasedTime` to the `SC_Data.SupplyShipment` statement). Nothing else in `Lists.cls` changes; the statement stays constant text (U-130); the column is paired with its `tables.py` mapping and proven by `ReadersTest` and the agreement checks on the throwaway stack. Added to Code Map and Tasks; listed as a footprint extension.

## Review Triage Log

### 2026-12-10 - Review pass
- verdicts: 31 findings - high 0, medium 7, low 24, false 0, maybe-false 0 (9 patched, 22 rejected as by-design, spec-bound, theoretical or pre-existing; each row below)
- findings:
  - `[low]` `[reject]` blind: supplier choice ranks on the rounded share - spec-bound: the AC and Design Notes rank `on_time_share`'s output, and the tie then goes to more delivered shipments, as written.
  - `[low]` `[reject]` blind: `parts_short_today` refuses on bad price rows via `shippable_stock` - the spec builds it on `stock.shippable_stock`; the kinds' set-aside is Epics 23-26's; a loud refusal, not a wrong answer.
  - `[medium]` `[patch]` blind: no test for an unreadable or negative line with no part id - added `test_a_line_with_no_part_names_no_part_and_is_still_refused_naming_it`; mutation (drop the two discards) -> 2 failures.
  - `[medium]` `[patch]` blind: `figures_3.worked` context branches untested - added `FiguresThreeContextTest` (no context, bad as-of, no usable horizon, no delivery).
  - `[medium]` `[patch]` blind: `placed_dates` untested - added `PlacedDatesTest` (blank, timestamp, not a date naming the order).
  - `[low]` `[patch]` blind: a docstring overstates what the scan watches - reworded the `test_reference_figures` module doc.
  - `[low]` `[reject]` blind: the step 1 comparison now gets a horizon - step 1's `figures.worked` reads the as-of date only; its test passes unchanged.
  - `[low]` `[reject]` blind: engine reaches into other modules' private helpers - the spec names `figures_2a._units` and the sibling helpers (Rule 2); signature pins cover the public seams.
  - `[low]` `[patch]` blind/edge: `order_by_date` assumes ascending short days - docstring now states "ascending, as supply.supply gives them".
  - `[low]` `[reject]` blind: `due_lines` probes `need.orders_by_day` - the spec names `orders_by_day` as the source of "due"; a test pins agreement with `part_need`.
  - `[low]` `[reject]` edge: a negative lead time (delivered before placed) - not in the dataset, would raise loudly in `order_by_date`; theoretical.
  - `[low]` `[reject]` edge: one bad row stops every step 3 figure - refusing loudly on a bad row is the engine's convention (figures stays strict).
  - `[low]` `[reject]` edge: negative lead and a valid horizon raise mid-way - same as the negative lead row.
  - `[low]` `[reject]` edge: unsorted short days - same as the patched docstring row.
  - `[low]` `[reject]` edge: an unshipped line of an unknown order or a repeated line uid - `need.orders_by_day`'s own behavior, pre-existing.
  - `[low]` `[reject]` edge: a part uid with a space - `_name` rejects it through `FIGURE_NAME` before it reaches a figure.
  - `[low]` `[reject]` edge: other `unit_prices` callers now refuse a negative line - the spec's Decided in-stage 5; the plug-ins set the part aside first, and `figures` stays strict.
  - `[low]` `[reject]` edge: negative or unreadable line plus an unreadable lot hides the lot refusal - the spec's Decided in-stage 5 (a part set aside goes with its lots).
  - `[low]` `[reject]` edge: a line with no part still blocks the plug-ins - stated in the `unpriced_parts` doc; now pinned by the new blank-part test.
  - `[medium]` `[patch]` verification-gap: `placed_dates` has no direct test - same root cause as the blind finding; patched.
  - `[medium]` `[patch]` verification-gap: `figures_3.worked` context branches - same root cause; patched.
  - `[medium]` `[patch]` verification-gap: a blank-part line untested - same root cause; patched.
  - `[low]` `[reject]` verification-gap: no recorded mutation for the `Lists.cls` column, the nine-file pin or the ReadersTest key - the spec asks one mutation per AC and AC 3 has its line; these run on the stack, where ReadersTest and FigureGateTest passed.
  - `[medium]` `[patch]` verification-gap: `assertIn(part, parts_named_by_the_files)` also holds through step 1's file - added an assertion over the step 3 owner alone.
  - `[low]` `[reject]` verification-gap: `OneFunctionEachTest` matches names by substring - the overdue half is pinned by AST and behavior; a differently named duplicate is a review matter.
  - `[low]` `[reject]` intent-alignment: readings A-F listed - descriptive; the diff implements A with B (instance reader and stack tests); no divergence needing a change.
  - `[low]` `[reject]` intent-alignment: expected files are authored from the engine (reading D) - the AC's figures (8; SUP-0006; 70/86/139; 70/133/202; the order-by dates) were each measured and match.
  - `[low]` `[reject]` intent-alignment: a negative price now makes step 1 refuse - intended (Decided in-stage 5, AC 5 "step 1 still refuse").
  - `[low]` `[reject]` intent-alignment: `estimated_arrival` has no figure - Decided in-stage 4.
  - `[low]` `[reject]` intent-alignment: AC 3 and AC 5 are exercised on the instance only by the stack run - ReadersTest and FigureGateTest ran on the throwaway stack and passed.
  - `[low]` `[reject]` intent-alignment: AC 4 run not in the diff - `ci/static-checks.sh` passed in this run.

## Design Notes

**Architecture decisions:** AD-1 (pure core, the AD-1 scan), AD-4 (one function per quantity; Epic 2's overdue rule reused), AD-21 (expected answers in one place; check a), AD-22 (tier 1 for the rules, tier 2 for the readers' agreement), AD-23 (contract story: owned files edited here are listed below; `STEP = "3"`; `release/steps` untouched). No AC contradicts an AD.

**Owned files edited (AD-23) / footprint extensions (Rule 11, report to the lead):** inside the footprint: `python/ocudocket/engine/{deliveries,stock}.py`, the new engine modules, the two `step-3-engine.json` files. Outside it, not held or contended: `python/ocudocket/plugins.py` (doc only), `python/ocudocket_io/expected.py`, `python/ocudocket_io/tables.py`, `python/tests/test_{reference_figures,agreement,readers}.py`, `src/OcuDocket/Test/Ops/FigureGateTest.cls`, `src/OcuDocket/Test/Rules/ReadersTest.cls`, `ci/signature.py`, `ci/seams.txt`; held by Epic 17 under the orchestrator's narrow grant (2026-12-10): `src/OcuDocket/Flow/Lists.cls` `TableRows`, the `SC_Data.PurchaseOrder` statement's column list only. Story 22.2 edits `tables.py` again (chased time): sequential, same epic.

**Extend, don't copy (Rule 2):** `is_overdue` is extracted from `overdue_shipments` (one rule, two callers). `supplier_choice` ranks `on_time_share`'s output; `order_by_date` takes `supply.supply`'s `shortDays`; `parts_short_today` takes the due lines from `need.orders_by_day` and stock from `stock.shippable_stock`, and its per-line units are the one place a due line's need of a part is worked (`part_need` aggregates by day; a test pins that they agree). `figures_3` follows `figures_2a`'s shape and reuses its `_units`. `placed_dates` sits beside `purchase_orders` instead of adding a key to it, because `purchase_orders`' exact-shape tests (`test_engine_deliveries.py`, `test_engine_supply.py`) and every caller would change for one reader. The DW-513 test imports `test_unpriced_part`'s helpers.

**Decided in-stage:**
1. Lead time reading: per delivered shipment (each delivery of a purchase order), days from the order's placed date to the delivery date, 9 in 10 at or under N. Measured on the supplied dataset (1,667 shipments): 8, matching the AC; this is also the population of the addendum's 1,667-shipment back-test. Turned down: per purchase order to its last delivery, which measures 9 (contradicts the frozen 8); per order to its first delivery measures 8 too but calls a part-delivered order delivered. All delivered shipments count on both dates (the as-of date never moves a shipment, deliveries' doc).
2. "Lines due" (139 / 202) counts every unshipped sales order line due on or before the as-of date, whatever its basket (49 / 75 of them need candy canes); the AC's 139 and Story 23.1's pack list (131 + 8) select this reading. A line with no requested ship date is due, as in `need.orders_by_day`.
3. Supplier ties after delivered shipments: smaller uid (deterministic; `deadlines.groups` does the same).
4. Figures: the supplier is stated by uid only, and its share is read from the step 1 file (AD-21); estimated arrival has no frozen figure, so no `expected/` figure: its AC is pinned by tier 1 over the supplied dataset.
5. DW-513: an unreadable lot stays a refusal (the entry and E12 A-4 name order lines and negative prices only); a part with an unreadable line is set aside with its lots, so such a lot no longer stops it. `unit_prices` now refuses a negative price so that `figures` stays strict and `unpriced_parts` names exactly what `unit_prices` refuses.
6. Minimum days: short today and the order-by figures use the default (21) unless given; the kinds pass the setting.

**Integration (Rules 1, 2):** Consumed-by: Story 23.1 (`parts_short_today`, `estimated_arrival`: the decision, its facts and its pack list's lines and units), Story 23.2 (pack list), Story 24.1 (`order_lead_time`, `order_by_date`, `supplier_choice`), Story 24.2 (the order's supplier), Story 25.1 / 25.2 (`supplier_choice`, short today's parts for the lines moved), Story 26.1 (`estimated_arrival`; short today's parts order the chase list). Integration AC in this story: AC 3 (`ocudocket_io.agreement` / ReadersTest and the install gate's `ENGINES` consume `figures_3`). Consumes: `deliveries`, `supply`, `need`, `stock`, `sales`, `csv_files.read`, `dataset_cache`.

**Ledger (Rule 17):** DW-513 is addressed by the stock.py task, the DW-513 rows of the matrix and AC 5, with E12 A-4.

**Note for Story 22.2:** `parts_named_by_the_files` now includes step 3's parts (PART001), so a contract pack-list example must name a part no `expected/` file names (the existing rule).

**Instance check:** `tables.py` maps `orderPlacedDate`; whether the product's loader fills it is confirmed by ReadersTest on the stack. If the instance leaves it empty, stop with `intent gap: placed date not loaded` (the lead time cannot be worked on an instance).

## Verification

**Commands:**
- (loop) `cd python && python3 -B -m unittest tests.test_engine_ordering tests.test_unreadable_order_line tests.test_reference_figures` -- expected: OK.
- (loop) `cd python && python3 -B -m unittest tests.test_engine_deliveries tests.test_engine_supply tests.test_unpriced_part tests.test_remove_expired_stock tests.test_expected tests.test_agreement tests.test_readers` -- expected: OK.
- (once) `bash ci/tests/python-unit.test.sh` -- expected: one PASS line.
- (once) `bash ci/static-checks.sh` -- expected: rc 0, the AD-1 (`ci/layers.py`) and `ci/signature.py check` lines PASS.
- (once) On ONE throwaway stack (`TMPDIR` = the session scratchpad; `OCD_STACK_ROOT` the same; `docker compose ls -a | grep ocd-epic-22` empty first; `bash ci/stack.sh up --name s221` from the working tree, with `OCD_STACK_CAP=8` for that one call only if it refuses at the cap), one class per call through `ci/stack.sh session --name s221` in namespace `SC` with the unit-test manager: `OcuDocket.Test.Rules.ReadersTest`, then `OcuDocket.Test.Ops.FigureGateTest` -- expected: each total equals its Test methods, 0 failed. Then `bash ci/stack.sh down --name s221`; `docker compose ls -a | grep ocd-epic-22` empty.

**Mutations (Rule 19, one per AC; each applied, observed red, reverted byte-identical):**
- AC 1: mutation: `estimated_arrival` with its own `>` comparison of the days on the way instead of `is_overdue` -> `tests.test_engine_ordering` red (5 tests: the exactly-the-longest-days row, the overdue row, both dates over the supplied dataset, and the one-overdue-rule AST test).
- AC 2: mutation: `order_by_date` with `earliest` = the as-of date (no lead) -> `tests.test_reference_figures` red, `step-3-engine/order-by.part008.date: worked 2026-12-06, ... says 2026-12-14`; mutation: `SHARE_TENTHS = 8` (8 in 10) -> `order-lead-time.days` red (worked 7, file says 8), both dates.
- AC 3: mutation: `figures_3` dropped from `expected.ENGINES` -> `tests.test_agreement` red (the `engines` pin, 2 tests); ReadersTest on the stack asserts the same key.
- AC 4: mutation: `import os` in `ordering.py` -> `python3 -I ci/layers.py check` FAIL AD-1 (a) at `ordering.py:17`.
- AC 5: mutation: unreadable parts left out of `unpriced_parts` (the old `- unread` exclusion) -> `tests.test_unreadable_order_line` red (5 tests); mutation: the negative-price check dropped from `_line_price` -> its negative rows red (4 tests).

**QA stage (Rule 19, re-demonstrated; each applied, observed red, reverted with `git checkout --`, `git status --short` empty after each):**
- AC 1: mutation: `estimated_arrival` tests `_days_on_the_way(...) > longest_days` itself instead of `is_overdue` → `tests.test_engine_ordering` red (5: the exactly-the-longest-days row, the overdue row, both dates over the supplied dataset, the one-overdue-rule test).
- AC 2: mutation: `ordering.SHARE_TENTHS = 8` → `tests.test_reference_figures` red (`step-3-engine/order-lead-time.days: worked 7, ... says 8`, both dates).
- AC 3: mutation: `figures_3` dropped from `expected.ENGINES` → `tests.test_agreement` red (2: the `engines` pin and the inverted-reader agreement). Pairing of the `SC_Data.PurchaseOrder` column with `Flow/Lists.cls`: mutation: the `orderPlacedDate` entry dropped from `tables.COLUMNS` → `tests.test_readers` and `tests.test_lots_source` red (3: the map pin and the two Lists.cls literal checks; no held file touched). The stack classes (ReadersTest, FigureGateTest) were not re-run: no ObjectScript changed since they passed.
- AC 4: mutation: `import os` added to `ordering.py` → `python3 -I ci/layers.py check` FAIL AD-1 (a) at `ordering.py:17`.
- AC 5: mutation: unreadable lines no longer named by `unpriced_parts` (set cleared) → `tests.test_unreadable_order_line` red (5 tests).
- QA result: no test gap found against the matrix (every row has a pinning test; see `test_engine_ordering.py`, `test_unreadable_order_line.py`); no test file added or changed by QA; `bash ci/tests/python-unit.test.sh` PASS (1272 tests); both loop commands OK (77 and 231 tests).

**Code review stage (Rule 19, the tests the review added; each applied, observed red, restored from a copy, `git diff` byte-identical after each):**
- AC 5 (the step 2a figures stay strict): mutation: the `stock._NegativePrice` clause dropped from `remove_expired_stock._reads` (the job drops a negative line again) → `tests.test_unreadable_order_line` red (`test_the_remove_expired_stock_figures_still_refuse_a_negative_line_naming_it`).
- AC 5 (each part once): mutation: `negative` dropped from `none -= unreadable | negative | two | left` in `stock.unpriced_parts` → `tests.test_unreadable_order_line` red (`test_a_part_is_named_once_under_the_first_reason_that_holds`, the stocked part whose only line is negative).
- AC 2 (the lead time's population, Decided in-stage 1): mutation: the `if order not in shipped` guard dropped from `ordering.order_lead_time` → `tests.test_engine_ordering` red (`test_two_lines_of_one_order_in_one_shipment_count_once`).
- Review result: `bash ci/tests/python-unit.test.sh` PASS (1274 tests); `bash ci/static-checks.sh` rc 0, no FAIL (AD-1 scan and `ci/signature.py check`, 39 seams, PASS). No ObjectScript changed, so the stack classes were not re-run.

**Shared surfaces:** the files under `expected/supplied/<date>/` (pinned by `FigureGateTest` and read by the reference-figure harness, `stated_figures`, `parts_named_by_the_files`), `expected.ENGINES` (`agreement.differences`' `engines`, pinned by `test_agreement` and ReadersTest), `tables.COLUMNS` (pinned by `test_readers`), `plugins.unpriced`' reasons and the tables the plug-ins get (`test_unpriced_part`, `test_remove_expired_stock`, `test_stop_buying`), `ci/seams.txt`, the AD-1 scan. Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

Summary: step 3 engine functions added (`ordering.py`: order lead time, supplier choice, order-by date; `today.py`: parts short today; `deliveries.py`: `placed_dates`, `is_overdue`, `estimated_arrival`; `figures_3.py`), `expected/supplied/<date>/step-3-engine.json` for both dates, `stock.unpriced_parts` names unreadable and negative-price lines (DW-513 / E12 A-4), `orderPlacedDate` read by both readers. Every AC figure was measured as stated (8 days; SUP-0006; 70/86/139 and 70/133/202; order-by dates); `orderPlacedDate` is loaded on the instance.

Files changed: engine `deliveries.py`, `stock.py`, new `ordering.py`, `today.py`, `figures_3.py`; `plugins.py` (doc); `ocudocket_io/expected.py` (ENGINES), `tables.py` (placed date); `src/OcuDocket/Flow/Lists.cls` (the `SC_Data.PurchaseOrder` statement's column list only, under the orchestrator's grant); `FigureGateTest`, `ReadersTest`; `ci/signature.py`, `ci/seams.txt`, `ci/tests/signature.test.sh`; the two expected files; tests `test_engine_ordering`, `test_unreadable_order_line` (new), `test_reference_figures`, `test_agreement`, `test_readers`, `test_unpriced_part` (four old refusal tests rewritten).

Footprint extensions (outside Epic 22's list, not held): `python/ocudocket/plugins.py` (doc only), `python/ocudocket_io/expected.py`, `python/ocudocket_io/tables.py`, `python/tests/test_{reference_figures,agreement,readers,unpriced_part}.py`, `src/OcuDocket/Test/Ops/FigureGateTest.cls`, `src/OcuDocket/Test/Rules/ReadersTest.cls`, `ci/signature.py`, `ci/seams.txt`, `ci/tests/signature.test.sh` (seam count 38 to 39 and one mutant). Held, under the narrow grant: `src/OcuDocket/Flow/Lists.cls` `TableRows`, the `SC_Data.PurchaseOrder` column list.

Review: 31 findings, 9 rows patched (6 root causes: tests for `placed_dates`, the `figures_3.worked` context branches and blank-part lines; a stronger step 3 part assertion; two doc fixes), 0 deferred, 22 rejected with reasons in the triage log. Follow-up review recommended: false (patched: 0 high, 7 medium rows, all test additions).

Verification: loop tests (ordering, unreadable line, reference figures; deliveries, supply, unpriced part, remove expired stock, expected, agreement, readers) OK after the patches; `ci/tests/python-unit.test.sh` PASS (1272 tests); `ci/static-checks.sh` no FAIL (AD-1 and signature, 39 seams, PASS); `ci/tests/signature.test.sh` rc 0; on one throwaway stack (torn down) `ReadersTest` 1/1 and `FigureGateTest` 3/3 passed, run before the test-only patches above; mutations of Rule 19 recorded in Verification, plus the blank-part mutation (red, restored).

Residual risks: the stack classes were not re-run after the Python test patches (no ObjectScript changed since). The step 3 source and tests avoid the literals `PART001` and `SUP-0006`; a later contract example must name a part no expected file names.
