---
title: 'Story 7.6: The storm warning module, and the rule for a humid period under way'
type: 'feature'
created: '2026-12-05'
status: 'done'
baseline_revision: 'fa0ac774908378ce39be06e7413a09b2a64f43fe'
baseline_commit: 'fa0ac774908378ce39be06e7413a09b2a64f43fe'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-2-3-declare-the-humidity-readings-humid-periods-and-feed-events.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Task 3 has no storm warning module, and no stated rule for a humid period already under way at the forecast's time (PRD open question 13; spine `## Deferred`). The engine's `humid_periods` cannot take the settings and readings as they are stored: settings are text and readings are rows of text with `readingHour` (Epic 2 retro A-5). DW-215: a plug-in id of 33 to 47 characters passes the scan, though the head's `kind` holds 32.

**Approach:** Add `python/ocudocket/warnings/storm_warning.py`, a step 1 warnings plug-in. Its `detect` converts the stored settings and readings for the engine in one place, works each source against its own newest forecast time, keeps a period under way by the rule below, and returns one candidate per humid period. A soft goods hook in the module finds nothing in step 1. The scan refuses a plug-in id over 32 characters (DW-215). Tests use fixture readings only: tier 1 with no instance, tier 2 over stored records on a throwaway stack.

## Boundaries & Constraints

