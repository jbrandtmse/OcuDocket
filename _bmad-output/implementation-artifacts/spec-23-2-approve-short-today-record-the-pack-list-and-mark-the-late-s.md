---
title: 'Story 23.2: Approve "short today": record the pack list and mark the late shipment chased'
type: 'feature'
created: '2026-12-11'
status: 'done'
baseline_revision: '55341f4367d5a720fddd0ccfb77e7d627ae009b6'
baseline_commit: '55341f4367d5a720fddd0ccfb77e7d627ae009b6'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-4 L149-160, AD-9 L210-240, AD-11 L256-268, AD-13 L289-303, AD-15 L323-335, AD-22 L426-444, AD-23 L446-457, AD-27 L492-506, AD-28 L508-517; Conventions rows "Items of step 2a" and "Log entry record" only)'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-23-1-raise-short-today-with-its-two-packing-options.md (Design Notes, Decided 1-9 and the measured table only)'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized', 'multiple-goals']
deferred: []
---

<intent-contract>

## Intent

**Problem:** Short today (Story 23.1) is raised with its two packing options, but it has no `plan`, so Approve records no pack list and marks no late shipment as chased, and Sam cannot pack by the plan or see that the supplier was followed up.

**Approach:** Add `plan` to `python/ocudocket/kinds/short_today.py`. For either option it returns the pack list as the log record (every due line in packing order, in `Text.PackList`'s input shape) and one `set SupplyShipment <uid> {ocuChasedTime: "@now"}` for each listed shipment the engine's overdue rule marks [AMENDED 2026-12-12, Story 32.4, DW-608], and nothing else. Add the result sentences and pack-list headings to the kind's catalog. The store of a line is its sales order's customer, read through the engine's `sales.sales_orders` and both table readers. Prove it at tier 1, at tier 2 through the executor (forced failure, DW-570) and at tier 3 through `completeissueworkflow` with step 3 on. Add the README part.

## Boundaries & Constraints

**Always:**
- `plan(tables, context, candidate, option)` takes the part from `candidate["subject"]` and reuses `_worked` and `_pack` (no second pack). `by-revenue` and `oldest-first` each return `{"operations": [...], "logRecord": {"packList": ...}}`. Any other option raises ValueError naming it.
- The pack list holds every due line (`_worked` `due`) once, in packing order. First come the lines that need the part, in the option's walk order (`_by_revenue(units)` or `_oldest_first`). After them come the lines that need none, in `_oldest_first` order (Decided 3).
  - Each line is `{group, store, basket, quantity, requestedShipDate, units, revenue, revenuePerUnit}`.
  - `group` is `ship` or `wait`, from the option's pack.
  - `store` is the order's customer name, falling back to the customer id and then to the order uid. `basket` is the product name, falling back to the product id.
  - `quantity` and `units` are integers (`stop_buying._whole`). `requestedShipDate` is the order's requested ship date, or the as-of date when it has none.
  - `revenue` is the line value. `revenuePerUnit` is the value over the units, rounded half up to two places (`stop_buying._money`). For a line that needs none of the part, see R-2.
  - `groups.ship` and `groups.wait` are `{count, revenue}`. They equal `_option_figures`: 131/6733.69 and 8/279.92 for by-revenue on December 11.
  - `columns` is `{units, revenuePerUnit}`, each `{"key": "short-today.<part>.needed" | ".per-unit", "fallback": "short-today.col.needed" | ".col.per-unit"}`. A part uid that is no key segment gets the fallback keys alone, as `_words` does.
- Chase operations: one `{"op": "set", "object": "SupplyShipment", "uid": <shipment uid>, "values": {"ocuChasedTime": "@now"}}` for each shipment of the item's rows (`_shipments`) that `deliveries.is_overdue` marks (the rows' overdue flag). They come in row order (ship date, then uid). The requested delivery date is not read. [AMENDED 2026-12-12, Story 32.4, DW-608] No operation names a lot or any other object (Decided 2).
- The item gains one option parameter, `chased`: a count of those shipments in the unit `short-today.chased` ("shipment is" / "shipments are"). It feeds the `.result` sentences.
- Text comes from the catalog (AD-15). Money is a two-place decimal string. Instants come only from `@now` (AD-3, AD-11). New SQL is constant text (U-130). US spellings. The pre-write checklist applies to every ObjectScript change.
- Tier 2, tier 3 and data-API writes run only on ONE throwaway `ci/stack.sh` stack (one stack per lane), never on slot A. Every product write is read back by GET and by SQL (#50).

**Pending rulings (blocking; the lead amends this block with the rulings):**
- **R-1, leave-as-is with a plan.** The AC says Approving `oldest-first` (labeled leave-as-is) records its pack list and chases the same shipment. But Epic 10's `Flow/Approve.cls` never asks for or applies the plan of a leave-as-is option: `Recheck` L145 does `If ..IsLeaveAsIs(option) Quit ""`, and `Action` L82/L88 log "Nothing was changed." and skip `Execute`. The PRD glossary (prd.md L152) also says "the option that changes nothing".
  - Recommended (a): Approve asks the plug-in for the plan of every option. A leave-as-is option is still never asked first, and its amount is not checked.
    - When its plan has no operations and no record, it keeps today's path: no executor, and "Nothing was changed.".
    - Otherwise it is applied like any other option: the executor, the record, and its `.result` sentence as the effect.
    - The PRD glossary entry is amended to match.
  - Under (a), `short-today.option.oldest-first.result` reads "You chose to pack the oldest orders first. The pack list is recorded: {ship} ship, {wait} wait. {chased} marked as chased." This is new public text, patterned on the specified by-revenue sentence.
  - Alternatives: (b) oldest first loses the leave-as-is label (a change to FR-15 and to 23.1); (c) the AC's leave-as-is clause is dropped or narrowed (owner).
- **R-2, revenue per unit of a line that needs none of the part.** The pack list holds all 139 due lines on December 11, and 90 of them need no candy canes. Their units are 0, so revenue per unit is undefined. The contract's `PackLine.revenuePerUnit` and `Text.PackList` require a money value.
  - Recommended (a): `"0.00"` (the cell reads "$0.00"; no contract or screen change).
  - Alternative (b): the contract lets `revenuePerUnit` be null for such a line, `Text.PackList` passes it through, and `ocu-pack-list` shows an empty cell. That is a contract, renderer and web change to Epic 22's block, so it would go with the display story (R-3) and order it before this story's tier 3.
- **R-3, split proposed.** The print AC (Story 17.1's print stylesheet extended to the pack list, plus a browser test that prints it to PDF) moves to a new sibling, Story 23.3. Story 23.3 would be a display story that edits `web/src/styles/print.css` and adds a browser spec, and no kind file. It has no dependency on this story: the browser spec can stage an entry with `PackListEntryTest.Sample()`, as 22.3's did.
  - The reason for the split is size. This story already spans tiers 1, 2 and 3, a change to the shared Approve (R-1), a change to the readers for the store, and the README.
  - AD-28 says a kind story adds nothing to `web/`. Story 23.3 being a display story keeps 23.2 inside that rule (F-13: the lead to confirm).
  - This spec plans 23.2 without the print AC.

- **R-1 ruled (lead, veto U-195): option (a).** Approve asks for the plan of every option. A leave-as-is option still never asks first (FR-9) and has no amount; its plan is applied through the executor (all or nothing, AD-11/AD-13) only when it has operations or a record; with neither, today's "Nothing was changed." path stays unchanged, so every other kind's leave-as-is behaves as before. The PRD glossary line was reconciled to FR-15 (prd.md L152, [AMENDED 2026-12-11, Story 23.2, unattended ruling (veto U-195)]). Oldest first's result text: "You chose to pack the oldest orders first. The pack list is recorded: {ship} ship, {wait} wait. {chased} marked as chased." (catalog, covered by U-195). `src/OcuDocket/Flow/Approve.cls` (Epic 10, not held) is a footprint extension. [AMENDED 2026-12-12, Story 32.5, DW-607: except when its decision is gone or its plan cannot be worked: then every kind's leave-as-is fails like any option (Decided 10)]
- **R-2 ruled (lead, decide): no contract change (AD-28: a kind story adds nothing to `contract/`, `OcuDocket.Api` or `web/`).** A pack-list line that needs none of the part stores `revenuePerUnit` "0.00" (the contract's money type, unchanged), and `OcuDocket.Text.PackList` renders that line's revenue-per-unit cell as an empty cell (no number shown) when its units of the part are 0, provided the contract's display text admits an empty string; if it does not, render "$0.00" and record that under Decided in-stage. Pin it with a test and a mutation.
- **R-3 ruled (lead, decide: split, U5 Rule 5 tier-2): the print AC moved verbatim to Story 23.3 "Print the pack list"** (inserted in `epics.md`). This story does NOT touch `web/src/styles/print.css` or add the PDF browser test.
- **Decided in-stage, confirmed by the lead:** the chase rule is the AC's literal "past its requested delivery date" (Dec 11: 1 shipment, 440); the store is the sales order's customer name, read by extending the engine's `sales.sales_orders` with a `customer` field and both table readers (footprint extensions, decide: an extension of an engine function, not a new one); per-part pack-list heading keys plus one fallback heading pair "Units needed" / "Revenue per unit" (veto U-196); README part `docs/readme/38-short-today.md`. [AMENDED 2026-12-12, Story 32.4, DW-608: the chase is the engine's overdue rule; Dec 14 is 4 / 1,047]

**Never:**
- No engine function (AD-4). The one engine edit is the `customer` field of `sales.sales_orders` (Decided 4).
- Nothing in `web/`, and nothing in `contract/` unless R-2 is ruled (b).
- No edit to a held file (`held-18-27.txt`), including `ci/readme.py`, `ci/tests/package-files.test.sh`, `.github/workflows/ci.yml`, `Core/Config.cls` and `FigureGateTest.cls`.
- No change to an AC figure or to any data to fit a measurement.
- No clock read outside `Core.Clock` (AD-3). No pack list stored as product records (AD-13).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Friday, by revenue | supplied, 2026-12-11, option `by-revenue` | `logRecord.packList`: 139 lines (the 49 that need the part first, in walk order, then 90 by oldest first); groups ship 131 / "6733.69", wait 8 / "279.92"; columns name `short-today.part001.needed` and `.per-unit`. One operation: set SupplyShipment of the 440 shipment from SUP-0003 (shipped 2026-12-03, requested 2026-12-10), `ocuChasedTime: "@now"` | No error |
| Friday, oldest first | option `oldest-first` | Groups ship 129 / "6513.71", wait 10 / "499.90"; the same single chase operation | No error (approval path per R-1) |
| Monday | supplied, 2026-12-14 | by revenue 170 / "8898.30" and 32 / "1119.68"; three chase operations (1,080 units), in row order | No error |
| Nothing past requested | tables changed so no listed shipment's requested delivery date is before the as-of date | `operations: []`; the pack list is still returned | No error [AMENDED 2026-12-12, Story 32.4, DW-608: the chase is the engine's overdue rule; Dec 14 is 4 / 1,047] |
| Unknown option / part not short | option `keep`, or a subject no longer short | ValueError naming the option or the part; `plugins.plan` raises PluginError | Approve fails at `Recheck` |
| Part with no words | a part uid that is no key segment | columns name the fallback keys only; still rendered by `Text.PackList` | No error |
| Unknown own heading key | `{"key": "short-today.part999.needed", "fallback": "short-today.col.needed"}` | `Text.PackList` renders the fallback text | A fallback of another kind, or missing from the catalog, gives the BadMessage text |
| Forced failure partway (tier 2) | Approve by-revenue, the executor fixture's `commit` fault at call 1 (the chase is written, then the call answers an error) | Outcome failed, and the shipment's `ocuChasedTime` reads back null (GET and SQL). The journal is put back. The log entry's result is failed, with no `record`. The candidate is failed (cause `action`) | Asserted |
| DW-570 (tier 2) | Approve by-revenue through a test command whose `Recheck` swaps the plan's record for a malformed pack list (ship count one off) | Failed entry with no `record`; executor calls 0; `ocuChasedTime` unchanged | Asserted |
| Approved twice / recompute (AD-27) | after a good Approve, one Recompute and one Reconcile | The record stays settled, the kind holds one record, and the product holds no new issue | No error |

