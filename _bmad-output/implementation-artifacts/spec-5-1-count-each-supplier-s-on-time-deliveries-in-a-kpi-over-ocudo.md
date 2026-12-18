---
title: 'Story 5.1: Count each supplier''s on-time deliveries in a KPI over OcuDocket''s own cube'
type: 'feature'
created: '2026-12-04'
status: 'done'
baseline_revision: '103a8f4a61e8ebfa450057192ca1ce697038090b'
baseline_commit: '103a8f4a61e8ebfa450057192ca1ce697038090b'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-5-context.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** Task 1 needs each supplier's on-time share as a business KPI of the product over a cube of OcuDocket's own. No shipped cube can serve it (the shipped shipment cube reads the wall clock and puts shipments on the way under "Early"), and Epic 4 built the KPI tile path only on test declarations, so `GET /ocudocket/api/v1/kpis` serves no real tile yet.

**Approach:** Add one cube (`OcuDocketOnTime`, class `OcuDocket.BI.OnTime`) over supplier shipments that also carries each shipment's purchase order, a cube declaration and a KPI declaration in `OcuDocket.Ops` (a raw on-time count and a raw delivered total, both expanded over the supplier level), and this task's catalog class. Everything is served through Epic 4's unchanged path (`Api.Kpi` → `KpiGate` → `KpiReaderItem` → `Product.Kpis`), and in production the cube is built only by the change item's recompute (Epic 3's Story 3.1, not on this branch yet: the fresh-install, every-recompute and Monday criteria are Story 5.3's, orchestrator ruling 2026-12-04). This story's tier 2 tests build the cube themselves through `Product.Cubes.Build`.

## Boundaries & Constraints

**Always:**
- The counting rule is the engine's (`python/ocudocket/engine/deliveries.py` `on_time_share`): a shipment is delivered when `actualTimeOfArrival` is set; it is on time when the date part of `actualTimeOfArrival` is on or before the date part of `requestedTimeOfArrival`. Shipments on the way are in neither count. The committed date and the ETA fields are never read. The as-of date does not move a shipment, so no level depends on it, and no level or source expression reads the clock or calls the rules core.
- Each KPI condition is one member key (sets are untested): the count KPI `OcuOnTime` has the one condition "on time", the total KPI `OcuOnTimeDelivered` the one condition "delivered", and the six suppliers are the members of the KPI's one dimension (`DimensionName "supplier"`), read by the expanded value call. This choice is written in the KPI declaration's doc comment.
- Both definitions are raw. The share is worked by `KpiDeclaration.ShareOf` / `Formatter.ShareFigure` from the two counts, to one decimal, half up. The product's percentage is never read.
- Rows come out in the order of UX EXPERIENCE.md L538 (North Pole Confections, Golden Oven Bakery, Cocoa Ridge Chocolatiers, Harvest Hollow Nut Co., Prairie Crunch Snacks, Ribbon & Box Packaging), which is supplier-uid order (`sup-0001` to `sup-0006`); each row's label is the supplier's name from `SC_Data.Supplier`.
- Fixed wording (UX EXPERIENCE.md L538): name "On-time share by supplier"; the muted line "Delivered shipments only, against the requested delivery date."; rows rendered by the existing tile as "Golden Oven Bakery 63.7% (186 of 292)" (`kpis.tile.counts`). The tile never says "unreliable" and has no line that names a setting.
- The expected answers are the engine owner's existing files `expected/supplied/2026-12-11/step-1-engine.json` and `expected/supplied/2026-12-14/step-1-engine.json` (`on-time.<supplier uid>.delivered|on-time|share`); a test maps a row's supplier name to its uid through `SC_Data.Supplier`.
- Every new file under `src/OcuDocket/BI/` has "OnTime" in its name; the cube's logical name `OcuDocketOnTime` and the KPI names `OcuOnTime` and `OcuOnTimeDelivered` are stable (Epic 8's Story 8.3 reuses them). Comments state the contract, never the history; ASCII only in source (Rule 14).

