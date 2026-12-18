---
title: "Story 7.4: Show humidity on its tile with its source and time, live, stale or recorded"
type: 'feature'
created: '2026-12-05'
status: 'done'
baseline_revision: 'f4b50312addef317d25a7f34d75c6bf3bb519ada'
baseline_commit: 'f4b50312addef317d25a7f34d75c6bf3bb519ada'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred:
  - summary: >-
      HumidityFiguresTest and HumidityTest assert or assume a readings table with no row of the weather source or the recorded sample.
    evidence: |-
      TestTheTableStartsWithNoRowOfTheTwoSources asserts an empty table and the fixed 2026-12 dates must be the newest rows of their source; Story 7.2's recorded-sample install, or any leftover row, turns them red. Today's stack has no such rows (full tier 2 passed).
    location: >-
      src/OcuDocket/Test/Product/HumidityFiguresTest.cls
    severity: medium
---

<intent-contract>

## Intent

**Problem:** Task 3's humidity has no KPI, no cube, no figures on Sam's screen: `GET /v1/humidity` answers `not-built`, and nothing tells Sam whether a humidity figure is live, stale or recorded, or when its data is from.

**Approach:** Generate the cube `OcuDocketHumidity` over `OcuHumidityReading` at install from a declaration (no source file in `OcuDocket.BI`), declare the KPI `OcuHumidity` (grid place 7) over it, serve `GET /v1/humidity` (live, peak, stale, recorded) from that KPI's values read through the one KPI reader plus the rows they came from, and show it in the KPI grid as the humidity tile: last, on a row of its own, in one of three states. Prove it with tier 2 tests, gallery component tests in light and dark, a Chromium test on a stack whose outbound network is cut, and this epic's README part checked against the catalog.

## Boundaries & Constraints

