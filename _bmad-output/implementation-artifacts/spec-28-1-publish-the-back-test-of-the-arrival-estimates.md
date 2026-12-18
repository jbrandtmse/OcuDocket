---
title: 'Story 28.1: Publish the back-test of the arrival estimates'
type: 'feature'
created: '2026-12-10'
status: 'done'
baseline_revision: 'fddb052104e8d27247fc5c807cc4c35f3b0a4175'
baseline_commit: 'fddb052104e8d27247fc5c807cc4c35f3b0a4175'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-28-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** A juror cannot see how well the arrival estimate performs against the delivery record, nor reproduce it (FR-40, AR-104). The PRD addendum's figures (1,667 delivered shipments; 1.43, 2.09, 2.19 days) exist only in planning text.

**Approach:** A tool module `python/ocudocket_tools/backtest.py` measures three estimates against the actual delivery date over every delivered supplier shipment, reading the dataset through `ocudocket_io`. Its figures live only in `expected/supplied/2026-12-11/backtest.json`. One command from the repository folder runs it inside the instance through `OcuDocket.Rules.Bridge.Tool` via a new class `OcuDocket.Ops.Backtest`, and a new README part gives the result table and the command, its figures behind `expected:` markers that `ci/readme.py` reads.

## Boundaries & Constraints

**Always:**
- Definitions (measured 2026-12-10 on the supplied dataset, see Design Notes): a delivered shipment is a row of `SC_Data.SupplyShipment` (`supplyShipments.csv`) whose `DeliveryDate` is recorded; each estimate is compared with `DeliveryDate` by date part (`YYYY-MM-DD`), absolute difference in whole days; estimate 1 = `ShipDate` + 3 days (no as-of clamp, no clock), estimate 2 = `ETA`, estimate 3 = `RequestedDeliveryDate`. Mean = sum / count as `Decimal`, rounded to two places `ROUND_HALF_UP`, returned as a string; the count is an int. No float crosses the bridge.
- The four figures are stated only in `expected/supplied/2026-12-11/backtest.json`: `{"figures": {"backtest.delivered": 1667, "backtest.ship-date-plus-3": "1.43", "backtest.eta": "2.09", "backtest.requested": "2.19"}}`. Tests, the README check and the command test read them from there (through `ocudocket_io.expected.read`, or `python3` + that reader in shell); no code, test or README text holds a figure literal.
- `backtest.py` imports only the standard library and `ocudocket_io` (no `ocudocket.engine`, no step 3 file, no `iris`, no clock). It exposes `STEP = "back-test"` (a string literal), `measure(tables)` and `main(args)`, where `args` is exactly `[dataset_folder, files_folder]` (strings) and `main` returns `measure(csv_files.read(dataset_folder, files_folder))`.
- `measure` returns `{"shipments": <int>, "estimates": [{"figure", "label", "error"}, ...]}` in the order ship date plus 3 days, ETA field, requested delivery date; `figure` is the expected file's figure name; labels are `Ship date plus 3 days`, `ETA field`, `Requested delivery date`.
- The command is exactly: `docker compose exec -T iris iris session IRIS -U SC '##class(OcuDocket.Ops.Backtest).Run()'` (measured on slot B: `iris session IRIS -U SC '##class(...)'` runs the call with OS sign-in and prints its output). Its output is exactly four lines: `Back-test over <n> delivered shipments, mean absolute error in days:` (`n` with a thousands comma, `$FNumber(n, ",")`), then `<label>: <error>` for each estimate in order.
- `ci/readme.py` finds tool owners by convention (AD-2): each module of `<root>/python/ocudocket_tools/` (name not starting with `_`) whose syntax tree has a module-level `STEP = "<string literal>"` is an owner with id = module name, `_` written `-`, and that step; a STEP that is not a string literal naming a step of `STEPS` is a FAIL naming the module; a missing folder gives no owner. Tool owners are otherwise treated exactly like `AREAS` owners (markers skipped while the step is off; figures loaded when on). Nothing is imported from the tool module.
- Public text (README part and command output): US spelling, AC wording, claims only what the back-test does.

**Never:**
- Edit any bridge file (`src/OcuDocket/Rules/**`, `python/ocudocket/plugins.py`), `python/ocudocket_io/**`, `python/ocudocket/engine/**`, `contract/**`, `release/steps`, or any file held by Epics 17/18 (`ci/steps.py`, `ci/tier.sh`, `ci/tests/package-files.test.sh`, `ci/tests/static-checks.test.sh`, `docker-compose.yml`, `ci/install-tier/*` ...). Stop with `## Clarification Needed` naming file, line and edit if one seems needed.
- Install anything with pip; read the clock; call an AI model or need a key.
- Run tier 2, the command test or `FigureGateTest` on slot B; they run on one throwaway `ci/stack.sh` stack only.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Supplied dataset (tier 1) | `main([data/supplied, host cache load/])` | `shipments` and each `error` equal `backtest.json` figures by name | none |
| Undelivered rows | rows with empty `DeliveryDate` | left out of count and means | none |
| Times of day | delivery `...T23:00`, ship `...T01:00` | whole days by date part | none |
| No as-of clamp | ship date long before any as-of | estimate is still ship date + 3 | none |
| Rounding tie | 8 delivered rows, total absolute error 1 day | `"0.13"` (half up) | none |
| Missing date on a delivered row | empty `ShipDate`, `ETA` or `RequestedDeliveryDate` | — | `ValueError` naming the shipment `ID` and the column |
| Bad date text | `DeliveryDate` = `not-a-date` | — | `ValueError` naming the shipment and column |
| No delivered shipment | all `DeliveryDate` empty | — | `ValueError` saying no delivered shipment |
| Bad args | not exactly two strings | — | `ValueError` naming what `main` takes |
| Plain result | any success | `ocudocket.plain.to_plain(result, "x")` passes (no float) | none |
| Integration: the README command (tier 2) | README `backtest` block run verbatim in the stack's folder | exactly the four lines; count and errors equal `backtest.json` | — |
| Command failure | `Run("nosuch")` in an SC session | one line `The back-test could not run: <error text>` | status text printed, nothing thrown |