</intent-contract>

## Code Map

**Kind (extend)**
- `python/ocudocket/kinds/short_today.py` -- the kind module.
  - `_words` L60: the key-or-fallback pattern to reuse for the headings.
  - `_pack` L70 returns `(ships, waits)` in walk order. `_by_revenue` L84, `_oldest_first` L91.
  - `_option_figures` L95 gives the group counts and revenue.
  - `_shipments` L110 gives the rows' shipments, in order; add `requested` (it is on `deliveries.supply_shipments`, L72).
  - `_worked` L135 gives `due` lines `{uid, order, basket, quantity, value, requested}`, with each part's `units` by line uid inside the loop (L150). Keep `units` in each worked part so `plan` can reach it.
  - `_option` L213 builds the option params (`ship` is a count in `short-today.line`, `wait` a number); add `chased` here.
  - `figures` L270.
- `python/ocudocket/kinds/stop_buying.py` -- the siblings' `plan` (L267: `keep` returns an empty plan; an unknown option raises ValueError; `_in_row_order` L161). Also `_names` L95, `_money` L100, `_whole` L140 and `PRODUCT`.
- `python/ocudocket/kinds/shipping_rule.py:221` -- the second `plan` sibling (its `keep-21` plan is empty too).
- `python/ocudocket/plugins.py:284` `plan` -- calls the module with `_set_aside(tables)`, then `items.check_plan`. `python/ocudocket/items.py:529` `check_plan` (a `logRecord` must be a non-empty plain object, with no float).
- `python/ocudocket/engine/sales.py:52` `sales_orders` -- "the one place that knows the columns of the sales order table". Add `customer`. Pins: `python/tests/test_engine_sales.py`. Other tests build order rows without `CustomerId` (`test_engine_deliveries.py`, `test_engine_need.py`), so read it with `row.get`.
- `python/ocudocket/engine/deliveries.py:43` `supply_shipments` (`requested` is the requested delivery date, a date part).

**Readers (store column)**
- `python/ocudocket_io/tables.py:51` `COLUMNS["SC_Data.SalesOrder"]`: add `"customerId": "CustomerId"`. Add `"SC_Data.Customer": {"uid": "ID", "name": "Name"}`. Today Customer is read whole, under the instance's names. Update the module doc.
- `src/OcuDocket/Flow/Lists.cls:333-334` (Customer, `SELECT *`) and `:351-352` (SalesOrder) in `TableRows`. Each must equal `tables._statement`. The product columns are `SC_Data.SalesOrder.customerId` and `SC_Data.Customer.name`.
- Pins: `python/tests/test_readers.py` (the statement literals and `COLUMNS`); `python/tests/test_agreement.py`; tier 2 `OcuDocket.Test.Rules.ReadersTest` and `OcuDocket.Test.Flow.ListsReaderTest`.

**Catalog and renderer**
- `src/OcuDocket/Text/ShortToday.cls` -- `option.<id>.{name,…}` L28-39, units L51-52, part words from L54. There is no `.result` key yet.
- `src/OcuDocket/Flow/Shape.cls:360` `ResultSentence` -- renders `<kind>.option.<id>.result` with the item's and the option's params.
- `src/OcuDocket/Text/PackList.cls` -- input doc L6-15; `Render` L66 (the line loop L77-94, `revenuePerUnit` at L92); `Heading` L134 (a key, or `{key, params}`; a key the catalogs lack fails); `MoneyFigure` L207. `Rendered` never throws.
- `contract/log.json` `PackMoney` (L466): `text` is a plain string with no minimum length, so an empty text is valid. Not edited.
- `web/src/app/log/pack-list.component.ts:55` shows `cell.text`, so an empty text is an empty cell. Not edited.
- `src/OcuDocket/Test/Text/PackListTest.cls` -- `TestAPartHeadingFillsItsPlaceholdersFromItsParams` L99 is the heading case to extend.
- `ci/catalogs.py` -- the catalog lint (US spellings, banned words).

