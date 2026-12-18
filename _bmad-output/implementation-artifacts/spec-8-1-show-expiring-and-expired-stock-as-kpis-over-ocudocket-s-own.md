---
title: 'Story 8.1: Show expiring and expired stock as KPIs over OcuDocket''s own inventory cube'
type: 'feature'
created: '2026-12-04'
status: 'done'
baseline_revision: '67d8f7e8e12296d166abd09131713c974bbb4a5b'
baseline_commit: '67d8f7e8e12296d166abd09131713c974bbb4a5b'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-8-context.md'
warnings: [oversized]
deferred:
  - summary: >-
      With no expired lots the Expired level has no member, so the raw KPI reads may answer no value and the expired tile throws internal, which fails the whole GET /v1/kpis list.
    evidence: |-
      Unverified (maybe-false, medium if true). ExpiredStockKpi.Figure throws internal for a missing raw value as the spec says, and ExpiringStockKpi passes the missing expired value to ShareOf as gone, so the with-expired share would read as no value. What would settle it: build the cube on data with no expired lot (as-of date earlier than every expiry date) and read OcuExpiredUnits and OcuExpiredLots through KpiGate.Read.
    location: >-
      src/OcuDocket/Ops/ExpiredStockKpi.cls (Figure), src/OcuDocket/Ops/ExpiringStockKpi.cls (Answer)
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** Task 4 needs the first two real step 1 warehouse KPIs, the share of stock expiring within 3 weeks and expired stock, as tiles under the decision list. Epic 4 built the KPI framework, but no real KPI declaration, no `OcuDocket.BI` cube and no cube build exist yet, so `GET /ocudocket/api/v1/kpis` serves no real tile.

**Approach:** Add one cube `OcuDocketInventory` (class `OcuDocket.BI.Inventory`) over the product's lots, with its expiry level worked at build time from the context's as-of date. Add one install-time command that builds every declared cube in the change item. Add a cube declaration, two KPI declarations over Epic 4's `KpiDeclaration` and this epic's catalog class. Serve everything through the existing `Api.Kpi` → `KpiGate` → `KpiReaderItem` → `Product.Kpis` path, and add the README part with the U-41 text. Also update the Epic 4 tests that switch step 1 on at run time (retro F-12).

## Boundaries & Constraints

**Always:**
- KPI values are read only through `KpiReaderItem` and `Product.Kpis` (U-54). Every definition is raw (`valueType: raw`).
- The share is `Formatter.ShareFigure` of two raw KPIs: the count `OcuExpiringUnits` and the total `OcuStockUnits`.
- Every sentence comes from the catalog class `OcuDocket.Text.Warehouse` (prefix `warehouse`, `Step = "1"`), and every figure from `OcuDocket.Text.Formatter`.
- Counting rules equal the engine's (`python/ocudocket/engine/stock.py`):
  - Stock is quantity > 0.
  - A lot is expired when the date part of `expirationDate` is before the as-of date. A lot that expires on the as-of date is not expired.
  - Expiring means not expired and expiry ≤ as-of + 21, so day 21 counts.
- The cube's expiry level is worked at build time by a source expression. That expression calls a class method of the cube, which takes the as-of date from `OcuDocket.Core.Context.Recorded().AsOf`. It never reads the clock and never calls the rules core.
- Only the change item calls `OcuDocket.Product.Cubes.Build`, through the new command.
- Expected figures are read only from `expected/supplied/<as-of>/step-1-engine.json`, which already holds every figure this story needs. This story adds no `expected/` file.
- Non-ASCII text (for example `·`) is written as an escape (`·` in catalog JSON), per Rule 14.

**Never:**
- Use a shipped cube (`SC.Core.Analytics.Cube.*`), a percentage KPI, the product's rounded percentage, KPI listings, or `kpiissues`.
- Write a reference figure literally into a catalog entry or source. `ci/readme.py` fails on a catalog number ≥ 3 significant digits that equals a loaded figure.
- Edit `contract/**`, `src/OcuDocket/Api/Kpi.cls`, `Product/Kpis.cls`, `Product/Cubes.cls`, `Ops/KpiDeclaration.cls`, `Ops/CubeDeclaration.cls`, `Flow/**`, `Store/**`, the screen (`web/src/**`), `release/steps` or `ci/seams.txt`.
- Set `Task` on the declarations (task check 4 is Story 8.4's), or change the rule that one failing declaration fails the whole answer (A-5, not this story's).
- Add a browser or install-tier case.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Fresh install, default date | Stack installed with step 1 on, supplied data, as-of 2026-12-11 | `GET /v1/kpis` holds `OcuExpiringUnits` first: figure `{text:"52.6%", value:"52.6"}`, units "of stock on hand", and a setting line naming 64,569 of 122,783 units, 5,091 expired units and 56.7%. Then `OcuExpiredUnits`: figure text "8 lots · 5,091 units", value "5091". Both have three definition terms | No error expected |
| Monday install | Stack installed with step 1 on and `OCUDOCKET_AS_OF=2026-12-14` | Expiring 53.3% (65,426 of 122,783; with expired 59.5%); expired "10 lots · 7,691 units". All equal the Monday `step-1-engine.json` | No error expected |
| Lot on the as-of date | A lot whose expiry date equals the as-of date | Status `Within21`, never `Expired` | — |
| Day 21 / day 22 | Expiry = as-of + 21 / + 22 | `Within21` / `Later` | — |
| Quantity 0 | The supplied data's one lot of quantity 0 | Not in the cube: its fact count is 119, the SQL count of quantity > 0 | — |
| Built, not queried | As-of changed in Config without a rebuild | KPI values unchanged. After a rebuild through the command, they follow the new date | — |
| Step 1 switched on at run time on a step 0 install | Tests set `^OcuDocket.Config("steps")="0 1"` | `OcuDocket.Test.BI.DeclaredKpis.Ready()` applies the loaded cube and KPI declarations and builds the declared cubes through the command. The list answers 200 | `Unready()` removes only the KPI definitions `Ready` created |
| Zero total | `OcuStockUnits` reads 0 or no value | Share figure is `kpis.share.no-value` with value "", and the with-expired share does the same | Base `ShareOf` rule |
| Build lock | `%BuildCube` answers ERROR #20005 | Retried up to five times, 2 s apart | After the fifth try, the command ends failed. The install stops naming the command (`AfterInstall`) |

</intent-contract>

## Code Map

The existing seams this story builds on:

| Path | What it is, and what this story does with it |
|---|---|
| `src/OcuDocket/Ops/KpiDeclaration.cls` | The base of the two KPI declarations (rank 6). See the parameter list below. Not edited. |
| `src/OcuDocket/Ops/CubeDeclaration.cls` | Rank 5, `CubeClass`. `Apply` only grants the listing table (the `kpiissues` lead). Not edited. |
| `src/OcuDocket/Product/Cubes.cls:19` | `Build(cubeName)` is the one full build, synchronous and taking the logical name. No production caller exists yet. |
| `src/OcuDocket/Ops/AfterInstall.cls:140-183` | `InstallCommands` and `SendInstallCommands` send every loaded `Flow.Command` with `InstallOrder ≥ 1` through `Flow.Gate.Send`, waiting 600 s. A command that does not end applied stops the install. |
| `src/OcuDocket/Flow/Command.cls`, `Flow/Changes.cls` | The command base. The change item admits an install-time command even before ready and loads the context for `Run(context, .changed)`. Not edited (contended). |
| `src/OcuDocket/Api/Kpi.cls` | `List` (24-35), `Declarations` (83-109), `Gather` (113-129) and the `internal` on a failed read (128). Serves the declarations by `GridPlace`, then by class. Not edited. |
| `src/OcuDocket/Core/Context.cls:42` | `Recorded()` gives the install's as-of date. `Core/Config.cls:46` `AsOf()` is under it. |
| `src/OcuDocket/Core/Declaration.cls:52` | `Run(first, last)` runs the loaded declarations of the ranks given. `Core/Subclasses.cls:32` `Loaded(base)` honors the step switch. |
| `src/OcuDocket/Product/Kpis.cls` | `Get` (43), `Define` (28) and `Remove` (51), used by the test helper. |
| `src/OcuDocket/Product/KpiGate.cls:15` | `Read(reads, .values)` is the reader hop that tests use for raw values. |
| `src/OcuDocket/Test/Product/KpiFixture.cls` | The model to copy: a cube over `SC.Data.ProductInventory` (40-56), declarations (106-139), a catalog (58-86) and `Build` with the 20005 retry (169-177). Edited only in `Load`/`Build`/`Unload`, as the tasks say. |
| `src/OcuDocket/Text/Formatter.cls` | The figure writers. See the list below. |
| `src/OcuDocket/Text/Kpis.cls` | Holds `kpis.share.no-value` and the definition labels. |
| `src/OcuDocket/Text/Guide.cls:19-20` | Precedent for the `·` escape. |
| `src/OcuDocket/Ops/Figures.cls:72-88` | How the install works the engine's `stock.*` figures over the live tables through `Rules.Bridge` (`ocudocket_io.expected:compare_steps`). This is the route for check (b). `Test/Rules/ReadersTest.cls:18-31` shows `Bridge.Call`. |
| `irislib/SC/Core/Data/ProductInventory.cls` | Fields: `quantity` (%Numeric) and `expirationDate` (%DateTime, so compare its first 10 characters), plus `productId` and `uid`. Table `SC_Data.ProductInventory`, 120 rows, one of them of quantity 0. |
| `irislib/SC/Core/Analytics/Cube/ProductInventoryCube.cls` | Not to be used: its expiration status reads the wall clock (E-36). |
| `ci/clock.py` | Scans XData strings too, and forbids `Core.Clock` calls from `src/OcuDocket/BI/`. |
| `ci/layers.py:162` | Allows `sourceClass="SC..."` only under `BI/`. |
| `ci/catalogs.py` | Keys have three segments, and some words are banned. |
| `ci/readme.py` | `<!-- expected: supplied/2026-12-11/step-1-engine/<figure> -->` and `<!-- definition: step-1-engine <key> -->…<!-- /definition -->` markers. It skips step 1 owners while `release/steps` is `0`. |
| `docs/readme/` | Existing parts are 10-install, 20-reset, 30-api and 40-ipm. Epic 6 uses 52-lots. |
| `src/OcuDocket/Test/Api/KpiAreaTest.cls` | Sets steps `"0 1"` (41). Its no-KPI test (162-179) pins "empty and nothing sent" only when nothing is declared (172-175). |
| `src/OcuDocket/Test/Api/StepOneAreasTest.cls` | Sets `"0 1"` at 52, 64, 75 and 94, and dispatches `GET /v1/kpis`. |
| `ci/tier2/step-one.test.sh` | `set_steps "0 1"` at :127. It expects 200 and a valid body. |
| `ci/tier2/kpis.test.sh`, `web/browser/*.spec.ts` (through `web/browser/stack.ts:71-77`) | Switch step 1 on and call `KpiFixture.Load`/`Unload`. They filter to `OcuZz` ids. |

