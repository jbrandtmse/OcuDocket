---
title: 'Story 1.14: The install compares the reference figures before it reports ready, and the README is checked against the same answers'
type: 'feature'
created: '2026-12-02'
status: 'done'
baseline_revision: 'bae86fdb226ce0f6d4a478907bde8306154a4aff'
baseline_commit: 'bae86fdb226ce0f6d4a478907bde8306154a4aff'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Nothing compares the figures under `expected/` with what the rules core works from the loaded tables, so an install can report ready while its figures differ from the README's answers. An instance that held data before an IPM install is accepted even when there is nothing to compare it with. No check ties the README's figures and KPI definitions to `expected/` and the catalog. The IPM part of the README also claims more than the product does (DW-20), and the Docker path's `RESULT FAILED` line for a failing step after the install has no test (DW-49).

**Approach:** A loaded plug-in may expose `figures(tables, context)`. The installer gets two steps. A gate right after the plug-in scan reads the loaded plug-ins' expected files and stops an instance that held data with no figure to compare. A comparison after the dataset load has the core work every figure through one `Bridge.Call`, prints one `CHECK` line per match, and stops at the first difference with a plain message that says to install on a clean instance. A tier 1 `ci/readme.py check` ties README markers to `expected/` and the catalog. New install-tier cases prove both paths with a test-only plug-in. The IPM README part is reworded to claim only what the product does.

## Boundaries & Constraints

**Always:**
- Expected answers live only at `expected/<dataset>/<as-of>/<owner>.json` (AD-2, AD-21). The file is `{"figures": {"<name>": <value>}}`. A name matches `[a-z0-9]+([.-][a-z0-9]+)*`. A value is an integer or a string; a decimal is a string. In this story an owner is the id of a plug-in that `Bridge.Plugins()` lists. Only the files of loaded plug-ins, for the recorded dataset and as-of date, are read. Any other file is never opened: a step-off plug-in's file, an owner that is no plug-in, another as-of folder.
- The core stays pure (AD-1): `ocudocket/plugins.py` calls each plug-in's `figures` on plain data. `ocudocket_io` reads the files and the tables (`ocudocket_io.tables.read`). ObjectScript reaches Python only through `Rules.Bridge`. No figure is worked in ObjectScript, and no float crosses the bridge.
- Installer order: `Dataset.Check(id, .plan)` → `Config.Record` → [demo] `LiftRule` → [demo] `EnsureShared` → `RemoveStale` → `WriteSignIn` → `CheckPlugins` → **`CheckFigures(held)`** → [demo off] `EnsureUser` → `EnableAnalytics` → `RunDeclarations` → `Dataset.Load` → **`CompareFigures()`** → [demo] `Secure` → `ScheduleAfterInstall` → `RecordInstallEnded`. `held` = no earlier install has ended, and the plan is not `all`. So the stop for "held data, nothing to compare" writes nothing to the product, and a reload or a repeat run never takes it.
- The tables are read only when at least one figure is to be compared. The shipped tree has no plug-in, so it adds no table read to the install.
- Both stops use one sentence, then the detail, then the clean-instance sentence (parameter texts under Design Notes). The first figure that differs is the first in owner order, then in file order. Each passed figure prints `CHECK <owner>/<name> is <value>, as expected/<dataset>/<as-of>/<owner>.json says`. install.sh and after-start.sh already carry `CHECK` lines through, so neither changes.
- Each test-only plug-in, expected file, command, README file and catalog entry is written at run time into a tree copy or a temp root, and none is committed. Every install-tier case runs on a stack it starts and always removes. Nothing installs on slot A.
- README text uses US spelling and claims only what the product does. The pinned phrases of `40-ipm.md` stay.

**Never:**
- No shipped plug-in and no shipped expected file: the real figures are Epic 2's (`BridgeTest.TestThePackageShipsNoPlugIn` stays).
- No edit to `README.md`, `release/steps`, `install.sh`, `docker/after-start.sh` or `docker/after-start.cos`.
- No change to the dataset gate's three cases or to the dataset `CHECK` lines. No new dependency.
- The figure stop after the load claims no more than U-10 allows. It may leave `ocudocket_service` and `SC.Data.OcuSetting`. Nothing else of OcuDocket remains after it.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Shipped tree | clean instance, Docker or IPM, no plug-in | no figure `CHECK` line; install succeeds as today | none |
| Figures match (IPM `loaded`, `--stops` run 2) | test-only `zz-figures` (STEP 0) + matching `expected/supplied/<snapshot>/zz-figures.json` | after the 17 dataset lines, one `CHECK zz-figures/<name> …` line per figure, in file order (`carrier-rows`, `minimum-days`, `as-of`) | none |
| Unread files | the same tree also holds a wrong-valued file for a `back-test` plug-in, `zz-nobody.json`, and `expected/supplied/2026-12-14/zz-figures.json` | none of them is read; the install passes | none |
| Figure differs, IPM first install | `minimum-days` expected `"22"` | `Activate FAILURE`; the stop names `zz-figures/minimum-days`, works out `21`, says `22`, names its file, ends with the clean-instance sentence; a `CHECK` line for `carrier-rows` only; every product table empty after the rollback (E-90) | nothing of OcuDocket remains but U-10's two (printed `figures_residue=`) |
| Figure differs, Docker first install | the same, through the README's `install` block | `install.sh` exits 1 showing the same stop; the log has `STEP package FAILED` and `RESULT FAILED …` (the log line keeps the package manager's `ERROR #5001: ` prefix, DW-13; install.sh output and the `failed` file have none) [AMENDED 2026-12-02, lead after code review] without `ERROR #`; `failed` holds the line; no `flag`, `saved/` or `ready`; module `ocudocket` not installed | as above |
| Held, nothing to compare (IPM `unchecked`) | the product's loader filled the 16 main tables; shipped tree | the stop with the no-figures detail and the same clean-instance sentence, before anything is written: no `CHECK` line, no loader line | nothing remains; tables as before |
| Reload or repeat run | an earlier install has ended | the comparison runs again; the held stop never applies | none |
| Malformed file of a loaded plug-in | bad JSON, a float, an unknown top-level key, an empty `figures` | the gate stops: "the reference figures could not be read", naming the file | tier 1 |
| Figure not worked out | expected file, but the plug-in has no `figures` or omits the name | the first-difference stop with "the install does not work it out" | tier 1 |
| Bad `figures` result | not a dict, a float, a bad name | `PluginError` naming the module | tier 1 |
| After-install fails, Docker first install (DW-49) | figures match + test-only install-time command `ZzStop` (order 1) whose `Run` fails | the log has `STEP after-install FAILED`, then `RESULT FAILED OcuDocket was not installed: the install-time command OcuDocket.Test.Flow.ZzStop did not end applied.` (no `ERROR #`); `failed` holds `OcuDocket could not be installed: …`; no `flag`, `saved/` or `ready`; install.sh exits 1 | none |
| README check | marked figures and definitions equal to `expected/` and the catalog | PASS with the counts | the first difference fails naming the part, the marker and both values; see Design Notes |

