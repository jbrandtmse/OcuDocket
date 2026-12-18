---
title: 'Story 24.1: Raise "order short parts" with its options, facts and week-by-week table'
type: 'feature'
created: '2026-12-11'
status: 'done'
baseline_revision: '8e0f73256702355e3498f55afa34fd188432756d'
baseline_commit: '8e0f73256702355e3498f55afa34fd188432756d'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-1, AD-2, AD-3, AD-4, AD-6, AD-15, AD-22, AD-23, AD-27, AD-28; Conventions "Items of step 2a" (U-194), "Catalogs", "Expected answers", "Step switch", "Declarations")'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred:
  - summary: >-
      The cautious quantity of a part can exceed its full quantity when the part's shortfall at the end of the month is larger than at the horizon.
    evidence: |-
      order_short_parts.py `_worked` takes `cautious` from `days[through].short` and `full` from the horizon's short with no cap, so a delivery after the month end that
      recovers the shortfall would price the cautious option above the full one. Not reachable in the supplied dataset (both dates measured); would be settled by a dataset where a delivery after the as-of month's end closes a short part.
    location: >-
      python/ocudocket/kinds/order_short_parts.py:_worked
    severity: medium (unverified)
  - summary: >-
      A short part with no unit price (no lot on hand and no purchase order line) raises a bare KeyError from `stock.unit_prices` in `_worked`.
    evidence: |-
      `price = prices[part]` is read for every short part. Every short part of the supplied dataset has a price; whether any dataset can hold a short part with no price (need for a part never bought or stocked) would settle it.
    location: >-
      python/ocudocket/kinds/order_short_parts.py:_worked
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** Build step 3 has one kind (short today). Sam has no decision for the parts that will run short against need through the horizon. He cannot see when each must be ordered, what ordering costs, or how much of the shortfall rests on the forecast.

**Approach:** Add the `order-short-parts` kind (`python/ocudocket/kinds/order_short_parts.py`, `KIND = "order-short-parts"`, `STEP = "3"`), modeled on `short_today.py`. It gives one candidate `order-short-parts__all` over every short part, with three options (full, cautious, leave-as-is), facts, notes, rows and the item's `weeks` block. Every shared quantity comes from the engine (AD-4). Add its catalog class, its KPI declaration class, its two `expected/` files and its tier 1 and tier 2 tests. Promote `need._weeks` to one public engine week helper (Epic 9 retro A-6).

## Boundaries & Constraints

**Always:** take supply against need, short parts, the order lead time, the order-by date with its worked-from and too-soon days, and the supplier choice from `ocudocket.engine` (`supply.supply`, `ordering.order_lead_time`, `ordering.order_by_date`, `ordering.supplier_choice`, `deliveries.on_time_share`). Keep the rules core pure (AD-1). Return keys and numbers, never prose (AD-15). Name parts by own-kind key parameters with a fallback (U-194). Show money as a two-place string. Use US spellings.

**Never:** add to `contract/`, `OcuDocket.Api` or `web/` (AD-28). Never write `plan`, purchase orders, Approve, the tier 3 test or the README part (Story 24.2). Never edit a held file (Epics 18 and 27; `FigureGateTest.cls` only with a grant). No substitute part in any option. Never change an AC's stated figure or the data to fit a measurement.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Supplied, Dec 11 | tier 1 tables, as-of 2026-12-11, horizon 2027-01-31 | one candidate `order-short-parts__all`: PART008 (order-by 12-14 from 12-22, 10,570 short), PART004 (12-27 from 01-04, 4,660 short); deadline 12-14; money at risk $145,311.08 (U-200); full $55,322.50; cautious 2,014 Santas $6,545.50; order nothing 2,643 trays; full recommended | none |
| Supplied, Dec 14 | as-of 2026-12-14 | order-by 12-18 and 12-29; full order $50,127.50 (within $1 of $50,128.47); no too-soon fact; full recommended | none |
| Too-soon short day | Dec 11, PART008 `tooSoon` = [12-14] | one fact: short by 212 on 12-14 for 1 day, note: ordering cannot help, deliveries due 12-15 close it; no deadline or option tied to it | a run still short on the last too-soon day gets the note without a closing day |
| No short part | every part covered | `detect` returns `[]`, `figures` returns `{}` | none |
| No lead time or no supplier | no delivered shipment | `detect` returns `[]`, `figures` returns `{}` (no order-by date or supplier can be worked) | none |
| Full order costs at least the money at risk | unit prices raised | the cautious option is recommended; its reason states both figures | none |
| Unknown words | part, basket or supplier uid that is no key segment | the kind's fallback keys (`unit`, `basket`, `subject.fallback`, `col.*`); never a raw uid in a stored part | none |

</intent-contract>

## Code Map

- `python/ocudocket/kinds/short_today.py` -- the sibling to model on (Rule 2): module doc, `_words` (own-kind key params, fallback for a non-segment uid), `_candidate`, `_options`, `_rows`, `figures` with `_name`/`FIGURE_NAME`. Borrows `stop_buying._money`, `_whole`, `_names`, `SUPPLIER`, `PRODUCT`.
- `python/ocudocket/engine/supply.py:124` `supply(tables, as_of, horizon)` -- `parts[p] = {stock, onTheWay, onOrder, days{d: {need, delivered, stock, short}}, shortDays, short}`, `short` (uids). A day's `short` is the unmet need carried at the day's end, so the horizon's `short` is the last day's.
- `python/ocudocket/engine/ordering.py` -- `order_lead_time(shipments, placed, lines)` (None when nothing delivered), `supplier_choice(shares)`, `order_by_date(short_days, as_of, lead) -> {orderBy, workedFrom, tooSoon}`.
- `python/ocudocket/engine/deliveries.py:43,94,101,120,142,147` -- `supply_shipments`, `placed_dates`, `purchase_order_lines`, `on_order`, `suppliers`, `on_time_share` (`{delivered, onTime, share}`).
- `python/ocudocket/engine/need.py:135` `_weeks(window)` -- the private week cut used by `basket_need` (L154). Only caller. `need.need(...)["forecast"|"orders"]` give the basket day maps; `bill_of_materials` the BOM.
- `python/ocudocket/engine/figures_2a.py:87,92` `_units` (half up) and `_total` -- reuse for whole units and the forecast/open-order totals (as `figures_3` imports `_units`).
- `python/ocudocket/engine/sales.py:69,122` -- `sales_lines` (`basket`, `quantity`, `value`) and `ordered_revenue_by_basket`: a basket's price is its ordered revenue over its ordered units.
- `python/ocudocket/engine/stock.py:91` `unit_prices` -- `{part: Fraction}` (PART008 13/4, PART004 9/2).
- `python/ocudocket/items.py` -- `weeks` check L386 (columns are plain keys; cells money/number/count/date), facts `counts` L320, option labels (`recommended`, `cautious`, `leave-as-is`), rows main-cell rule L445.
- `src/OcuDocket/Flow/Shape.cls` -- `WeeksOf` L742 (label `<kind>.weeks.label`, optional `.weeks.hide`, each column key through `Say`, which refuses a key the catalog lacks); `KeyText` L869 (param fallback: own key, else `<kind>.unit.one|many` for `.one`/`.many`, else `<kind>.subject.fallback`); facts with `counts` give a `share` figure (L680). Contract `WeekTable` exists (`contract/decisions.json` L1396): no contract change.
- `src/OcuDocket/Text/ShortToday.cls`, `src/OcuDocket/Ops/ShortTodayKpi.cls` -- catalog and KPI declaration siblings.
- `python/tests/test_short_today.py`, `python/tests/test_short_today_catalog.py` -- tier 1 patterns (`tables()`, `context(as_of)`, `figures_of`, `changed`, `keys_of`, `shown`).
- `src/OcuDocket/Test/Flow/ShortTodayListTest.cls` -- the tier 2 model (extends `ShippingRuleCase`; `Steps`, `QuietStopBuying`, `RealUids`, `OtherUid` quieted by `QuietFixture.Quiet`, `Pass`/`AwaitTask`, KPI removal in `OnAfterAllTests`).
- `src/OcuDocket/Test/Ops/FigureGateTest.cls:26-35,50` -- the pinned expected-file list and doc comment (granted edit).
- `python/tests/test_reference_figures.py:235` -- the watched owners list.
- `expected/supplied/<date>/step-2a-engine.json` -- `supply.part00{8,4}.short`, `need.forecast.baskets`, `need.open-orders.baskets` (both dates), `need.part00{8,4}.units`, `supply.part008.2026-12-14.short` (Dec 11), `decision-order.order-short-parts.*` (Dec 11). `step-3-engine.json` -- `order-by.*`, `order-lead-time.days`, `supplier-choice.supplier`. `step-1-engine.json` -- `on-time.sup-0006.*`.

