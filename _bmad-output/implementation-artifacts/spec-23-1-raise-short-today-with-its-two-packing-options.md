---
title: 'Story 23.1: Raise "short today" with its two packing options'
type: 'feature'
created: '2026-12-11'
status: 'done'
baseline_revision: 'ea75081d8aa5f3e671ad34b2eec812e5ec5d7ff0'
baseline_commit: 'ea75081d8aa5f3e671ad34b2eec812e5ec5d7ff0'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-1 L106-115, AD-2 L117-136, AD-3 L138-147, AD-4 L149-160, AD-6 L173-183, AD-15 L323-335, AD-22 L426-444, AD-23 L446-457, AD-27 L492-506, AD-28 L508-517; Conventions rows "Items of step 2a", "Catalogs", "Expected answers", "Step switch", "Declarations" only)'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** Step 3 has its engine functions, pack-list block and key cell (Epic 22), but no decision raises them. When a part is short today, Sam sees nothing that tells them how to share it among the sales order lines already due.

**Approach:** Add the kind files only (AD-2, AD-28): the module `python/ocudocket/kinds/short_today.py` (`KIND = "short-today"`, `STEP = "3"`, `detect`, `figures`; `plan` is Story 23.2's), the catalog class `OcuDocket.Text.ShortToday`, the KPI declaration `OcuDocket.Ops.ShortTodayKpi`, `expected/supplied/<date>/short-today.json` for December 11 and 14, and tier 1 and tier 2 tests. Every shared quantity comes from `python/ocudocket/engine/`. The two packs (by revenue per unit, and oldest first) are the kind's own rule.

## Boundaries & Constraints

**Always:**
- One candidate per part short today (`today.parts_short_today`), subject the part uid, so the uid is `short-today__<part uid>`. `[]` when no part is short.
- Stock, shippable stock, the due lines, the units each line needs, the requested ship dates, the shipments on the way, the overdue rule, the estimated arrival and money come from the engine: `today.parts_short_today`, `stock.inventory_lots`/`stock_on_hand`/`unit_prices`, `sales.sales_orders`, `deliveries.supply_shipments`/`on_the_way`/`longest_delivery_days`/`is_overdue`/`estimated_arrival`.
- The pack, for each option: walk the lines that need the part in the option's order; a line ships whole when its units fit in what is left, otherwise it waits, and the walk goes on (first fit). A due line that does not need the part always ships. Revenue per unit is the line's value over the units of the part it needs (exact Decimal).
  - By revenue: revenue per unit, highest first; then the older requested ship date; then the sales order uid; then the line uid.
  - Oldest first: the older requested ship date first; then the sales order uid; then the line uid (Design Notes, Decided 1). A due order with no requested ship date sorts as the as-of date, where the engine places it.
- Options `by-revenue` (productNumber 1) and `oldest-first` (productNumber 2, label `leave-as-is`). `recommended` goes to `by-revenue` when its shipped revenue is greater than oldest first's, otherwise to `oldest-first`. Both have `amount: None`.
- The deadline is the as-of date. The money at risk is the value of the lines that wait under `oldest-first`.
- Rows: the shipments on the way that carry the part, the total row first, its main cell the count of the part's units on them (a count main number). The columns are supplier, ship date, units and estimated arrival. An overdue shipment's arrival cell is the key cell `items.keyed("short-today.row.overdue")` (DW-569). Facts: stock and need, the shipments on the way, and "ordering more cannot help today".
- Every sentence comes from `OcuDocket.Text.ShortToday` (AD-15). Money is a two-place decimal string at every boundary. Constant SQL (U-130) in any new ObjectScript. US spellings.

- **R-1 ruled (orchestrator, veto U-194, owner KEEP at 2026-12-11T10:23:24Z#598): option (a), per-part whole-title variant.** A stored item parameter may also be a catalog key of the item's OWN kind, as a row cell already may (`items.py` `_Check.parameters` accepts `key`; `Shape.cls` `Lay`/`TextOfValue` render it through the kind's catalog); U-81's no-free-text rule stands. The short-today catalog holds, for EVERY part of the supplied dataset, a whole title key `short-today.<part>.title` ("Candy canes are short today") and the unit words the short form, option names and reason need (`.one`/`.many` or equivalent), plus ONE generic fallback key of the kind for a part with no catalog words, worded plainly in Sam's voice (new public text, covered by the veto). Spine Conventions row "Items of step 2a" amended [AMENDED 2026-12-11, Story 23.1, orchestrator ruling (veto U-194)].
- **U-194 owner conditions (acceptance, binding):** (1) a stored key is checked against the catalog of the item's OWN kind when it is read (Shape and `items.py`); an unknown or wrong-kind key falls back to the generic key and never shows the raw key; a test pins this, with its `mutation:` line. (2) A test covers EVERY part in the supplied dataset and asserts, per part, whether it uses its own title key or the fallback, so a missing key cannot pass unnoticed. (3) The generic fallback text follows the public-text rules (plain US English, Sam's voice) and passes the same catalog checks (`ci/catalogs.py`) as the other keys.
- **Held-file grant (orchestrator, decide):** edit `src/OcuDocket/Test/Ops/FigureGateTest.cls` exactly: add `short-today.json` between `shipping-rule.json` and `step-1-engine.json` in the `AssertEquals` list and change "ten" to "eleven" in the doc comment. Epic 27's `soft-goods.json` is a plain union by whichever epic merges second (U-177). Footprint extension.

**Never:**
- No engine function and no edit under `python/ocudocket/engine/` (AD-4). If a quantity is missing there, stop: `intent gap: engine function missing`.
- Nothing in `contract/`, `OcuDocket.Api` or `web/` (AD-28). No `plan`, no `.result` key, no README file: those are Story 23.2's.
- Do not edit a held file (`held-18-27.txt`), except the granted FigureGateTest.cls edit above.
- Do not change an AC figure or any data to fit a measurement.
- No figure name in `short-today.json` that the step 3 engine file already owns (`short-today.lines`, `short-today.parts`, `short-today.<part>.shippable|needed`): one owner per figure (AD-4).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Friday | supplied, as of 2026-12-11 | One candidate `short-today__PART001`: 70 on hand, 70 shippable, 86 needed, 139 lines due; by-revenue 131 ship ($6,733.69) and 8 wait ($279.92); oldest-first 129 ship ($6,513.71) and 10 wait on 9 orders ($499.90); by-revenue recommended, $219.98 more; deadline 2026-12-11; money at risk 499.90; rows of 10 shipments with 2,448 units, 1 overdue (440) with the key cell | No error |
| Monday | supplied, as of 2026-12-14 | 133 needed, 202 lines; by-revenue 170 ship ($8,898.30) and 32 wait ($1,119.68); oldest-first 166 ship ($8,228.34) and 36 wait on 29 orders ($1,789.64); $669.96 more | No error |
| No part short | tables changed so shippable >= needed for every part | `detect` returns `[]`; `figures` returns `{}` | No error |
| Two parts short | tables changed so a second part is short | Two candidates, sorted by part uid, each with its own uid | No error |
| Same revenue per unit | two lines, same revenue per unit, different requested dates, only one fits | The older requested date ships | No error |
| Same requested date | two lines, same date, only one fits | The lower sales order uid (then line uid) ships under oldest first | No error |
| A line too big | a line whose units exceed what is left, a later smaller line fits | The big line waits, the later line ships | No error |
| Equal revenue | both packs ship the same revenue | `oldest-first` carries `recommended` and `leave-as-is` | No error |
| DW-420 | `short-today__PART001` settled; a second part made short | A new uid `short-today__<second part>` is written open, listed, with its own issue; PART001 stays settled with its issue | No error |
| Step 3 off | steps `0 1 2a` | the scan does not list the kind; no record is written | No error |

</intent-contract>

## Code Map

- `python/ocudocket/engine/today.py:24` `parts_short_today(tables, as_of)` -- `{asOf, lines, parts:[{part, shippable, needed, lines:[{line, units}]}]}`; `lines` are the due lines `{uid, order, basket, quantity, value}`. The kind's one source of "short today", due lines and units.
- `python/ocudocket/engine/sales.py:52` `sales_orders` -- each order's requested ship date (`requested`, may be None).
- `python/ocudocket/engine/stock.py:56,91,205,221` -- `inventory_lots`, `unit_prices`, `stock_on_hand`, `shippable_stock`.
- `python/ocudocket/engine/deliveries.py:43,164,172,181,200` -- `supply_shipments`, `longest_delivery_days`, `on_the_way`, `is_overdue`, `estimated_arrival` (None when overdue).
- `python/ocudocket/engine/need.py` `bill_of_materials` -- its non-alternate `part` values are "every part of the supplied dataset": PART001 to PART016 (16, measured).
- `python/ocudocket/kinds/stop_buying.py` -- the sibling to model on (Rule 2): `_worked`/`_figures`/`_rows`/`_options`/`detect`/`figures`, `_names` (L95), `_money`, `_whole`.
- `python/ocudocket/items.py` -- docstring L38-48 (what a stored part may hold); `keyed` L170 (three segments); `_Check.key` L220 (own-kind prefix); `_Check.typed` L253 (the `key` branch already checks prefix and segments); `_Check.parameters` L285 (accepts `money number count date at` today).
- `python/ocudocket/plugins.py:54-123,137-162` -- the scan (`STEP` read by `ast`, step-gated), `_check` (KIND = module name with hyphens), `figures` values int or str.
- `python/ocudocket/candidates.py:66-97` `match` -- settled rows get nothing; a returned uid with no row is created open (DW-420 tier 1).
- `src/OcuDocket/Flow/Shape.cls` -- `ParamsOf` L843 and `Lay` L851 (no kind today; 11 callers: L385, 407, 432, 477, 486, 544, 547, 567, 602, 676, 701, every one with the kind in scope); `TextOfValue` L828; `Say` L797 (refuses another kind's key); `RowsOf` L497 (DW-569's key cell); `RecordTexts` L538 (the issue title for the product, cut to 128); `CountText` L835.
- `src/OcuDocket/Text/Renderer.cls` -- `Has(key)` L53 (never throws); `Render` refuses an unknown key ("no entry").
- `src/OcuDocket/Text/StopBuying.cls` -- catalog pattern (`Prefix`, `Step`, `XData Entries`, `issue.*`, `decision.title`, `rows.*`, `fact.*`, `option.<id>.{name,agree,progress,record,short,reason}`, `col.*`, `<unit>.one|many`, `unit.one|many` = "unit"/"units", `…` escape, ASCII).
- `src/OcuDocket/Ops/StopBuyingKpi.cls` -- KPI declaration pattern; `ci/steps.py:15-19,183-207` needs exactly one per kind.
- `src/OcuDocket/Test/Flow/KeyCellTest.cls` -- the model for the key parameter test: a `zz-test-*` catalog made by `OcuDocket.Test.Core.ClassFixture` per test, a real other-kind key `common.error.not-open`.
- `python/tests/test_items.py:461,498` -- parameter and `keyed` cases.
- `python/tests/test_stop_buying.py`, `test_stop_buying_catalog.py` -- tier 1 patterns (`tests.dataset_cache`, `expected.read`, `changed(table, change)`, `ci/catalogs.py dump`, `keys_of`, `shown`/`rendered`, field sizes).
- `src/OcuDocket/Test/Api/ShippingRuleCase.cls` (`Parameter Steps` L29, `QuietStopBuying` L33, `ClearRaised` L187, `Raise` L270) and `src/OcuDocket/Test/Flow/StopBuyingListTest.cls` -- the tier 2 model. `OcuDocket.Ops.Installer.RunDeclarations()` (L234) after the steps hold `3`, or no ShortTodayKpi exists. `CandidateWriter.RecordSettled` (L264) settles a record.
- `src/OcuDocket/Test/Ops/FigureGateTest.cls:26-35,50` -- the pinned expected-file list and its doc comment (granted edit).
- `python/tests/test_reference_figures.py:235` -- the watched owners `[OWNER, figures_2a.OWNER, figures_3.OWNER, STOP_BUYING]`.
- `expected/supplied/<date>/step-3-engine.json` -- 139/86/70 (December 11) and 202/133/70 (December 14), the engine's. `step-2a-engine.json` gives `decision-order.short-today.deadline` 2026-12-11 and `.money-at-risk` 499.90.

## Tasks & Acceptance

- [x] [Smoke] `src/OcuDocket/Test/Flow/ShortTodayListTest.cls` leaves the analyses of the `shipping-rule__all` issues its recomputes raise uncompleted: the lead's full `ci/tier.sh 2` failed its per-class unfinished-analysis check ("left 2 uncompleted analyses (0 before it, 2 after it): ... CandidateUid shipping-rule__all") after a 90 s settle. Fix it the way `StopBuyingListTest.Raise` does: list every other kind's record the class's recomputes write (`ListNow` of `shipping-rule__all`, and `stop-buying__all` if it is written), or otherwise leave no analysis waiting when the class ends, without weakening any assertion. Verify on ONE throwaway stack: run the class (full name, `^UnitTestRoot` set), wait up to 90 s, and read `SELECT COUNT(*) AS n FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0` (constant SQL) before and after the class: after must not exceed before. Record a `mutation:` line (drop the listing → the count stays above before).
  - Resolved (rework 1, 2026-12-11): listing the other kind's record does not help here, because `Pass` reconciles through the gate and the product raises an issue for every real decision it sees; `IssueKpiFixture.ClearIssues` closes only an issue that waits on its workflow task, so an issue deleted before its analysis waits leaves that analysis uncompleted (measured on stack `s231`: 2 `shipping-rule__all` analyses after the class; after quieting the shipping rule only `short-today__PART001` ones, from tests that deleted the issue too early). Fix, all in `ShortTodayListTest`: each test keeps the shipping rule decision quiet (`QuietFixture.Quiet`, as `ShortTodayPlanTest` and `StopBuyingPlanTest` do), `Pass` waits until the issue waits on its workflow task (`AwaitTask`), and the second test closes the first (settled) issue with `Issues.CloseOne` (`CloseWaiting`) before it goes on. Measured on one throwaway stack: count 0 before, 0 right after the class and 0 after 95 s (the three tests, 3 of 3 passed).

**Execution:**
- [ ] `python/ocudocket/items.py` -- `_Check.parameters` accepts `key` too (`typed(..., ("money", "number", "count", "date", "at", "key"))`, so a key of another kind or not of three segments is refused). Rewrite the docstring sentences at L38-48 to say a stored parameter may also be a key of the item's own kind (never a text), as the amended Conventions row does.
- [ ] `python/tests/test_items.py` -- a key parameter of the own kind is stored as given; one of another kind, one of two segments and a `text` parameter are refused.
- [ ] `src/OcuDocket/Flow/Shape.cls` -- give `ParamsOf` and `Lay` the kind as their first argument and pass it at every caller. Add a private `KeyText(kind, key)`, used by `Lay` for a `{"key": K}` value:
  - K starts with `<kind>.` and `Renderer.Has(K)`: render K.
  - Otherwise, when K ends in `.one` or `.many` and the catalog holds `<kind>.unit.one|many`, render that.
  - Otherwise render `<kind>.subject.fallback` when the catalog holds it.
  - Otherwise throw a fault naming the kind. The raw key never becomes served text.
  - Doc comments state this contract (Rule 14).
- [ ] `src/OcuDocket/Test/Flow/KeyParamTest.cls` -- new tier 2 class, modeled on `KeyCellTest`. A `zz-test-keyparam` catalog (step 0) holds `decision.title` "{title}", `thing.title`, `thing.one`/`.many`, `unit.one`/`.many`, `subject.fallback`, and one option's `name` "Sell by the {part}" and `record`. Each case serves `Shape.RecordTexts` of a row with that detail and asserts the title and the option name:
  - an own known key gives its text;
  - an unknown own-kind key gives the fallback, or the unit word for `.one`/`.many`;
  - `common.error.not-open` (another kind's real key) gives the fallback;
  - with no fallback key in the catalog, the item is refused.
  - No served text contains the raw key (U-194 condition 1).
- [ ] `python/ocudocket/kinds/short_today.py` -- new. A module doc in the sibling's style. `detect(tables, context, readings)` and `figures(tables, context)`, with a private `_pack(lines, units, stock, key)` (first fit; gives ship and wait) and `_worked(tables, context)`. Params, facts, rows and options as the Boundaries say.
  - The part's words reach a sentence only through three key parameters: `title` = `short-today.<part>.title`, `part` = `short-today.<part>.one` ("candy cane"), `parts` = `short-today.<part>.many`. `<part>` is the part uid in lowercase. If that is not a key segment, the kind passes `short-today.subject.fallback` and `short-today.unit.one`/`.many` instead.
  - A count of the part's units uses the unit `short-today.unit`, or is a `number`. No per-part count unit is used.
  - Supplier names come from `stop_buying._names` (import it).
- [ ] `src/OcuDocket/Text/ShortToday.cls` -- new catalog, `Prefix = "short-today"`, `Step = "3"`. It holds:
  - every key the Friday item names: `issue.name`, `issue.counted`, `issue.text` (these three name no part), `decision.title` = "{title}", `rows.label`/`rows.hide`, `fact.stock`, `fact.on-the-way`, `fact.cannot-order`, `option.<id>.{name,agree,progress,record,short,reason}` for both options, `col.supplier`, `col.shipped`, `col.units`, `col.arrival`, `row.overdue` ("Longer than any delivery on record"), and the units `line`, `shipment`, `order`, `unit`;
  - for each of the 16 parts, `<part>.title`, `<part>.one` and `<part>.many`, in plain US English from the product name without its pack size: "Candy canes are short today" / "candy cane" / "candy canes"; a mass noun takes "is" and a container word ("Peppermint bark is short today" / "bag of peppermint bark"); [AMENDED 2026-12-12, Story 32.3, U-208: the part's dataset name, "per unit of Candy Canes (12 ct)"]
  - `subject.fallback`, the title of a part with no words, in Sam's voice (for example "A part is short today").
  - With these, the by-revenue short form renders "Pack first the orders that earn the most per candy cane: 131 lines ship, 8 wait", and the reason holds "$219.98 more revenue". [AMENDED 2026-12-12, Story 32.3, U-208: the part's dataset name, "per unit of Candy Canes (12 ct)"]
- [ ] `src/OcuDocket/Ops/ShortTodayKpi.cls` -- new: `Extends OcuDocket.Ops.CandidateKpiDeclaration`, `Parameter Step = "3"`, `Parameter KindId = "short-today"`.
- [ ] `expected/supplied/2026-12-11/short-today.json`, `expected/supplied/2026-12-14/short-today.json` -- new, authored from `figures()` after checking every value against the measured table. Names under `short-today.part001.`: `on-hand`, `by-revenue.ship`, `by-revenue.ship-value`, `by-revenue.wait`, `by-revenue.wait-value`, `oldest-first.ship`, `oldest-first.ship-value`, `oldest-first.wait`, `oldest-first.wait-value`, `oldest-first.wait-orders`, `more-revenue`, `recommended`, `deadline`, `money-at-risk`, `on-the-way.shipments`, `on-the-way.units`, `overdue.shipments`, `overdue.units`.
- [ ] `src/OcuDocket/Test/Ops/FigureGateTest.cls` -- the granted edit. Add `short-today.json` between `shipping-rule.json` and `step-1-engine.json` in the L50 list and its message. In the doc comment, "ten" becomes "eleven" and the short today kind's file is named.
- [ ] `python/tests/test_reference_figures.py:235` -- add `short_today.KIND` to the watched owners.
- [ ] `python/tests/test_short_today.py` -- new, modeled on `test_stop_buying.py`. Read every stated figure from `expected/` (`short-today` and `step-3-engine`); copy none.
  - Cover every matrix row on both dates, except DW-420 and "Step 3 off", which run at tier 2.
  - The scan lists the kind only with `3` on, and `plugins.detect` accepts the candidate.
  - Both options have no amount, and the total row's main cell equals the units on the way.
  - The overdue row's arrival cell is `{"key": "short-today.row.overdue"}`, and the other arrival cells are dates.
  - The `title`, `part` and `parts` params of PART001 are its three keys.
  - DW-420 at tier 1: `candidates.match`, with `short-today__PART001` settled and two candidates returned, plans exactly one create, for `short-today__PART016`.
- [ ] `python/tests/test_short_today_catalog.py` -- new, modeled on `test_stop_buying_catalog.py`. Its `shown` renders a key value by the same rule as `KeyText`.
  - The catalog holds exactly the keys the Friday item names, every part's three keys, and `subject.fallback`.
  - The title and the short form render word for word, and the reason holds the item's extra-revenue figure.
  - Every placeholder is a parameter, and every parameter is used.
  - Field sizes: issue name and counted at most 128, issue text at most 512, option name at most 64, record at most 512, agree at most 34. Every part's rendered title is at most 128 too.
  - U-194 condition 2: for EVERY part of the supplied dataset's bill of materials, read from the dataset and never from a list in the test, assert that it renders its own title. A part whose key is missing then fails by name. A made-up part `PART999` renders the fallback title.
  - U-194 condition 3: `subject.fallback` is in the `ci/catalogs.py check` run, which must pass, and has no banned or British word.
- [ ] `src/OcuDocket/Test/Flow/ShortTodayListTest.cls` -- new tier 2 class, modeled on `StopBuyingListTest` / `ShippingRuleCase`. Steps `0 1 2a 3`, then `Installer.RunDeclarations()`. `QuietStopBuying = 1`. Restore removes ShortTodayKpi when the product did not hold it.
  - (a) The real recompute writes `short-today__PART001` open and listed, with an `issueUid`. Its served item (`Flow.Shape`, as the decisions list reads it) has the title "Candy canes are short today" and the recommended short form word for word, money at risk 499.90, the deadline as of today, no amount on either option, and the overdue row's arrival text from the catalog. `RecordTexts` gives the same title.
  - (b) DW-420: settle PART001 (`CandidateWriter.RecordSettled`). Set PART016's 5 lots to quantity 0 through the data API, reading each write back (#50). Recompute and list. A new open record `short-today__PART016` has its own non-empty `issueUid`, different from PART001's, and the catalog's PART016 title. PART001 is still settled with its issue. Put the lots back and read them back.
  - (c) With steps `0 1 2a`, no short-today record is written.

**Acceptance Criteria:**
- Given the supplied dataset as of December 11, when `detect` runs (tier 1), then it returns exactly one candidate `short-today__PART001` whose figures equal `expected/`: 70 on hand and shippable, 86 needed, 139 lines, deadline 2026-12-11, and money at risk 499.90.
- Given that candidate's options, when they are read, then by-revenue ships 131 ($6,733.69) and makes 8 wait ($279.92), and oldest-first ships 129 ($6,513.71) and makes 10 wait ($499.90). By-revenue is recommended with $219.98 in its reason, oldest-first is leave-as-is, and neither has an amount.
- Given as of December 14, when the tier 1 test runs, then 133 needed, 202 lines, 170/32 ($8,898.30/$1,119.68) and 166/36 ($1,789.64) come out, read from `expected/`.
- Given the facts and rows, when they are read, then 10 shipments on the way carry 2,448 units of the part. The overdue one (440) carries the catalog key cell, each other one an estimated arrival, and a fact says ordering more cannot help today.
- Given a tier 2 throwaway stack with step 3 switched on, when the real recompute runs, then the candy canes decision is written, listed with its issue, and served with its catalog title and short form (Integration, Rule 1).
- Given `short-today__PART001` settled and PART016 made short today, when the recompute runs, then PART016 gets its own new record and its own issue (DW-420).
- Given a stored key parameter that is unknown or of another kind, when Shape serves the item, then it shows the kind's fallback (or its unit word), never the raw key, and with no fallback key the item is refused (U-194 condition 1).
- Given every part of the supplied dataset, when the catalog test runs, then each renders its own title, and a part with no words renders the fallback title (U-194 condition 2).
- Given the fallback entry, when `ci/catalogs.py check` and the catalog test run, then it passes the same checks as every other key (U-194 condition 3).
- Given the change, when `git diff --stat` covers `python/ocudocket/engine contract src/OcuDocket/Api web`, then it is empty (AD-4, AD-28).

### Review Findings

Code review 2026-12-11 (`bmad-code-review`, full tier, four layers): 34 raw findings, 17 entries after grouping (high 0, medium 5, low 12). 15 were patched or closed in the pass, and 2 went to the ledger: DW-602, the escalated medium, and DW-603. Each entry lists severity, fix-risk, footprint and spec-status.

- [x] [Review][Patch] The kind's deadline and money at risk were not checked against the step 2a engine file's `decision-order.short-today.*` inputs, as the sibling's test does. Medium, fix-risk low, in-story, clear. Added a test that does the same check as `test_stop_buying`'s. [python/tests/test_short_today.py:167]
- [x] [Review][Patch] Test (b) left the inventory and shippable-stock cubes built over PART016's zeroed lots, because the data API put-back builds no cube (Rule 19, hermeticity). Medium, fix-risk low, in-story, clear. After the put-back the test now builds the recompute's own cubes and asserts the status. It passed on stack r231. [src/OcuDocket/Test/Flow/ShortTodayListTest.cls:287]
- [x] [Review][Patch] No test covered the context's minimum days (Sam's setting): a kind that ignored it stayed green. Medium, fix-risk low, in-story, clear. Added a test at 45 days whose subjects must equal the engine's parts. [python/tests/test_short_today.py:332]
- [x] [Review][Patch] On hand and shippable were 70 and 70 in every fixture, so swapping them in the kind or in `fact.stock` went unnoticed. Medium, fix-risk low, in-story, clear. The 45-day test checks each against its engine quantity, and a catalog test renders a part whose two figures differ. [python/tests/test_short_today_catalog.py:176]
- [x] [Review][Patch] The no-requested-date test never read a pack: its option-id check could not fail, and the order it picked came from all due lines. Low, fix-risk low, in-story, clear. The test now takes an order whose date moves a pack and asserts that a blank date gives the same figures as the as-of date. [python/tests/test_short_today.py:300]
- [x] [Review][Patch] A shipment whose lines of the part hold 0 units counted as on the way with it, and a negative line made `items.count` raise. Low, fix-risk low, in-story, clear. The kind now lists a shipment only when its units of the part are above 0, and a test covers it. [python/ocudocket/kinds/short_today.py:119]
- [x] [Review][Patch] The `items.py` docstring still said a key value goes in a row cell only, and left out the unit-word fallback and the refusal. Low, fix-risk low, in-story, clear. Corrected. [python/ocudocket/items.py:41]
- [x] [Review][Patch] The `KeyText` doc said a key that is "not rendered" falls back, but an own key is rendered with no parameters and an entry with a placeholder refuses the item. Low, fix-risk low, in-story, clear. The doc now states that contract. [src/OcuDocket/Flow/Shape.cls:869]
- [x] [Review][Patch] `SetLots` in test (b) ran outside the `Try`, so a throw there would skip the put-back. Low, fix-risk low, in-story, clear. It now runs inside the `Try`. [src/OcuDocket/Test/Flow/ShortTodayListTest.cls:279]
- [x] [Review][Patch] The `_worked` docstring left out the `as_of` field it returns. Low, fix-risk low, in-story, clear. [python/ocudocket/kinds/short_today.py:137]
- [x] [Review][Patch] `PRODUCT = stop_buying.PRODUCT` was unused. Low, fix-risk low, in-story, clear. Deleted. [python/ocudocket/kinds/short_today.py:57]
- [x] [Review][Patch] A stray double blank line in `EdgeTest`. Low, fix-risk low, in-story, clear. Deleted. [python/tests/test_short_today.py:299]
- [x] [Review][Patch] The `second_part()` docstring claimed a filter the code does not apply. Low, fix-risk low, in-story, clear. The docstring now says why the part with the fewest lots is needed on the supplied dataset. [python/tests/test_short_today.py:76]
- [x] [Review][Patch] The `items.py` part of U-194 condition 1 (refusing another kind's key parameter) had a test but no `mutation:` line. Low, closed in the pass with mutation M7 (`## Verification`).
- [x] [Review][Patch] The last AC (the engine, contract, Api and web diff is empty) had no `mutation:` line. Low, closed in the pass with mutation M8.
- [x] [Review][Defer] Short today raises a part that `plugins._set_aside` set aside for breaking the one-price rule: its lots are removed but its due sales lines are not, so it reads 0 shippable and is short (probe: PART016 with two prices). [python/ocudocket/kinds/short_today.py:139] — deferred: DW-602, escalated owner=burndown. Medium, fix-risk med, out-of-footprint (the fix needs a contract decision in `plugins.py`, owned by Epics 10 and 12, or a kind-side heuristic). The supplied dataset has no unpriced part.
- [x] [Review][Defer] The `FigureGateTest` doc still says the gate reads the kinds' files "only with step 2a on" now that it names `short-today.json`, and the inserted line breaks the wrap width. [src/OcuDocket/Test/Ops/FigureGateTest.cls:30] — deferred: DW-603, wontfix-accepted. Low, the file is held, and the U-177 grant covered only the list and "ten" to "eleven". `reopen_if`: the file is next edited (Epic 27's union merge).

**Rejected (13):**
- false: `OnBeforeAllTests` "leaks state" when `RunDeclarations` fails. `%UnitTest.Manager` calls `OnAfterAllTests` after an `OnBeforeAllTests` error, and `Ready` is still 1, so Clean and Restore run.
- false: `TextOfValue`'s doc "lists no key". It renders no key: `Lay` sends a key to `KeyText`.
- false: the Monday-differs test and the four file-consistency asserts "never run the kind". They check the expected files, and QA's Monday file mutation turned them red.
- false: "`items.py` checks the prefix, not the catalog" (part of U-194 condition 1). AD-1 bars `items.py` from reading the catalog (Decided 8); Shape checks the catalog when the item is read.
- by-design: the part words count a pack as one piece ("per candy cane" for a 12-count pack). UX EXPERIENCE L408 and the epics fix this wording, so a fix would edit the spec. [AMENDED 2026-12-12, Story 32.3, U-208: the part's dataset name, "per unit of Candy Canes (12 ct)"]
- low: no test matches each part's words to its product. The reviewer checked all 16 by hand, a swap is unlikely, and a fix needs a product-name parser.
- low: `ShortTodayListTest.Features` repeats the parent's. It is harmless, and removing it needs a runtime check of `..#Kind` resolution.
- low: the rows test derives its oracle from the engine functions. The test was added to pin the supplier and arrival cells against engine values.
- low: a part uid that lowercases to a catalog thing (`unit`, `decision`), a uid over 37 characters, or two uids that differ only in case. All are theoretical with `PART###` uids (a 36-character UUID still fits), and the fix adds guards.
- low: fractional shipment units round row by row. Units are whole in the datasets, and the fix adds code.
- low: by-revenue ships under half a cent more. Values are whole cents.
- low: `Figures()` hits `<INVALID OREF>` when no file exists. The test is still red, `FigureGateTest` pins the files, and the fix adds a guard.
- low: `KeyText` refuses an own key whose entry holds a placeholder. The kind's part keys hold none, the refusal is loud, and the doc now states it.

### Review Findings (rework re-review 1, 2026-12-11)

Code review 2026-12-11 (`bmad-code-review`, full tier, four layers, scoped to the rework `043063e7..HEAD` plus the working tree): 27 raw findings, 4 entries after grouping (high 0, medium 0, low 4). All 4 were patched in the pass, 15 rows were rejected, and nothing went to the ledger.

**Checklist `[Smoke]` (the previous round's open item): fixed.** Measured on one throwaway stack (`r231`, one class per call, the count read as `ci/tier.sh` reads it). The class as committed (`762e152f`) gave 0 before, 0 right after and 0 after 90 s, 3 of 3 passed. With this pass's patches it also gave 0 / 0 / 0, 3 of 3 passed. No assertion is weakened: in `src/` the rework removed only comment lines, added two assertions, and made `Pass` stricter. It is pinned by the `CloseWaiting` mutation line and by M10, re-measured on the class as shipped: an in-class red and a count of 0 then 2. M9 (`Quiet`) is not red on the class as shipped, as its rewritten line states.

- [x] [Review][Patch] Some doc comments stated a contract that is not true (Rule 14). `CloseWaiting` closed the issue "as the end of a settled decision does", and of "an issue that no record holds any more", calling it "the product's own close". But the settled record still holds the issue (asserted), and the product settles only after the workflow completes and the issue leaves workflow (`Flow.Approve`, step 5). The class comment was a comma splice and left out the `AwaitTask` wait. Low, fix-risk low, in-story, clear. Rewritten to the contract. [src/OcuDocket/Test/Flow/ShortTodayListTest.cls:7]
- [x] [Review][Patch] `CloseWaiting` returned OK when the issue did not wait on its task. So the close assertion and "the product reads it closed" both passed when something other than `CloseOne` had closed the issue, for example a reconcile's close that leaves the process waiting. Low, fix-risk low, in-story, clear. `CloseWaiting` is now an error when the issue does not wait (`Pass` has already waited for it), and the assertion message says what it checks. M10 shows the red. [src/OcuDocket/Test/Flow/ShortTodayListTest.cls:312]
- [x] [Review][Patch] The rework's M9 and M10 `mutation:` lines were measured on an earlier draft, without `CloseWaiting` and, for M9, without `AwaitTask` (Rule 19, stale line). Low, fix-risk low, in-story, clear. Both were re-measured on the class as shipped and rewritten in `## Verification`. M10 is red. M9 is not red, and its line says so.
- [x] [Review][Patch] The `WaitsOnWorkflow && HoldsTask` predicate was written out twice in the class (`AwaitTask`, `CloseWaiting`) (Rule 2). Low, fix-risk low, in-story, clear. It is now one helper, `Waits`. The copies in `ShippingRuleCase.Analyzing` and `IssueKpiFixture.ClearIssues` are in other stories' files and outside the rework range. [src/OcuDocket/Test/Flow/ShortTodayListTest.cls:169]

**Rejected (15 rows):**
- (not a separate row; part of the Rule 2 entry above) false: calling the inherited `ShippingRuleCase.ClearKpi` in Clean instead of `AwaitTask`. `ClearKpi` is a KPI-wide wait at cleanup and cannot give `CloseWaiting` its per-issue precondition before the settle.
- false: the production path can reach the leak that `CloseWaiting` prevents. `Flow.Approve` settles only after the workflow completes, and it waits until the issue leaves workflow. Only the test's direct `RecordSettled` skips that.
- false: `HoldsTask` reads any analysis, not the latest. Clean clears the kind's issues after every test, so each issue `AwaitTask` reads is fresh, with one analysis, and `WaitsOnWorkflow` already reads the latest analysis's status.
- false: two step 2a jobs (`pack-first-list`, `remove-expired-stock`) leave issues the per-test Clean does not clear. No analysis is left waiting: the count read 0 after the class and after 90 s in two runs on `r231`. The wrong sentence is in the round-1 triage log of the spec.
- low: `AwaitTask` or the issue poll timing out, or a failed `Raise`/`CloseWaiting`, lets Clean delete an issue under a running analysis. This happens only on a path where the test is already red, and the fix adds waits or branches whose timing has not been measured (2 rows).
- low: `AwaitTask` runs all 40 checks when the issue has already ended. A failing path only; the same as round 1.
- low: the trailing `Hang` in `Pass`'s `IssuePolls` loop. It predates the rework and costs 3 s on a failing path only.
- low: `QuietFixture`'s class comment does not list `ShortTodayPlanTest` and `ShortTodayListTest` as users. That file belongs to Story 12.8, is outside the rework range, and the comment is not a contract.
- low: the tier 2 hosted CI cap (`.github/workflows/ci.yml`, 60 minutes, which "holds up to about 2060 s locally") is below the lead's last local tier 2 of 2479 s. This is outside the rework range and not caused by it (the class grew by about 70 s). Reported to the lead.
- spec edit: settle time "90 s" against "95 s", and "two `Pass` waits" against three (3 rows).
- spec edit: "Decided in implement 5" (ListNow "so the test does not wait for the product's analysis") no longer matches `Pass`, which now waits for the analysis to reach its task.
- spec edit: the frontmatter holds two baselines (`baseline_revision` ea75081d and `baseline_commit` 043063e7). This is the lead's recorded set-up for the scoped re-review (cycle log, 2026-12-11T18:01:44Z) (2 rows).

## Spec Change Log
- 2026-12-11 (lead, rework 1, trigger smoke): the lead's full tier 2 found ShortTodayListTest leaving shipping-rule__all analyses uncompleted; one [Smoke] item.
- 2026-12-11 (lead, re-plan 1): R-1 ruled (a) with the per-part title variant and one generic fallback key (veto U-194, owner KEEP + three conditions); FigureGateTest.cls edit granted (U-177). Status reset blocked -> draft for re-plan.
- 2026-12-11 (plan, re-plan 2): R-1 and the grant became firm tasks. The U-194 conditions are ACs, because the I/O matrix sits in the frozen intent block. DW-420's second part was measured: PART016.

## Review Triage Log

### 2026-12-11 — Review pass
- verdicts: 25 findings — high 0, medium 4, low 16, false 5, maybe-false 0
- findings:
  - `[low]` `reject` (blind) a line that needs two short parts is packed per part — the spec says one candidate per part and the pack walks the lines that need that part (by-design).
  - `[medium]` `patch` (blind, edge) `figures()` raised for a part uid that makes no figure name while `detect` served it with the fallback words — `figures` now skips such a part; pinned by a new test and mutation line.
  - `[low]` `reject` (blind) the kind imports private helpers of `stop_buying` — the spec names `_names` for import (Rule 2) and the helpers are formatting only.
  - `[medium]` `patch` (blind, verification-gap) no test for a due order with no requested ship date — tier 1 test added, mutation recorded.
  - `[low]` `reject` (blind, edge) no edge test or wording for a part with no shipment on the way — the fact reads "0 shipments"; a new fact branch is more than a direct correction and is unlikely.
  - `[low]` `reject` (blind) the stock fact says "lines due today" for all due lines — the figure is the engine's due-line count and the wording is plain and accurate.
  - `[medium]` `patch` (blind, edge, verification-gap) `ShortTodayListTest` (b) skipped the lots put-back on a runtime error — the recompute and list calls are in `Try`/`Catch` and the put-back always runs; the class passes on the stack.
  - `[low]` `reject` (blind) `SecondPart` is hardcoded to PART016 — measured in the spec (Decided 9) and tier 2 asserts the part short.
  - `[low]` `patch` (blind) a test name no longer matched what it asserts after the key branch — renamed.
  - `[false]` `reject` (blind) the spec lists a stale to-do of mutations — a spec-edit fix is out of the review's scope; the recorded lines are the evidence.
  - `[low]` `reject` (blind, edge) `KeyText` renders a key with no parameters — the kind controls the stored keys and its part keys hold no placeholders.
  - `[false]` `reject` (blind) a missing fallback fails a whole request — the contract is a thrown fault naming the kind (U-194 condition 1), and `ci/catalogs.py` plus the catalog test pin the fallback for this kind.
  - `[low]` `reject` (edge) many shipments could exceed the detail limit — the limit is 32000 characters (about 120 rows); the supplied data has 10.
  - `[low]` `reject` (edge) fractional units shown rounded — the engine's units are whole in the dataset.
  - `[low]` `reject` (edge) `Restore` does not remove the KPI when the install state is unknown — the guard is the same as the sibling's and `Guard` stops the class first.
  - `[medium]` `patch` (verification-gap) the rows' supplier and arrival cells were not pinned — a test compares every row with the engine's values; mutation recorded.
  - `[low]` `patch` (verification-gap) the `more` clamp and the smaller-by-revenue recommendation were not tested — unit test added, mutation recorded.
  - `[low]` `patch` (verification-gap) the step-3-off test had no mutation line — applied on a reloaded stack, red, recorded.
  - `[false]` `reject` (verification-gap) matrix rows without their own mutation line — each AC has one demonstrated mutation (Rule 19 asks one per AC).
  - `[false]` `reject` (intent-alignment, descriptive) the diff edits `items.py`, `Shape.cls` and FigureGateTest beyond kind files — the R-1 ruling and the grant in the spec name them.
  - `[false]` `reject` (intent-alignment) the catalog test mirrors `KeyText` in Python — tier 2 `KeyParamTest` and `ShortTodayListTest` run the real Shape.
  - `[low]` `reject` (intent-alignment) the unknown-key fallback is pinned on synthetic kinds, not the real catalog at tier 2 — the real catalog's own keys are pinned at tier 1 and the Shape rule at tier 2.
  - `[low]` `reject` (intent-alignment) the web screen is not rendered — web/ is out of scope (AD-28).
  - `[low]` `reject` (intent-alignment) `recommended` is stored as the productNumber — decided in implement (1), spec-recorded.
  - `[low]` `reject` (verification-gap) the last AC (empty diff of engine, contract, Api, web) has no test — the command is its check.

### 2026-12-11 — Review pass (rework 1, [Smoke])
- verdicts: 15 findings — high 0, medium 2, low 9, false 4, maybe-false 0
- findings:
  - `[low]` `patch` (blind) `AwaitTask` waits inside `Pass`, and its loop hangs 3 s after the last unsuccessful check — the wait is the product's own signal that Clean needs, so it stays in `Pass` (a failed wait names the issue); the extra `Hang` was real and is guarded now (`If poll < ..#TaskPolls Hang 3`).
  - `[medium]` `patch` (blind) the `CloseWaiting` assertion passes when the issue never waited — an assertion that the product reads the first issue closed was added after it.
  - `[low]` `reject` (blind) the `WaitsOnWorkflow && HoldsTask` predicate is repeated at five sites and the quiet setup at three — a shared helper would sit in `IssueKpiFixture` or `ShippingRuleCase` (files of other stories), and the fix is more than a direct correction.
  - `[low]` `patch` (blind) the class comment on `CloseWaiting` was hard to read — reworded.
  - `[low]` `reject` (edge) `AwaitTask` polls the full 40 checks when the issue has reached a terminal state — it fails the test either way; a terminal-state branch is added complexity for a failing path.
  - `[low]` `patch` (edge) the `Hang` after the last check — same as the first row, guarded.
  - `[low]` `reject` (edge) `WaitsOnWorkflow` raises when a table is unreadable and `Raise` has no `Try` — the test errors loudly, which is the right result for an unreadable table.
  - `[low]` `patch` (edge) `CloseWaiting` returns OK with an empty or non-waiting issue — closed by the status assertion above (an empty issue reads no status, not closed).
  - `[false]` `reject` (edge) `CloseOne` may return before the analysis ends — measured: the count reads 0 right after the class and 0 after 95 s (stack `s231`).
  - `[false]` `reject` (edge) another step 2a kind may be written and left waiting — only `shipping-rule__all` and `stop-buying__all` exist at step 2a; `QuietStopBuying` is 1 for this class (it extends the shipping rule case's parameter) and the shipping rule is quiet.
  - `[false]` `reject` (edge) the status of `Quiet` is not checked — `OnBeforeOneTest` returns it, and a failed `OnBeforeOneTest` fails the test.
  - `[low]` `reject` (edge) the closed first issue may change a later reconcile of the settled record — the class passes 3 of 3 with it, and a closed record's issue is never raised again (platform fact #9).
  - `[medium]` `patch` (verification-gap) the `Quiet` and `AwaitTask` guards have no `mutation:` line of their own — both measurements exist, and are recorded as lines M9 and M10 in `## Verification`.
  - `[false]` `reject` (verification-gap) `stop-buying__all` is not quieted — it is quieted by `QuietStopBuying = 1` (inherited from the shipping rule case's parameter, set in this class); the class measures 0 open.
  - `[low]` `reject` (verification-gap) the worst-case runtime of `AwaitTask` is long (40 polls, twice in test 2) — measured 100 s and 57 s for the two long tests; not a defect.
- intent-alignment (descriptive, no findings): the diff implements the outcome reading ("or otherwise leave no analysis waiting"), not the listing reading, because listing does not help (the issue is raised by `Pass` before the listing); the per-class count is measured by `ci/tier.sh` and on the stack, and is not asserted inside the class.

## Design Notes

**Measured (plan stage), 2026-12-11.** Measured on the supplied dataset through the CSV reader (`csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())`), with `today.parts_short_today`, `sales.sales_orders`, `stock.*` and `deliveries.*` exactly as the kind will call them (tier 1, no IRIS). The scratch scripts are in the session scratchpad.

| Figure | AC | Dec 11 measured | AC | Dec 14 measured |
| --- | --- | --- | --- | --- |
| Part short, on hand / shippable | 70, all | PART001 70 / 70 (7 lots) | 70 | 70 / 70 |
| Needed / lines due / lines needing the part | 86 / 139 | 86 / 139 / 49 | 133 / 202 | 133 / 202 / 75 |
| By revenue: ship | 131 ($6,733.69) | 131 ($6,733.69) | 170 ($8,898.30) | 170 ($8,898.30) |
| By revenue: wait | 8 ($279.92) | 8 ($279.92), 8 orders | 32 ($1,119.68) | 32 ($1,119.68), 32 orders |
| Oldest first: ship | 129 ($6,513.71) | 129 ($6,513.71) | 166 ($8,228.34) | 166 ($8,228.34) |
| Oldest first: wait | 10 ($499.90), 9 orders | 10 ($499.90), 9 orders | 36 ($1,789.64), 29 orders | 36 ($1,789.64), 29 orders |
| More revenue shipped | $219.98 | $219.98 | $669.96 | $669.96 |
| On the way with the part | 10, 2,448 | 10, 2,448 | n/a | 10, 2,448 |
| Overdue among them | 1, 440 | 1, 440 (longest delivery 7 days) | n/a | 4, 1,047 |

- Value of all due lines: $7,013.61 (December 11) and $10,017.98 (December 14). Ship value is that total less the wait value.
- Revenue per unit takes 3 distinct values over the 49 lines, and the lines fall on 7 requested dates, so oldest first needs a tie-break.
- No due line that needs the part has an order without a requested ship date, on either date. Line uids are `<order uid>-<lineNumber>`.
- The by-revenue pack gives the same figures whether a line too big stops the walk or is skipped.
- The overdue shipment of 440 (SUP-0003, shipped 2026-12-03, requested 2026-12-10) is Story 23.2's chase target.
- Parts (re-plan 2): the bill of materials names 16 parts, PART001 to PART016. On December 11 only PART001 is short. With all of a part's lots set to 0, every other part becomes short. PART016 has the fewest lots (5, needed 139), PART010 the smallest need (9, 6 lots).

**Decided in-stage:**
1. **Oldest first's tie-break: the sales order uid, then the line uid (Epic 22 retro A-2).** It gives exactly the stated figures on both dates, and both keys are already on the engine's due line. Each tie-break was measured as (ship lines, ship value, wait lines, wait value, wait orders):

   | Tie-break (after the requested date) | December 11 | December 14 |
   | --- | --- | --- |
   | sales order uid, then line uid (chosen) | 129, 6513.71, 10, 499.90, 9 | 166, 8228.34, 36, 1789.64, 29 |
   | sales order uid, then line number | same as chosen | same as chosen |
   | line uid alone | same as chosen | same as chosen |
   | table order (Epic 22's scratch pack) | 129, 6568.71, 10, 444.90, 9 | 166, 8283.34, 36, 1734.64, 29 |
   | higher revenue per unit first | 129, 6568.71, 10, 444.90, 9 | 166, 8283.34, 36, 1734.64, 29 |
   | lower revenue per unit first | 129, 6403.71, 10, 609.90, 9 | 166, 8118.34, 36, 1899.64, 29 |
   | smaller quantity first | 129, 6568.71, 10, 444.90, 9 | 166, 8283.34, 36, 1734.64, 29 |
   | larger quantity first | 128, 6513.72, 11, 499.89, 10 | 165, 8228.35, 37, 1789.63, 30 |
   | higher line value first | 129, 6568.71, 10, 444.90, 9 | 166, 8283.34, 36, 1734.64, 29 |
   | lower line value first | 129, 6403.71, 10, 609.90, 9 | 166, 8118.34, 36, 1899.64, 29 |
   | order placed date, then table order | 129, 6568.71, 10, 444.90, 9 | 166, 8283.34, 36, 1734.64, 29 |
   | order placed date, then order uid and line | 129, 6568.71, 10, 444.90, 9 | 166, 8283.34, 36, 1734.64, 29 |
   | committed ship date, then table order | 129, 6513.71, 10, 499.90, 9 | 166, 8228.34, 36, 1789.64, 29 |

   With stop-at-first-miss in place of first fit, the chosen order gives the same figures, but table order gives 128 ship and 11 wait ($489.89). The committed ship date matches too, but it reads a column the engine does not read and still needs a further key. The order uids are random, so the tie-break has no business meaning (inference).
2. **First fit:** a line that does not fit waits and the walk goes on. The by-revenue order ends with the sales order uid and the line uid, so the pack is total and deterministic.
3. **Recommended on equal revenue:** oldest first, as PRD section 4.4 says. It then carries both `recommended` and `leave-as-is`, which `items` allows.
4. **Rows and main number:** the rows are the shipments on the way (UX-DR92; they carry DW-569's key cell). The main cell is a count in the unit `short-today.unit` (`items.py:441-445`). The money at risk stays the oldest-first wait value.
5. **Kind figures** are named apart from the step 3 engine's `short-today.*` figures (one owner per figure). Tests read 70/86/139 from `step-3-engine.json`.
6. **The overdue cell's words** are UX-DR92's "longer than any delivery on record", capitalized because they start a cell. The key is the kind's own (22.3 Decided 5).
7. **The fallback's shape (R-1 ruling, U-194).** The part's words fill three kinds of place: a whole title, and the singular and plural noun ("per candy cane"). One fallback text cannot read correctly in both a title and a noun place. So the ONE generic fallback key, `<kind>.subject.fallback`, stands in for a title, and a missing `.one`/`.many` word falls back to the kind's own `unit.one`/`unit.many`. Every step 2a kind already holds `unit.one`/`unit.many` ("unit"/"units"), so the rule adds no second fallback key.
   - Counts of the part use `short-today.unit`, so an item of a part with no words is still served whole.
   - The lead may add this clause to the Conventions row "Items of step 2a" (Rule 20).
8. **items.py's part of U-194 condition 1** is the own-kind prefix and the three segments, checked when the item is checked. It reads no file (AD-1), so the catalog check is Shape's, done when the item is read.
9. **DW-420's second part is PART016:** it has the fewest lots to write and put back (5).

**R-1 ruling** (orchestrator, veto U-194, owner KEEP with three conditions; spine Conventions row "Items of step 2a" amended): see Boundaries & Constraints. Footprint extensions, none of them held: `python/ocudocket/items.py`, `python/tests/test_items.py`, `src/OcuDocket/Flow/Shape.cls`, `python/tests/test_reference_figures.py`, and `src/OcuDocket/Test/Ops/FigureGateTest.cls` (held, edit granted, U-177 union with Epic 27's `soft-goods.json`).

No other held file is needed:
- `ci/readme.py`: no README part in this story.
- `ci/tests/package-files.test.sh`: no new `ci/tier3` script (inference: one more tier 2 class does not exceed the timeout it pins).
- `Core/Config.cls`: `3` is already a step name.
- `Rules/Bridge.cls`: not touched.

**Ledger (Rule 17):**
- DW-420 is addressed by the matrix row "DW-420", the tier 1 `candidates.match` case and tier 2 test (b).
- Declined DW-570: Story 23.1 adds no `plan` and no log record, so no Approve or Confirm can carry its pack list; belongs to 23-2-approve-short-today-record-the-pack-list-and-mark-the-late-s.

**Architecture decisions (Rule 6):**
- AD-1: the module is pure (`ci/layers.py`, `ci/clock.py`).
- AD-2: kind files are found by convention.
- AD-3: the as-of date comes from the context.
- AD-4: engine quantities only, no engine function.
- AD-6 and AD-27: the uid is `<kind>__<subject>`, and a settled candidate is not raised again (DW-420).
- AD-7: the reconciler raises the issue.
- AD-15: keys and numbers only, and a key parameter is rendered by Shape through the kind's catalog.
- AD-22: tiers 1 and 2. AD-23: `STEP = "3"`, on only through configuration. AD-28: kind files only, plus the ruled shared change.
- No AC contradicts an AD.

**Extend, don't copy (Rule 2):** `short_today.py` extends `stop_buying.py`'s pattern and imports its `_names`. `ShortToday.cls` and `ShortTodayKpi.cls` follow `StopBuying.cls` and `StopBuyingKpi.cls`. `ShortTodayListTest` extends `OcuDocket.Test.Api.ShippingRuleCase`. `KeyParamTest` follows `KeyCellTest`. `KeyText` extends the key cell path of `RowsOf`.

**Integration (Rules 1, 2):**
- Integration AC: tier 2 test (a). The recompute (`Flow.Recompute` through `plugins.scan`), the candidate writer, the reconciler and `Flow.Shape` read this kind and serve the decision.
- Consumes: Epic 22's engine (`today`, `deliveries.estimated_arrival`/`is_overdue`) and DW-569's key cell; Epic 9's items, `CandidateKpiDeclaration` and Shape; Epic 10/12's recompute, writer and fixtures.
- Consumed-by: Story 23.2 (`plan`, the pack list, the chased mark, the result); Epic 26's chase job (one chased shipment of 440); the step 3 journey checks (short today alone under "Today" at $499.90); Epics 24 and 26 may reuse the key parameter to name parts (inference).

## Verification

All commands run from the working directory, each in one foreground call with `timeout: 600000`. `TMPDIR` and `OCD_STACK_ROOT` are set to the session scratchpad.

**Commands:**
- (loop) `cd python && python3.12 -B -m unittest tests.test_short_today tests.test_short_today_catalog tests.test_reference_figures tests.test_plugins tests.test_candidates tests.test_items` -- expected: OK.
- (once) `bash ci/tests/python-unit.test.sh > "$TMPDIR/pyunit.log" 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' "$TMPDIR/pyunit.log"` -- expected: rc=0, no FAIL or ERROR line. A DW-578 flake is noted, not fixed.
- (once) `bash ci/static-checks.sh` -- expected: rc 0, including the `ci/catalogs.py`, `ci/layers.py`, `ci/steps.py`, `ci/clock.py` and `ci/signature.py` lines.
- (once) `git diff --stat -- python/ocudocket/engine contract src/OcuDocket/Api web release/steps` -- expected: empty.
- (once) Start ONE throwaway stack, only after `docker compose ls -a | grep ocd-epic-23` shows nothing: `bash ci/stack.sh up --name s231` from the working tree (add `OCD_STACK_CAP=8` to that one call only if it refuses at the cap). Run one class per call through `ci/stack.sh session --name s231` in namespace `SC` with `%UnitTest.Manager.DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete")`, in this order: `OcuDocket.Test.Flow.KeyParamTest`, `OcuDocket.Test.Flow.KeyCellTest`, `OcuDocket.Test.Flow.ShapeTest`, `OcuDocket.Test.Flow.ShortTodayListTest`, `OcuDocket.Test.Flow.StopBuyingListTest`, `OcuDocket.Test.Ops.FigureGateTest` (F-15). Expected: each total equals its Test methods, with 0 failed. Then `bash ci/stack.sh down --name s231`, and `docker compose ls -a | grep ocd-epic-23` shows nothing.

**Shared surfaces:**
- the kinds scan and the kind/KPI pairing (`python/ocudocket/plugins.py`, `test_plugins.py`, `ci/steps.py`)
- the catalog lint (`ci/catalogs.py`)
- the expected files pinned by `FigureGateTest` (granted edit) and the reference-figure harness's watched owners (`test_reference_figures.py:235`)
- the AD-1 scans (`ci/layers.py`, `ci/clock.py`)
- the issue-raising declarations: no test pins an exact count (`CandidateKpiTest` and `CandidateReconcileTest` count with `>=`), and `ClearRaised` clears ShortTodayKpi generically
- `ci/signature.py`/`ci/seams.txt`: no per-kind line, and `ParamsOf`/`Lay` are private
- the stored parameter types (`items.parameters`, `test_items.py`) and every Shape rendering path through `ParamsOf` (`ShapeTest`, `KeyCellTest`, `KeyParamTest`)

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Results (implement stage, 2026-12-11).**
- `bash ci/tests/python-unit.test.sh`: PASS, 1362 tests (1367 after the review patches). `bash ci/static-checks.sh`: rc 0, no FAIL line. `git diff --stat -- python/ocudocket/engine contract src/OcuDocket/Api web release/steps`: empty.
- Tier 2 on one throwaway stack (`s231`, torn down, `docker compose ls -a | grep ocd-epic-23` empty), one class per call, all passed: `KeyParamTest` (4 tests), `KeyCellTest`, `ShapeTest`, `ShortTodayListTest` (3 tests), `StopBuyingListTest`, `FigureGateTest`.
- `Shared surfaces:` re-run: `test_reference_figures`, `test_plugins`, `test_candidates`, `test_items`, `FigureGateTest`, `ShapeTest`, `KeyCellTest`.

**Mutations (Rule 19), each applied, red observed, reverted byte-identical:**
- mutation: oldest-first key `(requested, order, uid)` to `(requested,)` (table order) -> `test_short_today` red: `test_every_figure_of_the_kind_equals_the_expected_file`, `test_the_options_ships_waits_revenue_and_labels`, `test_the_money_at_risk_is_the_value_of_the_lines_that_wait_under_oldest_first` (Friday and Monday) and the `PackTest` same-date case.
- mutation: `_recommended` comparison `>` to `<` -> `test_short_today` red: `test_the_options_ships_waits_revenue_and_labels` and `test_every_figure_of_the_kind_equals_the_expected_file`.
- mutation: `_pack` stops taking lines after the first miss (`left` set below zero) -> `PackTest.test_a_line_too_big_waits_and_a_later_smaller_line_ships` red.
- mutation: the overdue arrival cell written as `items.text("")` in place of the key cell -> `test_the_rows_are_the_shipments_on_the_way_with_the_total_first_and_the_overdue_key_cell` red (both dates).
- mutation: `Parameter Steps` of `ShortTodayListTest` set to `0 1 2a` -> tier 2 (a) `TestTheRealRecomputeWritesTheDecision...` red ("holds no issue after 20 checks"), and (b) red.
- mutation: `SecondPart` set to the first part's uid -> tier 2 (b) `TestASecondPartShortToday...` red ("with its own issue is not the first record's", "two records of the kind").
- mutation: `Shape.KeyText` renders the key without the own-kind and `Has` checks (`Quit Render(key)`) -> `KeyParamTest` red: the unknown-key, other-kind and no-fallback cases (U-194 condition 1).
- mutation: `short-today.part016.title` deleted from `OcuDocket.Text.ShortToday` -> `test_short_today_catalog` red, named `part='PART016'` (U-194 condition 2).
- mutation: `short-today.subject.fallback` set to "A card is short today" (banned word) -> `test_the_fallback_is_plain_text_that_the_catalog_check_covers` and the every-part test red; `ci/catalogs.py check` reports the key (U-194 condition 3).
- mutation: `"key"` removed from the kinds `_Check.parameters` accepts -> `test_items.test_a_key_of_the_kind_is_a_stored_parameter_in_every_place_a_parameter_goes` red.
- mutation: the supplier cell written as the supplier uid -> `test_each_row_holds_the_supplier_name_the_ship_date_the_units_and_the_engines_estimated_arrival` red (both dates).
- mutation (rewritten test, code review): the requested-date fallback in `_worked` changed from `or as_of` to `or "0000-00-00"` (a blank date sorts first) -> `test_an_order_with_no_requested_ship_date_sorts_as_the_as_of_date_in_both_packs` red (the blank-date figures differ from the as-of-date figures).
- mutation: `max(..., 0)` removed from `_more` -> `test_the_extra_revenue_is_never_below_zero_and_an_equal_or_smaller_by_revenue_ship_recommends_oldest_first` red.
- mutation: the figure-name guard removed from `figures` -> `test_a_part_whose_uid_makes_no_figure_name_is_served_but_has_no_figure` red.
- mutation: `TestWithStep3OffNoRecordOfTheKindIsWritten` with the steps set to `0 1 2a 3` (stack reloaded) -> that test red ("no record of the kind is written").
- mutation (rework 1, [Smoke]): the `CloseWaiting` call removed from the second test of `ShortTodayListTest` -> `SELECT COUNT(*) FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0` reads 0 before and 1 after the class (the open row is `short-today__PART001`'s, still 1 after 95 s); with it restored the count reads 0 before, 0 after, and 0 after 95 s (the count is read the way `ci/tier.sh` reads it, one class per call on one stack; Quiet removed and `AwaitTask` removed were measured earlier in the same pass: 2 shipping-rule analyses and 2 short-today analyses open).
- mutation M9 (rework 1, [Smoke]; re-measured at the rework re-review on the class as shipped, with `AwaitTask`, `CloseWaiting` and the closed-status assertion in place): the `QuietFixture.Quiet` call removed from `ShortTodayListTest.OnBeforeOneTest` -> NOT red: 3 of 3 passed, and the count read as `ci/tier.sh` reads it was 0 before, 0 right after and 0 after 90 s (stack `r231`, one class per call). Once `Pass` waits for the kind's issue (`AwaitTask`), the shipping rule issue that the same reconcile raises has reached its task too, and `ShippingRuleCase.Clean`'s `ClearIssues` closes it. `Quiet` stays as a guard, as in `ShortTodayPlanTest` and `StopBuyingPlanTest`, but this class run on a fresh stack does not pin it. (An earlier draft without `AwaitTask` and `CloseWaiting` measured 0 before and 2 `shipping-rule__all` after, still 2 after 100 s, on stack `s231`.)
- mutation M10 (rework 1, [Smoke]; re-measured at the rework re-review on the class as shipped): the `AwaitTask` call removed from `Pass` -> `TestASecondPartShortTodayGetsItsOwnRecordAndIssueWhileTheFirstStaysSettled` red at "the first issue waits on its workflow task and is closed" (`CloseWaiting`: "does not wait on its workflow task, so it was not closed") and at "and the product reads it closed"; the count was 0 before and 2 after the class, still 2 after 90 s: `short-today__PART001` and `short-today__PART016` (stack `r231`, one class per call).

**QA stage (2026-12-11): matrix-row mutations added** (each applied, red observed, reverted; `git status --short` showed only the lead's cycle-log change before and after). No test file was created or changed (QA); the implement stage's tests cover every AC and matrix row.
- mutation: `_by_revenue` key without the requested date -> `PackTest.test_the_same_revenue_per_unit_ships_the_older_requested_date_first` red ("Same revenue per unit").
- mutation: `_oldest_first` key `(requested, order, uid)` to `(requested, uid)` -> `PackTest.test_the_same_requested_date_ships_the_lower_order_uid_then_the_lower_line_uid_under_oldest_first` red ("Same requested date").
- mutation: the `cannot-order` fact dropped from `_candidate` -> `test_the_facts_state_the_stock_the_shipments_and_that_ordering_more_cannot_help` red (Friday and Monday).
- mutation: `_worked` walks `reversed(found["parts"])` -> `EdgeTest.test_two_parts_short_give_two_candidates_sorted_by_part_each_with_its_own_uid` red ("Two parts short").
- mutation: a stated figure literal (`STATED = "6733.69"`) added to `short_today.py` -> `test_reference_figures.test_no_source_file_states_a_figure_of_the_expected_files_outside_the_examples` red (the watched owner `SHORT_TODAY`).
- mutation: `expected/supplied/2026-12-14/short-today.json` `by-revenue.ship-value` 8898.30 to 8898.31 -> `MondayTest.test_every_figure_of_the_kind_equals_the_expected_file` and `MondayTest.test_the_options_ships_waits_revenue_and_labels` red (Monday).
- mutation: `{more}` removed from `short-today.option.by-revenue.reason` -> `test_short_today_catalog` `test_the_reason_holds_the_extra_revenue_of_the_item` and the placeholder test red.
- mutation: `issue.name` text over 128 characters -> `test_short_today_catalog` `test_the_issue_name_and_counted_text_fit_a_product_field_and_the_analysis_text_fits_the_analysis` red.
- mutation: `{ship} ship` to `{ship} will ship` in the by-revenue short form -> `test_short_today_catalog` `test_the_title_and_the_short_forms_are_the_quoted_words` red.
- mutation: `short-today.json` moved aside in the installed `expected/` folder of a throwaway stack (put back, read back) -> `OcuDocket.Test.Ops.FigureGateTest.TestThePackageHoldsNoExpectedFileButTheEngineFiles` red (the granted edit).
- QA results: tier 1 loop (`python3.12 -B -m unittest tests.test_short_today tests.test_short_today_catalog tests.test_reference_figures tests.test_plugins tests.test_candidates tests.test_items`, from `python/`; the spec's `-I` form cannot import `tests` and python3 here is 3.14) OK, 209 tests; `ci/catalogs.py check` ok; engine, contract, Api, web and release/steps diff empty. Tier 2 on one throwaway stack (`q231`, torn down, no `ocd-epic-23` project left), one class per call, all passed with totals equal to their Test methods: `KeyParamTest` (4), `KeyCellTest` (3), `ShapeTest` (32), `ShortTodayListTest` (3), `StopBuyingListTest` (3), `FigureGateTest` (3) (F-15, final tree).

**Code review (2026-12-11): mutations.** Each was applied, the test went red, and the change was reverted. Backups were copied back from the scratchpad, and afterwards `git status --short`, `git diff --stat` and the md5 of each mutated file matched their values from before.
- mutation M1: `_worked` passes `None` in place of `stop_buying._minimum(context)` -> `EdgeTest.test_the_minimum_days_of_the_settings_decide_the_parts_and_on_hand_and_shippable_are_each_the_engines` red.
- mutation M2: `on_hand` taken as `each["shippable"]` -> the same test red (PART003, 004, 005, 008, 010, 011, 012).
- mutation M3: `{onHand}` and `{shippable}` swapped in `short-today.fact.stock` -> `test_short_today_catalog.test_the_stock_fact_names_on_hand_and_shippable_each_in_its_place` red; the 70/70 Friday test alone stays green.
- mutation M4: the no-requested-date line above.
- mutation M5: `expected/supplied/2026-12-11/step-2a-engine.json` `decision-order.short-today.money-at-risk` 499.90 to 499.91 -> `FridayTest.test_the_engine_files_decision_order_inputs_agree_with_the_item` red.
- mutation M6: `_shipments` skip test put back to `not any(line["part"] == part ...)` -> `EdgeTest.test_a_shipment_whose_lines_of_the_part_hold_no_units_is_not_on_the_way_with_it` red.
- mutation M7 (U-194 condition 1, the `items.py` part): `self.key(field, value["key"])` removed from `_Check.typed` -> `test_items.test_a_key_parameter_of_another_kind_of_two_segments_or_a_text_is_refused` red ("another kind"), with the key-cell refusal test.
- mutation M8 (last AC): one blank line appended to `contract/codes.json` -> `git diff --stat -- python/ocudocket/engine contract src/OcuDocket/Api web release/steps` lists `contract/codes.json | 1 +` (red); empty again after the restore.
- Results after the review patches: `bash ci/tests/python-unit.test.sh` PASS, 1372 tests (no FAIL or ERROR line). `bash ci/static-checks.sh` rc 0, no FAIL line. The tier 1 loop (`python3.12 -B -m unittest`, from `python/`, six modules) OK, 214 tests. The engine, contract, Api, web and release/steps diff is empty. Tier 2 on one throwaway stack (`r231`), one class per call: `KeyParamTest` 4 of 4 passed and `ShortTodayListTest` 3 of 3 passed, including the new cube-rebuild assertion. The stack was torn down, and `docker compose ls -a | grep ocd-epic-23` is empty.

**Footprint extensions (outside Epic 23's footprint; none contended):** `python/ocudocket/items.py`, `python/tests/test_items.py`, `src/OcuDocket/Flow/Shape.cls`, `python/tests/test_reference_figures.py`, and the granted edit of the held `src/OcuDocket/Test/Ops/FigureGateTest.cls` (U-177). New `src/OcuDocket/Test/Flow/KeyParamTest.cls` is a test file for the Shape change.

**Decided in implement.**
1. `short-today.<part>.recommended` is the productNumber of the recommended option (1 or 2, an integer). A text value (`by-revenue`) would be a watched text figure of `test_reference_figures`, which no source line may state, and the option ids are the kind's own words.
2. The count of the shipments on the way is a `short-today.shipment` count (so the unit exists in the catalog and an item with one shipment reads "1 shipment"); the part's stock and need are numbers, so no per-part count unit is used.
3. `more` (by-revenue's extra revenue) is never below 0.00; when oldest first is recommended it reads 0.00 and by-revenue's reason is not served.
4. The minimum days come from the context (`stop_buying._minimum`), the engine default (21) when the context holds none; the step 3 engine file uses the default.
5. `ShortTodayListTest` lists the record with `ListNow` after a real reconcile has recorded its issueUid (the reconcile loop of `Pass`), so the test does not wait for the product's analysis to end.

**Mutations to record (Rule 19), one per AC, during implement:**
- Drop the order-uid tie-break: oldest first gives $444.90, and `test_short_today` goes red.
- Swap the `recommended` comparison: the options test goes red.
- Make the walk stop at the first miss: the "line too big" case goes red.
- Leave the key cell out: the rows test goes red.
- Set step `0 1 2a`: tier 2 (a) goes red.
- Write the second part's uid as PART001's: DW-420 (b) goes red.
- Render K in `KeyText` without the `Has` and kind checks: `KeyParamTest`'s unknown-key and other-kind cases go red (U-194 condition 1).
- Delete `short-today.part016.title` from the catalog: the every-part case of `test_short_today_catalog` goes red and names PART016 (U-194 condition 2).
- Put a banned word in `short-today.subject.fallback`: `ci/catalogs.py check` and the catalog test go red (U-194 condition 3).

## Auto Run Result

Status: done
Blocking condition: none

**Rework 1 ([Smoke]), 2026-12-11 (covers this pass only).** `ShortTodayListTest` now leaves no analysis waiting: each test keeps the shipping rule decision quiet (`QuietFixture.Quiet`), `Pass` waits until the issue waits on its workflow task (`AwaitTask`), and the second test closes the first, settled issue with `Issues.CloseOne` (`CloseWaiting`) and asserts the product reads it closed. The one file changed is `src/OcuDocket/Test/Flow/ShortTodayListTest.cls`. Listing the other kind's record, as the item suggested, does not help here: `Pass` raises the issue before any listing, and `ClearIssues` closes only an issue that already waits on its task.

**Review:** 15 findings from four layers (the intent-alignment layer reported none). Patched: the vacuous close assertion (medium), the missing `mutation:` lines for `Quiet` and `AwaitTask` (medium, recorded as M9 and M10), the `Hang` after the last check, the comment wording. Rejected with reasons in the triage log: the repeated predicate (low), terminal-state early quit (low), unreadable-table guard (low), the settled-record reconcile worry (low), the runtime note (low), and four false claims. Deferred: none.

**Follow-up review recommended:** false (no high patched; two medium patches, both in the test class and the spec).

**Verification:** one throwaway stack `s231`, torn down (`docker compose ls -a | grep ocd-epic-23` empty): `OcuDocket.Test.Flow.ShortTodayListTest` 3 of 3 passed; `SELECT COUNT(*) AS n FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0` read 0 before, 0 right after the class and 0 after 90 s. Mutation lines in `## Verification` (rework 1, M9, M10) each show the count above before. `bash ci/static-checks.sh` rc 0; the engine, contract, Api, web and release/steps diff is empty. No `expected/` file changed (F-15 not triggered); Python unit and the other tier 2 classes are the lead's and are untouched by this pass.

**Footprint extensions:** none in this pass (the story's earlier ones stand).

**Residual risks:** `ShortTodayListTest` now takes about 160 s (two `Pass` waits for the product's analysis). The predicate "waits on its workflow task and holds the task" is repeated at five sites; a shared helper belongs to `IssueKpiFixture`, outside this story. Flakes seen: none.

**Earlier pass (implement, 2026-12-11):**

**Summary:** The short today kind (`python/ocudocket/kinds/short_today.py`), its catalog `OcuDocket.Text.ShortToday`, the KPI declaration `OcuDocket.Ops.ShortTodayKpi`, the two expected files, the own-kind key parameter (`items.py`, `Flow/Shape.cls` `KeyText`) and tier 1 and tier 2 tests. No engine, contract, Api or web file changed.

**Review:** 25 findings from four layers. Patched: figures for a non-key part uid, the lots put-back on error in `ShortTodayListTest`, a no-requested-date test, a rows-cell test, a clamp test, a renamed test, the step-3-off mutation line. Deferred: none. The rest were rejected with their reasons in the triage log.

**Follow-up review recommended:** false (no high patched, three medium patches, all in tests or a guard).

**Verification:** `python3 -B -m unittest` of the six listed modules OK (204 plus the new tests); `ci/tests/python-unit.test.sh` rc 0 (1367 tests); `ci/static-checks.sh` rc 0; the engine, contract, Api, web and release/steps diff is empty; `ShortTodayListTest` passed on the stack (a Try/Catch edit made after the other tier 2 classes had passed; the other tier 2 classes ran before the patch and the patch touches only that class); stack torn down.

**Footprint extensions:** `python/ocudocket/items.py`, `python/tests/test_items.py`, `src/OcuDocket/Flow/Shape.cls`, `python/tests/test_reference_figures.py`, and the granted `src/OcuDocket/Test/Ops/FigureGateTest.cls`; new `src/OcuDocket/Test/Flow/KeyParamTest.cls`.

**Residual risks:** DW-570 is Story 23.2's; flakes seen: none.