</intent-contract>

## Code Map

- `src/OcuDocket/Ops/Installer.cls` -- `Install()` L87-129 (order; cleanup when `'earlier`). `CheckPlugins()` L253 + `PluginMessage` is the gate pattern for `CheckFigures`. `CommandMessage` + `$Replace` L471 is the fill pattern. Its texts are class parameters.
- `src/OcuDocket/Product/Dataset.cls` -- `Check(id)` L232 = `Decide(id,.manifest,.counts,.plan)`; `Plan()` L142-175 returns `all|main|bom|none|refuse:`; `Folder(id)`, `CheckLine` L34.
- `src/OcuDocket/Core/Context.cls` -- `Dataset`, `AsOf`, `Horizon`, `Settings` (`%DynamicObject`); `Load(.context)`.
- `src/OcuDocket/Rules/Bridge.cls` -- `Plugins(.list)` gives `[{group,id,step}]`. `Call(target,args,.result)`. `Invoke` passes through the plain error text of the modules in its tuple (`ocudocket.plugins`, `ocudocket.plain`, `ocudocket_io.manifest`).
- `python/ocudocket/plugins.py` -- `scan(steps)`; `_check` (KIND/detect/plan); `PluginError`; module = `ocudocket.<group>.<id with _>`.
- `python/ocudocket_io/tables.py` `read(manifest, query=None)`; `manifest.py` `load(folder)`.
- `python/tests/test_plugins.py` -- the `ProbePackages` temp-package fixture; `test_readers.py` for the `query=` fake.
- `src/OcuDocket/Test/Ops/InstallerTest.cls` -- `TestInstallRecordsItsEndLast` L50-101 pins the order by `$Find`; `Source(method)`.
- `ci/install-tier.sh` -- header L1-150; option parse L159-240 (`--ipm` case names L225, default list L240); `checks_ok` L908 (prefixed regex `^CHECK `); `run_block`, `in_tree`, `down_tree`, the `-custom` stack (L56-60 doc; `custom` cleanup L273) is the pattern for a README install that must fail; IPM: `ipm_up/ipm_down` L2969-2995, `ipm_blocks` L3007, `remains`/`nothing_remains` L3014-3048 (14 RES lines), `case_loaded` L3257 and `case_other` L3288 share the loader-fixture lines, case loop L3321; `--changes` probes L1748+ and `write_press_probes` L594 are the command-probe pattern.
- `ci/static-checks.sh` -- section 5/5b README checks L108-175: pinned `40-ipm.md` phrases L172 and the stop-message quote. `ci/tests/static-checks.test.sh` L82-99 holds the `40-ipm.md` mutants.
- `ci/catalogs.py` `collect(root, findings)` gives `{key: (rel, prefix, text, allow)}`. `KEY` = `<prefix>.<area>.<name>`.
- `docs/readme/40-ipm.md` -- the IPM part (DW-20).
- `.github/workflows/ci.yml` L100-139 -- the install job steps, and the IPM step named "its six cases" (DW-52's reopen probe). `ci/tests/package-files.test.sh` L283-290 pins the step order.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- rows end at E-123. `ci/tests/addendum.test.sh` pins the rows.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/plugins.py` -- `_check`: `figures`, when present, must be callable. Add `figures(listed, tables, context)` → `{id: {name: value}}`, one entry for each listed plug-in that has `figures`. It returns only plain values: ints (not bool) or strings, with names matching the pattern. Anything else raises `PluginError` naming the module. Extend the module, never copy it.
- `python/ocudocket_io/expected.py` (new) -- `ExpectedError` (plain text that names the file). `read(folder, dataset, as_of, owners)` → `[{owner, file, figures}]` for each owner that has a file, in sorted owner order and file order. `file` is `expected/<dataset>/<as-of>/<owner>.json`. `compare(folder, dataset_folder, dataset, as_of, listed, context, query=None)` returns `{"compared": [{figure, value, file}], "difference": null | {figure, file, expected, worked}}`. It returns early, with no table read, when there is no figure. Otherwise it reads the tables (`tables.read(manifest.load(dataset_folder), query)`) and calls `plugins.figures`. Equality is by `Decimal` when both sides are numeric, else exact. A figure that is not worked out has `worked` null.
- `src/OcuDocket/Rules/Bridge.cls` -- add `ocudocket_io.expected` to `Invoke`'s pass-through tuple.
- `src/OcuDocket/Core/Context.cls` -- `Method Plain() As %DynamicObject`: `{dataset, asOf, horizon, settings}`, for every bridge call that needs the context.
- `src/OcuDocket/Product/Dataset.cls` -- `Check(id, Output plan As %String)`, still only `Decide`.
- `src/OcuDocket/Ops/Installer.cls` -- the order above. `CheckFigures(held)`: `Plugins`, then one `Call` of `ocudocket_io.expected:read`. A read error is `ExpectedMessage` plus the plain text. A held instance with no figure is the stop with `NoFiguresDetail`. `CompareFigures()`: `Context.Load` + `Plain()`, then one `Call` of `ocudocket_io.expected:compare` with `PackageFolder()_"expected/"` and `Dataset.Folder(id)`. It writes the `CHECK` lines, then the stop with `DifferDetail` or `NotWorkedDetail`. A pure `Held(plan, earlier)` and a pure `FigureStop(detail)` serve the tests. Doc comments say the new steps.
- `src/OcuDocket/Test/Ops/InstallerTest.cls` -- order test: `CheckFigures(held)` right after `CheckPlugins`, `CompareFigures()` after `Dataset.Load` and before `Secure`; both in the `If $$$ISOK(sc)` chain. `Held` truth table. `FigureStop` starts with the shared sentence and ends with the clean-instance sentence, in all three variants. `src/OcuDocket/Test/Core/ContextTest.cls` -- `Plain()` on a constructed context.
- `python/tests/test_expected.py` (new), and extend `test_plugins.py` -- the tier 1 matrix rows. The tests use temp folders and a fake `query`.
- `ci/readme.py` (new, standard library) -- `check [root]`. It scans `docs/readme/*.md` outside fenced blocks, imports `root/python` for `plugins.scan(release/steps ∪ {"0"})` and `expected.read`, and reuses `catalogs.collect`. Marker grammar and fail rules are under Design Notes. It prints PASS/FAIL/SKIP lines and exits 1 on any FAIL.
- `ci/tests/readme.test.sh` (new, hermetic; the `clock.test.sh` pattern) -- a temp root holds a test-only README part, a catalog class `src/OcuDocket/Text/ZzFigures.cls` (key `zz.figures.carrier-rows`), a `zz_figures` plug-in and its expected file. The root passes. Then one mutant for each fail rule goes red, naming the difference. A step-off owner's marker is SKIP.
- `ci/static-checks.sh` -- run `python3 -I ci/readme.py check`. Update the header. `ci/tests/static-checks.test.sh` -- one mutant: a marker that names a missing figure fails. The `40-ipm.md` mutants follow the reworded text.
- `docs/readme/40-ipm.md` -- the reworded paragraphs (Design Notes; addresses DW-20). `ci/static-checks.sh` pins one phrase from the figure stop.
- `ci/install-tier.sh`:
  - `write_figures_probe <dir> <match|differs>`: writes the plug-in, its expected file and the unread files. Values come from the dir's manifest (`SC_Data.Carrier` rows, `snapshotDate`) and `"21"`.
  - Hoist the `loaded`/`other` loader fixture into one helper.
  - `nothing_remains <label> [allowed]` prints the allowed RES values.
  - `checks_ok` counts only `^CHECK SC_Data\.` lines.
  - IPM cases `figures` and `unchecked` (default list, usage, parse, header). `loaded` writes the probe (match) and asserts the three figure lines.
  - A new `--stops` run on `<tree>-stops` with two README installs and `docker compose down -v` between them: run 1 is the differing figure, run 2 is the match + `ZzStop` (DW-49). It always removes its project. It prints `stops_seconds=`.
  - Update the header comment.
- `.github/workflows/ci.yml` -- a `--stops` step after `--screen`; the IPM step renamed "its eight cases". `ci/tests/package-files.test.sh` -- the order pin.
- `addendum.md` + `ci/tests/addendum.test.sh` -- E-124: what a first install refused by the figure comparison leaves, on IPM and on Docker (measured `figures_residue=`). If anything beyond U-10's two remains, HALT with `## Clarification Needed`.

**Acceptance Criteria:**
- Given an install of a dataset at an as-of date with loaded plug-ins that have expected files, when the dataset and settings are loaded and the context is set, then the core works out every named figure through the bridge from the loaded tables, and each match is reported as a `CHECK` line (IPM `loaded`; `--stops` run 2 on Docker).
- Given an expected file with one value changed, when the install runs on either path, then it stops before ready and before any capture. The message names the first differing figure and says to install on a clean instance of the required image. Nothing of OcuDocket stays installed beyond U-10's recorded limit (IPM `figures`, `--stops` run 1).
- Given an instance that held business data before the install and has no expected files for its dataset and as-of date, when the IPM install runs, then it stops with the same message and writes nothing (IPM `unchecked`).
- Given the README assembled from `docs/readme/`, when the README check runs in CI (`ci/static-checks.sh`), then each figure it states is compared with `expected/`, and each KPI definition with the catalog, for the loaded plug-ins. The check fails naming the first difference. A figure equal to an expected figure is accepted only behind a marker (`ci/tests/readme.test.sh`).
- Given DW-20, when `40-ipm.md` is read, then it says "only what is missing" without "exactly", gives the after-load stop its own message, names `sam`/`ocudocket`, and states the figure stop.
- Given DW-49, when the step after a Docker first install fails, then the `RESULT FAILED` line, the `failed` marker and the missing capture are asserted (`--stops` run 2).

### Review Findings

Code review 2026-12-02 (cr stage, tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, all run on the epic-1 worktree; none failed). 46 layer findings plus 2 implementer notes and 1 reviewer finding, grouped into 21 entries; 18 rejected.

- [x] [Review][Decision] The IPM README part claims more than the shipped Epic 1 tree does — `docs/readme/40-ipm.md:26` gives the bill-of-materials-only load as an example, and lines 24/36 say "each figure that the files under `expected/` give"; with no expected file shipped, a held instance stops at `CheckFigures` (`--ipm unchecked`), and only loaded plug-ins' files are read (acceptance-auditor, blind-hunter, edge-case-hunter). Resolved: `by-design` (spec-bound): the sentences are the spec's DW-20 text ruled under U-32, the next paragraph states the no-figures stop, and the example holds once Epic 2 ships `expected/supplied/<default as-of>/` files for its plug-ins (AD-21; Consumed-by 2.1). Severity med, fix-risk med. Ledger DW-60.
- [x] [Review][Decision] A repeat IPM install after a setting changed stops on the figure comparison — `Installer.CompareFigures` works the figures from the context's current settings, and `expected/` holds the answers for the default settings; the spec's row "Reload or repeat run" runs the comparison again, so once a figure depends on a setting (the probe's `minimum-days`; Epic 2's real figures), a repeat `zpm load` after a settings command stops with "install on a clean instance" (edge-case-hunter). Docker is unaffected (`reload` restores the saved copy first). Resolved: `decision-pending owner=burndown` (product call for the decision sheet: compare with the declared defaults, skip the comparison on a repeat run, or accept). Severity med, fix-risk high. Ledger DW-61.
- [x] [Review][Patch] The two `--stops` cases share one tree copy, so `--stops after-install figures` runs `figures` with the other case's `ZzStop` probe in it (Rule 19 hermeticity, med) [ci/install-tier.sh:3180]
- [x] [Review][Patch] Two "names the figure" assertions cannot fail: `"x"` is always inside `expected/...` and `"1"` inside `ocdprobe1`/`ocdprobe31` [python/tests/test_expected.py:137; python/tests/test_plugins.py:189]
- [x] [Review][Patch] AC 5's after-load-stop clause ("names the table, its file and both row counts") has no pin, mutant or `mutation:` line [ci/static-checks.sh:176]
- [x] [Review][Patch] AC 4's CI wiring (the `readme.py check` line of `static-checks.sh`) has no `mutation:` line [ci/static-checks.sh:181]
- [x] [Review][Patch] The static-checks mutant for a README marker pins only that some FAIL came from `40-ipm.md`, not its reason [ci/tests/static-checks.test.sh:90]
- [x] [Review][Patch] The `--stops figures` header says the log's `RESULT FAILED` line has no `ERROR #`; the case, E-124 and the in-stage decision say it keeps the prefix [ci/install-tier.sh:129]
- [x] [Review][Patch] `CompareFigures`' doc comment says it "reads no table" with no figure to compare; it still loads the context, which reads `SC_Data.OcuSetting` [src/OcuDocket/Ops/Installer.cls:339]
- [x] [Review][Patch] The order test misses a reorder: nothing pins `held` before the gate or "right after" the plug-in scan, and two `$Find` order asserts pass when their subject is gone [src/OcuDocket/Test/Ops/InstallerTest.cls:81-83,149-151]
- [x] [Review][Patch] "before anything is written" stays in three places; the gate runs after `Config.Record`, `RemoveStale` and `WriteSignIn` [src/OcuDocket/Test/Ops/InstallerTest.cls:82; ci/install-tier.sh:166,3618]
- [x] [Review][Patch] `installer_text` prints nothing for a parameter it cannot find, and `grep -qF ""` then matches any line [ci/install-tier.sh:1106]
- [x] [Review][Patch] `--stops figures` never checks the product tables after the refused first install (the IPM case does) [ci/install-tier.sh:3210]
- [x] [Review][Patch] Dead `t0=$SECONDS` in `stops_figures`, which also overwrites the global `t0` [ci/install-tier.sh:3184]
- [x] [Review][Patch] `write_figures_probe` reads the snapshot date and the carriers' rows again; `probe_values` already gives both (Rule 2) [ci/install-tier.sh:1036]
- [x] [Review][Patch] `ci/readme.py` ignores a malformed marker (wrong number of path parts) and an unclosed definition marker silently [ci/readme.py:30-31,190]
- [x] [Review][Patch] The number behind a SKIP marker counts as unmarked, so it FAILs when it equals a loaded figure [ci/readme.py:190-202]
- [x] [Review][Patch] A file such as `.gitkeep` or `.DS_Store` under `expected/<dataset>/` fails `ci/readme.py` as an as-of date that is "not a plain name" [ci/readme.py:159-161]
- [x] [Review][Patch] The `readme.test.sh` header says each mutant names the part, the marker and both values; no mutant asserts the part [ci/tests/readme.test.sh:6]
- [x] [Review][Patch] E-124 says `--ipm unchecked` ran on "the same instance"; each IPM case has its own bare stack [_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md:E-124]
- [x] [Review][Defer] The Docker log's `RESULT FAILED` line for a refused figure keeps the package manager's `ERROR #5001: ` prefix [docker/after-start.cos:4] — deferred: pre-existing (after-start.cos builds the package step's reason with `GetErrorText`; the file may not change here). The matrix row's "without `ERROR #`" is wrong for the log line; the code is right under the Never list. install.sh and `failed` drop the prefix, and `--stops figures` asserts that. Ledger DW-13 (by-design) occurrence.

All 18 patches were applied in the review pass (option 1). Verified after them: `ci/static-checks.sh` 0 FAIL; `readme.test.sh` 36 PASS, `static-checks.test.sh` 60 PASS, `python-unit.test.sh` 107, `addendum.test.sh` 96, `tier-checks.test.sh` 38; slot A `InstallerTest` 15/15 (equal to its `Test` methods); on fresh trees `--stops after-install figures` (reverse order, `stops_seconds=79`) and `--stops` (`stops_seconds=88`), `--ipm figures`, `--ipm unchecked` and `--ipm loaded` all pass, and `ci/stack.sh ls` listed no stack after. Mutation lines for the new pins are under `## Verification`, Review additions.

**Rejected:**
- `low` `ci/readme.py` scans every step and imports step-off plug-ins (acceptance-auditor) — the wider scan is what tells a SKIP from "no plug-in"; a module that does not import is a defect whatever its step; the fix needs a second, non-importing enumeration.
- `low` `stops_fresh` drops build and teardown failures (edge-case-hunter) — no false pass: a stale image fails the case's own assertions; the earlier triage rejected it too.
- `low` `cp -R` of the stops copy is unchecked (edge-case-hunter) — fails loudly in `probe_values` and every assertion after it.
- `low` slot tokens such as `{file}` inside a figure value (edge-case-hunter) — figure names are pattern-bound; a value holding a literal slot is theoretical.
- `low` integers past ObjectScript's exact range (edge-case-hunter) — figures are counts, and money is a decimal string (AD-15).
- `low` a figure stop over 500 characters is cut in the Docker log (edge-case-hunter) — measured margin 91 characters (162 for owner, figure, file and values); a Docker first-install figure stop needs the hash-pinned dataset to disagree with shipped files. Real only past that length.
- `low` negative figures in README markers (edge-case-hunter, blind-hunter) — the spec's marker grammar has no sign.
- `low` an unclosed fenced block hides later markers (edge-case-hunter) — the part then renders visibly broken; unlikely.
- `low` a non-UTF-8 README part gives a traceback (edge-case-hunter) — a loud failure; committed parts are UTF-8.
- `low` a catalog entry with no text compares as `None` (edge-case-hunter) — still a FAIL naming the key.
- `low` an import failure inside `plugins.figures` escapes as `failed:` (edge-case-hunter) — the scan imported the module in the same process first.
- `low` one id in two groups (edge-case-hunter) — theoretical; the earlier triage rejected it too.
- `low` the sign-in paragraph's "Then" and its fixed password (blind-hunter) — the sentence is spec text accepted under U-32; the account and password are the IPM defaults, and posture is a veto-window matter.
- `low` a definition marker's owner is not tied to its key (blind-hunter) — the spec's grammar has no owner-to-prefix rule.
- `low` `significant()` counts a trailing zero (blind-hunter) — a heuristic threshold; either result is a true positive or a small number left alone.
- `low` held instance, figures present, comparison differs: untested (blind-hunter) — not a matrix row; the rollback that keeps earlier tables is pinned by `--ipm other` and `--ipm figures`.
- `low` `NoFiguresDetail` under "do not match" reads oddly (blind-hunter) — spec text ruled under U-32.
- `false` six `ContextTest` methods fail on slot A (implementer note) — they need an installed dataset and pass inside the install tier, like `StatusTest`; slot A is not their runtime (Rule 21). The new `TestPlainHoldsTheFourFieldsAsPlainData` passes there.

## Spec Change Log

- 2026-12-02, lead after code review (Rule 5 apply-and-report): the "Figure differs, Docker first install" row now says the Docker log line keeps the `ERROR #5001: ` prefix (built by `docker/after-start.cos`, out of scope; DW-13), while install.sh output and the `failed` file have none.

## Review Triage Log

### 2026-12-02 — Review pass
- verdicts: 31 findings (12 blind-hunter, 12 edge-case-hunter, 7 verification-gap; grouped into the rows below) — high 0, medium 2, low 29, false 0, maybe-false 0
- findings:
  - `[low]` `[reject]` README "loads only what is missing" example is refused on the shipped tree, which has no expected file (blind-hunter 1, edge-case 10) — the sentences are the spec's veto-window text and the next two paragraphs state the stop; fixing it means rewording the specified text.
  - `[medium]` `[patch]` residue allowed at any non-zero count (blind-hunter 2, edge-case 4) — `nothing_remains` now takes exact counts; callers pass `service=1 custom=2`.
  - `[low]` `[reject]` `--stops after-install` has no residue check (blind-hunter 3) — the install has ended there; the spec row asserts the log, `failed` and the missing capture only.
  - `[medium]` `[patch]` the `%GetTypeOf("worked") = "null"` branch of `CompareFigures` never ran (blind-hunter 4, verification-gap 1) — verified on slot A that a JSON null answers `null`; the detail is now the pure `DifferenceDetail`, pinned by `TestTheDetailOfTheFirstDifferenceSaysWhatWasWorkedOut` with a mutation line.
  - `[low]` `[reject]` `ExpectedMessage` / `WorkedMessage` / the `Invoke` pass-through have no install-tier case (blind-hunter 4, verification-gap 2) — the matrix assigns those rows to tier 1; the Python errors are pinned there; an install-tier case would cost about 45 s per run for message wording only.
  - `[low]` `[reject]` `stops_fresh` ignores build and teardown failures (blind-hunter 5) — a failed build fails the case on the next assertion; unlikely and a larger change.
  - `[low]` `[reject]` the stop says "clean instance" on a re-install (blind-hunter 6) — spec row "Reload or repeat run" says the comparison runs again.
  - `[low]` `[patch]` `ANY_MARKER` misses `<!-- /definition -->` (blind-hunter 7) — real; `\s*` added in `ci/readme.py`.
  - `[low]` `[reject]` a date cannot be marked (blind-hunter 8, edge-case 8) — the spec's marker grammar skips tokens joined to a hyphen.
  - `[low]` `[reject]` `_numeric` is private; a stray folder under `expected/` fails the check (blind-hunter 9) — a stray folder is a finding by intent.
  - `[low]` `[reject]` `compare` reads every manifest table (blind-hunter 10, edge-case 6) — the spec says it reads the tables of the manifest once; the shipped dataset is small.
  - `[low]` `[reject]` E-124's `carrier-rows is 3` is not checked against the manifest (blind-hunter 11).
  - `[low]` `[reject]` a plug-in with `figures` and no file is skipped (blind-hunter 12) — by design: only files of loaded plug-ins are read.
  - `[low]` `[reject]` `Held` on a reload is only a truth table and a source pin (verification-gap 3) — the row is pinned by the pure `Held` test.
  - `[low]` `[patch]` no `mutation:` line for the DW-20 AC, and nothing pins the absence of "exactly" (verification-gap 4) — a pin, its mutant and the line were added.
  - `[low]` `[reject]` source-text assertions, `same("007","7")`, `--stops` leftovers (verification-gap 5-7) — order and wording pins sit beside the install-tier cases; the equality rule is the spec's.
  - `[low]` `[reject]` retry after a failure past the load is held (edge-case 1) — `held` is the spec's definition.
  - `[low]` `[reject]` an owner id outside the figure-name pattern, or one id in two groups (edge-case 2, 3) — plug-in ids follow the module-name rule; unlikely.
  - `[low]` `[reject]` slot tokens inside a figure value, `cp` failure in the tier script, stale `STEPS` (edge-case 5, 7) — theoretical; `STEPS` is now imported from `ci/steps.py` (a patch for the copy).
  - `[low]` `[patch]` "before anything is written" in two doc comments (edge-case 11) — reworded to "before the dataset is loaded".
  - intent-alignment: no divergence beyond the rows above (descriptive report).

## Design Notes

**Governing ADs:** AD-1 (pure core, one bridge), AD-2 (expected answers by path pattern; plug-ins by convention), AD-3 (one context), AD-12 (installer steps, compare after load, held data with no files stops), AD-15 (definitions live in the catalog), AD-17 (one installer on both paths, before capture), AD-21 (only `expected/` states a figure; the README check), AD-22 (tiers: install tier on stacks), AD-23 (stacks via `ci/stack.sh`), AD-26 (no as-built detail in the spine).

**Stop texts (class parameters of `Installer`; veto window, new public text):**
- `FigureMessage` = `OcuDocket was not installed: the reference figures do not match this instance. {detail} Install OcuDocket on a clean instance of the required image, containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3.`
- `DifferDetail` = `The first figure that differs is {figure}: the install works out {worked}, and {file} says {expected}.`
- `NotWorkedDetail` = `The first figure that differs is {figure}: the install does not work it out, and {file} says {expected}.`
- `NoFiguresDetail` = `The instance held data before the install, and there are no reference figures for the dataset {dataset} on {asOf} to compare it with.`
- `ExpectedMessage` = `OcuDocket was not installed: the reference figures could not be read. ` followed by the plain text.
- The figure `CHECK` line, as written in the Always list.

**README markers (`ci/readme.py`):** `<!-- expected: <dataset>/<as-of>/<owner>/<figure> -->` is followed by the stated figure, the next token matching `\$?\d[\d,]*(\.\d+)?%?`. The check strips `$`, `,` and `%` and compares by `Decimal`. `<!-- definition: <owner> <catalog key> -->text<!-- /definition -->` is compared with the catalog text, whitespace-normalized. A marker whose owner is a plug-in at a step that is off is SKIP. The check FAILs on:
- a different value or text;
- a figure or key that does not exist;
- a marker with no figure after it;
- an owner that is no plug-in;
- a malformed expected file;
- an unmarked token of 3 or more significant digits, in a README part or a catalog entry, equal to a loaded numeric figure. This is the falsifiable form of "nothing but `expected/` states an expected figure".

Tokens joined to a letter, a hyphen or a slash are not figures, so dates and versions are skipped.

**`40-ipm.md` rewording (DW-20; veto window, new public text):** The pinned phrases are kept.
- The CHECK paragraph gains: "It compares the reference figures before it reports done: it works out each figure that the files under `expected/` give for the dataset and the as-of date, and the terminal shows one more line starting with `CHECK` for each figure that matches."
- "exactly the dataset" becomes "already holds the supplied dataset, or its main tables without the bill of materials, it loads only what is missing and replaces or deletes nothing".
- "stops the install in the same way, and names that table" becomes "also stops the install, with a message that names the table, its file and both row counts".
- New: "A figure that differs from the files under `expected/` stops the install with a message that names the first figure that differs and says to install on a clean instance of the required image. An instance that held data before the install, with no reference figures to compare it with, stops in the same way."
- New: "Then open `/ocudocket/` on the instance's web server, for example `http://localhost:52773/ocudocket/`, and sign in with the account `sam` and the password `ocudocket`."

**Decided in-stage:**
- A plug-in exposes figures through an optional `figures(tables, context)`. It is the smallest addition to AD-2's module contract, and no AD Rule changes.
- The held-and-nothing-to-compare stop runs as a gate before any write. AD-12 does not fix when it runs, and as a gate it leaves nothing behind (safe default).
- One shared sentence with a detail slot reads "the same message" for AC 2 and AC 3.
- Figure lines reuse the `CHECK` prefix (AR-13: "each check is reported as it passes"). So install.sh and after-start.sh stay unchanged, and `checks_ok` narrows to `SC_Data.`.
- "The shared account" in DW-20's trailer is read as the account the IPM install creates. IPM sets no environment value, so the demo setting is off and the account is `sam`.
- In this story the owners are the plug-ins `Bridge.Plugins` lists. An Epic 2 owner that is no plug-in (the step 1 engine, an area) extends `expected.read`'s owner list in Epic 2's contract story.
- DW-52 (accepted, `reopen_if` the next `ci.yml` edit): this story edits `ci.yml`, so the IPM step's name is corrected.
- `plugins.figures` and `expected.compare` take one more optional trailing argument, `groups` (default the real plug-in groups), so the tier 1 tests can point them at the probe packages the `ProbePackages` fixture builds; the call of the installer never passes it.
- An error of the comparison step (the context cannot load, a plug-in breaks the figures contract, a table cannot be read) stops with `WorkedMessage` = `OcuDocket was not installed: the reference figures could not be worked out. ` plus the plain text, the sibling of `ExpectedMessage`. The spec names no text for this path (veto window: new public text of the same family).
- The `RESULT FAILED` line of the Docker log keeps the package manager's `ERROR #5001: ` prefix when the package load fails (`after-start.cos` builds that reason with `GetErrorText`, and the file may not change here); the `failed` file and install.sh drop it, so `--stops figures` asserts no `ERROR #` in install.sh's output and in `failed`, and that the line holds the whole stop. The after-install line has none (it uses `GetOneStatusText`) and `--stops after-install` asserts that.
- `--stops` takes the case names `figures` and `after-install` (as `--ipm` takes its case names). Each case runs `docker compose down -v`, then `docker compose build`, so the second install starts a new volume and an image with its own probe files. `remains` and `nothing_remains` moved out of the `--ipm` block so `--stops` uses them; `nothing_remains <label> [allowed [dir]]` prints `<label>_residue=`.

**U-10 reading:** The comparison stop comes after the load. U-10 (kept by the owner) already narrows "nothing of OcuDocket" there to `ocudocket_service` and `SC.Data.OcuSetting`. The test asserts that everything else is gone, and E-124 records the residue it measured. DW-27 stays the owner's open question.

**Rule 2 (extend, don't copy):**
- `CheckFigures` follows `CheckPlugins`; `CompareFigures` follows `Dataset.Load`'s `CHECK` protocol.
- `plugins.figures` extends `plugins.py`.
- `expected.compare` reuses `tables.read` and `manifest.load`.
- `ci/readme.py` reuses `catalogs.collect`, `plugins.scan` and `expected.read`.
- In the tier: one `write_figures_probe`, one loader-fixture helper for `loaded`/`other`/`unchecked`, and `nothing_remains` extended with an allowance instead of copied. `ZzStop` follows the `--changes` command probes.

**Integration ACs (Rule 1):**
- `Installer.Install` reads `ocudocket_io.expected` through the bridge, and the IPM terminal and the Docker log show the `CHECK`/stop lines (install tier, real stacks).
- `ci/static-checks.sh` reads `ci/readme.py`, and a bad marker fails the static job.

**Consumed-by:**
- Story 2.1: the step 1 engine's expected files and their owner.
- Epic 4 (Story 4.1 onward): the `Kpi` task checks read `expected.read`.
- Each kind or job story: an expected file, a `figures` function and README markers.
- Epic 18: the scheduled job's open-decision count.
- Story 1.15: the signature test pins `figures`, `expected.read` and `compare`.

**Consumes:**
- `Bridge.Plugins`/`Call` (1.10), `Context` (1.12), `Dataset.Check`/`Load`/`Plan` (1.9, 1.16), `Installer.Install` (1.11, 1.13), `AfterInstall` and `after-start.cos` (1.17).
- The tier helpers, `catalogs.collect`, `plugins.scan`.

**Ledger inbox:** DW-20 is addressed by the `40-ipm.md` task and the DW-20 AC. DW-49 is addressed by `--stops` run 2 and the DW-49 AC.

**Rule 20 spine item for the lead:** add a Conventions row, "Expected answers". It records:
- the path and the file shape;
- the owner = a loaded plug-in's id;
- the optional `figures(tables, context)`;
- `CheckFigures` (gate) and `CompareFigures` (after the load);
- the figure `CHECK` line;
- the README markers, and `ci/readme.py` in the static checks.

**Veto-window items:**
- the stop texts and the figure `CHECK` line above;
- the `40-ipm.md` sentences above;
- the new plug-in attribute `figures` (a seam that later lanes build on);
- applying U-10's limit to the figure stop after the load. It is the same position as U-10's row-count case. DW-27, the owner's wider question, is untouched.

## Verification

Export `TMPDIR` as the stage's session scratchpad. Make temporary folders with `mktemp -d "$TMPDIR/ocd.XXXXXX"`, and never remove them (Rule 22). Restore a mutated file with `cp` or `git checkout --`, then check `git status --short`. Fresh tree:
```
idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-114-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"
```

**Commands** (each in its own foreground call with `timeout: 600000`; one test-runner call at a time; one fresh tree per install-tier call):
- (loop) `bash ci/static-checks.sh`. Then one call each: `bash ci/tests/readme.test.sh`, `bash ci/tests/static-checks.test.sh`, `bash ci/tests/python-unit.test.sh`, `bash ci/tests/package-files.test.sh`, `bash ci/tests/addendum.test.sh`, `bash ci/tests/layers.test.sh`. Expected: exit 0, and every mutant red.
- (loop) Slot A:
  1. `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1 on port 1960.
  2. `iris_doc_load` and `iris_doc_compile` of the changed classes (`namespace: "SC"`) show no errors.
  3. One `iris_execute_tests` call each: `OcuDocket.Test.Ops.InstallerTest`, `OcuDocket.Test.Core.ContextTest`.

  Never run `Install`, `CheckFigures`, `CompareFigures` or any install-tier case on the slot.
- (loop) One call each, each on a fresh tree: `bash ci/install-tier.sh --tree "$D" --ipm figures`, `--ipm unchecked`, `--ipm loaded`, `--stops`. Expected: every check passes, and `ci/stack.sh ls` lists none of their stacks. Each fits one call (inference: an install measured 38 s; `--stops` makes two). If `--stops` would not fit in one call, give it `figures|after-install` case names, as `--ipm` has.
- (once) One call each, each on a fresh tree: the default run with `--down`, `--ipm clean`, `--ipm manifest`, `--ipm other`, `--rules`, `--changes`. Expected: pass, with the unit-test count equal to the `Test` methods.
- (once) Every other `ci/tests/*.test.sh`, one command per file. Expected: pass.

**Mutations (Rule 19; the implement stage records the red test for each):**
- AC1: `CompareFigures` writes no `CHECK` line → IPM `loaded` red.
  mutation: the `Write !, $Replace(...FigureLine...)` line of `Installer.CompareFigures` removed (tree copy) → `--ipm loaded` red: "the figure lines are not as expected" and "no other figure is compared" FAIL (2 failures, the rest green).
- AC2: `compare` ignores a difference → IPM `figures` and `--stops` red.
  mutation: `if not same(expected, got):` replaced by `if False:` in `ocudocket_io/expected.py` (tree copy) → `--ipm figures` red (4 failures: the stop is not shown, `minimum-days` is passed as a match, the install stays, the tables keep their rows) and `--stops figures` red (7 failures: install.sh exits 0, no `STEP package FAILED`, `failed` empty, the saved copy and ready marker exist).
- AC3: `CheckFigures` ignores `held` → IPM `unchecked` red.
  mutation: `If held && (found.%Size() = 0)` replaced by `If 0 && (found.%Size() = 0)` in `Installer.CheckFigures` (tree copy) → `--ipm unchecked` red (4 failures: no stop, a CHECK line shows, the install stays, the tables changed).
- AC4: `readme.py` skips the value comparison, then skips the unmarked scan → `readme.test.sh` red.
  mutation: `same = True` in place of the comparison of the stated figure with `expected/` → `ci/tests/readme.test.sh` red on "a different figure", "a different decimal in a string figure" and "a step-off owner whose step is switched on"; then both unmarked scans (the README part's and the catalog entries') skipped → red on "an unmarked number equal to a loaded figure in a README part", "an unmarked number with a comma and a dollar sign" and "an unmarked number equal to a loaded figure in a catalog entry". `ci/readme.py` restored with `cp` and its checksum equal.
- Read scope: `expected.read` reads every owner's file → the unread-files row red.
  mutation: `for owner in sorted(set(owners))` in `expected.read` replaced by a loop over every `*.json` file of the dataset and as-of folder → `python/tests/test_expected.py` red (5 errors, among them `test_only_the_files_of_the_owners_asked_for_are_read_in_owner_then_file_order` and `test_the_files_of_a_plug_in_that_is_not_listed_are_never_read`; the file was restored with `cp`, checksums and `git status` equal) and, in a tree copy, `--ipm loaded` red ("the install did not succeed", "the figure lines are not exactly the three of zz-figures").
- DW-49: after-start.cos prints `RESULT OK` after a failed after-install (on a tree copy only) → `--stops` run 2 red.
  mutation: `$Select(ok:"OK "_inst,...)` replaced by `$Select(1:"OK "_inst,...)` in `docker/after-start.cos` (tree copy) → `--stops after-install` red (4 failures: install.sh exits 0, the log's RESULT line is `RESULT OK 0.1.0`, `failed` is empty, the capture's flag, saved copy and ready marker exist).
- DW-20 wording: `40-ipm.md` says "exactly" again → `ci/static-checks.sh` red.
  mutation: "already holds the supplied dataset, or its main tables without the bill of materials" replaced by "already holds exactly the dataset" in `docs/readme/40-ipm.md` (tree copy made by `ci/tests/static-checks.test.sh`) → the mutant "the IPM part claims an instance that holds exactly the dataset" shows `word(exactly)` in the failing check.
- Not-worked wording: the arms of the `$Select` in `Installer.DifferenceDetail` swapped (null selects DifferDetail) → `InstallerTest:TestTheDetailOfTheFirstDifferenceSaysWhatWasWorkedOut` red (both assertions); the file was restored with `cp` and compared equal.
- Residue limit: `nothing_remains` takes exact counts (`service=1 custom=2`), so a residue other than the recorded one is a FAIL in `--ipm figures` and `--stops figures`.

**Shared surfaces:**
- the `Install()` step order (`InstallerTest`);
- the `CHECK`-line counts in `checks_ok`;
- the `--ipm` case list and the default case list;
- the install job's step order (`package-files.test.sh`);
- the `static-checks.sh` check list and its mutants;
- the `40-ipm.md` pinned phrases;
- `Bridge.Invoke`'s pass-through tuple;
- the plug-in contract in `_check`;
- the `remains`/`nothing_remains` RES lines;
- the addendum's row pins.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**QA additions (QA stage):**
- `python/tests/test_expected.py` (QA): NaN/Infinity, non-text bytes, a file that cannot be opened, an owner named twice, plain-number rules of `same`, owner order across plug-ins in `compare`, decimal-string equality. `python/tests/test_plugins.py` (QA): a name that is not text, a list or None value, a `PluginError` passed on unchanged, only listed plug-ins worked out. `ci/tests/readme.test.sh` (QA): a paragraph break ends a marker's reach, a plug-in that cannot be imported, no `release/steps`, a malformed file or an unmarked figure in another as-of folder; accepted: a marker inside a fence, a step-off owner's definition, `$`/`,`/`%` in a stated figure; the usage errors. `ci/install-tier.sh --rules` (QA): `Bridge.Call` of `ocudocket_io.expected:read` passes the reader's own plain text through.
- mutation: `parse_constant=_no_constant` replaced by `None` in `expected._parse` → `test_expected:test_a_number_that_is_not_a_figure_is_unreadable` red.
- mutation: `sorted(set(owners))` replaced by `sorted(owners)` in `expected.read` → `test_an_owner_named_twice_is_read_once` red.
- mutation: `expected.NUMBER` accepts a leading `+` → `test_numbers_compare_by_decimal_and_the_rest_exactly` red.
- mutation: `sorted(set(owners))` replaced by `list(dict.fromkeys(owners))` → `test_owners_are_compared_in_owner_order_whatever_the_order_listed`, `test_the_first_owner_to_differ_hides_the_figures_of_the_next` and the existing read-order test red.
- mutation: the `cannot be opened` text of `expected._parse` changed → `test_a_file_that_cannot_be_opened_is_unreadable_and_names_the_file` red.
- mutation: the `isinstance(name, str)` test removed from `plugins.figures` → `test_a_name_that_is_not_text_names_the_module` red (TypeError instead of PluginError).
- mutation: `except PluginError: raise` removed from `plugins.figures` → `test_a_plug_in_error_raised_inside_figures_is_passed_on_unchanged` red.
- mutation: `outside_fences` returns the text unchanged (`ci/readme.py`) → `ci/tests/readme.test.sh` red (18 FAIL lines, among them "a marker inside a fenced block is not read").
- mutation: the blank-line stop of `paragraph_after` disabled → `readme.test.sh` red on "a marker with no number in its paragraph, and a number in the next paragraph" (the check says `states 9999`).
- mutation: `$` dropped from the stated number's cleaning, then `%` dropped → `readme.test.sh` red on "a stated number with a dollar sign, a comma and a percent sign" each time.
- mutation: `marker_owner` never skips a step-off owner → `readme.test.sh` red (9 FAIL lines).
- mutation: `loaded_figures` reads only the as-of folder `2026-12-11` → `readme.test.sh` red on "a malformed file in another as-of folder of a loaded plug-in" and "an unmarked number equal to a figure of another as-of folder".
- mutation: `OSError` removed from the `except` of `Check.load` → `readme.test.sh` red on "no release/steps" (traceback, no FAIL line).
- mutation: `main` returns 0 for a bad command line → `readme.test.sh` red on the three usage cases.
- mutation: `"ocudocket_io.expected"` removed from `Bridge.Invoke`'s pass-through tuple (tree copy) → `ci/install-tier.sh --rules` red: "bridge: Call on ocudocket_io.expected:read answered" with the text `ocudocket_io.expected:read failed: ExpectedError: ...`.
- Each source file restored with `cp` from a scratchpad backup, its checksum equal before and after, and `git status --short` listing only the four QA files.

**Review additions (cr stage):**
- mutation: the `readme.py check` line of `ci/static-checks.sh` removed → `ci/tests/static-checks.test.sh` red on "a README marker whose owner is no plug-in" (rc 0, no FAIL naming "names the owner zz-figures, which is no plug-in") — AC 4's CI wiring.
- mutation: `40-ipm.md`'s "also stops the install, with a message that names the table, its file and both row counts" put back to "stops the install in the same way, and names that table" (the mutant "the IPM part says the after-load stop is the same message again" in `ci/tests/static-checks.test.sh`) → `ci/static-checks.sh` red with `statement(also stops the install, with a message that names the table, ...)` — AC 5's after-load clause.
- mutation: the malformed-marker FAIL of `ci/readme.py` `part()` disabled (`if False:`) → `readme.test.sh` red on "a figure marker with three parts" and "a definition marker with no closing marker".
- mutation: the stated number recorded only for a marker whose owner's step is on → `readme.test.sh` red on "the number behind a step-off marker that equals a loaded figure is stated, not unmarked".
- mutation: the directory filter on the as-of entries of `loaded_figures` removed → `readme.test.sh` red on "a file beside the as-of folders is not an as-of date" (`.DS_Store` and `.gitkeep` "not a plain name").
- mutation: the figure's name dropped from `expected._parse`'s value message and from `plugins.figures`' name message → `test_a_bad_name_a_bad_value_and_a_repeated_name_are_unreadable` and `test_a_name_that_is_not_text_names_the_module` red (with `test_a_bad_name_names_the_module` and `test_a_name_that_ends_in_a_hyphen_is_refused`; 4 failures).
- mutation: `Set held = ..Held(plan, earlier)` moved below `..CheckFigures(held)` in `Installer.Install` (slot A; the source restored with `cp` and recompiled after) → `InstallerTest:TestInstallRecordsItsEndLast` red: "Install() decides what the instance held before the figure gate reads it".
- `--stops` passes in both orders on fresh trees (`after-install figures`: `stops_seconds=79`; default: 88), and `--stops figures` now asserts every product table empty after the rollback.
- Each mutated file restored with `cp` from a scratchpad backup, its checksum equal before and after.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `plugins.figures`, `ocudocket_io.expected` (`read`, `same`, `compare`) and `Installer.CheckFigures` / `CompareFigures` give the install its figure gate and its comparison after the load; `ci/readme.py check` ties README markers to `expected/` and the catalog; the IPM README part is reworded (DW-20); `--ipm unchecked|figures` and `--stops` prove both paths and the failing after-install step (DW-49). A refused figure comparison leaves only `ocudocket_service` and the `SC.Data.OcuSetting` class (`figures_residue=custom=2,service=1` on IPM and Docker), so no intent-gap HALT; recorded as E-124.

**Files changed.** `python/ocudocket/plugins.py`, `python/ocudocket_io/expected.py` (new), `python/tests/test_plugins.py`, `python/tests/test_expected.py` (new); `src/OcuDocket/Ops/Installer.cls`, `Core/Context.cls`, `Product/Dataset.cls`, `Rules/Bridge.cls`, `Test/Ops/InstallerTest.cls`, `Test/Core/ContextTest.cls`; `ci/readme.py` and `ci/tests/readme.test.sh` (new), `ci/static-checks.sh`, `ci/tests/static-checks.test.sh`, `ci/install-tier.sh`, `ci/tests/package-files.test.sh`, `ci/tests/addendum.test.sh`; `docs/readme/40-ipm.md`; `.github/workflows/ci.yml`; the addendum (E-124).

**Review.** 31 layer findings, grouped: 5 patches (exact residue counts in `nothing_remains`; `DifferenceDetail` made pure and pinned for the not-worked wording; the `/definition` closing-marker regex; the `exactly` pin with its mutant; `STEPS` imported from `ci/steps.py`) plus two doc-comment rewordings; none deferred; the rest rejected with reasons in the Review Triage Log. Patched counts: medium 2, low 3. Follow-up review not recommended.

**Verification.** `ci/static-checks.sh` 0 FAIL; tier 1 suites (`readme`, `static-checks`, `python-unit` 95, `package-files`, `addendum`, `layers` and every other `ci/tests/*.test.sh`) pass; slot A: `InstallerTest` 15/15 (`ContextTest`: the new `TestPlain...` passes; six older methods need an installed dataset and pass inside the stack); install tier: `--ipm figures`, `unchecked`, `loaded`, `--stops` (`stops_seconds=88`) pass twice (once before and once after the patches), and the default run with `--down` (245 unit methods, equal to the `Test` methods), `--ipm clean|manifest|other`, `--rules`, `--changes` pass after the last patch; `ci/stack.sh ls` listed no stack afterward.

**Residual risks.** The Docker log's `RESULT FAILED` line for a refused figure keeps the package manager's `ERROR #5001: ` prefix, because `docker/after-start.cos` may not change here (the matrix row says "without ERROR #"); `install.sh` output and `failed` have none, and that is what `--stops figures` asserts (a matrix wording the lead may want to correct). The handoff subagent ran four install-tier cases in one message; all passed and every case was re-run singly afterward. `WorkedMessage` is new public text (veto window). The Rule 20 spine item (a Conventions row, "Expected answers") is for the lead.