</intent-contract>

## Code Map

- `python/ocudocket_tools/__init__.py` -- empty; must stay empty (`python/tests/test_tree.py` `test_the_plug_in_and_tool_packages_have_an_empty_init`). A tool = module with `main(args)` returning plain data (Story 1.10).
- `python/ocudocket_io/csv_files.py` `read(folder, files)` -- `{table: [row dict]}` by manifest, every column as text; the back-test's reader. READ-ONLY.
- `python/ocudocket_io/tables.py` `COLUMNS["SC_Data.SupplyShipment"]` -- has no `ETA` column, so the tables reader cannot serve the back-test (adding it is a shared-code edit). READ-ONLY.
- `python/ocudocket_io/expected.py` `read(folder, dataset, as_of, owners)` -- the one reader of `expected/`; owner must match `plugins.PLUGIN_ID` (`backtest` does). READ-ONLY.
- `python/ocudocket/engine/deliveries.py` `supply_shipments` -- sibling that reads the shipment table (delivered = `DeliveryDate` recorded, date part); carries no ETA. READ-ONLY reference for the same delivered rule.
- `src/OcuDocket/Rules/Bridge.cls` `Tool(name, args, .result)` L33 -- runs `ocudocket_tools.<name>.main(args)`; error = `%Status` with plain text. READ-ONLY.
- `src/OcuDocket/Product/Dataset.cls` `Folder(id)` L43, `FilesFolder(id)` L56 -- `<mgr>/ocudocket/data/<id>/` (manifest) and `<mgr>/ocudocket/fetched/<id>/load/` (the verified CSV files); `Core.Config.Dataset()` the installed id. Precedent: `ci/install-tier/rules.sh` L78 `zz_probe` tool takes exactly these two args.
- `src/OcuDocket/Ops/Figures.cls` L41-91 -- precedent of an Ops class calling the bridge and `Product.Dataset.Folder`.
- `ci/readme.py` -- `AREAS` L39, `Check.load` L116-160 (owners, loaded), `loaded_figures` L162, `marker_owner` L184; extend `load` with tool owners. `from steps import STEPS` available.
- `ci/tests/readme.test.sh` -- its temp roots copy only `python/ocudocket` and `ocudocket_io`, so a missing tools folder must give no owner; L42-45 pins only that the repository passes.
- `python/tests/test_readme_pack_first.py` -- pattern for a README part test: copy tree parts into a temp root, write `release/steps`, run `ci/readme.py check`, assert `PASS ... N figures ... (0 skipped`.
- `python/tests/dataset_cache.py` -- `load_folder()` (host cache `load/`), `SUPPLIED`, `ROOT`.
- `src/OcuDocket/Test/Ops/FigureGateTest.cls` L26-49 -- pins the exact `*.json` list of `expected/supplied/<AsOf>/`; must name `backtest.json`.
- `ci/tier2/lots.test.sh` L1-60, L107-118 -- pattern for a tier 2 script (env `OCD_TIER_STACK/URL/ROOT`, `block` extractor, `session` helper, `pass`/`fail`, `<name>_fails=<n>`).
- `ci/stack.sh` `info --name N` prints `dir=`; `session --name N SC` runs stdin lines; `compose_env` = `cd "$dir" && docker compose ...`.
- `ci/static-checks.sh` L137-145 -- every fenced `sh` block in `docs/readme/` needs `<!-- ci-run: name -->` on the line before.
- `docs/readme/20-reset.md`, `52-lots.md` -- style of a part with a command block ("run this in the repository's folder").

## Tasks & Acceptance