**Always:**
- **Pure core (AD-1).** `storm_warning.py` imports only `ocudocket.*` and the standard library and reads no clock, file, network or environment value (the hook's step read goes through `plugins._step_of`, as the scan does).
- **Now (AD-3).** For each source, "now" is the newest `dataTime` among that source's rows whose `readingType` is `forecast`. Only those rows go to `engine.weather.humid_periods`. Only the sources `recorded-sample` and `weather-source` are worked; `current` rows and rows of any other source are skipped before anything is parsed.
- **No readings, no warning.** `readings` None, empty, or holding no forecast row of a worked source gives `[]`, and then no setting is read.
- **Conversion in one place (A-5).** Private helpers of `storm_warning.py` turn the context's setting text into the engine's inputs (`humidity-threshold` a finite Decimal; `shortest-humid-period` and `storm-look-ahead` whole numbers 0 or more, as int) and each worked row into `{hour: readingHour, humidity: Decimal}`. A missing or unparsable setting raises `ValueError` naming its key; an unparsable humidity raises `ValueError` naming the source and the hour. No default is restated in Python. `plugins.detect` turns either into `PluginError` naming the module.
- **Candidates.** Each is `{subject, source, start, hours, highest, dataTime}`: subject `<source>_<YYYYMMDDTHHMMZ of start>` (for example `weather-source_20261211T0900Z`, uid `storm-warning__weather-source_20261211T0900Z`, 44 characters); `hours` an int; `highest` the engine's Decimal (sent as its decimal string); `start` and `dataTime` 20-character instants. Sorted by source, then start. Codes, instants and numbers only: no sentence, no message text, no soft goods field, no `underWay`.
- **The rule (Design Notes)** is decided once, in this module, stated word for word in its docstring and in the addendum. No other unit filters on `underWay`.
- **Soft goods hook (AD-28).** `soft_goods(tables, context, steps)` returns None unless `soft-goods` is in `steps` and the `ocudocket.engine` package holds exactly one module whose `STEP` literal is `soft-goods` (read without importing, by `plugins._step_of`); then it imports that module and returns its `soft_goods(tables, context)`. `detect` never calls it.
- **DW-215.** `candidates.KIND_LENGTH = 32`, beside `UID_LENGTH`. `plugins._check` refuses a plug-in id longer than that, before importing the module, with a `PluginError` naming the id, its length and the head's 32-character `kind`.

**Never:**
- Edit `python/ocudocket/engine/**`, `python/ocudocket/kinds/**`, `python/ocudocket/jobs/**`, `python/ocudocket/warnings/soft_goods*`, `contract/**`, `src/OcuDocket/Flow/**` (not granted to 7.6), any installer file (`src/OcuDocket/Ops/Installer.cls`, `AfterInstall.cls`, `SeedDeclaration.cls`), `README.md`, `expected/**` or `data/**`.
- Fetch weather data or call any weather source, from code, a test or the stage itself; add a file under `data/`; write an `expected/` humidity file. These are Story 7.1's.
- Add an issue KPI, catalog class, `Humidity` area, seed declaration (Stories 7.1, 7.2) or feed code (Story 7.3).

## I/O & Edge-Case Matrix

Tier 1 unless the row says otherwise. Settings are the defaults as text ("90", "12", "48") unless stated; readings are rows of text as `ocudocket_io.recompute._readings` gives them.

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Coming period | `weather-source` forecast rows; a run of 12 hours at 90 or more starting 5 h after now | one candidate: `start` the run's first hour, `hours` 12, `highest` the run's maximum, `dataTime` now | none |
| Too short | a run of 11 hours | no candidate | none |
| Two periods | two qualifying runs with different starts | two candidates, distinct subjects and uids, in start order | none |
| Beyond the look-ahead | a 12-hour run starting 49 h after now | no candidate | none |
| Under way, past hours count | a run that started 9 h before now with 3 h to come | one candidate with the whole run's start and `hours` 12 | none |
| Under way, too short in all | 8 h before now, 3 h to come | no candidate | none |
| Under way, hours before the forecast | the stored forecast begins inside a run: 9 held hours before now (the run's earlier hours not held), 2 to come | no candidate (11 known hours; unknown hours do not count) | none |
| Two sources | `recorded-sample` rows (dataTime R) and `weather-source` rows (dataTime W) | each worked against its own now; subjects carry their source; sorted by source | none |
| Older fetches | `weather-source` rows of two `dataTime`s, the older holding a period the newer lacks | only the newest fetch's rows are worked; no candidate from the older | none |
| Rows not worked | `current` rows; rows of source `zz-test` with humidity `abc` | skipped, never parsed | none |
| No readings | `readings` None, `[]`, or only skipped rows; context with no settings | `[]` | none |
| Settings as text | stored text as above; humidity `93.5`, `90` | same result as the engine called with Decimal 90, 12, 48 | missing or unparsable key (`"x"`, `"-1"`, `"12.5"` for hours) raises `ValueError` naming the key; through `plugins.detect`, `PluginError` naming the module |
| Bad reading | a worked forecast row with humidity `""` or `abc` | none | `ValueError` naming source and hour; `PluginError` through the scan |
| Soft goods, step 1 | the real engine package, every step on | `soft_goods(...)` is None; no candidate holds a key outside the six | none |
| Soft goods, found | a probe engine package with one module `STEP = "soft-goods"` defining `soft_goods(tables, context)` | its result with `soft-goods` in steps; None without it | none |
| DW-215 | probe plug-in ids of 32 and 33 characters, step on | 32 listed; 33 refused before import | `PluginError` naming the id, 33 and the 32-character `kind` |
| Stored records (tier 2, Integration) | a throwaway stack, step 1 on, test-written `OcuHumidityReading` records of source `weather-source` | `ocudocket_io.recompute:run` through the bridge returns the one `storm-warning` candidate the records hold; with `shortest-humid-period` one more than its hours, none | none |

</intent-contract>

## Code Map

- `python/ocudocket/engine/weather.py:58-78` -- `humid_periods(readings, now, threshold, shortest_hours, look_ahead_hours)`: takes `[{hour, humidity}]` (int or Decimal; float refused), `now` an instant; returns `[{start, hours, highest, underWay}]`. An under-way run keeps its whole start and length and the shortest length applies to the whole run (`python/tests/test_engine_weather.py:58-63`); a repeated hour raises. READ-ONLY (contended).
- `python/ocudocket/plugins.py:80-98` -- `_check` (name pattern, engine-owner form, then import, KIND, detect, plan, figures): put the DW-215 check before the import. `:56-77` `_step_of` reads STEP without importing (reuse in the hook). `:153-197` `detect` refuses head fields but `subject`, uids over 50 and floats; a Decimal becomes its string; any exception becomes `PluginError`.
- `python/ocudocket/candidates.py:19-35` -- `HEAD`, `UID_LENGTH = 50`, `uid()`.
- `python/ocudocket_io/recompute.py:15-43` -- `run` passes `readings` as every row of the readings table, every value `str`, NULL as `""`; columns are the declared attributes only (`source, readingHour, humidity, readingType, dataTime`), no `uid`.
- `src/OcuDocket/Flow/Recompute.cls:38-82` -- `Apply` builds the bridge call `[dataset folder, Config.StepList(), context.Plain(), Readings()]`; `Readings()` gives `{table, columns}` when the readings object is loaded. READ-ONLY.
- `src/OcuDocket/Core/Context.cls:80-85` -- `Plain()` gives `{dataset, asOf, horizon, settings}`, settings uid to text.
- `python/ocudocket_io/next_expiring.py:44-50` -- precedent for reading one setting from `context["settings"]`.
- `src/OcuDocket/Ops/{HumidityThreshold,ShortestHumidPeriod,StormLookAhead}Setting.cls` -- keys `humidity-threshold` 90, `shortest-humid-period` 12, `storm-look-ahead` 48, step 1.
- `src/OcuDocket/Ops/OcuHumidityReadingObject.cls`, `OcuHumidPeriodObject.cls` -- shapes (E-130): `kind` maxLength 32 (DW-215), `subject` 48, `source` 16, instants 20; the soft goods block and `underWay` are worked on read, never stored.
- `python/ocudocket/engine/figures.py:13-14` -- an engine module names its step (`STEP = "1"`), the form the hook reads; Epic 27.1 adds an engine module `STEP = "soft-goods"`.
- `src/OcuDocket/Rules/Bridge.cls:18,60-72` -- `SoftGoodsStep`; `RecordFeatures` records plug-in ids as features (`storm-warning` becomes a feature where step 1 is on and the scan is recorded).
- `python/tests/test_plugins.py:17-44` -- `ProbePackages` (temporary package on `sys.path`), the pattern for the DW-215 and hook probes; `:73-74` `test_the_real_groups_hold_no_plug_in` (breaks).
- `src/OcuDocket/Test/Flow/RecomputeTest.cls:127-151, 275-306` -- tier 2 sibling: install-ended guard, `IssueKpiFixture.PauseReconciler`, config saved, steps `"0 1"`, `Installer.RunDeclarations()`, `MakeReading` through `DataApi.Create`, `DeleteWhere`; restores in `TearDown`.
- `src/OcuDocket/Test/Api/LotsTest.cls:56-75` -- `LoadedContext()` and `ContextWith(settings)`.
- `src/OcuDocket/Test/Ops/StepOneDeclarationsTest.cls:95-110` -- `SqlRow` helper.
- `ci/seams.txt:117-126` -- pinned plug-in seams; `python3 -I ci/signature.py print | diff - ci/seams.txt` must stay empty or be updated with the change.
- Addendum: latest row E-131 (`addendum.md:249`), so the next is E-132 at planning time (E-135 after the Epic 8 merge renumbered Epic 7's rows); `ci/tests/addendum.test.sh` checks unique, in-sequence ids. Section 3 keeps "The weather source's forecast call." (Story 7.3).

- Shared surfaces a shipped step 1 plug-in touches (investigation; `release/steps` stays `0`, so a check on the shipped steps still finds no plug-in):
  - `python/tests/test_plugins.py:73-74` scans all eight steps and pins `[]`: BREAKS. `:76-78` now really imports the module.
  - `src/OcuDocket/Test/Rules/BridgeTest.cls:2` (header "No plug-in is part of the shipped package") and `:128-134` `TestThePackageShipsNoPlugIn` (recorded steps `0`): still pass, but the name and header become false.
  - `src/OcuDocket/Test/Ops/FigureGateTest.cls:25` (doc "the plug-in scan finds nothing") and `:37-38` (steps `0`): still pass; the doc becomes false. `:41-45` (`"0 1"`): owners gain `storm-warning`, which has no file, so nothing changes (`expected.read` skips it).
  - `src/OcuDocket/Test/Flow/RecomputeTest.cls`: the real plug-in runs before `zz_test_warning` on each recompute; its `zz-*` readings are skipped, so nothing it asserts moves. The `zz-boom` test (`:576-582`) needs `detect` to skip foreign sources before parsing.
  - `ci/tier3/listed-install.test.sh:73` and `ci/install-tier/ipm.sh:460-560` (`--ipm loaded`) install with step 1 on: `storm-warning` is loaded and recorded as a feature, writes nothing with no readings, has no `figures` and no expected file, so no `CHECK` line is added.
  - `src/OcuDocket/Ops/AfterInstall.cls:248` `WaitListed` counts open `OcuHumidPeriod` rows of every kind, and `Flow/Reconcile.cls:55,113-116` lists only kinds with an issue KPI: an open `storm-warning` row before Story 7.2's KPI would stop a step 1 install. 7.6 writes none; this binds Story 7.1's seed (Design Notes).
  - `src/OcuDocket/Test/Ops/StepOneDeclarationsTest.cls:233` counts the whole `OcuHumidPeriod` table; unaffected while nothing writes a storm warning.
  - `ci/layers.py:105-130` (standard library only; no `os`, `io`, `time`, `open`, clock names), `ci/clock.py`, `ci/steps.py:55-78` (STEP literal) and `ci/readme.py:126-133` (imports the real package with the host's `python3 -I`) all read the new module.
  - `ci/release-tree.sh:43` ships every tracked file, and `module.xml:14-16` copies `python/ocudocket*/` only: probe plug-ins stay in temporary folders built by the tests, never in `python/ocudocket/`.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/candidates.py` -- add `KIND_LENGTH = 32` beside `UID_LENGTH`, with the module docstring naming it -- DW-215.
- `python/ocudocket/plugins.py` -- in `_check`, after the engine-owner check and before the import, refuse an id longer than `candidates.KIND_LENGTH` with `PluginError(full_name, "the plug-in id <id> is <n> characters and a candidate's kind holds at most 32")`; name the limit in the module docstring -- DW-215.
- `python/ocudocket/warnings/storm_warning.py` -- NEW: `STEP = "1"`, `KIND = "storm-warning"`, `detect(tables, context, readings)`, `soft_goods(tables, context, steps)`; no `plan`, no `figures`. Private helpers hold the A-5 conversion (settings, then rows per source). The module docstring states what `detect` returns, the sources it works, "now" (AD-3) and the rule word for word (Design Notes).
- `python/tests/test_storm_warning.py` -- NEW tier 1: every tier 1 row of the I/O matrix; the scan of step `"1"` over the real groups lists `{"group": "warnings", "id": "storm-warning", "step": "1"}` and the module has no `plan` and no `figures`; `plugins.detect` over the listed module gives the uid and `highest` as a decimal string. Fixtures are built in the test (helpers like `test_engine_weather.run`), never read from a file.
- `python/tests/test_plugins.py` -- DW-215 rows (ids of 32 and 33 characters in the probe package). Replace `test_the_real_groups_hold_no_plug_in` with a test that the real groups hold no plug-in of step `"0"` and that `storm-warning` is among the step `"1"` plug-ins (membership, so a plug-in another epic adds does not break it).
- `src/OcuDocket/Test/Rules/StormWarningTest.cls` -- NEW tier 2 (Integration AC; A-5). Stack only: install-ended guard first, as `RecomputeTest`; pause the reconciler, save `^OcuDocket.Config`, steps `"0 1"`, `Installer.RunDeclarations()`. Each test writes its readings through `DataApi.Create` with uids `zz-storm-*` and source `weather-source` and deletes them after (a failed delete turns it red). Tests: (1) 14 forecast rows (12 at 90 or more, one dry hour each side) plus one `current` row; `Bridge.Call("ocudocket_io.recompute:run", [Dataset.Folder, Config.StepList(), LoadedContext().Plain(), Recompute.Readings()])` returns exactly one `storm-warning` candidate with the uid, `start`, `hours` 12, `highest` (one value with decimals, for example 93.5) and `dataTime` written; (2) the same rows with `ContextWith` `shortest-humid-period` `"13"` return none of the kind; (3) with no reading of a worked source, none. It writes no `OcuHumidPeriod` record (bridge call only; no `Recompute.Apply`). Teardown restores the config and resumes the reconciler; settings records that `RunDeclarations` created stay (step 1 install state on a stack made to be removed).
- `src/OcuDocket/Test/Rules/BridgeTest.cls` -- reword the header line 2 and rename `TestThePackageShipsNoPlugIn` to say what holds: the shipped steps (`0`) load no plug-in and add no feature. Assertions unchanged.
- `src/OcuDocket/Test/Ops/FigureGateTest.cls` -- reword the doc of `TestThePackageHoldsNoExpectedFileButTheEngineFiles` (line 25: with the shipped steps the scan finds no plug-in). Assertions unchanged.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- add one E-row, the next free id (E-132 at planning time; E-135 after the Epic 8 merge renumbered Epic 7's rows), "The rule for a humid period under way (Story 7.6; AD-3, AD-6, AD-27; PRD open question 13)": the rule word for word, the reason (FR-22, prd.md L517), what it means for the live feed (a run that began before the first hour of a live answer is seen shortened, Story 7.3), the DW-215 limit, and the soft goods hook's convention. Run `bash ci/tests/addendum.test.sh`.

**Acceptance Criteria:**
- Given the plug-in scan of step `"1"`, when it loads the real groups, then it lists `storm-warning` with `KIND`, `STEP` and a callable `detect`, and no `plan`; every candidate holds only the six fields, as codes, instants and numbers.
- Given the rule (Design Notes), when tier 1 runs the two "under way" rows, then 9 past and 3 coming hours give one period with the whole start and 12 hours, and 8 and 3 give none; the docstring and the addendum E-row state the rule in the same words.
- Given no stored reading of a worked source, when `detect` runs, then it gives no warning and reads no setting, so a step 1 install with no sample raises nothing (tier 1, and the tier 2 test 3).
- Integration (consumer `ocudocket_io.recompute:run`, Story 3.1, the recompute's one Python call): given stored `OcuHumidityReading` records on a throwaway stack with step 1 on, when the bridge call runs with `Context.Load().Plain()` and `Recompute.Readings()`, then it returns the one `storm-warning` candidate those records hold, converted from stored text (tier 2 `StormWarningTest`).
- Given step 1's engine package with no `soft-goods` module, when the hook runs with every step on, then it returns None and no candidate carries a soft goods block; given a probe engine module of step `soft-goods`, it returns that module's result only while the step is on.
- DW-215: given a plug-in module whose id is 33 characters, when the scan checks it, then it raises `PluginError` naming the 32-character limit before importing it; an id of 32 characters passes.
- Given this story's changes, when the shared-surface tests under Verification run, then they pass, and no engine, installer, contract, Flow, `expected/`, `data/` or `README.md` file changed.

### Review Findings

Code review 2026-12-05 (stage code-review, tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 32 raw findings, 25 entries after grouping: 10 patch, 4 defer, 11 rejected). Fields: severity, fix-risk, footprint, spec-status.

- [x] [Review][Patch] `TearDown` reads a count before it restores `^OcuDocket.Config`: when `RunDeclarations` fails before `OcuHumidityReading` exists, `DeleteReadings` reads `.n` on a failed statement (`%SQL.StatementResult.%DispatchGetProperty` throws), so steps stay `0 1` and the reconciler stays paused for later classes (blind-hunter+edge-case-hunter) — med, fix-risk low, in-story, clear [src/OcuDocket/Test/Rules/StormWarningTest.cls:53-60,84-99]
- [x] [Review][Patch] The DW-215 test checks "33" and "32" on the whole message, which starts with the probe package `ocdprobe<N>` (N is 28 today), so a few more probe tests make both checks pass on the package name (blind-hunter+edge-case-hunter+verification-gap) — med, fix-risk low, in-story, clear [python/tests/test_plugins.py:166-167]
- [x] [Review][Patch] The two-sources test cannot tell each source's own "now" from one shared "now": its recorded run is still under way at the live now, so a refactor to one shared now stays green (verification-gap) — med, fix-risk low, in-story, clear [python/tests/test_storm_warning.py:89-101]
- [x] [Review][Patch] Tier 2 test 3 cannot fail for AC 3: settings are always present and only `weather-source` candidates are counted, so "settings read first" stays green and the test no longer checks "no reading of a worked source" once a recorded sample is stored (verification-gap+acceptance-auditor) — med, fix-risk low, in-story, clear [src/OcuDocket/Test/Rules/StormWarningTest.cls:203-212]
- [x] [Review][Patch] Tier 2 tests 1 and 2 assume the stored settings 90, 12 and 48 and neither write nor check them, so another class's failed restore reads as a wrong candidate (verification-gap) — med, fix-risk low, in-story, clear [src/OcuDocket/Test/Rules/StormWarningTest.cls:75-81]
- [x] [Review][Patch] The real-package hook test pins "no soft goods module" unconditionally, so Epic 27.1's engine module turns it red and forces an edit of a step 1 file, which AD-28 and the Conventions row "Soft goods hook" rule out (acceptance-auditor) — med, fix-risk low, in-story, clear [python/tests/test_storm_warning.py:245-247]
- [x] [Review][Patch] `SoftGoodsHookTest` repeats `test_plugins.ProbePackages`'s temporary-package fixture instead of extending it, as `test_recompute.py` does (Rule 2; reviewer) — med, fix-risk low, in-story, clear [python/tests/test_storm_warning.py:221-243]
- [x] [Review][Patch] `_soft_goods_module` lists the package's modules with its own `pkgutil` loop, a copy of `plugins._modules` and a directory read outside the scan that the spec's AD-1 line allows (acceptance-auditor) — low, fix-risk low, in-story, clear [python/ocudocket/warnings/storm_warning.py:137-151]
- [x] [Review][Patch] The "later story" fixture comment says "a row after E-130" and its pass line "a row after E-131", while it now adds a row after the last one (blind-hunter) — low, fix-risk low, in-story, clear [ci/tests/addendum.test.sh:553,569]
- [x] [Review][Patch] AC 1's scan listing, AC 5's real-package half and AC 3's tier 2 half have no `mutation:` line (verification-gap, Rule 19) — low, fix-risk low, in-story, clear [spec `## Verification`]
- [x] [Review][Defer] The Python soft goods hook and Story 3.7's `OcuDocket.Flow.SoftGoods` seam disagree: `Shape.SoftGoodsOf` asks the one loaded subclass and raises on two, the hook silently answers None for two engine modules, and `Bridge.RecordFeatures` records the `soft-goods` feature only for a plug-in of kinds, jobs or warnings, which an engine module never is (blind-hunter) [python/ocudocket/warnings/storm_warning.py:137-162] — deferred: out-of-footprint (Flow is contended; Epic 27 wires the block), routed owner=27-1, DW-246
- [x] [Review][Defer] Under the rule with only the newest fetch worked, a live humid period under way is seen from each fetch's first hour: its start, subject and uid move at each later fetch (a new warning by FR-22's "another start"), and it drops once fewer than the shortest hours remain, the outcome E-135 gives as the rule's reason; older stored fetches that hold the earlier hours are ignored (blind-hunter+acceptance-auditor+reviewer) [python/ocudocket/warnings/storm_warning.py:94-105] — deferred: in-epic, Story 7.3 fetches past hours or amends the rule, routed owner=7-3, DW-247
- [x] [Review][Defer] Story 7.1's draft spec still lists Story 7.6's work as new (`storm_warning.py` NEW, `KIND_LENGTH`, the DW-215 rows, the two renamed tests), so dispatched as it stands it would re-create the module (edge-case-hunter+acceptance-auditor) [_bmad-output/implementation-artifacts/spec-7-1-record-the-weather-sample-and-fix-its-values-and-the-rule-fo.md:24,67,110-124] — deferred: the fix edits another spec, routed owner=7-1, DW-248
- [x] [Review][Defer] `StormWarningTest` copies `LotsTest.LoadedContext`/`ContextWith` and `RecomputeTest.MakeReading`/`DeleteWhere` as the spec directs (Rule 2, spec-forced copy; reviewer) [src/OcuDocket/Test/Rules/StormWarningTest.cls:84-149] — deferred: routed to the next stored-readings tier 2 test's story to unify into one fixture, owner=7-1, DW-249

**Rejected:**
- (blind-hunter) no test keeps E-135 and the docstring in the same words — low: the addendum is an append-only record of the decision when made; a later story that amends the rule adds a row, so tying E-135 to the live docstring would break on that legitimate edit.
- (edge-case-hunter) a repeated or off-hour row, or an empty `dataTime`, in the newest fetch gives an engine error that names no source and stops the recompute — low: the scan names the module and the hour, a bad worked row stopping the scan is the spec's I/O row "Bad reading", and no producer of such rows exists yet; a wrapper adds a branch.
- (edge-case-hunter) a soft-goods engine module with a syntax error or a non-literal STEP is skipped like a helper — low: Epic 27's own tests would see the missing block; telling "no STEP" from other refusals adds a branch on message text.
- (edge-case-hunter) an exception inside the found module's `soft_goods` is not wrapped with the module's name — low: nothing calls the hook yet; `Flow.SoftGoods`'s documented caller fails the warning with the thrown text.
- (edge-case-hunter) `steps` given as a string or None — false: the hook takes the step list as `plugins.scan` does, and no step name holds `soft-goods` inside another name.
- (edge-case-hunter) `BridgeTest` and `FigureGateTest` go red when the recorded steps hold 1 — low: those tests pin the shipped steps; a red there rightly reports a changed `release/steps` or another class's failed restore.
- (edge-case-hunter) a queued recompute during the class writes a storm-warning record — false: the class sends no command to the change item, `DataApi.Create` queues no recompute, and the reconciler is stopped for the class.
- (acceptance-auditor) `soft_goods` has a fourth, defaulted `package` parameter — low: every three-argument call of the Conventions row works; the default is the tests' seam.
- (acceptance-auditor) the PRD's open question 13 still reads open — not this story's change: the lead reports the rule to the Contest Planner, who records it in the PRD.
- (acceptance-auditor) the spec's Design Notes still say "5 hours" where E-135 says 6 — the fix edits the spec under review; E-135 is the record and is right.
- (acceptance-auditor) `ci/tests/addendum.test.sh` is outside the spec's file list — false as a defect: the change was needed and is declared as a footprint extension in the Auto Run Result.

## Spec Change Log

## Review Triage Log

### 2026-12-05 - Review pass
- verdicts: 32 findings (blind hunter 8, edge case hunter 10, verification-gap 13, intent-alignment 1) - high 0, medium 4, low 28, false 0, maybe-false 0; the rows below group findings that share a root cause or a verdict
- findings:
  - `[medium]` `[patch]` (verification-gap) `test_detect_never_calls_the_hook` cannot fail: `detect` has no package argument, so the probe module is unreachable - replaced by a test that patches `storm_warning.soft_goods` to raise and asserts it is not called; mutation recorded.
  - `[medium]` `[patch]` (verification-gap, blind hunter, edge case hunter; one root cause) `StormWarningTest` counts all `storm-warning` candidates of the stored table, so any other stored reading of a worked source (Story 7.1's seed) turns it red - the candidates are now counted for source `weather-source` only, and `Guard` asserts no other `weather-source` row is stored.
  - `[low]` `[patch]` (edge case hunter) `LoadedContext` returns an undefined variable when `Context.Load` fails - `context` is set to empty first.
  - `[low]` `[patch]` (blind hunter) E-135 says a 17-hour period is withdrawn 5 hours in; with the current hour counting as coming it is 6 - reworded.
  - `[low]` `[patch]` (verification-gap, four rows) the ACs for six fields, the 8-and-3 row, exactly one soft goods module and the DW-215 boundary had no `mutation:` line - four lines written, each mutation applied and seen red, tree restored byte-identical (`cmp` against copies).
  - `[low]` `[reject]` (verification-gap) AC 7 and the tier 2 `current`-row skip have no mutation line - AC 7 is a `git diff --stat` check, and the skip of a `current` row is pinned at tier 1 (`SourcesTest`); a lone 1-hour current row cannot change a tier 2 result by design.
  - `[low]` `[reject]` (verification-gap) the "same words in docstring and addendum" half of AC 2 has no executable test - static text; the lead's review reads both.
  - `[low]` `[reject]` (verification-gap) `test_the_real_engine_package_holds_no_soft_goods_module_in_step_one` goes red when Epic 27.1 adds its engine module - the AC names the real package; Epic 27.1 updates it with its module (noted under residual risks).
  - `[low]` `[reject]` (verification-gap) `soft_goods({}, {}, ["0", "1"])` cannot fail - it pins the steps guard, whose mutation the probe test already turns red.
  - `[low]` `[reject]` (verification-gap) `test_hours_before_the_stored_forecast_do_not_count` has the shape of the 8-and-3 case - it is the matrix row as written and fails under the shortest-0 mutation.
  - `[low]` `[reject]` (verification-gap, other) the all-steps roster pin was reduced to step 0 plus membership of `storm-warning` - the spec directs this so a plug-in another epic adds does not break it (blind hunter and edge case hunter file the same; by design).
  - `[low]` `[reject]` (verification-gap, other) the final `sorted` in `detect` is redundant - kept as the stated order guarantee; the engine's order is not part of its contract; no harm.
  - `[low]` `[reject]` (blind hunter) E-135 lacks a date, a stack and an owner decision like E-129 to E-131 - those rows record measurements; E-135 records an in-stage decision the lead reports, and the addendum test pins ids in sequence.
  - `[low]` `[reject]` (blind hunter) the tier 2 class does not cover a run under way - the spec's tier 2 tests 1 to 3 are written as built; the rule is pinned at tier 1 (intent-alignment layer notes the same surface split).
  - `[low]` `[reject]` (blind hunter) `soft_goods` swallows `PluginError` and reaches `plugins._step_of` - the engine package holds helper modules with no STEP, which must be skipped; the spec names `plugins._step_of` (edge case hunter files the same).
  - `[low]` `[reject]` (blind hunter) `readingHour` and `dataTime` are not validated beyond the engine's own checks - the engine refuses a non-instant hour, and `plugins.detect` turns that into a `PluginError`; an empty `dataTime` is a feed fault no story produces.
  - `[low]` `[reject]` (blind hunter, edge case hunter) the id limit does not take the uid's 50 characters into account - `plugins.detect` already refuses a uid over 50.
  - `[low]` `[reject]` (edge case hunter) an under-way period seen from the first held hour changes start and uid across fetches - stated in E-135 and the spec's Design Notes as Story 7.3's option; by design.
  - `[low]` `[reject]` (edge case hunter, three rows) no source named in the engine's error for an empty `dataTime`, a repeated hour or a huge look-ahead - the scan names the module; none is produced by the stored records; the guards would add branches.
  - `[low]` `[reject]` (edge case hunter, two rows) `soft_goods` does not check that the found module has a callable `soft_goods`, nor `steps` None - Epic 27.1 owns that module's shape; the caller passes the step list.
  - `[low]` `[reject]` (edge case hunter) the DW-215 check runs only when the step is on - the spec puts it in `_check` before the import; a switched-off step loads nothing.
  - `[low]` `[reject]` (edge case hunter) the removed roster test (see above) - same row.
  - `[low]` `[reject]` (edge case hunter) the tier 2 counts can pass or fail by accident on other readings - same root cause as the second patch row.
  - `[low]` `[reject]` (intent-alignment, six descriptive points) tier 1 pins the scan listing and the under-way rule while tier 2 pins the bridge call; the hook has a fourth defaulted parameter; DW-215 is enforced in the scan only - all match the spec as written, no divergence from its intent.

## Design Notes

**Governing ADs:** AD-1 (pure core), AD-2 (one module found by the scan), AD-3 (weather "now" is the newest stored forecast time of each source), AD-6 and AD-27 (candidates; subject is the source and start, uid `storm-warning__<subject>`), AD-19 (a warning closes by its own "now"), AD-20 (readings carry source and time; periods worked by the rules core), AD-21 (no expected figure here: Story 7.1 writes `expected/`), AD-22 (tiers), AD-28 (the soft goods block filled by this module from one engine function when the scan finds it).

**Rule for a humid period under way (PRD open question 13). Decided in-stage, reusing the earlier Story 7.1 plan's decision; the lead reports it to the Contest Planner for the PRD.** Text for the docstring and the addendum:

> A humid period already under way at the forecast's time counts its humid hours already past. A run of consecutive forecast hours at or above the threshold that started before "now" and ends after it is a humid period when its whole length (the hours before now that the stored forecast holds, plus the hours from now on) is at least the shortest humid period. Its start and its length are those of the whole run. Hours before the first hour the stored forecast holds are not known and do not count. So a storm warning raised for a coming period stays while the period runs, and leaves only when the period has passed or a later forecast drops it.

- Why: under "only hours still to come count", a warning for a 17-hour period would be withdrawn 5 hours into the humid weather, against FR-22 ("leaves the strip when its humid period has passed", prd.md L517), and one start would appear and vanish (churn). The engine (Story 2.2) already applies the shortest length to the whole run, so the module keeps the engine's under-way periods as they come; the decision, its doc and its tests live in the module.
- For Story 7.3: a period that began before the first hour of a live answer is seen shortened; asking the source for past hours is 7.3's option.

**Decided in-stage:**
1. **Sources.** Only `recorded-sample` and `weather-source` are worked, so test sources (`zz-*`, used by `RecomputeTest` and `listed-install.test.sh`) never give storm warnings, and unparsable test rows never break the recompute. Only the newest fetch of each source is worked (AD-3).
2. **Settings read lazily.** Settings are read only when a worked source has forecast rows, so "no readings, no warning" holds even where step 1's settings are absent.
3. **The soft goods hook.** AD-28 says this module fills the block "from one engine function when the scan finds that function", and Epic 27.1 adds that function "in its own module under `python/ocudocket/engine/`, naming `STEP = "soft-goods"`" and edits no step 1 file. Story 2.3 put the block on read (the object has no attribute for it; `candidates.match` drops a field that is no attribute). So the module offers `soft_goods(tables, context, steps)`, which the reader of the warning calls, and `detect` adds nothing. The convention it fixes (an engine module whose `STEP` is `soft-goods` exposes `soft_goods(tables, context)`) is new: the lead may record it as a spine Conventions row (Rule 20).
4. **DW-215's limit lives in `candidates`.** 32 is the head object's `kind` maxLength (E-130); `OcuCandidate`'s contract story must keep at least 32.
5. **Tier 2 test placement.** `Test/Rules/StormWarningTest.cls` (it pins the bridge call over stored records), not `Test/Flow` (contended, not granted). It calls the bridge only, so it writes no candidate and needs no issue KPI (Story 7.2).
6. **The lead's dirty tree at dispatch.** Step 1's sanity check found `cycle-log-epic-7.md` modified by one lead line (`nws_probe`) appended after this stage was spawned; the plan stage commits nothing, so it went on.
7. **Spine.** The `## Deferred` row "A humid period already under way" is decided by this story. Rule 20 makes the spine the lead's write: mark it `[DECIDED 2026-12-05, Story 7.6]` pointing to the E-row and `storm_warning.py`, then memlog and `lint_spine.py`. The implement stage does not edit the spine. The row "The recorded sample's values" stays for Story 7.1.
8. **Note for Story 7.1 (the lead routes it).** Once the sample is seeded with step 1 on, the recompute writes an open `storm-warning` record. Until Story 7.2 declares its issue KPI, the reconcile never lists it (`Reconcile.cls:55,113-116`) and `AfterInstall.WaitListed` (`:248`) stops the install, so `listed-install.test.sh` and `--ipm loaded` would go red. Story 7.1's plan must order its seed against Story 7.2's KPI. Nothing in 7.6 writes a record.

**Ledger:** DW-215 is addressed (the `candidates.py` and `plugins.py` tasks, the I/O row and the AC).

**Integration ACs and linkage:**
- Consumes: Story 2.2 (`engine.weather.humid_periods`); Story 2.3 (object shapes, settings); Story 3.1 (`ocudocket_io.recompute:run` and the candidate writer); Story 1.10 (the scan).
- Consumed-by: Story 7.1 (its tier 1 test runs `detect` over the sample; its `expected/` values are `detect`'s); Story 7.2 (the recorded period's candidate becomes the product's issue; the warning's reader calls `soft_goods`); Story 7.3 (live readings of `weather-source`, same rule); Epic 27 (the engine module the hook finds).
- The Integration AC is the tier 2 bridge call (consumer `ocudocket_io.recompute:run`).

**Extend, don't copy (Rule 2):** the settings read follows `next_expiring._setting`; the hook reuses `plugins._step_of`; `StormWarningTest` reuses `RecomputeTest`'s guard, pause and save pattern, `MakeReading`'s record shape and `LotsTest.ContextWith` (copy the few lines; it does not subclass a test, since `%UnitTest` setup hooks differ).

**Footprint extensions (outside `src/OcuDocket/Api/Humidity*`, `python/ocudocket_io/weather*`, `data/**sample*`; none contended):**
- `python/ocudocket/warnings/storm_warning.py`, `python/ocudocket/plugins.py`, `python/ocudocket/candidates.py`
- `python/tests/test_storm_warning.py`, `python/tests/test_plugins.py`
- `src/OcuDocket/Test/Rules/StormWarningTest.cls`
- `src/OcuDocket/Test/Rules/BridgeTest.cls`, `src/OcuDocket/Test/Ops/FigureGateTest.cls` (wording only)
- the addendum (`_bmad-output/planning-artifacts/architecture/.../addendum.md`)

**For the Contest Planner (the lead reports):** the rule above, for the PRD's open question 13.

## Verification

Run `ci/` scripts with `TMPDIR` = the session scratchpad. Make folders only with `mktemp -d "$TMPDIR/ocd.XXXXXX"` and never remove them (Rule 22). Build each tree into a uniquely named folder, for example `D=$(mktemp -d "$TMPDIR/ocd-e7-76.XXXXXX")/e7tree; bash ci/release-tree.sh "$D"` (DW-165). No test runs on slot A; stateful tests run on a throwaway stack this stage starts and takes down, one class per call.

**Commands:**
- (loop) `bash ci/tests/python-unit.test.sh` -- expected: PASS, with `test_storm_warning` and `test_plugins` green.
- (loop) `bash ci/static-checks.sh` -- expected: exit 0 (steps, layers, clock).
- (loop) `python3 -I ci/signature.py print | diff - ci/seams.txt` -- expected: no output; a pinned plug-in line that changes is updated in `ci/seams.txt` in the same change.
- (loop) `bash ci/tests/addendum.test.sh`, `bash ci/tests/steps.test.sh`, `bash ci/tests/layers.test.sh` -- expected: each exits 0.
- (loop) Slot A, compile only: `iris_server_info` (`server: "ocudocket-slot-a"`, 2026.1), then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of each new or changed class -- expected: clean.
- (loop) `bash ci/stack.sh up --name s76 --from "$D" > "$TMPDIR/s76.log" 2>&1; echo rc=$?` -- expected: rc=0. Then one `ci/stack.sh session --name s76 SC` per class (`Set ^UnitTestRoot=...`, `DebugRunTestCase(...,"/nodelete")`): `Rules.StormWarningTest`, `Rules.BridgeTest`, `Ops.FigureGateTest`, `Ops.StepOneDeclarationsTest`, `Flow.RecomputeTest` -- expected: each green, its method count equal to its `Test` methods.
- (loop) The same classes again in reverse order, one per call; then `bash ci/stack.sh down --name s76` -- expected: all green; `ci/stack.sh ls` lists no `s76`.
- (once) `bash ci/tier.sh 2 --from "$D2" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: PASS, methods = 422 + the new ones.
- (once) `bash ci/tier.sh 3 --from "$D3" > "$TMPDIR/tier3.log" 2>&1; echo rc=$?` -- expected: PASS; `listed-install.test.sh` (step 1 on, `storm-warning` loaded) has no FAIL.
- (once) `bash ci/install-tier.sh --tree "$D4" --ipm loaded > "$TMPDIR/ipm-loaded.log" 2>&1; echo rc=$?` -- expected: rc=0, the same three `CHECK zz-` lines and no other new one.
- (once) `bash ci/tests/readme.test.sh` and `bash ci/tests/static-checks.test.sh` -- expected: each passes.
- (once) `git diff --stat -- python/ocudocket/engine src/OcuDocket/Flow src/OcuDocket/Ops/Installer.cls src/OcuDocket/Ops/AfterInstall.cls src/OcuDocket/Ops/SeedDeclaration.cls contract expected data README.md` -- expected: empty.

**Shared surfaces:** the real plug-in roster with every step on (`test_plugins.py:73-74`, changed); the wording of the no-plug-in tests (`BridgeTest`, `FigureGateTest`); the plug-in listing and recorded features where step 1 is on (`RecomputeTest`, `listed-install.test.sh`, `--ipm loaded`: `storm-warning` sorts before the `zz_*` probes); the `OcuHumidPeriod` table and the install's listed wait (`StepOneDeclarationsTest`, `AfterInstall.WaitListed`: unchanged while no storm warning is written); the addendum's E-row sequence.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; apply, see red, restore, `git status --short` unchanged; record as `mutation: ... -> red: ...`):**
- Rule: `detect` drops `underWay` periods -> the "under way, past hours count" test.
  mutation: `detect` skips every period whose `underWay` is true -> red: `test_storm_warning.UnderWayTest.test_nine_past_hours_and_three_coming_give_one_candidate_with_the_whole_run`.
- Sources: `detect` works every source -> the "rows not worked" test.
  mutation: the source test removed from `_forecasts` -> red: `test_storm_warning.SourcesTest.test_rows_that_are_not_worked_are_skipped_before_anything_is_parsed` (the `zz-test` humidity `abc` is parsed).
- Now: `detect` passes every fetch's rows -> the "older fetches" test.
  mutation: `_forecasts` keeps the rows of every `dataTime`, not only the newest -> red: `test_storm_warning.SourcesTest.test_only_the_newest_fetch_of_a_source_is_worked`.
- No readings: settings read before the readings check -> the "no readings" test.
  mutation: the three settings read before `_forecasts` and its empty check -> red: `test_storm_warning.NoReadingsTest.test_no_readings_give_no_warning_and_read_no_setting` (every subTest).
- Conversion: the threshold passed as text -> the tier 2 test 1.
  mutation: `_threshold` returns the setting text, not the Decimal -> red: tier 1 (nine tests of `test_storm_warning`) and, applied to the installed package file of a stack, tier 2 `Rules.StormWarningTest` (`TestStoredReadingsGiveTheOneStormWarningConvertedFromText` and `TestAShortestPeriodOneHourLongerThanTheRunGivesNone`, the bridge call answering `the threshold must be an integer or a finite Decimal`); restored, green.
- Hook: `soft_goods` ignores `steps` -> the "soft goods, found" test.
  mutation: the `soft-goods` in `steps` check removed -> red: `test_storm_warning.SoftGoodsHookTest.test_a_probe_engine_module_of_step_soft_goods_gives_its_result_only_while_the_step_is_on`.
- DW-215: the length check removed -> the 33-character test.
  mutation: the `KIND_LENGTH` check in `plugins._check` made unreachable -> red: `test_plugins.ScanTest.test_a_plug_in_id_of_32_characters_is_listed_and_one_of_33_is_refused_before_it_is_imported`.
- Six fields only (AC 1):
  mutation: `detect` adds `underWay` to each candidate -> red: `test_storm_warning.ComingPeriodsTest.test_a_coming_run_of_the_shortest_length_is_one_candidate_with_the_six_fields` and `ScanTest.test_the_uid_and_the_highest_humidity_as_a_decimal_string_through_the_scan`.
- Whole-run length (AC 2, 8 past and 3 coming):
  mutation: `detect` passes a shortest length of 0 to the rules core -> red: `UnderWayTest.test_eight_past_hours_and_three_coming_are_too_short_in_all`, `UnderWayTest.test_hours_before_the_stored_forecast_do_not_count` and `ComingPeriodsTest.test_a_run_one_hour_short_is_no_candidate`.
- Exactly one soft goods module (AC 5):
  mutation: `_soft_goods_module` answers the first module when there are two -> red: `SoftGoodsHookTest.test_two_modules_of_step_soft_goods_find_none`.
- `detect` never calls the hook (AC 5):
  mutation: `detect` calls `soft_goods(tables, context, ["soft-goods"])` before it returns -> red: `SoftGoodsHookTest.test_detect_never_calls_the_hook` (the hook is patched to raise).
- DW-215 boundary (AC 6):
  mutation: the length check reads `>=` in place of `>` -> red: `test_plugins.ScanTest.test_a_plug_in_id_of_32_characters_is_listed_and_one_of_33_is_refused_before_it_is_imported` (the 32-character id is refused).

**QA stage (2026-12-05): every mutation re-applied by the QA stage, red observed, restored with `git checkout`, `git status --short` empty after each.** No test was added: every AC already had a pinning test and a mutation line. The rule's two sides are pinned by `UnderWayTest.test_nine_past_hours_and_three_coming_give_one_candidate_with_the_whole_run` (9 past + 3 to come gives one candidate, start `hour(-9)`, 12 hours) and `UnderWayTest.test_eight_past_hours_and_three_coming_are_too_short_in_all` (8 + 3 gives none).
- mutation: `detect` skips periods whose `underWay` is true → red: `UnderWayTest.test_nine_past_hours_and_three_coming_give_one_candidate_with_the_whole_run` (QA)
- mutation: the shortest length passed to the rules core is 0 → red: `UnderWayTest.test_eight_past_hours_and_three_coming_are_too_short_in_all`, `UnderWayTest.test_hours_before_the_stored_forecast_do_not_count`, `ComingPeriodsTest.test_a_run_one_hour_short_is_no_candidate` (QA)
- mutation: `_forecasts` works every source → red: `SourcesTest.test_rows_that_are_not_worked_are_skipped_before_anything_is_parsed`, `NoReadingsTest.test_no_readings_give_no_warning_and_read_no_setting`, `ScanTest.test_the_foreign_source_with_an_unparsable_humidity_never_breaks_the_scan` (QA)
- mutation: `_forecasts` keeps rows of every `dataTime` → red: `SourcesTest.test_only_the_newest_fetch_of_a_source_is_worked` (QA)
- mutation: the settings are read before the readings check → red: `NoReadingsTest.test_no_readings_give_no_warning_and_read_no_setting` (four subTests) (QA)
- mutation: `detect` adds `underWay` to each candidate → red: `ComingPeriodsTest.test_a_coming_run_of_the_shortest_length_is_one_candidate_with_the_six_fields`, `ScanTest.test_the_uid_and_the_highest_humidity_as_a_decimal_string_through_the_scan` (QA)
- mutation: `soft_goods` ignores `steps` → red: `SoftGoodsHookTest.test_a_probe_engine_module_of_step_soft_goods_gives_its_result_only_while_the_step_is_on` (QA)
- mutation: a `current` row of a worked source is worked → red: `SourcesTest.test_a_current_row_of_a_worked_source_does_not_set_now`, `SourcesTest.test_rows_that_are_not_worked_are_skipped_before_anything_is_parsed`, `NoReadingsTest` (QA)
- mutation: a candidate's `dataTime` is not its source's "now" → red: `ComingPeriodsTest...six_fields`, `SourcesTest.test_a_current_row_of_a_worked_source_does_not_set_now`, `SourcesTest.test_each_source_is_worked_against_its_own_now_and_the_candidates_are_sorted_by_source` (QA)
- mutation: `_threshold` returns the text → red: 17 tier 1 tests of `test_storm_warning` (QA); and on a throwaway stack (`ci/stack.sh up --name s76qa`, the installed package file of the container changed then restored byte-identical with `cmp`) `Rules.StormWarningTest` 2 of 3 red (`TestStoredReadingsGiveTheOneStormWarningConvertedFromText`, `TestAShortestPeriodOneHourLongerThanTheRunGivesNone`), green again once restored (QA)
- mutation: the `plugins._check` length test reads `>=` → red: `test_plugins.ScanTest.test_a_plug_in_id_of_32_characters_is_listed_and_one_of_33_is_refused_before_it_is_imported` (QA)
- mutation: the `plugins._check` length test is `if False` → red: the same test (QA)
- mutation: `candidates.KIND_LENGTH = 33` → red: the same test (QA)
- QA tier 2 on `ci/stack.sh` stack `s76qa` (one class per call, taken down; `ci/stack.sh ls` lists none): `Rules.StormWarningTest` 3 of 3, `Rules.BridgeTest` 12 of 12, `Ops.FigureGateTest` 3 of 3, each method count equal to its `Test` methods. Tier 1 `ci/tests/python-unit.test.sh` 366 tests, `ci/static-checks.sh`, `ci/tests/addendum.test.sh` and the seams diff pass; `git diff --stat fa0ac77..HEAD` over the protected paths is empty.

**Code review (2026-12-05): each mutation applied, red observed, restored from a scratchpad copy (`cmp` byte-identical; `git status --short` the same before and after).**
- mutation: `detect` passes the newest now of all sources to the rules core (each candidate keeps its own `dataTime`) → red: `SourcesTest.test_each_source_is_worked_against_its_own_now_and_the_candidates_are_sorted_by_source` (the recorded run now ends at the weather source's now) (CR)
- mutation: the DW-215 refusal says only "is too long for a candidate's kind" → red: `test_plugins.ScanTest.test_a_plug_in_id_of_32_characters_is_listed_and_one_of_33_is_refused_before_it_is_imported` (the reason is checked, not the probe package's name) (CR)
- mutation: `STEP = "0"` in `storm_warning.py` → red: `ScanTest.test_the_scan_of_step_one_lists_the_plug_in_with_no_plan_and_no_figures`, `ScanTest.test_the_plug_in_is_off_while_step_one_is_off`, `test_plugins.ScanTest.test_the_real_groups_hold_no_plug_in_of_step_zero_and_the_storm_warning_of_step_one` (AC 1, the scan listing) (CR)
- mutation: `soft_goods` answers `{}` when no module is found → red: `SoftGoodsHookTest.test_the_real_engine_package_holds_no_soft_goods_module_in_step_one`, `SoftGoodsHookTest.test_two_modules_of_step_soft_goods_find_none` (AC 5, the real package) (CR)
- mutation: `soft_goods` ignores `steps`; `_soft_goods_module` answers the first of two → red as recorded above, with `SoftGoodsHookTest` now built on `test_plugins.ProbePackages` and `_soft_goods_module` listing through `plugins._modules` (CR)
- mutation (tier 2, AC 3): the three settings read before `_forecasts` and its empty check, written into the installed `/durable/iris/mgr/python/ocudocket/warnings/storm_warning.py` of stack `ocd-epic-7-cr76` → red: `Rules.StormWarningTest.TestNoReadingOfAWorkedSourceGivesNone` only ("the setting humidity-threshold is missing" on its empty-threshold call); restored byte-identical (`cmp`) (CR)
- mutation (tier 2, AC 4, re-run because `Guard` changed): `_threshold` returns the text → red: `TestStoredReadingsGiveTheOneStormWarningConvertedFromText`, `TestAShortestPeriodOneHourLongerThanTheRunGivesNone`; restored byte-identical (CR)
- CR runs: tier 1 `ci/tests/python-unit.test.sh` 366 tests, `ci/static-checks.sh`, `ci/tests/addendum.test.sh` and the seams diff pass. Slot A: `StormWarningTest` compiles clean (compile only). Stack `ocd-epic-7-cr76` (`ci/stack.sh up --name cr76` from the working tree, taken down; `ci/stack.sh ls` no longer lists it): `Rules.StormWarningTest` 3 of 3 green on its first run, after each restore and on a last run, `^OcuDocket.Config("steps")` back to `0` after each. No other tier 2 class changed; `ci/tier.sh 2` and 3 were not re-run (the module change lists the same modules through `plugins._modules`, and no other class reads the changed test class).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Added the step 1 storm warning plug-in `python/ocudocket/warnings/storm_warning.py` (`detect`, `soft_goods`; the rule for a humid period under way stated in its docstring and in addendum row E-135), the DW-215 limit (`candidates.KIND_LENGTH = 32`, refused in `plugins._check` before the import), tier 1 and tier 2 tests, and the wording fixes of the two "no plug-in" tests. No weather data was fetched; nothing was added under `data/` or `expected/`.

**Files changed.**
- `python/ocudocket/warnings/storm_warning.py` (new): the plug-in and the hook.
- `python/ocudocket/candidates.py`, `python/ocudocket/plugins.py`: `KIND_LENGTH` and the id-length refusal.
- `python/tests/test_storm_warning.py` (new, 27 tests), `python/tests/test_plugins.py`: tier 1.
- `src/OcuDocket/Test/Rules/StormWarningTest.cls` (new, 3 tests): tier 2, bridge call over stored readings.
- `src/OcuDocket/Test/Rules/BridgeTest.cls`, `src/OcuDocket/Test/Ops/FigureGateTest.cls`: wording only.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md`: row E-135.
- `ci/tests/addendum.test.sh`: its "later story" fixture no longer hard-codes E-132 (outside the spec's list; a footprint extension).

**Footprint extensions (none contended):** the paths above outside `src/OcuDocket/Api/Humidity*`, `python/ocudocket_io/weather*` and `data/**sample*`, plus `ci/tests/addendum.test.sh`. No Flow path was touched.

**Review.** Patches applied: 2 medium (the hook test that could not fail; the tier 2 counts that assumed an empty readings table), 3 low (an undefined return in `LoadedContext`, the E-135 hour count, four missing `mutation:` lines). Deferred: none. Rejected: see the Review Triage Log, each with its reason. Follow-up review recommended: false (both medium patches were verified red-then-green and ran green on a stack).

**Verification.** `ci/tests/python-unit.test.sh` (366 tests), `ci/static-checks.sh`, `ci/tests/addendum.test.sh`, `steps.test.sh`, `layers.test.sh`, `readme.test.sh`, `static-checks.test.sh` all exit 0; the seams diff is empty; `git diff --stat` over the protected paths is empty. Slot A: `StormWarningTest` compiles clean. Stack `s76`: `Rules.StormWarningTest` 3 of 3 green after the patches (the implementation pass also ran `BridgeTest`, `FigureGateTest`, `StepOneDeclarationsTest` and `RecomputeTest` green in both orders); stack taken down. After the last patch, `ci/tier.sh 2` passed: 50 classes, 425 methods, 5 scripts. `ci/tier.sh 3` and `ci/install-tier.sh --ipm loaded` passed in the implementation pass (tier 3: 3 classes, 26 methods, 1 script; ipm: rc 0 with the same three `CHECK zz-` lines) and were not run again after the review patches, which touched only a tier 1 test, a tier 2 test class and addendum wording, none of which those runs read.

**Residual risks.**
- `test_the_real_engine_package_holds_no_soft_goods_module_in_step_one` goes red when Epic 27.1 adds its `soft-goods` engine module; that story updates it with its module.
- Story 7.1's seed and Story 7.2's issue KPI must be ordered (Design Notes item 8); `StormWarningTest` now counts only `weather-source` candidates and asserts no other `weather-source` row is stored.
- The rule for a humid period under way (E-135) is for the Contest Planner's PRD open question 13; the spine's Deferred row is the lead's to mark.