**Never:**
- Use a shipped cube, a cube synchronize, a KPI listing, `kpiissues`, a percentage KPI, or a call of a product class from a source expression (`SC.Core.Util.CubeUtil` is out: ci/layers.py rule (c)).
- Call `OcuDocket.Product.Cubes.Build` from anything but the change item's recompute and test code; add an installer step or any other command that builds a cube; edit `src/OcuDocket/Flow/**`.
- Edit `Api/Kpi.cls`, `Product/Kpis.cls`, `Ops/KpiDeclaration.cls`, `Text/Kpis.cls`, `contract/**`, `ci/seams.txt`, `README.md`, any contended path (common.md), or any file under `src/OcuDocket/BI/` without "OnTime" in its name.
- Set `Task` (task check 1 and its rows are Story 5.2's) or change what one failing declaration does to the whole answer (retro A-5).
- `git commit`, `git push`, `git reset`, `git rebase`, or anything that mutates a remote or triggers CI.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| On time | delivered 2026-12-03 10:00, requested 2026-12-03 08:00 | delivered and on time (date parts equal) | none |
| Early | delivered the day before requested | delivered and on time | none |
| Late | delivered the day after requested | delivered, not on time | none |
| On the way | no `actualTimeOfArrival`, requested date in the past or future | in neither count | none |
| Delivered, no requested date | `actualTimeOfArrival` set, `requestedTimeOfArrival` empty | delivered, not on time (the engine refuses this row; the install's figure comparison stops on it first) | none in the cube |
| Supplied dataset, 2026-12-11 | step 1 stack, cube built by the test through `Product.Cubes.Build` | six rows equal `step-1-engine.json` (e.g. Golden Oven Bakery 186 of 292, 63.7%) in UX order | a failed KPI read follows Epic 4's rule (A-5 unchanged) |
| Check (b) | live instance | per supplier, the cube's delivered and on-time counts equal the engine's `on_time_share` over the live tables | test fails naming the supplier |
| Integration: the Kpi area | `GET /ocudocket/api/v1/kpis` as `sam` on the stack after the test's build | the on-time tile is served through Epic 4's unchanged path, contract-valid, in grid place 5, with the six rows; the home view's KPI grid shows it wide | a failed KPI read follows Epic 4's rule (A-5 unchanged) |

</intent-contract>

## Code Map

- `src/OcuDocket/Ops/KpiDeclaration.cls` -- the type base the KPI declaration extends with parameters only (Rule 2): `Apply` L80-87 (count and total definitions), `Check` L90-101 (`%CubeExists`: true once the cube class is compiled, built or not, measured), `Definition` L111-125, `Answer` L142-161 (`setting` from `.line`, rows with `counts`), `Members` L231-258 (rows in the order the expanded read gives, labels as given; a read with no value gives no rows). Unchanged.
- `src/OcuDocket/Ops/CubeDeclaration.cls` L14-17 -- `Apply` grants the listing table (works on a compiled, never-built cube: measured). Unchanged.
- `src/OcuDocket/Product/Cubes.cls` L19-22 -- `Build(cubeName)`, the one full build. Unchanged.
- `src/OcuDocket/Product/Kpis.cls` L63-84 -- `Read`: a 500 is `{"noValue":true}`, any other failure the error; `Get` L43-48. `src/OcuDocket/Product/KpiGate.cls` -- `Read(reads, .values)`, the hop the area uses. Unchanged.
- `src/OcuDocket/Api/Kpi.cls` -- `List` L24-35, `Declarations` L83-109 (GridPlace, then class name; only declarations whose step is on), `Gather` L113-129 (any failed read answers internal: retro A-5). Unchanged.
- `src/OcuDocket/Core/Declaration.cls` -- `Ordered(first, last)` L26 (loaded declarations by rank, then class name); `ApplyOne` is private, so the helper calls each class's `Apply`. `src/OcuDocket/Core/Config.cls` L122-135 `Steps()`/`StepList()`.
- `src/OcuDocket/Test/Product/KpiFixture.cls` -- the helper this story extends (DW-158): cube XData L40-56 (pattern for the cube), `Load` L149-166, `Build` L169-177 (the 20005 retry, today fixed to the fixture's cube), `Unload` L204-215 (kills only the fixture's cube).
- `src/OcuDocket/Test/Api/KpiAreaTest.cls` -- steps "0 1" set in `OnBeforeAllTests` L36-43; `Ids` L113-120 filters to `OcuZzKpi*`; the no-KPI test L162-179 (its "nothing declared" branch is skipped once a real declaration is loaded). Its probe declaration sits at `GridPlace` 5 too (test-only; order then by class name).
- `src/OcuDocket/Test/Api/StepOneAreasTest.cls` L92-108 and `ci/tier2/step-one.test.sh` L127-150 -- read `/v1/kpis` with step 1 switched on at run time, without the fixture. `ci/tier2/kpis.test.sh` L78-87 and `web/browser/stack.ts` L70-78 (`loadFixture`, used by `kpi-tiles`, `task-check` and `guide` specs) go through `KpiFixture.Load`.
- `web/browser/kpi-tiles.spec.ts` L124-170 -- the step 1 test compares every tile with the page's own answer and checks the span rule; tolerant of real KPIs. `web/src/app/kpi/grid-spans.ts` (a tile with `rows` is wide), `web/src/app/kpi/kpi-tile.component.html` L1-36. `web/browser/stack.ts` has the `session` helper.
- `src/OcuDocket/Test/Api/Capture.cls` L8-11 `Call(target, method)` (calls an area method directly, no step check), L55-58 `Dispatch`.
- `python/ocudocket_io/expected.py` L125-139 `compare_steps(folder, dataset_folder, dataset, as_of, listed, steps, context)` -- reads `<folder>/<dataset>/<as-of>/step-1-engine.json`, works the engine's figures over the live tables (`figures.worked`, which calls `deliveries.on_time_share`, `python/ocudocket/engine/figures.py` L47-55) and answers `{compared, difference}`; `src/OcuDocket/Ops/Figures.cls` L75-88 builds its arguments through `Rules.Bridge.Call`.
- `expected/supplied/2026-12-11/step-1-engine.json` L106-123 -- `on-time.sup-000N.delivered|on-time|share` (uids in lower case; `SC_Data.Supplier.uid` is upper case, `SUP-0001`).
- `irislib/SC/Core/Data/Shipment.cls` L13 `requestedTimeOfArrival`, L31 `actualTimeOfArrival` (`%DateTime`, logical `YYYY-MM-DD HH:MM:SS`), L43 `purchaseOrder` (empty on every supplied supply shipment: measured); `irislib/SC/Core/Data/SupplyShipment.cls` L24 `supplierId` (the supplier's uid); `irislib/SC/Core/Data/SupplyShipmentLine.cls` L22 `purchaseOrderId`, L42 `supplyShipmentId`; `irislib/SC/Core/Data/Supplier.cls` L14 `uid`, L19 `name`.
- `ci/layers.py` L153-166 rule (c) (a `sourceClass="SC.` is allowed under `src/OcuDocket/BI/`; SELECT from `SC_Data` is allowed anywhere); `ci/clock.py` (a cube's XData strings are scanned for clock reads); `ci/tests/kpi-one-reader.test.sh` (only `Product/Kpis.cls` names `kpi/values` or `kpi/definitions`); `ci/catalogs.py` (keys are three segments; banned words).
- `src/OcuDocket/Text/Kpis.cls` -- the catalog pattern (`Prefix`, `Step "1"`, `XData Entries`); `kpis.tile.counts`, `kpis.tile.definition`.
- `.github/workflows/ci.yml` L196 -- `install-probes` (runs `--screen`), `timeout-minutes: 40`.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/BI/OnTime.cls` -- NEW cube class `OcuDocket.BI.OnTime` extends `%DeepSee.CubeDefinition` [`DependsOn = SC.Data.SupplyShipment`]: cube `OcuDocketOnTime`, `sourceClass="SC.Data.SupplyShipment"`, `countMeasureName="Shipments"`. Dimension `Supplier` (hierarchy `H1`, level `Supplier`, `sourceProperty="supplierId"`; a property `Uid` with `sourceExpression="%source.supplierId"` and `sort="asc"` puts the members in uid order; a property `Name` with `isName="true"` and `sourceExpression="%cube.SupplierName(%source.supplierId)"`). Dimension `Delivery` (level `Delivered`: `Delivered` / `OnTheWay`) and dimension `OnTime` (level `OnTime`: `OnTime` / `Late` / `OnTheWay`), both from one class method `Timeliness(actual, requested)` (`OnTheWay` with no `actualTimeOfArrival`; else `Late` with no requested date or when the date part of `actual` follows the date part of `requested`; else `OnTime`). Dimension `PurchaseOrder` (level `PurchaseOrder`, `sourceExpression="%cube.PurchaseOrderOf(%source.uid)"`). `SupplierName` and `PurchaseOrderOf` read `SC_Data.Supplier` and `SC_Data.SupplyShipmentLine` by embedded SQL SELECT. No clock read, no product class call, no rules core call.
- `src/OcuDocket/Ops/OnTimeCube.cls` -- NEW `OcuDocket.Ops.OnTimeCube` extends `CubeDeclaration`: `Step "1"`, `CubeClass "OcuDocket.BI.OnTime"`.
- `src/OcuDocket/Ops/OnTimeKpi.cls` -- NEW `OcuDocket.Ops.OnTimeKpi` extends `KpiDeclaration`: `Step "1"`, `KpiName "OcuOnTime"`, `CubeName "OcuDocketOnTime"`, `Measure "Shipments"`, `Conditions "[OnTime].[H1].[OnTime].&[OnTime]"`, `TotalKpiName "OcuOnTimeDelivered"`, `TotalConditions "[Delivery].[H1].[Delivered].&[Delivered]"`, `DimensionName "supplier"`, `DimensionLevel "[Supplier].[H1].[Supplier]"`, `CatalogKeys "ontime.kpi"`, `GridPlace 5`, `ExpectedOwner "step-1-engine"`, `ExpectedFigure "on-time"`, no `Task`. Its doc comment records the one-member-key choice (one condition each; the suppliers are the members of the one dimension).
- `src/OcuDocket/Text/OnTime.cls` -- NEW catalog `OcuDocket.Text.OnTime`, `Prefix "ontime"`, `Step "1"`: `ontime.kpi.name` "On-time share by supplier"; `.line` "Delivered shipments only, against the requested delivery date."; `.units` "of delivered shipments"; `.counted` "Supplier shipments delivered, and of those the ones delivered on or before the requested delivery date."; `.against` "The requested delivery date of each shipment. The committed date and the estimated arrival are not used."; `.left-out` "Shipments still on the way." (U-65).
- `src/OcuDocket/Test/Product/KpiFixture.cls` -- DW-158: add `Declared() As %Status`: applies every loaded cube and KPI declaration (`Declaration.Ordered(5, 6)`) whose class is not under `OcuDocket.Test.`, then builds the cube of each such cube declaration (logical name from its `CubeClass`'s `%GetCubeName()`) through `Build`, which takes the cube name as an argument (default the fixture's) and keeps the 20005 retry. `Load` calls `Declared` first. `Declared` is never undone and the helper never kills a real cube (Design Notes).
- `src/OcuDocket/Test/Api/KpiAreaTest.cls` -- DW-158: the no-KPI test switches step 1 off at run time (steps "0") for its "nothing declared" part, so it asserts unconditionally that both calls answer empty and no request reached the reader, then puts "0 1" back (and `OnBeforeOneTest` sets "0 1", so a failure leaks nothing); its last assertion runs with "0 1" after `Declared`. Update the header comment.
- `src/OcuDocket/Test/Api/StepOneAreasTest.cls`, `ci/tier2/step-one.test.sh` -- DW-158: after switching step 1 on, call `KpiFixture.Declared()` (assert OK / fail on an error) before reading the Kpi paths.
- `src/OcuDocket/Test/BI/OnTimeTest.cls` -- NEW tier 2 class (steps "0 1" set, `Declared()` called, steps put back; stops with a failed assertion when no install has ended): `Timeliness` for each matrix row; the fact count equals SQL's count of supply shipments, the delivered total equals SQL's count with an arrival, and every fact names a purchase order; the two definitions (`Product.Kpis.Get`) are raw, over `OcuDocketOnTime`, one condition each, dimension `supplier`; `OnTimeCube` is loaded with step 1 on and its cube class names `OcuDocketOnTime`; check (b): the raw values through `KpiGate.Read`, written as a `step-1-engine.json` of `on-time.<uid>.*` under a temporary folder, give `difference` null from `compare_steps` through `Rules.Bridge` (a difference fails naming the figure, so the supplier); the `Api.Kpi` `List` tile through `Capture.Call`: name, `setting`, six rows in uid order with labels equal to `SC_Data.Supplier.name`, each row's share and counts equal `step-1-engine.json` (name to uid through `SC_Data.Supplier`), the definition's three terms equal the catalog's, no text says "unreliable", and `OnTimeKpi.Answer` gives the same tile with other settings in the context.
- `ci/tier2/on-time.test.sh` -- NEW HTTP test as `sam` (Rule 3, Rule 1 integration): switches step 1 on, runs `KpiFixture.Declared()` in a session, then `GET /v1/kpis` answers 200 and validates against `listKpis` (`ci/contract.py`), holds `OcuOnTime` after every declaration with a lower `GridPlace`, with the Fixed name and muted line and six rows whose `name`, `value.text` and counts equal `step-1-engine.json` in uid order (names to uids read in a session); puts the step list back, also on failure.
- `web/browser/kpi-tiles.spec.ts` -- one more test after the step 1 test: with `prepare()` done, the `OcuOnTime` tile on the home view reads the Fixed name, six rows equal to the API's (`<name> <share> (<count> of <total>)`), the Fixed muted line and "Definition", spans at least two columns, and no text in it says "unreliable". Update the header comment.
- `.github/workflows/ci.yml` -- raise `install-probes` `timeout-minutes` from 40 by the measured added time of `--screen`, rounded up to the next 5 minutes (45 unless the measurement says more) (DW-121 rule in common.md).

**Acceptance Criteria:**
- AC1: Given the story's files, when the static checks run, then `ci/layers.py`, `ci/clock.py`, `ci/catalogs.py`, `ci/steps.py` and `ci/static-checks.sh` pass; and given a stack with step 1 on and `Declared()` run, then `OcuOnTime` and `OcuOnTimeDelivered` are raw definitions over `OcuDocketOnTime` with one condition each and the `supplier` dimension, and `OnTimeCube` is a loaded cube declaration of the cube `OcuDocketOnTime` (what the change item's build picks up).
- AC2: Given a stack of the supplied dataset at the default as-of date with the cube built by the test, when `GET /ocudocket/api/v1/kpis` is called as `sam`, then the `OcuOnTime` tile is contract-valid, after every declaration of a lower grid place, reads "On-time share by supplier" with the muted line "Delivered shipments only, against the requested delivery date.", and has six rows in UX order whose shares and counts equal `step-1-engine.json` (shares worked from the two counts to one decimal).
- AC3 (check b): Given the same stack, when `OnTimeTest` compares the cube's counts with the engine's `on_time_share` over the live tables, then they agree for every supplier.
- AC4: Given the home view on that stack, when the tile shows, then it reads its Fixed name, six rows of the form "Golden Oven Bakery 63.7% (186 of 292)", the muted line and "Definition", spans at least two columns, never says "unreliable", and its definition's three terms are the catalog's (`OcuDocket.Text.OnTime`); its answer does not change with the settings.
- AC5 (DW-158): Given `OnTimeKpi` loaded, when `KpiAreaTest`, `KpisTest`, `StepOneAreasTest`, `ci/tier2/kpis.test.sh` and `ci/tier2/step-one.test.sh` run on a step 0 stack with step 1 switched on at run time and on a step 1 stack, then they pass, and the no-KPI test still pins "nothing declared means empty answers and no reader request".

### Review Findings

Code review 2026-12-04 (`bmad-code-review`, tier full-opus: Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor, plus the reviewer's own Rule 2 and Rule 6 pass). 39 raw findings: 19 grouped into 13 entries (high 0, medium 3, low 10), 20 rejected (appendix below). Each entry: severity, fix-risk, footprint.

- [x] [Review][Patch] (medium; fix-risk low, a test helper re-run on a fresh stack; in-story) `OnTimeTest.Engine()` opens `step-1-engine.json` with `%Stream.FileCharacter` and `%FromJSON`, against the spine's "Expected answers" convention ("ObjectScript reads them only through `Rules.Bridge`") and beside the existing reader `Api.Marks.Expected` (Rule 2); it also skips `expected.read`'s format checks. Read through `Api.Marks.Expected`. [src/OcuDocket/Test/BI/OnTimeTest.cls:89]
- [x] [Review][Patch] (medium; fix-risk low, an optional trailing argument; in-story) `OnTimeTest.Mdx` repeats `KpiFixture.MdxValue` with only the cube name changed, an unstated copy (Rule 2). `MdxValue` takes the cube name; `Mdx` calls it. [src/OcuDocket/Test/BI/OnTimeTest.cls:50, src/OcuDocket/Test/Product/KpiFixture.cls:257]
- [x] [Review][Patch] (low; fix-risk low; in-story) `TestTheTileDoesNotChangeWithTheSettings` passes when the KPI read fails (two empty tiles compare equal), and "and it is an answer" (`first '= ""`) cannot fail (Rule 19). Assert that the six members are read and that the answer holds six rows; mutation line written. [src/OcuDocket/Test/BI/OnTimeTest.cls:316]
- [x] [Review][Patch] (low; fix-risk low; in-story) The tile's top-level `figure` (the share over all suppliers, served by `GET /v1/kpis`) has no pin. `OnTimeTest` now compares it with the share of the engine file's summed counts. [src/OcuDocket/Test/BI/OnTimeTest.cls:293]
- [x] [Review][Patch] (low; fix-risk low; in-story) Doc comments no longer match the code: the `KpiFixture` header ("Unload takes all of it away again", now except what `Declared` leaves), `Declared` ("what a step 1 install ... leave[s]", though it applies only the cube and KPI declarations), and the `OnTimeTest` header, which leaves out QA's two tests. [src/OcuDocket/Test/Product/KpiFixture.cls:1, :147; src/OcuDocket/Test/BI/OnTimeTest.cls:1]
- [x] [Review][Patch] (low; fix-risk low; in-story) `OnTimeKpi`'s doc comment claims more than the declaration: "the six suppliers" (a data count) and "The counting rule is the engine's on_time_share" (the cube counts a delivered shipment with no requested date as late, which the engine refuses). The definition's own words stay as the lead's U-69 ruling has them: the install's figure comparison stops on such a shipment. [src/OcuDocket/Ops/OnTimeKpi.cls:1]
- [x] [Review][Patch] (low; fix-risk low; in-story) `KpiFixture.Declared` hard-codes the ranks 5 and 6, and returns a failing `Apply`'s status without naming the class. The ranks now come from the two type bases, and the error names the declaration. [src/OcuDocket/Test/Product/KpiFixture.cls:151]
- [x] [Review][Patch] (low; fix-risk low; in-story and `ci/install-tier/screen.sh`, not contended) The "3, 2 and 1" span branch of the step 1 browser test can no longer run, because `KpiFixture.Load` always serves `OcuOnTime` beside the fixture. The test title, the file header and `screen.sh`'s PASS line still claim it. The dead branch is removed and the texts say what runs; the rule's unit test (`web/src/app/kpi/kpi.spec.ts`) still pins 3, 2, 1. [web/browser/kpi-tiles.spec.ts:125, :158; ci/install-tier/screen.sh:223]
- [x] [Review][Patch] (low; fix-risk low; in-story) The `install-probes` timeout comment narrates history ("5 more minutes are added to the 40 that were set") and gives the 190 s total as if it were the increase. It now states the basis and the headroom. [.github/workflows/ci.yml:193]
- [x] [Review][Patch] (low; fix-risk none; in-story) `StepOneDeclarationsTest` runs `Declaration.Run(1, 7)`, which now applies `OnTimeCube` and `OnTimeKpi`, and was not in the Verification. Run on the fresh step 0 stack `r51`: 8 of 8 passed. No code change. [src/OcuDocket/Test/Ops/StepOneDeclarationsTest.cls:255]
- [x] [Review][Defer] (medium; fix-risk med, every KPI declaration's product definition and a new catalog term; out-of-footprint, since this spec may not edit `Ops/KpiDeclaration.cls`) The product's KPI framework labels both raw counts "On-time share by supplier" (`Definition` uses `.name`) and describes `OcuOnTimeDelivered` with the on-time cutoff rule (`Apply` gives the total `.against`), though that KPI counts every delivered shipment. Story 8.3's dashboards reuse both names. [src/OcuDocket/Ops/KpiDeclaration.cls:84, :124] — deferred: DW-171 `escalated owner=burndown` (decision sheet; non-blocking).
- [x] [Review][Defer] (low; not a two-way door) AC2's "after every declaration of a lower grid place" checks compare nothing on this branch: `OcuOnTime` is the only real declaration, and the fixture's places are higher. The pin is `GridPlace` 5 (mutation recorded) with Epic 4's sort (`KpiAreaTest`); the checks start to bite when Epic 8's places 1 to 4 merge. [src/OcuDocket/Test/BI/OnTimeTest.cls:224; ci/tier2/on-time.test.sh:106] — deferred: DW-172 `wontfix-accepted`, reopen_if a stack with a declaration of `GridPlace` below 5 runs `OnTimeTest` with no "comes before the on-time KPI" assertion.
- [x] [Review][Defer] (low; spec-bound) Epic 4's default `CheckRows` would give `ExpectedFigure "on-time"` the keys `on-time` and `on-time.<name slug>`, neither of which `step-1-engine.json` holds (it holds `on-time.sup-000N.*`). This is harmless while `Task` is empty, and Story 5.2 overrides `CheckRows` (Consumed-by). [src/OcuDocket/Ops/KpiDeclaration.cls:165] — deferred: DW-173 `by-design` (Story 5.2's planned `CheckRows` override).

Rejected (20):
- `false` (acceptance-auditor) A-5, "the first real declaration makes the whole-list failure reachable": a production install applies the definitions (`StepOneDeclarationsTest` runs `Run(1, 7)` green on `r51`); a never-built cube reads as no value (measured at plan); 295 `List` reads made across a full build of `OcuDocketOnTime` (0.11 s) on `r51` all answered 200 with six rows. The one whole-list path is a missing definition after a run-time step switch on a step 0 install, the DW-158 test path that every reader closes with `Declared()` (recorded in Design Notes).
- `false` (acceptance-auditor) The rows come only from the count KPI's members, so a supplier with none on time would drop out: an expanded read with a one-member condition lists every member, 0 included (`KpiAreaTest.TestTheShareRowsCarryTheirTwoCounts`, green on `r51`).
- `false` (edge-case-hunter) Two `Mdx` failures compare equal (-1 = -1): the assertion before it compares the same member with a SQL count, so the test fails.
- `false` (edge-case-hunter) A failed write of the temporary file lets check (b) pass: the `AssertStatusOK` on the write and `compared.%Size() = 18` both fail.
- `false` (edge-case-hunter) The cube's doc comment says the change item builds it, and nothing does on this branch: the comment states AD-5's contract; the no-row state until Story 5.3 is the ruled split (Q1).
- `false` (verification-gap) `Declared()` before `Gather([])` has no effect: it makes "something is declared" true, which is what the message names; the assertion went red under the `If reads.%Size() = 0 Quit` mutation.
- `false` (verification-gap) The `ExpectedOwner|ExpectedFigure` echo pins a parameter nothing reads: it can fail (QA's mutation), and Story 5.2 reads it.
- `low` (verification-gap; rejected, Rule 19 scope) No mutation line for AC1's loaded cube declaration, AC2's lower places or AC4's settings clause: one demonstrated mutation per AC is the rule, and AC1, AC2 and AC4 each have one.
- `low` (acceptance-auditor; rejected, the fix edits the spec) Tasks L84, the Q4 ruling and the Auto Run Result still show the U-65 texts and 8 tests: U-69 in Design Notes governs.
- `low` (edge-case-hunter; rejected, unlikely and the fix adds a guard) `PurchaseOrderOf` takes a NULL `purchaseOrderId` first: measured at plan, every line names exactly one purchase order.
- `low` (edge-case-hunter; rejected, unlikely and the fix adds a build restriction) A shipment whose supplier is empty or not in `SC_Data.Supplier` gets its own row: measured at plan, every supply shipment names an existing supplier.
- `low` (edge-case-hunter; rejected, unlikely and the fix adds a branch) A supplier with no supply shipment has no row: all six supplied suppliers have shipments.
- `low` (edge-case-hunter; rejected, unlikely and the fix is in Epic 4's `Members`) Two suppliers with one name collide in `Members`: the supplied names are distinct.
- `low` (edge-case-hunter; rejected, unlikely and the fix adds a guard) Check (b) with a supplier whose delivered total is 0 (`ShareFigure` refuses it): every supplied supplier has deliveries.
- `low` (edge-case-hunter; rejected, unlikely) The engine file has no `.share` for a supplier with nothing delivered: not on the supplied dataset.
- `low` (edge-case-hunter; rejected, unlikely) `%File.TempFilename()` returns an empty string: no such failure is known.
- `low` (edge-case-hunter; rejected, unlikely, and the test still fails, less precisely) An empty supplier name or label raises `<SUBSCRIPT>`.
- `low` (edge-case-hunter; rejected, unlikely) An empty supplier name makes the row the uid: the supplied names are set.
- `low` (edge-case-hunter; rejected, unlikely, and the test still fails) A read the product answers with 500 gives `{noValue:true}`, so `%Get(0)` raises: the six-member assertion fails first.
- `low` (edge-case-hunter; rejected, by design) `on-time.test.sh` and the browser test assume the supplied dataset: the tier 2 stack always installs it.

## Spec Change Log

- 2026-12-04 (lead, after code review): the three definition terms in `OcuDocket.Text.OnTime` are the U-69 wording (Design Notes, "Lead ruling after implement"); where Tasks & Acceptance or the Auto Run Result quote the U-65 texts, U-69 supersedes them. `OnTimeTest` has 10 tests after QA.

- 2026-12-04 (lead, after plan round 1): orchestrator rulings Q1 (split: the production-build criteria moved to Story 5.3) and Q3 (GridPlace 5, spine row "KPI grid places") and lead rulings Q2 (decide) and Q4 (veto U-65) applied to the intent contract and Design Notes; status reset to draft for plan round 2.

## Review Triage Log

### 2026-12-04 — Review pass
- verdicts: 32 findings — high 0, medium 1, low 30, false 1, maybe-false 0
- findings:
  - `[low]` `[reject]` Blind 1: `install-probes` comment does not justify 45 — the spec fixes "45 unless the measurement says more"; the measured 190 s is under it.
  - `[false]` `[reject]` Blind 2: a whole-number share would print differently in the script and the unit test — the engine file's shares are strings ("94.4") and the tile text is worked by the same one-decimal rule; nothing diverges.
  - `[low]` `[reject]` Blind 3: the script rebuilds the Kpi area's sort order — a test-only mirror of a two-key sort; not worth a guard.
  - `[low]` `[patch]` Blind 4: the content type is captured and never checked — `on-time.test.sh` now asserts `application/json*` like `kpis.test.sh`.
  - `[low]` `[reject]` Blind 5: the definition terms do not mention a delivered shipment with no requested date — the four texts are adopted as written (U-65, spec-bound); the engine refuses such data.
  - `[low]` `[patch]` Blind 6: span read after "Definition" is open; the hard-coded Golden Oven Bakery row — the span is now read before the press (patched); the row is the figure AC4 names (rejected).
  - `[low]` `[reject]` Blind 7: `Declared()` leaves definitions and a built cube, and no test calls it directly — the spec decides both (Design Notes); every caller exercises it and the two new mutation lines pin it.
  - `[low]` `[reject]` Blind 8: the PurchaseOrder dimension has no KPI consumer; `Tile()` returns "" under a `%DynamicObject` return type — the cube carries purchase orders by the spec's intent (Epic 8 reuses it); ObjectScript does not enforce the return type.
  - `[medium]` `[patch]` Edge 1: a crash of the Python checks block ends in `on_time_fails=0` — the script now fails when the block exits non-zero or prints nothing.
  - `[low]` `[patch]` Edge 2: a non-integer GridPlace raises outside the try — covered by Edge 1's guard (same root cause).
  - `[low]` `[patch]` Edge 3: a list item without `id` raises silently — covered by Edge 1's guard (same root cause).
  - `[low]` `[reject]` Edge 4: the script leaves its scratch folder — Rule 22 says temporary folders stay in the scratchpad and are not deleted.
  - `[low]` `[reject]` Edge 5: `ShareFigure` with a total of 0 in check (b) — every supplied supplier has delivered shipments; wontfix-theoretical.
  - `[low]` `[reject]` Edge 6: fewer rows than suppliers raise an error in the tile test — the test still fails (the row count is asserted first), only less precisely.
  - `[low]` `[reject]` Edge 7: a bridge exception leaves the temporary folder — the folder is under the instance's temp area; no reachable harm.
  - `[low]` `[reject]` Edge 8: duplicate supplier names — the six supplied names are distinct; wontfix-theoretical.
  - `[low]` `[reject]` Edge 9: `Declared()` with step 1 off returns OK and does nothing — its documented precondition; every caller sets "0 1" first.
  - `[low]` `[reject]` Edge 10: `Load` now fails when the on-time build keeps hitting 20005 — the five-try retry is the existing guard; one failure is the measured worst case.
  - `[low]` `[reject]` Edge 11: whitespace-only or malformed dates in the cube against the engine — the supplied data has neither; the engine refuses a bad date and the install's figure comparison stops first (spec Design Notes).
  - `[low]` `[reject]` Edge 12: a shipment with an unknown or empty supplier — measured: every supply shipment names an existing supplier.
  - `[low]` `[reject]` Edge 13: the hard-coded Golden Oven Bakery line fails on other data — the line is the one AC4 names for the default dataset.
  - `[low]` `[patch]` Edge 14: the tile span is read after the Definition press — span now read before it (same patch as Blind 6).
  - `[low]` `[reject]` Edge 15: leftovers of `Declared()` after `step-one.test.sh` — the spec decides it is never undone (Design Notes).
  - `[low]` `[reject]` Edge 16: an `Answer` that throws leaves steps "0" — `OnBeforeOneTest` sets "0 1" before the next test, and `OnAfterAllTests` puts the install's list back.
  - `[low]` `[reject]` Gap 1: the "3, 2, 1" span assertion in `kpi-tiles.spec.ts` no longer runs once the real tile is beside the fixtures — the line is conditional by Epic 4's design for this case, the share and lots tiles are still pinned at two columns or more, and the rule unit test pins 3, 2, 1.
  - `[low]` `[patch]` Gap 2: no `mutation:` line for the new `Declared()` calls in `StepOneAreasTest` and `step-one.test.sh` — both mutations run on a fresh stack, red, reverted; lines added under `## Verification`.
  - `[low]` `[reject]` Gap 3: three assertions of the no-KPI test repeat the size assertion — harmless and kept as the existing test's own checks.
  - `[low]` `[reject]` Gap 4: AC4's other assertions have no mutation line — one demonstrated mutation per AC is the rule; AC4 has one.
  - `[low]` `[reject]` Gap 5: the tests leave definitions and a built cube — by design (Declared is never undone); the tests run in either order (reverse order run green on a fresh stack).
  - `[low]` `[reject]` Gap 6: the dataset and as-of date are hard-coded in the script and spec — the supplied default dataset and date are what the tier 2 stack installs.
  - `[low]` `[reject]` Gap 7: `on-time.test.sh` does not check that an install has ended — `ci/tier.sh` starts a script only on an installed stack.
  - `[low]` `[reject]` Gap 8: the tier 2 limit of 20 minutes is not re-measured — the spec records it as inference; the four builds took seconds on `o51`.
- intent-alignment: no divergence of the diff from the intent's surfaces; the descriptive notes (grid place pinned in `OnTimeTest`, order pinned in the tier 2 script) are covered by tests.

## Design Notes

**Architecture decisions.** AD-1 (only `Product` calls a product class; a BI cube may name an `SC.` source; any layer reads a product table by SQL), AD-2 (one declaration per KPI and cube, one catalog class, found by convention), AD-3 (no clock; `ci/clock.py` scans the cube's XData), AD-4 (shares from two raw KPIs; one owner per figure, the engine's `on_time_share`), AD-5 (own cube in `OcuDocket.BI`, no shipped cube; built in production only by the change item, Story 5.3), AD-14 (contract unchanged), AD-15 (all words from the catalog, all figures from the formatter), AD-21 (expected answers only under `expected/`; check (b)), AD-22 (tier 2 API and cube-against-engine, browser in Chromium), AD-23 (this cube and KPI have one owning story). Conventions: "KPI read path", "Shares from raw KPIs", "KPI grid places", Expected answers, Catalogs, Declarations, Step switch, Product adapter, Test tiers and seams. No AC contradicts an AD.

**Integration ACs and linkage (Rules 1, 2).** Integration: `OcuDocket.Api.Kpi` (Story 4.1) reads `OnTimeKpi` through the KPI gate and serves the tile over HTTP (`ci/tier2/on-time.test.sh`, AC2), and the home view's grid (Story 4.2) shows it (AC4).
- Consumes: Story 4.1's `KpiDeclaration`, `CubeDeclaration`, `Api.Kpi`, `KpiGate`/`KpiReaderItem`, `Product.Kpis`, `Product.Cubes.Build`; Story 4.2's tile and grid; Story 2.2's `on_time_share` and `step-1-engine.json`.
- Consumed-by: Story 5.3 (the recompute's build over cube declarations rebuilds `OcuDocketOnTime`; fresh-install and Monday figures); Story 5.2 (sets `Task 1`, overrides `CheckRows` for one row per supplier, README part with the catalog's definition); Story 8.3 (IRIS BI dashboard over `OcuDocketOnTime` and `OcuOnTime`, redefining neither).
- Extend, don't copy: the declarations extend `KpiDeclaration` / `CubeDeclaration` with parameters only; the cube follows `KpiFixture`'s cube XData; the DW-158 helper is a method of `KpiFixture`, whose `Build` gains the cube name instead of a second retry loop.

**Measured on a throwaway step 1 stack (2026-12-04, probe cube of the same shape, taken down).**
- A KPI over a compiled cube that was never built answers 500 on every read (no value): on this branch a fresh step 1 install serves the on-time tile with no rows and `/v1/kpis` stays 200, so retro A-5 is not met. A KPI whose definition does not exist (a step 0 install with step 1 switched on at run time) answers 404, which `Gather` turns into internal for the whole list: that is the DW-158 path, closed by `Declared()`.
- After `%KillCube` the expanded read answers 200 with one row of empty label and value 0, so no test kills the on-time cube.
- Built, the KPI pair gives exactly the addendum's six suppliers (on time 1,381 of 1,667 delivered; 110 on the way in neither count). Expanded members come out by name unless the level has a `sort="asc"` property on the uid; with it they come in uid order, which is the UX order. Labels are the `isName` property's value. A condition on a member key of a source-expression level works.
- Every supply shipment's lines name exactly one purchase order, every one exists, with the same supplier; the shipment's own `purchaseOrder` is empty on all 1,777 shipments. `GrantListing` works before the first build.

**Decided in-stage.**
- The cube brings in purchase orders through each shipment's lines (`PurchaseOrderOf`), not the empty `purchaseOrder` field (round 1's plan; measured empty).
- Expected answers: the existing `step-1-engine.json` files (AD-21, the Expected answers convention, `ci/readme.py`'s owners); no new owner file.
- The muted line is `.line`, served as `setting` with no parameter; "no setting line" is read as "no line that names a setting".
- Check (b) reuses `expected.compare_steps` with the cube's counts as the file under a temporary folder, so the engine works its figures over the live tables through the one comparison (`ocudocket.marks.same`); no new Python function.
- `Declared()` applies only declarations outside `OcuDocket.Test.` (a test's probe declaration would redefine the fixture's KPIs) and is never undone: what it leaves is what a step 1 install plus a recompute leaves, removing it would turn a step 1 stack's answer into internal (404), and a killed cube gives an empty-label row.
- A delivered shipment with no requested date is late in the cube; the engine refuses it, and the install's figure comparison stops on such data first.
- Implementation choices: the cube's `Delivery` level comes from a second class method `Delivery(actual, requested)` that calls `Timeliness`, so both levels share the one rule without quoting a nested expression in XML. `PurchaseOrderOf` takes the lowest `purchaseOrderId` of the shipment's lines. A supplier uid that is not in `SC_Data.Supplier` is its own name. `OnTimeTest` checks "every fact names a purchase order" by calling `PurchaseOrderOf` for each shipment and by summing the cube's shipments over the purchase-order members (the fact table's columns are hash-named, so no SQL on it). Check (b) writes the cube's two counts and the share worked from them (`ShareFigure`) for each supplier into a temporary `step-1-engine.json` and calls `expected.compare_steps` with no listed plug-ins and the step list `["1"]`.
- `ci/tests/package-files.test.sh` pins the `install-probes` timeout, so its three pins move from 40 to 45 with `.github/workflows/ci.yml` (a footprint extension). `--screen` measured 190 s (3.2 min, the three browser specs, on this machine), so the rule's "45 unless the measurement says more" holds.
- `Task` stays empty (task check 1 is Story 5.2's). The tier 2 job's 20-minute limit is unchanged: the story adds one class, one script and about four short builds (inference: the probe built in one try within a few seconds).

**DW-158** is addressed by the `KpiFixture`, `KpiAreaTest`, `StepOneAreasTest` and `step-one.test.sh` tasks and AC5.

**Footprint extensions (none contended):** `src/OcuDocket/Ops/OnTimeCube.cls`, `src/OcuDocket/Ops/OnTimeKpi.cls`, `src/OcuDocket/Text/OnTime.cls`, `src/OcuDocket/Test/BI/OnTimeTest.cls`, `src/OcuDocket/Test/Product/KpiFixture.cls`, `src/OcuDocket/Test/Api/KpiAreaTest.cls`, `src/OcuDocket/Test/Api/StepOneAreasTest.cls`, `ci/tier2/on-time.test.sh`, `ci/tier2/step-one.test.sh`, `web/browser/kpi-tiles.spec.ts`, `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`. In the footprint: `src/OcuDocket/BI/OnTime.cls`.

**Lead rulings, round 1 (2026-12-04, unattended run; policy 7fb552c).**
- Q2 ruled (decide): this story lands the one helper that keeps `KpiAreaTest`, `KpisTest`, `StepOneAreasTest`, `ci/tier2/kpis.test.sh` and `ci/tier2/step-one.test.sh` green with the real on-time declaration loaded (DW-158 is this story's entry; the files are Epic 4's test files, not contended). Epic 8's overlapping helper is the orchestrator's to reconcile at Epic 8's integrate-forward; this story does not read or depend on Epic 8's branch.
- Q4 ruled (veto, inbox U-65): the four texts proposed under Q4 are adopted as written (`.counted`, `.against`, `.left-out`, `.units`), in `OcuDocket.Text.OnTime`. Reversal: edit those four keys.
- Q1 and Q3 are cross-epic (Epic 3's unmerged recompute under the contended `src/OcuDocket/Flow/`; a grid-place convention binding Epic 8's tiles) and went to the orchestrator; its ruling is recorded here when it arrives.

**Lead ruling after implement (2026-12-04, veto, inbox U-69; Contest Planner guidance relayed by the orchestrator).** A judge must be able to tell from the on-time tile alone, guide off, the unit counted, the cutoff, what counts as on time, and the numerator and denominator. U-65's terms said the unit and the denominator but not the cutoff or that only the calendar date matters, so three definition terms were reworded in `OcuDocket.Text.OnTime` (lead edit, after `851a9e8`): `.counted` "Each supplier's delivered shipments, and of those the ones delivered on time. The share is the on-time count divided by the delivered count."; `.against` "The requested delivery date of each shipment, by calendar date: delivered on or before it is on time. The quantity delivered is not checked, and the committed date and the estimated arrival are not used."; `.left-out` "Shipments still on the way. Every delivery recorded counts, whatever its date: the as-of date does not change these counts." The name, the muted line and `.units` are unchanged. Tests read the catalog, so no test text changes; `ci/catalogs.py` and `ci/static-checks.sh` pass.

**Orchestrator rulings, round 1 (2026-12-04, both decide).**
- Q1: split (option b). This story builds the cube `OcuDocket.BI.OnTime`, the cube and KPI declarations, the catalog class `OcuDocket.Text.OnTime`, the DW-158 helper, and tier 2 tests that build the cube themselves through `Product.Cubes.Build`, including check (b), the cube against the engine. The criteria that need a production cube build (rebuilt in every recompute, the six rows on a fresh install, the Monday figures) moved to the new Story 5.3 (`5-3-show-the-on-time-figures-on-a-fresh-install-rebuilt-by-every`), which waits on Epic 3; `epics.md` carries the amended 5.1 block and the 5.3 block. Do not edit `src/OcuDocket/Flow/**`, and add no build command of this story's own: Epic 8's install-time build and Epic 3's recompute are unified by whichever of those epics merges second.
- Q3: the spine's Conventions row "KPI grid places" (`[ADDED 2026-12-04, Story 5.1, orchestrator ruling]`): 1 expiring stock, 2 expired stock, 3 late sales orders, 4 overdue shipments, 5 on-time share (the wide tile, UX-DR76), 6 revenue by basket, 7 humidity, 8 shippable stock. The on-time KPI declaration takes `GridPlace` 5.


## Verification

Run every command from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-5` with `export TMPDIR=<session scratchpad>`. Each command is its own foreground call with `timeout: 600000`; a call the harness moves to the background is waited for, never started twice. Slot B (`ocudocket-slot-b`, namespace `SC`) is for loading and compiling only. Every runtime test runs on throwaway stacks this session starts and takes down: `o51` (no `--env`: step 0 installed, the shape of CI's tier 2) and, once, `o51s` (`--env OCUDOCKET_STEPS=1`). `ci/stack.sh up` assembles the working tree; after a change, `bash ci/stack.sh reload --name o51` puts it in. No temporary folder is deleted (Rule 22). The browser account is the one spec-4-4's Verification uses; the password is never printed.

Shared surfaces: the `GET /v1/kpis` list and grid order (`KpiAreaTest`, `StepOneAreasTest`, `ci/tier2/kpis.test.sh`, `ci/tier2/step-one.test.sh`, `web/browser/kpi-tiles.spec.ts`, `task-check.spec.ts`, `guide.spec.ts`); the product's KPI definitions and built cubes after `KpiFixture.Load` (every caller of the fixture); the loaded cube declarations (Story 5.3's build); the catalog key set (`ci/catalogs.py`, the screen's generated strings); the `OcuDocket.BI` package; the `install-probes` timeout. Every test added or changed passes on a fresh environment, in either order.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/clock.py check && python3 -I ci/catalogs.py check && python3 -I ci/steps.py check && bash ci/static-checks.sh` -- expected: green.
- (loop) `bash ci/stack.sh up --name o51 > "$TMPDIR/o51.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) One call per class, in this order: `OcuDocket.Test.BI.OnTimeTest`, `OcuDocket.Test.Api.KpiAreaTest`, `OcuDocket.Test.Product.KpisTest`, `OcuDocket.Test.Api.StepOneAreasTest`: `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")\n' | bash ci/stack.sh session --name o51 SC` -- expected: all pass; the count equals the class's `Test` methods.
- (loop) `eval "$(bash ci/stack.sh info --name o51 | grep -E '^url=')"; OCD_TIER_STACK=o51 OCD_TIER_URL="$url" OCD_TIER_ROOT="$PWD" bash ci/tier2/on-time.test.sh` -- expected: 0 failures; then the same for `ci/tier2/kpis.test.sh` and `ci/tier2/step-one.test.sh`, one call each.
- (loop) With `OCD_SCREEN_STACK=o51`, `OCD_SCREEN_URL` from `ci/stack.sh info --name o51` (base with `/ocudocket/`) and the account above: `cd web && node_modules/.bin/playwright test browser/kpi-tiles.spec.ts > "$TMPDIR/o51-kpi.log" 2>&1; echo rc=$?` -- expected: rc=0, all passed, none skipped.
- (loop) `bash ci/stack.sh down --name o51` -- expected: `ci/stack.sh ls` no longer lists it.
- (once) The four classes in reverse order on a fresh `o51`, then down -- expected: green (Rule 19, either order).
- (once) `bash ci/stack.sh up --name o51s --env OCUDOCKET_STEPS=1`, the four classes and three scripts above one call each, then down -- expected: green.
- (once) `time bash ci/install-tier.sh --screen > "$TMPDIR/it-screen.log" 2>&1; echo rc=$?` -- expected: rc=0; `kpi-tiles.spec.ts`, `task-check.spec.ts` and `guide.spec.ts` passed with none skipped; the elapsed time sets the `install-probes` timeout.
- (once) `bash ci/tests/kpi-one-reader.test.sh`, `bash ci/tests/contract-step-one.test.sh`, `bash ci/tests/catalogs.test.sh`, `bash ci/tests/python-unit.test.sh`, then the other `ci/tests/*.test.sh` in two halves, one call each -- expected: green.

**Planned mutations (Rule 19).**
- AC1: a `$Horolog` in a source expression of the cube -> `ci/clock.py`; `OnTimeKpi` `Conditions` with two members -> `OnTimeTest` one-condition assertion.
- AC2: the `Uid` property's `sort="asc"` removed -> row order in `OnTimeTest` and `on-time.test.sh`; `.line` removed from the catalog -> the muted-line assertions; `GridPlace` 6 -> `OnTimeTest` grid-place assertion.
- AC3: `Timeliness` compares the full timestamp, not the date part -> `OnTimeTest` "On time" matrix row and check (b); the count condition on `[Delivery].[H1].[Delivered].&[Delivered]` -> check (b).
- AC4: `.line` removed -> the new `kpi-tiles.spec.ts` test.
- AC5: `KpiFixture.Load` without `Declared()` -> `KpiAreaTest` and `kpis.test.sh` on `o51`; in `Api.Kpi.Gather`, `If reads.%Size() = 0 Quit` removed -> the no-KPI test's "no request reached the reader".

**Mutations run (Rule 19; each applied, observed red, reverted, tree byte-identical by md5 and `git status --short`).**
- mutation: AC1, a `$Horolog` appended to the `PurchaseOrder` source expression in `BI/OnTime.cls` -> `ci/clock.py` FAIL `src/OcuDocket/BI/OnTime.cls:32 reads the clock: $Horolog`. Reverted.
- mutation: AC1, `OnTimeKpi` `Conditions` with two members -> `OnTimeTest` red: the definition's "has one condition" and "condition is the declared member key" assertions, and check (b) (SUP-0001 on-time 287 against 0). Reverted.
- mutation: AC2, `sort="asc"` removed from the `Uid` property -> `OnTimeTest` "row 0 is North Pole Confections, in uid order" red (and rows 2 and 3), and `ci/tier2/on-time.test.sh` red (rows in name order, 4 FAIL lines). Reverted.
- mutation: AC2, `ontime.kpi.line` removed from `Text/OnTime.cls` -> `OnTimeTest` "the Fixed muted line" red. Reverted. AC2, `GridPlace` 6 -> `OnTimeTest` "the KPI takes grid place 5" red. Reverted.
- mutation: AC3, `Timeliness` compares the whole timestamp (`actual ] requested`) -> `OnTimeTest` matrix row "2026-12-03 10:00:00 against 2026-12-03 08:00:00 is OnTime" red. Check (b) stayed green on the supplied dataset (measured: no supplied shipment arrives the same day after the requested time of day), so the matrix row is the pin for the date-part rule. Reverted.
- mutation: AC3, `TotalConditions` on `[Delivery].[H1].[Delivered].&[OnTheWay]` instead of `&[Delivered]` -> `OnTimeTest` check (b) red naming the supplier: "the cube and the engine differ for the supplier SUP-0001: ... delivered is 304 in the engine and 13 in the cube". Reverted.
- mutation: AC4, `ontime.kpi.line` removed -> `kpi-tiles.spec.ts` "the on-time tile reads its Fixed words..." red (`toHaveText` on the muted line). Reverted.
- mutation: AC5, `KpiFixture.Load` without `Declared()` (the product's `OcuOnTime` and `OcuOnTimeDelivered` definitions removed first, because `Declared` is never undone) -> `KpiAreaTest` red (`GET /v1/kpis` answers 500, 6 tests) and `ci/tier2/kpis.test.sh` red (`GET /v1/kpis answered 500`). Reverted.
- mutation: AC5, the `Declared()` call removed from `StepOneAreasTest.TestADispatchThroughTheRouterAnswersNotBuiltOrTheKpiEnvelope`, on a fresh step 0 stack (`o51`, no earlier `Declared`) -> that test red (`/v1/kpis` answers 500 where 200 is asserted; envelope assertions red). Reverted by copy, `cmp` identical.
- mutation: AC5, the `Declared` call removed from `ci/tier2/step-one.test.sh` (step 1 on), on the same fresh stack -> `step_one_fails=1` ("listKpis answered 500"). Reverted by copy, `cmp` identical.
- mutation: AC5, `If reads.%Size() = 0 Quit` removed from `Api.Kpi.Gather` (temporary, file restored by copy) -> `KpiAreaTest` no-KPI test "and no request reached the KPI reader" and "a call that reads nothing sends nothing" red. Reverted.

**QA (Rule 19; run on throwaway stack `q51`, each mutation applied, observed red, reverted by copy, md5 identical, `git status --short` showing only the test file).**
- (QA) `src/OcuDocket/Test/BI/OnTimeTest.cls`: five more matrix rows in `TestTimelinessAndDeliveryForEachRowOfTheMatrix` (year and month boundaries, a date-only arrival, early across months, late across months), `TestTheDeclarationsAndTheCatalogCarryTheirContract` (step, cube, measure, dimension, expected owner and figure, catalog keys; the six catalog entries render and never say "unreliable") and `TestTheSupplierNameAndThePurchaseOrderFallBackToNothingInvented`. The class now has 10 tests, 10 passed.
- mutation: AC1, `ExpectedFigure` "on-time" to "on-times" in `Ops/OnTimeKpi.cls` -> `OnTimeTest` "its expected answers are the engine's on-time figures" red. Reverted.
- mutation: AC2, `sort="asc"` removed from the `Uid` property -> `OnTimeTest` "row 0 is North Pole Confections, in uid order" red (rows 2 and 3 too) and `ci/tier2/on-time.test.sh` red (rows in name order, `on_time_fails=4`). Reverted. AC2, `ontime.kpi.name` changed to "On-time share by vendor" -> `OnTimeTest` "the tile has the Fixed name" red and `on-time.test.sh` "the tile's name is 'On-time share by vendor'" red. Reverted.
- mutation: AC3, `Timeliness` compares the first 7 characters (the month) -> `OnTimeTest` matrix row "2026-12-04 00:00:00 against 2026-12-03 08:00:00 is Late" red and check (b) red naming SUP-0001 (on-time 287 in the engine, 299 in the cube). AC3, `Timeliness` compares characters 6 to 10 (month and day, no year) -> only the two new year-boundary matrix rows red ("2027-01-01 00:00:00 against 2026-12-31 23:59:59 is Late"). Both reverted.
- mutation: AC4, the same catalog name change -> `kpi-tiles.spec.ts` "the on-time tile reads its Fixed words..." red (`toHaveText`, received "On-time share by vendor"). Reverted.
- mutation: AC5, `If reads.%Size() = 0 Quit` removed from `Api.Kpi.Gather` -> `KpiAreaTest` `TestWithNoKpiDeclaredBothCallsAnswerEmptyAndSendNothing` red ("and no request reached the KPI reader"). Reverted.
- mutation: (QA) `SupplierName` fallback `Quit uid` changed to `Quit ""` -> `OnTimeTest` "a uid that is no supplier is its own name" red. Reverted.
- Final run on the restored tree, fresh reload of `q51`: `OnTimeTest` 10 of 10, `KpiAreaTest` 18 of 18, `ci/tier2/on-time.test.sh` `on_time_fails=0`, `kpi-tiles.spec.ts` 8 passed. `q51` taken down.

**Code review (Rule 19; fresh step 0 stack `r51`, started and taken down by the review).**
- mutation: (review) AC4's "does not change with the settings", `ontime.kpi.line` given a `{minimum-days}` placeholder in `Text/OnTime.cls` -> `OnTimeTest.TestTheTileDoesNotChangeWithTheSettings` red ("the answer is the same with other settings in the context"), and the Fixed muted-line assertions red. Reverted by copy: `cmp` identical, `git status --short` unchanged, the file equal to HEAD.
- Before the review patches: `OnTimeTest` 10 of 10, `KpisTest` 11 of 11, `StepOneAreasTest` 6 of 6, `KpiAreaTest` 18 of 18, `StepOneDeclarationsTest` 8 of 8 (it applies `OnTimeCube` and `OnTimeKpi` through `Run(1, 7)`), `on-time.test.sh`, `kpis.test.sh` and `step-one.test.sh` 0 failures.
- A-5 probe (measured): a full build of `OcuDocketOnTime` takes 0.11 s; 295 `Api.Kpi` `List` reads made across a build started in a job all answered 200 with six rows.
- After the review patches (static checks green; reloaded): `OnTimeTest` 10 of 10 (with the new figure, values-read and six-row assertions), `KpisTest` 11 of 11, `KpiAreaTest` 18 of 18, `StepOneAreasTest` 6 of 6, `on-time.test.sh` (15 PASS), `kpis.test.sh` and `step-one.test.sh` 0 failures, `kpi-tiles.spec.ts` 8 passed and none skipped, `ci/tests/package-files.test.sh`, `ci/tests/install-tier-cli.test.sh` and `ci/tests/kpi-one-reader.test.sh` green. After the mutation was reverted, `OnTimeTest` 10 of 10 again on a fresh reload. `r51` taken down.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The cube `OcuDocketOnTime` (`OcuDocket.BI.OnTime`), the cube declaration `OnTimeCube`, the KPI declaration `OnTimeKpi` (`OcuOnTime` and `OcuOnTimeDelivered`, raw, one condition each, dimension `supplier`, `GridPlace` 5, no `Task`) and the catalog `OcuDocket.Text.OnTime` are in. The tile is served through Epic 4's unchanged path. DW-158 is closed by `KpiFixture.Declared()` and the changes to `KpiAreaTest`, `StepOneAreasTest` and `step-one.test.sh`.

**Files changed.**
- `src/OcuDocket/BI/OnTime.cls`: the cube and its four class methods (`Timeliness`, `Delivery`, `SupplierName`, `PurchaseOrderOf`).
- `src/OcuDocket/Ops/OnTimeCube.cls`, `src/OcuDocket/Ops/OnTimeKpi.cls`, `src/OcuDocket/Text/OnTime.cls`: the declarations and the catalog.
- `src/OcuDocket/Test/BI/OnTimeTest.cls` (8 tests, including check (b)), `ci/tier2/on-time.test.sh`, `web/browser/kpi-tiles.spec.ts` (one more test): the three tiers.
- `src/OcuDocket/Test/Product/KpiFixture.cls`, `src/OcuDocket/Test/Api/KpiAreaTest.cls`, `src/OcuDocket/Test/Api/StepOneAreasTest.cls`, `ci/tier2/step-one.test.sh`: DW-158.
- `.github/workflows/ci.yml` (`install-probes` 40 to 45 minutes), `ci/tests/package-files.test.sh` (its pins follow).

**Review.** Four layers, 32 findings: high 0, medium 1, low 30, false 1. Patches applied: the tier 2 script now fails when its checks block crashes or prints nothing (medium), asserts the JSON content type, and the browser test reads the span before the Definition press (lows); two `mutation:` lines added for the new `Declared()` callers. Deferred: none. Every rejected finding and its reason are in the Review Triage Log. Follow-up review recommended: false (one medium patched, no high).

**Verification (after the last patch).** `ci/layers.py`, `ci/clock.py`, `ci/catalogs.py`, `ci/steps.py` and `ci/static-checks.sh` green. On fresh stack `o51` (step 0): `OnTimeTest` 8 of 8, `KpiAreaTest` 18 of 18, `KpisTest` 11 of 11, `StepOneAreasTest` 6 of 6; `ci/tier2/on-time.test.sh` (15 PASS), `kpis.test.sh` and `step-one.test.sh` 0 failures; `kpi-tiles.spec.ts` 8 passed, none skipped; the two new AC5 mutations red on a fresh stack. All 29 `ci/tests/*.test.sh` green. Before the review patches, the implementation pass also ran the reverse class order on a fresh `o51`, the step 1 stack `o51s` (four classes and three scripts) and `ci/install-tier.sh --screen` (190 s; `kpi-tiles`, `task-check`, `guide` passed), all green; the review patches touch only `on-time.test.sh` and `kpi-tiles.spec.ts`, which `o51` re-ran. `o51` is down.

**Footprint extensions (none contended).** `src/OcuDocket/Ops/OnTimeCube.cls`, `src/OcuDocket/Ops/OnTimeKpi.cls`, `src/OcuDocket/Text/OnTime.cls`, `src/OcuDocket/Test/BI/OnTimeTest.cls`, `src/OcuDocket/Test/Product/KpiFixture.cls`, `src/OcuDocket/Test/Api/KpiAreaTest.cls`, `src/OcuDocket/Test/Api/StepOneAreasTest.cls`, `ci/tier2/on-time.test.sh`, `ci/tier2/step-one.test.sh`, `web/browser/kpi-tiles.spec.ts`, `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`.

**Residual risks.** `Declared()` is never undone: a stack that ran it keeps the on-time definitions and a built cube (spec decision). The production build, the fresh-install and Monday criteria are Story 5.3's. Slot B holds a compiled `OcuDocket.BI.OnTime` from the implementation pass. The `install-probes` timeout is a rule-based 45 minutes, not a fresh hosted measurement. Retro A-5 (one failing KPI read failing the whole answer) is unchanged.