**Execution:**
- `python/ocudocket_tools/backtest.py` -- NEW: `STEP`, `measure`, `main` as in Always; module doc states the definitions and that it is not the engine's estimated arrival -- the back-test's own measure (AC 1).
- `expected/supplied/2026-12-11/backtest.json` -- NEW: the four figures exactly as in Always -- the one place they are stated (AC 2, 3).
- `ci/readme.py` -- add tool owners by convention (Always); update the module doc -- the README check reads the back-test file (AC 3, 5).
- `src/OcuDocket/Ops/Backtest.cls` -- NEW: `ClassMethod Result(dataset As %String = "", Output result) As %Status` (dataset default `Config.Dataset()`; `Bridge.Tool("backtest", [Folder(id), FilesFolder(id)], .result)`) and `ClassMethod Run(dataset As %String = "")` that prints the four lines, or `The back-test could not run: <GetOneStatusText>` on an error status; no `Catch` that hides a status -- the command's entry point (AC 4). Follow the ObjectScript pre-write checklist.
- `docs/readme/70-back-test.md` -- NEW: heading, one sentence of what it compares (AC wording, supplier shipments of the supplied dataset), the result table (Estimate | Mean absolute error in days) with each number right after its `<!-- expected: supplied/2026-12-11/backtest/<figure> -->` marker, the count sentence with its marker, "run this in the repository's folder" + `<!-- ci-run: backtest -->` + the `sh` block with the command, and one sentence that it prints the number of shipments and the three errors (AC 5).
- `src/OcuDocket/Test/Ops/FigureGateTest.cls` -- add `backtest.json` to the pinned list (sorted position: first) and its doc ("nine files", the back-test's file, not an owner the gate reads) -- shared surface.
- `python/tests/test_backtest.py` -- NEW tier 1: every I/O matrix row except the two tier 2 rows; the supplied-dataset row reads the figures through `expected.read` with the as-of from `manifest.load(SUPPLIED)["snapshotDate"]`; an AST check that `backtest.py` imports only stdlib and `ocudocket_io`; a scan that none of the story's own files (`backtest.py`, `Backtest.cls`, `ci/tier2/backtest.test.sh`, both new test files) contains any of the four figure values read from the file (as text, `1667` also as `1,667`).
- `python/tests/test_readme_backtest.py` -- NEW tier 1: the part holds exactly the four markers, each naming a figure of the file; the `backtest` block equals the command in Always and the class file exists; on a temp root with all `docs/readme/*.md`, `expected/`, `python/{ocudocket,ocudocket_io,ocudocket_tools}`, `src/OcuDocket/Text` and `release/steps` = `0` + `back-test`, `ci/readme.py check` passes reading 4 back-test figures; a changed number in the copy FAILs naming the marker and both values; with `release/steps` = `0` the four markers are SKIPs; convention cases on a minimal temp root: a `zz_tool.py` with `STEP = "back-test"` is an owner, one without STEP is not (its marker FAILs as no plug-in), `STEP = "nope"` and a non-literal STEP each FAIL naming the module.
- `ci/tier2/backtest.test.sh` -- NEW tier 2 (found by `ci/tier.sh` convention): extracts the `backtest` block from `docs/readme/70-back-test.md`, runs it with `bash -c` inside `dir=` of `ci/stack.sh info --name "$OCD_TIER_STACK"`, checks the four lines exactly against `expected/` of `OCD_TIER_ROOT` (read with `python3 -I` and `ocudocket_io.expected`); then `Do ##class(OcuDocket.Ops.Backtest).Run("nosuch")` via `ci/stack.sh session` prints the could-not-run line; prints `backtest_fails=<n>`. Writes no state, so no restore needed.

**Acceptance Criteria:**
- Given the supplied dataset, when `python/tests/test_backtest.py` runs, then it counts the delivered shipments and gives the three errors, and each equals `backtest.json` (1,667; 1.43, 2.09, 2.19 as measured).
- Given the figures, when anything but `backtest.json` is searched among the story's files and the README parts (with `back-test` on), then no figure is stated outside the file or its markers.
- Given a stack from `ci/stack.sh up`, when the README's `backtest` command runs verbatim in the stack's folder, then it prints the shipment count and the three estimates with their errors, equal to `backtest.json`, through `Bridge.Tool` (no bridge file changed: `git diff --stat` shows none under `src/OcuDocket/Rules/`, `python/ocudocket/plugins.py`).
- Given `docs/readme/70-back-test.md`, when `ci/readme.py check` runs on the repository and on a root with `back-test` on, then both pass, the second comparing the 4 figures.

### Review Findings

Code review 2026-12-10 (`bmad-code-review`, tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `fddb0521..HEAD` plus QA's working tree). 42 raw findings: 18 kept and grouped into 11 entries (high 0, medium 2, low 9), all patch; 0 decision-needed, 0 defer; 24 rejected (appendix). Fields: severity; fix-risk; footprint; spec-status.

- [x] [Review][Patch] `tool_owners` copies the module-level STEP walk of `ci/steps.py` `step_nodes` (and of `plugins._step_of`), and the copy already disagrees with them (every assignment judged instead of the last; `STEP: str` with no value a FAIL instead of no STEP) -- medium (Rule 2; the README check and the step scan can judge one module differently); fix-risk low (`readme.py` already imports `steps`; the Convention tests cover it); in-story; clear [ci/readme.py:153]
- [x] [Review][Patch] `BacktestTest.Figures` reads `expected/supplied/<Config.AsOf()>/`, so the test depends on the install's as-of date (and the literal `supplied`), which the back-test ignores; the file exists only under the snapshot date -- medium (Rule 19 hermeticity: a false red on an install with another as-of); fix-risk low (one path; read `expected/<Config.Dataset()>/<Config.ManifestAsOf(dataset)>/` as the tier 1 test and tier 2 do); in-story; clear [src/OcuDocket/Test/Ops/BacktestTest.cls:12]
- [x] [Review][Patch] The figure scan's `STORY_FILES` leaves out the story's `src/OcuDocket/Test/Ops/BacktestTest.cls` (QA), `src/OcuDocket/Test/Ops/FigureGateTest.cls` and `ci/readme.py` -- low; fix-risk low; in-story; clear [python/tests/test_backtest.py:19]
- [x] [Review][Patch] The `ci/readme.py` docs half follow the change: the module doc's last sentence and the `loaded_figures` doc do not name the area and tool owners among the loaded owners, and the tool paragraph does not say the install's figure gate does not read a tool's file -- low; fix-risk low (doc only); in-story; clear [ci/readme.py:21,197]
- [x] [Review][Patch] No test covers a tool module that cannot be parsed (`FAIL readme: the tool <module> cannot be read`) or the annotated forms `STEP: str = "back-test"` and `STEP: str` -- low; fix-risk low (test only); in-story; clear [python/tests/test_readme_backtest.py:134]
- [x] [Review][Patch] Tier 2 check (b) accepts any non-empty text after the could-not-run prefix: `Run` printing `GetErrorText` (an `ERROR #` prefix) or a text that does not name the dataset would pass -- low; fix-risk low (two more conditions); in-story; clear [ci/tier2/backtest.test.sh:85]
- [x] [Review][Patch] Tier 2 ignores the block extractor's status, so a `backtest` block whose fence never closes runs the rest of the README part with `bash -c`; the sibling `ci/tier2/lots.test.sh` empties the text (`|| text=""`) -- low; fix-risk low; in-story; clear [ci/tier2/backtest.test.sh:60]
- [x] [Review][Patch] The standard-library loop of the import test cannot fail once the exact name list is asserted -- low (Rule 19: an assertion that cannot fail); fix-risk low (delete it); in-story; clear [python/tests/test_backtest.py:160]
- [x] [Review][Patch] Epic AC 1's clauses "reads the dataset through `ocudocket_io` and depends on no step 3 file" and "no as-of clamp" have pinning tests (`test_the_tool_imports_only_the_standard_library_and_ocudocket_io`, `test_the_ship_date_estimate_has_no_as_of_clamp`) but no `mutation:` line -- low (Rule 19, closed in this pass); fix-risk low; in-story; clear [## Verification]
- [x] [Review][Patch] The class doc of `OcuDocket.Ops.Backtest` names the folder `expected/supplied/2026-12-11/` literally, while every other story file works the date out from the manifest -- low; fix-risk low (doc only); in-story; clear [src/OcuDocket/Ops/Backtest.cls:4]
- [x] [Review][Patch] The `FigureGateTest` doc adds a second "no owner is named X, so the gate never reads it" sentence for `backtest.json` beside the existing one, and leaves one overlong line -- low; fix-risk low (doc only); in-story; clear [src/OcuDocket/Test/Ops/FigureGateTest.cls:26]

**Rejected (24 rows; parts of kept rows that were not taken are listed last):**
- edge, blind, auditor (3 rows): a tool id equal to a plug-in, engine owner or area id replaces its step -- low: no tool shares a name today and the fix adds a guard; rejected at the implement review too
- edge: a tool file name that is no valid owner id (`Foo.py`, `a__b.py`) -- low: the expected reader then fails loudly; the fix adds a guard
- edge: a tool shipped as a package folder is not scanned -- false: tools are modules by the Story 1.10 convention; such a tool's markers would FAIL, not pass
- edge: `timedelta` overflow for a ShipDate at 9999-12-29 -- low: hash-verified dataset; adds a guard
- edge: a valid date followed by a malformed time is counted -- low: the spec compares the date part of verified CSV text
- edge: no `ID` column gives "the shipment None" -- low: the manifest-verified table has `ID`; adds a branch
- edge: no `DeliveryDate` column reads as "no delivered shipment" -- low: verified files; adds a guard
- edge: a dataset id such as `../x` reads other folders -- low: an operator argument of a console command already running with full rights; no trust boundary
- edge: `$FNumber(n, ",")` uses the locale's group separator -- low: the shipped image's locale prints a comma (tier 2 green); adds complexity
- edge: invalid JSON in the installed file makes `Figures()` throw -- false: the throw is a test error, red, never a false green
- edge: fewer than three estimates raise INVALID OREF in the loop -- false: recorded as a test error, red
- edge: stderr merged into the tier 2 comparison -- false: the spec calls for exactly four lines of output; noise is a real failure
- edge: the figure scan matches substrings of fixture literals -- low: the figures are frozen reference figures; the fix adds complexity
- blind: the tool-owner rule is tested only in the story's own test file -- low: the Convention cases use a `zz_tool.py` root and do not depend on `backtest.py`; moving them is not a direct fix
- blind: the README part gives only the Docker command, not the IPM form -- low, spec-bound: the AC scopes the one command to "a person with Docker and the repository"; new public text is a veto item
- blind, auditor (2 rows): the command measures the installed dataset while the table describes the supplied one -- low, spec-bound: the approved text claims nothing it does not do (it prints the figures of the install it runs on); only `supplied` exists today
- auditor: `FigureGateTest`'s pinned list will conflict with Epic 22's b2849997 (`step-3-engine.json`) -- low: a merge note, not a defect of this diff; a wrong merge turns `FigureGateTest` red; reported to the lead
- auditor: the delivered rule is implemented a second time beside `engine/deliveries.py` (AD-4) -- low, spec-bound: Always forbids the engine import and Design Notes give the copy's reason; the frozen count pins it
- auditor: the command reads the fetched CSV files, not the loaded tables -- low: a lead ruling (decide); the Docker install fetches them and tier 2 runs the command after an install
- auditor: `## Auto Run Result` lists neither `BacktestTest.cls` nor 35 tests -- rejected (a spec edit); `BacktestTest.cls` is reported to the lead as a footprint extension
- verification-gap (other): QA's two files are uncommitted; `Supplied.*` needs the host cache; tier 2 relies on earlier classes restoring `^OcuDocket.Config` -- notes, by design (the lead commits; `python-unit.test.sh` fetches first; every tier 2 class restores what it changes)
- parts of kept rows not taken: blind's "which is no plug-in" wording of `marker_owner` (pre-dates this change, for areas, and other tests assert it); verification-gap's "add epic AC 1 to this spec's AC list" (a spec edit; its clauses get `mutation:` lines instead) and "the no-bridge-file clause has no test" (a fact about the diff, checked at this review: `git diff --stat fddb0521 -- src/OcuDocket/Rules python/ocudocket/plugins.py` is empty); blind's "the last of two STEP lines wins without a finding" is folded into the Rule 2 entry (the last STEP counts, as in `ci/steps.py`)

## Spec Change Log

## Review Triage Log

### 2026-12-10 - Review pass
- verdicts: 24 findings - high 0, medium 0, low 24, false 0, maybe-false 0 (4 patched, 20 rejected as below the bar or spec-bound)
- findings:
  - `[low]` `[patch]` Blind: no mutation on `Backtest.Run`; verification-gap: AC 4 pinning script has no `mutation:` on the class - label swap and `FailureLine` change applied on `e281`, both red, lines written in `## Verification`
  - `[low]` `[patch]` Verification-gap: the tool owners' term in `self.loaded` is pinned by no test - added `test_a_figure_of_a_tool_owner_that_is_on_is_a_reference_figure_outside_its_marker`; dropping the term turned it red
  - `[low]` `[patch]` Blind and verification-gap: `test_the_repository_passes_as_shipped` fixed at 4 SKIP lines, wrong once `release/steps` has `back-test` - the expected skip count now follows `release/steps`
  - `[low]` `[patch]` Edge: the `main` docstring claims every error is a ValueError, but `csv_files.read` errors pass through - docstring corrected
  - `[low]` `[reject]` Blind: spec `Status:` line reads ready-for-dev - finalize writes the final Auto Run Result
  - `[low]` `[reject]` Blind: tier 2 (a) merges stderr and ignores the exit status - the AC is exactly four lines of output; stderr noise is a legitimate failure and the run was green
  - `[low]` `[reject]` Blind, Edge: tier 2 (b) reads only the matched line - the real `Run("nosuch")` prints one line and the failure mutation turned it red
  - `[low]` `[reject]` Blind, Edge: a tool module named like another owner replaces its step, and a bad STEP also drops the owner - no tool shares a name with an owner and the fix adds branches
  - `[low]` `[reject]` Blind: README part does not explain delivered, date part, clamp or failure output - new public sentences beyond the Design Notes list are an escalation; spec-bound
  - `[low]` `[reject]` Verification-gap: tier 1 needs the host cache and the manifest at import - by design, `python-unit.test.sh` fetches it first and the docstring says so
  - `[low]` `[reject]` Verification-gap: `test_the_module_names_its_step_as_a_string_literal` is redundant, and the as-of clamp test overlaps the 0.00 cases - neither can pass with its defect present
  - `[low]` `[reject]` Edge: `timedelta` overflow at ShipDate 9999-12-29 - theoretical, the dataset is hash-verified
  - `[low]` `[reject]` Edge: `csv_files.read` loads every table - spec decision (reader choice)
  - `[low]` `[reject]` Edge: `DATE_PART` accepts trailing text after `T` or a space - verified CSV input, date part only is compared
  - `[low]` `[reject]` Edge: dataset id with `..` reaches other folders - the id is an operator argument of a console command; no input crosses a trust boundary
  - `[low]` `[reject]` Edge: `Result` may not give an object - `Bridge.Tool` gives the plain result on OK
  - `[low]` `[reject]` Edge: multi-line status text prints several lines - plain single-line ValueError texts
  - `[low]` `[reject]` Edge: unreadable tools folder and annotation-only `STEP` - theoretical
  - `[low]` `[reject]` Edge: tier 2 reader exit status unchecked - partial output already fails the comparison
  - `[low]` `[reject]` Edge claims on the `main` and `Run` contracts - duplicates of the docstring and multi-line rows above
  - `[low]` `[reject]` Intent auditor: the command surface is exercised only by tier 2 - descriptive; spec-bound (AC 3 names a stack)
  - `[low]` `[reject]` Intent auditor: the output strings exist in the class and in the tier 2 script - the script holds labels only; figures come from the file
  - `[low]` `[reject]` Intent auditor: `FigureGateTest` comment and step gating - descriptive, no defect
  - `[low]` `[reject]` Intent auditor: `Bridge.Tool` seam checked only on the stack - descriptive, covered by tier 2
  - `[low]` `[reject]` Intent auditor: args mapping differs on host and instance - descriptive, covered by tier 2

## Design Notes

**Measured 2026-12-10 (throwaway Python over the host cache via `ocudocket_io.csv_files`, commit 90f15b9 of the dataset):** `SC_Data.SupplyShipment` 1,777 rows: 1,667 `Delivered` and 110 `Shipped`; exactly the 1,667 `Delivered` rows record a `DeliveryDate`, and none of them lacks `ShipDate`, `ETA` or `RequestedDeliveryDate`. Every time of day in the four columns is `09:00:00`, so date-part and full-time differences agree. Sums of absolute errors: 2,391, 3,492, 3,646 days → means 1.4343, 2.0948, 2.1872 → 1.43, 2.09, 2.19 (no rounding tie). These equal the AC: no intent gap.

**Governing ADs:** AD-1 (tool in `ocudocket_tools`, reads through `ocudocket_io`; only `Rules` imports Python; no pip; `ci/layers.py` stays green), AD-2 (expected file, README part, tier 2 script and tests added as files found by convention; the README check's tool owners are found by convention, no list appended), AD-3 (no clock: dataset dates only), AD-4 (one owner of each figure: the back-test's file), AD-21 (figures only under `expected/`; tests and README check read them), AD-22 (tier 1 without instance; tier 2 on a stack).

**Decided in-stage:**
- Reader: in the instance the tool reads the fetched, hash-verified CSV files (`Product.Dataset.FilesFolder`) with `csv_files.read`, because the tables reader's `COLUMNS` carries no `ETA` and editing `ocudocket_io` is out of bounds. Same files as the tier 1 host cache, so the same answer.
- Copy, not extend (Rule 2): the back-test reads four columns of the shipment table itself instead of `engine.deliveries.supply_shipments`, which has no ETA, sits in `engine/**` (Epic 22 is changing it) and the AC requires the back-test's own measure in its own module. The delivered rule (`DeliveryDate` recorded) and the date-part comparison match the engine's.
- Expected file under the snapshot date's folder only (`2026-12-11`, the default as-of): the back-test does not depend on the as-of date, so no copy under `2026-12-14` (one place).
- Step: `STEP = "back-test"` (the lane's step); with `release/steps` = `0` the shipped README check skips the four markers, as it does for every step-off owner (pack-first pattern); the README test proves them with the step on.
- README check owner by convention (module-level `STEP` of a tool) instead of appending to `AREAS` (AD-2: no shared list).
- Entry class in `OcuDocket.Ops` (precedent: `Ops.Figures` calls the bridge and `Product.Dataset`); `Run` takes an optional dataset id (default the installed one) so the failure path is testable.
- Command uses `-T` so it runs the same with and without a terminal.
- New public text: README heading "The back-test of the arrival estimates"; sentences "The back-test compares three arrival estimates with the actual delivery date over every delivered supplier shipment in the supplied dataset, as the mean absolute error in days.", "The table covers <n> delivered shipments.", "To run it after the install, run this in the repository's folder:", "It prints the number of shipments and the mean absolute error of each estimate."; table header "Estimate | Mean absolute error in days"; command output header "Back-test over <n> delivered shipments, mean absolute error in days:" and labels as in Always; error line "The back-test could not run: <text>".

**Integration ACs (Rule 1/2):** consumer `OcuDocket.Ops.Backtest` (the README command) reads the tool through `Bridge.Tool` and prints the four lines, pinned by `ci/tier2/backtest.test.sh`. Consumed-by: Epic 30 (README assembly and README check consume `docs/readme/70-back-test.md` and `backtest.json`). Consumes: Story 1.10 `Bridge.Tool`; `ocudocket_io.csv_files`, `manifest`, `expected`; `OcuDocket.Product.Dataset.Folder`/`FilesFolder`; `Core.Config.Dataset`.

**Footprint extensions (report to the lead):** `ci/readme.py`, `src/OcuDocket/Ops/Backtest.cls` (new), `src/OcuDocket/Test/Ops/FigureGateTest.cls`, `ci/tier2/backtest.test.sh` (new). No held, contended or shared file is edited; no held list needs a new name (`module.xml` and `package-files.test.sh` copy `expected/` and `python/ocudocket_tools/` as whole folders; `ci/tier.sh` finds `ci/tier2/*.test.sh` by glob).

Ledger inbox: none.

## Verification

Run every `ci/` script with `TMPDIR=<tmp>/claude-501/s/423686950931/scratchpad` (or the implementing session's own scratchpad). Each command is its own foreground call with `timeout: 600000`.

**Commands:**
- (loop) `cd python && python3 -I -B -m unittest discover -s tests -t . -p 'test_*backtest*.py'` -- expected: OK, 0 failures.
- (loop) `python3 -I ci/readme.py check` -- expected: PASS, 4 more SKIP lines than before (the back-test markers), no FAIL.
- (loop) `bash ci/tests/readme.test.sh` -- expected: exit 0, no FAIL.
- (once) `bash ci/tests/python-unit.test.sh` -- expected: PASS.
- (once) `bash ci/static-checks.sh` -- expected: exit 0 (layers, steps, signature, README markers green).
- (once) `docker compose ls -a | grep ocd-epic-28` empty, then `bash ci/stack.sh up --name e281` (with `OCD_STACK_CAP=8` only if it refuses at the cap) -- expected: `attempt=1`; note `url=`.
- (once) `OCD_TIER_STACK=e281 OCD_TIER_URL=<the url= line that up printed> OCD_TIER_ROOT=~/git/contests/contest-50/OcuDocket/.worktrees/epic-28 bash ci/tier2/backtest.test.sh` -- expected: `backtest_fails=0`.
- (once) `OcuDocket.Test.Ops.FigureGateTest` on `e281` via `ci/stack.sh session --name e281 SC` (`Set ^UnitTestRoot = "/tmp/ocd-unit"`, `DebugRunTestCase("OcuDocket/Test", "OcuDocket.Test.Ops.FigureGateTest", "/nodelete")`) -- expected: 3 of 3 passed.
- (once) `bash ci/stack.sh down --name e281`, then `docker compose ls -a | grep ocd-epic-28` empty.

**Shared surfaces:** the as-of date's expected files (`OcuDocket.Test.Ops.FigureGateTest` pins the exact list; `python/tests/test_expected.py` reads the repository's files by owner); the README check's owners and loaded figures (`ci/readme.py`, `ci/tests/readme.test.sh`, every `python/tests/test_readme_*.py` that runs it on a temp root); the tool package (`python/tests/test_tree.py` empty-init pin; the bridge digest covers `ocudocket_tools`, so a running instance must restart after the copy); the tier 2 script set (`ci/tier.sh` glob); the README parts (`ci/static-checks.sh` ci-run markers, `ci/release-tree.sh` assembly). Every test added or changed passes on a fresh environment, in either order.

**Planned mutations (Rule 19; record the observed result as `mutation: ... → ...`):** AC 1: `3` days → `2` in `backtest.py` → `test_backtest` supplied row red. AC 2/3: `"1.43"` → `"1.44"` in `backtest.json` → `test_backtest` and `test_readme_backtest` red; a figure literal added to `backtest.py` → the scan test red. AC 4: swap two labels or errors in `Backtest.Run` on the stack → `backtest.test.sh` red. AC 5: README number changed → `test_readme_backtest` red; tool-owner scan removed from `readme.py` → `test_readme_backtest` red. FigureGate: pin without `backtest.json` → `TestThePackageHoldsNoExpectedFileButTheEngineFiles` red on `e281`.

**Observed mutations (implement stage, tier 1; each reverted, `git status --short` and `git diff --stat` identical afterwards):**
- mutation: `SHIP_DAYS = 3` -> `2` in `backtest.py` -> `test_backtest` red (the supplied-dataset row and the edge rows, 8 failures)
- mutation: `"1.43"` -> `"1.44"` in `backtest.json` -> `test_backtest` red (1 failure) and `test_readme_backtest` red (2 failures)
- mutation: a figure literal added to `backtest.py` -> `test_backtest` red (`test_no_file_of_the_story_states_a_figure_value`)
- mutation: README number `1.43` -> `1.44` in `70-back-test.md` -> `test_readme_backtest` red (2 failures)
- mutation: tool-owner scan removed from `ci/readme.py` (`tools = {}`) -> `test_readme_backtest` red (12 failures)
- mutation: `"1.43"` -> `"1.44"` in `backtest.json` read by `ci/tier2/backtest.test.sh` on `e281` -> check (a) red (`backtest_fails=1`); file restored from a copy
- mutation: label and error swapped in the `Write` of `Backtest.Run` (class loaded on `e281`) -> `ci/tier2/backtest.test.sh` check (a) red (`backtest_fails=1`)
- mutation: `FailureLine` text changed in `Backtest.cls` (class loaded on `e281`) -> `ci/tier2/backtest.test.sh` check (b) red (`backtest_fails=1`); the tree's class unchanged
- mutation: the tool-owner term dropped from `self.loaded` in `ci/readme.py` -> `test_readme_backtest` `test_a_figure_of_a_tool_owner_that_is_on_is_a_reference_figure_outside_its_marker` red; file restored from a copy
- mutation: `backtest.json ` removed from the pinned list of `FigureGateTest` (compiled on `e281`) -> `TestThePackageHoldsNoExpectedFileButTheEngineFiles` red; the tree's class unchanged
- stack run: `ci/tier2/backtest.test.sh` `backtest_fails=0`; `FigureGateTest` all passed on `e281`; `e281` torn down

**QA stage (2026-12-10), added tests and observed mutations:**
- (QA) `src/OcuDocket/Test/Ops/BacktestTest.cls` -- NEW tier 2 `%UnitTest` (3 tests): `Result()` on the installed dataset equals the installed `backtest.json` (count, figure names, labels, errors); no dataset named equals the installed dataset by name; `Result("nosuch")` is an error status, empty answer, plain text naming the dataset. Found by `ci/tier.sh` (every `OcuDocket.Test.*Test`); passed on the throwaway stack `e281q`.
- (QA) `python/tests/test_backtest.py` -- added `test_the_tool_reads_no_clock` (AD-3: no `today`, `now`, `time` ... call in `backtest.py`; the import test allowed `datetime`, so a clock read was pinned by nothing).
- mutation: `date.today()` added to `measure` in `backtest.py` -> `test_backtest` `test_the_tool_reads_no_clock` red (1 failure); file restored from a copy, `git status --short` unchanged
- mutation: tool name `"backtest"` -> `"backtes"` in `Backtest.Result` (changed in the class of `e281q`) -> `BacktestTest` red (`TestTheInstalledDatasetGivesTheCountAndTheThreeErrorsOfTheExpectedFile` and `TestNoDatasetNamedReadsTheInstalledDataset`); tree's class unchanged, class reloaded from the tree
- mutation: `If dataset = ""` guard dropped in `Backtest.Result` (changed in the class of `e281q`) -> `BacktestTest` `TestADatasetThatIsNotInstalledIsAnErrorStatusWithPlainText` red (3 asserts); tree's class unchanged, class reloaded from the tree
- stack run (QA): `ci/tier2/backtest.test.sh` `backtest_fails=0`; `BacktestTest` and `FigureGateTest` all passed on `e281q`; `e281q` torn down (`docker compose ls -a | grep ocd-epic-28` empty); `test_expected.py` OK (52); `python-unit.test.sh` PASS (1251 tests); `static-checks.sh` exit 0; `git diff --stat fddb0521..HEAD` shows no file under `src/OcuDocket/Rules/`, `python/ocudocket/plugins.py`, `python/ocudocket_io/`, `python/ocudocket/engine/` or `contract/`.

**Code review stage (2026-12-10), patches and observed mutations** (tier 1 mutations on a scratchpad backup, restored by copy; `git status --short` and `git diff --stat` identical afterwards; stack mutations on the class of `e281r` only, the tree's class unchanged):
- (CR) `ci/readme.py` `tool_owners` reads STEP through `steps.step_nodes` (the last module-level STEP counts); docs name the tool and area owners among the loaded owners. `python/tests/test_readme_backtest.py`: the owner case also covers `STEP: str = "back-test"` and two STEP lines, the no-owner case `STEP: str`, and a new case a module that cannot be parsed. `python/tests/test_backtest.py`: `STORY_FILES` adds `BacktestTest.cls`, `FigureGateTest.cls` and `ci/readme.py`; the standard-library loop that could not fail is gone. `BacktestTest.Figures` reads `expected/<Config.Dataset()>/<Config.ManifestAsOf(dataset)>/`. `ci/tier2/backtest.test.sh`: an extractor failure empties the command; check (b) also requires plain text naming the dataset. Doc comments of `Backtest.cls` and `FigureGateTest.cls`.
- mutation: `from ocudocket.engine import deliveries` appended to `backtest.py` -> `test_backtest` `test_the_tool_imports_only_the_standard_library_and_ocudocket_io` red (epic AC 1: reads through `ocudocket_io`, no step 3 or engine file)
- mutation: `estimate = max(estimate, date(2026, 12, 11))` after the 3 days in `measure` -> `test_backtest` red, 7 failures, among them `test_the_ship_date_estimate_has_no_as_of_clamp` (epic AC 1: no as-of clamp)
- mutation: `value = values[-1]` -> `values[0]` in `ci/readme.py` `tool_owners` -> `test_readme_backtest` `test_a_module_with_a_step_literal_is_an_owner_named_after_the_module` red (subtest of two STEP lines)
- mutation: the FAIL line of a tool that cannot be read dropped from `ci/readme.py` -> `test_readme_backtest` `test_a_module_that_cannot_be_parsed_fails_naming_the_module` red
- mutation: the `backtest.eta` value of `backtest.json` written into the class doc of `BacktestTest.cls` -> `test_backtest` `test_no_file_of_the_story_states_a_figure_value` red
- mutation: `Figures` put back to `Config.AsOf()` on `e281r` with `^OcuDocket.Config("asOf")` = `2026-12-14` -> `BacktestTest` `TestTheInstalledDatasetGivesTheCountAndTheThreeErrorsOfTheExpectedFile` red; the patched class under the same as-of passes 3 of 3; as-of and class restored
- mutation: `GetOneStatusText` -> `GetErrorText` in `Backtest.Run` on `e281r` -> `ci/tier2/backtest.test.sh` check (b) red (`backtest_fails=1`, the line carried `ERROR #5001:`); restored, green again
- stack run (CR): `e281r` from the patched tree (`attempt=1`): `ci/tier2/backtest.test.sh` `backtest_fails=0`; `BacktestTest` 3 of 3 and `FigureGateTest` 3 of 3 passed; `e281r` torn down (`docker compose ls -a | grep ocd-epic-28` empty). Tier 1: the two back-test files OK (36 tests); `ci/readme.py check` PASS (138 skipped); `ci/tests/readme.test.sh` exit 0 (53 PASS); `ci/tests/python-unit.test.sh` PASS (1252 tests); `ci/static-checks.sh` exit 0. With every step of `ci/steps.py` on in a copy of the tree, `ci/readme.py check` PASS (108 figures, 0 skipped).

## Auto Run Result

Status: done
Blocking condition: none

Implement stage, 2026-12-10. The back-test is published: `python/ocudocket_tools/backtest.py` (`STEP`, `measure`, `main`), the one expected file `expected/supplied/2026-12-11/backtest.json`, the command class `OcuDocket.Ops.Backtest` (`Result`, `Run`), the README part `docs/readme/70-back-test.md`, tool owners by convention in `ci/readme.py`, the tier 2 script `ci/tier2/backtest.test.sh`, and two tier 1 test files (34 tests).

Files changed: `python/ocudocket_tools/backtest.py`, `expected/supplied/2026-12-11/backtest.json`, `src/OcuDocket/Ops/Backtest.cls`, `docs/readme/70-back-test.md`, `ci/readme.py`, `src/OcuDocket/Test/Ops/FigureGateTest.cls`, `ci/tier2/backtest.test.sh`, `python/tests/test_backtest.py`, `python/tests/test_readme_backtest.py`, this spec.

Footprint extensions (the lead lists them): `ci/readme.py`, `src/OcuDocket/Ops/Backtest.cls` (new), `src/OcuDocket/Test/Ops/FigureGateTest.cls`, `ci/tier2/backtest.test.sh` (new). No held, contended, shared or bridge file was edited.

Review: 24 findings, 4 patched (all low), 0 deferred, 20 rejected with reasons in the triage log. Follow-up review recommended: false (no high, no medium patched).

Verification: the two new test files OK (34 tests); `ci/readme.py check` PASS with 4 more SKIP lines; `ci/tests/readme.test.sh` exit 0; `ci/tests/python-unit.test.sh` PASS (1250 tests); `ci/static-checks.sh` exit 0. On the throwaway stack `e281`: `ci/tier2/backtest.test.sh` `backtest_fails=0`; `OcuDocket.Test.Ops.FigureGateTest` all passed; the Rule 19 mutations are recorded under `## Verification`. Stack `e281` was started twice (once for verification, once for the `Backtest.Run` mutations) and torn down each time; `docker compose ls -a | grep ocd-epic-28` is empty.

Residual risks: the instance must restart after the tool copy (bridge digest covers `ocudocket_tools`); the class `Run` has no `%UnitTest` class of its own and is pinned by tier 2 only.
