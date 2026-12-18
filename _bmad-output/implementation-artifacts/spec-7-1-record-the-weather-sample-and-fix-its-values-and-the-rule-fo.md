---
title: 'Story 7.1: Record the weather sample, and fix its values and the rule for a humid period under way'
type: 'feature'
created: '2026-12-05'
status: 'done'
baseline_revision: '4199e135bfae8635c051eff8ce2092fd5a2bdd79'
baseline_commit: '4199e135bfae8635c051eff8ce2092fd5a2bdd79'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-7-8-the-weather-service-reader-the-recording-tool-and-the-sample.md'
warnings: [oversized]
deferred:
  - summary: >-
      StormWarningTest.Candidates keeps its own copy of the bridge call that ReadingsFixture.Candidates (new in Story 7.1) holds; switch it to the fixture.
    evidence: |-
      Story 7.1 adds ReadingsFixture.Candidates from StormWarningTest.Candidates' body for WeatherSampleTest, and DW-248 keeps Story 7.6's StormWarningTest out of Story 7.1. Story 7.2 edits the storm tests for DW-260 and DW-261 and can make the switch (Rule 2: a forced copy is routed to the story that unifies it).
    location: >-
      src/OcuDocket/Test/Rules/StormWarningTest.cls:141, src/OcuDocket/Test/Product/ReadingsFixture.cls
    severity: low
  - summary: >-
      Until Story 7.2 lists the storm warning as a plug-in, nothing tests that the install's figure gate would open a file named for a listed owner, so the owner name humidity is pinned only by the file-list assertion of FigureGateTest.
    evidence: |-
      The rename mutation (humidity.json to storm-warning.json) turned only TestThePackageHoldsNoExpectedFileButTheEngineFiles red, because storm-warning is not a listed plug-in yet. Story 7.2 lists it and can add the gate case to FigureGateTest (the rename mutation then goes red in the step 1 gate test too).
    location: >-
      src/OcuDocket/Test/Ops/FigureGateTest.cls, expected/supplied/2026-12-11/humidity.json
    severity: low
---

<intent-contract>

## Intent

**Problem:** Task 3 has no recorded sample in the repository: nothing under `data/` for Story 7.8's seed declaration to load, and no statement of the humid period's values in `expected/` (PRD open question 16; spine `## Deferred` "The recorded sample's values"). The lead recorded the sample on 2026-12-05 with Story 7.8's tool (exactly one humid period); the four files wait outside git.

**Approach:** Copy the four captured files into `data/` byte for byte (sha256 checked), write the period's values, as Story 7.8's `recording` works them through Story 7.6's `detect`, once to `expected/supplied/2026-12-11/humidity.json`, and pin both: tier 1 tests over the committed files, and a tier 2 test that seeds the real file through `WeatherSampleSeed.Apply()` and reads the one recorded storm warning back from the recompute's Python call. Credit the National Weather Service data in `THIRD-PARTY-NOTICES.md`, record the recording in the addendum, and report the values.

## Boundaries & Constraints

**Always:**
- **As it came (U-82 (B)).** The four `data/` files are copies of the capture in `~/git/contests/contest-50/OcuDocket/.worktrees/.coordination/epic-7-prompts/weather-capture-1/data/`, each with the sha256 of the Spec Change Log. Nothing fetches the service again, and nothing edits a value.
- **One statement (AD-21).** `humidity.json` is the one file that states the period's start, length, highest humidity and the recorded time. Tests read it; no test restates its values.
- **Owner `humidity`** (the Humidity area, AD-2 "an area or a kind"). The install's figure gate compares only the listed plug-ins' and the engine owners' files (`expected.owners`), so it never opens this file and a step 1 install is unchanged.
- **Default settings** come from the three `src/OcuDocket/Ops/*Setting.cls` `Default` parameters (90, 12, 48) through `ci/weather.py`'s `read_settings`, never restated in Python.
- **Seed stays off.** `WeatherSampleSeed` stays `[ Abstract ]` with no `Step`. An install with step 1 on stores no `recorded-sample` row and raises no storm warning (Story 7.2 switches it on with its issue KPI).
- **No live service.** No automated test or CI job calls api.weather.gov.

