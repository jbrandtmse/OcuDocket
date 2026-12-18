---
title: "Story 7.8: The weather service reader, the recording tool and the sample's seed declaration"
type: 'feature'
created: '2026-12-05'
status: 'done'
baseline_revision: '8779268be3c51bf94fcc2d4af1008a47be0186ee'
baseline_commit: '8779268be3c51bf94fcc2d4af1008a47be0186ee'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred:
  - summary: >-
      The seed-off order test and the seed-class name pin are weak until the real sample file exists: the order mutation went red because the class could not start, and the File/Source pin is source text only.
    evidence: |-
      With a concrete WeatherSampleSeed and Step 1 the step 1 install stops on the missing seed file, so the order test's own assertions never ran; SeedClassTest matches class text, and WeatherSampleSeedTest overrides Source and File in its probe. Story 7.1 commits the real file and adds the seed test over it; Story 7.2 turns the order test around.
    location: >-
      src/OcuDocket/Test/Ops/WeatherSampleSeedTest.cls, python/tests/test_weather_tool.py
    severity: low
  - summary: >-
      A partly written own-source seed plus a live reading may make SeedDeclaration.Inspect (unfiltered by source) stop a repeat install.
    evidence: |-
      Inspect reads every row's uid with no source filter; Count() is filtered. Needs a crashed Apply that left some of the file's rows to settle; SeedDeclaration.cls is not this story's to edit.
    location: >-
      src/OcuDocket/Ops/SeedDeclaration.cls:63
    severity: low (unverified)
---

<intent-contract>

## Intent

**Problem:** Task 3's recorded sample cannot be recorded until a National Weather Service (NWS) forecast holds exactly one humid period (U-85, deadline 2026-12-09T12:00Z), and nothing yet reads the NWS answers, records them, or seeds them. Story 7.1's last plan designed these parts; this story builds them on fixture answers so the recording can run the moment the weather allows, and Story 7.3 reads the service the same way.

