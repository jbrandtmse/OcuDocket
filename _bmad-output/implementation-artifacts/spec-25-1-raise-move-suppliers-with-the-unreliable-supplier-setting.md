---
title: 'Story 25.1: Raise "move suppliers" with the unreliable-supplier setting'
type: 'feature'
created: '2026-12-11'
status: 'done'
baseline_revision: 'c27ce355b4a55dd2945d478f2b4cde793994b287'
review_loop_iteration: 0
followup_review_recommended: false
baseline_commit: 'c27ce355b4a55dd2945d478f2b4cde793994b287'
context:
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-1, AD-2, AD-3, AD-4, AD-6, AD-15, AD-17, AD-22, AD-23, AD-27, AD-28; Conventions rows "Items of step 2a", "Catalogs", "Expected answers", "Settings" only)'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-23-1-raise-short-today-with-its-two-packing-options.md (the sibling story: its Code Map, Tasks and Verification only)'
warnings: ['oversized']
deferred:
  - summary: >-
      The recommended option's reason (and keep's reason) says the other lines' lateness creates no short part, but only the risk note switches to its shorter form when the lateness probe finds a new short part.
    evidence: |-
      option.move-short.reason is one fixed sentence (the lead's U-204 content). On the supplied data lateness.new-short is 0, so nothing shown is wrong today. On other data (a 48-day late shipment) the note drops its clause while the reason still makes the claim; and when allLate equals late, or every line is for a short part, the "fewer lines late" and "the other {otherLines} lines" clauses read oddly. A fix adds a reason variant (public text, veto window) and changes content the lead ruled, so it is not a patch.
    location: >-
      src/OcuDocket/Text/MoveSuppliers.cls (option.move-short.reason), python/ocudocket/kinds/move_suppliers.py:_option
    severity: medium
---

<intent-contract>

## Intent

**Problem:** Step 3 has its engine (Epic 22) and its first kind (short today), but nothing tells Sam that 80 purchase order lines on order sit with two suppliers that deliver late about a third of the time, and the last of the seven settings, "On-time share below which a supplier is unreliable", does not exist.

**Approach:** Add the kind files only (AD-2, AD-28): the module `python/ocudocket/kinds/move_suppliers.py` (`KIND = "move-suppliers"`, `STEP = "3"`, `detect`, `figures`; `plan` is Story 25.2's), its catalog `OcuDocket.Text.MoveSuppliers`, its KPI declaration `OcuDocket.Ops.MoveSuppliersKpi`, the setting declaration `OcuDocket.Ops.UnreliableShareSetting` (an `OcuSetting` record `unreliable-share` = `75`, step `3`), `expected/supplied/<date>/move-suppliers.json` for December 11 and 14, and tier 1 and tier 2 tests. Every shared quantity comes from `python/ocudocket/engine/`.

## Boundaries & Constraints

**Always:**
- One candidate, uid `move-suppliers__all` (subject `all`). The lines are `deliveries.on_order(purchase_orders, purchase_order_lines, supply_shipments)` whose purchase order's supplier is unreliable. The supplier, the requested ship date and the status of an order come from `stop_buying._orders` and `stop_buying._ship_day` (imported, Rule 2).
- A supplier is unreliable when `onTime / delivered` of `deliveries.on_time_share` is below the setting `unreliable-share` over 100. The comparison uses the two raw counts as an exact fraction, never the rounded `share`. A supplier with nothing delivered is never unreliable. The setting comes from `context["settings"]["unreliable-share"]`: a whole number 0 to 100 as text, `75` when missing or blank, ValueError naming the key otherwise (the shape of `stop_buying._minimum`).
- The supplier a moved line goes to is `ordering.supplier_choice(on_time_share)`. The short parts are `supply.supply(tables, as_of, horizon, minimum)["short"]`. The parts short today are `today.parts_short_today(tables, as_of, minimum)["parts"]`. The minimum days come from `stop_buying._minimum(context)`. Values are `stock.value_of` at `stock.unit_prices`. Units are whole (U-200: no tolerance, no rounding of units). Money is a two-place decimal string at every boundary.
- Deadline: the earliest requested ship date of the lines that is after the as-of date. Money at risk: the value of all the lines.
- Options, each with params `lines`, `units`, `value`, `late` and `to` (the chosen supplier's name key):
  - `move-short` (productNumber 1, `recommended`): the lines whose part is a short part or a part short today. Amount: their value.
  - `move-all` (productNumber 2): every line. Amount: their value.
  - `keep` (productNumber 3, `leave-as-is`): moves nothing. Amount `None`, no effect.
  - The two move options carry one effect line, `move-suppliers.effect.on-order`: the value on order with unreliable suppliers before and after the move.
- Lines expected late, for each option: over every line, one minus `onTime / delivered` of the supplier the line ends up with (the chosen supplier for a moved line, its own supplier otherwise). The values are added up exactly and rounded half up (`stop_buying._whole`).
- The lateness clause of the risk note is worked, not assumed. The worst lateness on record is the most whole days a delivered supplier shipment arrived after its requested delivery date, over all suppliers. The kind delays the requested delivery date of every purchase order of an unreliable supplier, and every line's own requested delivery date where one is recorded, by that many days. It runs `supply.supply` on those tables. When the short parts are unchanged, the clause is shown; otherwise only the first half of the note is.
- Suppliers are named only through key parameters `move-suppliers.<supplier uid lowercase>.name` (U-194, the precedent of Epic 24's `order-short-parts.sup-000n.name`). The catalog holds a name for every supplier of the supplied dataset. An unknown or wrong-kind key falls back to `move-suppliers.subject.fallback` in Shape and is never shown raw.
- Every sentence comes from `OcuDocket.Text.MoveSuppliers` (AD-15). The word "unreliable" is in no catalog entry outside `move-suppliers.*`, and the on-time tile (`OcuDocket.Text.OnTime`) is not edited (UX-DR79). Constant SQL (U-130) in any new ObjectScript. US spellings.

**Never:**
- No function and no edit under `python/ocudocket/engine/` (AD-4; Story 25.1's AC). If a quantity is missing there, stop: `intent gap: engine function missing`.
- Nothing in `contract/`, `src/OcuDocket/Api/` or `web/` (AD-28; the AC says so). No `plan`, no `.result` key and no README part: those are Story 25.2's. No change to `OcuDocket.Text.Settings`.
- Do not edit a held file (`held-files.txt`) unless a grant under `## Design Notes` says it was given.
- Do not change an AC figure or any data to fit a measurement.
- No figure in `move-suppliers.json` that another file owns: the on-time counts (`step-1-engine.json`, `on-time.<sup>.*`), the supplier choice and the short-today parts (`step-3-engine.json`).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Friday | supplied, as of 2026-12-11, settings `{}` | One candidate `move-suppliers__all`. It names SUP-0002 (186 of 292) and SUP-0005 (159 of 267), and no other supplier. Deadline 2026-12-12, money at risk 131166.50, 16 lines past their ship date. `move-short` (recommended): 12 lines, 2,302 units, 8233.00, late 26 (PART001 4/1,063/2657.50; PART004 8/1,239/5575.50). `move-all`: 80, 20,668, 131166.50, late 2. `keep`: late 30. Effect on order 131166.50 to 122933.50 or 0.00. Lateness 6 days, no new short part | No error |
| Monday | as of 2026-12-14 | The same figures, except deadline 2026-12-15 and 24 lines past their ship date | No error |
| Setting 60 | `unreliable-share` = `60` | Only SUP-0005 is named: 32 lines | No error |
| Setting 55 | `55` | `detect` returns `[]`, and `figures` returns `{}` | No error |
| Bad setting | `abc`, `-1`, `101`, `7.5` | ValueError naming `unreliable-share` | Raised |
| Share edge | a supplier at exactly 75% (3 of 4), and one at 74.975% (2,999 of 4,000; rounded share 75.0) | The first is not unreliable, and the second is | No error |
| Nothing short with them | tables changed so no line of an unreliable supplier is for a short part or a part short today | `move-short` is left out, and `keep` carries `recommended` and `leave-as-is` | No error |
| No better supplier | the supplier choice is None or itself unreliable | `[]` | No error |
| No ship date after the as-of date | every line's requested ship date is on or before the as-of date | The deadline is the as-of date | No error |
| Late enough to matter | a delivered shipment made 48 days late | The risk note loses its lateness clause, and `lateness.new-short` is 1 or more | No error |
| Step 3 off | steps `0 1 2a` | The scan does not list the kind, and no record and no setting are written | No error |

</intent-contract>

## Code Map

- `python/ocudocket/engine/deliveries.py:79,101,120,142,147` -- `purchase_orders`, `purchase_order_lines`, `on_order` (lines `{uid, order, part, units, requested}`; `requested` is the line's own delivery date, else the order's), `suppliers`, `on_time_share` (`{sup: {delivered, onTime, share}}`; share rounded, do not compare it). `supply_shipments` L43 (delivered, requested dates for the lateness).
- `python/ocudocket/engine/ordering.py:59` `supplier_choice(shares)` -- SUP-0006 on the supplied dataset (measured).
- `python/ocudocket/engine/supply.py:124` `supply(tables, as_of, horizon, minimum)` -- `["short"]` = the short parts (FR-16): PART004, PART008 on both dates.
- `python/ocudocket/engine/today.py:24` `parts_short_today` -- PART001 on both dates.
- `python/ocudocket/engine/stock.py:91,163` -- `unit_prices`, `value_of`.
- `python/ocudocket/kinds/stop_buying.py` -- `_minimum` L73 (the setting-parse shape), `_ship_day` L83, `_orders` L89 (the purchase order's `SupplierId`, `RequestShipDate`, `Status`), `_names` L96, `_money`, `_whole`, `_rows`/`_options` (the line rows and the effect line pattern, `changedBy`).
- `python/ocudocket/kinds/short_today.py` -- the step 3 sibling: module doc style, key parameters (`_words`), `figures` naming with `FIGURE_NAME`.
- `origin/OCD-epic24:python/ocudocket/kinds/order_short_parts.py` and `src/OcuDocket/Text/OrderShortParts.cls` -- READ ONLY (`git show`): the supplier name keys `order-short-parts.sup-000n.name` and their fallback.
- `python/ocudocket/items.py:1-84` -- the item interface; a parameter (item, fact or option) may hold `{"key": ...}` of the kind.
- `src/OcuDocket/Flow/Shape.cls` -- `OptionsOf` L696 (name, effect, amount, agree, progress, reason for the recommended option, notes, all rendered with the option's params over the item's), facts L670, `KeyText` (the U-194 fallback).
- `src/OcuDocket/Ops/SettingDeclaration.cls` -- `Key`, `Default`, `Place`, `CatalogKeys`, `Apply` L43 (keeps an existing record), `Shown` L69 (`<stem>.value` with `Formatter.Number`).
- `src/OcuDocket/Ops/HumidityThresholdSetting.cls`, `LargeAmountSetting.cls` -- the setting siblings. `origin/OCD-epic27:src/OcuDocket/Ops/SoftGoodsCategoriesSetting.cls` (READ ONLY) -- the precedent for `CatalogKeys` in the kind's own catalog.
- `src/OcuDocket/Api/Settings.cls:41-85` -- lists the loaded declarations by `Place`: `{id, name, value: Shown, affects, changeable}`. `web/src/app/settings/settings-panel.component.html:22` shows `settings.row.fixed` ("Set at install") for a row that is not changeable. `contract/settings.json:125` already holds the row's example. `Core/Context.cls:87` passes each record's `settingValue` text to `context["settings"]`. `Ops/Figures.cls:82` passes the declared defaults at install.
- `src/OcuDocket/Ops/ShortTodayKpi.cls`, `src/OcuDocket/Text/ShortToday.cls` -- the KPI and catalog pattern. `ci/steps.py:16-20,183` needs exactly one `CandidateKpiDeclaration` with `KindId="move-suppliers"` and `Step="3"`.
- `src/OcuDocket/Test/Flow/ShortTodayListTest.cls` (HELD; read only) and `src/OcuDocket/Test/Api/ShippingRuleCase.cls` -- the tier 2 list test model (`Steps`, `QuietStopBuying`, `RealUids`, `Clean`, `Raise`, `QuietFixture.Quiet`, `AwaitTask`/`Waits`, `CloseWaiting`).
- `src/OcuDocket/Test/Product/SettingDeclarationTest.cls`, `src/OcuDocket/Test/Api/SettingsAreaTest.cls:296` and `origin/OCD-epic27:src/OcuDocket/Test/Ops/SoftGoodsSettingTest.cls` (READ ONLY) -- the setting test model.
- `python/tests/test_short_today.py`, `test_short_today_catalog.py`, `test_stop_buying_catalog.py` -- tier 1 patterns (`tables()`, `context()`, `figures_of`, `changed`, `keys_of`, `shown`, `rendered`, the `ci/catalogs.py dump` read).
- `expected/supplied/2026-12-11/step-1-engine.json:106-123` -- `on-time.<sup>.delivered|on-time|share`. `step-2a-engine.json:10-11` -- `decision-order.move-suppliers.deadline` 2026-12-12 and `.money-at-risk` 131166.50 (December 11 only). `step-3-engine.json` -- `supplier-choice.supplier` SUP-0006, `short-today.parts` PART001.
- `src/OcuDocket/Test/Ops/FigureGateTest.cls:26-35,50` (HELD) and `python/tests/test_reference_figures.py:19,26-27,236` (HELD) -- see the grants under `## Design Notes`.

## Tasks & Acceptance

**Execution:**
- [x] `python/ocudocket/kinds/move_suppliers.py` -- new. Write a module doc in the siblings' style that states the rules of the Boundaries. Functions: `detect(tables, context, readings)` and `figures(tables, context)`, with private `_share(context)`, `_worked(tables, context)` (one pass over the tables, giving the lines, the suppliers, the chosen supplier, the short sets, the option sets and the lateness), `_late(lines, moved, shares, chosen)`, `_lateness(tables, as_of, horizon, minimum, unreliable)`, `_rows`, `_options`.
  - Facts, in order:
    - one `move-suppliers.fact.supplier` for each unreliable supplier, in uid order, with params `supplier` (key), `onTime` and `delivered` (numbers);
    - `move-suppliers.fact.on-order`, with notes `note.price`, `note.can-move` and `note.risk` (or `note.risk-only` when the lateness clause does not hold);
    - `move-suppliers.fact.to`, with params `to` (key), `toOnTime` and `toDelivered`.
  - Item params: `lines`, `units`, `value`, `past` (the lines past their requested ship date, as a count).
  - Rows: the total row, then one row for each line, sorted by requested ship date, part and line uid. The columns are `col.part`, `col.supplier`, `col.ship`, `col.units` and `col.value`, with `main` = 4. The cells are text names (`stop_buying._names`), a date, a count and money. `changedBy` is `["move-short", "move-all"]` for a line that `move-short` moves, otherwise `["move-all"]`.
  - Each option has its note: `note.move-short`, `note.move-all` or `note.keep`.
  - Supplier keys come from a `_supplier_key(uid)` modeled on `short_today._words`. A uid that is not a key segment passes `move-suppliers.subject.fallback`.
- [x] `src/OcuDocket/Text/MoveSuppliers.cls` -- new catalog, `Prefix = "move-suppliers"`, `Step = "3"`, with a class doc in the siblings' style. It holds:
  - every key the Friday item names: `issue.name` (allow `issue`), `issue.counted`, `issue.text`, `decision.title` = "Move orders away from unreliable suppliers", `rows.label`/`.hide`, the facts, the notes, `effect.on-order`, `col.*`, `line.one|many` and `unit.one|many`;
  - `option.<id>.{name,agree,progress,record}` for all three options, and `.short` and `.reason` for `move-short`. `option.move-short.short` = "Move {lines}: {value}";
  - `sup-0001.name` through `sup-0006.name` (the supplier table's names), and `subject.fallback`;
  - the setting's `setting.name` = "On-time share below which a supplier is unreliable", `setting.affects` = "The suppliers that count as unreliable" and `setting.value` = "{value}%".
  - Texts not fixed by the UX or the PRD are as proposed under Decided in-stage 11.
- [x] [Lead U-204] `option.move-short.reason` and the recommended option's params: the reason states the three points of the Lead rulings (U-204's condition) with the params `late`, `allLate`, `otherLines`, `value` and `allValue` set by `move_suppliers.py` on the recommended option; pinned word for word in `test_move_suppliers_catalog.py` and by its params in `test_move_suppliers.py`.
- [x] `src/OcuDocket/Ops/MoveSuppliersKpi.cls` -- new: `Extends OcuDocket.Ops.CandidateKpiDeclaration`, `Parameter Step = "3"`, `Parameter KindId = "move-suppliers"`. The doc follows `ShortTodayKpi`.
- [x] `src/OcuDocket/Ops/UnreliableShareSetting.cls` -- new: `Extends OcuDocket.Ops.SettingDeclaration`, `Step = "3"`, `Key = "unreliable-share"`, `Default = "75"`, `Place = 7`, `CatalogKeys = "move-suppliers.setting"`. No `Shown` override: the base `Shown` with `.value` "{value}%" gives "75%". The class doc says what the value is, who reads it (`move_suppliers.py` through the context) and that it is set at install.
- [x] `expected/supplied/2026-12-11/move-suppliers.json`, `expected/supplied/2026-12-14/move-suppliers.json` -- new, authored from `figures()` after checking every value against the measured table. The names, under `move-suppliers.`, are:
  - `unreliable` ("SUP-0002 SUP-0005"), `deadline`, `money-at-risk`, `past.lines`, `recommended` (1);
  - `move-short.lines|units|value|late`, `move-short.<part lowercase>.lines|units|value` for each part it moves, `move-all.lines|units|value|late` and `keep.late`;
  - `lateness.days` and `lateness.new-short`.
- [x] `python/tests/test_move_suppliers.py` -- new, modeled on `test_short_today.py`. Read every stated figure from `expected/` (`move-suppliers`, `step-1-engine`, `step-2a-engine`, `step-3-engine`); copy none. Cover every matrix row on both dates, except "Step 3 off", which runs at tier 2. Also test:
  - the named suppliers' on-time counts equal `step-1-engine.json`'s, and every other supplier there is at or above 75%;
  - the deadline and money at risk equal `step-2a-engine.json`'s `decision-order.move-suppliers.*` (December 11);
  - each option's `late` equals a line-by-line sum the test works from `deliveries.on_time_share` and `ordering.supplier_choice`;
  - the `move-short` lines are exactly the lines whose part is in `supply.supply(...)["short"]` or `today.parts_short_today(...)["parts"]`;
  - the worst-lateness claim (Design Notes, Decided 8);
  - the rows (total first, 80 rows, order, `changedBy`, the main cell equal to the money at risk);
  - the scan lists the kind only with `3` on, and `plugins.detect` accepts the candidate;
  - the kind's default share equals the `Parameter Default` read from `src/OcuDocket/Ops/UnreliableShareSetting.cls`;
  - the two dates' files are equal except `deadline` and `past.lines`.
- [x] `python/tests/test_move_suppliers_catalog.py` -- new, modeled on `test_short_today_catalog.py`:
  - the catalog holds exactly the keys the Friday item names, every supplier's name key, `subject.fallback` and the three setting keys;
  - the title and the short form "Move 12 lines: $8,233.00" render word for word, and so do the three notes of the AC and the setting's name, affects line and value ("75%");
  - every supplier of the dataset's supplier table (read from the data) renders its own name, and `SUP-9999` renders the fallback;
  - every placeholder is a parameter, and every parameter is used;
  - field sizes are those of `test_short_today_catalog`;
  - across every catalog (`ci/catalogs.py dump`), "unreliable" appears only in `move-suppliers.*` entries, and `ontime.*` holds none.
- [x] `src/OcuDocket/Test/Ops/UnreliableShareSettingTest.cls` -- new tier 2 class, modeled on `SoftGoodsSettingTest` (Epic 27, read only) and `SettingDeclarationTest`, with steps on `0 1 2a 3` and off `0 1 2a`. Its tests:
  - the settings rank creates the record `unreliable-share` = `75`;
  - a changed value survives a second run, and there is exactly one record;
  - with step 3 off the class is not loaded and no record is made;
  - exactly one compiled declaration holds the key, and its step is `3`;
  - `OcuDocket.Api.Settings` lists the row `{id: "unreliable-share", name, value: "75%", affects: "The suppliers that count as unreliable", changeable: false}` last, after `large-amount`, and only with step 3 on.
  - It puts back the steps and the records it changed.
- [x] `src/OcuDocket/Test/Flow/MoveSuppliersListTest.cls` -- new tier 2 class, extending `OcuDocket.Test.Api.ShippingRuleCase` as `ShortTodayListTest` does. Steps `0 1 2a 3`, then `Installer.RunDeclarations()`. `QuietStopBuying = 1`. Each test quiets `shipping-rule__all` and `short-today__PART001` with `QuietFixture.Quiet`, listed in one parameter `QuietUids` so that a later step 3 kind is one more entry. `RealUids` adds `move-suppliers__all`. Restore removes MoveSuppliersKpi and the setting record when the product did not hold them. `Pass` waits for the issue's workflow task (`AwaitTask`), as the sibling does. Its tests:
  - (a) The real recompute writes `move-suppliers__all` open and listed, with an `issueUid`. The served item (`Flow.Shape`, as the decisions list reads it) has the title "Move orders away from unreliable suppliers", the recommended short form "Move 12 lines: $8,233.00", money at risk 131166.50 and deadline 2026-12-12. Its facts name "Golden Oven Bakery" with 186 and 292 and "Prairie Crunch Snacks" with 159 and 267. The amounts are 8233.00, 131166.50 and none, and `move-all` asks first while `move-short` does not.
  - (b) With the record `unreliable-share` set to `60` through the data API (read back, #50), the recompute names only "Prairie Crunch Snacks". The record is then put back and read back.
  - (c) With steps `0 1 2a`, no move-suppliers record is written.
- [x] CONDITIONAL on grant G-1: `src/OcuDocket/Test/Ops/FigureGateTest.cls` -- the edit under Design Notes.
- [x] CONDITIONAL on grant G-2: `python/tests/test_reference_figures.py` -- the edit under Design Notes.
- [x] (not needed: the measurement under Design Notes, Implement stage, shows no growth and no failure) CONDITIONAL on grant G-3 and on the measurement it names: `src/OcuDocket/Test/Flow/ShortTodayListTest.cls`, `src/OcuDocket/Test/Flow/ShortTodayPlanTest.cls` -- the edits under Design Notes.

**Acceptance Criteria:**
- Given step 3 on and the installer's declarations run, when the settings rank runs twice and `GET` settings is read (`OcuDocket.Api.Settings`, the rows the Settings view renders as served), then one record `unreliable-share` = `75` exists, a changed value is kept, and the row reads "On-time share below which a supplier is unreliable", "75%", "The suppliers that count as unreliable", not changeable (the view's "Set at install"), listed last. With step 3 off there is no row and no record (UX-DR105, FR-33).
- Given the supplied dataset as of December 11, when `detect` runs (tier 1), then it returns exactly one candidate `move-suppliers__all`. It names SUP-0002 (186 of 292) and SUP-0005 (159 of 267) and no other supplier. Its deadline is 2026-12-12 and its money at risk 131166.50, each equal to `expected/` and to `step-2a-engine.json`'s decision-order inputs.
- Given that candidate's options, when they are read, then `move-short` (recommended) moves 12 lines, 2,302 units, 8233.00 and `move-all` 80 lines, 20,668 units, 131166.50, and `keep` moves nothing. The lines expected late (26, 2 and 30) each equal the line-by-line sum of the AC's rule, read from `expected/`.
- Given the notes, when the catalog renders the item, then they say word for word that price and parts are identical across suppliers in the data, that nothing in the data says an order can be moved, and that the move only reduces a risk and closes no shortfall: even without the move, the worst lateness on record creates no new short part. The last clause holds on the data as the engine works it: `lateness.new-short` is 0, and a lateness of 48 days makes it false.
- Given every catalog, when it is scanned, then "unreliable" appears in `move-suppliers.*` entries only, and `OcuDocket.Text.OnTime` is unchanged (UX-DR79).
- Given the catalog, when the item renders, then the title is "Move orders away from unreliable suppliers" and the recommended short form "Move 12 lines: $8,233.00". `MoveSuppliersKpi` is the kind's one KPI declaration (`ci/steps.py`), and both dates' `expected/` files hold the kind's figures, equal except the deadline and the past-lines count.
- Given a tier 2 throwaway stack with step 3 on, when the real recompute runs, then the decision is written, listed with its issue and served with its catalog title and short form. With the setting at 60 only Prairie Crunch Snacks is named (Integration, Rule 1: the recompute, the candidate writer, the reconciler and `Flow.Shape` read the kind; the context reads the setting record).
- Given the change, when `git diff --stat -- python/ocudocket/engine contract src/OcuDocket/Api web src/OcuDocket/Text/OnTime.cls src/OcuDocket/Text/Settings.cls` runs, then it is empty (AD-4, AD-28).

### Review Findings

Code review 1 (2026-12-12; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the lead's DW-620 ruling). Each line: severity / fix-risk / footprint / spec-status.

- [x] [Review][Patch] F1 (DW-620, lead ruling) The recommended option's reason, and keep's, claim that only the lines for short parts can add to a shortfall (and, for move-short, that the other lines' lateness creates no short part) even when the lateness probe finds a new short part; only the risk note switched. Fix: the probe-dependent words become key parameters (`premise`, `lateness`) of the recommended option, with an empty entry when the probe finds a new short part; the supplied-data sentence is unchanged word for word. med / low / in-story / clear [python/ocudocket/kinds/move_suppliers.py:_option, src/OcuDocket/Text/MoveSuppliers.cls]
- [x] [Review][Patch] F7 Seven I/O matrix rows (Setting 60/55, Bad setting, Share edge, Nothing short with them, No better supplier, No ship date after the as-of date) run on December 11 only; the task says both dates. med / low / in-story / clear [python/tests/test_move_suppliers.py:SettingTest,EdgeTest]
- [x] [Review][Patch] F8 `test_a_line_with_no_requested_ship_date_has_an_empty_ship_cell_and_is_not_past` never asserts "not past" (counting an undated line as past, 56 for 8, stays green). med / low / in-story / clear [python/tests/test_move_suppliers.py:EdgeTest]
- [x] [Review][Patch] F19 The 48-day probe asserts `new-short >= 1`, so delaying every supplier instead of the unreliable ones (4 new short parts for 1) stays green. med / low / in-story / clear [python/tests/test_move_suppliers.py:test_a_delivery_made_48_days_late...]
- [x] [Review][Patch] F9 `test_no_line_on_order_with_an_unreliable_supplier_gives_no_candidate` closes every order, so it does not pin the supplier filter. low / low / in-story / clear [python/tests/test_move_suppliers.py:EdgeTest]
- [x] [Review][Patch] F10 The docstrings of `_worked` (a `short` key it does not return) and `_lateness` (omits `same`) state another contract than the code. low / low / in-story / clear [python/ocudocket/kinds/move_suppliers.py]
- [x] [Review][Patch] F11 Tests type in figures that `expected/` holds (68, 80, 16, 24, 2026-12-15, 12, 26, 2, 30, the two supplier uids, SUP-0006's key and 262 of 269, the part list), against the task's "copy none". low / low / in-story / clear [python/tests/test_move_suppliers.py, python/tests/test_move_suppliers_catalog.py]
- [x] [Review][Patch] F13 `MoveSuppliersListTest.Features` repeats `ShippingRuleCase.Features` line for line (dead override). low / low / in-story / clear [src/OcuDocket/Test/Flow/MoveSuppliersListTest.cls:Features]
- [x] [Review][Patch] F16 The two tier 2 classes treat any data API error on the setting record as "no record", so a transient error would make them delete a record the product held. low / low / in-story / clear [src/OcuDocket/Test/Flow/MoveSuppliersListTest.cls:OnBeforeAllTests, src/OcuDocket/Test/Ops/UnreliableShareSettingTest.cls:OnBeforeOneTest]
- [x] [Review][Patch] F20 `test_a_moved_line_goes_to_the_supplier_choice_and_not_to_its_own_supplier` never reads the kind's output, so it stays green under M6. low / low / in-story / clear [python/tests/test_move_suppliers.py]
- [x] [Review][Patch] F21 The row order's tie-break (part, then line uid) is pinned only on the helper `_in_row_order`, not on the served rows. low / low / in-story / clear [python/tests/test_move_suppliers.py:test_the_rows_are_the_lines...]
- [x] [Review][Patch] F22 Vacuous assertions: the SUP-0005 owners set and `len(lines) == 32` in the setting-60 test, and the `owners` equality in the no-ship-date-after test. low / low / in-story / clear [python/tests/test_move_suppliers.py]
- [x] [Review][Patch] F23 AC 7's "setting at 60, only Prairie Crunch Snacks" mutation line (M10) went red on the precondition, not on the clause's own assertions. low / low / in-story / clear (Rule 19, closed in the pass) [src/OcuDocket/Test/Flow/MoveSuppliersListTest.cls]
- [x] [Review][Patch] F24 AC 1's "75%" row value and AC 2's money at risk and on-time counts have no mutation line of their own. low / low / in-story / clear (Rule 19, closed in the pass)
- [x] [Review][Patch] F28 `UnreliableShareSettingTest.OnAfterOneTest` puts the setting record back without reading it back (#50). low / low / in-story / clear [src/OcuDocket/Test/Ops/UnreliableShareSettingTest.cls:OnAfterOneTest]
- [x] [Review][Patch] F29 Tier 2 test (a)'s "no other supplier is named as unreliable" check leaves out SUP-0006 (Ribbon & Box Packaging). low / low / in-story / clear [src/OcuDocket/Test/Flow/MoveSuppliersListTest.cls:TestTheRealRecompute...]
- [x] [Review][Defer] F14 `MoveSuppliersListTest` carries copies of `ShortTodayListTest`'s `Pass`, `Waits`, `AwaitTask`, `Figures`, `StateOf`, `IssueOf` and `Records` (Rule 2; the spec forces the copy because that class is held, and Epic 24's order short parts list test will make a third) [src/OcuDocket/Test/Flow/MoveSuppliersListTest.cls] — deferred: med / med / out-of-footprint (the shared home is a held file) / spec-bound copy; routed owner=burndown (DW-621)
- [x] [Review][Defer] F2 (DW-620 residual) When every line of the unreliable suppliers is for a short part or a part short today, move-short equals move-all, and the reason's "Moving all lines leaves fewer lines late (about X against about X), but the other 0 lines…" is false; that clause holds numbers, so no key parameter can drop it, and `Shape.OptionsOf` (held by Epic 24) serves only `<kind>.option.<id>.reason` [python/ocudocket/kinds/move_suppliers.py:_options] — deferred: low / med / in-story / clear; wontfix-theoretical (measured: on the supplied data, at every setting value and on both dates, at least 28 other lines remain); real with a dataset where `move-short.lines` equals `move-all.lines` (occurrence on DW-620; the lead adjudicates the residual)
- [x] [Review][Defer] F6 `note.move-short` "{to} gets 12 lines (…). About 26 expected late." can read as 26 of the 12 moved lines (26 counts every line) [src/OcuDocket/Text/MoveSuppliers.cls] — deferred: low / low / in-story / owner-ruled text (U-205, Decided 11); wontfix-accepted, reopen_if the owner's veto window or a demo viewer reads the figure as counting the moved lines (DW-622)
- [x] [Review][Defer] F26 The catalog test pins texts the convention does not call Fixed (option names, agree and record texts, column headings, keep's texts, the fallback) word for word ("Tests pin word for word only Fixed strings"); the spec models the test on `test_short_today_catalog.py`, which pins the same [python/tests/test_move_suppliers_catalog.py] — deferred: low / low / in-story / spec-modelled; wontfix-accepted, reopen_if a non-Fixed move-suppliers text changes in the veto window and a word-for-word pin there is the only failure (DW-623)

Rejected:
- F3 (edge) Rounded `late` equal for move-all and move-short makes "fewer lines late" false: false — the supplier choice is not unreliable, so every moved line's expected lateness strictly drops and the exact sum for move-all is always below move-short's when another line exists; only the rounded figures can tie, and never on the supplied data at any setting (measured).
- F4 (blind + edge) The probe delays an overdue or undated line by less than the worst lateness: low, spec-bound — Decided 8 sets the rule (the requested date plus the worst lateness) over the engine's own arrival rule (AD-4), and the stronger reading was measured to hold too; the fix edits the spec.
- F5 (edge) The probe does not delay the unreliable suppliers' shipments on the way: low, spec-bound (Decided 8, last bullet; measured to hold as well); the fix edits the spec.
- F12 (blind) "on time for 1 of 1 deliveries" when a supplier has one delivery: low; counts are in the hundreds in the data, and the fix needs count parameters in lead-ruled text.
- F15 (edge) Two part uids that differ only in case would share per-part figure names: low; part uids are `PARTnnn` from the data, and the fix adds a guard.
- F17 merged into F16 (same root cause).
- F18 (edge) `ShortTodayListTest`/`ShortTodayPlanTest` raise move-suppliers and leave its KPI and setting record: lead ruling G-3 (measured, not applied); the fix edits held files.
- F25 (gap) AC 8 has no test host: false — it is a property of the change; the command ran in this review and printed nothing.
- F27 (auditor) `option.keep.short`/`.reason` have no recorded ruling: the fix is the lead's veto list (spec); keep's texts are listed under "Decided in review" below.
- F30 (auditor) `MoveSuppliersListTest` can leave `ShortTodayKpi` behind: low; `ListsCase.OnBeforeAllTests` cleans at class start, and the fix adds branches.
- F31 (auditor) "Unreliable supplier" is written in the kind, not the engine (AD-4): false — AD-4 prevents two implementations of one quantity; there is one, it classifies suppliers over the engine's on-time counts and a setting, and Decided 2 records the reading.
- F32 (auditor) Unit sums are rounded by `stop_buying._whole`: low; every dataset reader gives whole units (U-200), and the fix adds a guard.
- F33 (review) `_supplier_key` maps a uid such as `ISSUE` or `SETTING` onto another entry of the kind: low; supplier uids are `SUP-nnnn`, and the fix adds a guard.

## Spec Change Log

- 2026-12-12 (lead): U-204 applied (AC "about 5" -> "about 2"; reason sentence per its condition, pinned); U-205 applied (text kept); grants G-1..G-3 confirmed.

## Review Triage Log

### 2026-12-12 - Review pass
- verdicts: 23 findings - high 0, medium 7, low 7, false 9, maybe-false 0
- findings:
  - `[medium]` `[defer]` (Blind 1) The reason of the recommended option claims the other lines' lateness creates no short part while only the risk note follows the lateness probe - the fixed sentence is the lead's U-204 content and a variant is new public text (veto window); true only on data other than the supplied set. Deferred (frontmatter `deferred:`).
  - `[low]` `[reject]` (Blind 2) Tier 1 tests state small figures (12, 26, 80, 68) that `expected/` also holds - the reference-figure harness watches figures of four or more digits, these are the ACs' own numbers, and equality with `expected/` is pinned by `test_every_figure_of_the_kind_equals_the_expected_file`; rewriting every assertion adds no failure that cannot already happen.
  - `[false]` `[reject]` (Blind 3) A line due on the as-of date is neither past nor the deadline - the deadline rule (PRD 4.4, Decided 6) is "after the as-of date" and past is "before"; the matrix row "no ship date after the as-of date" is pinned.
  - `[medium]` `[defer]` (Blind 4) "Fewer lines late" is static text - same root cause as Blind 1 (the lead's fixed reason), deferred with it.
  - `[low]` `[reject]` (Blind 5) `same` and `newShort` could disagree - a later requested delivery date cannot remove a short part, and the spec says the clause shows "when the short parts are unchanged", which is `same`.
  - `[false]` `[reject]` (Blind 6) Status fields contradict - the spec's `status` and `## Auto Run Result` are rewritten at finalize, and the G-3 task line says "not needed".
  - `[medium]` `[defer]` (Edge 1) Every line for a short part makes move-short equal move-all and the reason says "the other 0 lines" - same root cause as Blind 1, deferred with it.
  - `[medium]` `[defer]` (Edge 2) allLate not below late makes "fewer lines late" false - same root cause as Blind 1, deferred with it.
  - `[medium]` `[defer]` (Edge 3) The reason claims no short part while the note drops the clause - same root cause as Blind 1, deferred with it.
  - `[false]` `[reject]` (Edge 4) A line due on the as-of date skipped by the deadline - same as Blind 3.
  - `[false]` `[reject]` (Edge 5) Fractional units rounded per line - units in every dataset reader are whole (U-200); the rounding is `stop_buying._whole`, the sibling's.
  - `[low]` `[reject]` (Edge 6) A part uid with an invalid figure name is skipped - names pass `FIGURE_NAME` like the sibling's, part uids are `PARTnnn`, and the skip is in the module doc.
  - `[low]` `[reject]` (Edge 7) `rows.%Size() - 2` is -1 with one row - the settings area holds more than one row with step 3 on; a failure would be the assertion before it.
  - `[low]` `[reject]` (Edge 8) The held flags are set only when the install has ended - the same shape as the sibling classes; Ready is false otherwise and nothing is created.
  - `[false]` `[reject]` (Edge 9, claim) Default text against numeric - the base class writes the default as text, and `test_the_kinds_default_share_equals_the_default_of_the_declaration` reads it.
  - `[false]` `[reject]` (Edge 10, claim) Units rounded, not rejected - same as Edge 5.
  - `[medium]` `[patch]` (Gap 1) `test_no_figure_name_of_the_kind_is_one_another_file_owns` intersected names that never collide (every name starts with `move-suppliers.`) - patched: the test now requires every name in the kind's file to match the fixed list of names the kind owns; mutation M19 (a restated `supplier-choice` figure) goes red.
  - `[low]` `[patch]` (Gap 2) Mutation lines missing for the KPI, the Monday file, step 3 off at tier 1, the fixed notes and keep - patched: M14 to M18 applied, red observed, reverted, lines written in `## Verification`.
  - `[low]` `[reject]` (Gap 3) The step-off tier 2 test has no positive control in its own method - test (a) of the same class is the control and the same fixtures run before each test.
  - `[medium]` `[defer]` (Gap other 1) The reason text claims what the probe can disprove - same root cause as Blind 1, deferred with it.
  - `[false]` `[reject]` (Gap other 2) The fallback for an unknown supplier is checked through the test's own `shown()` - Shape's fallback is `KeyParamTest`'s subject (Decided 10).
  - `[false]` `[reject]` (Gap other 3) Tier 2 (b) assumes the stored 75 - the class runs the declarations itself in `OnBeforeAllTests`; a leftover would fail, not pass falsely.
  - `[false]` `[reject]` (Gap other 4) Source-text assertions - the dump-based checks in the same tests carry the claim.
- Intent Alignment Auditor: descriptive report, no findings (the diff implements the mixed reading: figures pinned at tier 1, one served slice at tier 2 as the Integration AC asks).

## Design Notes

**Lead rulings (2026-12-12, binding; do not re-open):**
- **U-204 (owner, option A):** the AC now says "move all lines" leaves **about 2** expected late (epics.md 25.1 AC 3 and the PRD addendum section 2.5 table, both AMENDED by the lead). The rule is unchanged: every moved line goes to the engine's supplier choice (SUP-0006); `expected/` records `move-all.late` = 2, `move-short.late` = 26, `keep.late` = 30. Every "about 5" in this spec's Measured table is the pre-answer history.
- **U-204's condition (owner): the decision must still read as sound to Sam.** With "move all" at about 2 late and the recommended option at about 26, the recommended option's reason (`move-suppliers.option.move-short.reason`, shown under the recommended option) must say plainly why it is recommended. The recommendation is PRD 4.4's fixed policy ("Settled"), not a figure comparison: no engine rule picks "move all". The reason states, with numbers from the item's params (never typed into the catalog): (1) only the lines for short parts and parts short today can add to a shortfall; (2) moving all lines leaves fewer lines late (about {allLate} against about {late}), but the other {otherLines} lines are for parts that are not short, so their lateness creates no short part; (3) the recommended option moves {value} of orders, against {allValue} for all lines. The implement stage may tighten the wording, not this content. Pin it: `test_move_suppliers_catalog.py` renders the reason word for word with the Dec 11 params, and `test_move_suppliers.py` asserts its params (`allLate` 2, `late` 26, `otherLines` 68, `value` 8233.00, `allValue` 131166.50) against `expected/` (Rule 19 mutation: drop clause (2) or swap `late`/`allLate`, the test goes red).
- **U-205 (owner): the public text of Decided in-stage 11 is kept as planned.** The implement stage may tighten wording but not content. Every new text goes through the public-text review (US spelling, claims only what the product does). The supplier names come from the dataset unchanged (the catalog's `sup-000n.name` equal the supplier table's names character for character; the catalog test reads them from the data).
- **Grants G-1, G-2, G-3 confirmed by the Planner** (plain unions: whichever of Epics 24, 25 and 27 merges later keeps every entry).

**Measured (plan stage), 2026-12-11.** The figures were measured on the supplied dataset through the CSV reader (`csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())`, horizon 2027-01-31 from the manifest, settings `{}`), with the engine functions exactly as the kind will call them, at tier 1 with no IRIS. The scratch scripts are `<tmp>/claude-501/s/654372888519/scratchpad/e25p/measure.py` and `measure2.py` beside it, run from `python/` with `python3.12 -B`. They are not committed: the tier 1 tests restate each check. Every AC figure holds.

| Figure | AC / addendum | Dec 11 measured | Dec 14 measured |
| --- | --- | --- | --- |
| On-time, `deliveries.on_time_share` | SUP-0002 186/292, SUP-0005 159/267 | SUP-0002 186/292 (63.7), SUP-0005 159/267 (59.6). Others: SUP-0001 287/304 (94.4), SUP-0003 247/276 (89.5), SUP-0004 240/259 (92.7), SUP-0006 262/269 (97.4), all above 75% | same |
| Supplier choice (`ordering.supplier_choice`) | FR-16's supplier | SUP-0006 Ribbon & Box Packaging | same |
| Lines on order with them (`deliveries.on_order`, order `SupplierId`) | 80 lines, 20,668 units, $131,166.50 | 80 (48 SUP-0002, 32 SUP-0005), 20,668, 131166.50 (`stock.value_of`) | same |
| Requested ship date before the as-of date | 16 of 80 | 16 (2 on the day, 62 after) | 24 (3 on the day, 53 after) |
| Deadline (earliest ship date after the as-of date) | December 12 | 2026-12-12 (the earliest overall is 2026-12-04) | 2026-12-15 |
| Short parts (`supply.supply` short) / short today | Santas and Gingerbread / candy canes | PART004, PART008 / PART001 | same |
| `move-short` | 12 lines, 2,302 units, $8,233.00 | 12, 2,302, 8233.00: PART001 4 lines, 1,063, 2657.50; PART004 8, 1,239, 5575.50; no PART008 line | same |
| Expected late `keep` | about 30 | 30.3685 -> 30 | same |
| Expected late `move-short` | not worked (new) | 26.1587 -> 26 | same |
| Expected late `move-all` | about 5 | 2.0818 -> 2 | same |
| Worst lateness on record (delivered minus requested) | n/a | 6 days (SUP-0002, 0003, 0004 and 0005 each 6, SUP-0001 5, SUP-0006 3) | same |
| Short parts with the lines of unreliable suppliers 6 days late | no new short part | PART004, PART008, unchanged. It also holds with the delay from the as-of date when the requested date is past, and with their shipments on the way delayed too | same |

- With the rounded share in place of the counts, the expected late figures are 30.352, 26.144 and 2.080: the same after rounding.
- The first delay that makes a new short part is 48 days (PART003), on both dates. Dropping the unreliable suppliers' lines altogether also makes PART003 short. So the claim discriminates.
- `supply.supply` takes about 0.04 s on the supplied tables, so the kind can run it twice more.
- **"The same on both dates":** every figure is identical except the deadline (2026-12-12 against 2026-12-15) and the past-lines count (16 against 24). The addendum says "These figures hold on both dates, except where a date is named", and it names December 11 for both of these. The deadline's rule (PRD section 4.4: the earliest requested ship date after the as-of date) gives 2026-12-15 on December 14. This is Decided 6, flagged for the lead.
- **"About 5" against 2 (more than one apart; the AC asks for the reason, not a halt).** By the engine's supplier choice, every moved line goes to SUP-0006 at 262 of 269, so 80 x 7/269 = 2.08, which rounds to 2. The study's "about 5" matches moving to North Pole Confections (80 x 17/304 = 4.47) or to the average share of the four reliable suppliers (about 5.2) (inference). `expected/` records 2, the tests establish it, and the README (Story 25.2) gives the reason.

**Decided in-stage:**
1. **The lines** are `deliveries.on_order` over all purchase orders, with no window. That gives exactly 80. The supplier comes from the purchase order through `stop_buying._orders`, which already reads `SupplierId` (Rule 2). Reading a column of the order table is not an engine function, as in stop buying.
2. **Unreliable** is `Fraction(onTime, delivered) < Fraction(share, 100)`, from the raw counts (the epic context: never the rounded share). The supplier choice is used as the engine gives it.
3. **The setting:** key `unreliable-share`, which `contract/settings.json:125` and `web/.../settings-panel.spec.ts:32` already name. Its value is a whole number as text, like `humidity-threshold`. `Place = 7` puts it last, as in UX EXPERIENCE L598. Its words live in the kind's catalog through `CatalogKeys = "move-suppliers.setting"`, which follows Epic 27's `SoftGoodsCategoriesSetting` and the `SettingsAreaTest` probe at L296. That keeps `OcuDocket.Text.Settings` unedited, and the word "unreliable" stays in the `move-suppliers.*` keys. The kind's default of 75 for a context without the key is checked against the declaration's `Default` by a tier 1 test, because the engine has no constant for it and AD-4 forbids an engine edit.
4. **Options:** ids `move-short`, `move-all` and `keep` (like stop buying's `keep`). Each move option's amount is its value, so that Story 25.2's large-amount step asks for `move-all` ($131,166.50 is at or above $10,000) and not for `move-short`. When `move-short` would move no line it is left out, and `keep` is recommended: PRD 4.4's fixed policy then has nothing to move.
5. **No candidate** when no line on order sits with an unreliable supplier, or when the supplier choice is None or itself unreliable, because no move can lower the risk then.
6. **Deadline** is the earliest requested ship date after the as-of date among the lines (PRD 4.4), so 2026-12-15 on December 14. When no line's date is after the as-of date, the deadline is the as-of date, and the decision is due today.
7. **Expected late** is exact: `Fraction` sums rounded half up (`stop_buying._whole`). A whole number in `expected/` (U-200).
8. **The worst-lateness clause is worked by the kind** (product defaults 2 and 5: a text claims only what holds), with engine quantities only:
   - the worst lateness is the most whole days of delivered minus requested delivery date over `deliveries.supply_shipments`;
   - the delayed tables move each unreliable supplier's purchase order's `RequestedDeliveryDate`, and a line's own requested delivery date where the reader gives one, later by that many days;
   - `supply.supply` is compared on both tables.
   - The figures are `lateness.days` (6) and `lateness.new-short` (0).
   - The test pins this on both dates. A probe with one delivered shipment made 48 days late gives a new short part, the clause drops, and `new-short` is at least 1. That is the mutation.
   - Delaying only the lines on order (not the shipments on the way) is the reading of "even without the move": the move concerns lines on order. The shipments-too reading was measured to hold as well.
9. **Rows** are the 80 lines, each with `changedBy`, so that the rows show which lines each option moves. They are never stored (items), and the stored detail stays small.
10. **Supplier names** are key parameters with one fallback, `move-suppliers.subject.fallback`. This follows U-194 and Epic 24's `.sup-000n.name` precedent. Each sentence that holds a supplier key starts with it, so the fallback "A supplier" reads correctly. Its U-194 conditions are covered: Shape's existing check (`KeyParamTest`) and the catalog test's every-supplier and `SUP-9999` cases.
11. **Public text not fixed by the UX or the PRD (veto window; the lead rules it).** The implement stage may tighten the wording but not the content:
    - issue: `issue.name` "Move suppliers decision issues: one for the open move suppliers decision."; `issue.counted` "Decision: move purchase order lines away from unreliable suppliers."; `issue.text` "Purchase order lines on order sit with suppliers whose on-time share is below the set share. Moving them to the supplier most often on time cuts the risk of late deliveries."
    - the rows link: `rows.label` "See the lines on order", `rows.hide` "Hide the lines".
    - facts: `fact.supplier` "{supplier}: on time for {onTime} of {delivered} deliveries."; `fact.on-order` "On order with these suppliers: {lines}, {units}, {value}. {past} past the requested ship date."; `fact.to` "{to} is most often on time, for {toOnTime} of {toDelivered} deliveries. The moved lines go there."
    - notes: `note.price` "Price and parts are identical across suppliers in the data."; `note.can-move` "Nothing in the data says an order can be moved."; `note.risk` "The move only reduces a risk and closes no shortfall: even without the move, the worst lateness on record creates no new short part."; `note.risk-only` "The move only reduces a risk and closes no shortfall."
    - option names: `move-short` "Move the lines for short parts and parts short today" (PRD), `move-all` "Move all lines", `keep` "Leave as is".
    - option notes: `note.move-short` and `note.move-all` "{to} gets {lines} ({units}, {value}). About {late} expected late."; `note.keep` "Nothing moves. About {late} expected late."
    - `.agree` "Agree to move {value}" for both move options (the words of Story 25.2's large-amount AC), and "Approve" for `keep`; `.progress` "Recording your choice…".
    - `.record` "Move {lines} ({units}, {value}) to {to}." and, for `keep`, "Leave the lines with their suppliers."
    - `move-short.reason` "Only the lines for short parts and parts short today can add to a shortfall." (PRD 4.4); the effect line "Value on order with unreliable suppliers".
    - columns: "Part", "Supplier", "Requested ship date", "Units", "Value"; `subject.fallback` "A supplier".
12. **Settings view surface:** the AC's observable is the row `OcuDocket.Api.Settings` serves, which the view renders verbatim, with "Set at install" for `changeable: false` (`settings-panel.component.html:22`, already pinned by the web tests). AD-28 and the AC forbid a `web/` change, and none is needed. The web spec filters this row out of its fixture (`SOFT`, L32), which is out of scope here.

**Needs held-file grant (the lead asks the orchestrator before implement; the implement stage edits only what was granted):**
- **G-1 (required for F-15):** `src/OcuDocket/Test/Ops/FigureGateTest.cls`.
  - In the L50 `AssertEquals` list, add `move-suppliers.json` between `humidity.json` and `pack-first-list.json`. The result is `"backtest.json humidity.json move-suppliers.json pack-first-list.json remove-expired-stock.json shipping-rule.json short-today.json step-1-engine.json step-2a-engine.json step-3-engine.json stop-buying.json tableau-views.json"`.
  - In its message, name "move suppliers" among the kinds.
  - In the doc comment (L26-30), "eleven" becomes "twelve" and the file is named: "move-suppliers.json, the step 3 move suppliers kind's".
  - Epics 24 (`order-short-parts.json`) and 27 (`soft-goods.json`) edit the same list. It is a plain union by whichever merges later (U-177), and the count word follows the union.
  - Without this grant, `FigureGateTest.TestThePackageHoldsNoExpectedFileButTheEngineFiles` goes red once the files exist.
- **G-2 (optional, recommended, the sibling did it):** `python/tests/test_reference_figures.py`.
  - Add `from ocudocket.kinds import move_suppliers` beside the L19 import, `MOVE_SUPPLIERS = move_suppliers.KIND` after L27, and `MOVE_SUPPLIERS` at the end of the L236 owners list.
  - This puts the kind's figures under the "no source file states a figure" watch. No AC depends on it.
- **G-3 (conditional on measurement):** `src/OcuDocket/Test/Flow/ShortTodayListTest.cls` and `src/OcuDocket/Test/Flow/ShortTodayPlanTest.cls`.
  - With the new kind on step 3, their recomputes also write and raise `move-suppliers__all`, which their `Clean` (`RealUids`) does not remove. Its analysis may be left waiting for `ci/tier.sh 2`'s per-class check (DW-510), as Epic 24 found for `order-short-parts`.
  - The implement stage first runs both classes unchanged on the stack and reads the uncompleted-analysis count before and after (90 s settle).
  - Only when the count grows or a test fails does it make this exact edit in each class:
    - add `/// The step 3 decision that the same recompute raises too, kept quiet (a QuietFixture record).` followed by `Parameter MoveKind = "move-suppliers";` and `Parameter MoveUid = "move-suppliers__all";` after `Parameter OtherUid`;
    - append ` move-suppliers__all` to `Parameter RealUids` (List L36, Plan L48);
    - in `OnBeforeOneTest`, after the line that quiets `..#OtherUid`, add `If $$$ISOK(sc) && ..Ready Set sc = ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(..#MoveUid, ..#MoveKind)` (List L68, Plan L153).
  - Epic 24's same edit for `order-short-parts` (`StepThreeKind`/`StepThreeUid`) is a union at merge.
  - Without the grant, a red is recorded as the blocker `intent gap: held file`.
- Chosen design: the story's own tier 2 classes are new files (no held edit). G-1 is unavoidable because the AC adds `expected/` files.

**Implement stage (2026-12-12), Decided in-stage and measurements:**
- **G-3 measurement (recorded, grant not used).** The two classes were run unchanged on a fresh stack, in this order, each in its own session with the uncompleted-analysis count read before and after (`SELECT COUNT(*) AS n FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0`): `MoveSuppliersListTest` 0 to 0, `ShortTodayListTest` 3 methods, 0 failed, 0 to 0, then `ShortTodayPlanTest` 8 methods, 0 failed, 0 to 0 (and again 90 s after `ShortTodayListTest`: 0). The count did not grow and no test failed, so the edit was not made and `ShortTodayListTest.cls` and `ShortTodayPlanTest.cls` are untouched. One earlier `ShortTodayPlanTest` run on a stack that a tier 2 mutation run of `MoveSuppliersListTest` (M10) had used left one uncompleted analysis, of `short-today__PART001`, never of `move-suppliers__all`; after a restore of the stack the same class left none. That growth is the mutation run's, not the new kind's (inference: it did not return on the restored stack).
- **Keys the Friday item does not name.** Shape serves `.short` and `.reason` of the recommended option, so when `move-short` is left out and `keep` is recommended the catalog needs `option.keep.short` and `option.keep.reason`; and `note.risk-only` is the note of the fact when the lateness clause does not hold. The catalog holds all three beside the three of the AC; `test_move_suppliers_catalog.py` names them as the keys of the cases the Friday item does not show. Public text (veto window, the lead rules it): `option.keep.short` "Leave the lines with their suppliers"; `option.keep.reason` "Only the lines for short parts and parts short today can add to a shortfall, and none of these lines is for such a part."
- **`option.move-short.reason`** (U-204 condition, wording tightened only): "Only the lines for short parts and parts short today can add to a shortfall. Moving all lines leaves fewer lines late (about {allLate} against about {late}), but the other {otherLines} lines are for parts that are not short, so their lateness creates no short part. This option moves {value} of orders, against {allValue} for all lines." Risk for the lead: the reason says the other lines' lateness creates no short part and has no variant for the case where the lateness probe finds a new short part (only the risk note changes then); on the supplied data the probe finds none.
- **Figures named by part** are `move-suppliers.move-short.<part lowercase>.lines|units|value`, as the Tasks name them. The kind's file names no `recommended` other than 1 or 3 (3 when `move-short` is left out).
- **Unreliable setting and the lateness clause.** `_share` caps the value at 100 (a value above is the same ValueError as a non-number). The clause holds when the short parts after the delay equal those before (`same`); `lateness.new-short` counts the parts added.
- **Copies.** `MoveSuppliersListTest` carries its own `Pass`, `Waits`, `AwaitTask`, `Figures`, `StateOf`, `IssueOf` and `Records` (copies of `ShortTodayListTest`'s, which is held and so cannot be the shared home); the class's `QuietUids` parameter lists the other decisions (`shipping-rule__all`, `short-today__PART001`) whose records it quiets, the kind being the part of the uid before the two underscores.
- **Not under test here.** The Settings view's "Set at install" text for this row is the web's, pinned by its own specs (Decided 12); this story asserts the row `OcuDocket.Api.Settings` serves (`changeable` false).
- **Decided in review (code review 1, 2026-12-12; DW-620, the lead's ruling; public text for the owner's veto window, U-205):**
  - The reason of the recommended option follows the lateness probe the risk note uses (`lateness.same`), so the note and the reason never disagree. `Shape.OptionsOf` (held by Epic 24) serves only `<kind>.option.<id>.reason`, so the probe-dependent words are key parameters of the recommended option (`premise`, and `lateness` on move-short), each an entry with no placeholder; `reason.none` is the empty entry.
  - `option.move-short.reason` "{premise}Moving all lines leaves fewer lines late (about {allLate} against about {late}), but the other {otherLines} lines are for parts that are not short{lateness}. This option moves {value} of orders, against {allValue} for all lines.", with `reason.short-only` "Only the lines for short parts and parts short today can add to a shortfall. " and `reason.no-new-short` ", so their lateness creates no short part". On the supplied data it reads word for word as U-204's reason did. When the probe finds a new short part, both are empty and it reads "Moving all lines leaves fewer lines late (about {allLate} against about {late}), but the other {otherLines} lines are for parts that are not short. This option moves {value} of orders, against {allValue} for all lines."
  - `option.keep.reason` (shown only when move-short is left out; never on the supplied data) "{premise}None of these lines is for a short part or a part short today.": the first sentence is the old text's first claim, and drops when the probe finds a new short part. It replaces "…, and none of these lines is for such a part."
  - "Fewer lines late" is always true when another line exists (the supplier choice is not unreliable, so every moved line's expected lateness drops), so it needs no variant; only the rounded figures can tie, and never on the supplied data. When move-short equals move-all the clause is false and cannot be dropped, because it holds numbers; measured, at every setting value on both dates at least 28 other lines remain. A fix needs a Shape reason key (held) or a rule that recommends move-all then (a product call); the lead adjudicates that residual of DW-620.
- **Grants used:** G-1 (`FigureGateTest.cls`) and G-2 (`test_reference_figures.py`: the import, `MOVE_SUPPLIERS` after `SHORT_TODAY`, and the owners list). G-3 not used. No other held file touched; no footprint extension beyond the grants.

**Grants (orchestrator ruling, decide, 2026-12-12; plain unions, the second merge keeps every side's entries):** G-1 `FigureGateTest.cls` GRANTED exactly as above (its count word assumes only feature's list plus `move-suppliers.json`; the second merge reconciles the count with Epic 24's `order-short-parts.json`). G-2 `python/tests/test_reference_figures.py` GRANTED (import and `MOVE_SUPPLIERS` beside the existing entries). G-3 `ShortTodayListTest.cls` and `ShortTodayPlanTest.cls` GRANTED on the stated condition only (the unchanged classes leave an analysis uncompleted or fail a test). Every granted file edited is a footprint extension. The PRD addendum line 275 is NOT edited (it waits on U-204).

**Needs planning change (Rule 20, the lead's):** spine Conventions row "Settings": add "of step 3: `unreliable-share` = `75`, a whole-number percent as text, words under the kind's catalog (`CatalogKeys`)".

**Footprint extensions:** none beyond the grants above. All new files are in Epic 25's footprint.

**Ledger (Rule 17):** no inbox entries for this story.

**Architecture decisions (Rule 6):**
- AD-1: the module is pure (`ci/layers.py`, `ci/clock.py`).
- AD-2: the kind is found by convention, and its files are added.
- AD-3: the as-of date comes from the context.
- AD-4: engine quantities only, no engine function, and no restated figure of another owner.
- AD-6 and AD-27: the uid is `move-suppliers__all`, and a settled record is not raised again.
- AD-7: the reconciler raises the issue.
- AD-15: keys and numbers only; supplier names are key parameters.
- AD-17: the setting is a declaration run by the installer, and a repeat keeps the record.
- AD-22: tiers 1 and 2.
- AD-23: `STEP = "3"`, on only through configuration.
- AD-28: kind files only.
- No AC contradicts an AD.

**Extend, don't copy (Rule 2):**
- `move_suppliers.py` extends `short_today.py`'s and `stop_buying.py`'s patterns and imports `stop_buying._orders`, `_ship_day`, `_names`, `_money`, `_whole` and `_minimum`.
- `_share` is a short copy of `stop_buying._minimum`'s shape, for another key and range (0 to 100), because `_minimum` is bound to `minimum-days`.
- `MoveSuppliers.cls` and `MoveSuppliersKpi.cls` follow `ShortToday.cls` and `ShortTodayKpi.cls`.
- `UnreliableShareSetting` extends `SettingDeclaration` as `HumidityThresholdSetting` does, with `CatalogKeys` as Epic 27's setting has it.
- `MoveSuppliersListTest` extends `ShippingRuleCase`, as `ShortTodayListTest` does.
- `UnreliableShareSettingTest` follows `SoftGoodsSettingTest`; it is a new file because that class is Epic 27's and unmerged.

**Integration (Rules 1, 2):**
- Integration AC: tier 2 `MoveSuppliersListTest` (a) and (b), and `UnreliableShareSettingTest`'s settings-area row.
- Consumes: Epic 22's engine (`deliveries`, `ordering.supplier_choice`, `today`, `supply`); Epic 9 and 23's items, `CandidateKpiDeclaration`, Shape and the key parameter (U-194); Epic 16's settings area; Epic 10 and 12's recompute, writer and fixtures.
- Consumed-by:
  - Story 25.2 (`plan` over the `move-short` and `move-all` line sets and the chosen supplier; the large-amount step reads the amounts; the effect line; the README from `expected/`);
  - Epic 26's five-decision list order test (deadline 2026-12-12, money at risk 131166.50, fourth of five);
  - the step 3 journey checks.

## Verification

All commands run from the working directory, each in one foreground call with `timeout: 600000`. `TMPDIR` and `OCD_STACK_ROOT` are set to the session scratchpad.

**Commands:**
- (loop) `cd python && python3.12 -B -m unittest tests.test_move_suppliers tests.test_move_suppliers_catalog tests.test_plugins tests.test_items tests.test_short_today tests.test_reference_figures` -- expected: OK.
- (loop) `python3 -I ci/catalogs.py check && python3 -I ci/steps.py check && bash ci/tests/catalogs.test.sh` -- expected: exit 0, and no finding names `move-suppliers` or `unreliable-share`.
- (once) `bash ci/tests/python-unit.test.sh > "$TMPDIR/pyunit.log" 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' "$TMPDIR/pyunit.log"` -- expected: rc=0, and no FAIL or ERROR line. A DW-578 flake is noted, not fixed.
- (once) `bash ci/static-checks.sh` -- expected: rc 0, including the `ci/catalogs.py`, `ci/layers.py`, `ci/steps.py`, `ci/clock.py` and `ci/signature.py` lines.
- (once) `git diff --stat -- python/ocudocket/engine contract src/OcuDocket/Api web src/OcuDocket/Text/OnTime.cls src/OcuDocket/Text/Settings.cls release/steps` -- expected: empty.
- (once) One throwaway stack, started only after `docker compose ls -a | grep ocd-epic-25` shows nothing: `bash ci/stack.sh up --name s251` (add `OCD_STACK_CAP=8` to that one call only if it refuses at the cap).
  - Each class runs in its own call through `ci/stack.sh session --name s251` in namespace `SC`, as `ci/tier.sh` runs it: create `/tmp/ocd-unit/OcuDocket/Test`, `Set ^UnitTestRoot = "/tmp/ocd-unit"`, then `%UnitTest.Manager.DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete")`.
  - Before and after each class, read `SELECT COUNT(*) AS n FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0`, and after a growth wait up to 90 s.
  - New classes first, each alone on the fresh stack (E16 B-1): `OcuDocket.Test.Ops.UnreliableShareSettingTest`, then `OcuDocket.Test.Flow.MoveSuppliersListTest`.
  - Then the shared surfaces: `OcuDocket.Test.Flow.ShortTodayListTest` and `OcuDocket.Test.Flow.ShortTodayPlanTest` (G-3's measurement), `OcuDocket.Test.Api.SettingsAreaTest`, `OcuDocket.Test.Product.SettingDeclarationTest`, `OcuDocket.Test.BI.OnTimeTest`, `OcuDocket.Test.Flow.KeyParamTest`, `OcuDocket.Test.Ops.FigureGateTest` (F-15, after G-1) and `OcuDocket.Test.Tier3.Flow.CandidateReconcileTest`.
  - Then the scripts, one per call, with `OCD_TIER_STACK=s251 OCD_TIER_URL=<the stack's API address from ci/stack.sh info> OCD_TIER_ROOT=$PWD`: `ci/tier2/settings.test.sh`, `ci/tier3/approve.test.sh`, `ci/tier3/confirm.test.sh`, `ci/tier3/settled-reset.test.sh`.
  - Expected: each total equals its Test methods with 0 failed, each script exits 0, and no class leaves the count above its before value.
  - Then `bash ci/stack.sh down --name s251`; `docker compose ls -a | grep ocd-epic-25` shows nothing.

**Shared surfaces:**
- the kinds scan and the kind/KPI pairing (`plugins.py`, `test_plugins.py`, `ci/steps.py`);
- the catalog lint (`ci/catalogs.py`) and the "unreliable" scan;
- the AD-1 scans (`ci/layers.py`, `ci/clock.py`);
- `ci/signature.py`/`ci/seams.txt` (no per-kind line, so no edit);
- the expected files pinned by `FigureGateTest` (HELD, G-1) and the reference-figure harness (`test_reference_figures.py`, HELD, G-2);
- the setting declarations and the settings area's list and order (`SettingsAreaTest`, which forces steps `0 1 2a`; `SettingDeclarationTest`; `ci/tier2/settings.test.sh`, whose exact five-id check assumes step 3 off; `ci/install-tier/ipm.sh`, steps 0 and 1 only);
- the installer's declaration order (rank, then class name; no pinned list);
- the step 3 list tests `ShortTodayListTest` and `ShortTodayPlanTest` (HELD, G-3) and, once merged, Epic 24's `OrderShortPartsListTest`/`PlanTest` (HELD, the lead's union);
- `CandidateReconcileTest` (counts declarations with `>=`);
- every class that loads `CandidateKpiFixture` and `ci/tier3/{approve,confirm,settled-reset}.test.sh`. They run with steps `0 1 2a` (`CandidateKpiFixture.Steps`), so the step 3 kind is never scanned there. The scripts and `CandidateReconcileTest` run as sentinels, and the full sweep is the lead's tier 2/3;
- the on-time tile (`OnTimeTest`: "never says unreliable").

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Mutations to record (Rule 19), one per AC, during implement:**
- The setting's `Place` set to 1, or `.value` set to "{value}": `UnreliableShareSettingTest` goes red on the row's order or on "75%". `Step` set to `2a`: the step-off test goes red.
- The comparison made on the rounded `share` in place of the two counts, or with `<=` in place of `<`: the edge probe goes red. The probe uses a supplier changed to exactly 3 of 4 on time (75%, not unreliable) and one at 2,999 of 4,000 (74.975%, rounded 75.0, unreliable).
- The deadline set to the earliest ship date overall (2026-12-04): the deadline tests go red on both dates.
- `move-short`'s set drops the short-today parts: 8 lines and 5575.50, and the options test goes red.
- `_late` uses the line's own supplier for a moved line: `move-all.late` 30, red.
- `note.risk` shown without the lateness check (always): the 48-day probe goes red.
- "unreliable" added to `ontime.kpi.line`: the catalog scan goes red.
- `option.move-short.short` "Move {lines} now: {value}": the catalog word-for-word test goes red.
- `Parameter Steps` of `MoveSuppliersListTest` set to `0 1 2a`: tier 2 (a) goes red.
- A blank line appended to `contract/codes.json`: the last AC's diff is not empty.

**Mutations run (Rule 19, implement stage; each applied, observed red, reverted; the tree is byte-identical after each: md5 of the touched files before and after, and `git status`/`git diff --stat` for the tracked ones; tier 1 by `python3.12 -B -m unittest`, tier 2 on the throwaway stack s251, the declaration changed in the stack's own copy through its parameter definition and put back, never in the working tree):**
- mutation: M1 (AC 1, setting row) `Place` 7 -> 1 in `UnreliableShareSetting` (stack copy): `UnreliableShareSettingTest.TestTheSettingsAreaListsTheRowLastNotChangeableAndOnlyWithTheStepOn` red ("the setting is listed last"); 5 methods, 1 failed.
- mutation: M2 (AC 1, step off) `Step` 3 -> 2a (stack copy): `TestExactlyOneCompiledDeclarationHoldsTheKeyAndItsStepIs3`, `TestWithTheStepOffTheSettingIsNotDeclaredAndNoRecordIsCreated` and the step-off half of the settings row test red; 5 methods, 3 failed. Put back: 5 methods, 0 failed.
- mutation: M3 (AC 2, share edge) the comparison made on the rounded share (`Fraction(found["share"]) / 100 < limit`): `SettingTest.test_a_supplier_at_exactly_the_share...` and `EdgeTest.test_the_comparison_uses_the_counts_and_not_the_rounded_share` red.
- mutation: M3b (AC 2, share edge) `<` made `<=`: the same two tests red.
- mutation: M4 (AC 2, deadline) the deadline set to the earliest ship date overall: `FridayTest` and `MondayTest` `test_every_figure_of_the_kind_equals_the_expected_file` and `test_the_deadline_and_the_money_at_risk...` red, and `EdgeTest.test_no_ship_date_after_the_as_of_date...` red (5 failures).
- mutation: M5 (AC 3, move-short set) the short-today parts dropped from `move-short`'s set: 8 tests red on each date (`test_the_move_short_lines_are_exactly...`, `test_each_options_late_equals_the_line_by_line_sum...`, `test_the_options_lines_units_value_late_amount_labels_and_effect`, `test_every_figure_of_the_kind_equals_the_expected_file`, the rows and the reason params among them).
- mutation: M6 (AC 3, expected late) `_late` uses the line's own supplier for a moved line: `test_the_options_lines_units_value_late_amount_labels_and_effect`, `test_the_recommended_reason_params_are_the_files_figures` and `test_every_figure_of_the_kind_equals_the_expected_file` red on both dates (6 failures).
- mutation: M7 (AC 4, notes) `note.risk` always shown: `test_a_delivery_made_48_days_late_adds_a_short_part_and_the_risk_note_loses_its_lateness_clause` red on both dates.
- mutation: M8 (AC 5, UX-DR79) "Unreliable suppliers: " put in front of `ontime.kpi.line` in `OcuDocket.Text.OnTime`: `test_the_word_unreliable_is_in_no_entry_outside_move_suppliers_and_the_on_time_tile_holds_none` red.
- mutation: M9 (AC 6, title and short form) `option.move-short.short` "Move {lines} now: {value}": `test_the_title_and_the_short_form_are_the_quoted_words` red.
- mutation: M10 (AC 7, tier 2 integration) `Parameter Steps` of `MoveSuppliersListTest` set to `0 1 2a` (stack copy): test (a) red ("holds no issue after 20 checks", then the served decision is missing) and test (b) red ("the setting holds its declared value"); 3 methods, 2 failed. Put back: 3 methods, 0 failed.
- mutation: M11 (AC 8, engine/contract diff) a blank line appended to `contract/codes.json`: `git diff --stat -- python/ocudocket/engine contract ...` printed `contract/codes.json | 1 +`; restored from a copy, the diff is empty again.
- mutation: M12 (U-204, reason clause 2) the clause "Moving all lines leaves fewer lines late ... creates no short part." dropped from `option.move-short.reason`: `test_the_reason_of_the_recommended_option_states_the_three_points_of_the_ruling_word_for_word` and `test_every_placeholder_is_a_parameter_in_scope_and_each_parameter_is_used_somewhere` red.
- mutation: M13 (U-204, params) `allLate` set from the move-short late (swap): `test_the_recommended_reason_params_are_the_files_figures` red on both dates; and `late`/`allLate` swapped in the catalog text: the word-for-word reason test red.
- mutation: M14 (AC 6, one KPI declaration) `Parameter KindId` of `MoveSuppliersKpi` set to "move-supplier": `python3 -I ci/steps.py check` red ("plug-in pairing: move-suppliers has no class that extends OcuDocket.Ops.CandidateKpiDeclaration with KindId 'move-suppliers'").
- mutation: M15 (AC 6, the two dates differ only in the deadline and past lines) `move-suppliers.keep.late` 30 -> 31 in the December 14 file: four `MondayTest` tests red, among them `test_the_monday_figures_differ_from_the_friday_figures_in_the_deadline_and_the_past_lines_only` and `test_every_figure_of_the_kind_equals_the_expected_file`.
- mutation: M16 (matrix "Step 3 off", tier 1) `STEP = "2a"` in `move_suppliers.py`: `test_the_scan_lists_the_kind_at_step_3_only_and_the_candidate_comes_through_it` red on both dates.
- mutation: M17 (AC 4, fixed notes) the words of `note.price` changed ("the same" for "identical"): `test_the_three_notes_of_the_item_are_the_quoted_words_and_the_risk_note_has_a_shorter_form` red.
- mutation: M18 (AC 3, keep moves nothing) keep's amount made that of a move option (`"amount": figure["value"]`): `test_the_options_lines_units_value_late_amount_labels_and_effect` red on both dates.
- mutation: M19 (Boundaries, no figure another file owns) `move-suppliers.supplier-choice.supplier` emitted by `figures()` and written to both files: `test_no_figure_of_the_kind_is_a_figure_another_file_owns` red on both dates (the old intersection test stayed green).

**Mutations run (Rule 19, QA stage, 2026-12-11; I/O matrix rows and the integration rows the implement stage's M1 to M19 left without a line; each applied, observed red, reverted; tier 1 mutations in `move_suppliers.py` restored by `cp` from a scratchpad copy, md5 and `git status --short` unchanged; tier 2 mutations only in the throwaway stack q251 and put back there):** (QA)
- mutation: M20 (matrix "Bad setting") the `> 100` cap dropped from `_share`: `SettingTest.test_a_bad_setting_raises_naming_the_key` red for `101`.
- mutation: M21 (matrix "Setting 60" and "Setting 55") the setting ignored (`limit = Fraction(75, 100)`): `SettingTest.test_a_share_of_60_names_only_the_supplier_below_it_and_its_lines`, `test_a_share_of_55_names_no_supplier_so_there_is_no_candidate_and_no_figure`, `test_a_share_of_100_makes_the_supplier_choice_itself_unreliable_so_there_is_no_candidate` and `EdgeTest.test_the_comparison_uses_the_counts_and_not_the_rounded_share` red.
- mutation: M22 (matrix "No better supplier") `or chosen in suppliers` dropped from `_worked`: `EdgeTest.test_no_better_supplier_gives_no_candidate` and `SettingTest.test_a_share_of_100_makes_the_supplier_choice_itself_unreliable_so_there_is_no_candidate` red.
- mutation: M23 (matrix "Share edge", nothing delivered) the `delivered > 0` guard dropped from `_unreliable`: `SettingTest.test_a_supplier_with_nothing_delivered_is_never_unreliable` red (ZeroDivisionError).
- mutation: M24 (matrix "Nothing short with them") `keep` always labelled `leave-as-is` only, never `recommended`: `EdgeTest.test_no_line_of_an_unreliable_supplier_for_a_short_part_leaves_move_short_out_and_keep_recommended` red.
- mutation: M25 (matrix "Step 3 off", tier 2 and AC 7 (c)) `STEP = "2a"` in the stack's own copy of `move_suppliers.py`: `MoveSuppliersListTest.TestWithStep3OffNoRecordOfTheKindIsWritten` red ("no record of the kind is written"), the other two methods green. Put back (md5 equal to the tree's), 3 methods 0 failed.
- mutation: M26 (AC 1, a changed value is kept by a repeat run) `SettingDeclaration.Apply` made to create unconditionally (the existing-record check and the not-found check both `If 0`; stack copy of the compiled class, recompiled with its subclass): `UnreliableShareSettingTest.TestAChangedValueSurvivesASecondRunAndThereIsOneRecord` and `TestAMissingRecordIsCreatedByTheSettingsRankWithTheDefault` red (the declaration fails on the existing record). A first attempt that only skipped the first check was an equivalent mutant (the second check still returned the OK status) and stayed green; it is not counted. Put back, 5 methods 0 failed.

**Mutations run (Rule 19, code review 1, 2026-12-12; each applied, observed red, restored from a copy, md5 equal and the tree as before; M40 only in the stack's own copy of the kind, put back there):** (CR)
- mutation: M27 (DW-620, the premise follows the probe) `premise` always `reason.short-only`: the 48-day test (both dates) and `test_with_nothing_short_and_a_delivery_made_60_days_late_the_reason_of_keep_loses_its_premise` (both dates) red.
- mutation: M28 (DW-620, the lateness clause follows the probe) `lateness` always `reason.no-new-short`: the 48-day test red on both dates.
- mutation: M29 (DW-620, the clause as U-204 states it) the words of `reason.no-new-short` changed ("creates no new short part"): the word-for-word reason test red.
- mutation: M30 (DW-620, keep's reason) `{premise}` replaced by the sentence in `option.keep.reason`: `test_the_record_texts_and_the_keep_option_say_what_the_option_does` red.
- mutation: M31 (DW-620, the empty part) `reason.none` " " for "": the word-for-word reason test and the keep text test red.
- mutation: M32 (AC 4, the probe delays the unreliable suppliers' orders only) `_lateness` delays every supplier's orders: the 48-day test (both dates) and the keep 60-day test (both dates) red (the old `>= 1` stayed green).
- mutation: M33 (fact "past the requested ship date") `_past` counts a line with no ship date as past: `test_a_line_with_no_requested_ship_date_has_an_empty_ship_cell_and_is_not_past` red on both dates (it stayed green before).
- mutation: M34 (the supplier filter) the filter of `_worked` dropped: `test_no_line_on_order_with_an_unreliable_supplier_gives_no_candidate` red on both dates, with four more edge tests.
- mutation: M35 (M6 again, the moved-line test) `_late` uses the line's own supplier for a moved line: `test_a_moved_line_goes_to_the_supplier_choice_and_not_to_its_own_supplier` red on both dates (it stayed green before).
- mutation: M36 (the served row order) `_rows` sorts by date only: `test_the_rows_are_the_lines_with_the_total_first_each_changed_by_the_options_that_move_it` red on both dates.
- mutation: M37 (AC 1, "75%") `setting.value` "{value}": `test_the_setting_has_its_name_its_affects_line_and_its_value_template` red.
- mutation: M38 (AC 2, money at risk) `moneyAtRisk` made move-short's value: `test_the_deadline_and_the_money_at_risk_are_the_kinds_file_and_the_step_2a_engine_files_decision_order_inputs` red on both dates (and four errors each).
- mutation: M39 (AC 2, on-time counts) the fact's `onTime` made the delivered count: `test_the_named_suppliers_and_their_counts_...` red on both dates.
- mutation: M40 (AC 7, "with the setting at 60 only Prairie Crunch Snacks is named", tier 2) the kind ignores the setting (`percent = DEFAULT_SHARE`): `MoveSuppliersListTest.TestWithTheSettingAt60OnlyOneSupplierIsNamedAndTheValueIsPutBack` red on "Golden Oven Bakery is not", the other two methods green. Put back (md5 equal to the tree's), 3 methods 0 failed. This is the clause's own red; M10's came from its precondition.

**Verification run (code review 1, 2026-12-12):** tier 1 `tests.test_move_suppliers` 77 and `tests.test_move_suppliers_catalog` 16, OK. F-14: `ci/tests/python-unit.test.sh` rc 0 (1514 tests), `ci/static-checks.sh` rc 0 (45 PASS lines). One throwaway stack (c251, first-attempt install): `UnreliableShareSettingTest` 5 methods 0 failed, then `MoveSuppliersListTest` 3 and 0 (the served reason word for word with its key parameters rendered), the uncompleted-analysis count 0 before and after each; taken down, `docker compose ls -a | grep ocd-epic-25` empty. The forbidden-path diff (AC 8) is empty.

**Verification run (QA stage, 2026-12-11):** tier 1 loop line 259 tests OK; `ci/catalogs.py check` and `ci/steps.py check` exit 0. One throwaway stack (q251): `UnreliableShareSettingTest` 5 methods 0 failed, `MoveSuppliersListTest` 3 and 0, `FigureGateTest` 3 and 0 (F-15), `ShortTodayListTest` 3 and 0, `ShortTodayPlanTest` 8 and 0, `SettingsAreaTest` 5 and 0, `SettingDeclarationTest` 4 and 0, `OnTimeTest` 11 and 0, `KeyParamTest` 4 and 0, `CandidateReconcileTest` 19 and 0; the uncompleted-analysis count 0 before and 0 after every class. Stack taken down; `docker compose ls -a | grep ocd-epic-25` empty. No test file added or changed by QA.

**Verification run (implement stage, 2026-12-12):**
- (loop) the unittest line: 259 tests, OK. `ci/catalogs.py check`, `ci/steps.py check`, `ci/tests/catalogs.test.sh`: exit 0, no finding names `move-suppliers` or `unreliable-share`.
- (once) `ci/tests/python-unit.test.sh`: rc 0, 1495 tests, no FAIL or ERROR. `ci/static-checks.sh`: rc 0 (45 PASS lines). `git diff --stat -- python/ocudocket/engine contract src/OcuDocket/Api web src/OcuDocket/Text/OnTime.cls src/OcuDocket/Text/Settings.cls release/steps`: empty.
- (once) one throwaway stack (s251), then a second fresh one for the final tree. Each class alone, uncompleted-analysis count before and after: `UnreliableShareSettingTest` 5 methods 0 failed (0 to 0); `MoveSuppliersListTest` 3 methods 0 failed (0 to 0); then `ShortTodayListTest` 3 and 0 (0 to 0), `ShortTodayPlanTest` 8 and 0 (0 to 0), `SettingsAreaTest` 5 and 0, `SettingDeclarationTest` 4 and 0, `OnTimeTest` 11 and 0, `KeyParamTest` 4 and 0, `FigureGateTest` 3 and 0 (F-15, with G-1), `CandidateReconcileTest` 19 and 0, all 0 to 0. `ci/tier2/settings.test.sh`, `ci/tier3/approve.test.sh`, `ci/tier3/confirm.test.sh` and `ci/tier3/settled-reset.test.sh`: each exit 0 (0 fails). Both stacks taken down; `docker compose ls -a | grep ocd-epic-25` is empty.
- Tier 1 `FridayTest` and `MondayTest` read the figures from `expected/`; the tier 1 catalog test derives every figure of 4 or more digits from `expected/` (the reference-figure harness refuses a stated one: `test_no_source_file_states_a_figure_of_the_expected_files_outside_the_examples`), so "Move 12 lines: $8,233.00" is pinned as `"Move %d lines: %s"` over the expected lines and value, word for word in everything else.

## Auto Run Result

Status: done
Blocking condition: none

Summary: the move suppliers kind (`move_suppliers.py`: `detect`, `figures`), its catalog `OcuDocket.Text.MoveSuppliers`, its KPI declaration `OcuDocket.Ops.MoveSuppliersKpi`, the setting `OcuDocket.Ops.UnreliableShareSetting` (`unreliable-share` = 75, place 7), the December 11 and 14 `expected/` files, and tier 1 and tier 2 tests. Every AC figure held (move-all about 2 late per U-204; move-short 26; keep 30; lateness 6 days, no new short part). `plan` is Story 25.2's.

Files changed:
- `python/ocudocket/kinds/move_suppliers.py`: the kind (new).
- `src/OcuDocket/Text/MoveSuppliers.cls`, `src/OcuDocket/Ops/MoveSuppliersKpi.cls`, `src/OcuDocket/Ops/UnreliableShareSetting.cls`: catalog, KPI and setting declarations (new).
- `expected/supplied/2026-12-11/move-suppliers.json`, `expected/supplied/2026-12-14/move-suppliers.json`: the kind's figures (new).
- `python/tests/test_move_suppliers.py`, `python/tests/test_move_suppliers_catalog.py`: tier 1 (new).
- `src/OcuDocket/Test/Ops/UnreliableShareSettingTest.cls`, `src/OcuDocket/Test/Flow/MoveSuppliersListTest.cls`: tier 2 (new).
- Granted held files (footprint extensions): `src/OcuDocket/Test/Ops/FigureGateTest.cls` (G-1) and `python/tests/test_reference_figures.py` (G-2). G-3 (`ShortTodayListTest.cls`, `ShortTodayPlanTest.cls`) was not applied: the measurement under Design Notes shows no growth of uncompleted analyses and no failed test.

Review findings: 23 findings (the triage log). Patches applied: 2 (a vacuous "no restated figure" test made exact; five missing mutation lines M14 to M18, plus M19 for the patched test). Deferred: 1 item covering 7 findings (the reason text against the lateness probe, medium). Rejected: 14, each with its reason in the triage log.

Follow-up review recommended: false (one medium patched, no high).

Verification: the (loop) unittest line (259 tests) OK; `ci/catalogs.py check`, `ci/steps.py check`, `ci/tests/catalogs.test.sh` exit 0; (once) `python-unit.test.sh` rc 0 (1495 tests), `ci/static-checks.sh` rc 0, the diff-stat of the forbidden paths empty; tier 2 and 3 on the throwaway stacks s251 (see "Verification run"), both taken down. After the review patch the tier 1 files were re-run (OK).

Residual risks: the recommended option's reason is fixed text and does not vary with the lateness probe (deferred above). Release-readiness items met: none.
