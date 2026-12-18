---
title: 'Story 2.2: Work on-time share, longest delivery on record and the 48-hour look-ahead, and prove both readers agree'
type: 'feature'
created: '2026-12-03'
status: 'done'
baseline_revision: '895eac7aa5ff16b137370e55a7abb3d1f2533db8'
baseline_commit: '895eac7aa5ff16b137370e55a7abb3d1f2533db8'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized, multiple-goals]
deferred:
  - summary: >-
      The figure gate's owners (Figures.CheckFigures with expected:owners and Config.StepList) are pinned only by a source-text check in InstallerTest, never run with step 1 on and only an engine file.
    evidence: |-
      The --ipm loaded case also holds the zz-figures file, so the gate finds files whatever the steps argument is. A held instance with step 1 on and only a step-1-engine file is not exercised. The shipped release/steps has step 1 off, so no path reaches it today.
    location: >-
      src/OcuDocket/Ops/Figures.cls (CheckFigures), src/OcuDocket/Test/Ops/InstallerTest.cls
    severity: medium
---

<intent-contract>

## Intent

**Problem:** Step 1's supplier and weather quantities (on-time share, longest delivery on record, shipments on the way and overdue, the humid period) have no engine function, and the tables reader returns the instance's column names (`uid`, `actualShipDate`, `quantityShipped`), so the rules core cannot run over the instance's tables and nothing proves the two readers agree (AD-21). Two routed items ride along: the install does not compare the `step-1-engine` files (DW-94), and `ci/readme.py` knows only plug-in owners (DW-101).

**Approach:** Add the delivery and weather functions to `python/ocudocket/engine/` and extend 2.1's `figures.py` and `step-1-engine` expected files with the measured delivery figures. Give the tables reader a column map so the columns the engine reads come back under the CSV headers, and prove the agreement on a tier 2 stack. Then have the install compare the engine owner of each step that is on, and teach `ci/readme.py` the same owners.

## Boundaries & Constraints

