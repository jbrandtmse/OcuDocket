---
title: 'Story 2.1: Work stock, the can-ship rule and the next-expiring lot in the engine, checked against the frozen figures'
type: 'feature'
created: '2026-12-03'
status: 'done'
baseline_revision: '569ca8a9eab6da1e9bd73a50031141702d8fd3ae'
baseline_commit: '569ca8a9eab6da1e9bd73a50031141702d8fd3ae'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized, multiple-goals]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Step 1's stock quantities, the can-ship rule and the next-expiring lot have no implementation, `expected/` holds no file, and nothing checks the rules core against the PRD addendum's frozen figures (AD-21 check a). Three routed ledger items ride along: the spine's Conventions rows carry as-built detail and its Confirm table keeps settled rows (DW-63); a repeat install after a settings change stops on the figure comparison (DW-61, ruled by the owner, veto U-36: compare against the declared defaults); and tier 2 runs every test class in one IRIS session, so the first bridge call's Python stamp binds every later class (DW-85).

**Approach:** First tidy the spine (DW-63). Then add the stock and next-expiring-lot functions to `python/ocudocket/engine/` (standard library, `Decimal`, no clock or file), the two expected files of the owner `step-1-engine` for 2026-12-11 and 2026-12-14 measured from the supplied dataset, and a tier 1 harness that reads them over the CSV reader and names the figure and file on a difference. Then make `Figures.CompareFigures` work figures with the declared default settings (DW-61), and run each tier 2 class in its own session (DW-85).

## Boundaries & Constraints

**Always:** Every expected figure is in `expected/supplied/<as-of>/step-1-engine.json` only, measured from the dataset, never typed from the PRD. No test, catalog entry or other source file states one; tests read them. The engine (`python/ocudocket/engine/`) imports the standard library only, reads no clock, file, network or environment value, keeps units and money as `Decimal`, and returns plain data (numbers, dates as `YYYY-MM-DD`, ids, dict keys), never prose (AD-1, AR-38). A lot of quantity 0 is never stock. A lot expiring on the as-of date is not expired and never ships. A lot can ship on a day only if its expiry date is later than that day plus the minimum days. One function per quantity (AD-4): shippable stock and the next-expiring lot both use the one can-ship rule. DW-63 edits keep `lint_spine.py` at `"ok": true` and change no AD's Rule, Binds or Prevents. Install and tier 2 checks run on throwaway stacks (`ci/stack.sh`, `ci/install-tier.sh`, `ci/tier.sh`), never on slot A.

**Never:** Touch `demo/**` or the Epic 18 worktree. Edit `prd.md`, the PRD addendum (`prds/prd-OcuDocket-2026-11-28/addendum.md`) or `epics.md` (the lot-count correction is for the lead, under Design Notes); the architecture addendum is edited only by the DW-63 task. Make the install compare the `step-1-engine` file (Design Notes, item 2). Edit `ci/seams.txt`. Add a third-party dependency. Work a figure in ObjectScript. Read a setting or the clock in the engine.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Reference figures, snapshot date | CSV reader over the host cache, as-of 2026-12-11 | Every `stock.*` name in `expected/supplied/2026-12-11/step-1-engine.json` equals the engine's value | A difference fails naming `step-1-engine/<name>` and the file |
| Reference figures, Monday date | as-of 2026-12-14 | Same, against the 2026-12-14 file | Same |
| Zero-quantity lot | A synthetic lot with quantity 0 and a far expiry, plus the supplied dataset's one such row | Counted in no stock function; never returned as the next lot; counted as `empty` in the skipped counts | None |
| Expiry on the as-of date | A synthetic lot expiring on the as-of date | Not expired; in "expiring within N" for every N ≥ 0; cannot ship at minimum days 0 or 21 | None |
| Can-ship boundary | Expiry = day + m, and expiry = day + m + 1, for m = 0 and 21 | First cannot ship, second can | None |
| Next-expiring, default | The `found` case's part from the file (Candy Canes), as-of 2026-12-11, no minimum days | The earliest-expiring lot of quantity > 0 that can ship: its uid, units, expiry, plus as-of and minimum days 21 used, all equal to the file | None |
| Next-expiring, nothing qualifies | The `none` case's part, date and minimum days from the file | No lot; skipped counts `expired`, `tooSoon`, `empty` equal to the file | None |
| Repeat IPM install after a settings change (DW-61) | `--ipm loaded`: installed, then `minimum-days` set to 14 through the data API, then the README IPM package block again | Succeeds; `CHECK zz-figures/minimum-days is 21, ...`; the record still says 14 | Without the defaults: the figure stop naming `zz-figures/minimum-days` |
| Tier 2 sessions (DW-85) | Several test classes | Each `DebugRunTestCase` runs in its own IRIS session; totals still counted from one result range | A fake session in `tier.test.sh` sees two classes in one session: red |

</intent-contract>

## Code Map