## Tasks & Acceptance

**Execution:**
- [ ] `python/ocudocket/engine/need.py` -- rename `_weeks` to public `weeks(window)` (signature unchanged), with a doc comment stating the contract: the days of the window grouped by the Monday that starts their week, in order, the first and last groups cut by the window. `basket_need` calls `weeks`. No other change (A-6; need.py stays the only place weeks are cut).
- [ ] `python/tests/test_engine_need.py` -- `WeeksTest`: a window Fri 2026-12-11 to Sun 2027-01-31 gives 8 groups, the first 12-11..12-13, every other starting on a Monday with 7 days; a window ending mid-week has a short last group; the groups concatenate to the window.
- [ ] `python/ocudocket/kinds/order_short_parts.py` -- new, see Design Notes "The item". `detect(tables, context, readings)` and `figures(tables, context)`; no `plan` (Story 24.2). Module doc in the sibling's style.
- [ ] `src/OcuDocket/Text/OrderShortParts.cls` -- new catalog, `Prefix = "order-short-parts"`, `Step = "3"`, the keys and wording of Design Notes "Text"; ASCII with `\u` escapes.
- [ ] `src/OcuDocket/Ops/OrderShortPartsKpi.cls` -- new: extends `OcuDocket.Ops.CandidateKpiDeclaration`, `Parameter Step = "3"`, `Parameter KindId = "order-short-parts"`, doc comment as `ShortTodayKpi`.
- [ ] `expected/supplied/2026-12-11/order-short-parts.json`, `expected/supplied/2026-12-14/order-short-parts.json` -- new, `{"figures": {...}}` written from `figures()` only after every value is checked against Design Notes "Measured".
- [ ] `src/OcuDocket/Test/Ops/FigureGateTest.cls` -- the granted edit, exactly: in the `AssertEquals` list insert `order-short-parts.json` between `humidity.json` and `pack-first-list.json`, and in its message name "the shipping rule, short today, order short parts and stop buying kinds'"; in the doc comment "eleven" becomes "twelve" and "order-short-parts.json, the step 3 order short parts kind's," is added after the humidity.json clause. Nothing else (plain union with Epic 27's `soft-goods.json`).
- [ ] `python/tests/test_reference_figures.py:235` -- add the kind's owner (`order_short_parts.KIND`) to the watched owners.
- [ ] `python/tests/test_order_short_parts.py` -- new, modeled on `test_short_today.py`; every stated figure read from `expected/` (the kind's file, `step-1/2a/3-engine`), none copied. Covers each matrix row on both dates, and: the scan lists the kind only with `3` on; `plugins.detect` accepts the candidate; AD-4 pins (with `supply.supply` patched to report no short part `detect` returns `[]`; the order-by dates equal `step-3-engine`'s); the rows' total equals `moneyAtRisk` and the sum of the row money cells; per part the week need cells sum to `need.<part>.units` (Dec 11), the delivered cells to the units counted (`on-the-way` + `on-order`, Dec 11) and the last short cell equals `supply.<part>.short`; no option id, key or label names a substitute; the parts', basket's and supplier's params are their own-kind keys, and non-segment uids get the fallback keys.
- [ ] `python/tests/test_order_short_parts_catalog.py` -- new, modeled on `test_short_today_catalog.py`: the catalog holds exactly the keys the Friday item names plus every part's, basket's and supplier's words (each read from the dataset, never a list in the test: a missing key fails by name) and the fallbacks; the title and the recommended short form render word for word ("Order the parts that will run short", "Order the full shortfall: $55,322.50" from the expected cost); the reasons hold their figures; every placeholder is a parameter; field sizes as 23.1 (issue name/counted <=128, issue text <=512, option name <=64, record <=512, agree <=34); unknown `PART999`, `PROD999`, `sup-9999` render the fallbacks; `ci/catalogs.py check` passes.
- [ ] `src/OcuDocket/Test/Flow/OrderShortPartsListTest.cls` -- new tier 2 class modeled on `ShortTodayListTest` (extends `ShippingRuleCase`, steps `0 1 2a 3`, declarations run, `QuietStopBuying = 1`, quiets `shipping-rule__all` and `short-today__PART001`, `RealUids` lists every real uid a recompute writes, KPI removed when the product did not hold it, `AwaitTask` so no analysis is left waiting). (a) The real recompute writes `order-short-parts__all` open, listed, with an `issueUid`; the decision as the router serves it has the title, the recommended short form word for word, money at risk and deadline of the kind's file, amounts of the expected full and cautious costs and none on order nothing, the week table (label "See supply against need by week", 6 columns, 8 weeks, first week 2026-12-11), and its rows' total text equals the money at risk; `RecordTexts` gives the same title. (b) With steps `0 1 2a` no record of the kind is written.
- [ ] `src/OcuDocket/Test/Flow/ShortTodayListTest.cls`, `src/OcuDocket/Test/Flow/ShortTodayPlanTest.cls` -- each test also quiets `order-short-parts__all` (a second `QuietFixture.Quiet` beside the shipping rule's) and lists it in `RealUids`, so the new step 3 kind leaves no analysis waiting. Same edit in any other step-3-on class the shared-surface runs turn red for this reason.

- [ ] [Lead, spec gate: U-194 binding] `src/OcuDocket/Flow/Shape.cls` `WeeksOf` -- a column may be a `{key, fallback}` object, read exactly as `OcuDocket.Text.PackList` `Heading` reads one (Rule 2: extend that pattern, never copy it): the key is shown when `OcuDocket.Text.Renderer.Has(key)` and it is of this kind's catalog, else the fallback, which must itself be a key of this kind (a `col.*` key); neither -> the item is refused as today; never a raw key. A plain string column keeps today's behavior. The kind emits each part-specific column as `{key, fallback: <the matching col.* key>}`. Test (tier 2, in `OrderShortPartsListTest` or the existing Shape test class): a week table whose part column key the catalog lacks serves the `col.*` fallback text; one whose fallback is also unknown or of another kind is refused; with a `mutation:` line. Footprint extension: `Flow/Shape.cls` (not held).

**Acceptance Criteria:**
- Given Epic 22 is merged, when the module is scanned with step `3` on, then `detect` returns exactly one candidate `order-short-parts__all` while a short part exists and none otherwise, and every shared quantity comes from the engine.
- Given the supplied dataset as of December 11, when the decision is served, then it names Dark Chocolate Santas and Gingerbread Cookies with the AC's order-by, worked-from and short figures, deadline December 14 and money at risk $145,311.08, the too-soon fact and its note, the forecast note (10,152 against 916), and Ribbon & Box Packaging with 97.4% and the same-price note.
- Given the options, when they are worked, then full is $55,322.50 ($34,352.50 + $20,970.00), cautious is 2,014 Santas for $6,545.50 through December 31 and no Gingerbread Cookies, order nothing shows 2,643 Office Party Sharing Trays and $145,311.08, and the full order is recommended with its numbers in the reason.
- Given the week-by-week block, when the decision is served, then it holds each short part's need, deliveries and shortfall week by week through the horizon, and the rows behind the main number add up to the money at risk.
- Given the Monday date, when the tier 1 test runs as of December 14, then order-by dates are December 18 and December 29 and the full order is within one dollar of $50,128.47.
- Given the kind's other files, when they are added, then the catalog gives the AC's title and short form, the declaration class declares the issue KPI, the `expected/` files hold both dates, and `git diff` shows nothing under `contract/`, `src/OcuDocket/Api` or `web/`.

### Review Findings

Code review 1 (2026-12-11, full-opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `8e0f7325` + working tree). 40 rows: high 0; 16 rows kept in 12 entries (9 patch, 3 defer), 24 rows rejected (appendix).

- [x] [Review][Patch] DW-609: the cautious quantity of a part can exceed its full quantity (month-end carried shortfall above the horizon's); cap it at the full quantity (med, fix-risk low) [python/ocudocket/kinds/order_short_parts.py:_worked]
- [x] [Review][Patch] The catalog test copies stated figures (212, 262, 269, the through, too-soon and closed-by dates) instead of reading them from `expected/` (med, fix-risk low) [python/tests/test_order_short_parts_catalog.py]
- [x] [Review][Patch] The week table's shortfall cells are pinned only at the horizon: a week-by-week short cell equal to the horizon short in every week passes (AC 4; med, fix-risk low) [python/tests/test_order_short_parts.py:test_the_week_table_holds_each_short_parts_need_deliveries_and_shortfall_by_week]
- [x] [Review][Patch] The minimum-days setting the kind passes to `supply.supply` is never varied in a test (dropping it stays green; the sibling pins it) (low, fix-risk low) [python/tests/test_order_short_parts.py]
- [x] [Review][Patch] No test tells a too-soon day apart from the deadline (on Dec 11 both are 12-14) (matrix "Too-soon short day"; low, fix-risk low) [python/tests/test_order_short_parts.py]
- [x] [Review][Patch] The stack test asserts no served fact: AC 2's part words, the too-soon and forecast notes, the supplier and its 97.4% share are pinned only at tier 1 (low, fix-risk low) [src/OcuDocket/Test/Flow/OrderShortPartsListTest.cls]
- [x] [Review][Patch] A basket with ordered units but no ordered revenue takes the shortfall at a price of $0.00 (zeroing the money at risk), against the module doc's rule; the rule and its tie-break are untested (low, fix-risk low) [python/ocudocket/kinds/order_short_parts.py:_baskets]
- [x] [Review][Patch] Several baskets not built whose whole units total 1 read "1 baskets" (low, fix-risk low) [python/ocudocket/kinds/order_short_parts.py:_options]
- [x] [Review][Patch] The too-soon test compares every engine too-soon figure with the first fact only (low, fix-risk low) [python/tests/test_order_short_parts.py:test_the_too_soon_day_is_one_fact_with_its_note_and_no_deadline_or_option_of_its_own]
- [x] [Review][Defer] DW-611: the full order is the carried shortfall at the horizon, not its peak from the worked-from day: when a later delivery lowers the carried shortfall the full order leaves short days, and a part whose horizon shortfall rounds to 0 orders nothing yet sets the deadline [python/ocudocket/kinds/order_short_parts.py:_worked] — deferred: not reached in the supplied data (peak equals the horizon shortfall for both parts on both dates, measured; the carried shortfall does dip after the worked-from day), spec-bound quantity rule; routed to Story 24.2, whose purchase-order quantities and "no short day from the delivery date through the horizon" check decide the order size (med, fix-risk med, in-epic)
- [x] [Review][Defer] DW-612: the spine's Conventions row "Items of step 2a" does not record the new stored form of a week column, `{key, fallback}` (both own-kind keys) [ARCHITECTURE-SPINE.md:548] — deferred: a planning-artifact amendment (Rule 20) outside review authority; escalated for the lead (med, fix-risk low, out-of-footprint)
- [x] [Review][Defer] DW-610: a short part with no unit price raises a bare KeyError [python/ocudocket/kinds/order_short_parts.py:_worked] — deferred: DW-610, already routed to Story 24.2 (dispatch: do not patch here); occurrence appended

**Decided in review:** DW-609 is capped as the dispatch offered (the safe direction: the cautious option never orders more than the full one). The order-size rule itself (the peak carried shortfall from the worked-from day) is DW-611, routed to Story 24.2, which owns the purchase-order quantities. Runs after the last patch: the spec's tier 1 loop OK; `ci/tests/python-unit.test.sh` rc 0 (1492 tests, no FAIL or ERROR); `ci/static-checks.sh` rc 0; `OrderShortPartsListTest` alone on a fresh stack c241: 2 methods, 0 failed, open analyses 0 before and after; stack removed. The kind's item and figures for the supplied data are unchanged (the expected files still match), so no other tier 2 or tier 3 class was re-run.

**Rejected (appendix):**
- (blind) the served options carry no figures (2,643 trays, $145,311.08, the cautious units): low, spec-bound -- Design Notes leave `effect` lines to Story 24.2; the figures are served in the rows and the `.record` texts.
- (blind, edge, auditor) a basket uid that is a key segment the catalog lacks renders "units": low -- the spine's U-194 rule (a missing noun word falls back to the kind's `unit.one`/`unit.many`); the catalog test requires words for every basket of the dataset.
- (blind) `note.forecast` is attached unconditionally: spec-bound -- Design Notes decided not to re-check it (a new engine quantity, AD-4); measured true on both supported dates; reopen_if a dataset where open sales orders alone make a part short.
- (blind, edge x3) the recommendation never weighs cautious against the money at risk; risk $0.00; through equal to the horizon; cautious of 0 units recommended: spec-bound -- the Design Notes' recommended rule and "the cautious option is always offered, even when it orders 0 units". [AMENDED 2026-12-12, Story 32.2, U-208: no longer offered at 0 units]
- (blind) a too-soon run's largest shortfall is stated on its first day: spec-bound -- Design Notes "Too-soon facts" and the wording ruled under U-201; only one-day runs in the data.
- (blind) `weeks.hide` reads "Hide supply against need", the web fixtures "... by week": ruled wording (U-201); the fixtures are screen examples, the screen serves the catalog's text.
- (blind) the Shape and CandidateKpiDeclaration doc comments describe week columns as plain keys: false -- both say the keys "a column ... names"; a `{key, fallback}` column names keys.
- (blind, auditor) the QA test in `test_reference_figures.py` is uncommitted: false as a defect -- QA and review stages do not commit; the lead commits it.
- (gap) the `QuietFixture.Quiet` lines in `ShortTodayListTest`/`ShortTodayPlanTest` are not red when removed: spec-bound task; cause found: `ShippingRuleCase.OnAfterAllTests` `ClearRaised` clears the issues of every compiled `CandidateKpiDeclaration` subclass, this kind's too.
- (auditor) `Shape.HeadingOf` re-implements `PackList.Heading`'s `{key, fallback}` read: low -- four overlapping lines in another consumer with a deliberately different scope (the item's kind); unifying means refactoring Epic 22's merged class; reopen_if a third `{key, fallback}` reader is added.
- (auditor) the fallback is not restricted to a `col.*` key: low, theoretical -- the kind always emits `col.*` (pinned by `_heading` tier 1 tests); reopen_if another kind emits week columns.
- (edge) negative cents format as "-2.50" for -150: low, theoretical -- every amount here is units x a price, never negative (items refuses a negative amount).
- (edge) two non-alternate BOM rows of one basket and part: low -- none in the data; the fix adds aggregation.
- (edge) a basket's units not built can exceed its own forecast: ruled basket rule (lead ruling, decide).
- (edge) a basket below half a unit shows 0 not built with revenue: low -- needs a shortfall under half a basket's quantity; the fix adds a branch.
- (edge) a uid equal to a structural segment (ISSUE, FACT) picks a structural key: theoretical -- every dataset uid is PARTnnn/PRODnnn/SUP-nnnn (as in short_today).
- (edge) the detail could pass 32,000 characters with many parts and a long horizon: theoretical -- 16 parts and 8 weeks at most in the supplied data (as the implement review found).
- (edge) two uids differing only by case collide in figure names: theoretical -- no such uids.

## Spec Change Log

- 2026-12-11 (implement review): the item with no part that has an order-by date (every short day of every short part too soon) is no candidate (the Design Notes had left it a $0.00 item with the as-of date as its deadline); `_worked` returns None, the deadline is the earliest order-by date.
- 2026-12-11 (lead, spec gate after plan-2): added the `Shape.WeeksOf` `{key, fallback}` column task (U-194 conditions are binding per the dispatch; the plan had left it as a known gap); the new public texts of Design Notes "Text" ruled veto (kept as planned).

- 2026-12-11 (lead, before plan-2): U-200 answered (Option A, $145,311.08); FigureGateTest.cls grant given; basket rule ruled (decide). Status blocked -> draft for the re-plan.
- 2026-12-11 (plan 1, history): plan 1 halted `blocked` on AC 2's money at risk ($145,315.20 stated, $145,311.08 measured); answered by U-200 above. Every other AC figure held at plan 1.
- 2026-12-11 (plan 2): the intent block's I/O matrix was rewritten (its first row held the plan-1 placeholder "BLOCKED"); Intent and Boundaries are unchanged. Tasks, Code Map, Design Notes ("The item", "Text", Decided in-stage) and Verification written.

## Review Triage Log

### 2026-12-11 - Review pass
- verdicts: 30 findings - high 0, medium 3, low 21, false 4, maybe-false 2
- findings:
  - `[medium]` `[patch]` (blind) a candidate is raised with $0.00 options and cautious recommended when every short part is too soon -- real; `_worked` now returns None when no part has an order-by date; test `test_parts_that_are_all_too_soon_for_any_order_give_no_candidate`, mutation red.
  - `[low]` `[patch]` (blind) `_baskets` takes an unused `orders`; `_segment` an unused `thing` -- dead parameters removed, tests updated.
  - `[low]` `[patch]` (blind) a count of one reads "1 Gingerbread Cookies short" -- `_part_words` gives the part's `.one` for one unit (fact.part and fact.too-soon); test and mutation added.
  - `[low]` `[reject]` (blind) the too-soon test reads only the first fact -- supplied data has one too-soon part; not worth a restructure, reopen_if a second part is too soon in a fixture.
  - `[false]` `[reject]` (blind) `note.same-price` states a dataset property -- the wording is the veto-window text kept as planned and measured true (Design Notes "Decided in-stage").
  - `[low]` `[reject]` (blind) private helpers of figures_2a and stop_buying are imported -- the Code Map names them as the sibling's borrowed helpers (short_today does the same).
  - `[low]` `[patch]` (blind) the Shape and items.headings mutations are missing from the record -- run and recorded above.
  - `[low]` `[reject]` (blind) a non-segment part uid gets a bare `col.*` heading -- the spec's fallback; the order of the columns is the clue; no such uid in any dataset.
  - `[low]` `[reject]` (blind) 2,643 trays x $54.99 does not equal $145,311.08 -- U-200 ruled the exact 2,642.5 trays; units are whole in text only.
  - `[low]` `[reject]` (blind) a pointless comprehension, an unused argument and a long doc-comment line -- cosmetic; the doc-comment edit is the granted one.
  - `[false]` `[reject]` (intent) items.py and Shape.cls are outside the Approach's file list -- the lead's U-194 task needs both and the spec lists them as extensions.
  - `[low]` `[patch]` (intent) matrix rows tested only indirectly (no lead time alone, no supplier alone) -- two tests added.
  - `[false]` `[reject]` (intent) no run evidence for the tier 2 classes -- they ran on stack s241 in this pass, all green (see the Auto Run Result).
  - `[low]` `[patch]` (gap) ACs without a recorded mutation -- one mutation per AC run and recorded above.
  - `[medium]` `[patch]` (gap) no test for a part with no order-by date -- grouped with the first row; the all-too-soon test covers it.
  - `[low]` `[reject]` (gap) the Dec 14 sum assertions are skipped when the engine file has no need figures -- the spec states those figures for Dec 11 only.
  - `[low]` `[reject]` (gap) the no-substitute test checks words only -- the options are built from fixed ids; reopen_if an option id is added.
  - `[low]` `[reject]` (gap) the catalog test's helpers repeat the rendering rule -- the rule itself is pinned by ShapeTest; reopen_if the rule changes.
  - `[low]` `[reject]` (gap) the Dec 14 money at risk is compared only with the expected file -- no AC number exists for it (spec Measured).
  - `[low]` `[patch]` (gap) no lead time and no supplier not separately pinned -- two tests added.
  - `[low]` `[reject]` (gap) a basket with no product name shows its uid in its row -- Design Notes decide "product name or uid" for the rows.
  - `[low]` `[patch]` (gap) `orders` of `_baskets` dead -- same fix as the blind finding.
  - `[maybe-false]` `[defer]` (edge) cautious can exceed full when the month-end shortfall is larger than the horizon's -- unreachable in the data; deferred, unverified medium.
  - `[maybe-false]` `[defer]` (edge) a short part with no unit price raises a bare KeyError -- deferred, unverified medium.
  - `[medium]` `[patch]` (edge) all-too-soon items give a $0.00 item -- same as the first row.
  - `[low]` `[reject]` (edge) a basket with zero ordered revenue wins the least-price choice -- a price of 0 is a price; no such basket in the data.
  - `[false]` `[reject]` (edge) a part in no bill row adds nothing to money at risk -- the Design Notes decide it ("a part with no priced basket adds nothing").
  - `[low]` `[patch]` (edge) plural at one unit -- same fix as the plural row.
  - `[low]` `[reject]` (edge) the stored detail could pass the length cap with many parts -- wontfix-theoretical: 16 parts at most, 8 weeks.
  - `[low]` `[reject]` (edge) `HeadingOf` is a copy of PackList's `Heading` and does not catch a render failure -- the missing-key path reads the same; week headings have no placeholders.

## Design Notes

**Governing ADs:** AD-1, AD-2, AD-3, AD-4, AD-6, AD-15, AD-22, AD-23, AD-27, AD-28. Conventions: "Items of step 2a" (U-194). No AC contradicts an AD: the week table is the existing `WeekTable` block (AD-28), so no contract or Shape change.

**Measured (plan stage).** Method: scratch scripts (`<tmp>/claude-501/s/654372888519/scratchpad/m/measure{1..4}.py` at plan 1, `.../m2/measure{5,6}.py` at plan 2) read the supplied dataset through `ocudocket_io.csv_files.read` from the host cache (`tests.dataset_cache`), as the tier 1 tests do, and called `supply.supply(T, as_of, "2027-01-31")`, `ordering.*`, `deliveries.*`, `stock.unit_prices`, `need.need`/`bill_of_materials`, `sales.sales_lines`/`ordered_revenue_by_basket` and `need._weeks`.

| Figure | Stated | Measured | Holds |
|---|---|---|---|
| Short parts, Dec 11 | Santas, Gingerbread | `short = [PART004, PART008]` | yes |
| Santas order-by / worked from / short | 12-14 / 12-22 / 10,570 | 12-14 / 12-22 (too soon 12-14) / exactly 10570 | yes |
| Gingerbread order-by / worked from / short | 12-27 / 01-04 / 4,660 | 12-27 / 01-04 / exactly 4660 | yes |
| Deadline | Dec 14 | earliest order-by 2026-12-14 | yes |
| Santas short on Mon Dec 14 | 212, one day | 211.963 (212) on 12-14, 0 on 12-15 (790 delivered) | yes |
| Full order | $55,322.50 = $34,352.50 + $20,970.00 | 10,570 x $3.25 + 4,660 x $4.50 | yes |
| Money at risk / trays | $145,311.08 (U-200) / 2,643 | PROD008 (tray) takes both parts (Santas $13.7475/unit vs $19.9967; Gingerbread $18.33 vs $39.99, $44.99); max(10,570/4, 4,660/3) = 2,642.5 trays x $54.99 = $145,311.075 -> $145,311.08; trays half up 2,643 | yes |
| Forecast vs open orders | 10,152 / 916 | `need.forecast.baskets` 10152, `need.open-orders.baskets` 916 | yes |
| Shortfall only against the forecast | (note) | with the open orders' need alone (`need.part_need` of `orders`, `supply.simulate`) no part is short, both dates | yes |
| Supplier | Ribbon & Box Packaging, 97.4% | SUP-0006, 262 of 269, 97.4 (next SUP-0001 94.4) | yes |
| Dec 14 order-by | 12-18, 12-29 | 12-18 (from 12-26), 12-29 (from 01-06); no too-soon day | yes |
| Dec 14 full order | $50,128.47 within $1 | 9,524 x $3.25 + 4,261 x $4.50 = $50,127.50 ($0.97 off) | yes |
| Cautious, Dec 11 ("about") | about 2,014, about $6,545 | Santas unmet at end of 12-31 = 2,013.707 -> 2,014, $6,545.50; Gingerbread 0 | yes, within 1 unit and $1 |
| Recommendation | full when cheaper than the revenue it protects | $55,322.50 < $145,311.08: full | yes |

Dec 14 (for `expected/`, no AC number): money at risk 2,381.07 trays -> $130,935.12, trays 2,381; cautious 968 Santas, $3,146.00, Gingerbread 0; full recommended. Weeks: Dec 11 gives 8 groups (12-11..12-13, then Mondays 12-14 to 01-25); Dec 14 gives 7. Cumulative-rounded need cells sum to 18,220 (Santas) and 11,243 (Gingerbread), equal to `need.<part>.units`.

**The item (decided in-stage, within the AC and the spine).**
- `_worked`: lead = `ordering.order_lead_time`, supplier = `ordering.supplier_choice(deliveries.on_time_share(...))`; either None -> no candidate. Short parts = `supply.supply(...)["short"]` (sorted uids). Per part: `order_by_date`; full quantity = `_units(short at horizon)`; cautious quantity = `_units(days[through].short)`, `through` = last day of the as-of month (the horizon if earlier); costs = quantity x `unit_prices[part]`, money half up. A part with no order-by date (every short day too soon) has no order quantity and no part fact. Deadline = earliest order-by date. No part with an order-by date (every short day of every short part too soon) -> no candidate (review pass).
- Too-soon facts: each run of consecutive `tooSoon` days of a part is one fact: `short` = the largest unmet need in the run (half up), `day` = its first day, `days` = its length, `closedBy` = the day after the run when that day has no short (note `note.cannot-order`), else no `closedBy` (note `note.cannot-order-open`). No deadline, option or label comes from it.
- Money at risk (lead basket rule): a basket's price = `ordered_revenue_by_basket[b]` / its ordered units; a part's shortfall falls on the non-alternate BOM basket with a price and the least price / BOM quantity (tie: smaller basket uid); a basket's not-built = the largest `short / quantity` of the parts falling on it, counted once; its revenue = not-built x price, half up to cents; money at risk = the sum of the basket revenues (so the rows add up exactly). A part with no priced basket adds nothing.
- Recommended: `full-order` when its cost < money at risk, else `cautious`.
- Options: `full-order` (1, amount full cost, params `cost`, `units`), `cautious` (2, label `cautious`, amount cautious cost, params `cost`, `units`, `through`), `order-nothing` (3, `leave-as-is`, amount None, params `notBuilt` number, `baskets` key, `lost` money). `units` = count of all ordered units (unit `order-short-parts.unit`). `baskets` = the basket's own `.one`/`.many` key when exactly one basket is not built, else `order-short-parts.basket.many`. No `effect` lines (Story 24.2 adds them with its result sentence). [AMENDED 2026-12-12, Story 32.2, U-208: the cautious option is left out when it would order 0 units or the full order's units]
- Facts, in order: one `fact.part` per part with an order (params `parts` own `.many` key, `short`, `cautious`, `through`, `horizon` numbers/dates, `orderBy`, `workedFrom`); the too-soon facts; `fact.need` (params `forecast`, `orders` counts of unit `basket`, `horizon`; notes `[note.forecast]`); `fact.supplier` (param `supplier` key `order-short-parts.<supplier uid lowercase>.name`, `onTime` a number, `delivered` a count of unit `delivery`, so it reads "on time for 262 of 269 deliveries"; `counts {onTime, delivered}` so the share shows as 97.4%; notes `[note.same-price]`).
- Rows: columns `col.basket`, `col.not-built`, `col.revenue`, main 2; total row `["", count(sum of row counts, basket), money(money at risk)]`; one row per basket, by basket uid: `[text(product name or uid), count(half-up not-built, basket), money(revenue)]`.
- Weeks: per short part, in uid order, three columns `<kind>.<part>.need|delivered|short` (a non-segment uid: `<kind>.col.need|delivered|short`); one week per `need.weeks(days)` group, `week` = its first day; need and delivered cells are cumulative-rounded (`_units(cumulative to the group's end)` less the previous), so each column sums to the part's rounded total; short = `_units(days[last].short)` (the unmet need carried at the week's end).
- Figures (the kind's file), each date: `order-short-parts.deadline`, `.money-at-risk`, `.recommended` (productNumber), `.full.cost`, `.full.units`, `.cautious.cost`, `.cautious.units`, `.cautious.through`, `.not-built`; per part `<part>.full`, `.full-cost`, `.cautious`, `.cautious-cost`, and for its first too-soon run `.too-soon.short`, `.too-soon.days`, `.too-soon.closed-by`; per basket `<basket>.not-built`, `.revenue`. A uid that makes no figure name gets none (item still served). Order-by dates, the lead time, the supplier, need and supply are not restated (the engine files own them).

**Text (public text not already in the UX or PRD: veto-window items, Decided in-stage).** Specified already: the title, "Order the full shortfall: {cost}", "See supply against need by week", the forecast and same-price note ideas, "Agree to order {cost}" (epic large-amount text). New wording:
- `issue.name` "Order short parts decision issues: one while parts will run short." (allow issue); `issue.counted` "Decision: parts will run short."; `issue.text` "Some parts will run short against need through the horizon. Ordering the full shortfall, ordering through the end of the month or ordering nothing decides how much forecast revenue is not built."
- `decision.title` "Order the parts that will run short"; `rows.label` "See the baskets not built", `rows.hide` "Hide the baskets"; `weeks.label` "See supply against need by week", `weeks.hide` "Hide supply against need".
- `fact.part` "{short} {parts} short by {horizon}, {cautious} of them by {through}. Order by {orderBy}, worked from the short day of {workedFrom}."; `fact.too-soon` "Short by {short} {parts} on {day}, for {days}."; `note.cannot-order` "Assumption: no order placed today can arrive by then, so ordering cannot help. The deliveries due on {closedBy} close it."; `note.cannot-order-open` "Assumption: no order placed today can arrive by then, so ordering cannot help."; `fact.need` "Baskets needed through {horizon}: {forecast} forecast and {orders} on open sales orders."; `note.forecast` "Assumption: the shortfall exists only against the demand forecast, {forecast} forecast against {orders} on open sales orders."; `fact.supplier` "Orders go to {supplier}, on time for {onTime} of {delivered}."; `note.same-price` "In the data every supplier supplies every part at the same price, so the order goes to the supplier most often on time, whatever it usually supplies."
- Options: `full-order` name "Order the full shortfall", short "Order the full shortfall: {cost}", record "Order the full shortfall: {units} for {cost}.", reason "The full order costs {cost}, less than the {atRisk} of forecast revenue it protects.", agree "Agree to order {cost}", progress "Creating the purchase orders…". `cautious` name "Order what is needed through {through}", short "Order what is needed through {through}: {cost}", record "Order {units} needed through {through} for {cost}.", reason "The full order costs {fullCost}, not less than the {atRisk} of forecast revenue it protects. Ordering through {through} costs {cost}.", agree "Agree to order {cost}", progress "Creating the purchase orders…". `order-nothing` name "Order nothing", record "Order nothing: {notBuilt} {baskets} not built, {lost} of forecast revenue.", agree "Approve", progress "Recording your choice…". Item params `atRisk`, `fullCost` serve the reasons.
- Columns `col.basket` "Basket", `col.not-built` "Not built", `col.revenue` "Forecast revenue", `col.need` "Units needed", `col.delivered` "Units delivered", `col.short` "Units short". Units: `unit` unit/units, `basket` basket/baskets, `day` day/days, `delivery` delivery/deliveries. `subject.fallback` "the supplier most often on time" (only supplier keys reach it).
- Words: each of the 16 parts holds `.one`, `.many` (the product name without its pack size, title case as the data and the AC write it: "Dark Chocolate Santa"/"Dark Chocolate Santas", "Gingerbread Cookie"/"Gingerbread Cookies"; a mass noun takes a container word, "Bag of Peppermint Bark"), `.need` "{many} needed", `.delivered` "{many} delivered", `.short` "{many} short" (written out, no placeholder); each of the 8 baskets `.one`/`.many` ("Office Party Sharing Tray"/"...Trays"); each of the 6 suppliers `.name` (the data's name, "Ribbon & Box Packaging").

**Decided in-stage (other).**
- Order quantities are the engine's shortfall rounded half up (the `figures_2a._units` convention): $50,127.50 on Dec 14, within the AC's dollar; rounding up would give $50,130.75 and fail it.
- Note for Story 24.2: on Dec 14 a half-up order of 9,524 Santas leaves 2/7 of a unit unmet at the horizon; 24.2's "no short day after the delivery date" check runs as of Dec 11, where the shortfall is whole, but its spec should state how it judges a fractional remainder.
- Week columns: RESOLVED at the lead's spec gate. U-194's conditions bind every new catalog key used as an item parameter (an unknown key falls back, never shown raw, with a test), so `WeeksOf` gains the `{key, fallback}` column read (Tasks, lead item); the kind sends each part column with its `col.*` fallback.
- The cautious option is offered only when it orders more than 0 units and fewer than the full order; otherwise "order nothing" carries the cautious label [AMENDED 2026-12-12, Story 32.2, U-208]; a part with no priced basket adds nothing to money at risk; no lead time or no supplier gives no candidate.
- The "only against the forecast" note is stated from the PRD and measured true for the supplied dataset (table above); the kind does not re-check it (that would be a new engine quantity, AD-4).
- `ShortTodayListTest`/`ShortTodayPlanTest` quiet the new kind: a step 3 recompute now raises `order-short-parts__all` too, which would leave an analysis waiting (DW-507/DW-510).

**Lead rulings (2026-12-11, before re-plan):**
- Held-file grant GIVEN (orchestrator ruling, decide): `src/OcuDocket/Test/Ops/FigureGateTest.cls` (held by Epic 27) may be edited ONLY to add `order-short-parts.json` to the pinned list of the date's expected files at its `AssertEquals`, and to update the doc comment's count and list. Plain union with Epic 27's `soft-goods.json` (whichever of 24 or 27 merges second keeps both). Listed under footprint extensions.
- Basket rule (lead ruling, decide): a part's shortfall falls on the basket with the least revenue per unit of that part (the tray for both parts); a basket short of several parts counts once. It reproduces the AC's 2,643 trays.
- **Owner answer U-200 (2026-12-11T22:39:00Z#616, applied by the lead): Option A.** Money at risk is $145,311.08 (2,642.5 trays x $54.99 on the engine's whole-unit Santas shortfall of 10,570; the study's 10,570.3 was a fraction of a unit). No tolerance (B), no rounding of trays (C). The lead already corrected every live copy with an AMENDED marker in commit 'fix(epic-24): U-200 ...': `epics.md` Story 24.1 AC 2 and AC 4 and Epic 26's five-decision AC, the PRD addendum (L31, L50, L211, L298), `expected/supplied/2026-12-11/step-2a-engine.json` `decision-order.order-short-parts.money-at-risk` = 145311.08, `web/tools/contract-examples.mjs` (the fixture rows) and `web/components/decision-list.spec.ts`. The decision order is unchanged. The dated UX mockups and `.working` history stay as they are. The kind serves $145,311.08 and its `expected/` file records it. The FigureGateTest.cls union grant is confirmed under U-177. (`epic-24-context.md` still reads $145,315.20; the epics file and this spec govern.)

**Footprint extensions:** `python/ocudocket/engine/need.py` (A-6 week helper) and `python/tests/test_engine_need.py`; `src/OcuDocket/Test/Ops/FigureGateTest.cls` (granted edit only); `python/tests/test_reference_figures.py` (watched owner); `src/OcuDocket/Test/Flow/ShortTodayListTest.cls`, `ShortTodayPlanTest.cls` (quiet the new kind), and any other step-3-on test class the shared-surface runs need quieted (report each).
Added at implementation (the lead's `Shape.WeeksOf` task needs them): `src/OcuDocket/Flow/Shape.cls` (`WeeksOf` through the new private `HeadingOf`), `python/ocudocket/items.py` (the `weeks` check accepts a `{key, fallback}` column, both keys of the kind, so the item can be stored; a plain key column is unchanged), `python/tests/test_items.py` (that check) and `src/OcuDocket/Test/Flow/ShapeTest.cls` (the tier 2 test of the Shape task). No other step-3-on class needed quieting: `SettledRecordTest`, `PackListEntryTest`, `PackListTest`, `CandidateKpiTest`, `KeyParamTest` and `ShapeTest` passed unchanged on the stack.

**Mutations run (Rule 19)**, each undone after: mutation: `_recommended` compares `>` instead of `<` -> `test_a_full_order_that_costs_at_least_the_money_at_risk_recommends_the_cautious_option` and `test_the_recommendation_is_the_full_order_only_when_it_costs_less_than_the_money_at_risk` red; mutation: the basket choice takes the largest revenue per unit -> `test_the_basket_a_shortfall_falls_on_is_the_one_with_the_least_revenue_per_unit_of_the_part` and the figures test red; mutation: `through` is the horizon -> `test_the_cautious_order_runs_through_the_end_of_the_as_of_month_or_the_horizon` and the figures test red; mutation: the too-soon run's `closedBy` dropped -> `test_the_too_soon_day_is_one_fact_with_its_note_and_no_deadline_or_option_of_its_own` red; mutation: week need cells rounded per week -> `test_the_week_need_cells_are_the_rounded_running_total_so_they_add_up` and `test_the_week_table_holds_each_short_parts_need_deliveries_and_shortfall_by_week` red; mutation: `fact.supplier` counts dropped -> `test_the_forecast_and_the_open_orders_and_the_supplier_are_the_engine_files` red. Review pass, each undone after (tree byte-identical, `git status --short` unchanged):
- mutation: `STEP = "2a"` -> `test_the_scan_lists_the_kind_at_step_3_only_and_the_candidate_comes_through_it` (Friday and Monday) red (AC 1).
- mutation: the `found["short"]` guard and the no-order guard both off -> `test_with_no_short_part_in_the_supply_there_is_no_candidate_and_no_figure` and `test_every_part_covered_gives_no_candidate_and_no_figure` red (AC 1).
- mutation: the forecast count read from the open orders -> `test_the_forecast_and_the_open_orders_and_the_supplier_are_the_engine_files` red (AC 2).
- mutation: the deadline the latest order-by date -> `test_the_short_parts_the_order_by_dates_and_the_deadline_are_the_engine_files` and `test_every_figure_of_the_kind_equals_the_expected_file` red (AC 2).
- mutation: the total row's money one cent over -> `test_the_rows_are_the_baskets_not_built_and_add_up_to_the_money_at_risk` red (AC 4).
- mutation: the full order rounded up -> `test_the_full_order_is_within_one_dollar_of_the_figure_the_criterion_gives` (Monday) red (AC 5).
- mutation: all-too-soon guard off -> `test_parts_that_are_all_too_soon_for_any_order_give_no_candidate` red; part words always plural -> `test_one_unit_uses_the_singular_words_of_the_part_and_other_counts_the_plural` red.
- mutation: `items.headings` does not check the fallback -> `test_a_week_column_is_a_key_or_a_key_with_a_fallback_both_of_the_kind` (test_items) red.
- mutation (stack): the `HeadingOf` fallback branch removed from `Shape.cls` -> `ShapeTest.TestAWeekColumnIsAKeyOrAKeyWithAFallbackAndNeverARawKey` red (three asserts).
- mutation (stack): `order-short-parts.json` moved aside in the install's expected/ folder -> `FigureGateTest.TestThePackageHoldsNoExpectedFileButTheEngineFiles` red (AC 6).
- mutation (stack, NOT red): the `QuietFixture.Quiet` of the new kind removed from `ShortTodayListTest` and, separately, from `ShortTodayPlanTest`: both classes still pass and the uncompleted-analysis count stays 0, and the Analysis table holds no row after either run. The quiet lines are kept as the spec's task asks (they keep the kind's record from being raised in those tests); no analysis was measured to be left waiting without them (inference: the recompute of those classes does not start the kind's analysis).
- AC 6 catalog title and short form: pinned by `test_order_short_parts_catalog.py`, a read of the catalog class's text against the expected cost; no separate mutation was run.

**QA stage (Rule 19), mutations added to fill the gaps; each undone after, tree checked with `git status --short`:**
- mutation: `need.weeks` cuts weeks on Sunday instead of Monday -> `WeeksTest` (two tests), three `BasketNeedTest` tests and `SuppliedDatasetTest` red (the week helper task).
- mutation: the catalog's `decision.title` reworded in `OcuDocket.Text.OrderShortParts` -> `test_the_title_and_the_recommended_short_form_are_the_quoted_words` red (AC 6, catalog title); on the stack the same change turns `OrderShortPartsListTest.TestTheRealRecomputeWritesTheDecisionAndItIsServedWithItsCatalogWordsAndWeekTable` red (title, list title, issue title).
- mutation: `OrderShortPartsKpi` `KindId` misspelled -> `ci/steps.py check` plug-in pairing FAIL (AC 6, the declaration class).
- mutation: the order-nothing tray count floored (`int` for `_units`) -> `test_the_options_are_full_cautious_and_leave_as_is_with_the_costs_of_the_file`, `test_the_rows_are_the_baskets_not_built_and_add_up_to_the_money_at_risk` and `test_every_figure_of_the_kind_equals_the_expected_file` red (AC 3, 2,643 trays).
- mutation: `figures()` drops `cautious.cost` -> `test_every_figure_of_the_kind_equals_the_expected_file` (both dates) red (the `expected/` files).
- mutation: `fact.supplier`'s `note.same-price` dropped -> `test_the_forecast_and_the_open_orders_and_the_supplier_are_the_engine_files` (both dates) and the catalog's exact-keys test red (AC 2, supplier and same-price note).
- mutation: `_segment` accepts every uid as a key segment (raw uid in a key) -> `test_a_uid_that_is_no_key_segment_gets_the_fallback_keys_and_never_a_raw_uid` (both dates), `test_one_unit_uses_the_singular_words...` and the catalog's `test_an_unknown_part_basket_or_supplier_renders_the_fallback_words` red (matrix row "Unknown words").
- mutation: `ORDER_SHORT_PARTS` removed from the watched owners of `test_reference_figures.py` -> was NOT red; QA added `test_the_scan_watches_the_order_short_parts_figures_of_step_3` (QA), red under that mutation.
- mutation (stack): kind `STEP = "2a"` -> `OrderShortPartsListTest.TestWithStep3OffNoRecordOfTheKindIsWritten` red (AC 1, step 3 only).
- mutation (stack): `need.weeks` cuts on Sunday -> `OrderShortPartsListTest.TestTheRealRecomputeWritesTheDecisionAndItIsServedWithItsCatalogWordsAndWeekTable` red (eight weeks; also the cautious amount) (AC 4, the served week table).
- The `QuietFixture.Quiet` lines of the new kind in `ShortTodayListTest` and `ShortTodayPlanTest` are a hermeticity guard, not an AC; the implement stage found removing them is not red and QA did not chase it.
- QA stack run (`q241`, final tree, one class per call, open-analysis count 0 before and after each, every total equals its Test methods, 0 failed): `OrderShortPartsListTest` 2, `FigureGateTest` 3, `ShapeTest` 33, `ShortTodayListTest` 3, `ShortTodayPlanTest` 8, `SettledRecordTest` 2, `PackListEntryTest` 1, `PackListTest` 8, `CandidateKpiTest` 4, `KeyParamTest` 4. Stack torn down; `docker compose ls -a | grep ocd-epic-24` empty.
- Test file added to (QA): `python/tests/test_reference_figures.py` (`test_the_scan_watches_the_order_short_parts_figures_of_step_3`).

**Integration ACs:** consumer `OcuDocket.Flow.Shape`, through the decisions route, reads the kind's item and serves the title, the recommended short form, the money at risk and the week table (`OrderShortPartsListTest` (a), a real recompute on a stack).
**Consumed-by:** Story 24.2 (`plan`, purchase orders, the cautious result, effect lines, `.option.<id>.result` keys). Epic 26 (the five-decision check; the chase job's short-part names).
**Consumes:** the Epic 22 engine (`supply`, `ordering`, `deliveries`, `figures_3`'s file), Epic 9's `need`/`items`/`Shape`, Epic 23's kind pattern.

## Verification

All commands run from the working directory, each in one foreground call with `timeout: 600000`; `TMPDIR` and `OCD_STACK_ROOT` set to the session scratchpad. Verification arrangement (b).

**Commands:**
- (loop) `cd python && python3.12 -B -m unittest tests.test_order_short_parts tests.test_order_short_parts_catalog tests.test_engine_need tests.test_reference_figures tests.test_plugins tests.test_items tests.test_short_today` -- expected: OK.
- (once) `bash ci/tests/python-unit.test.sh > "$TMPDIR/pyunit.log" 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' "$TMPDIR/pyunit.log"` -- expected: rc=0, no FAIL or ERROR line (a DW-578 flake is noted, not fixed).
- (once) `bash ci/static-checks.sh` -- expected: rc 0, including `ci/catalogs.py`, `ci/layers.py` (AD-1 engine scan), `ci/steps.py` (pairing), `ci/clock.py` and `ci/signature.py` (no seam changes).
- (once) `git diff --stat -- contract src/OcuDocket/Api web release/steps` -- expected: empty. `git diff --stat -- python/ocudocket/engine` -- expected: `need.py` only.
- (once) ONE throwaway stack, started only after `docker compose ls -a | grep ocd-epic-24` shows nothing: `bash ci/stack.sh up --name s241` (`OCD_STACK_CAP=8` on that call only if it refuses at the cap). One class per call, in an `SC` session with `^UnitTestRoot = "/tmp/ocd-unit"` set and `/tmp/ocd-unit/OcuDocket/Test` created first (as `ci/tier.sh` does), `%UnitTest.Manager.DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete")`, reading `SELECT COUNT(*) FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0` before and after each: first `OcuDocket.Test.Flow.OrderShortPartsListTest` alone (E16 B-1), then `OcuDocket.Test.Ops.FigureGateTest` (F-15), `OcuDocket.Test.Flow.ShortTodayListTest`, `OcuDocket.Test.Flow.ShortTodayPlanTest`, `OcuDocket.Test.Api.SettledRecordTest`, `OcuDocket.Test.Flow.PackListEntryTest`, `OcuDocket.Test.Text.PackListTest`, `OcuDocket.Test.Flow.CandidateKpiTest`, `OcuDocket.Test.Flow.ShapeTest`, `OcuDocket.Test.Flow.KeyParamTest`, and last the tier 3 class `OcuDocket.Test.Tier3.Flow.CandidateReconcileTest` after a 90 s settle (E23 A-6: tier 2 and tier 3 split). Expected: each total equals its Test methods, 0 failed, the count not grown. Then `bash ci/stack.sh down --name s241`.
- (once) after the stack is down, one per call: `bash ci/tier3/short-today.test.sh`, `bash ci/tier3/settled-reset.test.sh`, `bash ci/tier3/approve.test.sh`, `bash ci/tier3/confirm.test.sh` (each starts and removes its own stack; nothing else up) -- expected: rc 0. Finally `docker compose ls -a | grep ocd-epic-24` shows nothing.

**Shared surfaces:** the kinds scan and kind/KPI pairing (`plugins.py`, `test_plugins.py`, `ci/steps.py`); the step 3 candidate set (every step-3-on tier 2 class: `ShortTodayListTest`, `ShortTodayPlanTest`, `SettledRecordTest`, `PackListEntryTest`, `PackListTest`; `ci/tier3/short-today.test.sh`; `CandidateReconcileTest`, `CandidateKpiTest` and the other `CandidateKpiFixture` classes run at steps `0 1 2a`, unaffected by a step 3 kind, checked by the two named); `ci/tier3/{approve,confirm,settled-reset}.test.sh` (steps `0 1 2a`); the catalog lint (`ci/catalogs.py`); the expected files pinned by `FigureGateTest` (granted edit) and the reference-figure harness's watched owners (`test_reference_figures.py`); the engine's `need.py` (`test_engine_need.py`, the AD-1 scan `ci/layers.py`/`ci/clock.py`, `ci/signature.py`/`ci/seams.txt` `step-2a-items` pins `need.py`'s eight public names, unchanged; `weeks` is added, not pinned). Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19), one per AC, written by the implement stage as `mutation: <change> -> <test red>`:** `_recommended` comparison flipped; the basket choice taking the largest revenue per unit; `through` set to the horizon; the too-soon run's `closedBy` dropped; the week need cells rounded per week (not cumulative); `order-short-parts.json` moved aside on the stack (FigureGateTest); `fact.supplier` counts dropped; `QuietFixture.Quiet` of the new kind removed from `ShortTodayListTest` (count grows).

**Code review 1 (Rule 19)**, each applied to the reviewed tree, observed red, then undone by copy (`git status --short` and `git diff --stat` identical before and after):
- mutation: the cautious cap removed (`cautious = _units(days[through].short)`) -> `EdgeTest.test_the_cautious_order_of_a_part_is_never_more_than_its_full_order` red (DW-609).
- mutation: each week's short cell set to the part's horizon shortfall -> `FridayTest.test_the_week_table_holds_each_short_parts_need_deliveries_and_shortfall_by_week` red (AC 4, week by week).
- mutation: `supply.supply` called without the context's minimum days -> `EdgeTest.test_the_minimum_days_of_the_settings_reach_the_supply_the_orders_are_worked_from` red.
- mutation: the too-soon run days taken into the deadline -> `EdgeTest.test_a_too_soon_day_before_every_order_by_date_does_not_set_the_deadline` red (the older deadline test stayed green: matrix row "Too-soon short day").
- mutation: a basket with no ordered revenue kept in the prices; separately, the uid tie-break dropped -> `EdgeTest.test_a_basket_with_no_ordered_revenue_takes_no_shortfall_and_a_tie_goes_to_the_smaller_basket_uid` red (each).
- mutation: several baskets always `basket.many` -> `EdgeTest.test_several_baskets_not_built_that_add_up_to_one_take_the_singular_word` red.
- mutation: the supplier fact's `onTime` read from the delivered count -> catalog `test_the_facts_and_notes_state_the_figures_of_the_files` red (its figures now read from the step 1 and step 3 engine files and the kind's file).
- mutation (stack c241): `order-short-parts.sup-0006.name` reworded in a copy of `OcuDocket.Text.OrderShortParts` loaded into the stack -> `OrderShortPartsListTest.TestTheRealRecomputeWritesTheDecisionAndItIsServedWithItsCatalogWordsAndWeekTable` red ("the supplier fact names the supplier"); the original class loaded back; the stack then removed (AC 2, served facts).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The `order-short-parts` kind (step 3): one candidate `order-short-parts__all` with the full, cautious and leave-as-is options, the part, too-soon, need and supplier facts, the baskets-not-built rows and the week table, every shared quantity read from the engine. `need.weeks` is the one public week helper. Dec 11: money at risk $145,311.08 (U-200), full $55,322.50, cautious 2,014 Santas $6,545.50, order nothing 2,643 trays, deadline 12-14. Dec 14: order-by 12-18 and 12-29, full $50,127.50. [AMENDED 2026-12-12, Story 32.2, U-208: the cautious option is left out when it would order 0 units or the full order's units]

**Files.** New: `python/ocudocket/kinds/order_short_parts.py` (kind), `src/OcuDocket/Text/OrderShortParts.cls` (catalog), `src/OcuDocket/Ops/OrderShortPartsKpi.cls` (KPI declaration), `expected/supplied/{2026-12-11,2026-12-14}/order-short-parts.json`, `python/tests/test_order_short_parts.py`, `python/tests/test_order_short_parts_catalog.py`, `src/OcuDocket/Test/Flow/OrderShortPartsListTest.cls`. Changed: `python/ocudocket/engine/need.py` (public `weeks`), `python/tests/test_engine_need.py`, `python/tests/test_reference_figures.py` (watched owner), `src/OcuDocket/Test/Ops/FigureGateTest.cls` (the granted edit only), `src/OcuDocket/Test/Flow/ShortTodayListTest.cls` and `ShortTodayPlanTest.cls` (quiet the kind), `src/OcuDocket/Flow/Shape.cls` (`WeeksOf` through `HeadingOf`), `python/ocudocket/items.py` and `python/tests/test_items.py` (the `weeks` check takes `{key, fallback}`), `src/OcuDocket/Test/Flow/ShapeTest.cls` (the Shape task's test). Nothing under `contract/`, `OcuDocket.Api`, `web/` or `release/steps`; the engine diff is `need.py` only.

**Review.** 30 findings: patches 3 entries (all-too-soon item is no candidate; singular words at one unit; dead parameters, missing tests and mutation records), deferred 2 (unverified), rejected 25 with the reasons in the Review Triage Log. Follow-up review recommended: false (one medium entry patched, no high).

**Verification (after the last patch).** Loop unit run (285+ tests) OK; `bash ci/tests/python-unit.test.sh` rc 0 (1486 tests, no FAIL/ERROR); `bash ci/static-checks.sh` rc 0; `git diff --stat` empty for `contract src/OcuDocket/Api web release/steps`, `need.py` only for the engine. Tier 2 on stack s241, one class per call, open-analysis count 0 before and after each, 0 failed: `OrderShortPartsListTest` 2 (run alone first), `FigureGateTest` 3, `ShapeTest` 33, `ShortTodayListTest` 3, `ShortTodayPlanTest` 8, `SettledRecordTest` 2, `PackListEntryTest` 1, `PackListTest` 8, `CandidateKpiTest` 4, `KeyParamTest` 4; tier 3 `CandidateReconcileTest` 19 methods, 0 failed. Tier 3 scripts: `approve`, `confirm` and `settled-reset` (on a stack with `OCD_TIER_STACK`, `OCD_TIER_URL`, `OCD_TIER_ROOT` set; they do not start their own) rc 0, 0 fails; `short-today` (its own stack, nothing else up) rc 0, 0 fails. Stacks removed; `docker compose ls -a | grep ocd-epic-24` empty. Mutations: recorded in the Design Notes.

**Residual risks.** The `QuietFixture.Quiet` mutation of the new kind is not red in `ShortTodayListTest` or `ShortTodayPlanTest` (recorded above); the lines stay as the spec asks. Two deferred items concern datasets the supplied data does not exercise. Release-readiness items met: none.