**Approach:** Add one reader `python/ocudocket_io/weather.py` (gridpoint forecast and station observation to hourly humidity, the current reading and stored reading rows, plus the "exactly one period" recording decision through Story 7.6's `storm_warning.detect`), a host recording tool `ci/weather.py` (`probe`, `record`), and the seed declaration `OcuDocket.Ops.WeatherSampleSeed`, abstract with no step. Unify the copied test helpers into `ReadingsFixture` (DW-249). Every test runs on fixture answers built in the test; nothing calls the real service.

## Boundaries & Constraints

**Always:**
- **Source (owner U-82 (B)).** NWS only (api.weather.gov, public domain). Every request the tool sends carries `User-Agent: OcuDocket (weather sample)` (`weather.SAMPLE_USER_AGENT`) and `Accept: application/geo+json`: never a person's name, email or contact detail. No automated test or CI job calls the real service: the tool's tests point `--base` at a loopback stand-in.
- **Pure core (AD-1, AD-3).** `weather.py` is standard library plus `ocudocket.*`, reads no clock, file, network or environment value; times come in as arguments. The tool's one clock read (recordedAt, the UTC second just before the gridpoint request) stays in `ci/`.
- **Rows.** Instants are 20-character `YYYY-MM-DDTHH:MM:SSZ` UTC text; humidity is a Decimal rounded half up to 2 decimals (as the product's Numeric scale 2 stores it). Every row's `dataTime` is the `data_time` given. Hours before `data_time` are kept (DW-247, for Story 7.3: a run under way is seen from its first held hour).
- **Exactly one.** `recording` and `record` decide with `storm_warning.detect` under the settings read from the three `src/OcuDocket/Ops/*Setting.cls` `Default` parameters (90, 12, 48; never restated in Python), "now" = recordedAt. The seed rows must give exactly one candidate, and the same one as every hour of the answer.
- **Seed off.** `WeatherSampleSeed` is `[ Abstract ]` with no `Step`, so no install runs it before Story 7.2's issue KPI exists; its `Count()` counts only rows of its `Source` (`recorded-sample`).
- **The tool** never runs on the demo host: it refuses before any request when `OCUDOCKET_DEMO` is `1` in the environment or in `<root>/.env`.

**Never:**
- Run `ci/weather.py record` against the real service, or add or edit any repository file under `data/` or `expected/` (tests write only into temporary folders and, at run time, the throwaway stack's package folder), `THIRD-PARTY-NOTICES.md` or the addendum's recording row: Story 7.1's (the real recording, the committed sample, the tests over committed files, the seed test over the real file, the notices, the values report).
- Edit Story 7.6's files (`python/ocudocket/**`, `python/tests/test_storm_warning.py`, `python/tests/test_plugins.py`), `src/OcuDocket/Flow/**` (not granted), `src/OcuDocket/Ops/SeedDeclaration.cls`, `Installer.cls`, `AfterInstall.cls`, `contract/**`, `ci/seams.txt`, `README.md`, the spine.
- Edit `RecomputeTest.cls` lines 1-120 (header and XData blocks; Epic 9's unmerged 898fb8a changes them).
- Ship, fetch or name Open-Meteo. Add a live fetch, production item, issue KPI or `Humidity` area (Stories 7.2, 7.3).

## I/O & Edge-Case Matrix

Tier 1 unless marked. "fc" and "obs" are fixture answers built in the test, shaped as measured at planning (Design Notes).

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Interval hours | fc values `2026-12-11T05:00:00+00:00/PT8H`=96, `...T13:00:00+00:00/PT2H`=97; `P1DT2H` | `forecast_hours(fc)` -> `(updateTime, [{hour, humidity}])`: 10 hours `T05:00:00Z`..`T14:00:00Z` in order (8 x 96, 2 x 97); `P1DT2H` gives 26 hours | a start off the hour, a duration with minutes or seconds or none, a repeated hour, a uom other than `wmoUnit:percent`, a value neither number nor null, or no `properties.relativeHumidity` raise `ValueError` naming what |
| Offset | start `2026-12-11T00:00:00-05:00/PT1H` | hour `2026-12-11T05:00:00Z` | none |
| Null | an interval's value, or the station's humidity, is null | its hours are absent; a null current reading gives no `current` row | none |
| Gap ends a run | 6 h at 95, one null hour, 6 h at 95 | through `detect`: no period | none |
| Hours before the fetch (DW-247) | fc starting 7 h before `data_time` | `readings` keeps every hour of the answer up to `until` (no lower bound) | none |
| Current | obs `timestamp` `2026-12-11T11:25:00+00:00`, `relativeHumidity` `{unitCode: wmoUnit:percent, value: 93.553471551667}`; 93.555 | `current_reading(obs)` -> `{readingHour: "2026-12-11T11:25:00Z", humidity: Decimal("93.55")}`; 93.555 -> 93.56 | another unit, a timestamp with no offset, malformed JSON -> `ValueError` |
| Rows | `readings(fc, obs, "weather-source", "2026-12-11T12:17:38Z", until=None)` | rows `{source, readingHour, humidity, readingType, dataTime}`: the current row first, then forecast rows by hour; `dataTime` = data_time everywhere | a `data_time` or `until` not of the 20-character form -> `ValueError` |
| Window and uids | `seed_records(fc, obs, recordedAt)` | `until` = recordedAt + `WINDOW_HOURS` (72); source `recorded-sample`; uids `recorded-sample-current-20261211T1125Z`, `recorded-sample-forecast-20261211T0500Z` | none |
| One period (Integration: consumer `storm_warning.detect`) | fc with one 12-hour run at 90 or more starting within 48 h of recordedAt | `recording(...)` -> `{"files": {four data/ paths: text}, "period": {start, hours, highest, recordedAt}}`, the period being what `detect` gives over the seed rows as text (humidity as IRIS numeric text, e.g. `"97"`, `"93.5"`) | none |
| None, or two | no 12-hour run; two | `NoSinglePeriod(ValueError)` naming each run at the threshold found (start, hours) | raised |
| Window cuts the period | a run starting 47 h after recordedAt lasting 30 h | `NoSinglePeriod` (seed rows and full answer disagree) | raised |
| User-Agent | `SAMPLE_USER_AGENT` | equals `OcuDocket (weather sample)`; no `@`, no `http`, no run of 7 or more digits | test fails otherwise |
| Tool `probe` | stand-in answers with one period; with none; with two | prints `updateTime`, recordedAt, station, each period, and each shorter run marked too short; exit 0 for one, 3 otherwise; writes nothing (root's file listing unchanged) | none |
| Tool `record` | stand-in with one period | exit 0; writes `data/weather-sample-forecast.json`, `data/weather-sample-current.json` (the bodies byte for byte as served), `data/weather-sample.json` (source record), `data/weather-sample-readings.json` (equal to `seed_records`); prints the period | none / two: exit 3, nothing written |
| Requests | every tool request | `User-Agent: OcuDocket (weather sample)`, `Accept: application/geo+json`; paths `/points/40.2641,-76.7954`, `/gridpoints/CTP/109,38`, `/gridpoints/CTP/109,38/stations`, `/stations/<id>/observations/latest` | none |
| Station | the first listed station's latest humidity is null | the next listed station's is used (at most 3 tried), and named in the source record | none of 3: exit 4, nothing written |
| Retry | 500 once, then the answer | success | always 500 (3 tries), 404 (no retry), unreadable JSON, or points naming another gridpoint: exit 4, nothing written |
| Demo host | `OCUDOCKET_DEMO=1` in the environment, or in `<root>/.env` | exit 5, the stand-in got no request, nothing written | none |
| Settings from the classes | `<root>`'s `ShortestHumidPeriodSetting.cls` with `Default = 10`; fc with one 10-hour run | `probe` exit 0 | a setting class missing or without `Default`: exit 2 |
| Order (tier 2) | stack after `RunDeclarations` with steps `"0 1"`; then the step list set to all eight names for one `Ordered` call (and put back) | `Declaration.Ordered(1, 7)` lists no `OcuDocket.Ops.WeatherSampleSeed` either time; no `recorded-sample` row is stored | none |
| Seed from a file (tier 2, Integration: consumer `SeedDeclaration.Apply`) | runtime probe extending `WeatherSampleSeed` (`Source` `zz-recorded`, `File` `zz-weather-sample-test.json`), the file written by the test into the stack's package `data/` with 3 records | `Apply()` stores the 3 (probe `Count()` 3); a second `Apply()` creates nothing | none |
| Live rows (tier 2) | then one `weather-source` reading added | `Apply()` is OK, the table's total is unchanged, probe `Count()` still 3 | none |

</intent-contract>

## Code Map

- `python/ocudocket/warnings/storm_warning.py:112` -- `detect(tables, context, readings)`: rows of text; works `recorded-sample`/`weather-source` forecast rows; "now" = newest `dataTime` per source; settings `context["settings"]` as text (`humidity-threshold`, `shortest-humid-period`, `storm-look-ahead`). Candidates `{subject, source, start, hours, highest (Decimal), dataTime}`. READ-ONLY.
- `python/ocudocket/engine/weather.py:58` -- `humid_periods`: a missing hour ends a run; an under-way run keeps its whole start and length. READ-ONLY (contended).
- `python/ocudocket_io/recompute.py:15-31` -- how stored rows reach `detect`: every value `str`, NULL `""`. Tier 1 feeds `detect` the same way.
- `python/ocudocket_io/dataset_fetch.py:116-127` `_get` (3 tries, pause between) and `python/tests/test_dataset_fetch.py:335-360` (loopback `ThreadingHTTPServer` with a `routes` dict and `hits` list) -- the retry and stand-in patterns to reuse.
- `ci/dataset.py:51-58` -- how a `ci/` tool under `python3 -I` puts the repo's `python/` on `sys.path` and imports from `ocudocket_io`.
- `src/OcuDocket/Ops/SeedDeclaration.cls` -- `Apply` (:34) acts on `Count()` (:144, public class method, whole table) against `Records()` (:119, `PackageFolder() _ "data/" _ ..#File`, JSON array of records with uids). `Inspect` (:63) reads every row's uid.
- `src/OcuDocket/Core/Subclasses.cls:47` `Found` -- runs only declarations whose `Step` names a step that is on; empty is off. `ci/steps.py:12-13` lets an `[ Abstract ]` class omit `Step` (XData class text indented by 4 is not scanned).
- `src/OcuDocket/Core/Declaration.cls:26` `Ordered(first, last)`; `src/OcuDocket/Ops/Installer.cls:233` `RunDeclarations` (ranks 1-7).
- `src/OcuDocket/Ops/{HumidityThreshold,ShortestHumidPeriod,StormLookAhead}Setting.cls:8,10` -- `Parameter Key` and `Parameter Default` lines the tool parses.
- `src/OcuDocket/Ops/OcuHumidityReadingObject.cls` -- attributes `source` (16), `readingHour`, `humidity` (Numeric), `readingType`, `dataTime`.
- `src/OcuDocket/Test/Product/SeedDeclarationTest.cls:13-30,156-200` + `src/OcuDocket/Test/Core/ClassFixture.cls` (`Source`, `Create`, `Remove`) -- runtime probe declarations from XData; reuse for the seed probe.
- `src/OcuDocket/Test/Product/KpiFixture.cls:206,218-220,280` -- precedent for a test writing and deleting a file under the stack's package folder.
- DW-249 copies: `src/OcuDocket/Test/Rules/StormWarningTest.cls:22-61` (prepare/teardown), `:100-122` (`DeleteReadings`, `MakeReading`), `:144-165` (`LoadedContext`, `ContextWith(key, text)`); `src/OcuDocket/Test/Api/LotsTest.cls:56-75` (`LoadedContext`, `ContextWith(settings)`; 16 call sites); `src/OcuDocket/Test/Flow/RecomputeTest.cls:275-306` (`Purge`, `DeleteWhere`, `MakeReading`; call sites 422-626).
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls:1-7` -- the "A test helper, not a test" header and `PauseReconciler`/`ResumeReconciler`.
- Addendum `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md`: latest row E-132 (:250; E-135 after the Epic 8 merge renumbered Epic 7's rows); `ci/tests/addendum.test.sh` checks unique, in-sequence ids.
- `ci/tests/python-unit.test.sh` -- runs `unittest discover -s tests` in `python/` with `python3.12 -I -B`; new `python/tests/test_*.py` are found by name.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket_io/weather.py` -- NEW. Constants `SAMPLE_USER_AGENT = "OcuDocket (weather sample)"`, `ACCEPT = "application/geo+json"`, `POINT = "40.2641,-76.7954"`, `GRIDPOINT = ("CTP", 109, 38)`, `SOURCE = "recorded-sample"`, `WINDOW_HOURS = 72`, the four `data/` file names. Functions `forecast_hours`, `current_reading`, `readings(forecast_text, observation_text, source, data_time, until=None)`, `seed_records`, `recording(forecast_text, observation_text, recorded_at, station, settings, requested)` (settings `{key: text}`, `requested` the URLs), exception `NoSinglePeriod(ValueError)`. Parse with `json.loads(..., parse_float=Decimal)`. `recording` builds the readings file (JSON array, one record per line, keys `uid, source, readingHour, humidity, readingType, dataTime`, humidity a plain number, LF, final newline) and the source record (`source` "National Weather Service (api.weather.gov)", `license` "public domain", `gridpoint` "CTP/109,38", `coordinates` POINT, `station`, `recordedAt`, `forecastUpdateTime`, `userAgent`, `requests`, `line` "National Weather Service (api.weather.gov), public domain. Gridpoint CTP/109,38, station <id>. Fetched <recordedAt>."); the two answers pass through as given. Same inputs give the same bytes. Module docstring: what it reads, the rules of the matrix, that Story 7.3 calls `readings` with `weather-source` -- the one reader.
- `python/tests/test_weather.py` -- NEW tier 1: every tier 1 matrix row from "Interval hours" to "User-Agent", fixtures built in the test.
- `ci/weather.py` -- NEW host tool, `python3 -I ci/weather.py probe|record [--base URL] [--root DIR]` (base default `https://api.weather.gov`, root default the repository). Demo refusal first; settings from `<root>/src/OcuDocket/Ops/*Setting.cls`; urllib requests with the headers, timeout 30 s, up to 3 tries for no answer, 429 or 5xx (pause 1 s then 2 s), any other non-200 at once; refuses a points answer that does not name CTP 109, 38; station from the gridpoint's station list (`features[].properties.stationIdentifier`, first with non-null humidity, at most 3). `record` writes the files `recording` returns under `<root>/data/` (each under a temporary name, then renamed) only when it returns. Exit 0 one period, 2 usage or settings unreadable, 3 not exactly one, 4 a request or answer failed, 5 refused on the demo host. Header docstring states all of this and that it never runs on the demo host.
- `python/tests/test_weather_tool.py` -- NEW tier 1: the tool rows of the matrix, running `[sys.executable, "-I", "<repo>/ci/weather.py", ...]` with `--base` = a loopback stand-in (pattern of `test_dataset_fetch.py:335-360`) that records each request's path and headers, and `--root` = a temporary folder holding copies of the three setting classes. Fixture answers are built relative to the current UTC hour (the run well inside the 48 h look-ahead), and the test reads recordedAt back from the written source record to compare the files with `weather.recording(...)`. Also pins that the readings file name and `Source` equal `WeatherSampleSeed.cls`'s `File` and `Source` parameters (read from the repository's class text).
- `src/OcuDocket/Ops/WeatherSampleSeed.cls` -- NEW `Extends OcuDocket.Ops.SeedDeclaration [ Abstract ]`, no `Step`; `ObjectName = "OcuHumidityReading"`, `File = "weather-sample-readings.json"`, `Parameter Source = "recorded-sample"`. Override `Count()`: rows whose `source` = `..#Source` (parameterized SQL). Doc comment: what it seeds; off until Story 7.2 removes `Abstract` and sets `Step = "1"` with the storm warning's issue KPI; why (an unlisted storm warning stops a step 1 install); that live readings never stop a repeat install.
- `src/OcuDocket/Test/Product/ReadingsFixture.cls` -- NEW test helper, not a test (DW-249), `Extends %RegisteredObject`, statuses and values only, no asserts: `LoadedContext(Output context) As %Status`; `ContextWith(settings, Output context) As %Status`; `SettingsWith(key, text, Output settings) As %Status` (the loaded settings with one key set); `MakeReading(uid, source, hour, humidity, type = "forecast", dataTime = "2026-12-11T05:30:00Z") As %Status`; `DeleteWhere(object, condition) As %Integer` (rows left, or -1); `StepOne() As %Status` (pause the reconciler, save `^OcuDocket.Config`, steps `"0 1"`, `RunDeclarations`; on failure puts everything back) and `Restore()` (config back, reconciler resumed; nothing when nothing was saved).
- `src/OcuDocket/Test/Rules/StormWarningTest.cls`, `src/OcuDocket/Test/Api/LotsTest.cls`, `src/OcuDocket/Test/Flow/RecomputeTest.cls` -- replace their copies with fixture calls (DW-249); a class may keep a one-line wrapper that asserts the fixture's status. Assertions, test names and behavior unchanged; `RecomputeTest` lines 1-120 untouched.
- `src/OcuDocket/Test/Ops/WeatherSampleSeedTest.cls` -- NEW tier 2, stack only: install-ended guard, `ReadingsFixture.StepOne()`/`Restore()`, probe class via `ClassFixture` from an indented XData (`OcuDocket.Test.Ops.ZzWeatherSampleSeed`), uids `zz-wseed-*`. Tests: the "Order" row; the "Seed from a file" and "Live rows" rows. Each test removes its rows (asserts none remain), the test file and the probe; header says what it pins and that it writes and deletes a file under the package's `data/`.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- one E-row, next free id (E-133 at planning; E-136 after the Epic 8 merge renumbered Epic 7's rows): "The NWS reader and the recording tool (Story 7.8)": the answer shapes measured at planning (Design Notes), the reader's rules, the tool's requests, headers, retries, exit codes and demo refusal, and that no test calls the service. Run `bash ci/tests/addendum.test.sh`.

**Review patch tasks (pass 1; the rest of this section is already built; do only these, each smallest-change, with its test):**
- [x] `python/ocudocket_io/weather.py` -- every bad answer raises `ValueError` naming what, never another exception: `_percent` turns `decimal.InvalidOperation` (a number beyond Decimal precision such as 1e999 or 10**40) into `ValueError`, and refuses a value below 0 or above 100; `_length` refuses a duration over 24 * 366 hours; `_utc` and the start-plus-duration sum turn `OverflowError` (start near year 1 or 9999) into `ValueError`; `recording` raises `ValueError` when the forecast has no string `properties.updateTime`. `python/tests/test_weather.py`: one test per case.
- [x] `ci/weather.py` -- `get`: build the `Request` inside the `try` (a `ValueError` or `http.client.InvalidURL` from a bad `--base` becomes `Failed` exit 4) and catch `http.client.HTTPException` beside `URLError`/`OSError` (retry as a no-answer). `write_files`: an `OSError` becomes `Failed` exit 4, the `.part` files already written are removed with `os.unlink`, and the docstring claims only what is done (each file is written under a temporary name, then all are renamed). `probe`: when exactly one period shows, also run `weather.recording` over the same answers and settings and, if it raises `NoSinglePeriod` (window cuts the period), print its text and exit 3, so a `probe` exit 0 means `record` would write. `python/tests/test_weather_tool.py`: tests for a bad `--base`, a truncated body (stand-in sends a longer `Content-Length` than it writes), a 429 then the answer (retried), the first station answering 404 (exit 4, nothing written: decision 13 pinned), a non-UTF-8 body (exit 4), a station id outside the safe pattern (exit 4, no request to it), `probe` with a period the 72 h window cuts (exit 3), a write failure (`data` is a file: exit 4, no `.part` left). Take the base hour once per test (a `setUp` value), not on every `hour()` call, so the run cannot straddle an hour.
- [x] `python/tests/test_weather.py` -- `test_a_gap_ends_a_run`: add the control (the same fixture with the null hour at 95 gives one 13-hour period).
- [x] `src/OcuDocket/Ops/WeatherSampleSeed.cls` -- `Count()`: a failed count returns the SQL code and message in its error (and checks the fetch), not a fixed text.
- [x] `src/OcuDocket/Test/Product/ReadingsFixture.cls` -- `StepOne`: refuse a second call before `Restore` (an error status naming it), and catch a thrown error from `RunDeclarations` as a status, restoring first.
- [x] `src/OcuDocket/Test/Rules/StormWarningTest.cls`, `src/OcuDocket/Test/Ops/WeatherSampleSeedTest.cls` -- teardown puts the config back first (`Restore()`, as the removed `TearDown` did), then deletes readings, and asserts both the `Restore` status and that no reading remains. `WeatherSampleSeedTest`: add a test that after `Restore()` `^OcuDocket.Config` holds what it held before `StepOne` and the reconciler is resumed, then calls `StepOne()` again for the rest of the class (pins `Restore`); and one that `ReadingsFixture.SettingsWith` sets the key it is given (pins it).
- [x] `## Verification` mutations (Rule 19): add a `mutation:` line for each of: `record` writes before the period check; station fallback (a 404 station skipped); retry count (no retry on 5xx); 429 not retried; `ROUND_HALF_EVEN` for half up; offset not converted to UTC; `until` exclusive; a null hour filled; `Restore` not putting the config back; `SettingsWith` not setting the key; `probe` not running `recording`. Apply each on a scratchpad copy or the stack, see red, restore, `git status --short` as before. Fix the first Verification command to `cd python && python3 -I -B -m unittest discover -s tests -t . -p 'test_weather*.py'`.
- [x] Re-run every `(loop)` line and the `(once)` lines at the end (one test class per call on a throwaway stack that you start and take down).

**Acceptance Criteria:**
- Given NWS-shaped fixture answers, when `ocudocket_io.weather` reads them, then it gives the hourly humidity, the current reading and the reading rows (source, hour, humidity, type, data time) with every interval, null, gap, window and hours-before-the-fetch rule of the matrix, and `SAMPLE_USER_AGENT` is `OcuDocket (weather sample)` (tier 1 `test_weather`).
- Integration: given readings rows from `weather.seed_records` as the recompute passes them (text), when Story 7.6's `storm_warning.detect` reads them, then it gives exactly the one `recorded-sample` period `recording` reports; with none or two runs, `recording` raises `NoSinglePeriod` (tier 1).
- Given `ci/weather.py` against a loopback stand-in, when it runs `probe` or `record`, then `probe` prints each humid period and writes nothing; `record` writes the four `data/` files only with exactly one period and nothing otherwise; every request carries the generic User-Agent; on the demo host it refuses before any request (tier 1 `test_weather_tool`).
- Given step 1 on, when the installer runs its declarations, then `WeatherSampleSeed` is not among them and stores nothing (tier 2 `WeatherSampleSeedTest`).
- Integration: given a probe of `WeatherSampleSeed` and a readings file the test writes, when `Apply()` (the installer's seed type) runs, again, and after a `weather-source` reading is stored, then it stores the file's rows once and never stops on the live row (tier 2).
- DW-249: given `StormWarningTest`, `LotsTest`, `RecomputeTest` and `WeatherSampleSeedTest`, when read, then their context, reading and delete helpers call `ReadingsFixture`, and each class stays green on a stack in either order.

### Review Findings

Code review 2026-12-05 (cr stage, first review; four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `8779268..HEAD` plus QA's uncommitted and untracked tests, without `_bmad-output/implementation-artifacts` bookkeeping). Each entry: severity, fix-risk, footprint, spec-status.

- [x] [Review][Patch] The tool test read the clock through `email.utils.formatdate`, which `ci/clock.py` rule (b) does not see (AD-3 check evaded; decision 14 chose it) [python/tests/test_weather_tool.py:90] — med, fix-risk low (test only), in-story, clear. `ToolTest.setUp` now takes its base hour from the `recordedAt` that a first `probe` of a dry forecast prints (the tool's one clock read, in `ci/`); no test under `python/` reads the clock. Supersedes decision 14's time source. (blind+acceptance)
- [x] [Review][Patch] `ReadingsFixture.StepOne`/`Restore` were a near-copy of `IssueKpiFixture.LoadHeads`/`UnloadHeads` with a second saved copy of `^OcuDocket.Config` (Rule 2; a class using both fixtures could restore in the wrong order) [src/OcuDocket/Test/Product/ReadingsFixture.cls:70, src/OcuDocket/Test/Product/IssueKpiFixture.cls:61-84] — med, fix-risk med (tier 2 fixture, verified on a stack), in-story, clear. `StepOne` = pause + `LoadHeads` (thrown error caught, `Restore` on failure) and refuses while `IssueKpiFixture.HeadsLoaded()` (new); `Restore` = `UnloadHeads` + resume. (blind)
- [x] [Review][Patch] A deeply nested answer raised `RecursionError`, not `ValueError` (traceback, exit 1 not 4) [python/ocudocket_io/weather.py:68, ci/weather.py:151] — low, fix-risk low, in-story, clear. (edge+acceptance)
- [x] [Review][Patch] A duration in non-ASCII digits (`PT٣H`) was read as hours [python/ocudocket_io/weather.py:51] — low, fix-risk low, in-story, clear: `[0-9]`. (edge)
- [x] [Review][Patch] The `.env` reading (last line wins, quotes taken off, as `install.sh env_value`) had no test [python/tests/test_weather_tool.py DemoHostTest] — low, fix-risk low, in-story, clear. (gap+blind)
- [x] [Review][Patch] Decisions 18-19 unpinned: a no-`updateTime` forecast with none or two periods is `NoSinglePeriod` (exit 3), and with one period exits 4 with no traceback [python/tests/test_weather.py RecordingTest, python/tests/test_weather_tool.py RecordTest] — low, fix-risk low, in-story, clear. (gap)
- [x] [Review][Patch] E-136 and the tool docstring were stale after patch pass 1 (0-100, 8784 h, calendar, cut-short body retried, bad URL at once, exit 3 for a window-cut period, inclusive window end, the tests' hour) [addendum.md:251, ci/weather.py:29] — low, fix-risk low, in-story, clear. (acceptance+blind)
- [x] [Review][Patch] The tool tests started the tool without `-B`, writing `__pycache__` under the repository's `python/` [python/tests/test_weather_tool.py run_tool] — low, fix-risk low, in-story, clear. (acceptance)
- [x] [Review][Patch] The probe class inherited the seed's `Step`, so it would become an installer declaration once Story 7.2 sets `Step = "1"` [src/OcuDocket/Test/Ops/WeatherSampleSeedTest.cls:20] — low, fix-risk low, in-story, clear: `Parameter Step = "";`. (blind)
- [x] [Review][Patch] `WeatherSampleSeed`'s comment claimed more than the code: "never stops a repeat install" holds only when the sample's rows are all there, and only the empty `Step` keeps it off [src/OcuDocket/Ops/WeatherSampleSeed.cls:3-7] — low, fix-risk low, in-story, clear. (blind+edge+acceptance)
- [x] [Review][Patch] Two test docstrings were wrong: "would see 6 hours" (7) and `test_readings_fixture_use` claiming every test class [python/tests/test_weather.py:343, python/tests/test_readings_fixture_use.py:1] — low, fix-risk low, in-story, clear. A source-text pin was added that the fixture keeps no second saved copy. (blind)
- [x] [Review][Patch] The next-station test did not check the source record's `requests` (the skipped station's URL included) [python/tests/test_weather_tool.py:276] — low, fix-risk low, in-story, clear. (blind)
- [x] [Review][Defer] A partly written sample plus a live reading makes `SeedDeclaration.Inspect` (every uid, no source filter) stop a repeat install [src/OcuDocket/Ops/SeedDeclaration.cls:71] — deferred: med, fix-risk med, in-epic (`SeedDeclaration.cls` is on this spec's Never list); confirmed by code reading, not yet on a stack. Ledger DW-257 (occurrence; routed owner=7-2, which turns the seed on). (edge+blind)
- [x] [Review][Defer] The seed-off order test is pinned only by the class failing to start, and its `IsOn("1")` leans on `TestRestore...` calling `StepOne` again (alphabetical order) [src/OcuDocket/Test/Ops/WeatherSampleSeedTest.cls:181] — deferred: low, fix-risk low, in-epic. Ledger DW-256 (occurrence; routed owner=7-1, which commits the real file). (gap)

**Rejected** (one line each):
- low: a `file:` or `data:` `--base` gives `TypeError` — a developer-supplied flag; a scheme guard is a new branch for a case nobody reaches.
- low: redirects are followed — the point has 4 decimals and no redirect was measured; refusing redirects is a new branch.
- low: the 30 s timeout is per read (slow drip) — theoretical, as in pass 1.
- low: `Retry-After` is ignored on a 429 — a new branch; no NWS 429 measured.
- low: the demo guard reads only `<root>/.env` (a `--root` bypass) and an unreadable `.env` fails open — the spec states the guard as `<root>/.env`; reading the checkout's own `.env` too would make the tier 1 tool tests depend on the developer's `.env`; a bypass needs a deliberate `--root` on the demo host.
- low: fractional seconds in a start are dropped — NWS sends whole seconds (pass 1).
- low: many back-to-back long intervals are unbounded in total — theoretical under the 16 MiB cap (137 intervals measured).
- low: a stale station observation is recorded — a behavior the spec does not state (pass 1).
- low: a re-recorded sample with new uids over an installed instance is kept or stops — the sample is recorded once and is the same in every release; real only if a release re-recorded it.
- low: a non-numeric setting `Default` exits 4, not 2 — the classes hold 90, 12, 48 (pass 1).
- low: `Count()`'s SQL-error text and `StepOne`'s catch have no test — each needs a missing table or a throwing declaration on a stack; the class's setup error shows either way.
- low: assertions that cannot be first to fail (the write-fail `.part` check, the bad-base `hits`, the User-Agent repeats, `OnAfterAllTests` assertions per decision 20, `SettingsWith` "not changed") — each behavior is pinned elsewhere or harmless.
- low: `StormWarningTest.ContextWith` is two calls, not one line — the spec says "may keep"; behavior unchanged.
- low: settings 90/12/48 restated in test fixtures — pass 1; `recording` and `record` restate nothing.
- low: the 16 MiB limit and the wrong-keys exit 2 have no test — theoretical branches.
- low: Story 7.1's draft spec calls the window end exclusive — E-136 now states it inclusive (decision 11); a 7.1 test asserting exclusive fails loudly against `seed_records`.
- false: the `except InvalidOperation` in `_percent` is unreachable — it is reached when a shared process lowers the decimal context precision (Story 7.3 runs the reader in Embedded Python).
- false: QA's tests are uncommitted — a process step; the lead commits them.

## Spec Change Log

## Review Triage Log

### 2026-12-05 — Review pass
- verdicts: 35 findings (grouped by root cause; the intent auditor's readings are logged as rows) — high 0, medium 5, low 28, false 0, maybe-false 2
- findings:
  - `[medium]` `[patch]` Blind: `get` misses `http.client.HTTPException` (truncated body, bad status line), traceback and exit 1 not 4 — real: only HTTPError, URLError, OSError, TimeoutError are caught; Edge: same; patched (Review patch tasks).
  - `[medium]` `[patch]` Blind/Edge/Gap: `_percent` raises `decimal.InvalidOperation` and accepts values outside 0-100; `OverflowError` near year 1 or 9999; no cap on a duration (`P99999D`, `PT99999999H`); not `ValueError`, so the tool prints a traceback, exit 1 — reproduced by two layers; patched.
  - `[medium]` `[patch]` Edge/Intent/Gap: `probe` exits 0 for one period but `record` exits 3 when the 72 h window cuts it, so the hourly "record now" signal can be wrong — real: `probe` counts runs over seed rows only; patched (probe also runs `recording`).
  - `[medium]` `[patch]` Blind/Edge/Gap: `write_files` renames in turn, an `OSError` gives a traceback and leaves `.part` files; docstring claims more than it does — real; patched (Failed exit 4, remove `.part`, docstring true to the code).
  - `[medium]` `[patch]` Gap: `ReadingsFixture.Restore` and `SettingsWith` have no pinning assertion or mutation; a `Restore` that drops the config merge leaves step 1 on — patched (test and mutation lines).
  - `[low]` `[patch]` Blind/Edge: teardown order changed (readings deleted before the config is restored) and the `Restore` status is dropped — patched (restore first, assert both).
  - `[low]` `[patch]` Edge: `StepOne` called twice saves the switched record as the original, or a thrown `RunDeclarations` leaves steps `0 1` and the reconciler paused — patched.
  - `[low]` `[patch]` Blind: `WeatherSampleSeed.Count()` hides the SQL error — patched.
  - `[low]` `[patch]` Edge: a bad `--base` builds `Request` outside the `try`, a traceback and exit 1 — patched.
  - `[low]` `[patch]` Edge: a forecast with no `updateTime` writes `forecastUpdateTime` null into a public file — patched (`recording` raises).
  - `[low]` `[patch]` Blind/Gap: tool branches with no test (429 retry, non-UTF-8 body, station id filter, station 404, write failure, bad base) and the station-404 rule of decision 13 unpinned — patched with tests.
  - `[low]` `[patch]` Gap: `test_a_gap_ends_a_run` could pass for another reason; no positive control — patched.
  - `[low]` `[patch]` Gap: pinning tests with no `mutation:` line (record writes early, station fallback, retries, rounding, UTC offset, `until`, null gap, `Restore`, `SettingsWith`) — patched (lines written, Rule 19).
  - `[low]` `[patch]` Blind/Gap: tool tests read the clock for every `hour()` call and can straddle an hour — patched (one base hour per test). Blind's `--now` flag is rejected: a new surface for the tool, the one clock read stays in `ci/`.
  - `[low]` `[reject]` Blind/Gap: the spec's first Verification command does not run under `-I` — the fix edits this spec's text outside the patch list; decision 14 records it; the Verification line is corrected in the patch tasks only because it is a tracking section.
  - `[low]` `[reject]` Blind: the spec's `## Auto Run Result` still says `ready-for-dev` — finalize rewrites it.
  - `[low]` `[reject]` Blind/Edge: no check that the station's observation is current — `readingHour` of the current row is the observation's own timestamp, so the age is in the sample Story 7.1 reviews; a staleness exit would be a new behavior the spec does not state.
  - `[low]` `[reject]` Blind/Edge: the demo guard reads `<root>/.env` for an arbitrary `--root`, and fails open on an unreadable `.env` or an `export` line — the spec states the guard exactly as "the environment or `<root>/.env`"; the tool is never run on the demo host by design; a fail-open branch for an unreadable file adds guards for a case nobody reaches.
  - `[low]` `[reject]` Edge: first station answering 404 or 5xx should move to the next — decision 13 chose exit 4 (spec-bound); now pinned by a test.
  - `[low]` `[reject]` Edge: duplicate station identifiers use up the 3 tries — theoretical; NWS lists distinct stations.
  - `[low]` `[reject]` Edge: the 30 s timeout is per socket read, so a slow-drip server is unbounded — theoretical for a tool a person runs once against a public service.
  - `[low]` `[reject]` Edge: a setting `Default` that is not a whole number gives exit 4 not 2 — the three classes hold 90, 12, 48; no reachable case.
  - `[low]` `[reject]` Edge: fractional seconds in a start are dropped — NWS sends whole seconds; the 20-character form is the contract.
  - `[low]` `[reject]` Blind: `RecordTest.settings()` hard-codes 12/97 while other tests read the class defaults — the figures are the fixture's; a changed default fails with the settings test naming it.
  - `[maybe-false]` `[defer]` Edge: a partly written own-source seed plus a live row makes `SeedDeclaration.Inspect` (unfiltered, not ours to edit) stop a repeat install — needs a crashed `Apply` to settle; deferred as low (unverified).
  - `[low]` `[defer]` Gap: the "seed off" test went red only because the class could not start, and `SeedClassTest` is source text; Story 7.1 (real file, real seed test) and Story 7.2 (turns the order test around) own the real-file runs.
  - `[maybe-false]` `[reject]` Gap: `Total("recorded-sample") == 0` relies on an empty table nobody here created — `StepOneDeclarationsTest` removes its row, and Story 7.2 rewrites the assertion with the switch.
  - `[low]` `[reject]` Edge: per-test cleanup claim only partly pinned by one test; `OnAfterOneTest` covers it.
  - `[low]` `[reject]` Gap: `Catch { Set ..Ready = 0 }` in `StormWarningTest.OnAfterAllTests` has no reader; `RecomputeTest.Purge` drops `DeleteWhere`'s count — both as the copied code did; no behavior change.
  - `[low]` `[reject]` Intent: the live NWS shape and TLS, redirects and 429 are not exercised by tests — by design (U-82: no automated test calls the real service); the answer shapes are the planning probes in Design Notes and E-136.
  - `[low]` `[reject]` Intent: the recorded files are re-encoded from text (byte for byte as served) — valid UTF-8 is byte-identical and any other body is exit 4 (now tested).
  - `[low]` `[reject]` Intent: the reader's contract with Story 7.3 is pinned only in `test_weather` — spec decision 9 (no seam line).
  - `[low]` `[reject]` Intent: the source record's `line` cannot be checked against the owner's conditions here — decision 10; it reaches a committed file only in Story 7.1.
  - `[low]` `[reject]` Intent: extra public helpers (`runs`, `text_rows`, `plain`) and addendum row E-136 beyond the named surface — the helpers serve `probe`/`record` and the matrix; E-136 is a named task.
  - `[low]` `[reject]` Intent readings A to D enumerated (narrow, seam, operational, integration): the diff implements all four; no divergence beyond the probe/record gap patched above.

## Design Notes

**Governing ADs:** AD-1 (pure core; the reader in `ocudocket_io`, the clock read in `ci/`), AD-2 (the seed is one declaration class found by subclass query), AD-3 (the sample's "now" is its recorded time; times are arguments), AD-17 (a seed is safe to repeat and part of the saved copy), AD-20 (readings carry source and time; live readings never replace the sample), AD-21 (no expected figure here), AD-22 (tiers).

**Planning probes (read-only, User-Agent `OcuDocket (weather sample)`, 2026-12-05T13:5xZ; nothing written to the repository):** `/points/40.2641,-76.7954` names `CTP` 109, 38 and the gridpoint's `forecastGridData` and `observationStations` URLs. `/gridpoints/CTP/109,38` (287 KB, `updateTime` 12:05:42Z): `properties.relativeHumidity` `{uom: "wmoUnit:percent", values: [{validTime: "2026-12-05T06:00:00+00:00/PT7H", value: 96}, ...]}`, 137 intervals of PT1H to PT7H, integer values, first hour 06:00Z (6 h before the read: the hours before the fetch are there), last 2026-12-13T00Z; runs at 90 or more: 10 h, 9 h, 1 h, 3 h, so still no 12-hour period. `/gridpoints/CTP/109,38/stations`: `features[].properties.stationIdentifier` KCXY, KMDT, KMUI. `/stations/KCXY/observations/latest`: `properties.timestamp` `2026-12-05T13:55:00+00:00`, `relativeHumidity` `{unitCode: "wmoUnit:percent", value: 100, qualityControl: "V"}` (values may be decimals, e.g. 93.553471551667 at 11:25Z per the 7.1 probe).

**Decided in-stage:**
1. **File and Source named here.** `File = "weather-sample-readings.json"` is the name the tool writes, pinned against the class by `test_weather_tool`; Story 7.1 only commits the file. `Parameter Source` lets the tier 2 probe count its own `zz-recorded` rows, so the test is isolated from a real seeded sample once Story 7.2 switches it on.
2. **No `expected/` file from the tool.** Story 7.1's last plan wrote `expected/supplied/2026-12-11/humidity.json` from `recording`. The spine's Conventions row "Expected answers" names an owner as a plug-in id or `step-<n>-engine`, while AD-2 says "an area or a kind"; the owner and the file belong with the committed values, so `recording` returns the period's figures and Story 7.1 writes the file and settles the owner.
3. **Tool tests in `python/tests/`, not a shell test.** They reuse `test_dataset_fetch.py`'s loopback server and run the real CLI as a subprocess (exit code, stdout, files, request headers). The clock is not injectable: fixtures are relative to the current hour and the written recordedAt is read back.
4. **Exit codes** 0/2/3/4/5 as in Tasks; 3 is what the lead's hourly probe reads for "not yet".
5. **Demo refusal.** `OCUDOCKET_DEMO=1` (the demo setting `install.sh:270` reads from `.env`) or the environment value stops the tool before any request: the AC's "never run on the demo host" made enforceable.
6. **`probe` also lists shorter runs**, marked too short (through `detect` with `shortest-humid-period` `"1"`), so a probe shows how close the forecast is (U-85).
7. **A current reading is required** for `record`: Story 7.4's tile shows the recorded current value.
8. **`StepOne`/`Restore` in the fixture**, so the new tier 2 class does not add a fresh copy of `StormWarningTest`'s prepare/teardown. `RecomputeTest`'s own prepare (cubes, plug-in fixtures) stays.
9. **No seam line.** `ci/seams.txt` is edited only by contract stories; Story 7.3's use of `readings` is pinned by `test_weather`.
10. **Attribution text (veto window).** The source record's `line` follows the owner's U-82 conditions word for word; it reaches a committed file only in Story 7.1.
11. **`until` is inclusive.** `readings` keeps an hour that equals `until`; a recordedAt that is not on the hour never meets it, so the choice only matters for a test that passes an on-the-hour `until`.
12. **Extra public helpers.** `weather.runs` (every run at the threshold, each flagged `tooShort`, what `probe` prints and what `NoSinglePeriod` names), `weather.text_rows` (rows as the recompute passes them) and `weather.plain` (a Decimal as IRIS numeric text). A missing current reading in `recording` is a plain `ValueError`, not `NoSinglePeriod` (decision 7). `forecast_hours` returns `updateTime` as the answer gives it (None when absent).
13. **Station requests.** A station request that fails (404, 5xx after 3 tries, unreadable JSON) is exit 4 like any other request; only a null humidity moves to the next station.
14. **Clock in tests.** `python/tests` may not call a clock (`ci/clock.py` rule b), so `test_weather_tool` takes the current UTC hour from `email.utils.formatdate`. The verification command `python3 -I -B -m unittest tests.test_weather ...` does not find the `tests` package under `-I` (no current folder on the path); the runs used `python3.12 -I -B -m unittest discover -s tests -t . -p 'test_weather*.py'`, the form `ci/tests/python-unit.test.sh` uses.
15. **Release tree and uncommitted files.** `ci/release-tree.sh` archives HEAD, so this stage copied its uncommitted files over the tree it built (scratchpad folder) before `ci/stack.sh up --from`.

16. **A cut-short body is a no-answer (patch pass 1).** `http.client` hands back what arrived when a body is shorter than its `Content-Length`, with no error, so `get` compares the length it read with the header and raises `IncompleteRead`, which is retried like any no-answer (3 tries, then exit 4). A URL that cannot be asked (`ValueError`, `OverflowError`, `http.client.InvalidURL`: a bad `--base`) stops at once with exit 4 and is not retried.
17. **Limits of a bad answer.** A percentage is accepted from 0 to 100 inclusive (a value outside is `ValueError`); a duration is accepted up to `MOST_HOURS = 24 * 366` hours (a longer one, or a digit run Python cannot read as an integer, is `ValueError`). `recorded_at` plus `WINDOW_HOURS` near year 9999 is `ValueError` through the same `_after` helper as a start plus its duration.
18. **`updateTime` is checked last.** `recording` raises `ValueError` for a forecast with no string `properties.updateTime` only after the one-period decision, so a forecast with none or two humid periods still exits 3 and not 4.
19. **`probe` and the window.** When exactly one period shows, `probe` runs `recording` over the same answers and settings; its `NoSinglePeriod` text is printed with the prefix `nothing written:` (true of `probe` too) and the exit is 3. Any other `ValueError` from it is exit 4, as in `record`.
20. **The unit-test manager records no assertion made in `OnAfterAllTests`.** The two assertions the teardown makes (the `Restore` status, no reading remains) are written as the task says, and the hook also answers an error status for either failure, which the manager reports against the class (`LogStateStatus ... OnAfterAllTests`). `WeatherSampleSeedTest.TearDown` clears the file and rows first and removes the probe second: the file's path is the probe's own `File` parameter, so removing the probe first made `Clear` throw and left the rows unchecked (it was swallowed before).
21. **Rounding pinned with 93.545.** The first mutation run showed 93.555 does not tell half-up from half-even (both give 93.56), so `test_weather` also pins 93.545 -> 93.55 for the forecast and the current reading.
22. **Stack for the stateful runs.** `ci/stack.sh up --name s78p` (no `--from`) assembles the working tree, uncommitted files included, so no copy over a `release-tree.sh` tree was needed this pass; the stack was taken down before `ci/tier.sh 2` ran.

**Ledger:** DW-249 is addressed: the `ReadingsFixture` and three-class tasks and the DW-249 AC. DW-247 stays Story 7.3's; this story keeps the hours before the fetch (matrix row) so 7.3 can rely on it.

**Integration ACs and linkage:**
- Consumes: Story 7.6 (`storm_warning.detect`), Story 2.2 (`humid_periods`, through `detect`), Story 2.3 (readings object, settings), Stories 1.11 and 2.9 (`SeedDeclaration`).
- Consumed-by: Story 7.1 (runs `python3 -I ci/weather.py probe|record`, commits the four files, writes `expected/`, adds the tier 2 seed test over the real file); Story 7.2 (removes `Abstract`, sets `Step = "1"` and turns `WeatherSampleSeedTest`'s order test around); Story 7.3 (`weather.readings(..., "weather-source", fetch time)` for the live feed, with its own User-Agent); Stories 7.4 and 7.5 (through 7.1's sample).
- The Integration ACs are the tier 1 `detect` row and the tier 2 seed-from-a-file row. Live-feed consumer: none in this story; the first is Story 7.3.

**Extend, don't copy (Rule 2):** `WeatherSampleSeed` extends `SeedDeclaration` and overrides only `Count()`. `ReadingsFixture` follows `IssueKpiFixture`'s helper form and removes DW-249's copies. The tool's retry follows `dataset_fetch._get`; it is a short copy because `_get` drops the HTTP status (the tool needs 404 against 5xx). The seed probe reuses `ClassFixture` as `SeedDeclarationTest` does. No NWS parser exists to extend.

**Footprint extensions (none contended):** `ci/weather.py`; `python/tests/test_weather.py`, `python/tests/test_weather_tool.py`; `src/OcuDocket/Ops/WeatherSampleSeed.cls`; `src/OcuDocket/Test/Product/ReadingsFixture.cls`, `src/OcuDocket/Test/Ops/WeatherSampleSeedTest.cls`; `src/OcuDocket/Test/Rules/StormWarningTest.cls`, `src/OcuDocket/Test/Api/LotsTest.cls`, `src/OcuDocket/Test/Flow/RecomputeTest.cls` (tests only); the addendum.

**Rule 3:** exempt. A developer tool, a reader with no consumer yet and a switched-off declaration: no user-facing surface. The tool is still tested by real invocation.

## Verification

Export `TMPDIR` = the session scratchpad. Make folders only with `mktemp -d "$TMPDIR/ocd-e7-78.XXXXXX"` and never remove them (Rule 22). Build trees into unique folders: `D=$(mktemp -d "$TMPDIR/ocd-e7-78.XXXXXX")/e7tree; bash ci/release-tree.sh "$D"` (DW-165). No test runs on slot A (compile only). Stateful tests run on a throwaway `ci/stack.sh` stack this stage starts and takes down, one class per call, `timeout: 600000`.

**Commands:**
- (loop) `cd python && python3 -I -B -m unittest discover -s tests -t . -p 'test_weather*.py'` -- expected: OK.
- (loop) `bash ci/tests/python-unit.test.sh` -- expected: PASS.
- (loop) `bash ci/static-checks.sh` -- expected: exit 0 (layers, steps, clock, dataset).
- (loop) `python3 -I ci/signature.py print | diff - ci/seams.txt` -- expected: no output.
- (loop) `bash ci/tests/addendum.test.sh`, `bash ci/tests/steps.test.sh`, `bash ci/tests/layers.test.sh` -- expected: each exits 0.
- (loop) Slot A, compile only: `iris_server_info` (`server: "ocudocket-slot-a"`, 2026.1), then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of each new or changed class -- expected: clean.
- (loop) `bash ci/stack.sh up --name s78 --from "$D" > "$TMPDIR/s78.log" 2>&1; echo rc=$?` -- expected: rc=0. Then one `ci/stack.sh session --name s78 SC` per class (`Set ^UnitTestRoot="/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`), in order: `Ops.WeatherSampleSeedTest`, `Rules.StormWarningTest`, `Api.LotsTest`, `Flow.RecomputeTest`, `Product.SeedDeclarationTest`, `Ops.StepOneDeclarationsTest` -- expected: each green, method count equal to its `Test` methods.
- (loop) The same six in reverse order, one per call; then `bash ci/stack.sh down --name s78` -- expected: all green; `ci/stack.sh ls` lists no `s78`.
- (once) `bash ci/tier.sh 2 --from "$D2" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: PASS, methods = the last count (425) + the new ones. Over 180 s the harness backgrounds it: wait for the notification, never start a second copy.
- (once) `bash ci/tests/static-checks.test.sh`, `bash ci/tests/release-check.test.sh`, `bash ci/tests/package-files.test.sh` -- one per call, each exits 0.
- (once) `git diff --stat -- python/ocudocket python/tests/test_storm_warning.py python/tests/test_plugins.py src/OcuDocket/Flow src/OcuDocket/Ops/SeedDeclaration.cls src/OcuDocket/Ops/Installer.cls src/OcuDocket/Ops/AfterInstall.cls contract data expected THIRD-PARTY-NOTICES.md ci/seams.txt README.md` -- expected: empty. `git diff -U0 -- src/OcuDocket/Test/Flow/RecomputeTest.cls | grep '^@@'` -- expected: no hunk starts at or before line 120.
- (once) `grep -rn "api.weather.gov" .github ci/tests ci/tier2 ci/tier3 ci/tier.sh ci/install-tier ci/install-tier.sh src/OcuDocket/Test python/tests python/ocudocket` -- expected: no output (no test or CI job names the real service).

**Shared surfaces:** the readings table on a step 1 stack (`StormWarningTest.OtherRows("weather-source")`, `RecomputeTest`, `StepOneDeclarationsTest`: the new test's rows are `zz-wseed-*` and removed); the declarations the installer runs with step 1 on (unchanged: the seed is abstract); the stack package's `data/` folder (one `zz-` file, removed); the helpers of `StormWarningTest`, `LotsTest`, `RecomputeTest` (DW-249); the subclasses of `SeedDeclaration` (none counted by a test); the addendum's E-row sequence.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; apply, see red, restore with `git checkout -- <file>` or a scratchpad copy, `git status --short` unchanged; record each as `mutation: ... -> red: ...`):**
- Intervals: `forecast_hours` expands a duration one hour short -> red: `test_weather` "Interval hours".
- Hours before the fetch: `readings` drops hours before `data_time` -> red: `test_weather` "Hours before the fetch".
- Exactly one: `recording` accepts two periods -> red: `test_weather` "None, or two".
- Window: `WINDOW_HOURS = 24` -> red: `test_weather` "Window and uids" and "Window cuts the period".
- User-Agent: `SAMPLE_USER_AGENT` gains a contact address -> red: `test_weather` "User-Agent" and `test_weather_tool` "Requests".
- Probe writes: `probe` writes the files -> red: `test_weather_tool` "Tool probe".
- Demo refusal removed -> red: `test_weather_tool` "Demo host".
- Order: `WeatherSampleSeed` concrete with `Step = "1"` -> red: `WeatherSampleSeedTest` order test.
- Live rows: the `Count()` override removed -> red: `WeatherSampleSeedTest` live-rows test.
- DW-249: `ReadingsFixture.DeleteWhere` deletes nothing -> red: `StormWarningTest` ("every test reading is deleted") and `WeatherSampleSeedTest` (no row remains).

**Mutation results (this stage):**
- mutation: `forecast_hours` expands a duration one hour short -> red: `test_weather` ForecastHoursTest (interval hours, a day and hours, offset, null, repeated hour).
- mutation: `readings` drops hours before `data_time` -> red: `test_weather` ReadingsTest ("hours before the fetch are kept") and SeedRecordsTest.
- mutation: `recording` accepts two periods (`len(found) == 0` instead of `!= 1`) -> red: `test_weather` RecordingTest ("no period or two raise").
- mutation: `WINDOW_HOURS = 24` -> red: `test_weather` SeedRecordsTest ("window and uids") and RecordingTest ("a window that cuts the period raises").
- mutation: `SAMPLE_USER_AGENT` gains a contact address -> red: `test_weather` UserAgentTest and `test_weather_tool` RequestsTest.
- mutation: `probe` writes a file -> red: `test_weather_tool` ProbeTest (all three).
- mutation: demo refusal removed -> red: `test_weather_tool` DemoHostTest (environment and `.env`).
- mutation: `WeatherSampleSeed` concrete with `Step = "1"` -> red: `WeatherSampleSeedTest` cannot start (the step 1 install stops on the missing seed file); the order test then never runs, which is red for the class (applied on the stack s78 by replacing the class text, restored from the saved text).
- mutation: the `Count()` override renamed away -> red: `WeatherSampleSeedTest` TestALiveReadingNeverStopsARepeatApply (the repeat Apply stops: 4 records against 3).
- mutation: `ReadingsFixture.DeleteWhere` deletes nothing -> red: `StormWarningTest` ("every test reading is deleted") and `WeatherSampleSeedTest`.
Re-run (patch pass 1): `unittest discover ... -p 'test_weather*.py'` OK (65 tests); `ci/tests/python-unit.test.sh` PASS; `ci/static-checks.sh`, `ci/signature.py print | diff - ci/seams.txt`, the addendum, steps and layers tests all pass; slot A (2026.1) loaded and compiled the five changed classes clean; on the stack s78p the six classes passed forward and in reverse order (method counts 5, 3, 13, 9, 9, 9 = their `Test` methods); `ci/tier.sh 2`: 51 classes, 430 methods, 5 scripts PASS (the first run failed only its install-on-first-attempt check, a "change item did not start" with another lane's stacks running; the second run passed with attempt=1); `static-checks.test.sh`, `release-check.test.sh`, `package-files.test.sh` exit 0; the protected-paths `git diff --stat` is empty and no `RecomputeTest` hunk starts at or before line 120; no `api.weather.gov` under the listed test and CI folders.
The Python mutations ran on scratchpad backups restored with `cp` (diff empty); the class mutations ran on the stack s78 only, never in the repository tree.

Mutation results (patch pass 1; the Python mutants ran in a scratchpad copy of `python/`, `ci/` and the three setting classes, so the repository tree was never touched and `git status --short` and `git diff --stat` were identical before and after; the class mutants ran on the throwaway stack s78p, the real class text loaded again afterwards and the stack's `^OcuDocket.Config` checked equal to its text before the run):
- mutation: `record` writes the two answers before the period check -> red: `test_weather_tool` RecordTest ("no period or two write nothing") and ProbeTest (window case).
- mutation: station fallback, a station that answers 404 is skipped -> red: `test_weather_tool` RequestsTest ("a station that answers 404 stops the tool and the next is not asked").
- mutation: retry count, no retry on 5xx -> red: `test_weather_tool` RequestsTest ("a 500 once is tried again" and "a 500 always stops after three tries").
- mutation: 429 not retried -> red: `test_weather_tool` RequestsTest ("a 429 is tried again").
- mutation: `ROUND_HALF_EVEN` for half up -> red: `test_weather` ForecastHoursTest (rounded half up) and CurrentReadingTest (the current reading), both through 93.545.
- mutation: an offset not converted to UTC -> red: `test_weather` ForecastHoursTest ("an offset is turned into UTC") and BadAnswerTest (start near the end of the calendar).
- mutation: `until` exclusive -> red: `test_weather` ReadingsTest ("until bounds the end only").
- mutation: a null hour filled with a value -> red: `test_weather` ReadingsTest ("a gap ends a run") and ForecastHoursTest ("a null value gives no hour").
- mutation: `Restore` not putting the config back (the Kill and Merge lines removed) -> red: `WeatherSampleSeedTest` TestRestorePutsTheInstallsRecordAndTheReconcilerBack (the marker node stays, the record differs, twice).
- mutation: `SettingsWith` not setting the key (the `%Set` line removed) -> red: `WeatherSampleSeedTest` TestSettingsWithSetsTheKeyItIsGiven ("the key is set to the text").
- mutation: `probe` not running `recording` -> red: `test_weather_tool` ProbeTest ("a period that the window cuts exits 3").
- mutation (patch tests): `Request` built outside the `try` -> red: RequestsTest (bad base); `HTTPException` not caught -> red: RequestsTest (answer cut short); no length check -> red: same; `.part` files not unlinked -> red: RecordTest ("a rename that fails"); percentage range check removed, duration cap removed, `OverflowError` guards removed (`_utc`, `_after`), `updateTime` check removed -> red: one `BadAnswerTest` or `RecordingTest` test each.

**QA stage (2026-12-05):**
- Test files added (QA): `python/tests/test_readings_fixture_use.py` (DW-249 source-text pin: each of the four classes calls `ReadingsFixture` for the helpers it uses and keeps no copy; the fixture asserts nothing); two classes added to `python/tests/test_weather.py` (`PlainTest`, and `RecordingTest.test_a_period_under_way_is_seen_from_its_first_held_hour`, the DW-247 case through `recording`). Run: `cd python && python3 -I -B -m unittest discover -s tests -t . -p 'test_*.py'` finds them; `ci/tests/python-unit.test.sh` PASS (437 tests, 431 + 6).
- mutation (QA): `readings` drops the hours before `data_time` -> red: `test_weather` RecordingTest `test_a_period_under_way_is_seen_from_its_first_held_hour` (error, no period) and five `ReadingsTest`/`SeedRecordsTest` tests.
- mutation (QA): `plain` uses `str` instead of `format(..., "f")` -> red: `test_weather` PlainTest (100.00, 90.00) and `test_the_readings_file_writes_a_whole_percentage_without_an_exponent`.
- mutation (QA): `RecomputeTest` keeps its own `DeleteWhere` -> red: `test_readings_fixture_use` `test_no_class_keeps_a_copy_of_a_helper` [Flow/RecomputeTest.cls]; `LotsTest` loads its context by hand -> red: the same test and `test_each_class_calls_the_fixture_for_the_helpers_it_uses` [Api/LotsTest.cls] (DW-249 AC).
- mutation (QA, re-demonstrated): `recording` accepts two periods -> red: `test_weather` RecordingTest ("no period or two raise"); demo refusal removed -> red: `test_weather_tool` DemoHostTest (both); the period check skipped in `record` -> red: RecordTest ("no period or two write nothing", both) and ProbeTest (window case); the `Count()` override renamed away (loaded on the throwaway stack from a stream, then the repository text loaded back) -> red: `WeatherSampleSeedTest` `TestALiveReadingNeverStopsARepeatApply` ("the probe still counts 3", the repeat Apply stops at 4 records against 3).
- Repository tree: each Python or class mutation ran on the working file with a scratchpad backup, restored with `cp`; `cmp` against the backup and `git status --short` were identical afterwards.
- Throwaway stack `qa78` (`ci/stack.sh up --name qa78`, attempt=1; taken down, `ci/stack.sh ls` empty): `WeatherSampleSeedTest` (5 methods), `StormWarningTest` (3), `LotsTest` (13), `RecomputeTest` (9) each passed forward, then `LotsTest`, `StormWarningTest`, `WeatherSampleSeedTest` again after `RecomputeTest` (reverse order): all green, method counts equal to the `Test` methods.

**Code review stage (2026-12-05):**
- Runs after the review patches: `unittest discover ... -p 'test_weather*.py'` OK (`test_weather` 41, `test_weather_tool` 32); `test_readings_fixture_use` 4 OK; `ci/tests/python-unit.test.sh` PASS (443 tests); `ci/static-checks.sh` exit 0 (clock check included); `ci/signature.py print | diff - ci/seams.txt` empty; `ci/tests/addendum.test.sh`, `steps.test.sh`, `layers.test.sh`, `static-checks.test.sh`, `release-check.test.sh`, `package-files.test.sh` exit 0; no `api.weather.gov` under the test and CI folders; no `formatdate` or other clock read under `python/tests`. Slot A (`ocudocket-slot-a`, IRIS 2026.1 Build 234U), namespace SC, compile only: `IssueKpiFixture`, `ReadingsFixture`, `WeatherSampleSeedTest`, `WeatherSampleSeed` loaded and compiled clean. Throwaway stack `cr78` (`ci/stack.sh up --name cr78`, attempt=1; taken down, `ci/stack.sh ls` lists no `cr78`): `WeatherSampleSeedTest` (5 of 5), `StormWarningTest` (3 of 3), then `WeatherSampleSeedTest` again (5 of 5), all green, the install's step list `0` after each.
- mutation (cr): `ReadingsFixture.Restore` without its `IssueKpiFixture.UnloadHeads()` call (applied on the stack through the method definition, never in the repository) -> red: `WeatherSampleSeedTest` `TestRestorePutsTheInstallsRecordAndTheReconcilerBack` (the marker node stays, the record differs twice, the next `StepOne` is refused). The repository text was loaded back; the mutant run's marker node was removed and the class ran green (5 of 5).
- mutation (cr): `_load` without `RecursionError` -> red: `test_weather` BadAnswerTest `test_an_answer_nested_too_deep_is_refused` and `test_weather_tool` RequestsTest `test_an_answer_nested_too_deep_exits_4_with_no_traceback`; `ci/weather.py` `parsed()` without `RecursionError` -> red: the same tool test.
- mutation (cr): `_DURATION` back to `\d` -> red: `test_weather` ForecastHoursTest `test_what_is_refused_is_named` (the other script's digits).
- mutation (cr): `env_demo` takes the first matching line, or keeps the quotes -> red: `test_weather_tool` DemoHostTest `test_the_env_file_is_read_as_install_sh_reads_it`.
- mutation (cr): the `updateTime` check moved before the period decision -> red: `test_weather` RecordingTest `test_a_forecast_with_no_update_time_and_no_period_or_two_is_no_single_period`; `run()` without its `except ValueError` around `recording` -> red: `test_weather_tool` RecordTest `test_one_period_with_no_update_time_exits_4_and_writes_nothing`.
- mutation (cr): `ReadingsFixture.Restore` merging its own saved copy again -> red: `test_readings_fixture_use` `test_step_one_and_restore_use_the_issue_kpi_fixtures_saved_copy`.
- The Python mutants ran on a scratchpad copy of `python/`, `ci/weather.py` and the classes they read, restored from pristine copies (byte-compared); `git status --short` and `git diff --stat` of the repository were identical before and after.

## Auto Run Result

Status: done
Blocking condition: none

**Implemented.** The NWS reader `python/ocudocket_io/weather.py` (forecast and observation to hourly humidity, the current reading, reading rows, the "exactly one period" recording decision through `storm_warning.detect`), the host tool `ci/weather.py` (`probe`, `record`; exit codes 0, 2, 3, 4, 5; demo-host refusal), the abstract `WeatherSampleSeed` declaration, the `ReadingsFixture` test helper (DW-249, three test classes moved onto it) and addendum row E-136. No test calls the real service; nothing was written under `data/` or `expected/`.

**Files changed.**
- `python/ocudocket_io/weather.py` (new): the reader.
- `ci/weather.py` (new): the recording tool.
- `python/tests/test_weather.py`, `python/tests/test_weather_tool.py` (new): tier 1, 65 tests with the loopback stand-in.
- `src/OcuDocket/Ops/WeatherSampleSeed.cls` (new): abstract, no `Step`, `Count()` per `Source`.
- `src/OcuDocket/Test/Product/ReadingsFixture.cls`, `src/OcuDocket/Test/Ops/WeatherSampleSeedTest.cls` (new): helper and tier 2 test.
- `src/OcuDocket/Test/Rules/StormWarningTest.cls`, `src/OcuDocket/Test/Api/LotsTest.cls`, `src/OcuDocket/Test/Flow/RecomputeTest.cls` (lines 277 and 290 only): DW-249.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md`: E-136.
- Footprint extensions (none contended): all of the above outside `python/ocudocket_io/weather*`.

**Review.** Four layers, 35 findings in the triage log: 0 high, 5 medium (all patched), 28 low (9 patched, 1 deferred, 18 rejected with reasons), 2 maybe-false (1 deferred, 1 rejected). Patched: exceptions beyond `ValueError` in the reader, `HTTPException`/bad base/write failure in the tool, `probe` agreeing with `record`, teardown order and `StepOne`/`Restore` pinning, `Count()` error text, new tests and 20 mutation lines. Deferred (frontmatter): the seed-off test's weakness until Story 7.1's real file; a partial-seed plus live-row case in `SeedDeclaration.Inspect`.

**Follow-up review recommended: true.** Five medium entries were patched on a first pass; the unverified risk is the teardown and `StepOne`/`Restore` changes in the tier 2 test classes and `probe` now calling `recording`; they were re-verified on a throwaway stack (six classes in both orders, `ci/tier.sh 2` 430 methods PASS) but not independently re-reviewed.

**Verification.** `test_weather*` 65 OK; `python-unit.test.sh` PASS (431); `static-checks.sh`, seams diff, addendum/steps/layers tests exit 0; slot A compile clean; stack runs and tier 2 as above; protected-path diff empty; no `RecomputeTest` hunk at or before line 120; no `api.weather.gov` in tests or CI.

**Residual risks.** The live NWS shape is as measured at planning only (Design Notes); the first real `record` is Story 7.1's. Values for the planner (U-85 deadline 2026-12-09T12:00Z): `ci/weather.py probe` exits 3 until one humid period exists.