**Always:**
- Figure rule, worked from the stored rows only, never the clock (`HumidityFigures.FigureOf`, used by the cube's source expression and by the area): for each source, **now** is its `current` row with the newest `dataTime` (tie: the newest `readingHour`); **ahead** is a `forecast` row of that source's newest forecast fetch (`dataTime` = the newest `dataTime` of its forecast rows) whose `readingHour` is at or after that `dataTime` cut to the hour. Every other row is **other**. Members: `live-now`, `live-ahead` (source `weather-source`), `recorded-now`, `recorded-ahead` (`recorded-sample`), `other`.
- KPI `OcuHumidity`: raw, measure `Humidity` (MAX of `humidity`), one dimension `Figure` over that level; its one read is the expanded read. Every figure is `Formatter.Humidity` text (whole percent) with the KPI's raw value.
- `GET /v1/humidity` `data`: `live` = the `live-now` reading; `recorded` = the `recorded-now` reading; `peak` = the `-ahead` reading of the shown source (`weather-source` when `live` is not null, else `recorded-sample`); `stale` = `live` is not null and `Reconcile.Elapsed(live.dataTime, Clock.Now())` >= 10800; `warnings` = `[]` (Story 7.2 fills it). A reading's `humidity` is the KPI member's figure; `at` is its row's `readingHour` (for a peak: the earliest such hour holding that value); `dataTime` is its row's `dataTime`; `source` its source. A member with no value, or whose row is not found, is `null`.
- Recorded data never shows "now"; the stale state never shows "now"; the recorded sample shows only when there is no live reading (U-87). A failed fetch leaves the last good live reading, which turns stale at 3 hours.
- No value never fails a call: a KPI the product answers with no value, or a declaration whose cube class is not compiled (step switched on without the install's declarations), gives the catalog's no-value figure and `null` readings; `Api/Kpi.cls` is unchanged (U-78).
- Every sentence and label from the new catalog `OcuDocket.Text.Humidity` (prefix `humidity`); the screen formats no figure and no date (clock times through `ocu-clock-time`).
- Tests write and remove their own rows (`WeatherSampleSeed` is abstract until Story 7.2); no automated test calls the real weather service.

**Never:**
- A file under `src/OcuDocket/BI/**` or any other contended path (common.md list); an edit of `Api/Kpi.cls`, `contract/**`, `Flow/**`, `data/**`, `expected/**`, `release/steps`, `README.md`.
- A shipped cube, a KPI defined as a percentage, a clock read in the cube or its rule, a new configuration value, a new image or npm dependency.
- Story 7.2's warning part, Story 7.5's task check, guide step or `task-check` route (`/v1/humidity/task-check` stays `not-built`).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Live | `weather-source` current row, data 1 h ago; forecast rows | `live` set, `stale` false, `peak` = live peak; tile: "{v}" "now", "Forecast peak: {v}", Peak and Weather source fields | No error |
| Stale edge | Same data, testOffset so 3 h 0 s / 2 h 59 min 59 s have passed | `stale` true / false; tile: "Last reading: {v}", Weather source field, warning "stale" pill, no "now", no peak line | No error |
| Recorded only | Only `recorded-sample` rows | `live` null, `stale` false, `recorded` and `peak` from the sample; tile: "The weather source has not answered yet.", "Recorded sample: {v}", neutral "recorded" pill, Recorded field | No error |
| Both | Live and recorded rows | `live` and `recorded` both served; tile shows the live state; recorded rows unchanged | No error |
| Nothing | No rows | All three readings null, `stale` false; tile: only "The weather source has not answered yet."; `/v1/kpis` tile figure is the no-value text | No error |
| Two fetches | Current rows at fetch A and later fetch B; forecast rows of A and B | `live` from B; `peak` only from B's rows at or after B's hour | No error |
| No current in newest | Fetch B wrote forecast rows only | `live` keeps A's current row with A's `dataTime` | No error |
| Failed fetch | A good fetch, then a failed feed | `live` keeps its value and time; stale once 3 h pass | No error |
| Not applied | Step 1 switched on, declarations never run | `/v1/kpis` lists the tile with the no-value figure and answers 200; `/v1/humidity` all null | Never `internal` |
| Product no value | KPI read answers 500 | No-value figure, null readings | Never `internal` |

</intent-contract>

## Code Map

- `src/OcuDocket/Api/Humidity.cls` -- `Prefix` humidity, `Step` 1; both routes call `Area.NotBuilt`. `/` becomes a method; `/task-check` stays NotBuilt.
- `src/OcuDocket/Api/Area.cls` -- `Context()` L30, `Reply(data)` L42 (envelope), `NotBuilt()` L81. `Api/Lots.cls`: payload pattern, SQL with `%ExecDirectNoPriv`, `Formatter.Figure`.
- `src/OcuDocket/Api/Kpi.cls` -- READ ONLY (U-78). `Declarations` L83 (GridPlace order; only declarations with `KpiName`), `Gather` L113 (one `KpiGate.Read`; throws `internal` on a failed read), `List` calls each declaration's `Answer(values, context)`.
- `src/OcuDocket/Ops/KpiDeclaration.cls` -- parameters L17-L57; overridable `Reads` L152, `Answer` L165, `Figure` L214; base `Figure` throws `internal` for a non-share KPI with no value (L218); `Members` L254 reads `values.%Get(name_"|"_dim)` (an object `{"noValue":true}` gives no members); `Say` L284; `HasText` L290.
- `src/OcuDocket/Ops/CubeDeclaration.cls` -- `Apply` L25: `MakeHeadCube` when `HeadObject` is set, then `GrantListing` (needs a listing in the cube). `Ops/OcuHumidPeriodCube.cls`: the declaration form to copy.
- `src/OcuDocket/Product/Cubes.cls` -- XData `HeadCubeSource` L19 (placeholders `@CLASS@ @CUBE@ @OBJECT@ @COUNT@`), `MakeHeadCube` L62 (refuses a class outside `OcuDocket.BI.`; no recompile on same text), `HeadCubeText` L76, `Build` L99 (the one build). Seams pinned: `ci/seams.txt` L237 (`Build`), L25-L28 (`CubeDeclaration`).
- `src/OcuDocket/Flow/Recompute.cls` -- READ ONLY. `BuildOwnCubes` L85 builds every loaded cube declaration with `OverCandidates` 0 in every recompute, feed commands included (with the 20005 retry): AC 1's rebuild needs no Flow edit.
- `src/OcuDocket/Product/KpiGate.cls` `Read(reads, .values, timeout=30)` L15 -- the one KPI read path for the area (U-54). `Product/Kpis.cls` `Read` L72: 500 -> `{"noValue":true}`; any other failure (a missing definition's 404) is an error.
- `src/OcuDocket/Ops/OcuHumidityReadingObject.cls` -- table `SC_Data.OcuHumidityReading`: `uid`, `source`, `readingHour`, `humidity` (scale 2), `readingType` (`current`/`forecast`), `dataTime` (20-character UTC text).
- `src/OcuDocket/Text/Formatter.cls` `Humidity(text)` L74 ("87%"), `Figure(text, value)` L101. `Text/Kpis.cls`: catalog form; `ci/catalogs.py check` lint (key `<prefix>.<thing>.<part>`, no clock time, banned words).
- `src/OcuDocket/Core/Clock.cls` `Now()` (honors `^OcuDocket.Clock("testOffset")`); `Flow/Reconcile.cls` `Elapsed(from, to)` L301 (no clock read). `ci/clock.py`: an Api class may call `Clock.Now()` (Api/Status does); BI and Rules may not.
- `ci/layers.py` rule (c) -- only `Product/` and `Test/Product/` may name `sourceClass="SC.`, so the cube template lives in `Product/Cubes.cls`.
- `src/OcuDocket/Test/Product/ReadingsFixture.cls` -- `StepOne`/`Restore`, `MakeReading(uid, source, hour, humidity, type, dataTime)` L69, `DeleteWhere` L77, `Mark`/`DeleteSince` L126-L135. `Flow/Gate.cls` `Send`; a `Flow.Feed` command with outcome `no-answer` and no rows runs a recompute (Story 7.3).
- `web/src/app/kpi/` -- `kpi-hooks.ts` (`KPI_CHANGED`, `KPI_TILE_PARTS` root tokens, empty defaults); `grid-spans.ts` `gridSpans(wide)` (3 columns; last tile widens to its row's end); `kpi-grid.component.ts` L30-L33 (`listKpis`, wide = has `rows`); `kpi-tile.component.html` (rows or figure line, then setting, part, Definition `ocu-in-place`); `kpi.spec.ts` (Vitest: spans L111, tile L297, parts override L289).
- `web/src/app/shell/` -- `app.config.ts` (`provideGuide()` precedent), `clock-time.component.ts` (`ocu-clock-time` label over instant), `status-pill.component.ts` (tones `neutral`, `warning`), `versioned-load.ts`, `shell-api.ts`; generated `getHumidity()` and `Humidity`/`Reading` types (`web/src/generated/api.ts`, generated, never committed).
- `web/tools/gen-areas.mjs` -- a folder of `web/src/app/` without `area.ts` (and without routes/guide) is skipped, so `web/src/app/humidity/` adds no area (Story 7.5 adds its `area.ts`).
- `web/components/kpi-tiles.spec.ts`, `components/stub.ts`, `components/answers.ts`, `src/app/kpi/gallery/kpi-harness.ts`, `src/app/shell/gallery/main.ts` -- gallery harness `?kpi`, stubbed answers through `page.route`, light/dark loop with `designTokens()` and `contrastOf`.
- `web/browser/stack.ts` (`session`, `readSteps`/`writeSteps`, `signIn`; specs skip without `OCD_SCREEN_STACK`), `web/browser/kpi-tiles.spec.ts` (writes steps `0 1` without running declarations; asserts spans "3, 2 and 1 while the test KPIs are served alone").
- `ci/install-tier/screen.sh` L212-L279 -- how a stack browser spec runs (env `OCD_SCREEN_*`, exit 0, none skipped, password scrubbed); `ci/install-tier.sh` mode dispatch L66; `ci/install-tier/default.sh` L97-L100 runs every browser spec with no stack named.
- `ci/stack.sh` -- `up --env OCUDOCKET_...` (repeatable), `session`, `down`; compose service `iris`; `ci/tests/stack-sh.test.sh`, `ci/tests/install-tier-cli.test.sh` pin usage.
- `.github/workflows/ci.yml` L193-L237 -- `install-probes`, `timeout-minutes: 38`, already installs Chromium.
- `ci/readme.py` -- `<!-- definition: <owner> <key> -->text<!-- /definition -->`, owner must be a plug-in id or `step-<n>-engine`, skipped while its step is off in `release/steps`; `ci/tests/readme.test.sh` copies the tree to a scratch root to test.
- Measured by the plan stage (2026-12-05, this Mac, a throwaway container `ocd-plan74-netprobe` of the contest image, removed): the image has `/usr/sbin/ip`; `docker run --rm --user 0 --cap-add NET_ADMIN --network container:<id> --entrypoint ip <image> route del default` left the published port answering 200 from the host while a connect to a public address failed with `Errno 101 Network is unreachable` and DNS failed. On a Linux runner the same is inference.
- Recorded sample (read, not restated): `data/weather-sample-readings.json` row 0 is the `current` row; 79 forecast rows share its `dataTime`.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Product/Cubes.cls` -- add XData `HumidityCubeSource` (cube `@CUBE@` over `SC.Data.@OBJECT@`, `DependsOn`, count measure `Readings`, measure `Humidity` MAX of `humidity` number scale 2, dimensions `Source` (source) and `Figure` (sourceExpression `##class(OcuDocket.Product.HumidityFigures).FigureOf(%source.source,%source.readingType,%source.readingHour,%source.dataTime)`), listing `Readings` of uid, source, readingType, readingHour, humidity, dataTime); factor `MakeHeadCube`'s body into `MakeCube(cubeClass, template, objectName)` (`HeadCubeText` takes the template), `MakeHeadCube` calls it with `HeadCubeSource` -- one generator (Rule 2).
- `src/OcuDocket/Ops/CubeDeclaration.cls` -- new parameter `Template` (default `HeadCubeSource`): `Apply` generates through `MakeCube(CubeClass, Template, object of HeadObject)`; doc says HeadObject is the object the generated cube is over.
- `src/OcuDocket/Product/HumidityFigures.cls` (new) -- the figure rule of the Always block: `FigureOf(...)` (member name), `Newest(source, type)` (SQL, no clock), `Reading(member, value, Output reading)` (the row of a member's value: `at`, `dataTime`, `source`; earliest hour for `-ahead`); constants for the five members.
- `src/OcuDocket/Ops/OcuHumidityReadingCube.cls` (new) -- `Step` 1, `CubeClass` `OcuDocket.BI.OcuDocketHumidity`, `OverCandidates` 0, `HeadObject` `OcuDocket.Ops.OcuHumidityReadingObject`, `Template` `HumidityCubeSource`.
- `src/OcuDocket/Ops/HumidityKpi.cls` (new) -- `KpiDeclaration`: `Step` 1, `KpiName` `OcuHumidity`, `CubeName` `OcuDocketHumidity`, `Measure` `Humidity`, `DimensionName` `Figure`, `DimensionLevel` `[Figure].[H1].[Figure]`, `CatalogKeys` `humidity.kpi`, `GridPlace` 7, no `Task`; overrides: `Applied()` (cube class compiled), `Reads` (only the expanded read, none when not applied), `Values(values)` (member -> raw value), `Answer` (no rows; figure = `live-now`, else `recorded-now`, else no-value figure `humidity.kpi.no-value` with value ""; units, definition from the catalog).
- `src/OcuDocket/Text/Humidity.cls` (new catalog, `Step` 1) -- entries: `humidity.kpi.name` "Humidity", `.units` "relative humidity", `.no-value` "No reading yet.", `.counted` "The relative humidity of the newest reading from the weather source, and the highest relative humidity its newest forecast gives for the hours from the time of its data on. With no reading from the weather source, the same two figures of the recorded sample.", `.against` "The time of the data, shown with each figure: the time of the newest fetch from the weather source, or the time the sample was recorded. The figures from the weather source are marked stale when their data is 3 hours old or more.", `.left-out` "Forecast hours before the time of the data and those of earlier forecasts, and the air inside the warehouse: the data is for outdoor air."; tile: `humidity.tile.now` "now", `.forecast-peak` "Forecast peak: {value}", `.peak` "Peak", `.weather-source` "Weather source", `.last-reading` "Last reading: {value}", `.stale` "stale", `.no-live` "The weather source has not answered yet.", `.recorded-sample` "Recorded sample: {value}", `.recorded` "recorded", `.recorded-at` "Recorded". Wording changes only to pass `ci/catalogs.py check`.
- `src/OcuDocket/Api/Humidity.cls` -- `/` calls `Read`: one `KpiGate.Read` of `HumidityKpi.Reads()` (none when not applied), the Always block's payload through `HumidityFigures.Reading` and `Formatter`, `Parameter StaleSeconds = 10800`, one `Clock.Now()` read; a failed gate read throws `internal`; `/task-check` stays NotBuilt; header doc updated.
- `src/OcuDocket/Test/Product/HumidityFiguresTest.cls` (new, tier 2) -- `FigureOf` over written rows (each matrix row's member assignment, the hour cut, ties, two sources); the generated cube: class exists after `Apply`, a repeat compiles nothing, a feed recompute builds it with one fact per row; `GrantListing` passed; `MakeHeadCube` unchanged for `OcuHumidPeriodCube`.
- `src/OcuDocket/Test/Api/HumidityTest.cls` (new, tier 2) -- `ReadingsFixture.StepOne`, own rows (uids `zz74-*`), cube rebuilt by a `no-answer` `Flow.Feed` through `Gate.Send`; every matrix row through a router dispatch of `GET /v1/humidity` (envelope, fields, figures equal the KPI values from `KpiGate.Read`, stale edge by `testOffset`, recorded rows unchanged); `GET /v1/kpis` holds `OcuHumidity` at its place with the same figure and the three definition terms; not applied (a test subclass naming an absent cube class) and product no value give no-value, never `internal`; cleanup by mark (rows, feed events), `Restore`, testOffset killed.
- `src/OcuDocket/Test/Api/StepOneAreasTest.cls`, `ci/tier2/step-one.test.sh`, `ci/tests/contract-step-one.test.sh` -- `/v1/humidity` answers 200 and validates against `getHumidity`; `/v1/humidity/task-check` stays 501 / NotBuilt.
- `web/src/app/kpi/kpi-hooks.ts` -- new root token `KPI_TILE_BODIES: ReadonlyMap<string, {component: Type<unknown>; fullRow: boolean}>` (empty default): a component shown in place of the tile's figure line and rows, input `kpi`.
- `web/src/app/kpi/grid-spans.ts` -- `gridSpans(wide, full = [])`: a full tile starts its own row (the tile before widens to its row's end) and spans 3; existing results unchanged when no tile is full.
- `web/src/app/kpi/kpi-grid.component.ts`, `kpi-tile.component.{ts,html}` -- the grid passes each tile's body and full flag; the tile renders the body in place of rows and figure line; setting, part and Definition unchanged.
- `web/src/app/humidity/humidity-tile.component.{ts,html,css}` (new, `ocu-humidity-tile`) -- loads `getHumidity()` through `versionedLoad`; live: figure text + "now", "Forecast peak: {value}" with `ocu-clock-time` Peak (`peak.at`) when peak is set, `ocu-clock-time` Weather source (`live.dataTime`); stale: "Last reading: {value}" + warning pill "stale", Weather source field; no live: muted "The weather source has not answered yet.", then, when `recorded` is set, "Recorded sample: {value}" + neutral pill "recorded" and the Recorded field (`recorded.dataTime`); load failure: the shell's failure notice; tokens and type styles as DESIGN's tile.
- `web/src/app/humidity/provide-humidity-tile.ts` (new) + `web/src/app/shell/app.config.ts` -- `provideHumidityTile()` provides `KPI_TILE_BODIES` with `OcuHumidity` -> the component, `fullRow: true`; added beside `provideGuide()`.
- `web/src/app/kpi/kpi.spec.ts`, `web/src/app/humidity/humidity-tile.spec.ts` (new, Vitest) -- spans with a full tile (7-tile step 1 plan: humidity last on its own row; 8-tile plan), body replaces figure line, each tile state and the nothing case, no "now" for stale or recorded.
- `web/src/app/kpi/gallery/kpi-harness.ts`, `web/components/answers.ts`, `web/components/humidity-tile.spec.ts` (new) -- the `?kpi` harness provides the humidity body; stubbed `/v1/kpis` (7 step 1 tiles, humidity last) and `/v1/humidity` per state; for light and dark: texts, pill tones, field labels, no "now" where barred, the tile spans the 3 columns, contrast; keep `kpi-tiles.spec.ts` green (update its stubs if they use `OcuHumidity`).
- `ci/stack.sh` + `ci/tests/stack-sh.test.sh` -- new `cut [--name N | --dir DIR]`: deletes the default route of the stack's `iris` container's network namespace with a one-off helper of the container's own image (as measured), then proves it: a connect from inside to a public address fails with "Network is unreachable" and the web port still answers; prints `cut=1`; refuses a missing stack; `reload` and `down` need nothing extra. Usage line and test cases.
- `ci/install-tier/offline.sh` (new) + `ci/install-tier.sh` + `ci/tests/install-tier-cli.test.sh` -- mode `--offline`: `ci/stack.sh up --name off$$ --from <tree> --env OCUDOCKET_STEPS=1 --env OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid --env OCUDOCKET_WEATHER_MINUTES=1`, `ci/stack.sh cut`, `web/browser/humidity.spec.ts` in Chromium (exit 0, none skipped, password scrubbed), `down` in a trap; prints `offline_seconds=`.
- `web/browser/humidity.spec.ts` (new; skips without `OCD_SCREEN_STACK`) -- records every request; waits (up to 120 s) for a failed feed event; when no `recorded-sample` row exists writes the committed sample's rows from `data/weather-sample-readings.json` (uids recorded) through `ci/stack.sh session` and `ReadingsFixture.MakeReading`; signs in; waits for `/v1/humidity` `recorded` (the feed's recompute builds the cube); asserts: the humidity tile is last and spans 3 columns, the no-live state text for text with the API, the API's recorded value and `dataTime` equal the committed current row, no failure notice anywhere on the home view, no console error, no response >= 400 after sign-in, no request to another origin; removes the rows it wrote.
- `web/browser/kpi-tiles.spec.ts` -- the test KPIs are now served beside `OcuHumidity` (place 7, first, full row): update the expected tiles and spans; keep its other assertions.
- `.github/workflows/ci.yml` -- `install-probes`: step `bash ci/install-tier.sh --tree "$TREE" --offline`; raise `timeout-minutes` by twice the measured local minutes of the case, rounded up (inference: hosted runners are slower), and state the measurement in the job's comment.
- `docs/readme/53-humidity.md` (new) -- "## The humidity KPI", one sentence naming the tile, then "What is counted", "Against which date", "What is left out", each followed by its catalog text inside `<!-- definition: storm-warning humidity.kpi.<term> -->...<!-- /definition -->`.
- `ci/tests/readme.test.sh` -- with `release/steps` holding 1 in the scratch root, the three humidity definitions are compared (count +3) and a changed word fails.

**Acceptance Criteria:**
- Given step 1 on and the declarations run, when a feed command or any recompute runs, then `OcuDocket.BI.OcuDocketHumidity` (generated, no source file) is rebuilt by the change item, no shipped cube is used, and the tile's figure equals the `OcuHumidity` value read through `KpiGate` (tier 2).
- Given the `Humidity` area, when `GET /v1/humidity` is read, then each reading carries its source, `at` and `dataTime` as instants, `stale` follows the 3-hour edge from the one clock method, and with no live reading `live` is null and `recorded` holds the sample's figure and recorded time (tier 2; matrix rows).
- Given the home view with the humidity tile last and on a row of its own, when the live, stale or no-live state applies, then the tile shows exactly that state's lines, pills and fields, and never "now" for stale or recorded data (Vitest and gallery, light and dark).
- Given the tile's "Definition", when opened, then the three terms of `humidity.kpi` show (gallery and Chromium).
- Given a stack installed with step 1 whose outbound network is cut, when the Chromium test opens the screen, then every part loads with no error and no other-origin request, and the tile shows the no-live state with the committed sample's figure (`--offline`, A-6).
- Given `docs/readme/53-humidity.md`, when the README check runs with step 1 on, then its three definitions equal the catalog's words (FR-28).

### Review Findings

Code review 2026-12-05 (full-opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 54 rows (51 from the layers, 3 from the lead's points), 19 entries: high 0, medium 3, low 16; 12 patched in the pass, 7 closed or deferred through the ledger, 30 rows rejected). Rule 3: met (tier 2 router dispatch, `ci/tier2/step-one.test.sh` over HTTP, Chromium on a real stack). Rule 6: AD-1, AD-3, AD-4, AD-5, AD-14, AD-15, AD-20, AD-22 and AD-23 hold; the Conventions row on `ci/seams.txt` is escalated (DW-276). Rule 1: the Integration AC is present. Lead's points: the network cut is low risk on a Linux runner (the kernel side was measured in Docker Desktop's Linux VM, the proof fails loudly, and the weather address never resolves); the 43-minute cap rests on one local measurement, is spec-bound and leaves about 18 minutes over the expected hosted time (inference; DW-250 occurrence); the E-126 caps line was stale and is fixed with `ci/tests/addendum.test.sh` green; `ci/seams.txt` is DW-276.

- [x] [Review][Patch] (medium; fix-risk low) No test checked a filled `/v1/humidity` reading against the contract's shape: four keys, the figure's text and value as JSON strings, `stale` a boolean, the tile's figure value a string; a number in place of a string passed every test (verification-gap) [src/OcuDocket/Test/Api/HumidityTest.cls:236]
- [x] [Review][Patch] (low; fix-risk low) The area formatted a reading's figure with its own copy of the declaration's `Humidity`; it now calls the declaration's (acceptance-auditor, Rule 2) [src/OcuDocket/Api/Humidity.cls:84]
- [x] [Review][Patch] (low; fix-risk low) The `CubeDeclaration` header still said every generated cube is a head cube with OverCandidates 1, made by `MakeHeadCube` (acceptance-auditor + verification-gap) [src/OcuDocket/Ops/CubeDeclaration.cls:4]
- [x] [Review][Patch] (low; fix-risk low) `ci/stack.sh cut`'s doc said the cut lasts until the container is recreated; a restart (`restart: unless-stopped`) also gives it a new network namespace (blind-hunter + edge-case-hunter) [ci/stack.sh:43]
- [x] [Review][Patch] (low; fix-risk low) The readme test pinned line 11 of the live humidity part, which Story 7.5 will extend (blind-hunter) [ci/tests/readme.test.sh:169]
- [x] [Review][Patch] (low; fix-risk low) The contract-step-one pin "has no method of its own" could no longer run for any area class: deleted (edge-case-hunter) [ci/tests/contract-step-one.test.sh:110]
- [x] [Review][Patch] (low; fix-risk low) `humidity.spec.ts` compared the tile with the last `/v1/humidity` answer, which could be the test's own poll, and its "the page read the call" check could not fail; it now reads the tile's own response after the reload (verification-gap + edge-case-hunter) [web/browser/humidity.spec.ts:151]
- [x] [Review][Patch] (low; fix-risk low) `kpi-tiles.spec.ts` dropped every `/v1/humidity` call from its request checks, so an extra humidity call per state change would pass; it now counts them and asserts one more per state change (verification-gap) [web/browser/kpi-tiles.spec.ts:286]
- [x] [Review][Patch] (low; fix-risk low) The GridPlace pin's mutation line said "fails by construction" and was never observed; observed red and rewritten in `## Verification` (verification-gap, Rule 19) [spec ## Verification]
- [x] [Review][Patch] (low; fix-risk low) AC 1's clause "the tile's figure equals the `OcuHumidity` value read through `KpiGate`" had no mutation line; observed red and written (verification-gap, Rule 19) [spec ## Verification]
- [x] [Review][Patch] (low; fix-risk low) Addendum E-126 still said "Caps now in force: ... `install-probes` 38"; now 43, with its basis, and the pin in `ci/tests/addendum.test.sh` follows (lead's point) [_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md:244]
- [x] [Review][Patch] (low; fix-risk low) The facts the Verification asked to record "in the addendum as an E-row" were only in this spec: added as E-139 (reviewer) [_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md:254]
- [x] [Review][Defer] (medium; fix-risk med) `ci/seams.txt` gains the stack seam line `cut`, and the Stacks row does not list `cut`, against the Conventions row "only a contract story edits `ci/seams.txt`" (acceptance-auditor) [ci/seams.txt:310] -- deferred: DW-276 escalated (owner burndown): ratify as DW-195 was under U-71 and add `cut` to the Stacks row (Rule 20); the spec required the usage line, which the seam pins
- [x] [Review][Defer] (medium if true, unverified) A KPI read during the full `%BuildCube` of a recompute may answer no value and turn the tile to the no-reading state until the next version move (edge-case-hunter) [src/OcuDocket/Product/Cubes.cls:136] -- deferred: DW-277 routed burndown; settle by reading the KPI in a loop on a stack while a recompute builds
- [x] [Review][Defer] (low) `Recompute.BuildCubes` throws CLASS DOES NOT EXIST at the humidity cube when step 1 is switched on by configuration before its declarations ran (edge-case-hunter) [src/OcuDocket/Flow/Recompute.cls:100] -- deferred: DW-278 wontfix-theoretical; no path sends a recompute in that state today, and Flow is not granted to this story
- [x] [Review][Defer] (low) The tile's peak and the storm warning each pick the newest forecast fetch in their own code, with no agreement test (acceptance-auditor, AD-21 (b)) [src/OcuDocket/Product/HumidityFigures.cls:94] -- deferred: DW-279 wontfix-accepted, reopen_if the warning's dataTime and the peak's differ for the same rows
- [x] [Review][Defer] (low) The cube build runs one unindexed TOP 1 query per row, so its time grows with the square of the readings; rows grow only with a configured weather source on a never-reset instance (blind-hunter + edge-case-hunter) [src/OcuDocket/Product/HumidityFigures.cls:46] -- deferred: DW-259 occurrence (no retention, escalated)
- [x] [Review][Defer] (low) `install-probes` at 43 is below what the Story 3.5 rule gives with run 47484685325 and the offline case (about 47, inference) (lead's point) [.github/workflows/ci.yml:202] -- by-design: the spec sets the raise rule (twice the local minutes); DW-250 occurrence
- [x] [Review][Defer] (low) `HumidityFiguresTest`'s empty-table test sorts after the rule tests, so it guards nothing; every class assumes no earlier rows (edge-case-hunter + verification-gap) [src/OcuDocket/Test/Product/HumidityFiguresTest.cls:119] -- deferred: DW-271 occurrence (routed to 7.2)

Rejected (30 rows):
- `false` (blind-hunter) the "8-tile plan" grid test checks a layout that cannot occur -- grid places put humidity at 7 and shippable stock at 8, after it (orchestrator ruling, common rules).
- `false` (edge-case-hunter) the poll's raw fetch outlives the access token -- each poll reads the current token from session storage, and the poll lasts at most 120 s.
- `low` (blind-hunter) the definition promises the recorded peak and a data time with each figure, which the tile does not show -- spec-bound: catalog wording and tile fields fixed by the plan and the veto ruling U-93 (the definition says what the KPI counts; the API serves both figures).
- `low` (edge-case-hunter) a call between a feed's write and the rebuild serves a null live reading -- spec-bound ("a member ... whose row is not found, is null"); the feed command rebuilds at once.
- `low` (edge-case-hunter) a compiled cube whose KPI the product lacks answers internal -- spec-bound (a failed gate read throws internal, U-78); pinned by TestAKpiReadThatFailsAnswersInternal.
- `low` (blind-hunter + edge-case-hunter) a SQL failure in `Newest`/`Reading` shows "has not answered yet" -- the table exists on an installed step 1 and `%ExecDirectNoPriv` skips privileges; not reachable.
- `low` (blind-hunter + edge-case-hunter x2) `KPI_TILE_BODIES` is one map that a second provider replaces, and a body drops the changed look -- it follows `KPI_TILE_PARTS` (the spec's Rule 2 sibling); no decision changes the humidity KPI.
- (the other half of the cut-doc entry above, not a row of its own) the offline run proves the cut once, before the spec -- a restart mid-run is unlikely and the weather address never resolves.
- `low` (blind-hunter) `cut --dir` and two refusals of `cut` are untested -- refusal paths with plain messages; low value for added fake knobs.
- `low` (edge-case-hunter x2) IPv6 and Docker's DNS are not cut -- the compose network is IPv4 and the weather address is `.invalid` (as the implement review found).
- `low` (edge-case-hunter) a second `cut` dies with "could not be deleted"; a failed proof leaves the stack cut; a silently dropped connect waits for the SYN timeout -- throwaway stacks, each fails loudly.
- `low` (edge-case-hunter) a product value such as ".5" -- a relative humidity under 1 is not a real outdoor reading; a guard would be a branch for an unseen shape.
- `low` (edge-case-hunter) a `Template` naming no XData throws INVALID OREF -- both callers pass constants; it fails loudly at install.
- `low` (edge-case-hunter) the offline stack's `awk index` can match another lane's longer name -- the pattern of all seven install-tier cases; a change belongs to all of them.
- `low` (edge-case-hunter) `Tile()` throws on an error body -- the test goes red either way.
- `low` (edge-case-hunter) `Mark` returning -1 deletes every row -- the fixture is not changed by this story, and the tests run on throwaway stacks only.
- `low` (edge-case-hunter) a configured weather item writes rows during the class -- the tier 2 stack's weather source is empty by default.
- `low` (acceptance-auditor) the area uses `Reading`, not `FigureOf` -- the spec's Code Map names `Reading`; `HumidityFiguresTest` cross-checks both.
- `low` (acceptance-auditor) "not applied" and "product no value" do not go through a router dispatch -- the implement stage's recorded decision 1; the "Nothing" row pins null readings through the router.
- `low` (acceptance-auditor) the stale edge is not exact to the second through the call -- the implement stage's recorded decision 1; the pure rule is pinned to the second.
- `low` (acceptance-auditor) tier 2 does not check the tile's position in `/v1/kpis` -- the order is Story 4.1's GridPlace sort; place 7 is pinned, and the browser specs check last and full row.
- `low` (acceptance-auditor) the gallery compares the definition with its stub -- the gallery checks rendering; tier 2 and Chromium compare with the catalog.
- `low` (acceptance-auditor) "recorded rows unchanged" is checked through the served reading -- the reading is read from the stored row, and every field is compared before and after.
- `low` (acceptance-auditor) the README part opens with two sentences -- the plan's wording, kept under U-93.
- `low` (verification-gap) the layout checks of `humidity.spec.ts` cannot fail while the branch serves one KPI -- not AC 3's pin (the gallery is, with its mutation); they become live when the other step 1 KPIs merge.

## Spec Change Log

## Review Triage Log

### 2026-12-05 -- Review pass
- verdicts: 30 findings (a row groups findings of one cause) -- high 0, medium 3, low 27, false 0, maybe-false 0
- findings:
  - `[low]` `reject` (blind 1) cube facts held old figure between a write and the next recompute; "holds no state" wording -- every feed command recomputes, a row not found is the spec's null ("A member ... whose row is not found, is null"); caching Newest adds state the rule bars.
  - `[low]` `reject` (blind 2) a page left open cannot go stale by itself -- AD-14 refetches on version move and the spec asks for no timer; a timer is new behavior beyond the AC.
  - `[low]` `patch` (blind 3, edge 8) `wrote` set after `writeSample` in `web/browser/humidity.spec.ts` -- fixed: the flag is set before the write so `afterAll` always removes by uid.
  - `[low]` `reject` (blind 4, edge 6, edge 7) `cut` is IPv4 only, the proof connect has no bound, Linux unmeasured -- the compose network is IPv4; a connect that the cut does not refuse is refused or succeeds at once; spec records the Linux run as inference. `patch` of the one misleading comment ("so nothing new is pulled"): fixed.
  - `[low]` `patch` (blind 5) ci.yml comment kept "38 keeps the install job's headroom" beside 43 -- reworded to "38 was the headroom".
  - `[low]` `patch` (blind 6) AC 5 mutation line said the spec's waits give up after 60 s -- corrected to 120 and 150 s; the Auto Run Result status line is rewritten at finalize.
  - `[low]` `reject` (blind 7) the 3 hours is in the parameter, the catalog and the README -- the catalog text is spec-fixed wording and the README test pins it to the catalog.
  - `[low]` `reject` (blind 8, edge 2) malformed or future dataTime, HourOf with other forms -- `dataTime` is the 20-character UTC text the writer stores (object contract); no user-reachable path writes another form.
  - `[low]` `reject` (blind 9) readme test SKIP grep is format-dependent -- the count assertion beside it pins the same fact.
  - `[low]` `reject` (edge 1) KPI figure and row disagree between write and recompute -- same as blind 1.
  - `[low]` `reject` (edge 3) `Newest` returns 0 on a negative SQLCODE -- a lock timeout or missing table on `SC_Data.OcuHumidityReading` is not reachable on an installed step 1; the member falls to other and the KPI answers no value, the stated failure mode.
  - `[low]` `reject` (edge 4) non-decimal product value or non-object entry fails `/v1/kpis` -- a MAX measure answers decimals (measured, E-row); a guard would be new branches for an unseen shape.
  - `[low]` `reject` (edge 5) cube compiled but KPI definition absent gives internal -- the declarations create the cube and the definition in one `Apply`; the new TestAKpiReadThatFailsAnswersInternal pins the answer (internal) as the spec's failed-read rule.
  - `[low]` `reject` (edge 9) the browser spec may read a rebuild-time answer with recorded null -- the spec polls `/v1/humidity` for `recorded` before it asserts and the answer it casts is the last one; 2 offline runs passed.
  - `[low]` `reject` (edge 10) `MakeCube` with a missing XData block throws -- both callers pass constants of the class; not reachable.
  - `[low]` `reject` (edge 11) `data.live` undefined renders blank -- the contract makes `live` a required nullable key.
  - `[low]` `reject` (edge 12) `kpi-tiles.spec.ts` excludes `/v1/humidity` from the other-request check -- the humidity spec counts the tile's own call; a loop would fail `humidity.spec.ts`.
  - `[medium]` `patch` (gap 1) a failed KPI read inside `/v1/humidity` untested -- added `TestAKpiReadThatFailsAnswersInternal` (a `HumidityKpi` subclass whose KPI the product does not hold); mutation recorded; 13 of 13 green on a throwaway stack.
  - `[low]` `patch` (gap 2) grid place 7 unpinned -- added `TestTheHumidityTileIsPlaceSevenOfTheGrid` (parameter pin); its browser check of "last" stays in `humidity.spec.ts` and `kpi-tiles.spec.ts`.
  - `[medium]` `patch` (gap 3) gallery `open()` read the tile before its data loaded -- `open()` now waits for the figure line, the no-live line or the failure notice; gallery 198 of 198 pass in light and dark.
  - `[medium]` `defer` (gap 4) tier 2 classes assume an empty readings table -- deferred (frontmatter): harmless on today's stack, Story 7.2 owns the recorded-sample install that would break it.
  - `[low]` `patch` (gap 5) "recorded rows unchanged" could compare null with null -- added `AssertNotEquals(alone, "null")`.
  - `[low]` `reject` (gap 6) AC 1 rebuild has no own mutation -- the spec's AC 1 mutation is the one recorded; the recompute pin `TestAFeedRecomputeBuildsTheCubeWithOneFactForEachRow` also ran in full tier 2.
  - `[low]` `reject` (gap other 1) window between insert and recompute untested -- same as blind 1.
  - `[low]` `reject` (gap other 2) `testOffset` margin of 20 s -- a router call of over 20 s is not a state the tier 2 stack reaches.
  - `[low]` `reject` (gap other 3) `expect(answer).toBeDefined()` is weak -- the next assertion (text equality with the API's answer) proves the tile's own call.
  - `[low]` `reject` (intent) readings A to D; the diff implements A and B with C verified in stubbed pieces and one real state (recorded) -- descriptive; live and stale on the real screen need a live fetch the spec bars from automated tests (matrix: tier 2 and gallery cover them).
  - `[low]` `reject` (intent) the area re-derives the rule through `Reading` beside `FigureOf` -- the spec's Code Map names `Reading`; `HumidityFiguresTest` cross-checks both.
  - `[low]` `reject` (intent) the tile reads `/v1/humidity`, not `/v1/kpis` -- the spec's design (area serves readings with their times; the tile body replaces the figure line); tier 2 pins both to the same KPI value.
  - `[low]` `reject` (intent) footprint extensions `ci/seams.txt` and `ci/tests/package-files.test.sh` beyond the spec's list -- reported in the Auto Run Result for the lead.

## Design Notes

**Governing ADs:** AD-1 (layers: the cube template in Product, rule (c)), AD-2 (declarations found by convention), AD-3 (the clock read only by the area for the stale mark; the rule's "now" is the newest stored data of a source), AD-4 (one reader of KPI raw values; one owner of each figure: the KPI), AD-5 (a KPI over an `OcuDocket.BI` cube that the change item builds), AD-13 (custom rows keyed on uid), AD-14 (envelope; refetch on version move), AD-15 (server words and figures; clock times as fields; screen strings from catalogs), AD-18 (hand-built Angular, nothing from another site), AD-20 (the stale mark is task 3's; live never replaces the recorded sample), AD-22 (tiers, Chromium on merge), AD-23 (owners; `ci/stack.sh` is the way to a stack). Conventions: KPI read path (U-54), grid places (place 7), catalogs, Step 1 calls, Expected answers.

**Ledger inbox:** none owned by this story.

**Decided in-stage:**
1. Figure rule as the Always block: "now" is the newest current reading of a source; the peak is the newest forecast fetch's hours from its data hour on (up to its 72-hour window), so the peak is always ahead of the data and one fetch's.
2. The "Weather source" and "Recorded" fields show the reading's `dataTime` (the time of its data, AD-3; equal to `sample.recorded-at` for the sample); the Peak field shows the peak's hour. Stale is measured from `live.dataTime`.
3. Whole row: the AC and the mockup (`key-home.html`, `is-full`) put the humidity tile on its own row; DESIGN's grid prose (the last tile widens to the row's end) gives it 2 columns with 7 tiles. The tile is full through the new hook's `fullRow`, so other tiles' spans are unchanged. For the lead: DESIGN.md's `kpi-tile` grid row may say so.
4. The stale state shows no peak line, as the AC lists it; `peak` is still served.
5. `warnings` is `[]` until Story 7.2 serves the recorded warning in the same method; nothing on the screen reads it in this story.
6. `Applied()` (cube class compiled) keeps a step switched on without the install's declarations from failing `/v1/kpis` with a 404 read; U-78's rule is untouched.
7. Network cut: the default route of the instance's network namespace is deleted after the install (the install fetches the dataset); the weather address is `https://weather-source.invalid` (never resolves), so no test can reach the real service even if the cut failed. A test-only helper of the stack's own image with `NET_ADMIN` on a throwaway stack; no new image.
8. README part `53-humidity.md` (after task 2's `52-lots.md`); Story 7.5 adds task 3's own text to it. Definition marker owner `storm-warning` (task 3's step 1 plug-in), because `ci/readme.py` accepts only plug-ins and engine owners until DW-267 (Story 7.5).
9. `KPI_TILE_BODIES` is provided from `app.config.ts` beside `provideGuide()`; the folder `web/src/app/humidity/` has no `area.ts` yet (Story 7.5 adds it).
10. Catalog and README wording above is new public text (veto window); the implementer uses it as given unless the lint refuses it.

**Rule 2 siblings:** `MakeCube` is `MakeHeadCube` generalized; `OcuHumidityReadingCube` follows `OcuHumidPeriodCube`; `HumidityKpi` extends `KpiDeclaration`; `KPI_TILE_BODIES` follows `KPI_TILE_PARTS`; `provideHumidityTile` follows `provideGuide`; `offline.sh` follows `screen.sh`; `humidity.spec.ts` follows `kpi-tiles.spec.ts`; `HumidityTest` follows `KpiAreaTest` and `WeatherTest`.

**Integration ACs and linkage:**
- Consumes: Story 7.3 (`weather-source` rows, `Flow.Feed` recompute), Story 7.1 (the committed sample), Story 4.1 (`KpiGate`, `KpiDeclaration`), Story 4.2 (grid, tile, hooks), Story 2.3 (the object), Story 1.6 (shell components), Story 1.14 (README check).
- Integration AC: the humidity tile (consumer) reads `/v1/kpis` and `/v1/humidity` on a real stack and shows the no-live state with the sample's figure (`--offline`, Chromium); the area reads the KPI through the reader item on a real instance (tier 2).
- Consumed-by: Story 7.2 (fills `warnings` in `Api/Humidity.cls`; may use `ci/stack.sh cut` for its no-network install), Story 7.5 (task check's latest live reading from the same reading builder; the README part; the `humidity/` folder), Epic 8 (the grid with place 7 full), Epic 20 (the feed's outcomes beside the tile).

**For the lead:** footprint extensions (none contended): `src/OcuDocket/Product/{Cubes,HumidityFigures}.cls`, `src/OcuDocket/Ops/{CubeDeclaration,OcuHumidityReadingCube,HumidityKpi}.cls`, `src/OcuDocket/Text/Humidity.cls`, `src/OcuDocket/Test/{Product/HumidityFiguresTest,Api/HumidityTest,Api/StepOneAreasTest}.cls`, `web/src/app/{kpi,humidity}/**`, `web/src/app/shell/app.config.ts`, `web/components/**`, `web/browser/{humidity,kpi-tiles}.spec.ts`, `ci/{stack.sh,install-tier.sh,install-tier/offline.sh}`, `ci/tier2/step-one.test.sh`, `ci/tests/{stack-sh,install-tier-cli,contract-step-one,readme}.test.sh`, `.github/workflows/ci.yml`, `docs/readme/53-humidity.md`. In footprint: `src/OcuDocket/Api/Humidity.cls`.

## Verification

Export `TMPDIR` as the session scratchpad. Folders only by `mktemp -d "$TMPDIR/ocd.XXXXXX"`, never removed (Rule 22). Trees from the working tree (scratchpad `GIT_INDEX_FILE`, `git add -A`, `git write-tree`, `bash ci/release-tree.sh "$(mktemp -d "$TMPDIR/ocd-e7-74.XXXXXX")/e7tree" --ref <tree>`), each in its own folder (DW-165). One stateful call per foreground tool call, `timeout: 600000`, output to a scratchpad log; a backgrounded run is waited for, never restarted. A stack session runs one class: `Set ^UnitTestRoot="/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`. Slot A is compile-only.

**Commands:**
- (loop) `python3 -I ci/catalogs.py check`, `python3 -I ci/clock.py check`, `python3 -I ci/layers.py check`, `bash ci/tests/readme.test.sh`, `bash ci/tests/contract-step-one.test.sh`, `bash ci/tests/stack-sh.test.sh`, `bash ci/tests/install-tier-cli.test.sh` -- expected: each passes.
- (loop) `cd web && npm test` -- expected: Vitest and `node --test tools/` pass.
- (loop) `cd web && npm run gallery > "$TMPDIR/gallery.log" 2>&1; echo rc=$?` -- expected: rc=0, `humidity-tile.spec.ts` and `kpi-tiles.spec.ts` pass in light and dark.
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`, 2026.1), then `iris_doc_load`/`iris_doc_compile` (`namespace: "SC"`) of every new or changed class -- expected: clean; no test, cube build or KPI definition on slot A.
- (loop) `bash ci/stack.sh up --name s74 --from "$D" > "$TMPDIR/s74.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) One `ci/stack.sh session --name s74 SC` per class: `Product.HumidityFiguresTest`, `Api.HumidityTest`, `Api.StepOneAreasTest`, `Api.KpiAreaTest`, `Product.CubesTest`, `Flow.RecomputeTest`, `Flow.WeatherTest`, `Ops.StepOneDeclarationsTest` -- expected: all pass, counts equal each class's Test methods; afterwards no `zz74-*` row, no feed event since the mark, steps as installed, testOffset unset.
- (loop) The same eight classes in reverse order, one per call -- expected: all pass. Then `bash ci/stack.sh down --name s74`.
- (loop) `bash ci/install-tier.sh --tree "$D" --offline > "$TMPDIR/offline.log" 2>&1; echo rc=$?` -- expected: rc=0, `humidity.spec.ts` passed, none skipped, `offline_seconds=` recorded (drives the ci.yml raise).
- (once) `bash ci/install-tier.sh --tree "$D2" --screen > "$TMPDIR/screen.log" 2>&1; echo rc=$?` -- expected: rc=0 (kpi-tiles spec with the humidity tile).
- (once) `bash ci/static-checks.sh`, `bash ci/tests/python-unit.test.sh`, `bash ci/tests/web.test.sh`, `bash ci/tests/tier-checks.test.sh`, `bash ci/tests/package-files.test.sh`, `bash ci/tests/signature.test.sh` -- expected: each passes.
- (once) `bash ci/tier.sh 2 --from "$D3" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: PASS, methods = baseline + new; minutes against 20 (raise `tier2`'s timeout only past 80%).

**Confirm on the stack (implement stage; record in the addendum as an E-row):** the product KPI over a MAX measure answers the members' maxima as decimals (89.58) through `expandDimension=Figure`; an empty cube and an unbuilt cube answer 500 or an empty list (both no value); the generated cube builds with the source expression's class call; the cut's published port and unreachable outbound on the CI-like stack.

**Shared surfaces:** `/v1/kpis` tile list and grid spans (`Api.KpiAreaTest`, `ci/tier2/kpis.test.sh`, `web/browser/kpi-tiles.spec.ts`, `web/components/kpi-tiles.spec.ts`, `kpi.spec.ts`); `/v1/humidity` not-built pins (`Api.StepOneAreasTest`, `ci/tier2/step-one.test.sh`, `ci/tests/contract-step-one.test.sh`); `Product.Cubes` and `CubeDeclaration` (`Product.CubesTest`, `Flow.RecomputeTest` own cubes, `ci/seams.txt`); loaded step 1 declarations (`Ops.StepOneDeclarationsTest`); catalog key and README definition counts (`ci/tests/catalogs.test.sh`, `readme.test.sh`); `ci/stack.sh` and `ci/install-tier.sh` usage; tier 2 class and method totals. Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; the implement stage applies each, observes red, restores byte-identically, and writes the line):** AC 1 -- `FigureOf` taking the oldest current row; AC 2 -- `StaleSeconds` 10801 (edge row red) and `peak` from the other source; AC 3 -- the tile showing "now" in the stale state, `fullRow` false; AC 4 -- the definition from `kpis` keys; AC 5 -- `ci/stack.sh cut` not deleting the route (its proof fails) and the tile body not loaded (browser red); AC 6 -- one word changed in `53-humidity.md`.

mutation: AC 1 -- `HumidityFigures.Newest` ordering the newest current row last (the oldest current row is now) -- `Product.HumidityFiguresTest` red (3 of 9 methods: TestATieOfTheNewestDataTimeGoesToTheNewestHour, TestAheadIsTheNewestFetchsHoursFromTheDataHourOn, TestTheNewestCurrentRowOfASourceIsNowAndTheOthersAreOther); restored byte-identically (cmp), 9 of 9 green again.
mutation: AC 2 -- `Parameter StaleSeconds = 10801` -- `Api.HumidityTest` red: TestTheStaleRuleChangesAtThreeHoursToTheSecond ("3 hours 0 seconds is stale" and "3 hours are 10800 seconds"); restored (cmp).
mutation: AC 2 -- `Payload` taking the peak from the other source (RecordedAhead while live shows, LiveAhead otherwise) -- `Api.HumidityTest` red in 6 methods (the live, newest-fetch, no-current, both and stale-edge ones); restored (cmp).
mutation: AC 3 -- the stale state showing the "now" word (`humidity.tile.now`) beside "Last reading" -- Vitest red: `humidity-tile.spec.ts` "shows a stale reading as the last reading with a warning pill ... with no \"now\" and no peak" (1 failed, 356 passed); restored (cmp).
mutation: AC 3 -- `provideHumidityTile` with `fullRow: false` -- gallery red: `components/humidity-tile.spec.ts` "the humidity tile is last, on a row of its own across the three columns ..." in light and in dark (2 failed, 22 passed); restored (cmp).
mutation: AC 4 -- `HumidityKpi.Answer` taking the definition from the `kpis.definition.*` keys -- `Api.HumidityTest` red: TestALiveReadingShowsItsFiguresItsPeakAndNoStaleMark "the three definition terms are the catalog's"; restored (cmp), 11 of 11 green again.
mutation: AC 5 -- `ci/stack.sh cut` with the one-off container's `ip route del default` replaced by `true` -- a real `cut` on the stack printed "did not hold: a connect to a public address from inside succeeded" and exited 1, and `ci/tests/stack-sh.test.sh` went red in 3 cases ("the route was not deleted as measured", "the proof runs after the route is deleted", "a route that cannot be deleted"); restored (cmp).
mutation: AC 5 -- `provideHumidityTile()` taken out of `app.config.ts` (the tile body not loaded) -- `ci/install-tier.sh --tree <that tree> --offline` red: `humidity.spec.ts` waited for the tile's recorded-sample line and timed out (1 failed; the run exited 1 with `install-tier: 1 check(s) failed`; the spec's waits had no bound then, so it ran 662 s, and now give up after 120 and 150 s); restored (cmp).
mutation: AC 6 -- `53-humidity.md` "3 hours old or more" changed to "3 hours old or less" -- `ci/tests/readme.test.sh` red: FAIL `docs/readme/53-humidity.md:11: <!-- definition: storm-warning humidity.kpi.against --> states ... and the catalog (src/OcuDocket/Text/Humidity.cls) says ...`, and the pin "with step 1 on the three humidity definitions are compared" red; restored (cmp).
mutation: AC 2 -- `Payload` ignoring a failed KPI read (`Set values = ""` in place of the `internal` throw) -- `Api.HumidityTest` red: TestAKpiReadThatFailsAnswersInternal (1 of 13 failed, the other 12 green); original reloaded and 13 of 13 green on the same stack.
mutation: AC 3 -- `HumidityKpi` `Parameter GridPlace = 6` -- `Api.HumidityTest` red only in TestTheHumidityTileIsPlaceSevenOfTheGrid ("the humidity tile is the seventh and last tile of the step 1 grid"; 12 of 13 green); the original reloaded, 13 of 13 green (code review, 2026-12-05, on a throwaway stack from a scratch copy; the working tree untouched).

**QA stage (2026-12-05):** every AC already had a pinning test and a demonstrated mutation. Two real gaps were filled: AC 4 named Chromium but `humidity.spec.ts` never opened the Definition (it is now opened and its three terms and texts compared with the catalog), and AC 1's mutation covered the figure rule only, not "rebuilt by every recompute and feed command".

- (QA) `web/browser/humidity.spec.ts` -- one press on the humidity tile's "Definition" on the cut stack; the three `kpis.definition.*` labels and the three `humidity.kpi.*` texts (words normalized) must match. Passed on a fresh `--offline` run (rc=0, `offline_seconds=132`).
mutation: AC 4 (Chromium) -- `HumidityKpi.Answer` serving the `.counted` text as the "against" term -- `ci/install-tier.sh --tree <mutated tree> --offline` red: `humidity.spec.ts:202` (the second definition text differs, 1 failed; rc=1, `install-tier: 1 check(s) failed`); working tree restored (cmp), the stack removed.
mutation: AC 1 (rebuild by a feed command's recompute) -- `OcuHumidityReadingCube` `OverCandidates` 1 in place of 0 (`Recompute.BuildOwnCubes` then skips the cube) -- `Product.HumidityFiguresTest` red: TestAFeedRecomputeBuildsTheCubeWithOneFactForEachRow ("the cube holds one fact for each row" and "as many as the table holds"; the other 8 methods green); restored (cmp), reloaded the clean tree on the same stack: 9 of 9 green.

**Code review (2026-12-05):** each mutation below was applied to a scratch copy of `src/OcuDocket/Ops/HumidityKpi.cls` loaded into a throwaway `ci/stack.sh` stack (`$System.OBJ.Load`), never to the working tree; the original was reloaded after each and `Api.HumidityTest` was 13 of 13 green again.
mutation: AC 2 (each reading and the tile's figure have the contract's shape) -- `HumidityKpi.Values` storing each member's value as a number (`+entry.value`, no "string" type) -- `Api.HumidityTest` red only on the review's new shape assertions: TestALiveReadingShowsItsFiguresItsPeakAndNoStaleMark ("live: the contract's four keys ...", "peak: the same shape", "the tile's figure value is a JSON string") and TestWithOnlyTheRecordedSampleLiveIsNullAndTheRecordedFiguresShow ("recorded: the contract's four keys ..."); every earlier assertion stayed green.
mutation: AC 1 (the tile's figure equals the `OcuHumidity` value read through `KpiGate`) -- `HumidityKpi.Figure` trying `live-ahead` in place of `live-now` -- `Api.HumidityTest` red in 3 methods: TestALiveReadingShowsItsFiguresItsPeakAndNoStaleMark ("the tile's figure is the live figure", "and its value"), TestLiveAndRecordedBothShowAndTheRecordedRowsStayAsTheyAre ("the tile shows the live state"), TestAKpiThatTheProductAnswersWithNoValueGivesNoValueAndNoFailure ("the live member wins over the recorded one").
- (review) after the patches, on stack `cr74` from a tree of the working tree: `Api.HumidityTest` 13 of 13, `Api.StepOneAreasTest` 6 of 6, `Product.HumidityFiguresTest` 9 of 9, then `Api.HumidityTest` again 13 of 13 (no `zz74` row, no test offset, steps as installed); `ci/install-tier.sh --offline` rc=0 (`offline_seconds=130`); `ci/install-tier.sh --screen` rc=0 (`screen_seconds=195`); Vitest 357 and `node --test` 216; `static-checks`, `addendum`, `readme`, `contract-step-one`, `stack-sh`, `install-tier-cli`, `package-files`, `python-unit` (492) and the three lints pass.

**Confirmed on the stack (implement stage; E-row text for the addendum, measured 2026-12-05 on a ci/stack.sh stack of the Mac, image 2026.1-1.7.3):**
- The product KPI `OcuHumidity` (raw, MAX of `humidity`, one dimension `Figure`) answers `GET kpi/values/OcuHumidity?expandDimension=Figure` as one entry for each member that holds a fact, the value as a decimal string and the label the member name: `[{"label":"live-ahead","value":"100"},{"label":"live-now","value":"89.58"}]` for rows 89.58 (current), 92.5 and 100 (forecast hours) of the weather source; a whole value has no decimals ("100"), 92.5 stays "92.5" (not "92.50").
- A cube class that is compiled and never built, and an empty cube after a build, both answer 200 with ONE entry with an empty label and the value 0: `{"OcuHumidity|Figure":[{"label":"","value":"0"}]}`, not a 500 and not an empty list. `HumidityKpi.Values` leaves out an entry with no label, so both mean no value (`HumidityTest.TestAKpiThatTheProductAnswersWithNoValue...` pins it); the 500 and empty-list forms are pinned there too.
- The generated cube (`OcuDocket.BI.OcuDocketHumidity`, no source file) compiles from `HumidityCubeSource` and builds with the figure dimension's source expression calling `OcuDocket.Product.HumidityFigures.FigureOf` (`HumidityFiguresTest.TestAFeedRecomputeBuildsTheCubeWithOneFactForEachRow`: one fact for each of 4 rows through a `no-answer` feed command's recompute); a repeat `Apply` leaves the class's timestamp unchanged and `GrantListing` lets the service account select its listing.
- `ci/stack.sh cut`: on the stack of the Mac the one-off container (`docker run --rm --user 0 --cap-add NET_ADMIN --network container:<iris container> --entrypoint /usr/sbin/ip <the container's image> route del default`) leaves the published port answering and a `bash` connect to 1.1.1.1:443 from inside fails at once with "Network is unreachable" (the proof inside `cut`); the `--offline` tier passed with it (offline_seconds=127). On a Linux runner the same is inference.
- `/v1/humidity` and the tile read the KPI in one `KpiGate.Read` of the one expanded read; `/v1/kpis` lists the tile at place 7 with the same figure; on an instance whose step 1 is on but whose declarations never ran the tile has the no-value figure and every reading is null (`HumidityTest.TestAKpiWhoseCubeClassIsNotCompiled...`).

**Decided in-stage (implement):**
1. `Api.Humidity.Payload(declaration)` takes the KPI declaration class as an argument (default `Parameter Declaration`), so the not-applied test passes a test subclass of `HumidityKpi` that names an absent cube class and is `Step 1` for the `/v1/kpis` listing, with no second area class. `IsStale(dataTime, now)` is the pure edge rule (no clock), so the 3 h 0 s / 2 h 59 min 59 s edge is pinned to the second, and the call's stale mark by the clock's test offset 20 seconds either side of the edge (the call reads the clock once, so an exact second cannot be set).
2. `ci/seams.txt` gets the one line of the new `cut` usage in the `stack` seam (the seam pins the whole `usage()` block of `ci/stack.sh`; the spec asks for a usage line). `ci/tests/package-files.test.sh` pins `install-probes` at 43 and `--offline` after `--screen`.
3. `.github/workflows/ci.yml`: `install-probes` 38 to 43 minutes and the step `--offline`: the case took 127 s (2.12 min) locally; twice that, rounded up, is 5 minutes (inference for hosted runners). The addendum's E-126 line "Caps now in force: ... `install-probes` 38" is stale and for the lead to update.
4. A test value equal to a reference figure of the expected files fails `python/tests/test_reference_figures.py`: `HumidityTest` uses 63.4 where the first draft used 64.5.

**Footprint extensions (none contended):** `src/OcuDocket/Product/{Cubes,HumidityFigures}.cls`, `src/OcuDocket/Ops/{CubeDeclaration,OcuHumidityReadingCube,HumidityKpi}.cls`, `src/OcuDocket/Text/Humidity.cls`, `src/OcuDocket/Test/{Product/HumidityFiguresTest,Api/HumidityTest,Api/StepOneAreasTest}.cls`, `web/src/app/{kpi,humidity}/**`, `web/src/app/shell/app.config.ts`, `web/components/{answers.ts,humidity-tile.spec.ts}`, `web/browser/{humidity,kpi-tiles}.spec.ts`, `ci/{stack.sh,install-tier.sh,install-tier/offline.sh,seams.txt}`, `ci/tier2/step-one.test.sh`, `ci/tests/{stack-sh,install-tier-cli,contract-step-one,readme,package-files}.test.sh`, `.github/workflows/ci.yml`, `docs/readme/53-humidity.md`. In footprint: `src/OcuDocket/Api/Humidity.cls`. Beyond the spec's list: `ci/seams.txt` and `ci/tests/package-files.test.sh` (shared surfaces of `ci/stack.sh` and `.github/workflows/ci.yml`).


## Auto Run Result

Status: done
Blocking condition: none

**Summary:** the humidity cube is generated at install from the new `Template` of `CubeDeclaration` (`Product.Cubes.MakeCube`); the KPI `OcuHumidity` (place 7) is read through `KpiGate`; `GET /v1/humidity` serves live, peak, recorded, stale and empty warnings from the KPI's values and the rows they came from; the tile (`ocu-humidity-tile`) shows the live, stale and no-live states on a full row of the grid; `ci/stack.sh cut` and `ci/install-tier.sh --offline` prove it on a stack whose outbound network is cut; README part `53-humidity.md` is pinned to the catalog.

**Review pass:** 30 findings: patched 8 (medium 2: the failed-read test, the gallery wait; low 6), deferred 1 (medium, in frontmatter), rejected 21 (see the triage log for each reason). Follow-up review recommended: true. Unverified risk: the review patches (one new tier 2 test, two small tier 2 assertions, a gallery wait, a browser spec flag) were verified by `Api.HumidityTest` (13 of 13 on a throwaway stack), the gallery (198 of 198) and the hermetic checks, but no second review pass has read them.

**Verification after the patches:** `Api.HumidityTest` 13 of 13 on stack `s74r` (torn down); mutation of the failed-read test observed red and reverted; gallery 198 passed; `ci/catalogs.py`, `ci/clock.py`, `ci/layers.py`, `ci/static-checks.sh`, `lint`, `stack-sh`, `install-tier-cli`, `readme` and `package-files` tests pass. Before the patches (implement stage): the eight tier 2 classes in both orders, full tier 2 (59 classes, 520 methods), `--offline` and `--screen` rc=0, Vitest 357, `node --test` 216, python unit 492.

**Footprint extensions beyond the spec's list:** `ci/seams.txt` (the `stack` seam pins the whole usage block), `ci/tests/package-files.test.sh` (pins the `install-probes` timeout).