`KpiDeclaration` parameters:
- `KpiName`, `CubeName`, `Measure`, `Conditions` (MDX members separated by `;`)
- `TotalKpiName`, `TotalConditions`
- `CatalogKeys` (keys `.name`, `.units`, `.counted`, `.against`, `.left-out`, `.line`)
- `GridPlace`, `Task`, `ExpectedOwner`, `ExpectedFigure`

Its methods `Answer`, `Figure`, `Reads` and `Apply` are overridable, and `ShareOf`, `Plain` and `Say` are its helpers.

`Formatter` methods used here:
- `ShareFigure(part, whole)` gives `{text, value}`, rounded half up, and refuses a whole of 0.
- `Count(n, singular, plural)`
- `Number`
- `Figure(text, value)`

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/BI/Inventory.cls` -- NEW `%DeepSee.CubeDefinition`, cube `name="OcuDocketInventory"`, `sourceClass="SC.Data.ProductInventory"`, `buildRestriction` quantity > 0, `countMeasureName="Lots"`.
  - Measure `Units`: SUM of `quantity`.
  - Dimension `Expiry`, hierarchy `H1`, level `Status`, with `sourceExpression="%cube.ExpiryStatus(%source.expirationDate)"`.
  - `ClassMethod ExpiryStatus(expiry, asOf = "")`:
    - An empty `asOf` means `OcuDocket.Core.Context.Recorded().AsOf`.
    - Returns `Expired` when the date is before the as-of date, `Within21` from the as-of date to as-of + 21, `Later` after that, and `None` for an empty expiry date.
  - No clock, no rules core. This is the cube the AD-5 build-time rule binds.
- `src/OcuDocket/BI/BuildCubes.cls` -- NEW command extending `OcuDocket.Flow.Command`, with `Step = "1"` and `InstallOrder = 1`.
  - `Run` builds every loaded `OcuDocket.Ops.CubeDeclaration` (`Subclasses.Loaded`) by its cube's logical name (`%DeepSee.Utils` gives the name for the class), in class order, and sets `changed = 0`.
  - `ClassMethod Build(cubeName)` calls `Product.Cubes.Build` and retries on 20005 up to five times, 2 s apart.
  - This is the one caller the AD-5 rule wants. Install-time sending is free through `AfterInstall`.
- `src/OcuDocket/Test/Product/KpiFixture.cls` -- `Build()` delegates to `OcuDocket.BI.BuildCubes.Build(..#CubeName)` (Rule 2: one retry loop). `Load` ends with `OcuDocket.Test.BI.DeclaredKpis.Ready()`, and `Unload` starts with `Unready()`. This keeps every fixture user (KpiAreaTest, KpisTest, kpis.test.sh, browser specs) green beside the real declarations (F-12).
- `src/OcuDocket/Ops/InventoryCube.cls` -- NEW `CubeDeclaration`, with `Step "1"` and `CubeClass "OcuDocket.BI.Inventory"`.
- `src/OcuDocket/Text/Warehouse.cls` -- NEW catalog, `Prefix "warehouse"`, `Step "1"`. It is this epic's one catalog; Stories 8.2 to 8.4 add to it. Entries (the words may be tuned within the EXPERIENCE vocabulary, but stay numberless with placeholders):
  - `warehouse.expiring.name`: "Stock expiring within 3 weeks"
  - `.units`: "of stock on hand"
  - `.counted`: "Units on hand that are not expired and expire within 21 days, as a share of all units on hand."
  - `.against`: "The as-of date. A lot that expires on it is not expired, and one that expires 21 days after it is counted."
  - `.left-out`: "Lots of quantity 0."
  - `.counts`: "{count} of {total} units."
  - `.with-expired`: "Expired stock is not in this figure and is shown separately. With the {expired} expired units counted too, the share is {share}."
  - `warehouse.expired.name`: "Expired stock"
  - `.figure`: "{lots} · {units}"
  - `.one-lot`, `.many-lots`, `.one-unit`, `.many-units`: the singular and plural words, named apart from the base's `.units` key, reusing a common catalog's words if one exists
  - `.counted`: "Lots and units on hand whose expiry date is before the as-of date."
  - `.against`: "The as-of date. A lot that expires on it is not expired."
  - `.left-out`: "Lots of quantity 0."
- `src/OcuDocket/Ops/ExpiringStockKpi.cls` -- NEW `KpiDeclaration`:
  - `Step "1"`, `KpiName "OcuExpiringUnits"`, `CubeName "OcuDocketInventory"`, `Measure "Units"`, `Conditions "[Expiry].[H1].[Status].&[Within21]"`, `TotalKpiName "OcuStockUnits"`, `TotalConditions ""`, `CatalogKeys "warehouse.expiring"`, `GridPlace 1`, `ExpectedOwner "step-1-engine"`, `ExpectedFigure "stock.expiring.21.share"`.
  - Overrides `Reads` to add `OcuExpiredUnits`, and `Answer` (super first) to set:
    - `setting` = `.counts` + " " + `.with-expired`
    - `definition.leftOut` = `.left-out` + " " + `.with-expired`
  - The parameters are `count`/`total`/`expired` from `Formatter.Number` and `share` from `ShareOf(expired + expiring, total)`, so the no-value rule holds. No figure literal.
- `src/OcuDocket/Ops/ExpiredStockKpi.cls` -- NEW `KpiDeclaration`:
  - `Step "1"`, `KpiName "OcuExpiredUnits"` with a subclass parameter `LotsKpiName "OcuExpiredLots"`, `Measure "Units"`, `Conditions "[Expiry].[H1].[Status].&[Expired]"`, `CatalogKeys "warehouse.expired"`, `GridPlace 2`, `ExpectedOwner "step-1-engine"`, `ExpectedFigure "stock.expired.units"`.
  - Overrides `Apply` (super, then define `OcuExpiredLots` with `Measure "Lots"` and the same condition, via `Definition`), `Reads` (both) and `Figure`.
  - `Figure` returns `Figure(<.figure rendered with Count(lots, .one-lot, .many-lots) and Count(units, .one-unit, .many-units)>, <units raw>)`. With no value it throws `internal`, as the base does.
  - `Answer` sets `units` to "" because the unit words are inside the figure text.
- `src/OcuDocket/Test/BI/DeclaredKpis.cls` -- NEW test helper (not a `*Test`):
  - `Ready()` records which loaded KPI definition names (the KPI and total names of every loaded `KpiDeclaration`, plus `LotsKpiName` where declared) `Product.Kpis.Get` does not find, in `^OcuDocketTest("declared")`. It then runs `Declaration.Run(5, 6)`, sends `OcuDocket.BI.BuildCubes` through `Flow.Gate.Send`, and requires `applied`.
  - `Unready()` removes the recorded names with `Product.Kpis.Remove` and kills the record.
- `src/OcuDocket/Test/BI/InventoryTest.cls` -- NEW tier 2 class. It saves steps, sets `"0 1"` and calls `Ready` in `OnBeforeAllTests`, and puts both back after. Tests:
  - `ExpiryStatus` boundaries with an explicit as-of (the day before, the day, day 21, day 22, empty).
  - Fact count = the SQL count of quantity > 0 (119 on supplied).
  - Check (b): the raw values through `KpiGate.Read` equal the engine's `stock_on_hand`, `expired_stock` and `expiring_within(21)` over the live tables via `Rules.Bridge`, and the tiles of `Api.Kpi` `List` equal `ShareFigure` and `Count` of the engine numbers. On supplied/2026-12-11 they also equal `step-1-engine.json`.
  - Build-time: set `^OcuDocket.Config("asOf")` to 2026-12-14 without a rebuild, and the values are unchanged. Rebuild through the command, and they equal the Monday file. Put the as-of date back and rebuild, also on failure, and the values equal the 2026-12-11 file; a second rebuild at the same as-of date gives identical values.
- `src/OcuDocket/Test/Api/KpiAreaTest.cls` -- re-pin `TestWithNoKpiDeclaredBothCallsAnswerEmptyAndSendNothing`. Inside it, set steps to `"0"` so that no step 1 declaration is loaded, then assert that both calls answer empty and nothing is sent, unconditionally. Then restore `"0 1"`. Nothing else changes.
- `src/OcuDocket/Test/Api/StepOneAreasTest.cls`, `ci/tier2/step-one.test.sh` -- after each switch to `"0 1"` that reads `/v1/kpis`, call `DeclaredKpis.Ready()`, and call `Unready()` in their cleanup.
- `ci/tier2/stock-kpis.test.sh` -- NEW HTTP test as `sam`.
  - It switches step 1 on and calls `Ready` unless the install has step 1, restoring both after.
  - `GET /v1/kpis` must answer 200 and validate against `listKpis`.
  - The first two ids must be `OcuExpiringUnits` and `OcuExpiredUnits`.
  - Figures and setting must match `expected/supplied/<envelope asOf>/step-1-engine.json`: "52.6%" and "8 lots · 5,091 units"; the setting holds 64,569, 122,783, 5,091 and 56.7%, and `definition.leftOut` holds 5,091 and 56.7%.
  - It prints `kpis_seconds=<curl time_total>` and `stock_kpis_fails=<n>`.
- `docs/readme/58-warehouse-kpis.md` -- NEW README part. Story 8.4 extends it. It has:
  - a short heading;
  - the two KPIs with each definition term inside `definition` markers (owner `step-1-engine`, keys `warehouse.*.counted|against|left-out`);
  - the figures 52.6, 64,569, 122,783, 8, 5,091 and 56.7, each behind its `expected` marker (`stock.expiring.21.share`, `stock.expiring.21.units`, `stock.on-hand.units`, `stock.expired.lots`, `stock.expired.units`, `stock.expiring.21.share-with-expired`);
  - the sentence that expired stock is not in the share and is shown separately, and that counting both the share is 56.7%.
  - No fenced block. "The KPIs of the contest's tasks", never "every KPI".

**Acceptance Criteria:**
- **Build-time levels.** Given the cube `OcuDocketInventory` in `OcuDocket.BI`, when the change item builds it, then:
  - its `Expiry` level is worked at build time from the context's as-of date: changing the as-of date without a rebuild leaves the KPI values unchanged, and a rebuild follows it;
  - its fact count leaves out the lot of quantity 0;
  - a lot expiring on the as-of date is `Within21`, not `Expired`;
  - `ci/clock.py` and `ci/layers.py` pass, and no `SC.Core.Analytics` cube is named.
- **The two tiles.** Given a fresh install with step 1 on, when `sam` calls `GET /ocudocket/api/v1/kpis`, then:
  - the first two tiles are "Stock expiring within 3 weeks" and "Expired stock";
  - the share is worked from the raw values `OcuExpiringUnits` (64,569) and `OcuStockUnits` (122,783), served in its line;
  - it reads "52.6%" with "of stock on hand";
  - expired stock reads "8 lots · 5,091 units";
  - every figure equals `step-1-engine.json`;
  - check (b) on that instance shows the raw values equal the engine's stock functions.
- **U-41 text.** Given the expiring tile, its "Definition" and the README part, when a reader sees the share, then each says that expired stock is not in this figure and is shown separately, and that counting both the share is 56.7% with 5,091 expired units. On the screen these figures are worked from the live raw KPIs, and they equal `expected/`. `ci/readme.py`, run on a copy with step 1 on, compares the README figures and the definition terms (PASS, no SKIP).
- **Monday.** Given an install with `OCUDOCKET_AS_OF=2026-12-14` and step 1 on, when the tiles are read, then they equal the Monday file (10 lots · 7,691 units; 53.3%). A second full build through the command gives identical tiles, so nothing reads the calendar.
- **Definitions.** Given each tile's "Definition", when it is opened, then its three terms are the `OcuDocket.Text.Warehouse` entries the README's definition markers compare with.
- **F-12.** Given the real declarations are loaded, when `KpiAreaTest`, `KpisTest`, `StepOneAreasTest`, `ci/tier2/kpis.test.sh` and `ci/tier2/step-one.test.sh` run, then they pass and still pin "nothing declared means empty answers and no reader request".
- **Timing.** Given the real KPIs on the step 1 stack, when one `GET /v1/kpis` is timed, then its seconds are recorded under Verification (A-8/F-10).

### Review Findings

Code review 2026-12-04 (full-opus tier; layers blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor, each run from this worktree). 43 raw findings, grouped into 13 entries: 0 high, 5 medium, 8 low. 11 patched, 2 deferred (DW-168, DW-169), 25 rejected. Each entry gives severity / fix-risk / footprint / spec-status.

- [x] [Review][Patch] `warehouse-readme.test.sh` asserted the repo-wide totals of `ci/readme.py` ("6 figures and 6 definitions") and failed on any FAIL/SKIP from any part, so Epic 6's `52-lots.md` (13 figures with both parts) or Story 8.4's extension turns it red [ci/tests/warehouse-readme.test.sh:35] — medium / low / in-story / clear. The copy now holds this part alone under `docs/readme/`, and the expected totals are counted from the part's own markers; green beside `OCD-epic6:docs/readme/52-lots.md` (blind+auditor+gap)
- [x] [Review][Patch] `warehouse-readme.test.sh` stated reference figures (52.6%, 56.7%, 5,091) as literals, against AD-21 "nothing else states an expected figure" [ci/tests/warehouse-readme.test.sh:61] — medium / low / in-story / clear. The U-41 check pins the markers, and the three figure mutants change the last digit of the number behind a marker (`bump`); graded medium because it is test code, not an AC's implementation (auditor)
- [x] [Review][Patch] `InventoryTest.FileFigures` read `expected/` with `%Stream.FileCharacter`, against the Expected answers convention ("ObjectScript reads them only through `Rules.Bridge`"); a missing file also threw in `%FromJSON` [src/OcuDocket/Test/BI/InventoryTest.cls:69] — medium / low / in-story / clear. Now `Rules.Bridge.Call("ocudocket_io.expected:read", ...)`, empty when the date has no file (auditor+edge)
- [x] [Review][Patch] `TestUnreadyRemovesOnlyTheDefinitionsThatReadyCreated` took its expected values from the record that `Ready` writes, so "Ready records every name" (which on a step 1 install would delete the install's definitions at the first `Unready`) stayed green [src/OcuDocket/Test/BI/InventoryTest.cls:301] — medium / low / in-story / clear. Rewritten to set up its own state: every declaration applied with nothing recorded, `OcuStockUnits` removed, `Ready` then `Unready`, only that one gone; the record is put back after (gap)
- [x] [Review][Patch] The two-tiles AC's "with 'of stock on hand'" had no pinning assertion [src/OcuDocket/Test/BI/InventoryTest.cls:226] — medium / low / in-story / clear. `TestTheTwoTilesAreFirstInTheList` compares the expiring tile's `units` with `warehouse.expiring.units` (blind+gap)
- [x] [Review][Patch] Public text on edge values: a total of 0 read "the share is No share: the total is 0.." and one expired unit read "1 expired units" [src/OcuDocket/Ops/ExpiringStockKpi.cls:48] — low / low / in-story / clear (the spec lets the words be tuned). `.with-expired` now takes `{expired}` as `Formatter.Count` with the new `.one-expired-unit`/`.many-expired-units` words, and a share with no value uses `.with-expired-none` ("Expired stock is not in this figure and is shown separately. {share}"). The usual line is unchanged ("With the 5,091 expired units counted too, the share is 56.7%."); `TestAZeroTotalGivesTheNoValueShare` pins the single ending and the singular (blind, implement residuals)
- [x] [Review][Patch] The README's U-41 sentence gave 56.7% without the 5,091 expired units the AC names [docs/readme/58-warehouse-kpis.md:13] — low / low / in-story / clear. It now reads "Counting both, with the 5,091 expired units, the share is 56.7%.", both behind `expected` markers (7 figure markers now) (auditor)
- [x] [Review][Patch] Only the expiring read having no value left the with-expired share's gone flag untested [src/OcuDocket/Test/BI/InventoryTest.cls:249] — low / low / in-story / clear. A fourth case asserts the no-value sentence (gap)
- [x] [Review][Patch] `stock-kpis.test.sh` said "answers 200 as JSON" and never checked the content type [ci/tier2/stock-kpis.test.sh:89] — low / low / in-story / clear (blind)
- [x] [Review][Patch] The "every unit is expired" assertion sat under `If $IsObject(tile)` with nothing asserting the tile exists [src/OcuDocket/Test/BI/InventoryTest.cls:531] — low / low / in-story / clear (gap)
- [x] [Review][Patch] ACs whose pinning test had no `mutation:` line (build-time unchanged without a rebuild, no shipped cube, the tile names, check (b), the Monday identical build, the F-12 `Ready` calls of `KpiFixture.Load` and `StepOneAreasTest`) — low / low / in-story / clear. Each applied on a throwaway stack, observed red and put back; lines under Verification (gap)
- [x] [Review][Defer] The 2 s pause between lock retries is not pinned [src/OcuDocket/BI/BuildCubes.cls:48] — deferred: DW-168 `wontfix-accepted`. A hermetic elapsed-time check needs a clock read that AD-3 and `ci/clock.py` allow only in `Core.Clock`; reopen_if an install or tier 2 log shows BuildCubes failing on 20005 with its tries under `Pause` s apart (gap)
- [x] [Review][Defer] Check (b) runs only where a reference file exists for the date, and a differing figure of an owner sorted before `step-1-engine` ends the comparison (a false red, never a false green: a figure is listed only when engine and file agree) [src/OcuDocket/Test/BI/InventoryTest.cls:Worked] — deferred: DW-169 `by-design` (Design Note 16) (blind+auditor+edge)

**DW-164 (owned by this story; for the lead's adjudication):** refuted from the code and the measurement. `ExpiredStockKpi.Figure` throws `internal` only when `KpiDeclaration.One` reports no value, which `Product.Kpis.Read` sets only when the product answers a read with a 500. For a filter member that no fact has, the product answers 0. QA measured this on a fresh install at as-of 2026-11-01 and by a rebuild. `TestWithNoExpiredLotsAndWithNoLotsExpiringBothTilesStillAnswer` pins it at the reader ("the reader answers 0, not no value": `Raw` gives "?" for no value) and at the list (both tiles answer). It passed again in this review on a step 1 stack and in tier 2 on a step 0 install.

**Rejected (25):**
- false: `^OcuDocketTest` should be `^OcuDocket.Test` (blind). `AfterInstallTest:46,61` and `ChangesTest:139` kill `^OcuDocket.Test` whole, so a separate global is what keeps the run record.
- false: no test checks that a step 0 install sends no install-time command (blind). `ci/install-tier/default.sh:73` asserts `STEP install-commands none declared` on the default install.
- false: `ExpiringStockKpi` reads `OcuExpiredUnits` while `ExpiredStockKpi` might not be loaded (edge). Both are `Step "1"` declarations of one story and always load together.
- false: as-of read per fact could mix two dates within one build (edge). The as-of date is set at install only (owner-fixed value, AD-3).
- low, spec-bound: `BuildCubes.Run` reports `changed = 0` (edge). Decided-in-stage 8.
- low, spec-bound: `KpiAreaTest` dropped its step 1 list-size and fixture-id assertions (edge). The task orders an unconditional re-pin under steps "0"; the real tiles are pinned by `InventoryTest` and `stock-kpis.test.sh`.
- low: tests pin the U-41 phrases ("not in this figure", "shown separately") word for word (auditor, Catalogs convention). U-41 and the AC require the tile to say those two things; the phrases are the specified claims, not incidental wording.
- low: `KpiFixture.MdxValue` gained a `cube` argument outside `Load`/`Build`/`Unload` (auditor). A backward-compatible default; extending it is Rule 2's preference over a copy in `InventoryTest`.
- low: `BuildCubes.Build` takes a `builder` and a `pause` (a test seam in product code), and nothing in `ci/` enforces "only the change item builds" (auditor, blind). The default is the product's one build method, and no product caller passes another. Enforcing it needs a new CI rule.
- low: `InventoryTest` rebuilds by calling `BuildCubes.Build` in its own process, not through the change item (auditor). It is the command's own build method, and `Config.AsOf` caches nothing.
- low: the lock retry matches "20005" in the error text, and the stand-in fakes it as a general error (edge, blind). The pattern moved unchanged from `KpiFixture.Build`. A non-lock error with those digits would only be retried before failing.
- low: `BuildCubes.Run` with an uncompiled cube class fails with a generic error (edge). Rank 5's grant on that class stops the install first, and the install message names the command.
- low: "0 of 0 units" and "0 expired units" when a read has no value (edge). No value needs a 500 from the product for a defined KPI, which was not observed. Blind's related point, that the sentence says "the total is 0" beside a real total, is Epic 4's `kpis.share.no-value` text and was left as it is.
- low: product KPI definitions `OcuStockUnits` and `OcuExpiredLots` carry the expiring/expired labels and descriptions (blind). Base `KpiDeclaration.Definition` behavior. No OcuDocket screen shows those labels, and distinct labels would be new public text.
- low: `DeclaredKpis.Ready` on a Get error other than not-found, `Unready` killing its record after a failed Remove, `Names` covering three parameters, and `Unready` leaving the cube and the grant (edge; 4 findings). Test helper on throwaway stacks; already triaged in the implement review.
- low: `OnAfterAllTests` does not rebuild after restoring the as-of date, and tests rely on earlier test bodies restoring the cube (edge, gap). Each test that moves the date restores and rebuilds itself, also on failure. A failed restore gives a red, never a false green.
- low: `TestTheCubeFollowsTheBoundaries…` assumes expired lots at the middle date minus 22, and a failed MDX reads as 0 (edge; 2 findings). Supplied data, which the tier uses. The "no lot is expired" case is pinned at the reader.
- low: `web/browser/kpi-tiles.spec.ts:158`'s spans [3, 2, 1] branch no longer runs now that real KPIs are served beside the fixture (gap). `web/src/app/kpi/kpi.spec.ts:118` still pins `gridSpans([T, T, F])`. Epic 4's file.

## Spec Change Log

## Review Triage Log

### 2026-12-04 - Review pass
- verdicts: 42 findings - high 0, medium 9, low 29, false 0, maybe-false 4
- findings:
  - `[medium]` `[patch]` stock-kpis.test.sh checker crash or missing python3 leaves stdout empty and the script prints PASS (blind 1, edge 1, edge 2, gap 1; 4 findings) - confirmed by reading the script; patched: the checker's exit status is read and a non-zero exit fails ("the figure checker did not finish"); mutation: a renamed reference key now ends FAIL.
  - `[maybe-false]` `[defer]` no expired lots: the expired tile throws internal and the expiring tile's with-expired share reads as no value (blind 2, edge 8, edge 9, edge claim on ExpiringStockKpi; 4 findings) - the spec makes both behaviors explicit (no value is internal; the share keeps the no-value rule), and whether the product's KPI read answers no value for a member that has no facts is unmeasured; deferred as medium (unverified) with the probe that settles it.
  - `[low]` `[reject]` the counts line reads "0 of 0 units." when a read is gone (edge 10) - the spec's counts sentence with Whole as the spec words it; the no-value case shows in the figure, and the line is not a number a reader acts on.
  - `[medium]` `[patch]` Unready had no asserting test (gap 6) - patched: `TestUnreadyRemovesOnlyTheDefinitionsThatReadyCreated`; mutation recorded.
  - `[low]` `[reject]` Unready leaves the built cube and the applied declarations (blind 3) - documented in the helper's header as removing only the KPI definitions; nothing reads the cube at step 0.
  - `[low]` `[patch]` Ready recorded a name on any Get error, so a transient error could make Unready remove a definition that was there (edge 5, edge claim on DeclaredKpis, gap other 2; 3 findings) - patched: only a not-found answer records; the new Unready test proves not-found is what the product answers.
  - `[low]` `[reject]` Unready kills its record when a Remove fails (edge 6) and the Catch around $Parameter hides a mistyped parameter (edge 7) - test helper on a throwaway stack; a failed Remove leaves the product's definition for the stack's teardown.
  - `[medium]` `[patch]` the empty as-of assertion in TestExpiryStatusBoundaries could not see a wrong source (gap 3) - patched: it asserts the recorded date's own day is Within21 and the day before is Expired; mutation (literal 2026-12-14 on a Friday install) red.
  - `[medium]` `[patch]` `engine '[ "||"` could not fail because of the unary + (gap 2) - patched: each of the four figures is asserted defined.
  - `[medium]` `[patch]` the 20005 retry and its give-up were untested, a Build lock matrix row (gap 4, blind test gaps; 2 findings) - patched: `BuildCubes.Build` takes the builder class and the pause (defaults the product's build and Pause); `Test.BI.LockedBuild` stands in for the lock; `TestABuildLockedByTheProductIsTriedAgain` covers retry, give-up after Tries and a failure that is not the lock; mutation recorded.
  - `[low]` `[reject]` BuildCubes.Run with no loaded declaration ends applied (edge 13) and the exhausted lock status is the bare 20005 text (edge 14) - the cube declaration is a step 1 class that always loads with the command; the install message already names the command.
  - `[low]` `[patch]` the step 1 install path has no automated check (gap 5, intent 1; 2 findings) - the spec bars an install-tier case; patched what is cheap: `TestTheInstallSendsTheBuildCommandWhenStepOneIsOn` asserts the command is an install-time command, and the install log line was read on both stacks.
  - `[low]` `[patch]` ACs without a mutation line (gap 7) - day 21, the retry, Unready, the empty as-of source and the checker crash are now recorded; not demonstrated: calculated-member variant, layers.py cube name, definition terms, idempotence, the Ready calls of KpiFixture and StepOneAreasTest (the tier 2 run on a step 0 stack runs them green; their removal is the spec's step-one.test.sh mutation).
  - `[low]` `[reject]` an unreadable recorded as-of date makes every lot None (blind 4, edge 12) and Recorded() is read per row (edge 11; 3 findings) - Config.AsOf falls back to a valid date, so an unreadable date is not reachable; the 120-row build is 0.1 s (E-32), so a per-row read is not a cost.
  - `[low]` `[reject]` "1 expired units" and "units" always plural in the counts and with-expired sentences (blind 5) - the catalog text is the spec's as written; a count of one expired unit does not occur in the supplied data.
  - `[low]` `[reject]` README prose says "with" where the tile says a middle dot, and the left-out term shows the catalog sentence only (blind 7) - the definition markers compare the catalog key; the added sentence is in the README's own line.
  - `[low]` `[reject]` KpiFixture.Load is heavier because it calls Ready (blind 8) - spec-mandated (task list, F-12).
  - `[low]` `[reject]` kpis_seconds is printed and not asserted (blind 9) - the spec says to print and record it.
  - `[low]` `[reject]` the checker's scratch folder is not removed (edge 3, gap other 1; 2 findings) - Rule 22 keeps scratch files in the scratchpad.
  - `[low]` `[reject]` has_step_one reads the raw steps global (edge 4) - the install records its steps, so the global is set on every real stack.
  - `[low]` `[reject]` test hygiene: a missing reference file (edge 15), a failed Ready in OnBeforeAllTests (edge 16), a literal "0 1" put back by KpiAreaTest (edge 17, the spec says so), the dropped fixture-KPI assertions of the re-pinned test (edge 18 and the edge claim; 2 findings), the quantity-0 lot assumed by one test and content_type not compared (gap smaller points; 2 findings) - none is reachable on the supported stacks or is as the spec words it; 7 findings.

## Design Notes

**Architecture decisions governing this story:**
- AD-1: only `Product` calls product APIs, and `BI` may name `sourceClass`.
- AD-2: declarations by convention, rank 5 cube then rank 6 KPI.
- AD-3: one context, and no clock in the cube.
- AD-4: the share comes from raw values, and quantity 0 is not stock.
- AD-5: own cube, build-time levels, and one build method called only by the change item.
- AD-15: the server writes every sentence and figure.
- AD-21: check (b), and `expected/` as the single source.
- AD-22, AD-23: tiers, stacks, and the step switch.

Conventions rows applied: KPI read path and Shares from raw KPIs (U-54), Expected answers, Catalogs, Clock and context, Declarations, Product adapter, Step switch, Stacks, Test tiers.

**Decided in-stage:**
1. **Cube name.** The subject is `Inventory`: cube `OcuDocketInventory`, class `OcuDocket.BI.Inventory`. Epic 16's shippable stock can reuse it and `OcuStockUnits`.
2. **No new `expected/` file.** Every figure exists in Epic 2's `step-1-engine.json`, so `ExpectedOwner = step-1-engine`. AD-21 says one place.
3. **The U-41 figures are live on the screen.** "Come from `expected/`" is met by the tests and the README markers. A tile that printed the README's 56.7% would be wrong after "Remove expired stock" (AD-4, AD-15, and default 5).
4. **The two raw values are served as text.** "Serves its two raw values" is met by the `setting` line "64,569 of 122,783 units". The contract's `Kpi` has no top-level counts field, and `contract/**` is contended. The raw values are pinned at the reader in `InventoryTest`.
5. **The expired tile's figure text holds both counts.** The value is the units, matching the job notice's "5,091 units → 1,766 units", and `units` is "".
6. **Grid places 1 and 2.** These put both first even beside the test fixture (10-30). 3 is left for Epic 16's shippable stock, and 4 and up for 8.2.
7. **`Task` stays empty.** Story 8.4 sets `Task = 4` and adds the expired tile's two-row `CheckRows`.
8. **`BuildCubes.Run` reports `changed = 0`.** A rebuild reproduces what the data already says. A later recompute command calls `Build` and reports its own `changed`.
9. **The command lives in `OcuDocket.BI`**, because `Flow/**` is contended. AD-2 places a command by subclass query, not by package.
10. **Step 1 switched on at run time needs `DeclaredKpis.Ready`.** The real declarations are loaded but never applied on a step 0 install, so the expired KPI would answer `internal` and fail the whole list (F-12, which keeps A-5 unchanged). One helper, called from `KpiFixture.Load` and the two step-one tests, serves Epics 5 and 7 too.
11. **The README file is `docs/readme/58-warehouse-kpis.md`**, created here because the U-41 AC names README text. Story 8.4 extends it.
12. **DW-121.** No browser or install-tier case is added, so the `install-probes` and `static` timeouts are unchanged. `Ready` adds a cube build (E-32: under 0.1 s) and a few definitions to `--screen`, and that time is recorded.
13. **The expired tile's `Answer` is its own, without `##super`.** The base `Answer` renders `.units`, and the expired catalog has no `.units` entry (the unit words are `.one-unit` and `.many-units`, inside the figure). A dead entry that is blanked afterwards would be text nobody reads, so the tile builds its Kpi directly: id, name, figure, empty `units` and the three terms.
14. **The expiring tile's third term is `.left-out` followed by the `.with-expired` sentence.** The README's `definition` marker for `warehouse.expiring.left-out` compares the catalog's `.left-out` entry alone, and the README states the `.with-expired` sentence beside it in its own paragraph with its two figures behind `expected` markers. The tile's term holds both, so the "Definition" opens the U-41 sentence with live figures.
15. **`install.sh`'s default wait is raised from 1140 s to 1740 s** (its header comment says what changes). `BuildCubes` is the first install-time command, so `ci/tests/install-sh.test.sh` (the wait ceiling, R-20/DW-73) needs 300 + 60 x 2 + 600 x 1 + 600 + 120. `install.sh` is outside the contended list; it is a footprint extension.
16. **Check (b) reads the engine's worked figures from `ocudocket_io.expected:compare_steps`** (the install's own comparison, over the live tables). A figure is in its answer when what the engine worked equals the reference file's, so the values the test compares with the KPIs are the engine's, and the test asserts that no figure differs.
17. **`BuildCubes.Run` finds each cube's logical name with the cube class's generated `%GetCubeName`.** `%DeepSee.Utils.%GetCubeName` takes a logical name, not a class.
18. **An unreadable expiry date is `None`**, like an empty one: a lot whose date cannot be read is neither expiring nor expired.
19. **The run record of `DeclaredKpis` is `^OcuDocketTest("declared")`** (permanent, in the install's own database, names only). `Ready` adds to it and never clears it, so a second `Ready` before `Unready` keeps the first one's names.
20. **Verification used a tree built from a temporary index** (`git add -A` into a scratch `GIT_INDEX_FILE`, then `ci/release-tree.sh --ref <tree>`), because the working tree is uncommitted and `release-tree.sh` takes tracked files of a tree-ish. The scripts under `ci/tier2/` ran with `OCD_TIER_ROOT` set to the worktree (the stack's lane comes from the folder of `ci/stack.sh`).

**Extend, don't copy (Rule 2):**
- The declarations extend `KpiDeclaration`, and the cube declaration extends `CubeDeclaration`.
- `BuildCubes.Build` takes over `KpiFixture.Build`'s retry, and the fixture now delegates to it.
- `DeclaredKpis` is new: no helper applies real declarations at run time.

**Integration (Rules 1 and 2):** the consumer `OcuDocket.Api.Kpi` (`GET /v1/kpis`) reads the new cube through `KpiReaderItem` and produces the two tiles (the "two tiles" AC). The screen's `kpi` area renders them with no edit.

Consumes:
- 4.1: the read path, `KpiDeclaration` and Marks
- 4.2: the tiles
- 2.1/2.10: the engine stock functions and `step-1-engine.json`
- 1.11/1.17: `CubeDeclaration`, `Cubes.Build`, commands and `AfterInstall`

Consumed-by:
- 8.2: the catalog class, `BuildCubes`, and places 4 and up
- 8.3: dashboards over `OcuDocketInventory`
- 8.4: `Task = 4`, `CheckRows`, and the README part
- Epic 16: shippable stock on the same cube and total
- Step 2a recompute commands: `BuildCubes.Build`
- Epics 5 and 7: `DeclaredKpis.Ready`

**Footprint extensions** (outside `src/OcuDocket/BI/**`):
- `src/OcuDocket/Ops/InventoryCube.cls`, `ExpiringStockKpi.cls`, `ExpiredStockKpi.cls`
- `src/OcuDocket/Text/Warehouse.cls`
- `src/OcuDocket/Test/BI/*`
- `src/OcuDocket/Test/Product/KpiFixture.cls`, `Test/Api/KpiAreaTest.cls`, `Test/Api/StepOneAreasTest.cls`
- `ci/tier2/stock-kpis.test.sh`, `ci/tier2/step-one.test.sh`
- `docs/readme/58-warehouse-kpis.md`

None is contended. Epic 5 may also touch `KpiFixture` and `KpiAreaTest` for the same F-12 reason.

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-8` with `export TMPDIR=<session scratchpad>`.
- `D` is a fresh tree from `bash ci/release-tree.sh`.
- Slot C (`ocudocket-slot-c`, namespace `SC`) is only for loading and compiling.
- The runtime tests use throwaway stacks this session starts and takes down. Only one of them is up at a time (OCD_STACK_CAP is machine-wide):
  - `k81`: `up --name k81 --from "$D" --env OCUDOCKET_STEPS=1`
  - `k81m`: the same, plus `--env OCUDOCKET_AS_OF=2026-12-14`
- `U` is the unit-test line: `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")\n' | bash ci/stack.sh session --name <stack> SC`.
- If a step 1 install fails for a reason outside this story, stop with `## Clarification Needed`.

**Commands:**
- (loop) `bash ci/static-checks.sh && python3 -I ci/catalogs.py check && python3 -I ci/layers.py check && python3 -I ci/clock.py check` -- expected: green.
- (loop) `R=$(mktemp -d "$TMPDIR/rd.XXXXXX") && cp -R docs expected python release src ci "$R"/ && printf '0\n1\n' > "$R/release/steps" && python3 -I ci/readme.py check "$R"` -- expected: exit 0, with a PASS for every `58-warehouse-kpis.md` marker and no SKIP among them.
- (loop) `bash ci/stack.sh up --name k81 --from "$D" --env OCUDOCKET_STEPS=1 > "$TMPDIR/k81.log" 2>&1; echo rc=$?` -- expected: rc=0, and the log shows `STEP install-commands sent OcuDocket.BI.BuildCubes applied`.
- (loop) One call per class on `k81`, using `U`, for `OcuDocket.Test.BI.InventoryTest`, `OcuDocket.Test.Api.KpiAreaTest`, `OcuDocket.Test.Product.KpisTest` and `OcuDocket.Test.Api.StepOneAreasTest` -- expected: all pass, with a count equal to the class's `Test` methods.
- (loop) `eval "$(bash ci/stack.sh info --name k81 | grep -E '^url=')"; OCD_TIER_STACK=k81 OCD_TIER_URL="$url" OCD_TIER_ROOT="$D" bash ci/tier2/stock-kpis.test.sh`, then the same for `kpis.test.sh` and `step-one.test.sh`, one call each -- expected: `stock_kpis_fails=0` with `kpis_seconds=` printed (record it below), `kpis_fails=0` and `step_one_fails=0`.
- (loop) `bash ci/stack.sh down --name k81` -- expected: gone.
- (loop) `bash ci/stack.sh up --name k81m --from "$D" --env OCUDOCKET_STEPS=1 --env OCUDOCKET_AS_OF=2026-12-14 > "$TMPDIR/k81m.log" 2>&1; echo rc=$?`, then `stock-kpis.test.sh` against `k81m`, then `down --name k81m` -- expected: rc=0, `stock_kpis_fails=0` against the 2026-12-14 file, and the stack is gone.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0 on a step 0 install (the `Ready` path), with the class count including `Test.BI.InventoryTest` and the script count including `stock-kpis.test.sh`. If the harness moves it to the background, wait for its notification.
- (once) `bash ci/install-tier.sh --screen > "$TMPDIR/it-screen.log" 2>&1; echo rc=$?`, then the same for `--changes` -- expected: rc=0 each. Record the `--screen` duration (DW-121).
- (once) `bash ci/tests/python-unit.test.sh`, then the `ci/tests/*.test.sh` files in two halves, one call each -- expected: green.

**Shared surfaces:**
- The `GET /v1/kpis` list: two real tiles at places 1 and 2. Asserted by `KpiAreaTest`, `StepOneAreasTest`, `kpis.test.sh`, `step-one.test.sh` and `web/browser/kpi-tiles.spec.ts` (spans).
- The declaration roster, `Declaration.Ordered`: ranks 5 and 6 of step 1, asserted by `StepOneDeclarationsTest`.
- The install-time command list, `AfterInstall.InstallCommands`: step 1 only, so a step 0 install still says `none declared`.
- The catalog roster, `Subclasses.ByPrefix` and `ci/catalogs.py`.
- The product's KPI definitions, through `DeclaredKpis.Ready`/`Unready`.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; the implement stage applies each one, observes red, puts it back, and records the result here):**
- `ExpiryStatus` with `<` changed to `<=` → `InventoryTest` boundary test and check (b) red.
- `buildRestriction` removed → the fact-count test red.
- `ExpiryStatus` reading `$Horolog` → `ci/clock.py` red.
- The source expression replaced by a query-time calculated member → the build-time test red.
- The share computed from the product's percentage, or the total KPI swapped → `stock-kpis.test.sh` red on 52.6%.
- `.with-expired` dropped from `leftOut` → `stock-kpis.test.sh` red.
- A README figure changed to 56.8 → `readme.py` red.
- `KpiAreaTest` re-pin: `Gather`'s empty-quit removed → the no-KPI test red even with real declarations.
- `Ready` call removed from `step-one.test.sh` → red on a step 0 stack.
- `GridPlace` 2 changed to 50 → `stock-kpis.test.sh` order red.
- The Monday file's expired units edited in a scratch copy → the `k81m` run red.

**Results (implement stage, 2026-12-04; stacks `k81`, `k81m` and the `tier2` stack, each taken down):**
- `STEP install-commands sent OcuDocket.BI.BuildCubes applied` is in the install log of both stacks (`k81` and `k81m`).
- `InventoryTest`: 7 of 7 `Test` methods pass on a step 1 install at as-of 2026-12-11 (`k81`) and the first 6 on `k81m` (as-of 2026-12-14, before the zero-total test was added). `KpiAreaTest` 18 of 18, `KpisTest` 11 of 11 and `StepOneAreasTest` 6 of 6 pass on `k81`.
- `stock-kpis.test.sh`: `stock_kpis_fails=0` on `k81` and on `k81m` (against the 2026-12-14 file); `kpis.test.sh` `kpis_fails=0` and `step-one.test.sh` `step_one_fails=0` on `k81`.
- **A-8/F-10, `GET /ocudocket/api/v1/kpis` time with the real KPIs:** `kpis_seconds=0.040537` on `k81` (step 1 install, two real KPIs), `0.103767` on `k81m`, `0.037945` on the step 0 `tier2` stack after `Ready`. The first call after a reload took 0.2 s at most in the mutation runs. One call is far under the 20 s the other scripts allow.
- `ci/tier.sh 2 --from <tree>` (the last run, after the final patch): rc=0, `tier 2: 42 classes, 347 methods, 4 scripts`, 139 s, on a step 0 install (the `Ready` path), with `Test.BI.InventoryTest` among the classes and `stock-kpis.test.sh` among the scripts (`stock_kpis_fails=0`, `kpis_seconds=0.039045`).
- **DW-121, `ci/install-tier.sh --tree <tree> --screen`:** rc=0, `screen_seconds=184` (the whole call took 3 min 4 s on this machine). `--changes`: rc=0, `changes_seconds=84`. No browser or install-tier case is added, so `.github/workflows/ci.yml` is unchanged.
- `ci/static-checks.sh`, `ci/catalogs.py`, `ci/layers.py`, `ci/clock.py` and `ci/readme.py` (with step 1 on a copy: 6 figures and 6 definitions, 0 skipped) are green. `ci/tests/python-unit.test.sh`: 254 tests pass. Every `ci/tests/*.test.sh` passes (the wait ceiling of `install-sh.test.sh` needed the raise of note 15).

**Review-pass results (stacks `k81` and `k81m`, taken down; tier 2 on its own stack):** `InventoryTest` 10 of 10 on `k81` (2026-12-11) and on `k81m` (2026-12-14); `KpiAreaTest` 18, `KpisTest` 11, `StepOneAreasTest` 6; `kpis.test.sh` `kpis_fails=0`; `step-one.test.sh` `step_one_fails=0`; `stock-kpis.test.sh` `stock_kpis_fails=0` on both stacks with `kpis_seconds=0.038272` (`k81`) and `0.112310` (`k81m`); `ci/tier.sh 2`: rc=0, `42 classes, 350 methods, 4 scripts`, `tier_seconds=122`; `ci/install-tier.sh --screen`: rc=0, `screen_seconds=185`; `--changes`: rc=0, `changes_seconds=84`; `python-unit` 254 tests, every `ci/tests/*.test.sh` green; static checks and `ci/readme.py` on a step 1 copy (6 figures, 6 definitions, 0 skipped) green; every `STEP install-commands sent OcuDocket.BI.BuildCubes applied` line seen on `k81`.

**Mutation lines (Rule 19; each applied in a scratch copy of the tree that the stack ran, observed red, put back, and the copy compared with the working tree):**
- mutation: `ExpiryStatus` with `<` changed to `<=` -- `InventoryTest` red in `TestExpiryStatusBoundaries` (the as-of date and the time of day) and in the build-time test (the Monday values). Check (b) stayed green on 2026-12-11 because no lot expires on that date; the Monday run is the one that sees it.
- mutation: `buildRestriction` removed -- `TestTheFactCountLeavesOutTheLotsOfQuantityZero` red (the fact count and the sum of the four statuses).
- mutation: the recorded as-of date replaced by the literal 2026-12-11 in `ExpiryStatus` -- the build-time test red (after the rebuild, the Monday values).
- mutation: `$Horolog` read in `ExpiryStatus` -- `ci/clock.py` red (`src/OcuDocket/BI/Inventory.cls:31 reads the clock`).
- mutation not applied: the source expression replaced by a query-time calculated member. It is not a cheap change of the cube, and the two halves of the rule are pinned by the build-time test above (values unchanged without a rebuild, and following the date after one).
- mutation: `TotalKpiName` of the expiring KPI set to its own KPI -- `stock-kpis.test.sh` red on 52.6% (100.0%) and on the setting line and the left-out term. A first variant (the total set to the expired KPI) left the share at 52.6% because its redefinition dropped the condition, and went red on the expired figure instead.
- mutation: `.with-expired` dropped from the `leftOut` term -- `stock-kpis.test.sh` red (two findings).
- mutation: README figure 56.7 changed to 56.8 -- `ci/readme.py` red (`states 56.8%, and ... says 56.7`).
- mutation: `Gather`'s empty-quit removed -- `KpiAreaTest.TestWithNoKpiDeclaredBothCallsAnswerEmptyAndSendNothing` red (two assertions), with the real declarations loaded.
- mutation: the `Ready` call in `ci/tier2/step-one.test.sh` replaced by `Set sc = 1` -- `ci/tier.sh 2` red on the step 0 stack (`listKpis answered 500`).
- mutation: the expiring KPI's `GridPlace` 1 changed to 3 -- `stock-kpis.test.sh` red (the first two ids). The spec's version (the expired place 2 changed to 50) stays green, because `stock-kpis.test.sh` runs with no other KPI in the grid, so the order of the two cannot change.
- mutation: the zero-total guard of `ShareOf` removed (scratch copy of `KpiDeclaration`) -- `InventoryTest.TestAZeroTotalGivesTheNoValueShare` red (`a share of a whole of 0`).
- mutation: the Monday file's `stock.expired.units` edited to 7692 in a scratch root -- the `k81m` run of `stock-kpis.test.sh` red (three findings).
- mutation (review pass): `ExpiryStatus` day 21 `<=` changed to `<` on the stack's compiled class -- `InventoryTest.TestExpiryStatusBoundaries` red ("day 21 counts") and the build-time test red; put back, class recompiled, `InventoryTest` all green.
- mutation (review pass): `'[ "20005"` changed to `'[ "20X05"` in `BuildCubes.Build` -- `TestABuildLockedByTheProductIsTriedAgain` red (three assertions); put back.
- mutation (review pass): the empty as-of branch of `ExpiryStatus` set to the literal 2026-12-14 on the 2026-12-11 install -- `TestExpiryStatusBoundaries` red ("its own day is not expired"); put back.
- mutation (review pass): the `Remove` line of `DeclaredKpis.Unready` replaced, with the four definitions removed first so that `Ready` records them -- `TestUnreadyRemovesOnlyTheDefinitionsThatReadyCreated` red (four assertions); put back, then `Unready` run once.
- mutation (review pass): `figures["stock.expiring.21.share-with-expired"]` renamed to a missing key in `stock-kpis.test.sh` -- red ("the figure checker did not finish"); restored from a copy and compared byte for byte.

**QA stage (2026-12-04; stacks `q81` as-of 2026-12-11, `q81m` as-of 2026-12-14 and `q81e` as-of 2026-11-01, each taken down; the tier 2 run on its own stack):**

Files added or changed (QA):
- `src/OcuDocket/Test/BI/InventoryTest.cls` (QA) -- six more `Test` methods (16 in all) and the helpers `CubeCounts`, `SqlCounts`, `Days`, `LotsOn`, `Rebuilt`, `Restore`:
  - `TestTheSameInstallGivesTheSameFiguresOnTwoCalendarDays` (the test clock offset of `Core.Clock` set to 1 and 40 days, a rebuild each, same raw values, same tiles, same envelope as-of date);
  - `TestTheCubeFollowsTheBoundariesOverTheLiveLots` (a lot's own day as the as-of date, then day 21 and day 22, the cube's four counts against a SQL oracle from the dates alone);
  - `TestTheLotOfQuantityZeroIsInNoStatusCountAndNoUnits`;
  - `TestTheTwoTilesStayFirstBesideOtherDeclaredKpis` (grid places 1 and 2 beside `KpiFixture`'s places 10 to 30);
  - `TestTheDefinitionTermsAreTheWarehouseCatalogEntries` (the three terms of both tiles from `OcuDocket.Text.Warehouse`, and the U-41 words);
  - `TestWithNoExpiredLotsAndWithNoLotsExpiringBothTilesStillAnswer` (DW-164).
- `ci/tier2/stock-kpis.test.sh` (QA) -- the expiring tile's line and its left-out term must say "not in this figure" and "shown separately" (U-41).
- `ci/tests/warehouse-readme.test.sh` (QA) -- NEW tier 1 test of `docs/readme/58-warehouse-kpis.md` with step 1 on in a copy: 6 figures and 6 terms compared with none skipped, each marker present, the U-41 sentences and 56.7%, no fenced block, never "every KPI", and five mutants that each fail `ci/readme.py`.

Results: `InventoryTest` 16 of 16 on `q81` and on `q81m`; `KpiAreaTest` 18 of 18; `stock-kpis.test.sh` `stock_kpis_fails=0` on both, `kpis_seconds=0.038786` (`q81`); `ci/tier.sh 2` rc=0 on a step 0 install, `42 classes, 356 methods, 4 scripts`, `tier_seconds=140`; `ci/tests/warehouse-readme.test.sh` `warehouse_readme_fails=0`; `ci/static-checks.sh`, `catalogs.py`, `layers.py`, `clock.py` green.

DW-164 measured (not reproduced): with the as-of date before every expiry date (earliest 2026-11-01 against 2026-11-21), on a fresh step 1 install (`OCUDOCKET_AS_OF=2026-11-01`) and by a rebuild at that date, the reader answers 0 (not no value) for `OcuExpiredUnits` and `OcuExpiredLots`; `GET /v1/kpis` answers 200 with "0 lots · 0 units" and 0.2% (230 of 122,783 units). With the as-of date after every expiry date (2029-01-01): 200, "119 lots · 122,783 units", 0.0% and "the share is 100.0%". Pinned by `TestWithNoExpiredLotsAndWithNoLotsExpiringBothTilesStillAnswer`.

Mutation lines (QA; each loaded into a stack's compiled class from a scratch copy, observed red, the working-tree class loaded back, the cube rebuilt, `git status --short` unchanged):
- mutation: `ExpiryStatus` reading the date from `Core.Clock.Now()` instead of the recorded as-of date -> `TestTheSameInstallGivesTheSameFiguresOnTwoCalendarDays` red (four assertions: raw values and tiles at 1 and 40 days on).
- mutation: day 21 `<=` changed to `<` in `ExpiryStatus` -> `TestTheCubeFollowsTheBoundariesOverTheLiveLots` red (the three as-of dates).
- mutation: expired `<` changed to `<=` (the as-of date counts as expired) -> `TestTheCubeFollowsTheBoundariesOverTheLiveLots` red (the three as-of dates).
- mutation: `buildRestriction` removed from the cube -> `TestTheLotOfQuantityZeroIsInNoStatusCountAndNoUnits` red ("the cube's counts are those of the lots of quantity above 0").
- mutation: `GridPlace` 2 changed to 50 on `ExpiredStockKpi` -> `TestTheTwoTilesStayFirstBesideOtherDeclaredKpis` red (order and places).
- mutation: `.left-out` dropped from the expiring term of what is left out -> `TestTheDefinitionTermsAreTheWarehouseCatalogEntries` red (the other tests' `[ withExpired` stayed green).
- mutation: `ExpiredStockKpi.Figure` throwing `internal` for a value of 0 -> `TestWithNoExpiredLotsAndWithNoLotsExpiringBothTilesStillAnswer` red (coded error internal).
- mutation: the catalog's "shown separately" changed to "shown elsewhere" -> `stock-kpis.test.sh` red (two findings, the line and the left-out term; before the QA check it stayed green).
- mutation: the README sentence "Expired stock is not in this share" changed to "is in this share" -> `ci/tests/warehouse-readme.test.sh` red (git checkout put the file back).

**Code review stage (2026-12-04; throwaway stack `cr81` from the working tree with `OCUDOCKET_STEPS=1`, as-of 2026-12-11, taken down; tier 2 on its own stack):**

Results after the review patches:
- `STEP install-commands sent OcuDocket.BI.BuildCubes applied` is in `cr81`'s install log.
- On `cr81`: `InventoryTest` 16 of 16 (131 assertions, 0 failed), `KpiAreaTest` 18 of 18 and `StepOneAreasTest` 6 of 6. `stock-kpis.test.sh` gives `stock_kpis_fails=0` (now also checking the content type), with `kpis_seconds=0.050252`.
- `ci/tier.sh 2` on a step 0 install (the `Ready` path): rc=0, `42 classes, 356 methods, 4 scripts`, `tier_seconds=134`, `kpis_seconds=0.039930`.
- `ci/tests/warehouse-readme.test.sh`: `warehouse_readme_fails=0`, also on a copy that holds `OCD-epic6:docs/readme/52-lots.md` beside this part (`ci/readme.py` there reports 13 figures for the whole folder).
- `ci/static-checks.sh`, `ci/catalogs.py`, `ci/layers.py` and `ci/clock.py` are green. The three changed classes compile on slot C.
- These `ci/tests/*.test.sh` files pass (every one that reads `docs/readme/`, the catalogs or `src/OcuDocket/Text/`): catalogs, addendum, contract-step-one, readme, release-tree, signature, steps, stack-sh, static-checks and warehouse-readme.
- The usual expiring line is unchanged: "64,569 of 122,783 units. Expired stock is not in this figure and is shown separately. With the 5,091 expired units counted too, the share is 56.7%."

Mutation lines (code review). Each mutation was a scratch copy loaded into `cr81`'s compiled class (`docker cp`, then `$System.OBJ.Load`) and observed red. The working-tree class was then loaded back, and the definitions were re-applied (`Declaration.Run(5, 6)`) and the cube rebuilt where the mutation had touched them. The control runs above came after all of them, and `git status --short` was unchanged.
- mutation: `.with-expired-none` selection removed from `ExpiringStockKpi.Answer` -> `TestAZeroTotalGivesTheNoValueShare` red ("and the line ends with the no-value sentence, once").
- mutation: `{expired}` written as `Number(expired)` plus the plural word -> `TestAZeroTotalGivesTheNoValueShare` red ("one expired unit is written with the singular word", "and not with the plural").
- mutation: the with-expired share's gone flag reduced to `totalGone` -> `TestAZeroTotalGivesTheNoValueShare` red ("with no value for the expiring units, ...").
- mutation (two tiles, "of stock on hand"): the expiring tile's `units` set to "" -> `TestTheTwoTilesAreFirstInTheList` red ("the share reads with the catalog's unit words").
- mutation (two tiles, the names): the expired tile's name rendered from `.counted` -> `TestTheTwoTilesAreFirstInTheList` red ("their names are the catalog's").
- mutation: `DeclaredKpis.Ready` records every name, not only not-found -> `TestUnreadyRemovesOnlyTheDefinitionsThatReadyCreated` red (three assertions: the definitions that were there before are gone).
- mutation (check (b)): the cube's `Units` measure aggregated with MAX instead of SUM -> `TestRawValuesAndTilesEqualTheEnginesFiguresOverTheLiveTables` red ("the raw KPI values equal the engine's expiring units, all units, expired units and expired lots"), with the file-based tests.
- mutation (build-time levels, unchanged without a rebuild): `Product.KpiGate.Read` builds the inventory cube before each read -> `TestLevelsAreWorkedAtBuildTimeFromTheRecordedAsOfDate` red ("a change of the as-of date leaves the values as they were"), and nothing else.
- mutation (no shipped cube): `ExpiredStockKpi.CubeName` set to the shipped `ProductInventoryCube` -> `DeclaredKpis.Ready` refused ("declares the cube ProductInventoryCube, which is not a cube of OcuDocket.BI") and `InventoryTest` failed in `OnBeforeAllTests`.
- mutation (F-12, `KpiFixture.Load`): its `Ready` line removed, with the four definitions removed first as on a step 0 install -> `KpiAreaTest` red (`/v1/kpis answers 200: 500 Internal Server Error`, three assertions).
- mutation (F-12, `StepOneAreasTest`): its `Ready` line removed, with the definitions absent -> `TestADispatchThroughTheRouterAnswersNotBuiltOrTheKpiEnvelope` red (`/v1/kpis: the status is 200: 500`, three assertions).
- Monday AC, "a second full build gives identical tiles, so nothing reads the calendar": pinned by `TestTheSameInstallGivesTheSameFiguresOnTwoCalendarDays`. The QA mutation above (`ExpiryStatus` reading `Core.Clock.Now()`) turned it red. Two rebuilds at one date are compared by `TestLevelsAreWorkedAtBuildTimeFromTheRecordedAsOfDate`.
- `warehouse-readme.test.sh`'s figure mutants now change the last digit of the number behind a marker (52.6 to 52.7, 56.7 to 56.8, 5,091 to 5,092). Each still fails `ci/readme.py` naming the part (the test's own PASS lines).
- Not pinned: the 2 s pause between lock retries (DW-168).

## Auto Run Result

Status: done
Blocking condition: none

Summary: the cube `OcuDocketInventory` (`OcuDocket.BI.Inventory`, expiry level worked at build time from the recorded as-of date), the install-time command `OcuDocket.BI.BuildCubes` (the one caller of the build, with a five-try retry on error 20005), the cube declaration, two KPI declarations (`OcuExpiringUnits` over `OcuStockUnits`, and `OcuExpiredUnits` with `OcuExpiredLots`), the `OcuDocket.Text.Warehouse` catalog, the test helper `DeclaredKpis.Ready/Unready` (F-12), the re-pinned Epic 4 tests and the README part. `GET /v1/kpis` serves 52.6% and "8 lots - 5,091 units" on the default date, and 53.3% and "10 lots - 7,691 units" on a Monday install.

Files changed:
- `src/OcuDocket/BI/Inventory.cls`, `src/OcuDocket/BI/BuildCubes.cls`: the cube and the build command.
- `src/OcuDocket/Ops/InventoryCube.cls`, `ExpiringStockKpi.cls`, `ExpiredStockKpi.cls`: the declarations.
- `src/OcuDocket/Text/Warehouse.cls`: the catalog.
- `src/OcuDocket/Test/BI/InventoryTest.cls`, `DeclaredKpis.cls`, `LockedBuild.cls`: the tier 2 class (10 tests), the Ready/Unready helper and the lock stand-in.
- `src/OcuDocket/Test/Api/KpiAreaTest.cls`, `StepOneAreasTest.cls`, `src/OcuDocket/Test/Product/KpiFixture.cls`, `ci/tier2/step-one.test.sh`: the F-12 updates.
- `ci/tier2/stock-kpis.test.sh`: the HTTP test, with `kpis_seconds`.
- `docs/readme/58-warehouse-kpis.md`: the README part.
- `install.sh`: the default install wait raised from 1140 s to 1740 s, because the first install-time command adds to the ceiling that `ci/tests/install-sh.test.sh` checks (a footprint extension, not contended).

Review: 42 findings from four layers. Patched: the checker crash that read as PASS, the unfalsifiable engine assertion, the weak empty as-of assertion, the untested lock retry (a builder and pause seam on `BuildCubes.Build`), the untested `Unready`, the Get-error recording in `Ready`, a unit assertion that step 1 sends the command, and the missing mutation lines (patched 8 entries: 5 medium, 3 low). Deferred: one (the zero-expired case, medium, unverified). Rejected, each with its reason in the triage log: 20 low findings (theoretical, spec-worded text, spec-mandated, or not reachable on the supported stacks).

Follow-up review recommended: true. Five medium entries were patched, and the two new pieces of code (the `LockedBuild` stand-in and the builder seam of `BuildCubes.Build`) have had one pass. The unverified risk is the zero-expired case in `deferred`.

Verification: see the results under Verification (all loop and once commands green; `kpis_seconds` 0.038272 on a step 1 install and 0.112310 on a Monday install; `screen_seconds=185`, `changes_seconds=84`).

Residual risks: the zero-expired case above; a total of 0 reads "the share is No share: the total is 0.." and one expired unit reads "1 expired units" (the spec's catalog text as written); the install path is covered by the install log line and one unit assertion, not by an install-tier case (barred by the spec).

Owner-visible notes: "Serves its two raw values" is met by the tile's `setting` line and the raw values pinned at the reader in `InventoryTest` (lead ruling); `contract/**` is not edited.
