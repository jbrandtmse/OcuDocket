# Epic 27 Context: The storm warning's soft goods figure

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Build step `soft-goods` makes the storm warning also state the shippable stock of soft goods on the as-of date, in units and dollars by category, so Sam knows how much stock a humid period puts at risk. It also brings the "Soft goods categories" setting (default Cookies and Candy). The step is purely additive: one engine function, its settings declaration, catalog entries, expected answers, README part and tests. It plugs into the hook and renderers that steps 1 and 2a already ship, and changes nothing else about the warning. Among the planned lanes it survives a cut fourth, after the health view, the second dataset and step 3. Feature freeze is Thursday, December 17, 2026, 8 PM Pacific.

## Stories

- Story 27.1: Work the shippable stock of soft goods by category
- Story 27.2: Show the soft goods figure in the storm warning and task check 3

## Requirements & Constraints

- **Figure:** the shippable stock of each soft goods category on the as-of date (units and dollars) and their total. It claims nothing more: no place in the warehouse and no cost of an option. The data has no zones, sensitivity flag or indoor humidity. Categories come from `SC_Data.Product` category (`productCategory`).
- **Reference figures (supplied dataset, Cookies and Candy):** December 11: Cookies 12,783 units, $67,451.00; Candy 4,040 units, $23,995.00; together 16,823 units, $91,446.00. December 14: Cookies 12,690 units, $67,032.50; Candy 2,480 units, $14,635.00; together 15,170 units, $81,667.50. These live only in this step's `expected/` files. Tests, the README check and task check 3 read them, and nothing else states them.
- **Same answer everywhere:** identical on every machine and day for the same dataset, as-of date and settings.
- **Setting:** `OcuSetting` "Soft goods categories" = Cookies and Candy. It is set at install, cannot be changed on the screen, and a repeated install leaves its record alone. With the step off it is not declared and no record is created. Only this epic declares it. The function reads the categories from the context's settings, so changing them at install changes the figure.
- **Step off:** the module is not loaded, the hook finds nothing, no soft goods block, no `soft-goods` feature, no fourth task-check row, no Settings row, and no empty space anywhere.
- **Sentences (server-rendered, from this epic's catalog):** "16,823 units of Cookies and Candy worth $91,446.00 are exposed." and "Cookies: 12,783 units, $67,451.00. Candy: 4,040 units, $23,995.00."
- **README part** under `docs/readme/`: what the figure shows, that it names no place and costs no option, with the `expected/` figures. The README check must pass. Use US spelling, name no other contest entry, make no BI-bonus claim, and paste no InterSystems source.

## Technical Decisions

- **One owner per quantity (AD-4):** the new module `python/ocudocket/engine/<name>.py` declares `STEP = "soft-goods"` and exposes `soft_goods(tables, context)`. It takes lots, prices and the can-ship rule from `engine/stock.py` (`inventory_lots`, `unit_prices`, `shippable_stock`/`can_ship`) and never re-implements them. Engine modules are pure (no clock, file or env), use Decimal money, and return plain data, never prose.
- **Existing hook:** `storm_warning.soft_goods(tables, context, steps)` already imports the one engine module whose STEP literal is `soft-goods` (read from source), and only when that step is on. It answers None for none or for two such modules. `detect` never adds the block. Do not edit `storm_warning.py`.
- **Server seam:** `OcuDocket.Flow.SoftGoods` (abstract, `Parameter Step`, `ClassMethod Block(objectName, row, context)`) is the seam. `Flow.Shape.SoftGoodsOf` asks the one loaded subclass and raises an error when two are loaded. Add one NEW subclass with `Step = "soft-goods"` that calls the Python hook and answers the contract's `SoftGoods` object (`sentence`, `units`, `value`, `groups[{name, units, value}]`, with additionalProperties false), or `""` when there is none. If `Block` throws, the whole warning fails. Do not edit `Shape.cls`, which is held by Epic 17 and is shared code.
- **DW-246 (routed to 27.1):** the hook and the seam disagree. (1) The chain: 27.1 picks one, with the subclass calling the hook. (2) Two providers: Shape raises an error, while the hook answers None. 27.1 aligns these. (3) The feature record: `Rules.Bridge.RecordFeatures` records `soft-goods` only for a scanned plug-in (kinds, jobs or warnings) that names the step, and an engine module is never one. So the status call would not list `soft-goods` without a fix.
- **Expected files (open seam, check before you plan):** task check 3 (`Api.Humidity.ExpectedSoftGoods`) reads `expected/<dataset>/<as-of>/soft-goods.json` figures `soft-goods.units` and `soft-goods.value`. The reference harness (`ocudocket_io/expected.py`) compares only owners that are listed plug-in ids or `step-<n>-engine`. It works out engine figures only for the modules in its fixed `ENGINES` tuple. A file named `soft-goods.json` is therefore not compared, and a `step-soft-goods-engine.json` would report "worked None". `expected.py` is held by Epic 22, so any edit to it stops with `## Clarification Needed`. `FigureGateTest` pins the date's expected-file list as one string on one line, held by Epics 22 and 28. Adding a name there changes an existing line, so escalate it unless the lead's prompt grants it. Run FigureGateTest and the expected-file checks before you commit (F-15).
- **Settings declaration:** add a NEW `OcuDocket.Ops.*Setting` extending `OcuDocket.Ops.SettingDeclaration` with `Step = "soft-goods"`, `Key = "soft-goods-categories"` (the contract's settings id), `Place = 2` (others: minimum days 1, humidity 3 to 5, large amount 6), a `Default` and a `Shown`. Add `CatalogKeys` naming the stem in this epic's own catalog: `Text/Settings.cls` is a step 2a file and must not be edited. Prove the install behavior with a NEW test (the `ci/install-tier/*` scripts are held by Epic 17). A setting line in `Ops/Installer.cls` is allowed only as a purely additive entry, reported as a footprint extension.
- **Catalog:** add a NEW class extending `OcuDocket.Text.Catalog` with its own `Prefix` and `Step = "soft-goods"` (a catalog with no step is off). It holds the block sentence, the setting's name and affects line ("The soft goods a storm warning counts"), and the value words. Reuse step 1/2a keys that already exist: `strip.soft-goods.group` ("{name}: {units}, {value}.") and `humidity.task.soft-goods` ("{groups} exposed").
- **Other rules:** use constant SQL with `?` parameters (U-130). Use TOP n, never ORDER BY with LIMIT on a grouped query. Instants come only from `Core.Clock.Now()`. Use the `server: "ocudocket-slot-a"` slot only. Tier 2 and 3 tests run on one `ci/stack.sh` throwaway stack, torn down after.

## UX & Interaction Patterns

- **`warning-row` (Epic 11, already renders the block):** in order, "Starts", the two soft goods sentences, then the muted source field. Beside them is the assumption note "The forecast is for outdoor air. The data has no reading from inside the warehouse." There is no button and no chevron. The live and recorded rows are otherwise unchanged (UJ-2).
- **Task check 3 (Epic 7):** a fourth row, "Cookies and Candy exposed", marked "Matches the README" against `soft-goods.json`.
- **Settings view:** a "Soft goods categories" row reading "Cookies and Candy", with its affects line and "Set at install", and no control. It is absent when the step is off.
- **Later steps only add:** a later step never changes the wording or layout of what has shipped. Story 27.2 edits no step 1 or step 2a file and adds no `web/` source. Ruling U-185 allows ONE new test-only spec under `web/browser/` for the Chromium check, and no existing `web/` file may be edited.

## Cross-Story Dependencies

- 27.2 needs 27.1 merged (engine function, setting, expected files).
- The AC assumes step 2a (Epics 12 to 17) is merged. Epic 17 is still running beside this epic (dispatch "deps-17-relaxed"). Read Epic 17's and Epic 22's held files but never edit them, and use the additive-registry ruling only as `common.md` states it.
- The status call's `soft-goods` feature, the MCP storm warning tool (Epic 29) and the strip all read the same block through Shape, so there is no separate server for it.