**Action path**
- `src/OcuDocket/Flow/Approve.cls` -- `Action`: L71 `Recheck`, L74 `leaveAsIs`, L82 the effect, L87 `If 'leaveAsIs` around `Execute`. `Recheck` L129: L145 `If ..IsLeaveAsIs(option) Quit ""`, L153 the amount check. `IsLeaveAsIs` L184.
- `src/OcuDocket/Flow/Action.cls:136-141` `EntryOf` -- renders the record through `Text.PackList.Rendered`, then `Check` refuses a non-object record (22.2 Decided 3). Not edited.
- `src/OcuDocket/Flow/Executor.cls` -- `Apply`; `@now` becomes `at`; the put-back is in reverse order.
- `src/OcuDocket/Test/Flow/ExecutorFixture.cls` -- the `fail`, `throw` and `commit` faults by call number in `^OcuDocket.Test("executor",…)`.
- `src/OcuDocket/Test/Flow/DecisionPlanCase.cls`, with `StopBuyingPlanTest.cls` as the model: `PlanOf`, `Press`, `Approve`, `Record`, `Calls`, and the test command built by `fixture.Create(..#Command, Source(..., "CommandSource", ...))` with `Executor` and `Writer` fixtures.
- `src/OcuDocket/Test/Flow/ApproveTest.cls:489` `TestALeaveAsIsChangesNoDataChecksNoAmountAndLogsThatNothingWasChanged` -- the zz-test-decision `keep` (its plug-in plan is empty, `CandidateKpiFixture.cls:439`), press amount "5.00": applied, executor not called, effect "Nothing was changed.". This is the pin that another kind's leave-as-is is unchanged.
- `src/OcuDocket/Test/Flow/ShortTodayListTest.cls` -- `Parameter Steps = "0 1 2a 3"`, `QuietStopBuying`, `RunDeclarations`, and the Restore of ShortTodayKpi.
- `src/OcuDocket/Test/Flow/PackListEntryTest.cls` and `src/OcuDocket/Ops/ChasedTimeAttribute.cls` (`AttributeName`) -- the read-back of `ocuChasedTime` (`DataApi` GET and SQL).

**Pins and checks**
- `ci/tests/contract-step-3.test.sh:191,202-203,286` -- pin (e) `ALLOWED`, its two pin texts and the mutant's text.
- `python/tests/test_reference_figures.py` -- the watched owners already include `short_today.KIND`.
- `expected/supplied/2026-12-11/short-today.json`, `…/2026-12-14/short-today.json` -- add the `chased.*` figures (F-15).

**Tier 3 and README**
- `ci/tier3/stop-buying.test.sh` -- the model: its own stack from an assembled tree, every figure read from `expected/`, `contract.py validate`, numbered checks, `stop_buying_fails=`. `ci/tier3/mcp-approve.test.sh:64` is the model for `--env 'OCUDOCKET_STEPS=1 2a 3'` (AD-23).
- `ci/tier3/shipping-rule.test.sh:286-320` approves `keep-21` and `ci/tier3/approve.test.sh` runs `OcuDocket.Test.Tier3.Flow.ApproveFlowTest` (its leave-as-is case L505): both cross the changed Approve.
- `ci/tier.sh` -- lists `ci/tier3/*.test.sh` by pattern. No edit.
- `docs/readme/37-stop-buying.md` -- the model part (`<!-- expected: … -->` and `<!-- definition: … -->` markers).
- `python/tests/test_readme_stop_buying.py` -- the model test (a temp root with `release/steps`). `ci/readme.py` (held, read-only) skips the markers of an owner whose step is off, so the test writes `0 1 2a 3`.

## Tasks & Acceptance

**Execution:**
- [x] `python/ocudocket/engine/sales.py` -- `sales_orders` also gives `customer`: `row.get("CustomerId")`, or None when it is empty. Update the doc. `python/tests/test_engine_sales.py`: add a case for it.
- [x] `python/ocudocket_io/tables.py`, `src/OcuDocket/Flow/Lists.cls` `TableRows` -- map `CustomerId` on SalesOrder and map `SC_Data.Customer` as `{uid: ID, name: Name}`. The two Lists statements become `SELECT uid, orderStatus, requestedShipDate, customerId FROM SC_Data.SalesOrder` and `SELECT uid, name FROM SC_Data.Customer`. Update `python/tests/test_readers.py` and, only if they break, `test_agreement.py`.
- [x] `python/ocudocket/kinds/short_today.py` --
  - Add `plan` and `_pack_list(one, option, tables)` per the Boundaries. A line that needs none of the part has `units` 0 and `revenuePerUnit` "0.00" (R-2).
  - Keep the per-part `units` in `_worked`'s result. Add `requested` to `_shipments`. Add the option param `chased` (`items.count(n, "short-today.chased")`).
  - Add `chased.shipments` and `chased.units` to `figures`.
  - Update the module doc.
- [x] `expected/supplied/2026-12-11/short-today.json` (1 / 440) and `…/2026-12-14/short-today.json` (3 / 1080) -- add `short-today.part001.chased.shipments` and `.chased.units`, authored from `figures()` after checking each against the measured table.
- [x] `src/OcuDocket/Text/ShortToday.cls` -- add:
  - `option.by-revenue.result`: "You chose to pack first the orders that earn the most per {part}. The pack list is recorded: {ship} ship, {wait} wait. {chased} marked as chased."
  - `option.oldest-first.result`: "You chose to pack the oldest orders first. The pack list is recorded: {ship} ship, {wait} wait. {chased} marked as chased." (U-195).
  - `chased.one`: "shipment is"; `chased.many`: "shipments are".
  - For each of the 16 parts, `<part>.needed` ("Candy canes needed") and `<part>.per-unit` ("Revenue per candy cane"), worded from that part's own `.many` / `.one`. [AMENDED 2026-12-12, Story 32.3, U-208: the part's dataset name, "per unit of Candy Canes (12 ct)"]
  - `col.needed`: "Units needed"; `col.per-unit`: "Revenue per unit" (U-196).
  - Update the doc comment.
- [x] `src/OcuDocket/Text/PackList.cls` --
  - `Heading` also accepts `{key, fallback}`: it renders `key` when `Renderer.Has(key)`, else `fallback` when the catalogs hold it and it starts with the same `<kind>.` prefix as `key`, else it fails.
  - A line whose `units` is 0 renders `revenuePerUnit` as `{text: "", value: <its money string>}` (R-2: an empty cell). Any other line is unchanged.
  - Update the input doc.
  - `src/OcuDocket/Test/Text/PackListTest.cls`: a case for each heading branch (key held, fallback used, fallback of another kind refused, fallback missing refused) and a 0-unit line beside a priced one.
- [x] `src/OcuDocket/Flow/Approve.cls` (R-1, U-195) --
  - `Recheck` asks the plug-in for the plan of every option (drop the L145 early return). For a leave-as-is option it skips the amount check (L153).
  - `Action` keeps today's path (no `Execute`, effect "Nothing was changed.") only for a leave-as-is option whose plan has no operations and no record. Every other option, a leave-as-is with operations or a record included, goes through `Execute` with the sentence as its effect.
  - A leave-as-is whose plan cannot be worked, or whose decision the plug-in no longer returns, fails like any option (Decided 10).
  - Update the doc comments of `Recheck`, `IsLeaveAsIs` and the class.
  - No edit to `ApproveTest`, `StopBuyingPlanTest` or `ShippingRulePlanTest`: their keep cases must stay green unchanged.
- [x] `ci/tests/contract-step-3.test.sh` -- DW-576: `python/ocudocket/kinds/short_today.py` joins `ALLOWED`; pin 202's file list names it and "those three" becomes "those four" in pin 203 and in its mutant's text (L286).
- [x] `python/tests/test_short_today_plan.py` -- new, tier 1, modeled on `test_short_today.py`. Every stated figure is read from `expected/`. Cover every matrix row except the tier 2 ones, on both dates:
  - Each due line appears once.
  - The order is the walk, then the rest.
  - The group counts and revenue equal the option's expected figures.
  - Stores and baskets are names from the tables.
  - A line that needs none of the part has `units` 0 and `revenuePerUnit` "0.00".
  - The operations are exactly the chase sets, with `@now` and no other object.
  - `plugins.plan` accepts the plan of both options.