**Never:**
- Fetch api.weather.gov or run `ci/weather.py probe|record` against it.
- Change Story 7.6's work (DW-248): `python/ocudocket/**`, `python/tests/test_storm_warning.py`, `python/tests/test_plugins.py`, `src/OcuDocket/Test/Rules/BridgeTest.cls`, `src/OcuDocket/Test/Rules/StormWarningTest.cls`. The one exception is the assertion of `FigureGateTest.TestThePackageHoldsNoExpectedFileButTheEngineFiles` (Task 7), which this story's new file turns red.
- Change Story 7.8's code: `python/ocudocket_io/weather.py`, `ci/weather.py`, `src/OcuDocket/Ops/WeatherSampleSeed.cls`, `python/tests/test_weather.py`, `python/tests/test_weather_tool.py`. Its test helper `ReadingsFixture` gains one method (Task 5), and its `WeatherSampleSeedTest` changes one method (Task 6, DW-256).
- Edit `src/OcuDocket/Ops/Installer.cls`, `AfterInstall.cls`, `SeedDeclaration.cls`, `python/ocudocket_io/expected.py`, `ci/readme.py`, `README.md`, `contract/**`, `src/OcuDocket/Flow/**`, or the spine (the lead's write, Rule 20).
- Make a folder under `data/`, a copy of `humidity.json` under `2026-12-14`, or any Open-Meteo file. Do not switch the seed on, or add an issue KPI, catalog, area or production item.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Answers as fetched | committed `data/weather-sample-forecast.json`, `-current.json` | sha256 `8aa683ee...27b7` and `a86007e6...9654` (full values in the change log) | a changed byte fails tier 1 |
| Recording reproduced | `weather.recording(forecast, current, recordedAt, station, settings, requests)`, the last four from `data/weather-sample.json` and the setting classes | its `files` equal the four committed files byte for byte | none |
| One period | `detect` over the readings file's rows as text, default settings | exactly one candidate: source `recorded-sample`, start `2026-12-07T02:00:00Z`, 12 hours, highest `100`, dataTime `2026-12-05T18:31:22Z`, equal to `humidity.json` | none |
| Whole answer | `detect` over every hour of the forecast (`weather.readings` with no `until`) | the same one candidate | none |
| One hour longer | `shortest-humid-period` = 13 | no candidate | none |
| Rows | `data/weather-sample-readings.json` | 80 records with unique uids: the current one first (KCXY, 89.58 at `2026-12-05T17:56:00Z`), then 79 forecast hours from `2026-12-05T12:00:00Z` to `2026-12-08T18:00:00Z`; every instant 20 characters; every `dataTime` the recorded time | none |
| Seed (tier 2) | throwaway stack, step 1 on, no `recorded-sample` row | `WeatherSampleSeed.Apply()` stores the 80 rows; `WeatherSampleSeed.Count()` is 80; a second `Apply()` creates nothing | none |
| Recompute (tier 2, Integration) | after the seed | `ocudocket_io.recompute:run` gives exactly one `storm-warning` candidate of source `recorded-sample`, equal to `humidity.json` (read through `ocudocket_io.expected:read`, owner `humidity`); with the shortest period one hour longer, none | none |
| Step 1 install | installer declarations, step 1 on | the seed does not run; no `recorded-sample` row; the figure gate passes with `humidity.json` present | none |

</intent-contract>

## Code Map

- Capture: `~/git/contests/contest-50/OcuDocket/.worktrees/.coordination/epic-7-prompts/weather-capture-1/data/` (four files) and `record-output.txt` (the tool's output). Planning re-ran `weather.recording` over them (`python3.12 -I -B`, files read with `newline=""`): all four bytes equal, period as in the matrix, runs found: 7 h from `2026-12-06T07:00Z` (highest 93, too short) and 12 h from `2026-12-07T02:00Z` (highest 100). The two answers have LF and no final newline; keep them so (`.gitattributes` `* text=auto eol=lf`; no check needs a final newline).
- `python/ocudocket_io/weather.py` -- Story 7.8's reader. READ-ONLY. Uses: `recording` (`:267`, returns `{"files", "period"}`, `period.highest` already IRIS numeric text), `seed_records` (`:227`), `readings` (`:196`), `text_rows` (`:234`), `plain`, `SOURCE`, `SAMPLE_USER_AGENT`, the four `*_FILE` paths (`:41-44`).
- `ci/weather.py:83` `read_settings(root)` -- the three settings from the classes. Load it in the tier 1 test with `importlib.util.spec_from_file_location` (the module has a `__main__` guard and no import-time work beyond putting `python/` on `sys.path`).
- `python/ocudocket/warnings/storm_warning.py` -- `detect(tables, context, readings)`, rows of text, settings in `context["settings"]`. READ-ONLY (7.6).
- `python/ocudocket_io/expected.py:79` `read(folder, dataset, as_of, owners)` -- `humidity` passes `PLUGIN_ID`; figure names must match `FIGURE_NAME`; values int or str. `owners` (`:119`) = listed plug-in ids + `step-<n>-engine`, so the gate (`Ops/Figures.cls:42-66`) never opens `humidity.json`. READ-ONLY.
- `src/OcuDocket/Ops/WeatherSampleSeed.cls` -- abstract, `File = "weather-sample-readings.json"`, `Source = "recorded-sample"`, `Count()` filtered by source. READ-ONLY. `SeedDeclaration.Apply` (`:34`) reads `PackageFolder() _ "data/" _ ..#File`.
- `src/OcuDocket/Test/Ops/FigureGateTest.cls:25-39` -- `TestThePackageHoldsNoExpectedFileButTheEngineFiles` counts every `*.json` of `expected/supplied/<AsOf>/` other than `step-1-engine.json` and asserts 0: `humidity.json` makes it red (tier 2). `TestWithStep1OnAHeldInstanceFindsTheEngineFileAndIsNotStopped` (`:41`) runs `Figures.CheckFigures(1)` with step 1 on and stays green only while the gate does not compare `humidity.json`.
- `src/OcuDocket/Test/Ops/WeatherSampleSeedTest.cls:181-201` -- the order test. It asserts `IsOn("1")`, which holds only because `TestRestorePuts...` (runs before it alphabetically) calls `StepOne` again (DW-256 occurrence). Its "every step on" half already sets `^OcuDocket.Config("steps")` itself and puts it back.
- `src/OcuDocket/Test/Rules/StormWarningTest.cls:22-60,141-160` -- the stack-only class pattern to follow (`ReadingsFixture.StepOne`/`Restore`, Guard, teardown that restores first), and `Candidates` (the bridge call `ocudocket_io.recompute:run` with the dataset folder, step list, `context.Plain()` and `Flow.Recompute.Readings()`), the sibling of the new fixture method. READ-ONLY.
- `src/OcuDocket/Test/Product/ReadingsFixture.cls` -- `LoadedContext`, `ContextWith`, `SettingsWith`, `DeleteWhere`, `StepOne`, `Restore`; statuses and values, no asserts.
- `src/OcuDocket/Test/Api/LotsTest.cls:42-53` `ExpectedFigures` -- how a class reads an expected file through `Bridge.Call("ocudocket_io.expected:read", ...)` (folder `PackageFolder() _ "expected/"`, `Config.Dataset()`, `Config.AsOf()`, owners).
- Other checks over the new files (sweep at planning): `ci/static-checks.sh` (CSV under `data/`, CRLF, the British spelling of "license": the capture has none), `ci/dataset.py check` (only subfolders are datasets), `ci/readme.py` (opens only loaded owners' files), `ci/release-check.sh`, `package-files.test.sh`, the install tier (`ipm.sh:447-480` CHECK lines come only from compared owners), `ci/tier2/lots.test.sh`, the web generators and `agreement._dates` (read only `step-1-engine.json`): all unchanged. `ci/instance-changed.sh:32` counts `data/` and `expected/` as instance code. `module.xml:11-12` and `Dockerfile:11-12` ship both folders.
- `THIRD-PARTY-NOTICES.md` -- one `##` section per credit; `web/tools/checks.test.mjs:445-466` bounds the `caniuse-lite`, `Inter`, `Montserrat`, `Lucide` sections by the next `##`, so put the new section right after "## The supplied dataset", before "## caniuse-lite".
- Addendum `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- last row E-134 (`:252`); next is **E-135** (E-137 and E-138 after the Epic 8 merge renumbered Epic 7's rows). `ci/tests/addendum.test.sh` checks unique, in-order ids.

## Tasks & Acceptance

**Execution (in this order):**
1. `data/weather-sample-forecast.json`, `data/weather-sample-current.json`, `data/weather-sample.json`, `data/weather-sample-readings.json` -- NEW: `cp` each from the capture folder. Then `shasum -a 256 data/weather-sample*.json` must print the four change-log values; stop with `blocked` if one differs. Never open them in an editor.
2. `expected/supplied/2026-12-11/humidity.json` -- NEW, from `recording(...)["period"]` over the committed files (run it once to confirm), two-space indent, LF, final newline, exactly:
   ```json
   {
     "figures": {
       "humid-period.start": "2026-12-07T02:00:00Z",
       "humid-period.hours": 12,
       "humid-period.highest": "100",
       "sample.recorded-at": "2026-12-05T18:31:22Z"
     }
   }
   ```
3. `THIRD-PARTY-NOTICES.md` -- add `## National Weather Service weather data` after "## The supplied dataset":
   - License: public domain, a work of the US government; source <https://api.weather.gov/>.
   - Use: the recorded sample `data/weather-sample-forecast.json` (the gridpoint forecast for CTP/109,38) and `data/weather-sample-current.json` (station KCXY's latest observation), as fetched on 2026-12-05 at 18:31:22 UTC, with `data/weather-sample.json` (its source record) and `data/weather-sample-readings.json` (the readings taken from them, humidity rounded to 2 decimals). They are in the repository, the release tree, the image and the package.
   - The live feed asks the same service at run time; what it fetches is stored on the instance and not shipped. The requests name the application, never a person.
4. `python/tests/test_weather_sample.py` -- NEW tier 1 over the committed files (read with `encoding="utf-8", newline=""`; settings from `ci/weather.py` `read_settings(REPO)`; no clock). Header says what it pins. Tests, one per matrix row from "Answers as fetched" to "Rows" (the period is compared with `humidity.json` as read, never with literals; the two answers' sha256 values are the only fixed values), plus:
   - the four figures mapped from `period` (`start`, `hours`, `highest`, `recordedAt`) equal `expected.read(<repo>/expected, "supplied", "2026-12-11", ["humidity"])`'s figures, names and types included;
   - the source record: `license` "public domain", `userAgent` equals `weather.SAMPLE_USER_AGENT`, `line` names the National Weather Service, public domain, gridpoint `CTP/109,38` and the recorded time;
   - `THIRD-PARTY-NOTICES.md` has a section naming "National Weather Service", "public domain" and each of the four `data/` file names.
5. `src/OcuDocket/Test/Product/ReadingsFixture.cls` -- add `Candidates(context As OcuDocket.Core.Context, kind As %String, source As %String, Output found As %DynamicArray) As %Status`: the bridge call of `StormWarningTest.Candidates`, keeping only candidates of the kind and source (every source when empty). Statuses only, no asserts. Rationale: Rule 2, the shared helper instead of a third copy; `StormWarningTest` keeps its own (DW-248; see deferred).
6. `src/OcuDocket/Test/Ops/WeatherSampleSeedTest.cls` -- DW-256, only `TestTheSeedIsNotAmongTheInstallersDeclarations`: replace the `IsOn("1")` assertion with the step list set by the test itself (save `^OcuDocket.Config("steps")`, set `"0 1"`, list `Ordered(1, 7)`, put it back, assert it is back), as its "every step on" half does. Nothing else in the class changes.
7. `src/OcuDocket/Test/Ops/FigureGateTest.cls` -- only `TestThePackageHoldsNoExpectedFileButTheEngineFiles` and its doc comment: assert that the date's `*.json` files are exactly `humidity.json` and `step-1-engine.json` (sorted list), and say that `humidity.json` is the Humidity area's file, which no plug-in or engine owner names, so the gate never reads it. A later file still has to be named here.
8. `src/OcuDocket/Test/Ops/WeatherSampleTest.cls` -- NEW tier 2, STACK ONLY (header says what it pins, that it stores and deletes the sample's rows, and that Story 7.2, which seeds them at install, changes its precondition). Prepare and teardown as `StormWarningTest`: install-ended guard, `ReadingsFixture.StepOne()`; teardown runs `Restore()` first, then deletes `source = 'recorded-sample' AND uid LIKE 'recorded-sample-%'` through `DeleteWhere` and asserts none remain. `Guard`: prepared, no `recorded-sample` row stored, settings 90 12 48. Tests:
   - `TestTheSampleFileIsSeededOnceWithItsSourceAndTime` (DW-256: the real `File` and `Source` by behavior): `##class(OcuDocket.Ops.WeatherSampleSeed).Apply()` is OK; `Count()` equals `Records().%Size()` equals 80; an SQL count of rows with source `recorded-sample` and `dataTime` equal to `humidity.json`'s `sample.recorded-at` is 80; a second `Apply()` creates nothing; delete and assert none remain. Measure `Apply()` and the delete (`$ZHorolog`) and write both in the E-row.
   - `TestTheRecomputeGivesTheOneRecordedStormWarningOfTheExpectedFile` (Integration): seed, then `ReadingsFixture.Candidates(loaded context, "storm-warning", "recorded-sample")` gives exactly one, whose `fields.start`, `fields.hours`, `fields.highest` and `fields.dataTime` equal `humidity.json`'s four figures; with `SettingsWith("shortest-humid-period", hours + 1)` it gives none; delete and assert none remain.
9. Addendum -- row **E-138**, "The recorded weather sample (Story 7.1; AD-3, AD-12, AD-17, AD-20, AD-21; owner U-82 (B))", holding:
   - the four requests, the User-Agent, recordedAt, the forecast `updateTime`, the station, and each file's size and sha256;
   - that every answer was 200 (the tool exits 0 only then);
   - the window and the 80 rows, the runs found, and the period;
   - the planning check that `recording` reproduces the files;
   - the measured seed and delete times on a stack;
   - that the seed stays off until Story 7.2.
   Then run `bash ci/tests/addendum.test.sh`.

**Acceptance Criteria:**
- Given the capture, when the story commits it, then `data/` holds the forecast and the current reading as fetched (sha256 equal to the change log), the source record with its source line and recordedAt, and the seed records, and nothing was fetched again (tier 1 `test_weather_sample`).
- Given the committed sample, when tier 1 runs, then `recording` reproduces every committed file, and `detect` gives exactly one humid period equal to `expected/supplied/2026-12-11/humidity.json`, the one place stating start, hours, highest and recordedAt.
- Integration (consumers `SeedDeclaration.Apply`, Stories 1.11 and 2.9, and `ocudocket_io.recompute:run`, Story 3.1, through Story 7.6's `detect`): given a throwaway stack with step 1 on, when `WeatherSampleSeed.Apply()` loads the real file and the recompute's Python call reads the stored rows, then the table holds the file's 80 rows once, and the call returns the one `recorded-sample` storm warning of `humidity.json` (tier 2 `WeatherSampleTest`).
- Given step 1 on and no storm warning issue KPI yet, when the installer runs, then the seed does not run, no unlisted warning is raised, and the figure gate passes with `humidity.json` present (tier 2 `WeatherSampleSeedTest` order test and `FigureGateTest`; tier 3 `listed-install.test.sh`; install tier `--ipm loaded`).
- Given `THIRD-PARTY-NOTICES.md`, when it is read, then it names the National Weather Service data, public domain, and the four files that ship it.
- DW-248: given this story's diff, when compared with Story 7.6's files, then only `FigureGateTest`'s one test changed (Verification diff).
- DW-256: given the real file in the package, when `WeatherSampleSeed` is made concrete with `Step = "1"` on a stack, then `WeatherSampleSeedTest` starts and its order test's own assertions go red; and the real `File` and `Source` are pinned by `WeatherSampleTest`'s seed test.

### Review Findings

Code review 2026-12-05 (stage code-review, tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, all run). 29 raw findings, 22 entries after grouping: 10 patched, 2 deferred (ledgered), 10 rejected. No high. The four `data/weather-sample*.json` files equal the capture byte for byte (`cmp`) and the change log's sha256; none carries a person's name or contact detail.

- [x] [Review][Patch] The reproduction test compared both answers with themselves and fed the source record's `requests` back into the recording, so a hand edit to a request URL passed all 9 tests (med, fix-risk low: tier 1 only) [python/tests/test_weather_sample.py] -- the test now compares only the two files the recording works (source record, readings); the source-record test pins `station` to the current answer's `stationId` and `requests` to the tool's four (`ci/weather.py` `BASE`, `weather.POINT`, `weather.GRIDPOINT`); the tautological `period["recordedAt"]` assertion is gone.
- [x] [Review][Patch] `WeatherSampleTest` deleted rows it did not store: with the sample already stored (Story 7.2's install), the guard failed and the teardown deleted the 80 rows, so its second test passed on an emptied table (measured on a stack with the committed class) (med, fix-risk low: a flag, stack-verified) [src/OcuDocket/Test/Ops/WeatherSampleTest.cls] -- property `Held`, set by `Guard` when it finds rows; `OnAfterOneTest` and `OnAfterAllTests` then delete nothing. Measured: both tests red on the guard, 80 rows left.
- [x] [Review][Patch] `WeatherSampleTest`'s `fields.source` assertion could not fail: `ReadingsFixture.Candidates` already keeps only that source (low, fix-risk low: deletion) [src/OcuDocket/Test/Ops/WeatherSampleTest.cls] -- removed; the size-1 assertion over the source filter pins it.
- [x] [Review][Patch] The order test's step-1 half proved nothing about step 1 (`size > 0` holds with step 0 alone) and its two `$Data` put-back assertions could not fail (`had` is always 1) (low, fix-risk low: one assertion replaced, two deleted) [src/OcuDocket/Test/Ops/WeatherSampleSeedTest.cls] -- it now asserts that `Ordered(1, 7)` lists `OcuDocket.Ops.HumidityThresholdSetting` (step 1, rank 7) with `"0 1"`; the `$Get` put-back assertions stay (Task 6). Still inside the one method (DW-248 check).
- [x] [Review][Patch] The notice said the live feed asks the service at run time, but it fetches only when a weather source is set (`Config.DefaultWeatherSource` is empty) (low, fix-risk low: wording) [THIRD-PARTY-NOTICES.md] -- now "When a weather source is set, the live feed asks the same service at run time." VETO WINDOW: public text changed.
- [x] [Review][Patch] E-138 said "the 72 hours after recordedAt" while 7 of its forecast hours come before it (low, fix-risk low: wording) [addendum E-138] -- now "every forecast hour up to 72 hours after recordedAt, the 7 hours the answer holds before it included (E-136)".
- [x] [Review][Patch] E-138's seed and delete times came from an uncommitted test version with no command recorded (low, fix-risk low: re-measured) [addendum E-138] -- re-measured on throwaway stack `s71cr` with the session command E-138 now names: seed 0.338 to 0.347 s, delete 0.331 to 0.340 s, 0 left (three runs); the earlier figures are kept as such.
- [x] [Review][Patch] `stated()`'s docstring said the install reads `humidity.json`; its figure gate never opens it (low, fix-risk low: docstring) [python/tests/test_weather_sample.py]
- [x] [Review][Patch] AC4's clause "the figure gate passes with `humidity.json` present" had no `mutation:` line (Rule 19 LOW) -- demonstrated on the stack and written under Verification.
- [x] [Review][Patch] AC6 (DW-248) had no `mutation:` line (Rule 19 LOW) -- demonstrated and written under Verification.
- [x] [Review][Defer] Once Story 7.2 seeds the sample at install, both `WeatherSampleTest` tests fail their guard; the hand-off lived only in this spec's Consumed-by and the class header (med, fix-risk low, in-epic) [src/OcuDocket/Test/Ops/WeatherSampleTest.cls] -- deferred: DW-268 routed to 7-2 (the destructive half is patched above).
- [x] [Review][Defer] `ci/readme.py` refuses a README marker whose owner is not a plug-in or an engine owner, so Story 7.5's README compare with `humidity.json` (Consumed-by) fails as "no plug-in" (med, fix-risk low, in-epic) [ci/readme.py:131-132,178-183] -- deferred: DW-267 routed to 7-5 (`ci/readme.py` is on this story's Never list).

Rejected:
- `low` The notice says both answers were "fetched at 18:31:22" though the observation came a moment after the clock read: owner answer U-82 (B) calls that time the fetch time, the source record's `line` (pinned by the reproduction) says the same, and the gap is under a second.
- `low` The Auto Run Result and Design Note 15 still say `ci/tests/addendum.test.sh` is red: the fix edits the spec under review. Recorded here instead: after the lead's dbb421c the check exits 0, re-run in this review after the E-138 edits (0 FAIL).
- `low` The lead's shortened spine row "Expected answers" (dbb421c) dropped "and works no figure" and who reads an area's file, and reads "each on step's engine file": the lead's write (Rule 20; this story's Never list); AD-4 still puts every quantity in `ocudocket/engine/`. Reported to the lead.
- `low` `FigureGateTest` and `WeatherSampleTest.Stated` fail on a stack whose as-of date is 2026-12-14 (the supplied dataset's Monday date; the earlier triage's "second dataset" reason was wrong): no lane runs tier 2 on another as-of date (`ci/tier.sh` stacks use the default; the install tier's 2026-12-14 stack runs no unit class), and Task 7 fixes the exact file list. Reopen when a lane runs tier 2 on another as-of date.
- `low` The rows test fixes 80, 79, the hours and 89.58 though Task 4 says the sha256 values are the only fixed values: the matrix row "Rows" states these values; the fix edits the spec.
- `low` `WeatherSampleTest.Guard` compares with the literal "90 12 48": Task 8 states those values, the sibling `StormWarningTest.Guard` has the same form, and a changed default fails the guard loudly; a shared guard belongs with DW-265 in Story 7.2.
- `low` The Design Notes value block omits the 4-hour run: the fix edits the spec; the Auto Run Result's "Values for the Contest Planner" includes it and is the block to relay.
- `low` A plug-in with the id `humidity` would make the gate compare `humidity.json`: no such plug-in exists or is planned; the guard would go in `expected.py` or the plug-in scan (Never list, contended).
- `false` `LoadedContext` failing in the recompute test passes an empty context on: `Guard` loads the same context just before and the test quits when it fails.
- `low` `FigureGateTest`'s class doc comment still says "only the step-1-engine files": the DW-248 AC and its Verification limit this story's `FigureGateTest` change to the one method and its doc comment; Story 7.2 adds a gate case to this class (DW-266).

## Spec Change Log

- 2026-12-05 (lead): the recording is DONE. At 2026-12-05T18:31:22Z the first NWS forecast holding exactly one humid period (update 2026-12-05T18:21:05Z, station KCXY) was captured by the lead with Story 7.8's `python3 -I ci/weather.py record --root <capture>` (exit 0) into `~/git/contests/contest-50/OcuDocket/.worktrees/.coordination/epic-7-prompts/weather-capture-1/data/` (outside git): `weather-sample-forecast.json` (sha256 8aa683eea8fb7efb8865ffb8fe2073c0e94e21f67cc2731764c77338486927b7), `weather-sample-current.json` (a86007e64d84aa682b40ddb93fe16b88fb292d2e3ab101607f8e499335969654), `weather-sample.json` (ae4a6c5ecf810ac0d898df6a89845d545b70e5162df5ea2ba677af3966026cc5), `weather-sample-readings.json` (08af7dd9a29e848d2fa081c0dc72a09652b519d4a5347a98550055164ccf3a42). The period: start 2026-12-07T02:00:00Z, 12 hours, highest 100. This story copies those four files into `data/` byte for byte (verify each sha256) and does NOT fetch again; everything else (the expected/ file and its owner name, the tests over the committed files, the seed test over the real file, THIRD-PARTY-NOTICES, the addendum row, the values report) follows. Story 7.8 owns the reader, the tool, the abstract seed and ReadingsFixture: do not re-plan them.

- 2026-12-05 (lead, from Story 7.8's plan): `ci/weather.py` writes no `expected/` file; it returns the period's values. This story writes `expected/supplied/2026-12-11/humidity.json` and settles its owner name against the spine's "Expected answers" conventions row (a plug-in id or `step-<n>-engine`) and AD-2 ("an area or a kind"); a conventions-row amendment, if needed, is the lead's (Rule 20).

- 2026-12-05 (lead, unattended ruling, U-85): no NWS forecast holds a 12-hour humid period today, so the story is split again. Story 7.8 now owns `python/ocudocket_io/weather.py`, `ci/weather.py`, `OcuDocket.Ops.WeatherSampleSeed` (abstract, no step), `ReadingsFixture` (DW-249) and their fixture-based tests. This story keeps the recording (step 4 and its guard), the committed `data/` and `expected/` files, the tests over the committed files, the seed test over the real file, the notices and the values report. Re-plan around that scope when a probe finds exactly one humid period (status reset to draft).

- 2026-12-05 (lead, re-dispatch after owner answer U-82 (B), at=2026-12-05T10:30:21Z#248): the weather source is the US National Weather Service API (api.weather.gov, public domain), not Open-Meteo, for this sample and for Story 7.3's live feed. Conditions: the committed sample carries a source line (National Weather Service, public domain, the gridpoint, the fetch time in UTC) and THIRD-PARTY-NOTICES.md names it; the User-Agent names the application generically (for example `OcuDocket (weather sample)`), never a person's name or contact detail; the recording window is picked from NWS's own hourly relative-humidity forecast so the sample holds exactly one humid period, and the spec records which forecast was used; the Open-Meteo inference (2026-12-06T20:00Z) is dropped; the recording fetch runs from this machine or CI, never the demo host. Also: Story 7.6 (split 2026-12-05) now owns the storm warning module, the rule for a period under way, the settings and readings conversion (Epic 2 retro A-5) and DW-215; this story records the sample, fixes its values in expected/ and seeds it, consuming Story 7.6's module. Re-plan around that scope (status reset to draft).

## Review Triage Log

### 2026-12-05 — Review pass
- verdicts: 21 findings — high 0, medium 0, low 19, false 2, maybe-false 0 (3 patched, 1 deferred, 17 rejected)
- findings:
  - `[low]` `[patch]` Blind: E-138 lists two runs at 90 or more and omits the 4-hour run from 2026-12-05T12:00Z (highest 100, over before recordedAt) — verified in the readings file; E-138 now names it.
  - `[low]` `[reject]` Blind: `TestThePackageHoldsNoExpectedFileButTheEngineFiles` name no longer says what it asserts — the name was already loose ("Files"), Task 7 and the DW-248 diff check name this method, and a rename touches other documents for a cosmetic gain.
  - `[low]` `[reject]` Blind: `WeatherSampleTest` cleanup deletes `recorded-sample-*` rows it did not store after a refused guard — reachable only once Story 7.2 seeds the sample at install, and the class header and spec say Story 7.2 turns the precondition around; the guard fails first today because no such row exists.
  - `[low]` `[reject]` Blind: the order-test rewrite hides the error text, skips `StepOne`/`Restore` and drops the `IsOn("1")` assertion — Task 6 prescribes setting the step list in the test as its sibling half does; the `IsOn` dependence on another test's `StepOne` was the DW-256 defect.
  - `[low]` `[reject]` Blind: `ReadingsFixture.Candidates` repeats the argument assembly of `Flow.Recompute.Apply` — Rule 2 reason recorded in Design Notes (a forced copy, with `StormWarningTest`'s own copy deferred); `Flow/**` is not editable here.
  - `[low]` `[reject]` Blind: the expected file is located two ways (Config.Dataset in the class, a fixed folder in Python) — the tests run on the default as-of date, as `FigureGateTest` already does (decision 3).
  - `[low]` `[reject]` Blind: nothing checks that the files reach the release tree and image — `package-files.test.sh`, `ci/release-check.sh` and the install tier ran green with the files; a stale sentence is not a user-facing defect.
  - `[low]` `[reject]` Blind: the notice does not say the answers are unmodified, the readings derived, or the User-Agent contact-free — the notice already says the readings are derived (humidity rounded) and that requests name the application, never a person; the sha256 pin lives in the test.
  - `[low]` `[reject]` Edge: `FigureGateTest` and `WeatherSampleTest.Stated` fail on an install whose as-of date is not 2026-12-11 — the second dataset is not in Epic 7 and the tests are run on the default date (AD-21; decision 3).
  - `[low]` `[reject]` Edge: `Stated` returns `{}` only when found, but a first object lacking `figures` raises `<INVALID OREF>` — theoretical: `expected.read` rejects a file without `figures`.
  - `[low]` `[reject]` Edge: `ReadingsFixture.Candidates` raises `<INVALID OREF>` if the call returns no `candidates` — the call's shape is fixed by `recompute.run` and pinned by `StormWarningTest`; theoretical.
  - `[low]` `[reject]` Edge: a failed SQL count in the seed test reads as an empty n — the assertion then fails with the expected 80 against an empty value; the failure is loud.
  - `[low]` `[reject]` Edge: the removed `IsOn("1")` assertion — same as the Blind row on the order test.
  - `[low]` `[reject]` Edge: the notice says both answers were "fetched at 18:31:22" while the observation was fetched a moment later — the wording is the spec's Task 3 and the lead's source line (recordedAt is the one clock read of the recording).
  - `[low]` `[patch]` Gap: the order test's put-back assertion reads back what the line before wrote — the test now records `$Data` and the value, restores with `Set` or `Kill` accordingly, and asserts both (stack run green).
  - `[low]` `[defer]` Gap: until Story 7.2 lists `storm-warning` as a plug-in, only the file-list assertion pins owner `humidity` — a deferred item for Story 7.2 is in the frontmatter.
  - `[low]` `[patch]` Gap: the `Source` half of DW-256 had no mutation line — applied on the stack, both `WeatherSampleTest` tests went red, put back and green; line added.
  - `[low]` `[reject]` Gap: `test_readings_fixture_use.py` does not list `WeatherSampleTest` or `Candidates` — a source-text pin in Story 7.8's file set (DW-248/Never list), with little protective value.
  - `[low]` `[reject]` Gap: the `kind` and `source` filters of `Candidates` have no direct test — this data yields one kind and source; the class is a test helper with one caller.
  - `[false]` `[reject]` Intent audit: `humidity.json` is read only by tests, a gap under reading R3 — the spec's Boundaries fix owner `humidity` and that the gate never opens the file; the task checks and README (Story 7.5) consume it.
  - `[false]` `[reject]` Intent audit: values are not pinned as literals — AD-21: `humidity.json` is the one statement and tests must not restate it.

## Design Notes

**Governing ADs:**
- AD-2: one area's file under `expected/` by path; owner `humidity`.
- AD-3: the sample's "now" is its recorded time.
- AD-12, AD-17: the seed file ships in the package and is loaded only when missing (switched on by Story 7.2).
- AD-20: readings carry source and time; live readings never replace the sample.
- AD-21: `humidity.json` is the one statement of the values.
- AD-22: tiers (1 over committed files, 2 on a throwaway stack, 3 and the install tier once).
- AD-27: subject and uid come from Story 7.6's module.
- Conventions rows "Expected answers" (spine L553) and "Third-party licenses" (L563, already amended for U-82).

**For the lead to write (Rule 20):**
- **"Expected answers" row.** It says "An owner is a plug-in's id, or `step-<n>-engine`", while AD-2 says "an area or a kind". The storm warning's id cannot be the owner: `compare_steps` would list `storm-warning`, find no `figures` function in Story 7.6's module, and stop every step 1 install. So the owner is the Humidity area. Proposed amendment: "...or an area's name for figures no plug-in or engine works from the dataset's tables (Story 7.1: `humidity`, the recorded sample's humid period). The install's comparison does not read an area's file; the tests, the task checks and the README check do." Then memlog and `lint_spine.py`.
- **`## Deferred` row "The recorded sample's values".** Mark it `[DECIDED 2026-12-05, Story 7.1]`: start 2026-12-07T02:00:00Z, 12 hours, highest 100%, recorded 2026-12-05T18:31:22Z, stated in `expected/supplied/2026-12-11/humidity.json` (E-138).

**Decided in-stage:**
1. **Intent re-derived, not kept verbatim.** The lead's change log moves the recording, reader, tool and seed out of this story (U-85; capture done) and says the build re-derives the spec. The old block planned the fetch, the reader and 7.6's work (DW-248), so it could not be kept.
2. **Four figures.** Start, hours, highest and recorded time, as PRD open question 16 and the AC name them. No count figure: "exactly one" is pinned by the tests, not stated as a value.
3. **One date.** `humidity.json` only under `2026-12-11`. The weather values do not depend on the as-of date, and the task checks compare only on the default date (AD-21), so a `2026-12-14` copy would state them twice.
4. **`FigureGateTest` changed (DW-248 reading).** DW-248 forbids re-planning Story 7.6's delivered work as new. It does not forbid a change this story's own file makes necessary. The lead's prompt asks for an update to every figure check the new files trip, and this is the only one (sweep in Code Map). The change names `humidity.json` in the test's file list; nothing of 7.6's rename is redone. If the lead holds DW-248 literally, the only other route is an escalation, because the AC fixes the file's folder.
5. **DW-256.** The order mutation is red today only because the class cannot start without the file. With the real file committed, a concrete seed with step 1 seeds 80 rows at `StepOne`, so the class starts and the order test's own assertions go red (Verification mutation). The test's `IsOn("1")` depended on another test's `StepOne`, so the test now sets the step list itself (Task 6). The real `File` and `Source` are pinned by calling the real class's `Apply()` over the real file (Task 8). `test_weather_tool`'s source-text pin stays (Story 7.8's file).
6. **New tier 2 class, not more tests in `WeatherSampleSeedTest`.** That class probes the seed through a `zz-` class and file. The real file needs other preconditions (no `recorded-sample` row) and other teardown (the sample's uids), and Story 7.2 will turn it around with the seed.
7. **`Apply()` on the abstract class.** A class method of an abstract class can be called (inference: ObjectScript stops only `%New`). If the compiler or the call refuses, use a `ClassFixture` probe that extends the seed with only `Parameter Step = "";` (the real `File` and `Source`), as `WeatherSampleSeedTest` does, and record the choice.
8. **No recompute command.** The tier 2 class makes the bridge call only, with the reconciler paused. So no `OcuHumidPeriod` record is written for the recorded period, and no unlisted warning is left on the stack. The stack's weather source is empty (`Config.DefaultWeatherSource`), so no live row appears either.
9. **Attribution text (veto window).** The notices section and the source record's `line` (already written by Story 7.8's tool) are the owner's U-82 conditions. The lead lists them for the veto window.
10. **No clock in the seed test.** Task 8 asked for `Apply()` and the delete to be timed with `$ZHorolog`; `ci/clock.py` (AD-3 (a)) refuses a clock read outside `OcuDocket.Core.Clock`, whose `Now` has a resolution of 1 s. The times were measured once with a timer in an earlier version of the test (three runs on a stack: seed 0.385 to 0.412 s, delete 0.360 to 0.391 s, E-138), and the test keeps no timer.
11. **`ReadingsFixture.Candidates`** answers the candidates as an `Output` array and a status; `WeatherSampleTest.Candidates` asserts the status around it. The order of its arguments is the spec's.
12. **`WeatherSampleTest` deletes only after a test.** Not before one: a delete before each test would remove the rows a stored sample leaves (Story 7.2's seed, or a concrete seed) before `Guard` could see them, so the guard could never fire.
13. **`WeatherSampleSeedTest` order test** sets the step list `0 1` itself, reads the list and the two `Listed` answers inside one `Try`, and puts the list back before it asserts.
14. **Tier 1 reads the readings file with every number a Decimal** (`parse_float` and `parse_int`), as `weather.text_rows` takes them, so the rows go to `detect` as the recompute passes them.
15. **The addendum check (`ci/tests/addendum.test.sh`) is red before this story's row:** the spine's Conventions row "Expected answers" holds 742 characters, over the check's 500. It is the lead's write (Rule 20), and the check names no E-row of this story.

**Values to report to the Contest Planner (PRD open question 16; the lead relays them):**
- **Humid period:** starts 2026-12-07 at 02:00 UTC (Sunday, December 6, 9:00 PM Eastern), lasts 12 hours, highest forecast humidity 100%.
- **Recorded at** 2026-12-05T18:31:22Z.
- **Forecast used:** NWS gridpoint CTP/109,38 (`https://api.weather.gov/gridpoints/CTP/109,38`), `updateTime` 2026-12-05T18:21:05+00:00.
- **Current reading:** station KCXY, 89.58% at 2026-12-05T17:56:00Z.
- **Rule:** a humid period is a run of consecutive forecast hours at 90% relative humidity or more, lasting at least 12 hours, starting within 48 hours of the forecast's time. A period already under way counts its past hours and keeps its whole start and length (E-135).
- **Other runs:** the sample also holds a 7-hour run from 2026-12-06T07:00Z (highest 93%), too short to count.

**Integration ACs and linkage:**
- Consumes:
  - Story 7.8: `weather.recording`, `seed_records`, `readings`, `text_rows`; `ci/weather.py read_settings`; `WeatherSampleSeed`; `ReadingsFixture`.
  - Story 7.6: `storm_warning.detect`.
  - Stories 1.11 and 2.9: `SeedDeclaration.Apply`.
  - Story 3.1: `ocudocket_io.recompute:run`.
  - Story 1.14: `expected.read`.
- Consumed-by:
  - Story 7.2: switches the seed on; the recorded candidate becomes the product's issue; `humidity.json` holds the warning's values. It turns `WeatherSampleSeedTest`'s order test and `WeatherSampleTest`'s "no `recorded-sample` row" precondition around.
  - Story 7.3: the recorded sample is the live feed's fallback.
  - Story 7.4: the recorded current reading and its time on the tile.
  - Story 7.5: task check 3 and the README compare with `humidity.json`; the source line of `data/weather-sample.json`.
- The Integration AC is tier 2 `WeatherSampleTest`'s recompute test.

**Extend, don't copy (Rule 2):**
- `ReadingsFixture.Candidates` takes the body of `StormWarningTest.Candidates` (its sibling). `StormWarningTest` keeps its copy because DW-248 keeps 7.6's files out of this story. Recorded in `deferred:` for the lead to route to Story 7.2, which edits the storm tests for DW-260 and DW-261.
- `WeatherSampleTest` follows `StormWarningTest`'s prepare, guard and teardown through `ReadingsFixture`.
- The tier 1 test reuses `ci/weather.py read_settings` and Story 7.8's `weather` functions; it parses nothing itself.

**Ledger:**
- DW-248 is addressed: the Never list, decision 4, the DW-248 AC and the Verification diff.
- DW-256 is addressed: Tasks 6 and 8, decision 5, the DW-256 AC and its mutation.

**Footprint extensions (none contended):**
- `expected/supplied/2026-12-11/humidity.json`
- `python/tests/test_weather_sample.py`
- `src/OcuDocket/Test/Ops/WeatherSampleTest.cls`, `src/OcuDocket/Test/Ops/WeatherSampleSeedTest.cls`, `src/OcuDocket/Test/Ops/FigureGateTest.cls`, `src/OcuDocket/Test/Product/ReadingsFixture.cls`
- `THIRD-PARTY-NOTICES.md`
- the addendum
- (`data/weather-sample*.json` is in Epic 7's footprint.)

**Rule 3:** exempt. Data files, an expected file and tests; no user-facing surface changes until Stories 7.2, 7.4 and 7.5.

## Verification

Export `TMPDIR` = the session scratchpad. Make folders only with `mktemp -d "$TMPDIR/ocd-e7-71.XXXXXX"` and never remove them (Rule 22). No test runs on slot A, which is for compiling only. Stateful tests run on a throwaway `ci/stack.sh` stack this stage starts and takes down, one class per call, `timeout: 600000`. `ci/stack.sh up` and `ci/tier.sh` without `--from` assemble the working tree, uncommitted files included. A command over 180 s is moved to the background by the harness: wait for its notification, never start a second copy.

**Commands:**
- (loop) `shasum -a 256 data/weather-sample-forecast.json data/weather-sample-current.json data/weather-sample.json data/weather-sample-readings.json` -- expected: the four values of the Spec Change Log.
- (loop) `cd python && python3.12 -I -B -m unittest discover -s tests -t . -p 'test_weather*.py'` -- expected: OK, `test_weather_sample` included.
- (loop) `bash ci/tests/python-unit.test.sh` -- expected: PASS.
- (loop) `bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `bash ci/tests/addendum.test.sh` -- expected: exit 0.
- (loop) Slot A, compile only: `iris_server_info` (`server: "ocudocket-slot-a"`, IRIS 2026.1), then `iris_doc_load` and `iris_doc_compile` (`server: "ocudocket-slot-a"`, `namespace: "SC"`) of `ReadingsFixture`, `WeatherSampleTest`, `WeatherSampleSeedTest`, `FigureGateTest` -- expected: clean.
- (loop) `bash ci/stack.sh up --name s71 > "$TMPDIR/s71.log" 2>&1; echo rc=$?` -- expected: rc=0, `attempt=1`. Then one `bash ci/stack.sh session --name s71 SC` per class, lines on stdin: `Set ^UnitTestRoot="/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`. Order: `Ops.WeatherSampleTest`, `Ops.WeatherSampleSeedTest`, `Ops.FigureGateTest`, `Rules.StormWarningTest`, `Ops.StepOneDeclarationsTest` -- expected: each green, method count equal to its `Test` methods.
- (loop) The same five in reverse order, one per call; then `bash ci/stack.sh down --name s71` -- expected: all green; `bash ci/stack.sh ls` lists no `s71`.
- (once) `bash ci/tier.sh 2 > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: PASS, `attempt=1`; methods = the previous total (Story 7.3's run) + 2 (`WeatherSampleTest`).
- (once) `bash ci/tier.sh 3 > "$TMPDIR/tier3.log" 2>&1; echo rc=$?` -- expected: PASS; `listed-install.test.sh` (an install with step 1 on) has no FAIL.
- (once) `D=$(mktemp -d "$TMPDIR/ocd-e7-71.XXXXXX")/e7tree; bash ci/release-tree.sh "$D"`, then copy each path `git status --short` lists as new or changed outside `_bmad-output/` over `$D` (the tree archives HEAD), then `bash ci/install-tier.sh --tree "$D" --ipm loaded --down > "$TMPDIR/ipm-loaded.log" 2>&1; echo rc=$?` -- expected: rc=0, the same `CHECK` lines as before and none for `humidity`.
- (once) One per call: `bash ci/tests/static-checks.test.sh`, `bash ci/tests/release-check.test.sh`, `bash ci/tests/package-files.test.sh`, `bash ci/tests/dataset.test.sh`, `bash ci/tests/readme.test.sh` -- expected: each exits 0.
- (once) `git diff --stat -- python/ocudocket python/tests/test_storm_warning.py python/tests/test_plugins.py src/OcuDocket/Test/Rules src/OcuDocket/Ops src/OcuDocket/Flow python/ocudocket_io ci/weather.py ci/readme.py python/tests/test_weather.py python/tests/test_weather_tool.py contract README.md` -- expected: empty (DW-248, Story 7.8's code). `git diff -U0 -- src/OcuDocket/Test/Ops/FigureGateTest.cls src/OcuDocket/Test/Ops/WeatherSampleSeedTest.cls | grep '^@@'` -- expected: hunks inside the one test method each (and its doc comment for `FigureGateTest`).
- (once) `grep -rn "api.weather.gov" .github ci/tests ci/tier2 ci/tier3 ci/tier.sh ci/install-tier ci/install-tier.sh src/OcuDocket/Test python/ocudocket` -- expected: no output.

**Shared surfaces:**
- The `expected/supplied/2026-12-11/` file list (`FigureGateTest`, updated; every other reader opens named owners only).
- The top-level files of `data/` (the package and image copies; `ci/dataset.py` reads only subfolders).
- The readings table on a step 1 stack (`StormWarningTest.OtherRows("weather-source")` and its `recorded-sample` tolerance, `WeatherSampleSeedTest.Total("recorded-sample")`, `WeatherTest`'s own prefix): the new class stores and removes the sample's 80 rows.
- The declarations the installer runs with step 1 on: unchanged, because the seed stays abstract.
- `ReadingsFixture`'s methods (`test_readings_fixture_use.py` pins its users).
- The addendum's E-row sequence.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; apply, see red, restore with `git checkout -- <file>` or a scratchpad copy, `git status --short` unchanged; class mutants on the stack only; record each as `mutation: ... -> red: ...`):**
- One changed byte in `data/weather-sample-forecast.json` (a scratchpad copy of the tree) -> red: `test_weather_sample` sha256 and reproduction.
  mutation: one digit of `updateTime` in `data/weather-sample-forecast.json` changed -> red: `test_the_two_answers_are_the_bytes_the_service_gave`, `test_the_reader_reproduces_the_four_files` (applied in place with a backup copy in the scratchpad, restored with `cp`; `shasum` equal again).
- `humid-period.hours` 13 in `humidity.json` -> red: `test_weather_sample` expected-equals-period, and `WeatherSampleTest` recompute test.
  mutation: `humid-period.hours` 13 -> red: `test_the_period_is_the_one_humidity_json_states` (tier 1) and `TestTheRecomputeGivesTheOneRecordedStormWarningOfTheExpectedFile` (its length assertion; stack copy of the file, put back).
- A forecast row dropped from `weather-sample-readings.json` -> red: `test_weather_sample` reproduction and rows.
  mutation: one forecast line deleted from `data/weather-sample-readings.json` -> red: `test_the_reader_reproduces_the_four_files`, `test_the_readings_are_the_current_reading_and_the_forecast_hours`.
- The NWS section removed from `THIRD-PARTY-NOTICES.md` -> red: `test_weather_sample` notices test.
  mutation: the section removed -> red: `test_the_notices_credit_the_data_and_name_its_files`.
- `WeatherSampleSeed` concrete with `Step = "1"` (stack) -> red: `WeatherSampleSeedTest` order test's own assertions (the class starts), and `WeatherSampleTest`'s guard.
  mutation: `Abstract` removed and `Parameter Step = "1"` added on the stack (class definition edited, compiled) -> red: `WeatherSampleSeedTest.TestTheSeedIsNotAmongTheInstallersDeclarations` (the class starts and its other four tests pass), and `WeatherSampleTest`'s guard ("no recorded-sample row is stored", first test; the second test passes because the first test's teardown deleted the rows).
- `WeatherSampleSeed.Source` changed (stack) -> red: `WeatherSampleTest` seed test and recompute test.
  mutation: `Parameter Source = "zz-sample"` on the stack (parameter default edited through `%Dictionary.ParameterDefinition`, class compiled, put back and re-run green) -> red: both `WeatherSampleTest` tests (Apply answers "OcuHumidityReading holds 0 records after the seed, and weather-sample-readings.json holds 80", so Count and the second Apply assertions fail too).
- `WeatherSampleSeed.File` naming a missing file (stack) -> red: `WeatherSampleTest` seed test.
  mutation: `Parameter File = "zz-missing.json"` on the stack -> red: both `WeatherSampleTest` tests ("the real seed file is read as a JSON array of records"; the recompute test's seed status).
- `humidity.json` renamed to `storm-warning.json` in the stack's package folder -> red: `FigureGateTest` with step 1 on (the gate compares a plug-in owner's file and stops), which pins why the owner is `humidity`.
  mutation: the file renamed on the stack -> red: only `TestThePackageHoldsNoExpectedFileButTheEngineFiles` (the file list). `TestWithStep1On...` stayed green: `storm-warning` is not a listed plug-in until Story 7.2 lists it with its issue KPI, so the gate does not open that file yet. The prediction of this line holds only from Story 7.2 on.

**QA re-run (QA stage; each mutation applied, seen red, restored with `cp` or reversed on the stack; `shasum` of every touched file equal again, `git status --short` empty; stack `s71qa` started and taken down by this stage). No test file was added: every AC already had a pinning test.**
- AC "data as fetched" (`test_weather_sample`): mutation: `updateTime` seconds 05 -> 06 in `data/weather-sample-forecast.json` -> red: `test_the_two_answers_are_the_bytes_the_service_gave`, `test_the_reader_reproduces_the_four_files`.
- AC "recording reproduced, one period equal to humidity.json" (tier 1): mutation: `humid-period.hours` 12 -> 13 -> red: `test_the_period_is_the_one_humidity_json_states`; mutation: `humid-period.hours` as the string "12" -> red: the same test (type check) and `test_one_hour_longer_than_the_period_gives_no_period`; mutation: `humid-period.highest` "100" -> "99" -> red: the same test; mutation: `humid-period.hours` 11 -> red: `test_one_hour_longer_than_the_period_gives_no_period` and the equality test.
- Rows (tier 1): mutation: one line deleted from `data/weather-sample-readings.json` -> red: `test_the_reader_reproduces_the_four_files`, `test_the_readings_are_the_current_reading_and_the_forecast_hours`.
- Source record: mutation: `userAgent` changed, and separately `license` changed, in `data/weather-sample.json` -> red: `test_the_source_record_names_its_source` and `test_the_reader_reproduces_the_four_files` (each).
- AC notices: mutation: section heading renamed, and separately the `data/weather-sample-current.json` name changed in the section -> red: `test_the_notices_credit_the_data_and_name_its_files` (each).
- AC integration (tier 2 `WeatherSampleTest`, stack): mutation: `humid-period.hours` 13 in the stack's `humidity.json` -> red: `TestTheRecomputeGivesTheOneRecordedStormWarningOfTheExpectedFile` ("its length is the one humidity.json states"); put back, class green (2 methods).
- AC step 1 install / DW-256 (stack): mutation: `WeatherSampleSeed` made concrete with `Step = "1"` (dictionary edit, compiled, reversed afterward) -> red: `WeatherSampleSeedTest.TestTheSeedIsNotAmongTheInstallersDeclarations` (its own assertions: no step, abstract, not listed, no row), the other four methods passed; `WeatherSampleTest` guard red ("no recorded-sample row is stored") in the recompute test. Reversed: both classes green.
- AC figure gate with `humidity.json` present (stack): mutation: a second file `storm-warning.json` beside `humidity.json` -> red: `FigureGateTest.TestThePackageHoldsNoExpectedFileButTheEngineFiles` (file list); removed, green.
- DW-248: `git diff --stat 4199e13 -- <Story 7.6 and 7.8 paths>` empty; `grep api.weather.gov` over CI and tests: no output.
- mutations_demonstrated=11 (8 tier 1, 3 on the stack; all seven ACs covered).

**Code review re-run (2026-12-05; throwaway stack `s71cr` started and taken down by this stage; slot A used for compiling only; each mutation restored with `cp`, a class reload or `git checkout --`, `git status --short` showing only the review's patches):**
- AC1/AC2 source record: mutation: `/gridpoints/CTP/109,38/stations` -> `/stationz` in `data/weather-sample.json` (scratchpad copy put back with `cp`, sha256 `ae4a6c5e...` again) -> red: `test_the_source_record_names_its_source` (the requests are no longer fed back into their own check).
- AC4 "the figure gate passes with `humidity.json` present": mutation: `ocudocket_io.expected.owners` also returns `humidity` (the stack's `mgr/python` copy, put back equal to the package copy) -> red: `OcuDocket.Ops.Figures.CompareFigures()` with step 1 on, the comparison that `listed-install.test.sh` and the install tier pass through, stops with "The first figure that differs is humidity/humid-period.start"; put back, `OK`.
- AC4 "the seed does not run, no unlisted warning": the QA mutation above (seed concrete with `Step = "1"` -> red on "no recorded-sample row is stored") is its pin: no stored sample row, no storm warning from the sample.
- DW-256 step-1 half: mutation: the order test's `"0 1"` -> `"0"` (stack, class loaded) -> red: `TestTheSeedIsNotAmongTheInstallersDeclarations` ("list a step 1 declaration (HumidityThresholdSetting)"), the other four methods passed; the original reloaded, green.
- AC6 (DW-248): mutation: a blank line appended to `python/tests/test_plugins.py` -> red: the Verification `git diff --stat` command printed `python/tests/test_plugins.py | 1 +`; `git checkout --` put it back, the command empty again.
- Teardown (no AC): with the 80 sample rows stored before the class, the patched `WeatherSampleTest` went red on both guards and left 80 rows; the committed class deleted them and its second test passed.
- Runs on `s71cr`, both orders, one class per call: `WeatherSampleTest` (2), `WeatherSampleSeedTest` (5), `FigureGateTest` (3), `StormWarningTest` (3), `StepOneDeclarationsTest` (9), all green; tier 1 `test_weather_sample` 9 OK, `ci/tests/python-unit.test.sh` PASS (492), `ci/static-checks.sh` rc 0 and `ci/tests/addendum.test.sh` rc 0 after the patches; the `static-checks`, `release-check`, `package-files` and `readme` test scripts rc 0 on the tree before them.

**Manual checks:**
- The Auto Run Result names the forecast used and the values for the Contest Planner (Design Notes), and the measured seed and delete times.

## Auto Run Result

Status: done
Blocking condition: none

**Change.** The four captured NWS files are in `data/` (sha256 equal to the change log), `expected/supplied/2026-12-11/humidity.json` states the one humid period (owner `humidity`), tier 1 `test_weather_sample` and tier 2 `WeatherSampleTest` pin both, `THIRD-PARTY-NOTICES.md` credits the data, and addendum row E-138 records the recording. The seed stays abstract with no step.

**Files.** `data/weather-sample-forecast.json`, `-current.json`, `weather-sample.json`, `weather-sample-readings.json` (new, byte copies); `expected/supplied/2026-12-11/humidity.json` (new); `python/tests/test_weather_sample.py` (new, 9 tests); `src/OcuDocket/Test/Ops/WeatherSampleTest.cls` (new, 2 tests); `src/OcuDocket/Test/Product/ReadingsFixture.cls` (`Candidates`); `src/OcuDocket/Test/Ops/WeatherSampleSeedTest.cls` (order test only, DW-256); `src/OcuDocket/Test/Ops/FigureGateTest.cls` (file-list test only, DW-248 reading in decision 4); `THIRD-PARTY-NOTICES.md`; the addendum (E-138).

**Footprint extensions (none contended).** `expected/supplied/2026-12-11/humidity.json`; `python/tests/test_weather_sample.py`; `src/OcuDocket/Test/Ops/WeatherSampleTest.cls`, `WeatherSampleSeedTest.cls`, `FigureGateTest.cls`; `src/OcuDocket/Test/Product/ReadingsFixture.cls`; `THIRD-PARTY-NOTICES.md`; the addendum. No `Flow/**`, spine or contended path was touched.

**Review.** 21 findings, none high or medium: 3 patched (E-138 names the 4-hour run; the order test's put-back assertion is no longer a tautology; the `Source` mutation line, observed red and put back), 1 deferred (owner `humidity` is pinned by the file list only until Story 7.2 lists `storm-warning`), 17 rejected with reasons in the triage log. Follow-up review not recommended.

**Verification (all on this tree).** shasum of the four files: equal. `test_weather*.py`: 118 tests OK. `ci/tests/python-unit.test.sh`: PASS (492). `ci/static-checks.sh`: rc 0. Slot A compile of the four test classes: clean. Stack `s71`: `WeatherSampleTest`, `WeatherSampleSeedTest` (5 methods, re-run after the patch), `FigureGateTest`, `StormWarningTest`, `StepOneDeclarationsTest` green in both orders; stack down. `ci/tier.sh 2`: PASS, 53 classes, 461 methods, 5 scripts, no attempt=2. `ci/tier.sh 3`: PASS, 4 classes, 30 methods, 1 script, no FAIL. Install tier `--ipm loaded --down`: all checks passed, no figure CHECK for `humidity`. `static-checks`, `release-check`, `package-files`, `dataset` and `readme` test scripts: each rc 0. DW-248 diff: empty over Story 7.6's and 7.8's files; the `FigureGateTest` and `WeatherSampleSeedTest` hunks sit in their one method each. `grep api.weather.gov` over CI and tests: no output. All seven spec mutations plus the `Source` one observed red.

**Not green: `bash ci/tests/addendum.test.sh` exits 1 for a reason outside this story.** All four FAIL lines name the spine's Conventions row "Expected answers" (742 characters of text, over the check's 500). The lead wrote that row in commit 4f45b07 (the area-owner amendment, Rule 20); this story did not edit the spine. E-138's own checks (unique, in-order ids) pass. The lead must shorten the row to 500 characters or raise the cap; no story can fix it.

**Residual risks.** The `FigureGateTest` rename mutation is red only in the file-list test until Story 7.2 (deferred). `WeatherSampleTest`'s precondition (no `recorded-sample` row) flips with Story 7.2's seed. `ci/clock.py` forbids a timer in `src`, so the E-138 seed (0.385 to 0.412 s) and delete (0.360 to 0.391 s) times come from an earlier version of the test, as E-138 says.

**Values for the Contest Planner.** Humid period starts 2026-12-07T02:00:00Z (Sunday, December 6, 9:00 PM Eastern), lasts 12 hours, highest forecast humidity 100%; recorded 2026-12-05T18:31:22Z; forecast NWS gridpoint CTP/109,38, `updateTime` 2026-12-05T18:21:05+00:00; current reading KCXY 89.58% at 2026-12-05T17:56:00Z. Rule: a run of consecutive forecast hours at 90% or more, at least 12 hours, starting within 48 hours of the forecast's time; a period under way counts its past hours (E-135). Other runs: 7 hours from 2026-12-06T07:00Z (highest 93), and 4 hours from 2026-12-05T12:00Z (highest 100, over before recordedAt); neither counts. Attribution text (notices section and the source record's line) is for the veto window.
