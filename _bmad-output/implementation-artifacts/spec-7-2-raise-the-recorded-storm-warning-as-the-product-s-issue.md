---
title: "Story 7.2: Raise the recorded storm warning as the product's issue"
type: 'feature'
created: '2026-12-05'
status: 'done'
baseline_revision: '135e8dd7f1d7046a695aadddf74138b740b74879'
baseline_commit: '135e8dd7f1d7046a695aadddf74138b740b74879'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-7-1-record-the-weather-sample-and-fix-its-values-and-the-rule-fo.md'
warnings: [oversized, multiple-goals]
deferred:
  - summary: >-
      CI timeouts of the tier2, install and ipm-install jobs are not revisited for the extra step 1 storm warning wait.
    evidence: |-
      E-140 measures 38 to 43 s per step 1 install and 55 s for the first StepOne; only tier3 and install-probes were raised. Whether those jobs install with step 1 on a hosted runner is unverified.
    location: >-
      .github/workflows/ci.yml
    severity: medium (unverified)
  - summary: >-
      HumidityFiguresTest no longer asserts that a source holding only a current row gives no ahead figure.
    evidence: |-
      The seeded sample gives recorded-sample forecast rows, so the old assertion could not stand; a zz source with one current row would restore it.
    location: >-
      src/OcuDocket/Test/Product/HumidityFiguresTest.cls
    severity: low
  - summary: >-
      Whole-list assertions of HumidityTest and HumidityWarningsTest depend on no other class leaving a storm-warning record.
    evidence: |-
      Green forward and in reverse order, but neither test filters to its own records.
    location: >-
      src/OcuDocket/Test/Api/HumidityWarningsTest.cls
    severity: low
---

<intent-contract>

## Intent

**Problem:** The recorded weather sample (Story 7.1) is committed but never loaded: `OcuDocket.Ops.WeatherSampleSeed` is abstract with no step, no issue KPI exists for the kind `storm-warning`, and `GET /v1/humidity` always answers `warnings: []`. So task 3 has no product issue and no storm warning on a fresh install. Eight ledger entries (DW-243, 257, 260, 261, 265, 266, 268, 271) wait on this switch, most of them tests that assumed the seed was off.

**Approach:** Add the storm warning's issue KPI declaration (Story 3.2's `IssueKpiDeclaration` pattern) and its catalog, and switch the seed on with `Step = "1"` in the same change. A step 1 install then seeds the 80 rows, and its first recompute and reconcile raise and list one product issue for the recorded period before the install reports ready. The `Humidity` area serves each listed or failed storm warning through `OcuDocket.Flow.Shape`. Every test that assumed an empty sample, no storm KPI or `warnings: []` is turned around, and the eight ledger entries are closed.

## Boundaries & Constraints

**Always:**
- **One switch.** `WeatherSampleSeed` loses `Abstract` and gets `Step = "1"` in the same change that adds `OcuDocket.Ops.StormWarningKpi` (Step 1). No installer file changes (`Installer.cls`, `AfterInstall.cls`): the declarations run them, and the existing first recompute, reconcile and `WaitListed` raise and list the warning.
- **Issue KPI as Story 3.2 fixed it.** The declaration sets only `Step`, `KindId = "storm-warning"` and `HeadObject = "OcuDocket.Ops.OcuHumidPeriodObject"`. The KPI is `OcuStormWarning`, over the cube of `OcuDocket.Ops.OcuHumidPeriodCube` (`OverCandidates = 1`, built by the reconcile only, AD-5/AD-7). The analysis has no options and no workflow task (AD-19).
- **Catalog** `OcuDocket.Text.StormWarning` (Prefix `storm-warning`, Step `1`) holds every text Shape, Analysis and the declaration render for the kind. The issue title (`storm-warning.issue.counted`) contains "humidity", and it and `.issue.name` are 128 characters or fewer before any cut. Product-fixed texts, word for word: `storm-warning.warning.title` = `Storm warning: high humidity for {length}, up to {highest}.` (Shape fills `{length}` with "12 hours" and `{highest}` with "100%"); `.warning.assumption` = `The forecast is for outdoor air. The data has no reading from inside the warehouse.`; `.warning.failed` = `This warning could not be made ready.`; `.source.recorded-sample` = `Recorded sample`; `.source.weather-source` = `Weather source`. Fact names reuse the UX rows: `Humid period starts`, `Humid period lasts`, `Highest forecast humidity`. No storm-warning text says today, tomorrow or now.
- **The area** serves, in `warnings`, every `OcuHumidPeriod` record of kind `storm-warning` that is open or confirmed with a `listedAt`, or failed (AD-6, AD-27), ordered by `start` then `uid`, each exactly as `Shape.Warning` builds it. A withdrawn, settled or not-yet-listed record is not served. The contract does not change. `Api/Humidity.cls` must not contain the quoted keys `"assumption"` or `"softGoods"` (`ci/tests/warning-shape.test.sh`).
- **One statement of the values (AD-21).** Tests compare the served warning with `expected/supplied/2026-12-11/humidity.json`, read through `ocudocket_io.expected:read` or `python3 -I` JSON. They never restate its values.
- **No network call for the warning.** The recorded warning is listed during `WaitListed`, before `StartWeather`. No test calls api.weather.gov. The offline stack's weather address is `https://weather-source.invalid`.
- **Shared state on stacks.** On a tier 2 or 3 stack (installed with step 0), the first `ReadingsFixture.StepOne` / `IssueKpiFixture.LoadHeads` seeds the 80 rows and loads the real storm KPI. It then brings the stack to the state a step 1 install leaves: the recorded warning listed (Task 9). No test deletes the sample's rows, the recorded record or its issue. No test stores a `recorded-sample` *forecast* row and then runs a recompute with step 1 on: that would withdraw the recorded warning, and it does not come back before a restore (AD-27). Purges of storm-warning issues and records cover `weather-source` only. They delete analyses before or with their issues.
- **Clock.** Tests count polls or read `Clock.Now()`. There is no `$ZHorolog` (`ci/clock.py`).

**Never:**
- Edit `contract/**`, `src/OcuDocket/BI/**` (call `OcuDocket.BI.BuildCubes.Build`, do not change it), `Installer.cls`, `AfterInstall.cls`, `python/ocudocket/**`, `python/ocudocket_io/**`, `README.md`, `docs/readme/**` (Story 7.5), or any `web/src/**` file.
- Add a route, a contract field or a screen part for the warning (Story 7.5, Epic 11). Write the literal `BuildCubes(1)` in `Recompute.cls` (`ci/tests/issue-calls.test.sh`).
- Run a test on slot A (compile only), fetch api.weather.gov, or let an automated test reach it.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Step 1 install (offline) | clean install, `OCUDOCKET_STEPS=1`, weather `https://weather-source.invalid` | 80 `recorded-sample` rows; one `storm-warning` record of source `recorded-sample` with `humidity.json`'s start, hours and highest, open, with `issueUid` and `listedAt`; `listedAt` at most 120 s after the earliest `recordCreatedTime` of the sample's rows (`storm_listed_seconds=`) and at or before the capture time; one product issue (trigger `OcuStormWarning`, not closed, description contains "humidity", 128 or fewer) with one completed analysis, no workflow, no action scenario; no `weather-source` reading, and every feed event after `listedAt` with no outcome `good` | an install that cannot list it stops on `AfterInstall`'s existing message |
| Area, recorded | `GET /v1/humidity` on that stack | `warnings` = exactly that record as Shape serves it: valid against `contract/humidity.json`; title = the catalog title filled with the facts' figure texts, contains "humidity"; facts `start` (at), `length` and `highest` (figure values equal `humidity.json`); `source` `recorded-sample`; `dataTime` = `sample.recorded-at`; assumption = the catalog text; no `softGoods`; no word today, tomorrow or now | none |
| Area, states | records written by the test: open+listed, open unlisted, confirmed+listed, withdrawn, settled, failed (cause product, no `listedAt`) | served: open+listed, confirmed+listed, failed (`state` failed, `cause` product); not served: unlisted, withdrawn, settled; order by `start`, then `uid` | a record Shape refuses → the call answers `internal` |
| Area, no table | head object table missing (SQLCODE -30) | `warnings: []`, the call answers | any other SQL error → `internal` |
| Later recompute | recompute command with step 1 on, after the install | the recorded record stays open, same `issueUid` and `listedAt`, no new issue | none |
| Reset | `ci/stack.sh restore` on the listed-install stack | as soon as the instance is ready again, the record is open with the same `issueUid` and `listedAt` as before the reset, and its issue is not closed | none |
| Repeat seed (DW-257) | probe seed partly written plus a row of another source | `Apply` completes the missing rows and answers OK | another state still stops |
| Gate pin (DW-266) | `compare_steps` over the repository's `expected/` with `plugins.scan(["0","1"])` and the supplied tables | no difference; every compared figure is `step-1-engine/…`; `storm-warning` is an owner and `humidity` is not | none |

</intent-contract>

## Code Map