- `python/ocudocket/engine/__init__.py` -- empty; the new engine modules go beside it. Scanned by `ci/layers.py` rule (a) and `ci/clock.py` rule (b) already (no change to either).
- `python/ocudocket/plugins.py` -- `figures(listed, tables, context)` L104-L132 is the contract the engine's `figures(tables, context)` copies in shape (dict of name to int or str). Read only.
- `python/ocudocket/plain.py` -- `to_plain` L14-L31: the boundary form (Decimal as a decimal string, floats refused). Read only.
- `python/ocudocket_io/expected.py` -- `read` L72-L90 (owner checked by `PLUGIN_ID` only, so `step-1-engine` reads), `same` L106-L111, and `compare` L114-L132 whose loop L123-L131 is the comparison to extract. `read`, `compare`, `same` are pinned seams (`ci/seams.txt` L125-L127): signatures stay.
- `python/ocudocket_io/csv_files.py` -- `read(folder, files)`: `{table: [row dict]}`, values as text, CSV headers as keys. The inventory rows are `SC_Data.ProductInventory` (`id`, `ProductId`, `Quantity` such as `10` or `100.0`, `ExpirationDate` such as `2028-01-14 14:42:00`); prices come from `SC_Data.PurchaseOrderLine` (`ProductId`, `Quantity`, `Value`).
- `python/tests/dataset_cache.py` -- `load_folder()` and `SUPPLIED`: how tier 1 reads the dataset (the host cache that `python3 -I ci/dataset.py fetch` fills, `OCD_DATASET_CACHE` overrides; no request at test time). `python/tests/test_readers.py` is the pattern; its `test_every_manifest_entry_case_gives_its_usable_value` shows reading a `.cls` source from a Python test.
- `ci/tests/python-unit.test.sh` -- runs `unittest discover` on Python 3.12 after the fetch; new test modules under `python/tests/` are picked up with no change.
- `expected/.gitkeep` -- the folder is empty today; `module.xml` L12 already copies it into the package.
- `src/OcuDocket/Ops/Figures.cls` -- `CompareFigures` L64-L86 loads `Context` (settings from `SC_Data.OcuSetting`) and passes `context.Plain()`; this is DW-61. `CheckFigures` reads only the owners of `Bridge.Plugins`, so a `step-1-engine` file is never read at install.
- `src/OcuDocket/Ops/SettingDeclaration.cls` -- `Key`, `Default` parameters; `src/OcuDocket/Ops/MinimumDaysSetting.cls` (`minimum-days`, 21, step 0). `src/OcuDocket/Core/Subclasses.cls` `Loaded(base)` L30-L43 lists the subclasses whose step is on.
- `src/OcuDocket/Test/Ops/InstallerTest.cls` -- `TestTheFigureStepsStopWhatTheyShould` L173-L188 pins `CompareFigures` by source text. Pure: runs on slot A.
- `src/OcuDocket/Test/Product/SettingDeclarationTest.cls` -- probe declarations through `ClassFixture` (L34-L47); tier 2 only (data API).
- `ci/install-tier/ipm.sh` -- `case_loaded` L349-L379 (probe `write_figures_probe ... match`, README blocks, CHECK lines); `clean`'s second ipm-package run L236-L250 is the pattern for a repeat run. `ci/install-tier/adapter.sh` L180 sets `minimum-days` with `DataApi.Update`. `ci/install-tier/lib.sh` `write_figures_probe` L760-L809 (its `minimum-days` figure is the context's setting).
- `ci/tier.sh` -- L172-L190 writes every `DebugRunTestCase` into one `unit.cos` run by one `session` call: DW-85. `ci/tests/tier.test.sh` copies the tree and runs `tier.sh` (148 lines; header L1-L8).
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md` -- Conventions L518-L569; Confirm table L785-L809; Deferred row on DW-61 at L815. `addendum.md` section 2 rows E-107, E-109 to E-124 (last row E-126; new rows start at E-127); section 6 L323-L345. No `.memlog.md` exists in this worktree's spine folder (`.memlog.md` is gitignored), so no memlog line is appended.
- `ci/tests/addendum.test.sh` -- reads the spine's Confirm table (L228-L245) and pins addendum rows E-89 to E-126 and section 6; it already passes once the table keeps only pending rows. New rows E-127+ are allowed.
- `_bmad-output/implementation-artifacts/spec-1-15-...-sig.md` L402-L410 -- "Spine audit for the lead", item 5: each row's addendum home (repeated in the DW-63 task below).

## Tasks & Acceptance

**Execution (in this order):**
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md`, `addendum.md` -- DW-63, first: for each Conventions row below, move its as-built detail (mechanics, measured numbers, file and message lists) into the named addendum row, keep the row's rule in one or two sentences, and keep its `[ADDED/AMENDED ...]` tag. Homes (Story 1.15's item 5): "Commands and presses" to E-115 to E-117; "Clock and context" (the test-offset hook, the `ci/clock.py` rules) to a new row E-127, keeping "one clock read, in `Core.Clock`; one context per request"; "Datasets" and "Dataset files" (fetch mechanics, URL form, hashes, cache) to E-118; "Expected answers" (plug-in `figures` details, the install steps' lines and stops) to E-124; "Declarations" (order details, stop messages) to E-107 and E-124; "Screen build and serving" and "Screen security headers" (build flags, the header list) to E-109 to E-113; "Sign-in and session" and "Demo setting" (file shape, account list, rule behavior) to E-119 to E-123; "App frame" (polling numbers) to a new row E-128. In the same edit: the "Expected answers" row also says, in one sentence each, that an owner is a loaded plug-in's id or `step-<n>-engine` for the engine's figures of step n, and that the install compares figures worked with the declared default settings (DW-61, owner veto U-36); remove the DW-61 row from `## Deferred`; remove from the Confirm table every row whose result is settled in addendum section 6 (keep the x64/DW-1 row, the HTTP Basic row with its step 2a part, the DW-11 saved-copy row and every row naming a later step); refresh the spine's `updated:` -- the spine holds invariants (AD-26).
- `ci/tests/addendum.test.sh` -- DW-63 pin, added to its existing Python block and header: each of the eleven rows named above holds at most 500 characters of convention text (its bracketed tags excluded), and the Confirm table holds no row whose section-6 result names no `pending` and whose "Checked by" is `Skeleton` alone. E-127 and E-128 follow E-126 once and in order.
- `python/ocudocket/engine/stock.py` -- new. `DEFAULT_MINIMUM_DAYS = 21`. `inventory_lots(tables)` -> lots `{uid, part, units: Decimal, expiry: "YYYY-MM-DD"}` from `SC_Data.ProductInventory` (the one place that knows its columns; expiry is the date part). `unit_prices(tables)` -> `{part: Decimal}` = `Value / Quantity` of the purchase order lines with quantity > 0; a part with two prices, or a lot whose part has no price, raises `ValueError` naming the part. `can_ship(expiry, day, minimum_days)`. `stock_on_hand`, `expired_stock`, `expiring_within(days)`, `shippable_stock(minimum_days)`: each `{lots, units, value}` over lots of quantity > 0. `share(part, whole)` -> percent to one place, half up (`None` for a whole of 0). `next_expiring_lot(lots, part, as_of, minimum_days=None)` -> `{lot: {uid, part, units, expiry} | None, asOf, minimumDays, skipped: {expired, tooSoon, empty}}`; earliest expiry first, ties by the full expiry text then uid; a minimum days that is not an int of 0 or more raises `ValueError`. Shippable stock and the next-expiring lot both call `can_ship` -- FR-25, FR-27, AD-4.
- `python/ocudocket/engine/figures.py` -- new. `OWNER = "step-1-engine"`. `figures(tables, context)` (the plug-in `figures` shape, Rule 2) -> every `stock.*` name of the grammar in Design Notes for `context["asOf"]`, units and lots as int, money as a two-place decimal string, shares as one-place strings. It reads no setting.
- `python/ocudocket_io/expected.py` -- extract `compare`'s loop into a public `check(found, worked)` -> `{compared, difference}` and have `compare` call it; no behavior change (`test_expected.py` stays green) -- Rule 2, one comparison.
- `expected/supplied/2026-12-11/step-1-engine.json`, `expected/supplied/2026-12-14/step-1-engine.json` -- new, measured by running the engine over the host cache: the names of PRD addendum §1.1 for each date (2026-12-14 has no `stock.shippable.14.units`), the `next-expiring.found.*` case (Candy Canes, `PART001`) in the 2026-12-11 file, and one `next-expiring.none.*` case (suggested: `PART010` at 2026-12-14 with minimum days 41, whose last lot expires exactly on the boundary) in its date's file. Remove `expected/.gitkeep` with `git rm expected/.gitkeep`.
- `python/tests/test_engine_stock.py` -- new, synthetic lots only: the zero lot in every function and as the earliest lot; the as-of expiry; `can_ship` on both sides at 0 and 21; the default 21 used; the skipped counts; `Decimal` (never float) units and values; results hold only numbers, dates, ids and keys; `DEFAULT_MINIMUM_DAYS` equals `Parameter Default` read from `src/OcuDocket/Ops/MinimumDaysSetting.cls`; exactly one `def next_expiring_lot` and one `def can_ship` under `python/ocudocket/`.
- `python/tests/test_reference_figures.py` -- new, check (a): for each date, `expected.read(<repo>/expected, "supplied", <date>, ["step-1-engine"])`, `figures()` over `csv_files.read(SUPPLIED, dataset_cache.load_folder())`, then `expected.check`; the `next-expiring.found|none.*` cases call `next_expiring_lot` with the inputs the file records and compare each output. The failure message is `step-1-engine/<name>: worked <w>, <file> says <e>`. A test runs the harness on a temp copy of the expected folder with one value changed and asserts that message. A test scans `python/**/*.py` and `src/OcuDocket/**/*.cls` for a number equal to a figure of either file (integers of 4+ digits, decimal strings of 3+ significant digits; `,` and `$` stripped) and fails naming file:line.
- `src/OcuDocket/Ops/SettingDeclaration.cls` -- add `ClassMethod Defaults() As %DynamicObject`: key to `Default` as text for every subclass `Subclasses.Loaded` lists -- DW-61.
- `src/OcuDocket/Ops/Figures.cls` -- `CompareFigures`: after `Context.Load`, set `context.Settings` to `SettingDeclaration.Defaults()`; update the doc comment -- DW-61.
- `src/OcuDocket/Test/Ops/InstallerTest.cls` -- extend `TestTheFigureStepsStopWhatTheyShould`: `SettingDeclaration).Defaults()` comes after `Context).Load(` and before `expected:compare` -- DW-61.
- `src/OcuDocket/Test/Product/SettingDeclarationTest.cls` -- add `TestDefaultsAreTheDeclaredValuesOfTheStepsThatAreOn`: `minimum-days` gives its `Default` as text, the probe's key appears, and a probe at a step that is off does not -- DW-61.
- `ci/install-tier/ipm.sh` -- `case_loaded`: after its checks, set `minimum-days` to `14` with `DataApi.Update` in SC, run the ipm-package block again, assert success, exactly the three `CHECK zz-` lines with `minimum-days 21`, and `minimum-days` still 14; update the case's header lines -- DW-61.
- `ci/tier.sh` -- DW-85: read `first` in one session, run each class's `DebugRunTestCase` in its own `session` call (setting `^UnitTestRoot` in each), then count and list failures in a last session; the verdict and output lines stay; update the header.
- `ci/tests/tier.test.sh` -- DW-85: a case with a temp root holding a copy of `tier.sh` and a fake `ci/stack.sh` (`up` prints `url=` and `project=`, `info` fails, `session` logs each stdin and answers the `RES class` and `RES unit` lines, `down` succeeds): two classes give two sessions that each hold one `DebugRunTestCase`, and the run passes.

**Acceptance Criteria:**
- Given this story's files, when `expected/` is listed, then it holds exactly `supplied/2026-12-11/step-1-engine.json` and `supplied/2026-12-14/step-1-engine.json` in the `{"figures": {...}}` shape `expected.read` accepts, and the reference-figure harness reads every figure from them.
- Given the supplied dataset through the CSV reader, when `bash ci/tests/python-unit.test.sh` runs, then the harness passes on both dates in seconds, with no instance, model or key; a changed figure fails naming the figure and its file.
- Given the engine code, when `bash ci/static-checks.sh` runs, then the AD-1 scan and the clock check pass, and a test-or-source scan finds no number equal to an expected figure.
- Given the spine after DW-63, when `lint_spine.py` and `ci/tests/addendum.test.sh` run, then lint says `"ok": true`, the eleven rows fit the cap, the settled Confirm rows are gone, and no AD's Rule, Binds or Prevents changed (`git diff` of the AD blocks is empty).
- Given an installed IPM stack whose `minimum-days` was changed to 14, when the README's IPM package block runs again, then the install succeeds and compares `zz-figures` against the declared default 21 (DW-61).
- Given tier 2, when `ci/tier.sh 2` runs, then every class runs in its own session and the run passes with the method count equal to the `Test` methods (DW-85).

### Review Findings

Code review, 2026-12-03 (first review; tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the reviewer's own Rule 2 check): 52 raw findings, 13 entries kept (high 0, med 3, low 10), 19 rejected.

- [x] [Review][Patch] AD-4: the expired rule is written three times (`expired_stock`, `expiring_within`, `next_expiring_lot`), so a change to one leaves the next-expiring lot's `skipped.expired` and the expired KPI apart; one `_expired` helper [python/ocudocket/engine/stock.py:101] -- med, fix-risk low, in-story (reviewer, Rule 2)
- [x] [Review][Patch] DW-63 dropped or changed facts instead of moving them: `Action` and "adapterless" (Commands and presses); "and settings" (Demo setting); "and fixtures" (Dataset files, now false: the install tier's fixtures come from the cache); the seed records and `Subclasses.Loaded` (Declarations, whose tags are also out of order); "the other directives are the measured minimum" (Screen security headers, overstated against E-113); "for the recorded dataset and as-of date" and the README marker tie (Expected answers, E-124); "The loader prints" (E-118); "the first sentence" (E-116, the grant is in the second) [ARCHITECTURE-SPINE.md:541-568; addendum.md:227, 229, 242] -- med, fix-risk low, in-story
- [x] [Review][Patch] The stated-figure scan watches no string figure, so a typed lot uid or part id passes [python/tests/test_reference_figures.py:76] -- low, fix-risk low, in-story
- [x] [Review][Patch] Measured dataset counts typed into tests (`len(zero) == 1`, the found part's `skipped["empty"] == 1`) [python/tests/test_engine_stock_boundaries.py:79; python/tests/test_reference_figures.py:128] -- low, fix-risk low, in-story
- [x] [Review][Patch] A quantity of None (the tables reader's NULL) raises an unnamed TypeError from `inventory_lots`, against its docstring [python/ocudocket/engine/stock.py:50] -- low, fix-risk low, in-story
- [x] [Review][Patch] `tier.test.sh` picks the last session with `sort -t- -k2 -n`, which sorts by name, so at 10 sessions it reads session 9 [ci/tests/tier.test.sh:184] -- low, fix-risk low, in-story
- [x] [Review][Patch] `TestDefaultsAreTheDeclaredValuesOfTheStepsThatAreOn`'s header says a changed record does not show; the test changes no record (the `--ipm loaded` repeat pins that) [src/OcuDocket/Test/Product/SettingDeclarationTest.cls:106] -- low, fix-risk low, in-story
- [x] [Review][Patch] An assertion that cannot fail: it compares two lists the test built with disjoint conditions [python/tests/test_engine_stock_boundaries.py:101] -- low, fix-risk low, in-story
- [x] [Review][Defer] `ci/readme.py` knows only plug-in owners: a marker naming `step-1-engine` fails and an unmarked step 1 figure in `docs/readme/` passes (AD-21) [ci/readme.py:129] -- deferred: DW-101, routed to Story 2.2 (med, fix-risk med, out-of-footprint); E-124's sentence is corrected in this pass
- [x] [Review][Defer] The `next-expiring.*` names are worked only by the tier 1 harness, so an install comparison of `step-1-engine` would stop on them [python/tests/test_reference_figures.py:38] -- deferred: DW-94 trailer (Story 2.2); spec-bound here (Design Notes item 11)
- [x] [Review][Defer] `NoFiguresDetail` says there are no reference figures for the date while `step-1-engine` files ship for it [src/OcuDocket/Ops/Figures.cls:17] -- deferred: DW-94 trailer (Story 2.2 changes what the install compares; install text)
- [x] [Review][Defer] `expected.check` is public in a pinned module and missing from DW-99's list [python/ocudocket_io/expected.py:112] -- deferred: DW-99 trailer (Story 2.4; only a contract story edits `ci/seams.txt`)
- [x] [Review][Defer] Rule 2: `stated_figures` repeats `ci/readme.py`'s unmarked-figure scan with its own thresholds [python/tests/test_reference_figures.py:76] -- deferred: DW-102, wontfix-accepted (a python test cannot import the `ci/` script, and this spec sets other thresholds)

Rejected:
- Half a cent lost when a non-terminating unit price meets a lot value exactly on a half cent -- low, theoretical: every dollar figure reproduces; real only for a second dataset with such a lot.
- Another plug-in changing the `decimal` context -- low, theoretical: no module of ours sets it.
- The tables reader's column names (`uid`, `productId`) -- already routed (DW-94, reader agreement in Story 2.2).
- Two setting declarations sharing a key, or an empty key, in `Defaults()` -- low, theoretical: one setting declaration exists; a guard adds a branch.
- Digit separators (`1_234_567`) escaping the scan -- low, theoretical.
- The harness's `int()` of the found lot's units -- low, theoretical: every lot is whole, and `figures()` refuses a fractional stock.
- A plug-in module named `step_1_engine` -- low, theoretical; a reserved-name guard adds a branch.
- The `.part` inputs compared with themselves -- recorded decision (Design Notes item 11); the outputs go through the engine.
- Figures typed in this spec (Design Notes item 3, Spec Change Log) -- the fix edits the spec; epics.md asks the story record to keep the one-dollar difference.
- AC 3 names `ci/static-checks.sh` for the scan, which runs in `python-unit.test.sh` -- the fix edits the spec; the task places the scan in `test_reference_figures.py`, and both run in the CI static job.
- `step-1-engine` is not "an area or a kind" (AD-2's table) -- recorded and accepted at spec validation (Design Notes item 1).
- AD-12: the install does not read the `step-1-engine` files -- already routed (DW-94).
- `inventory_lots`'s fifth key `expiryText` -- recorded decision (Design Notes item 10).
- A zero lot whose part has no price does not raise -- low: raising would refuse a valid dataset for a lot that is never valued.
- The triage log cites item 11 for the settled-row pin (it is item 14) -- the fix edits the spec.
- Addendum times not re-measured after the repeat install and the per-class sessions -- low: the jobs' caps (45 and 20 minutes) are far above the measured 278 s and 94 s; the growth is labelled inference (Design Notes item 7).
- Ten trimmed rows carry no new AMENDED tag -- the task says keep each row's tag.
- Rows longer than one or two sentences -- recorded decision (Design Notes item 8, the 500-character cap).
- Lot counts under 4 digits and `ci/`, `mcp/`, `web/` outside the scan -- the spec sets the scan's scope and thresholds.

## Spec Change Log

- 2026-12-03, lead at spec validation: Design Notes item 3 applied by the lead (veto U-43): PRD addendum section 1.1 and this story's criteria in epics.md now say 119 lots on hand, 57 shippable lots (2026-12-11) and 54 (2026-12-14); the expected files carry the measured counts. Item 1 (owner id `step-1-engine`) accepted. Item 2 routed to Story 2.2 as DW-94. Story 16.1's 58-lot text ledgered as DW-93. Implement does not edit the addendum or epics.md.

## Review Triage Log

### 2026-12-03 — Review pass
- verdicts: 33 findings — high 0, medium 0, low 22, false 11, maybe-false 0
- findings:
  - `[false]` `[reject]` Intent alignment (descriptive): diff implements the tier 1 reading; the install does not compare `step-1-engine` — that is the spec's Never and Design Notes item 2, not a defect.
  - `[false]` `[reject]` Blind: next-expiring names are worked only in the harness — the spec says the harness alone runs the cases and `figures()` covers `stock.*`.
  - `[low]` `[reject]` Blind: `found.part`, `as-of`, `minimum-days` are echoed inputs — they are recorded as the cases' inputs by the spec; the outputs are compared.
  - `[false]` `[reject]` Blind: names worked but not in the files are unchecked, and the 14-day shippable name is in one file only — the spec says the file holds only the addendum's names for its date.
  - `[low]` `[reject]` Blind: `UoM`, order-line `Status` and `Currency` are ignored — the supplied data is uniform and nothing reaches this; theoretical hardening.
  - `[false]` `[reject]` Blind: a rounded line value reads as a second price — the spec orders the raise on two prices (AR-32), reversible.
  - `[low]` `[reject]` Blind: bad quantity or value text raises `InvalidOperation` unnamed — still a loud error; the supplied data cannot reach it.
  - `[low]` `[reject]` Blind: `figures()` parses the inventory twice — cosmetic.
  - `[false]` `[reject]` Blind: a fractional lot aborts `figures()` — the spec says units are integers in the file; the engine refuses loudly and a test pins it.
  - `[low]` `[reject]` Blind: `tier.sh` hides a failed `first` read and per-class output — the stack is throwaway so index 0 is the start, and a dead class fails the method count.
  - `[low]` `[patch]` Blind: the `unchecked` case text and E-124 say the shipped tree has no expected file — patched to "no expected file of a loaded plug-in" in `ci/install-tier/ipm.sh` and `addendum.md`.
  - `[low]` `[reject]` Blind: E-127 and E-128 sit under the Story 1.13 heading, and rows carry moved appendices — the spec orders E-127 and E-128 after E-126 and the move into rows.
  - `[low]` `[reject]` Blind: some spine qualifiers were dropped, not moved — the spine holds invariants (AD-26) and E-124 keeps the README-marker check.
  - `[false]` `[reject]` Blind: nothing runs `CompareFigures` with a changed setting — the `--ipm loaded` repeat does, and it passed (and went red under the `Defaults()` mutation).
  - `[false]` `[reject]` Blind: the stated-figure scan is narrow — the spec scopes it to `python/**/*.py` and `src/OcuDocket/**/*.cls`.
  - `[low]` `[reject]` Edge: an overflowing minimum days or date raises `OverflowError` — theoretical; the setting is bounded at the data API.
  - `[low]` `[reject]` Edge: non-numeric order line text raises unnamed — same root as the Blind row on `InvalidOperation`.
  - `[low]` `[reject]` Edge: a negative lot vanishes from totals — no such row in any dataset; theoretical.
  - `[low]` `[reject]` Edge: a case input missing from a file — the file-shape test asserts the case names are present; unlikely.
  - `[low]` `[reject]` Edge: a third as-of file is not covered — a later story adds its date to `DATES` with its file.
  - `[low]` `[reject]` Edge: `asOf` missing from the context raises `KeyError` — the context always carries it (AD-3); loud error.
  - `[low]` `[reject]` Edge: `Defaults()` can throw inside `CompareFigures` — the throw surfaces as the install's own stop; theoretical.
  - `[false]` `[reject]` Edge: `Defaults()` replaces the settings object — the owner's ruling (DW-61, U-36) is to compare against the declared defaults.
  - `[low]` `[reject]` Edge: `tier.sh` first-index fallback — same root as the Blind row on `tier.sh`.
  - `[false]` `[reject]` Edge: the settled-row pin is wider than "Skeleton alone" — recorded decision (Design Notes item 11); it matches the spec's keep-every-later-step-row rule.
  - `[low]` `[patch]` Edge: `expected.py` docstring says an owner is only a plug-in id — docstring now names `step-<n>-engine`.
  - `[low]` `[patch]` Edge: stale "no expected file" text in `ipm.sh` — same fix as the Blind row.
  - `[low]` `[patch]` Verification gap: the grammar assertion used `assertRegex` (search) — now `re.fullmatch`; mutation `stock.Expiring.<N>` red.
  - `[low]` `[reject]` Verification gap: section-6 rows are pinned by count, not by name — follows from emptying the spine's table (DW-63); a lost row still fails the count.
  - `[low]` `[patch]` Verification gap: ACs 1 and 4 and `Defaults()` had no `mutation:` line — three lines and the AC 4 check written to `## Verification`, each observed red or read from the diff.
  - `[low]` `[reject]` Verification gap: the `is_finite` and bad-as-of guards have no test — theoretical hardening.
  - `[false]` `[reject]` Verification gap: `same()` compares decimals by value — existing behavior; two-place format is pinned by the synthetic figures test.
  - `[false]` `[reject]` Verification gap: `tier.sh` first fallback is untested — the reviewer found no gap; a wrong baseline fails the method count.

## Design Notes

**Governing ADs:** AD-1 (pure core), AD-2 and AD-21 (expected answers by path pattern; check a), AD-3 (no clock; as-of from the context), AD-4 (one function per quantity; the zero lot; the next-expiring lot shared with the pack-first list), AD-15/AR-38 (keys and numbers, no prose), AD-22/AD-23 (tier 1 in seconds; tier 2 and install on throwaway stacks), AD-12/AD-17 (the install's figure step, DW-61), AD-26 (spine hygiene, DW-63).

**Figure names of `step-1-engine`** (lowercase, `[a-z0-9]+([.-][a-z0-9]+)*`; units and lots are integers, money a two-place string, a share a one-place string of a percent): `stock.on-hand.{lots,units,value}`; `stock.expired.{lots,units,value}`; `stock.expiring.<N>.{lots,units,value,share}` (not expired, expiry on or before as-of + N; N in 7, 14, 21, 30); `stock.shippable.<M>.{lots,units,value}` (M in 0, 7, 14, 21). The file holds only the names the addendum gives for its date; `figures()` may work out more, and the comparison reads only the file's names. `next-expiring.found.part` and `next-expiring.none.{part,minimum-days}` are the cases' inputs, recorded in the file as the AC asks; their outputs are `.uid`, `.units`, `.expiry`, `.as-of`, `.minimum-days` (found) and `.as-of`, `.skipped-expired`, `.skipped-too-soon`, `.skipped-empty` (none). The harness alone runs the cases; `figures()` covers `stock.*`.

**Decided in-stage:**
1. *The owner is `step-1-engine`.* The AC names the step 1 engine as this file's owner and cites AD-2 for it; AR-35 gives engine functions to contract stories. AD-2's "(an area or a kind)" is read as the owners known then; the path pattern it binds is kept. A per-step id keeps Epic 22's step 3 figures in their own file (no story appends to a shared list). The Conventions row records it (DW-63 task).
2. *The install does not compare `step-1-engine` in this story.* No AC asks for it; step 1 is off in `release/steps` (only `0`), so it would compare nothing on the shipped tree; and the tables reader returns the instance's column names (`uid`, `productId`, `quantity`, `expirationDate`), not the CSV headers the engine reads, which Story 2.2's reader agreement settles. For the lead: route "the install compares the engine owners whose step is on" to Story 2.2 (or 2.4) as a `DW-n:` bullet. `docs/readme/40-ipm.md` keeps DW-60's by-design state until then.
3. *Lot counts (reproduce or correct).* Measured at planning from the host cache: every unit, dollar and share figure of §1.1 reproduces on both dates, except that the dataset has one inventory row of quantity 0 (Candy Canes), which AR-31/AD-4 exclude from stock. So stock on hand is 119 lots, not 120 (both dates), and shippable stock under the 3-week rule is 57 lots, not 58 (2026-12-11), and 54, not 55 (2026-12-14); the study counted the empty row. Stock on hand's value is $691,458.25 against the addendum's rounded $691,458 (within a dollar). The expected files hold the measured values; the implement stage re-measures and records any further difference here. For the lead (Rule 5, apply and report): correct PRD addendum §1.1's three lot counts and the copies in Story 2.1's AC in `epics.md`, citing AR-31.
4. *Valuation:* a lot's value is its units times the part's one purchase price (`Value / Quantity` of its purchase order lines; AR-32: one price per part). At planning it reproduced every dollar figure of §1.1. A part with two prices or none raises, so a second dataset that breaks the rule fails loudly (reversible).
5. *Share rounding:* half up to one place of a percent, worked from the two unit counts (AD-4). It reproduced all eight shares at planning.
6. *DW-61:* the comparison works figures with the declared defaults (`SettingDeclaration.Defaults()`), the owner's ruling. `step-1-engine` figures carry their minimum days in their names, so they never depend on a setting. The test extends `--ipm loaded` instead of adding a case, so the CLI, its usage line and `install-tier-cli.test.sh` stay as they are.
7. *DW-85:* one session per class (one of the two fixes the ledger names). It costs one session start per class (inference: about 1 to 2 s each, so tier 2 grows by about a minute).
8. *DW-63:* the 500-character cap is an implementation figure for "one or two sentences". No memlog line: the worktree's spine folder keeps none.
9. *Seams:* the engine's signatures are not pinned here (only a contract story edits `ci/seams.txt`). For the lead: Story 2.4 pins the step 1 engine seams of 2.1 and 2.2 together.

**Decided in-stage (implement):**
10. *Tie order needs the whole expiry.* `inventory_lots` gives each lot a fifth key, `expiryText` (the expiry as the table holds it), used only to order lots that expire on one date; a lot without it orders by its date. `next_expiring_lot` returns only `uid`, `part`, `units`, `expiry`.
11. *The next-expiring cases in the harness.* The `found` case runs with no minimum days, so the engine's default 21 is what the file's `next-expiring.found.minimum-days` checks; the `none` case reads its part and minimum days from the file. Inputs are echoed into the worked figures; outputs come from `next_expiring_lot`. The skipped counts cover every lot of the part (not only those before the chosen one).
12. *`figures()` leaves a share out when stock on hand is 0* (`share` answers `None`), so the figure map holds no null.
13. *The expected folder is pinned by owner, not by exclusivity.* The harness test asserts that the two `step-1-engine` files exist and read through `expected.read`; it does not assert that no other file is in `expected/`, because later stories add files there.
14. *DW-63 pin.* The settled-row test is: a Confirm row whose section 6 result names no `pending` and whose "Checked by" names no `Step <n>`. This is wider than "Skeleton alone": the sign-in group row ("Skeleton; the result goes to the Contest Planner...") is settled by E-120 and is removed too, 12 rows in all. The spine has two rows called "Expected answers" (the structure table and the Conventions table); only the Conventions row changed. The moved detail sits in E-107, E-109, E-113, E-115 to E-120, E-124 and the new E-127 and E-128; the one `%DB_SC:RW` mention kept in E-116's first sentence, so the appended text says "the one database grant".
15. *`Defaults()`* lists a subclass through `Subclasses.Loaded` and reads `Key` and `Default` with `$Parameter`; `Context.Plain()` already takes `Settings` as an object of key to text, so `CompareFigures` assigns the result as is.
16. *Seams.* `ci/seams.txt` is unchanged and `ci/static-checks.sh` passes with the new public `expected.check`.
17. *Re-measured at implement:* every unit, dollar and share figure the planning measurement reproduced reproduces again from the host cache; the lot counts are the ones in the Spec Change Log. The expected files are generated by `python3 -I` over the engine and the cache (the generator is a scratch script, not committed).

**Declined DW:** none (DW-61, DW-63 and DW-85 are tasks above).

**Integration ACs (Rule 1):** the engine module has no consumer in this story; the first consumer will be Story 2.2 (`figures()` over both readers). The DW-61 change has one: the installer reads `Figures.CompareFigures`, and the IPM terminal shows `CHECK zz-figures/minimum-days is 21` on a repeat after the setting changed (`--ipm loaded`).

**Consumed-by:** Story 2.2 (reader agreement over every figure of 2.1); Story 2.4 (the Lots and Kpi stubs, the engine seams); Epic 4 (task-check marks read `step-1-engine` names); Epic 6 (`lots/next-expiring` calls `next_expiring_lot`); Epic 23 (the pack-first list calls the same function); Epic 13 (shippable stock at the chosen minimum days).

**Consumes:** `csv_files.read`, `dataset_cache` and `ci/dataset.py fetch` (1.9, 1.16); `expected.read`/`same`/`compare` and `write_figures_probe` (1.14); `Context`, `Subclasses.Loaded`, `SettingDeclaration` (1.11, 1.12); `ci/tier.sh` (1.15); the IPM `loaded` case (1.14, 2.6).

**Rule 2 (extend, don't copy):** `expected.check` is `compare`'s loop, extracted; `engine.figures` follows the plug-in `figures` contract; `Defaults()` extends `SettingDeclaration` beside `Apply`; the DW-61 repeat follows `clean`'s second run; the tier 1 harness follows `test_readers.py`.

**Footprint extensions (outside Epic 2's footprint, story-required):** `python/ocudocket_io/expected.py`, `python/tests/test_engine_stock.py`, `python/tests/test_reference_figures.py`, `src/OcuDocket/Ops/Figures.cls`, `src/OcuDocket/Ops/SettingDeclaration.cls`, `src/OcuDocket/Test/Ops/InstallerTest.cls`, `src/OcuDocket/Test/Product/SettingDeclarationTest.cls`, `ci/install-tier/ipm.sh`, `ci/tier.sh`, `ci/tests/tier.test.sh`, `ci/tests/addendum.test.sh`, the spine and its addendum. None is under `demo/**`. The lead re-runs the epic-context pre-warm after this story, since the spine changes.

## Verification

Export `TMPDIR` as the stage's session scratchpad. Temporary folders come from `mktemp -d "$TMPDIR/ocd.XXXXXX"` and are never removed (Rule 22). Restore a mutated file with `cp` or `git checkout --`, then check `git status --short`. Fresh tree for each install-tier call:
```
idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-21-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"
```

**Commands** (each in its own foreground call with `timeout: 600000`; one test-runner call at a time; write long runs to a log under the scratchpad):
- (loop) `uv run --no-cache .claude/skills/bmad-architecture/scripts/lint_spine.py --workspace _bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29` -- expected: `"ok": true`, no findings. Then `bash ci/tests/addendum.test.sh` -- exit 0.
- (loop) `bash ci/tests/python-unit.test.sh` -- expected: PASS, the harness and engine tests among them, in seconds.
- (loop) `bash ci/static-checks.sh` -- expected: exit 0 (AD-1 scan, clock check, seams unchanged).
- (loop) `bash ci/tests/tier.test.sh` -- expected: exit 0.
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1 on port 1960; `iris_doc_load` and `iris_doc_compile` of `SettingDeclaration.cls`, `Figures.cls`, `InstallerTest.cls` (`namespace: "SC"`) with no errors; one `iris_execute_tests` call of `OcuDocket.Test.Ops.InstallerTest`, its count equal to its `Test` methods. Never run `Install` or an install case on the slot.
- (loop) On a fresh tree: `bash ci/install-tier.sh --tree "$D" --ipm loaded > "$TMPDIR/ipm-loaded.log" 2>&1; echo rc=$?` -- expected: rc=0, the repeat rows pass, and `ci/stack.sh ls` lists none of its stacks.
- (once) `bash ci/tier.sh 2 > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: PASS with methods equal to `Test` methods (SettingDeclarationTest included).
- (once) On fresh trees, one call each: `--ipm figures`, `--ipm unchecked`, `--ipm clean`, `--adapter`. Expected: pass (unchanged behavior).
- (once) Every other `ci/tests/*.test.sh`, one command per file. Expected: exit 0.

**Mutations (Rule 19; the implement stage applies each, records the red test, restores, checks `git status`):**
- Zero lot counted as stock -> `test_engine_stock` zero-lot test and the harness (`stock.on-hand.lots`) red.
- `expired_stock` uses `<=` -> the as-of expiry test and the 2026-12-14 harness red.
- `can_ship` uses `>=` -> the boundary test red.
- `next_expiring_lot` drops the quantity filter -> the zero-lot-earliest test red.
- `DEFAULT_MINIMUM_DAYS = 14` -> the found case's `minimum-days` and the setting-parameter test red.
- A value in a temp expected copy changed -> the harness message test sees the figure and file named (and the harness red on the copy).
- A figure's digits pasted into a test file (temp copy) -> the no-stated-figure scan red.
- `import os` and `datetime.date.today()` in the engine (temp) -> `ci/static-checks.sh` red on layers and clock.
- `CompareFigures` without the `Defaults()` line (tree copy) -> `--ipm loaded` repeat red (figure stop on `zz-figures/minimum-days`); on slot A `InstallerTest` red.
- `tier.sh` back to one session -> `tier.test.sh` red.
- One settled Confirm row put back, or a long row restored (temp copy) -> `addendum.test.sh` red.

**Mutation results (implement stage; each applied, the named tests observed red, then reverted and the file compared byte for byte):**
- mutation: zero lot counted as stock (`_stock` returns every lot) -> red: `test_a_lot_of_quantity_zero_is_in_no_stock_function`, `test_the_figures_of_a_small_stock`, `test_no_stock_leaves_the_shares_out_and_a_fraction_of_a_unit_is_refused`, and `test_the_engine_equals_the_expected_file_of_each_date` on both dates (`stock.on-hand.lots`); reverted.
- mutation: the expired rule with `<=` (in `expired_stock` at implement; in `_expired` since the code review, which re-ran it below) -> red: `test_a_lot_expiring_on_the_as_of_date_is_not_expired_and_never_ships`, `test_the_figures_of_a_small_stock` and the harness on both dates; reverted.
- mutation: `can_ship` with `>=` -> red: `test_can_ship_on_both_sides_of_the_boundary_at_0_and_21` and five more engine tests, and the harness; reverted.
- mutation: `next_expiring_lot` without the quantity filter -> red: `test_the_zero_lot_is_never_the_next_lot_even_when_it_expires_first`, `test_skipped_counts_cover_expired_too_soon_and_empty_of_that_part_only`, `test_the_next_expiring_cases_come_from_the_file_and_the_zero_lot_is_counted_as_empty`; reverted.
- mutation: `DEFAULT_MINIMUM_DAYS = 14` -> red: `test_the_default_equals_the_setting_declarations_default`, `test_the_default_minimum_days_is_21_and_is_reported`, the harness (the found case's `minimum-days`); reverted.
- mutation: a value changed in a temp copy of the expected folder -> `difference()` answers `step-1-engine/stock.expired.lots: worked <w>, expected/supplied/2026-12-11/step-1-engine.json says <e>`; `test_a_changed_value_fails_naming_the_figure_and_the_file` and `test_a_changed_case_output_fails_naming_the_case` pin the message on the copy; the repository's files untouched.
- mutation: a figure's digits appended to a temp copy of a test file -> `stated_figures` answers `python/tests/test_engine_stock.py:<line>: <digits>` and answers none on the tree; `test_the_scan_names_the_file_and_line_of_a_stated_figure` pins it.
- mutation: `import os` and `datetime.date.today()` in an engine file of a temp tree -> `ci/layers.py check` FAIL AD-1 (a) (imports os, calls today) and `ci/clock.py check` FAIL AD-3 (b) (`date.today()`).
- mutation: `CompareFigures` without the `Defaults()` line (tree copy, `--ipm loaded`) -> red: the repeat install stops on `zz-figures/minimum-days` (works out 14, the file says 21), the repeat and figure-line checks FAIL; on slot A the same source loaded: `InstallerTest` 15 of 16, `TestTheFigureStepsStopWhatTheyShould` red; the real class loaded again, 16 of 16.
- mutation: `tier.sh` back to one session (HEAD's copy) -> `tier.test.sh` red on both new checks; restored, `git status` shows only the intended edit.
- mutation: a settled Confirm row put back, a Conventions row past 500 characters (temp copies of the spine) -> the two new mutants of `addendum.test.sh` pass by seeing the finding (`the Confirm table still holds the settled row ...`, `the Conventions row 'App frame' holds ...`).
- mutation: the 2026-12-14 expected file moved away (`mv` to the scratchpad) -> `test_reference_figures` red (`step-1-engine: no file under .../expected for 2026-12-14`), so the AC 1 file set is pinned by the harness; moved back, `git status` unchanged.
- mutation: `figures.py` names `stock.Expiring.<N>` instead of `stock.expiring.<N>` -> `FiguresTest.test_every_name_holds_an_integer_or_a_string_and_matches_the_figure_grammar` red (the grammar is matched with `fullmatch`); restored.
- mutation: `SettingDeclaration.Defaults()` without its `Do result.%Set(...)` line (release-tree copy, `--ipm loaded`) -> red: the install stops with `zz-figures: figures failed (KeyError: 'minimum-days')`, the repeat checks FAIL; the working tree was not touched.
- check (AC 4): the spine diff since the baseline has hunks only in the frontmatter `updated:`, the Conventions rows (L539 to L566) and the Confirm table and Deferred rows (after L785); the AD blocks (L106 to L517) have none.

**QA stage (2026-12-03), tier 1 gap tests:**
- (QA) `python/tests/test_engine_stock_boundaries.py` -- 8 tests: a zero lot that is expired or too soon counts as `empty` only; zero quantity written as `0.0` is no stock; the figures on both sides of the can-ship boundary at 0 and 21; money rounds half up; the dataset's one zero lot is in no count; the dataset's lots expiring on the as-of date (2026-12-14) are not expired and never ship at 0 or 21 (counts worked again by a plain loop, none typed); the file's `none` case ends exactly on the boundary (last lot at as-of plus the file's minimum days) and ships at one day less.
- mutation: `next_expiring_lot` tests the expiry before the quantity -> `test_a_zero_lot_that_is_expired_or_too_soon_is_counted_as_empty_and_nothing_else` red; reverted.
- mutation: `_money` without `ROUND_HALF_UP` -> `test_money_rounds_half_up_to_two_places` red; reverted.
- mutation: `can_ship` with `>=` -> `test_the_figures_hold_both_sides_of_the_can_ship_boundary_at_0_and_21`, `test_the_none_case_of_the_file_ends_exactly_on_the_can_ship_boundary` and the as-of dataset test red (three more); reverted.
- mutation: the expired rule with `<=` (in `expired_stock` at QA; in `_expired` since the code review) -> `test_lots_that_expire_on_the_as_of_date_are_not_expired_and_never_ship_at_0_or_21` and the figures boundary test red; reverted.
- mutation: `_stock` returns every lot -> `test_the_dataset_holds_a_zero_lot_and_it_is_in_no_count` (named `..._holds_one_zero_lot_...` at QA), `test_a_zero_quantity_row_written_as_text_is_not_stock` red (and three more); reverted. `stock.py` and `figures.py` compared byte for byte with the saved copies; `git status` shows only the new test file.

**Code review (2026-12-03), the patches' mutations** (each applied, observed red, reverted from a scratchpad copy and compared byte for byte; `git diff --stat` unchanged after each):
- mutation: `_expired` with `<=` (the one expired rule; `expired_stock`, `expiring_within` and `next_expiring_lot` all ask it) -> red: 8 tests, among them `test_a_lot_expiring_on_the_as_of_date_is_not_expired_and_never_ships`, `test_skipped_counts_cover_expired_too_soon_and_empty_of_that_part_only`, `test_lots_that_expire_on_the_as_of_date_are_not_expired_and_never_ship_at_0_or_21` and the harness on 2026-12-14.
- mutation: `inventory_lots` without `TypeError` among the caught exceptions -> red: `test_inventory_lots_reads_the_date_part_and_keeps_the_whole_text` (a quantity of None escapes as an unnamed `TypeError`).
- mutation: `stated_figures` without its string-figure line -> red: `test_the_scan_names_the_file_and_line_of_a_stated_figure` (the lot uid on line 3 of the probe goes unseen; the uid followed by a letter on line 4 is never named).
- mutation (scratch copy): `shippable_stock` also counting a lot that expires on the as-of date, with the count check beside it removed -> red: the new `shippable_stock(today, ...)` assertion of `test_lots_that_expire_on_the_as_of_date_are_not_expired_and_never_ship_at_0_or_21` (4 != 0), which replaces a comparison of two lists the test built.
- mutation: `next_expiring_lot` without the quantity filter -> red: `test_the_next_expiring_cases_come_from_the_file_and_the_zero_lot_is_counted_as_empty` and `test_the_dataset_holds_a_zero_lot_and_it_is_in_no_count` (both now work the empty count from the rows instead of stating it), and four more.
- mutation: `tier.sh` back to the baseline's one session -> red: both DW-85 checks of `tier.test.sh`, whose last session is now named by its number.
- check: `SettingDeclarationTest` (its header reworded only) loaded and compiled on slot A, namespace SC; it runs in tier 2 only.
- check: `lint_spine.py` `"ok": true`; `addendum.test.sh` 120 PASS (the eleven rows within the cap); `python-unit.test.sh` 154 tests; `static-checks.sh`; `tier.test.sh` 27 PASS; the spine's hunks still avoid the AD blocks (L106 to L517).

**Shared surfaces:** the contents of `expected/` (the IPM probes write beside them in tree copies; `zz-nobody.json` stays unread); `expected.py` (new `check`; the pinned `read`, `compare`, `same` unchanged); `CompareFigures`'s source pins in `InstallerTest`; the `--ipm loaded` assertions; `tier.sh`'s session structure and output lines (`tier.test.sh`, `tier-checks.test.sh`); the spine's Conventions rows and Confirm table and the addendum's rows (`addendum.test.sh`); the Python unit test count.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

Implemented by the implement stage with the commit left to the lead (the stage may not commit). Verified: every `(loop)` line (lint_spine ok, `addendum.test.sh`, `python-unit.test.sh`, `static-checks.sh`, `tier.test.sh`, slot A `InstallerTest` 16 of 16, `--ipm loaded` with the repeat rows) and every `(once)` line (`tier.sh 2`: 34 classes, 262 methods, `--ipm figures`, `unchecked`, `clean`, `--adapter`, and every other `ci/tests/*.test.sh`) pass; the mutation results are in `## Verification`. For the lead, from planning and still open: Design Notes items 2 (route the install comparison of `step-1-engine` to Story 2.2 or 2.4) and 9 (engine seams in Story 2.4); re-run the epic-context pre-warm, since DW-63 edited the spine. Files outside Epic 2's footprint were edited as the Design Notes list; none is under `demo/**`.

Review pass (2026-12-03): four layers, 33 findings (high 0, medium 0, low 22, false 11). Patches applied: five low (the grammar assertion now uses `fullmatch`; the `expected.py` docstring and the `unchecked` wording in `ipm.sh` and E-124 corrected; three missing `mutation:` lines and the AC 4 check written). Deferred: none. Every rejected finding and its reason is in `## Review Triage Log`. Follow-up review recommended: false (no high, no medium patched).

Verification after the patches: `lint_spine.py` `"ok": true`; `addendum.test.sh`, `python-unit.test.sh` (146 tests), `static-checks.sh`, `tier.test.sh` pass; `--ipm loaded` on a fresh tree rc=0 with no FAIL line and no stack left. Residual risks: the install does not yet compare `step-1-engine` (Story 2.2, DW-94); the engine refuses a second dataset's mixed units or prices only by the two-price and missing-price errors.
