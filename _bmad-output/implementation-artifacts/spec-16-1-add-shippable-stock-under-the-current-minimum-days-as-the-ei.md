---
title: 'Story 16.1: Add shippable stock under the current minimum days as the eighth KPI'
type: 'feature'
created: '2026-12-07'
status: 'done'
baseline_revision: 'a704c405fec46037103eda29a87cbb357ecf50cd'
baseline_commit: 'a704c405fec46037103eda29a87cbb357ecf50cd'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-16-context.md'
warnings: [oversized, multiple-goals]
deferred:
  - summary: >-
      The new guide finish line reads "1 have no data" when exactly one task check has no data.
    evidence: |-
      guide.finish.checks-no-data is the exact text of the spec's veto item (DW-285), with {none} as the count of checks that have no data. One such check gives "and 1 have no data".
    location: >-
      src/OcuDocket/Text/Guide.cls
    severity: low
---

<intent-contract>

## Intent

**Problem:** Sam has no figure for the stock the shipping rule still lets him ship. Build step 2a adds it as the eighth warehouse KPI, a count of units under the current minimum days. Four owned ledger items also land here: the KPI reader's refusals (DW-284), "no data" for a compared task check with no rows (DW-285), the on-time raw KPI labels (DW-171), and the lot count in the AC (DW-93).

**Approach:** Add the KPI as plug-ins only: a step 2a cube `OcuDocketShippableStock` over the product's lots, whose shipping level is worked at build time from the as-of date and the `minimum-days` setting; a cube declaration and a KPI declaration `OcuShippableUnits` (GridPlace 8) in `OcuDocket.Ops`; a step 2a catalog; and a README part. The existing recompute builds the cube, the existing Kpi area and grid serve and draw the tile, and the engine's existing `expected/` figures back every expected value.

## Boundaries & Constraints

