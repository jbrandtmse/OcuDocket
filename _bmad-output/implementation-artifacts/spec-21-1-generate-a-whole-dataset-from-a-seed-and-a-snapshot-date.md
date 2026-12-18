---
title: 'Generate a whole dataset from a seed and a snapshot date'
type: 'feature'
created: '2026-12-13'
status: 'done'
baseline_revision: '197a77beca8a3485b999225faf524a36d3cbd5ef'
baseline_commit: '197a77beca8a3485b999225faf524a36d3cbd5ef'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** OcuDocket has decisions only on the supplied dataset, so nothing shows they come from rules rather than from fitting that one dataset, and the dataset bonus ("Create your own dataset and use it as input to your application") needs a dataset of our own. Stories 21.2 and 21.3 need a generator to commit and install one.

**Approach:** A new tool module `python/ocudocket_tools/generator.py` writes a whole dataset (the supplied layout's 17 CSV files plus a manifest) from a seed and a snapshot date, deterministically, with the standard library only. It runs on the host for tests and in the instance's Embedded Python through the existing `Bridge.Tool` entry point. A new class `OcuDocket.Ops.Generator` and one host command start it in the instance, following the back-test's pattern.

## Boundaries & Constraints

**Always:**
- `main(args)`: `args` is `[seed, snapshot_date, folder]`, all text.
  - The seed is a whole number of 1 to 9 digits with no leading zero (`0` is allowed).
  - The snapshot date is a real date from 2000-01-01 to 2099-12-31, written `YYYY-MM-DD`.
  - Seed and date are checked before the folder is touched. A bad argument is a `ValueError` whose plain text names the bad value.
  - It returns plain data: `{"name", "snapshotDate", "horizon", "folder", "files": [{"file", "table", "rows"}]}`, with rows as `int` and no float.
- Layout: the same 17 files, in the order of `data/supplied/manifest.json`, with the same `file`, `table` and `loader` values and the same header lines as the supplied dataset's files.
  - One module-level constant in `generator.py` holds the names and headers. It is the one source of truth, and the tier 1 test pins it against the cached supplied files.
- Manifest: `manifest.json` has the keys `name`, `snapshotDate`, `horizon`, `generator`, `files`, in that order.
  - `name`: `Generated dataset, seed <seed>`.
  - `horizon`: the last day of the month after the snapshot date's month (2026-12-11 gives 2027-01-31, as the supplied dataset has).
  - `generator`: `{"tool": "ocudocket_tools.generator", "seed": "<seed>"}`.
  - `files`: `[{file, table, rows, loader}]`, where `rows` is the file's data-row count.
  - No `source` block and no `sha256`. `ocudocket_io.manifest.load` must accept it, and `ocudocket_io.csv_files.read(folder)` must read the folder unchanged.
- Determinism: the bytes depend only on the seed and the snapshot date.
  - Use only a `random.Random(int(seed))` instance, and draw integers only (`randrange`, `choice` over tuples or lists). No float anywhere. Money is `Decimal`.
  - No clock, environment, `hash()`, set iteration or locale. No `uuid` module: IDs are formatted from the inputs or the generator's draws.
  - Fixed number formatting.
  - UTF-8 with no BOM, LF line endings, and a final LF. Use `csv` with `lineterminator="\n"`, quoting only where needed (the supplied `Coordinates` and `LatestCoordinate` cells are quoted).
  - Pinned to Python 3.12, the instance's version and the tier 1 runner's.
- The data must read and decide:
  - One unit price per part across all its purchase order lines (`Value` = quantity × price, exact), so `plugins.unpriced(tables)` is `[]`.
  - Part, basket and supplier IDs, lowercased, match `[a-z0-9]+([.-][a-z0-9]+)*`.
  - Every lot has an `ExpirationDate`. Every shipment has a `ShipDate`. A delivered supply shipment has a `RequestedDeliveryDate`.
  - Every referenced order or line exists. Every delivered shipment line's purchase order has a `PlacedDate`. BOM `IsAlternate` is `0` or `1`. `PeriodLength` is a whole number above 0.
  - Each value is of a shape and vocabulary the supplied file's column already uses (see the Tasks).
- Folder:
  - The folder is created if it is missing.
  - If it holds any entry other than `manifest.json` and the 17 file names, that is a `ValueError` and nothing is written.
  - Otherwise the generator writes or rewrites its 18 files, so a rerun with the same inputs is harmless.
- `STEP = "second-dataset"` as a module-level string literal.
- Imports: the standard library only.
- Sibling for every new file (Rule 2): `backtest.py`, `test_backtest.py`, `OcuDocket.Ops.Backtest` and `ci/tier2/backtest.test.sh`.

**Never:**
- Edit any `src/OcuDocket/Rules/**` (bridge) file, `python/ocudocket/**` (core and engine, so DW-177 is not fixed by guarding `figures()`), `python/ocudocket_io/**`, or a held file.
- Commit a dataset under `data/` (21.2). Write anything under `expected/`. Do the install path, the install-tier test or the README part (21.3).
- Fetch over the network in a test. Use pip or a non-standard library (AR-5). Use an AI model or key (NFR-2). Write SQL or touch a product table.
- Write into the instance's durable folder (AD-12: nothing is created on an instance after its capture). The in-instance default output goes to the container's `/tmp`.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Generate | `["7", "2026-12-11", <new folder>]` | The folder holds `manifest.json` and the 17 files. The return value lists 17 `{file, table, rows}` entries, horizon `2027-01-31` | none |
| Same inputs twice | the same seed and date into two folders | identical file lists and bytes | none |
| Other seed | `"8"` instead of `"7"` | `purchaseOrders.csv`, `supplyShipments.csv`, `salesOrders.csv` and `productInventory.csv` differ | none |
| Rerun into the same folder | the folder holds only the generator's 18 names | rewritten, byte-identical | none |
| Foreign file | the folder holds `notes.txt` | nothing written | `ValueError` naming the folder and `notes.txt` |
| Bad seed | `"07"`, `"-1"`, `"x"`, `"1234567890"`, `""` | nothing written, folder not created | `ValueError` naming the seed |
| Bad date | `"2026-02-30"`, `"2026-1-5"`, `"1999-12-31"`, `"2100-01-01"` | nothing written | `ValueError` naming the date |
| Bad args | `[]`, 2 items, 4 items, a non-string item, not a list | nothing written | `ValueError`: three text arguments |
| In the instance | the host command with `"7","2026-12-11"` | The header line, then one `<file>: <rows> rows` line per file. The folder is byte-identical to the host run of the same inputs | none |
| In the instance, bad input | `Run("7","2026-02-30")` | one line `The generator could not run: <plain text naming 2026-02-30>` | the status text has no `ERROR #` prefix, and nothing is thrown |

</intent-contract>

## Code Map

- `python/ocudocket_tools/backtest.py` -- the sibling tool module: docstring shape, `STEP`, `main(args)` arg check, plain `ValueError` text.
- `python/ocudocket_tools/__init__.py` -- must stay empty (`python/tests/test_tree.py` pins it). The tool is found by name.
- `src/OcuDocket/Rules/Bridge.cls:34` `Tool(name, args, .result)`
  - Runs `ocudocket_tools.<name>.main(json args)` and returns `to_plain` of the result. A Python error comes back as a `%Status` with the text `ocudocket_tools.<name>:main failed: ValueError: <text>`.
  - Read-only. Adding a file changes the bridge digest, so the instance restarts after the copy, which a fresh stack does.
- `src/OcuDocket/Ops/Backtest.cls` -- the sibling `Result`/`Run` pair: the `FailureLine` parameter and `GetOneStatusText` (no `ERROR #`).
- `ci/tier2/backtest.test.sh` -- the sibling tier 2 script.
  - It runs a command verbatim in the stack folder (`ci/stack.sh info --name` gives `dir=`), with `env -u COMPOSE_FILE -u COMPOSE_PROJECT_NAME -u COMPOSE_PROFILES`.
  - It drives a session with `ci/stack.sh session --name <n> SC`.
  - It ends with `<name>_fails=<n>`.
- `python/ocudocket_io/manifest.py`
  - `load` requires only a non-empty `files` list of `{file, table, rows, loader}`. `source` is optional, so a generated manifest carries none.
  - `TABLE` and `LOADERS` hold the allowed values.
- `python/ocudocket_io/csv_files.py` `read(folder, files=None)` -- reads by the manifest. With `files` omitted it reads the same folder.
- `data/supplied/manifest.json`
  - It gives the 17 entries' order, `file`, `table`, `loader` and supplied row counts.
  - `bom.csv` is `LoadBOM`. All the others are `LoadData`.
- `python/tests/dataset_cache.py`
  - `load_folder()` is the cached supplied `load/` folder. Its header lines and value shapes are the layout truth the tier 1 test compares against.
  - `SUPPLIED` is the folder of `data/supplied`.
  - It needs `python3 -I ci/dataset.py fetch`, which `ci/tests/python-unit.test.sh` runs first.
- `python/tests/test_unpriced_part.py:30-40,100-110` -- how a tier 1 test calls the rules core.
  - Context: `{"dataset", "asOf", "horizon", "settings": {"minimum-days": "21"}}`.
  - Calls: `plugins.scan(steps)`, `plugins.detect(listed, tables, context, None)`, `plugins.unpriced(tables)`.
- `python/ocudocket/plugins.py:230` `detect`, `:165` `unpriced`, `:171` `_set_aside` -- the one-price rule (`engine/stock.py:91-112`). A lot or line that cannot be read raises `PluginError`.
- `python/ocudocket/engine/figures.py:86` `figures(tables, context)` -- indexes `SC_Data.SalesOrder`, `SalesOrderLine` and `SalesShipmentLine` directly (DW-177). Figure names come from supplier and basket IDs (`FIGURE_NAME`).
- The plug-ins' trigger conditions, for the data plan: `kinds/shipping_rule.py:53-61,168-182`, `kinds/stop_buying.py:53,92,105-124`, `kinds/order_short_parts.py:205-262`, `kinds/move_suppliers.py:79-107,193-215`, `kinds/short_today.py` with `engine/today.py:24-58`, `jobs/pack_first_list.py:73,140`, `jobs/remove_expired_stock.py:31,62`, `engine/need.py:31-74,180`, `engine/supply.py:124`, `engine/ordering.py:28-50`, `engine/deliveries.py:65,114-157`, `engine/sales.py:22,35,104,141`.
- `ci/readme.py:153` `tool_owners` -- a tool module with a literal `STEP` becomes a README owner (`generator`, step `second-dataset`). It has no markers and no `expected/` file, so nothing changes, but `test_readme_backtest.py` copies `ocudocket_tools/` into its temporary roots.
- `ci/steps.py:31` `STEPS` -- `second-dataset` is a valid step.
- `ci/tier.sh` -- finds `ci/tier2/*.test.sh` by glob, so no list is edited.
- `src/OcuDocket/Core/Config.cls` -- not used for the output folder (see Design Notes).

## Tasks & Acceptance

**Execution:**
- [ ] `python/ocudocket_tools/generator.py` (new).
  - Docstring: what it writes, the args, the determinism rule and the data plan in brief.
  - `STEP = "second-dataset"`.
  - The `LAYOUT` constant: an ordered tuple of `(file, table, loader, headers)`.
  - `horizon(snapshot)`.
  - A pure `generate(seed, snapshot)` that returns `{file: [row tuple]}`.
  - `write(folder, ...)`.
  - `main(args)`.
  - The data plan is in Design Notes. All the Always rules apply.
- [ ] `python/tests/test_generator.py` (new, tier 1), following the shape of `test_backtest.py`. Run it with seeds `"1"` and `"21"` at `2026-12-11` and seed `"5"` at `2027-03-03`, each into its own `tempfile.TemporaryDirectory()`.
  - Layout: the entries and order equal `data/supplied/manifest.json`'s `(file, table, loader)`. Every written header line equals the cached supplied file's header line.
  - Manifest: `manifest.load` and `csv_files.read(folder)` read the folder. Each `rows` equals the file's data rows. The keys and order are as stated, with no `source`. The horizon cases are `2026-12-11`→`2027-01-31`, `2027-01-31`→`2027-02-28`, `2026-11-30`→`2026-12-31` and `2024-12-31`→`2025-01-31`.
  - Determinism: two runs give byte-identical folders. Another seed and another date each change the four files in the matrix. Each file decodes as UTF-8, has no BOM, has no `\r` and ends in `\n`.
  - Shapes: for every column of every file, each generated value's kind (empty, integer, one-place decimal, two-place decimal, `YYYY-MM-DD`, `YYYY-MM-DD HH:MM:SS`, other) is one that the same column of the same supplied file uses. This keeps the files loadable by the product's loader in 21.3. For the columns `Status`, `Type`, `UoM`, `UnitOfMeasure`, `QuantityUOM`, `Currency`, `ValueCurrency`, `TransportMode`, `IsAlternate` and `Category`, the generated distinct values are a subset of the supplied ones.
  - Size: each table's rows are at least max(1, supplied//4) and at most supplied×2, where supplied is the `data/supplied/manifest.json` count.
  - Contract:
    - `STEP` is a string literal equal to `"second-dataset"`.
    - The matrix error rows hold: `ValueError` naming the value, and the folder not created or not written.
    - A rerun into the same folder is identical.
    - The result is plain: `to_plain(result) == result`, rows are `int`, and the result is the manifest's `files` without `loader`.
  - Source: the imports are a subset of the standard-library names the module needs, with no `ocudocket*`. There is no clock call (the same set as `test_backtest.test_the_tool_reads_no_clock`). There is no float constant and no call to `float`, `random()`, `uniform`, `gauss`, `uuid*` or `hash`.
- [ ] `python/tests/test_generator.py`, the rules-core class: for each test case, read the folder through `csv_files.read`.
  - `plugins.unpriced(tables) == []`.
  - `plugins.detect(plugins.scan(["0","1","2a","3"]), tables, context, None)` with `asOf` = the snapshot date and settings `{"minimum-days": "21"}` returns at least one candidate whose group is `kinds`.
  - The design target is that each of the five kinds (`shipping-rule`, `stop-buying`, `order-short-parts`, `move-suppliers`, `short-today`) raises at least one candidate for seeds `"1"` and `"21"` at `2026-12-11`.
    - If a kind cannot be made to fire without breaking another Always rule, the implement stage records it in this spec ("Decided in-stage", with the reason) and leaves it out of the assertion.
    - At least one kind must remain asserted.
  - DW-177: `engine.figures.figures(tables, context)` runs without error, and its result holds `sales.late-orders` and `sales.revenue.ordered`. This proves the generated dataset has the SalesOrder, SalesOrderLine and SalesShipmentLine tables.
- [ ] `src/OcuDocket/Ops/Generator.cls` (new, extends `%RegisteredObject`; sibling `OcuDocket.Ops.Backtest`).
  - `Folder(seed, snapshotDate)` returns `/tmp/ocudocket-generated/<seed>-<snapshotDate>/`, normalized.
  - `Result(seed, snapshotDate, folder = "", Output result) As %Status` calls `##class(OcuDocket.Rules.Bridge).Tool("generator", [seed, snapshotDate, folder or Folder(...)], .result)`.
  - `Run(seed, snapshotDate, folder = "")` prints `The generated dataset for seed <seed> and snapshot date <date> is in <folder>`, then `<file>: <rows> rows` per file in manifest order. On error it prints the one line `FailureLine` and the `GetOneStatusText`, and throws nothing.
  - Read the pre-write checklist first.
- [ ] `ci/tier2/generator.test.sh` (new; sibling `ci/tier2/backtest.test.sh`).
  - The one host command, held in the script: `docker compose exec -T iris iris session IRIS -U SC '##class(OcuDocket.Ops.Generator).Run("7","2026-12-11")'`.
  - (a) Run verbatim in the stack folder, it prints the header line naming the folder, then 17 `<file>: <rows> rows` lines whose files and rows equal the copied manifest.
  - (b) `docker compose cp iris:<that folder> <tmp>/instance` in the stack folder is byte-identical (`diff -r`) to the host generator's output for the same inputs, run with the Python 3.12 that `python-unit.test.sh` picks, under `python/`.
  - (c) `Run("7","2026-02-30")` through `ci/stack.sh session --name <n> SC` prints exactly one `The generator could not run: ` line. Its text is plain (no `ERROR #`) and names `2026-02-30`.
  - It ends with `generator_fails=<n>`. It may delete its own `mktemp` folder in a trap, as other `ci/` scripts do.

**Acceptance Criteria:**
- Given seed `"7"` and snapshot date `2026-12-11`, when `generator.main` runs into a new folder, then the folder holds the supplied layout's 17 files with the supplied file names and header lines, plus a manifest with name, snapshot date, horizon, files and row counts that `ocudocket_io.csv_files.read` reads with no error, using only the standard library (AR-33, AR-5).
- Given the same seed and snapshot date, when the generator runs twice, then the two folders are byte-identical, and a different seed gives different files (tier 1).
- Given a throwaway stack, when the host command runs, then the generator runs in the instance's Embedded Python through `OcuDocket.Rules.Bridge.Tool`, and its folder, copied out with `docker compose cp`, is byte-identical to the host run of the same inputs. No file under `src/OcuDocket/Rules/` changes (`git diff --stat 87fa93c29b675e603b0266da242179c857daf6bc -- src/OcuDocket/Rules`, the HEAD at planning, is empty).
- Integration (Rule 1): given a generated folder, when the rules core reads it through `ocudocket_io.csv_files` and `ocudocket.plugins.detect` runs over steps 0, 1, 2a and 3, then it returns at least one decision, sets no part aside, and `engine.figures.figures` gives its sales figures (DW-177).

### Review Findings

Code review 2026-12-13 (full, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 35 rows: 15 rows in 12 entries after grouping, 20 rows rejected). Every entry is in-story, fix-risk low.

- [x] [Review][Patch] (medium) Part names hold a comma, so `products.csv` gets quoted cells mid-row, which no supplied file has; the product's loader (deployed, no source) is unproven on them for 21.3 (acceptance-auditor) [python/ocudocket_tools/generator.py:339]
- [x] [Review][Patch] (medium) Tier 2 (c) keeps only the `could not run` line, so an IRIS error thrown after it ("nothing is thrown") passes unseen (verification-gap) [ci/tier2/generator.test.sh:108]
- [x] [Review][Patch] (low) `Run`/`Result` have no default for the seed and the date, so `Run("7")` throws `<UNDEFINED>` instead of the one plain line (blind-hunter+edge-case-hunter) [src/OcuDocket/Ops/Generator.cls:23,36]
- [x] [Review][Patch] (low) A relative folder given to `Run` is used as given: it lands in the process's working folder and the header prints the bare relative name (blind-hunter+edge-case-hunter) [src/OcuDocket/Ops/Generator.cls:26]
- [x] [Review][Patch] (low) The `ValueError` texts put the raw value in unquoted: a trailing space is invisible and a line break splits `Run`'s one failure line (blind-hunter+edge-case-hunter) [python/ocudocket_tools/generator.py:700,708,710,721,731]
- [x] [Review][Patch] (low) Tier 2 does not check that a refused run creates no folder in the container (blind-hunter) [ci/tier2/generator.test.sh:108]
- [x] [Review][Patch] (low) A `PartialShip` sales order can be placed after its shipment left (about 0.8 rows a dataset; seed 7 has two; the supplied files have none) (blind-hunter) [python/ocudocket_tools/generator.py:672]
- [x] [Review][Patch] (low) A sales shipment's `CommittedDeliveryDate` is drawn again instead of being its order's (80% differ for seed 7; the supplied files always match) (blind-hunter) [python/ocudocket_tools/generator.py:634]
- [x] [Review][Patch] (low) No `mutation:` line for tier 2 (d) or for the manifest's horizon (AC 1) (verification-gap) [spec ## Verification]
- [x] [Review][Patch] (low) The tier 2 header comment says the script writes only the seed-and-date folder; (d) writes another (blind-hunter) [ci/tier2/generator.test.sh:2]
- [x] [Review][Patch] (low) Two blank lines inside `class Manifest` (blind-hunter) [python/tests/test_generator.py:160]
- [x] [Review][Patch] (low) The method name `catalogue` is a British spelling in a public file (reviewer) [python/ocudocket_tools/generator.py:356,687]

**Rejected:**
- acceptance-auditor, low: the Design Notes say the threshold IDs are UUID-shaped; the code writes the supplied shape `LOC-WARE-001_PARTnnn`. The code is right; the fix is a spec edit (for the lead).
- acceptance-auditor, low: the demand plan is 4 weekly rows then fortnightly (the data plan says weekly). `PeriodLength` stays a whole number above 0, and the fortnightly rows keep the table under twice the supplied rows for every date; the module docstring states it. The fix is a spec edit.
- acceptance-auditor, low: "far" lots expire 120 to 420 days on, not "about S-20 to S+60". They are the covered parts' stock that outlasts the horizon; moving them inside it would change which kinds fire. Cosmetic.
- acceptance-auditor, low: `Open` sales orders are due up to S+25, short of the horizon. No rule reads that gap, and the fix moves the random stream. Cosmetic.
- acceptance-auditor, false: AD-4. `need` in `demand()` is a sizing estimate for the data, never written or shown; AD-4 governs a quantity a tool reports, and the tool may import no `ocudocket` module.
- acceptance-auditor, false: location names repeat the supplied ones. They are the location IDs (`LOC-CUST-n`, `SUP-000n`), which the supplied file also uses as names.
- acceptance-auditor, low: `main` takes a tuple. The bridge passes a list; the back-test tool does the same.
- verification-gap, low: `quantity * price == value` is a round trip. The one-price `setdefault` check pins the rule (recorded mutation); the line is redundant, not a false pin.
- verification-gap, false: two-run comparisons with no non-empty guard. An unwritten folder raises in `read_bytes`, and `test_the_folder_holds_the_manifest_and_the_17_files_only` checks the fixtures.
- verification-gap, low: seven tests read the host cache of the supplied dataset. `python-unit.test.sh` fetches it first, a missing cache fails loudly, and other tier 1 tests do the same.
- verification-gap, low (twice): the spec's threshold-ID note and its "35 tests" are stale. Spec edits; the QA line records 38.
- edge-case-hunter, low: a symlink with an allowed name is followed. The folder is the caller's own; the fix is a new guard (also rejected by the first review).
- edge-case-hunter, low: `write` is not atomic, and two runs into one folder interleave. A rerun rewrites all 18 files; nothing runs two at once.
- edge-case-hunter, low: a folder holding another dataset's 18 names is rewritten. That is the Always rule ("Otherwise the generator writes or rewrites its 18 files"); `data/supplied/` also holds `LICENSE`, so it is refused.
- blind-hunter, low: the rules-core test asserts kinds only and has no seed 7. The spec asks for kinds; the implement sweep measured seed 7.
- blind-hunter, low: the 300-seed name sweep builds whole datasets (about 6.6 s). Building `master()` alone would tie the test to a private class.
- blind-hunter, low: location coordinates do not match the state. No OcuDocket view reads a coordinate, and a fix needs a coordinate per place.
- blind-hunter, low: a 170-column comment line, and `assertGreaterEqual(len(decisions), 1)` beside the set check. Style; the second states AC 4's "at least one".

**Outcome:** all 12 patches applied; story `done` (no high; both mediums fixed). Ledger: none. DW-177's pin holds: `Layout` pins the three sales tables in `LAYOUT` (the recorded drop-`SalesOrder` mutation) and `RulesCore` runs `figures()` over every case.
- Patched files: `python/ocudocket_tools/generator.py` (part names `Flavor Form N unit`; the sales shipment takes its order's committed date; a `PartialShip` order is placed before its shipment left; `%r` values in the error texts; `catalog`), `python/tests/test_generator.py` (a `quoted` cell kind; a date-order and committed-date test; the `%r` texts; a blank line), `src/OcuDocket/Ops/Generator.cls` (`= ""` defaults; a given folder normalized), `ci/tier2/generator.test.sh` (header comment; (c) also checks no IRIS error, no header and no folder; new (e) and (f)).
- The committed-date patch moves the random stream in the sales step, so the "Measured" sales rows are now: seed 1, 11,145 rows in all (salesOrders 1404, salesOrderLines 2818, salesShipments 1220, salesShipmentLines 2409); seed 21, 11,369 (1441, 2882, 1249, 2470). The other tables are unchanged.
- Re-measured after the patches: seeds 0 to 399 at 2026-12-11, seed 7 at 11 dates (2000-01-01, 2099-12-31, 2024-12-31, 2026-11-30, 2026-12-14, 2026-12-31, 2027-01-31, 2027-03-03, 2028-02-29, 2030-06-15, 2045-09-01) and seeds 1, 21 and 5 at 2027-03-03: all five kinds raise a decision, `unpriced` is `[]`, and no order is placed after its shipment or a sales shipment's committed date differs from its order's.
- Runs: `test_generator.py` OK (39 tests); `ci/tests/python-unit.test.sh` PASS (1783 tests); `ci/static-checks.sh` rc=0; tier 2 `generator_fails=0` on a fresh stack, twice; the stacks are down and `docker compose ls -a | grep ocd-epic-21` is empty. `git diff --stat` against `197a77be` and `87fa93c2` for `src/OcuDocket/Rules`, `python/ocudocket` and `python/ocudocket_io` is empty.
- For the lead (spec edits, not findings): the Design Notes' threshold-ID note (UUID-shaped) is stale, as are the Auto Run Result's "35 tests" and the data plan's "weekly" demand rows (the code writes 4 weekly rows, then fortnightly ones).

## Spec Change Log

- 2026-12-13 (lead, after code review): stale text superseded by the code and the Review Findings: threshold IDs have the supplied shape `LOC-WARE-001_PARTnnn` (not UUID-shaped); the tier 1 suite has 39 tests (the Auto Run Result says 35); demand rows are 4 weekly rows then fortnightly ones; the sales row counts changed with the committed-date fix (seed 1: 11,145 rows; seed 21: 11,369).

## Review Triage Log

### 2026-12-13 - Review pass
- verdicts: 25 findings - high 0, medium 4, low 20, false 0, maybe-false 0 (the intent audit is a descriptive report, logged as one row)
- findings:
  - Blind: `[low]` `patch` tier 2 read the manifest with a bare `python3` - now `"$py"`.
  - Blind: `[low]` `reject` tier 2 stops at (a)/(b) before (c) - a copy failure already reports a failure; (c) is independent only in a broken stack.
  - Blind: `[medium]` `patch` the environment guard matched a bare `environ` only - now rejects `os.environ`, `urandom`, `getpid` and the `secrets`, `locale`, `socket` imports (mutation `ENV = os.environ` red).
  - Blind: `[low]` `reject` data-plan docstring claims (supplier punctuality, BOM sizes, lot counts) not individually asserted - not an AC; the five-kind assertion pins their effect.
  - Blind: `[low]` `patch` docstring said 120 days; the code uses 20 to 145 - docstring corrected.
  - Blind: `[low]` `reject` loop variable `number` reused as a line number - works, no named harm.
  - Blind: `[low]` `reject` `write` is not atomic - a rerun rewrites all 18 files; no normal path reaches a crash.
  - Blind: `[low]` `reject` multi-line Bridge text could break the one-line failure - the tool's own errors are one line; Bridge text is the tested shape.
  - Blind: `[low]` `reject` no `%UnitTest` class for `Ops.Generator` - the spec names tier 2 as its test.
  - Verification-gap: `[low]` `patch` hash-seed test - subprocess test with two `PYTHONHASHSEED` values added (mutation `hash(seed)` red).
  - Verification-gap: `[medium]` `patch` the default folder asserted by nothing - tier 2 (a) now compares the exact header (mutation `Folder` changed, red).
  - Verification-gap: `[low]` `patch` custom `folder` argument never run - tier 2 (d) added.
  - Verification-gap: `[medium]` `patch` rerun test could not tell rewrite from no-op - test with seed 8 then seed 1 into one folder added (mutation skip-existing red).
  - Verification-gap other: `[low]` `patch` missing mutation lines (stdlib-only, tier 2 (b)) - observed and recorded; the `Rules/` diff is a command, not a test.
  - Verification-gap other: `[low]` `reject` tautological header in (a) - now a literal, so patched with the folder finding above.
  - Verification-gap other: `[low]` `reject` source-text tests and empty-subject guards - the behavior tests cover the same ground; no named harm.
  - Edge: `[medium]` `patch` seeds 109, 112, 184 and 299 produced the supplied name `Cranberry Granola Bars (6 ct)` - part names are now `Flavor Form, N unit`, which no supplied name has; a 300-seed test pins it (mutation red).
  - Edge: `[low]` `reject` non-atomic `write` (duplicate of the blind finding).
  - Edge: `[low]` `reject` two concurrent runs into the same folder - nothing runs two at once; no reachable harm.
  - Edge: `[low]` `reject` symlinked folder or file names - the folder is the caller's own and the tool creates it.
  - Edge: `[low]` `reject` newline in error text (duplicate of the blind finding).
  - Edge: `[low]` `reject` `Bridge.Tool` returning OK with no result object - the bridge always returns the object on OK.
  - Edge: `[low]` `reject` last demand bucket may pass the horizon - the supplied demand plan does the same; whole units are kept.
  - Edge: `[low]` `reject` bare `python3` in tier 2 (duplicate of the first row).
  - Intent: `[none]` `reject` descriptive report: the diff implements the two-surface reading; the unit test class and documented command are 21.3's (the spec's later stories), not this diff's.

## Design Notes

**AC 1 outcome (bonus re-read, SM-C3): done, no code.**
- The lead re-read FR-39 against the published definition, "Create your own dataset and use it as input to your application" (U-64, 2026-12-04). The definition asks nothing FR-39 lacks. It made 21.2's reviewed expected answers and 21.3's figure comparison on the second dataset unnecessary.
- The owner chose option B (inbox U-238, answered 2026-12-13T12:32:33Z#727, via the Contest Planner):
  - 21.1 is unchanged.
  - FR-39, SM-C3, AR-103 and the 21.2/21.3 blocks are amended (`[AMENDED 2026-12-13, U-238 ...]`).
- The record of this is the cycle log entry `ac1_bonus_reread` and the inbox answer, not a test.
- The gate "Epics 12 to 19 are merged" holds on this branch.

**Governing ADs:**
- AD-1: a tool in `ocudocket_tools`, reached only through `Rules.Bridge`; no pip; `ci/layers.py` stays green.
- AD-2: new files found by convention (the tool by name, the tier 2 script by glob, the README tool owner by `STEP`); no list is edited.
- AD-3: no clock. The seed and the snapshot date are the only inputs, and the as-of default stays an install value.
- AD-4: the generator works out no PRD quantity. The test takes `detect` and `figures` from the engine.
- AD-12: a dataset is a folder with a manifest (name, snapshot date, horizon, files, row counts). Nothing is written into the instance's durable folder.
- AD-21: no `expected/` file.
- AD-22: tier 1 has no instance; the tier 2 script runs on a `ci/stack.sh` stack.
- AD-23: `STEP = "second-dataset"`; one throwaway stack.

**Data plan.** These targets hold for any seed; the seed varies the counts, quantities, prices, dates and reliabilities within them. The snapshot date is S, and the window runs from S through the horizon. The supplied files' formats are kept: `StartDate`, `ShipDate`, `ETA`, `DeliveryDate` and `RequestedDeliveryDate` are `YYYY-MM-DD 09:00:00` on shipments and the demand plan, and `YYYY-MM-DD` on orders. `ExpirationDate` is `YYYY-MM-DD HH:MM:00`.
- Master data:
  - 6 suppliers `SUP-0001`..`SUP-0006`. Two are unreliable (on time below 75%). The others are reliable (90% or more).
  - 3 carriers and 10 customers.
  - Locations: `LOC-WARE-001`, `LOC-CUST-1`..`10`, and the supplier IDs.
  - 8 baskets `PROD001`..`PROD008` (`Product`, `Gift Basket`) and 16 parts `PART001`..`PART016` (`Part`). `PART016` is `Packaging` and is in every basket.
  - BOM: 3 to 6 parts per basket, quantities 1 to 4, `IsAlternate` `0`.
  - One threshold per part.
  - Names are made from fixed word lists by the seed. No supplied name is copied.
- Lots: 4 to 8 per part, whole quantities. At least one lot has expired before S. At least one expires in S+22..S+28. Expiries spread from about S−20 to S+60. A few parts are thin and the rest well covered.
- Purchases:
  - History of about 120 days: `Closed`/`FullShip` orders with `PlacedDate` and delivered shipments whose `DeliveryDate − RequestedDeliveryDate` follows each supplier's reliability.
  - A few `PartialShip`/`FullShip` orders with `Shipped` shipments on the way (no `DeliveryDate`).
  - `Open` orders placed in the week before S, with `RequestShipDate` after S and no shipment line. Some are for a covered part (stop-buying), and some are from an unreliable supplier (move-suppliers).
  - Every order has a `RequestShipDate` and a `RequestedDeliveryDate`. Lines carry no dates of their own, as in the supplied files.
- Demand: weekly `DemandPlan` rows per basket from the Monday before S through the horizon. They are sized so that at least one thin part runs short after the order lead time (order-short-parts).
- Sales:
  - History orders that are `Closed`, with shipment lines of quantity above 0 and `Delivered` sales shipments.
  - `Open`/`PartialShip` orders due from S−7 through the horizon. Some are due on or before S and need more of a thin part than its lots shippable at 21 days (short-today).
  - `Shipped` sales shipments in transit.
- shipping-rule: lots that expire inside the window, where need would use them under a looser minimum-days, plus at least one lot expiring after S+21.

**Decided in-stage:**
- The headers' one source is `generator.LAYOUT`. The tier 1 test compares it with the cached supplied files, which several other tier 1 tests already use (`dataset_cache.load_folder()`). The generator can't read the supplied files at run time, because they aren't in the instance unless they were fetched.
- No `source`/`sha256` in the generated manifest: `ocudocket_io.manifest.load` and `OcuDocket.Product.Dataset.IsManifest` don't require them. The `generator` block records the seed for 21.2 and 21.3.
- The in-instance output folder is `/tmp/ocudocket-generated/<seed>-<date>/` in the container, outside the durable folder (AD-12), so the saved copy is untouched and the folder goes with the container. The host copies it out with `docker compose cp iris:<folder> <host folder>`. The run's first line names the folder.
  - There is no bind mount, because that would change `docker-compose.yml`.
  - There is no wrapper script: the one host command is the back-test's `docker compose exec ... iris session ... Run(...)` pattern. 21.3 writes its README text.
- The seed is limited to 1 to 9 digits and the date to 2000 through 2099, so no absurd date reaches the engine (compare DW-137's asOf before 1840).
- The folder rule (foreign entries refuse; the generator's own names are rewritten) keeps reruns harmless and never removes or overwrites a file it did not write.
- Measured (Python 3.12, `plugins.detect` over steps 0, 1, 2a and 3 at minimum days 21, folders read through `csv_files.read`). All five kinds raise a decision for both test seeds, and for seed 5 at 2027-03-03, so no kind is left out of the assertion. No part is set aside (`plugins.unpriced` is `[]`), and the two jobs (pack-first-list, remove-expired-stock) are raised too.
  - Seed 1, 2026-12-11 (horizon 2027-01-31): 11,094 rows in all. Rows by file: carriers 3, customers 10, demandPlan 48, inventoryThresholds 16, locations 17, productInventory 79, products 24, purchaseOrderLines 969, purchaseOrders 612, salesOrderLines 2789, salesOrders 1382, salesShipmentLines 2409, salesShipments 1220, suppliers 6, supplyShipmentLines 906, supplyShipments 566, bom 38. Decisions: shipping-rule 1, stop-buying 1, order-short-parts 1, move-suppliers 1, short-today 1 (part PART015).
  - Seed 21, 2026-12-11 (horizon 2027-01-31): 11,327 rows in all. Rows by file: carriers 3, customers 10, demandPlan 48, inventoryThresholds 16, locations 17, productInventory 84, products 24, purchaseOrderLines 981, purchaseOrders 619, salesOrderLines 2847, salesOrders 1431, salesShipmentLines 2473, salesShipments 1249, suppliers 6, supplyShipmentLines 916, supplyShipments 572, bom 31. Decisions: one each of the same five (short-today for PART011).
  - Beyond the test cases: a sweep of seeds 0 to 399 at 2026-12-11 and seed 7 at 11 other dates (2000-01-01, 2099-12-31, a Jan 31, a Dec 31, a Feb 29, and others) raised all five kinds every time, with no error. Seeds 0 to 2999 generate without error.
- The tier 1 test asserts all five kinds for each of its three cases, because they all fire.
- `generator.horizon(snapshot)` takes and returns a `datetime.date`. `write(folder, seed, snapshot)` takes the seed as text and the snapshot as a date. `generate(seed, snapshot)` takes the same, and returns `{file: [row tuple]}`.
- Part roles are drawn from the seed: one part short today (a few shippable units, 12 or more due order lines for its baskets), one part that holds less than half its need (runs short later), three parts with a lot that expires 22 to 28 days after the snapshot date, and the rest covered at 1.5 times their need. The first two covered parts belong to the two unreliable suppliers, so open orders for them can be stopped and moved.
- `inventoryThresholds.csv` holds one row for each of the 16 parts and none for the baskets (the plan says one threshold per part), so 16 rows against the supplied 24. The IDs are UUID-shaped text from the generator's own draws.
- New console text (this story's only text):
  - `The generated dataset for seed <seed> and snapshot date <date> is in <folder>`
  - `<file>: <rows> rows`
  - `The generator could not run: <text>`

**Rule 17, ledger inbox:** DW-177 is addressed by the rules-core Tasks item. The generated dataset always has SalesOrder, SalesOrderLine and SalesShipmentLine, and the tier 1 test runs `figures()` over it. `figures()` itself is not guarded, because the engine is out of bounds and no dataset of ours lacks those tables.

**Rule 1/2:**
- Integration ACs: consumer `OcuDocket.Ops.Generator` reads the tool through `Bridge.Tool` (tier 2 script). The rules core reads the folder through `ocudocket_io.csv_files`, and `detect` gives decisions (tier 1).
- Consumed-by:
  - Story 21.2 commits one generated folder under `data/`.
  - Story 21.3 installs it, and its install-tier test runs `Ops.Generator` in the instance and compares the folder with the committed one.
- Consumes: Story 1.10 `Bridge.Tool`, `ocudocket_io.manifest`/`csv_files`, and `ocudocket.plugins`/`engine.figures` (tests only).

**For later stories (no change here):**
- 21.2: `ci/static-checks.sh` (`git tracks and keeps no CSV file under data/`) and `ci/release-check.sh` (no CSV under the tree's `data/`) fail on a committed generated dataset as written.
- 21.2: DW-602 cannot arise by construction (one price per part).
- 21.2: of U-209's limits, every generated order has its own dates. Part-shipped lines exist only on `PartialShip` orders, so 21.2 must check that limit.
- 21.3: `OcuDocket.Product.Dataset` fetches by `source` (`dataset_fetch.validate` refuses a manifest without it), so the install path needs a way to take files that are already present.

**Needs planning change (lead; not blocking 21.1):** the spine's AD-21 still says "Check (c): the second dataset's figures are compared with its files under `expected/`, which a person has reviewed once (S-7)". U-238 removed that from FR-39 and the 21.2/21.3 blocks, but not from the spine (Rule 20).

**Footprint:**
- In the epic's footprint: `python/ocudocket_tools/generator.py`, `python/tests/test_generator.py`.
- Footprint extensions (new files, not held): `src/OcuDocket/Ops/Generator.cls`, `ci/tier2/generator.test.sh` (a new file in Epic 33's `ci/**` area).
- No held file is edited, and no held-file grant is needed. `module.xml` and `package-files.test.sh` copy `python/ocudocket_tools/` whole, and `ci/tier.sh` globs `ci/tier2/`.

## Verification

Run every `ci/` script with `TMPDIR` and `OCD_STACK_ROOT` set to the implementing session's scratchpad, and name its files `e21-*`. Each command is its own foreground call with `timeout: 600000`. `PY` is `python3.12` (else a `python3` that is 3.12).

**Commands:**
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 $PY -I -B -m unittest discover -s tests -t . -p 'test_generator.py'` -- expected: OK. Under 60 s on the development host.
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 $PY -I -B -m unittest discover -s tests -t . -p 'test_tree.py'` and the same with `-p 'test_readme_backtest.py'` -- expected: OK (the tool package and the README tool owners).
- (loop) `python3 -I ci/layers.py check && python3 -I ci/clock.py check && python3 -I ci/readme.py check` -- expected: no FAIL.
- (once) `bash ci/tests/python-unit.test.sh > "$SCRATCH/e21-1-python-unit.log" 2>&1; echo rc=$?; grep -E 'FAIL|ERROR:' "$SCRATCH/e21-1-python-unit.log"` -- expected: rc=0 and PASS. Note any known flake (DW-578) by name, without fixing it.
- (once) `bash ci/static-checks.sh > "$SCRATCH/e21-1-static.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (once) `docker compose ls -a | grep ocd-epic-21` is empty. Then `TMPDIR=$SCRATCH OCD_STACK_ROOT=$SCRATCH bash ci/stack.sh up --name e211` (with `OCD_STACK_CAP=8` only if it refuses at the cap) -- expected: `attempt=1`.
- (once) `OCD_TIER_STACK=e211 OCD_TIER_URL=<the url= value that up printed> OCD_TIER_ROOT=~/git/contests/contest-50/OcuDocket/.worktrees/epic-21 bash ci/tier2/generator.test.sh` -- expected: `generator_fails=0`.
- (once) `bash ci/stack.sh down --name e211`. Then `docker compose ls -a | grep ocd-epic-21` is empty.
- (once) `git diff --stat 87fa93c29b675e603b0266da242179c857daf6bc -- src/OcuDocket/Rules python/ocudocket python/ocudocket_io` -- expected: empty.

**Shared surfaces:**
- `python/ocudocket_tools/`:
  - `test_tree.py` pins its empty `__init__`.
  - The bridge digest covers it, so a running instance must restart after the copy.
  - `ci/readme.py` tool owners: `generator` becomes an owner with step `second-dataset`, no markers and no `expected/` file. `test_readme_backtest.py` copies the package into its temporary roots.
- The tier 2 script set: the `ci/tier.sh` glob and the tier 2 CI job's time.
- No `expected/` list, `FigureGateTest` pin, seam (`ci/seams.txt`), step list or release-tree list changes.
- Every test added or changed passes on a fresh environment, in either order. Each tier 1 case uses its own temporary folder, and the tier 2 script uses its own `mktemp` folder and a rerun-safe container folder.

**Planned mutations (Rule 19; record the observed result as `mutation: ... → ...`):**
- AC 1: drop the last header of `salesShipments.csv` in `LAYOUT` → `test_generator` layout red. Drop the `SC_Data.SalesOrder` entry → layout and DW-177 tests red.
- AC 2: `random.Random(int(seed))` → `random.Random()` → determinism red. Ignore the seed (`Random(0)`) → other-seed red. Write `\r\n` → LF test red.
- AC 3: in the stack's class only, change the tool name `"generator"` → `"generatr"` in `Ops.Generator.Result` → tier 2 (a) and (b) red. Change `FailureLine` → (c) red. The tree's class stays unchanged.
- AC 4: generate no `Open`/`PartialShip` sales order, no demand and no open purchase order → the rules-core test red. Give one part a second price on one line → `unpriced == []` red.
- After each mutation: revert, then check that `git status --short` and `git diff --stat` are unchanged.

**Observed mutations (Rule 19; each applied, run, reverted; `git status --short` and `git diff --stat` unchanged after each):**
- mutation: dropped the last header (`LatestCoordinate`) of `salesShipments.csv` in `LAYOUT` -> `Layout.test_every_header_line_is_the_supplied_files`, `Shapes.test_every_column_holds_only_kinds_the_supplied_column_holds` and `Manifest.test_the_readers_take_the_folder_and_each_count_is_the_files_data_rows` red (7 failures in all)
- mutation: dropped the `SC_Data.SalesOrder` entry from `LAYOUT` (its rows kept in memory) -> `Layout.test_the_layout_is_the_supplied_manifests_files_in_order`, `Layout.test_every_header_line_is_the_supplied_files`, `RulesCore.test_no_part_is_set_aside_and_every_decision_is_raised` and `RulesCore.test_the_sales_figures_are_worked_over_the_generated_tables` red (plus the shape, size, vocabulary and reference tests; 2 failures and 21 errors)
- mutation: `random.Random(int(seed))` -> `random.Random()` -> `Determinism.test_two_runs_give_identical_folders`, `Determinism.test_a_rerun_into_the_same_folder_is_identical` and `Source.test_the_only_source_of_choice_is_one_seeded_random_instance` red
- mutation: `random.Random(int(seed))` -> `random.Random(0)` -> `Determinism.test_another_seed_and_another_date_change_the_four_files` and `Source.test_the_only_source_of_choice_is_one_seeded_random_instance` red
- mutation: `lineterminator="\n"` -> `"\r\n"` -> `Determinism.test_each_file_is_utf8_with_no_bom_no_cr_and_a_final_lf` and `Layout.test_every_header_line_is_the_supplied_files` red
- mutation: no open purchase orders, no demand rows, no `PartialShip` sales orders and no due `Open` sales orders for the short-today part -> `RulesCore.test_no_part_is_set_aside_and_every_decision_is_raised`, `RulesCore.test_the_sales_figures_are_worked_over_the_generated_tables`, `Shapes.test_each_table_is_between_a_quarter_and_double_the_supplied_rows` and `Rows.test_the_dates_stay_in_the_story_around_the_snapshot_date` red
- mutation: part PART001's purchase order line value plus 1 (a second price) -> `Rows.test_each_part_has_one_unit_price_and_a_value_that_is_quantity_times_price` and `RulesCore.test_no_part_is_set_aside_and_every_decision_is_raised` red
- mutation: in the stack's copy of `OcuDocket.Ops.Generator` only, `"generator"` -> `"generatr"` in `Result` -> `ci/tier2/generator.test.sh` (a) red (`The generator could not run: ... No module named 'ocudocket_tools.generatr'`); the script stops there, so (b) is not reached. Class put back, tier 2 green again.
- mutation: in the stack's copy only, `FailureLine` `The generator could not run: ` -> `The generator failed: ` -> tier 2 (c) red (`the failure line was: none`); (a) and (b) stay green. Class put back, tier 2 green again (`generator_fails=0`). The tree's class was never changed.
- mutation: part names back to the `Flavor Form (N unit)` shape (the supplied products' shape) -> `Manifest.test_no_seed_gives_a_part_or_basket_the_name_of_a_supplied_product` red (seed 109 and others)
- mutation: `random.Random(int(seed))` -> `random.Random(hash(seed))` -> `Determinism.test_the_bytes_do_not_depend_on_the_string_hash_seed` red (plus the two source tests)
- mutation: `write` skips a file that already exists -> `Determinism.test_a_rerun_with_other_inputs_rewrites_every_file` red
- mutation: `ENV = os.environ` added to the module -> `Source.test_the_tool_has_no_float_and_no_random_float_uuid_or_hash` red
- mutation: `import zlib` (standard library, not needed) added -> `Source.test_the_tool_imports_only_the_standard_library_it_needs` red
- mutation: on the host tree only, `random.Random(int(seed) + 1)` -> tier 2 (b) red (the instance's folder differs from the host run; (a), (c), (d) stay green); the tree was restored byte-identical
- mutation: in the stack's copy only, `Folder` returns `/tmp/ocudocket-generated-x/...` -> tier 2 (a) red (the first line is not the default folder's header); the class was put back from the tree and tier 2 is green again. The tree's class was never changed.
- (QA) test files: `python/tests/test_generator.py` gains 3 tests (35 to 38): `Rows.test_every_id_is_unique_and_every_foreign_key_names_a_row_that_exists`, `Main.test_the_seed_and_the_date_are_checked_before_the_folder_is_looked_at` and `Main.test_an_empty_folder_argument_is_a_value_error_and_writes_nothing`. No new file.
- (QA) mutation: `purchaseOrders.csv` supplier ID of every order made `SUP-000Nx` (a supplier that does not exist; AC 4, "every referenced row exists") -> `Rows.test_every_id_is_unique_and_every_foreign_key_names_a_row_that_exists` red (and `RulesCore.test_no_part_is_set_aside_and_every_decision_is_raised`); the tree was restored byte-identical
- (QA) mutation: `main` looks at the folder (`_foreign`) before it checks the seed and the date (matrix: "checked before the folder is touched") -> `Main.test_the_seed_and_the_date_are_checked_before_the_folder_is_looked_at` red (also `test_a_folder_with_a_foreign_entry_is_refused_and_left_alone` and `test_main_takes_three_text_arguments`)
- (QA) mutation: the empty-folder check removed from `_check` -> `Main.test_an_empty_folder_argument_is_a_value_error_and_writes_nothing` red (a FileNotFoundError instead of a ValueError)
- No mutation line for AC 3's "no file under `src/OcuDocket/Rules/` changes": it is the (once) `git diff --stat` command, which is empty.
- (CR) mutation: `horizon` returns the last day of the snapshot date's own month (AC 1, the manifest's horizon) -> `Layout.test_the_horizon_is_the_last_day_of_the_month_after` (4 cases) and `Main.test_a_new_folder_is_made_and_the_result_lists_the_17_files` red
- (CR) mutation: part names back to `Flavor Form, N unit` (a comma) -> `Shapes.test_every_column_holds_only_kinds_the_supplied_column_holds` red (the Name cell is `quoted`, a kind the supplied column never holds)
- (CR) mutation: the `PartialShip` sales order placed from `min(self.today, ship)` again -> `Rows.test_an_order_is_placed_before_it_ships_and_a_sales_shipment_keeps_its_orders_committed_date` red in all three cases (placed 2026-12-09, shipped 2026-12-08)
- (CR) mutation: the sales shipment's `CommittedDeliveryDate` drawn again -> the same test red in all three cases
- (CR) mutation: the seed's error text back to `%s` -> `Main.test_a_bad_seed_names_the_seed_and_writes_nothing` (8 cases) and `Main.test_the_seed_and_the_date_are_checked_before_the_folder_is_looked_at` red
- (CR) mutation: in the stack's copy only, `Result` always takes `Folder(seed, snapshotDate)` -> tier 2 (d) and (f) red
- (CR) mutation: stack copy, no `= ""` defaults on `Run` and `Result` -> tier 2 (e) red (`<UNDEFINED>Run+1^OcuDocket.Ops.Generator.1 *snapshotDate`)
- (CR) mutation: stack copy, the `NormalizeDirectory` of a given folder removed -> tier 2 (f) red (the header names `ocudocket-generator-relative`)
- (CR) mutation: stack copy, `Set last = result.folder` after the If/Else of `Run` -> tier 2 (c) "no IRIS error" red (`<INVALID OREF>Run+13^OcuDocket.Ops.Generator.1`) and (e) red, while the one-line check of (c) stayed green
- (CR) mutation: stack copy, `Do ##class(%File).CreateDirectoryChain(folder)` in `Result` before the tool runs -> tier 2 (c) "makes no folder" red
- (CR) The tree was restored byte-identical after each tier 1 mutation (`cmp` against a copy); the stack mutations changed only the stack `e211`, which was then torn down, and tier 2 ran green on a fresh stack `e212` (`generator_fails=0`, twice).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `generator.py` writes a whole 17-file dataset and a manifest from a seed and a snapshot date, standard library only and byte-deterministic. `OcuDocket.Ops.Generator` runs it in the instance through `Bridge.Tool`. Tier 1 (35 tests) and the tier 2 script (checks (a) to (d)) pass. No bridge, core or io file changed.

**Files changed (all new):**
- `python/ocudocket_tools/generator.py`: the tool (`LAYOUT`, `horizon`, `generate`, `write`, `main`, `STEP = "second-dataset"`).
- `python/tests/test_generator.py`: tier 1 tests.
- `src/OcuDocket/Ops/Generator.cls`: `Folder`, `Result`, `Run`.
- `ci/tier2/generator.test.sh`: the tier 2 script.
- Footprint extensions: `src/OcuDocket/Ops/Generator.cls` and `ci/tier2/generator.test.sh` (new files, not held).

**Review (first pass; four layers, 25 finding rows):**
- Patched: the tier 2 script now uses the 3.12 interpreter for the manifest and checks the exact default folder (a) and a given folder (d); the tier 1 source test now rejects `os.environ`, `urandom`, `getpid` and the `secrets`, `locale` and `socket` imports; the part names no longer take the supplied `Flavor Form (N unit)` shape, because seeds such as 109 reproduced a supplied name (a 300-seed sweep test now pins this); new tests run the generator under two string-hash seeds and rerun one folder with other inputs; the docstring now says 20 to 145 days.
- Deferred: none.
- Rejected: see the triage log.

**Measured (after the patches):** row counts are unchanged by the name change; see the "Measured" note for the figures of seeds 1 and 21, with all five kinds raising a decision on both.

**Verification (final tree):**
- `test_generator.py` OK (35 tests); `test_tree.py`, `test_readme_backtest.py`, `ci/layers.py`, `ci/clock.py`, `ci/readme.py` green after the implement pass.
- `ci/tests/python-unit.test.sh`: PASS, 1779 tests. `ci/static-checks.sh`: rc=0.
- Tier 2 on stack `e211` (`attempt=1`): `generator_fails=0`. The stack is down and `docker compose ls -a | grep ocd-epic-21` is empty.
- `git diff --stat 87fa93c29b675e603b0266da242179c857daf6bc -- src/OcuDocket/Rules python/ocudocket python/ocudocket_io` is empty.

**Follow-up review recommended: true.** Four medium findings were patched (the environment guard, the default folder asserted by nothing, the rerun test, the supplied-name collision). The part-name format change and the new tier 2 checks were verified by the same pass that wrote them (a sweep test, the stack run and mutations), not by a second reviewer.

**Residual risks:** `write` is not atomic (a crash mid-write leaves a partial folder that a rerun rewrites). The demand plan's last bucket can run past the horizon. Neither is reachable by a normal run.

**Noted, not Epic 21's:** no release-readiness item showed in the python-unit or static runs. Needs planning change (lead): the spine's AD-21 still carries check (c), as recorded under Design Notes.