- `src/OcuDocket/Ops/IssueKpiDeclaration.cls` -- the type base (rank 6). It gives the KPI name from the kind (`OcuStormWarning`), the cube from the loaded cube declaration whose `HeadObject` matches (`CubeNameOf`), the filter, the label and description (`RenderForRecord(..., 128)`, with `…` when cut) and `Text` (`.issue.text`, 512). READ-ONLY.
- `src/OcuDocket/Ops/OcuHumidPeriodCube.cls` -- head cube, `OverCandidates = 1`. `CubeDeclaration.Apply` already calls `Product.Cubes.GrantListing` for it, so the kind needs no grant.
- `src/OcuDocket/Ops/WeatherSampleSeed.cls` -- abstract, no Step. `Count()` is filtered by `Source`.
- `src/OcuDocket/Ops/SeedDeclaration.cls` -- `Apply` (:34) skips `Inspect` when the count equals the file's. `Inspect` (:63-95) runs `SELECT uid FROM SC_Data.<ObjectName>` with no filter (DW-257). `SeedDeclarationTest` probes `Inspect(records, path, .held, .complete)`; keep that signature.
- `src/OcuDocket/Flow/Reconcile.cls` -- loops over the loaded `IssueKpiDeclaration` classes (:55). Steps: close, build head cubes, `kpiissues` (`Issues.Raise`), `runissueanalysis`, `RecordIssue`. It lists a record when the analysis ended (completed by the product's minute task) and fails it after 120 s (`ReadyWithin`). READ-ONLY.
- `src/OcuDocket/Flow/Recompute.cls:93-108` -- `BuildCubes(over)` has its own retry loop (`BuildBusy`, `BuildTries` 3, `BuildPause` 2), referenced only inside this file. Callers keep the names `BuildCubes(over)` and `BuildOwnCubes`.
- `src/OcuDocket/BI/BuildCubes.cls` -- `Build(cubeName, builder, pause)`: 5 tries, 2 s apart, a lock found by "20005" in the error text. CONTENDED, call only.
- `src/OcuDocket/Flow/Shape.cls` -- `Warning(objectName, uid, context, .warning)` (:55) answers a coded status (`internal` / `not-found`). `WarningOf` (:78). The keys it renders: `<kind>.warning.title` (params `length`, `highest`, the facts' figure texts), `.warning.assumption`, `.<fact>.name`, `.length.one/.many`, and an optional `.<fact>.note`. It serves `source` and `dataTime` raw. A failed record keeps `cause`, its stored facts and no soft goods. READ-ONLY.
- `src/OcuDocket/Product/Analysis.cls:30,51-73` -- the analysis text gets every head attribute as a parameter (an instant is written in the record form). A clock-like `h:mm` in any other parameter is refused.
- `src/OcuDocket/Api/Humidity.cls:57` -- `Do data.%Set("warnings", [])`. The doc comment says "filled by the warning story". `ci/tests/contract-step-one.test.sh:105-123` pins its routes, Step and Prefix.
- `contract/humidity.json` -- `Warning`: `additionalProperties: false`, `source` enum `weather-source|recorded-sample`, no field for a failed sentence. READ-ONLY.
- `src/OcuDocket/Ops/AfterInstall.cls:64-91,268-302` -- order: … `SendInstallCommands`, `WaitListed` ("STEP listed every candidate is listed"), `StartWeather`. `WaitListed` counts waiting rows of every kind written since the install started. READ-ONLY.
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls:63-71` -- `LoadHeads` switches "0 1" and runs `RunDeclarations` + `Production.UpdateIfNeeded`. Every `ReadingsFixture.StepOne` and fixture `Load` goes through it. Helpers: `Record(uid, kind, state, source)` (:312), `PauseReconciler`/`ResumeReconciler`, `AddIssue`/`AddAnalysis`.
- `src/OcuDocket/Test/Product/StormKpiFixture.cls` -- used only by `Test/Tier3/Flow/WeatherWarningTest.cls`. With a real declaration loaded, `Real()` picks it. `Unload` (:104-121) removes that KPI. `Reset` (:125-134) removes it and applies it again. `PurgeIssues` (:137-142) deletes every issue of the KPI. `PurgeRecords` (:145-158) deletes every storm-warning record (DW-260).
- `src/OcuDocket/Test/Flow/WeatherTest.cls:111-118` -- `Clean` waits for Feed only and deletes events, readings and weather-source periods, but no issue or analysis (DW-261). `TestAPeriodUnderWay…` (:659) and `TestARecomputeStillRuns…` (:681) write open weather-source periods. `StoreSample` (:268) writes 3 recorded forecast rows dated 2000; `TestTheRecordedSampleIsKept…` (:599) is its only user. `:710` runs the declarations directly.
- `src/OcuDocket/Test/Rules/StormWarningTest.cls:141-159` -- its own copy of `ReadingsFixture.Candidates` (:49-66) (DW-265). The `If ..OtherRows("recorded-sample") = 0` branch (:202-205) can never run once the sample is seeded.
- `python/tests/test_readings_fixture_use.py:10-15,55` -- pins the fixture helpers each test class uses, by source text.
- `src/OcuDocket/Test/Ops/WeatherSampleTest.cls` -- its guard needs no `recorded-sample` row and a `Held` flag, and it deletes the sample (DW-268). `ReadingsFixture.Candidates` is used at :122.
- `src/OcuDocket/Test/Ops/WeatherSampleSeedTest.cls:179-216` -- `TestTheSeedIsNotAmongTheInstallersDeclarations` asserts Step "", Abstract, unlisted and `Total("recorded-sample") = 0`. The probe (`Step = ""`, Source `zz-recorded`, File `zz-weather-sample-test.json`) stays unlisted. `TestALiveReadingNeverStopsARepeatApply` (:236) is the sibling of the DW-257 test.
- `src/OcuDocket/Test/Ops/StepOneDeclarationsTest.cls:454-475` -- stores `step-one-repeat-reading` with source `recorded-sample` and then runs the declarations again. With the seed on, the count would be 81 > 80 and the run would stop.
- `src/OcuDocket/Test/Product/HumidityFiguresTest.cls:119-123` -- an empty-table test that sorts last (DW-271). `:243` stores a recorded current row (harmless: detect reads forecast rows only). `:244-245` expects `Count(Fact) = 4`. `:165` wording.
- `src/OcuDocket/Test/Api/HumidityTest.cls` -- `:233` expects recorded null and `:235` expects `warnings` size 0. `TestWithOnlyTheRecordedSample…` (:282) and `TestLiveAndRecordedBoth…` (:302) write recorded rows dated 2026-12-05T10:00, older than the sample, so they now read the sample's figures. `TestWithNoRows…` (:318) expects all null and the no-value text. `Rebuild` sends a feed command (recompute). `Clean` deletes periods since the mark.
- `src/OcuDocket/Test/Flow/IssueKpiTest.cls:162-186` -- runs over every loaded issue KPI: the product holds it, with label and description of 128 or fewer (cut). `:332` runs the declarations directly.
- Classes that run `RunDeclarations` with "0 1" themselves and then recompute or count reconciles: `Flow/RecomputeTest.cls:140` ("same again: Changed 0 / Reconciles 0" :437-475), `BI/OnTimeRecomputeTest.cls:29`, `Api/OnTimeCheckTest.cls:28`, `Api/OnTimeCheckQaTest.cls:25`, `Flow/WeatherTest.cls:710`, `Flow/IssueKpiTest.cls:332`, `Ops/StepOneDeclarationsTest.cls`. Global checks that need the recorded warning listed: `Reconciler.Pending()` (ReconcilerTest, Tier3 FailTest), `Tier3 ReconcileTest.Waiting()` (all incomplete analyses), `Scenarios()`.
- `python/tests/test_expected.py:304-360` -- the `CompareStepsTest` pattern (`dataset_cache.SUPPLIED`, `csv_files.read`, `inverted_query`). It has no test over the repository's own `expected/`.
- `ci/tier3/listed-install.test.sh` -- copies the tier tree with `release/steps` = `0\n1` and a zz warning. It reads the STEP lines from `/durable/ocudocket/log` (:146-153), the record via session SQL (:155-190), issues and analyses (:192+). It prints `listed_seconds=`. It always takes its stack down. Once 7.2 is in, step 1 also seeds and raises the real storm warning.
- `ci/install-tier/offline.sh` -- step 1, weather `.invalid`, `ci/stack.sh cut` after up, then `web/browser/humidity.spec.ts`. `stack_field`, `pass`/`fail` come from `lib.sh`. `ci/install-tier/dashboards.sh:121-124` shows the `restore` → `wait_status` → recheck pattern.
- `web/browser/humidity.spec.ts:17,63,89,127-132` -- writes the sample's rows "when the stack holds none". After 7.2 that branch is dead code.
- `ci/catalogs.py:24-46,148-165` -- banned words, "issue" needs `{"text":…, "allow":["issue"]}`, and `FIXED` (exact strings). `ci/steps.py` requires a Step on every concrete declaration.
- `.github/workflows/ci.yml:90-98` -- tier3 `timeout-minutes: 32`. `:197-226` -- `install-probes` 90, with a per-case rationale comment. Its on-time, dashboards, bi and offline cases install with step 1.
- Addendum `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- the last row is E-139. The next is **E-140**. `bash ci/tests/addendum.test.sh` checks it.

## Tasks & Acceptance

**Execution (in this order):**
1. `src/OcuDocket/Text/StormWarning.cls` -- NEW catalog. Prefix `storm-warning`, Step `1`. Entries:
   - `issue.name`: the KPI label, with "issue" allowed.
   - `issue.counted`: the title of every issue. It contains "humidity", is 128 characters or fewer, and has no `{}` parameters, for example `Storm warning: high humidity is forecast at the warehouse.`
   - `issue.text`: the analysis text, with parameters among `{start}`, `{hours}`, `{highest}`, `{dataTime}`, `{source}`. It includes the assumption sentence.
   - The product-fixed texts and the fact names of Boundaries: `warning.title`, `warning.assumption`, `warning.failed`, `start.name`, `length.name`, `length.one` "hour", `length.many` "hours", `highest.name`, `source.recorded-sample`, `source.weather-source`.

   Doc comment: what each group serves (server side: issue, analysis and the Shape texts; screen side: failed and source labels). Rationale: AD-28, a kind story's catalog; Shape and Analysis look up `<kind>.*`.
2. `ci/catalogs.py` -- add to `FIXED` the five product-fixed storm-warning texts of Boundaries. Rationale: the catalog convention pins only Fixed strings word for word.
3. `src/OcuDocket/Ops/StormWarningKpi.cls` -- NEW. `Extends OcuDocket.Ops.IssueKpiDeclaration`, with `Step = "1"`, `KindId = "storm-warning"` and `HeadObject = "OcuDocket.Ops.OcuHumidPeriodObject"`, nothing else. Doc comment: the storm warning's issue KPI, switched on together with `WeatherSampleSeed`.
4. `src/OcuDocket/Ops/SeedDeclaration.cls` -- DW-257. Add `ClassMethod Condition() As %String`. It returns "", meaning every row. `Inspect` adds ` WHERE <Condition()>` when it is not empty. Doc comments. Keep `Inspect`'s signature.
5. `src/OcuDocket/Ops/WeatherSampleSeed.cls` -- remove `[ Abstract ]` and add `Parameter Step = "1";`. Override `Condition()` to `source = '<Source>'`. `Count()` stays. Rewrite the doc comment: it is on with step 1, beside `StormWarningKpi`, and only its own source counts for `Count` and `Inspect`.
6. `src/OcuDocket/Flow/Recompute.cls` -- DW-243 (Flow grant). In `BuildCubes(over)`, build each cube with `Set sc = ##class(OcuDocket.BI.BuildCubes).Build(cubeName)`, and stop at the first error. Delete `BuildBusy`, `BuildTries` and `BuildPause`. Update the doc comments: one lock-retry loop, `BI.BuildCubes`, 5 tries 2 s apart. Never write the literal `BuildCubes(1)`.
7. `src/OcuDocket/Api/Humidity.cls` -- `Payload` sets `warnings` from a new `ClassMethod Warnings() As %DynamicArray`.
   - It selects `uid` from `SC_Data.<WarningObject>` where `kind = <WarningKind>` and either the state is open or confirmed with a non-empty `listedAt`, or the state is failed. It orders by `start`, then `uid` (parameterized SQL).
   - It calls `Shape.Warning(WarningObject, uid, context, .warning)` for each uid, with the context from `OcuDocket.Core.Context.Load`.
   - SQLCODE -30 gives `[]`. Any other SQL error, and any Shape error, throws `CodedError` `internal`.
   - Parameters: `WarningObject = "OcuHumidPeriod"`, `WarningKind = "storm-warning"`.
   - Update the class doc comment. Do not write the quoted keys `"assumption"` or `"softGoods"`.
8. `src/OcuDocket/Test/Product/StormKpiFixture.cls` -- DW-260.
   - Work out `real = ..Real()` before `UnloadHeads`.
   - With a real declaration, `Unload` and `Reset` never call `Kpis.Remove`. `Reset` deletes the weather-source records, then runs `Recompute.BuildCubes(1)`, then `PurgeIssues`, then `$ClassMethod(real, "Apply")`.
   - Without one, behavior is as today.
   - `PurgeRecords` covers `kind = ? AND source = 'weather-source'`.
   - `PurgeIssues` deletes analyses, then issues, of the KPI whose `impactedObjectId %STARTSWITH 'storm-warning__weather-source_'`.
   - Update the doc comments.
9. `src/OcuDocket/Test/Product/IssueKpiFixture.cls` -- add `ClassMethod ListRecorded() As %Status`, and call it at the end of `LoadHeads` once the declarations and the production update are OK.
   - When `StormWarningKpi` is loaded and a `recorded-sample` row is stored, it brings the stack to the state a step 1 install leaves. If the recorded storm-warning record does not exist or is open without a `listedAt`, it sends one `OcuDocket.Flow.Recompute` through `Flow.Gate.Send` and waits for it to apply. Then it sends one `OcuDocket.Flow.Reconcile` every 5 s, counted in polls, until the record has a `listedAt`, for at most 150 s.
   - It answers an error naming the record when the record is withdrawn or failed, or not listed in time. A record that is already listed returns at once.
   - Rewrite the `LoadHeads` doc comment ("It loads no issue KPI" is no longer true).
10. Classes that run the declarations with "0 1" themselves (Code Map list) -- after their `RunDeclarations`, call `IssueKpiFixture.ListRecorded()` and assert OK, where the class then recomputes or asserts on `Reconciler.Pending`, reconciles or analyses. `StepOneDeclarationsTest:454-475`: store the repeat reading with source `weather-source`. Rationale: Rule 19, the same baseline in either order.
11. `src/OcuDocket/Test/Flow/WeatherTest.cls` -- DW-261.
    - `Clean` waits with `RecomputeTest.Settle(0, "OcuDocket.Flow.Feed")` and then `Settle(0)` (reconciles), deletes the weather-source periods as today, runs `Recompute.BuildCubes(1)`, then `StormKpiFixture.PurgeIssues()` (weather-source only, analyses first).
    - Remove `StoreSample`. `TestTheRecordedSampleIsKept…` snapshots the seeded sample (80 rows) instead.
    - Update the header.
12. `src/OcuDocket/Test/Tier3/Flow/WeatherWarningTest.cls` -- `Issues()` counts only issues whose `impactedObjectId %STARTSWITH 'storm-warning__weather-source_'`. Update the header.
13. `src/OcuDocket/Test/Rules/StormWarningTest.cls` -- DW-265.
    - `Candidates` calls `ReadingsFixture.Candidates(context, ..#Kind, source, .found)` and asserts the status, keeping no copy of the bridge call.
    - Delete the dead `OtherRows("recorded-sample") = 0` branch. Confirm a tier 1 `test_storm_warning` case covers "no forecast row reads no setting", and add one there if none does (`python/tests/test_storm_warning.py`, footprint extension).
    - `python/tests/test_readings_fixture_use.py`: add `Candidates` to StormWarningTest's tuple and to the fixture method list. Assert that StormWarningTest no longer holds `Call("ocudocket_io.recompute:run"`.
14. `src/OcuDocket/Test/Ops/WeatherSampleTest.cls` -- DW-268, turned around.
    - The guard needs the seeded sample: `WeatherSampleSeed.Count()` equals `Records().%Size()`.
    - Drop `Held` and every delete of the sample.
    - Tests:
      - `TestTheSeededSampleHoldsTheFileOnceWithItsSourceAndTime`: the 80 rows have `dataTime` = `sample.recorded-at`, and a second `Apply()` is OK and creates nothing.
      - `TestTheRecomputeGivesTheOneRecordedStormWarningOfTheExpectedFile`: as today, without seeding or deleting.
    - Update the header.
15. `src/OcuDocket/Test/Ops/WeatherSampleSeedTest.cls` -- reverse the order test as `TestTheSeedRunsWithStepOneBesideTheStormWarningsIssueKpi`.
    - The seed is not abstract and its Step is "1".
    - With "0 1", `Ordered(1, 7)` lists the seed and `OcuDocket.Ops.StormWarningKpi`. With "0" it lists neither. The probe is listed under neither.
    - `Total("recorded-sample")` equals the file's 80 records.
    - The step list is put back as today.
    - Add `TestAPartlyWrittenSeedBesideARowOfAnotherSourceIsCompleted` (DW-257): the probe file with 3 records is applied, one `zz-wseed-` row is deleted, a `weather-source` row `zz-wseed-live-1` is stored, then `Apply()` is OK and `Count()` = 3. Delete the test's rows and assert none remain.
    - Update the header.
16. `src/OcuDocket/Test/Product/HumidityFiguresTest.cls` -- DW-271.
    - Remove `TestTheTableStartsWithNoRowOfTheTwoSources`. `OnBeforeAllTests`, after `StepOne`, sets `Ready` only when no `weather-source` row is stored and every `recorded-sample` row is a seed record (`uid` `recorded-sample-*`, count = the seed's records).
    - `:244-245` expects the fact count to equal `Rows()`.
    - Fix `:165`'s wording.
17. `src/OcuDocket/Test/Api/HumidityTest.cls` -- DW-271.
    - No test stores a `recorded-sample` forecast row; the recorded side is the seeded sample.
    - `:233` expects `recorded` to be the sample's current reading (from `data/weather-sample-readings.json` through `WeatherSampleSeed.Records()`).
    - `:235` expects `warnings` to be exactly one, of source `recorded-sample`, and none of `weather-source`.
    - `TestWithOnlyTheRecordedSample…` and `TestLiveAndRecordedBoth…` assert the sample's figures (each equal to the KPI reader's member value, as the class already does).
    - `TestWithNoRows…` becomes `TestWithNoLiveReadingLiveIsNullAndTheSampleShows`.
    - Update the header.
18. `src/OcuDocket/Test/Api/HumidityWarningsTest.cls` -- NEW tier 2, STACK ONLY. `StepOne`, then pause the reconciler. The teardown deletes the test's records and resumes the reconciler. Tests:
    - (a) The installed recorded warning is served once, equal to `Shape.Warning` of its uid. Its facts and `dataTime` equal `humidity.json`, read through `ocudocket_io.expected:read` with owner `humidity`. Its title contains "humidity". It has no `softGoods`.
    - (b) The matrix row "Area, states": records `storm-warning__weather-source_zz72-<n>` are written through `IssueKpiFixture.Record` and `CandidateWriter.RecordListed` / `RecordFailed`. No recompute runs while they exist.
    - (c) The failed one has `state` failed, `cause` product, and `Renderer.Render("storm-warning.warning.failed")` is the catalog's fixed text.
    - (d) No served title, assumption or fact name holds the word today, tomorrow or now.
    - (e) The KPI: `StormWarningKpi.KpiNameOf()` = `OcuStormWarning`. `CubeNameOf()` is the cube of `OcuHumidPeriodCube`, whose `OverCandidates` = 1. The product holds the KPI. Its description contains "humidity" and equals `RenderForRecord("storm-warning.issue.counted", {}, 128)` with no `…`.
19. `python/tests/test_storm_warning_catalog.py` -- NEW tier 1, over `ci/catalogs.py dump`:
    - `storm-warning.issue.name` and `.issue.counted` are each 128 characters or fewer, and `.counted` contains "humidity".
    - No `storm-warning.*` text holds `\b(today|tomorrow|now)\b` (case-insensitive).
    - Every key Shape renders for the three `OcuHumidPeriod` facts exists, and so do `.issue.text`, `.warning.failed` and both source labels.
    - `ci/catalogs.py check` passes.
20. `python/tests/test_expected.py` -- DW-266. A new test in `CompareStepsTest`'s style: `expected.compare_steps(<repo>/expected, dataset_cache.SUPPLIED, "supplied", "2026-12-11", plugins.scan(["0","1"]), ["0","1"], {"asOf": "2026-12-11"}, <inverted query>)`. It gives no difference, and every compared figure starts `step-1-engine/`. `expected.owners(plugins.scan(["0","1"]), ["0","1"])` holds `storm-warning` and not `humidity`.
21. `python/tests/test_cube_build_source.py` -- NEW tier 1 (DW-243, source text). `Recompute.cls` calls `##class(OcuDocket.BI.BuildCubes).Build(` and holds no `Hang`, no `BuildTries` and no `BuildBusy`.
22. `ci/install-tier/offline.sh` -- after `cut`, before Playwright, add the checks of the matrix rows "Step 1 install (offline)" and "Area, recorded".
    - Session SQL as `listed-install.test.sh` does it, and `GET /v1/humidity` as `sam`.
    - The expected values come from `$tree/expected/supplied/2026-12-11/humidity.json` through `python3 -I`, and the catalog texts from `ci/catalogs.py dump`. The payload is validated with the validator `ci/tier2/step-one.test.sh` uses.
    - It prints `storm_listed_seconds=`. In the log's STEP lines, `listed every candidate is listed` precedes the weather item's start.
    - Update the header.
23. `web/browser/humidity.spec.ts` -- drop the branch that writes the sample. Assert that the install holds the seed's 80 `recorded-sample` rows. Update its header comment.
24. `ci/tier3/listed-install.test.sh` -- after the existing checks:
    - (i) The recorded storm warning (kind `storm-warning`, source `recorded-sample`) passes the checks of matrix row "Step 1 install" (the issue checks by `impactedObjectId`). Print `storm_listed_seconds=`.
    - (ii) Send one `OcuDocket.Flow.Recompute` through the gate in a session. The record is still open with the same `issueUid` and `listedAt`, and the KPI's open issue count is unchanged.
    - (iii) Run `bash "$stack" restore --name "$sname"` and wait until the instance is ready (dashboards.sh's pattern). At once, the record is open with the same `issueUid` and `listedAt`, its issue is not closed, and nothing is failed. Print `storm_reset_seconds=`.
    - Update the header's check list.
25. `.github/workflows/ci.yml` -- from this story's measured runs, raise `tier3` by the measured extra time of the listed-install script plus 2 minutes, and `install-probes` by 2 minutes for each step 1 install it holds (the on-time, dashboards, bi and offline cases). Each raise is rounded up and written in the comments with its measurement (common.md, DW-121 rule).
26. Addendum -- add row **E-140**: "The recorded storm warning raised at install (Story 7.2; AD-5, AD-6, AD-7, AD-12, AD-19, AD-20, AD-27)". It holds:
    - the measured `storm_listed_seconds` (offline and listed-install), `storm_reset_seconds` and the first `ListRecorded` time on a tier stack;
    - that a restore keeps `issueUid` and `listedAt`;
    - the cube build's single retry loop (5 tries, 2 s; DW-243);
    - the DW-257 change.

    Then run `bash ci/tests/addendum.test.sh`.

**Acceptance Criteria:**
- Given the installer with step 1 on, when it runs its declarations, then `StormWarningKpi` and `WeatherSampleSeed` are both listed, and the product holds the issue KPI `OcuStormWarning` over the head cube that only the reconcile builds, with an issue title that contains "humidity" and fits 128 characters (tier 2 `HumidityWarningsTest` (e), `WeatherSampleSeedTest`; tier 1 catalog test; `ci/tests/issue-calls.test.sh`).
- Given a clean install with the recorded sample and the weather source unreachable, when the install ends, then the matrix row "Step 1 install (offline)" holds: the issue was listed within 120 s of the sample's load, as the install-tier log prints it, before the ready capture, and with no network call (install tier `--offline`; tier 3 `listed-install.test.sh`).
- Given the `Humidity` area, when `GET /v1/humidity` is read, then the warning part is as the rows "Area, recorded" and "Area, states" say, with no soft goods block and no today, tomorrow or now (install tier `--offline` over HTTP; tier 2 `HumidityWarningsTest`). Integration: consumer `Api.Humidity` reads `Flow.Shape` for the real record raised by `Flow.Reconcile`.
- Given the recorded storm warning, when a later recompute runs and when a reset restores the saved copy, then it is never withdrawn, and after the reset it is there and listed at once (tier 3 `listed-install.test.sh` (ii), (iii)).
- Given a storm warning the product never made ready, when the reconciler has failed it, then the area serves it with `state` failed and `cause` product, and the catalog's `storm-warning.warning.failed` is "This warning could not be made ready." (tier 2 (c); `FIXED`). It stays served until a restore, because a failed record never changes (AD-27).
- DW-243: given `Recompute.BuildCubes`, when it builds a cube, then it goes through `BI.BuildCubes.Build`, with one lock-retry loop (tier 1 source test; tier 2 `RecomputeTest`).
- DW-257: given a partly written seed beside a row of another source, when the seed applies again, then it completes (tier 2 `WeatherSampleSeedTest`).
- DW-260, DW-261: given the real storm KPI loaded, when `StormKpiFixture` and `WeatherTest` clean up, then only `weather-source` records and their issues and analyses are removed, the KPI stays, and the recorded warning stays listed (tier 3 `WeatherWarningTest`, tier 2 `WeatherTest`, then `listed-install` style SQL in Verification).
- DW-265, DW-266, DW-268, DW-271: as in Tasks 13, 20, 14, and 16-17, each green on a stack whose sample is seeded.
- [x] [Owner U-92] DW-287 (added by the lead after implement; orchestrator ruling 2026-12-06; done in code review: `Recompute.Apply` keeps the build's status, writes and queues, then answers `$$$ADDSC(built, sc)`; `RecomputeTest.TestAFailedCubeBuildStillWritesTheCandidateAndAnswersTheBuildError`, red first): a failed cube build must not stop warning candidates in `Recompute.Apply`. Today `Apply` quits on a `BuildOwnCubes` error before `CandidateWriter.Write`, so no candidate is written. Write the candidates (and queue the reconcile) even when the build fails, then answer the build's error with the writes kept (`KeepsWrites`), so the state version still moves. A red-first test: a recompute whose cube build fails (for example a build stub or a forced lock error) still writes its candidate and reports the build error.

### Review Findings

Code review 2026-12-06 (cr spawn 1; full-opus tier; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 56 raw findings: the layers' 53, two from the reviewer's own reading, and DW-315 seen at run time; 25 entries kept after grouping, 19 rejected). Fields: severity / fix-risk / footprint / spec-status.

- [x] [Review][Patch] DW-287 (U-92): a failed build of the own cubes stopped every candidate write, so no reconcile was queued and the version did not move. Now the build's status is kept, the writer runs, the reconcile is queued, and `$$$ADDSC(built, sc)` is answered (`Changes` keeps the writes: outcome failed, Changed 1). Test: `RecomputeTest.TestAFailedCubeBuildStillWritesTheCandidateAndAnswersTheBuildError`, which compiles a declaration of a cube that does not exist. [src/OcuDocket/Flow/Recompute.cls:46-54] -- medium / low / in-story (Flow grant) / clear
- [x] [Review][Patch] `Api.Humidity.WarningsOf` put a table name from its argument into a `%ExecDirectNoPriv` SELECT, and the U-56 note understated that. It now accepts only a plain name and answers internal otherwise; (f) pins it with `OcuHumidPeriod AS p`. The `test_lots_source.py` comment is corrected. The lead's U-56 veto item should now read: one parameterized `SELECT uid` of the head object's table, named by the area's parameter (the test seam takes a plain name). [src/OcuDocket/Api/Humidity.cls:80] -- medium / low / in-story / clear
- [x] [Review][Patch] DW-260/DW-261 pin: `WeatherWarningTest` checked nothing after its last `Unload`, so a purge that also took the recorded warning's issue and analysis turned it no red. `WeatherTest` went red only because a reconcile later in the class failed the record once its issue was gone. `RecordedState` reads only the record, and `Strangers` counts only other issues. Fixed with the new `IssueKpiFixture.RecordedLine()`, "uid|issueUid|listedAt|issues|open|analyses". `WeatherTest` and `Tier3/Flow/WeatherWarningTest` take it in `OnBeforeAllTests` and compare it after their clean-up. [src/OcuDocket/Test/Product/IssueKpiFixture.cls:152, src/OcuDocket/Test/Flow/WeatherTest.cls:83, src/OcuDocket/Test/Tier3/Flow/WeatherWarningTest.cls:51] -- medium / low / in-story / clear
- [x] [Review][Patch] Matrix row "Area, no table": "any other SQL error answers internal" had no test. (f) now calls `WarningsOf("OcuHumidityReading", kind)` (SQLCODE -29) and expects internal. [src/OcuDocket/Test/Api/HumidityWarningsTest.cls:270] -- medium / low / in-story / clear
- [x] [Review][Patch] The order rule's "then uid" half could not fail: records 1 and 6 tie on start and were stored in uid order. (b) now writes 6 first. [src/OcuDocket/Test/Api/HumidityWarningsTest.cls:188-198] -- medium / low / in-story / clear
- [x] [Review][Patch] `WeatherTest.OnAfterAllTests` compared `Strangers` with "0|0", so another class's leftover issue turned it red (Rule 19). It now compares with the count taken in `OnBeforeAllTests`. [src/OcuDocket/Test/Flow/WeatherTest.cls:49-95] -- medium / low / in-story / clear
- [x] [Review][Patch] Tier 3 check (ii) read the open issues before the reconcile the recompute queued had run, so "no new issue" could not fail, and two empty counts compared equal. It now sends a `Reconcile` through the gate after the recompute (`applied|applied`) and needs a non-empty `open_before`. [ci/tier3/listed-install.test.sh:273-292] -- medium / low / in-story / clear
- [x] [Review][Patch] Rule 2 copy: `HumidityWarningsTest.Stated()` repeated `WeatherSampleTest.Stated()`'s `ocudocket_io.expected:read` bridge call. Both now call the new `ReadingsFixture.Stated(.figures)`, which `test_readings_fixture_use.py` pins. [src/OcuDocket/Test/Product/ReadingsFixture.cls:71] -- medium / low / in-story / clear
- [x] [Review][Patch] DW-309: the whole-list assertions now count only what they mean. `HumidityTest` counts storm warnings of the recorded sample = 1 and weather-source warnings = the count before the test's own rows. `HumidityWarningsTest` (a) finds the recorded uid, and (b) compares only the recorded uid and the class's `zz72-` records. [src/OcuDocket/Test/Api/HumidityTest.cls:291-310, src/OcuDocket/Test/Api/HumidityWarningsTest.cls:153-198] -- low / low / in-story / clear
- [x] [Review][Patch] DW-308: the assertion "a source that holds only current rows holds no ahead" is back, over the weather source's current-only rows. [src/OcuDocket/Test/Product/HumidityFiguresTest.cls:148] -- low / low / in-story / clear
- [x] [Review][Patch] The offline case did not check matrix row 1's "no action scenario". It now counts `SC_Core_Data_Internal.ActionScenario` = 0. [ci/install-tier/offline.sh:75-84] -- low / low / in-story / clear
- [x] [Review][Patch] The tier3 timeout comment stated the hosted-runner doubling but did not apply it. It is now 32 + 6 = 38, the arithmetic written out. [.github/workflows/ci.yml:98-105] -- low / low / in-story / clear
- [x] [Review][Patch] AC1's "the product holds the KPI over the head cube" did not compare the held cube. (e) now asserts `held.deepseeKpiSpec.cube` = `CubeNameOf()`. [src/OcuDocket/Test/Api/HumidityWarningsTest.cls:253] -- low / low / in-story / clear
- [x] [Review][Patch] `Rows() > 4` could not fail once the guard needs the 80 seeded rows. It is now `Rows() = 4 + Records().%Size()`. [src/OcuDocket/Test/Product/HumidityFiguresTest.cls:259] -- low / low / in-story / clear
- [x] [Review][Patch] `StepOneDeclarationsTest` worked its expected period count out of the table under test. It now asserts the recorded record is listed, and the count is 2. [src/OcuDocket/Test/Ops/StepOneDeclarationsTest.cls:257-258] -- low / low / in-story / clear
- [x] [Review][Patch] Comment fixes:
  - `humidity.spec.ts` claimed to check every row and no other source's rows; it checks the count.
  - `Humidity.Payload` did not say that a warning the area cannot serve fails the whole call.
  - `ListRecorded` required a paused reconciler that its callers do not pause.
  - The (iii) header named the sample's records only; the query counts every failed humid period record.
  - The `WeatherSampleTest` header said it queues no reconcile; the shared baseline can.
  - `WeatherTest.OnAfterAllTests` narrated history ("QA, Story 7.2, DW-261", Rule 14).
  [web/browser/humidity.spec.ts:16, src/OcuDocket/Api/Humidity.cls:43, src/OcuDocket/Test/Product/IssueKpiFixture.cls:94, ci/tier3/listed-install.test.sh:29-33, src/OcuDocket/Test/Ops/WeatherSampleTest.cls:7-9, src/OcuDocket/Test/Flow/WeatherTest.cls:76-80] -- low / low / in-story / clear
- [x] [Review][Patch] The fact names "Humid period starts", "Humid period lasts" and "Highest forecast humidity" are stated word for word in Boundaries but were not pinned. They are now in `FIXED`. [ci/catalogs.py:51-53] -- low / low / in-story / clear
- [x] [Review][Patch] `listed-install.test.sh` pinned the literal 80 sample rows. It now reads the count from `data/weather-sample-readings.json`, as `offline.sh` does. [ci/tier3/listed-install.test.sh:267-268] -- low / low / in-story / clear
- [x] [Review][Defer] `ci/storm-checks.sh` repeats the seconds arithmetic and the capture comparison that `listed-install.test.sh` keeps for its zz test warning (pre-existing). Design Note 15's reason covers sharing one helper between the two storm callers, not this sibling. [ci/storm-checks.sh:44-123, ci/tier3/listed-install.test.sh:155-200] -- deferred: low / med / in-story / clear; wontfix-accepted (Rule 2 copy with a weak reason; unifying it parameterizes a pre-existing check). DW-312.
- [x] [Review][Defer] (unverified) The recorded warning once held two open product issues, each with an analysis, right after `StormKpiFixture.Load` (`ListRecorded`) on a restored tier stack (`RecordedLine` …|2|2|2). A second restore plus `StepOne` read …|1|1|1 twice, and the installs measured exactly one. [src/OcuDocket/Test/Product/IssueKpiFixture.cls:ListRecorded, src/OcuDocket/Flow/Reconcile.cls] -- deferred: maybe-false, medium if real / med / in-epic / clear; routed owner=burndown. To settle it, count `SC_Data.Issue` per `impactedObjectId` after `ListRecorded` on several restored stacks, and check whether a reconcile that follows `kpiissues` closely raises the issue again. DW-315.

Rejected (19):
- Design Note 17 is stale now that (f) tests SQLCODE -30 (low). The fix edits the spec under review; the lead may correct the note.
- DW-257's "another state still stops" is not pinned with `Condition()` in place (low). `Apply` stops on three independent guards (count above the file's, `Inspect`'s complete, the final count), so a too-narrow condition still stops.
- `StormKpiFixture`'s no-real-declaration path changed (low, theoretical). `Real()` finds `StormWarningKpi` whenever step 1 is on, so the path is unreachable; it becomes real only if that declaration loses Step 1.
- QA's files are uncommitted (false). The lead commits; this stage is forbidden to.
- DW-243 is pinned at the Recompute caller by source text only (low). The call is pinned by source and the retry by `InventoryTest`'s `LockedBuild`; a behavioral pin needs a builder seam in `Recompute`.
- The offline case does not compare feed events with `listedAt` (low). Task 22 names the STEP order (listed before the weather item starts) as the check.
- A record deleted between the uid SELECT and `Shape` answers internal (low). The product never deletes a head record (AD-27).
- A build error during clean-up is swallowed in `WeatherTest.Clean` and `StormKpiFixture.Unload` (low). The build is retried 5 times, and handling it adds branches to clean-up code.
- `Settle` gives up after 20 s (low). The helper is pre-existing and the class's own checks catch a late issue.
- `PurgeIssues` also removes weather-source issues older than the class (low, theoretical). On a throwaway stack those come only from classes that clean up.
- `TearDown` with Ready 0 deletes from mark 0 (low). It happens only after a failed setup on a throwaway stack.
- `PurgeIssues` misses issues whose `impactedObjectId` is empty after their record is deleted (false). QA's measured run, which deletes records before the issues, left 0|0, and this review's `WeatherTest` run passed its new after-class check.
- `RecordedState` with two live recorded records (low, theoretical). No test stores a recorded forecast row (Design Note 5).
- `StepOneDeclarationsTest` with an earlier withdrawn recorded record (false). No test writes one, and the fixed count of 2 passed on the stack.
- `HumidityFiguresTest`'s guard message on a stack that is not seeded is vague (low). This is Design Note 13's choice.
- A missing key in `offline.sh`'s Python check gives a FAIL with no reason (low). It still fails, and the traceback is in the log.
- Negative seconds are reported as "could not be read" (low). The value is printed in the line.
- `BI.BuildCubes.Build` finds a lock by "20005" in the error text (low). This is Design Note 8; `BI/**` is contended.
- `storm-warning.issue.text` renders `{source}` raw ("recorded-sample") and `{dataTime}` as an ISO instant (wording). Veto ruling U-97 keeps the plan's catalog texts; reported to the lead.

## Spec Change Log

## Review Triage Log

### 2026-12-06 -- Review pass
- verdicts: 30 findings -- high 0, medium 5, low 22, false 2, maybe-false 1
- findings:
  - `[medium]` `[patch]` capture instant unread makes the "listed at or before the ready capture" check skip silently (blind hunter, edge case hunter, verification gap: `ci/storm-checks.sh` `storm_listed_checks`, `ci/install-tier/offline.sh`) -- real, the AC 2 ordering half could not go red; patched: an empty capture now fails (both callers always pass one). Only `bash -n` and the shell tests ran on it.
  - `[medium]` `[patch]` `Humidity.Warnings` error rows (SQLCODE -30, a record the shape refuses answers `internal`) had no test, matrix rows "Area, no table" and "Area, states" error handling (verification gap; intent auditor's "no table not seen") -- patched: `WarningsOf(object, kind)` seam, new `TestAMissingTableGivesNoWarningsAndARecordTheShapeRefusesAnswersInternal`; green on a stack, red under the `Continue` mutation.
  - `[low]` `[patch]` `ListRecorded` waits 150 s on a `settled` record and names the wrong cause (blind hunter, edge case hunter) -- patched: `settled` stops at once with the record named, in both checks and the doc comment.
  - `[low]` `[patch]` DW-265 and the area error rows had no `mutation:` line (verification gap) -- patched: both written above, each observed red and reverted.
  - `[maybe-false]` `[defer]` CI timeouts of `tier2`, `install` and `ipm-install` not revisited for the extra step 1 wait (blind hunter) -- needs a hosted run to settle.
  - `[low]` `[defer]` `HumidityFiguresTest` lost the "source with only a current row" assertion (verification gap) -- forced by the seeded sample; a `zz` source would restore it.
  - `[low]` `[defer]` `HumidityTest`/`HumidityWarningsTest` whole-list assertions depend on no other class leaving a storm-warning record (verification gap) -- green forward and reverse; fragility only.
  - `[low]` `[defer]` `mutation:` lines still missing for DW-261, DW-268, DW-271, AC4 (iii), AC2 bound, `Step`, the catalog test (verification gap) -- each needs a cross-class stack run.
  - `[false]` `[reject]` quiet `[]` on a missing table and failed records served forever (blind hunter) -- the matrix row gives `[]` for SQLCODE -30, and AD-27 keeps a failed record.
  - `[false]` `[reject]` open record with a `$Char(0)` listedAt served as listed (edge case hunter) -- the states test writes an unlisted open record through the same data API and it is not served; `listedAt <> ''` holds.
  - `[low]` `[reject]` tier3 timeout arithmetic, issue text "1 hours" and raw `{source}`/`{dataTime}`, `HumidityFiguresTest` weaker count and misleading guard message, swallowed cleanup errors, ordering test's unstated starts, the `Hang` regex, `WeatherTest` older-sample coverage, not-found and withdrawn-after-select races, response cap, negative seconds, missing `humidity.json`, `20005` by text, header wording of `humidity.spec.ts`, DW-243 source-text pin, tautological `Shape` comparison -- (one row each in the review's reports) cosmetic or unreachable in everyday use, or the spec's own choice (Design Notes 8, the parameters of `issue.text`), and the fix adds branches or parameters.

## Design Notes

**Governing ADs:**
- AD-2: kind files; the `humidity` owner is not a plug-in.
- AD-5 and AD-7: the head cube is built by the reconcile only; one build method; DW-243.
- AD-6: one issue KPI per kind; listed means `listedAt`.
- AD-7: the install waits for listing.
- AD-12: seed and capture after the wait; a restore brings it back listed.
- AD-14: the contract is unchanged.
- AD-15: all text from the catalog.
- AD-19: no options and no task; a recorded warning never closes.
- AD-20: the recorded sample; live readings never replace it.
- AD-21: `humidity.json` is the one statement.
- AD-22: tiers.
- AD-27: identity; a withdrawn or failed record stays as it is.
- AD-28: one shape class.

AD-28 says a kind story adds nothing to `OcuDocket.Api`. Story 7.2 fills the `warnings` field that the Humidity area (Epic 7's footprint, Story 7.4) already has, through the one shape class AD-28 names for "the Humidity area's warning". It adds no route and no field, so it does not contradict the AD.

**Decided in-stage:**
1. **The failed sentence.** The contract's `Warning` has no field for it (`additionalProperties: false`, `contract/**` contended). So the area serves `state: failed` with `cause`, and the sentence is the catalog entry `storm-warning.warning.failed`, which the screen shows for a failed warning (AD-15: the screen's text comes from the server's catalogs). No screen part shows warnings yet (Story 7.5, Epic 11).
2. **"As the install log shows".** No product log line is added. `WaitListed` reads no clock and `Installer`/`AfterInstall` stay unchanged. The install-tier and tier 3 logs print `storm_listed_seconds=`, worked from the product's own write times: `listedAt` minus the earliest `recordCreatedTime` of the sample's rows. The STEP order is read from `/durable/ocudocket/log`.
3. **"Network disconnected".** The offline case's weather address never resolves, and the warning is listed before the weather item starts. The install's own dataset fetch (Story 1.16) is the reason `ci/stack.sh cut` comes after `up`, as Story 7.4 set it. The lead's brief names this stack.
4. **Shared baseline (`ListRecorded`).** Tier 2 and 3 stacks install step 0. The first `StepOne` turns the seed and the KPI on. Without a baseline, the first recompute with step 1 would raise the recorded warning in the middle of whichever class ran first, and the global checks (`Reconciler.Pending`, incomplete analyses, reconcile counts) would depend on class order. `ListRecorded` gives every class the state a step 1 install leaves, in either order. It costs the first caller up to about 70 s (the product's minute task ends the analysis) (inference; measured in E-140).
5. **No recorded forecast rows in tests.** `detect` works each source's newest forecast fetch, plus earlier hours before it. A test's newer recorded forecast row would withdraw the recorded warning for the rest of the stack's life, so tests use the seeded sample as the recorded side.
6. **DW-257 hook.** `Condition()` in `SeedDeclaration` is used by `Inspect`. `WeatherSampleSeed.Count` keeps its parameterized count, which is Story 7.8's. The literal in `Condition()` is the class's own constant parameter.
7. **DW-266.** `storm-warning` has been a listed plug-in of the scan since Story 7.6, so the gap is that no test runs the gate's comparison over the repository's own files. Task 20 adds that test. A `humidity.json` renamed to `storm-warning.json` then turns it red (no `figures` function).
8. **DW-243.** The cube build now retries 5 times instead of 3, and it finds a lock by its error text instead of the error code: `BI.BuildCubes.Build` decides both, and `BI/**` is not edited. The worst-case wait for one locked cube is 8 s.
10. **U-56 veto item: one new `%ExecDirectNoPriv` read.** `Humidity.Warnings` lists the uids of the served records with one parameterized `SELECT uid` of `SC_Data.OcuHumidPeriod`, through `%ExecDirectNoPriv`, as `Flow.Shape` and `Api.Lots` read (the web account's table privileges are not relied on; inference, not measured). `python/tests/test_lots_source.py` pins the list of such reads by file, so its `ALLOWED` gains `Api/Humidity.cls: 1`. This is a security-posture item (U-56): VETO WINDOW, the lead raises it. The alternative, `%ExecDirect`, would work only if the REST account holds SELECT on the table, which nothing grants.
11. **`StepOneDeclarationsTest` pauses the reconciler for the class.** The class runs the declarations itself per test and writes open `storm-warning` records of source weather-source (and one listed, recorded-sample record) while the storm warning's issue KPI is loaded, so the timer's reconcile would raise issues for them or fail them. `OnBeforeAllTests` runs `ReadingsFixture.StepOne` then `Restore` (the baseline of a step 1 install, the recorded warning listed) and pauses the reconciler; `OnAfterAllTests` resumes it. Besides the spec's source change of the repeat reading, `TestRowsRoundTripThroughTheDataApiAndSql` expects the periods table to hold the round trip's record and the recorded sample's one.
12. **`ListRecorded` finds the record by kind and source** (`IssueKpiFixture.RecordedState`, a public helper that `StepOneDeclarationsTest` and `HumidityWarningsTest` also use), not by a uid.
13. **`HumidityFiguresTest.Ready`** needs `Seeded() = 1`: no weather-source row, and every recorded-sample row a seed record (uid `recorded-sample-*`) with the seed's count. A class that is not ready reports the failed guard on each test and still restores the install's record.
14. **`WeatherTest.StoreSample`** had a second user (`TestAFeedRowOfAnotherSourceIsRefusedBeforeAnythingIsWritten`); both users now snapshot the seeded sample.
15. **One helper for the install-tier and tier 3 checks.** `ci/storm-checks.sh` (new, sourced by `ci/install-tier/offline.sh` and `ci/tier3/listed-install.test.sh`) holds the record, listing and issue checks, so the two scripts keep no copy of each other.
16. **`ci.yml`.** `tier3` 32 to 36 minutes and `install-probes` 90 to 98 minutes, each with its measurement in the comment above it (the tier 3 run took 907 s and the first `StepOne` 55 s; the four step 1 cases of the install tier took 221, 301, 159 and 107 s, 2 minutes added for each by the rule).
17. **The "Area, no table" row (SQLCODE -30) has no test of its own.** `Warnings()` answers `[]` for it by a code path no stack can reach (the head object's table always exists once step 1 is on); the call and the `internal` answers are covered by the states test only. Left as an open gap, not deferred.
18. **A seed that is abstract but sets its Step is still listed** (the install measured it: the offline case passes with `[ Abstract ]` alone). The planned AC 2 mutation is therefore "abstract again with no Step", the state before the story.
9. **Catalog texts not fixed by the ACs** (`issue.name`, `issue.counted`, `issue.text`, `length.one/many`) are new public text in the product's records: VETO WINDOW, the lead lists them.

**Split (the lead rules; product default 4).** One pass is proposed. Switching the seed and the KPI on forces Tasks 1-18 and 22-26 together. Only DW-243 (Tasks 6 and 21), DW-265 (Task 13) and DW-266 (Task 20) are independent, together under 40 lines. If the lead wants a smaller story, they can move to the Epic 7 burn-down unchanged.

**Integration ACs and linkage:**
- Consumes:
  - Story 7.1: the sample and `humidity.json`.
  - Story 7.6: `detect`.
  - Story 7.8: the seed.
  - Story 7.0: the reconcile and the one waiting predicate.
  - Story 3.2: `IssueKpiDeclaration`, `Analysis`.
  - Story 3.7: `Shape`.
  - Story 7.4: the `Humidity` area and the `.invalid` offline stack.
  - Epic 8: `BI.BuildCubes.Build`.
- Consumed-by:
  - Story 7.5: task check 3 reads the listed recorded warning, its "Raised" time from `listedAt`, and the source label.
  - Story 7.3's live warnings: now listed through this KPI.
  - Epic 11: the strip, through the same `Shape` and the failed sentence.
  - Epic 18: the demo; the warning is back after every reset.
- Integration AC: the third AC, at HTTP on the offline stack and on a tier 2 stack.

**Extend, don't copy (Rule 2):**
- `StormWarningKpi` extends `IssueKpiDeclaration`.
- `Humidity.Warnings` calls `Shape.Warning`.
- `ListRecorded` reuses `Flow.Gate.Send` and the existing commands.
- The new tier 2 class follows `HumidityTest`'s prepare and teardown and `IssueKpiFixture.Record`.
- The tier 3 additions extend `listed-install.test.sh`'s own session and SQL helpers.
- The DW-266 test follows `CompareStepsTest`.
- `StormWarningTest` now uses `ReadingsFixture.Candidates`.

**Ledger:** every inbox entry is addressed: DW-243 (Tasks 6 and 21), DW-257 (4, 5, 15), DW-260 (8, 12), DW-261 (11), DW-265 (13), DW-266 (20), DW-268 (14), DW-271 (16, 17). None is declined.

**Footprint extension (granted):** `src/OcuDocket/Flow/Recompute.cls`.

**Footprint extensions (not contended), added in the build:** `ci/storm-checks.sh`, `python/tests/test_lots_source.py`.

**Footprint extensions (not contended):**
- `src/OcuDocket/Ops/StormWarningKpi.cls`, `src/OcuDocket/Ops/SeedDeclaration.cls`, `src/OcuDocket/Ops/WeatherSampleSeed.cls`
- `src/OcuDocket/Text/StormWarning.cls`
- the test classes of Tasks 8-18
- `python/tests/test_storm_warning_catalog.py`, `python/tests/test_expected.py`, `python/tests/test_cube_build_source.py`, `python/tests/test_readings_fixture_use.py`, `python/tests/test_storm_warning.py` (only if needed)
- `ci/catalogs.py`, `ci/install-tier/offline.sh`, `ci/tier3/listed-install.test.sh`
- `web/browser/humidity.spec.ts`
- `.github/workflows/ci.yml`
- the addendum

`src/OcuDocket/Api/Humidity*` is in the footprint.

**Rule 3:** user-facing (the API). The real-runtime evidence is the offline install-tier HTTP check (Task 22).

## Verification

Export `TMPDIR` = the session scratchpad. Make folders only with `mktemp -d "$TMPDIR/ocd-e7-72.XXXXXX"` and never remove them (Rule 22). Slot A is for compiling only. Stateful tests run on a throwaway `ci/stack.sh` stack that this stage starts and takes down, one class per call, `timeout: 600000`. A command over 180 s is moved to the background by the harness: wait for its notification and never start a second copy.

**Commands:**
- (loop) `bash ci/tests/python-unit.test.sh` -- expected: PASS (the new `test_storm_warning_catalog`, `test_cube_build_source`, `test_expected`, `test_readings_fixture_use` included).
- (loop) `python3 -I ci/catalogs.py check . && python3 -I ci/steps.py check .` -- expected: exit 0.
- (loop) `bash ci/tests/catalogs.test.sh`, `bash ci/tests/issue-calls.test.sh`, `bash ci/tests/warning-shape.test.sh`, `bash ci/tests/contract-step-one.test.sh`, `bash ci/tests/steps.test.sh`, `bash ci/tests/clock.test.sh`, `bash ci/static-checks.sh` (one per call) -- expected: each exits 0.
- (loop) Slot A, compile only: `iris_server_info` (`server: "ocudocket-slot-a"`, IRIS 2026.1), then `iris_doc_load` and `iris_doc_compile` (`server: "ocudocket-slot-a"`, `namespace: "SC"`) of every class this story adds or changes -- expected: clean.
- (loop) `bash ci/stack.sh up --name s72 > "$TMPDIR/s72.log" 2>&1; echo rc=$?` -- expected: rc=0, `attempt=1`. Then run one class per call with `bash ci/stack.sh session --name s72 SC` and these lines on stdin: `Set ^UnitTestRoot="/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`.
  - Order: `Api.HumidityWarningsTest`, `Api.HumidityTest`, `Product.HumidityFiguresTest`, `Ops.WeatherSampleTest`, `Ops.WeatherSampleSeedTest`, `Ops.StepOneDeclarationsTest`, `Rules.StormWarningTest`, `Flow.WeatherTest`, `Flow.IssueKpiTest`, `Flow.RecomputeTest`, `Flow.ReconcilerTest`, `Product.SeedDeclarationTest`, `BI.OnTimeRecomputeTest`, `Api.OnTimeCheckTest`.
  - Expected: each is green, with a method count equal to its `Test` methods. After the list, a session SQL shows the recorded storm-warning record open, with `listedAt`, and its issue not closed.
- (loop) The same classes in reverse order, one per call, on a new stack `s72r` (`up`, then classes, then `down`), then `bash ci/stack.sh down --name s72` -- expected: all green, the same SQL check at the end, and `bash ci/stack.sh ls` lists neither stack.
- (once) `bash ci/tier.sh 2 > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: PASS, `attempt=1`, methods = the previous total + the added tests − the removed ones (named in the Auto Run Result).
- (once) `bash ci/tier.sh 3 > "$TMPDIR/tier3.log" 2>&1; echo rc=$?` -- expected: PASS. `listed-install.test.sh` prints `storm_listed_seconds=` ≤ 120 and `storm_reset_seconds=`, with no FAIL. `WeatherWarningTest` is green.
- (once) `D=$(mktemp -d "$TMPDIR/ocd-e7-72.XXXXXX")/e7tree; bash ci/release-tree.sh "$D"`, copy over `$D` every path that `git status --short` lists as new or changed outside `_bmad-output/`, then run `bash ci/install-tier.sh --tree "$D" --offline > "$TMPDIR/offline.log" 2>&1; echo rc=$?` -- expected: rc=0, `storm_listed_seconds=` ≤ 120, every new check PASS, and humidity.spec.ts passed.
- (once) On the same tree, run each of these in its own call: `--ipm loaded --down`, `--on-time`, `--dashboards`, `--bi` -- expected: each rc=0 (step 1 installs that now also list the storm warning). Record each case's minutes for Task 25.
- (once) `bash ci/tests/addendum.test.sh` and `bash ci/tests/install-tier-cli.test.sh`, `bash ci/tests/tier-checks.test.sh` -- expected: exit 0.
- (once) `grep -rn "api.weather.gov" .github ci/tests ci/tier2 ci/tier3 ci/tier.sh ci/install-tier ci/install-tier.sh src/OcuDocket/Test python/ocudocket web/browser` -- expected: no output.

**Planned mutations (Rule 19; the implement stage writes each `mutation:` line):**
- AC1: `KindId = "storm-warnings"` → `HumidityWarningsTest` (e) red.
- AC2: `WeatherSampleSeed` back to abstract → the offline check red.
- AC3: `Warnings()` without the `listedAt` filter → (b) red.
- AC4: `ListRecorded` and the tier 3 recompute check, with a test row that withdraws the record → (ii) red.
- AC5: drop `failed` from the filter → (c) red.
- DW-243: restore the own loop → the source test red.
- DW-257: remove the `WHERE` → the new seed test red.
- DW-260: unnarrowed `PurgeRecords` → the listed check after `WeatherWarningTest` red.
- DW-266: rename `humidity.json` → the new `test_expected` red.

**Mutations run (Rule 19; each applied on a throwaway stack or a local copy, red observed, reverted so that the tree is byte-identical):**
- mutation: AC1, `KindId = "storm-warnings"` in `StormWarningKpi`, pushed to a stack: `HumidityWarningsTest` red (its `OnBeforeAllTests` stops: "no catalog for storm-warnings.issue.name", 0 of 5 methods pass); with the class intact (e) pins the KPI name.
- mutation: AC2, `WeatherSampleSeed` abstract again with no Step (the state before the story), in the release tree: `ci/install-tier.sh --offline` red on 9 checks (no record, 0 sample rows, no served warning, `humidity.spec.ts`); `WeatherSampleSeedTest.TestTheSeedRunsWithStepOneBesideTheStormWarningsIssueKpi` red on "the seed is not abstract" with the abstract class alone.
- mutation: AC3, `Warnings()` without the `listedAt` filter: `HumidityWarningsTest.TestTheStateRuleServesListedAndFailedRecordsInTheOrderOfStartThenUid` red.
- mutation: AC4, `ci/tier3/listed-install.test.sh` with a newer low-humidity `recorded-sample` forecast row stored before the recompute: check (ii) red ("state 'withdrawn' ... open issues '0' (was '1')"). `ListRecorded` itself is pinned by every class that starts from a step 0 stack (a record that is not listed in time or is withdrawn answers an error naming it).
- mutation: AC5, `OR state = 'failed'` dropped from the filter: `TestAFailedRecordIsServedWithItsCauseAndTheCatalogHoldsItsSentence` and the states test red.
- mutation: DW-243, the own loop back in `Recompute.BuildCubes` (`OcuDocket.Product.Cubes.Build` in a three-try `Hang` loop): `python/tests/test_cube_build_source.py` red on both tests.
- mutation: DW-257, `WeatherSampleSeed.Condition()` returns the empty string: `TestAPartlyWrittenSeedBesideARowOfAnotherSourceIsCompleted` red ("holds 2 records, and zz-weather-sample-test.json holds 3").
- mutation: DW-260, `StormKpiFixture.PurgeRecords` without `source = 'weather-source'`: after `WeatherWarningTest` (4 of 4 pass) the session SQL finds no storm-warning record, so the listed check is red.
- mutation: DW-266, `expected/supplied/2026-12-11/humidity.json` renamed to `storm-warning.json`: `test_expected` red (`RepositoryFilesGateTest`, "storm-warning/humid-period.start ... worked None"); renamed back, 40 tests green.
- mutation: the catalog test, `python/tests/test_storm_warning_catalog.py`, and the `ci/catalogs.py` `FIXED` entries: not mutated by name; the five texts are pinned word for word by `ci/catalogs.py check` (`ci/tests/catalogs.test.sh` runs its own mutants over the check).
- mutation: area error rows, `Warnings`/`WarningsOf` skips a record the shape refuses (`If $$$ISERR(sc) Continue`) instead of throwing `internal`: `TestAMissingTableGivesNoWarningsAndARecordTheShapeRefusesAnswersInternal` red ("the call answers internal"); class restored, `HumidityTest` and `HumidityWarningsTest` green.
- mutation: DW-265, `Call("ocudocket_io.recompute:run"` back in `StormWarningTest.cls`: `python/tests/test_readings_fixture_use.py` red ("unexpectedly found"); restored byte-identical (`cmp`), 5 tests green.
- mutation (QA): DW-261, `WeatherTest.Clean` back to the old body (no second `Settle`, no `BuildCubes(1)`, no `StormKpiFixture.PurgeIssues`), loaded into a stack: no test of any class went red (`WeatherTest`, `IssueKpiTest`, `RecomputeTest`, `ReconcilerTest` all passed) and the stack kept 3 stray issues and 3 analyses of the storm KPI. A real gap, closed: `WeatherTest.OnAfterAllTests` now returns an error naming the leftovers unless the recorded warning is listed and the KPI holds no issue or analysis of another record (`Strangers`). Same mutation again: `WeatherTest` red ("holds issues and analyses of another record ... 3|3"); real class: green.
- mutation (QA): DW-268, one of the seed's rows (`recorded-sample-forecast-20261208T1800Z`) given another `dataTime` by SQL on a stack: `WeatherSampleTest.TestTheSeededSampleHoldsTheFileOnceWithItsSourceAndTime` red ("80 rows carry the source recorded-sample and the recorded time") and `TestTheRecomputeGivesTheOneRecordedStormWarningOfTheExpectedFile` red; value put back, class green.
- mutation (QA): DW-271, (a) the current reading's `humidity` of the seeded sample set to 12.3 on a stack: `HumidityTest` red in three tests ("recorded: and it is the sample's humidity"); put back, green. (b) one extra `recorded-sample` forecast row stored: `HumidityFiguresTest` red (its `OnBeforeAllTests` stops: "OcuHumidityReading holds 81 records, and weather-sample-readings.json holds 80"); row deleted, class green.
- mutation (QA): AC4 (iii), found a gap first: with `AfterInstall.Run` not calling `WaitListed` (the capture before the listing, in a copy of the stack's tree), the old reset check PASSED, because an empty issueUid and listedAt equal themselves. Closed in `ci/tier3/listed-install.test.sh`: checks (ii) and (iii) now also need a non-empty issueUid and listedAt before. Same mutation with a 100 s wait before the checks (so the record is listed when read, and the restore brings back the unlisted capture): `reset` FAIL ("listedAt '' (was '2026-12-06T04:01:08Z')", record `failed`); unmutated tree: 0 failures, `storm_reset_seconds=8`.
- mutation (QA): AC2's 120 s bound, `-le 120` changed to `-le 1000` in `ci/storm-checks.sh`: `ci/tests/storm-checks.test.sh` (new, tier 1, fake session) red on "121 s fails the bound"; restored byte-identical (`cmp`).
- mutation (QA): `StormWarningKpi` `Step`, `Parameter Step = "1";` deleted: `python3 -I ci/steps.py check .` red ("class OcuDocket.Ops.StormWarningKpi has no Parameter Step"); restored byte-identical.
- mutation (QA): the catalog test, `storm-warning.issue.counted` changed from "high humidity" to "high damp": `python/tests/test_storm_warning_catalog.py` red (`test_the_issue_name_and_title_fit_a_product_field_and_the_title_holds_humidity`); restored byte-identical. The `FIXED` entries are pinned by `ci/catalogs.py check` as above.
- `mutations_demonstrated` by QA: 8 new (DW-261, DW-268, DW-271 x2, AC4 (iii) x2 with the gap, 120 s bound, `Step`, catalog), on top of the 10 above.
- mutation (code review): DW-287, red first. The new `RecomputeTest.TestAFailedCubeBuildStillWritesTheCandidateAndAnswersTheBuildError` was loaded onto a stack (`ci/stack.sh up --name cr72`) running the unfixed `Apply` (the early quit on the `BuildOwnCubes` error). It went red on 4 assertions: Changed 0, no open record, 0 reconciles, version unmoved. With the fix loaded it is green, and `RecomputeTest` is 10 of 10 green.
- mutation (code review): area error rows and order, one `Api/Humidity.cls` mutant loaded on the stack with three changes: the plain-name check removed, `ORDER BY "start", uid` cut to `ORDER BY "start"`, and `%SQLCODE = -30` widened to `< 0`. `HumidityWarningsTest` went red on three distinct assertions: (f) "the object 'OcuHumidityReading' answers internal", (f) "the object 'OcuHumidPeriod AS p' answers internal", and (b) the served order. The real class was loaded back and the class is 6 of 6 green. (First try: the plain-name assertion stayed green while it used the kind storm-warning, because `Shape` refused the injected name later; it now uses a kind with no records.)
- mutation (code review): DW-261, `StormKpiFixture.PurgeIssues` without its `impactedObjectId %STARTSWITH` filter (both DELETEs). `WeatherTest` went red in `OnAfterAllTests`: "the recorded storm warning ... is failed, not listed", because a reconcile in the class failed the record once its issue was gone. Unmutated, it is 27 of 27 green and the after-class check passes.
- mutation (code review): DW-260, the same unnarrowed `PurgeIssues`, on the stack after `ci/stack.sh restore` with the final classes loaded. `Tier3/Flow/WeatherWarningTest` passed 4 of 4 tests and went red in `OnAfterAllTests`: "the recorded storm warning reads …|0|0|0, not …|2|2|2". No reconcile followed the last `Unload`, so only the new `RecordedLine` check could see it. Unmutated on the same stack before, it is 4 of 4 green with its after-class check passed. (The before-line's two issues are DW-315, unverified.)

**Code review runs (2026-12-06, after the review's patches):**
- Tier 1, all exit 0:
  - `bash ci/tests/python-unit.test.sh`: 560 tests.
  - `python3 -I ci/catalogs.py check .` and `python3 -I ci/steps.py check .`.
  - `ci/tests/{catalogs,issue-calls,warning-shape,contract-step-one,storm-checks,steps,clock,addendum,tier-checks,install-tier-cli}.test.sh`.
  - `bash ci/static-checks.sh`.
  - `grep api.weather.gov` over the spec's folders: no output.
- The throwaway stack `cr72`, every changed class loaded and compiled with `$System.OBJ.Load(..., "ck-d")`, one class per call, all green:
  - `Api.HumidityWarningsTest` 6/6
  - `Api.HumidityTest` 14/14
  - `Product.HumidityFiguresTest` 8/8
  - `Ops.WeatherSampleTest` 2/2
  - `Ops.StepOneDeclarationsTest` 9/9
  - `Flow.WeatherTest` 27/27, its after-class check passed
  - `Flow.RecomputeTest` 10/10
  - `Tier3.Flow.WeatherWarningTest` 4/4, its after-class check passed
- `ci/install-tier.sh --tree <release tree + the changed files> --offline --down`: rc 0, every check PASS, among them the new "no action scenario" and the capture compare (listedAt 04:53:13Z at or before the capture 04:53:22Z, so the empty-capture branch is not taken). `storm_listed_seconds=58`, `offline_seconds=125`, and `humidity.spec.ts` passed.
- `ci/tier3/listed-install.test.sh`, run against a bare stack that holds the assembled tree:
  - Every storm check of (i) and the changed (ii) PASS (`applied|applied`, the same 1 open issue); `storm_listed_seconds=59`, `listed_seconds=48`, `listed_install_seconds=117`.
  - (iii) FAILED for an environmental reason: the bare source stack's `.bare` flag was copied into the listed stack, and `ci/stack.sh restore` refuses a bare stack. Under `ci/tier.sh` the source is a full stack; (iii)'s code is unchanged by this review, and QA measured it green (`storm_reset_seconds=8`).
- Every stack the review started is down (`ci/stack.sh ls` empty).

**QA additions (QA):**
- `ci/tests/storm-checks.test.sh` (QA): tier 1, fake `session`, pins the listed checks (120 s bound, capture order, empty capture, state, record count) and the issue and analysis checks of `ci/storm-checks.sh`.
- Changed by QA: `src/OcuDocket/Test/Flow/WeatherTest.cls` (`OnAfterAllTests`, `Strangers`), `ci/tier3/listed-install.test.sh` (checks (ii) and (iii) need a non-empty issueUid and listedAt before).

**Shared surfaces:**
- On step 1 stacks: the readings table (80 seeded rows), `OcuHumidPeriod` (one recorded record), the product's KPIs and issues (`OcuStormWarning` and one open issue).
- The installer's step 1 declarations (+2).
- `/v1/humidity` `warnings`.
- The catalogs (new prefix `storm-warning`; `FIXED`).
- The `IssueKpiFixture.LoadHeads` baseline.
- `test_readings_fixture_use.py`'s users.
- The addendum's E-row sequence.
- The install-tier and tier 3 outputs.
- The `ci.yml` timeouts.

Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

Summary: the storm warning is on. `StormWarningKpi` (Step 1) and the `Text.StormWarning` catalog are new, `WeatherSampleSeed` is concrete with Step 1, `SeedDeclaration.Condition()` fixes the repeat seed (DW-257), `Api.Humidity` serves the listed and failed warnings through `Flow.Shape` (`Warnings`, `WarningsOf`), `Recompute.BuildCubes` goes through `BI.BuildCubes.Build` (DW-243), `IssueKpiFixture.ListRecorded` gives every tier stack the step 1 baseline, and the tests that assumed an empty sample are turned around (DW-260, 261, 265, 266, 268, 271). The install-tier, tier 3 and browser checks, `ci/storm-checks.sh`, the `ci.yml` timeouts and addendum row E-140 follow the spec.

Files changed: the paths of `git show --stat` of the finalize commit; extensions beyond the spec's list: `ci/storm-checks.sh` (new, shared by `offline.sh` and `listed-install.test.sh`), `python/tests/test_lots_source.py` (`Api/Humidity.cls: 1` read), `python/tests/test_readings_fixture_use.py`, `python/tests/test_expected.py`, `.github/workflows/ci.yml`. Flow path touched: `src/OcuDocket/Flow/Recompute.cls` (granted).

Review: 30 findings; patched 2 medium entries (silent capture skip; untested error rows with a new test and seam) and 2 low; deferred 4 (listed in the frontmatter); rejected the rest with reasons in the triage log. Follow-up review recommended: true, two medium entries patched. Unverified risk: the new empty-capture failure in `ci/storm-checks.sh` ran only through `bash -n` and the shell unit tests, not through `--offline` or tier 3 after the patch.

Verification: before review, the implement pass ran python-unit (559), the catalog/steps checks, the `ci/tests` scripts, slot A compile, 14 classes forward and in reverse on stacks, `ci/tier.sh 2` (66 classes, 576 methods, 550 s), `ci/tier.sh 3` (907 s, `storm_listed_seconds=38`, `storm_reset_seconds=8`) and the five install-tier cases (offline `storm_listed_seconds=43`). After the review patches: python-unit 559 green, `ci/catalogs.py check`, `ci/steps.py check`, `ci/tests/{catalogs,issue-calls,warning-shape,contract-step-one,steps,clock,addendum,install-tier-cli,tier-checks}.test.sh` and `ci/static-checks.sh` rc 0, slot A compile clean for `Api.Humidity`, `IssueKpiFixture` and `HumidityWarningsTest`, and on a fresh stack `HumidityTest` and `HumidityWarningsTest` (6 methods, +1) all passed, the stack taken down. Tier 2 now holds one more method (577 expected). `grep api.weather.gov` of the listed folders: no output.

Measured (for the lead): `storm_listed_seconds` 43 (offline), 38 (tier 3), `storm_reset_seconds` 8, first `ListRecorded` 55 s on a fresh tier stack; install-tier minutes: on-time 221 s, dashboards 301 s, bi 159 s, offline 107 s.

Needs the owner or lead: veto item U-56: `Humidity.WarningsOf` adds one `%ExecDirectNoPriv` SELECT of uids (pinned in `test_lots_source.py`; whether the web account could use `%ExecDirect` was not measured). Veto window: the catalog texts the ACs do not fix (`issue.name`, `issue.counted`, `issue.text`, `length.one`, `length.many`). Spec departure: `StepOneDeclarationsTest` pauses the reconciler for the class and sets the baseline up front. Residual: `ListRecorded` ends with a `Hang` after the last poll.