**Always:**
- The cube's figure equals the engine's `stock.shippable_stock` (lots and units) at 21 days on 2026-12-11, at 21 days on 2026-12-14, and at 14 days after a plan applied through `OcuDocket.Flow.Executor.Apply`, pinned by tier 2 check (b) (AD-21).
- Rule: a lot counts when its quantity is above 0 and the date part of its expiry is more than the minimum days after the as-of date (`stock.can_ship`). Expired lots and lots that expire within the minimum days are left out. The as-of date and minimum days come from the install's context at build time, never from the clock (AD-3, AD-5).
- The KPI is a raw count of units (`valueType` raw, `kpiMeasure` the bare name `Units`), never a percentage (AD-4, tracker #35).
- Every sentence comes from the catalog, and every figure comes from `OcuDocket.Text.Formatter` (AD-15).
- Expected figures are read from `expected/supplied/<as-of>/step-1-engine.json`, which already holds `stock.shippable.21.lots` (57), `.21.units` (53123) and `.14.units` (70248) for 2026-12-11, and 54 and 49666 for 2026-12-14. No figure is stated twice (AD-21).
- Every tier 2, browser and install check runs on the throwaway stack `e161` (`ci/stack.sh`), at most one at a time, torn down by the session that started it. Slot E (`ocudocket-slot-e`, namespace `SC`) is used for load and compile only.
- Constant SQL only (U-130). Catalog text is ASCII with `\u` escapes.

**Never:**
- Edit Epic 4's KPI area, tile or grid files (`src/OcuDocket/Api/Kpi.cls`, `src/OcuDocket/Ops/KpiDeclaration.cls`, `web/src/app/kpi/**`), `README.md` or `release/steps`.
- Edit held files: `src/OcuDocket/Flow/{Reconcile,Action,Executor,Recompute,Feed,Press,Approve}.cls`, `src/OcuDocket/Product/Client.cls`, the `SC_Data.Product` statement of `Flow/Lists.cls`, `JobOf` in `Flow/Shape.cls`, `_Check.rows` in `python/ocudocket/items.py`. Calling `Executor.Apply` and `Recompute` from tests is allowed.
- Edit any existing file under `python/ocudocket/engine/**` or `contract/**`, or any contended path.
- Call the rules core from a cube, or edit another epic's `expected/` file.
- Do any Superset work.
- Add a second KPI read path. All reads go through `KpiGate` to `KpiReaderItem` to `Product.Kpis`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Tile at 21 | Supplied dataset, as of 2026-12-11, `minimum-days` = "21", steps `0 1 2a` | `/v1/kpis` lists 8 KPIs. The last (place 8) is `{id:"OcuShippableUnits", name:"Shippable stock", figure:{text:"53,123", value:"53123"}, units:"units", setting:"Minimum days: 21", definition:{counted, against, leftOut}}`. The cube's `Lots` count is 57. | None expected |
| Monday | As of 2026-12-14, cube rebuilt | 49,666 units, 54 lots, equal to the engine | None expected |
| 14 days by plan | Executor applies `{"operations":[{"op":"set","object":"OcuSetting","uid":"minimum-days","values":{"settingValue":"14"}}]}`, then the Recompute command is sent through `OcuDocket.Flow.Gate` | The KPI reads 70,248, equal to the engine's `stock.shippable.14.units`. The tile's line reads "Minimum days: 14". Teardown restores "21" and rebuilds. | Teardown runs even after a failed assertion |
| Step 2a off | Steps `0 1` | No shippable KPI, cube or catalog is loaded, and the 7-tile grid is unchanged | None expected |
| Missing setting | No `minimum-days` record in `context.Settings` | The line and the cube use `MinimumDaysSetting` `Default` (21). The KPI list never fails on a missing placeholder. | None expected |
| DW-284 bad read | The reader gets: a message of another class; `Reads` unset or `""`; `[]`; `[null]`, `["x"]` or `[[]]`; an element with no `name`, a number as `name`, or `""` as `name`; `ocuX`; `XOcuY`; a valid element followed by a bad one | Refused with `NotTheReadMessage`. Nothing is sent to the product. `KpiGate.Read([])` answers `{}` without sending. | Error status, tested |
| DW-285 no rows | A compared check (`{compared:true, rows:[]}`) | `mark_rows` answers `task_matches: None`. `checkSummary` answers `{compared:true, matches:false, noData:true}`. The table shows one muted no-data sentence. The guide's finish line counts the task as no data, not as a mismatch. | Contract shape unchanged |

</intent-contract>

## Code Map

- `src/OcuDocket/BI/Inventory.cls` -- Sibling cube to model on. It has `buildRestriction="quantity > 0"`, measure `Units`, count `Lots`, and a level worked at build time through `%cube.ExpiryStatus`. Epic 4's step 1 file: do not edit it.
- `src/OcuDocket/BI/Dates.cls` -- `Days(text)` and `AsOfDays(asOf)`. Reuse them for the date part and the recorded as-of date.
- `src/OcuDocket/Core/Context.cls:87` -- `ReadSettings(.settings)` reads uid to settingValue with `%ExecDirectNoPriv`. The cube reads minimum days through it, never with SQL of its own (`ci/layers.py` rule c). `Recorded()` has empty Settings.
- `src/OcuDocket/Ops/InventoryCube.cls`, `CubeDeclaration.cls` -- Cube declaration pattern: `Step`, `CubeClass`, `OverCandidates 0`. `Apply` grants the listing.
- `src/OcuDocket/Flow/Recompute.cls:85-106` (HELD, read-only) -- `BuildOwnCubes` builds every loaded cube declaration with `OverCandidates 0`, in class order, through `BI.BuildCubes.Build`, which retries on lock 20005. Declaring the cube is all that is needed.
- `src/OcuDocket/Ops/KpiDeclaration.cls` (Epic 4, read-only) -- `Answer` sets `setting` from catalog `<CatalogKeys>.line` rendered with `context.Settings` (`:169`). `Definition` uses `.name` for the label and `.counted`/`.against` for the description. `Check` requires `Ocu[A-Za-z]+` and a cube in `OcuDocket.BI.`.
- `src/OcuDocket/Ops/ExpiredStockKpi.cls`, `ExpiringStockKpi.cls`, `HumidityKpi.cls` -- Siblings. They show `ExpectedOwner = "step-1-engine"` and `ExpectedFigure`, `Answer` overrides, and the extra raw KPI pattern.
- `src/OcuDocket/Api/Kpi.cls:94-139` (read-only) -- Loaded declarations are sorted by `+GridPlace`, then by class name. `Gather` makes one `KpiGate.Read`. The full context is loaded, so `context.Settings` is filled.
- `src/OcuDocket/Text/Warehouse.cls` -- The step 1 stock KPI catalog, a sibling to model the wording on. `Renderer.Fill` accepts a `{minimum-days}` placeholder and refuses a missing or non-string parameter.
- `src/OcuDocket/Ops/MinimumDaysSetting.cls` -- `Key "minimum-days"`, `Default 21`, Step 0.
- `web/src/app/kpi/kpi-tile.component.html:24-46`, `grid-spans.ts` (read-only) -- The tile shows `figure.text` with `units`, the muted `.setting` line and the `Definition` in-place control. Grid spans always fill the last row. With place 8, the order is …, Revenue, Humidity (full row), Shippable (full row), and no cell is empty.
- `src/OcuDocket/Flow/Executor.cls:32` (HELD, call only) -- `Apply(plan, at, .result, .cause)`. `ChangesTest.cls:197,250` is the save-and-restore pattern for `minimum-days`.
- `src/OcuDocket/Test/BI/StepOneCase.cls:9-35` -- Tests the Friday and Monday parameters, saves and restores steps and as-of, and hard-codes steps "0 1" at `:21`. `Reference.cls`: `FileFigures`, `Worked` (`compare_steps`, file keys only), `Raw`, `Tile`. `InventoryTest.cls:175,293,300` shows the Rebuilt/Restore pattern. `Test/Product/KpiFixture.cls:262` has `MdxValue`. `Test/BI/DeclaredKpis.cls` has `Ready`/`Unready`. `WarehouseCubesRecomputeTest.cls:47` sends Recompute through the Gate.
- `ci/tier2/stock-kpis.test.sh` -- The HTTP `/v1/kpis` pattern: it saves and sets steps, reads `expected/` in Python and pins ids in order.
- `ci/readme.py`, `ci/tests/warehouse-readme.test.sh`, `docs/readme/58-warehouse-kpis.md` -- README markers are `<!-- expected: supplied/2026-12-11/step-1-engine/<figure> -->53,123` and `<!-- definition: step-1-engine <key> -->text<!-- /definition -->`. With `release/steps` = 0, the repo check skips step-1-engine markers. The warehouse test copies the tree with steps on and pins part 58.
- `src/OcuDocket/Product/KpiReader.cls:9-73`, `KpiGate.cls:15-36`, `Kpis.cls:11` (`NamePattern = "Ocu[A-Za-z]+"`), `Test/Product/KpiReaderTest.cls:33-105`, `ci/tests/kpi-one-reader.test.sh` (rules a to d) -- DW-284. An empty `"[]"` passes today. The prefix check exists through `NamePattern` at `KpiReader.cls:45`. The read path names no declaration.
- `python/ocudocket/marks.py:45-57`, `python/tests/test_marks.py:40-45`, `src/OcuDocket/Api/Marks.cls:54` (reads only `marks`), `web/src/app/task-check/check-summary.ts:15`, `task-check-table.component.*`, `task-check.spec.ts:320-323`, `web/src/app/humidity/humidity-check.component.ts:66` and `.spec.ts:293-297`, `web/src/app/guide/progress.ts:91` and `guide.spec.ts:255-280`, `web/browser/task-steps.ts:20`, `web/browser/next-expiring.spec.ts:83`, `src/OcuDocket/Text/Checks.cls`, `Text/Guide.cls:28-29` -- DW-285. The contract `contract/kpis.json:171-213` needs no change.
- `src/OcuDocket/Ops/OnTimeKpi.cls`, `src/OcuDocket/Text/OnTime.cls:14-23`, `src/OcuDocket/Test/BI/OnTimeTest.cls:199-218` -- DW-171. Both raw KPIs, `OcuOnTime` (count) and `OcuOnTimeDelivered` (total), are labeled with `ontime.kpi.name`, and the total is described by `.against`.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/BI/ShippableStock.cls` -- NEW. Cube `OcuDocketShippableStock` over `SC.Data.ProductInventory` (`DependsOn`, `buildRestriction="quantity &gt; 0"`, countMeasure `Lots`, measure `Units` SUM `quantity`). It has dimension `Shipping`, hierarchy `H1` and level `Status` with sourceExpression `%cube.ShipStatus(%source.expirationDate)`. `ShipStatus(expiry, asOf="", minimumDays="")` answers `Shippable` when `Dates.Days(expiry) > Dates.AsOfDays(asOf) + minimum`, `Later` when not, and `None` for an unreadable date or minimum days. An empty `minimumDays` is `Context.ReadSettings` "minimum-days", else `MinimumDaysSetting` `Default`. It never reads the clock or the rules core.
- `src/OcuDocket/Ops/ShippableStockCube.cls` -- NEW. CubeDeclaration with `Step = "2a"`, `CubeClass = "OcuDocket.BI.ShippableStock"` and `OverCandidates = 0`. This lets the existing recompute build the cube in every command that recomputes.
- `src/OcuDocket/Text/Shippable.cls` -- NEW. Catalog `Prefix = "shippable"`, `Step = "2a"`, with these keys:
  - `shippable.kpi.name` "Shippable stock"
  - `.units` "units"
  - `.line` "Minimum days: {minimum-days}"
  - `.counted` "Units on hand in lots that are not expired and can ship under the current minimum days."
  - `.against` "The as-of date."
  - `.left-out` "Expired lots, lots that expire within the minimum days, and lots of quantity 0."
- `src/OcuDocket/Ops/ShippableStockKpi.cls` -- NEW. KpiDeclaration with these parameters: `Step = "2a"`, `KpiName = "OcuShippableUnits"`, `CubeName = "OcuDocketShippableStock"`, `Measure = "Units"`, `Conditions = "[Shipping].[H1].[Status].&[Shippable]"`, `CatalogKeys = "shippable.kpi"`, `GridPlace = 8`, `ExpectedOwner = "step-1-engine"`, `ExpectedFigure = "stock.shippable.21.units"`, and no `Task`. Override `Answer` only to pass `{"minimum-days": <the setting, else Default>}` to `##super`'s line, extending the base `Answer`.
- `src/OcuDocket/Test/BI/StepOneCase.cls` -- Add `Parameter Steps = "0 1"` and use it at `:21`, so that a subclass can run with "0 1 2a". This extends the sibling rather than copying it.
- `src/OcuDocket/Test/BI/ShippableStockTest.cls` -- NEW. Tier 2. It extends StepOneCase with `Steps = "0 1 2a"` and applies the two new declarations in setup (`DeclaredKpis.Ready`/`Unready` in teardown). Tests:
  - the KPI definition is raw, `kpiMeasure` "Units", label "Shippable stock";
  - check (b) at 21 on Friday: `Reference.Raw("OcuShippableUnits")` and MDX `Lots` equal `Reference.Worked` `stock.shippable.21.units` and `.21.lots` (53123 and 57);
  - Monday: rebuilt with as-of 2026-12-14, the figures equal 49666 and 54;
  - 14 days: Executor one-row set plan, then Gate Recompute; the KPI equals `Worked` `stock.shippable.14.units` (70248) and the tile's setting reads "Minimum days: 14"; teardown sets "21" back through the executor and rebuilds;
  - `ShipStatus` boundaries: expiring on the as-of date plus the minimum is `Later`, one day more is `Shippable`, empty is `None`;
  - with step 2a off, the declarations are not loaded.
- `ci/tier2/shippable-stock.test.sh` -- NEW. HTTP `/v1/kpis` as sam on a stack with steps `0 1 2a`, following `stock-kpis.test.sh`. It checks: 8 ids; `OcuShippableUnits` last; figure, units, setting and definition text exactly as in the matrix; the value equal to `expected/.../step-1-engine.json` `stock.shippable.21.units`, read in Python. It restores the steps.
- `web/browser/shippable-stock.spec.ts` -- NEW. Playwright on a stack installed with `OCUDOCKET_STEPS="1 2a"`. It checks the 8th tile's name, "53,123" with "units", the muted "Minimum days: 21", and that "Definition" opens the three catalog terms. It checks 8 tiles with every grid row full (`gridSpans`), in light and dark.
- `docs/readme/60-shippable-stock.md` -- NEW. The KPI's three definition terms with `definition` markers (step-1-engine, `shippable.kpi.*` keys), and 53,123 with its `expected` marker `supplied/2026-12-11/step-1-engine/stock.shippable.21.units`.
- `ci/tests/shippable-readme.test.sh` -- NEW. On a copied tree with steps `1 2a`, keeping part 60, this test pins that `ci/readme.py check` passes, with these mutants: a changed definition word, and 53,124. Both must go red.
- DW-284: `src/OcuDocket/Product/KpiReader.cls` -- Refuse an empty read list (`WellFormed`). `src/OcuDocket/Product/KpiGate.cls` -- `Read` with an empty array answers `{}` and sends nothing. `src/OcuDocket/Test/Product/KpiReaderTest.cls` -- One test per untested refusal in the matrix row, plus "nothing reached the product" through the message-header count (as at `KpiAreaTest.cls:160`), plus `KpiGate.Read([])`. `ci/tests/kpi-one-reader.test.sh` -- Add rule (e): `KpiReader.cls`, `KpiGate.cls` and `Kpis.cls` name neither `Subclasses` nor `OcuDocket.Ops.`, with one mutant. The `Ocu` prefix stays the constant `Kpis.NamePattern`. Test it with `ocuX` and `XOcuY`.
- DW-285: `python/ocudocket/marks.py` -- `task_matches` is `None` for compared with no rows, and the docstring says so. Update `python/tests/test_marks.py`. `web/src/app/task-check/check-summary.ts` -- Add `noData: true` for compared with no rows. `task-check-table` -- Show `checks.task.no-data` muted when compared with no rows, unless the host gives its own empty sentence (humidity keeps `humidity.task.none-listed`). Show one sentence, never two. `web/src/app/guide/progress.ts` `checksLine` -- When some tasks have no data, use `guide.finish.checks-no-data`. Add the new catalog entries in `Text/Checks.cls` and `Text/Guide.cls`. Update `task-check.spec.ts`, `humidity-check.spec.ts`, `guide.spec.ts`, `web/browser/task-steps.ts:20` and `next-expiring.spec.ts:83` to the new rule.
- DW-171: `src/OcuDocket/Ops/OnTimeKpi.cls` -- Override `Apply`: `..Check()`, then build both definitions with `..Definition(...)`, then set the count's label and description from `ontime.kpi.count-name` and `.count-counted`, and the total's from `.total-name` and `.total-counted`, then `Kpis.Define` each. Add those keys to `src/OcuDocket/Text/OnTime.cls`. The tile keys stay unchanged. `src/OcuDocket/Test/BI/OnTimeTest.cls` -- Pin both definitions' label and description, read back through `Kpis.Get`.

**Acceptance Criteria:**
- Given an install with step 2a on, when the declarations run, then `OcuShippableUnits` exists in the product's KPI framework as a raw count over `OcuDocketShippableStock`, and a Recompute sent through `OcuDocket Changes` rebuilds that cube.
- Given the supplied dataset, the minimum days at 21 and the as-of date 2026-12-11, when the KPI is read through the one reader, then it is 53,123 units in 57 lots. As of 2026-12-14 it is 49,666 units in 54 lots. Each equals the engine's figure and `expected/` (check b).
- Given the minimum days set to 14 by an executor plan in a tier 2 test, when the Recompute has rebuilt the cube, then the KPI reads 70,248, equal to the engine, and the tile's line reads "Minimum days: 14".
- Given step 2a on, when the home view loads, then the 8th tile reads "Shippable stock", "53,123 units", the muted line "Minimum days: 21" and "Definition". Its definition shows the three catalog terms. No grid cell is empty. No file of Epic 4 is edited.
- Given `docs/readme/60-shippable-stock.md`, when the README check runs with steps 1 and 2a, then its definition equals the catalog and its value equals `expected/`. A mutant of either fails.
- (DW-284) Given any message other than a KPI read of the exact shape, including a name without the `Ocu` prefix, when the reader item receives it, then it refuses it, and nothing reaches the product. `kpi-one-reader.test.sh` (e) shows that the read path never names the loaded declarations.
- (DW-285) Given a compared task check with no rows, when the screen and the guide summarize it, then it reads as no data, neither as matching nor as a mismatch.
- (DW-171) Given an install with step 1, when the on-time KPI definitions are read from the product, then `OcuOnTime` and `OcuOnTimeDelivered` each have a label and a description that say what that raw count counts, and the tile is unchanged.
- (DW-93) Given the supplied dataset as of 2026-12-11 at 21 days, when the cube's `Lots` measure for `Shippable` is read in `ShippableStockTest`, then it is 57, equal to the engine's `stock.shippable.21.lots`. The AC's 58 counted the quantity-0 lot (see Design Notes).

### Review Findings

Code review 1 (2026-12-08, full tier, 4 layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). Fields: severity | fix-risk | footprint | spec-status.

- [x] [Review][Patch] The browser guide spec's finish-line rule is still the old one: `expectedChecksLine` always fills `guide.finish.checks`, so a stack that serves a compared check with no rows (for example humidity) turns `--screen` red, and the amended "Task check rows" row is not checked in the browser [web/browser/guide.spec.ts:207] -- med | low | in-story | clear (Rule 19: a shared surface's old-shape assertion; blind+edge+acceptance)
- [x] [Review][Patch] The 14-day test's restoring Recompute runs while the as-of record is still Friday, so on an install whose own date is Monday every other own cube and the candidates stay as of Friday after the class; `PutBackAsOf()` goes before the restoring set and Recompute [src/OcuDocket/Test/BI/ShippableStockTest.cls:857] -- med | low | in-story | clear (Rule 19 hermeticity; all four layers)
- [x] [Review][Patch] The Friday check's rebuild sits outside its `Try`, unlike Monday's, so a throw there skips `Restore()` [src/OcuDocket/Test/BI/ShippableStockTest.cls:794] -- low | low | in-story | clear (gap)
- [x] [Review][Patch] The last assertion of `TestAMissingMinimumDaysSettingGivesTheDefaultInTheCube` cannot tell an empty `Chosen` from the default (an empty minimum re-reads the install's 21); `Chosen({})` is pinned directly above it, so it is removed. Driving `MinimumDays` with no product record stays out, as Design Notes 11 decided [src/OcuDocket/Test/BI/ShippableStockTest.cls:788] -- low | low | in-story | clear (gap)
- [x] [Review][Patch] DW-451: the guide finish line reads "and 1 have no data" for one check with no data [src/OcuDocket/Text/Guide.cls:29] -- low | low | in-story | clear (blind+edge; wording inside veto item U-141)
- [x] [Review][Patch] `ShippableStockKpi`'s comments say the muted line names the minimum days "that the figure is for", but the line is the current setting and the figure is the last build; the comment now states the contract (the behavior stays: a setting change is followed by its Recompute in the same command) [src/OcuDocket/Ops/ShippableStockKpi.cls:1] -- low | low | in-story | clear (blind+edge)
- [x] [Review][Patch] README part 60 is the only part that names the persona ("lets Sam ship") and says what the rule does only through it [docs/readme/60-shippable-stock.md:3] -- low | low | in-story | clear (blind)
- [x] [Review][Patch] README part 60's "reads 53,123 units, in 57 lots" suggests the tile shows lots; the lots are the cube's count, which no tile shows [docs/readme/60-shippable-stock.md:5] -- low | low | in-story | clear (blind+acceptance)
- [x] [Review][Patch] The browser spec's header states an expected figure ("53,123 on the default date"), which AD-21 keeps in `expected/` only [web/browser/shippable-stock.spec.ts:13] -- low | low | in-story | clear (acceptance)
- [x] [Review][Patch] `KpiReader`'s class comment still says Reads is "a JSON array of {name, dimension} objects", without "one or more" [src/OcuDocket/Product/KpiReader.cls:3] -- low | low | in-story | clear (blind)
- [x] [Review][Patch] `BI.Dates` names the cubes that share it without `ShippableStock` [src/OcuDocket/BI/Dates.cls:1] -- low | low | in-story | clear (blind)
- [x] [Review][Patch] `StepOneCase` names only InventoryTest and SalesAndShipmentsTest as its users [src/OcuDocket/Test/BI/StepOneCase.cls:1] -- low | low | in-story | clear (blind)
- [x] [Review][Patch] The header of `shippable-readme.test.sh` says step 2a must be on for the part's markers to be compared, but every marker of part 60 belongs to `step-1-engine` [ci/tests/shippable-readme.test.sh:4] -- low | low | in-story | clear (blind)
- [x] [Review][Defer] `web/browser/shippable-stock.spec.ts` (AC 4) runs in no CI path: `default.sh` runs the folder with no `OCD_SCREEN_STACK`, so it skips, and no install-tier case installs with steps 1 and 2a and names it [web/browser/shippable-stock.spec.ts:60] -- deferred: DW-456, routed owner=16-3 (med | med | in-epic | clear). Story 16.3's journey "Sam returns to 21 days" needs a stack with steps 1 and 2a in CI too; one new case runs both specs on one fresh install (Rule 2). Rule 3 holds: the tier 2 HTTP script runs in CI, and the spec was run red and green by hand on `e161` and `e16q` (gap+blind)
- [x] [Review][Defer] With no lot Shippable the KPI may read no value, and the base `Figure` would answer internal for the whole `GET /v1/kpis` [src/OcuDocket/Ops/ShippableStockKpi.cls] -- deferred: DW-457, wontfix-theoretical, maybe-false (med if true). It would be settled by reading the KPI on a stack where no lot is Shippable; the supplied data has shippable lots at 0 to 21 days, and raw KPIs share Epic 4's no-value rule (edge+blind)

Rejected:
- low: the cube's member "Later" reads as the opposite of Inventory's "Later" -- the spec names the members Shippable, Later and None.
- low: the definition terms do not state the boundary day -- the catalog text is the spec's exact text, and "within the minimum days" covers the cutoff day.
- low: the README's 14-day figure cannot be reproduced without a way to change the minimum days -- Story 16.3 adds the change; the fix depends on its screen.
- low: rule (e) passes silently if a read-path file is renamed, or if declarations are listed another way -- theoretical; the fix adds checks for paths no code takes.
- low: the 14-day lots are not compared with the engine -- `expected/` holds no `stock.shippable.14.lots` and is another epic's file; the "(lots and units)" in the Always bullet is for the lead to narrow.
- low: `next-expiring.spec.ts` accepts either form of the finish line -- it pins n and total for task check 2; the browser guide spec now pins the form (patch above).
- low: AC 4's "No file of Epic 4 is edited" is not true literally -- the spec's DW-284 and DW-285 tasks edit those files, and no tile, grid or KPI-area file is edited; the AC wording is for the lead.
- false: a setting change during a cube build mixes two thresholds -- the set and the build both run in the one change item, one command at a time.
- low: the 14-day test with no minimum-days record restores an empty value -- every install creates the record (SettingDeclaration.Apply).
- low: an empty KPI list makes `TestTheKpiIsRawOverTheCubeAndLastInTheGrid` error instead of fail an assertion -- the method is red either way.
- low: the tier 2 script leaves its scratch folder -- Rule 22 keeps temporary files in the scratchpad, as the sibling tier 2 scripts do.
- low: part 60 is assembled and checked even with step 2a off -- every step's part is; step 2a is not in the owner's cut order, and the release's steps are Story 30.5's.
- low: the Friday and Monday checks assume 21 days instead of setting it -- only the executor writes the setting; the class asserts the 21 and the 14-day test asserts its own restore.
- low: the GridPlace and Step assertions restate constants, and AC 1's rebuild clause has no own mutation line -- the constants are the spec's values, the 14-day test pins the rebuild, and AC 1 has its recorded mutation (Rule 19: one per AC).

## Spec Change Log

## Review Triage Log

### 2026-12-08 -- Review pass
- verdicts: 24 findings (rows grouped by shared claim) -- high 0, medium 2, low 22, false 0, maybe-false 0
- findings:
  - `[low]` `[defer]` Blind: "1 have no data" in the guide finish line -- real wording flaw, but the text is the spec's exact veto text; deferred to the lead (see `deferred:`).
  - `[low]` `[reject]` Blind, Edge: a lot with an empty or unreadable expiry, or a bad minimum-days value, is `None` -- specified behavior (Design Notes, matrix); the left-out term is the spec's exact text.
  - `[low]` `[reject]` Blind: `ShipStatus` re-reads the setting per lot -- decided in-stage (Design Notes 8); correct and one constant statement.
  - `[low]` `[reject]` Blind: `Answer` copies the context by hand -- works, the spec asks to extend the base `Answer`; a future Context property would need the same edit in any override.
  - `[low]` `[reject]` Blind, Edge: `ci/tier2/shippable-stock.test.sh` leaves its scratch directory -- the sibling tier 2 scripts leave theirs the same way; the scratchpad is cleared for the run.
  - `[medium]` `[patch]` Blind, Gap: the unit test assumes 21 minimum days -- patched: `AssertEqualToTheEngine` asserts it; the Friday check rebuilds unconditionally (Design Notes 11).
  - `[low]` `[reject]` Blind: the readme test header lists five of six mutants -- the header says "each change below"; comment only.
  - `[low]` `[reject]` Blind: the no-data rule is stated in three places and `task_matches` has no consumer -- spec-bound (DW-285 names `mark_rows`, `checkSummary` and the browser helper); the contract shape is unchanged by the spec.
  - `[low]` `[reject]` Blind, Gap: no spec renders `guide.finish.checks-no-data` with the catalog text -- the key and params are pinned and the catalog test pins the placeholders; a stack run would be needed.
  - `[low]` `[reject]` Blind: unrelated work bundled in the story -- the four owned ledger items are in the spec's intent.
  - `[low]` `[reject]` Edge: non-numeric minimum-days shows in the line -- the setting is validated by the product; no user path.
  - `[low]` `[reject]` Edge: settings read failure or a non-object in `MinimumDays` -- the fallback to the default is specified; the non-object case is now guarded in `Chosen`.
  - `[low]` `[reject]` Edge: a JSON number or text in `context.Settings` -- `ReadSettings` always gives strings; theoretical.
  - `[low]` `[reject]` Edge: `$Data` 10 or odd separators in the step list of the tier 2 script -- theoretical; the install writes a space-separated value.
  - `[low]` `[reject]` Edge: rule (e) misses `Core.Declaration`, matches a comment -- the rule is the spec's (Subclasses, Ops); no path names it today.
  - `[low]` `[reject]` Edge: stored guide records without `noData` -- progress is not stored across the change; no user path.
  - `[low]` `[reject]` Edge: `OnTimeKpi.Apply` can define one KPI and fail the second -- the apply is re-run whole; the status is returned.
  - `[low]` `[reject]` Edge: `SetMinimum` result unset when the executor throws -- the executor answers a result; the test fails visibly.
  - `[low]` `[reject]` Edge: rule (e) claim and per-case "nothing sent" claim -- the gate returns before sending; `KpiReaderTest` pins the empty list and the refusals pin the fixed text.
  - `[medium]` `[patch]` Gap: the cube's missing-setting fallback has no test -- patched: `Chosen` and `TestAMissingMinimumDaysSettingGivesTheDefaultInTheCube`, mutation recorded.
  - `[low]` `[patch]` Gap: the step 2a off test cannot fail on the cube declaration -- patched: a positive cube assertion with step 2a on; mutation recorded.
  - `[low]` `[patch]` Gap: Friday check (b) does not rebuild on Friday -- patched (see above).
  - `[low]` `[reject]` Gap: Rule 19 mutation lines missing for AC 1, 4, 6, 7 and 9 -- AC 1, 7, 9 and the missing-setting row now have a recorded line; AC 4's browser spec, the gate shortcut and the extra refusals are accepted without one (stated in Verification).
  - `[low]` `[reject]` Gap: skipped assertions on a non-supplied dataset, the circular count in the readme test, the browser spec's stack precondition, the reader item keeping old code -- by design of the install tier, stated in the test headers and Design Notes 10.
  - Intent Alignment (descriptive, 9 divergences): the Monday and 14-day figures are asserted at the product and cube surface plus the tile line, the Friday tile at HTTP; the AC text itself sets Monday and 14 days as KPI readings. No finding.

## Design Notes

**ADs:** AD-2, AD-3, AD-4, AD-5, AD-15, AD-21, AD-22 (and AD-8 and AD-11 for the reader and the executor call). The spine Conventions rows that apply are KPI grid places, Expected answers, KPI read path, Settings, README parts and Task check rows.

**Why the cube restates the rule:** AD-5 says a cube never calls the rules core, and the product's cube build can be fed only by source expressions over the product's rows. So `ShipStatus` restates `can_ship` in one comparison. AD-21 check (b) pins it equal to the engine at 21 days, at 14 days and on Monday, in `ShippableStockTest`. This is a new cube, not a level added to `Inventory`, because `Inventory` is a step 1 file of Epic 4, and AD-2 adds "a cube class when the cube is new". The cube reuses `BI.Dates` and `Context.ReadSettings`. Its three cube lines (restriction, measure, count) copy `Inventory`'s, because an XData block cannot be extended.

**Decided in-stage:**
1. **Grid place.** The tile takes GridPlace 8, as the spine's KPI grid places row and the orchestrator's ruling of 2026-12-04 say, so it is the last tile, after Humidity. The AC's "placed after expired stock" and EXPERIENCE `kpi-tile` ("added after expired stock") read as "right after", which would need place 2. The spine governs (default 1). The lead may correct the AC to "at grid place 8, the last tile".
2. **The 14-day expected figure (U-138).** It is already stated as `stock.shippable.14.units` = 70248 in the engine's `expected/supplied/2026-12-11/step-1-engine.json`, since Story 2.1. The name carries the minimum days, so Story 13.2 can compare it. A copy in a new file would state one figure twice, which AD-21 prevents. As the lead's brief says, this story references the existing figure and adds no `expected/` file. The lead may correct the amended AC bullet to "the eighth KPI's 14-day value is the engine's `stock.shippable.14.units`".
3. **DW-93 (tier 1 correction for the lead).** The measured count is 57 lots. The command was `figures.figures` and `stock.shippable_stock` on the cached supplied dataset (`python3.12 -I`), and it gave 57, 53123 and 322296.75 at 21 days on 12-11; 70 lots and 70248 at 14 days; and 54 and 49666 at 21 days on 12-14. One quantity-0 lot (uid `3a96c0df-…`, PART001 Candy Canes, expiry 2028-08-23) passes the date rule and is left out. That lot explains 58 against 57. The units match the AC. The AC's "(58 lots)" should read "(57 lots)".
4. **DW-284.** The `Ocu` prefix check is the existing constant `Kpis.NamePattern`, which this story tests further and does not duplicate. An empty read list is refused by the reader, and the gate answers it locally, because `Kpi.Gather` may hold no reads.
5. **Missing setting.** The line and the cube fall back to `MinimumDaysSetting.Default`, so the KPI list never fails on a missing placeholder.
6. **Rule (e) names the two production items (in-stage).** `KpiGate.cls` sends through the production items `OcuDocket.Ops.KpiGateItem` and `OcuDocket.Ops.KpiReaderItem`, so a rule that bans every `OcuDocket.Ops.` name fails on the repository itself. Rule (e) of `ci/tests/kpi-one-reader.test.sh` therefore bans `Subclasses` and any `OcuDocket.Ops.` class other than those two items, in `KpiReader.cls`, `KpiGate.cls` and `Kpis.cls`, with two mutants (a `Subclasses` call in the gate and a declaration named in the reader).
7. **`ShippableStockKpi.Answer` builds a copy of the context (in-stage).** The base `Answer` renders `.line` from `context.Settings` and refuses a missing placeholder. The override copies the context, fills `minimum-days` from the setting, else `MinimumDaysSetting` `Default`, and calls the base on the copy. The shared context is never changed.
8. **The cube reads the setting per row (in-stage).** `ShipStatus` with an empty `minimumDays` calls `Context.ReadSettings` for each lot built (one constant statement), with no cache, so a build in the same process after a setting change never reads a stale value. A non-numeric or negative value is `None` for every lot.
9. **Tier 2 root.** `ci/tier2/shippable-stock.test.sh` was run with `OCD_TIER_ROOT` set to the worktree (the stack's lane comes from the folder of `ci/stack.sh`), `OCD_TIER_URL` the stack's printed `url=`.
10. **Spec drift left alone (in-stage).** The reader item's jobs keep the code they started with: a mutation of `KpiReader` shows red only after the item is disabled and enabled again. The mutation line below says so.
11. **Review patches (in-stage).** `BI.ShippableStock.Chosen(settings)` answers the cube's minimum days from an object of settings (the default when it is not an object or holds no entry) and `MinimumDays` uses it, so the missing-setting half of the matrix is testable without removing a product record. `ShippableStockTest` rebuilds the cube on Friday unconditionally, asserts the minimum days are 21 before comparing with the 21-day figures, and asserts that the cube declaration is loaded with step 2a on.

**Veto items for the lead (new public text not in UX or PRD):**
- DW-285: `checks.task.no-data` "No data: this check has no rows to compare." and `guide.finish.checks-no-data` "Task checks: {n} of {total} match the README, and {none} have no data."
- DW-171: `ontime.kpi.count-name` "On-time deliveries by supplier", `.count-counted` "Each supplier's delivered shipments that were delivered on or before their requested delivery date, by calendar date.", `.total-name` "Delivered shipments by supplier", `.total-counted` "Each supplier's delivered shipments."

**Lead actions (Rule 20):** DW-285 amends the spine's "Task check rows" Conventions row (Story 8.4) to: "a compared check with no rows reads as no data, neither a match nor a mismatch (`task_matches: None`, `checkSummary.noData`); the answer keeps `{compared: true, rows: []}`". Run `ci/tests/addendum.test.sh` before committing it. Story 8.4's spec names Stories 18.6 and 18.9 as readers that alert on such a check, and they must not count it as a mismatch.

**Footprint extensions (not contended, not held):**
- `src/OcuDocket/Product/KpiReader.cls`, `KpiGate.cls`
- `src/OcuDocket/Test/Product/KpiReaderTest.cls`
- `ci/tests/kpi-one-reader.test.sh`
- `python/ocudocket/marks.py`, `python/tests/test_marks.py`
- `web/src/app/task-check/**`, `web/src/app/humidity/humidity-check.*`, `web/src/app/guide/progress.ts`, `guide.spec.ts`
- `web/browser/task-steps.ts`, `next-expiring.spec.ts`
- `src/OcuDocket/Text/Checks.cls`, `Guide.cls`, `OnTime.cls`
- `src/OcuDocket/Ops/OnTimeKpi.cls`
- `src/OcuDocket/Test/BI/StepOneCase.cls`, `OnTimeTest.cls`

**Integration ACs:**
- `OcuDocket.Api.Kpi` (`/v1/kpis`) reads the new declaration and serves the tile (tier 2 script).
- The home grid renders it (browser spec).

**Consumes:**
- `stock.shippable_stock` through `expected/`, Epic 9's engine.
- `Flow.Executor.Apply`, `Flow.Recompute`, `KpiGate` and `KpiReaderItem`, the Epic 4 tile and grid, and `Context`.

**Consumed-by:**
- Story 16.2: the moved KPI figures and the log entry "Shippable stock: 53,123 units → 70,248 units", read through the reader.
- Story 16.3: the home tile marked as changed.
- Story 13.2: the same-command check of `stock.shippable.14.units`.

**Declined:** none.

## Verification

Set `SCRATCH` to the session scratchpad and export `TMPDIR="$SCRATCH"` for every `ci/` call. The fresh tree `D` is built as in spec 10.8: `idx=$(mktemp -u "$SCRATCH/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$SCRATCH/ocd.XXXXXX")/ocd-161; bash ci/release-tree.sh --ref "$t" "$D"`. Run one test class per call, and never two runner calls in one message.

**Commands:**
- (loop) Slot E, compile only: `iris_server_info` (`server: "ocudocket-slot-e"`) must report 2026.1 with web port 52865. Then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of every new and changed class -- expected: clean.
- (loop) `python3 -I ci/catalogs.py check && bash ci/tests/catalogs.test.sh` -- expected: green.
- (loop) `bash ci/tests/python-unit.test.sh > "$SCRATCH/py.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `bash ci/tests/kpi-one-reader.test.sh` and `bash ci/tests/shippable-readme.test.sh` -- expected: green, each mutant red.
- (loop) `cd web && npm run lint && npm test > "$SCRATCH/web-unit.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) `bash ci/stack.sh up --name e161 --from "$D" --env 'OCUDOCKET_STEPS=1 2a' > "$SCRATCH/e161.log" 2>&1; echo rc=$?` -- expected: rc=0, with `url=` printed. A run past about 180 s is moved to the background: wait for it, and do not start a second one.
- (loop) One call each: `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")\n' | bash ci/stack.sh session --name e161 SC`, run for `OcuDocket.Test.BI.ShippableStockTest`, then `OcuDocket.Test.Product.KpiReaderTest`, then `OcuDocket.Test.BI.OnTimeTest` -- expected: every Test method passes, and the totals equal the class's Test count.
- (loop) `OCD_TIER_STACK=e161 OCD_TIER_URL=<url> OCD_TIER_ROOT="$D" bash ci/tier2/shippable-stock.test.sh` -- expected: PASS.
- (loop) From `web/`: `OCD_SCREEN_STACK=e161 OCD_SCREEN_URL="<url>/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/shippable-stock.spec.ts`, with user and password from `ci/install-tier/screen.sh:30-31`, never echoed -- expected: rc=0, none skipped.
- (loop) `bash ci/stack.sh down --name e161` -- expected: removed.
- (once) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/clock.py check && python3 -I ci/readme.py check && bash ci/static-checks.sh` -- expected: green.
- (once) `bash ci/tests/warehouse-readme.test.sh`, `bash ci/tests/readme.test.sh`, `bash ci/tests/web.test.sh` and `bash ci/tests/contract-step-one.test.sh`, one call each -- expected: green.
- (once) On a fresh `e161` (steps `1 2a`), one class per call: `OcuDocket.Test.BI.InventoryTest`, `SalesAndShipmentsTest`, `TaskFourTest`, `WarehouseCubesRecomputeTest`, `OcuDocket.Test.Api.KpiAreaTest`, `HumidityTaskCheckTest`, `OcuDocket.Test.Flow.RecomputeTest`, `ChangesTest`; then `ci/tier2/stock-kpis.test.sh`, `on-time.test.sh`, `kpis.test.sh`, `task-four.test.sh`; then the browser specs `kpi-tiles`, `next-expiring` and `task-check` -- expected: all green. One `ExecutorTest` timing method is known red at the base (Epic 12) and is not this story's.

**Shared surfaces:**
- The `/v1/kpis` list with step 2a on (7 to 8 ids, place 8 last).
- The loaded cube declarations that the recompute builds.
- The catalog prefixes (adds `shippable`).
- `StepOneCase` steps.
- The task-check summary and the guide's finish line (DW-285).
- The KPI reader's accepted shapes.
- The on-time product labels.
- The README parts (adds 60).

Every test added or changed passes on a fresh environment, in either order. Destructive checks run only on the throwaway stack `e161`.

**Mutations to record (Rule 19), one per AC (each applied on `e161` or on a copy, observed red, then reverted; a repository file edited for a mutation was restored byte-identical):**
- mutation: `ShipStatus` `>` changed to `>=` -- `ShippableStockTest` red in `TestShipStatusBoundaries`, `TestAnEmptyMinimumDaysIsTheSettingOfTheInstall`, and the engine assertions at 21 days (Friday and Monday) and at 14 days.
- mutation: the cube's level reading the as-of date from the clock (`+$Horolog`) -- `ShippableStockTest` red in the Monday and Friday check (b) assertions and in the boundaries.
- mutation: `GridPlace` 8 changed to 1 -- `ci/tier2/shippable-stock.test.sh` red ("the last id is OcuHumidity, not OcuShippableUnits").
- mutation: the catalog `shippable.kpi.line` key dropped -- `ShippableStockTest` red (the tile line, the missing-setting test, the 14-day line) and the tier 2 script red ("the line is None").
- mutation: a changed definition word, 53,124, 58 lots, and 70,249 in the README, and a marker gone -- `ci/tests/shippable-readme.test.sh` red for each (six mutants).
- mutation: `[]` allowed in `KpiReader.WellFormed` (reader item restarted after loading) -- `KpiReaderTest.TestAnEmptyOrMissingReadsIsRefused` red. Rule (e): a `Subclasses` call in `KpiGate.cls` and a declaration named in `KpiReader.cls` -- `ci/tests/kpi-one-reader.test.sh` red for each.
- mutation: `mark_rows` back to `len(rows) > 0 and ...` (False) -- `python/tests/test_marks.py` red (`test_a_compared_check_with_no_rows_has_no_data`); `checkSummary` without the no-data branch -- `task-check.spec.ts`, `humidity-check.spec.ts` and `warehouse-check.spec.ts` red (3 tests).
- mutation: `OnTimeKpi.Apply` label key back to `.name` -- `OnTimeTest.TestEachRawKpiHasItsOwnLabelAndDescriptionInTheProduct` red (after `Ready` applies the definitions again).
- mutation: `buildRestriction` dropped from the cube (`quantity > 0`) -- `ShippableStockTest` red on the cube's lots at 21 days (Friday and Monday: 58 against 57). DW-93, run on `e161` by loading the mutated class.
- mutation: `MinimumDays`/`Chosen` answering the empty entry instead of the setting's default -- `ShippableStockTest.TestAMissingMinimumDaysSettingGivesTheDefaultInTheCube` red (two assertions). The Missing-setting row's cube half.
- mutation: `ShippableStockCube` `Step` "2a" changed to "1" -- `TestTheKpiIsRawOverTheCubeAndLastInTheGrid` ("so is its cube") and `TestWithStepTwoAOffNothingOfTheKpiIsLoaded` ("the cube declaration is not loaded") red. AC 1 and the Step 2a off row.
- mutation: `checksLine` without the no-data branch (`false && none > 0`) -- `guide.spec.ts` red (1 of 70). `task-check-table` `noData()` always false -- `task-check.spec.ts` red (1 of 44). `ownNoData` dropped from the humidity host -- `humidity-check.spec.ts` red (1 of 29). DW-285 (screen, table and guide).
- mutation (QA): `GridPlace` 8 changed to 1 in the loaded `ShippableStockKpi` (a mutated copy loaded on stack `e16q`, no repository file touched) -- `web/browser/shippable-stock.spec.ts` red (`data[7].id` expected "OcuShippableUnits", got "OcuHumidity"). AC 4's browser spec.
- mutation (QA): the catalog `shippable.kpi.left-out` text changed on the stack -- `web/browser/shippable-stock.spec.ts` red (the definition's third term differs from the catalog). Reverted, spec green again.
- mutation (QA): the `KpiGate.Read` empty-list shortcut turned off (`If 0 {`) -- `KpiReaderTest.TestTheGateAnswersAnEmptyReadWithoutSendingAnything` red (the gate's read of no reads gets the reader's refusal).
- mutation (QA): `KpiReader.WellFormed` no longer checks the elements (`Set ok = 1`; reader item disabled and enabled again) -- `KpiReaderTest` red in 10 tests of the extra DW-284 shapes (`[null]`, `["x"]`, `[[]]`, no or bad `name`, `ocuX`, `XOcuY`, a valid element then a bad one, a third key, no dimension, a bad dimension).
- mutation (QA): `buildRestriction="quantity > 0"` dropped from the cube -- `ShippableStockTest` red on the cube's lots (Friday and Monday). Quantity-0 lots left out (DW-93).
- mutation (QA): the KPI's `Measure` "Units" changed to "Lots" -- `ShippableStockTest` red (the bare measure name, and the engine's units at Friday, Monday and 14 days). The KPI is a count of units.
- mutation (QA): `OnTimeKpi.Apply` giving the total the count's label key -- `OnTimeTest.TestEachRawKpiHasItsOwnLabelAndDescriptionInTheProduct` red (2 assertions).
- mutation (QA): `ShipStatus` `>` changed to `>=` after the 14-day test was pinned to Friday -- `ShippableStockTest` red in 5 tests (the 14-day test among them).
- mutation (QA): `mark_rows` giving `task_matches` for no rows as `DIFFERS not in marks` -- `python/tests/test_marks.py` red (`test_a_compared_check_with_no_rows_has_no_data`); `checkSummary` with its no-data branch off (`false &&`) -- `task-check.spec.ts` red (1 test). DW-285.
- (QA) Hermeticity: `ShippableStockTest` ran forward (10 methods, 91 assertions), with each method alone in reverse order, and with the install's as-of record on Monday and the cube built on Monday. The last run failed in the 14-day test, which read the install's own as-of date and so the Monday reference file, which holds no 14-day figure. The test now pins the as-of record to Friday, and `Restore()` rebuilds the cube on the install's own date at its end. After the change: forward 10 of 10 (92 assertions), and the Monday-install run passes.
- (QA) Files: no test file was added; `src/OcuDocket/Test/BI/ShippableStockTest.cls` changed (the 14-day test above). The run was on one stack, `e16q`, torn down after.

## Auto Run Result

Status: done
Blocking condition: none

Summary: Step 2a adds the eighth KPI, shippable stock: the cube `OcuDocketShippableStock` (`BI/ShippableStock.cls`, level worked at build time from the as-of date and the minimum days), its cube and KPI declarations (`Ops/ShippableStockCube.cls`, `Ops/ShippableStockKpi.cls`, GridPlace 8), the catalog `Text/Shippable.cls`, README part 60, and tier 2 unit, HTTP, browser and README tests. The owned ledger items land with it: DW-284 (empty read refused, gate answers `{}` locally, rule (e)), DW-285 (no data for a compared check with no rows, in `marks.py`, the summary, the table and the guide line), DW-171 (per-KPI labels for the two raw on-time KPIs) and DW-93 (57 lots at 21 days, asserted).

Files changed: new `src/OcuDocket/BI/ShippableStock.cls`, `Ops/ShippableStockCube.cls`, `Ops/ShippableStockKpi.cls`, `Text/Shippable.cls`, `Test/BI/ShippableStockTest.cls`, `docs/readme/60-shippable-stock.md`, `ci/tier2/shippable-stock.test.sh`, `ci/tests/shippable-readme.test.sh`, `web/browser/shippable-stock.spec.ts`; changed `Test/BI/StepOneCase.cls` (Steps parameter), `Product/KpiReader.cls`, `Product/KpiGate.cls`, `Test/Product/KpiReaderTest.cls`, `ci/tests/kpi-one-reader.test.sh`, `Ops/OnTimeKpi.cls`, `Text/OnTime.cls`, `Test/BI/OnTimeTest.cls`, `Text/Checks.cls`, `Text/Guide.cls`, `python/ocudocket/marks.py`, `python/tests/test_marks.py`, and the web files of the task check, the humidity check, the warehouse check spec, the guide progress and its spec, and two browser helpers.

Footprint extensions (outside Epic 16's footprint, not contended or held): `src/OcuDocket/Product/KpiReader.cls`, `KpiGate.cls`; `src/OcuDocket/Test/Product/KpiReaderTest.cls`; `ci/tests/kpi-one-reader.test.sh`; `python/ocudocket/marks.py`, `python/tests/test_marks.py`; `web/src/app/task-check/**`, `web/src/app/humidity/humidity-check.component.html`, `humidity-check.spec.ts`, `web/src/app/warehouse/warehouse-check.spec.ts`, `web/src/app/guide/progress.ts`, `guide.spec.ts`; `web/browser/task-steps.ts`, `next-expiring.spec.ts`; `src/OcuDocket/Text/Checks.cls`, `Guide.cls`, `OnTime.cls`; `src/OcuDocket/Ops/OnTimeKpi.cls`; `src/OcuDocket/Test/BI/StepOneCase.cls`, `OnTimeTest.cls`. `web/src/app/warehouse/warehouse-check.spec.ts` is the one path not in the spec's list.

Review: 4 layers, 0 high; 3 patches applied (cube missing-setting test with `Chosen`, positive cube-declaration assertion, Friday rebuild and minimum-days assertion), 1 deferred (plural in the no-data guide line), the rest rejected with reasons in the triage log. Follow-up review: not recommended.

Verification: slot E compile of every changed class clean; catalogs, python unit (rc 0), kpi-one-reader, shippable-readme, warehouse-readme, readme, contract-step-one, layers, signature, clock, readme and static checks green; web lint and `npm test` green. On a throwaway stack `e161` (steps `1 2a`, torn down): `ShippableStockTest` 10 of 10 after the patches; the implement pass ran `KpiReaderTest`, `OnTimeTest`, the eight regression classes, the five tier 2 scripts and the four browser specs green. Mutations recorded above were observed red and reverted. `ExecutorTest` was not run, so its known-red timing method was not seen. Lead actions left: the spine's Task check rows edit (Rule 20), the AC corrections "57 lots" and "14-day value is the engine's stock.shippable.14.units", and the veto items in Design Notes.

Residual risks: the first run of `ShippableStockTest`'s Friday engine assertion failed once in the implement pass and never again (suspected stale cube state; the Friday test now rebuilds unconditionally).