**Always:** Every expected figure lives only in `expected/supplied/<as-of>/step-1-engine.json`, measured from the supplied dataset by the engine; no test, catalog entry or source file states one (2.1's tier 1 scan enforces it). The engine imports the standard library and `ocudocket.engine` only, reads no clock, file, network, environment value or setting, keeps units and money as `Decimal`, refuses a float input, and returns plain data (AD-1, AD-15). One function per quantity (AD-4): the on-time share, the longest delivery, the shipments on the way, the overdue rule and the humid periods are each one function; prices come from `stock.unit_prices`, shares from `stock.share`. On-time share counts delivered shipments only, by the delivery date against the requested delivery date; it never reads the committed date or the ETA. The humid-period function takes "now" as an argument and never reads the clock (AD-3). Instance checks run on throwaway stacks (`ci/stack.sh`, `ci/tier.sh`, `ci/install-tier.sh`) that the stage starts and takes down, never on slot A.

**Never:** Touch `demo/**` or the Epic 18 worktree. Edit `prd.md`, the PRD addendum, `epics.md`, `release/steps` or `ci/seams.txt` (the engine seams are DW-99, Story 2.4). Change the signatures of `expected.read`, `expected.compare` or `expected.same`. Work a figure in ObjectScript. Give the humid-period function a default for the threshold, shortest period or look-ahead (Story 2.3 declares those settings). Decide the storm warning's rule for a period already under way (Story 7.1). Add a third-party dependency.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Reference figures, both dates | CSV reader over the host cache; as-of 2026-12-11 and 2026-12-14 | Every name of each date's `step-1-engine.json` (2.1's and the new `on-time.*`, `delivery.*`, `shipments.*`) equals `figures.worked` | A difference names `step-1-engine/<name>` and the file |
| On-time rule | Synthetic shipments of one supplier: delivered early; on the requested date; a day late; on the requested date but after its committed date and its ETA; plus one on the way | Delivered 4, on time 3 (the committed date and ETA change nothing; the shipment on the way is not counted); share 75.0, half up to one place | A delivered shipment with no requested date raises `ValueError` naming it |
| Supplier with nothing delivered | A supplier row with no delivered shipment | `delivered` 0, `onTime` 0, `share` None; `figures()` leaves its share name out | None |
| Overdue boundary | Longest delivery L; shipments on the way for L and L - 1 days at the as-of date | The first is overdue, the second is not | No delivered shipment: longest is None and nothing is overdue |
| Humid period, exactly 12 h | 12 consecutive hours at 90, threshold 90, shortest 12, look-ahead 48, starting 6 h after now | One period: `start` (UTC `Z`), `hours` 12, `highest`, `underWay` false | None |
| Too short / too dry | 11 hours at 95; or 12 hours with one at 89 | No period | None |
| Look-ahead edge | A 12-hour run starting exactly now + 48 h; another starting now + 49 h | The first is returned, the second is not | None |
| Two runs | Two 12-hour runs split by a dry hour | Two periods, in start order | None |
| Under way | A run that started 3 h before now and lasts past now | One period with its whole start and length, `underWay` true | A run that ended at or before now is not returned |
| Bad readings | A gap in the hours; a repeated hour; a float humidity; an hour not on the hour | A gap ends a run | Repeated hour, float or off-hour time raises `ValueError` |
| Both readers agree (tier 2) | A `ci/stack.sh` stack with the supplied dataset installed | `agreement.differences` over the instance's CSV files and its tables: every mapped cell equal by key, every figure of every `step-1-engine` date equal; at least two dates compared | A difference names the table, column and key, or the date and figure |
| Install with step 1 on (DW-94) | `--ipm loaded` with `1` added to the tree copy's `release/steps` | Success; one `CHECK step-1-engine/<name> is <value>, as expected/supplied/2026-12-11/step-1-engine.json says` line per figure of that file, in file order, before the three `zz-figures` lines; the repeat shows them again | A changed value stops naming `step-1-engine/<name>` (mutation) |
| Install with step 1 off | The shipped tree (`release/steps` holds `0`) | No `step-1-engine` file is read; `--ipm unchecked` and `nobom` behave as today | None |
| README owners (DW-101) | A marker naming `step-1-engine/...` with step 1 off; on; an unmarked step 1 figure with step 1 on | Off: SKIP. On: checked against the file. Unmarked figure: FAIL naming part and line | An owner that is neither a plug-in nor `step-<n>-engine` still fails |

</intent-contract>

## Code Map

- `python/ocudocket/engine/stock.py` -- `unit_prices` L58-L74 (one price per part, AR-32), `share` L124-L128 (half up, one place), `inventory_lots` L36-L55 (reads `id`, `ProductId`, `Quantity`, `ExpirationDate`; already treats a missing expiry as empty). Reuse; do not change behavior.
- `python/ocudocket/engine/figures.py` -- `OWNER`, `figures(tables, context)` L36-L55, `_count`, `_money`, `_put`. Extend in place (Rule 2).
- `python/tests/test_reference_figures.py` -- `worked_figures` L27-L49 works the `next-expiring.*` cases from the file's inputs; this logic moves into the engine (`figures.worked`) so the install and the harness share it. `difference` L52-L63, `stated_figures` L76-L107 (stays; it now also watches the new figures).
- `python/ocudocket_io/tables.py` -- `read(manifest, query=None)` does `SELECT *` per table; `_iris_query` turns values to text. Measured on a stack (2026-12-03): numbers arrive as floats (`230.0`), a NULL text column as `''`, and row order differs from the CSV files in 9 of 17 tables (PurchaseOrder, PurchaseOrderLine and every order or shipment table). Not a pinned seam.
- `python/ocudocket_io/csv_files.py` -- the reference reader (CSV headers as keys, every value text). Unchanged.
- `python/ocudocket_io/expected.py` -- `read` L72-L87 (owner checked by `plugins.PLUGIN_ID`, so `step-1-engine` reads), `check` L112-L124, `compare` L127-L137. `read`, `compare`, `same` are pinned (`ci/seams.txt` L125-L127). `ocudocket_io.expected` errors keep their plain text through the bridge (`Bridge.Invoke` L138).
- `python/tests/test_readers.py` -- `test_the_same_structure_as_the_csv_reader` L87-L100 (fake query); `python/tests/test_expected.py` -- `fake_query` L29, `ExpectedFolder` L38-L65 and `CompareTest` L194+ are the patterns for the new tests.
- `src/OcuDocket/Ops/Figures.cls` -- `CheckFigures(held)` L39-L56, private `Owners(list)` L58-L67, `CompareFigures()` L76-L98 (one `Bridge.Call` of `ocudocket_io.expected:compare`), `NoFiguresDetail` L17.
- `src/OcuDocket/Rules/Bridge.cls` -- `Plugins` L41-L50 builds the steps array from `Config.Steps()` (L44-L48).
- `src/OcuDocket/Core/Config.cls` -- `Steps()` L122-L127 (space separated; `OCUDOCKET_STEPS` and the copied `release/steps` feed it), `PackageFolder()` L116.
- `src/OcuDocket/Product/Dataset.cls` -- `Folder(id)` L43, `FilesFolder(id)` L56: on an installed stack the CSV files are at `/durable/iris/mgr/ocudocket/fetched/supplied/load/` (checked 2026-12-03).
- `src/OcuDocket/Test/Ops/InstallerTest.cls` -- `TestTheFigureStepsStopWhatTheyShould` L173-L188 pins `CompareFigures` by source text (`Context).Load(`, `Defaults()`, `expected:compare`); pure, runs on slot A.
- `src/OcuDocket/Test/Rules/BridgeTest.cls` -- the shape of a tier 2 class that calls the Python packages (stack only, never the slot).
- `ci/tier.sh` -- tier 2 = every `OcuDocket.Test.*Test` class outside `Tier3`, each in its own session; L172-L186 show the per-class session lines to reuse for a one-class run.
- `ci/install-tier/ipm.sh` -- `case_loaded` L351-L413 (probe `write_figures_probe` L354, the 17-line and `tail -n 3` zz checks, the DW-61 repeat). `ci/install-tier/lib.sh` `write_figures_probe` L761-L809.
- `ci/readme.py` -- `load` L110-L136 (`self.owners` L129, `self.loaded` L130 from `plugins.scan` only), `marker_owner` L174-L183, `loaded_figures` L153-L172, docstring L13-L17. `ci/tests/readme.test.sh` -- mutants on a temp root (header L1-L15).
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md` L553 (Conventions "Expected answers", under 2.1's 500-character cap pinned by `ci/tests/addendum.test.sh`); `addendum.md` E-100 L197 (says the readers agree on order: wrong for 9 tables), E-124 L242 (its last two sentences say the engine files are not yet read), last row E-128 L246.

Measured column map (instance column -> CSV header, every row equal by key, on a stack 2026-12-03): ProductInventory `uid`->`id`, `productId`->`ProductId`, `quantity`->`Quantity`, `expirationDate`->`ExpirationDate`; PurchaseOrderLine `uid`->`ID`, `productId`->`ProductId`, `quantity`->`Quantity`, `value`->`Value`; Supplier `uid`->`ID`, `name`->`Name`; SupplyShipment `uid`->`ID`, `supplierId`->`SupplierId`, `status`->`Status`, `actualShipDate`->`ShipDate`, `actualTimeOfArrival`->`DeliveryDate`, `requestedTimeOfArrival`->`RequestedDeliveryDate`; SupplyShipmentLine `uid`->`ID`, `supplyShipmentId`->`ShipmentId`, `productId`->`ProductId`, `quantityShipped`->`Quantity`.

## Tasks & Acceptance

**Execution (in this order):**
- `python/ocudocket/engine/deliveries.py` -- new. `supply_shipments(tables)` -> `[{uid, supplier, shipped, delivered, requested, lines: [{part, units}]}]` from `SC_Data.SupplyShipment` and `SC_Data.SupplyShipmentLine` (dates as `YYYY-MM-DD` from the date part; `delivered` None for an empty or missing delivery date; units `Decimal`); the one place that knows those columns. `suppliers(tables)` -> supplier uids from `SC_Data.Supplier` in table order. `on_time_share(shipments, suppliers)` -> `{supplier: {delivered, onTime, share}}` (delivered = a delivery date is recorded; on time = delivery date on or before the requested date; share = `stock.share`). `longest_delivery_days(shipments)` -> the most whole days from ship date to delivery date over delivered shipments, or None. `on_the_way(shipments)` -> the shipments with no delivery date. `overdue_shipments(shipments, as_of, longest_days)` -> those on the way with `as_of - shipped` of at least `longest_days` days, each with `daysOnTheWay`; none when `longest_days` is None. `shipment_totals(shipments, prices)` -> `{shipments, units, value}` (units times `unit_prices`; a line whose part has no price raises `ValueError` naming it) -- FR-24, FR-27, AD-4.
- `python/ocudocket/engine/weather.py` -- new. `humid_periods(readings, now, threshold, shortest_hours, look_ahead_hours)`: readings `[{hour, humidity}]` of one source (`hour` a UTC instant `YYYY-MM-DDTHH:00:00Z`, humidity int or `Decimal`), `now` a UTC instant with `Z`. A run is consecutive hours at or above the threshold (a missing hour ends it). Returns `[{start, hours, highest, underWay}]` in start order for each run of at least `shortest_hours` that starts after or at `now` and no later than `now + look_ahead_hours`, or that started before `now` and ends after it (`underWay` true); `start` keeps the `Z` form. Floats, a repeated hour, an off-hour time and a negative or non-integer hour count raise `ValueError` -- FR-22, AD-3.
- `python/ocudocket/engine/figures.py` -- `STEP = "1"`. `figures()` also gives `on-time.<supplier>.{delivered,on-time,share}` (supplier uid lowercased; a uid that does not fit the figure grammar raises), `delivery.longest-days`, `shipments.on-the-way.{shipments,units,value}`, `shipments.overdue.{shipments,units,value}` (Design Notes item 1). New `worked(tables, context, given)` = `figures()` plus the `next-expiring.<case>.*` cases named in `given` (moved from the harness's `worked_figures`, same names and behavior).
- `expected/supplied/2026-12-11/step-1-engine.json`, `expected/supplied/2026-12-14/step-1-engine.json` -- append the new names, measured by running the engine over the host cache (a scratch script, not committed); keep 2.1's names and order.
- `python/tests/test_reference_figures.py` -- use `engine_figures.worked` in `difference` (delete `worked_figures`); extend the file-shape test with one name of each new group on both dates.
- `python/tests/test_engine_deliveries.py`, `python/tests/test_engine_weather.py` -- new, synthetic data only, every matrix row of the on-time, overdue and humid-period scenarios; results hold only numbers, dates, ids and keys; no float in any output; `humid_periods` exists once under `python/ocudocket/`.
- `python/ocudocket_io/tables.py` -- `COLUMNS = {table: {instance column: CSV header}}` holding exactly the measured map above. For a table in `COLUMNS`, `read` selects those columns and returns each row under the CSV headers with a NULL as `""` (the CSV reader's empty cell); any other table is read as today. Docstring states both forms -- AD-21.
- `python/ocudocket_io/agreement.py` -- new. `differences(dataset_folder, files_folder, expected_folder, dataset, query=None)` -> `{dates, compared, differences}`: reads both readers (`csv_files.read`, `tables.read`), compares every `COLUMNS` cell row by row, rows matched by the header that `uid` maps to (`expected.same`; empty equals empty), then for each as-of folder under `expected_folder/<dataset>/` that holds `step-1-engine.json`, `figures.worked` over each reader with that file's figures as `given`; a difference is plain text naming table, header and key, or date and figure -- AD-21.
- `python/ocudocket_io/expected.py` -- add `engine_owner(step)` (`step-<step>-engine`), `owners(listed, steps)` (sorted plug-in ids plus the engine owner of every step given) and `compare_steps(folder, dataset_folder, dataset, as_of, listed, steps, context, query=None, groups=plugins.GROUPS)`: reads the files of `owners(...)`; with none returns at once; else reads the tables once, works the plug-ins' figures and, for a found `figures.OWNER`, `figures.worked(tables, context, <its file's figures>)`; then `check`. `compare` becomes `compare_steps(..., steps=[])` (signature unchanged). Docstring updated -- DW-94.
- `python/tests/test_readers.py`, `python/tests/test_agreement.py`, `python/tests/test_expected.py` -- tables reader: a fake query keyed by instance columns comes back under the CSV headers with NULL as `""`, an unmapped table as today. Agreement: a fake query made by inverting `COLUMNS` over the CSV reader gives no difference and both dates; one changed cell names table, header and key; one changed quantity also names a figure and date. `compare_steps`: steps `["0", "1"]` with a temp `step-1-engine` file compares it over that inverted query; steps `["0"]` reads it not; an engine owner with a file and no worker is a difference with no worked value -- DW-94.
- `src/OcuDocket/Core/Config.cls` -- add `ClassMethod StepList() As %DynamicArray`: `Steps()` as an array. `src/OcuDocket/Rules/Bridge.cls` -- `Plugins` uses it (Rule 2).
- `src/OcuDocket/Ops/Figures.cls` -- `CheckFigures`: owners come from one `Bridge.Call` of `ocudocket_io.expected:owners` with the plug-in list and `Config.StepList()`; delete the private `Owners`. `CompareFigures`: call `ocudocket_io.expected:compare_steps` with the steps after the list. Doc comments say the engine owner of each step that is on is compared too. `NoFiguresDetail` text unchanged (Design Notes item 6) -- DW-94.
- `src/OcuDocket/Test/Ops/InstallerTest.cls` -- `TestTheFigureStepsStopWhatTheyShould`: `expected:compare_steps` follows `Defaults()`, and `CheckFigures` calls `expected:owners` -- DW-94.
- `src/OcuDocket/Test/Rules/ReadersTest.cls` -- new tier 2 class (stack only): `TestBothReadersGiveTheSameFiguresAndCells` calls `ocudocket_io.agreement:differences` through `Bridge.Call` with `Dataset.Folder`, `Dataset.FilesFolder`, `Config.PackageFolder()_"expected/"` and `Config.Dataset()`; asserts the call is OK, `differences` is empty, `compared` is above 0 and at least two dates were compared; on a failure the message holds the first three differences -- AD-21.
- `ci/install-tier/ipm.sh` -- `case_loaded`: append `1` to the tree copy's `release/steps` before the README blocks; assert, on the first run and on the repeat, one `CHECK step-1-engine/<name> is <value>, as expected/supplied/2026-12-11/step-1-engine.json says` line per figure of that file in file order (read from the tree copy's file, never typed), and that the last three `CHECK` lines are still the zz-figures ones; update the header -- DW-94.
- `ci/readme.py` -- `load`: owners also hold `expected.engine_owner(step)` for every step of `STEPS`, so an engine owner whose step is on is loaded (its markers checked, its figures in the unmarked scan) and one whose step is off is skipped; update the docstring. `ci/tests/readme.test.sh` -- mutants: a `step-1-engine` marker with step 1 off is a SKIP; with `1` in the temp root's `release/steps` a matching marker passes, a different number FAILs naming both values, and an unmarked number equal to a `step-1-engine` figure FAILs; header updated -- DW-101.
- `ARCHITECTURE-SPINE.md` (Conventions "Expected answers" L553) and `addendum.md` -- the row says the install reads the files of the loaded plug-ins and of the engine owner of each step that is on (stay within 500 characters of convention text); E-124's last two sentences say what this story changed; new row E-129: the measured column map, the value forms (floats as text, NULL as `''`), the 9 tables whose row order differs, and the agreement check; E-100's "their order" claim is corrected by pointing to E-129; refresh the spine's `updated:` -- Rule 20, AD-26.

**Acceptance Criteria:**
- Given the supplied dataset through the CSV reader, when `bash ci/tests/python-unit.test.sh` runs, then the reference harness passes on both dates with the new names, the on-time share of each of the six suppliers, the longest delivery, the shipments on the way and the overdue shipments reproduce every figure of the story's AC from the files (2026-12-14's overdue figure is the Monday one), and a changed value fails naming the figure and its file.
- Given the engine code, when `bash ci/static-checks.sh` runs, then the AD-1 layer scan, the clock check and the seams check pass, and the stated-figure scan finds no figure of either file in `python/` or `src/OcuDocket/`.
- Given a tier 2 stack with the supplied dataset installed, when `ReadersTest` runs (alone, and in `ci/tier.sh 2`), then the rules core gives the same figures over the tables reader and the CSV reader for every figure of Stories 2.1 and 2.2 on both dates, and the class is part of the tier 2 convention, so every later `ci/tier.sh 2` run repeats the check (AD-21).
- Given step 1 switched on in a tree copy, when the README's IPM blocks install it on an instance that holds the dataset (`--ipm loaded`), then the install compares every `step-1-engine` figure of 2026-12-11 over the instance's tables and succeeds, and with step 1 off nothing of `step-1-engine` is read (DW-94).
- Given `ci/readme.py`, when `bash ci/tests/readme.test.sh` runs, then an engine owner is checked when its step is on and skipped when it is off, and an unmarked figure of an engine owner whose step is on fails (DW-101).
- Given the spine edit, when `lint_spine.py` and `ci/tests/addendum.test.sh` run, then lint says `"ok": true`, the capped row fits, E-129 follows E-128, and no AD block changed.

### Review Findings

Code review 2026-12-03 (first review; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, full-opus). 35 raw findings (20 grouped into 15 entries, 15 rejected): 0 high, 2 medium, 13 low; 12 patch, 3 defer.

- [x] [Review][Patch] [medium] With step 1 off, no install case runs `CompareFigures` and checks that no `step-1-engine` figure is compared (AC 4, second half: `clean`, `nobom` and `figures` count only `CHECK SC_Data.` or `CHECK zz-` lines; `InstallerTest` reads source text) [ci/install-tier/ipm.sh:153]
- [x] [Review][Patch] [medium] The Boundaries rule "the engine imports the standard library and `ocudocket.engine` only" is checked by nothing (`ci/layers.py` allows any `ocudocket.*`, which is how the `plugins.FIGURE_NAME` import got in) [python/tests/test_engine_deliveries.py]
- [x] [Review][Patch] [low] AC 2 (static checks and the stated-figure scan) has no `mutation:` line in `## Verification` (Rule 19 LOW, closed in this pass) [spec ## Verification]
- [x] [Review][Patch] [low] The spine's Expected answers row says "the files of ... each step that is on" (not the engine owner) and "reaches the files, and works no figure, only through `Rules.Bridge`", which reads ambiguously [ARCHITECTURE-SPINE.md:553]
- [x] [Review][Patch] [low] `ci/readme.py` builds its loaded owners itself instead of from `expected.owners`, so two definitions of the compared owners can drift (Design Notes item 6 and the Integration ACs say it uses `expected.owners`) [ci/readme.py:131]
- [x] [Review][Patch] [low] `ci/readme.py` counts engine owners as "loaded plug-ins": the shipped tree, which has no plug-in, prints "1 loaded plug-ins" [ci/readme.py:254]
- [x] [Review][Patch] [low] Doc comments still name only `expected.compare` or the plug-ins: `Figures.DifferenceDetail`, and the opening sentence of `ocudocket_io/expected.py` [src/OcuDocket/Ops/Figures.cls:97, python/ocudocket_io/expected.py:1]
- [x] [Review][Patch] [low] E-129 says the agreement check compares "every figure of every `step-<n>-engine` date", but `agreement` opens only `step-1-engine` files [addendum.md E-129]
- [x] [Review][Patch] [low] `agreement._figures` catches only `ValueError`; a NULL order-line quantity or value on the instance raises `decimal.InvalidOperation` (an `ArithmeticError`), so `differences` raises and the cell differences already found are lost [python/ocudocket_io/agreement.py:54]
- [x] [Review][Patch] [low] `figures.worked` turns a lot's units into an integer with `int()`, which truncates a fractional count, while `_count` refuses one [python/ocudocket/engine/figures.py:105]
- [x] [Review][Patch] [low] `FormatterTest` lost its only share that does not come out even (186 of 292 was replaced by 5 of 8): nothing checks a recurring decimal rounding down or up [src/OcuDocket/Test/Text/FormatterTest.cls:69]
- [x] [Review][Patch] [low] The matrix row "two 12-hour runs split by a dry hour" is tested with a missing hour, not a dry one [python/tests/test_engine_weather.py:1548]
- [x] [Review][Defer] [low] `figures.FIGURE_NAME` is a copy of `plugins.FIGURE_NAME` (Rule 2); the reverse import would remove it but changes `plugins.py`, a pinned seam outside this story; the copy is pinned equal by `test_the_figure_grammar_is_the_plug_in_scans` [python/ocudocket/engine/figures.py:15] — deferred: wontfix-accepted, DW-109
- [x] [Review][Defer] [low] `FigureGateTest` depends on the package's `expected/` roster (only the step-1-engine file for the recorded as-of date, no plug-in): `CheckFigures` reads `PackageFolder()` with no folder argument, so a self-contained run needs a design change; the dependence is loud (`TestThePackageHoldsNoExpectedFileButTheEngineFiles` goes red in the same class) [src/OcuDocket/Test/Ops/FigureGateTest.cls:27] — deferred: wontfix-accepted, DW-110
- [x] [Review][Defer] [low] `--ipm unchecked` (and the premise of `nobom`) rely on the shipped `release/steps` listing no step whose `step-<n>-engine` file exists; once step 1 ships, the shipped install on a held instance has figures to compare and `unchecked` goes red; header comments corrected in this pass, the redesign belongs to whoever switches step 1 on [ci/install-tier/ipm.sh:34] — deferred: wontfix-accepted, DW-111

Rejected (15 rows):
- blind: tier 1 never runs plug-in and engine figures in one `compare_steps` call — low: `--ipm loaded` runs both owners in one call and pins the order (step-1-engine lines, then zz-figures); a tier 1 case adds a test for a path already proved on a real instance.
- blind: a duplicate key in `agreement._cells` is reported as a row-count difference without the key — low: uid is the primary key on both sides; the check still fails loudly; a better message adds a branch.
- blind, verification-gap, acceptance: DW-108 records are stale (spec `deferred:` says not exercised; ledger says `open`, low vs medium) — the spec frontmatter is build-auto's record, and DW-108 is owned by this story and adjudicated by the lead at `ledger_adjudicated` (`FigureGateTest` now runs it).
- blind: the Review summary's counts do not match the Triage Log — the fix edits the spec under review.
- blind, acceptance: E-129 says a NULL arrives as `None`, the Code Map says `''` — maybe-false and at most low: `tables._rows` maps both to `""`; settling it needs a query on a loaded stack.
- acceptance: the Spec Change Log is empty though the Code Map still says 9 tables — spec edit; the correction (8) is in the Auto Run Result and E-129.
- blind: `CheckFigures` reports a failed `expected:owners` call with `ExpectedMessage` — low: `owners` is a pure function of a list; a new message would be public text not in the UX or PRD.
- edge: a zero-quantity line with an unpriced part raises, and negative units are not refused — the spec says a line whose part has no price raises; negative units are not in either reader's data.
- edge: `engine_lines` printing nothing makes the failure text say "0 of 1" — low: the case already fails loudly; the file is in the tree.
- edge: `FigureGateTest` kills and merges the whole `^OcuDocket.Config` — low: a throwaway tier 2 stack, classes one at a time; the window is microseconds and restored after each test.
- verification-gap: the Auto Run Result still says 217 tests and 35 classes — spec edit; QA's lines record 228 and 36.
- acceptance: the Design Notes footprint list leaves out `Formatter.cls`, `FormatterTest.cls`, `ConfigTest.cls`, `addendum.test.sh`, `fake_instance.py`, `test_engine_stock.py`, `FigureGateTest.cls` — bookkeeping for the lead's `footprint_extensions`, not code.
- acceptance: `supply_shipments` accepts a float quantity — low: both readers give text, and `stock` (Story 2.1) reads quantities the same way; a guard adds a branch for a value no caller passes.

## Spec Change Log

## Review Triage Log

### 2026-12-03 — Review pass
- verdicts: 34 findings — high 0, medium 4, low 25, false 5, maybe-false 0
- findings:
  - `[low]` `[patch]` blind: weather `_level` accepts a Decimal NaN or infinity, so a NaN raises InvalidOperation, not ValueError — `_level` now refuses a non-finite Decimal; `test_a_decimal_that_is_not_a_finite_number_raises` added.
  - `[false]` `[reject]` blind: shipment `Status` is mapped but never read — Design Notes item 1 decides delivered = a delivery date is recorded; the supplied data is consistent and the spec names this reading.
  - `[low]` `[reject]` blind: the agreement check covers only the 5 mapped tables — Design Notes item 5 maps only the columns the engine reads; a later engine function adds its columns; the unmapped tables are not read by any engine function.
  - `[low]` `[reject]` blind: `agreement` can raise on a CSV-side ValueError or a missing column instead of reporting a difference — the error is loud and names the cause; a bad CSV is a dataset fault, and a wrap adds a branch.
  - `[low]` `[reject]` blind: only step 1's engine file is worked and `STEP` is unused — the spec's tasks add `STEP = "1"` and pin the no-worker difference; a future step adds its worker with its own story.
  - `[low]` `[reject]` blind: two supplier uids could lowercase to one figure name — supplier uids are unique ids; two differing only by case is theoretical.
  - `[false]` `[reject]` blind: delivered shipments are not filtered by the as-of date — Design Notes item 1 decides this and states why (membership does not move with the as-of date).
  - `[false]` `[reject]` blind: `humid_periods` has no caller — the spec says no consumer in this story; the first is Story 7.1.
  - `[medium]` `[patch]` blind: mutations the spec planned were recorded as not run — group with the verification-gap rows: `--ipm loaded` with `compare` and with a changed value, `ReadersTest` on a mutated stack, and the other mutations, run and recorded in `## Verification`.
  - `[low]` `[patch]` blind: the Expected answers row lost "ObjectScript reaches the files only through Rules.Bridge" — the sentence is restored in the row (still within 500 characters, lint ok).
  - `[low]` `[reject]` blind: `ipm.sh` appends `1` assuming release/steps ends in a newline — the shipped file does; the case is a tree copy of it.
  - `[low]` `[reject]` blind: `ci/readme.py` lets an engine owner override a plug-in of the same id — a plug-in id `step-<n>-engine` is theoretical; `expected.read` accepts that form only as the engine's.
  - `[low]` `[reject]` edge: a delivery date before the ship date gives negative days — not in the dataset; theoretical.
  - `[low]` `[reject]` edge: supplier uid collision — same root cause as the blind row on figure names.
  - `[low]` `[reject]` edge: a duplicate shipment uid or an orphan line — the tables are keyed by uid; theoretical.
  - `[low]` `[reject]` edge: a delivered shipment of an unknown supplier is dropped — the dataset's shipments name suppliers of the table; theoretical.
  - `[low]` `[reject]` edge: a manifest without the shipment tables gives a bare KeyError — loud, and the product's manifest holds them.
  - `[low]` `[reject]` edge: an OverflowError for a huge look-ahead — theoretical; the caller reads a setting.
  - `[low]` `[patch]` edge: NaN or infinity in the weather input — same root cause as the first blind row.
  - `[low]` `[reject]` edge: a reading without `hour` or `humidity` gives a KeyError — loud; the caller builds readings.
  - `[low]` `[reject]` edge: a mapped table missing from one reader is skipped by the agreement check — the manifest lists every mapped table and both readers read it; a miss raises earlier.
  - `[low]` `[reject]` edge: the CSV side of `worked` is outside the try — same root cause as the blind agreement row.
  - `[low]` `[reject]` edge: `_rows` raises a bare KeyError if a column name changes — loud; `ReadersTest` reports it.
  - `[low]` `[reject]` edge: `Decimal(2.5)` would accept a float quantity — both readers give text, so no float reaches it.
  - `[false]` `[reject]` edge: the spec says 9 tables differ in order, E-129 says 8 — measured again on a stack on 2026-12-03 over all 17 tables by uid: 8 differ (the order and shipment tables), so E-129 is right and the planning count was wrong.
  - `[medium]` `[patch]` gap: only one mapped table has literal instance column names in a test; the fake follows `COLUMNS` — `test_the_map_is_the_one_measured_on_an_instance` pins the whole map; the stack mutation is recorded.
  - `[medium]` `[defer]` gap: `CheckFigures` owners are pinned by source text only — deferred (see `deferred:`); no path reaches it with step 1 off in the shipped tree.
  - `[low]` `[patch]` gap: AC 4 has no mutation line — both tree-copy mutations run and recorded.
  - `[low]` `[patch]` gap: several behaviors have no mutation line (longest delivery, totals, agreement cells, owners, StepList, E-129) — each applied, seen red, restored and recorded.
  - `[low]` `[patch]` gap: the overdue figures equal the on-the-way figures in the synthetic fixture — a third shipment on the way and under the longest was added, so the groups differ.
  - `[medium]` `[patch]` gap: `figures.py` imports `ocudocket.plugins.FIGURE_NAME`, outside the engine — the engine holds its own grammar and a test pins it equal to the plug-in scan's.
  - `[false]` `[reject]` gap: the spec and E-129 disagree on the order count — same as the edge row, 8 measured.
  - `[low]` `[reject]` gap: tests that assert source text are not verification — they are the project's pattern for a method that needs the instance (InstallerTest); the behavior is covered by `--ipm loaded`.
  - `[low]` `[patch]` intent: the engine imports outside `ocudocket.engine` — same root cause as the gap row on `FIGURE_NAME`.

## Design Notes

**Governing ADs:** AD-1 (pure core; floats refused), AD-3 ("now" is an input; no clock), AD-4 (one function per quantity; prices and shares reused from `stock`), AD-12 (the installer compares the files with what the rules core works from the loaded tables), AD-21 (expected answers only in `expected/`; both readers agree; check a), AD-22/AD-23 (tier 1 in seconds; tier 2 and install on throwaway stacks; steps switched by configuration), AD-15 (plain data, UTC instants with `Z`), AD-26 (spine hygiene).

**Figure names added to `step-1-engine`** (both dates, same grammar as 2.1): `on-time.<supplier uid, lowercase>.delivered|on-time|share`, `delivery.longest-days`, `shipments.on-the-way.shipments|units|value`, `shipments.overdue.shipments|units|value`. The study's "on the way, past the requested delivery date" row is no AC of this story and gets no name.

**Decided in-stage:**
1. *Delivered and on the way are what the data records.* Delivered = a delivery date is recorded; on the way = none is. Membership does not move with the as-of date; the as-of date measures only the days on the way (`as_of - ship date`). Measured at planning from the host cache: this reproduces every figure of the AC on both dates (on the way is unchanged at 2026-12-14, as the addendum says), and every delivered shipment has a recorded delivery date with status Delivered and every other has status Shipped. On-time share uses no as-of date for the same reason.
2. *Dates by their date part.* Every ship, delivery and requested time in the dataset is 09:00, so whole days from the date parts reproduce "7 days" and the on-time counts. The requested date is the shipment's own `RequestedDeliveryDate` (the purchase order's gives the same counts; the shipment's is the one the table holds beside the delivery date).
3. *Reproduce or correct:* every figure in the AC (the six suppliers, 7 days, on the way and overdue on both dates) reproduced exactly at planning. No correction for the lead.
4. *Humid period edges.* "Within the look-ahead" is inclusive: a run starting exactly at `now + 48 h` is returned (FR-22's "starts within 48 hours"). A run under way keeps its whole start and length, and the shortest-period test applies to that whole length; Story 7.1 decides what the warning does with it (PRD open question 13). A run that ended at or before `now` is not returned. The three settings are arguments with no default; the caller reads them from the context once Story 2.3 declares them.
5. *The column map is in the tables reader, not the engine.* The engine keeps reading CSV headers, so every plug-in and engine function sees one form over both readers. The map holds only the columns the engine reads today; a later engine function that reads another column adds it, measured the same way, and `ReadersTest` proves it. A NULL becomes `""` in mapped columns. Row order is not made equal: no figure depends on it (ties order by uid).
6. *DW-94 is done, not declined.* The install's owners are the loaded plug-ins plus `step-<s>-engine` for each step that is on, from one Python function (`expected.owners`) that `CheckFigures`, `compare_steps` and `ci/readme.py` all use. The engine's `next-expiring.*` cases move into `figures.worked` so the install can work every name of the file. `NoFiguresDetail` keeps its words: it is said only when no file of an owner the install compares exists, which is now exactly true (2.1's review finding). With step 1 off in `release/steps`, the shipped install reads no `step-1-engine` file, so `docs/readme/40-ipm.md` needs no change. The proof uses the `--ipm loaded` case with `1` added to a tree copy's `release/steps` (no new case, so the install-tier CLI and its test stay as they are).
7. *AD-21's "the files of the plug-ins that are loaded"* is read, as Story 2.1 read AD-2's owner column, to include the engine owner of a step that is on; the Conventions row says so after this story. For the lead: if that reading needs the AD's own words changed, it is an AD amendment (veto window).
8. *Size.* The story is about the size of 2.1 (oversized, delivered in one pass). If the lead prefers a split, the DW-94 tasks (`expected.owners`/`compare_steps`, `Figures.cls`, `Config`/`Bridge`, `InstallerTest`, the `ipm.sh` change, the spine row) go to a sibling as one unit; the ACs of epics.md stay here.

**Declined DW:** none (DW-94 and DW-101 are tasks above).

**Integration ACs (Rule 1):** the installer reads `expected.compare_steps` and the IPM terminal shows the `CHECK step-1-engine/...` lines over the instance's tables (`--ipm loaded`); `ReadersTest` reads `agreement.differences` on a real instance; `ci/readme.py` reads `expected.owners`. The weather function has no consumer in this story; the first will be Story 7.1 (storm warning).

**Consumed-by:** Story 2.4 (pins the engine functions of 2.1 and 2.2 and `expected.check` in `ci/seams.txt`, DW-99); Story 2.3 (the settings the humid-period function takes); Epic 4 (the on-time share and overdue KPIs read these names and functions); Epic 7, Story 7.1 (the storm warning calls `humid_periods`); Epic 3 (one `OcuHumidPeriod` per period); Epic 22 (chasing overdue shipments uses `overdue_shipments`; ordering by on-time share).

**Consumes:** `stock.unit_prices`, `stock.share`, `figures`, the `step-1-engine` files and the reference harness (2.1); `csv_files`, `tables`, `dataset_cache` (1.9, 1.16); `expected.read/check/compare` (1.14, 2.1); `Bridge`, `Config.Steps` (1.10, 1.15); `SettingDeclaration.Defaults` (2.1); `--ipm loaded` (1.14, 2.1); `ci/readme.py` (1.14).

**Rule 2 (extend, don't copy):** `figures.py` and the expected files are extended; `figures.worked` is the harness's `worked_figures`, moved; `compare` delegates to `compare_steps`; `Config.StepList` replaces the loop in `Bridge.Plugins`; prices and shares come from `stock`; `ReadersTest` follows `BridgeTest`; the new tier 1 tests follow `test_expected.py` and `test_engine_stock.py`.

**Footprint extensions (outside Epic 2's footprint, story-required):** `python/ocudocket_io/{tables,expected,agreement}.py`, `python/tests/*` named above, `src/OcuDocket/Ops/Figures.cls`, `src/OcuDocket/Core/Config.cls`, `src/OcuDocket/Rules/Bridge.cls`, `src/OcuDocket/Test/Ops/InstallerTest.cls`, `src/OcuDocket/Test/Rules/ReadersTest.cls`, `ci/install-tier/ipm.sh`, `ci/readme.py`, `ci/tests/readme.test.sh`, the spine and its addendum. None is under `demo/**`. The lead re-runs the epic-context pre-warm after this story (the spine changes).

## Verification

Export `TMPDIR` as the stage's session scratchpad. Temporary folders come from `mktemp -d "$TMPDIR/ocd.XXXXXX"` and are never removed (Rule 22); restore a mutated file with `cp` or `git checkout --`, then check `git status --short`. Each command below is its own foreground call with `timeout: 600000`, one test runner at a time; long runs write to a log under the scratchpad. Fresh tree for an install-tier call:
```
idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-22-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"
```

**Commands:**
- (loop) `bash ci/tests/python-unit.test.sh` -- expected: PASS in seconds, the new engine, reader, agreement and harness tests among them.
- (loop) `bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `bash ci/tests/readme.test.sh` -- expected: exit 0, the new mutants among the PASS lines.
- (loop) `uv run --no-cache .claude/skills/bmad-architecture/scripts/lint_spine.py --workspace _bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29` -- `"ok": true`, no findings; then `bash ci/tests/addendum.test.sh` -- exit 0.
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1 on port 1960; `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of `Config.cls`, `Bridge.cls`, `Figures.cls`, `InstallerTest.cls`, `ReadersTest.cls` with no errors; one `iris_execute_tests` call of `OcuDocket.Test.Ops.InstallerTest`, its count equal to its `Test` methods. Never run `Install`, an install case or `ReadersTest` on the slot.
- (loop) `bash ci/stack.sh up --name r22 > "$TMPDIR/r22.log" 2>&1; echo rc=$?`, then one `ci/stack.sh session --name r22 SC` with `Set ^UnitTestRoot = "/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")` and `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test", "OcuDocket.Test.Rules.ReadersTest", "/nodelete")` -- expected: the test passes; then `bash ci/stack.sh down --name r22` and `ci/stack.sh ls` lists no `r22`.
- (loop) On a fresh tree: `bash ci/install-tier.sh --tree "$D" --ipm loaded > "$TMPDIR/ipm-loaded.log" 2>&1; echo rc=$?` -- expected: rc=0, the `step-1-engine` rows pass on both runs, no stack of it left.
- (once) `bash ci/tier.sh 2 > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: PASS, methods equal to `Test` methods, `ReadersTest` included.
- (once) On fresh trees, one call each: `--ipm unchecked`, `--ipm nobom`, `--ipm figures`, `--ipm clean`. Expected: pass (behavior unchanged with step 1 off).
- (once) Every other `ci/tests/*.test.sh`, one command per file. Expected: exit 0.

**Mutations (Rule 19; apply, see red, restore, check `git status`; record each as `mutation: ... -> ...` here):**
- On-time compares the committed date instead of the requested one -> the on-time synthetic test and the harness (`on-time.*`) red.
- A shipment on the way counted as delivered -> the on-time test red.
- Overdue uses `>` instead of `>=` -> the overdue boundary test and the harness (`shipments.overdue.*`) red.
- `humid_periods` uses `>` for the threshold, or `<` for the look-ahead edge -> the 90 % test or the 48-hour edge test red.
- A `COLUMNS` entry removed or pointed at the wrong column -> the tables-reader test and the agreement test (tier 1) red; on the stack `ReadersTest` red.
- `figures.worked` drops the cases -> the harness and the `compare_steps` test red.
- `CompareFigures` back to `expected:compare` (tree copy) -> `--ipm loaded` red on the `step-1-engine` rows; on slot A `InstallerTest` red.
- A value in a tree copy's `step-1-engine.json` changed -> `--ipm loaded` stops naming `step-1-engine/<name>` (can be shown with the same run as the line above).
- `ci/readme.py` without the engine owners -> `readme.test.sh` red on the new mutants.

**Mutations recorded (Rule 19; each applied, seen red, restored; `git status --short` showed the tree as before):**
- mutation: `deliveries.supply_shipments` reads `CommittedDeliveryDate` for `requested` -> `test_engine_deliveries` (8 tests) and `test_reference_figures` (`on-time.*`) red.
- mutation: a shipment on the way takes its requested date as its delivery date -> 9 tests of `test_engine_deliveries` red, and `test_reference_figures` red.
- mutation: `overdue_shipments` uses `days > longest_days` -> `test_overdue_is_on_the_way_for_the_longest_delivery_or_more` red, and `test_reference_figures` red on both dates (`shipments.overdue.*`).
- mutation: `humid_periods` uses `humidity > threshold` -> the exact-12-hours test, the gap test and the look-ahead test red.
- mutation: `humid_periods` uses `start < last_start` for the look-ahead edge -> `test_a_run_starting_exactly_at_the_look_ahead_is_returned_and_one_hour_later_is_not` red.
- mutation: the `actualTimeOfArrival` entry removed from `tables.COLUMNS` -> `test_a_mapped_table_comes_back_under_the_csv_headers_with_null_as_empty` red, and every `test_agreement` test that works the shipments errors. Also, on a stack started from a mutated release tree copy (`ci/stack.sh up --from`), with the `SupplyShipmentLine` quantity entry pointed at the `productId` column: `ReadersTest:TestBothReadersGiveTheSameFiguresAndCells` red, naming `SC_Data.SupplyShipmentLine`, `Quantity` and the key.
- mutation: `figures.worked` skips the next-expiring cases -> `test_reference_figures` (both dates, and the two changed-value tests) and `test_expected.CompareStepsTest` red.
- mutation: `Figures.CompareFigures` calls `expected:compare` instead of `expected:compare_steps` -> slot A `InstallerTest:TestTheFigureStepsStopWhatTheyShould` red ("then compares through the bridge, the engine owner of each step that is on included"); restored, `InstallerTest` 16 of 16.
- mutation: in a tree copy, `CompareFigures` calls `expected:compare` (no steps) -> `--ipm loaded` red on both `step-1-engine` rows ("0 of 48" CHECK lines, first run and repeat).
- mutation: in a tree copy, `delivery.longest-days` in `expected/supplied/2026-12-11/step-1-engine.json` changed from 7 to 8 -> `--ipm loaded` stops with "the first figure that differs is step-1-engine/delivery.longest-days: the install works out 7, and expected/supplied/2026-12-11/step-1-engine.json says 8" and the `step-1-engine` rows red.
- mutation: `longest_delivery_days` returns the least instead of the most -> `test_reference_figures` (both dates) and the deliveries tests red.
- mutation: `shipment_totals` adds no units -> `test_reference_figures` and the synthetic figures test red.
- mutation: `agreement._cells` never reports a different cell -> two `test_agreement` tests red (a changed cell, and a changed quantity naming its figure and date).
- mutation: `expected.owners` leaves out the engine owner -> `test_expected.OwnersTest` and `CompareStepsTest` red.
- mutation: `figures()` passes the on-the-way shipments to the overdue figures -> `test_reference_figures` (both dates) and the synthetic figures test red.
- mutation: `weather._level` accepts a Decimal NaN -> `test_a_decimal_that_is_not_a_finite_number_raises` red.
- mutation: `Config.StepList` keeps only the first step -> slot A `ConfigTest:TestStepListIsTheStepsThatAreOnAsAnArray` red; restored and reloaded.
- mutation: E-129 says "row order is not examined" instead of "no figure depends on row order" -> `addendum.test.sh` red naming E-129.
- mutation: `ci/readme.py` without the `self.owners.update(...)` line for the engine owners -> `readme.test.sh` red on the six new mutants and accepts (a `step-1-engine` marker "names the owner step-1-engine, which is no plug-in"); restored, 0 FAIL.

**QA additions (QA stage, 2026-12-03; each mutation applied, seen red, restored; `git status --short` showed the tree as before):**
- (QA) `src/OcuDocket/Test/Ops/FigureGateTest.cls` -- new tier 2 class (stack only; it sets and restores `^OcuDocket.Config`): runs `Figures.CheckFigures` with step 1 on and only the step-1-engine files in the package's `expected/` folder (the DW-108 behavior test), and with step 1 off.
- (QA) `python/tests/test_engine_deliveries.py` -- date-part rule for the on-time share, the longest delivery and the overdue boundary (times of day change nothing); the as-of date alone moves a shipment over the boundary; the as-of date moves only the `shipments.overdue.*` figures.
- (QA) `python/tests/test_engine_weather.py` -- "now" is an input (same readings, another now); a run under way needs no look-ahead; the edges at look-ahead 0; the look-ahead edge and `underWay` measured from a now that is not on the hour; a run across midnight and a year end; an 89 % hour first or last in a 12-hour run; unsorted readings.
- mutation: `FigureGate`: `CheckFigures` hands `[]` instead of `Config.StepList()` to `expected:owners` (stack built from the mutated tree, `ci/stack.sh reload`) -> `FigureGateTest:TestWithStep1OnAHeldInstanceFindsTheEngineFileAndIsNotStopped` red (the gate stops with NoFiguresDetail).
- mutation: `CheckFigures` hands `["0","1"]` whatever the steps -> `FigureGateTest:TestWithStep1OffAHeldInstanceFindsNoFileAndIsStopped` red.
- mutation: `deliveries._date_part` shifts the time of day by 12 hours before taking the date -> the date-part test of `OnTimeShareTest`, `test_days_are_whole_days_between_the_date_parts_whatever_the_time_of_day` and `test_the_as_of_date_alone_moves_a_shipment_over_the_boundary_by_its_date_part` red.
- mutation: `figures._delivery_figures` overdue figures use a fixed as-of date -> `test_the_as_of_date_moves_only_the_overdue_figures` red.
- mutation: `humid_periods` counts a run under way only inside the look-ahead (`under_way ... and last_start > moment`) -> `test_a_run_under_way_is_returned_even_with_no_look_ahead` and `test_the_look_ahead_edge_is_measured_from_now_not_from_the_hour` red.
- mutation: `humid_periods` truncates now to the hour -> `test_the_look_ahead_edge_is_measured_from_now_not_from_the_hour` red.
- Runs after the additions: `ci/tests/python-unit.test.sh` 228 tests pass; `ci/static-checks.sh` exit 0; `ci/tier.sh 2` 36 classes, 268 methods (equal to the `Test` methods), pass; no stack left.

**Code review additions (code review, 2026-12-03; each mutation applied, seen red, restored from a copy or `git checkout --`; `git status --short` showed the tree as before):**
- mutation (AC 2): a `time.time()` read added to `weather.py` -> `ci/static-checks.sh` rc=1, `ci/layers.py` (AD-1 (a), "imports time") and `ci/clock.py` (AD-3 (b), "reads the clock: time.time()") both FAIL.
- mutation (AC 2): a comment stating `271,233.00` added to `deliveries.py` -> `test_reference_figures.test_no_source_file_states_a_figure_of_the_expected_files` red, naming `deliveries.py:130`.
- mutation (AC 4, step off, DW-94): in a release tree copy, `CompareFigures` pushes `"1"` onto `StepList()` -> `ci/install-tier.sh --ipm clean` rc=1 on the new row only ("step 1 is off in release/steps, and the install compared 48 step-1-engine figures"); before the new row the same install ended `Activate SUCCESS` with every other `clean` check passing. The unmutated fresh tree: `--ipm clean` rc=0, 27 PASS, 0 FAIL; no stack left.
- mutation: `from ocudocket import plugins` added to `figures.py` -> `EngineImportsTest.test_every_engine_module_imports_only_the_standard_library_and_the_engine` red ("figures.py imports ocudocket").
- mutation: `agreement._figures` catches `ValueError` only -> `test_a_null_quantity_on_the_instance_is_a_cell_and_figure_difference_not_an_error` errors (`decimal.InvalidOperation`).
- mutation: `figures.worked` writes `int(...)` of the lot's units again -> `test_worked_refuses_a_next_expiring_lot_whose_units_are_not_whole` red.
- mutation: `weather._runs` joins a run across one dry hour (`runs[-1][3] >= previous - _ONE_HOUR`) -> `test_two_runs_split_by_a_dry_hour_are_two_periods_in_start_order` red (with a missing hour, as before this pass, it stayed green).
- mutation: `expected.owners` leaves out the engine owners -> `ci/tests/readme.test.sh` rc=1 ("an unmarked number equal to a figure of an engine owner whose step is on": no FAIL), since `ci/readme.py` now takes its loaded owners from `expected.owners`.
- Runs after the patches: `ci/tests/python-unit.test.sh` 231 tests pass; `ci/static-checks.sh` exit 0; `readme.test.sh`, `addendum.test.sh` and `install-tier-cli.test.sh` exit 0; `lint_spine.py` `"ok": true` (Expected answers row 494 characters); slot A: `Figures.cls` and `FormatterTest.cls` load and compile, `FormatterTest` 11 of 11.

**Shared surfaces:** the `step-1-engine` expected files (new names; 2.1's harness and scan read them); the tables reader's row keys for the mapped tables (`test_readers.py`, `expected.compare` and every plug-in's `figures`); `expected.compare` (now delegating); `Figures.CheckFigures`/`CompareFigures` and their source pins in `InstallerTest`; `Bridge.Plugins`; the `--ipm loaded` assertions; `ci/readme.py`'s owners (`readme.test.sh`); the tier 2 class list and method count (`ci/tier.sh`); the spine's Conventions row and the addendum's rows (`addendum.test.sh`); the Python unit test count.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Implemented change.** Delivery and weather functions in the engine (`deliveries.py`, `weather.py`), 25 new figures in both `step-1-engine` files, `figures.worked`, the tables reader's column map (`COLUMNS`), `agreement.differences`, the install's comparison of the engine owner of each step that is on (`expected.owners`, `expected.compare_steps`, `Config.StepList`), the tier 2 `ReadersTest`, the `--ipm loaded` step-1 assertions, `ci/readme.py` engine owners, and the spine and addendum rows (E-129).

**Files changed.**
- `python/ocudocket/engine/deliveries.py`, `weather.py` (new), `figures.py` -- the quantities and their figures.
- `expected/supplied/2026-12-11/step-1-engine.json`, `2026-12-14/step-1-engine.json` -- measured delivery figures.
- `python/ocudocket_io/tables.py`, `agreement.py` (new), `expected.py` -- column map, agreement check, owners and `compare_steps`.
- `src/OcuDocket/Core/Config.cls`, `Rules/Bridge.cls`, `Ops/Figures.cls` -- `StepList` and the owners through the bridge.
- `src/OcuDocket/Text/Formatter.cls`, `Test/Text/FormatterTest.cls` -- the doc example no longer states a reference figure.
- `src/OcuDocket/Test/Rules/ReadersTest.cls` (new), `Test/Ops/InstallerTest.cls`, `Test/Core/ConfigTest.cls` -- tier 2 agreement and pins.
- `ci/install-tier/ipm.sh`, `ci/readme.py`, `ci/tests/readme.test.sh`, `ci/tests/addendum.test.sh` -- DW-94 and DW-101.
- `python/tests/*` -- new and extended tier 1 tests.
- The spine's Expected answers row and the addendum (E-100, E-124, E-129).

**Review.** Patches applied: 9 entries (a non-finite Decimal in the weather input, the spine row's bridge sentence, the independent pin of the whole column map, the engine's own figure grammar, the overdue fixture, and the mutation lines, grouped). Deferred: 1 (the figure gate's owners run with step 1 on). Rejected with reasons: see the Review Triage Log (25 low findings that are theoretical, loud failures or decided by Design Notes, and 5 false). Patched counts by verdict: medium 3, low 6. Follow-up review recommended: true, because the patched code (the engine's local figure grammar, the weather finite check and the new tests) was written after the review layers read the diff; it passes tier 1, tier 2 and the install cases.

**Spec figure corrected.** The planning count of 9 tables whose row order differs was wrong; measured again on a stack on 2026-12-03, 8 differ (E-129 says 8).

**Verification performed.** `ci/tests/python-unit.test.sh` 217 tests pass; `ci/static-checks.sh` exit 0; `readme.test.sh`, `addendum.test.sh` and every other `ci/tests/*.test.sh` pass; `lint_spine.py` `"ok": true`; slot A: classes load and compile, `InstallerTest` 16 of 16; `ReadersTest` passes alone on a throwaway stack and in `ci/tier.sh 2` (35 classes, 265 methods, equal to the `Test` methods); `--ipm loaded`, `unchecked`, `nobom`, `figures` and `clean` pass on fresh trees; no stack of this run is left.

**Residual risks.** The deferred item above; the humid-period function has no consumer until Story 7.1; the column map holds only the columns the engine reads today. For the lead: the spine's Expected answers row and the addendum changed, so the epic-context pre-warm re-runs; Design Notes items 7 and 8 stand as accepted. Footprint extensions are as listed in Design Notes.