- [x] `python/tests/test_short_today_catalog.py` -- the new keys are held.
  - The by-revenue result renders word for word: "You chose to pack first the orders that earn the most per candy cane. The pack list is recorded: 131 lines ship, 8 wait. 1 shipment is marked as chased." [AMENDED 2026-12-12, Story 32.3, U-208: the part's dataset name, "per unit of Candy Canes (12 ct)"]
  - "3 shipments are marked as chased" for a count of 3.
  - Every part of the bill of materials (read from the dataset) renders its own two headings.
  - `ci/catalogs.py check` passes.
- [x] `src/OcuDocket/Test/Flow/ShortTodayPlanTest.cls` -- new tier 2 class. It extends `DecisionPlanCase` with steps `0 1 2a 3` and `RunDeclarations`, as `ShortTodayListTest` does. Stop buying and the shipping rule are kept quiet. The test command uses `ExecutorFixture` and `WriterFixture`. Tests:
  - (a) The plan of each option asked of the instance: the record and one chase operation naming a shipment the data API holds.
  - (b) The forced failure row.
  - (c) The DW-570 row (a `Recheck` override in the test command).
  - (d) A full Approve of by-revenue: `ocuChasedTime` reads back as the entry's `at` (GET and SQL); the entry's `record.packList` is rendered with 131/8, and a 0-unit line's `revenuePerUnit` is `{text: "", value: "0.00"}`; the effect is the by-revenue sentence; the candidate is settled.
  - (e) Approve of oldest-first (leave-as-is) with no amount: the executor is called, the entry's record holds 129/10, the same shipment reads back chased, and the effect is the oldest-first sentence, not "Nothing was changed.".
  - The class puts back every shipment, entry, press, journal row and record it wrote.
- [x] `ci/tier3/short-today.test.sh` -- new, modeled on `stop-buying.test.sh`. Its own stack, `--env 'OCUDOCKET_STEPS=1 2a 3'`, every figure from `expected/`, every answer validated against the contract. Checks:
  1. The install passes on the first attempt. `short-today__PART001` is open, listed and has an issue.
  2. The decision serves `asksFirst` false on both options.
  3. Approve by-revenue with no amount is applied.
  4. The answer's sentence is the rendered `.result`. `remaining` is the decisions-left sentence of what `GET /v1/decisions` counts. The joined notice equals "Done. " + sentence + " " + remaining, the story's string with the count of the time.
  5. The decision is no longer in `GET /v1/decisions`, reads settled, and its issue is closed.
  6. The shipment's `ocuChasedTime` (SQL and GET) equals the log entry's time.
  7. `GET /v1/log` holds one entry whose `record.packList` has 131 and 8 and validates against `listLogEntries`. `GET /v1/decisions/<uid>` serves the same `record`, which is what shows "See the pack list" after "See it in the decision log" (22.3).
  8. One Recompute and one Reconcile leave it settled, with no new issue (AD-27).
  9. `ci/stack.sh restore`, after which it is open again and `ocuChasedTime` is null.

  Prints `short_today_seconds=` and `short_today_fails=`.
- [x] `docs/readme/38-short-today.md` -- new. Describes the decision, the rule, both options with their figures (marked from `short-today` and `step-3-engine` of `expected/`), the pack list and its columns, and the chased shipment (marked `chased.*`). Says "The pack list is a plan; stock on hand does not change." `python/tests/test_readme_short_today.py`: new, modeled on `test_readme_stop_buying.py`, with `release/steps` `0 1 2a 3`. Every marker is read, none is skipped, and the check passes.

**Acceptance Criteria:**
- Given the supplied dataset as of December 11, when `plan` runs for `by-revenue` (tier 1), then it returns the pack list of every due line in packing order with 131 ship ($6,733.69) and 8 wait ($279.92), and exactly one operation, setting `ocuChasedTime` to `@now` on the one shipment of 440 candy canes, and no lot operation.
- Given the leave-as-is option `oldest-first`, when it is approved with no amount (tier 2), then it goes through the executor, its pack list (129/10) is recorded with its entry, the same shipment reads back chased, and the effect is its `.result` sentence.
- Given another kind's leave-as-is option whose plan has no operations and no record (zz-test-decision `keep`), when it is approved with any amount shown, then the executor is not called, nothing changes, and the effect is "Nothing was changed." (`ApproveTest`, unchanged).
- Given a pack-list line that needs none of the part, when the plan is made and the entry built, then the line stores `revenuePerUnit` "0.00" and the rendered cell's text is empty, with no change to `contract/` or `web/`.
- Given a part whose own heading keys are not in the catalog, when the entry is built, then the pack list's two part headings are the kind's fallback headings, and a fallback of another kind or one missing from the catalogs makes the pack list malformed.
- Given a tier 2 Approve through the executor with a failure forced after the chase is written, when it ends, then the shipment reads back with no chased mark, no pack list is kept, and the action is logged as failed.
- Given a plan whose record holds a malformed pack list, when Approve runs (tier 2), then the entry is failed with no record and nothing is applied (DW-570).
- Given a stack with step `3` on through configuration, when by-revenue is approved through `completeissueworkflow` (tier 3), then no large-amount step is asked, the decision leaves the list, the shipment shows as chased with its time, and the notice reads "Done. You chose to pack first the orders that earn the most per candy cane. The pack list is recorded: 131 lines ship, 8 wait. 1 shipment is marked as chased. {n} decisions left." with the served count. The log entry and the settled read keep the pack list (Integration, Rule 1).
- Given the approved decision, when the recompute and reconcile run again, then it stays settled and is not raised again (AD-27).
- Given the README part, when `ci/readme.py check` runs with step 3 on, then every figure marker matches `expected/`, none is skipped, and the part says the pack list is a plan that changes no stock.
- Given the change, when `git diff --stat -- web contract src/OcuDocket/Api release/steps` runs, then it is empty (AD-28).

### Review Findings

Code review cr-1 (2026-12-11), full: blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor, on diff `55341f43..` plus the working tree. 26 raw findings became 12 entries (1 high, 1 medium, 10 low); 10 patched, 2 deferred to the ledger, 8 rejected (listed below).

- [x] [Review][Patch] HIGH: the tier 3 class `DecisionFlowTest` went red. Its leave-as-is Approve (`keep` of `zz-test-decision`) ran with no plug-in planted, and `Recheck` now asks the plug-in for every option. On stack r232 the unpatched method answered `failed` ("the plug-in no longer returns the decision"). The test now raises its decision under the subject `all` (`Raise` takes an optional uid), plants the decision's plug-in, restarts the change item around the Approve, then removes it and restarts again. Its doc comments are corrected. Class 5 of 5 passed on r232. [src/OcuDocket/Test/Tier3/Flow/DecisionFlowTest.cls:349]
- [x] [Review][Patch] MEDIUM: no test pinned Decided 10 (a leave-as-is whose decision the plug-in no longer returns fails like any option). Added `ShortTodayPlanTest` (h): the test command asks for a subject the plug-in does not return while `^OcuDocket.Test("gone")` is set. It asserts failed, no executor call, no chase, the candidate failed with cause `action`, and a failed entry with no record. Mutation recorded under Verification. [src/OcuDocket/Test/Flow/ShortTodayPlanTest.cls]
- [x] [Review][Patch] LOW (Rule 2): `_pack_list` worked out the groups' counts and revenue itself, repeating `_option_figures`. The groups now come from the option's figures in `_worked`, so they cannot drift from the option's sentence. [python/ocudocket/kinds/short_today.py:_pack_list]
- [x] [Review][Patch] LOW (Rule 2): `_per_unit` re-implemented the half-up rounding to cents. It now reuses `stop_buying._money` (`items.money`), and the unused `math` import is gone. [python/ocudocket/kinds/short_today.py:_per_unit]
- [x] [Review][Patch] LOW: the README's step-3-off test also accepted "0 skipped". It now asserts 0 figures, 0 definitions and every marker of the part skipped. [python/tests/test_readme_short_today.py]
- [x] [Review][Patch] LOW: `assertNotIn("Lot", object)` could never fail, because a lot is `ProductInventory`. It now asserts that the object is `SupplyShipment`. [python/tests/test_short_today_plan.py]
- [x] [Review][Patch] LOW: the tier 1 edge rows ran on December 11 only, and the task asks for both dates. Added `MondayEdgePlanTest`. [python/tests/test_short_today_plan.py]
- [x] [Review][Patch] LOW: test (g) read the chase back through GET only. Added the SQL read-back (#50). [src/OcuDocket/Test/Flow/ShortTodayPlanTest.cls]
- [x] [Review][Patch] LOW: the matrix row's short today fallback heading keys were never rendered through `Text.PackList`. Added that case to the fallback test. [src/OcuDocket/Test/Text/PackListTest.cls]
- [x] [Review][Patch] LOW: stale or badly wrapped comments. `tables.py` and `ChasedTimeAttribute.cls` said that only a chase job's plan sets `ocuChasedTime`. The `ShortToday.cls` class doc had a stray line, and one line of the `contract-step-3.test.sh` header ran to 159 characters.
- [x] [Review][Defer] LOW: an applied oldest first (short today's leave-as-is) leads its notice with "Recorded." although it now chases a shipment and records a pack list. The lead comes from the label alone (`web/src/app/decisions/approve-press.ts` L136), and the EXPERIENCE row "Done, leave as is" says nothing changed in the data. Deferred as DW-604, decision-pending: this is the owner's wording call, and `web/` is out of a kind story (AD-28). Recommended: keep "Recorded." and amend the UX row.
- [x] [Review][Defer] LOW (Rule 2): `ShortTodayPlanTest` overrides `DecisionPlanCase.PlanOf` only to change the subject, and repeats `StopBuyingPlanTest`'s `JournalRows` and `Entries`. Deferred as DW-605, wontfix-accepted: the fix is outside the footprint (`DecisionPlanCase`), and this spec forbids edits to `StopBuyingPlanTest`. The reopen_if is in the ledger.

Rejected:
- low (blind, edge): the sentence comes from the stored params while the pack list comes from a fresh plan, so they could differ if the tables changed between the last recompute and the press. Theoretical: every action recomputes, and the as-of date is fixed at install. The fix would add a guard. The implement-stage review rejected the same point.
- low (blind, edge): a fractional bill-of-materials quantity would make the rounded units disagree with the exact price. Theoretical: every BOM quantity in the supplied dataset is whole (1 to 4).
- low (edge): a due line with no product id, or a negative quantity or value, makes `Text.PackList` refuse the record, and the Approve fails safely. Theoretical on the supplied dataset; the fix is a guard.
- low (edge): a leave-as-is with an amount and operations is applied without its amount being checked. Spec-bound: R-1 (U-195) rules that a leave-as-is has no amount.
- low (edge): if `PlanOf` fails in `ShortTodayPlanTest`, the error names no assertion. The test is still red, and the fix is a guard.
- low (edge): the tier 3 script ignores the exit status of the catalog dump. Check 4 still fails, and the script follows its stop-buying and shipping-rule siblings.
- low (auditor): DW-570's Confirm half is not driven. No job returns a pack list (only `short_today.py` names `packList`), and Confirm shares `Action.EntryOf` and `Check`. This is for the lead's adjudication of DW-570, whose Approve half is covered by `ShortTodayPlanTest` (c).
- low (own, Rule 2): the tier 3 script repeats `stop-buying.test.sh`'s helpers. That is the project's convention (every `ci/tier3/*.test.sh` stands alone, run on its own by `ci/tier.sh`), and the spec names the model.

## Spec Change Log
- 2026-12-11 (lead, re-plan 1): R-1 ruled (a) (veto U-195; PRD glossary reconciled); R-2 ruled: "0.00" stored, empty display cell, no contract change (AD-28); R-3: print AC split to Story 23.3; fallback headings (veto U-196). Status reset blocked -> draft for re-plan.

## Review Triage Log

### 2026-12-11 — Review pass
- verdicts: 27 findings (blind 11, edge 8, verification-gap 7, intent-alignment 1; several share a row below) — high 0, medium 2 (one patched, one by-design), low 25 (2 patched, 23 rejected), false 0, maybe-false 0
- findings:
  - `[medium]` `[patch]` verification-gap: a leave-as-is plan with a record and no operation, or with operations and no record, is unpinned (the `nothing` condition's two clauses) — two tier 2 tests added to `ShortTodayPlanTest` and two mutation lines recorded; each mutant observed red on stack s232, source restored (`cmp` identical).
  - `[low]` `[patch]` blind: two docstrings of `short_today.py` ran past the file's wrap — rewrapped.
  - `[low]` `[patch]` blind: Decided 17 omitted the story's own new files — the list is completed and Decided 18 added; the Auto Run Result is rewritten for this pass.
  - `[low]` `[reject]` blind, edge: `Heading` checks a fallback only when the key is missing — that is the spec's rule ("else fallback when ... "); a held key never needs it.
  - `[low]` `[reject]` verification-gap: AC 5 has one mutation line — Rule 19 asks one demonstrated mutation per AC, and the two refusal branches have their own `PackListTest` cases.
  - `[medium]` `[reject]` blind, edge (3 rows): a shipment already chased is chased again, and two decisions can list one shipment — the AC and Decided 1 say "for each listed shipment past its requested delivery date"; changing it alters specified behavior (by-design). Epic 26's chase job owns the already-chased case.
  - `[low]` `[reject]` blind, edge: no amount guard for a leave-as-is, so a stale pack list is not caught — R-1 (veto U-195) rules that a leave-as-is has no amount; the plan is read fresh at press time and recorded as read.
  - `[low]` `[reject]` blind, edge: the empty price cell is made for every pack list — R-2 rules it, and `Text.PackList` serves this one kind's block.
  - `[low]` `[reject]` blind: tier 3 presses only by-revenue; tier 2 has one chase operation; the tier 2 class restores chased times by nulling them; English and the figure 1 are written in `Sentence` — the spec's checks (tier 3 list, Decided 7) say so, and the class runs on a throwaway stack.
  - `[low]` `[reject]` blind: README wording ("86 of them"), uneven markers — wording only; `ci/readme.py check` passes.
  - `[low]` `[reject]` blind: the spec status reads in-review while the result says done — the status is set to done at finalize.
  - `[low]` `[reject]` edge: a leave-as-is of a kind whose module has no plan now fails — every kind and job of this repository has a plan (`short_today`, `shipping_rule`, `stop_buying`, the test kind), and Decided 10 rules the failure.
  - `[low]` `[reject]` edge: tier 3 script leaves its scratch folder — it follows `stop-buying.test.sh`, which does the same; the scratch is under `TMPDIR`.
  - `[low]` `[reject]` edge: `Render` accepts a 0-unit line with a non-zero price, and its claim that the log entry holds `{text:"", value:"0.00"}` — the plan is the only writer and is pinned; the claim is what Decided 13 now should say, and the entry does hold the rendered form (pinned by `ShortTodayPlanTest` (d)).
  - `[low]` `[reject]` verification-gap: the README test's phrase assertions, and the DW-570 test not pinning the reason — the figure markers are the real README check; (c) is paired with (d), which has the same command without the break.
  - `[low]` `[reject]` verification-gap: no test of a leave-as-is whose plug-in plan fails (Decided 10) — the code path is option-agnostic after the early return was removed, and the AC 2 mutation pins that removal.
  - `[low]` `[reject]` intent-alignment (descriptive): readings A to D and the three coverage notes (the unchanged `ApproveTest` pins the empty leave-as-is; tier 3 presses by-revenue only) — the diff implements B and C and meets the intent's surfaces; no divergence to act on.

## Design Notes

**Measured (plan stage), 2026-12-11.** Tier 1, through the CSV reader and `short_today._worked`, as 23.1 measured; re-run at re-plan 2 with the same result.

| Figure | AC | Dec 11 measured | Dec 14 measured |
| --- | --- | --- | --- |
| By revenue ship / wait | 131 / 8 | 131 ($6,733.69) / 8 ($279.92) | 170 ($8,898.30) / 32 ($1,119.68) |
| Oldest first ship / wait | 129 / 10 | 129 / 10 ($499.90) | 166 / 36 ($1,789.64) |
| Listed shipments past their requested delivery date | 1, 440 | 1, 440 (shipped 12-03, requested 12-10) | 3, 1,080 |
| The same by the engine's overdue rule (for comparison) | n/a | 1, 440 | 4, 1,047 |
| Due lines / lines that need none of the part | n/a | 139 / 90 | 202 / 127 |
| Due orders with a customer (named) / distinct stores | n/a | 113 of 113 (all named) / 10 | 149 of 149 / 10 |

- Every due line's basket has a product name. Quantities are whole. No due order lacks a requested ship date. The longest store name is 21 characters and the longest basket name 30.
- "4 decisions left": the count follows the decisions open at the time (lead). The tier 3 test reads it from `GET /v1/decisions`, as `stop-buying.test.sh` does.
- Tier 3 job margin: run 48747915265 took 73 minutes against `timeout-minutes: 131` (44%), so a new tier 3 script needs no `ci.yml` change (Epic 17 retro A-2). No held file is touched.

**Decided in-stage** (1 to 8 confirmed by the lead):
1. **Chase rule: the AC's literal "past its requested delivery date"** (FR-15, prd.md L425): the shipment's `requested` before the as-of date, among the item's listed shipments. The overdue rule differs on December 14 (3 against 4). It compares two engine-given dates, so no engine function is added. [AMENDED 2026-12-12, Story 32.4, DW-608: the chase is the engine's overdue rule; Dec 14 is 4 / 1,047]
2. **No lot operation.** Stock on hand does not change (FR-15). The plan's only writes are chase marks.
3. **Line order.** First the lines that need the part, in the option's walk order; then the lines that need none, oldest first. `ocu-pack-list` shows the ship group, then the wait group, each in served order (22.3).
4. **Store and basket.** Store is the customer name (`customers.csv` `Name`); basket is the product name. `sales.sales_orders` (the one place that knows the sales order columns) and both readers gain the field: an engine edit, no new function (AD-4).
5. **Headings.** Each part has its own two heading keys (U-194's per-part pattern). The plan cannot read the catalog (AD-1), so `Text.PackList` renders a same-kind `fallback` when the part's key is missing (U-196).
6. **"is/are"** follows the `remove-expired-stock.left-out.one` precedent ("packaging lot is").
7. **Tier 2 "failure partway".** The plan has one operation on the supplied dataset. The fixture's `commit` fault writes the chase and then answers an error, the case where a changed row must be put back, with no data changed to make a second operation.
8. **README number `38`**: after `37-stop-buying.md`, before `40-ipm.md`.
9. **R-2's empty cell needs no contract or web change.** `contract/log.json` `PackMoney.text` is a string with no minimum length, so the ruling's condition holds: the cell is `{text: "", value: "0.00"}`, and `ocu-pack-list` shows `cell.text` (an empty cell). "$0.00" is not needed.
10. **A leave-as-is plan that cannot be worked fails.** Under R-1 the plug-in is asked for every option, so its errors now reach a leave-as-is too: a plan that cannot be worked, or a decision the plug-in no longer returns, fails the Approve like any option (safe default: no "Nothing was changed." for a plan never read). The amount is still not checked. For other kinds this differs from today only when the plug-in fails; their keep plans are empty, so their applied path is unchanged. [AMENDED 2026-12-12, Story 32.5, DW-607: accepted for every kind (U-197); each kind has a gone-decision test]

**Decided in-stage (implement):**
11. `short_today.plan` asks the part's data through `_worked` once and calls `_pack` once. The pack list's lines that need the part come from the option's sorted walk, and the `ship` or `wait` group of each is read from that one pack.
12. `Heading` takes `{key, fallback}` as a third form beside a key and `{key, params}`; a member `params` beside `fallback` is malformed (it names `<heading>.params`). A fallback of the same kind is the text before the first dot of the key.
13. The 0-unit line's empty cell is made in `Text.PackList.Render` (text "" and the money value kept), so the stored record keeps `revenuePerUnit` "0.00" and only the rendered cell is empty (R-2, no contract change).
14. `Approve.Recheck` skips only the amount comparison for a leave-as-is; the plug-in is asked and its plan used for every option. `Approve.Run` keeps the old path (no executor, "Nothing was changed.") when the option is a leave-as-is and its plan holds no operation and no record.
15. `test_short_today.py` pinned `acts` false for the kind (23.1 had no plan); it now pins true.
16. `ci/tier3/approve.test.sh` does not start its own stack (it needs `OCD_TIER_STACK`, `OCD_TIER_URL` and `OCD_TIER_ROOT`, as `ci/tier.sh` gives them): it was run on the one s232 stack with those variables set, and the stack was then removed. `ci/tier3/shipping-rule.test.sh` and the new `ci/tier3/short-today.test.sh` start and remove their own.
17. Footprint extensions (none held): `python/ocudocket/engine/sales.py`, `python/tests/test_engine_sales.py`, `python/ocudocket_io/tables.py`, `src/OcuDocket/Flow/Lists.cls`, `python/tests/test_readers.py`, `python/tests/test_short_today.py` (one assertion), `ci/tests/contract-step-3.test.sh`, `src/OcuDocket/Flow/Approve.cls`, `src/OcuDocket/Text/PackList.cls`, `src/OcuDocket/Test/Text/PackListTest.cls`; the story's own new files: `python/tests/test_short_today_plan.py`, `python/tests/test_short_today_catalog.py` (extended), `python/tests/test_readme_short_today.py`, `src/OcuDocket/Test/Flow/ShortTodayPlanTest.cls`, `ci/tier3/short-today.test.sh`, `docs/readme/38-short-today.md`.
18. (review) `ShortTodayPlanTest` has seven tests: two more pin the leave-as-is rule that a plan with a record and no operation, or with operations and no record, is applied through the executor (the test command's `Recheck` drops the operations or the record while `^OcuDocket.Test("plan")` is set).

**Architecture decisions (Rule 6):** AD-1 (the plan is pure; the readers are outside the core); AD-3 (`@now` only); AD-4 (engine quantities, no new function, one field added); AD-9 and AD-11 (one executor; a failure puts every row back and the press is failed; the record goes with its entry); AD-13 (the pack list is kept with its log entry); AD-15 (keys only, the formatter in `Text.PackList`); AD-22 (tiers 1, 2 and 3); AD-23 (step 3 on through `OCUDOCKET_STEPS` only); AD-27 (settled, never raised again); AD-28 (a kind story: nothing in `web/`, `contract/` or `OcuDocket.Api`; the print AC is Story 23.3's). Conventions "Log entry record" and "Items of step 2a". No AC contradicts an AD.

**Extend, don't copy (Rule 2):**
- `plan` follows `stop_buying.plan` and `shipping_rule.plan`, and reuses `_worked`, `_pack`, `_words`, `stop_buying._names`, `_money` and `_whole`.
- The Approve change extends Epic 10's `Recheck`/`Action`; no second approve path.
- `ShortTodayPlanTest` extends `DecisionPlanCase`, as `StopBuyingPlanTest` does, with `ShortTodayListTest`'s steps setup.
- `short-today.test.sh` follows `stop-buying.test.sh`, with `mcp-approve.test.sh`'s `--env`.
- The README part and its test follow `37-stop-buying.md` and `test_readme_stop_buying.py`.
- The heading fallback and the empty cell extend `Text.PackList` (Epic 22); the fallback mirrors 23.1's `KeyText` rule.

**Integration (Rules 1, 2):**
- Integration AC: the tier 3 test. `completeissueworkflow` → the analysis process → Approve → the executor → `Text.PackList` at `EntryOf` → `DecisionLog` → `GET /v1/log` and the settled read, which feed 22.3's notice and log links.
- Consumes: 23.1's kind and catalog; Epic 22's `Text.PackList`, `record`, `ocuChasedTime` and `ocu-pack-list`; Epic 10's Approve, executor, journal and log; the readers of Epics 1 and 2.
- Consumed-by: Story 23.3 (prints this entry's pack list); Epic 26's chase job (the shipment already chased leaves its list); the step 3 journey checks.

**Ledger (Rule 17):** DW-570 is addressed by the matrix row "DW-570" and `ShortTodayPlanTest` (c). DW-576's `ALLOWED` change is the `contract-step-3.test.sh` task.

**Footprint extensions (outside Epic 23's footprint, none held or contended):**
- `python/ocudocket/engine/sales.py` and `python/tests/test_engine_sales.py`.
- `python/ocudocket_io/tables.py` and `src/OcuDocket/Flow/Lists.cls`.
- `python/tests/test_readers.py` (and `test_agreement.py` if it breaks).
- `ci/tests/contract-step-3.test.sh`.
- `src/OcuDocket/Flow/Approve.cls` (R-1, U-195).
- `src/OcuDocket/Text/PackList.cls` and `src/OcuDocket/Test/Text/PackListTest.cls` are in the footprint (Epic 22's block, extended).

## Verification

All commands run from the working directory, each in one foreground call with `timeout: 600000`. `TMPDIR` and `OCD_STACK_ROOT` are set to the session scratchpad.

**Commands:**
- (loop) `cd python && python3.12 -B -m unittest tests.test_short_today tests.test_short_today_plan tests.test_short_today_catalog tests.test_reference_figures tests.test_plugins tests.test_items tests.test_engine_sales tests.test_readers tests.test_agreement tests.test_readme_short_today` -- expected: OK.
- (loop) `bash ci/tests/contract-step-3.test.sh` and `python3 -I ci/catalogs.py check` -- expected: no FAIL.
- (once) `bash ci/tests/python-unit.test.sh > "$TMPDIR/pyunit.log" 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' "$TMPDIR/pyunit.log"` -- expected: rc=0 and no line. A DW-578 flake is noted, not fixed.
- (once) `bash ci/static-checks.sh` -- expected: rc 0.
- (once) `git diff --stat -- web contract src/OcuDocket/Api release/steps` -- expected: empty.
- (once) ONE throwaway stack, started only after `docker compose ls -a | grep ocd-epic-23` shows nothing: `bash ci/stack.sh up --name s232`.
  - Run one class per call through `ci/stack.sh session --name s232`, in namespace `SC`, with `^UnitTestRoot` set and its folder made (as `ci/tier.sh` does), using `%UnitTest.Manager.DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete")`.
  - The classes, in order: `OcuDocket.Test.Flow.ShortTodayPlanTest`, `OcuDocket.Test.Text.PackListTest`, `OcuDocket.Test.Flow.PackListEntryTest`, `OcuDocket.Test.Rules.ReadersTest`, `OcuDocket.Test.Flow.ListsReaderTest`, `OcuDocket.Test.Flow.ShortTodayListTest`, `OcuDocket.Test.Flow.ApproveTest`, `OcuDocket.Test.Flow.StopBuyingPlanTest`, `OcuDocket.Test.Flow.ShippingRulePlanTest`, `OcuDocket.Test.Ops.FigureGateTest` (F-15).
  - Expected: each total equals its Test methods, with 0 failed.
  - Then `bash ci/stack.sh down --name s232`.
- (once) Each in its own call, one after the other, with no other stack of this worktree up (each starts and removes its own): `OCD_TIER_ROOT=$PWD bash ci/tier3/short-today.test.sh > "$TMPDIR/t3-st.log" 2>&1; echo rc=$?` (expected: rc 0, `short_today_fails=0`), then `ci/tier3/shipping-rule.test.sh` and `ci/tier3/approve.test.sh` the same way (expected: rc 0, their fails counters 0; they cross the changed leave-as-is path). Afterwards `docker compose ls -a | grep ocd-epic-23` is empty.

**Shared surfaces:**
- The readers' column maps and statements (`tables.COLUMNS`, `Lists.TableRows`, `test_readers`, `test_agreement`, `ReadersTest`, `ListsReaderTest`).
- The `sales_orders` dict shape (`test_engine_sales`, `test_engine_need`).
- The `short-today.json` figure names (`test_reference_figures`, `FigureGateTest`, the README check).
- The catalog lint and dump.
- Pin (e) of `contract-step-3.test.sh`.
- Approve's leave-as-is path (`ApproveTest`, `StopBuyingPlanTest`, `ShippingRulePlanTest`, `ApproveFlowTest` through `ci/tier3/approve.test.sh`, `ci/tier3/shipping-rule.test.sh`).
- `Text.PackList`'s rendering of a 0-unit line and of headings (`PackListTest`, `PackListEntryTest`).
- The tier 3 script list (`ci/tier.sh` reads it by pattern).
- `docs/readme/` part order.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Mutations to record (Rule 19), one per AC, during implement** (apply, observe red, restore with `git checkout -- <file>`, confirm `git status --short` unchanged):
- AC 1: drop the chase operation → the tier 1 operations test goes red. Also: chase by `is_overdue` in place of the requested date → the Monday case goes red (3 against 4); add a lot set → the no-other-object test goes red; reverse the walk → the order test goes red.
- AC 2: put back `If ..IsLeaveAsIs(option) Quit ""` in `Recheck` → `ShortTodayPlanTest` (e) goes red (no chase, "Nothing was changed.").
- AC 3: apply every leave-as-is plan, empty or not, through `Execute` with the sentence as effect → `ApproveTest` `TestALeaveAsIsChangesNoDataChecksNoAmountAndLogsThatNothingWasChanged` goes red; and check the amount for a leave-as-is → the same test goes red.
- AC 4: drop the 0-unit branch in `Text.PackList` → the `PackListTest` 0-unit case goes red ("$0.00"); store `revenuePerUnit` as anything but "0.00" for a 0-unit line → the tier 1 case goes red.
- AC 5: let `Heading` ignore `fallback` → the `PackListTest` fallback case goes red.
- AC 6: skip the put-back in `Executor.Apply` → `ShortTodayPlanTest` (b) goes red.
- AC 7: let `Check` accept a non-object record → `ShortTodayPlanTest` (c) goes red.
- AC 8: swap the by-revenue `.result` text → the catalog test and tier 3 check 4 go red.
- AC 9: skip `RecordSettled` → tier 3 check 8 goes red.
- AC 10: change a README figure → the README test goes red.
- AC 11 is a diff check with no code under test.

**Recorded mutations (Rule 19), applied, observed red, restored byte-identical (`cmp` against a copy; `git status --short` unchanged):**
- mutation: AC 1, the chase operations dropped (`operations = []`) -> `test_short_today_plan` red: `test_the_operations_are_exactly_the_chase_of_the_listed_shipments_past_their_requested_delivery_date` (both dates and options) and the Monday chase case.
- mutation: AC 1, chase by `is_overdue` in place of the requested date -> `test_short_today_plan` red: the Monday case (3 against 4) and the `EdgePlanTest` no-requested-date and nothing-past cases.
- mutation: AC 1, a `set ProductInventory` operation appended -> `test_a_pack_list_is_a_plan_and_names_no_object_but_the_shipments` and the operations test red.
- mutation: AC 1, the walk reversed (`sorted(..., reverse=True)`) -> `test_the_lines_that_need_the_part_come_first_in_the_walk_order_then_the_rest_oldest_first` red (both dates and options).
- mutation: AC 2, `If ..IsLeaveAsIs(option) Quit ""` put back in `Recheck` -> `ShortTodayPlanTest` (e) `TestAnApproveOfOldestFirstALeaveAsIsGoesThroughTheExecutorAndRecordsItsPackList` red ("the Approve is applied", "the executor was called").
- mutation: AC 2, `Set nothing` made to ignore the record (`leaveAsIs && (plan.operations.%Size() = 0)`) -> `ShortTodayPlanTest` `TestAnApproveOfOldestFirstWhoseSetOfChasesIsEmptyStillRecordsItsPackList` red (the effect is "Nothing was changed.").
- mutation: AC 2, `Set nothing` made to ignore the operations (`leaveAsIs && ('$IsObject(recordOfPlan))`) -> `ShortTodayPlanTest` `TestAnApproveOfOldestFirstWithNoRecordStillChasesTheShipment` red (the executor is not called, no chase).
- mutation: AC 3, every leave-as-is applied through `Execute` (`Set nothing = 0`) -> `ApproveTest` `TestALeaveAsIsChangesNoDataChecksNoAmountAndLogsThatNothingWasChanged` red.
- mutation: AC 3, the amount checked for a leave-as-is (the `'..IsLeaveAsIs(option) &&` guard removed in `Recheck`) -> the same `ApproveTest` case red.
- mutation: AC 4, the 0-unit branch of `Text.PackList` removed -> `PackListTest` `TestALineOfNoUnitsShowsAnEmptyPricePerUnitBesideAPricedLine` red.
- mutation: AC 4, the 0-unit price stored as "1.00" in place of "0.00" -> `test_a_line_that_needs_none_of_the_part_has_no_units_and_a_zero_price_for_each_unit` red (both dates).
- mutation: AC 5, `Heading` made to fail instead of using the fallback -> `PackListTest` `TestAHeadingWithAFallbackRendersTheKeyWhenHeldAndElseTheFallback` red.
- mutation: AC 6, the put-back call removed from `Executor.Apply` -> `ShortTodayPlanTest` (b) `TestAForcedFailureAfterTheChaseIsWrittenPutsTheShipmentBackAndLogsAFailedEntryWithNoPackList` red.
- mutation: AC 7, the `record is not an object` refusal removed from `DecisionLog.Check` -> `ShortTodayPlanTest` (c) `TestARecordWhosePackListIsMalformedFailsTheEntryBeforeAnythingIsApplied` red.
- mutation: AC 8, the by-revenue `.result` text changed ("The pack list" to "The list") -> `test_short_today_catalog` `test_the_result_sentences_state_the_pack_list_and_the_chased_shipments_word_for_word` red; and tier 3 check 4 of `short-today.test.sh` red ("the sentence is ... not the story's").
- mutation: AC 9, `RecordSettled` skipped in `Approve.Run` -> `ShortTodayPlanTest` (d) and (e) red (the candidate is not settled); and `short-today.test.sh` red at the record, pack list and "stays" (check 8) checks.
- mutation: AC 10, a README figure changed (`129 lines ship` to `128`) -> `test_readme_short_today` `test_with_step_3_on_readme_py_reads_every_marker_of_the_part_and_each_matches_with_none_skipped` red.
- mutation: (code review cr-1) Decided 10. On the instance of stack r232 only, `Recheck` was made to apply a leave-as-is whose decision the plug-in no longer returns, with an empty plan (`If 'answer.found && ..IsLeaveAsIs(option) Set plan = {"operations": []} Quit ""`). `ShortTodayPlanTest` (h) `TestAnApproveOfOldestFirstWhoseDecisionThePlugInNoLongerReturnsFailsWithNoChase` went red: applied, the candidate not failed, the entry not failed. After the restore, (h) passed again. The working tree was never edited (`git status --short` unchanged).
- mutation: (code review cr-1) AC 1. `_pack_list` was made to take its groups from the other option's figures. `test_short_today_plan` went red: `test_the_groups_equal_the_options_expected_figures` and `test_every_due_line_appears_once_and_the_lines_name_the_groups_the_counts_say`, both dates and both options. The file was restored byte-identical (`cmp`).
- shared surface (code review cr-1): on the unpatched tree, `DecisionFlowTest` `TestAChoiceThroughTheProductClosesTheIssueAndSettlesTheDecision` was red on stack r232 (the event log said "the plug-in no longer returns the decision"). With the patch it passed, and the class passed 5 of 5.

**QA pass 1 (2026-12-11), final tree 216383df:** every AC (1 to 10) already has its pinning test and a recorded mutation above (AC 11 is a diff check); every test those lines name exists; no line missing or stale, so no test was added and no mutation line changed. Two recorded mutations were re-demonstrated at tier 1 and restored byte-identical (`cmp` against a copy; `git status --short` unchanged): `operations` forced to `[]` in `short_today.plan` -> `test_short_today_plan` red (`PlanTest` and `MondayPlanTest` operations tests); the README figure `129 lines ship` changed to `128` -> `test_readme_short_today` red. Re-run on the final tree: the (loop) Python modules 303 tests OK, `ci/tests/contract-step-3.test.sh` rc 0, `ci/catalogs.py check` ok, `git diff --stat -- web contract src/OcuDocket/Api release/steps` empty. Tier 2 on one throwaway stack (q232), one class per call, each All PASSED with its total equal to its Test methods: `ShortTodayPlanTest` 7, `PackListTest` 8, `PackListEntryTest` 1, `ReadersTest` 1, `ListsReaderTest` 1, `ShortTodayListTest` 3, `ApproveTest` 28, `StopBuyingPlanTest` 5, `ShippingRulePlanTest` 7, `FigureGateTest` 3 (F-15). Stack removed. Tier 3 was not re-run (no AC lacked a demonstrated mutation that needs it). mutations_demonstrated=2 re-demonstrated this pass (17 recorded).

**Code review cr-1 (2026-12-11), after its patches:**
- Tier 1: the (loop) Python modules passed (307 tests). `ci/tests/python-unit.test.sh` passed with rc 0 (1421 tests), and `ci/static-checks.sh` passed with rc 0. `ci/tests/contract-step-3.test.sh` and `ci/catalogs.py check` were green.
- Tier 2 and tier 3 classes ran on one throwaway stack, r232: up, then `reload` after the patches, then down. One class per call; each passed with its total equal to its Test methods: `DecisionFlowTest` 5, `ShortTodayPlanTest` 8, `PackListTest` 8.
- `ci/tier3/short-today.test.sh` ran alone on its own stack: `short_today_fails=0` in 158 s.
- `git diff --stat -- web contract src/OcuDocket/Api release/steps` is empty, and no stack is left.

## Auto Run Result

Status: done
Blocking condition: none

Summary: `short_today.plan` (pack list as the log record, one `ocuChasedTime` set on each listed shipment past its requested delivery date, no other write), its catalog sentences and headings, the `customer` field of `sales.sales_orders` with both readers, `Text.PackList`'s `{key, fallback}` headings and empty price cell for a 0-unit line, Approve's plan for every option (a leave-as-is is left out of the executor only when its plan has no operation and no record), the DW-576 pin-(e) allowance, the `chased.*` figures of `expected/`, the README part `38-short-today.md`, tests at tiers 1, 2 and 3.

Files changed: `python/ocudocket/kinds/short_today.py`, `python/ocudocket/engine/sales.py`, `python/ocudocket_io/tables.py`, `src/OcuDocket/Flow/Lists.cls`, `src/OcuDocket/Flow/Approve.cls`, `src/OcuDocket/Text/PackList.cls`, `src/OcuDocket/Text/ShortToday.cls`, `expected/supplied/{2026-12-11,2026-12-14}/short-today.json`, `ci/tests/contract-step-3.test.sh`, `docs/readme/38-short-today.md`; tests `python/tests/{test_short_today_plan,test_readme_short_today}.py` (new), `test_short_today_catalog.py`, `test_short_today.py`, `test_engine_sales.py`, `test_readers.py`, `src/OcuDocket/Test/Flow/ShortTodayPlanTest.cls` (new, 7 tests), `src/OcuDocket/Test/Text/PackListTest.cls`, `ci/tier3/short-today.test.sh` (new).

Footprint extensions: `python/ocudocket/engine/sales.py`, `python/tests/test_engine_sales.py`, `python/ocudocket_io/tables.py`, `python/tests/test_readers.py`, `python/tests/test_short_today.py` (one assertion), `src/OcuDocket/Flow/Lists.cls`, `src/OcuDocket/Flow/Approve.cls`, `ci/tests/contract-step-3.test.sh`.

Review: 4 layers; patches applied: 3 (1 medium: two leave-as-is rule tests with mutations; 2 low: docstring wrap, spec notes); deferred: 0; every rejected finding is in the Review Triage Log with its reason. Follow-up review recommended: false.

Verification: implement stage (2026-12-11): the (loop) Python and shell lines green (303 tests of the named modules plus `ci/tests/contract-step-3.test.sh`, `ci/catalogs.py check`, `ci/tests/readme.test.sh`); `ci/tests/python-unit.test.sh` rc 0 (1417 tests); `ci/static-checks.sh` rc 0; `git diff --stat -- web contract src/OcuDocket/Api release/steps` empty. Tier 2 on stack s232, one class per call, each with 0 failed and its total equal to its Test methods: `ShortTodayPlanTest` 5 (7 after review), `PackListTest` 8, `PackListEntryTest` 1, `ReadersTest` 1, `ListsReaderTest` 1, `ShortTodayListTest` 3, `ApproveTest` 28, `StopBuyingPlanTest` 5, `ShippingRulePlanTest` 7, `FigureGateTest` 3. Tier 3, each alone: `short-today.test.sh` `short_today_fails=0`, `shipping-rule.test.sh` `shipping_rule_fails=0`, `approve.test.sh` `approve_fails=0` (on s232 with `OCD_TIER_*` set). Review pass: `ShortTodayPlanTest` 7 of 7 passed on s232 after the patch; the Python modules of the loop line (303 tests), `ci/static-checks.sh` rc 0, `contract-step-3.test.sh` and `catalogs.py check` green again; python-unit not re-run (the only Python change is two docstrings). No stack is left (`docker compose ls -a | grep ocd-epic-23` empty).

Residual risks: the shared Approve change (leave-as-is asks the plug-in for its plan); a shipment already chased is chased again (by-design; Epic 26's job owns it).
